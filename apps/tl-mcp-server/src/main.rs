//! TensorLab MCP stdio 服务器。
//!
//! JSON-RPC 2.0 over stdio（MCP 2025-06-18 协议）。
//! 工具：run / eval / plot / vars / reset。

use serde_json::{json, Value};
use std::io::{self, BufRead, Write};
use std::time::Duration;
use tl_commands::Engine;

const PROTOCOL_VERSION: &str = "2025-06-18";

fn main() -> anyhow::Result<()> {
    // RunMat 内核深递归需要大栈：在 64 MiB 栈的工作线程上运行
    std::thread::Builder::new()
        .stack_size(64 * 1024 * 1024)
        .spawn(serve)
        .expect("spawn engine thread")
        .join()
        .map_err(|_| anyhow::anyhow!("engine thread panicked"))?
}

fn serve() -> anyhow::Result<()> {
    let stdin = io::stdin();
    let stdout = io::stdout();
    let mut engine = Engine::new()?;
    // 三端统一默认 30 s，可用 TENSORLAB_RUN_TIMEOUT_MS 覆盖（每次工具调用生效）
    let timeout = tl_commands::run_timeout_from_env();

    for line in stdin.lock().lines() {
        let line = line?;
        if line.trim().is_empty() {
            continue;
        }
        let req: Value = match serde_json::from_str(&line) {
            Ok(value) => value,
            Err(_) => {
                flush_error(&stdout, Value::Null, -32700, "Parse error")?;
                continue;
            }
        };
        let id = req.get("id").cloned();
        let Some(method) = req.get("method").and_then(Value::as_str) else {
            if let Some(id) = id {
                flush_error(&stdout, id, -32600, "Invalid Request")?;
            }
            continue;
        };
        // JSON-RPC 2.0：通知（无 id）不得产生响应。
        let Some(id) = id else {
            continue;
        };
        let params = req.get("params").cloned().unwrap_or(json!({}));

        let result: Result<Value, (i64, String)> = match method {
            "initialize" => Ok(json!({
                "protocolVersion": PROTOCOL_VERSION,
                "capabilities": { "tools": {} },
                "serverInfo": { "name": "tensorlab", "version": env!("CARGO_PKG_VERSION") }
            })),
            "tools/list" => Ok(json!({
                "tools": [
                    { "name": "run", "description": "Run a .m script from disk", "inputSchema": {
                        "type": "object", "properties": { "path": { "type": "string" } }, "required": ["path"] } },
                    { "name": "eval", "description": "Evaluate MATLAB code", "inputSchema": {
                        "type": "object", "properties": { "code": { "type": "string" } }, "required": ["code"] } },
                    { "name": "plot", "description": "Evaluate code and return figure data (FigureScene JSON)", "inputSchema": {
                        "type": "object", "properties": { "code": { "type": "string" } }, "required": ["code"] } },
                    { "name": "vars", "description": "List workspace variables", "inputSchema": { "type": "object", "properties": {} } },
                    { "name": "reset", "description": "Clear the workspace and figures", "inputSchema": { "type": "object", "properties": {} } }
                ]
            })),
            "tools/call" => {
                let name = params.get("name").and_then(Value::as_str).unwrap_or("");
                let args = params.get("arguments").cloned().unwrap_or(json!({}));
                Ok(match name {
                    "run" => {
                        let path = args.get("path").and_then(Value::as_str).unwrap_or("");
                        match run_path(&mut engine, path, timeout) {
                            Ok(text) => tool_text(text),
                            Err(e) => tool_err(e.to_string()),
                        }
                    }
                    "eval" => {
                        let code = args.get("code").and_then(Value::as_str).unwrap_or("");
                        // 走门面 dispatch：宿主命令 / `help fft` 保护生效（ADR-008）
                        let (text, _) = dispatch_text(&mut engine, code, "mcp_eval", timeout);
                        tool_text(text)
                    }
                    "plot" => {
                        let code = args.get("code").and_then(Value::as_str).unwrap_or("");
                        let (text, figures) = dispatch_text(&mut engine, code, "mcp_plot", timeout);
                        tool_text(format!(
                            "{}\nfigures: {}",
                            text,
                            serde_json::to_string(&figures)?
                        ))
                    }
                    "vars" => {
                        let vars = engine.variables();
                        tool_text(serde_json::to_string_pretty(&vars)?)
                    }
                    "reset" => {
                        // 同走门面：`close all; clear;` 是 m 代码，仍由内核执行
                        let (text, _) =
                            dispatch_text(&mut engine, "close all; clear;", "mcp_reset", timeout);
                        engine.clear();
                        let detail = text.trim();
                        if detail.is_empty() {
                            tool_text("workspace reset.".to_string())
                        } else {
                            // 超时诊断等异常情况不能吞掉
                            tool_text(format!("workspace reset.\n{detail}"))
                        }
                    }
                    other => tool_err(format!("unknown tool: {other}")),
                })
            }
            other => Err((-32601, format!("Method not found: {other}"))),
        };

        match result {
            Ok(value) => flush_result(&stdout, id, value)?,
            Err((code, message)) => flush_error(&stdout, id, code, &message)?,
        }
    }
    Ok(())
}

/// 走门面 [`tl_commands::dispatch`] 执行一段输入，并折成 MCP 的单段文本。
///
/// 这样 `eval` / `plot` / `reset` 与 CLI REPL、桌面控制台共用同一套路由：
/// 宿主命令（`vars` / `clear` / `close` …）与 `help <topic>` 在宿主层被拦截，
/// 只有真正的 m 代码才落到内核（内核 0.6.2 无 `help`，见 ADR-008）。
/// 返回值第二项是图形 scene JSON 列表（`plot` 用，其余工具忽略）。
fn dispatch_text(
    engine: &mut Engine,
    code: &str,
    source_name: &str,
    timeout: Duration,
) -> (String, Vec<Value>) {
    let (result, timed_out) = tl_commands::with_timeout(engine, timeout, |e| {
        tl_commands::dispatch(e, code, |eng, line| eng.run(source_name, line))
    });
    match result {
        tl_commands::CommandResult::Report(report) => {
            let report = tl_commands::annotate_timeout(report, timed_out, timeout);
            let figures: Vec<Value> = report
                .figures
                .iter()
                .map(|f| f.scene_json.clone())
                .collect();
            (report_text(&report), figures)
        }
        tl_commands::CommandResult::Text(text) => (text, Vec::new()),
        tl_commands::CommandResult::None => (String::new(), Vec::new()),
    }
}

fn run_path(engine: &mut Engine, path: &str, timeout: Duration) -> anyhow::Result<String> {
    let (report, timed_out) = tl_commands::run_file_with_timeout(engine, path, timeout)?;
    let report = tl_commands::annotate_timeout(report, timed_out, timeout);
    Ok(report_text(&report))
}

fn report_text(report: &tl_types::RunReport) -> String {
    let mut out = report.console_text();
    // `console_text()` 对 Output 是**原样拼接**（不给条目补 `\n`），所以输出末尾可能没有换行。
    // 追加 `ERROR:` / `WARNING:` 之前按需补一个 `\n`，否则会粘成 `a=1ERROR: …`。
    // CLI 侧的 error 走 stderr、天然不粘——这里是 **MCP 独有的拼接点**，故只在此处处理。
    //
    // 补换行的三个边界（缺一个就会改坏）：
    //  1. 只补一次、且只在末尾不是 `\n` 时补：`disp(1)` 这类末尾已有 `\n` 的报告
    //     **不得多出空行**（否则变成 `1\n\nERROR: …`）；
    //  2. 只在**确实要追加** error/warning 时才补：无错误无警告时一个字都不动，
    //     输出与改前逐字节相同；
    //  3. `out` 为空（本次没有任何控制台输出）时不补：错误行保持顶格 `ERROR: …`，与改前相同。
    let has_tail = report.error.is_some() || !report.warnings.is_empty();
    if has_tail && !out.is_empty() && !out.ends_with('\n') {
        out.push('\n');
    }
    if let Some(err) = &report.error {
        out.push_str(&format!("ERROR: {}\n", err.message));
    }
    for w in &report.warnings {
        out.push_str(&format!("WARNING: {}\n", w.message));
    }
    out
}

fn tool_text(text: String) -> Value {
    json!([{ "type": "text", "text": text }])
}

fn tool_err(msg: String) -> Value {
    json!([{ "type": "text", "text": format!("error: {msg}") }])
}

fn flush_result(mut out: &io::Stdout, id: Value, result: Value) -> anyhow::Result<()> {
    let obj = json!({ "jsonrpc": "2.0", "id": id, "result": result });
    serde_json::to_writer(&mut out, &obj)?;
    out.write_all(b"\n")?;
    out.flush()?;
    Ok(())
}

fn flush_error(mut out: &io::Stdout, id: Value, code: i64, message: &str) -> anyhow::Result<()> {
    let obj = json!({
        "jsonrpc": "2.0",
        "id": id,
        "error": { "code": code, "message": message }
    });
    serde_json::to_writer(&mut out, &obj)?;
    out.write_all(b"\n")?;
    out.flush()?;
    Ok(())
}

#[cfg(test)]
mod report_text_tests {
    use super::*;
    use tl_types::{DiagnosticPayload, RunReport, StreamEntryPayload};

    fn output(text: &str) -> StreamEntryPayload {
        StreamEntryPayload::Output {
            text: text.to_string(),
        }
    }

    fn error(msg: &str) -> DiagnosticPayload {
        DiagnosticPayload {
            identifier: Some("MATLAB:error".to_string()),
            message: msg.to_string(),
            line: Some(1),
            callstack: Vec::new(),
            severity: "error".to_string(),
        }
    }

    fn hex_of(s: &str) -> String {
        s.as_bytes().iter().map(|b| format!("{b:02X}")).collect()
    }

    /// 守 `report_text()` 的**唯一拼接点**：追加 `ERROR:` 前按需补**恰好一个** `\n`。
    ///
    /// 三条断言覆盖两个方向 + 一条不得动的边界：
    /// 1. 输出末尾无 `\n`（`fprintf('a=1')` 之后报错）⇒ `a=1\nERROR: boom\n`，
    ///    **不得**粘成 `a=1ERROR: boom`（L0 `console_text()` 已改成原样拼接，不再替这里补换行）；
    /// 2. 输出末尾已有 `\n`（`disp(1)` 之后报错）⇒ `1\nERROR: boom\n`，
    ///    **不得**多出空行变成 `1\n\nERROR: boom`（本单最容易改坏的方向）；
    /// 3. 无错误无警告 ⇒ 与 `console_text()` 逐字相同（此处 `a=1`），不擅自补换行。
    #[test]
    fn appends_error_with_exactly_one_newline() {
        // 1. 无尾换行 + 报错
        let mut report = RunReport::ok(vec![output("a=1")]);
        report.error = Some(error("boom"));
        let text = report_text(&report);
        assert_eq!(
            text,
            "a=1\nERROR: boom\n",
            "输出末尾无换行时必须补恰好一个 \\n，不得与 ERROR 粘连；text_hex={}",
            hex_of(&text)
        );

        // 2. 已有尾换行 + 报错
        let mut report = RunReport::ok(vec![output("1\n")]);
        report.error = Some(error("boom"));
        let text = report_text(&report);
        assert_eq!(
            text,
            "1\nERROR: boom\n",
            "输出末尾已有换行时不得多出空行；text_hex={}",
            hex_of(&text)
        );

        // 3. 无错误无警告：一个字都不动
        let report = RunReport::ok(vec![output("a=1")]);
        let text = report_text(&report);
        assert_eq!(
            text,
            "a=1",
            "无错误无警告时不得补换行；text_hex={}",
            hex_of(&text)
        );
    }
}

//! TensorLab CLI：`tensorlab` REPL + `tensorlab run <script.m>`。

use std::io::{self, BufRead, IsTerminal, Write};
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Arc, OnceLock};
use std::time::{Duration, Instant};
use tl_commands::{
    annotate_timeout, repl_line_at_with_timeout, run_file_with_timeout, CommandResult, Engine,
};
use tl_types::StreamEntryPayload;

/// 进程级兼容档位：`--compat-mode`（最高）> `TENSORLAB_COMPAT_MODE` > 默认 `matlab`。
///
/// 默认档是 **`Matlab`（关门）**，即未显式开启时用户可见行为与改造前一致。
static COMPAT_MODE: OnceLock<tl_kernel::KernelCompatMode> = OnceLock::new();

fn compat_mode() -> tl_kernel::KernelCompatMode {
    *COMPAT_MODE
        .get()
        .unwrap_or(&tl_kernel::KernelCompatMode::Matlab)
}

/// 按已解析的档位创建引擎（JIT 开启）。
fn engine() -> anyhow::Result<Engine> {
    Engine::with_jit_and_compat(true, compat_mode())
}

/// 按已解析的档位创建引擎并显式选择 JIT。
fn engine_with_jit(enable_jit: bool) -> anyhow::Result<Engine> {
    Engine::with_jit_and_compat(enable_jit, compat_mode())
}

/// 解析 `--compat-mode <matlab|runmat>`（放在子命令前后均可，解析后从 argv 移除）。
///
/// 未显式指定时回落 `TENSORLAB_COMPAT_MODE`；非法取值**直接报错，不静默回落**。
fn take_compat_arg(argv: &mut Vec<String>) -> anyhow::Result<tl_kernel::KernelCompatMode> {
    let mut explicit = None;
    let mut i = 0;
    while i < argv.len() {
        if argv[i] == "--compat-mode" && i + 1 < argv.len() {
            let raw = argv[i + 1].clone();
            let mode = tl_kernel::KernelCompatMode::parse(&raw).ok_or_else(|| {
                anyhow::anyhow!(
                    "--compat-mode '{raw}' is not supported (expected 'matlab' or 'runmat')"
                )
            })?;
            explicit = Some(mode);
            argv.drain(i..=i + 1);
            continue;
        }
        i += 1;
    }
    match explicit {
        Some(mode) => Ok(mode),
        None => tl_kernel::KernelCompatMode::from_env(),
    }
}

fn main() -> anyhow::Result<()> {
    // RunMat 内核的 parser/eval 深递归需要大栈：在 64 MiB 栈的工作线程上运行
    // （测试线程默认栈更大，故 cargo test 中不复现；主线程默认栈不够）
    std::thread::Builder::new()
        .stack_size(64 * 1024 * 1024)
        .spawn(run)
        .expect("spawn engine thread")
        .join()
        .map_err(|_| anyhow::anyhow!("engine thread panicked"))?
}

fn run() -> anyhow::Result<()> {
    let mut argv: Vec<String> = std::env::args().skip(1).collect();
    let timeout = take_timeout_arg(&mut argv);
    let mode = take_compat_arg(&mut argv)?;
    let _ = COMPAT_MODE.set(mode);
    let mut args = argv.into_iter();
    match args.next().as_deref() {
        // stdin 是否为终端决定 REPL 行错误的退出码语义（见 `repl` 文档注释）：
        // TTY 交互下写错一行不该终结会话，故退出码仍为 0；非 TTY（管道 / 重定向 /
        // CI）下会话内出现未捕获错误则必须让退出码非 0，否则失败会被当成成功。
        None => repl(timeout, io::stdin().is_terminal()),
        Some("run") => {
            let path = args
                .next()
                .ok_or_else(|| anyhow::anyhow!("usage: tensorlab run <script.m>"))?;
            run_script(&path, timeout)
        }
        Some("snapshot") => {
            // tensorlab snapshot <out.tlsession> <script.m> — 运行后落盘 workspace
            let out = args
                .next()
                .ok_or_else(|| anyhow::anyhow!("usage: tensorlab snapshot <out.tlsession> <script.m>"))?;
            let path = args
                .next()
                .ok_or_else(|| anyhow::anyhow!("usage: tensorlab snapshot <out.tlsession> <script.m>"))?;
            run_then_snapshot(&out, &path, timeout)
        }
        Some("resume") => {
            // tensorlab resume <session.tlsession> <script.m> — 恢复后继续运行
            let session = args
                .next()
                .ok_or_else(|| anyhow::anyhow!("usage: tensorlab resume <session.tlsession> <script.m>"))?;
            let path = args
                .next()
                .ok_or_else(|| anyhow::anyhow!("usage: tensorlab resume <session.tlsession> <script.m>"))?;
            resume_and_run(&session, &path, timeout)
        }
        Some("bench") => {
            let rest: Vec<String> = args.collect();
            let no_jit = rest.iter().any(|arg| arg == "--no-jit");
            let aot = rest.iter().any(|arg| arg == "--aot");
            run_bench(!no_jit, aot)
        }
        Some("help") | Some("--help") | Some("-h") => {
            println!("{}", tl_toolbox::help_overview());
            Ok(())
        }
        Some("version") | Some("--version") => {
            println!(
                "TensorLab {} (kernel: RunMat 0.6.2)",
                env!("CARGO_PKG_VERSION")
            );
            Ok(())
        }
        Some(other) => Err(anyhow::anyhow!(
            "unknown command '{other}'. usage: tensorlab [run <script.m> | snapshot <out.tlsession> <script.m> | resume <session.tlsession> <script.m> | bench [--no-jit] [--aot] | help | version] [--timeout-ms <ms>] [--compat-mode matlab|runmat]"
        )),
    }
}

/// 解析 `--timeout-ms <ms>`（放在子命令前后均可，解析后从 argv 移除）。
///
/// 未显式指定时读 `TENSORLAB_RUN_TIMEOUT_MS`，再回落三端统一默认值
/// [`tl_commands::DEFAULT_RUN_TIMEOUT_MS`]（30 s）；`0` 表示不设超时。
fn take_timeout_arg(argv: &mut Vec<String>) -> Duration {
    let mut explicit_ms = None;
    let mut i = 0;
    while i < argv.len() {
        if argv[i] == "--timeout-ms" && i + 1 < argv.len() {
            if let Ok(ms) = argv[i + 1].parse::<u64>() {
                explicit_ms = Some(ms);
            }
            argv.drain(i..=i + 1);
            continue;
        }
        i += 1;
    }
    match explicit_ms {
        Some(ms) => Duration::from_millis(ms),
        None => tl_commands::run_timeout_from_env(),
    }
}

/// 超时退出码（coreutils `timeout` 约定），便于脚本/CI 区分「超时」与普通错误。
const TIMEOUT_EXIT_CODE: i32 = 124;

/// 硬超时宽限期：协作式取消（`tl_commands::with_timeout`）在 `timeout` 到点时
/// 置位内核中断标志；本兜底在 `timeout + HARD_TIMEOUT_GRACE` 仍未返回时直接
/// 以 124 退出。
///
/// **定性：防御性兜底（mitigation），不是缺陷修复。** 它只保证「CLI 不会永久
/// 挂死」，不代表内核可取消性有任何结论。
///
/// 宽限期取 5 s（而不是 1–2 s）：实测同机并发跑构建/对拍时，协作式取消虽然
/// 300 ms 就发出，但报告返回与打印可能被 CPU 饥饿推迟到秒级；宽限太短会导致
/// 兜底抢在协作式取消之前触发，丢掉 `[VM ... ms]` 诊断行并错误呈现为「无取消」。
/// 5 s 只在真正不响应中断时才落地，正常路径（实测 0.9–1.5 s 返回）不会误伤。
const HARD_TIMEOUT_GRACE: Duration = Duration::from_secs(5);

/// CLI 硬超时看门狗。
///
/// 正常情况下协作式取消先返回，本结构在作用域结束（Drop）时置位 `done`，
/// 看门狗线程随即自行退出，不做任何强制动作。只有到 `timeout + grace` 仍未
/// Drop（说明内核没响应中断）时，才由看门狗打印与协作式超时一致的 stderr
/// 并以退出码 124 结束进程——保证「真进程、真超时、真退出」。
struct HardDeadline {
    done: Arc<AtomicBool>,
}

impl HardDeadline {
    /// `timeout.is_zero()` 表示不设超时（与 `with_timeout` 语义一致），不武装看门狗。
    fn arm(timeout: Duration) -> Option<Self> {
        if timeout.is_zero() {
            return None;
        }
        let done = Arc::new(AtomicBool::new(false));
        let watch = Arc::clone(&done);
        let deadline = Instant::now() + timeout + HARD_TIMEOUT_GRACE;
        std::thread::Builder::new()
            .name("tl-cli-hard-deadline".into())
            .spawn(move || {
                while Instant::now() < deadline {
                    if watch.load(Ordering::Acquire) {
                        return; // 执行已在宽限期内结束（含协作式超时返回）
                    }
                    std::thread::sleep(Duration::from_millis(10));
                }
                if !watch.load(Ordering::Acquire) {
                    eprintln!(
                        "Error: execution timed out after {} ms",
                        timeout.as_millis()
                    );
                    std::process::exit(TIMEOUT_EXIT_CODE);
                }
            })
            .ok()?;
        Some(Self { done })
    }
}

impl Drop for HardDeadline {
    fn drop(&mut self) {
        self.done.store(true, Ordering::Release);
    }
}

fn exit_on_timeout(timed_out: bool, timeout: Duration) {
    if !timed_out {
        return;
    }
    eprintln!(
        "Error: execution timed out after {} ms",
        timeout.as_millis()
    );
    std::process::exit(TIMEOUT_EXIT_CODE);
}

/// 失败即退出：错误文本的**打印**已由 `print_report`（本文件 `Error{line}: {msg}`）完成一次，
/// 此处**只决定退出码**。三个 `*script` 子命令尾不得再 `eprintln` 同一份 `report.error`——
/// 那会让同一条错误消息在 stderr 出现两次（stderr 双写缺陷，归因见
/// `docs/review/2026-12-08-stderr-double-write/LAYER.md`）。
fn exit_if_failed(report: &tl_types::RunReport) {
    if report.error.is_some() {
        std::process::exit(1);
    }
}

fn run_script(path: &str, timeout: Duration) -> anyhow::Result<()> {
    let mut engine = engine()?;
    // 兜底看门狗必须先于执行武装：内核若不轮询中断标志，只有它能把进程拉出挂死。
    let _hard_deadline = HardDeadline::arm(timeout);
    let (report, timed_out) = run_file_with_timeout(&mut engine, path, timeout)?;
    let report = annotate_timeout(report, timed_out, timeout);
    print_report(&report);
    exit_on_timeout(timed_out, timeout);
    exit_if_failed(&report);
    Ok(())
}

/// `tensorlab snapshot`：运行脚本后把 workspace 字节级快照落盘（plan.md 4.2）。
fn run_then_snapshot(out: &str, path: &str, timeout: Duration) -> anyhow::Result<()> {
    let mut engine = engine()?;
    let _hard_deadline = HardDeadline::arm(timeout);
    let (report, timed_out) = run_file_with_timeout(&mut engine, path, timeout)?;
    let report = annotate_timeout(report, timed_out, timeout);
    print_report(&report);
    exit_on_timeout(timed_out, timeout);
    exit_if_failed(&report);
    let bytes = engine.snapshot_workspace()?;
    std::fs::write(out, &bytes)?;
    eprintln!(
        "workspace snapshot written: {} ({} bytes)",
        out,
        bytes.len()
    );
    Ok(())
}

/// `tensorlab resume`：从快照恢复 workspace 后继续运行脚本。
fn resume_and_run(session_file: &str, path: &str, timeout: Duration) -> anyhow::Result<()> {
    let mut engine = engine()?;
    let bytes = std::fs::read(session_file)?;
    engine.restore_workspace(&bytes)?;
    eprintln!(
        "workspace restored from {} ({} bytes)",
        session_file,
        bytes.len()
    );
    let _hard_deadline = HardDeadline::arm(timeout);
    let (report, timed_out) = run_file_with_timeout(&mut engine, path, timeout)?;
    let report = annotate_timeout(report, timed_out, timeout);
    print_report(&report);
    exit_on_timeout(timed_out, timeout);
    exit_if_failed(&report);
    Ok(())
}

fn run_bench(enable_jit: bool, aot: bool) -> anyhow::Result<()> {
    let mut engine = engine_with_jit(enable_jit)?;
    let dir = std::env::temp_dir().join("tensorlab-bench");
    std::fs::create_dir_all(&dir)?;
    std::fs::write(
        dir.join("tl_bench_loop.m"),
        "function s = tl_bench_loop(n)\n\
             s = 0;\n\
             for i = 1:n\n\
                 s = s + i;\n\
             end\n\
         end\n",
    )?;
    let dir_path = dir.to_string_lossy().replace('\\', "/");
    let setup = engine.run("<bench-setup>", &format!("addpath('{dir_path}');"));
    if let Some(err) = setup.error {
        anyhow::bail!("bench setup failed: {}", err.message);
    }

    let workloads: &[(&str, &str)] = &[
        (
            "script_loop_5k",
            "n = 5000 + (rand() > 2); benchmark = 0; for i = 1:n; benchmark = benchmark + i; end",
        ),
        (
            "function_calls_100",
            "m = 50 + (rand() > 2); benchmark = 0; for k = 1:100; benchmark = benchmark + tl_bench_loop(m); end",
        ),
        (
            "matmul_300",
            "A = ones(300); B = ones(300); for k = 1:5; C = A * B; end",
        ),
        (
            "fft_16k",
            "x = ones(1, 16384); for k = 1:20; y = fft(x); end",
        ),
        (
            "vector_math_100k",
            "x = (1:100000); for k = 1:10; y = sin(x) + cos(x); end",
        ),
    ];

    const WARMUP: usize = 10;
    const REPS: usize = 5;
    println!(
        "TensorLab JIT benchmark (RunMat 0.6.2, JIT {})",
        if enable_jit { "on" } else { "off" }
    );
    println!("workload             cold_ms  steady_ms    tier  speedup");
    for (name, src) in workloads {
        let mut cold = None;
        let mut jit = false;
        let mut steady = Vec::with_capacity(REPS);
        for run in 0..(WARMUP + REPS) {
            let report = engine.run(name, src);
            if let Some(err) = report.error {
                anyhow::bail!("benchmark {name} failed: {}", err.message);
            }
            if run == 0 {
                cold = Some(report.duration_ms);
            }
            jit |= report.used_jit;
            if run >= WARMUP {
                steady.push(report.duration_ms);
            }
        }
        let steady_ms = median(&steady);
        let cold_ms = cold.unwrap_or(steady_ms);
        let speedup = if steady_ms > 0.0 {
            cold_ms / steady_ms
        } else {
            1.0
        };
        println!(
            "{:<20} {:>8.1} {:>10.1} {:>7} {:>8.2}x",
            name,
            cold_ms,
            steady_ms,
            if jit { "JIT" } else { "VM" },
            speedup
        );
    }
    println!("\n注：JIT 采用分层编译，前 {WARMUP} 次为预热；steady_ms 取最后 {REPS} 次的中位数。");
    if aot {
        run_aot_probe(&mut engine, &dir)?;
    }
    let stats = engine.kernel_stats();
    println!(
        "内核统计：executions={} jit_compiled={} interpreter_fallback={} osr={} vectorized_regions={}",
        stats.total_executions,
        stats.jit_compiled,
        stats.interpreter_fallback,
        stats.native_osr_transfers,
        stats.vectorized_native_regions
    );
    println!(
        "MATLAB 对比请运行 bench/matlab_bench.m（同一 workload），记录到 docs/jit-benchmarks.md。"
    );
    Ok(())
}

fn run_aot_probe(engine: &mut Engine, dir: &std::path::Path) -> anyhow::Result<()> {
    let path = dir.join("tl_bench_loop.m").to_string_lossy().to_string();
    let compiled = match engine.compile_function_path(&path, "tl_bench_loop") {
        Ok(compiled) => compiled,
        Err(err) => {
            eprintln!("AOT 探针跳过：{err}");
            return Ok(());
        }
    };
    for _ in 0..3 {
        let _ = engine.invoke_compiled_function(&compiled, &[50.0]);
    }
    let started = std::time::Instant::now();
    let mut sum = 0.0;
    for _ in 0..100 {
        match engine.invoke_compiled_function(&compiled, &[50.0]) {
            Ok(value) => sum += value,
            Err(err) => {
                eprintln!("AOT 探针失败：{err}");
                return Ok(());
            }
        }
    }
    let total = started.elapsed().as_secs_f64() * 1000.0;
    println!(
        "AOT function calls: 100 × tl_bench_loop(50) = {total:.1} ms total, {:.3} ms/call (sum={sum})",
        total / 100.0
    );
    Ok(())
}

fn median(values: &[f64]) -> f64 {
    if values.is_empty() {
        return 0.0;
    }
    let mut sorted = values.to_vec();
    sorted.sort_by(|a, b| a.partial_cmp(b).unwrap_or(std::cmp::Ordering::Equal));
    sorted[sorted.len() / 2]
}

/// REPL。
///
/// `interactive == true`（stdin 是终端）时行为与历史一致：写错一行只打印错误、
/// 会话继续，正常退出（EOF / `exit` / `quit`）退出码恒为 0——交互场景不能因为
/// 一行写错就退。
///
/// `interactive == false`（stdin 是管道 / 重定向 / CI）时**只改退出码**：会话内
/// 出现过未捕获错误（含行超时）⇒ EOF 时以退出码 1 结束；全程无错 ⇒ 0。
/// 会话继续执行的语义两种模式完全一致（循环体内没有按 `interactive` 分支的
/// 行为），差别只在最后那次退出码决策 `repl_exit_code`。
fn repl(timeout: Duration, interactive: bool) -> anyhow::Result<()> {
    let mut engine = engine()?;
    println!(
        "TensorLab {} (kernel: RunMat 0.6.2) — type 'help' for host commands",
        env!("CARGO_PKG_VERSION")
    );
    let stdin = io::stdin();
    let mut stdout = io::stdout();
    let mut failed_lines = 0usize;
    loop {
        print!(">> ");
        stdout.flush()?;
        let mut line = String::new();
        let n = stdin.lock().read_line(&mut line)?;
        if n == 0 {
            println!();
            break; // EOF
        }
        let trimmed = line.trim();
        if matches!(trimmed, "exit" | "quit" | "exit()" | "quit()") {
            break;
        }
        // REPL 的一行也可能命中同一形状（例如整行只有 `while true; end`），
        // 同样需要硬超时兜底；行执行结束即 Drop，看门狗随之退出。
        let _hard_deadline = HardDeadline::arm(timeout);
        let (result, timed_out) = repl_line_at_with_timeout(&mut engine, trimmed, None, timeout);
        if timed_out {
            eprintln!(
                "Error: execution timed out after {} ms (workspace may be partially updated)",
                timeout.as_millis()
            );
        }
        if line_failed(&result, timed_out) {
            failed_lines += 1;
        }
        match result {
            CommandResult::None => {}
            CommandResult::Text(t) => {
                print!("{t}");
                if !t.ends_with('\n') {
                    println!();
                }
            }
            CommandResult::Report(r) => print_report(&r),
        }
    }
    let code = repl_exit_code(interactive, failed_lines);
    if code != 0 {
        eprintln!(
            "Error: {failed_lines} REPL line(s) failed in a non-interactive session \
             (stdin is not a terminal); exiting {code}"
        );
        std::process::exit(code);
    }
    Ok(())
}

/// 一行的执行结果是否算「未捕获错误」。只有 `Report` 且带 `error`，
/// 或该行命中超时（硬超时兜底 / 协作式取消）才算；宿主命令与正常回显不算。
fn line_failed(result: &CommandResult, timed_out: bool) -> bool {
    if timed_out {
        return true;
    }
    match result {
        CommandResult::Report(r) => r.error.is_some(),
        CommandResult::None | CommandResult::Text(_) => false,
    }
}

/// REPL 退出码：**交互（TTY）会话恒为 0**；非交互会话只在有失败行时非 0。
fn repl_exit_code(interactive: bool, failed_lines: usize) -> i32 {
    if interactive || failed_lines == 0 {
        0
    } else {
        1
    }
}

fn print_report(report: &tl_types::RunReport) {
    let mut out = String::new();
    for e in &report.events {
        match e {
            // Output 分支：**原样输出，不补换行**。
            //
            // 内核按调用逐条产出 output entry（`fprintf('a=%d',1)` 不带换行时，文本就是 `a=1`），
            // 若在这里补 `'\n'`，会把本该拼在同一行的多次 `fprintf` 切开。
            // 根因已定位在本处，**不在 fprintf**（内核产出的字节是忠实的），
            // 见 `docs/review/2026-12-08-fprintf-newline-localization.md`。
            //
            // 契约：必须与 `tl_types::RunReport::console_text()`（MCP / tl-commands / tl-toolbox 侧）
            // **逐字节一致**；两侧不同步 = CLI 与 MCP 分叉。
            StreamEntryPayload::Output { text } => out.push_str(text),
            // Error 侧**仍为行导向假设**（其文本本就带 `'\n'`，此处补换行兜底未带换行的极端情形）：
            // 刻意**不**与 Output 分支对称修改——错误文本按行导向拼接到 stdout 是既有行为，
            // 改成原样会把 stderr 的相邻错误粘连。
            StreamEntryPayload::Error { text } => {
                out.push_str(text);
                if !text.ends_with('\n') {
                    out.push('\n');
                }
            }
            StreamEntryPayload::ClearConsole => out.clear(),
        }
    }
    print!("{out}");
    if let Some(err) = &report.error {
        let line = err.line.map(|l| format!(" (line {l})")).unwrap_or_default();
        eprintln!("Error{line}: {}", err.message);
    }
    for w in &report.warnings {
        eprintln!("Warning: {}", w.message);
    }
    let tier = if report.used_jit { "JIT" } else { "VM" };
    eprintln!("[{tier} {:.1} ms]", report.duration_ms);
}

#[cfg(test)]
mod repl_exit_code_tests {
    use super::*;

    #[test]
    fn interactive_session_always_exits_zero_even_after_errors() {
        // TTY 交互口径不变：写错一行不终结会话，正常退出（EOF/exit）仍是 0。
        for n in [0usize, 1, 3] {
            assert_eq!(repl_exit_code(true, n), 0, "interactive, failed_lines={n}");
        }
    }

    #[test]
    fn non_interactive_clean_session_exits_zero() {
        assert_eq!(repl_exit_code(false, 0), 0);
    }

    #[test]
    fn non_interactive_session_with_failed_lines_exits_one() {
        assert_eq!(repl_exit_code(false, 1), 1);
        assert_eq!(repl_exit_code(false, 3), 1);
    }

    #[test]
    fn host_commands_and_plain_echo_are_not_failures() {
        assert!(!line_failed(&CommandResult::None, false));
        assert!(!line_failed(
            &CommandResult::Text("vars\n".to_string()),
            false
        ));
    }

    #[test]
    fn line_timeout_counts_as_failure() {
        // 行超时（协作式取消或硬超时兜底）同样属于会话内失败。
        assert!(line_failed(&CommandResult::None, true));
        assert!(line_failed(&CommandResult::Text("x".to_string()), true));
    }
}

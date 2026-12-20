//! TensorLab 桌面端 — Tauri 2 应用。
//!
//! 架构：UI（HTML/JS）通过 `run`/`vars`/`stop` 命令与引擎线程通信。
//! Engine 独占一条 64 MiB 大栈工作线程（RunMat 内核 parser/eval 深递归
//! 需要大栈；主线程与 Tauri 线程池默认栈不够），Tauri 命令经 mpsc 转发。
//! 图窗由前端用内联 SVG 渲染器绘制 FigureScene（不依赖外部 CDN）。

use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::mpsc::{self, Sender};
use std::sync::Arc;
use std::time::Duration;
use tauri::{Emitter, State};
use tl_commands::{repl_line_at_debug, CommandResult, Engine};
use tl_types::{DiagnosticPayload, RunReport, StreamEntryPayload};

/// 发往引擎线程的请求（reply 用于同步取回结果）
enum EngineRequest {
    Run {
        source: String,
        /// 编辑器当前文件的磁盘路径；有值时用同名 Text 请求加载同目录 classdef。
        path: Option<String>,
        /// 本次执行的超时（三端统一默认 30 s，见 `tl_commands::DEFAULT_RUN_TIMEOUT_MS`）。
        timeout: Duration,
        reply: mpsc::Sender<RunReport>,
    },
    Vars {
        reply: mpsc::Sender<Vec<tl_types::VariableInfo>>,
    },
}

struct AppState {
    tx: Sender<EngineRequest>,
    /// 内核协作式中断句柄：`stop` 命令直接置位，不经过 mpsc —— 长任务期间引擎
    /// 线程正阻塞在 `run` 内，只有这条旁路能让内核读到停止信号。
    interrupt: Option<Arc<AtomicBool>>,
    /// stop 是否"已请求且尚未被下一次 run 重置"（`stop_state` 命令读它）。
    stop_requested: Arc<AtomicBool>,
    /// 三端统一默认 30 s；可用 `TENSORLAB_RUN_TIMEOUT_MS` 覆盖。
    timeout: Duration,
}

/// 启动引擎工作线程（64 MiB 栈）。
///
/// 返回 `(请求发送端, 中断句柄)`；句柄在内核构造成功后回传，供 `stop` 直接置位
/// （内核在每次 run 开始时自己清零，宿主无需复位）。
fn spawn_engine_thread(
    stop_requested: Arc<AtomicBool>,
) -> (Sender<EngineRequest>, Option<Arc<AtomicBool>>) {
    let (tx, rx) = mpsc::channel::<EngineRequest>();
    let (ready_tx, ready_rx) = mpsc::channel::<Option<Arc<AtomicBool>>>();
    std::thread::Builder::new()
        .name("tensorlab-engine".into())
        .stack_size(64 * 1024 * 1024)
        .spawn(move || {
            let mut engine = match Engine::new() {
                Ok(engine) => engine,
                Err(err) => {
                    let _ = ready_tx.send(None);
                    // 初始化失败时保留线程存活，把错误回传给每个请求，避免静默空白。
                    let message = format!("engine init failed: {err}");
                    for req in rx {
                        match req {
                            EngineRequest::Run { reply, .. } => {
                                let _ = reply.send(engine_error_report(&message));
                            }
                            EngineRequest::Vars { reply } => {
                                let _ = reply.send(Vec::new());
                            }
                        }
                    }
                    return;
                }
            };
            let _ = ready_tx.send(Some(engine.interrupt_handle()));
            for req in rx {
                match req {
                    EngineRequest::Run {
                        source,
                        path,
                        timeout,
                        reply,
                    } => {
                        // 新一次 run：上一次 stop 的"已请求"状态在此失效（内核在 run
                        // 开始时也会清零中断标志）。
                        stop_requested.store(false, Ordering::SeqCst);
                        // 存在断点时走插桩调试路径（run_debugged*），否则走带超时的普通执行
                        let debug = tl_commands::debug::has_breakpoints();
                        let (result, timed_out) = if debug {
                            (
                                repl_line_at_debug(&mut engine, &source, path.as_deref()),
                                false,
                            )
                        } else {
                            tl_commands::repl_line_at_with_timeout(
                                &mut engine,
                                &source,
                                path.as_deref(),
                                timeout,
                            )
                        };
                        let report = match result {
                            CommandResult::Report(r) => r,
                            CommandResult::Text(t) => {
                                let mut r = RunReport::default();
                                r.events
                                    .push(tl_types::StreamEntryPayload::Output { text: t });
                                r
                            }
                            CommandResult::None => RunReport::default(),
                        };
                        let _ =
                            reply.send(tl_commands::annotate_timeout(report, timed_out, timeout));
                    }
                    EngineRequest::Vars { reply } => {
                        let _ = reply.send(engine.variables());
                    }
                }
            }
        })
        .expect("spawn engine thread");
    let interrupt = ready_rx.recv().ok().flatten();
    (tx, interrupt)
}

/// 执行编辑器缓冲。
///
/// 用 `async` + `spawn_blocking`：命令体要阻塞等引擎线程回包，若占用 Tauri 的
/// 同步命令线程，`debug_resume` / `stop` 可能排不到线程而看起来"死机"。
#[tauri::command]
async fn run(
    state: State<'_, AppState>,
    source: String,
    path: Option<String>,
) -> Result<RunReport, String> {
    // 调试暂停期间引擎线程被 __tl_debug__ 钩子占住，新请求会死等 —— 直接拒绝。
    if tl_commands::debug::is_paused() {
        return Ok(engine_error_report(
            "debugger is paused (dbcont/dbstep/dbquit to resume)",
        ));
    }
    let tx = state.tx.clone();
    let timeout = state.timeout;
    let joined = tauri::async_runtime::spawn_blocking(move || {
        let (reply_tx, reply_rx) = mpsc::channel();
        let _ = tx.send(EngineRequest::Run {
            source,
            path,
            timeout,
            reply: reply_tx,
        });
        match reply_rx.recv() {
            Ok(report) => report,
            Err(_) => engine_error_report("engine thread stopped"),
        }
    })
    .await;
    Ok(joined.unwrap_or_else(|e| engine_error_report(&format!("run task failed: {e}"))))
}

/// 设置断点（编辑器 gutter 点击后整表同步）。
#[tauri::command]
fn debug_set_breakpoints(lines: Vec<u32>) {
    tl_commands::debug::set_breakpoints(lines);
}

/// 当前暂停行号（1-based）；未暂停为 `null`。
///
/// 前端在运行期间轮询本命令驱动调试 UI —— 不依赖事件通道是否可用，
/// 保证"引擎已暂停"一定被 UI 感知（否则用户只看到卡住的 Run）。
#[tauri::command]
fn debug_state() -> Option<u32> {
    tl_commands::debug::paused_line()
}

/// 调试恢复：continue（dbcont）/ step（dbstep）/ stop（dbquit）。
#[tauri::command]
fn debug_resume(mode: String) {
    let mode = match mode.as_str() {
        "step" => tl_commands::debug::ResumeMode::Step,
        "stop" => tl_commands::debug::ResumeMode::Stop,
        _ => tl_commands::debug::ResumeMode::Run,
    };
    tl_commands::debug::resume(mode);
}

#[tauri::command]
fn stop(state: State<AppState>) -> bool {
    // 调试暂停时引擎线程被调试钩子占住，Stop 必须走 dbquit 通道才生效
    if tl_commands::debug::is_paused() {
        tl_commands::debug::resume(tl_commands::debug::ResumeMode::Stop);
        return true;
    }
    // 旁路置位：引擎线程此刻阻塞在 `run` 内，mpsc 消息读不到；中断标志会被
    // 内核在下一个指令/语句边界读到（`runmat-vm` 的 is_cancelled 检查）。
    //
    // stop 的三态在这里可观测：
    // - 已请求：本函数置位并返回 `true`（`stop_state()` 也随之为 `true`）；
    // - 已生效：本次 `run` 返回的报告里带 `ExecutionCancelled` / `TensorLab:Timeout` 诊断；
    // - 已被下一次 run 重置：`run` 处理开头清零本标志，内核在 run 开始时也会清零
    //   中断标志（`runmat-core/src/session/run.rs:477`）。
    match &state.interrupt {
        Some(interrupt) => {
            interrupt.store(true, Ordering::SeqCst);
            state.stop_requested.store(true, Ordering::SeqCst);
            true
        }
        // 引擎初始化失败：没有句柄可置位，明确回报"未请求"。
        None => false,
    }
}

/// stop 请求状态：`true` = 已请求且尚未被下一次 run 重置（UI 可轮询，不改渲染逻辑）。
#[tauri::command]
fn stop_state(state: State<AppState>) -> bool {
    state.stop_requested.load(Ordering::SeqCst)
}

#[tauri::command]
fn vars(state: State<AppState>) -> Vec<tl_types::VariableInfo> {
    let (reply_tx, reply_rx) = mpsc::channel();
    let _ = state.tx.send(EngineRequest::Vars { reply: reply_tx });
    match reply_rx.recv() {
        Ok(vars) => vars,
        Err(_) => {
            eprintln!("warning: engine thread stopped; variable list unavailable");
            Vec::new()
        }
    }
}

/// 应用信息（About 对话框）：版本以 Cargo 包版本为唯一来源。
#[derive(serde::Serialize)]
struct AppInfo {
    version: &'static str,
    kernel: &'static str,
    compat: &'static str,
    license: &'static str,
}

#[tauri::command]
fn app_info() -> AppInfo {
    AppInfo {
        version: env!("CARGO_PKG_VERSION"),
        kernel: "RunMat 0.6.2",
        compat: "MATLAB R2026a",
        license: "MIT",
    }
}

/// 读取 m 脚本（路径来自原生打开对话框，故直接 std::fs，不走 fs 插件权限）
#[tauri::command]
fn read_text_file(path: String) -> Result<String, String> {
    std::fs::read_to_string(&path).map_err(|e| format!("cannot read {path}: {e}"))
}

/// 保存 m 脚本（路径来自原生保存对话框）
#[tauri::command]
fn write_text_file(path: String, contents: String) -> Result<(), String> {
    std::fs::write(&path, contents).map_err(|e| format!("cannot write {path}: {e}"))
}

fn engine_error_report(message: &str) -> RunReport {
    RunReport {
        events: vec![StreamEntryPayload::Output {
            text: format!("engine error: {message}"),
        }],
        error: Some(DiagnosticPayload {
            identifier: Some("TensorLab:Engine".to_string()),
            message: message.to_string(),
            line: None,
            callstack: Vec::new(),
            severity: "error".to_string(),
        }),
        ..Default::default()
    }
}

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn start_app() {
    let stop_requested = Arc::new(AtomicBool::new(false));
    let (tx, interrupt) = spawn_engine_thread(Arc::clone(&stop_requested));
    tauri::Builder::default()
        .plugin(tauri_plugin_dialog::init())
        .setup(|app| {
            // 调试暂停事件：内核 __tl_debug__ 钩子在引擎线程上通知，转发给前端
            let handle = app.handle().clone();
            tl_commands::debug::set_listener(std::sync::Arc::new(move |ev| {
                let _ = handle.emit("debug-paused", ev.line);
            }));
            Ok(())
        })
        .manage(AppState {
            tx,
            interrupt,
            stop_requested,
            timeout: tl_commands::run_timeout_from_env(),
        })
        .invoke_handler(tauri::generate_handler![
            run,
            stop,
            stop_state,
            vars,
            app_info,
            read_text_file,
            write_text_file,
            debug_set_breakpoints,
            debug_state,
            debug_resume
        ])
        .run(tauri::generate_context!())
        .expect("error while running tauri application");
}

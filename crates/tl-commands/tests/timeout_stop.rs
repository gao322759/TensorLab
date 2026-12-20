//! 执行超时 / 停止的集成测试（P1-6）。
//!
//! 内核 parser/eval 的深递归需要大栈，因此每个用例都在 64 MiB 栈线程里建
//! `Engine`（与 CLI / 桌面 / MCP 的启动方式一致）。
//!
//! 中断语义：宿主置位内核的 `Arc<AtomicBool>` 中断标志后，内核在下一个指令/
//! 语句边界读到并退出（`runmat-vm` 的 `is_cancelled` 检查），所以
//! `while true; end` 也能在 2 s 内停下，而不是靠杀线程。

use std::sync::atomic::Ordering;
use std::time::{Duration, Instant};
use tl_commands::Engine;

fn on_engine_thread<F: FnOnce() + Send + 'static>(f: F) {
    std::thread::Builder::new()
        .stack_size(64 * 1024 * 1024)
        .spawn(f)
        .expect("spawn engine thread")
        .join()
        .expect("engine thread panicked");
}

/// `stop`：宿主直接置位中断标志，长循环必须在 2 s 内退出。
#[test]
fn stop_interrupts_infinite_loop_within_two_seconds() {
    on_engine_thread(|| {
        let mut engine = Engine::new().expect("engine init");
        let interrupt = engine.interrupt_handle();
        let stopper = std::thread::spawn(move || {
            std::thread::sleep(Duration::from_millis(300));
            interrupt.store(true, Ordering::SeqCst);
        });

        let started = Instant::now();
        let report = engine.run("t", "while true; end");
        let elapsed = started.elapsed();
        stopper.join().expect("stopper thread");

        assert!(
            elapsed < Duration::from_secs(2),
            "stop 未在 2s 内生效：{elapsed:?}"
        );
        assert!(
            report.error.is_some() || report.console_text().to_lowercase().contains("cancel"),
            "中断后应有错误/取消诊断，实际控制台: {:?}",
            report.console_text()
        );
    });
}

/// 超时：看门狗到点置位中断标志，`run` 必须返回 `timed_out = true` 而不是挂死。
#[test]
fn timeout_returns_instead_of_hanging() {
    on_engine_thread(|| {
        let mut engine = Engine::new().expect("engine init");
        let timeout = Duration::from_millis(300);

        let started = Instant::now();
        let (report, timed_out) =
            tl_commands::with_timeout(&mut engine, timeout, |e| e.run("t", "while true; end"));
        let elapsed = started.elapsed();
        let report = tl_commands::annotate_timeout(report, timed_out, timeout);

        assert!(timed_out, "看门狗未触发");
        assert!(
            elapsed < Duration::from_secs(2),
            "超时后未及时返回：{elapsed:?}"
        );
        assert!(report.error.is_some(), "超时运行必须带错误诊断");
    });
}

/// 短任务不得被超时误伤（看门狗正常退出）。
#[test]
fn timeout_does_not_fire_for_short_runs() {
    on_engine_thread(|| {
        let mut engine = Engine::new().expect("engine init");
        let (report, timed_out) =
            tl_commands::with_timeout(&mut engine, Duration::from_millis(500), |e| {
                e.run("t", "x = 1;")
            });
        assert!(!timed_out, "短任务不该超时");
        assert!(report.error.is_none(), "{:?}", report.error);
    });
}

//! P1-6 前置：`Engine::interrupt_handle()` 的因果断言。
//!
//! 目的：证明新访问器暴露的 `Arc<AtomicBool>` 与内核**内部同一个**中断标志，
//! 而不是一个孤立的新原子量：
//!   - `Engine::cancel()`（内部 `session.cancel_execution()` → `interrupt_flag.store(true)`）
//!     必须能通过句柄被观察到；
//!   - 反向：直接 `handle.store(true)` 后，`cancel()` 的语义不需要再走一遍，
//!     说明两者是同一份状态（同一 `Arc` 分配）。
//!
//! 不做的事：不在本测试里发起长任务再中断（那需要真实 run 与线程编排，
//! 属于 p1-6 主体在 app 层的验收，不在 L2 的 slice 内）。
//!
//! 运行（仓库根）：`cargo test -p tl-kernel --test p1_6_interrupt_handle -- --nocapture`

use std::sync::atomic::Ordering;
use std::sync::Mutex;
use tl_kernel::Engine;

/// 中断标志是内核进程级/会话级状态，串行化避免与其它 canary 的 run 互相干扰。
static KERNEL_LOCK: Mutex<()> = Mutex::new(());

#[test]
fn interrupt_handle_shares_the_kernel_cancel_flag() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let engine = Engine::new().expect("engine");

    let handle = engine.interrupt_handle();
    // 新建引擎、尚未 cancel：标志必须是 false（否则说明句柄指向了错误状态）。
    assert!(
        !handle.load(Ordering::Relaxed),
        "fresh engine must start un-cancelled"
    );

    // 方向 1：Engine::cancel() → 句柄可观察为 true（同一 Arc）。
    engine.cancel();
    assert!(
        handle.load(Ordering::Relaxed),
        "Engine::cancel() must be visible through interrupt_handle()"
    );

    // 反向清理：直接复位句柄，供后续同进程测试使用；顺带证明写入方向也通。
    handle.store(false, Ordering::Relaxed);
    assert!(
        !handle.load(Ordering::Relaxed),
        "clearing the handle must take effect (same atomic allocation)"
    );

    // 方向 2：再次通过句柄置位，保持与 cancel() 相同的语义（供 run 边界检查读取）。
    handle.store(true, Ordering::Relaxed);
    assert!(
        handle.load(Ordering::Relaxed),
        "handle must be writable from the owning thread"
    );
    handle.store(false, Ordering::Relaxed);
}

#[test]
fn interrupt_handle_is_cheap_to_clone_across_threads() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let engine = Engine::new().expect("engine");
    let handle = engine.interrupt_handle();

    // 模拟桌面/MCP 侧：另一个线程持有句柄并在不借用 Engine 的情况下置位。
    let remote = handle.clone();
    let joiner = std::thread::spawn(move || {
        remote.store(true, Ordering::Relaxed);
    });
    joiner.join().expect("remote cancel thread");

    assert!(
        handle.load(Ordering::Relaxed),
        "a handle cloned to another thread must still target the kernel's cancel flag"
    );
    handle.store(false, Ordering::Relaxed);
}

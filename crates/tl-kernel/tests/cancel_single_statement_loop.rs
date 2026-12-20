//! 内核可取消性 canary：**单语句空体恒真循环**必须响应中断。
//!
//! 来源：app-ide-lead 2026-12-06 的跨层上报（L8 → L0–L2），后经双方实验条件对齐，
//! 定性为「当时不复现（陈旧二进制误判）」，但用例本身有保留价值 —— 它固定的是
//! 「中断标志一定能被执行中的单元读到」这条内核契约（MATLAB ^C 语义的等价物）。
//!
//! 形状（历史上唯一被怀疑漏读中断标志的形状族）：
//! ```text
//! while true; end
//! ```
//! 即「整脚本只有一条、空循环体、恒真条件」。
//!
//! ## 为什么放在 tl-kernel（而不是 app 层）
//! 本测试**不经 CLI 兜底**（不碰 `apps/tl-cli` 的硬看门狗），只用
//! `Engine::run` + `Engine::interrupt_handle()`，因此它断言的是**内核自身**的可取消性；
//! 与 `p1_6_interrupt_handle.rs`（只断言标志同一性、明确不发起长任务）互补：
//! 那条证「标志是同一份」，这条证「执行路径真的会读它」。
//!
//! ## 看门狗（必须保留）
//! 若内核回退到「不回读标志」，`engine.run` 会**永久挂死**；Rust 无法从外部 kill 线程，
//! 所以这里用 `mpsc::recv_timeout` 做**测试内看门狗**：超时即断言失败
//! （libtest 主线程结束后进程退出，挂住的 worker 线程随进程回收，不会拖死 CI）。
//! 不要去掉看门狗、也不要把它改回「直接 join」。
//!
//! ## 为什么在 worker 线程里创建 Engine
//! `Engine` 内含 `RunMatSession` → `GcHandle`，**不是 `Send`**，不能跨线程移动
//! （2026-12-07 首次编译即 E0277：`Engine` cannot be sent between threads safely）。
//! 因此由 worker 线程自行 `Engine::new()`，只把 `Arc<AtomicBool>` 中断句柄
//! （`Send`）经 channel 交回主线程，由主线程置位 —— 这与桌面端 / MCP 侧
//! 「另一个线程持有句柄取消」的真实拓扑一致。
//!
//! 运行（仓库根）：
//! ```text
//! cargo test -p tl-kernel --test cancel_single_statement_loop -- --nocapture
//! ```

use std::sync::atomic::Ordering;
use std::sync::{mpsc, Mutex};
use std::time::{Duration, Instant};

use tl_kernel::Engine;
use tl_types::StreamEntryPayload;

/// 内核的取消标志是进程/会话级状态；串行化避免与其它 canary 的 run 互相干扰。
static KERNEL_LOCK: Mutex<()> = Mutex::new(());

/// 从置位取消算起，run 应在此期限内返回（远小于看门狗，留足调度抖动余量）。
const CANCEL_DEADLINE: Duration = Duration::from_secs(2);

/// 测试内看门狗：超过该时限仍无结果 ⇒ 判定「未响应取消」。
const WATCHDOG: Duration = Duration::from_secs(6);

/// 置位取消前的等待：给 `engine.run` 足够时间真正进入循环。
const CANCEL_DELAY: Duration = Duration::from_millis(300);

fn assert_cancellable(case: &'static str, body: &'static str) {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());

    let (handle_tx, handle_rx) = mpsc::channel();
    let (result_tx, result_rx) = mpsc::channel::<(Duration, String)>();

    let worker = std::thread::Builder::new()
        .name(format!("cancel-canary-{case}"))
        .stack_size(64 * 1024 * 1024) // 内核需要大栈
        .spawn(move || {
            let mut engine = Engine::new().expect("engine");
            // 只交出 `Arc<AtomicBool>`（Send）；Engine 本身留在本线程。
            if handle_tx.send(engine.interrupt_handle()).is_err() {
                return; // 主线程已放弃
            }
            let started = Instant::now();
            let report = engine.run("<cancel-canary>", body);
            let elapsed = started.elapsed();

            // 取消必须留下可观测诊断：`error` 是「首个 Error 级诊断」，
            // 但取消也可能只落在 events 的 Error 流里，两者合并判定，避免误报。
            let mut diagnostics = String::new();
            if let Some(err) = report.error {
                diagnostics.push_str(&err.message);
            }
            for entry in &report.events {
                if let StreamEntryPayload::Error { text } = entry {
                    diagnostics.push('\n');
                    diagnostics.push_str(text);
                }
            }
            // 接收端可能已因看门狗放弃；忽略 send 失败。
            let _ = result_tx.send((elapsed, diagnostics));
        })
        .expect("spawn kernel thread");

    let interrupt = match handle_rx.recv_timeout(WATCHDOG) {
        Ok(handle) => handle,
        Err(_) => {
            panic!("case '{case}': worker 未在 {WATCHDOG:?} 内交出中断句柄（Engine::new 卡住？）")
        }
    };

    std::thread::sleep(CANCEL_DELAY);
    interrupt.store(true, Ordering::SeqCst);

    match result_rx.recv_timeout(WATCHDOG) {
        Ok((elapsed, diagnostics)) => {
            assert!(
                elapsed < CANCEL_DELAY + CANCEL_DEADLINE,
                "case '{case}': 取消在 run 开始后 {CANCEL_DELAY:?} 置位，但 run 共用了 {elapsed:?} 才返回\
                 （上限 {:?}）——执行路径未及时回读中断标志",
                CANCEL_DELAY + CANCEL_DEADLINE,
            );
            assert!(
                !diagnostics.trim().is_empty(),
                "case '{case}': 取消后必须产生可观测诊断（error 与 Error 流均为空），\
                 实际 body={body:?}；否则「静默返回」会掩盖取消语义",
            );
            worker
                .join()
                .expect("kernel thread must finish after cancel");
        }
        Err(_) => panic!(
            "case '{case}': 置位取消后超过 {WATCHDOG:?} 仍未返回——内核未响应中断（body={body:?}）。\
             这不是环境抖动：看门狗已按 6s 放宽；请查紧凑空体循环是否回读中断标志。\
             注意：测试进程退出时会回收该 worker 线程，CI 不会永久卡住。",
        ),
    }
}

/// 主用例（app-ide-lead 上报形状）：整脚本只有一条空体恒真 while。
#[test]
fn cancel_handles_single_statement_empty_while_true() {
    assert_cancellable("single empty while true", "while true; end");
}

/// 对照 1：循环体非空（历史观测里这一形状本来就正常，防止回归时误判）。
#[test]
fn cancel_handles_while_with_body() {
    assert_cancellable("while true with body", "while true; x = 1; end");
}

/// 对照 2：前面有一条无关语句（回归时若只有「单语句」形状坏，能立刻区分）。
#[test]
fn cancel_handles_while_after_leading_statement() {
    assert_cancellable("leading statement", "y = 0;\nwhile true; end\n");
}

/// 对照 3：空体但非恒真的大范围 for（同属「空体紧凑循环」家族）。
#[test]
fn cancel_handles_empty_for_over_huge_range() {
    assert_cancellable("empty for 1e12", "for i = 1:1e12; end");
}

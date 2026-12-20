//! `TL-L5-NO-FAKE-ECHO` canary：钉住「**失败语句不得产出公共结果值**」这条**语义**。
//!
//! ---
//! ## ⚠️ 为什么本文件在 `tl-kernel/tests/`，而不是 `runmat-core/tests/`
//!
//! 1. **为什么在这里**：`third_party/runmat` 的 crate **不是 TensorLab 工作区成员**
//!    （根 `Cargo.toml` 的 `members` 只列 `crates/*` / `apps/*` / `tools/xtask`），其 manifest
//!    是发布态（依赖走 registry + 根 `[patch.crates-io]`）。因此写在 `runmat-core` 内部的
//!    `#[cfg(test)]` 或 `runmat-core/tests/*.rs` 的用例，在本仓库 **永远不会被执行**——
//!    那不是 canary，只是"看起来有检查"的书面假绿（同一类病：有检查、没跑）。
//!    `tl-kernel` 是唯一被允许 `use runmat_core` 的工作区成员，且跑的是与二进制
//!    **同一条依赖链**（含根 `[patch.crates-io]`）的 runmat-core ⇒ 只有放这里才会真跑。
//!
//! 2. **谁不要动**：**不要**为了"目录整齐 / 就近原则"把本文件搬进
//!    `third_party/runmat/runmat-core/tests/`。搬走即**永久失效且无人会叫**——
//!    搬动 = 删除 canary，只是看起来还在。
//!
//! 3. **它钉的是什么**：`run.rs` 里 `public_value`（→ `ExecutionOutcome.flow`
//!    → `durable_workspace_value()` → `SessionExecutionResult.value`）在执行失败时
//!    **必须是 `None`**。若有人把 `public_value` 里的 `error.is_some()` 去掉，
//!    ①~④ 四例会立刻变红。断言的是**语义**，不是打印文本（打印形态正是本轮在改的东西，
//!    追着它断言会随实现漂移而失效）。
//!
//! ## 外部依赖点（非公开稳定 API，改名即编译失败）
//!
//! - `runmat_core::execute_text_request_for_testing`：**runmat-core 的测试专用入口**
//!   （`runmat-core/src/lib.rs:41` 注释自述 "Test-only helper"，`#[cfg(not(wasm32))]` 门控）。
//!   它若改名 / 被 `#[cfg(test)]` 掉，本文件**编译失败**——这比"用例静默不跑"好，
//!   但要清楚：它不是承诺稳定的公开 API，上游升级时需同步本文件。
//! - `runmat_core::RunMatSession::with_options(enable_jit, ..)`：与 `tl-kernel::Engine::with_jit`
//!   同一构造路径。
//!
//! ---
//!
//! 运行（仓库根，**先跑这一条再看别处**）：
//! ```text
//! cargo test -p tl-kernel --test no_fake_echo_semantics -- --nocapture
//! ```

use std::sync::Mutex;

use runmat_core::execute_text_request_for_testing;
use runmat_core::RunMatSession;

/// 内核会话级状态（GC / 全局 console 缓冲 / workspace）需要串行化，
/// 与 `k44_arity.rs`、`k28_continue_semantics.rs` 保持同一约定。
static KERNEL_LOCK: Mutex<()> = Mutex::new(());

/// 执行一段源码，返回 (是否失败, 公共结果值是否为 None)。
///
/// 失败既可能以 `Ok(result)` + `result.error = Some(..)` 的形态出现（运行时诊断），
/// 也可能以 `Err(..)` 出现；两种都算「失败」，但**只有前者能观察 `value`**。
fn failed_and_value_is_none(source: &str) -> (bool, bool) {
    let mut session = RunMatSession::with_options(false, false).expect("session");
    match execute_text_request_for_testing(&mut session, source) {
        Ok(result) => (
            result.error.is_some(),
            result.value.is_none(),
        ),
        // 顶层 RunError 形态：没有 SessionExecutionResult 可观察，按「失败且无值」记。
        Err(_) => (true, true),
    }
}

fn succeeded_value_is_one(source: &str) -> bool {
    let mut session = RunMatSession::with_options(false, false).expect("session");
    let result = execute_text_request_for_testing(&mut session, source).expect("no top-level error");
    assert!(result.error.is_none(), "{source:?} 不该报错");
    matches!(
        result.value,
        Some(runmat_value::Value::Num(v)) if (v - 1.0).abs() < 1e-12
    )
}

#[test]
fn failed_assignment_yields_no_public_value() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    // 赋值目标存在、但右侧抛错 ⇒ 未赋值槽的占位 0 曾被当成公共结果值。
    let (failed, value_none) = failed_and_value_is_none("y = error('boom')");
    assert!(failed, "y = error('boom') 必须失败");
    assert!(
        value_none,
        "失败语句不得产出公共结果值：`SessionExecutionResult.value` 必须为 None（占位 0 不算值）"
    );
}

#[test]
fn failed_call_assignment_yields_no_public_value() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let (failed, value_none) = failed_and_value_is_none("z = no_such_fn_xyz_1234()");
    assert!(failed, "调用未定义函数必须失败");
    assert!(
        value_none,
        "调用失败时不得产出公共结果值（占位 0 曾被当成 z 的值）"
    );
}

#[test]
fn failed_expression_statement_yields_no_public_value() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    // 反向护栏：纯表达式失败本来就不该有值，防「顺手放开抑制」把它变成 Some(0)。
    let (failed, value_none) = failed_and_value_is_none("error('boom')");
    assert!(failed, "error('boom') 必须失败");
    assert!(value_none, "纯表达式失败不得产出公共结果值");
}

#[test]
fn partial_failure_yields_no_public_value() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    // 前一条语句成功、后一条失败：**公共结果值属于最后一条语句**，失败 ⇒ None。
    // 注意：这条**不**断言 `x` 在工作区里的值（`run` 路径回显取未同步槽是另一缺陷，
    // 归 `TL-L5-RUN-PATH-STALE-SLOT`），只管公共取值口。
    let (failed, value_none) = failed_and_value_is_none("x = 1\ny = error('boom')");
    assert!(failed, "含失败语句的输入必须失败");
    assert!(value_none, "失败输入的公共结果值必须为 None");
}

#[test]
fn successful_assignment_still_yields_public_value() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    // 正向对照：成功路径不得被「失败抑制」误伤。
    assert!(
        succeeded_value_is_one("x = 1"),
        "成功语句必须照常产出公共结果值（防抑制过头）"
    );
}

#[test]
fn semicolon_suppressed_assignment_yields_no_public_value() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    // 既有语义（P7 之前就如此），一并钉住：分号抑制 ⇒ 无公共结果值，与失败抑制互不干扰。
    let (failed, value_none) = failed_and_value_is_none("x = 1;");
    assert!(!failed, "x = 1; 不该失败");
    assert!(value_none, "分号抑制时不得产出公共结果值");
}

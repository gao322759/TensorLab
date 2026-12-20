//! K12 判定探针：**链接期** `inventory::submit!` 注册的宿主函数，能否被 m 代码按名调用？
//!
//! 背景（`deliverables/08-l6-mex.md` §2.3）：`docs/gaps.md` K12 原话说「无宿主函数注册 API
//! …… 不能注册宿主函数」，但 `crates/tl-kernel/src/debug.rs:228` 在生产代码里就用
//! `inventory::submit!(runmat_builtins::BuiltinFunction::new(...))` 注册了 `__tl_debug__`。
//! 两者是否矛盾，**静态无法定论**：需要一次真实编译 + 运行才能坐实。
//!
//! 本文件就是那个实验（复刻 `debug.rs:223-243` 的注册方式，函数名换成 `tl_mexprobe`）。
//!
//! ## 前置
//! - Rust 工具链 + 本仓库可编译（`cargo test -p tl-kernel --test mex_probe`）。
//! - 不需要 MATLAB / Octave / 真实 `.mex*` 二进制：探针只验证**注册-解析-调用**链路。
//!
//! ## 运行
//! ```text
//! cargo test -p tl-kernel --test mex_probe -- --nocapture
//! ```
//!
//! ## 两种预期输出与对应判定（判据写在测试里，不靠人眼）
//! - 打印 `K12-VERDICT: callable` 且 `x == 42`
//!   ⇒ **K12「不能注册宿主函数」为假**：链接期 `inventory` 扩展点可被 m 代码调到；
//!     K12 只能收窄为「无**运行期**注册 API，有链接期扩展开口」。
//! - 打印 `K12-VERDICT: undefined` 且错误文本含 `Undefined function: tl_mexprobe`
//!   ⇒ **K12「不能注册宿主函数」为真**：`BuiltinFunction` 表虽被 inventory 收集，
//!     但 VM 的名称解析路径不认它（届时需查 `runmat-vm/src/interpreter/dispatch/calls.rs`
//!     与 `runmat-runtime/src/dispatcher.rs` 的名称索引是否覆盖 inventory 表）。
//!
//! 本测试对两种结果都**通过**（它是一次测量，不是一个期望值断言）；只把"二者之外的第三种
//! 情况"（例如注册成功但值不对、或报别的错）视为失败。

use std::sync::Mutex;
use tl_kernel::Engine;
use tl_types::StreamEntryPayload;

static KERNEL_LOCK: Mutex<()> = Mutex::new(());

/// 探针返回值：任意固定非平凡值，便于区分"调到了但值错"。
const PROBE_VALUE: f64 = 42.0;

// ---------------------------------------------------------------- 注册（复刻 debug.rs:223-243）
fn tl_mexprobe_impl(_args: &[runmat_value::Value]) -> runmat_builtins::BuiltinFuture {
    Box::pin(async move { Ok(runmat_value::Value::Num(PROBE_VALUE)) })
}

inventory::submit!(runmat_builtins::BuiltinFunction::new(
    "tl_mexprobe",
    "K12 probe: link-time registered host function (TensorLab test)",
    "internal",
    "Test-only host function registered through inventory::submit!, used to settle K12.",
    "",
    vec![],
    runmat_builtins::Type::Num,
    None,
    tl_mexprobe_impl,
    &[],
    true,
    true,
));

struct Probe {
    output: String,
    errors: Vec<String>,
}

fn run_mounted(body: &str) -> Probe {
    // 走真实启动路径（Engine::new() → mount_toolbox()），确保注册发生在与生产一致的二进制里。
    let mut engine = Engine::new().expect("engine");
    let report = engine.run("<k12-mex-probe>", body);
    let mut output = String::new();
    for event in &report.events {
        if let StreamEntryPayload::Output { text } = event {
            output.push_str(text);
        }
        if let StreamEntryPayload::Error { text } = event {
            output.push_str(text);
        }
    }
    let mut errors: Vec<String> = Vec::new();
    if let Some(err) = report.error {
        errors.push(err.message);
    }
    Probe { output, errors }
}

/// 主探针：把两种结果都当作"测量成功"，只打印判定。
#[test]
fn k12_probe_link_time_registration_is_callable_from_m() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let probe = run_mounted("x = tl_mexprobe();\nfprintf('%.10g\\n', x);\n");
    let joined = format!("{}\n{}", probe.errors.join("\n"), probe.output);

    if probe.errors.is_empty() {
        let numbers: Vec<f64> = probe
            .output
            .split_whitespace()
            .filter_map(|t| t.parse::<f64>().ok())
            .collect();
        assert!(
            numbers.iter().any(|v| (v - PROBE_VALUE).abs() < 1e-9),
            "注册成功（无错误）但返回值不对：期望 {PROBE_VALUE}，输出 {:?}。\
             这是第三种情况——不是 K12 的两种判定之一，需要单独排查。",
            probe.output
        );
        println!("K12-VERDICT: callable  (tl_mexprobe() == 42 ⇒ K12「不能注册」为假)");
        return;
    }

    let undefined = probe
        .errors
        .iter()
        .chain(std::iter::once(&probe.output))
        .any(|t| t.contains("Undefined function") && t.contains("tl_mexprobe"));
    assert!(
        undefined,
        "既没成功调用、也不是 `Undefined function: tl_mexprobe`——第三种情况，不是 K12 的两种判定之一。\
         错误：{}",
        joined
    );
    println!(
        "K12-VERDICT: undefined  (Undefined function: tl_mexprobe ⇒ K12「不能注册」为真)\n\
         错误原文：{}",
        probe.errors.join(" | ")
    );
}

/// 严格期望：等 K12 被上游修好后，本测试应从 `#[ignore]` 转为常规通过。
/// 现在标 ignore，避免在"注册不可用"的现实下制造一条永远红的用例。
#[test]
#[ignore = "K12 未修复前必定失败；修复后去掉 ignore 作为验收"]
fn k12_probe_expected_callable_once_fixed() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let probe = run_mounted("y = tl_mexprobe();\nfprintf('%.10g\\n', y);\n");
    assert!(
        probe.errors.is_empty(),
        "K12 仍成立：tl_mexprobe 未被 m 解析到。错误：{}",
        probe.errors.join(" | ")
    );
    let numbers: Vec<f64> = probe
        .output
        .split_whitespace()
        .filter_map(|t| t.parse::<f64>().ok())
        .collect();
    assert!(
        numbers.iter().any(|v| (v - PROBE_VALUE).abs() < 1e-9),
        "tl_mexprobe() 应返回 {PROBE_VALUE}，实际输出 {:?}",
        probe.output
    );
}

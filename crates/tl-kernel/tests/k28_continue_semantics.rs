//! K28 看门狗：`continue` 的语义（必须跳到循环头，而不是重跑循环之前的语句）。
//!
//! 历史症状（`docs/gaps.md:85` K28）：循环内 `continue` 使累计量为全零
//! （sicem.eddy_axisym 的 `q_surf` 累计全零根因；`doe_run.m` 的 `continue`
//! 从未实际执行，故此前未暴露）。
//!
//! 静态根因（`third_party/runmat/runmat-mir/src/lowering/control_flow.rs`）：
//! `while`/`for` 在给循环体传 `loop_targets` 时用的是 `Some((id, exit_id))`，
//! 其中 `id` 是**含本循环语句的那个 MIR 块**；`continue` 于是被 lowering 成
//! `goto id`。当循环不是块内第一条语句时 `id != header_id`，跳回 `id` 会
//! 重新执行循环**之前**的语句（`s = 0;`、`i = 0;` 之类），把累计量与循环
//! 变量重置 —— 表现为"continue 之后累计量归零/循环行为异常"。
//! 修复：`loop_targets` 的 continue 目标改为 `header_id`（while 的条件测试 /
//! for 的迭代推进），与 `ParFor` 分支口径一致。
//!
//! 断言纪律：**只断言数值**（`s == 9` 等），不用 `error.is_none()` 之类的
//! 弱断言 —— 错误恰好不出现但值错的情况必须能抓住。
//!
//! 运行（仓库根）：`cargo test -p tl-kernel --test k28_continue_semantics -- --nocapture`

use runmat_core::abi::{DiagnosticSeverity, ExecutionRequest, HostExecutionPolicy, SourceInput};
use runmat_core::{CompatMode, RunMatSession};
use std::sync::Mutex;

static KERNEL_LOCK: Mutex<()> = Mutex::new(());

struct Probe {
    output: String,
    errors: Vec<String>,
}

impl Probe {
    fn assert_no_errors(&self, case: &str) {
        assert!(
            self.errors.is_empty(),
            "K28 case '{case}' must run without errors, got:\n{}\noutput:\n{}",
            self.errors.join("\n"),
            self.output
        );
    }

    fn numbers(&self) -> Vec<f64> {
        self.output
            .split_whitespace()
            .filter_map(|token| token.parse::<f64>().ok())
            .collect()
    }

    /// 断言输出里**最后一个**数值等于期望值（脚本约定最后一行打印被检查的量）。
    fn assert_last(&self, case: &str, expected: f64) {
        let found = self.numbers();
        let last = found
            .last()
            .copied()
            .unwrap_or_else(|| panic!("K28 case '{case}' printed no number: {:?}", self.output));
        assert!(
            (last - expected).abs() < 1e-9,
            "K28 case '{case}': expected last printed value {expected}, got {last} \
             (all numbers: {found:?}, raw output: {:?})",
            self.output
        );
    }

    /// 断言输出里出现过某个数值（用于多值场景）。
    fn assert_contains(&self, case: &str, expected: f64) {
        let found = self.numbers();
        assert!(
            found
                .iter()
                .any(|candidate| (candidate - expected).abs() < 1e-9),
            "K28 case '{case}': expected value {expected} to appear, got {found:?} \
             (raw output: {:?})",
            self.output
        );
    }
}

fn run(body: &str) -> Probe {
    let mut session = RunMatSession::with_options(false, false).expect("RunMat session");
    let request = ExecutionRequest::for_source(
        SourceInput::Text {
            name: "k28".into(),
            text: body.to_string(),
        },
        CompatMode::Matlab,
        HostExecutionPolicy::default(),
        session.workspace_handle(),
    );
    let response = futures::executor::block_on(session.execute_request(request));
    let outcome = match response.result {
        Ok(outcome) => outcome,
        Err(err) => {
            return Probe {
                output: String::new(),
                errors: vec![format!("{err:?}")],
            }
        }
    };
    let mut output = String::new();
    for stream in &outcome.streams {
        output.push_str(&stream.text);
    }
    let errors: Vec<String> = outcome
        .diagnostics
        .iter()
        .filter(|d| matches!(d.severity, DiagnosticSeverity::Error))
        .map(|d| d.message.clone())
        .collect();
    Probe { output, errors }
}

/// 主用例（任务书指定）：`continue` 必须真的只跳过本轮剩余语句。
/// 修复前实测预期：`s == 5`（每次 continue 跳回含 `s = 0;` 的块，累计量被重置）；
/// 修复后必须 `s == 9`（1 + 3 + 5）。
#[test]
fn k28_continue_skips_only_current_iteration() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let probe = run("s = 0;\n\
         for i = 1:5\n\
             if mod(i, 2) == 0\n\
                 continue;\n\
             end\n\
             s = s + i;\n\
         end\n\
         fprintf('%.10g\\n', s);\n");
    probe.assert_no_errors("continue in for");
    probe.assert_last("continue in for", 9.0);
}

/// 强化的"全零"形态：`s = 0;` 与 `for` 同块，且 `continue` 之后**无可累加语句**
/// 在本轮（`i > 0` 恒真）—— 修复前累计量恒为 0（即 q_surf 全零的直接类比）。
#[test]
fn k28_continue_does_not_reset_accumulator_to_zero() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let probe = run("s = 0;\n\
         for i = 1:5\n\
             s = s + i;\n\
             if i < 4\n\
                 continue;\n\
             end\n\
             s = s + 100;\n\
         end\n\
         fprintf('%.10g\\n', s);\n");
    probe.assert_no_errors("accumulator after continue");
    // 修复后：i=1..3 走 continue（只累加），i=4 累加后 +100，i=5 累加后 +100
    // ⇒ (1+2+3+4+5) + 100 + 100 = 215。
    // 2026-12-06 实测校正：旧断言写 115，是把「i<4 才 continue」误当成「只有 i=4 会 +100」，
    // 漏了 i=5 同样满足 `i<4 == false` 从而也执行 `s = s + 100`。真实二进制实跑输出
    // `CASE2 a=215`，与 MATLAB 一致；故断言由 115 更正为 215（缺陷在断言，不在运行时）。
    probe.assert_last("accumulator after continue", 215.0);
}

/// 退化用例 1：嵌套循环 —— 内层 `continue` 只能影响内层，外层循环必须跑满。
#[test]
fn k28_nested_loop_continue_targets_inner_loop_only() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let probe = run("total = 0;\n\
         for i = 1:3\n\
             for j = 1:3\n\
                 if mod(j, 2) == 0\n\
                     continue;\n\
                 end\n\
                 total = total + i * 10 + j;\n\
             end\n\
             total = total + 1;\n\
         end\n\
         fprintf('%.10g\\n', total);\n");
    probe.assert_no_errors("nested continue");
    // 内层 j∈{1,3}：每层 i 得 (10i+1)+(10i+3)=20i+4；外层 +1。
    // i=1→25, i=2→45, i=3→65 ⇒ 135。
    probe.assert_last("nested continue", 135.0);
}

/// 退化用例 2：`while` 内 `continue` —— 循环变量推进语句必须在 `continue` 之前，
/// 修复后条件仍能前进并正常退出（修复前会重跑 `s = 0; i = 0;`，可能死循环或归零）。
#[test]
fn k28_while_continue_advances_and_exits() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let probe = run("s = 0;\n\
         i = 0;\n\
         while i < 5\n\
             i = i + 1;\n\
             if mod(i, 2) == 0\n\
                 continue;\n\
             end\n\
             s = s + i;\n\
         end\n\
         fprintf('%.10g\\n', s);\n\
         fprintf('%.10g\\n', i);\n");
    probe.assert_no_errors("while continue");
    // 只累加奇数 1+3+5 = 9；循环变量最终为 5。
    probe.assert_contains("while continue", 9.0);
    probe.assert_contains("while continue", 5.0);
}

/// 退化用例 3：`continue` 在 `if` 内、且条件从不成立时，行为必须与无 `continue` 等价。
#[test]
fn k28_continue_never_taken_is_transparent() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let probe = run("s = 0;\n\
         for i = 1:5\n\
             if i > 100\n\
                 continue;\n\
             end\n\
             s = s + i;\n\
         end\n\
         fprintf('%.10g\\n', s);\n");
    probe.assert_no_errors("continue never taken");
    probe.assert_last("continue never taken", 15.0);
}

//! K13 整目录挂载 canary（signal）—— `toolbox/signal/`（19 文件 / **25 个函数定义**，
//! 超 K13 声称的「同目录 ≥3 定义即错位」阈值）。
//!
//! 走**真实挂载路径**（`Engine::new()` → `mount_toolbox()`），从超阈值目录取**真数值**：
//! - `xcorr([1 2 3],[1 2 3])`（默认 `scaleflag='none'`）解析解 = `[3 8 14 8 3]`
//!   （滞后 0 → 14；滞后 ±1 → 1·2+2·3 = 8；滞后 ±2 → 1·3 = 3）
//! - `convn([1 2; 3 4],[1 1])` 解析解 = `[[1 3 2]; [3 7 4]]`
//! 断言全是数值（不是 "能加载出来"）。
//!
//! 运行（仓库根）：`cargo test -p tl-kernel --test k13_toolbox_signal_canary -- --nocapture`

use std::sync::Mutex;
use tl_kernel::Engine;
use tl_types::StreamEntryPayload;

static KERNEL_LOCK: Mutex<()> = Mutex::new(());

struct Probe {
    output: String,
    error: Option<String>,
}

impl Probe {
    fn assert_ok(&self, case: &str) {
        assert!(
            self.error.is_none(),
            "K13/signal case '{case}' must run without kernel error, got {:?}\noutput:\n{}",
            self.error,
            self.output
        );
    }

    fn numbers(&self) -> Vec<f64> {
        self.output
            .split_whitespace()
            .filter_map(|token| token.parse::<f64>().ok())
            .collect()
    }

    fn assert_numbers(&self, case: &str, expected: &[f64]) {
        let found = self.numbers();
        assert_eq!(
            found.len(),
            expected.len(),
            "K13/signal case '{case}': expected {} printed numbers, got {found:?} (output: {:?})",
            expected.len(),
            self.output
        );
        for (idx, (got, want)) in found.iter().zip(expected.iter()).enumerate() {
            assert!(
                (got - want).abs() < 1e-9,
                "K13/signal case '{case}': value #{idx} expected {want}, got {got} (all: {found:?})"
            );
        }
    }
}

fn run(body: &str) -> Probe {
    let mut engine = Engine::new().expect("engine with mounted toolbox");
    let report = engine.run("<k13-signal>", body);
    let mut output = String::new();
    for event in &report.events {
        if let StreamEntryPayload::Output { text } = event {
            output.push_str(text);
        }
    }
    Probe {
        output,
        error: report.error.map(|e| e.message),
    }
}

#[test]
fn k13_signal_dir_xcorr_matches_analytic_autocorrelation() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let probe = run("x = [1 2 3];\n\
         r = xcorr(x, x);\n\
         fprintf('%.10g\\n', r(1));\n\
         fprintf('%.10g\\n', r(2));\n\
         fprintf('%.10g\\n', r(3));\n\
         fprintf('%.10g\\n', r(4));\n\
         fprintf('%.10g\\n', r(5));\n");
    probe.assert_ok("xcorr autocorrelation");
    probe.assert_numbers("xcorr autocorrelation", &[3.0, 8.0, 14.0, 8.0, 3.0]);
}

#[test]
fn k13_signal_dir_convn_2d_matches_analytic_sum() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let probe = run("A = [1 2; 3 4];\n\
         k = [1 1];\n\
         C = convn(A, k);\n\
         fprintf('%.10g\\n', C(1, 1));\n\
         fprintf('%.10g\\n', C(1, 2));\n\
         fprintf('%.10g\\n', C(1, 3));\n\
         fprintf('%.10g\\n', C(2, 1));\n\
         fprintf('%.10g\\n', C(2, 2));\n\
         fprintf('%.10g\\n', C(2, 3));\n");
    probe.assert_ok("convn 2d");
    // [[1 3 2]; [3 7 4]]
    probe.assert_numbers("convn 2d", &[1.0, 3.0, 2.0, 3.0, 7.0, 4.0]);
}

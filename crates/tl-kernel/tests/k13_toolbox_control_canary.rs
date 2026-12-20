//! K13 整目录挂载 canary（control）—— `toolbox/control/`（30 文件 / **33 个函数定义**，
//! 超 K13 声称的「同目录 ≥3 定义即错位」阈值）。
//!
//! 目的：走**真实挂载路径**（`Engine::new()` → `mount_toolbox()` → 逐目录 `addpath`），
//! 而不是手工 `addpath` 一个临时目录；然后从一个**超阈值目录**里取**真数值**，
//! 判断整目录挂载是否真的产出静默错值。
//!
//! 取真值方式：`tf2ss`/`ss2tf` 的伴随标准形有解析解，不依赖 MATLAB 现场对比：
//!   G(s) = 1 / (s² + 3s + 2)  ⇒  A = [-3 -2; 1 0], B = [1; 0], C = [0 1], D = 0
//!   反向 `ss2tf(A,B,C,D)` ⇒ num = [0 0 1], den = [1 3 2]
//! 断言全部是数值（不是 "能加载出来"）。
//!
//! 运行（仓库根）：`cargo test -p tl-kernel --test k13_toolbox_control_canary -- --nocapture`

use std::sync::Mutex;
use tl_kernel::Engine;
use tl_types::StreamEntryPayload;

/// 内核的图窗/环境状态有进程级成分，串行化让断言确定。
static KERNEL_LOCK: Mutex<()> = Mutex::new(());

struct Probe {
    output: String,
    error: Option<String>,
}

impl Probe {
    fn assert_ok(&self, case: &str) {
        assert!(
            self.error.is_none(),
            "K13/control case '{case}' must run without kernel error, got {:?}\noutput:\n{}",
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
            "K13/control case '{case}': expected {} printed numbers, got {found:?} (output: {:?})",
            expected.len(),
            self.output
        );
        for (idx, (got, want)) in found.iter().zip(expected.iter()).enumerate() {
            assert!(
                (got - want).abs() < 1e-9,
                "K13/control case '{case}': value #{idx} expected {want}, got {got} \
                 (all: {found:?})"
            );
        }
    }
}

/// 走真实 `Engine::new()`（内部调用 `mount_toolbox()` 逐目录 `addpath`）。
fn run(body: &str) -> Probe {
    let mut engine = Engine::new().expect("engine with mounted toolbox");
    let report = engine.run("<k13-control>", body);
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
fn k13_control_dir_tf2ss_returns_canonical_companion_form() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let probe = run("G = [1];\n\
         den = [1 3 2];\n\
         [A, B, C, D] = tf2ss(G, den);\n\
         fprintf('%.10g\\n', A(1, 1));\n\
         fprintf('%.10g\\n', A(1, 2));\n\
         fprintf('%.10g\\n', A(2, 1));\n\
         fprintf('%.10g\\n', A(2, 2));\n\
         fprintf('%.10g\\n', B(1));\n\
         fprintf('%.10g\\n', B(2));\n\
         fprintf('%.10g\\n', C(1));\n\
         fprintf('%.10g\\n', C(2));\n\
         fprintf('%.10g\\n', D);\n");
    probe.assert_ok("tf2ss companion form");
    // 伴随标准形：[A] = [-3 -2; 1 0]，B = [1; 0]，C = [0 1]，D = 0
    probe.assert_numbers(
        "tf2ss companion form",
        &[-3.0, -2.0, 1.0, 0.0, 1.0, 0.0, 0.0, 1.0, 0.0],
    );
}

#[test]
fn k13_control_dir_ss2tf_roundtrip_recovers_transfer_function() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let probe = run("A = [-3 -2; 1 0];\n\
         B = [1; 0];\n\
         C = [0 1];\n\
         D = 0;\n\
         [num, den] = ss2tf(A, B, C, D);\n\
         fprintf('%.10g\\n', den(1));\n\
         fprintf('%.10g\\n', den(2));\n\
         fprintf('%.10g\\n', den(3));\n\
         fprintf('%.10g\\n', num(end));\n");
    probe.assert_ok("ss2tf roundtrip");
    // den = [1 3 2]；num 末端（s^0 系数）= 1
    probe.assert_numbers("ss2tf roundtrip", &[1.0, 3.0, 2.0, 1.0]);
}

#[test]
fn k13_control_dir_c2d_zoh_matches_analytic_scalar() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    // 一阶系统 G(s)=1/(s+1)，Ts=0.1，零阶保持离散化：
    //   A_d = exp(-Ts) = 0.904837418..., B_d = 1 - exp(-Ts) = 0.095162581...
    let probe = run("sys = ss(-1, 1, 1, 0);\n\
         sysd = c2d(sys, 0.1);\n\
         [Ad, Bd, Cd, Dd] = ssdata(sysd);\n\
         fprintf('%.10g\\n', Ad(1, 1));\n\
         fprintf('%.10g\\n', Bd(1));\n\
         fprintf('%.10g\\n', Cd(1));\n\
         fprintf('%.10g\\n', Dd);\n");
    probe.assert_ok("c2d zoh scalar");
    probe.assert_numbers(
        "c2d zoh scalar",
        &[(-0.1_f64).exp(), 1.0 - (-0.1_f64).exp(), 1.0, 0.0],
    );
}

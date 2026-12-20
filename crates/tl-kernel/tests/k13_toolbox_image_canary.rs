//! K13 整目录挂载 canary（image）—— `toolbox/image/`（28 文件 / **33 个函数定义**，
//! 超 K13 声称的「同目录 ≥3 定义即错位」阈值）。
//!
//! 走**真实挂载路径**（`Engine::new()` → `mount_toolbox()`），从超阈值目录取**真像素值**：
//! - `medfilt2` 3×3 零填充中值滤波：A = [1..9] 时中心像素 = median([1..9]) = 5；
//! - `imdilate` + `strel('square',3)`：中心像素 = max([1..9]) = 9；
//! - `mat2gray`：已在 [0,1] 的向量映射后保持原值（0.5 不变）。
//! 这些值有解析解，不依赖现场 MATLAB 对比；断言全是数值。
//!
//! 运行（仓库根）：`cargo test -p tl-kernel --test k13_toolbox_image_canary -- --nocapture`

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
            "K13/image case '{case}' must run without kernel error, got {:?}\noutput:\n{}",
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
            "K13/image case '{case}': expected {} printed numbers, got {found:?} (output: {:?})",
            expected.len(),
            self.output
        );
        for (idx, (got, want)) in found.iter().zip(expected.iter()).enumerate() {
            assert!(
                (got - want).abs() < 1e-9,
                "K13/image case '{case}': value #{idx} expected {want}, got {got} (all: {found:?})"
            );
        }
    }
}

/// 真实挂载：`Engine::new()` 内部 `mount_toolbox()` 会 `addpath` `toolbox/*` 每个子目录。
fn run(body: &str) -> Probe {
    let mut engine = Engine::new().expect("engine with mounted toolbox");
    let report = engine.run("<k13-image>", body);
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
fn k13_image_dir_medfilt2_center_pixel_is_true_median() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let probe = run("A = [1 2 3; 4 5 6; 7 8 9];\n\
         M = medfilt2(A);\n\
         fprintf('%.10g\\n', M(2, 2));\n");
    probe.assert_ok("medfilt2 center");
    // 中心像素 = median(1..9) = 5（3×3 窗口全在图像内部，不受边界填充策略影响）
    probe.assert_numbers("medfilt2 center", &[5.0]);
}

#[test]
fn k13_image_dir_imdilate_square_strel_center_is_true_max() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let probe = run("A = [1 2 3; 4 5 6; 7 8 9];\n\
         E = imdilate(A, strel('square', 3));\n\
         fprintf('%.10g\\n', E(2, 2));\n\
         fprintf('%.10g\\n', E(2, 1));\n");
    probe.assert_ok("imdilate square");
    // 3×3 方形结构元（窗口全在图像内部，无边界填充）：
    //   中心 (2,2) = max(1..9) = 9；(2,1) = max([1 2; 4 5; 7 8]) = 8
    probe.assert_numbers("imdilate square", &[9.0, 8.0]);
}

#[test]
fn k13_image_dir_mat2gray_preserves_in_range_values() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let probe = run("v = [0 0.5 1];\n\
         g = mat2gray(v);\n\
         fprintf('%.10g\\n', g(1));\n\
         fprintf('%.10g\\n', g(2));\n\
         fprintf('%.10g\\n', g(3));\n");
    probe.assert_ok("mat2gray in-range");
    probe.assert_numbers("mat2gray in-range", &[0.0, 0.5, 1.0]);
}

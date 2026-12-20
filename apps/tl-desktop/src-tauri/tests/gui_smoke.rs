//! GUI smoke test: drives the real `ui/index.html` in headless Edge/Chrome/Chromium
//! via the Node harness (`../ui/tests/gui_smoke.mjs`).
//!
//! 环境缺失策略（P1-4）：**不再静默 return 当通过**。没有 `node` 时本测试
//! 显式失败并在消息里标明 `GUI SMOKE SKIPPED (treated as FAILURE)`；没有浏览器时
//! `gui_smoke.mjs` 自身以非 0 退出码结束（见该文件 `GUI SMOKE SKIPPED` 分支）。

use std::path::PathBuf;
use std::process::Command;

#[test]
fn desktop_ui_smoke_test_passes() {
    let node = Command::new("node").arg("--version").output();
    let node = match node {
        Ok(out) if out.status.success() => out,
        _ => {
            panic!(
                "GUI SMOKE SKIPPED (treated as FAILURE): `node` is not available, \
                 so the desktop UI test cannot run. Install Node.js, or run \
                 `node apps/tl-desktop/ui/tests/gui_smoke.mjs --browser <path>` manually."
            );
        }
    };
    assert!(
        String::from_utf8_lossy(&node.stdout)
            .trim()
            .starts_with('v'),
        "unexpected node --version output"
    );

    let script = PathBuf::from(env!("CARGO_MANIFEST_DIR"))
        .join("..")
        .join("ui")
        .join("tests")
        .join("gui_smoke.mjs");
    assert!(script.is_file(), "missing GUI test script: {script:?}");

    // 版本单源（P1-4b）：把 crate 版本（`Cargo.toml` 的 `version.workspace = true`）传给
    // Node 侧，替代 mjs 里写死的版本号；否则版本断言只证明"UI 显示了自己写死的串"。
    // Node 侧另有 "shipped UI fallback version matches crate version" 断言：UI 静态兜底
    // （index.html 的 #about-version / appInfo fallback）与 crate 版本不一致时会红，
    // 那是被发现的真实漂移，不是测试本身的错误。
    let out = Command::new("node")
        .arg(&script)
        .env("TL_EXPECTED_VERSION", env!("CARGO_PKG_VERSION"))
        .output()
        .expect("spawn node GUI test");
    let stdout = String::from_utf8_lossy(&out.stdout);
    let stderr = String::from_utf8_lossy(&out.stderr);
    println!("{stdout}");
    if !stderr.is_empty() {
        eprintln!("{stderr}");
    }
    assert!(
        out.status.success(),
        "GUI smoke test failed\nstdout:\n{stdout}\nstderr:\n{stderr}"
    );

    // 防回归：确认 GUI 断言确实消费了「真实导出形态」的 scene（P1-4），
    // 而不是又退回手写假 scene。
    assert!(
        stdout.contains("figure payload keeps the real exported envelope")
            && stdout.contains("figure SVG renders line/stairs/scatter/bar/stem/area"),
        "GUI assertions for the real-scene fixture are missing from the run:\n{stdout}"
    );

    // 汇总行形如 `20 passed, 0 failed`。要求 0 失败且断言数 ≥ 20（原为 19）。
    let summary = stdout
        .lines()
        .find(|l| l.contains(" passed, ") && l.trim_end().ends_with("failed"))
        .unwrap_or("");
    let mut it = summary.split_whitespace();
    let passed: usize = it.next().and_then(|s| s.parse().ok()).unwrap_or(0);
    let failed: usize = it.nth(1).and_then(|s| s.parse().ok()).unwrap_or(usize::MAX);
    assert_eq!(failed, 0, "GUI smoke reported failures:\n{stdout}");
    assert!(
        passed >= 20,
        "expected >= 20 GUI assertions (real-scene coverage), got {passed}:\n{stdout}"
    );
}

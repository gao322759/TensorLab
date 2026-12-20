//! K13 看门狗：目录级函数解析污染（quadprog 阻塞项）的触发条件与隔离交付可行性。
//!
//! 与 `tests/kernel_canaries.rs::k13_quadprog_pollutes_same_directory_fminsearch`
//! 的分工：那个测试只钉"缺陷仍在"（用仓库内 `repro/k13-quadprog-pollution/`）；
//! 本文件把 2026-11-14 的调查结论固化成可执行断言：
//!
//! 1. 触发条件是**同一目录下的语义函数定义数 ≥ 3**，与文件名、文件个数、
//!    `arguments` 块、局部函数是否被调用都无关（2 个定义正常）。
//! 2. 错绑目标不同 → 症状不同：绑到 2 参数兄弟函数报 `Not enough input arguments`，
//!    绑到 1 参数兄弟函数**静默返回错误数值**（最危险）。
//! 3. 计数是**按目录**的：跨目录不累加，因此 `toolbox/optim_quadprog/quadprog.m`
//!    （1 个文件 / 2 个定义）与 `toolbox/optimization/`（2 个定义）并存时两边都正常。
//!    这条是"隔离交付"可行性的看门狗：一旦它失败，说明上游改了目录级语义，
//!    推荐路径必须重新评估。
//!
//! 运行（仓库根）：`cargo test -p tl-kernel --test k13_isolation_canary -- --nocapture`
//! 或 `bash repro/k13-isolation/repro.sh --repeat 3`（矩阵逐行对比，验收用）。
//!
//! 上游修复后：本文件与 `kernel_canaries.rs` 的 K13 断言会一起失败。届时删除
//! `repro/k13-*`、把 `quadprog` 合回 `toolbox/optimization/`，并把断言改成"正常返回"。

use runmat_core::abi::{DiagnosticSeverity, ExecutionRequest, HostExecutionPolicy, SourceInput};
use runmat_core::{CompatMode, RunMatSession};
use std::path::{Path, PathBuf};
use std::sync::Mutex;

/// 内核的图窗/环境状态仍有进程级成分；串行化让 canary 在任何测试线程数下都确定。
static KERNEL_LOCK: Mutex<()> = Mutex::new(());

struct Probe {
    output: String,
    errors: Vec<String>,
}

impl Probe {
    fn error_text(&self) -> String {
        self.errors.join("\n")
    }

    fn assert_ok(&self, case: &str) {
        assert!(
            self.errors.is_empty(),
            "K13 case '{case}' must succeed but failed:\n{}\noutput:\n{}",
            self.error_text(),
            self.output
        );
    }

    fn assert_kernel_error(&self, case: &str, needle: &str) {
        assert!(
            self.error_text().contains(needle),
            "K13 case '{case}' must fail with '{needle}'. If RunMat fixed the directory \
             pollution, update this canary and docs/gaps.md K13. Got:\n{}\noutput:\n{}",
            self.error_text(),
            self.output
        );
    }

    /// `fprintf('%g', ...)` 输出里的所有数值（`1.` 也能解析）。
    fn numbers(&self) -> Vec<f64> {
        self.output
            .split_whitespace()
            .filter_map(|token| token.parse::<f64>().ok())
            .collect()
    }
}

fn scratch(tag: &str) -> PathBuf {
    // 目录名带 pid：每次 cargo test 进程都用全新目录，避免上一轮残留的 .m 文件
    // 改变"同目录语义函数定义数"这个被测量的量（本机文件系统删除偶发失败）。
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../target/canary-k13-auezm");
    let dir = root.join(format!("{tag}-{}", std::process::id()));
    std::fs::create_dir_all(&dir).expect("create canary scratch dir");
    dir
}

fn write_m(dir: &Path, name: &str, body: &str) {
    std::fs::write(dir.join(name), body).expect("write canary fixture");
}

fn workspace_path(rel: &str) -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR"))
        .join("../..")
        .join(rel)
}

fn script_path(path: &Path) -> String {
    path.canonicalize()
        .unwrap_or_else(|_| path.to_path_buf())
        .to_string_lossy()
        .replace('\\', "/")
}

fn run(source: &str) -> Probe {
    let mut session = RunMatSession::with_options(false, false).expect("RunMat session");
    let request = ExecutionRequest::for_source(
        SourceInput::Text {
            name: "k13".into(),
            text: source.into(),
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

// ---------------------------------------------------------------- 夹具
// 受害者：只做一次函数句柄调用；x0 = [1 2] 时 f = 5（错绑到 1 参数兄弟会静默变成别的值）。
const VICTIM: &str = "function [x, f] = fminsearch(fun, x0)\n    x = x0;\n    f = fun(x);\nend\n";
const VICTIM_ARGS: &str = "function [x, f] = fminsearch(fun, x0)\n    arguments\n        fun\n        x0\n    end\n    x = x0;\n    f = fun(x);\nend\n";
/// 污染者：公开函数 + 同文件局部函数 = 2 个语义定义（v0.2 完整 quadprog 的同形摘要）。
const POLLUTER: &str = "function x = quadprog(H, f)\n    x = qp_core(H, f);\nend\n\nfunction x = qp_core(H, f)\n    x = f;\nend\n";
const POLLUTER_ARGS: &str = "function x = quadprog(H, f)\n    arguments\n        H\n        f\n    end\n    x = qp_core(H, f);\nend\n\nfunction x = qp_core(H, f)\n    x = f;\nend\n";
const POLLUTER_NO_LOCAL: &str = "function x = quadprog(H, f)\n    x = f;\nend\n";
const POLLUTER_UNCALLED: &str = "function x = quadprog(H, f)\n    x = f;\nend\n\nfunction x = qp_extra(H, f)\n    x = f;\nend\n";
const SINGLE_ONE: &str = "function y = one(x)\n    y = 3;\nend\n";
const SINGLE_TWO: &str = "function y = two(a, b)\n    y = a + b;\nend\n";
const THREE_DEFS: &str = "function x = tri(v)\n    x = tri_a(v);\nend\n\nfunction x = tri_a(v)\n    x = tri_b(v);\nend\n\nfunction x = tri_b(v)\n    x = v(1) + v(2);\nend\n";

fn probe_victim(dirs: &[&Path]) -> Probe {
    let mut source = String::new();
    for dir in dirs {
        source.push_str(&format!("addpath('{}');\n", script_path(dir)));
    }
    source
        .push_str("[x, f] = fminsearch(@(v) v(1)^2 + v(2)^2, [1 2]); fprintf('RESULT %g\\n', f);");
    run(&source)
}

/// 一目录夹具 + 打印一行矩阵（`repro.sh` 只 diff 以 `K13|` 开头的行）。
fn one_dir_case(tag: &str, files: &[(&str, &str)]) -> Probe {
    let dir = scratch(tag);
    for (name, body) in files {
        write_m(&dir, name, body);
    }
    let probe = probe_victim(&[&dir]);
    println!(
        "K13|{tag:<28}| ok={:<5} out={:?} err={:?}",
        probe.errors.is_empty(),
        probe.output.trim(),
        probe.error_text()
    );
    probe
}

fn assert_works(probe: &Probe, case: &str) {
    probe.assert_ok(case);
    assert!(
        probe.numbers().iter().any(|v| (v - 5.0).abs() < 1e-12),
        "K13 case '{case}' must return f = 5, got output {:?}",
        probe.output
    );
}

// ---------------------------------------------------------------- 1. 对照 + 阈值
#[test]
fn k13_victim_alone_and_two_definitions_still_work() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());

    assert_works(
        &one_dir_case("control_1def", &[("fminsearch.m", VICTIM)]),
        "1 def",
    );
    assert_works(
        &one_dir_case(
            "control_2defs_2files",
            &[("fminsearch.m", VICTIM), ("one.m", SINGLE_ONE)],
        ),
        "2 defs in 2 files",
    );
    // 2 个定义、且第二个是"公开函数 + 未调用的局部函数"的同形文件：仍正常。
    assert_works(
        &one_dir_case(
            "control_2defs_pub_only",
            &[("fminsearch.m", VICTIM), ("quadprog.m", POLLUTER_NO_LOCAL)],
        ),
        "2 defs (single-function sibling)",
    );
}

// ---------------------------------------------------------------- 2. 触发条件收窄
#[test]
fn k13_trigger_is_definition_count_three_per_directory() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());

    // 3 个定义分散在 3 个单函数文件里 → 仍失败：计的是"定义数"，不是"文件形态"。
    one_dir_case(
        "A3_3defs_3files",
        &[
            ("fminsearch.m", VICTIM),
            ("one.m", SINGLE_ONE),
            ("two.m", SINGLE_TWO),
        ],
    )
    .assert_kernel_error("3 defs in 3 files", "Not enough input arguments");

    // 3 个定义 / 2 个文件（公开 + 同文件局部）→ 失败（v0.2 quadprog 的形态）。
    one_dir_case(
        "A4_pub_plus_local",
        &[("fminsearch.m", VICTIM), ("quadprog.m", POLLUTER)],
    )
    .assert_kernel_error("pub+local sibling", "Not enough input arguments");

    // 文件名无关：把同一个污染者改名成 zzz.m / aaa.m，行为不变。
    one_dir_case(
        "A11_renamed_zzz",
        &[("fminsearch.m", VICTIM), ("zzz.m", POLLUTER)],
    )
    .assert_kernel_error("renamed zzz.m", "Not enough input arguments");
    one_dir_case(
        "A12_renamed_aaa",
        &[("fminsearch.m", VICTIM), ("aaa.m", POLLUTER)],
    )
    .assert_kernel_error("renamed aaa.m", "Not enough input arguments");

    // `arguments` 块无关：污染者带 arguments 块、或受害者本身带，都失败。
    one_dir_case(
        "A5_polluter_args",
        &[("fminsearch.m", VICTIM), ("qp2.m", POLLUTER_ARGS)],
    )
    .assert_kernel_error("polluter with arguments", "Not enough input arguments");
    one_dir_case(
        "A9_victim_args",
        &[("fminsearch.m", VICTIM_ARGS), ("quadprog.m", POLLUTER)],
    )
    .assert_kernel_error("victim with arguments", "Not enough input arguments");

    // 调用关系无关：局部函数没被公开函数调用，凑够 3 个定义仍然失败。
    one_dir_case(
        "A8_uncalled_local",
        &[("fminsearch.m", VICTIM), ("quadprog.m", POLLUTER_UNCALLED)],
    )
    .assert_kernel_error("uncalled local helper", "Not enough input arguments");

    // 4 个定义同样错（不是"恰好 3 个"）。
    one_dir_case(
        "A10_4defs",
        &[
            ("fminsearch.m", VICTIM),
            ("one.m", SINGLE_ONE),
            ("quadprog.m", POLLUTER),
        ],
    )
    .assert_kernel_error("4 defs", "Not enough input arguments");
}

// ---------------------------------------------------------------- 3. 静默错值
#[test]
fn k13_misbind_to_single_arg_sibling_returns_wrong_value_silently() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());

    // tri.m 有 3 个定义（公开 + 两级局部），目录共 4 个；句柄被错绑到 1 参数的 `tri`
    // → 不报错，f = v(1) + v(2) = 3（正确值应为 5）。这类静默错误比报错更危险。
    let probe = one_dir_case(
        "A6_silent_wrong",
        &[("fminsearch.m", VICTIM), ("tri.m", THREE_DEFS)],
    );
    let worked = probe.errors.is_empty() && probe.numbers().iter().any(|v| (v - 5.0).abs() < 1e-12);
    assert!(
        !worked,
        "K13 no longer corrupts fminsearch in a 4-definition directory (got the correct \
         f = 5 with no error). If RunMat fixed directory-level resolution, update this canary \
         and docs/gaps.md K13. output {:?} errors {:?}",
        probe.output,
        probe.error_text()
    );
}

// ---------------------------------------------------------------- 4. 目录隔离
#[test]
fn k13_separate_directories_do_not_pollute() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());

    // 受害者目录 1 个定义 + 两个污染者目录（其中一个自身已达 3 个定义）→ 正常。
    let victim_dir = scratch("iso_victim");
    write_m(&victim_dir, "fminsearch.m", VICTIM);
    let polluter_a = scratch("iso_polluter_a");
    write_m(&polluter_a, "quadprog.m", POLLUTER);
    let polluter_b = scratch("iso_polluter_b");
    write_m(&polluter_b, "qp2.m", POLLUTER_ARGS);
    write_m(&polluter_b, "one.m", SINGLE_ONE);
    println!("K13|iso_victim + 2 dirs (one 3 defs)| per-directory counting");
    assert_works(
        &probe_victim(&[&victim_dir, &polluter_a, &polluter_b]),
        "victim dir + 2 polluter dirs",
    );
}

// ---------------------------------------------------------------- 5. 交付布局
fn toolbox_dirs() -> Vec<PathBuf> {
    let root = workspace_path("toolbox");
    let mut dirs: Vec<PathBuf> = std::fs::read_dir(&root)
        .expect("read toolbox directory")
        .filter_map(|entry| entry.ok())
        .map(|entry| entry.path())
        .filter(|path| path.is_dir())
        .collect();
    dirs.sort();
    dirs
}

/// 交付模拟：把**整棵 toolbox/**（含 40+ 个子目录）挂到搜索路径上，再挂 quadprog 的
/// 独立顶级目录 —— 与 `Engine::mount_toolbox` 的真实启动路径等价。fminsearch 与
/// quadprog 必须同时可用：这证明"新增一个顶级目录"不会连坐现有工具箱。
#[test]
fn k13_quadprog_in_own_top_dir_with_full_toolbox() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());

    let quadprog_dir = workspace_path("repro/k13-isolation/optim_quadprog");
    let mut source = String::new();
    for dir in toolbox_dirs() {
        source.push_str(&format!("addpath('{}');\n", script_path(&dir)));
    }
    source.push_str(&format!("addpath('{}');\n", script_path(&quadprog_dir)));
    source.push_str(
        "[x, fval] = fminsearch(@(v) (v(1)-1)^2 + (v(2)-2)^2, [0 0]);\n\
         fprintf('FMINSOL %g %g %g\\n', x(1), x(2), fval);\n\
         q = quadprog([2 0;0 2], [-3 -5]);\n\
         fprintf('QPSOL %g %g\\n', q(1), q(2));",
    );
    let probe = run(&source);
    println!(
        "K13|{tag:<28}| ok={:<5} out={:?} err={:?}",
        probe.errors.is_empty(),
        probe.output.trim(),
        probe.error_text(),
        tag = "delivery_full_toolbox"
    );
    probe.assert_ok("full toolbox + isolated quadprog dir");
    let values = probe.numbers();
    assert!(
        values.len() >= 5,
        "K13 delivery layout expected 5 numbers, got {:?}",
        probe.output
    );
    assert!(
        (values[0] - 1.0).abs() < 1e-3 && (values[1] - 2.0).abs() < 1e-3 && values[2].abs() < 1e-6,
        "fminsearch must still solve (1, 2) with the whole toolbox mounted; got {:?}",
        probe.output
    );
    assert!(
        (values[3] - 1.5).abs() < 1e-9 && (values[4] - 2.5).abs() < 1e-9,
        "quadprog must resolve its local helper from its own directory; got {:?}",
        probe.output
    );
}

/// 坏布局对照：把同一个 `quadprog.m` 塞回 `toolbox/optimization/` 的副本
/// （fminsearch + lsqnonneg + quadprog = 4 个定义）→ 同目录的 fminsearch 立即失败。
#[test]
fn k13_quadprog_inside_optimization_breaks_fminsearch() {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());

    let optimization = workspace_path("toolbox/optimization");
    let quadprog_dir = workspace_path("repro/k13-isolation/optim_quadprog");
    let bad = scratch("delivery_bad_layout");
    for file in ["fminsearch.m", "lsqnonneg.m"] {
        std::fs::copy(optimization.join(file), bad.join(file)).expect("copy toolbox function");
    }
    std::fs::copy(quadprog_dir.join("quadprog.m"), bad.join("quadprog.m"))
        .expect("copy quadprog fixture");
    let tag = "delivery_bad_layout";
    println!("K13|{tag:<28}| 4 defs in one dir (bad layout)");
    let bad_probe = probe_victim(&[&bad]);
    bad_probe.assert_kernel_error(
        "quadprog delivered into toolbox/optimization",
        "Not enough input arguments",
    );
}

//! tl-cli 黑盒测试：以独立进程运行 `tensorlab` 二进制，
//! 只通过 argv / stdin / stdout / stderr / 退出码 观察行为。

use std::io::Write;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};

fn bin() -> Command {
    Command::new(env!("CARGO_BIN_EXE_tensorlab"))
}

fn repo_root() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR"))
        .join("..")
        .join("..")
        .to_path_buf()
}

fn demo(name: &str) -> PathBuf {
    repo_root().join("demos").join(name)
}

fn tmp_dir() -> PathBuf {
    let d = std::env::temp_dir().join("tensorlab-cli-tests");
    std::fs::create_dir_all(&d).expect("temp dir");
    d
}

fn stdout_of(out: &std::process::Output) -> String {
    String::from_utf8_lossy(&out.stdout).to_string()
}

fn stderr_of(out: &std::process::Output) -> String {
    String::from_utf8_lossy(&out.stderr).to_string()
}

// ---------------- 元信息子命令 ----------------

#[test]
fn version_prints_banner() {
    let out = bin().arg("version").output().expect("spawn");
    assert!(out.status.success(), "exit={:?}", out.status.code());
    let s = stdout_of(&out);
    assert!(
        s.contains(concat!("TensorLab ", env!("CARGO_PKG_VERSION"))),
        "{s}"
    );
    assert!(s.contains("RunMat 0.6.2"), "{s}");
}

#[test]
fn help_lists_host_commands() {
    let out = bin().arg("help").output().expect("spawn");
    assert!(out.status.success());
    let s = stdout_of(&out);
    for want in ["vars", "clear", "figures", "version"] {
        assert!(s.contains(want), "help output missing `{want}`:\n{s}");
    }
}

#[test]
fn unknown_subcommand_fails_loudly() {
    let out = bin().arg("bogus_subcommand").output().expect("spawn");
    assert!(!out.status.success(), "unknown subcommand must fail");
    let err = stderr_of(&out);
    assert!(err.contains("unknown command"), "stderr: {err}");
}

// ---------------- run 子命令 ----------------

#[test]
fn every_demo_script_exits_zero_and_prints() {
    for name in [
        "hello_world.m",
        "matrix_ops.m",
        "plot_demo.m",
        "fft_demo.m",
        "solve_demo.m",
    ] {
        let out = bin()
            .arg("run")
            .arg(demo(name))
            .output()
            .expect("spawn run");
        assert!(
            out.status.success(),
            "`{name}` failed: exit={:?} stderr={}",
            out.status.code(),
            stderr_of(&out)
        );
        assert!(!out.stdout.is_empty(), "`{name}` produced no stdout");
    }
}

#[test]
fn fprintf_output_is_visible_on_stdout() {
    // 回归：控制台输出（fprintf / disp）必须真的写到 stdout
    let out = bin()
        .arg("run")
        .arg(demo("hello_world.m"))
        .output()
        .unwrap();
    let s = stdout_of(&out);
    assert!(s.contains("Hello from TensorLab!"), "{s}");
    assert!(s.contains("concat: TensorLab"), "{s}");
}

#[test]
fn vm_or_jit_tier_is_reported_on_stderr() {
    let out = bin().arg("run").arg(demo("matrix_ops.m")).output().unwrap();
    let err = stderr_of(&out);
    assert!(
        err.contains("[VM ") || err.contains("[JIT "),
        "expected a tier/timing status line on stderr, got: {err}"
    );
}

#[test]
fn missing_script_argument_is_a_usage_error() {
    let out = bin().arg("run").output().expect("spawn");
    assert!(!out.status.success());
    assert!(stderr_of(&out).contains("usage"), "{}", stderr_of(&out));
}

#[test]
fn missing_script_file_is_an_error() {
    let out = bin()
        .arg("run")
        .arg(tmp_dir().join("definitely_absent_xyz.m"))
        .output()
        .expect("spawn");
    assert!(!out.status.success());
}

#[test]
fn script_with_runtime_error_exits_one_and_writes_stderr() {
    let path = tmp_dir().join("bad_script.m");
    std::fs::write(&path, "this_is_not_defined_xyz();\n").unwrap();

    let out = bin().arg("run").arg(&path).output().expect("spawn");
    assert_eq!(out.status.code(), Some(1), "runtime error must exit 1");
    let err = stderr_of(&out);
    assert!(err.contains("Error"), "stderr: {err}");
}

// ---------------- REPL ----------------

#[test]
fn repl_evaluates_expressions_and_exits() {
    let mut child = bin()
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn()
        .expect("spawn repl");
    child
        .stdin
        .as_mut()
        .unwrap()
        .write_all(b"1 + 1\ns = 'hi'\nvars\nexit\n")
        .expect("write stdin");

    let out = child.wait_with_output().expect("wait");
    assert!(out.status.success(), "repl exit={:?}", out.status.code());
    let s = stdout_of(&out);
    // 无分号表达式回显为 `ans = ...`（避免用单个数字断言，banner 里也有数字）
    assert!(s.contains("ans"), "expression echo missing:\n{s}");
    assert!(s.contains("hi"), "char variable echo missing:\n{s}");
    // vars 宿主命令应列出 char 类型的 s
    assert!(s.contains("char"), "vars output missing char class:\n{s}");
}

#[test]
fn repl_exits_cleanly_on_stdin_eof() {
    let mut child = bin()
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn()
        .expect("spawn repl");
    {
        let stdin = child.stdin.as_mut().unwrap();
        stdin.write_all(b"2 * 21\n").unwrap();
    }
    // 不发送 exit，直接关闭 stdin → 应在 EOF 处正常退出
    drop(child.stdin.take());
    let out = child.wait_with_output().expect("wait");
    assert!(out.status.success(), "EOF must exit 0");
    assert!(stdout_of(&out).contains("42"), "{}", stdout_of(&out));
}

/// 非交互（stdin 是管道）会话里出错：**会话继续执行**这一点不变，
/// 但退出码从 0 改成 1（2026-12-07 `TL-L8-REPL-EXIT` 修复）。
///
/// 为什么改期望值：旧断言 `out.status.success()` 记录的是缺陷本身——管道里
/// `[x,y,z] = f2file()`（`f2file` 只声明 2 个输出）会让 stderr 出现
/// `Error (line 1): semantic function f2file expected 2 outputs, got 3`，
/// 而进程仍以 0 退出，于是 CI / `echo ... | tensorlab` 把失败当成功。
/// 修复只动「非 TTY 会话末尾的退出码」，**不动**会话内继续执行的行为，所以
/// 「出错后还能算出 3+4=7」的断言原样保留、只把退出码断言改成 1。
#[test]
fn repl_survives_an_error_and_keeps_going() {
    let mut child = bin()
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn()
        .expect("spawn repl");
    {
        let stdin = child.stdin.as_mut().unwrap();
        stdin
            .write_all(b"not_defined_xyz()\n3 + 4\nexit\n")
            .unwrap();
    }
    let out = child.wait_with_output().expect("wait");
    // 会话继续：错误行之后的行仍然执行。
    let s = stdout_of(&out);
    assert!(
        s.contains('7'),
        "session should continue after an error:\n{s}"
    );
    // 非 TTY（piped stdin）+ 未捕获错误 ⇒ 退出码 1（不中断会话，只在收尾时反映失败）。
    assert_eq!(
        out.status.code(),
        Some(1),
        "non-TTY repl with an uncaught error must exit 1, stdout={s} stderr={}",
        stderr_of(&out)
    );
    let err = stderr_of(&out);
    assert!(
        err.contains("Error"),
        "stderr must keep the error line: {err}"
    );
    assert!(
        err.contains("non-interactive session"),
        "stderr should explain why the code is non-zero: {err}"
    );
}

/// 非 TTY + 全程无错 ⇒ 退出码仍为 0（不能把修复做成常驻误伤）。
#[test]
fn repl_non_tty_clean_session_exits_zero_even_with_host_commands() {
    let mut child = bin()
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn()
        .expect("spawn repl");
    child
        .stdin
        .as_mut()
        .unwrap()
        .write_all(b"1 + 1\nvars\nhelp\nversion\nexit\n")
        .expect("write stdin");
    let out = child.wait_with_output().expect("wait");
    assert_eq!(
        out.status.code(),
        Some(0),
        "clean non-TTY session must exit 0, stderr={}",
        stderr_of(&out)
    );
    assert!(
        !stderr_of(&out).contains("non-interactive session"),
        "clean session must not print the failure banner: {}",
        stderr_of(&out)
    );
}

/// 非 TTY + 行超时：会话继续，收尾退出码 1（`run` 子命令的超时仍是 124，两者不混用）。
#[test]
fn repl_non_tty_line_timeout_exits_one_after_session_ends() {
    let mut child = bin()
        .args(["--timeout-ms", "300"])
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn()
        .expect("spawn repl");
    {
        let stdin = child.stdin.as_mut().unwrap();
        stdin.write_all(b"while true; end\n1 + 1\nexit\n").unwrap();
    }
    let out = child.wait_with_output().expect("wait");
    let s = stdout_of(&out);
    assert_eq!(
        out.status.code(),
        Some(1),
        "non-TTY repl with a timed-out line must exit 1, stdout={s} stderr={}",
        stderr_of(&out)
    );
    assert!(
        s.contains("ans"),
        "session must continue into the next line after the timeout:\n{s}"
    );
}

// ---------------- 执行超时（P1-6） ----------------

/// 死循环脚本 + 小超时：进程必须自己退出（退出码 124），而不是挂死。
///
/// **口径（团队裁决）**：本用例通过只证明「CLI 在超时后确实以 124 退出」，它
/// **不区分**「引擎协作式取消」与「CLI 硬超时兜底强杀」，因此不能当作内核
/// 可取消性的判据。判断内核是否可取消要看内核侧用例
/// （`Engine::run("t", "while true; end")` + `interrupt_handle`，不经过 CLI 兜底）。
/// 曾经观察到的该形状挂死已确认是陈旧构建产物所致、当前不复现，见 docs/cli.md「超时」。
#[test]
fn run_times_out_instead_of_hanging() {
    let dir = tmp_dir();
    let script = dir.join("infinite_loop.m");
    std::fs::write(&script, "while true; end\n").expect("write script");

    let started = std::time::Instant::now();
    let out = bin()
        .args(["run", "--timeout-ms", "300"])
        .arg(&script)
        .output()
        .expect("spawn tensorlab");
    let elapsed = started.elapsed();

    // 超时语义由下面的「退出码 124 + stderr timed out」两条断言精确保证；
    // 本条只用于兜底检出真正的挂死（进程永不退出）。
    // CLI 侧硬超时看门狗保证最迟 `timeout + 2s 宽限` 就以 124 退出（见 main.rs
    // `HardDeadline`），所以 10s 既不卡并行 `cargo test --workspace` 的 spawn 抖动，
    // 又能立刻抓住「内核不响应中断导致挂死」的回归（300ms 超时却跑满 10s）。
    assert!(
        elapsed < std::time::Duration::from_secs(10),
        "进程疑似挂死：{elapsed:?}"
    );
    assert_eq!(
        out.status.code(),
        Some(124),
        "expected timeout exit code 124, stderr={}",
        stderr_of(&out)
    );
    assert!(
        stderr_of(&out).contains("timed out"),
        "stderr={}",
        stderr_of(&out)
    );
}

/// `--timeout-ms` 存在时，正常脚本仍应成功（不能把超时做成常驻误伤）。
#[test]
fn run_with_timeout_flag_still_succeeds_for_fast_scripts() {
    let dir = tmp_dir();
    let script = dir.join("fast_with_timeout.m");
    std::fs::write(&script, "x = 21 * 2;\nfprintf('x=%d\\n', x);\n").expect("write script");

    let out = bin()
        .args(["run", "--timeout-ms", "5000"])
        .arg(&script)
        .output()
        .expect("spawn tensorlab");
    assert!(
        out.status.success(),
        "exit={:?} stderr={}",
        out.status.code(),
        stderr_of(&out)
    );
    assert!(stdout_of(&out).contains("x=42"), "{}", stdout_of(&out));
}

// ---------------- run 的 stdout 逐字节出口（print_report 原样输出） ----------------
//
// 为什么要有这一组：`tensorlab run` 的 stdout 由 `main.rs::print_report` 的 `Output` 分支
// 决定。该分支曾给每条 output entry「拼完再补一个 `\n`」，把同一行内的多段 `fprintf`
// 切成多行。**这个缺陷在原有测试里是隐形的**：本文件其余 16 条断言的 stdout 检查全是
// `contains` 子串匹配（`contains("a=1")` 改前改后都通过），对「一行还是两行」完全不敏感，
// 所以修掉之后没有任何用例能拦住它回归。下面两条用逐字节 `assert_eq!` 补上这个哨兵
// （新增断言属于「加尺子」，不改动任何既有用例的期望值）。

/// stdout 的 hex 形态：断言失败时一并打出字节事实，避免"看着像"式的排查。
fn hex_of(bytes: &[u8]) -> String {
    bytes.iter().map(|b| format!("{b:02X}")).collect()
}

/// **新增断言**：不带 `\n` 的 `fprintf` 片段必须原样拼在同一行。
///
/// 守的行为：`print_report` 的 `Output` 分支不得给条目补换行。
/// `fprintf('a=%d',1); fprintf(' b=%d\n',2)` 的期望 stdout 是 `a=1 b=2\n` 一行；
/// 缺陷存在时是 `a=1\n b=2\n` 两行（hex 差异见
/// docs/review/2026-12-08-cli-print-verbatim-app-ide.md）。
#[test]
fn run_keeps_newline_less_fprintf_fragment_on_one_line() {
    let dir = tmp_dir();
    let script = dir.join("fprintf_no_newline_split.m");
    std::fs::write(&script, "fprintf('a=%d',1); fprintf(' b=%d\\n',2);\n").expect("write script");

    let out = bin()
        .arg("run")
        .arg(&script)
        .output()
        .expect("spawn tensorlab");
    assert!(
        out.status.success(),
        "exit={:?} stderr={}",
        out.status.code(),
        stderr_of(&out)
    );
    assert_eq!(
        out.stdout,
        b"a=1 b=2\n".to_vec(),
        "stdout 必须逐字节等于 `a=1 b=2\\n`（不带 \\n 的片段不得另起一行）；\
         stdout_hex={} stdout={:?}",
        hex_of(&out.stdout),
        stdout_of(&out)
    );
}

/// **新增断言**：一行内多段片段必须拼成一行，而各自带 `\n` 的相邻行不得被合并。
///
/// 同一个哨兵的双向版本：上界「不切行」+ 下界「不并航」。三段拼接取的是缺陷最小复现
/// （改前实测为 `x`/`y`/`z` 三行，见报告 §0 主证据），后两段验证带 `\n` 的输出仍是两行。
#[test]
fn run_neither_splits_fragments_nor_merges_lines() {
    let dir = tmp_dir();
    let script = dir.join("fprintf_fragments_and_lines.m");
    std::fs::write(
        &script,
        "fprintf('p'); fprintf('q'); fprintf('r\\n');\nfprintf('c=%d\\n',3); fprintf('d=%d\\n',4);\n",
    )
    .expect("write script");

    let out = bin()
        .arg("run")
        .arg(&script)
        .output()
        .expect("spawn tensorlab");
    assert!(
        out.status.success(),
        "exit={:?} stderr={}",
        out.status.code(),
        stderr_of(&out)
    );
    assert_eq!(
        out.stdout,
        b"pqr\nc=3\nd=4\n".to_vec(),
        "stdout 必须逐字节等于 `pqr\\nc=3\\nd=4\\n`（片段拼成一行、带 \\n 的行各自成行）；\
         stdout_hex={} stdout={:?}",
        hex_of(&out.stdout),
        stdout_of(&out)
    );
}

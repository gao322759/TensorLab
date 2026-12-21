//! K44 canary：函数**元数（arity）**校验两个方向都必须与 MATLAB 一致。
//!
//! 背景（gaps.md K44）：RunMat 的 `arguments` 块只校验「多传」，不校验「少传」/
//! 「必填缺失」。缺失参数以「未赋值槽位」保留，函数体不读它就静默成功 ⇒
//! 任何「少传参数」形态的 abnormal 用例在 TL 下**假通过**。
//! 输出侧 `requested_outputs > fixed_outputs` 已有检查（`collect_function_outputs`），
//! 本用例同时把它钉住，防回归。
//!
//! ## 判据陷阱（2026-12-07 双探针实测，务必先读懂再改断言）
//!
//! 「调 `f()` 时报了 `Not enough input arguments.`」**本身不能证明元数校验存在**：
//! - `function req(x); arguments x; end; disp(x); end` 调 `req()` 也会报同一句，
//!   但成因是**函数体读了未赋值变量**（读未赋值变量本来就报这个文本）；
//! - `function req2(x); arguments x; end; end`（体内**不读** `x`）调 `req2()` 在
//!   修复前是 `REQ2_BODY_RAN` + 正常返回 —— 这才是真缺口。
//!
//! ⇒ **只有「体内不读该变量、缺失仍被拒」才是真元数校验**。本文件的
//! `required_argument_missing_is_rejected_at_call_time` 用的是 `req2` 形态，断言
//! 「body 没跑 + 调用没返回」，不要改成读变量的形态，否则测试会退化成伪证据。
//!
//! ## 输出侧判据陷阱
//!
//! 判断「多取输出是否被拒绝」**不能只看 exit code**：
//! - `tl run f2.m`（文件是函数文件、不是脚本）只定义不执行 → exit=0、无输出；
//! - REPL/管道路径会打印 `Error ... expected 2 outputs, got 3` 但 **REPL 进程 exit=0**。
//! 两种形态都会让只看 exit 的探针误判「静默返回」。可核判据是「stdout/stderr 里有没有
//! 该错误文本」，本文件用 `Engine::run_path` + `report.error` 断言，不依赖进程退出码。
//!
//! MATLAB 语义（本用例固定的真值）：
//! - `function f(x); arguments x; end` 调 `f()` → `Not enough input arguments.`（MATLAB:minrhs）；
//! - `arguments x double` 同理（类型约束不改变「必填」性质）；
//! - `function f(a,b)` 调 `f(1,2,3)` → 报「输入过多」；
//! - `function [a,b]=g()` 调 `[x,y,z]=g()` → `输出参数太多。`（MATLAB:TooManyOutputs）；
//! - **可选参数（有默认值）不受影响**：`arguments x double = 5` 调 `f()` 得 5。
//!
//! 运行（仓库根）：
//! ```text
//! cargo test -p tl-kernel --test k44_arity -- --nocapture
//! ```

use std::path::PathBuf;
use std::sync::Mutex;

use tl_kernel::Engine;
use tl_types::StreamEntryPayload;

/// 内核会话级状态需要串行化，避免与其它 canary 互相干扰。
static KERNEL_LOCK: Mutex<()> = Mutex::new(());

/// 每个用例写一个独立临时目录，避免 K13/K14 的目录级解析污染。
struct Scratch(PathBuf);

impl Scratch {
    fn new(tag: &str) -> Self {
        let dir = std::env::temp_dir().join(format!(
            "tl-k44-{tag}-{}-{}",
            std::process::id(),
            std::time::SystemTime::now()
                .duration_since(std::time::UNIX_EPOCH)
                .map(|d| d.as_nanos())
                .unwrap_or(0)
        ));
        std::fs::create_dir_all(&dir).expect("create scratch dir");
        Scratch(dir)
    }

    /// 写入 `main.m` 并执行（Path 请求，与 CLI 走同一条解析路径）。
    fn run_main(&self, source: &str) -> (String, Option<String>) {
        let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
        let main = self.0.join("main.m");
        std::fs::write(&main, source).expect("write main.m");
        let mut engine = Engine::new().expect("engine");
        let report = engine.run_path(&main.to_string_lossy(), source);
        let mut out = String::new();
        for entry in &report.events {
            if let StreamEntryPayload::Output { text } = entry {
                out.push_str(text);
            }
        }
        (out, report.error.map(|err| err.message))
    }
}

impl Scratch {
    /// 往同一临时目录写一个附属 `.m` 文件（用于「独立函数文件」形态的探针）。
    fn write(&self, name: &str, source: &str) -> String {
        let path = self.0.join(name);
        std::fs::write(&path, source).expect("write companion m file");
        path.to_string_lossy().into_owned()
    }
}

impl Drop for Scratch {
    fn drop(&mut self) {
        let _ = std::fs::remove_dir_all(&self.0);
    }
}

/// 输入侧方向 1：`arguments x`（必填）缺参调用必须报错，
/// 且**不得**靠"函数体读了未赋值变量"这种副作用报错。
#[test]
fn required_argument_missing_is_rejected_at_call_time() {
    let scratch = Scratch::new("req");
    let (out, err) = scratch.run_main(
        r#"req2();
disp('CALL_RETURNED_WITHOUT_ERROR');

function req2(x)
arguments
    x
end
disp('REQ2_BODY_RAN');
end
"#,
    );
    let err = err.expect("calling req2() with a missing required argument must error");
    assert!(
        err.contains("Not enough input arguments"),
        "expected MATLAB:minrhs text, got {err}"
    );
    assert!(
        !out.contains("REQ2_BODY_RAN"),
        "function body must not run when a required argument is missing, output was {out:?}"
    );
    assert!(
        !out.contains("CALL_RETURNED_WITHOUT_ERROR"),
        "call must abort, output was {out:?}"
    );
}

/// 输入侧方向 2：带类型约束的必填参数同样不能漏。
#[test]
fn typed_required_argument_missing_is_rejected() {
    let scratch = Scratch::new("typed");
    let (out, err) = scratch.run_main(
        r#"ft();
disp('CALL_RETURNED_WITHOUT_ERROR');

function ft(x)
arguments
    x double
end
disp('FT_BODY_RAN');
end
"#,
    );
    let err = err.expect("calling ft() with a missing typed argument must error");
    assert!(
        err.contains("Not enough input arguments"),
        "expected MATLAB:minrhs text, got {err}"
    );
    assert!(
        !out.contains("FT_BODY_RAN"),
        "body must not run, got {out:?}"
    );
}

/// 输入侧方向 2 的反面：**可选参数（有默认值）不得被误伤**。
#[test]
fn optional_argument_with_default_still_runs() {
    let scratch = Scratch::new("default");
    let (out, err) = scratch.run_main(
        r#"d = opt();
fprintf('%d\n', d);

function d = opt(x)
arguments
    x double = 5
end
d = x;
end
"#,
    );
    assert_eq!(err, None, "optional argument with default must not error");
    assert_eq!(
        out.trim(),
        "5",
        "default value must be applied, got {out:?}"
    );
}

/// 输入侧方向 3（既有行为，防回归）：多传必须仍然报错。
#[test]
fn too_many_inputs_is_still_rejected() {
    let scratch = Scratch::new("toomany");
    let (_out, err) = scratch.run_main(
        r#"two(1, 2, 3);

function two(a, b)
disp(a + b);
end
"#,
    );
    let err = err.expect("extra inputs must be rejected");
    assert!(
        err.to_lowercase().contains("expected") || err.to_lowercase().contains("too many"),
        "expected an arity error, got {err}"
    );
}

/// 输出侧方向：`nargout` 超过函数可提供的输出个数必须报错（MATLAB:TooManyOutputs）。
#[test]
fn too_many_outputs_is_rejected() {
    let scratch = Scratch::new("nargout");
    let (_out, err) = scratch.run_main(
        r#"[x, y, z] = g2();
disp(x);

function [a, b] = g2()
a = 1;
b = 2;
end
"#,
    );
    let err = err.expect("requesting more outputs than declared must error");
    assert!(
        err.contains("outputs") || err.contains("输出参数太多"),
        "expected MATLAB:TooManyOutputs, got {err}"
    );
}

/// 输出侧方向 2：**脚本顶层** `[x,y,z] = f2()` 调**独立函数文件**（不是文件内局部函数）。
///
/// 之所以单列：这是 2026-12-07 04:27 那次「静默返回」误报的形态源头——`tl run f2.m`
/// 跑的是**函数文件本身**（只定义、不执行），exit=0 零输出；REPL 路径会打印错误文本
/// 但进程 exit=0。只看退出码就会把它误判成「TL 不拦多取输出」。本用例走
/// `Engine::run_path(main.m)`（脚本），判据是 `report.error` 而不是退出码。
#[test]
fn too_many_outputs_from_separate_function_file_is_rejected() {
    let scratch = Scratch::new("nargout_file");
    scratch.write(
        "f2.m",
        r#"function [a, b] = f2()
a = 1;
b = 2;
end
"#,
    );
    let main = scratch.write(
        "main.m",
        r#"[x, y, z] = f2();
disp('CALL_RETURNED_WITHOUT_ERROR');
"#,
    );
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let source = std::fs::read_to_string(&main).expect("read main.m");
    let mut engine = Engine::new().expect("engine");
    let report = engine.run_path(&main, &source);
    let mut out = String::new();
    for entry in &report.events {
        if let StreamEntryPayload::Output { text } = entry {
            out.push_str(text);
        }
    }
    let err = report
        .error
        .map(|err| err.message)
        .expect("[x,y,z]=f2() on a 2-output function file must error");
    assert!(
        err.contains("expected 2 outputs") || err.contains("got 3"),
        "expected TooManyOutputs diagnostic, got {err}"
    );
    assert!(
        !out.contains("CALL_RETURNED_WITHOUT_ERROR"),
        "call must abort, output was {out:?}"
    );
}

/// 输出侧反面对照：请求**少于**声明个数仍合法（MATLAB 允许）。
#[test]
fn fewer_outputs_than_declared_is_allowed() {
    let scratch = Scratch::new("nargout_fewer");
    let (out, err) = scratch.run_main(
        r#"k = g3();
fprintf('%d\n', k);

function [a, b] = g3()
a = 7;
b = 9;
end
"#,
    );
    assert_eq!(err, None, "requesting fewer outputs must be legal");
    assert_eq!(
        out.trim(),
        "7",
        "first output must be returned, got {out:?}"
    );
}

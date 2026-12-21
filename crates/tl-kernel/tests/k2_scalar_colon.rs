//! K2 canary：**标量的切片读取 / 切片赋值**必须与 MATLAB 的 1x1 语义一致。
//!
//! 背景（gaps.md K2）：RunMat 把标量建模为无形状变体（`Num`/`Int`/`Bool`/`Complex`），
//! 历史上只有一维数值下标 `x(1)` 走通标量分支，`x(:)`、`x(1,1)`、`x(:,:)`、`x(end)`、
//! `x([])` 一律报 `Slicing only supported on tensors`；`x(:) = v` 报
//! `Slicing assignment only supported on tensors or string arrays`。
//!
//! 真实影响：toolbox 对拍的**报告序列化代码**就是 `d = size(x); v = x(:);`，
//! 因此 56 个函数 / 213 条用例「函数已算出结果却记成 KNOWN」
//! （见 docs/review/2026-12-07-case-classification-toolbox-lead.md）。
//!
//! MATLAB 语义（本用例固定这些）：
//! - `x = 5; v = x(:)` → `v` 为 1x1 double，值 5，**类不变**；
//! - `x(:) = 7` → `x` 变 7；`x(:) = [7 8]` → 报「元素数不一致」类错误；
//! - `x(2)` / `x(4)` → 越界错误；
//! - `logical`/`int8`/复数标量同样可 `(:)`，且返回类不变。
//!
//! 运行（仓库根）：
//! ```text
//! cargo test -p tl-kernel --test k2_scalar_colon -- --nocapture
//! ```

use std::fmt::Write as _;
use std::sync::Mutex;

use tl_kernel::Engine;
use tl_types::StreamEntryPayload;

/// 内核会话级状态（取消标志/工作区）需要串行化，避免与其它 canary 互相干扰。
static KERNEL_LOCK: Mutex<()> = Mutex::new(());

fn run(script: &str) -> (String, Option<String>) {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let mut engine = Engine::new().expect("engine");
    let report = engine.run("<k2-canary>", script);
    let mut out = String::new();
    for entry in &report.events {
        if let StreamEntryPayload::Output { text } = entry {
            out.push_str(text);
        }
    }
    (out, report.error.map(|err| err.message))
}

/// 打印 `class / rows / cols / 值` 四元组，用于同时断言「值对」与「类/形状不变」。
///
/// 值一律用 `%d`（本文件所有断言值都是整数值）：本机 `fprintf('%g', 5)` 会打成 `5.`
/// （尾点），那是 L3/L4 printf 格式实现缺陷（2026-12-07 platform 实测，pre-K2 副本同样
/// 复现，与 K2 无关，见 docs/gaps.md「%g 尾点」行）。用 `%d` 打印整数值在 MATLAB 与
/// TensorLab 两侧都是 `5`，**既不用改断言去迁就缺陷，也不会让格式缺陷掩盖 K2**。
const SIGNATURE: &str = "fprintf('%s %d %d %d\\n', class(v), size(v,1), size(v,2), v);";

#[test]
fn scalar_colon_read_returns_the_scalar_itself() {
    let script = format!("x = 5;\nv = x(:);\n{SIGNATURE}");
    let (out, err) = run(&script);
    assert_eq!(err, None, "x(:) on a scalar must not error");
    assert_eq!(out.trim(), "double 1 1 5", "x(:) must be 1x1 double");
}

#[test]
fn scalar_other_slice_forms_behave_like_matlab() {
    // MATLAB 对 1x1 数组：x(1)、x(:,:)、x(1:1)、x(1,1,1) 全部合法。
    // 注：`x(1,1)` / `x(end)` 的读侧仍走在另一条指令路径（`Instr::Index` →
    // `runmat_runtime::builtins::common::indexing::generic_index`），本轮未覆盖，
    // 见下方 `scalar_read_forms_outside_colon_path_are_still_missing`（#[ignore]）与 gaps.md。
    let cases = [
        ("x = 5;\nv = x(1);", "double 1 1 5"),
        ("x = 5;\nv = x(:, :);", "double 1 1 5"),
        ("x = 5;\nv = x(1:1);", "double 1 1 5"),
        ("x = 5;\nv = x(1, 1, 1);", "double 1 1 5"),
    ];
    for (body, expected) in cases {
        let script = format!("{body}\n{SIGNATURE}");
        let (out, err) = run(&script);
        assert_eq!(err, None, "case\n{body}\nmust not error");
        assert_eq!(out.trim(), expected, "case\n{body}");
    }
}

#[test]
fn scalar_colon_assignment_writes_the_single_element() {
    let (out, err) = run("x = 5;\nx(:) = 7;\nfprintf('%d\\n', x);");
    assert_eq!(err, None, "x(:) = 7 must not error");
    assert_eq!(out.trim(), "7");

    // 累积形态：先切片写再切片读（报告序列化的真实用法）。
    let (out, err) = run("x = 5;\nx(:) = 7;\nv = x(:);\nfprintf('%d\\n', v);");
    assert_eq!(err, None);
    assert_eq!(out.trim(), "7");
}

#[test]
fn scalar_colon_keeps_each_class() {
    let cases = [
        ("x = int8(5);\nv = x(:);", "int8 1 1 5"),
        ("b = true;\nv = b(:);", "logical 1 1 1"),
    ];
    for (body, expected) in cases {
        let script = format!("{body}\n{SIGNATURE}");
        let (out, err) = run(&script);
        assert_eq!(err, None, "case\n{body}\nmust not error");
        assert_eq!(out.trim(), expected, "case\n{body}");
    }

    // 复数标量：`class`/`size` 与实部虚部分开断言。
    // 为什么不走上面的 SIGNATURE：`fprintf('%d', 1+2i)` 现在报
    // `fprintf: expected numeric argument, got Complex(1.0, 2.0)`——MATLAB 会打实部，
    // 这是 printf 的独立缺口（与 `%g` 尾点同族，归 L3/L4），本轮不改；这里显式绕开它，
    // 只验证 K2 关心的「切片后类不变 + 虚部不被吞」。
    let (out, err) = run("z = 1 + 2i;\nv = z(:);\nfprintf('%s %d %d %d %d\\n', class(v), size(v,1), size(v,2), real(v), imag(v));");
    assert_eq!(err, None, "complex scalar x(:) must not error");
    assert_eq!(
        out.trim(),
        "double 1 1 1 2",
        "x(:) must keep class and the imaginary part"
    );
}

#[test]
fn scalar_colon_assignment_keeps_logical_and_complex_semantics() {
    // logical 标量赋值：非零 → true（MATLAB 同）。
    let (out, err) = run("b = true;\nb(:) = 5;\nfprintf('%s %d\\n', class(b), double(b));");
    assert_eq!(err, None);
    assert_eq!(out.trim(), "logical 1");

    // 实标量赋复数：MATLAB 提升为复数 double。
    let (out, err) =
        run("x = 5;\nx(:) = 1 + 2i;\nfprintf('%s %d %d\\n', class(x), real(x), imag(x));");
    assert_eq!(err, None);
    assert_eq!(out.trim(), "double 1 2");
}

#[test]
fn scalar_slice_rejects_bad_rhs() {
    // RHS 元素数不匹配（MATLAB: "the number of elements in B and I must be the same"）。
    let (_, err) = run("x = 5;\nx(:) = [7 8];");
    let err = err.expect("multi-element RHS into a scalar slice must error");
    assert!(
        err.contains("number of elements") || err.contains("same"),
        "unexpected error text: {err}"
    );

    // 空选择 + 非空 RHS：MATLAB 同样报元素数不匹配。
    let (_, err) = run("x = 5;\nx([]) = 7;");
    let err = err.expect("x([]) = 7 on a scalar must error");
    assert!(
        err.contains("number of elements") || err.contains("same"),
        "unexpected error text: {err}"
    );
}

/// **K2 残留缺口（第二批）**：标量的这些读形态**仍然会报错**，本轮未修。
///
/// 为什么单独列而不是删掉：它们是 K2 的同一个语义面（标量 = 1x1），删掉断言就等于
/// 假装缺口不存在。这里用 `#[ignore]` 显式冻结"MATLAB 正确语义"，同时在任何一次
/// `--ignored` 运行时立刻暴露现状；缺口本身登记在 `docs/gaps.md` 的 K2 行。
///
/// 2026-12-07 实测（after 二进制 `4D49D626…`）：
/// ```text
/// x(1,1)  → Error: Slicing only supported on tensors        （MATLAB: 5）
/// x(end)  → Error: Index out of bounds                      （MATLAB: 5）
/// x(2)    → Error: Slicing only supported on tensors        （MATLAB: Index exceeds…not exceed 1）
/// b(1)    → Error: Cannot index value of type Bool(true)    （MATLAB: true）
/// z(1)    → Error: Cannot index value of type Complex(...)  （MATLAB: 1+2i）
/// ```
/// 根因：这些形态不走 `IndexSlice/IndexSliceExpr`（本轮已修），而走
/// `Instr::Index` → `paren_index_value` → `runmat_runtime::builtins::common::indexing::generic_index`
/// 的标量分支（现在只放行 `indices.len()==1 && indices[0]==1.0`，且 `Bool`/`Complex` 落到
/// "Cannot index value of type …" 的兜底）。
#[test]
#[ignore = "K2 残留缺口：标量的 x(1,1)/x(end)/x(2)/b(1)/z(1) 读仍报错，见 gaps.md K2 行"]
fn scalar_read_forms_outside_colon_path_are_still_missing() {
    let expect_scalar = ["double 1 1 5", "double 1 1 5"];
    let bodies = ["x = 5;\nv = x(1, 1);", "x = 5;\nv = x(end);"];
    for (body, expected) in bodies.iter().zip(expect_scalar) {
        let script = format!("{body}\n{SIGNATURE}");
        let (out, err) = run(&script);
        assert_eq!(err, None, "case\n{body}\nmust not error");
        assert_eq!(out.trim(), expected, "case\n{body}");
    }

    // 越界文案（MATLAB: "Index exceeds the number of array elements. Index must not exceed 1."）
    let (_, err) = run("x = 5;\nv = x(2);");
    let err = err.expect("x(2) on a scalar must error");
    assert!(err.contains("exceed"), "unexpected error text: {err}");

    // Bool / Complex 标量的一维读。
    let (out, err) = run("b = true;\nv = b(1);\nfprintf('%s %d\\n', class(v), v);");
    assert_eq!(err, None, "b(1) must not error");
    assert_eq!(out.trim(), "logical 1");

    let (out, err) = run("z = 1 + 2i;\nv = z(1);\nfprintf('%d %d\\n', real(v), imag(v));");
    assert_eq!(err, None, "z(1) must not error");
    assert_eq!(out.trim(), "1 2");
}

#[test]
fn vector_and_matrix_slicing_did_not_regress() {
    // 列主序展开：与 MATLAB 一致。
    let (out, err) = run("v = [1 2 3];\nw = v(:);\nfprintf('%d %d %d %d %d\\n', size(w,1), size(w,2), w(1), w(2), w(3));");
    assert_eq!(err, None);
    assert_eq!(out.trim(), "3 1 1 2 3");

    let (out, err) = run("M = [1 2; 3 4];\nw = M(:);\nfprintf('%d %d %d %d %d %d\\n', size(w,1), size(w,2), w(1), w(2), w(3), w(4));");
    assert_eq!(err, None);
    assert_eq!(out.trim(), "4 1 1 3 2 4");

    // 列向量 + 切片赋值仍正常。
    let (out, err) = run("v = [1 2 3]';\nv(:) = 9;\nfprintf('%d %d %d\\n', v(1), v(2), v(3));");
    assert_eq!(err, None, "column vector slice assign must not regress");
    assert_eq!(out.trim(), "9 9 9");
}

#[test]
fn empty_selection_on_scalar_is_empty_and_does_not_error() {
    // MATLAB: x = 5; w = x([]) → 0x0 double。
    let mut script = String::new();
    let _ = write!(
        script,
        "x = 5;\nw = x([]);\nfprintf('%d %d\\n', size(w,1), size(w,2));"
    );
    let (out, err) = run(&script);
    assert_eq!(err, None, "x([]) on a scalar must not error");
    assert_eq!(out.trim(), "0 0");
}

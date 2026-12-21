//! L1 canary：`roots` 的**三次多项式**分支必须返回真正的根（`polyval` 残差 ≈ 0）。
//!
//! 背景（docs/gaps.md K48 / 任务 `TL-L1-ROOTS-CUBIC`）：旧实现无论判别式符号都对
//! `-q/2 ± sqrt(Δ)` 取**复立方根主值**，令「一实根 + 一对共轭复根」的三次多项式返回
//! 非根值——`roots([1 -4 6 -4])` 给 `2.3660+0.2113i / 1+0.5774i / 0.6340-0.7887i`，
//! `polyval` 残差量级 ~1（不是 0）；而同一伴随矩阵用 `eig` 求值是正确的。
//!
//! 修法：实系数按判别式三分支（Δ>0 实数立方根 / Δ=0 闭式重根 / Δ<0 三角式），
//! 复系数落回「伴随矩阵 + Schur」路径。**顺序问题（是否与 MATLAB 逐元素一致）
//! 不属本 canary**，那是 `TL-ORDER-A-ROOTS` 的范围。
//!
//! 运行（仓库根）：
//! ```text
//! cargo test -p tl-kernel --test roots_cubic -- --nocapture
//! ```
//!
//! ---
//!
//! # ⚠ 关于本文件里的「分派指纹」断言（**故意收紧，不是容差写错**）
//!
//! `triple_root_stays_exact` 与 `dispatch_branches_have_distinct_fingerprints` 里有三处
//! **精确相等**形式的断言：
//!
//! | 断言 | 位置 | 用途 |
//! |---|---|---|
//! | `re == -1.0 && im == 0.0` | `dispatch_branches_have_distinct_fingerprints`（Δ=0 段） | 三重根必须由**闭式**给出（逐位精确） |
//! | `im == 0.0`（逐位） | 同上（Δ<0 三角式段） | 三个实根必须走**三角分支**，不得退化成复路径 |
//! | `(|im| - 1.0).abs() < 1e-12`（实数根 2 + 共轭对 `1±1i`） | 同上（Δ>0 段） | 共轭对必须是 `±1i`；旧 Cardano 缺陷给 `±0.2113 / ±0.5774` |
//!
//! **它们不是"精度断言"，而是"分派指纹"断言：用精确形态反查"代码走了哪条分支"。**
//! 之所以必须这么紧：`polyval` 残差**验不出分派错误**——本该走 `Δ=0` 闭式却被塞进
//! 「伴随矩阵 + Schur」时，结果**仍然是根**（残差 ~1e-16），但三重根会被打散成 `-1±1e-5i`。
//! 松容差写法的测试在这种情况下会**静默通过**，而这正是本 canary 存在的理由。
//!
//! **未来算法变更导致这些断言变红时，禁止直接放宽容差**（那是"改尺子"）。正确顺序：
//! ① 先判定**分派是否仍然正确**（该走的分支有没有走到）；
//! ② 若分派正确、只是形态变化（例如换了求解器），**改写断言的"指纹"**并在此段落记录原因；
//! ③ 若分派错了，**改实现**，不改断言。
//!
//! 判据背景见 `docs/testing/root-accuracy-metric-trap.md` 与
//! `docs/review/2026-12-07-K48-roots-cubic-cardano.md` §6.3/§7.1。

use std::sync::Mutex;

use tl_kernel::Engine;
use tl_types::StreamEntryPayload;

static KERNEL_LOCK: Mutex<()> = Mutex::new(());

fn run(script: &str) -> (String, Option<String>) {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let mut engine = Engine::new().expect("engine");
    let report = engine.run("<roots-cubic-canary>", script);
    let mut out = String::new();
    for entry in &report.events {
        if let StreamEntryPayload::Output { text } = entry {
            out.push_str(text);
        }
    }
    (out, report.error.map(|err| err.message))
}

/// 打印「编号 + 残差 + 尺度」，供 Rust 侧断言。残差用 `max(abs(polyval(p, r)))`，
/// 尺度用 `Σ |p_j| · max|r|^(deg-j)`（Horner 式上界），判定 `残差 ≤ 1e-12 × 尺度`。
fn residual_report(polys: &[(&str, &str)]) -> Vec<(String, f64, f64)> {
    let mut script = String::new();
    // 注意：cell 字面量的行分隔符必须用 `;`——TensorLab 解析器**不接受换行**当行分隔符
    // （换行分隔会报 `Syntax error at position N: expected '}' to close cell literal`，
    //  2026-12-07 实测，见 `.tmp\k48\cell_newline.m` vs `cell_semi.m`）。
    script.push_str("polys = {");
    for (i, (_, p)) in polys.iter().enumerate() {
        if i > 0 {
            script.push(';');
        }
        script.push_str(p);
    }
    script.push_str("};\n");
    script.push_str(
        "for k = 1:numel(polys)\n  p = polys{k};\n  r = roots(p);\n  resid = polyval(p, r);\n  m = max(abs(r));\n  sc = 0;\n  for j = 1:numel(p)\n    sc = sc + abs(p(j)) * m^(numel(p) - j);\n  end\n  fprintf('RESID %d %.17g %.17g\\n', k, max(abs(resid)), max(1, sc));\nend\n",
    );
    let (out, err) = run(&script);
    assert!(
        err.is_none(),
        "roots/polyval must not error: {err:?}\n{out}"
    );
    let mut rows = Vec::new();
    for line in out.lines() {
        if let Some(rest) = line.trim().strip_prefix("RESID ") {
            let mut it = rest.split_whitespace();
            let idx: usize = it.next().expect("idx").parse().expect("idx parse");
            let resid: f64 = it.next().expect("resid").parse().expect("resid parse");
            let scale: f64 = it.next().expect("scale").parse().expect("scale parse");
            rows.push((polys[idx - 1].0.to_string(), resid, scale));
        }
    }
    assert_eq!(
        rows.len(),
        polys.len(),
        "expected one RESID line per polynomial, got {out}"
    );
    rows
}

/// 11 条三次多项式（含一实两复、三重根、零根、前导系数非 1、极端系数比）残差必须 ≈ 0。
#[test]
fn cubic_roots_are_actual_roots() {
    let polys = [
        ("one_real_two_complex_a", "[1 -4 6 -4]"),
        ("one_real_two_complex_b", "[1 -5 11 -15]"),
        ("triple_root_neg1", "[1 3 3 1]"),
        ("triple_root_pos1", "[1 -3 3 -1]"),
        ("three_real_roots", "[1 -6 11 -6]"),
        ("two_roots_den", "[1 3 2]"),
        ("leading_coeff_7", "[7 -14 7 0]"),
        ("root_at_zero", "[1 0 -1 0]"),
        ("complex_cube_roots", "[1 0 0 8]"),
        ("extreme_ratio", "[1 -1000 1 -1]"),
        ("pure_imag_pair", "[1 -2 5 -0]"),
    ];
    // 门槛：残差 ≤ 1e-12 × 尺度（尺度见 `residual_report`；MATLAB/伴随矩阵路径典型 ~1e-15）。
    let rows = residual_report(&polys);
    for (name, resid, scale) in &rows {
        assert!(
            *resid <= 1e-12 * scale,
            "roots of {name} are not actual roots: max|polyval| = {resid:e}, scale = {scale:e}, ratio = {:e}",
            resid / scale
        );
    }
}

/// 三重根必须给精确值（不允许为修「非根」把三重根精度弄差）。
#[test]
fn triple_root_stays_exact() {
    let (out, err) = run(r#"r = roots([1 3 3 1]);
fprintf('N %d\n', numel(r));
for k = 1:numel(r)
  fprintf('R %.17g %.17g\n', real(r(k)), imag(r(k)));
end
"#);
    assert!(err.is_none(), "roots must not error: {err:?}");
    let mut count = 0usize;
    for line in out.lines() {
        if let Some(rest) = line.trim().strip_prefix("R ") {
            let mut it = rest.split_whitespace();
            let re: f64 = it.next().expect("re").parse().expect("re parse");
            let im: f64 = it.next().expect("im").parse().expect("im parse");
            assert!(
                (re + 1.0).abs() < 1e-12,
                "triple root must be -1 with precision 1e-12, got {re}"
            );
            assert!(im.abs() < 1e-12, "triple root must be real, got imag {im}");
            count += 1;
        } else if let Some(rest) = line.trim().strip_prefix("N ") {
            assert_eq!(rest.trim(), "3", "expected 3 roots");
        }
    }
    assert_eq!(count, 3, "expected 3 root rows, output was {out}");
}

/// 复系数三次多项式：判别式分支不可靠，必须走伴随矩阵路径且仍是真根。
#[test]
fn complex_coefficient_cubic_still_returns_roots() {
    let (out, err) = run(r#"p = [1, -2+1i, 3-1i, -1];
r = roots(p);
resid = polyval(p, r);
fprintf('N %d\n', numel(r));
fprintf('RESID %.17g\n', max(abs(resid)));
"#);
    assert!(
        err.is_none(),
        "complex-coefficient roots must not error: {err:?}"
    );
    let mut resid = f64::NAN;
    for line in out.lines() {
        if let Some(rest) = line.trim().strip_prefix("N ") {
            assert_eq!(rest.trim(), "3", "expected 3 roots");
        } else if let Some(rest) = line.trim().strip_prefix("RESID ") {
            resid = rest.trim().parse().expect("resid parse");
        }
    }
    assert!(
        resid < 1e-9,
        "complex-coefficient cubic roots must satisfy polyval, got {resid:e}"
    );
}

/// 度 2 与度 4 分支不得被本次改动影响（同一脚本里三种次数一起跑）。
#[test]
fn other_degrees_unchanged() {
    let (out, err) = run(r#"q2 = roots([1 -3 2]);
fprintf('Q %d %.17g %.17g\n', numel(q2), q2(1), q2(2));
q4 = roots([1 -10 35 -50 24]);
fprintf('L %d\n', numel(q4));
fprintf('QR %.17g\n', max(abs(polyval([1 -10 35 -50 24], q4))));
"#);
    assert!(err.is_none(), "quadratic/quartic must not error: {err:?}");
    let mut lines = Vec::new();
    for line in out.lines() {
        let l = line.trim();
        if l.starts_with("Q ") || l.starts_with("L ") || l.starts_with("QR ") {
            lines.push(l.to_string());
        }
    }
    assert!(
        lines.iter().any(|l| l == "L 4"),
        "quartic must return 4 roots: {out}"
    );
    let qr: f64 = lines
        .iter()
        .find_map(|l| l.strip_prefix("QR "))
        .expect("QR line")
        .parse()
        .expect("qr parse");
    assert!(qr < 1e-9, "quartic residuals must stay tiny, got {qr:e}");
}

/// **分派指纹**：三条判别式分支 + 复系数落回路径，必须各自留下可区分的数值指纹。
///
/// 为什么需要这个 test：`cubic_roots_are_actual_roots` 只断言"是根"（`polyval` 残差），
/// **分派错了也验不出来**——例如本该走 `Δ=0` 闭式却被塞进"伴随矩阵 + Schur"，
/// 结果仍然是根（残差照样 ~1e-16），但三重根会被打散成 `-1±1e-5i`。
/// 所以这里按**分支特有的形态**断言：
/// - `Δ > 0`：一实根 + 共轭对，且 `|im|` 必须 ≈ 1（旧 Cardano 缺陷给 ±0.2113 / ±0.5774，此断言直接咬住它）；
/// - `Δ = 0`：三重根必须**逐位精确** `-1 + 0i`（只有闭式给得出；Schur 路径必分裂）；
/// - `Δ < 0`：三个实根，`imag` 必须**逐位为 0**，且分别是 1/2/3；
/// - 复系数：必须落回伴随矩阵路径 ⇒ 其结果**不能**等于"只取实部再求根"的结果。
#[test]
fn dispatch_branches_have_distinct_fingerprints() {
    let (out, err) = run(r#"% D1 = Δ>0：一实根 2 + 共轭对 1±1i
r = roots([1 -4 6 -4]);
fprintf('D1N %d\n', numel(r));
for k = 1:numel(r)
  fprintf('D1V %.17g %.17g\n', real(r(k)), imag(r(k)));
end
% D2 = Δ=0：三重根 -1（必须逐位精确）
t = roots([1 3 3 1]);
fprintf('D2N %d\n', numel(t));
for k = 1:numel(t)
  fprintf('D2V %.17g %.17g\n', real(t(k)), imag(t(k)));
end
% D3 = Δ<0：三个实根 1/2/3，imag 必须逐位 0
s = roots([1 -6 11 -6]);
fprintf('D3N %d\n', numel(s));
for k = 1:numel(s)
  fprintf('D3V %.17g %.17g\n', real(s(k)), imag(s(k)));
end
% D4 = 复系数：必须落回伴随矩阵路径（不能当成实系数处理）
pc = [1, -2+1i, 3-1i, -1];
rc = roots(pc);
pr = roots([1 -2 3 -1]);
fprintf('D4N %d\n', numel(rc));
fprintf('D4GAP %.17g\n', max(abs(rc - pr)));
"#);
    assert!(
        err.is_none(),
        "branch probes must not error: {err:?}\n{out}"
    );

    let mut d1: Vec<(f64, f64)> = Vec::new();
    let mut d2: Vec<(f64, f64)> = Vec::new();
    let mut d3: Vec<(f64, f64)> = Vec::new();
    let mut d4_count = 0usize;
    let mut d4_gap = f64::NAN;

    for line in out.lines() {
        let l = line.trim();
        for (tag, sink) in [("D1V ", &mut d1), ("D2V ", &mut d2), ("D3V ", &mut d3)] {
            if let Some(rest) = l.strip_prefix(tag) {
                let mut it = rest.split_whitespace();
                if let (Some(a), Some(b)) = (it.next(), it.next()) {
                    let re: f64 = a.parse().expect("re parse");
                    let im: f64 = b.parse().expect("im parse");
                    sink.push((re, im));
                }
            }
        }
        if let Some(rest) = l.strip_prefix("D4N ") {
            d4_count = rest.trim().parse().expect("d4 n parse");
        }
        if let Some(rest) = l.strip_prefix("D4GAP ") {
            d4_gap = rest.trim().parse().expect("d4 gap parse");
        }
    }

    // ---- Δ > 0 ----
    assert_eq!(d1.len(), 3, "Δ>0 must yield 3 roots, output was {out}");
    assert!(
        d1.iter()
            .any(|(re, im)| (*re - 2.0).abs() < 1e-12 && im.abs() < 1e-12),
        "Δ>0 must contain the real root 2, got {d1:?}"
    );
    let pair: Vec<f64> = d1
        .iter()
        .filter(|(_, im)| im.abs() > 0.5)
        .map(|(_, im)| im.abs())
        .collect();
    assert_eq!(pair.len(), 2, "Δ>0 must yield a conjugate pair, got {d1:?}");
    for abs_im in pair {
        assert!(
            (abs_im - 1.0).abs() < 1e-12,
            "conjugate pair must be 1±1i (old Cardano bug gave ±0.2113 / ±0.5774), got {abs_im}"
        );
    }

    // ---- Δ = 0（三重根，逐位精确）----
    assert_eq!(d2.len(), 3, "Δ=0 must yield 3 roots, output was {out}");
    for (re, im) in &d2 {
        assert!(
            *re == -1.0 && *im == 0.0,
            "Δ=0 triple root must be bit-exact -1 + 0i (closed form); a Schur path would split it, got ({re}, {im})"
        );
    }

    // ---- Δ < 0（三个实根）----
    assert_eq!(d3.len(), 3, "Δ<0 must yield 3 roots, output was {out}");
    let mut reals: Vec<f64> = Vec::new();
    for (re, im) in &d3 {
        assert!(
            *im == 0.0,
            "Δ<0 trig branch must stay purely real (imag bit-exact 0), got ({re}, {im})"
        );
        reals.push(*re);
    }
    reals.sort_by(|a, b| a.partial_cmp(b).expect("cmp"));
    for (got, want) in reals.iter().zip([1.0f64, 2.0, 3.0]) {
        assert!(
            (got - want).abs() < 1e-12,
            "Δ<0 roots must be 1,2,3, got {reals:?}"
        );
    }

    // ---- 复系数落回伴随矩阵 ----
    assert_eq!(
        d4_count, 3,
        "complex-coefficient cubic must yield 3 roots: {out}"
    );
    assert!(
        d4_gap > 1e-3,
        "complex-coefficient input must NOT be silently treated as real (gap vs real-part roots = {d4_gap:e})"
    );
}

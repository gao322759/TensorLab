//! L1 canary：`sprintf`/`fprintf` 的 `%g`/`%e` 浮点格式、复数取值语义，以及整数 conversion 的退化规则。
//!
//! 任务：`TL-FIX-PRINTF-G`（A 项 `%g` 尾点 + A′ 项 `%e` 指数 + B 项 复数 × conversion
//! + 整数退化规则 `%d/%i/%u/%o/%x/%X`）。
//! 真值来源：
//! - `docs/testing/matlab-printf-format-baseline.md`（MATLAB R2026a，app-ide 10:00 采，§1/§2/§3/§4）
//! - `.tmp\kfixprintg\ml_extra.log`（MATLAB R2026a，本任务补采 `%X`/`%b`/`%d` 向量/`single`，14:33）
//! - `docs/review/2026-12-07-K52-printf-format-g-evidence/ml_integer_degeneracy.md`（33 格整数真值）
//! - `.tmp\kfixprintg\ml_boundary.log`（flags/width 透传、`%-8.2d` 哨兵、整数类型负值/越界）
//!
//! ⚠ 断言是**逐字**比对：`%g` 的形态（尾点 / 去零 / 指数符号与位数）就是缺陷指纹，不是容差写错。
//! 变红时按层定位：① 取值层（复数实部）② 格式层（尾点、指数）③ 宽度填充层。
//! **禁止把断言放宽成数值比较**（`"5."` 与 `"5"` 数值相等，放宽即失去全部诊断力）。
//!
//! 运行（仓库根）：
//! ```text
//! cargo test -p tl-kernel --test printf_format_g
//! ```

use std::sync::Mutex;

use tl_kernel::Engine;
use tl_types::StreamEntryPayload;

static KERNEL_LOCK: Mutex<()> = Mutex::new(());

fn run(script: &str) -> (String, Option<String>) {
    let _guard = KERNEL_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let mut engine = Engine::new().expect("engine");
    let report = engine.run("<printf-format-canary>", script);
    let mut out = String::new();
    for entry in &report.events {
        if let StreamEntryPayload::Output { text } = entry {
            out.push_str(text);
        }
    }
    (out, report.error.map(|err| err.message))
}

/// 每条用例 = (id, MATLAB 原文, 生成该值的 `sprintf` 调用)。
/// 用 `disp(['<id>=' s])` 回显，避免再格式化一次把差异吃掉。
fn check_cases(cases: &[(&str, &str, &str)]) {
    let mut script = String::new();
    for (id, _, call) in cases {
        script.push_str(&format!("s = {call};\ndisp(['{id}=' s]);\n"));
    }
    let (out, err) = run(&script);
    assert!(err.is_none(), "sprintf must not error: {err:?}\n{out}");
    for (id, want, _) in cases {
        let prefix = format!("{id}=");
        let got = out
            .lines()
            .find_map(|l| l.trim().strip_prefix(&prefix))
            .unwrap_or_else(|| panic!("missing output line for {id}: {out}"));
        assert_eq!(got, *want, "case {id}: got {got:?}, MATLAB says {want:?}");
    }
}

/// A 项：`%g`/`%G`（含精度、阈值、`#`、特殊值）。真值 = 基线 §1 A 表。
#[test]
fn percent_g_matches_matlab() {
    let cases: &[(&str, &str, &str)] = &[
        ("g_5", "5", "sprintf('%g', 5)"),
        ("g_0", "0", "sprintf('%g', 0)"),
        ("g_neg3", "-3", "sprintf('%g', -3)"),
        ("g_1p5", "1.5", "sprintf('%g', 1.5)"),
        ("g_0p1", "0.1", "sprintf('%g', 0.1)"),
        ("g_third", "0.333333", "sprintf('%g', 1/3)"),
        ("g_1em5", "1e-05", "sprintf('%g', 1e-5)"),
        ("g_1em4", "0.0001", "sprintf('%g', 1e-4)"),
        ("g_1e6", "1e+06", "sprintf('%g', 1e6)"),
        ("g_1em300", "1e-300", "sprintf('%g', 1e-300)"),
        ("g_1500", "1500", "sprintf('%g', 1500)"),
        ("g_123456", "123456", "sprintf('%g', 123456)"),
        ("g_1234567", "1.23457e+06", "sprintf('%g', 1234567)"),
        ("g_inf", "Inf", "sprintf('%g', Inf)"),
        ("g_nan", "NaN", "sprintf('%g', NaN)"),
        ("g_neg0", "-0", "sprintf('%g', -0)"),
        ("g3_1234", "1.23e+03", "sprintf('%.3g', 1234)"),
        ("g0_5", "5", "sprintf('%.0g', 5)"),
        ("g10_pi", "3.141592654", "sprintf('%.10g', 3.141592653589793)"),
        ("g17_0", "0", "sprintf('%.17g', 0)"),
        ("G_1em5", "1E-05", "sprintf('%G', 1e-5)"),
        ("hashg_5", "5.00000", "sprintf('%#g', 5)"),
    ];
    check_cases(cases);
}

/// A′ 项：`%e`/`%E` 的指数必须「带符号 + 至少两位」。真值 = 基线 §3 R 表。
#[test]
fn percent_e_exponent_has_sign_and_two_digits() {
    let cases: &[(&str, &str, &str)] = &[
        ("e_5", "5.000000e+00", "sprintf('%e', 5)"),
        ("e_1em5", "1.000000e-05", "sprintf('%e', 1e-5)"),
        ("e_1e6", "1.000000e+06", "sprintf('%e', 1e6)"),
        ("e_1em300", "1.000000e-300", "sprintf('%e', 1e-300)"),
        ("E_5", "5.000000E+00", "sprintf('%E', 5)"),
        ("e0_5", "5e+00", "sprintf('%.0e', 5)"),
    ];
    check_cases(cases);
}

/// B 项：复数 × 7 种数值 conversion → **丢虚部、按实部格式化，从不报错**。
///
/// 真值：基线 §2（`%d/%i/%u/%x/%o/%f/%e/%g`）+ `.tmp\kfixprintg\ml_extra.log`（`%X`）。
/// 注意：`0+0i` 在 TL 里被折叠成实数（`Value::Num`），**根本没走到 `Complex` 分支**——
/// 它本来就能过，不算本修复的一格（见报告 §B 矩阵）。
#[test]
fn complex_numeric_conversions_use_the_real_part() {
    let cases: &[(&str, &str, &str)] = &[
        ("d_1p2i", "1", "sprintf('%d', 1+2i)"),
        ("d_neg3p4i", "-3", "sprintf('%d', -3+4i)"),
        ("d_1m2i", "1", "sprintf('%d', 1-2i)"),
        ("d_0p0i", "0", "sprintf('%d', 0+0i)"),
        ("i_1p2i", "1", "sprintf('%i', 1+2i)"),
        ("i_neg3p4i", "-3", "sprintf('%i', -3+4i)"),
        ("i_2i", "0", "sprintf('%i', 2i)"),
        ("f_1p2i", "1.000000", "sprintf('%f', 1+2i)"),
        ("f_neg3p4i", "-3.000000", "sprintf('%f', -3+4i)"),
        ("f_2i", "0.000000", "sprintf('%f', 2i)"),
        ("e_1p2i", "1.000000e+00", "sprintf('%e', 1+2i)"),
        ("e_2i", "0.000000e+00", "sprintf('%e', 2i)"),
        ("g_1p2i", "1", "sprintf('%g', 1+2i)"),
        ("g_2i", "0", "sprintf('%g', 2i)"),
        ("u_1p2i", "1", "sprintf('%u', 1+2i)"),
        ("x_1p2i", "1", "sprintf('%x', 1+2i)"),
        ("o_1p2i", "1", "sprintf('%o', 1+2i)"),
        ("X_1p2i", "1", "sprintf('%X', 1+2i)"),
        ("d_vec", "13", "sprintf('%d', [1+2i, 3+4i])"),
        ("d_single", "1", "sprintf('%d', single(1+2i))"),
    ];
    check_cases(cases);
}

/// R 表：非复数路径不得被上面两项改动波及（`%e/%f/%d/%i/%u/%x`）。
#[test]
fn non_complex_float_and_integer_paths_are_unchanged() {
    let cases: &[(&str, &str, &str)] = &[
        ("r_e_5", "5.000000e+00", "sprintf('%e', 5)"),
        ("r_e_1em5", "1.000000e-05", "sprintf('%e', 1e-5)"),
        ("r_f_5", "5.000000", "sprintf('%f', 5)"),
        ("r_f2_1p005", "1.00", "sprintf('%.2f', 1.005)"),
        ("r_d_5", "5", "sprintf('%d', 5)"),
        ("r_i_5", "5", "sprintf('%i', 5)"),
        ("r_d_neg5", "-5", "sprintf('%d', -5)"),
        ("r_u_5", "5", "sprintf('%u', 5)"),
        ("r_x_255", "ff", "sprintf('%x', 255)"),
    ];
    check_cases(cases);
}

/// 需要**看见首尾空格**的用例：用 `[...]` 哨兵把值包起来再打。
///
/// 为什么不能复用 `check_cases`：宽度填充产生的空格在 `disp` 行尾会被吃掉，
/// `%10.2d` 的 `␣␣2.50e+00` 与 `%0.2d` 的 `2.50e+00` 就会读成同一条，断言失去诊断力。
fn check_cases_exact(cases: &[(&str, &str, &str)]) {
    let mut script = String::new();
    for (id, _, call) in cases {
        script.push_str(&format!(
            "s = {call};\nfprintf('{id}=[%s]\\n', s);\n"
        ));
    }
    let (out, err) = run(&script);
    assert!(err.is_none(), "sprintf must not error: {err:?}\n{out}");
    for (id, want, _) in cases {
        let prefix = format!("{id}=[");
        let got = out
            .lines()
            .find_map(|l| l.trim_end().strip_prefix(&prefix))
            .unwrap_or_else(|| panic!("missing output line for {id}: {out}"));
        let got = got.strip_suffix(']').unwrap_or_else(|| {
            panic!("missing sentinel for {id}: {got:?}");
        });
        assert_eq!(got, *want, "case {id}: got {got:?}, MATLAB says {want:?}");
    }
}

// ---------------------------------------------------------------------------
// 整数 conversion 的**退化规则**（MATLAB R2026a 实测，本任务的 A/A′/B 之外的第三个子项）
//
// 规则只有一句话：**值必须落在该 conversion 的整数域内且可精确表示，否则退化成 `%e`。**
//   域：`%d/%i` = `[-2^63, 2^63)`；`%u/%o/%x/%X` = `[0, 2^64)`。
//   `%e` 的拖尾形态（`e+00` / 尾点 / 去零）由 A′ 与 A 两项保证，本规则只管**选哪条路**。
//
// 真值：`docs/review/2026-12-07-K52-printf-format-g-evidence/ml_integer_degeneracy.md`
//       （33 格）与 `.tmp\kfixprintg\ml_boundary.log`（flags/width/类型边界补采）。
//
// 断言按「规则三类」组织，**不是**按格子罗列：将来若发现新格子，按类追加一行即可，
// 不必重排 13 条魔法字符串。
// ---------------------------------------------------------------------------

/// 规则一：**非整数**或**越出该 conversion 的整数域** ⇒ 退化 `%e`（透传 flags/width/precision）。
///
/// 边界成对出现是本测试的关键：`int64(MAX)`（精确）与 `2^63`（退化）十进制量级相同、
/// 只差「`double` 能否精确表示且落在域内」——这一对把「是整数」和「可精确表示」彻底切开。
#[test]
fn rule_non_integers_and_out_of_range_values_degenerate_to_percent_e() {
    let cases: &[(&str, &str, &str)] = &[
        // 非整数（double）
        ("d_2p5", "2.500000e+00", "sprintf('%d', 2.5)"),
        ("d_0p5", "5.000000e-01", "sprintf('%d', 0.5)"),
        ("i_2p5", "2.500000e+00", "sprintf('%i', 2.5)"),
        // `%d` 上界：`2^53` 域内精确 / `1e19`、`2^63` 越界退化
        ("d_2p53", "9007199254740992", "sprintf('%d', 2^53)"),
        ("d_1e19", "1.000000e+19", "sprintf('%d', 1e19)"),
        ("d_1e20", "1.000000e+20", "sprintf('%d', 1e20)"),
        ("d_2p63", "9.223372e+18", "sprintf('%d', 2^63)"),
        // `uint64` 配 `%d`：值本身合法，但超出 `%d` 的域 ⇒ 退化（不是回绕、不是报错）
        (
            "d_uint64max",
            "1.844674e+19",
            "sprintf('%d', uint64(18446744073709551615))",
        ),
        // 无符号域：负值一律退化
        ("u_m1", "-1.000000e+00", "sprintf('%u', -1)"),
        ("u_int32m5", "-5.000000e+00", "sprintf('%u', int32(-5))"),
        ("x_m3", "-3.000000e+00", "sprintf('%x', -3)"),
        ("X_m3", "-3.000000e+00", "sprintf('%X', -3)"),
        ("o_m3", "-3.000000e+00", "sprintf('%o', -3)"),
        ("x_int32m5", "-5.000000e+00", "sprintf('%x', int32(-5))"),
        (
            "X_int32m5",
            "-5.000000e+00",
            "sprintf('%X', int32(-5))",
        ),
        // 无符号上界：`2^64` 越界退化
        ("u_2p64", "1.844674e+19", "sprintf('%u', 2^64)"),
        // 非有限值：`%e` 路径的字面量（不是整数路径的报错）
        ("d_inf", "Inf", "sprintf('%d', Inf)"),
        ("d_neginf", "-Inf", "sprintf('%d', -Inf)"),
        ("d_nan", "NaN", "sprintf('%d', NaN)"),
    ];
    check_cases(cases);
}

/// 规则二：**域内整数** ⇒ 精确整数（不回绕、不丢位、不转浮点）。
#[test]
fn rule_in_range_integers_stay_exact() {
    let cases: &[(&str, &str, &str)] = &[
        // `%d` 下界与上界（`-2^63` 含、`2^63` 不含）
        (
            "d_neg2p63",
            "-9223372036854775808",
            "sprintf('%d', -2^63)",
        ),
        (
            "d_int64max",
            "9223372036854775807",
            "sprintf('%d', int64(9223372036854775807))",
        ),
        // `%u` 独占的那一格：`2^63` 在 `[0, 2^64)` 内 ⇒ 精确；`int64(MAX)` 亦然
        ("u_2p63", "9223372036854775808", "sprintf('%u', 2^63)"),
        (
            "u_int64max",
            "9223372036854775807",
            "sprintf('%u', int64(9223372036854775807))",
        ),
        (
            "o_uint64max",
            "1777777777777777777777",
            "sprintf('%o', uint64(18446744073709551615))",
        ),
        ("x_2p63", "8000000000000000", "sprintf('%x', 2^63)"),
        // 整数类型的小值不因本次改动变形
        ("d_int8m3", "-3", "sprintf('%d', int8(-3))"),
        ("d_true", "1", "sprintf('%d', true)"),
        ("d_2", "2", "sprintf('%d', 2.0)"),
    ];
    check_cases(cases);
}

/// 规则三：退化分支**复用 `%e` 的 flags/width/precision 透传**，不另写一套填充逻辑。
///
/// 实现上是 `format_float(value, 'e', flags, width, precision, false)` 一行——
/// 本测试正是这条"复用"声明的可执行证据：符号、零填充、左对齐、精度截断全部由 `%e` 路径给出，
/// 且 `#`（`alternate`）对 `%e` 无副作用（不会补出第三个尾点）。
///
/// **真值出处**：`.tmp\kfixprintg\ml_boundary.log:36`（14:47 哨兵法）+
/// `docs/review/2026-12-07-K52-printf-format-g-evidence/ml_integer_degeneracy.md:82` +
/// `.tmp\kfixprintg\ml_leftalign.log`（18:46 `strlength`+hex）。
/// **勘误（2026-12-07 19:2x）**：`%-10.2d` / `%-8.2d` 两格的期望值原为 11 / 9 字符，
/// 是 2026-12-07 15:45:40 手抄**多打了 1 个尾空格**（MATLAB 两次实跑均为 10 / 8 字符）；
/// 用户 2026-12-07 裁决 A 批准改正，**实现侧 `format.rs` 未改动**。
#[test]
fn rule_degenerate_branch_passes_flags_width_and_precision_through() {
    let cases: &[(&str, &str, &str)] = &[
        ("w_2p5", "2.50e+00", "sprintf('%.2d', 2.5)"),
        ("w5_1d", "2.5e+00", "sprintf('%5.1d', 2.5)"),
        ("w10_2d", "  2.50e+00", "sprintf('%10.2d', 2.5)"),
        ("wl10_2d", "2.50e+00  ", "sprintf('%-10.2d', 2.5)"),
        ("wl8_2d", "2.50e+00", "sprintf('%-8.2d', 2.5)"),
        ("w0_10_2d", "002.50e+00", "sprintf('%010.2d', 2.5)"),
        ("plus_2d", "+2.50e+00", "sprintf('%+.2d', 2.5)"),
        ("hash_2d", "2.50e+00", "sprintf('%#.2d', 2.5)"),
        ("hash0_2d", "2.50e+00", "sprintf('%#0.2d', 2.5)"),
        // 宽度 + 符号 + 负数三者同时出现（既要 `-` 不被 `+` 叠加，也要左填充生效）
        ("plusw_m2p5", " -2.50e+00", "sprintf('%+10.2d', -2.5)"),
        ("w_m2p5", " -2.50e+00", "sprintf('%10.2d', -2.5)"),
        ("wl_m2p5", "-2.50e+00 ", "sprintf('%-10.2d', -2.5)"),
        ("wl8_m2p5", "-2.50e+00", "sprintf('%-8.2d', -2.5)"),
    ];
    check_cases_exact(cases);
}

/// 13 格回归：MATLAB 实测格子（含**向量逐元素拼接**、类型边界、进制域）。
///
/// 关键一格是 `%d [1 2.5 3]` → `12.500000e+003`：它**不是第三种输出形态**，而是
/// 「`1` + `2.500000e+00` + `3` 按序拼接、无分隔」——逐元素各判，判完拼起来。
#[test]
fn matlab_measured_cells_regression() {
    let cases: &[(&str, &str, &str)] = &[
        ("c_d_2", "2", "sprintf('%d', 2.0)"),
        ("c_d_half", "5.000000e-01", "sprintf('%d', 0.5)"),
        ("c_d_1e19", "1.000000e+19", "sprintf('%d', 1e19)"),
        ("c_d_2p53", "9007199254740992", "sprintf('%d', 2^53)"),
        (
            "c_d_neg2p63",
            "-9223372036854775808",
            "sprintf('%d', -2^63)",
        ),
        (
            "c_d_int64max",
            "9223372036854775807",
            "sprintf('%d', int64(9223372036854775807))",
        ),
        ("c_u_2p63", "9223372036854775808", "sprintf('%u', 2^63)"),
        ("c_u_2p64", "1.844674e+19", "sprintf('%u', 2^64)"),
        ("c_x_2p63", "8000000000000000", "sprintf('%x', 2^63)"),
        (
            "c_vec_d",
            "12.500000e+003",
            "sprintf('%d', [1 2.5 3])",
        ),
        ("c_vec_u", "1-2.500000e+00", "sprintf('%u', [1 -2.5])"),
        ("c_d_inf", "Inf", "sprintf('%d', Inf)"),
        ("c_d_nan", "NaN", "sprintf('%d', NaN)"),
    ];
    check_cases(cases);
}

/// `%b` 是 **TL 扩展**（MATLAB 无 binary conversion，`sprintf('%b',5)` 给空串）。
///
/// 因此这里**不做 MATLAB 对拍**，只钉「TL 自身稳定」：二进制输出 + 复数取实部 + 非整数截断。
/// 登记见 `docs/gaps.md` 的 `%b` 条目——它是扩展，不是 gap，也不参与对拍评分。
#[test]
fn percent_b_is_a_tl_extension() {
    let cases: &[(&str, &str, &str)] = &[
        ("b_5", "101", "sprintf('%b', 5)"),
        ("b_0", "0", "sprintf('%b', 0)"),
        ("b_255", "11111111", "sprintf('%b', 255)"),
        ("b_1p2i", "1", "sprintf('%b', 1+2i)"),
        ("b_2p5", "10", "sprintf('%b', 2.5)"),
    ];
    check_cases(cases);
}

/// 基线 §4：MATLAB 侧 `sprintf` ≡ `fprintf`；TL 侧共用 `format.rs`，故交叉互证一次。
#[test]
fn fprintf_shares_the_same_engine_as_sprintf() {
    let (out, err) = run("fprintf('%g|%.17g|%d|%e\\n', 5, 0, 1+2i, 1e-5);");
    assert!(err.is_none(), "fprintf must not error: {err:?}");
    assert_eq!(out.trim(), "5|0|1|1.000000e-05");
}

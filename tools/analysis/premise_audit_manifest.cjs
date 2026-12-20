#!/usr/bin/env node
/**
 * TL-PREMISE-AUDIT 采集清单。只描述「跑什么」，不含任何判定。
 * 被测物一律用 target\artifacts\ 的冻结副本（禁用 target\debug\ 现役 exe）。
 */
const path = require("node:path");

const ROOT = path.resolve(__dirname, "..", "..");
const PROBES = path.join(ROOT, "docs", "review", "2026-12-08-premise-audit", "probes");
const TL = path.join(ROOT, "target", "artifacts", "tensorlab-index-overrun-2a1078ce-20261208-195823.exe");
const ML = "D:\\Program Files\\MATLAB\\R2026a\\bin\\win64\\MATLAB.exe";

const tl = (id, script, premise, timeoutSec = 20) => ({
  id,
  premise,
  bin: TL,
  cwd: PROBES,
  timeoutSec,
  argv: ["run", script, "--timeout-ms", String(timeoutSec * 1000)],
});

module.exports = {
  tag: "premise-audit",
  outdir: path.join(ROOT, "docs", "review", "2026-12-08-premise-audit", "raw"),
  cwd: PROBES,
  cells: [
    // ---- item 1: TL-L3-IMAG-JUXTAPOSITION
    tl("PA_I1", "pa_i1_imag.m", "i1 [1 -2i] 应为 1x2"),
    tl("PA_I5", "pa_i5_imag3.m", "i5 [1 -2i 3] 应为 1x3"),
    tl("PA_I8", "pa_i8_cell_imag.m", "i8 {1 -2i} 应为 cell 1x2"),
    tl("PA_I2", "pa_i2_rev_space.m", "i2 [1 - 2i] 反向守护 应为 1x1"),
    tl("PA_I4", "pa_i4_rev_num.m", "i4 [1 - 2] 反向守护 应为 1x1"),

    // ---- item 2: TL-L3-CELL-BRACKET-POSTFIX
    tl("PA_C01", "pa_c01_m2.m", "错例 m2 {{1 2} [3 4] {5}} 应为 1x3"),
    tl("PA_C02", "pa_c02.m", "错例 {{1 2} [3 4]} 应为 1x2"),
    tl("PA_C03", "pa_c03.m", "错例 {{1 2} [3]} 应为 1x2"),
    tl("PA_C04", "pa_c04.m", "错例 {1 [3 4]} 应为 1x2"),
    tl("PA_C05", "pa_c05.m", "错例 {'a' [3 4]} 应为 1x2"),
    tl("PA_C06", "pa_c06.m", "错例 {[1 2] [3 4]} 应为 1x2"),
    tl("PA_C07", "pa_c07.m", "错例 {1 [3]} 应为 1x2"),
    tl("PA_G1", "pa_g1.m", "反证 {{1 2}} 必须仍 1x1"),
    tl("PA_G2", "pa_g2.m", "反证 {[3 4]} 必须仍 1x1"),
    tl("PA_G3", "pa_g3.m", "反证 {{1 2} 5} 必须仍 1x2"),
    tl("PA_G4", "pa_g4.m", "反证 {[3 4] {1 2}} 必须仍 1x2（同 p7）"),
    tl("PA_M1", "pa_m1.m", "本批已修 m1 {[1 2] 1 {2 3}} 必须仍 1x3"),

    // ---- item 3: TL-MIR-ECHO-IMPL
    tl("PA_E1", "pa_e1_two_lines.m", "子前提① 1+1 后接 y=1+2 是否吞掉 y = 3"),
    tl("PA_E2", "pa_e2_mid_expr.m", "子前提② 非末条表达式 1+1 是否不回显"),
    tl("PA_E3", "pa_e3_single.m", "对照 单条 1+1 回显 ans = 2"),

    // ---- item 4: TL-L5-EMPTYARG-SINGLEOUT
    tl("PA_M6", "pa_m6_anon_vector_empty.m", "匿名 fun + [0;0] + 三空实参 双输出", 120),
    tl("PA_M4", "pa_m4_singleout_empty.m", "匿名 fun + 标量 0 + 三空实参 单输出", 120),

    // ---- item 5: TL-L5-NAME-SENSITIVE-RESULT（同 body 仅函数名不同，各跑 3 次看确定性）
    tl("PA_NA1", "pa_n_a.m", "fnA 第 1 次", 120),
    tl("PA_NA2", "pa_n_a.m", "fnA 第 2 次", 120),
    tl("PA_NA3", "pa_n_a.m", "fnA 第 3 次", 120),
    tl("PA_NB1", "pa_n_b.m", "fnB 第 1 次", 120),
    tl("PA_NB2", "pa_n_b.m", "fnB 第 2 次", 120),
    tl("PA_NB3", "pa_n_b.m", "fnB 第 3 次", 120),

    // ---- item 6: TL-DISPLAY-ANS-BLOCK
    tl("PA_ANS_TL", "pa_e3_single.m", "TL 侧 ans 回显形态"),

    // ---- MATLAB R2026a 真值（item1/2 的真值 + item6 的 ans 形态）
    {
      id: "PA_ML_TRUTH",
      premise: "MATLAB R2026a 对 item1/item2 全部格子的尺寸真值",
      bin: ML,
      cwd: PROBES,
      timeoutSec: 300,
      argv: ["-batch", "run('pa_ml_truth.m')"],
    },
    {
      id: "PA_ANS_ML",
      premise: "MATLAB R2026a 的 ans 回显形态（同一探针 pa_e3_single.m）",
      bin: ML,
      cwd: PROBES,
      timeoutSec: 300,
      argv: ["-batch", "run('pa_e3_single.m')"],
    },
  ],
};

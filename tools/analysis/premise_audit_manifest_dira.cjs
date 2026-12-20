#!/usr/bin/env node
/**
 * TL-PREMISE-AUDIT item5 目录轴特征化（**探路格，非判定依据**）：
 * 只回答「子目录里到底是基础执行坏了、还是 simulannealbnd 特有」。
 */
const path = require("node:path");

const ROOT = path.resolve(__dirname, "..", "..");
const DIRA = path.join(ROOT, "docs", "review", "2026-12-08-premise-audit", "probes", "dirA");
const TL = path.join(ROOT, "target", "artifacts", "tensorlab-index-overrun-2a1078ce-20261208-195823.exe");

const cell = (id, script, premise) => ({
  id,
  premise,
  bin: TL,
  cwd: DIRA,
  timeoutSec: 120,
  argv: ["run", script, "--timeout-ms", "120000"],
});

module.exports = {
  tag: "premise-audit-dira",
  outdir: path.join(ROOT, "docs", "review", "2026-12-08-premise-audit", "raw"),
  cwd: DIRA,
  cells: [
    cell("PA_DIRA_BASIC", "pa_try5_basic.m", "子目录里基础 disp/算术是否正常"),
    cell("PA_DIRA_ANON", "pa_try6_anoncall.m", "子目录里匿名句柄直调是否正常"),
    cell("PA_DIRA_SA", "pa_try7_sa_only.m", "子目录里 simulannealbnd 是否可跑"),
  ],
};

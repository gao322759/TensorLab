#!/usr/bin/env node
/**
 * TL-PREMISE-AUDIT 探路格（**只用于找一条能跑通 simulannealbnd 的调用形态，不作判定依据**）。
 * 这些格子的输出会进 raw\ 并带 PA_TRY* 前缀，报告里明确标注「探路·非判定」。
 */
const path = require("node:path");

const ROOT = path.resolve(__dirname, "..", "..");
const PROBES = path.join(ROOT, "docs", "review", "2026-12-08-premise-audit", "probes");
const TL = path.join(ROOT, "target", "artifacts", "tensorlab-index-overrun-2a1078ce-20261208-195823.exe");

const cell = (id, script, premise, timeoutSec = 120) => ({
  id,
  premise,
  bin: TL,
  cwd: PROBES,
  timeoutSec,
  argv: ["run", script, "--timeout-ms", String(timeoutSec * 1000)],
});

module.exports = {
  tag: "premise-audit-try",
  outdir: path.join(ROOT, "docs", "review", "2026-12-08-premise-audit", "raw"),
  cwd: PROBES,
  cells: [
    cell("PA_TRY1", "pa_try1_bounds.m", "simulannealbnd + 非空 lb/ub"),
    cell("PA_TRY2", "pa_try2_handle_direct.m", "直接调用句柄 fnA([0 0]) 看实参是否到位"),
    cell("PA_TRY3", "pa_try3_anon_direct.m", "匿名句柄 f=@fnA; f([0 0]) 看实参是否到位"),
    cell("PA_TRY4", "pa_try4_ga.m", "ga(@fnA,2) 随机算法另一出口"),
  ],
};

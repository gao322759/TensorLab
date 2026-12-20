#!/usr/bin/env node
/**
 * TL-PREMISE-AUDIT item5 第二批探路/判定格：
 * 同一 body、仅**文件名**不同的两个脚本（sha256 完全相同），各跑 3 次，
 * 用于分离「文件名是否影响随机算法结果」与「随机算法本身不可确定」。
 */
const path = require("node:path");

const ROOT = path.resolve(__dirname, "..", "..");
const PROBES = path.join(ROOT, "docs", "review", "2026-12-08-premise-audit", "probes");
const TL = path.join(ROOT, "target", "artifacts", "tensorlab-index-overrun-2a1078ce-20261208-195823.exe");

const cell = (id, script, premise) => ({
  id,
  premise,
  bin: TL,
  cwd: PROBES,
  timeoutSec: 120,
  argv: ["run", script, "--timeout-ms", "120000"],
});

module.exports = {
  tag: "premise-audit-n2",
  outdir: path.join(ROOT, "docs", "review", "2026-12-08-premise-audit", "raw"),
  cwd: PROBES,
  cells: [
    cell("PA_N2A1", "pa_n2_a.m", "同 body 文件名 a 第 1 次"),
    cell("PA_N2A2", "pa_n2_a.m", "同 body 文件名 a 第 2 次"),
    cell("PA_N2A3", "pa_n2_a.m", "同 body 文件名 a 第 3 次"),
    cell("PA_N2B1", "pa_n2_b.m", "同 body 文件名 b 第 1 次"),
    cell("PA_N2B2", "pa_n2_b.m", "同 body 文件名 b 第 2 次"),
    cell("PA_N2B3", "pa_n2_b.m", "同 body 文件名 b 第 3 次"),
  ],
};

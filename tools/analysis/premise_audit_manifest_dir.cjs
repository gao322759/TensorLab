#!/usr/bin/env node
/**
 * TL-PREMISE-AUDIT item5 目录轴：**同一份脚本字节**（sha256 相同）放在两个不同目录里各跑 2 次，
 * 用来看「仅目录不同 ⇒ 随机算法数值结果是否不同」。
 */
const path = require("node:path");

const ROOT = path.resolve(__dirname, "..", "..");
const BASE = path.join(ROOT, "docs", "review", "2026-12-08-premise-audit", "probes");
const TL = path.join(ROOT, "target", "artifacts", "tensorlab-index-overrun-2a1078ce-20261208-195823.exe");

const cell = (id, cwd, premise) => ({
  id,
  premise,
  bin: TL,
  cwd,
  timeoutSec: 120,
  argv: ["run", "pa_n2_a.m", "--timeout-ms", "120000"],
});

module.exports = {
  tag: "premise-audit-dir",
  outdir: path.join(ROOT, "docs", "review", "2026-12-08-premise-audit", "raw"),
  cwd: BASE,
  cells: [
    cell("PA_DIRA1", path.join(BASE, "dirA"), "目录 A 第 1 次（脚本字节与 dirB 相同）"),
    cell("PA_DIRA2", path.join(BASE, "dirA"), "目录 A 第 2 次"),
    cell("PA_DIRB1", path.join(BASE, "dirB"), "目录 B 第 1 次（脚本字节与 dirA 相同）"),
    cell("PA_DIRB2", path.join(BASE, "dirB"), "目录 B 第 2 次"),
  ],
};

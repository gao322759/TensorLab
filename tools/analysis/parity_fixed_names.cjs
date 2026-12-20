#!/usr/bin/env node
/**
 * 定点核对：把 12-07/12-08 那批「已修复」函数名在 §四 的原始状态、本次重探结果并排打印。
 * 目的：确认「修复」是行为修复（函数本来就存在）还是新增实现（会体现在 1028 名单里）。
 */
const fs = require("node:fs");
const path = require("node:path");
const ROOT = "F:/软件开发/TensorLab";
const OUT = path.join(ROOT, "docs/review/2026-12-08-parity-refresh");

const data = JSON.parse(fs.readFileSync(path.join(OUT, "parity_rows.json"), "utf8"));
const probe = JSON.parse(fs.readFileSync(path.join(OUT, "probe-results-full.json"), "utf8"));
const spot = JSON.parse(fs.readFileSync(path.join(OUT, "probe-results-spot.json"), "utf8"));
const recs = new Map();
for (const r of [...probe.records, ...spot.records]) recs.set(r.name, r);

const names = [
  "printf", "fprintf", "sprintf", "roots", "optimget", "optimset", "d2c", "kaiserord",
  "convn", "kalman", "ss2zp", "tf2zp", "imnoise", "particleswarm", "ga", "patternsearch",
  "simulannealbnd", "stft", "istft", "pspectrum", "allmargin", "maxNumCompThreads", "btri",
  "Inf", "license", "addPath", "addpath",
];

const out = names.map((n) => {
  const rows = data.rows.filter((r) => r.name === n).map((r) => ({ ln: r.ln, cat: r.category, status: r.status }));
  const p = recs.get(n);
  return {
    name: n,
    doc_rows: rows,
    probed: p ? { batch: p.batch, verdict: p.verdict, msg: p.msg } : null,
    probed_side: p ? (p.idx >= 900000 ? "spot(已覆盖列抽检)" : "unimpl(未实现列重探)") : "未纳入本轮探针",
  };
});
console.log(JSON.stringify(out, null, 2));

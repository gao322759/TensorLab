#!/usr/bin/env node
/**
 * mutation_sweep_summary.cjs —— 从 ruler-mutation-A-sweep-*.tsv 派生两件事（只读）：
 *   1) 每个 (case,target) 的「可判最小注入量级 δ*」= 第一档判 FAIL 的 δ
 *   2) 单调性检查：PASS→FAIL 不得出现反转（出现了就说明判定不稳，尺子不合格）
 * 用法：node tools/analysis/mutation_sweep_summary.cjs [tsvPath]
 */
const fs = require("node:fs");
const path = require("node:path");

const TSV =
  process.argv[2] ||
  "docs/review/2026-12-08-rerun-10fail-triage/raw/ruler-mutation-A-sweep-214records.tsv";
const lines = fs.readFileSync(TSV, "utf8").split(/\r?\n/).filter((x) => x.length);
const head = lines[0].split("\t");
const recs = lines.slice(1).map((l) => {
  const c = l.split("\t");
  const o = {};
  head.forEach((h, i) => (o[h] = c[i]));
  return o;
});

const groups = {};
for (const r of recs) {
  if (r.family !== "zp2ss") continue;
  const m = String(r.scenario).match(/^inject (\w+)/);
  if (!m) continue;
  const d = String(r.scenario).match(/(1e-[0-9]+|0\.0+[0-9]+)/g);
  const delta = d ? Number(d[d.length - 1]) : null;
  const k = r.case + ":" + m[1];
  (groups[k] = groups[k] || []).push({ delta, verdict: r.verdict, metric: r.metric });
}

let reversals = 0;
const deltas = [];
console.log("case:target\tmin_detect_delta\tseq(P=PASS,F=FAIL by delta)\tmonotone\tmetric_at_floor");
for (const k of Object.keys(groups).sort()) {
  const arr = groups[k].sort((a, b) => a.delta - b.delta);
  let seenFail = false;
  let mono = true;
  for (const x of arr) {
    if (x.verdict === "FAIL") seenFail = true;
    else if (seenFail) mono = false;
  }
  if (!mono) reversals++;
  const first = arr.find((x) => x.verdict === "FAIL");
  const seq = arr.map((x) => (x.verdict === "FAIL" ? "F" : "P")).join("");
  console.log([k, first ? first.delta : "none", seq, mono ? "yes" : "NO", first ? first.metric : "-"].join("\t"));
  if (first) deltas.push(first.delta);
}
console.log("");
console.log("groups=" + Object.keys(groups).length + " reversals=" + reversals);
console.log("worst(largest) min-detectable delta = " + (deltas.length ? Math.max(...deltas) : "n/a"));
process.exit(reversals === 0 ? 0 : 1);

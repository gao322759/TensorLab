#!/usr/bin/env node
/**
 * 一致性核对：文档 §三「按子目录覆盖表」的数字，是否与 §四 明细逐行聚合一致。
 * 只读、只比对，不修文档。
 */
const fs = require("node:fs");
const path = require("node:path");
const ROOT = "F:/软件开发/TensorLab";
const OUT = path.join(ROOT, "docs/review/2026-12-08-parity-refresh");
const docPath = path.join(ROOT, "docs/parity-base-matlab.md");

const lines = fs.readFileSync(docPath, "utf8").split("\n");
let s3 = -1;
let s4 = -1;
for (let i = 0; i < lines.length; i++) {
  if (s3 < 0 && /^## 三、/.test(lines[i])) s3 = i + 1;
  else if (s3 > 0 && /^## 四、/.test(lines[i])) {
    s4 = i + 1;
    break;
  }
}
const table = [];
for (let ln = s3 + 1; ln < s4; ln++) {
  const raw = lines[ln - 1];
  if (!raw.startsWith("|")) continue;
  if (/^\|\s*-+/.test(raw)) continue;
  const c = raw.split("|").slice(1, -1).map((s) => s.trim());
  if (c.length < 7 || c[0] === "子目录") continue;
  const name = c[0].replace(/^`|`$/g, "");
  table.push({
    ln,
    name,
    total: Number(c[1]),
    covered: Number(c[2]),
    unimpl: Number(c[3]),
    coverage: c[4],
    kernel: Number(c[5]),
    toolboxm: Number(c[6]),
  });
}

const data = JSON.parse(fs.readFileSync(path.join(OUT, "parity_rows.json"), "utf8"));
const agg = data.by_category;

const mismatches = [];
for (const t of table) {
  const a = agg[t.name];
  if (!a) {
    mismatches.push({ cat: t.name, why: "§四 中不存在该子目录" });
    continue;
  }
  const diffs = [];
  if (a.total !== t.total) diffs.push(`total ${t.total} vs ${a.total}`);
  if (a.covered !== t.covered) diffs.push(`covered ${t.covered} vs ${a.covered}`);
  if (a.unimpl !== t.unimpl) diffs.push(`unimpl ${t.unimpl} vs ${a.unimpl}`);
  if (a.kernel !== t.kernel) diffs.push(`kernel ${t.kernel} vs ${a.kernel}`);
  if (a.toolboxm !== t.toolboxm) diffs.push(`toolboxm ${t.toolboxm} vs ${a.toolboxm}`);
  if (diffs.length) mismatches.push({ cat: t.name, ln: t.ln, diffs });
}
const extraCats = Object.keys(agg).filter((k) => !table.some((t) => t.name === k));

const sum = table.reduce(
  (acc, t) => ({
    total: acc.total + t.total,
    covered: acc.covered + t.covered,
    unimpl: acc.unimpl + t.unimpl,
    kernel: acc.kernel + t.kernel,
    toolboxm: acc.toolboxm + t.toolboxm,
  }),
  { total: 0, covered: 0, unimpl: 0, kernel: 0, toolboxm: 0 }
);

console.log(
  JSON.stringify(
    {
      section3_rows: table.length,
      section3_sums: sum,
      section4_sums: data.summary.by_status,
      section4_rows: data.summary.section4.data_rows,
      mismatches,
      cats_in_section4_not_in_section3: extraCats,
    },
    null,
    2
  )
);

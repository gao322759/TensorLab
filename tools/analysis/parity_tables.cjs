#!/usr/bin/env node
/**
 * 生成 §三 刷新子节 / 报告用的 Markdown 片段（数字全部由脚本算，禁止手敲）。
 */
const fs = require("node:fs");
const path = require("node:path");
const ROOT = "F:/软件开发/TensorLab";
const OUT = path.join(ROOT, "docs/review/2026-12-08-parity-refresh");

const data = JSON.parse(fs.readFileSync(path.join(OUT, "parity_rows.json"), "utf8"));
const a = JSON.parse(fs.readFileSync(path.join(OUT, "analysis-unimpl.json"), "utf8"));
const spot = JSON.parse(fs.readFileSync(path.join(OUT, "analysis-spot.json"), "utf8"));
const sec = JSON.parse(fs.readFileSync(path.join(OUT, "section23-check.json"), "utf8"));

const cats = Object.entries(a.recomputed.by_category)
  .map(([name, c]) => ({ name, ...c, pct: Number(((c.covered / c.total) * 100).toFixed(1)) }))
  .sort((x, y) => y.unimpl - x.unimpl || (x.name < y.name ? -1 : 1));

const rows = cats.map(
  (c) => `| \`${c.name}\` | ${c.total} | ${c.covered} | ${c.unimpl} | ${c.pct.toFixed(1)}% | ${c.kernel} | ${c.toolboxm} |`
);

const sums = cats.reduce(
  (acc, c) => ({
    total: acc.total + c.total,
    covered: acc.covered + c.covered,
    unimpl: acc.unimpl + c.unimpl,
    kernel: acc.kernel + c.kernel,
    toolboxm: acc.toolboxm + c.toolboxm,
  }),
  { total: 0, covered: 0, unimpl: 0, kernel: 0, toolboxm: 0 }
);

const out = {
  sums,
  coverage_pct: Number(((sums.covered / sums.total) * 100).toFixed(1)),
  section3_vs_section4_zero_mismatch: sec.mismatches.length === 0 && sec.cats_in_section4_not_in_section3.length === 0,
  top5_unimpl_sum: cats.slice(0, 5).reduce((a, c) => a + c.unimpl, 0),
  top5_unimpl_names: cats.slice(0, 5).map((c) => `${c.name}=${c.unimpl}`),
  top5_share_pct: Number(((cats.slice(0, 5).reduce((a, c) => a + c.unimpl, 0) / sums.unimpl) * 100).toFixed(1)),
  top_unimpl_ge10: cats.filter((c) => c.unimpl >= 10).map((c) => ({ name: c.name, total: c.total, covered: c.covered, unimpl: c.unimpl, pct: c.pct })),
  markdown_top_ge10: rows.filter((_, i) => cats[i].unimpl >= 10).join("\n"),
  counts: a.counts,
  spot: spot.counts,
};

fs.writeFileSync(path.join(OUT, "tables.json"), JSON.stringify(out, null, 2), "utf8");
console.log(JSON.stringify(out, null, 2));

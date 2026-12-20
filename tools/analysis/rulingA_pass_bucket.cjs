#!/usr/bin/env node
/**
 * 只读核查：12 个显式 matlab:false 函数那轮（88 条）里，PASS / WARN / SKIP 各自的
 * kind / tl.ok / c.matlab / ml 取值分布，并给 PASS 与 WARN 的 detail 原文样本。
 *
 * 目的：确认「PASS 18」是否全部来自 abnormal 分支默认值（tests/toolbox_compare.mjs:713-723），
 * 而不是任何数值对拍；避免把「按预期报错」误读成「对拍通过」。
 *
 * 用法：node tools/analysis/rulingA_pass_bucket.cjs [results.json]
 */
const fs = require("node:fs");
const path = require("node:path");

const rel = process.argv[2] || "docs/review/2026-12-07-ruling-A-matlabfalse-skip/results-12fn-20261207-184642.json";
const abs = path.resolve(rel);
const raw = JSON.parse(fs.readFileSync(abs, "utf8"));

// 兼容两种结构：{cases:[...]} 或直接数组
const rows = Array.isArray(raw) ? raw : raw.cases || raw.results || [];
if (!Array.isArray(rows) || rows.length === 0) {
  console.log(`numel(rows)=0 —— 先判空，不打印统计（避免 0 条也造出"有输出"的假象）: ${abs}`);
  process.exit(2);
}

const bucketOf = (r) => r.verdict || r.status || "(none)";
const counts = new Map();
for (const r of rows) {
  const b = bucketOf(r);
  if (!counts.has(b)) counts.set(b, []);
  counts.get(b).push(r);
}

console.log(`file        : ${abs}`);
console.log(`numel(rows) : ${rows.length}`);
console.log("");

for (const [b, list] of [...counts.entries()].sort((a, c) => c[1].length - a[1].length)) {
  const kind = new Map();
  const tlok = new Map();
  const cmat = new Map();
  const mlv = new Map();
  const bump = (m, k) => m.set(k, (m.get(k) || 0) + 1);
  for (const r of list) {
    bump(kind, String(r.kind ?? r.case?.kind ?? "(none)"));
    bump(tlok, String(r.tl?.ok ?? r.tensorlabOk ?? "(none)"));
    const cm = r.c?.matlab ?? r.matlab;
    bump(cmat, String(cm));
    const ml = r.ml;
    bump(mlv, ml === undefined || ml === null ? "(undefined)" : `present(ok=${ml.ok})`);
  }
  const fmt = (m) => [...m.entries()].map(([k, v]) => `${k}=${v}`).join(" , ");
  console.log(`== ${b}  n=${list.length}`);
  console.log(`   kind    : ${fmt(kind)}`);
  console.log(`   tl.ok   : ${fmt(tlok)}`);
  console.log(`   c.matlab: ${fmt(cmat)}`);
  console.log(`   ml      : ${fmt(mlv)}`);
  console.log("");
}

// PASS 与 WARN 的 detail 原文样本
for (const b of ["PASS", "WARN"]) {
  const list = counts.get(b) || [];
  if (!list.length) continue;
  console.log(`---- ${b} 逐条（id / tl.ok / detail 原文） n=${list.length}`);
  for (const r of list) {
    const id = r.id || r.caseId || r.case?.id || "(no id)";
    const tlok = r.tl?.ok ?? r.tensorlabOk;
    const detail = r.detail ?? r.case?.detail ?? "(no detail)";
    console.log(`  ${id}  tl.ok=${tlok}  detail=${detail}`);
  }
  console.log("");
}

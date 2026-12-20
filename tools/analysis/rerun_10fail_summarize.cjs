#!/usr/bin/env node
/**
 * TL-RERUN-10FAIL-TRIAGE / A 部分：独立复算分桶 + 拉出 FAIL / 指定 WARN 的原始记录。
 * 只读 target\toolbox-tests\results.json；不改 runner、不改用例、不改 tol。
 * 用法: node tools\analysis\rerun_10fail_summarize.cjs [results.json 路径]
 */
const fs = require("node:fs");
const crypto = require("node:crypto");

const p = process.argv[2] || "target/toolbox-tests/results.json";
const buf = fs.readFileSync(p);
const arr = JSON.parse(buf.toString("utf8"));

const sha = crypto.createHash("sha256").update(buf).digest("hex").toUpperCase();
console.log("=== 输入身份 ===");
console.log(`path        = ${p}`);
console.log(`bytes       = ${buf.length}`);
console.log(`sha256      = ${sha}`);
console.log(`records     = ${arr.length}`);

// 1) 六桶（按 verdict 字面值分组，不预设桶名）
const byVerdict = new Map();
for (const r of arr) {
  const v = String(r.verdict);
  byVerdict.set(v, (byVerdict.get(v) || 0) + 1);
}
console.log("\n=== 1) verdict 字面分组（原样，不归并） ===");
let sum = 0;
for (const [k, v] of [...byVerdict.entries()].sort((a, b) => b[1] - a[1])) {
  console.log(`${k.padEnd(14)} ${String(v).padStart(6)}`);
  sum += v;
}
console.log(`${"(合计)".padEnd(14)} ${String(sum).padStart(6)}   ${sum === arr.length ? "== records ✓" : "!= records ✗"}`);

// 2) 六桶归并视图（Leader 口径：PASS / WARN / SKIP / KNOWN / KNOWN-CASE / FAIL）
const alias = (v) => {
  const s = String(v).toUpperCase();
  if (s === "KNOWN-CASE" || s === "KNOWNCASE") return "KNOWN-CASE";
  return s;
};
const b = { PASS: 0, WARN: 0, SKIP: 0, KNOWN: 0, "KNOWN-CASE": 0, FAIL: 0 };
const other = [];
for (const r of arr) {
  const k = alias(r.verdict);
  if (Object.prototype.hasOwnProperty.call(b, k)) b[k]++;
  else other.push({ k, id: r.id });
}
console.log("\n=== 2) 六桶归并 ===");
let s2 = 0;
for (const k of Object.keys(b)) {
  console.log(`${k.padEnd(11)} ${String(b[k]).padStart(6)}`);
  s2 += b[k];
}
console.log(`${"(合计)".padEnd(11)} ${String(s2).padStart(6)}   ${s2 === arr.length ? "== records ✓" : "!= records ✗"}   other=${other.length}`);
if (other.length) console.log("未归入六桶的 verdict 字面值:", JSON.stringify(other.slice(0, 20)));

// 3) 函数分母
const fnSet = new Set(arr.map((r) => `${r.category}/${r.name}`));
const nameOnly = new Set(arr.map((r) => r.name));
console.log(`\n=== 3) 分母 ===`);
console.log(`distinct category/name = ${fnSet.size}`);
console.log(`distinct name (不分类)  = ${nameOnly.size}`);

// 4) 逐函数 FAIL 计数
const failBy = new Map();
for (const r of arr) if (alias(r.verdict) === "FAIL") {
  const k = `${r.category}/${r.name}`;
  failBy.set(k, (failBy.get(k) || 0) + 1);
}
console.log(`\n=== 4) FAIL 分布 ===`);
for (const [k, v] of [...failBy.entries()].sort((a, b2) => b2[1] - a[1])) console.log(`${k.padEnd(28)} ${v}`);

// 5) FAIL 全量明细（不截断 compare/detail）
const fails = arr.filter((r) => alias(r.verdict) === "FAIL");
console.log(`\n=== 5) FAIL 明细（${fails.length} 条） ===`);
for (const r of fails) {
  console.log("\n----------------------------------------");
  console.log(`id        = ${r.id}`);
  console.log(`func      = ${r.category}/${r.name}   kind=${r.kind}  tol=${r.tol}  matlab=${r.matlab}`);
  console.log(`code      = ${r.code}`);
  console.log(`setup     = ${r.setup}`);
  console.log(`compare   = ${JSON.stringify(r.compare)}`);
  console.log(`verdict   = ${r.verdict}`);
  console.log(`detail    = ${r.detail}`);
  console.log(`tl.ok     = ${r.tl && r.tl.ok}   ml.ok = ${r.ml && r.ml.ok}`);
  if (r.tl && r.tl.error) console.log(`tl.error  = ${r.tl.error}`);
  if (r.ml && r.ml.error) console.log(`ml.error  = ${r.ml.error}`);
  for (const vn of r.compare || []) {
    const t = r.tl && r.tl.vars && r.tl.vars[vn];
    const m = r.ml && r.ml.vars && r.ml.vars[vn];
    console.log(`  var ${vn}: tl=${t ? JSON.stringify(t.dims) + " n=" + (t.values || []).length : "MISSING"}  ml=${m ? JSON.stringify(m.dims) + " n=" + (m.values || []).length : "MISSING"}`);
  }
}

// 6) 指定 WARN：addpref 三条（Leader 指定）
const addpref = arr.filter((r) => /addpref/i.test(String(r.id)) || /addpref/i.test(String(r.name)));
console.log(`\n=== 6) addpref 相关记录（${addpref.length} 条） ===`);
for (const r of addpref) {
  console.log("\n----------------------------------------");
  console.log(`id=${r.id} func=${r.category}/${r.name} kind=${r.kind} verdict=${r.verdict} tol=${r.tol}`);
  console.log(`code=${r.code}`);
  console.log(`compare=${JSON.stringify(r.compare)}`);
  console.log(`detail=${r.detail}`);
  console.log(`tl.ok=${r.tl && r.tl.ok} ml.ok=${r.ml && r.ml.ok}`);
  if (r.tl && r.tl.error) console.log(`tl.error=${r.tl.error}`);
  if (r.ml && r.ml.error) console.log(`ml.error=${r.ml.error}`);
}

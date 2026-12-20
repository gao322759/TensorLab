#!/usr/bin/env node
/**
 * known_escape_check.cjs —— 检验「known / known-case 机制会不会是逃生通道」（只读三份输入）
 *   输入：tests\toolbox_compare.mjs（判定与闸的实现）、target\toolbox-tests\results.json（实测分桶）、docs\gaps.md（登记表）
 * 输出：白名单容量、KNOWN/KNOWN-CASE 的实际构成、FAIL 名单与白名单的交集
 * 用法：node tools/analysis/known_escape_check.cjs
 */
const fs = require("node:fs");

const R = JSON.parse(fs.readFileSync("target/toolbox-tests/results.json", "utf8"));
const recs = Array.isArray(R) ? R : R.records || R.results || [];
const src = fs.readFileSync("tests/toolbox_compare.mjs", "utf8").split(/\r?\n/);
const gaps = fs.readFileSync("docs/gaps.md", "utf8");

console.log("== 1) 白名单硬编码（tests/toolbox_compare.mjs:250-254）==");
for (let i = 249; i <= 253; i++) console.log("  " + (i + 1) + ": " + src[i].trim());

// 从源码里解析白名单，避免手抄
const wl = {};
const wlText = src.slice(249, 255).join("\n");
for (const m of wlText.matchAll(/\["(K\d+)",\s*new Set\(\[([^\]]*)\]\)\]/g)) {
  wl[m[1]] = m[2].split(",").map((s) => s.trim().replace(/^"|"$/g, "")).filter(Boolean);
}
const wlIds = Object.values(wl).flat();
console.log("  解析得白名单容量 = " + wlIds.length + " 条 -> " + JSON.stringify(wl));

const known = recs.filter((r) => r.verdict === "KNOWN");
const kc = recs.filter((r) => r.verdict === "KNOWN-CASE");
const fail = recs.filter((r) => r.verdict === "FAIL");

console.log("\n== 2) KNOWN " + known.length + " 条的构成 ==");
const kby = {};
for (const r of known) {
  const m = String(r.detail || "").match(/(K\d+)/);
  const k = m ? m[1] : "(no-K)";
  kby[k] = (kby[k] || 0) + 1;
}
for (const k of Object.keys(kby).sort()) {
  const inGaps = new RegExp("^\\|\\s*" + k + "\\s*\\|", "m").test(gaps);
  console.log("  " + k + " x" + kby[k] + " exists_in_gaps.md=" + inGaps);
}

console.log("\n== 3) KNOWN-CASE " + kc.length + " 条 ==");
for (const r of kc) {
  const m = String(r.detail || "").match(/known-case (K\d+)/);
  const k = m ? m[1] : "?";
  console.log("  id=" + r.id + " gap=" + k + " in_whitelist=" + wlIds.includes(r.id));
}

console.log("\n== 4) FAIL " + fail.length + " 条与白名单的交集 ==");
let inter = 0;
for (const r of fail) {
  const inW = wlIds.includes(r.id);
  if (inW) inter++;
  console.log("  " + String(r.id).padEnd(26) + (r.category + "/" + r.name).padEnd(26) + " in_whitelist=" + inW + "  detail=" + String(r.detail || "").slice(0, 56));
}
console.log("\n交集=" + inter + " → 0 表示这些格的真缺陷不可能被 known/known-case 吸收");
process.exit(inter === 0 ? 0 : 1);

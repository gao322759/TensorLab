#!/usr/bin/env node
/**
 * warn_buckets.cjs —— 把 results.json 里 WARN 记录按 runner 的**判定分支**精确分桶（只读 results.json）
 *   分支与行号对应 tests\toolbox_compare.mjs：
 *     :720 TensorLab 接受了越界输入（未报错）        -> TL_ACCEPTED_OOB
 *     :725 TensorLab 按预期报错；MATLAB 接受了该输入 -> TL_ERRED_ML_OK
 *     :747 双方均报错                              -> BOTH_ERRED
 *     :763 MATLAB 报错                             -> ML_ERRED
 *     :791 shape mismatch（数值一致，形状不同）      -> SHAPE_MISMATCH
 * 用法：
 *   node tools/analysis/warn_buckets.cjs               仅打印分桶（不写文件）
 *   node tools/analysis/warn_buckets.cjs --write <out.tsv>   写明细（已存在则拒绝覆盖）
 */
const fs = require("node:fs");

const args = process.argv.slice(2);
const writeIdx = args.indexOf("--write");
const outPath = writeIdx >= 0 ? args[writeIdx + 1] : null;
const RES = "target/toolbox-tests/results.json";

const R = JSON.parse(fs.readFileSync(RES, "utf8"));
const recs = Array.isArray(R) ? R : R.records || R.results || [];
const warn = recs.filter((r) => String(r.verdict) === "WARN");

function bucket(d) {
  if (d.startsWith("TensorLab 接受了越界输入")) return "TL_ACCEPTED_OOB(:720)";
  if (d.startsWith("TensorLab 按预期报错") && d.includes("MATLAB 接受了该输入")) return "TL_ERRED_ML_OK(:725)";
  if (d.startsWith("双方均报错")) return "BOTH_ERRED(:747)";
  if (d.startsWith("MATLAB 报错")) return "ML_ERRED(:763)";
  if (d.startsWith("shape mismatch")) return "SHAPE_MISMATCH(:791)";
  return "UNCLASSIFIED";
}
const counts = {};
const byFn = {};
const rows = [["bucket", "category", "name", "detail_head"].join("\t")];
for (const r of warn) {
  const d = String(r.detail || "").replace(/\r?\n/g, " ");
  const b = bucket(d);
  counts[b] = (counts[b] || 0) + 1;
  const k = b + " | " + (r.category || "") + "/" + (r.name || "");
  byFn[k] = (byFn[k] || 0) + 1;
  rows.push([b, r.category || "", r.name || "", d.slice(0, 120)].join("\t"));
}
console.log("warn_total=" + warn.length);
let sum = 0;
for (const k of Object.keys(counts).sort((a, b) => counts[b] - counts[a])) {
  console.log("  " + k + " = " + counts[k]);
  sum += counts[k];
}
console.log("  sum=" + sum + (sum === warn.length ? " (OK)" : " (MISMATCH)"));
const numeric = warn.filter((r) => /abs=|rel=/.test(String(r.detail || "")) && !/shape mismatch/.test(String(r.detail || ""))).length;
console.log("  records whose detail carries numeric abs/rel = " + numeric + " (数值差型应仅出现在 FAIL 桶)");
if (outPath) {
  if (fs.existsSync(outPath)) {
    console.error("refuse overwrite " + outPath);
    process.exit(2);
  }
  fs.writeFileSync(outPath, rows.join("\n") + "\n", "utf8");
  console.log("written " + outPath);
}
console.log("");
for (const k of Object.keys(byFn).sort()) console.log("  " + k + " x" + byFn[k]);

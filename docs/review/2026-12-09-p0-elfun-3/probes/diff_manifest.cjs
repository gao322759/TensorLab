// 逐行 diff：runtime 的 mtree_pre_fmt3.tsv  vs  我方 TREE_ELFUN3_PRE.txt 的 manifest 段
// 用法：node diff_manifest.cjs <runtime.tsv> <mine.txt>
const fs = require("node:fs");
const crypto = require("node:crypto");

const [, , rtPath, myPath] = process.argv;
const rtRaw = fs.readFileSync(rtPath);
const rtText = rtRaw.toString("utf8");
const rtLines = rtText.split(/\r?\n/);
const myText = fs.readFileSync(myPath, "utf8");

// --- runtime 解析 ---
let rtHeader = [], rtRowLines = [], rtFooter = [], rtInRows = false;
for (const line of rtLines) {
  if (!line) continue;
  if (line.startsWith("#")) { rtInRows ? rtFooter.push(line) : rtHeader.push(line); continue; }
  if (line === "rel\tbytes\tsha256") { rtInRows = true; continue; }
  if (rtInRows) rtRowLines.push(line);
}
const rtRows = rtRowLines.map((l) => { const p = l.split("\t"); return { rel: p[0], bytes: Number(p[1]), sha: p[2] }; });
const norm = (rel) => rel.split("\\").join("/");
const rtMap = new Map(rtRows.map((r) => [norm(r.rel), r]));

// --- 我方解析（manifest 段：含两个 tab 的 relpath\tbytes\tsha 行） ---
const myRows = myText.split("\n").filter((l) => /^[^\t#].*\t\d+\t[0-9A-F]{64}$/.test(l))
  .map((l) => { const p = l.split("\t"); return { rel: p[0], bytes: Number(p[1]), sha: p[2] }; });
const myMap = new Map(myRows.map((r) => [r.rel, r]));

const onlyRt = [...rtMap.keys()].filter((k) => !myMap.has(k)).sort();
const onlyMy = [...myMap.keys()].filter((k) => !rtMap.has(k)).sort();
const common = [...rtMap.keys()].filter((k) => myMap.has(k));
const bytesDiff = common.filter((k) => rtMap.get(k).bytes !== myMap.get(k).bytes);
const shaDiff = common.filter((k) => rtMap.get(k).sha !== myMap.get(k).sha);
const both = [...new Set([...bytesDiff, ...shaDiff])].sort();

// --- 排序键对比 ---
const rtOrder = rtRows.map((r) => norm(r.rel));
const myOrder = myRows.map((r) => r.rel);
let firstOrderDiff = -1;
for (let i = 0; i < Math.min(rtOrder.length, myOrder.length); i += 1) {
  if (rtOrder[i] !== myOrder[i]) { firstOrderDiff = i; break; }
}

// --- digest 复算 ---
const dg = (rows, sep, sortKey) => {
  const arr = rows.slice().sort((a, b) => (a[sortKey] < b[sortKey] ? -1 : a[sortKey] > b[sortKey] ? 1 : 0));
  const body = arr.map((r) => `${r.rel}${sep}${r.bytes}${sep}${r.sha}`).join("\n") + "\n";
  return crypto.createHash("sha256").update(body, "utf8").digest("hex").toUpperCase();
};

const out = [];
out.push(`runtime 清单: ${rtPath}`);
out.push(`  文件 ${rtRaw.length} B / 行 ${rtLines.filter((x) => x !== "").length} / CRLF=${(rtText.match(/\r\n/g) || []).length}`);
out.push(`  头 ${rtHeader.length} 行 + 表头 1 行 + 数据 ${rtRowLines.length} 行 + 尾 ${rtFooter.length} 行`);
for (const h of rtHeader) out.push(`  H: ${h}`);
for (const f of rtFooter) out.push(`  F: ${f}`);
out.push(`我方清单: ${myPath}`);
out.push(`  数据行 ${myRows.length}`);
out.push("");
out.push(`[集合] 仅 runtime 有 ${onlyRt.length} 个；仅我方有 ${onlyMy.length} 个；共有 ${common.length} 个`);
for (const r of onlyRt) out.push(`  ONLY_RT ${r}`);
for (const r of onlyMy) out.push(`  ONLY_ME ${r}`);
out.push(`[内容] 共有行中 bytes 不同 ${bytesDiff.length} 个；sha256 不同 ${shaDiff.length} 个；内容差异文件 ${both.length} 个`);
for (const r of both) out.push(`  DIFF ${r} rt=${rtMap.get(r).bytes}/${rtMap.get(r).sha} me=${myMap.get(r).bytes}/${myMap.get(r).sha}`);
out.push("");
out.push(`[排序] 首个顺序分歧 index=${firstOrderDiff}`);
if (firstOrderDiff >= 0) {
  out.push(`  rt: ${rtOrder[firstOrderDiff]}`);
  out.push(`  me: ${myOrder[firstOrderDiff]}`);
}
out.push(`[digest 复算]`);
out.push(`  rt 行序 + 反斜杠分隔 = ${dg(rtRows, "\\", "rel")}   （应与 runtime 自报 861035B6… 对比）`);
out.push(`  rt 行序 + 正斜杠分隔 = ${dg(rtRows, "/", "rel")}`);
out.push(`  me 行序 + tab(原样)   = ${dg(myRows, "\t", "rel")}   （应与 §4.4 的 C7F25912… 对比）`);
out.push(`  双方 rel 规范化(正斜杠)排序 + tab = ${dg(myRows, "\t", "rel")}`);
const union = [...myMap.values()];
out.push(`  以我方集合为准、正斜杠排序 + tab = ${dg(union, "\t", "rel")}`);
console.log(out.join("\n"));

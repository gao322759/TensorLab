// 口径分解：把「956 集合相同但 digest 不同」拆成 集合/内容/顺序/分隔符/头尾 五项
// 用法：node diff_manifest2.cjs <runtime.tsv> <mine.txt>
const fs = require("node:fs");
const crypto = require("node:crypto");
const [, , rtPath, myPath] = process.argv;

const rtRaw = fs.readFileSync(rtPath);
const rtText = rtRaw.toString("utf8");
const rtLines = rtText.split(/\r?\n/).filter((l) => l !== "");
const myText = fs.readFileSync(myPath, "utf8");

const rtHeader = [], rtFooter = [], rtRowsRaw = [];
let inRows = false;
for (const line of rtLines) {
  if (line.startsWith("#")) { inRows ? rtFooter.push(line) : rtHeader.push(line); continue; }
  if (line === "rel\tbytes\tsha256") { inRows = true; rtHeader.push(line); continue; }
  if (inRows) rtRowsRaw.push(line);
}
const parse = (l, form) => { const p = l.split("\t"); return { rel: p[0], nrel: p[0].split(form === "bs" ? "\\" : "/").join("/"), bytes: Number(p[1]), sha: p[2] }; };
const rtRows = rtRowsRaw.map((l) => parse(l, "bs"));
const myRows = myText.split("\n").filter((l) => /^[^\t#].*\t\d+\t[0-9A-F]{64}$/.test(l)).map((l) => parse(l, "fs"));

const sha = (s) => crypto.createHash("sha256").update(s, "utf8").digest("hex").toUpperCase();
// 字段分隔符恒为 <TAB>；变体只有「路径形态」（反斜杠 rel / 正斜杠 nrel）与「行序」
const body = (rows, relKey) => rows.map((r) => `${r[relKey]}\t${r.bytes}\t${r.sha}`).join("\n") + "\n";
const sortBy = (rows, key) => rows.slice().sort((a, b) => (a[key] < b[key] ? -1 : a[key] > b[key] ? 1 : 0));

const out = [];
out.push("== 五段分解 ==");
// 1 集合
const rtSet = new Set(rtRows.map((r) => r.nrel));
const mySet = new Set(myRows.map((r) => r.nrel));
out.push(`1) 集合：rt=${rtSet.size} me=${mySet.size} 交集=${[...rtSet].filter((k) => mySet.has(k)).length} 仅rt=${[...rtSet].filter((k) => !mySet.has(k)).length} 仅me=${[...mySet].filter((k) => !rtSet.has(k)).length}`);
// 2 内容
const myMap = new Map(myRows.map((r) => [r.nrel, r]));
const contentDiff = [...rtSet].filter((k) => myMap.has(k)).filter((k) => { const a = rtRows.find((r) => r.nrel === k); const b = myMap.get(k); return a.bytes !== b.bytes || a.sha !== b.sha; });
out.push(`2) 内容：${contentDiff.length} 个文件字节不同`);
for (const k of contentDiff) { const a = rtRows.find((r) => r.nrel === k); const b = myMap.get(k); out.push(`   ${k}  rt=${a.bytes}B/${a.sha}  me=${b.bytes}B/${b.sha}`); }
// 3 顺序（collation vs 序数）
const rtOrderN = rtRows.map((r) => r.nrel);
const ordinal = sortBy(rtRows, "nrel").map((r) => r.nrel);
let firstDiff = -1, diffCount = 0;
for (let i = 0; i < ordinal.length; i += 1) if (rtOrderN[i] !== ordinal[i] && firstDiff < 0) firstDiff = i;
const posInOrdinal = new Map(ordinal.map((k, i) => [k, i]));
rtOrderN.forEach((k, i) => { if (posInOrdinal.get(k) !== i) diffCount += 1; });
out.push(`3) 顺序：rt 行序与序数(ASCII)排序 首个分歧 index=${firstDiff}；位置不同的行 ${diffCount}/${rtOrderN.length}`);
if (firstDiff >= 0) out.push(`   rt[${firstDiff}]=${rtOrderN[firstDiff]}\n   ord[${firstDiff}]=${ordinal[firstDiff]}`);
// 4/5 digest 矩阵
out.push("4) digest 矩阵（字段分隔符恒为 <TAB>；sha256(行以 \\n 连接 + 末尾 \\n)，sha 大写）：");
out.push(`   [A] rt 原行序   + 反斜杠路径 = ${sha(body(rtRows, "rel"))}`);
out.push(`   [B] rt 原行序   + 正斜杠路径 = ${sha(body(rtRows, "nrel"))}`);
out.push(`   [C] rt 序数排序 + 正斜杠路径 = ${sha(body(sortBy(rtRows, "nrel"), "nrel"))}`);
out.push(`   [D] rt 序数排序 + 反斜杠路径 = ${sha(body(sortBy(rtRows, "rel"), "rel"))}`);
out.push(`   [E] me 原行序   + 正斜杠路径 = ${sha(body(myRows, "nrel"))}   (应=§4.4 C7F25912…)`);
out.push(`   [F] me 原行序   + 反斜杠路径 = ${sha(body(myRows, "rel"))}`);
// 字节账
const rowBytesCRLF = rtRowsRaw.reduce((a, l) => a + Buffer.byteLength(l, "utf8") + 2, 0);
const metaBytes = rtRaw.length - rowBytesCRLF;
out.push("5) 字节账：");
out.push(`   rt 文件总 ${rtRaw.length} B；956 数据行(含 CRLF) ${rowBytesCRLF} B；头 ${rtHeader.length} 行 + 尾 ${rtFooter.length} 行 = ${metaBytes} B`);
const myRowsBytesLF = myRows.reduce((a, r) => a + Buffer.byteLength(`${r.nrel}\t${r.bytes}\t${r.sha}`, "utf8") + 1, 0);
out.push(`   me 清单：956 数据行(含 LF) ${myRowsBytesLF} B（与 rt 行字节差 ${rowBytesCRLF - myRowsBytesLF} B，全 CRLF vs LF）`);
// 与自报值核对
out.push("6) 与自报值核对：rt 自报 861035B6B0AFC13CA3B3E7A825257FBE557151F079F2C6C47A258DC0863D2957");
out.push(`   我方 §4.4 自报 C7F259121ED5AA3958114BACEBD78FFA2341F99AF1282FFED235612DFF476B4E`);
console.log(out.join("\n"));

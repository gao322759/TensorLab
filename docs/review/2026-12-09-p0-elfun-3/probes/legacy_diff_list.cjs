// 历史副本差异清单：dist/*/toolbox、frozen/v0.2.0/toolbox 中与主树内容不同的 .m（相对路径 + 两版 sha）
// 另核对 dist 目录下 toolbox 内 / 外的 .m 计数（107 vs 117 的分歧）
const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");
const ROOT = "F:\\软件开发\\TensorLab";
const OUT = path.join(ROOT, "docs\\review\\2026-12-09-p0-elfun-3\\probes\\LEGACY_DIFF_LIST.txt");
const sha = (p) => crypto.createHash("sha256").update(fs.readFileSync(p)).digest("hex").toUpperCase();
function walk(dir, acc) {
  if (!fs.existsSync(dir)) return acc;
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) { if (e.name.startsWith(".")) continue; walk(p, acc); }
    else if (e.name.toLowerCase().endsWith(".m")) acc.push(p);
  }
  return acc;
}
const rel = (p) => path.relative(ROOT, p).replace(/\\/g, "/");
const mainFiles = walk(path.join(ROOT, "toolbox"), []);
const mainByBase = new Map();
for (const p of mainFiles) {
  const b = path.basename(p, path.extname(p)).toLowerCase();
  if (!mainByBase.has(b)) mainByBase.set(b, []);
  mainByBase.get(b).push(p);
}
// 函数族：按主树所在目录归类
function familyOf(mainPath) {
  const d = path.dirname(mainPath).replace(/\\/g, "/").split("/toolbox/")[1] || "";
  return d.split("/")[0];
}
const LEGACY = [
  "dist\\tensorlab-0.3.0-windows-x64",
  "dist\\tensorlab-0.2.1-windows-x64",
  "frozen\\v0.2.0",
];
const L = [];
const P = (s) => L.push(s);
P("# 历史副本差异清单（相对路径 + 两版 sha256），用于判断「我改的文件会不会被副本吃掉」");
P("# 生成器：docs/review/2026-12-09-p0-elfun-3/probes/legacy_diff_list.cjs");
P("");
// 0. 107 vs 117 的分歧核对
P("## 0. dist / frozen 各目录下 .m 计数：toolbox 内 vs 目录合计");
for (const d of LEGACY) {
  const abs = path.join(ROOT, d);
  const all = walk(abs, []);
  const inToolbox = all.filter((p) => /[\\/]toolbox[\\/]/i.test(p));
  const outside = all.filter((p) => !/[\\/]toolbox[\\/]/i.test(p));
  P(`- ${d.replace(/\\/g, "/")}: 合计 ${all.length}；toolbox 子目录内 ${inToolbox.length}；toolbox 外 ${outside.length}`);
  if (outside.length) P(`     toolbox 外的文件：${outside.map((p) => rel(p)).join(" , ")}`);
}
P("");
// 1. 逐根列内容不同的文件
let total = 0;
for (const d of LEGACY) {
  const abs = path.join(ROOT, d);
  if (!fs.existsSync(abs)) continue;
  const files = walk(abs, []).filter((p) => /[\\/]toolbox[\\/]/i.test(p));
  const rows = [];
  for (const p of files) {
    const b = path.basename(p, path.extname(p)).toLowerCase();
    const mains = mainByBase.get(b);
    if (!mains) { rows.push({ rel: rel(p), cls: "主树无此名", oldSha: sha(p), newRel: "-", newSha: "-", fam: "-" }); continue; }
    const o = sha(p), n = sha(mains[0]);
    if (o === n) continue;
    rows.push({ rel: rel(p), cls: "内容不同", oldSha: o, newRel: rel(mains[0]), newSha: n, fam: familyOf(mains[0]) });
  }
  rows.sort((a, b) => (a.fam + a.rel < b.fam + b.rel ? -1 : 1));
  total += rows.length;
  P(`## 1. ${d.replace(/\\/g, "/")}/toolbox —— 与主树不同 ${rows.length} 个`);
  P("| 族 | 副本路径 | 副本 sha256 | 主树路径 | 主树 sha256 |");
  P("|---|---|---|---|---|");
  for (const r of rows) P(`| ${r.fam} | ${r.rel} | ${r.oldSha} | ${r.newRel} | ${r.newSha} |`);
  P("");
}
P(`## 2. 合计 ${total} 个内容不同的历史副本`);
P("");
fs.writeFileSync(OUT, L.join("\n") + "\n", "utf8");
console.log(`written -> ${OUT} lines=${L.length} diffTotal=${total}`);

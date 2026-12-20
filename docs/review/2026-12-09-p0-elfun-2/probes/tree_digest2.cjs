// 树指纹 v2（口径统一版）：node tree_digest2.cjs <T_NAME> <输出文件>
//
// 口径（本轮起，全批统一，不再更换）：
//   扫描根：F:\软件开发\TensorLab 全递归
//   排除（按项目根相对路径前缀整棵剪掉）：target/  .tmp/  docs/review/  third_party/  .git/  node_modules/
//   纳入：其余全部 *.m
//   manifest 行 = "<相对项目根路径，正斜杠>\t<bytes>\t<sha256 大写>"
//   排序键 = 相对路径（正斜杠）升序，纯 ASCII 比较（与 OS 分隔符无关）
//   manifest digest = sha256( 行以 \n 连接 + 末尾 \n )，大写
//   toolbox 子集摘要用同一排序键、同一行格式，单列，便于与 T_ELFUNx 对账
const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");

const root = "F:\\软件开发\\TensorLab";
const [, , T = "T_UNNAMED", outFile = "TREE.txt"] = process.argv;
const EXCL = ["target", ".tmp", "docs/review", "third_party", ".git", "node_modules"];

function walk(dir, acc, skip) {
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, e.name);
    const rel = path.relative(root, p).split(path.sep).join("/");
    if (skip.some((s) => rel === s || rel.startsWith(s + "/"))) continue;
    if (e.isDirectory()) walk(p, acc, skip);
    else if (e.isFile() && e.name.endsWith(".m")) acc.push(rel);
  }
  return acc;
}
const cmp = (a, b) => (a < b ? -1 : a > b ? 1 : 0);
const rowOf = (rel) => {
  const b = fs.readFileSync(path.join(root, rel));
  return `${rel}\t${b.length}\t${crypto.createHash("sha256").update(b).digest("hex").toUpperCase()}`;
};
const digestOf = (rels) => crypto.createHash("sha256").update(rels.map(rowOf).join("\n") + "\n", "utf8").digest("hex").toUpperCase();
const dirCount = (rels) => new Set(rels.map((r) => (r.includes("/") ? r.split("/").slice(0, -1).join("/") : "."))).size;

const all = walk(root, [], []).sort(cmp);
const scoped = walk(root, [], EXCL).sort(cmp);
const tbox = scoped.filter((r) => r.startsWith("toolbox/"));
const excludedCounts = EXCL.map((ex) => [ex, all.filter((r) => r === ex || r.startsWith(ex + "/")).length]);

const L = [];
L.push(`# ${T} —— 全项目 .m 树指纹（口径 v2，与 runtime T0 同扫描根同排除规则）`);
L.push("");
L.push(`- 采集时间（本地 UTC+8）：${new Date().toLocaleString("zh-CN", { hour12: false })}`);
L.push(`- 采集命令：node docs/review/2026-12-09-p0-elfun-2/probes/tree_digest2.cjs ${T} <本文件>`);
L.push(`- 扫描根：\`${root}\`（全递归）`);
L.push(`- 排除规则（整棵剪掉）：${EXCL.map((e) => "`" + e + "/`").join("，")}`);
L.push(`- 排序键：相对路径（正斜杠）升序，ASCII 比较；manifest 行 = relpath \\t bytes \\t sha256(upper)`);
L.push("");
L.push(`- **全项目（scoped）.m 总数：${scoped.length}**，目录数：${dirCount(scoped)}`);
L.push(`- **manifest digest（scoped）：\`${digestOf(scoped)}\`**`);
L.push(`- **toolbox 子集 .m 总数：${tbox.length}**，目录数：${dirCount(tbox)}`);
L.push(`- **manifest digest（toolbox 子集）：\`${digestOf(tbox)}\`**`);
L.push(`- 未过滤全量（含排除项）.m 总数：${all.length}`);
L.push("");
L.push(`- 排除项明细（各根下 .m 数）：`);
for (const [k, v] of excludedCounts) L.push(`  - \`${k}/\` ${v}`);
L.push(`- 排除合计：${excludedCounts.reduce((s, x) => s + x[1], 0)}；${all.length} - ${excludedCounts.reduce((s, x) => s + x[1], 0)} = ${scoped.length}（须自洽）`);
L.push("");
const m = new Map();
for (const r of scoped) {
  const p = r.split("/");
  const key = p.length > 1 ? p.slice(0, 2).join("/") : r;
  m.set(key, (m.get(key) || 0) + 1);
}
L.push(`## scoped 内按前两级目录计数（降序，仅列 ≥5 的组，其余并入「其他」）`);
const rows = [...m.entries()].sort((a, b) => b[1] - a[1]);
let other = 0;
for (const [k, v] of rows) { if (v >= 5) L.push(`- ${k} ${v}`); else other += v; }
L.push(`- 其他（每组 <5，共 ${rows.filter((x) => x[1] < 5).length} 组） ${other}`);
L.push("");
const mj = path.join(root, "tests/toolbox_cases/elfun.json");
const mjb = fs.readFileSync(mj);
L.push(`- 配套用例文件：tests/toolbox_cases/elfun.json ${mjb.length} B / \`${crypto.createHash("sha256").update(mjb).digest("hex").toUpperCase()}\``);
const exe = path.join(root, "target/artifacts/tensorlab-v2final-C6BAF980-20261208-220605.exe");
const est = fs.statSync(exe);
const eb = fs.readFileSync(exe);
L.push(`- 配套 bin：target/artifacts/tensorlab-v2final-C6BAF980-20261208-220605.exe ${eb.length} B / \`${crypto.createHash("sha256").update(eb).digest("hex").toUpperCase()}\` / mtime ${est.mtime.toISOString()}`);
L.push("");
L.push(`## manifest（scoped，${scoped.length} 行：relpath \\t bytes \\t sha256）`);
for (const r of scoped) L.push(rowOf(r));
fs.writeFileSync(outFile, L.join("\n") + "\n", "utf8");
console.log(`${T} scoped=${scoped.length}/dirs=${dirCount(scoped)} digest=${digestOf(scoped)} toolbox=${tbox.length}/dirs=${dirCount(tbox)} tdigest=${digestOf(tbox)} -> ${outFile}`);

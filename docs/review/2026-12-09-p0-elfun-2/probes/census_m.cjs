// .m 普查：全项目递归计数，按顶层目录/关键子目录分组，并给出 runtime 口径（排除 target/.tmp/docs\review/third_party）的合计
const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");
const root = "F:\\软件开发\\TensorLab";
const EXCL = ["target", ".tmp", "docs/review", "third_party", ".git", "node_modules"];

function walk(dir, acc, skip) {
  let ents;
  try { ents = fs.readdirSync(dir, { withFileTypes: true }); } catch { return acc; }
  for (const e of ents) {
    const p = path.join(dir, e.name);
    const rel = path.relative(root, p).split(path.sep).join("/");
    if (skip.some((s) => rel === s || rel.startsWith(s + "/"))) continue;
    if (e.isDirectory()) walk(p, acc, skip);
    else if (e.isFile() && e.name.endsWith(".m")) acc.push(rel);
  }
  return acc;
}

const all = walk(root, [], []).sort();
const scoped = walk(root, [], EXCL).sort();
const m = new Map();
for (const r of scoped) {
  const parts = r.split("/");
  const key = parts.length > 1 ? parts.slice(0, 2).join("/") : r;
  m.set(key, (m.get(key) || 0) + 1);
}
const rows = [...m.entries()].sort((a, b) => b[1] - a[1]);
const toolbox = scoped.filter((r) => r.startsWith("toolbox/"));
console.log(`ALL_m=${all.length}  SCOPED_m=${scoped.length}  TOOLBOX_m=${toolbox.length}  SCOPED_MINUS_TOOLBOX=${scoped.length - toolbox.length}`);
console.log("--- 排除掉的（按排除根统计 .m 数）---");
for (const ex of EXCL) {
  const n = all.filter((r) => r === ex || r.startsWith(ex + "/")).filter((r) => r.endsWith(".m")).length;
  console.log(`  ${ex}\t${n}`);
}
console.log("--- scoped 内按前两级目录计数（降序）---");
for (const [k, v] of rows) console.log(`  ${k}\t${v}`);
// scoped 清单 digest（排除规则如上）
const shaOf = (rel) => crypto.createHash("sha256").update(fs.readFileSync(path.join(root, rel))).digest("hex").toUpperCase();
const manifest = scoped.map((r) => `${r}\t${fs.statSync(path.join(root, r)).size}\t${shaOf(r)}`).join("\n") + "\n";
console.log(`SCOPED_DIGEST=${crypto.createHash("sha256").update(manifest, "utf8").digest("hex").toUpperCase()}`);
const tmanifest = toolbox.map((r) => `${r}\t${fs.statSync(path.join(root, r)).size}\t${shaOf(r)}`).join("\n") + "\n";
console.log(`TOOLBOX_DIGEST=${crypto.createHash("sha256").update(tmanifest, "utf8").digest("hex").toUpperCase()}`);

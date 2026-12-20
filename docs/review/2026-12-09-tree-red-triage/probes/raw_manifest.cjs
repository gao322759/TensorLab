// 为 docs/review/2026-12-09-tree-red-triage/raw/ 下每个文件生成 bytes + sha256 清单（证据可复核）
const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");
const root = process.cwd();
const dir = path.join(root, "docs", "review", "2026-12-09-tree-red-triage", "raw");
const files = fs.readdirSync(dir).filter((f) => f !== "MANIFEST.tsv").sort();
const sha = (b) => crypto.createHash("sha256").update(b).digest("hex").toUpperCase();
const lines = ["file\tbytes\tsha256"];
for (const f of files) {
  const b = fs.readFileSync(path.join(dir, f));
  lines.push(`${f}\t${b.length}\t${sha(b)}`);
}
const out = lines.join("\n") + "\n";
fs.writeFileSync(path.join(dir, "MANIFEST.tsv"), out);
const buf = fs.readFileSync(path.join(dir, "MANIFEST.tsv"));
const lf = buf.filter((x) => x === 0x0a).length;
console.log(`MANIFEST.tsv bytes=${buf.length} lines=${lines.length} LF=${lf} sha256=${sha(buf)}`);
console.log(out);

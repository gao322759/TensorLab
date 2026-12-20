// 生成本单 raw/ 的 MANIFEST.tsv：每文件 bytes / LF / CRLF / lines(口径B) / sha256。
// 口径B = LF(0x0A) 计数 + (末字节 !== 0x0A ? 1 : 0)。
const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");
const sha = (b) => crypto.createHash("sha256").update(b).digest("hex").toUpperCase();

const dir = process.argv[2];
const files = fs.readdirSync(dir).filter((f) => f !== "MANIFEST.tsv").sort();
const rows = [["file", "bytes", "lf", "crlf", "lines_B", "sha256"]];
for (const f of files) {
  const b = fs.readFileSync(path.join(dir, f));
  let lf = 0, crlf = 0;
  for (let i = 0; i < b.length; i++) {
    if (b[i] === 0x0a) {
      lf++;
      if (i > 0 && b[i - 1] === 0x0d) crlf++;
    }
  }
  const linesB = lf + (b.length > 0 && b[b.length - 1] !== 0x0a ? 1 : 0);
  rows.push([f, String(b.length), String(lf), String(crlf), String(linesB), sha(b)]);
}
const out = rows.map((r) => r.join("\t")).join("\n") + "\n";
fs.writeFileSync(path.join(dir, "MANIFEST.tsv"), out, "utf8");
console.log("files=" + files.length);
console.log(out);

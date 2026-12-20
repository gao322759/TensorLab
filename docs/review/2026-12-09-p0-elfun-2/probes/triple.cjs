// 三元组：node triple.cjs <file...>  → bytes / LF / CRLF / 末字节换行 / 口径B 行数 / sha256
const fs = require("node:fs");
const crypto = require("node:crypto");
for (const f of process.argv.slice(2)) {
  const b = fs.readFileSync(f);
  let lf = 0, crlf = 0;
  for (let i = 0; i < b.length; i += 1) {
    if (b[i] === 0x0a) { lf += 1; if (i > 0 && b[i - 1] === 0x0d) crlf += 1; }
  }
  const endsNl = b.length > 0 && b[b.length - 1] === 0x0a;
  const linesB = lf + (endsNl ? 0 : 1);
  const sha = crypto.createHash("sha256").update(b).digest("hex").toUpperCase();
  console.log(`${f}\t${b.length} B\tLF=${lf}\tCRLF=${crlf}\tEOL_LF=${endsNl}\tLINES_B=${linesB}\t${sha}`);
}

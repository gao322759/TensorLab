#!/usr/bin/env node
/**
 * 三元组申报工具（只读）。
 *
 * 用途：对给定文件按**口径B**打印可复现的三元组，避免手抄 sha/字节/行数出错。
 *   lines(口径B) = LF(0x0A 个数) + (末字节不是 0x0A 时 +1)   —— 等价 .NET File.ReadAllLines().Length
 *
 * 用法：
 *   node tools/analysis/triplet.cjs <file> [<file> ...]
 *
 * 输出字段（每文件一段）：
 *   path / bytes / lf / crlf / endsLF / lines(口径B) / sha256(全 64 位) / mtime
 */
const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");

const files = process.argv.slice(2);
if (files.length === 0) {
  console.error("usage: node tools/analysis/triplet.cjs <file> [<file> ...]");
  process.exit(2);
}

const out = [];
for (const f of files) {
  const abs = path.resolve(f);
  const buf = fs.readFileSync(abs);
  let lf = 0;
  let crlf = 0;
  for (let i = 0; i < buf.length; i++) {
    if (buf[i] === 0x0a) lf++;
    if (buf[i] === 0x0d && i + 1 < buf.length && buf[i + 1] === 0x0a) crlf++;
  }
  const endsLF = buf.length > 0 && buf[buf.length - 1] === 0x0a;
  const linesB = lf + (endsLF ? 0 : 1);
  const sha = crypto.createHash("sha256").update(buf).digest("hex").toUpperCase();
  const st = fs.statSync(abs);
  out.push({
    path: abs,
    bytes: buf.length,
    lf,
    crlf,
    endsLF,
    linesB,
    sha256: sha,
    mtime: st.mtime.toISOString(),
  });
}

for (const r of out) {
  console.log("----");
  console.log(`path        : ${r.path}`);
  console.log(`bytes       : ${r.bytes}`);
  console.log(`LF (0x0A)   : ${r.lf}`);
  console.log(`CRLF        : ${r.crlf}`);
  console.log(`endsWithLF  : ${r.endsLF}`);
  console.log(`lines(口径B): ${r.linesB}`);
  console.log(`sha256      : ${r.sha256}`);
  console.log(`mtime       : ${r.mtime}`);
}

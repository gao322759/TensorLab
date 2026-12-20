// 字节级核验：第四个 0x0A 的偏移、body 起止字节、body 原始切片 sha256（不重建字符串）
const fs = require("fs");
const crypto = require("crypto");
const p = process.argv[2] || "F:/软件开发/TensorLab/docs/testing/shared16-rerun-scope.md";
const buf = fs.readFileSync(p);
let idx = -1, count = 0;
for (let i = 0; i < buf.length; i += 1) {
  if (buf[i] === 0x0a) { count += 1; if (count === 4) { idx = i; break; } }
}
const bodyStart = idx + 1;
const body = buf.subarray(bodyStart);
console.log("file            = " + p);
console.log("total bytes     = " + buf.length);
console.log("4th 0x0A offset (0-based) = " + idx);
console.log("body start offset         = " + bodyStart);
console.log("body bytes                = " + body.length);
console.log("total - bodyStart         = " + (buf.length - bodyStart));
console.log("body sha256 (raw slice)   = " + crypto.createHash("sha256").update(body).digest("hex").toUpperCase());
console.log("full sha256               = " + crypto.createHash("sha256").update(buf).digest("hex").toUpperCase());
console.log("LF count = " + count);

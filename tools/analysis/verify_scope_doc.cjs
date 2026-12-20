// 独立核验 docs/testing/shared16-rerun-scope.md 的固化三元组（不依赖生成器内部变量）
const fs = require("fs");
const crypto = require("crypto");
const p = "F:/软件开发/TensorLab/docs/testing/shared16-rerun-scope.md";
const buf = fs.readFileSync(p);
const txt = buf.toString("utf8");
const lines = txt.split(/\r?\n/).filter((l, i, a) => !(i === a.length - 1 && l === ""));
const body = lines.slice(4).join("\n") + "\n";
const sha = (b) => crypto.createHash("sha256").update(b).digest("hex").toUpperCase();
const st = fs.statSync(p);
const pad = (n) => String(n).padStart(2, "0");
const mt = `${st.mtime.getFullYear()}-${pad(st.mtime.getMonth() + 1)}-${pad(st.mtime.getDate())} ${pad(st.mtime.getHours())}:${pad(st.mtime.getMinutes())}:${pad(st.mtime.getSeconds())} +08:00`;
console.log("bytes           = " + buf.length);
console.log("lines(ReadAllLines) = " + lines.length);
console.log("CRLF            = " + (txt.match(/\r\n/g) || []).length);
console.log("NUL             = " + (buf.toString("latin1").match(/\x00/g) || []).length);
console.log("FFFD            = " + (txt.match(/\uFFFD/g) || []).length);
console.log("BOM             = " + (buf[0] === 0xef && buf[1] === 0xbb && buf[2] === 0xbf));
console.log("mtime           = " + mt);
console.log("body_sha256(第5行起) = " + sha(Buffer.from(body, "utf8")));
const head = lines.slice(0, 4).join("\n");
const claimBytes = /字节 `(\d+)`/.exec(head);
const claimLines = /行数 `(\d+)`/.exec(head);
const claimSha = /sha256 `([0-9A-F]{64})`/.exec(head);
const claimMt = /mtime `([^`]+)`/.exec(head);
console.log("--- 头行自述 vs 实测 ---");
console.log("bytes: " + (claimBytes ? claimBytes[1] : "?") + " vs " + buf.length + " -> " + (claimBytes && Number(claimBytes[1]) === buf.length ? "MATCH" : "MISMATCH"));
console.log("lines: " + (claimLines ? claimLines[1] : "?") + " vs " + lines.length + " -> " + (claimLines && Number(claimLines[1]) === lines.length ? "MATCH" : "MISMATCH"));
console.log("sha:   " + (claimSha ? claimSha[1] : "?") + " vs " + sha(Buffer.from(body, "utf8")) + " -> " + (claimSha && claimSha[1].toUpperCase() === sha(Buffer.from(body, "utf8")) ? "MATCH" : "MISMATCH"));
console.log("mtime: " + (claimMt ? claimMt[1] : "?") + " vs " + mt + " -> " + (claimMt && claimMt[1] === mt ? "MATCH" : "MISMATCH"));
// 字节级定义自洽性：头块里登记的 0x0A 偏移 / body 字节数，必须与实测一致
let lf4 = -1, cc = 0;
for (let i = 0; i < buf.length; i += 1) if (buf[i] === 0x0a) { cc += 1; if (cc === 4) { lf4 = i; break; } }
const claimOff = /0-based 偏移 `(\d+)`/.exec(head);
const claimBodyBytes = /body 字节数 `(\d+)`/.exec(head);
console.log("claim 0x0A offset: " + (claimOff ? claimOff[1] : "?") + " vs " + lf4 + " -> " + (claimOff && Number(claimOff[1]) === lf4 ? "MATCH" : "MISMATCH"));
console.log("claim body bytes : " + (claimBodyBytes ? claimBodyBytes[1] : "?") + " vs " + (buf.length - lf4 - 1) + " -> " + (claimBodyBytes && Number(claimBodyBytes[1]) === buf.length - lf4 - 1 ? "MATCH" : "MISMATCH"));

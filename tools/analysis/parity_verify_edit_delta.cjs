#!/usr/bin/env node
/**
 * 校验：本文件相对 12-06 版本的字节增量，是否**恰好等于**我插入的三段文本字节数。
 * 若相等 ⇒ 行尾没有被整体改写（不存在「一次编辑把 LF 全变 CRLF」的隐性改动）；
 * 若增量 − 插入 ≈ LF 数 ⇒ 说明发生了整文件行尾转换，必须登记。
 */
const fs = require("node:fs");
const path = require("node:path");
const docPath = path.resolve("F:/软件开发/TensorLab/docs/parity-base-matlab.md");
const buf = fs.readFileSync(docPath);
const txt = buf.toString("utf8");
// 本文件是 CRLF：按 \n 切分后每行尾部仍带 \r，必须剥掉再匹配，否则 "---" 这类锚点永远匹配不上
const lines = txt.split("\n").map((l) => (l.endsWith("\r") ? l.slice(0, -1) : l));

const ORIGINAL_BYTES = 235821; // 12-06 版本（Leader 实测）

function byteLen(s) {
  return Buffer.byteLength(s, "utf8");
}
function rangeBytes(fromPat, toPat, includeTrailingBlank = true) {
  const i = lines.findIndex((l) => fromPat.test(l));
  if (i < 0) throw new Error(`start not found: ${fromPat}`);
  let j = i + 1;
  while (j < lines.length && !toPat.test(lines[j])) j++;
  // 结束行是分隔符（--- 或 ## 标题）时，回收前面的空行
  let end = j;
  if (includeTrailingBlank) while (end - 1 > i && lines[end - 1] === "") end--;
  const seg = lines.slice(i, end).join("\r\n") + "\r\n";
  return { bytes: byteLen(seg), from: i + 1, to: end, lines: end - i };
}

const b1 = rangeBytes(/^### 2\.1 2026-12-08 刷新/, /^---$/);
const b2 = rangeBytes(/^### 3\.1 2026-12-08 刷新后的分布/, /^---$/);
const b3 = rangeBytes(/^> \*\*2026-12-08 刷新登记/, /^\| MATLAB 函数 \|/);

let lf = 0;
let crlf = 0;
for (let i = 0; i < buf.length; i++) {
  if (buf[i] === 0x0a) lf++;
  if (buf[i] === 0x0d && buf[i + 1] === 0x0a) crlf++;
}
const added = b1.bytes + b2.bytes + b3.bytes + 3 * 2; // 段落按 CRLF 计 + 段与上下文之间的 3 个空行（CRLF 2 B/行）
console.log(
  JSON.stringify(
    {
      original_bytes: ORIGINAL_BYTES,
      current_bytes: buf.length,
      delta: buf.length - ORIGINAL_BYTES,
      inserted_segments: { section2_1: b1, section3_1: b2, section4_note: b3 },
      inserted_bytes_sum: added,
      residual: buf.length - ORIGINAL_BYTES - added,
      lf_total: lf,
      crlf_total: crlf,
      lone_lf: lf - crlf,
      ends_with_newline: buf[buf.length - 1] === 0x0a,
    },
    null,
    2
  )
);

#!/usr/bin/env node
/**
 * TL-L5-ERR-STDERR-DOUBLE-WRITE 分析器（只统计与打印，不下结论）。
 *
 * 输入：<rawdir>/*.json（capture_bytes.cjs 产物），重新读回同名 .out.bin/.err.bin 作为权威字节。
 * 输出：
 *   1) 控制台逐条 TSV
 *   2) <rawdir>/stderr-dw-analysis.tsv（已存在则 REFUSE OVERWRITE，exit 2）
 *
 * 统计口径（全部为"出现次数"，不带任何因果解释）：
 *   n_error    ASCII "Error" 出现次数
 *   n_wrongCN  U+9519 U+8BEF（错误）出现次数
 *   n_outCN    U+51FA U+9519（出错）出现次数
 *   n_posCN    U+4F4D U+7F6E（位置）出现次数
 *   n_shortCN  U+4E0D U+8DB3（不足）出现次数
 *   n_oobCN    U+8D85 U+51FA U+6570 U+7EC4（超出数组）出现次数
 *   n_vm       "[VM " 出现次数
 *   n_bs       0x08 字节数
 *   masked_sha256  stderr 中把 /\[VM [0-9.]+ ms\]/g 替换成 "[VM <masked>]" 后的 sha256
 *                  （用于跨运行比较：[VM n ms] 是每轮变量）
 */
const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");

const rawDir = path.resolve(process.argv[2] || "docs/review/2026-12-08-stderr-double-write/raw");
// 表名带记录数：避免不同轮次的汇总表互相冒充（沿用 premise-audit 的教训）
const tsvOf = (n) => path.join(rawDir, `stderr-dw-analysis-${n}records.tsv`);

const sha = (buf) => crypto.createHash("sha256").update(buf).digest("hex").toUpperCase();
const count = (hay, needle) => (needle.length === 0 ? 0 : hay.split(needle).length - 1);
const CN = {
  wrong: "\u9519\u8bef",
  out: "\u51fa\u9519",
  pos: "\u4f4d\u7f6e",
  short: "\u4e0d\u8db3",
  oob: "\u8d85\u51fa\u6570\u7ec4",
};

const files = fs.readdirSync(rawDir).filter((f) => f.endsWith(".json")).sort();
const rows = [];
const details = [];

for (const f of files) {
  const rec = JSON.parse(fs.readFileSync(path.join(rawDir, f), "utf8"));
  const base = path.join(rawDir, f.replace(/\.json$/, ""));
  const outBuf = fs.readFileSync(`${base}.out.bin`);
  const errBuf = fs.readFileSync(`${base}.err.bin`);
  const errText = errBuf.toString("utf8");
  const outText = outBuf.toString("utf8");
  const masked = errText.replace(/\[VM [0-9.]+ ms\]/g, "[VM <masked>]");
  let bs = 0;
  for (let i = 0; i < errBuf.length; i++) if (errBuf[i] === 0x08) bs++;

  rows.push({
    id: rec.probe_id,
    side: rec.side,
    label: rec.label || "",
    exit: rec.exit_code,
    outB: outBuf.length,
    outSha: sha(outBuf),
    errB: errBuf.length,
    errSha: sha(errBuf),
    errMaskedSha: sha(Buffer.from(masked, "utf8")),
    n_error: count(errText, "Error"),
    n_wrongCN: count(errText, CN.wrong),
    n_outCN: count(errText, CN.out),
    n_posCN: count(errText, CN.pos),
    n_shortCN: count(errText, CN.short),
    n_oobCN: count(errText, CN.oob),
    n_vm: count(errText, "[VM "),
    n_bs: bs,
  });
  details.push({ id: rec.probe_id, side: rec.side, out: outText, err: errText });
}

const cols = Object.keys(rows[0]);
const lines = [cols.join("\t")];
for (const r of rows) lines.push(cols.map((c) => String(r[c])).join("\t"));
const outTsv = tsvOf(rows.length);
if (fs.existsSync(outTsv)) {
  console.error(`REFUSE OVERWRITE: ${outTsv}`);
  process.exit(2);
}
fs.writeFileSync(outTsv, lines.join("\n") + "\n", "utf8");

for (const line of lines) console.log(line);
console.log("\n===== 原文（stderr 全文，逐条）=====");
for (const d of details) {
  console.log(`--- ${d.id} [${d.side}]`);
  console.log(`    stdout=${JSON.stringify(d.out)}`);
  console.log(`    stderr=${JSON.stringify(d.err)}`);
}

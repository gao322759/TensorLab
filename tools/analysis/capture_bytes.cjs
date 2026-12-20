#!/usr/bin/env node
/**
 * 原始字节采集器（TL-WARNING-EVENT-JOIN 取证用；**只采集，不判定**）。
 *
 * 为什么不用 shell 重定向：
 *   PowerShell 5.1 的 `>` / `2>` 是 Out-File 的别名，默认写 **UTF-16LE**（带 BOM、每字符 2 字节、
 *   行尾被改写）。用它会得到"看起来跑通了"的假字节，后续 len / sha256 / hexdump 全部作废且不报错。
 *   cmd 的 `>` 是字节级直写（相对安全），但仍要跨 shell 引用，容易在复制粘贴时退化。
 *   本脚本改用 Node child_process.spawnSync 且 **encoding: null** ⇒ stdout/stderr 直接是 Buffer，
 *   用 fs.writeFileSync 原样落盘，全程不经任何文本解码。
 *
 * 用法：
 *   node tools/analysis/capture_bytes.cjs \
 *     --id P1 --side TL_PRE --label tensorlab-build4 \
 *     --bin "target\artifacts\tensorlab-build4-preserved-20261208-053516.exe" \
 *     --cwd "F:\软件开发\TensorLab" --outdir "docs\review\<归档目录>" \
 *     -- run "target\warning_join\P1.m"
 *   （"--" 之后的全部参数原样传给 --bin，不在这里硬编码任何 CLI 形态 / MATLAB 参数）
 *
 * 产出（每个 --id × --side 一组）：
 *   <outdir>/<id>.<side>.out.bin   原始 stdout 字节
 *   <outdir>/<id>.<side>.err.bin   原始 stderr 字节
 *   <outdir>/<id>.<side>.json      记录（len/sha256/LF/CRLF/endsLF/hex/visible/exit…）
 *
 * 自检（命中任一条即 **exit 2 并拒绝写入记录**，必须重采，不许"转换回来"）：
 *   C1 前两字节是 UTF-16 BOM（FF FE / FE FF）
 *   C2 出现 0x00 字节（本组 probe 全为 ASCII 文本输出，出现 0x00 ⇒ 极可能走了 UTF-16 路径）
 *   C3 长度奇偶交替假说：字节数为偶数且**每个奇数位都是 0x00** ⇒ 判为 UTF-16 泄漏
 */
const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");
const { spawnSync } = require("node:child_process");

function parseArgs(argv) {
  const out = { rest: [] };
  let i = 0;
  while (i < argv.length) {
    const a = argv[i];
    if (a === "--") {
      out.rest = argv.slice(i + 1);
      break;
    }
    if (a.startsWith("--")) {
      const k = a.slice(2);
      const v = argv[i + 1];
      out[k] = v;
      i += 2;
      continue;
    }
    i += 1;
  }
  return out;
}

const args = parseArgs(process.argv.slice(2));
const need = ["id", "side", "bin", "outdir"];
for (const k of need) {
  if (!args[k]) {
    console.error(`missing --${k}`);
    process.exit(2);
  }
}
const binPath = path.resolve(args.bin);
const cwd = args.cwd ? path.resolve(args.cwd) : process.cwd();
const outDir = path.resolve(args.outdir);
if (!fs.existsSync(binPath)) {
  console.error(`bin not found: ${binPath}`);
  process.exit(2);
}
fs.mkdirSync(outDir, { recursive: true });

const timeoutMs = Number(args.timeout || 120) * 1000;

// ---------------------------------------------------------------- 自检
function inspect(buf) {
  const problems = [];
  if (buf.length >= 2) {
    const b0 = buf[0];
    const b1 = buf[1];
    if ((b0 === 0xff && b1 === 0xfe) || (b0 === 0xfe && b1 === 0xff)) {
      problems.push("C1 UTF-16 BOM detected at offset 0");
    }
  }
  let zeros = 0;
  for (let i = 0; i < buf.length; i++) if (buf[i] === 0x00) zeros++;
  if (zeros > 0) problems.push(`C2 found ${zeros} 0x00 byte(s) — expected pure ASCII text`);
  if (buf.length > 0 && buf.length % 2 === 0) {
    let oddAllZero = true;
    for (let i = 1; i < buf.length; i += 2) {
      if (buf[i] !== 0x00) {
        oddAllZero = false;
        break;
      }
    }
    if (oddAllZero) problems.push("C3 every odd byte is 0x00 — UTF-16LE leak pattern");
  }
  return problems;
}

function stats(buf) {
  let lf = 0;
  let crlf = 0;
  for (let i = 0; i < buf.length; i++) {
    if (buf[i] === 0x0a) lf++;
    if (buf[i] === 0x0d && i + 1 < buf.length && buf[i + 1] === 0x0a) crlf++;
  }
  const endsLF = buf.length > 0 && buf[buf.length - 1] === 0x0a;
  const hex = buf.toString("hex").toUpperCase();
  const escapeCtl = (s) =>
    s
      .replace(/\r/g, "\\r")
      .replace(/\n/g, "\\n")
      .replace(/\t/g, "\\t")
      .replace(/[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]/g, (c) => "\\x" + c.charCodeAt(0).toString(16).padStart(2, "0"));
  // latin1 视图：逐字节对应，永不抛错（用于纯 ASCII 侧，hex 之外的快速人读）
  const visibleLatin1 = escapeCtl(buf.toString("latin1"));
  // utf8 视图：MATLAB 侧输出是 UTF-8 且含本地化汉字，用 latin1 看会是乱码；
  // 只在能**无损回编码**时才标记 utf8_valid=true，否则仍以 latin1 视图为准（hex 永远是权威）。
  const asUtf8 = buf.toString("utf8");
  const utf8Valid = Buffer.from(asUtf8, "utf8").equals(buf);
  const visibleUtf8 = utf8Valid ? escapeCtl(asUtf8) : null;
  return {
    bytes: buf.length,
    sha256: crypto.createHash("sha256").update(buf).digest("hex").toUpperCase(),
    lf,
    crlf,
    endsLF,
    hex,
    visibleLatin1,
    utf8Valid,
    visibleUtf8,
    first16Hex: hex.slice(0, 32),
    last16Hex: hex.length >= 32 ? hex.slice(-32) : hex,
  };
}

// ---------------------------------------------------------------- 采集
const t0 = Date.now();
const r = spawnSync(binPath, args.rest, {
  cwd,
  encoding: null, // ⇒ stdout/stderr 为 Buffer，绝不解码
  timeout: timeoutMs,
  windowsHide: true,
  maxBuffer: 64 * 1024 * 1024,
});
const elapsedMs = Date.now() - t0;

if (r.error) {
  console.error(`spawn error: ${r.error.message}`);
  process.exit(2);
}

const outBuf = Buffer.isBuffer(r.stdout) ? r.stdout : Buffer.alloc(0);
const errBuf = Buffer.isBuffer(r.stderr) ? r.stderr : Buffer.alloc(0);

const pOut = inspect(outBuf);
const pErr = inspect(errBuf);
if (pOut.length || pErr.length) {
  console.error("=== 自检失败：拒绝写入记录，必须重采（不许转换回来）===");
  for (const p of pOut) console.error(`  stdout: ${p}`);
  for (const p of pErr) console.error(`  stderr: ${p}`);
  process.exit(2);
}

const prefix = path.join(outDir, `${args.id}.${args.side}`);
fs.writeFileSync(`${prefix}.out.bin`, outBuf);
fs.writeFileSync(`${prefix}.err.bin`, errBuf);

const record = {
  probe_id: args.id,
  side: args.side,
  label: args.label || null,
  bin_path: binPath,
  cmd_argv: args.rest,
  cwd,
  exit_code: r.status,
  signal: r.signal || null,
  elapsed_ms: elapsedMs,
  stdout: stats(outBuf),
  stderr: stats(errBuf),
  files: {
    out_bin: `${prefix}.out.bin`,
    err_bin: `${prefix}.err.bin`,
  },
  judgement: null, // 判定列留空：本脚本只采集，不下结论
};
fs.writeFileSync(`${prefix}.json`, JSON.stringify(record, null, 2), "utf8");

console.log(JSON.stringify(record, null, 2));

#!/usr/bin/env node
/**
 * 带 stdin 的原始字节采集器（TL-L5-ERR-STDERR-DOUBLE-WRITE 的 REPL 格专用）。
 * 与 capture_bytes.cjs 的唯一差别：把 --stdin-file 的字节原样喂给子进程 stdin（encoding:null 全程）。
 *
 * 用法：
 *   node tools/analysis/capture_stdin_bytes.cjs --id Q1_E7_REPL --side TL \
 *     --label index-overrun-2A1078CE --bin "target\artifacts\...exe" \
 *     --stdin-file "docs\review\...\probes\repl_script.txt" \
 *     --cwd "..." --outdir "..." --timeout 60
 *
 * 自检与 capture_bytes.cjs 完全一致（C1 BOM / C2 0x00 / C3 奇数位全 0x00），命中即 exit 2 拒写。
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
      out[k2(a)] = argv[i + 1];
      i += 2;
      continue;
    }
    i += 1;
  }
  return out;
}
function k2(a) {
  return a.slice(2);
}

const args = parseArgs(process.argv.slice(2));
for (const k of ["id", "side", "bin", "outdir", "stdin-file"]) {
  if (!args[k]) {
    console.error(`missing --${k}`);
    process.exit(2);
  }
}
const binPath = path.resolve(args.bin);
const cwd = args.cwd ? path.resolve(args.cwd) : process.cwd();
const outDir = path.resolve(args.outdir);
const stdinBuf = fs.readFileSync(path.resolve(args["stdin-file"]));
if (!fs.existsSync(binPath)) {
  console.error(`bin not found: ${binPath}`);
  process.exit(2);
}
fs.mkdirSync(outDir, { recursive: true });
const prefix = path.join(outDir, `${args.id}.${args.side}`);
for (const ext of [".out.bin", ".err.bin", ".json"]) {
  if (fs.existsSync(`${prefix}${ext}`)) {
    console.error(`REFUSE OVERWRITE: ${prefix}${ext}`);
    process.exit(2);
  }
}

function inspect(buf) {
  const problems = [];
  if (buf.length >= 2) {
    const b0 = buf[0];
    const b1 = buf[1];
    if ((b0 === 0xff && b1 === 0xfe) || (b0 === 0xfe && b1 === 0xff)) problems.push("C1 UTF-16 BOM at offset 0");
  }
  let zeros = 0;
  for (let i = 0; i < buf.length; i++) if (buf[i] === 0x00) zeros++;
  if (zeros > 0) problems.push(`C2 found ${zeros} 0x00 byte(s)`);
  if (buf.length > 0 && buf.length % 2 === 0) {
    let oddAllZero = true;
    for (let i = 1; i < buf.length; i += 2) if (buf[i] !== 0x00) { oddAllZero = false; break; }
    if (oddAllZero) problems.push("C3 every odd byte 0x00 — UTF-16LE leak");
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
  const esc = (s) => s.replace(/\r/g, "\\r").replace(/\n/g, "\\n").replace(/[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]/g, (c) => "\\x" + c.charCodeAt(0).toString(16).padStart(2, "0"));
  const asUtf8 = buf.toString("utf8");
  const utf8Valid = Buffer.from(asUtf8, "utf8").equals(buf);
  return {
    bytes: buf.length,
    sha256: crypto.createHash("sha256").update(buf).digest("hex").toUpperCase(),
    lf,
    crlf,
    endsLF: buf.length > 0 && buf[buf.length - 1] === 0x0a,
    hex: buf.toString("hex").toUpperCase(),
    utf8Valid,
    visibleUtf8: utf8Valid ? esc(asUtf8) : null,
    visibleLatin1: esc(buf.toString("latin1")),
  };
}

const t0 = Date.now();
const r = spawnSync(binPath, args.rest, {
  cwd,
  input: stdinBuf,
  encoding: null,
  timeout: Number(args.timeout || 60) * 1000,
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
  console.error("=== 自检失败：拒绝写入记录 ===");
  for (const p of pOut) console.error(`  stdout: ${p}`);
  for (const p of pErr) console.error(`  stderr: ${p}`);
  process.exit(2);
}
fs.writeFileSync(`${prefix}.out.bin`, outBuf);
fs.writeFileSync(`${prefix}.err.bin`, errBuf);
const record = {
  probe_id: args.id,
  side: args.side,
  label: args.label || null,
  bin_path: binPath,
  cmd_argv: args.rest,
  stdin_file: path.resolve(args["stdin-file"]),
  stdin_bytes: stdinBuf.length,
  stdin_visible: stats(stdinBuf).visibleUtf8 || stats(stdinBuf).visibleLatin1,
  cwd,
  exit_code: r.status,
  signal: r.signal || null,
  elapsed_ms: elapsedMs,
  stdout: stats(outBuf),
  stderr: stats(errBuf),
  files: { out_bin: `${prefix}.out.bin`, err_bin: `${prefix}.err.bin` },
  judgement: null,
};
fs.writeFileSync(`${prefix}.json`, JSON.stringify(record, null, 2), "utf8");
console.log(JSON.stringify({ id: record.probe_id, exit: record.exit_code, out: record.stdout.bytes, err: record.stderr.bytes, err_sha: record.stderr.sha256 }, null, 2));

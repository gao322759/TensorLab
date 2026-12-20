#!/usr/bin/env node
/**
 * TL-PREMISE-AUDIT 采集器（**只采集，不判定**）。
 *
 * 纪律（本文件硬编码，不许绕过）：
 *   - 证据文件同名即拒绝（exit 2），**绝不覆盖**已有证据；
 *   - stdout/stderr 走 spawnSync(encoding:null) 取 Buffer 原样落盘，不经任何文本解码；
 *   - 自检：UTF-16 BOM（FF FE / FE FF）、任何 0x00、奇数位全 0x00 ⇒ exit 2，必须重采不许"转回来"；
 *   - 每个格子记录被测 exe 的 bytes + sha256（按 exe 路径缓存，避免重复读 180 MB）。
 *
 * 用法：
 *   node tools/analysis/premise_audit_run.cjs tools/analysis/premise_audit_manifest.cjs [--only=PA_I1,PA_CM1]
 */
const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");
const { spawnSync } = require("node:child_process");

const manifestPath = process.argv[2];
if (!manifestPath) {
  console.error("usage: node premise_audit_run.cjs <manifest.cjs> [--only=id1,id2]");
  process.exit(2);
}
const manifest = require(path.resolve(manifestPath));
const onlyArg = process.argv.slice(3).find((a) => a.startsWith("--only="));
const only = onlyArg ? new Set(onlyArg.slice("--only=".length).split(",").filter(Boolean)) : null;

const outDir = path.resolve(manifest.outdir);
fs.mkdirSync(outDir, { recursive: true });

const binCache = new Map();
function binInfo(p) {
  if (!binCache.has(p)) {
    const buf = fs.readFileSync(p);
    binCache.set(p, { bytes: buf.length, sha256: crypto.createHash("sha256").update(buf).digest("hex").toUpperCase() });
  }
  return binCache.get(p);
}
const sha = (b) => crypto.createHash("sha256").update(b).digest("hex").toUpperCase();
const countLF = (b) => {
  let n = 0;
  for (const byte of b) if (byte === 0x0a) n += 1;
  return n;
};
const countCRLF = (b) => {
  let n = 0;
  for (let i = 0; i + 1 < b.length; i += 1) if (b[i] === 0x0d && b[i + 1] === 0x0a) n += 1;
  return n;
};

function selfCheck(name, buf) {
  const problems = [];
  if (buf.length >= 2) {
    const b0 = buf[0];
    const b1 = buf[1];
    if ((b0 === 0xff && b1 === 0xfe) || (b0 === 0xfe && b1 === 0xff)) problems.push("C1_utf16_bom");
  }
  for (let i = 0; i < buf.length; i += 1) {
    if (buf[i] === 0x00) {
      problems.push(`C2_nul_at_${i}`);
      break;
    }
  }
  if (buf.length > 0 && buf.length % 2 === 0) {
    let allOddZero = true;
    for (let i = 1; i < buf.length; i += 2) {
      if (buf[i] !== 0x00) {
        allOddZero = false;
        break;
      }
    }
    if (allOddZero) problems.push("C3_odd_bytes_all_nul");
  }
  return problems.length ? { stream: name, problems } : null;
}

function describe(name, buf) {
  return {
    stream: name,
    bytes: buf.length,
    sha256: sha(buf),
    LF: countLF(buf),
    CRLF: countCRLF(buf),
    endsWithLF: buf.length > 0 && buf[buf.length - 1] === 0x0a,
    lines_kjB: buf.length === 0 ? 0 : countLF(buf) + (buf[buf.length - 1] === 0x0a ? 0 : 1),
    utf8_valid: Buffer.from(buf.toString("utf8"), "utf8").equals(buf),
    text: buf.toString("utf8"),
  };
}

const summary = [];
let failures = 0;

for (const cell of manifest.cells) {
  if (only && !only.has(cell.id)) continue;
  const bin = path.resolve(cell.bin);
  const cwd = path.resolve(cell.cwd || manifest.cwd);
  if (!fs.existsSync(bin)) {
    console.error(`MISSING BIN for ${cell.id}: ${bin}`);
    failures += 1;
    continue;
  }
  const files = [`${cell.id}.out.bin`, `${cell.id}.err.bin`, `${cell.id}.json`].map((f) => path.join(outDir, f));
  const existing = files.find((f) => fs.existsSync(f));
  if (existing) {
    console.error(`REFUSE OVERWRITE: ${existing}`);
    process.exit(2);
  }
  const t0 = Date.now();
  const r = spawnSync(bin, cell.argv, {
    cwd,
    encoding: null,
    timeout: (cell.timeoutSec || 120) * 1000,
    windowsHide: true,
    maxBuffer: 64 * 1024 * 1024,
  });
  const wallMs = Date.now() - t0;
  const out = r.stdout || Buffer.alloc(0);
  const err = r.stderr || Buffer.alloc(0);
  const selfchecks = [selfCheck("stdout", out), selfCheck("stderr", err)].filter(Boolean);
  if (selfchecks.length) {
    console.error(`SELFCHECK FAILED for ${cell.id}: ${JSON.stringify(selfchecks)}  (must re-capture, never convert back)`);
    failures += 1;
    continue;
  }
  fs.writeFileSync(files[0], out);
  fs.writeFileSync(files[1], err);
  const info = binInfo(bin);
  const rec = {
    id: cell.id,
    premise: cell.premise || "",
    bin: { path: bin, bytes: info.bytes, sha256: info.sha256 },
    argv: cell.argv,
    cwd,
    timeout_sec: cell.timeoutSec || 120,
    exit: r.status,
    signal: r.signal || null,
    wall_ms: wallMs,
    stdout: describe("stdout", out),
    stderr: describe("stderr", err),
    selfcheck: "passed(C1/C2/C3)",
  };
  fs.writeFileSync(files[2], JSON.stringify(rec, null, 2) + "\n", "utf8");
  summary.push({
    id: cell.id,
    exit: r.status,
    wall_ms: wallMs,
    outB: out.length,
    outSha: rec.stdout.sha256.slice(0, 12),
    errB: err.length,
    errSha: rec.stderr.sha256.slice(0, 12),
  });
  console.log(
    `${cell.id}\texit=${r.status}\twall=${wallMs}ms\tout=${out.length}B/${rec.stdout.sha256.slice(0, 12)}\terr=${err.length}B/${rec.stderr.sha256.slice(0, 12)}`
  );
}

if (summary.length) {
  const tsv = path.resolve(outDir, `${manifest.tag || "summary"}-summary-${summary.length}cells.tsv`);
  if (fs.existsSync(tsv)) {
    console.error(`REFUSE OVERWRITE: ${tsv}`);
    process.exit(2);
  }
  const lines = ["id\texit\twall_ms\tstdout_bytes\tstdout_sha12\tstderr_bytes\tstderr_sha12"];
  for (const s of summary) lines.push([s.id, s.exit, s.wall_ms, s.outB, s.outSha, s.errB, s.errSha].join("\t"));
  fs.writeFileSync(tsv, lines.join("\n") + "\n", "utf8");
  console.log(`WROTE ${tsv}`);
}
if (failures) {
  console.error(`FAILURES=${failures}`);
  process.exit(1);
}
console.log(`DONE cells=${summary.length} outdir=${outDir}`);

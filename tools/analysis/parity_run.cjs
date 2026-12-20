#!/usr/bin/env node
/**
 * 2026-12-08 parity 刷新：批量 0 参探针驱动器（**只采集，不判定性质**）。
 *
 * 口径沿用 docs/parity-base-matlab.md §1.5：
 *   每个名字 0 参调用（str2func(nm) 取句柄再调用），catch 到的 err.message
 *   以 "Undefined function:" 开头 ⇒ 仍实现不了；否则 ⇒ 函数存在（参数不足/可跑都算）。
 *
 * 分批理由：
 *   - 普通名 40 个/批（单进程），减少进程启动开销；
 *   - 高危名（0 参调用会阻塞/退出/弹窗/改环境的那批）单独 5 个/批、独立进程、自带超时；
 *   - `exit` / `quit` 各自单独一批（0 参调用会直接结束进程，同批后序记录必然丢失）。
 *   任一批缺失的记录一律单名独立进程重探，**不猜、不补**。
 *
 * 每批都走 tools/analysis/capture_bytes.cjs（Buffer 采集 + C1/C2/C3 反 UTF-16 自检），
 * 所以每个批次的 raw .bin / .json 都是可复核指纹。
 *
 * 用法：
 *   node tools/analysis/parity_run.cjs --which unimpl|spot|all [--limit N] [--tag xxx]
 */
const fs = require("node:fs");
const path = require("node:path");
const { spawnSync } = require("node:child_process");

const ROOT = "F:/软件开发/TensorLab";
const OUT = path.join(ROOT, "docs/review/2026-12-08-parity-refresh");
const PROBE_DIR = path.join(OUT, "probes");
const RAW_DIR = path.join(OUT, "raw");
const BIN = path.join(ROOT, "target/artifacts/tensorlab-verbatim-016b163e-20261208-065504.exe");
const CAPTURE = path.join(ROOT, "tools/analysis/capture_bytes.cjs");

function arg(name, dflt) {
  const i = process.argv.indexOf(`--${name}`);
  return i >= 0 && process.argv[i + 1] ? process.argv[i + 1] : dflt;
}

// 高危：0 参调用会产生进程/文件/对话框/调试等副作用的未实现名
const RISKY = new Set([
  "audioplayer", "audiorecorder", "dbcont", "dbquit", "dbstep", "dbstop", "edit", "openvar",
  "profsave", "more", "brush", "linkdata", "py", "java", "perl", "type", "gtext", "printdlg",
  "rbbox", "rotate3d", "shg", "web", "clipboard", "dragrect", "ginput", "inputdlg", "inspect",
  "listdlg", "menu", "questdlg", "uisetcolor", "waitfor", "waitforbuttonpress", "winopen",
  "exit", "quit", "keyboard", "input", "pause", "system", "unix", "dos", "delete", "save",
  "diary", "clc", "clear", "cd", "figure", "close", "print", "mex", "profile", "timerfind",
]);
const SINGLETON = new Set(["exit", "quit"]);

const data = JSON.parse(fs.readFileSync(path.join(OUT, "parity_rows.json"), "utf8"));
const rows = data.rows;

function pickUnimpl() {
  return rows.filter((r) => r.status === "未实现").map((r) => r.name);
}
function pickSpot(limit) {
  // 已覆盖列（内核命令 + toolbox-m + 两者都有）确定性系统抽样
  const covered = rows.filter((r) => r.status !== "未实现").map((r) => r.name);
  covered.sort((a, b) => (a < b ? -1 : a > b ? 1 : 0));
  const n = limit;
  const picked = [];
  for (let i = 0; i < n; i++) {
    const idx = Math.floor((i * covered.length) / n);
    picked.push(covered[idx]);
  }
  return { picked, pool: covered.length };
}

function mkProbe(file, items) {
  const out = ["% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）"];
  for (const it of items) {
    out.push("try");
    out.push(`    h = str2func('${it.name}'); h();`);
    out.push(`    fprintf('@@${it.idx}:${it.name}\\tNOERROR\\t\\n');`);
    out.push("catch err");
    out.push(`    fprintf('@@${it.idx}:${it.name}\\tCAUGHT\\t%s\\n', err.message);`);
    out.push("end");
  }
  fs.writeFileSync(file, out.join("\n") + "\n", "utf8");
}

function runCapture(id, side, probeRel, timeoutSec) {
  const r = spawnSync(
    process.execPath,
    [
      CAPTURE,
      "--id", id,
      "--side", side,
      "--label", "parity-refresh-016b163e",
      "--bin", BIN,
      "--cwd", ROOT,
      "--outdir", RAW_DIR,
      "--timeout", String(timeoutSec),
      "--", "run", probeRel,
    ],
    { encoding: "utf8", maxBuffer: 32 * 1024 * 1024 }
  );
  let rec = null;
  try {
    rec = JSON.parse(r.stdout);
  } catch {
    rec = null;
  }
  return { exit: r.status, stderr: (r.stderr || "").slice(0, 2000), record: rec };
}

const REC_RE = /@@(\d+):([^\t\n]+)\t([A-Z]+)\t([^\n]*)/g;
function parseRecords(outBinPath) {
  if (!fs.existsSync(outBinPath)) return [];
  const buf = fs.readFileSync(outBinPath);
  const txt = buf.toString("utf8");
  const out = [];
  let m;
  REC_RE.lastIndex = 0;
  while ((m = REC_RE.exec(txt))) {
    out.push({ idx: Number(m[1]), name: m[2], verdict: m[3], msg: m[4] });
  }
  return out;
}

function classify(msg) {
  if (msg.startsWith("Undefined function:")) return "UNIMPL";
  return "EXISTS";
}

function main() {
  const which = arg("which", "all");
  const limit = Number(arg("limit", "0"));
  const tag = arg("tag", "");
  fs.mkdirSync(PROBE_DIR, { recursive: true });
  fs.mkdirSync(RAW_DIR, { recursive: true });

  const all = []; // {idx,name,group,batch}

  if (which === "unimpl" || which === "all") {
    let names = pickUnimpl();
    if (limit > 0) names = names.slice(0, limit);
    let idx = 0;
    for (const name of names) {
      all.push({
        idx: idx++,
        name,
        group: RISKY.has(name) ? "risky" : "normal",
      });
    }
  }
  if (which === "spot" || which === "all") {
    const { picked, pool } = pickSpot(Number(arg("spot", "60")));
    console.log(`# spot pool(已覆盖列) = ${pool}`);
    picked.forEach((name, i) => all.push({ idx: 900000 + i, name, group: "spot" }));
  }

  // 组批
  const batches = [];
  const singles = [];
  const normal = all.filter((x) => x.group === "normal");
  const risky = all.filter((x) => x.group === "risky");
  const spot = all.filter((x) => x.group === "spot");
  const chunk = (arr, n) => {
    const out = [];
    for (let i = 0; i < arr.length; i += n) out.push(arr.slice(i, i + n));
    return out;
  };
  chunk(normal, 40).forEach((items, i) => batches.push({ id: `U${String(i + 1).padStart(3, "0")}`, kind: "normal", timeout: 240, items }));
  const riskyRest = risky.filter((x) => !SINGLETON.has(x.name));
  chunk(riskyRest, 5).forEach((items, i) => batches.push({ id: `R${String(i + 1).padStart(3, "0")}`, kind: "risky", timeout: 90, items }));
  risky.filter((x) => SINGLETON.has(x.name)).forEach((x, i) => batches.push({ id: `Z${String(i + 1).padStart(3, "0")}`, kind: "singleton", timeout: 60, items: [x] }));
  chunk(spot, 20).forEach((items, i) => batches.push({ id: `S${String(i + 1).padStart(3, "0")}`, kind: "spot", timeout: 120, items }));

  const summary = { bin: BIN, which, tag, batches: [], records: [], missing: [], duplicates: [] };
  const seen = new Map();

  for (const b of batches) {
    const rel = path.join("docs/review/2026-12-08-parity-refresh/probes", `${b.id}.m`).replace(/\\/g, "/");
    mkProbe(path.join(PROBE_DIR, `${b.id}.m`), b.items);
    const { exit, stderr, record } = runCapture(b.id, "TL", rel, b.timeout);
    const outBin = record ? record.files.out_bin : null;
    const recs = outBin ? parseRecords(outBin) : [];
    const got = new Map(recs.map((r) => [r.idx, r]));
    for (const it of b.items) {
      if (!got.has(it.idx)) summary.missing.push({ idx: it.idx, name: it.name, batch: b.id });
      else {
        const r = got.get(it.idx);
        if (seen.has(r.idx)) summary.duplicates.push({ idx: r.idx });
        seen.set(r.idx, { idx: r.idx, name: r.name, group: it.group, batch: b.id, verdict: r.verdict, msg: r.msg, cls: classify(r.msg) });
      }
    }
    summary.batches.push({
      id: b.id,
      kind: b.kind,
      n_items: b.items.length,
      n_records: recs.length,
      exit_code: exit,
      elapsed_ms: record ? record.elapsed_ms : null,
      stdout_bytes: record ? record.stdout.bytes : null,
      stdout_sha256: record ? record.stdout.sha256 : null,
      stderr_visible: record ? record.stderr.visibleUtf8 : null,
      capture_error: record ? null : stderr,
    });
    console.log(`${b.id}\t${b.kind}\tn=${b.items.length}\trec=${recs.length}\texit=${exit}\t${record ? record.elapsed_ms + "ms" : "NO_RECORD"}`);
  }

  // 缺失记录：单名独立进程重探（不猜）
  const retry = [];
  for (const m of summary.missing) {
    const id = `X${String(m.idx).padStart(4, "0")}`;
    const rel = path.join("docs/review/2026-12-08-parity-refresh/probes", `${id}.m`).replace(/\\/g, "/");
    mkProbe(path.join(PROBE_DIR, `${id}.m`), [{ idx: m.idx, name: m.name }]);
    const { exit, record } = runCapture(id, "TL", rel, 60);
    const recs = record ? parseRecords(record.files.out_bin) : [];
    if (recs.length === 1) {
      const r = recs[0];
      seen.set(r.idx, { idx: r.idx, name: r.name, group: "retry", batch: id, verdict: r.verdict, msg: r.msg, cls: classify(r.msg) });
      retry.push({ idx: m.idx, name: m.name, ok: true, exit });
    } else {
      retry.push({ idx: m.idx, name: m.name, ok: false, exit });
    }
    console.log(`${id}\tretry\t${m.name}\t${recs.length === 1 ? "OK" : "STILL_MISSING"}\texit=${exit}`);
  }
  summary.retry = retry;
  summary.records = [...seen.values()].sort((a, b) => a.idx - b.idx);

  const outFile = path.join(OUT, `probe-results${tag ? "-" + tag : ""}.json`);
  fs.writeFileSync(outFile, JSON.stringify(summary, null, 2), "utf8");
  console.log(
    JSON.stringify(
      {
        out_file: outFile,
        records: summary.records.length,
        batches: summary.batches.length,
        missing_initial: summary.missing.length,
        still_missing: retry.filter((r) => !r.ok).length,
      },
      null,
      2
    )
  );
}

main();

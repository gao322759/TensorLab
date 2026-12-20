#!/usr/bin/env node
/**
 * TL-WARNING-EVENT-JOIN 取证驱动器（**只采集与汇总，不下结论**）。
 *
 * 职责：
 *   1) 按固定顺序调 tools/analysis/capture_bytes.cjs，采 7 probe × 3 侧（先跑 P3 验字节真伪）；
 *   2) 读回每份 JSON + .bin，输出一张**通道归属表**（哪一行在哪个流、起始绝对 offset）；
 *   3) 输出「屏蔽实现侧计时 token 后」的 sha 对照（`[VM <num> ms]` 每次运行都不同，
 *      不屏蔽就无法做跨运行字节比较；屏蔽必须显式记录，不得静默）。
 *
 * 用法：
 *   node tools/analysis/run_warning_probes.cjs                 # 全量 7×3
 *   node tools/analysis/run_warning_probes.cjs --only P3       # 只跑某个 probe
 *
 * 注意：本脚本不修改任何既有文件，只写 <outdir> 下的 .bin/.json 与一份 summary.md。
 */
const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");
const { spawnSync } = require("node:child_process");

const ROOT = "F:/软件开发/TensorLab";
const PROBE_DIR = path.join(ROOT, "docs/review/2026-12-08-warning-event-join/probes");
const OUT_DIR = path.join(ROOT, "docs/review/2026-12-08-warning-event-join/raw");
const CAPTURE = path.join(ROOT, "tools/analysis/capture_bytes.cjs");

const SIDES = [
  {
    side: "TL_PRE",
    label: "build4-3EFAC5A2",
    bin: path.join(ROOT, "target/artifacts/tensorlab-build4-preserved-20261208-053516.exe"),
    argv: (p) => ["run", p, "--timeout-ms", "60000"],
    kind: "tl",
  },
  {
    side: "TL_POST",
    label: "verbatim-016B163E",
    bin: path.join(ROOT, "target/artifacts/tensorlab-verbatim-016b163e-20261208-065504.exe"),
    argv: (p) => ["run", p, "--timeout-ms", "60000"],
    kind: "tl",
  },
  {
    side: "ML",
    label: "matlab-r2026a",
    bin: "D:/Program Files/MATLAB/R2026a/bin/win64/MATLAB.exe",
    argv: (p) => ["-batch", `run('${p.replaceAll("\\", "/")}')`],
    kind: "ml",
  },
];

const PROBES = ["P3", "P1", "P2", "P4", "P5", "P6", "P7"]; // P3 先跑（验字节真伪）
const onlyIdx = process.argv.indexOf("--only");
const only = onlyIdx > 0 ? process.argv[onlyIdx + 1] : null;
const probeList = only ? PROBES.filter((p) => p === only) : PROBES;

fs.mkdirSync(OUT_DIR, { recursive: true });

function runOne(probe, s) {
  const probePath = path.join(PROBE_DIR, `${probe}.m`);
  const args = [
    CAPTURE,
    "--id", probe,
    "--side", s.side,
    "--label", s.label,
    "--bin", s.bin,
    "--cwd", ROOT.replaceAll("/", "\\"),
    "--outdir", OUT_DIR,
    "--timeout", s.kind === "ml" ? "300" : "120",
    "--",
    ...s.argv(probePath),
  ];
  const r = spawnSync(process.execPath, args, { encoding: "utf8", timeout: s.kind === "ml" ? 320000 : 140000 });
  if (r.status !== 0) {
    return { ok: false, code: r.status, stderr: (r.stderr || "").trim(), stdout: (r.stdout || "").trim() };
  }
  const recPath = path.join(OUT_DIR, `${probe}.${s.side}.json`);
  const rec = JSON.parse(fs.readFileSync(recPath, "utf8"));
  return { ok: true, rec };
}

// ---------------------------------------------------------------- 分析工具
const TOKENS = ["a=1", "b=2", "c=3", "Warning:", "WARNING:", "\u8b66\u544a", "[VM", "x"];

function occurrences(buf, token, enc) {
  const needle = Buffer.from(token, enc);
  const hits = [];
  let i = buf.indexOf(needle);
  while (i >= 0) {
    hits.push(i);
    i = buf.indexOf(needle, i + 1);
  }
  return hits;
}

/** 屏蔽实现侧计时 token：`[VM 26.0 ms]` -> `[VM <N> ms]`（显式记录是否发生屏蔽） */
function maskTiming(buf) {
  const s = buf.toString("latin1");
  const masked = s.replace(/\[VM \d+(?:\.\d+)? ms\]/g, "[VM <N> ms]");
  return { text: masked, changed: masked !== s };
}

const sha = (b) => crypto.createHash("sha256").update(b).digest("hex").toUpperCase();

// ---------------------------------------------------------------- 采集
const records = [];
const failures = [];
for (const probe of probeList) {
  for (const s of SIDES) {
    process.stdout.write(`[${probe}/${s.side}] `);
    const res = runOne(probe, s);
    if (!res.ok) {
      console.log(`FAILED status=${res.code} ${res.stderr.slice(0, 300)}`);
      failures.push({ probe, side: s.side, status: res.code, stderr: res.stderr });
      continue;
    }
    const outBuf = fs.readFileSync(path.join(OUT_DIR, `${probe}.${s.side}.out.bin`));
    const errBuf = fs.readFileSync(path.join(OUT_DIR, `${probe}.${s.side}.err.bin`));
    records.push({ probe, side: s.side, rec: res.rec, outBuf, errBuf });
    console.log(`exit=${res.rec.exit_code} out=${outBuf.length}B err=${errBuf.length}B`);
  }
}

if (failures.length) {
  console.log("\n=== 采集失败，后续汇总不计入失败项 ===");
  for (const f of failures) console.log(`  ${f.probe}/${f.side} status=${f.status} ${f.stderr.slice(0, 200)}`);
}

// ---------------------------------------------------------------- 汇总输出
const lines = [];
const push = (s = "") => {
  lines.push(s);
  console.log(s);
};

push("# 通道归属表（绝对 offset 为流内 0-based 字节偏移；grep 视图仅辅助，hex 为权威）");
push("");
push("| probe | side | exit | 流 | bytes | LF | CRLF | endsLF | masked_sha256 | sha256 |");
push("|---|---|---:|---|---:|---:|---:|---|---|---|---|");

for (const r of records) {
  for (const [name, buf] of [["stdout", r.outBuf], ["stderr", r.errBuf]]) {
    const m = maskTiming(buf);
    let lf = 0;
    let crlf = 0;
    for (let i = 0; i < buf.length; i++) {
      if (buf[i] === 0x0a) lf++;
      if (buf[i] === 0x0d && buf[i + 1] === 0x0a) crlf++;
    }
    push(
      `| ${r.probe} | ${r.side} | ${r.rec.exit_code} | ${name} | ${buf.length} | ${lf} | ${crlf} | ${
        buf.length && buf[buf.length - 1] === 0x0a ? "Y" : "N"
      } | ${m.changed ? sha(Buffer.from(m.text, "latin1")) : "（未发生屏蔽）"} | ${sha(buf)} |`,
    );
  }
}

push("");
push("## 逐 token 落位（流 + 起始绝对 offset，多命中逐个列）");
push("");
push("| probe | side | token | 命中位置 |");
push("|---|---|---|---|");

for (const r of records) {
  for (const tok of TOKENS) {
    const places = [];
    for (const [name, buf] of [["stdout", r.outBuf], ["stderr", r.errBuf]]) {
      // 中文 token 按 UTF-8 找；ASCII token 两种编码等价
      for (const off of occurrences(buf, tok, "utf8")) places.push(`${name}@${off}`);
    }
    if (places.length) push(`| ${r.probe} | ${r.side} | \`${tok}\` | ${places.join(", ")} |`);
  }
}

push("");
push("## 原始字节（latin1 视图，控制字符已转义；MATLAB 侧汉字见 utf8 视图）");
push("");
push("| probe | side | 流 | visible |");
push("|---|---|---|---|");
for (const r of records) {
  for (const [name, st] of [["stdout", r.rec.stdout], ["stderr", r.rec.stderr]]) {
    const view = st.utf8Valid && st.visibleUtf8 !== null ? st.visibleUtf8 : st.visibleLatin1;
    push(`| ${r.probe} | ${r.side} | ${name} | \`${view.replace(/\|/g, "\\|")}\` |`);
  }
}

push("");
push(`## 计时 token 屏蔽情况：${records.some((r) => maskTiming(r.errBuf).changed || maskTiming(r.outBuf).changed) ? "**已发生屏蔽**（`[VM <num> ms]` 每次运行不同，跨运行比 sha 必须用 masked_sha256）" : "本批未检出计时 token"}`);

fs.writeFileSync(path.join(OUT_DIR, "summary.md"), lines.join("\n") + "\n", "utf8");
console.log(`\nsummary -> ${path.join(OUT_DIR, "summary.md")}`);
if (failures.length) process.exit(3);

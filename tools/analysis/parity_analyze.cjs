#!/usr/bin/env node
/**
 * 2026-12-08 parity 刷新：把探针记录与 §四 明细对账（**只做机械核对 + 分类，不裁定性质**）。
 *
 * 分类（口径见 docs/parity-base-matlab.md §1.5）：
 *   UNIMPL    err.message 以 "Undefined function:" 开头 ⇒ 仍实现不了
 *   EXISTS    其它任何消息（参数不足 / 类型不符 / 0 参可跑）⇒ 函数存在
 *   AMBIG     消息形态可疑（含 not implemented / unsupported / unimplemented / Undefined variable 等）⇒ 不可判
 *   MISSING   探针没拿到该名字的记录（进程被杀/崩溃/退出）⇒ 不可判
 *
 * 用法：
 *   node tools/analysis/parity_analyze.cjs --results <probe-results.json> --mode unimpl|spot
 */
const fs = require("node:fs");
const path = require("node:path");

const ROOT = "F:/软件开发/TensorLab";
const OUT = path.join(ROOT, "docs/review/2026-12-08-parity-refresh");

function arg(name, dflt) {
  const i = process.argv.indexOf(`--${name}`);
  return i >= 0 && process.argv[i + 1] ? process.argv[i + 1] : dflt;
}

const resultsPath = path.resolve(arg("results", path.join(OUT, "probe-results-full.json")));
const mode = arg("mode", "unimpl");

const data = JSON.parse(fs.readFileSync(path.join(OUT, "parity_rows.json"), "utf8"));
const rows = data.rows;
const kernel = JSON.parse(fs.readFileSync(path.join(OUT, "kernel_index.json"), "utf8")).index;
const probe = JSON.parse(fs.readFileSync(resultsPath, "utf8"));

// toolbox 自写 m 函数名索引（文件名即函数名，MATLAB 规则）
const toolboxNames = {};
function walkM(dir) {
  if (!fs.existsSync(dir)) return;
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) {
      if (e.name === "private" || e.name.startsWith("+") && e.name.startsWith("+sic")) continue;
      walkM(p);
    } else if (e.name.endsWith(".m")) {
      const nm = e.name.slice(0, -2);
      const rel = path.relative(ROOT, p).replace(/\\/g, "/");
      (toolboxNames[nm] = toolboxNames[nm] || []).push(rel);
    }
  }
}
walkM(path.join(ROOT, "toolbox"));

// 宿主命令注册表（crates/tl-toolbox/src/lib.rs 的 fn name()）
const hostSrc = fs.readFileSync(path.join(ROOT, "crates/tl-toolbox/src/lib.rs"), "utf8");
const hostNames = new Set();
{
  const re = /fn name\(&self\)\s*->\s*&'static str\s*\{\s*"([A-Za-z0-9_]+)"/g;
  let m;
  while ((m = re.exec(hostSrc))) hostNames.add(m[1]);
}

const AMBIG_RE = /not implemented|unsupported|unimplemented|not available|is not supported|Undefined variable|Unknown function|Invalid function/i;
const PARSE_ARTIFACT_RE = /^Could not parse function source /;

// 已落地复探的改判表：键=名字，值=依据（必须指向本轮真实跑过的探针 id，不许凭印象写）
const REVERDICTS = {
  license: {
    cls: "UNIMPL",
    basis:
      "仓库根 cwd 下消息为 `Could not parse function source`（仓库根存在 LICENSE 文本文件，Windows 大小写不敏感 ⇒ 名称解析命中该文本文件）；换到无同名文件的 cwd 复探（probes/S1.m，raw/S1_sandbox.TL.out.bin）报 `Undefined function: license` ⇒ 确为仍未实现",
  },
};

function classify(rec) {
  if (!rec) return "MISSING";
  const msg = rec.msg || "";
  if (PARSE_ARTIFACT_RE.test(msg)) return "AMBIG_PARSE";
  if (msg.startsWith("Undefined function:")) return "UNIMPL";
  if (AMBIG_RE.test(msg)) return "AMBIG";
  return "EXISTS";
}

const byIdx = new Map(probe.records.map((r) => [r.idx, r]));
const probed = probe.records.map((r) => {
  const cls0 = classify(r);
  const rv = REVERDICTS[r.name];
  return { ...r, cls0, cls: rv ? rv.cls : cls0, reverdict: rv ? rv.basis : null };
});

// 自洽检查：UNIMPL 的消息必须恰好是 "Undefined function: <name>"
// （已落地复探改判的记录另计，其原文在 reverdicted 里逐条给出，不混进自洽检查）
const unimpltMismatch = probed.filter(
  (r) => r.cls === "UNIMPL" && !r.reverdict && r.msg !== `Undefined function: ${r.name}`
);

// 消息前缀普查（供人工复核「EXISTS 是否可信」）
const prefixCensus = {};
for (const r of probed) {
  const key =
    r.cls === "UNIMPL"
      ? "Undefined function: <name>"
      : r.verdict === "NOERROR"
      ? "<NOERROR>"
      : (r.msg || "").replace(/[:'].*$/, "").slice(0, 60);
  prefixCensus[key] = (prefixCensus[key] || 0) + 1;
}

function attribute(name) {
  const k = kernel[name];
  if (k && k.length) return { kind: "内核命令", impl: `runmat-runtime-0.6.2:${k[0].file}::${name}`, basis: "内核宏注册名命中" };
  if (hostNames.has(name)) return { kind: "内核命令", impl: `crates/tl-toolbox/src/lib.rs::${name}`, basis: "宿主命令注册表命中" };
  const t = toolboxNames[name];
  if (t && t.length) return { kind: "toolbox-m", impl: `\`${t[0]}\``, basis: "toolbox/** 自写 m 文件命中" };
  return { kind: "内核命令", impl: `kernel::${name}`, basis: "运行时命中但注册宏/toolbox-m 均未定位" };
}

const report = {
  mode,
  results_file: resultsPath,
  bin: probe.bin,
  doc_baseline: data.summary,
  counts: {},
  x_names: [],
  y: [],
  z: [],
  prefix_census: prefixCensus,
  unimpl_message_mismatch: unimpltMismatch,
  spot_regressions: [],
};

if (mode === "unimpl") {
  const docUnimpl = rows.filter((r) => r.status === "未实现");
  const docNames = new Set(docUnimpl.map((r) => r.name));
  const X = probed.filter((r) => r.cls === "UNIMPL");
  const Y = probed.filter((r) => r.cls === "EXISTS");
  const Zrec = probed.filter((r) => r.cls === "AMBIG" || r.cls === "AMBIG_PARSE");
  const missingNames = docUnimpl.filter((r) => !byIdx.has(docUnimpl.indexOf(r)) && !probed.some((p) => p.name === r.name)).map((r) => r.name);
  report.counts = {
    doc_unimpl_rows: docUnimpl.length,
    probed_records: probed.length,
    X_still_unimpl: X.length,
    Y_turned_covered: Y.length,
    Z_ambiguous: Zrec.length,
    Z_missing: missingNames.length,
    reverdicted: probed.filter((r) => r.reverdict).length,
    sum_check: X.length + Y.length + Zrec.length + missingNames.length,
  };
  report.reverdicted = probed
    .filter((r) => r.reverdict)
    .map((r) => ({ name: r.name, cls0: r.cls0, cls_after_rerun: r.cls, raw_msg: r.msg, basis: r.reverdict }));
  report.x_names = X.map((r) => r.name);
  report.y = Y.map((r) => {
    const a = attribute(r.name);
    return { name: r.name, msg: r.msg, verdict: r.verdict, ...a, doc_category: (rows.find((x) => x.name === r.name) || {}).category || null };
  }).sort((a, b) => (a.name < b.name ? -1 : 1));
  report.z = [
    ...Zrec.map((r) => ({ name: r.name, why: "AMBIG", msg: r.msg })),
    ...missingNames.map((n) => ({ name: n, why: "MISSING", msg: null })),
  ];
  report.spot_regressions = [];

  // 重算分布（§三 口径）：以 §四 明细为底，把 Y 的名字状态改写后统计
  const yMap = new Map(report.y.map((y) => [y.name, y]));
  const byCat = {};
  let covered = 0;
  let unimpl = 0;
  const kernelCount = { 内核命令: 0, "toolbox-m": 0, 两者都有: 0 };
  for (const r of rows) {
    const c = (byCat[r.category] = byCat[r.category] || { total: 0, covered: 0, unimpl: 0, kernel: 0, toolboxm: 0 });
    c.total++;
    let status = r.status;
    const y = yMap.get(r.name);
    if (status === "未实现" && y) status = y.kind;
    if (status === "未实现") {
      c.unimpl++;
      unimpl++;
    } else {
      c.covered++;
      covered++;
      if (status === "内核命令") c.kernel++;
      if (status === "toolbox-m") c.toolboxm++;
      if (kernelCount[status] !== undefined) kernelCount[status]++;
    }
  }
  report.recomputed = {
    total_rows: rows.length,
    covered,
    unimpl,
    coverage_pct: Number(((covered / rows.length) * 100).toFixed(1)),
    by_kind: kernelCount,
    by_category: byCat,
  };
} else {
  // spot：对已覆盖列抽检，看是否回落
  const regress = probed.filter((r) => r.cls === "UNIMPL");
  report.counts = {
    spot_probed: probed.length,
    spot_ok: probed.filter((r) => r.cls !== "UNIMPL").length,
    spot_regressed: regress.length,
  };
  report.spot_regressions = regress.map((r) => ({ name: r.name, msg: r.msg }));
  report.spot_detail = probed.map((r) => ({ name: r.name, cls: r.cls, verdict: r.verdict, msg: r.msg }));
}

const outFile = path.join(OUT, mode === "unimpl" ? "analysis-unimpl.json" : "analysis-spot.json");
fs.writeFileSync(outFile, JSON.stringify(report, null, 2), "utf8");
console.log(
  JSON.stringify(
    {
      out: outFile,
      counts: report.counts,
      prefix_census: report.prefix_census,
      unimpl_message_mismatch: report.unimpl_message_mismatch.length,
      sample_y: (report.y || []).slice(0, 15),
      recomputed: report.recomputed
        ? {
            covered: report.recomputed.covered,
            unimpl: report.recomputed.unimpl,
            coverage_pct: report.recomputed.coverage_pct,
            by_kind: report.recomputed.by_kind,
          }
        : null,
    },
    null,
    2
  )
);

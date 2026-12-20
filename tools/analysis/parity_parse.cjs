#!/usr/bin/env node
/**
 * 解析 docs/parity-base-matlab.md §四 逐函数比较表，产出机器可读明细（**只读，不判定**）。
 *
 * 为什么要单独解析：
 *   12-06 快照的 2214 行是 §二/§三/§四 的唯一权威口径。要做 2026-12-08 刷新，
 *   必须先确认「解析出来的行数/状态计数」与文档 §二 自报的 1186/1028/53.6% 完全一致，
 *   否则后面任何"重探结果"都没有可比基线。
 *
 * 用法：node tools/analysis/parity_parse.cjs [--doc <path>] [--out <json>]
 * 产出：<out>（默认 docs/review/2026-12-08-parity-refresh/parity_rows.json）
 */
const fs = require("node:fs");
const path = require("node:path");

const ROOT = "F:/软件开发/TensorLab";

function arg(name, dflt) {
  const i = process.argv.indexOf(`--${name}`);
  return i >= 0 && process.argv[i + 1] ? process.argv[i + 1] : dflt;
}

const docPath = path.resolve(arg("doc", path.join(ROOT, "docs/parity-base-matlab.md")));
const outPath = path.resolve(arg("out", path.join(ROOT, "docs/review/2026-12-08-parity-refresh/parity_rows.json")));

const text = fs.readFileSync(docPath, "utf8");
const lines = text.split("\n");

// 1) 定位 §四 的起止行（1-based）
let h4 = -1;
let h5 = -1;
for (let i = 0; i < lines.length; i++) {
  if (h4 < 0 && /^## 四、/.test(lines[i])) h4 = i + 1;
  else if (h4 > 0 && /^## 五、/.test(lines[i])) {
    h5 = i + 1;
    break;
  }
}
if (h4 < 0 || h5 < 0) {
  console.error("cannot locate §四 / §五 headings");
  process.exit(2);
}

const STATUSES = new Set(["内核命令", "toolbox-m", "两者都有", "未实现"]);
const rows = [];
const malformed = [];
for (let ln = h4 + 1; ln < h5; ln++) {
  const raw = lines[ln - 1];
  if (!raw.startsWith("|")) continue;
  if (/^\|\s*-+/.test(raw)) continue; // 分隔行
  const cells = raw.split("|").slice(1, -1).map((s) => s.trim());
  if (cells.length < 5) continue;
  const [nameCell, catCell, statusCell, implCell, ...rest] = cells;
  const m = /^`([^`]+)`$/.exec(nameCell);
  if (!m) {
    // 表头（"MATLAB 函数"）不算畸形
    if (nameCell !== "MATLAB 函数") malformed.push({ ln, raw });
    continue;
  }
  const status = statusCell;
  if (!STATUSES.has(status)) malformed.push({ ln, raw, reason: `unknown status: ${status}` });
  rows.push({
    ln,
    name: m[1],
    category: catCell,
    status,
    impl: implCell,
    note: rest.join(" | "),
  });
}

// 2) 计数
const byStatus = {};
for (const r of rows) byStatus[r.status] = (byStatus[r.status] || 0) + 1;
const covered = (byStatus["内核命令"] || 0) + (byStatus["toolbox-m"] || 0) + (byStatus["两者都有"] || 0);
const unimplemented = byStatus["未实现"] || 0;
const total = rows.length;

// 3) 子目录分布（§三 口径：按 分类 列聚合）
const byCat = {};
for (const r of rows) {
  const c = (byCat[r.category] = byCat[r.category] || { total: 0, covered: 0, unimpl: 0, kernel: 0, toolboxm: 0 });
  c.total++;
  if (r.status === "未实现") c.unimpl++;
  else c.covered++;
  if (r.status === "内核命令") c.kernel++;
  if (r.status === "toolbox-m") c.toolboxm++;
}

// 4) 唯一名 / 重名
const nameCount = {};
for (const r of rows) nameCount[r.name] = (nameCount[r.name] || 0) + 1;
const dups = Object.entries(nameCount).filter(([, n]) => n > 1);

const summary = {
  doc_path: docPath,
  doc_bytes: fs.statSync(docPath).size,
  doc_mtime: fs.statSync(docPath).mtime.toISOString(),
  section4: { start_line: h4, end_line_exclusive: h5, data_rows: total },
  by_status: byStatus,
  covered,
  unimplemented,
  coverage_pct: Number(((covered / total) * 100).toFixed(1)),
  unique_names: Object.keys(nameCount).length,
  duplicate_names: dups,
  malformed_rows: malformed,
  category_count: Object.keys(byCat).length,
};

fs.mkdirSync(path.dirname(outPath), { recursive: true });
fs.writeFileSync(outPath, JSON.stringify({ summary, by_category: byCat, rows }, null, 2), "utf8");

console.log(JSON.stringify(summary, null, 2));

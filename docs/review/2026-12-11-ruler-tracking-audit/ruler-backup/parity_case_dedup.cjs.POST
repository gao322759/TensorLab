#!/usr/bin/env node
/**
 * 追查 2214 vs 2213 的那个差 1（只读）：
 *   口径 A = 大小写**敏感**的字符串唯一名
 *   口径 B = MATLAB 语义（函数名**大小写不敏感**）的唯一函数名
 *   【订正 2026-12-11T04:50 platform-eng，只改注释、不改逻辑】：上面「MATLAB 语义（函数名大小写不敏感）」这一前提**已被实测推翻**。R2026a 语言层**完全大小写敏感**（「MATLAB 能跑、TL 报错」= 0/30），TL 当前是「敏感 + 6 名豁免（zeros/abs/gather/full/struct/feval）」，方向是 TL 多收；证据 docs/review/2026-12-11-case-exempt6-impact/EXEMPT6-IMPACT-R1.md（§1 事实基线、§7.1 A1）。原句按 R8 逐字保留，勿再据此认定「MATLAB 不敏感」。
 * 并列出所有「小写后同名」的行组（>1 行即一处在 B 口径下被重复计数的函数）。
 */
const fs = require("node:fs");
const path = require("node:path");
const ROOT = "F:/软件开发/TensorLab";
const docPath = path.join(ROOT, "docs/parity-base-matlab.md");

const lines = fs.readFileSync(docPath, "utf8").split("\n").map((l) => (l.endsWith("\r") ? l.slice(0, -1) : l));

let h4 = -1;
let h5 = -1;
for (let i = 0; i < lines.length; i++) {
  if (h4 < 0 && /^## 四、/.test(lines[i])) h4 = i + 1;
  else if (h4 > 0 && /^## 五、/.test(lines[i])) {
    h5 = i + 1;
    break;
  }
}

const rows = [];
for (let ln = h4 + 1; ln < h5; ln++) {
  const raw = lines[ln - 1];
  if (!raw.startsWith("|")) continue;
  if (/^\|\s*-+/.test(raw)) continue;
  const cells = raw.split("|").slice(1, -1).map((s) => s.trim());
  if (cells.length < 5) continue;
  const m = /^`([^`]+)`$/.exec(cells[0]);
  if (!m) continue;
  rows.push({ ln, name: m[1], category: cells[1], status: cells[2], impl: cells[3], note: cells.slice(4).join(" | "), raw });
}

const exact = new Map();
for (const r of rows) exact.set(r.name, (exact.get(r.name) || 0) + 1);
const lower = new Map();
for (const r of rows) {
  const k = r.name.toLowerCase();
  if (!lower.has(k)) lower.set(k, []);
  lower.get(k).push(r);
}
const dupGroups = [...lower.entries()].filter(([, v]) => v.length > 1);

const exactDup = [...exact.entries()].filter(([, n]) => n > 1);

// 未实现在两种口径下的计数
const unimplRows = rows.filter((r) => r.status === "未实现");
const unimplLower = new Set(unimplRows.map((r) => r.name.toLowerCase()));

const out = {
  doc: docPath,
  section4_data_rows: rows.length,
  caliber_A_case_sensitive_unique_names: exact.size,
  caliber_A_exact_duplicate_names: exactDup,
  caliber_B_case_insensitive_unique_names: lower.size,
  caliber_B_duplicate_groups: dupGroups.map(([k, v]) => ({
    lower_key: k,
    rows: v.map((r) => ({ ln: r.ln, name: r.name, category: r.category, status: r.status, impl: r.impl, note: r.note })),
    raw_lines: v.map((r) => r.raw),
  })),
  unimpl_rows: unimplRows.length,
  unimpl_unique_lower: unimplLower.size,
  diff_rows: rows.length - lower.size,
};
console.log(JSON.stringify(out, null, 2));

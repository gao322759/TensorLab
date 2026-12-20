// 对比 ML_C2D_SS_TRUTH_v2 与 TL_C2D_SS_TRUTH_v2：逐块逐字段、逐元素比数值。
// 判定：元素级 |a-b| <= max(1e-10, 1e-9*|a|) 记 MATCH，否则记 DIFF 并记录最大偏差。
const fs = require("node:fs");
const path = require("node:path");

const RAW = process.argv[2];
const mlPath = path.join(RAW, "ML_C2D_SS_TRUTH_v2.out.txt");
const tlPath = path.join(RAW, "TL_C2D_SS_TRUTH_v2.out.txt");
const outPath = path.join(RAW, "C2D_SS_COMPARE.tsv");

const numRe = /-?(?:\d+\.\d*|\.\d+|\d+)(?:[eE][+-]?\d+)?/g;

function parse(file) {
  const lines = fs.readFileSync(file, "utf8").split(/\r?\n/);
  const blocks = [];      // [{label, sizes, fields:{A:[..],...}, raw:{}}]
  let cur = null;
  for (const line of lines) {
    if (!line.trim()) continue;
    if (line.startsWith("[VM")) continue;
    const header = line.match(/^(\S+)\s+(.*)$/);
    if (header && !line.startsWith("  ") && /^[A-Z0-9_]+$/.test(header[1])) {
      cur = { label: header[1], sizes: {}, fields: {}, line: line };
      const sz = header[1];
      // sizeA=[1 1] 之类
      const sizeRe = /size([ABCD])=(\[[^\]]*\])/g;
      let m;
      while ((m = sizeRe.exec(line)) !== null) cur.sizes[m[1]] = m[2].replace(/\s+/g, " ");
      const tsRe = / Ts=([-0-9.eE+]+)/;
      const tm = line.match(tsRe);
      if (tm) cur.sizes.Ts = tm[1];
      blocks.push(cur);
      continue;
    }
    const fm = line.match(/^\s{2}([ABCD])=(.*)$/);
    if (fm && cur) {
      const vals = (fm[2].match(numRe) || []).map(Number);
      cur.fields[fm[1]] = { vals: vals, raw: fm[2] };
      continue;
    }
    const tfn = line.match(/^(TF\d_FOH) num=(.*) den=(.*) Ts=(.*)$/);
    if (tfn) {
      cur = { label: tfn[1], sizes: { Ts: tfn[4] }, fields: {}, line: line };
      cur.fields.num = { vals: (tfn[2].match(numRe) || []).map(Number), raw: tfn[2] };
      cur.fields.den = { vals: (tfn[3].match(numRe) || []).map(Number), raw: tfn[3] };
      blocks.push(cur);
      continue;
    }
    const emp = line.match(/^(EMPTY_SS\S*) (.*)$/);
    if (emp) {
      cur = { label: emp[1], sizes: {}, fields: {}, line: line, note: emp[2] };
      blocks.push(cur);
    }
  }
  return blocks;
}

const ml = parse(mlPath);
const tl = parse(tlPath);
const rows = [];
const mlByLabel = new Map();
for (const b of ml) mlByLabel.set(b.label, b);

let cells = 0, matched = 0, diffs = 0;
const allLabels = [];
for (const b of ml) if (!allLabels.includes(b.label)) allLabels.push(b.label);
for (const b of tl) if (!allLabels.includes(b.label)) allLabels.push(b.label);

function close(a, b) {
  const tol = Math.max(1e-10, 1e-9 * Math.abs(a));
  return Math.abs(a - b) <= tol;
}

for (const label of allLabels) {
  const a = mlByLabel.get(label);
  const b = (() => { for (const t of tl) if (t.label === label) return t; return null; })();
  if (!a || !b) {
    rows.push([label, "BLOCK", "", "", "", a ? "MISSING_IN_TL" : "MISSING_IN_ML"]);
    diffs++;
    continue;
  }
  // 尺寸
  for (const k of Object.keys(a.sizes)) {
    const ok = String(a.sizes[k]).replace(/\s+/g, "") === String(b.sizes[k] || "").replace(/\s+/g, "");
    rows.push([label, "size:" + k, a.sizes[k], b.sizes[k] || "", "", ok ? "MATCH" : "DIFF"]);
    cells++;
    if (ok) matched++; else diffs++;
  }
  // 字段逐元素
  for (const f of Object.keys(a.fields)) {
    const av = a.fields[f].vals;
    const bv = b.fields[f] ? b.fields[f].vals : [];
    if (av.length !== bv.length) {
      rows.push([label, f, av.length + " elems", bv.length + " elems", "", "DIFF_LEN"]);
      cells++; diffs++;
      continue;
    }
    for (let i = 0; i < av.length; i++) {
      const ok = close(av[i], bv[i]);
      cells++;
      if (ok) matched++; else diffs++;
      rows.push([label, f + "[" + (i + 1) + "]", String(av[i]), String(bv[i]),
        Math.abs(av[i] - bv[i]).toExponential(3), ok ? "MATCH" : "DIFF"]);
    }
  }
}

const head = ["block", "field", "matlab", "tl", "abs_diff", "verdict"];
fs.writeFileSync(outPath, head.join("\t") + "\n" + rows.map((r) => r.join("\t")).join("\n") + "\n", "utf8");
console.log("cells=" + cells + " matched=" + matched + " diffs=" + diffs);
console.log("non-zero-abs-diff cells:");
for (const r of rows) {
  if (r[5] === "MATCH" && r[4] && Number(r[4]) !== 0) console.log("  " + r.join("\t"));
}
console.log("DIFF cells:");
for (const r of rows) if (r[5] !== "MATCH") console.log("  " + r.join("\t"));

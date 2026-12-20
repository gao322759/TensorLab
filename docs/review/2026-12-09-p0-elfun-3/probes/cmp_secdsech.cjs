// 探针比对：node cmp_secdsech.cjs <ML.out> <TL.out> [tag]
// 解析 <id>|<expr>|<real>|<imag>；数值按双精度重比（解析 -Inf 必须保号）
const fs = require("node:fs");
const [, , mlPath, tlPath, tag = ""] = process.argv;

function parse(file) {
  const map = new Map();
  for (const line of fs.readFileSync(file, "utf8").split(/\r?\n/)) {
    const p = line.split("|");
    if (p.length !== 4) continue;
    if (!/^[a-z]\d+$/.test(p[0])) continue;
    map.set(p[0], { expr: p[1], re: p[2].trim(), im: p[3].trim() });
  }
  return map;
}
const num = (s) => {
  if (s === "NaN") return NaN;
  if (s === "Inf" || s === "+Inf") return Infinity;
  if (s === "-Inf") return -Infinity;
  return Number(s);
};
const sameVal = (a, b) => {
  const x = num(a), y = num(b);
  if (Number.isNaN(x) && Number.isNaN(y)) return true;
  if (!Number.isFinite(x) || !Number.isFinite(y)) return Object.is(x, y);
  if (x === y) return true;
  const absDiff = Math.abs(x - y);
  const denom = Math.max(Math.abs(x), Math.abs(y));
  return absDiff <= 1e-12 * (denom === 0 ? 1 : denom);
};
const ml = parse(mlPath), tl = parse(tlPath);
const ids = [...ml.keys()];
const rows = [], diffs = [];
for (const id of ids) {
  const a = ml.get(id), b = tl.get(id);
  if (!b) { diffs.push(`MISSING_IN_TL ${id} ${a.expr}`); continue; }
  const reOk = sameVal(a.re, b.re), imOk = sameVal(a.im, b.im);
  if (reOk && imOk) continue;
  const rel = (x, y) => {
    const X = num(x), Y = num(y);
    if (!Number.isFinite(X) || !Number.isFinite(Y)) return "n/a";
    const d = Math.abs(X - Y), s = Math.max(Math.abs(X), Math.abs(Y));
    return s === 0 ? d.toExponential(2) : (d / s).toExponential(2);
  };
  diffs.push(`DIFF ${id} ${a.expr}\n  ML re=${a.re} im=${a.im}\n  TL re=${b.re} im=${b.im}\n  rel: re=${rel(a.re, b.re)} im=${rel(a.im, b.im)}`);
}
console.log(`# 比对 ${tag}  probes=${ids.length}  ML=${ml.size} TL=${tl.size}  DIFF=${diffs.length}  SAME=${ids.length - diffs.length}`);
console.log(diffs.join("\n"));

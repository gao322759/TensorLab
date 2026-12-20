// 通用比较器：node cmp2.cjs <ML文件> <TL文件>
// 值探针比 real/imag（相对 1e-9 / 绝对 1e-10，±Inf 与 NaN 严格相等）；错误探针比 ERRID。
const fs = require("node:fs");
const numRe = /-?(?:\d+\.\d*|\.\d+|\d+)(?:[eE][+-]?\d+)?|-?Inf\b|-?NaN\b/g;
const [, , mlFile, tlFile] = process.argv;

function parse(file) {
  const out = new Map();
  for (const line of fs.readFileSync(file, "utf8").split(/\r?\n/)) {
    if (line.startsWith("[VM") || line.startsWith("WHICH")) continue;
    const m = line.match(/^(\w+)\s+(.*)$/);
    if (!m) continue;
    const [, label, rest] = m;
    if (rest.startsWith("ERRID=")) out.set(label, { kind: "err", id: (rest.match(/ERRID=(\S+)/) || [, ""])[1], msg: rest.slice(rest.indexOf("MSG=") + 4) });
    else if (rest.startsWith("RE=")) out.set(label, { kind: "value", re: (rest.match(/RE=(\[[^\]]*\]|[-\w.+]+)/) || [, ""])[1], im: (rest.match(/IM=(\[[^\]]*\]|[-\w.+]+)/) || [, ""])[1] });
  }
  return out;
}
const toN = (s) => (s === "Inf" ? Infinity : s === "-Inf" ? -Infinity : s === "NaN" ? NaN : Number(s));
const close = (a, b) => {
  if (Number.isNaN(a) && Number.isNaN(b)) return true;
  if (!Number.isFinite(a) || !Number.isFinite(b)) return a === b;
  return Math.abs(a - b) <= Math.max(1e-10, 1e-9 * Math.abs(a));
};
function cmpVals(a, b) {
  const av = (a.match(numRe) || []).map(toN);
  const bv = (b.match(numRe) || []).map(toN);
  if (av.length !== bv.length) return { ok: false, why: `len ${av.length} vs ${bv.length}` };
  for (let i = 0; i < av.length; i += 1) if (!close(av[i], bv[i])) return { ok: false, why: `elem${i + 1} ${av[i]} vs ${bv[i]}` };
  return { ok: true };
}

const ml = parse(mlFile);
const tl = parse(tlFile);
const labels = [...new Set([...ml.keys(), ...tl.keys()])].sort();
let ok = 0;
const bad = [];
for (const l of labels) {
  const a = ml.get(l), b = tl.get(l);
  if (!a || !b) { bad.push([l, "missing", a ? "only ML" : "only TL"]); continue; }
  if (a.kind !== b.kind) { bad.push([l, `${a.kind} vs ${b.kind}`, `ML=${a.kind === "err" ? a.id : a.re + "|" + a.im} TL=${b.kind === "err" ? b.id : b.re + "|" + b.im}`]); continue; }
  if (a.kind === "err") { if (a.id === b.id) ok += 1; else bad.push([l, `id ${a.id} vs ${b.id}`, `MLmsg=${a.msg} | TLmsg=${b.msg}`]); continue; }
  const r1 = cmpVals(a.re, b.re), r2 = cmpVals(a.im, b.im);
  if (r1.ok && r2.ok) ok += 1;
  else bad.push([l, `${r1.ok ? "" : "RE " + r1.why} ${r2.ok ? "" : "IM " + r2.why}`.trim(), `ML=${a.re}|${a.im} TL=${b.re}|${b.im}`]);
}
console.log(`labels=${labels.length} match=${ok} mismatch=${bad.length}`);
for (const [l, why, detail] of bad) console.log(`DIFF ${l}\t${why}\t${detail}`);

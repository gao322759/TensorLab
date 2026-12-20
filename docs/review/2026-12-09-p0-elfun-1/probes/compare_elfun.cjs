// 逐行比对 ML/TL 的 elfun 探针输出：值探针比 real/imag 数值；错误探针比是否报错 + identifier。
const fs = require("node:fs");
const path = require("node:path");
const dir = "docs/review/2026-12-09-p0-elfun-1/probes";
const numRe = /-?(?:\d+\.\d*|\.\d+|\d+)(?:[eE][+-]?\d+)?/g;

function parse(file) {
  const out = new Map();
  for (const line of fs.readFileSync(file, "utf8").split(/\r?\n/)) {
    const m = line.match(/^(\w+)\s+(.*)$/);
    if (!m) continue;
    const [, label, rest] = m;
    if (rest.startsWith("ERR")) {
      const id = (rest.match(/id=(\S+)/) || [, ""])[1];
      const msg = rest.slice(rest.indexOf("msg=") + 4);
      out.set(label, { kind: "err", id, msg });
    } else if (rest.startsWith("RE=")) {
      const re = (rest.match(/RE=(\[[^\]]*\]|[-\d.eE+]+)/) || [, ""])[1];
      const im = (rest.match(/IM=(\[[^\]]*\]|[-\d.eE+]+)/) || [, ""])[1];
      out.set(label, { kind: "value", re, im });
    } else if (rest.startsWith("NO_ERROR")) {
      const re = (rest.match(/RE=(\[[^\]]*\]|[-\d.eE+]+)/) || [, ""])[1];
      const im = (rest.match(/IM=(\[[^\]]*\]|[-\d.eE+]+)/) || [, ""])[1];
      out.set(label, { kind: "value", re, im });
    }
  }
  return out;
}

const close = (a, b) => {
  if (Number.isNaN(a) && Number.isNaN(b)) return true;
  if (!Number.isFinite(a) || !Number.isFinite(b)) return a === b;
  return Math.abs(a - b) <= Math.max(1e-10, 1e-9 * Math.abs(a));
};

function cmpVals(a, b) {
  const av = (a.match(numRe) || []).map(Number);
  const bv = (b.match(numRe) || []).map(Number);
  if (av.length !== bv.length) return { ok: false, why: `len ${av.length} vs ${bv.length}` };
  for (let i = 0; i < av.length; i++) if (!close(av[i], bv[i])) return { ok: false, why: `elem${i + 1} ${av[i]} vs ${bv[i]}` };
  return { ok: true };
}

const ml = parse(path.join(dir, "ML_ELFUN_TRUTH.out.txt"));
const tl = parse(path.join(dir, "TL_ELFUN_TRUTH.out.txt"));
const labels = [...new Set([...ml.keys(), ...tl.keys()])];
let ok = 0;
const bad = [];
for (const l of labels) {
  const a = ml.get(l);
  const b = tl.get(l);
  if (!a || !b) { bad.push([l, "missing", a ? "only ML" : "only TL"]); continue; }
  if (a.kind !== b.kind) { bad.push([l, `${a.kind} vs ${b.kind}`, a.kind === "err" ? a.msg : "value"]); continue; }
  if (a.kind === "err") {
    const sameId = a.id === b.id;
    if (sameId) ok++; else bad.push([l, `id ${a.id} vs ${b.id}`, `MLmsg=${a.msg} | TLmsg=${b.msg}`]);
    continue;
  }
  const r1 = cmpVals(a.re, b.re);
  const r2 = cmpVals(a.im, b.im);
  if (r1.ok && r2.ok) ok++; else bad.push([l, `${r1.ok ? "" : "RE " + r1.why} ${r2.ok ? "" : "IM " + r2.why}`.trim(), `ML=${a.re}|${a.im} TL=${b.re}|${b.im}`]);
}
console.log(`labels=${labels.length} match=${ok} mismatch=${bad.length}`);
for (const [l, why, detail] of bad) console.log(`DIFF ${l}\t${why}\t${detail}`);

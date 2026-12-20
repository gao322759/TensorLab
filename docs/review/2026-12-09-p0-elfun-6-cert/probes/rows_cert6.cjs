// 生成逐用例三侧汇总行（真值 / 当前实现 / 抓红的变异体）
const fs = require("node:fs");
const P = "F:\\软件开发\\TensorLab\\docs\\review\\2026-12-09-p0-elfun-6-cert\\probes\\";
const nums = (s) => s.trim().replace(/^\[/, "").replace(/\]$/, "").trim().split(/\s+/).filter((x) => x).map(Number);
function parse(f) {
  const m = new Map();
  for (const l of fs.readFileSync(P + f, "utf8").split(/\r?\n/)) {
    const g = /^(\w+)\|(\w+)\|(OK|ERR)\|(.*)$/.exec(l.trim());
    if (!g) continue;
    const r = { fn: g[1], slot: g[2], kind: g[3] };
    if (g[3] === "OK") { const v = /RE=(.*?)\|IM=(.*)$/.exec(g[4]); r.re = nums(v[1]); r.im = nums(v[2]); }
    else r.id = g[4];
    m.set(g[1] + "|" + g[2], r);
  }
  return m;
}
function red(t, g) {
  if (t.kind === "ERR") return g.kind !== "ERR";
  if (g.kind === "ERR") return true;
  if (t.re.length !== g.re.length) return true;
  for (let i = 0; i < t.re.length; i++) {
    const e = Math.hypot(g.re[i] - t.re[i], g.im[i] - t.im[i]);
    const sc = Math.max(Math.abs(t.re[i]), Math.abs(t.im[i]), 1e-300);
    if (!(e <= 1e-9 || e / sc <= 1e-9)) return true;
  }
  return false;
}
const fmt = (a, b) => "[" + a.map((x, i) => String(x) + (Math.abs(b[i]) > 0 ? " + " + b[i] + "i" : "")).join("  ") + "]";

const ml = parse("ML_CERT6.txt");
const tl = parse("TL_CERT6.txt");
const muts = {};
for (const f of fs.readdirSync(P)) {
  const g = /^TL_(\w+_M\d)\.txt$/.exec(f);
  if (g) muts[g[1].toLowerCase()] = parse(f);
}
const rows = [];
for (const k of ml.keys()) {
  const t = ml.get(k), c = tl.get(k);
  const fn = k.split("|")[0];
  const cats = Object.entries(muts).filter(([id, m]) => id.replace(/_m\d+$/, "") === fn && red(t, m.get(k))).map(([id]) => id);
  rows.push([k, t.kind === "ERR" ? "ERR:" + t.id : fmt(t.re, t.im), c.kind === "ERR" ? "ERR:" + c.id : fmt(c.re, c.im), cats.join(",") || "-"].join("\t"));
}
fs.writeFileSync(P + "CASE_ROWS.txt", rows.join("\n") + "\n", "utf8");
console.log(rows.join("\n"));

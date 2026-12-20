// 生成 6 函数判别力认证的用例执行脚本（ML / TL / 变异体 三侧同一 body）
const fs = require("node:fs");
const path = require("node:path");
const ROOT = "F:\\软件开发\\TensorLab";
const OUTDIR = path.join(ROOT, "docs\\review\\2026-12-09-p0-elfun-6-cert\\probes");

const j = JSON.parse(fs.readFileSync(path.join(ROOT, "tests\\toolbox_cases\\elfun.json"), "utf8"));
const WANT = ["cot", "csc", "csch", "nthroot", "sec", "cplxpair"];

const lines = [];
lines.push("% 6 函数判别力认证：逐用例执行，输出 <fn>|<slot>|OK|RE=..|IM=.. 或 <fn>|<slot>|ERR|<identifier>");
lines.push("% 与 ml 侧完全同一 body；mat2str 一律拆 real/imag（规避复数整体只打 5 位的坑）");

for (const fn of WANT) {
  const f = j.functions.find((x) => x.name === fn);
  const slots = [];
  f.normal.forEach((c, i) => slots.push([`n${i + 1}`, c]));
  f.boundary.forEach((c, i) => slots.push([`b${i + 1}`, c]));
  f.abnormal.forEach((c, i) => slots.push([`a${i + 1}`, c]));
  for (const [slot, code] of slots) {
    const m = /^\s*y\s*=\s*(.+);\s*$/.exec(code);
    if (!m) throw new Error("unparsed case: " + code);
    const expr = m[1];
    lines.push(`try`);
    lines.push(`    y = ${expr};`);
    lines.push(`    fprintf('${fn}|${slot}|OK|RE=%s|IM=%s\\n', mat2str(real(y), 17), mat2str(imag(y), 17));`);
    lines.push(`catch e`);
    lines.push(`    fprintf('${fn}|${slot}|ERR|%s\\n', e.identifier);`);
    lines.push(`end`);
  }
}
lines.push("disp('DONE');");

fs.mkdirSync(OUTDIR, { recursive: true });
const body = lines.join("\n") + "\n";
fs.writeFileSync(path.join(OUTDIR, "ml_cert6.m"), body, "utf8");
fs.writeFileSync(path.join(OUTDIR, "tl_cert6.m"), body, "utf8");
console.log(`written ml_cert6.m / tl_cert6.m  cases=${WANT.length * 7}`);

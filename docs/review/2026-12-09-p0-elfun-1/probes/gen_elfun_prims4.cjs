// 第 4 组：标量 ±0 与 asech(-0) 的 NaN 怪点（MATLAB 真值 + TL 对照，修前/修后各跑一次）。
const fs = require("node:fs");
const dir = "docs/review/2026-12-09-p0-elfun-1/probes/";
const P = [
  ["s01", "acot(0)", "value"],
  ["s02", "acot(nz)", "value"],
  ["s03", "acotd(0)", "value"],
  ["s04", "acotd(nz)", "value"],
  ["s05", "acoth(0)", "value"],
  ["s06", "acoth(nz)", "value"],
  ["s07", "acsch(0)", "value"],
  ["s08", "acsch(nz)", "value"],
  ["s09", "asech(0)", "value"],
  ["s10", "asech(nz)", "value"],
  ["s11", "acsc(0)", "value"],
  ["s12", "acsc(nz)", "value"],
  ["s13", "acscd(0)", "value"],
  ["s14", "acscd(nz)", "value"],
  ["s15", "asec(0)", "value"],
  ["s16", "asec(nz)", "value"],
  ["s17", "asecd(0)", "value"],
  ["s18", "asecd(nz)", "value"],
  ["s19", "acosh(Inf)", "value"],
  ["s20", "acosh(-Inf)", "value"],
  ["s21", "asin(Inf)", "value"],
  ["s22", "numel(acot([0, nz]))", "value"],
];

const head = (isMl) => `${isMl ? "% MATLAB R2026a 第 4 组：标量 ±0 与 asech 怪点" : "% TL 第 4 组：标量 ±0 与 asech 怪点"}
${isMl ? "format long g" : "format long"}
nz = -1 * 0;
`;

const body = P.map(([label, code]) => `v = ${code};
fprintf('${label} RE=%s IM=%s\\n', mat2str(real(v), 17), mat2str(imag(v), 17));`).join("\n");

fs.writeFileSync(dir + "ml_elfun_prims4.m", head(true) + body + "\n", "utf8");
fs.writeFileSync(dir + "tl_elfun_prims4.m", head(false) + body + "\n", "utf8");
console.log("prims4=" + P.length);

// 生成 elfun 第 1 批"原语行为"探针：定位 acot/acsc/asec 在 ±0 与纯虚轴上的偏差来自哪个内建。
const fs = require("node:fs");
const dir = "docs/review/2026-12-09-p0-elfun-1/probes/";
const P = [
  ["p01", "1/nz", "value"],
  ["p02", "1 / 0", "value"],
  ["p03", "sign(nz)", "value"],
  ["p04", "angle(nz)", "value"],
  ["p05", "asin(Inf)", "value"],
  ["p06", "asin(-Inf)", "value"],
  ["p07", "atan(1i)", "value"],
  ["p08", "atan(-1i)", "value"],
  ["p09", "atan(2i)", "value"],
  ["p10", "atan(-2i)", "value"],
  ["p11", "atanh(Inf)", "value"],
  ["p12", "atanh(2)", "value"],
  ["p13", "acoth(1)", "value"],
  ["p14", "acoth(-1)", "value"],
  ["p15", "acoth(2)", "value"],
  ["p16", "acoth(-2)", "value"],
  ["p17", "1 ./ [1i 2i -1i -2i]", "value"],
  ["p18", "atan([1i 2i -1i -2i])", "value"],
  ["p19", "atan([2i -2i])", "value"],
  ["p20", "asin([1 -1])", "value"],
  ["p21", "acsc([0 -0])", "value"],
  ["p22", "asec([0 -0])", "value"],
  ["p23", "Inf * 1i", "value"],
  ["p24", "(-Inf) * 1i", "value"],
  ["p25", "asin(1 ./ [0 -0])", "value"],
  ["p26", "[0 -0] ./ [1 1]", "value"],
  ["p27", "numel([0 -0])", "value"],
  ["p28", "1 ./ ([0 -0] + (abs([0 -0]) == 0))", "value"],
  ["p29", "asin(1 ./ ([0 -0] + (abs([0 -0]) == 0)))", "value"],
  ["p30", "atan(1 ./ ([1i 2i -1i -2i] + (abs([1i 2i -1i -2i]) == 0)))", "value"],
];

const head = (isMl) => `${isMl ? "% MATLAB R2026a 原语行为真值（同一张表）" : "% TL 原语行为对照（同一张表）"}
${isMl ? "format long g" : "format long"}
nz = -1 * 0;
`;

const body = P.map(([label, code, kind]) => `v = ${code};
fprintf('${label} RE=%s IM=%s\\n', mat2str(real(v), 17), mat2str(imag(v), 17));`).join("\n");

fs.writeFileSync(dir + "ml_elfun_prims.m", head(true) + body + "\n", "utf8");
fs.writeFileSync(dir + "tl_elfun_prims.m", head(false) + body + "\n", "utf8");
console.log("prims=" + P.length);

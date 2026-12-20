// 第 5 组：把修前偏差的 9 个 ±0 点投影成"不含 Inf"的可对拍表达式，两侧同表验证。
const fs = require("node:fs");
const dir = "docs/review/2026-12-09-p0-elfun-1/probes/";
const P = [
  ["c01", "[acot(0), acot(-1*0)]"],
  ["c02", "[acotd(0), acotd(-1*0)]"],
  ["c03", "[imag(acoth(0)), imag(acoth(-1*0))]"],
  ["c04", "[sign(acsch(0)), sign(acsch(-1*0))]"],
  ["c05", "[sign(asech(0)), double(isnan(asech(-1*0)))]"],
  ["c06", "[real(acsc(0)), real(acsc(-1*0)), sign(imag(acsc(0))), sign(imag(acsc(-1*0)))]"],
  ["c07", "[real(acscd(0)), real(acscd(-1*0)), sign(imag(acscd(0))), sign(imag(acscd(-1*0)))]"],
  ["c08", "[real(asec(0)), real(asec(-1*0)), sign(imag(asec(0))), sign(imag(asec(-1*0)))]"],
  ["c09", "[real(asecd(0)), real(asecd(-1*0)), sign(imag(asecd(0))), sign(imag(asecd(-1*0)))]"],
];

const head = (isMl) => `${isMl ? "% MATLAB R2026a 第 5 组：±0 差异点的有限投影（拟固化用例）" : "% TL 第 5 组：±0 差异点的有限投影（拟固化用例）"}
${isMl ? "format long g" : "format long"}
`;
const body = P.map(([l, code]) => `v = ${code};
fprintf('${l} RE=%s IM=%s\\n', mat2str(real(v), 17), mat2str(imag(v), 17));`).join("\n");
fs.writeFileSync(dir + "ml_elfun_prims5.m", head(true) + body + "\n", "utf8");
fs.writeFileSync(dir + "tl_elfun_prims5.m", head(false) + body + "\n", "utf8");
console.log("prims5=" + P.length);

// 生成 ml_elfun_truth.m / tl_elfun_truth.m：同一张探针表，两侧同标签同顺序。
// 值探针打印 real/imag（17 位）；错误探针打印 identifier + message。
const fs = require("node:fs");
const dir = "docs/review/2026-12-09-p0-elfun-1/probes/";

const P = [
  // ---- acosd / asind：|x|>1 与复数、logical/char 输入 ----
  ["acosd", "acosd_n1", "acosd([0.5 -0.5])", "value"],
  ["acosd", "acosd_n2", "acosd([-1 1])", "value"],
  ["acosd", "acosd_n3", "acosd(0.5+0.5i)", "value"],
  ["acosd", "acosd_b1", "acosd([2 -2])", "value"],
  ["acosd", "acosd_b2", "acosd(2)", "value"],
  ["acosd", "acosd_a1", "acosd('x')", "err"],
  ["acosd", "acosd_a2", "acosd(true)", "err"],
  ["asind", "asind_n1", "asind([0.5 -0.5])", "value"],
  ["asind", "asind_n2", "asind([-1 1])", "value"],
  ["asind", "asind_n3", "asind(0.5+0.5i)", "value"],
  ["asind", "asind_b1", "asind([2 -2])", "value"],
  ["asind", "asind_b2", "asind(2)", "value"],
  ["asind", "asind_a1", "asind('x')", "err"],
  ["asind", "asind_a2", "asind(true)", "err"],
  // ---- acot / acotd：值域、0、负数、纯虚 ----
  ["acot", "acot_n1", "acot([1 2 -1 -2])", "value"],
  ["acot", "acot_n2", "acot(0)", "value"],
  ["acot", "acot_n3", "acot([1i, 2i, -1i, -2i])", "value"],
  ["acot", "acot_b1", "acot([Inf -Inf])", "value"],
  ["acot", "acot_b2", "acot(0.5i)", "value"],
  ["acot", "acot_a1", "acot('x')", "err"],
  ["acot", "acot_a2", "acot(true)", "err"],
  ["acotd", "acotd_n1", "acotd([1 2 -1 -2])", "value"],
  ["acotd", "acotd_n2", "acotd(0)", "value"],
  ["acotd", "acotd_n3", "acotd([1i, 2i, -1i, -2i])", "value"],
  ["acotd", "acotd_b1", "acotd([Inf -Inf])", "value"],
  ["acotd", "acotd_b2", "acotd(0.5i)", "value"],
  ["acotd", "acotd_a1", "acotd('x')", "err"],
  ["acotd", "acotd_a2", "acotd(true)", "err"],
  // ---- acoth / acsch / asech：定义域与 Inf/0 ----
  ["acoth", "acoth_n1", "acoth([2 -2 1.5])", "value"],
  ["acoth", "acoth_n2", "acoth(0.5+0.5i)", "value"],
  ["acoth", "acoth_n3", "acoth(-3)", "value"],
  ["acoth", "acoth_b1", "acoth([1 -1])", "value"],
  ["acoth", "acoth_b2", "acoth([0.5 -0.5])", "value"],
  ["acoth", "acoth_a1", "acoth('x')", "err"],
  ["acoth", "acoth_a2", "acoth(true)", "err"],
  ["acsch", "acsch_n1", "acsch([0.5 2 -2])", "value"],
  ["acsch", "acsch_n2", "acsch(1i)", "value"],
  ["acsch", "acsch_n3", "acsch(-1.5)", "value"],
  ["acsch", "acsch_b1", "acsch([0 -0])", "value"],
  ["acsch", "acsch_b2", "acsch([1e-300 Inf])", "value"],
  ["acsch", "acsch_a1", "acsch('x')", "err"],
  ["acsch", "acsch_a2", "acsch(true)", "err"],
  ["asech", "asech_n1", "asech([0.5 0.25 -0.5])", "value"],
  ["asech", "asech_n2", "asech(1i)", "value"],
  ["asech", "asech_n3", "asech(0.9)", "value"],
  ["asech", "asech_b1", "asech([0 1 -1])", "value"],
  ["asech", "asech_b2", "asech([2 -2])", "value"],
  ["asech", "asech_a1", "asech('x')", "err"],
  ["asech", "asech_a2", "asech(true)", "err"],
  // ---- acsc / acscd / asec / asecd：|x|<1 与 0 ----
  ["acsc", "acsc_n1", "acsc([2 -2 1.5])", "value"],
  ["acsc", "acsc_n2", "acsc(1i)", "value"],
  ["acsc", "acsc_n3", "acsc(-3)", "value"],
  ["acsc", "acsc_b1", "acsc([0.5 -0.5])", "value"],
  ["acsc", "acsc_b2", "acsc([0 -0])", "value"],
  ["acsc", "acsc_a1", "acsc('x')", "err"],
  ["acsc", "acsc_a2", "acsc(true)", "err"],
  ["acscd", "acscd_n1", "acscd([2 -2 1.5])", "value"],
  ["acscd", "acscd_n2", "acscd(1i)", "value"],
  ["acscd", "acscd_n3", "acscd(-3)", "value"],
  ["acscd", "acscd_b1", "acscd([0.5 -0.5])", "value"],
  ["acscd", "acscd_b2", "acscd([0 -0])", "value"],
  ["acscd", "acscd_a1", "acscd('x')", "err"],
  ["acscd", "acscd_a2", "acscd(true)", "err"],
  ["asec", "asec_n1", "asec([2 -2 1.5])", "value"],
  ["asec", "asec_n2", "asec(1i)", "value"],
  ["asec", "asec_n3", "asec(-3)", "value"],
  ["asec", "asec_b1", "asec([0.5 -0.5])", "value"],
  ["asec", "asec_b2", "asec([0 -0])", "value"],
  ["asec", "asec_a1", "asec('x')", "err"],
  ["asec", "asec_a2", "asec(true)", "err"],
  ["asecd", "asecd_n1", "asecd([2 -2 1.5])", "value"],
  ["asecd", "asecd_n2", "asecd(1i)", "value"],
  ["asecd", "asecd_n3", "asecd(-3)", "value"],
  ["asecd", "asecd_b1", "asecd([0.5 -0.5])", "value"],
  ["asecd", "asecd_b2", "asecd([0 -0])", "value"],
  ["asecd", "asecd_a1", "asecd('x')", "err"],
  ["asecd", "asecd_a2", "asecd(true)", "err"],
  // ---- atan2d：四象限 + 零/负零 ----
  ["atan2d", "atan2d_n1", "atan2d([1 -1 1 -1],[1 1 -1 -1])", "value"],
  ["atan2d", "atan2d_n2", "atan2d([0 0],[1 -1])", "value"],
  ["atan2d", "atan2d_n3", "atan2d([1 -1],[0 0])", "value"],
  ["atan2d", "atan2d_b1", "atan2d(0,0)", "value"],
  ["atan2d", "atan2d_b2", "atan2d(nz,0)", "value"],
  ["atan2d", "atan2d_b3", "atan2d([nz nz 0],[nz -1 -1])", "value"],
  ["atan2d", "atan2d_b4", "atan2d([1e-300 -1e-300],[-1 -1])", "value"],
  ["atan2d", "atan2d_a1", "atan2d('x',1)", "err"],
  ["atan2d", "atan2d_a2", "atan2d(1)", "err"],
];

const head = (isMl) => `${isMl
  ? "% MATLAB R2026a 真值：p0-elfun 第 1 批 12 函数的边界/复数/异常探针。只打印，不做断言。"
  : "% TL 侧对照：与 ml_elfun_truth.m 同标签同顺序，便于逐行比对。format long"}
${isMl ? "format long g" : "format long"}
% 负零构造函数（-1*0 在 IEEE 下保留符号位，1/nz 为 -Inf 可自证）
nz = -1 * 0;
`;

const body = (isMl) => P.map(([fn, label, code, kind]) => {
  if (kind === "value") {
    return `v = ${code};
fprintf('${label} RE=%s IM=%s\\n', mat2str(real(v), 17), mat2str(imag(v), 17));`;
  }
  return `try
    v = ${code};
    fprintf('${label} NO_ERROR RE=%s IM=%s\\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch err
    fprintf('${label} ERR id=%s msg=%s\\n', err.identifier, err.message);
end`;
}).join("\n");

fs.mkdirSync(dir, { recursive: true });
fs.writeFileSync(dir + "ml_elfun_truth.m", head(true) + body(true) + "\n", "utf8");
fs.writeFileSync(dir + "tl_elfun_truth.m", head(false) + body(false) + "\n", "utf8");
console.log("probes=" + P.length);

// 第 3 组：±0 处的极限与符号（acot/acotd/acoth/acsch/asech/acsc/asec 及单精度）。
const fs = require("node:fs");
const dir = "docs/review/2026-12-09-p0-elfun-1/probes/";
const P = [
  ["r01", "acot([0, nz])", "value"],
  ["r02", "acotd([0, nz])", "value"],
  ["r03", "acoth([0, nz])", "value"],
  ["r04", "acsch([0, nz])", "value"],
  ["r05", "asech([0, nz])", "value"],
  ["r06", "acsc([0, nz])", "value"],
  ["r07", "acscd([0, nz])", "value"],
  ["r08", "asec([0, nz])", "value"],
  ["r09", "asecd([0, nz])", "value"],
  ["r10", "acosd(single([0.5, -0.5]))", "value"],
  ["r11", "acscd(complex(0, 2))", "value"],
  ["r12", "asecd(complex(0, 2))", "value"],
  ["r13", "acotd(complex(0, 2))", "value"],
  ["r14", "acot(complex(0, 2))", "value"],
  ["r15", "acscd(complex(0, 0.5))", "value"],
  ["r16", "asecd(complex(0, 0.5))", "value"],
  ["r17", "acotd(complex(0, 0.5))", "value"],
  ["r18", "acot(complex(0, 0.5))", "value"],
  ["r19", "acscd([2, -2, 1.5])", "value"],
  ["r20", "asecd([2, -2, 1.5])", "value"],
  ["r21", "acotd([1, -1, 2])", "value"],
  ["r22", "acoth([2, -2])", "value"],
  ["r23", "acsch([0.5, -0.5])", "value"],
  ["r24", "asech([0.5, -0.5])", "value"],
];

const head = (isMl) => `${isMl ? "% MATLAB R2026a 第 3 组：±0 极限与单精度/复数点" : "% TL 第 3 组：±0 极限与单精度/复数点"}
${isMl ? "format long g" : "format long"}
nz = -1 * 0;
`;

const body = P.map(([label, code]) => `v = ${code};
fprintf('${label} RE=%s IM=%s\\n', mat2str(real(v), 17), mat2str(imag(v), 17));`).join("\n");

fs.writeFileSync(dir + "ml_elfun_prims3.m", head(true) + body + "\n", "utf8");
fs.writeFileSync(dir + "tl_elfun_prims3.m", head(false) + body + "\n", "utf8");
console.log("prims3=" + P.length);

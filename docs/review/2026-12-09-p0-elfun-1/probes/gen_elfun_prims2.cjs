// 第 2 组原语探针：找在 TL 中可安全构造"实部 0 + 虚部 ±Inf"与带符号零的写法。
const fs = require("node:fs");
const dir = "docs/review/2026-12-09-p0-elfun-1/probes/";
const P = [
  ["q01", "complex(0, Inf)", "value"],
  ["q02", "complex(0, -Inf)", "value"],
  ["q03", "complex(1.5707963267948966, -Inf)", "value"],
  ["q04", "1i * Inf", "value"],
  ["q05", "(0 + 1i) * Inf", "value"],
  ["q06", "i2 * Inf", "value"],
  ["q07", "90 + complex(0, -Inf)", "value"],
  ["q08", "complex([1.5707963267948966 -1.5707963267948966], [-Inf Inf])", "value"],
  ["q09", "numel([1i 2i -1i -2i])", "value"],
  ["q10", "numel([1i, 2i, -1i, -2i])", "value"],
  ["q11", "numel([2i -2i])", "value"],
  ["q12", "numel([0 -0])", "value"],
  ["q13", "numel([0, -0])", "value"],
  ["q14", "1 ./ [1i, 2i, -1i, -2i]", "value"],
  ["q15", "atan([1i, 2i, -1i, -2i])", "value"],
  ["q16", "asin(complex(0, Inf))", "value"],
  ["q17", "sign(1 ./ [0 -0])", "value"],
  ["q18", "[0, -0] ./ [1, 1]", "value"],
  ["q19", "isreal(complex(0, Inf))", "value"],
  ["q20", "abs(complex(0, Inf))", "value"],
  ["q21", "real(complex(0, Inf))", "value"],
  ["q22", "complex(0, 1) * complex(0, Inf)", "value"],
  ["q23", "complex(-1.5707963267948966, Inf)", "value"],
  ["q24", "asec([0, -0])", "value"],
  ["q25", "acot([1i, 2i, -1i, -2i])", "value"],
  ["q26", "atanh(complex(0, -Inf))", "value"],
  ["q27", "atan(complex(0, 2))", "value"],
  ["q28", "atan(complex(0, -2))", "value"],
];

const head = (isMl) => `${isMl ? "% MATLAB R2026a 第 2 组原语真值" : "% TL 第 2 组原语对照"}
${isMl ? "format long g" : "format long"}
nz = -1 * 0;
i2 = 1i;
`;

const body = P.map(([label, code]) => `v = ${code};
fprintf('${label} RE=%s IM=%s\\n', mat2str(real(v), 17), mat2str(imag(v), 17));`).join("\n");

fs.writeFileSync(dir + "ml_elfun_prims2.m", head(true) + body + "\n", "utf8");
fs.writeFileSync(dir + "tl_elfun_prims2.m", head(false) + body + "\n", "utf8");
console.log("prims2=" + P.length);

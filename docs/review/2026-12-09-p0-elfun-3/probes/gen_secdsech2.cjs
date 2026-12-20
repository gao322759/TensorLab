// 第二批探针：定位缺陷归属（kernel 复数求逆 / cosh 复数溢出 / mod 精确性）
// 用法：node gen_secdsech2.cjs  → 生成 ml_secdsech2.m / tl_secdsech2.m
const fs = require("node:fs");
const path = require("node:path");
const outDir = "F:\\\u8f6f\u4ef6\u5f00\u53d1\\TensorLab\\docs\\review\\2026-12-09-p0-elfun-3\\probes";

const probes = [
  // A. 复数除法对 Inf 的行为（sech 的 NaN 是否出在求逆）
  ["a01", "1/(inf+inf*1i)"],
  ["a02", "1/(inf+0i)"],
  ["a03", "1/(inf+1i)"],
  ["a04", "1/(1+inf*1i)"],
  ["a05", "1/(inf-inf*1i)"],
  ["a06", "1/(1+1i)"],
  // B. cosh 复数在大实部处的行为（h26 的 0 vs 亚正规）
  ["b01", "cosh(710+1i)"],
  ["b02", "cosh(709+1i)"],
  ["b03", "cosh(709.9+1i)"],
  ["b04", "cosh(710.5+1i)"],
  ["b05", "cosh(711+1i)"],
  ["b06", "cosh(710)"],
  ["b07", "cosh(709)"],
  ["b08", "exp(710)"],
  ["b09", "exp(-710)"],
  ["b10", "cosh(700+2i)"],
  ["b11", "cosh(300+2i)"],
  // C. 度数归约：mod 精确性 + cosd 在小角度与大角度是否同值
  ["c01", "mod(1e15,360)"],
  ["c02", "mod(-90,360)"],
  ["c03", "mod(-270,360)"],
  ["c04", "mod(1e15+30,360)"],
  ["c05", "mod(2.5e15,360)"],
  ["c06", "mod(1e9,360)"],
  ["c07", "mod(1e12,360)"],
  ["c08", "mod(1e16,360)"],
  ["c09", "mod(900,360)"],
  ["c10", "mod(450,360)"],
  ["c11", "mod(-450,360)"],
  ["c12", "cosd(280)"],
  ["c13", "cosd(310)"],
  ["c14", "cosd(160)"],
  ["c15", "cosd(360)"],
  ["c16", "cosd(0)"],
  ["c17", "cosd(-45)"],
  ["c18", "cosd(315)"],
  ["c19", "1./cosd(280)"],
  ["c20", "1./cosd(310)"],
  // D. 提参类型/形状语义（secd/sech 共用入口）
  ["d01", "isreal(45+0i)"],
  ["d02", "size(secd([1 2;3 4]))"],
  ["d03", "size(sech([1 2;3 4]))"],
  ["d04", "isequal(size(secd([1 2;3 4])), [2 2])"],
  ["d05", "secd(single(60))"],
  ["d06", "sech(single(1))"],
];

function body(kind) {
  const L = [];
  L.push(`% ${kind} 侧探针（第 2 批）：secd / sech 缺陷归属定位`);
  L.push(`% 每条输出一行：<id>|<表达式>|<real(mat2str 17)>|<imag(mat2str 17)>`);
  for (const [id, expr] of probes) {
    const e = expr.replace(/'/g, "''");
    L.push(`r = ${expr};`);
    L.push(`disp(['${id}|' '${e}' '|' mat2str(real(r), 17) '|' mat2str(imag(r), 17)]);`);
  }
  L.push(`disp('DONE');`);
  return L.join("\n") + "\n";
}

fs.writeFileSync(path.join(outDir, "ml_secdsech2.m"), body("MATLAB"), "utf8");
fs.writeFileSync(path.join(outDir, "tl_secdsech2.m"), body("TensorLab"), "utf8");
console.log(`probes=${probes.length} -> ml_secdsech2.m / tl_secdsech2.m`);

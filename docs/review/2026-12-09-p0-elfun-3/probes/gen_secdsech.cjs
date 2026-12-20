// 生成 secd / sech 探针脚本（ML 与 TL 内容完全一致）
// 输出格式：<id>|<expr>|<real(mat2str,17)>|<imag(mat2str,17)>
// 说明：TL 的 mat2str 对复数只打约 5 位有效数字（本轮实测 v19/h12），
//       故一律拆 real/imag 两个实标量分别 17 位输出。
const fs = require("node:fs");
const path = require("node:path");
const outDir = "F:\\\u8f6f\u4ef6\u5f00\u53d1\\TensorLab\\docs\\review\\2026-12-09-p0-elfun-3\\probes";

const probes = [
  // ---- secd 取值 ----
  ["v01", "secd(0)"],
  ["v02", "secd(-0)"],
  ["v03", "secd(180)"],
  ["v04", "secd(-180)"],
  ["v05", "secd(360)"],
  ["v06", "secd(-360)"],
  ["v07", "secd(45)"],
  ["v08", "secd(60)"],
  ["v09", "secd(120)"],
  ["v10", "secd(90)"],
  ["v11", "secd(-90)"],
  ["v12", "secd(270)"],
  ["v13", "secd(-270)"],
  ["v14", "secd(450)"],
  ["v15", "secd(90.0000001)"],
  ["v16", "secd(89.9999999)"],
  ["v17", "secd(270-1e-9)"],
  ["v18", "secd(-270+1e-9)"],
  ["v19", "secd(45+45i)"],
  ["v20", "secd(90+1i)"],
  ["v21", "secd(1i)"],
  ["v22", "secd(1e6)"],
  ["v23", "secd(1e15)"],
  ["v24", "secd(inf)"],
  ["v25", "secd(-inf)"],
  ["v26", "secd(nan)"],
  ["v27", "secd([90 -90 270 -270])"],
  ["v28", "secd([0 180 -180])"],
  ["v29", "secd([45 60 120])"],
  ["v30", "secd([89.999 90.001])"],
  // ---- secd 极点符号的有限投影 ----
  ["s01", "sign(real(secd(90)))"],
  ["s02", "sign(real(secd(-90)))"],
  ["s03", "sign(real(secd(270)))"],
  ["s04", "sign(real(secd(-270)))"],
  ["s05", "sign(real(secd(-180)))"],
  ["s06", "sign(real(secd(450)))"],
  // ---- 底座原语：cosd 极点与大幅角归约 ----
  ["p01", "cosd(90)"],
  ["p02", "cosd(-90)"],
  ["p03", "cosd(270)"],
  ["p04", "cosd(-270)"],
  ["p05", "cosd(180)"],
  ["p06", "cosd(-180)"],
  ["p07", "1./cosd(90)"],
  ["p08", "1./cosd(-90)"],
  ["p09", "1./cosd(270)"],
  ["p10", "1./cosd(-270)"],
  ["p11", "1/(-0)"],
  ["p12", "1/(1*0)"],
  ["p13", "cosd(1e6)"],
  ["p14", "cosd(1e9)"],
  ["p15", "cosd(1e12)"],
  ["p16", "cosd(1e13)"],
  ["p17", "cosd(1e14)"],
  ["p18", "cosd(1e15)"],
  ["p19", "cosd(1e16)"],
  ["p20", "cosd(1e15+30)"],
  ["p21", "cosd(2.5e15)"],
  // ---- sech 取值 ----
  ["h01", "sech(0)"],
  ["h02", "sech(-0)"],
  ["h03", "sech(1)"],
  ["h04", "sech(-1)"],
  ["h05", "sech(1e-300)"],
  ["h06", "sech(710)"],
  ["h07", "sech(1000)"],
  ["h08", "sech(-1000)"],
  ["h09", "sech(inf)"],
  ["h10", "sech(-inf)"],
  ["h11", "sech(nan)"],
  ["h12", "sech(1+1i)"],
  ["h13", "sech(1000+1i)"],
  ["h14", "sech([0 1 2])"],
  ["h15", "1./cosh(1000)"],
  ["h16", "cosh(1000)"],
  ["h17", "sign(real(sech(1000)))"],
  ["h18", "sech(2)"],
  ["h19", "sech(40)"],
  ["h20", "sech(50)"],
  // ---- sech 溢出边界与复数大实部（本批新增探针）----
  ["h21", "sech(705)"],
  ["h22", "sech(711)"],
  ["h23", "sech(712)"],
  ["h24", "sech(720)"],
  ["h25", "sech(-711)"],
  ["h26", "sech(710+1i)"],
  ["h27", "sech(711+1i)"],
  ["h28", "sech(715+1i)"],
  ["h29", "sech(-1000+1i)"],
  ["h30", "sech(700+2i)"],
  ["h31", "cosh(711)"],
  ["h32", "cosh(1000+1i)"],
];

function body(kind) {
  const L = [];
  L.push(`% ${kind} 侧探针：secd / sech（elfun-3）`);
  L.push(`% 每条输出一行：<id>|<表达式>|<real(mat2str 17)>|<imag(mat2str 17)>`);
  for (const [id, expr] of probes) {
    const e = expr.replace(/'/g, "''");
    L.push(`r = ${expr};`);
    L.push(`disp(['${id}|' '${e}' '|' mat2str(real(r), 17) '|' mat2str(imag(r), 17)]);`);
  }
  L.push(`disp('DONE');`);
  return L.join("\n") + "\n";
}

fs.writeFileSync(path.join(outDir, "ml_secdsech.m"), body("MATLAB"), "utf8");
fs.writeFileSync(path.join(outDir, "tl_secdsech.m"), body("TensorLab"), "utf8");
console.log(`probes=${probes.length} -> ml_secdsech.m / tl_secdsech.m`);

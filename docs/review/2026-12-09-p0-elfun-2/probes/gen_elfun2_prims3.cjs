// elfun-2 第 3 组：cotd 极点符号 / coth 复数大实部 / realpow 复数入参与复数指数 / atand 虚轴更多点
const fs = require("node:fs");
const OUT = "docs/review/2026-12-09-p0-elfun-2/probes";
const P = [
  ["n01", "[cotd(-180), cotd(180), cotd(360), cotd(-360), cotd(540), cotd(-540)]"],
  ["n02", "[cotd(-90), cotd(90), cotd(-270), cotd(270)]"],
  ["n03", "[cotd(-0), cotd(0)]"],
  ["n04", "[coth(1000+1i), coth(-1000+1i)]"],
  ["n05", "[coth(0+1i), coth(1i)]"],
  ["n06", "[realpow(2,1i), realpow(2,0.5+0i)]"],
  ["n07", "[realpow(1i,2)]"],
  ["n08", "[reallog(2i)]"],
  ["n09", "[atand(3i), atand(-3i), atand(1.5i), atand(-1.5i)]"],
  ["n10", "[cscd(-180), cscd(180), cscd(-360), cscd(360)]"],
  ["n11", "[cotd(30), cotd(-30), cotd(150), cotd(-150)]"],
];

function body(isMl) {
  const head = isMl ? "% MATLAB R2026a：elfun-2 第 3 组定点取证\nformat long g;\n" : "% TL：elfun-2 第 3 组定点取证\nformat long;\n";
  const lines = P.map(([l, code]) => `try
    v = ${code};
    fprintf('${l} RE=%s IM=%s\\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('${l} ERRID=%s MSG=%s\\n', ME.identifier, ME.message);
end`);
  return head + lines.join("\n") + "\n";
}
fs.writeFileSync(OUT + "/ml_elfun2_prims3.m", body(true), "utf8");
fs.writeFileSync(OUT + "/tl_elfun2_prims3.m", body(false), "utf8");
console.log("prims3=" + P.length);

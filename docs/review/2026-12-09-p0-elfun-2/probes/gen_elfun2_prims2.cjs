// elfun-2 第 2 组：针对首轮 5 处 DIFF 的定点取证（atand 虚轴 / coth 大值 / reallog・realpow 复数入参）
const fs = require("node:fs");
const OUT = "docs/review/2026-12-09-p0-elfun-2/probes";
const P = [
  ["m01", "[atand(1i), atand(-1i)]"],
  ["m02", "[atand(2i), atand(-2i)]"],
  ["m03", "[atand(0.5i), atand(-0.5i)]"],
  ["m04", "[atand(1+1i), atand(1-1i)]"],
  ["m05", "[coth(20), coth(-20)]"],
  ["m06", "[coth(700), coth(-700)]"],
  ["m07", "[coth(1000), coth(-1000)]"],
  ["m08", "[coth(Inf), coth(-Inf)]"],
  ["m09", "[coth(1+1i), coth(1-1i)]"],
  ["m10", "[reallog(1i), reallog(1+1i)]"],
  ["m11", "[realpow(1i,2), realpow(1+1i,2)]"],
  ["m12", "[realpow(-2,-3), realpow(-2,2)]"],
  ["m13", "[nthroot(-8,3), nthroot(-32,5)]"],
  ["m14", "[cscd(0), cscd(180)]"],
  ["m15", "[cotd(180), cotd(-180)]"],
  ["m16", "[atan(1i), atan(-1i), atan(2i), atan(-2i)]"],
];

function body(isMl) {
  const head = isMl ? "% MATLAB R2026a：elfun-2 第 2 组定点取证\nformat long g;\n" : "% TL：elfun-2 第 2 组定点取证\nformat long;\n";
  const lines = P.map(([l, code]) => `try
    v = ${code};
    fprintf('${l} RE=%s IM=%s\\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('${l} ERRID=%s MSG=%s\\n', ME.identifier, ME.message);
end`);
  return head + lines.join("\n") + "\n";
}
fs.writeFileSync(OUT + "/ml_elfun2_prims2.m", body(true), "utf8");
fs.writeFileSync(OUT + "/tl_elfun2_prims2.m", body(false), "utf8");
console.log("prims2=" + P.length);

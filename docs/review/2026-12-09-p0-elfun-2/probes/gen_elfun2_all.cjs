// elfun-2 全量真值探针（第 1/2/3 组合并，共 76 条）：ML 版 / TL 主树版 / TL 候选版（带 addpath 前置）
const fs = require("node:fs");
const OUT = "docs/review/2026-12-09-p0-elfun-2/probes";
const CAND = "F:\\软件开发\\TensorLab\\.tmp\\elfun2_cand";

const P = [
  ["a01", "[atand(0), atand(-1*0)]"],
  ["a02", "[atand(1), atand(-1), atand(1e-8), atand(-1e-8)]"],
  ["a03", "[atand(Inf), atand(-Inf)]"],
  ["a04", "atand(1i)"],
  ["b01", "[cot(0), cot(-1*0)]"],
  ["b02", "[cot(1), cot(-1), cot(pi/4)]"],
  ["b03", "cot(1e-8)"],
  ["b04", "[cot(Inf), cot(-Inf)]"],
  ["b05", "cot(1i)"],
  ["c01", "[cotd(0), cotd(-1*0), cotd(180), cotd(-180)]"],
  ["c02", "[cotd(45), cotd(90), cotd(135)]"],
  ["c03", "cotd(1e-8)"],
  ["c04", "cotd(1i)"],
  ["d01", "[coth(0), coth(-1*0)]"],
  ["d02", "[coth(1), coth(-1), coth(0.5)]"],
  ["d03", "[coth(Inf), coth(-Inf)]"],
  ["d04", "coth(1i)"],
  ["e01", "cplxpair([1i, -1i])"],
  ["e02", "cplxpair([1+2i, 1-2i, 3])"],
  ["e03", "cplxpair([2, 1i, -1i, 1])"],
  ["f01", "[csc(0), csc(-1*0)]"],
  ["f02", "[csc(pi/2), csc(-pi/2), csc(1)]"],
  ["f03", "[csc(Inf), csc(-Inf)]"],
  ["f04", "csc(1i)"],
  ["g01", "[cscd(0), cscd(180), cscd(360), cscd(-180)]"],
  ["g02", "[cscd(90), cscd(-90), cscd(30)]"],
  ["g03", "cscd(1e-8)"],
  ["h01", "[csch(0), csch(-1*0)]"],
  ["h02", "[csch(1), csch(-1), csch(0.5)]"],
  ["h03", "[csch(Inf), csch(-Inf)]"],
  ["h04", "csch(1i)"],
  ["i01", "[nthroot(8,3), nthroot(-8,3)]"],
  ["i02", "[nthroot(16,4), nthroot(-16,4)]"],
  ["i03", "[nthroot(0,3), nthroot(-1,5)]"],
  ["i04", "nthroot(-8,2)"],
  ["j01", "[reallog(1), reallog(exp(1))]"],
  ["j02", "reallog(0)"],
  ["j03", "reallog(1e-300)"],
  ["j04", "reallog(-1)"],
  ["k01", "[realpow(2,3), realpow(-2,3)]"],
  ["k02", "realpow(2,0.5)"],
  ["k03", "realpow(-2,0.5)"],
  ["k04", "[realpow(2,0), realpow(0,0)]"],
  ["k05", "realpow(-8,1/3)"],
  ["l01", "[sec(0), sec(pi), sec(-1*0)]"],
  ["l02", "sec(pi/2)"],
  ["l03", "[sec(1), sec(-1), sec(pi/3)]"],
  ["l04", "[sec(Inf), sec(-Inf)]"],
  ["l05", "sec(1i)"],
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

function body(isMl, addpath) {
  const head = isMl
    ? "% MATLAB R2026a：elfun-2 全量真值探针（76 条）\nformat long g;\n"
    : "% TL：elfun-2 全量真值探针（76 条）" + (addpath ? "（候选目录 addpath 前置）" : "（主树）") + "\nformat long;\n";
  const pre = addpath ? `addpath('${CAND}');\ndisp(['WHICH atand -> ' which('atand')]);\ndisp(['WHICH cotd -> ' which('cotd')]);\ndisp(['WHICH cscd -> ' which('cscd')]);\ndisp(['WHICH coth -> ' which('coth')]);\ndisp(['WHICH reallog -> ' which('reallog')]);\ndisp(['WHICH realpow -> ' which('realpow')]);\n` : "";
  const lines = P.map(([l, code]) => `try
    v = ${code};
    fprintf('${l} RE=%s IM=%s\\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('${l} ERRID=%s MSG=%s\\n', ME.identifier, ME.message);
end`);
  return head + pre + lines.join("\n") + "\n";
}

fs.writeFileSync(OUT + "/ml_elfun2_all.m", body(true, false), "utf8");
fs.writeFileSync(OUT + "/tl_elfun2_all.m", body(false, false), "utf8");
fs.writeFileSync(OUT + "/tl_elfun2_all_cand.m", body(false, true), "utf8");
console.log("all=" + P.length);

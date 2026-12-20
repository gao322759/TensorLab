// 生成 elfun-2（12 函数）真值探针：MATLAB 与 TL 由同一张表生成，标签/顺序逐字相同。
// 全部探针包 try/catch：值探针输出 RE=/IM=，报错探针输出 ERRID=/MSG=（另用 compare_elfun2.cjs 比对）。
const fs = require("node:fs");
const OUT = "docs/review/2026-12-09-p0-elfun-2/probes";
fs.mkdirSync(OUT, { recursive: true });

const P = [
  // atand
  ["a01", "[atand(0), atand(-1*0)]"],
  ["a02", "[atand(1), atand(-1), atand(1e-8), atand(-1e-8)]"],
  ["a03", "[atand(Inf), atand(-Inf)]"],
  ["a04", "atand(1i)"],
  // cot
  ["b01", "[cot(0), cot(-1*0)]"],
  ["b02", "[cot(1), cot(-1), cot(pi/4)]"],
  ["b03", "cot(1e-8)"],
  ["b04", "[cot(Inf), cot(-Inf)]"],
  ["b05", "cot(1i)"],
  // cotd
  ["c01", "[cotd(0), cotd(-1*0), cotd(180), cotd(-180)]"],
  ["c02", "[cotd(45), cotd(90), cotd(135)]"],
  ["c03", "cotd(1e-8)"],
  ["c04", "cotd(1i)"],
  // coth
  ["d01", "[coth(0), coth(-1*0)]"],
  ["d02", "[coth(1), coth(-1), coth(0.5)]"],
  ["d03", "[coth(Inf), coth(-Inf)]"],
  ["d04", "coth(1i)"],
  // cplxpair
  ["e01", "cplxpair([1i, -1i])"],
  ["e02", "cplxpair([1+2i, 1-2i, 3])"],
  ["e03", "cplxpair([2, 1i, -1i, 1])"],
  // csc
  ["f01", "[csc(0), csc(-1*0)]"],
  ["f02", "[csc(pi/2), csc(-pi/2), csc(1)]"],
  ["f03", "[csc(Inf), csc(-Inf)]"],
  ["f04", "csc(1i)"],
  // cscd
  ["g01", "[cscd(0), cscd(180), cscd(360), cscd(-180)]"],
  ["g02", "[cscd(90), cscd(-90), cscd(30)]"],
  ["g03", "cscd(1e-8)"],
  // csch
  ["h01", "[csch(0), csch(-1*0)]"],
  ["h02", "[csch(1), csch(-1), csch(0.5)]"],
  ["h03", "[csch(Inf), csch(-Inf)]"],
  ["h04", "csch(1i)"],
  // nthroot
  ["i01", "[nthroot(8,3), nthroot(-8,3)]"],
  ["i02", "[nthroot(16,4), nthroot(-16,4)]"],
  ["i03", "[nthroot(0,3), nthroot(-1,5)]"],
  ["i04", "nthroot(-8,2)"],
  // reallog
  ["j01", "[reallog(1), reallog(exp(1))]"],
  ["j02", "reallog(0)"],
  ["j03", "reallog(1e-300)"],
  ["j04", "reallog(-1)"],
  // realpow
  ["k01", "[realpow(2,3), realpow(-2,3)]"],
  ["k02", "realpow(2,0.5)"],
  ["k03", "realpow(-2,0.5)"],
  ["k04", "[realpow(2,0), realpow(0,0)]"],
  ["k05", "realpow(-8,1/3)"],
  // sec
  ["l01", "[sec(0), sec(pi), sec(-1*0)]"],
  ["l02", "sec(pi/2)"],
  ["l03", "[sec(1), sec(-1), sec(pi/3)]"],
  ["l04", "[sec(Inf), sec(-Inf)]"],
  ["l05", "sec(1i)"],
];

function body(isMl) {
  const head = isMl
    ? "% MATLAB R2026a：elfun-2 真值探针（12 函数）\nformat long g;\n"
    : "% TL：elfun-2 真值探针（12 函数）\nformat long;\n";
  const lines = P.map(([l, code]) => `try
    v = ${code};
    fprintf('${l} RE=%s IM=%s\\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('${l} ERRID=%s MSG=%s\\n', ME.identifier, ME.message);
end`);
  return head + lines.join("\n") + "\n";
}

fs.writeFileSync(OUT + "/ml_elfun2_truth.m", body(true), "utf8");
fs.writeFileSync(OUT + "/tl_elfun2_truth.m", body(false), "utf8");
console.log("probes=" + P.length);

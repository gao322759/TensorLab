// 补验（缩小未验证清单）：atand 一般复数、coth 溢出边界、realpow size-mismatch identifier
const fs = require("node:fs");
const OUT = "docs/review/2026-12-09-p0-elfun-2/probes";
const P = [
  ["r01", "realpow([2 3],[1 2 3])"],
  ["r02", "[real(atand(1+2i)), imag(atand(1+2i))]"],
  ["r03", "[real(atand(3+1i)), imag(atand(3+1i))]"],
  ["r04", "[coth(710), coth(-710), coth(709), coth(-709)]"],
  ["r05", "[real(coth(1000-1i)), imag(coth(1000-1i))]"],
  ["r06", "[real(cotd(180-1e-9)), real(cotd(-180+1e-9)), real(cscd(-180+1e-9))]"],
];
function body(isMl) {
  const head = isMl ? "% MATLAB R2026a：elfun-2 补验\nformat long g;\n" : "% TL：elfun-2 补验\nformat long;\n";
  const lines = P.map(([l, code]) => `try
    v = ${code};
    fprintf('${l} RE=%s IM=%s\\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('${l} ERRID=%s MSG=%s\\n', ME.identifier, ME.message);
end`);
  return head + lines.join("\n") + "\n";
}
fs.writeFileSync(OUT + "/ml_prims4.m", body(true), "utf8");
fs.writeFileSync(OUT + "/tl_prims4.m", body(false), "utf8");
console.log("r=" + P.length);

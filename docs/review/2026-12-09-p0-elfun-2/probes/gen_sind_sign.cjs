// 根因取证：内核 SIND/COSD 在 180 的整数倍处是否保号（决定 cotd/cscd 极点符号缺陷归属 L2）
const fs = require("node:fs");
const OUT = "docs/review/2026-12-09-p0-elfun-2/probes";
const P = [
  ["q01", "[sind(180), sind(-180), 1/sind(180), 1/sind(-180)]"],
  ["q02", "[sind(360), sind(-360), 1/sind(360), 1/sind(-360)]"],
  ["q03", "[cosd(180), cosd(-180), cosd(360), cosd(-360)]"],
  ["q04", "[1/(0), 1/(-1*0)]"],
  ["q05", "[sind(0), sind(-1*0), 1/sind(0), 1/sind(-1*0)]"],
];
function body(isMl) {
  const head = isMl ? "% MATLAB R2026a：SIND/COSD 符号零点根因取证\nformat long g;\n" : "% TL：SIND/COSD 符号零点根因取证\nformat long;\n";
  const lines = P.map(([l, code]) => `try
    v = ${code};
    fprintf('${l} RE=%s IM=%s\\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('${l} ERRID=%s MSG=%s\\n', ME.identifier, ME.message);
end`);
  return head + lines.join("\n") + "\n";
}
fs.writeFileSync(OUT + "/ml_sind_sign.m", body(true), "utf8");
fs.writeFileSync(OUT + "/tl_sind_sign.m", body(false), "utf8");
console.log("q=" + P.length);

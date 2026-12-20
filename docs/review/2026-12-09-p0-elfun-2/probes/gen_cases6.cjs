// 6 条新增用例的独立取证脚本：ML 真值 / TL 改后（主树）/ TL 改前（before 字节 addpath）
const fs = require("node:fs");
const OUT = "docs/review/2026-12-09-p0-elfun-2/probes";
const C = [
  ["c_atand", "y=[sign(real(atand(1i))) real(atand(2i)) imag(atand(2i)) real(atand(-2i)) imag(atand(-2i))];"],
  ["c_cotd", "y=[sign(cotd(-180)) sign(cotd(180)) sign(cotd(-1*0)) sign(cotd(-360))];"],
  ["c_coth", "y=[coth(1000) coth(-1000) coth(1e3+1i) sign(coth(Inf))];"],
  ["c_cscd", "y=[sign(cscd(-180)) sign(cscd(180)) sign(cscd(-360)) sign(cscd(360))];"],
  ["c_reallog", "y=reallog([1 2i]);"],
  ["c_realpow", "y=realpow([1i 2],[1 2]);"],
];
function body(isMl, addpath) {
  const head = isMl ? "% MATLAB R2026a：elfun-2 新增 6 条用例取值\nformat long g;\n" : "% TL：elfun-2 新增 6 条用例取值" + (addpath ? "（改前字节 addpath 前置）" : "（改后主树）") + "\nformat long;\n";
  const pre = addpath ? `addpath('F:\\软件开发\\TensorLab\\docs\\review\\2026-12-09-p0-elfun-2\\before');\ndisp(['WHICH cotd -> ' which('cotd')]);\n` : "";
  const lines = C.map(([l, code]) => `try
    ${code}
    fprintf('${l} RE=%s IM=%s\\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch ME
    fprintf('${l} ERRID=%s MSG=%s\\n', ME.identifier, ME.message);
end`);
  return head + pre + lines.join("\n") + "\n";
}
fs.writeFileSync(OUT + "/ml_cases6.m", body(true, false), "utf8");
fs.writeFileSync(OUT + "/tl_cases6_after.m", body(false, false), "utf8");
fs.writeFileSync(OUT + "/tl_cases6_before.m", body(false, true), "utf8");
console.log("cases6=" + C.length);

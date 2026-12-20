// 生成"改前字节"探针脚本：addpath 前置 docs/review/.../before（内含 6 个改前 .m），其余仍取主树。
const fs = require("node:fs");
const dir = "docs/review/2026-12-09-p0-elfun-2/probes";
const before = "F:\\软件开发\\TensorLab\\docs\\review\\2026-12-09-p0-elfun-2\\before";
const src = fs.readFileSync(dir + "/tl_elfun2_all.m", "utf8");
const pre = [
  "addpath('" + before + "');",
  "disp(['WHICH atand -> ' which('atand')]);",
  "disp(['WHICH cotd -> ' which('cotd')]);",
  "disp(['WHICH cscd -> ' which('cscd')]);",
  "disp(['WHICH coth -> ' which('coth')]);",
  "disp(['WHICH reallog -> ' which('reallog')]);",
  "disp(['WHICH realpow -> ' which('realpow')]);",
  "",
].join("\n");
const out = src.replace(/^([^\n]*\n)([^\n]*\n)/, (m0, h1, h2) => h1 + "% （改前字节版：addpath 前置 before/ 目录）\n" + pre);
fs.writeFileSync(dir + "/tl_elfun2_all_before.m", out, "utf8");
console.log("written tl_elfun2_all_before.m bytes=" + Buffer.byteLength(out));

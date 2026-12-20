// 生成 addpath 前置版探针脚本（候选实现优先）
const fs = require("node:fs");
const p = "F:\\\u8f6f\u4ef6\u5f00\u53d1\\TensorLab\\docs\\review\\2026-12-09-p0-elfun-3\\probes\\";
const body = fs.readFileSync(p + "tl_secdsech.m", "utf8");
const head = [
  "addpath('F:/软件开发/TensorLab/.tmp/elfun3_cand');",
  "disp(['which_secd|' which('secd')]);",
  "disp(['which_sech|' which('sech')]);",
  "",
].join("\n");
fs.writeFileSync(p + "tl_secdsech_cand.m", head + "\n" + body, "utf8");
const body2 = fs.readFileSync(p + "tl_secdsech2.m", "utf8");
fs.writeFileSync(p + "tl_secdsech2_cand.m", head + "\n" + body2, "utf8");
console.log("written: tl_secdsech_cand.m / tl_secdsech2_cand.m");

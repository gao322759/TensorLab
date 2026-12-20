const fs = require("node:fs");
const j = JSON.parse(fs.readFileSync("tests/toolbox_cases/elfun.json", "utf8"));
console.log("top keys:", Object.keys(j));
for (const k of Object.keys(j)) if (Array.isArray(j[k])) console.log(k, "len=", j[k].length, "sample=", JSON.stringify(j[k][0]));
const fns = ["atand", "cot", "cotd", "coth", "cplxpair", "csc", "cscd", "csch", "nthroot", "reallog", "realpow", "sec"];
for (const fn of fns) {
  let n = 0;
  for (const k of Object.keys(j)) {
    if (!Array.isArray(j[k])) continue;
    for (const c of j[k]) {
      const t = JSON.stringify(c);
      if (t.includes(fn + "(") && new RegExp("(^|[^a-zA-Z])" + fn + "\\(").test(t)) n += 1;
    }
  }
  console.log(`FN ${fn} cases=${n}`);
}
console.log("=== 每个桶里 cotd/coth/reallog/realpow 原文 ===");
for (const k of Object.keys(j)) {
  if (!Array.isArray(j[k])) continue;
  for (const c of j[k]) {
    const t = JSON.stringify(c);
    if (/["(](cotd|coth|reallog|realpow)\(/.test(t)) console.log(k, t);
  }
}

const fs = require("node:fs");
const j = JSON.parse(fs.readFileSync("tests/toolbox_cases/elfun.json", "utf8"));
const fns = ["atand", "cot", "cotd", "coth", "cplxpair", "csc", "cscd", "csch", "nthroot", "reallog", "realpow", "sec"];
const lines = [];
lines.push(`category=${j.category} functions=${j.functions.length}`);
lines.push("names=" + j.functions.map((f) => f.name).join(","));
for (const fn of fns) {
  const f = j.functions.find((x) => x.name === fn);
  lines.push(`\n===== ${fn} : normal=${f.normal.length} boundary=${f.boundary.length} abnormal=${f.abnormal.length} matlab=${f.matlab} tol=${f.tol}`);
  lines.push("setup=" + JSON.stringify(f.setup) + " compare=" + JSON.stringify(f.compare));
  f.normal.forEach((c, i) => lines.push(`  normal[${i}] ${c}`));
  f.boundary.forEach((c, i) => lines.push(`  boundary[${i}] ${c}`));
  f.abnormal.forEach((c, i) => lines.push(`  abnormal[${i}] ${c}`));
  if (f.note) lines.push("  note=" + f.note.replace(/\n/g, " "));
}
fs.writeFileSync("docs/review/2026-12-09-p0-elfun-2/probes/CASES_12.txt", lines.join("\n") + "\n", "utf8");
console.log("written");

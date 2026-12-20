// 从 tests/toolbox_cases/elfun.json 抽出本批 12 个函数的异常用例，生成两侧"真报错取证"脚本。
const fs = require("node:fs");
const dir = "docs/review/2026-12-09-p0-elfun-1/probes/";
const FNS = ["acosd", "acot", "acotd", "acoth", "acsc", "acscd", "acsch", "asec", "asecd", "asech", "asind", "atan2d"];
const j = JSON.parse(fs.readFileSync("tests/toolbox_cases/elfun.json", "utf8"));
const rows = [];
for (const fn of FNS) {
  const f = j.functions.find((x) => x.name === fn);
  if (!f) throw new Error("missing fn " + fn);
  console.log(`${fn}\tnormal=${f.normal.length}\tboundary=${f.boundary.length}\tabnormal=${f.abnormal.length}`);
  (f.abnormal || []).forEach((code, i) => rows.push([`${fn}_a${i + 1}`, code]));
}
const head = (isMl) => `${isMl ? "% MATLAB R2026a：本批 12 函数异常用例真报错取证（identifier + message 原文）" : "% TL：本批 12 函数异常用例真报错取证（identifier + message 原文）"}
`;
const body = rows.map(([label, code]) => `try
    ${code}
    fprintf('${label} NO_ERROR\\n');
catch err
    fprintf('${label} ERRID=%s ERRMSG=%s\\n', err.identifier, err.message);
end`).join("\n");
fs.writeFileSync(dir + "ml_elfun_abnormal.m", head(true) + body + "\n", "utf8");
fs.writeFileSync(dir + "tl_elfun_abnormal.m", head(false) + body + "\n", "utf8");
console.log("abnormalCases=" + rows.length);

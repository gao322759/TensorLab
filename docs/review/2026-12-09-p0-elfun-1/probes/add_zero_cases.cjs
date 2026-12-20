// 把 9 个 ±0 差异点固化为正式用例（boundary 追加），并在各函数 note 末尾标注"改前/改后行为差异"。
const fs = require("node:fs");
const P = "tests/toolbox_cases/elfun.json";
let s = fs.readFileSync(P, "utf8");

const CASES = {
  acot: "y=[acot(0), acot(-1*0)];",
  acotd: "y=[acotd(0), acotd(-1*0)];",
  acoth: "y=[imag(acoth(0)), imag(acoth(-1*0))];",
  acsch: "y=[sign(acsch(0)), sign(acsch(-1*0))];",
  asech: "y=[sign(asech(0)), double(isnan(asech(-1*0)))];",
  acsc: "y=[real(acsc(0)), real(acsc(-1*0)), sign(imag(acsc(0))), sign(imag(acsc(-1*0)))];",
  acscd: "y=[real(acscd(0)), real(acscd(-1*0)), sign(imag(acscd(0))), sign(imag(acscd(-1*0)))];",
  asec: "y=[real(asec(0)), real(asec(-1*0)), sign(imag(asec(0))), sign(imag(asec(-1*0)))];",
  asecd: "y=[real(asecd(0)), real(asecd(-1*0)), sign(imag(asecd(0))), sign(imag(asecd(-1*0)))];",
};
const LAST_BOUNDARY = {
  acot: '        "y=acot([1e-8 -1e-8]);"',
  acotd: '        "y=acotd([1e-8 -1e-8]);"',
  acoth: '        "y=acoth([1.5 -1.5]);"',
  acsch: '        "y=acsch([1e-8 -1e-8]);"',
  asech: '        "y=asech([0.5 2]);"',
  acsc: '        "y=acsc([0.5 -0.5]);"',
  acscd: '        "y=acscd([0.5 -0.5]);"',
  asec: '        "y=asec([0.5 -0.5]);"',
  asecd: '        "y=asecd([0.5 -0.5]);"',
};
const ANNOT = "【本批加尺子·±0】boundary 该条为本轮新增：改前该点符号丢失/给 NaN，改后与 R2026a 逐位一致（见 docs/review/2026-12-09-p0-elfun-1/REPORT.md §2.2/§7.1）。";

for (const fn of Object.keys(CASES)) {
  const anchor = LAST_BOUNDARY[fn];
  if (s.split(anchor).length !== 2) throw new Error("boundary anchor not unique/missing: " + fn);
  s = s.replace(anchor, anchor + ',\n        "' + CASES[fn] + '"');

  // note 末尾追加标注
  const nameIdx = s.indexOf('"name": "' + fn + '"');
  if (nameIdx < 0) throw new Error("name not found: " + fn);
  const noteKey = '"note": "';
  const ni = s.indexOf(noteKey, nameIdx);
  if (ni < 0) throw new Error("note not found: " + fn);
  let i = ni + noteKey.length;
  while (i < s.length) {
    if (s[i] === "\\") { i += 2; continue; }
    if (s[i] === '"') break;
    i += 1;
  }
  s = s.slice(0, i) + " " + ANNOT + s.slice(i);
}

JSON.parse(s);
fs.writeFileSync(P, s, "utf8");
const j = JSON.parse(s);
console.log("bytes=" + Buffer.byteLength(s));
for (const fn of Object.keys(CASES)) {
  const f = j.functions.find((x) => x.name === fn);
  console.log(`${fn}\tnormal=${f.normal.length}\tboundary=${f.boundary.length}\tabnormal=${f.abnormal.length}`);
}

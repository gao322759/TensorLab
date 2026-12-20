#!/usr/bin/env node
/**
 * TL-PREMISE-AUDIT 探针生成器（**只生成探针源，不跑任何东西**）。
 * 每个探针一个字面量常量，写盘前若已存在即拒绝（exit 2）——探针源本身也是证据，
 * 不许被静默改写；要改必须换新文件名并在报告里登记。
 */
const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");

const probeDir = path.resolve(__dirname, "..", "..", "docs", "review", "2026-12-08-premise-audit", "probes");
fs.mkdirSync(probeDir, { recursive: true });

// ---- item 1: TL-L3-IMAG-JUXTAPOSITION（真值表 i1/i5/i8 + 反向守护 i2/i4）----
const IMAG = {
  "pa_i1_imag.m": "a = [1 -2i];\ndisp('I1_SIZE');\ndisp(size(a));\ndisp('I1_VAL');\ndisp(a);\n",
  "pa_i5_imag3.m": "a = [1 -2i 3];\ndisp('I5_SIZE');\ndisp(size(a));\ndisp('I5_VAL');\ndisp(a);\n",
  "pa_i8_cell_imag.m": "c = {1 -2i};\ndisp('I8_SIZE');\ndisp(size(c));\n",
  "pa_i2_rev_space.m": "a = [1 - 2i];\ndisp('I2_SIZE');\ndisp(size(a));\ndisp('I2_VAL');\ndisp(a);\n",
  "pa_i4_rev_num.m": "a = [1 - 2];\ndisp('I4_SIZE');\ndisp(size(a));\ndisp('I4_VAL');\ndisp(a);\n",
};

// ---- item 2: TL-L3-CELL-BRACKET-POSTFIX（7 错例 + 4 反证 + 1 已修）----
function cellProbe(expr, tag) {
  return `c = ${expr};\ndisp('${tag}_SIZE');\ndisp(size(c));\n`;
}
const CELL = {
  "pa_c01_m2.m": cellProbe("{{1 2} [3 4] {5}}", "C01"),
  "pa_c02.m": cellProbe("{{1 2} [3 4]}", "C02"),
  "pa_c03.m": cellProbe("{{1 2} [3]}", "C03"),
  "pa_c04.m": cellProbe("{1 [3 4]}", "C04"),
  "pa_c05.m": cellProbe("{'a' [3 4]}", "C05"),
  "pa_c06.m": cellProbe("{[1 2] [3 4]}", "C06"),
  "pa_c07.m": cellProbe("{1 [3]}", "C07"),
  "pa_g1.m": cellProbe("{{1 2}}", "G1"),
  "pa_g2.m": cellProbe("{[3 4]}", "G2"),
  "pa_g3.m": cellProbe("{{1 2} 5}", "G3"),
  "pa_g4.m": cellProbe("{[3 4] {1 2}}", "G4"),
  "pa_m1.m": cellProbe("{[1 2] 1 {2 3}}", "M1"),
};

// ---- item 3: TL-MIR-ECHO-IMPL 两个子前提 ----
const ECHO = {
  "pa_e1_two_lines.m": "1+1\ny=1+2\n",
  "pa_e2_mid_expr.m": "1+1\n1+1;\nfprintf('ECHO-END\\n');\n",
  "pa_e3_single.m": "1+1\n",
};

// ---- item 4: TL-L5-EMPTYARG-SINGLEOUT（原文照抄 2026-12-07 四格基线）----
const EMPTYARG = {
  "pa_m6_anon_vector_empty.m":
    "fprintf('M6_START\\n');\ntry\n  fun=@(x) (x-1)^2;\n  [x,fval] = simulannealbnd(fun,[0;0],[],[],[]);\n  fprintf('M6_OK %g %g\\n', x, fval);\ncatch err\n  fprintf('M6_ID %s\\n', err.identifier);\n  fprintf('M6_MSG %s\\n', err.message);\nend\ndisp('M6_END');\n",
  "pa_m4_singleout_empty.m":
    "try\n  fun=@(x) (x-1)^2;\n  y=simulannealbnd(fun,0,[],[],[]);\n  fprintf('M4_OK numel=%d\\n', numel(y));\ncatch err\n  fprintf('M4_ID %s\\n', err.identifier);\n  fprintf('M4_MSG %s\\n', err.message);\nend\ndisp('M4_END');\n",
};

// ---- item 5: TL-L5-NAME-SENSITIVE-RESULT（同 body、仅函数名不同）----
const NAME = {
  "pa_fnA.m": "function y = fnA(x)\ny = (x(1)-1)^2 + (x(2)-2)^2;\nend\n",
  "pa_fnB.m": "function y = fnB(x)\ny = (x(1)-1)^2 + (x(2)-2)^2;\nend\n",
  "pa_n_a.m":
    "[x,fval] = simulannealbnd(@fnA,[0;0],[],[],[]);\nfprintf('NA_X %g %g\\n', x(1), x(2));\nfprintf('NA_FVAL %.17g\\n', fval);\n",
  "pa_n_b.m":
    "[x,fval] = simulannealbnd(@fnB,[0;0],[],[],[]);\nfprintf('NB_X %g %g\\n', x(1), x(2));\nfprintf('NB_FVAL %.17g\\n', fval);\n",
};

// ---- MATLAB 真值探针（item1/2 的 MATLAB 侧，一次调用覆盖）----
const ML = {
  "pa_ml_truth.m":
    "disp('ML_I1'); disp(size([1 -2i]));\n" +
    "disp('ML_I5'); disp(size([1 -2i 3]));\n" +
    "disp('ML_I8'); disp(size({1 -2i}));\n" +
    "disp('ML_I2'); disp(size([1 - 2i]));\n" +
    "disp('ML_I4'); disp(size([1 - 2]));\n" +
    "disp('ML_C01'); disp(size({{1 2} [3 4] {5}}));\n" +
    "disp('ML_C02'); disp(size({{1 2} [3 4]}));\n" +
    "disp('ML_C03'); disp(size({{1 2} [3]}));\n" +
    "disp('ML_C04'); disp(size({1 [3 4]}));\n" +
    "disp('ML_C05'); disp(size({'a' [3 4]}));\n" +
    "disp('ML_C06'); disp(size({[1 2] [3 4]}));\n" +
    "disp('ML_C07'); disp(size({1 [3]}));\n" +
    "disp('ML_G1'); disp(size({{1 2}}));\n" +
    "disp('ML_G2'); disp(size({[3 4]}));\n" +
    "disp('ML_G3'); disp(size({{1 2} 5}));\n" +
    "disp('ML_G4'); disp(size({[3 4] {1 2}}));\n" +
    "disp('ML_M1'); disp(size({[1 2] 1 {2 3}}));\n",
};

const all = { ...IMAG, ...CELL, ...ECHO, ...EMPTYARG, ...NAME, ...ML };
let refused = 0;
const rows = [];
for (const [name, body] of Object.entries(all)) {
  const p = path.join(probeDir, name);
  if (fs.existsSync(p)) {
    const cur = fs.readFileSync(p);
    const same = cur.equals(Buffer.from(body, "utf8"));
    console.error(`REFUSE OVERWRITE: ${name} (identical=${same})`);
    refused += 1;
    continue;
  }
  fs.writeFileSync(p, body, "utf8");
  const buf = fs.readFileSync(p);
  rows.push({ name, bytes: buf.length, sha256: crypto.createHash("sha256").update(buf).digest("hex").toUpperCase() });
}
const tsv = path.join(probeDir, "probes-ledger.tsv");
if (rows.length) {
  if (fs.existsSync(tsv)) {
    console.error(`REFUSE OVERWRITE: ${tsv}`);
    process.exit(2);
  }
  const lines = ["file\tbytes\tsha256"];
  for (const r of rows.sort((a, b) => a.name.localeCompare(b.name))) lines.push(`${r.name}\t${r.bytes}\t${r.sha256}`);
  fs.writeFileSync(tsv, lines.join("\n") + "\n", "utf8");
  console.log(`WROTE ${tsv} rows=${rows.length}`);
}
console.log(`probeDir=${probeDir} created=${rows.length} refused=${refused}`);
if (refused) process.exit(1);

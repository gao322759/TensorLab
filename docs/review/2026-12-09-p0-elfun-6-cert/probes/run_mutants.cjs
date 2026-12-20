// 6 函数判别力认证：变异体生成 + 逐变异体实跑（变异体只落 .tmp，跑完即删）
const fs = require("node:fs");
const path = require("node:path");
const { spawnSync } = require("node:child_process");

const ROOT = "F:\\软件开发\\TensorLab";
const EXE = path.join(ROOT, "target\\artifacts\\tensorlab-v2final-C6BAF980-20261208-220605.exe");
const SRC = path.join(ROOT, "toolbox\\ml-elfun");
const MUT = path.join(ROOT, ".tmp\\elfun6_mut");
const PROBES = path.join(ROOT, "docs\\review\\2026-12-09-p0-elfun-6-cert\\probes");
const body = fs.readFileSync(path.join(PROBES, "tl_cert6.m"), "utf8");

const GUARD_COM = "error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');";
const GUARD_CPX = "error('MATLAB:cplxpair:mustBeFloat', 'Input must be double or single.');";

const MUTANTS = [
  { id: "cot_m1", fn: "cot", why: "末端尺度 ×(1+1e-7)（幅度类缺陷）",
    from: "    y = cos(x) ./ sin(x);", to: "    y = cos(x) ./ sin(x) * (1 + 1e-7);" },
  { id: "cot_m2", fn: "cot", why: "类型守卫静默（删 error，返回 0）",
    from: "        " + GUARD_COM, to: "        y = 0; return;" },
  { id: "csc_m1", fn: "csc", why: "末端尺度 ×(1+1e-7)",
    from: "    y = 1 ./ sin(x);", to: "    y = 1 ./ sin(x) .* (1 + 1e-7);" },
  { id: "csc_m2", fn: "csc", why: "类型守卫静默",
    from: "        " + GUARD_COM, to: "        y = 0; return;" },
  { id: "csch_m1", fn: "csch", why: "末端尺度 ×(1+1e-7)",
    from: "    y = 1 ./ sinh(x);", to: "    y = 1 ./ sinh(x) .* (1 + 1e-7);" },
  { id: "csch_m2", fn: "csch", why: "类型守卫静默",
    from: "        " + GUARD_COM, to: "        y = 0; return;" },
  { id: "nthroot_m1", fn: "nthroot", why: "末端尺度 ×(1+1e-7)",
    from: "    y = yv(1, 1:numel(x));", to: "    y = yv(1, 1:numel(x)) * (1 + 1e-7);" },
  { id: "nthroot_m2", fn: "nthroot", why: "负底偶数 n 的报错静默成 NaN（删 NegXNotOddIntegerN）",
    from: "                error('MATLAB:nthroot:NegXNotOddIntegerN', 'X must be nonnegative when N is an even integer.');",
    to: "                yv(1, k) = NaN;" },
  { id: "sec_m1", fn: "sec", why: "末端尺度 ×(1+1e-7)",
    from: "    y = 1 ./ cos(x);", to: "    y = 1 ./ cos(x) .* (1 + 1e-7);" },
  { id: "sec_m2", fn: "sec", why: "类型守卫静默",
    from: "        " + GUARD_COM, to: "        y = 0; return;" },
  { id: "cplxpair_m1", fn: "cplxpair", why: "末端尺度 ×(1+1e-7)",
    from: "    y = ybuf(1, 1:n);", to: "    y = ybuf(1, 1:n) * (1 + 1e-7);" },
  { id: "cplxpair_m2", fn: "cplxpair", why: "类型守卫静默",
    from: "        " + GUARD_CPX, to: "        y = 0; return;" },
  { id: "cplxpair_m3", fn: "cplxpair", why: "未配对复数不报错而是丢弃（删 ComplexValuesPaired 第二处）",
    from: "            if found == 0\n                error('MATLAB:cplxpair:ComplexValuesPaired', ...\n                    'Complex values must occur in complex conjugate pairs.');\n            end",
    to: "            if found == 0\n                used(i) = 1;\n            end" },
  { id: "cplxpair_m4", fn: "cplxpair", why: "共轭对内顺序翻转（< 改 >）",
    from: "                        if imag(xc(i)) < 0", to: "                        if imag(xc(i)) > 0" },
];

fs.mkdirSync(MUT, { recursive: true });

function build(m) {
  const src = fs.readFileSync(path.join(SRC, m.fn + ".m"), "utf8");
  const cnt = src.split(m.from).length - 1;
  if (cnt !== 1) throw new Error(`${m.id}: 原文出现 ${cnt} 次（必须恰好 1 次）`);
  const mutated = src.replace(m.from, m.to);
  if (mutated === src) throw new Error(`${m.id}: 变异未生效`);
  const dir = path.join(MUT, m.id);
  fs.mkdirSync(dir, { recursive: true });
  fs.writeFileSync(path.join(dir, m.fn + ".m"), mutated, "utf8");
  return dir;
}

const env = { ...process.env, TEMP: path.join(ROOT, ".tmp\\temp"), TMP: path.join(ROOT, ".tmp\\temp") };
const results = [];
for (const m of MUTANTS) {
  const dir = build(m);
  const script = [
    `addpath('${dir}');`,
    `disp(which('${m.fn}'));`,
    body,
  ].join("\n");
  const sp = path.join(PROBES, "run_" + m.id + ".m");
  fs.writeFileSync(sp, script, "utf8");
  const r = spawnSync(EXE, ["run", sp, "--timeout-ms", "120000"], { cwd: ROOT, env, encoding: null });
  const out = Buffer.concat([r.stdout || Buffer.alloc(0), r.stderr || Buffer.alloc(0)]);
  const outFile = path.join(PROBES, "TL_" + m.id.toUpperCase() + ".txt");
  fs.writeFileSync(outFile, out);
  const txt = out.toString("utf8");
  const okLines = txt.split(/\r?\n/).filter((l) => l.includes("|OK|") || l.includes("|ERR|")).length;
  const whichLine = txt.split(/\r?\n/).find((l) => l.toLowerCase().includes(".m")) || "";
  results.push({ id: m.id, fn: m.fn, why: m.why, okLines, which: whichLine.trim(), code: r.status });
  console.log(`${m.id}\tlines=${okLines}\texit=${r.status}\twhich=${whichLine.trim()}`);
}
fs.writeFileSync(path.join(PROBES, "MUTANT_INDEX.txt"),
  ["# 变异体清单（全部落 .tmp\\elfun6_mut\\<id>\\<fn>.m，addpath 前置生效，跑完即删）",
   "# id\tfunction\tmutation\tscript\traw\tcaseLines\texit",
   ...results.map((r) => `${r.id}\t${r.fn}\t${r.why}\trun_${r.id}.m\tTL_${r.id.toUpperCase()}.txt\t${r.okLines}\t${r.code}`)].join("\n") + "\n",
  "utf8");
console.log("MUTANT_INDEX.txt written");

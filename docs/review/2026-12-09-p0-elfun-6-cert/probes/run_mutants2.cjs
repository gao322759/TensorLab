// 追加变异体：针对两处「弱用例」补判据敏感缺陷类（大参数截断归零 / 可选参数静默默认）
const fs = require("node:fs");
const path = require("node:path");
const { spawnSync } = require("node:child_process");

const ROOT = "F:\\软件开发\\TensorLab";
const EXE = path.join(ROOT, "target\\artifacts\\tensorlab-v2final-C6BAF980-20261208-220605.exe");
const SRC = path.join(ROOT, "toolbox\\ml-elfun");
const MUT = path.join(ROOT, ".tmp\\elfun6_mut");
const PROBES = path.join(ROOT, "docs\\review\\2026-12-09-p0-elfun-6-cert\\probes");
const body = fs.readFileSync(path.join(PROBES, "tl_cert6.m"), "utf8");

const MUTANTS = [
  {
    id: "csch_m3", fn: "csch",
    why: "大参数截断归零（|x|>15 直接给 0）——考 csch([20 30]) 对这类的敏感性",
    from: "    y = 1 ./ sinh(x);",
    to: "    y = 1 ./ sinh(x);\n    y(abs(x) > 15) = 0;",
  },
  {
    id: "nthroot_m3", fn: "nthroot",
    why: "可选参数静默默认（nargin<2 时 n=1，违 K1）——考 nthroot(8) 这类的敏感性",
    from: "function y = nthroot(x, n)",
    to: "function y = nthroot(x, n)\n    if nargin < 2; n = 1; end",
  },
];

const env = { ...process.env, TEMP: path.join(ROOT, ".tmp\\temp"), TMP: path.join(ROOT, ".tmp\\temp") };
const rows = [];
for (const m of MUTANTS) {
  const src = fs.readFileSync(path.join(SRC, m.fn + ".m"), "utf8");
  const cnt = src.split(m.from).length - 1;
  if (cnt !== 1) throw new Error(`${m.id}: 原文出现 ${cnt} 次`);
  const dir = path.join(MUT, m.id);
  fs.mkdirSync(dir, { recursive: true });
  fs.writeFileSync(path.join(dir, m.fn + ".m"), src.replace(m.from, m.to), "utf8");
  const sp = path.join(PROBES, "run_" + m.id + ".m");
  fs.writeFileSync(sp, [`addpath('${dir}');`, `disp(which('${m.fn}'));`, body].join("\n"), "utf8");
  const r = spawnSync(EXE, ["run", sp, "--timeout-ms", "120000"], { cwd: ROOT, env, encoding: null });
  const out = Buffer.concat([r.stdout || Buffer.alloc(0), r.stderr || Buffer.alloc(0)]);
  fs.writeFileSync(path.join(PROBES, "TL_" + m.id.toUpperCase() + ".txt"), out);
  const txt = out.toString("utf8");
  rows.push(`${m.id}\t${m.fn}\t${m.why}\trun_${m.id}.m\tTL_${m.id.toUpperCase()}.txt\t${txt.split(/\r?\n/).filter((l) => /\|(OK|ERR)\|/.test(l)).length}\t${r.status}`);
  console.log(`${m.id} exit=${r.status}`);
}
fs.appendFileSync(path.join(PROBES, "MUTANT_INDEX.txt"), rows.join("\n") + "\n", "utf8");
console.log("appended to MUTANT_INDEX.txt");

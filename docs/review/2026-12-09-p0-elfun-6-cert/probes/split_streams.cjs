// 分流采集：stdout / stderr / EXIT CODE 严格分离（验「无声静默死 vs 有声报错」）
const { spawnSync } = require("node:child_process");
const fs = require("node:fs");
const path = require("node:path");

const ROOT = "F:\\软件开发\\TensorLab";
const EXE = path.join(ROOT, "target\\artifacts\\tensorlab-v2final-C6BAF980-20261208-220605.exe");
const P = path.join(ROOT, "docs\\review\\2026-12-09-p0-elfun-6-cert\\probes");
const env = { ...process.env, TEMP: path.join(ROOT, ".tmp\\temp"), TMP: path.join(ROOT, ".tmp\\temp") };

const cases = [
  ["e8_assignin_silent.m", "最小复现：静态引用 assignin 变量（前置 disp 应打印）"],
  ["e7_assignin_readback.m", "assignin + evalin 读回 + 静态读（Q1/Q2/Q3）"],
  ["e6_brace.m", "对照组：eval(c{1}) 花括号形态（有声报错）"],
  ["e1_eval.m", "对照组：eval 字面量（正常）"],
];

const out = ["# 分流采集：stdout / stderr / exit code（三者严格分离，不做 2>&1 合并）",
            "# 口径：bytes 为原始字节数；空 = 0 B"];
for (const [file, why] of cases) {
  const r = spawnSync(EXE, ["run", path.join(P, file), "--timeout-ms", "60000"], { cwd: ROOT, env, encoding: null });
  const so = r.stdout || Buffer.alloc(0);
  const se = r.stderr || Buffer.alloc(0);
  fs.writeFileSync(path.join(P, "SPLIT_" + file.replace(/\.m$/, "") + ".stdout.txt"), so);
  fs.writeFileSync(path.join(P, "SPLIT_" + file.replace(/\.m$/, "") + ".stderr.txt"), se);
  out.push("");
  out.push(`## ${file}    (${why})`);
  out.push(`EXIT=${r.status}   stdout=${so.length} B   stderr=${se.length} B`);
  out.push(`stdout>>${JSON.stringify(so.toString("utf8"))}`);
  out.push(`stderr>>${JSON.stringify(se.toString("utf8"))}`);
  console.log(`${file}\tEXIT=${r.status}\tstdout=${so.length}B\tstderr=${se.length}B`);
}
fs.writeFileSync(path.join(P, "SPLIT_STREAMS.txt"), out.join("\n") + "\n", "utf8");
console.log("SPLIT_STREAMS.txt written");

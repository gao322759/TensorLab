// 统计 toolbox/ 树里 mtime 落在各日期的文件数（只读，不写任何东西）
const fs = require("node:fs");
const path = require("node:path");

const root = process.cwd();
const files = [];
(function walk(dir) {
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) walk(p);
    else files.push(p);
  }
})(path.join(root, "toolbox"));

const byDay = new Map();
for (const f of files) {
  const st = fs.statSync(f);
  const d = new Date(st.mtimeMs);
  const key = `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, "0")}-${String(d.getDate()).padStart(2, "0")}`;
  byDay.set(key, (byDay.get(key) || 0) + 1);
}
console.log(`toolbox/ 树内文件总数 = ${files.length}`);
for (const [k, v] of [...byDay.entries()].sort()) console.log(`${k}\t${v}`);

const watch = [
  "toolbox/signal/freqs.m",
  "toolbox/control/c2d.m",
  "toolbox/control/d2c.m",
  "toolbox/control/d2d.m",
  "toolbox/optim_fmincon/fmincon.m",
  "toolbox/optim_batch/ga.m",
  "toolbox/optim_batch/particleswarm.m",
  "toolbox/optim_batch/patternsearch.m",
  "toolbox/optim_batch/simulannealbnd.m",
];
console.log("\n=== 涉及实现文件 mtime ===");
for (const w of watch) {
  const abs = path.join(root, w);
  if (!fs.existsSync(abs)) { console.log(`${w}\tMISSING`); continue; }
  const st = fs.statSync(abs);
  const d = new Date(st.mtimeMs);
  const pad = (n) => String(n).padStart(2, "0");
  console.log(`${w}\t${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())} ${pad(d.getHours())}:${pad(d.getMinutes())}:${pad(d.getSeconds())}\t${st.size}B`);
}

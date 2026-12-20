// 树指纹：node tree_digest.cjs <T_NAME> <输出文件>
// 口径：遍历 toolbox 下全部 .m（Engine::mount_toolbox 运行期逐目录 addpath 的就是这棵树）
//   manifest 行 = "<相对路径相对项目根，正斜杠>\t<bytes>\t<sha256大写>"，按 relpath 升序
//   manifest digest = sha256( 各行以 \n 连接 + 末尾 \n )，大写
const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");

const root = "F:\\软件开发\\TensorLab";
const [, , T = "T_UNNAMED", outFile = "TREE.txt"] = process.argv;

function walk(dir, acc) {
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) walk(p, acc);
    else if (e.isFile() && e.name.endsWith(".m")) acc.push(p);
  }
  return acc;
}

const files = walk(path.join(root, "toolbox"), []).sort();
const rows = files.map((p) => {
  const b = fs.readFileSync(p);
  return {
    rel: path.relative(root, p).split(path.sep).join("/"),
    bytes: b.length,
    sha: crypto.createHash("sha256").update(b).digest("hex").toUpperCase(),
  };
});
const manifest = rows.map((r) => `${r.rel}\t${r.bytes}\t${r.sha}`).join("\n") + "\n";
const digest = crypto.createHash("sha256").update(manifest, "utf8").digest("hex").toUpperCase();

const byDir = new Map();
for (const r of rows) {
  const d = path.posix.dirname(r.rel) + "/";
  byDir.set(d, (byDir.get(d) || 0) + 1);
}
const dirs = [...byDir.keys()].sort();

const lines = [];
lines.push(`# ${T} —— toolbox/**/*.m 树指纹`);
lines.push("");
lines.push(`- 采集时间（本地 UTC+8）：${new Date().toLocaleString("zh-CN", { hour12: false })}`);
lines.push(`- 采集命令：node docs/review/2026-12-09-p0-elfun-2/probes/tree_digest.cjs ${T} <本文件>`);
lines.push(`- 扫描根：${root}\\toolbox\\**\\*.m（Engine::mount_toolbox 逐目录 addpath 的那棵树）`);
lines.push(`- **.m 总数：${rows.length}**`);
lines.push(`- **分目录计数（${dirs.length} 个目录）：**`);
for (const d of dirs) lines.push(`  - ${d} ${byDir.get(d)}`);
lines.push("");
lines.push(`- **manifest digest (sha256, ${T})：\`${digest}\`**`);
const mj = path.join(root, "tests/toolbox_cases/elfun.json");
const mjb = fs.readFileSync(mj);
lines.push(`- 配套用例文件：tests/toolbox_cases/elfun.json ${mjb.length} B / \`${crypto.createHash("sha256").update(mjb).digest("hex").toUpperCase()}\``);
const exe = path.join(root, "target/artifacts/tensorlab-v2final-C6BAF980-20261208-220605.exe");
const eb = fs.readFileSync(exe);
const est = fs.statSync(exe);
lines.push(`- 配套 bin：target/artifacts/tensorlab-v2final-C6BAF980-20261208-220605.exe ${eb.length} B / \`${crypto.createHash("sha256").update(eb).digest("hex").toUpperCase()}\` / mtime ${est.mtime.toISOString()}`);
lines.push("");
lines.push(`## manifest（${rows.length} 行：相对路径 \\t bytes \\t sha256）`);
for (const r of rows) lines.push(`${r.rel}\t${r.bytes}\t${r.sha}`);
fs.writeFileSync(outFile, lines.join("\n") + "\n", "utf8");
console.log(`${T} files=${rows.length} dirs=${dirs.length} digest=${digest} -> ${outFile}`);

// 校验：同一批 529 个 toolbox .m，两种排序口径的 manifest digest 分别是多少
const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");
const root = "F:\\软件开发\\TensorLab";
function walk(d, acc) {
  for (const e of fs.readdirSync(d, { withFileTypes: true })) {
    const p = path.join(d, e.name);
    if (e.isDirectory()) walk(p, acc);
    else if (e.isFile() && e.name.endsWith(".m")) acc.push(p);
  }
  return acc;
}
const files = walk(path.join(root, "toolbox"), []);
const row = (p) => {
  const b = fs.readFileSync(p);
  return `${path.relative(root, p).split(path.sep).join("/")}\t${b.length}\t${crypto.createHash("sha256").update(b).digest("hex").toUpperCase()}`;
};
const byAbs = files.slice().sort();
const byRelFwd = files.slice().sort((a, b) => {
  const ra = path.relative(root, a).split(path.sep).join("/");
  const rb = path.relative(root, b).split(path.sep).join("/");
  return ra < rb ? -1 : ra > rb ? 1 : 0;
});
const h = (arr) => crypto.createHash("sha256").update(arr.map(row).join("\n") + "\n", "utf8").digest("hex").toUpperCase();
console.log(`files=${files.length}`);
console.log(`ABS_PATH_SORT   = ${h(byAbs)}`);
console.log(`REL_FWD_SORT    = ${h(byRelFwd)}`);
console.log(`SAME_ORDER=${byAbs.join("|") === byRelFwd.join("|")}`);
// 找出首个顺序分歧点
for (let i = 0; i < byAbs.length; i++) {
  if (byAbs[i] !== byRelFwd[i]) {
    console.log(`FIRST_DIVERGENCE index=${i}`);
    console.log(`  abs: ${path.relative(root, byAbs[i])}`);
    console.log(`  rel: ${path.relative(root, byRelFwd[i])}`);
    break;
  }
}

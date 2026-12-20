// 历史副本核查：dist/*/toolbox 与 frozen/*/toolbox 下是否存在 elfun 26 函数的同名 .m，及与主树是否同内容
const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");
const ROOT = "F:\\软件开发\\TensorLab";
const OUT = path.join(ROOT, "docs\\review\\2026-12-09-p0-elfun-3\\probes\\LEGACY_TOOLBOX_CENSUS.txt");

const ELFUN = ["acosd","asind","acot","acotd","acoth","acsc","acscd","acsch","asec","asecd","asech",
  "atan2d","atand","cot","cotd","coth","csc","cscd","csch","nthroot","reallog","realpow","sec","secd","sech","cplxpair"];

const sha = (p) => crypto.createHash("sha256").update(fs.readFileSync(p)).digest("hex").toUpperCase();
function walk(dir, acc) {
  if (!fs.existsSync(dir)) return acc;
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) {
      if (e.name.startsWith(".")) continue;
      walk(p, acc);
    } else if (e.name.toLowerCase().endsWith(".m")) acc.push(p);
  }
  return acc;
}
function rel(p) { return path.relative(ROOT, p).replace(/\\/g, "/"); }

// 主树 toolbox 下的基名 -> {rel, bytes, sha}
const mainFiles = walk(path.join(ROOT, "toolbox"), []);
const mainByBase = new Map();
for (const p of mainFiles) {
  const base = path.basename(p, path.extname(p)).toLowerCase();
  if (!mainByBase.has(base)) mainByBase.set(base, []);
  mainByBase.get(base).push(p);
}

const LEGACY = [
  "dist\\tensorlab-0.3.0-windows-x64\\toolbox",
  "dist\\tensorlab-0.2.1-windows-x64\\toolbox",
  "frozen\\v0.2.0\\toolbox",
  "frozen\\v0.1.0\\toolbox",
];

const L = [];
const P = (s) => L.push(s);
P("# 历史副本核查（dist/*/toolbox、frozen/*/toolbox 是否含 elfun 26 函数同名 .m）");
P("# 生成器：docs/review/2026-12-09-p0-elfun-3/probes/legacy_toolbox_census.cjs");
P("");

// 0. 四个候选根是否存在 + .m 计数
P("## 0. 候选根存在性与规模");
for (const d of LEGACY) {
  const abs = path.join(ROOT, d);
  const ex = fs.existsSync(abs);
  const files = ex ? walk(abs, []) : [];
  P(`- ${d.replace(/\\/g, "/")}: exists=${ex} mFiles=${files.length}`);
  if (ex) {
    const dirs = new Set(files.map((p) => path.dirname(p)));
    P(`    dirs=${dirs.size}`);
  }
}
P("");

// 1. 每个候选根里，elfun 26 函数的同名文件命中情况 + 与主树比
for (const d of LEGACY) {
  const abs = path.join(ROOT, d);
  if (!fs.existsSync(abs)) continue;
  const files = walk(abs, []);
  const byBase = new Map();
  for (const p of files) {
    const base = path.basename(p, path.extname(p)).toLowerCase();
    if (!byBase.has(base)) byBase.set(base, []);
    byBase.get(base).push(p);
  }
  P(`## 1. ${d.replace(/\\/g, "/")} 的 elfun 同名命中`);
  let hit = 0, same = 0, diff = 0, noMain = 0;
  for (const fn of ELFUN) {
    const hits = byBase.get(fn.toLowerCase()) || [];
    if (hits.length === 0) continue;
    hit++;
    for (const h of hits) {
      const hsha = sha(h);
      const mains = mainByBase.get(fn.toLowerCase()) || [];
      const mrel = mains.map((m) => rel(m)).join(",");
      const msha = mains.length ? sha(mains[0]) : null;
      const verdict = msha === null ? "主树无此函数" : msha === hsha ? "同内容" : "内容不同";
      if (verdict === "同内容") same++; else if (verdict === "内容不同") diff++; else noMain++;
      P(`  ${fn}: ${rel(h)} (${fs.statSync(h).size} B / ${hsha.slice(0, 12)}…) vs 主树 ${mrel || "(无)"} => ${verdict}`);
    }
  }
  P(`- 小结：命中函数数 ${hit}；同内容 ${same}；内容不同 ${diff}；主树无此函数 ${noMain}`);
  P("");
}

// 2. 主树 elfun 26 函数在候选根里"缺失"的情况（缺失=若从该根启动，该函数解析不到替身）
P("## 2. 若从各候选根启动，elfun 26 函数里「会解析不到替身」的函数数");
for (const d of LEGACY) {
  const abs = path.join(ROOT, d);
  const files = fs.existsSync(abs) ? walk(abs, []) : [];
  const bases = new Set(files.map((p) => path.basename(p, path.extname(p)).toLowerCase()));
  const missing = ELFUN.filter((f) => !bases.has(f.toLowerCase()));
  P(`- ${d.replace(/\\/g, "/")}: 缺 ${missing.length}/26 => ${missing.length ? missing.join(",") : "(无缺失)"}`);
}
P("");

// 3. secd / sech 专项（本批两个函数的旧副本是否会让 200/0 变成假绿）
P("## 3. 本批 secd / sech 专专项");
for (const fn of ["secd", "sech"]) {
  for (const d of LEGACY) {
    const abs = path.join(ROOT, d);
    const files = fs.existsSync(abs) ? walk(abs, []) : [];
    const hits = files.filter((p) => path.basename(p, path.extname(p)).toLowerCase() === fn);
    if (hits.length === 0) { P(`- ${fn} @ ${d.replace(/\\/g, "/")}: 无`); continue; }
    for (const h of hits) {
      const sz = fs.statSync(h).size;
      const hsha = sha(h);
      const nowsha = sha(path.join(ROOT, "toolbox", "ml-elfun", fn + ".m"));
      P(`- ${fn} @ ${rel(h)}: ${sz} B / ${hsha}`);
      P(`    主树 toolbox/ml-elfun/${fn}.m: ${fs.statSync(path.join(ROOT, "toolbox", "ml-elfun", fn + ".m")).size} B / ${nowsha} => ${hsha === nowsha ? "同内容" : "内容不同（旧实现）"}`);
    }
  }
}
P("");
P("## 4. 判定要点");
P("- 若某候选根含**旧实现**的同名 secd.m/sech.m：从该根启动会挂旧实现，本批 2 条新用例会**变红（假红）**，不是假绿；");
P("- 若某候选根**缺**该函数：会解析到 builtin 或报未定义，属于**假红/崩溃**风险，同样不是假绿；");
P("- 真正让 200/0 变成「假绿」的只有一种情形：门禁脚本被指到**含新实现的另一份副本**（本仓库不存在这种副本）；");
P("- 因此门禁必须固定 `target\\artifacts\\<anchor>.exe` + cwd=仓库根，并显式断言 `TL_TOOLBOX_DIR` 未设置。");

// 5. 非 elfun 的总体重合：历史副本与主树 toolbox 的基名交集 / 内容差异
P("## 5. 历史副本 vs 主树 toolbox 的总体重合（不只 elfun）");
for (const d of LEGACY) {
  const abs = path.join(ROOT, d);
  if (!fs.existsSync(abs)) { P(`- ${d.replace(/\\/g, "/")}: 根不存在`); continue; }
  const files = walk(abs, []);
  const byBase = new Map();
  for (const p of files) {
    const base = path.basename(p, path.extname(p)).toLowerCase();
    if (!byBase.has(base)) byBase.set(base, []);
    byBase.get(base).push(p);
  }
  let inter = 0, sameCnt = 0, diffCnt = 0, notInMain = 0;
  const diffSamples = [];
  for (const [base, ps] of byBase) {
    const mains = mainByBase.get(base);
    if (!mains) { notInMain++; continue; }
    inter++;
    const hsha = sha(ps[0]);
    const msha = sha(mains[0]);
    if (hsha === msha) sameCnt++;
    else { diffCnt++; if (diffSamples.length < 8) diffSamples.push(`${base}(旧${path.basename(path.dirname(ps[0]))})`); }
  }
  P(`- ${d.replace(/\\/g, "/")}: 基名 ${byBase.size}，与主树交集 ${inter}（同内容 ${sameCnt} / 内容不同 ${diffCnt}），主树无此名 ${notInMain}`);
  if (diffSamples.length) P(`    内容不同样例：${diffSamples.join(" ")}`);
}
P("");

fs.writeFileSync(OUT, L.join("\n") + "\n", "utf8");
console.log(`written -> ${OUT} lines=${L.length}`);

#!/usr/bin/env node
/**
 * 抽取内核宏注册名 → 源文件（与 docs/parity-base-matlab.md §1.4 的 perl 口径同源，只是改用 Node 实现，
 * 以免依赖 perl / POSIX find；**只读之外部 crate 源码**）。
 *
 * 口径：在 runmat-runtime-0.6.2 的 src/builtins/**\/*.rs 里找
 *   #[runtime_builtin(...)] / #[runmat_macros::runtime_builtin(...)]
 * 块内 name = "X"，输出 X → 相对文件路径（同名多文件时取第一个并全部登记）。
 *
 * 用法：node tools/analysis/parity_kernel_index.cjs [--out <json>]
 */
const fs = require("node:fs");
const path = require("node:path");
const os = require("node:os");

const ROOT = "F:/软件开发/TensorLab";
const REGISTRY = path.join(os.homedir(), ".cargo/registry/src/rsproxy.cn-e3de039b2554c837");
const CRATES = ["runmat-runtime-0.6.2", "runmat-builtins-0.6.2"];

function arg(name, dflt) {
  const i = process.argv.indexOf(`--${name}`);
  return i >= 0 && process.argv[i + 1] ? process.argv[i + 1] : dflt;
}
const outPath = path.resolve(arg("out", path.join(ROOT, "docs/review/2026-12-08-parity-refresh/kernel_index.json")));

function walk(dir, acc = []) {
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) walk(p, acc);
    else if (e.name.endsWith(".rs")) acc.push(p);
  }
  return acc;
}

const index = {}; // name -> [ {crate, file} ]
const perFile = [];
let attrBlocks = 0;
for (const crate of CRATES) {
  const base = path.join(REGISTRY, crate);
  if (!fs.existsSync(base)) continue;
  const srcRoot = path.join(base, "src");
  for (const f of walk(srcRoot)) {
    const txt = fs.readFileSync(f, "utf8");
    // 属性块：从 #[...runtime_builtin( 起到对应 )] 结束，宽松匹配到下一个 "]"
    // 注意：属性块内部含嵌套括号调用（type_resolver(...)/descriptor(...)），实测单块可超 500 字符，
    // 上限给到 4000 并保持惰性匹配，避免把相邻属性块吞进来。
    const re = /#\[(?:runmat_macros::)?runtime_builtin\(([\s\S]{0,4000}?)\)\]/g;
    let m;
    let hits = 0;
    while ((m = re.exec(txt))) {
      attrBlocks++;
      const nameRe = /\bname\s*=\s*"([A-Za-z0-9_]+)"/g;
      let nm;
      while ((nm = nameRe.exec(m[1]))) {
        const name = nm[1];
        const rel = path.relative(base, f).replace(/\\/g, "/");
        (index[name] = index[name] || []).push({ crate, file: rel });
        hits++;
      }
    }
    if (hits) perFile.push({ crate, file: path.relative(base, f).replace(/\\/g, "/"), names: hits });
  }
}

const names = Object.keys(index).sort();
const result = {
  registry_root: REGISTRY,
  crates_scanned: CRATES.filter((c) => fs.existsSync(path.join(REGISTRY, c))),
  attr_blocks: attrBlocks,
  unique_names: names.length,
  files_with_hits: perFile.length,
  index,
};
fs.mkdirSync(path.dirname(outPath), { recursive: true });
fs.writeFileSync(outPath, JSON.stringify(result, null, 2), "utf8");
console.log(JSON.stringify({ out: outPath, crates: result.crates_scanned, attr_blocks: attrBlocks, unique_names: names.length, files_with_hits: perFile.length }, null, 2));

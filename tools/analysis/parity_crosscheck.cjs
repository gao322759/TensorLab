#!/usr/bin/env node
/**
 * 交叉核对（只读）：把 1028 条「未实现」名单与内核宏注册表名索引求交，
 * 并打印抽检里那条被 §1.5 规则判成「未实现」的 `Inf` 的现状，供报告定性。
 *
 * 用法：node tools/analysis/parity_crosscheck.cjs
 */
const fs = require("node:fs");
const path = require("node:path");
const ROOT = "F:/软件开发/TensorLab";
const OUT = path.join(ROOT, "docs/review/2026-12-08-parity-refresh");

const data = JSON.parse(fs.readFileSync(path.join(OUT, "parity_rows.json"), "utf8"));
const kernel = JSON.parse(fs.readFileSync(path.join(OUT, "kernel_index.json"), "utf8"));
const a = JSON.parse(fs.readFileSync(path.join(OUT, "analysis-unimpl.json"), "utf8"));

const unimplNames = data.rows.filter((r) => r.status === "未实现").map((r) => r.name);
const kSet = kernel.index;
const overlap = unimplNames.filter((n) => kSet[n]);
const docRow = (n) => data.rows.filter((r) => r.name === n).map((r) => ({ ln: r.ln, category: r.category, status: r.status, impl: r.impl }));

console.log(
  JSON.stringify(
    {
      kernel_index_unique_names: kernel.unique_names,
      kernel_index_crates: kernel.crates_scanned,
      unimpl_names: unimplNames.length,
      overlap_unimpl_vs_kernel_registry: overlap.length,
      overlap_sample: overlap.slice(0, 40).map((n) => ({ name: n, files: kSet[n].slice(0, 2) })),
      counts: a.counts,
      y_list: a.y,
      z_list: a.z,
      inf_doc_rows: docRow("Inf"),
      inf_kernel_files: kSet["Inf"] || null,
      license_doc_rows: docRow("license"),
      license_kernel_files: kSet["license"] || null,
    },
    null,
    2
  )
);

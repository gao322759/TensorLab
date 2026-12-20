#!/usr/bin/env node
/**
 * TL-PREMISE-AUDIT 证据汇总：把 raw\ 下所有 PA_*.json 汇成一张表（**只搬事实，不判定**）。
 * 输出 raw\premise-audit-aggregate.tsv（已存在即拒绝）。
 */
const fs = require("node:fs");
const path = require("node:path");

const root = path.resolve(__dirname, "..", "..");
const rawDir = path.join(root, "docs", "review", "2026-12-08-premise-audit", "raw");
const out = path.join(rawDir, "premise-audit-aggregate.tsv");
if (fs.existsSync(out)) {
  console.error(`REFUSE OVERWRITE: ${out}`);
  process.exit(2);
}
const files = fs
  .readdirSync(rawDir)
  .filter((f) => /^PA_.*\.json$/.test(f))
  .sort();
const rows = [
  ["id", "exit", "wall_ms", "stdout_bytes", "stdout_sha256", "stderr_bytes", "stderr_sha256", "exe_bytes", "exe_sha256", "premise"].join("\t"),
];
for (const f of files) {
  const j = JSON.parse(fs.readFileSync(path.join(rawDir, f), "utf8"));
  rows.push(
    [
      j.id,
      j.exit,
      j.wall_ms,
      j.stdout.bytes,
      j.stdout.sha256,
      j.stderr.bytes,
      j.stderr.sha256,
      j.bin.bytes,
      j.bin.sha256,
      (j.premise || "").replace(/\t/g, " "),
    ].join("\t")
  );
}
fs.writeFileSync(out, rows.join("\n") + "\n", "utf8");
const byExe = new Map();
for (const f of files) {
  const j = JSON.parse(fs.readFileSync(path.join(rawDir, f), "utf8"));
  byExe.set(j.bin.sha256, (byExe.get(j.bin.sha256) || 0) + 1);
}
console.log(`cells=${files.length} -> ${out}`);
for (const [k, v] of byExe) console.log(`exe_sha=${k} cells=${v}`);

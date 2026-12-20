#!/usr/bin/env node
/**
 * TL-PREMISE-AUDIT 附件表生成器：从 raw\ 的 48 份 <id>.json **直接生成**全格三元组表，
 * 注入 REPORT.md 的 <!-- AGGREGATE-TABLE --> 标记处。
 * 纪律：不手抄任何 sha；标记已消失或已注入过即拒绝（防止重复/覆盖）。
 */
const fs = require("node:fs");
const path = require("node:path");

const root = path.resolve(__dirname, "..", "..");
const dir = path.join(root, "docs", "review", "2026-12-08-premise-audit");
const rawDir = path.join(dir, "raw");
const reportPath = path.join(dir, "REPORT.md");

const files = fs.readdirSync(rawDir).filter((f) => /^PA_.*\.json$/.test(f)).sort();
const recs = files.map((f) => JSON.parse(fs.readFileSync(path.join(rawDir, f), "utf8")));

const order = (id) => {
  const m = [
    [/^PA_I\d$/, 1],
    [/^PA_C\d\d$/, 2],
    [/^PA_G\d$/, 3],
    [/^PA_M1$/, 4],
    [/^PA_E\d$/, 5],
    [/^PA_M\d$/, 6],
    [/^PA_N[AB]\d$/, 7],
    [/^PA_N2[AB]\d$/, 8],
    [/^PA_ANS_TL$/, 9],
    [/^PA_ANS_ML$/, 10],
    [/^PA_ML_TRUTH$/, 11],
    [/^PA_TRY\d$/, 12],
    [/^PA_DIR[AB]\d$/, 13],
    [/^PA_DIRA_/, 14],
  ];
  for (const [re, n] of m) if (re.test(id)) return n;
  return 99;
};
recs.sort((a, b) => order(a.id) - order(b.id) || a.id.localeCompare(b.id));

const rows = [
  "| 格 | exit | wall_ms | stdout B | stdout sha256 | stderr B | stderr sha256 | exe sha256 |",
  "|---|---:|---:|---:|---|---:|---|---|",
];
for (const r of recs) {
  rows.push(
    `| \`${r.id}\` | ${r.exit} | ${r.wall_ms} | ${r.stdout.bytes} | \`${r.stdout.sha256}\` | ${r.stderr.bytes} | \`${r.stderr.sha256}\` | \`${r.bin.sha256}\` |`
  );
}
const table = rows.join("\n");

let report = fs.readFileSync(reportPath, "utf8");
const marker = "<!-- AGGREGATE-TABLE -->";
if (!report.includes(marker)) {
  console.error("REFUSE: marker not found (already injected?)");
  process.exit(2);
}
if (report.includes("| 格 | exit | wall_ms | stdout B |")) {
  console.error("REFUSE: table already present");
  process.exit(2);
}
report = report.replace(marker, table);
fs.writeFileSync(reportPath, report, "utf8");
console.log(`injected rows=${recs.length} -> ${reportPath}`);

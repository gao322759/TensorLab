#!/usr/bin/env node
/**
 * 汇总本轮取证面的机械事实（批次、exit、原始字节数、sha 数），供报告引用；
 * 所有数字来自文件，不手敲。
 */
const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");
const ROOT = "F:/软件开发/TensorLab";
const OUT = path.join(ROOT, "docs/review/2026-12-08-parity-refresh");

const full = JSON.parse(fs.readFileSync(path.join(OUT, "probe-results-full.json"), "utf8"));
const spot = JSON.parse(fs.readFileSync(path.join(OUT, "probe-results-spot.json"), "utf8"));
const rawDir = path.join(OUT, "raw");
const rawFiles = fs.readdirSync(rawDir);
let rawBytes = 0;
for (const f of rawFiles) rawBytes += fs.statSync(path.join(rawDir, f)).size;
const probeFiles = fs.readdirSync(path.join(OUT, "probes"));

const batches = [...full.batches, ...spot.batches];
const nonzero = batches.filter((b) => b.exit_code !== 0);
const captureFail = batches.filter((b) => b.capture_error);

// 探针 .m 汇总指纹（全部探针脚本一起算一个 sha，便于复核"我跑的就是这些"）
const probeList = probeFiles.sort();
const joined = probeList.map((f) => f + "\u0000" + crypto.createHash("sha256").update(fs.readFileSync(path.join(OUT, "probes", f))).digest("hex").toUpperCase()).join("\n");
const probesDigest = crypto.createHash("sha256").update(joined, "utf8").digest("hex").toUpperCase();

console.log(
  JSON.stringify(
    {
      unimpl_batches: full.batches.length,
      unimpl_records: full.records.length,
      unimpl_missing_initial: full.missing.length,
      spot_batches: spot.batches.length,
      spot_records: spot.records.length,
      batch_kinds: full.batches.reduce((a, b) => ((a[b.kind] = (a[b.kind] || 0) + 1), a), {}),
      nonzero_exit_batches: nonzero.map((b) => ({ id: b.id, exit: b.exit_code })),
      capture_failures: captureFail.length,
      total_elapsed_ms_full: full.batches.reduce((a, b) => a + (b.elapsed_ms || 0), 0),
      raw_dir_files: rawFiles.length,
      raw_dir_bytes: rawBytes,
      probe_files: probeList.length,
      probes_digest_sha256: probesDigest,
      max_stdout_bytes: Math.max(...batches.map((b) => b.stdout_bytes || 0)),
    },
    null,
    2
  )
);

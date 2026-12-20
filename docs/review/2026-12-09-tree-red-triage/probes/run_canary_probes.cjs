// 逐 (exe × 探针) 采集 stdout/stderr 原始字节，写成 .out.bin/.err.bin + .json
// 用法: node docs\review\2026-12-09-tree-red-triage\probes\run_canary_probes.cjs
// 纪律: encoding:null 取原始字节（PowerShell 5.1 的 > 会写 UTF-16LE，禁用）；TEMP/TMP 指到 F:。
const { spawnSync } = require("node:child_process");
const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");

const root = process.cwd();
const outDir = path.join(root, "docs", "review", "2026-12-09-tree-red-triage", "raw");
fs.mkdirSync(outDir, { recursive: true });

const EXES = [
  ["OLD1207", "target/artifacts/tensorlab-printfg-614f2b43-20261207-211112.exe"],
  ["BUILD4", "target/artifacts/tensorlab-build4-preserved-20261208-053516.exe"],
  ["V2FINAL", "target/artifacts/tensorlab-v2final-C6BAF980-20261208-220605.exe"],
];
const PROBES = [
  ["C1", "docs/review/2026-12-09-tree-red-triage/probes/c1_tf2ss_companion.m"],
  ["C2", "docs/review/2026-12-09-tree-red-triage/probes/c2_ss2tf_roundtrip.m"],
  ["C3", "docs/review/2026-12-09-tree-red-triage/probes/c3_c2d_zoh_scalar.m"],
  ["C4", "docs/review/2026-12-09-tree-red-triage/probes/c4_prop_disambig.m"],
];

const sha = (b) => crypto.createHash("sha256").update(b).digest("hex").toUpperCase();
const env = { ...process.env, TEMP: "F:\\软件开发\\TensorLab\\target\\tmp", TMP: "F:\\软件开发\\TensorLab\\target\\tmp" };

const rows = [];
for (const [exeTag, exeRel] of EXES) {
  const exeAbs = path.join(root, exeRel);
  const exeStat = fs.statSync(exeAbs);
  const exeSha = sha(fs.readFileSync(exeAbs));
  for (const [probeTag, probeRel] of PROBES) {
    const probeAbs = path.join(root, probeRel);
    const r = spawnSync(exeAbs, ["run", probeAbs, "--timeout-ms", "60000"], {
      encoding: null, env, cwd: root, stdio: ["ignore", "pipe", "pipe"], timeout: 180000, windowsHide: true,
    });
    const out = r.stdout || Buffer.alloc(0);
    const err = r.stderr || Buffer.alloc(0);
    const tag = `${probeTag}_${exeTag}`;
    fs.writeFileSync(path.join(outDir, `canary-${tag}.out.bin`), out);
    fs.writeFileSync(path.join(outDir, `canary-${tag}.err.bin`), err);
    fs.writeFileSync(path.join(outDir, `canary-${tag}.json`), JSON.stringify({
      probe: probeRel, exe: exeRel, exe_bytes: exeStat.size, exe_sha256: exeSha,
      exit: r.status, signal: r.signal, out_bytes: out.length, out_sha256: sha(out),
      err_bytes: err.length, err_sha256: sha(err),
    }, null, 2) + "\n");
    const outText = out.toString("utf8").replace(/\r/g, "\\r").replace(/\n/g, " | ");
    const errText = err.toString("utf8").replace(/\r/g, "\\r").replace(/\n/g, " | ");
    rows.push({ tag, exit: r.status, out_bytes: out.length, out_sha: sha(out), err_bytes: err.length, err_sha: sha(err), outText, errText });
    console.log(`[${tag}] exit=${r.status} out=${out.length}B err=${err.length}B`);
    if (outText) console.log("   OUT: " + outText.slice(0, 400));
    if (errText) console.log("   ERR: " + errText.slice(0, 700));
  }
}
console.log("\n=== manifest ===");
console.log("tag\texit\tout_bytes\tout_sha256\terr_bytes\terr_sha256");
for (const r of rows) console.log(`${r.tag}\t${r.exit}\t${r.out_bytes}\t${r.out_sha}\t${r.err_bytes}\t${r.err_sha}`);

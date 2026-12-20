// 5 条 adversarial 红项的 exe 级复现（不是 cargo test，是把测试脚本原样喂给 CLI）。
// 目的：在 3 颗构建上跑同一脚本，看「runtime 侧行为」是否随构建变化（.m 侧从盘上挂载，三颗 exe 共享同一份）。
// 用法: node docs\review\2026-12-09-tree-red-triage\probes\run_adversarial_probes.cjs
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
  ["C5", "docs/review/2026-12-09-tree-red-triage/probes/c5_fmincon_infeasible.m"],
  ["C6", "docs/review/2026-12-09-tree-red-triage/probes/c6_batch_optimizers.m"],
  ["C7", "docs/review/2026-12-09-tree-red-triage/probes/c7_c2d_repeated_poles.m"],
  ["C8", "docs/review/2026-12-09-tree-red-triage/probes/c8_c2d_d2c_d2d.m"],
  ["C9", "docs/review/2026-12-09-tree-red-triage/probes/c9_freqs_combined.m"],
  ["C10", "docs/review/2026-12-09-tree-red-triage/probes/c10_freqs_single_a.m"],
  ["C11", "docs/review/2026-12-09-tree-red-triage/probes/c11_freqs_single_b.m"],
];

const sha = (b) => crypto.createHash("sha256").update(b).digest("hex").toUpperCase();
const env = { ...process.env, TEMP: "F:\\软件开发\\TensorLab\\target\\tmp", TMP: "F:\\软件开发\\TensorLab\\target\\tmp" };

const rows = [];
for (const [exeTag, exeRel] of EXES) {
  const exeAbs = path.join(root, exeRel);
  const exeSha = sha(fs.readFileSync(exeAbs));
  for (const [probeTag, probeRel] of PROBES) {
    const r = spawnSync(exeAbs, ["run", path.join(root, probeRel), "--timeout-ms", "120000"], {
      encoding: null, env, cwd: root, stdio: ["ignore", "pipe", "pipe"], timeout: 240000, windowsHide: true,
    });
    const out = r.stdout || Buffer.alloc(0);
    const err = r.stderr || Buffer.alloc(0);
    const tag = `adv-${probeTag}_${exeTag}`;
    fs.writeFileSync(path.join(outDir, `${tag}.out.bin`), out);
    fs.writeFileSync(path.join(outDir, `${tag}.err.bin`), err);
    fs.writeFileSync(path.join(outDir, `${tag}.json`), JSON.stringify({
      probe: probeRel, exe: exeRel, exe_sha256: exeSha,
      exit: r.status, signal: r.signal,
      out_bytes: out.length, out_sha256: sha(out),
      err_bytes: err.length, err_sha256: sha(err),
    }, null, 2) + "\n");
    const one = (b) => b.toString("utf8").replace(/\r/g, "").replace(/\n/g, " | ").trim();
    rows.push({ tag, exit: r.status, out, err, outText: one(out), errText: one(err) });
    console.log(`[${tag}] exit=${r.status} out=${out.length}B err=${err.length}B`);
    if (rows[rows.length - 1].outText) console.log("   OUT: " + rows[rows.length - 1].outText.slice(0, 500));
    if (rows[rows.length - 1].errText) console.log("   ERR: " + rows[rows.length - 1].errText.slice(0, 500));
  }
}

// 逐探针比较三颗 exe 的 stdout/stderr（stderr 先 mask 掉 [VM n ms] 计时）
const mask = (s) => s.replace(/\[VM [0-9.]+ ms\]/g, "[VM MASKED]");
console.log("\n=== cross-build equality (stderr masked for [VM n ms]) ===");
for (const [probeTag] of PROBES) {
  const group = rows.filter((r) => r.tag.startsWith(`adv-${probeTag}_`));
  const outs = new Set(group.map((r) => sha(r.out)));
  const errs = new Set(group.map((r) => sha(Buffer.from(mask(r.err.toString("utf8")), "utf8"))));
  const exits = new Set(group.map((r) => r.exit));
  console.log(`${probeTag}\tstdout_identical=${outs.size === 1}\tstderr_identical_masked=${errs.size === 1}\texit_identical=${exits.size === 1}\texits=[${[...exits].join(",")}]`);
}

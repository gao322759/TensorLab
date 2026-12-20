// 验证「变异体相对主树只改一处语义」：把追加的 MUTANT 块剥掉后应与主树 .m 逐字节相同。
// 用法：node docs\review\2026-12-09-p0-elfun-1\probes\verify_mutants_single_change.cjs
const fs = require("node:fs");
const path = require("node:path");
const MAIN = "toolbox/ml-elfun";
const MUT = "docs/review/2026-12-09-p0-elfun-1/mutants";
const FNS = ["acot", "acotd", "acoth", "acsch", "asech", "acsc", "acscd", "asec", "asecd"];
let ok = 0;
for (const f of FNS) {
  const main = fs.readFileSync(path.join(MAIN, f + ".m"), "utf8");
  const mut = fs.readFileSync(path.join(MUT, f + ".m"), "utf8");
  const i = mut.indexOf("    % ==== MUTANT");
  if (i < 0) { console.log(f + " NO-MARKER"); continue; }
  const rest = mut.slice(i);
  const j = rest.indexOf("\n", rest.lastIndexOf("    end"));
  const block = rest.slice(0, j + 1);
  const stripped = mut.slice(0, i) + mut.slice(i + block.length);
  const same = stripped === main;
  if (same) ok += 1;
  console.log(`${f} only_block_removed_equals_main=${same} block_lines=${block.split("\n").length - 1} block_bytes=${Buffer.byteLength(block)}`);
}
console.log(`ALL_OK=${ok}/${FNS.length}`);

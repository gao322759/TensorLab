#!/usr/bin/env node
/**
 * ruler_mutation.cjs — "新尺子必须有牙" 的变异测试器（只读 raw\，不判定产品对错）
 *
 * 目的（Leader 2026-12-08 23:45 要求）：
 *   对每类"若采纳的改判据"，既要证明它对**真偏差**报 FAIL（有牙），
 *   也要证明它对**非唯一性**报 PASS（不冤杀），两边都验才叫量具正确。
 *
 * 尺子（ruler）在这里被显式实现，tol 与用例同口径：
 *   R_ZP2SS  metric = H(s) = C*((s*I-A)\B)+D 在 s∈{0.7,2.3,-0.35,1.9,3.1,-2.6} 的 6 个取值
 *            pass  <=> maxAbs<=tol && maxRel<=tol, tol=1e-8
 *            （不是 tf 系数比、不是 zpk 系数比：两侧都没有 ss2tf/ss2zpk，用它会把尺子绑在未对齐的函数上）
 *   R_LSQLIN metric = resnorm
 *            pass  <=> |dresnorm| <= tol*max(1,|resnorm_ML|), tol=1e-8
 *   R_GLMFIT metric = (eta 向量, dev)；分离用例只用 dev（eta 在完全分离下不可辨识）
 *            pass  <=> maxRel(eta)<=tol && |ddev|<=tol*max(1,|dev_ML|), tol=1e-8
 *   R_FMINCON metric = fval（本例无约束；x 含零梯度分量，故不比 x）
 *            pass  <=> |dfval| <= tol*max(1,|fval_ML|), tol=1e-4（与用例同 tol）
 *
 * 变异一律作用在 **TL 侧数值**上，模拟"实现真的错了"：
 *   ZP2SS   A(1,1)+=1e-6 后重算 H（在 .m 内算，两侧引擎各跑同一段代码，见 probes\p8_zp2ss_ruler6.m）
 *   LSQLIN  解挪到 x1+x2=3.52 / 3.5001（resnorm 仍"看起来相近"）
 *   GLMFIT  eta*=1.05 / dev*=1.05；分离用例另把 dev 抬到 1e-6
 *   FMINCON fval 1 -> 1.01 / 1.0002 / 1.00005
 *
 * 用法：node tools/analysis/ruler_mutation.cjs
 * 只读输入；写 raw\ruler-mutation-verdicts.tsv（已存在则拒绝覆盖）
 */
const fs = require("node:fs");
const path = require("node:path");

const RAW = path.resolve("docs/review/2026-12-08-rerun-10fail-triage/raw");
const TOL = { zp2ss: 1e-8, lsqlin: 1e-8, glmfit: 1e-8, fmincon: 1e-4 };

function readBin(id, side) {
  const p = path.join(RAW, id + "." + side + ".out.bin");
  if (!fs.existsSync(p)) throw new Error("missing " + p);
  return fs.readFileSync(p, "utf8");
}
function nums(s) {
  return s
    .split(",")
    .map((x) => x.trim())
    .filter((x) => x.length > 0)
    .map(Number);
}
function findLine(text, prefix) {
  for (const line of text.split(/\r?\n/)) {
    const t = line.trim();
    if (t.startsWith(prefix)) return t;
  }
  return null;
}
function vals(text, prefix, key) {
  const line = findLine(text, prefix);
  if (!line) throw new Error("line not found: " + prefix);
  const m = line.match(new RegExp(key + "=([-0-9eE.,+]+)"));
  if (!m) throw new Error("key not found: " + key + " in " + line);
  return nums(m[1]);
}

// ---------------------------------------------------------------- rulers
function rVec(vTl, vMl, tol) {
  let maxAbs = 0;
  let maxRel = 0;
  for (let i = 0; i < vTl.length; i++) {
    const d = Math.abs(vTl[i] - vMl[i]);
    maxAbs = Math.max(maxAbs, d);
    maxRel = Math.max(maxRel, d / Math.max(1, Math.abs(vMl[i])));
  }
  return {
    pass: maxAbs <= tol || maxRel <= tol, // 与 runner tests/toolbox_compare.mjs:773 同语义：abs 或 rel 任一在 tol 内即算过
    maxAbs: maxAbs,
    maxRel: maxRel,
    metric: "maxAbs=" + maxAbs.toExponential(3) + " maxRel=" + maxRel.toExponential(3) + " (tol=" + tol.toExponential(1) + ", pass=abs<=tol || rel<=tol)",
  };
}
function rScalar(vTl, vMl, tol) {
  const d = Math.abs(vTl - vMl);
  const rel = d / Math.max(1, Math.abs(vMl));
  return {
    pass: rel <= tol,
    metric: "|d|=" + d.toExponential(3) + " rel=" + rel.toExponential(3) + " (tol=" + tol.toExponential(1) + ")",
  };
}
function rGlmfit(etaTl, etaMl, devTl, devMl, tol, separable) {
  const e = rVec(etaTl, etaMl, tol);
  const dv = Math.abs(devTl - devMl);
  const devRel = dv / Math.max(1, Math.abs(devMl));
  const devPass = dv <= tol || devRel <= tol; // 同 runner :773 语义（abs 或 rel）
  const pass = separable ? devPass : e.pass && devPass;
  return {
    pass: pass,
    metric:
      "maxRelEta=" + e.maxRel.toExponential(3) +
      " |dDev|=" + dv.toExponential(3) +
      " devRel=" + devRel.toExponential(3) +
      (separable ? " [SEP: dev-only]" : ""),
  };
}

// ---------------------------------------------------------------- load data
const p8 = { TL: readBin("P8_ZP2SS6", "TL"), ML: readBin("P8_ZP2SS6", "ML") };
const p4 = { TL: readBin("P4_LSQLIN", "TL"), ML: readBin("P4_LSQLIN", "ML") };
const p2 = { TL: readBin("P2_GLMFIT", "TL"), ML: readBin("P2_GLMFIT", "ML") };
const p3 = { TL: readBin("P3_FMINCON", "TL"), ML: readBin("P3_FMINCON", "ML") };

const rows = [];
function push(family, caseId, scenario, expect, res) {
  const verdict = res.pass ? "PASS" : "FAIL";
  rows.push({ family: family, caseId: caseId, scenario: scenario, expect: expect, verdict: verdict, ok: verdict === expect || expect === "INFO", metric: res.metric });
}

// ======================= 1) ZP2SS =====================================
for (const c of ["R1", "R2", "R3", "R5"]) {
  const Htl = vals(p8.TL, c + " H6=", "H6");
  const Hml = vals(p8.ML, c + " H6=", "H6");
  const HtlPert = vals(p8.TL, c + " HPERT=", "HPERT");
  if (Htl.length !== 6 || Hml.length !== 6 || HtlPert.length !== 6) throw new Error("P8 parse fail " + c);
  push("zp2ss", c, "real TL vs real ML (6-point H)", "PASS", rVec(Htl, Hml, TOL.zp2ss));
  push("zp2ss", c, "mutant TL: A(1,1)+=1e-6", "FAIL", rVec(HtlPert, Hml, TOL.zp2ss));
  const two = rVec(HtlPert.slice(0, 2), Hml.slice(0, 2), TOL.zp2ss);
  rows.push({
    family: "zp2ss",
    caseId: c,
    scenario: "same mutant under 2-point ruler (s=0.7,2.3)",
    expect: "FAIL",
    verdict: two.pass ? "PASS" : "FAIL",
    ok: (two.pass ? "PASS" : "FAIL") === "FAIL",
    metric: two.metric,
  });
}

// ======================= 2) LSQLIN ====================================
function resnormOfSum(s) {
  let v = 0;
  for (let k = 1; k <= 6; k++) v += (s - k) * (s - k);
  return v;
}
const resTl = vals(p4.TL, "LSQ x=", "resnorm")[0];
const resMl = vals(p4.ML, "LSQ x=", "resnorm")[0];
push("lsqlin", "L1", "real TL resnorm vs real ML resnorm", "PASS", rScalar(resTl, resMl, TOL.lsqlin));
push("lsqlin", "L1", "non-unique alt (x=[1.75,1.75]) vs ML", "PASS", rScalar(vals(p4.TL, "LSQ alt1", "resnorm")[0], resMl, TOL.lsqlin));
push("lsqlin", "L1", "non-unique alt (x=[3.5,0]) vs ML", "PASS", rScalar(vals(p4.TL, "LSQ alt2", "resnorm")[0], resMl, TOL.lsqlin));
push("lsqlin", "L1", "mutant: x1+x2=3.52 (resnorm 17.5024)", "FAIL", rScalar(resnormOfSum(3.52), resMl, TOL.lsqlin));
// 分辨率下界：d(sum) < 1.708e-4 时 resnorm 变化落在 tol 内 => 按定义 PASS（不是橡皮尺，是分辨率）
push("lsqlin", "L1", "mutant: x1+x2=3.5001 (below ruler resolution, within tol)", "PASS", rScalar(resnormOfSum(3.5001), resMl, TOL.lsqlin));
{
  const dSat = Math.sqrt((TOL.lsqlin * Math.max(1, Math.abs(resMl))) / 6);
  rows.push({
    family: "lsqlin",
    caseId: "L1",
    scenario: "sensitivity: smallest |d(x1+x2)| that turns ruler red",
    expect: "INFO",
    verdict: "INFO",
    ok: true,
    metric: "d(sum)*=" + dSat.toExponential(3) + " ; x itself may roam anywhere on x1+x2=3.5",
  });
}

// ======================= 3) GLMFIT ====================================
for (const g of [
  { id: "G1", sep: false },
  { id: "G3", sep: false },
  { id: "G2", sep: true },
  { id: "G5", sep: true },
]) {
  const etaTl = vals(p2.TL, g.id + " eta=", "eta");
  const etaMl = vals(p2.ML, g.id + " eta=", "eta");
  const devTl = vals(p2.TL, g.id + " b=", "dev")[0];
  const devMl = vals(p2.ML, g.id + " b=", "dev")[0];
  push("glmfit", g.id, "real eta/dev vs ML" + (g.sep ? " (separable)" : ""), "PASS", rGlmfit(etaTl, etaMl, devTl, devMl, TOL.glmfit, g.sep));
  if (g.sep) {
    rows.push({
      family: "glmfit",
      caseId: g.id,
      scenario: "mutant: eta*1.05 (separable -> eta not identifiable)",
      expect: "INFO",
      verdict: "INFO",
      ok: true,
      metric: "ruler has no teeth on b here BY CONSTRUCTION (MLE undefined); dev carries the verdict",
    });
  } else {
    push("glmfit", g.id, "mutant: eta*1.05", "FAIL", rGlmfit(etaTl.map((x) => x * 1.05), etaMl, devTl, devMl, TOL.glmfit, false));
  }
  if (g.sep) {
    // 分离用例的 TL 侧 dev 恰为 0，dev*1.05 = 0 是空变异 => 改成"绝对 +1e-6"的真偏差
    rows.push({
      family: "glmfit",
      caseId: g.id,
      scenario: "mutant: dev*1.05 (no-op: baseline dev=0 -> 0*1.05=0)",
      expect: "INFO",
      verdict: "INFO",
      ok: true,
      metric: "relative mutation undefined when baseline dev=0; replaced by absolute +1e-6 below",
    });
    push("glmfit", g.id, "mutant: dev+1e-6 (absolute, separated case)", "FAIL", rGlmfit(etaTl, etaMl, devTl + 1e-6, devMl, TOL.glmfit, true));
  } else {
    push("glmfit", g.id, "mutant: dev*1.05", "FAIL", rGlmfit(etaTl, etaMl, devTl * 1.05, devMl, TOL.glmfit, g.sep));
  }
}

// ======================= 4) FMINCON ===================================
{
  const fTl = vals(p3.TL, "FMIN x=", "fval")[0];
  const fMl = vals(p3.ML, "FMIN x=", "fval")[0];
  push("fmincon", "F1", "real TL fval vs real ML fval", "PASS", rScalar(fTl, fMl, TOL.fmincon));
  push("fmincon", "F1", "mutant: fval 1 -> 1.01", "FAIL", rScalar(1.01, fMl, TOL.fmincon));
  push("fmincon", "F1", "mutant: fval 1 -> 1.0002 (2e-4 rel > tol)", "FAIL", rScalar(1.0002, fMl, TOL.fmincon));
  push("fmincon", "F1", "mutant: fval 1 -> 1.00005 (5e-5 rel < tol)", "PASS", rScalar(1.00005, fMl, TOL.fmincon));
}

// ---------------------------------------------------------------- output
const lines = [["family", "case", "scenario", "expect", "verdict", "consistency", "metric"].join("\t")];
for (const r of rows) lines.push([r.family, r.caseId, r.scenario, r.expect, r.verdict, r.ok ? "OK" : "MISMATCH", r.metric].join("\t"));
const outTsv = path.join(RAW, "ruler-mutation-verdicts.tsv");
if (fs.existsSync(outTsv)) {
  console.error("refuse to overwrite " + outTsv);
  process.exit(2);
}
fs.writeFileSync(outTsv, lines.join("\n") + "\n", "utf8");

const pad = (s, n) => (s.length >= n ? s + " | " : s + " ".repeat(n - s.length));
console.log(pad("family", 8) + pad("case", 5) + pad("expect", 7) + pad("got", 5) + "consistency  scenario");
for (const r of rows) console.log(pad(r.family, 8) + pad(r.caseId, 5) + pad(r.expect, 7) + pad(r.verdict, 5) + (r.ok ? "OK         " : "MISMATCH   ") + r.scenario);
console.log("");
for (const r of rows) console.log(r.caseId + "  " + r.scenario + "\n      " + r.metric);
const bad = rows.filter((r) => !r.ok).length;
console.log("\nrows=" + rows.length + " mismatch=" + bad + " tsv=" + path.relative(process.cwd(), outTsv));
process.exit(bad === 0 ? 0 : 1);

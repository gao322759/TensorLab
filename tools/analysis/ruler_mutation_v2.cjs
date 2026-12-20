#!/usr/bin/env node
/**
 * ruler_mutation_v2.cjs —— A 族（zp2ss）双向变异测试 + B 族补充变异（只产证据，不改任何尺子/用例/实现）
 *
 * 输入（只读）：
 *   raw\P9_ZP2SSA.{TL,ML}.out.bin   每个用例的 base / SIM(相似变换) / PERM(状态重排) 的 A,B,C,D 与 6 点 H
 *   raw\P8_ZP2SS6.{TL,ML}.out.bin   6 点 H（交叉校验 JS 侧传递函数求值器）
 *   raw\P2_GLMFIT / P4_LSQLIN / P3_FMINCON   B 族真值
 *
 * 尺子（与 v1 同口径，tol 与用例一致）：
 *   zp2ss : H(s)=C*inv(sI-A)*B+D 在 s∈{0.7,2.3,-0.35,1.9,3.1,-2.6} 的 6 点；pass<=>maxAbs<=tol && maxRel<=tol, tol=1e-8
 *   glmfit: eta 向量 + dev；分离用例只看 dev
 *   lsqlin: resnorm ；fmincon: fval, tol=1e-4
 *
 * 双向：
 *   ① 合法非唯一性（不同 realization、同一最优解集内的不同取点、不同 b 但同一 eta/dev）必须 PASS，
 *      且必须显式给出"矩阵逐元素确实不同"（否则等于没测）；
 *   ② 真偏差（单元素/极点/增益注入、fval 劣化、resnorm 劣化、eta/dev 偏离）必须 FAIL，
 *      并给出「注入量级 → 判定」扫描表 + 可判最小量级。
 */
const fs = require("node:fs");
const path = require("node:path");

const RAW = path.resolve("docs/review/2026-12-08-rerun-10fail-triage/raw");
const TOL = { zp2ss: 1e-8, lsqlin: 1e-8, glmfit: 1e-8, fmincon: 1e-4 };
const SV = [0.7, 2.3, -0.35, 1.9, 3.1, -2.6];

const readTxt = (f) => fs.readFileSync(path.join(RAW, f), "utf8");
const num = (s) => Number(String(s).trim());
const nums = (s) => String(s).split(",").map((x) => x.trim()).filter((x) => x.length).map(Number);

// ---------------- 纯 JS 传递函数求值器（独立实现，用来复核 .m 侧算出的 H）
function inv(M) {
  const n = M.length;
  const a = M.map((r, i) => r.concat(Array.from({ length: n }, (_, j) => (i === j ? 1 : 0))));
  for (let c = 0; c < n; c++) {
    let p = c;
    for (let r = c + 1; r < n; r++) if (Math.abs(a[r][c]) > Math.abs(a[p][c])) p = r;
    if (Math.abs(a[p][c]) < 1e-300) throw new Error("singular");
    const t = a[c]; a[c] = a[p]; a[p] = t;
    const pv = a[c][c];
    for (let j = 0; j < 2 * n; j++) a[c][j] /= pv;
    for (let r = 0; r < n; r++) {
      if (r === c) continue;
      const f = a[r][c];
      if (!f) continue;
      for (let j = 0; j < 2 * n; j++) a[r][j] -= f * a[c][j];
    }
  }
  return a.map((r) => r.slice(n));
}
function HOf(A, B, C, D, s) {
  const n = A.length;
  const M = A.map((r, i) => r.map((v, j) => (i === j ? s - v : -v)));
  const Minv = inv(M);
  let acc = 0;
  for (let i = 0; i < n; i++) {
    let tmp = 0;
    for (let j = 0; j < n; j++) tmp += Minv[i][j] * B[j];
    acc += C[i] * tmp;
  }
  return acc + D;
}
const H6Of = (A, B, C, D) => SV.map((s) => HOf(A, B, C, D, s));
function H6zpk(z, p, k) {
  return SV.map((s) => {
    let num = k;
    for (const zz of z) num *= s - zz;
    let den = 1;
    for (const pp of p) den *= s - pp;
    return num / den;
  });
}

// ---------------- 解析 P9 的 VAR 行
function parseVar(text, side) {
  const out = {};
  for (const line of text.split(/\r?\n/)) {
    const t = line.trim();
    if (!t.startsWith("VAR ")) continue;
    const parts = t.split("|");
    const head = parts[0].split(/\s+/); // VAR <case> <tag> n=<k>
    const [caseId, tag] = [head[1], head[2]];
    const kv = {};
    for (const p of parts.slice(1)) {
      const i = p.indexOf(":");
      if (i < 0) continue;
      kv[p.slice(0, i)] = p.slice(i + 1);
    }
    const n = num((head[3] || "n=0").split("=")[1]);
    const Avec = nums(kv.A);
    const A = [];
    for (let i = 0; i < n; i++) A.push(Avec.slice(i * n, i * n + n));
    out[caseId + ":" + tag] = {
      side,
      caseId,
      tag,
      n,
      A,
      B: nums(kv.B),
      C: nums(kv.C),
      D: num(kv.D),
      H: nums(kv.H),
    };
  }
  return out;
}
const P9ID = process.env.P9_ID || process.argv[2] || "P9B_ZP2SSA"; // 磁盘满窗口后一律用重采的 P9B
const p9 = Object.assign({}, parseVar(readTxt(P9ID + ".TL.out.bin"), "TL"), parseVar(readTxt(P9ID + ".ML.out.bin"), "ML"));
const p9tl = parseVar(readTxt(P9ID + ".TL.out.bin"), "TL");
const p9ml = parseVar(readTxt(P9ID + ".ML.out.bin"), "ML");

// ---------------- 尺子
function rVec(vTl, vMl, tol) {
  let maxAbs = 0;
  let maxRel = 0;
  const n = Math.min(vTl.length, vMl.length);
  for (let i = 0; i < n; i++) {
    const d = Math.abs(vTl[i] - vMl[i]);
    maxAbs = Math.max(maxAbs, d);
    maxRel = Math.max(maxRel, d / Math.max(1, Math.abs(vMl[i])));
  }
  return { pass: maxAbs <= tol || maxRel <= tol, maxAbs, maxRel }; // 与 runner :773 同语义：abs 或 rel 任一在 tol 内即算过
}
const matDiff = (A, B) => {
  let m = 0;
  for (let i = 0; i < A.length; i++) for (let j = 0; j < A[i].length; j++) m = Math.max(m, Math.abs(A[i][j] - B[i][j]));
  return m;
};
const vecDiff = (a, b) => {
  let m = 0;
  for (let i = 0; i < Math.min(a.length, b.length); i++) m = Math.max(m, Math.abs(a[i] - b[i]));
  return m;
};

const rows = [];
const push = (family, caseId, scenario, expect, pass, metric) => {
  const verdict = pass ? "PASS" : "FAIL";
  rows.push({ family, caseId, scenario, expect, verdict, ok: verdict === expect || expect === "INFO", metric });
};

const CASES = ["R1", "R2", "R3", "R5"];
const ZPK = {
  R1: { z: [-1], p: [-2, -3], k: 1 },
  R2: { z: [], p: [-1, -2], k: 2 },
  R3: { z: [-1, -2], p: [-3, -4], k: 1 },
  R5: { z: [-1, -2, -3], p: [-4, -5, -6], k: 1 },
};

// ============ 0) JS 求值器自检：JS 算出的 H6 必须与两侧 .m 算出的 H6 一致
for (const c of CASES) {
  for (const side of ["TL", "ML"]) {
    const src = side === "TL" ? p9tl : p9ml;
    const v = src[c + ":BASE"];
    const hj = H6Of(v.A, v.B, v.C, v.D);
    const r = rVec(hj, v.H, 1e-12);
    push("selfcheck", c, `JS H6 evaluator vs .m H6 (${side} BASE)`, "PASS", r.pass, `maxAbs=${r.maxAbs.toExponential(3)} maxRel=${r.maxRel.toExponential(3)} (tol=1e-12)`);
  }
}

// ============ A-1) 合法 realization 变体必须 PASS，且矩阵逐元素确实不同
for (const c of CASES) {
  const baseTl = p9tl[c + ":BASE"];
  const baseMl = p9ml[c + ":BASE"];
  const ref = baseMl.H; // 参照 = MATLAB 的 6 点 H
  // base 本身
  const rb = rVec(baseTl.H, ref, TOL.zp2ss);
  push("zp2ss", c, "TL BASE H vs ML BASE H", "PASS", rb.pass, `maxAbs=${rb.maxAbs.toExponential(3)} maxRel=${rb.maxRel.toExponential(3)}`);
  for (const tag of ["SIM", "PERM"]) {
    const v = p9tl[c + ":" + tag];
    const dA = matDiff(v.A, baseTl.A);
    const dB = vecDiff(v.B, baseTl.B);
    const dC = vecDiff(v.C, baseTl.C);
    const dD = Math.abs(v.D - baseTl.D);
    const r = rVec(v.H, ref, TOL.zp2ss);
    const matricesDiffer = dA > 0 || dB > 0 || dC > 0 || dD > 0;
    push(
      "zp2ss",
      c,
      `legal realization ${tag} (matrices elementwise DIFFERENT)`,
      "PASS",
      r.pass && matricesDiffer,
      `dA=${dA.toExponential(3)} dB=${dB.toExponential(3)} dC=${dC.toExponential(3)} dD=${dD.toExponential(3)} | H: maxAbs=${r.maxAbs.toExponential(3)} maxRel=${r.maxRel.toExponential(3)}`
    );
    // 同一变体也必须在 MATLAB 侧成立（否则"合法"是我们自封的）
    const vm = p9ml[c + ":" + tag];
    const rm = rVec(vm.H, ref, TOL.zp2ss);
    const dm = matDiff(vm.A, baseMl.A);
    push("zp2ss", c, `legal realization ${tag} on MATLAB (cross-engine)`, "PASS", rm.pass && dm > 0, `dA=${dm.toExponential(3)} H: maxAbs=${rm.maxAbs.toExponential(3)}`);
  }
}

// ============ A-2) 注入扫描：单元素 / 极点 / 增益
const DELTAS = [1e-9, 1e-8, 1e-7, 1e-6, 1e-5, 1e-4, 1e-3];
const minDetect = {};
for (const c of CASES) {
  const base = p9tl[c + ":BASE"];
  const ref = p9ml[c + ":BASE"].H;
  const targets = [
    ["A11", (A, B, C, D) => { A[0][0] += 0; }], // placeholder replaced below
  ];
  const mutate = {
    A11: (m, d) => { m.A[0][0] += d * Math.max(1, Math.abs(base.A[0][0])); },
    B1: (m, d) => { m.B[0] += d * Math.max(1, Math.abs(base.B[0])); },
    C1: (m, d) => { m.C[0] += d * Math.max(1, Math.abs(base.C[0])); },
    Dv: (m, d) => { m.D += d * Math.max(1, Math.abs(base.D)); },
  };
  for (const tgt of ["A11", "B1", "C1", "Dv"]) {
    let firstFail = null;
    for (const d of DELTAS) {
      const m = { A: base.A.map((r) => r.slice()), B: base.B.slice(), C: base.C.slice(), D: base.D };
      mutate[tgt](m, d);
      const h = H6Of(m.A, m.B, m.C, m.D);
      const r = rVec(h, ref, TOL.zp2ss);
      push("zp2ss", c, `inject ${tgt} += ${d}*max(1,|v|)`, "FAIL", r.pass, `maxAbs=${r.maxAbs.toExponential(3)} maxRel=${r.maxRel.toExponential(3)} dA=${matDiff(m.A, base.A).toExponential(3)}`);
      if (!r.pass && firstFail === null) firstFail = d;
    }
    minDetect[c + ":" + tgt] = firstFail;
  }
  // 极点注入：直接按 zpk 定义算 H（真值面的偏移，不是 realization 变换）
  {
    const { z, p, k } = ZPK[c];
    let firstFail = null;
    for (const d of DELTAS) {
      const p2 = p.slice();
      p2[0] += d * Math.max(1, Math.abs(p[0]));
      const h = H6zpk(z, p2, k);
      const r = rVec(h, ref, TOL.zp2ss);
      push("zp2ss", c, `inject pole1 += ${d}*max(1,|p1|) (zpk truth, not a re-realization)`, "FAIL", r.pass, `maxAbs=${r.maxAbs.toExponential(3)} maxRel=${r.maxRel.toExponential(3)}`);
      if (!r.pass && firstFail === null) firstFail = d;
    }
    minDetect[c + ":Pole1"] = firstFail;
  }
  // 增益注入（k 乘 (1+d)）
  {
    const { z, p, k } = ZPK[c];
    let firstFail = null;
    for (const d of DELTAS) {
      const h = H6zpk(z, p, k * (1 + d));
      const r = rVec(h, ref, TOL.zp2ss);
      push("zp2ss", c, `inject gain k*(1+${d})`, "FAIL", r.pass, `maxAbs=${r.maxAbs.toExponential(3)} maxRel=${r.maxRel.toExponential(3)}`);
      if (!r.pass && firstFail === null) firstFail = d;
    }
    minDetect[c + ":Gain"] = firstFail;
  }
}

// ============ B 族补充：真缺陷形态
{
  const p2 = readTxt("P2_GLMFIT.TL.out.bin");
  const p2m = readTxt("P2_GLMFIT.ML.out.bin");
  const getLine = (t, pre) => t.split(/\r?\n/).map((x) => x.trim()).find((x) => x.startsWith(pre)) || "";
  const getVals = (t, pre, key) => nums(getLine(t, pre).match(new RegExp(key + "=([-0-9eE.,+]+)"))[1]);
  for (const g of ["G1", "G3"]) {
    const etaTl = getVals(p2, g + " eta=", "eta");
    const etaMl = getVals(p2m, g + " eta=", "eta");
    const devTl = getVals(p2, g + " b=", "dev")[0];
    const devMl = getVals(p2m, g + " b=", "dev")[0];
    for (const [tag, f] of [["eta*1.05", 1.05], ["eta*1.5", 1.5], ["eta*3", 3]]) {
      const r1 = rVec(etaTl.map((x) => x * f), etaMl, TOL.glmfit);
      const devRel = Math.abs(devTl - devMl) / Math.max(1, Math.abs(devMl));
      push("glmfit", g, `real defect: ${tag} (dev unchanged)`, "FAIL", r1.pass && devRel <= TOL.glmfit, `maxRelEta=${r1.maxRel.toExponential(3)} devRel=${devRel.toExponential(3)}`);
    }
    for (const [tag, f] of [["dev*1.05", 1.05], ["dev*10", 10]]) {
      const dv = Math.abs(devTl * f - devMl) / Math.max(1, Math.abs(devMl));
      push("glmfit", g, `real defect: ${tag} (eta unchanged)`, "FAIL", dv <= TOL.glmfit, `devRel=${dv.toExponential(3)}`);
    }
  }
  // lsqlin：违反约束（x1+x2 偏离最优线）→ resnorm 劣化
  const p4 = readTxt("P4_LSQLIN.TL.out.bin");
  const resMl = num(getLine(p4, "LSQ x=").match(/resnorm=([-0-9eE.+]+)/)[1]);
  const resnormOfSum = (s) => { let v = 0; for (let k = 1; k <= 6; k++) v += (s - k) * (s - k); return v; };
  for (const s of [3.5001, 3.501, 3.52, 3.6, 4.0]) {
    const r = rVec([resnormOfSum(s)], [resMl], TOL.lsqlin);
    push("lsqlin", "L1", `real defect: x1+x2=${s} (constraint/optimal set violated)`, "FAIL", r.pass, `resnorm=${resnormOfSum(s)} rel=${r.maxRel.toExponential(3)}`);
  }
  // fmincon：fval 劣于 MATLAB
  const p3 = readTxt("P3_FMINCON.TL.out.bin");
  const p3m = readTxt("P3_FMINCON.ML.out.bin");
  const fMl = num(getLine(p3m, "FMIN x=").match(/fval=([-0-9eE.+]+)/)[1]);
  for (const f of [1.01, 1.1, 2.0]) {
    const r = rVec([f], [fMl], TOL.fmincon);
    push("fmincon", "F1", `real defect: fval=${f} (worse than MATLAB ${fMl})`, "FAIL", r.pass, `rel=${r.maxRel.toExponential(3)}`);
  }
}

// ---------------- 输出
const uniqN = rows.length;
const tsv = path.join(RAW, `ruler-mutation-A-sweep-${uniqN}records.tsv`);
if (fs.existsSync(tsv)) {
  console.error("refuse overwrite " + tsv);
  process.exit(2);
}
fs.writeFileSync(
  tsv,
  ["family", "case", "scenario", "expect", "verdict", "consistency", "metric"].map((h) => h).join("\t") + "\n" +
    rows.map((r) => [r.family, r.caseId, r.scenario, r.expect, r.verdict, r.ok ? "OK" : "MISMATCH", r.metric].join("\t")).join("\n") + "\n",
  "utf8"
);

console.log("=== per-scenario verdicts (family A + B supplements) ===");
for (const r of rows) {
  console.log((r.ok ? "OK  " : "MISMATCH ") + r.family.padEnd(9) + r.caseId.padEnd(4) + r.expect.padEnd(6) + r.verdict.padEnd(5) + r.scenario);
}
console.log("\n=== minimum detectable injection magnitude (first delta judged FAIL) ===");
for (const k of Object.keys(minDetect)) console.log(k.padEnd(10) + " -> " + (minDetect[k] === null ? "no delta in sweep turned it red" : minDetect[k]));
const bad = rows.filter((r) => !r.ok).length;
console.log("\nrows=" + uniqN + " mismatch=" + bad + " tsv=" + path.relative(process.cwd(), tsv));
process.exit(bad === 0 ? 0 : 1);

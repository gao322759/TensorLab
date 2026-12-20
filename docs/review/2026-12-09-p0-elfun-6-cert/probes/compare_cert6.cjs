// 三侧对比：ML 真值 × 当前 TL 实现 × 每个变异体，逐用例判定（tol=1e-9，与 runner 同语义）
const fs = require("node:fs");
const path = require("node:path");
const PROBES = "F:\\软件开发\\TensorLab\\docs\\review\\2026-12-09-p0-elfun-6-cert\\probes";
const TOL = 1e-9;

const numsOf = (s) => {
  const body = s.trim().replace(/^\[/, "").replace(/\]$/, "").trim();
  if (body === "") return [];
  return body.split(/\s+/).map((t) => Number(t));
};

function parse(file) {
  const txt = fs.readFileSync(path.join(PROBES, file), "utf8");
  const out = new Map();
  for (const line of txt.split(/\r?\n/)) {
    const m = /^(\w+)\|(\w+)\|(OK|ERR)\|(.*)$/.exec(line.trim());
    if (!m) continue;
    const [, fn, slot, kind, rest] = m;
    const rec = { fn, slot, kind };
    if (kind === "OK") {
      const re = /RE=(.*?)\|IM=(.*)$/.exec(rest);
      if (!re) throw new Error("bad OK line: " + line);
      rec.re = numsOf(re[1]);
      rec.im = numsOf(re[2]);
    } else {
      rec.id = rest;
    }
    out.set(fn + "|" + slot, rec);
  }
  return out;
}

const ml = parse("ML_CERT6.txt");
const tl = parse("TL_CERT6.txt");
const muts = {};
for (const f of fs.readdirSync(PROBES)) {
  const m = /^TL_(\w+_M\d)\.txt$/.exec(f);
  if (m) muts[m[1].toLowerCase()] = parse(f);
}

function verdict(truth, got) {
  if (truth.kind === "ERR" && got.kind === "ERR") return { pass: true, note: truth.id === got.id ? "同为报错(id 同)" : `同为报错(id 异: ${truth.id} vs ${got.id})` };
  if (truth.kind === "ERR" && got.kind === "OK") return { pass: false, note: "应报错却返回值" };
  if (truth.kind === "OK" && got.kind === "ERR") return { pass: false, note: `应返回值却报错(${got.id})` };
  if (truth.re.length !== got.re.length) return { pass: false, note: `长度不同 ${truth.re.length} vs ${got.re.length}` };
  let worst = 0, worstNote = "";
  for (let i = 0; i < truth.re.length; i++) {
    const dr = got.re[i] - truth.re[i];
    const di = got.im[i] - truth.im[i];
    const e = Math.hypot(dr, di);
    const scale = Math.max(Math.abs(truth.re[i]), Math.abs(truth.im[i]), 1e-300);
    const rel = e / scale;
    const ok = e <= TOL || rel <= TOL;
    if (!ok && rel > worst) { worst = rel; worstNote = `elem${i + 1} rel=${rel.toExponential(3)} got=${got.re[i]},${got.im[i]}`; }
  }
  return worst === 0 ? { pass: true, note: "" } : { pass: false, note: worstNote };
}

const ids = [...ml.keys()];
const lines = [];
lines.push("# 三侧对比（tol=1e-9；判据 = 逐元素 hypot(dre,dim) <= tol 或 相对 <= tol，与 toolbox_compare 同语义）");
lines.push("# 列：case | ML真值 | 当前TL vs 真值 | 各变异体 vs 真值（RED=跑红 / ok=跑绿）");
lines.push("");

// 1) 当前实现 vs 真值
let curRed = 0;
const curRows = [];
for (const k of ids) {
  const v = verdict(ml.get(k), tl.get(k));
  if (!v.pass) curRed++;
  curRows.push(`${k}\t${v.pass ? "PASS" : "FAIL"}\t${v.note}`);
}
lines.push("## 1. 当前 TL 实现 vs R2026a 真值（42 条）");
lines.push("PASS = " + (ids.length - curRed) + " / FAIL = " + curRed);
lines.push("```");
lines.push(...curRows);
lines.push("```");
lines.push("");

// 2) 每个变异体
const mutIds = Object.keys(muts).sort();
lines.push("## 2. 变异体 vs R2026a 真值（判「用例是否抓得住该缺陷」）");
const summary = [];
for (const mid of mutIds) {
  const mut = muts[mid];
  const red = [], green = [];
  for (const k of ids) {
    const v = verdict(ml.get(k), mut.get(k));
    (v.pass ? green : red).push(k + (v.pass ? "" : `(${v.note})`));
  }
  // 只看本函数
  const fn = [...new Set([...mut.keys()].map((k) => k.split("|")[0]))]
    .filter((f) => mid.startsWith(f))
    .sort((a, b) => b.length - a.length)[0];
  const redFn = red.filter((s) => s.startsWith(fn + "|"));
  const greenFn = green.filter((s) => s.startsWith(fn + "|"));
  summary.push({ mid, fn, red: redFn, green: greenFn });
  lines.push(`### ${mid}  (${fn})`);
  lines.push(`- 本函数跑红: ${redFn.length ? redFn.join(" | ") : "（无）"}`);
  lines.push(`- 本函数跑绿: ${greenFn.length ? greenFn.join(" ") : "（无）"}`);
}

// 3) 汇总矩阵
lines.push("");
lines.push("## 3. 汇总矩阵（行=用例，列=变异体；1=跑红 0=跑绿）");
const hdr = ["case", ...mutIds];
lines.push(hdr.join("\t"));
for (const k of ids) {
  const row = [k];
  for (const mid of mutIds) row.push(verdict(ml.get(k), muts[mid].get(k)).pass ? "0" : "1");
  lines.push(row.join("\t"));
}
fs.writeFileSync(path.join(PROBES, "DISCRIM_TABLE.txt"), lines.join("\n") + "\n", "utf8");

// 4) 判别力结论：每个函数每个用例是否被「本函数」的任一变异体抓到
const concl = [];
concl.push("# 用例判别力判定（本函数自身的变异体是否抓住该用例）");
concl.push("# 判定口径：某用例被本函数某变异体抓红 => 该用例对该缺陷类有判别力（实测级）");
concl.push("");
const fns = [...new Set(ids.map((k) => k.split("|")[0]))];
for (const fn of fns) {
  const fnMuts = summary.filter((s) => s.fn === fn);
  concl.push(`## ${fn}`);
  for (const k of ids.filter((x) => x.startsWith(fn + "|"))) {
    const caught = fnMuts.filter((s) => s.red.some((r) => r.startsWith(k + "(") || r === k)).map((s) => s.mid);
    concl.push(`${k}\t${caught.length ? "判别(实测级) via " + caught.join(",") : "守门(未被本函数任何变异体抓住)"}`);
  }
  concl.push("");
}
fs.writeFileSync(path.join(PROBES, "DISCRIM_VERDICT.txt"), concl.join("\n") + "\n", "utf8");
console.log("current FAIL =", curRed, "/", ids.length);
for (const s of summary) console.log(`${s.mid}: red=${s.red.length} green=${s.green.length}`);

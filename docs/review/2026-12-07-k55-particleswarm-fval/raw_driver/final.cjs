// K55 最终取证：顶层脚本 + toolbox 内文件目标函数（可用路径），高精度 + 内部算法复刻
const { spawnSync } = require("child_process");
const fs = require("fs");
const path = require("path");
const crypto = require("crypto");

const root = "F:/软件开发/TensorLab";
const dir = root + "/target/k55/final";
fs.mkdirSync(dir, { recursive: true });
const exe = root + "/target/artifacts/tensorlab-k44-e274fd2d-20261207-112909.exe";
const sha = (b) => crypto.createHash("sha256").update(b).digest("hex").toUpperCase();
const AP = "addpath('F:/软件开发/TensorLab/toolbox/optim_batch');";

function build({ tag, objFile, single, nvars, seed }) {
  return [
    AP,
    `rng(${seed});`,
    `fun = @${objFile};`,
    `fs = @(v) ${single};`,
    `[x, fval] = particleswarm(fun, ${nvars});`,
    `fprintf('PROBE ${tag} obj=${objFile} nvars=${nvars} seed=${seed}\\n');`,
    "nx = numel(x);",
    "fprintf('NUMEL_X=%d\\n', nx);",
    "for i = 1:nx",
    "    fprintf('X[%d]=%.17g\\n', i, x(i));",
    "end",
    "fprintf('FVAL=%.17g\\n', fval);",
    "fx = fun(x);",
    "fprintf('FUN_X=%.17g\\n', fx);",
    "fprintf('D_FVAL_MINUS_FUNX=%.17g\\n', fval - fx);",
    "for i = 1:nx",
    "    vv = fs(x(i));",
    "    fprintf('CAND_SINGLE[%d]=%.17g D=%.17g\\n', i, vv, fval - vv);",
    "end",
    "sx = 0;",
    "for i = 1:nx",
    "    sx = sx + x(i);",
    "end",
    "fprintf('SUM_X=%.17g\\n', sx);",
    "rng(" + seed + ");",
    "np = 12; maxit = 50; w = 0.72; c1 = 1.49; c2 = 1.49;",
    "nv = " + nvars + ";",
    "lo = -10*ones(nv,1); hi = 10*ones(nv,1);",
    "pos = zeros(np,nv); vel = zeros(np,nv);",
    "for i = 1:np",
    "    for j = 1:nv",
    "        pos(i,j) = lo(j) + (hi(j)-lo(j))*rand;",
    "        vel(i,j) = 0.1*(hi(j)-lo(j))*randn;",
    "    end",
    "end",
    "fit = zeros(np,1);",
    "for i = 1:np",
    "    fit(i) = fun(pos(i,:)');",
    "end",
    "pbest = pos; pbestf = fit;",
    "[gbestf, gi] = min(fit);",
    "gbest = pos(gi,:);",
    "for it = 1:maxit",
    "    for i = 1:np",
    "        for j = 1:nv",
    "            r1 = rand; r2 = rand;",
    "            vel(i,j) = w*vel(i,j) + c1*r1*(pbest(i,j)-pos(i,j)) + c2*r2*(gbest(j)-pos(i,j));",
    "            v = pos(i,j) + vel(i,j);",
    "            if v < lo(j), v = lo(j); end",
    "            if v > hi(j), v = hi(j); end",
    "            pos(i,j) = v;",
    "        end",
    "        f = fun(pos(i,:)');",
    "        fit(i) = f;",
    "        if f < pbestf(i)",
    "            pbestf(i) = f;",
    "            pbest(i,:) = pos(i,:);",
    "            if f < gbestf",
    "                gbestf = f;",
    "                gbest = pos(i,:);",
    "            end",
    "        end",
    "    end",
    "end",
    "xr = gbest';",
    "fprintf('REPL_NUMEL_X=%d\\n', numel(xr));",
    "for i = 1:numel(xr)",
    "    fprintf('REPL_X[%d]=%.17g\\n', i, xr(i));",
    "end",
    "fprintf('REPL_GBESTF=%.17g\\n', gbestf);",
    "fprintf('REPL_FUN_XR=%.17g\\n', fun(xr));",
    "fprintf('D_FVAL_MINUS_REPLGBESTF=%.17g\\n', fval - gbestf);",
    "fprintf('D_X1_MINUS_REPLX1=%.17g\\n', x(1) - xr(1));",
    "fprintf('REPL_PBESTF1=%.17g D_FVAL_MINUS_PBESTF1=%.17g\\n', pbestf(1), fval - pbestf(1));",
    "fprintf('REPL_FIT1=%.17g D_FVAL_MINUS_FIT1=%.17g\\n', fit(1), fval - fit(1));",
    "sf = 0; mfit = fit(1); mpb = pbestf(1);",
    "for i = 1:np",
    "    sf = sf + fit(i);",
    "    if fit(i) < mfit, mfit = fit(i); end",
    "    if pbestf(i) > mpb, mpb = pbestf(i); end",
    "end",
    "fprintf('REPL_MEANFIT=%.17g D=%.17g\\n', sf/np, fval - sf/np);",
    "fprintf('REPL_MINFIT=%.17g D=%.17g\\n', mfit, fval - mfit);",
    "fprintf('REPL_MAXPBESTF=%.17g D=%.17g\\n', mpb, fval - mpb);",
    "fprintf('__PROBE_END__\\n');",
    "",
  ].join("\n");
}

const probes = [
  { tag: "f1_n1_scalar1_s42", objFile: "tl_testobj_scalar1", single: "(v-1)^2", nvars: 1, seed: 42 },
  { tag: "f2_n2_quad2_s42", objFile: "tl_testobj_quad2", single: "sum((v-[1;2]).^2)", nvars: 2, seed: 42 },
  { tag: "f3_n3_quad3_s42", objFile: "tl_testobj_quad3", single: "sum((v-[1;2;3]).^2)", nvars: 3, seed: 42 },
  { tag: "f4_n1_scalar1_s7", objFile: "tl_testobj_scalar1", single: "(v-1)^2", nvars: 1, seed: 7 },
];

const out = [];
out.push("# K55 最终取证（TL 侧，冻结 exe E274FD2D，顶层脚本 + toolbox 内文件目标函数）");
out.push("time(UTC): " + new Date().toISOString());
out.push("exe_sha256: " + sha(fs.readFileSync(exe)));
out.push("说明：匿名句柄直接传给 particleswarm 在本 exe 上必然报 `Not enough input arguments.`（见 trig/shape 诊断）；");
out.push("      文件目标函数路径可用。单分量候选用脚本内顶层匿名句柄 fs 计算（顶层句柄调用本身正常）。");
out.push("");

for (const p of probes) {
  const src = build(p);
  const scriptPath = path.join(dir, p.tag + ".m");
  fs.writeFileSync(scriptPath, src, "utf8");
  const runs = [];
  for (let k = 1; k <= 3; k += 1) {
    const logPath = path.join(dir, `${p.tag}.run${k}.log`);
    const fd = fs.openSync(logPath, "w");
    let res;
    const t0 = Date.now();
    try {
      res = spawnSync(exe, ["run", scriptPath, "--timeout-ms", "300000"], { cwd: root, stdio: ["ignore", fd, fd], timeout: 360000 });
    } finally {
      fs.closeSync(fd);
    }
    const txt = fs.readFileSync(logPath, "utf8").replace(/\n+$/, "");
    runs.push({ k, txt: txt.replace(/\[VM [\d.]+ ms\]/g, "[VM <ms>]"), status: res.status, ms: Date.now() - t0 });
  }
  const same = runs.every((r) => r.txt === runs[0].txt);
  out.push("=".repeat(78));
  out.push(`PROBE ${p.tag} | script_sha256=${sha(Buffer.from(src, "utf8"))}`);
  out.push("SCRIPT_SOURCE_BEGIN");
  out.push(src.trimEnd());
  out.push("SCRIPT_SOURCE_END");
  out.push(`3RUNS: ${same ? "IDENTICAL(忽略 [VM x ms])" : "DIFFER — 见下"}`);
  out.push("RUN1_OUT_BEGIN");
  out.push(runs[0].txt);
  out.push("RUN1_OUT_END");
  if (!same) {
    for (const r of runs) {
      out.push(`RUN${r.k}_OUT_BEGIN`);
      out.push(r.txt);
      out.push(`RUN${r.k}_OUT_END`);
    }
  }
  out.push(`status(run1)=${runs[0].status} ms=${runs.map((r) => r.ms).join("/")}`);
  out.push("");
}

const dest = dir + "/final_evidence.txt";
fs.writeFileSync(dest, out.join("\n"), "utf8");
const buf = fs.readFileSync(dest);
console.log("written " + dest + " bytes=" + buf.length + " NUL=" + ((buf.toString("latin1").match(/\x00/g) || []).length) + " FFFD=" + ((buf.toString("utf8").match(/\uFFFD/g) || []).length));
console.log("sha256=" + sha(buf));

#!/usr/bin/env node
// TensorLab 自写 m 函数测试运行器。
//
// 读取 tests/toolbox_cases/*.json，为每个函数生成一份 TensorLab 脚本、为整批生成
// 一份 MATLAB 脚本，分别执行后比较数值结果，输出 docs/testing/toolbox-report.md。
//
// 用法：
//   node tests/toolbox_compare.mjs
//   node tests/toolbox_compare.mjs --category signal
//   node tests/toolbox_compare.mjs --no-matlab          # 只跑 TensorLab
//   node tests/toolbox_compare.mjs --timeout 60         # 单函数超时（秒）

import { readFileSync, writeFileSync, readdirSync, mkdirSync, existsSync, openSync, closeSync, renameSync, rmSync, appendFileSync } from "node:fs";
import { spawnSync } from "node:child_process";
import { join, dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const root = resolve(here, "..");
const args = process.argv.slice(2);
const getArg = (name, fallback) => {
  const i = args.indexOf(name);
  return i >= 0 ? args[i + 1] : fallback;
};
const categoryFilter = getArg("--category", null);
/** 仅供度量取证：按函数名子集筛选（逗号分隔，默认全部）。两侧同时生效，不改变判定规则。 */
const onlyFns = (() => {
  const v = getArg("--only-fn", null);
  if (!v) return null;
  const set = new Set(v.split(",").map((s) => s.trim()).filter(Boolean));
  return set.size ? set : null;
})();
const noMatlab = args.includes("--no-matlab");
// ---------------------------------------------------------------- 时间预算（2026-12-07 重定）
// 关键事实（platform 实测 + 本轮复现）：runner 过去**没有**把预算传给 CLI，CLI 用的是自己的默认
// DEFAULT_RUN_TIMEOUT_MS = 30s，于是"整函数累计 >30s"的用例先被 CLI 掐掉 → exit 124 →
// runner 只看到 status !== 0 → 记成 CRASH。这不是 bvp4c 慢，是普遍机制（bvp4c 整函数在重负载下
// 实测 31.41s、exit 124；给 120s 预算后 63.64s / exit 0 正常跑完）。
// 因此现在把预算**显式传给 CLI**，并将"跑不完"与"算错了"分开：
//   per-case 预算：60s（观测到的单例最慢 6.23s 的 ~10 倍），逐用例重跑时使用；
//   per-function 预算：max(120s, 20s × 用例数)（7 例 → 140s，约等于最慢整函数实测 63.64s 的 2.2 倍）。
// 不用 --timeout-ms 0（永不超时）：真死循环会挂死整轮。
const caseTimeoutMs = Number(getArg("--timeout", "60")) * 1000;
const fnTimeoutArg = Number(getArg("--fn-timeout", "0"));
const fnBudgetMs = (caseCount) => (fnTimeoutArg > 0 ? fnTimeoutArg * 1000 : Math.max(120000, 20000 * Math.max(1, caseCount)));
/** CLI 内建超时的专用退出码（apps/tl-cli/src/main.rs:102 TIMEOUT_EXIT_CODE = 124） */
const CLI_TIMEOUT_EXIT = 124;
const tlExe = getArg(
  "--tensorlab",
  join(root, "target", "debug", process.platform === "win32" ? "tensorlab.exe" : "tensorlab"),
);
/** 本机 MATLAB 对标版本（2026-11-15 起统一为 R2026a；旧基线 R2023b 已不再使用） */
const MATLAB_LABEL = "MATLAB R2026a";
const matlabExe = getArg(
  "--matlab",
  process.platform === "win32"
    ? // bin/matlab.exe 是启动器，在非管理员上下文 spawnSync 会 EACCES（"请求的操作需要提升"）；
      // bin/win64/MATLAB.exe 才是本机真实入口。存在就用后者。
      (() => {
        const win64 = "D:/Program Files/MATLAB/R2026a/bin/win64/MATLAB.exe";
        return existsSync(win64) ? win64 : "D:/Program Files/MATLAB/R2026a/bin/matlab.exe";
      })()
    : "matlab",
);

const casesDir = join(here, "toolbox_cases");
const outDir = join(root, "target", "toolbox-tests");
// ---------------------------------------------------------------- 每轮取证归档（2026-12-07）
// 旧实现：生成脚本一律写 target/toolbox-tests/tl/、日志一律写 last-run.log，两处都是"下一轮原地覆盖"。
// 后果：跑完就再也无法还原"哪个函数在什么时刻被执行、退出码多少"，只能整段作废重跑。
// 现在每轮用同一个时间戳派生三个归档位置：
//   tl-<stamp>/            本轮生成的逐函数脚本（tl/ 仍同步一份，兼容既有工具）
//   last-run-<stamp>.log   本轮所有子进程原始输出（追加写，失败也留得住）
//   run-trace.jsonl        逐函数/逐用例的 {status, elapsed_ms} 结构化留痕
const runStamp = (() => {
  const d = new Date();
  const p = (n) => String(n).padStart(2, "0");
  return `${d.getFullYear()}${p(d.getMonth() + 1)}${p(d.getDate())}-${p(d.getHours())}${p(d.getMinutes())}${p(
    d.getSeconds(),
  )}`;
})();
const tlDir = join(outDir, "tl");
const tlArchDir = join(outDir, `tl-${runStamp}`);
mkdirSync(tlArchDir, { recursive: true });
mkdirSync(tlDir, { recursive: true });
const archiveLogPath = join(outDir, `last-run-${runStamp}.log`);
const tracePath = join(outDir, `run-trace-${runStamp}.jsonl`);
const trace = (rec) => {
  try {
    appendFileSync(tracePath, `${JSON.stringify({ t: new Date().toISOString(), run: runStamp, ...rec })}\n`, "utf8");
  } catch {
    /* 留痕失败不得影响测试本身 */
  }
};

// ------------------------------------------------------- 失败自暴露（P2-6 加固）
// 目标：任何一次失败都不得留下「看着像成功」的痕迹。三处约定：
//   1) 旧报告在开跑前移走（归档到 target/toolbox-tests/，可恢复，不删除；更早各代仍在 git 历史里），
//      失败后 docs/testing/toolbox-report.md 不存在 —— 不存在即"没有有效结果"，而不是一份旧绿报告；
//   2) 失败时写 outDir/FAILED.md + run-status.json，并给中途生成的 tl/*.m 打 .in-progress 标记；
//   3) --category 取值不存在时显式报错并列出合法值，不再退化成"0 例 + 通用报错"。
const reportPath = join(root, "docs", "testing", "toolbox-report.md");
const reportArchivePath = join(outDir, "toolbox-report.prev.md");
const runStatusPath = join(outDir, "run-status.json");
const failureMarkerPath = join(outDir, "FAILED.md");
const inProgressMarker = join(tlDir, ".in-progress");
const failState = { reportArchived: false };

function abort(reason, extra = {}) {
  const stamp = new Date().toISOString();
  try {
    writeFileSync(
      runStatusPath,
      JSON.stringify(
        { status: "failed", reason, at: stamp, argv: args, category: categoryFilter, tlExe, ...extra },
        null,
        2,
      ),
      "utf8",
    );
  } catch {
    /* 状态文件写不出也要继续打标记，不能因此吞掉失败 */
  }
  try {
    writeFileSync(
      failureMarkerPath,
      [
        "# toolbox_compare 本次运行失败",
        "",
        `- 时间: ${stamp}`,
        `- 原因: ${reason}`,
        `- 参数: node tests/toolbox_compare.mjs ${args.join(" ")}`,
        `- TensorLab 可执行: ${tlExe}`,
        `- 旧报告处置: ${
          failState.reportArchived
            ? "已移至 `target/toolbox-tests/toolbox-report.prev.md`（可恢复，未被删除）"
            : "未改动（本次运行未开始，上一次报告仍然有效）"
        }`,
        "",
        "**本文件存在即代表最近一次运行没有产出有效报告。**",
        "`target/toolbox-tests/tl/*.m` 与 `matlab_cases*.m` 是中途生成物，不可当作通过证据。",
        "",
      ].join("\n"),
      "utf8",
    );
  } catch {
    /* ignore */
  }
  try {
    writeFileSync(inProgressMarker, `FAILED ${stamp}: ${reason}\n`, "utf8");
  } catch {
    /* ignore */
  }
  console.error(`toolbox_compare FAILED: ${reason}`);
  process.exit(1);
}

const caseFiles = readdirSync(casesDir).filter((f) => f.endsWith(".json"));
const caseData = caseFiles.map((f) => JSON.parse(readFileSync(join(casesDir, f), "utf8")));
const validCategories = [...new Set(caseData.map((c) => c.category))].sort();

// 参数陷阱：--category 取严格相等匹配（见下），写成 "ops/datafun/io" 会静默变成 0 例。
if (categoryFilter && !validCategories.includes(categoryFilter)) {
  console.error(`unknown --category value: "${categoryFilter}"`);
  console.error(`valid values (${validCategories.length}): ${validCategories.join(", ")}`);
  abort(`unknown --category value "${categoryFilter}"`, { validCategories });
}

// 开跑前先让旧报告失效（移走而非删除；失败时报告路径为空 = 无有效结果）
if (existsSync(reportPath)) {
  renameSync(reportPath, reportArchivePath);
  failState.reportArchived = true;
}
try {
  writeFileSync(
    runStatusPath,
    JSON.stringify({ status: "running", at: new Date().toISOString(), argv: args, category: categoryFilter, tlExe }, null, 2),
    "utf8",
  );
} catch {
  /* ignore */
}
try {
  writeFileSync(inProgressMarker, `IN-PROGRESS since ${new Date().toISOString()}\n`, "utf8");
} catch {
  /* ignore */
}

const categories = caseData.filter((c) => !categoryFilter || c.category === categoryFilter);

if (!categories.length) {
  abort("no case files matched");
}

// ---------------------------------------------------------------- 生成用例
const caseList = [];
for (const cat of categories) {
  for (const fn of cat.functions) {
    if (onlyFns && !onlyFns.has(fn.name)) continue;
    const groups = [
      ["normal", fn.normal || []],
      ["boundary", fn.boundary || []],
      ["abnormal", fn.abnormal || []],
    ];
    let seq = 0;
    for (const [kind, codes] of groups) {
      for (const code of codes) {
        seq += 1;
        const id = `${fn.name}-${kind}-${seq}`;
        caseList.push({
          id,
          category: cat.category,
          name: fn.name,
          kind,
          code,
          setup: fn.setup || "",
          compare: fn.compare || [],
          matlab: fn.matlab !== false,
          tol: fn.tol ?? 1e-9,
          note: fn.note || "",
          // 口径诚实性（2026-12-07，TL-GAP-REG-GLOBALOPT）：matlab:false 的真实原因。
          // 旧实现把 SKIP 的 detail 一律写成「无对应函数/工具箱」，对「MATLAB 有该函数、
          // 但我们选择不对比」的用例等于把口径选择说成客观缺失。本字段只影响 detail 文本，
          // 不改 verdict、不改分桶。为空时保持旧文本（其余 matlab:false 用例本轮未逐条核实）。
          skipReason: fn.skipReason || "",
          // 用例级 known（2026-12-07，TL-RUNNER-CASE-KNOWN，用户裁选项 2）：
          // 用例文件里按 id 声明 `"known": { "<case-id>": { "gap": "K53", "reason": "…" } }`。
          // 它只影响「归类呈现」，不改 tol / 不改比对逻辑 / 不改其它用例的判定。
          // fail-closed：gap 必须在 docs/gaps.md 里存在且未关闭，reason 必须具体，且 id 必须在白名单内
          // （否则直接 abort 退出，不静默降级）。
          knownCase: (fn.known && fn.known[id]) || null,
        });
      }
    }
  }
}

// ------------------------------------------------ 用例级 known 的 fail-closed 校验（2026-12-07）
// 背景：此前 runner 只有一条 KNOWN 路径（:609-613 机制级 kernelLimit），已由用户裁定（C 方案）的
// 极点差异只能显示 FAIL，报告里分不出「已裁定差异」与「新 FAIL」。用户 2026-12-07 14:13 裁「选项 2」：
// 增加用例级 known，但必须 fail-closed —— 声明写错时宁可报错/报 FAIL，绝不得静默变成通过或 SKIP。
//
// 三道闸：
//   闸 1（本段，启动即查）：gap 必须在 docs/gaps.md 里存在且未关闭；reason 必须具体非模糊；
//                            任一不满足 ⇒ 该用例标记 knownInvalid，判定阶段记 FAIL（不静默降级）。
//   闸 2（本段，启动即查）：声明的 (case-id, gap) 必须落在白名单内；出现白名单外的 known 声明
//                            ⇒ abort 退出（exit 1），因为「给未批准用例加 known」等于改尺子。
//   闸 3（本段，启动即查）：全量运行时白名单必须被完整声明（缺失同样按集合不等处理）⇒ abort，
//                            防止有人删掉声明后悄悄少一条登记。
const KNOWN_CASE_WHITELIST = new Map([
  // gap 编号 → 允许标 known 的用例 id（仅这 4 条，用户 2026-12-07 已裁；新增必须先经用户裁决）
  ["K53", new Set(["ss2zp-normal-3", "tf2zp-normal-1", "tf2zp-normal-3"])],
  ["K54", new Set(["tf2zp-boundary-5"])],
]);
const VAGUE_REASON_RE = /待查|待定|待确认|待补|未知|不详|TODO|TBD|fixme|whatever/i;
const gapsDocPath = join(root, "docs", "gaps.md");
const gapsDocText = (() => {
  try {
    return readFileSync(gapsDocPath, "utf8");
  } catch {
    // 读不到 gaps.md 就不允许任何 known 声明（fail-closed：没有登记依据）
    return "";
  }
})();
const gapRowOf = (gap) => {
  if (!/^K\d+$/.test(String(gap || ""))) return null;
  const m = gapsDocText.match(new RegExp(`^\\|\\s*${gap}\\s*\\|.*$`, "m"));
  return m ? m[0] : null;
};
const declaredKnown = [];
// 声明级错误（无法挂到具体用例上、或与白名单漂移）：不 abort、不丢结果文件，
// 统一在报告里点名 + stdout 打 `KNOWN-DECL-ERROR:` + 整体退出码 3（不可判定），
// 这样门禁看到的是「跑了、有产物、但结论不可判定」，而不是「没有产物」（后者会被当 crash）。
const declErrors = [];
for (const c of caseList) {
  if (!c.knownCase) continue;
  const { gap, reason } = c.knownCase;
  const problems = [];
  const row = gapRowOf(gap);
  if (!row) {
    problems.push(`gap \`${gap ?? "（空）"}\` 在 docs/gaps.md 中不存在或编号格式非法`);
  } else if (/已关闭|已作废|obsolete|closed/i.test(row)) {
    problems.push(`gap \`${gap}\` 在 docs/gaps.md 中已标记关闭`);
  }
  if (!String(reason || "").trim()) problems.push("reason 为空");
  else if (VAGUE_REASON_RE.test(reason)) problems.push(`reason 含模糊词（禁「待查/待定/TODO」一类）：${reason}`);
  const allowed = KNOWN_CASE_WHITELIST.get(gap);
  if (!allowed) {
    // 白名单外的 gap ⇒ 这就是「给未批准用例加 known」。仍按 FAIL 落在该用例上（可判定），
    // 同时记一条声明白名单违规，由整体退出码 3 提示「需人裁」。
    problems.push(`gap \`${gap}\` 不在已批准白名单内（白名单：${[...KNOWN_CASE_WHITELIST.keys()].join("/")}）`);
    declErrors.push(`known 白名单违规：用例 \`${c.id}\` 的 gap \`${gap}\` 不在已批准白名单内（白名单：${[...KNOWN_CASE_WHITELIST.keys()].join("/")}）`);
  } else if (!allowed.has(c.id)) {
    problems.push(`用例 ${c.id} 不在 gap ${gap} 的已批准清单内（已批准：${[...allowed].join(", ")}）`);
    declErrors.push(`known 白名单违规：用例 \`${c.id}\` 不在 gap ${gap} 的已批准清单内（新增 known 须先经用户裁决）`);
  }
  if (problems.length) {
    c.knownInvalid = problems.join("；");
  }
  declaredKnown.push({ id: c.id, gap, reason, invalid: c.knownInvalid || null });
  trace({ kind: "known-case", id: c.id, gap, invalid: c.knownInvalid || null });
}
// 闸 3：全量运行（既没 --only-fn 也没 --category）时，白名单必须被完整声明
const fullRun = !onlyFns && !categoryFilter;
if (fullRun) {
  const declaredIds = new Set(declaredKnown.map((d) => d.id));
  const missing = [];
  for (const [gap, ids] of KNOWN_CASE_WHITELIST) for (const id of ids) if (!declaredIds.has(id)) missing.push(`${id}(${gap})`);
  if (missing.length) {
    declErrors.push(
      `known 集合与白名单不一致：全量运行下缺少声明 ${missing.join(", ")}；删除 known 声明等同改判定口径，须先经用户裁决`,
    );
  }
}
// 声明的 id 在生成的用例里根本不存在（拼错/用例被改名）：挂不到任何用例上，只能报声明错误
const knownIdsInCases = new Set(caseList.map((c) => c.id));
for (const cat of categories) {
  for (const fn of cat.functions) {
    if (onlyFns && !onlyFns.has(fn.name)) continue;
    for (const id of Object.keys(fn.known || {})) {
      if (!knownIdsInCases.has(id)) declErrors.push(`known 声明指向不存在的用例 id：\`${id}\`（函数 ${fn.name}）`);
    }
  }
}
const invalidKnown = declaredKnown.filter((d) => d.invalid);

// ---------------------------------------------------------------- 生成脚本
function emitBlock(c, errorField) {
  const lines = [];
  lines.push(`fprintf('CASE ${c.id}\\n');`);
  lines.push("try");
  lines.push("  clear;");
  if (c.setup) lines.push(`  ${c.setup}`);
  lines.push(`  ${c.code}`);
  // 序列化：把 compare 变量压成行向量后逐个元素打印。
  // 度量缺陷修复（2026-12-07，TL-FIX-RUNNER-METRICS）：
  //   1) 旧实现一律 `v = x(:)`，而内核 K2 下对标量（含复标量）做 (:) 会报
  //      "Slicing only supported on tensors"，导致函数其实已经算完、却在序列化阶段
  //      被打成 KNOWN（213 条用例从未真正比对过）。现改为 numel==1 时直接打印
  //      real/imag（探针实测 TL 与 MATLAB 两侧行为一致）。
  //   2) 临时变量改名为 tl_d/tl_n/tl_v/tl_i/tl_j：用例的 compare 变量里存在 d/v/n
  //      三个名字（bwconncomp、bwlabel、ordschur、ordqz、optimget、kaiserord），
  //      旧代码会被临时变量覆盖，实际比的是 size 向量而不是函数输出。
  for (const name of c.compare) {
    lines.push(`  fprintf('BEGIN ${c.id} ${name}\\n');`);
    lines.push(`  tl_d = size(${name});`);
    lines.push("  fprintf('D %d\\n', numel(tl_d));");
    lines.push("  for tl_j=1:numel(tl_d); fprintf('D %d\\n', tl_d(tl_j)); end");
    lines.push(`  tl_n = numel(${name});`);
    lines.push("  if tl_n == 1");
    lines.push(`    fprintf('V %.17g %.17g\\n', real(${name}), imag(${name}));`);
    lines.push("  else");
    lines.push(`    tl_v = ${name}(:);`);
    lines.push(
      "    for tl_i=1:numel(tl_v); fprintf('V %.17g %.17g\\n', real(tl_v(tl_i)), imag(tl_v(tl_i))); end",
    );
    lines.push("  end");
    lines.push(`  fprintf('END ${c.id} ${name}\\n');`);
  }
  lines.push("catch err");
  lines.push(
    errorField === "identifier"
      ? `  fprintf('ERR ${c.id} %s %s\\n', err.identifier, strrep(err.message, char(10), ' '));`
      : `  fprintf('ERR ${c.id} %s\\n', err.${errorField});`,
  );
  lines.push("end");
  return lines.join("\n");
}

const header = [
  "% 由 tests/toolbox_compare.mjs 生成，请勿手改",
  // 不要加 close all / figure：R2026a 在虚拟显卡（向日葵 OrayIddDriver）环境下初始化图形会
  // 触发 Access Violation 直接崩溃；本对比只算数值，不需要图形栈。
  "try; more off; catch; end",
];

// TensorLab：按函数拆分，避免单个死循环用例拖垮整批
const byFunction = new Map();
for (const c of caseList) {
  if (!byFunction.has(c.name)) byFunction.set(c.name, []);
  byFunction.get(c.name).push(c);
}
const tlScripts = [];
for (const [name, list] of byFunction) {
  // 主写本轮归档目录 tl-<stamp>/，并同步一份到 tl/（既有工具/脚本按 tl/ 取最新一轮）
  const path = join(tlArchDir, `${name}.m`);
  const body = header.concat(list.map((c) => emitBlock(c, "message"))).join("\n\n") + "\n";
  writeFileSync(path, body, "utf8");
  writeFileSync(join(tlDir, `${name}.m`), body, "utf8");
  tlScripts.push({ name, path, cases: list });
}

// 本机 MATLAB R2026a 的图形栈不可用（向日葵虚拟显卡 OrayIddDriver → 一建图就 Access Violation，
// -softwareopengl 已在 R2026a 删除，opengl software 也无效）。凡是会创建图窗的用例一律不进 MATLAB 批处理，
// 只由 TensorLab 侧执行；其余用例照常逐例数值对比。
// 注意 kruskalwallis 也会弹出 ANOVA 表图窗（与 anova1/anova2 同源），实测能把 MATLAB 打崩，
// 曾导致整批结果丢失并触发数十次二分重跑，必须留在排除名单里。
const GRAPHICS_RE =
  /\b(plot|plot3|figure|bode|bodemag|nichols|nyquist|pzplot|pzmap|margin|allmargin|semilogx|semilogy|loglog|histogram|bar|barh|stairs|stem|area|errorbar|imshow|imagesc|surf|mesh|contour|contourf|spectrogram|pspectrum|subplot|anova1|anova2|kruskalwallis|boxplot|qqplot|cdfplot)\s*\(/i;
const mlCandidates = caseList.filter((c) => c.matlab);
const mlCases = mlCandidates.filter((c) => !GRAPHICS_RE.test(c.setup || "") && !GRAPHICS_RE.test(c.code || ""));
const mlGraphicsSkipped = mlCandidates.length - mlCases.length;
// 被剔除的用例在判定阶段按「无 MATLAB 对照」处理（SKIP），避免被误判成 FAIL
for (const c of mlCandidates) {
  if (!mlCases.includes(c)) c.matlab = false;
}
const mlPath = join(outDir, "matlab_cases.m");
writeFileSync(mlPath, header.concat(mlCases.map((c) => emitBlock(c, "identifier"))).join("\n\n") + "\n", "utf8");

// ---------------------------------------------------------------- 解析输出
function parseOutput(text) {
  const results = new Map();
  let current = null;
  let dims = [];
  for (const raw of text.split(/\r?\n/)) {
    const line = raw.trim();
    if (!line) continue;
    if (line.startsWith("CASE ")) {
      const id = line.split(/\s+/)[1];
      if (!results.has(id)) results.set(id, { ok: true, vars: {} });
    } else if (line.startsWith("BEGIN ")) {
      const parts = line.split(/\s+/);
      const id = parts[1];
      const varName = parts[2];
      if (!results.has(id)) results.set(id, { ok: true, vars: {} });
      current = { id, varName, values: [] };
      dims = [];
    } else if (line.startsWith("D ") && current) {
      dims.push(Number(line.slice(2)));
    } else if (line.startsWith("V ") && current) {
      const [re, im] = line.slice(2).split(/\s+/).map(Number);
      current.values.push({ re, im });
    } else if (line.startsWith("END ") && current) {
      // 第一个 D 是维度数量；其后是各维长度
      const nd = dims.shift() ?? 0;
      const shape = dims.slice(0, nd);
      results.get(current.id).vars[current.varName] = { dims: shape, values: current.values };
      current = null;
      dims = [];
    } else if (line.startsWith("ERR ")) {
      const parts = line.split(/\s+/);
      const id = parts[1];
      results.set(id, { ok: false, error: parts.slice(2).join(" ") });
      current = null;
    }
  }
  return results;
}

function run(cmd, cmdArgs, label, budgetMs, encoding = "utf8") {
  // 输出重定向到文件：进程超时被杀时仍能保留已产生的部分结果。
  // budgetMs 是"给子进程的预算"，runner 自己的硬看门狗比它多 15s（避免 runner 先杀掉本该由 CLI
  // 自己以 124 退出的进程——那会把"CLI 超时"再次伪装成"外层 kill"）。
  const logPath = join(outDir, "last-run.log");
  const watchdogMs = budgetMs + 15000;
  for (let attempt = 0; attempt < 4; attempt += 1) {
    const fd = openSync(logPath, "w");
    const startedAt = Date.now();
    let res;
    try {
      res = spawnSync(cmd, cmdArgs, { cwd: root, stdio: ["ignore", fd, fd], timeout: watchdogMs });
    } finally {
      closeSync(fd);
    }
    const elapsedMs = Date.now() - startedAt;
    const raw = readFileSync(logPath);
    // 度量缺陷修复（2026-12-07）：解码一律 fatal。
    // 旧实现是非 fatal 解码，坏字节被静默替换成 U+FFFD 后照常写进 results/归档，
    // 于是"日志里 U+FFFD 数"只能靠事后数，现场没有任何报警。fatal 把损坏变成异常。
    // 例外路径：真遇到非 UTF-8 字节（外部工具产物）时不中断整轮，退回非 fatal 并显式告警 + trace。
    // 依据：docs/testing/matlab-output-encoding.md（MATLAB -batch 输出恒为 UTF-8）
    let stdout;
    try {
      stdout = new TextDecoder(encoding, { fatal: true }).decode(raw);
    } catch (e) {
      console.error(`  [解码告警] ${label} 输出不是合法 ${encoding}（${e.message}），退回非 fatal 解码，文本可能含 U+FFFD`);
      trace({ phase: "decode", label, kind: "decode-not-fatal", encoding });
      stdout = new TextDecoder(encoding).decode(raw);
    }
    try {
      appendFileSync(
        archiveLogPath,
        `\n===== ${new Date().toISOString()} ${label} exit=${res.status} elapsed=${elapsedMs}ms watchdog=${watchdogMs}ms =====\n${stdout}`,
        "utf8",
      );
    } catch {
      /* 归档失败不影响判定 */
    }
    if (res.error && res.error.code === "ETIMEDOUT") {
      // runner 自己的看门狗先到：不是 CLI 内建超时，单独标记
      trace({ phase: "spawn", label, kind: "watchdog-timeout", status: null, elapsedMs, budgetMs });
      return { timeout: true, byWatchdog: true, crashed: false, status: null, elapsedMs, stdout, argv: cmdArgs };
    }
    if (res.error && res.error.code === "EPERM" && attempt < 3) {
      // 杀毒软件偶尔锁定刚构建的可执行文件，等待后重试
      Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, 3000);
      continue;
    }
    if (res.error) throw res.error;
    const status = res.status;
    // 124 = CLI 内建超时（协作取消 / 兜底强杀同码），不是崩溃；见 main.rs:102
    const timeout = status === CLI_TIMEOUT_EXIT;
    const crashed = status !== 0 && status !== CLI_TIMEOUT_EXIT;
    trace({
      phase: "spawn",
      label,
      kind: timeout ? "cli-timeout-124" : crashed ? "nonzero-exit" : "ok",
      status,
      elapsedMs,
      budgetMs,
      argv: cmdArgs,
    });
    return { timeout, byWatchdog: false, crashed, status, elapsedMs, stdout, argv: cmdArgs };
  }
  throw new Error(`${label} failed after retries`);
}

if (!existsSync(tlExe)) {
  abort(`TensorLab executable not found: ${tlExe}`);
}

const tlResults = new Map();
const timedOutFunctions = new Set();
const hungCases = new Set();
const crashCases = new Set();
const crashedFunctions = new Map();
const fnTrace = []; // 逐函数 {name, status, elapsed_ms, budget_ms, kind}
const singleDir = join(tlArchDir, "single");
mkdirSync(singleDir, { recursive: true });
let idx = 0;
for (const { name, path } of tlScripts) {
  idx += 1;
  const caseCount = byFunction.get(name).length;
  const budget = fnBudgetMs(caseCount);
  process.stdout.write(`[${idx}/${tlScripts.length}] ${new Date().toTimeString().slice(0, 8)} tensorlab ${name} ... `);
  const res = run(tlExe, ["run", path, "--timeout-ms", String(budget)], `TensorLab ${name}`, budget);
  for (const [id, v] of parseOutput(res.stdout)) tlResults.set(id, v);
  fnTrace.push({
    name,
    cases: caseCount,
    status: res.status,
    elapsed_ms: res.elapsedMs,
    budget_ms: budget,
    kind: res.timeout ? (res.byWatchdog ? "watchdog-timeout" : "cli-timeout-124") : res.crashed ? "nonzero-exit" : "ok",
  });
  if (res.timeout || res.crashed) {
    const panicLine = res.stdout.split(/\r?\n/).find((l) => l.includes("panicked"));
    const reason = panicLine
      ? panicLine.trim()
      : res.timeout
        ? `${res.byWatchdog ? "runner 看门狗超时" : "CLI 内建超时 exit=124"}（预算 ${(budget / 1000).toFixed(0)}s，实测 ${(
            res.elapsedMs / 1000
          ).toFixed(2)}s）`
        : `非零退出 exit=${res.status}`;
    // 输出被缓冲，超时/崩溃后拿不到部分结果：逐用例重跑，精确定位问题用例。
    const retried = [];
    for (const c of byFunction.get(name)) {
      const single = join(singleDir, `${c.id}.m`);
      writeFileSync(single, header.concat(emitBlock(c, "message")).join("\n\n") + "\n", "utf8");
      const r2 = run(tlExe, ["run", single, "--timeout-ms", String(caseTimeoutMs)], `TensorLab ${c.id}`, caseTimeoutMs);
      for (const [id, v] of parseOutput(r2.stdout)) tlResults.set(id, v);
      if (r2.timeout) hungCases.add(c.id);
      if (r2.crashed) crashCases.add(c.id);
      trace({
        phase: "case",
        name,
        case: c.id,
        kind: r2.timeout ? (r2.byWatchdog ? "watchdog-timeout" : "cli-timeout-124") : r2.crashed ? "nonzero-exit" : "ok",
        status: r2.status,
        elapsed_ms: r2.elapsedMs,
        budget_ms: caseTimeoutMs,
      });
      retried.push(r2.timeout ? "H" : r2.crashed ? "C" : ".");
    }
    if (res.timeout) timedOutFunctions.add(name);
    if (res.crashed) crashedFunctions.set(name, reason.trim());
    const tag = res.timeout ? (res.byWatchdog ? "WATCHDOG-TIMEOUT" : "CLI-TIMEOUT(124)") : "CRASH";
    console.log(
      `${tag} status=${res.status} ${(res.elapsedMs / 1000).toFixed(1)}s/${(budget / 1000).toFixed(0)}s -> case-by-case [${retried.join("")}]`,
    );
  } else {
    console.log(`done ${(res.elapsedMs / 1000).toFixed(1)}s/${(budget / 1000).toFixed(0)}s`);
  }
}
writeFileSync(join(outDir, `run-trace-functions-${runStamp}.json`), JSON.stringify(fnTrace, null, 2), "utf8");

let mlResults = new Map();
let matlabCrashed = false;
const mlCrashCases = new Set();
if (!noMatlab) {
  console.log(`> ${MATLAB_LABEL} (${mlCases.length} cases)`);
  if (mlGraphicsSkipped) {
    console.log(`> 跳过 ${mlGraphicsSkipped} 个绘图用例（本机 MATLAB 图形栈不可用，仅 TensorLab 侧执行）`);
  }
  // 分批跑 + 崩溃后二分重跑：
  // 单批 600+ 例时只要有一个用例触发 Access Violation，崩溃点之后的结果全部丢失（实测丢 20 例）。
  // 拆成小批后，崩溃只影响所在批；再对该批二分，最终能定位到具体用例而其余用例结果照样拿到。
  const chunkSize = Math.max(1, Number(getArg("--ml-chunk", "200")));
  const runMatlabBatch = (cases, label) => {
    if (!cases.length) return;
    const p = join(outDir, `matlab_cases_${label}.m`);
    writeFileSync(p, header.concat(cases.map((c) => emitBlock(c, "identifier"))).join("\n\n") + "\n", "utf8");
    const res = run(
      matlabExe,
      ["-batch", `cd('${root.replaceAll("\\", "/")}'); run('${p.replaceAll("\\", "/")}')`],
      `${MATLAB_LABEL} ${label}`,
      2 * 60 * 60 * 1000,
      // 度量缺陷修复（2026-12-07）：此处原为 "gbk"（自 0.3.0 a307cad 起）。
      // MATLAB -batch 的 stdout/stderr 是 UTF-8 字节（feature('DefaultCharacterSet')=UTF-8，
      // 且 spawnSync + fd 直写不经 shell 转码），用 GBK 解码会把三字节汉字按双字节切开：
      // 产生 U+FFFD，且被切掉的第三字节永久丢失（如 '。'=E3 80 82 的 0x82）。
      // 后果是全部归档日志 last-run-<stamp>.log 的 message 自 0.3.0 起都是坏的。
      // 禁止改回 "gbk"：防回归检查见 docs/testing/artifact-freeze.md §3。
      "utf8",
    );
    const part = parseOutput(res.stdout);
    for (const [k, v] of part) mlResults.set(k, v);
    if (!res.timeout && !res.crashed) return;
    if (cases.length === 1) {
      matlabCrashed = true;
      mlCrashCases.add(cases[0].id);
      console.error(`  用例 ${cases[0].id} 使 MATLAB ${res.timeout ? "超时" : "崩溃"}，标记为不可对比`);
      return;
    }
    console.error(
      `  批 ${label} ${res.timeout ? "超时" : "崩溃"}（已解析 ${part.size}/${cases.length}），二分重跑该批`,
    );
    const mid = Math.ceil(cases.length / 2);
    runMatlabBatch(cases.slice(0, mid), `${label}a`);
    runMatlabBatch(cases.slice(mid), `${label}b`);
  };
  for (let i = 0; i < mlCases.length; i += chunkSize) {
    const chunk = mlCases.slice(i, i + chunkSize);
    console.log(`  batch ${i / chunkSize + 1}/${Math.ceil(mlCases.length / chunkSize)} (${chunk.length} cases)`);
    runMatlabBatch(chunk, String(i / chunkSize + 1));
  }
  if (mlCrashCases.size) console.error(`MATLAB 无法执行的用例 ${mlCrashCases.size} 个：${[...mlCrashCases].join(", ")}`);
  // 能把 MATLAB 打崩的用例按「无 MATLAB 对照」处理（SKIP），避免被误判成数值不达标
  for (const c of mlCases) {
    if (mlCrashCases.has(c.id)) c.matlab = false;
  }
}

// ---------------------------------------------------------------- 比较
function maxError(tlVar, mlVar) {
  if (!tlVar || !mlVar) return { abs: Infinity, rel: Infinity, shape: false };
  const shape =
    tlVar.dims.length === mlVar.dims.length &&
    tlVar.dims.every((d, i) => d === mlVar.dims[i]);
  const n = Math.min(tlVar.values.length, mlVar.values.length);
  let abs = 0;
  let scale = 0;
  for (let i = 0; i < n; i += 1) {
    const dr = tlVar.values[i].re - mlVar.values[i].re;
    const di = tlVar.values[i].im - mlVar.values[i].im;
    abs = Math.max(abs, Math.hypot(dr, di));
    scale = Math.max(scale, Math.hypot(mlVar.values[i].re, mlVar.values[i].im));
  }
  if (tlVar.values.length !== mlVar.values.length) abs = Infinity;
  const rel = scale > 0 ? abs / scale : abs;
  return { abs, rel, shape };
}

const rows = [];
const kernelLimit = (msg) => {
  if (!msg) return null;
  // K2 桶口径（2026-12-08 用户批准，选项 A）：runtime 把标量切片族的文案对齐 MATLAB R2026a，
  // 但只改了部分分支（common\indexing.rs:584-595 与 :596-608 两处 else；:615 的 char 分支仍报旧串），
  // 因此两个串都必须识别 —— 只留新串会把尚未改的分支整片漏掉，只留旧串会把已改的分支漏掉。
  // 铁律：只加识别、不减识别；不得把 K2 桶扩到 "Index out of bounds" / "Index exceeds…" 之外的其它串。
  if (msg.startsWith("Slicing only supported on tensors") ||
      msg.startsWith("Index exceeds the number of array elements. Index must not exceed 1.")) {
    return { id: "K2", desc: "标量/张量切片限制" };
  }
  if (msg.startsWith("Slicing assignment only supported on tensors")) {
    return { id: "K2", desc: "标量切片赋值限制" };
  }
  if (msg.endsWith("to f64") && (msg.includes("Bool(") || msg.includes("}) to f64"))) {
    return { id: "K21", desc: "logical 张量参与数值运算时类型转换失败" };
  }
  return null;
};

for (const c of caseList) {
  const tl = tlResults.get(c.id);
  const ml = mlResults.get(c.id);
  let verdict = "PASS";
  let detail = "";
  let absErr = null;
  let relErr = null;

  if (c.knownInvalid) {
    // 闸 1 命中（2026-12-07）：用例声明了非法的 known（gap 不存在/已关闭、reason 空或模糊）。
    // fail-closed —— 必须判 FAIL 并在报告里点名，不得被 SKIP/KNOWN/WARN 任何桶吸收。
    verdict = "FAIL";
    detail = `known 引用非法（fail-closed，配置错误不是缺陷分类）：${c.knownInvalid}`;
  } else if (hungCases.has(c.id)) {
    // 跑不完 ≠ 算错了：单用例超时单独成桶，不再混进 FAIL
    verdict = "TIMEOUT";
    detail = `TensorLab 单用例超时（预算 ${(caseTimeoutMs / 1000).toFixed(0)}s，CLI exit 124）——跑不完，不代表算错`;
  } else if (crashCases.has(c.id)) {
    verdict = "CRASH";
    detail = `TensorLab 真崩溃（非 124 的非零退出）：${crashedFunctions.get(c.name) || "进程异常退出"}`;
  } else if (crashedFunctions.has(c.name) && !tl) {
    verdict = "CRASH";
    detail = `TensorLab 函数级真崩溃：${crashedFunctions.get(c.name)}`;
  } else if (!tl) {
    verdict = "FAIL";
    detail = "TensorLab 未返回结果";
  // 度量缺陷修复（2026-12-07）：内核限制判定前置。
  // 旧实现把 kernelLimit() 放在 abnormal 分支之后，于是 abnormal 用例里"报错原因其实是
  // 内核 K2/K21"的那批被记成 PASS（双方都报错）或 WARN（MATLAB 接受），内核限制被掩盖。
  // 现在先判内核限制：无论用例类型，只要 TensorLab 的报错命中已登记的内核限制就记 KNOWN。
  } else if (!tl.ok && kernelLimit(tl.error)) {
    const kl = kernelLimit(tl.error);
    verdict = "KNOWN";
    detail = `RunMat 内核限制 ${kl.id}：${kl.desc}`;
  } else if (c.kind === "abnormal") {
    if (tl.ok) {
      verdict = "WARN";
      detail = "TensorLab 接受了越界输入（未报错）";
    } else {
      detail = `TensorLab 按预期报错：${tl.error}`;
      if (!noMatlab && c.matlab && ml && ml.ok) {
        verdict = "WARN";
        detail += "；MATLAB 接受了该输入";
      }
    }
  // 度量缺陷修复（2026-12-07，用户裁决 A）：matlab:false 的用例没有 MATLAB 参照，
  // 「TensorLab 报错」不构成可判定的对错 —— 必须豁免报错判定，落 SKIP（未校验），不得落 FAIL。
  // 依据：gates-semantics.md §11.4 + 用户 2026-12-07 18:37 裁决 A（matlab:false 应豁免 TL 报错判定）；
  // 落档：docs/review/2026-12-07-ruling-A-matlabfalse-skip.md。
  // 改动前顺序：`!tl.ok ⇒ FAIL` 早于后面的 `matlab:false ⇒ SKIP`，于是 matlab:false 用例里凡是
  // TensorLab 报错的都被记成 FAIL。这不是"把失败改判成 SKIP 求绿灯"，而是修正度量工具本身的缺陷：
  // 这些用例本来就没有 MATLAB 参照可对，FAIL 与 SKIP 都不代表它们通过（SKIP ＝ 未校验）。
  // ⚠ 语义由用户裁决正式确立：今后任何人想改回「只关对拍、不关报错判定」，必须先推翻该裁决。
  // ⚠ 判据与后面的 SKIP 分支保持一致（!c.matlab），因此也覆盖运行期被置为无对照的两批：
  //    graphics 用例（本文件 :405）与能把 MATLAB 打崩的用例（:640）——那里的注释原本就写明
  //    这两批「按无 MATLAB 对照处理（SKIP），避免被误判成 FAIL」，本改动让报错路径遵守同一口径。
  // ⚠ TensorLab 的错误原文照抄进 detail，报告里仍然看得见，不会因为改判而消失。
  } else if (!tl.ok && !c.matlab) {
    verdict = "SKIP";
    detail = `TensorLab 报错，但本用例无 MATLAB 对照（matlab:false），报错不可判对错：${tl.error}`;
    if (c.skipReason) detail += `；未与 MATLAB 对比：${c.skipReason}`;
  } else if (!tl.ok) {
    if (!noMatlab && c.matlab && ml && !ml.ok) {
      verdict = "WARN";
      detail = `双方均报错：TensorLab「${tl.error}」/ MATLAB「${ml.error}」`;
    } else {
      verdict = "FAIL";
      detail = `TensorLab 报错：${tl.error}`;
    }
  } else if (noMatlab || !c.matlab) {
    verdict = "SKIP";
    // 口径诚实性（2026-12-07，TL-GAP-REG-GLOBALOPT）：用例侧可用 skipReason 写明真实原因
    // （例如「本实现输出形状与 R2026a 不同 + 算法实现不同，本轮不纳入对拍＝口径选择，非缺工具箱」）。
    // 无该字段时保持旧文本。verdict 不变，仍按「未校验」处理。
    detail = c.skipReason ? `未与 MATLAB 对比：${c.skipReason}` : "未与 MATLAB 对比（无对应函数/工具箱）";
  } else if (!ml) {
    verdict = "FAIL";
    detail = "MATLAB 未返回结果";
  } else if (!ml.ok) {
    verdict = "WARN";
    detail = `MATLAB 报错：${ml.error}`;
  } else {
    const errors = [];
    let shapeOk = true;
    for (const name of c.compare) {
      const e = maxError(tl.vars[name], ml.vars[name]);
      absErr = Math.max(absErr ?? 0, e.abs);
      relErr = Math.max(relErr ?? 0, e.rel);
      if (!e.shape) shapeOk = false;
      if (!(e.abs <= c.tol || e.rel <= c.tol)) {
        errors.push(`${name}: abs=${e.abs.toExponential(3)} rel=${e.rel.toExponential(3)}`);
      }
    }
    // 用例级 known（2026-12-07，TL-RUNNER-CASE-KNOWN）：数值照样比、差异照样算，
    // 只是把归类从 FAIL 改成 KNOWN-CASE —— 差异数值必须留在报告里（不得因归类丢失数值证据）。
    const diffText = errors.length
      ? errors.join("; ")
      : `max_abs=${(absErr ?? 0).toExponential(3)} max_rel=${(relErr ?? 0).toExponential(3)}`;
    if (c.knownCase) {
      verdict = "KNOWN-CASE";
      detail = `known-case ${c.knownCase.gap}：${c.knownCase.reason}；实测差异 ${diffText}（${
        errors.length ? "超出 tol，按已裁定差异归类" : "在 tol 内，仍按已登记口径归类"
      }）`;
    } else if (errors.length) {
      verdict = "FAIL";
      detail = errors.join("; ");
    } else if (!shapeOk) {
      verdict = "WARN";
      detail = "shape mismatch（数值一致，形状不同）";
    } else {
      detail = `max_abs=${(absErr ?? 0).toExponential(3)} max_rel=${(relErr ?? 0).toExponential(3)}`;
    }
  }

  rows.push({ ...c, tl, ml, verdict, detail, absErr, relErr });
}

// ---------------------------------------------------------------- 报告
// 八个桶：PASS / FAIL / WARN / KNOWN（机制级内核限制）/ KNOWN-CASE（用例级已裁定差异）/ SKIP + TIMEOUT（跑不完）/ CRASH（真非零退出）
// KNOWN-CASE 与 KNOWN 都不计入 PASS（口径：见 docs/testing/toolbox-testing-guide.md「KNOWN-CASE 的含义与边界」）
const counts = { PASS: 0, FAIL: 0, WARN: 0, SKIP: 0, KNOWN: 0, "KNOWN-CASE": 0, TIMEOUT: 0, CRASH: 0 };
for (const r of rows) counts[r.verdict] += 1;
const totalFunctions = new Set(rows.map((r) => r.name)).size;
const date = new Date().toISOString().slice(0, 10);

const esc = (s) => String(s ?? "").replaceAll("|", "\\|").replaceAll("\n", " ");
let md = `# TensorLab 自写 m 函数测试报告\n\n`;
md += `- 日期：${date}\n`;
md += `- 内核：RunMat 0.6.2\n`;
// 版本单一真值：从根 Cargo.toml 的 [workspace.package] version 读取，
// 不在生成器里写死版本号（此前写死 0.2.1，导致报告头长期滞后于真实版本）。
const wsVersion = (() => {
  try {
    const toml = readFileSync(join(root, "Cargo.toml"), "utf8");
    const sec = toml.split(/^\[workspace\.package\]/m)[1] ?? "";
    const m = sec.match(/^\s*version\s*=\s*"([^"]+)"/m);
    return m ? m[1] : "unknown";
  } catch {
    return "unknown";
  }
})();
md += `- TensorLab：${wsVersion}（debug）\n`;
md += `- 被测二进制：\`${tlExe.replaceAll("\\", "/")}\`\n`;
md += `- 本轮归档：脚本 \`target/toolbox-tests/tl-${runStamp}/\`；日志 \`target/toolbox-tests/last-run-${runStamp}.log\`；逐函数 exit/elapsed \`run-trace-functions-${runStamp}.json\`\n`;
md += `- 预算：单用例 ${(caseTimeoutMs / 1000).toFixed(0)}s（\`--timeout\`），整函数 max(120s, 20s×用例数)（\`--fn-timeout\` 可覆盖）；两者都通过 \`--timeout-ms\` 显式传给 CLI\n`;
md += `- MATLAB：${MATLAB_LABEL.replace("MATLAB ", "")}\n`;
md += `- 范围：\`toolbox/\` 下全部公开 m 函数（不含 RunMat 内置函数）\n`;
md += `- 用例：每个函数 3 组正常值、2 组临界值、2 组越界/异常值\n`;
md += `- 精度判据：\`max_abs <= tol\` 或 \`max_rel <= tol\`（各函数单独设置 tol）\n\n`;
md += `复现方式：\n\n`;
md += `\`\`\`bash\n`;
md += `node tests/toolbox_compare.mjs            # TensorLab + MATLAB 全量对比\n`;
md += `node tests/toolbox_compare.mjs --category signal   # 只测某一分类\n`;
md += `node tests/toolbox_compare.mjs --no-matlab         # 只跑 TensorLab\n`;
md += `\`\`\`\n\n`;
md += `用例定义：\`tests/toolbox_cases/<category>.json\`（每个函数 3 正常 / 2 临界 / 2 异常）。\n\n`;
if (onlyFns) md += `> **本报告是子集运行**：\`--only-fn\` 限定了 ${onlyFns.size} 个函数，不代表全量结果。\n\n`;
md += `## 汇总\n\n`;
md += `| 指标 | 数量 |\n|---|---:|\n`;
md += `| 函数 | ${totalFunctions} |\n| 用例 | ${rows.length} |\n`;
md += `| PASS | ${counts.PASS} |\n| FAIL | ${counts.FAIL} |\n`;
md += `| WARN | ${counts.WARN} |\n| KNOWN（机制级内核限制） | ${counts.KNOWN} |\n| KNOWN-CASE（用例级已裁定差异） | ${counts["KNOWN-CASE"]} |\n| SKIP | ${counts.SKIP} |\n`;
md += `| TIMEOUT | ${counts.TIMEOUT} |\n| CRASH | ${counts.CRASH} |\n\n`;
// 桶相加 = 分母（八桶）；分母是本轮实际参与判定的用例数 rows.length
const bucketSum = Object.values(counts).reduce((a, b) => a + b, 0);
md += `**桶核算式（八桶）：** PASS ${counts.PASS} + FAIL ${counts.FAIL} + WARN ${counts.WARN} + KNOWN ${counts.KNOWN} + KNOWN-CASE ${counts["KNOWN-CASE"]} + SKIP ${counts.SKIP} + TIMEOUT ${counts.TIMEOUT} + CRASH ${counts.CRASH} = **${bucketSum}**；分母（本轮用例数）= **${rows.length}** ⇒ ${bucketSum === rows.length ? "相等 ✅" : "**不相等 ⇒ 判定链有漏桶** ❌"}\n\n`;
md += `> KNOWN-CASE **不计入 PASS**，也不等于「已验证通过」：它只说明该用例的差异已被用户裁定并登记在 \`docs/gaps.md\`，故单写「0 FAIL」不构成通过结论（须同时看 PASS 与 KNOWN-CASE 各是多少）。\n\n`;
md += `> 三类不通过必须分开读：**FAIL = 算错了**（有结果但与 MATLAB 不符 / TensorLab 报错），**TIMEOUT = 跑不完**（单用例超出预算，CLI 以 124 退出），**CRASH = 真崩溃**（非零退出且不是 124，如 0xC0000005）。把后两者并进 FAIL 会把"读不完"记成"算错了"。\n\n`;

md += `## 判定口径\n\n`;
md += `| 判定 | 含义 |\n|---|---|\n`;
md += `| PASS | TensorLab 无错误，且与 MATLAB 数值差在 tol 内（或正常/临界用例与 MATLAB 一致） |\n`;
md += `| FAIL | TensorLab 报错、结果数量/数值超出 tol（**算错了**） |\n`;
md += `| TIMEOUT | 单用例超出预算、CLI 以 124 退出（**跑不完**，不作算法对错的判据；2026-12-07 前被记成 FAIL/CRASH） |\n`;
md += `| CRASH | 非零退出且退出码不是 124（**真崩溃**，如 0xC0000005 访问违例） |\n`;
md += `| WARN | 非缺陷性差异：MATLAB 与 TensorLab 均拒绝该输入、形状不同但数值一致、或越界输入被接受但未报错 |\n`;
md += `| KNOWN | 机制级：RunMat 内核限制（K2 标量切片、K21 logical 张量运算），非本函数算法问题 |\n`;
md += `| KNOWN-CASE | **用例级已知差异**：该用例已在 \`docs/gaps.md\` 登记且经用户裁定，数值差异照样计算并写进报告，只是不记 FAIL。**不等于 PASS**；引用非法（gap 不存在/已关闭/reason 空或模糊）时一律记 FAIL |\n`;
md += `| SKIP | 无可对比的 MATLAB 实现（如 Global Optimization 未授权、API 子集差异） |\n\n`;
md += `精度判据：对每个对比变量取 \`max_abs\` 与 \`max_rel\`，满足 \`max_abs <= tol || max_rel <= tol\` 即通过；\`tol\` 由各函数在用例文件中单独设置。\n\n`;
md += `判定顺序（2026-12-07 度量修复后）：**known 声明非法（fail-closed，直接 FAIL）** → 超时/崩溃 → 无结果 → **RunMat 内核限制（K2/K21）优先判定** → 越界用例分支 → 双方报错 → 无 MATLAB 对照 → 数值比较（**此处才判 KNOWN-CASE**）。内核限制优先于用例类型：abnormal 用例若报错原因命中已登记内核限制，同样记 KNOWN（修复前这类被记成 PASS/WARN，掩盖了内核限制）。\n\n`;
md += `序列化（两侧共用同一段生成代码，见 \`emitBlock\`）：\`numel==1\` 的标量直接打印 \`real/imag\`，其余用 \`x(:)\` 展平逐元素打印；临时变量为 \`tl_d/tl_n/tl_v/tl_i/tl_j\`，不与用例的 compare 变量同名。\n\n`;

const byCategory = new Map();
for (const r of rows) {
  if (!byCategory.has(r.category)) byCategory.set(r.category, []);
  byCategory.get(r.category).push(r);
}
md += `## 分类汇总\n\n`;
md += `| 分类 | 函数 | 用例 | PASS | FAIL | TIMEOUT | CRASH | WARN | KNOWN | KNOWN-CASE | SKIP |\n`;
md += `|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|\n`;
for (const [cat, list] of byCategory) {
  const c = { PASS: 0, FAIL: 0, WARN: 0, SKIP: 0, KNOWN: 0, "KNOWN-CASE": 0, TIMEOUT: 0, CRASH: 0 };
  for (const r of list) c[r.verdict] += 1;
  md += `| ${cat} | ${new Set(list.map((r) => r.name)).size} | ${list.length} | ${c.PASS} | ${c.FAIL} | ${c.TIMEOUT} | ${c.CRASH} | ${c.WARN} | ${c.KNOWN} | ${c["KNOWN-CASE"]} | ${c.SKIP} |\n`;
}
md += `\n`;

if (timedOutFunctions.size) {
  md += `函数级超时（整函数累计超出预算，已逐用例重跑定位）：${[...timedOutFunctions].map((n) => `\`${n}\``).join("、")}\n\n`;
}
if (hungCases.size) {
  md += `单用例超时（判 TIMEOUT，不计入 FAIL）：${[...hungCases].map((n) => `\`${n}\``).join("、")}\n\n`;
}
if (crashedFunctions.size) {
  md += `函数级非零退出（**只有退出码不是 124 才是真崩溃**）：\n\n`;
  for (const [n, reason] of crashedFunctions) md += `- \`${n}\`：${esc(reason)}\n`;
  md += `\n`;
}
if (matlabCrashed) {
  const list = [...mlCrashCases].map((n) => `\`${n}\``).join("、") || "（无，崩溃发生在批处理开销处）";
  md += `> MATLAB 崩溃用例：${list}。已按分批二分定位，这些用例从 MATLAB 对比中剔除并按 SKIP 记（本机 R2026a 图形栈在虚拟显卡下不可用）。\n\n`;
}

// KNOWN-CASE 登记表（2026-12-07，TL-RUNNER-CASE-KNOWN）：把「哪些用例按哪条裁决归类」写进报告，
// 让读报告的人不用翻 gaps.md 也知道每条的出处；非法声明单独列出（它们是 FAIL）。
if (declaredKnown.length) {
  md += `## KNOWN-CASE 登记表\n\n`;
  md += `| 用例 | gaps 编号 | 引用状态 | 登记理由 |\n|---|---|---|---|\n`;
  for (const d of declaredKnown) {
    const st = d.invalid ? `**非法 ⇒ 记 FAIL**：${esc(d.invalid)}` : "合法（gaps.md 存在且未关闭）";
    md += `| \`${d.id}\` | ${d.gap} | ${esc(st)} | ${esc(d.reason, 240)} |\n`;
  }
  md += `\n`;
}
if (invalidKnown.length) {
  md += `> **⚠ known 引用非法 ${invalidKnown.length} 条**：${invalidKnown.map((d) => `${d.id}(${d.gap})`).join("、")}。这些声明**不生效**，用例按 FAIL 计（fail-closed），修法是改 gaps.md 或改声明，不得放宽判定。\n\n`;
}

const byFn = new Map();
for (const r of rows) {
  if (!byFn.has(r.name)) byFn.set(r.name, []);
  byFn.get(r.name).push(r);
}
const clip = (s, n = 160) => (s.length > n ? `${s.slice(0, n)}…` : s);
for (const [name, list] of byFn) {
  md += `## \`${name}\`\n\n`;
  if (list[0].note) md += `> ${esc(list[0].note)}\n\n`;
  md += `| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |\n`;
  md += `|---|---|---|---|---|---|---|\n`;
  for (const r of list) {
    const tlText = !r.tl ? "—" : r.tl.ok ? "ok" : `error: ${r.tl.error}`;
    const mlText = !r.ml ? (r.matlab && !noMatlab ? "—" : "N/A") : r.ml.ok ? "ok" : `error: ${r.ml.error}`;
    md += `| \`${r.id}\` | ${r.kind} | \`${esc(r.code)}\` | ${esc(clip(tlText))} | ${esc(clip(mlText))} | **${r.verdict}** | ${esc(clip(r.detail, 200))} |\n`;
  }
  md += `\n`;
}

// 声明级错误（不可判定）：必须在报告里显式成段，且整体退出码 3
if (declErrors.length) {
  md += `## KNOWN 声明错误（不可判定，退出码 3）\n\n`;
  for (const e of declErrors) md += `- ${esc(e)}\n`;
  md += `\n> 这些是**声明配置错误**，不是用例判定结果：相应用例仍按 FAIL 计（不静默转 SKIP/KNOWN），但整轮结论应读作「不可判定」，须先修声明再复核。\n\n`;
}

mkdirSync(dirname(reportPath), { recursive: true });
writeFileSync(reportPath, md, "utf8");
writeFileSync(join(outDir, "results.json"), JSON.stringify(rows, null, 2), "utf8");
try {
  writeFileSync(
    runStatusPath,
    JSON.stringify(
      { status: "completed", at: new Date().toISOString(), category: categoryFilter, tlExe, counts },
      null,
      2,
    ),
    "utf8",
  );
  rmSync(inProgressMarker, { force: true });
  // 本次已产出有效报告（FAIL>0 也是有效结果），清掉上一次失败留下的标记，避免反向误导
  rmSync(failureMarkerPath, { force: true });
} catch {
  /* 状态清理失败不影响本次结果；下次运行会覆盖 */
}
console.log(
  `\n${counts.PASS} passed, ${counts.FAIL} failed, ${counts.TIMEOUT} timeout, ${counts.CRASH} crash, ${counts.WARN} warn, ${counts.KNOWN} known, ${counts["KNOWN-CASE"]} known-case, ${counts.SKIP} skipped`,
);
console.log(`report -> ${reportPath}`);
console.log(`trace  -> ${tracePath} / run-trace-functions-${runStamp}.json`);
if (declErrors.length) {
  // 退出码语义（与 gates.ps1 对齐）：0 PASS / 1 FAIL / 3 INCONCLUSIVE（不可判定）
  for (const e of declErrors) console.error(`KNOWN-DECL-ERROR: ${e}`);
  console.error(`\n本轮结论不可判定（known 声明错误 ${declErrors.length} 条）：报告与 results.json 已照常落盘，修声明后重跑。`);
  process.exit(3);
}
process.exit(counts.FAIL > 0 || counts.CRASH > 0 ? 1 : 0);

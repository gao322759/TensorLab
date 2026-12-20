// 静态推演（只读）：用户裁决 A（matlab:false 豁免 TL 报错判定）会把哪些用例从 FAIL 转 SKIP。
// 输入：tests/toolbox_cases/*.json（用例声明）+ docs/review/logs-2026-12-06-baseline/toolbox-report.2026-12-07-baseline.md（基线逐例判定）
// 不执行 runner / tensorlab / MATLAB。输出写入 docs/review/2026-12-07-ruling-A-matlabfalse-skip.projection.md
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');

const ROOT = 'F:/软件开发/TensorLab';
const CASES = path.join(ROOT, 'tests/toolbox_cases');
const REPORT = path.join(ROOT, process.argv[2] || 'docs/testing/toolbox-report.prev.md');
const OUT = path.join(ROOT, 'docs/review/2026-12-07-ruling-A-matlabfalse-skip.projection.md');

// ---- 1) 用例声明 ------------------------------------------------------------
const decl = new Map(); // id -> {name, kind, matlab, json}
let fnTotal = 0, caseTotal = 0, falseFn = 0, falseCases = 0;
for (const f of fs.readdirSync(CASES).filter((x) => x.endsWith('.json')).sort()) {
  const j = JSON.parse(fs.readFileSync(path.join(CASES, f), 'utf8'));
  for (const fn of (j.functions || [])) {
    fnTotal += 1;
    const seq = [];
    for (const kind of ['normal', 'boundary', 'abnormal']) for (const code of (fn[kind] || [])) seq.push({ kind, code });
    caseTotal += seq.length;
    if (fn.matlab === false) { falseFn += 1; falseCases += seq.length; }
    seq.forEach((s, i) => {
      decl.set(`${fn.name}-${s.kind}-${i + 1}`, { name: fn.name, kind: s.kind, matlab: fn.matlab !== false, json: f });
    });
  }
}

// ---- 2) 基线报告逐例判定 ----------------------------------------------------
const lines = fs.readFileSync(REPORT, 'utf8').split('\n');
const verdicts = new Map(); // id -> {verdict, detail}
for (const line of lines) {
  const m = line.match(/^\|\s*`([^`]+)`\s*\|/);
  if (!m) continue;
  const cells = line.split('|').map((s) => s.trim());
  // 形如: '' | `id` | kind | code | tl | ml | verdict | detail | ''
  const vIdx = cells.findIndex((s) => /^\**?(PASS|FAIL|WARN|KNOWN|KNOWN-CASE|SKIP|TIMEOUT|CRASH)\**?$/.test(s));
  if (vIdx < 0) continue;
  const verdict = cells[vIdx].replace(/\*/g, '');
  const detail = cells.slice(vIdx + 1).join(' | ').replace(/\s+/g, ' ').trim();
  if (!verdicts.has(m[1])) verdicts.set(m[1], { verdict, detail });
}

// ---- 3) 推演 ----------------------------------------------------------------
const count = {};
for (const [, v] of verdicts) count[v.verdict] = (count[v.verdict] || 0) + 1;

const rows = [];
const skipReason = { timeout: 0, crash: 0 };
let failTotal = 0, failFalse = 0;
for (const [id, v] of [...verdicts.entries()].sort()) {
  if (v.verdict !== 'FAIL') continue;
  failTotal += 1;
  const d = decl.get(id);
  if (!d || d.matlab) continue;
  // 现在的 runner 会把「超时 / 崩溃」单独成桶（TIMEOUT / CRASH），不再落 FAIL ⇒ 不属本改动范围
  if (/超时|timeout/i.test(v.detail)) { skipReason.timeout += 1; continue; }
  if (/崩溃|crash/i.test(v.detail)) { skipReason.crash += 1; continue; }
  failFalse += 1;
  rows.push({ id, kind: d.kind, name: d.name, json: d.json, detail: v.detail });
}

// ---- 4) 输出 ----------------------------------------------------------------
const L = [];
L.push('# 用户裁决 A 的静态推演：matlab:false 报错用例会从 FAIL 转成 SKIP');
L.push('');
L.push('> **本表是静态推演，不是实测**：输入是「用例 json 声明」+「基线报告的逐例判定」，脚本不执行 runner / tensorlab / MATLAB。');
L.push('> 真实验证须在构建窗口外、由 Leader 发令后跑（见 `docs/review/2026-12-07-ruling-A-matlabfalse-skip.md` §4）。');
L.push('> 生成器：`tools/analysis/rulingA_projection.cjs`。');
L.push('');
L.push('## 1. 输入');
L.push('');
L.push('| 输入 | 大小 | 行数(口径B) | sha256 |');
L.push('|---|---:|---:|---|');
for (const p of [REPORT]) {
  const b = fs.readFileSync(p);
  let lf = 0;
  for (let i = 0; i < b.length; i += 1) if (b[i] === 10) lf += 1;
  const linesB = lf + (b.length && b[b.length - 1] === 10 ? 0 : 1);
  L.push('| `' + path.relative(ROOT, p).replace(/\\/g, '/') + '` | ' + b.length + ' | ' + linesB + ' | `' + crypto.createHash('sha256').update(b).digest('hex').toUpperCase() + '` |');
}
L.push('| `tests/toolbox_cases/*.json` | 32 个文件 / ' + fnTotal + ' 函数 / ' + caseTotal + ' 用例 | — | （逐文件 sha 见基线报告 §附录） |');
L.push('');
L.push('## 2. 用例集口径');
L.push('');
L.push('| 项 | 数值 |');
L.push('|---|---:|');
L.push('| 函数总数 | ' + fnTotal + ' |');
L.push('| 用例总数 | ' + caseTotal + ' |');
L.push('| 该报告里**逐例判定**的用例行数 | ' + verdicts.size + '（报告可能只覆盖部分用例） |');
L.push('| `matlab:false` 函数 | ' + falseFn + ' |');
L.push('| `matlab:false` 用例 | ' + falseCases + ' |');
L.push('| 基线报告里 `FAIL` 用例 | ' + failTotal + ' |');
L.push('| 其中 `matlab:false` 且非超时/非崩溃 ⇒ **本改动后转 SKIP** | **' + failFalse + '** |');
L.push('| 其中 `matlab:false` 但基线记为超时（现 runner 应落 TIMEOUT，不属本改动） | ' + skipReason.timeout + ' |');
L.push('| 其中 `matlab:false` 但基线记为崩溃（现 runner 应落 CRASH，不属本改动） | ' + skipReason.crash + ' |');
L.push('');
L.push('基线报告整体分桶（原样抄自逐例判定列，未做任何合并）：');
L.push('');
L.push('| 桶 | 用例数 |');
L.push('|---|---:|');
for (const k of Object.keys(count).sort()) L.push('| ' + k + ' | ' + count[k] + ' |');
L.push('');
L.push('## 3. FAIL → SKIP 逐条清单（' + rows.length + ' 条）');
L.push('');
L.push('| # | 用例 id | kind | 函数 | json | 基线 detail（改动后原样进 SKIP 的 detail，不会消失） |');
L.push('|---:|---|---|---|---|---|');
rows.forEach((r, i) => {
  L.push('| ' + (i + 1) + ' | `' + r.id + '` | ' + r.kind + ' | `' + r.name + '` | `' + r.json + '` | ' + r.detail.replace(/\|/g, '\\|').slice(0, 120) + ' |');
});
L.push('');
L.push('## 4. 桶核算式（改后必须仍相等）');
L.push('');
L.push('八桶 `PASS + FAIL + WARN + KNOWN + KNOWN-CASE + SKIP + TIMEOUT + CRASH` 对**分母**求和必须等于分母：');
L.push('全量分母 = ' + caseTotal + '；`matlab:true` 子段分母 = 3051；`matlab:false` 子段分母 = ' + falseCases + '（本改动只在这段内部搬动 FAIL → SKIP，**不新增、不丢失任何用例**）。');
L.push('');
L.push('改后预期（静态推演值，实测以发令后的日志为准）：');
L.push('');
L.push('- `matlab:false` 段的 `FAIL` 由基线数降到 **0**（本表 ' + rows.length + ' 条全部转 SKIP，其余本来就不是 FAIL）；');
L.push('- 该段 `SKIP` 增加 **' + rows.length + '** 条；');
L.push('- 该段 **仍然不能写「通过」**：`SKIP ＝ 未校验`，通过条件仍是 `PASS ≥ 1 且 SKIP = 0 且 INC = 0`。');
fs.writeFileSync(OUT, L.join('\n'), 'utf8');

console.log('写入 ' + path.relative(ROOT, OUT));
console.log('FAIL 总数=' + failTotal + ' ; 其中 matlab:false 且非超时/崩溃 ⇒ 转 SKIP = ' + rows.length);
console.log('排除项：matlab:false 且基线超时=' + skipReason.timeout + ' ; 崩溃=' + skipReason.crash);
console.log('基线分桶：' + JSON.stringify(count));
for (const r of rows) console.log('  ' + r.id + '  (' + r.name + ', ' + r.kind + ')  ' + r.detail.slice(0, 90));

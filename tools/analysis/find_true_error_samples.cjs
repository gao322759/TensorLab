// 只读：从某个逐例报告里找出「matlab:true 且 verdict=KNOWN(TL 报错命中 K2/K21)」的样本
const fs = require('fs');
const path = require('path');
const ROOT = 'F:/软件开发/TensorLab';
const CASES = path.join(ROOT, 'tests/toolbox_cases');

const matlabOf = new Map();
for (const f of fs.readdirSync(CASES).filter((x) => x.endsWith('.json'))) {
  const j = JSON.parse(fs.readFileSync(path.join(CASES, f), 'utf8'));
  for (const fn of (j.functions || [])) matlabOf.set(fn.name, fn.matlab !== false);
}

const file = process.argv[2] || 'docs/testing/toolbox-report.prev.md';
const lines = fs.readFileSync(path.join(ROOT, file), 'utf8').split('\n');
const rows = [];
for (const line of lines) {
  const m = line.match(/^\|\s*`([^`]+)`\s*\|/);
  if (!m) continue;
  const cells = line.split('|').map((s) => s.trim());
  const vIdx = cells.findIndex((s) => /^\**?(PASS|FAIL|WARN|KNOWN|KNOWN-CASE|SKIP|TIMEOUT|CRASH)\**?$/.test(s));
  if (vIdx < 0) continue;
  const verdict = cells[vIdx].replace(/\*/g, '');
  const detail = cells.slice(vIdx + 1).join(' | ').replace(/\s+/g, ' ').trim();
  const fn = m[1].replace(/-(normal|boundary|abnormal)-\d+$/, '');
  rows.push({ id: m[1], fn, verdict, detail, matlab: matlabOf.get(fn) });
}
console.log('报告 ' + file + ' 逐例 ' + rows.length + ' 条');
const knownTrue = rows.filter((r) => r.verdict === 'KNOWN' && r.matlab === true);
console.log('matlab:true 且 KNOWN（= TL 报错但命中内核限制）样本 = ' + knownTrue.length);
for (const r of knownTrue) console.log('  ' + r.id + '  ' + r.detail.slice(0, 90));
const fns = [...new Set(knownTrue.map((r) => r.fn))];
console.log('涉及函数：' + (fns.join(', ') || '(无)'));
const errTrue = rows.filter((r) => r.matlab === true && /TensorLab 报错/.test(r.detail));
console.log('matlab:true 且 detail 含「TensorLab 报错」= ' + errTrue.length);
for (const r of errTrue) console.log('  ' + r.id + ' [' + r.verdict + '] ' + r.detail.slice(0, 90));

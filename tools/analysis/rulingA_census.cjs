// 只读：①把最近一轮 (B5) 结果归档 ②做 c.matlab 取值普查 ③打印 12fn 那轮 WARN 6 条的原文
const fs = require('fs');
const path = require('path');
const ROOT = 'F:/软件开发/TensorLab';
const D = path.join(ROOT, 'docs/review/2026-12-07-ruling-A-matlabfalse-skip');

// ① 归档 B5
const cur = path.join(ROOT, 'target/toolbox-tests/results.json');
const curReport = path.join(ROOT, 'docs/testing/toolbox-report.md');
const rowsNow = JSON.parse(fs.readFileSync(cur, 'utf8'));
if (rowsNow.some((r) => r.name === 'odextend')) {
  fs.copyFileSync(cur, path.join(D, 'results-groupB5-10fn.json'));
  fs.copyFileSync(curReport, path.join(D, 'report-groupB5-10fn.md'));
  console.log('已归档 B5：results-groupB5-10fn.json / report-groupB5-10fn.md');
} else {
  console.log('当前 results.json 不是 B5（' + rowsNow.length + ' 条，首个=' + (rowsNow[0] || {}).name + '），未归档');
}

// ② c.matlab 普查
const files = [
  ['12fn 子集 (d)', 'results-12fn-20261207-184642.json'],
  ['B1', 'results-groupB-5fn.json'],
  ['B2', 'results-groupB2-5fn.json'],
  ['B3', 'results-groupB3-tf2zp-ml.json'],
  ['B4', 'results-groupB4-5fn.json'],
  ['B5', 'results-groupB5-10fn.json'],
];
console.log('\n== c.matlab 取值普查 ==');
let totCovered = 0, totTrue = 0, totFalse = 0;
for (const [label, f] of files) {
  const p = path.join(D, f);
  if (!fs.existsSync(p)) { console.log('  ' + label + '  缺少 ' + f); continue; }
  const rows = JSON.parse(fs.readFileSync(p, 'utf8'));
  const t = rows.filter((r) => r.matlab === true).length;
  const fa = rows.filter((r) => r.matlab === false).length;
  const other = rows.length - t - fa;
  console.log('  ' + label.padEnd(14) + rows.length + ' 条：true=' + t + '  false=' + fa + (other ? '  其它=' + other : '') + '   ← ' + f);
  totCovered += rows.length; totTrue += t; totFalse += fa;
}
console.log('  合计 ' + totCovered + ' 条：true=' + totTrue + '，false=' + totFalse + '（B1–B5 不加 12fn 时为 ' + (totTrue + totFalse - 88 - 0) + '? 见上表）');

// ③ WARN 6 条原文
const main = JSON.parse(fs.readFileSync(path.join(D, 'results-12fn-20261207-184642.json'), 'utf8'));
console.log('\n== 12fn 那轮 WARN 逐条原文 ==');
for (const r of main.filter((x) => x.verdict === 'WARN')) {
  console.log('  id=' + r.id + '  kind=' + r.kind + '  name=' + r.name + '  matlab=' + r.matlab);
  console.log('    detail: ' + r.detail);
  console.log('    tl.ok=' + (r.tl ? r.tl.ok : 'n/a') + '  ml=' + (r.ml === undefined ? 'undefined' : (r.ml ? 'ok=' + r.ml.ok : 'null')));
}

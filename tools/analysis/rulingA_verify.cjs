// 用户裁决 A 验证：从 results.json 统计分桶，逐条核对 matlab:false 段的 normal/boundary
const fs = require('fs');
const path = require('path');
const ROOT = 'F:/软件开发/TensorLab';
const file = process.argv[2] || 'target/toolbox-tests/results.json';
const rows = JSON.parse(fs.readFileSync(path.join(ROOT, file), 'utf8'));

const BUCKETS = ['PASS', 'FAIL', 'WARN', 'KNOWN', 'KNOWN-CASE', 'SKIP', 'TIMEOUT', 'CRASH'];
const dist = {};
for (const r of rows) dist[r.verdict] = (dist[r.verdict] || 0) + 1;

console.log('== ' + file + '：' + rows.length + ' 条');
console.log('分桶：' + BUCKETS.map((b) => b + '=' + (dist[b] || 0)).join('  '));
const sum = BUCKETS.reduce((a, b) => a + (dist[b] || 0), 0);
console.log('八桶求和 = ' + sum + '  ' + (sum === rows.length ? '（= 分母，OK）' : '（≠ 分母，异常！）'));
const unknown = Object.keys(dist).filter((k) => !BUCKETS.includes(k));
if (unknown.length) console.log('⚠ 出现未登记桶：' + unknown.join(','));

const fnSet = new Set(rows.map((r) => r.name));
console.log('\n函数数 = ' + fnSet.size + '：' + [...fnSet].join(', '));
const falseRows = rows.filter((r) => r.matlab === false);
const trueRows = rows.filter((r) => r.matlab === true);
console.log('matlab:false 用例 = ' + falseRows.length + ' ; matlab:true 用例 = ' + trueRows.length);

function distOf(list) {
  const d = {};
  for (const r of list) d[r.verdict] = (d[r.verdict] || 0) + 1;
  return BUCKETS.filter((b) => d[b]).map((b) => b + '=' + d[b]).join('  ') || '(空)';
}
console.log('\n-- matlab:false 段（全部 kind）分桶：' + distOf(falseRows));
const nb = falseRows.filter((r) => r.kind === 'normal' || r.kind === 'boundary');
console.log('-- matlab:false 段 normal+boundary（' + nb.length + ' 条）分桶：' + distOf(nb));
const ab = falseRows.filter((r) => r.kind === 'abnormal');
console.log('-- matlab:false 段 abnormal（' + ab.length + ' 条）分桶：' + distOf(ab));

console.log('\n-- 逐条（matlab:false，normal/boundary）：');
for (const r of nb) {
  const tlErr = r.tl && !r.tl.ok ? (' | TL错误=' + String(r.tl.error).slice(0, 60)) : '';
  console.log('  ' + r.id.padEnd(32) + ' [' + r.verdict + ']' + tlErr);
}

const warnFalse = falseRows.filter((r) => r.verdict === 'WARN');
console.log('\n-- matlab:false 段出现 WARN 的条目：' + warnFalse.length);
for (const r of warnFalse) console.log('  ' + r.id + ' [' + r.verdict + '] ' + String(r.detail).slice(0, 100));

const failFalse = falseRows.filter((r) => r.verdict === 'FAIL');
console.log('\n-- matlab:false 段出现 FAIL 的条目：' + failFalse.length);
for (const r of failFalse) console.log('  ' + r.id + ' [' + r.verdict + '] ' + String(r.detail).slice(0, 120));

const knownFalse = falseRows.filter((r) => r.verdict === 'KNOWN');
console.log('\n-- matlab:false 段出现 KNOWN 的条目：' + knownFalse.length);
for (const r of knownFalse) console.log('  ' + r.id + ' [' + r.verdict + '] ' + String(r.detail).slice(0, 100));

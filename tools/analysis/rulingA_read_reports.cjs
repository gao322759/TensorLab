// 只读：解析已有的逐例报告，统计 verdict 分布（整体 + 12 个 matlab:false 函数的 normal/boundary 子集）
const fs = require('fs');
const path = require('path');
const ROOT = 'F:/软件开发/TensorLab';

const FALSE_FNS = new Set(['allmargin', 'kalman', 'maxNumCompThreads', 'imnoise', 'btri', 'ga',
  'particleswarm', 'patternsearch', 'simulannealbnd', 'istft', 'pspectrum', 'stft']);

function parse(file) {
  const lines = fs.readFileSync(file, 'utf8').split('\n');
  const out = new Map();
  for (const line of lines) {
    const m = line.match(/^\|\s*`([^`]+)`\s*\|/);
    if (!m) continue;
    const cells = line.split('|').map((s) => s.trim());
    const vIdx = cells.findIndex((s) => /^\**?(PASS|FAIL|WARN|KNOWN|KNOWN-CASE|SKIP|TIMEOUT|CRASH)\**?$/.test(s));
    if (vIdx < 0) continue;
    const verdict = cells[vIdx].replace(/\*/g, '');
    const detail = cells.slice(vIdx + 1).join(' | ').replace(/\s+/g, ' ').trim();
    if (!out.has(m[1])) out.set(m[1], { verdict, detail });
  }
  return out;
}

const files = process.argv.slice(2);
for (const rel of files) {
  const abs = path.join(ROOT, rel);
  if (!fs.existsSync(abs)) { console.log('MISSING ' + rel); continue; }
  const v = parse(abs);
  const dist = {};
  for (const [, x] of v) dist[x.verdict] = (dist[x.verdict] || 0) + 1;
  console.log('\n=== ' + rel);
  console.log('  逐例行数=' + v.size + '  分桶=' + JSON.stringify(dist));
  const sub = { dist: {}, rows: [] };
  for (const [id, x] of [...v.entries()].sort()) {
    const fn = id.replace(/-(normal|boundary|abnormal)-\d+$/, '');
    if (!FALSE_FNS.has(fn)) continue;
    if (!/-normal-|-boundary-/.test(id)) continue;
    sub.dist[x.verdict] = (sub.dist[x.verdict] || 0) + 1;
    sub.rows.push(id + ' [' + x.verdict + '] ' + x.detail.slice(0, 70));
  }
  console.log('  12 个 matlab:false 函数 normal+boundary 子集：' + sub.rows.length + ' 条  分桶=' + JSON.stringify(sub.dist));
  for (const r of sub.rows) console.log('    ' + r);
}

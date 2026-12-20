// 只读静态对比：定位所有 particleswarm/psw_* 的 .m 副本，并把真名文件与 target 下副本逐行对比
const fs = require('fs');
const path = require('path');
const ROOT = 'F:/软件开发/TensorLab';

const SCAN = ['toolbox', 'tests', '.tmp', 'docs', 'tools'];
const hits = [];
function walk(abs, rel, depth) {
  if (depth > 8) return;
  let ents;
  try { ents = fs.readdirSync(abs, { withFileTypes: true }); } catch (e) { return; }
  for (const e of ents) {
    if (e.isDirectory()) {
      if (e.name === 'node_modules' || e.name === '.git') continue;
      walk(path.join(abs, e.name), rel + '/' + e.name, depth + 1);
    } else if (/^particleswarm.*\.m$/i.test(e.name) || /^psw_.*\.m$/i.test(e.name)) {
      hits.push(rel + '/' + e.name + '  ' + fs.statSync(path.join(abs, e.name)).size + 'B');
    }
  }
}
for (const d of SCAN) walk(path.join(ROOT, d), d, 0);
console.log('== 扫描 ' + SCAN.join(', ') + ' 下的 particleswarm*.m / psw_*.m ==');
console.log(hits.length ? hits.join('\n') : '(none)');

const A = path.join(ROOT, 'toolbox/optim_batch/particleswarm.m');
const B = path.join(ROOT, 'target/k55/matrix/psw_copy.m');
const a = fs.readFileSync(A), b = fs.readFileSync(B);
const crlf = (buf) => (buf.toString('latin1').match(/\r\n/g) || []).length;
console.log('\n== 真名文件 vs target 副本 ==');
console.log('real  bytes=' + a.length + ' CRLF=' + (crlf(a) ? 'yes(' + crlf(a) + ')' : 'no'));
console.log('copy  bytes=' + b.length + ' CRLF=' + (crlf(b) ? 'yes(' + crlf(b) + ')' : 'no'));
const na = a.toString('utf8').replace(/\r\n/g, '\n');
const nb = b.toString('utf8').replace(/\r\n/g, '\n');
const renamed = na.replace(/particleswarm/gi, 'psw_copy');
console.log('LF 归一 + 名字全替换后逐字相等 : ' + (renamed === nb ? 'YES' : 'NO'));
const la = na.split('\n'), lb = nb.split('\n');
console.log('real lines(LF)=' + la.length + ' copy lines(LF)=' + lb.length);
for (let i = 0; i < Math.max(la.length, lb.length); i += 1) {
  if (la[i] !== lb[i]) {
    console.log('  DIFF@' + (i + 1) + '\n    real: ' + JSON.stringify(la[i]) + '\n    copy: ' + JSON.stringify(lb[i]));
  }
}
// rng/时序相关语句计数（用于判断两份代码的调用序列是否可能不同）
const count = (s, re) => (s.match(re) || []).length;
console.log('\nrand 调用数 real=' + count(na, /rand\b/g) + ' copy=' + count(nb, /rand\b/g));
console.log('randn 调用数 real=' + count(na, /randn\b/g) + ' copy=' + count(nb, /randn\b/g));
console.log('fun( 调用点 real=' + count(na, /fun\(/g) + ' copy=' + count(nb, /fun\(/g));

// scan_accepted_invalid.cjs — 静态扫描已归档段报告里「TensorLab 接受了越界输入（未报错）」的行
// 纯读 md，不跑任何东西。产出 TSV：file / case / kind / code / tl / ml_class / ml_error / verdict
const fs = require('fs');
const path = require('path');

const DIR = 'F:\\软件开发\\TensorLab\\docs\\review\\2026-12-09-final-regate\\raw';
const files = fs.readdirSync(DIR).filter((f) => f.endsWith('.md')).sort();
const out = [['file', 'case', 'kind', 'code', 'tl', 'ml_kind', 'ml_error', 'verdict'].join('\t')];
let nWarn = 0, nTlOk = 0, nMlOk = 0, nMlErr = 0, nMlNA = 0;
const mlErrIds = new Map();

for (const f of files) {
  const lines = fs.readFileSync(path.join(DIR, f), 'utf8').split(/\r?\n/);
  for (const line of lines) {
    if (!line.startsWith('| `')) continue;
    if (!line.includes('接受了越界输入')) continue;
    const cells = line.split('|').map((s) => s.trim());
    // cells[0]='' , [1]=case, [2]=kind, [3]=code, [4]=tl, [5]=ml, [6]=verdict, [7]=detail
    const [, caseCell, kind, code, tl, ml, verdict] = cells;
    const id = (caseCell || '').replace(/`/g, '');
    let mlKind = 'ok', mlErr = '';
    if (ml === 'N/A') { mlKind = 'N/A'; nMlNA++; }
    else if (ml.startsWith('error:')) {
      mlKind = 'error'; mlErr = ml.slice(6).trim(); nMlErr++;
      const m = mlErr.match(/^([A-Za-z][\w]*:[\w:]+)\s/);
      const key = m ? m[1] : '(no-id-prefix)';
      mlErrIds.set(key, (mlErrIds.get(key) || 0) + 1);
    } else { nMlOk++; }
    if (tl === 'ok') nTlOk++;
    nWarn++;
    out.push([f, id, kind, code, tl, mlKind, mlErr.replace(/\t/g, ' '), verdict].join('\t'));
  }
}
fs.writeFileSync('F:\\软件开发\\TensorLab\\.tmp\\charconv\\accepted_invalid_scan.tsv', out.join('\n') + '\n', 'utf8');
console.log(out.slice(0, 3).join('\n'));
console.log('---');
console.log(`files_scanned\t${files.length}`);
console.log(`warn_accepted_invalid_rows\t${nWarn}`);
console.log(`tl_ok\t${nTlOk}`);
console.log(`ml_ok\t${nMlOk}`);
console.log(`ml_error\t${nMlErr}`);
console.log(`ml_NA\t${nMlNA}`);
console.log('--- ml error identifiers seen ---');
for (const [k, v] of [...mlErrIds.entries()].sort((a, b) => b[1] - a[1])) console.log(`${k}\t${v}`);

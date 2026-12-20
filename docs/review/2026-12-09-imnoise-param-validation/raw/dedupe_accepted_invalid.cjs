// dedupe_accepted_invalid.cjs — 对 accepted_invalid_scan.tsv 按用例 id 去重并分类
const fs = require('fs');
const P = 'F:\\软件开发\\TensorLab\\.tmp\\charconv\\';
const lines = fs.readFileSync(P + 'accepted_invalid_scan.tsv', 'utf8').trim().split(/\r?\n/);
const head = lines[0].split('\t');
const rows = lines.slice(1).map((l) => {
  const c = l.split('\t');
  const o = {};
  head.forEach((h, i) => (o[h] = c[i]));
  return o;
});
const byId = new Map();
for (const r of rows) {
  if (!byId.has(r.case)) byId.set(r.case, []);
  byId.get(r.case).push(r);
}
const out = [['case', 'kind', 'code', 'tl', 'ml_kind', 'ml_error', 'files_seen'].join('\t')];
let mlOk = 0, mlErr = 0, mlNA = 0;
for (const [id, list] of [...byId.entries()].sort()) {
  const first = list[0];
  if (first.ml_kind === 'ok') mlOk++;
  else if (first.ml_kind === 'error') mlErr++;
  else mlNA++;
  out.push([id, first.kind, first.code, first.tl, first.ml_kind, first.ml_error || '', String(list.length)].join('\t'));
}
fs.writeFileSync(P + 'accepted_invalid_unique.tsv', out.join('\n') + '\n', 'utf8');
console.log(out.join('\n'));
console.log('---');
console.log(`raw_rows\t${rows.length}`);
console.log(`unique_cases\t${byId.size}`);
console.log(`unique_ml_ok\t${mlOk}`);
console.log(`unique_ml_error(有真值)\t${mlErr}`);
console.log(`unique_ml_NA\t${mlNA}`);

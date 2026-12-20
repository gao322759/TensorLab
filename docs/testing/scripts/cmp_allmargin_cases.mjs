import fs from 'fs';
const ml = fs.readFileSync('C:/Users/Public/k2ml/ml_all.m', 'utf8').split(/\r?\n/);
const blocks = [];
let cur = null;
for (let i = 0; i < ml.length; i++) {
  const m = ml[i].match(/^fprintf\('CASE (.+?)'/);
  if (m) { cur = { id: m[1], lines: [] }; blocks.push(cur); continue; }
  if (cur) cur.lines.push(ml[i]);
}
const am = blocks.filter((b) => b.id.startsWith('allmargin-'));
console.log(`ml_all.m 里 allmargin CASE = ${am.length}`);
for (const b of am) {
  const code = b.lines.map((l) => l.trim()).filter((l) => l && !/^(try|catch|clear;|end)$/.test(l) && !/^fprintf\(/.test(l));
  console.log(`  ${b.id} | ${code.join(' ')}`);
}
const j = JSON.parse(fs.readFileSync('tests/toolbox_cases/control.json', 'utf8'));
const fn = j.functions.find((f) => f.name === 'allmargin');
let seq = 0;
const jsonCases = [];
for (const kind of ['normal', 'boundary', 'abnormal']) {
  for (const code of fn[kind] || []) { seq += 1; jsonCases.push({ id: `allmargin-${kind}-${seq}`, code }); }
}
console.log(`\n当前 control.json allmargin = ${jsonCases.length}`);
for (const c of jsonCases) console.log(`  ${c.id} | ${c.code}`);
console.log('\nid 集合完全一致:', JSON.stringify(am.map((b) => b.id)) === JSON.stringify(jsonCases.map((c) => c.id)));

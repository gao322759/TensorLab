// static_abnormal_inventory.cjs — 纯静态清点：只读 tests/toolbox_cases/*.json，不跑 exe、不跑 runner、不写 target/
// 目的：为「abnormal 分支加 identifier 比对」估算受影响面
const fs = require('fs');
const path = require('path');

const DIR = 'F:\\软件开发\\TensorLab\\tests\\toolbox_cases';
// 与 tests/toolbox_compare.mjs:398-399 逐字一致（GRAPHICS_RE），若该正则变更需同步
const GRAPHICS_RE = /\b(plot|plot3|figure|bode|bodemag|nichols|nyquist|pzplot|pzmap|margin|allmargin|semilogx|semilogy|loglog|histogram|bar|barh|stairs|stem|area|errorbar|imshow|imagesc|surf|mesh|contour|contourf|spectrogram|pspectrum|subplot|anova1|anova2|kruskalwallis|boxplot|qqplot|cdfplot)\s*\(/i;

const files = fs.readdirSync(DIR).filter((f) => f.endsWith('.json')).sort();
let tot = { normal: 0, boundary: 0, abnormal: 0, funcs: 0 };
let abnGraphics = 0;
let abnMatlabFalse = 0;
const perFile = [];
const gfxCases = [];
const mlFalseCases = [];

for (const f of files) {
  const j = JSON.parse(fs.readFileSync(path.join(DIR, f), 'utf8'));
  const fns = j.functions || j;
  const arr = Array.isArray(fns) ? fns : Object.values(fns);
  let c = { normal: 0, boundary: 0, abnormal: 0 };
  for (const fn of arr) {
    tot.funcs++;
    const mlFalse = fn.matlab === false;
    for (const kind of ['normal', 'boundary', 'abnormal']) {
      const list = fn[kind] || [];
      c[kind] += list.length;
      if (kind === 'abnormal') {
        for (const code of list) {
          if (GRAPHICS_RE.test(code)) { abnGraphics++; gfxCases.push(`${fn.name}\t${code}`); }
          if (mlFalse) { abnMatlabFalse++; mlFalseCases.push(`${fn.name}\t${code}`); }
        }
      }
    }
  }
  tot.normal += c.normal; tot.boundary += c.boundary; tot.abnormal += c.abnormal;
  perFile.push([f, String(c.normal), String(c.boundary), String(c.abnormal), String(c.normal + c.boundary + c.abnormal)]);
}

console.log('== per file (normal/boundary/abnormal/total) ==');
for (const r of perFile) console.log(r.join('\t'));
console.log('== totals ==');
console.log(`files\t${files.length}`);
console.log(`functions\t${tot.funcs}`);
console.log(`normal\t${tot.normal}`);
console.log(`boundary\t${tot.boundary}`);
console.log(`abnormal\t${tot.abnormal}`);
console.log(`all_cases\t${tot.normal + tot.boundary + tot.abnormal}`);
console.log(`abnormal_matching_GRAPHICS_RE\t${abnGraphics}`);
console.log(`abnormal_on_matlab_false_function\t${abnMatlabFalse}`);
console.log('== abnormal cases matching GRAPHICS_RE ==');
for (const g of gfxCases) console.log(g);
console.log('== abnormal cases on matlab:false functions (first 40) ==');
for (const m of mlFalseCases.slice(0, 40)) console.log(m);

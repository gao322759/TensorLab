// K55 证据冻结：把 target\k55 下的实测产物按原字节复制到 docs\review\2026-12-07-k55-particleswarm-fval\，
// 并生成 TRIPLETS.md（bytes / LF / 行数口径B(ReadAllLines) / CRLF / sha256 全 64 位 / 源 mtime）。
// 只读 source、只写 dest；不执行被测二进制、不跑用例。
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');

const ROOT = 'F:/软件开发/TensorLab';
const DEST = path.join(ROOT, 'docs/review/2026-12-07-k55-particleswarm-fval');

// 源目录 -> 目标子目录
const DIRS = [
  ['target/k55/final', 'raw_final'],
  ['target/k55/matrix', 'raw_matrix'],
];
// 单文件
const FILES = [
  ['target/k55/final.cjs', 'raw_driver/final.cjs'],
  ['target/k55/static_cmp.cjs', 'raw_driver/static_cmp.cjs'],
];
// 一并登记的正文（不复制，原地登记）
const EXTERNAL = ['docs/review/2026-12-07-k55-particleswarm-fval.md'];

const sha256 = (buf) => crypto.createHash('sha256').update(buf).digest('hex').toUpperCase();
function fmtLocal(d) {
  const p = (n, w = 2) => String(n).padStart(w, '0');
  const off = -d.getTimezoneOffset();
  const sign = off >= 0 ? '+' : '-';
  const a = Math.abs(off);
  return d.getFullYear() + '-' + p(d.getMonth() + 1) + '-' + p(d.getDate()) + ' ' +
    p(d.getHours()) + ':' + p(d.getMinutes()) + ':' + p(d.getSeconds()) + ' ' +
    sign + p(Math.floor(a / 60)) + ':' + p(a % 60);
}
function stats(abs) {
  const b = fs.readFileSync(abs);
  let lf = 0, crlf = 0;
  for (let i = 0; i < b.length; i += 1) {
    if (b[i] === 10) { lf += 1; if (i > 0 && b[i - 1] === 13) crlf += 1; }
  }
  const endsLF = b.length > 0 && b[b.length - 1] === 10;
  return {
    bytes: b.length,
    lf,
    crlf,
    endsLF,
    linesB: b.length === 0 ? 0 : lf + (endsLF ? 0 : 1),
    sha: sha256(b),
    mtime: fs.statSync(abs).mtime,
  };
}

function ensureDir(p) { fs.mkdirSync(p, { recursive: true }); }
function copyVerify(srcRel, destRel) {
  const src = path.join(ROOT, srcRel);
  const dst = path.join(DEST, destRel);
  ensureDir(path.dirname(dst));
  const sb = fs.readFileSync(src);
  const st = fs.statSync(src);
  fs.writeFileSync(dst, sb);
  fs.utimesSync(dst, st.atime, st.mtime); // 保留源 mtime，便于溯源
  const db = fs.readFileSync(dst);
  if (sha256(sb) !== sha256(db)) throw new Error('COPY SHA MISMATCH: ' + srcRel);
  if (sb.length !== db.length) throw new Error('COPY SIZE MISMATCH: ' + srcRel);
  return destRel;
}

const CHECK = process.argv.includes('--check');
if (!CHECK) ensureDir(DEST);
const copied = [];
for (const [srcDir, destSub] of (CHECK ? [] : DIRS)) {
  const abs = path.join(ROOT, srcDir);
  for (const e of fs.readdirSync(abs).sort()) {
    const st = fs.statSync(path.join(abs, e));
    if (!st.isFile()) continue;
    copied.push(copyVerify(srcDir + '/' + e, destSub + '/' + e));
  }
}
for (const [srcRel, destRel] of (CHECK ? [] : FILES)) copied.push(copyVerify(srcRel, destRel));

// ---- --check：只比对，不复制 -------------------------------------------------
if (CHECK) {
  const man = path.join(DEST, 'TRIPLETS.md');
  if (!fs.existsSync(man)) { console.log('MISSING ' + man); process.exit(1); }
  let bad = 0, n = 0;
  for (const line of fs.readFileSync(man, 'utf8').split('\n')) {
    const m = line.match(/^\|\s*(evidence|doc)\s*\|\s*`([^`]+)`\s*\|\s*(\d+)\s*\|\s*(\d+)\s*\|\s*(yes|no)\s*\|\s*(\d+)\s*\|\s*(\d+)\s*\|\s*`([0-9A-F]{64})`\s*\|/);
    if (!m) continue;
    n += 1;
    const rel = m[2];
    const abs = path.resolve(DEST, rel);
    if (!fs.existsSync(abs)) { console.log('MISSING  ' + rel); bad += 1; continue; }
    const s = stats(abs);
    const ok = String(s.bytes) === m[3] && String(s.linesB) === m[6] && s.sha === m[8];
    if (!ok) {
      bad += 1;
      console.log('MISMATCH ' + rel + '  实测 bytes=' + s.bytes + ' linesB=' + s.linesB + ' sha=' + s.sha);
      console.log('         表内 bytes=' + m[3] + ' linesB=' + m[6] + ' sha=' + m[8]);
    } else {
      console.log('MATCH    ' + rel);
    }
  }
  console.log(bad === 0 ? ('全部 ' + n + ' 条 MATCH') : (bad + ' 条不符'));
  process.exit(bad === 0 ? 0 : 1);
}

const rows = [];
for (const rel of copied.sort()) rows.push(['evidence', rel, stats(path.join(DEST, rel))]);
for (const rel of EXTERNAL) rows.push(['doc', '../' + path.basename(rel), stats(path.join(ROOT, rel))]);

const L = [];
L.push('# K55 证据三元组（自动生成，勿手改）');
L.push('');
L.push('生成器：`freeze_evidence.cjs`（本目录）。生成时间 ' + fmtLocal(new Date()) + '。');
L.push('');
L.push('口径：`bytes`=文件字节数；`LF`=`0x0A` 个数；`endsLF`=末字节是否为 `0x0A`；**`lines(口径B)`=`LF` + (末字节不是 `0x0A` 时 +1)**，等价 .NET `ReadAllLines`；`CRLF`=`0D 0A` 对数；`sha256` 全 64 位大写；`mtime`=`+08:00` 本地时区，来源为源文件（复制时用 `utimes` 保留）。');
L.push('');
L.push('> 纠错备忘：旧口径写作「`ReadAllLines` 或 数 `0x0A` 再 +1」，两者**只在文件不以换行结尾时**相等；以换行结尾时后者多算 1（本目录 `final_evidence.txt` 即 474 vs 475 的例子）。本表一律用 `lines(口径B)`。');
L.push('');
L.push('| 类别 | 文件（相对本目录） | bytes | LF | endsLF | lines(口径B) | CRLF | sha256 | mtime |');
L.push('|---|---|---:|---:|---|---:|---:|---|---|');
for (const [kind, rel, s] of rows) {
  L.push('| ' + kind + ' | `' + rel + '` | ' + s.bytes + ' | ' + s.lf + ' | ' + (s.endsLF ? 'yes' : 'no') + ' | ' + s.linesB + ' | ' + s.crlf + ' | `' + s.sha + '` | ' + fmtLocal(s.mtime) + ' |');
}
L.push('');
L.push('## 复算方式');
L.push('');
L.push('```');
L.push('cd F:/软件开发/TensorLab');
L.push('node docs/review/2026-12-07-k55-particleswarm-fval/freeze_evidence.cjs --check');
L.push('```');
L.push('');
L.push('`--check` 只比对、不复制：逐行核对上表的 bytes / lines(口径B) / sha256，任何一项不符打印 `MISMATCH` 并以退出码 1 结束。');
fs.writeFileSync(path.join(DEST, 'TRIPLETS.md'), L.join('\n'), 'utf8');
console.log('TRIPLETS.md 已写；登记 ' + rows.length + ' 条');
for (const [kind, rel, s] of rows) console.log('  [' + kind + '] ' + rel + '  ' + s.bytes + 'B / linesB=' + s.linesB + ' / ' + s.sha);

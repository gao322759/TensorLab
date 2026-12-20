// verify_bgroup_delegation.cjs — 核 runtime/numeric 的判据：11 个「混用」文件的本地 def 是否 gather-then-delegate
// 纯静态读文件，不跑 exe / 不构建
const fs = require('fs');
const path = require('path');

const ROOT = 'F:\\软件开发\\TensorLab\\third_party\\runmat\\runmat-runtime\\src\\builtins';
const files = [
  'math/linalg/structure/bandwidth.rs',
  'math/linalg/structure/ishermitian.rs',
  'math/linalg/structure/issymmetric.rs',
  'math/linalg/structure/symrcm.rs',
  'stats/ml/linkage.rs',
  'stats/ml/ridge.rs',
  'stats/random/distribution_random.rs',
  'stats/random/mvnrnd.rs',
  'stats/summary/corr.rs',
  'stats/summary/cov.rs',
  'stats/summary/descriptive.rs',
  'stats/summary/distributions.rs',
  'stats/summary/fitdist.rs',
  'stats/summary/order_stats.rs',
  'stats/summary/outliers.rs',
  'stats/summary/qqplot.rs',
];

const DEF_RE = /^\s*(?:pub(?:\([^)]*\))?\s+)?(?:async\s+)?fn\s+(value_to_tensor\w*|value_into_tensor\w*)\s*(?:<[^>]*>)?\s*\(/;

console.log(['file', 'def_line', 'def_name', 'body_lines', 'has_shared_call', 'has_5branch', 'branch_chararray', 'verdict'].join('\t'));

for (const rel of files) {
  const p = path.join(ROOT, rel);
  const lines = fs.readFileSync(p, 'utf8').split('\n');
  for (let i = 0; i < lines.length; i++) {
    const m = DEF_RE.exec(lines[i]);
    if (!m) continue;
    // 取函数体：从 def 行起按花括号平衡截取
    let depth = 0, started = false, body = [];
    for (let j = i; j < lines.length; j++) {
      body.push(lines[j]);
      for (const ch of lines[j]) {
        if (ch === '{') { depth++; started = true; }
        else if (ch === '}') depth--;
      }
      if (started && depth === 0) break;
      if (body.length > 120) break;
    }
    const text = body.join('\n');
    const shared = /tensor(?:_utils)?::value_(?:into_)?tensor(?:_for|_gather)?\s*\(|tensor::value_into_tensor_for\s*\(/.test(text);
    const branchCount = (text.match(/Value::\w+/g) || []).length;
    const hasChar = /Value::CharArray/.test(text);
    let verdict;
    if (shared && branchCount <= 3) verdict = 'DELEGATE(thin)';
    else if (shared && branchCount > 3) verdict = 'DELEGATE+OWN_BRANCHES';
    else if (!shared) verdict = 'LOCAL_COPY(旁路)';
    else verdict = 'UNKNOWN';
    console.log([rel, String(i + 1), m[1], String(body.length), String(shared), String(branchCount), String(hasChar), verdict].join('\t'));
  }
}

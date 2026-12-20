// TL-FULL-FROZEN-RERUN 复跑口径「shared 16 函数 / 112 条」清单生成器（可一键复现；只读统计，不跑任何用例）
//
// 用法（在项目根 F:/软件开发/TensorLab 下执行）：
//   node tools/analysis/shared16_repro.cjs --print   仅打印统计与断言，不写盘
//   node tools/analysis/shared16_repro.cjs           同上，并重写 docs/testing/shared16-rerun-scope.md
//
// 放置理由（为何是 tools/analysis/ 而非 tools/ 根）：tools/ 根目录是**门禁脚本区**
// （gates.ps1 / run-gates.ps1 / check_facade_bypass.py / xtask/），约定「tools/*.ps1|py 即门禁」；
// 本脚本是只读分析/口径生成器，不参与门禁判定，混入根目录会破坏该约定，故单列 analysis/ 子目录。
const fs = require("fs");
const path = require("path");
const crypto = require("crypto");

const SELF_REL = "tools/analysis/shared16_repro.cjs";
const DEST_REL = "docs/testing/shared16-rerun-scope.md";
const ROOT = "F:/软件开发/TensorLab";
const TSV = path.join(ROOT, ".tmp/k2probe/refetch/which_all.tsv");
const CASEDIR = path.join(ROOT, "tests/toolbox_cases");
const DEST = path.join(ROOT, DEST_REL);
const ONLY_PRINT = process.argv.includes("--print");

const sha256 = (buf) => crypto.createHash("sha256").update(buf).digest("hex").toUpperCase();
const sha256Str = (s) => sha256(Buffer.from(s, "utf8"));
const readAllLines = (s) => s.split(/\r?\n/).filter((l, i, a) => !(i === a.length - 1 && l === "")).length;
const fmtLocal = (d) => {
  const p = (n) => String(n).padStart(2, "0");
  return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())} ${p(d.getHours())}:${p(d.getMinutes())}:${p(d.getSeconds())} +08:00`;
};

// ---- 1) 归属判定（与 458 报告同一规则）------------------------------------
// which(name,'-all') 输出按 " ;; " 分段 → 跳过 `built-in (...)` 行 → 取第一条命中
// → 含 "\shared\" 且不含 "\private\" ⇒ 计入 shared。
// 注：**不跳过** 类方法（\@Class\）命中——458 报告的 controllib 14 含 evalfr/isct/isdt/ssdata/tfdata
//     这 5 个 @DynamicSystem 类方法；跳过类方法会得到 12（口径②），把分母从 16 换成 12。
const tsvText = fs.readFileSync(TSV, "utf8");
const tsvLines = tsvText.split(/\r?\n/).filter((l) => l.length);
const rowsTsv = tsvLines.slice(1)
  .map((l) => l.split("\t"))
  .filter((p) => p.length >= 3)
  .map((p) => ({ name: p[0], which: p[2] }));

function firstHit(which) {
  for (const s of which.split(" ;; ").map((x) => x.trim()).filter(Boolean)) {
    if (/^built-in\s*\(/i.test(s)) continue;
    return s;
  }
  return "(none)";
}
const shared = [];
for (const r of rowsTsv) {
  const hit = firstHit(r.which);
  if (/\\shared\\/i.test(hit) && !/\\private\\/i.test(hit)) shared.push({ name: r.name, hit });
}
shared.sort((a, b) => a.name.localeCompare(b.name));

// ---- 2) 用例条数 ----------------------------------------------------------
const fnIndex = new Map();
let allFn = 0, allCases = 0, matlabTrueFns = 0, matlabTrueCases = 0;
const jsonFiles = fs.readdirSync(CASEDIR).filter((f) => f.endsWith(".json")).sort();
const jsonSha = {};
for (const f of jsonFiles) {
  const buf = fs.readFileSync(path.join(CASEDIR, f));
  jsonSha[f] = sha256(buf);
  const obj = JSON.parse(buf.toString("utf8"));
  for (const fn of obj.functions || []) {
    const n = (fn.normal || []).length, b = (fn.boundary || []).length, a = (fn.abnormal || []).length;
    allFn += 1;
    allCases += n + b + a;
    if (fn.matlab === true) { matlabTrueFns += 1; matlabTrueCases += n + b + a; }
    const cur = fnIndex.get(fn.name) || { files: [], n: 0, b: 0, a: 0, matlab: true };
    if (!cur.files.includes(f)) cur.files.push(f);
    cur.n += n; cur.b += b; cur.a += a;
    cur.matlab = cur.matlab && fn.matlab === true;
    fnIndex.set(fn.name, cur);
  }
}

const rowsOut = shared.map((s) => {
  const rec = fnIndex.get(s.name);
  return {
    name: s.name,
    hit: s.hit,
    files: rec ? rec.files : [],
    n: rec ? rec.n : 0, b: rec ? rec.b : 0, a: rec ? rec.a : 0,
    total: rec ? rec.n + rec.b + rec.a : 0,
    matlab: rec ? rec.matlab : null,
    classMethod: /\\@/.test(s.hit),
  };
});
const sharedTotal = rowsOut.reduce((s, r) => s + r.total, 0);
const sumN = rowsOut.reduce((s, r) => s + r.n, 0);
const sumB = rowsOut.reduce((s, r) => s + r.b, 0);
const sumA = rowsOut.reduce((s, r) => s + r.a, 0);

// ---- 3) 断言（可一键复核）------------------------------------------------
const asserts = [
  ["shared 函数数 == 16", rowsOut.length === 16],
  ["shared 用例合计 == 112", sharedTotal === 112],
  ["controllib 命中 == 14", rowsOut.filter((r) => /\\shared\\controllib\\/i.test(r.hit)).length === 14],
  ["optimlib 命中 == 2", rowsOut.filter((r) => /\\shared\\optimlib\\/i.test(r.hit)).length === 2],
  ["16 个全部能在现役用例集找到", rowsOut.every((r) => r.files.length > 0)],
  ["16 个全部 matlab:true", rowsOut.every((r) => r.matlab === true)],
  ["112 是 matlab:true 用例的子集(<=3051)", sharedTotal <= matlabTrueCases],
  ["表内 normal+boundary+abnormal 三列各自求和 == 48/32/32", sumN === 48 && sumB === 32 && sumA === 32],
];

// ---- 4) 正文（不含「固化三元组」头行）------------------------------------
const L = [];
const P = (s) => L.push(s);
P("# `TL-FULL-FROZEN-RERUN` 复跑范围：shared 16 函数 / 112 条用例（权威清单 + 复现路径）");
P("");
P("> **本名单为按 `458 报告` 统计规则重建所得，不是既有书面名单**。");
P("> `docs/` 里关于「shared 16」只有**计数**的三处书面出处，没有任何一处枚举出函数名：");
P("> `docs/review/2026-12-07-458fn-which-all.md:9-13`（controllib 14 + optimlib 2 + 其他 1）、同文 `:94`/`:97`（「其他」经 which -all 复核后为 0 ⇒ shared 合计 16）、");
P("> `docs/review/2026-12-07-final-regate-prep.md:218`（「458 用例函数里只有 controllib 14 + optimlib 2 落在 `toolbox\\shared`，已在分母内」）。");
P("> 本文件按该报告**自己写下的规则**重建：**重建结果 14+2=16、用例 112 条，与报告计数逐项吻合**（见 §4 断言，全部 PASS）。");
P("> 若后续有人拿到真正的书面名单且与本表不符，**以书面名单为准并在本文件追加勘误，不要静默改表**。");
P("");
P("**位置说明**：本文件是复跑口径的 canonical 定义，故落在 `docs/testing/` 而不是 `target/`（`target/` 会被 `cargo clean` 清空）。生成器落在 `tools/analysis/`——`tools/` 根目录是门禁脚本区（`gates.ps1`/`run-gates.ps1`/`check_facade_bypass.py`/`xtask/`），约定「`tools/*.ps1|py` 即门禁」，本脚本是只读分析器、不参与门禁判定，混入根目录会破坏该约定。");
P("");
P("## 1. 口径裁定（team-leader 2026-12-07 18:06，三条理由）");
P("");
P("**采用口径①：16 函数 / 112 条**。");
P("");
P("1. **分母必须等于既有冻结分母**：458 报告的 `16` 与 `final-regate-prep.md:218` 的复述是既有分母；复跑目的是**在不动分母的前提下重测**。口径②（去掉 5 个 @类方法命中、加回 `resize`）虽然更像「严格规则」，但它把 112 变成 84 = **换分母**，新旧数字不可比，故否。");
P("2. **`resize` 不能加**：它的 shared 命中是 `toolbox\\shared\\sigbldr\\private\\resize.p`——private、加密 `.p`，且不是我们实现的那一层，加进来等于塞一个永远无法对拍的函数。");
P("3. **口径③（宽松「任一命中含 `\\shared\\`」= 28 个）直接否**：含无关产品的同名方法，会把分母掺水。");
P("");
P("## 2. shared 16 函数 → 用例条数对照表（合计必须能自己加一遍 = 112）");
P("");
P("| # | 函数 | 用例 json | normal | boundary | abnormal | 合计 | matlab:true |");
P("|---:|---|---|---:|---:|---:|---:|---|");
rowsOut.forEach((r, i) => {
  P(`| ${i + 1} | \`${r.name}\`${r.classMethod ? " †" : ""} | ${r.files.map((f) => "`" + f + "`").join(" + ") || "**不在用例集**"} | ${r.n} | ${r.b} | ${r.a} | ${r.total} | ${r.matlab ? "是" : "否"} |`);
});
P(`| — | **合计（16 个函数）** | — | **${sumN}** | **${sumB}** | **${sumA}** | **${sharedTotal}** | 16/16 是 |`);
P("");
P("分布：`control.json` 14 个函数（98 条）+ `optimization.json` 2 个函数（14 条）= 112 条；每个函数都是 3 normal + 2 boundary + 2 abnormal = 7 条。");
P("");
P("### 2.1 脚注：哪 5 个是「@类方法命中」（不影响范围，只影响解读）");
P("");
P("† 标记的 5 个函数，其 `which -all` 首条真实命中落在 **`toolbox\\shared\\controllib\\engine\\@DynamicSystem\\`**——即 MATLAB 侧是 **tf/ss 对象的方法**，不是自由函数：");
P("");
P("`evalfr`、`isct`、`isdt`、`ssdata`、`tfdata`（各 7 条，共 35 条）");
P("");
P("⇒ **复跑报告必须对这 5 个单独点一句**：若用例实际走的是 TF/SS 类方法，其 PASS 只能读作「类方法路径通过」，**不得读成「同名自由函数实现通过」**。本注只为解读留痕，**不是改范围**（范围仍是 16 / 112）。");
P("");
P("## 3. 两条铁律（复跑报告写作约束，正文级）");
P("");
P("1. **112 是 3051 的严格子集，禁止在报告里把两者相加**。`112 ⊂ 3051`（16 个函数全部 `matlab:true`）。桶相加必须等于分母：报告里 112 只能作为 3051 的**子段**出现，八桶（PASS/FAIL/WARN/KNOWN/KNOWN-CASE/SKIP/TIMEOUT/CRASH）对 112 求和必须 = 112，对 3051 求和必须 = 3051，**任何 3051+112 的写法都是错的**。");
P("2. **非 matlab 的 172 条在复跑里是 `SKIP`，不是「通过」**。`SKIP ＝ 未校验`。`0 FAIL` 不构成通过结论：任一段的通过条件仍是 **`PASS ≥ 1 且 SKIP = 0 且 INC = 0`**；若 shared 段（或任何段）实际全是 SKIP，该段**等于没测**，报告必须原话写明「该段未测」，不得以「无 FAIL」代替。");
P("");
P("## 4. 复现路径（一键复算 16 与 112）");
P("");
P(`生成器脚本：\`${SELF_REL}\`（**只读**：读 1 个 tsv + 32 个用例 json，不执行二进制、不跑用例）`);
P("");
P("```");
P("cd F:/软件开发/TensorLab");
P(`node ${SELF_REL} --print   # 打印统计与断言，不写文件`);
P(`node ${SELF_REL}           # 同上，并重写本文件（docs/testing/shared16-rerun-scope.md）`);
P("```");
P("");
P("输入与校验值（复算时先核下面三个 sha，对不上就不要相信本表）：");
P("");
P("| 输入 | 大小 | sha256 |");
P("|---|---:|---|");
P(`| \`.tmp/k2probe/refetch/which_all.tsv\` | ${Buffer.byteLength(tsvText, "utf8")} B | \`${sha256Str(tsvText)}\` |`);
P(`| \`tests/toolbox_cases/control.json\` | ${fs.statSync(path.join(CASEDIR, "control.json")).size} B | \`${jsonSha["control.json"]}\` |`);
P(`| \`tests/toolbox_cases/optimization.json\` | ${fs.statSync(path.join(CASEDIR, "optimization.json")).size} B | \`${jsonSha["optimization.json"]}\` |`);
P("");
P("判定规则（脚本 §1 注释同步）：`which -all` 按 ` ;; ` 分段 → **跳过 `built-in (...)` 行** → 取第一条 → 含 `\\shared\\` 且不含 `\\private\\` ⇒ 计入。**不跳过** `\\@Class\\` 类方法命中。");
P("");
P("断言（脚本内硬断言，任一失败打印 FAIL；生成时全部 PASS）：");
P("");
P("| 断言 | 结果（生成时） |");
P("|---|---|");
asserts.forEach(([name, ok]) => P(`| ${name} | ${ok ? "PASS" : "**FAIL**"} |`));
P("");
P("**本文件的校验口径**：用文件头第 3 行的**字节级定义**——第 4 个 `0x0A` 之后至文件末字节即 `body_sha256` 的范围（本机实测偏移与 body 字节数已登记在头块里）；复核脚本 `tools/analysis/bytecheck_scope_doc.cjs` 直接按字节切片求 sha，不重建字符串、不依赖生成器内部状态。**整文件 sha256 仅供参考、不作为校验口径**。");
P("");
P("## 5. 附：被否掉的两个口径（仅供解读，**不入复跑范围**）");
P("");
P("| 口径 | 判定规则 | 函数数 | 用例数 | 与口径①的差异 | 裁定 |");
P("|---|---|---:|---:|---|---|");
P("| ① 采用 | 首条真实命中含 `\\shared\\`（允许 @类方法、排除 private） | 16 | 112 | — | **采用** |");
P("| ② 严格 | 同上但**跳过** `\\@Class\\` 命中，且把 private 命中（`resize`）算回 shared | 12 | 84 | 少 evalfr/isct/isdt/ssdata/tfdata 5 个、多 `resize` 1 个 | 否（换分母） |");
P("| ③ 宽松 | 任一命中含 `\\shared\\`（含无关产品同名方法） | 28 | — | 掺入 12 个无关命中（`margin`/`fscanf`/`range`/`extract` 等） | 否（掺水） |");
P("");
P("## 6. 本次统计的环境事实（只统计，未跑用例）");
P("");
P(`- 现役用例集：\`tests/toolbox_cases/\` ${jsonFiles.length} 个 json / **${allFn} 条函数** / **${allCases} 条用例**`);
P(`- \`matlab:true\`：**${matlabTrueFns} 个函数 / ${matlabTrueCases} 条用例**；\`matlab\` 非 true：**${allCases - matlabTrueCases} 条**（复跑中为 SKIP）`);
P(`- 本表 shared 段：**16 个函数 / ${sharedTotal} 条**，全部落在上面 ${matlabTrueCases} 条之内`);
P("- 统计口径：TL 侧只读统计，未启动 `tensorlab` 二进制、未启动 MATLAB。");
P("");
P("## 7. 沿革");
P("");
P(`- 2026-12-07 18:07 首版落在 \`target/k55/shared16_rerun_scope.md\`（7,257 B / 100 行 / sha256 \`E6E9853FA9F4794274366D0565FA0058EBD8CADDD640190D0CE88ABE279E0318\`），Leader 复核通过但指出「\`target/\` 会被 \`cargo clean\` 清掉，尺子不能放那里」。`);
P(`- 2026-12-07 18:1x 搬迁至本路径，生成器从 \`target/k55/shared16_repro.cjs\` 移到 \`${SELF_REL}\`；文内所有指针已由生成器按新路径重排（非手工替换）。`);
P("- 2026-12-07 18:17 按 Leader 裁定第 2 次修订：把校验范围从「去掉开头 4 行」改成**字节级定义**（第 4 个 `0x0A` 之后至文件末字节，头块内实测登记偏移与 body 字节数），使不读脚本也能独立复现；并标注整文件 sha256 **仅供参考、不作为校验口径**。上一版为 9,345 B / 113 行 / body sha256 `EEF8C15B7CCA146280215DC17D837E36210027BCF4A88EFB35EB8906BD4294BE`，本版数值见文件头（不在此硬编码，避免自引用）。");
P(`- \`target/k55/shared16_rerun_scope.md\` **保留作为当时产物**，已在其首行标注 \`superseded by ${DEST_REL}\`，后人勿引用。`);
const body = L.join("\n") + "\n";

// ---- 5) 写盘 + 固化三元组头块（校验范围用**字节级定义**，别人不必读脚本也能复现）----
function headerLine(bytes, lines, bodySha, mtime, lfOffset, bodyBytes) {
  return [
    `> **固化三元组（2026-12-07 18:1x 落盘，本文件即复跑口径的 canonical 定义）**：`,
    `> 路径 \`${DEST_REL}\` ／ 字节 \`${bytes}\` ／ 行数 \`${lines}\`（\`ReadAllLines\` 口径，含本块 4 行） ／ sha256 \`${bodySha}\` ／ mtime \`${mtime}\` ／ 行尾 LF、无 BOM。`,
    `> **sha256 校验范围（字节级，不依赖任何脚本）**：**第 4 个 \`0x0A\` 之后至文件末字节**（本机实测：该 \`0x0A\` 的 0-based 偏移 \`${lfOffset}\`，body 起始偏移 \`${lfOffset + 1}\`，body 字节数 \`${bodyBytes}\`）——即 \`body_sha256\`。自引用不可能收敛，故把唯一含 sha 的本块（前 4 行）排除在校验范围外；复核可用 \`Get-FileHash\`/\`certutil\` 对切出的这段字节求值，或跑 \`tools/analysis/bytecheck_scope_doc.cjs\`（按字节切片，不重建字符串）。`,
    `> 整文件 sha256（含本块）**仅供参考、不作为校验口径**（任何编辑都会改变它，且本块内含 body sha 时它不收敛）；mtime 只记录、不用来推断内容。`,
  ].join("\n");
}

const findNthLf = (buf, n) => {
  let c = 0;
  for (let i = 0; i < buf.length; i += 1) if (buf[i] === 0x0a) { c += 1; if (c === n) return i; }
  return -1;
};

let bytes = 0, lines = 0, mtime = fmtLocal(new Date()), lfOffset = 0, bodyBytes = 0;
let content = "";
let bodySha = sha256Str(body);
const HEAD_LINES = 4;
if (!ONLY_PRINT) {
  for (let iter = 0; iter < 8; iter += 1) {
    const head = headerLine(bytes, lines, bodySha, mtime, lfOffset, bodyBytes) + "\n";
    const next = head + body;
    fs.writeFileSync(DEST, next, "utf8");
    const buf = fs.readFileSync(DEST);
    const st = fs.statSync(DEST);
    const off = findNthLf(buf, HEAD_LINES);
    const rawBody = buf.subarray(off + 1);
    const nb = buf.length, nl = readAllLines(buf.toString("utf8")), nm = fmtLocal(st.mtime);
    const nSha = sha256(rawBody), nOff = off, nBodyBytes = rawBody.length;
    const stable = nb === bytes && nl === lines && nm === mtime && nSha === bodySha && nOff === lfOffset && nBodyBytes === bodyBytes;
    bytes = nb; lines = nl; mtime = nm; bodySha = nSha; lfOffset = nOff; bodyBytes = nBodyBytes; content = next;
    if (stable) break;
  }
} else {
  content = headerLine(0, 0, bodySha, mtime, 0, 0) + "\n" + body;
}

// ---- 6) 输出 --------------------------------------------------------------
console.log("shared 函数数 = " + rowsOut.length);
console.log("shared 用例合计 = " + sharedTotal + "  (normal " + sumN + " + boundary " + sumB + " + abnormal " + sumA + ")");
console.log("controllib = " + rowsOut.filter((r) => /\\shared\\controllib\\/i.test(r.hit)).length + " ; optimlib = " + rowsOut.filter((r) => /\\shared\\optimlib\\/i.test(r.hit)).length);
console.log("函数清单: " + rowsOut.map((r) => r.name + "(" + r.total + ")").join(", "));
console.log("断言:");
for (const [n, ok] of asserts) console.log("  [" + (ok ? "PASS" : "FAIL") + "] " + n);
console.log("body_sha256(第4个0x0A之后至末字节) = " + bodySha);
console.log("  4th 0x0A offset(0-based) = " + lfOffset + " ; body start = " + (lfOffset + 1) + " ; body bytes = " + bodyBytes);
if (!ONLY_PRINT) {
  const buf = fs.readFileSync(DEST);
  console.log("written " + DEST_REL);
  console.log("  bytes=" + buf.length + " lines(ReadAllLines)=" + readAllLines(buf.toString("utf8")) + " mtime=" + fmtLocal(fs.statSync(DEST).mtime));
  console.log("  full_file_sha256(仅参考，不用于登记) = " + sha256(buf));
} else {
  console.log("(仅打印模式：未写盘)");
}

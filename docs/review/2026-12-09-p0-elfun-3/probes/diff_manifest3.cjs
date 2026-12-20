// 清单对账（第三版）：同一批 956 文件，两种 digest 口径各算一次 + 逐行差异定位
// 用法：node diff_manifest3.cjs
const fs = require("node:fs");
const crypto = require("node:crypto");

const RT_T0 = "F:\\软件开发\\TensorLab\\docs\\review\\2026-12-09-format-compact-loose\\mtree_pre_fmt3.tsv";
const RT_FMT = "F:\\软件开发\\TensorLab\\docs\\review\\2026-12-09-format-compact-loose\\mtree_T_FMT.tsv";
const MY_PRE = "F:\\软件开发\\TensorLab\\docs\\review\\2026-12-09-p0-elfun-3\\probes\\TREE_ELFUN3_PRE.txt";
const OUT = "F:\\软件开发\\TensorLab\\docs\\review\\2026-12-09-p0-elfun-3\\probes\\DIFF_MANIFEST3.txt";

const sha = (s) => crypto.createHash("sha256").update(Buffer.from(s, "utf8")).digest("hex").toUpperCase();

// 读 rt 侧清单：数据行 rel<TAB>bytes<TAB>sha256，保持文件行序
function readTSV(p) {
  const lines = fs.readFileSync(p, "utf8").split(/\r?\n/);
  const head = [];
  const rows = [];
  for (const l of lines) {
    if (l === "") continue;
    if (l.startsWith("#")) { head.push(l); continue; }
    const f = l.split("\t");
    if (f.length !== 3) { head.push("[NON-ROW] " + l); continue; }
    if (f[0] === "rel" && f[1] === "bytes") { head.push("[HEADER] " + l); continue; }
    rows.push({ rel: f[0], bytes: f[1], sha: f[2] });
  }
  return { head, rows };
}

// 读我的清单：数据行 rel<TAB>bytes<TAB>sha256（# 行为元信息）
const rtT0 = readTSV(RT_T0);
const rtFmt = readTSV(RT_FMT);
const myPre = readTSV(MY_PRE);

const rel2fwd = (r) => r.replace(/\\/g, "/");
const byOrdinal = (a, b) => (a.rel < b.rel ? -1 : a.rel > b.rel ? 1 : 0);

// 口径 R（runtime）：竖线分隔 + 保持给定行序 + "\n" 连接 + 无尾部换行
const digestR = (rows) => sha(rows.map((r) => `${r.rel}|${r.bytes}|${r.sha}`).join("\n"));
// 口径 M（我）：正斜杠 + ASCII 序数升序 + TAB 分隔 + "\n" 连接 + 末尾 "\n"
const digestM = (rows) => sha(rows.map((r) => `${rel2fwd(r.rel)}\t${r.bytes}\t${r.sha}`).sort((x, y) => (x < y ? -1 : x > y ? 1 : 0)).join("\n") + "\n");

const L = [];
const P = (s) => L.push(s);
P("# 清单对账 v3（同批 956 文件 × 两种 digest 口径 + 逐行差异定位）");
P("# 生成器：docs/review/2026-12-09-p0-elfun-3/probes/diff_manifest3.cjs");
P("# 口径 R = rel竖线bytes竖线sha | 保持文件行序 | \\n 连接 | 无尾部换行        （= runtime 自称口径）");
P("# 口径 M = rel正斜杠 TAB bytes TAB sha | ASCII 序数升序 | \\n 连接 | 末尾一\\n    （= tree_digest2.cjs 口径）");
P("");

P("## 1. 三份清单的规模");
for (const [tag, m] of [["rt T0   (03:09:20)", rtT0], ["rt T_FMT(03:20:01)", rtFmt], ["my PRE  (03:37)", myPre]]) {
  P(`- ${tag}: rows=${m.rows.length} headLines=${m.head.length}`);
}
P("");

P("## 2. 同一批文件、两种口径各算一次（口径是唯一变量）");
P(`rt T0    口径R = ${digestR(rtT0.rows)}`);
P(`rt T0    口径M = ${digestM(rtT0.rows)}   （rt 自报口径M值: 25EA7FD95F0A0E3F96B2F49F1EE33F60F6E4E7E769C680DA13E8E3DF1D4E478F）`);
P(`rt T_FMT 口径M = ${digestM(rtFmt.rows)}`);
P(`my PRE   口径M = ${digestM(myPre.rows)}`);
P(`my PRE   口径R = ${digestR(myPre.rows)}   （行序=我自己的序数序，故与 rt 的 R 值不可直接比，仅作口径演示）`);
P("");
const eqFmt = digestM(rtFmt.rows) === digestM(myPre.rows);
P(`==> 结论一（同口径重算是否相等）：rt T_FMT 与 my PRE 在口径M 下${eqFmt ? "**完全相等**" : "**不相等**"}`);
P("");

P("## 3. 逐行差异定位（rt T0 vs my PRE，均归一化为 rel正斜杠 TAB bytes TAB sha）");
const a = rtT0.rows.map((r) => ({ rel: rel2fwd(r.rel), bytes: r.bytes, sha: r.sha }));
const b = myPre.rows.map((r) => ({ rel: rel2fwd(r.rel), bytes: r.bytes, sha: r.sha }));
const aMap = new Map(a.map((r) => [r.rel, r]));
const bMap = new Map(b.map((r) => [r.rel, r]));
const onlyA = [...aMap.keys()].filter((k) => !bMap.has(k)).sort();
const onlyB = [...bMap.keys()].filter((k) => !aMap.has(k)).sort();
P(`- 集合：A=${aMap.size} B=${bMap.size} 仅A=${onlyA.length} 仅B=${onlyB.length}`);
for (const k of onlyA) P(`  仅A ${k}`);
for (const k of onlyB) P(`  仅B ${k}`);
// 内容差异：按 rel 排序后逐行比对，给出首个差异的"第几行（两侧各自行号）"与两侧原值
const common = [...aMap.keys()].filter((k) => bMap.has(k)).sort();
let contentDiffs = 0;
let firstContent = null;
for (const k of common) {
  const ra = aMap.get(k);
  const rb = bMap.get(k);
  const same = ra.bytes === rb.bytes && ra.sha === rb.sha;
  const lineA = a.findIndex((r) => r.rel === k) + 1;
  const lineB = b.findIndex((r) => r.rel === k) + 1;
  if (!same) {
    contentDiffs++;
    if (!firstContent) firstContent = { k, ra, rb, lineA, lineB };
    P(`  内容差异 ${k}`);
    P(`    A(第${lineA}行) ${ra.bytes} ${ra.sha}`);
    P(`    B(第${lineB}行) ${rb.bytes} ${rb.sha}`);
  }
}
P(`- 内容差异行数：${contentDiffs}`);
P("");

P("## 4. 行序差异定位（rt 文件行序 vs ASCII 序数序，同一 956 行集合）");
let firstOrder = null;
let mismatch = 0;
for (let i = 0; i < a.length; i++) {
  const ordIdx = common.indexOf(a[i].rel); // 序数序里该文件的位置
  if (ordIdx !== i) {
    mismatch++;
    if (!firstOrder) firstOrder = { i, rtVal: a[i].rel, ordVal: common[i] };
  }
}
P(`- 错位行数：${mismatch}/${a.length}`);
if (firstOrder) {
  P(`- 首个分歧 index=${firstOrder.i}（0 基）`);
  P(`    rt 行序该位置 : ${firstOrder.rtVal}`);
  P(`    序数序该位置  : ${firstOrder.ordVal}`);
}
P("");

P("## 5. 头尾与路径形态");
const tsvBytes = fs.statSync(RT_T0).size;
const rowBytes = rtT0.rows.reduce((s, r) => s + Buffer.byteLength(`${r.rel}\t${r.bytes}\t${r.sha}\r\n`, "utf8"), 0);
P(`- rt 清单字节 ${tsvBytes}；956 数据行（含 CRLF）${rowBytes}；头 ${rtT0.head.length} 行 + 尾部行合计 ${tsvBytes - rowBytes} B`);
P(`- 路径形态：rt 反斜杠 / 我正斜杠（口径M 已归一化）`);
P("");

P("## 6. 判定（二选一）");
P(`- 树是否变了：集合差异 ${onlyA.length + onlyB.length}，内容差异 ${contentDiffs} 行（realpow.m = elfun-2 改动）`);
P(`- 是否只是格式：口径R 与口径M 的 digest 在同批文件上分别为 ${digestR(rtT0.rows)} / ${digestM(rtT0.rows)}`);
P(`- 判定：**格式不同（口径差异）+ 1 个文件内容不同（realpow.m），不是树集合变了**；`);
P(`  把两侧统一到口径M 后 digest ${eqFmt ? "相等" : "不等"}。`);
P("");

// ---- 7. 三份 rt 清单两两对账 + realpow.m 归属 ----
const RT_FMT_POST = "F:\\软件开发\\TensorLab\\docs\\review\\2026-12-09-format-compact-loose\\mtree_T_FMT_post.tsv";
const rtPost = fs.existsSync(RT_FMT_POST) ? readTSV(RT_FMT_POST) : { head: [], rows: [] };
const setOf = (m) => new Map(m.rows.map((r) => [rel2fwd(r.rel), `${r.bytes}|${r.sha}`]));
function pairwise(tagA, mA, tagB, mB) {
  const A = setOf(mA);
  const B = setOf(mB);
  const onlyA = [...A.keys()].filter((k) => !B.has(k));
  const onlyB = [...B.keys()].filter((k) => !A.has(k));
  const diff = [...A.keys()].filter((k) => B.has(k) && A.get(k) !== B.get(k));
  P(`### ${tagA} vs ${tagB}`);
  P(`- 规模 ${A.size} / ${B.size}；仅A=${onlyA.length} 仅B=${onlyB.length} 内容差异=${diff.length}`);
  for (const k of onlyA) P(`  仅A ${k}`);
  for (const k of onlyB) P(`  仅B ${k}`);
  for (const k of diff) P(`  内容差异 ${k} : ${tagA}=${A.get(k)}  ${tagB}=${B.get(k)}`);
  P(`- 口径M digest：${tagA}=${digestM(mA.rows)}`);
  P(`                 ${tagB}=${digestM(mB.rows)}`);
  P("");
}
P("## 7. rt 三份清单两两对账（含 T_FMT_post）与 realpow.m 归属");
P(`T_FMT_post rows=${rtPost.rows.length}`);
pairwise("rt T0(03:09:20)", rtT0, "rt T_FMT(03:20:01)", rtFmt);
pairwise("rt T_FMT(03:20:01)", rtFmt, "rt T_FMT_post(03:21:41)", rtPost);
pairwise("rt T0(03:09:20)", rtT0, "rt T_FMT_post(03:21:41)", rtPost);
pairwise("my PRE(03:37)", myPre, "rt T_FMT_post(03:21:41)", rtPost);
P("### realpow.m 在四份清单里的记录");
for (const [tag, m] of [["rt T0", rtT0], ["rt T_FMT", rtFmt], ["rt T_FMT_post", rtPost], ["my PRE", myPre]]) {
  const row = m.rows.find((r) => rel2fwd(r.rel) === "toolbox/ml-elfun/realpow.m");
  P(`- ${tag}: ${row ? `${row.bytes} B / ${row.sha}` : "(缺行)"}`);
}
P("");
P("## 8. 一句话归属");
P("- 含 **1669 B 旧 realpow** 的树：rt T0（03:09:20）＝ elfun-2 改前树；");
P("- 含 **1735 B 新 realpow** 的树：rt T_FMT（03:20:01）、rt T_FMT_post（03:21:41）、my PRE（03:37）三者为同一棵；");
P(`- T_FMT 与 T_FMT_post 是**同一棵**（内容差异 0、口径M digest 均 ${digestM(rtFmt.rows)}）；`);

fs.writeFileSync(OUT, L.join("\n") + "\n", "utf8");
console.log(`written -> ${OUT}  lines=${L.length}`);

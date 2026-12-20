// 按 Leader 02:42 验收要求改 REPORT：判别力改「变异体级实测」、落 raw 三元组、措辞改「临时绕行·非根治」、加未验证清单。
const fs = require("node:fs");
const P = "docs/review/2026-12-09-p0-elfun-1/REPORT.md";
let s = fs.readFileSync(P, "utf8");
const before = s;

// A. §0 措辞
const old0 = "修前暴露的 **9 个 ±0 差异点已全部固化为正式用例**（9 条新尺子），同类回归下次必红。";
const new0 = "修前暴露的 **9 个 ±0 差异点已全部固化为正式用例**（9 条新尺子），判别力用**合成变异体实测**：9/9 判红（变异体级，原基线 body 不可复原，见 §7/§9）。";
if (!s.includes(old0)) throw new Error("A miss");
s = s.replace(old0, new0);

// B. §5-3 措辞
const oldB = "本批逐函数绕开，不是根治。";
const newB = "本批逐函数**临时绕行·非根治**：后续任何新 `.m` 只要碰 `±Inf` 或虚轴越分支，就会再踩同一族。";
if (!s.includes(oldB)) throw new Error("B miss");
s = s.replace(oldB, newB);

// C. §7 整段替换
const a = s.indexOf("## §7 加尺子");
const b = s.indexOf("## §8 未做 / 不做");
if (a < 0 || b < 0) throw new Error("C anchor miss");
const S7 = `## §7 加尺子：9 条 ±0 用例固化

Leader 指出"探针有差异而原有用例一条没抓到"，要求把差异点固化为正式用例。实际差异点是 **9 个**（§2.2 全表），全部固化。因 \`Inf\` 不可比（§5-2），用例写成**有限投影**：只断言符号方向/极限方向/isnan，不断言 Inf 幅值。

| # | 函数 | 新增用例（原文） | R2026a 期望 | 变异体上实测输出 | 判别力 |
|---|---|---|---|---|---|
| 1 | acot | \`y=[acot(0), acot(-1*0)];\` | \`[1.5707963267948966 -1.5707963267948966]\` | \`[1.5707963267948966 1.5707963267948966]\` | 差 π ⇒ 红 |
| 2 | acotd | \`y=[acotd(0), acotd(-1*0)];\` | \`[90 -90]\` | \`[90 90]\` | 差 180 ⇒ 红 |
| 3 | acoth | \`y=[imag(acoth(0)), imag(acoth(-1*0))];\` | \`[1.5707963267948966 -1.5707963267948966]\` | \`[1.5707963267948966 1.5707963267948966]\` | 差 π ⇒ 红 |
| 4 | acsch | \`y=[sign(acsch(0)), sign(acsch(-1*0))];\` | \`[1 -1]\` | \`[1 1]\` | 差 2 ⇒ 红 |
| 5 | asech | \`y=[sign(asech(0)), double(isnan(asech(-1*0)))];\` | \`[1 1]\` | \`[1 0]\` | 差 1 ⇒ 红 |
| 6 | acsc | \`y=[real(acsc(0)), real(acsc(-1*0)), sign(imag(acsc(0))), sign(imag(acsc(-1*0)))];\` | \`[1.5707963267948966 -1.5707963267948966 -1 1]\` | \`[1.5707963267948966 1.5707963267948966 -1 -1]\` | π 与 2 ⇒ 红 |
| 7 | acscd | \`y=[real(acscd(0)), real(acscd(-1*0)), sign(imag(acscd(0))), sign(imag(acscd(-1*0)))];\` | \`[90 -90 -1 1]\` | \`[90 90 -1 -1]\` | 180 与 2 ⇒ 红 |
| 8 | asec | \`y=[real(asec(0)), real(asec(-1*0)), sign(imag(asec(0))), sign(imag(asec(-1*0)))];\` | \`[0 3.1415926535897931 1 -1]\` | \`[0 0 1 1]\` | π 与 2 ⇒ 红 |
| 9 | asecd | \`y=[real(asecd(0)), real(asecd(-1*0)), sign(imag(asecd(0))), sign(imag(asecd(-1*0)))];\` | \`[0 180 1 -1]\` | \`[0 0 1 1]\` | 180 与 2 ⇒ 红 |

### §7.1 判别力怎么测的（**变异体级实测**，不是推断）

原基线 body **不可复原**（改前未采集三元组，也没有副本，见 §6 记账缺口），所以做不到"把原 body 放临时目录"那种 (a) 方案。改用**合成变异体**做真实运行：

1. \`gen_elfun_mutants.cjs\` 读当前 9 个 \`.m\`，**逐字保留 body**，只在函数末尾追加一个显式标记 \`% ==== MUTANT\` 的块，把 \`x == ±0\` 的取值强行改回**修前语义（±0 不区分符号，一律取 +0 处的值）**：acot→\`pi/2\`、acotd→\`90\`、acoth→\`complex(0,pi/2)\`、acsch→\`Inf\`、asech→\`Inf\`、acsc→\`complex(pi/2,-Inf)\`、acscd→\`complex(90,-Inf)\`、asec/asecd→\`complex(0,Inf)\`。
2. 变异体落 \`.tmp\\elfun_mutants\\\`（**不进 \`toolbox\\\`，主树保持干净**；事后复核 9 个 \`.m\` 的 bytes+sha256 与 §6 逐字一致）。
3. \`tl_elfun_mutant9.m\` 先 \`addpath('F:\\软件开发\\TensorLab\\.tmp\\elfun_mutants')\`，再用 **9 条用例的原表达式**跑一遍；\`WHICH acot = \\\\?\\F:\\…\\.tmp\\elfun_mutants\\acot.m\`、\`WHICH asecd = …\\asecd.m\` 证明前置生效。
4. 结果 \`TL_MUTANT9.out.txt\`：**9 条全部与 R2026a 期望不符 ⇒ 9/9 判红**（值见上表"变异体上实测输出"列）。

**诚实边界**：这是**变异体级**实测——证明"若 ±0 分支退回修前语义，这 9 条必红"，**不等于**"在原基线字节上跑过"。原基线缺失这件事已列入 §9 未验证清单，请勿按"已在原始改前实现上验证"引用。

**对照（正例）**：同一批表达式在当前实现上逐条等于 R2026a（\`ML_PRIMS5.out.txt\` 374 B / LF 9 / \`252025F6…\` vs \`TL_PRIMS5.out.txt\` 380 B / LF 10 / \`7ABF65E1…\`，TL 多 1 行 \`[VM n ms]\`）。

`;
s = s.slice(0, a) + S7 + s.slice(b);

// D. 追加 §9
const S9 = `
## §9 收口补证（Leader 02:42 验收要求）

### §9.1 门禁与判别力的 raw 文件（验收只认这几份）

| raw 文件 | bytes | LF | CRLF | 口径B | sha256 | 内容 |
|---|---:|---:|---:|---:|---|---|
| \`probes/TL_ELFUN_FINAL_FULL.out.txt\` | 1,673 | 32 | 0 | 32 | \`6EC9E94D4C8F2737E6D6D2D9FAFAB61E7EBB78D0C001B7E7C1287C3B7B61D4DC\` | \`--category elfun\` 全量原文，含 \`192 passed, 0 failed, 0 timeout, 0 crash, 0 warn, 0 known, 0 known-case, 0 skipped\` 与 26 个函数的逐函数计时行 |
| \`probes/TL_ELFUN_ZERO9.out.txt\` | 779 | 15 | 0 | 15 | \`17652FE32B1D695F9A8BFBD279597A8E7AF29CC7BB0F86ABE531F5C3E2FED764\` | 9 个 ±0 函数 \`--only-fn\` 复核：\`72 passed, 0 failed …\` |
| \`probes/TL_MUTANT9.out.txt\` | 496 | 12 | 0 | 12 | \`A84C6D64B4E335C16EF096E13A1ACB51C49151A07F84353FF3A4DB7790E626A2\` | 变异体上 9 条原表达式的实测输出（含 2 行 \`WHICH\` 指向 \`.tmp\\elfun_mutants\\\`） |
| \`probes/ML_PRIMS.out.txt\` | 1,151 | 30 | 30 | 30 | \`E4E9B33B11021AC0C02D79C5C7E2689033B1C22A7EBA21BB184CA8110EBE887D\` | MATLAB 侧 p01…（**CRLF=30，MATLAB 文本模式产物**） |
| \`probes/TL_PRIMS.out.txt\` | 844 | 31 | 0 | 31 | \`72F50A4EAF25ECA33C1239DAF8C37C8207310401E9F5AFA33639206B3493A6D2\` | TL 侧同位探针 |

### §9.2 \`1/(-0) = -Inf\`（D7 判定依据）的 raw 指认

- 探针定义：\`gen_elfun_prims.cjs:5\` → \`["p01", "1/nz", "value"]\`，其中 \`nz = -1*0\`（故 \`1/nz = 1/(-0)\`）。
- **MATLAB 实测**：\`ML_PRIMS.out.txt\` **第 1 行** = \`p01 RE=-Inf IM=0\`（1,151 B / 口径B 30 / \`E4E9B33B…887D\`）。
- **TL 实测**：\`TL_PRIMS.out.txt\` **第 1 行** = \`p01 RE=-Inf IM=0\`（844 B / 口径B 31 / \`72F50A4E…A6D2\`）。
- 因此 \`-0\` 的符号位在**求逆**这一步是保住的（两侧都得到 \`-Inf\`，不是 \`+Inf\`）；而 \`angle(-0)\` 在 TL 给 \`π\`、R2026a 给 \`0\` ⇒ 问题落在**相位函数**而不是符号位存储。这一条支撑 D7 归 L2，见 §4。

### §9.3 未验证清单（供 \`TL-FINAL-REGATE\` 汇总）

1. **9 条 ±0 用例的判别力只有"变异体级"证据**：原基线 body 不可复原（改前未采集三元组、无副本 ⇒ 无法做 \`equalBEFORE=true\` 校验），故"在原改前实现上 9/9 红"**未验证**；已验证的是"在恢复修前 ±0 语义的合成变异体上 9/9 红"。
2. **9 个 \`.m\` 的修前三元组缺失**（同上根源）：报告只给修后值，修前行为以同二进制探针输出替代。
3. **\`Inf\` 幅值不在门禁口径内**：9 条用例只断言符号/极限方向/isnan，幅值证据仅存于探针（\`ML_PRIMS3\`/\`TL_PRIMS3\`）。要进跑口径需改 \`maxError\` 比较口径 = **改尺子**，已列用户裁决项，本单不动脚本。
4. **其余 84 条既有用例仍是"齐但弱"**：本单未做全类强度普查（归 \`TL-TESTS-WRONG-BASELINE-SWEEP\`）。
`;
s = s.trimEnd() + "\n" + S9;

fs.writeFileSync(P, s, "utf8");
console.log("old=" + Buffer.byteLength(before) + " new=" + Buffer.byteLength(s));

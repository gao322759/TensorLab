# 前提体检报告 — `TL-PREMISE-AUDIT`（6 条缺陷类单，冻结 exe 最小复现）

- 采集时间：2026-12-08 21:07–21:44（+08:00）
- 性质：**只取证**。未改任何实现 / 用例 / 断言；未给任何修复方案；未动 `target\debug\`
- 结论只允许三档：**仍成立 / 已失效 / 不可判**（本文严格照此写）
- 行数口径：全文一律 **口径 B**（`ReadAllLines` 语义；本文末尾给 bytes + LF + 口径 B 行数 + sha256）

---

## 一、交付物

1. 本报告 `docs\review\2026-12-08-premise-audit\REPORT.md`。
2. 原始证据目录 `docs\review\2026-12-08-premise-audit\raw\`：**48 个格子**（46 格 TL + 2 格 MATLAB），每格三件套 `<id>.out.bin` / `<id>.err.bin` / `<id>.json`；外加 5 张分片汇总表与 1 张总表 `premise-audit-aggregate.tsv`。
3. 探针源 `docs\review\2026-12-08-premise-audit\probes\`（含 `probes-ledger.tsv` 27 行 + `probes-ledger-batch2.tsv` 11 行，逐文件 bytes + sha256）。
4. 可复跑脚本（4 个，均「同名即拒绝、绝不覆盖」）：
   - `tools\analysis\premise_audit_probes.cjs`（生成第一批探针并登记 sha）
   - `tools\analysis\premise_audit_run.cjs`（采集器：`spawnSync(encoding:null)` 取 Buffer 原样落盘 + C1/C2/C3 自检）
   - `tools\analysis\premise_audit_manifest*.cjs`（4 份采集清单）
   - `tools\analysis\premise_audit_aggregate.cjs`（把 48 格 JSON 汇成总表）

**结论表（6 条，逐条见 §二）**

| # | 单 | 结论 | 一句话依据（细节与 sha 见 §二） |
|---|---|---|---|
| 1 | `TL-L3-IMAG-JUXTAPOSITION` | **仍成立** | TL `[1 -2i]`=1×1、`[1 -2i 3]`=1×2、`{1 -2i}`=cell 1×1；MATLAB R2026a 依次 1×2 / 1×3 / 1×2 ⇒ 3 格仍不一致 |
| 2 | `TL-L3-CELL-BRACKET-POSTFIX` | **仍成立** | 7 条错例 **7/7 仍 exit=1**；4 条反证与 m1 全部保持正确尺寸；MATLAB 真值 7/7 均为合法 cell |
| 3a | `TL-MIR-ECHO-IMPL` 子前提① | **已失效** | `1+1` ⏎ `y=1+2` 的输出是 `y = 3`（6 B）—— `y = 3` **没有被吞** |
| 3b | `TL-MIR-ECHO-IMPL` 子前提② | **仍成立** | 非末条 `1+1` 仍不回显（`1+1` / `1+1;` / `fprintf('ECHO-END\n')` 只输出 `ECHO-END`）；对照单条 `1+1` 输出 `ans = 2` |
| 4 | `TL-L5-EMPTYARG-SINGLEOUT` | **已失效** | 原 `RunMat:NotEnoughInputs` 在 M4、M6 两格**都不复现**；M4（单输出 + 三空实参）由「失败」变为 `M4_OK numel=1` |
| 5 | `TL-L5-NAME-SENSITIVE-RESULT` | **不可判** | 「仅函数名不同 ⇒ 数值不同」无法测：该 exe 上**具名函数句柄**进 `simulannealbnd`/`ga` 一律 `Not enough input arguments`（8 格全 exit=1），取不到任何数值 |
| 6 | `TL-DISPLAY-ANS-BLOCK` | **仍成立** | TL 8 B `ans = 2\n`（行内）；MATLAB R2026a 21 B `\r\nans =\r\n\r\n     2\r\n\r\n`（块式 + 空行 + 右对齐）—— 有真值可比 |

---

## 二、证据

### 2.0 被测物与方法（任何引用本文数字前请先读这一节）

| 项 | 值 |
|---|---|
| TL 被测物 | `target\artifacts\tensorlab-index-overrun-2a1078ce-20261208-195823.exe` |
| TL bytes / sha256 | **180,771,328 B** / **`2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F`** |
| MATLAB 被测物 | `D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe` |
| MATLAB bytes / sha256 | 136,920 B / `7D9B6DCC3295142C762FB92CDDBFB56E2752393503FECFF3465828B0BC93C381` |
| 未使用的受测物 | `target\debug\` 现役 exe（构建窗口内，禁用）；`tl-mcp-server-*` 冻结副本（本单 6 条**均不经 MCP `tools/call`**，见 §四 未覆盖面） |
| TL 调用形态 | cwd = `…\2026-12-08-premise-audit\probes`，`tensorlab-index-overrun-2a1078ce-….exe run <probe>.m --timeout-ms <N>`，**一格一进程** |
| MATLAB 调用形态 | `MATLAB.exe -batch "run('<probe>.m')"`，cwd 同上 |
| 采集方式 | Node `spawnSync(bin, argv, {encoding:null})` ⇒ Buffer 原样 `writeFileSync`，**不经任何文本解码** |
| 自检（硬门） | 每格两流各查：C1 UTF-16 BOM（`FF FE`/`FE FF`）、C2 任何 `0x00`、C3 每个奇数位皆 `0x00` ⇒ 命中即 **exit 2 拒绝写记录、必须重采**（不许"转换回来"）。**48 格全部 passed** |
| 覆盖禁令 | 证据文件同名即 `REFUSE OVERWRITE`（exit 2）。本轮实际发生过一次自我纠正：首轮冒烟只写了 5 格汇总表 `premise-audit-summary.tsv`，为免它冒充全量，已改名为 `premise-audit-summary-5cells-smoke.tsv`（内容未改） |
| 汇总表命名 | 采用 `<tag>-summary-<N>cells.tsv` 编码格子数（`-5cells-smoke` / `-15cells` / `-11cells` / `-4cells` / `-6cells` / `-3cells`），避免"分片表被当成全量表" |
| 掩码提示 | TL stderr 的 `[VM <n> ms]` 是每轮变量 ⇒ 跨运行比较 stderr sha 必须 mask；本文所有"逐字相同"的断言都**只对 stdout**，或对已 mask 的 stderr 明确标注 |

### 2.1 `TL-L3-IMAG-JUXTAPOSITION` → **仍成立**

最小复现（每格原文，cwd = probes）：

```bat
tensorlab-index-overrun-2a1078ce-20261208-195823.exe run pa_i1_imag.m --timeout-ms 20000
tensorlab-index-overrun-2a1078ce-20261208-195823.exe run pa_i5_imag3.m --timeout-ms 20000
tensorlab-index-overrun-2a1078ce-20261208-195823.exe run pa_i8_cell_imag.m --timeout-ms 20000
tensorlab-index-overrun-2a1078ce-20261208-195823.exe run pa_i2_rev_space.m --timeout-ms 20000
tensorlab-index-overrun-2a1078ce-20261208-195823.exe run pa_i4_rev_num.m --timeout-ms 20000
```

| 格 | 源码 | TL exit | TL stdout 原文 | TL bytes / sha256（stdout） | MATLAB R2026a 真值 | 判 |
|---|---|---|---|---|---|---|
| `PA_I1` | `a = [1 -2i]` | 0 | `I1_SIZE\n     1       1\nI1_VAL\n1-2i\n` | 35 B / `49AD21404F88C7C283831572A93A7AE6AAA2A8A4136B27ACD789492C447CED32` | **1×2** | **不一致（仍成立）** |
| `PA_I5` | `a = [1 -2i 3]` | 0 | `I5_SIZE\n     1       2\nI5_VAL\n  1-2i       3\n` | 45 B / `43B28E7D3D4C…`（全 64 位见 `.json`） | **1×3** | **不一致（仍成立）** |
| `PA_I8` | `c = {1 -2i}` | 0 | `I8_SIZE\n     1       1\n` | 23 B / `2B7514E038C95EAF86367518F5AC6ECEF34E57202110725780C4BF53C6678288` | **cell 1×2** | **不一致（仍成立）** |
| `PA_I2` | `a = [1 - 2i]`（减号两侧有空格） | 0 | `I2_SIZE\n     1       1\nI2_VAL\n1-2i\n` | 35 B / `1FC16E844500…` | 1×1 | 一致（反向守护未受伤） |
| `PA_I4` | `a = [1 - 2]` | 0 | `I4_SIZE\n     1       1\nI4_VAL\n-1\n` | 33 B / `FB5AB257CCB1…` | 1×1（`-1`） | 一致（反向守护未受伤） |

MATLAB 侧真值来自**同一次**调用（`PA_ML_TRUTH`，398 B / `D527FFFE1DA9…`），原文片段：`ML_I1\r\n     1     2\r\n\r\nML_I5\r\n     1     3\r\n\r\nML_I8\r\n     1     2\r\n\r\n`。

### 2.2 `TL-L3-CELL-BRACKET-POSTFIX` → **仍成立**

最小复现（13 格，命令形态同上；`--only` 只是采集器的筛选开关，逐格命令等价）：

```bat
… run pa_c01_m2.m --timeout-ms 20000      rem {{1 2} [3 4] {5}}   错例
… run pa_c02.m    --timeout-ms 20000      rem {{1 2} [3 4]}       错例
… run pa_c03.m    --timeout-ms 20000      rem {{1 2} [3]}         错例
… run pa_c04.m    --timeout-ms 20000      rem {1 [3 4]}            错例
… run pa_c05.m    --timeout-ms 20000      rem {'a' [3 4]}          错例
… run pa_c06.m    --timeout-ms 20000      rem {[1 2] [3 4]}        错例
… run pa_c07.m    --timeout-ms 20000      rem {1 [3]}              错例
… run pa_g1.m     --timeout-ms 20000      rem {{1 2}}              反证
… run pa_g2.m     --timeout-ms 20000      rem {[3 4]}              反证
… run pa_g3.m     --timeout-ms 20000      rem {{1 2} 5}            反证
… run pa_g4.m     --timeout-ms 20000      rem {[3 4] {1 2}}        反证（同 p7）
… run pa_m1.m     --timeout-ms 20000      rem {[1 2] 1 {2 3}}      已修 m1
```

**7 条错例：仍 7/7 失败（分母 = 7）**

| 格 | 源码 | exit | stderr 原文（`\n` 已转义） | MATLAB 真值 |
|---|---|---|---|---|
| `PA_C01` | `{{1 2} [3 4] {5}}` | 1 | `Error: Syntax error at position 14: expected ']' (found: '4') (expected: ']')\n[VM 8.6 ms]\nError: Syntax error at position 14: expected ']' (found: '4') (expected: ']')\n`（168 B） | 1×3 |
| `PA_C02` | `{{1 2} [3 4]}` | 1 | 同上位置 14（168 B） | 1×2 |
| `PA_C03` | `{{1 2} [3]}` | 1 | `Error (line 1): Index out of bounds\n[VM 44.0 ms]\nError (line 1): Index out of bounds\n`（85 B） | 1×2 |
| `PA_C04` | `{1 [3 4]}` | 1 | `Error: Syntax error at position 10: expected ']' (found: '4')…`（168 B） | 1×2 |
| `PA_C05` | `{'a' [3 4]}` | 1 | `Error: Syntax error at position 12: expected ']' (found: '4')…`（168 B） | 1×2 |
| `PA_C06` | `{[1 2] [3 4]}` | 1 | `Error: Syntax error at position 14: expected ']' (found: '4')…`（168 B） | 1×2 |
| `PA_C07` | `{1 [3]}` | 1 | `Error (line 1): Index exceeds the number of array elements. Index must not exceed 1.\n…`（183 B） | 1×2 |

**4 条反证 + 已修 m1：全部保持（分母 = 5）**

| 格 | 源码 | exit | stdout 尺寸 | MATLAB 真值 | 判 |
|---|---|---|---|---|---|
| `PA_G1` | `{{1 2}}` | 0 | `1  1` | 1×1 | 一致 |
| `PA_G2` | `{[3 4]}` | 0 | `1  1` | 1×1 | 一致 |
| `PA_G3` | `{{1 2} 5}` | 0 | `1  2` | 1×2 | 一致 |
| `PA_G4` | `{[3 4] {1 2}}` | 0 | `1  2` | 1×2 | 一致（即任务里的 p7，**同一格两角色**） |
| `PA_M1` | `{[1 2] 1 {2 3}}` | 0 | `1  3` | 1×3 | 一致（已修 m1 未回退） |

### 2.3a `TL-MIR-ECHO-IMPL` 子前提①（`1+1` ⏎ `y=1+2` 是否吞 `y = 3`）→ **已失效**

```bat
… run pa_e1_two_lines.m --timeout-ms 20000
```
探针原文（2 行，末尾换行）：`1+1` / `y=1+2`

- exit = **0**；stdout **6 B** / `4C500C2DB2A8…`；原文：`y = 3\n`
- stderr 13 B / `[VM 35.0 ms]\n`
- ⇒ **`y = 3` 正常回显，没有被吞**。「吞 `y = 3`」这个前提在当前这颗 exe 上**不复现**。
- 附注（事实）：同一格里 `1+1` 的 `ans` **确实**没有出现 —— 那属于子前提②的形态，不计入①。

### 2.3b `TL-MIR-ECHO-IMPL` 子前提②（run 路径非末条表达式不回显）→ **仍成立**

```bat
… run pa_e2_mid_expr.m --timeout-ms 20000
… run pa_e3_single.m    --timeout-ms 20000   rem 对照
```
`pa_e2_mid_expr.m` 原文：`1+1` / `1+1;` / `fprintf('ECHO-END\n');`

| 格 | exit | stdout 原文 | stdout sha256 | 判 |
|---|---|---|---|---|
| `PA_E2` | 0 | `ECHO-END\n`（9 B） | `E959983733F0180587D6943354EF2F634EDD8299F437DA3611C6ED0E86B8E28A` | 非末条 `1+1` **未回显** ⇒ ② 仍成立 |
| `PA_E3`（对照） | 0 | `ans = 2\n`（8 B） | `2F53D30B1FF26D0B8182675634FCBCE074F85222F4238617EA17255C165DFA22` | 单条表达式**会**回显 ⇒ 现象限定在「非末条」，与 `TL-RUN-EXPR-ECHO` 的原始描述同向 |

### 2.4 `TL-L5-EMPTYARG-SINGLEOUT` → **已失效**

探针为 2026-12-07 四格基线**原文照抄**（`cell7-anon-vector-empty-M6.m` / `cell2-y-empty-M4.m`），仅换目录、换 tag。

```bat
… run pa_m6_anon_vector_empty.m --timeout-ms 120000
… run pa_m4_singleout_empty.m   --timeout-ms 120000
```

| 格 | 调用（探针内） | 2026-12-07 基线 | **本轮实测（本 exe）** | 判 |
|---|---|---|---|---|
| `PA_M6` | `[x,fval] = simulannealbnd(@(x)(x-1)^2,[0;0],[],[],[])` | `M6_ID RunMat:NotEnoughInputs` | `M6_START` / `M6_ID RunMat:minus:SizeMismatch` / `M6_MSG minus: array sizes are not compatible for broadcasting: broadcast: non-singleton dimension mismatch (dimension 1: 2 vs 3)` / `M6_END`（177 B / `978DE39AB2EF…`，exit=0） | 原 `NotEnoughInputs` **不复现** |
| `PA_M4` | `y = simulannealbnd(@(x)(x-1)^2,0,[],[],[])` | `M4_ID RunMat:NotEnoughInputs`（失败） | `M4_OK numel=1` / `M4_END`（21 B / `76C193D18B1B3DE68188A3EF27CBF5D730FAA26A0B1229D6FAFA0794429D2316`，exit=0，wall 13,296 ms） | **由失败变通过** |

⇒ 判据里那条「单输出 + 空实参 ⇒ 实参填充异常」**在当前这颗 exe 上不复现** ⇒ **已失效**。

**但必须同时登记（不在原判据内、也不下结论）**：`PA_M6` 形态现在报的是**另一条错误** `RunMat:minus:SizeMismatch`（广播维度 2 vs 3），它不是"实参填充异常"。这条错误是否属同族缺陷、归哪一层，**本单不判**（只取证，方案归各单 owner）。

### 2.5 `TL-L5-NAME-SENSITIVE-RESULT` → **不可判**

前提原文：「同一 body、仅函数名/目录不同 ⇒ 随机算法数值结果不同」。本轮把这条前提拆成三条可测轴，逐轴给实测：

**(a) 具名函数轴（`@fnA` / `@fnB`，body 完全相同、仅函数名不同）→ 取不到数值**

| 格 | 探针 | exit | stderr 原文 | 次数 |
|---|---|---|---|---|
| `PA_NA1/2/3` | `[x,fval] = simulannealbnd(@fnA,[0;0],[],[],[])` | 1 | `Error: Not enough input arguments.\n[VM …ms]\nError: Not enough input arguments.\n`（84 B） | 3 |
| `PA_NB1/2/3` | 同上换 `@fnB` | 1 | 同上（84 B） | 3 |
| `PA_TRY1` | `simulannealbnd(@fnA,[0;0],[-5;-5],[5;5],[])`（非空 lb/ub） | 1 | 同上（85 B，wall 45,516 ms） | 1 |
| `PA_TRY4` | `ga(@fnA,2)` | 1 | 同上（84 B） | 1 |

⇒ 8 格全部 exit=1，**没有任何 fval / x 可比较**。同一组句柄**直调是好的**（`PA_TRY2` `y = fnA([0 0])` → `T2_Y 5`；`PA_TRY3` `f=@fnA; y=f([0 0])` → `T3_Y 5`，两格 exit=0），即"0 实参丢失"发生在求解器内部调用路径上，**不在句柄本身**。

**(b) 脚本文件名轴（同 body、仅文件名不同：`pa_n2_a.m` 与 `pa_n2_b.m`，两者 85 B / sha256 同为 `405955B5CB797E43CA1E0F0C1462397369B0E7A71F98A55CE952ABBC9AB3B27C`）→ 6/6 逐字相同**

| 格 | stdout 原文 | stdout sha256 |
|---|---|---|
| `PA_N2A1/2/3`（文件名 a，3 次） | `NA2_Y 1.9995672769228576\n`（25 B） | **三次全为 `CF5B372FE2C2…`**（全 64 位见 `.json`） |
| `PA_N2B1/2/3`（文件名 b，3 次） | `NA2_Y 1.9995672769228576\n`（25 B） | **三次亦为 `CF5B372FE2C2…`** |

⇒ 6 次运行输出**逐字相同**，且**跨文件名也相同** ⇒ 在此轴上「仅名字不同 ⇒ 数值不同」**不成立**；同时说明该求解器在本 exe 上对同一探针是**确定性**的（这也使"随机算法数值不可比"这一说法本身需要重新表述，但**本单不改别人的措辞**）。

**(c) 目录轴（同一份 85 B 脚本字节，仅目录不同：`probes\dirA` vs `probes\dirB`）→ 取不到数值**

| 格 | exit | stderr 原文 |
|---|---|---|
| `PA_DIRA1/2` | 1 | `Error: Not enough input arguments.\n[VM …ms]\n…`（84 B） |
| `PA_DIRB1/2` | 1 | 同上（84 B） |

同一时刻在子目录里做的特征化（探路格，非判定依据）：`PA_DIRA_BASIC`（`disp` + `1+1`）= `DIRA_BASIC_OK\n2\n` exit=0；`PA_DIRA_ANON`（匿名句柄直调 `f(0)`）= `ANON_AT_0 1\n` exit=0；`PA_DIRA_SA`（`simulannealbnd(@(x)(x-1)^2,0,[],[],[])`）= `Not enough input arguments` exit=1。而**同一份 `pa_n2_a.m` 在 `probes` 根目录跑成功**（18.7 s，`NA2_Y 1.9995672769228576`）。

⇒ **判「不可判」的缺证据点写清**：要判此单，必须在该 exe 上取到「命名函数 / 不同目录」两轴上**至少各一个可比较的数值结果**；目前这两轴都只拿到 `Not enough input arguments`，没有任何数值，因此**不能**说"数值不同"也不能说"数值相同"。旁轴 (b) 的 6/6 相同**不能**替代 (a)：它们测的不是同一个轴。

### 2.6 `TL-DISPLAY-ANS-BLOCK` → **仍成立**

```bat
…\tensorlab-index-overrun-2a1078ce-20261208-195823.exe run pa_e3_single.m --timeout-ms 20000
"D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" -batch "run('pa_e3_single.m')"
```
探针（两格同一份文件）：`1+1` + 末尾换行。

| 侧 | 格 | exit | stdout bytes | stdout sha256 | stdout 原文（转义） | LF/CRLF |
|---|---|---|---|---|---|---|
| TL | `PA_ANS_TL` | 0 | **8** | `2F53D30B1FF26D0B8182675634FCBCE074F85222F4238617EA17255C165DFA22` | `ans = 2\n` | 1 / 0 |
| MATLAB R2026a | `PA_ANS_ML` | 0 | **21** | `F07FB8FB1EF501A0BFED4F00CB6837644309E6E53E6DC6A4FD5AB016683D08A6` | `\r\nans =\r\n\r\n     2\r\n\r\n` | 5 / 5 |

⇒ 形态差异**实测确认**：MATLAB = `ans =` 行 + **空行** + 右对齐值（`     2`）＋结尾空行；TL = **行内** `ans = 2`（无空行、无右对齐）。这是**有真值可比**的差异（不是推断）。

### 2.0.1 每条单 → 证据文件索引（`raw\` 下，每格三件套 `<id>.out.bin` / `<id>.err.bin` / `<id>.json`）

| 单 | 证据格（`<id>`） | 格数 |
|---|---|---:|
| 1 `TL-L3-IMAG-JUXTAPOSITION` | `PA_I1` `PA_I5` `PA_I8` `PA_I2` `PA_I4` ＋真值 `PA_ML_TRUTH` | 6 |
| 2 `TL-L3-CELL-BRACKET-POSTFIX` | `PA_C01`…`PA_C07`（错例 7）＋`PA_G1`…`PA_G4`（反证 4）＋`PA_M1`（已修）；真值复用上面同一份 `PA_ML_TRUTH`，不重复计 | 12 |
| 3a/3b `TL-MIR-ECHO-IMPL` | `PA_E1`（①）＋`PA_E2`（②）＋`PA_E3`（对照） | 3 |
| 4 `TL-L5-EMPTYARG-SINGLEOUT` | `PA_M6` `PA_M4` | 2 |
| 5 `TL-L5-NAME-SENSITIVE-RESULT` | 具名轴 `PA_NA1/2/3` `PA_NB1/2/3` `PA_TRY1` `PA_TRY4`（8）；文件名轴 `PA_N2A1/2/3` `PA_N2B1/2/3`（6）；目录轴 `PA_DIRA1/2` `PA_DIRB1/2`（4）；子目录特征化 `PA_DIRA_BASIC` `PA_DIRA_ANON` `PA_DIRA_SA`（3）；句柄直调对照 `PA_TRY2` `PA_TRY3`（2） | 23 |
| 6 `TL-DISPLAY-ANS-BLOCK` | `PA_ANS_TL` `PA_ANS_ML` | 2 |

（合计 `6 + 12 + 3 + 2 + 23 + 2 = 48` 格，与 `raw\*.json` 计数一致；`PA_TRY*` / `PA_DIRA_*` 为**探路格**，只用于描述现象、不作判定依据，正文已逐处标注。）

### 2.7 全 48 格三元组总表（机器生成，禁手抄）

> 由 `tools\analysis\premise_audit_appendix.cjs` 从 48 份 `<id>.json` 直接生成并注入本节；表内 sha256 均为**全 64 位**。
> `E3B0C442…B855` = 空流（0 字节）的标准 sha256，出现即表示该流为空。`exe_sha256` 两行不同属正常：46 格为 TL 冻结件，2 格为 `MATLAB.exe`。

| 格 | exit | wall_ms | stdout B | stdout sha256 | stderr B | stderr sha256 | exe sha256 |
|---|---:|---:|---:|---|---:|---|---|
| `PA_I1` | 0 | 596 | 35 | `49AD21404F88C7C283831572A93A7AE6AAA2A8A4136B27ACD789492C447CED32` | 13 | `045A40DCB34477F1EC1FB08ABDBA08D0DE8787F06C83539A834C36B4A4FBC4D3` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_I2` | 0 | 337 | 35 | `1FC16E844500D0B556446AD59CDBD4EB77CA6CED7469736C63F94390B737BC59` | 13 | `FC6FD54B44E9C72B4F0C25FFF1B8DFCC61565EFF45CAB5DAF0B0B63ABCE8130E` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_I4` | 0 | 344 | 33 | `FB5AB257CCB140B408657EA392DA55AD627F0034E5FC06406CA41D1897340F96` | 13 | `C4FF187E0AA55AF93EB5133BBF308B48E839FC81A12C66AAB6771D091F7E35D5` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_I5` | 0 | 404 | 45 | `43B28E7D3D4CD3FEB5B358EDEE29BA2B9F99C9A455CFD76E18CE705B33A156D7` | 13 | `C1782D3C51140B0EB556E696037175676BD557E14CBBEEEB1A8E3EAA3560380B` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_I8` | 0 | 399 | 23 | `2B7514E038C95EAF86367518F5AC6ECEF34E57202110725780C4BF53C6678288` | 13 | `E3CA70D6C934565847E311B4BC6597AB763D9C48B069E60CDF8ED11D0EDA2164` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_C01` | 1 | 327 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 168 | `63D5F8F28E87A4FFF8FF3527EFE124A2E09A8BABACA658D5E09A218D1657D516` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_C02` | 1 | 299 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 168 | `5EC7E7273EEFE00D87C06607D0DFED759DAD099953D8D4E6D9CB4AD059C40BB9` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_C03` | 1 | 395 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 85 | `AC6721F53330B69EEFB115AAB2507CBB816647160D4C58E1DA2B023FDA71DE5E` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_C04` | 1 | 313 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 168 | `2C95D592268334C71FD13BC290C31872215E6EEB59DFFE64D80E5C0A186741FF` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_C05` | 1 | 329 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 168 | `D00406733821F3FCD989944C9BC3057AC47FCCD4EACA46D9D35021C0A8C4732D` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_C06` | 1 | 363 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 168 | `8FAC5B17BDA83C4587BC1FDAB20FA76A9929113DAAAA023845C12B2ACA3A3D16` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_C07` | 1 | 366 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 183 | `D45A04497487FBBAC6CDD3247F19E29FE444B4734D717A8062CC1FD9D579C8B2` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_G1` | 0 | 392 | 23 | `E7664DE8761134836DC1DC01F223E66CAAFBE75F44CC5DA4C1413EBBC2CCC941` | 13 | `E0A741D0820AD6EAB288A2ACBE890A46788E3BA3609EB77C6DB7CEF49163D74C` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_G2` | 0 | 354 | 23 | `F35B45E2346EE3B01514934283BAAFF090F56E070DB330618AD20D2A3C296311` | 13 | `08343F81FC980A825BB2950CA02A16DE35FEFC141275ECBCC18A9CA455772CC5` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_G3` | 0 | 473 | 23 | `466676594AD7E3B3E81A6B6B334B94FB192195BDF05F5C3CB1E9A4776CA9004D` | 13 | `FC6FD54B44E9C72B4F0C25FFF1B8DFCC61565EFF45CAB5DAF0B0B63ABCE8130E` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_G4` | 0 | 408 | 23 | `46A3807447F6111BE3154408B41C240CF19F5697124432B024366D859978D591` | 13 | `AD7BF4B270AA4D518801553DB97F28F59A8AECF6A3A2CC5E48A55E154A5C03DC` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_M1` | 0 | 369 | 23 | `EB718F10FA90AE08D01F140A5299B275D52ECE6DBACC6D2C121CF99B70006D37` | 13 | `9D69B1E6AAAB8F6CCDF4C56583B47A0093B8AA83F3CAD2E9718C47D7F370BBEE` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_E1` | 0 | 347 | 6 | `4C500C2DB2A8F3B375B0563A98EAC2101A627B7502E12CD2ABE27F9123804CD4` | 13 | `F746BDC2AFB3532EA06E0C15286F8C07922A523EAFFFE4B47D2AF9357C4E1F4F` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_E2` | 0 | 362 | 9 | `E959983733F0180587D6943354EF2F634EDD8299F437DA3611C6ED0E86B8E28A` | 13 | `C4FF187E0AA55AF93EB5133BBF308B48E839FC81A12C66AAB6771D091F7E35D5` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_E3` | 0 | 369 | 8 | `2F53D30B1FF26D0B8182675634FCBCE074F85222F4238617EA17255C165DFA22` | 13 | `045A40DCB34477F1EC1FB08ABDBA08D0DE8787F06C83539A834C36B4A4FBC4D3` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_M4` | 0 | 13296 | 21 | `76C193D18B1B3DE68188A3EF27CBF5D730FAA26A0B1229D6FAFA0794429D2316` | 16 | `F6545C92E9B2C3D34CF06A436A8ED8BAED0C11AA00286015C1F5B238FF066407` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_M6` | 0 | 1278 | 177 | `978DE39AB2EFCF478D4D0A8B3593F8F81054124F39CEA613CCBAA03C35E42F30` | 14 | `0D0160D709A83D048A50EC31E8704968FE8F73B08A43546DCC16D99894A11EAD` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_NA1` | 1 | 985 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 84 | `026C400C501D12C234F9C88E69FE6DF1639FFC45935F268EF4BE5B4DB65A8EC0` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_NA2` | 1 | 1043 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 84 | `73835B94C2C35C2310D1D0E90EF49A877BDF079EA6BDAAC0A22186F44191B71B` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_NA3` | 1 | 1057 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 84 | `5374159405DE1FDB5DAC32D11D3D69064FDD6FD7368A62F7DB472DB5E4581A75` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_NB1` | 1 | 1172 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 84 | `E4C870535A54A662BA762886C44B7E071BBCA28B5788A4D33ADA611E209E1774` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_NB2` | 1 | 1088 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 84 | `7616544033B2BE5D116C1A937FC4B53C73D0496919170C7E1F54D9416178BC9D` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_NB3` | 1 | 1033 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 84 | `6B1BFBB65F9C47B3671F4880465350829A1111D7BDC3AA88A7DC3E998766FC3C` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_N2A1` | 0 | 17196 | 25 | `CF5B372FE2C276E18BCA6AC885876D616D448C2C6E12188123C2AA82E9853EDA` | 16 | `8B75A0FBDC9941144B8D67B4153747A4579597EF3C7D1A2EA74008867F7B23E3` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_N2A2` | 0 | 18189 | 25 | `CF5B372FE2C276E18BCA6AC885876D616D448C2C6E12188123C2AA82E9853EDA` | 16 | `E19A1EDD332D7DF161E263672C06375B486A5D4C1E94AC6E49118E84D267F14D` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_N2A3` | 0 | 18469 | 25 | `CF5B372FE2C276E18BCA6AC885876D616D448C2C6E12188123C2AA82E9853EDA` | 16 | `C6B7F0925D72E26B956391EA6325A31607AD4EC0628EC2EE7C71E29B05953546` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_N2B1` | 0 | 16885 | 25 | `CF5B372FE2C276E18BCA6AC885876D616D448C2C6E12188123C2AA82E9853EDA` | 16 | `67081423D51D5BED5D028203FACDF96CE61F1B7CC5FE77E9902FA0CB4E5AB93A` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_N2B2` | 0 | 18042 | 25 | `CF5B372FE2C276E18BCA6AC885876D616D448C2C6E12188123C2AA82E9853EDA` | 16 | `3516560A2CF8A4B133705737DD457F2E64B812476D7EA6615B8AD75D8D116311` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_N2B3` | 0 | 13686 | 25 | `CF5B372FE2C276E18BCA6AC885876D616D448C2C6E12188123C2AA82E9853EDA` | 16 | `1E5DBDE180FB9850BFED4F19DF826A33B24412090120B31C491A2FAEC40592EE` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_ANS_TL` | 0 | 401 | 8 | `2F53D30B1FF26D0B8182675634FCBCE074F85222F4238617EA17255C165DFA22` | 13 | `E3CA70D6C934565847E311B4BC6597AB763D9C48B069E60CDF8ED11D0EDA2164` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_ANS_ML` | 0 | 10407 | 21 | `F07FB8FB1EF501A0BFED4F00CB6837644309E6E53E6DC6A4FD5AB016683D08A6` | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | `7D9B6DCC3295142C762FB92CDDBFB56E2752393503FECFF3465828B0BC93C381` |
| `PA_ML_TRUTH` | 0 | 16344 | 398 | `D527FFFE1DA9ADC08124FD662CF958C69CDF85C7C37CD49E3A86BD59E5724656` | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | `7D9B6DCC3295142C762FB92CDDBFB56E2752393503FECFF3465828B0BC93C381` |
| `PA_TRY1` | 1 | 45516 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 85 | `1A27582E6A55A6631C985D070A086180198DC9CBC651C9041EF56E7CF7953C21` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_TRY2` | 0 | 404 | 7 | `5797A967EE3C0276E82386DFA16E24998F432FBA97B81F3E8BA56BE02FE85310` | 13 | `2F3675983FE8CEF9F40E560284984C9A724C5648D7A6252FFF733C7F7D8602FE` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_TRY3` | 0 | 334 | 7 | `E569A46929917E5F9FDA1EC5A836F9EAB7329D85159B2588B698C925CF69EDBB` | 13 | `08343F81FC980A825BB2950CA02A16DE35FEFC141275ECBCC18A9CA455772CC5` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_TRY4` | 1 | 887 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 84 | `926FE4138370BA2891B3DFDD876610C50318EE15070BF243C5BD329296FFCE30` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_DIRA1` | 1 | 1061 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 84 | `2987A85CDF80005C7CEB9D3ED852C379B52EF7F054D55CCF012B921B41BE8242` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_DIRA2` | 1 | 906 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 84 | `930D609E96B42E7919B2F7A8D0A4E4064441B118F7F16244984505B73422B65A` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_DIRB1` | 1 | 907 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 84 | `8F1013085B1CF6AADF9BDE3EDAF4C83A40DDD53BB0060F5555E6573D3A25EB7D` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_DIRB2` | 1 | 895 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 84 | `0E65D103168313F12C29D60517640323F9017FB437959DE85384698C5CB12E46` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_DIRA_ANON` | 0 | 467 | 12 | `21D1F2CDC08BE2AAB4E132659D0D571B65ADA3CCF90391047F7261D71C0B5EBD` | 13 | `F7CE375355ECBF49CDD0CCAC9118B8DE4E32362321AB9D2278D83ADBF83302C3` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_DIRA_BASIC` | 0 | 348 | 16 | `C6DF5E8B3A695D25AC9A972E98349F32A1460BBA51D3C5F569A883379050EA69` | 13 | `6AC3A845A5562D9DBEAA32582BF773AAFAB6CF7AB6128F55D7CE44FE915C0112` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| `PA_DIRA_SA` | 1 | 1156 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 84 | `9893E65DE3FE1A8537B7915C2FE7798C36F4CC098442734F365A594D2F79F240` | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |

---

## 三、风险与阻塞

1. **「已失效」≠「修复已验证」**。本条对 #3a / #4 只说：**在当前这颗 `2A1078CE…` 上不复现**。谁修的、修的哪一行、是否被后续改动再次打翻 —— 均由各自单 owner 定，本报告不作证。
2. **#4 的旁生错误未定性**：`PA_M6` 现报 `RunMat:minus:SizeMismatch`（维度 1: 2 vs 3）。**本单对它零判据**：既没有"实参是否已填进去"的观测点，也没有排除独立缺陷的对照，故此处**不给任何成因假设**，只登记字节。任何人引用 #4 的"已失效"时必须同时看到这条，否则会误以为该调用上下文彻底干净。
3. **#5 的"不可判"是硬阻塞，不是懒**：具名函数句柄经 `simulannealbnd`/`ga` 在该 exe 上 **8/8** 报 `Not enough input arguments`，而同一句柄直调正常（`T2_Y 5`/`T3_Y 5`）。**判据**：8 格与 2 格之间唯一的差别就是"中间隔了求解器"，故"0 实参丢失发生在求解器内部调用路径上"这条有判据；但**这句不延伸到层级归属**——归哪一层本单**零判据**，由 Leader 裁，我不越界。
4. **目录轴的反常只登记不解释**：同一份 85 B 脚本在 `probes` 根目录能跑出数值，在 `probes\dirA` 直接 `Not enough input arguments`，而子目录的基础执行与匿名直调都正常。我只记录现象与字节，**没有查机制**，也**不给方案**（机制归实现方）。
5. **单点 exe**：全部结论绑定 `2A1078CE…E9B61F`。换 exe 必须重登记三元组，不得与本报告数字混用。
6. **`[VM n ms]` 是每轮变量** ⇒ 本报告所有"逐字相同"均指 **stdout**；stderr 的 sha 不可跨运行直接比，比较须 mask。
7. **#1/#2 的 MATLAB 真值来自一次合并调用**（`PA_ML_TRUTH`，17 组 `disp(size(...))`）。若将来有人只引用单格真值，请在 `PA_ML_TRUTH` 的 398 B 原文里定位对应 `ML_*` 标签，不要凭记忆复述数字。

---

## 四、结论

**GO-WITH-RISK**

- 6 条体检对象全部给出结论，**无一条靠推断**：4 条「仍成立」（#1、#2、#3b、#6）、2 条「已失效」（#3a、#4）、1 条「不可判」（#5，缺证据点已写明）。分母写清：`仍成立 4 + 已失效 2 + 不可判 1 = 7 个子判据`（#3 拆成两个子前提）。
- **可直接回填看板的**：#1、#2、#3b、#6（仍成立）；#3a、#4（前提过期，建议按"已失效"重排期，但是否关单由 Leader 定）。
- **不能回填的**：#5 —— 需先解决"具名函数句柄进求解器丢实参"这个前置，否则该单永远测不出数值。

### 本次体检未覆盖的面（声明，防止被误当全量结论）

1. **只测这 6 条描述的最小复现**，不是回归、不是全量复跑；**未**验证任何其它函数、任何其它用例、任何其它 exe（含 `target\debug\` 现役件与 build4 副本）。
2. **未使用 MCP 冻结副本** `tl-mcp-server-index-overrun-4338ff18-20261208-200214.exe`：这 6 条**没有一条**经 MCP `tools/call` 出口，故本报告对 MCP 侧**零结论**。
3. **未查任何机制/根因**，未读相关源码定位，未给修复方案（按令不越界）；「为什么子目录会 `Not enough input arguments`」「为什么 `dimension 1: 2 vs 3`」本报告都没有答案，只有字节。
4. **未验证随机算法的可复现性边界**：#5 只测「同探针 6 次是否逐字相同」，**没有**测不同 `--timeout-ms`、不同机器负载、`particleswarm`/`patternsearch` 等其它随机出口。
5. **未做 assert 级比对**：全篇是字节与原文对照，没有跑任何对拍脚本、没有动 `tests\toolbox_compare.mjs`、没有改任何用例期望值。
6. **#6 只给形态差异事实**，不判"该不该改 TL 的 `ans` 形态"、也不判 `crates/tl-commands/tests/engine_contract.rs` 里的断言该不该动 —— 那是 L8 门面/app-ide 与人工评审门的事。
7. **未重探 parity 全表**：与本轮 `TL-PARITY-DOC-REFRESH` 无关，两份报告数字不得互引。

### 复现方式（零猜测）

```bat
rem 0) 探针源 + 逐文件 sha 台账（已存在即拒绝，不会覆盖）
node tools\analysis\premise_audit_probes.cjs

rem 1) 全量 48 格采集（每格一进程；cwd 与 argv 见 premise_audit_manifest.cjs）
node tools\analysis\premise_audit_run.cjs tools\analysis\premise_audit_manifest.cjs

rem 2) #5 的两条旁轴（文件名轴 / 目录轴）与探路格
node tools\analysis\premise_audit_run.cjs tools\analysis\premise_audit_manifest_n2.cjs
node tools\analysis\premise_audit_run.cjs tools\analysis\premise_audit_manifest_dir.cjs
node tools\analysis\premise_audit_run.cjs tools\analysis\premise_audit_manifest_try.cjs
node tools\analysis\premise_audit_run.cjs tools\analysis\premise_audit_manifest_dira.cjs

rem 3) 汇总总表（已存在即拒绝）
node tools\analysis\premise_audit_aggregate.cjs

rem 4) 单格三元组（逐个列文件，cmd 不展开通配符）
node tools\analysis\triplet.cjs docs\review\2026-12-08-premise-audit\raw\PA_I1.out.bin
```

**注意**：重跑会因「同名即拒绝」而直接 exit 2 —— 这是**故意的**（证据不可被静默覆盖）。要重采必须换新 tag。

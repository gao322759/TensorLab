# 看板回填建议表 — `TL-BOARD-BACKFILL-FROM-AUDIT`

- 生成时间：2026-12-08（本文件为**新文件**，未覆盖 `REPORT.md`）
- 输入：`docs/review/2026-12-08-premise-audit/REPORT.md` 及其 `raw/`（同一受测物，同一批字节）
- **本表只出建议，不改任何任务状态。** 取消 / 改范围 / 拆单 / 维持的**裁决权在 Leader**。

---

## 0. 本表边界（引用本表数字前先读这一节）

1. **本表只覆盖体检真正打过格子的 6 条单**。**没打格子的单一律进 §4「本表未覆盖」**，默认值是「**不知情**」，**不默认「仍成立」**。
2. 判定只有三值：**仍成立 / 前提已失效 / 不可判**。没有第四种"大概"。一条单若由两个独立子前提组成，则两个子前提**分别判**，并在备注里说明拆分口径（本表只有 `TL-MIR-ECHO-IMPL` 一条属此形态）。
3. 建议动作只有四种：**取消 / 改范围 / 拆单 / 维持不动**。"改范围"必须写明改成什么；"拆单"必须写明拆成哪几单。**建议 ≠ 裁决。**
4. **一条判定只引用本报告自产证据**。凡引用他人（含 Leader 台账、其他单结论、其他报告）的，逐个标「**转引·来源**」，且**不构成判定依据**。
5. 「**已失效**」= 在受测 exe 上该现象不复现，**≠「修复已验证」**。修复源归各单 owner。
6. **受测物（唯一，全部格绑定它）**：`target\artifacts\tensorlab-index-overrun-2a1078ce-20261208-195823.exe`，**180,771,328 B / `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F`**。换 exe 必须重登记三元组，不得与本表数字混用。
7. 行数口径：**口径B = LF(0x0A 计数) + (末字节 ≠ 0x0A 时 +1)**。本文件与 `REPORT.md` 都以 `0x0A` 结尾，故二者的口径B 恰等于 LF 值——**这是这两个文件的巧合，不是通用公式**。
8. 每格 stderr 均含一行 `[VM <n> ms]`（变量）。**凡本表提到"stderr 无其它输出"，一律指「除 `[VM n ms]` 计时行外无输出」**，不写"stderr 为空"——跨运行比较 stderr sha 必须 mask 该行。

---

## 1. 主表：体检覆盖的 6 条单

| # | 任务 ID / 标题 | 体检判定 | 建议动作 | 依据出处（格号 + 报告节号） | 备注（裁决参考，非判定） |
|---|---|---|---|---|---|
| 1 | `TL-L3-IMAG-JUXTAPOSITION` 修 L3：`[1 -2i]`/`{1 -2i}` 应为 1×2，本实现是 1×1 | **仍成立** | **维持不动** | §2.1；`PA_I1` / `PA_I5` / `PA_I8` / `PA_ML_TRUTH` | 反向形（`[1 - 2i]`、`[1 - 2]`）两侧一致，反证格 `PA_I2` / `PA_I4` 已在手 ⇒ 修后可直接复用作回归基线，无需另开"回归基线"单。 |
| 2 | `TL-L3-CELL-BRACKET-POSTFIX` L3：cell 字面量内元素后紧跟 `[` 被 postfix 索引吞掉 | **仍成立** | **维持不动** | §2.2；`PA_C01`…`PA_C07`（7/7）；反证 `PA_G1`…`PA_G4` / `PA_M1` | 该单长期 **pending 且无 assignee**；按分层归 L3（runtime）。**建议只补 assignee，不动范围、不动验收判据**（7 条错例 + 5 条反证已构成可执行判据集）。 |
| 3 | `TL-MIR-ECHO-IMPL` 实施 run 路径非末条表达式回显 + 先修单槽守卫（`1+1 ⏎ y=1+2` 不得吞 `y = 3`） | **混合**：子前提①（吞 `y = 3`）**已失效**；子前提②（非末条不回显）**仍成立** | **改范围**：删去标题后半段与"先修单槽守卫"这个前置项，只保留"实施非末条表达式回显"；若 Leader 想保留双前提形态则改判**拆单**（①直接取消，②保留） | §2.3a（`PA_E1`）；§2.3b（`PA_E2` / 对照 `PA_E3`） | 单槽守卫这一半的**前提已不成立**，若仍带着它排期，会让人以为"不进它就修不了回显"——两者无依赖关系。①已失效 **不代表**修过它，也不代表它不会再犯。 |
| 4 | `TL-L5-EMPTYARG-SINGLEOUT` L5：`simulannealbnd` 上下文实参填充异常（`RunMat:NotEnoughInputs`） | **前提已失效**（原 `RunMat:NotEnoughInputs` 在 `PA_M4` / `PA_M6` 均不复现） | **取消** | §2.4；`PA_M4` / `PA_M6` | 取消**不丢证据**：`PA_M6` 现报 `RunMat:minus:SizeMismatch`，属**另一现象**，已由 `TL-L5-SOLVER-ZEROARG-CALL-PATH` 承接（该单已存在，见 §3）。本单原判据只剩"不复现"这一条事实。 |
| 5 | `TL-L5-NAME-SENSITIVE-RESULT` 同一 body/同一 exe，仅函数名或目录不同 ⇒ 随机算法数值结果不同 | **不可判**（三条轴里只有"文件名轴"能取到数值，"具名/目录轴"被零实参缺陷全阻断） | **改范围**：改为「文件名轴：6 次同值，结论 = 无可复现差异；具名/目录轴：阻塞于零实参缺陷，`TL-L5-SOLVER-ZEROARG-CALL-PATH` 结后再评」 | §2.5；`PA_NA1`…`PA_NB3` / `PA_TRY1` / `PA_TRY4`（具名轴 8 格全 exit=1）；`PA_N2A1` / `PA_N2B1`（文件名轴 6/6 同 sha）；`PA_DIRA1` / `PA_DIRB1`（目录轴 exit=1）；特征化 `PA_DIRA_BASIC` / `PA_DIRA_ANON` | **不可判 ≠ 成立，也 ≠ 不成立**。若按现范围继续排期，runtime 会撞上同一道 `Not enough input arguments` 墙；改范围后至少能把"文件名轴无差异"这条**有数据**的结论先落地。 |
| 6 | `TL-DISPLAY-ANS-BLOCK` 数值回显形态差异：MATLAB 块式 vs TL 行内 `ans = 2`（只取证） | **仍成立** | **维持不动** | §2.6；`PA_ANS_TL` / `PA_ANS_ML` | 该单**只做取证与影响面**，本条体检已把两侧字节固定（8 B vs 21 B，LF 1/CRLF 0 vs 5/5）⇒ 现有取证足以支撑"形态差异存在"，不必重采。 |

**分母表述（防"桶相加 ≠ 分母"）**：按**单**数 = 6（仍成立 3 + 混合 1 + 已失效 1 + 不可判 1）；按**子判据**数 = 7（仍成立 4 + 已失效 2 + 不可判 1，转引·来源 `REPORT.md` §四）。**两个分母不许混用。**

---

## 2. 逐条证据（全 64 位 sha256，禁截断；格号 ↔ `REPORT.md` §2.0.1 索引一致）

### 2.1 `TL-L3-IMAG-JUXTAPOSITION`（§2.1）

| 格 | 侧 | exit | stdout B | stdout sha256 | 关键内容 |
|---|---|---:|---:|---|---|
| `PA_I1` | TL | 0 | 35 | `49AD21404F88C7C283831572A93A7AE6AAA2A8A4136B27ACD789492C447CED32` | `[1 -2i]` → 1×1 |
| `PA_I5` | TL | 0 | 45 | `43B28E7D3D4CD3FEB5B358EDEE29BA2B9F99C9A455CFD76E18CE705B33A156D7` | `[1 -2i 3]` → 1×2（应 1×3） |
| `PA_I8` | TL | 0 | 23 | `2B7514E038C95EAF86367518F5AC6ECEF34E57202110725780C4BF53C6678288` | `{1 -2i}` → cell 1×1（应 1×2） |
| `PA_I2`（反证） | TL | 0 | 35 | `1FC16E844500D0B556446AD59CDBD4EB77CA6CED7469736C63F94390B737BC59` | `[1 - 2i]` 1×1（与 ML 一致） |
| `PA_I4`（反证） | TL | 0 | 33 | `FB5AB257CCB140B408657EA392DA55AD627F0034E5FC06406CA41D1897340F96` | `[1 - 2]` 1×1（与 ML 一致） |
| `PA_ML_TRUTH` | ML | 0 | 398 | `D527FFFE1DA9ADC08124FD662CF958C69CDF85C7C37CD49E3A86BD59E5724656` | 17 组 `disp(size(...))` 真值，含 `[1 -2i]`=1×2 / `[1 -2i 3]`=1×3 / `{1 -2i}`=1×2 |

各格 stderr 13 B（除 VM 计时行外无输出）；`PA_ML_TRUTH` stderr 0 B。

### 2.2 `TL-L3-CELL-BRACKET-POSTFIX`（§2.2）

错例 7 格 **全 exit=1**、**stdout 0 B**，stderr 承载错误文本。**这 7 格的 stderr 结构统一为「错误文本出现两次，中间夹 `[VM n ms]` 计时行」**（例：`PA_C01` = `Error: Syntax error at position 14: expected ']' (found: '4') (expected: ']')\n` + `[VM 8.6 ms]\n` + 同一行；`PA_C03` = `Error (line 1): Index out of bounds` 同构两遍；`PA_C07` = `Error (line 1): Index exceeds the number of array elements. Index must not exceed 1.` 同构两遍）——**不要把这些 stderr 说成"单条错误 + 计时行"**；字节数表如下：

| 格 | exit | stderr B | stderr sha256 |
|---|---:|---:|---|
| `PA_C01` | 1 | 168 | `63D5F8F28E87A4FFF8FF3527EFE124A2E09A8BABACA658D5E09A218D1657D516` |
| `PA_C02` | 1 | 168 | `5EC7E7273EEFE00D87C06607D0DFED759DAD099953D8D4E6D9CB4AD059C40BB9` |
| `PA_C03` | 1 | 85 | `AC6721F53330B69EEFB115AAB2507CBB816647160D4C58E1DA2B023FDA71DE5E` |
| `PA_C04` | 1 | 168 | `2C95D592268334C71FD13BC290C31872215E6EEB59DFFE64D80E5C0A186741FF` |
| `PA_C05` | 1 | 168 | `D00406733821F3FCD989944C9BC3057AC47FCCD4EACA46D9D35021C0A8C4732D` |
| `PA_C06` | 1 | 168 | `8FAC5B17BDA83C4587BC1FDAB20FA76A9929113DAAAA023845C12B2ACA3A3D16` |
| `PA_C07` | 1 | 183 | `D45A04497487FBBAC6CDD3247F19E29FE444B4734D717A8062CC1FD9D579C8B2` |

反证 5 格 **全 exit=0**、stdout 23 B：

| 格 | stdout sha256 |
|---|---|
| `PA_G1` | `E7664DE8761134836DC1DC01F223E66CAAFBE75F44CC5DA4C1413EBBC2CCC941` |
| `PA_G2` | `F35B45E2346EE3B01514934283BAAFF090F56E070DB330618AD20D2A3C296311` |
| `PA_G3` | `466676594AD7E3B3E81A6B6B334B94FB192195BDF05F5C3CB1E9A4776CA9004D` |
| `PA_G4` | `46A3807447F6111BE3154408B41C240CF19F5697124432B024366D859978D591` |
| `PA_M1` | `EB718F10FA90AE08D01F140A5299B275D52ECE6DBACC6D2C121CF99B70006D37` |

（7 格错例的脚本按名内联在 `probes/pa_c01_m2.m`…`pa_c07.m`，逐格 argv 见各 `.json`；MATLAB 真值同 §2.1 的 `PA_ML_TRUTH`，其中 `C01`=1×3、其余 6 格=1×2。）

### 2.3a `TL-MIR-ECHO-IMPL` 子前提①（吞 `y = 3`）→ 已失效（§2.3a）

| 格 | exit | stdout B | stdout sha256 | 内容 |
|---|---:|---:|---|---|
| `PA_E1` | 0 | 6 | `4C500C2DB2A8F3B375B0563A98EAC2101A627B7502E12CD2ABE27F9123804CD4` | `y = 3\n`（**未被吞**） |

stderr 13 B（除 VM 计时行外无输出）。

### 2.3b `TL-MIR-ECHO-IMPL` 子前提②（非末条不回显）→ 仍成立（§2.3b）

| 格 | exit | stdout B | stdout sha256 | 内容 |
|---|---:|---:|---|---|
| `PA_E2` | 0 | 9 | `E959983733F0180587D6943354EF2F634EDD8299F437DA3611C6ED0E86B8E28A` | 只输出 `ECHO-END\n` |
| `PA_E3`（对照） | 0 | 8 | `2F53D30B1FF26D0B8182675634FCBCE074F85222F4238617EA17255C165DFA22` | `ans = 2\n`（末条仍回显） |

### 2.4 `TL-L5-EMPTYARG-SINGLEOUT` → 已失效（§2.4）

| 格 | exit | wall_ms | stdout B | stdout sha256 | 内容 |
|---|---:|---:|---:|---|---|
| `PA_M4` | 0 | 13,296 | 21 | `76C193D18B1B3DE68188A3EF27CBF5D730FAA26A0B1229D6FAFA0794429D2316` | `M4_OK numel=1\n`（原报 `RunMat:NotEnoughInputs`，**不复现**） |
| `PA_M6` | 0 | 1,278 | 177 | `978DE39AB2EFCF478D4D0A8B3593F8F81054124F39CEA613CCBAA03C35E42F30` | `M6_ID RunMat:minus:SizeMismatch` / `M6_MSG minus: array sizes are not compatible for broadcasting: broadcast: non-singleton dimension mismatch (dimension 1: 2 vs 3)` |

`PA_M6` stderr = **14 B / `0D0160D709A83D048A50EC31E8704968FE8F73B08A43546DCC16D99894A11EAD`**，**除 `[VM 944.0 ms]` 计时行外无输出**；`PA_M4` stderr 16 B（除 VM 计时行外无输出）。

### 2.5 `TL-L5-NAME-SENSITIVE-RESULT` → 不可判（§2.5）

**具名函数轴：8 格全 exit=1、stdout 0 B**，stderr 84–85 B，**结构 = `Error: Not enough input arguments.\n` + `[VM n ms]\n` + 同一行（错误文本出现两次，中间夹计时行）**（84 B ↔ VM 计时 14 B 形态；85 B ↔ 计时行 15 B 形态，如 `PA_TRY1` 的 `wall_ms`=45,516 对应更长计时数字）：

| 格 | exit | stderr B | stderr sha256 |
|---|---:|---:|---|
| `PA_NA1` | 1 | 84 | `026C400C501D12C234F9C88E69FE6DF1639FFC45935F268EF4BE5B4DB65A8EC0` |
| `PA_NB1` | 1 | 84 | `E4C870535A54A662BA762886C44B7E071BBCA28B5788A4D33ADA611E209E1774` |
| `PA_TRY1` | 1 | 85 | `1A27582E6A55A6631C985D070A086180198DC9CBC651C9041EF56E7CF7953C21` |
| `PA_TRY4` | 1 | 84 | `926FE4138370BA2891B3DFDD876610C50318EE15070BF243C5BD329296FFCE30` |

（`PA_NA2/NA3/NB2/NB3` 同族，逐格见 `raw/`。）

**句柄直调对照：正常**（证明"具名句柄本身可用"，不证明"进求解器后也正常"）：

| 格 | exit | stdout B | stdout sha256 |
|---|---:|---:|---|
| `PA_TRY2` | 0 | 7 | `5797A967EE3C0276E82386DFA16E24998F432FBA97B81F3E8BA56BE02FE85310` |
| `PA_TRY3` | 0 | 7 | `E569A46929917E5F9FDA1EC5A836F9EAB7329D85159B2588B698C925CF69EDBB` |

**文件名轴：6 次输出同为 25 B / `CF5B372FE2C276E18BCA6AC885876D616D448C2C6E12188123C2AA82E9853EDA`**（`NA2_Y 1.9995672769228576`）：

| 格 | exit | stdout B | stdout sha256 |
|---|---:|---:|---|
| `PA_N2A1` | 0 | 25 | `CF5B372FE2C276E18BCA6AC885876D616D448C2C6E12188123C2AA82E9853EDA` |
| `PA_N2B1` | 0 | 25 | `CF5B372FE2C276E18BCA6AC885876D616D448C2C6E12188123C2AA82E9853EDA` |

**目录轴：exit=1**（stderr 84 B，**结构同具名轴**：`Error: Not enough input arguments.\n` + `[VM n ms]\n` + 同一行）：

| 格 | exit | stderr B | stderr sha256 |
|---|---:|---:|---|
| `PA_DIRA1` | 1 | 84 | `2987A85CDF80005C7CEB9D3ED852C379B52EF7F054D55CCF012B921B41BE8242` |
| `PA_DIRB1` | 1 | 84 | `8F1013085B1CF6AADF9BDE3EDAF4C83A40DDD53BB0060F5555E6573D3A25EB7D` |

**子目录特征化（排除"目录整体不可用"）**：`PA_DIRA_BASIC` exit=0 / 16 B / `C6DF5E8B3A695D25AC9A972E98349F32A1460BBA51D3C5F569A883379050EA69`（`DIRA_BASIC_OK\n2\n`）；`PA_DIRA_ANON` exit=0 / 12 B / `21D1F2CDC08BE2AAB4E132659D0D571B65ADA3CCF90391047F7261D71C0B5EBD`（`ANON_AT_0 1\n`）。

### 2.6 `TL-DISPLAY-ANS-BLOCK` → 仍成立（§2.6）

| 格 | 侧 | exit | stdout B | LF | CRLF | stdout sha256 |
|---|---|---:|---:|---:|---:|---|
| `PA_ANS_TL` | TL | 0 | 8 | 1 | 0 | `2F53D30B1FF26D0B8182675634FCBCE074F85222F4238617EA17255C165DFA22` |
| `PA_ANS_ML` | ML | 0 | 21 | 5 | 5 | `F07FB8FB1EF501A0BFED4F00CB6837644309E6E53E6DC6A4FD5AB016683D08A6` |

`PA_ANS_TL` stderr 13 B（除 VM 计时行外无输出）；`PA_ANS_ML` stderr **0 B（真 0 字节，MATLAB 侧无 VM 机制，不适用"除计时行外"的写法）**。

---

## 3. 体检派生单（**不混进 §1 的 6 条表**）

> 体检的**产物**不是体检的**对象**。混表就等于把"桶"当"分母"。

| 任务 ID | 与体检的关系 | 体检能给的事实（只登记，不给层级归属、不给方案） | 建议 |
|---|---|---|---|
| `TL-L5-SOLVER-ZEROARG-CALL-PATH`（blocked，depends_on `TL-L5-DEBUG-STRING-LEAK`） | 由本次体检的 §2.4 / §2.5 派生 | ①具名函数句柄经 `simulannealbnd`/`ga` **8 格全 exit=1**（`PA_NA1`…`PA_NB3`、`PA_TRY1`、`PA_TRY4`），而同句柄**直调正常**（`PA_TRY2` / `PA_TRY3`）⇒ 唯一差别是中间隔了求解器；②`PA_M6` 报 `minus:SizeMismatch`（dimension 1: 2 vs 3），**本单零判据**说明它与①是否同源 | **维持不动**（已由 Leader 建单承接）。若 Leader 想在单里加验收判据，可用上表 8 格 exit=1 与 `PA_M6` 的 177 B 字节作最小复现锚点。 |

**交叉归属声明**：`PA_M6` 与 `adversarial.rs` 的 `batch_optimizers_track_a_second_target` 报错同族这一交叉，**由 Leader 从 toolbox 原始字节比出**；toolbox 未复核、不背书（转引·来源：Leader 2026-12-08 21:30 台账口径）。

---

## 4. 本表未覆盖（**默认值 = 不知情，禁止默认判「仍成立」**）

| 任务 ID | 看板状态（本表读取时刻） | 为何未覆盖 | 若要覆盖，需要什么 |
|---|---|---|---|
| `TL-L5-RUN-PATH-STALE-SLOT` | completed | 不在本次 6 条受检单内，**零格** | 转引·来源：Leader 台账称"已被 12-07 20:18 改动修好"——**本表不判**，因为那是单说明，不是本表字节。要判需在受测 exe 上重建"成功赋值后语句失败"最小复现。 |
| `TL-L5-DEBUG-STRING-LEAK` | in_progress | 零格 | 需在受测 exe 上逐条重跑 11 条泄漏用例（find/real/pinv/pzmap/ode45/psfun）。**注意**：Leader 曾说"已被 12-07 改动修好"（转引·来源），但单仍在 in_progress ⇒ **本表不据此改判**。 |
| `TL-L5-DEBUG-LEAK-SIBLINGS` | blocked | 零格 | 需 4 条（bandwidth / ishermitian / issymmetric / symrcm）各一格。 |
| `TL-L7-SPFUN-ILLEGAL-ARG` | blocked | 零格 | 需 `spfun(1,sparse(2,2))` 一格 + `sparse` 正常对照一格。 |
| `TL-L5-FAILED-RUN-VARS-BINDING` | pending | 零格；且本次体检的采集器**只取 stdout/stderr/exit**，不查 MCP `vars` | 需 MCP 出口侧会话变量读取，**本表工具链覆盖不到**。 |
| `TL-OPTIMSET-IMPL-V2` | in_progress | 零格 | 需 `optimset` 55 字段保序 / 未知名报错各一格。 |
| `TL-L5-CASE-INSENSITIVE-NAME-RESOLUTION` | pending | 零格（本表受测物上可查，但未采） | 转引·来源：`docs/review/2026-12-08-warning-event-join.md` 的 `raw\S3.TL.out.bin`（148 B / `E6ED790A857EB708BB66879EEBD258BC9035D3E54E726AB77D317F92F1443D4B`）与 `probes\S3.m`（334 B / `282DB11B…471C`）显示 `addPath` / `ADDPATH` 均 Undefined；**属另一单产出，本表不判、不背书**。 |
| `TL-ADVERSARIAL-4REGRESSION-TRIAGE` | in_progress | 归因单，另一单在做，零格 | 等其定位结论；本表不预判"新红 = 缺陷"。 |
| `GAP-L8-MCP-WARNING-PREFIX` | in_progress | 登记单，零格 | 需 MCP 出口侧采集（CLI 口径采不到，转引·来源 `REPORT.md` §三 / warning-join §4 的采集面结论）。 |

**范围外声明**：`TL-FULL-FROZEN-RERUN`、`TL-FINAL-REGATE` 不是缺陷单，本表不列。但**若复跑 gate 的前置清单里仍写着"`TL-L5-EMPTYARG-SINGLEOUT` 未修"这类过期前提，请按本表 #4 更新**——否则会用已失效的前提去钉住 gate。

---

## 5. 已完成单的结论是否被本次体检推翻

**结论：本次体检没有推翻任何 completed 单的结论。** 理由（不是"没找到"，是逐条比对过）：

- `TL-L3-IMAG-JUXTAPOSITION` / `TL-L3-CELL-BRACKET-POSTFIX` / `TL-DISPLAY-ANS-BLOCK` 本就是 pending，无 completed 结论可比。
- `TL-L5-EMPTYARG-SINGLEOUT`、`TL-L5-NAME-SENSITIVE-RESULT`、`TL-MIR-ECHO-IMPL` 均为 blocked（非 completed）。
- 与这几条邻近的 completed 单（`TL-TRIAGE-SIMULANNEAL`、`TL-L5-ARGDEFAULT-TRAILING`、`TL-L5-RUN-PATH-STALE-SLOT`）**本次零格**，见 §4 ⇒ **本表对它们无判定权**。

---

## 6. 复现与自检

```bat
cd /d F:\软件开发\TensorLab

rem 单格原始字节（每格一组 .out.bin / .err.bin / .json；同名即 REFUSE OVERWRITE）
node tools\analysis\premise_audit_run.cjs --manifest tools\analysis\premise_audit_manifest.cjs

rem 48 格总表（机器生成，禁手抄）
node tools\analysis\premise_audit_aggregate.cjs

rem 本文件三元组
node tools\analysis\triplet.cjs docs\review\2026-12-08-premise-audit\BOARD-BACKFILL.md
```

自检（与 `REPORT.md` §2.0 同一套，逐格通过）：C1 无 UTF-16 BOM；C2 无 `0x00`；C3 偶数位无"全奇数位为 0x00"。

---

## 7. 风险与阻塞

1. **单点 exe**：全部判定绑 `2A1078CE…E9B61F`。换 exe 必须重登记三元组，**不得与本表数字混用**；尤其 `TL-L5-EMPTYARG-SINGLEOUT` 的"已失效"只能证明"在该 exe 上不复现"。
2. **"已失效"被误读成"已修复"**：本表 #4 最容易被这样读。**没有人验证过修复**——只是现象不见了。若要确认修复，得证明"改前 exe 必现、改后 exe 不现"的同口径对照，本表没有做。
3. **#3 的拆分口径是本表主张，不是原文主张**：原单标题把两个子前提绑在一起。若 Leader 认为"回显实施"必须在"单槽守卫"之后才能做，那是排期依赖问题，本表只提供"前提是否仍成立"的事实。
4. **#5 的"不可判"可能被压成"没问题"**：具名/目录轴取不到数值，**不代表结果相同**。改范围时必须把这一句带进新范围描述，否则下一代人会当"已排除"。
5. **`[VM n ms]` 是每轮变量** ⇒ 本表所有 stderr sha **不可跨运行直接比**，比较须 mask `^\[VM [0-9.]+ ms\]$`。
6. **本表未覆盖 9 条（§4）**，其中 `TL-L5-DEBUG-STRING-LEAK` / `TL-OPTIMSET-IMPL-V2` 是复跑 gate 的 blocker。**用本表回填看板时，不要把"未覆盖"读成"可放行"**——gate 的开合仍只看它们自己的单。

---

## 8. 结论

**GO-WITH-RISK** — 6 条受检单的前提状态已可逐格回溯（3 仍成立 / 1 混合 / 1 已失效 / 1 不可判，子判据 4+2+1=7），足以支撑 Leader 一次性回填看板（主要动作：`TL-L5-EMPTYARG-SINGLEOUT` 取消、`TL-MIR-ECHO-IMPL` 与 `TL-L5-NAME-SENSITIVE-RESULT` 改范围、其余维持）；风险是本表**只对一条 exe 负责**、且 §4 那 9 条**零覆盖**——回填后看板仍会存在"未覆盖单按旧前提排期"的残留，需靠各单 owner 自证，不能由本表替代。

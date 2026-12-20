# G6 验收合并表（34 值格 + 5 类型格；数字全部由脚本运行期派生）

> 用途：`G6-UNIFIED-RULE-DESIGN.md`（规则 R）+ `FOLD-BOUNDARY.md`（边界）落地后的**唯一验收口径**。
> **本文件不写任何人工统计数字**：总和、变化格数、相等格数、未覆盖格数、断言总数，一律由 `_derive_counts.ps1` 在运行期**计数/派生**并断言（Leader 2026-12-11 04:46 新规矩：`EXPECT_N` 类数字不得手写）。
> **值列不靠抄**：脚本会解析 `tl_exact0.out.txt` / `fold_probe.out.txt` / `ml_exact0.out.txt` / `ml_fold_probe.out.txt`，按本表 `ln` 列逐行核对 `BEFORE`（TL 实测）与 `ML`（ML 实测）——**两列都是机器核过的实测值，不是任何推演**。
> **行尾声明**：本 `.md` 与 `_derive_counts.ps1` 是 **LF**；`_derive_counts.out.txt` / `_derive_counts_negtest.out.txt` 由 PowerShell `*>` 重定向写出，是 **CRLF（28/28、9/9）**。同一证据包里两种行尾 —— **bytes 不同不代表内容不同**，比对内容请按「逐行去尾 CR」后比较。

## 1 落地前置 ①：`times.rs:713-727` 段基线（改前现采）

| 件 | BYTES | LF | CR | sha256 |
|---|---|---|---|---|
| `times.rs` 整文件（改前） | 68,067 | 1,686 | 0 | `E05AAD5FD578A058FEA29827D46EC9F324E75F631424590837E0D10593D5F51A` |
| `times.rs:713-727` 段（改前，含 `:723` 判据行与 `:726` 实数乘行） | **623** | 15 | 0 | **`AD8D0B3DA06AD47E86A96A718E6396B3F895E164230DDFE3290C5BBB112E8FA7`** |
| 该段落盘备份 `times_713_727_pre.txt` | 623 | 15 | 0 | `AD8D0B3DA06AD47E86A96A718E6396B3F895E164230DDFE3290C5BBB112E8FA7` |

段落首行 = `fn scalar_times_value(lhs: &Value, rhs: &Value) -> Option<Value> {`，末行 = `}`（行号按 1 起、区间为**闭区间** 713..727，取字节 `[start(713), start(728))`）。

**落地后的证明方式（不接受自陈）**：
1. 从新 `times.rs` 重截同一区间 → 与 `times_713_727_pre.txt` **逐字节比较，必须 EQUAL**；
2. 单独抽取新文件的 `:723` 行与 `:726` 行，与备份中对应两行逐字节比较，必须 EQUAL；
3. 若行号因编辑位移（`:946` 附近改动通常不位移上方），则改用「按文本定位 `fn scalar_times_value` 起至其后第 14 个换行」重截，并在报告中写明采用的是行号法还是文本定位法。
—— 三条任一不等 ⇒ **ABORT，不提交**。脚本第 4 段每次运行都执行第 1 条。

## 2 合并表（34 值格：P1–P12 + N1–N8 + R1 + F1–F13）

列含义：`BEFORE` = 冻结锚 `E223E4F4` 实测；`AFTER` = 规则 R 推演（**只是预期，永不充当真值**）；`ML` = R2026a 实测；`eq` = AFTER 与 ML 逐字相同；`chg` = BEFORE≠AFTER；`NC` = **未被本单覆盖**（既未变、也不等于 ML）；`ln` = 该格在对应 `.out` 文件中的行号（值列机器核对用）。

| ID | A | B | BEFORE | AFTER | ML | eq | chg | NC | ln |
|---|---|---|---|---|---|---|---|---|---|
| P1 | `(Inf,Inf)` | `(0,0)` | `(NaN,NaN)` | `(NaN,NaN)` | `(0,NaN)` | N | N | Y | 1 |
| P2 | `(NaN,0)` | `(Inf,Inf)` | `(NaN,NaN)` | `(NaN,NaN)` | `(NaN,NaN)` | Y | N | N | 2 |
| P3 | `(0,Inf)` | `(1,0)` | `(NaN,Inf)` | `(0,Inf)` | `(0,Inf)` | Y | Y | N | 3 |
| P4 | `(0,0)` | `(Inf,Inf)` | `(NaN,NaN)` | `(NaN,NaN)` | `(0,NaN)` | N | N | Y | 4 |
| P5 | `(0,Inf)` | `(0,1)` | `(-Inf,NaN)` | `(-Inf,0)` | `(-Inf,0)` | Y | Y | N | 5 |
| P6 | `(-Inf,0)` | `(0,1)` | `(NaN,-Inf)` | `(0,-Inf)` | `(0,-Inf)` | Y | Y | N | 6 |
| P7 | `(Inf,0)` | `(0,1)` | `(NaN,Inf)` | `(0,Inf)` | `(0,Inf)` | Y | Y | N | 7 |
| P8 | `(Inf,0)` | `(0,Inf)` | `(NaN,Inf)` | `(0,Inf)` | `(0,Inf)` | Y | Y | N | 8 |
| P9 | `(0,Inf)` | `(Inf,0)` | `(NaN,Inf)` | `(0,Inf)` | `(0,Inf)` | Y | Y | N | 9 |
| P10 | `(Inf,Inf)` | `(Inf,Inf)` | `(NaN,Inf)` | `(NaN,Inf)` | `(0,Inf)` | N | N | Y | 10 |
| P11 | `(0,0)` | `(0,0)` | `(0,0)` | `(0,0)` | `(0,0)` | Y | N | N | 11 |
| P12 | `(-Inf,0)` | `(0,Inf)` | `(NaN,-Inf)` | `(0,-Inf)` | `(0,-Inf)` | Y | Y | N | 12 |
| N1 | `(NaN,NaN)` | `(1,0)` | `(NaN,NaN)` | `(NaN,NaN)` | `(NaN,NaN)` | Y | N | N | 13 |
| N2 | `(NaN,Inf)` | `(0,1)` | `(NaN,NaN)` | `(NaN,NaN)` | `(NaN,NaN)` | Y | N | N | 14 |
| N3 | `(Inf,NaN)` | `(0,0)` | `(NaN,NaN)` | `(NaN,NaN)` | `(NaN,NaN)` | Y | N | N | 15 |
| N4 | `(1,Inf)` | `(0,0)` | `(NaN,NaN)` | `(NaN,NaN)` | `(NaN,NaN)` | Y | N | N | 16 |
| N5 | `(NaN,0)` | `(0,0)` | `(NaN,0)` | `(NaN,0)` | `(NaN,0)` | Y | N | N | 17 |
| N6 | `(0,0)` | `(NaN,NaN)` | `(NaN,NaN)` | `(NaN,NaN)` | `(NaN,NaN)` | Y | N | N | 18 |
| N7 | `(2,Inf)` | `(0,0)` | `(NaN,NaN)` | `(NaN,NaN)` | `(NaN,NaN)` | Y | N | N | 19 |
| N8 | `(Inf,0)` | `(Inf,0)` | `(Inf,0)` | `(Inf,0)` | `(Inf,0)` | Y | N | N | 20 |
| R1 | 实数控制 `Inf*0` | — | `NaN` | `NaN` | `NaN` | Y | N | N | 21 |
| F1 | `(Inf,0)` | `(Inf,1)` | `(Inf,NaN)` | `(Inf,Inf)` | `(Inf,Inf)` | Y | Y | N | 1 |
| F2 | `(Inf,1)` | `(Inf,0)` | `(Inf,NaN)` | `(Inf,Inf)` | `(Inf,Inf)` | Y | Y | N | 2 |
| F3 | `(NaN,0)` | `(2,0)` | `(NaN,0)` | `(NaN,0)` | `(NaN,0)` | Y | N | N | 3 |
| F4 | `(2,0)` | `(NaN,0)` | `(NaN,0)` | `(NaN,0)` | `(NaN,0)` | Y | N | N | 4 |
| F5 | `(Inf,0)` | `(0,0)` | `(NaN,0)` | `(NaN,0)` | `(NaN,0)` | Y | N | N | 5 |
| F6 | `(0,0)` | `(Inf,0)` | `(NaN,0)` | `(NaN,0)` | `(NaN,0)` | Y | N | N | 6 |
| F7 | `(Inf,0)` | `(2,0)` | `(Inf,0)` | `(Inf,0)` | `(Inf,0)` | Y | N | N | 7 |
| F8 | `(1,0)` | `(2,0)` | `(2,0)` | `(2,0)` | `(2,0)` | Y | N | N | 8 |
| F9 | `(3,4)` | `(Inf,0)` | `(Inf,Inf)` | `(Inf,Inf)` | `(Inf,Inf)` | Y | N | N | 9 |
| F10 | `(Inf,Inf)` | `(Inf,0)` | `(NaN,NaN)` | `(Inf,Inf)` | `(Inf,Inf)` | Y | Y | N | 10 |
| F11 | `(0,1)` | `(Inf,0)` | `(NaN,Inf)` | `(0,Inf)` | `(0,Inf)` | Y | Y | N | 11 |
| F12 | `(2,Inf)` | `(2,0)` | `(NaN,Inf)` | `(4,Inf)` | `(4,Inf)` | Y | Y | N | 12 |
| F13 | `(3,0)` | `(4,0)` | `(12,0)` | `(12,0)` | `(12,0)` | Y | N | N | 13 |

**`NC=Y` 三格（P1/P4/P10）读法**：`eq=N` 且 `chg=N`——**「不变」不等于「对」**；它们落在 `eq` 的补集里，本单明确不覆盖（属另一机制）。

## 3 T 段（5 格，类型检查，不进 34 值格）

| ID | 表达式 | TL | ML | eq | ln |
|---|---|---|---|---|---|
| T1 | `isreal(complex(1,0))` | `0` | `0` | Y | 14 |
| T2 | `isreal(complex(Inf,0))` | `0` | `0` | Y | 15 |
| T3 | `isreal(complex(NaN,0))` | `0` | `0` | Y | 16 |
| T4 | `class(complex(Inf,0))` | `double` | `double` | Y | 17 |
| T5 | `class(complex(Inf,1))` | `double` | `double` | Y | 18 |

## 4 恒等式（脚本运行期打印，本节不预先写数字）

**列名先定义清楚（`EQ` 一词已废弃，它有歧义）**：

> `EQ_ML` = 「`AFTER` 与 `ML` 逐字相同」；`UNCHANGED` = 「`BEFORE` 与 `AFTER` 相同」；`NC` = 「不等于 `ML`」。
> **`EQ_ML ⊃ CHANGED`；`CHANGED ⊂ EQ_ML` 的含义是「这 12 格既**变了**、又**现在对了**」；`NC` 是「不等于 `ML`」的 3 格；`EQ_ML + NC = ROWS`。**

```
ROWS             = TL(派生) + F(派生)          # 格数来自 .m 源唯一标签集
ASSERT_DECOMP    = VALUE_ROWS*5 + T_ROWS*2     # 值格 5 条：eq/chg/NC/TL_PROV/ML_PROV；T 格 2 条
GLOBAL_CHECKS    = 运行时实际执行的 Check 次数
TOTAL_ASSERTIONS = 运行时累计，末尾再断言等于上式
EQ_ML_SET        = CHANGED_AND_EQ_ML + UNCHANGED_AND_EQ_ML
ROWS_DECOMP      = EQ_ML + NC                 # 每行非 EQ_ML 即 NC，二者互补
CHANGED_SUBSET_OF_EQ_ML = true                # 关键：CHANGED 含于 EQ_ML，不是并列
REGRESSION       = CHANGED_AND_NOT_EQ_ML = 0
非空性            = 源标签集 > 0、表体行 > 0、四个 .out 的 sha256 互不相同
```

**读法（防误读）**：`EQ_ML` 与 `CHANGED` 是**包含关系**——每个变化格都必须同时是与 ML 相等格；34 行的划分只有一种 `EQ_ML + NC`。把两个数相加会重复计数，行数对不上时先查口径，不要先怀疑算错。

**非空性自查（今晚第三次同形错误的防线）**：分母为 0、或两侧指向同一文件时，任何相等比较都会恒真。本脚本对此有三道硬断言：`NONVACUOUS_SOURCE_LABELS`、`NONVACUOUS_TABLE`、`OUTFILES_NOT_SAME_OBJECT`（四个 `.out` 的 sha256 必须互不相同）；`_derive_counts_negtest.ps1` 用 4 个反例证明这三道断言**真的会响**（空表 / 两侧同物 / 全零世界 / 单值漂移），不是摆设。


## 5 ③ 覆盖与没覆盖（明写，不缩水）

**覆盖**：仅 **1×1 标量复数 × 复数**（`Value::Complex` / 1×1 `ComplexTensor`）在 `times.rs` 标量路径与四项公式路径上的 Inf/NaN 边界行为，34 值格 + 5 类型格；证据=冻结锚与 R2026a 双侧实测（脚本按 `ln` 逐行机核）。

**没覆盖（明写，不得缩成一句「张量未测」）**：

1. **多元素复数 × 复数（张量）没有实路径**：`times.rs:714-718` 对 `Tensor`/`ComplexTensor` 直接 `return None`，全部走 `:946` 公式 ⇒ **张量侧不存在「双方虚部为 0 就走实数乘」这一捷径**，标量侧成立的行为不能自动外推到张量。
2. **ML 侧张量边界完全未测**：本单两侧探针都是 1×1 标量，没有一格张量。ML 对多元素复数在 Inf/NaN 边界是否与标量同规则，**无任何实测证据**。
3. `single`/F32 复数路径未测（`multiply_complex_f32:949-951` 与本单结论无实测对应）。
4. `mtimes`（矩阵乘）路径未测；稀疏复数未测；GPU/加速路径未测。
5. `P1`/`P4`/`P10` 的 ML 行为属**另一机制**（`×(0,0)` 特例与 `Inf−Inf` 处理），本单不覆盖、不猜。

## 6 ② `F11`/`F12` 的验收方式（不许用规则验规则）

- `F11`：`(0,1)*(Inf,0)`，`F12`：`(2,Inf)*(2,0)`。
- 落地后必须各自给 **`TL_AFTER`（新 exe 实测）/ `ML`（`ml_fold_probe.out.txt` 第 11/12 行实测）/ 逐位相等与否**；
- **`AFTER`（R 推演）不得充当 ML 真值**；本表 `AFTER` 列只是预期，验收看新 exe 实测值与 ML 实测值的比较；
- 同理 `F1`（第 1 行）、`F2`（第 2 行）、`F10`（第 10 行）三格「此前从未测过、现由错变对」的判定，**全部只以 `ml_fold_probe.out.txt` 实测行为准**。

## 7 ④ 说明

本表取代前两份文档里的分散表格：`G6-UNIFIED-RULE-DESIGN.md` §4（20 格）与 `FOLD-BOUNDARY.md` §3（13 格 + 5 类型检查）在本表合并，**一格一行、不按组汇总**。前两份文档保留作为推导与机制证据，验收一律以本表 + 脚本输出为准。

## 8 三元组沿革与作废标注（旧句保留，不删）

> **本文件不记录自身 sha**（活文件自指无解）；本文件当前版本的 bytes/sha256 **以外部现采为准**（Leader 2026-12-11 05:00:33 现采已核准）。下列每一组都是**历史版本**的指纹，**均已作废、不许复活**。

**第 1 组（2026-12-11 04:53 报出，作废）**
`G6-ACCEPTANCE-TABLE.md` 9,150 B / LF 112 / `6CD9AF6B4BFB46D82E60B37E852CF32160654C4B723C98BB9F0A96157F30A779`；`_derive_counts.ps1` 9,678 B / LF 207 / `195C1D823069978BD25AC95C80F4FE6E315795FAC99DB21CF7134165B131EB31`；`_derive_counts.out.txt` 2,794 B / LF 28 / CR 28 / `40C24FB8E4F030ED4325EDB48920C967A1B87C8949AB906F6FDE523A38C33D91`。
**SUPERSEDED-BY:** 第 2 组。作废原因：报出后我又改了 `.ps1`（加 `param([switch]$SkipSegment)` 等），**脚本与输出不再同源**，该份 `VERDICT=PASS` 无效。

**第 2 组（2026-12-11 04:54:27 被外部采到，属改动中间态，作废）**
`_derive_counts.ps1` 9,706 B / LF 208 / `44D7C007…`（仅比第 1 组多一行 `param([switch]$SkipSegment)`：28 字符 = 28 B + 1 LF）。
**SUPERSEDED-BY:** 第 3 组。作废原因：中间态，非终版。

**第 3 组（2026-12-11 04:59–05:00，当前有效；见本节开头的外部现采说明）**
`_derive_counts.ps1` 11,699 B / LF 239 / `0A649304B0D14D6433349E8D8C4B27BA1057B1AB61603BF15BBC4888D1DACDDB`；`_derive_counts.out.txt` 3,878 B / LF 38 / CR 38 / `A9FF59563793BFE6A86E6CC1A57B7C45BA4CA6F3A6E1CD27653451CC1873D803`；`_derive_counts_negtest.ps1` 3,949 B / LF 75 / `15CBFB9FAAC3060EA97F6B450AB8360170E4531F4740040F93CBD063034E31C6`；`_derive_counts_negtest.out.txt` 2,406 B / LF 7 / CR 7 / `2ABA6645552724798F2F8CE830FFB0E1A0507BB79F32932960FB5A47DF8D798B`。

## 9 两份 PASS 各自量什么、量不到什么（防误用）

- **`_derive_counts.out.txt` 的 `VERDICT=PASS`**：只证 **200 条断言全部成立**——格数派生与表体一致、`BEFORE`/`ML` 与四份实测 `.out` 逐行相符、`eq`/`chg`/`NC` 令牌重算一致、五条恒等式成立、`:713-727` 段未动、断言总数恒等。**它不证 G6 规则 R 为真或合理**：R 是设计假设，`EQ_ML=31` 只是「推演值与 ML 实测逐格一致」的观测统计，不构成对规则的证明（P1/P4/P10 正是该规则的 3 个反例，故 `NC=3`）。
- **`_derive_counts_negtest.out.txt` 的 `NEGTEST_VERDICT=PASS`**：只证 **三道非空性守卫会响、且 C0 对照组不误杀**（空表 / 两侧同物 / 全零世界 / 单值漂移四条反例各指一名守卫）。**它不证守卫该不该响**（阈值与口径本身是否合适），**更不能当验收合格证明**——合格与否只看 `_derive_counts.out.txt`。


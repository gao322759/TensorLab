# 步骤 2 · 白名单定稿 **V2**（交 Leader 核；核过才动码）

- 生成：2026-12-10 07:1x，runtime-lead。**V1（`WHITELIST-FINAL-TABLE.md`）作废**——缺 Leader 07:12 要求的第 1/2/3/4 项（identifier 形态逐点、A5/A6 分行、改前原文 + R1 行号），只有 V2 是本单施工面。
- 依据件：`WHITELIST-19.md` v2（判据句来源，一字不改）+ `CONSTRUCTION-ORDER-CHAR.md` r5（v14）+ `RECONCILE.md` + `BASELINE-DOOR-CLOSED.md`(R1) + `…-R2.md`
- 取向与身份：**A ＝ 19 个独立 descriptor ＋ 门控默认保持关门**；标签固定「**Leader 调度决定（用户未裁，可随时推翻）**」。
- **禁令在场**：本表**不出现 `RunMat:error` 作任何判据**（泛 id：只靠它判的格一律判「不可判」）。

---

## 1 19 点逐行主表

列义：`现有 identifier 形态`＝**改前、门关态、冻结副本实测**的原文（不推断）；`R1行`＝`TL_door_closed_baseline_chk_door_closed_baseline.stdout.bin`（1,483 B / `E787A5554013DE5AB16360612B076DD5E603F5647748B1F2B3386230135A8FA8`）行号；不可达格的原文来自 `TL_g0a_reach_chk_reach_g0a.stdout.bin`（1,395 B / `1DD57C41E232D486CE3F2D1A620CF229E34E186A0D77B5DF1C6B892D5D28743E`）。

### 1.1 可达并本批（P1-A 九格 + P1-B 两格，逐行不合并）

| # | 点名 | 文件:行 | 现有 identifier 形态 | 本批 | 改前门关态原文（逐格） | R1行 |
|---|---|---|---|---|---|---|
| 1 | `corr` | `stats\summary\corr.rs:383` | **双前缀** `RunMat:corr:InvalidArgument` | P1-A | `MSG=corr: corr: unsupported input type char; expected numeric or logical values` | L1 |
| 2 | `histcounts` | `stats\hist\histcounts.rs:1155` | **裸名（无命名空间、无外层前缀）** `histcounts` | P1-A | `MSG=unsupported input type char; expected numeric or logical values` | L2 |
| 3 | `tsne` | `stats\ml\tsne.rs:514` | **双前缀** `RunMat:tsne:InvalidArgument` | P1-A | `MSG=tsne: tsne: unsupported input type char; expected numeric or logical values` | L3 |
| 4 | `boxplot` | `stats\summary\boxplot.rs:1195` | **双前缀** `RunMat:boxplot:InvalidArgument` | P1-A | `MSG=boxplot: boxplot: unsupported input type char; expected numeric or logical values` | L4 |
| 5 | `filter2`（图像位） | `image\filters\filter2.rs:383` | **双前缀 + 附加子句 `invalid input:`** `RunMat:filter2:InvalidInput` | P1-A | `MSG=filter2: invalid input: filter2: unsupported input type char; expected numeric or logical values` | **L5** |
| 6 | `filter2`（核位） | `image\filters\filter2.rs:385` | **双前缀 + 附加子句 `invalid input:`** `RunMat:filter2:InvalidInput` | P1-A | `MSG=filter2: invalid input: filter2: unsupported input type char; expected numeric or logical values` | **L6**（**与 L5 逐字相同 ⇒ 无区分力，两行必须并存，不得合并**） |
| 7 | `histogram2`（X 位） | `plotting\ops\histogram2.rs:667` | **双前缀 + 附加子句 `cannot retain X data:`** `RunMat:histogram2:InvalidArgument` | P1-A | `MSG=histogram2: cannot retain X data: histogram2: unsupported input type char; expected numeric or logical values` | L7 |
| 8 | `histogram2`（Y 位） | `plotting\ops\histogram2.rs:676` | **双前缀 + 附加子句 `cannot retain Y data:`** `RunMat:histogram2:InvalidArgument` | P1-A | `MSG=histogram2: cannot retain Y data: histogram2: unsupported input type char; expected numeric or logical values` | L8 |
| 9 | `sub2ind` | `array\indexing\sub2ind.rs:254` | **单前缀（真报错、有 identifier 可验）** `RunMat:sub2ind:InvalidInput` | P1-A | `MSG=sub2ind: unsupported input type char; expected numeric or logical values` | L9 |
| 10 | `qqplot` | `stats\summary\qqplot.rs:375` | **双前缀** `RunMat:qqplot:InvalidArgument` | P1-B | `MSG=qqplot: qqplot: unsupported input type char; expected numeric or logical values` | L10 |
| 11 | `mvnrnd` | `stats\random\mvnrnd.rs:419` | **双前缀** `RunMat:mvnrnd:InvalidArgument` | P1-B | `MSG=mvnrnd: mvnrnd: unsupported input type char; expected numeric or logical values` | L11 |

**形态计数（分母带定义，分子逐名）**：分母 11 ＝ 上表 11 行。
- 纯双前缀 5：`corr`(#1)、`tsne`(#3)、`boxplot`(#4)、`qqplot`(#10)、`mvnrnd`(#11)
- 双前缀 + `invalid input:` 2：`filter2` 图像位(#5)、`filter2` 核位(#6)
- 双前缀 + `cannot retain X|Y data:` 2：`histogram2` X 位(#7)、Y 位(#8)
- 裸名/无前缀 1：`histcounts`(#2)
- 单前缀 1：`sub2ind`(#9)
⇒ 5+2+2+1+1 = **11**，闭合。**「统一写成双前缀」禁止**。

### 1.2 不可达 / 未实测 / 剔除 / 单列（逐点，均判「不可判」，不记通过也不记失败）

| # | 点名 | 文件:行 | 现有 identifier 形态（实测原文） | 本批 | 判定 |
|---|---|---|---|---|---|
| 12 | `mnrfit` | `stats\ml\mnrfit.rs:1111` | `RunMat:mnrfit:InvalidArgument` / `MSG=mnrfit: X must be numeric`（g0a **L4** P04） | 待重探 | **不可达**：错误在类型检查层先抛，未到转换点 ⇒ 判不可判 |
| 13 | `ind2sub` | `array\indexing\ind2sub.rs:226` | `RunMat:CellIndexType` / `MSG=Unsupported cell index type`（g0a **L6** P06） | 待重探 | **不可达**：未到转换点 ⇒ 判不可判 |
| 14 | `ismembertol` | `array\sorting_sets\ismembertol.rs:494` | `RunMat:ismembertol:InvalidInput` / `MSG=ismembertol: inputs must be real full numeric arrays`（g0a **L7** P07） | 待重探 | **不可达**：上游校验先拒 ⇒ 判不可判 |
| 15 | `ismembertol`（第 2 入口） | `array\sorting_sets\ismembertol.rs:496` | 同 #14（同族报错，未分格） | 待重探 | **不可达**（同文件第二入口，未单独取格） |
| 16 | `outliers` | `stats\summary\outliers.rs:1605` | `RunMat:UndefinedFunction`（冻结副本函数不存在） | **剔除（留行）** | 源码有 `outliers.rs` 但**未接线**；留行标注 + 另立缺口交 platform 定号，**不静默删除** |
| 17 | `distributions` | `stats\summary\distributions.rs:746` | **本批无实测格** | P1-B | **未实测**（交付不得写成已验） |
| 18 | `fitdist` | `stats\summary\fitdist.rs:1350` | **本批无实测格**；已知门关态报常量 `"<name>: expected numeric input"` | **P2 单列** | 未实测 + 须单独立格，见 §3 风险 1 |
| 19 | `distribution_random`（`unifrnd`） | `stats\random\distribution_random.rs:195` | `RunMat:unifrnd:InvalidArgument` / `MSG=unifrnd: expected scalar parameter, got CharArray(CharArray { data: ['a'], shape: [1, 1], rows: 1, cols: 1 })`（g0a2 **L3** Q3） | **单列不并入本批** | **Debug 串泄漏**，与 K65 同族不同位置；首轮单实参探针是**我的探针缺陷** |

**19 点计数（分母定义 + 分子清单）**：分母 19 ＝ 本表行数。
- 可达并本批 11（A1–A9 九格 + B1/B2 两格）= #1–#11
- 不可达 4 = #12 mnrfit、#13 ind2sub、#14 ismembertol:494、#15 ismembertol:496
- 剔除留行 1 = #16 outliers
- 未实测 3 = #17 distributions、#18 fitdist、#19 distribution_random（#19 另属单列）
⇒ 11+4+1+3 = **19**，闭合。
**另有 1 处 `sub2ind` 旧形态**（不在 19 点内）登记「不可达·待重探」。

## 2 被排除的点（5 个，本单不改；两种性质不得混为一谈）

| 点 | 处置 | 性质 | 一句可核理由 |
|---|---|---|---|
| `stats\ml\classification_linear.rs:1549` | EXCLUDE_V3 | **判据不足 = UNKNOWN（尚无结论）** | 调用者 `:634`(X)、`:754`(table 预测列)；表格列**可能合法地是文本标签列**，放开 char 会静默强转数值；仓库内无该格 MATLAB 真值 ⇒ 只能判「判不了」 |
| `stats\ml\classification_linear.rs:1561` | EXCLUDE_V3 | **判据不足 = UNKNOWN** | 同一悬案第二入口（`:1526`、`:1534`）；**两格必须同时翻案或同时不动** |
| `array\shape\cat.rs:841` | UNREACHABLE | **证实不相关（代码级结论）** | `:786` 对 char 返回 `CatCategory::Char`，`:663` 分派给 `cat_char_arrays` ⇒ `:841`(`cat_numeric_tensors`) 拿不到 char |
| `array\shape\cat.rs:1040` | UNREACHABLE | **证实不相关** | 同上，属非 `Char` 类别臂 |
| `array\shape\cat.rs:1424` | UNREACHABLE | **证实不相关** | 显式前置门 `:1414` `if !matches!(category, CatCategory::Numeric) { return Err(…) }`，char 连函数体都进不去 |

**纪律**：`classlin` 两格不得写成「判不了」以外的表述；`cat` 三点**不得**被读成「有真值就能翻」——不相关来自**类别分派结构**；任一项翻案须**回 Leader 裁决**，不得实施者就地改。
**反面后果（写死）**：往 `cat` 数值入口塞 `CharArray` 会让 `cat(2,'ab','cd')` 从 `'abcd'` 变 `[97 98 99 100]`——**不是修 bug，是造 bug**。

## 3 top5 风险点逐点结论

| 序 | 风险点 | 结论（逐点，不外推） |
|---|---|---|
| 1 | `fitdist.rs:1350` / `:1351` `map_err(\|_\| …)` | **「改共享入口即全局生效」在此点不成立**：`:1351` 整体丢弃入口错误，只留常量文案 ⇒ 两态 message 比对天然通过、会造**假修复**。必须**独立格**验证：非法入参上确认吐**入口新文案**而非 `expected numeric input`；**不得**用「入口已改」代替。 |
| 2 | `qqplot.rs:375` / `:377-380` | `integer_storage()` 重建分支：char 落 **F64** ⇒ 条件为假 ⇒ 不重建；若误落整型则会重建并可能改写数据 ⇒ F64 是硬约束。 |
| 3 | `mvnrnd.rs:419` / `:421` + `:425-428` | 整型精确性校验：char 落 F64 ⇒ `is_none()` 早退跳过；落整型则被校验并**可能新增报错**。 |
| 4 | `distributions.rs:746` / `:748` | `integer_tensor_to_f64` 走 `tensor.rs:234` `is_none()` 早退 ⇒ 对 char(F64) **零改变**；但**本轮无实测格**，交付须标未实测。 |
| 5 | `corr.rs:383` / `:315` `keyword_of` 守卫 | `:315` 自带 `if keyword_of(first).is_none() { right = value_to_tensor(first.clone()) }` ⇒ 名字在 `keyword_of` 处被拦住、不进转换；该点放开 char 不会把选项名当数据吃进来。 |

## 4 三条硬约束

1. **F64 存储**：`CharArray → Tensor` 必须落 F64（码值 `as f64`），**禁整型 storage**；依据 `tensor.rs:234` / `qqplot.rs:377` / `mvnrnd.rs:426` 三处前置分支。边界：**只约束新入口**，既有 `Value::Int` → 整型路径不变。
2. **同一点不得双走**：改后该行不得同时保留旧入口；逐点核 `rg -n "value_into_tensor(_for|_to)?\(" <file>`。
3. **验收面**：A1–A9 + B1/B2 共 11 格；门关态逐字基准 = `BASELINE-DOOR-CLOSED.md`(R1) + `…-R2.md`（**必须配对引用**）；判据三项 = 抛出↔不抛 / identifier 全串 / message 全串。**不得声称「char 已可用」**。

## 5 请 Leader 核的四点（核过我才动码）

1. 19 行逐点是否齐、点名/行号/批次是否与你手上一致；
2. identifier 形态按**各自三态**（双前缀 5 ／ +`invalid input:` 2 ／ +`retain X|Y data:` 2 ／ 裸名 1 ／ 单前缀 1）是否为你要的分档；
3. A5/A6 已分行且原文逐字相同、注明「不得合并」——是否够；
4. 排除 5 点性质分档、top5 风险结论、`outliers` 剔除留行与 `distribution_random` 单列是否维持。

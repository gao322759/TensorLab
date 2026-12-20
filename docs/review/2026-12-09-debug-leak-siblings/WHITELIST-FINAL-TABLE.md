# 步骤 2 · 白名单定稿（交 Leader 核；核过才动码）

- 生成：2026-12-10 07:1x，runtime-lead
- 依据件：`WHITELIST-19.md`（v2，施工输入）+ `CONSTRUCTION-ORDER-CHAR.md`（v14 / r5）+ `RECONCILE.md` + `BASELINE-DOOR-CLOSED.md`(R1) / `…-R2.md`
- 取向与身份：**A ＝ 19 个独立 descriptor ＋ 门控默认保持关门**；标签固定为「**Leader 调度决定（用户未裁，可随时推翻）**」。
- 本文件**只登记施工面与判据**，不改任何判据、不改用例、不改期望；判据句一律引自 `WHITELIST-19.md`（一字不改）。

---

## 1 19 点主表（改动点 / 批次 / 可达性 / 验收格）

类：`INLINE` = 直接改该内联调用点；`WRAPPER` = 改包装器内部委托调用（调用方不动）。
「现状 → 目标」：现状调用一律为 `value_into_tensor_for` / `value_to_tensor`（旧入口，拒 `CharArray`）；目标为新入口（受门控接受 `CharArray`，**产 F64 存储**）。
可达性：`A#`/`B#` = 已在冻结副本上实测可达并有验收格；`不可达` = 实测走不到；`未实测` = 未取到格，**不得当已验**。

| # | 转换点 | 类 | 批次 | 可达性 | 附加分支对 char 是否 no-op |
|---|---|---|---|---|---|
| 1 | `stats\ml\tsne.rs:514` | INLINE | P1-A | A3 实测可达 | 无附加分支 |
| 2 | `stats\hist\histcounts.rs:1155` | INLINE | P1-A | A2 实测可达（**裸名 identifier、无前缀**） | 无附加分支 |
| 3 | `stats\ml\mnrfit.rs:1111` | INLINE | 待重探 | **不可达**（实测报 `X must be numeric`，未到转换点） | — |
| 4 | `stats\summary\boxplot.rs:1195` | INLINE | P1-A | A4 实测可达 | 无附加分支 |
| 5 | `stats\summary\outliers.rs:1605` | INLINE | **剔除** | 冻结副本报 `RunMat:UndefinedFunction` | 源码有 `outliers.rs` 但**未接线**；留行标注，另立缺口交 platform 定号 |
| 6 | `array\indexing\ind2sub.rs:226` | INLINE | 待重探 | **不可达**（实测报 `RunMat:CellIndexType`） | — |
| 7 | `array\indexing\sub2ind.rs:254` | INLINE | P1-A | A9 实测可达（**单前缀**、有 identifier 可验） | 无附加分支 |
| 8 | `array\sorting_sets\ismembertol.rs:494` | INLINE | 待重探 | **不可达**（实测报 `inputs must be real full numeric arrays`） | — |
| 9 | `array\sorting_sets\ismembertol.rs:496` | INLINE | 待重探 | **不可达**（同文件第二入口） | — |
| 10 | `image\filters\filter2.rs:383` | INLINE | P1-A | A5 实测可达（图像位） | 无附加分支 |
| 11 | `image\filters\filter2.rs:385` | INLINE | P1-A | A6 实测可达（核位） | 无附加分支；**A5/A6 输出逐字相同 ⇒ 无区分力，必须各用各格** |
| 12 | `plotting\ops\histogram2.rs:667` | INLINE | P1-A | A7 实测可达（X 位） | 转换位于 `_ =>` 兜底臂，语义「已确定是 X 数据、只需 host 化」 |
| 13 | `plotting\ops\histogram2.rs:676` | INLINE | P1-A | A8 实测可达（Y 位） | 同上（Y 数据） |
| 14 | `stats\summary\distributions.rs:746` | WRAPPER | P1-B | **未实测**（本轮基线未取该格） | `:748` `integer_tensor_to_f64` → 走 `tensor.rs:234` `is_none()` 早退 ⇒ char(F64) 零改变 |
| 15 | `stats\summary\fitdist.rs:1350` | WRAPPER | **P2 单列** | 未实测（须单独立格） | `:1351` `map_err(|_| …)` **吞掉入口错误**；`:1352` 另有 `integer_tensor_to_f64` |
| 16 | `stats\summary\qqplot.rs:375` | WRAPPER | P1-B | B1 实测可达 | `:377-380` `integer_storage()` 重建；char 落 F64 ⇒ 条件为假 ⇒ 不重建 |
| 17 | `stats\random\mvnrnd.rs:419` | WRAPPER | P1-B | B2 实测可达 | `:421` + `:425-428` 整型精确性校验；char 落 F64 ⇒ `is_none()` 早退 |
| 18 | `stats\summary\corr.rs:383` | WRAPPER | P1-A | A1 实测可达 | 无附加分支；`:315` `keyword_of` 守卫挡住「名字样」实参 |
| 19 | `stats\random\distribution_random.rs:195` | WRAPPER | **单列不并入本批** | 实测泄漏 Debug 串（`unifrnd`） | 与 K65 同族不同位置；**首轮单实参探针是我的探针缺陷** |

**计数（带定义）**：分母 19 = 本表行数；其中 可达 9（#1 #2 #4 #7 #10 #11 #12 #13 #18，对应 A1–A9）、不可达 4（#3 #6 #8 #9）、剔除 1（#5）、P1-B 未实测 3（#14 #16 #17 中 #16/#17 有 B1/B2 格、#14 无格）、P2 单列 1（#15）、不并入本批 1（#19）。
⇒ 9+4+1+3+1+1 = **19**，闭合。
另有 **1 处 `sub2ind` 旧形态**（不在 19 点内）登记为「不可达·待重探」。

## 2 被排除的点（5 个，本单**不改**；两种性质不得混为一谈）

| 点 | 处置 | 性质 | 一句可核理由 |
|---|---|---|---|
| `stats\ml\classification_linear.rs:1549` | EXCLUDE_V3 | **判据不足 = UNKNOWN（尚无结论）** | 调用者 `:634`(X)、`:754`(table 预测列)；表格列**可能合法地是文本标签列**，放开 char 会静默强转成数值；仓库内无该格 MATLAB 真值 ⇒ 只能判「判不了」 |
| `stats\ml\classification_linear.rs:1561` | EXCLUDE_V3 | **判据不足 = UNKNOWN** | 同一悬案第二入口（`:1526` 表格原始预测列、`:1534` X）；**两格必须同时翻案或同时不动** |
| `array\shape\cat.rs:841` | UNREACHABLE | **证实不相关（已有代码级结论）** | `:786` 分类器对 char 返回 `CatCategory::Char`，`:663` 分派给 `cat_char_arrays` ⇒ `:841`(`cat_numeric_tensors`) 在分派这一步就拿不到 char |
| `array\shape\cat.rs:1040` | UNREACHABLE | **证实不相关** | 同上，`:1040`(`cat_complex_arrays`) 属非 `Char` 类别臂 |
| `array\shape\cat.rs:1424` | UNREACHABLE | **证实不相关** | 另有显式前置门 `:1414` `if !matches!(category, CatCategory::Numeric) { return Err(…) }`，char 连函数体都进不去 |

**纪律**：`classlin` 两格不得写成「不可判」以外的表述；`cat` 三点**不得**被读成「以后有真值就能翻」——其不相关来自类别分派结构；任何一项要翻案必须**回到 Leader 重新裁决**，不得实施者就地改。
**反面后果（写死）**：往 `cat` 数值入口塞 `CharArray` 会让 `cat(2,'ab','cd')` 从 `'abcd'` 变成 `[97 98 99 100]`——**不是修 bug，是造 bug**。

## 3 top5 风险点逐点结论

| 序 | 风险点 | 结论（逐点，不外推） |
|---|---|---|
| 1 | `fitdist.rs:1350` / `:1351` `map_err(|_| …)` | **「改共享入口即全局生效」在该点不成立**。门关态该点报常量 `"<name>: expected numeric input"`，与入口怎么改无关 ⇒ 两态 message 比对天然通过，会造成**假修复**。必须**独立断言**：非法入参格上确认它吐**入口新文案**而非 `expected numeric input`。**不得**用「入口已改」代替该点验证。 |
| 2 | `qqplot.rs:375` / `:377-380` | `integer_storage()` 重建分支：**char 落 F64 ⇒ 条件为假 ⇒ 不重建**。若实现误落整型 storage，该分支会重建并可能改写数据 ⇒ F64 是硬约束，不是风格选择。 |
| 3 | `mvnrnd.rs:419` / `:421` + `:425-428` | 整型精确性校验：char 落 F64 ⇒ `is_none()` 早退、跳过校验；落整型则会被校验并**可能新增报错**。同为 F64 硬约束的一处推导源。 |
| 4 | `distributions.rs:746` / `:748` | `integer_tensor_to_f64` 走 `tensor.rs:234` `is_none()` 早退 ⇒ 对 char(F64) **零改变**。但该点**本轮无实测格**（未实测），交付时不得写成已验。 |
| 5 | `corr.rs:383` / `:315` `keyword_of` 守卫 | 唯一可能拿到「名字样」实参的调用点 `:315` 自带守卫：`if keyword_of(first).is_none() { right = value_to_tensor(first.clone()) }` ⇒ 名字在 `keyword_of` 处被拦住，**不进转换**。⇒ 该点放开 char 不会顺带把选项名当数据吃进来。 |

## 4 三条硬约束（与本表同批生效）

1. **F64 存储**：`CharArray → Tensor` 必须落 F64（码值 `as f64`），**禁整型 storage**；依据 = `tensor.rs:234` / `qqplot.rs:377` / `mvnrnd.rs:426` 三处 `integer_storage()` 前置分支。边界写死：**只约束新入口**，既有 `Value::Int` → 整型路径不变。
2. **同一点不得双走**：改动后该行不得同时保留旧入口调用；逐点核对 `rg -n "value_into_tensor(_for|_to)?\(" <file>`。
3. **验收面**：A1–A9 九格 + P1-B 的 B1/B2 两格；门关态逐字比对基准 = `BASELINE-DOOR-CLOSED.md`(R1) + `…-R2.md`（**必须配对引用**）。**不得声称「char 已可用」**。

## 5 请 Leader 核的点（核过我才动码）

1. 19 点主表行数、批次归属、可达性标注（9/4/1/3/1/1 是否与你手上一致）；
2. 排除 5 点的性质分档（3 证实不相关 / 2 判据不足）与「翻案须回 Leader」；
3. top5 风险点结论是否可作为施工尺子；
4. `outliers:1605` 的处置（剔除留行 + 另立缺口）与 `distribution_random:195`（单列不并入）是否维持。

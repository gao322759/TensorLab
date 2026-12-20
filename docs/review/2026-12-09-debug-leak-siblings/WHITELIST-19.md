# CHAR 单 · 19 点白名单（终版 · 唯一权威）

生成：2026-12-09 21:15–21:35（UTC+8） · 作者：numeric-core-lead · **只读取证，源码零改动**
适用单：`TL-L2-CHAR-IMPLICIT-CONV-FIX`
上游件（只读不改）：`.tmp\k13\char-datflow-20261209-2110.md`（r1）/ `…-r2-20261209-2125.md`（r2）/ `…-r3-20261209-2145.md`（r3）
逐点判定原始表：`.tmp\k13\char-datflow-20261209-2110.tsv`（42 行 × 10 列表格）

---

## 0 这份文件是什么

**本文件是 19 点白名单的唯一权威版本。** 任何人（含 runtime-lead、toolbox-lead、platform-eng-lead）执行本单时以本文件为准；不得另立一版、不得以消息正文或 `.tmp\k13` 下的中间稿代替本件。

- 本件给出的是**施工面**（哪些点改、每点凭什么改、改到什么程度为止），**不是**修复后的验收结论。
- 修复后的改前/改后实跑、两态门控对照、三元组，一律另出报告，不写进本件（本件 append-only 之外的部分由报告承载）。
- 判据句**一字不许改**（Leader 既定：加尺子由 Leader 批，改尺子必须用户本人批）。若发现判据句有错，走「报错→裁决→新件」，不得就地改写。

---

## 1 范围口径（先读这一节，否则数字必被误用）

| 量 | 值 | 口径 |
|---|---|---|
| 本轮数据流核过的调用点 | **42** | r1 TSV 的 42 行，逐行人工读调用方得出 |
| 白名单转换点 | **19** | 表里 19 行：13 个内联点 + 6 个包装内部委托点 |
| 19 点覆盖的已核调用点 | **37** | = 42 − 5 个排除项 |
| 排除项 | **5**（**3 项是结论 + 2 项是悬案**，性质不同，见 §4） | `classlin:1549/:1561`（`判据不足 = UNKNOWN`）+ `cat:841/:1040/:1424`（`证实不相关`） |
| 19 点覆盖的**调用者**（全枚举） | **35 + 见 §3.2** | 6 个包装点的调用者 7+9+6+3+3+7 = 35，全部枚举、无余项；13 个内联点的调用者见各点「调用者」列 |

**结论性口径（必须原样引用）**：

> **`19` 是「转换点数」，不是「最终影响面」。**
> 最终影响面 = 「转换点」×「其调用者的全枚举集」。本文件给的就是这 19 个转换点及其全部调用者；
> 任何把 19 当成「有 19 处需要修补」或「只有 19 个调用点受影响」的表述都是口径错误。

**与 runtime 权威表的并存关系**：全树共享入口调用面以 runtime 的 `RECONCILE.md` 为准（**501 行 = 425 SHARED + 76 本地副本**）。本件的 42/19/37 是**数据流核过的子集**，两者并存、互不替代、不得互相换算。本件另有 4 个**完全旁路文件**（`bandwidth:326` / `ishermitian:542` / `issymmetric:542` / `symrcm:188` 各自定义 `fn value_into_tensor_for`、根本不调共享入口）**不在 19 点内**——它们不在本单施工面，属「只改共享入口不够」的独立证据，另单处理，本单不碰。

---

## 2 新入口契约（实施前必须先满足）

### 2.1 门控

新分支**必须**与现网 32 个 `*CharacterInputExtension` builtin 走**同一 compatibility 门控**（形态：`crate::compatibility::ensure_builtin_extension_enabled(&<X>_EXTENSION, …)`）。
**不得**为对齐 MATLAB 顺手翻转既有默认行为。**默认值是否翻转 = 用户批事项**，Leader 与实施者均无权自行决定。

### 2.2 实施形态（建议，命名待 Leader 批）

新增入口 `value_into_tensor_numeric` / `value_into_tensor_numeric_for` / `value_into_tensor_numeric_to`，与旧三个入口（`common\tensor.rs:251-265`）相邻放置，注释固定一句：

> 旧入口 = 拒 `CharArray`；新入口 = 受门控接受 `CharArray`。

**命名自证**是硬要求：让人只看调用点就能分辨走的是旧路径还是新路径。

### 2.3 「同一点不得双走」

同一转换点在改动后**不得同时保留旧入口调用**。逐点核对方式（可直接执行）：

```
rg -n "value_into_tensor(_for|_to)?\(" <file>   # 该行号上必须已不是旧入口
```

### 2.4 F64 硬约束（三条行号推导，不是经验）

| # | 分支位置 | 前置条件原文 | 对 char 的后果 |
|---|---|---|---|
| 1 | `runmat-runtime\src\builtins\common\tensor.rs:234` | `if tensor.integer_storage().is_none() { return Ok(tensor); }` | char 落 **f64** ⇒ 早退、原样返回（若落整型，则被改写） |
| 2 | `runmat-runtime\src\builtins\stats\summary\qqplot.rs:377` | `if tensor.integer_storage().is_some() { …重建… }` | char 落 **f64** ⇒ 条件为假、不重建（若落整型，则被重建） |
| 3 | `runmat-runtime\src\builtins\stats\random\mvnrnd.rs:426` | `if tensor.integer_storage().is_none() { return Ok(()); }` | char 落 **f64** ⇒ 早退、跳过整型精确性校验（若落整型，则被校验并可能报错） |

⇒ 三处联合推出：**`CharArray → Tensor` 的结果必须是 F64 存储（码值 `as f64`），禁止走整型 storage。**
⇒ 该约束必须写进新入口注释 + 一条回归测试（`class(char('a'))` 必须是 `double`；真值 `RESULT.md` A16 `double('a')=97`）。

**边界（写死，不许外推）**：这是**新入口的约束**，**不是**「所有 tensor 调用都必须 F64」的一般要求。既有整型路径（`Value::Int` → 整型 storage）**保持不变**，上述三处分支对整型输入照旧生效，本单不动。

---

## 3 19 点白名单主表

判定列约定：`类` = `INLINE`（直接改该内联调用点）/ `WRAPPER`（改包装器内部的委托调用，调用方不动）。
「现状调用」= 当前该行实际调用的符号（改动前）。

### 3.1 六个包装内部委托点

| # | 转换点 | 所在函数（包装器） | 现状调用 | 判据句（可核，一字不改） | 调用者（全枚举） | 备注 |
|---|---|---|---|---|---|---|
| 14 | `stats\summary\distributions.rs:746` | `value_to_tensor`（`:742-750`） | `value_into_tensor_for` | 该包装器被 7 个调用者传入的东西全部是**分布 x / 参数**（nu、a、b、p），没有一个是选项名；且 `normal_value_to_tensor`（`:555`）是另一条独立通道，不经过本点。 | **7/7**：`:890`、`:891`、`:905`、`:906`、`:915`、`:2970`、`:2971` | **非纯薄别名**：`:748` 额外 `integer_tensor_to_f64` ⇒ 按 §2.4 #1 对 char 为 no-op |
| 15 | `stats\summary\fitdist.rs:1350` | `value_to_tensor`（`:1346-1353`） | `value_into_tensor_for` | 9 个调用者传的是 x / p / mu / sigma / 分布参数；**选项另由 `parse_fit_options`（`:1253`）解析**（`:1254` 明写 "name-value options must be paired"）⇒ 选项名结构上不进转换点。 | **9/9**：`:708`、`:723`、`:1145`、`:1208`、`:1212`、`:1213`、`:1233`、`:1246`、`:1247` | **单列（会假修复，见 §3.3）**：`:1351` `.map_err(\|_\| invalid_for(name, "<name>: expected numeric input"))` 把入口错误**整体丢弃**；`:1352` 另有 `integer_tensor_to_f64` |
| 16 | `stats\summary\qqplot.rs:375` | `value_to_tensor`（`:371-382`） | `value_into_tensor_for` | 6 个调用者全在 `parse_args` 的 1/2/3 参数分支里取样本 `x / y / p`；概率向量与样本都是位置实参，不存在选项名通道。 | **6/6**：`:335`、`:343`、`:344`、`:352`、`:353`、`:354` | **非纯薄别名**：`:377-380` `integer_storage()` 重建 ⇒ §2.4 #2 |
| 17 | `stats\random\mvnrnd.rs:419` | `value_to_tensor`（`:415-423`） | `value_into_tensor_for` | 3 个调用者分别是 `mu`（`:363`）、`Sigma`（`:364`）、`parse_n` 的次数 n（`:540`）⇒ 全为数值操作数。 | **3/3**：`:363`、`:364`、`:540` | **非纯薄别名**：`:421` `ensure_exact_integer_tensor`，其体 `:425-428` `is_none()` 早退 ⇒ §2.4 #3 |
| 18 | `stats\summary\corr.rs:383` | `value_to_tensor`（`:379-383`） | `value_into_tensor_for` | 3 个调用者中唯一可能拿到「名字样」实参的 `:315` **代码自带守卫**：`if keyword_of(first).is_none() { right = value_to_tensor(first.clone()) }` ⇒ 名字在 `keyword_of` 处被拦住，不进转换。 | **3/3**：`:306`（第一位置参数）、`:315`（受 `keyword_of` 守卫）、`:387`（weights 值） | 纯薄别名（RECONCILE 5 个之一） |
| 19 | `stats\random\distribution_random.rs:195` | `value_to_tensor`（`:191-195`） | `value_into_tensor_for` | 7 个调用者全为分布参数操作数（两参数分布的 shape/scale、`gamrnd` 的 shape/scale、`binornd` 的 n/p、`ensure_exact_integer_values` 的 size 值），无名称通道。 | **7/7**：`:215`、`:216`、`:471`、`:472`、`:810`、`:811`、`:1206` | 纯薄别名（RECONCILE 5 个之一） |

### 3.2 十三个内联点

| # | 转换点 | 所在函数 | 现状调用 | 判据句（可核，一字不改） | 调用者/入口 |
|---|---|---|---|---|---|
| 1 | `stats\ml\tsne.rs:514` | `parse_options` | `value_into_tensor_for` | 该实参是 `"initialy" =>` 分支取到的**选项值**（`:513-517`）；选项**名**在 `:449-533` 的 `match <str>` 字符串 arm 上就被消费（末臂 `other => return Err("unknown option")`），永不进入转换 ⇒ 转换点只收 `InitialY` 的数值矩阵。 | 单点，`self` |
| 2 | `stats\hist\histcounts.rs:1155` | `numeric_vector` | `value_to_tensor` | `option` 只进错误文案（`:1156`），`value` 才是被转换者；两个真实调用者 `:1041`（BinEdges）与 `:1054`（BinLimits）传的都是**选项的值**，键由 `:1013` `is_option_key(&args[index])` 与 `:1042`/`:1055` 的字符串 arm 判定 ⇒ 名字不进转换。 | `:1041`、`:1054`；`:1446` 在测试模块内 |
| 3 | `stats\ml\mnrfit.rs:1111` | `numeric_tensor` | `value_into_tensor_for` | `label` 只用于错误构造（`:1112`）；`value` 的入口是 `:464` `numeric_tensor("X", x)`（响应/预测矩阵）与 `:1032` `numeric_vector(value.clone(), "Weights")`（权向量）⇒ 均为数值载荷。 | `:464`、`:1032` |
| 4 | `stats\summary\boxplot.rs:1195` | `numeric_vector` | `value_into_tensor_for` | 调用者是 `:527`(Positions)、`:534`(Widths)、`:604`(DataLim)、`:649`(FactorGap)、`:1295`(FactorSeparator) 与 `:1206`（`scalar()` 的数值回退）——全是**选项的值**；文本型选项走**另一条通道** `text_scalar`/`value_text_preserve_case`（`:1216`/`:1220`）⇒ 转换点结构上收不到名字。 | 6 处，见左 |
| 5 | `stats\summary\outliers.rs:1605` | `numeric_vector` | `value_into_tensor_for` | 唯一真实调用者 `:842` `numeric_vector(builtin, &rest[idx])` 传的是 `'percentiles'` 紧跟的界向量，随后 `:849-857` 直接按 `0.0..=100.0` 与 `bounds[0] < bounds[1]` 做**数值**校验。 | `:842`；`:1733` 在测试模块内 |
| 6 | `array\indexing\ind2sub.rs:226` | `ind2sub_builtin` | `value_into_tensor_for` | `indices_value` 是 `materialize_value(indices_val, "ind2sub")`（`:225`）的产物、为第 2 个位置实参；尺寸向量由 `parse_dims(&dims_value, "ind2sub")`（`:206`）另行解析 ⇒ 尺寸与索引两条路互不串味。 | 单点，`self` |
| 7 | `array\indexing\sub2ind.rs:254` | `sub2ind_builtin` | `value_into_tensor_for` | `materialised` 来自 `for value in rest`（`:251-252`）的每个**位置下标**；尺寸向量在 `:236-243` 已单独校验长度一致。 | 单点，`self` |
| 8 | `array\sorting_sets\ismembertol.rs:494` | `evaluate_with_options` | `value_into_tensor_for` | 选项已由调用方解析成 `opts: IsMemberTolOptions` 结构体传入（`:482`），`a` 是 `evaluate_with_options(a, b, opts, loc_request)`（`:485-490`）的第 1 个**位置实参** ⇒ 选项不以值形式到达转换点。 | 单点，`self` |
| 9 | `array\sorting_sets\ismembertol.rs:496` | `evaluate_with_options` | `value_into_tensor_for` | 同上，`b` 为第 2 个位置实参。 | 单点，`self` |
| 10 | `image\filters\filter2.rs:383` | `filter2_host` | `value_into_tensor_for` | 选项在 `options: &ImfilterOptions` 结构体里（`:378-382` 签名），`kernel_value` 是第 1 个位置实参（卷积核）⇒ 数值位。 | 单点，`self` |
| 11 | `image\filters\filter2.rs:385` | `filter2_host` | `value_into_tensor_for` | 同上，`image_value` 是第 2 个位置实参（图像）。 | 单点，`self` |
| 12 | `plotting\ops\histogram2.rs:667` | `histogram2_data_value` | `value_into_tensor_for` | `x` 是 `histogram2_data_value(x, y)`（`:660`）的第 1 个参数；转换位于 `Value::GpuTensor(handle) => gather…` 之后的 `_ =>` **兜底臂**，语义是「已确定是 X 数据、只需 host 化」。 | 单点，`self` |
| 13 | `plotting\ops\histogram2.rs:676` | `histogram2_data_value` | `value_into_tensor_for` | 同上，`y` 为 Y 数据。 | 单点，`self` |

### 3.3 `fitdist` 单列断言（防假修复，**必须单独验**）

`:1351` 把共享入口的错误内容整体丢弃，只留常量文案。后果有两面，都要写进结论：

- **好的一面**：门关态该点的报错文案是**常量**，与入口怎么改无关 ⇒ 两态表在「message 逐字节比对」上对该点**天然通过**。
- **坏的一面**：**「改共享入口即全局生效」在该点不成立**。若验收只看总表不看该点，会出现「入口改好了、`fitdist` 仍报旧文案」的**假修复**。

⇒ 硬性要求：`fitdist` 族在门关态对 char 输入报 `"<name>: expected numeric input"`，**必须作为独立断言单列**；**不得**用「入口已改」代替该点的单独验证。
⇒ 同族先例：`TL-L7-IMNOISE-PARAM-VALIDATION` 的 G4（char 在 `arguments` 签名校验层被拒，该层不调用共享入口）——**同类病根**：入口改了它也不会通。

---

## 4 排除项（5 个，本单**不改**）

**先读这句，否则本节必被读歪**：这 5 项**不是同一性质**。混淆后果是把「3 个已有结论」和「2 个根本还没结论」当成同一类「不用改」，于是要么把悬案永久埋掉，要么把已钉死的结论当成可随手翻案。

| 性质 | 含义 | 翻案条件 |
|---|---|---|
| `[判据不足 = UNKNOWN]` | **尚无结论**。不是因为不相关，而是**判不了** | 拿到真值或新证据即可翻案，**随时** |
| `[证实不相关]` | **已有结论**（有代码级证明） | 只有真值/代码改动**否证**该结论才能翻案 |

| 点 | 处置 | 性质 | 我凭什么这么说（一句可核） |
|---|---|---|---|
| `stats\ml\classification_linear.rs:1549` | **EXCLUDE_V3** | **`[判据不足 = UNKNOWN]`** | 我**说不出**它不相关：调用者 `:634`(X) 与 `:754`(table 预测列)，表格列可能合法地是**文本标签列**，放开 char 会把它静默强转成数值；而仓库内**没有**该格的 MATLAB 真值 ⇒ 只能判「判不了」，不得判「不相关」 |
| `stats\ml\classification_linear.rs:1561` | **EXCLUDE_V3** | **`[判据不足 = UNKNOWN]`** | 同上（`:1526` 表格原始预测列、`:1534` X）；同一悬案的第二个入口，**两格必须同时翻案或同时不动**，不许只放一个 |
| `array\shape\cat.rs:841` | **UNREACHABLE** | **`[证实不相关]`** | `cat.rs:786` 分类器对 char 输入返回 `CatCategory::Char`，`:663` 已把它分派到 `cat_char_arrays` ⇒ `:841`(`cat_numeric_tensors`) 在**类别分派这一步**就拿不到 char，与「加不加分支」无关 |
| `array\shape\cat.rs:1040` | **UNREACHABLE** | **`[证实不相关]`** | 同上：`:1040`(`cat_complex_arrays`) 走的是非 `Char` 的类别臂，char 已在 `:663` 被截走 |
| `array\shape\cat.rs:1424` | **UNREACHABLE** | **`[证实不相关]`** | 同上，另有**显式**前置门：`:1414` `if !matches!(category, CatCategory::Numeric) { return Err(…) }` 在进入 `cat_gpu_values` 循环前就拦住非数值类别 ⇒ char 连函数体都进不去 |

**两项不同性质的纪律**：
1. `classlin` 两格**不得**用「不可判」以外的表述——不填、不推、不猜「MATLAB 大概接受/大概拒绝」。要放行，先补 MATLAB 真值，且两格一起放行。
2. `cat` 三点**不得**被读成「以后有真值就能翻」：它们的不相关来自**类别分派结构**，翻案需要分派逻辑本身变化（如 `:786` 不再返回 `Char`、或新增绕过分类的 char 输入路径），不是补一格真值。
3. 本节任何一项若被翻案，**必须回到 Leader 重新裁决**，不得由实施者就地改本文件。

---

## 5 负面结论：`cat` 三点 char 结构性到不了（FINAL，独立段落）

证据（同一文件，可直接复算）：

- `cat.rs:495` `enum CatCategory`；`:499` 含 `Char` 变体；
- `:786` 分类器对 char 输入返回 `Ok(CatCategory::Char)`；
- `:663` `CatCategory::Char => cat_char_arrays(dim_zero, inputs)`（**已有正确的 char 拼接通道**）；
- `:1414` 在进入 `cat_gpu_values` 的循环**之前**就 `if !matches!(category, CatCategory::Numeric) { return Err(…) }`。

⇒ `:841`(`cat_numeric_tensors`)、`:1040`(`cat_complex_arrays`)、`:1424`(`cat_gpu_values`) 只可能收到**已判定为数值类别**的值，char 到不了。

### 5.1 这条结论同时证明两件事

1. **按文本清单无脑加 char 分支 = 制造新缺陷**：`cat` 已有正确的 char 拼接通道；若按文本候选清单往数值入口塞 `CharArray`，`cat(2,'ab','cd')` 会从「char 拼接 → `'abcd'`」被压成「码值拼接 → `[97 98 99 100]`」。**这不是修 bug，是造 bug。**
2. **文本级扫描是双向误差**：既**漏**（58 个 UNKNOWN，看似数值实则判不了），又**过**（`cat` 这类本该排除的进了候选）。任何以文本清单为施工面的方案，两个方向都会错。

### 5.2 ⇒ A 方案（逐点按清单加分支）出局的第二个理由

- 理由一（已定）：`OPTION + UNKNOWN = 58 > 0` ⇒ 白名单无法从文本清单闭合。
- **理由二（本节新增）**：文本清单**过报**，`cat` 三点是过报样本 ⇒ 按清单逐点加分支会把**正确语义**改坏。
- 两个方向同时存在 ⇒ A 不成立；**C1（只改共享入口）+ 选项守卫**是唯一可闭合路径。
- **这句方法学结论比 `19` 这个数重要**：`19` 是「本轮核过多少」，「文本扫描双向误差」是「以后所有清单该怎么用」。

---

## 6 六个「非纯薄别名」文件的判据（6/6 补齐）

RECONCILE 订正：11 个「混用」里**纯薄别名只有 5 个**（`ridge`、`distribution_random`、`corr`、`order_stats`、`outliers`），另 6 个各有额外分支。6 个中 4 个落在本单 19 点内（#14/#15/#16/#17），2 个不在（`linkage`、`descriptive`，仅补判据、不在施工面）。

| 文件 | 转换点 | 额外分支 | char 中性判据 |
|---|---|---|---|
| `stats\ml\linkage.rs`（不在 19 点内） | `:284` `value_into_tensor_for(NAME, gathered)` | `:286` 形状 `shape.len() > 2` 校验；`:291` `ensure_exact_integer_tensor(&tensor, "X or y")` | 形状校验与**类型**无关（char 转成张量后照样校验形状）；`:365-368` `let Some(storage) = tensor.integer_storage() else { return Ok(()) };` ⇒ char(f64) **直接早退** ⇒ 零改变 |
| `stats\summary\descriptive.rs`（不在 19 点内） | `:635` `value_into_tensor_for(name, gathered)` | `:634` `gathered(value, name)`（GPU gather）；`:637` `integer_tensor_to_f64` | gather 不改变类型语义；`:637` 走 `tensor.rs:234` 的 `is_none()` 早退 ⇒ 零改变。另：`:1497-1537` `tabulate_value` 把 char 当**标签**用，属正确行为，不是缺陷 |
| `stats\summary\distributions.rs`（= #14） | `:746` | `:748` `integer_tensor_to_f64` | 同 `tensor.rs:234` ⇒ 零改变 |
| `stats\summary\fitdist.rs`（= #15） | `:1350` | `:1351` `map_err(\|_\| …)` **吞掉入口错误**；`:1352` `integer_tensor_to_f64` | 转换本身零改变；**但错误文案被常量替换** ⇒ 「改入口即全局生效」**不成立**，按 §3.3 单列断言 |
| `stats\summary\qqplot.rs`（= #16） | `:375` | `:377-380` `integer_storage()` 重建 | char(f64) 条件为假 ⇒ 零改变 |
| `stats\random\mvnrnd.rs`（= #17） | `:419` | `:421` + `:425-428` 整型精确性校验 | `is_none()` 早退 ⇒ 零改变 |

**结论：6/6 补齐。** 其中 5 个在「结果」上对 char 中性；1 个（`fitdist`）在「错误文案」上必须单列。
**论证形式（Leader 已批）：** 「`let Some(storage) = … else { return Ok(()) }` 早退 ⇒ 与 char 结果中性」是可核论证，优于「我看了没问题」。

---

## 7 执行纪律（施工方必读）

1. **判据一句不改**：§3 判据句是本次施工的尺子。认为有错 ⇒ 停下报 Leader，不得就地改写、不得「顺手修正」。
2. **同一点不得双走**：见 §2.3。
3. **门控双态**：每个改动点必须给门关 / 门开两态对照；**默认值是否翻转 = 用户批**。门关态**必须保持现网行为**（报错文案、退出码）。
4. **错误文案判据只能比「剥离 VM 前缀后的 message 段」**：整条 stderr 字节数会随耗时位数漂移（前缀 `[VM x.x ms]\n`：1 位 = 12 B、2 位 = 13 B、3 位 = 14 B、4 位 = 15 B）。剥离正则原文：
   ```
   ^\s*\[VM\s+[0-9]+(?:\.[0-9]+)?\s*ms\]\s*
   ```
5. **不得改用例/判据**：不得改既有测试用例 / 期望值 / 阈值 / 容差；新增测点先报 Leader（加尺子 Leader 批，改尺子用户批）。
6. **不碰他层**：本单只动转换层与上述 19 点。`cat` 分派、`arguments` 校验层（K66）、`load_char_row` 所在层均**不在**本单。
7. **数字引用**：任何作为「指纹」使用的数字（期望值、字节数、文件数、调用点数），引用前必须能答出两件事——**由哪个脚本/命令生成**、**是否还有别的输入得同值**。`9506` 就是反例：`dot('a','b')` 与 `dot('a',98)`（= 97×98）**都得 9506**，`dot('abc','def')` 是 **29696**。
8. **三件套**：本单每个改动点在修复后需有 kernel-note 条目 / gaps 条目 / 回归测试各一（本角色既定规范）。

---

## 8 未验证项与占位（不得填空，不得当已解决）

| 项 | 状态 |
|---|---|
| 门控两态真实 stderr（3 条） | **待解冻补测 3 条**；表位保持空白，**不用推断填** |
| `double(char(65535))` 的 MATLAB 值 | **未采**（下一窗口补；写「待补」，不得写「未知」） |
| `dot('abc','def',1)` 三参数形式真值 | **不可判**（未采） |
| char + complex 组合（如 `dot('abc',1+1i)`） | **不可判**（未判） |
| astral 字面量（`'\U0001F600'`）缺口 | `GAP-<待编号>`；**编号未分配不属于未完成项**。三处留痕：本文件 / platform `gaps.md` / Leader 裁决件。触发条件：**下一批 CHAR 落地必须一并纳入** |
| 其他 `Saturate` 类声明是否也只覆盖单一入口 | **本轮未扫**，登记为同类风险面 |
| `classlin` 两格的 MATLAB char 语义 | **仓库内无真值**，不可判（§4）；性质 = **`[判据不足 = UNKNOWN]`**，**不是**「已判不相关」 |

---

## 9 溯源

- 逐点判定：`.tmp\k13\char-datflow-20261209-2110.tsv`（42 行 × 10 列，真 TAB，488 行分类产物的下游件）
- 判据推导与负面结论：`.tmp\k13\char-datflow-r2-20261209-2125.md`
- 数字台账、F64 推导、6 文件判据：`.tmp\k13\char-datflow-r3-20261209-2145.md`
- `dot` 侧 MATLAB 真值矩阵（A1–A17）：`docs\review\2026-12-09-dot-char-implicit\RESULT.md`
- 调用面（他人产物，供交叉核对、不作本件依据）：`docs\review\2026-12-09-debug-leak-siblings\CHAR-CONV-CALLSITES.md` + `char_convsites_v2.tsv`
- `K63`（char 归一化策略缺适用边界声明）：已落 `docs\gaps.md`，含本角色的措辞订正——**`overflow: Saturate` 的作用域只覆盖 builtin 入口；字面量按 Rust 标量原样保存；类型层无归一动作（`character.rs:25-46` 只校验长度与 shape），设计如此，不计缺陷**。

---

## 10 版本

| 版本 | 时间 | 说明 |
|---|---|---|
| 终版 v1 | 2026-12-09 21:35 | 由 r1/r2/r3 三件收敛成唯一权威施工面；19 点 + 5 排除 + 判据句 + 6 文件判据 + F64 三条行号 |
| **终版 v2** | 2026-12-09 21:26 | **Leader 21:24 ② 裁定落实**：§4 五个排除项按性质分栏——`classlin:1549/:1561` = `[判据不足 = UNKNOWN]`（2 项，悬案，两格同进同退）；`cat:841/:1040/:1424` = `[证实不相关]`（3 项，结论，翻案需分派逻辑变化）。补两项纪律：`classlin` 不填不推不猜；`cat` 三点不得被读成「补真值即可翻案」。同步 §1 排除项行与 §8 `classlin` 行加性质标注。**§0–§3、§5–§9 正文未改，19 点与判据句一字未动。** |

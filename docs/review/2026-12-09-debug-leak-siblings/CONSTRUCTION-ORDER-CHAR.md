# CHAR 入口落地 · 施工单（动码前的硬门）

> 对应单：`TL-CHAR-ENTRY-OPENED`（in_progress）。输入：`WHITELIST-19.md` v2（24,622 B / LF 237 / `24AAA7A6…`）+ 我的 `WHITELIST-V2-REVIEW.md`（复核一致）。
> **本件只是施工单，不含任何代码改动**；Leader 核过才动码。

**批次放行状态（Leader 21:59 裁定）**

| 批次 | 状态 |
|---|---|
| P1-A（15 点纯转换） | **已批，可动码**（前沿：报「开始动码」并确认无并发 compare） |
| P1-B（3 点带附加分支） | **未批**：`no-op` 结论须补原文 + 改前基线（见 §1.2） |
| P2（`fitdist:1350/1351`） | **未批**：单列、须在非法入参格断言文案 |

## 0 前置（已完成 / 已裁定）

| 前置 | 状态 |
|---|---|
| `cargo run -p xtask -- layers` | 已跑：**0 违规 / 13 manifest / 54 边**，但**不覆盖 `third_party\runmat`**（`LAYERS-COVERAGE-B.md` §5 限定句），**不得用它给 runmat 定层** |
| 白名单 v2 | 已收（Leader 21:26 认定唯一输入），**已非当事人复核：3 结论 + 2 悬案一致** |
| `CharArray → Tensor` 存储 | **必须 F64**（禁整型 storage）；依据 `tensor.rs:233-239`（`integer_tensor_to_f64` 的 `is_none()` 早退）、`qqplot.rs:377`、`mvnrnd.rs:425-428` 三处前置分支 |
| 门控 | 新分支与现网 32 个 `*CharacterInputExtension` 走**同一 compatibility 门**；**默认值翻转 = 用户批**，我不动默认值 |

## 1 改动点清单（19 点，逐点一句话）

判据：一律「把该行的旧入口换成新入口」，**不动调用方、不动判据句、不加新分支逻辑**。

### 1.1 批次 P1-A：纯转换点（15 点，无附加分支 ⇒ 最容易独立验收）

| # | 文件:行 | 改什么 |
|---|---|---|
| 1 | `stats\ml\tsne.rs:514` | 旧入口 → 新入口（`"initialy"` 选项值的转换） |
| 2 | `stats\hist\histcounts.rs:1155` | 旧入口 → 新入口（BinEdges/BinLimits 值） |
| 3 | `stats\ml\mnrfit.rs:1111` | 旧入口 → 新入口（X / Weights 载荷） |
| 4 | `stats\summary\boxplot.rs:1195` | 旧入口 → 新入口（Positions/Widths/DataLim/FactorGap/FactorSeparator 值） |
| 5 | `stats\summary\outliers.rs:1605` | 旧入口 → 新入口（percentiles 界向量） |
| 6 | `array\indexing\ind2sub.rs:226` | 旧入口 → 新入口（索引实参） |
| 7 | `array\indexing\sub2ind.rs:254` | 旧入口 → 新入口（各位置下标） |
| 8 | `array\sorting_sets\ismembertol.rs:494` | 旧入口 → 新入口（`a` 位置实参） |
| 9 | `array\sorting_sets\ismembertol.rs:496` | 旧入口 → 新入口（`b` 位置实参） |
| 10 | `image\filters\filter2.rs:383` | 旧入口 → 新入口（核） |
| 11 | `image\filters\filter2.rs:385` | 旧入口 → 新入口（图像） |
| 12 | `plotting\ops\histogram2.rs:667` | 旧入口 → 新入口（X 数据兜底臂） |
| 13 | `plotting\ops\histogram2.rs:676` | 旧入口 → 新入口（Y 数据兜底臂） |
| 14 | `stats\summary\corr.rs:383` | 旧入口 → 新入口（包装器内部委托） |
| 15 | `stats\random\distribution_random.rs:195` | 旧入口 → 新入口（包装器内部委托） |

### 1.2 批次 P1-B：带附加分支的包装点（3 点，需逐点确认「额外分支对 char 是 no-op」）

**性质声明（Leader 21:59 ⑥ 要求）：下表「no-op」结论全部是【读码推导，未实测】，不是实测结论。**依据是三条额外分支的判据都只看 `integer_storage()`，而新入口按 §0 硬约束必产 F64 存储 ⇒ 判据恒为 None ⇒ 分支不进入。**该推导依赖「新入口实现为 F64」这一尚未落地的设计约束**；实测须在 P1-B 落地时以「改前基线 / 改后」对拍，基线未采不得进批次。

| # | 文件:行 | 改什么 | 额外分支与原文（逐字） | no-op 性质 |
|---|---|---|---|---|
| 16 | `stats\summary\distributions.rs:746` | 旧入口 → 新入口 | `:748` `tensor::integer_tensor_to_f64(tensor)`；其定义 `common\tensor.rs:233-236`：`if tensor.integer_storage().is_none() { return Ok(tensor); }` | 读码推导·未实测 |
| 17 | `stats\summary\qqplot.rs:375` | 旧入口 → 新入口 | `:377-380`：`if tensor.integer_storage().is_some() { return Tensor::new(tensor_values_f64(&tensor), …) }` — char 落 F64 ⇒ `is_some()` false ⇒ 跳过重建 | 读码推导·未实测（判据最硬：F64 存储直接决定分支取舍） |
| 18 | `stats\random\mvnrnd.rs:419` | 旧入口 → 新入口 | `:421` `ensure_exact_integer_tensor(&tensor)?`；定义 `:425-428`：`if tensor.integer_storage().is_none() { return Ok(()); }` | 读码推导·未实测 |

### 1.3 批次 P2：吞错误点（1 点，**必须单列单验收**）

| # | 文件:行 | 改什么 | 风险 |
|---|---|---|---|
| 19 | `stats\summary\fitdist.rs:1350`（含 `:1351`） | 旧入口 → 新入口 | `:1351` `map_err(\|_\| invalid_for(name, "<name>: expected numeric input"))` **把入口错误整体丢弃** ⇒ 若只改入口不改该行，**fitdist 仍报旧常量文案 = 假修复** |

## 2 第 2 列：每点「是否经 `map_err` 吞错误」

| 结论 | 点 |
|---|---|
| **吞错误（必须在该点单独断言）** | **#19 `fitdist:1351`**（施工面内**唯一**一处） |
| 透传错误（`map_err` 保留入口原文、仅加前缀） | #1–#18 全部（形态：`map_err(\|err\| xxx_error(format!("{name}: {err}")))`，**原文保留在 `{err}`**） |
| **施工面外但同模式的 2 处**（登记，本轮不动） | `classification_linear.rs:754`、`:1526` —— 同在 `map_err(\|_\| …)` 模式，但该两格是白名单 §4 的 `[判据不足=UNKNOWN]` **排除项** ⇒ **不在本轮施工面**。⇒ 「改共享入口即全局生效」在**至少 3 处不成立**（1 在面内 + 2 在面外），这是**模式级缺口**，不是三条独立缺陷 |

## 3 第 3 列：每点的验收格（**没有验收格的点不许列入本轮**）

### 3.1 统一三格（适用于全部 19 点，不需要 MATLAB 真值）

| 格 | 输入 | 期望 |
|---|---|---|
| **G-门关**（默认态回归） | `f('<char>')`（该点对应的 char 实参） | **报错文案逐字节与改动前相同**（剥离 `[VM x.x ms]` 前缀后比 message 段） |
| **G-门开-等价** | 同一调用两次：`f('<char>')` 与 `f(double('<char>'))` | **两者输出逐字节相同**（char 码值等价 ⇒ 不引入数值语义） |
| **G-反例** | 非 char 的既有正常调用（该函数一个既有用例） | **结果不得变**（回归锚点） |

> **为什么用「char vs `double(char)` 等价」当 oracle**：它把「char 被当码值参与数值计算」这一语义**直接写成等值断言**，不需要 MATLAB 真值就能判错；比「跑一遍看着对」强，也不会因为缺真值而变成空验收。

#### 3.1.1 oracle 的三条硬限定（Leader 21:59 ② 批但有条件，**缺一条就变假绿**）

右端 `double('<char>')` 用的是 **TL 自己的 `double(char)`**，而它本身正是 K63/K68 争议点（TL `double('😀')` = 128512 vs MATLAB 65535；代理区 TL 直接报错）⇒ 该等式**不是对齐证明**。限定如下：

| # | 限定 | 落法 |
|---|---|---|
| L1 | **只许称「内部一致性」，禁止称「与 MATLAB 对齐」** | 报告措辞固定为「char 与 double 走同一条路径」；凡出现「对齐」二字即判违规 |
| L2 | **必须显式声明继承偏差** | 每份用此 oracle 的结论后置一句：「该 oracle 继承 `double(char)` 的既有偏差，只能证明 char 与 double 同路，**不能证明这条路对**」 |
| L3 | **测试字符集限 `0x00–0x7F`** | 凡用超范围字符（含中文、代理对、emoji），该格期望**必须标「继承 TL 偏差，不作为 MATLAB 对齐证据」**，且不得计入通过率 |

**作用边界（写死）**：此 oracle 能抓「char 走了另一条路」（路径分裂），**不能回答「结果对不对」**；「对不对」仍缺 MATLAB 真值，本轮不判。

#### 3.1.2 作废不复活纪律（Leader 21:59 ③）

作废的结论**即使事后发现碰巧为真也不许复活**（`sum('abc')=294` 在 ASCII 上确实成立，仍不得回收）。理由：复活一次，以后每个估数都会被「我觉得它是对的」救回来。要用就**重新实测**并作为新证据另行登记。

### 3.2 真值格：**本单 19 点一个都没有**（红字，不得含糊）

已落盘 MATLAB 真值（`docs\review\2026-12-09-dot-char-implicit\RESULT.md`）只覆盖 **`dot` A1–A11 / `cross` A12–A15**，而这 19 点里**没有 `dot`、没有 `cross`**。因此：

| 结论 | 说明 |
|---|---|
| 本单 19 点 | **全部无 MATLAB 真值** ⇒ 一律走 §3.1 的等价对拍 oracle，**不写任何"期望值"** |
| `dot` / `cross` 真值 | 属**旁系**（另一单），**不得**拿来当这 19 点的验收格 |
| `sum('abc')` / `prod('abc')` / `'ab'*'cd'` | RESULT.md **A17 明写「MATLAB 该三格本轮未采」** ⇒ **无真值，一个字都不能引**（我曾在此处写过 `294`，是估数，已作废） |

### 3.3 §3.1 的判读边界（必须写进施工验收口径）

- **G-门开-等价** 能判「char 被当码值」这一类**语义错**，但**不能**证明「与 MATLAB 对齐」——MATLAB 侧的真值仍缺。
  ⇒ 本轮验收结论只能落到「**不改变既有语义 + char 走码值等价路径**」，**不得**写成「与 MATLAB 对齐」。
- `cross` 旁证（RESULT.md A12，仅作**语义复杂度**参考）：MATLAB `cross('a','b')` 报的是**长度错**（`InvalidDimAorBForCrossProd`），TL 报的是**类型错** ⇒ 「先类型后尺寸」的**错误优先级**也是差异面，与本次入口改造**正交**，单列不入本单。

### 3.4 §3.2 自曝订正（同一作者的作废记录）

本件 v0 在 §3.2 写过 `sum('abc') = 294` 并称「MATLAB 实测」——**这是估数，不是证据**，已按团队纪律删除并作废该整节。v0 三元组：8,178 B / LF 104 / `9C447E952C561D4913617DF60169646B2F3AB353DCACD7A65D4DF1E5BC2DFB87`。

## 4 第 4 列：明确**不列入**本轮的点与理由（硬排除，不动）

| 不列入 | 理由（可核） |
|---|---|
| 4 个完全旁路文件 `bandwidth:326` / `ishermitian:542` / `issymmetric:542` / `symrcm:188` | 各自定义本地 `value_into_tensor_for`、**不调共享入口** ⇒ 改入口对它们零作用；属另一单（且与 sparse 拒收单 `TL-L2-SPARSE-MATRIX-FUNC-ACCEPTANCE` 同文件，避免撞车） |
| 90 文件 / 126 处内联 `unsupported input type` | 白名单外，体量另裁；**引用该数必须连正则原文**（`unsupported input type` 字面量 / `builtins\**` / 无去重） |
| `classlin:1549` / `:1561` | `[判据不足=UNKNOWN]`，**两格同进同退**，无真值 ⇒ 不动 |
| `cat:841` / `:1040` / `:1424` | `[证实不相关]`：`:748-749` 置 `has_char` → `:785-786` 返回 `Char` → `:663` 走 `cat_char_arrays`。**`:1424` 的拦截点是 `:1414`（GPU 路径唯一拦截点，`:656-658` 分派时尚无分类）——删了 `:1414` 就会出事** |
| `argument` / 签名校验层（`K66`）、`load_char_row` 所在层 | 不在本单 |

## 5 施工纪律（Leader 21:15 / 21:51 硬约束）

1. 改源码走 **临时文件 + 自检 + `rename` 原子替换**，不原地 sed 式改。
2. **同一时刻只允许一个构建**；构建窗口内**不对 target 产物取指纹**（只许存在性/mtime），sha256 只在关窗后采。
3. 每段短报给**六数** `passed/failed/warn/known/known_case/skipped` + log 文件名行号；`exit 0` + 输出 0 B = 未运行，**不得判通过**。
4. **identifier 级改动不得以 compare 全绿当验收**（`toolbox_compare.mjs:745-752` 只拼 detail 不比 identifier）。
5. 报数一律写口径：行数 **A = B**（`Get-Content -Encoding UTF8` = `ReadAllLines`），并并列 CR / LF。

## 6 我不动的东西（写死，防越界）

- 不改任何用例 / 断言 / 期望值 / 阈值 / 容差；不改 app 层（`crates\*`）；不动 `runmat-value` / `runmat-parser` 的 char 语义。
- 不翻转 compatibility 门默认值（用户批事项）。
- 不替 numeric 认领 L0–L2 判定；新入口的**语义规格**仍以白名单 §2 为准。

---

## 7 【只增不改】§1 已被实测推翻（2026-12-09 22:07，Leader 逐字复核 5 处）

**结论：§1 的「不动调用方、只换一行原入口」写法作废。§1 正文按「只增不改」原则保留原文以便追溯，但施工不得照其执行。**

### 7.1 五条行号原文（Leader 复核为实）

| # | 位置 | 原文/事实 |
|---|---|---|
| 1 | `builtins\math\elementwise\conj.rs:66-71` | `pub const CONJ_CHARACTER_INPUT_EXTENSION: BuiltinExtensionDescriptor = BuiltinExtensionDescriptor { id: "conj-character-input", mode: BuiltinExtensionMode::RunMatOnly, description: "conj with character input is a RunMat extension", error_identifier: Some("RunMat:compatibility:ConjCharacterInputExtension") };` |
| 2 | `conj.rs:164-170` | `if matches!(value, Value::CharArray(_)) { crate::compatibility::ensure_builtin_extension_enabled(&CONJ_CHARACTER_INPUT_EXTENSION, BUILTIN_NAME)?; }` |
| 3 | `compatibility.rs:48` | `pub fn ensure_builtin_extension_enabled(extension: &BuiltinExtensionDescriptor, context: &str) -> Result<(), RuntimeError>` |
| 4 | `common\tensor.rs:273` | `pub fn value_into_tensor_for(name: &str, value: Value) -> Result<Tensor, String>` |
| 5 | 全库 `CHARACTER_INPUT_EXTENSION` | 命中 31 个文件（Leader 计数），分布 elfun / logical / reduction；**本单 15 个目标文件命中数全 0** |

### 7.2 推翻机理

`ensure_builtin_extension_enabled` 产出 `RuntimeError`，共享入口产出 `Result<Tensor, String>` ⇒ **门控无法下沉到 `tensor.rs` 新入口**；硬塞必须把 `RuntimeError` 降级为 `String`，**identifier 当场丢失且门关态文案必变**，直接违反验收格 G-门关（§3.1）。

### 7.3 修正后的每点最小工作量（A 方案口径）

1. 该点自己的 `*_CHARACTER_INPUT_EXTENSION` 描述符（`id` / `mode: RunMatOnly` / `description` / `error_identifier`）；
2. 该 builtin 函数入口 3 行门控前置（形态照 `conj.rs:164-170`）；
3. `compatibility.rs` 注册表加一条；
4. 才轮到把该点转换入口换成受控接受 `CharArray` 的新入口（产 **F64** 存储）。

⇒ 19 点 ≠ 19 行；是 **19×4 项**。B 方案（共用单一 descriptor）可降到 1 条注册，但失去逐点 identifier 区分度。

### 7.4 连带事实：RunMatOnly 默认关门 ⇒ 与「对齐 MATLAB」方向相反（已转呈用户，我不裁）

- 新模式 `RunMatOnly` ⇒ 默认关门 ⇒ **19 点用户可见行为默认零变化**，只有门开态才有收益；而「默认翻转 = 用户批」。
- MATLAB 侧 char 参与数值运算已被本轮真值证实：`dot('a','b')=9506`（`RESULT.md:26`）、`cross('a','b')` 报**维度**错 `MATLAB:cross:InvalidDimAorBForCrossProd`（`RESULT.md:49`）而非类型错 ⇒ MATLAB **先做 char→double 再校验尺寸**。
- ⇒ 「默认关门」与「对齐 MATLAB」**方向相反**，这不是 A/B 能选的，必须用户裁。

### 7.5 动码前基线快照（Leader 22:07 ④ 要求，已执行）

- 目录：`raw\char-entry-baseline-20261209\`（17 个文件：15 个目标文件 + `common\tensor.rs` + `compatibility.rs`）。
- 清单 `WORKTREE-BASELINE.tsv`：3,351 B / sha256 `F0130198925FA5802F4D8E631DA1287564681261A2A399B5877493718B70FABA`，列 `file / bytes / sha256 / source_mtime / snapshot_sha256`。
- 自检：**17/17** 快照 sha == 源 sha（分子 17 = sha 相等的快照数；**分母 17 = 本次落盘快照文件数**；凭据 `copy_all_match=YYYYYYYYYYYYYYYYY` 共 17 个 Y）。
- **环境事实（必须记录）**：`git.exe` 不在 PATH，且 `C:\Program Files\Git`、`(x86)\Git`、`%LOCALAPPDATA%\Programs\Git`、`C:\tools\Git`、`D:\Git`、`F:\Git` 均未找到 ⇒ 与 `cargo` 同类（须用绝对路径）但**连绝对路径都没有**。而仓库根确有 `.git`。⇒ **我方无法用 `git show HEAD:` / `git status` 自证 CLEAN**；快照一律取自**工作树实际内容**，这正是 ④ 要求的形式，也意味着「用 HEAD 取回」这条路在我这侧不可用。

### 7.6 状态 —— **r6**（2026-12-10 18:5x 取向变更；本版取代 r5/v14）

> 本版按**用户裁决 2026-12-10 18:52** 改写。**取向变更：`A（19 独立 descriptor）＋ 门恒关` → `(a) 通模式档（env / CLI，全局全开，默认仍关）`**。逐条写明，不默默改写。

#### 7.6.0 作废清单（就地替换，不留活引用）

| 作废对象 | 原文 | 作废理由 |
|---|---|---|
| 取向 | `A ＝ 19 个独立 descriptor`；`门控默认保持关门`（原 §7.6.2） | 用户 18:52 裁 **(a)**；A 从未取得用户裁决，A 的 19×4 工作量不再适用 |
| 身份标签 | **Leader 调度决定（用户未裁，可随时推翻）**（已被 2026-12-10 18:52 用户裁决作废） | 已由用户裁决取代。**本件（含 §7.6 全文）此后不得再出现该措辞**；新标签＝「**用户裁决 2026-12-10 18:52**」 |
| 交付口径 | 「只能声称入口可承载 char、门关态未变」 | 门开态成为可观测项（r4 验收要求 11 点双门态），口径随之升级 |
| `WHITELIST-FINAL-TABLE-V2.md` 内的取向标签 | 同上一行标签 | **V2 文件本身不动**（其 11 点与形态分族仍有技术效力）；**但其中取向标签不得再被引用**，只引用其 §1/§1.2/§2/§3/§4 |

#### 7.6.1 机制实测（(a) 的可行性依据，逐条带文件:行）

| 事实 | 原文位置 |
|---|---|
| 请求携带模式档 | `runmat-core\src\abi.rs:36` `pub compatibility: CompatMode`；`for_source(..., compatibility, ...)` `:45/:51` |
| 每次执行把请求档写入会话 | `runmat-core\src\session\run.rs:457` `self.compat_mode = request.compatibility;` |
| 执行前同步到 runtime | `run.rs:342` `self.configure_runtime_context();` |
| **双门同源（关键）** | `session\config.rs:8-17`：同一 `self.compat_mode` 同时 `set_language_mode(...)` 与 `set_runmat_extensions_enabled(self.compat_mode.allows_runmat_extensions())`；`:131-137` `set_compat_mode` 同构 ⇒ **parser 侧模式档与 runtime 侧布尔由单一来源驱动，结构上不存在半开态** |
| TensorLab 侧唯一生产点 | `crates\tl-kernel\src\lib.rs:217` 硬编码 `CompatMode::Matlab` ⇒ 这就是 (a) 要改的那一处 |

#### 7.6.2 改动面（(a) 口径，替代 A 的 19×4）

1. **共享入口加 char 分支**：`third_party\runmat\runmat-runtime\src\builtins\common\tensor.rs:251-265` `value_into_tensor_impl` —— 新增 `Value::CharArray(..)` 臂，**带门控 guard**；门关时落入原 `other` 臂，错误文案逐字不变（门关态不回归的结构保证）。
2. **内核持有模式档**：`crates\tl-kernel\src\lib.rs` —— `Engine` 持有兼容档（默认 `Matlab`），`execute` 不再硬编码；对外暴露不泄漏 runmat 类型的档位 API。
3. **运行期开关**：`apps\tl-cli\src\main.rs` —— `--compat-mode runmat|matlab`（优先级最高）＋ 环境变量 `TENSORLAB_COMPAT_MODE`（次之）＋ 默认 `matlab`（**默认仍关**）；未知取值**报错，不静默回落**。
4. **白名单 V2 的 11 点降为「验收格」**：(a) 是全局门，不是逐点门；11 点用作门关/门开双态观测面，**不再逐点加门控行**。

#### 7.6.3 验收（对齐任务 r4，五条）

1. 门关态：与 R1 `TL_door_closed_baseline_chk_door_closed_baseline.stdout.bin`（1,483 B / `E787A5554013DE5AB16360612B076DD5E603F5647748B1F2B3386230135A8FA8`）**逐字节**相同；附三元组 + revert 件。
2. 门开态：11 点逐格实测 + MATLAB 真值（只许 `D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -batch`）。
3. **全局副作用清单**（核心交付）：开门同时放出全部 RunMat 扩展，须跑一次全量对拍/回归，逐条列「谁变了、从什么变成什么、是否有害」；**只测 char 不受理**。
4. 双门同源证据：引 §7.6.1 三行 + 门开/门关两次实跑的行为差。
5. 新 exe 登记 `docs\testing\exe-ledger.md` + 固化副本 `tensorlab-<sha前8>.exe`；**旧锚 `exe-frozen\tensorlab-BB986306.exe` 冻结不动**。

#### 7.6.4 未验项（本版新增，不得越过）

1. char→数值的码位语义：BMP 内 `ch as u32 as f64` 与 MATLAB `double(char)` 一致；**增补平面字符（>U+FFFF，MATLAB 走 UTF-16 代理对 → 两个元素）未测量**。
2. 「开门后 11 点是否全部**通**」——未验，门开态首次落地后逐格实测，**不得预设通过**。
3. 全量对拍的「副作用清单」覆盖面：以 runner 现有覆盖为准，未被用例覆盖的扩展行为**不可判**，须在清单里单列。

施工顺序不变（1 `xtask layers` → 2 白名单核过 → 3 CHAR 入口落地 → 4 arity），见 §0/§13；本节只换取向与状态表述，**不改判据、不改白名单 11 点的形态分族**。

---

## 8 【只增不改】§7.5 环境事实订正 + 基线 CLEAN/DIRTY 实测（2026-12-09 22:13）

### 8.1 红报红：§7.5 的「git 不可用」是**错的**

我上一轮说 `git.exe` 找不到、只能回快照——**错**。Leader 给了正确路径，实测可用：

- `C:\Users\admin\AppData\Local\TensorLab\tools\MinGit\cmd\git.exe` → `git version 2.55.0.windows.5`
- 我查的 6 处漏了它，因为它在 `%LOCALAPPDATA%\TensorLab\tools\MinGit`，**不是** `%LOCALAPPDATA%\Programs\Git`。
- ⇒ §7.5 末条「我方无法用 `git show HEAD:` / `git status` 自证 CLEAN」**作废**；「回滚只能回到快照、回不到 HEAD」**作废**。

### 8.2 17 个基线的 CLEAN/DIRTY 实测（`git -C <repo> status --porcelain -- <相对路径>`）

| 结果 | 文件 |
|---|---|
| **` M`（dirty，仅 1 个）** | `builtins\common\tensor.rs` |
| **CLEAN（16 个）** | `compatibility.rs` + 15 个目标文件（corr / distributions / qqplot / boxplot / outliers / mvnrnd / distribution_random / tsne / mnrfit / histcounts / ind2sub / sub2ind / ismembertol / filter2 / histogram2） |

`git rev-parse --short HEAD` = **64ac33b**。

### 8.3 tensor.rs 的未提交改动内容（`git diff` 原文，5 insertions / 4 deletions）

三处，全部是 **debug-leak 修复**（`{:?}` 泄漏 → 类名）：

| 位置 | HEAD 版（旧） | 工作树版（现行） |
|---|---|---|
| `:10` | — | `+use crate::builtins::introspection::class::class_name_for_value;` |
| `:261-262` | `"{name}: unsupported input type {:?}; expected numeric or logical values", other` | `"{name}: unsupported input type {}; expected numeric or logical values", class_name_for_value(&other)` |
| `:579-580` | `"{name}: dimension must be numeric, got {:?}", other` | `"{name}: dimension must be numeric, got {}", class_name_for_value(&other)` |

### 8.4 由 8.3 推出的两条硬约束（**新增风险**）

1. **`tensor.rs` 禁止用 `git show HEAD:` 取回**：HEAD 版带 `{:?}`，取回 = **把 debug-leak 修复整体回退**。⇒ 该文件唯一合法基线是 §7.5 的工作树快照：**42,554 B / sha256 `93BACC8BB21824747FD84585C1408C27907015560441B7ECED7B4BA4693C685C`**（`WORKTREE-BASELINE.tsv` 首行，快照与源同 sha、mtime 2026-12-07 19:55:39.812）。**订正**：本句初版我写成「sha `0181…`」，那是我凭空补的**假片段**，已按纪律作废并替换为实测值（作废不复活）。
2. **门关态文案以工作树版为准**：`value_into_tensor_for` 现在吐 `unsupported input type char; expected numeric or logical values`（类名形式），而不是 HEAD 版的 `{:?}` 形式 ⇒ 验收格 **G-门关**（§3.1）必须按工作树版逐字节比，用 HEAD 版做基线会**假红**。
3. 顺带：`90/126` 那条正则 `unsupported input type` 对两种形态都命中，故该数**不受本改动影响**（只影响其后半句形状）。

### 8.5 文档格式订正（Leader 22:12 ③）

本件此前的结尾无换行（`E3 80 82` 直接到 EOF，LF 186 / 行 187 差 1 即此因）。**自本版起以换行结尾**，避免后续追加粘连。
---

## 9 §8 推论已由**实测**取代 + 冻结 exe 上四条新发现（2026-12-09 22:21）

### 9.1 Leader 22:17 ⑥ 的推论（「冻结 exe 很可能已含 debug-leak 修复」）——**已实测证实，不再是推断**

- 手段：用**冻结 exe** 实跑触发共享入口的 char 输入（未构建、未改码）。
- 被测物：`target\debug\tensorlab.exe`，180,847,104 B / mtime 2026-12-09 08:44:36 / sha256 `BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE`（脚本前置校验 sha 通过）。
- 探针：`chk_classname_msg.m`（412 B，四格 `try/catch` 逐格打 `ID=|MSG=`）。
- 产物：`tl_classname_msg.tsv`；`exit=0` / stdout **432 B** / sha256 `7BF119DBA6AFEB4CDAC4270F59A47B1F02996A9DC9F100989FC8ACE888DB786F` / stderr 14 B（`[VM 130.0 ms]`，已剥）/ elapsed 619 ms。
- **原文**（逐字）：
  - `corr_char|ID=RunMat:corr:InvalidArgument|MSG=corr: corr: unsupported input type char; expected numeric or logical values`
  - `histcounts_char|ID=histcounts|MSG=unsupported input type char; expected numeric or logical values`
- ⇒ 报错是**类名形态 `char`**，不是 HEAD 版的 `{:?}` 形态 ⇒ **冻结 exe 已含该修复**；且该 exe **无法由 HEAD 重建**（HEAD 会吐 `{:?}`）。§8.3 的二条硬约束由此从「推断」升为「实测支撑」。

### 9.2 四条新发现（均已实测，均**不在**原白名单 19 点预期内）

| # | 发现 | 证据（stdout 原文） | 影响 |
|---|---|---|---|
| N1 | `corr` 的 message 有**双前缀** `corr: corr:` | `MSG=corr: corr: unsupported input type char; …` | 共享入口已带 `{name}: `，`corr.rs` 包装层又 `format!("{name}: {err}")` ⇒ **重复前缀**。属独立文案缺陷，**与本单无关**，需另立 |
| N2 | `histcounts` 的 identifier 是**裸名 `histcounts`**（无命名空间） | `ID=histcounts`（对比 `corr` 的 `RunMat:corr:InvalidArgument`） | 与「identifier 四支」结论一致：同一族内 identifier 形态不统一；裸名不可作为验收依据 |
| N3 | **`outliers` 在冻结 exe 上不存在** | `outliers_char|ID=RunMat:UndefinedFunction|MSG=Undefined function: outliers` | 白名单 §1.1 第 5 点（`outliers.rs:1605`）**在冻结 exe 上无法验收**：函数未接线/未注册。⇒ 该点必须**移出可独立验收批次**，否则验收格跑出来是 `Undefined function`，会被误读成「改动无效」 |
| N4 | `sub2ind([2 2],'a')` 在**进入转换前**就因元数报错 | `ID=RunMat:sub2ind:InvalidInput|MSG=The number of subscripts supplied must equal the number of dimensions in the size vector.` | 该调用形态下 char 转换点**不可达**；验收格须改为 `sub2ind([2 2],1,'a')` 之类真正落到转换点的形态。**原 §3.1 的「该点对应 char 实参」写法对 #7 不成立** |

### 9.3 由实测转出的批次修订（待 Leader 批，不自行改序）

- **P1-A 由 15 点降为 13 点**：剔除 #5 `outliers:1605`（N3 未接线，无法验收）；#7 `sub2ind:254` 保留但**验收格必须重写**（N4）。
- 硬规矩不变：「没有验收格的点不许列入本轮」⇒ N3 剔除是执行本规矩，不是变通。

### 9.4 记入的两条外部纪律

1. **Leader 22:17 ② 全组硬禁则（已由 numeric-core-lead 22:18 转达我）**：`third_party\runmat` 下**禁** `git checkout --` / `git restore` / `git stash`（含 `-p`、含目录级批量）；需要干净基线只走**快照副本 + 独立临时检出**。本条我已知悉并遵守。
2. **Leader 22:17 ⑤ + numeric 22:18 口径缺陷**：凡 sha **必须先跑后写**，不许先写后补；行数口径 A 一律写 `(Get-Content -LiteralPath <p> -Encoding UTF8).Count`（PS 5.1 默认按 GBK 解码会**吞掉 UTF-8 尾字节后的 `0x0A`**，导致行数偏小，numeric 实测同一文件 205 vs 真值 286）。
---

## 10 验收格再收紧：新增 **G-0 可判性前置**（2026-12-09 22:25，由 numeric 的 503 机制横向移植）

### 10.1 触发来源

numeric-core-lead 核出的机制：`runner.rs:679-683` **先**查私有域 → `program.rs:171` 若 `private_owner_scope` 为空**直接 None** → `layout.rs:312-317`/`:345` owner 由**函数名里的点**推出，松散单文件改名后无点 ⇒ owner 空 ⇒ 落 `:686` 全局。
⇒ **503 不是「隐藏失败」，是「查表走到第二档」**；即「没走到被测档位」与「行为正确」在观测量上**不可分**。

### 10.2 本单同型风险（自审结论：我的 §3.1 原来**挡不住**这类假绿）

原 §3.1 的 `G-门开-等价`（`f('<char>')` ≡ `f(double('<char>'))`）有一个洞：**若 char 在上层某处就被静默转成 double，根本没走到转换入口**，等式依然成立 ⇒ **假绿**。这与 503 案完全同型。

### 10.3 G-0 可判性前置（新增硬门槛，**先于 G-门关 / G-门开**）

每个点必须先证明「观测能区分两个档位」，否则该点判**不可判**，一律不得记为通过：

| 判据 | 要求 |
|---|---|
| **G-0a 门关必红** | 默认关门态下，该点 `f('<char>')` **必须报错**，且 identifier/message 与改前逐字节一致（含 `*CharacterInputExtension` 形态）⇒ 证明**门在该点确实被查到** |
| **G-0b 门开必通** | 门开态下，同一调用**必须不报旧错**（`unsupported input type …` 消失）⇒ 这是**差分信号**，证明新路径被走到 |
| **G-0c 双向齐备** | **G-0a 与 G-0b 必须同时被观测到**。缺任一方向 ⇒ 该点记「不可判」，**不记通过、不记失败** |
| **G-0d 反向排除** | 若上层已把 char 静默转 double（绕开入口），则 G-0b 会「绿得毫无代价」⇒ 需另有一条证据指明转换发生在**被测入口**（如该点新增的门控 identifier 出现）。拿不到就判不可判 |

### 10.4 与 N3 / N4 的关系（同一类病）

- **N3 `outliers` 未接线**：连档位都不存在 ⇒ G-0a 会得到 `UndefinedFunction`，判**不可判**（已剔除出 P1-A）；
- **N4 `sub2ind` 元数先报错**：走不到转换点 ⇒ G-0a 得到的是元数错，判**不可判**，验收格必须重写。
⇒ 这两条不是例外，是 G-0 的常规产物；今后凡「跑出来不是预期的那个错」，先按 G-0 判可判性，**不要**先解释成「改动无效」。

### 10.5 给 numeric 的回馈（peer check，不构成结论）

其 B1/v2 判据落在返回值 `103 / 503` 上，绕开了我的双前缀污染（成立）。但同型风险仍在：**若全局域里恰好存在同名函数也返回 103**，则 `103` 无法区分「local 命中」与「全局命中」⇒ 建议补一条「仅当全局域无同名影响体时，103 才可作 local 命中证据」，否则该格按 G-0c 记不可判。
---

## 11 订正 + G-0a 实测（冻结 exe，12 格）2026-12-09 22:26

### 11.1 红报红：§9.3 的「P1-A 15 点降为 13 点」是**算错**

15 − 1（剔除 #5 outliers）= **14**，我把减法算成 13。正确表述：**P1-A 15 点 → 14 点**（剔除 #5 `outliers:1605`）。该错误已作废，不得沿用；§11.3 的实测进一步改变构成，以 §11.3 为准。

### 11.2 实测：冻结 exe 12 格 G-0a 可达性探针

- 探针 `chk_reach_g0a.m`（789 B）；被测 exe 同 §9.1（sha 前置校验通过）。
- `exit=0` / stdout **1,395 B** / sha256 `1DD57C41E232D486CE3F2D1A620CF229E34E186A0D77B5DF1C6B892D5D28743E` / stderr 14 B（`[VM 138.0 ms]` 已剥）/ elapsed 847 ms。
- 产物 `tl_g0a_reach.tsv`。

| 判 | 格 | 观测（原文节选） |
|---|---|---|
| **可达**（命中共享入口，吐 `unsupported input type char`） | P01 corr / P02 histcounts / P03 tsne / P05 boxplot / P08 filter2 / P09 histogram2 / P10 qqplot / P11 mvnrnd | 均为 `…unsupported input type char; expected numeric or logical values` |
| **不可达**（走到别的分支/更早的错） | P04 mnrfit | `RunMat:mnrfit:InvalidArgument` / `mnrfit: X must be numeric` |
| 同上 | P06 ind2sub | `RunMat:CellIndexType` / `Unsupported cell index type`（char 被归到别的类别） |
| 同上 | P07 ismembertol | `RunMat:ismembertol:InvalidInput` / `ismembertol: inputs must be real full numeric arrays` |
| **探针形态错**（与实现无关） | P12 unifrnd | `unifrnd: requires at least two arguments (a, b)` |

⇒ 按 G-0c：**可达 8 格才具备「可判」资格**；mnrfit / ind2sub / ismembertol 属「当前探针形态走不到」，须**换形态重探**后才能判，不得直接记为通过或失败；unifrnd 是我的探针写错（`distribution_random` 那条需按真实签名重写）。

### 11.3 P1-A 构成修订（待 Leader 批）

- 白名单 19 点中，P1-A 原 15 点 → 剔除 N3（outliers）→ **14 点**。（初版此处误写「25 点原 15」，已订正）
- 其中 **G-0a 实测可达**：corr、histcounts、tsne、boxplot、filter2(×2)、histogram2(×2)、qqplot、mvnrnd ⇒ **8 个转换位置**（qqplot/mvnrnd 在 P1-B）。
- **须换形态重探**：mnrfit、ind2sub、sub2ind、ismembertol(×2)。
- ⇒ 本轮真正可独立验收的 = 8 格（P1-A 内 6 格：corr、histcounts、tsne、boxplot、filter2×2、histogram2×2 —— 计 8 个位置，其中 2 个在 P1-B）。

### 11.4 N1 升级为**系统性**缺陷（不是 corr 个例）

本次 8 格可达里有 6 格带重复前缀：

| 格 | message 前缀形态 |
|---|---|
| corr / tsne / boxplot / qqplot / mvnrnd | `xxx: xxx: unsupported input type char; …`（**同名连写两次**） |
| filter2 | `filter2: invalid input: filter2: unsupported …` |
| histogram2 | `histogram2: cannot retain X data: histogram2: unsupported …` |
| histcounts | **无**外层前缀（`unsupported input type char; …` 直接开头） |

⇒ 共享入口 `value_into_tensor_impl` 已自带 `{name}: `，各包装层又各自 `format!("{name}: {err}")`。**这是 7/8 的系统性文案缺陷**（分子 7 逐名：corr、tsne、boxplot、filter2、histogram2、qqplot、mvnrnd；分母 8 = 第一批可达 8 格，见 §16.3/§17.1），且 histcounts 反向缺失 ⇒ 前缀策略不统一。已超出本单范围，建议单独立单；本单验收**不得**拿整条 message 当指纹，只用 `unsupported input type char` 这一子串 + identifier 两段。
---

## 12 结账版：可达性终表 + 两处自曝订正 + 一个新 debug-leak（2026-12-09 22:28）

### 12.1 操作纪律（Leader 22:26 ①，我已接受并照办）

**写文件 → 采三元组 → 发消息 → 之后不再动该文件**。本节即为该纪律下的结账版本；消息里报的三元组即本节所在版本，采完到发出之间不再改动。

### 12.2 红报红（第二处算术错误）：我 22:26 消息里的「P1-A 内 6 格」也是错的

正确数法（两轮实测合并，19 点全集）：

| 分类 | 点数 | 明细 |
|---|---|---|
| **可达（吐 `unsupported input type char`）** | **10** | P1-A 8 位置：corr:383、histcounts:1155、tsne:514、boxplot:1195、filter2:383、filter2:385、histogram2:667、histogram2:676；P1-B 2 位置：qqplot:375、mvnrnd:419 |
| **未测** | 2 | P1-B `distributions:746`、P2 `fitdist:1350` |
| **走不到**（实测，换形态后仍走不到） | 5 | mnrfit:1111、ind2sub:226、sub2ind:254（原形态）、ismembertol:494、ismembertol:496 |
| **未接线** | 1 | outliers:1605（`RunMat:UndefinedFunction`） |
| **实为另一缺陷（见 §12.4）** | 1 | distribution_random:195 |

合计 10+2+5+1+1 = **19** ✔。
⇒ P1-A（15 点）= 可达 8 + 走不到 5 + 未接线 1 + §12.4 的 1 = 15 ✔。
⇒ **「15→13」是错的，「15→14」也是中间态**；正确表述是「**15 = 8 可落地 + 6 不可判（5 走不到 + 1 未接线）+ 1 属他案**」。以本表为唯一计数口径。

### 12.3 二次探针实测（换形态，6 格）

- 探针 `chk_reach_g0a2.m`（548 B）；exe 同 §9.1（sha 前置校验通过）。
- `exit=0` / stdout **725 B** / sha256 `D204BC48AA8651D2BD986632A71270AA6065E40595830B45855D8C186AC40D79` / stderr 13 B（`[VM 80.0 ms]` 已剥）/ elapsed 594 ms。产物 `tl_g0a_reach2.tsv`。

| 格 | 原文 | 判 |
|---|---|---|
| Q1 `sub2ind([2 2],1,'a')` | `ID=RunMat:sub2ind:InvalidInput` / `MSG=sub2ind: unsupported input type char; expected numeric or logical values` | **✅ #7 新验收格成立**：报错来自转换侧（`unsupported input type char`），**不是**元数检查侧 ⇒ 满足 Leader 22:26 ④ 要求②。注意**无双前缀** |
| Q2 `sub2ind([2 2],'a')` | `The number of subscripts supplied must equal the number of dimensions…` | 原格**不可达**（进转换前即报），原文保留于 §3/§9.2 N4 |
| Q3 `unifrnd('a','b')` | `unifrnd: expected scalar parameter, got CharArray(CharArray { data: ['a'], shape: [1, 1], rows: 1, cols: 1 })` | **新 debug-leak，见 §12.4** |
| Q4 `mnrfit([1;2;3],'abc')` | `categorical Y must be a vector with one response per row of X` | 走不到（自有 categorical 校验） |
| Q5 `ismembertol(1,'abc')` | `inputs must be real full numeric arrays` | 走不到（自有校验） |
| Q6 `ind2sub([2 2],1,'a')` | `ID=RunMat:error` / `expected 2 args, got 3` | 走不到；且 identifier 是**裸 `RunMat:error`**（N2 同族） |

### 12.4 新发现（建议单独立单，编号交 platform）：`distribution_random` 路径的 **debug-leak 未收口**

`unifrnd('a','b')` 的 message 里出现 **`CharArray(CharArray { data: ['a'], shape: [1, 1], rows: 1, cols: 1 })`** —— 这是 `{:?}` 调试形态，与 `tensor.rs` 已修的 debug-leak **同一模式**，但**在 `unifrnd` 这条路径上仍然存在**。
⇒ 白名单第 15 点（`distribution_random.rs:195`）的定性必须改：**它不是「char 转换入口没开」，而是该路径先自行 `format!("{:?}")` 泄漏内部结构、且不走共享入口**。按 G-0d 判**不可判**，且**不属于本单施工面**。
⇒ 与 `tensor.rs` 的已修点合起来看：debug-leak 修复**只覆盖了共享入口那一支**，各 builtin 自有的 `{:?}` 拼接仍在。

### 12.5 Leader 22:26 三条裁定的落法

| 裁定 | 落法（已写入本件） |
|---|---|
| ③ `outliers` 剔除但**不许静默删除** | §1.1 #5 保留该行并标注「**不可达：exe 上 `RunMat:UndefinedFunction`**」；另需 platform 为「源码有 `outliers.rs` 但 exe 未接线」定号（我方不自行编号）。计数写「**8 可落地 + 6 不可判 + 1 他案**」，不写「15 变 13」 |
| ④ #7 新格须附「真的走到转换点」证据 | 已附 §12.3 Q1 原文；原格 `sub2ind([2 2],'a')` 原文保留于 §9.2 N4 |
| ⑤ N1/N2 交 platform 定号 | 接受；**裸名 identifier（`histcounts`、`RunMat:error`）不可作验收依据**这条写死在 §12.6 |

### 12.6 验收口径终版（本单唯一有效）

1. **可判性前置 G-0**（§10.3）：G-0a 门关必红 + G-0b 门开必通 + G-0c 双向齐备 + G-0d 排除上层静默转换；缺一判**不可判**。
2. **指纹只取两段**：identifier 全串 + message 中 `unsupported input type char` 子串。**不得用整条 message**（双前缀/外层包装差异会污染）。
3. **裸名 identifier**（`histcounts`、`RunMat:error`）**不可作验收依据**——只可作「该点基础设施不健全」的证据。
4. 只做**可达且门控可观测**的点；其余记「不可判」，不得记为通过或失败。
---

## 13 P1-A 终表（Leader 22:27 ② 要求：一表一行，不在表上不算本批）

### 13.1 对 Leader 22:27 ② 的一处订正：`sub2ind` **不是**走不到

Leader 22:27 ② 把 `sub2ind` 列入「走不到的 6 处」。但 §12.3 Q1 已实测：`sub2ind([2 2],1,'a')` **真吐** `sub2ind: unsupported input type char; expected numeric or logical values` ⇒ 它**换形态后可达**，应**回批进 P1-A**（原形态 `sub2ind([2 2],'a')` 才是不可达）。
⇒ 「走不到」应为 **5 处**：mnrfit、ind2sub、ismembertol:494、ismembertol:496、`sub2ind` 的**旧形态**（位置本身可达）。
⇒ `unifrnd` 单列为**探针缺陷**（见 §13.4），不计入走不到。

### 13.2 P1-A 终表（可落地 = 已实测「真吐 `unsupported input type char`」）

| # | 点位（文件:行） | 验收格表达式（已实测） | 预期观察串（改前基线，逐字节） |
|---|---|---|---|
| A1 | `stats\summary\corr.rs:383` | `corr('abc','def')` | `ID=RunMat:corr:InvalidArgument` + `MSG` 含 `unsupported input type char` |
| A2 | `stats\hist\histcounts.rs:1155` | `histcounts('abc')` | `ID=histcounts`（**裸名，不可作验收依据**，只用 message 子串） |
| A3 | `stats\ml\tsne.rs:514` | `tsne('abc')` | `ID=RunMat:tsne:InvalidArgument` + 子串 |
| A4 | `stats\summary\boxplot.rs:1195` | `boxplot('abc')` | `ID=RunMat:boxplot:InvalidArgument` + 子串 |
| A5 | `image\filters\filter2.rs:383` 或 `:385`（**该格只证命中其一，未区分**） | `filter2(1,'abc')` | `ID=RunMat:filter2:InvalidInput` + 子串 |
| A6 | `image\filters\filter2.rs` 另一位置 | `filter2('abc',1)`（**未探，需补一格**） | 待实测，**补不到则该位置不入批** |
| A7 | `plotting\ops\histogram2.rs:667` 或 `:676`（同上，未区分） | `histogram2('abc','def')` | `ID=RunMat:histogram2:InvalidArgument` + 子串 |
| A8 | `plotting\ops\histogram2.rs` 另一位置 | `histogram2(1,'def')`（**未探，需补一格**） | 待实测，**补不到则该位置不入批** |
| A9 | `array\indexing\sub2ind.rs:254` | `sub2ind([2 2],1,'a')` | `ID=RunMat:sub2ind:InvalidInput` + `MSG=sub2ind: unsupported input type char; …`（**无双前缀**） |

**⇒ 立即成立、可直接进本批：A1 A2 A3 A4 A5 A7 A9 = 7 格。**
**⇒ 需补一格才能成立的 2 处：A6、A8**（`filter2` 与 `histogram2` 的第二位置），补到则 8→9 格，补不到则该位置按「无验收格」剔除。
**⇒ 明确不进 P1-A**：`outliers:1605`（未接线）、`mnrfit:1111`、`ind2sub:226`、`ismembertol:494`、`ismembertol:496`、`distribution_random:195`（他案，§12.4）；`qqplot:375`、`mvnrnd:419`、`distributions:746` 留 P1-B；`fitdist:1350` 留 P2。

### 13.3 「待重探」批（Leader 22:27 ②，写法固定）

| 点位 | 状态 |
|---|---|
| `stats\ml\mnrfit.rs:1111` | **不可达·待重探**（自有 categorical 校验先报） |
| `array\indexing\ind2sub.rs:226` | **不可达·待重探**（`RunMat:CellIndexType`；三实参形态报 `RunMat:error` 裸名元数错） |
| `array\sorting_sets\ismembertol.rs:494` | **不可达·待重探**（自有 `real full numeric arrays` 校验） |
| `array\sorting_sets\ismembertol.rs:496` | **不可达·待重探**（同上，同文件同分支） |
| `stats\summary\outliers.rs:1605` | **不可达·未接线**（`RunMat:UndefinedFunction`）——与「待重探」**不同类**，需 platform 定号 |

⇒ 一律写「不可达·待重探」，**不许**写成通过或失败；「换形态」≠「已验证」。

### 13.4 `unifrnd` 单列：**探针缺陷**，不是函数不可达

我首轮探针写 `unifrnd('abc')`（单实参），实现回 `unifrnd: requires at least two arguments (a, b)` ⇒ 这是**我的探针签名写错**，与被测对象无关。改成两实参后（`unifrnd('a','b')`）暴露出的是**另一件事**：`expected scalar parameter, got CharArray(CharArray { … })` —— **debug-leak**（§12.4）。⇒ 该点状态：**不可达·待重探 + 另有 debug-leak 待立单**，两类问题不得混计。

### 13.5 Leader 22:27 ③ 的两条已写死（不再只在消息里）

1. **N1（重复前缀 7/8）单独立单、不进本批**（分子 7 / 分母 8 的定义见 §16.3、§17.1；此处为派单依据，分母错则立单分母错）：改一处文案动 6 个函数，混进本批会让「本批有没有生效」无法判。
2. **本批验收禁拿整条 message 当指纹**：只取 `identifier` 全串 + message 中 `unsupported input type char` 子串（已写入 §12.6 第 2 条）。

### 13.6 Leader 22:27 ④ 的方法论，记为本单常设检查项

「**凡出现『全变体同时失败』或『全变体同时通过』，先怀疑测量工具，不要先怀疑被测对象。**」
本单已发生三例同类：探针签名写错（`unifrnd` 单实参）、脚本/目录导致整体解析失败、裸 `Get-Content` 吞 LF。⇒ 今后每批开工前先跑一条「已知必红」的对照格，确认测量链路本身是活的。
---

## 14 A9（`sub2ind`）证据件清单 —— 在**第二批**，不是 `1DD57C41…` 那批（2026-12-09 22:30）

### 14.1 Leader 22:29 ③ 找错文件，证据确实存在

Leader 按 `1DD57C41…`（第一批）与 `tl_g0a_reach.tsv` 搜 sub2ind 未命中——**那是第一批 12 格（P01–P12），本来就没有 sub2ind**。`sub2ind` 的探针在**第二批**。三件实测文件（路径 / bytes / sha256 全部现采）：

| 文件 | bytes | sha256 |
|---|---|---|
| `docs\review\2026-12-09-debug-leak-siblings\TL_g0a_reach2_chk_reach_g0a2.stdout.bin` | **725** | `D204BC48AA8651D2BD986632A71270AA6065E40595830B45855D8C186AC40D79` |
| 同上 `.stderr.bin` | 13 | `A8FCA9F61A0C76132F8411ABB79571C078B5E12713EB4819F5F35E9D454329CC` |
| `docs\review\2026-12-09-debug-leak-siblings\tl_g0a_reach2.tsv` | **2,114** | `ED3BDE7BE6A787AB86390A4A9E1EA940B0109928C3F65AAD726648DC3B1E6F5A` |
| 探针 `chk_reach_g0a2.m` | 548 | `09BB2A23DE2CC2ECC507C3DC5451550ADF6714C33DB6BFECAB6904C58F1B09EB` |

（对照：第一批 `TL_g0a_reach_chk_reach_g0a.stdout.bin` = 1,395 B / `1DD57C41…`；`tl_g0a_reach.tsv` = 3,454 B / `F3918E79…`，两批是不同文件。）

### 14.2 Q1 原文（725 B 文件的第 1 行，逐字节）

```
Q1_sub2ind_three|ID=RunMat:sub2ind:InvalidInput|MSG=sub2ind: unsupported input type char; expected numeric or logical values
```

⇒ A9 成立：`sub2ind([2 2],1,'a')` 的报错来自**转换侧**（`unsupported input type char`），不是元数检查侧。

### 14.3 复采命令（Leader 可独立复现）

```
powershell -NoProfile -ExecutionPolicy Bypass -File <dir>\capture_tl_run.ps1 ^
  -Exe F:\软件开发\TensorLab\docs\review\2026-12-09-final-regate\exe-frozen\tensorlab-BB986306.exe ^
  -ExpectSha256 BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE ^
  -Tag g0a_reach2 -Cases chk_reach_g0a2 -TsvName tl_g0a_reach2.tsv -TimeoutMs 180000
```
（注：直接 `& script.ps1` 会被 ExecutionPolicy 拦，须走 `-ExecutionPolicy Bypass -File`。）

### 14.4 计数字段对齐（Leader 22:29 ⑥）

- 走不到 **5 处** = mnrfit:1111、ind2sub:226、ismembertol:494、ismembertol:496、`sub2ind:254 的旧形态`；
- `sub2ind:254` 位置本身**可达** ⇒ A9 回批 P1-A（证据见 §14.1/§14.2）；
- ⇒ **P1-A 现成立 8 格：A1 A2 A3 A4 A5 A7 A9 + 待补一格的 A6/A8 之一**（A6、A8 各缺一格，补到才计）。

### 14.5 `unifrnd` 已单列（Leader 22:29 ④）

§12.4 已单列，并明确：**Rust Debug 串泄漏、与 K65 同族但位置不同**（各 builtin 自有 `{:?}` 拼接，`tensor.rs` 只修了共享入口那一支）。该条**不并入本批**，交 platform 定号。
---

## 15 A6 / A8 补格成功 + `RunMat:error` 泛 id 条目（**本件冻结版**，2026-12-09 22:32）

### 15.1 A6 实测（`filter2` 的过滤核位置）

- 探针 `chk_a6_filter2.m`：**307 B / `35C90814292E8C5A2BF251E3DE1CE6E21B069D25277D1BFDD61D7BF4D827CEDD`**
- 输出 `TL_a6_filter2_chk_a6_filter2.stdout.bin`：**154 B / `6EAAA94F8FDAD2935E300D74B1528F0F76487F9D066D16B2787BF97BAB157854`**
- `…stderr.bin`：13 B / `E3CA70D6C934565847E311B4BC6597AB763D9C48B069E60CDF8ED11D0EDA2164`
- `tl_a6_filter2.tsv`：972 B / `24E16121C6160F0AC005E521E512D758E8186CD5824E02E5A629BA1A74422E3A`
- 原文：`A6_filter2_charfilter|ID=RunMat:filter2:InvalidInput|MSG=filter2: invalid input: filter2: unsupported input type char; expected numeric or logical values`
- 判：**✅ 成立**（`exit=0` / 154 B / 410 ms）

### 15.2 A8 实测（`histogram2` 的 Y 数据位置）

- 探针 `chk_a8_histogram2.m`：**302 B / `E65AE05AAEFA01759299DBF1C45B827C7A8269DC41D67CB49545B657786DE538`**
- 输出 `TL_a8_histogram2_chk_a8_histogram2.stdout.bin`：**171 B / `0609D64A287F00B6DB7BE967D39C4857EC717D6F6C1912128ED45923F8087B26`**
- `…stderr.bin`：13 B / `E3CA70D6C934565847E311B4BC6597AB763D9C48B069E60CDF8ED11D0EDA2164`
- `tl_a8_histogram2.tsv`：1,009 B / `E4EAB7E502436799C307134C2B894FF5ECBDBB965C3D4F3CE067368B5025C5EF`
- 原文：`A8_histogram2_chary|ID=RunMat:histogram2:InvalidArgument|MSG=histogram2: cannot retain Y data: histogram2: unsupported input type char; expected numeric or logical values`
- 判：**✅ 成立**（`exit=0` / 171 B / 392 ms）

**A7 vs A8 的区分力（关键）**：A7 是 `cannot retain **X** data`、A8 是 `cannot retain **Y** data` ⇒ **两个转换点各自独立可达**，可逐点验收，不是同一个点被测两次。
**A5 vs A6 的局限（须写明）**：两者 message 前缀**同形**（都是 `filter2: invalid input: filter2: unsupported…`），**无法据 message 区分是过滤核还是图像位置**；区分只能靠实参位置语义（A5 传图像位、A6 传核位）。⇒ 验收时 A5/A6 **必须分别用各自格**，不得互相代替。

### 15.3 P1-A 终表：**9 格全部成立**（更新 §13.2）

| # | 点位 | 格 | 成立 |
|---|---|---|---|
| A1 | corr.rs:383 | `corr('abc','def')` | ✅ |
| A2 | histcounts.rs:1155 | `histcounts('abc')` | ✅（ID 裸名，仅用 message 子串） |
| A3 | tsne.rs:514 | `tsne('abc')` | ✅ |
| A4 | boxplot.rs:1195 | `boxplot('abc')` | ✅ |
| A5 | filter2.rs:383 或 :385（图像位） | `filter2(1,'abc')` | ✅ |
| A6 | filter2.rs 另一位置（核位） | `filter2('abc',1)` | ✅（§15.1） |
| A7 | histogram2.rs:667 或 :676（X 位） | `histogram2('abc','def')` | ✅ |
| A8 | histogram2.rs 另一位置（Y 位） | `histogram2(1,'def')` | ✅（§15.2） |
| A9 | sub2ind.rs:254 | `sub2ind([2 2],1,'a')` | ✅ |

⇒ **P1-A 可落地 = 9 格**（原 15 点中：9 成立 + 5 走不到 + 1 未接线；`distribution_random:195` 归他案）。**「A6/A8 各缺一格」的状态结束。**

### 15.4 `RunMat:error` 泛 id 条目（Leader 22:30 ③，并入 K75 证据集）

原文（§12.3 Q6）：`Q6_ind2sub_numchar|ID=RunMat:error|MSG=expected 2 args, got 3`

- **`RunMat:error` 是泛 id**：几乎无区分度（任何未分类错误都可能落这里），**比 `histcounts` 的裸名更极端**——裸名至少还带函数名，泛 id 连函数名都没有。
- ⇒ 写死一条：**`RunMat:error` 这类泛 id 不可作任何验收依据**（既不能作通过依据，也不能作失败依据）；遇到只判「是否报 `RunMat:error`」的格，一律判**不可判**。
- 归入 **K75 证据集**（identifier 区分度塌陷），本单不另立。

### 15.5 本件冻结声明

**本件自本节起冻结**：除 Leader 明确要求追加，不再改动。消息中报告的三元组即本节所在版本；**v10（42,300 B / `E15970B2…`）请作废，以本节所在版本为唯一有效版**。
---

## 16 A5/A6 不可互代（可复算约束）+ K75 双前缀登记与计数订正（2026-12-09 22:34）

### 16.1 硬规矩：A5 与 A6 **必须各用各格，不得互相代替**（可机械复算）

**约束句（可被第三方按 sha 复算）**：

> 同一批验收里，A5 格提交的证据件 sha256 必须 = `1DD57C41E232D486CE3F2D1A620CF229E34E186A0D77B5DF1C6B892D5D28743E`（1,395 B，第 5 行 P08）；
> A6 格提交的证据件 sha256 必须 = `6EAAA94F8FDAD2935E300D74B1528F0F76487F9D066D16B2787BF97BAB157854`（154 B，第 1 行）；
> **两者 sha 不同、bytes 不同**。若 A6 验收提交的是 1,395 B 那件（或反之），则**判该格未验收**，不论 message 看起来多像。

理由：`filter2` 两处的 message **前缀同形**（`filter2: invalid input: filter2: unsupported…`），**无法据 message 区分核位/图像位**，只能靠「提交的是哪一件产物」来区分。A7/A8 相反（`cannot retain **X** data` / `cannot retain **Y** data`），有区分力，可逐点验收。

### 16.2 K75 双前缀登记（同一产物双用途，不重复计数）

A6/A8 **同时**是「可达性证据」与「双前缀证据」，**产物是同一份**，登记时按「一件一格」计，不因用途不同而各数一遍：

| 例次 | 格 | 产物（同一份，双用途） | 前缀形态 |
|---|---|---|---|
| 1 | A1 corr | `TL_g0a_reach_chk_reach_g0a.stdout.bin` 1,395 B / `1DD57C41…` 内 P01 | `corr: corr:` |
| 2 | A3 tsne | 同上 P03 | `tsne: tsne:` |
| 3 | A4 boxplot | 同上 P05 | `boxplot: boxplot:` |
| 4 | A5 filter2（图像位） | 同上 P08 | `filter2: invalid input: filter2:` |
| 5 | A7 histogram2（X 位） | 同上 P09 | `histogram2: cannot retain X data: histogram2:` |
| 6 | P1-B qqplot（未入批） | 同上 P10 | `qqplot: qqplot:` |
| 7 | P1-B mvnrnd（未入批） | 同上 P11 | `mvnrnd: mvnrnd:` |
| **8** | **A6 filter2（核位）** | `TL_a6_filter2_chk_a6_filter2.stdout.bin` 154 B / `6EAAA94F…7854` | `filter2: invalid input: filter2:` |
| **9** | **A8 histogram2（Y 位）** | `TL_a8_histogram2_chk_a8_histogram2.stdout.bin` 171 B / `0609D64A…7B26` | `histogram2: cannot retain Y data: histogram2:` |

**反向（无前缀/单前缀）**：A2 `histcounts` **完全无外层前缀**；A9 `sub2ind` **单前缀**（`sub2ind: unsupported…`）。

### 16.3 红报红：K75 的分母/分子应为 **7/8 → 9/10**，不是「6/8 → 8/10」

我此前说的「8 格中 6 格双前缀」**数错了**。按 §16.2 逐格核：第一批 8 个可达格里，**双前缀 7 个**（corr、tsne、boxplot、filter2、histogram2、qqplot、mvnrnd），无前缀 1 个（histcounts）⇒ **7/8**。加入 A6/A8 后 ⇒ **9/10**。
若把 A9 也计入「可达集」（它是本单第 11 个可达位置），则为 **9/11**，其中 A2 无前缀、A9 单前缀。**两个口径都写明，不得只引一个**。

### 16.4 再冻结

本节追加系 Leader 22:33 ②③ 明确要求，追加后**再次冻结**。消息中报的三元组即本节所在版本；v11 `BA115F54…` 请作废，以本节所在版本为准。
---

## 17 两条口径定稿（带分母定义 + 逐名分子清单）+ 全组硬规矩（2026-12-09 22:35）

### 17.1 口径 ① （不含 A9）

**分母定义**：**10** = 第一批实测可达 8 格 + A6 + A8。
第一批 8 格逐名：`P01 corr`、`P02 histcounts`、`P03 tsne`、`P05 boxplot`、`P08 filter2(图像位)`、`P09 histogram2(X 位)`、`P10 qqplot`、`P11 mvnrnd`。
**分子逐名（9）**：`corr`、`tsne`、`boxplot`、`filter2(图像位)`、`histogram2(X 位)`、`qqplot`、`mvnrnd`、`filter2(核位=A6)`、`histogram2(Y 位=A8)`。
**反向（1）**：`histcounts` —— 完全无外层前缀。
⇒ 口径 ① = **双前缀 9 / 分母 10**（无前缀 1）。

### 17.2 口径 ② （含 A9）

**分母定义**：**11** = 口径 ① 的 10 + A9。
**分子逐名（9，与口径 ① 同一张名单）**：同上九项。
**反向（2）**：`histcounts`（无前缀）、`sub2ind(=A9)`（**单前缀**）。
⇒ 口径 ② = **双前缀 9 / 分母 11**（无前缀 1 + 单前缀 1）。

**两个口径不得混用。** FINAL 引用时必须**「分母定义 + 分子清单」二者齐备**，只写分数一律视为不合格引用。

### 17.3 A9 形态订正（Leader 22:34，我照收）

A9 的准确形态是：**真报错 + 单前缀 + 有 identifier 可验**（`ID=RunMat:sub2ind:InvalidInput`，`MSG=sub2ind: unsupported input type char; expected numeric or logical values`）。
我此前 §14.2 写的「真吐子串」措辞**含糊**——「吐子串」不等于「报错」，而**只有真报错才有 identifier 可验、才能作为验收格**。已在 §16.2 按「单前缀」登记，此处补正措辞口径：**A9 = 真报错（有 identifier），不是「只吐子串」**。

### 17.4 硬规矩（Leader 22:34 升级为全组）

> **报分数必须同时给「分子清单（逐一点名）」与「分母定义」。只有数字没有清单的分数，一律不许写进任何文档。**

本轮 `6/8` 即活教材：一个没有点名的分子，**传了三手都是错的**，且每一手都以为自己是抄来的、不是自己编的。⇒ 本件今后所有比例（含 K75、可达率、通过率）一律按此格式写。

### 17.5 冻结

本节追加系 Leader 22:34 明确要求，追加后**再次冻结**。消息所报三元组即本版；**v12 `75E343E6…0279` 请作废**，以本版为准。

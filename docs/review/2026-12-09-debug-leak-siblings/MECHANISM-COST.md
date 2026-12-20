# 机制代价表（MECHANISM-COST）

- 生成：2026-12-10 07:2x，runtime-lead。属**记录性动作**（Leader 07:22 批准建档），**不涉判据、不写码、未开窗口、未改任何源码**。
- 冻结关系：`WHITELIST-FINAL-TABLE-V2.md`（11,146 B / `A84B4998CCA88AACEE1DF7FECDF1AAD00FCDD35ED86933EECB187218B91C334D`）是「机制裁决前的施工面」，**保持冻结、本件不往里加**。
- 取向身份（沿用）：**A ＋ 门控默认保持关门**，标签「**Leader 调度决定（用户未裁，可随时推翻）**」。
- 计数纪律：每个数带**命令 + 口径**；凡未实测一律写「**未测量**」，本件不使用任何模糊量级措辞。

---

## 1 现状机制（裁决的前提事实）

| 事实 | 原文位置 |
|---|---|
| 开关唯一判据是**模式档**，不是 id | `runmat-parser\src\options.rs:3-12` `enum CompatMode { RunMat, Matlab(默认), Strict }`；`:36-38` `matches!(self, Self::RunMat)` |
| 落地为**单一全局布尔**，默认 false | `runmat-runtime\src\compatibility.rs:19-21` `Cell::new(false)`；`:48-67` `ensure_builtin_extension_enabled` 只读 `extension.mode`（枚举仅 `RunMatOnly` 一个变体）+ 该布尔 |
| descriptor **已自带 `id`** | `runmat-builtins\src\catalog\extension.rs:9-14` `BuiltinExtensionDescriptor { id: &'static str, mode, description, error_identifier }` |
| TensorLab 侧**硬编码 Matlab 档** | `crates\tl-kernel\src\lib.rs:217` `CompatMode::Matlab`；`crates\` 全域 `set_runmat_extensions_enabled` **0 命中** |

⇒ **门开态在 `tensorlab.exe` 上当前不可达；A 的「逐格可开」无载体，A 与 B 在验收上等价。**

## 2 四个方向的代价（只列代价，不推荐、不代选）

| 方向 | 要动什么 | 量 | 跨层 | 关键后果 |
|---|---|---|---|---|
| **(a)** `CompatMode` 通到可配置 | `apps\tl-cli\src\main.rs:24`（手工 `env::args`，**无 clap**；已有 `--no-jit` `:60`、`--aot` `:61`、`--timeout-ms` `:89` 形态）+ `crates\tl-kernel\src\lib.rs:217`（全仓唯一生产点）；runmat 侧 **0 行** | 3 个可查改动点（约 3–6 行；**实际 diff 行数未测量**） | L3–L5 + L8，**不进 L0–L2** | 仍是**全局单布尔 ⇒ 一开全开**；19 点新分支与现网 char builtin 同时生效；**A 的逐格验收照样拿不到** |
| **(b)** descriptor 按 id 开 | `compatibility.rs` 载体（`Cell<bool>`→id 集合）+ `:48-67` 判定改「id ∈ 已启用集合」+ runmat-core 6 处透传（`session\config.rs:12`、`:136`、`session\compile.rs:1022`、`session\run.rs:205`、`:662`、`session\executable.rs:543`）+ TensorLab 1–2 处；**descriptor 与常量 0 处改动**（`id` 现成）；载体内 `ensure_*` 调用点**免改**（签名不变） | 6 区域 + 6 处透传 + 1–2 处宿主；**实际 diff 行数未测量** | runmat-builtins → runtime → core → tl-kernel →（tl-cli）＝ **4 层 + 2 个 app，含 L0–L2** | 才使「逐格开」成立；须跨层裁 |
| **(b) 独有失败模式** | 若两块不同功能的 descriptor 由宏/变量最终组装出**同一 id**，按 id 开 ⇒ **互相带开**（开 A 顺带开 B） | — | — | **(a)/(c)/(d) 都没有此模式**：(a)/(c) 是全开或单描述符，(d) 不开门。选 (b) 的人要背这条；其量化依据见 §4.2 的 28 块「未测量」 |
| **(c)** 本批按 B 落地，A 待机制具备（≡ 下文 **D2**） | **11 点**（Leader 08:00 定：另 8 点无验收格，不改；A 取消后 19 点基数不再适用），单一 descriptor | 11 处门控 + 9 组数组（6 扩 + 3 新立）+ 1 条 descriptor + 1 行 re-export，逐项见 §2.1.1 | L3–L5 | 注册 1 条、identifier 统一；**失去逐点区分度**，且 identifier 一旦进文档/用例，后续拆分很贵 |
| **(d)**（**本行措辞已废**） | 旧表述「19 点静态改动 + 门关回归」与其零改动读法自相矛盾（Leader 08:00 认此为其列选项之误） | 旧表述不再作为可选项引用 | — | (d) 已拆为 §2.1.2 的 **D1 零改动** 与 **D2 静态门控（≡(c)）** 两档；**D3 判死**（门关态必变，与「门关态逐字未变」口径矛盾） |

> **档位（Leader 08:00 定，可推翻）**：**(a) ／ (b) ／ (c≡D2) ／ D1** 四档；D3 判死。(c)/(d) 逐项落地清单（`文件:行`／验收格／窗口）见 §2.1，裁决记录见 §2.1.3。

## 2.1 (c) / (d) 落地清单核对（Leader 07:57 指派；只读核对，仅补记本节）

口径：每项必须有 ①要改的 `文件:行` ②改后靠哪些格验收 ③占窗口多久（估不出写「未测量」）。行号均为**改前现值**（新增行为「新增」，不给假行号）。数组长度取自 `const <名>: [BuiltinExtensionDescriptor; N]` 声明行。

### 2.1.1 (c) 本批按 B 落地（单一 descriptor 供全批共用）

**① descriptor 与装配**

| 项 | 文件:行 | 现状（实测） | 改动形态 |
|---|---|---|---|
| descriptor 定义 | `runmat-builtins\src\catalog\extension.rs:16-21`（先例 `SPARSE_INTEGER_EXTENSION`） | 只有 sparse 一条，无 char 用 descriptor | 同文件**追加 1 条**（字面 id 新名、`mode: RunMatOnly`、`error_identifier` 全批统一 1 个）；(c) 全部 11 点**共用这一条**，故定义点唯一 |
| re-export | `runmat-runtime\src\compatibility.rs:5`（`pub use runmat_builtins::{SPARSE_EXTENSIONS, SPARSE_INTEGER_EXTENSION};`） | 先例 | 加 1 个名字 |
| 门控判定 | `runmat-runtime\src\compatibility.rs:48-67` `ensure_builtin_extension_enabled` | 现成，签名不变 | **0 行**（(c) 不按 id 判，仍读全局布尔） |

**② 11 个可达点的入口门控 + 该文件既有 extensions 数组**（门控形态先例 `math\elementwise\conj.rs:166-170`）

| # | 点名 | 入口 `文件:行` | 该文件既有 `*_EXTENSIONS` 数组（实测） | 数组改动 |
|---|---|---|---|---|
| 1 | `corr` | `stats\summary\corr.rs:383` | `CORR_EXTENSIONS:151` 长度 **2** | 2→3 |
| 2 | `histcounts` | `stats\hist\histcounts.rs:1155` | **无数组**（`:291` 只有 `descriptor(...)`，无 `extensions(` 行） | **新立 1 组** + `:291` 加 `extensions(...)` 行 |
| 3 | `tsne` | `stats\ml\tsne.rs:514` | `TSNE_EXTENSIONS:47` 长度 **3** | 3→4 |
| 4 | `boxplot` | `stats\summary\boxplot.rs:1195` | `BOXPLOT_EXTENSIONS:178` 长度 **7** | 7→8 |
| 5 | `filter2`（图像位） | `image\filters\filter2.rs:383` | `FILTER2_EXTENSIONS:93` 长度 **5** | 5→6（与 #6 共用，只加 1） |
| 6 | `filter2`（核位） | `image\filters\filter2.rs:385` | 同上 | 同上 |
| 7 | `histogram2`（X 位） | `plotting\ops\histogram2.rs:667` | **无数组**（`:374` 无 `extensions(` 行） | **新立 1 组** + `:374` 加 `extensions(...)` 行 |
| 8 | `histogram2`（Y 位） | `plotting\ops\histogram2.rs:676` | 同上 | 同上（与 #7 共用，只加 1） |
| 9 | `sub2ind` | `array\indexing\sub2ind.rs:254` | **无数组**（`:228` 无 `extensions(` 行） | **新立 1 组** + `:228` 加 `extensions(...)` 行 |
| 10 | `qqplot` | `stats\summary\qqplot.rs:375` | `QQPLOT_EXTENSIONS:164` 长度 **4** | 4→5 |
| 11 | `mvnrnd` | `stats\random\mvnrnd.rs:419` | `EXTENSIONS:57` 长度 **5** | 5→6 |

**计数（分母带定义 + 分子逐名）**：门控点 **11** ＝ 上表 11 行（每点各一处入口，filter2/histogram2 的双位**不合并**）；数组组 **9** ＝ 既有数组扩 1 的 **6** 组（`corr`、`tsne`、`boxplot`、`filter2`、`qqplot`、`mvnrnd`）+ 新立 **3** 组（`histcounts`、`histogram2`、`sub2ind`）⇒ 11 − 2 = 9，闭合（filter2 两点共 1 组、histogram2 两点共 1 组）。

**③ 留档·本批不施工**：把另 8 点也纳入时的清单（Leader 08:00 定 (c) 只取 11 点——**无验收格＝无法验收＝写了不能证明**，且「静态落地、未验」这种状态一旦进交付清单，后来者会当已完成读；19 点基数继承自 A 方案，**A 取消后 19 点不再适用**。本节仅留档，不得作为施工依据）

| # | 点名 | 入口 `文件:行` | 数组（实测） | 数组改动 |
|---|---|---|---|---|
| 12 | `mnrfit` | `stats\ml\mnrfit.rs:1111` | `EXTENSIONS:69` 长度 **7**（`:337` 已有 `extensions(...)` 调用） | 7→8 |
| 13 | `ind2sub` | `array\indexing\ind2sub.rs:226` | **无数组** | **新立 1 组** + 其 descriptor 加 `extensions(...)` 行 |
| 14/15 | `ismembertol`（两入口） | `array\sorting_sets\ismembertol.rs:494` / `:496` | `EXTENSIONS:235` 长度 **6**（`:429` 有调用） | 6→7（共用，只加 1） |
| 16 | `outliers` | `stats\summary\outliers.rs:1605` | `ISOUTLIER_EXTENSIONS:247` 长 **7** / `FILLOUTLIERS_EXTENSIONS:368` 长 **4**（`:536`/`:714` 有调用） | 该点属哪组**未测量**；且该函数**未接线**（`RunMat:UndefinedFunction`）⇒ 改了也不可见 |
| 17 | `distributions` | `stats\summary\distributions.rs:746` | 该文件 **11 组**（`:668`[4]、`:1404`[3]、`:1499`[3]、`:1648`[3]、`:1771`[4]、`:2050`[3]、`:2355`[5]、`:2482`[2] 等）；`:746` 行号位于 `:668` 与 `:1404` 之间 ⇒ 归第一组 | 4→5 |
| 18 | `fitdist` | `stats\summary\fitdist.rs:1350` | 4 组（`:163`[2]、`:248`[3]、`:331`[2]、`:425`[3]）；`:1350` 位于 `:425` 之后 ⇒ 归 `FITDIST_EXTENSIONS` | 3→4 |
| 19 | `distribution_random` | `stats\random\distribution_random.rs:195` | 3 组（`:363`[3]、`:695`[4]、`:1062`[4]）；`:195` 在 `:363` 前 ⇒ 归第一组 | 3→4 |

⇒ 19 点全纳入时：门控点 **19**、数组组 **17** ＝ §①的 9 + 上述 8（mnrfit 1、ind2sub 新立 1、ismembertol 1、outliers 1（待定组）、distributions 1、fitdist 1、distribution_random 1）；其中 outliers 组归属**未测量**（不影响组数，影响行号）。

**④ 验收格（这是 (c) 的关键缺口，须写进交付）**

- **门关态**：R1 11 格（A1–A9 + B1/B2）逐字三项（抛出↔不抛 / identifier 全串 / message 全串），**独立观测 10**；基准件 `BASELINE-DOOR-CLOSED.md` + `…-R2.md` 配对。
- **门开态：0 格**（`tensorlab.exe` 上不可达）⇒ **(c) 与 (d) 的验收面完全相同**，两者都无法证明「char 已可用」。
- **#12–#19 八点：无验收格 ⇒ 不改（Leader 08:00 已裁）**。理由：无格＝无法验收＝写了不能证明；「静态落地、未验」进交付清单会被后来者当已完成读。改动数因此由 19 点收为 11 点。
- **单测：11 条，Leader 08:00 批**（算加测点、不算改尺子）；先例形态 `conj.rs:629-634`（`conj_char_extension_is_compatibility_gated`）。**硬约束**：断言必须来自 **MATLAB 真值或既有基线**，**不许照当前实现抄**（本项目已踩过此坑）；某条来源说不清 ⇒ 标注「来源未定」并**不写那一条**——宁可少一条，不要一条没出处的断言。

**⑤ 占窗口**：需 **1 次全量 debug 构建**（产出被测 exe）+ 1 次 R1 复采（`.m` 侧不构建）+ 单测运行。构建耗时 **未测量**（本批唯一实测构建为 `xtask` 增量 2.57s，**不可外推到全量**）；复采耗时**未测量**。

### 2.1.2 (d) 本批只做门关态

**先消歧（核对发现的缺口，不代裁）**：(d) 有三种技术读法，落地清单不同。

| 读法 | 改动 | 验收格 | 占窗口 |
|---|---|---|---|
| **D1 零改动**：只交 R1/R2 门关态基线 | **0 处**（不动 19 点） | R1 11 格复跑一致（同基线自证，非新证据）；chars 仍不可用 | **0**（复采不构建） |
| **D2 静态落地但门恒关**：19 点换新入口 + 门控，只是不提供任何把门打开的通道 | 与 §2.1.1 ②③ **完全相同**（门控 11 或 19、数组 9 或 17、descriptor 1 条） | 同 (c)：门关态 11 格逐字不变；门开 0 格 | 1 次全量 debug 构建，耗时**未测量** |
| **D3 换入口但不加门控**（char 直接进转换） | 只换 11/19 处转换调用 | **门关态必变**（11 格由「必抛」变「不抛」）⇒ 与本批交付口径「门关态逐字未变」**直接矛盾** | — |

- **事实**：D3 与既定交付口径矛盾，不能作为 (d)；**D2 与 (c) 在改动清单和验收面上一模一样，差别只在「是否声明留门」**；旧 (d) 表述与 D1 **冲突**。
- **已裁（Leader 08:00）**：**D3 判死**；档位定为 **(a) / (b) / (c≡D2) / D1** 四档；(d) 一词废止，见 §2.1.3。

### 2.1.3 裁决记录（Leader 08:00；身份＝Leader 决策，可推翻）

| # | 事项 | 裁决 | 理由（Leader 给的原话要点） |
|---|---|---|---|
| 1 | (d) 歧义 | 四档定为 **(a)/(b)/(c≡D2)/D1**；**D3 判死**；(d) 一词废止 | 旧「(d) 19 点静态改动」与其零改动读法自相矛盾，**属 Leader 列选项之误**，非执行偏差 |
| 2 | (c) 取几点 | **11 点，不取 19 点** | 无验收格 ⇒ 无法验收 ⇒ 写了不能证明；「静态落地、未验」一旦进交付清单，后来者会当已完成读；19 点继承自 A，**A 取消后 19 点不再适用** |
| 3 | 单测 11 条 | **批**：算加测点、**不算改尺子** | 硬约束：断言须来自 **MATLAB 真值或既有基线**，**禁照当前实现抄**；某条来源说不清 ⇒ 标「来源未定」并**不写该条** |
| 4 | 计数复核 | 11 门控 − 2（`filter2`、`histogram2` 各双位共 1 组）= **9** 数组（6 既有 + 3 新立） | Leader 独立核过，与本件一致 |

- **本批施工面（收口后）**：11 处门控 + 9 组数组 + 1 条 descriptor + 1 行 re-export + 11 条门控单测；另 8 点**留档不动**。
- **未变**：源码未动、未构建、`WHITELIST-FINAL-TABLE-V2.md` 冻结、步骤 3 不落地；构建须 Leader 明确批，窗口当前被 numeric 占用。

## 3 第 7 行 · vendor 分叉长期成本（Leader 07:21 补充，用户侧硬成本）

- (b) 改的是 runmat **公共接口**（载体语义 + `ensure_*` 判定），不是内部实现细节。
- `third_party\runmat` **当前带未提交改动**：`runmat-runtime\src\builtins\common\tensor.rs` 为 ` M`（debug-leak 修复），受禁则保护、**不许 checkout / restore / stash**。
- ⇒ 上游每次升级需对**两处**做三方合并：①既有 debug-leak 修复 ②本次接口改动；且本地**无已提交基线可比**（HEAD=64ac33b 不含该修复），**冲突面未测量**。
- 对比：(a) 只在 `tl-*` 侧动、**不碰 vendor** ⇒ 本条成本 (b) 独有。

## 4 `id` 唯一性普查（(b) 的安全前提；Leader 07:22 要求，动码前必做）

### 4.1 命令与口径

```powershell
# 口径：以 BuiltinExtensionDescriptor 结构体字面量为单位；只在两个 src 树下扫
$rx   = [regex]::new('BuiltinExtensionDescriptor\s*\{(?<body>[^}]*)\}', 'Singleline')
$rxId = [regex]::new('id\s*:\s*"(?<id>[^"]*)"')
# 对每个 .rs 全文匹配，取 body 内的字面 id 字符串；两个树分别统计，再取并集查重
Get-ChildItem -LiteralPath third_party\runmat\runmat-builtins\src -Recurse -Filter *.rs
Get-ChildItem -LiteralPath third_party\runmat\runmat-runtime\src  -Recurse -Filter *.rs
```

**两个不能混用的口径**（这是本件的强制措辞）：
- 口径①「`*_EXTENSION(S)` **常量声明**数」：`runmat-builtins\src` = **16**（10 单数 + 6 数组）；`runmat-runtime\src` = **506**。
- 口径②「**descriptor 字面量**数」（本节用的）：见 4.2。**任何引用 descriptor 数量的地方必须带口径。**

### 4.2 结果

| 口径② 统计 | `runmat-builtins\src` | `runmat-runtime\src` | 两树并集 |
|---|---|---|---|
| descriptor 字面量块 | 11 | 1,177 | 1,188 |
| 其中**字面 id 字符串**可静态取出 | 10 | 1,149 | **1,159** |
| **唯一 id 数** | 10 | 1,149 | **1,159** |
| **重复 id 组** | 0 | 0 | **0** |
| 取不到字面 id | 1 | 28 | **29** |

- 取不到字面 id 的 29 块里，**1 块是结构体定义自身**（`runmat-builtins\src\catalog\extension.rs:9`，正则误命中，非 descriptor 实例）。
- 其余 **28 块是宏/变量生成 id**，静态扫不到取值，逐条点名（文件:行）：
  `io\filetext\fclose.rs:34`、`io\filetext\fgets.rs:31`、`math\ode\common.rs:21/:28/:35/:42/:49/:56`（6 块）、`math\optim\linprog.rs:29`、`math\reduction\moving.rs:377/:953/:961`、`math\reduction\topk.rs:408`、`math\signal\fir1.rs:167`、`math\signal\freqz.rs:229`、`missing\mod.rs:453`、`stats\ml\linear_model.rs:284`、`stats\summary\descriptive.rs:244/:250`、`stats\summary\distributions.rs:644/:650/:656/:662`、`stats\summary\order_stats.rs:174/:181`、`strings\text_analytics\documents.rs:408`、`strings\transform\compat.rs:333/:463`

### 4.3 结论（分「已实测」与「不可判」两部分）

- **已实测**：能静态取到字面 id 的 **1,159** 条，**唯一 1,159**，**重复 0**（0 组）。
- **不可判（未测量）**：上述 **28** 块的 id 由 `concat!` / 格式串 / 变量在运行期组装，**静态无法枚举** ⇒ 「全局 id 唯一」在静态层面**不可判**。要判需 `cargo expand` 展开或运行期枚举（二者**均未做**）。
- **对 (b) 的直接影响**：新增 19 条 descriptor 由我们写字面 id，**可保证与现有 1,159 条字面 id 不撞**（已核 0 重复，取新名即可）；但与那 28 条**运行期生成 id 是否相撞，未测量**。
- **方法论补充（收 Leader 07:22 的纠正）**：断言只能抓「同一 id 出现两次」的笔误，**抓不到「两个不同功能共用同一 id」的语义事故** —— 后者只能靠先看清单发现；而本节的清单对 28 块**给不出值**，这正是 (b) 不能只靠断言兜的原因。

## 5 若用户选 (b)：第一步不是改码，而是补齐这 28 块

两条路线，只列实测到的与「未测量」的，**不指定哪条**：

| 路线 | 前置（实测） | 是否重编 | 能否覆盖 1,177 块 | 耗时 |
|---|---|---|---|---|
| **1 `cargo expand`** | `cargo-expand` **未安装**（`%USERPROFILE%\.cargo\bin\cargo-expand.exe` 不存在）；工具链仅 `stable-x86_64-pc-windows-msvc (active, default)`，`cargo 1.99.0` / `rustc 1.99.0`，**无 nightly**（cargo-expand 依赖 nightly 的 `-Zunpretty=expanded`）⇒ 需先装 cargo-expand + nightly | **是**（展开要对目标 crate 跑一次构建，写 `target\`） | 能覆盖宏生成块的**定义处**（展开后为字面量）；但对全部 1,177 块成立，需对**每个含 descriptor 的 crate/模块**逐个 expand ⇒ **覆盖面未测量** | **未测量** |
| **2 运行期枚举** | `runmat-builtins\src\lib.rs:604-607` `with_extensions(extensions: &'static [BuiltinExtensionDescriptor])` 把切片挂到条目上；**无「枚举全部 descriptor」的现成 API**（`fn *extension*(` 在 `runmat-builtins\src` 全树仅 1 处命中，即 `lib.rs:604`）⇒ 需在 vendor 内**新增代码**（临时 bin 或 test） | **是**（需编译该临时程序，写 `target\`） | 只能取到**已被注册进 registry 的** descriptor；1,177 块中有多少被注册 ⇒ **未测量** | **未测量** |

- 两条都有「未测量」项（覆盖面、耗时）；要给**实测**覆盖率与时长，需在 vendor 内跑一次 build 或加临时码 —— **属停手禁令范围，须 Leader 放行**，且会写 `target\`。
- 两条都不改产品语义，只补「id 可判性」；补齐结果应落成一张「id 全量清单 + 重复检查」表，与 §4.2 合并后再谈 (b) 动码。

## 6 结论

- **四档 (a) / (b) / (c≡D2) / D1 代价已量化**（(d) 措辞已废，D3 判死，见 §2.1.2/§2.1.3）；**判断权在 Leader / 用户**，本件不推荐取值。
- (b) 的安全前提目前**部分不可判**（28 块宏生成 id 未测量）⇒ 若选 (b)，动码前应先补一次 `cargo expand` 或运行期枚举（**属新动作，需另批**）。
- 本件与 `WHITELIST-FINAL-TABLE-V2.md` 配对使用；单独引用本件视为引用不完整。

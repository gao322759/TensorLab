# TL-L2-CHAR-CALLSITE-RECONCILE — char 转换调用面「复核」件

> 单一职责：复核 numeric-core-lead 给出的 `418/183`、`425/187`、`182/183` 与我方 `418/76/7`、`183/16/4` 是否**同口径同事实**；把 90 文件 / 126 处的生成规则原文摊开；对 11 个混用文件逐文件给结论。
> **本件不裁谁对**，只写「复核一致」或「复核不一致（附双方原文）」。全部只读：不改 `.rs`、不改用例、不构建、不动 `target\`。

## 0 口径声明（写死，便于任何人复算）

- **行数口径 A**：`(Get-Content -LiteralPath <f> -Encoding UTF8).Count`（本机 PS 5.1 不带 `-Encoding` 会少数行，旧读数已作废）。
- **行数口径 B**：`[System.IO.File]::ReadAllLines(<f>, UTF8).Count`。本件所有件 A = B，CR/LF 逐字节数另报。
- **字节/sha**：`[System.IO.File]::ReadAllBytes().Length` 与 `Get-FileHash -Algorithm SHA256`。
- **源根**：`third_party\runmat`（`runmat-runtime\src\**` 及全树）。
- **TSV 行分隔**：`\n`（LF），无 CR，无 BOM（`UTF8Encoding($false)`）。
- 计数时点：2026-12-09 21:0x，工作树未构建（`target\debug\tensorlab.exe` 未参与本件）。

## 1 交付① 对齐表（新文件，不覆盖 `char_convsites_v2.tsv`）

| 项 | 值 |
|---|---|
| 路径 | `docs\review\2026-12-09-debug-leak-siblings\char_convsites_align.tsv` |
| 大小 / 行 | **89,095 B** / **505 行**（口径 A = B = 505；CR **0** / LF **505**） |
| sha256 | `741577E064081511CD6CE29E8FC47F7BE1697D1B7588DFD9B0016D5CD20B5FE5` |
| 生成脚本 | `build_align_table.ps1`，**5,309 B** / sha256 `27A05E69C6BD59B1464A72385375E1BDDF3732E5F7E53174CC3DF736F324D641`（纯 ASCII，`$PSScriptRoot` 定位，无内嵌中文路径） |
| 输入（只读） | `char_convsites_v2.tsv`，**56,487 B** / **533 行**（口径 A = B = 533；CR **0** / LF **533**）/ sha256 `CE9CAF66F337A20A01BF52DC4E1EC9466068F624DEFF6FDF6DBA19531506D6A5`（本轮复算，与上轮记录一致） |

**列定义**（6 列，tab 分隔，数据行 501 行；`#` 开头 4 行是头）：

```
file  line  name  class  enclosing_fn  evidence_source_line
```

`evidence_source_line` = 打开该源文件、取第 `line` 行、`Trim()` 后的**原文**（含 tab 替换为空格，超 220 字符截断加 `...`）。

**自洽检查（全部通过）**：
- 数据行 501 = `418 + 76 + 7`（`sum_check=501`）；
- 501 行**逐行**都定位到了源码：`<SOURCE-MISSING>` **0** 处、`<LINE-OUT-OF-RANGE` **0** 处、空 evidence **0** 行、字段数 ≠ 6 的行 **0** 行；
- 每行 `line` 指向的原文确实包含该次调用（抽查首行：`pagefun.rs:753 … tensor_utils::value_into_tensor_for(BUILTIN_NAME, value).map_err(|error| {`）。

> 说明：`class` 列**原样沿用** `char_convsites_v2.tsv` 的第三列，**本件没有重新分类**（避免「我改了分类又说你错」）；重分类若要做，需另立单。

## 2 交付② 差集说明：425 / 187 / 182 与我方 418+76+7 / 183+16+4

**两侧原始数字（各自口径原样）**

| 侧 | 站点 | 文件 | 备注 |
|---|---|---|---|
| numeric | 425 | 187 | 另有 `182/183` 两说 |
| 我方 v2 | 418 SHARED + 76 LOCAL_DEF + 7 UNKNOWN = **501** | 183 + 16 + 4 = **203** | `char_convsites_v2.tsv` 头 12 行内嵌 |

**已复现（机械给出，非推断）**

| 复现项 | 计算 | 结果 | 与 numeric 是否同数 |
|---|---|---|---|
| 站点 | SHARED + UNKNOWN = 418 + 7 | **425** | **同** |
| 文件 | SHARED 文件 183 + UNKNOWN 文件 4 | **187** | **同** |
| 站点总数交叉 | 425 + LOCAL_DEF 76 | **501** = 我方总行数 | **同** |

⇒ **差集的唯一解释**：numeric 的 425/187 = 「把 7 个 UNKNOWN 站点当共享算进去」（站点 +7、文件 +4）。这与我方 v2 是**同一批事实的两种归类**，不是两批事实。这一点我方上轮写成「假设」，本轮已**逐条复现确认**。

**未复现（如实报，不填估数）**

| 候选口径 | 实算 | 是否 182 |
|---|---|---|
| SHARED 站点 | 418 | 否 |
| SHARED 站点 + UNKNOWN | 425 | 否 |
| SHARED 文件 | 183 | 否 |
| SHARED 文件 + UNKNOWN 文件 | 187 | 否 |
| SHARED 文件去掉共享入口自身文件（`common\tensor.rs`） | 183（该文件本来就没有 SHARED 行） | 否 |
| SHARED `file::enclosing_fn` | 313 | 否 |
| SHARED `file::被调函数名` | 187 | 否（**与上面「187 文件」同数不同义，是最容易串的一个坑**） |

⇒ **182 我复现不出来**。本轮试了 7 种口径，没有一个落在 182；`182/183` 的差 1 也未定位。**请 numeric 提供 182 的生成脚本或口径定义**，在此之前本件不写「182 = 183 − 1」这类解释。

## 3 交付③ 「90 文件 / 126 处内联 `unsupported input type`」的规则原文与复算

**规则（完整可复算版）**

| 要素 | 取值 |
|---|---|
| scope | `third_party\runmat\runmat-runtime\src\builtins\**\*.rs`（递归，`-File`） |
| 正则 | 字面量子串 **`unsupported input type`**（无 `\b`、无大小写选项、Rust 正则默认区分大小写） |
| 去重 | **无去重**：计数单位是「匹配行」，同一行多次出现只记 1 行（实测 `matches=lines=126`，即本批无一行含 2 次） |
| 文件数 | 命中行所在的不同文件数 |
| 抓取工具 | `Select-String -AllMatches`（真值获取用）与 `grep` 工具（按行计）**两种工具结果互校** |

**复算（四种 scope × 两种口径）**

| scope | 命中文件 | 命中行 | 出现次数 | 扫描 .rs 数 |
|---|---|---|---|---|
| `runmat-runtime\src\builtins` | **90** | **126** | **126** | 1000 |
| `runmat-runtime\src` | **90** | **126** | **126** | 1101 |
| `third_party\runmat`（全树） | **90** | **126** | **126** | 3272 |
| 变体：`unsupported input type [\{'"a-zA-Z]`（要求后接字符） | 62 | 66 | 66 | 1000 |

⇒ 结论三条：
1. **90 / 126 复现成立**，且与 scope 无关（`builtins` 之外**零命中**）——所以「90/126」这组数不是 scope 敏感量；
2. **对正则敏感**：把「后必须跟一个具体字符」写进模式，立刻掉到 **62/66**。这解释了为什么同是全树扫描会出现 63/117、63/167、113/150、109/162 这类数字——**换的是模式不是事实**；
3. 因此凡是给「内联转换器有多少」的数，**必须连正则一起引用**，否则不可比。

**交集复算（`CHAR-CONV-CALLSITES.md` §6 那句「其中 42 个文件同时也在 192 名单里」）——本轮订正 42 → 43，我方旧数误记**

**清单版本写死（防止下次再漂）**

| 清单 | 文件 | 大小 / 行 | sha256 | 说明 |
|---|---|---|---|---|
| toolbox 侧 191 名单 | `docs\review\2026-12-09-dot-char-implicit\charconv-callface-191-files.txt` | **13,775 B** / **191 行**（口径 A = B = 191）/ CR 0 / LF 191 | `00C85A28B006AEED112405BBF19556777770384641FA5EF50253A23D373C1BF1` | 正斜杠全路径；比较前统一 `\`、截到 `builtins\` 之后、小写去重后仍 191 |
| 我方 v1 192 名单 | **无独立文件落盘**；定义见 `CHAR-CONV-CALLSITES.md:101`「调用面文件 192 / 191，`theirs_only = 0`、`mine_only = 1`：`runmat-vm/src/accel/idioms/stochastic_evolution.rs`」 | — | 由上式定义 ⇒ = 上表 191 ∪ {`stochastic_evolution.rs`} | 该文件 `unsupported input type` 命中 **0**（12,566 B） |

**实算**

- 90 ∩ 191 = **43**（90 中有 47 个不在 191 清单里）；
- 因 v1 192 与 191 的唯一差集文件 `stochastic_evolution.rs` 本身**不含**该模式（0 命中）⇒ **90 ∩ 192 = 43**，与 90 ∩ 191 同值；
- 故文档 §6 的「**42**」是**我方上轮少记 1 个**，不是清单版本差、也不是 numeric 侧的事。**本轮订正为 43**，责任记我方账。
- 该句原本的论证目的（「补共享入口覆盖不到这 90 个文件里的私有分支」）**不受影响**：43 vs 42 不改变「这 90 个文件同时也在调用面名单里」这一定性。

## 4 交付④ 11 个混用文件逐文件结论

判据（事前写死，不事后改）：**「100% 纯薄别名」= 函数体只有 `gather` + 转发共享入口 + `map_err` 包装，没有任何额外分支/校验/类型加工**。任何 `if`/`match`/形状校验/整型加工/错误文案替换 ⇒ **否**。

| # | 文件 | def 行 | 共享调用行 | 纯薄别名 | 依据（原文行） |
|---|---|---|---|---|---|
| 1 | `stats\ml\ridge.rs` | 291 | 295 | **是** | 291 `async fn value_to_tensor`；292-294 `gather_if_needed_async` + `map_err`；295 `tensor::value_into_tensor_for(NAME, gathered)`；296 `map_err`。无分支 |
| 2 | `stats\ml\linkage.rs` | 280 | 284 | **否** | 284 转发后 **286-290** `if tensor.shape.len() > 2 { return Err(...) }`；**291** `ensure_exact_integer_tensor(&tensor, "X or y")?` ⇒ 自带形状与整型校验 |
| 3 | `stats\random\mvnrnd.rs` | 415 | 419 | **否** | 419 转发后 **421** `ensure_exact_integer_tensor(&tensor)?` |
| 4 | `stats\random\distribution_random.rs` | 191 | 195 | **是** | 191 def（带 `name` 参数）；195 `tensor::value_into_tensor_for(name, gathered)` + 196 `map_err`。无分支 |
| 5 | `stats\summary\corr.rs` | 379 | 383 | **是** | 379 def；383 单行 `tensor::value_into_tensor_for(NAME, gathered).map_err(...)`。无分支 |
| 6 | `stats\summary\descriptive.rs` | 633 | 635 | **否** | 635 转发后 **637** `tensor::integer_tensor_to_f64(tensor)` 再加工 |
| 7 | `stats\summary\distributions.rs` | 742 | 746 | **否** | 746 转发后 **748** `tensor::integer_tensor_to_f64(tensor)` |
| 8 | `stats\summary\fitdist.rs` | 1346 | 1350 | **否** | 1350 转发后 **1351** `map_err(|_| invalid_for(name, format!("{name}: expected numeric input")))?` —— **把共享入口的原始错误文案整体丢弃**（注意 `|_|`）；1352 再 `integer_tensor_to_f64` |
| 9 | `stats\summary\order_stats.rs` | 341 | 345 | **是** | 345 转发 + 346 `map_err`。无分支 |
| 10 | `stats\summary\outliers.rs` | 802 | 806 | **是** | 806 转发 + 807 `map_err`。无分支 |
| 11 | `stats\summary\qqplot.rs` | 371 | 375 | **否** | 375 转发后 **377-380** `if tensor.integer_storage().is_some() { return Tensor::new(tensor_values_f64(...))... }` 重建 f64 张量，且错误类别换成 `internal` |

**计数：是 5 / 否 6**（5 = ridge、distribution_random、corr、order_stats、outliers）。

**「是否还有别的路径绕开共享入口」逐文件回答：**

| 文件 | 除了上表的本地 def，还有别的转换路径吗 | 依据 |
|---|---|---|
| 上述 11 个 | 数值入参**都**最终落到 `tensor::value_into_tensor_for` | 上表各行 |
| `descriptive.rs` | 有一个**复数专用**本地分支 `value_to_magnitude_tensor:641-659`（`Value::Complex` → `hypot`、`Value::ComplexTensor` → `norm`），但其兜底臂 **656** 是 `other => tensor::value_into_tensor_for(name, other)` ⇒ **char 仍走共享入口**，属「复数专路」不是绕过 |
| `linkage.rs` / `descriptive.rs` / `fitdist.rs` | 有本地 `Value::CharArray` 命中，但都作用于**选项/关键字**：`linkage.rs:949` 构造 `'minkowski'`；`descriptive.rs:1472/1516` `chars.rows == 1` → `String`；`fitdist.rs:1729` 同 ⇒ **不是数值入参转换**，不构成绕开 |
| 其余 8 个 | `Value::CharArray|CharTensor|chars_to` **零命中** | 全目录扫描 |

**附一处我方订正（记我方账）**：上轮我在口径里把 `cov.rs` 也列进「11 个薄别名」，**错了**——`char_convsites_v2.tsv` 的 18 条 `#DEF` 里根本没有 `cov.rs`，`cov.rs` 是 **SHARED_ONLY**（与 toolbox-lead 的结论一致）。11 个混用文件是 §4 表里这 11 个，**不含** `cov.rs`。

**另附**：`LOCAL_ONLY` 5 个文件 = `common\tensor.rs`（共享入口本身，含 3 个 def）+ `math\linalg\structure\{bandwidth,ishermitian,issymmetric,symrcm}.rs`（各 1 个同名 def，**不调用**共享入口）。其中后 4 个在 90 文件内联名单里，即**自带转换器且不共享**——这一组是「本地实现」而非「薄别名」，与 11 个混用文件性质不同。

## 4e 单列结论：「改共享入口即全局生效」在 `fitdist:1346` 这一点上**不成立**

`stats\summary\fitdist.rs:1350-1351`：

```
1350:    let tensor = tensor::value_into_tensor_for(name, gathered)
1351:        .map_err(|_| invalid_for(name, format!("{name}: expected numeric input")))?;
```

`map_err(|_| …)` 的闭包参数是 `_`，**共享入口吐出的原始错误被整体丢弃**，替换成本文件自定的固定文案。

这不再只是「这个文件多了一条分支」的性质问题，而是**方案级事实**：
- **任何「统一收口到 `common\tensor.rs` 即全局生效」的修法，在 fitdist 上都会得到假修复**——入口改好了，fitdist 仍然报旧文案、旧 identifier 类别（`invalid_for` 而不是入口的 tag）；
- 所以「改动点不唯一」的第二种来源**不只是** 90 个内联私有转换器，还包括**这种「转发但吞错误」的薄壳**：它在调用面统计里长得像薄别名，在行为上却不是。

⇒ 落地任何统一方案前必须先点名处理 `fitdist.rs:1351`，并在验收用例里放一格 `fitdist('x')` 类非法入参，确认它吐的是入口的新文案而不是 `expected numeric input`。

## 5 复核结论（只判一致/不一致，不裁对错）

| # | 事项 | 结论 | 依据 |
|---|---|---|---|
| 1 | `418` 共享站点 / `183` 共享文件 | **复核一致** | §1 自洽检查、§2 表 |
| 2 | `425` = 把 7 个 UNKNOWN 并入共享 | **复核一致**（本轮由假设升为已复现） | §2 |
| 3 | `187` 文件 = 183 + 4 | **复核一致** | §2 |
| 4 | `182/183` 的 `182` | **复核不一致（我复现不出）** | §2 表，7 种口径均不等于 182 |
| 5 | `90` 文件 / `126` 处内联 `unsupported input type` | **复核一致** | §3，两工具互校，scope 无关 |
| 6 | 「其中 42 个文件也在 192 名单」 | **复核不一致，责任在我方**：我算 **43**；文档 42 是我方上轮少记 1 ⇒ **订正为 43**（清单版本已写死：191 清单 13,775 B / 191 行 / sha `00C85A28…1BF1`；192 = 该 191 ∪ `stochastic_evolution.rs`，后者 0 命中 ⇒ 对 192 亦为 43） | §3 |
| 6b | `fitdist.rs:1351` 吞掉共享入口错误 | **定性升级**：「改共享入口即全局生效」在此点**不成立**，属方案级约束 | §4e |
| 7 | 11 个混用文件「100% 纯薄别名」 | **复核不一致**：5 是 / 6 否 | §4 |

## 6 未做 / 留空（不含估数）

1. `class` 列**未重分类**（沿用 v2）；若要重扫，需另立单并写死新判据。
2. `182` 的来源**未定位**——需 numeric 给脚本/口径。
3. §3 第 6 行的交集**只用 191 清单**算过；192 清单不在我手上，**未算、未估**。
4. §4 的「否」只判「不是纯薄别名」，**不判**这些额外分支是否改变 char 行为（那需要构造 char 入参实跑，属另一单）。
5. 共享入口 `common\tensor.rs:251-265` 的 `match` **不含** `Value::CharArray` 这一定性沿用上轮，本件**未重读重判**（若需，另起一格）。
6. **引用规则（Leader 2026-12-09 21:09 认定，写入后续注意）**：
   - 凡引用「内联文件数 / 处数」（`90/126`）**必须连正则原文一起引**（`unsupported input type` 字面量、`builtins\**`、无去重）；收紧一个字符即变 `62/66` ⇒ 单独引用作废；
   - 凡引用「清单交集」**必须连清单文件 + 行数 + sha256 一起引**（191 清单 = 13,775 B / 191 行 / `00C85A28B006AEED112405BBF19556777770384641FA5EF50253A23D373C1BF1`），否则下一次还会漂；
   - 本件 `char_convsites_align.tsv` 是**对齐表权威版本**；numeric 的 487 属子集口径（`runmat-runtime\src`，含包装/往返），**只可并存标注，不得单独引用**；
   - numeric 的 `182` 在对方交出脚本/口径前**作废，永不引用**。

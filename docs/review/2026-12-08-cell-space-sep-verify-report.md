# TL-L3-CELL-SPACE-SEP 改后验收报告（GO-RUN 第一轮）

时间：2026-12-08 05:41:20 起 · 执行人：runtime-lead · 状态：**已跑完，未改任何代码**

## 0. 这次测的是哪两颗东西（表头三元组，来自 TSV `#meta`）

| | 值 |
|---|---|
| exe | `F:\软件开发\TensorLab\target\debug\tensorlab.exe` |
| exe bytes | 180,771,840 |
| exe mtime | 2026-12-08 05:35:16 |
| exe sha256 | `3EFAC5A29848FA63A35E6081B3DFFACE765333BD201AD084BB272C64825FC366` |
| ruler bytes | 14,098 |
| ruler sha256 | `19EA6BAABAEE80E78865515AEAEE75BFF909D8594FB104E9E3A5C2DC6F9E9D20` |
| 分母 | judged=35（accept 11 + hard 1 + regress 23）；record_only=2；cases_run=37 |

调用带 `-ExpectSha256 3EFAC5A2…FC366` 硬断言：不符即 throw，本次断言通过。

## 1. 三档分开报（不合 35/35）

> **本单验收口径就这三个数：accept 6/11 ｜ hard 1/1 ｜ regress 23/23。**
> 任何地方都不许写成 11/11 或"全绿"：硬项与回归确实全 PASS，accept 5 格 FAIL 也确实存在，两者并存才叫如实。

- **accept 6/11**
- **hard 1/1**
- **regress 23/23**
- record_only 2（不判）

## 2. accept 5 个 FAIL —— 分成两类，原因不同

### 2.1 一类：值全对，只有行数不同（4 格，非 parser）

| 格 | exit | TL 原始 stdout（换行处用 ⏎ 标出） |
|---|---|---|
| t1_nospace | 0 | `size=1 1 numel=1⏎e1 class=double numel=1⏎ val=-1` |
| t3_bothspace | 0 | `size=1 1 numel=1⏎e1 class=double numel=1⏎ val=-1` |
| t4_mixed_len | 0 | `size=1 3 numel=3⏎e1 class=double numel=1⏎ val=1⏎e2 class=double numel=1⏎ val=-2⏎e3 class=double numel=1⏎ val=3` |
| t5_vars_frontsp | 0 | `size=1 2 numel=2⏎e1 class=double numel=1⏎ val=1⏎e2 class=double numel=1⏎ val=-2` |

MATLAB 对应输出是同一行：`e1 class=double numel=1 val=-1`。

**归因（已实测，非推测）**——判别探针 `probe_fprintf.m`：
```matlab
fprintf('a=%d', 1); fprintf(' b=%d\n', 2);
```
- TL 实测 stdout：`a=1` / ` b=2`（两行），exit=0
- MATLAB 行为：`a=1 b=2`（一行）

⇒ **TL 的 `fprintf` 在没有 `\n` 结尾时仍补了一个换行**。这会污染所有"分多次 fprintf 拼一行"的用例。属 **L5 显示/格式化面**，**不是本单 parser 改动引起**：4 格里 `size=` 行全部正确、`class=double` 正确、`val=` 数值全部正确（t1/t3 的 `-1`、t4 的 `1/-2/3`、t5 的 `1/-2`），说明 cell 空格分隔与 `-2` 并置语义**已经对了**。

### 2.2 另一类：真 parser 缺口（1 格，s5_nested）

| 格 | exit | 原始 stderr |
|---|---|---|
| s5_nested（`p = {1 {2 3}}`） | 1 | `Syntax error at position 10: expected '}' (found: '3') (expected: '}')` |

判别探针（同一颗 exe，`probe_*.m`）：

| 探针 | 源码 | TL 结果 | 判读 |
|---|---|---|---|
| probe_s5a | `p = {1 {2 3}}` | exit=1，同上错误 | 空格外加嵌套 `{` 失败 |
| probe_s5b | `p = {1, {2 3}}` | exit=0，`size` = `1 2` | **带逗号就正确** |
| probe_s5c | `p = {{1} {2}}` | exit=1，`Error (line 1): Cell index out of bounds` | **`{1}` 之后的 `{2}` 被当成对 `{1}` 的 brace 下标** |

**机制**：元素 `1` 解析完后，`parse_expr` 的 postfix 链把后面的 `{2 3}` 当作 **brace 索引**吃掉（`1{2 3}`），于是报"expected '}'"；`{{1} {2}}` 更直接暴露为"对 `{1}` 取 `{2}` 下标 ⇒ Cell index out of bounds"。也就是说：**我加的"并置起点集合"里虽然有 `Token::LBrace`，但真正生效前，postfix 的 brace-index 先赢了**。问题出在 postfix 的歧义判定，不在元素分隔循环。

**改前对照**：改前 `p = {1 {2 3}}` 同样 exit=1（`expected '}' to close cell literal (found: '{')`）。所以这不是本单引入的回归，而是**本单覆盖不到的另一处歧义点**。修它需要在 cell 元素上下文里区分"空格后的 `{` = 新元素"与"`a{1}` = 下标"，而 MATLAB 里 `{a {1}}` 的真值我还没测（取决于 `a` 是变量还是字面量），**先要真值再决定实现**。

### 2.3 s5 三格 MATLAB 真值（Leader 裁决①要求：先钉死"它到底是什么"）

驱动：`matlab_s5_fprintf_truth_run.m` → `matlab_s5_fprintf.out.txt`；`matlab_exit=0`，elapsed=12.2 s，`@MATLAB_VER 26.1.0.3203278 (R2026a)`。

| case | 源码 | MATLAB R2026a 实测 |
|---|---|---|
| s5_c1_var_brace | `a = 1; p = {a {1}};` | **size=1 2 numel=2**，`e1 class=double`、`e2 class=cell` |
| s5_c2_brace_brace | `p = {{1} {2}};` | **size=1 2 numel=2**，`e1 class=cell`、`e2 class=cell` |
| s5_c3_nested_second | `p = {1 {2 3}};` | **size=1 2 numel=2**，`inner_size=1 2` |

**定性（有真值才敢说）**：MATLAB 在 cell 字面量上下文里，**空格后的 `{` 一律开新元素**，不做 brace 索引。所以 s5 不是"缺功能"，而是 **TL 的 postfix brace-index 在 cell 元素语境里越权**——属**优先级/上下文分流**问题，与"元素间分隔符"无关。这也是它不该塞进本单的理由，与 Leader 裁决①一致。

**尚未测、下一单第一格建议先测**：`p = {a{1}}`（**无空格**，a=1）。只有它才能判定 MATLAB 的判据到底是"空白邻接"还是"cell 字面量内一律开新元素"——两者对实现方案不同。**没测到这条之前不得决定改法。**

### 2.4 fprintf 缺陷登记材料（供另立单，Leader 裁决②要求）

**最小复现（2 行 m 文件）**
```matlab
fprintf('a=%d', 1);
fprintf(' b=%d\n', 2);
```

| | 输出（原文） |
|---|---|
| MATLAB R2026a | `a=1 b=2`（**一行**；驱动里随后才由 `@FPRINTF_LINE_END` 另起一行） |
| TL（`3EFAC5A2…`） | `a=1` ⏎ ` b=2`（**两行**），exit=0 |

**受影响面**：任何用多次 `fprintf` 拼一行的脚本/用例（本次 t1/t3/t4/t5 只是其中最轻的 4 格）；`fprintf` 无 `\n` 结尾的调用一律多出换行 ⇒ 逐字比对 stdout 的用例会被判 FAIL，而这与 parser/语义无关。

**代码入口（已定位到的部分）**：`third_party\runmat\runmat-runtime\src\builtins\io\filetext\fprintf.rs`（输出拼接在 `:878 out.push_str(&step.output)` 一带）；语义声明在 `runmat-builtins\src\semantics.rs:317`（`"fprintf" => effects: with_filesystem().with_ui()`）。
**未定位**：换行是在哪一层补的（builtin 落地 / VM ui effect / CLI 打印）。我 grep 了 `with_ui|UiEffect|PrintOutput|stdout_line|push_ui` 与 `fprintf.rs` 内的 `newline|ends_with|push_str`，都没有直接命中"补 `\n`"的语句 ⇒ **不臆断位置，留给新单定位**。



- case：`s7_ragged` = `{1 2; 3}`
- TL：exit=1
- 错误原文照抄：`Error: cell literal rows must have consistent column counts`
- 判据是 exit≠0（文案只记录不比对，C 类）

## 4. regress 23/23 PASS —— 含 3 个改前错、改后对的格（本单唯一"修好了"的硬证据）

| 格 | 改前（旧 exe `614F2B43…`）原文 | 改后（`3EFAC5A2…`）原文 |
|---|---|---|
| c02_space_lf | exit=1 `Error: Syntax error at position 7: expected '}' to close cell literal (found: '2') (expected: '}')` | exit=0，stdout `2 2` |
| c02_space_crlf | exit=1 同上（`position 7`） | exit=0，stdout `2 2` |
| c04_singleline_space_lf | exit=1 同上（`position 7`） | exit=0，stdout `1 2` |

（改前原文取自 `2026-12-08-newline-matrix-evidence\tl_results.tsv` 第 4/5/8 行；改后原文取自本次 `verify_after_results.tsv`。）

其余 20 格（逗号/分号/换行/续行/注释/下标）全绿，无退化。

## 5. R7 两格 record-only（无期望值，只记实测）

| 格 | 源码 | TL 实测 |
|---|---|---|
| t8_cell_imag | `p = {1 -2i}` | exit=0，`size=1 1`、`numel=1`、`val=1 - 2i` ⇒ **1×1** |
| t9_mat_imag | `m = [1 -2i]` | exit=0，`mat_size=1 1`、`m11=1 - 2i`、`m12=<none, numel=1>` ⇒ **1×1** |

- **两侧一致，都是 1×1** ⇒ Leader 04:37「两侧同源必然一致」的判断**成立**，本轮没有推翻它。
- 但 MATLAB 真值两侧都是 **1×2**（`matlab_imag.out.txt`：`{1 -2i}` → 1×2、e2=`0-2i`；`[1 -2i]` → 1×2、m12=`0-2i`）⇒ **TL 两侧一起偏离 MATLAB**，即既有矩阵侧偏差，**本单未修、也未在 cell 侧单独打补丁**。这正是 R7 另立 `TL-L3-IMAG-JUXTAPOSITION` 的原因。

## 6. 环境注记（供后来人，别误读）

**终端显示乱码 ≠ 文件坏。** 控制台 `chcp 936` 把 UTF-8 路径渲染成 `F:\杞�浠跺紑鍙慭TensorLab\…`，属显示层；文件本身正确，已用 UTF-8 回读自证：`roundtrip_ok=True`、`utf8_bytes_of_line=67`、`Test-Path=True`。**读 `verify_after_results.tsv` 请显式按 UTF-8 读，不要以终端回显判真伪**（同类坑 44）。

## 7. 裁决与后续（Leader 05:42 已下，本节按裁决更新）

- **本单未改任何代码**（改后未再碰 `expr.rs`），未起编译。数值 `3EFAC5A2…` 的 `cargo test` 窗口归 numeric。
- **裁决①：s5 类不追修，另立单，归 runtime-lead。** 依据已用真值钉死（§2.3）：MATLAB 在 cell 字面量里空格后 `{` 一律开新元素 ⇒ s5 是 **postfix brace-index 越权（优先级/上下文分流）**，不是分隔符问题；改它要动 `{1}{2}` 这类合法索引语义，风险面不同。**另立单第一步：先测 `p = {a{1}}`（无空格）真值，再决定改法。**
- **裁决②：`fprintf` 无 `\n` 结尾仍补换行 = 独立 L5 显示缺陷，本单不修、不计入本单成败。** 登记材料见 §2.4（最小复现 + MATLAB 对照原文 + 已定位/未定位的代码入口）。
- 观察（不改）：Leader 交办的 `r13 s='ab'; s(1,1)` 仍 exit 1、文案变为 `Slicing only supported on tensors`（D2）；`b(1)`→`logical 1` / `b(end)`→`1` / `b(:)`→`logical` 属 L0 Display 契约诚实项，本轮 accept/regress 未碰到这类显示串差异。

## 8. 本轮取证文件与回执

| 文件 | 说明 |
|---|---|
| `verify_after_results.tsv` | 37 case 全量结果 + `#meta` 表头三元组（UTF-8 读） |
| `verify_after.ps1` | 冻结尺子 `19EA6BAA…E9D20` / 14,098 B / 308 行（0x0A+1） |
| `matlab_s5_fprintf_truth_run.m` / `.out.txt` / `.err.txt` | s5 三格 + fprintf 的 MATLAB 真值；`matlab_exit=0`，elapsed=12.2 s |
| `probe_s5a.m` / `probe_s5b.m` / `probe_s5c.m` / `probe_fprintf.m` | TL 侧判别探针（s5 机制与 fprintf 换行的定位依据） |
| `2026-12-08-newline-matrix-evidence\tl_results.tsv` | 改前（旧 exe）原文，用于 §4 的"改前"列 |

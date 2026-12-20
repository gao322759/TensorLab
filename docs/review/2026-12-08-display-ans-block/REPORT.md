# `TL-DISPLAY-ANS-BLOCK` 取证报告：数值回显形态（MATLAB 块式 vs TL 现状）

- 性质：**只读取证 + 影响面量化 + 分批建议**。本单**未改任何实现、未改任何用例/断言、未起 cargo、未碰 `target\debug\`**。
- 基座：主表 `tensorlab-v2final-C6BAF980-20261208-220605.exe`（180,750,848 B / 2026-12-08 22:06:05.311 / `C6BAF9809B468271FF43868B8CEC6C66D0B9D068C38F516868F33F310CCDDAAD`，本机 `Get-FileHash` 复核与 leader 给的值一致）。
- 真值：MATLAB R2026a（`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe`），**先真值后测**；真值文件 `MATLAB_ml_driver.stdout.bin` 3,804 B / exit 0 / stderr 0 B。
- 证据目录：`docs\review\2026-12-08-display-ans-block\`（343 个文件 / 120,231 B，全部原始字节，未做控制台转写）。
- 时间：2026-12-08 23:08–23:30。

---

## 0. 先说三件与任务书不一致的事（不替任务书圆场）

任务书前提是「MATLAB 块式（`ans =` + 空行 + 右对齐）vs TL 行内 `ans = 2`（run 与 REPL 两边都是行内）」。实测**三条都不成立或只部分成立**：

1. **「TL 行内」只对标量成立，对数组不成立。** TL 的数组回显**本来就是块式**（`ans =` + 空行 + 值行），只是列对齐/空行收尾与 MATLAB 不同。所以不是「块式 vs 行内」二元，而是「**同一套块式骨架 + 四类独立差异**」（见 §2.2 F2–F6）。
2. **「run 与 REPL 两边都是行内」不成立。** REPL 是**逐条回显**，`run <script.m>` 只回显**脚本最后一条**未分号语句（§2.3）。含 `fprintf` 标记的多语句脚本里，中间那 16 条裸表达式**一条都不回显**——这解释了为什么用「标记 + 多语句」写的探针会看起来「TL 完全不回显」。
3. **比形态差异更硬的事实是：`format compact` / `format loose` 在 TL 完全不生效**（c30/c32 与 c01 的 stdout sha256 完全相同），而 MATLAB 这两档直接改空行。这一条不在任务书清单里，但影响面比对齐问题更大。

以上三条都已用原始字节固定（§2），不是我读代码推断的。

---

## 1. 方法（可逐条复跑）

所有 `.m` 用例均为 **ASCII、无 BOM**，用 `write_file` 落盘（PS `Set-Content -Encoding UTF8` 会加 `EF BB BF` 污染 `.m`，已避开）。脚本由 `gen_cells.ps1` 生成，可重放。

```powershell
# 1) TL 侧：每格一个进程，原始字节 + exit code + sha256 + 全量 hex
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\capture_tl_run.ps1 `
  -Exe <abs exe> -ExpectSha256 <sha256> -Tag <tag> -Cases "c01_scalar,c02_row,..."
# 2) MATLAB 侧：单实例跑 ml_driver.m（39 格一次启动），原始字节落盘
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\run_matlab_psi.ps1 -Cases "ml_driver"
# 3) 对照表：跨 exe 一致性 + 逐格 TL/MATLAB 并排 + 形态分类
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\analyze_cells.ps1
```

**关键设计约束（本轮踩出来的）**：`run` 路径只回显最后一条语句，所以**每格必须单独一个文件、且被观测的表达式必须留在最后一行**；不能像常规那样用 `fprintf('MARK')` 把多格塞进一个脚本（那样除最后一格外全部无输出）。`da01_basic.m`…`da08_orig.m` 就是按旧思路写的，其 TL 输出因此只能用来证明「中间语句不回显」，不能用来取形态。

---

## 2. 类型 × 形态取证矩阵（39 格，逐格原文）

记法：`<LF>` = 0x0A，`<CR><LF>` = 0x0D 0x0A；TL 侧为 `-Tag c6baf980_cells` 的原始 `.stdout.bin`，MATLAB 侧为 `MATLAB_ml_driver.stdout.bin` 切块。**每格 TL 与 MATLAB 都给原文，不给「看起来一样」的形容词。**

### 2.1 标量族（double / int32 / single / complex / Inf / NaN / logical / string）

| 格 | 脚本末行 | TL 原文（sha8 / B） | MATLAB 原文 |
|---|---|---|---|
| c01_scalar | `2` | `ans = 2<LF>`（2F53D30B / 8B） | `ans =<CR><LF><CR><LF>     2<CR><LF><CR><LF>` |
| c06_int32 | `int32(5)` | `ans = 5<LF>`（C0D5D094 / 8B） | `ans =<CR><LF><CR><LF>  int32<CR><LF><CR><LF>   5<CR><LF><CR><LF>` |
| c07_single | `single(1.5)` | `ans =<LF><LF>  1.5000<LF>`（5EC74AB0 / 16B） | `ans =<CR><LF><CR><LF>  single<CR><LF><CR><LF>    1.5000<CR><LF><CR><LF>` |
| c08_complex | `1 + 2i` | `ans = 1+2i<LF>`（66D62AA3 / 11B） | `ans =<CR><LF><CR><LF>   1.0000 + 2.0000i<CR><LF><CR><LF>` |
| c09_inf | `Inf` | `ans = Inf<LF>`（DC8CC44F / 10B） | `ans =<CR><LF><CR><LF>   Inf<CR><LF><CR><LF>` |
| c10_nan | `NaN` | `ans = NaN<LF>`（A002849B / 10B） | `ans =<CR><LF><CR><LF>   NaN<CR><LF><CR><LF>` |
| c20_logical | `true` | `ans = 1<LF>`（8B46837C / 8B） | `ans =<CR><LF><CR><LF>  logical<CR><LF><CR><LF>   1<CR><LF><CR><LF>` |
| c12_string | `"hello"` | `ans = 'hello'<LF>`（0D4621EC / 14B） | `ans = <CR><LF><CR><LF>    "hello"<CR><LF><CR><LF>` |
| c21_div3 | `100/3` | `ans = 33.3333<LF>` | `ans =<CR><LF><CR><LF>   33.3333<CR><LF><CR><LF>` |
| c22_negscalar | `-2.5` | `ans = -2.5000<LF>` | `ans =<CR><LF><CR><LF>   -2.5000<CR><LF><CR><LF>` |
| c23_expform | `1e-5` | `ans = 1.0000e-05<LF>` | `ans =<CR><LF><CR><LF>   1.0000e-05<CR><LF><CR><LF>` |
| c27_long_scalar | `format long` / `pi` | `ans = 3.141592653589793<LF>`（61ABBDD1 / 24B） | `ans =<CR><LF><CR><LF>   3.141592653589793<CR><LF><CR><LF>` |

**要点**：`single(1.5)` 是唯一走**块式**的标量（c07）；其余 double/int32/complex/logical 标量全走**行内**。所以「标量一律行内」这句话也不准，得写成「double/logical/int32/complex 标量行内，single 标量块式」。

### 2.2 数组族（行/列/矩阵/宽向量/负值小数/空/复数列）

| 格 | TL 原文（sha8 / B） | MATLAB 原文 |
|---|---|---|
| c02_row `[1 2 3]` | `ans =<LF><LF>  1  2  3<LF>`（1040616C / 17B） | `ans =<CR><LF><CR><LF>     1     2     3<CR><LF><CR><LF>` |
| c03_col `[1;2;3]` | `ans =<LF><LF>  1<LF>  2<LF>  3<LF>`（BD2A5C09 / 19B） | 同行向量，每行 `     1`（总宽 6） |
| c04_mat2 `[1 2;3 4]` | `ans =<LF><LF>  1  2<LF>  3  4<LF>`（C3066C11 / 21B） | `ans =<CR><LF><CR><LF>     1     2<CR><LF>     3     4<CR><LF><CR><LF>` |
| c05_wide 12 元素 | `ans =<LF><LF>  1  2  3  4  5  6  7  8  9  10  11  12<LF>`（097425C6 / 47B） | 单行（short 下不换行），每列宽 6 |
| c18_mat3neg 3×3 负值小数 | `ans =<LF><LF>  -1.5000  2  -33.2500<LF>  4.5000  -5  6<LF>  7  8.1250  -9<LF>`（555115F1 / 62B） | `ans =<CR><LF><CR><LF>   -1.5000    2.0000  -33.2500<CR><LF>    4.5000   -5.0000    6.0000<CR><LF>    7.0000    8.1250   -9.0000<CR><LF><CR><LF>` |
| c19_empty `[]` | `ans = <LF>`（4E71B55D / 7B，**值缺失，只有尾空格**） | `ans =<CR><LF><CR><LF>     []<CR><LF><CR><LF>` |
| c33_mat5x2 5×2 | `ans =<LF><LF>  1  2<LF>  3  4<LF>  5  6<LF>  7  8<LF>  9  10<LF>`（224B54FD / 43B） | 同行向量，每行宽 6（`     9    10`） |
| c28_long_mat2 | `ans =<LF><LF>  0.333333333333333  0.666666666666667<LF>  0.428571428571429  0.571428571428571<LF>`（11B273A1 / 85B） | 同值，但**每列前多 1 空格**（`   0.333…   0.666…`） |
| c29_long_wide 12 元素 | `ans =<LF><LF>  1.500000000000000  …  12.500000000000000<LF>`（B0C8B2FE / 239B，**单行不换行**） | 换行为 8+4：`  列 1 至 8<CR><LF><CR><LF> …8 值… <CR><LF><CR><LF>  列 9 至 12<CR><LF><CR><LF> …4 值… <CR><LF><CR><LF>` |
| c37_complex_col `[1+2i;3-4i]` | `ans = [1+2i; 3-4i]<LF>`（17C8EE39 / 19B，**构造式**） | `ans =<CR><LF><CR><LF>   1.0000 + 2.0000i<CR><LF>   3.0000 - 4.0000i<CR><LF><CR><LF>` |
| c34_charrow `'abc'` | `ans =<LF><LF>  abc<LF>`（4DEFF725 / 13B，**无引号**） | `ans =<CR><LF><CR><LF>    'abc'<CR><LF><CR><LF>` |
| c11_char `'hello'` | `ans =<LF><LF>  hello<LF>`（9172237D / 15B） | `ans =<CR><LF><CR><LF>    'hello'<CR><LF><CR><LF>` |
| c35_int32_row `int32([1 2 3])` | `ans =<LF><LF>  1  2  3<LF>`（**1040616C，与 c02_row 的 sha256 完全相同**） | `ans =<CR><LF><CR><LF>  1×3 int32 行向量<CR><LF><CR><LF>   1   2   3<CR><LF><CR><LF>` |
| c36_single_row `single([1.5 2.5])` | `ans =<LF><LF>  1.5000  2.5000<LF>`（93B58C4D / 24B） | `ans =<CR><LF><CR><LF>  1×2 single 行向量<CR><LF><CR><LF>    1.5000    2.5000<CR><LF><CR><LF>` |
| c38_logical_row `[true false true]` | `ans =<LF><LF>  1  0  1<LF>`（**1040616C，同 c02/c35**） | `ans =<CR><LF><CR><LF>  1×3 logical 数组<CR><LF><CR><LF>   1   0   1<CR><LF><CR><LF>` |

**等价类证据（硬）**：`c02_row`(double) / `c35_int32_row` / `c38_logical_row` 三格 TL 的 stdout **sha256 全部是 `1040616C…`**，即 TL 把 double / int32 / logical 行向量渲染成**逐字节相同**的输出；MATLAB 三格因为 class/shape 头行不同而三个都不同。

### 2.3 非数值：cell / struct / string array（这里有结构性破损）

| 格 | TL 原文（sha8 / B） | MATLAB 原文 |
|---|---|---|
| c13_cell `{1,'a'}` | `ans =<LF>1x2 cell array<LF>  {1}  {<LF>  a}<LF>`（E1CF4B92 / 35B） | `ans =<CR><LF><CR><LF>  1×2 cell 数组<CR><LF><CR><LF>    {[1]}    {'a'}<CR><LF><CR><LF>` |
| c26_cellnested `{1,'a';[1 2],{3}}` | `ans =<LF>2x2 cell array<LF>  {1}  {<LF>  a}<LF>  {<LF>  1  2}  {1x1 cell array<LF>  {3}}<LF>`（5DD62C55 / 71B） | `ans =<CR><LF><CR><LF>  2×2 cell 数组<CR><LF><CR><LF>    {[  1]}    {'a'     }<CR><LF>    {[1 2]}    {1×1 cell}<CR><LF><CR><LF>` |
| c25_stringarray `["a" "bb"]` | `ans =<LF>1x2 string array<LF>  "a"  "bb"<LF>`（D945B1CD / 35B） | `ans = <CR><LF><CR><LF>  1×2 string 数组<CR><LF><CR><LF>    "a"    "bb"<CR><LF><CR><LF>` |
| c24_struct `s=struct('a',1,'b',2.5); s` | `s = struct {a: 1, b: 2.5000}<LF>`（C38931DF / 29B） | `s = <CR><LF><CR><LF>  包含以下字段的 struct:<CR><LF><CR><LF>    a: 1<CR><LF>    b: 2.5000<CR><LF><CR><LF>` |

**cell 输出是断裂的**（不是「少个空行」这种级别）：`{1}  {` / `  a}` 把一个元素劈成两行，`{3}}` 收尾不闭合，且 `ans =` 与该有的空行之间没有空行。这是**渲染结构**问题，形态对齐批次吞不下它，建议另立单（§4 P6）。

### 2.4 `ans` 回显 vs `disp(x)` vs 变量名回显（三者不同形，且各自与 MATLAB 也不同）

| 途径 | TL | MATLAB |
|---|---|---|
| `ans` 回显（c01） | `ans = 2<LF>` | `ans =` + 空行 + `     2` + 空行 |
| `disp(2)`（c14） | `2<LF>`（2B，**无前导空格**） | `     2<CR><LF><CR><LF>`（5 宽右对齐 + 尾空行） |
| `disp([1 2 3])`（c15） | `     1       2       3<LF>`（23B＝22 字符 + LF；**首元素 5 空格+值、其后各 7 空格+值**） | `     1     2     3<CR><LF><CR><LF>`（固定 6 宽场，18 字符） |
| `disp([1 2;3 4])`（c16） | `     1       2<LF>     3       4<LF>`（30B，与 c15 同一间距规则） | 6 宽两行 + 尾空行 |
| 变量名回显（c17 `v=7;v`） | `v = 7<LF>`（**行内**） | `v =` + 空行 + `     7` + 空行 |

⇒ **三种途径在 TL 内部彼此也不同形**（`ans` 标量行内 / `disp` 无标签无对齐 / `disp` 矩阵 8 宽 / 变量名行内）；MATLAB 三者共享同一套块式+右对齐。所以「统一形态」不是改一处，而是 `ans` 渲染、`disp` 渲染、变量名渲染三条路径都要动 —— 这是 §4 分批的主要依据。

### 2.5 `format` 三档（compact / loose / long）

| 格 | TL | MATLAB |
|---|---|---|
| c30_compact_scalar `format compact; 2` | `ans = 2<LF>`（**2F53D30B，与 c01 完全相同**） | `ans =<CR><LF>     2<CR><LF>`（去掉了两个空行） |
| c31_compact_mat2 `format compact; [1 2;3 4]` | `ans =<LF><LF>  1  2<LF>  3  4<LF>`（**C3066C11，与 c04 完全相同**） | compact 下无空行 |
| c32_loose_scalar `format loose; 2` | `ans = 2<LF>`（**2F53D30B，与 c01/c30 完全相同**） | loose 有空行（=默认） |
| c27/c28/c29 `format long` | 位数确实变长（`3.141592653589793`） | 同 |

⇒ **`format long` 生效；`format compact`、`format loose` 在 `run` 路径完全无效**（三格 sha256 与 short 逐字节相同）。而 MATLAB 的「结果前有没有空行」正是由 compact/loose 控制的——这条直接决定 §4 里「空行」这一批能不能落地。

### 2.6 结构性差异清单（可直接当登记项）

- **F1 回显触发条件不同（最硬）**：`run` 只回显**脚本最后一条**未分号语句；MATLAB 逐条回显。
  - 证据：`dz5_two_scalars.m`（`2` / `3`）TL = `ans = 3<LF>`（8B / 6C39134D）；MATLAB = 两条都回显。
  - `c39_two_expr.m` 同结论。
  - `dz3_echo_then_fprintf.m`（`2` 然后 `fprintf('MARK\n');`）TL = `MARK<LF>`（5B，**无 ans**）；`dz4_fprintf_then_echo.m`（反序）= `MARK<LF>ans = 2<LF>`（13B）⇒ 回显挂在**末条**，与语句顺序无关。
  - `da01_basic.m`（16 条裸表达式 + 标记）TL stdout 497 B，`ans` 出现 **0 次**；MATLAB 同文件 1,026 B，16 次。
  - 源码侧对应（只读阅读，未改）：`third_party\runmat\runmat-core\src\workspace\emit.rs` 的 `DisplayContext { single_stmt_non_assign, last_expr_emits, final_stmt_emit: FinalStmtEmitDisposition }`，即「末语句发射」是设计选择，不是 bug 掉线。
- **F2 形态分叉规则（TL 内部）**：double/logical/int32/complex 标量 → 行内 `label = value`；数组、char、single 标量 → 块式 `label =` + 1 空行 + 值行。MATLAB：**一律块式**（含标量）。
- **F3 ①是否块式**：见 F2。**②结果前空行**：TL 块式有 1 空行（与 MATLAB 同）、TL 行内无、MATLAB 恒有。**③右对齐**：TL **不做列对齐**——首元素前 2 空格、其后每个元素前固定 2 空格，列起点随值长度漂移（c18 三行首个非空格字符分别落在第 3 / 12 / 15 列），整数不带小数位（`2`、`-5`、`-9`）；MATLAB 按列宽对齐（c18 每列场宽 10，场起点第 1 / 11 / 21 列、首个非空格字符在第 4 / 15 / 23 列；c02/c33 场宽 6，场起点第 1 / 7 / 13 列），且同一矩阵内小数位统一（`2.0000`）。
- **F4 块式尾部**：MATLAB 值块后再输出 1 个空行；TL 无。
- **F5 换行符**：TL 只发 `LF`(0x0A)；MATLAB 发 `CRLF`(0x0D 0x0A)。任何逐字节对拍必须先归一化，否则每一格都会「不等」。
- **F6 类型头行**：MATLAB 对非 double 标量/数组输出 class/shape 头行（`int32`、`1×3 int32 行向量`、`logical`、`1×3 logical 数组`、`1×2 single 行向量`）；TL 只对 cell / string array 输出 ASCII 头行（`1x2 cell array`、`1x2 string array`），int32/single/logical **完全没有头行**（故 c02/c35/c38 逐字节相同）。
- **F7 引号**：char 在 TL 无引号（`hello`、`abc`）；string 标量 TL 用**单引号**（`'hello'`）且行内——MATLAB 是双引号 + 块式。
- **F8 cell 渲染结构破损**：`{1}  {` / `  a}` 断裂、`{3}}` 不闭合、头行与值行之间缺空行（c13/c26）。
- **F9 struct 渲染**：TL 单行 `struct {a: 1, b: 2.5000}`；MATLAB 多行 + 中文头 `包含以下字段的 struct:`。
- **F10 空矩阵**：TL `ans = ` + 直接换行（值缺失）；MATLAB 输出 `     []`。
- **F11 `format compact`/`format loose` 无效**（§2.5）。
- **F12 宽度换行阈值**：MATLAB `format long` 下 12 元素换行为 8+4 并加「列 1 至 8 / 列 9 至 12」；TL 单行 239 B 不换行。
- **F13 复数**：标量行内 `1+2i`；**复数列向量输出构造式** `[1+2i; 3-4i]`（MATLAB 两行 `1.0000 + 2.0000i`）。
- **F14 MATLAB 侧输出是 zh_CN 本地化**（`列 1 至 8`、`1×2 cell 数组`、`包含以下字段的 struct:`、`行向量`/`数组`、`×` 不是 `x`）。**任何逐字对拍必须固定 locale**，否则真值本身不可比。
- **F15 stderr 噪声**：TL 每次 `run` 在 stderr 输出 `[VM xx.x ms]<LF>`（13–14 B，本轮 39/39 全有）；MATLAB stderr 0 B。任何「stderr 必须为空」型断言会因此红。
- **F16 REPL 与 run 不同形且不同触发**（§2.7）。

### 2.7 REPL 侧（stdin 逐行喂，原始字节落盘）

REPL 探针输入：`2` / `A = [1 2; 3 4];` / `A` / `v = 7;` / `v` / `[1 2 3]` / `disp(2)` / `5;` / `exit`。

- C6BAF980：stdout 152 B / `3FF87B222E73A6F0A44BA471CDADD0DF4C942F6A03A32335FFE176548C7EB110`；stderr 104 B（8 行 `[VM n ms]`）。
- 原文：`TensorLab 0.7.0 (kernel: RunMat 0.6.2) — type 'help' for host commands<LF>>> ans = 2<LF>>> >> A =<LF><LF>  1  2<LF>  3  4<LF>>> >> v = 7<LF>>> ans =<LF><LF>  1  2  3<LF>>> 2<LF>>> >> `
- **REPL 是逐条回显**（`ans = 2` 行内、`A =` 块式、`v = 7` 行内、`[1 2 3]` 块式、`5;` 无输出、`disp(2)` → `2`）。⇒ 「REPL 与 run 同形」不成立：**触发次数不同**（逐条 vs 末条），行内/块式规则相同（标量行内、数组块式）。
- **REPL 形态跨 exe 稳定**：在 12-07 12:42 的 `0E5302F8` 上跑同一输入，stdout **152 B / sha256 `3FF87B22…` 与主表完全相同**（逐字节一致）。

### 2.8 跨 exe 一致性（leader 关心的那一条）

四枚 exe 各跑同一 21 格子集（重合格），**21/21 stdout sha256 完全相同，0 格不同**：

| exe | sha256 前缀 | 大小 | mtime |
|---|---|---|---|
| v2final（主表） | `C6BAF980` | 180,750,848 | 2026-12-08 22:06:05 |
| printfg | `614F2B43` | 180,756,480 | 2026-12-07 21:11:12 |
| index-overrun | `2A1078CE` | 180,771,328 | 2026-12-08 19:58:23 |
| l8-superset-p7 | `0E5302F8` | 180,815,360 | 2026-12-07 12:42:36 |
| （追加）build4-preserved | `3EFAC5A2` | 180,771,840 | 2026-12-08 05:35:16 |

追加的 `3EFAC5A2`（05:35）在 c01/c02/c13/c33 四格上与上述完全同形（`ans = 2` / 块式行向量 / `1x2 cell array` 断裂 / 5×2 块式），故形态差异**至少从 12-07 05:35 稳定到 12-08 22:06**，跨 5 枚构建。

⇒ 按 leader 的口径可登记为：**「ans 回显形态与 exe 构建无关，是稳定形态差异」**；同时补一句更准的：**它也不是「块式 vs 行内」一条差异，而是 §2.6 的 16 条结构性差异，其中 F1（触发条件）与 F11（format 无效）不属于「形态」范畴。**

---

## 3. 影响面量化（给数字，不给形容词）

### 3.1 runner 解析路径：`tests\toolbox_compare.mjs`（52,060 B / 969 行 B）

- 全文检索 `ans|Number\(` 只命中 4 行：`:43`/`:44`/`:598` 是 CLI 参数 `Number(getArg(...))`，`:429` 是 `dims.push(Number(line.slice(2)))`（只解析 `D ` 行维度）。
- **全文 0 处出现 `ans` 这个子串**（不是「静态没找到比对分支」，是字面检索为 0）。
- ⇒ 判定：**回显形态改动不进入该 runner 的比对路径**。被测值走用例脚本自己 `fprintf` 的 `D `/`V ` 协议行，与 `ans` 回显无关。这一条我读了代码确认，不是推断。

### 3.2 现有代码/测试里依赖「`ans = `」字面量的处数

| 域 | 命令 | 文件数 | 处数 | 其中断言/桩数据（会直接受力） |
|---|---|---|---|---|
| `crates/` | `Select-String 'ans = '` | 2 | 4 | **1**：`tl-commands\tests\engine_contract.rs:229` `assert_eq!(lines(…), vec!["ans = 2"])`（trim 后单行 ⇒ 锁死「标量行内」）；另 `:213`/`:228`/`tl-kernel\src\lib.rs:427` 是注释 |
| `third_party\runmat` | `\bans =` | 6 | 14 | `runmat-core\src\tests.rs:13236`（`"ans = 20\n"` 整串相等）、`runmat-core\tests\semicolon_suppression.rs:122`（反向断言「不得出现 ans =」）、`builtins\io\display.rs` 5 处（307/316/327/341/412，其中 412 是**块式**）、`builtins-json\sparse.json` 5 处桩数据、`runmat-lexer\tests\tokens_basic.rs:63` 词法样本、`runmat-vm\src\ops\stack.rs` 1 处（性质未读，未验证） |
| `third_party\runmat`（带尾空格口径） | `\bans = ` | 4 | 11 | 同上剔除 `display.rs:412` 与 `stack.rs` |
| `tests/`（runner + 用例集） | `ans` | 0 | 0 | 0 |
| `docs/`（规范性/对外） | `ans = ` | 7 | 10 | `architecture.md:1`、`gaps.md:3`、`host-commands.md:2`、`mcp.md:1`、`releases\v0.1.md:1`、`testing\exe-ledger.md:1`、`testing\patch-status.md:1` |
| `docs/review/**`（历史记录） | `ans = ` | 10 | 57 | 其中 `2026-12-07-display-ans-block-impact.md` 单文件 26 处是**引述型**，不算活口径 |

补充（沿用 12-07 测量，**本轮未复量**）：`tests\toolbox_cases\*.json` 的 `"ans = "` 字面量为 **0 处**，期望值走 `"y"` 字段（31 文件 / 328 处）。

### 3.3 判读

- **真正会因形态改动而红的只有 2 个点**：`engine_contract.rs:229`（锁「标量行内」）与 `third_party` 的 `tests.rs:13236` + `display.rs:412`（一个锁行内、一个锁块式——**上游内部已经自相矛盾**，这一点值得单独立项核）。
- 其余 60+ 处是注释/文档/桩数据，改文案即可，不是回归风险。
- **用例集与 runner 零受力**，所以「改形态会炸全量对拍」这个担心不成立（前提是 `format`/locale 之类的实现细节不走逐字比对）。

---

## 4. 分批建议（最小闭环 + 风险 + 预估，不含实现方案）

排序原则：**先立基线、再动语义最弱的、语义强的最后**；每批独立可验收、可回滚。

| 批 | 内容 | 为什么这么切 | 风险 | 预估 |
|---|---|---|---|---|
| **P0（建议先做，零代码）** | 把本报告 §2 的 39 格原文固化成 golden 基线（已在 `docs\review\2026-12-08-display-ans-block\`，只需 leader 认账为基线） | 后续任何形态改动都要有可比对的「改前」；现在没有，改完只能靠人眼 | 极低（纯读） | 0（已完成） |
| **P1** | 统一**块式骨架**：标量 double/logical/int32/complex 由行内改为 `label =` + 空行 + 值行（含 `single` 已在块式内，保持一致） | 这是任务书描述的那条差异本体；只动「标量行内」这一支，不碰列对齐 | **中**：`engine_contract.rs:229` 会红，而该断言 leader 已点名不许碰 ⇒ 必须先从口径上裁决「标量到底行内还是块式」，否则改了必红；REPL 同步改，否则 REPL/run 两处不一致 | 小改，但需口径裁决先行 |
| **P2** | 矩阵**列对齐 + 小数位统一 + 列宽自适应**（含换行阈值） | 独立于 P1：P1 只管「块不块」，P2 只管「值怎么排」 | **中高**：所有矩阵输出的字节都会变；建议与 P0 golden 一起做差量核对 | 中 |
| **P3** | 类型头行（class/shape header）+ `×`/`x` 字形 + locale 口径 | 与 P1/P2 正交，但**依赖 locale 决策**（MATLAB 真值是 zh_CN，TL 是 ASCII 英文） | **高**：locale 没定就做，等于把真值口径再改一次 | 中，且必须先定 locale |
| **P4** | `disp` 路径（c14–c16：无标签、每列 8 宽、无尾空行） | `disp` 与 `ans` 是两条渲染路径，不能指望一起改对 | 中：`disp` 输出更多被教程/文档引用 | 中 |
| **P5** | **回显触发条件：run 逐条回显 vs 仅末条** | 这是**行为语义**（不是形态），且要动 VM/final-stmt emit 判定（`emit.rs` 的 `FinalStmtEmitDisposition`） | **最高**：会改变所有脚本的输出行数，可能牵动 `semicolon_suppression.rs:122` 反向断言与全部 golden | 大，建议独立立项评估 |
| **P6** | cell / struct 渲染结构修复（F8/F9） | 现有输出是**结构破损**（跨行断裂、括号不闭合），不是对齐问题 | 中，但属「功能 bug」而非「形态对齐」，混进形态批次会被稀释 | 中 |
| **P7** | `format compact` / `format loose` 落地（F11） | 现在完全无效；而 MATLAB 的「空行」正是它控制的 ⇒ **它是 P1 的前提**，不是后续 | 中：若不先做，P1 的「空行」在两档 format 下都不对 | 小–中（但建议**提到 P1 之前**） |

**合并建议（如果要最小闭环）**：`P0 + P7 + P1` 一批（「块式骨架 + compact/loose 生效 + 标量改块式」），`P2` 单独一批，`P3/P4/P6` 各自独立，`P5` 独立立项。**不建议**把 P1 与 P2 混做：混做后一旦字节全变，无法判断是「块骨架错了」还是「列宽错了」。

**明确不做**：本单不评估「该不该改」、不写实现、不动 `engine_contract.rs`、不改任何用例、不动 `target\debug\`。

---

## 5. 未验证 / 不可考（不许当下结论读）

1. **「ans = 」前缀与块式/行内的具体渲染落点未定位**：能确认「末语句发射」的判定在 `runmat-core\src\workspace\emit.rs`（`FinalStmtEmitDisposition`），但把值渲染成 `ans = 2` 还是 `ans =` + 换行的那段格式化代码**本轮未定位**（在 `runmat-runtime` / `tl-kernel` 之间，`grep` 字面量 `"ans = "` 在 `.rs` 里 0 命中，说明是拼接出来的）。⇒ 归口可以是「回显渲染层」，但**具体文件未定位**。
2. **形态「何时变成现在这样」不可考**：盘上最早的可取 exe 是 12-07 05:35（`3EFAC5A2`），已与 22:06 完全同形；更早的 exe 不在盘 ⇒ 无法确定这是「一直如此」还是「某个更早时点退化」。不重建、不猜。
3. **REPL 只测了两枚 exe**（C6BAF980、0E5302F8），其余三枚未跑 REPL；「REPL 形态跨 5 枚 exe 稳定」这句**不能说**，只能说「测过的两枚逐字节相同」。
4. **locale 依赖未在英文 MATLAB 上验证**：本轮真值全是 zh_CN 输出；若 CI 用 en_US MATLAB，`列 1 至 8` 会变 `Columns 1 through 8`，§2 的 MATLAB 列会对不上。
5. **`runmat-vm\src\ops\stack.rs` 那 1 处 `\bans =` 的性质未读**，未验证是否断言。
6. **`tests\toolbox_cases\*.json` 本轮未复量**（沿用 12-07 的 0 处结论）。
7. **`engine_contract.rs:229` 当前是否真绿未跑**（只读取证，未起 cargo；按 F2 推断应绿，但**没跑过就是没验证**）。
8. **`disp` 的场宽规则只用了 1 字符值验证**：c15/c16 全是 1 位数，只能反推出「首元素 5 空格、其后 7 空格」；**场宽是否随值宽度自适应、多行矩阵是否做列对齐，未验证**（没跑 `disp([11 22;333 4444])` 一类用例）。

---

## 6. 证据清单（343 文件 / 120,231 B，关键项）

- 对照总表：`analysis_cells.txt`（18,616 B，跨 exe 一致性 + 39 格 TL/MATLAB 并排原文）。
- MATLAB 真值：`MATLAB_ml_driver.stdout.bin` 3,804 B（39 格一次启动）/ `.stderr.bin` 0 B；`matlab_truth_cells.tsv`；另 7 组标记式真值 `MATLAB_da0*.stdout.bin`（1,026 / 793 / 208 / 297 / 811 / 219 / 306 B）+ `matlab_truth_display.tsv`。
- TL 逐格原始字节：`TL_c6baf980_cells_c01..c39.{stdout,stderr}.bin`（39×2）。
- 跨 exe：`tl_display_c6baf980_cells.tsv`（39 格）、`tl_display_{614f2b43,2a1078ce,0e5302f8}_cells.tsv`（各 21 格）、`tl_display_build4_053516.tsv`（4 格）、`tl_display_c6baf980_min.tsv`、`tl_display_c6baf980_rule.tsv`。
- 规则探针：`dz1_only_scalar.m` / `dz2_only_mat.m` / `dz3_echo_then_fprintf.m` / `dz4_fprintf_then_echo.m` / `dz5_two_scalars.m` + 对应 `TL_*` bin。
- REPL：`REPL_c6baf980.{stdout,stderr}.bin`（152 B / 104 B，`3FF87B22…`）、`REPL_0e5302f8.{stdout,stderr}.bin`（同 sha）、`repl_probe.ps1`。
- 脚本：`gen_cells.ps1`、`capture_tl_run.ps1`、`run_matlab_psi.ps1`、`analyze_cells.ps1`（全部 ASCII-only，可重放）。

---

## 7. 结论

**GO-WITH-RISK** —— 取证、影响面量化、分批建议三项都已完成且全部有原始字节支撑（39 格 + 5 枚 exe + REPL + MATLAB R2026a 真值），影响面已量到「真正受力只有 2 个断言点」这种可裁决的程度。

同时必须直说三条与任务书不一致、且**会让原定批次计划失效**的实测事实：

1. 差异不是「块式 vs 行内」一条，而是 **16 条**（§2.6），其中**回显触发条件（F1，仅末条 vs 逐条）**与 **`format compact/loose` 完全无效（F11）** 根本不属于「形态对齐」范畴；F11 还是 P1 的前提，不先做 P7，P1 的空行永远对不上。
2. 「TL 全行内」不成立：数组本来就是块式，只是列对齐与空行收尾不同；`single` 标量也是块式。
3. 相对 exe 而言形态**完全稳定**（5 枚构建 21/21 逐字节相同），所以这批改动**不会**被某个新构建顺手带好，也不会被新构建带坏——它是长期存在、需要显式决策的一摊。

风险：P1 一动手就会撞上 `engine_contract.rs:229`（leader 已点名不许碰）+ `third_party` 内部 `tests.rs:13236`（锁行内）与 `display.rs:412`（锁块式）**互相矛盾**的口径。⇒ **请 leader 先裁决「标量回显到底以哪一形态为准」再开 P1**，否则改哪边都会红一边；这属于口径裁决，我不自行选边（按「成员分歧原样上报」纪律）。

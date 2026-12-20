# TL-L3-CELL-NEWLINE-SEPARATOR · 第一阶段零构建取证矩阵

时间：2026-12-08 03:2x–03:5x · 执行人：runtime-lead · 任务：`TL-L3-CELL-NEWLINE-SEPARATOR` (r1，第一阶段：只取证、不改代码)
性质：**零构建**（未起任何 cargo build/test/runner 复跑，未碰 `target\debug`）

## 0. 被测二进制（固化副本，复算后与任务书一致）

```
path   = F:\软件开发\TensorLab\target\artifacts\tensorlab-printfg-614f2b43-20261207-211112.exe
bytes  = 180,756,480
mtime  = 2026-12-07 21:11:12
sha256 = 614F2B43F23AB873029253778D60CF1874BBFB738297CCB714EFBD19CEFEA457
```
MATLAB 真值来源：`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe`，`-batch`，版本回执 `@MATLAB_VER 26.1.0.3203278 (R2026a)`。

**重要前提**：该副本是 build3 产物（21:11:12），**已包含本单 B 项改动**（`parse_cell`/`parse_matrix` 接受换行作行分隔）。因此下表测的是「已修后的现状」，不是 19:34 那个旧 exe 的行为。

## 1. 方法（复跑材料全部在本目录）

| 文件 | 作用 |
|---|---|
| `make_cases.ps1` | 生成 27 个用例；**逐字节控制行尾**（LF / CRLF），末行带换行 |
| `cases_index.tsv` | 用例 → 文件 → 行尾 → bytes |
| `run_tl.ps1` | 用固化副本逐例实跑；`System.Diagnostics.Process` 直驱（PS5.1 的 `Start-Process -PassThru` 取不到 ExitCode，且重定向句柄不释放） |
| `<case>.tl.out.txt` / `<case>.tl.err.txt` | 每例原始 stdout / stderr |
| `tl_results.tsv` | 每例 exit / out_bytes / err_bytes / 两路单行摘要 |
| `matlab_truth_run.m` | MATLAB 侧**一次批处理**跑完所有格（14 s / exit=0） |
| `matlab_truth.out.txt` / `.err.txt` | MATLAB 原始 stdout / stderr |

## 2. 逐格矩阵（27 格，无 `not-tested`）

TL 列的 `2 2` 等为 stdout 原文（含前导空格）；`ERR` 表示 exit=1 且 stdout 为空、错误只走 **stderr**。

| # | 形态 | 输入原文（`⏎` 表示实际换行） | 行尾 | TL 结果 | MATLAB 结果 | 一致 | 证据（公共前缀见 §1） |
|---|---|---|---|---|---|---|---|
| 1 | 矩阵·换行分隔行 | `x = [1 2⏎3 4]; disp(size(x))` | LF | `2 2` exit0 | `2 2` | ✔ | `m01_nl_lf` |
| 2 | 同上 | 同上 | CRLF | `2 2` exit0 | `2 2` | ✔ | `m01_nl_crlf` |
| 3 | 矩阵·分号分隔 | `x = [1 2; 3 4]; disp(size(x))` | LF | `2 2` exit0 | `2 2` | ✔ | `m02_semi_lf` |
| 4 | 同上 | 同上 | CRLF | `2 2` exit0 | `2 2` | ✔ | `m02_semi_crlf` |
| 5 | 矩阵·换行+分号混用 | `x = [1 2⏎3 4; 5 6]; disp(size(x))` | LF | `3 2` exit0 | `3 2` | ✔ | `m03_mix_lf` |
| 6 | 矩阵·空行 | `x = [1 2⏎⏎3 4]; disp(size(x))` | LF | `2 2` exit0 | `2 2` | ✔ | `m04_blank_lf` |
| 7 | 矩阵·行内多空格 | `x = [1    2⏎3    4]; disp(size(x))` | LF | `2 2` exit0 | `2 2` | ✔ | `m05_multispace_lf` |
| 8 | 矩阵·制表符分隔 | `x = [1→2⏎3→4]; disp(size(x))`（`→`=TAB） | LF | `2 2` exit0 | `2 2` | ✔ | `m06_tab_lf` |
| 9 | cell·逗号+换行 | `p = {1,2⏎3,4}; disp(size(p))` | LF | `2 2` exit0 | `2 2` | ✔ | `c01_comma_lf` |
| 10 | 同上 | 同上 | CRLF | `2 2` exit0 | `2 2` | ✔ | `c01_comma_crlf` |
| 11 | cell·空格+换行 | `p = {1 2⏎3 4}; disp(size(p))` | LF | **ERR** exit1 `expected '}' to close cell literal (found: '2')` @pos7 | `2 2` | ✘ | `c02_space_lf` |
| 12 | 同上 | 同上 | CRLF | **ERR** exit1 同文本 @pos7 | `2 2` | ✘ | `c02_space_crlf` |
| 13 | cell·字符串元素跨行 | `p = {'ab','cd'⏎'ef','gh'}; disp(size(p))` | LF | `2 2` exit0 | `2 2` | ✔ | `c03_str_lf` |
| 14 | 同上 | 同上 | CRLF | `2 2` exit0 | `2 2` | ✔ | `c03_str_crlf` |
| 15 | 函数实参跨行 | `disp(max(1,⏎2))` | LF | **ERR** exit1 `unexpected token: Newline` @pos11 | **ERR** `Unexpected end of line` 行1 列12 | ⚠ 双方均拒绝，**错误文本不同** | `f01_arg_lf` |
| 16 | 同上 | 同上 | CRLF | **ERR** exit1 同文本 @pos12 | **ERR** 同行1 列12 | ⚠ 同上 | `f01_arg_crlf` |
| 17 | 实参内含换行矩阵 | `disp(size([1 2⏎3 4]))` | LF | `2 2` exit0 | `2 2` | ✔ | `f02_mat_in_call_lf` |
| 18 | 同上 | 同上 | CRLF | `2 2` exit0 | `2 2` | ✔ | `f02_mat_in_call_crlf` |
| 19 | 注释 `%` 之后换行 | `x = 1; % note⏎y = 2; disp(x+y)` | LF | `3` exit0 | `3` | ✔ | `n01_comment_then_nl_lf` |
| 20 | 矩阵内注释后换行 | `x = [1 2 % row1⏎3 4]; disp(size(x))` | LF | `2 2` exit0 | `2 2` | ✔ | `n02_comment_in_matrix_lf` |
| 21 | `...` 续行后换行（矩阵内） | `x = [1 2 ...⏎3 4]; disp(size(x))` | LF | `1 4` exit0 | `1 4` | ✔ | `k01_cont_matrix_lf` |
| 22 | `...` 续行（表达式内） | `y = 1 + ...⏎2; disp(y)` | LF | `3` exit0 | `3` | ✔ | `k02_cont_expr_lf` |
| 23 | 越界/索引对照 | `a = [1 2⏎3 4]; disp(a(2,1))` | LF | `3` exit0 | `3` | ✔ | `i01_index_lf` |
| 24 | 同上 | 同上 | CRLF | `3` exit0 | `3` | ✔ | `i01_index_crlf` |
| 25 | **对照**·cell 空格分隔（**单行、无换行**） | `p = {1 2}; disp(size(p))` | LF | **ERR** exit1 `expected '}' … (found: '2')` @pos7 | `1 2` | ✘ | `c04_singleline_space_lf` |
| 26 | 对照·cell 单行分号 | `p = {1,2;3,4}; disp(size(p))` | LF | `2 2` exit0 | `2 2` | ✔ | `c05_singleline_semi_lf` |
| 27 | 对照·cell 单行逗号 | `p = {1,2}; disp(size(p))` | LF | `1 2` exit0 | `1 2` | ✔ | `c06_singleline_comma_lf` |

统计：**27 格中 24 格结果一致**（22 格输出逐字符一致 + 2 格双方均拒绝）；**3 格不一致**（#11 #12 #25），另 1 类（#15 #16）为"接受度一致、错误文本不同"。

## 3. 结论

### 3.1 行尾类型无影响（LF vs CRLF 七组成对全同）
成对用例 `m01` / `m02` / `c01` / `c03` / `f01` / `f02` / `i01` 的 TL 与 MATLAB 结果在两行尾下**完全一致**：换行是否被正确当作行分隔**与行尾类型无关**。CRLF 下的唯一差异是错误信息里的列号（`pos11` → `pos12`），因为 CR 使字节偏移 +1——**是列号口径，不是行为差异**。

### 3.2 换行作行分隔：在当前副本上已正确（与 19:34 旧观察相反）
`m01`（LF 与 CRLF）TL 均给出 `2 2`、`i01` 给出 `a(2,1)=3`、`m03` 混用给出 `3 2`、`c01`/`c03` 跨行 cell 给出 `2 2`，全部与 MATLAB 相同。
⇒ **19:34 记录的「`[1 2⏎ 3 4]` ⇒ TL 1×4」「`[1⏎2]` ⇒ TL 1×2」属旧 exe `A9E30D42…`（18:23:54，未含 B 修复）的行为，不得再作为现状引用。** 本单 r1 背景里那三条"已知三格"的**现状已变**，需按本表更新。

### 3.3 唯一真实实现差异：cell 字面量的**空格分隔元素**（与本单换行无关）
`{1 2}` 在**单行、无换行**下即失败（#25）⇒ 失败原因是"cell 元素之间不接受空格分隔"，**不是**换行被当列分隔。`{1,2}`（#27）、`{1,2;3,4}`（#26）、`{1,2⏎3,4}`（#9）均正常。
**最小复现（本单结论）**：
```
p = {1 2};
disp(size(p))
```
TL：exit=1，stdout 空，stderr `Error: Syntax error at position 7: expected '}' to close cell literal (found: '2') (expected: '}')`
MATLAB：stdout `     1     2`，exit=0
⇒ 这是**另一处解析缺口**（cell 内空格分隔 / 隐式列分隔），建议**另立单**，不并入"换行作行分隔"这个已收敛的缺陷。

### 3.4 函数实参跨行：MATLAB 同样拒绝
`disp(max(1,⏎2))` MATLAB R2026a 也报 `Unexpected end of line`（行1 列12），因此 TL 的拒绝**不是缺口**；差异仅在错误措辞与是否把 `Newline` 作为 token 名称暴露。**不建议按"MATLAB 接受"去改**——那会与真值相反。

### 3.5 其它边界均已对齐
空行（#6，空行被忽略）、行内多空格（#7）、TAB 分隔（#8）、注释后换行（#19 #20）、`...` 续行（#21 `1 4` = 行被拼接、#22）、越界索引取到 `3`（#23 #24）——逐格与 MATLAB 相同。

## 4. 过程披露（如实登记）

1. **一次污染并已修正**：首轮 `run_tl.ps1` 用 `-Filter '*.m'` 把本目录的 `matlab_truth_run.m`（MATLAB 驱动）也当成用例送进了 TL，产生一行伪结果（TL 把 MATLAB 驱动当脚本执行）；已在 `run_tl.ps1` 加 `Where-Object { $_.Name -notlike 'matlab_*' }`，删除该例残留 `.tl.out/err.txt` 后重跑，`tl_results.tsv` 现为 27 例干净结果。伪结果未进入 §2 表。
2. **PS 5.1 两个坑**：脚本内非 ASCII 字面量（仓库路径含中文）被当 ANSI 读坏 ⇒ 脚本改为 ASCII-only + `$PSScriptRoot/..` 相对定位；`Start-Process -PassThru` 取 `ExitCode` 返回空 ⇒ 改 `System.Diagnostics.Process` 直驱。两种写法都记在脚本注释里。
3. **TL 错误双打**：`c02`/`c04`/`f01` 的 stderr 里同一条错误出现两次（VM 一次 + CLI 一次），stdout 为 0 B。

## 5. 本阶段边界

- 未改一行代码；未起任何 cargo；未碰 `target\debug\tensorlab.exe`（numeric 构建窗口）。
- 无 `not-tested` 格：本单要求的 6 类形态（矩阵/cell/函数实参/行尾/注释与续行/越界对照）已逐条覆盖。
- 第二阶段（修实现）等 Leader 给锚。若定位为"cell 空格分隔"，那是另一处 parser 逻辑，**不属于本单"换行作行分隔"的处理范围**，请裁定是否另立单。

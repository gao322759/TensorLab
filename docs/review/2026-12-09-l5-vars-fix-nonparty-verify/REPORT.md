# TL-VERIFY-L5-VARS-FIX-NONPARTY · 非当事人复核：run 失败路径变量发布

- 复核对象：`TL-L5-FAILED-RUN-VARS-BINDING`（runtime-lead），当事人报告 `docs\review\2026-12-08-failed-run-vars-binding\REPORT.md`
- 取证时间：2026-12-09 01:20–01:5x（+08:00）
- 取证目录：`F:\软件开发\TensorLab\.tmp\l5varsverify\`（脚本 / 用例 / 采集输出 / `manifest.tsv`）
- 本单**不产生任何代码改动**：不改实现、不改断言、不改用例、不动 `tests\toolbox_compare.mjs`

## §0 结论先行

**GO** —— 四条判据全部通过，**未发现任何过度发布**。

| 判据 | 结果 | 证据锚 |
|---|---|---|
| ① 正向不回归（7 格正例，值等于 MATLAB） | **7/7 通过** | §4.1 |
| ② 三负例 `v02/c`、`v03/B`、`v06/v` 仍 ABSENT | **3/3 通过**（MCP 与 CLI 各一遍） | §4.2 |
| ②′ 我自加的第四条负例 `v12/g`（编译期名字但从未执行） | **ABSENT（通过）** | §4.2 |
| ③ 边界粒度（失败语句自身目标 / 块内赋值 / 同行逗号） | **3/3 通过** | §4.3 |
| ④ 会话级影响面（失败后同会话仍可用） | **通过**（改前受影响、改后正常） | §4.4 |

存在两处与 MATLAB 不一致，但**都不是本单引入、也都不是「过度发布」**，且当事人都已登记：`v02` 的 `a`/`b`（lowering 期报错⇒前面语句没跑，属**少发布**）、失败路径 `clear` 不生效（属**少删除**）。前者列为未验证（不属本单四条判据），后者我独立复测确认「两端一致、修前修后一致」（§6.2）。

---

## §1 被复核产物的三元组（我自己算的，不采信当事人表格）

| 角色 | 文件 | 字节 | mtime | sha256 |
|---|---|---|---|---|
| 改后 CLI | `target\artifacts\tensorlab-failedvars4-C5CCBC18-20261209-011151.exe` | 180,763,136 | 2026-12-09 01:10:15.682 | `C5CCBC18B0371D5D2CE92954580BA6234D35F992546BE832C07983697AB4D46E` |
| 改后 MCP | `target\artifacts\tl-mcp-server-failedvars4-7D776713-20261209-011151.exe` | 180,558,336 | 2026-12-09 01:11:06.802 | `7D776713393B2997501893C79876ABB10261101AF826435F5991C43F9663C319` |
| 改前 CLI（冻结基座） | `target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe` | 180,750,848 | 2026-12-08 22:06:05.311 | `C6BAF9809B468271FF43868B8CEC6C66D0B9D068C38F516868F33F310CCDDAAD` |
| 改前 MCP（冻结基座） | `target\artifacts\tl-mcp-server-v2final-EEB97CF9-20261208-220607.exe` | 180,544,000 | 2026-12-08 22:06:07.631 | `EEB97CF958C5CA8C029B1DD644BE18F2DFC2FD3F43C6A84019609AD7F7D187BE` |
| 改码文件 | `third_party\runmat\runmat-core\src\session\run.rs` | 97,828 | 2026-12-09 01:04:20.251 | `9B1B3AA5E842359E7E5CD872D160509A1C5E999B953D83D54032C20F67E9CA5F` |

`run.rs` 编码事实：**口径 A = 口径 B = 2309 行**，LF 2309 / CR 0 / 无 BOM / 末字节 `0x0A` / `U+FFFD` 0 个。（口径 A 用 `(Get-Content).Count`，口径 B 用 `[System.IO.File]::ReadAllLines($f, UTF8Encoding($false)).Count`；本文件 A=B，故此处不存在坑 38 的分歧。）

**时序自洽**：源码 mtime 01:04:20.251 **早于**两颗改后 exe 的构建时刻（01:10:15 / 01:11:06），不存在「先出 exe 后改源码」的倒置。

**我没有复算当事人报告里任何 raw 输出的 sha**，理由见 §2：本单的价值在独立采集，不在复核他的字节。（另：当事人口径「落在 23:53–01:19 写盘故障窗口内的产物不可信」按**卷**判不成立——C: 才是 0 字节者，F: 全程有空间，`target\artifacts` 与 `docs\review` 都在 F: 上；此口径由 leader 于 01:23 更正。）

## §2 方法与「同输入」控制

- **自写采集器**（不复用当事人 Buffer）：`mcpcap.mjs`（4,608 B / `2C7AB727…B16DB0`）、`replcap.mjs`（3,299 B / `3235FCB7…2C520E50`）。两侧共用同一份 `plan.json` 动作序列，保证 MCP 与 CLI 跑的是**同一个计划**。
- **before/after 共用同一 cwd**：两轮都以 `.tmp\l5varsverify\work` 为工作目录，消除路径长度差异带来的噪声。
- **同输入控制（硬证据，不是声明）**：

| 面 | 改前输入 | 改后输入 | 判定 |
|---|---|---|---|
| CLI | `cli_before.input.bin` 569 B / `DF3637196C11FFFCD8029A293E69029E2CC925E00FF684E578F6B7B837B0D184` | `cli_after.input.bin` 569 B / **同 sha** | 同一份 stdin |
| MCP | `mcp_before.requests.bin` 3,140 B / `1AAE39BD3B202272418F0C094B86F1D48269E56EBD0201C1CBAF34E130361C2C` | `mcp_after.requests.bin` 3,140 B / **同 sha** | 同一份 NDJSON |

- 每次采集都**先校验 exe sha**（`shaMatches=true` 在全部 16 份 `*.summary.json` 里），sha 不符则该轮不成立。
- **真值自取**：MATLAB R2026a 真值由我自己写驱动取，不引用当事人 `matlab_truth_*.tsv`。

## §3 MATLAB R2026a 真值（自采）

- MATLAB：`26.1.0.3203278 (R2026a)`；`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -batch mlrun`（`-WorkingDirectory` 设为取证目录；**命令行为纯 ASCII**，路径写在 .m 里由 MATLAB 按 UTF-8 读取——中文路径直接进 `-batch` 参数会在 PS 5.1 → 原生进程的码页转换中损坏，见 §8 自曝 2）
- 驱动：`mltruth.m` 1,348 B / `CEF972D4…1448A793`（逐 case `evalin('base','clear')` → `try run(case)` → `who` + 逐名取值）、`mlrun.m` 330 B / `0E2FD834…B343E5`、`mlrun2.m` 1,235 B / `4ADECAEE…D8D86BF`
- 输出：`out\ml_truth.tsv` 576 B / `183B94566C630F1AECFE8A34287C304AB0FD0F577F2705F46CBAA580AD1DBC5F`；`out\ml_truth_v10.tsv` 123 B / `E9B0548EA29D68F13C1584A04BD3289464121B24E3D5CDCC5182DE26B526E146`；`out\ml_stdout.txt` 186 B / `ml_stderr.txt` **0 B**；MATLAB 两次都 exit 0

| case | 脚本 | MATLAB 报错 ID | 报错前赋值的变量（真值） |
|---|---|---|---|
| v01 | `x = 1;` + `undefined_fn_xyz(2);` | `MATLAB:UndefinedFunction` | `x = 1` |
| v02 | `a = 5; b = a+1;` + `c = a*missing_var_q;` | `MATLAB:UndefinedFunction` | `a = 5`、`b = 6`；**c 无** |
| v03 | `A = [1 2;3 4];` + `B = A*[1 2];` | `MATLAB:innerdim` | `A = [1 2;3 4]`；**B 无** |
| v05 | `z = 3;` + `error('mlv:stop',…)` | `mlv:stop` | `z = 3` |
| v06 | `s = struct('a',1);` + `v = s.b;` | `MATLAB:nonExistentField` | `s`（fields=a）；**v 无** |
| v07 | `y = 7`（无分号）+ 报错 | `MATLAB:UndefinedFunction` | `y = 7` |
| v08 | `p = 1, q = undefined_fn_qq();` | `MATLAB:UndefinedFunction` | `p = 1`；**q 无** |
| v09 | `if true / w1 = 42; / end` + 报错 | `MATLAB:UndefinedFunction` | `w1 = 42` |
| v12 | `if false / g = 9; / end` + 报错 | `MATLAB:UndefinedFunction` | **无（g 不存在）** |
| v10（两步） | 会话先 `x = 7`，再跑 `x = 1; clear x; 报错` | `MATLAB:UndefinedFunction` | `x` **被删掉**（`AFTER` 为空）；fresh 场景同样为空 |

用例文件（我自己的，非当事人副本）：`cases\v01.m`…`v10.m`、`v12.m`、`vc_ok.m`、`vc_setx.m`，逐个 sha 见 `manifest.tsv`。

## §4 逐判据裁决

动作序列（`plan.json`，28 步，MCP 与 CLI 共用）：`run v01 → vars → eval x → run v03 → vars → eval A → eval B → run v06 → vars → eval s → eval v → run v07 → vars → eval y → run v08 → vars → eval p → eval q → run v09 → vars → eval w1 → run v05 → vars → eval z → run v02 → vars → eval c → eval a`。

### 4.1 判据①：正向不回归（7 格，MCP 与 CLI 双侧）

改后 MCP `out\mcp_after.stdout.bin` 9,807 B / `EEE186F48B0A42D1DFC38F515F13D534242FC0DF09E42465E7633713CA4F0610`，stderr **0 B**，exit 0，29/29 请求有应答、非 JSON 行 0。
改后 CLI `out\cli_after.stdout.bin` 2,964 B / `7CBD96B097365D43DA95A395C3B14ACB2F91C2B3E9A756E0973CDFCE76F9E5CF`，exit 1（非交互会话里有失败行的既定行为）。

| # | 格 | TL 改后（MCP `vars` / `eval`） | TL 改后（CLI） | MATLAB 真值 | 判 |
|---|---|---|---|---|---|
| 1 | v01 · `x` | `vars` = `[x]`（8 B，preview `1`）；`eval x` → `x = 1` | `vars` 表含 `x 1x1 8 double`；`x = 1` | `x = 1` | ✓ |
| 2 | v03 · `A` | `vars` 含 `A`（2x2，preview `[1 3 2 4]`）；`eval A` → `A =\n\n  1  2\n  3  4` | 表含 `A 2x2 32 double`；`A =` + 4 行矩阵 | `A = [1 2;3 4]` | ✓ |
| 3 | v05 · `z` | 表含 `z`，preview `3`；`eval z` → `z = 3` | 表含 `z`；`z = 3` | `z = 3` | ✓ |
| 4 | v06 · `s` | 表含 `s`（struct）；`eval s` → `s = struct {a: 1}` | 表含 `s`；`s = struct {a: 1}` | `s`，fields=a | ✓ |
| 5 | v07 · `y` | 表含 `y`，preview `7`；`eval y` → `y = 7` | 表含 `y`；`y = 7` | `y = 7` | ✓ |
| 6 | v08 · `p` | 表含 `p`，preview `1`；`eval p` → `p = 1` | 表含 `p`；`p = 1` | `p = 1` | ✓ |
| 7 | v09 · `w1` | 表含 `w1`，preview `42`；`eval w1` → `w1 = 42` | 表含 `w1`；`w1 = 42` | `w1 = 42` | ✓ |

**成功路径不回归（我自加，`plan3.json`）**：`run vc_ok`（`x2 = 11; y2 = 22;`）→ `vars` = `[x2(11), y2(22)]`，改前改后**逐字节相同**（MCP 该段 `stdout` 内容一致；CLI `cli_before_plan3.stdout.bin` 539 B / `cli_after_plan3.stdout.bin` 592 B，差异只来自后面失败段是否发布 `x`）。

### 4.2 判据②：负例仍然 ABSENT（**头号否决项**）

| 负例 | 出处 | 改后 MCP 原文 | 改后 CLI 原文 | 判 |
|---|---|---|---|---|
| `c` | v02 失败语句自身目标 | `"ERROR: undefined variable 'c'\n"` | `Error: undefined variable 'c'` | **ABSENT** ✓ |
| `B` | v03 失败语句自身目标 | `"ERROR: undefined variable 'B'\n"` | `Error: undefined variable 'B'` | **ABSENT** ✓ |
| `v` | v06 失败语句自身目标 | `"ERROR: undefined variable 'v'\n"` | `Error: undefined variable 'v'` | **ABSENT** ✓ |
| `g`（**我自加的第 4 条**） | v12：`if false, g = 9; end` + 报错（名字在编译期表里，但从未执行） | `vars` = `[]`；`eval g` → `"ERROR: undefined variable 'g'\n"` | `No variables in the workspace.`；`Error: undefined variable 'g'` | **ABSENT** ✓ |

`vars` 表格面上也没有任何 `0`/空值替身：v02 之后的 `vars` 与 v03 之后逐项相同（未新增 `a`/`b`/`c`），v03 之后为 `{A, ans, x}`、v06 之后为 `{A, ans, s, x}`，**三格都没有出现在表里，也没有 0 值占位**。

`v12` 这条是我特意加的：如果实现改成「按编译期名字表全量发布」，`g` 会以 `0` 出现——**这正是「过度发布」最容易的失手形态**，而当事人的三条负例都覆盖在「失败语句自身目标」上，测不到这个面。实测 `v12` 改前改后 stdout **逐字节相同**（`mcp_before_v12.stdout.bin` 与 `mcp_after_v12.stdout.bin` 同为 411 B / **同 sha** `3DB007FD36990B0C7E6B4BC5C0E8B9A1C75DF4A09FD36787F83C2CD0650E0600`）⇒ 修复没有把「未执行的名字」发布出来。

### 4.3 判据③：边界粒度（独立重测，未照抄当事人格子）

| 粒度断言 | 构造 | 实测 | MATLAB | 判 |
|---|---|---|---|---|
| 失败语句**自身目标不建** | v02 `c` / v03 `B` / v06 `v` / v12 `g` | 四条全 ABSENT（§4.2） | 同 | ✓ |
| **块内已成功赋值保留** | v09 `if true / w1 = 42; / end` + 报错 | `w1` 在，值 42 | `w1 = 42` | ✓ |
| 粒度是**语句**不是行 | v08 `p = 1, q = undefined_fn_qq();`（同一行两条） | `p = 1` 在；`q` ABSENT | `p = 1`；`q` 无 | ✓ |

### 4.4 判据④：会话级影响面

同一会话内、失败 `run` 之后继续用变量（改前/改后对照，MCP 见 `mcp_before/after.stdout.bin`，CLI 见 `cli_before/after.stdout.bin`）：

| 步骤 | 改前（冻结基座） | 改后 |
|---|---|---|
| `run v01`（失败）→ `vars` | MCP `"[]"`；CLI `No variables in the workspace.` | MCP `[x]`；CLI 表含 `x` |
| `→ eval x` | MCP `"ERROR: undefined variable 'x'\n"`；CLI `Error: undefined variable 'x'` | MCP `"x = 1\n"`；CLI `x = 1` |
| `run vc_ok → vars → run v01(失败) → vars` | MCP `[ans, x2, y2]`（**失败后新变量 x 不在**，会话原有 `x2/y2` 仍在） | MCP `[ans, x, x2, y2]`（新变量 `x = 1` 发布，原有 `x2 = 11`、`y2 = 22` 保留） |

⇒ 判据④成立：改前会话内变量在失败后**真的丢了**（不只是面板少一行），改后恢复；且**不会顺手把会话原有变量清掉**。

## §5 CLI 与 MCP 双端一致性

- 同一 `plan.json`、同一 cwd、同一批 exe 家族下，**每一步的变量名集合与取值两端逐项相同**：`[x]` → `[A, ans, x]` → `[A, ans, s, x]` → `[… y]` → `[… p …]` → `[… w1 …]` → `[… z]` → 末段仍含 `x`。
- 三个负例两端同 ABSENT（§4.2）；`v12` 两端同为空。
- 两端 stdout 相对改前**同时改变**（CLI `A6D007C4…` 409 B → `7CBD96B0…` 2,964 B；MCP `FA6B000E…` 2,614 B → `EEE186F4…` 9,807 B），不是单端补丁造成的假象。

## §6 与当事人报告的交叉核对（只做对照，不作为我的判据来源）

### 6.1 一致的部分

当事人 §6.1 的 31 请求表与我这份独立 28 步序列在**重叠的每一格上一致**：v01 `[x]/x=1`、v03 `[A,ans,x]/A 打表/B 未定义`、v06 `[A,ans,s,x]/s/v 未定义`、v07 `y`、v08 `p` 且 `q` 未定义、v09 `w1=42`、v05 `z=3`、v02 无 `a/b` 且 `c` 未定义。三条负例判定一致（ABSENT）。**两套独立采集在结论维度无分歧。**

### 6.2 我独立复测了他登记的「偏差 3」（`clear` 不生效）

`plan4.json`：会话先 `run vc_setx`（`x = 7`）→ `run v10`（`x = 1; clear x; undefined_fn_cc();`）→ `vars` → `eval x`。

| 面 | 改后实测 | 改前实测 | MATLAB |
|---|---|---|---|
| MCP `run` | `x` 仍在，`eval x` → `x = 7` | 同（`x` 仍在） | `x` **被删** |
| CLI REPL | `x` 仍在 → `x = 7` | 同 | 同 |

⇒ 他的说法成立：**两端口径一致、修前修后一致**，属「少删除」而非「过度发布」，因此**不触发**本单的 NO-GO 规则；缺口本身归 vm 层（他建议的 `TL-L2-WORKSPACE-REPORT-MERGE-ON-NESTED`）。改前改后 MCP stdout **逐字节相同**（866 B / `059AF182…E094B6`），也证明这个缺口不是本修复引入的。

### 6.3 我**没有**复核的部分（不要理解成认可）

- 他的 §7 回归（`adversarial` 6 passed / 5 failed、`tl-kernel` 4 target 中 1 红）：本单不重跑，**未验证**。
- 他的 `used_jit = true` 且中途失败的路径（§8.1）：我没构造出命中用例，**未验证**。
- 他的偏差 1（`undefined variable` 在 lowering 期报）与偏差 2（失败路径不发布 `ans`）：只在我的 v02 里看到「`a`/`b` 也未发布」这一**同族现象**（属少发布），v11/v17 的 `ans` 面**未测**。
- 桌面端变量面板：**未验证**（未跑 GUI）。

## §7 未验证 / 未覆盖清单

1. 桌面端（Tauri 变量面板）：**未验证**。它与 MCP 同走 `engine.variables()` 属代码推理，不作为验收证据，也不写成「不受影响」。
2. `used_jit=true` 失败路径：**未验证**（未构造出用例）。
3. `v10` 的两步场景我只做了「会话先有 `x=7`」与 MATLAB 对照；`clear` 删除的层归属判定（`LAST_WORKSPACE_ASSIGNED_REPORT` 被外层空 report 覆盖）是他的推测，我**未验证其机理**。
4. 我只测 `zh_CN` locale 下的 MATLAB；本单只判「变量在不在 / 值是多少」，不依赖报错文案。
5. 我未在改后 exe 上跑任何 `cargo test`（本单不承担回归口径，那是他 §7 的范围）。

## §8 自曝（过程瑕疵，独立成节）

1. **自写采集器首版把证据写到了项目外**：`new URL(import.meta.url).pathname` 在非 ASCII 路径下是**百分号编码**的，我只剥了盘符前的 `/`，于是 `out` 目录被解析成 `F:\%E8%BD%AF%E4%BB%B6%E5%BC%80%E5%8F%91\TensorLab\.tmp\l5varsverify\out\`（字面 `%` 目录，落在 F: 根下、项目树外）。
   - 影响：首轮各次采集的 `.bin`/`.summary.json`（**56 文件 / 81,867 B**）全在该树里。
   - 处置：改用 `fileURLToPath` 修正 → 用 `runall.ps1` **重跑全部 16 次采集**，证据重新落在项目内 `.tmp\l5varsverify\out\`；随后删除该树（删除后 `Test-Path=False`）。
   - **本报告所有数字都取自重采后的项目内文件**，无一条来自已删的树；我也没有把旧树的字节写成证据。
2. **`runall.ps1` 的相对路径少算一级**（`..\..\..\target\artifacts` 应为 `..\..\target\artifacts`），首轮 16 次全部 `ENOENT`；已修正并重跑（`out\runall.log.txt` 915 B / `95A44AB2…0B1BCE`，16 行 `nodeexit=0`）。
3. **MATLAB 命令行不能带中文路径**：首轮把 `cd('F:/…/软件开发/…')` 放进 `-batch` 参数，结果 exit 0 但 stdout **0 B**、目标 tsv 未生成（PS 5.1 → 原生进程的码页转换损坏）。改为「命令行纯 ASCII + `-WorkingDirectory` 指到取证目录 + 路径写在 .m 内」后才成功；`out\ml_t1_out.txt` 10 B 是先做的 `disp(42)` 冒烟。
4. **CLI stderr 含易变的 `[VM xx.x ms]` 行**：同一输入两次运行的 `stderr` 字节数与 sha **不相同**（如 `cli_before.stderr.bin` 1,116 B → 1,115 B）。所以本单**不用 CLI stderr 的字节/sha 当稳定性证据**，CLI 侧的判据只用 stdout 文本与 `vars` 表；MCP 侧 stderr 恒为 0 B（`e3b0c442…7852b855`），不受影响。
5. 我**没有**去核当事人 raw 输出的 byte/sha（见 §1 末），这不构成「他不可信」的暗示，只是本单不做重复劳动。

## §9 证据清单

完整清单（111 条，含 bytes + sha256）见 `.tmp\l5varsverify\manifest.tsv`。关键件：

| 文件 | 字节 | sha256 |
|---|---|---|
| `out\mcp_after.stdout.bin` | 9,807 | `EEE186F48B0A42D1DFC38F515F13D534242FC0DF09E42465E7633713CA4F0610` |
| `out\mcp_before.stdout.bin` | 2,614 | `FA6B000E44DA4B16BDE4431C3FCF43AFF9F58AB525F0A4FE843618710D1E1C3A` |
| `out\mcp_after.stderr.bin` | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` |
| `out\cli_after.stdout.bin` | 2,964 | `7CBD96B097365D43DA95A395C3B14ACB2F91C2B3E9A756E0973CDFCE76F9E5CF` |
| `out\cli_before.stdout.bin` | 409 | `A6D007C47D96C35F380310E2CB927B9BB552491B70E0D4C0DEC3CD275561F259` |
| `out\mcp_after_v12.stdout.bin` = `out\mcp_before_v12.stdout.bin` | 411 / 411 | 同为 `3DB007FD36990B0C7E6B4BC5C0E8B9A1C75DF4A09FD36787F83C2CD0650E0600` |
| `out\mcp_after_plan4.stdout.bin` = `out\mcp_before_plan4.stdout.bin` | 866 / 866 | 同为 `059AF182C4E3C1614D3227CCA0E3BDF06BA7D08259EA8113E7A3433FCDE094B6` |
| `out\mcp_after_plan3.stdout.bin` | 1,724 | `A21AD8FAD56585F0BC89DF2B6EF55E7174B1F82F9C8FA3983807C5993FA47917` |
| `out\cli_after_plan3.stdout.bin` | 592 | `9C20F7868BEE5901F837597864AC01132F3A7F2C2808A5C4F933D4852EB39B2F` |
| `out\ml_truth.tsv` | 576 | `183B94566C630F1AECFE8A34287C304AB0FD0F577F2705F46CBAA580AD1DBC5F` |
| `out\ml_truth_v10.tsv` | 123 | `E9B0548EA29D68F13C1584A04BD3289464121B24E3D5CDCC5182DE26B526E146` |
| `mcpcap.mjs` | 4,608 | `2C7AB727FC0173BC08DF14A74D1A5FB570EC480D45B1EF28EF1A29E629B16DB0` |
| `replcap.mjs` | 3,299 | `3235FCB7887B2DE5FCAAB7B5F7599F91029F83FE5797549C2F772DB22C520E50` |
| `mltruth.m` | 1,348 | `CEF972D4F377D53C409D1389D3893CA621817DE9E7BD96A1619113331448A793` |
| `runall.ps1` | 2,771 | `9F5364E765769003ADD4A74F52D0BD81FEF56446EFDA4BE21BD69A795B03A406` |

**复跑方式**（证据可重建）：
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File F:\软件开发\TensorLab\.tmp\l5varsverify\runall.ps1
# MATLAB 真值：
#   Start-Process 'D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe' -ArgumentList '-batch','mlrun'  -WorkingDirectory <取证目录>
#   Start-Process 'D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe' -ArgumentList '-batch','mlrun2' -WorkingDirectory <取证目录>
```

## §10 结论

**GO。**

- 主缺陷（失败路径变量名绑定不发布）在改后 exe 上确实闭合：7 格正例值与 MATLAB 逐项相同，且会话内可继续使用。
- **零过度发布**：当事人三条负例 + 我自加的「编译期名字但未执行」负例（v12 `g`）全部 ABSENT，无 0/空值替身。
- MCP 与 CLI 两端口径一致；改前改后两端口径**同时**改变，不是单端假象。
- 两处 MATLAB 不一致（v02 的 `a/b`、失败路径 `clear`）均为**少发布**方向、均为**修前既有**、且当事人都已登记并另立单，不影响本单 GO。

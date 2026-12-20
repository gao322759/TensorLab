# TL-L8-CLI-PRINT-VERBATIM（app-ide 侧）改动与改前取证

- 任务：`apps\tl-cli\src\main.rs::print_report` 的 `Output` 分支改为**原样输出**（不补换行）；`Error` 分支一字不改。
- 状态：**代码已改，未构建、未跑改后**（Leader 指令：等 runtime 的 `-2i` 源码齐，合并编一次，等 GO）。
- 覆盖范围：`tensorlab run <script.m>` 的真实 stdout 出口（`print_report` 被 `:184` / `:200` / `:230`（run/snapshot/resume）与 `:434`（REPL）共用）。

## 0. 主证据（一行内三段拼接，最小复现）

**本单最有说服力的证据不是"两段被切成两行"，而是"同一行内的三段被切成三行"**（run 路径，真进程，改前基线 `0E5302F8…8C20`）：

```matlab
fprintf('x'); fprintf('y'); fprintf('z\n');
```

| | stdout 逐字节 | hex |
|---|---|---|
| 改前（缺陷） | `"x\ny\nz\n"` | `780A790A7A0A` |
| 改后（要求） | `"xyz\n"` | `78797A0A` |

同一个形状在 REPL 里也复现（`fprintf('p'); fprintf('q'); fprintf('r\n')` → 改前 `p⏎q⏎r⏎`，见 §5.1），说明缺陷在**出口**而不是在某条 fprintf 调用路径上——因为三段之间根本没有换行可以"被切开"，换行是出口加的。

两段用例 `fprintf('a=%d',1); fprintf(' b=%d\n',2)`（报单原始形状，`"a=1\n b=2\n"` → `"a=1 b=2\n"`）仅作报单复现，主证据以本节三段为准。

## 1. 改点（改前 → 改后）

文件 `apps\tl-cli\src\main.rs`，函数 `print_report` 起始行未变（`:469`）。

**改前（`0E5302F8` 树，`:469-498`）**：`Output` 与 `Error` 两个分支形状完全对称，都"拼完再补 `\n`"：

```rust
            StreamEntryPayload::Output { text } => {
                out.push_str(text);
                if !text.ends_with('\n') {
                    out.push('\n');
                }
            }
            StreamEntryPayload::Error { text } => {
                out.push_str(text);
                if !text.ends_with('\n') {
                    out.push('\n');
                }
            }
```

**改后（`:469-505`）**：只动 `Output` 分支，`Error` 分支**逐字未变**，并加注释锁死红线：

```rust
            // Output 分支：**原样输出，不补换行**。
            // …（根因在本处，不在 fprintf；契约：必须与 tl_types::RunReport::console_text() 逐字节一致）
            StreamEntryPayload::Output { text } => out.push_str(text),
            // Error 侧**仍为行导向假设**（其文本本就带 '\n'，此处补换行兜底未带换行的极端情形）：
            // 刻意**不**与 Output 分支对称修改——改成原样会把 stderr 的相邻错误粘连。
            StreamEntryPayload::Error { text } => {
                out.push_str(text);
                if !text.ends_with('\n') {
                    out.push('\n');
                }
            }
```

`ClearConsole => out.clear()`、`print!("{out}")`、`report.error` 打 stderr、`warnings`、`[{tier} {:.1} ms]` 全部未动；`run` 的退出码判定（`:183-187` `if let Some(err) = &report.error { … exit(1) }`）与 REPL 的 `repl_exit_code` 完全未触碰。

## 2. 改前三元组（真进程，改前基线 = 固化副本）

- 二进制：`target\artifacts\tensorlab-l8-0e5302f8-20261207-124236-superset-p7-unverified.exe`
- 180,815,360 B，sha256 `0E5302F842DCEA7C4FFFD98C01DCDA2322CA33C9B9D4C40E5068C37DC5BD8C20`（实测复核，与固化记录一致）
- 脚本：`.tmp\k2probe\print\run_cases.mjs`；原始数据 `.tmp\k2probe\print\pre_fix.tsv` / `pre_fix.json`

| # | 用例源码 | exit | 改前 stdout（逐字节） | hex | 改前 stderr |
|---|---|---|---|---|---|
| 1 | `fprintf('a=%d',1); fprintf(' b=%d\n',2);` | 0 | `"a=1\n b=2\n"` | `613D310A20623D320A` | `[VM 21.0 ms]\n` |
| 2 | `disp(99);` | 0 | `"99\n"` | `39390A` | `[VM 24.0 ms]\n` |
| 3 | `x = 42`（无分号，回显） | 0 | `"x = 42\n"` | `78203D2034320A` | `[VM 23.0 ms]\n` |
| 4 | `warning('m');` | 0 | `"Warning: m\n"` | `5761726E696E673A206D0A` | `Warning: m\n[VM 23.0 ms]\n` |
| 5 | `fprintf('c=%d\n',3); fprintf('d=%d\n',4);` | 0 | `"c=3\nd=4\n"` | `633D330A643D340A` | `[VM 21.0 ms]\n` |
| 6 | `fprintf('x'); fprintf('y'); fprintf('z\n');` | 0 | `"x\ny\nz\n"` | `780A790A7A0A` | `[VM 23.0 ms]\n` |
| 7 | `fprintf('a=%d',1); disp(2);` | 0 | `"a=1\n2\n"` | `613D310A320A` | `[VM 24.0 ms]\n` |

结论（改前）：**凡是不以 `\n` 结尾的 output entry，都会被出口各切一行**。#1 就是报单现象（`a=1` / ` b=2` 两行），#6 更极端（`x y z` 三段各一行），#7 把 `a=1` 与 `2` 切开。带 `\n` 的用例（#2/#3/#5）改前就已经是正确形态——这印证"根因在出口补换行，不在 fprintf 的字节"。

## 3. 改后期望（**待 runtime 真值表确认后再作为判据**）

按"原样输出"推得的期望（与 MATLAB `fprintf` 语义一致）：

| # | 改后期望 stdout | 期望 hex | 相对改前 |
|---|---|---|---|
| 1 | `"a=1 b=2\n"` | `613D3120623D320A` | **变化**（两行 → 一行） |
| 2 | `"99\n"` | `39390A` | 不变 |
| 3 | `"x = 42\n"` | `78203D2034320A` | 不变 |
| 4 | `"Warning: m\n"` | `5761726E696E673A206D0A` | 不变 |
| 5 | `"c=3\nd=4\n"` | `633D330A643D340A` | 不变（不得被合并） |
| 6 | `"xyz\n"` | `78797A0A` | **变化**（三行 → 一行） |
| 7 | `"a=12\n"` | `613D31320A` | **变化**（`a=1` / `2` → `a=12`） |

**本表是我按实现推的，不是判据**。判据以 runtime-lead 的 MATLAB 真值表为准；若其表与上表任一行不符，以 runtime 表为准并回来查改点。

## 4. 与 L0 侧（`crates\tl-types\src\payload.rs::console_text()`）一致性

- 现状快照（2026-12-08 05:58 本机实读）：`console_text()` 在 `:96-116`，`Output` 分支**仍为**"拼完补 `\n`"（`:100-105`），与改前 CLI 完全同形 ⇒ **MCP 侧当前仍是旧行为**，尚未同步。
- 因为 `Output` 分支两侧代码同形、`Error` 侧我未动，同步后的等价性判据是：**同一 `RunReport`（同一 `events` 序列）下，`print_report` 写到 stdout 的字节 == `console_text()` 返回串的字节**。
- 该判据在合并构建后必须**双向各测一次**（CLI `run` 真进程 stdout 逐字节 vs MCP `/run` 返回值逐字节），不能只测一边——这是本单最大风险（分叉在单侧验收下不可见）。

## 5. REPL 共用同一出口（Leader 裁决：一并改，不加枚举）

**`print_report` 与 run 路径共用同一出口：REPL 在 `:434`（`CommandResult::Report(r) => print_report(&r)`）也调它。因此本次是「同一缺陷的一致修复」，不是顺手改。**

裁决（Leader 2026-12-08 06:00）：REPL **一并改**，不加 `StdoutFraming` 枚举。依据是 MATLAB 命令窗里 `fprintf('a')` 之后提示符就接在同一行（`a>> `），"verbatim + 提示符同行"才是对齐的那个；加枚举等于把一个已知偏差用代码框定下来。

### 5.1 改前 REPL transcript（真进程，stdin 管道 = 非 TTY）

- 二进制：同 §2 固化副本（sha256 `0E5302F8…8C20`）；工作目录 `.tmp\k44diag`（含 `f2file.m`）。
- 采集脚本：`.tmp\k2probe\print\repl_transcript.mjs`（把 `0x0A` 显式标成 `<LF>`，让"提示符是否与输出同行"成为字节事实）；原始数据 `.tmp\k2probe\print\repl_pre_fix.txt` / `.json`。
- 喂入 stdin（逐行）：`1 + 1` / `fprintf('a')` / `fprintf('p'); fprintf('q'); fprintf('r\n')` / `x = 42` / `not_defined_xyz()` / `3 + 4` / `exit`

改前 stdout 原文（`<LF>` = 0x0A）：

```text
TensorLab 0.7.0 (kernel: RunMat 0.6.2) — type 'help' for host commands<LF>
>> ans = 2<LF>
>> a<LF>
>> p<LF>
q<LF>
r<LF>
>> x = 42<LF>
>> >> ans = 7<LF>
>> 
```

改前 stdout hex（可核对，不改写）：

```text
54656E736F724C616220302E372E3020286B65726E656C3A2052756E4D617420302E362E322920E280942074797065202768656C702720666F7220686F737420636F6D6D616E64730A3E3E20616E73203D20320A3E3E20610A3E3E20700A710A720A3E3E2078203D2034320A3E3E203E3E20616E73203D20370A3E3E20
```

改前 stderr 原文：

```text
[VM 20.0 ms]<LF>
[VM 21.0 ms]<LF>
[VM 21.0 ms]<LF>
[VM 20.0 ms]<LF>
Error (line 1): Undefined function: not_defined_xyz<LF>
[VM 100.0 ms]<LF>
[VM 20.0 ms]<LF>
Error: 1 REPL line(s) failed in a non-interactive session (stdin is not a terminal); exiting 1<LF>
```

exit code = **1**（由出错行决定，非 TTY 口径）。

读数（改前）：
- `fprintf('a')`（无 `\n`）⇒ 输出 `a` 后**被补了一个换行**，提示符另起一行：`>> a<LF>>> `。
- 一行内三段 `fprintf('p'); fprintf('q'); fprintf('r\n')` ⇒ 被切成 **`p` / `q` / `r` 三行**——REPL 同样有这个缺陷，不只是 run 路径。
- 带 `\n` 的输出（`ans = 2`、`x = 42`、`ans = 7`）形态正确。
- 出错后会话继续（`ans = 7` 仍算出来）、错误行之后的 `ans` 抑制照旧（`>> >> ans = 7` 中的空档）、收尾 banner 与新口径一致。
- **注解（防止以后被误读成"提示符重复"bug）**：`>> >> ans = 7` 里的两个提示符**不是重复**。第一条 `>> ` 是给失败行 `not_defined_xyz()` 的提示符；该行的错误只走 stderr（stdout 上无任何输出条目），因此 stdout 上没有内容把它与下一条提示符隔开；第二条 `>> ` 是下一行 `3 + 4` 的提示符，紧随其后是 `ans = 7`。即「失败行 prompt + 下一行 prompt 相邻」，语义正确。**本次修复不改变这一点**（失败行在 stdout 上仍然没有输出条目），改后应仍为 `>> >> ans = 7`。

### 5.2 改后必须证明的三件事（Leader 附加条件 1）

改后 transcript 要在同一 stdin、同一 workdir、同一条 exe 来源下重采，并逐条对照：

| 观察点 | 改前（已取证） | 改后要求 |
|---|---|---|
| REPL 行框定（唯一允许变化） | `>> a<LF>>> ` / `p`,`q`,`r` 三行 | `>> a>> `（同行）/ `pqr<LF>` 一行 |
| **提示符仍在**（单列，防混淆） | `>> a<LF>>> ` 中第一个 `>> ` 在输出前 | **`>> a>> `**：第一个 `>> ` 必须仍在 `a` 之前；**不得**变成 `a>> `（丢提示符是另一种 bug，不能算通过） |
| 带 `\n` 输出 | `ans = 2`、`x = 42`、`ans = 7` | **逐字节不变** |
| exit code | 1（出错行 + 非 TTY） | **不变** |
| `ans` 回显抑制 | 错误行后空档、`3 + 4` 仍出 `ans = 7`；`>> >> ` 双提示符解释见 §5.1 注解 | **不变** |
| `TL-L8-REPL-EXIT` canary A–E | **5/5 PASS**（控制组，`.tmp\k2probe\print\canary_pre_fix.tsv`） | **仍 5/5** |

### 5.3 若 `cargo test` 因此变红

按 Leader 条件 2：**原样回报红的那条测试原文与断言内容，不自加枚举绕过、不改期望值**。改尺子须走"改尺子要批"的流程。

## 6. 既有测试断言对本缺陷不敏感（如实登记）

`apps\tl-cli\tests\cli.rs` 16 条黑盒的 stdout 断言**全部是 `contains` 子串匹配**（已 grep 核对：无 `assert_eq!` 的逐字 stdout 断言、无 `ends_with('\n')` 类断言）。因此：

- 改后这些用例**会照旧通过**，包括 `contains("a=1")` 这类；
- 但"通过"**不等于"覆盖了本缺陷"**——`contains` 对"一行还是两行"完全不敏感，改前（有缺陷）也是通过的。

**结论：既有断言对本缺陷不敏感，本单的正确性只由 §2/§3 的 hex 级三元组、§0 主证据与 §5.2 的 transcript 对照承载。** 既有 16 条的期望值**一行未改**。

### 6.1 新增断言（加尺子，不改尺子）

文件 `apps\tl-cli\tests\cli.rs`，追加在文件末尾（新起一节注释说明动机），**既有 16 条用例一字未动**；用例总数 16 → **18**（`#[test]` 计数，文件 15,249 B / 443 个 `0x0A`）。新增辅助函数 `hex_of(&[u8]) -> String`（断言失败时把字节事实一起打出来）。

| # | 用例名 | 守的行为 | 期望 stdout（逐字节） | 缺陷态（改前实测） |
|---|---|---|---|---|
| 1 | `run_keeps_newline_less_fprintf_fragment_on_one_line` | `print_report` 的 `Output` 分支**不得给条目补换行**（不带 `\n` 的片段必须与原行拼接） | `b"a=1 b=2\n"`（hex `613D3120623D320A`） | `a=1\n b=2\n`（`613D310A20623D320A`） |
| 2 | `run_neither_splits_fragments_nor_merges_lines` | 同一哨兵的双向版：**上界不切行**（三段拼成一行）+ **下界不并航**（各自带 `\n` 的相邻行不得合并） | `b"pqr\nc=3\nd=4\n"`（hex `7071720A633D330A643D340A`） | `p\nq\nr\nc=3\nd=4\n` |

断言形式是 `assert_eq!(out.stdout, b"…".to_vec(), …)`，即**整段 stdout 字节相等**，不是子串匹配、不是 `trim()` 后比较——这正是既有 `contains` 断言缺的那个维度。两条均在失败消息里附 `stdout_hex` 与 `stdout={:?}`。

- 性质：这是**加尺子**（新增哨兵），不是改尺子（没有放宽/删除/改写任何既有期望），按 Leader 口径不需要用户批。
- 状态：**已写、未跑**——它守的是改后行为，构建前跑必然红（红的正是缺陷本身）；构建后必须与 §8 其余项一起跑，任一条红照 Leader 条件原样回报。
- **flaky 自查（计时行流归属）**：`[{tier} {:.1} ms]` 走 **stderr**（源码 `main.rs:504` 是 `eprintln!`），实战也核实过——改前 7 条 run 用例 stdout hex **全部不含** `5B564D`（`"[VM"`），REPL transcript 的 stdout 同样不含，7/7 + REPL 的 stderr 全部含 `[VM `（脚本 `.tmp\k2probe\print\check_timing_stream.mjs`）。因此逐字节 `assert_eq!(out.stdout, …)` **不会随机器耗时抖动**，断言保持严格，**无需在断言前剔除任何行**（不做静默清洗）。

## 7. 其它登记（非本单范围）

- **既有重复告警**：`warning('m')` 时 stdout 有 `Warning: m\n`（事件），stderr 也有 `Warning: m\n`（`report.warnings`）。改前改后同形，仅登记，不顺手修。
- **未做**：未构建、未跑改后、未改测试、未改 `console_text()`。

## 8. 待办（等 GO）

1. Leader 给窗口 + runtime `-2i` 源码齐 ⇒ 合并构建一次（含 numeric 的 `console_text()` 改动）。
2. 跑 `run_cases.mjs` 取"改后三元组"，与 §3 期望逐字节比对（hex 全等）。
3. 重采 REPL transcript，按 §5.2 五条逐项对照（含「提示符仍在」单列：`>> a>> ` 通过，`a>> ` 不通过）。
4. `cargo test -p tl-cli` 回归：既有 16 条 **+ 新增 2 条逐字节断言**（§6.1）；任一条红 → 原样回报测试名与断言原文，不自加枚举、不改期望值。
5. 双向一致性真进程取证（CLI `run` stdout 字节 vs MCP `/run` 返回值字节），**不单侧验收**。

## 9. 未构建状态下的先行自查（已做）

- `rustfmt --edition 2021 --check apps\tl-cli\src\main.rs apps\tl-cli\tests\cli.rs` ⇒ **通过**（rustfmt 1.10.0-stable）。注意这**只证明格式与可解析性，不证明编译通过**，不作任何行为证据。
- `#[test]` 计数：`apps\tl-cli\tests\cli.rs` = **18**（16 既有 + 2 新增）。
- 未执行：`cargo build` / `cargo test` / 任何改后真进程运行。

> **§9 的三条「未执行」是 2026-12-08 06:5x 的历史状态登记，保留不改写。实测结果见 §10。**

## 10. 改后实测回填（2026-12-08 07:00–07:11，全部真进程 + 冻结副本）

**本节只写实测，不写推演；未跑的项在 §10.8 单列，不用推测补全。**

### 10.0 名词解释（FileName 记号，Leader 要求入档）

- `tensorlab-l8-0e5302f8-20261207-124236-superset-p7-unverified.exe` 里的 `superset` = 该产物**包含当时尚未验收的 P7 补丁**（构建窗口与 P7 打补丁时间重叠）；`unverified` 指"其中含未验收成分"，**不是**"这个 exe 本身没有被验证过一遍"。
- 本单只把它当**次列**（跨版本 sanity，只登记不归因），主列始终是 build4 冻结副本。

### 10.1 三列并列（7 条，同一批输入、同一 workdir）

| 列 | 冻结副本 | bytes | sha256 | mtime |
|---|---|---|---|---|
| 主列 | `target\artifacts\tensorlab-build4-preserved-20261208-053516.exe` | 180,771,840 | `3EFAC5A29848FA63A35E6081B3DFFACE765333BD201AD084BB272C64825FC366` | 2026-12-08 05:35:16 |
| 次列 | `target\artifacts\tensorlab-l8-0e5302f8-20261207-124236-superset-p7-unverified.exe` | 180,815,360 | `0E5302F842DCEA7C4FFFD98C01DCDA2322CA33C9B9D4C40E5068C37DC5BD8C20` | 2026-12-07 12:42:36 |
| 改后 | `target\artifacts\tensorlab-verbatim-016b163e-20261208-065504.exe` | 180,771,328 | `016B163ECC159932C4B66E5095B038C3C5513DCDAAF4E386D39564A7FED044FE` | 2026-12-08 06:55:04 |

- 采集脚本：`.tmp\k2probe\print\seven.mjs`；列头 `case | src | exit | stdout_len | stdout_text | stdout_hex | stderr_text | note`，首行 `#meta`（含 `exe / exe_sha256 / exe_bytes / exe_mtime / captured_at / cases=7 / cwd`）。
- 数据：`seven_3efac5a2.tsv` / `seven_0e5302f8.tsv` / `seven_016b163e.tsv`（各自 `.json` 同源）。
- 三列**共用同一输入目录** `.tmp\k2probe\print\work_seven`（排除"工作目录/临时文件不同"这一采集侧成因）。

| # | src | exit | 主列 stdout_hex | 改后 stdout_hex | 判定 |
|---|---|---|---|---|---|
| 1 | `fprintf('a=%d',1); fprintf(' b=%d\n',2);` | 0 | `613D310A20623D320A`（9 B） | `613D3120623D320A`（8 B） | **变**（少第 4 字节 `0A`） |
| 2 | `disp(99);` | 0 | `39390A`（3 B） | `39390A`（3 B） | 全等 |
| 3 | `x = 42` | 0 | `78203D2034320A`（7 B） | `78203D2034320A`（7 B） | **全等**（见 §10.2） |
| 4 | `warning('m');` | 0 | `5761726E696E673A206D0A`（11 B） | 同左（11 B） | 全等 |
| 5 | `fprintf('c=%d\n',3); fprintf('d=%d\n',4);` | 0 | `633D330A643D340A`（8 B） | 同左（8 B） | 全等（未被并航） |
| 6 | `fprintf('x'); fprintf('y'); fprintf('z\n');` | 0 | `780A790A7A0A`（6 B） | `78797A0A`（4 B） | **变**（少 2 个 `0A`） |
| 7 | `fprintf('a=%d',1); disp(2);` | 0 | `613D310A320A`（6 B） | `613D31320A`（5 B） | **变**（少 1 个 `0A`，`a=1` 与 `2` 接续成 `a=12`） |

文字形态：1 ⇒ `a=1 b=2\n`；2 ⇒ `99\n`；3 ⇒ `x = 42\n`；4 ⇒ `Warning: m\n`；5 ⇒ `c=3\nd=4\n`；6 ⇒ `xyz\n`；7 ⇒ `a=12\n`。7 条 exit 全为 0（与改前一致）。

### 10.2 判定（先分类再判，不是"全等"）

- **必不变 3 条（2/4/5）：逐字节全等，0 处差异可登记**——这是本单真正的防线。
- **必变 4 条（1/3/6/7）：1/6/7 确认变化**，变化量与"少掉被补的 `0A`"一一对应；**case 7 的 `a=12<LF>` 与 MATLAB 真值同形**（Leader 2026-12-08 06:59 复核指出），属行为对齐，不作"巧合"记。
- **case 3 未变 ⇒ 按预置规则记「分类需修正：该回显条目自带 `\n`，不属必变集」**。规则：case 3 全等只有在 1/6/7 中**至少两条**已确变时才允许改判分类；本例 1/6/7 **三条全变**，条件满足，故记"分类需修正"而**不判 FAIL、也不静默改判**。
- 三条分层写法（Leader 要求入档，防止将来误读）：
  1. 「case 3 通过」仅指**出口层未破坏该条目的既有字节**，不指显示形态对齐；
  2. 本单只断言"该条目自带 `\n`、不属必变集"，**未对 `x = 42` 的形态做任何验收**；
  3. **"case 3 通过"不构成对 `TL-DISPLAY-ANS-BLOCK` 的任何输入**；该单须自行取真值，不得引用本单声称显示形态已被验证。
- 形态差异登记（不属本单）：case 3 观测形态 `x = 42<LF>`，与 MATLAB 的块式输出（`x =` / 空行 / 值）不同；该差异属显示形态，归 `TL-DISPLAY-ANS-BLOCK`，本单未判。

### 10.3 次列 vs 主列

**7/7 逐字节全等**（含 hex 与 exit），差异 0 处 ⇒ 12-07 那批 `superset` 产物到这轮之间，这 7 条输出**没有历史性偏移**；故次列在 §10.2 中**无差异可登记**。

### 10.4 REPL 改后 transcript（同一 stdin、同一 workdir `.tmp\k44diag`、改后 exe）

采集：`.tmp\k2probe\print\repl_transcript.mjs` ⇒ `repl_016b163e.txt` / `.json`（`0x0A` 标成 `<LF>`）。

改后 stdout 原文：

```text
TensorLab 0.7.0 (kernel: RunMat 0.6.2) — type 'help' for host commands<LF>
>> ans = 2<LF>
>> a>> pqr<LF>
>> x = 42<LF>
>> >> ans = 7<LF>
>> 
```

改后 stdout hex：

```text
54656E736F724C616220302E372E3020286B65726E656C3A2052756E4D617420302E362E322920E280942074797065202768656C702720666F7220686F737420636F6D6D616E64730A3E3E20616E73203D20320A3E3E20613E3E207071720A3E3E2078203D2034320A3E3E203E3E20616E73203D20370A3E3E20
```

改后 stderr 原文（`[VM …]` 计时行为环境噪声）：

```text
[VM 24.0 ms]<LF>
[VM 24.0 ms]<LF>
[VM 24.0 ms]<LF>
[VM 25.0 ms]<LF>
Error (line 1): Undefined function: not_defined_xyz<LF>
[VM 132.0 ms]<LF>
[VM 24.0 ms]<LF>
Error: 1 REPL line(s) failed in a non-interactive session (stdin is not a terminal); exiting 1<LF>
```

exit code = **1**（同改前）。按 §5.2 五条逐项对照：

| 观察点 | 改前 | 改后实测 | 判定 |
|---|---|---|---|
| 行框定（唯一允许变化） | `>> a<LF>>> ` / `p`,`q`,`r` 三行 | `>> a>> ` / `pqr<LF>` 一行 | ✅ 变，且仅此一处 |
| **提示符仍在**（单列） | 第一个 `>> ` 在 `a` 之前 | **`>> a>> `**（第一个 `>> ` 仍在 `a` 之前，未变成 `a>> `） | ✅ |
| 带 `\n` 输出 | `ans = 2` / `x = 42` / `ans = 7` | 三者在改后 hex 中分别为 `3E3E20616E73203D20320A` / `3E3E2078203D2034320A` / `3E3E203E3E20616E73203D20370A`，与 §5.1 改前 hex 中对应段逐字符相同 | ✅ |
| exit code | 1 | 1 | ✅ |
| `ans` 回显抑制 | 错误行后空档、`3 + 4` 仍出 `ans = 7`、`>> >> ` 双提示符 | 同（`>> >> ans = 7`），§5.1 注解口径不变 | ✅ |

stderr 剔除口径（Leader 2026-12-08 06:00 附加规则）：只整行锚定 `^\[(VM|JIT) [\d.]+ ms\]$`，两侧各剔各的；本对剔 **4 行**（改前 4 行 / 改后 4 行，行数一致）。剔除后改前改后 stderr 剩余部分逐行一致；末行 `Error: 1 REPL line(s) failed … exiting 1` 在**改前 transcript 中已存在**，属既有形态，非本批引入。

### 10.5 `TL-L8-REPL-EXIT` canary A–E（改后 exe）

```
PASS A-arity-error-then-exit        expected=1 actual=1 err=true  banner=true
PASS B-clean-session                expected=0 actual=0 err=false banner=false
PASS C-error-then-success-then-exit expected=1 actual=1 err=true  banner=true
PASS D-error-then-EOF               expected=1 actual=1 err=true  banner=true
PASS E-timeout-line-then-success    expected=1 actual=1 err=true  banner=true
```

**5/5 PASS**，与改前控制组（`canary_pre_fix.tsv`，同 5 条）一致。数据：`.tmp\k2probe\print\canary_016b163e.tsv`；脚本 `.tmp\k2probe\repl\verify_repl_exit.mjs`。

### 10.6 `cargo test` 回归（串行，一个 crate 跑完再跑下一个）

日志原文：`.tmp\k2probe\print\cargo_test_tlcli_run1.log` / `cargo_test_tlmcp_run1.log`。

- `cargo test -p tl-cli`：`Finished \`test\` profile [unoptimized + debuginfo] target(s) in 1m 23s`
  - `Running unittests src\main.rs` → **5 passed; 0 failed**（`repl_exit_code_tests::*` 5 条）
  - `Running tests\cli.rs` → **18 passed; 0 failed**（含两条新增逐字节断言，见下）
- `cargo test -p tl-mcp-server`：`in 1m 54s`
  - `Running unittests src\main.rs` → **1 passed; 0 failed**（`report_text_tests::appends_error_with_exactly_one_newline`）
  - `Running tests\mcp_stdio.rs` → **16 passed; 0 failed**
- **两条新断言在日志中的通过行原文**：
  - `test run_keeps_newline_less_fprintf_fragment_on_one_line ... ok`
  - `test run_neither_splits_fragments_nor_merges_lines ... ok`
- 两条断言的**断言体原文**（`apps\tl-cli\tests\cli.rs`，未改动）：

```rust
    assert_eq!(
        out.stdout,
        b"a=1 b=2\n".to_vec(),
        "stdout 必须逐字节等于 `a=1 b=2\\n`（不带 \\n 的片段不得另起一行）；\
         stdout_hex={} stdout={:?}",
        hex_of(&out.stdout),
        stdout_of(&out)
    );
```

```rust
    assert_eq!(
        out.stdout,
        b"pqr\nc=3\nd=4\n".to_vec(),
        "stdout 必须逐字节等于 `pqr\\nc=3\\nd=4\\n`（片段拼成一行、带 \\n 的行各自成行）；\
         stdout_hex={} stdout={:?}",
        hex_of(&out.stdout),
        stdout_of(&out)
    );
```

- 脚本输入原文（两个用例各自 `std::fs::write` 的内容）：
  - `"fprintf('a=%d',1); fprintf(' b=%d\\n',2);\n"`
  - `"fprintf('p'); fprintf('q'); fprintf('r\\n');\nfprintf('c=%d\\n',3); fprintf('d=%d\\n',4);\n"`
- **无失败、无超时 ⇒ 未触发"先按并发干扰重跑一次"的分支**（该分支只在失败/超时时启用）。
- **附带登记（本轮最有价值的一条）**：测试构建跑完后 `target\debug\tensorlab.exe` 仍是 `016B163E…D044FE` / 180,771,328 B / mtime 06:47:39，`target\debug\tl-mcp-server.exe` 仍是 `07EE9D76…B71FE93` / 180,564,480 B / mtime 06:47:37 ⇒ **`cargo test` 没有覆盖这两颗 exe**，§10.1/§10.4/§10.5 采到的证据不会被追溯改写。
  - 构建窗口越界自查（历史事实，不洗白）：06:31（我）与 06:32:39（Leader）都曾在构建窗口内对 `target\debug\*.exe` 取 sha256；所得值与 PRE-FIX 一致，但"窗口内未出现中途态"属事后判断，不构成免责。

### 10.7 与 L0 侧的双向一致性（§4 判据的实测，CLI 侧视角）

- 改后两路**同一批构建**：CLI 副本 `016B163E…D044FE`、MCP 副本 `07EE9D76…B71FE93`；**两次采集之间两文件字节与 sha 均未变**（跑前/跑后各核一次），故"c3 同 exe 前提"成立、判据有效。
- c3（`fprintf('a=1');`，无尾行）：CLI stdout = `a=1`（`613D31`），MCP 返回文本 = `a=1`（`613D31`）⇒ **逐字节相同**。
- c1/c2（无尾行后报错）：MCP = `a=1\nERROR: boom\n`（`613D310A4552524F523A20626F6F6D0A`）/ `1\nERROR: boom\n` ⇒ **不粘连、不多空行**；CLI 侧 error 走 stderr，stdout 无粘连。
- c5（有尾行无报错）：MCP `1\n`（`310A`），与改前相同。
- c4（`fprintf('a=1'); warning('warn_here');`）：**改前两条同时存在** —— CLI stdout `613D310A5761726E696E673A207761726E5F686572650A` = `a=1\nWarning: warn_here\n` 且 stderr `Warning: warn_here\n`；MCP 改前 `613D310A…0A5741524E494E473A207761726E5F686572650A` = `a=1\nWarning: warn_here\nWARNING: warn_here\n`。**`Warning:` 疑似 stderr 通道、`WARNING:` 疑似 stdout 条目，归属待 `TL-WARNING-EVENT-JOIN` 的通道归属表定——本报告不写"重复输出"，只说"两条同时存在 + 归属待定"。** 改后仅少 `a=1` 后 1 个 `0A`（CLI `613D315761…`、MCP `613D315761…`），符合"出口不再补换行"的推论；**是否对齐 MATLAB 待 R2026a 真值，本单不判**。
- 完整 MCP 5 条与 C 项三档数据属 `TL-L8-MCP-REPORT-NEWLINE` 的证据清单，在该单内入档；本单只引用其与 §4 判据相关的部分。

### 10.8 本节未做（不推测、不补全）

- 未做 MATLAB R2026a 真值比对（本单判据用 runtime 的 37 格表与 §10.2 分类，不自行取 MATLAB 真值）。
- 未跑 TTY（真终端）形态：本机 `AllocConsole`/`AttachConsole` 均 EACCES，`>> a>> ` 的"提示符同行"只在非 TTY 管道下取证；真终端行为仍需按 §9.0 人工验证。
- 未改 `crates\tl-types\src\payload.rs::console_text()`（L0 侧，属 numeric-core-lead）。

### 10.9 回看条款（Leader 2026-12-08 07:14 要求，两单同写）

> **结单范围不含 warning/诊断事件与无尾换行输出的拼接形态。该形态变化由出口层改动引起，归属 `TL-WARNING-EVENT-JOIN`；若该单判定需修，本单与 `TL-L8-MCP-REPORT-NEWLINE` 的结论须一并回看。**

双向写法（缺任一侧口径都会让人误判）：

- 若 `TL-WARNING-EVENT-JOIN` 判「**MATLAB 也是同处拼接**」（TL 正确）⇒ **本单结论完全有效，不需要任何动作**；
- 若判「**MATLAB 在新行起头**」⇒ 那是**该单新发现的缺陷**（由出口层去掉补换行引出），**不是本单的验收失误**——本单验收面本就不含该形态。

对应事实（本单已实测，见 §10.7）：`fprintf('a=1'); warning('warn_here');` 改后 CLI stdout = `a=1Warning: warn_here\n`（`613D315761726E696E673A207761726E5F686572650A`），改前 = `a=1\nWarning: warn_here\n`（`613D310A5761726E696E673A207761726E5F686572650A`），差异仅在 `a=1` 之后那 1 个 `0A`。

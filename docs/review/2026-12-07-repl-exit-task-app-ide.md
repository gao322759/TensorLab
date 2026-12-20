# TL-L8-REPL-EXIT 交付报告：REPL 非 TTY 会话的行错误必须影响退出码

> 任务来源：`docs/review/2026-12-07-repl-exit-code-and-zero-echo-runtime.md`（runtime 定性，已证实未改码）
> 归属：L8 应用门面（`apps/tl-cli`）。本报告只动 CLI 层，不动 IPC payload、不动图窗 schema、不动内核回显。

## 0. 归属声明（先读，防止结论被误引）

| 角色 | 二进制 | sha256 | 说明 |
|---|---|---|---|
| **最终构建（本报告主证据）** | `target\artifacts\tensorlab-l8-0e5302f8-20261207-124236-superset-p7-unverified.exe`（180,815,360 B，LastWrite 2026-12-07 12:42:36） | `0E5302F842DCEA7C4FFFD98C01DCDA2322CA33C9B9D4C40E5068C37DC5BD8C20` | 由本轮 `cargo test -p tl-cli` 顺带重编的 bin target 产出；**超集树**：含 P8(K2) / P9(K44) / **P7（未验证补丁）** / **L8（本任务，最终源码）**。**已复制固化**到 `target\artifacts\`，防止再被后续构建覆盖 |
| 首轮混合树验收（历史） | `target\debug\tensorlab.exe`（mtime 11:29:09，181,098,496 B） | `E274FD2D280F46E29DA3DE479EA747945B21A3DD56C3CC4B919DB8391EF54C12` | 同一棵超集树的**更早**构建（fmt 前源码）；`target\debug` 现已被 12:42:36 那次重编覆盖，**原样只剩 artifacts 里的副本** |
| 修复**前**对照 | `.tmp\k44diag\tl-k2after.exe` | `4D49D626D3E5C24A0F99F6729307EDC1A95C5504226108FD4F56AA5D7FB50600` | runtime 报告登记的那颗修复前二进制 |

因此本报告所有"修复后"结论的写法固定为：**「在含 P8/P9/P7/L8 的混合 exe 上，管道失败 ⇒ exit 1」**，不得简写为"K44 修复的 exe 上验证"。
修复前后**不是同一颗自比**：前者是超集树，后者是修复前的独立副本。

### 0.1 构建窗口污染声明（leader 2026-12-07 12:24 要求，原文照写）

> 本轮 `cargo test -p tl-cli` 的构建窗口与 runtime 的 run.rs 补丁重叠（runmat-core 于 12:22:34 才被编译），故本结果树同时含 P7 未验证补丁；L8 结论只对"L8 改动本身"成立，输出形态类断言不作 P7 的验收依据，反之亦然。

**补充事实（不美化，两段都留）**：
- 本次 A–E 五条断言的判据只有 **exit code** 与 **stderr 是否存在 `non-interactive session` 横幅**，**不含**"错误输出的文本形态"；因此 P7 污染不改变这五条的结论。
- 反过来同样成立：**本报告的 A–E 不构成对 P7 的任何验收证据**（P7 要验"失败语句不再打占位回显"，那是输出形态，必须由 runtime 自己在确定树上取证）。

## 1. 缺陷与修复

### 1.1 缺陷事实（本任务独立复跑，非引用）

```text
cwd = .tmp\k44diag（其中 f2file.m 只声明两个输出）
stdin = "[x,y,z] = f2file()\nexit\n"   # 3 个输出调用 2 输出函数
修复前 exit_code = 0，stderr 却有 Error (line 1): semantic function f2file expected 2 outputs, got 3
```

对照：`run` 路径同一失败 ⇒ `exit 1`（`apps/tl-cli/src/main.rs:183-187` 的 `if let Some(err) = &report.error { … std::process::exit(1) }`）。
⇒ 管道 / CI 把失败记成功。原始输出见 §2.3。

### 1.2 改点（file:line，改前 / 改后）

| # | 位置 | 改前 | 改后 |
|---|---|---|---|
| 1 | `main.rs:3` | `use std::io::{self, BufRead, Write};` | `use std::io::{self, BufRead, IsTerminal, Write};`（标准库 1.70+，**不引 atty 依赖**） |
| 2 | `main.rs:28-31`（`None` 分支） | `None => repl(timeout),` | `None => repl(timeout, io::stdin().is_terminal()),` + 注释说明"只影响退出码语义" |
| 3 | `main.rs:391` | `fn repl(timeout: Duration) -> anyhow::Result<()>` | `fn repl(timeout: Duration, interactive: bool) -> anyhow::Result<()>`，并加文档注释写清两种模式差异 |
| 4 | `main.rs:399/423-425` | （无失败计数） | `let mut failed_lines = 0usize;` + `if line_failed(&result, timed_out) { failed_lines += 1; }` |
| 5 | `main.rs:437-444` | `Ok(())` 收尾 | `let code = repl_exit_code(interactive, failed_lines); if code != 0 { eprintln!(…); std::process::exit(code); }` |
| 6 | `main.rs:448-458`（新增） | — | `fn line_failed(result: &CommandResult, timed_out: bool) -> bool`：**只有** `Report` 且 `report.error.is_some()`，或该行超时才算出错 |
| 7 | `main.rs:460-467`（新增） | — | `fn repl_exit_code(interactive: bool, failed_lines: usize) -> i32`：`interactive \|\| failed_lines == 0 ⇒ 0`，否则 `1` |
| 8 | `main.rs:500-529`（新增） | — | `mod repl_exit_code_tests`：5 条真值表单测 |

**设计要点（为什么不在循环里分支）**：`repl` 的循环体（`:400-436`）**没有任何一处读 `interactive`**，唯一使用点是收尾的 `:437`。
⇒ 「会话继续执行、错误照打印、宿主命令照走」两种模式**代码上完全一致**，差别只剩最后那次退出码决策，可被纯函数单测钉死。

### 1.3 未做（有意）

- **不加 `--strict` / `--lenient` 开关**：任务书说"如需、可加、作退路"，但默认口径已同时覆盖 TTY 与非 TTY，加开关只会扩大 CLI 表面且没有明确消费者。若后续出现"想要非 TTY 也恒 0"的真实需求，再加 `--ignore-repl-errors` 这类**语义明确**的开关，而不是语义容易反读的 `--strict`。
- **不改 TTY 交互体验**：TTY 下退出码恒 0、行错误继续，与历史行为逐字一致。
- **非 TTY 的行超时按 1 计**，不用 124：124 是 `run` 子命令的超时约定，REPL 会话是"有失败行"这一件事，两者不混用（`docs/cli.md` 已写死）。

## 2. 真进程验收（管道 = 非 TTY）

### 2.1 用例表

脚本：`.tmp/k2probe/repl/verify_repl_exit.mjs`（`spawnSync` + `input` 管道，`cwd=.tmp/k44diag`）。

| 用例 | stdin | 期望 | 修复前实际 | 修复后（首轮混合树 `E274FD2D`） | 修复后（最终构建 `0E5302F8`） |
|---|---|---|---|---|---|
| A `[x,y,z] = f2file()` + `exit` | 3 输出调 2 输出函数 | 1 | **0**（缺陷） | **1** ✅ | **1** ✅ |
| B `x = 1 + 1` + `exit` | 无错 | 0 | 0 | **0** ✅ | **0** ✅ |
| C `not_defined_xyz()` + `3 + 4` + `exit` | 出错后继续 | 1 | **0** | **1** ✅ | **1** ✅ |
| D `not_defined_xyz()` + EOF（无 `exit`） | EOF 收尾 | 1 | **0** | **1** ✅ | **1** ✅ |
| E `--timeout-ms 300` + `while true; end` + `1 + 1` + `exit` | 行超时 | 1 | **0** | **1** ✅ | **1** ✅ |

- 修复前（`4D49D626`）：`1/5` 通过（只有无错的 B）。
- 首轮混合树（`E274FD2D`，fmt 前源码）：**`5/5`**。
- **最终构建（`0E5302F8`，含 fmt 后最终源码）重跑：`5/5`** —— 这一列才是"含最终源码的二进制"上的结论（leader 12:00 ③ 的要求）。

原始表格：`.tmp/k2probe/repl/pre_fix.tsv`、`post_fix.tsv`、`final.tsv`，同名 `.json`。
最终构建那一轮的明细（`final.tsv`）：A `exit=1` 592 ms、B `exit=0` 391 ms、C `exit=1` 505 ms、D `exit=1` 488 ms、E `exit=1` 664 ms，五条 stderr 均符合预期（有错四条带横幅、B 无横幅）。

### 2.2 会话语义未被改坏的证据

- C 用例修复后：`stdout` 仍包含 `3 + 4` 的结果（`7`）⇒ **出错后会话确实继续**；
- E 用例修复后：`stdout` 仍包含 `ans`（来自超时之后的成功行 `1 + 1`）⇒ **行超时后会话继续**；
- B 用例修复后：`exit 0` 且 stderr **没有**失败横幅 ⇒ 修复没有做成"常驻误伤"。

### 2.3 原始输出（exit code 与两流原文）

采集脚本：`.tmp/k2probe/repl/raw_case.mjs`；落盘 `.tmp/k2probe/repl/raw_pre_fix.txt` / `raw_post_fix.txt`。

**修复前**（`tl-k2after.exe`，sha `4D49D626…0600`）：

```text
# exit_code=0
# --- stdout ---
TensorLab 0.7.0 (kernel: RunMat 0.6.2) — type 'help' for host commands
>> x = 0
y = 0
z = 0
>>
# --- stderr ---
Error (line 1): semantic function f2file expected 2 outputs, got 3
[VM 89.0 ms]
```

**修复后**（首轮混合树，sha `E274FD2D…4C12`；`target\debug` 现已被覆盖，该 sha 的副本以 `target\artifacts\` 现存件为准）：

```text
# exit_code=1
# --- stdout ---
TensorLab 0.7.0 (kernel: RunMat 0.6.2) — type 'help' for host commands
>> 0
>>
# --- stderr ---
Error (line 1): semantic function f2file expected 2 outputs, got 3
[VM 118.0 ms]
Error: 1 REPL line(s) failed in a non-interactive session (stdin is not a terminal); exiting 1
```

> **stdout 差异的归属**：修复前打 `x = 0 / y = 0 / z = 0`（失败语句的占位回显），修复后只打 `0`。
> 这一差异**不是 L8 造成的**，是混合 exe 里的 **P7（runtime 的 `runmat-core` 会话层回显守卫）**——失败语句不再逐变量打占位回显。
> L8 只增加了 stderr 最后那一行横幅与退出码。判断依据：L8 的 diff 不碰任何 stdout 打印路径（见 §1.2 改点表）。

## 3. 测试

### 3.1 单测 5 条（`main.rs:500-529`，纯函数真值表）

| 测试 | 断言 |
|---|---|
| `interactive_session_always_exits_zero_even_after_errors` | `repl_exit_code(true, 0/1/3) == 0` |
| `non_interactive_clean_session_exits_zero` | `repl_exit_code(false, 0) == 0` |
| `non_interactive_session_with_failed_lines_exits_one` | `repl_exit_code(false, 1) == 1`、`(false, 3) == 1` |
| `host_commands_and_plain_echo_are_not_failures` | `line_failed(None, false) == false`、`line_failed(Text, false) == false` |
| `line_timeout_counts_as_failure` | `line_failed(_, true) == true`（两种 payload 都测） |

### 3.2 黑盒 3 条（`apps/tl-cli/tests/cli.rs`；本次新增/改动，该文件当前共 16 条，实跑全绿见 §3.4）

| 行 | 测试 | 断言 |
|---|---|---|
| `:202` | `repl_survives_an_error_and_keeps_going` | 出错后会话继续（stdout 含 `7`）+ **exit == 1** + stderr 含 `Error` 且含 `non-interactive session` |
| `:242` | `repl_non_tty_clean_session_exits_zero_even_with_host_commands` | `1+1`/`vars`/`help`/`version`/`exit` ⇒ **exit 0** 且 stderr 无失败横幅 |
| `:271` | `repl_non_tty_line_timeout_exits_one_after_session_ends` | `--timeout-ms 300` + 死循环 + `1+1` + `exit` ⇒ 会话继续（stdout 含 `ans`）+ **收尾 exit 1** |

### 3.3 旧断言改了哪一条、为什么（不默默改期望值）

- **改了**：`repl_survives_an_error_and_keeps_going` 里原来的 `assert!(out.status.success(), "repl must survive errors")` → 现在断言 `code == Some(1)`。
- **为什么**：旧断言记录的就是**缺陷本身**（非 TTY 会话有未捕获错误仍 exit 0）。"会话继续执行"这一点**没有改断言**——`stdout 含 7` 原样保留，只是把"退出码"这一项改正。
- **没改**：`repl_evaluates_expressions_and_exits`、`repl_exits_cleanly_on_stdin_eof`（都是无错会话 ⇒ 仍断 0，行为未变）。
- 改因也写在测试函数上方的文档注释里（`cli.rs:186-200`），不在别处。

### 3.4 实跑结果（`cargo test -p tl-cli`，我本人运行，owner 证据）

**命令**：`cargo test -p tl-cli`（PowerShell/`cargo.exe` 直调；日志 `.tmp\k2probe\repl\cargo_test_tl_cli.log`，6,743 B）
**退出码**：**0**（全绿）
**时段**：cargo pid 9284 于 12:11:33 起 → `runmat_runtime` 约 22 min → 12:34:10 开始编 `tensorlab` bin → 12:42:36 bin 产出 → 测试结束

**单测 5/5（bin target）**，逐条原文：

```text
test repl_exit_code_tests::interactive_session_always_exits_zero_even_after_errors ... ok
test repl_exit_code_tests::host_commands_and_plain_echo_are_not_failures ... ok
test repl_exit_code_tests::line_timeout_counts_as_failure ... ok
test repl_exit_code_tests::non_interactive_clean_session_exits_zero ... ok
test repl_exit_code_tests::non_interactive_session_with_failed_lines_exits_one ... ok
test result: ok. 5 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.00s
```

**黑盒 16/16（`tests/cli.rs`）**，逐条原文：

```text
test missing_script_argument_is_a_usage_error ... ok
test help_lists_host_commands ... ok
test unknown_subcommand_fails_loudly ... ok
test version_prints_banner ... ok
test repl_exits_cleanly_on_stdin_eof ... ok
test missing_script_file_is_an_error ... ok
test run_with_timeout_flag_still_succeeds_for_fast_scripts ... ok
test repl_non_tty_clean_session_exits_zero_even_with_host_commands ... ok
test repl_evaluates_expressions_and_exits ... ok
test script_with_runtime_error_exits_one_and_writes_stderr ... ok
test repl_survives_an_error_and_keeps_going ... ok
test fprintf_output_is_visible_on_stdout ... ok
test vm_or_jit_tier_is_reported_on_stderr ... ok
test repl_non_tty_line_timeout_exits_one_after_session_ends ... ok
test run_times_out_instead_of_hanging ... ok
test every_demo_script_exits_zero_and_prints ... ok
test result: ok. 16 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 3.38s
```

### 3.5 编译与格式

- **编译**：`apps\tl-cli\src\main.rs` 在 rustc 下无错（两处间接证明：11:29:09 与 12:42:36 两次 `--bin tensorlab` 均链接成功；且 12:11:33 起的 `cargo test -p tl-cli` 整体 exit 0）。
- **格式**：`cargo fmt -p tl-cli -- --check` ⇒ 退出 0（曾报 2 处 diff，`cargo fmt -p tl-cli` 修正后复检通过）。
- **`target\debug\tensorlab.exe` 的 SHA 已变**：12:42:36 的重编把它从 `E274FD2D…4C12` 覆盖为 `0E5302F8…8C20`。**后续凡拿 `target\debug` 当证据的人请注意：它不是 artifacts 里那颗 `E274FD2D`。** 本轮 exe 已固化到 `target\artifacts\tensorlab-l8-0e5302f8-20261207-124236-superset-p7-unverified.exe`。

### 3.6 `host_commands_and_plain_echo_are_not_failures` 的判据与强弱评估（leader 12:49 追问）

**判据（这条测谁）**：`line_failed(result, timed_out)` 只读两个事实——(a) 该行结果是否 `CommandResult::Report` 且 `report.error.is_some()`；(b) 该行是否命中 `timed_out`。**不读 stdout、不读"有没有打印回显"**。于是：
- 宿主命令（`vars` / `help` / `version` …）返回 `CommandResult::Text` ⇒ 永不计为失败；
- 成功语句的普通回显返回 `Report` 且 `error == None` ⇒ 也不计为失败。

**与 P7 的关系**：P7 改的是"失败语句是否还打占位回显"（**stdout 文本**），而 `line_failed` 的输入里根本没有 stdout 文本 ⇒ **两条语义边界不相交**。所以 P7 收口既不会让这条断言变"永远为真"，也不会让它变红。

**强弱评估（两个方向分开说，不挑对自己有利的那半）**：
- **不是恒真**：若有人把 `Text` 计入失败，干净会话里的 `vars` 就会把退出码变成 1，这条立刻红——这正是它防的回归。
- **单向**：它只钉住"不算失败"这一方向；**"有错必须算失败"这一方向单测未覆盖**（构造 `Report` 需 `DiagnosticPayload`，该结构无 `Default`，成本高），由黑盒 A/C/D/E 在集成路径上覆盖（真进程、真 exit code）。
- **残余弱点**：它断言的是 `line_failed` 的**纯函数语义**，不是"`repl` 真的按此累加"。后者由黑盒 `repl_survives_an_error_and_keeps_going`（stdout 含 `7` + exit 1）覆盖。

⇒ 结论：这条**不是恒真弱断言**，但若将来有人保留它却删掉黑盒用例，"有错必须算失败"就无人守护——已列入 §7 挂单。

## 4. TTY 交互：**未验证·需人工**

按三方（leader / runtime / app-ide）约定，本机**无法**给出真 TTY 诚实证据，故此处只写"待验证"，**不写"TTY 行为不变"**。

### 4.1 已尝试的真控制台路线（两条都被系统拒绝，实测）

| 尝试 | 结果 |
|---|---|
| `.tmp/k2probe/repl/tty_probe2.ps1`：`AllocConsole()` 自建控制台 → `CreateProcessW` 传 `CONIN$` 作 stdin | **`AllocConsole` win32=5 (ERROR_ACCESS_DENIED)** |
| `.tmp/k2probe/repl/tty_probe3.ps1`：让子进程自拿新控制台 → `AttachConsole(子 pid)` → `WriteConsoleInputW` 注入键盘事件 → `ReadConsoleOutputCharacterW` dump 屏幕 | **`AttachConsole` win32=5 (ERROR_ACCESS_DENIED)** |

附带确认：本机工具进程 `[Console]::IsInputRedirected = True`、`GetConsoleWindow() = 0`、`CreateFile("CONIN$")` 返回 `0xFFFF…FF` ⇒ 三条 stdio 全重定向且**没有控制台可用**。
⇒ **本沙箱禁止进程创建或附加控制台**，任何"伪终端"都会被 `ERROR_ACCESS_DENIED` 拦住。**我没有伪造。**

### 4.2 现有合成证据（三条，逐条给依据）

1. **判据正确性**：`interactive = io::stdin().is_terminal()`（`main.rs:31`），Rust 标准库 `IsTerminal` → Windows 上走 `GetConsoleMode`，管道 / 重定向 / 文件一律 false。**这一条依赖标准库实现，没有本机实测**（见 4.1）。
2. **退出码决策正确性**：`repl_exit_code(true, n) == 0` 对 `n ∈ {0,1,3}` 单测钉死（§3.1）。
3. **"行为只差退出码"的代码论证**：`repl` 循环体 `:400-436` 无一处引用 `interactive`，唯一使用点是 `:437`。

⇒ 组合结论只能是：**「非交互（管道 / 重定向 / CI）已验证；TTY 交互待验证（欠 ①真控制台探针、④人工手敲）」**。
补上④的具体做法写成**用户可照做的 2 分钟流程**，见 **§9《人工验证：TTY 交互路径》**（环境 / 逐条命令 / 原文级期望 / 不通过判据四件齐全）。

## 5. 文档改动（diff 摘要）

### 5.1 `docs/cli.md`

1. **退出码表（原 `:40-44`）** 改前 / 改后：

```diff
-| 0 | 成功（含脚本无输出、REPL 正常退出） |
-| 1 | 运行时错误 / 文件不存在 / 用法错误 / 未知子命令 |
+| 0 | 成功（含脚本无输出；REPL 会话正常退出且**没有**未捕获错误，或 REPL 跑在终端上） |
+| 1 | 运行时错误 / 文件不存在 / 用法错误 / 未知子命令 / **非交互 REPL 会话内出现过未捕获错误** |
 | 124 | 执行超时（coreutils `timeout` 约定） |
```

2. 表后新增一段引注：**REPL 的退出码取决于 stdin 是不是终端**（管道/重定向 ⇒ 有未捕获错误即 1；终端 ⇒ 恒 0），并写"2026-12-07 明确约定，此前是「未约定」"。
3. **REPL 节（原 `:141-142`）** 新增小节《REPL 退出码与交互模式》：4 行真值表（TTY×有无错 / 非 TTY×有无错）、**判据写"行为不判状态"**（`Report` 且 `error.is_some()`，或行超时）、非 TTY 出错时的 stderr 横幅原文、"没有 `--strict` 开关"的理由、以及一句历史缺陷指向本任务与 runtime 报告。原 `:141` 的"EOF 也正常退出"改为不再单独承诺"退出码 0"（避免与新表冲突）。
4. **超时节（原 `:92-93`）** 补一句：REPL 行超时若走到会话正常结束，按新口径记账（非 TTY ⇒ 1），`run` 子命令仍是 124，两者不混用。

### 5.2 `docs/architecture.md`

```diff
-| `tl-cli` | 二进制 `tensorlab` | 引擎跑在 **64 MiB 大栈线程**上…；REPL 读到 EOF 或 `exit`/`quit` 退出；脚本运行出错 → 退出码 1 |
+| `tl-cli` | 二进制 `tensorlab` | 引擎跑在 **64 MiB 大栈线程**上…；REPL 读到 EOF 或 `exit`/`quit` 退出；脚本运行出错 → 退出码 1；**REPL 会话内出错是否影响退出码取决于 stdin 是不是终端**：非 TTY（管道/重定向/CI）有未捕获错误 → 1，TTY 交互 → 仍为 0（判据见 `docs/cli.md`「REPL 退出码与交互模式」） |
```

## 6. 边界与不做（自查）

- 未改 `tl-commands` / `tl-kernel` / `runmat-core`：本任务全部改动在 `apps/tl-cli`。
- 未改 IPC payload v0.1 任何字段、未改图窗 schema、未改 `RunReport`。
- 未改 `run` / `snapshot` / `resume` 的退出码语义（`run` 仍 124 / 1）。
- 未改 TTY 交互行为（退出码恒 0 的决策路径原样保留）。
- 未为了"消除编译错"去动别人的文件（本任务期间没有发生他文件编译错）。

## 7. 遗留 / 待办

| # | 事项 | 归属 | 状态 |
|---|---|---|---|
| 1 | `cargo test -p tl-cli` 实跑（5 单测 + **16** 黑盒）+ 用该次构建的 exe 重跑 A–E | 我（owner） | **已完成**（exit 0；§3.4、§2.1） |
| 2 | TTY 人工手敲一条（**照 §9 做，约 2 分钟**：真终端 → 跑 exe → 敲 `[x,y,z] = f2file()` / `3 + 4` / `exit` → 期望 `ans = 7`、退出码 0、无横幅） | 用户/人工 | **未验证·需人工**（流程与判据已写进 §9） |
| 3 | 正式冒烟脚本是否把 REPL 失败行纳入 CI 判据（现在 CI 只要 exit 0 就算过） | platform | 建议讨论 |
| 4 | `bash` 例子里 `echo '[x,y,z]=f2()' \| tensorlab` 这类用法可在 `docs/cli.md` 加一条可复现命令 | 我（可选） | 已写在 REPL 节口径里，未加完整示例 |
| 5 | 单测侧未覆盖"`Report` 且 `error.is_some()` ⇒ 失败"这一方向，仅由黑盒 A/C/D/E 覆盖；**若将来删减黑盒用例，须补一条能构造 `Report{error:Some(..)}` 的单测** | 我（后续加固） | 已登记，不阻塞本任务 |

## 8. 更正记录（自我更正，留痕）

| # | 错误内容 | 正确内容 | 发现/更正时点 | 影响 |
|---|---|---|---|---|
| 1 | 我在向 leader 的汇报里写"**13 条黑盒**" | 实跑 **16 条**（`running 16 tests`） | 2026-12-07 12:44 我自查发现并主动更正 | 无结论受影响；但若旧数被拿去对账会以为少跑了 3 条，故在此留痕。错因：沿用了记忆里的旧条数 + 只数了本次触达的 3 条 |
| 2 | 报告 §3.4 初稿写"已委派 runtime 代跑 `cargo test -p tl-cli`" | 由我（owner）自跑 | 12:00 leader 否决代跑 → 12:05 我撤回请求 → 12:09 改口 | 口径变更而非事实错误；已同步 `team-workspace\notes\2026-12-07-tl-cli-test-reconcile-app-ide.md` 顶部加 `DELEGATION REVOKED` |
| 3 | 本报告初版把验收 exe 记为 `target\debug\tensorlab.exe` = `E274FD2D…4C12` | `target\debug` 已被 12:42:36 的重编覆盖为 `0E5302F8…8C20`；`E274FD2D` 只剩 artifacts 副本 | 12:42 构建后核对 sha 时发现 | 已在 §0 与 §3.5 写死"`target\debug` 现不是 `E274FD2D`"，并把本轮 exe 固化到 `target\artifacts\` |

## 9. 人工验证：TTY 交互路径（约 2 分钟）

> 这一节写给**用户**：把 §4 的「未验证·需人工」变成可执行的 2 分钟动作。做完要么把它改成"已验证"，要么明确接受"挂起"。

### 9.0 一页版（照这三块做完即可，细节见 9.1–9.4）

**① 命令块（可直接复制）**

```powershell
cd F:\软件开发\TensorLab\.tmp\k44diag
[Console]::IsInputRedirected      # 必须是 False；若为 True 换一个真终端窗口（IDE 内嵌终端常见 True）
F:\软件开发\TensorLab\target\artifacts\tensorlab-l8-0e5302f8-20261207-124236-superset-p7-unverified.exe
# 进入 REPL 后逐行敲（每行回车）：
#   [x,y,z] = f2file()
#   3 + 4
#   exit
$LASTEXITCODE                     # cmd 里改用：echo %ERRORLEVEL%
```

> **本验证必须用上面这颗固化副本，不要用 `target\debug\tensorlab.exe`** —— 后者会随后续构建被覆盖（本报告成形期间就已被覆盖过一次：`E274FD2D…` → `0E5302F8…`），届时你测到的就不是报告里那张表对应的同一颗二进制了。固化副本 sha256 = `0E5302F8…8C20`，可用 `Get-FileHash <路径> -Algorithm SHA256` 复核。

**② 一行判据**

> `exit_code = 0` 且 **不出现** `non-interactive session` 横幅、且输错后仍出现新 `>>` ⇒ **通过**。

**③ 回填模板（通过后把这四行贴回即可）**

```text
exit_code = 
stderr_has_error_line = 
stderr_has_non_interactive_banner = 
session_continued_after_error = 
```

### 9.1 在什么环境里做

- **必须是真终端**：Windows Terminal、PowerShell 窗口、cmd 窗口都行。
- **不能是**：`echo ... | tensorlab`、`tensorlab < in.txt`、CI 任务、或任何把 stdin 重定向的脚本——那些是非 TTY 场景，走的是另一条（已实测的）分支。
- PowerShell 里可以先自查一句，应当输出 **`False`**：

```powershell
[Console]::IsInputRedirected
```

若输出 `True`，你当前不是在真终端里（例如某些 IDE 的内嵌终端/代理会话），换一个窗口再做。

### 9.2 逐条需要敲的命令（可直接复制）

**准备**（PowerShell）：

```powershell
cd F:\软件开发\TensorLab\.tmp\k44diag      # 这里有 f2file.m（只声明两个输出）
[Console]::IsInputRedirected                # 期望 False，确认是 TTY
F:\软件开发\TensorLab\target\artifacts\tensorlab-l8-0e5302f8-20261207-124236-superset-p7-unverified.exe
```

> 同上：用**固化副本**，不要用 `target\debug\tensorlab.exe`（会被后续构建覆盖）。

进入 REPL 后，**逐行敲**（每行回车）：

```text
[x,y,z] = f2file()
```

```text
3 + 4
```

```text
exit
```

退出后，在同一窗口查退出码：

```powershell
$LASTEXITCODE
```

（如果你用 cmd 而非 PowerShell：最后一步改成运行同一颗固化副本 `F:\软件开发\TensorLab\target\artifacts\tensorlab-l8-0e5302f8-20261207-124236-superset-p7-unverified.exe`，退出后敲 `echo %ERRORLEVEL%`。）

> 说明：本项验证的是"TTY 分支行为"，任何含 L8 改动的构建都能跑；但**要跟报告里那张表严格对应，就必须用上面那颗固化副本**（sha `0E5302F8…8C20`）。`target\debug\tensorlab.exe` 会随后续构建变化，用它跑出来的结果不能直接对到本报告的数字上。

### 9.3 每条期望看到什么（原文级）

| 步骤 | 期望 |
|---|---|
| 启动 | 先打印一行 banner：`TensorLab 0.7.0 (kernel: RunMat 0.6.2) — type 'help' for host commands`，随后出现提示符 `>> `（同一行，光标在 `>> ` 之后） |
| 敲 `[x,y,z] = f2file()` | 出现 **一行以 `Error (line 1):` 开头的报错**（后半句由内核产生，**不作判据**），随后**再次出现新的提示符 `>> `** —— 这就是"错误不中断会话" |
| 敲 `3 + 4` | 打印 `ans = 7`，再出现新提示符 `>> ` |
| 敲 `exit` | 进程立即结束，回到 shell 提示符（不再出现 `>> `） |
| ① 退出码 | **`0`**（TTY 会话有错也是 0，这是本任务要保住的行为） |
| ② stderr 横幅 | **不应出现**形如 `Error: 1 REPL line(s) failed in a non-interactive session (stdin is not a terminal); exiting 1` 的那一行 |
| ③ 失败行是否打 `x = 0 / y = 0 / z = 0` | **不作判据**。是否打印占位回显属 P7（runtime 回显守卫）的范围，与本任务无关，别拿它判 TTY |

**一行判据**：退出码 `0` + 出现 `Error (line 1):` 报错 + 错误后仍出现新提示符 + 无 `non-interactive session` 横幅 ⇒ **通过**。

**形态对照（本次实测原文，非 TTY 路径，`.tmp/k2probe/repl/raw_case_C.txt`）**：内容形态与 TTY 下应看到的一致，**差别只有两处**——TTY 下 `exit_code` 是 `0`，且**没有**最后那行横幅：

```text
# --- stdout ---
TensorLab 0.7.0 (kernel: RunMat 0.6.2) — type 'help' for host commands
>> >> ans = 7
>>
# --- stderr ---
Error (line 1): Undefined function: not_defined_xyz
[VM 485.0 ms]
[VM 149.0 ms]
Error: 1 REPL line(s) failed in a non-interactive session (stdin is not a terminal); exiting 1
# exit_code=1   ← 非 TTY；TTY 下应为 0 且无上面这行横幅
```

（TTY 下你还会看到自己敲进去的字符被终端回显；`[VM … ms]` 的毫秒数每次不同，都不是判据。）

### 9.4 什么情况算"验证不通过"（明确判据，不接受"看起来正常"）

任一情况即**判不通过**，请把观察到的原文贴回来（含 `[Console]::IsInputRedirected` 的值、终端类型、退出码）：

1. **退出码是 `1`**（且出现了 `non-interactive session` 横幅）⇒ `io::stdin().is_terminal()` 在真终端上仍返回 false，**终端识别失效**，这是必须修的缺陷；
2. **退出码是 `1` 但没出现横幅** ⇒ 另有路径把退出码置 1，需查（例如 `main` 返回 `Err`）；
3. **错误后没有出现新提示符、会话直接结束** ⇒ 交互"写错一行不退"的语义被破坏；
4. **`3 + 4` 没有得到 `ans = 7`** ⇒ 会话状态在错误后损坏；
5. **出现 `non-interactive session` 横幅**（无论退出码）⇒ TTY 被判成非 TTY，同样判不通过。

通过的话，请把这几行贴回来即可（这就是把"未验证"变"已验证"的全部依据）：

```text
[Console]::IsInputRedirected = False
terminal = <Windows Terminal / PowerShell / cmd>
exit_code = 0
stderr_has_error_line = 是（Error (line 1): …）
stderr_has_non_interactive_banner = 否
session_continued_after_error = 是（出现新提示符）
```

## 附：本任务产物清单

| 文件 | 说明 |
|---|---|
| `apps/tl-cli/src/main.rs` | 修复 + 5 条单测（`:3`、`:31`、`:391`、`:423-425`、`:437-444`、`:450`、`:461`、`:500-529`） |
| `apps/tl-cli/tests/cli.rs` | 1 条旧断言改因 + 2 条新增（`:202`、`:242`、`:271`） |
| `docs/cli.md` / `docs/architecture.md` | 口径落文档（见 §5） |
| `.tmp/k2probe/repl/verify_repl_exit.mjs` | 5 用例管道验收脚本 |
| `.tmp/k2probe/repl/raw_case.mjs` | 单用例原始输出采集 |
| `.tmp/k2probe/repl/pre_fix.tsv` / `post_fix.tsv` / `final.tsv` / `raw_pre_fix.txt` / `raw_post_fix.txt` | 前后对照与最终构建的原始数据 |
| `.tmp/k2probe/repl/cargo_test_tl_cli.log` | `cargo test -p tl-cli` 完整输出（6,743 B，exit 0） |
| `target\artifacts\tensorlab-l8-0e5302f8-20261207-124236-superset-p7-unverified.exe` | **本轮验收所用 exe 的固化副本**（sha `0E5302F8…8C20`，与 `target\debug` 同 sha），防后续构建覆盖 |
| `.tmp/k2probe/repl/tty_probe2.ps1` / `tty_probe3.ps1` | 真控制台探针（失败存档，`ERROR_ACCESS_DENIED` 证据） |
| `team-workspace\notes\2026-12-07-tl-cli-test-reconcile-app-ide.md` | 测试对账清单（**代跑部分已于 2026-12-07 12:0x 作废**，保留作废记录与仍有效的对账项） |

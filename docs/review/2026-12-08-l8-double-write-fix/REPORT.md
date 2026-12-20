# L8 stderr 双写修复与验收（TL-L8-DOUBLE-WRITE-FIX）

- 任务：`TL-L8-DOUBLE-WRITE-FIX`（方案 B：把三处同构的海尾重复打印收口成 `exit_if_failed` 一处）
- 执行者：`app-ide-lead`（L8 应用与三端）
- 时间：2026-12-08 23:0x–23:3x
- 性质：**改一个文件 + 真构建 + 真进程逐格对照 + 实跑 `cargo test`**。未改测试、未改断言、未碰 `target\artifacts\`、未改 `CARGO_PROFILE_*`、未用 `cargo clean`。

> **本次验收基于新构建产物的 sha `EFDE428CBA4A925A8FF5AB9648FBBEE88C9C222DB3C140047743EE917037FE77`，与 `C6BAF980` 无关。**
> `C6BAF980…` 是本轮复跑与「改前」口径的唯一基座，仅用于采集改前基线，本报告不对它做任何写操作。

---

## 1. 文件身份

### 1.1 源码（`apps\tl-cli\src\main.rs`）—— 改前 / 改后

| 时点 | bytes | LF | 行数（口径 B） | sha256 |
|---|---:|---:|---:|---|
| **改前** | 20,934 | 545 | **546** | `ad39e590a5045669f241498bb0a77156fa0ee704543002aa3db7cf85f6e76a5a` |
| **改后** | 20,911 | 543 | **544** | `771F415990E0DFB0752B8A8FC25389CB16154EFEB8138DD86BBC67C0E71A3ACE` |

行数口径 B = 文件内 0x0A 计数 + 1。字节为真实字节数，行尾纯 LF（未引入 CRLF）。

**改前身份不是引用而是机器证明**：本机 `git` 不在 PATH，无法 `git show HEAD:` 反查，因此做了**逆变换核验**——把当前文件按本次改动的两处文本精确回滚（3 处 `exit_if_failed(&report);` → 原 5 行块；删除新增的 1 个函数），对回滚结果重算 sha：

```
$ node .tmp\dwfix\recon.mjs
{ "callCount": 3, "fnCount": 1, "bytes": 20934, "LF": 545, "linesB": 546,
  "sha": "ad39e590a5045669f241498bb0a77156fa0ee704543002aa3db7cf85f6e76a5a" }
EXPECT_SHA_MATCH=true
```

回滚产物 `.tmp\dwfix\main_before_recon.rs` 与 `docs\review\2026-12-08-l8-output-exit-matrix\MATRIX.md` §1 表 F2 记录的 sha **逐字相同**，故「改前」= MATRIX.md 记录的同一份文件，无第三人改动夹带。

### 1.2 「改前」基座（冻结副本，自采三元组）

| 文件 | bytes | mtime | sha256 |
|---|---:|---|---|
| `target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe` | 180,750,848 | 2026-12-08 22:06:05.311 | `C6BAF9809B468271FF43868B8CEC6C66D0B9D068C38F516868F33F310CCDDAAD` |
| `target\artifacts\tl-mcp-server-v2final-EEB97CF9-20261208-220607.exe` | 180,544,000 | 2026-12-08 22:06:07.631 | `EEB97CF958C5CA8C029B1DD644BE18F2DFC2FD3F43C6A84019609AD7F7D187BE` |

自采结果与 Leader 22:06 / 23:06 报文中的三元组逐字一致（bytes、mtime、sha 三项全同）。

### 1.3 「改后」产物（本次新构建）

| 文件 | bytes | mtime | sha256 |
|---|---:|---|---|
| `target\debug\tensorlab.exe` | 180,748,288 | 2026-12-08 23:16:50.284 | `EFDE428CBA4A925A8FF5AB9648FBBEE88C9C222DB3C140047743EE917037FE77` |

构建命令与结果（原样）：

```
C:\Users\admin\.cargo\bin\cargo.exe build -p tl-cli -j 1 --message-format=short
   Compiling tl-cli v0.7.0 (F:\软件开发\TensorLab\apps\tl-cli)
    Finished `dev` profile [unoptimized + debuginfo] target(s) in 1m 40s
EXIT=0
```

与冻结副本相差 −2,560 B，属代码增减 + 链接布局的正常差异（不是同一构建的复刻）。

**构建过程如实说明一处波折**：首次 `cargo build` 由 PowerShell 工具同步执行，工具 300s 上限到点后把 `link.exe` 连同树一起杀掉（日志无 `Finished`、`target\debug\tensorlab.exe` 仍是 22:06:05 旧 mtime），**构建未完成**；改用脱离式启动亦被工具超时连带清理。最终以同步方式重跑一次，依赖已缓存，1m 40s 正常完成。期间未改任何 `CARGO_PROFILE_*`，未执行 `cargo clean`，未出现 link/编译错误，故不涉及「坑 41 缓存残损」处置。

---

## 2. 改动明细（4 处，仅此）

### 2.1 新增（1 处，`main.rs:178-186`）

```rust
/// 失败即退出：错误文本的**打印**已由 `print_report`（本文件 `Error{line}: {msg}`）完成一次，
/// 此处**只决定退出码**。三个 `*script` 子命令尾不得再 `eprintln` 同一份 `report.error`——
/// 那会让同一条错误消息在 stderr 出现两次（stderr 双写缺陷，归因见
/// `docs/review/2026-12-08-stderr-double-write/LAYER.md`）。
fn exit_if_failed(report: &tl_types::RunReport) {
    if report.error.is_some() {
        std::process::exit(1);
    }
}
```

### 2.2 替换（3 处，`main.rs:196` / `:208` / `:234`）

`run_script` / `run_then_snapshot` / `resume_and_run` 尾部各有一段**逐字同构**的 5 行块：

```rust
    if let Some(err) = &report.error {
        let line = err.line.map(|l| format!(" (line {l})")).unwrap_or_default();
        eprintln!("Error{line}: {}", err.message);
        std::process::exit(1);
    }
```

三处全部替换为一行 `    exit_if_failed(&report);`（`replace_all`，命中数 3，与 `recon.mjs` 的 `callCount: 3` 互证）。

**为什么是 B 而不是就地删 3 份 `eprintln`**：就地删只把重复从「打印」挪到「控制流」，三份同构的 `if … exit(1)` 仍会各自漂移；收口成一处后，「是否失败」与「怎么打印」在代码结构上被分开，且注释把「打印在哪、这里只决定退出码」写死在函数上。

### 2.3 未动清单（红线自查，逐条对得上数据）

| 红线项 | 是否动 | 证据 |
|---|---|---|
| `print_report`（Error→Warning→`[tier ms]` 的序与文本） | **未动** | 见 §4 每格 `[VM n ms]` 仍在、位置仍在尾部 |
| `[VM n ms]` 行保留 | 保留 | 19 格全部含 `[VM … ms]`，含改后 |
| 超时两行「不合并」 | 未合并 | 改后 `run_E6_timeout` 仍是两条不同文本：`Error (line 1): Execution cancelled by user` 与 `Error: execution timed out after 200 ms` |
| REPL 路径 | 未动 | `repl_err1` / `repl_three_lines` 的 exit、outB、outSha、errB、coreCount **改前改后逐项相等** |
| 断言 / runner / 测试文件 | 未改 | `tests\cli.rs` mtime 仍为 2026-12-08 06:02:36.721（未触碰） |
| `target\artifacts\` | 未碰 | 见 §1.2：两颗冻结副本 bytes/mtime/sha 与 Leader 报文一致，无覆盖/重命名/删除 |

---

## 3. 采集方法（可复核）

- 采集器 `.tmp\dwfix\capture.mjs`：`spawnSync(encoding: null)` 抓**原始 Buffer**，逐格落 `.out.bin` / `.err.bin` / `.json`，并汇总 `summary.tsv`。
- 格构成（**19 格**）：5 类错误 ×（`run` / `snapshot` / `resume`）= 15，成功种子 `snapshot_seed_ok` = 1，超时 `run_E6_timeout`（`while true; end` + `--timeout-ms 200`）= 1，REPL 两格（`repl_err1`、`repl_three_lines`）= 2。
- `coreCount` 口径：取 stderr 中**第一条以 `Error` 开头的整行**，按整行出现次数计数（不按 `Error` 关键词全文计数，避免 `Error:` / 正文里的 Error 混入）。
- 判据（`.tmp\dwfix\compare.mjs`，v2 严格等值）：对 stderr 只归一三样**环境噪声**——工作目录名 `work_before|work_after → work_X`、会话字节数 `(N bytes)`、`[VM n ms] → [VM MASKED]`；行为本身不做任何宽容。错误格要求：
  1. `exit` 相同；2. `stdout` sha 相同；3. `coreCount 2→1`；
  4. **`改后 stderr`（归一后）必须逐字等于「改前 stderr 去掉尾部那一行重复」**（`tail-dup removed`），且该重复行以 `Error` 开头、在改后恰好只剩 1 处。
  非错误格要求：`exit` 相同、`stdout` sha 相同、`coreCount` 相同、**归一后 stderr 逐字相等**。

归一化的必要性有实测依据，不是事后放宽：

- 工作目录名：`work_before`(11 字符) / `work_after`(10 字符) 差 1，而 `resume` 路径的 stderr 首行含会话文件**绝对路径**，故 `resume_*` 的 `errB` 差值里天然含这 1 字节。用同一 cwd 复测即可确认这不是行为差异。
- 会话字节数：**同一颗冻结 exe、同一 cwd 连跑两次**，会话文件分别给出 389 B 与 392 B（见 §5.3）——该值本来就非确定。
- `[VM n ms]`：每次耗时不同，必然不同 sha。

---

## 4. 逐格结果（改前 → 改后，19 格全表）

`core` = 核心错误行出现次数；`exit` = 进程退出码；`stdout` = stdout 字节数（错误格全 0）。行数口径 B、字节为文件真实字节。

| # | 格 | exit | stdout B | errB | core | 判定 |
|---|---|---:|---:|---:|---:|---|
| 1 | `run_E1_syntax` | 1 → 1 | 0 → 0 | 164 → **88** | 2 → **1** | OK |
| 2 | `run_E2_undef_fn` | 1 → 1 | 0 → 0 | 134 → **74** | 2 → **1** | OK |
| 3 | `run_E3_error_fn` | 1 → 1 | 0 → 0 | 55 → **34** | 2 → **1** | OK |
| 4 | `run_E4_index_oob` | 1 → 1 | 0 → 0 | 133 → **73** | 2 → **1** | OK |
| 5 | `run_E5_undef_var` | 1 → 1 | 0 → 0 | 86 → **49** | 2 → **1** | OK |
| 6 | `snapshot_E1_syntax` | 1 → 1 | 0 → 0 | 164 → **88** | 2 → **1** | OK |
| 7 | `snapshot_E2_undef_fn` | 1 → 1 | 0 → 0 | 134 → **74** | 2 → **1** | OK |
| 8 | `snapshot_E3_error_fn` | 1 → 1 | 0 → 0 | 55 → **34** | 2 → **1** | OK |
| 9 | `snapshot_E4_index_oob` | 1 → 1 | 0 → 0 | 133 → **73** | 2 → **1** | OK |
| 10 | `snapshot_E5_undef_var` | 1 → 1 | 0 → 0 | 86 → **49** | 2 → **1** | OK |
| 11 | `resume_E1_syntax` | 1 → 1 | 0 → 0 | 265 → **188** | 2 → **1** | OK |
| 12 | `resume_E2_undef_fn` | 1 → 1 | 0 → 0 | 235 → **174** | 2 → **1** | OK |
| 13 | `resume_E3_error_fn` | 1 → 1 | 0 → 0 | 156 → **134** | 2 → **1** | OK |
| 14 | `resume_E4_index_oob` | 1 → 1 | 0 → 0 | 234 → **173** | 2 → **1** | OK |
| 15 | `resume_E5_undef_var` | 1 → 1 | 0 → 0 | 187 → **149** | 2 → **1** | OK |
| 16 | `run_E6_timeout`（`--timeout-ms 200`） | 124 → 124 | 0 → 0 | 98 → 98 | 1 → 1 | OK |
| 17 | `repl_err1` | 1 → 1 | 80 → 80 | 134 → 134 | 1 → 1 | OK |
| 18 | `repl_three_lines` | 1 → 1 | 90 → 90 | 147 → 147 | 1 → 1 | OK |
| 19 | `snapshot_seed_ok`（成功） | 0 → 0 | 0 → 0 | 118 → 117 | — → — | OK |

对照器结论原文：

```
# A=before  B=after  cells=19  bad=0
```

（`snapshot_seed_ok` 的 118 → 117 与 `resume_*` 的 −1 字节同源：会话文件路径名 `work_before`→`work_after` 短 1 字节，且 `(392 bytes)`→`(389 bytes)` 同宽；归一后 stderr 逐字相等，见 §3。）

### 4.1 逐格 stderr 原文（每类取一格，改前 / 改后并排）

`run` 类（`E1_syntax`，语法错误无行号）：

```
改前: "Error: Syntax error at position 7: unexpected token: Semicolon (found: ';')\n[VM 4.0 ms]\nError: Syntax error at position 7: unexpected token: Semicolon (found: ';')\n"
改后: "Error: Syntax error at position 7: unexpected token: Semicolon (found: ';')\n[VM 2.9 ms]\n"
```

`snapshot` 类（`E2_undef_fn`）：

```
改前: "Error (line 1): Undefined function: this_is_not_defined_xyz\n[VM 159.0 ms]\nError (line 1): Undefined function: this_is_not_defined_xyz\n"
改后: "Error (line 1): Undefined function: this_is_not_defined_xyz\n[VM 111.0 ms]\n"
```

`resume` 类（`E3_error_fn`，首行是会话恢复提示，属既有行为）：

```
改前: "workspace restored from …\work_before\ok_y2.tlsession (392 bytes)\nError (line 1): boom\n[VM 22.0 ms]\nError (line 1): boom\n"
改后: "workspace restored from …\work_after\ok_y2.tlsession (389 bytes)\nError (line 1): boom\n[VM 21.0 ms]\n"
```

超时格（两行**不同文本**，未合并）：

```
改前: "Error (line 1): Execution cancelled by user\n[VM 207.0 ms]\nError: execution timed out after 200 ms\n"
改后: "Error (line 1): Execution cancelled by user\n[VM 212.0 ms]\nError: execution timed out after 200 ms\n"
```

REPL（未动，逐字稳定）：

```
repl_err1         改前/改后: "Error (line 1): boom_repl\n[VM 2x.0 ms]\nError: 1 REPL line(s) failed in a non-interactive session (stdin is not a terminal); exiting 1\n"
repl_three_lines  改前/改后: "[VM 2x.0 ms]\nError (line 1): boom_repl\n[VM 2x.0 ms]\nError: 1 REPL line(s) failed in a non-interactive session (stdin is not a terminal); exiting 1\n"
```

### 4.2 与冻结终表对照

| 路径 | 终表（stderr 核心消息次数） | 改后实测 | 一致 |
|---|---|---|---|
| `run` 普通错误 | 2 | **1**（已修） | ✔ 修复目标达成 |
| `snapshot` 普通错误 | 2 | **1**（已修） | ✔ |
| `resume` 普通错误 | 2 | **1**（已修） | ✔ |
| REPL | 1 | 1（未变） | ✔ |
| 超时 | 两行**不同**文本（核心 1 次 + 超时文案 1 次） | 两行不同文本，核心 1 次 | ✔ 未合并 |
| MCP | 0 | **未本轮实测** | — 见下 |

**MCP 一栏的处理说明（不自称已验证）**：本单改动面在 `apps\tl-cli\src\main.rs`，`apps\tl-mcp-server` 与其 exe（`EEB97CF9…`，mtime 22:06:07）均未重建、未改动，故 MCP 侧行为在物理上不可能被本单改变；「MCP 0 次」是上游（`LAYER.md` §5/§9 与 `REPORT.md`）的结论，本报告**只作转引，标注「非本轮实测」**，不冒充自己验过。

---

## 5. `cargo test -p tl-cli`（实跑，两轮全量 + 隔离重跑）

### 5.1 第一轮：17 passed / 1 failed（如实记录）

```
test result: ok.    5 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out   (unittests src\main.rs)
test result: FAILED. 17 passed; 1 failed; 0 ignored; 0 measured; 0 filtered out; finished in 14.60s  (tests\cli.rs)
failures: run_times_out_instead_of_hanging
thread 'run_times_out_instead_of_hanging' (8412) panicked at apps\tl-cli\tests\cli.rs:325:5:
进程疑似挂死：11.8974413s
```

**注意一个取证坑**：控制台按 GBK 解码 UTF-8 时把首位 `1` 吞掉，显示成 `1.8974413s`，一度与断言 `elapsed < 10s` 看似矛盾（1.897 < 10 却失败）。以 UTF-8 直读日志原文后确认真实值为 **11.8974413s**，是真失败，不是陈旧产物、也不是日志错乱。

### 5.2 该失败是否由本次改动引起：**否**，证据三条

1. **直接计时（绕开测试框架）**：`run --timeout-ms 300` 跑 `while true; end`，两颗 exe 各 3 次：

   | exe | 3 次实测耗时 | exit |
   |---|---|---|
   | 冻结 `C6BAF980…` | 854.2 / 643.9 / 636.1 ms | 124 |
   | 新构建 `EFDE428C…` | 619.9 / 634.3 / 638.6 ms | 124 |

   两者 620–860ms 退出，与 10s 阈值相差一个数量级；改前改后**无差别**。
2. **隔离重跑该用例两轮**（`cargo test -p tl-cli --test cli run_times_out_instead_of_hanging`）：

   ```
   test result: ok. 1 passed; 0 failed; … finished in 0.62s
   test result: ok. 1 passed; 0 failed; … finished in 0.61s
   ```

3. **第二轮全量全绿**，且整批耗时从 14.60s 降到 2.38s（见 5.3）——首轮那 14.60s 里含机器争用。

⇒ 首轮失败是**并行 spawn 抖动 + 机器高负载**所致的**时间型假失败**：18 条集成测试默认并行，每条各自 spawn 一颗 180MB exe，同时 platform 的复跑也在占机；`while true; end` 那格在进程创建/调度被挤压时，从 spawn 到被看门狗拉出耗时超过了用例的 10s 兜底阈值。代码路径未变（超时路径上 `exit_on_timeout` 先 `exit(124)`，`exit_if_failed` 根本不被执行）。

### 5.3 第二轮：全绿

```
test result: ok. 5 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out              (unittests src\main.rs)
test result: ok. 18 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 2.38s  (tests\cli.rs)
EXIT=0
```

18 条逐条（原样）：`help_lists_host_commands`、`missing_script_argument_is_a_usage_error`、`fprintf_output_is_visible_on_stdout`、`missing_script_file_is_an_error`、`repl_evaluates_expressions_and_exits`、`repl_exits_cleanly_on_stdin_eof`、`run_neither_splits_fragments_nor_merges_lines`、`unknown_subcommand_fails_loudly`、`repl_non_tty_clean_session_exits_zero_even_with_host_commands`、`run_with_timeout_flag_still_succeeds_for_fast_scripts`、`version_prints_banner`、`run_keeps_newline_less_fprintf_fragment_on_one_line`、`repl_survives_an_error_and_keeps_going`、`repl_non_tty_line_timeout_exits_one_after_session_ends`、`run_times_out_instead_of_hanging`、`vm_or_jit_tier_is_reported_on_stderr`、`script_with_runtime_error_exits_one_and_writes_stderr`、`every_demo_script_exits_zero_and_prints` — 全部 `ok`。

其中 `run_keeps_newline_less_fprintf_fragment_on_one_line` 与 `run_neither_splits_fragments_nor_merges_lines` 正是「Output 分支不补换行」的既有反面断言，两轮均通过 ⇒ stdout 拼接契约未被本次改动影响（与 §4 各格 `stdout B = 0`、`outSha` 不变互相印证）。

---

## 6. 事实 / 推断 / 不可判

**事实（有原始字节或工具输出）**

1. 三处海尾重复打印已收口；三条脚本路径的错误格 `coreCount` 由 2 变 1，改后 stderr 逐字等于改前去掉尾部那一行。
2. 三路径 exit 码不变（错误 1、超时 124、成功 0）；stdout 字节与 sha 不变；REPL 两格逐项不变。
3. 超时路径仍是「核心错误 1 次 + 超时文案 1 次」两行不同文本，未合并；`[VM n ms]` 行 19 格全在。
4. `cargo test -p tl-cli` 第二轮 5/5 + 18/18 全绿；首轮那 1 条失败在直接计时与隔离重跑下均不复现。
5. 会话快照文件大小在 389/392 间非确定（同一冻结 exe 同一 cwd 两次即得两个值）。

**推断（有依据但未直接证）**

1. 首轮 `run_times_out_instead_of_hanging` 的 11.9s 由并行 spawn + 机器负载造成——依据是直接计时 620–860ms、隔离重跑 0.61–0.62s、二轮全量 2.38s；但未做「限制 `--test-threads=1` 的完整对照」，故仍属推断。
2. 新 exe 比冻结副本小 2,560 B 来自代码增减与链接布局，未做二进制差异比对。

**不可判（本轮无证据）**

1. MCP 端「0 次」未本轮实测（代码与 exe 均未动，物理上不受影响，但未跑）。
2. `[VM n ms]` 与 MATLAB 无此行的差异属既有登记项，本单按红线保留，未做任何改动或重判。
3. 桌面端（`tl-desktop`）走 `run_source_at_with_timeout`，不经过本文件的三处调用点；本单未构建/未跑 `gui_smoke.mjs`，桌面侧回归不在本次验收范围内。

---

## 7. 遗留与建议（不改判据，仅登记）

1. **测试时间阈值的环境敏感性**：`cli.rs:325` 的 10s 兜底在「并行 18 条各自 spawn 180MB exe + 机器另有重负载」时会被打穿（本次 11.897s）。建议 gate 侧评估：CI 门禁跑 `-p tl-cli` 时是否固定 `--test-threads=1`（或给该用例独占标记），否则会出现与本单无关的时间型红。**本单未改该断言**（改断言 = 改尺子）。
2. **会话快照大小非确定（389/392）**：既有行为，与打印路径无关，建议在快照/会话格式侧单独登记；任何「按字节比对会话文件」的判据都要注意这一点。
3. **报告纪律**：本文件为新增，未回写 `LAYER.md` / `REPORT.md` / `MATRIX.md`（那三份是他人在办或已收口的记录）。

---

## 8. 证据文件清单

| 路径 | 说明 |
|---|---|
| `.tmp\dwfix\capture.mjs` | 19 格采集器（原始 Buffer） |
| `.tmp\dwfix\compare.mjs` | 严格对照器 v2（`tail-dup removed` 判据） |
| `.tmp\dwfix\recon.mjs` / `main_before_recon.rs` | 改前身份逆变换核验 |
| `.tmp\dwfix\before\` | 改前 19 格：`*.out.bin` / `*.err.bin` / `*.json` + `summary.tsv`（基座 `C6BAF980…`） |
| `.tmp\dwfix\after\` | 改后 19 格：同上（基座 `EFDE428C…`） |
| `.tmp\dwfix\probe\` | 会话非确定性探测与会话大小对照（389/392） |
| `.tmp\dwfix\build_after.log` | 构建日志（含 `Finished … in 1m 40s`） |
| `.tmp\dwfix\test_after.log` / `test_after_run2.log` | 两轮全量测试原文 |

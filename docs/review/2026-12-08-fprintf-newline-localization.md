# TL-L5-FPRINTF-NEWLINE — 补换行层定位 + 受影响面估计

日期：2026-12-08 05:5x
状态：**只定位、未改一字节代码**（等 Leader 裁决归属后再动手）
exe 基线：`target\debug\tensorlab.exe` = `3EFAC5A29848FA63A35E6081B3DFFACE765333BD201AD084BB272C64825FC366` / 180,771,840 B / 2026-12-08 05:35:16

---

## 1. 结论：补换行**不在** fprintf，也不在 runmat 运行时

`fprintf` 到 stdout 的字节是**忠实**的：格式化结果原样进控制台事件，一个字节都不加。

链路（全部只读核对）：

| 层 | 位置 | 行为 |
|---|---|---|
| runmat-builtins 语义 | `runmat-builtins\src\semantics.rs:317` `"fprintf" => …` | 声明，不产出文本 |
| runmat-runtime fprintf | `…\io\filetext\fprintf.rs:727-736` `OutputTarget::write` | `Stdout => record_console_chunk(ConsoleStream::Stdout, bytes)` |
| runmat-runtime fprintf | `…\fprintf.rs:761-767` `record_console_chunk` | `String::from_utf8_lossy(bytes)` → `record_console_output(stream, text)`，**无补换行** |
| runmat-runtime console | `runmat-runtime\src\console.rs:96-130` `record_console_output` | 建 `ConsoleEntry{stream,text}` 入 buffer / 转 forwarder，**无补换行** |
| runmat-core session | `runmat-core\src\session\run.rs:1390-1403` | `take_thread_buffer()` → `ExecutionStreamEntry{stream,…}`，`text` 原样搬，**无补换行** |
| **L8 report 组装** | **`crates\tl-types\src\payload.rs:96-116` `RunReport::console_text()`** | **`out.push_str(text); if !text.ends_with('\n') { out.push('\n') }`** ← 补换行① |
| kernel report | `crates\tl-kernel\src\lib.rs:406-419` `outcome_to_report` | `Stdout→Output{text}` / `Stderr→Error{text}` 原样搬，**无补换行** |
| **L8 CLI 打印** | **`apps\tl-cli\src\main.rs:469-498` `print_report`，补换行在 `:473-478`（Output）/ `:479-484`（Error）** | **同样的 per-entry 补换行** ← 补换行② |

`print_report` 是 `tensorlab.exe run <script.m>` 的真实出口：`run_script`（`main.rs:184`）、`run_then_snapshot`（`:200`）、session 跑文件（`:230`）三处都调它。
`console_text()` 的消费者：`apps\tl-mcp-server\src\main.rs:167`、`tl-commands\src\lib.rs:480/564/587/602`、`tl-toolbox\src\lib.rs:150/178` 及若干测试。

**即：换行是"每条 console entry 当成一行"的展示假设，加在 L8 两次（tl-types 辅助函数 + tl-cli 打印）里，两处规则完全相同。L3–L5 运行时并无缺陷。**

### 反证（已有实测，可复算）
`probe_fprintf.m` = `fprintf('a=%d', 1); fprintf(' b=%d\n', 2);`
- MATLAB R2026a：一行 `a=1 b=2`（`matlab_s5_fprintf.out.txt` `@CASE fprintf_no_newline`）
- TL：两行 —— 正好等于"entry 边界 = 行边界"，而不是"fprintf 多打了 \n"。

### 唯一生产非换行结尾 entry 的内建
`record_console_output(` 全仓只有 2 个调用点：`console.rs:143`（`record_console_line` 内部，已强制补 `\n`）与 `fprintf.rs:766`。
⇒ **`fprintf`（含 `fprintf(1,…)`、`fprintf('stdout',…)`、`fprintf(2,…)`）是唯一会被这条补换行改写的写入者**；
`disp` / `display` / 无分号回显 / 值回显 / `warning` / `dir` / `ls` / `dbstack` 等全部走 `record_console_line`（`console.rs:138-144` 保证结尾 `\n`）⇒ **完全不受影响**。

---

## 2. 受影响面估计（改之前先摆清）

### 2.1 本套 37 judged 里会被改动结果的分母项
脚本里存在"无 `\n` 结尾的 fprintf 块"的用例（`fprintf('…')` 格式串不含 `\n` 的扫描结果）：

| 用例 | 多块拼接形态 | 当前档位/裁决 | 改后预期 |
|---|---|---|---|
| `t1_nospace.m` | `fprintf('e%d class=%s numel=%d',…)` + `fprintf(' val=%g',…)` + `fprintf('\n')` | accept **FAIL-LINECOUNT**（3 行 vs 2 行） | **翻 PASS**（内容已与真值一致，只是被切行） |
| `t3_bothspace.m` | 同上 | accept **FAIL-LINECOUNT** | **翻 PASS** |
| `t4_mixed_len.m` | 同上 | accept **FAIL-LINECOUNT** | **翻 PASS** |
| `t5_vars_frontsp.m` | 同上 | accept **FAIL-LINECOUNT** | **翻 PASS** |
| `t8_cell_imag.m` | 同上（`' val=%s'`） | r7 **RECORD-ONLY** | 记录值变化，不影响判据 |
| `t6_vars_bothsp.m` / `t7_vars_nospace.m` | 同上 | 不在 37 judged 内 | 输出形态变化（不在分母） |

**accept 5 个 FAIL 里，4 个（t1/t3/t4/t5）根因在这层，不在 parser**；第 5 个 `s5` 是真 parser 语法错（`expected '}' (found: '3')`），与本层无关，不许混算。

### 2.2 假通过 → 真失败 的反向风险（改前必须扫完）
- `tl-commands\tests\engine_contract.rs:227-236`：用 `lines()` 逐行比对 `x = 42` / `1 + 1` / `disp(99)` —— 都是行导向输出，**不受影响**。
- `:366 contains("q=27")`、`:408`、`tl-commands\tests\sicpvt.rs`、`adversarial.rs`、`timeout_stop.rs`：子串/存在性断言，**不受影响**。
- `tests\toolbox_compare.mjs` 及其 `.bak`：所有 `fprintf` 格式串都带 `\n`（`:330/345/347/348/351/355/358/363/364`），**不受影响**。
- `tests\sickh\*.m`、`tests\sicpvt\*.m`：人工扫过的 fprintf 均带 `\n`；**未逐文件全量核**（诚实登记为待核项，构建前用脚本全量扫一遍最稳）。
- 结论：目前**没有**发现"靠补换行才通过"的既有用例；但"未全量核"这一条不能当作"零风险"。

### 2.3 三端一致性
补换行有两份实现：`tl-types::RunReport::console_text`（MCP `main.rs:167`）与 `tl-cli::print_report`。
**只改一处 = 三端 stdout 不一致**（CLI 保真、MCP 仍切行，或反之）。要改必须两处同步。

### 2.4 建议改法（等令，未执行）
- `print_report`（`main.rs:473-478`）：`Output` 分支去掉 `if !text.ends_with('\n') { push('\n') }`，改为 verbatim `out.push_str(text)`。
- `Error` 分支（`:479-484`）同样 verbatim 才与 MATLAB 保真；但错误文本本身都来自 `record_console_line`（已带 `\n`），实际等于无变化 —— 保守做法是**只改 Output 分支**，Error 分支留原样，并在报告里写明"Error 侧仍是行导向假设"。
- `payload.rs:96-116` `console_text()` 同规则同步（否则 MCP 与 CLI 分叉）。
- 验收（改后必须出）：`fprintf('a=%d',1);fprintf(' b=%d\n',2)` = 单行；`fprintf('x\n')`、`fprintf('%d\n',1)`、`disp(1)`、无分号回显、`t1/t3/t4/t5` 四格由 FAIL-LINECOUNT 翻 PASS、regress 23 格零变化。

### 2.5 分层归属（需要 Leader 裁决）
改动点在 `crates\tl-types`（`console_text` 辅助函数，**不是**载荷字段）+ `apps\tl-cli`（L8 门面）。
按团队分层铁律，`tl-types` 属 numeric-core-lead、`apps/tl-cli` 属 app-ide-lead，**都不在我 L3–L5 域内**。
请裁决：① 授权我代改这两处（越层、单次授权、改动清单照旧）；② 退给 numeric-core-lead（tl-types）+ app-ide-lead（tl-cli）改，我只交这份定位 + 验收判据。

---

## 3. 诚实缺口登记
- `fprintf` 补换行层已定位（L8 两处），**未定位项：无**。
- `tests\sickh` / `tests\sicpvt` 的 fprintf 全量扫描未做（只抽样人工看），登记为构建前待办。
- 本轮**未改任何源码**，未新增/删除文件（仅新增本 md）。

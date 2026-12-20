# REPL 报错但退出码 0 + 失败行回显 `x/y/z = 0`：定性诊断（只读）

> 委托人：team-leader（2026-12-07 10:04 指令 ②）｜执行者：runtime-lead（L3–L5）｜时间：2026-12-07 10:05–10:30
> 约束遵守：**未编译、未改码、未改用例**。本页只用于 Leader 判断是否开任务单。
> 相关背景：该现象是在 K44 只读诊断（`docs/review/2026-12-07-k44-output-side-diagnosis-runtime.md`）中顺手发现的。

---

## 1. 复现（可复制执行）

**工作目录**：`F:\软件开发\TensorLab\.tmp\k44diag`（二进制副本 `tl-k2after.exe`，sha256 `4D49D626…0600`）

**被调函数文件 `f2file.m`**：
```matlab
function [a, b] = f2file()
a = 1;
b = 2;
end
```

**stdin 输入文件 `repl_in.txt`**（两行）：
```
[x,y,z] = f2file()
exit
```

**命令**（stdout/stderr 分离采集，取真实退出码）：
```powershell
Start-Process -FilePath .\tl-k2after.exe -ArgumentList "--timeout-ms","30000" `
  -WorkingDirectory . -RedirectStandardInput .\repl_in.txt `
  -RedirectStandardOutput .\repl_out.txt -RedirectStandardError .\repl_err.txt -PassThru -Wait
```

**实测输出**：

| 流 | 原文 |
|---|---|
| **exit code** | **0** |
| stdout | `TensorLab 0.7.0 (kernel: RunMat 0.6.2) — type 'help' for host commands`<br>`>> x = 0`<br>`y = 0`<br>`z = 0`<br>`>> ` |
| stderr | `Error (line 1): semantic function f2file expected 2 outputs, got 3`<br>`[VM 138.0 ms]` |

**对照（同一次失败的 `run` 路径）**：`tl-k2after.exe run p_out3.m` → **exit=1**（脚本出错退出码 1，符合 `docs/cli.md:34`）。
⇒ 同一个错误：`run` 给 1，**REPL 给 0**。

---

## 2. 归属判定：**L8（`apps/tl-cli`），不是 L3–L5**

| 层 | 证据 | 结论 |
|---|---|---|
| 内核/解释器（L0–L5） | 错误已被正确收集进 `RunReport.error`（REPL 路径与 run 路径同一 `Engine::run`）；`crates/tl-commands` 的 `repl_line_at_with_timeout`（`lib.rs:174-181`）只返回 `(CommandResult, bool)`，**不含退出码语义** | 内核侧无缺陷 |
| **L8 CLI** | `apps/tl-cli/src/main.rs:378-421` `repl()`：`CommandResult::Report(r) => print_report(&r)` 后继续循环；**无 `had_error` 标志、无 `process::exit`**；EOF 时 `break` → `repl()` 返回 `Ok(())` | **退出码 0 在此决定** |
| L8 CLI | `apps/tl-cli/src/main.rs:423-452` `print_report()`：`report.error` **只写 stderr**，不返回状态 | 错误信息被"打印掉" |
| L8 CLI | 对照 `run` 路径 `apps/tl-cli/src/main.rs:183-187`：`if let Some(err) = &report.error { …; std::process::exit(1); }` | run 有映射，REPL 没有 |
| L8 CLI | REPL 超时同样只打印（`main.rs:403-408`），只有硬看门狗线程 `main.rs:145-151` 才 `exit(124)` | REPL 的失败语义整体未映射到退出码 |
| L8 CLI | `grep is_terminal\|IsTerminal\|atty apps/tl-cli` → **零命中** | **没有 TTY 判定**：交互与 `stdin` 管道走同一条路径、同一退出码语义 |

---

## 3. 性质：**待裁**（"设计使然"有部分文档支持，但未覆盖非交互场景）

**支持"设计使然"的证据**
- `docs/cli.md:42`：退出码 0 = 成功（含脚本无输出、**REPL 正常退出**）；`:141`：stdin EOF 也正常退出（退出码 0）。
- `docs/architecture.md:175`：*"REPL 读到 EOF 或 `exit`/`quit` 退出；**脚本运行出错** → 退出码 1"* —— 只对**脚本**承诺 1，未对 REPL 行错误承诺非 0。
- 交互会话语义（MATLAB 同款）：报错后继续接受输入是正确行为。

**不能直接判"设计使然"的原因**
- 文档**没有一句**明确"REPL 行错误不影响退出码"，属**未约定**而非"约定为 0"。
- CLI **不做 TTY 判定** ⇒ `echo '[x,y,z]=f2()' | tensorlab` 这类 CI/脚本用法与人工交互完全同语义，失败被静默记为成功——这正是 K44 同类"假通过"风险的另一面。
- 因此按 Leader 要求：**找不到显式约定，写「待裁」，不自行放宽**。

**若要开任务单，建议二选一（供 Leader 裁）**
- A（最小、不破坏交互）：文档显式写清"REPL 行错误不影响退出码；需要失败码请用 `run`"；
- B（补语义）：REPL 在 **EOF 退出时**若本次会话出现过未被捕获的错误则返回 1，并保留交互中"报错继续"行为；可加 `--strict`/TTY 判定避免影响人工使用。

---

## 4. 顺手一条：`x/y/z = 0` 从哪来

**结论：不是 `runner.rs:348` 那处；是「未赋值变量槽的默认 0」被回显指令读出。**

| 环节 | 位置 | 说明 |
|---|---|---|
| 回显格式 | `runmat-runtime/src/console.rs:179-208` `record_value_output` | 格式 `{name} = {value}`（注释即写 "matching MATLAB's `name = value` layout"） |
| 回显执行 | `runmat-vm/src/ops/stack.rs:38-50` `emit_var` | 读 `vars.get(var_index)`，槽里是什么就打印什么 |
| 槽默认值 | `runmat-vm/src/interpreter/runner.rs:1136`（顶层程序 `vec![Value::Num(0.0); bytecode.var_count]`）、`:217`（函数级同形） | **未赋值的槽 = `Value::Num(0.0)`** |
| 指令 | `runmat-vm/src/bytecode/instr.rs:386-389` `EmitVar`；`interpreter/dispatch/mod.rs:414-419` 分派 | — |

**实测佐证（状态未被污染）**：同一会话里失败行之后执行 `x` / `y` / `z`，三者均报 `Error: undefined variable 'x'`——说明：
1. 失败赋值**没有**把 x/y/z 留成 0（无持久状态污染）；
2. `x = 0 / y = 0 / z = 0` 只是失败行执行过程中 `EmitVar` 读了三个**尚未写入**的槽（默认 0）并回显，属**显示层假值**。

**与 `runner.rs:348` 的区别（Leader 特别问的）**：`:345-349` 的 `unwrap_or(Value::Num(0.0))` 是**被调函数 `fixed_outputs`** 的填充（callee 输出槽），本现象的 0 在 **caller 的 x/y/z 槽**，两者**不是同一处**；只是恰好都用 `Value::Num(0.0)`。

**未定论项（如实标注）**：`EmitVar` 指令的**注入点**未在 `runmat-vm/src/compiler/*`、`runmat-mir`、`runmat-hir` 中检索到字面量构造（`EmitVar`/`EmitLabel::Var` 仅见读取与 remap 侧），疑似由上层（`runmat-core` 显示上下文）另行拼装。**这不影响本页结论**（0 的来源已由槽默认值 + 实测 undefined 双重坐实），但若 kernel 侧要修"失败行不该回显"，需先定位注入点。

---

## 5. 对 K44 结论无影响

输出侧「多取输出」检查真实生效（4 二进制 × 9 形态全拒绝，见 K44 诊断页 §3）。本页只涉及 ①REPL 退出码映射（L8）②失败行的显示层假值（显示链路），**均不改变"输出侧无缺陷"的定论**。

---

## 6. 证据文件

| 文件 | 内容 |
|---|---|
| `.tmp/k44diag/tl-k2after.exe` | sha256 `4D49D626D3E5C24A0F99F6729307EDC1A95C5504226108FD4F56AA5D7FB50600` |
| `.tmp/k44diag/f2file.m` / `repl_in.txt` / `repl_out.txt` / `repl_err.txt` | §1 复现三件套与原始输出 |
| `.tmp/k44diag/p_out3.m` | run 路径对照（exit=1） |
| `docs/review/2026-12-07-k44-output-side-diagnosis-runtime.md` | 输出侧无缺陷的完整证据（本页的上游） |

**未做**：未改任何 `.rs`/`.m`/文档以外的文件、未编译、未改 runner/用例。

---

## 7. 2026-12-07 11:28 复核补记（两处更正 + TL-L8-REPL-EXIT 的 TTY 证据缺口）

> 本节由 runtime-lead 在 P7 修复期（`TL-L5-NO-FAKE-ECHO`）复核后补写。**正文 §1-§6 保留原样不改写**，冲突处以本节为准。

### 7.1 更正 §4：回显链路归属变了（`EmitVar` 是死路径）

原 §4 表把「回显执行」归到 `runmat-vm/src/ops/stack.rs:38-50 emit_var`。复核结论：**`Instr::EmitVar` / `EmitStackTop` 在整棵 `third_party/runmat` 树里没有任何构造点**（`findstr /s EmitVar` 仅 6 处，全是定义 / `stack_effect` / slot remap / dispatch 分派 / 两处只读匹配）⇒ 那条 `emit_var` 永远不会执行。
真实回显点是 `runmat-core/src/session/run.rs:1341`（单值）与 **`:1348`（逐槽循环，本现象元凶）**，驱动它的是 `runmat-core/src/workspace/emit.rs:249-266` **静态**收集的 `display_var_ids`。0 仍来自 `runner.rs:1136` 的槽占位值——§2 的「显示层假值、无状态污染」结论不变。完整证据见 `docs/review/2026-12-07-no-fake-echo-r5-diagnosis.md` §2。

### 7.2 更正 §3：现在**有** TTY 判定（app-ide 已落地 `TL-L8-REPL-EXIT`）

原 §3 的「`grep is_terminal|atty` 零命中 ⇒ 无 TTY 判定」**已过时**。2026-12-07 11:28 复核 `apps/tl-cli/src/main.rs`：
- `:3` `use std::io::{self, BufRead, IsTerminal, Write};`、`:31` `repl(timeout, io::stdin().is_terminal())`；
- `:391` `fn repl(timeout: Duration, interactive: bool)`；`:437` 行循环结束才用 `interactive`；
- `:461` `fn repl_exit_code(interactive, failed_lines)`：`interactive || failed_lines == 0 → 0`，否则 `1`；
- `:501-529` `mod repl_exit_code_tests` 已有真值表单测（`interactive` × `failed_lines`）。

⇒ 本文「交互与管道同语义、CI 会把失败记成功」的**缺陷描述对修复前代码成立**，对当前工作树已不成立；退出码归属仍是 L8（`TL-L8-REPL-EXIT`，app-ide），我这边 P7 只改回显，不碰退出码。

### 7.3 `TL-L8-REPL-EXIT` 的 TTY 证据缺口（按 team-leader 2026-12-07 11:27 口径登记）

事实约束：**本机工具侧的 PowerShell 全程重定向 stdio，无法伪造伪终端**（`Start-Process -RedirectStandardInput/Output/Error`、`process.stdout` 均为 pipe）⇒ 任何"喂 stdin 拿 stdout"的自动化探针，`is_terminal()` 恒为 `false`，只能验证**非交互**分支。

因此「TTY 交互行为不变」这一主张，最终**只能**由下面四条合成，且必须逐条标明状态：

| # | 证据形态 | 当前状态 | 本机可否自动化 |
|---|---|---|---|
| 1 | `is_terminal() == true` 的**真控制台**探针（可执行文件挂到真实 Console） | **未做（待验证）** | 否——工具侧 stdio 全重定向，无法伪造 PTY |
| 2 | 真值表单测（`repl_exit_code` 四象限） | **已具备**：`apps/tl-cli/src/main.rs:501-529` | 是（`cargo test -p tl-cli`） |
| 3 | 循环体**无 `interactive` 分支**的代码论证 | **成立（已逐行核对）**：`main.rs:400-436` 无 `interactive` 引用，唯一使用点在 `:437` 的退出码决策 | 是（静态阅读 + grep） |
| 4 | **人工手敲一条**（人在真终端里跑一次失败行，看回显与退出码） | **未做（待验证）** | 否——需真人操作 |

**口径要求（对所有引用本条的下游报告）**：
- 只有 ②③ 具备时，只能写「**非交互分支已验证；TTY 交互分支待验证（欠 ①④）**」，**不得**写"TTY 行为已验证/未变"；
- 若用了重定向探针，必须在该句旁边注明「stdin/stdout 为 pipe，`is_terminal()=false`」，否则读者会把非交互结论误读成通用结论。

**本页自身的适用范围**：§1 的 `exit=0` 复现与 §4 的 `x = 0` 复现，**都是 pipe 路径（非交互）实测**；它们在 TTY 下是否同样出现，本页**不主张**（欠 ①④，见上表）。

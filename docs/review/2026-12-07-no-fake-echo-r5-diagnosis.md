# TL-L5-NO-FAKE-ECHO — 失败语句"假回显"根因定位与修法（runtime-lead）

> 任务：`TL-L5-NO-FAKE-ECHO`（失败时 `[x,y,z]=f2file()` 会把未赋值的输出槽回显成 `x = 0 / y = 0 / z = 0`，MATLAB 一行都不打）
> 状态：**根因已钉死（已验证）／补丁已写就（未编译、未实跑）**；编译需等 numeric 的 K44 固化窗口释放（team-leader 2026-12-07 11:03 指令）
> 采集时间：2026-12-07 约 11:00（`target/debug/tensorlab.exe`，sha256 `598A62A1…`，非新建）

---

## 0. 验收口径（任务 r1，六条，缺一不算；前三条为 team-leader 2026-12-07 11:03 指定）

| # | 口径 | 判据 |
|---|---|---|
| 1 | 纯失败语句 stdout **一行都不打** | `[x,y,z]=f2file()`（`f2file` 只声明 2 输出）→ stdout 无 `x = 0/y = 0/z = 0`，附原文；错误仍在 stderr |
| 2 | 失败前**已真实赋值**的槽照旧回显 | `x = 1` + `y = error('boom')` 同输入 → 只打 `x = 1`，**不**打 `y = …`（比"整段抑制"更贴 MATLAB） |
| 3 | 成功路径**零回归** | `[a,b] = f2file()` → `a = 1`/`b = 2`；`x = 1` → `x = 1`；`[w,v] = f2file();`（分号）→ 无回显 |
| 4 | **反向护栏**：纯表达式失败**仍然不打** | `error('boom')` / `undefined_fn_xyz()` → stdout 为空（防抑制过头）；真二进制 probe 组已实测 |
| 5 | 回归全绿 | `cargo test -p tl-kernel --test no_fake_echo_semantics`（P7 语义 canary，6 例）+ `cargo test -p tl-interpreter`；若触及既有断言须列出并说明，不许默默改期望值。**`cargo test -p runmat-core --test semicolon_suppression` 不可执行**（`runmat-core` 非工作区成员，见 §2.2/§4.1），已从本条移除 |
| 6 | diff 复核 | `workspace/emit.rs` 与 `runmat-vm` 无改动（由 Leader 用 diff 核对，不只凭自述） |

红线（同一条指令）：`emit.rs:249-266` 的 `display_var_ids` **静态收集不许改**，只在回显侧过滤；退出码语义归 `TL-L8-REPL-EXIT`，不碰 `apps/tl-cli`。

---

## 1. 现象（真实二进制原文）

输入（stdin）：`[x,y,z] = f2file()` → `exit`，`f2file.m` = `function [a,b] = f2file(); a=1; b=2; end`

`Start-Process` 分离重定向，**EXITCODE=0**

stdout：
```
TensorLab 0.7.0 (kernel: RunMat 0.6.2) — type 'help' for host commands
>> x = 0
y = 0
z = 0
>> 
```
stderr：
```
Error (line 1): semantic function f2file expected 2 outputs, got 3
[VM 1389.0 ms]
```

对照成功用例（同二进制）：`[a,b] = f2file()` → `a = 1` / `b = 2`（正确）；`x = 1` → `x = 1`（正确）；`[w,v] = f2file();`（分号）→ 无回显（正确）。

---

## 2. 根因（已定位到行，且已排除其它可能路径）

### 2.1 真正的回显产生点：`runmat-core/src/session/run.rs:1321-1354`

```rust
if !is_semicolon_suppressed
    && (!display_var_ids.is_empty() || … )          // 1321-1327：只看"源文本里有没有非分号赋值"，不看执行是否成功
    && runmat_runtime::console::take_last_value_output().is_none()
{
    …
    } else {
        for var_id in display_var_ids {              // 1344：逐个目标槽回显
            if let (Some(label), Some(display_value)) =
                (id_to_name.get(&var_id), self.variable_array.get(var_id))
            {
                runmat_runtime::console::record_value_output(Some(label), display_value);  // 1348
            }
        }
    }
}
```

三个事实叠加成缺陷：

1. `display_var_ids` 是**静态**的：来自 `runmat-core/src/workspace/emit.rs:249-266`（`execution_display_context`），按 HIR 语句目标收集——`Assign` → `slot_for_place`，`MultiAssign` → 每个 `OutputTarget::Place` 的槽。**它描述"源码要求赋值哪些变量"，不描述"实际赋值成功没有"**。
2. 取值是 `self.variable_array[var_id]`，而未赋值槽的占位值就是 `Value::Num(0.0)`（顶层 `runner.rs:1136` `vec![Value::Num(0.0); var_count]`；run.rs:944 / :1001 / :1148 的 `resize(…, Value::Num(0.0))` 同样填 0）。
3. 这段回显**没有 `error.is_none()` 守卫**（对比 run.rs:1172「执行成功才更新 workspace 绑定」是有的）。

于是：`[x,y,z]=f2file()` 的调用在输出数校验处失败（error=Some，stderr 有原文），`Unpack` 从未执行 → x/y/z 三个槽从未被 `store_var` 写 → 仍是占位 0 → 回显循环照样按 3 个槽各打一行 `name = 0`。

### 2.2 已排除（含证据）——下一轮不必重查

> team-leader 2026-12-07 11:03 要求：这条结论必须单列成「已排除（含证据）」，避免接手的人重新怀疑一遍 `ops/stack.rs`。

**已排除 ①：`Instr::EmitVar` / `EmitStackTop` 是死路径，不是元凶。**
证据：对 `third_party/runmat` 全树（3,272 个 `.rs`）执行 `findstr /s /n /c:"EmitVar"`，只有 6 处命中——
`bytecode/instr.rs:386`（枚举定义）、`instr.rs:579`（stack_effect）、`call/builtins.rs:1129`（slot remap 的只读匹配）、`interpreter/dispatch/mod.rs:414`（分派分支）、`interpreter/runner.rs:964`（只读匹配）、`workspace/emit.rs:306`（只读匹配）。
`EmitStackTop` 同样 5 处，全是定义/effect/dispatch/remap/只读匹配。
**全树没有任何一处构造这两个指令** ⇒ `ops/stack.rs:38-50` 的 `emit_var`、`:25-36` 的 `emit_stack_top` 永远不会被执行，与本次假回显无关。

**已排除 ②：`record_value_output` 只是格式化器，无判断逻辑。**
全树 5 个调用点：`run.rs:1341`、`run.rs:1348`（元凶）、`builtins.rs:732`、`ops/stack.rs:33/47`（死路径）。

**已排除 ③：`runmat-vm` 侧赋值标记不是元凶（它是解药）。**
`ops/stack.rs:109-137 store_var` → `mark_workspace_assigned(index)` → `runtime/workspace.rs:519-535` 记入 `assigned_ids_this_execution`，随 guard drop 发布。这段逻辑本身没问题，问题在回显侧没读它。

**已排除 ④：`runner.rs:345-349` 的 `unwrap_or(Value::Num(0.0))`。**
那是 callee `fixed_outputs` 填充，不写 caller 顶层槽（上一轮 REPL 定性页已排除，本轮复核仍成立）。

### 2.2.1 缺陷面比"多输出"更宽（真二进制实测，同一处循环）

| 失败形态（`target/debug/tensorlab.exe` 598A62A1，stdin 喂入） | 改动前 stdout | MATLAB 期望 |
|---|---|---|
| `[x,y,z] = f2file()`（`f2file` 声明 2 输出） | `x = 0` / `y = 0` / `z = 0` | 一行不打 |
| `y = error('boom')`（**单赋值**） | `y = 0` | 一行不打 |
| `[c,d] = nofile_fn_abc()`（未定义函数，多赋值） | `c = 0` / `d = 0` | 一行不打 |
| `error('boom')`（纯表达式） | 无回显（本来就对） | 一行不打 |
| `undefined_fn_xyz()`（纯表达式） | 无回显（本来就对） | 一行不打 |

⇒ 缺陷面是「**任何失败且带赋值的语句**」，不只是多输出；但产生点只有一处（`run.rs` 的回显循环），修一处即全覆盖。纯表达式失败不触发，说明该循环之外没有第二条假回显路径。

### 2.3 反证：0 是显示层假值，不是状态

失败后单独输入 `x` → `Error: undefined variable 'x'`（未赋值槽由 `initially_unassigned_slots` 机制拦住），说明槽值没被"污染成 0"，只是回显把占位值当值打了。

---

## 3. 落地的修法（B：失败时按槽过滤；已写就，未编译）

共同前提：`error.is_some()` 时**按槽判断"这次执行到底赋值了没有"**，而不是按源文本。

runmat-vm 已经在维护这套事实：`runtime/workspace.rs` 的 `assigned_ids_this_execution`，随 `WorkspaceStateGuard` 在 drop 时发布（`workspace.rs:159-188`，`publish_on_drop=true`），可通过 `runmat_vm::take_updated_workspace_assigned_report()`（`lib.rs:42` 已导出）拿到 `report.ids: HashSet<usize>`。REPL/脚本路径在 `run.rs:788-789` 已 `push_pending_workspace(...)` ⇒ 顶层帧 `publish_on_drop=true`；**执行出错时 guard 照样 drop 发布**（Rust 语义）。

实际改动（3 处，全在 `runmat-core/src/session/run.rs`；逐行 diff 见 `docs/review/2026-12-07-no-fake-echo-r5-patch.diff`）：

1. `run.rs:790-794`（执行前）：`let _ = runmat_vm::take_updated_workspace_assigned_report();` —— 清掉上一次执行残留的报告；这样"编译期就失败、根本没发布"时得到空集 ⇒ 一律不回显（保守方向）。
2. `run.rs:1326-1340`（回显块之前）：
   ```rust
   let failed_execution_assigned_ids: Option<HashSet<usize>> = if error.is_some() {
       Some(runmat_vm::take_updated_workspace_assigned_report()
           .map(|report| report.ids).unwrap_or_default())
   } else { None };
   ```
3. `run.rs:1365-1370`（回显循环内）：`if let Some(assigned_ids) = … { if !assigned_ids.contains(&var_id) { continue; } }`

效果对照三条验收口径：
- 口径 1：`[x,y,z]=f2file()` 失败 → ids 不含 x/y/z → **一行都不打**；
- 口径 2：`x = 1` + `y = error('boom')` → ids 含 x → 仍打 `x = 1`，不打 `y = …`；
- 口径 3：成功用例 → `error.is_none()` → `failed_execution_assigned_ids == None` → 回显逻辑与改动前**逐字等价**，零回归。

### 修法 A（保留为回退方案）
只给回显块条件加 `error.is_none() &&`。1 行，必解口径 1；代价：多语句/脚本中途失败时，失败前已合法执行的 `x = 1` 也不再回显（不满足口径 2）。仅当 B 在联调中发现 JIT/native 路径 report 不发布而误伤成功回显时退回 A。

### 说明
- 改动点在 `third_party/runmat/runmat-core`（内核 embedding 层），按团队通则属内核域；**team-leader 2026-12-07 11:03 特批本任务为唯一例外**（理由：`run.rs` 是会话/回显语义、改动小、影响面已排除干净），条件为：diff 同步 numeric + `PATCHES.md` 记 P7（已办）。
- **不碰** `apps/tl-cli`（退出码语义归 `TL-L8-REPL-EXIT`）；**不碰** `emit.rs` 的静态收集；**不碰**用例与 runner；`runmat-vm` 一行未改。
- 回归用例：**canary 落在 `crates/tl-kernel/tests/no_fake_echo_semantics.rs`（6 例）**，因为 `runmat-core` 非 TensorLab 工作区成员（根 `Cargo.toml` `members` 只列 `crates/*`/`apps/*`/`tools/xtask`），其 manifest 是发布态、依赖走 registry + 根 `[patch.crates-io]` ⇒ 写在该 crate 内的测试**不可执行**（曾写 5 例到 `runmat-core/tests/semicolon_suppression.rs`，已恢复原状；另写 6 例到 `crates/tl-interpreter/tests/no_fake_echo.rs`，3 红已删除，日志留 `.tmp\p7\test_no_fake_echo.log`）。`tl-kernel` 是唯一允许 `use runmat_core` 的工作区成员，测试直接调 `runmat_core::execute_text_request_for_testing` 断言 **`SessionExecutionResult.value`**（源自 `ExecutionOutcome.flow` 的 `durable_workspace_value()`，即 `public_value` 公共取值口）：失败 ⇒ `None`（P7 之前是 `Some(Num(0.0))` 占位），成功 ⇒ `Some(Num(1))`，分号抑制 ⇒ `None`。**断言语义、不断言打印形态**（打印形态正是本轮在改的东西）。

---

## 4. 证据文件

- `F:\软件开发\TensorLab\.tmp\k44diag\nofakeech\repl_in_fail.txt` / `base_fail_out.txt` / `base_fail_err.txt`（失败基线）
- `F:\软件开发\TensorLab\.tmp\k44diag\nofakeech\repl_in_ok.txt` / `base_ok_out.txt` / `base_ok_err.txt`（成功基线）
- `F:\软件开发\TensorLab\.tmp\k44diag\nofakeech\repl_in_probe.txt` / `probe_out.txt` / `probe_err.txt`（§2.2.1 缺陷面探测）
- `F:\软件开发\TensorLab\.tmp\k44diag\f2file.m`（`function [a,b] = f2file()`）

---

## 5. 验证边界：TTY 路径**未验证**（team-leader 2026-12-07 11:27 口径）

本页与后续验收的全部探针都是 **stdio 全重定向**（`Start-Process -RedirectStandardInput/Output/Error`），端口为 pipe ⇒ `apps/tl-cli/src/main.rs:31` 的 `io::stdin().is_terminal()` 恒为 **false**，跑的是**非交互分支**。

据此，本报告的措辞强制如下（不得越级写"已验证"）：

| 主张 | 状态 | 依据 |
|---|---|---|
| 非交互（pipe/CI）下失败语句不再打占位 0 | **待编译实测**（补丁已写、未跑 cargo） | 编译窗口未发放 |
| 成功用例非交互下不误伤 | **待编译实测** | 同上 |
| 回显抑制在 TTY 交互下行为一致 | **未验证（待人工手敲）** | 只能靠三条合成：①无 TTY 差异的代码论证——回显发生在 `runmat-core` 会话层，`apps/tl-cli` 的 `interactive` 标志只在 `main.rs:437` 的退出码决策处使用（`main.rs:400-436` 循环体无该分支），**内核回显路径不读任何 TTY 状态**；②语义 canary（`cargo test -p tl-kernel --test no_fake_echo_semantics`）；③人工在真终端手敲一条失败行看 stdout |
| TTY 真控制台探针（`is_terminal()==true`） | **本机不可自动化** | 工具侧 PowerShell 全程重定向，无法伪造伪终端（PTY） |

⇒ 交付汇报里凡涉及 TTY 的句子，一律写成「**非交互分支已验证/待实测；TTY 交互分支未验证（欠真控制台探针与人工手敲）**」，不要写"TTY 行为不变"。

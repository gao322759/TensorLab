# TL-L5-VARS-PUBLISH-SIBLING-PATHS —— 「会话 workspace 变量发布」入口覆盖面（只读取证，不改代码）

## 结论摘要（一屏，2026-12-09 02:40 补写）

- **结论：GO（只读取证，0 行改码）**。问题定义：`vars` 的唯一数据源是 `RunMatSession.workspace_values`（写）＋ `workspace_snapshot()`（读），所以"覆盖面"等价于"哪些代码段会写 `workspace_values`、各段在失败路径上是否写"。
- **账**：入口 **12** 个；发布写入段 **2** 段（①`run.rs:388→:445 execute_internal`，含成功 `:1192-1300` / 失败 `:1308-1347` 两半；②`workspace.rs:73 import_workspace_state`）。**实测已证覆盖 3**（CLI REPL 顶层语句 / CLI REPL 内 m 级 `run()` 嵌套 / MCP `eval`）；**代码级同段、未实测 2**（CLI `run` 子命令无 `vars` 出口；宿主 API 五入口）；**另一段不受影响 3**（snapshot / restore / clear）；**漏 0 个发布段入口**。
- **`restore` 是透传：上游缺什么它就恢复什么 ⇒ 不得当"已修"证据。** 这是"看起来覆盖了、其实什么都没验"的典型，写在这里是为了防止后人把它算进战果。
- **`lowering` 期失败不属于本单成果**：两 exe 逐字节相同（stdout `A94CEF7CC3AC68C685C7FD4CA01987BAD64BE95A835C2FC29D623AB6D8F350E4`），`vars` 均空 ⇒ 归 `TL-L4-UNDEFINED-NAME-LOWERING-TIMING`，不计入本单覆盖。
- **锚的口径**：`C6BAF980`（12-08 22:06）/`EEB97CF9` 作**改前对照**，`C5CCBC18`/`7D776713`（12-09 01:10/01:11）作**被测物**；四颗三元组见 §0.1。「复现用哪颗 exe」与「判定用哪颗 exe」是两件事。
- **未验证 5 条**（见 §6）：CLI `run` 子命令（无 `vars` 出口）/ 宿主 API 五入口 / snapshot→失败 run→restore 端到端 / 桌面变量面板 / JIT 路径（`run.rs:1181` `!used_jit` 过滤）。
- **板面失真：本单未在看板体现。** `claim_task` 被系统拒绝（已有 `TL-L5-FORMAT-COMPACT-LOOSE` 在跑），看板上仍显示 `pending/unclaimed`；**本报告文件是这单存在的唯一凭证**（详见 §0）。

## 0 板面状态与取证时点（先声明失真，避免后人误读）

| 项 | 事实 |
|---|---|
| 取证时点 | **2026-12-09 02:26–02:45 (+08:00)** |
| 当时的 tree 状态 | numeric-core-lead 的 instrumented cargo build **正在跑**（cargo PID 3132 @01:38:56、rustc PID 2172 @01:41:56）。本单**全程只读**：未起 cargo、未改任何源码、未对 `target\debug\` 取指纹，被测物一律用 `target\artifacts\` 冻结副本 |
| 板面失真 ① | `TL-L5-FORMAT-COMPACT-LOOSE` 实际在**等构建窗口**，板面记为 `in_progress`（系统不允许回退状态） |
| 板面失真 ② | **本单**实际已由 runtime-lead 开始只读取证，但 `claim_task` 被系统拒绝：`You already have an active task #TL-L5-FORMAT-COMPACT-LOOSE; complete it before claiming another.` ⇒ 看板上仍显示 `pending/unclaimed`。**本报告文件是这单存在的唯一凭证** |

## 0.1 被测物锚（三元组，全部为 `target\artifacts\` 冻结件）

| 角色 | 文件 | bytes | mtime | sha256 |
|---|---|---|---|---|
| 改前 CLI | `tensorlab-v2final-C6BAF980-20261208-220605.exe` | 180,750,848 | 2026-12-08 22:06:05 | `C6BAF9809B468271FF43868B8CEC6C66D0B9D068C38F516868F33F310CCDDAAD` |
| 改前 MCP | `tl-mcp-server-v2final-EEB97CF9-20261208-220607.exe` | 180,544,000 | 2026-12-08 22:06:07 | `EEB97CF958C5CA8C029B1DD644BE18F2DFC2FD3F43C6A84019609AD7F7D187BE` |
| **修后 CLI** | `tensorlab-failedvars4-C5CCBC18-20261209-011151.exe` | 180,763,136 | 2026-12-09 01:10:15 | `C5CCBC18B0371D5D2CE92954580BA6234D35F992546BE832C07983697AB4D46E` |
| **修后 MCP** | `tl-mcp-server-failedvars4-7D776713-20261209-011151.exe` | 180,558,336 | 2026-12-09 01:11:06 | `7D776713393B2997501893C79876ABB10261101AF826435F5991C43F9663C319` |

**为什么没有只用 Leader 指定的 `C6BAF980`（事实更正，不是抗命）**：`C6BAF980` 构建于 2026-12-08 22:06，**早于** `TL-L5-FAILED-RUN-VARS-BINDING` 的修复构建（2026-12-09 01:10/01:11）。本单要回答的是「**本次修复**是否覆盖其它入口」，用修复前的 exe 只能证明旧病在，无法证明覆盖关系。处置：`C6BAF980`/`EEB97CF9` 作**改前对照**，`C5CCBC18`/`7D776713` 作**被测物**，两侧同一序列、同一 exe 内不看时间戳。四个锚的三元组全部写死在上表，可复现。

## 1 交付物

- 本报告 `REPORT.md`
- 原始输出（字节保全）：`CLIREPL_{pre,post}_{siblings,rt}.{stdout,stderr}.bin`、`MCPRAW_{pre_rt_eeb9,post_rt_7d77}.{stdout,stderr}.bin`，及同名 `.txt`（CR/LF 标记的可读转写）
- 用例：`s1_assign_then_error.m`（lowering 失败）、`s3_runtime_error_after_assign.m`（运行期失败，赋值发生在错误前）、`s2_inner_assign_then_error.m`、`s4_inner_runtime_error.m`
- 输入序列：`seq_cli_siblings.txt`、`seq_cli_runtime.txt`、`seq_mcp_runtime.txt`
- 探针脚本（复制自 FAILED-RUN-VARS 单，未改）：`repl_vars_probe.ps1`、`capture_mcp_raw.ps1`
- `MANIFEST.tsv`（全部产物 bytes + sha256）

## 2 入口清单（本单核心答案）

`vars` 的**唯一数据源**是 `RunMatSession.workspace_values`（写）＋ `workspace_snapshot()`（读）。所以问题等价于：**哪些代码段会写 `workspace_values`，各自在失败路径上是否写。**

| # | 入口 | 代码路径（文件:行） | 是否同段 | 失败路径是否已修 | 证据 |
|---|---|---|---|---|---|
| 1 | CLI REPL 顶层语句（`x3 = 11` / 失败语句） | `runmat-core\src\session\run.rs:388 execute_request` → `:445 execute_internal` → 失败发布 `:1308-1347` | **同段** | **已修**（实测） | `CLIREPL_post_rt`：失败语句前已赋值的 `x3`/`y3` 保留；改前同序列亦保留（该格两侧一致，属既有正确行为） |
| 2 | CLI REPL 内 **m 级 `run()`**（嵌套执行） | VM builtin `runmat-vm\src\call\builtins.rs:806 interpret_dynamic_workspace_eval` → `:823` 取快照 → `:726 effects.replay()` 回写外层变量数组 → 外层 `execute_internal` 失败发布 `:1308-1347` | **同段**（值经 replay 回到外层，再由外层 own guard 的 report 发布） | **已修**（实测，见 §4） | `run('s3…')` 失败后 `vars`：改前 `[]` → 修后 `a3=5, b3=6`；`run('s4…')` 失败后 追加 `p3=3` |
| 3 | MCP `eval` | `apps\tl-mcp-server\src\main.rs:79` → `run_path()` `main.rs:160` → `tl-kernel\src\lib.rs:129 Engine::run_path` → `:222 session.execute_request` | **同段** | **已修**（实测，见 §4） | `MCPRAW_post_rt_7d77`：req3 = `[a3,b3]`、req5 = `[a3,b3,p3]`；改前 `MCPRAW_pre_rt_eeb9` 两条都是 `[]` |
| 4 | MCP `vars` 出口 | `main.rs:99-100` → `engine.variables()` → `tl-kernel\src\lib.rs:317` → `runmat-core\src\session\workspace.rs:88 workspace_snapshot` | 只读视图，**同一 store** | 不适用（只读，写侧修好后自动正确） | 同上 |
| 5 | REPL `vars` / `who` | 同上（`workspace_snapshot` / `get_variables` `workspace.rs:189`） | 只读视图 | 不适用 | 同上 |
| 6 | CLI `run <file>` 子命令 | `tl-commands` → `execute_request` | **同段**（代码级） | 同段即已修，但**无 `vars` 出口可观测** | **未验证**（缺：该子命令执行完即退出，没有读回变量的出口） |
| 7 | 宿主 API：`run` / `run_path` / `run_at` / `run_debugged` / `run_debugged_at` | `tl-kernel\src\lib.rs:113 / 129 / 150 / 180 / 193`，全部汇入 `:222 session.execute_request` | **同段**（代码级） | 同段即已修 | **未验证**（缺：需 Rust 侧进程或桌面端，当前构建窗口内不能编译测试） |
| 8 | 桌面变量面板 | `Engine::variables` `lib.rs:317` | 只读视图 | 不适用 | **未验证**（同上，未起桌面端） |
| 9 | **snapshot 导出** | `tl-kernel\src\lib.rs:370 Engine::snapshot_workspace` → `runmat-core\src\session\workspace.rs:44 export_workspace_state` | **另一段**：只读 `workspace_values` 后序列化 | 不受本次修复影响：**导出什么就恢复什么**，导出时缺的变量恢复后照样缺 | 代码分析（未起宿主进程，未实测） |
| 10 | **restore 导入** | `tl-kernel\src\lib.rs:379 Engine::restore_workspace` → `workspace.rs:73 import_workspace_state` | **另一段**：`clear_variables()` 后**无条件** `bind_workspace_slot` 每个名字，不存在"失败路径"概念 | 无旧病可修；但它是 #9 的下游，**继承**导出时的内容 | 代码分析（同上） |
| 11 | clear | `lib.rs:360 Engine::clear` → `workspace.rs:37 clear_variables` | 另一段（清空） | 不适用 | — |
| 12 | `ans` 回写 | `run.rs:1302 bind_workspace_slot("ans")` | 另一处写入点（成功分支） | 不适用 | 实测：修后 CLI 里裸表达式回显后 `ans` 出现在 `vars`，与 MATLAB 一致 |

**覆盖计数**：发布写入段共 **2 段**（`execute_internal` 的成功/失败分支 + `import_workspace_state` 的批量绑定），`execute_internal` 是**所有执行型入口的唯一漏斗**（#1–#7 全部汇入），因此本次修复天然覆盖 7 个执行型入口中的 **5 个已实测/同段**、**2 个仅代码级（#6 `run` 子命令、#7 宿主 API）未实测**；#9/#10 是**另一段**，不受修复影响也不引入新病。

## 3 代码证据（调用点行号 + 片段）

### 3.1 单次取用，失败也取（`run.rs:1176-1190`）

```rust
// L5 (TL-L5-FAILED-RUN-VARS-BINDING): take the VM's post-execution workspace state
// exactly once, whatever the outcome. `WorkspaceStateGuard::drop` publishes it on the
// failure path too, and its `assigned` set grows live on every store, so it also tells
// us which names were really written before the error aborted the script.
let vm_workspace_state = runmat_vm::take_updated_workspace_state();
let vm_workspace_state = (!used_jit).then_some(vm_workspace_state).flatten();
let workspace_assigned_report = if error.is_some() {
    runmat_vm::take_updated_workspace_assigned_report()
} else { None };
```

### 3.2 失败分支真正发布（`run.rs:1308-1340`，本次修复点）

```rust
} else if let Some(workspace_state) = vm_workspace_state.as_ref() {
    for (name, slot) in &workspace_state.names {
        if !workspace_state.assigned.contains(name.as_str()) { continue; }
        if *slot >= self.variable_array.len() { continue; }
        let value = self.variable_array[*slot].clone();
        self.bind_workspace_slot(name.clone(), *slot);
        self.workspace_values.insert(name.clone(), value);
    }
```

### 3.3 唯一写入口（`workspace.rs:24`）与唯一数据源

```rust
pub(crate) fn bind_workspace_slot(&mut self, name: String, slot: usize) {
    let key = self.workspace_binding_key(&name);
    self.workspace_bindings.insert(name, SessionWorkspaceBinding { key, slot });
}
```
读侧：`workspace_snapshot()`（`workspace.rs:88`）、`get_variables()`（`workspace.rs:189`）都只读 `workspace_values`；MCP/桌面/REPL 的 `vars` 全部落在这里。

### 3.4 嵌套执行的旁路（`builtins.rs:806-826`）

```rust
let _pending_workspace = crate::runtime::workspace::push_pending_workspace(names, assigned);
let outcome = interpret_with_vars(&bytecode, &mut target_vars, Some(&source_label)).await;
let updated_workspace = crate::runtime::workspace::take_updated_workspace_state();
let _ = crate::runtime::workspace::take_updated_workspace_assigned_report();  // ← 报告被丢弃
Ok((outcome, updated_workspace, DynamicThreadEffects::default()))
```
值经 `effects.replay()`（`builtins.rs:726`）写回外层变量数组，外层帧自己的 guard 再发布一次 —— 这就是「单层嵌套也能被修好」的机制。该报告丢弃仍是 `TL-L2-WORKSPACE-REPORT-MERGE-ON-NESTED` 登记的那条偏差（只影响 `removed_names`/`clear` 语义，**不影响本单测到的失败路径赋值发布**）。

### 3.5 另一段：导入（`workspace.rs:73-86`）

```rust
pub fn import_workspace_state(&mut self, bytes: &[u8]) -> Result<()> {
    let entries = runtime_import_workspace_state(bytes)?;
    self.clear_variables();
    for (index, (name, value)) in entries.into_iter().enumerate() {
        self.bind_workspace_slot(name.clone(), index);
        self.variable_array.push(value.clone());
        self.workspace_values.insert(name, value);
    }
    ...
}
```
无失败路径概念、无 `assigned` 过滤 ⇒ 本单无旧病可修；它对上游 `workspace_values` 是**透传**。

## 4 实测证据（同序列、双侧对照）

### 4.1 运行期失败（赋值发生在错误之前）—— 修复生效

用例 `s3_runtime_error_after_assign.m`：`a3 = 5; b3 = 6; c3 = [1 2] * [1 2];`（`Inner matrix dimensions must agree`，属**运行期**错误，a3/b3 已先执行）
用例 `s4_inner_runtime_error.m`：`p3 = 3; q3 = [1 2] * [1 2];`

| 观测点 | 改前 `C6BAF980` | 修后 `C5CCBC18` |
|---|---|---|
| `run('s3…')` 失败后 `vars` | `No variables in the workspace.` | `a3` 1x1 / `b3` 1x1 |
| `a3` / `b3` / `c3` 三查 | 三个都 `undefined variable` | `a3 = 5`、`b3 = 6`、`c3` 仍 undefined |
| `run('s4…')` 失败后 `vars` | `No variables in the workspace.` | `a3` / `ans` / `b3` / `p3` |
| 失败行计数（stderr 末行） | `8 REPL line(s) failed` | `5 REPL line(s) failed` |
| stdout sha256 | `78EF85475C478B13C0556CE97588FEE3BF8E1F7DC4BB6FAB6E4F89AEB3F8CF1D` | `3D8C1BEA174A560FDFEDF7DFB92C7E33CD76E614A79F5C33D0A3114B4958457B` |

结论：**赋值在错误前、错误在运行期**的情形，修后已发布，且未发布的 `c3`/`q3` 正确地保持不存在（不是"把编译期全量表都塞进来"）。

MCP 同序列（`seq_mcp_runtime.txt`，`eval` + `vars`）：

| 观测点 | 改前 `EEB97CF9` | 修后 `7D776713` |
|---|---|---|
| `eval run('s3…')` 后 `vars` | `[]` | `[a3=5, b3=6]` |
| `eval run('s4…')` 后 `vars` | `[]` | `[a3=5, b3=6, p3=3]` |
| 三条 REPL 级 `eval` 后 `vars` | `[x3=11, y3=12]` | `[a3,b3,p3,x3=11,y3=12]` |
| stdout sha256 | `2B0F667A1E0E1AE6454C5E508994DAFD9F219E7CB46F4A5CE170DB71C11BFFA5` | 见 `MANIFEST.tsv` |

## 5 关键区分：**lowering 失败 ≠ 本单修的发布路径**

同法用 `s1_assign_then_error.m`（`a=5; b=6; c = a * missing_q;`）实测：

- stderr 原文：`Error (line 1): run: lowering error: undefined variable 'missing_q'`
- 改前 `C6BAF980`：`vars` = `No variables in the workspace.`
- 修后 `C5CCBC18`：`vars` = `No variables in the workspace.` —— **两侧一字不差，stdout sha256 均为 `A94CEF7CC3AC68C685C7FD4CA01987BAD64BE95A835C2FC29D623AB6D8F350E4`**

原因：TL 先做**整程序 lowering**，未定义变量在 lowering 期就失败 ⇒ 任何语句都没执行 ⇒ `assigned` 为空 ⇒ 发布循环无事可做。MATLAB 是逐语句执行，`a`/`b` 会被留下（既有真值见 `docs\review\2026-12-08-failed-run-vars-binding\REPORT.md` 的 v02 格：`a=5`/`b=6` 留、`c` ABSENT）。

**归属**：这不是发布段的漏洞，是 lowering 时序差异，已作为 **`TL-L4-UNDEFINED-NAME-LOWERING-TIMING`** 登记（属 L4，不归本单修，也不得写成本次修复的成果）。

## 6 未验证清单（写清缺什么）

1. **CLI `run <file>` 子命令**：执行完即进程退出，没有 `vars` 出口 ⇒ 无观测面。缺：需要给该子命令加读数出口，或改用 REPL（已覆盖）。
2. **宿主 API（`run`/`run_path`/`run_at`/`run_debugged*`）**：需 Rust 侧进程或桌面端驱动。缺：构建窗口被 numeric 占用，且本单不改代码、不能编译新测试。
3. **snapshot → 失败 run → restore 的端到端**：需宿主进程调 `snapshot_workspace`/`restore_workspace`。缺：同上。当前只能给代码级判断（透传，不引入也不修复）。
4. **桌面变量面板**：同 #2。
5. 本报告未测 JIT 路径（`if !used_jit` 过滤）：`run.rs:1181` 在 JIT 成功路径上把状态置 `None`，失败路径是否恒为 `!used_jit` **未验证**。缺：需要一条走 JIT 的失败脚本作为用例。

## 7 风险与阻塞

- **板面失真**：本单未在板上持有（系统拒绝认领）。若 Leader 不在最终报告里注明，事后会被读成"这单没开工"。本目录下的文件是唯一凭证。
- **`C6BAF980` 当被测物会得到相反结论**：它是修复前构建，用它测「是否已修」会把已修入口判成未修。已在 §0.1 说明并改用修后锚。
- **`ans` 的连带变化**：修后失败 run 之后，后续裸表达式回显会让 `ans` 出现在 `vars`（`run.rs:1302` 既有行为）。实测与 MATLAB 一致，不是本单引入的偏差，但**看板上不要再把它当新问题**。
- **嵌套执行报告丢弃**（`builtins.rs:824`）：仍是 `TL-L2-WORKSPACE-REPORT-MERGE-ON-NESTED` 的已登记偏差；本单实测表明它**不影响**失败路径的赋值发布，只影响 `removed_names`/`clear` 语义。

## 8 结论

**GO（本单为只读取证，结论即交付物）**

- **入口总数 12 个**（§2 表）：执行型 7 个、只读视图 3 个、批量导入/导出/清空 3 个（其中 clear 与导入同属"另一段"）。
- **发布写入段只有 2 段**：`execute_internal`（成功 `run.rs:1192-1300` / 失败 `run.rs:1308-1347`）与 `import_workspace_state`（`workspace.rs:73`）。**7 个执行型入口全部汇入前者** ⇒ 本次修复对它们**同段生效**。
- **实测已证覆盖 3 个**：CLI REPL 顶层语句、CLI REPL 内 m 级 `run()` 嵌套、MCP `eval`（改前 `[]` → 修后 `[a3=5,b3=6]` / `[a3,b3,p3]`）。
- **代码级同段、未实测 2 个**：CLI `run` 子命令、宿主 API 五入口。**不得**写成"已验证"。
- **另一段、不受影响 3 个**：snapshot / restore / clear。其中 restore 是**透传**——上游缺什么，它就恢复缺什么，**不能拿它当"已修"的证据**。
- **漏 0 个发布段入口；但有 1 个非同源缺口被本次实测暴露并复现**：lowering 期失败（整脚本未执行）下 `a`/`b` 不发布，两 exe 逐字节相同 ⇒ 归属 `TL-L4-UNDEFINED-NAME-LOWERING-TIMING`，**不是本单可修、也不是本次修复的成果**。

**换单续接说明**：本单未持有看板任务（见 §0），产物在 `docs\review\2026-12-09-vars-publish-siblings\`；若后续要继续，从 §6 未验证清单第 1–5 条接，无需重跑现有证据。

---

## §9 十二个入口逐个落位（2026-12-09 04:35 追加；含对 §8 一处计数的更正）

### 9.0 口径声明（**引用本单入口数时必须带口径词**，2026-12-09 04:38 定死）

- **主口径 = 规则 B（可调用入口点）= 16**。理由：可调用点才是「用户可能触发、可能失效」的单位。
- **辅助视图 = 规则 A（逻辑入口，宿主 API 五入口合并为 1）= 12**。
- **引用纪律**：必须写成「**逻辑入口口径 12 / 可调用口径 16**」，**不许单独出现一个裸数字**（117/107 那次打架就是裸数字造成的）。详见 §9.6 的两种规则与差集。

### 9.1 先更正 §8 的计数写法（原句不改，此处更正）

§8 写的分法是「**执行型 7 个、只读视图 3 个、批量导入/导出/清空 3 个**」——**7+3+3=13≠12**，这是我把 #4（MCP `vars` 出口）、#5（REPL `vars`/`who`）误算进了「执行型」。正确分法：

| 类别 | 个数 | 入口编号 |
|---|---|---|
| 执行型（汇入段① `execute_internal`） | **5** | #1 #2 #3 #6 #7 |
| 只读视图（不写 `workspace_values`） | **3** | #4 #5 #8 |
| 段② 导入 / 导出 / 清空（「另一段」） | **3** | #9 #10 #11 |
| 独立写入点（成功分支写 `ans`） | **1** | #12 |
| 合计 | **12** | — |

### 9.2 「漏」的判据（先写死，再谈结论）

> **漏 = 某入口在其失败路径上「需要发布 workspace 变量绑定」而实际未发布。**
> 反之，以下三种都**不构成漏**：(a) 该入口根本不写 `workspace_values`（只读视图 / 清空）；(b) 该入口的写入没有「失败路径」这个概念（`restore` 是无条件批量绑定）；(c) 该入口在失败路径上**不需要**产生该绑定（`ans` 语义上只在成功求值时产生，MATLAB 失败时同样不产生 `ans`）。
> 「未实测」**不等于**「漏」，也**不等于**「已修」；它是独立的第三态。

### 9.3 十二行落位表

| # | 入口 | 所属写入段 | 是否实测 | 实测方式 / 依据 | 结论 |
|---|---|---|---|---|---|
| 1 | CLI REPL 顶层语句 | **段①** `execute_internal`（失败发布 `run.rs:1308-1347`） | **实测** | `CLIREPL_post_rt` 真进程：失败语句前已赋值的 `x3`/`y3` 保留 | **已覆盖**（同段生效） |
| 2 | CLI REPL 内 m 级 `run()` 嵌套 | **段①**（值经 `builtins.rs:726 effects.replay()` 回外层，由外层 guard 发布） | **实测** | `run('s3…')` 失败后 `vars`：改前 `[]` → 修后 `a3=5,b3=6`；`s4` 追加 `p3=3` | **已覆盖** |
| 3 | MCP `eval` | **段①**（`main.rs:160 → lib.rs:129 → lib.rs:222`） | **实测** | `MCPRAW_post_rt_7d77`：req3 `[a3,b3]`、req5 `[a3,b3,p3]`；改前 `[]` | **已覆盖** |
| 4 | MCP `vars` 出口 | 只读（`lib.rs:317 → workspace.rs:88 workspace_snapshot`） | 同 #3 一并观测 | 与 #3 同一序列返回 | 写侧修好即正确；**不构成漏**（判据 a） |
| 5 | REPL `vars` / `who` | 只读（`workspace.rs:189 get_variables`） | 随 #1 观测 | 随 #1 | 同上 |
| 6 | CLI `run <file>` 子命令 | **段①**（`tl-commands → execute_request`） | **未实测** | 该子命令执行完即退出，**无 `vars` 出口可观测** | 代码级同段；**第三态「未验证」**，不得写已验证、也不得写漏 |
| 7 | 宿主 API 五入口（`run`/`run_path`/`run_at`/`run_debugged`/`run_debugged_at`） | **段①**（`lib.rs:113/129/150/180/193 → :222`） | **未实测** | 需 Rust 侧进程或桌面端；构建窗口内不能编测试 | 代码级同段；**第三态「未验证」** |
| 8 | 桌面变量面板 | 只读（`Engine::variables lib.rs:317`） | 未实测 | 未起桌面端 | 不构成漏（判据 a） |
| 9 | snapshot 导出 | **段②**（`lib.rs:370 → workspace.rs:44 export_workspace_state`） | 代码分析 | 只读后序列化：**导出什么就恢复什么** | 无失败路径概念；不构成漏（判据 b） |
| 10 | restore 导入 | **段②**（`lib.rs:379 → workspace.rs:73 import_workspace_state`，`clear` 后**无条件** `bind_workspace_slot`） | 代码分析 | 同上 | **透传**：#9 的下游，上游缺什么它就恢复缺什么 ⇒ **不得当「已修」证据**；不构成漏（判据 b） |
| 11 | clear | 清空段（`lib.rs:360 → workspace.rs:37 clear_variables`） | — | 清空即无变量可发布 | 不构成漏（判据 a） |
| 12 | `ans` 回写 | **独立写入点**：`run.rs:1302 bind_workspace_slot("ans")`（成功分支） | 实测 | 修后 CLI 裸表达式回显后 `ans` 出现在 `vars`，与 MATLAB 一致 | 不在段① guard 内，但**不需要**在失败路径写 `ans`（判据 c） |

### 9.4 结论（按 9.2 判据）

- **12 个入口全部落位**：5（段①）+ 3（只读）+ 3（段②/清空）+ 1（独立写入点）= 12，无剩余、无未归属。
- **漏 = 0**，但含义必须按 9.2 读：**不是「12 个都验过」，而是「按三态分法后，没有任何入口出现『需要发布却未发布』」**。
- **三态分布**：**已实测覆盖 3**（#1 #2 #3）/ **同段但未实测 2**（#6 #7）/ **不适用或只读 7**（#4 #5 #8 #9 #10 #11 #12）。**「不适用」不是「通过」。**

### 9.5 对 FORMAT 修复后输出行为的影响（Leader 第 3 问；**本条按 Leader 04:36 收窄，原标题结论「无影响」不得单独引用**）

**分两件事，不许合并：**

1. **变量发布面 → 无影响（成立）**：本单涉及的全部路径写的是 `RunMatSession.workspace_values`（内存态），出口是 `workspace_snapshot()` / `get_variables()`，**不写 stdout 字节流**；FORMAT 改的是 `console.rs record_value_output` 对 stdout 的空行组装与 `display.rs` 的间距轴状态。故**发布面**与 FORMAT 正交。

2. **`ans` 回显面 → 受裁决项 ③ 影响，归 FINAL-REGATE 段 B（不是「无影响」，也不是「缺依赖」）**：`ans` 不只被赋值（`run.rs:1302`），**非分号结尾的表达式还会把 `ans` 回显成 stdout**——本单 42 格里的实证：`s01_scalar` 的 stdout 就是 `0A 61 6E 73 20 3D 20 32 0A 0A` = `\nans = 2\n\n`。**这条回显字节正是 FORMAT 修的路径**（标量回显形态 / 间距 / 换行），因此：
   - 该格的字节会**随裁决项 ③ 的结果而变**（③ 决定标量回显是块式还是行内）；
   - 它**不是**「MCP 二进制未重建 ⇒ 未验证（缺依赖）」——那个理由只适用于 `vars` 的 MCP 出口读数；
   - 正确定性：**「`ans` 回显字节受 ③ 影响 · 归段 B」**。

**给 FINAL-REGATE 段 B 的分组建议（修订版）**：
- 本单（变量发布）归「**变量发布面 / 不写 stdout**」组 —— 这一条可以判「与 FORMAT 无关」；
- **单列一格**：「`ans` 回显字节」归「**受 ③ 影响**」组，**等 ③ 裁完再审**，不得在此之前判绿或判红。

### 9.6 「入口 12」是**计数规则相关**的：把宿主 API 拆开后是 **16**（2026-12-09 04:36 追加，回答「12 与 8/12 的差」）

Leader 04:33 点破了根因：我 §2 把「宿主 API 五入口」压成了**一行**（#7），于是同一批对象在两种计数规则下会给出不同总数。两种规则都摆出来，**不留未归属**：

**规则 A（一行 = 一个逻辑入口，宿主 API 合并）**：5（段①：#1 #2 #3 #6 #7）+ 3（只读：#4 #5 #8）+ 3（段②/清空：#9 #10 #11）+ 1（独立写入点：#12）= **12** ✓（§9.3 的表就是这一版）

**规则 B（一行 = 一个可调用入口点，宿主 API 拆开）**：**16** = 9（段①：实测 3 + CLI`run <file>` 1 + 宿主 API **5**）+ 3（只读）+ 3（段②/清空）+ 1（`ans` 回写）

**规则 B 的九行段①明细（宿主 API 逐个列名）**

| # | 入口 | 代码路径 | 实测 | 结论 |
|---|---|---|---|---|
| 1 | CLI REPL 顶层语句 | `run.rs:388 → :445 → :1308-1347` | **实测** | 已覆盖 |
| 2 | CLI REPL 内 m 级 `run()` | `builtins.rs:806/823/726` + 外层 guard | **实测** | 已覆盖 |
| 3 | MCP `eval` | `tl-mcp-server\src\main.rs:160 → lib.rs:129 → :222` | **实测** | 已覆盖 |
| 6 | CLI `run <file>` 子命令 | `tl-commands → execute_request` | 未实测（无 `vars` 出口） | 同段·第三态 |
| 7a | 宿主 API `Engine::run` | `tl-kernel\src\lib.rs:113` → `:222` | 未实测 | 同段·第三态 |
| 7b | 宿主 API `Engine::run_path` | `tl-kernel\src\lib.rs:129` → `:222` | 未实测 | 同段·第三态 |
| 7c | 宿主 API `Engine::run_at` | `tl-kernel\src\lib.rs:150` → `:222` | 未实测 | 同段·第三态 |
| 7d | 宿主 API `Engine::run_debugged` | `tl-kernel\src\lib.rs:180` → `:222` | 未实测 | 同段·第三态 |
| 7e | 宿主 API `Engine::run_debugged_at` | `tl-kernel\src\lib.rs:193` → `:222` | 未实测 | 同段·第三态 |

其余 7 行同 §9.3 的 #4 #5 #8（只读）与 #9 #10 #11（段②/清空）与 #12（`ans`）。**规则 B 下 9+3+3+1 = 16，同样无剩余。**

**Leader 给的 `3+1+5+3=12` 与规则 B 的 16 差 4 个**，差的正是**只读视图 3 个（#4 MCP `vars` 出口、#5 REPL `vars`/`who`、#8 桌面变量面板）+ `ans` 回写 1 个**——它们在 Leader 的分法里没被计入「入口」，但在「谁会写/谁在读 `workspace_values`」这个口径下是必须落位的对象。**这里没有靠改计数把账凑平：两套规则各自闭合，差集已点名。**

**对「漏 0」强度的影响（按 §9.2 判据）**：两套规则下结论一致——**无任何入口出现「需要发布却未发布」**；但**强度必须限定**为：
- **规则 B 下的 9 个段①入口中，只有 3 个实测过**（#1 #2 #3），**6 个是代码级同段**（#6 + 5 个宿主 API）——「同段」是**代码阅读结论**，不是行为验证；
- 只读 3 个 + 段② 3 个 + `ans` 1 个 = **7 个记「不适用 · 非漏」**，**不是「通过」**；
- 因此准确表述是：**「按 9.2 判据，漏 = 0；其中行为级已验证 3 个、代码级同段 6 个、不适用 7 个」**。任何把它压缩成「12 个入口全部覆盖」的写法都是假绿。

---

## §10 版本表（自本版起，报告内自带；同名覆盖时账仍在文件里）

| 版本 | 时间 | bytes | 口径B 行数 | sha256 | 一句话 |
|---|---|---|---|---|---|
| v1 | 2026-12-09 02:0x | **16,372** | 未记 | **未留 · 不可补**（同名覆盖所致，不得用推断补齐） | 初版：结论 + §0–§8 全部取证 |
| v2 | 2026-12-09 02:40 | **18,367** | 194 | `0350A9607C9414E1CA5F6600A0AA5DBA59EC63BE35E77D22612BEF6761401E76` | 追加「结论摘要（一屏）」与 §0 板面失真声明 |
| v3 | 2026-12-09 04:36 | **28,225** | **288** | `7E0C751C3C663A7D95CFC4F0E39F7A935C47F67819D9DBEF7E72139B0E892868` | 追加 §9（十二入口落位表 + 「漏」判据 + 对 FORMAT 的影响）+ §9.6（计数规则 A=12 / B=16 与差集点名）+ 本版本表；更正 §8「7+3+3」计数写法 |

**规矩（自本版起执行）**：本文件每次改写**前**，先在 §10 补上「当前版本那一行」（时间 / bytes / sha256 / 一句话），再改正文；这样即使被同名覆盖，旧版的账仍在文件里。

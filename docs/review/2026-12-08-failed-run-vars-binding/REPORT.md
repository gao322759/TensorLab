# TL-L5-FAILED-RUN-VARS-BINDING · run 失败后会话未发布变量名绑定（MCP `vars` 返回 `[]`）

- 取证时间：2026-12-08 23:34–23:52；编译与修后验收：2026-12-08 23:52–2026-12-09 01:15（+08:00）
- 取证目录：`docs\review\2026-12-08-failed-run-vars-binding\`（117 文件；除本报告外 116 件 / 217,718 B —— 本报告自身的字节数与 sha256 记在结单 note，不写入正文以免自指不一致）
- 改码文件：`third_party\runmat\runmat-core\src\session\run.rs`（**1 个文件**，语义改动 2 处 + 取用重构 1 处）
- 本次验收所用 exe（**`target\artifacts\` 冻结副本**，全程不碰 `target\debug\`）：

| 角色 | 文件 | 字节 | mtime | sha256 |
|---|---|---|---|---|
| **修后 CLI（本单交付锚）** | `tensorlab-failedvars4-C5CCBC18-20261209-011151.exe` | 180,763,136 | 2026-12-09 01:10:15 | `C5CCBC18B0371D5D2CE92954580BA6234D35F992546BE832C07983697AB4D46E` |
| **修后 MCP（本单交付锚）** | `tl-mcp-server-failedvars4-7D776713-20261209-011151.exe` | 180,558,336 | 2026-12-09 01:11:06 | `7D776713393B2997501893C79876ABB10261101AF826435F5991C43F9663C319` |
| 中间构建（只用于定位 ans 归属，已被上面两枚取代） | `tensorlab-failedvars3-CDE8B40A-…exe` / `tl-mcp-server-failedvars3-D734B926-…exe` | 180,768,256 / 180,563,968 | 00:28:50 / 00:27:32 | `CDE8B40A…E040CD` / `D734B926…121CEF` |
| 修前 CLI 现役锚 | `tensorlab-v2final-C6BAF980-20261208-220605.exe` | 180,750,848 | 22:06:05 | `C6BAF9809B468271FF43868B8CEC6C66D0B9D068C38F516868F33F310CCDDAAD` |
| 修前 CLI 任务书基线锚 | `tensorlab-index-overrun-2a1078ce-20261208-195823.exe` | 180,771,328 | 19:58:23 | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| 修前 MCP 现役锚 | `tl-mcp-server-v2final-EEB97CF9-20261208-220607.exe` | 180,544,000 | 22:06:07 | `EEB97CF958C5CA8C029B1DD644BE18F2DFC2FD3F43C6A84019609AD7F7D187BE` |
| 修前 MCP 同批旧锚 | `tl-mcp-server-index-overrun-4338ff18-20261208-200214.exe` | 180,564,480 | 20:02:14 | `4338FF183F98D864683BBC76F0543F8D5FC4752E58735071397428CB7A2A1040` |

构建（两次都按窗口规矩：`-j 1`、不动 `CARGO_PROFILE_*_DEBUG/_STRIP/_LTO`、detached、`done.txt` 写 `EXIT=`）：
`done_fix4.txt` = `EXIT_BUILD=0` / `build_fix4.log` 末行 `Finished dev profile [unoptimized + debuginfo] target(s) in 6m 52s`。

---

## §0 任务书前提核对

| # | 任务书说法 | 核对结果 |
|---|---|---|
| 1 | 「值已正确（Echo 为 `x = 1`），即值数组已同步、名字绑定未同步」 | **值侧成立、观测路径不成立**。值确实写回了 `variable_array`（§3.2），但在本基线**没有任何公开出口能看到这个值**：`vars` 返回 `[]`，随后 `eval x` 直接报 `undefined variable 'x'`（§4.2 id=4）。`run` 失败时连回显也被 P7 过滤器吞掉（§4.3 观测 1）。本单只说「值在数组里」，不说「值可观测」。 |
| 2 | 候选点 `runmat-core\src\session\run.rs:1177` 的 `if error.is_none()` 门 | **成立**，原文与行为链见 §3.1。 |
| 3 | 影响面仅「MCP `vars` 返回 `[]`」 | **低估**。同一会话里失败脚本赋过的变量，后续语句一律 `undefined variable`（§4.2 id=4 / id=8）；CLI 侧完全一致（§4.4）。即不只是面板少一行，而是**会话内变量真的丢了**。 |

---

## §1 MATLAB R2026a 真值（唯一真值来源，先真值后测）

命令形态：`"D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" -batch "run('<abs>\mlv*_driver.m')"`（**不是**需提权的 `bin\matlab.exe`）。
驱动在 base workspace 里 `try run(case.m) catch ME`，出错后立刻 `whos` + 逐名 `exist/eval`。

- MATLAB：`26.1.0.3203278 (R2026a)`，`get(0,'Language')=zh_CN`
- 五轮采集（全部 exit 0 / stderr 0 B）：
  `mlv_driver` 4,981 B `2A73F82F…D0C9F3`（v01–v09）· `mlv2_driver` 5,499 B `BF51EE7E…145F5`（v01–v10）· `mlv3_driver` 630 B `1D799201…BE4CC7`（v11）、`mlv4_driver` 1,228 B `70022DFB…C4E079`（v17/v18）、`mlv5_driver` 390 B `31410D45…C34B625C`（v10 前置 x）。

| case | 脚本 | MATLAB 报错 | 报错前赋值的变量 | 结论 |
|---|---|---|---|---|
| v01 | `x = 1;` + `undefined_fn_xyz(2);` | `MATLAB:UndefinedFunction` | `x = 1` **在** | **留** |
| v02 | `a = 5; b = a+1;` + `c = a*missing_var_q;` | `MATLAB:UndefinedFunction` | `a = 5`、`b = 6` **在**；`c` **不在** | **留**，失败语句自己的目标不建 |
| v03 | `A = [1 2;3 4];` + `B = A*[1 2];` | `MATLAB:innerdim` | `A` **在**；`B` **不在** | **留** |
| v04 | 先报错再赋值 | `MATLAB:UndefinedFunction` | 全无 | 无（对照） |
| v05 | `z = 3;` + `error('mlv:stop',...)` | `mlv:stop` | `z = 3` **在** | **留** |
| v06 | `s = struct('a',1);` + `v = s.b;` | `MATLAB:nonExistentField` | `s` **在**；`v` **不在** | **留** |
| v07 | `y = 7`（无分号）+ 报错 | `MATLAB:UndefinedFunction` | `y = 7` **在**，且已回显 `y = \n\n 7` | **留**，回显先出 |
| v08 | `p = 1, q = undefined_fn_qq();`（同行逗号两语句） | `MATLAB:UndefinedFunction` | `p = 1` **在**；`q` **不在** | **留**，粒度是语句不是行 |
| v09 | `if true / w1 = 42; / end` + 报错 | `MATLAB:UndefinedFunction` | `w1 = 42` **在** | **留**（块内赋值同样落地） |
| v10 | `x = 1;` + `clear x` + 报错 | `MATLAB:UndefinedFunction` | `x` **不在** | **删**也生效 |
| v11 | `2`（裸表达式）+ `undefined_fn_exp();` | `MATLAB:UndefinedFunction` | 回显 `ans = 2` 已出；`ans = 2` **在** | **留**，`ans` 也算「报错前已落地」 |
| v17 | `b = 6;` + `2` + `undefined_fn_exp();` | `MATLAB:UndefinedFunction` | `b = 6` **在**、`ans = 2` **在** | **留**（两个都在，且值不是 `b` 的值） |
| v18 | `a = 5;` + `disp(1);` + `z9 = missing_var_q;` | `MATLAB:UndefinedFunction` | `a = 5` **在**，`disp(1)` **先打印出 `1`**；`z9` **不在** | 「undefined variable」在 MATLAB 是**运行期**错，前面的语句确实跑过 |
| v10-前置 | 会话里先 `x = 7`，再跑 v10 | `MATLAB:UndefinedFunction` | `x` **不在** | `clear x` 删掉**会话里原有的** `x`，一样生效 |

⇒ **真值结论：MATLAB「留」；失败语句自身的目标一律不建；已执行的 `clear` 一律生效（含删掉会话原有的变量）；`ans` 也留且保留表达式值。**
⇒ 按任务书验收标准第 1 条，本单**不能判「无需修」**，必须修。

---

## §2 缺陷定性

- `TL-L5-RUN-PATH-STALE-SLOT` 已把「值写回」修掉（`runner.rs` 在 `outcome?` 之前 `sync_initial_vars`，§3.2），所以本轮**不是值错**。
- 剩下的缺口是「**名字 → 槽位**」没有在失败路径上发布：`run.rs:1191` 的 `if error.is_none()` 把 `workspace_bindings` / `workspace_values` 的整段更新关在成功分支里。
- `vars` 读 `workspace_snapshot()`，它只遍历 `self.workspace_values`（`session\workspace.rs:88-101`）⇒ 空表 ⇒ `[]`。
- 后续语句也不可用：新语句 lowering 用 `lowering_workspace_bindings()`（同样只来自 `workspace_bindings`，`session\compile.rs:977`）⇒ 名字没绑定 ⇒ 按新变量处理 ⇒ `undefined variable 'x'`。
- 与 MATLAB 真值（§1）**相反** ⇒ 真缺陷。

---

## §3 源码定位

### 3.1 门就在任务书说的那行

修前 `third_party\runmat\runmat-core\src\session\run.rs:1176-1181`：

```rust
        // Update variable names mapping and function definitions if execution was successful
        if error.is_none() {
            let vm_workspace_state = runmat_vm::take_updated_workspace_state();
            let vm_workspace_state = (!used_jit).then_some(vm_workspace_state).flatten();
            if let Some(workspace_state) = vm_workspace_state {
                let mutated_names = workspace_state.names;
```

`error` 在 :871 声明，:974 / :1107 / :1437 被写成 `Some(..)`；**`execute_internal` 不把 `error` 当 `Err` 返回**，所以到门口时 `error.is_some()` 才代表失败。
`run_in_context`（:365）拿 `Ok` 结果算 `workspace_delta.upserts`（:374）⇒ 只要 `workspace_values` 被填上，ABI upsert 自动带出，修复无需动 ABI。

### 3.2 值侧为什么是好的（上游 F1 改动，非本轮）

`runmat-vm\src\interpreter\runner.rs:1138-1145` 在内层 scope 结束、`outcome?` 之前无条件 `sync_initial_vars(initial_vars, &vars)`；session 侧 `run.rs:1546-1552` 把 `&mut self.variable_array` 直接传进 VM ⇒ 失败后 `variable_array` 里是**真值**。

### 3.3 修这个口必须拿「本次执行真写过的名字」——否则会造出幽灵变量

- `session\compile.rs:1275-1317` `prepare_variable_array_for_execution` 把整个 `variable_array` **预填 `Value::Num(0.0)`**，只把已存在的 workspace 值注入对应槽。
- `run.rs:764` `execution_vars = execution_workspace_mapping(&bytecode)` 是**编译期全量名字**，含根本没执行到的。
- 所以「失败时按 `execution_vars` 全量发布」会让 v02 多出 `c = 0`、v03 多出 `B = 0`——正是 MATLAB 明确**不建**的两个变量。
- 正确来源已存在：`WorkspaceStateGuard::drop`（`runtime\workspace.rs:159-188`）成功/失败都发布 `LAST_WORKSPACE_STATE`，`WorkspaceValueSnapshot { vars, names, assigned }`（:45-49）；`assigned` 在每次 store（:500-508）与 `mark_workspace_assigned`（:519-537）**实时**增长，初值只含「会话里本来就有」的名字（`run.rs:779-789` 推入 pending）⇒ 失败时 `assigned` = 「本次真写过 ∪ 执行前已存在」。
- :1332 的 **P7 失败侧回显过滤**用的就是同一套 assigned 信息，说明「失败路径按真写过过滤」在本仓库已有先例。

### 3.4 删除信息（`clear`）也在同一套机制里

`workspace_remove(name)`（`runtime\workspace.rs:368-388`）、`workspace_clear()`（:345-366）都调 `mark_slot_unassigned` → `removed_slots_this_execution` → `removed_names`。**不新增 MIR 字段、不改 L0 载荷/注册契约即可拿到删除**——但实测它拿不到（§6.3），见 §9 已知偏差 3。

---

## §4 修前基线实测（2026-12-08 23:34–23:52，两枚 CLI + 两枚 MCP）

驱动脚本均为本轮新写、ASCII-only、PS 5.1 下 `-NoProfile -ExecutionPolicy Bypass -File` 执行：

- `capture_mcp_raw.ps1`：喂 NDJSON 给 `tl-mcp-server`，**必须** `StandardInput.BaseStream` 写 raw UTF-8（`WriteLine` 会因码页被服务端拒为 `stream did not contain valid UTF-8`），抓原始字节 + exit code。
- `repl_vars_probe.ps1`：喂文本行给 `tensorlab.exe`（无参），抓原始字节 + exit code。
- 复用 `capture_mcp_run_then_vars.ps1`、`run_matlab_psi.ps1`。

### 4.1 MCP：失败后 `vars` = `[]`

`MCP_eeb97cf9_v01…stdout.bin`（1,056 B / `DB8FF8CD…D13661E` / stderr 0 B）：

```
{"id":3,..."ERROR: Undefined function: undefined_fn_xyz\n"...}
{"id":4,..."[]"...}
```

`MCP_eeb97cf9_v02…stdout.bin`（1,054 B / `7CA68ADB…19C2DCF`）：`run` → `ERROR: undefined variable 'missing_var_q'`，`vars` → `[]`。

### 4.2 MCP：同会话后续语句也用不了

`MCPRAW_eeb97cf9_failseq.stdout.bin`（801 B / `7859AE65…FB6CCD4` / exit 0）：`run v01 → vars → eval x → vars → run v02 → vars → eval a → vars`

```
id=2 ERROR: Undefined function: undefined_fn_xyz
id=3 []
id=4 ERROR: undefined variable 'x'
id=5 []
id=6 ERROR: undefined variable 'missing_var_q'
id=7 []
id=8 ERROR: undefined variable 'a'
id=9 []
```

### 4.3 MCP：成功对照 + 7 个失败形态全扫

- 成功对照 `MCPRAW_eeb97cf9_okctl.stdout.bin`（626 B / `FAF3633D…6284BB8`）：`x = 1; y = 2;` → `vars` 正常。
- 全扫 `MCPRAW_eeb97cf9_allcases.stdout.bin`（1,324 B / `21D30872…2D2E135E3`）：v07/v08/v09/v03/v05/v06/v04 七个形态**7/7** 都是「`ERROR:` + `vars` = `[]`」。
  - 观测 1：v07 在 TL 侧没有 `y = 7` 回显（MATLAB 有）⇒ 属 `TL-MIR-ECHO-IMPL`，本单不动。
  - 观测 3：v04（先报错后赋值）TL 与 MATLAB 一致为空，**不能当「修好了」的证据**。

### 4.4 CLI：与 MCP 完全同形

`CLIREPL_c6baf980` 与 `CLIREPL_2a1078ce` stdout 同为 419 B / **同 sha `885ACBC9…CA4E618A`**；`vars` 全为 `No variables in the workspace.`，`x`/`a` 取不到；再跑成功脚本 `vars` 正常。exit=1 是「非交互会话里有 4 行失败」的既定行为。

### 4.5 跨锚稳定性

- MCP：`4338FF18` 与 `EEB97CF9` 同一序列 stdout 同为 801 B / `7859AE65…FB6CCD4`（**同 sha**）。
- CLI：`2A1078CE` 与 `C6BAF980` stdout 同为 419 B / `885ACBC9…CA4E618A`（**同 sha**）。
- ⇒ 缺陷在**任务书指定基线 `2A1078CE` 上就已存在**，不是本轮新引入的回归；修完必须重跑本 §4 的两个序列做前后对拍（结果见 §6）。

---

## §5 修复（**已落盘、已编译、已实跑验收**）

改动只在 `third_party\runmat\runmat-core\src\session\run.rs`：

1. **把「取状态」提到 `if error.is_none()` 门外**（语义不变，仍 `!used_jit` 才用），并新增失败侧的 assigned report 单次取用：

```rust
        let vm_workspace_state = runmat_vm::take_updated_workspace_state();
        let vm_workspace_state = (!used_jit).then_some(vm_workspace_state).flatten();
        // P7 回显过滤是本 report 的唯一消费者，只在失败时用 ⇒ 此处单次 take
        let workspace_assigned_report = if error.is_some() {
            runmat_vm::take_updated_workspace_assigned_report()
        } else {
            None
        };
```

2. **新增失败分支**（成功分支一行未动）：

```rust
        } else if let Some(workspace_state) = vm_workspace_state.as_ref() {
            for (name, slot) in &workspace_state.names {
                if !workspace_state.assigned.contains(name.as_str()) {
                    continue;                       // 编译期全量名字里的未写过者 -> 不建（c / B / v）
                }
                if *slot >= self.variable_array.len() {
                    continue;
                }
                let value = self.variable_array[*slot].clone();
                self.bind_workspace_slot(name.clone(), *slot);
                self.workspace_values.insert(name.clone(), value);
            }
            if debug_trace {
                debug!(published_after_failure = ?self.workspace_values.keys().collect::<Vec<_>>(),
                       "[repl] failed-run publish");
            }
        }
```

3. **P7 回显过滤改为复用上面那次 take**（`take_*` 是消费型，只能取一次；语义等价）：

```rust
        let failed_execution_assigned_ids: Option<HashSet<usize>> = if error.is_some() {
            Some(workspace_assigned_report.as_ref().map(|r| r.ids.clone()).unwrap_or_default())
        } else { None };
```

**明确不做的事**：不清空 `workspace_bindings`、不做 `removed_names` 删除（§9 已知偏差 3 说明为什么）；不动 `function_registry` / `next_semantic_function_id` / `generic_native_cache.publish_session_registry`（:1281-1286）；不动 `ans_update`（:1299-1306）；不动 Echo/显示形态；不动 `tl-commands` / `tl-mcp-server` / `tl-kernel` / `tl-types` 任何一行。

---

## §6 修后验收（真实 exe 实跑，CLI 与 MCP 双侧）

### 6.1 MCP：`seq_mcp_accept.txt`（31 请求，同一会话累积）→ `MCPRAW_7d776713_accept.stdout.bin` 11,672 B / `2F319C50…D73CCA4` / stderr 0 B / exit 0

| # | 动作 | 修后实测 | MATLAB 真值 | 判 |
|---|---|---|---|---|
| 2 | `run v01` | `ERROR: Undefined function: undefined_fn_xyz` | 同 | ✓ |
| 3 | `vars` | `[x]`（double / 8 B / preview `1`） | `x = 1` **在** | ✓ |
| 4 | `eval x` | `x = 1` | `x = 1` | ✓ |
| 5 | `run v02` | `ERROR: undefined variable 'missing_var_q'` | 同 | ✓ |
| 6 | `vars` | `[ans, x]` | `a`、`b` 应在 | ✗ 见偏差 1 |
| 7 / 8 | `eval a` / `eval c` | `undefined variable 'a'` / `'c'` | `a = 5` 在、`c` 不在 | 半：`c` 对 |
| 9 | `run v03` | `ERROR: Inner matrix dimensions must agree: 2x2 * 1x2` | 同 | ✓ |
| 10 | `vars` | `[A, ans, x]` | `A` 在 | ✓ |
| 11 / 12 | `eval A` / `eval B` | `A =\n\n  1  2\n  3  4` / `undefined variable 'B'` | `B` **不在** | ✓ **负例 1** |
| 13 | `run v06` | `ERROR: Undefined field 'b'` | 同 | ✓ |
| 14 | `vars` | `[A, ans, s, x]` | `s` 在 | ✓ |
| 15 / 16 | `eval s` / `eval v` | `s = struct {a: 1}` / `undefined variable 'v'` | `v` **不在** | ✓ **负例 2** |
| 17 / 18 | `run v07` → `vars` | `[A, ans, s, x, y]`，`y` preview `7` | `y = 7` 在 | ✓ |
| 19 / 20 | `run v08` → `vars` | `[A, ans, p, s, x, y]`，`p` preview `1` | `p` 在 | ✓ |
| 21 | `eval q` | `undefined variable 'q'` | `q` 不在 | ✓ |
| 22 / 23 | `run v09` → `vars` | `[…, w1]`，`w1` preview `42` | `w1 = 42` 在 | ✓ |
| 24 / 25 | `run v05` → `vars` | `[…, z]`，`z` preview `3` | `z = 3` 在 | ✓ |
| 26 / 27 | `run v11` → `vars` | 无新增（`ans` 仍是上一轮 `eval s` 留下的 struct） | `ans = 2` 应在 | ✗ 见偏差 2 |
| 29 / 30 | `run v10` → `vars` | `x` 仍在（preview `1`） | `x` **不在** | ✗ 见偏差 3（会话里原有的 `x` 才受影响，见 §6.3） |
| 31 | `eval x` | `x = 1` | — | 同上 |

### 6.2 反作弊负例专节（**leader 硬要求：任一变成「存在且值为 0/空」即本单判失败**）

修后 MCP 原文（`MCPRAW_7d776713_accept.stdout.bin`）：

```
id=8  {"text":"ERROR: undefined variable 'c'\n"}      <- v02 的 c：ABSENT
id=12 {"text":"ERROR: undefined variable 'B'\n"}      <- v03 的 B：ABSENT
id=16 {"text":"ERROR: undefined variable 'v'\n"}      <- v06 的 v：ABSENT
```

修后 CLI 原文（`CLIREPL_c5ccbc18_accept.stderr.bin`，1,023 B）：

```
Error: undefined variable 'c'
Error: undefined variable 'B'
Error: undefined variable 'v'
```

`vars` 侧逐表核对（同文件 `id=6/10/14` 的 JSON 名字集合）：`{ans,x}` / `{A,ans,x}` / `{A,ans,s,x}` —— **三格都没有出现在表里，也没有任何 0/空值替代**。

⇒ **负例 3/3 通过（MCP、CLI 各一遍）**，`c`/`B`/`v` 修后仍 ABSENT，没有幽灵变量。

### 6.3 `v10`（失败路径 `clear`）与「修前一致」判据

| 场景 | MATLAB | 修后 MCP `run` 工具 | 修后 CLI `run(...)` | 判 |
|---|---|---|---|---|
| **v10 fresh**（会话无 `x`）：`x=1; clear x; 报错` | `x` ABSENT | `vars` = `[]`、`eval x` → `undefined variable 'x'`（`MCPRAW_7d776713_v10fresh` 934 B / `07995151…E639008D`） | 同（`CLIREPL_cde8b40a_v10min` 116 B / `B251ECDC…C05FD0E`，`No variables in the workspace.`） | ✓ 与 MATLAB 一致 |
| **v10 前置**（会话先 `x = 7`）：同上脚本 | `x` ABSENT | `x` **仍在**（`MCPRAW_7d776713_v10pre` 1,150 B / `1B5B83F8…8B72EE2C`，`eval x` → `x = 7`） | `x` **仍在**（`CLIREPL_c5ccbc18_v10pre` 431 B / `AA510514…40ED3A91`） | ✗ 见偏差 3（两端口径一致） |

⇒ **leader 担心的「按 assigned 发布会让 v10 从 ABSENT 变 PRESENT」经实测不成立**：`clear` 会把名字从 `assigned` 里摘掉，所以 fresh 场景天然 ABSENT。**但**「删掉会话里原有的变量」在两端口径一致地做不到（§9 偏差 3），因此本单**不并入**删除发布（理由见偏差 3）。

### 6.4 CLI 与 MCP 同源一致性

- 同一序列 31 行，CLI stdout 3,629 B / `D7457943…C41FD7`（`CLIREPL_c5ccbc18_accept`），逐行读出的变量集合与 MCP 那份**完全一致**（`[x]` → `[ans,x]` → `[A,ans,x]` → `[A,ans,s,x]` → `[… y]` → `[… p …]` → `[… w1 …]` → `[… z]` → 末尾仍含 `x`）。
- 三个负例在两端**同为 ABSENT**（§6.2）。
- CLI stderr 还给出决定性证据：`Error (line 1): run: lowering error: undefined variable 'missing_var_q'` —— v02 这类错是**lowering 阶段**报的（偏差 1 的直接依据）。
- 修前/修后同源对照：修前 CLI `885ACBC9…CA4E618A` → 修后 `D7457943…C41FD7`，修前 MCP `7859AE65…FB6CCD4`（failseq）→ 修后 `2F319C50…D73CCA4`，**两侧一起变**，不是单端补丁假象。

### 6.5 判据源头（告诉读者为什么这些 `vars` 是「值」而不是「名字」）

`variables()`（`tl-kernel\src\lib.rs:317-357`）→ `session.workspace_snapshot()` → 只遍历 `workspace_values`（`session\workspace.rs:88-101`）；MCP `main.rs:99-102` 与 CLI `host_command("vars")` 走同一出口 ⇒ 上表 `preview`（`1`/`6`/`42`/`3`/`7`）都是真实值。

---

## §7 回归（`test result:` 原文，实跑）

两次构建都跑了；以**最终源码**（build4，含本单全部改动）为准。

| 命令 | exit | `test result:` 原文 |
|---|---|---|
| `cargo test -j 1 -p tl-commands --test adversarial` | **101** | `test result: FAILED. 6 passed; 5 failed; 0 ignored; 0 measured; 0 filtered out; finished in 95.04s` |
| `cargo test -j 1 -p tl-kernel`（4 个 target） | **101** | `ok. 20 passed; 0 failed`（lib 单测 0.31s）· `ok. 4 passed; 0 failed`（`cancel_single_statement_loop` 4.46s）· `ok. 2 passed; 0 failed`（`classdef_path` 2.50s）· `ok. 6 passed; 0 failed`（`k13_isolation_canary` 4.71s）· **`FAILED. 2 passed; 1 failed`**（`k13_toolbox_control_canary` 10.45s） |

日志：`test_adversarial_fix4.log` 15,776 B / `37B0E978…`；`test_tl_kernel.log` 17,484 B / `550C6BCF…`（tl-kernel 跑在 build3 源码上，最终源码相对 build3 只少了一段**未生效**的 `removed_names` 删除，见 §9 偏差 3；build3/build4 的 adversarial 结果同为 6/5 同一组名字，已验证这一点）。

**失败项逐条（都不是本单引入）**

`adversarial`（5 个，全部 `assert_ok`/数值断言域）：
`anti_cheat_two_inputs_change_outputs`（`freqs must depend on the system`）、`batch_optimizers_track_a_second_target`（`unexpected error: minus: … 2 vs 3`）、`c2d_d2c_d2d_degenerate_cases`（`expected -1.80952 ± 0.0001, got -1.809675`）、`fmincon_rejects_scalar_and_handles_infeasible_constraints`（`expected -0.5 ± 0.01, got 0`）、`signal_degenerate_and_anti_cheat_cases`（`expected 0.89443 ± 1e-5, got 0.19612`）。

`tl-kernel`（1 个）：`k13_control_dir_c2d_zoh_matches_analytic_scalar`，`must run without kernel error, got Some("Undefined property 'Numerator' for class ss")`。

**判断依据（说清「不是我」到什么程度）**：

1. 两处失败点集中在 **c2d / control / optimizer / signal 数值域**，报错文案是 `Undefined property 'Numerator' for class ss`、数值偏差 —— 均属 toolbox/classdef 面（toolbox-lead 领域）。
2. 本单改动的执行面只有一条：`error.is_some()` 之后的会话态发布；它不产生错误消息、不改数值、不改回显。
3. **build3 → build4 删掉那段删除代码后，adversarial 结果与失败名单逐项不变**（`test_adversarial.log` 与 `test_adversarial_fix4.log` 同为 6 passed / 5 failed、同 5 个名字）⇒ 本单改动对这些失败点**无影响**（实测，不是推理）。
4. **没有做**「当前树 − 本单补丁」的源码级对拍（要 stash + 重新编译 ~10 min）。所以「这些失败是不是基线既有」= **未验证**；要坐实，命令是：
   `git stash push -- third_party/runmat/runmat-core/src/session/run.rs` → `cargo test -p tl-commands --test adversarial` → `git stash pop`。
   历史参照：`docs\review\2026-12-07-gates-rest-mixed-tree.md:219` 记录同一 target 当时为 `10 passed / 1 FAILED`，与今天的 6/5 不同 ⇒ 这批红是**12-07 之后**树上的变化，需要该领域的 owner 认领。

---

## §8 未验证清单

1. `used_jit = true` 且中途失败的路径：仍取不到状态 ⇒ 保守不发布（与修前一致）。未构造出命中用例，**未验证**。
2. 桌面端（Tauri 变量面板）未跑；它同样走 `engine.variables()`，理论上与 MCP 同源，**未实测**。
3. 「当前树 − 本单补丁」的源码级回归对拍，未做（§7 判断依据 4）。
4. `tl-kernel` 回归跑在 build3 源码上（最终源码只少一段未生效删除），未在 build4 上重跑（重跑需重新链接 181 MB 测试二进制 ~30 min）。
5. MATLAB 真值仅 `zh_CN` locale；本单只用它判「变量在不在 / 值是多少」，不受报错文案影响。
6. v02 类用例的 `a`/`b` 修后仍不发布（偏差 1），其正确修法未验证（只定位到 `lowering error`）。

---

## §9 已知偏差与建议新单（三条，都需要 leader 建单）

**偏差 1 · `undefined variable` 在 lowering 阶段就报，导致报错前一条语句都没执行**
证据：`CLIREPL_c5ccbc18_accept.stderr.bin` 原文 `Error (line 1): run: lowering error: undefined variable 'missing_var_q'`；`v18`（`a = 5; disp(1); z9 = missing_var_q;`）在 TL 侧**没有打印 `1`**（MATLAB 打印了），`vars` = `[]`。
对照：同样「赋两个变量再报错」的 `v13`（`a = 5; b = 6; undefined_fn_qq2();`，错在运行期）修后 `vars` = `[a, b]`（`MCPRAW_7d776713_v10fresh` id=6）⇒ **发布逻辑本身是好的**，v02 差在「根本没有执行」。
修前/修后一致（修前也是 `lowering error`），**不是本单引入**。层归属：L3/L4（lowering 阶段是否需要静态拒未知名字）。
建议新单：`TL-L4-UNDEFINED-NAME-LOWERING-TIMING`。

**偏差 2 · 失败路径不发布 `ans`**
证据（**在最终交付锚 `7D776713` 上重跑**）：`v17`（`b = 6; 2; undefined_fn_exp();`）修后 `vars` = `[b]`、`eval ans` → `undefined variable 'ans'`、`eval b` → `b = 6`（`MCPRAW_7d776713_v17v18.stdout.bin` 921 B / `68E1406B…DF0030`，`seq_mcp_v17_v18.txt`）；MATLAB = `b = 6` + `ans = 2`（§1 v17）。
另外必须澄清一个**我一开始判错的观测**：build3 上出现过「`ans` 被发布成 6」，追下去发现那个 `ans` 是**成功的 `eval b` / `eval s` 写进去的**（`eval` 走成功分支的 `ans_update`，run.rs:1299-1306），不是失败 run 发布出来的；把失败分支里对 `ans` 的排除去掉/加上，整份 31 请求 stdout **逐字节不变**（build3 `89FB917B…` 与 build4 之前那版同 sha）。所以本单最终**没有**给 `ans` 加任何特判。
偏差性质：与 MATLAB 不一致，修前修后一致，**不是本单引入**。
建议新单：`TL-MIR-ECHO-IMPL` 之外单列 `TL-L5-ANS-ON-FAILED-RUN`（`ans` 的失败路径发布需要一个可信值来源，可能要碰 echo 面）。

**偏差 3 · 失败路径不执行 `clear` 的删除（本单主动不并入，附理由）**
证据（同一脚本 `x = 1; clear x; undefined_fn_cc();`）：

| 路径 | 会话先有 `x = 7` 时，修后结果 | 说明 |
|---|---|---|
| MCP `run` 工具（API `run_path`） | `x` 在（`1B5B83F8…`，`eval x` → `x = 7`） | 未删 |
| CLI REPL / MCP `eval` 里的 m 级 `run('…')` | `x` 在（`AA510514…`） | 未删 |

我**试过**并入（在失败分支里按 `WorkspaceAssignedReport::removed_names` 删 `workspace_values`/`workspace_bindings`），结果是 build3：**API 路径删掉了 `x`、m 级 `run()` 路径没删**（两端口径分裂）。机制未完全定位，最符合观测的是 `LAST_WORKSPACE_ASSIGNED_REPORT` 只有一格、嵌套执行时**外层 frame 的空 report 覆盖了内层的**（未加日志验证，属推测，不写成结论）。
结论：并入会让「CLI 与 MCP 行为一致」这条硬约束当场破掉，比保留一个**两端口径一致的**旧缺口更糟 ⇒ **不并入**，删除信息「在同一套机制里可得」成立、但**不可靠取得**，需在 vm 层修（`WorkspaceStateGuard::drop` 里对 report 做**合并**而不是覆盖）。属 L0–L2，不是我能改的层。
建议新单：`TL-L2-WORKSPACE-REPORT-MERGE-ON-NESTED`（承接 v10 的 `clear` 语义；本单结单 note 已写「待新单承接」）。

---

## §10 证据清单（117 文件；除本报告外 116 件 / 217,718 B，全部带 tag，无同名覆盖）

**构建/回归脚本**：`build_runner.ps1` 886 B / `59BEAEB3…`、`build_and_test.ps1` 1,066 B / `5B347E50…`、`build_and_adv.ps1` 872 B / `A0F6280A…`、`build_fix1/2/3/4.log`、`done_fix1/2/3/4.txt`。

**MATLAB 真值**：驱动 `mlv_driver.m` / `mlv2_driver.m` / `mlv3_driver.m` 1,547 B / `9BA5FC90…` / `mlv4_driver.m` 1,648 B / `B7A47F7E…` / `mlv5_driver.m` 1,113 B / `3B5B02FA…`；输出 `MATLAB_mlv*_driver.stdout.bin`（630 B / 1,228 B / 390 B 三份新增）与 `matlab_truth_failed_run_vars{,_round2,_round3,_round4,_round5}.tsv`。

**用例（14）**：`v01`…`v11`、`v13_assign_then_undef_fn_like_v02.m`、`v17_ans_then_error.m`、`v18_disp_then_undefined_var.m`、`vc_ok_assign.m`。

**请求序列（10）**：修前 4 份（`seq_mcp_failed` / `seq_mcp_ok_control` / `seq_mcp_all_cases` / `seq_cli_repl`）+ 修后 6 份：`seq_mcp_accept.txt` 3,909 B / `24CDEDD0…`、`seq_cli_accept.txt` 1,093 B / `CF75FCB4…`、`seq_mcp_v10fresh_v13.txt` 823 B / `DA493B1D…`、`seq_mcp_v10pre.txt` 912 / `451DD3BE…`、`seq_cli_v10pre.txt` 230 / `EB8578C5…`、`seq_cli_v10min.txt` 115 / `0CFCAE80…`，另有 `seq_mcp_v13_ans.txt` 1,018 / `61270E13…`、`seq_mcp_v17_v18.txt` 1,011 / `6BDEBCFB…`、`seq_mcp_v10_mlevelrun.txt`。

**修后实测（stdout/stderr 成对，stderr 全 0 B 除 CLI）**：
`MCPRAW_7d776713_accept.stdout.bin` 11,672 B / `2F319C50…D73CCA4`；`MCPRAW_7d776713_v17v18.stdout.bin` 921 B / `68E1406B…DF0030`（偏差 2 的最终锚证据）；`MCPRAW_7d776713_v10fresh` 934 B / `07995151…`；`MCPRAW_7d776713_v10pre` 1,150 B / `1B5B83F8…`；`CLIREPL_c5ccbc18_accept.stdout.bin` 3,629 B / `D7457943…C41FD7` + `.stderr.bin` 1,023 B / `E7B240D1…`；`CLIREPL_c5ccbc18_v10pre` 431 B / `AA510514…` + stderr 251 B / `D8DBF470…`；中间构建 `MCPRAW_7d776713`… 的 build3 版本（`89FB917B…`）、`MCPRAW_7d776713_v10mlevel`、`CLIREPL_cde8b40a_*`。

**可复跑命令**（`-Tag` 必须换新值）

```powershell
cd F:\软件开发\TensorLab\docs\review\2026-12-08-failed-run-vars-binding
# 修后 MCP 全量验收（31 请求）
powershell -NoProfile -ExecutionPolicy Bypass -File .\capture_mcp_raw.ps1 -Exe ..\..\..\target\artifacts\tl-mcp-server-failedvars4-7D776713-20261209-011151.exe -ExpectSha256 7D776713393B2997501893C79876ABB10261101AF826435F5991C43F9663C319 -Tag mytag_accept -LinesFile .\seq_mcp_accept.txt
# 修后 CLI 全量验收（同序列）
powershell -NoProfile -ExecutionPolicy Bypass -File .\repl_vars_probe.ps1 -Exe ..\..\..\target\artifacts\tensorlab-failedvars4-C5CCBC18-20261209-011151.exe -ExpectSha256 C5CCBC18B0371D5D2CE92954580BA6234D35F992546BE832C07983697AB4D46E -Tag mytag_accept -LinesFile .\seq_cli_accept.txt -CapSeconds 240
# MATLAB 真值（第 3/4/5 轮）
powershell -NoProfile -ExecutionPolicy Bypass -File .\run_matlab_psi.ps1 -Cases mlv3_driver -CapSeconds 300 -TsvName mytag_m3.tsv
```

---

## §11 结论

**GO-WITH-RISK**（主缺陷已修并双侧实测；三条已知偏差全部显式登记、修前修后一致、都不在本单授权层内）

- **主缺陷闭合**：`run` 失败后会话变量不再丢。v01/v03/v05/v06/v07/v08/v09 **7/7 与 MATLAB 真值一致**（值也对：`1 / [1 3 2 4] / 3 / struct{a:1} / 7 / 1 / 42`），且同会话后续 `eval` 能取到（`x = 1`、`A = …`、`s = struct {a: 1}`）。
- **反作弊负例 3/3 通过**：`c`(v02)、`B`(v03)、`v`(v06) 修后仍 ABSENT，MCP 与 CLI 各验一遍，无 `0/空` 幽灵值。
- **CLI 与 MCP 同源一致**：同序列 31 行两侧变量集合逐项相同；三个负例两侧同 ABSENT；两侧 stdout 相对修前**同时改变**（`885ACBC9`→`D7457943`、`7859AE65`→`2F319C50`）。
- **v10 裁决执行结果**：leader 担心的「变 PRESENT」经实测**不成立**（fresh 场景 `vars` = `[]`、`eval x` 报 undefined）；但「删会话原有变量」两端口径一致做不到 ⇒ **不并入**，登记偏差 3 并另立 vm 层单，理由与实测见 §6.3 / §9。
- **回归**：`adversarial` 6 passed / 5 failed、`tl-kernel` 4 target 中 3 绿 + `k13 c2d` 1 红；**两侧同一批红在 build3→build4 之间逐项不变**，都与 c2d/optimizer/signal 数值域或 `Undefined property 'Numerator' for class ss` 有关，属 toolbox/classdef 面；**未做**「树 − 本单补丁」源码级对拍，登记为未验证（§7 判断依据 4）。**这批红不是本单引入，但当前树是红的，需要该领域 owner 认领。**
- 建议 leader 建三张单：`TL-L4-UNDEFINED-NAME-LOWERING-TIMING`、`TL-L5-ANS-ON-FAILED-RUN`、`TL-L2-WORKSPACE-REPORT-MERGE-ON-NESTED`。

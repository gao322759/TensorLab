# G4：`Callable::Closure` 旁路枚举 —— 哪些点把句柄降维成 id 直调

任务单：`TL-K13-G4-CLOSURE-BYPASS`
日期：2026-12-09 03:2x–03:5x（+08:00）
背景设计稿：`k13-fix-design-b-d.md` §4（G4）

---

## 0. 结论先行

1. **有 name 字段，且 name 在旁路里只是"被携带"、从不被校验**：`runmat-value\src\callable\closure.rs`（177 B / `0E3016871265CAE39FF7E74191B06A405C151B8ACCDD1BAA8400CA50A5A0A2E8`）里 `Closure { function_name: String, bound_function: Option<usize>, captures: Vec<Value> }`。**本文件不再出现"闭包没有名字字段"这一说法**（该说法已在 2026-12-09 03:03 被源码推翻）。
2. **降维点 = 2 个显式构造 + 1 个通用分发函数**；**id 直调点 = 5 处**（下表逐条给行号与 sha）。
3. **实测确认旁路真实存在且可复现**：句柄在单元 A 创建、在单元 B 用 `feval` 与 `cellfun` 调用，两条路径都执行了 **B 的同名函数体**（`203`，正确为 `103`），`EXIT=0`、无诊断。证据与 G1 共用同一用例（见 `k13-g1-samename.md` §2/§3）。
4. **分层声明（两句，分开写）**：`cargo run -p xtask -- layers` 只遍历 `crates`/`apps`（`tools\xtask\src\main.rs:44-77 find_workspace_manifests`），`third_party\runmat` **不在其依赖图内** ⇒ 改动本文件清单中的任何一处，**不会**产生违规依赖边（"无违规边"成立）；但门禁同样**看不见**这条边，因此**「无违规边」≠「无越层」**——`runmat-runtime` 是上游内核，任何修改都属于越层改动，必须按 vendor patch 流程（P10 编号 + 原子替换）另行报批。

---

## 1. 检索方式（可复现）

在 `F:\软件开发\TensorLab\third_party\runmat` 下：

```
rg -n "Callable::Closure"          --glob "*.rs"          # 构造点 + 消费点
rg -n "bound_function"             runmat-runtime\src     # 承载 id 的字段被读写的位置
rg -n "Value::BoundFunctionHandle" --glob "*.rs"          # 句柄（name + id）的来源
```

结果规模：`Callable::Closure` 在 `arrayfun.rs` / `cellfun.rs` 各有 4 处（含 `#[cfg(test)]` 内），`bound_function` 在 `runmat-runtime\src` 有 60+ 处（大多数是 `bound_function: None` 的构造与单测）。

---

## 2. 降维点（把 `Value::BoundFunctionHandle{name, function}` 变成 `Callable::Closure`）

| # | 位置（文件:行） | 代码语义 | 是否丢掉校验机会 | 文件 sha256 |
|---|---|---|---|---|
| C1 | `runmat-runtime\src\builtins\acceleration\gpu\arrayfun.rs:991` | `Value::BoundFunctionHandle { name, function } => Ok(Callable::Closure(Closure { function_name: name, bound_function: Some(function), captures: Vec::new() }))` | **是**：name 原样搬进 `function_name`，但下游只用 `bound_function` 直调 | `57125F8E2E49DC14C8334E04CDEEE6866506E0A55EBC20FC1A28C669C49F073F` |
| C2 | `runmat-runtime\src\builtins\cells\core\cellfun.rs:763` | 与 C1 同构（`cellfun` 版本） | **是**：同上 | `799AE20E851A33DDD82E63E6D458AE76EA83B052ED7EDB87E7D6CFBA7BF86A49` |
| C3 | `runmat-runtime\src\call\closures.rs:15`（`semantic_closure_value(function: FunctionId, display_name: String, captures)`） | 由"语义 FunctionId + 显示名"构造带 id 的闭包 | **是**：构造侧就只给 id + 名字，调用侧不再回头核对 | `C55B62E77F6CDEE7E5D96C6ED5CEF89C5A401A2A04B5A1B91DD1500985489EBE` |
| C4 | `arrayfun.rs:997-1001` / `cellfun.rs:769-773`（`if closure.bound_function.is_none() { closure.bound_function = Some(function) }`） | 给无 id 的闭包**按名**补 id（`resolve_semantic_function_by_name`） | **是**：按名解析用的是**全局**名字表（最小 id 获胜，`program.rs:141-145`），补进去的 id 与闭包原属单元无关 | 同 C1 / C2 |

> 旁注：`Closure` 的 `function_name` 字段在每个降维点都被正确填好了——**信息没丢，丢的是"使用它做校验"这一步**。这是 G4 与 G1 的共同根因：**信息在，判据不在**。

## 3. id 直调点（拿到 `bound_function` 后直接按 id 调，不核对 name/单元）

| # | 位置（文件:行） | 直调方式 | 文件 sha256 |
|---|---|---|---|
| D1 | `runmat-runtime\src\builtins\acceleration\gpu\arrayfun.rs:1093-1107` | `if let Some(function) = c.bound_function { CallableRequest::semantic(function, merged, 1) }` | `57125F8E2E49DC14C8334E04CDEEE6866506E0A55EBC20FC1A28C669C49F073F` |
| D2 | `runmat-runtime\src\builtins\cells\core\cellfun.rs:871-...` | 同 D1（`cellfun` 版本） | `799AE20E851A33DDD82E63E6D458AE76EA83B052ED7EDB87E7D6CFBA7BF86A49` |
| D3 | `runmat-runtime\src\call\descriptor.rs:342-349` | `if let Some(function) = closure.bound_function { Self::feval_semantic(function, name, CallableFallbackPolicy::None, ...) }` —— **name 被作为参数传进去，但 `CallableRequest::semantic` 只用 `function` 组 `CallableIdentity::BoundFunction(FunctionId(function))`，name 不参与校验** | `CBCCB59FB4AF3AEA07D8048C0375ED4551FF2B85E017B1B7DAA20DBE9D5FADA5` |
| D4 | `runmat-runtime\src\lib.rs:1606-1627` | `Value::Closure(c)` ⇒ `if let Some(function) = c.bound_function { CallableRequest::semantic(function, ...) }`（`feval` 闭包分支） | `02F1D1558A2FD49B9F869389DEB939A3AAC475E7085B5936240A4A9783108621` |
| D5 | `runmat-runtime\src\builtins\timing\timeit.rs:517-521` | 给闭包补 `bound_function`（与 D3/D4 组合后同样按 id 调） | `3113942E80926A8C9E9CB2530D639D643E25EAE8573B1958F8B4D1968FCB6BDA` |
| （旁支） | `runmat-runtime\src\builtins\plotting\core\properties.rs:3648-3649`、`builtins\plotting\ops\fsurf.rs:1039` | 解构 `bound_function` 传给绘图回调（未在本轮实测，**状态：未核**） | `31C1251914050AD847EB9096987AD51E8A460033B5E975DBA5C351DAC5D337B4` / `A63E7F68474A07F0B32D86731EB30F252E9F63A97DF55C13D288F6BCF641EA64` |

## 3.1 跨进程载荷入口（与 D 的持久化边界直接相关，供 N3 使用）

| # | 位置 | 行为 | 文件 sha256 |
|---|---|---|---|
| P1 | `runmat-runtime\src\execution\value_codec\decode.rs:369-391` | 从载荷解出 `bound_function` 后**重建** `Value::BoundFunctionHandle { name, function }` ⇒ **旧载荷里的 id 会原样复活**，与当前会话的单元编号无任何对应关系 | `308C145091A99CB12D54095DAACE243B6E353AB8BEA43B5F1A87688D5ED28F7D` |
| P2 | `runmat-runtime\src\execution\value_codec\encode.rs:119` | 序列化时写 `bound_function` | `2B84CEE6D8B5CAD375BD0E86F905C685FBA7E4FDBA6C59E6F24E2EAE5CE850E8` |
| P3 | `runmat-vm\src\program_execution.rs:43 / 195 / 213 / 235` | 唯一跨边界使用点：45 → encode、195 → decode、213/235 → encode（程序执行结果物的进出） | 见 `runmat-vm` 树（本轮未采 sha，**未核**） |
| P4 | `runmat-execution-artifact\src\bundle\validator.rs:12`（`EXECUTION_BUNDLE_SCHEMA_VERSION`）、`archive\manifest_codec.rs:29/70/114/156/191`（`schema_version: u16`） | 载荷**已经有** `schema_version` 字段与版本校验点 ⇒ D 的「载荷升版 + 旧载荷显式拒绝」有现成落点，不需要新造格式 | 未采 sha，**未核** |

### 3.2 P1 旧载荷取证（N3 前置）——**结论：本轮无法取得真实旧载荷**

已核目录（`Get-ChildItem`，03:2x）：

| 目录 | 内容 | 是否含载荷/bundle |
|---|---|---|
| `target\artifacts\` | 30+ 个 `.exe` 与 `.log`（含 `tensorlab-fmt3-B3569631-…`、`tensorlab-v2final-C6BAF980-…`） | **否** |
| `target\canary-k13-auezm\` | 全部为 `.m` 用例文件（`A10_4defs-*` 等，每个 33–98 B） | **否** |
| `.tmp\k13\` | 13 个格子目录 + `revroot` + `s3` + 本轮 `g1`/`g2` | **否** |

⇒ 磁盘上没有任何 `ValuePayload` / execution-bundle 文件。要得到"**真**旧载荷"，必须先有产生 bundle 的路径（`write_bundle` 的调用者）并真的落盘一次，再用旧二进制产出、用新二进制喂入。

**因此 N3 的状态记作：「无法取得真实旧载荷（本轮）」，不得用改版本号自造样本冒充。** 若后续要补，正当做法是：用改前二进制（如 `C6BAF980…`）跑一次能产出 bundle 的流程、把文件留档，再喂新二进制。

## 4. 实测：旁路真的会错绑（不是"代码看起来会"）

同一套用例（`F:\软件开发\TensorLab\.tmp\k13\g1\`，文件四元组见 `k13-g1-samename.md` §1）：

| 路径 | 触发的代码位置 | 修前结果（冻结 exe `C6BAF980…`） | 正确值 |
|---|---|---|---|
| `solverX`：`y = h(v)`（VM 直调） | `runner.rs` 的 invoke（非 Closure） | `G1_DIRECT 203` | `103` |
| `solverY`：`y = feval(h, v)` | D3（`descriptor.rs:342`）+ D4 | `G1_FEVAL 203` | `103` |
| `solverZ`：`c = cellfun(h, {v}); y = c(1)` | C2 + D2 | `G1_CELLFUN 203` | `103` |

运行四元组（冻结基线 exe，`out_pre\`）：

```
EXE_SHA256 = C6BAF9809B468271FF43868B8CEC6C66D0B9D068C38F516868F33F310CCDDAAD
EXE_BYTES  = 180750848   EXE_MTIME = 2026-12-08 22:06:05.311
EXIT       = 0
STDOUT     bytes=58 LF=5 CR=0 sha256=1B5DC2F3F18230262F158A7FCB49319CC42D57E3AB89290CADAAD3BEF78AFF66
STDERR     bytes=14 LF=1 CR=0 sha256=F0C5FCD1988DD2E8B795FE754CBCD640356DDE8CF2DFF603EC700B905E692F98
```

判据行（dump，诊断 exe，`out_dump\stderr.txt`；`TABLE unit=0 slot=2 func=fnA src=0` 为 B 单元槽位表）：

```
K13DUMP CALL unit=0 id=2 local=true callee=fnA
K13DUMP CALL unit=0 id=2 local=true callee=fnA
K13DUMP CALL unit=0 id=2 local=true callee=fnA
```

⇒ 三条路径各打一条，**全部** `id=2`、`local=true`、`callee=fnA`，与三条 `203` 一一对应。

另一条与 D 直接相关的观察（同一 dump，`k13-g1-samename.md` §3 有全文）：`unit=0` 的槽位序在多次编译中**不稳定**（`slot=0` 依次是 `solverX` → `solverY` → `solverZ`），`slot=2 func=fnA` 始终不变 ⇒ **槽位号是每次编译的局部编号**。任何"按编号保证一致性"的修复都不可行。

## 5. B 阶段能覆盖 / 不能覆盖

- **能**：`bound_function` 指向的槽位在**执行单元里不存在**（`local=false`）⇒ 可以在 D1/D2/D3/D4 统一加"本地存在性"检查后拒绝或改走按名解析。
- **不能**：槽位存在且 **name 相同**（本单 G1 场景）⇒ name 校验通过，错绑照旧。**G4 与 G1 在判据上同源：只有单元身份（D）能分开这两者。**

## 6. 若要改代码：先设计后实现（未做，符合规定）

任何对 C1–C4 / D1–D4 的修改都属于 **`third_party\runmat` 越层改动**，按既有规则必须先出设计并报批：

1. `.before` 四元组（每个将改文件：bytes / LF / CR / sha256，本文件 §2/§3 已给 sha256，**改前须重新采集一次**）。
2. vendor patch 编号（P10 方案，`docs\review\...\vendor-patches\`）。
3. 原子替换：`*.new` → 自检（`ROUNDTRIP_EQUAL_TO_SRC`）→ `Move-Item -Force`。
4. `cargo run -p xtask -- layers` 违规数 = 0（并同时写明"门禁看不见 third_party"，§0 第 4 条）。

本轮**没有**修改任何文件：`third_party\runmat` 仍是回退后的干净状态（`runner.rs` = 92,170 B / `22C529FBBDF8B614EAE429E97196881DB5C4BE32035406890EAB07F213119C6A`）。

## 7. 未完成项（如实登记）

| 项 | 状态 | 原因 |
|---|---|---|
| 改后运行（B/D 落地后三条路径应变成显式错误或 `103`） | **未做** | 修复未实现，需要构建窗口 |
| plotting 旁支（`properties.rs:3648`、`fsurf.rs:1039`）是否真的会以 `bound_function` 直调 | **未核** | 需要构造绘图回调句柄用例；本轮不扩范围（Leader 要求"只做记录，不要额外实验"） |
| `memoize.rs:1008/1129/1199` 对 `bound_function` 的相等比较是否会把不同单元的同名句柄判为同一缓存键 | **未核** | 未读取上下文；属 D 落地后必须复查的点 |

## 8. 结论

**GO-WITH-RISK（枚举完成且旁路已实测；修复未做，等构建窗口）** —— 降维点 4 处（C1–C4）、id 直调点 5 处（D1–D5）、跨进程载荷入口 2 处（P1–P2）；`feval` 与 `cellfun` 两条旁路在冻结 exe 上稳定复现同名跨单元错绑（`203` vs `103`，无诊断）。

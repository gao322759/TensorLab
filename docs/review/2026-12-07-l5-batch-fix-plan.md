# L5 三条前置的「只读修复方案」与构建成本评估（不落代码）

- 时间：2026-12-07 18:11–18:2x（构建窗口内，Leader 指定只读任务）
- 作者：runtime-lead
- **本文件不伴随任何源码改动**；所有结论来自读码与已有的只读 grep，**未跑 cargo / runmat / MATLAB / node**（当前可用内存 354 MB，红线）
- 涉及单：`TL-L5-RUN-PATH-STALE-SLOT`、`TL-L3-CELL-NEWLINE-SEPARATOR`、`TL-L5-DEBUG-STRING-LEAK`（看板 `blocked by` 前者，实现上互不依赖，见 §3）
- 不在本批：`TL-DISPLAY-ANS-BLOCK`（只做取证、不写实现，不需要构建窗口）

## 0. 一句话结论

**三条都必须改内核，三条的"下游重编集合"完全重叠 ⇒ 必须并成 1 个构建窗口一次打完**；分三次打等于把一次全链重编放大到 3 次（今天是 65 分钟级的投入，窗口是这轮最贵的资源）。改动点合计 **8 个文件、9 处**，其中 2 处是"必须先确认再动手"的推断项（已在下文标注）。

## 1. 逐条改动点清单（文件 + symbol + 改什么，一句话级）

### 1.1 `TL-L5-RUN-PATH-STALE-SLOT`（run 路径失败前已赋值语句回显成 0）

**根因（读码，比任务里的线索更精确一层）**

1. `runmat-core/src/session/compile.rs:1275-1318` `prepare_variable_array_for_execution` 每次执行前把 `self.variable_array` **整体重建为 `Value::Num(0.0)` 占位**，只把 `workspace_values` 里已有的变量填回去。新变量（本例的 `x`）在新字节码里拿到的是**占位 0**。
2. `session/run.rs:851` 调它；`:1541-1553` `interpret_with_context` → `runmat_vm::interpret_with_vars_in_context(bytecode, &mut self.variable_array, …)`。
3. VM 侧 `runmat-vm/src/interpreter/runner.rs:59-62` `sync_initial_vars(initial, vars)` 是**唯一的回写点**，且**只在 `run_interpreter_inner` 成功走到末尾时**调用（`:1131`，紧接 `Ok(InterpreterOutcome::Completed(vars))`）。错误经 `?` 提前返回 ⇒ **`self.variable_array` 里的 `x` 仍是占位 0**。
   - 读码推断（**实现前必须确认**）：VM 内部持有独立 `vars`（`:566` `InterpreterState::new_in_context(bytecode, initial_vars, …)` + `:1131` 才回写），即"执行期写的是 VM 局部数组，session 数组只在成功时被覆盖"。`InterpreterState::new_in_context` 的 clone 位置我**没有逐行读**，标为待确认项 T1。
4. 回显读的是**同一个 stale 数组**：`session/run.rs:1114-1141`（`result_value` 兜底，`:1123/:1129/:1136` 读 `self.variable_array[var_id]`）与 `:1342-1385`（P7 过滤之后，`:1376` `self.variable_array.get(var_id)`）。
5. **P7（`TL-L5-NO-FAKE-ECHO`）修的是"该不该打印"，没修"打印的值对不对"**：`:1332-1340` 用 `runmat_vm::take_updated_workspace_assigned_report()`（定义 `runmat-vm/src/runtime/workspace.rs:218-220`）拿到 **`report.ids`（只有 id，没有值）**，据此跳过"没写过的槽"（`:1370-1374`）。所以现状是：**槽确实写了（`x` 在 report 里）⇒ 通过过滤 ⇒ 但值从 stale 数组取 ⇒ 打印 0**。这正是 `x = 0` 的精确成因。

**改动点（两个候选，取一）**

| 方案 | 文件:symbol | 改什么 | 评价 |
|---|---|---|---|
| **F1（推荐，改根因）** | `runmat-vm/src/interpreter/runner.rs`：`run_interpreter_inner`（`:598` 起）+ `sync_initial_vars`（`:59`） | 把"成功末尾回写"改成"**无论 Ok/Err 都回写**"（抽一个 inner 函数，外层 `let r = inner(...); sync_initial_vars(...); r`），使失败时 `self.variable_array` 也持有失败前已完成的写入 | 一行语义修正即让回显拿到真值；**但改了 `variable_array` 在失败后的语义**（见 §5 影响面 R1） |
| F2（保守，只改回显） | `runmat-vm/src/runtime/workspace.rs`（`WorkspaceAssignedReport`）+ `runmat-vm/src/interpreter/runner.rs` + `runmat-core/src/session/run.rs:1332-1385` | 让 assigned report 带 `Vec<(usize, Value)>`（失败时由 VM 自己快照），回显只从报告取值，不动 `variable_array` | 全局语义零变化；但要新增载荷 + 跨 crate 传值，改动面比 F1 大，且与"L0 载荷契约"邻近（**须确认 `WorkspaceAssignedReport` 是否属冻结契约**，T2） |

> 建议：**F1**。理由：MATLAB 的语义本来就是"失败前的赋值留在工作区"，F1 是朝 MATLAB 靠，不是在迁就输出。F2 只在 T2 确认为冻结契约时启用。

**F1 的连带确认（任务验收第 7 条要的清单）**：失败后 `variable_array` 会含"部分写入"值，读它的地方必须逐个核对是否在 `error.is_none()` 保护内。已定位的读点：
- `session/run.rs:1200/:1210-1260`（workspace_values / bindings 重建）——在 `if error.is_none()` 内（`:1177`）✔ 不泄漏
- `session/run.rs:1301-1324`（`NeedsFallback` 取"最后一个非 0 值"）——**不在** error 保护内，但产物最终被 `:1354` 的失败门挡住 ✔（不打印）
- `session/run.rs:1308-1309`、`:1376`（回显）——就是本次要修的对象
- `session/run.rs:1548`（传给 VM）、`session/workspace.rs:38`（clear）、`session/mod.rs:67`（字段定义）
- `session/run.rs:1555-1575` `abi_workspace_upserts` 读的是 `workspace_values`，**不读 `variable_array`** ⇒ ABI 侧不受 F1 影响（但反过来说：失败前的赋值**仍不会**出现在 ABI/IPC 工作区里，这是 F1 之后剩下的**第二层缺口**，要不要一并修需 Leader 裁，见 §5 R2）

### 1.2 `TL-L3-CELL-NEWLINE-SEPARATOR`（换行不能当 cell/矩阵行分隔符）

**改动点：1 个文件、2 个函数**（同一文件相邻，一次改完）

- `runmat-parser/src/parser/expr.rs:648-674` `parse_cell`：行内只认 `,`（`:661`）分隔列、行只认 `;`（`:665`）。遇到 `Newline` 时 `while consume(Comma)` 退出、`consume(Semicolon)` 失败 ⇒ `:668` `break` ⇒ 返回 `Cell` ⇒ 调用方 `:553` `consume(RBrace)` 失败 ⇒ 打印 `:555` 的 `expected '}' to close cell literal`。**任务里那条报错文本就是这一行产生的，已对上**。
  → 改：把 `Newline` 视作与 `;` 等价的行分隔（`if consume(Semicolon) || consume(Newline) { skip_newlines(); continue; }`），并处理行尾换行后紧跟 `}` 的情形。
- `runmat-parser/src/parser/expr.rs:577-638` `parse_matrix`：**这里是个更严重的、任务里没写的静默错误**——`:591-593` `if self.consume(&Token::Newline) { continue; }` 把换行当成**列分隔**，所以 `x = [1 2⏎ 3 4]` 会被解析成 **1×4** 而不是 MATLAB 的 **2×2**。⇒ 不报错，但形状错，数值也对不上。**必须与 cell 一并修**，否则只修 cell 反倒让"矩阵换行"这种更常见的写法继续静默错。
  → 改：`Newline` 改为行分隔（等价 `;`），并保留"运算符结尾⇒续行"的语义（`[1 +⏎ 2]` 不得被拆成两行）。
- **回归风险（必须实跑的 4 组）**：`a = 1⏎b = 2`（语句分隔不受影响）、`x = [1 2⏎ 3 4]`（2×2）、`[1 +⏎ 2]`（续行仍成立）、函数调用跨行 `plot(a,⏎ b)`。第 3 组是本条最大的回归风险点，取决于 lexer 是否已在换行前做了续行合并（`runmat-lexer` **我未读**，标为待确认项 T3）。

### 1.3 `TL-L5-DEBUG-STRING-LEAK`（11 条报错泄漏 Rust Debug 串）

**改动点：6 个文件、7 处**（全部在 `runmat-runtime/src/builtins/**`，已 `Test-Path` 逐个核实存在）

| 文件（相对 `runmat-runtime/src/builtins/`） | 行 | 现状（原文） |
|---|---|---|
| `array/indexing/find.rs` | `:784` | `"find: unsupported input type {:?}; expected numeric, logical, or char data"` |
| `common/tensor.rs` | `:260` | `"{name}: unsupported input type {:?}; expected numeric or logical values"`（`:578` 另有一条 `{:?}` 同类，**一并核**） |
| `math/elementwise/real.rs` | `:163` | `"unsupported input type {:?}; expected numeric, logical, or char input"` |
| `math/ode/common.rs` | `:239` | 待逐条确认（grep 该文件内未见裸 `{:?}`，可能是 `{value:?}`/`format!("{err:?}")` 形态） |
| `common/linalg.rs` | `:198` | 同上，待确认 |
| `control/pzmap.rs` | `:279` | 同上，待确认 |

→ 改：把 `{:?}` 换成 MATLAB 类名，**复用 `common/validation.rs:2220` 的 `class_name_for_value` 范式**（任务给的范式，行号未核）；不要每处手写特例串。§"待确认"：ode/linalg/pzmap 三处的实际格式化形态要先读出来（3 处，纯读，不涉及构建）。

**风险（这条比另两条更容易踩）**：这些 message 很可能被既有测试断言到（`crates/tl-*` 或 runmat 自身单测）。**改文本 ⇒ 既有断言变红 ⇒ 但验收禁止"改测试期望迁就实现"** ⇒ 需要在改前把这些断言找出来，判断它们是"断言了 Debug 串"（错，该改）还是"断言了前缀/identifier"（不动）。这一步必须在构建窗口内先做只读 grep，否则改完发现要改测试就白烧一次构建。

## 2. 重叠判定：三条互不重叠，但**下游重编集合完全重合**

| 条 | 改动 crate | 性质 |
|---|---|---|
| RUN-PATH-STALE-SLOT | `runmat-vm`（+ 可能 `runmat-core`） | 失败路径回写 / 回显取值 |
| CELL-NEWLINE | `runmat-parser` | 字面量行分隔解析 |
| DEBUG-STRING-LEAK | `runmat-runtime`（builtins） | 报错文本 |

- **同一函数 / 同一 MIR 结构**：无重叠。三条改的是三个不同 crate 的不同符号，**不存在互相返工**（不会出现"改 A 把 B 的修改覆盖掉"）。
- **顺序上有一条真实依赖**：`DEBUG-STRING-LEAK` 在板上 `blocked by RUN-PATH-STALE-SLOT`——但那是**证据依赖**（都要新 exe 才能出改后原文），不是代码依赖。⇒ 允许同一窗口内一起改、一起构建，然后按板上顺序先关 A 再关 C。
- **结论**：三条可以、且应该一次改完再构建。

## 3. 构建成本估计

**依赖方向（由读码 import 关系确认；没跑 `cargo tree`，构建窗口内禁止）**：
`runmat-parser` → `runmat-hir` → `runmat-vm` → {`runmat-jit`, `runmat-native-executor`, `runmat-native-codegen`, `runmat-accelerate`} → `runmat-core` → `tl-kernel` → `tl-*` → `tensorlab` exe；`runmat-runtime` 位于 `runmat-vm` 之下（vm 直接用 `runmat_runtime::*`）。

⇒ **改最低层的 crate，等于把整条链重编一遍**：

| 只改这一条 | 重编起点 | 重编范围 | 量级（对照今天实测） |
|---|---|---|---|
| DEBUG-STRING-LEAK | `runmat-runtime` | 几乎全链（仅 parser/hir 可复用） | **≈ 全量**，与今天"阶一 65 分钟"同量级（`-j 1` 更慢） |
| CELL-NEWLINE | `runmat-parser` | 全链（parser 之上全部） | ≈ 全量 |
| RUN-PATH-STALE-SLOT | `runmat-vm` | vm 之上半条链 + `runmat-core` | 大致同量级（vm 是编译量最大的几个 crate 之一） |

**结论（这条直接决定窗口怎么排）**：
1. 三条里**只要有一条落在 `runmat-runtime` 或 `runmat-parser`，本来就接近全量重编**；所以"再顺手改另外两条"的**边际成本接近 0，但分三次做就是 3× 全量**。
2. ⇒ **一次窗口、三处改完、一次 link**。若必须分批，唯一划算的分法是"不含 `runmat-runtime` 的那两条先做"，但 `DEBUG-STRING-LEAK` 是三条里唯一 `blocked by` 别人的，分批反而更慢。
3. **最大风险不在编译时长而在 link**（今天可用内存最低 354 MB）：`-j 1` + 单 link 是硬要求；建议窗口内按 `runmat-runtime`（改完立即 `cargo check -p` 无下游语义）→ `parser` → `vm/core` 的顺序改，最后**一次** build。

## 4. 有没有哪条其实不用改内核？

**没有。三条全部落在内核**（`runmat-parser` / `runmat-vm` / `runmat-runtime` 都是 `third_party/runmat` 里的 crate）：
- RUN-PATH-STALE-SLOT：根因在 "VM 只在成功时回写 + session 回显读 stale 数组"，纯 Rust；
- CELL-NEWLINE：解析器 Rust；
- DEBUG-STRING-LEAK：任务给的 6 个文件全部 `Test-Path` 为真、全在 `runmat-runtime/src/builtins/**`，`toolbox/**` 零命中（toolbox 侧已 grep 过）。
- 唯一"随时可做、不占构建"的是 `TL-DISPLAY-ANS-BLOCK`（只取证），但它**不在本批**，且当前 354 MB 内存下连 MATLAB 也不许起。

## 5. 风险与待确认项（实现前必须解决，否则又是白烧窗口）

| 编号 | 项 | 为什么关键 |
|---|---|---|
| T1 | `InterpreterState::new_in_context` 是否在 `:566` 处 clone `initial_vars`（我只确认了"`:1131` 才回写"这一点） | F1 的整个前提 |
| T2 | `WorkspaceAssignedReport` 是否属于冻结载荷契约 | 决定选 F1 还是 F2 |
| T3 | `runmat-lexer` 是否已把"换行前有运算符"合并成续行 | 决定 §1.2 的回归风险大小 |
| T4 | `ode/common.rs:239`、`common/linalg.rs:198`、`control/pzmap.rs:279` 的实际格式化形态（grep 裸 `{:?}` 未命中这 3 行） | 影响改动点计数（7 处 vs 更少） |
| R1 | F1 让失败后 `variable_array` 含部分写入 ⇒ 需要 §1.1 那份"读点清单"逐条核对 | 任务验收第 7 条 |
| R2 | 即使 F1 修好回显，**失败前的赋值仍进不了 `workspace_values`/ABI**（`:1177` 的 `if error.is_none()` 门）⇒ `who`/IPC 工作区看不到 `x`。**这是第二层缺口，不在本单验收内，但不能假装不存在** | 要不要一并修需 Leader 裁 |
| R3 | **`third_party/runmat` 的 crate 不是 workspace 成员** ⇒ `cargo test -p runmat-vm` 之类跑不了；改 vm/parser/runtime 后**没有直接单测入口**，只能靠 `crates/tl-interpreter` 集成测试 + 新 exe 探针兜 | 直接影响验收方式，也意味着"改坏了要下一次全量才看得见" ⇒ 更要在同一窗口内把三条一起改、一次验 |
| R4 | DEBUG-STRING-LEAK 改文本可能撞既有断言（禁止改期望迁就实现）⇒ 需改前只读 grep 出断言清单 | 否则可能改完即红 |

## 6. 给 Leader 的排期建议（一句话）

窗口一到：**同一轮内按 `runmat-runtime`(11 条文本) → `runmat-parser`(cell+matrix) → `runmat-vm`(+core)(失败回写) 顺序改，`-j 1`，只 link 一次**；改前先做 T1–T4 四项只读确认（都在 10 分钟内），改后一次出 exe，再按板上顺序先验 A（4 组场景 + 回归）再验 C（11 条改前/改后 + MATLAB 对拍）、最后验 B（4 组回归 + canary）。

## 7. 附注：本次只读任务的边界与披露

- 本文件是**新建文件**；除 Leader 18:10 明确要求的那条 id 冻结说明（已写进 `docs/review/2026-12-07-argdefault-trailing-attribution.md` §8.14）外，**本条任务期间未改任何既有文件**。
- 未跑任何 cargo / runmat / MATLAB / node；内存量测与 `Test-Path`/`Get-ChildItem`/`Get-FileHash` 之外无进程。

## 8. 纪律补充（Leader 2026-12-07 18:20 裁定，实施时必须遵守）

### 8.1 硬规则：证据文件只增不改

> **证据文件（CSV / 日志 / 原始输出）只增不改。** 需要说明时间点，就新增旁注文件，**不改原文件字节**。

原因（Leader 给出的两条，必须记住）：
1. **CSV 首行是列头**，加一行普通文本会让它不再是合法 CSV，任何按列位取数的脚本立刻错位或报错；
2. 这些 CSV 是**已登记指纹的原始证据**，字节一改，此前登记的三元组（sha/字节/mtime）全部失效——从"有两个原始证据文件"退化成"有两个被改过的文件"，事后复核无法解释。

### 8.2 93 处 docs 命中的处置（改动方向已批准）

| 类别 | 文件 | 处置 |
|---|---|---|
| 原始证据 CSV（61 处） | `review/2026-12-07-internal-error-scan-evidence/leak-scan-raw.csv`、`leak-scan-leaky.csv` | **一个字节都不动**；改在**同目录新增旁注** `ANNOTATION-时间点.md`，写清"build3 之前的改前基线 + 11 条文本已改 + 改后原文见 <新报告>"，并把两份 CSV 的 sha 抄进旁注，做到"旁注 + 未改动 CSV"互相锁死 |
| 叙述型 Markdown（28 处） | `internal-error-leak-scan.md`(17)、`logs-2026-12-06-baseline/toolbox-report.2026-12-07-baseline.md`(11)、本文件(3) | **可就地加标注行**："以下为 build3 之前的原文记录" |
| 他人域 Markdown（1 处） | `docs/sicpvt/stage-02-report.md` | **不动**（"当时观察到的事实"）；只需确认 `mldivide: unsupported input type SparseTensor` 是 `Display` 还是 `{:?}` 形态，**确认结果写进实施结果一节（一句话）** |

### 8.3 实施时必做的两项对照

1. **abnormal 桶 before/after**：同一份用例集、同一 runner、**只换 exe**，比 `PASS/WARN/FAIL/KNOWN/SKIP` 五个桶的条数。**分桶分布有任何变化必须先报 Leader，不许自行判断"是否合理"**——分桶一动就说明有东西在按错误文本匹配，那是一条未登记的隐式依赖。
2. **R4 断言面**：13 处 `contains` 前缀断言全绿；前缀一个字不动（其中 8 处是别的 builtin 复用同一前缀）。

### 8.4 已锁定的两份原始证据指纹（2026-12-07 18:2x 只读取得，供旁注引用）

```
leak-scan-raw.csv     sha256 = 56B0B9F27BC81EC1E1F9705771433CD7BF6D49586808EEDF97CA2B82626F9C13
                      bytes  = 448,567    mtime = 2026-12-07 11:57:58
leak-scan-leaky.csv   sha256 = 51924FEC900F1E4E7E35AD0F8F6BACB7C3F0950FCDAC319C397B5EC5A2D535BF
                      bytes  = 17,423     mtime = 2026-12-07 11:58:10
```

### 8.5 时序（Leader 锁死，不许提前动手）

阶段一 exit → Leader 核 exe 三元组 → 阶段二 `cargo test` 5 targets `-j 1` → 核 `36 passed / 0 failed / 1 ignored` → **Leader 发令** → 才改代码。中间任何一步红，先报 Leader。

### 8.6 旁注文件已建立（2026-12-07 18:2x，早于 build3，按 Leader 18:21 令「路径先定死、旁注可提前建」）

- 文件：`docs/review/2026-12-07-internal-error-scan-evidence/ANNOTATION-时间点.md`
- 指纹：**39 行 / 3,397 B / sha256 `DAA1A064DE9ABE1075F72FBC85BE32FE55D851FD4886E9DC24A280B453E09EAC`**
- 内容要点：① 声明两份 CSV 为 build3 之前基线、字节未动；② 抄入两份 CSV 的 sha/字节/mtime 与复核方式；③ "证据文件只增不改"规则与两条理由；④ 改后报告路径由 Leader 预先定死为 `docs/review/2026-12-07-debug-string-leak-after.md`，旁注中写作"**（待生成，build3 之后）**"从而不构成悬空引用；⑤ 自身指纹无法写进自身，登记于本节。
- 建立时机说明：**在改动生效前落地** ⇒ "这两份 CSV 是 build3 之前的基线"当场成立，不需要事后追认。

### 8.7 计划文件的版本指纹（供"计划改过几版"事后核对）

| 版本 | 时间 | 行数 | 字节 | sha256 | 变更 |
|---|---|---|---|---|---|
| v1 | 2026-12-07 18:16 | 85（口径 A） | 14,791 | `BFD53E833C8B951A346F601254D8A0BA79BC8C526FD3D489273D1FAE7C6924FD` | 初版（三条方案 + 构建成本） |
| v2 | 2026-12-07 18:20 | 113（口径 A） | 17,717 | `2198F491445FC27104123A5A3207CC33C04E6F4BD3D6F5DC7F3DE4457B65639E` | 增 §8 纪律补充（CSV 只增不改 + 93 处三分法 + CSV 指纹） |
| v3 | 2026-12-07 18:2x | **179（口径 B）** | 19,264 | **不写（自指必失效，见下方注）** | 增 §8.6 旁注落地 + §8.7 版本指纹表；**实施结果一节待改码后追加** |

> **为什么 v3 一行不写 sha**：在本文件里记录本文件自身的 sha，写入动作本身就会改变它——记下的那一刻即为假。**旁注文件同理**（`ANNOTATION-时间点.md` 的自身指纹也存在这个悖论）。处置：**v1/v2 的历史指纹照记（它们已冻结，可核对）；v3 及之后各版本、以及旁注的指纹，一律登记在向 Leader 的回报里 + 实施结果一节**，不在被登记文件内部自述。校验方式不变：`Get-FileHash` 重算比对，含中文文件请用 `[IO.File]::ReadAllText` + `\n` 计数以避免编码口径差。

> **行数口径必须标注，否则事后对不上账**：口径 A = PowerShell `(Get-Content $f).Count`；口径 B = 直接数 `\n` 后 +1（含末行，`[IO.File]::ReadAllText` + 正则）。两者在含中文长行时会给出**不同**数字（v3 用 B 量是 179，用 A 量会偏小）。**以后引用行数一律注明口径**；比对时只比同一口径，或干脆只比 `bytes + sha256`（这两个不受编码/换行口径影响）。

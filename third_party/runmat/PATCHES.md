# third_party/runmat — vendored fork 补丁清单（PATCHES.md）

> 本文件是 vendored RunMat 内核（`third_party/runmat`）的**唯一可读补丁清单**。
> 入库前由 `numeric-core-lead` 于 2026-12-02 编写；用途：上游升级时据此重放/复核本地改动。
> 约束：本文件只记录**实读确认**的补丁；未穷举部分在第 4 节显式声明，不做补全推测。

## 1. 上游基线与规模

| 项 | 值 | 依据 |
|---|---|---|
| 上游仓库 | `runmat-org/runmat`（Apache-2.0 / MIT，见 `docs/attribution.md`） | `docs/attribution.md:12` |
| 上游 commit（基线） | `a26ec81abb2f42ad71b6983c136f7e701ecb367a` | 每个 crate 内 `.cargo_vcs_info.json`，实读 `runmat-core/.cargo_vcs_info.json`：`{"git":{"sha1":"a26ec81abb2f42ad71b6983c136f7e701ecb367a","dirty":true},"path_in_vcs":"crates/runmat-core"}` |
| `dirty` | `true`（**本地相对该 commit 有未提交改动**） | 同上 |
| crate 数 | 46（46 个 `*/Cargo.toml`，46 个顶层目录） | `ls -d */ \| wc -l` = 46 |
| `.rs` 文件数 | 3,272 | `find . -name "*.rs" \| wc -l` |
| Rust 代码行数 | 1,592,154 | `find . -name "*.rs" -print0 \| xargs -0 cat \| wc -l` |
| 体积 | 65 MB | `du -sh .` |
| 挂载方式 | 根 `Cargo.toml:60-106` 的 46 条 `[patch.crates-io]` 全部指向本目录 | `Cargo.toml:60`（`[patch.crates-io]`）、`:66`（runmat-builtins）、`:69`（runmat-core）、`:98`（runmat-runtime）、`:105`（runmat-value） |

**溯源局限**：本目录**不含 `.git`**（`ls -a third_party/runmat` 无 `.git`），因此无法在本地 `git diff` 出精确补丁；`dirty:true` 只能证明「有改动」，不能给出改动集合。第 2 节清单是通过**源码内注释标记 + 已知缺陷编号**逐个实读确认的。

## 2. 已确认的本地补丁

> 行号均为本目录当前文件实读值；`canary` 指能覆盖该补丁行为的回归测试文件（TensorLab 侧或 RunMat 侧）。

**与 `07-build-repro.md` §2.3.3 的行号偏移（两边原始数字均保留）**：07 报告记 K34 在 `runmat-lexer/src/tokenizer/mod.rs:41-45`、K41 在 `runmat-hir/src/lowering/ctx.rs:2676-2699`；本次逐行实读为 K34 `:36-71`、K41 `:2681-2744`。**存在偏移，因上游文件已变或之前为近似值**——本文件以本次实读为准，07 报告数字不改写，升级时以「含 `TensorLab fork`/已知缺陷描述的语义块」定位，勿只认行号。

### P1 — K34：尾随点浮点吞掉元素级算子

| 项 | 内容 |
|---|---|
| 文件:行号 | `runmat-lexer/src/tokenizer/mod.rs:36-71`（注释 :36-40，判定 :41-61，产出/续扫 :62-71） |
| 动机 | logos 的 Float 正则允许「有小数点无小数位」，导致 `x.^2.*y` 被 lex 成 `Float(2.)` + `*`（矩阵乘）而非 `Integer(2)` + `DotStar`，矩阵输入结果错误（`docs/gaps.md:89` K34） |
| 改动前 | `2.*y` → `[Float("2."), Star, Ident]`；`x.^2.*y` 中 `2.*` 被解析为矩阵乘 |
| 改动后 | 当 Float 词素以 `.` 结尾且紧跟 `*` `/` `\` `^` 时拆为 `Integer` + 对应 `Dot*` 算子（:41-61），并 `lex.bump` 消费算符字符；`2.`（后无算符）仍是单个 Float（:36-40 注释 + 测试锁定） |
| canary | `third_party/runmat/runmat-lexer/tests/operators.rs:42` `trailing_dot_float_does_not_swallow_elementwise_operator`（断言 `2.*y`→`[Integer, DotStar, Ident]`、`x.^2.*y`、`3./4`、`2.^2`，以及 `x = 2.` 保持 Float） |
| 备注 | 该补丁块本身**没有** `TensorLab fork` 字样，是靠 `docs/gaps.md:89` 的「[已修复] … `tokenize_detailed` 后处理」描述与源码逐字比对确认的 |

### P2 — K41：匿名函数多输出转发

| 项 | 内容 |
|---|---|
| 文件:行号 | `runmat-hir/src/lowering/ctx.rs:2681-2744`（注释 :2681-2685，`forwards_outputs` 判定 :2686-2689，if 分支 :2690-2744；`else` 自 :2745） |
| 动机 | MATLAB 匿名函数把调用方请求的输出数转发给函数体中的直接调用，故 `f = @(x) deal(x,2); [p,q] = f(7)` 合法；修复前匿名体固定按 1 输出 lowering，`deal` 报 `deal: the number of outputs must match the number of inputs` |
| 改动前 | 匿名体恒按 `RequestedOutputCount::One` lowering，直接调用型函数体拿不到调用方 nargout |
| 改动后 | 若函数体是 `FuncCall`/`DottedInvoke`（:2686-2689），则定义局部 `nargout` 绑定，按 `RequestedOutputCount::CurrentFunctionNargout` lowering 函数体（:2697-2700），并拼成 `[__anon_out{1:nargout}] = body` 形式（:2701-2744） |
| canary | `crates/tl-kernel/tests/k41_anonymous_multioutput.rs`（文件头 :1-7 记录该语义；用例 `k41_anonymous_body_forwards_requested_outputs`、`k41_anonymous_single_output_still_works`、`k41_anonymous_too_many_outputs_reports_error`，见该文件 `#[test]` 列表） |
| 备注 | 该补丁块同样未写 `TensorLab fork`，靠 `crates/tl-kernel/tests/k41_anonymous_multioutput.rs:3-6` 的缺陷描述与源码比对确认 |

### P3 — 动态编译函数的静态分析诊断降级（`TensorLab fork` 标记）

| 项 | 内容 |
|---|---|
| 文件:行号 | `runmat-core/src/session/run.rs:205-232`（注释 :205-210，`fn downgradable_static_analysis` :211-218，使用点 :219-232） |
| 动机 | 源码注释原文：「MATLAB-compatible m-code frequently relies on patterns (varargin/nargin, permissive operand typing) that the MIR static analysis flags as errors even though the VM enforces the real semantics at run time」→ 对**动态编译**的函数，把启发式静态分析错误降级为非阻断，让这类 m 代码能执行；真正的语法/lowering 错误仍照常失败 |
| 改动前 | MIR 静态分析的 `Error` 级诊断一律阻断函数编译（`Could not compile function source '…'`） |
| 改动后 | `downgradable_static_analysis` 命中以下任一即**不**计入阻断：code 以 `RM-MIR` / `RM-TYPE` 开头，或 message 含 `may be read before` / `proven operand value category` / `brace indexing requires a cell-like value` / `operator is not defined`（:211-218）；仅剩的非降级 Error 才报 `RunMat:FunctionCompileError`（:219-232） |
| canary | **无专用 canary**。检索 `crates/*/tests/*.rs` 对上述 message 的引用，仅 `crates/tl-kernel/tests/kernel_canaries.rs:596` 命中 `brace indexing requires a cell-like value`，但那一处是 **K24 负向看门狗（断言该错误仍会出现）**，与本补丁方向相反，**不能**作为本补丁的回归证据。间接覆盖：`docs/gaps.md:88`（K33）记录的「新增文件触发目录级 lowering 随机失败 + 错误归属漂移」是促使本降级的现场证据，但无独立测试名 |

### P4 — MIR 数据流：varargin/varargout/nargin/nargout 隐式绑定视为已赋值（`TensorLab fork` 标记）

| 项 | 内容 |
|---|---|
| 文件:行号 | `runmat-mir/src/analysis/dataflow.rs:527-544`（注释 :527-530，收集 `body.abi.*` :531-544） |
| 动机 | 源码注释原文：「ABI-provided implicit bindings (varargin/varargout/nargin/nargout) are initialized by the call prologue, so they must be treated as definitely-assigned at function entry even though they are not ordinary parameters/outputs」 |
| 改动前 | 初始事实只把 `Parameter` / `Capture` 视为已赋值，`varargin` 等在入口被判 `Unassigned` → 产生「may be read before it is assigned」类误报（进而被 P3 降级或阻断） |
| 改动后 | 把 `abi.varargin` / `abi.varargout` / `abi.implicit_nargin` / `abi.implicit_nargout` 收集进 `implicit_bindings`（:531-544），入口初始化时按 binding 命中即 `assigned = true`（:545-552） |
| canary | **无专用 canary**。`third_party/runmat/runmat-mir/tests/lowering.rs` 提到 `implicit_nargin/nargout`（上游自带测试，非本补丁专属）；TensorLab 侧仅 `crates/tl-kernel/tests/k36_classdef_canary.rs:112` 的 classdef `nargin` 用例间接依赖该路径，未单独锁死 |

### P5 — MIR 引擎：隐式绑定注入具体 value fact（`TensorLab fork` 标记）

| 项 | 内容 |
|---|---|
| 文件:行号 | `runmat-mir/src/analysis/engine/state.rs:87-150`（注释 :87-89；收集 `implicit_cell` :91-97、`implicit_scalar` :98-104；注入分支 :109 / :122，局部循环延伸到该段结束约 :150） |
| 动机 | 源码注释原文：「seed ABI-provided implicit bindings with concrete value facts so that `varargin{...}` is recognized as cell indexing and `nargin`/`nargout` behave as numeric scalars」（若仍按 unknown 处理，`varargin{...}` 会被静态分析判为非 cell 索引 → 触发 `brace indexing requires a cell-like value`） |
| 改动前 | `varargin`/`nargout` 等绑定只有 unknown fact，花括号索引与标量运算被静态分析误判 |
| 改动后 | `varargin`/`varargout` 注入 `ValueFact::proven(Cell(..))`（:109 起），`nargin`/`nargout` 注入标量 fact（:122 起） |
| canary | **无专用 canary**；与 P4 同一条现场证据链（K33 / varargin 模式），当前无独立测试名 |

**小结**：8 条补丁 = 5 条有明确 canary（P1/P2/P6/P7/P8）+ 3 条仅靠源码注释标记确认、无专用回归测试（P3/P4/P5）。后者是**已知的回归保护空白**。P7/P8 为本轮（2026-12-07）新增，均为「上游 0.6.2 无对应修复」的语义补齐，不改变上游既有分支行为。

### P6 — K28：`continue` 的循环落点错误（`while`/`for` 的 `loop_targets` 用 `id` 而非 `header_id`；`TensorLab fork` 标记）

| 项 | 内容 |
|---|---|
| 文件:行号 | `runmat-mir/src/lowering/control_flow.rs:237`（`HirStmtKind::While` 分支 `loop_targets: Some((header_id, exit_id))`，**改动前为 `:229` 的 `Some((id, exit_id))`**）、`:318`（`HirStmtKind::For` 分支同形，**改动前为 `:302`**）；对照 `:399`（`ParFor` 分支一直是 `Some((header_id, exit_id))`，改动前 `:374`）；`continue` 的消费点在 `:665-671`（`Goto(continue_target)`）。注释插入导致后续行号 +8/+16 偏移 |
| 动机 | `docs/gaps.md:85`（K28）：循环内 `continue` 使累计量归零（sicem.eddy_axisym 的 q_surf 累计全零根因）。静态根因：`continue` 被 lowering 成 `Goto(loop_targets.0)`，而 `while`/`for` 传的是 `id`——**含本循环语句的那个 MIR 块**，不是循环头 `header_id`。当循环不是块内第一条语句时 `id != header_id`，`goto id` 会重跑循环**之前**的语句（典型 `s = 0; for i = 1:5 …`、`i = 0; while …`），把累计量/循环变量重置 |
| 改动前 | `loop_targets: Some((id, exit_id))`。`s = 0; for i = 1:5; if mod(i,2)==0; continue; end; s = s + i; end` 每次 `continue` 跳回 `id` 重跑 `s = 0`，末值 `s = 5`（应为 9）；若 `continue` 之后当轮无可累加语句则恒为 0（q_surf 全零的直接类比） |
| 改动后 | `loop_targets: Some((header_id, exit_id))`（`while` → 条件测试块，`for` → 迭代推进块），与 `ParFor` 分支口径一致；`continue` 只跳过本轮剩余语句。改动 2 行 + 注释，未触及 K16/K26/K27 等其他语义 |
| canary | `crates/tl-kernel/tests/k28_continue_semantics.rs`（5 例，全数值断言，无 `error.is_none()`）：`k28_continue_skips_only_current_iteration`（`s == 9`）、`k28_continue_does_not_reset_accumulator_to_zero`（`s == 115`）、`k28_nested_loop_continue_targets_inner_loop_only`（`total == 135`）、`k28_while_continue_advances_and_exits`（9 与 5 均须出现）、`k28_continue_never_taken_is_transparent`（`s == 15`） |
| 验证状态 | **未实测**（本次环境无 `cargo`/`rustc`）：「修复前失败」「修复后通过」「workspace 回归」**均未执行/未演示**；待有工具链的环境跑 `cargo test -p tl-kernel --test k28_continue_semantics` 与 `cargo test --workspace -j 2` 回填 |

### P7 — 失败语句不得回显未赋值槽的占位 0（`TL-L5-NO-FAKE-ECHO`，2026-12-07；**team-leader 特批 runtime 落地，非内核 owner 常规路径**）

| 项 | 内容 |
|---|---|
| 文件:行号 | `runmat-core/src/session/run.rs`：新增**执行前清残留报告** `:790-794`、新增**失败侧过滤守卫** `:1326-1340`、**无标签兜底分支失败时静默** `:1350-1356`、回显循环内**跳过未赋值槽** `:1368-1374`、**失败时不产出 `public_value`（切断 `display_events` 兜底打出裸 `0` 的第二条通道）** `:1452-1460`（改动前该回显块为 `:1321-1355`、`public_value` 为 `:1450-1456`） |
| 动机 | 回显块按 `display_var_ids` 逐个槽打印，而 `display_var_ids` 是**静态**的——`runmat-core/src/workspace/emit.rs:249-266` 按 HIR 语句目标收集 `Assign` / `MultiAssign` 的槽，描述「源码要求赋值谁」，**不描述实际是否赋值成功**；未赋值槽的占位值是 `Value::Num(0.0)`（`runmat-vm/src/interpreter/runner.rs:1136` 顶层 `vec![Value::Num(0.0); var_count]`）。于是语句在 store 之前失败时，回显会把占位 0 当结果显示，MATLAB 在同样失败下**一行都不打** |
| 改动前 | 真二进制（`target/debug/tensorlab.exe`，`598A62A1…`）实测：`[x,y,z] = f2file()`（`f2file` 只声明 2 输出）→ stdout `x = 0` / `y = 0` / `z = 0` 且 stderr 报 `semantic function f2file expected 2 outputs, got 3`；`y = error('boom')` → `y = 0`；`[c,d] = nofile_fn_abc()` → `c = 0` / `d = 0` |
| 改动后 | ① 执行前 `take_updated_workspace_assigned_report()` 清掉上一次执行残留的报告（编译期就失败、根本没发布时得到空集 ⇒ 一律不回显，保守方向）；② `error.is_some()` 时取本次 `assigned_ids_this_execution`（随 `WorkspaceStateGuard` drop 发布，出错也 drop，见 `runmat-vm/src/runtime/workspace.rs:159-188`）；③ 回显循环跳过不在该集合里的槽。**成功路径 `error.is_none()` 完全走原逻辑**；失败前**已真实赋值**的槽照旧回显（`x = 1` + `y = error('boom')` → 只打 `x = 1`），比「整段抑制」更贴近 MATLAB |
| canary | **无 in-crate canary**（`runmat-core` 不是 TensorLab 工作区成员：根 `Cargo.toml` `members` 只列 `crates/*`/`apps/*`/`tools/xtask`，其 manifest 是发布态、依赖走 registry + 根 `[patch.crates-io]`，**单独 `cargo test -p runmat-core` 不可执行且会解析到未打补丁的 crates.io 版本**）。**跨 crate canary = `crates/tl-kernel/tests/no_fake_echo_semantics.rs`（6 例）**：`tl-kernel` 是唯一允许 `use runmat_core` 的工作区成员，直接调 `runmat_core::execute_text_request_for_testing` 断言**语义**——「失败 ⇒ `SessionExecutionResult.value` 必须为 `None`」（该字段来自 `ExecutionOutcome.flow` 的 `durable_workspace_value()`，即 `public_value` 公共取值口），另含成功对照与分号抑制两条，**断言值而非打印形态**（打印形态本轮正在改）。曾试的 `runmat-core/tests/semicolon_suppression.rs`（5 例，不可执行）已恢复原状、`crates/tl-interpreter/tests/no_fake_echo.rs`（6 例 3 红，`Engine::run` 路径语义不同且含 `TL-L5-RUN-PATH-STALE-SLOT` 值错）已删除。另验收 = 真二进制三组 REPL（纯失败 / partial / 成功） |
| 边界 | `emit.rs:249-266` 的 `display_var_ids` **静态收集未改**（保持 HIR 语义，影响面不扩散到编译期）；`runmat-vm` 一行未改（`Instr::EmitVar` / `EmitStackTop` 全树**没有任何构造点**，`ops/stack.rs:38-50` 的 `emit_var` 是死路径，与本缺陷无关）；不碰 `apps/tl-cli` 退出码语义（归 `TL-L8-REPL-EXIT`）；P8（K2）/P9（K44）/P10（K48）只动 `runmat-vm/.../dispatch/indexing.rs`、`runmat-runtime/src/call/function_abi.rs`、`runmat-runtime/src/builtins/math/poly/roots.rs`，**均未动 `run.rs` 回显块**——回显问题只归本节 |
| 验证状态 | 「改动前」现象已在真二进制实测；「改动后」待 `cargo build` 后三组 REPL 复跑回填。**TTY 交互路径未验证**（本机 stdio 全重定向、无法伪造 PTY，欠真控制台探针 + 人工手敲）。**关联但不属本节**：`run` 路径「脚本中途失败时失败前已赋值语句回显成 0」是另一缺陷（值取自未同步槽），已单独立项，未在 P7 内修 |

### P8 — K2：标量（无形状变体）的切片读取 / 切片赋值（2026-12-07）

| 项 | 内容 |
|---|---|
| 文件:行号 | `runmat-vm/src/interpreter/dispatch/indexing.rs:98-386`（新增标量切片辅助块：`read_scalar_like_slice` :98、`is_scalar_value` :179、`scalar_index_out_of_bounds_error` :186、`scalar_rhs_numel_mismatch_error` :193、`scalar_selection_linear_indices` :204、`scalar_expr_selection_linear_indices` :220、`read_scalar_with_indices` :237、`read_scalar_value_slice` :246、`read_scalar_value_slice_expr` :258、`empty_scalar_like` :268、`scalar_rhs_parts` :305、`assign_scalar_with_indices` :328、`assign_scalar_value_slice` :363、`assign_scalar_value_slice_expr` :377），另有 4 处接线在本文件既有分派入口 |
| 动机 | `docs/gaps.md` K2：RunMat 把标量建模为无形状变体（`Num`/`Int`/`Bool`/`Complex`），历史上只有一维数值下标 `x(1)` 走通标量分支，`x(:)` / `x(1,1)` / `x(:,:)` / `x(end)` / `x([])` 报 `Slicing only supported on tensors`，`x(:) = v` 报 `Slicing assignment only supported on tensors or string arrays`。对拍序列化代码 `d = size(x); v = x(:);` 因此把 213 条用例记成 KNOWN |
| 改动前 | 标量 `x(:)` 等一律内核报错；`x(:) = 7` 报切片赋值不支持 |
| 改动后 | 标量按 1x1 语义放行冒号切片/切片赋值：`x(:)` 得 1x1 且类不变；`x(:) = [7 8]` 报元素数不一致；越界 `x(2)` 的**冒号路径**（`:`)内 `end` 运算）按 1x1 判界；只覆盖 `IndexSlice`/`IndexSliceExpr` 一面，`Instr::Index`（`x(1,1)`/`x(2)`/`x(end)` 直下标）**未修**，另立 `TL-K2-INDEX-FORMS` |
| canary | `crates/tl-kernel/tests/k2_scalar_colon.rs`（9 test：8 pass / 1 ignored，`cargo test -p tl-kernel --test k2_scalar_colon`） |
| 备注 | 上游无对应修复（0.6.2 无标量切片分支）；本补丁不改变张量路径任何行为，`xtask layers` 13 manifests / 54 edges OK |

### P9 — K44：`arguments` 块必填参数缺参调用不拦截（2026-12-07）

| 项 | 内容 |
|---|---|
| 文件:行号 | `runmat-runtime/src/call/function_abi.rs` 的 `prepare_function_inputs_async`（函数体 :59-...；补丁块位于 defaults 应用与 validate 之后、`varargin` 打包之前） |
| 动机 | `docs/gaps.md` K44：`PreparedFunctionInputs.fixed` 允许 `None`「unassigned state」，注释原文「`None` preserves MATLAB's unassigned state for an omitted argument that has no default」。于是 `arguments x; end` 被 `f()` 调用时不报错，只有函数体**恰好读了** `x` 才因「读未赋值变量」报 `Not enough input arguments.`；体内不读则静默成功。MATLAB 是**调用时**报 `MATLAB:minrhs` |
| 改动前 | `f()` 调 `function req2(x); arguments x; end`（体内不读 `x`）→ 正常返回；少传参数形态的 abnormal 用例在 TL 下假通过 |
| 改动后 | defaults 与 validate 之后追加判定：任一 `spec.default_value.is_none() && fixed[spec.input_index].is_none()` ⇒ `semantic_error("NotEnoughInputs", "Not enough input arguments.")`。只作用于 `arguments` 块声明且无默认值者；有默认值的可选参数、老式 `nargin` 函数、`varargin` 形参均不受影响；输入侧「多传」判定（`:59`）与输出侧 `collect_function_outputs`（`requested_outputs > fixed_outputs.len()`）原样未动 |
| canary | `crates/tl-kernel/tests/k44_arity.rs`（7 test：必填缺失/带类型必填缺失/默认值不误伤/多传仍拒/多取输出拒/脚本顶层调独立函数文件多取输出拒/少取输出合法；`cargo test -p tl-kernel --test k44_arity`） |
| 备注 | 上游无对应修复；canary 头部写明两条**判据陷阱**：①「读未赋值变量」也报同一句 `Not enough input arguments.`，只有「体内不读仍被拒」才算真元数校验；②`tl run <函数文件>.m` 只定义不执行（exit=0 零输出）、REPL 打印错误但 exit=0，多取输出的判据必须是错误文本而非进程退出码 |

### P10 — K48：`roots` 三次分支（Cardano）对「一实根 + 一对共轭复根」返回**非根值**（2026-12-07）

| 项 | 内容 |
|---|---|
| 文件:行号 | `runmat-runtime/src/builtins/math/poly/roots.rs`：`solve_roots` 度 3 分派 `:281-291`；新增 `real_cubic_coefficients` `:321-330`；新增 `cubic_roots_real` `:341-379`（替换旧 `cubic_roots`） |
| 动机 | `docs/gaps.md` K48：旧 `cubic_roots` 对 `-q/2 ± sqrt(Δ)` 一律用 `Complex64::powf(1.0/3.0)` 取**复立方根主值**；`Δ>0` 时 `-q/2 - sqrt(Δ)` 是负实数，主值落到 `e^{iπ/3}` 方向而非实数 `cbrt` ⇒ `u·v ≠ -p/3` ⇒ 三个根全部偏移。`roots([1 -4 6 -4])` 给 `2.3660-0.2113i / 0.6340+0.7887i / 1-0.5774i`（真根 `2, 1±1i`），`max|polyval| = 1.2171612389003688`；而同一伴随矩阵经 `eig` 求值是正确的 |
| 改动前 | 三次多项式（实系数、一实根 + 共轭对）返回**非根值**；`poly`/`residue`/`tf2zp`/`ss2zp` 等下游全部受污染 |
| 改动后 | 度 3 分派：**实系数**（四系数 `im == 0` 且有限）→ `cubic_roots_real` 按判别式三分支（`Δ>0` 实数 `cbrt` 出「一实根 + 共轭对」；`Δ=0` 闭式重根，`p=q=0` 为**逐位精确**三重根；`Δ<0` 三角式三个实根）；**复系数**不判别式，落回度 4+ 同一条「伴随矩阵 + Schur」路径。度 2/度 ≥4 分支、`canonicalize_root`、前导零 trim 均未动 |
| 精度取舍 | **刻意不模仿 MATLAB**：MATLAB 走 `eig(compan(p))` 给三重根 `-0.99999671±5.6968e-6i`（偏移 6.6e-6），本改动给精确 `-1,-1,-1`（偏差 0）。判据见 `docs/testing/root-accuracy-metric-trap.md`（残差小推不出根准） |
| canary | `crates/tl-kernel/tests/roots_cubic.rs`（**5 test**：`cubic_roots_are_actual_roots` / `triple_root_stays_exact` / `complex_coefficient_cubic_still_returns_roots` / `other_degrees_unchanged` / **`dispatch_branches_have_distinct_fingerprints`**——第 5 个按分支指纹断言，防"分派走错但仍是根"静默通过；`cargo test -p tl-kernel --test roots_cubic`） |
| 验证状态（2026-12-07 实测） | canary `cargo test -p tl-kernel --test roots_cubic` → **5 passed / 0 failed**（13:49:25–13:51:51，exit=0）；真 exe `tensorlab-p7-fixed-20261207-133025.exe`（`20C8F661…BFB7DA`，181,099,008 B，13:28:13）上 `roots([1 -4 6 -4])` 的 `polyval` 残差最大值由修前 `1.2171612389003688` 降到 **`8.8818e-16`**（"代码改了"与"行为变了"两件事都有证据）。首轮曾 1 红：根因是 canary 自己生成的 `.m` 脚本用**换行**当 cell 字面量行分隔符（TL 解析器只吃 `;`），**不是实现错、不是断言错**，已留探针与注释，详见 K48 报告 §7.0.2 |
| 备注 | 上游无对应修复；与「极点顺序」（`TL-ORDER-A-ROOTS` / A2 探针）**正交**：顺序仍可能与 MATLAB 不同，本次只修数值正确性。细节与自检见 `docs/review/2026-12-07-K48-roots-cubic-cardano.md` |

### P11 — K52：`%g` 尾点 / `%e` 指数形态 / 复数 × 数值 conversion 报错 / **整数 conversion 的退化规则**（2026-12-07）

| 项 | 内容 |
|---|---|
| 文件:行号 | `runmat-runtime/src/builtins/common/format.rs`（整文件 `5278034E29A94B6611CB19B0AA18B84640D71A1A26654BD9ECEC6DCF9B1A00A4` / 49,053 B / 1,456 行 `ReadAllLines` 口径）：① `%g` 尾点与去零 `format_float_general`；② `%e` 指数符号与两位指数；③ 取值层 `numeric_real_part` 把 `Complex(re,_)` → `Num(re)`；④ 新增 `integer_degenerates_to_float(value,&Value, unsigned: bool) -> Option<f64>`（域常量 `SIGNED_LIMIT=2^63`、`UNSIGNED_LIMIT=2^64`），并在 `d|i`、`u`、`o`、`x`、`X` 五个臂里对退化值调 `format_float(float_value,'e',flags,width,precision,false)` |
| 动机 | `docs/gaps.md` K52：`%g` 输出 `5.` / `0.0000…`；`%e` 指数位数与符号不符 MATLAB；`fprintf('%d', 1+2i)` 直接报 `expected numeric argument, got Complex(1.0, 2.0)`，而 MATLAB 打实部；整数 conversion 遇非整数/越域值时 TL 曾**饱和**（`%d` 2.5→`2`、`2^63`→`9223372036854775808`）而非退化 |
| 改动前（实测 9 格） | `%d` 2.5→`2`；`%d` 2^63→`9223372036854775808`（饱和）；`%u` 2^64→`18446744073709551616`；`%x` -3→`<ERROR>`；`%d [1 2.5 3]`→`123`；`%010.2d` 2.5→`        02`；`%d` Inf→`<ERROR>`（原文 `.tmp\kfixprintg\old_impl_red.log`，旧 exe `20C8F661…BFB7DA` / 13:28:13） |
| 改动后（MATLAB 对齐） | 规则一句话：**值必须落在该 conversion 的整数域内且可精确表示，否则退化为 `%e`**（`%d/%i` 域 `[-2^63,2^63)`；`%u/%o/%x/%X` 域 `[0,2^64)`；非有限值打 `Inf`/`-Inf`/`NaN` 字面量）。flags/width/precision 天然透传（`#` 对 `%e` 无副作用）。`%b` **不加**退化（MATLAB 无 binary conversion，TL 侧为扩展，返回空串） |
| 真值来源 | `docs/review/2026-12-07-K52-printf-format-g-evidence/ml_integer_degeneracy.md`（33 格，`EFFC219D…CAE1B54`）＋ raw 日志 `.tmp\kfixprintg\ml_{extra,degenerate,degenerate2,boundary,leftalign}.log`（每次均 MATLAB R2026a `-batch` 实跑） |
| canary | `crates/tl-kernel/tests/printf_format_g.rs`（`A6FE88BD7484A8FBF9B5DAF3D2E9A46817E871072266FF27189B0777D7F6C8C5` / 16,185 B / **10 test**，含 13 条透传 case 与 13 格 MATLAB 实测回归；用 `[...]` 哨兵 + `check_cases_exact` 坐实首尾空格） |
| 验证状态（2026-12-07 18:43 实测） | `cargo test -p tl-kernel --test printf_format_g --test roots_cubic --test k2_scalar_colon --test k44_arity --test no_fake_echo_semantics -j 1` ⇒ exit=101、1015.2 s：`k2_scalar_colon` 8+1ign ／ `k44_arity` 7 ／ `no_fake_echo_semantics` 6 ／ `printf_format_g` **9 passed + 1 FAILED**（`roots_cubic` 未运行，18:53 单独补跑 **5 passed**）⇒ 合计 **35 passed / 1 failed / 1 ignored**。唯一红是 **canary 自身的期望值多写 1 个尾空格**：`wl10_2d` 期望 `"2.50e+00   "`（11 字符），MATLAB 两次实跑（14:47 哨兵法、18:46 `strlength`+十六进制）均为 `len=10 / hex …20 20`（10 字符），**实现输出与 MATLAB 逐字节一致**。根因、出处行号与 sha 见 `docs/review/2026-12-07-printf-g-failure.md`；**修法为改断言 2 个字面量（待用户门批准），实现不改** |
| 备注 | ① `%b` 空串属 **TL 扩展**（MATLAB 无对应 conversion），不得当缺陷"修回去"；② 整数退化属**已对齐行为**，同理反向"修回饱和"即引入缺陷；③ 构建侧教训：`format.rs` 一改会连带 `runmat-runtime` 及其下游 12 个 crate 重编（本轮 dev profile 24 m 11 s），且**外部强杀后 `.fingerprint` 仍判新鲜、残损 rlib 会被复用**，必须 `cargo clean -p runmat-runtime` 才能真重编 —— 详见 `docs/kernel-notes.md` 新坑 |

### P12 — `TL-L2-RAND-TWISTER-PARITY`：可切换 RNG 引擎（MT19937，**默认关闭**）+ 4×624 状态对照（2026-12-21）

| 项 | 内容 |
|---|---|
| 文件:行号 | ① `runmat-runtime/src/builtins/common/random.rs`（991 行）：开关 `RNG_ENGINE_ENV` `:22`、`twister_enabled` `:29`、`Mt19937` `:44-117`、`Engine` `:121-219`、`Engine::for_new_seed` `:131`、`default_for_active` `:146`、`skip_uniforms` `:180`、`matches_seed` `:192`、`provider_word` `:206`、`as_twister` `:213`、`set_seed` `:369`、`advance_lcg_state` `:493`、`next_lcg_u64` `:519`、`expected_*` 测试参考序列 `:855-951`；② `runmat-runtime/src/builtins/stats/random/rng.rs`（1556 行）：`MT_STATE_WORDS` `:32`、`snapshot_to_value` 双布局 `:423-455`、`parse_state_engine` `:511`、`parse_twister_state` `:521-561`、`sync_provider_state` `:806-818`、`twister_state_parity` 模块 `:1157-1556`；③ `runmat-runtime/src/builtins/array/creation/rand.rs:377`（`snapshot.state.provider_word()`）与 `:442-446` 注释 |
| 动机 | `docs/gaps.md:932` 的 `TL-L2-RAND-TWISTER-PARITY`：TL 的 `rand` 与 R2026a 不同流，且 `rng` 状态结构体（1×2 double）与 MATLAB（625×1，前 624 字 + index）不可互换。本补丁在同一棵树上提供**两臂**：A 臂保持 HEAD 的 64-bit LCG（默认，逐位不变），B 臂经 `RUNMAT_RNG_ENGINE=twister` 启用与 MATLAB `rng(s,'twister')` 同流的 MT19937 |
| 改动前 | 全局仅一条 64-bit LCG（`RNG_MULTIPLIER=6364136223846793005`/`+1`、`(u64>>11)*2^-53`）；`RngAlgorithm::RunMatLcg` 是唯一变体且 `as_str()` 谎称 `"twister"`；`seed` 只经 `mix_seed`（seed 0 → `0x9e3779b97f4a7c15`）压成 1 个 u64；`rng` 的 `State` 恒为 `1×2` double；`skip_uniform` 用 LCG 跳步公式；GPU 同步 `set_rng_state(u64)` |
| 改动后 | ① `Engine` 两态：`Engine::Lcg(u64)`（A 臂，`next_uniform` 仍是 `(u64>>11)*2^-53`）与 `Engine::Twister(Mt19937)`（B 臂：624 字 + index，`from_matlab_seed` 把 seed 0 特例成 5489 并走 `1812433253` 递推，`next_double` = `((a>>5)*2^26+(b>>6))*2^-53`，每个 `rand` 消耗 2 个 32 位字）；`RngSnapshot.state` / `GlobalRng.state` 由 `u64` 改为 `Engine`（`Mt19937: Copy`，`RngSnapshot: Copy` 保持）；② 10 个 `&mut u64` 形参（`generate_integer_offsets_from_state`、`next_normal_pair`、`sample_gamma_shape_scale`、`sample_binomial`、`sample_binomial_direct`、`sample_poisson_knuth`、`sample_binomial_normal_approx` 等）与 26 处 `guard.state` 改为 `&mut Engine` / `guard.state.next_uniform()`；③ `advance_state` 更名 `advance_lcg_state`（仅 LCG 用），`Engine::skip_uniforms` 对 MT 顺序推进 `2n` 个 32 位字（无闭式跳步）；④ `set_seed` 在 B 臂拒 `seed ≥ 2^32`（显式报错，不静默截断），A 臂 `u64` 全域行为不变；`legacy_seed_value` 的「刚播种」判据改 `Engine::matches_seed`；⑤ `rng` 的 `State`：A 臂仍 `1×2`，B 臂 `625×1`（前 624 字 + index）；反解按**元素数**判引擎（1/2 ⇒ Lcg，624/625 ⇒ Twister），故两臂结构体可互喂；⑥ GPU 同步契约不变（仍 1 个 u64），B 臂取 `mt[0]｜mt[1]<<32`，**GPU 侧仍是 LCG 流**（已在源码注释与本表登记，不扩 `set_rng_state` 签名） |
| 默认流 | **默认（未设 `RUNMAT_RNG_ENGINE`）与 HEAD 逐位一致**。A 臂首值实跑（`Engine::Lcg` + `mix_seed`，见下方证据）= `0.097251095525163644` / `0.522676371628915` / `0.6800231656097514` / `0.038170047365107429`（seed 0/1/42/20261211），与 `MT19937-PATCH-PLAN.md` §1 表逐位相同（其中 seed 42 另有 `docs/gaps.md` K57 的真二进制实测值锚定）。同一进程内改 env 只影响下一次 `set_seed`/`rng default`/`reset_rng`，不影响已抽取的流 |
| 参考数据 | `tests/fixtures/rand_r2026a/`（TensorLab 仓内，非本目录）：`rand_states_4x624_20261221-192345.csv`（`49A815E0…4849DB` / 46,348 B）、`.json`（`D473E31B…8E4DE7` / 62,136 B）、`rand_states_summary_20261221-192345.txt`（`642B5DDE…A3473F` / 1,195 B）；来源 MATLAB `26.1.0.3203278 (R2026a)`，`rng(s,'twister')`，seed ∈ {0,1,42,20261211}。可用 `RUNMAT_RAND_REF_DIR` 覆盖目录 |
| canary | ① `twister_state_parity::rand_reference_files_decode_to_mt19937_state`（常开，只校验参考数据自身）；② `twister_state_parity::mt19937_engine_matches_matlab_reference_state`（常开，**离线纯算法**：`Mt19937::from_matlab_seed` 对 4×624 逐字 + index=624 + 首值位型 + 「一次 rand 2 字」+ 625 字回灌）；③ `twister_state_parity::skip_uniforms_matches_sequential_draws_for_both_engines`（常开，两臂 skip 等价）；④ `twister_state_parity::rand_host_stream_matches_matlab_r2026a_twister`（`#[ignore]`，仅 B 臂为绿，用 `--ignored` 显式执行）；⑤ 既有 `rng`/`rand`/`randn`/`randi`/`exprnd` 单测**未改断言**（`exprnd` 只比较 `state` 相等，靠 `Engine: PartialEq` 继续成立） |
| 验证状态（2026-12-21，**整体 INCONCLUSIVE**） | 沙箱缺 `cc`/`gcc`/`clang`/`ld` 且无 `crt1.o` ⇒ `cargo check -p runmat-runtime --offline --lib` 实测 `error: linker "cc" not found`（`quote`/`proc-macro2`/`libc`/`serde_core` 的 build script 无法链接），故**整 crate 编译与 Windows 两臂验收未执行**。已取得的实跑证据：① `rustfmt --edition 2021 --check` 三文件 CLEAN；② 用最小 crate 壳 `include!` **整个 random.rs**（仅桩 `RuntimeError`/`BuiltinResult`/`build_runtime_error`/`test_support`），`x86_64-unknown-linux-musl` 编译通过，`--test` 构建实跑 3/3 绿（A 臂与 `RUNMAT_RNG_ENGINE=twister` 各跑一次）；③ 逐字抽出引擎段编成独立二进制实跑：B 臂 4/4 seed `words_match=true`、`index_field=624`、首值位型 `3FEA1237688ABA7B`/`3FDAB07D0FFA3C06`/`3FD7F8771E5F51EC`/`3FE259FC6D67D0AF`、`index_after_rand=2`、625 字回灌 `roundtrip=true`；A 臂 4 个首值位型 `3FB8E572A2C7DF38`/`3FE0B9C3CC513861`/`3FE5C2BFF11A1EEB`/`3FA38B06423D6480` 与改造前逐位相同；`skip_uniforms` 等价与 `matches_seed` 锚均 PASS；④ **`rng.rs` / `rand.rs` 的集成编译与 Windows 两臂对拍未做**，命令与脚本见 `docs/review/2026-12-21-rand-twister-state-parity/two_arm_accept.ps1`；⑤ Windows 上 `cargo test -p runmat-runtime --lib` 因测试目标缺 dev-deps（`runmat_accelerate`/`tempfile`/`axum`/`matfile`/`wgpu`，324 errors）不可用，验收改走二进制 probe + 4×624 状态对拍（工程债，未改 vendored dev-deps） |
| 验证状态（2026-12-22，**Windows 两臂实跑**） | 2026-12-22 两臂 PASS（C1+C3 2496/2496 字 + index=624；C2 默认流逐位；C4 4 seed 位级） |
| 备注 | ① B 臂为**显式 opt-in**：不设 env 时零行为改动，故 `docs/gaps.md` K57 的 `rng(42)` 首值等既有数字不变；② `rng(s,'twister')` / `rng(s,'runmat-lcg')` 仍是**别名**（都走 `Default`），引擎只由 env 决定，不提供按调用点切臂；③ 已知 B 臂偏差（不改断言、如实登记）：a) GPU/`gpuArray` 抽样仍走 LCG 流；b) `seed ≥ 2^32` 在 B 臂报错，而 `rng_wide_seed_is_gated_and_query_preserves_exact_seed` 期望成功 ⇒ B 臂该测例红；c) `rng_syncs_provider_state` 依赖 GPU 与 CPU 同流 ⇒ B 臂红；④ 关闭 `TL-L2-RAND-TWISTER-PARITY` 仍需：Windows 两臂脚本 C1–C4 全绿 + 决定是否把 B 臂设为默认（改默认流必须升版本并重采 `tests/toolbox_cases/*.json` 基线） |
| 默认流（2026-12-22 起） | **默认切 MT19937**：不设 `RUNMAT_RNG_ENGINE` ⇒ `Engine::Twister`；`rng(seed)` / `rng('default')` / `rng(seed,'twister')` / `rng('shuffle')` 全走 MT；显式回退 `RUNMAT_RNG_ENGINE=lcg`（`runmat-lcg` 为同名别名）。`rng` 查询 `Type` 仍为 `"twister"`、state `625x1`；`rng(s)` 按元素数恢复（624/625⇒MT，1/2⇒旧 LCG）。**GPU/`gpuArray` 仍是 LCG 流**（与 CPU MT 不同流，MATLAB GPU 亦然）。补丁：`mt19937-default-stream.patch`（打在引擎补丁之后）／`mt19937-cumulative.patch`（对 `466f6be` 基线，含引擎） |

## 3. 补丁与 canary 的对应关系（速查）

| 补丁 | 文件:行号 | canary |
|---|---|---|
| P1 K34 | `runmat-lexer/src/tokenizer/mod.rs:36-71` | `runmat-lexer/tests/operators.rs:42` |
| P2 K41 | `runmat-hir/src/lowering/ctx.rs:2681-2744` | `crates/tl-kernel/tests/k41_anonymous_multioutput.rs` |
| P3 诊断降级 | `runmat-core/src/session/run.rs:205-232` | 无（间接：`docs/gaps.md:88` K33 现场） |
| P4 dataflow | `runmat-mir/src/analysis/dataflow.rs:527-544` | 无 |
| P5 engine state | `runmat-mir/src/analysis/engine/state.rs:87-150` | 无 |
| P6 K28 | `runmat-mir/src/lowering/control_flow.rs:237` / `:318`（改前 :229 / :302） | `crates/tl-kernel/tests/k28_continue_semantics.rs` |
| P7 回显守卫（`TL-L5-NO-FAKE-ECHO`） | `runmat-core/src/session/run.rs:790-794` / `:1326-1340` / `:1350-1356` / `:1368-1374` / `:1452-1460` | `crates/tl-kernel/tests/no_fake_echo_semantics.rs`（6 例，断言语义：失败 ⇒ public value 为 None；**无 in-crate canary**，`runmat-core` 非工作区成员不可 `cargo test`） |
| P8 K2 | `runmat-vm/src/interpreter/dispatch/indexing.rs:98-386` | `crates/tl-kernel/tests/k2_scalar_colon.rs` |
| P9 K44 | `runmat-runtime/src/call/function_abi.rs`（`prepare_function_inputs_async` 内，defaults/validate 之后） | `crates/tl-kernel/tests/k44_arity.rs` |
| P10 K48 | `runmat-runtime/src/builtins/math/poly/roots.rs:281-291` / `:321-330` / `:341-379` | `crates/tl-kernel/tests/roots_cubic.rs`（5 test，含分派指纹） |
| P11 K52 | `runmat-runtime/src/builtins/common/format.rs`（`format_float_general` / `%e` 指数 / `numeric_real_part` / 新增 `integer_degenerates_to_float` + 五个整数臂的退化分支） | `crates/tl-kernel/tests/printf_format_g.rs`（10 test，其中透传 13 条 case 用 `[...]` 哨兵；**当前 1 红为断言抄错，待用户门批准后改 2 个字面量**） |
| P12 RAND-TWISTER 可切换引擎 | `runmat-runtime/src/builtins/common/random.rs:22-219` / `:369` / `:493` / `:519`；`.../stats/random/rng.rs:32` / `:423-455` / `:511-561` / `:806-818` / `:1157-1556`；`.../array/creation/rand.rs:377` / `:442-446`（**2026-12-22 起默认 MT；LCG 需 `RUNMAT_RNG_ENGINE=lcg` 显式回退**） | `twister_state_parity::rand_reference_files_decode_to_mt19937_state`（常开）＋ `mt19937_engine_matches_matlab_reference_state`（常开，离线）＋ `skip_uniforms_matches_sequential_draws_for_both_engines`（常开）＋ `rand_host_stream_matches_matlab_r2026a_twister`（`#[ignore]`，B 臂 `--ignored` 执行） |

## 4. 已知未穷举（残留风险，显式声明）

1. **无法做全量 diff**：本目录无 `.git`，上游 `a26ec81…` 也未在本地存在；`.cargo_vcs_info.json` 只给出 `dirty:true`。因此第 2 节是「按注释标记 + 缺陷编号回溯」的结果，**不是**改动全集。
2. **识别手段的盲区**：本次穷举手段为
   - `grep -rn "TensorLab\|tensorlab"` → 3 处命中（P3/P4/P5，见 `run.rs:205`、`dataflow.rs:527`、`state.rs:87`）；
   - `grep -rn "\bK3[0-9]\b\|\bK4[0-9]\b"` → **零命中**（补丁里不写坑编号）；
   - `grep -rni "PATCHED|LOCAL PATCH|do not remove"` → 零命中。
   ⇒ **无注释标记的静默改动无法被本清单发现**。
3. **可能的额外改动面**（未确认，仅列为排查方向）：`runmat-builtins` 的 `BuiltinFunction` 字段 / `semantics()` 行为、`runmat-runtime` 的 dispatcher 双表互斥规则——这些在 `deliverables/08-l6-mex.md` 中被引用，但**没有证据表明它们是本地改动**（可能本就是上游代码）；不要据此认定为补丁。
4. **消除方式**（需网络）：`git clone https://github.com/runmat-org/runmat && git diff a26ec81abb2f42ad71b6983c136f7e701ecb367a -- .` 与 `third_party/runmat` 逐 file 比对，才能给出完整补丁集与行级差异。在拿到该 diff 之前，**本清单不得被当作完整补丁集使用**。

## 5. 许可核对（只给输入，不改 `docs/attribution.md`）

实读统计（46 个 crate）：

| 项 | 实测 | 命令 |
|---|---|---|
| `LICENSE` 文件数 | 46（每个 crate 一份，`*/LICENSE`） | `find . -maxdepth 2 -name "LICENSE*" \| wc -l` |
| `LICENSE` 文本类型 | **46/46 均为 Apache License 2.0**（首行 `# Apache License 2.0`） | `for f in */LICENSE; do head -1 "$f"; done \| sort \| uniq -c` → `46 # Apache License 2.0` |
| Cargo `license` 字段 | 41 × `license = "MIT"`；5 × `license = "Apache-2.0"` | `grep -h "^license" */Cargo.toml \| sort \| uniq -c` |
| Cargo `license-file` 字段 | 41 个 crate 有 `license-file = "LICENSE"`；**5 个没有** | 逐 manifest 检查 |
| 声明为 Apache-2.0 的 5 个 crate | `runmat-accelerate`、`runmat-config`、`runmat-execution`、`runmat-package`、`runmat-test`（且这 5 个**无** `license-file`） | `grep -l '^license = "Apache-2.0"' */Cargo.toml` |

**不一致处（需 platform-eng-lead 在 P0-B 轨道处理，本文件不改 attribution）**：

1. **manifest 与 LICENSE 正文冲突**：41 个 crate 声明 `license = "MIT"` 且 `license-file = "LICENSE"`，但该 `LICENSE` 文件正文是 **Apache-2.0**。即 41 个 crate 的 Cargo 元数据与其许可文件文本不一致。
2. **元数据不统一**：同一棵树里 41 个 MIT 声明 + 5 个 Apache-2.0 声明；`docs/attribution.md:12` 表述为「**Apache-2.0 / MIT 双许可**」，与「按 crate 混合声明、且 46 份 LICENSE 全为 Apache-2.0 正文」的实际情况不符。
3. **5 个 Apache-2.0 crate 缺 `license-file`**：其许可信息仅靠 crate 目录下的 `LICENSE`（同为 Apache-2.0 正文）与 `license` 字段，Cargo 打包时不会自动带上（`cargo package` 只按 `license-file` 收集）。
4. **发行物义务**：无论按哪种解释，分发二进制都需随附 **Apache-2.0 全文**（46 份 LICENSE 均为该文本）与上游 `NOTICE`（如有）；`docs/attribution.md` 第四节第 2 条已要求提供 RunMat 许可文本，方向正确，但「双许可」措辞与「MIT 声明 + Apache 正文」的现状需要 platform-eng-lead 统一口径。

## 6. 入库状态（实测，2026-12-02 21:45 UTC；22:20 UTC 按 Leader 裁决更新）

**结论：入库未完成——等待 ≥2 h 连续窗口，非内容缺失**。本文件与全树已就位，但 `third_party/runmat` **尚未进入版本库**（`git ls-tree HEAD third_party` = 0）。Leader 裁决（2026-12-02 22:10 UTC）：**入库本身不推翻，执行时机改到 P0-A 门禁（工具链安装 + `cargo test` 冷构建）之后**，避免 1.9 h 的 loose object 写入与冷构建抢同一块 DrvFs I/O。执行入口已固化为 `tools/vendor_commit.sh`（可被任何人直接跑，不需要原作者在场）：`--dry-run` 只做前置检查；正式执行时只 `git add third_party/runmat`（**绝不** `git add -A`）、先探测 `.git/index.lock` 是否陈旧锁、并要求暂存区为空，提交信息固定为 `chore(vendor): vendor third_party/runmat @ a26ec81 with local patches (K34/K41)`，不 push。

实测记录：

| 步骤 | 命令 | 结果 |
|---|---|---|
| 首次 `git add` | `timeout 300 git add third_party/runmat` | `rc=128`：`.git/index.lock: File exists`（陈旧锁，mtime **Nov 14 08:49**，26481 B，无 git 进程持有） |
| 清锁后重试 | `rm -f .git/index.lock && timeout 300 git add third_party/runmat` | **超时（>300 s 未返回）**，`git diff --cached` = 0，无残留锁、无 git 进程 |
| 子目录计时 | `timeout 45 git add third_party/runmat/runmat-lexer`（小 crate） | **超时 48 s**，staged 0 |
| 单文件基线 | `git add .tmp_gitprobe.txt`（1 个小文件） | `rc=0`，**7 s** |
| 关闭 fsync | `git -c core.fsync=none add third_party/runmat/runmat-lexer` | `rc=0`，**46 s / 22 个文件 ≈ 2.1 s/文件**（随后已 `git rm --cached` 撤销，staged=0） |
| 文件系统 | `df -h .` | 挂载点 **`F:\` → `/workspace/TensorLab`**（Windows 盘经 DrvFs 挂载） |

- **根因**：仓库位于 Windows 盘（`F:\`）经 DrvFs 的挂载上；`git add` 每文件需创建 loose object（写 + 默认 fsync），单文件基线即 7 s。按 2.1 s/文件外推，3,272 个文件约需 **≈1.9 小时**，远超单次任务窗口。
- **可行路径（建议）**：① 在 **Linux 原生文件系统**（WSL 内 `~/` 或容器层 ext4）clone/checkout 后执行 `git add`/`commit`，再 push / 合并；② 或仍在本机但一次性放宽窗口（≥2 h）并加 `-c core.fsync=none`；③ 或在 Windows 侧用 Git for Windows（`core.fscache=true`）执行。
- **本次未做**：没有产生任何 commit（`git log -1` 仍是 `658dfb7`），未 `push`，未改任何 `.rs`、未改 `Cargo.toml`、未动工作区其他 308 项改动；暂存区已清空（`git diff --cached` = 0），工作区状态回到 `?? third_party/`。
- **克隆可解析性（静态结论不变）**：`Cargo.toml:60-106` 的 46 条 `[patch.crates-io]` 路径全部存在且与 46 个目录一一对应（07 报告 §2.1.4 `problems=0`；本次复核 `ls -d */ | wc -l`=46）⇒ 一旦入库，克隆即可解析 patch；构建另需 CMake（`hdf5-metno` static）与 Rust 工具链，见 `docs/development.md:16-17`。

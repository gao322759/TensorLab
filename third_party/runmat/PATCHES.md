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

### P12 — `TL-L2-RAND-TWISTER-PARITY` 4×624 状态对照 canary（**仅测试，零行为改动**；2026-12-21）

| 项 | 内容 |
|---|---|
| 文件:行号 | `runmat-runtime/src/builtins/stats/random/rng.rs:1061-1386`（文件末尾新增 `#[cfg(test)] mod twister_state_parity`；前 1059 行原文未改，sha256 `10f959A6…6F34B7` 为本轮改动后整文件值） |
| 动机 | `docs/gaps.md:932` 记录的 `TL-L2-RAND-TWISTER-PARITY`：TL 与 R2026a 的 `rand` 不同流，此前只有「值级」散点锚（A1）与 Python 反推，**没有**「625 字状态逐字」维度的常驻回归。本 canary 把用户 2026-12-21 采集的 4 seed × 624 字参考数据固化为可重复执行的断言 |
| 改动前 | —（无实现代码改动） |
| 改动后 | ① `rand_reference_files_decode_to_mt19937_state`（常开）：校验 CSV 2496 行/4 seed/0..623 无缺无重、JSON 与 CSV 逐字一致、summary 的 `first5=` 与 A1 hex 一致，并用教科书 MT19937 反推 `init_genrand`（seed 0 → 5489）、temper、`((a>>5)*2^26+(b>>6))*2^-53` ⇒ A1 位型 `3FEA1237688ABA7B`；② `rand_host_stream_matches_matlab_r2026a_twister`（`#[ignore]`，原因写明「宿主仍是 64-bit LCG」）：驱动真实宿主 `reset_rng`/`set_seed`/`snapshot_to_value`/`generate_uniform`，逐 seed 报 `host_words / matched / index_field / 首值位型` 并断言 625 字 + index=624 + 首值位型相等 |
| 参考数据 | `tests/fixtures/rand_r2026a/`（TensorLab 仓内，非本目录）：`rand_states_4x624_20261221-192345.csv`（`49A815E0…4849DB` / 46,348 B）、`.json`（`D473E31B…8E4DE7` / 62,136 B）、`rand_states_summary_20261221-192345.txt`（`642B5DDE…A3473F` / 1,195 B）；来源 MATLAB `26.1.0.3203278 (R2026a)`，`rng(s,'twister')`，seed ∈ {0,1,42,20261211}。可用 `RUNMAT_RAND_REF_DIR` 覆盖目录 |
| canary | 自身（上述 2 个 `#[test]`） |
| 验证状态（2026-12-21，**部分证据 / 整体 INCONCLUSIVE**） | 沙箱缺 `cc`/`gcc`/`clang`/`ld` 且无 `/usr/lib/x86_64-linux-gnu/crt1.o` ⇒ `cargo check -p runmat-runtime --offline --lib` 实测 `error: linker "cc" not found`（`quote`/`proc-macro2`/`libc`/`serde_core` 的 build script 均无法链接）⇒ **该 crate 内的测试无法编译**。已取得的旁证：① `rustfmt --edition 2021 --check` 通过；② 把本模块「参考侧」代码（常量 + `mt_reference_state`/`mt_twist`/`mt_temper`/`matlab_rand_from_words` + CSV 解析 + summary 校验，逐行原样抽取）编成 `x86_64-unknown-linux-musl` 独立二进制并**实跑**：4/4 seed `init_genrand_mismatch=0`、`first_rand` 位型 `3FEA1237688ABA7B`/`3FDAB07D0FFA3C06`/`3FD7F8771E5F51EC`/`3FE259FC6D67D0AF`、`summary_first5_hit=true`；③ **`serde_json` 交叉校验段与「宿主侧」断言段未编译、未运行**，必须在 Windows 执行（命令见 plan §6） |
| 备注 | ① 本补丁**不改默认种子、不改流、不改 `rng` 输出**，故不触碰 `docs/gaps.md` K57 里 `rng(42)` 首值等既有实测数字；② 引擎级 MT19937 落地**不在本补丁内**，方案与根因见上述 plan 文档（**DRAFT，未应用**）；③ 该测试的 `#[ignore]` 是**诚实标注**（宿主当前必然不匹配），不是跳过验收；引擎落地后必须去掉 `#[ignore]` 才算关闭 `TL-L2-RAND-TWISTER-PARITY` |

### P13 — `runmat-runtime` 测试目标编不过：补回被 publish 剥离的 `[dev-dependencies]`（**仅测试可编译性，零产品行为改动**；2026-12-22）

| 项 | 内容 |
|---|---|
| 文件:行号 | `runmat-runtime/Cargo.toml`（`[features]` 新增 `matfile-tests`；新增 3 段 `[dev-dependencies]`，紧随 `[features]` 之后）；`runmat-runtime/src/builtins/io/mat/save.rs:1266`（测试模块加 feature 门）；`runmat-runtime/src/builtins/math/bvp/bvpxtend.rs:421`、`math/ode/deval.rs:465`、`math/ode/odextend.rs:602`（`expect_err` → `.err().expect` 同义改写） |
| 动机 | `cargo publish` 会把 `[dev-dependencies]` 从发布物剔除，本目录是 registry tarball，故 `cargo test -p runmat-runtime --lib` 报 **324 errors**：`runmat_accelerate` 75 / `tempfile` 51 / `matfile` 17 / `wgpu` 2 / `axum` 2（E0433 共 147）＋ `#[async_trait(?Send)]` 无法展开导致的 E0195 101 ＋ `expect_err` 要求 `Debug` 的 E0277 3 ＋ wgpu 类型未定引发的 E0599 2（用户日志 2715 行在末段被截断，可见 253 条，缺失约 71 条属级联错误） |
| 改动前 | `[dev-dependencies]` 完全缺失；`cargo test -p runmat-runtime --lib --no-run` 无法编译 |
| 改动后 | 按上游 `crates/runmat-runtime/Cargo.toml` @ `a26ec81` 的 dev-deps 复原，`workspace = true` 改写为本树实际解析的 `version = "=0.6.2"`（经根 `Cargo.toml` 的 `[patch.crates-io]` 落到 `third_party/runmat/*`）：通用 `async-trait` / `tempfile`；`cfg(not(wasm32))` 下 `axum 0.7` / `tokio`（macros, rt-multi-thread）/ `runmat-accelerate 0.6.2 [wgpu]` / `wgpu 0.19`；`cfg(wasm32)` 下 `tokio`（macros, rt）/ `wasm-bindgen-test` / `runmat-accelerate` / `wgpu 24`。未引入任何测试未引用的依赖 |
| 两处无法靠补依赖解决的例外 | ① `save.rs` 测试用 `matfile::NumericData::Double { real, imag }`，而 crates.io `matfile` 0.1.0–0.5.0 全为元组变体 `Double(Vec<f64>)`（逐版本解包核对），上游 dev-dep `matfile = "0.5.0"` 本就满足不了 ⇒ 该测试模块整体挂在 **opt-in** feature `matfile-tests` 下：17 个 test 一个不删、断言一字不改；② 3 处 `expect_err` 的 Ok 类型（`SolutionData` / `Solution`）无 `Debug` derive，改为 `.err().expect("expected invalid sol")`：panic 文本、断言强度、被测语义均不变，且不改业务结构体 |
| 边界 | 未改任何产品代码路径（`save.rs` 仅测试模块的 `cfg`、三处测试表达式），未新增/删除 test，未改断言，未动 `Cargo.toml.orig`（保留上游原样，供升级比对） |
| 结构性阻塞（实测 2026-12-22，cargo 1.99.0 与本机同版本） | 补齐 dev-deps 后，根工作区里的 `cargo test -p runmat-runtime --lib --no-run` **必然**被 cargo 策略拒绝：`error: package ` + "`runmat-runtime`" + ` cannot be tested because it requires dev-dependencies and is not a member of the workspace`（与 2026-12-08 S1a §10 同一结论）。把它加进根 `[workspace] members` 可过这一关（沙箱实测：`cargo metadata` 15 members / 14 default-members、exit=0；test 构建推进到 `linker cc not found` 才停），但**会打挂 fmt 门禁**：`cargo fmt --all --check` 对 vendored 文件报 **147 处** `Diff in`，且 `rustfmt.toml` 的 `ignore = ["third_party"]` 对 `cargo fmt --all` **无效**（实测仍 147 处）⇒ 成员化等于要么批量重排 vendored 代码（违反「不改 vendored 业务代码」），要么改 fmt 门禁口径。故本轮**不采纳**成员化，维持 2026-12-08 裁决 (C)；该 crate 的 test target 可编/可跑需 Leader 在 **(A)** 成员化 + fmt 放行、**(B)** vendored 侧独立 workspace（自带 `[workspace]` + 46 条 `[patch.crates-io]`）、**(C)** 维持不可编 三者中择一后另立任务 |
| 验证状态 | **INCONCLUSIVE**（云端沙箱无 `cc`：`apt` 镜像不可达，`cargo check` 连 proc-macro 都无法链接）。已实测证据：① `cargo metadata` **exit=0** 且 `Cargo.lock` **零变动**（dev-deps 不进产品依赖图）；② `cargo fmt --all --check` **exit=0**（本补丁 6 个文件不破坏 fmt）；③ 一次性等价的 46 成员 workspace（沙箱 `/tmp/rmharness`：vendored 树整体 copy + 生成 `[workspace] members=46` + `[patch.crates-io]`）里 `cargo test -p runmat-runtime --lib --no-run` **越过了全部 324 条解析/类型错误**，停在 `error: linker ` + "`cc`" + ` not found`（proc-macro2 / quote / libc / serde_core build script）⇒ 补丁内容本身已无解析与策略级错误，唯一未验证项是「真编译通过」；`cargo test ... stats::random` 同理未跑，待 Windows 回填 |
| 备注 | 该 crate 的 lib 测试在发布物里**从未**可编译（dev-deps 被剥离）；本补丁恢复的是「可编译性的前提」，不等于「命令现在能在根工作区跑通」（见上一行结构性阻塞）。若上游发布 `matfile` fork 或改写这 8 处匹配，可删 `matfile-tests` 门与 feature；若 Leader 采纳 (A)/(B)，本条 dev-deps 无需改动 |

### P14 — vendored 侧独立 workspace：给 `runmat-runtime` 一个能携带 dev-deps 的家（**纯构建拓扑，零产品行为改动**；2026-12-22）

| 项 | 内容 |
|---|---|
| 新增文件 | `third_party/runmat/Cargo.toml`：独立 workspace 根，`[workspace] resolver = "2"` + **46 条 `members`** + **46 条 `[patch.crates-io]`**（逐条指回同目录各 crate）；根 `.gitignore` 增 `third_party/runmat/target/` 与 `third_party/runmat/Cargo.lock` |
| 根 `Cargo.toml` | **不动**：vendored 包既没进根 `[workspace] members`，也没加 `default-members`；根 `Cargo.lock` 不动 |
| 动机 | P13 补回 dev-deps 后，cargo 拒绝在非成员包上跑测试（原文见 P13「结构性阻塞」行）；而把 vendored 包塞进根 members 会被 `cargo fmt --all` 判 **147 处** vendored 格式差异（`rustfmt.toml` 的 `ignore` 对 `cargo fmt` 无效），直接打挂 fmt 门禁。独立 workspace 让 `runmat-runtime` 成为**它自己那个** workspace 的合法成员，从而名正言顺携带 dev-deps，同时完全不落入根工作区 `--all` / `--workspace` 的扫描范围 |
| 依赖口径 | members / patch 两段各 46 条，与 `third_party/runmat/*` 目录一一对应。patch 不可省：发布物把成员间依赖写成 `version = "=0.6.2"`（无 `path`），不 patch 就会从 crates.io 拉同名发布版，测不到 P8-P13 的补丁 |
| 用法（只做验证，不产出发行物） | `cd third_party/runmat` 后：`cargo metadata`（解析自检）／`cargo test -p runmat-runtime --lib --no-run`（编译自检）／`cargo test -p runmat-runtime --lib stats::random`（P12 rand 对拍 canary）。日常产品构建仍然只在仓库根跑，不看这个目录 |
| Cargo.lock 口径（结论：**gitignore，不提交**） | 理由三条：① 产品构建的锁唯一来源是根 `Cargo.lock`，嵌套 lock 只服务验证、不参与任何发行物；② 提交它等于把某机器某天的解析结果固化，并与根 lock 里的 `runmat-*` 口径形成**第二处真相**（本文件 P10 记过「三处口径漂移」的教训）；③ vendored 目录按 §-升级流程整体重放，第二份 lock 天然是升级噪音。若将来 CI 需要「vendored 测试可复现」，再改为提交 + `--locked`，并在本行补一句说明 |
| 验证（2026-12-22，沙箱 cargo 1.99.0，与本机同版本） | ① 根 `cargo metadata` **exit=0**、根 `Cargo.lock` **零变动**（嵌套 workspace 不改产品解析）；② 根 `cargo fmt --all -- --check` **exit=0、零输出**（未被 `--all` 扫到）；③ `cd third_party/runmat && cargo metadata` **exit=0**（46 members / 777 packages）；④ 嵌套 workspace 内 `cargo test -p runmat-runtime --lib --no-run` **越过全部解析与策略错误**，停在 `error: linker ` + "`cc`" + ` not found`（沙箱无 cc，proc-macro build script 先挂）⇒ **编译结论 INCONCLUSIVE**，待 Windows 回填 |
| 维护约束 | `members` 与 `[patch.crates-io]` 必须与 `third_party/runmat/*` 目录同步增删；校验一行即可：`ls third_party/runmat/*/Cargo.toml | wc -l`（46）与 `grep -c '= { path = ' third_party/runmat/Cargo.toml`（46）、`grep -c '^    "' third_party/runmat/Cargo.toml`（46）三者相等 |
| 回滚 | 删 `third_party/runmat/Cargo.toml` + 删 `.gitignore` 的 P14 两行（等价于逆序应用 `rmws-workspace.patch`）。P13 的 dev-deps 可保留（对产品构建零影响）；若连 P13 一起回退，根工作区即回到「324 条编译错」的原状 |
| 边界 | 未改任何 vendored 业务代码、未改任何测试断言、未动根 `Cargo.toml` / 根 `Cargo.lock`；`.gitignore` 新增两行只作用于嵌套 workspace 的产物与局部 lock |
| HDF5 复用（2026-12-22 追加，`tools/test-hdf5.ps1`） | 现象：嵌套 workspace 里 `cargo test -p runmat-runtime --lib --no-run` 停在 `hdf5-metno-sys-0.12.8`，`build.rs:666 panic: Unable to locate HDF5 root directory and/or headers.`。根因：`static` 是**根侧** `crates/tl-kernel/Cargo.toml:18` 的 `hdf5-metno = { features = ["static"] }` 打开的，而 vendored `runmat-runtime/Cargo.toml:408` 只声明 `hdf5-metno`（不带 static，只有 macOS 分支带 static+zlib），嵌套 workspace 里没有 tl-kernel ⇒ 走「动态发现」分支。正解＝**把 `HDF5_DIR` 指到根 target 里那份已编好的静态 HDF5**（`target\<profile>\build\hdf5-metno-src-*\out`）：该构建 `BUILD_SHARED_LIBS=OFF`（无 `hdf5.dll`），而 hdf5-metno-sys 的 `validate_runtime_version()` 对静态安装有显式兜底（`// If a static-only install there are no dylibs …` + `static_libs = libhdf5.a / hdf5.lib / libhdf5.lib` → 沿用头文件版本），MSVC 下 `rustc-link-lib=dylib=hdf5` 交给 link.exe 的就是 `hdf5.lib`，静态归档同样可链 ⇒ 既不重编、也不需要 DLL、更不伪造。脚本行为：定位 → 校验（`include\H5pubconf.h` + `lib\hdf5.lib`）→ 导出 `HDF5_DIR` → 在嵌套 workspace 跑 `cargo test -p runmat-runtime --lib`；找不到就打印全部候选并 `exit 2`；`-Rebuild` 时先显式写 `CMAKE_GENERATOR='Visual Studio 17 2022'`（docs/development.md 坑 2）再代跑 `cargo build -p tl-kernel`。脚本自测（pwsh 7.4.6，Linux 假树）：PARSE OK；无候选 `exit=2`；命中时子进程实收 `HDF5_DIR`、参数为 `test -p runmat-runtime --lib --no-run`；`-TestFilter stats::random` 参数与退出码透传正确；`-Rebuild` 分支 generator 记账并传递。**HDF5 真实链接结论仍 INCONCLUSIVE**（沙箱无 HDF5 / 无 cc / 无 MSVC），待 Windows 回填 |

| HDF5 复用·**结论修正**（2026-12-22 二次，`tools/test-hdf5.ps1` 重写） | 上一条的「设 `HDF5_DIR` 指到静态 out」在 Windows 上**被源码否决**：`hdf5-metno-sys-0.12.8/build.rs:576-590 validate_env_path()` 第一句就是 `inc_dir.parent().unwrap().join("bin").canonicalize().unwrap()`（第 **580** 行），静态安装没有 `bin\` ⇒ `Err(NotFound)` panic；即便手工建空 `bin\`，下一句还会 `panic!("{bin_dir} not found in PATH.")`，且静态安装也没有 `hdf5.dll`。故改为「与根同口径的 static」：新增基础设施成员 `third_party/runmat/_tl-hdf5-static`（空 lib，只写 `hdf5-metno = { features = ["static"] }`，等价 `crates/tl-kernel/Cargo.toml:18`），使 hdf5-metno-sys 走源码构建分支、不再做 HDF5_DIR / PATH / DLL 校验；「不重编」改用两条杠杆：`CARGO_TARGET_DIR=<repo>\target`（复用根已编产物）+ 用根 `Cargo.lock` 覆盖嵌套 lock（版本对齐才可能 fingerprint 命中）。**feature 只在同一次构建内取并集**：`cargo tree -p runmat-runtime -e features` 看不到 static，加上 `-p _tl-hdf5-static` 才出现 `hdf5-metno feature "static"`（实测），故实际命令为 `cargo test -p runmat-runtime -p _tl-hdf5-static --lib [--no-run\|<filter>]`。脚本对六个候选逐个按真实判据打印 `include\H5pubconf.h` / `lib\hdf5.lib` / `bin\` / `bin 在 PATH` / `dll` 与「过 580」判定；`-ReuseOnly` 无一可过则 `exit 2`；重编路径由 `-IsolatedTarget` + `-CMakeGenerator`（默认 `Visual Studio 17 2022`）/ `-CMakeBin` 承接。脚本自测（pwsh 7.4.6 假树）：PARSE OK；六候选全 `过 580=False` → 路径 B，子进程实收 `CMAKE_GENERATOR`、`CARGO_TARGET_DIR`、lock 已按根覆盖、参数含 `-p _tl-hdf5-static`；伪造一个带 `bin\` 且在 PATH 的候选 → 路径 A 正确设 `HDF5_DIR` 且不带 forcing 包；`-ReuseOnly` → `exit 2`。**真实 HDF5 编译/链接仍 INCONCLUSIVE**（沙箱无 HDF5 / cc / MSVC） |
| P14 维护约束·**更新** | `members` 由 46 变 **47**（46 个上游 crate + 1 个基础设施成员 `_tl-hdf5-static`）；`[patch.crates-io]` 仍 46 条。自检：`grep -c '^    "' third_party/runmat/Cargo.toml` = 47、`grep -c '= { path = ' third_party/runmat/Cargo.toml` = 46、`ls third_party/runmat/*/Cargo.toml \| wc -l` = 46 |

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
| P12 RAND-PARITY canary | `runmat-runtime/src/builtins/stats/random/rng.rs:1061-1386`（**仅 `#[cfg(test)]` 模块**） | 自身：`twister_state_parity::rand_reference_files_decode_to_mt19937_state`（常开）＋ `twister_state_parity::rand_host_stream_matches_matlab_r2026a_twister`（`#[ignore]`，引擎补齐后启用） |
| P13 测试可编译性 | `runmat-runtime/Cargo.toml`（`matfile-tests` feature + 3 段 `[dev-dependencies]`）、`save.rs:1266`（测试模块 feature 门）、`bvpxtend.rs:421` / `deval.rs:465` / `odextend.rs:602`（`.err().expect`） | 无新增 canary；验收＝`cargo test -p runmat-runtime --lib --no-run` 能编译 |
| P14 vendored 独立 workspace | `third_party/runmat/Cargo.toml`（46 members + 46 patch）、根 `.gitignore`（2 行） | 无新增 canary；验收＝`cd third_party/runmat && cargo metadata` exit 0，且根 `cargo metadata` / `cargo fmt --all -- --check` 仍为 0 |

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

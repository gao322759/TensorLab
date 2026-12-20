# RunMat 0.6.2 内核嵌入笔记

> TensorLab 的内核是 [RunMat](https://github.com/runmat-org/runmat) 0.6.2（**Apache-2.0 / MIT 双许可**），
> 通过 `runmat-core` 的 `RunMatSession` 嵌入。本文件记录**经源码验证**的嵌入 API 契约，来源：
> `crates.io` 发布的 `runmat-core 0.6.2` / `runmat-runtime 0.6.2` 源码包（clean-room 使用：只读公开 API，不抄实现）。

## 版本与兼容目标

| 项 | 值 |
|----|----|
| 兼容 pin | MATLAB R2026a（`version("-release")` 返回该 pin；`verLessThan` 比较 26.1） |
| 发布日期 | 2026-08-28 |
| 许可 | **Apache-2.0 / MIT 双许可**（crate 元数据声明 MIT，仓库主许可 Apache-2.0；两者均允许静态链接闭源/开源衍生） |
| 内置函数 | 1200+（含 linalg、fft、统计、绘图 30+ 类型、ODE、表格） |

## Crate 拓扑（仅列我们依赖的）

- `runmat-core 0.6.2` — session 引擎 + ABI。feature：`default=["jit"]`。
- `runmat-runtime 0.6.2` — 内置函数、绘图语义、replay 编解码。feature：`default=["plot-core"]`。
- `runmat-value` — Value 类型。
- `runmat-plot` — Figure/FigureScene 图形模型（plot-core 拉入）。

## Session 执行（runmat-core）

```rust
// 创建：JIT 默认开启（feature "jit"）
let mut session = RunMatSession::new()?;            // 或 with_options(enable_jit, verbose)
session.set_compat_mode(runmat_core::CompatMode::Matlab); // 默认即 Matlab

// TensorLab 宿主封装：Engine::new() = JIT on；Engine::with_jit(false) = 解释器-only
// let mut engine = tl_commands::Engine::with_jit(false)?;
// JIT 生效需要同一 unit 重复执行（tiering 默认 8 次调用 / 32 次回边）；
// 一次性 tensorlab run 报 [VM] 是预期行为，见 docs/jit-benchmarks.md。

// 请求
let req = runmat_core::abi::ExecutionRequest::for_source(
    runmat_core::abi::SourceInput::Text { name: "script.m".into(), text: src },
    session.compat_mode(),
    runmat_core::abi::HostExecutionPolicy::default(),
    session.workspace_handle(),
);
let resp: ExecutionResponse = futures::executor::block_on(session.execute_request(req));
// ExecutionResponse { source_context, result: Result<ExecutionOutcome, RunError> }
```

`ExecutionOutcome` 关键字段：

| 字段 | 类型 | 用途 |
|------|------|------|
| `flow` | `RuntimeFlow`（NoValue/Single/OutputList/CommaList/DynamicList） | 语句级返回值 |
| `streams` | `Vec<ExecutionStreamEntry{stream: Stdout|Stderr|ClearScreen, text, timestamp_ms}>` | 控制台输出（disp/fprintf/clc） |
| `display_events` | `Vec<DisplayEvent{label: DisplayLabel, value: Value, span}>` | 回显（无分号语句的 `x = ...`） |
| `diagnostics` | `Vec<RuntimeDiagnostic{code, severity: Error|Warning|Info|Hint, message, span, callstack}>` | 错误/警告（成功也可带 warning） |
| `figures_touched` | `Vec<u32>` | 本次执行触及的 figure handle |
| `effects` | `Vec<ObservedEffect>` | workspace clear / cd / path 变化等副作用 |
| `workspace_delta` | `WorkspaceDelta{version, upserts, removals, full_snapshot_required}` | 变量面板增量 |
| `execution_time_ms` / `used_jit` | u64 / bool | 状态栏 |
| `profiling` | `Option<ExecutionProfiling{total_ms, cpu_ms, gpu_ms, kernel_count}>` | 性能 |

错误：`RunError::Runtime(RuntimeError)`（`.message()`、`.identifier()`、callstack）。

## Workspace（runmat-core::session）

- `session.workspace_snapshot() -> WorkspaceSnapshot{full, version, values: Vec<WorkspaceEntry>}`，字段：
  `name / class_name / dtype / shape / is_gpu / size_bytes / preview / residency / preview_token`。
- `session.materialize_variable(target, options) -> MaterializedVariable`（async；展开大变量时才用）。
- `session.clear_variables()`。
- `session.export_workspace_state(mode) -> Option<Vec<u8>>` / `import_workspace_state(bytes)`（字节级 replay，用于 save/load 会话）。

## 图窗（runmat-runtime::builtins::plotting，feature "plot-core"）

- 执行后按 `figures_touched` 导出：
  `runmat_runtime::builtins::plotting::export_figure_scene(handle) -> BuiltinResult<Option<Vec<u8>>>`（async）。
- 返回 JSON：`{schemaVersion, layout: FigureLayout, metadata: FigureMetadata, plots: [ScenePlot…]}`（camelCase）。
- `ScenePlot` 为 tag=kind 的枚举：`line / scatter / bar / stairs / stem / area / errorbar / surface / mesh / line3 / scatter3 / contour / pie / referenceLine / quiver / patch …`，
  数值字段为 `{storage:{dtype,values}, shape}`；surface/mesh/scatter3 大数据可能为 `{refKind:"runmat-data-array-v1", datasetPath, array, shape, chunks}` 数据集引用（decode 时自动水合）。
- `import_figure_scene(bytes)` 可恢复 figure（MCP/桌面端回放用）。
- `clone_figure(handle)`、`current_figure_handle_if_exists()`、`close_all` 语义走 `close` builtins（`close all` 在 m 代码里执行）。

## 控制与输入

- 取消：`session.cancel_execution()`（协作式；VM 在步骤间轮询 interrupt flag）。
- `input()`：`session.install_async_input_handler(Fn(InputRequest)->Fut<InputResponse>)`；CLI 可不装（回落终端）。

## display 语义

- 无分号回显 = `display_events`（label=变量名或 Anonymous），值格式化由 runmat-value 的 FormatMode 完成；
  TensorLab L0 另提供 UI 预览格式化（short/long）。
- `type_info`：分号抑制输出时的类型提示。

## 已验证的坑

1. `execute_request` 是 `async fn`，同 session 不允许并发执行（`ActiveExecutionGuard`）；桌面端 stop 需 `cancel_execution` + 等待返回。
2. runmat-core 依赖树很大（parser/hir/mir/vm/runtime 全量链接）；冷构建时间长是预期内的。
3. codeload.github.com 对大 tarball 易截断/限流；用 `static.crates.io` 的 .crate 包做源码核对更可靠。
4. `docs.rs` 对 runmat 0.6.x 构建失败（部分依赖编译环境问题），API 以源码包为准。
5. session 默认 `compat_mode = CompatMode::Matlab`（init.rs），无需手动设置。
6. **无 `help` 内置函数**（源码核验：builtin catalog 仅 6 条元数据，`fft`/`findobj`/`version`/`fprintf` 均已注册，`help` 缺失）。直接执行 `help('x')` 会触发内核未定义函数深递归 → **主线程栈溢出**。TensorLab 在 tl-commands `repl_line` 层拦截 `help`（tl-interpreter 提供宿主文档表）。
7. **深递归栈溢出**：即使正常代码，内核 parser/eval 递归深度也远超 Windows 主线程默认栈。三个 App 必须在 **64 MiB 大栈工作线程**上跑 Engine（`std::thread::Builder::stack_size(64<<20)`）；`cargo test` 的测试线程默认栈较大故不复现。
8. `Span { start, end }` 是**字节偏移**（非行列），行号需宿主持有源码换算（数 `\n`）。
9. `BindingName(pub String)`：`DisplayLabel::Binding` 取 `&name.0` 得 `&str`。
10. 语义注意：`'a' + 'b'` 是字符数组算术（非拼接）；string `"a" + "b"` 拼接在 0.6.2 中**不支持**（plus 仅收 numeric/logical），用 `strcat`。`magic(4)` 行列式为 0（奇异，真 MATLAB 同样拒绝 inv）。
11. **FigureScene 实测 schema（与 runmat_plot 类型声明不一致！）**：`export_figure_scene` 输出的 replay 载荷是 envelope `{ createdAt, figure: { layout, metadata, plots } }`；`layout`/`metadata` 为 camelCase（`axesRows`/`axesMetadata`/`title`/`xLabel`/`gridEnabled`，per-axes 元数据在 `metadata.axesMetadata[i]`）；但 `plots` 数组元素是**内部 `kind` 标记 + snake_case 字段**：`{ kind: "line", x, y, color_rgba: [f32;4], line_width, line_style: "Solid"|"Dashed"|…, axes_index, label, visible }`（bar 用 `labels`/`values`/`bar_width`，stem 用 `baseline`/`marker_size`）。前端渲染器见 `apps/tl-desktop/ui/index.html` 的 `figureSvg()`；防回归测试 `demo_reports_have_expected_shape`。
12. 内核 figure 状态是**进程级全局**：并行测试/cargo test 多测试共享 handle 计数，`figures_touched` 可能混入其他执行创建的 figure。断言/渲染不要依赖 figure 顺序。
13. **搜索路径支持纯 m 工具箱**（`addpath`/`genpath`/`which`/`path` 均为 builtin，实测 `exist=5`）：`addpath('<dir>')` 后该目录下的 `<fn>.m` 函数**立即可调用并跨执行持久**；`which('fn')` 返回绝对路径；`exist('fn')` 返回 2。这是 v0.2 交付工具箱缺口的机制（见 [decisions.md](decisions.md) ADR-012）。
14. **文件函数不支持 `nargin`/`varargin`**（重要约束）：从搜索路径加载的 `.m` 函数若使用 `nargin` → 编译失败 `local may be read before it is assigned`（MIR `RM-MIR0001`）；若使用 `varargin{...}` → 编译失败 `brace indexing requires a cell-like value`。同样的写法在**内联定义的函数**里是支持的（见 runmat-core `tests.rs`）。**替代方案：用 `arguments` 块声明可选参数**（R2019b+ 现代风格），实测文件函数可用：
    ```matlab
    function y = opt(x, p)
        arguments
            x double
            p double = 1     % 默认值
        end
        y = x * p;
    end
    ```
    >  错误信息里的**文件名可能被误归属**：`addpath` 会预编译目录内所有 `.m`，某个文件编译失败时报出的名字可能是同目录另一个文件。排查时逐个文件隔离。
15. **静态分析较严**：`if c, p = 1; else, p = 2; end` 后的 `p` 可能被判为 `RM-MIR0002`（部分路径未赋值）。写工具箱代码时**先给默认值再在分支里覆盖**，或直接用 `arguments` 块默认值。
16. **标量不是"张量"，切片操作会报错**：
    - `x(:)` 对标量 → `Slicing only supported on tensors`；
    - `V(:,1) = scalar` → `Slicing assignment only supported on tensors or string arrays`；
    - `scalar(1)` → 同上。
    标量与 1×1 张量不等价。工具箱代码若可能收到标量，需在入口显式转成向量（但 `reshape` 见坑 17）。
17. **`reshape` 在个别函数体内会触发内核栈溢出**（进程级崩溃 `0xC00000FD`，不可 try/catch）：实测 `x0 = reshape(x0, numel(x0), 1)` 在 `fminsearch.m` 内稳定崩溃，而同样的 `reshape(x, numel(x), 1)` 在 `xcorr.m`/`moment.m` 内正常。规避：优先用 `x(:)`（非标量时）；必须在函数体内 reshape 时做等价改写并**单独验证**。**任何新增工具箱函数都必须在 `target/debug/tensorlab.exe` 上实跑验证，不能只看编译通过。**
18. **`exist()` 不是可靠的覆盖判据**：`exist('abs')` 返回 0，但 `abs(-3)` 正常工作（部分函数以特殊形式/算子注册）。做函数覆盖统计时需对返回 0 的项再实测调用一次。（v0.2 的 137 个"缺口"里因此可能混入少量实际可用的项。）
19. **内核缺失的常用函数**（实测 `exist=0` 且调用报 Undefined function）：`expm`、`padarray`、`im2col`、`colfilt`、`nlfilter`、`medfilt2`、`ordfilt2`、`chi2inv`、`gammainc`、`erfc`、`beta`、`betainc`、`poly`、`dct`/`idct`、`interp3`、`griddata`、`struct2cell`、`cell2struct`、`isstruct`、`iscell`、`fieldnames`（对 handle/对象）、`nargin`/`varargin`（见坑 14）。这些由 TensorLab 工具箱补齐或在文档中标 ➖/⬜。**注意：`struct` 本身可用（见坑 31），`exist('struct')` 返回 0 属于坑 18 的误判。**
20. **`min`/`max` 偶发编译期误判**：在特定组合下（实测含 `arguments` 默认值 + 对整个索引向量做 `min/max(vector, scalar)` 钳制）函数文件编译失败：`reduction dimensions use one-based indexing`。同样的写法在脚本或简化函数中正常。**规避：对索引/边界的钳制一律用标量 `if`，不要对索引向量整体调用 `min`/`max`。**
21. **`filtfilt` 长度约束**：要求信号长度 > `3*(nfilt-1)`，短信号直接报错 `signal length must be greater than ...`。工具箱中需按长度回退到 `filter`。
22. **`tf` / `ss` 模型对象的属性可读**（无需 OOP 支持）：
    - `tf(1,[1 2 1])` → `class` 为 `tf`；可读 `.Numerator`（double 向量）、`.Denominator`、`.Variable`（char，'s'）、`.Ts`（0 表示连续）、`.InputDelay`；
    - `ss(A,B,C,D)` → `class` 为 `ss`；可读 `.A`/`.B`/`.C`/`.D`/`.Ts`（无 `.Numerator`）；
    - 因此工具箱可用纯 m 实现 `tfdata`/`series`/`parallel`/`evalfr`/`freqresp`/`bode`/`margin`/`isct`/`isdt` 等（`zpk`/`pid` 需要 classdef 模型类；0.6.2 的 classdef 仅在 Path 请求下可用，见坑 31，`Engine::run` 用的是 Text 请求）。
23. **1×1 张量 + 变量下标赋值会失败**：`W = zeros(1,1); k = 1; W(k) = 1;` → `Slicing assignment only supported on tensors or string arrays`；但**字面量**下标 `W(1) = 1` 正常。规避：把数组至少分配 2 个元素（`zeros(n+1,1)`），或对 n==1 走专门分支。实测受影响：`quadprog` 的工作集/乘子数组、`tf2ss`/`ss2tf` 的一阶系统。
24. **`fminsearch`/`ss2tf` 等对 `reshape` 的规避已验证有效**：改用元素循环读写后不再崩溃；新增函数一律不写 `reshape`。
25. **目录级函数解析污染（K13，RunMat 0.6.2，2026-10-17 定位）**：同一目录下的**语义函数定义达到 3 个**时，目录级函数解析表会错位（实测 3/4/5/6 个均错位，1/2 个正常）。最小复现见 `repro/k13-quadprog-pollution/`（一个目录 + 两个 `.m`）：`fminsearch.m`（只做一次 `fun(x)` 调用）+ `quadprog.m`（公开函数 + 同文件局部函数）→ `addpath` 后调用 `fminsearch` 报 `Not enough input arguments.`；只放 `fminsearch.m` 时正常。错位目标不同，症状也不同：`Not enough input arguments`、`shape mismatch for slice assign`，或**静默返回错误数值**（错绑到 1 参数兄弟函数时）。v0.2 的完整 `quadprog`（工作集循环 + 乘子下降）正是因此被阻塞。回归看门狗：`cargo test -p tl-kernel --test kernel_canaries k13_quadprog_pollutes_same_directory_fminsearch -- --nocapture`。上游 issue 草稿见 [../repro/README.md](../repro/README.md)。
    > **2026-12-03 标注（未定论，不改上述阈值）**：本条阈值与在用现状存在**未解释冲突**——`toolbox/` 下 9 个目录的语义函数定义数均 ≥3，却由 `Engine::mount_toolbox` 无条件挂载并交付使用：`ml-elfun` 26、`ml-specfun` 26、`ml-elmat` 18、`stats` 9、`optim_batch` 5、`control` 30 文件/33 定义、`image` 28/33、`signal` 19/25、`sickh_tools` 4/3；其中 5 个目录（`ml-elfun` 26 / `ml-specfun` 26 / `ml-elmat` 18 / `stats` 9 / `optim_batch` 5 个定义）全为单定义文件，且前三个有历史对拍全过台账（182/182/121 PASS），却一直由 `mount_toolbox` 挂载在用、未见静默错值报告；原因尚未查明。静态判定表 9/9 为「无法判定」（本机无 cargo，未实跑）。已补 **3 条整目录挂载数值 canary**（`k13_toolbox_control_canary` / `k13_toolbox_image_canary` / `k13_toolbox_signal_canary`），**均未执行**。证据：`artifacts/2026-12-02/chat-1/outputs/k13-canary-brief.md` §2 判定表 + **§5 静态收窄**；摘要见 `docs/review/2026-12-03-K13-标注记录.md`。§5 另记：`RUN_REPORT.md:15-17` 有 `ml-elfun` 26/182/182、`ml-specfun` 26/182/182、`ml-elmat` 18/121/121 的 R2026a 现场对拍台账（`target/report-*.md` 未随附，无法二次核验），`:433` 记删桩后 elmat 复跑仍 0 FAIL；`stats`/`optim_batch` 无任何静态证据；`k13_isolation_canary.rs` 6 个测试全为 inline `SourceInput::Text`，仅 `:327` 涉整棵 toolbox 挂载且不取 control/image/signal 真值——故「规则描述不完整」更可能，但**无静态证据可判，仍需工具链**。
    > **2026-12-06 工具链实跑收尾（本条 K13 状态更新；工具链前提已更正：cargo 1.99.0 / rustc 1.99.0 在 `C:\Users\admin\.cargo\bin`，不在 PATH）**：四个 canary 全部跑完——`k13_isolation_canary` **6/6 pass**（3 定义错绑、1 参数兄弟静默错值、跨目录隔离、独立包目录、坏布局）⇒ **合成 repro 的目录级解析污染仍复现，缺陷未消失，`quadprog` 仍须走独立包目录**；`k13_toolbox_image_canary`（28 文件/33 定义）**3/3 pass**、`k13_toolbox_signal_canary`（19/25）**2/2 pass** ⇒ 整目录挂载取真值全部正确，**「定义数 ≥3 即错位」的绝对表述不成立**，应改述为「**特定目录布局下解析表错绑**（同文件公开+局部函数、调用参数个数等组合），与单目录定义数无严格等价关系」。`k13_toolbox_control_canary` 2 pass / 1 fail，失败项为 `Undefined property 'Numerator' for class ss`（`c2d(ss)` 输入），**与 K13 无关**，属 L7 toolbox `c2d` 缺陷（`c2d(tf)` 数值正确：num=0.09516、den=[1 -0.90484]），已转 toolbox-lead。完整证据见 `docs/review/2026-12-06-kernel-3verdicts.md` §三·A。
26. **目录级污染的第二种表现（K14）**：编译错误会被归属到同目录的另一个无辜文件——`lsqlin.m` 旁边放一个使用 `nargin`/`varargin` 的兄弟文件时，调用 `lsqlin` 报 `Could not compile function source '.../lsqlin.m': local may be read before it is assigned`（错误实际来自兄弟文件）。v0.2 还观测到调用被错误绑定：`semantic function lsqnonneg expected 2 inputs, got 9`。最小复现 `repro/k14-lsqlin-pollution/` 用函数句柄调用稳定复现同一解析错位：`cargo test -p tl-kernel --test kernel_canaries k14_lsqlin_pollutes_same_directory_fminsearch -- --nocapture`。**规避：把新增的复杂函数放进独立子目录**（`addpath(genpath(...))` 会递归挂载）；风险函数交付后回归同目录旧函数。
27. **工具箱函数里的匿名函数闭包会丢环境（K15，已不复现）**：v0.2 在 `.m` 文件函数内写 `pen = @(z) helper(fun, z, A, b, mu)` 并传给 `fminsearch`，会报 `Not enough input arguments`。**2026-10-17 用 RunMat 0.6.2 + 完整 `fminsearch` 实测两种写法（helper 独立文件 / 同文件局部函数）都正常**，解 ≈ `[1.90909, 1]`。注意：若把 `fminsearch` 换成"只调用一次句柄"的最小 victim 并放进 3 函数目录，会触发 K13 的目录级错位（`Inner matrix dimensions must agree`），不要误判为 K15。canary `k15_closure_keeps_captured_environment` 防止回退；v0.2 的 `fmincon`/`ga`/`patternsearch` 仍保留"惩罚项在调用点内联展开"的写法，可读性优先时再改回闭包。
28. **对切片做后缀转置会被忽略（K16，仍复现）**：`a = x(2:end-1)'` 在 RunMat 0.6.2 上仍返回列向量（`size(a)` 为 `30x1`），而完整转置 `x'` 正常（`1x32`）。**规避：不要依赖"切片后立即转置"，改成逐元素循环或显式构造行向量**。canary `k16_slice_suffix_transpose_is_ignored` 固定该行为；内核修复后测试会主动失败，按提示改断言并移除规避写法。
29. **标量归约/单根返回（K17，已对齐 MATLAB）**：2026-10-17 实测 `max([1 5 3])` 返回 `1x1` 标量；`roots([1 -2])` 返回 `1x1`，`p(1)` 可正常取值。旧行为（同形状向量 / 标量 `Complex`）不再复现。canary `k17_scalar_reduction_and_single_root_are_matlab_compatible` 防止回退；工具箱里已有的 `max(max(v))` 写法可以保留，但不是必需。
30. **`tf` 会裁剪分子前导零**：`tf([0 1],[1 1])` 的 `.Numerator` 只保留 `[1]`；`tf2zp` 因此需要先剥离前导零再 `roots`（v0.2 已修）。同理，`ss2tf` 返回的严格真分式分子含前导 0，直接喂给 `tf2zp` 会多出一个原点零点。
31. **`struct` 与 `classdef` 的真实可用性（v0.3 实测，推翻旧结论）**：
    - `struct()` 可用：`s = struct('a', 1, 'b', 2)`、`s.c = 3`、`s.(name) = v` 动态字段赋值、`getfield`/`setfield`/`fieldnames`/`isfield` 均正常；`class(s)` 返回 `struct`。
    - 结构体数组只能用构造器创建：`s = struct('f', {v1, v2})` 得到 1×2；`s(2).a = 2` 自动扩展会报 `Struct subscript out of bounds`。
    - 仍缺 `isstruct`/`iscell`：用 `strcmp(class(x), 'struct')` / `strcmp(class(x), 'cell')` 判断。
    - **`classdef` 可用，但只在 `SourceInput::Path` 请求下生效**：0.6.2 会加载脚本同目录的 class 文件（`Vec2.m` + `main.m` 实测 `class(p)=='Vec2'`、`p.magnitude()==5`）；`SourceInput::Text` 不加载 classdef。Path 请求的 workspace delta 使用 `WorkspaceBindingKey::SourceBinding`，不是 `Interactive`。
    - 因此 `strel`/`bwconncomp`/`regionprops` 等 struct 返回函数已可交付（v0.3 已落地）；`zpk`/`pid` 等 class 对象函数在文件执行（CLI/MCP/demo）下已具备运行条件，`Engine::run_path` 与 `run_file` 已切换为 Path 请求（见 [ADR-013](decisions.md)）；REPL/桌面缓冲区仍走 Text。
32. **取消/中断的跨层验证拓扑：`Engine` 不是 `Send`（2026-12-07）**
    - `Engine` 内含 `RunMatSession` → `GcHandle`，**不能跨线程移动**：把 `Engine` 移进 `thread::spawn` 闭包直接编译失败 `E0277: Engine cannot be sent between threads safely`（首次编写本用例时即踩到）。
    - 正确拓扑（与桌面端 / MCP 侧一致）：**由工作线程自己 `Engine::new()`**，只把 `interrupt_handle()` 返回的 `Arc<AtomicBool>`（`Send`）经 channel 交回控制线程置位。
    - 形状实测（2026-12-07，`cargo test -p tl-kernel --test cancel_single_statement_loop -- --test-threads=1` → **4/4 pass**）：`while true; end`（单语句空体）、`while true; x = 1; end`、`y = 0;` + 空体 while、`for i = 1:1e12; end` 四种形状在置位后**均 < 2s 返回**并带取消诊断（`Execution cancelled by user`）；CLI 端同一形状表现 `exit 124` + `[VM ~300–500 ms]`。
    - 用例内置**测试内看门狗**（`mpsc::recv_timeout(6s)`）：内核若回退到不回读标志，用例以断言失败结束而非永久挂死（worker 线程随进程回收）。**不要去掉看门狗、不要改回直接 `join`**。反向对照（2026-12-07）：注释掉 `interrupt.store(true, …)` 后该用例 6.78s 超时失败 ⇒ 看门狗非空转。
    - 排障教训（与 K13/K14 同类，属「症状归属」陷阱）：**控制台「不退出」≠ 内核不读中断标志**。若 stderr 只有 `timed out`、缺少 `[VM xxx ms]` 与 `Execution cancelled by user`，则是**宿主硬看门狗先退**（L8 侧宽限已由 2s 调至 5s），不是内核缺陷；跨层排障必须先固定 exe 的 `sha256`，否则旧产物被后续构建覆盖后无法回溯（2026-12-06 的「单语句空体循环挂死」上报即由此误判，现记「未定 → 当前不复现」，上报已撤回）。

33. **标量上的 `(:)` 切片走的是另一条指令路径（K2，2026-12-07 已修）**
    - **现象**：`x = 5; v = x(:);` 报 `Slicing only supported on tensors`；`x(:) = 7` 报同名错误；
      而**向量/矩阵**的 `(:)` 完全正常（`4x1`→`4x1` 列主序），所以极易误判为「切片整体不可用」。
    - **根因**：`Instr::IndexSlice` / `IndexSliceExpr` 的实现只处理「张量」变体，`Value::Num/Int/Bool/Complex`
      落进 `other => Err(Slicing only supported on tensors)` 的兜底；MATLAB 语义里标量就是 `1x1`，`x(:)` 应返回自身且类不变。
    - **最小复现与回归**：`crates/tl-kernel/tests/k2_scalar_colon.rs`（9 test，8 pass + 1 `#[ignore]` 冻结残留缺口），
      `cargo test -p tl-kernel --test k2_scalar_colon`；补丁位置
      `third_party/runmat/runmat-vm/src/interpreter/dispatch/indexing.rs`（新增标量选择辅助 + 4 处接线）。
    - **注意**：容易重复踩的第二个坑（`Instr::Index` 不是同一条路径）**：`x(1,1)`、`x(end)`、`x(2)`、`b(1)`、`z(1)`
      走的是 `Instr::Index` → `paren_index_value` → `builtins/common/indexing.rs` 的 `generic_index` 标量分支，
      **该分支只放行 `indices.len()==1 && indices[0]==1.0`**，Bool/Complex 直接落到 `Cannot index value of type …`。
      修了 `(:)` **不会**顺带修好这些形态——不要以为「K2 修完索引就都通了」（见 `docs/gaps.md` K2 行 + `TL-K2-INDEX-FORMS`）。
    - **证据口径**：438 例探针集 before `AC7FF940…` / after `4D49D626…`，零退化（`OK→OK` 105 条同 dims 值变化 0、
      `OK→FUNC` 0、`SERIALIZE→FUNC` 0）；MATLAB 数值一致条数 67 → 240。完整数据见
      `docs/review/2026-12-07-K2-scalar-colon.md`。

### 坑 34：`arguments` 块必填参数缺参调用**不报错**（K44，2026-12-07 已修）

- **现象**：`function req2(x); arguments x; end; end` 被 `req2()` 调用时**静默成功、正常返回**；
  只有函数体**恰好读了** `x` 时才会报 `Not enough input arguments.`（那是「读未赋值变量」的副作用，不是元数校验）。
  ⇒ 所有「少传参数」形态的 abnormal 用例在 TL 下**假通过**。
- **根因**：`PreparedFunctionInputs.fixed: Vec<Option<Value>>` 允许 `None` 表示「未赋值」，注释原文
  「`None` preserves MATLAB's unassigned state for an omitted argument that has no default」；
  `prepare_function_inputs_async`（`runmat-runtime/src/call/function_abi.rs`）只校验「多传」
  （`supplied.len() > fixed_input_count && !accepts_varargin`），从不校验「必填缺失」。
- **修复**：defaults 应用与 validate 之后、`varargin` 打包之前追加：任一
  `spec.default_value.is_none() && fixed[spec.input_index].is_none()` ⇒ `semantic_error("NotEnoughInputs", "Not enough input arguments.")`。
  只作用于 `arguments` 块声明且无默认值者；有默认值的可选参数、老式 `nargin` 函数、`varargin` 形参、
  多传判定、输出侧 `collect_function_outputs` 均不受影响（vendor patch **P9**，见 `third_party/runmat/PATCHES.md`）。
- **最小复现与回归**：`crates/tl-kernel/tests/k44_arity.rs`（7 test，`cargo test -p tl-kernel --test k44_arity`）；
  关键例 `required_argument_missing_is_rejected_at_call_time` 用**体内不读变量**的 `req2` 形态，断言「body 没跑 + 调用没返回」。
- **两条判据陷阱（后勿重踩）**：
  1. 「报 `Not enough input arguments.`」**不等于**元数校验生效——体内读未赋值变量也报这句；只有「体内不读仍被拒」才算真校验。
  2. 判断「多取输出是否被拒」**不能只看 exit code**：`tl run <函数文件>.m` 只定义不执行（exit=0、零输出），
     REPL 会打印 `expected 2 outputs, got 3` 但进程 exit=0；判据必须是错误文本（`report.error`）。

### 坑 35：`roots` 三次分支（Cardano）返回**非根值**（K48，2026-12-07 已修）

- **现象**：`roots([1 -4 6 -4])`（真根 `2, 1±1i`）给 `2.3660-0.2113i / 0.6340+0.7887i / 1-0.5774i`，
  `max|polyval(p, r)| = 1.2171612389003688`（**量级 1，根本不是根**）；而 `eig([4 -6 4;1 0 0;0 1 0])` = `2, 1±1i` 正确
  ⇒ 错在 `roots` 的三次闭式分支，不在特征值求解器。下游 `poly`/`residue`/`tf2zp`/`ss2zp`（三阶分母）全部被污染。
- **根因**：旧 `roots.rs::cubic_roots` 对 `-q/2 ± sqrt(Δ)` 一律 `Complex64::powf(1.0/3.0)` 取**复立方根主值**。
  `Δ > 0` 时 `-q/2 - sqrt(Δ)` 是负实数，其复立方根主值落在 `e^{iπ/3}` 方向，而正确取法是**实数** `cbrt`
  （负实数的实数立方根仍为负实数）⇒ `u·v ≠ -p/3` ⇒ 三个根全部偏移。
- **修复**（vendor patch **P10**，见 `third_party/runmat/PATCHES.md`）：度 3 分派——实系数走 `cubic_roots_real`
  按判别式三分支（`Δ>0` 实数 `cbrt` / `Δ=0` 闭式重根 / `Δ<0` 三角式），复系数不判别式、落回「伴随矩阵 + Schur」。
- **回归**：`crates/tl-kernel/tests/roots_cubic.rs`（5 test，`cargo test -p tl-kernel --test roots_cubic`）；
  其中 `dispatch_branches_have_distinct_fingerprints` 是**防静默**的关键——只断言"是根"（残差）**验不出分派错误**。
  **实测（2026-12-07 13:51）：5 passed / 0 failed**；真 exe 上同一表达式残差由 `1.2171612389003688` 降到 `8.8818e-16`。
- **写这个 canary 时踩过的坑（后勿重踩）**：测试里生成的 `.m` 脚本若用**换行**分隔 cell 字面量的行
  （`polys = {\n [1 -4 6 -4]\n [1 3 3 1]\n}`），TL 解析器会报
  `Syntax error at position N: expected '}' to close cell literal (found: '[')`——**只吃 `;`**。
  该失败会伪装成"实现错"，实为 L3 解析层的 MATLAB 兼容缺口（已单独立项）；探针见 `.tmp\k48\cell_newline.m` vs `cell_semi.m`。
- **两条判据陷阱（后勿重踩）**：
  1. **「`polyval` 残差小」推不出「根准」**：重根邻域残差是偏移的 `m` 次方，偏移 `1e-5` 的三重根残差只有 `1e-15`。
     判精度必须看**根对真值的偏移**。详见 `docs/testing/root-accuracy-metric-trap.md`。
  2. **闭式 vs 迭代的"精确性差异"是特性不是缺陷**：`Δ=0` 闭式给**逐位精确**的三重根（`-1 + 0i`），
     MATLAB（`eig(compan(p))`）给 `-0.99999671±5.6968e-6i`。**不要为了"像 MATLAB"把精确值换成分裂值**。

### 坑 36：「文件已还原」≠「构建看见了变化」——mtime 比产物旧时 cargo 静默命中缓存（2026-12-07）

- **现象**：变异验证（临时删 `run.rs` 的 `error.is_some() ||`）后，用 `Copy-Item` 从备份还原 `run.rs`，
  **`sha256` 立刻回到干净值** `E241508DCF025531B90EDE32538F1A13C89FE902343736CBF82CF34C9F742B9D`（94,099 B），
  但重跑 canary 仍 **FAILED 3**（①`y = error('boom')`、②`z = no_such_fn_xyz_1234()`、④`x=1⏎y=error('boom')`）。
- **根因**：`Copy-Item` 会把源文件的 **LastWriteTime 一并还原**（12:21:14），而变异态那次构建发生在 14:00–14:08。
  ⇒ 源文件 mtime **比构建产物更旧** ⇒ cargo 的 mtime 指纹判定「源未变」⇒ **复用变异后的 rlib**，
  测试跑的是**变异代码**。判断依据就在日志里：**14:19:28→14:19:32 只用了 4 秒，且没有任何 `Compiling` 行**。
- **正确做法**：
  1. 还原后**刷新 mtime**（`(Get-Item $p).LastWriteTime = Get-Date`，内容不变、`sha256` 不变，仅让构建系统看见）；
     或 `cargo clean -p runmat-core`（本例工作纪律不允许 `cargo clean`，故取刷新 mtime）；
  2. **双判「真重编」**：①构建耗时（本例重编 `runmat-core`+`tl-kernel`+test bin = **6m49s**，吃缓存 = **4s**）；
     ②**产物 mtime 晚于起编时刻**（test bin `14:30:36` > START `14:23:52`）；日志里必须出现 `Compiling <crate>` 行。
- **判据一句话**：**`sha256` 相等 ≠ 构建看见了变化**。sha 证明"文件内容对了"，只有「耗时 + 产物 mtime + `Compiling` 行」
  才证明"跑的是这份内容"。只看 sha 就宣布"已恢复"，会得到"日志正常、测试跑完、结论错"的最阴失效。
- **锚点表口径（因此而来的变化）**：`mtime` 是**记录项**、不是**比对项**——sha+size 必须等于基线，mtime 允许因
  "刷新以强制重编"而变，但必须在报告里写明「mtime 变化 + sha 未变」。本例 `run.rs`：sha `E241508D…` / 94,099 B 不变，
  mtime `12:21:14 → 14:21:55`（为强制重编而刷新）。
- **6/6 那次结果的前提（复现必读）**：`TL-L5-NO-FAKE-ECHO` 恢复后的 `6 passed` 对应
  **`.tmp\p7\canary_restored2.log`**（START 14:23:52 / END 14:30:43 / 6m49s / EXIT=0），
  其前提是 `run.rs` 已刷新 mtime 至 14:21:55（内容 sha 仍是干净值）。**若照抄"12:21:14"去复现，会拿到 4 秒缓存假绿。**


### 坑 37：`cargo test --workspace` 一次带多个 test bin **并行链接会打穿内存**（2026-12-07 实测；门禁默认值已随此改）

- **现象**：2026-12-07 15:00–15:2x，`cargo test -p tl-kernel --test printf_format_g` 及其同批 5 个 test bin 并行链接，
  每个 **PDB 1.1–1.27 GB**，16 GB 机器可用内存被压到 **~400 MB**；5 个 `rustc` 自 15:00:27 起长时间无产物更新，
  15:36:50–15:37:46 才逐个写盘完成（`no_fake_echo_semantics` / `k44_arity` / `roots_cubic` / `printf_format_g` / `k2_scalar_colon`）。
- **根因**：`cargo` 的 `-j` 控制的是**编译/链接并行度**，`--workspace` 下多个 test bin 的链接会并发；
  每个链接进程各持一份 MB 级 PDB，叠加后超过物理内存 ⇒ 落到分页 ⇒ 看起来像"卡死"，实际在爬。
- **危害（为什么必须进门禁）**：这不是"慢一点"，而是**门禁自己把机器压死** ⇒ 跑出超时/无响应 ⇒ 得出 INC 或假 FAIL，
  等于用环境问题污染证据。任何"因为机器被打穿所以没跑完"的结论都不可复核。
- **正确做法**：① 门禁 `test` 阶段**默认串行**（`-j 1`，`tools/gates.ps1` 2026-12-07 起默认值即 1，见 `gates-semantics.md` §10.9）；
  ② 确需并行时显式传 `-TestJobs N` 并在报告写明并发度与内存风险；③ 判"是不是被打穿"看三样：
  **可用内存曲线**、**rustc 个数**、**产物 mtime 是否停止前进**（只看"进程还在"不够）。
- **判据一句话**：**进程在跑 ≠ 在推进**；链接阶段的"无进展"要么是内存打穿，要么是构建锁等待，两者处置完全不同。

- **补充（2026-12-07 18:2x–18:4x，numeric 实测，Leader 18:28 认可并转落；本节为追加，上面原文不改）**：
  1. **test bin 的 `link` 进程自身 WS 可达 8 GB**：三次不同 pid 独立采样 —— `link` = **8,237 MB**（pid 16356）、**8,199→8,456 MB**（pid 17200）、**7,773 MB**（pid 12424）；**稳定在 8 GB 量级、不回落**，不是瞬时峰值。
     ⇒ 上面写的"每个 PDB 1.1–1.27 GB"只是**磁盘产物**，**不是 link 的内存峰值**，二者相差近 6 倍，不能互相代替。
  2. **`-j 1` 从"建议"升为"唯一可行"**：5 个 test bin × 8 GB ≈ 40 GB，16 GB 机器靠换页也扛不住，必死。
  3. **"link 期看剩余内存决定杀不杀"这条判据作废**：link 自己就是最大的内存消费者，此时测到的"剩余内存"反映的是它自己的占用，据此判断要不要杀**没有语义**。
     正例（同日 18:2x）：link 期物理可用掉到 **1,082–1,405 MB**，而**提交剩余稳定在 22.0–22.6 GB**，构建正常完成 —— 物理紧张只代表换页变慢，不代表要死。
  4. **`codegen` 期与 `link` 期的内存模型不同**：单个 codegen `rustc` 常驻约 **8 GB**，**`link` 开始时 rustc 已退出、内存释放**（实测 18:21:44 物理可用回到 8,220 MB）。因此"以 300 MB 底子链接必挂"的推论不成立，真正的风险窗口在 codegen 内部。
  5. **真正的 OOM 判据 = 提交内存剩余**（`Win32_OperatingSystem.FreeVirtualMemory`），不是 `FreePhysicalMemory`；见坑 40 推论与 `docs/kernel-notes.md` 同日的阈值定义。



### 坑 38：`(Get-Content $f).Count` 会**丢行**——行数权威口径 = `[System.IO.File]::ReadAllLines`（2026-12-07 16:4x 现盘复测）

- **现象（本轮现盘重测，不是抄历史值）**：PS **5.1.19041.6456**、系统 ANSI = **gb2312(936)** 环境下，同一文件两种口径行数不同：

| 文件 | `ReadAllLines` | `(Get-Content).Count` | Δ（丢行） | 该文件空行数 | 字节层 `0x0A` 计数 |
|---|---|---|---|---|---|
| `docs/testing/artifact-freeze.md` | **394** | **249** | **145** | 101 | 394 |
| `tests/toolbox_compare.mjs` | **948** | **866** | **82** | 35 | 948 |
| `third_party/runmat/runmat-runtime/src/builtins/common/format.rs` | **1,456** | **1,416** | **40** | 105 | 1,456 |
| `crates/tl-kernel/tests/printf_format_g.rs` | **356** | **309** | **47** | 17 | 356 |
| `docs/gaps.md` | **218** | **218** | **0** | 39 | 218 |
| `docs/kernel-notes.md`（本轮坑 39 落地后） | **277** | **117** | **160** | 35 | 277 |

> **现值复核（2026-12-07 18:40，不改上表旧数）**：`docs/gaps.md` 现盘 = **244 行（口径 B）**、本文件自身 = **395 行（口径 B）**。
> 表内 `218` / `277` 是**当时值**，**不作现值引用**；表内其余 4 个文件的行数本轮未重测，引用前请按本文两步重测。
> **改旧数 = 篡改历史**；要更新就写在这条"现值复核"里，让"当时值 / 现值"两种语义各归其位。

- **根因（已分辨，不是"Get-Content 天生丢行"）**：**`Get-Content` 不带 `-Encoding` 时按系统 ANSI（gb2312）解码**，而文件是 **UTF-8**。
  一个 UTF-8 多字节字符的尾字节与紧跟的 `0x0A` 在 GBK 里被拼成一个双字节字符 ⇒ **换行被吞掉** ⇒ 若干行被并进上一行。
  判据：加 `-Encoding UTF8` 后**四种口径完全相等**——`默认 → UTF8 → ReadAllLines → 字节 0x0A` 实测为
  `249→394→394→394`、`866→948→948→948`、`1416→1456→1456→1456`、`309→356→356→356`、`218→218→218→218`、`117→277→277→277`。
  ⇒ **Δ 完全由编码造成，与文件内容"是否中文"无关，而与"是否存在能被 GBK 拼成双字节的 UTF-8 字节对"有关**（所以 `gaps.md` 这次 Δ=0）。
- **排除"空行被吞"这一解释**：Δ 与空行数**不相等**（145≠101、82≠35、40≠105、47≠17、160≠35）⇒ 丢的不是空行，是"被拼进上一行的那一行"。
- **旁证（可复现）**：① `Select-String '^' -AllMatches` 命中数 = `ReadAllLines` **+1**（末行换行符处多一个零宽匹配），
  六个文件实测 `395/949/1457/357/219/278` 与其 `ReadAllLines` `394/948/1456/356/218/277` 逐一对应；②
  `Get-Content -ReadCount 0` 只返回 **1 个对象**（整个数组被包成单个元素，管道展开也是 1），
  ⇒ **`-ReadCount 0` 的 `.Count` 恒为 1，不能用来数行**（这是同一条坑的另一面）。
- **规矩**：报行数**一律**用
  `[System.IO.File]::ReadAllLines($f,[System.Text.UTF8Encoding]::new($false)).Count`（**这就是权威口径，记作口径 B**），并**同时报 LF/CRLF**
  （在**字节层**数 `0x0A` / `0x0D`）；需要 `Get-Content` 时必须显式 `-Encoding UTF8`。
  **发现两种口径不一致时，先怀疑编码，不要先怀疑"文件被改过"**——我本轮就差点把 145 行的差当成"别人删我内容"。
- **口径 B 的近似式陷阱（口径定义更正，2026-12-07 18:37）**：**"数 `0x0A` 再 `+1`"与"按 `\n` 切分取元素数"都只是近似式，不是口径 B**——
  二者**仅在文件不以换行结尾时**与权威值相等；**文件以 `0x0A` 结尾时，二者各多算 1**（切分产生一个末尾空元素 / `+1` 凭空多出一行）。
  - **反向样本（现盘实测，本机 PS 5.1）**：`docs/review/2026-12-07-k55-particleswarm-fval.md` ⇒ **`9,992 B`、`LF_COUNT=104`、末字节 `0x0A`、
    `ReadAllLines = 104`、按 `\n` 切分 = 105（末元素为空串）**。2026-12-07 已有人按错定义报了 105。
  - **为什么一个错规则能活一整天：验证样本没有覆盖反例（2026-12-07 18:40 Leader 追加，本节重点）**：
    表内 6 个文件**末字节实测全是 `0x0A`**（`artifact-freeze.md` / `toolbox_compare.mjs` / `format.rs` / `printf_format_g.rs` / `gaps.md` / 本文件）⇒ 对它们而言"数 `0x0A`"与 `ReadAllLines` **天然相等**
    ⇒ 当时的"验证"**只测到了"以换行结尾"这一头**，近似式的偏差因此**从未暴露**；若当时套 `+1`，会得 `395/949/1457/357/219/278`，**每个都多 1**。
    ⇒ **这不是"没人测"，是"测的全是同一类样本"**——教科书式的"验证样本没有覆盖反例"。
  - **样本必须五类齐全（缺一不可；只测其中一类，就会把结论说过宽）**：① **0 字节**；② **不以换行结尾**；③ **以换行结尾**；④ **含中文（多字节 UTF-8）长行**；⑤ **CRLF 行尾**。
  - **本轮已闭合的三类（实测，本机 PS 5.1）**：
    ① **0 字节**：`bytes=0` / `LF=0` / `ReadAllLines=0` / 切分 `1` / `0x0A` 再 `+1` = `1` ⇒ 近似式**把空文件算成 1 行**；
    ② **不以换行结尾**（`.tmp/pit40/noeol-sample.md`，内容 `alpha\nbeta\ngamma`）：`bytes=16` / `LF=2` / **末字节 `0x61`** / `ReadAllLines=3` / 切分 `3` / `0x0A` 再 `+1` = `3` ⇒ **三种算法在此头相等**，正是"近似式只在无末尾换行时成立"的那一半；
    ③ **以换行结尾**：`docs/review/2026-12-07-k55-particleswarm-fval.md` ⇒ `9,992 B` / `LF=104` / 末字节 `0x0A` / `ReadAllLines=104` / 切分 `105` ⇒ 近似式**多算 1**。
  - **尚未实测的两类**：④ 含中文长行、⑤ CRLF 行尾。**在 ④⑤ 验明之前，不得声称"行数口径已全部验证"**（与本文末「实测范围（不得外推）」同一条纪律：验证过的范围就是能说的范围）。
  - **判定方法（一句话）**：任何文件先取**末字节**——末字节 `= 0x0A` ⇒ **只认 `ReadAllLines`，禁用"切分/加一"**；末字节 `≠ 0x0A` ⇒ 此时三种算法才相等。
  - **归因**：这条**定义缺陷由 Leader 2026-12-07 18:37 更正**（原写作「口径 B = `ReadAllLines` 或 数 `0x0A` 再 `+1`」，**是规则本身给错**），
    **不是成员抄错**。规矩要能纠正下规矩的人，否则它只是管人的工具。
- **判据一句话**：**行数是"解码后的行"，不是"字节里的行"**；默认编码错一分，行数就错一片，而 `sha256` 还会照常相等
  （sha 是在字节层算的）⇒ 行数异常与 sha 正常**可以同时成立**，别用 sha 正常来给行数背书。
- **报行数的标准写法（今后统一）**：写「`ReadAllLines` 值 + 说明」——例如「308 行（`ReadAllLines`；`Get-Content` 不带 `-Encoding` 在中文 Windows 下会吞行，禁止用其 `.Count`）」。**只有 `ReadAllLines` 值可以直接当行数用**，其余口径一律附说明。
- **实测范围（不得外推）**：`-Encoding UTF8` 与 `ReadAllLines` 全等，**只在本文表内 6 个文件上实测过**（`artifact-freeze.md`、`toolbox_compare.mjs`、`format.rs`、`printf_format_g.rs`、`gaps.md`、`kernel-notes.md`）。**带 BOM 的文件、CRLF 文件、含非法 UTF-8 字节序列的文件均未测**，这三类都可能另走分支 ⇒ **不得据此宣称「任何 UTF-8 文件都安全」**；换文件先按本文两步（双口径 + 空行/字节 LF）重测一次再报。
- **2026-12-08 追加样本（第三方复现，扩展上文「实测范围」）**：同一台机（PS 5.1 / 系统 ANSI=gb2312）再次实测「默认 A < B、`-Encoding UTF8` 恒等于 B」：

| 文件（**全路径**口径） | BYTES | LF | A=`(Get-Content).Count` | B=`ReadAllLines` | Δ=B−A | A+`-Encoding UTF8` |
|---|---:|---:|---:|---:|---:|---:|
| `third_party/runmat/runmat-runtime/src/builtins/common/indexing.rs` | 44,971 | 1,135 | 1,126 | **1,135** | 9 | 1,135 |
| `third_party/runmat/runmat-vm/src/interpreter/dispatch/indexing.rs` | 127,449 | 3,125 | 3,103 | **3,125** | 22 | 3,125 |
| `crates/tl-commands/tests/adversarial.rs` | 33,837 | 896 | 818 | **896** | 78 | 896 |
| `.tmp/wincheck/2026-12-08-stale-assert-diff-DRAFT.md` | 31,219 | 463 | 311 | **463** | 152 | 463 |
| `docs/testing/artifact-freeze.md` | 53,886 | 461 | 303 | **461** | 158 | 461 |

- **反向样本（Δ=0）再次确认根因**：`docs/gaps.md` = **97,005 B / LF=249 / A=249 / B=249 / Δ=0** —— 该文件中文密集却零丢行 ⇒ 再次印证上文 L283 的结论：**Δ 与「是否中文」无关，只取决于是否存在能被 GBK 拼成双字节的 UTF-8 字节对**；「中文密度」也不是解释量（`artifact-freeze.md` Δ=158 与 `gaps.md` Δ=0 并列，两者都是高密度中文）。
- **本节自身不列入样本（遵守坑 40 推论 (c)）**：追加段初稿曾把「本文件（`kernel-notes.md`）的字节数/行数/Δ」写进下表，那**违反坑 40 推论 (c)「活文件不记自身指纹」**——自身字节数、行数、sha 均不得记录在文件内部（写进去那一刻值就变了）。已改为记录第三方文件 `docs/testing/artifact-freeze.md`。**这是一次同样的违规命中，故留在台账上。**
- **防误用（硬规矩，不得绕过）**：**`Δ=0` 不代表口径 A 可安全使用。口径 A 的可靠性取决于字节对而非是否中文，唯一安全做法是口径 B。** 见到某个中文文件 Δ=0 就改用 `(Get-Content).Count`，等于用「这次没踩雷」给一整类风险背书。
- **文件名不是坐标**：`third_party/runmat` 下**有 12 个** `indexing.rs`。只写「`indexing.rs` 1,135 行」无法定位到具体文件；报任何行数必须带**全路径**。（本次实测正是凭 `BYTES=44,971` 才把「`indexing.rs`」反查为 `runmat-runtime/src/builtins/common/indexing.rs`，而非先验以为的 `runmat-vm/src/interpreter/dispatch/indexing.rs`（127,449 B / 3,125 行 / Δ=22）；只看文件名会张冠李戴。）
- **Leader 更正留痕（2026-12-08）**：Leader 当天曾据一次实测称「口径 A 在**含中文**的文件上是错的」「少几行取决于**中文密度**」；经 `docs/gaps.md`（Δ=0）反例复现后，**Leader 本人撤回该两处表述**（原文见当日往来），更正为上文 L283 的字节对机制。**错误表述留在台账上，与成员自曝同一标准。** 操作结论不变（一律口径 B），但**理由必须使用字节对机制，不得使用「含中文即错」**——否则遇到 Δ=0 的中文文件，会有人反向拿它给口径 A 当通行证。
- **交叉引用（坑 40）**：本条是坑 40「度量对象在度量过程中被改变」的一次命中——口径 A（`(Get-Content).Count`）在读取时被默认 ANSI 解码悄悄改写，度量值与度量对象不再对应。规则正文与另两条推论（构建中途态 / 自指指纹）见坑 40；**本段原文不改写**，只在此追加指向。

### 坑 39：构建窗口内改 **profile 类环境变量** ⇒ 全量重编 + 第三方 cmake 依赖重跑失败（`hdf5-metno-src` 生成器选择失败，2026-12-07 16:32–16:37）

- **触发**：build2b 用 `CARGO_PROFILE_TEST_DEBUG=0` 起构建（5 个 target 的 meta 均记录 `TEST_DEBUG=0`：
  `b2_1..b2_5_*_meta.txt`）⇒ **cargo fingerprint 整体失效** ⇒ **全部依赖重编**，连带把本来不会碰的第三方
  cmake 构建脚本（`hdf5-metno-src v0.10.4`）一起拉起重跑。
- **失败点原文**（`C:\Users\admin\AppData\Local\Temp\tl_build2\b2_1_printf_format_g_err.txt`，**143 行 / 9,284 B / mtime 16:32:47**，
  `ReadAllLines` 口径）：L26 `Compiling hdf5-metno-src v0.10.4`；L27 `error: failed to run custom build command for hdf5-metno-src v0.10.4`；
  L66 cmake 实参含 `-G "Visual Studio 18 2026"`；L67 `CMake Error: Could not create named generator Visual Studio 18 2026`；
  L137 `thread 'main' panicked at ...\cmake-0.1.58\src\lib.rs:1132:5` → `build script failed, must exit now`。
  **五个 target 同一根因**（各自 err 均命中这两行）：`b2_2_roots_cubic`(131 行) / `b2_3_k2_scalar_colon`(136) /
  `b2_4_k44_arity`(129) / `b2_5_no_fake_echo_semantics`(130)。
- **判活旁证（为什么不是"慢"或"卡死"）**：五个 target 耗时 **96.9 s / 33.9 s / 72.5 s / 48.6 s / 44.3 s**，
  全部**远低于真链接量级**（真链接单条要产出 172 MB bin，本仓实测是分钟级）⇒ 不是链接慢，是**同一个 cmake 报错直接退出**。
- **产物事实（结论：build2 一次都没成功）**：`target\debug\deps` 五个 test bin 至今仍是 build1 老产物
  ——`no_fake_echo_semantics`(15:36:50 / 167.2 MB)、`k44_arity`(15:36:50 / 172.3 MB)、`roots_cubic`(15:36:59 / 172.3 MB)、
  `printf_format_g`(15:37:23 / 172.3 MB)、`k2_scalar_colon`(15:37:29 / 172.3 MB)，**无任何新 bin 落地**。
  ⇒ 判 build 是否成功**不能看退出码**、也不能看"耗时像正例"，只看**产物 mtime 晚于源码 mtime** + PDB 尺寸 + 耗时量级。
- **正确做法 / 规矩**：**构建窗口内禁止改 profile 类环境变量**（`CARGO_PROFILE_*_DEBUG` / `*_STRIP` / `*_LTO` 等）。
  profile 变动 = **全量重编 + 第三方 cmake 依赖重跑**，风险与收益不成比例（本例：为了省内存，把 build2 整个作废，
  还撞上一个与本任务无关的 cmake 生成器问题）。**要省内存请用 `-j 1` 串行链接**（见 `gates-semantics.md §10.9`），**不要动 profile**。
- **判据一句话**：**改 profile 不是"调参"，是"换构建身份"**——它让 fingerprint 全部失效、把整条依赖链的构建脚本重新拉一遍；
  在"必须出产物"的窗口里做这件事，等于用一个不确定的副作用换一个本可用 `-j 1` 解决的目标。

### 坑 40：度量对象在度量过程中被改变 —— 自指 / 途中态 / 行数口径三用一规则（2026-12-07）

- **背景**：2026-12-07 一天之内踩中三个**同源**问题：① 坑 38（`(Get-Content).Count` 丢行 ⇒ 行数口径本身会骗人）；
  ② **自指指纹**（想把"本文件的 sha256"写进本文件内部）；③ **构建中途态取指纹**（`cargo` 正在链接时对 `target` 下产物算 sha/字节）。
  3 条看起来分属"编码坑 / 记录格式 / 构建观察"，实际是同一句话的三种命中：**度量值被写回、或被测对象在度量过程中还在变，度量结果就不再指称任何稳定对象。**
- **主干规则（唯一一条，其余都是推论）**：
  **凡「在被度量对象内部记录它的度量值」一律禁止**——自身 `sha256`、自身行数、自身字节数，都**不得写在文件内部**；
  改登记在**外部载体**（回报消息 / 台账 / 旁注 / 旁侧报告）上。
  一句话：**活文件不记，已冻结文件可记。**

- **推论 (a)｜构建进行中，不得对 `target` 下任何产物取指纹**：
  构建期的产物是**多个进程按块写出**的中间态，任一时刻读到的大小/sha 都只是"这一刻磁盘上有多少字节"，
  **它算得出来、长得像数，却不指称任何构建产物**——比"空值 / 报错"更危险，因为空值会当场拦住你，而 2 的幂整数会让人以为拿到了证据。
  - **这不是某次疏忽，是系统性风险（2026-12-07 一天内咬了 4 次、跨 3 个不同的人）**——以下均为提供方在构建窗口内的现盘观察，**本文件只登记不复核**：
    ① numeric 侧在构建过程中读到过 **~280 MB** 的中间值；
    ② Leader 侧把 `k2_scalar_colon` 的**中途态 `251,298,720 B`** 当成了产物大小（**终值 `180,597,760 B @ 18:39:08`**）；
    ③ `target\deps\tensorlab.exe` 在 **18:21:26** 的 **2,097,152 B**（= 2 MiB，链接器块边界）；
    ④ 第 5 个 test bin `roots_cubic-f40b896c8d175494.exe` 在 **18:40:11** 的 **2,097,152 B**（当时 `link` 刚起链）。
    ⇒ 同一个"取数动作"在不同人手里**都出过同一个错** ⇒ 结论：**不是纪律问题，是默认动作问题**——"看一眼大小/sha"是人与脚本的**默认**行为；
    构建窗口内必须先**主动禁止**这个默认动作，靠"记得别取"必然复发。
  - **纪律（对物不对人：把它写成"默认动作的替换"，不写成"下次注意"）**：构建窗口内对 `target` 只允许做**存在性 / mtime（只读目录项）**观察，
    **不得 `Get-FileHash`、不得把 `Get-Item.Length` 当数据**；要指纹就等**构建进程全部退出**后再取，并在报告里写清"取指纹时刻晚于构建结束时刻"。
    替代动作：把"看大小"换成"看 `Get-Process link,rustc` 是否还在 + 产物 mtime 是否仍在前移"。
- **推论 (b)｜行数一律注明口径，跨文件跨版本只比 `bytes + sha256`**：
  - **口径 A** = `(Get-Content $f).Count`（PS 5.1 中文 Windows 默认按 ANSI/gb2312 解码 UTF-8 ⇒ **会丢行**，见坑 38）；
  - **口径 B（权威）** = `[System.IO.File]::ReadAllLines($f).Count`。**"数 `0x0A` 再 `+1`" 与 "按 `\n` 切分" 只是近似式**：
    **仅在文件不以换行结尾时**与权威值相等；**以 `0x0A` 结尾时各多算 1**（细则与反向样本见坑 38「口径 B 的近似式陷阱」；
    样本 `docs/review/2026-12-07-k55-particleswarm-fval.md`：`LF=104` / 末字节 `0x0A` / `ReadAllLines=104` / 切分 `105`）。
  - 报数必须写成「N 行（口径 B）」这种带口径的样子，**不许裸报行数**；两组数字不同不代表某一方错，**只代表口径不同**。
  - **两头都要测到才算验证过（本条规则自身的证据要求）**：本轮三个样本互补——**验三类、剩两类待验**：
    **① 0 字节样本**（实测 `bytes=0` / `LF=0` / `ReadAllLines=0` / 切分 `1` / 数 `0x0A` 再 `+1` = `1`）⇒ 近似式会**把空文件算成 1 行**（多算）；
    **② 不以换行结尾样本**（`.tmp/pit40/noeol-sample.md`：`bytes=16` / `LF=2` / 末字节 `0x61` / `ReadAllLines=3` / 切分 `3` / `0x0A+1 = 3`）⇒ 此头**三算法相等**（近似式成立的唯一前提）；
    **③ 末尾换行样本**（`9,992 B` / `LF=104` / 末字节 `0x0A` / `ReadAllLines=104` / 切分 `105`）⇒ 近似式**多算 1 行**。
    **只测一头就宣布"口径对上了"，等于用半边证据下结论**——这正是坑 38 那条错误定义能活到今天的原因（表内 6 个文件全是"以换行结尾"的一头）。
    **五类样本清单与未验项（含中文长行 / CRLF）见坑 38**；未验之前不得说"口径已全部验证"。
  - 同一文件跨版本的"是否变化"，判据用 **`bytes + sha256`**，**不要用行数**——行数对口径敏感，而 `bytes`/`sha` 是字节层事实。
    （"sha 在字节层相等 ≠ 行数对"这句同时留在坑 38，两处一致。）
- **推论 (c)｜已冻结文件可记自身指纹，活文件不可**：
  - **活文件**（还会被编辑的文档、正在构建的产物）**不能**在其内部记录自身指纹——写进去那一刻指纹就变了，
    除非反复重写到某个不动点（一般不存在），记录的永远是"上一次的 sha"；
  - **已冻结文件**（`artifacts/` 下的固化副本、冻结后的归档文档）内容不再变，可以在**同一冻结动作的旁侧**记录自身指纹；
    即便如此，"记在被冻结文件内部"也只允许在**冻结动作已完成之后**做，且必须写明「本行为冻结后追加，指纹指冻结前内容」。
  - 与之配套的常见自指变体还有：**度量脚本把结果写回被度量的文件**、**校验码清单把自己列入清单**——同一规则一并禁止。

- **为什么不许自指（机理，一句话版）**：记 `sha = f(内容)`，而 `内容` 包含 `sha` ⇒ `sha` 是方程 `sha = f(内容含 sha)` 的解；
  这类方程一般**无解**，工程上表现为"写完立刻过期、再写再过期"的循环。所以自指不是"格式不够优雅"，是**口径不自洽**。
- **判据一句话**：**度量前先问"被测对象在度量期间会不会变"**——会变就换载体（记在文件外）或等它停（构建结束、冻结完成）；
  变了就重取，**不许拿旧值凑数**。三条推论都只是这一问在不同对象上的答案。

### 坑 41：外部强杀构建进程 ⇒ 增量缓存残损 ⇒ link 期成批 `anon.*.llvm.*` 未解析；`cargo clean -p` 才是处置（2026-12-07）

- **一句话**：构建进程被**外部强杀**（用户强行退出 / 中断指令发错对象）时，`rustc` 可能已经把**新 rlib 落盘**、却还没写完它引用的 **object/LLVM 模块**；
  之后 cargo 按占位/fingerprint 认为"已最新"，**不会重编**，于是 link 期成批报"符号不存在"。**删 `target\debug\incremental\` 无效**，要 `cargo clean -p <crate>`。

- **失效形态（坏态实证，2026-12-07 17:5x）**：
  - `target\debug\deps\librunmat_runtime-e185bad2ea192022.rlib` = **1,374,117,066 B @ 17:50:44**；
  - 该 rlib **内部引用的对象后缀是 `167je7d`**，而磁盘上**只有 `059cg9c` 这一套**（74 个对象，mtime **17:03–17:18**，即**被强杀那一轮**）⇒ 引用的与存在的**不是同一批**；
  - link 期成批失败：**LNK2019 × 1134 / LNK2001 × 980 / LNK1120 × 1225**，全部集中在 `anon.*.llvm.*`；
  - **17:53:03 exit=101**。此时"代码没改、fmt 干净、cargo 认为无需重编"，**报错却像有上千个未定义符号**——极易被误读成"代码坏了"或"缺依赖"。

- **错误处置 + 反证（必须写清，否则下次还会踩）**：
  - 错误做法：删 `target\debug\incremental\` 后重跑 ⇒ **27 s 再次 exit=101**，**报错逐项相同**，日志里 **`runmat-runtime` 一行 `Compiling` 都没有**（未重编）。
  - 结论：**freshness（"要不要重编"）由 `target\debug\.fingerprint\` 判定，不在 `incremental\` 里**——`incremental\` 只影响"重编时复用多少"，删它只让**重编变慢**，**不会让 cargo 决定重编**。
  - 这条反证的价值：**"删增量目录"是网上最常见的错误建议**，本次实测直接否掉了它（27 s 同型失败 = 反证干净）。

- **正确处置（成功反证）**：
  - `cargo clean -p runmat-runtime` ⇒ **exit=0，11.9 s，`Removed 315 files, 8.0GiB`，磁盘释放 +8,170 MB**；
  - 重跑后日志出现 **18:00:25 `Compiling runmat-runtime`**，**24 m 11 s** 后 `Finished dev profile`（真重编的判据仍是「耗时量级 + `Compiling` 行 + 产物 mtime 晚于起编」，见坑 36）；
  - 新 rlib = **1,374,120,462 B @ 18:20:53**：与坏那颗 **差 +3,396 B** ⇒ **内容确实重算**（不是同一颗被"修好"）；
  - 新 exe = **180,701,184 B / `A9E30D42…D34D6EE`**。
  - **范围提示**：`-p` 只清该 crate 及其**该 crate 的产物**；若坏态的引用跨了多个 crate（rlib 互相引用同一批残损对象），就按**受影响的 crate 图**逐个 `-p` 或整目录 `cargo clean`——**先判断范围再动手，别一上来全量 clean**（本项目全量 clean 意味着十几分钟到几十分钟重编 + 第三方 cmake 依赖重跑，见坑 39）。

- **如何识别（三步，顺序别换）**：
  1. **看报错符号形态**：成批（几十到上千条）集中在 **`anon.#.#.llvm.#`** 这种匿名 LLVM 模块符号上，**不是**你代码里的函数名 ⇒ 立刻怀疑缓存残损，而不是改代码；
  2. **看 rlib 与磁盘对象是否同批**：rlib 名字里的 hash 后缀 / 内部引用后缀，与 `target\debug\deps\` 下现存对象目录的后缀**不一致** ⇒ 残损确认；
  3. **看时间线**：磁盘对象 mtime 落在"被强杀那一轮"的时间窗内 ⇒ 强杀就是成因。
  - 反向纪律：**这一步只在构建**进程全部退出**后做**——构建期间对 `target` 取指纹拿到的是中途态，见坑 40 推论 (a)。

- **预防（比处置便宜得多）**：
  - **构建进行中不杀进程**；确实要终止时，先确认目标 PID 是"自己起的那个构建"，且**优先让它自然失败/完成**；
  - **非必要不在构建窗口内改源码、改 profile**（改 profile = 换构建身份，全量重编，见坑 39）；
  - 强杀/异常中断过一次构建后，**下一次出产物之前先验 rlib 与对象是否同批**，别等 link 期炸出一千条符号错误再回头查。

### 坑 42：`$env:TEMP` 被重定向 ⇒ "日志不存在"其实是**查错了目录**（2026-12-07 20:4x）

- **一句话**：本机 `$env:TEMP` 与 `$env:TMP` **都不是** `C:\Users\admin\AppData\Local\Temp`，而是指向 `F:\软件开发\UAVWallOBSTCLsMonitor\.tmp_user`（`$env:TEMP` 的 8.3 短名形态 `f:\软件开发\UAVWAL~1\TMP_US~1`）。构建脚本里 `$Out = Join-Path $env:TEMP 'tl_build2'` 落到**前者**，于是"按 `C:\Users\admin\AppData\Local\Temp\tl_build2` 查"必然看不到任何 `k1_*` 日志。

- **现测实证（2026-12-07 20:43，本组独立取）**：
  - `TEMP=f:\软件开发\UAVWAL~1\TMP_US~1`、`TMP=` 同值；
  - `(Get-Item -LiteralPath $env:TEMP).FullName` = `F:\软件开发\UAVWallOBSTCLsMonitor\.tmp_user`；
  - 该目录下 `tl_build2\` 存在，且 `k1_*` 齐全：`k1_failed_attempt1_*`（20:21:19）、`k1_aborted1_*`（20:22:37 起 / err 20:23:55）、`k1_aborted2_*`（20:30:46 起 / err 20:30:55）、`k1_sentinel.txt`（20:41:02）、`k1_out.txt` / `k1_err.txt`（20:41:03 / 20:41:04）。

- **后果（如实记，含本组自己的错）**：2026-12-07 当日，Leader、runtime-lead、本组**三方**先后在 `C:\Users\admin\AppData\Local\Temp\tl_build2\` 上判定"日志不存在 / 尚未起编"——**全部是错目录下的真相**。本组 20:23 据该错误目录写出"`k1_*` 日志未出现"，20:42 被 Leader 现测纠正。**观测到了真东西，但观测的不是要观测的对象**（同坑 40 家族：度量对象错位）。

- **纪律（三条，即刻生效）**：
  1. 构建日志/中间产物**一律写绝对路径**，不要 `Join-Path $env:TEMP` 生成后再按"想当然的 TEMP"去找；
  2. 核对前**先解析**：打 `TEMP=$env:TEMP` 与 `(Get-Item -LiteralPath $env:TEMP).FullName`，**目录以解析值为准**，禁止硬编码 `C:\Users\admin\AppData\Local\Temp`；
  3. 报"文件 / 日志不存在"时，必须同时贴出**搜索所用的目录**与**该目录的解析过程**（沿用 `gaps.md` K-DOC-1 的否定式断言纪律：零命中 ≠ 不存在）。
  - 交叉引用：坑 40 推论 (a)（构建中不得取 `target` 指纹）说的是"别在错的**时刻**量"，本条说的是"别在错的**地点**找"，两条一起才构成"度量三要素（对象 / 时刻 / 地点）都对齐"。
  - **不写成因推断**：`TEMP` 为何被重定向（本机用户环境设置）本组**未取证**，此处只登记"它确实被重定向"这一事实与应对纪律。

### 坑 43：构建脚本的**启动形态**决定它能否活到产出（2026-12-07 五次启动实测 A1–A5）

- **一句话**：同一个构建脚本，**由"后台任务"承载会在约 1 分钟内被回收**（err 停在某个 `Compiling` 行，不写 `meta` / `all_done`）；稳定形态是 detached `Start-Process`（**不带 `-Wait`**）+ 轮询，或显式放大调用方 timeout。

- **五次启动实测（统一编号 A1–A5，按日志时间线；日志目录见坑 42，均在 `%TEMP%\tl_build2`）**：
  - **A1｜20:21:19｜`k1_failed_attempt1_*`**：`err` 仅 **64 B**，内容"`'cargo'` 不是内部或外部命令"（PATH 未解析）⇒ **0 s 失败**；但**写了** `meta`（216 B）/ `all_done`（33 B）⇒ 属"**脚本跑完、构建没起来**"，与 A2/A3 的"被回收"性质不同，不可混为一类；
  - **A2｜20:22:37 → err 20:23:55（78 s 被砍）｜`k1_aborted1_*`**：`err` **1,850 B**，末行 `Compiling runmat-mir v0.6.2`，**无 `meta` / `all_done`**；
  - **A3｜20:30:46 → err 20:30:55（9 s 被砍）｜`k1_aborted2_*`**：`err` **1,577 B**，停在 `runmat-execution-artifact` 的 `Nonce::from_slice` 警告段，**无 `meta` / `all_done`**。**此条在 numeric 20:40 的时间线里漏报，2026-12-07 20:45 由 Leader 统一编号时补入**；
  - **A4｜约 20:38｜无 sentinel**：`& script.ps1` 形态被 **ExecutionPolicy 拦**，未产生任何日志（只能从"缺 sentinel"反推存在过）；
  - **A5｜20:41:02 → 进行中｜`k1_sentinel.txt` + `k1_out.txt`(20:41:03) + `k1_err.txt`(20:41:04)**：**前台内联**启动，寿命取决于调用方工具 timeout；同刻 `cargo` PID 18104 @ 20:41:03、`rustc` PID 3916 @ 20:41:04（`--crate-name runmat_runtime`）。**若进程整组消失而 `meta`/`all_done` 未出现 ⇒ 记为第六次启动（A6）并改形态**，不要把它算成 A5 完成。

- **判据（必须成对看，缺一不可）**：`k1_*` 日志是否存在 **×** `cargo` 进程是否在。
  - **只有"`cargo`/`rustc` 全空"不能推出"未起编"**：cargo 起手要做 manifest 解析、依赖图、fingerprint 与 feature 解析，这段时间**一个 `rustc` 都没有**；本组 2026-12-07 20:21 就据"进程全空"写下"尚未起编"，被 Leader 20:22 纠正为只能表述"已发令、未落阶段性证据"。
  - 四组合：无 `k1_*` + 无 `cargo` ⇒ 未起编（或已整轮结束，此时必有 meta）；有 `k1_*` + 有 `cargo` + 无 `rustc` ⇒ 解析/查指纹阶段（**属正在构建**）；有 `k1_*` + 有 `rustc`/`link` ⇒ 编译/链接中；有 `k1_*` + 无 `cargo` ⇒ 已结束，去读 `meta` 的 `exit=`。
  - **`err` 字节数停住 ≠ 停顿**（2026-12-07 20:45 定）：cargo 在**启动 rustc 之前**就把 `Compiling …` 打进 stderr，**该 crate 的编译期 warnings 要等这次 rustc 结束才刷出**。因此"`err` 长时间停在某个字节数、且尾部与上一次尝试逐字相同"是**单个大 crate 长时间编译的正常表现**。判进度的正道是**看 `rustc` 换不换代**（PID/StartTime/命令行变化），不是看 err 增量。
  - **"进程跑完"不等于"构建成功"**：判成败仍看 `meta` 的 `exit=` 与产物三元组（坑 36 / 坑 41），不看"窗口关没关"。

- **完成产物双判别式（2026-12-07 20:50 定，21:17 用真实终值实证收口）**：**先认"启动形态"，再决定等哪个完成文件**；等错就永远判不出成败。
  - **cmd 版**（`cmd.exe /v:on /c "cargo build … > k1_out.txt 2> k1_err.txt & echo !ERRORLEVEL! > k1_exitcode.txt & echo done > k1_all_done.txt"`）⇒ 完成文件是 **`k1_exitcode.txt` + `k1_all_done.txt`**，**没有 `k1_meta.txt`**；
  - **ps1 版**（`build_exe_k1.ps1`）⇒ 完成文件是 **`k1_meta.txt`**（`start` / `end` / `elapsed_s` / `exit` / `exit_type`）+ `k1_all_done.txt`，**没有 `k1_exitcode.txt`**；
  - **`all_done` ≠ 退出码**：它只证明这条命令行流水走到了最后一句。`exit=` 的唯一权威是 **`k1_exitcode.txt` 的纯数字内容**；为空、含 `ECHO 处于打开状态`、或非数字 ⇒ **退出码证据不足**，不得默认 0；
  - **`k1_out.txt` 全程 0 B 属正常**：cargo 的进度与结果都写 stderr，`out` 空**既不是**失败证据，**也不是**"没跑"的证据；
  - **`elapsed` 只能派生、不能读**：= `k1_all_done.txt` mtime − `k1_out.txt` mtime（起跑锚），写报告时注明"派生"。**启动锚与起跑锚并列写、互不替代**（A5：启动锚 20:41:02 = 启动器回执；起跑锚 20:41:03 = `k1_out.txt` mtime）。
  - **中途 `err` 字节数不作证据**（承上条判据）：`err` 由 cargo/rustc 子进程持续追加，**写者持句柄**、且**读法不同**（缓冲未刷出、不同 API/不同工具口径）即可对同一逻辑内容给出不同字节数——**这与"途中态所以值会变"是两件事**：前者是"读法不稳"，后者是"对象在变"，**两种都要防，但防法不同**（前者换一次取齐的终值读数，后者等收口）。build3 中途本组自报 4,477 B @20:54:06 与 numeric 4,429 B @20:54:18 互相矛盾 ⇒ **两条都不作证据、不判谁错**；收口后**只认最终一次读数**（四个文件各取 bytes + mtime + sha256 一次取齐，再读内容）。
  - **真实样本（build3 / A5；2026-12-07 21:17 本组独立取，取数时 `cargo`/`rustc`/`link`/`rust-lld` 进程数为 0）**：
    - `k1_out.txt`：**0 B** / mtime `20:41:03.041` / `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855`（空文件）；
    - `k1_err.txt`：**5,138 B** / mtime `21:11:27.894` / `A6BD0F3033543FC3E469483108C34B9C20CAC8AA5EA03317D9854752D4EAF7A5`；
    - `k1_exitcode.txt`：**5 B** / mtime `21:11:29.982` / `F0CD2BE81098275C345E58CA0CEF5486272045A97FCAAAFEB7D3FD8C9A8E9588`；
    - `k1_all_done.txt`：**8 B** / mtime `21:11:29.983` / `59450696618A55D09CD8110B2A6191A4DE8458DA35F41A4112C3D408DB9D6CC0`；
    - `k1_meta.txt`：**不存在**（cmd 版应有形态，符合判别式）。
  - **`k1_exitcode.txt` 真实字节**：`30 20 20 0D 0A`（5 B，文本 `0  ` + CRLF）——**尾随 2 个空格来自 `echo !ERRORLEVEL! ` 的空格**，判"纯数字"时先 trim，**别按"含空格 ⇒ 非法"误判**。
  - **同源校验（1 ms 判据）**：`k1_exitcode.txt`(21:11:29.982) **早于** `k1_all_done.txt`(21:11:29.983) ⇒ 符合 cmd 的 `& echo !ERRORLEVEL! > exitcode & echo done > all_done` 顺序 ⇒ **同一个 cmd 写出的**；配合 `k1_meta.txt` 不存在 ⇒ **单写者成立**。这条把"完成文件**存在**"升级成"完成文件**同源**"。
  - **A5 结局（2026-12-07 21:11:29 收口，21:17 本组独立复算）**：`exit=0`（不是"窗口关了"），`elapsed` 派生 **1,826.942 s = 30 m 26.9 s**（≈ cargo 自报 `Finished dev profile … in 30m24s`）；产物 `target\debug\tensorlab.exe` = **180,756,480 B / `614F2B43F23AB873029253778D60CF1874BBFB738297CCB714EFBD19CEFEA457` / mtime `21:11:12`**（≠ 跑前锚 `A9E30D42…D34D6EE`，size **+55,296 B**）；`target\debug\deps\tensorlab.exe` 与它**是硬链接**（`fsutil hardlink list` 互列同一组两条路径 ⇒ 同一文件记录，**改一处两处同变**，两处三元组全等是机制必然、**不是两次独立产出**）；`deps\tensorlab.pdb` = 1,147,015,168 B @ `21:11:17`。
  - **进度判据（Leader 2026-12-07 21:18 补充；本组尚未实测，仅登记不复核）**：除"`rustc` 换不换代"外，看 **`rustc` 进程 CPU 时间是否增长**、以及该 crate 的中间产物（`target\debug\incremental\…` / `\deps\*.rcgu.o`）**mtime 是否前移**，才是"确实在干活"的判据。**本组未实测这两项，不得当作已验证结论引用。**

- **只登记事实与可用形态，不推断回收机制的内部成因**（谁回收、按什么阈值回收，本组未取证）。

### 坑 44：**控制台编码 ≠ 文件内容** —— 按 GBK 回显把 `⇒` 看成 `?` 就去改文档，会污染权威件（2026-12-07）

- **一句话**：`⇒`(U+21D2) 在 CP936(GBK) 里**没有码位**，终端/查看器按 CP936 解码回显时被替换成 `?`；`→`(U+2192) **有**码位 ⇒ 正常显示。**"同一段里一个正常、一个变问号"本身就是显示侧问题的反证**：同一份字节、同一个读取动作，只有该字符被换掉，说明换掉它的是解码表，不是写盘路径。

- **判定动作（唯一合法路径）**：只用码位计数或 byte dump，不用眼睛。
  - 读入：`$s = [System.IO.File]::ReadAllText($f, [System.Text.UTF8Encoding]::new($false))`；
  - 数码位：`[regex]::Matches($s,[char]0x21D2).Count`（`⇒`）、`[char]0x2192`（`→`）、`'\?'`（ASCII 问号）、`[char]0xFFFD`（替换字符 U+FFFD）；
  - 或 byte dump 对照表：`⇒` = `E2 87 92`｜`→` = `E2 86 92`｜ASCII `?` = `3F`｜U+FFFD = `EF BF BD`；
  - **禁止**把 GBK 编辑器目视、控制台输出、截图当作"字符丢失"的判据——这三者都经过本机代码页，看到的可能根本不是文件字节。

- **2026-12-07 实例（真实发生，不是假想）**：Leader 在终端看到 `exe-ledger.md` 的 E-9 标题、E-9 §3.2、L60 与 `frozen-rerun-runbook.md` L208 共 **4 处"箭头变 `?`"**，据此判定"4 处字符丢失"并下令改这两份权威文档。
  - 本组**未动手**，先用码位计数 + byte dump 复算：这 4 处字节均为 `E2 87 92`（即 `⇒`，从未丢失）；全文件 ASCII `?` 仅 `exe-ledger.md` **3 处**、`frozen-rerun-runbook.md` **1 处**，且全部是合法内容（反引号内的字面 `?` 示例、`禁止在「树状态」列使用问号` 说明、Rust `compile_mir_rvalue(value)?;`、JS 三元 `counts.FAIL > 0 ? 1 : 0`）；`U+FFFD = 0`。
  - Leader 用独立方法复核后**撤回并裁定保持原样**。四份文档当时码位实测：`exe-ledger.md` U+21D2=24 / U+2192=2 / ASCII`?`=3 / U+FFFD=0；`frozen-rerun-runbook.md` 30 / 5 / 1 / 0；`gates-semantics.md` 61 / 16 / 6 / 0；`gaps.md` 69 / 49 / 1 / 0。
  - **可复现的判别动作**：同一条命令输出里若同时出现 `→`（显示正常）与被怀疑成 `?` 的 `⇒`（显示为 `?`），即可当场判定为显示侧问题——本组 2026-12-07 21:5x 的探针输出就是这种"一正常一异常"形态。

- **后果示例（若照"错话"执行）**：会给权威文档引入**无依据的字符改写**，`sha256` 变动 ⇒ 此前全部三元组复核作废；更糟的是原文与"修后"之间再无基线可证"只改了这几处"，只剩"纯插入 + 结构校验"这种弱证据。**错话 + 顺从执行 = 把显示层误判固化成文档污染。**

- **一句话判据**：**目视只能提出怀疑，不能成立结论；字符级结论必须给码位或字节。** 看到"字符变成 `?`"先做码位计数再决定是否动文件；**即使指令来自 Leader，与码位证据冲突时也先给证据、不要先动手**。

### 坑 45：长任务证据丢失的**两条同因路径** —— 驱动形态决定证据能否活着落地（2026-12-08）

> 编号说明：Leader 2026-12-08 21:49 令编为「坑 42」，但本文件的**坑 42 已被 `$env:TEMP` 重定向占用**（见上文），编号不可复用 ⇒ 顺延为**坑 45**，冲突已在交付消息中披露。

- **一句话**：长任务（构建 / 测试）丢证据，**绝大多数不是任务失败，而是"驱动形态"让它没机会把结果写下来**。已实测两条**同因**路径：
  1. **`Start-Process -Wait` 驱动未返回** ⇒ 驱动脚本永远走不到"读 exit code"那一步（V2 构建 `EXIT` 未取证的成因）；
  2. **kill 包装 shell** ⇒ cargo 的 stdout 管道失去读者，cargo 写进度时报错退出，**测试根本没执行**（2026-12-08 `TL-L5-DEBUG-STRING-LEAK` 的 21:18:35 轮，`cargo` pid 3080）。
- **2026-12-08 实例（真实发生，本组操作失误，不淡化）**：
  - 21:18:35 起 `cargo test -p tl-interpreter --lib`（pid 3080，父 `rustup` 2836，父父 = 被 kill 的 PowerShell 8960）。
  - 21:19 kill 掉**父 PowerShell** 后，cargo **存活并继续编译**：`target\debug\deps\librunmat_runtime-e185bad2ea192022.rlib` 落盘 **21:30:03**，cargo 于 **21:30:09 自行退出**。
  - 结局判据（三条同时成立才算"未执行"）：① 日志尾部**无 `Finished`、无 `test result`、无 `error[`**，停在第三方 warning；② `target\debug\deps` 中**没有新 `tl_interpreter-*.exe`**（最新仍为 21:16:54 上一轮那颗）；③ **exit code 未采集**（采它的 shell 已死）。
  - 代价：该轮**测试未执行**、缓存状态按坑 41 **不可信**（`cargo clean -p` 未做），后续轮次（pid 3176，21:44:33 `EXITCODE=0`、`2 passed`）**结果真实但缓存出处不背书**。
- **可执行规矩（必须遵守，这是第二次同因丢证据）**：
  1. **长任务必须由独立驱动脚本运行，并把 `exit.txt`（含 exit code、起止时间戳、产物路径）落在与日志同目录**；驱动脚本**自带**收尾写文件，不依赖调用方的 shell 还活着。
  2. **任何人不得 kill 驱动进程**；只能 kill **cargo 子进程树**（且 kill 后按坑 41 视缓存为不可信）。
  3. **重定向用文件句柄**（`Start-Process -RedirectStandardOutput <file>` / `.BaseStream.CopyToAsync(<file stream>)`），**不要用 PowerShell 的 `*>` / 管道收集**——后者由 shell 进程持有，shell 一死输出就断。
  4. 判定"跑没跑"只看**产物 + 日志关键行**（`Finished` / `test result:` / 新 artefact mtime），**不看进程还在不在**，也不看"应该正常结束"。
- **一句话判据**：**进程消失 ≠ 任务失败；证据缺失时先查"谁持有输出管道"，再查缓存出处。** 没有 `exit.txt` 的长任务，结论一律记「未采集」，不许升级为通过。

## 2026-12-08 下半场：纪律与坑登记（TL-NOTES-PM-20261208）

> 本节为一次性登记，**只增不改**，原文件其余内容逐字未动。改前基线：75,948 B / 533 行（口径B）/ LF 533 / CR 0 / 末字节 0x0A / sha256 `6B07FB6BBEF2B95DACEEB154AD97C7EB40846AE3167520CE08AB8F3564CB370A`。

### ① 坑 45 第③条路径（新）：前台执行预期 >300 s 的命令被工具上限强杀 ⇒ 证据两截、该轮作废

- **现象**：驱动 shell 在工具上限处被强杀，日志只剩前半截，退出码与终态行为全部丢失。
- **本轮实例**：`cargo test` 22:24:55 起；`unittest_v2.err.log` 54,844 B / `unittest_v2.log` **0 B** / 22:29:51 停 ⇒ **该轮结果不得引用**。
- **规矩**：预期 >300 s 一律用 **detached 驱动**，`done.txt` **四行含 `EXIT=%ERRORLEVEL%`**（写法见本节 ⑥）。
- **附带模板缺陷**：`build_v2c.cmd`（419 B）只写了 START/CMD/END，**缺 EXIT 行** —— 这是本轮 build 退出码无据的根因。

### ② 中段插入三件套（新纪律）

文档修订分两类，证据要求不同：

- **中段插入** ⇒ 必须同时给 ① 插入偏移 ② 插入段 sha256（含字节数与 LF 数）③ **删除该区间后重建 sha256**。
  实例：`docs\review\2026-12-08-stderr-double-write\REPORT.md` 现为 25,018 B / `378A72439D75E121413816BB9A4D6F6EF17CE6D5D2FB0F03744F5A6B9109712F`，在**字节 10,784** 处插入 **2,224 B**（`7C32DE6A512F354BC0FF8FA336646BEA6B597918E251E8C55A86896853521973`，25 LF）；删除 `[10,784, 13,008)` 后重建 = 22,794 B / `F17F22B3…067B4F8`（旧值）⇒ 旧版可由新版复现，插入段未改上文。
- **纯文末追加** ⇒ 给 **前缀 sha256 校验通过** 即可（前缀逐字节相同 = 未改旧内容）。
- 另立一条：**记录里写错词，靠台账更正，不回写记录**（否则"历史可被编辑"）。

### ③ `kernel-notes.md` 201 B 疑问的结论

- 算术闭合：72,821 + 201 = 73,022（旧总量）余数 0；行数 533 = 514 + 19；尾段 4 行实测 201 B。
- 判定：**「有意修订·追加」**。
- **必须保留的限制句**：前段**未与旧件对撞**（全仓无 73,022 B 副本）；余数 0 只排除「丢字节 / 丢行」，**不排除「同长度内容被改」**。
- 本节改后的三元组**不在本文件内自记**（坑 40 推论 (c)：活文件不记自身指纹），见交付消息。

### ④ 尺子风险登记（只登记，不改尺子）

`tests\toolbox_compare.mjs` 把 stderr 并入捕获文本（`:461` `stdio: ["ignore", fd, fd]`），当前**不漏判**仅因为 `parseOutput` `:411-448` 的六个分支（`CASE ` / `BEGIN ` / `D ` / `V ` / `END ` / `ERR `）**无 else 兜底**；将来给它加"未知行保留/告警"分支，或改用整段文本相等/包含比对，**即会假失败**。**不得改 runner。**

> **本条证据来源**：`docs\review\2026-12-08-stderr-double-write\LAYER.md` = **15,889 B / 220 行（口径B）/ LF 220 / CR 0 / 末字节 0x0A / sha256 `E77A883AC325BB85E36A27A8289642B58FE8C7D3825BB0F2F59A2DD423E961BC`**；该文件已于 2026-12-08 22:4x 在**文末追加 §9 实测节**（纯追加、前缀逐字节相同），现为 19,719 B / 287 行 / `12CAC9BE4D3279C9DBAE131FAA4DCCE601B219BB35AB26259DE3B0240BB5B2D2`。**引用本条风险时必须带三元组。**

### ⑤ 工具与文档不一致（登记）

`update_task` 修改 content **不会**把 `in_progress` 重置为 `pending`（实测 `TL-L3-IMAG-JUXTAPOSITION` r1 改后仍为 `in_progress`），Leader 侧无法自解；成员要释放任务只能用成员侧 release/unclaim。

### ⑥ 坑 46（新）：cmd 里 `%ERRORLEVEL%>>` 被当成句柄 0 重定向，不是追加

- **现象**：`echo A1=%ERRORLEVEL%>> "%D%"` 这一行**凭空消失**，文件里不产生任何字节。
- **机理**：`%ERRORLEVEL%` 先展开成 `0`，紧跟 `>>` ⇒ 变成 `0>>`，cmd 解释为**句柄 0（stdin）重定向**，echo 文本被吞。
- **可行写法（实测）**：`echo A2=%ERRORLEVEL% >> "%D%"`（留一个空格）或前置重定向 `>>"%D%" echo A3=%ERRORLEVEL%`。
- **独立复现（Leader 本人做，非转述）**：`.tmp\optimset\exittest_leader.cmd` 173 B 三行同构 ⇒ 产物 `.tmp\optimset\exittest_leader.txt` = **13 B / `9BCB6022B71B11B8788EEE767D8BE68B6BECCDAA83A75A5F008A5ED5028E09D7`**，内容只有 `A2=0 ` 与 `A3=0`，`A1` 行不存在。
- **实际后果（已写进坑）**：`build_v2c.cmd`（419 B）与 `unittest_v3.cmd`（436 B）都因此丢掉退出码 ⇒ `done.txt` 只剩 START/CMD/END。**Build #3 的 EXIT 属永久未取证，不追认。**
- **规矩**：所有驱动脚本写 `EXIT=%ERRORLEVEL%` 必须用**前置重定向**形式，写完**先自证**（先跑一次 no-op 命令，确认 done 文件里真有 `EXIT=` 行）再用于长任务。

## 参考文档
- Session Engine: docs/session/index.md（GitHub HEAD）
- Execution Requests: docs/session/execution-requests.md
- Plotting: docs/plotting/index.md、docs/plotting/host-integration.md

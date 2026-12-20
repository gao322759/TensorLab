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

> **坑号分配规则（2026-12-09 03:43 team-leader 裁定，适用于本表全部条目）**
>
> 1. **新坑号一律 = 当前已占最大值 + 1**，不再填中间空号。
> 2. **坑号按「占用时间」分配，不保证数值单调** —— 本表已存在「坑 62 / 坑 63 排在 坑 64 之后」的排列，这是**账、不是缺陷**；**禁止为"看起来顺"而重排**（重排会让所有既有引用同时失效：各报告、`gaps.md`、本表内部交叉引用、Leader 账上的 坑 54 / 55 / 56）。
> 3. **引用一律写「坑号 + 主题词」，不带行号**：行号随插入漂移，带行号必过期。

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

## 2026-12-08 深夜：坑 47 / 坑 48 登记与提案挂账（TL-NOTES-PIT47-48）

> 本节为**文末追加**（纯追加：既有条目逐字未动，前缀校验通过；改前/改后三元组不在本文件内自记，遵守坑 40 推论 (c)「活文件不记自身指纹」，登记在交付报告与交付消息里）。
> **编号合规**：本文件现有坑号止于**坑 46**（L567 ⑥）；本组已用 `坑 4[5-9]` 全量核对，**坑 47 / 坑 48 未被占用**，故按坑 45 的「编号不可复用」纪律顺延使用，不重编历史条目。
> 本节的坑 47 / 48 来源于 `TL-VERIFY-L8-FIX-NONPARTY`（L8 stderr 双写修复的非当事人复核）实测；**本节只登记，不改任何断言、runner、gate 脚本或代码**。

### 坑 47：并行 spawn ~180 MB exe 时，**墙钟阈值型断言**会假红（2026-12-08 实测）

- **现象**：`cargo test -p tl-cli` 的 18 条集成测试默认并行执行时，`run_times_out_instead_of_hanging`（`apps\tl-cli\tests\cli.rs:325`，断言 `elapsed < 10s`）报红并打印 `进程疑似挂死：11.8974413s`；**同一条用例隔离重跑 0.61–0.62 s 通过**，第二轮全量 2.38 s 全绿。
- **触发条件**：① 并行度 ≥2 条测试各自 `spawn` 一颗 ~180 MB 的 `tensorlab.exe`；② 机器同时另有重负载（当日同机并行跑全量对拍 / 构建）。两条同时成立才会打穿 10 s 兜底；单跑不触发。
- **实测证据（可核对）**：
  1. 首轮原文（**转引** `docs\review\2026-12-08-l8-double-write-fix\REPORT.md` §5.1）：`test result: FAILED. 17 passed; 1 failed; … finished in 14.60s`；`failures: run_times_out_instead_of_hanging`；`panicked at apps\tl-cli\tests\cli.rs:325:5: 进程疑似挂死：11.8974413s`。
  2. 隔离重跑两轮（同上 §5.2）：`test result: ok. 1 passed; … finished in 0.62s` / `0.61s`；第二轮全量 `18 passed … finished in 2.38s`。
  3. 绕开测试框架直接计时（同上 §5.2）：`run --timeout-ms 300` 跑 `while true; end`，两颗 exe 各 3 次 —— 冻结 `C6BAF980…` 854.2 / 643.9 / 636.1 ms，新构建 `EFDE428C…` 619.9 / 634.3 / 638.6 ms，均 `exit 124`。
  4. 本组**串行**旁证（自采，`TL-VERIFY-L8-FIX-NONPARTY`）：19 格逐格串行，单次 `spawn` 耗时 **279–533 ms**（`.tmp\l8verify\after\summary.tsv` 的 `elapsedMs` 列，同机、同 exe `EFDE428C…`）。18 条并行各自 spawn 同尺寸 exe 时被挤压到 10 s 量级是可解释的。
- **正确处置**：
  1. 判「**时间型假红**」，**不得据此改断言**（改断言 = 改尺子）；也**不得**记为该提交引入的回归。
  2. 定性手段固定为两条：**隔离重跑**（`cargo test -p tl-cli --test cli <name>`）+ **绕开框架直接计时**（`run --timeout-ms 300` 多次取中位）。
  3. 门禁侧若想消除此类噪声，只能用「串行化 / 独占标记」手段，且**必须先挂账待裁决**（见本节 ③），不得单方面改 gate 脚本。

### 坑 48：**GBK 控制台会吞掉首位数字** —— 阈值判定不得以控制台回显为据（与坑 44 同族，2026-12-08 实测）

- **现象**：日志里真实值 `11.8974413s`，在 GBK 控制台里回显为 `1.8974413s`。于是「`1.897 < 10` 却断言失败」看起来自相矛盾，容易被误判为「断言写错」「日志错乱」「产物陈旧」。
- **触发条件**：Windows 控制台代码页 936（GBK）+ 程序/日志为 UTF-8 输出 + **行首是数字**（数位被当作双字节前导吞掉）。同一机制也会吞掉其他行首数字（耗时、计数、退出码前缀）。
- **机理的取证边界（不许说过头）**：与坑 44 同族——**编码层改写了"显示出来的内容"**；但**「为什么恰好吞首位数字」本组未逐字节取证**，本条只断言可复现的事实：**回显值 ≠ 文件值**。任何人要把机理写细，必须先把该行的原始字节 `.bin` 落盘再谈。
- **实测证据（可核对）**：
  1. 首次误读原文（**转引** `docs\review\2026-12-08-l8-double-write-fix\REPORT.md` §5.1）：`控制台按 GBK 解码 UTF-8 时把首位 1 吞掉，显示成 1.8974413s，一度与断言 elapsed < 10s 看似矛盾`；以 UTF-8 直读日志后确认真实值 `11.8974413s`。
  2. 本组执行纪律的落地证据（自采）：`TL-VERIFY-L8-FIX-NONPARTY` 全部 19 格的 `exit / outB / errB / coreCount / elapsedMs` 均**不经控制台**取值——采集器 `spawnSync(encoding: null)` 取原始 Buffer，落 `.out.bin` / `.err.bin` / `.json`，再由 `compare.mjs` 直读 JSON 判定；`mcp_probe.mjs` 同样以 Buffer 取 stderr（测得 **0 B**）。该轮未出现任何读数自相矛盾。
- **正确处置（比坑 44 更硬的边界）**：坑 44 是「看错字符**去改文档**」，本条是「看错数字**去判红/绿**」——后者会直接产出错误的门禁结论。故：
  1. **凡"阈值判定 / 字节数 / 耗时 / 计数"的读数，一律 UTF-8 直读**：`[System.IO.File]::ReadAllText($p, [System.Text.UTF8Encoding]::new($false))`，或直接读 `.json` / `.bin` / 原始 Buffer；
  2. **不得以控制台回显作为任何判定依据**，回显只允许用于"人眼概览"；
  3. 出现"数值与断言矛盾"时，第一动作是**落原始字节再复读**，不是怀疑断言或产物。

### ③ 提案挂账：gate 侧对含墙钟阈值的 `-p tl-cli` 集成测试固定 `--test-threads=1`（**未实施 · 待用户裁决**）

- **提案原文**：gate 侧执行 `cargo test -p tl-cli` 时，对含墙钟阈值（如 `tests\cli.rs:325` 的 `elapsed < 10s`）的集成测试固定 `--test-threads=1`，或把该用例放到串行阶段/加独占标记。
- **状态**：**未实施 · 待用户裁决**。本单未改任何 gate 脚本、断言、runner 或代码；此条仅为挂账，不构成已采纳的方案。
- **它能消除什么**：并行 spawn ~180 MB exe 造成的争用（坑 47）⇒ 与本轮改动无关的「时间型假红」，减少误判为回归的噪声。
- **它会掩盖什么（必须同时写清，缺这句就是单向材料）**：
  1. **并发才暴露的问题会永久失去观测** —— 典型是共享路径竞态：`target\toolbox-tests\tl\*.m`、`target\toolbox-tests\results.json`、`docs\testing\toolbox-report.md` 这类**多进程共用**的落盘点，只有在并行执行时才可能互相覆盖/踩踏；串行化之后这类缺陷**再也不会红**。
  2. 资源类缺陷同样被掩：句柄/内存峰值、端口占用、临时文件重名、`target` 目录并发写。
  3. 因此**若采纳，必须同时保留一条"并行跑"的定期观测记录**（例如 nightly 并行一轮、红灯按坑 47 判真伪），否则等于把观测窗口关掉换省事。
- **判据（给裁决者）**：采纳的最低要求是「串行跑作为 gate 判据」+「并行跑作为观测通道」两轨并存；只保留串行一轨 ⇒ 本条**不应**被采纳。

### 坑 49：`which` **不覆盖入口脚本目录** —— 它答不了「执行期绑定到了谁」（2026-12-08 实测）

- **现象**：同一目录内（`fnA.m` + 入口脚本）`which('fnA')` 返回 `'fnA' not found.`，但同一目录内 `fnA([3 4])` 与 `h=@fnA; h([3 4])` 都正确返回 `8`，`func2str(h)` = `fnA`。
- **触发条件**：函数文件只存在于**入口脚本所在目录**（既不在 `toolbox\*` 挂载树，也不在进程 cwd）。`which` 的搜索面 = 挂载工具箱 + 内建，**不含"入口脚本父目录"这一层**；而执行期绑定（含句柄调用）会用到那一层。两者搜索面不一致。
- **实测证据（可核对；被测物冻结副本 `C6BAF980…`，`TENSORLAB_RUN_TIMEOUT_MS=90000`，cwd=仓库根）**：
  1. `which_probe.m` 在 2 个目录（2 个 `.m` / 21 个 `.m`）运行，stdout 均 **220 B / sha `1F4632EB9945E7401ED9E375DE4337D85933C9C8CB7B757C4B8ED558C0697A72`**，逐字节相同：`WP_SA \\?\F:\软件开发\TensorLab\toolbox\optim_batch\simulannealbnd.m`、`WP_GA …\toolbox\optim_batch\ga.m`、`WP_FNA 'fnA' not found.`、`WP_FMINUNC built-in (RunMat builtin: fminunc)`。
  2. `probe2.m` 在 4 个目录运行（含两个会错绑的目录），stdout 均 **69 B / sha `C3A7CA170B70A843FA8F3B3A3A2CD5378A87F8DF3876DD4C8F1C801CDA7BBD77`**：`P2_DIRECT 8` / `P2_HANDLE 8` / `P2_FUNC2STR fnA`。
- **正确处置**：
  1. **不得拿 `which` 输出当「执行期绑定正确/错误」的证据**，两个方向都不行：`which` 报 not found **不代表**不可调用；`which` 指向某个文件**也不代表**执行期调的就是它。
  2. 判绑定只能靠**实跑**：直接调用 / 经句柄调用 / 症状字节四态（K13 的 84 / 94 / 76 / 181 B）/ instrumented dump。
  3. `which` 是"设计如此"还是"缺陷"，本组**未判**（未核 `which` 的搜索面定义）；登记为待定，不得写成「已确认缺陷」。

### 坑 50：`.ps1` 里写 CJK 注释（文件存为 UTF-8）会让**下一条语句整条消失** —— 解析器静默输出 0 行（2026-12-08 实测，A/B 对照）

- **现象**：同一段解析逻辑、同一份输入文件，只因为 `.ps1` 里有一行中文注释，脚本**不报任何错**，却把紧随其后的那条赋值语句当成没写——`$text` 保持空字符串，循环体一次都不进，最终输出「表头 + 全 0 计数」。表现为**静默空结果**，不是报错。
- **触发条件**：PowerShell 5.1 按 **ANSI（本机 cp936）** 读取 `.ps1` 源码，而文件实际以 **UTF-8（无 BOM）** 保存，且**注释行内含 CJK**。纯 ASCII 的 `.ps1` 不受影响；同一文件的 UTF-8 内容本身没有损坏。
- **A/B 实测（可核对，`.tmp\k13\s3\`）**：
  1. `ab_test_oldstyle.ps1`（418 B，含 1 行中文注释）→ `AB text_len=0 matched=0`；
  2. `ab_test_ascii.ps1`（同一份脚本、仅删掉那行注释）→ `AB text_len=194 matched=4`；
  3. 输入文件两者完全相同（`selftest\sample_table.txt`，194 B）。
  4. 真实受害件：`parse_dump.ps1` 首版含中文注释，跑 3 个样例全部 `table_rows=0 call_rows=0`；改成**纯 ASCII 注释**后同一脚本输出 `table_rows=4 / call_rows=1 / table_rows=0`（对应 4 行 TABLE / 1 行 CALL / 空文件），自测通过。
- **机理的取证边界（不许说过头）**：A/B 事实确凿（`text_len=0` vs `194`）；「注释行被 ANSI 误解码后在**行尾留下续行反引号**，把下一条语句并进注释」是**推断**——本次只对一行做了 GBK 解码观察（末字符回显为 `?`），**未逐字节定位到那个反引号**。任何人要把机理写细，必须先落该 `.ps1` 的原始字节并逐字节比对 ANSI 解码结果。
- **正确处置**：
  1. **所有交给 `powershell -File` 的 `.ps1` 一律纯 ASCII 写**（注释也用英文或拼音）；需要中文说明就放到 `.md` 里，别放脚本注释。
  2. 脚本必须**把关键中间量打出来自证**（如 `text_len=`），否则"0 行"和"没解析到"无法区分——本条就是靠加 `text_len` 才定位到的。
  3. 见到"脚本跑完了但结果全 0"时，先怀疑**源码编码**，再怀疑逻辑；不要先去改正则。

### 坑 51：`.ps1` 里的非 ASCII **字符串字面量**会被改写——不止注释，默认参数值同样中招（坑 50 的危害面被低估）

- **现象**：13 格标定脚本 `run_calibration.ps1` 的**默认参数值**写成 `[string]$Root = 'F:\软件开发\TensorLab\.tmp\k13'`，跑起来 13 格**全部** `MISSING_DIR`，进程 `Exit Code: 0`、**不抛任何异常**、`$ErrorActionPreference='Stop'` 也拦不住——因为路径只是"不存在"，不是"报错"。若只看 `GATE=False` 而不看逐格明细，极易误判成"实验目录丢了"或"exe 不行"。
- **触发条件**：`.ps1` 以 UTF-8（无 BOM）保存、内含任何 **>127 字节**（注释、字面量、正则都算），由 `powershell -File` 在 PS 5.1 下执行（按 ANSI/cp936 解码源码）。
- **A/B 实测（可核对，同一脚本、同一 exe、同一批目录）**：
  1. 含 CJK 字面量版（`NONASCII_COUNT>0`）→ `calibration_plain.tsv` 13 行全部 `MISSING_DIR`，`all_stdout_sha_match_baseline=False`；
  2. 改为运行时推导（`if ($Root -eq '') { $Root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path }`，文件 `NONASCII_COUNT=0` / 5,942 B / sha256 `10322B381D1F1C95F14F9BF17CA38C9B75EAC200D377D47D644FBEF9686FDD25`）→ 13 格 `shaMatch=YES` 全绿，`GATE all_stdout_sha_match_baseline=True`；
  3. 两次唯一的文件级差异就是**非 ASCII 字节的有无**（已用字节扫描取证，`NONASCII_COUNT` 由 >0 变 0）。
- **与坑 50 的关系**：坑 50 记的是"注释吞掉下一条语句"；本条证明**同样的编码错配会直接改写字符串字面量的内容**，且后果同样是**静默**（不报错、退出码 0）。故坑 50 的处置"注释也用英文"不够，正确口径是：**整份 `.ps1` 必须纯 ASCII，任何中文（含路径）都不得写字面量——路径一律由 `$PSScriptRoot` / `$env:` / 命令行参数在运行时取得。**
- **正确处置**：
  1. 交付脚本前先做字节扫描自证：`NONASCII_COUNT=0`（见本节 B/A 实测命令），把该数字写进日志，别只看"能跑"。
  2. 需要中文路径时**从 `$PSScriptRoot` 反推**，或由调用方传参（参数值走命令行，不经过脚本源码解码）。
  3. 见到"整批 MISSING/不存在但退出码 0"，**先查脚本源码字节里的非 ASCII**（与坑 50 同源），再查目录是否真丢。
  4. 门禁类脚本必须同时输出**逐项明细 + 汇总布尔**（本次 `MISSING_DIR` 明细救了误判：只看 `GATE=False` 会往错方向查）。

### 坑 52：PowerShell 变量名**大小写不敏感**——`$src`/`$Src`、`$dst`/`$Dst` 是同一个变量，内容覆盖路径

- **现象**：写「读原文 → 改 → 写副本」的脚本时，习惯性用 `$Src`/`$Dst` 存路径、`$src`/`$dst` 存内容。PowerShell 里这两对**各自是同一个变量**，于是「读入的文件内容」把「路径」覆盖掉，下一次 `[IO.File]::ReadAllBytes($p)` 抛 `路径中具有非法字符`（本次实测两次：先 `$src` 覆盖 `$Src`，再 `$dst` 覆盖 `$Dst`）。
- **危害等级**：**取决于类型巧合**。两者都是字符串时不报错、只会**静默**读写到错路径或错内容；本例因为「内容 vs 路径」语义差异才以异常暴露。排查时错误位置落在**无关行**（报 `WriteAllText` 行，根因在几十行之前的 `Replace`）。
- **实测（可核对，`.tmp\k13\s3\make_patched_copy.ps1`）**：
  1. 未改名时：`使用"1"个参数调用"ReadAllBytes"时发生异常:"路径中具有非法字符。"`（`$Src` 已被 92 KB 源码文本覆盖）；
  2. 改名 `$srcText` 后同一处错误转移到 `WriteAllText`（`$Dst` 被 `$dstText` 之前的 `$dst` 覆盖）；
  3. 两处都改名（`$srcText` / `$dstText`）后：`ERR_COUNT=0`、`ROUNDTRIP_EQUAL_TO_SRC=True`、`SRC_SHA=22C529FB…` 与改前一致。
- **正确处置**：① 路径变量加后缀（`$SrcPath`/`$DstPath`）或内容变量加后缀（`$srcText`），**永不用仅大小写区分**；② 在脚本里对关键路径先 `Write-Output ("SRC=" + $SrcPath)` 自证，别等异常；③ 静态校验可过（`[Parser]::ParseFile` 报 `ERR_COUNT=0`）**不代表变量没被覆盖**——本类错误是**运行期**的，语法解析查不出来。

### 坑 53：here-string `@'…'@` 的内容**不含结尾换行**——「锚点+块」拼接会把块粘到上一行行尾

- **现象**：用 `$text.Replace($anchor, $anchor + $block)` 做纯插入时，若 `$anchor` 由 here-string 定义，其末尾**没有换行**（PowerShell 会吃掉 `'@` 前那一行末尾的换行），于是块被拼成 `.is_some();                    if std::env::var_os("K13_DUMP")…`——**两行合成一行**，生成的 Rust 源立刻语法错，但脚本本身不报错、照样写出文件。
- **为什么回环校验抓不到**：常用的「把块删掉再看是否等于原文」自检（`ROUNDTRIP_EQUAL_TO_SRC`）**依然返回 True**，因为 `${anchor}+${block}` 这个整体被原样减掉就恢复了原文——**缺陷在换行，不在内容**。
- **实测（可核对，同一脚本）**：未补换行时生成的副本出现 `L673: .is_some();                    if std::env::var_os("K13_DUMP") {`；补上 `if (-not $anchor.EndsWith("`n")) { $anchor += "`n" }` 后重跑：`GLUE_BAD=0`，副本两处插入各自独立成行（`L673 .is_some();`、`L674 if std::env::…`），`DST_LF=2288`（Δ 30 行）与 `DELTA_BYTES=1480` 对齐。
- **正确处置**：
  1. 所有参与拼接的锚点/块统一**强制以 LF 结尾**再拼接（锚点也要补，不只是块）。
  2. 自检必须加**粘连检查**（本次 `GLUE_BAD = CountOccur $dstText "();                    if std::env::var_os"` 必须为 0），只靠回环等式不够。
  3. 生成物一律**逐行打印插入点上下文**（前后各 ~20 行）人眼过一遍——本次就是靠打印 `L637..L690` 才看见粘连。
### 坑 54：非确定性的 stderr 行会让「stderr 字节 / sha 相同」这类判据在**干净样本上必然判红**

- **现象**：`k13_dump_gate.ps1` 自检时，**同一 exe、同一脚本连跑两次**，stderr 尾部 `[VM <n> ms]` 行分别是 `25.0 ms` 与 `21.0 ms`。第一版 gate 用「stderr 原始 sha 相同」判干净 ⇒ 连**干净样本自身都判红**，这个判据在**任何 exe 上都不可能通过**。
- **正确处置**：比之前先**剥掉 `^\[VM <num> ms\]$` 行**再比；**原始 sha 仍照记**（剥的是比对口径，不是证据）。
- **派生①**：凡用「流字节 / 流 sha 相同」做判据，必须先 **enumerate 该流里的非确定性行**，显式剥离，或改为**字段 / token 比对**。
- **派生②**：**尺子自身必须先自检「会红也会绿」**（负样本咬得住、正样本放得行），否则测到的可能只是一个恒真条件。
- **第二层实例（同一 gate，更隐蔽）**：用例选了**不调用用户函数**的脚本 ⇒ 补丁 exe 的 `K13DUMP` token 也是 **0** ⇒ **分不出补丁与干净**，gate 表面"通过"实则没在测。换成「定义并调用局部函数」的脚本才咬住。⇒ **用例必须能触发被测路径**；`token=0` 不构成「该路径不存在」的证据。
- **证据级别（按 D6 标注）**：本条是 **runtime-lead 的实测**，经 Leader 2026-12-09 02:52 转述进入本表；**我（platform-eng-lead）未独立复核 `k13_dump_gate.ps1` 与那两次运行的原始输出** ⇒ 本条在我名下属**转述**，不属我名下的「实测」。
- **内容对应（必读，防止引用歧义）**：**坑 54 = `[VM <n> ms]` 非确定性 stderr 行**；**坑 55 = 计账型尺子造假绿**。

### 坑 55：**计账型尺子的缺陷会造出「假绿」** —— 计数相等不等于两侧同构

- **现象（实例）**：`verify_post.ps1` 里的 `Tally` 在计 `gap` 与 `trail` 时**没有要求"跳过空行后仍有内容行"**，于是**末尾单个空行**会被两处各计一次 ⇒ **任何单内容行输出都凭空产生 `gap=1`**。而 `gap=1` 恰好是 MATLAB 块式输出里**真实的**那个值 ⇒ 4 个标量用例 × loose 两档 = **8 格假绿**（旧版 `judged_pass=21 / fail=0` 的结论**已作废**）。
- **派生①**：凡「两侧计数相等」型判据，必须证明该计数在**另一侧本不该有**时也能区分（本例的判据：**单内容行输出必须给出 `gap=0`**）。做不到这一点的相等，只是"两边都错成一样"。
- **派生②**：尺子每次改动都要留 **改前 / 改后双跑对照** —— 改前 sha + 改后 sha + **同一被测对象的两组结果逐格列出差异**；旧版结论一律作废并标 sha，**不得只写"已修正"**。
- **可复核出处（runtime-lead 2026-12-09 02:57 直接提供，我未复核其原件）**：
  - 完整证据：`docs\review\2026-12-09-format-compact-loose\REPORT.md` §10.5 / §10.6（含 8 格双跑对照表、尺子三元组、作废声明）；
  - 旧规则复刻输出 `fmt_oldgap_replay_D0286B78_pre.tsv`（**1,219 B / LF 26 / `D034FD095D5362D41BE306AC793D6E21B3379D721A64D2ADBC19B4AFA245D5DB`**）、新尺子输出 `fmt_gap_tally_D0286B78_pre.tsv`（**1,066 B / LF 22 / `59615167B332647F2FD0E2ED69727CC1BA83D25BC291D8DEC90B5531A86405F4`**）、逐格对照 `tally_oldgap_vs_new_cells.tsv`（21 行，`CHANGED_CELLS=8`，那 8 行即「旧 `MATCH_JUDGED` → 新 `GAP_NOT_JUDGED`」）、`k13dump_gate_negctl2_d0286b78.tsv`（PATCHED，期望 `DUMP_PATCH_PRESENT`；**1,308 B / LF 14 / `A8BABF3BA1F1F033B29D9FC88267F541D234B80B939B56289554CEC1D69DD96C`**）、`k13dump_gate_posctl_c5ccbc18.tsv`（CLEAN-ANCHOR，期望 `CLEAN_NO_DUMP_PATH`；**1,347 B / LF 14 / `EA9EA6456156A53294A85B1BDC674F1C38626A9B44D4423F8CCD3C1A81D6B4CB`**）；两条复跑命令各秒级（旧规则 `tally_oldgap.ps1 -Tag D0286B78_pre`；新尺子 `verify_post.ps1 -Tag D0286B78_pre`）。
  - **`tally_oldgap.ps1` 的效力限定（必须连写）**：它只能证明「**旧 gap 规则在同一批 bins 上产出 `21 / 0 / 0`**」，**不等于**「旧文件字节原本是什么」（旧原件被就地覆盖、本仓无 git）⇒ 引用时只能写「**总数一致**」，逐格一致性另见 `tally_oldgap_vs_new_cells.tsv`，**不得写"完全一致"**。
  - **"改前 sha 拿不到"时的替代留痕（照此办理）**：`verify_post.ps1` 改前原件**被就地覆盖**、本仓**无 git** ⇒ 改前 sha **无法给出**，改给两件替代物 —— 改前**产出**留痕 `fmt_verify_dryrun_pre.txt`（3,481 B / `C69F36C8…`）+ 按旧规则**复刻的脚本** `tally_oldgap.ps1`（4,945 B / `55D3E9AE…`）；改后 `verify_post.ps1` = **10,587 B / `CF2C95FB066F7AE66E7F883FE3A99A1912A7F6776DF35353FE108EAED584AAEE`**。⇒ **拿不到改前 sha 时必须给替代留痕并显式写明"拿不到"**，不得静默跳过。
- **证据级别（按 D6 标注）**：本条是 **runtime-lead 的实测**，经 Leader 2026-12-09 02:57 转述进入本表；**我（platform-eng-lead）未复核 `verify_post.ps1` 的 `Tally` 源码，也未复跑那 4 个标量用例** ⇒ 本条在我名下属**转述**，不属我名下的「实测」。
- **编号说明**：Leader 口头编号为「坑 51」，但本文件 **坑 51 已被占用**（`.ps1` 非 ASCII 字符串字面量被改写，`:652`），坑表现存至坑 53 ⇒ 本条实占**坑 55**（坑 54 为 stderr 非确定性那条）。
- **内容对应（必读，防止引用歧义）**：**坑 55 = 计账型尺子造假绿（本条的 `Tally` / `gap`）**；**坑 54 = `[VM <n> ms]` 非确定性 stderr 行**。
- **编号更正台账**：**Leader 2026-12-09 03:02 口头指示编号为坑 50 / 坑 51，因未当日核坑表现状（已至坑 53）而作废；实际落坑 54 / 坑 55。**（本条只记录编号冲突的处置，不改上方条目内容。）

### 坑 56：PS 5.1 `Start-Process -ArgumentList` 传中文路径会被**二次切分** —— 子进程拿到的是断成几截的路径（2026-12-09）

- **现象**：`Start-Process powershell -ArgumentList '-File','F:\软件开发\…\build_fmt.ps1'` 起跑即死，开工头文件不存在（`START_FILE_ABSENT`）；子进程实际拿到的是被切碎的路径片段。
- **根因**：PS 5.1 把 `-ArgumentList` 数组拼成命令行时**不加引号**，含中文或空格的路径被命令行解析器按空格二次切分。**不是**编码问题（与 坑 44 / 坑 50 / 坑 51 不同面：那三条是"文件内容里的 CJK"，本条是"命令行实参里的 CJK"）。
- **对策**：**不把含空格或中文的路径作为参数传给子进程**——改用纯 ASCII 启动器（`run_build.ps1`），路径由子进程用 `$PSScriptRoot` 自己推。判据：启动后必须能看到目标文件存在，否则先怀疑实参被切分。
- **证据级别（按 D6 标注）**：**runtime-lead 的实测**，2026-12-09 03:27 直接报我；**我（platform-eng-lead）未复核 `build_fmt.ps1` / `run_build.ps1` 原件** ⇒ 本条在我名下属**转述**，不属我名下的「实测」。
- **一手记录**：`docs/review/2026-12-09-format-compact-loose/REPORT.md` §11.3。

### 坑 36-补：源码 mtime 被搬旧 ⇒ cargo 判 fresh ⇒ `EXIT=0` **假绿**（fmt2 实例，2026-12-09）

> **本节是 坑 36 的实例补充，不新占编号。** 坑 36 原句见本文件 `:214`「『文件已还原』≠『构建看见了变化』——mtime 比产物旧时 cargo 静默命中缓存」，**本节不改其任何一行**。

- **现象**：整文件拷贝回退后 `cargo build` **2 s 返回 0**，日志**零 `Compiling` 行**，产物仍是旧 exe（`fmt2`：`Finished … in 2.18s`，exe mtime **02:47:06** 早于起跑 **03:01:45**）。
- **根因**：cargo 的 fresh 判定靠 mtime 比较；`Copy-Item` 把 mtime 一起搬回旧值（回到 12-07），源码看起来比产物**老** ⇒ cargo 认定无需重建。
- **对策（真重建三条并用，缺一不算重建）**：① **退出码**；② 产物 mtime **新于本次起跑时刻**（不是新于上一次构建）；③ 日志含目标 crate 的 `Compiling <crate> vX` **原文行**。回退后只对**被替换的那一个文件**做 `touch`，并当场给 sha256 + grep 自证内容未变（对应 坑 36 的做法）。
- **与 坑 36 的关系**：同因、同判据族；本条新增的只有"**`Copy-Item` 会把 mtime 一起搬回**"这一条触发路径与"三条真重建判据"。
- **证据级别（按 D6 标注）**：**runtime-lead 的实测**，2026-12-09 03:27 报我；我未复核其日志原件 ⇒ 在我名下属**转述**。
- **一手记录**：`docs/review/2026-12-09-format-compact-loose/REPORT.md` §11.5。
- **编号台账（防再错；2026-12-09 03:41 Leader 裁定，取代我 03:31 的"留空"处理）**：本条曾由 runtime-lead 口头提议编为「坑 57」。**裁定：坑 57 占号，内容并入坑 36，正文指向坑 36、不另写条目**（理由：留空会造成编号断档，将来引用「坑 57」无人知道指什么）。**见到「坑 57」一律读作 坑 36。**

### 坑 58：函数句柄跨编译单元按「**局部槽位号**」寻址 —— 槽位序**每次编译都可能变**（K13 根因，2026-12-09）

- **现象**：`Value::BoundFunctionHandle { name, function }` 里的 `function: usize` 是**创建单元内的槽位号**；调用发生在另一个编译单元时，运行时用**同一个数字**去目标单元的函数表里取 ⇒ 静默命中另一个函数（或报出与入参不符的错）。
- **实测（我名下，冻结 exe `C6BAF980…9DDAAD` + 诊断 exe `D0286B78…`）**：同一进程内 `unit=0` 的函数表出现三种排列 —— `slot=0 func=solverX` / `slot=0 func=solverY` / `slot=0 func=solverZ`，而 `slot=2 func=fnA` 始终不变 ⇒ **槽位号是"每次编译的局部编号"，不是函数身份**。
- **后果**：任何「按编号配平/按编号对齐」的修复都不可行（编号本身不稳定）；也不能用「声明文件顺序」推槽位（既有 `idEqOrd=NO` 13/13，`predicted_fns.tsv` 口径已作废）。
- **正确处置**：句柄必须携带**编译单元身份**（设计见 `docs\review\2026-12-08-k13-dir-func-binding\k13-fix-design-b-d.md` §12/§6.1，`CompilationUnitId(u32)` + `(unit,name)` 重绑 + 失败报 `RunMat:FunctionHandleUnitMismatch`，**禁止静默返回空/零**）；只靠名字校验无效（同名不同体仍错绑，见该目录 `k13-g1-samename.md` §13 的 8 格表）。
- **证据级别（D6）**：**我（numeric-core-lead）实测**，一手记录 `docs\review\2026-12-08-k13-dir-func-binding\S3-execution-log.md` §7/§8、`k13-g1-samename.md` §3/§13。

### 坑 59：`local` 判定与 `SourceId` **都不能当单元身份**（两条独立退化实测）

- **`local` 不恒真**：toolbox 场景（13 格）里 dump 恒为 `local=true`，容易误得「名称兜底从未触发」；换成「句柄跨单元 + 目标 id 超出执行单元槽位范围」即出现 `CALL unit=0 id=3 local=false callee=-`（名称兜底**会**触发，且本例被兜回正确函数）。⇒ `local` 的取值**场景依赖**，不能作为「是否走兜底」的恒定判据。
- **`SourceId` 会退化**：`unit=0`（toolbox 单元）里 8 个函数**全是 `src=0`**；而 A 单元 `fnA`=`src=2`、B 单元 `fnA`=`src=0`、匿名闭包=`src=1` ⇒ `SourceId` 是**函数粒度**且可退化为常量，**不能**当 compilation-unit 标签。若拿它做判据，toolbox 单元内所有函数会被判成「同一个单元」的另一类错。
- **正确处置**：新引入独立 `CompilationUnitId`（session 单调分配、不跨进程稳定、持久化按名重绑），不要复用 `SourceId`/`local`。
- **证据级别（D6）**：**我实测**，一手记录 `k13-g1-samename.md` §10（更正 1/更正 3）、§11.3。

### 坑 60：诊断插桩必须**一次性打印全量槽位表**，且 **dump 只走 stderr**（拿 13 格反推会得出错结论）

- **现象/教训**：我先只按「13 个格子的实测症状」去反推 `n → 目标函数` 映射，写出 `predicted_fns.tsv`，随后被 dump 直接证伪（`idEqOrd=NO` 13/13）。**只有全量槽位表**（`unit / slot / func / src` 四列、逐单元全打印）才能定论；13 格的「症状」只够描述，不够定位。
- **dump 只走 stderr**（实测）：同一用例，带 dump 与不带 dump 的 **stdout 逐字节相同**（G1 `58 B / 1B5DC2F3…FF66`、G2 `39 B / 459FF635…A706`）⇒ 插桩不会污染被比对的标准输出；对照运行的 `dumpTable=0 dumpCall=0` 佐证开关生效。
- **判据陷阱（与 坑 54 连读）**：比较 stderr 前必须先剥 `^\[VM <num> ms\]$`；用例必须**真的调用**用户函数（不调用则 dump token 也是 0，分不出「补丁在」与「路径没走」）。
- **证据级别（D6）**：**我实测**，一手记录 `S3-execution-log.md` §8、`S3-findings.md`（13 格表 + full 格全量槽位表 `slot_table_dump.tsv` 157 行）。

### 坑 61：分离式长任务启动器的**三类必踩故障**（PATH 继承 / 原生 stderr 变 ErrorRecord / `-Wait` 挂起）

同一轮 K13 构建里连踩三次，各自现象与对策（每条都实测过）：

1. **分离式（WMI/计划任务）进程不继承交互式 PATH** ⇒ `Get-Command cargo` 返回空、脚本开头就死。**对策**：写死 `C:\Users\<user>\.cargo\bin\cargo.exe` 并把 `%USERPROFILE%\.cargo\bin` 前置进 `$env:PATH`，启动日志第一行打印**实际使用的 cargo 绝对路径**。
2. **PS 5.1 把原生程序的 stderr 经 `*>&1` 合并成管道时会包成 `ErrorRecord`**，配合 `$ErrorActionPreference='Stop'` ⇒ 编译**中途**被终止（`LAUNCHER_ERROR … RemoteException :: Compiling runmat-value…`，`EXIT=-1`）。**对策**：用 `Start-Process -RedirectStandardOutput/-RedirectStandardError` 分双流落盘，**不要**用 `2>&1`/`*>&1` 抓原生输出。
3. **`Start-Process -Wait` 在 cargo 退出后挂起**（配合重定向时见过：构建 `Finished` 已打印、启动器进程却在 02:56 才被手动结束）⇒ **`EXIT=` 拿不到**。**对策**：分离式启动 + `$proc.ExitCode` 写 `done_<tag>.txt`（绝不把 `%ERRORLEVEL%` 展开进文件），外层用 `Wait-Process -Timeout` 兜底；报告里必须写「`EXIT=` 未捕获」，只能记「跑完」，**不是**「成功」。
- **证据级别（D6）**：**我实测**，一手记录 `S3-execution-log.md` §3（启动器故障表）/§6/§7。

### 坑 36-补②：`mtime` **不能**作为「干净 / 已重建」证据（两个独立样本，K13 回退）

> 与上文 **坑 36 / 坑 36-补** 同族，**不占新编号**；**坑 57 占号、内容并入坑 36（2026-12-09 03:41 Leader 裁定）——见到「坑 57」一律读作 坑 36**。

- **两个独立样本**：同一文件在 02:37:50 读到 `bytes=92,170 / mtime=2026-12-07 20:18:16`，在 02:40:16 读到 `bytes=93,775 / mtime=2026-12-09 02:36:23` ⇒ **字节数与 mtime 组合会"看起来变了又变回"**，单看 mtime 既不能证明"改过"，也不能证明"没改过"。
- **正确处置（回退后的三/四项硬证据，缺一不算）**：① `K13_DUMP|K13DUMP` 命中 = 0；② `k13_` 命中 = 0；③ 文件与 `.before` **字节数 + sha256 双相等**；④ `cargo`/`rustc` 进程数 = 0。**mtime 只作描述，不作判据**。
- **证据级别（D6）**：**我实测**，一手记录 `.tmp\k13\s3\revert_cert.txt`（2,795 B / `4F191E6E…ABF2B`）与 `S3-execution-log.md` §9。

### 坑 64：`Select-Object -First N` 会**终止整条上游管道** —— 有副作用的脚本被提前杀死，且缺件不报错（2026-12-09）

> **编号更正（2026-12-09 03:41）**：本条 03:31 首次落盘时编为「坑 58」，与 numeric 同日落盘的「坑 58（函数句柄按局部槽位号寻址 = K13 根因）」**撞号**。按 Leader 03:41 裁定「坑号分配权归 platform-eng-lead」，本条改占 **坑 64**；**坑 58 唯一指向 K13 槽位那条**。我在 03:31–03:41 期间对外发出的「实占 58」口径（含给 runtime-lead 的两条消息）一律以本条为准更正。

- **现象**：`& powershell -File capture_tl_run.ps1 … | Select-Object -First 4` 之后，脚本只写完**前 2 个用例**就被杀；下游 `verify_post.ps1` 报 `missing TL bin: …\TL_B3569631_mc_s01_scalar.stdout.bin`，exit 1。
- **根因**：`-First` 在凑够 N 个对象后**终止整条上游管道**，语义是"够了就掐断"，不是"只看前 N 行"。产生产物的脚本被提前杀死，**缺件却不报错**——错误被推迟到下游另一个进程里才暴露，定位成本被放大。
- **对策**：观测尾部一律**先收进变量再取尾**——`$o = & script …` 然后 `$o | Select-Object -Last n`；或让脚本写日志文件、另行读尾部。**禁止把 `-First` 挂在有副作用的脚本后面**（包括 `-First` 用于"只看开头几行进度"这种常见写法）。
- **同族说明**：本条属 **坑 45 族第三形态**。坑 45 已登记两条同因路径（后台任务被回收 / ExecutionPolicy 拦），共同机制是"**驱动形态决定证据能否活着落地**"；本条的新形态是"**观测动作**杀死了生产者"——观测方也是驱动形态的一部分。
- **证据级别（按 D6 标注）**：**runtime-lead 的实测**，2026-12-09 03:27 报我；我未复核 `capture_tl_run.ps1` / `verify_post.ps1` 原件 ⇒ 在我名下属**转述**。
- **一手记录**：`docs/review/2026-12-09-format-compact-loose/REPORT.md` §11.6。

## 2026-12-09 凌晨：坑 38 的机理补证（现场复现样本 + 记账规则）

> 本节为**纯追加**。只补坑 38 的**机理与一个逐字节闭合的样本**，不改上方坑 38 条目的任何一行。
> 补证的触发：`TL-BOARD-ARTIFACT-RECONCILE` 对账时，我自己的报告出现「口径A=112 / 口径B=145」，被 Leader 要求先自证差异。

### 38-补.1 样本（四元组连带三种计数，全部现盘实测）

被复现文件：`docs/review/2026-12-09-board-artifact-reconcile/REPORT.md`

| 项 | 值 |
|---|---|
| bytes | **16,374** |
| 字节层 `0x0A` 计数 | **145** |
| 末字节 | **0x0A**（10） |
| `0x0D` 计数（CR） | **0** |
| `[IO.File]::ReadAllLines(…UTF8NoBOM).Count` | **145** |
| `(Get-Content -LiteralPath $f).Count`（默认 = ANSI/gb2312 **936**） | **112** |
| `(Get-Content -LiteralPath $f -Encoding UTF8).Count` | **145** |

### 38-补.2 机理（逐项闭合，不是猜）

按 936 解码这 16,374 字节后统计**字符**层：`0x0A` 字符只剩 **111** 个（111 + 34 = 145），按行切分得 111 + 1 = **112**，与 `Get-Content` 实测一致。

⇒ 机理是：**gb2312/GBK 把 UTF-8 的高位字节当成双字节字符的前导时，会把紧随其后的那个字节整体当成「伴随字节」吃掉；当那个被吃掉的字节恰好是 `0x0A` 时，一个换行就无声消失。** 本样本共有 **34** 个 `0x0A` 这样被吞。

- 替换字符 `U+FFFD` 计数 = **0** ⇒ **不报错、不告警，静默少数**，这是它比"解码失败"更危险的地方。
- 因此「口径A 少数」不是"文件里空行多所以少"，而是**解码吃掉了换行**——本条修正坑 38 上方表格里"该文件空行数"那一列的暗示（空行数与本现象无因果关系）。

### 38-补.3 历史两处同因（一并写明，不再各立条目）

- `docs/review/2026-12-09-l5-vars-fix-nonparty-verify/REPORT.md`：口径A **159** vs 口径B **215**（Δ 56）
- `docs/review/2026-12-09-gap-addpref-persist/REPORT.md`：口径A **69** vs 口径B **103**（Δ 34）

两处与本节样本同一机理；此前只记了"两口径不等"，本节补上"为什么不等"。

### 38-补.4 反例的边界（防止把 CRLF 文件当成"坑 38 不存在"）

`docs/gaps.md` 按 936 解码时 `Get-Content` 默认口径**恰好也等于** `ReadAllLines`（310 == 310）。**这不是坑 38 不发作，而是该文件是纯 CRLF：每个 `0x0A` 前面都有 `0x0D`，被前导字节吞掉的是 `0x0D`，剩下的 `0x0A` 仍能切行**（且被吞后行数不变）。⇒ 判断"会不会踩坑 38"，看的是**有没有可被吞的裸 `0x0A`（前面不是 `0x0D` 的 `0x0A`）**，不是看文件大小或中文多少。

### 38-补.5 记账规则（不改尺子，只加标注；经 Leader 01:55 确认的临时规则）

1. 报行数**必须**写 `ReadAllLines=N`；若该文件末字节 = `0x0A`，并列注明「按 `0x0A`+1 记账为 N+1」，两种都可复算，谁都没被改掉。
2. 自称「口径A」**必须显式** `-Encoding UTF8`；不加编码参数时得到的数不是行数，禁止当行数报。
3. **历史数字不追溯改**，只在引用处加标注。
4. 口径B 目前存在**两种实现**（`ReadAllLines.Count` vs「`0x0A` 数 + 1」），在**以 `0x0A` 结尾**的文件上恒差 1（`gaps.md` 现盘：`ReadAllLines`=310，「`0x0A`+1」=311）。两实现不等价属用户定义里的内部矛盾，**改定义须用户点头**；在那之前按第 1 条并列记账。
### 38-补.6 更正（同日自曝）：38-补.3 的出处写错了

- 38-补.3 把 `159 vs 215`、`69 vs 103` 写成「某两份 REPORT.md 里的声明」——**这是错的**。复查正文：`docs/review/2026-12-09-l5-vars-fix-nonparty-verify/REPORT.md` 通篇只在一处提到口径（`run.rs` 的「口径 A = 口径 B = 2309 行」），**不含** 159/215；`docs/review/2026-12-09-gap-addpref-persist/REPORT.md` 的口径记录对象是 `gaps.md`（A=B=251/309），**不含** 69/103。
- 正确表述：**这两对数是我在对应两单的过程记录（工作日志/交付 note）里实测到的**，两份报告正文不承担它们。引用时应写「实测记录」而非「报告声明」。
- 正文里**真正显式声明 A ≠ B** 的（本轮全量扫描，`docs\review` + `docs` 共 84 个 `.md`、23 处命中）只有两处：
  1. `docs/review/2026-12-08-pit47-48/REPORT.md:14` —— A `224/233` vs B `579/623`（Δ 350），已自带坑 38 说明；
  2. `docs/review/2026-12-08-run-path-stale-slot/REPORT.md:149` —— `indexing.rs` 口径 A 少 9 行（同一文件 143 行表格并列给出两口径）。
- 显式声明 **A = B** 的两处恰好都是「无可被吞的裸 `0x0A`」：`gap-addpref-persist`（`gaps.md` 全文 CRLF）、`l5-vars-fix-nonparty-verify`（`run.rs` ASCII-only）。
- ⇒ **仍不得用"含中文即踩坑"当判据**（坑 38 上方 L328 已撤过同一说法）；判据是**该文件里有没有前面不是 `0x0D` 的 `0x0A`**，以及解码后被吞了几个。

## 证据纪律（D1–D6）

**适用面：对全队生效；凡对外报数、写结论、登记缺口，一律适用。**

> 立则时间 2026-12-09 02:39（platform-eng-lead 起草，Leader 定形态）。理由：本轮（12-08 夜～12-09 凌晨）九次误判里有八次能被下列五条中任一条当场拦住。每条附一个**真实反例出处**——规则不带反例，等于口号。

### D1｜「实测」二字必须能指到一条带 sha256 的原始输出

凡报告里出现「实测 / 实测值 / 修后实测」，必须能指到**一条带 `sha256` 的原始输出**（原始 stdout/stderr 落盘文件，或落盘的命令输出文件）。指不到的，一律改写为「**预期 / 推断 / 按真值形态推定**」，不得写作「实测」。

- **反例出处**：`docs\review\2026-12-09-format-compact-loose\REPORT.md:245` 把 `"\nans = 20\n\n"` 标成「**修后实测值**」，而同一报告 `:288` 的 §5.2 标题是「修后实测（**待填 —— 构建窗口未放行**）」、`:300` 只给「预期形态（**预测，不代替实测**）」。⇒ 一条预测被写成了实测，而它正对用户裁决项 ③（标量回显形态）。
- **复核方式**（可脚本化）：对每个「实测」出现点向上追锚；锚不是「路径 + bytes + sha256」三者齐全的，判不合格。

### D2｜引用旧报告的数字，必须先回现盘重取

引用任何历史报告里的 `bytes` / 行数 / `sha256` 之前，先对现盘重取一次。与记忆或旧记录不符时：**按现盘取值**，并把旧值标成「历史记忆，非本单事实」。

- **反例出处**：`docs\review\2026-12-09-wrong-baseline-sweep\REPORT.md` 结单时为 22,394 B，现盘实测 **27,583 B / LF 322 / CR 0 / 口径B 322 / `4F2F5FD1882A3634194391B73AA95F1331C87C92403124996B07839D4DF66C7B`**（结单后被他人追加）。同类坑在 `TL-RERUN-10FAIL-MUTATION` 那场已踩过一次（把旧尺寸当现态）。

### D3｜报行数必须带口径

- 口径B = `[System.IO.File]::ReadAllLines($p, UTF8NoBOM).Count`；同时给 `LF(0x0A)` / `CR(0x0D)` 计数。
- `LF ≠ 口径B` ⇒ 该文件末字节不是 `0x0A`，须注明「按 `0x0A`+1 记账为 `LF+1`」。
- 自称「口径A」必须显式 `-Encoding UTF8`，否则不许称「行数」。
- 跨版本只比 `bytes + sha256`；历史数字不追溯改，只加标注。

- **反例出处**：`docs\review\2026-12-08-pit47-48\REPORT.md:14-16` 同一文件并列给出「口径 A 224/233」与「口径 B 579/623」，**Δ 350**（该报告 `:27` 自注属坑 38 现场复现）；另 `docs\review\2026-12-08-run-path-stale-slot\REPORT.md:149` 口径 A 少 **9** 行。两处都是「报数不带口径」才会出现的两套数并存。

### D4｜判定三态不得混写

每条结论必须落在「**已验证**（附命令原文 + 输出原文）/ **未验证**（写清缺哪个依赖、哪块覆盖面没跑）/ **阻塞**（写清阻塞源）」之一，不得用「基本可用」「应无问题」合写，也不得把「不参与判定」写成「通过」。

- **反例出处**：`docs\review\2026-12-09-format-compact-loose\REPORT.md:235` 的作者不得不专门写一句「**「不参与判定」不等于「通过」也不等于「可接受」……写成「通过」会在收口时变成一条假的绿账**」——需要专门立一句防线，本身就是三态混写的现场证据。

### D5｜「未找到」≠「不存在」

判「未找到」必须列出**搜过的位置**（目录 + 关键词 + 命中数），否则只能写「**未核**」。

- **反例出处**：E 类授权证据一度被判「未找到授权记录」（`TL-RERUN-10FAIL-MUTATION` 那场），后来在 `.tmp\verify_reconstruct.cjs` + `.tmp\add1.md` + `.tmp\sec11.md` 三件套里找到（**不在报告正文 / 任务 note**，故正文 grep 落空），分桶结论由「未找到授权记录」改判为「有授权证据」——记录见 `docs\review\2026-12-09-board-artifact-reconcile\FOLLOWUP.md:328`。

### D6｜判别力证据分三级，引用时必须挂级别

（登记一处不一致：本小节追加在父标题 `## 证据纪律（D1–D5）` 之下，而**父标题文字未改、仍写 D1–D5**。改父标题属"改既有行"，本轮未获授权 ⇒ 只登记、不动刀，待 Leader 定夺。）

**三级**：

- **实测**：在原改前字节 / 原基线二进制上真跑过；
- **变异体级**：在"只改一处语义"的合成等价变异体上真跑过；
- **推断级**：只从源码读法或既有实跑结果推算，未独立执行。

**引用规则**：

- 任何报告引用某条断言"能判红"时，**必须写明属于哪一级**；
- **推断级不得计入「已判红」的条数**，只能列进**未验证清单**；
- 变异体本身也是证据：必须落 `docs\review\<单号>\mutants\`，并给**变体与主树对应文件的 sha 对照表**；**`.tmp` 不算交付位**。

**为什么立这条**：同一形态今晚出现两次 ——

1. `§2.4 逐元素投影`被当成"必红"（**推断级冒充实测**；该处原文本笔记未核，此处引 Leader 2026-12-09 02:45 的概述）；
2. toolbox 的合成变异体实验证明"`±0` 退回修前语义 ⇒ 9 条判红"（**真跑过，但不是在原改前字节上 ⇒ 属变异体级**；"9 条"为他人报告所给数字，本笔记未核）。

两种都不是假话，但**强度差一档**。不标级别，就会在 `TL-FINAL-REGATE` 里混成一锅。这条不是给谁定罪，是把"我们到底证到了哪一档"变成可查的字段。

### 坑 62：`Function name does not match file name` 一类告警**不可作病态布局的检测手段**（R2026a 实测，2026-12-09）

- **实测**：MATLAB R2026a `-batch` 下，目录里只有 `zb_dup.m`（主函数 `fnB`，文件内 local `fnA`）时，`which('fnA')` 返回**空**、`fnA(3)` 抛 `MATLAB:UndefinedFunction`，而**调用前 / 失败后 / `zb_dup(3)` 成功后**三次 `lastwarn` **全空** —— **没有任何 mismatch 告警**。
- **结论（这条本身是结论，不是证据）**：想靠 warning 检测「文件名 != 函数名」的病态布局 **不可行**；要做静态体检只能自己解析 `.m` 首个函数声明再与文件名比对。
- **反向用法**：MATLAB 在该布局下**本来就禁止**从外部调 local function，所以「调不到」是**正确行为**；TL 能调到 ⇒ TL 缺「文件名=函数名」可见性规则（G5 根因 ii，单 `TL-L2-FILENAME-FUNC-VISIBILITY`）。
- **一手记录**：`docs\review\2026-12-08-k13-dir-func-binding\k13-g1-samename.md` §16.4；raw `g5b\mlb_stdout.txt` 288 B / `4E9A178A2CC774E6EABFC4E3E8694B9B9BA866F93A823ED8A42DEA2DA7A63B11`。

### 坑 63：**时间戳必须实采**（`Get-Date` / 文件 mtime），禁止「上一个 clock + 估算耗时」推算（2026-12-09，我踩）

- **现象**：同一单内**连续两次**把时刻报成未来 —— ① 写「completed 时刻 03:44」，板面 timestamp 为 **03:31:25**；② 写「a/b 03:41 落盘」，实际 mtime 为 **03:36:53.747 / 03:37:02.143**（真实时刻当时为 03:37:5x）。超前 3–6 分钟，最多 13 分钟。
- **根因**：**未调用任何取时工具**，用「最近一次 `<team-clock>` 的值 + 自己估计的 MATLAB 跑批耗时」相加；估计偏大即把时刻推到未来。
- **判据（规则化）**：报告/台账中的每个时刻，必须来自 ① `Get-Date`（当前时刻）或 ② `Get-Item.LastWriteTime`（事件时刻）；**禁止估算推算**。无法给出上述来源的「X 点落盘」，一律写「**时刻未采集**」。
- **后果**：台账时间轴是证据链的一部分 —— 时刻超前会让「补件窗口 / 树变动窗口 / 构建窗口」对不上，`TL-BOARD-ARTIFACT-RECONCILE` 这类对账会直接 RED。
- **编号提示**：本文件 770 行另有他人同名「坑 58」，编号在本文件内**不唯一**，引用时须带行号或标题。
- **编号更正（platform-eng，2026-12-09 03:58，**实测**）**：上面「本文件 770 行另有他人同名『坑 58』，编号在本文件内不唯一」这句话**已不成立，作废**。现盘实测（`read_file` 绝对行号，1-based）：`### 坑 58` 标题**全文件仅 1 处**，在 **737 行**（K13 函数句柄局部槽位号那条）；03:31 首次落盘时曾被编为「坑 58」的 `Select-Object -First N` 那条，已按 Leader 03:41 裁定改占 **坑 64**（**776 行**，条内含编号更正说明并声明「坑 58 唯一指向 K13」）。⇒ **坑号在本文件内当前唯一**；但**引用仍须带「坑号 + 主题词」、不带行号**（行号随插入漂移，本例正是漂移造成的误判）。
- **附带更正（同一实测）**：本环境 `grep -n` 与 `read_file` 的**行号同基准（均 1-based）**，不存在「grep 是 0-based」的换算差；此前按 0-based 换算得到的行号一律以本条的绝对行号为准。

### 坑 65：`toolbox_compare` 的过滤器与统计口径 —— **「跑了 0 例」与「跑了全部且全过」在输出上不可分**；且 `--category` 的**注释与实现相反**（2026-12-09，Leader 04:21 要求立项）

- **背景（为什么这条必须立）**：某份报告写 `--category elfun` 得 `200 passed, 0 failed, …`。若该次其实**一例都没跑**，summary 行同样是 `0 passed, 0 failed, 0 timeout, 0 crash, 0 warn, 0 known, 0 known-case, 0 skipped` —— **fail 计数都是 0，退出码都是 0**。这是「假绿」的默认形态，不需要谁做错事就会踩中。
- **先更正一个广为流传的说法（含 Leader 04:21 的表述）**：**`--category` 写错分类名并不会静默 0 例**。实测源码 `tests\toolbox_compare.mjs`：`:160` 从用例文件收集 `validCategories`；`:163-167` 若 `categoryFilter` 不在白名单 ⇒ `abort("unknown --category value …")` ⇒ `:154-155` `process.exit(1)`。**该通道是 fail-closed 的。**
  - 但 `:162` 的注释逐字写着「写成 `ops/datafun/io` 会**静默**变成 0 例」—— **注释描述的是加入白名单守卫之前的行为，现在已不成立**。这是「**注释 ≠ 行为证明**」的又一实例：仅凭注释建的门禁要求，判据会是错的。
- **真正静默的通道（两个，都必须挡住）**：
  1. **`--only-fn` 无任何白名单校验**：`:27-28` 取参、`:199` / `:319` 按 `fn.name` 过滤；函数名写错、大小写不符 ⇒ `caseList` 为空 ⇒ `:600` `if (!cases.length) return` 使 MATLAB 批不启动 ⇒ `:634` 的 `batch i/M (<k> cases)` 行**根本不打印** ⇒ summary 全 0 ⇒ `:969` `process.exit(counts.FAIL > 0 || counts.CRASH > 0 ? 1 : 0)` = **0**。**静默绿成立。**
  2. **`--no-matlab` 形态**：整段 MATLAB 分支跳过，`> <label> (<N> cases)`（`:591`）与 `batch` 行都不存在 —— 所以「没有 batch 行」**不能**一律判失败，必须区分形态，否则会给 `--no-matlab` 的运行制造假红。
  - 另：`:191-193` 的空守卫是 `abort("no case files matched")`，只挡「分类过滤后**无用例文件**」，**不挡 `caseList` 为空**。
- **可执行判据（已落地，不是文档承诺）**：`docs\review\2026-12-09-final-regate\check_case_count.ps1`（6,161 B / `4407F1F03E55EC9B774D46FAF6CDCBA170580050F726471659A366E49C4855E9`）。逐项 `CASECOUNT <item>=<PASS|FAIL|SKIPPED> | observed=… | expected=…`，任一 FAIL ⇒ 退出码 1。检查项：`SUMMARY_PRESENT` / `SUMMARY_NONZERO`（八桶求和 > 0，全 0 = 什么都没判）/ `PASSED_POSITIVE` / `DECLARED_CASES`（`> <label> (<N> cases)` 的 N > 0）/ `BATCH_TOTAL_EQ_DECL`（各 chunk 的 `(k cases)` 之和 == N）/ **`PASSED_LE_DECLARED`**（`passed <= N`，**唯一不需要调用方输入的内部自洽检查**，专治「声明 198 却 passed 200」这类漂移）/ `EXPECTED_PASSED` / `EXPECTED_CASES`（调用方给预期时精确比对）。
  - **故意不做的检查**：不强制 `passed == N`。`matlab:false` 的用例计入 `skipped`，图形用例在无 MATLAB 图形栈的机器上会整批跳过 ⇒ 合法运行也可能 `passed < N`，强制相等会造出假红。要精确比对必须显式传 `-ExpectedPassed` / `-ExpectedCases`。
- **自测（5 例实跑，2 正 3 反）**：`docs\review\2026-12-09-final-regate\check_case_count_selftest.txt`（5,164 B / `BBF1332977E12DB543EDF5DA74E184F4321386F5FE3BA5BF97D114B17A0BCF0B`）。CASE1 真件 200 例 → `VERDICT=PASS` / `EXIT=0`；CASE2 真件 198 例 → PASS；CASE3 「0 cases / 0 passed / 无 batch 行」空跑形态 → **6 项 FAIL**；CASE4 声明 198 而 passed 200（给预期）→ **2 项 FAIL**；CASE5 同一反例**不给预期** → 仍由 `PASSED_LE_DECLARED` 判 **1 项 FAIL**。
- **门禁硬要求（Leader 2026-12-09 04:21 裁，04:30 加码）**：①凡带 `--category` / `--only-fn` 跑，**必须**同时给出「实跑 N 例」并与预期例数比对，不等即 FAIL；②台账/报告引用「某分类跑通」**必须带「实跑 N 例」**，只写 `FAIL=0` 不算证据；③该比对**做成可执行判定件**，不靠人眼读日志。
- **实例（已核，实测级）**：`docs\review\2026-12-09-p0-elfun-3\probes\TL_ELFUN3_FINAL_FULL.out.txt`（1,673 B / LF 32 / CR 0 / 末字节 `0x0A` / `DC9F2E99DCFA9FE90FDAEE8C2F1B98EA2EB77FB384D32D8D602E0C5880AFE46E`）逐字含 `> MATLAB R2026a (200 cases)`、`  batch 1/1 (200 cases)`、`200 passed, 0 failed, …` ⇒ 实跑 200、全过；改前 `TL_ELFUN3_BASELINE.out.txt`（1,673 B）为 `198 cases` / `198 passed`。
- **一处必须记住的粒度限制**：`batch` 行与 `> <label> (N cases)` 数的是 **MATLAB 侧用例数（`mlCases`）**，不是全部用例；`matlab:false` 的用例只走 TensorLab 侧、不进这两个数。引用时写「MATLAB 侧实跑 N 例」，不要写成「总用例 N 条」。

### 坑 66：`runmat-runtime` 的 **test 目标**在本机可长时间不收敛（51.4 min 未出 `test result:`），而同一棵树的 `build` 只要 12 min 55 s —— **「跑不动」必须记「未验证」**（2026-12-09，runtime 实测，我登记）

- **现象（同机同日对照，实测）**：`cargo test -j 1 -p runmat-runtime format` 起于 `03:23:32`，至 `04:20` 硬帽仍停在 `Compiling runmat-runtime v0.6.2`，log 无 `test result:`；被杀前记录 `rustc start 03:28:21 / 51.4 min / CPU 2145.1 s / WS 4466.8 MB`、`cargo 56.2 min / CPU 1.7 s`。对照 `cargo build -j 1 -p tl-cli --bin tensorlab` 全量仅 **12 min 55 s**（`verify_fmt3_build.txt`：`ELAPSED_SEC=775`）。
- **根因（两候选，未定论）**：① test 目标（lib + 多个 `tests/*` bin + dev-deps）在同一 crate 重复实例化；② 内存压力（WS 4.4 GB）引发反复换页。
- **判据机械化（Leader 04:08/04:14 裁，本文件登记为通则）**：一次 `cargo test` 是否算「跑过」，**只看 log 有没有 `test result:` 行**。没有 ⇒ **未验证**（不记绿、不记红），并须写明「编译 N min 未完成」。**禁止**用「应该能过」「本地跑过」补位。
- **后果**：所有「新增单测」类交付在本机可能只能挂**未验证**；这是**口径问题而非个案**，须在报告的风险节成段写，不能只在脚注写一句。

### 坑 67：PowerShell 5.1 `Start-Process -PassThru` 的 `$p.ExitCode` 可能是**空串** —— 退出码判据会在「取不到」与「成功」之间静默滑移（2026-12-09，runtime 实测，我登记）

- **现象**：`Start-Process -PassThru` + `WaitForExit(ms)` 之后，即便 `HasExited = True`、`Refresh()` 后再读，`$p.ExitCode` 仍为**空串**（不是 `0`、也不是非 `0`）。本轮 `fprintf` 探针因此**空跑一次**才发现。
- **危险在哪（实测的转换规则）**：`[int]$null` = `0`、`[int]""` = `0`（本机 PS 5.1 实测）⇒ **一旦代码写成 `[int]$p.ExitCode` 或落盘后再 `[int]` 一次，空串就变成 0，即「成功」**。同时 `"" -ne 0` = `True`、`$null -eq 0` = `False` ⇒ 直接比较分支的行为又不一样，同一份数据两种写法得出相反结论。
- **对策**：用 `[System.Diagnostics.Process]::Start($psi)` 的实例对象读 `ExitCode`；不要用 `Start-Process -PassThru` 的返回值当退出码来源。
- **与坑 46 的关系**：同族（PS 管道/进程结果不可靠），但**症状不同** —— 坑 46 是「读到 0」，本条是「读不到，且强转后变成 0」，**后者更难发现**。

### 坑 68：**复数比对必须拆实部/虚部**，禁止直接 `%g` / `%.17g` 打复数（虚部被静默丢弃）（2026-12-09，numeric 实证、其草稿由我定号）

- **现象**：`fprintf('%.17g\n', z)` 对复数**只输出实部**，虚部静默丢弃；MATLAB R2026a 与 TL 都是这个行为 ⇒ 比对脚本写 `fprintf('%.17g', expr)` 时，**所有复数格退化为「只比实部」**，而报告逐行对齐、看起来完全正常。
- **本夜实证**：第一版 `probe_inv.m` 据此得出「`asin(2)` 两侧一致」；拆开实/虚部后真实情况是 `imag(acos(2))` MATLAB `+1.3169…` / TL `−1.3169…`（**符号相反**）—— **一整类分支符号差异被格式化吃掉**。
- **判据**：①凡复数结果**一格两打**：`real(x)` 与 `imag(x)` 分开、各 `%.17g`；②必须单值输出时先 `isreal(x)`，复数则显式拼 `re + im i`；③`NaN + NaN i` 与「实部 NaN」在 `%g` 下不可区分，只能靠分列；④`mat2str` 是**同类但不同位置**的陷阱（只给约 5 位有效数字），一个丢虚部、一个丢精度，**不可互相替代**。
- **同构纪律**：判据必须能抓住「只改格式化、没改值」——`-0` 要用 `1/x` 验符号位，复数要拆实/虚部验虚部；理由同构。

### 坑 69：PowerShell 函数内 `$var += …` 写的是**局部副本**，调用方的数组静默不变（2026-12-09，我踩）

- **现象**：在 `.ps1` 或脚本块里定义 `function RunCase { $all += "…" }`，函数外 `$all = @()` 后再调用，**函数内的追加全部丢失**，最终落盘文件只剩函数外写的那几行 —— **不报错、不警告**。
- **后果**：自测/汇总类脚本会产出「只有表头、没有用例结果」的文件，而它看起来像一次成功运行（与坑 65 同一类：**空结果与好结果同形**）。
- **对策**：用 `$script:all += …` 显式写脚本作用域，或让函数 `return` 值由调用方收集（`$all += RunCase …`）。本轮 `check_case_count.ps1` 自测第一次就是这么丢的，已改为 `$script:` 前缀后得到 5 例完整记录。

> **坑 68 补记（2026-12-09 04:47，numeric-core-lead 提供实证边角，我补入）**：本坑的害处**不止「分不清 `NaN + NaN i`」，还有更危险的一类 —— 静默丢掉虚部会把「有差异」判成「一致」**。证据就是本轮的方法失败本身：第一版探针用 `fprintf('%.17g', 复数表达式)`，`asin(2)` 的虚部 `±1.3169578969248166` 被整段吞掉，两侧打印串逐位相同 ⇒ **差点得出「两侧一致」的假结论**。这与 `mat2str` 丢精度**不同性质**：`mat2str` 让你看到"位数不够"的可疑输出，而丢虚部**伪造出一致**——**前者提示怀疑，后者消灭怀疑**。故三种害处并列登记：① 丢虚部（伪造一致，最危险）② `NaN+NaN i` 与实部 NaN 不可分（分类错误）③ `mat2str` 只给约 5 位（精度不足）。三者**不可互相替代**。

### 坑 70：约定迁移只改实现、没改调用方 —— `kaiserord` 的「4 边 → 过渡带」迁移把 `demos\signal_toolbox.m` 落在后面，两条 demo 断言自 2026-12-07 起持续红且无台账登记（2026-12-09 我发现）

- **现象**：`cargo test -p tl-commands` 全量跑，`--lib` 的 `demo_reports_have_expected_shape`（`src\lib.rs:474:13`）与 `--test engine_contract` 的 `all_demos_run_without_errors`（`tests\engine_contract.rs:433:17`）**panic 文本逐字相同**：`demo signal_toolbox failed: Some("band edges must lie between 0 and fs/2")`。
- **根因（可指行）**：`demos\signal_toolbox.m:50` 仍用**旧版 4 边 band-edge 写法** `kaiserord([0 0.2 0.3 1],[1 0],[0.01 0.001],2)`；`toolbox\signal\kaiserord.m`（mtime **2026-12-07 05:02**）已切到 R2026a **transition-edge** 约定：`:35` `fr(kp)=f(kp)/(fs/2)`、`:38` `if fr(kp)<0 || ~(fr(kp)<1)` ⇒ 末项 `fr=1` ⇒ `~(1<1)` 为真 ⇒ 抛 `signal:kaiserord:InvalidRange`。而 `demos\signal_toolbox.m` 的 mtime 是 **2026-10-17**（1,489 B / `AF0FB5C7E6B968B33671056C732F74614FD0500E2C24398EC83031C2C5BC0700`，从头到尾没动过）。
- **为什么不能靠「读注释/读文档」发现**：`2026-12-07-case-set-approved-edits.md:45` 当时就实测过「旧写法 `kaiserord([0 0.4 0.5 1],…)` → 报错 InvalidRange」，`:165` 还写过反向风险「若该 `.m` 被回退，8/8 会掉回去」——**迁移单验收覆盖了实现、覆盖了用例，就是没覆盖 demo**。
- **实测裁定（两侧都报错 ⇒ demo 错，实现没错）**：MATLAB R2026a 对 demo 输入同样 `STATUS=ERROR` / `signal:kaiserord:InvalidRange`；端点分离实测（全用 2 边以排除长度干扰）：`[0 0.5]`→**OK**(n=15)、`[0.5 1]`→ERR、`[0.2 1]`→ERR、`[0 1]`→ERR、`[0.2 0.5]`→OK(n=25) ⇒ **MATLAB 只拒 Nyquist（`f==fs/2`）、接受 `f==0`**，与 TL `:38` **逐点等价**。双向对拍（`%.17g` 全精度）输入 `kaiserord([0.2 0.3],[1 0],[0.01 0.001],2)`：两侧 `n=73`、`Wn=0.25`、`beta=5.6532600000000004`、`ftype=low` **四项逐位相同**。
- **判据 / 纪律**：①**约定迁移单必须附「调用方清单」**，`demos/`、`tests/`、`docs/` 里的示例一律算调用方，用全仓检索取，不靠记忆；②验收必须含**逐个调用方实跑**（本轮 10 个 demo 全量 `run`：9 个 `EXIT 0`，只有 `signal_toolbox` = `1`）；③**「demo 全绿」必须有全量 demo 退出码表支撑**，不许用「我改的那个函数用例全过」代替；④迁移前后凡涉入参约定变更，**旧写法在 MATLAB 侧也报错的，一律判「调用方错」而非「实现偏差」**——先测 MATLAB 再选边。
- **限定**：本条只说明 `demos\signal_toolbox.m:50` 与 `kaiserord.m` 约定不同步；**不主张** `kaiserord.m` 有缺陷（双向对拍四项逐位相同）。修复方向为改 demo（4 边 → 2 边）并同步 `:51` 打印，**由 L7 层执行**。

### 坑 71：行数统计的三种假差 —— 编码、尾换行、`Split`；「口径 A = `(Get-Content).Count`」作为定义本身不完备（2026-12-09，numeric-core-lead 发现编码项、我补尾换行项）

- **现象一（编码）**：同一文件（`0x0A` 计数 268、`CR` 0、末字节 `0x0A`），仅换 `-Encoding`：`Default`（PS 5.1 即 ANSI/GBK）→ **157**；`ASCII` → **268**；`UTF8` → **268**；`Unicode` → **1**。**假差 111 行。** 机制（GBK 宽松解码把行尾字节与 `0x0A` 并成双字节吞掉换行）属**推定、未逐字节验证，不当结论用**，本条只登记现象。
- **现象二（尾换行）**：`[string]::Split([char]10).Count` 在**文件以 `0x0A` 结尾**时恒 **+1**（实测 269 vs 真实 268）。这不是解码问题，但后果相同：**假差且方向固定**，所以特别容易被当成「系统性 +1」而放过去。
- **后果**：A/B 两种口径的差值会**全是假的**，而报告里两个数字并列看起来像互相校验过。与坑 65（空跑与全绿同形）同类：**度量本身坏掉，读数再整齐也没有信息量**。
- **判据（四条写死）**：①口径 A 必须显式 `-Encoding UTF8`；②口径 B 的 `+1` 必须绑「末字节非 `0x0A`」判定，**不许无条件 +1**；③**禁止**把 `Split(0x0A).Count` 当行数（尾换行 ⇒ 恒 +1 假差）；④自洽判定 `A@UTF8 == B == ReadAllLines` 三者相等才算通过，**不等时先查编码与尾换行，不许直接解读差值**（同「数值不一致先对齐口径」）。
- **复现（一条）**：

```powershell
$b=[IO.File]::ReadAllBytes($p); ($b | Where-Object { $_ -eq 10 }).Count; $b[-1];
foreach( in 'Default','ASCII','UTF8'){ (Get-Content -LiteralPath F:\软件开发\TensorLab\docs\kernel-notes.md -Encoding ).Count }
```

  实测输出：`268 / 10 / 157 / 268 / 268`。
- **附注**：platform-eng-lead 的台账**只用口径B**（`[IO.File]::ReadAllBytes()` 数 `0x0A`，末字节非 `0x0A` 再 +1），**不经过 `Get-Content`**，故不受现象一影响；现象二也不适用（不用 `Split`）。本条是为让**别人**引我的 LF/口径B 时能对齐、以及防止再用口径A 产出假差。

### 坑 72：门禁覆盖缺口 —— 「跑过的都绿」被当成「全绿」（2026-12-09 定位）

- **现象**：台账长期只记「已跑 target 的红」。`tl-commands` 全量（7 个 test bin）直到 **2026-12-09 04:34:05** 才第一次被执行；此前 12-08 那轮只跑了 `--test adversarial`（`test_adversarial.log` / `test_adversarial_fix4.log` 里**只有** `Running tests\adversarial.rs`）与 `-p tl-kernel`（**另一个 crate**）。因此 `tl-commands --lib` 与 `--test engine_contract` 的两条红**从未进入执行范围**，台账如实记录却必然漏掉。
- **量化（`cargo metadata --no-deps --format-version 1`，1.57 s、零编译）**：14 个本地包 / 43 个 target / **42 个 `test=true`**（`tl-kernel` 19、`tl-commands` 6、`tl-desktop` 3、`tl-cli` 2、`tl-mcp-server` 2、`xtask` 2、其余 8 包各 1）。对 `docs\` 下 430 个日志扫 `Running …` 行（18 个含 `Running`）：**13 个有执行痕迹 / 29 个无**。
- **限定（必须照写）**：**「无留存证据」≠「从未执行」**。准确表述是「`docs\` 现存 430 个日志里找不到这 29 个 target 的痕迹」；现行仓库无完整历史执行台账，**不得写成「29 个从未跑过」**。
- **判据（`COVERAGE_INCOMPLETE`，无歧义、可自动化、不依赖历史日志）**：`cargo metadata --no-deps` 取**声明集**（42 个 `test=true`）→ 扫**本次门禁日志**的 `Running …` 行取**实跑集** → **声明集 − 实跑集 ≠ ∅ ⇒ exit 1** 并列出缺失 target。只判「本次门禁是否覆盖本次声明的全部 target」，可重复、无歧义。
- **两条附律**：①**禁止**用定向单测结论代表 target/crate 结论（`--test adversarial <名字>` 的绿只覆盖该名字）；②`-p <crate>` 的结论**不得**写成「全仓绿」。
- **为什么不用 `cargo test --workspace --no-run --message-format=json` 取代 `cargo metadata`**：`--no-run` = **编译但不运行**，仍要吃 build 锁、仍要付代价（参照坑 66：单个 `-p runmat-runtime` test 目标 51.4 min 未完成）。要「先出差集数字」用 `cargo metadata`；要与编译器实际产物核对，**另开窗口**。

### 坑 73：`Start-Process -ArgumentList` 在空格处截断参数 —— 子进程「零输出 + exit 0」被误读为「被测对象没有输出」（2026-12-09 我踩，独立复跑 MATLAB 探针时）

- **现象**：调 MATLAB 跑探针，两种写法结果完全不同：
  - `Start-Process -FilePath $ml -ArgumentList @('-batch', "cd('F:\软件开发\TensorLab'); run('docs\review\...\KAISER_ML_TRUTH.m'); exit") -NoNewWindow -Wait -PassThru -RedirectStandardOutput $o` ⇒ **`EXIT=0` / stdout 0 B / stderr 0 B / `ELAPSED=10.13 s`**。
  - 改为 `-ArgumentList @('-batch', 'PEL_recheck_kaiser_ml_truth') -WorkingDirectory $raw`（**传无空格脚本名**）⇒ **stdout 383 B**，探针 7 行结果全出。
- **机制**：`Start-Process -ArgumentList` 把数组元素**用空格拼成一条命令行且不加引号**。含空格的元素被拆成多个 token，子进程只拿到第一段（本例 `cd('F:\软件开发\TensorLab');`），其余变成额外 argv 并被忽略；MATLAB 执行完第一句正常退出 ⇒ **退出码 0**。`ELAPSED=10.13 s` 证明**进程真的启动了**，不是没跑起来。
- **后果**：这是坑 65 / 坑 69 的同一族 —— **「空结果」与「好结果」同形**。`exit 0 + 零输出` 最容易被解释成「探针本身不打印」或「被测对象无输出」，而真相是**打印语句根本没被执行到**。若据此下结论，会得出与事实相反的方向。
- **判据（写死）**：①`Start-Process` 传含空格/分号/引号的表达式时，必须自行整体加转义引号，**或改传「无空格脚本名 + `-WorkingDirectory`」**；②凡出现「零输出且 exit 0」，**先用一个已知必打印的最小样例自证调用链**再谈被测对象（本例用 `-batch disp(42)`，实测 stdout **10 B**，内容 `    42`）；③本环境下 `& $ml -batch $str 1> f 2> f`（调用运算符）**未真正启动**：`$LASTEXITCODE` 为空、`ELAPSED=0.06 s`，**不可作证据**（与坑 67「`$p.ExitCode` 可能是空串」同型）；④本环境 `cmd /c '""D:\...\MATLAB.exe" -batch "disp(42)" > ..."'` 报 `'""D:\Program' 不是内部或外部命令`，也**不可靠**。
- **连带效力**：凡别人给的「复现命令行」含空格与分号的，**用 `Start-Process -ArgumentList` 原样照抄不可复现**。这不是对方造假，而是采集体与报告体的形态不同；**复核者必须先把命令行翻译成本环境可执行形态，再判定「复现失败」**。

```powershell
# 正解：脚本名无空格 + 指定工作目录
$p=Start-Process -FilePath 'D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe' `
   -ArgumentList @('-batch','my_probe') -WorkingDirectory $probeDir `
   -NoNewWindow -Wait -PassThru -RedirectStandardOutput $out -RedirectStandardError $err
# 自证调用链：应得到 10 B 的 "    42"
Start-Process -FilePath '...\MATLAB.exe' -ArgumentList @('-batch','disp(42)') `
   -NoNewWindow -Wait -RedirectStandardOutput $tmp
```

### 坑 74：采集子进程 stdout 时未锁定输出编码 —— 同一条命令产出两个「合法」三元组，字节数与 sha256 都不同（2026-12-09 我踩，采 `cargo fmt --all --check` 时）

- **现象**：同一条 `cargo fmt --all --check`（`EXIT=1` 不变），两次采集得到：
  - 首采（`[Console]::OutputEncoding` 仍为 PS 5.1 默认 GBK/936，`$o = & $cargo fmt --all --check 2>&1 | Out-String`）⇒ 落盘 **17,687 B / `0DE9DE81F194C9EB63D84DADBC854869FBFDADD7406B60FBC3A16BE5ECD4FC3E`**，中文注释整段乱码（如 `杞�浠跺紑鍙慭TensorLab`）。
  - 重采（先显式 `[Console]::OutputEncoding=[Text.UTF8Encoding]::new($false)`）⇒ **16,932 B / `1439A14B18F716E0945157C585CE0817411F16D0C2FC2B37C517F8EF62EEC8FF`**，中文正常。
- **机制**：PowerShell 用 `[Console]::OutputEncoding` **解码**子进程写出的字节流；子进程（cargo/rustfmt）实际写的是 UTF-8，被按 GBK 宽松解码后既乱码、**长度也变**（GBK 把多字节序列并成单字符，17,687 ≠ 16,932）。这不是「显示问题」，**落盘内容本身已不可复原**。
- **后果**：①同一条命令存在**两个都「合法」的三元组**，按错的那份去复核必然 `sha256` 不符，看起来像「文件被改过」；②乱码会让「**注释不是行为证明**」这类判据失效 —— 原文读不出来，无法判断注释到底写了什么；③与坑 71 同根（编码未锁），但**量级不同**：坑 71 只改**行数**，本条连**字节数与 sha256** 都变。
- **与坑 71 的关系（Leader 05:32 要求先核对是否同一机理，核对结论：不同层，故单开）**：坑 71 的机理是「**读文件**时 `Get-Content -Encoding` 未指定」，解法是给同一个 cmdlet 加 `-Encoding UTF8`；本条的机理是「**捕获子进程管道**」，PowerShell 在 `& exe | Out-String` 这条路径上**没有**可传编码的参数，只能通过全局 `[Console]::OutputEncoding` 控制，且它影响的是**解码器**而非子进程输出侧。两者同根（编码未锁）但**层不同**（文件读取 vs 进程管道）、**可修手段不同**（参数 vs 全局状态）、**破坏面不同**（坑 71 只改行数；本条连字节数与 sha256 都变）。故按 Leader 口径单开，并互引坑 71。
- **判据（写死）**：①采集任何外部命令输出前，**显式设 `[Console]::OutputEncoding` 为 UTF-8(no BOM)**，并在证据文件头注明捕获编码；②三元组必须与「捕获编码」绑定登记；③同一命令出现两个三元组时，**先判编码、再判内容**（同坑 71 第 4 条「先对齐口径，不先解读差值」）；④已作废的三元组要在报告里**显式标注作废**并保留，**不许只留新的** —— 否则别人按旧值复核会得出「文件被篡改」的错误结论。

```powershell
$old=[Console]::OutputEncoding
[Console]::OutputEncoding=[Text.UTF8Encoding]::new($false)   # 必须在采集前
$o = & $cargo fmt --all --check 2>&1 | Out-String
[Console]::OutputEncoding=$old
[IO.File]::WriteAllLines($out,$lines,(New-Object Text.UTF8Encoding($false)))
```

### 坑 75：「被拒」不等于「语法不接受」—— 值约束错误与语法错误共用「报错」这个外观，必须按错误 ID 分类（2026-12-09 我踩，差点把定性定反）

- **现象（同一条语句，只换信号长度，结论相反）**：R2026a `stft(sig,32)`
  - 信号 64 点 ⇒ **ERR `signal:stft:InvalidWindowLength`**，文案「输入信号长度必须大于或等于窗口长度 128」。
  - 信号 256 点 ⇒ **OK**，`sizeS=[128 5]`。
- **为什么会定反**：只看第一格，会得出「MATLAB 的 `stft` **完全不收**位置式值参数」；真结论是「位置式**容量 = 信号 + 1 个值**」。两个定性**完全相反**，而差别只有一个：信号长度是否 ≥ 默认窗长。
- **机制**：同一函数族里，`InvalidWindowLength`（**值约束**）、`TooManyValueOnlyInputs`（**容量/语法**）、`InputParser:UnmatchedParameter`（**名字不存在**）、`expectedNonempty`（**空值**）—— 四类问题**都以「报错」这个外观出现**，且文案大量重叠（「输入信号长度必须…」读起来像在说「你不能这样调」）。
- **判据（写死）**：①见到「被拒」先取 **`e.identifier`**，按 ID 分四类：值约束 / 容量语法 / 名字不存在 / 空值；②**值约束类错误一律不能推语法结论**；③要证明「语法不接受」，必须**先消除值干扰**（本例把信号加长到 > 默认窗长）再看是否仍拒；④**对照格必须成对给出**（64 点 vs 256 点），单格不足以下结论；⑤错误**文案**只作提示，**判据用 ID**。
- **关联**：坑 65（空跑与全绿同形）是「**结果**」层面同形；本条是「**失败原因**」层面同形。坑 70 的「先测 MATLAB 再选边」是同一纪律的上游。本条由 `stft` 实例提出，但**适用于所有「报错即判定」的场景**，不止 MATLAB。

### 坑 76：R2026a `stft` 的 `FFTLength` 值约束（`>= WindowLength`，默认窗长 128）—— 与「位置式容量上限」是两件事，不可合并

- **事实（实测）**：
  - `stft(sig256, 32, 'OverlapLength', 8, 'FFTLength', 32)` ⇒ **ERR `MATLAB:stft:notGreaterEqual`**，「FFTLength 应为具有值 >= 128 的标量」（此处未给 `Window`，默认窗长 128）。
  - `stft(sig64, Window=hann(32), OverlapLength=8, FFTLength=32)` ⇒ **OK**，`sizeS=[32 2]`，`numelF=32`（显式给了 `Window`，窗长 32，故 `FFTLength=32` 合法）。
  - ⇒ 约束是 **`FFTLength >= WindowLength`**；未显式给 `Window` 时 `WindowLength` 默认 **128**。
- **为什么单列**：它与「位置式容量 = 信号 + 1 个值」**互不派生**。容量说的是**能塞几个实参**；本条说的是**某个 name-value 的取值下限**。并进容量那条会让人以为「参数名对了就能随便给值」，正是坑 75 要防的误推。
- **附：R2026a `stft` 参数名存在性（逐格实测，用 `stft(sig, name, [])` 探，按错误 ID 判）**：`Window` → `MATLAB:stft:expectedNonempty`（**名在**，空值不容）；`OverlapLength` / `FFTLength` / `FrequencyRange` → `signal:stft:InvalidWindowLength`（**名在**）；**`SampleRate` → `MATLAB:InputParser:UnmatchedParameter`（名不存在）** —— 采样率只能走位置式第 2 参。
- **连带效力**：别人报「`UnmatchedParameter`」时，**先查是不是用了不存在的名字**，别先怀疑值。toolbox-lead 报的 `stft` 参数局限即由此而来（用了 `SampleRate`）。

### 坑 77：收据里出现「`before == after`」这种自洽性反常 ⇒ 先当缺陷查，别当「没变化所以正常」；真正的救兵通常来自**另一张表**（2026-12-09，runtime-lead 踩，Leader 定级为可触发信号）

- **事实**：`apply_patch.ps1` 在 `-WhatIf` 模式下不写盘，却用 `Get-FileHash -LiteralPath $p` 取哈希并命名为 `sha_after`；`bytes` 也直接打印 `beforeBytes`。于是干跑收据长得像这样：`bytes 36990 -> 36990  sha_after=E396CD21…`——**值本身没错（它就是改前值），错在标签**。
- **为什么比「值错」更危险**：它看起来是一份**完整收据**（有 before、有 after、有 sha），只有注意到 `before == after` 这一处反常才发现不对。**「值对、名错」的通关能力比「值错」弱得多**，因为没人会去核对一个「看起来正常」的字段。
- **可触发信号（本条的唯一价值）**：**任何收据里出现「改前 == 改后」（字节相等、个数字段相等、前后计数相同）时，先停下当缺陷查，不要解释成「本来就没变化」。**
- **但单表自洽只是必要条件，不是充分条件——救兵在另一张表**：
  - 本例：「树未动」的真凭据不是那张 `-WhatIf` 的 bytes/sha 列（被误标），而是**另一张表**里的 `debug_sites_left` 合计 7（正则独立计数）；
  - numeric 的 `leaf==stem` 谓词被 `g5g\foo.m`（另一张表）证伪；
  - runtime 的「改 name-value」被 platform 的同基座实测（另一张表）推翻。
  - ⇒ **判据纪律**：**不要用同一张表里的两列互相印证**；要交叉验证，必须换表（换一个独立计数、换一个基座、换一个采集路径）。
- **衍生教训**：`-WhatIf` 类干跑无法预测「多站点顺序叠加」的终值（第二站点仍从原文计算）——**这不是 bug，是干跑的本质**，多站点补丁的期望终值只能取「副本树真跑」的结果。
- **修复**：`-WhatIf` 下改用同一 encoder 对**内存中改后文本**算 sha（标 `(WhatIf: predicted)`），bytes 改用 `GetByteCount($after)`；并在收据里区分「predicted」与「measured」两个词，不得混用。


### 坑 78：对含中文的文件做「区间/位置」运算，必须写明单位是**字节**还是**码元**——`PREFIX_IDENTICAL` 这类守护必须按字节（2026-12-09，toolbox-lead 踩中、Leader 06:13 定级入册，platform 收编书写）

- **事实**：同一份含中文文件，**1 个中文字符 = 3 字节（UTF-8）**，但 JS 的 `string.length` / `slice` / `indexOf` 走 **UTF-16 码元**，`Buffer.subarray` / `Buffer.indexOf` 走**字节**。**同一份文件、同一种"前 N"，两种单位会切在两处完全不同的位置。**
- **实测量化（`docs\ERRATA.md` 06:11 追加后快照，仅作样例；这些值随追加而变，勿引用）**：`bytes=12,432` / `chars(UTF-16 码元)=7,169` / 差 5,263；同一 mustAppear 句 `string.indexOf` **= 6,111**（码元）而 `Buffer.indexOf` **= 10,152**（字节），两法差 **4,041**。
- **更阴的两类后果（这才是本条要防的）**：
  - **静默假阴性**：`s.slice(9993)` 在码元数不足 9,993 时**越界不报错，返回空串** ⇒ 「没找到」被读成「内容缺失」；
  - **凑巧命中的假阳性**：错位区间恰好切到一段相似文本 ⇒ 「找到了」被当成「兑现了」。两者**都不报错**，与坑 65「空结果与好结果同形」同族。
- **它已经骗过一次人（不是假想）**：toolbox-lead 首次自检 `mustAppear_in_added_part` 得 `false`，一度判定「mustAppear 未兑现」；实为**按码元切了字节区间**。改 `Buffer.subarray(9993)` 后立即 `true`。
- **判据（可直接复用）**：凡「前缀 / 区间 / 偏移 / 前 N 个」类守护，一律 `fs.readFileSync` 后走 **`Buffer.subarray(N)` + `crypto` 算 sha**；**不要**对 `toString()` 之后的字符串做区间运算。**单位不写明的"前 N 个字符"在含中文文件上不可判。**
- **对本仓库的连带效力**：`PREFIX_IDENTICAL`（kernel-notes / gaps / ERRATA 的纯追加守护）必须按**字节**切；按码元切会同时产生假阴性与假阳性，且**都不会报错**。凡收据里出现 `prefix=` 值，须同时标「单位=bytes」。
- **与 R2 的关系（toolbox 提示，我采纳为推论）**：R2 说「度量信息不写在被度量对象内部」；本条补一句 —— **凡位置类断言（前缀 N 字节、偏移、区间）都必须显式写明单位，否则该断言不可复核**。两条合起来才使"可复算"成立。

### 坑 79：「写入前 + 写入后各验一次」——只验追加后仍留缺口；并附「被另一张表推翻 ≠ 被另一个人的结论推翻」（本坑为坑 77／78 的补强，按 R1 **随追加携带**，不回写原条目；Leader 06:19 批准）

#### A. 为什么只写「追加后校验」不够

- **缺口形态①（自欺）**：把「当前文件」当成旧全文去算基线，则 `prefix sha == 基线 sha` **恒真**——无论中间被人改过多少次，它都通过。这类"通过"证明的只是"我拿自己跟自己比"。
- **缺口形态②（误报）**：把几天前记在脑子/文档里的 sha 常量当基线，若其间有**他人合法的追加**，比对必然不等 ⇒ 会被误判成「有人改写已有条目」，把守门人变成狼来了。
- **⇒ 判据（本条正文）**：验证必须分两次、且基线必须**当次现采**：
  1. **写入前**：读取**即将成为旧全文**的字节，**立即**算 sha 并记为本次基线（不引用任何记忆里的常量）；
  2. **写入后**：对**前 N 字节**（N = 第 1 步的字节数）重算 sha，与**第 1 步刚算出的基线**比对；
  3. **两次都按字节**（`byte[]` / `Buffer.subarray`），不碰 `toString()` 区间（见坑 78）。
- **可逆性证明（追加类的最小充分条件）**：`新全文` 必须以 `旧全文` 为**逐字节前缀**、且长度差 == 追加字节数，即 `new.StartsWith(old) == true` 且 `new.Length - old.Length == added`。**满足这两条，「唯一差异就是追加段」才成立**；只报 `PREFIX_IDENTICAL=true` 而不报长度差，仍可能是"前缀相同但中间被替换"（同长异内容在只查前缀时不暴露的，正是"前缀+长度差"要一起查的原因）。
- **实例（坑 78 落地，三个数都在同一脚本内当场采）**：写入前 `159,997 B / 931C3F56…E1B0`（现采）⇒ 写入后 `162,430 B / EF81C10E…935C`，前 `159,997 B` 的 sha 仍 == `931C3F56…E1B0`，`+2,433 B`，`StartsWith` 为真。

#### B. 「被另一张表推翻」≠「被另一个人的结论推翻」

- **两类援引的等级不同，不可互替**：
  - **（前者，可留）另一张表 / 另一条独立采集路径**：独立计数、另一个基座、另一套采集脚本、同基座真跑 —— 它能**否证**单表自洽，属真交叉验证；
  - **（后者，须降级）另一个人的结论/说法**：本质仍是**当事人自述**，只是换了个当事人。引用它必须写明「他人自述，未复核」，**不得当作交叉验证**。
- **为什么必须切开**：坑 77 的核心是「救兵来自另一张表」。若允许「某人说不行」充当那张表，坑 77 就退化成「引别人结论即可交叉验证」的许可，**自己把自己废掉**。
- **⇒ 落地纪律**：凡在收据/条目里援引他人结论，一律加标注「**自报级（未复核）**」；只有当我**用独立手段复跑过**，才可升级为「platform 复核」。

#### C. 与 R1 的关系（本条为何不写进坑 77 正文）

- Leader 06:19 的原话是「并入坑 77 附注」。**按 R1（不得以补说明为由回写原条目），可执行形态只能是"下一次追加携带"** ⇒ 落地为本坑 79，并在标题与本节互引坑 77／78。
- **这不减损效力**：条目内容一致、编号在其后、互引双向，读者按「坑 77 → 坑 79」能连起来；反之若回写坑 77，则「纯追加」这条守护从此失效——**为了补一条纪律而破掉纪律本身**，是更差的交换。

### 坑 80：「前缀相等 + 长度差」这一对是**单位错的天然探测器**——单报 `PREFIX_IDENTICAL` 会静默通过（本坑为坑 78／79 的度量口径补强，按 R1 随追加携带，不回写原条目；Leader 06:25 指令落地）

- **三条分工，别互相替代**：
  - **坑 78**：检索 / 切片 / 区间必须按**字节**（`Buffer.subarray`，不碰 `toString()`）；
  - **坑 79**：写入前 + 写入后各验一次、基线**当次现采**、且追加类要同时满足 `StartsWith(old)==true` **且** `长度差 == 追加字节数`；
  - **本坑 80**：把上面那个「长度差」**单独立成一条判据**——因为它是**唯一能自动暴露单位错的字段**。
- **为什么单靠 `PREFIX_IDENTICAL` 不够**：前缀哈希只回答「前 N 个单位的字节串是否一致」。若 N 是按**码元**取的（如 JS `string.slice`），越界时会**返回空串且不报错**，对空串算出的哈希往往被当成"没内容"绕过；若恰好落在合法边界，则比的是**错位的字节段**。**两种情形下 `PREFIX_IDENTICAL=true` 都可能出现，而文件其实已被切错。**
- **长度差为什么能救**：`长度差`（本次追加字节数）与 `N` 必须**同一单位**。若 N 按码元、长度差按字节，两数**必然对不上**（差 3 倍量级），一比即露馅；若两者都按字节则一致。⇒ **这一对构成内在的交叉检查，不依赖外部真值。**
- **本仓实测的量级（`ERRATA.md` 06:11 快照，仅作样例、勿引用）**：`bytes=12,432` vs `chars(UTF-16 码元)=7,169`（差 5,263）；同一句 `string.indexOf=6,111` vs `Buffer.indexOf=10,152`（差 4,041）。**同文件两单位相差数千——足以让"我算对了"的自信成立而实际全错。**
- **⇒ 报数口径（判决句，逐字照用）**：`N 与长度差均按字节；报数须注明「按字节」。本句挡的是单位错——同一文件 bytes 与 UTF-16 码元差 3 倍量级，N 按码元取、长度差按字节算时两者对不上才会露馅；只报 PREFIX_IDENTICAL 时切错单位会静默通过（越界 slice 返回空串且不报错）。`
- **收据模板（今后此类校验一律三值并列）**：`PRE_BYTES` / `POST_BYTES` / `ADDED = POST_BYTES - PRE_BYTES`，加 `PREFIX_SHA` 与 `StartsWith`，**每项后缀标注「bytes」**；缺 `ADDED` 的收据按不完整处理。

### 坑 81：PS 5.1 按 ANSI 读无 BOM 的 `.ps1` 中文字面量 ⇒ 路径在**文件读取阶段**就坏了（不是显示问题）；对策：脚本内一律 ASCII + `$PSScriptRoot` + `Join-Path`（2026-12-09，runtime-lead 实测，Leader 06:52 指令入册，platform 持笔）

**现象原文（照录，含乱码本身，勿"修正"成可读路径）**：

```text
使用"1"个参数调用"ReadAllLines"时发生异常:"未能找到路径"F:\杞�浠跺紑鍙慭TensorLab\docs\review\2026-12-09-debug-leak-siblings\apply_patch.ps1"的一部分。"
```

- **机制**：PS 5.1 **按 ANSI（本机即 GBK）读取无 BOM 的 `.ps1` 里的中文字面量**。脚本以 **UTF-8 无 BOM** 落盘时，中文字符串退化为乱码字节 ⇒ 由它拼出的路径失效。
- **关键区分（本条要防的最大误读）**：这**与「控制台显示乱码」不是同一件事**——那是输出/编码显示层；**这里是文件读取阶段就坏了**，而且 **`$PSScriptRoot` 本身是对的**（坏的只是脚本里写死的中文片段）。把两者混为一谈，会让人去改控制台代码页，改完照错。
- **复现条件（最小三条，缺一不成立）**：① 脚本含**中文字面量**；② 该脚本以 **UTF-8 无 BOM** 保存；③ 在 **PS 5.1** 下用 `-File` 或 `& script.ps1` 运行。
- **对策（已验证）**：脚本内**一律 ASCII**；路径用 **`$PSScriptRoot` + `Join-Path` 相对定位**；外部路径（含中文目录）**走命令行参数**传入，脚本内不出现中文字面量。已知跑通的实例：`check_anchor_tokens.ps1`（**1,003 B**）。
- **未验证项（如实标注，不写推断）**：**未测**「给脚本加 BOM 能否修」；**未测**「PS 7 下行为是否不同」。⇒ 本条只登记**现象与已验证对策**，两种常见"想当然"（加 BOM、换 PS7）**均未取得实证**，不得当结论转述。
- **连带教训（与坑 78/80 同族）**：报错文本里的路径若出现乱码，**先判"这串字节是从哪一步开始坏的"**，而不是先怀疑路径不存在；本例报错说"未能找到路径"，实际文件在，坏的是**拼路径用的那段字面量**。

### 坑 82：BOM-less UTF-8 `.ps1` 里的中文**匹配串**被 GBK 解码吞坏 ⇒ 逆替换/检索命中 0，revert 在文件完好时「假失败」（2026-12-10 08:0x 实测，runtime-lead；与 Leader 07:10 坑**同源**，同一根因一日内两人各踩一次 ⇒ 入册）

- **编号说明**：顺延自 81（本条为末条）。坑 81 由 platform 持笔；本条按 Leader 08:03 指令由 runtime-lead 追加，**不回写坑 81 正文**（按 R1 随追加携带）。若 platform 侧已另占 82，请改挂序号，正文不动。
- **症状（照录本次实况）**：对 `MECHANISM-COST.md` 做 6 处逆替换，脚本报 `P1..P6 hits=0` ⇒ revert 件与目标 sha 不符，看似「文件已被改坏」；而**同一进程**内另一条通道（`[IO.File]::ReadAllText(..., UTF8)` + `[regex]::Matches`）对同一批字符串 **hits 全为 1**。⇒ 文件没坏，坏的是**脚本里的匹配串**。
- **触发条件（三条缺一不成立，加一条才露馅）**：① `.ps1` 内含**非 ASCII 字面量**（匹配串／注释／路径都算）；② 该脚本存为 **UTF-8 无 BOM**；③ 以 `powershell -NoProfile -ExecutionPolicy Bypass -File` 运行；④ 用该字面量去比**已按 UTF-8 正确读入的文本**——若只拿它自己跟自己比，两边同错同错，仍会「成功」，这是本条最易漏判的边界。
- **机制（与坑 44／48／81 同族、失效点不同）**：44 坏在控制台回显、48 坏在首位数字被吞、81 坏在**拼路径**（读取阶段）；本条坏在**字面量进比较器**，被静默比成 0 命中 ⇒ 产出**假阴性**而不是报错。**假阴性比报错危险**：报错会逼你查，假阴性会让你直接下「文件里没有这段／替换没生效」的结论。
- **处置（已验证）**：① 生成脚本时显式写 BOM：`[IO.File]::WriteAllText($p, $text, [Text.UTF8Encoding]::new($true))`，再 `-File` 运行；② 取值与检索一律 `[IO.File]::ReadAllText($path, [Text.UTF8Encoding]::new($false))` + .NET 正则（`[regex]::Escape` / `[StringComparison]::Ordinal`），**控制台只回 ASCII 计数与 sha**；③ 出现命中 0 时，**先查脚本编码，再怀疑文件内容**。
- **一行复现（实测输出照录）**：

```powershell
$t='$s=''甲乙''; "len=" + $s.Length'; $d="$env:TEMP\k82"; New-Item -Force -ItemType Directory $d | Out-Null
[IO.File]::WriteAllText("$d\nobom.ps1",$t,[Text.UTF8Encoding]::new($false)); [IO.File]::WriteAllText("$d\bom.ps1",$t,[Text.UTF8Encoding]::new($true))
powershell -NoProfile -ExecutionPolicy Bypass -File "$d\nobom.ps1"; powershell -NoProfile -ExecutionPolicy Bypass -File "$d\bom.ps1"
```

实测：**无 BOM → `len=3`**；**有 BOM → `len=2`**（`甲乙` 码位 30002 / 20057）。同一份源码、同一条命令，只差 BOM。
- **与 Leader 07:10 坑的同源关系（逐条对齐）**：Leader 以 `Select-String -SimpleMatch` 查 `用户裁决`／`Leader 调度决定` **全返 0**，差点据此判「标签不在场」。**同一根因的两个出口**：他那条坏在**管道读取／控制台**侧，本条坏在**脚本字面量**侧；共同表征都是「中文串匹配返 0」。⇒ 统一处置：**中文检索取 0 结果时，必须先证明该通道能取到一个已知为真的串（阳性对照），再谈"不存在"**。（此条若升为元规矩，须走 `META-RULES.md` 并由 Leader 批；本条只登记现象与处置，不擅自立规矩。）
- **顺带结掉坑 81 的一条未验证项**：坑 81 写「**未测**：给脚本加 BOM 能否修」——本条给出**实证：可以修**（加 BOM 后同一脚本字面量解码正确）。同一坑 81 的另一条未验项（PS 7 行为）**仍未测量**，不在本条范围内。
- **纪律侧配对（2026-12-10 08:0x 补记）**：上面那句「若升为元规矩，须走 `META-RULES.md` 并由 Leader 批」**已落地** —— `META-RULES.md` 已立 **R13**「中文检索取 0 时，先给阳性对照，再谈『不存在』」。**坑 82 = 环境事实，R13 = 执行纪律**；两者并存、互不替代、互不重复。本行为 R1 随追加携带，**不回写坑 82 正文**。

### 坑 83：`C:` 写满时「消息发出去了、对方没收到」，且失败信息里没有「磁盘」二字（2026-12-10 08:05–08:12 实测，platform-eng；与 `META-RULES.md` R14 配套）

- **症状**：`send_message` 连续 **5 次**失败（含一条 20 字短消息），`write_file` 返回 `[Errno 28] No space left on device`。**发送方完全看不到「磁盘」相关字样**，第一反应只能是「通道坏了／对方忙／消息总线故障」—— 与「对方确实没收到」在现象上不可分。leader 侧那 7 分钟确实一片空白，只收到别人的一条。
- **触发**：`C:` 的 `FreeSpace = 0`（`Win32_LogicalDisk` 实测 FreeMB = 0）。**项目盘在 `F:`（536 GB 空闲）完全正常** —— 所以「项目文件都写得好好的」恰恰是最大的误导：交付件写 F 盘成功、回执写 C 盘失败，两件事同时成立。
- **处置（三条，均实测有效）**：
  1. **移动不删除** —— 把 `~/.jiuwenswarm/.trace/` 下历史遥测 jsonl 移到其它盘，逐件 `size_equal=True` + `mtime_preserved=True`，并落 `RESTORE.md`（原路径 / bytes / mtime / 搬回命令）。**必须写复原件**：搬走后那几天 trace 在目录扫描中不可见，不写就等于把「不可回溯」留在暗处。
  2. **判据看落盘目标的实际所在盘** —— 不能一律按项目盘判断；「F 盘能写」不能推出「C 盘能写」。
  3. **阈值门**：`C:` free < 2 GB 禁止启动构建／对拍／大批量落盘（见 `META-RULES.md` **R14**）。
- **复现**：`Get-WmiObject Win32_LogicalDisk | Select-Object DeviceID,FreeSpace`（或 `Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'"`）看 `C:` 的 `FreeSpace`；为 0 或极小即可复现「写入是否成功取决于目标盘」这一现象。
- **为什么必须写下来**：下次谁遇到「消息发出去了、对方没收到」，第一反应是查网络或查对方状态，**不会想到磁盘**。这条坑只有写下来才救得了下一个人。
- **本坑不做什么**：不改 `config.yaml`（`traces_dir` 迁盘方案待用户批）；不动 `%TEMP%`（系统／构建临时区，可能有活动句柄）；不动宿主 `electron*.log`。
- **与坑 82 的区别**：坑 82 是「中文匹配串破了 ⇒ 假阴性」，坏在**手段**；本坑是「写盘失败 ⇒ 假失败」，坏在**介质**。两者共同点只有一条：**失败信息都不会告诉你真正的原因**。

### 坑 84：PS 5.1 **回写**破坏正文 —— `Get-Content -Raw` 默认按 ANSI/GBK 解码，`Set-Content -Encoding UTF8` 再把坏串写回并加 BOM ⇒ 中文变 `锛?`（2026-12-10 18:5x–19:0x 实测，numeric-core-lead；与坑 82／83 同母题，第三个面）

- **编号说明**：顺延自 83（本条为末条）。按 Leader 19:06 指令由 numeric-core-lead 持笔，**不回写 82／83 正文**（按 R1 随追加携带）。若他处已另占 84，请改挂序号，正文不动。

- **症状**：只改一处笔误（把 `27DA4203D…` 改成 `27DA4203…074D`），用 `(Get-Content -Raw) -replace … | Set-Content -Encoding UTF8` 回写。命令**全部成功返回、无任何报错**；但文件从 7,997 B 变成 9,949 B，中文整段变成 `鏈�鏂囦笉鍚�浠讳綍…` 这类 `锛?`/`鏈?` 串，首 3 字节变成 `EF BB BF`。**若只看命令退出码就交付，交出去的是一份已被破坏的文件**——这比「改错一个字」严重一个量级；本次是靠 `read_file` 回读时看见乱码才当场发现。
- **触发**：**无 BOM 的 UTF-8 文件** + **Windows PowerShell 5.1**（`Get-Content` 不带 `-Encoding` 时按系统 ANSI 代码页＝GBK 解码）+ `Set-Content -Encoding UTF8`（PS 5.1 的 `UTF8` 会写 BOM）。三个条件同时成立即坏；只读不回写不会坏（显示层看不出来，坏在**写回**这一步）。
- **处置（三条，均本次实测有效）**：
  1. **改自己写的文档（`*.md`）只用 `edit_file` / `write_file`，不用 `Set-Content` 回写**——这是本条要立的纪律条目。
  2. 必须用 PS 回写时：读用 `[IO.File]::ReadAllText($p,[Text.Encoding]::UTF8)`，写用 `[IO.File]::WriteAllText($p,$s,(New-Object Text.UTF8Encoding($false)))`——显式两端都指定 UTF-8 且不带 BOM。
  3. **回写后立刻回读三校验**：`head3 != EFBBBF`、`口径A == 口径B`、中文关键字命中（且**配阳性对照**，按 R13）。
- **一行复现（可独立跑，2026-12-10 19:08 本机复跑输出即下文）**：

  ```powershell
  $p="$env:TEMP\t84.md"; [IO.File]::WriteAllText($p,"中文测试`n",(New-Object Text.UTF8Encoding($false))); (Get-Content -LiteralPath $p -Raw)+"x" | Set-Content -LiteralPath $p -Encoding UTF8; ([IO.File]::ReadAllBytes($p)[0..2] | ForEach-Object { '{0:X2}' -f $_ }) -join ' '; [IO.File]::ReadAllText($p,[Text.Encoding]::UTF8)
  ```

  实测输出：`EF BB BF` 与 `涓�鏂囨祴璇��`（原文 `中文测试`）。**无需项目文件、无需任何前置状态**，一条命令就能看见「命令成功、内容已毁」。
- **与坑 82／83 的分工（同一母题三个面，互不替代）**：
  - 坑 **82** 坏在**匹配侧**：中文**匹配串**被 GBK 解码吞坏 ⇒ 检索/逆替换命中 0 ⇒ **假阴性**（读错）。
  - 坑 **83** 坏在**介质侧**：盘满 ⇒ 写盘失败 ⇒ **假失败**（写不进）。
  - 坑 **84** 坏在**回写侧**：读进来就已经坏了，再写出去 ⇒ **内容被破坏**（写坏了）。
  - 三者共同点只有一条：**命令退出码正常，错误只存在于文件或结果里**。所以三者的对策也都必须包含「回读校验」，而不是看退出码。
- **为什么必须写下来**：它的第一现场表现是「命令成功了」，察觉点是**别人（或明天的你）打开文件看见乱码**；而此时的乱码**无法靠反向替换恢复**（GBK 解码是有损的，原字节已丢），只能从副本重写。本条本次的处置就是删档重写。


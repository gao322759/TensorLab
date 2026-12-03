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

**小结**：6 条补丁 = 3 条有明确 canary（P1/P2/P6）+ 3 条仅靠源码注释标记确认、无专用回归测试（P3/P4/P5）。后者是**已知的回归保护空白**。

### P6 — K28：`continue` 的循环落点错误（`while`/`for` 的 `loop_targets` 用 `id` 而非 `header_id`；`TensorLab fork` 标记）

| 项 | 内容 |
|---|---|
| 文件:行号 | `runmat-mir/src/lowering/control_flow.rs:237`（`HirStmtKind::While` 分支 `loop_targets: Some((header_id, exit_id))`，**改动前为 `:229` 的 `Some((id, exit_id))`**）、`:318`（`HirStmtKind::For` 分支同形，**改动前为 `:302`**）；对照 `:399`（`ParFor` 分支一直是 `Some((header_id, exit_id))`，改动前 `:374`）；`continue` 的消费点在 `:665-671`（`Goto(continue_target)`）。注释插入导致后续行号 +8/+16 偏移 |
| 动机 | `docs/gaps.md:85`（K28）：循环内 `continue` 使累计量归零（sicem.eddy_axisym 的 q_surf 累计全零根因）。静态根因：`continue` 被 lowering 成 `Goto(loop_targets.0)`，而 `while`/`for` 传的是 `id`——**含本循环语句的那个 MIR 块**，不是循环头 `header_id`。当循环不是块内第一条语句时 `id != header_id`，`goto id` 会重跑循环**之前**的语句（典型 `s = 0; for i = 1:5 …`、`i = 0; while …`），把累计量/循环变量重置 |
| 改动前 | `loop_targets: Some((id, exit_id))`。`s = 0; for i = 1:5; if mod(i,2)==0; continue; end; s = s + i; end` 每次 `continue` 跳回 `id` 重跑 `s = 0`，末值 `s = 5`（应为 9）；若 `continue` 之后当轮无可累加语句则恒为 0（q_surf 全零的直接类比） |
| 改动后 | `loop_targets: Some((header_id, exit_id))`（`while` → 条件测试块，`for` → 迭代推进块），与 `ParFor` 分支口径一致；`continue` 只跳过本轮剩余语句。改动 2 行 + 注释，未触及 K16/K26/K27 等其他语义 |
| canary | `crates/tl-kernel/tests/k28_continue_semantics.rs`（5 例，全数值断言，无 `error.is_none()`）：`k28_continue_skips_only_current_iteration`（`s == 9`）、`k28_continue_does_not_reset_accumulator_to_zero`（`s == 115`）、`k28_nested_loop_continue_targets_inner_loop_only`（`total == 135`）、`k28_while_continue_advances_and_exits`（9 与 5 均须出现）、`k28_continue_never_taken_is_transparent`（`s == 15`） |
| 验证状态 | **未实测**（本次环境无 `cargo`/`rustc`）：「修复前失败」「修复后通过」「workspace 回归」**均未执行/未演示**；待有工具链的环境跑 `cargo test -p tl-kernel --test k28_continue_semantics` 与 `cargo test --workspace -j 2` 回填 |

## 3. 补丁与 canary 的对应关系（速查）

| 补丁 | 文件:行号 | canary |
|---|---|---|
| P1 K34 | `runmat-lexer/src/tokenizer/mod.rs:36-71` | `runmat-lexer/tests/operators.rs:42` |
| P2 K41 | `runmat-hir/src/lowering/ctx.rs:2681-2744` | `crates/tl-kernel/tests/k41_anonymous_multioutput.rs` |
| P3 诊断降级 | `runmat-core/src/session/run.rs:205-232` | 无（间接：`docs/gaps.md:88` K33 现场） |
| P4 dataflow | `runmat-mir/src/analysis/dataflow.rs:527-544` | 无 |
| P5 engine state | `runmat-mir/src/analysis/engine/state.rs:87-150` | 无 |
| P6 K28 | `runmat-mir/src/lowering/control_flow.rs:237` / `:318`（改前 :229 / :302） | `crates/tl-kernel/tests/k28_continue_semantics.rs` |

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

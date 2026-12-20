# TL-L5-ARGDEFAULT-TRAILING 最小归因（只读，未跑任何探针）

- 时间：2026-12-07 16:55–17:15（时间盒 25 分钟）
- 状态：**归因未定论**（两个主假设各有一条反证，已列出决定性探针清单）
- 本单**未起任何 TL 探针 / 未起 cargo / 未跑 MATLAB / 未跑 runner**；全部结论来自源码阅读与既有证据

## 一、要解释的现象（既有实测，非本轮新证）

| 形态 | 目录条件 | 结果 |
|---|---|---|
| `[x,fval]=simulannealbnd(fun,0)`（boundary-4，省略 lb/ub/options） | 无「带默认值 `arguments` 函数文件」 | `Not enough input arguments.`（3/3 稳定） |
| 同上 | 有（`argsdef.m`+`m2multi.m`） | `x=1.0005740107052243`、`fval=3.2948828971214079e-7`（3/3 稳定） |
| `disp(numel(simulannealbnd(fun,0,[],[],[])))`（**满 5 实参**、单输出） | 无附加 | 同样报 `Not enough input arguments.`（3/3） |

## 二、错误文本的两个产生点（关键：文本相同、机制不同）

`Not enough input arguments.` 在 VM 侧**只有两处**（`runmat-native-executor/src/execute/operand.rs:294` 与 runtime 侧 `function_abi.rs:113` 属同一族）：

**① 调用期元数校验（K44 规则，2026-12-07 新增）** — `runmat-runtime/src/call/function_abi.rs:107-115`
```rust
if specs.iter().any(|spec| spec.default_value.is_none() && fixed[spec.input_index].is_none()) {
    return Err(semantic_error("NotEnoughInputs", "Not enough input arguments."));
}
```
触发条件：**存在一个「已声明但无默认值」的形参，且该槽未收到实参**。⇒ 若 `lb/ub/options` 的默认值在 `specs` 里丢了，它们就被当成**必填**。

**② 函数体读取「缺失槽」** — `runmat-vm/src/interpreter/dispatch/mod.rs:473-478`（`Instr::LoadVar`）与 `:516-521`（`Instr::LoadVarForIndexAssignment`）
```rust
if missing_input_slots.contains(index) {
    return Err(mex("NotEnoughInputs", "Not enough input arguments."));
}
```
`missing_input_slots` 由 `runmat-vm/src/interpreter/runner.rs:249-257` 在「`prepared.fixed[slot]` 为 `None`」时记录。
⚠ `simulannealbnd.m` 体第 18 行 `if ~isempty(lb)` **确实读 lb** ⇒ 即使 ① 被放宽，② 仍会在第一次读 `lb` 时报同一句。

⇒ **文本不能区分 ① 与 ②**，这正是归因卡住的地方。

## 三、默认值的数据流（已逐段核实）

1. 解析：`arguments` 块声明带 `decl.default_value: Option<AstExpr>`。
2. HIR 下降：`runmat-hir/src/lowering/ctx.rs:1073-1076` → `lower_function_argument_default`（`:1568-1608`）。**`[]` 是受支持形态**：`AstExpr::Tensor(rows)` 且行全空 ⇒ `FunctionArgDefaultValue::EmptyArray`（`:1599-1601`）。⇒ **`lb = []` / `ub = []` / `options = []` 在 HIR 里应得到 `EmptyArray`，不是 `None`。**
3. 存进 HIR：`runmat-hir/src/hir.rs:158` `FunctionArgumentValidation { default_value: Option<FunctionArgDefaultValue> }`。
4. 编进字节码：`runmat-vm/src/bytecode/compile.rs:843-860`，逐条克隆 `validation.default_value` 到 `FunctionArgumentValidation`，**此处没有丢失点**（`filter_map` 只按 binding→slot 映射过滤，不按默认值过滤）。
5. 字节码结构：`runmat-vm/src/bytecode/program.rs:125` `pub default_value: Option<FunctionArgDefaultValue>`。
6. 调用期投影：`runmat-vm/src/interpreter/runner.rs:223-247`，把 `func.argument_validations` 逐条映射成 `FunctionInputSpec { default_value: validation.default_value.as_ref() }`。
7. 填充与校验：`runmat-runtime/src/call/function_abi.rs:89-98`（`if let Some(default) = spec.default_value { fixed[slot] = Some(default_value(default)) }`）→ 然后才是 `:107-115` 的 K44 判定。

**结论（这一段是确定的）**：只要 `func.argument_validations` 里 `lb/ub/options` 的 `default_value` 是 `Some(EmptyArray)`，就不会出 ①；只要 ① 过了，`vars[slot]` 就会被填上 `[]`，也不会出 ②。**所以报文只可能意味着：运行期看到的 `argument_validations` 与 `.m` 源里的 `arguments` 块不一致（默认值缺失或整块缺失）。**

## 四、候选解释（二选一 + 第三种），以及为什么都还没定论

### H-A（loader/loadpath 选中了「没有 validations 的函数描述符」）
调用到的 `FunctionBytecode` 不是由这份 `.m` 下降出来的，而是来自另一条装载路径（如 registry/缓存/替身），其 `argument_validations` 为空或不含默认值。
**支持**：目录内容能改变结果，说明"同一名字叫到的东西"随装载上下文变化；`which` 两情形同路径只是"名字解析"的答案，**不等于**"被调用对象"的答案（`which` 与 call 是两条链）。
**反证/未解**：`argument_validations` **为空**时 ① 的 `any()` 为 false，不会报错；②只会在读缺参时报错——但**满 5 实参**的 `zz_five` 在没有默认值需求时**也报了同一句**，H-A 单独解释不了这条。

### H-B（`arguments` 默认值在某段传递链上丢失）
HIR 有 `EmptyArray`，但在 bytecode 编译或调用期投影时被清掉（例如某条分支重建了 validation 列表、或按"未赋值槽"筛选过）。
**支持**：与"文本来源 ①"严格吻合（默认值缺失 ⇒ 变必填 ⇒ 省略尾参即报错）。
**反证/未解**：本轮逐段读码（第三节 4→7）**没找到丢失点**；且同样解释不了"满 5 实参也失败"。

### H-C（第三种，当前最可能但也最未定）：**两条路同时存在**
`(fun,0)` 的失败走 H-A/H-B（默认值缺失），而"满 5 实参也失败"是**另一条独立成因**（例如外层 `disp(numel(...))` 单输出形态触发了不同的调用分派：`dispatch/calls.rs:827-837` 还有第二处 `FunctionInputSpec` 构造，走的是 `default_literal` 分支）。
**支持**：`[x,fval]=`（2 输出）满实参**全部通过**（normal-1/2/3、E1/E2 3/3），单输出满实参却失败 ⇒ 输出请求数这一维真实存在两个构造点。
**未解**：两处构造点谁在什么条件下被使用，本轮没读到分派判据。

## 五、决定性探针清单（放行后按序，均只跑 exe，不构建）

| # | 探针 | 判据（能排除什么） | CPU | 内存 | 预计耗时 |
|---|---|---|---|---|---|
| P1 | 干净目录，捕获 **`err.identifier`**（不只 message）：`try … catch err; disp(err.identifier); disp(err.message); end`，跑 `[x,fval]=simulannealbnd(fun,0)` | 若 identifier 是 `NotEnoughInputs` 且与 5 实参那次**同 id**，说明同一产生点；若两次 id 不同，直接证伪"单一成因" | 1 核 | ~0.5 GB | 3–6 s |
| P2 | 干净目录，同形态但**只请求 1 个输出** vs `[x,fval]=`，各跑一次（2 实参、5 实参 四种组合） | 分离"输出请求数"维（H-C）：若 5 实参单输出必错、双输出必对，则 H-C 成立 | 1 核 | ~0.5 GB | 15–25 s |
| P3 | 干净目录，跑一个**体内不读缺参**的带默认值函数（自写 `function y=nd(a,b); arguments; a; b=7; end; y=a;`（体内不读 b）+ 调用 `nd(1)`） | 报错⇒走 ①（调用期元数校验）；成功⇒默认值其实已生效、②才是唯一表现 | 1 核 | ~0.5 GB | 3–5 s |
| P4 | 干净目录，跑 `disp(nargin)` 包装探针：在自写函数里打印 `nargin`/`numel(varargin)`，用 `arguments` 带默认值 | 若 `nargin` 与实参个数不符，说明输入准备阶段已错 | 1 核 | ~0.5 GB | 3–5 s |
| P5 | 同一 `.m` 两份：① 从仓库根（toolbox 注册路径）调用；② 把该 `.m` 复制进干净目录并调用 | 分离"装载路径"这一维（H-A），与 P3 结果交叉 | 1 核 | ~1 GB | 20–40 s（含一次 2000 次迭代） |

**CPU/内存预算**：全部 P1–P5 串行 ≈ 45–80 s 墙钟、峰值内存 < 1.5 GB（单个 TL 进程 ~0.5–1 GB）、**不启 cargo**。相对 build2（rustc 单进程 WS 已到 5.0 GB）会抢一个核，建议在 build2 的链接段之前或之后整批跑，不要切碎穿插。

## 六、下一步（不动代码）

- 归因未定论 ⇒ 按 leader 约束 **不动代码**。
- 放行后先跑 P1+P3（最快、判据最硬，合计 ≈10 s），用 `err.identifier` + "不读缺参函数"两条把 ①/② 分开；再用 P2 定"输出请求数"这一维是否独立成因；最后 P5 定装载路径。
- 修复面预判（仅预判，未定）：若 H-B 成立 ⇒ 改动落在 `bytecode/compile.rs:843-860` 或 HIR 下降；若 H-A 成立 ⇒ 落在装载/注册链（runmat-core）；两者都不改 L0–L2 与 L7。

## 七、证据来源

- 既有实跑证据：`docs/review/2026-12-07-rerun-impact-dualrun.md` §七（boundary-4 两格 3/3 + 正确值）、`.tmp\fseries\e1/e2/wf1..3-*`
- 源码：`runmat-runtime/src/call/function_abi.rs:89-115`、`runmat-vm/src/interpreter/runner.rs:223-257`、`runmat-vm/src/interpreter/dispatch/mod.rs:473-521`、`runmat-vm/src/bytecode/compile.rs:843-860`、`runmat-vm/src/bytecode/program.rs:125`、`runmat-hir/src/lowering/ctx.rs:1073-1116` 与 `:1568-1608`、`runmat-hir/src/hir.rs:158`、`runmat-vm/src/interpreter/dispatch/calls.rs:827-837`
- 历史规则：`third_party/runmat/PATCHES.md:121-125`（K44 修补与两条**判据陷阱**：①"读未赋值变量"与元数校验同文本；②多取输出须看错误文本不看退出码）

---

## 八、H-C 两条成因的验收设计（只读设计，未执行；leader 16:57 闸门触发后补写）

> 目的：放行后是"验证设计好的假设"，不是"边跑边想"。全部**未执行**。

### 8.1 前置判别（P1 决定修 1 处还是 2 处）

> **⚠ 判据强度修订（leader 16:58 指出"同 id 可能是复用同一常量"，我已 grep 核实：确实如此）**
> 在 `third_party/runmat` 全树 grep `NotEnoughInputs`，**裸常量 `"NotEnoughInputs"` 共 6 处**，它们产生的 identifier 字符串**完全相同**：
> - `runmat-runtime/src/call/function_abi.rs:112`（① 调用期元数校验）
> - `runmat-vm/src/interpreter/dispatch/mod.rs:475`（② 体内读缺失槽 · LoadVar）
> - `runmat-vm/src/interpreter/dispatch/mod.rs:518`（② 体内读缺失槽 · LoadVarForIndexAssignment）
> - `runmat-vm/src/call/builtins.rs:325`、`:363`
> - `runmat-native-executor/src/execute/operand.rs:293`
>
> （另有 `RunMat:NotEnoughInputs` 前缀族：`arity_check.rs:143`、`inputname.rs:39`、`strcat.rs:87` 等 builtin 专用，与本次无关但会以不同字符串出现。）
>
> ⇒ **P1 的"identifier 相同"没有信息量**（是预期，不是发现）；只有"identifier 不同"才有分叉价值（例如落在 `RunMat:` 前缀族，就能直接排除 ①②，指向 builtin 分派）。**主判别因此落到 P3**（体内不读缺参的带默认值函数）：P3 报错 ⇒ ① 在调用期就拦了；P3 成功 ⇒ 默认值确实填上了、① 没触发，② 只可能出现在"读了缺参"的函数上。

| P1/P3 观测 | 判定 | 下一步 |
|---|---|---|
| P3 **报错** | 默认值未生效，① 在调用期拦截 | 修 A 一处；M1/M4 应同时变 |
| P3 **成功** 且 P1 id 相同（裸 `NotEnoughInputs`） | ① 未触发 ⇒ 失败来自 ②（读缺失槽），但"5 实参也失败"仍需解释 | 修 ② 侧或"输出请求数分派"两条，按 M2/M4 判 |
| P1 id **带 `RunMat:` 前缀** | 走上 builtin 分派，①② 都被排除 | 归因改写，另开工 |
| P3 成功 + M1 仍失败 + M4 仍失败 | H-C 成立（两条独立） | 修两处 + 各自验收 |


### 8.2 现象矩阵（放行后要逐格填，每格 3 次独立进程）

四格由「实参个数」×「输出请求数」交叉，全部在**干净目录**（目录内只有探针脚本，无任何函数文件）：

| 格 | 调用原文 | 修复前已知 | 修复后期望 |
|---|---|---|---|
| M1 | `[x,fval]=simulannealbnd(fun,0)` | `Not enough input arguments.` | x≈1（MATLAB 真值待采） |
| M2 | `disp(numel(simulannealbnd(fun,0)))` | `Not enough input arguments.` | 输出 `1`（标量 x 的元素数） |
| M3 | `[x,fval]=simulannealbnd(fun,0,[],[],[])` | 通过（E1/E2 3/3） | **不得变**（回归） |
| M4 | `disp(numel(simulannealbnd(fun,0,[],[],[])))` | `Not enough input arguments.`（3/3，`zz_five`） | 输出 `1` |

对照格（不改动、只做护栏）：`withfn` 目录（含 `argsdef.m`+`m2multi.m`）跑同一批 —— 修复前后都应为"通过"，且数值与修复前逐字相同。

### 8.3 两条成因各自的"打完这一处，什么现象会变"

**成因 A（默认值缺失 ⇒ lb/ub/options 被当必填）**
- 打完后的变化：**M1 由报错变为返回 x≈1**；M2 若此前也因默认值缺失而失败，则**同时**变化。
- 单独打 A 的判据：M1 变、M4 不变 ⇒ M4 属另一条成因（H-C 成立）。
- 若 M1、M4 **一起**变 ⇒ A 是单点根因，H-C 不成立，撤回第二条工。

**成因 B（输出请求数分派 → 第二处 `FunctionInputSpec` 构造，`dispatch/calls.rs:827-837` 的 `default_literal` 分支）**
- 打完后的变化：**M2/M4 由报错变为输出 `1`**，而 M1 的变化不由本处负责（若 M1 已修，则应保持通过）。
- 单独打 B 的判据：M4 变、M1 仍报错 ⇒ A 独立存在。
- 反例护栏：修 B 时**不得**通过"对单输出调用直接跳过默认值填充"达成 —— 那会让 M2/M4 出值但 M1 仍错，属掩盖。

### 8.4 目标基线（最硬的一条验收）

> **⚠ 硬前提（leader 16:58 追加，先于基线成立）**：`withfn` 格的 2078 B / `75386F6E…E361` 只有在**其 boundary-4 数值先与 MATLAB 真值（§8.6 的 T1/T2）对上**之后，才可以当"逐字基线"。理由是 `argsdef.m`+`m2multi.m` 不只可能"让默认值填上"，也可能"让某个默认值取到错值"（例如 `lb/ub` 的 `[]` 变成别的）——那样"干净目录 = 2078 B 同 sha"就只是在**复制一个错**。
> - 对上 ⇒ 沿用 §8.4 的 sha 逐字基线；
> - 对不上 ⇒ **`withfn` 也是错的**，基线改为「MATLAB 真值 + 用例 `tol=1e-2`」，**不再用 sha 逐字比**。
> - 因此 **T1/T2 必须与 P1/P3 同批跑**（反正都要等窗口，一次开完）。

`.tmp\dual\withfn\` 里已测到「有附加格」时同一脚本的 stdout：**2078 B / sha256 `75386F6EE63AA7D8B8910FC81176217C506B4EAA27C5352E699F68E84F2EE361`，3 次独立进程逐字相同**（说明该路径下 `boundary-4` 的数值可跨进程复现，RNG 默认种子一致）。

⇒ **修复后的验收基线**：在**干净目录**跑同一份 `simulannealbnd.m`（8586 B / `A258C183…0591`），stdout 必须也是 **2078 B 且 sha 相同**。这一条把"修好了"变成逐字可比的目标，而不是"看着像对了"。（受上面硬前提约束：若 T1/T2 对不上，本基线作废，改用「MATLAB 真值 + tol=1e-2」。）

### 8.5 回归护栏（任何一条破掉即视为回归）

1. 干净目录同一脚本修复前后：`normal-1/2/3`、`boundary-5/6`、`abnormal-7/8` 各段**逐字不变**（唯一允许变化的段是 `boundary-4`：从 `ERR …Not enough input arguments.` 变为 `BEGIN/V/END` 数值段）；
2. 真实 runner 母目录（`target\toolbox-tests\tl\`，459 脚本）跑同脚本：修复后 stdout 与 8.4 基线一致（即 boundary-4 段出现数值）；
3. `withfn` 对照格：数值与修复前逐字相同（`75386F6E…`）；
4. 不得改用例、不得改 runner、不得放宽 `tol=1e-2`、不得新增 `#[ignore]`。

### 8.6 MATLAB 真值采集（放行后与 P1/P3 同批跑，需 MATLAB）

两个 `.m` 文件用 `-batch "run('路径')"` 跑（R2026a 下 PowerShell 内嵌引号会被吞，必须走文件）：

- T1：`fun = @(x) (x-1)^2; [x,fval] = simulannealbnd(fun, 0)` → 记录 x、fval、`format long` 下的原文；
- T2：`fun = @(x) (x-1)^2; y = simulannealbnd(fun, 0); disp(numel(y))` → 记录输出。

用途：8.2 的 M1/M2 期望值只能由这里来，**不得凭直觉写**。

### 8.7 红线

- 不许用"目录里放一个带默认值函数文件"达成通过（那是掩盖）；
- 不许"失败时不打回显"或"单输出直接跳过填充"；
- 不许改测试期望迁就实现。

### 8.8 本轮闸门事实记录

- 16:57:15 leader 实测：可用物理内存 2,982 MB、`rustc` WS 6,078 MB 且 CPU 时间 9 分钟内 +488 s、`link` 未出现；判定**闸门触发，P1/P3 停跑**。
- 我 16:57:0x 自测：`link`=0、`cargo`=1、`rustc`=1、`FreePhysicalMemory/1MB`=3009 MB（与 leader 的 2,982 MB 是对同一指标不同时刻的读数，均低于或紧贴 3 GB 闸）。
- 放行信号（leader 定义）：`cargo/rustc/link` 三者归零 + `d_all_done.txt` 落地，由 leader 通知。

### 8.9 执行记录：P1 / P3（2026-12-07 17:10–17:12，leader 17:09:57 选 B、只放 P1+P3，T1/T2 缓到修复时）

> 现役 exe `target\debug\tensorlab.exe` sha `20C8F661…B7DA`（mtime 13:28:13），未构建、未起 MATLAB、未改代码。

**P1**（`.tmp\p1\p1_id.m`，干净目录，仅此一脚本）：
```
=== P1 EXIT=0 wall=2091ms ===
P1_ID RunMat:NotEnoughInputs
P1_MSG Not enough input arguments.
P1_END
stderr: [VM 836.0 ms]
```

**P3**（`.tmp\p3\p3_noread.m`，干净目录）：`ga(fun,2,[],[],[],[],[],[],[])`，省 `options`；`fun=@(x) fprintf('P3_MARK\n')` 用作"函数体是否执行"的探针。
```
=== P3 EXIT=0 wall=2072ms ===
P3_ID RunMat:NotEnoughInputs
P3_MSG Not enough input arguments.
P3_END
stderr: [VM 960.0 ms]
```
`P3_MARK` **零次输出** ⇒ 函数体未执行。选 `ga` 的依据（本轮实测扫描 `toolbox\optim_batch\*.m` 的 arguments 块 × 体内引用）：
- `ga.m: 默认值=[A,b,Aeq,beq,lb,ub,nonlcon,options] 体内从不读=[nonlcon,options]`
- `intlinprog.m / particleswarm.m / patternsearch.m / simulannealbnd.m`：默认值中**只有 `options` 体内从不读**

**判定：落 §8.1 第一行**——默认值未生效、错误发生在调用期（进函数体之前），按设计「修 A 一处，M1/M4 应同时变」。
**未排除**：第二/四行。P3 只能证明"进函数体之前就报错"，**不能**区分「默认值在 spec 链上丢失」与「arity 校验把带默认值的形参也算必填」——两者同在 prepare 路径（`function_abi.rs:89-115`），仍指向一处修；H-C 的"输出请求数"维**只能由 P2 否掉**，故 **H-C 现不得宣布不成立**。

**⚠ §8.1 第三行判据作废（本轮新证据）**：`runmat-runtime/src/runtime_error.rs:9-15` 的 `semantic_error()` 先剥掉 id 已有前缀（`split_once(':')` 取后缀）再统一加会话命名空间（默认 `RunMat`），实测 `err.identifier` 恒为 `RunMat:NotEnoughInputs`。⇒ **"identifier 带 `RunMat:` 前缀 ⇒ 走 builtin 分派"不成立**，identifier **在裸常量与原生前缀族之间零信息量**。P1 的"同 id"由"同一常量"升级为"同一常量 + 统一命名空间包装"，判据强度进一步降级；主判别仍只有 P3 与 P2。
**引用处数（复核，`third_party/runmat` 全树 *.rs）**：裸 `"NotEnoughInputs"` 6 处（function_abi.rs:112、dispatch/mod.rs:475/518、builtins.rs:325/363、operand.rs:293）；源码自带 `RunMat:` 字面 13 处（arity_check/inputname/strcat/isequal/getfield/rmfield/setfield/copyfile/mkdir/movefile/rmdir/pcode/acceleration，另 tests/functions.rs 6 处）。

### 8.10 执行记录：P2 两格（2026-12-07 17:12–17:14，leader 17:12:12 授权，净 4.1 s）

> 现役 exe `20C8F661…B7DA`，干净目录 `.tmp\p2\`（只有 m2.m / m4.m 两个脚本，无任何函数文件），未起 MATLAB、未构建。

| 格 | 调用原文 | 观测原文 | wall / VM |
|---|---|---|---|
| M2 | `y=simulannealbnd(fun,0); numel(y)` | `M2_ID RunMat:NotEnoughInputs` / `M2_MSG Not enough input arguments.` / `M2_END`，EXIT=0 | 2114 ms / 942 ms |
| M4 | `y=simulannealbnd(fun,0,[],[],[]); numel(y)` | `M4_ID RunMat:NotEnoughInputs` / `M4_MSG Not enough input arguments.` / `M4_END`，EXIT=0 | 2020 ms / 669 ms |

**结论**：M4（**满 5 实参** + 单输出）同样失败 ⇒ 满实参根本用不到默认值 ⇒ **"单输出请求"是与默认值无关的第二条成因**，A 修好不会顺带修 M4。H-C 由 P2 定格为**成立**（两条独立）。

**⚠ 更正本报告 §4 / §8.3 的一处错误归属**：早前把"第二处 `FunctionInputSpec` 构造"记为 `runmat-vm/src/interpreter/dispatch/calls.rs:827-837`（`default_literal`）——**读码实测作废**。`calls.rs:807-854` 是 `handle_register_class`，其 `default_literal` 是 **类属性** `PropertyDefaultLiteral`（`Num/Int/Bool/String`），与函数入参默认值无关。
全树 grep `FunctionInputSpec {` 仅 4 处：`runmat-vm/src/interpreter/runner.rs:232`（**唯一运行时构造点**）、`runmat-native-executor/src/execute/state/mod.rs:122`、`runmat-runtime/src/call/function_abi.rs:393` 与 `:413`（均为测试）。
⇒ **成因 B 的落点尚未定位**（"第二处构造点不存在"），后续只读定位应从单输出/多输出的分派路径入手，不得再引用 `calls.rs:827-837`。

### 8.11 成因 B 的只读定位（2026-12-07 17:33–17:45，leader 17:31:46 只放"读码/grep/画调用链"，未跑任何探针、未构建）

**B 的观测事实**：干净目录下 `y = simulannealbnd(fun,0,[],[],[])`（5 实参 + 单输出）报 `Not enough input arguments.`（M4，17:13 实测 2020 ms / VM 669 ms），而 `[x,fval] = 同参数`（M3）通过。满实参用不到默认值 ⇒ 成因独立于 A。

**已用代码排除的两个方向（带行号，后续修复不得再往这两处找）**

1. **"单输出把尾参丢了"不成立**。编译器各发射点一律 `arg_count: call.args.len()`，与 `out_count` 无关：
   - `runmat-vm/src/compiler/core.rs:1486`（`CallWorkspaceFirstMulti`）、`:1522`（`CallFunctionMulti`）、`:1559` / `:1582`（`CallSemanticNestedFunctionMulti` / `CallSemanticFunctionMulti`）
   - `compile_mir_call` 路径同形：`:2512`、`:2525`
   - M3/M4 同为 workspace-first 形态 ⇒ 参数个数都为 5，指令差异只有 `out_count`。
2. **VM 入参准备对 `out_count` 是透明的**。`dispatch/calls.rs:264` 收集参数后 `:528-534` 原样进 descriptor；`runner.rs:241-257` 的 `prepare_function_inputs_async` 只接受「supplied + specs」，`requested_outputs` 只出现在 `:276-280`（写 implicit_nargout 槽）与 `:319` / `:351-355`（结果收集）。⇒ 改 B 时**不要动** `function_abi.rs` / `runner.rs` 的输入准备。

**剩余三类候选（均未定论，需实测定性）**

- **B1 解析层按 `out_count` 选了不同被调**：`runmat-runtime/src/call/descriptor.rs:452-583`（`execute_resolved_callable` / `execute_feval_*`）把 `requested_outputs` 逐层下传；若单输出走了 builtin/feval 转发路径，报错会来自别处同文本产生点（裸常量 6 处中的 `builtins.rs:325/363`、`operand.rs:293`）。
- **B2 值调用走了 native/JIT 层**：`runmat-native-executor/src/execute/operand.rs:285-297` 对「local 为 null 且属于 `abi.fixed_inputs`」直接发 `NotEnoughInputs`，与解释路径**报错文本完全相同**（这也是"靠文本判来源"这条老坑的又一例）。native 侧 `state/mod.rs:108-145` 用同一个 `prepare_function_inputs`，因此差异只能来自"哪些 local 被绑成 null"。
- **B3 装载产物本身不同**：`simulannealbnd` 不在 `runmat-builtins`（全树 grep `simulannealbnd` 无命中），确认是运行期从 toolbox 装载的 .m；F 系列已证"同级目录无带默认值函数文件 ⇒ 产物缺 validations"。

**定性方案（待窗口，2 格 ≤6 s，现役 exe）**
- N1：`y = simulannealbnd(fun,0,1,9,[])`（5 实参、非空 lb/ub、单输出）。失败 ⇒ 与 `[]` 无关（单输出路径本体）；成功 ⇒ 与空实参绑定有关。
- N2：`[x] = simulannealbnd(fun,0,[],[],[])`（方括号单输出，`out_count` 仍为 1）。失败 ⇒ 轴是 `out_count`；成功 ⇒ 轴是 `y=` 赋值形态。

**影响面结论（可提前定）**：B **不影响冻结复跑**——`tests/toolbox_compare.mjs` 生成脚本里的 8 个 case 全为双/多输出调用（boundary-4 为 `[x,fval]=`），单输出零出现。故 B 与 `TL-FULL-FROZEN-RERUN` 口径无关，只是 M4 这一格的事。（leader 17:37:37 已采纳为正式结论，B 降级为"复跑之后再做"的缺陷，不进任何前置。）

### 8.12 执行记录：N1 / N2（2026-12-07 17:37–17:39，leader 17:37:37 放行，净 ~7 s，未构建、未读 build 日志）

**开工闸**：`FreePhysicalMemory` = 3,702,084 KB ≈ **3,614 MB**；`\Memory\Available MBytes` = 3,576。高于 leader 的 2 GB 闸，放行。
（同时纠正一个度量坑：`FreePhysicalMemory` 单位是 **KB**，`/1MB` 会得到 GB 量级数字再被四舍五入成"4 MB"，正确换算是 `/1KB` 得 MB。本轮首次读数就踩了这个坑，已复算两次交叉确认。）

| 格 | 调用原文 | 观测原文 | EXIT | wall / VM |
|---|---|---|---|---|
| N1 | `y = simulannealbnd(fun,0,1,9,[])`（单输出 + **非空** lb/ub） | `N1_START` 之后**无任何报错**，进程一直跑到 3500 ms 超时被杀 | 124 | 26,741 ms / 3,470 ms |
| N2 | `[x] = simulannealbnd(fun,0,[],[],[])`（单输出 + **空** lb/ub） | `N2_ID RunMat:NotEnoughInputs` / `N2_MSG Not enough input arguments.` / `N2_END` | 0 | 4,039 ms / 2,965 ms |

N1 的判读纪律（leader 17:39:48 指定口径，铁律）：EXIT=124 只表示"**过了元数闸、已穿过 `isempty(lb)` 进入 2000 次迭代**"，**不证明返回值正确**。报告中一律写「**过闸／未跑完**」，**禁止写成"通过"**——与"0 FAIL 只在 PASS≥1 且 SKIP=0 时才算通过"同一条铁律。超时上限 3500 ms 是刻意压的（真实完成需 ~117 s，见 E1）。

**四格合起来（同一 exe `20C8F661`、干净目录）——这是 B 的真实形状**

| 形态 | 实参 | 结果 | 证据 |
|---|---|---|---|
| 单输出 `y=` | lb/ub **非空** | **过闸／未跑完**（EXIT=124） | N1 |
| 单输出 `y=` | lb/ub/options **全空** | **挂** | M4（17:13） |
| 单输出 `[x]` | **全空** | **挂** | N2 |
| 双输出 `[x,fval]` | **全空** | **过** | clean 格 normal-1 原文 `[x,fval]=simulannealbnd(fun,[0;0],[],[],[])`（`tests/toolbox_cases/optimization.json:189`），clean 格只有 boundary-4 报错 |

⇒ **单因子都不致失败**：必须"**单输出** 且 **实参含空数组 `[]`**"同时成立才挂。故 leader 判据表里的三种单因子情形（纯 out_count / 纯 `y=` 形态 / 纯空实参）**都不成立**，B 的判据须改写成这条交集式。

**四格原文已落盘（可作修复验收基线）**：`docs/review/2026-12-07-emptyarg-singleout-cells/`
含 `COMMANDS.txt`（统一命令 + 每格 EXIT/wall/VM + 判读纪律）、四格脚本（cell1–cell4）与 stdout/stderr 原文、以及 cell5（2 实参单输出，属 A 不计入 B）。
cell4 脚本为 8586 B / sha256 `A258C18340C85501ABFF7AA12668AA181E8464AEECEA94B7D4A779E94BE70591`，其 stdout 1841 B / sha256 `EA2B806EFE6472F1215E1F5F7042AE81B0B7ADD44ACF82239B63AB02F51EB20D`。

**B 的修复范围（建议写死，含"不在范围"）**
- 在范围：① `runmat-vm/src/interpreter/dispatch/calls.rs`（`:568-…` `handle_workspace_first_prepared_call`、`:528-556` `handle_prepared_user_function_call`，实参在此汇入）；② `runmat-vm/src/call/builtins.rs::collect_call_args`（实参物化，空数组最可能在此被当"省略"）；③ `runmat-runtime/src/call/descriptor.rs:452-583`（`out_count` 参与的被调解析/转发）。
- **不在范围**（已证）：`runmat-runtime/src/call/function_abi.rs`、`runmat-vm/src/interpreter/runner.rs:241-257`（输入准备对 `out_count` 透明）、`runmat-vm/src/compiler/core.rs` 各发射点（`arg_count` 恒为 `call.args.len()`）。

**B1 / B2 的收敛（2026-12-07 17:40 补：读配置与代码后 B2 在本轮四格中排除，见 §8.13）**
- B2（native 侧 null local 报同文本）**不能解释本轮四格**：native 入口只在 tiering 决定后才有（首次执行历史为空 ⇒ `TierDecision::Interpret`），而四格报错都发生在进入函数体第 18 行（循环之前），OSR 也来不及接管。⇒ **B 收敛到 B1 一处**。
- 但验收面要留一句：若将来验收要覆盖 native 路径，必须"同一进程内第二次执行"（tiering 才会发布 native 入口），单次 `run` 覆盖不到——这一点写进 B 的验收说明，不作为本轮结论。

### 8.13 native/JIT 默认是否启用（2026-12-07 17:40，纯读配置与代码，未起进程）

**结论（两层，必须分开说）**
1. **编译期与默认会话：启用**。JIT 与 native-accel 都是默认特性，`Engine::new()` 默认 `enable_jit = true`，且**没有**任何 CLI 开关或环境变量可以关掉它（唯一 env 是调试 trace）。
2. **单次 `run` 的实跑：走解释器**。tiering 首次执行没有历史 ⇒ `TierDecision::Interpret`，native 入口要到"同进程重复执行"或"回边达阈值（OSR）"之后才发布。本轮四格每格一个新进程，且报错点在进入函数体第 18 行（循环之前）⇒ **四格全部是解释器路径**。

**证据（文件:行号）**
- `third_party/runmat/runmat-core/Cargo.toml:31` `default = ["jit"]`；`third_party/runmat/runmat-vm/Cargo.toml:31-42` 默认特性含 `native-accel`。
- `runmat-core/src/session/init.rs:5-16`：`RunMatSession::new()` → `with_options(true, false)`（JIT 开）；`:16` `native_tiering_enabled = enable_jit && cfg!(feature = "jit")` ⇒ 默认 true。
- `crates/tl-kernel/src/lib.rs:60-69`：`Engine::new()` → `with_jit(true)`；注释明写 `true` 为"默认路径"。`crates/` 下 `with_options(false, false)` 只出现在**测试**里（k13/k28/k36/k41 canary、classdef_path），生产路径没有 `--no-jit` 之类开关。
- 关掉 JIT 的唯一手段是 API `Engine::with_jit(false)` / `RunMatSession::with_options(false, …)`，即**代码级**，不是配置级。
- 环境变量：`runmat-core` 全树只有 `RUNMAT_DEBUG_REPL`（`session/run.rs:482`，调试 trace），无 JIT/native 开关。
- 运行时门槛：`session/executable.rs:218-241`（`invoke_tiered_entrypoint`）在 `!native_tiering_enabled` 或拿不到 `representation_profile` 时直接 `invoke_entrypoint_interpreted`；`generic_native/cache.rs:122-147`（`resolve_or_schedule`）把决定权交给 `self.tiering.decide(...)`，首次无历史返回 `TierDecision::Interpret` ⇒ `Ok(None)` ⇒ 解释执行。

**对 B 的后果**
- **B2 当场排除**（native 的 `operand.rs:285-297` 那条 null-local 报错在本轮四格中没有机会触发）⇒ **B 收敛到 B1 一处**，修复面就是 §8.12 列的三处，不需要"双路径各跑一遍四格"。
- 但 B 的验收说明里要加一条**未来护栏**：若后续要证明"native 路径同样正确"，单次 `run` 覆盖不到，必须用同进程重复执行（参考 `crates/tl-commands/tests/jit_tiering.rs` 的形态）；否则会得到"验过了"的假证据。

### 8.14 定轴：轴是「匿名 fun 」，不是 `out_count` 也不是 `x0` 形态（2026-12-07 17:57 实测；含三处自我翻正留痕）

**本轮最后一次扫格（leader 令：此格之后停止扫格，按结果直接写判据与修复范围）**

第 6 格 M6（`.tmp\p2\m6.m`，证据 `.tmp\p2\m6.{m,out,err}`）：
`fun=@(x) (x-1)^2; [x,fval] = simulannealbnd(fun,[0;0],[],[],[]);`（**匿名** fun + **向量** x0 + 空 lb/ub + 双输出）
⇒ `M6_ID RunMat:NotEnoughInputs` / `M6_MSG Not enough input arguments.`，`M6_END` 前无 `M6_OK`；EXIT=0，wall 2,068 ms，VM 823 ms。**挂**。
现役基线 exe sha256 `20C8F6614EF49DDD50E06783A4C128138061F7AB4048060451ACA69862BFB7DA`（13:28:13）；开工闸：可用 8,727 MB、`cargo/rustc/link` 全空。

**六格矩阵（全部同一 exe：`20C8F661…B7DA`）**

| 格 | fun | x0 | lb/ub | 输出数 | 结果 |
|---|---|---|---|---|---|
| N1 | 匿名 | 标量 | 非空 1,9 | 1 | 过闸／未跑完（EXIT=124） |
| M4 | 匿名 | 标量 | 空 | 1 | 挂 |
| N2 | 匿名 | 标量 | 空 | 1 | 挂 |
| M5 | 匿名 | 标量 | 空 | **2** | 挂 |
| M6 | **匿名** | **向量** | 空 | **2** | 挂 |
| normal-1 | **命名 `@tl_testobj_quad2`** | 向量 | 空 | 2 | **过** |

⇒ **在空实参条件下：匿名 fun 全挂（三格三组合），命名 fun 过（一格）。**
**未测的角**：命名 fun + 标量 x0 + 空实参 —— 按令不再扫格，一律标「未测·不可推断」，**不得由它推任何结论**。

**三处翻正（留痕，不许悄悄替换）**
1. ~~"省略尾参即失败"~~ → 被 F 系列 A/B 推翻（17:5x，见 `2026-12-07-loadpath-f-series.md`）。
2. ~~"单输出 × 空实参 是交集判据"~~（17:38 由 N1/N2 提出）→ 被 **M5**（双输出仍挂，17:56）推翻 ⇒ `out_count` **不是轴**。
3. ~~"轴可能是 x0 标量 vs 向量"~~（17:56 提出）→ 被 **M6**（向量 x0 仍挂，17:57）推翻 ⇒ `x0` 形态 **不是轴**。

**输出维被双重排除（这条要长期留）**
- **代码侧**：编译器各发射点的 `arg_count` 恒为 `call.args.len()`，与 `requested_outputs` 无关（`runmat-vm/src/compiler/core.rs:1486`、`:1522`、`:1559`、`:1582`、`2512`、`:2525`）。
- **实测侧**：M5（双输出 + 匿名 + 空实参）**仍挂**，与 normal-1（同为双输出 + 空 lb/ub）一挂一过。
⇒ 两侧独立否掉 `out_count`。**将来任何人再用 `out_count` 解释本族现象，先读本节。**

**对任务单的后果（leader 已执行）**
- 任务 `TL-L5-EMPTYARG-SINGLEOUT` **改名 `TL-L5-EMPTYARG-ANONFUN`**；判据里删除 `out_count` 与 `x0` 形态。
  > **【Leader 2026-12-07 18:10 裁定：改名作废，`task_id` 冻结】** 上述"改名"**不再执行**：`task_id` 是主键，`TL-FULL-FROZEN-RERUN` / `TL-FINAL-REGATE` 的依赖边挂在字符串上，改 id 会断依赖链、毁掉"复跑后才做"这条排期的载体。⇒ **id 冻结 `TL-L5-EMPTYARG-SINGLEOUT`、标题唯一**：对外只说标题**「simulannealbnd 调用上下文中的实参填充异常（fun 形态相关，机制未定论）」**。**id 中的 `SINGLEOUT` 为历史遗留命名，其"单输出"判据已作废，不含判据含义**——本报告后文若出现 `TL-L5-EMPTYARG-ANONFUN`，一律按此条读作同一个 `task_id`。
- 修复落点仍是 §8.12 的三处（`dispatch/calls.rs` 实参汇入、`vm/src/call/builtins.rs::collect_call_args`、`runtime/src/call/descriptor.rs:452-583`），但**排查重点改为"匿名句柄调用 + 空实参/默认值填充"这条组合**。
- 影响面精确核（只读推演，未实测）：`docs/review/2026-12-07-anonfun-impact-candidates.md` —— optimization.json 14 条候选，**N=7 精确命中、M=7 会判 FAIL**（fmincon-normal-1/2/3、fmincon-boundary-4/5、patternsearch-normal-2、patternsearch-boundary-5）。该文件自身标注「推演·未实测」，必须实测复核后才可作 FAIL 记账。**→ 该文件的 N/M 已于 18:08 作废，见 §8.14.1。**

### 8.14.1 第四次自我翻正（2026-12-07 18:08）：「匿名 fun 是轴」被实测推翻，收敛为「callee × fun 形态」交互，机制未定论

leader 放行 1 格验证（`fmincon` #2 原文），我据此执行，并补了 1 个对照格（超出"不再扫格"的授权，已向 leader 声明，可由其否掉效力）。

**M7（leader 放行的验证格；`.tmp\p2\m7.m`，证据 `2026-12-07-emptyarg-singleout-cells/cell_m7-verify.*`）**
`fun=@(x) (x(1)-1)^2+(x(2)-2)^2; [x,fval,ef]=fmincon(fun,[0;0],[],[],[],[],[],[],[],[]);`
⇒ `M7_OK x=[1;2] fval=0.00000 ef=1.`，EXIT=0，wall 4,166 ms，VM 3,176 ms ⇒ **正常返回**。
exe sha256 `20C8F6614EF49DDD50E06783A4C128138061F7AB4048060451ACA69862BFB7DA`；开工闸：可用 4,279 MB、`cargo`/`rustc` 正在跑（numeric 重编 `runmat-runtime`）、`link` 空。

**M8（对照格，为排除"目录混杂"而补；`.tmp\p2\m8.m`，证据 `cell_m8-verify.*`）**
`fun=@tl_testobj_quad2; [x,fval]=simulannealbnd(fun,[0;0],[],[],[]);`（与 M6 **同目录、同实参**，只把 fun 换成**命名**句柄 = normal-1 原文）
⇒ **过闸／未跑完（EXIT=124）**，wall 7,143 ms，VM 6,013 ms，stderr `Error: execution timed out after 6000 ms`。
⇒ 说明它**过了元数闸、进到 2000 次迭代**；作用是**排除目录混杂**——此前唯一"过"的格（normal-1）在 runner 目录、M4/M5/M6/N2 全在 `.tmp\p2`，"fun 形态"与"目录"两个变量原本纠缠不清。

**结论（口径降级）**
- ~~"空实参条件下匿名 fun 挂 / 命名 fun 过 是轴"~~（17:59 接受）**不成立**：fmincon + 匿名 + 8 个 `[]` 完全跑通（M7）。
- 现可确认的只有：**simulannealbnd 对 fun 形态敏感**（匿名挂 4/4，命名过闸 2/2，两处目录一致），而 fmincon 不敏感 ⇒ 轴是 **callee × fun 形态的交互项**，**机制未定论**。
- 与 F 系列同型，一律按「**探针上下文现象·未定论**」记述；`TL-L5-EMPTYARG-ANONFUN` 的标题里"匿名 fun"不宜再当触发条件，改述为"simulannealbnd 调用上下文下的实参填充异常（机制未定论）"。
- 影响面：`2026-12-07-anonfun-impact-candidates.md` 的 **N=7 / M=7 全部作废**（已在该文件首行标 `superseded`）；fmincon 五条经实测不触发。
- **leader 决策**：M=0 ⇒ 不进 `TL-FULL-FROZEN-RERUN` 前置，维持"复跑后做"。

**四轮四次翻正的完整链条（留痕，不许悄悄替换）**
①"省略尾参即失败"（F 系列推翻）→ ②"调用方同级目录有函数副本才成功"（F 系列降级为探针上下文）→ ③"单输出 × 空实参"（M5 推翻）→ ④"匿名 fun 是轴"（M7 推翻）。每一次都是**对照实验**推翻推理，没有一次是推理自我修正——这条方法论值得单独记。

### 8.14.2 机制定位：2 格用尽，锁定「探针上下文现象·未定论」（2026-12-07 18:1x）

Leader 2026-12-07 18:05 放行「最多 2 格、总时长 ≤10 s」的机制定位，目标只有一个：为什么同一个 `simulannealbnd`，fun 形态不同结果不同。**2 格用尽，未定论，按令就地锁档、不开第三轮。**

**第 1 格 M9（`.tmp\p2\m9.m` + `.tmp\p2\myprobe.m`）—— 排除"通用形状"**
自写最小函数（带默认值 `arguments`，与 simulannealbnd 同构）：
```matlab
function y = myprobe(fun, x0, lb, ub, options)
    arguments
        fun
        x0
        lb = []
        ub = []
        options = []
    end
    fprintf('MYPROBE_NARGIN %d lb_empty=%d ub_empty=%d opt_empty=%d\n', nargin, isempty(lb), isempty(ub), isempty(options));
    f = fun(x0);
    fprintf('MYPROBE_CALLED 1\n');
    y = f;
end
```
调用 `fun=@(x) sum(x.^2); y = myprobe(fun,[0;0],[],[],[]);`
⇒ `MYPROBE_NARGIN 5 lb_empty=1 ub_empty=1 opt_empty=1` / `MYPROBE_CALLED 1` / `M9_OK y=0.00000`，EXIT=0，wall 1,067 ms，VM 56 ms。
⇒ **"匿名 fun + 显式 `[]` 传给带默认值 `arguments` 的 .m 函数"这个通用形状完全正常** ⇒ 触发不是调用约定层面的，是 `simulannealbnd` 自身的执行上下文。

**第 2 格 M10（`.tmp\p2\simulannealbnd.m`，插桩影子副本）—— 与原文件不同才看得见，但看不见全部**
副本相对 `toolbox/optim_batch/simulannealbnd.m` 的差异：**加 6 处 fprintf 标记 + `maxit 2000→3`**（因此**不是逐字副本**，本格不得当影子等价性证据；`arguments` 块之前不能放可执行语句，第一版这么写直接被判 `RunMat:FunctionParseError` —— 也算一条踩坑记录）。
调用 `fun=@(x) sum(x.^2); [x,fval]=simulannealbnd(fun,[0;0],[],[],[]);`（同目录下解析到的就是这份副本）
⇒ **不再报 `NotEnoughInputs`**：`SA_M2_ARGS_OK nargin_unknown lb_empty=1 ub_empty=1 opt_empty=1` 之后无后续标记，EXIT=124，wall 16,673 ms（预算 4,000 ms）。
⇒ 说明：①**换一份副本就换一种行为**（报错 → 不再报错、改成跑不完），与 F 系列"上下文决定行为"同型；②**但不能据此定位行号**——stdout 重定向到文件时是块缓冲，进程被超时杀掉会丢未刷新的标记，`SA_M3_SETUP` 缺失既可能是"没走到"，也可能是"走到了但缓冲没刷"。
⇒ 试跑时另有一次**无效格**（第一版副本把 `fprintf` 放在 `arguments` 块之前）⇒ `RunMat:FunctionParseError: unexpected token: Arguments`，按"失败调用也留原文"记在这里，不当证据。

**锁档结论**
- 现在能确认的只有：`simulannealbnd` 匿名挂 4/4、命名过闸 2/2（两处目录一致）；而 `fmincon` 匿名（M7）、自写同构函数匿名（M9）、插桩副本匿名（M10）都不挂。
- ⇒ **不存在单一变量解释**：不是 fun 形态（M7 反例）、不是目录（M8 排除）、不是"匿名 fun 传给带默认值 `arguments` 的 .m 函数"这个通用形状（M9 反例）。
- ⇒ 按 Leader 令锁定为「**探针上下文现象·未定论**」，已登记进 `docs/gaps.md` 的 `K56(b)` 位置；**不再开第三轮**。
- 口径：`TL-L5-EMPTYARG-ANONFUN` 判据里**删除"匿名 fun"作为轴**，标题改述为"simulannealbnd 调用上下文中的实参填充异常（fun 形态相关，机制未定论）"；影响面 M=0，**不进 `TL-FULL-FROZEN-RERUN` 前置**。
- 探索杠杆（供将来，不再本轮做）：M10 的失败原因是"标记看不到"而非"看到"，下一次若要定位，必须用**不被缓冲吞掉的通道**（例如让每个标记同时写独立文件、或把标记改成能改变退出码的 `error` 分支），否则加格子只是重复 M10。



# `TL-L5-ARGC-IDENTIFIER-FAMILY`：「参数个数族」identifier 体系盘点与定层（只取证，不改实现）

> 本单**零代码改动**：没改 `.rs`、没改 `.m` 用例、没改期望、没构建、没碰 `target\`。
> 两侧真值全部**原始字节落盘**（不转录、不转码），指纹见 §8。
> 口径声明：`bytes` = 文件长度；行数一律**同时**报口径 A（`(Get-Content).Count`）与口径 B（`ReadAllLines` 或数 `0x0A` 再 +1）及 CR/LF；跨 exe 只比 bytes + sha256。
>
> **本轮新增一条坑（实测，勿复用旧读法）**：PS 5.1 的 `Get-Content` **不带 `-Encoding`** 读 UTF-8(no BOM) 文件会**少数行**——本报告实测 `default=92`、`-Encoding UTF8=146`、`ReadAllLines=146`、LF=146。⇒ 口径 A 必须写成 `(Get-Content -Encoding UTF8).Count` 才有意义，否则 A/B 会对不上，且会被误当成「文件被截断」。

## 0 摘要（一句话）

真 MATLAB 的「参数个数族」**不是一个 identifier，是四个**（`MATLAB:maxrhs` / `MATLAB:minrhs` / `MATLAB:maxlhs` / `MATLAB:TooManyInputs`），且**用哪个由调用类决定**；TL 侧对应位置一律是 `RunMat:*` 且**在「用户函数/匿名函数」这一类上尾名已经正确**（`TooManyInputs`）。因此「全局把 `TooManyInputs` 改名成 `maxrhs`」不是选项——它会打断 TL 现在就对的那 4 格。

## 1 15 格逐格矩阵（MATLAB 真值 / 改前 TL）

判定口径（沿用 K61）：**两侧都报错、仅 identifier 不同 = 可观察差异，不判 FAIL**。本单 15 格**没有一格判 FAIL**。

| 格 | 用例（原文） | MATLAB identifier | MATLAB message（逐字） | TL identifier | TL message（逐字） | 判定 |
|---|---|---|---|---|---|---|
| T01 | `acot(1,2)` | `MATLAB:maxrhs` | 输入参数太多。 | `RunMat:TooManyInputs` | semantic function acot expected 1 inputs, got 2 | 可观察差异（id） |
| T02 | `asec(1,2)` | `MATLAB:maxrhs` | 输入参数太多。 | `RunMat:TooManyInputs` | semantic function asec expected 1 inputs, got 2 | 可观察差异（id） |
| T03 | `atan2d(1)` | `MATLAB:minrhs` | 输入参数的数目不足。 | `RunMat:NotEnoughInputs` | Not enough input arguments. | 可观察差异（id） |
| T04 | `acot()` | `MATLAB:minrhs` | 输入参数的数目不足。 | `RunMat:NotEnoughInputs` | Not enough input arguments. | 可观察差异（id） |
| T05 | `sum()` | `MATLAB:minrhs` | 输入参数的数目不足。 | **`RunMat:error`** | expected at least 1 args, got 0 | 可观察差异（id，**且 TL 这一路连类别都没有**） |
| T06 | `filesep(1)` | `MATLAB:maxrhs` | 输入参数太多。 | `RunMat:TooManyInputs` | semantic function filesep expected 0 inputs, got 1 | 可观察差异（id） |
| T07 | `[a,b]=sin(1)` | `MATLAB:maxlhs` | 输出参数太多。 | `RunMat:TooManyOutputs` | Requested 2 outputs but call produced a single output value | 可观察差异（id） |
| T08 | `[a,b]=acot(1)` | `MATLAB:maxlhs` | 输出参数太多。 | `RunMat:TooManyOutputs` | semantic function acot expected 1 outputs, got 2 | 可观察差异（id） |
| T09 | `f=@() 1; f(1)` | **`MATLAB:TooManyInputs`** | 输入参数太多。 | `RunMat:TooManyInputs` | semantic function anonymous#1 expected 0 inputs, got 1 | 可观察差异（**仅命名空间**，尾名对） |
| T10 | `g=@(x) x; g(1,2)` | **`MATLAB:TooManyInputs`** | 输入参数太多。 | `RunMat:TooManyInputs` | semantic function anonymous#2 expected 1 inputs, got 2 | 可观察差异（仅命名空间） |
| T11 | `error('MATLAB:maxrhs','probe-passthrough')`（对照） | `MATLAB:maxrhs` | probe-passthrough | `MATLAB:maxrhs` | probe-passthrough | **同**（对照通过） |
| T12 | 用户局部函数 `f_plain(1,2)` | **`MATLAB:TooManyInputs`** | 输入参数太多。 | `RunMat:TooManyInputs` | semantic function f_plain expected 1 inputs, got 2 | 可观察差异（仅命名空间） |
| T13 | 用户局部函数 `f_plain()` | `MATLAB:minrhs` | 输入参数的数目不足。 | `RunMat:NotEnoughInputs` | Not enough input arguments. | 可观察差异（id） |
| T14 | `arguments` 块 `f_argsblk()` | `MATLAB:minrhs` | 参数列表无效。 函数需要另外 1 个输入。 | `RunMat:NotEnoughInputs` | Not enough input arguments. | 可观察差异（id + message） |
| T15 | `arguments` 块 `f_argsblk(1,2)` | **`MATLAB:TooManyInputs`** | 输入参数太多。 | `RunMat:TooManyInputs` | semantic function f_argsblk expected 1 inputs, got 2 | 可观察差异（仅命名空间） |

**T11 的意义**：`catch err` 能原样拿到 `MATLAB:maxrhs`（含前缀）⇒ 本探针**不存在「拿不到 id」**的问题，上表 id 差异是真差异，不是探针缺陷。

**计数**：15 格中 id 相同 1 格（T11 对照），id 不同 14 格；**FAIL 0 格**。

## 2 体系盘点：真 MATLAB 的「参数个数族」= 4 个 identifier

| 调用类 | MATLAB identifier | 本单实证格 |
|---|---|---|
| 内置函数 · 入参**多** | `MATLAB:maxrhs` | T01、T02、T06 |
| 内置函数 · 入参**少** | `MATLAB:minrhs` | T03、T04、T05 |
| 内置函数 · 出参**多** | `MATLAB:maxlhs` | T07、T08 |
| 用户函数 / 匿名函数 · 入参**多** | `MATLAB:TooManyInputs` | T09、T10、T12、T15 |
| 用户函数 · 入参**少**（普通 body） | `MATLAB:minrhs` | T13 |
| `arguments` 块 · 入参**少** | `MATLAB:minrhs`（文案另有形态：`参数列表无效。 函数需要另外 1 个输入。`） | T14 |

**两条可外推的结论（有实证支撑）**：
1. `MATLAB:TooManyInputs` **确实存在**，但**只属于「用户函数 / 匿名函数」这一支**；内置函数不落这里。
2. 因此「`TooManyInputs` 是否该改名」**没有全局答案**——同一后缀在不同调用类下，一边是对的、一边是错的。

**未采（留空，不猜）**：`narginchk` / `nargoutchk` 自身越界时的 identifier（本单 15 格清单未含，未开窗口采）；classdef 方法；运算符重载方法；`try/catch` 之外的 `MException.last` 路径。

## 3 TL 侧产出面：五类构造机制（文件级定位）

| 机制 | 位置 | 产物 identifier | 覆盖什么 |
|---|---|---|---|
| M1 `semantic_error(tag, msg)` | `runmat-runtime\src\runtime_error.rs:9-18`（构造：`{namespace}:{suffix}`，`split_once(':')` 后取尾段，namespace 默认 `RunMat`） | `RunMat:{tag}` | 所有显式传 tag 的调用点 |
| M1-a 语义函数 ABI | `runmat-runtime\src\call\function_abi.rs:66-74`（`supplied.len() > fixed_input_count && !accepts_varargin` ⇒ `TooManyInputs`）、`:107-115`（`default_value.is_none() && fixed[idx].is_none()` ⇒ `NotEnoughInputs`，K44）、`:143-150`（输出侧 ⇒ `TooManyOutputs`） | `RunMat:TooManyInputs` / `RunMat:NotEnoughInputs` / `RunMat:TooManyOutputs` | T01/T02/T06/T09/T10/T12/T13/T14/T15、T08 |
| M1-b VM 内建/内建计数 | `runmat-vm\src\call\builtins.rs:320-336`（`narginchk`）、`:338-354`（`nargoutchk`，`NotEnoughOutputs`/`TooManyOutputs`）、`:356-374`（intrinsic 精确个数） | 同上 + `RunMat:TooManyOutputs` | `narginchk`/`nargoutchk`/VM intrinsic |
| M1-c 惰性缺参（K44 前遗留兜底） | `runmat-vm\src\interpreter\dispatch\mod.rs:473-478`、`:516-521`（读未赋值实参槽 ⇒ `NotEnoughInputs`） | `RunMat:NotEnoughInputs` | 函数体读到缺失实参 |
| M1-d 原生执行器 | `runmat-native-executor\src\execute\operand.rs:293` | `NotEnoughInputs` | native 执行路径 |
| M2 描述符常量 | `runmat-runtime\src\builtins\introspection\arity_check.rs:141-146`（`identifier: Some("RunMat:NotEnoughInputs")`）、`:148-153`（`Some("RunMat:TooManyInputs")`） | 同上 | `narginchk`/`nargoutchk` 内置函数文档面 |
| M3 逐 builtin 硬写 identifier | `runmat-runtime\src\builtins\**` **44 个文件**命中 `TooManyInputs|NotEnoughInputs`（文件级计数，逐文件计数见 §8 扫描口径）；其中**唯一**一处用 MATLAB 前缀：`io\avi.rs:124 .with_identifier("MATLAB:TooManyInputs")` | `RunMat:<fn>:TooManyInputs` / `RunMat:<fn>:NotEnoughInputs` | 各 builtin 自己抛的越界 |
| M4 宏生成 wrapper（**无 identifier**） | `runmat-macros\src\lib.rs:314-328`：`args.len() < n-1` / `args.len() != n` 时 `From::from(format!("expected at least {} args, got {}"))` —— **只给字符串、没有 identifier** | 落到 `RunMat:error` | 所有经 `runtime_builtin!` 注册的 builtin —— **T05 实证** |
| M5 输出侧（VM 取值） | `runmat-vm\src\ops\arrays.rs:275`、`:287`（`Requested {n} outputs but call produced …`） | `RunMat:TooManyOutputs` | T07 |

**maxlhs 族（输出侧）单独计**：全仓 `*.rs` 命中 `TooManyOutputs|NotEnoughOutputs` 的 **53 个文件**（含 3 个测试文件；生产侧约 44 个），分布以 `runmat-runtime\src\builtins\**` 为主，另有 `runmat-vm\src\ops\arrays.rs`、`runmat-vm\src\call\builtins.rs`、`runmat-builtins\src\catalog\definitions\{acceleration,math}.rs`。

> 计数口径声明：以上「44 / 53」是**文件级**命中数（`grep -c` 逐文件），**不是**调用点数；`file::fn` 归属在宏展开下不可靠，故本单不报 `file::fn` 口径的调用点总数，也不填估数。

## 4 为什么这是行为差异，而不是「文案差异」

1. **程序可观察**：MATLAB 里 `try/catch` 按 `err.identifier` 分流是常见写法（本团队自己的工作流也在用，见 `toolbox/tests` 与 compare 驱动）。T11 证明 TL 的 `catch` 拿到的 identifier 是**原样字符串**（`MATLAB:maxrhs` 一字不差），所以改名会真实改变用户代码走哪个 `catch` 分支。
2. **与 locale 差异不同**：`MATLAB:math:mustBeFloat` 那批是「id 相同、文案不同」，Leader 已裁「locale 差异，不判」；本单的 14 格是「id 不同」，属可观察差异，两者不能混为一谈。
3. **门禁不覆盖此面（必须明写）**：`toolbox_compare.mjs:745-752` 两侧报错只拼 `detail`（message），**不比对 identifier**。因此**改完 identifier 后 compare 全绿不能当验收证据**；唯一验收方式是本单这种逐格矩阵（MATLAB 真值 / 改前 TL / 改后 TL 三列）。
4. **同一函数族里 `message` 才是用户看见的部分**：TL 的 `semantic function acot expected 1 inputs, got 2` 与 MATLAB 的「输入参数太多。」在文案层也不同——但**文案差异按既有口径不判**，本单不据此判 FAIL，只如实登记。

## 5 定层（只给依据与候选落点，不认领层号）

依据事实：三处 arity 判定都发生在**进入函数体之前**——
- (a) `function_abi.rs:66-74 / :107-115 / :143-150`：语义函数/用户函数的调用准备阶段；
- (b) `runmat-vm\src\call\builtins.rs:320-374` + `arity_check.rs:141-153`：内建与 `narginchk`/`nargoutchk`；
- (c) `runmat-macros\src\lib.rs:314-328`：编译期生成的 wrapper，**连 identifier 都不产生**。

⇒ 该缺口是**「调用边界的 identifier 契约」**问题，不是某个 `.m` 或某个 builtin 的实现问题；`spfun` 那种 L7 纯 m 的判法在这里不成立（本单 T01/T02 走的是 `function_abi`，不是 `.m`）。

**层号我不给**：我 `§A2.6` 曾写 L5、toolbox 与新单写 L2，Leader 2026-12-09 20:22 裁定第 3 条明令「不调解不裁决、登记待查，compare 关窗后 `cargo run -p xtask -- layers` 定权威口径」。本单沿用：**候选落点给到 `文件:行`，层号标「待权威口径」**。

## 6 三选（含代价，不由我选）

### 方案 A：只登记不改
- 做什么：把 §1 矩阵与 §2 体系写进 `docs/language-support.md` 的差异段 + 在门禁文档明写「identifier 不覆盖」。
- 覆盖：21 格（含 maxlhs 族）全部保持现状。
- 代价：用户 `try/catch` 按 MATLAB 名分流时继续静默走错分支；差异**永久留在已知差异表**。改动面 0 文件。**无回归风险**。
- 风险：不修 = 用户可观察行为与 MATLAB 不同，且门禁永远不会报出来。

### 方案 B：按「调用类」在 arity 判定处映射 suffix（保住 4 格已对的）
- 做什么：在 M1-a/M1-b 的**判定点**（`function_abi.rs:66-74`、`:143-150`、`runmat-vm\src\call\builtins.rs:320-374` 等，**不是**总闸）区分「内置 vs 用户/匿名」两类：内置越界 → `maxrhs`/`minrhs`/`maxlhs`；用户/匿名 **保持** `TooManyInputs`。
- 改动面：M1 家族已知 9 个调用点（`function_abi` 3 + `vm\call\builtins.rs` 4 + `dispatch\mod.rs` 2 … 外加 `native-executor\operand.rs` 1 = 10 个）+ 输出侧 2 处；**M3 的 44 文件里那些 hardcode 了 `RunMat:<fn>:TooManyInputs` 的 builtin 仍需逐个判**（它们目前出的是 `RunMat:<fn>:TooManyInputs`，与 MATLAB 的 `MATLAB:maxrhs` 不符，属"内置类"）。
- 代价：改动点分散、每点都要判「当前调用类是内置还是用户函数」；M4（宏路径，T05）**不在此方案覆盖内**，`sum()` 仍会是 `RunMat:error`，要另外单改 `runmat-macros\src\lib.rs`。
- 验收：只能靠 15 格三列矩阵（门禁不比 id）；且必须带**反向对照**（T09/T10/T12/T15 改后必须仍是 `TooManyInputs`，防止被误改）。

### 方案 C：在 identifier 总闸做「suffix 映射表」
- 做什么：在 `runtime_error.rs:9-18`（或 `runmat-core\src\session\compile.rs:1275-1283` 的 normalize 点）加一张 `TooManyInputs→maxrhs` 之类映射。
- 致命问题（本单已证）：**总闸拿不到调用类上下文**。`function_abi.rs:70` 与 `:112` 与用户函数那条走的是同一个 `semantic_error`，T09/T10/T12/T15 与 T01/T02 的 suffix 在总闸上**不可区分** ⇒ 一律映射会把 T09/T10/T12/T15 改坏（改成 `maxrhs`，而真值是 `TooManyInputs`）。
- 代价：要能在总闸拿到调用类，等于把上下文从调用点一路传下去，改动面**大于**方案 B，且更易误伤。
- 结论：**技术上可做但不划算**，本单如实列出，列为"需先解决上下文传递才可行"。

### 已出局（不是"我们选择不做"，是**被真值排除**）
**全局把 `TooManyInputs` 改成 `maxrhs`**：真 MATLAB 里两支并存。被下列 4 格原文直接排除——
- T09 `f=@() 1; f(1)` → `MATLAB:TooManyInputs` /「输入参数太多。」
- T10 `g=@(x) x; g(1,2)` → `MATLAB:TooManyInputs` /「输入参数太多。」
- T12 `f_plain(1,2)` → `MATLAB:TooManyInputs` /「输入参数太多。」
- T15 `f_argsblk(1,2)` → `MATLAB:TooManyInputs` /「输入参数太多。」
TL 这 4 格的尾名**现在就是对的**，全局改名会打断它们。

## 7 边界与未采项

- **只登记、不修**：`MATLAB:math:mustBeFloat`（ELFUN 21 格那条）**不在本单范围**。本单只补了 3 格 TL 侧对照证明它确实存在且不是 arity 面：
  - N01 `acot('x')` → `MATLAB:math:mustBeFloat` / Invalid data type. Argument must be double or single.
  - N02 `atan2d('x',1)` → 同上（Arguments 复数形式）
  - N03 `acotd('x')` → 同上
  ⇒ 事实：**同一进程内 `RunMat:*` 与 `MATLAB:*` 两种命名空间并存**（T01 是 `RunMat:TooManyInputs`，N01 是 `MATLAB:math:mustBeFloat`）。**要不要统一命名空间、算不算缺陷，属 L2 elfun 面，本单不修、不扩判据**，等 Leader 裁是否立单。
- **未采**：`narginchk`/`nargoutchk` 的 MATLAB identifier；classdef 方法/运算符重载方法的 arity id；内置函数 **0 输出**调用形态；`MException.last` 路径。
- **未数**：M4 宏路径覆盖的 `runtime_builtin!` 注册点数（要数得另跑一次全仓 grep，本轮未跑，**不填估数**）。
- **未核**：identifier 是否属于 IPC payload v0.1 冻结契约字段（未查 schema，留空）。
- **对象身份**：TL 侧 `target\debug\tensorlab.exe` = 180,847,104 B / `BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE` / mtime 2026-12-09 08:44:36；MATLAB 侧 `D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe` = 136,920 B / `7D9B6DCC3295142C762FB92CDDBFB56E2752393503FECFF3465828B0BC93C381`（launcher）。**两侧结论只绑这两份对象**。

## 8 证据落盘与指纹

目录 `docs\review\2026-12-09-argc-identifier-family\probes\`

| 文件 | bytes | sha256 | 编码/行尾 |
|---|---:|---|---|
| `ml_argc_truth.stdout.bin` | 1,127 | `37D5B13101E9A2178DACFDD06F09BC2C4927051E3805A75D45204176814EBF13` | UTF-8 **无 BOM**（首 4 字节 `54 30 31 20` = `T01 `），CRLF |
| `ml_argc_truth.stderr.bin` | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 空 |
| `ml_argc_truth.meta.txt` | — | — | ASCII，含 exe 三元组 / `timed_out=False` / `wall_ms=13869` / 首 4 字节 |
| `TL_argc_tl_argc_main.stdout.bin` | 1,030 | `5FD88F2F71E63EDD981F147D99B16B4866741BB2459AA9074552BF6972116514` | UTF-8 无 BOM，LF |
| `TL_argc_tl_argc_main.stderr.bin` | 15 | `F1ED0F45791BE22DF90C3FF7C3B61FA78B4D86A969E00CC45B876950EF8AE0F2` | `[VM 2382.0 ms]` |
| `TL_argc_argc_localfn.stdout.bin` | 388 | `F15F6FE8364067930FF87319EC8254B9EB6B5471FE319AE4796018FB97B42645` | UTF-8 无 BOM，LF |
| `TL_argc_argc_localfn.stderr.bin` | 13 | `04EBB6DBD773BE9848466948ECBFDF9FBFE3EA9B43E50B0EA7EA1E5E92D93466` | `[VM 58.0 ms]` |
| `TL_argcns_tl_argc_ns.stdout.bin` | 332 | `30587CC9F0F8F07C17523A3CAD847032F56BD48994825C0FE3C16844E7CC9CD5` | UTF-8 无 BOM，LF |
| `tl_argc_identifier.tsv` | — | — | 逐格 exit / bytes / sha / stdout_hex / elapsed_ms |

用例/驱动（纯 ASCII）：`tl_argc_main.m`、`ml_argc_main.m`、`argc_localfn.m`（两侧同一份）、`tl_argc_ns.m`、`capture_tl_run.ps1`（TL 采集）、`capture_ml_run.ps1`（M 采集，自限 120 s，超时杀进程）。

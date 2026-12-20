# ADDENDUM-02：命名空间面 7 格真值（含 `narginchk`/`nargoutchk`）+ 一处探针构造缺陷的红

> 承接 `REPORT.md`（`TL-L5-ARGC-IDENTIFIER-FAMILY`）§7 的「未采」项。本件**只增不改**，`REPORT.md` 未改动。
> 两侧同批：同一份 `.m`、同一 label、`try/catch` 显式取 `err.identifier` 与 `err.message`（不靠 stderr 文本推断），逐格记「是否抛错」。

## 1 七格三列

| 格 | 用例（原文） | ML 是否抛错 | MATLAB identifier | MATLAB message（逐字） | TL identifier | TL message（逐字） | 判定 |
|---|---|---|---|---|---|---|---|
| N01 | `acot('x')` | 抛错 | `MATLAB:math:mustBeFloat` | 数据类型无效。参量必须为双精度值或单精度值。 | `MATLAB:math:mustBeFloat` | Invalid data type. Argument must be double or single. | **id 相同**；文案差异（locale）→ 不判 |
| N02 | `atan2d('x',1)` | 抛错 | `MATLAB:math:mustBeFloat` | 数据类型无效。参量必须为双精度值或单精度值。 | `MATLAB:math:mustBeFloat` | Invalid data type. Arguments must be double or single. | **id 相同**；文案差异（且单/复数不同）→ 不判 |
| N03 | `acotd('x')` | 抛错 | `MATLAB:math:mustBeFloat` | 数据类型无效。参量必须为双精度值或单精度值。 | `MATLAB:math:mustBeFloat` | Invalid data type. Argument must be double or single. | **id 相同**；文案差异 → 不判 |
| N04 | 局部函数内 `narginchk(2,3)`，被 `g_nin(1)` 调用（**不接输出**） | 抛错 | `MATLAB:narginchk:notEnoughInputs` | 输入参数的数目不足。 | `RunMat:NotEnoughInputs` | narginchk: expected at least 2 input arguments, got 1 | 可观察差异（id） |
| N05 | 局部函数内 `nargoutchk(2,3)`，函数声明 1 个输出、被 `y=g_nout2()` 调用 | 抛错 | `MATLAB:nargoutchk:notEnoughOutputs` | 输出参数的数目不足。 | `RunMat:NotEnoughOutputs` | nargoutchk: expected at least 2 output arguments, got 1 | 可观察差异（id） |
| N06 | （v1 缺陷格，作废重跑）`y=g_nin(1)`，`g_nin` 声明 **0 个输出** | 抛错 | `MATLAB:TooManyOutputs` | 输出参数太多。 | `RunMat:NotEnoughInputs` | narginchk: expected at least 2 input arguments, got 1 | **两边测的不是同一件事**，本格作废，见 §2 |
| N07 | （v1 缺陷格，作废重跑）`y=g_nout()`，`g_nout` 声明 **0 个输出** | 抛错 | `MATLAB:TooManyOutputs` | 输出参数太多。 | `RunMat:NotEnoughOutputs` | nargoutchk: expected at least 2 output arguments, got 1 | **同上作废**，见 §2 |

三种可能（Leader 要求分开写）在这 7 格里**只出现第一种**：① MATLAB 有 id 且抛错 —— 7/7；② 无 id 但抛错 —— 0 格；③ **不抛错 —— 0 格**（无一行 `NO_ERROR`）。

## 2 红：N04/N05 v1 是**我的探针构造缺陷**，作废、不参与结论

- **现象**：v1 我写的是 `y=g_nin(1)` / `y=g_nout()`，而这两个局部函数**声明了 0 个输出**（`function g_nin(a) … end`）。
- **后果**：MATLAB 在**进入函数体之前**就因「请求 1 个输出、函数只声明 0 个」报 `MATLAB:TooManyOutputs`，`narginchk`/`nargoutchk` **根本没执行**。TL 侧没有这道前置检查，于是照常进入函数体、报出 `RunMat:NotEnoughInputs` / `RunMat:NotEnoughOutputs`。
- ⇒ 那两格的 id 差异**不是 narginchk/nargoutchk 的差异**，而是「输出个数前置校验有无」的另一件事。**已作废**，改为 v2（N04 不接输出；N05 声明 1 个输出）。修正后 N04/N05 才是同一件事的对照。
- **顺带产生一条真事实**（不属本单结论，仅登记）：`y = f()` 请求输出多于函数声明输出时，MATLAB 报 `MATLAB:TooManyOutputs`，TL 该路径未做前置校验。

## 3 对 `REPORT.md` §7 一句表述的**订正**（重要，防止被引成「伪造命名空间」）

`REPORT.md` §7 写「同一进程内 `RunMat:*` 与 `MATLAB:*` 两种命名空间并存」。该**事实仍成立**（T01 出 `RunMat:TooManyInputs`、N01 出 `MATLAB:math:mustBeFloat`），但**含义须订正**：

- 订正后表述：**`MATLAB:math:mustBeFloat` 与真值 id 完全相同**，属**已对齐面**，不是缺陷；不能据此得出「TL 伪造了 MATLAB 命名空间」。
- 因此「命名空间是否该统一」这个问题**在 `math:mustBeFloat` 这一面上不成立**（已经一致）；真正不一致的仍是 arity 族（`RunMat:TooManyInputs` vs `MATLAB:maxrhs` 等）与 `narginchk`/`nargoutchk` 族（`RunMat:NotEnoughInputs` vs `MATLAB:narginchk:notEnoughInputs`）。

## 4 新增事实：`narginchk`/`nargoutchk` 在 MATLAB 有**自己的命名空间段**

真值是 `MATLAB:narginchk:notEnoughInputs` / `MATLAB:nargoutchk:notEnoughOutputs`——**既不是** `maxrhs`/`minrhs`，也不是 `TooManyInputs`。⇒ 「参数个数族」若要对齐，分类表还得再拆出一支：**由 `narginchk`/`nargoutchk` 自身抛出的越界**。TL 侧对应 `RunMat:NotEnoughInputs` / `RunMat:NotEnoughOutputs`（`runmat-vm\src\call\builtins.rs:320-354`，以及描述符常量 `builtins\introspection\arity_check.rs:141-153`）。

## 4b 按「调用类」的四支分类（Leader 2026-12-09 21:01 裁定：每支至少 1 格 ML 真值 + 1 格 TL 对照）

| 支 | 调用类 | MATLAB identifier | 本件/本单的 ML 真值格 | TL 对照格 | 一致？ |
|---|---|---|---|---|---|
| Ⅰ | 内置函数越界**入参** | `MATLAB:maxrhs` / `MATLAB:minrhs` | T01/T02/T06（maxrhs）、T03/T04/T05（minrhs） | 同格 TL：`RunMat:TooManyInputs` / `RunMat:NotEnoughInputs`（T05 更弱：`RunMat:error`） | 否 |
| Ⅱ | **用户函数 / 匿名函数**个数越界 | `MATLAB:TooManyInputs` | T09/T10/T12/T15 | 同格 TL：`RunMat:TooManyInputs`（尾名对，仅命名空间段不同） | 否（仅命名空间） |
| Ⅲ | **显式校验调用** `narginchk`/`nargoutchk` | `MATLAB:narginchk:notEnoughInputs` / `MATLAB:nargoutchk:notEnoughOutputs` | N04、N05 | 同格 TL：`RunMat:NotEnoughInputs` / `RunMat:NotEnoughOutputs` | 否 |
| Ⅳ | **输出侧**个数越界 | `MATLAB:maxlhs`（超出函数可返回数）/ `MATLAB:TooManyOutputs`（请求多于声明） | T07/T08（maxlhs）、N06/N07（TooManyOutputs） | T07/T08 TL：`RunMat:TooManyOutputs`；**N06/N07 TL 未报该错**（见 §4c） | 否 |

> **结构结论（本单最重要的一句）**：identifier 的分段单位是**「校验函数 / 调用类」**，**不是**「整进程统一一个命名空间」。同一进程里 `math:mustBeFloat`（已与真值一致）、`TooManyInputs`（Ⅱ 支正确）、`maxrhs`/`minrhs`/`maxlhs`（Ⅰ/Ⅳ 支缺失）、`narginchk:*`/`nargoutchk:*`（Ⅲ 支缺失）四类共存——所以任何"全局改名/全局换命名空间"的方案都必然打断其中一支，修法只能**按支落点**。

## 4c 新缺口 **`K62`**（编号已落 `docs\gaps.md`；不单独立单，Leader 裁定并入下一批 arity 实现）

- **事实**：`y = g_nin(1)`，而 `g_nin` 声明 **0 个输出** ⇒ MATLAB 在**进入函数体之前**报 `MATLAB:TooManyOutputs` /「输出参数太多。」；**TL 未做该校验**，直接进函数体（本单 v1 的 N06/N07 两格就是它暴露出来的）。
- **触发条件（写死）**：调用处请求的输出个数 **> 函数声明（或可产生）的输出个数** ⇒ 应在进入函数体前失败。
- **处置**：本单**不改码**；并入「下一批 arity 实现」一并处理，`gaps.md` 编号由 platform 分配（已请 platform 给号）。
- **与 §2 的关系**：这是 §2 那处探针缺陷**顺出来的真缺口**，不是我造的题；但**不得**把 N06/N07 两格当作 narginchk 的证据使用。

## 4d 限定条件：本件全部格子的 identifier 是「原始串口径」（toolbox-lead 2026-12-09 21:04 实测补充）

**他测到的事实**（冻结 exe `BB986306…79DE`，`run3.cjs imnoise_ns`，EXIT=0）：m 内 `try/catch` 读到的 `e.identifier`——`error('MATLAB:a:b','x')` → `MATLAB:a:b`；`error('images:c:d','x')` → **`images:c:d`（顶层未被替换）**；`error('Control:design:lqr2','x')`、`error('nosuchns:e:f','x')` 均**原样**。而 `compile.rs:1275-1283` 的 `normalize_error_namespace` 确实存在、`run.rs:1540-1543` 确实每次上层 run 失败都调 —— 但它**只作用于逃逸到会话边界的错误**，被 m 内 `catch` 住的错误不经过那条路径。

**对本件的三点影响（不改变结论，但必须写明）**
1. 我 15 + 7 共 22 格**全部在 m 内 `catch` 里读 identifier** ⇒ 记到的是 **builtin/运行时产出的原始串**，未经任何命名空间改写。所以「TL 侧 = `RunMat:*`」是**原始串口径**，不是「用户最终看到」的口径。
2. **不改变 4b 的四支结论**：那条改写**只切第一段冒号前**、suffix 原样保留 ⇒ `maxrhs` vs `TooManyInputs` 这类 **suffix 差异不可能**被它修复；Ⅱ 支（`TooManyInputs` 尾名已对）也不受影响。
3. 另测：**CLI 通道不显示 identifier**（`error('images:c:d','boom')` → EXIT=1、stdout 0 B、stderr 34 B 仅 `Error (line 1): boom`），与我上轮记录一致；门禁 `toolbox_compare.mjs:360-365` 同样在 m 内 catch ⇒ **门禁看到的也是原始串**，若要对齐 MATLAB 完整 id，m 里必须原样写完整 id。
   - **由 toolbox-lead 21:10 补的边界（已认）**：`normalize_error_namespace` 只在 `session\run.rs:1540-1543` 的上层 run 出口调 ⇒ **CLI 通道不能作为 identifier 的验收通道**：id 没出现既不等于「被改对」也不等于「缺失」。**验收矩阵必须一律走 m 内 `try/catch` 读 `e.identifier`**；本件 22 格已经全部是这条路径。
4. 一条**不计入本单任何一支**的新可见性：无冒号 identifier 被发明成 `RunMat:compatibility:ErrorUnqualifiedIdentifierExtension` —— 那是 compat 门的行为，与 `maxrhs`/`minrhs`/`maxlhs`/`narginchk:*` 四支无关，排族时**不要算进 `maxrhs` 一族**。

## 5 未采（仍然留空）

- `narginchk`/`nargoutchk` 的「太多」方向（`maxrhs` 对应格）：本批只做了 toofew 方向，too many 方向未采。
- `math:mustBeFloat` 这个 identifier 在 TL 侧**由哪一处代码产生**：本轮 grep 未定位到字面量（`MATLAB:math` 全仓 0 命中），**未定位即未定位，不猜**。
- classdef 方法 / 运算符重载方法的 arity id。

## 6 证据指纹

| 文件 | bytes | sha256 | 编码/行尾 |
|---|---:|---|---|
| `probes\ml_argc_ns_extra.stdout.bin`（v1，含作废格） | 539 | `67F5D015688A1B9A09E701F99D0662969973D6376631B7B90525320D38470F92` | UTF-8 无 BOM，CRLF |
| `probes\ml_argc_ns_extra2.stdout.bin`（v2，N04/N05 修正） | 222 | `EC987DE30541751003E3D1A78B224210FE515162232F3379E1914EB327D88E66` | UTF-8 无 BOM，CRLF |
| `probes\TL_argcns2_argc_ns_extra.stdout.bin`（v1，TL 侧） | 564 | `D6A0ED182732583D3F69FDB17D9B7341595634A7D103703667C062447CD8C60E` | UTF-8 无 BOM，LF |
| `probes\TL_argcns3_argc_ns_extra2.stdout.bin`（v2，TL 侧） | 246 | `FE36CDF003550BC758D6A640C451267D430C86072C098B3AF9546110527277C5` | 纯 ASCII，LF |
| `probes\ml_argc_ns_extra2.stderr.bin` | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 空 |
| `probes\argc_ns_extra.m`（v1） | 1,041 | — | 纯 ASCII |
| `probes\argc_ns_extra2.m`（v2） | 731 | — | 纯 ASCII |

MATLAB 侧对象同 `REPORT.md` §8（launcher 136,920 B / `7D9B6DCC…C381`）；两次 `-batch` 分别 `wall_ms=13589`、`14534`，`timed_out=False`，均未触 120 s。

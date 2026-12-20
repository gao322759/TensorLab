# 任务单面草稿：`nargin` 接口形状错（反射/参数校验无条件失败）

> 本文件是**单面草稿**（供 Leader 贴入看板任务、并分配任务 ID）。我不写看板。
> **任务 ID：`TL-L2-NARGIN-NAME-FORM`**（Leader 04:40 指派）。本文件已按该 ID 定稿。
> 起草人 numeric-core-lead；起草时刻见 §7。承接关系：从 `TL-L2-BASE-API-LASTWARN-NARGIN` 中**拆出 `nargin` 一半**，
> `lastwarn` 仍留在原单内收口。

## 0. 一句话

TL 的 `nargin` 只实现了「零参」形态（返回**当前函数**实际入参个数），**没有**「按名字/句柄查询某函数入参个数」的形态；
于是任何 `nargin('<name>')` 都被当作「参数给多了」，以 `RunMat:TooManyInputs :: nargin takes 0 arguments` 报错。
这不是「缺函数」，而是**接口形状错**：同一个名字的另一个同名接口被实现了，查询形态不存在。

## 1. 现状实测（双侧，同一 exe / 同一 MATLAB 会话形态）

| 表达式 | MATLAB R2026a | TL `C6BAF980…`（v2final 基线 exe） | 判定 |
|---|---|---|---|
| `nargin('sin')` | `1` | `RunMat:TooManyInputs :: nargin takes 0 arguments` | 缺陷 |
| `nargin('plus')` | `2` | 同上 | 缺陷 |
| `nargin('zzz_nonexistent_zzz')` | `error: MATLAB:narginout:notValidMfile` | 同上 `TooManyInputs` | 缺陷（**错误类别也错**） |

关键点（本单的核心，不只是「少个功能」）：

- MATLAB 对**不存在的名字**给的是 `notValidMfile`（「不是有效的 m 文件」）；
- TL 对**任何**名字都给 `TooManyInputs`（「你参数给多了」）。

两者语义方向相反：一个是「查不到目标」，一个是「调用方式错」。任何 `try … catch`、任何按错误标识分派的调用方，
在 TL 上都会走进**错误分支**（把「函数不存在」误判成「我的 nargin 调用写错了」），并且**永远拿不到 1 或 2**。

⇒ 这是**无条件失败**：不是「某些函数查不到」，而是「这条 API 在 TL 上不存在可用形态」。

## 2. 为什么必须单独立单（不塞进 lastwarn）

| 维度 | `lastwarn` | `nargin`（本单） |
|---|---|---|
| 缺陷性质 | **缺失**（`lastwarn` 被当未定义变量） | **形态错**（实现了同名接口的另一种形态） |
| 影响面 | warning 链（`warning`/`lastwarn` 配套） | **所有做反射或参数校验的代码**：`nargin(f)==0` 判可选参数、`nargin('foo')` 判存在性、按 nargin 分派重载 |
| 验收口径 | 默认 `[] []`；`warning('id','msg')` 后 `lastwarn` 返回 `msg` 与 id | **四形态 × 三情形**（§3） |
| 修法风险 | 低（新增一个内置） | 中（必须**不动**已有 0 参分支，否则大批 `.m` 回归） |

## 3. 验收：必须逐形态给结论（未取证形态写「未取证」，不许默认通过）

MATLAB `nargin` 至少有四种形态，本单要求逐条落地：

| # | 形态 | MATLAB 语义 | TL 现状 | 本单要求 |
|---|---|---|---|---|
| F1 | `nargin`（无参，函数体内） | 当前函数**实际**入参个数 | **已实现**（就是现在这个 0 参形态） | **不回归**：`f(1)` 内 `nargin` 仍为 1，`f()` 内为 0 |
| F2 | `nargin('<name>')` | 该函数声明的入参个数；名字不存在 ⇒ `MATLAB:narginout:notValidMfile` | `TooManyInputs` | **本单主修**：存在 ⇒ 整数；不存在 ⇒ 同款错误标识 |
| F3 | `nargin(fh)`（函数句柄） | 同上（按句柄指向的函数） | 未取证 | 取证后给结论；若实现成本超一屏，可拆后续单，但**必须在单内写明未取证** |
| F4 | `nargin(fh)` 对内置/匿名/重载 | 细则不同（取最小必需参数等） | 未取证 | 未取证不写结论，禁止照猜 |

三情形（正常 / 边界 / 错误）：

- 正常：`nargin('sin')==1`、`nargin('plus')==2`；
- 边界：空名字、多余参数形态（如 `nargin('sin',1)`）——MATLAB 侧须实测后再定预期，**本轮未取证**；
- 错误：不存在的名字 ⇒ `notValidMfile`（不允许返回 0，也不允许 `TooManyInputs`）。

## 4. 预期层与改动性质

- 候选实现位置：`third_party\runmat\runmat-runtime\src\builtins\introspection\`。同目录 `arity_check.rs` 是 `narginchk`/`nargoutchk`
  的实现，且 `RunMat:TooManyInputs` 标识就出自该文件（`arity_check.rs:150`、`:152`，本轮 grep 原文）；
  **`nargin` 本体本轮未定位到具体文件**（按名 grep 未命中，留给窗口内定位）。
- 若落地在 `third_party\runmat` ⇒ 属 **vendored 补丁**，必须登记 vendored diff（处理方式与 B1/B2 一致），不算 TL 自身层改动。
- 分层门：若只动 vendored builtin，`cargo run -p xtask -- layers` 违规边应保持 0，**必须原文附结果**。
- 本单**不涉及** `narginchk` / `nargoutchk`（已实现且有单测），不改。

## 5. 证据（本轮实测，原文见文件）

- 探针目录：`F:\软件开发\TensorLab\.tmp\k13\ln\`（`probe_ln.m` + `run_ml.bat` + TL 的 stdout/stderr + MATLAB 的 stdout/stderr）；
- 逐格原文、命令形态、每个文件的 bytes/sha256/mtime 表：见
  `F:\软件开发\TensorLab\docs\review\2026-12-09-l2-base-api-lastwarn-nargin\pre-evidence.md`
  （5,888 B / 103 行 / sha256 `B01790DAE1FD02E221769142029C82FC701E5C2A110026B3D540587A38E07C5C`）；
- 两侧均为**真实二进制实跑**：TL 用 `target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe`（`Start-Process` + `.ExitCode` 捕获），
  MATLAB 用 `D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -batch`（**不是** `bin\matlab.exe` 包装器）；「编译通过」不作为证据。

## 6. 风险（修法与验收的反向风险）

1. **不许改坏 F1**：`nargin`（无参）被大量 `.m` 代码依赖，新增 F2/F3 分支时不得触碰 0 参路径；验收含 F1 不回归格。
2. **不许「查不到就返回 0」**：那会把「函数不存在」静默成「这是一个 0 参函数」，属于**制造新的静默错误**（比现在的显式报错更坏）。
3. **不许只放开参数个数**：若修法仅仅「允许 `nargin` 收 1 个参数」而不真正解析名字，`nargin('sin')` 会返回别的值或仍失败 ⇒ 验收必须比对具体整数（1 / 2），不是「不报错即通过」。
4. 错误标识须对齐 MATLAB 语义（`notValidMfile` 类），若 TL 无对等标识，**须登记映射关系**而非静默换一个。

## 7. 状态

任务 ID 已定：**`TL-L2-NARGIN-NAME-FORM`**（Leader 04:40）。未改代码、未建 worktree、未构建、未占用构建窗口，等构建窗口。
证据采集时刻见 §5 引用文件的 mtime 表；本文件自身 bytes/sha256 由我在汇报消息中给出（不写入本文件内部）。

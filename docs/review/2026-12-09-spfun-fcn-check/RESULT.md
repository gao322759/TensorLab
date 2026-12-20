# spfun fcn 校验修复：改动与复跑结果（`TL-L7-SPFUN-FCN-CHECK-FIX`）

执行者：toolbox-lead｜时间：2026-12-09 21:37–21:40｜被测 exe：`target\artifacts\tensorlab-filename-v2-BB986306-20261209-084436.exe`（180,847,104 B / `BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE`）
纪律：**只改 `toolbox\ml_sparfun_spfun\spfun.m` 一个文件**；未起 cargo；改动前后各采一次 `toolbox/` 全树清单。

---

## §1 改动

| 项 | 改前 | 改后 |
|---|---|---|
| bytes | 889 | **1,732** |
| sha256 | `0A6F868E18B685A1C2267AF50E2E3F971A0E352C166A5E86716405D236396C7A` | **`91D509B8EAE55B81435EAAEFA34118BC1C400C2993FE4E2A9FA36E94DDEAEC65`** |
| LF / CR | — | 47 / 0 |

新增三段（插入在原 `:11` 的 S 类型校验**之前**；原有 `:15`–`:26` 的算法主体**一行未动**）：

1. **P3 元数**：`if nargin < 2; error('MATLAB:minrhs','Not enough input arguments.'); end`
2. **P1 FCN 类型**：`~isa(fcn,'function_handle') && ~ischar(fcn)` ⇒ `error('MATLAB:feval:argMustBeStringOrHandle', …)`
3. **P2 归一化**：`if ischar(fcn); fcn = str2func(fcn); end`

顺序理由：MATLAB 实测 `spfun(1,'abc')` 报的是 **FCN** 的错（不是 S 的 char 错）⇒ **fcn 校验必须早于 S 类型校验**。

### 一处「本可更省事但没用」的替代方案

`narginchk(2,2)` 也能拦少参，但**冻结 exe 实测其 identifier 是 `RunMat:NotEnoughInputs`，不是 MATLAB 的 `MATLAB:minrhs`**（见 §2 探测 A1）。为了对齐 identifier，改用**显式 `error('MATLAB:minrhs', …)`**。
旁注：`spfun.m` 改动前就已使用 `MATLAB:math:mustBeFloat` 这一命名空间，故本文件内沿用 `MATLAB:` 前缀是**既有风格**，不是本次新引入的惯例。

## §2 修复前的能力探测（决定用什么写法，不是猜）

脚本 `.tmp\spfun_p3\drv.m`（929 B / LF 35 / CR 0 / `BBE090922629A6BE744B4B8677884230A06241E1409CD0E80750017B54202121`）+ `.tmp\spfun_p3\arity_probe.m`（72 B / LF 4 / `92633E4EFB41D6A21681763ED7F3A3C81F9183320A96165C13F980B20DADC144`），EXIT=0，stdout 258 B / `D6528C901A655FCA9F45B6409E1672345B21A915C6715901A0360029DBF89090` / LF 10 / CR 0：

| 格 | 输出 |
|---|---|
| A1 `narginchk(2,2)` 少参 | `ERR id=RunMat:NotEnoughInputs` / `msg=narginchk: expected at least 2 input arguments, got 1` |
| A2 `narginchk(2,2)` 足参 | `NOERR r=[7 2]` |
| A3 `str2func('sqrt')` 后调用 | `NOERR class=function_handle val=2`（`sqrt(4)=2`） |
| A4 `isa` / `ischar` | `isa_fnhandle=1 isa_num=0 ischar_sqrt=1` |

⇒ 三条能力**都成立**：`isa(...,'function_handle')`、`ischar`、`str2func` 均可用；`narginchk` 的 id 与 MATLAB 不同（故不采用）。

## §3 复跑：6 格目标 + 3 格回归（同一 exe、同一脚本）

脚本 `.tmp\spfun_verify\TL_spfun_verify.m`（1,882 B / LF 76 / CR 0 / `802C8A77F020D59A2E81E692C9334CE20C17F539E01A4FB95CEF3399780FB1E4`）
流：`stdout` 727 B / LF 23 / CR 0 / `C6A18CFA1C8D377A6473DB1142662995287A84DFC1D8B35D4DB2BEE8F58D15A0`；`stderr` 15 B（`[VM 1012.0 ms]`）/ `C1E3383DFF00917D7FF3ACA8BD830396310BAE54C4DAB826D644CCC7F7E47595`；`exit` 2 B / `9A271F2A916B0B6EE6CECB2426F0B3206EF074578BE55D9BC94F6F3FE3AB86AA`（`0\n`）；MS=4,684

| 格 | 调用 | MATLAB R2026a 真值 | 改动后 TL 实测 | 判定 |
|---|---|---|---|---|
| U1a | `spfun(1,'abc')` | `MATLAB:feval:argMustBeStringOrHandle` | `ERR id=MATLAB:feval:argMustBeStringOrHandle` | **对齐** |
| U1b | `spfun(1,sparse([4 0;0 9]))` | 同上 id | 同上 id | **对齐** |
| U1c | `spfun(@sqrt,'abc')` | `MATLAB:math:mustBeFloat` | `ERR id=MATLAB:math:mustBeFloat` | **对齐** |
| U1d | `spfun(@sqrt,sparse([4 0;0 9]))` | `NOERR [2 0;0 3] nnz=2` | `NOERR val=[2 0;0 3] nnz=2` | **对齐（回归锚点）** |
| U2 | `spfun('sqrt',S)` | `NOERR [2 0;0 3] nnz=2`（char 作 fcn **被接受**） | `NOERR val=[2 0;0 3] nnz=2` | **对齐** |
| U3 | `spfun('sqrt')` | `MATLAB:minrhs` | `ERR id=MATLAB:minrhs` | **对齐** |
| R1 | `spfun(@(x)x+1,sparse([1 0;0 2]))` | 不涉及（回归） | `NOERR val=[2 0;0 3] nnz=2` | 通过 |
| R2 | `spfun(@sqrt,sparse(2,2))` 全零 | 不涉及（回归） | `NOERR class=double size=[2 2] nnz=0` | 通过（全零不再绕过校验后误判） |
| R3 | `spfun(@sqrt,sparse(single(...)))` | 不涉及（回归） | `NOERR val=[2 0;0 3]` | 通过（single 仍被接受） |

message 文案说明：m 侧用英文等价，**不逐字追 MATLAB 中文文案**（locale 不判）；identifier 为原样全写、带冒号。

## §4 「只改了一个文件」的机器证明（不是 diff 摘要，是逐文件判等）

同一枚举脚本在改动前后各跑一次，覆盖 `toolbox/` 下 **529** 个 `.m`：

| 清单 | bytes | sha256 | LF | CR |
|---|---|---|---|---|
| `raw\toolbox-tree-before-spfun.tsv` | 54,162 | `9520EF92C4837D19933DA09655B5167A4956E05E78C2F91C5F174DCDB2B349F2` | 530 | 0 |
| `raw\toolbox-tree-after-spfun.tsv` | 54,163 | `A50B3FAF1AA8E3FA19B812F011E7AC90036C122B2ECA3D1A5DF95B903E7E679E` | 530 | 0 |

`Compare-Object` 结果：**DIFF_LINES = 2**（一条 `<=` 一条 `=>`，同一路径）：

```
=> toolbox/ml_sparfun_spfun/spfun.m   1732  91D509B8EAE55B81435EAAEFA34118BC1C400C2993FE4E2A9FA36E94DDEAEC65
<= toolbox/ml_sparfun_spfun/spfun.m   889   0A6F868E18B685A1C2267AF50E2E3F971A0E352C166A5E86716405D236396C7A
```

⇒ **529 个里恰好 1 个 sha 变化，且变化的就是 `spfun.m`**；其余 528 个逐字节相同。

## §5 未做（不许当已完成）

- **正式门禁 `toolbox_compare` 的 sparfun 段 FAIL=0 未跑**：该脚本会覆盖写 `docs\testing\toolbox-report.md` 并动 `target\toolbox-tests\`，属 platform-eng-lead 的写入目标，**须其给窗口后才能跑**。本文件 §3 的九格是**行级证据**，不是门禁结论。
- 改动前的 `git status --porcelain -- toolbox` = **332 行**、`git diff --stat` = **23 个文件 / +827 / −196**（均**不是本次造成**，是既有未提交改动），见 `raw\TREE-SNAPSHOT-BEFORE.md`。

## §6 定性：**局部规避，不是修好了**（硬要求，禁止改写）

`MATLAB:minrhs` 这一处是对齐成功的，但它**没有修好底层缺陷**，只是本函数绕开了它：

- TL 的 `narginchk(2,2)` 少参时报 **`RunMat:NotEnoughInputs`**（本文件 §2 探测 A1 实测）；
- MATLAB 报 **`MATLAB:narginchk:notEnoughInputs`**（numeric-core-lead 22 格实测）。

⇒ 凡走 `narginchk` 的函数，少参时 identifier 都与 MATLAB 不同；`spfun` 只是**改用显式 `error('MATLAB:minrhs', …)` 绕开 `narginchk`**，`narginchk` 本身的差异仍在。
**本单不得声称「修好了 narginchk」**；此条已按 Leader 21:46 要求**登记为全局缺口**（编号由 platform-eng-lead 统一分配，**我不自起号**）。

同族前例（同一规矩的第三次应用）：`fitdist` 的 `map_err(|_| …)`、`imnoise` D8 的 `double()` 局部规避。三处都必须写「局部规避」。

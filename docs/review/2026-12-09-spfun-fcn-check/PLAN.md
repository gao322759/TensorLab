# spfun 缺 fcn 参数校验 —— 修复方案（不构建，只出方案）

- 任务：`TL-L7-SPFUN-FCN-CHECK-FIX`
- 归属：toolbox-lead（L7，`toolbox\ml_sparfun_spfun\spfun.m` 为纯 m，本层可改）
- 时点：2026-12-09 20:2x（+08:00）
- 状态：**方案已出；按 Leader 20:20 指令不构建、不改实现**，等解冻。

## 0 结论先行

根因是 **`spfun.m` 从未校验 `fcn`**：校验只有一条（`:11-13`，只管 `S` 的 class），而元素循环 `:19-25` 里 `fcn(A(i,j))` 只在 `A(i,j) ~= 0` 时才执行 ⇒ **全零 S 一次都不会调用 `fcn`，非法 `fcn` 被静默放过**。修法是「把 `fcn` 校验提到函数体最前」，与稀疏语义无关。

## 1 MATLAB R2026a 真值（5 格，**转引**）

来源：`runtime-lead` 生成的 `.tmp\ml_spfun_truth.m` / `.tmp\ml_spfun_truth.stdout.txt`。**采集者不是我**（我这轮没有 MATLAB 窗口）⇒ 本表是**转引级**，我只做了「读原文 + 记三元组」，未复算。

```
CASE1 spfun(1,sparse(2,2))          → ERR id=MATLAB:feval:argMustBeStringOrHandle
                                      msg=要计算的函数必须表示为字符串标量、字符向量或 function_handle 对象。
CASE2 spfun(1,sparse(2,2)+1)        → ERR 同上
CASE3 spfun(@sqrt,sparse(2,2))      → NOERR class=double nnz=0
CASE4 spfun(1,sparse([1 0;0 2]))    → ERR 同上
CASE5 spfun(42,sparse([3 0;0 4]))   → ERR 同上
```

**这 5 格证明的唯一一件事**：MATLAB **先校验 `fcn`，再进元素循环**——CASE1（S 全零）与 CASE4/5（S 有非零）**同样报 `fcn` 错**，说明与「有没有非零元」无关。

## 2 TL 修复前基线（5 格，**我自采**）

被测 exe：`target\artifacts\tensorlab-filename-v2-BB986306-20261209-084436.exe`，**180,847,104 B / `BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE`**（与 `target\debug\tensorlab.exe` 逐字节相同）。
脚本 `TL_spfun_before.m`（只读探测，未改任何实现）；`EXIT=0`，stdout 617 B，stderr 15 B（`[VM 1509.0 ms]`）。

| 格 | 输入 | MATLAB | TL（修复前） | 判 |
|---|---|---|---|---|
| CASE1 | `spfun(1,sparse(2,2))` | ERR fcn | **NOERR** `class=double size=[2 2] nnz=0` | **缺口（静默成功）** |
| CASE2 | `spfun(1,sparse(2,2)+1)` | ERR fcn | **NOERR** `nnz=4` | **比缺口更坏**：数字 `1` 被当成可调用物"成功"作用了 4 个元素 |
| CASE3 | `spfun(@sqrt,sparse(2,2))` | NOERR nnz=0 | NOERR nnz=0 | 同 |
| CASE4 | `spfun(1,sparse([1 0;0 2]))` | ERR fcn | **ERR `RunMat:IndexOutOfBounds` / `Index out of bounds`** | **第三种错误行为**（不是静默，也不是 fcn 错） |
| CASE5 | `spfun(42,sparse([3 0;0 4]))` | ERR fcn | **ERR `RunMat:IndexOutOfBounds`** | 同上 |

⇒ 现状有**三种**互不一致的错行为（静默成功 / 假成功 / 越界错）。三种都由「缺 `fcn` 校验」这一个根因放出，修一处可同时消掉三种；CASE4/5 的 `IndexOutOfBounds` 是 `fcn(A(i,j))` 拿数字当函数索引的次级表现，**不需要单独修**。

## 3 实现能力探测（决定方案可行性，我自采）

| 探测 | TL 结果 |
|---|---|
| `class(@sqrt)` | `function_handle` |
| `isa(@sqrt,'function_handle')` | `1` |
| `ischar('abc')` / `ischar(1)` | `1` / `0` |
| `error('MATLAB:feval:argMustBeStringOrHandle','probe')` 再读 `e.identifier` | **原样保留** `MATLAB:feval:argMustBeStringOrHandle` |

⇒ **纯 m 就能做到 identifier 逐字对齐**，不需要内核改动。这是本条能留在 L7 的前提。

## 4 修复方案（三处改动，均在本层）

**P1 校验提前**：在 `spfun.m` 函数体最前（现有 `:11` 的 `S` 类型校验**之前**）插入 `fcn` 校验。MATLAB 顺序依据 = §1 五格（`fcn` 错优先于一切元素循环行为）。
**P2 identifier / 文案**：`error('MATLAB:feval:argMustBeStringOrHandle', …)`，identifier 与 MATLAB 逐字一致（能力已探明，见 §3）。
**P3 不动现状的 `S` 校验与稀疏语义**：`:11-13` 的 class 校验、`:15-26` 的「保 pattern」逻辑一律不改；只调整「谁先谁后」。

**待裁的两点（我不自行决定）**：
- **Q1 文案语言**：MATLAB 原文是中文（本地化）。TL 其余错误文案是英文。是「逐字中文」还是「英文等价」——影响门禁是否比对 message，需 Leader 裁。
- **Q2 `fcn` 接受面**：MATLAB 文案说「字符串标量、字符向量或 function_handle」⇒ **char/string 作 `fcn` 可能被接受**（如 `spfun('sqrt',S)`）。TL 现实现 `fcn(A(i,j))` 对 char 必然失败。**此点未经真值取证**（见 §5 U2），本轮方案**不假定**接受 char，只保证「非法 fcn 必报 fcn 错、合法句柄行为不变」。

## 5 未取证（等窗口，不允许用推断代替）

| 编号 | 需补真值 | 为什么必须真值 |
|---|---|---|
| U1 | `fcn` 非法 **且** `S` 类型非法（如 `spfun(1,'abc')`）报哪一个 | 决定 P1 插入点是在 `S` 校验**之前**还是**之后**；现在的 5 格 S 都是合法 double，**分不出顺序** |
| U2 | `spfun('sqrt', sparse([4 0;0 9]))` | 决定 Q2：char 作 fcn 是接受、还是报同一 `feval` 错 |
| U3 | `spfun('sqrt')` / `spfun()` 的 identifier 与文案 | 门禁用例 `sparfun.json:557` 就是 `y=spfun('sqrt');`，必须知道 MATLAB 报什么才敢改 |

## 6 验证计划（解冻后执行）

1. 改 `toolbox\ml_sparfun_spfun\spfun.m`（P1+P2，Q1/Q2 按裁决）。
2. 新 exe 上复跑 §2 的 5 格 + U1–U3，逐格对照 MATLAB；CASE1/2/4/5 必须从「NOERR / IndexOutOfBounds」变为 `MATLAB:feval:argMustBeStringOrHandle`。
3. CASE3 与门禁三组用例（`tests\toolbox_cases\sparfun.json:542-559`，3 normal + 2 boundary + 2 abnormal）必须**不受影响**：normal/boundary 全绿。
4. `toolbox_compare` 的 sparfun 模块 **FAIL=0**；`matlab:true` 语义下报错用例的判定顺序（`abnormal` 第 1 条 `y=spfun(1,sparse(2,2))` 现在应当由「静默成功」转「与 MATLAB 同报错」）需在复跑时核对 runner 口径，**不预设它一定转绿**。
5. 报新 exe 三元组 + 修复前后逐格对照表。

## 7 禁止与风险

- **禁止**顺手改稀疏语义、禁止改动 `S` 校验的文案/identifier、禁止为了让 abnormal 用例变绿而改判据或期望值。
- **风险 R1**：若 P1 插到 `S` 校验之前，而 U1 真值显示 MATLAB 其实是「先判 S 类型」，则会引入一个新的顺序差异 ⇒ U1 必须先采到。
- **风险 R2**：Q1 若裁「逐字中文」，可能与既有英文文案风格冲突；但 identifier 已对齐，门禁若只比 identifier 则无影响。
- **风险 R3**：CASE2 的「假成功」说明 TL 允许数字被当可调用物，这可能不止 `spfun` 一处（`feval` 族同源），本条**只修 `spfun` 侧校验**，不扩散。

## 8 附件三元组（口径 B = 数 0x0A；均按字节）

| 文件 | bytes | LF | sha256 | 来源 |
|---|---:|---:|---|---|
| `.tmp\ml_spfun_truth.m` | 1,174 | 36 | `051FF0A507AF8F8111238B21CD61491FA3D70FE3A99951C225685B9AB0A38804` | runtime 生成（转引） |
| `.tmp\ml_spfun_truth.stdout.txt` | 781 | 15 | `6DEBABA4D0842A55825FFA5104AF62FBACCA53FFD23E8149C364DF7AA215CFAD` | runtime 生成（转引） |
| `raw\TL_spfun_before.m` | 2,159 | 82 | `B786979A5C009EDA58E50BCAA0FA76D9BBBC546ACC32347823A22E6BC580702E` | 我自采 |
| `raw\TL_spfun_before.stdout.txt` | 617 | 24 | `3C1F913C276E2EA1F181C8F09292A8FBABC83B602450E834952EB352E762EFA7` | 我自采 |
| `raw\TL_spfun_before.stderr.txt` | 15 | 1 | `18AE99C015D2A36055B64B910610879511D838075C31A031BECB866E09CACCE9` | 我自采 |
| `raw\TL_spfun_before.exit.txt` | 2 | 1 | `9A271F2A916B0B6EE6CECB2426F0B3206EF074578BE55D9BC94F6F3FE3AB86AA` | 我自采 |

> 本文件自身三元组不写在文件内（度量信息不得写在被度量对象内部）。

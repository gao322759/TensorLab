# rand 修好之后如何验「位级跟」——可复用验证方案（零改动脚本）

- 对象：`TL-L7-IMNOISE-POISSON-WIRING-2`（现 `BLOCKED-BY TL-L2-RAND-TWISTER-PARITY`）
- 目标：把今晚的取证投资变成**可复用资产**——`rand` 与 R2026a 同流后，**不改任何脚本/预测器/判据**，重跑即可判「位级跟」是否成立。

## §1 关键洞察：`predict_int16_poisson.m` 是**引擎无关的 golden oracle**

传递性链条：
1. `t6`（MATLAB 侧）已证：`predict_int16_poisson(I,seed)` **逐元素 == MATLAB `imnoise(I,'poisson')`**（44 格 mismatch=0）。
2. 预测器只依赖 `rng(seed,'twister')` + `rand`，**不依赖任何引擎内部实现**。
3. 若 TL 的 `rand` 流 == MATLAB 的 `rand` 流（`TL-L2-RAND-TWISTER-PARITY` 修好后为真），则 `TL 侧预测器` 逐元素 == `MATLAB 侧预测器` == `MATLAB imnoise`。
4. 又若 TL `imnoise` 的 int16 poisson 分支按同一机制实现（`λ`、Knuth、映射），用 TL 自己的 `rand`，则 `TL imnoise` == `TL 预测器`。

⇒ 于是**在同一引擎内**跑「`TL imnoise` vs `TL 预测器`」逐元素比对（`v_wiring2_tl.m`），`mismatch=0` 即等于证明了「`TL imnoise` == `MATLAB imnoise`」——**无需把两侧输出搬到一起比**，靠 oracle 传递。这就是「零改动」能成立的原因。

## §2 复用的资产（一律不改）

| 资产 | 作用 | 七元 |
|---|---|---|
| `predict_int16_poisson.m` | 引擎无关 oracle | 2,400 B / `7A7DB581…9DD41B` |
| `MECHANISM-PREREGISTRATION-R1.md` | 44 格 + fit/holdout 切分 + 判据（跑前写死） | 5,410 B / `D20601A8…579362` |
| `t6_validate.m` | MATLAB 侧机制证（已 PASS） | 2,763 B / `BDF8C5AF…FAF66` |
| `v_wiring2_tl.m` | **TL 侧**位级跟证（本方案新增） | 见 §6 |

## §3 前置条件（三条，缺一不可）

1. **TL `rand` 与 R2026a 同流**：以 `TL-L2-RAND-TWISTER-PARITY` 的 `rand(1,5)` 逐元素相等为门槛（本单 Step 0 证据 `.tmp\wiring2\step0_rand_compare.txt` 是当前**未满足**的反例）。
2. **TL `imnoise` 有 int16 poisson 分支**（按 `INT16-POISSON-MECHANISM-R1.md` 实现；用 TL 自己的 `rand`，不内嵌 MATLAB 流）。
3. **预测器能在 TL 中跑通全部 11 个形状**：`predict_int16_poisson.m` 需在 TL 对所有形状可运行（见 §6 实测：现 8×8 可、**3×3 报 `RunMat:IndexOutOfBounds`**，属 L3 解释器缺口，须先修或另配 TL 兼容 oracle）。脚本顶部已 `addpath` 指向预测器目录（否则 TL 报 `RunMat:UndefinedFunction`）。

## §4 重跑步骤（**零改动**）

```powershell
Set-Location "F:\软件开发\TensorLab"
& "F:\软件开发\TensorLab\target\debug\tensorlab.exe" run `
  "docs\review\2026-12-11-imnoise-int16-poisson-truth\v_wiring2_tl.m" --timeout-ms 180000
```

- 脚本、预测器、44 格、判据**一律不动**；只换 TL 内部的 `rand` 实现（及新增 imnoise 分支）。
- 现在跑：`imnoise('poisson')` 无分支会报错 → 全 `ERR` 行 + `RESULT=FAIL`，**这是预期，不是回归**。

## §5 判据与诊断分叉

- **通过**：`V RESULT=PASS total_mismatch=0 err=0`（44 对 (格,seed) 逐元素全等，含 N=4096 留出格）。
- 若 `mismatch>0` 或 `err>0`，**先分叉、不硬改**：
  1. 先单独复核 `rand` 同流（Step 0 探针原样重跑）。**不同流 ⇒ 属 `TL-L2-RAND-TWISTER-PARITY` 未完成，不属本单。**
  2. `rand` 同流但仍 `mismatch>0` ⇒ 差异在 TL `imnoise` 实现（λ 计算 / Knuth 循环结构 / 两轨映射 / 或 TL 的 `randn` 意外介入），逐格打印首个不一致元素定位。
  3. 若 `ERR` ⇒ TL 语言特性覆盖问题（如 `cell`/`reshape`/`mod`/`exp`/`find`）或 `imnoise.m` 加载路径，**登记 L3 覆盖缺口，不硬改脚本**。

## §6 「零改动」的定义与已知风险

- **零改动 = 不改 `v_wiring2_tl.m` / `predict_int16_poisson.m` / 44 格 / 判据**；只改 TL 内部 `rand`（与新增 imnoise 分支）。调用签名不变，故脚本原样可跑。
- **已知风险（诚实登记，含 2026-12-11 实测）**：
  - `v_wiring2_tl.m` 端到端在 TL 可解析并跑完 44 迭代（实测 `RESULT=FAIL total_mismatch=0 err=44`，全行 `ERR id=images:imnoise:unknownNoiseType`）⇒ `cell` 字面量、`reshape`、`mod`、`ones`、`numel`、`imnoise.m` 加载均 OK。
  - **但 `predict_int16_poisson.m` 在 TL 里有形状相关崩溃**：`predict_int16_poisson(int16(reshape(1:9,3,3)),20261211)` → `RunMat:IndexOutOfBounds`；`predict_int16_poisson(int16(12345*ones(8,8)),42)` → OK（`nnz_hi=34`）。复现 `.tmp\wiring2\t_vpred2.m`。⇒ oracle 在 TL 侧**并非全形状可跑**，属 L3 解释器缺口；解封本单前须先修它，或改用「MATLAB 侧生成 golden + TL 侧比对 golden」的备用设计。
  - 预测器文件不在 TL 默认 path ⇒ 脚本须 `addpath`（已加），否则 `RunMat:UndefinedFunction`。
  - 以上均属 L3/L7 覆盖问题，**按 §5.3 登记，不通过改脚本绕过**。

- `v_wiring2_tl.m` 七元：见同目录 `WIRING2-CLOSE-R1.md` §4 与本文件采集记录。

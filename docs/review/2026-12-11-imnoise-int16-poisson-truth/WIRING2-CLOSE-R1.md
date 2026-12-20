# WIRING-2 结单材料 —— 机制定稿 + 缺口文本 + 依赖声明（BLOCKED）

- 任务：`TL-L7-IMNOISE-POISSON-WIRING-2`
- 状态：**BLOCKED-BY `TL-L2-RAND-TWISTER-PARITY`**（Team-Leader 2026-12-11 05:26 裁定 (b)）
- 本单不改 `toolbox\image\imnoise.m`：改前=改后 `5,627 B / 0BF2557D0960B1D4E279A2EC780B188398BB5C57B8DB3248B13DAECC4BCE36FE / LF 143 / CR 0 / mtime 2026-12-10T20:40:26.8728616`。
- 本文件**只做结单材料**；缺口文本**交 platform 写 `gaps.md`，toolbox-lead 不自己写**。

## §1 机制定稿（引用，不重述）

- 真值/机制主档：`docs\review\2026-12-11-imnoise-int16-poisson-truth\INT16-POISSON-MECHANISM-R1.md`（8,343 B / `F3540DAF…22448413`）。
- 一句话：R2026a `imnoise.m:67-69` 守卫written在 `im2double` 之后（死代码）+ `algimnoise.m` 的 poisson/截断 `switch classIn` 缺 int16 支 ⇒ int16 路径 = `λ=(x+32768)/65535`、`K~Poisson(λ)`、`K==0→-32768 / K≥1→32767`（两轨、静默、无 warning）。
- 验证：`t6_validate.m` 在 44 个 (格,seed) 逐元素 `mismatch=0`（含 N=4096 留出格）。

## §2 缺口文本（**供 platform 按 R8 只增不改写入 `docs\gaps.md`；toolbox-lead 不直接写**）

建议追加到 `gaps.md` K80/K81 区域（platform 自行定锚点，保持只增不改）：

```text
- **追加（2026-12-11T05:2x toolbox-lead 提供，platform 落盘；BLOCKED-BY: TL-L2-RAND-TWISTER-PARITY）**：
  - **int16 + `imnoise(X,'poisson')` 机制已定稿**：R2026a 因 `imnoise.m:67-69` 守卫写在 `im2double` 之后（死代码）+ `algimnoise.m` 的 poisson/截断 `switch classIn` 缺 int16 支，int16 路径 = `λ=(x+32768)/65535`、`K~Poisson(λ)`、`K==0→-32768 / K≥1→32767`（两轨、静默、无 warning）。t6 在 44 个 (格,seed) 逐元素全等（含 N=4096 留出格）。真值档 `docs\review\2026-12-11-imnoise-int16-poisson-truth\INT16-POISSON-MECHANISM-R1.md`（8,343 B / `F3540DAF…`）。
  - **TL 侧位级跟不可达（新缺口，一级）**：同 seed 下 TL `rand(1,5)` 与 R2026a **5/5 全不等**、显式 `rng(42,'twister')` **3/3 全不等** ⇒ TL 的 twister 与 R2026a **不同流**。证据 `.tmp\wiring2\step0_rand_compare.txt`（2,018 B / `0118C55E…`）、结单 `WIRING2-STEP0-R1.md`。
  - **依赖声明**：`imnoise int16 位级跟 ⟸ TL 的 rand 与 R2026a 同流`（承接 `TL-L2-RAND-TWISTER-PARITY`）。
  - **处置**：`TL-L7-IMNOISE-POISSON-WIRING-2` 停在本缺口，`imnoise.m` 保持零改动（5,627 B / `0BF2557D…`）；**不得**改成「正确 poisson」或「同分布近似」（会造出第三种行为，既非 TL 现态、也非 R2026a）。rand 同流修好后解封，验证脚本见 `WIRING2-VERIFY-PLAN-R1.md`。
```

## §3 依赖声明（一句话形式，供单号链引用）

> `imnoise` int16 位级跟 ⟸ TL `rand`/twister 与 R2026a **同流**（承接 `TL-L2-RAND-TWISTER-PARITY`）。rand 不同流，则 int16 poisson 的逐元素轨道无法在 TL 复算，位级跟不成立。

## §4 可复用资产

- 机制验证（MATLAB 侧）：`t6_validate.m` + `predict_int16_poisson.m` + `MECHANISM-PREREGISTRATION-R1.md`（44 格，判据 mismatch=0）。
- rand 修好后的 TL 侧验证方案与脚本：`WIRING2-VERIFY-PLAN-R1.md` + `v_wiring2_tl.m`。

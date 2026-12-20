# int16 + `imnoise(X,'poisson')` 机制 —— 预注册（第 2 步，跑验证之前写死）

- 文件用途：把**机制假设 + 预测器 + 拟合/留出切分 + 解析预测**在跑任何 `imnoise` 对比**之前**写死，供后续 `t6_validate.m` 逐元素验证。
- 依据工程纪律：platform-eng-lead 2026-12-11 05:14:38 三条预注册要求；team-leader 2026-12-11 05:02「反解并用留出格验证，反解不出登记机制未明，严禁留现有分支声称已对齐」。
- 本文件**不含任何 `imnoise` 输出**；只有从 R2026a 自带源码推出的公式 + 与 `imnoise` 无关的环境单值事实（t5 实测）。

## P1. 机制（来自 R2026a 自带源码，逐行引用）

引擎：`D:\Program Files\MATLAB\R2026a`，`imnoise.m` / `images\+images\+internal\algimnoise.m`。

1. `imnoise.m:31-33`：`if ~isa(a,'double'); a = im2double(a); classChanged=1; end` ⇒ int16 输入在此处**被换成 double**。
2. `imnoise.m:67-69`：`if isa(a,'int16'); error(badClassForPoisson)` —— 第 1 步之后 `a` 已是 double，**该守卫是死代码**（t5 `T5 GUARD ... isa_int16=0` 实测）。⇒ `imnoise(int16(...),'poisson')` **不报错**，静默继续。
3. `algimnoise.m:30-40`：poisson 的 `switch classIn` 只有 `uint8/uint16/single/double` 四支，**没有 `int16` 支** ⇒ int16 不做 `*1e12` 之类重标定，`lambda = a`（此时 a∈[0,1]）。
4. `algimnoise.m:49-61`：因 a<50 全部命中，用 **Knuth 拒绝法**取 `K ~ Poisson(lambda)`（向量化：每轮对存活元素抽 `rand(size(idx2))`）。
5. `algimnoise.m:86-99`：截断 `switch classIn` 同样**没有 `int16` 支** ⇒ `b` 保持原始计数（double），不做 `/1e12` 之类的归一回 [0,1]。
6. `algimnoise.m:102-103`：`classChanged` ⇒ `changeClass('int16', b)`。t5 实测该映射：`b=0→-32768`、`b=1→32767`、`b=2→32767`、`b=3→32767`（`im2int16` 同结果）。

## P2. 机制结论（模型）

令 `I` 为 int16 输入，`lam = (double(I)+32768)/65535`（该式与 `im2double(int16(I))` 逐值相等，t5 `eq=1` 全中），`K ~ Poisson(lam)` 逐元素独立（同 `(shape,seed)` 下确定性），则

```
imnoise(I,'poisson') 元素 ==  -32768   当 K == 0
                              32767   当 K >= 1
```

⇒ **输出恒为两根轨**（int16 的 `intmin/intmax`），无中间值、无 warning、无报错。这是 R2026a 的**静默错值**：本应拒绝 int16（`badClassForPoisson` 存在）但因守卫写在 `im2double` 之后而失效，且 poisson 的 classIn 分支缺 int16 支。

### 概率（解析，无需 rand，不能事后套）
`P(元素=+32767) = 1 - exp(-lam)`，`P(元素=-32768) = exp(-lam)`。

## P3. 预测器（已落盘，sha 早于验证）

- 脚本：`predict_int16_poisson.m`
- **`BYTES=2400` / `SHA256=7A7DB581B1F1D65630B6A1B712C19C4AD38D2796D7919D0B3AC1976E939DD41B` / mtime `2026-12-11T05:17:11.4134077+08:00`**
- 该脚本按 P1 第 3–5 步**逐字复刻** Knuth 向量化循环（同样的 `a=a(:)`、`rand(size(idx2))`、`t>g` 剪枝），因此与 `imnoise` 内部消耗同一 `rand` 流；它**不读 `imnoise` 输出**。
- 逐元素轨道由该预注册脚本**生成**，不是看结果后手填。

## P4. 拟合集 / 留出集（**跑验证前**声明）

- **拟合集**（用于确认机制、允许其解析 p 达标）：`s0`、`s1to9_3x3`、`s1000`、`s32767`、`sNeg32768`、`sNeg1`，以及大 N 拟合格 `big1to9cycle` 的 seed `20261211`/`20261212`。
- **留出集**（其逐元素 rail **不得参与任何拟合**；只用于最终一次性验证）：`s42`、`s12345`、`sMix2x5`，以及**大 N 留出格** `big12345` 全 4 seed、`big1to9cycle` seed `1`/`2`。
- 理由（回应 platform 第 2 条）：留出集含 **N=4096** 的 `big12345`，堵死「模型隐式吃 N」这条路；`big1to9cycle` 的种子里 20261211/20261212 作拟合、1/2 作留出，同一 shape 不同 seed 交叉，堵死「按 shape 记忆」。

## P5. 解析预测表（每格 N + 期望 hi 分数；**不含实际结果**）

| 格 | 输入 | N | lam | P(hi) 解析 | 期望 hi 数 |
|---|---|---|---|---|---|
| s0 | int16(0) | 1 | 0.5000076 | 0.3934740 | 0.393 |
| s1to9_3x3 | int16(reshape(1:9,3,3)) | 9 | ≈0.5000..0.50014 | ≈0.39352 | ≈3.542 |
| s1000 | int16(1000) | 1 | 0.5152667 | 0.4026587 | 0.403 |
| s32767 | int16(32767) | 1 | 1 | 0.6321206 | 0.632 |
| sNeg32768 | int16(-32768) | 1 | 0 | 0 | 0 |
| sNeg1 | int16(-1) | 1 | 0.4999924 | 0.3934647 | 0.393 |
| s42 (HOLD) | int16(42) | 1 | 0.5006485 | 0.3938626 | 0.394 |
| s12345 (HOLD) | int16(12345) | 1 | 0.6883803 | 0.4976108 | 0.498 |
| sMix2x5 (HOLD) | int16(reshape([-5 0 7 100 -300 12345 -32768 32767 3 -2],2,5)) | 10 | 逐元素 | 均值≈0.38820 | ≈3.882 |
| big12345 (HOLD) | int16(12345*ones(64,64)) | 4096 | 0.6883803 | 0.4976108 | ≈2038.2 |
| big1to9cycle | v=mod(0:4095,9)+1; int16(reshape(v,64,64)) | 4096 | 逐元素 | 均值≈0.39352 | ≈1611.9 |

## P6. 验证判据（跑之前写死）

`t6_validate.m` 对每 (格, seed)：先 `rng(seed); J=imnoise(I,'poisson')`，再 `Jp=predict_int16_poisson(I,seed)`，输出 `mismatch=sum(J(:)~=Jp(:))` 与 `hi_actual/hi_pred`。
- **通过**：所有格（含留出、含 N=4096）`mismatch=0`。
- **失败**：任一格 `mismatch>0` ⇒ 机制未完全成立，按 team-leader 口径登记「机制未明」并连同样本 N/七元落盘，不得声称已对齐。

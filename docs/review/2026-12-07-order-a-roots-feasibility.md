# `TL-ORDER-A-ROOTS` 首段（可行性取证）：`roots` 顺序能否复刻 MATLAB

> 2026-12-07 11:0x ｜ 数值内核（numeric-core-lead）
> 首段限时任务：**只做可行性三选一，不改代码**。对照组用 toolbox `docs/review/2026-12-07-pole-order-4fail-evidence.md` §7（不另跑 MATLAB）。
> 本文实测所用二进制：`target\artifacts\tensorlab-k2done-cfc6235d-20261207-063819.exe`（K44 补丁尚未进入该 exe；`roots`/`eig` 路径本轮未改动，故结论对 K44 exe 同样成立）。

## 0. 结论（三选一，落字：**②不可复刻**）

**按现实现是 ②不可复刻**，理由不是"排序键没找对"，而是**算法根本不同**：

| 层 | MATLAB R2026a | TensorLab 现状 |
|---|---|---|
| 入口 | `roots` → 伴随矩阵 → LAPACK `dgeev`（`dgebal` 平衡 → `dgehrd` Hessenberg → `dhseqr` Francis 双位移 QR） | `roots` → **三个互不相同的分支**：二次闭式 / **三次 Cardano** / 四次及以上「伴随矩阵 + `nalgebra` 复 Schur 对角」 |
| 平衡 | 有（`dgebal` 按行列范数做幂次缩放） | **空操作**：`maybe_balance()` 直接 `matrix.clone()`，连 `_balance` 参数都不用 |
| 特征值求解 | `dhseqr`（Wilkinson 双位移、显式收敛判定、逐块 deflation） | `nalgebra::Schur::new` 的复 Schur（Hessenberg + 复 Givens 迭代），取 `t.diagonal()` |
| 顺序来源 | LAPACK deflation 顺序 | 三次=Cardano 输出固定顺序；四次+=nalgebra deflation 顺序 |

⇒ 想「复刻顺序」等于**把求解器整体换成 LAPACK `dgeev` 并要求与 MATLAB 所用 LAPACK 实现逐位一致**，这不是"改顺序"，是换算法。而且 `blas-lapack` feature 在本仓库**根本没启用**（`crates/tl-kernel/Cargo.toml:11` 的 `runmat-runtime` 不带 features；`runmat-runtime/Cargo.toml:31-34` 的 `blas-lapack` 默认关闭），所以现成 LAPACK 绑定也进不来。

**按 Leader 门槛**（24 条全表逐元素复现、含"重根被打散成对称对"的方向）判定：24 条里只有 **12 条顺序一致**，其余 12 条不一致，且其中 **2 条连数值都不是根**（见 §2 的 B7/B21）。不满足门槛 ⇒ ②。

## 1. 机制取证（代码级，逐行实读）

1. `third_party/runmat/runmat-runtime/src/builtins/math/poly/roots.rs`
   - `solve_roots`（:266-311）：
     - `coeffs.len()==2`（一次）→ 闭式 `-b/a`；
     - `degree == 3` → **`cubic_roots`（:314-336，Cardano + `powf(1.0/3.0)`）**；
     - 其余 → 构造伴随矩阵（:287-303，首行 `-coeff/leading`，次对角线全 1）→ `companion.clone().eigenvalues()`（:305）→ 逐元素 `canonicalize_root`（:338）。
   - **没有任何排序/排序键**；`canonicalize_root` 是逐元素规范化，不跨元素重排。
2. `.../builtins/math/linalg/factor/eig.rs`
   - `compute_eigen`（:901-951）：`maybe_balance(&matrix, options.balance)`（:1198-1200，**返回 `matrix.clone()`，平衡被整体注释掉**）→ `schur_eigendecompose`（:1202）→ `Schur::new(matrix.clone()).unpack()` → `t.diagonal()`。
   - 即：顺序 = `nalgebra` 复 Schur 的 deflation 顺序。
3. 与 toolbox 的证据互证：`tf2zp p` 与 `roots(den)` 24/24 逐元素相同（`max_abs_diff=0`）⇒ L7 零排序，战场只在本题。

## 2. 24 条多项式实测对照（TL = `k2done` exe；MATLAB 真值取 toolbox §7.2）

判据：顺序一致 = 同一位置为同一个根（数值允许 ~1e-9 相对差）；`✗` 含三类——顺序不同（order）、分裂方式不同（split）、**不是根**（wrong）。

| # | 度 | MATLAB 顺序 | TL 顺序（实测 `%.17g`） | 判定 |
|---|---|---|---|---|
| B1 | 2 | 2 → 1 | 2 → 1 | ✓ |
| B2 | 2 | 1 → 1 | 1 → 1 | ✓ |
| B3 | 3 | -3 → -2 → -1 | -1 → -3 → -2 | ✗ order |
| B4 | 3 | 2 → 1+2.83e-8i → 1-2.83e-8i | 2 → 1 → 1 | ✗ split（TL 不分裂） |
| B5 | 3 | -0.99999671±5.70e-6i → -1.00000658 | -1 → -1 → -1 | ✗ split |
| B6 | 2 | +1i → -1i | +1i → -1i | ✓ |
| B7 | 3 | 2.0000000000000022 → 1±1i | **2.3660+0.2113i / 1+0.5774i / 0.6340-0.7887i** | ✗ **wrong（非根）** |
| B8 | 3 | 0.3 → 0.2 → 0.1 | 0.3 → 0.1 → 0.2 | ✗ order |
| B9 | 2 | 1.0010000000000643 → 0.99999999999993572 | 1.001000000000035 → 0.999999999999965 | ✓ |
| B10 | 2 | 1.0000010002444604 → 0.99999999975553977 | 1.0000010002442101 → 0.9999999997557899 | ✓ |
| B11 | 4 | 4 → 3 → 2 → 1 | 4 → 3 → 2 → 1 | ✓ |
| B12 | 4（四重根 1） | 1.00021915 → 0.99999998±0.00021913i → 0.99978088 | 1.00015956±0.00015958i → 0.99984044±0.00015955i | ✗ split（散开方式不同） |
| B13 | 3 | 0 → -2 → -1 | 2.22e-16 → -2 → -1 | ✓ |
| B14 | 4 | 0 → -3 → 3 → 1 | -3 → 3 → 1 → 0 | ✗ order |
| B15 | 5 | 5 → 4 → 3 → 2 → 1 | 5 → 4 → 3 → 2 → 1 | ✓ |
| B16 | 5（双根 2、双根 1） | 3 → 2.00000016 → 1.99999984 → 1.000000027 → 0.999999973 | 3 → 2±1.342e-7i → 1.0000000731 → 0.9999999269 | ✗ split |
| B17 | 5（五重根 2） | 2.0018322±0.0013307i → 1.9993006±0.0021545i → 1.9977344 | 2.0026582 → 2.0008201±0.0025276i → 1.9978508±0.0015606i | ✗ split/order |
| B18 | 6 | 6 → 5 → 4 → 3 → 2 → 1 | 6 → 5 → 4 → 3 → 2 → 1 | ✓ |
| B19 | 6 | -6 → -5 → -4 → -3 → -2 → -1 | -6 → -5 → -4 → -3 → -2 → -1 | ✓ |
| B20 | 4（±1i、±2i） | 2.359e-16+2i → conj → 0+1i → conj | 0-2i → 0+2i → 0-1i → 0+1i | ✗ order（共轭对内次序相反；实部 0 vs 2.359e-16） |
| B21 | 3 | 3 → 1±2i | **3.7321+0.4226i / 1+1.1547i / 0.2680-1.5774i** | ✗ **wrong（非根）** |
| B22 | 2 | 1000 → 0.001 | 1000 → 0.0009999999999764 | ✓ |
| B23 | 3（三根相近） | 1.0002000270 → 1.0000999460 → 1.0000000270 | 1.0003 → 1.0000±1.0154e-6i | ✗ split |
| B24 | 4 | 3.5 → 2.5 → 1.5 → 0.5 | 3.5 → 2.5 → 1.5 → 0.5 | ✓ |

**计数：12 ✓ / 12 ✗**（order 4：B3/B8/B14/B20；split 6：B4/B5/B12/B16/B17/B23；wrong 2：B7/B21）。

## 2.5 四条 FAIL 差例的直接实测（本机 `tensorlab-k44-e274fd2d` exe）

| den | TL `roots(den)` 顺序 | MATLAB 顺序 | 差异性质 |
|---|---|---|---|
| `[1 3 2]`（`ss2zp-normal-3` / `tf2zp-normal-1`） | `-1, -2` | `-2, -1` | 仅顺序 |
| `[1 4 3]`（`tf2zp-normal-3`） | `-1, -3` | `-3, -1` | 仅顺序 |
| `[1 3 3 1]`（`tf2zp-boundary-5`，三重根） | `-1, -1, -1`（精确） | `-0.99999671±5.70e-6i, -1.00000658` | MATLAB 自身 6.6e-6 误差，用户已裁不模仿 |

三次分母全部落在 §1 的 **Cardano 分支**——既不是「排序键没找对」，也不是 Schur 顺序问题。

## 3. 首段附带发现（比顺序更要紧，建议单独立项）

**三次多项式分支用的是 Cardano 闭式（`roots.rs:314-336`），对「一实根 + 一对共轭复根」给出的是非根值**：

```
说明：B7 = roots([1 -4 6 -4])，真根 2、1±1i
TL: roots([1 -4 6 -4]) → 2.3660+0.2113i / 1.0000+0.5774i / 0.6340-0.7887i
TL: eig([4 -6 4; 1 0 0; 0 1 0]) → 2.0000 / 1.0000-1.0000i / 1.0000+1.0000i   ← 同一矩阵用 eig 是对的
TL: polyval([1 -4 6 -4], roots(...)) → 0.9107+0.8075i / -0.6667+0.3849i / -0.2440-1.1925i  ← 不是 0
```

`B21 = roots([1 -5 11 -15])`（真根 3、1±2i）同样错。**根因**：`cubic_roots` 用 `powf(1.0/3.0)` 取复立方根，主值分支选择错误 ⇒ 复根分支失效；而同一条 `roots` 的四次以上走伴随矩阵 + Schur 是对的。这是**独立于顺序的数值缺陷**（会直接污染 `poly`、`residue`、`tf2zp` 等使用方），建议单独建任务修（改成走与四次以上同一条伴随矩阵路径即可，还能顺手消掉一个分支）。

## 4. 若用户仍要 A 方案，最小可行路径与代价（供裁决，**本文未实施**）

1. 把 `roots` 的三次分支删掉，统一走「伴随矩阵 + `eig`」（同时修掉 §3 的非根缺陷）；
2. 把 `eig` 的 `Schur::new` 换成 LAPACK `dgeev` 绑定，并启用 `runmat-runtime` 的 `blas-lapack` feature（引入 BLAS/LAPACK 依赖，构建面显著变化，且要过 `xtask layers`）；
3. 即便如此，**顺序一致性无保证**：MATLAB Windows 版用的是 Intel MKL 的 LAPACK，本机若链参考 LAPACK/OpenBLAS，`dhseqr` 的收敛路径可能不同 ⇒ 顺序仍可能不一致。要验证只能真跑 24 条 + 4 条差例对拍。
4. 值不变差是硬要求：第 1 步单独就能保证「多集逐元素差 = 0」（TL 现在对 B3/B8 等已精确，仅顺序不同）。

**结论依旧落在②**：这是"换算法 + 换数值库"的工程，不是"复刻排序"。

## 5. 复现

```powershell
# TL 侧 24 条（脚本：.tmp\k44\roots24.m）
& 'target\artifacts\tensorlab-k2done-cfc6235d-20261207-063819.exe' run '.tmp\k44\roots24.m'
# B7/B21 非根复核（脚本：.tmp\k44\roots_b7.m）
& 'target\artifacts\tensorlab-k2done-cfc6235d-20261207-063819.exe' run '.tmp\k44\roots_b7.m'
```

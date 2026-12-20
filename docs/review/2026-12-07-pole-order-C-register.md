# 2026-12-07 极点顺序：用户裁决 C（登记为不可对齐）落地

任务：`TL-POLE-ORDER-C-REGISTER`。性质：**纯登记／标注**，不碰实现、不碰尺子。
本轮**未改** `roots` 实现、未改 `tf2zp.m`/`ss2zp.m`/`zp2ss.m`、未改 tol、未改比对口径、未改断言、未删用例、未改 runner。

---

## 0. 结论（四段式）

**交付物**
1. `docs/gaps.md` 新增 **K53**（3 条纯顺序，known-difference，不可对齐）与 **K54**（`tf2zp-boundary-5` 三重根，**单列不合并**）。
2. `docs/testing/artifact-freeze.md` 新增 **§6.5**（冻结登记：4 条 known-difference + 用户裁决日期 + 依据 + "判定仍为 FAIL 不是 KNOWN"）。
3. `tests/toolbox_cases/control.json` 的 `tf2zp` / `ss2zp` 两个函数块**各加 1 个 `note`**（只标注，用例代码/tol/matlab 标志一字未动）。

**证据**
- 4 条 `matlab:true`、`tol=1e-8` ⇒ **真的比过**才叫 known-difference（见 §1.1 核对结论）；
- 数字全部引自真实跑 `a10-finalexe-20261207-071512.results.json`（`tensorlab-k2done-cfc6235d…exe`，13 PASS / 4 FAIL / 4 WARN）；
- 差异归因引自证据包 `2026-12-07-pole-order-4fail-evidence.md`（ML 全精度 6,987 B 原始日志）+ A/A2 两份可行性判死报告。

**风险与阻塞**
- **判定归属未变**：这 4 条在报告里**仍然是 `FAIL`，不会变 `KNOWN`**。把 FAIL 真转 KNOWN 需要改 runner 分桶逻辑＝"改尺子"，需用户批（§4）。
- `tf2zp-boundary-5` 即使顺序全对齐**仍会差**（ML/QR 三重根舍入），它的终局要单独裁"容差/条件数口径"，本单不碰。

**结论**：**GO-WITH-RISK** —— 登记与标注完成、判定口径未被污染；遗留风险是"读报告的人若只看 FAIL 数，会以为这 4 条是待修缺陷"，已用 note + K53/K54 + §6.5 三处交叉标注对冲。

---

## 1. 裁决与先决核对

### 1.1 先核"是不是真差异"（Leader 提醒的陷阱）

| 核查项 | 结果 | 依据 |
|---|---|---|
| `ss2zp` 的 `matlab` 标志 | **`true`** | `control.json` 函数块原文 |
| `tf2zp` 的 `matlab` 标志 | **`true`** | 同上 |
| 两侧是否都返回了结果 | 是（`verdict=FAIL`，`detail` 给出 `abs/rel`，说明两侧都有值） | A10 `results.json` |
| 因此能否叫 known-difference | **能**（"比过且不同"） | 反之 `matlab:false`/SKIP 的只能叫"未校验"（见 `gaps.md` K51 / C8 / `toolbox-testing-guide.md` §1 铁律 2） |

> 这条是本次与 `kalman` 那单的分水岭：`kalman` 是 `SKIP`（未校验，**不能**叫差异），`tf2zp`/`ss2zp` 是 `FAIL`（**能**叫差异）。

### 1.2 为什么只能登记（A / A2 均已判死）

| 方案 | 内容 | 判死依据 |
|---|---|---|
| A | 本机接 LAPACK（`eig` 直接复刻） | 无 `gfortran`/`gcc`/`make`；`Cargo.lock` 无 `lapack`/`blas` 条目 ⇒ `docs/review/2026-12-07-lapack-eig-feasibility.md` |
| A2 | 纯 Rust 实 Schur 重排 | 24 条随机多项式真值表，**V1/V2 均 16/24**，平衡零差异 ⇒ `…-a2-pure-rust-schur-order.md`、`…-a2-probe-results.md` |
| **C（用户选）** | **登记为不可对齐** | 本文件 |

---

## 2. 四条差异性质表（**两组不得合并计数**）

| 用例 id | `kind` | 调用 | 差异性质 | 实测量值 | 排序后差 | 处置 |
|---|---|---|---|---|---|---|
| `ss2zp-normal-3` | normal | `[z,p,k]=ss2zp([-1 0;0 -2],[1;1],[1 0],0);` | **①集合相同、仅顺序** | ML `[-2,-1]` / TL `[-1,-2]`；runner `p: abs=1.000e+0 rel=5.000e-1` | **0** | known-difference（K53） |
| `tf2zp-normal-1` | normal | `[z,p,k]=tf2zp(num,den);`（`num=[1 2]`,`den=[1 3 2]`） | **①同上** | ML `[-2,-1]` / TL `[-1,-2]`；`abs=1.000e+0 rel=5.000e-1` | **0** | known-difference（K53） |
| `tf2zp-normal-3` | normal | `[z,p,k]=tf2zp([2 1],[1 4 3]);` | **①同上** | ML `[-3,-1]` / TL `[-1,-3]`；`abs=2.000e+0 rel=6.667e-1` | **0** | known-difference（K53） |
| `tf2zp-boundary-5` | boundary | `[z,p,k]=tf2zp([1 0 0],[1 3 3 1]);` | **②集合不同：ML/QR 在三重根上的舍入** | TL 精确 `-1,-1,-1`；ML `-0.99999671095512865 ± 5.6968468871118996e-06i` + `-1.000006578089738`；`abs=6.578e-6 rel=6.578e-6` ≈ **1.086×eps^(1/3)**（`eps^(1/3)=6.0555e-6`） | 非 0 | **单列** known-difference（K54），**即使顺序全对齐仍会差** |

**三条硬事实支撑"不可对齐"**：
1. 顺序**完全由内核 `roots()` 决定**，不是 `ss2zp`/`tf2zp` 的排序逻辑 —— `toolbox/control/tf2zp.m` 内注释原文「The pole ORDER is intentionally left untouched」；`ss2zp` 无独立排序代码。
2. MATLAB 侧顺序来自 **LAPACK Schur**；A/A2 两条复刻路径都已判死（§1.2）。
3. 三重根那条的偏差落在 `O(eps^(1/3))` **理论必然尺度**上 —— 要"两侧一致"等于**要求实现更不准**。

---

## 3. 文件级 diff（全部为标注，无行为变更）

| 文件 | 变更 | before → after（SHA-256） |
|---|---|---|
| `tests/toolbox_cases/control.json` | `tf2zp` / `ss2zp` 各加 1 个 `note`（指向 K53/K54 + 裁决 C + "判定仍为 FAIL 不是 KNOWN"）；**用例代码 / `compare` / `tol` / `matlab` 一字未动** | `C28E4459…C04B`（kalman 改动后） → **`F418521E…B741`**，20,437 B → **21,454 B** |
| `docs/gaps.md` | 新增 K53、K54 两行（并把此前 K52 行复位，避免行被覆盖） | 61,597 B → **66,018 B**（SHA `5261B4E5…0423`） |
| `docs/testing/artifact-freeze.md` | 新增 §6.5（4 条 known-difference 冻结登记） | 35,668 B → **38,270 B**（SHA `04B05922…8D0C`） |
| `docs/review/2026-12-07-pole-order-C-register.md` | **新建**（本文件） | — |

**未改**：`roots` 实现（内核，非本层）、`toolbox/control/tf2zp.m`、`ss2zp.m`、`zp2ss.m`、`tests/toolbox_compare.mjs`。

---

## 4. 判定归属：为什么这 4 条**不是 KNOWN**

- runner 的 `KNOWN` 只有一条路径：`kernelLimit(tl.error)` 命中已登记的内核限制文本（`tests/toolbox_compare.mjs:604-607`）。这 4 条**没有报错**（是数值/顺序差异），**结构上不可能**落进 KNOWN。
- "known-difference" 是**登记性质**，不是分桶结果。要在报告里把 FAIL 变成 KNOWN，有两条路：①给 runner 加"已知差异白名单"分桶（**改尺子，需用户批**）；②改 tol / 排序后再比（**方案 D，用户已否**）。
- 所以本轮的处理是：**`FAIL` 原样保留，用三处标注让读者知道它已被裁定、不追**（`control.json` note → `gaps.md` K53/K54 → `artifact-freeze.md` §6.5）。

---

## 5. 边界声明（必读）

> **本裁决不声称 TensorLab 已对齐 MATLAB 的极点顺序，只登记为不可达。** 3 条顺序差异（K53）在用户否掉 A/A2 之后，**本轮不再尝试实现层复刻**；`tf2zp-boundary-5`（K54）的差**不是顺序问题**，它在顺序完全对齐后**仍会差**，其终局需单独的"容差/条件数口径"裁决（本单不碰、不改 tol）。

其他边界：
- 未验证：A2 探针只覆盖 24 条随机多项式，"16/24"是**该样本**的复现率，不是"所有多项式都不可复刻"的证明（用户已据此裁 C，本单不重开）。
- 本单不改变 A10 的冻结计数（13 PASS / 4 FAIL / 4 WARN / 4 TIMEOUT / 0 CRASH），4 条 FAIL **仍在**。

---

## 6. 证据清单

| 文件 | 用途 |
|---|---|
| `docs/review/2026-12-07-a10-finalexe-k2done-evidence/a10-finalexe-20261207-071512.results.json` | 4 条 FAIL 的 `code / verdict / detail / absErr / relErr` 原文（40,678 B） |
| `docs/review/2026-12-07-pole-order-4fail-evidence.md` | §0 三分类、§3–§4 ML 全精度极点、`eps^(1/3)` 尺度分析（14,570 B） |
| `docs/review/2026-12-07-pole-evidence/ml_pole_truth.log` | MATLAB 极点原始输出（6,987 B） |
| `docs/review/2026-12-07-lapack-eig-feasibility.md` / `…-a2-pure-rust-schur-order.md` / `…-a2-probe-results.md` | A / A2 判死依据 |
| `docs/gaps.md` K53 / K54 | 缺口登记（含"仍是 FAIL 不是 KNOWN"） |
| `docs/testing/artifact-freeze.md` §6.5 | 冻结口径登记 |

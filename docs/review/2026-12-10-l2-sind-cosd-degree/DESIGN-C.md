# C 级修法设计（裁 1 = C）— 每一步都写得出恒等式

本文件是**设计**，不是实施记录。**尚未改任何一行**：`sind.rs` / `cosd.rs` / `degree_helpers.rs` 的指纹见 §5，
与 `REPORT.md` 里登记的一致。等构建窗口。

## 1. 要解决的两件事，各自对应什么

| 缺陷 | 现状 | 修法 | 依据 |
|---|---|---|---|
| 大幅角按原值算 | 落不到精确值表就 `(x*DEG_TO_RAD).sin()` | 用**精确余数**把角折到 `[0,90)` 再算 | 三角函数的**周期 360°** 与 **90° 象限恒等式**；`fmod` 是 IEEE 精确运算，折角本身零误差 |
| 负半轴零点丢符号 | 直接返回 `0.0` 字面量 | `sin` 按**奇函数**回符号；零点按 `copysign(0,x)` | `sin(-t) = -sin(t)`；`sin(0) = +0` ⇒ `sin(-0) = -0` |

`cos` 不需要回符号（偶函数），且 `cos` 的零点恒为 `+0`（见 §3 第 6 步）。

## 2. 折角为什么可以是**精确**的（不是近似）

设输入 `x`（degrees，f64，有限）。记 `r = |x| % 360.0`。

- `%`（Rust `f64` 的 `Rem`）就是 IEEE `fmod`：**结果精确、无舍入**（余数由被除数的二进制表示唯一决定）。
- 所以存在整数 `k` 使 `|x| = 360k + r` **在实数上严格成立**（不是近似）。
- 于是 `sin(x°) = sin(|x|°)·sign_p`，而 `sin(|x|°) = sin(r°)`（周期 360°）、`cos(|x|°) = cos(r°)`。

同理 `a = r % 90.0` 精确，且 `q = (r - a) / 90` 的**分子精确**（`r - a` 是 90 的整数倍，且在 f64 里可精确表示），
所以 `r = 90q + a` 严格成立。

> 实现注意（**必须这么写**）：先算 `a = r % 90.0`，再由 `q = ((r - a) / 90.0) as u8` 反推象限。
> **不能**写 `q = (r / 90.0) as u8`——当 `r = 90 - 1ulp` 时 `r/90.0` 会舍入成 `1.0`，`q` 取 1，`a` 变成负数。
> 这是唯一一个「写法错就会静默错」的地方，实现时按上面那行照抄。

## 3. 逐步恒等式（实现注释就照这个写）

设 `ax = |x|`，`r = ax % 360`，`a0 = r % 90`，`q = (r - a0)/90 ∈ {0,1,2,3}`，`a0 ∈ [0,90)`。

**第 1 步｜取绝对值 + 记奇偶性**
`cos(-t) = cos t`（偶）；`sin(-t) = -sin t`（奇）。
⇒ 只用 `ax` 做折角，`sin` 最后按 `x` 的符号翻一次，`cos` 不翻。

**第 2 步｜周期折角**
`sin(t + 360k) = sin t`，`cos(t + 360k) = cos t`。
⇒ `sin(x°) = sin(ax°) = sin(r°)`，`cos` 同。这一步用 `fmod`，精确（§2）。

**第 3 步｜象限拆分**
`sin(90° + t) = cos t`，`sin(180° + t) = -sin t`，`sin(270° + t) = -cos t`；
`cos(90° + t) = -sin t`，`cos(180° + t) = -cos t`，`cos(270° + t) = sin t`。
⇒ 把 `[0,360)` 拆成 `[0,90)` 内的 `a0` + 象限号 `q`，只算 `sin(a0)`、`cos(a0)`。

**第 4 步｜45° 互补（极点邻近精度全靠这步）**
`a0 > 45°` 时令 `b = 90° - a0`（`b ∈ (0,45]`），则
`sin(a0) = sin(90° - b) = cos b`，`cos(a0) = cos(90° - b) = sin b`。
两个作用：
1. **精度**：`a0` 贴 90°（如 `89.9999999999`）时 `cos(a0)` 本身只剩 `1e-12` 量级，
   直接算 `(a0·π/180).cos()` 的相对误差是 `1e-5~1e-4`；换成 `sin(b)`、`b ≈ 1e-10°` 就没有相消。
   ⇒ `p36/p37/p41` 三格正是靠这步才过 1e-9。
2. **精确性**：`90.0 - a0` 在 `a0 ∈ [45,90]` 上**精确**（Sterbenz 引理：`a0/2 ≤ 90 ≤ 2·a0` 在 `45 ≤ a0 ≤ 90` 恒成立），
   所以换算式不引入误差。

**第 5 步｜按象限回装**
`q=0 → {sin: +sa, cos: +ca}`；`q=1 → {sin: +ca, cos: -sa}`；`q=2 → {sin: -sa, cos: -ca}`；`q=3 → {sin: -ca, cos: +sa}`
（`sa = sin(a0)`、`ca = cos(a0)`）。全部来自第 3 步那六个恒等式。

**第 6 步｜符号与零**
- `sin`：`x < 0`（含 `-0`）时结果取反 —— 奇函数。零点上 `q ∈ {0,2}` 且 `a0 = 0`，回装后是 `±0`，
  其符号随 `x`：`sin(180k°)` 是 `sin(0)=+0` 的奇延拓 ⇒ `sind(-180) = -0`、`sind(180) = +0`。
  实现上直接写 `if v == 0.0 { return copysign(0.0, x) }`，把「奇延拓」这条恒等式的结论一次性钉死。
- `cos`：**不取反**（偶函数）。零点上 `q ∈ {1,3}` 且 `a0 = 0`，回装得 `∓0`；R2026a 实测 **恒为 `+0`**
  （`cosd(±90) = +0`、`cosd(±270) = +0`，`1/cosd(±270)` 两侧都是 `+Inf`）。
  依据：`cos(90°)` 是 `cos` 在 `±90°` 的偶延拓值 `+0`；`cos(270°) = cos(270°-360°) = cos(-90°) = cos(90°) = +0`（周期 + 偶）。
  实现上写 `if v == 0.0 { return 0.0 }`。

**第 7 步｜精确值表保持原样**
`0/±30/±60/±90/±120/±150/±180` 仍走原有 snap 表（R2026a 在 30° 的整数倍上给精确有理数 `0, ±0.5, ±1`，
而 `sin(30°·π/180)` 在 f64 下是 `0.49999999999999994`）。这一层不在本单改动范围，**位置不变、内容不动**，
只是从「`phi` 命中表 → 返回」这条路径**之后**才进第 1–6 步的折角路径。

## 4. 代码落点（三处，均小改）

### 4.1 `degree_helpers.rs`（新增两个私有函数，不改 `reduce_degrees`）

```rust
/// Exact split of a finite degree angle into a quadrant index q and a residual
/// a0 such that |angle| = 360k + 90q + a0 with a0 in [0, 90) -- all exact.
/// `%` on f64 is IEEE fmod (exact); `r - a0` is a multiple of 90 and exactly
/// representable, so `(r - a0) / 90` is exact.  NOTE: do NOT compute q as
/// `(r / 90.0) as u8` -- for r = 90 - 1ulp that division rounds up to 1.0.
pub(super) fn quadrant_split(angle: f64) -> Option<(f64, u8)>

/// sin of the residual a0 in [0,90), computed on b = min(a0, 90-a0) <= 45 so that
/// neither sin nor cos suffers cancellation near the poles:
///   sin(a0) = sin(90-b) = cos b   (a0 > 45)
///   cos(a0) = cos(90-b) = sin b   (a0 > 45)
pub(super) fn sin_cos_residual(a0: f64) -> (f64, f64)
```

### 4.2 `sind.rs`

替换 `sind_scalar` 的 `else` 分支（`sind.rs:146-148`）：

```rust
    } else {
        // Period 360 + quadrant identities + oddness; see DESIGN-C.md step 1-6.
        let (a0, q) = quadrant_split(x).expect("finite checked above");
        let (sa, ca) = sin_cos_residual(a0);
        let v = match q { 0 => sa, 1 => ca, 2 => -sa, _ => -ca };  // sin(90+t)=cos t, sin(180+t)=-sin t, sin(270+t)=-cos t
        let v = if x.is_sign_negative() { -v } else { v };          // sin is odd
        if v == 0.0 { f64::copysign(0.0, x) } else { v }            // sin(180k) is the odd extension of sin(0)=+0
    }
```

同时把 `sind.rs:136-137` 的 `0.0` 改成 `f64::copysign(0.0, x)`（精确值表里 `phi ∈ {0,180}` 那一支）。

### 4.3 `cosd.rs`

`cosd.rs:141` 同样替换成象限路径（`cos` 不翻符号、零归一为 `+0`）：

```rust
    } else {
        let (a0, q) = quadrant_split(x).expect("finite checked above");
        let (sa, ca) = sin_cos_residual(a0);
        let v = match q { 0 => ca, 1 => -sa, 2 => -ca, _ => sa };  // cos(90+t)=-sin t, cos(180+t)=-cos t, cos(270+t)=sin t
        if v == 0.0 { 0.0 } else { v }                              // cos is even: cos(+-90) = cos(+-270) = +0
    }
```

`cosd.rs:134-135`（`phi == ±90 → 0.0`）已经是 `+0`，不用改。

### 4.4 不动的部分（明确写出来，免得被顺手改）

- `reduce_degrees`（`degree_helpers.rs:11-22`）**不动**：它只服务精确值表，本身精确。
- 复数分支 `sind_complex` / `cosd_complex` **不动**：本单只测 double 实标量，复数路径未观测（`REPORT.md` §7.4）。
- F32 / GPU 分支 **不动**：它们都调用同一个 `*_scalar`，改 `*_scalar` 即覆盖；但**未实测**，不宣称。
- 既有单测的**期望值一个不改**（`cosd_exact_values_first_period`、`cosd_exact_values_negative_and_wrapped`、
  `cosd_int_input_returns_exact` 等）。新增断言属「加尺子」，按约束需你先批，本设计**不含新增断言**。

## 5. 指纹（现采，2026-12-10 19:4x）

| 文件 | bytes | LF | CR | sha256 |
|---|---|---|---|---|
| `third_party\runmat\runmat-runtime\src\builtins\math\trigonometry\sind.rs` | 17,614 | 444 | 0 | `EB3A2070B381CC13576A9E4CDBAECE0B1EBBA6752D2DB43876EF3E928E2488B4` |
| `...\cosd.rs` | 23,275 | 588 | 0 | `4A5F7FD6FABA9701543BB6AACE5B3FF33941E13CC5E19895669DCBA83B95BE5F` |
| `...\degree_helpers.rs` | 1,681 | 49 | 0 | `212081EAE0A88E7B6CFBE7D0356C4CDF679844640ABEAABC694E3FF85F3D70B0` |
| `toolbox\ml-elfun\secd.m` | 958 | 22 | 0 | `BB5162BDDDE451E7610345747EFFEA2B54717C763FA00CDB8FCBA4EF19DB263C` |
| `toolbox\ml-elfun\cscd.m` | 1,804 | 50 | 0 | `16FBAD01218E4B150A8FEE1D54931C1F8FFE8F1BCAA0C10F42369A464AD57555` |
| `toolbox\ml-elfun\cotd.m` | 1,834 | 49 | 0 | `99BB200FDAED11449A3CB47332729DB2BB825C58003EF04778C5C978FABD0579` |

## 6. 撤 `.m` 绕行 + 整树判等（裁 2）

裁 2 = 撤，且必须给整树判等。**基线已封存**：`M-BASELINE-20261210.txt`
（**1,708 个 `.m`**，261,065 B，LF=CR=1,712，`56B4226F5B10E447478EA4A5B303140902832B69AE50CBFDFC561DF5F7A6772B`；
范围 = 仓库内全部 `*.m`，排除 `target / third_party / .git / .tmp / node_modules / .agents`）。

撤后重采一份 `M-AFTER-<时间>.txt`，然后：

```
powershell -ExecutionPolicy Bypass -File scripts\m_tree_diff.ps1 ^
  -Before ...\M-BASELINE-20261210.txt -After ...\M-AFTER-<时间>.txt ^
  -ExpectChanged 'toolbox\ml-elfun\secd.m','toolbox\ml-elfun\cscd.m','toolbox\ml-elfun\cotd.m'
```

判等成立的条件同时三条：`CHANGED` 集合**恰好等于**这 3 个、`ADDED=0`、`REMOVED=0`，输出 `VERDICT=OK`。

**脚本已做过正负对照自测**（不是「写完了看着像能用」）：

| 自测 | 输入 | 期望 | 实测 |
|---|---|---|---|
| 1 | 同一份清单 | `CHANGED=0 / VERDICT=OK` | 一致 |
| 2 | 翻一个 sha + 造一条 ADDED | `CHANGED=1 / ADDED=1 / VERDICT=NOT_OK` | 一致（改动落在 `demos\optim_demo.m`） |
| 3 | `-ExpectChanged` 给错文件 | `MATCH=False` 且列出 expected/got | 一致 |
| 4 | `-ExpectChanged` 给对文件 | `MATCH=True` | 一致（仍 `NOT_OK`，因那条假 ADDED 还在——说明 ADDED 独立生效） |

**撤的具体改法**（三个文件都改成「定义 + 类型检查」两段，不再做度数折叠、不再拼极点符号）：

- `secd.m`：`y = 1 ./ cosd(x);`（整型/单精度类型检查与 `~isreal` 分支保留）
- `cscd.m`：`y = 1 ./ sind(x);`（复数分支原本就是这句，合并后无分支）
- `cotd.m`：`y = cosd(x) ./ sind(x);`

依据（不写「因为已经修好了」这种话）：`sind` 修后对 `180k°` 返回 `copysign(0,x)`，所以
`1 ./ sind(-180) = -Inf`、`cosd(180)./sind(180) = -1/+0 = -Inf`、`cosd(270)./sind(270) = +0/-1 = -0`（= R2026a），
极点符号由内核承担，`.m` 里的 `(-1)^n / sign(0)` 拼接与 `mod` 折叠都成为多余；四条断言见 `shim-verdict.md` §2.1–2.3。

**另外两点**（不是我能单方面定的，先写明）：
1. 撤 `.m` 后 `secd/cscd/cotd` 的第 ④ 项验收必须重跑（48 格 → 应 48/48），这个在窗口内做。
2. `.m` 文件头注释里现在写着「临时绕行·非根治」「内核 SIND 不保号」等字句，撤的时候**必须同步删掉**，
   否则会在代码里留下与事实相反的注释（比没有注释更坏）。

## 7. 顺序（按你给的三段）

1. 窗口开 → 改三个 `.rs`（`xxx.new` + 自检 + `Move-Item -Force`，禁 `File::Copy` 覆盖）→ 构建。
2. 跑 42 点网格 84 格 + 既有 `cosd_exact_values_*` / `sind_*` 单测（期望值不动）→ 84/84 才算 C 落地。
3. 再撤三个 `.m` → 重采 `.m` 树 → 整树判等 `VERDICT=OK` → 48 格复核 + `cargo xtask layers`。

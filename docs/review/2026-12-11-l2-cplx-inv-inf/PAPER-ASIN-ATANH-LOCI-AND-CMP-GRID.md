# PAPER-ASIN-ATANH-R1 — `asin` / `atanh` 复数路径落点 ＋ R2026a 逐格 CMP 清单（纯纸面）

**件性质**：纯纸面。**本清单不含任何实跑证据**——未跑 `tensorlab.exe`、未跑 MATLAB、未跑 `cargo`/`rustc`/`link`/`cl`、未取 `target\` 任何指纹、未改任何源码（含 `third_party\runmat\runmat-runtime\src\object\resolve.rs`，未读其内容、未写入）。
**结论上限**：在 M2 窗收窗并经 Leader 放行之前，本件**不得**被当作任何一格「通过」的依据；§3 标「已确立」者指仓内**既录** R2026a 真值（本件未重跑、未复核真值文件在盘），§4 全部标「待跑·未验证」。
**时间基准**：`TZ=China Standard Time (+08:00)`
**依据**：Leader 2026-12-13 19:55:01 放行的纸面段（①只读源码落点表 ②CMP 清单 ③不含实跑证据的声明）。
**编号映射（防串，Leader 2026-12-13 20:12 要求）**：本文件 §4 的 `CMP-A1…CMP-A10` / `CMP-B1…CMP-B10` 与既有「L2 复数反函数**单点判据 B3/B4**」的编号**无关**（那套里 B1/B2 是复合格、TL 侧输入已成 `(NaN,Inf)`，不可当单点判据）；引用本文件必须带 `CMP-` 前缀。

---

## §0 摘要

1. 生产代码里 `asin`/`atanh` 的**复数路径只有 4 个调用点**（各 2 个：标量 ＋ 张量），全部是**直接调 `num_complex`**，调用后统一过本地 `zero_small`（`ZERO_EPS = 1e-12`）。
2. `runmat-vm` 侧**零命中**（`asin|atanh` 在 `runmat-vm\src\**` 无匹配）；`runmat-value\src\**` 零命中；`crates\tl-*\**` 零命中。⇒ 落点唯一在 `runmat-runtime` 的 `math\trigonometry`，**不是编译器/VM 问题**。
3. 依赖库 `num-complex 0.4.6` 的两个公式**本身没有 Inf/NaN 分量守卫**：`asin` 走 `-i·ln(sqrt(1-z²)+i·z)`、`atanh` 走 `(ln(1+z)-ln(1-z))/2`；在 `re=0 & im=±Inf` 与 `re/im=±Inf` 上必然触发 `0·Inf` 与 `Inf-Inf` ⇒ `NaN`。这是「未处理 0 分量乘 Inf」的**机制级落点**（静态推理，未跑）。
4. 两处**不对称**（供实现前一并决定，不在本件裁决）：
   - 实轴注释明确写「实部**不**过 `zero_small`」（`asin.rs:342-344`、`atanh.rs:352-354`），但**复数路径仍然过** `zero_small`（`asin.rs:365/374/378`、`atanh.rs:341/345/393`）⇒ 同一函数两条路径口径不一致；且 `zero_small` 返回 `0.0`（丢掉 `-0` 符号）。
   - `atanh` 实轴对 `±Inf` 有显式分支（`:361-369`），`asin` 实轴靠 `acosh(Inf)=Inf` 自然成立（`:340-341`）；**复轴两侧都没有对应分支**。

---

## §1 落点表（路径 ＋ 变体态 sha256 ＋ 行号 ＋ 原文）

变体态取本机工作区当前内容（见 §7 的抓取时点）；`sha256` 为**整文件**，小写十六进制。

| # | 路径（相对 `third_party\runmat\`） | 变体态 sha256 | 行号 | 原文 |
|---|---|---|---|---|
| 1 | `runmat-runtime\src\builtins\math\trigonometry\asin.rs` | `15cc7332555e560c410096d0e6e2d04da85c175a0a63cdc7f484c02eb3419af7` | `:364` | `let result = Complex64::new(re, im).asin();` |
| 2 | 同上 | 同上 | `:365` | `Value::Complex(zero_small(result.re), zero_small(result.im))` |
| 3 | 同上 | 同上 | `:373` | `let result = Complex64::new(real, imag).asin();` |
| 4 | 同上 | 同上 | `:377` | `let result = num_complex::Complex32::new(real, imag).asin();` |
| 5 | 同上 | 同上 | `:396-402` | `fn zero_small(value: f64) -> f64 {` / `if value.abs() < ZERO_EPS { 0.0 } else { value }` |
| 6 | 同上 | 同上 | `:381` | `Ok(crate::builtins::common::random_args::complex_tensor_into_value(tensor))`（复数张量回值出口；`atanh` 对应点为 `atanh.rs:348`） |
| 7 | `runmat-runtime\src\builtins\math\trigonometry\atanh.rs` | `27f3d3751f2f494c422ce3ad7ecf99b6f4208ec163ed96b0b7341c326fd3be1a` | `:392` | `let result = Complex64::new(re, im).atanh();` |
| 8 | 同上 | 同上 | `:393` | `Value::Complex(zero_small(result.re), zero_small(result.im))` |
| 9 | 同上 | 同上 | `:340` | `let result = Complex64::new(real, imag).atanh();` |
| 10 | 同上 | 同上 | `:344` | `let result = num_complex::Complex32::new(real, imag).atanh();` |
| 11 | 同上 | 同上 | `:408-414` | `fn zero_small(value: f64) -> f64 {` / `if value.abs() < ZERO_EPS { 0.0 } else { value }` |
| 12 | 同上 | 同上 | `:361-369` | `//   atanh(+Inf) = ( 0, +1.5707963267948966)` … `(-0.0, -half_pi)` / `(0.0, half_pi)`（**仅实轴**） |
| 13 | `runmat-runtime\src\builtins\math\trigonometry\inverse_helpers.rs` | `257a37c0c1504e5f1abea41edcab591df1892c21fc422d82ccaf474771d72d21` | `:402-433` | `pub(crate) fn map_complex_tensor<F64, F32>(`（逐元素映射，**无**任何零分量/Inf 处理） |
| 14 | 同上 | 同上 | `:485` | `if mapped.iter().any(\|(_, imag)\| *imag != 0.0) {`（实→复提升的塌缩判据：`im` 恰为 `0.0` 才塌回实） |
| 15 | `Cargo.lock`（外部依赖，非本仓源码） | 见 §2 | `:3989-3992` | `name = "num-complex"` / `version = "0.4.6"` / `checksum = "73f88a1307638156682bada9d7604135552957b7818057dcef22705b4d509495"`（**64 hex 全值，未截断**） |
| 16 | `…\.cargo\registry\src\rsproxy.cn-e3de039b2554c837\num-complex-0.4.6\src\lib.rs`（外部依赖源码） | 未判（未取 sha256） | `:450-454` | `pub fn asin(self) -> Self {` / `// formula: arcsin(z) = -i ln(sqrt(1-z^2) + iz)` / `-i * ((Self::one() - self * self).sqrt() + i * self).ln()` |
| 17 | 同上 | 未判（未取 sha256） | `:560-570` | `pub fn atanh(self) -> Self {` / `// formula: arctanh(z) = (ln(1+z) - ln(1-z))/2` / 只特判 `self == one` / `self == -one`，其后 `((one + self).ln() - (one - self).ln()) / two` |

**零命中（反向证据，防止「还有第二个落点」）**：`asin|atanh` 在 `runmat-vm\src\**\*.rs` 无匹配；`atanh|fn asin` 在 `runmat-value\src\**\*.rs` 无匹配；`atanh|.asin()` 在 `crates\**\*.rs` 无匹配（gitignore 之外的工作树）。`Complex64::new(...).(asin|atanh)()` 全 `runmat-runtime\src` 仅 §1 的 4 处生产点 ＋ 6 处测试内 `expected`（`:522/:582/:613/:646` 等）。

---

## §2 机制（**静态推理·未验**，不得当结论）

### 2.1 `asin`

`num-complex 0.4.6` 的实现在 `lib.rs:450-454`：`-i * ((1 - z*z).sqrt() + i*z).ln()`。

- `z = (0, ±Inf)`：`z*z` 的实部 `0*0 - (±Inf)(±Inf) = -Inf`，虚部 `0*(±Inf) + (±Inf)*0` **两项都是 `0*Inf` ⇒ `NaN`**。⇒ `1 - z*z = (Inf, NaN)` ⇒ `.sqrt()` 走极坐标 `hypot(Inf, NaN) = NaN` ⇒ `(NaN, NaN)` ⇒ 最终 `-i * X` 里还会再出现 `0 * Inf`。
- `z = (0, ±1e16)`（大有限虚部）：`z*z = (-1e32, 0)`、`sqrt(1-z²) ≈ (1e16, -0)`、`i*z = (-1e16, 0)`，两者相加 ≈ `(0, 0)`（**灾难性抵消**，逐位是否为精确 `0` 未验）；`ln(0,0) = (-Inf, 0)`；`-i * (-Inf + 0i)` 的实部为 `0 * (-Inf) = NaN`。
- `z = (+Inf, +Inf)`：`z*z = (Inf*Inf - Inf*Inf, Inf*Inf + Inf*Inf) = (NaN, Inf)` ⇒ 后续全 `NaN`。

### 2.2 `atanh`

`lib.rs:560-570`：`((1+z).ln() - (1-z).ln())/2`，只特判 `z == ±1`。

- `z = (0, +Inf)`：`1+z = (1, Inf)`、`1-z = (1, -Inf)`；两者 `ln` 的实部均为 `ln(hypot(1, Inf)) = Inf` ⇒ **`Inf - Inf = NaN`**（虚部 `π/2 - (-π/2) = π` ⇒ `(NaN, π/2)`）。
- `z = (0, ±1e16)`（大有限虚部）：两个 `ln` 实部同为 `≈36.7…` 的有限值、虚部 `±π/2` ⇒ 差为有限值（静态预测**不**出 NaN，与 `asin` 不同类）。
- `z = (+Inf, 1)`：`1+z = (Inf, 1)`、`1-z = (-Inf, -1)`；实部 `Inf - Inf = NaN`。

### 2.3 依赖库无守卫（本件认定的「直调」证据）

`num-complex 0.4.6` 的 `asin`/`atanh` **没有** `is_infinite`/`is_nan` 分支（`lib.rs:450-454`、`:560-570` 全文即上述公式 + `±1` 特判）。⇒ 输入含 `±Inf` 或「`0` 分量 × `Inf`」时，NaN 由公式自身产生，**不在 RunMat 侧**。

### 2.4 `zero_small` 的影响（**不能把 NaN 洗成 `+0`**）

`zero_small(NaN)`：`NaN.abs() < 1e-12` 为 `false` ⇒ 原样返回 `NaN`。⇒ `zero_small` **不可能**修复本缺陷；它只把 `|x| < 1e-12` 的有限值改成 `0.0`（**并丢掉 `-0` 符号**）。既有实轴注释已明写「实部不过 `zero_small`」（`asin.rs:342-344`、`atanh.rs:352-354`），而复数路径仍过 ⇒ 这是**第二条待裁决的口径不一致**，不在本件裁决。

---

## §3 已确立格（真值来源＝仓内**既录** R2026a 真值；本件未重跑）

### 3.1 `asin` 实轴（来源：`asin.rs:329-338` 注释引用的两份 truth 文件，sha256 逐字照录）

| 输入 | R2026a 真值 | 来源 |
|---|---|---|
| `asin(Inf)` | `( 1.5707963267948966, -Inf)` | `truth_probe2.out.txt` sha256 `207B93FA6A21FFCF57EB299E2A454C6645CB9FFCA65D995CA907223FCA0A8B9B` |
| `asin(-Inf)` | `(-1.5707963267948966, +Inf)` | 同上 |
| `asin(1e16)` | `( 1.5707963267948966, -37.534508668464682)` | 同上 |
| `asin(-1e16)` | `(-1.5707963267948966, +37.534508668464682)` | 同上 |
| `asin(2)` | `( 1.5707963267948966, -1.3169578969248166)` | 同上 |
| `asin(-2)` | `(-1.5707963267948966, +1.3169578969248166)` | 同上 |
| `asin(1e-16)` / `asin(1e-13)` / `asin(NaN)` | `9.9999999999999998e-17` / `1e-13` / `(NaN, 0)` 且 `isreal = 1` | `truth_probe3.out.txt` sha256 `BCA4C8E0B3A188701D3F996B57721BD76B872D6B9347CF425D18AC4B6ECC39D6` |

### 3.2 `atanh` 实轴（来源：`atanh.rs:352-354`、`:361-363`、`:425-427` 注释，同引 `truth_probe2/3`）

| 输入 | R2026a 真值 | 来源 |
|---|---|---|
| `atanh(+Inf)` | `( 0, +1.5707963267948966)` | `truth_probe2.out.txt` |
| `atanh(-Inf)` | `(-0, -1.5707963267948966)` | 同上 |
| `atanh(1e-16)` / `atanh(-1e-16)` | `±9.9999999999999998e-17`（**实部不置零**） | `truth_probe3.out.txt` |
| `atanh(2)` / `atanh(-2)` | `(+0.5493…,+1.5708…)` / `(-0.5493…,-1.5708…)`（虚部随 `sign(x)`，**不是**固定 `+π/2`） | `truth_probe2.out.txt` |

### 3.3 复数输入的分量构造规则（来源：Leader 2026-12-13 19:55 复述的 R2026a 规则，非本次实跑）

| 构造 | 分量 | 判据 |
|---|---|---|
| `Inf*1i` | `(0, +Inf)` | `re` 精确 `+0`、`im` 保留 `+Inf` |
| `-Inf*1i` | `(0, -Inf)` | 同上，`im` 为 `-Inf` |
| `Inf+Inf*1i` | `(+Inf, +Inf)` | 两分量各保留 `+Inf` |
| `(Inf*1i)*1i` | `(-Inf, 0)` | `re = -Inf`、`im` 精确 `0` |
| `NaN*1i` | `(0, NaN)` | `re` 精确 `+0`、`im` 为 `NaN` |

**必须说清**：3.3 是「**输入怎么构造**」的规则，**不是** `asin`/`atanh` 对这些输入的**输出真值**。输出真值一格都没有，见 §4。

---

## §4 待跑格（复输入：真值未取，**全部「待跑·未验证」**）

判据预登记（**不是**真值）：
- `re`：以 R2026a 实跑值逐位为准，**必须记录零的符号**（`+0` / `-0`）；
- `im`：与 R2026a 逐位相等；
- 先验：除 `NaN*1i` 相关格外，**出现 `NaN` 即判错**（`NaN*1i` 格是否合法为 `NaN` 须以真值为准，不得先验判错）；
- 现状能否达成：**未知**，本件不给「应输出什么」，只给「必须实跑」。

| # | 表达式 | 输入分量 | 类别 | 状态 | 静态预测（**未验，不得当结论**） |
|---|---|---|---|---|---|
| CMP-A1 | `asin(Inf*1i)` | `(0, +Inf)` | `re=0 × Inf` | 待跑·未验证 | `(NaN, NaN)` |
| CMP-A2 | `asin(-Inf*1i)` | `(0, -Inf)` | 同上 | 待跑·未验证 | `(NaN, NaN)` |
| CMP-A3 | `asin(Inf+Inf*1i)` | `(+Inf, +Inf)` | 双 Inf | 待跑·未验证 | `(NaN, NaN)` |
| CMP-A4 | `asin((Inf*1i)*1i)` | `(-Inf, 0)` | 纯实 `-Inf` 的复形态 | 待跑·未验证 | 走 `Complex64::asin`，与实轴 `asin(-Inf)` 是否同值**未验** |
| CMP-A5 | `asin(NaN*1i)` | `(0, NaN)` | NaN 分量 | 待跑·未验证 | `(NaN, NaN)`，是否应 Na**须以真值定** |
| CMP-A6 | `asin(1e16*1i)` | `(0, +1e16)` | **大有限虚部** | 待跑·未验证 | `re` 因 `0*(-Inf)` 出 `NaN`；`im` 待定 |
| CMP-A7 | `asin(-1e16*1i)` | `(0, -1e16)` | 大有限虚部 | 待跑·未验证 | 同 CMP-A6 镜像 |
| CMP-A8 | `asin(1+1e16*1i)` | `(1, 1e16)` | 大有限虚部 | 待跑·未验证 | 未推（避免臆断） |
| CMP-A9 | `asin(Inf+1i)` | `(+Inf, 1)` | 实部 Inf | 待跑·未验证 | `(NaN, …)` 级别，具体未推 |
| CMP-A10 | `asin(Inf+1e16*1i)` | `(+Inf, 1e16)` | 双 Inf/大数 | 待跑·未验证 | 未推 |
| CMP-B1 | `atanh(Inf*1i)` | `(0, +Inf)` | `Inf-Inf` | 待跑·未验证 | `(NaN, π/2)` |
| CMP-B2 | `atanh(-Inf*1i)` | `(0, -Inf)` | 同上 | 待跑·未验证 | `(NaN, π/2)`（虚部符号亦待定） |
| CMP-B3 | `atanh(Inf+Inf*1i)` | `(+Inf, +Inf)` | 双 Inf | 待跑·未验证 | `(NaN, …)` |
| CMP-B4 | `atanh((Inf*1i)*1i)` | `(-Inf, 0)` | 纯实 `-Inf` 的复形态 | 待跑·未验证 | 与实轴 `atanh(-Inf)=( -0, -π/2)` 是否同值**未验** |
| CMP-B5 | `atanh(NaN*1i)` | `(0, NaN)` | NaN 分量 | 待跑·未验证 | 未推；Na**须以真值定** |
| CMP-B6 | `atanh(1e16*1i)` | `(0, +1e16)` | **大有限虚部** | 待跑·未验证 | 静态预测**不**出 NaN：`(≈0, ≈π/2)`（与 CMP-A6 不同类） |
| CMP-B7 | `atanh(-1e16*1i)` | `(0, -1e16)` | 大有限虚部 | 待跑·未验证 | 同 CMP-B6 镜像 |
| CMP-B8 | `atanh(1+1e16*1i)` | `(1, 1e16)` | 大有限虚部 | 待跑·未验证 | 未推 |
| CMP-B9 | `atanh(Inf+1i)` | `(+Inf, 1)` | 实部 Inf | 待跑·未验证 | `(NaN, …)` 级别，具体未推 |
| CMP-B10 | `atanh(Inf+1e16*1i)` | `(+Inf, 1e16)` | 双 Inf/大数 | 待跑·未验证 | 未推 |

**每格必须四件**：①命令原文 ②stdout（含 `re`/`im` 的十六进制或 `%.17g` 全精度）③MATLAB 同表达式同格式真值 ④`exit code`。本件一格都没有。

---

## §5 未做 / 不声明（fail-closed）

| # | 未做 | 后果 |
|---|---|---|
| N1 | 未跑 `tensorlab.exe` | §4 全部 20 格的「现状值」**未知**；§0-4 的静态预测一律不得当结论 |
| N2 | 未跑 MATLAB | §4 全部格**真值未取**；§3 仅转引仓内既录真值 |
| N3 | 未逐格实测 `re` 的零符号 | `+0` / `-0` 的判定（R2026a 规则的核心）**未验** |
| N4 | 未取 `target\` 任何指纹（窗内禁） | 本件不含任何 exe 态；M2 窗内 target 只许存在性/mtime，本件连存在性都未取 |
| N5 | 未取 `num-complex-0.4.6\src\lib.rs` 的 sha256 | §1 第 16/17 行变体态标「未判」 |
| N6 | 未读 `third_party\runmat\runmat-runtime\src\object\resolve.rs` | 遵守「收 r27 前不得动」；本件未触碰、未读 |
| N7 | 未核 `truth_probe2/3.out.txt` 是否仍在盘（仅照录源码注释里的 sha256） | §3 的「已确立」是**二级引用**，不是本件实测 |

---

## §6 一句话口径

`asin`/`atanh` 的复数路径只有 4 个直调 `num_complex` 的调用点（`asin.rs:364/373`、`atanh.rs:340/392`），库版本 `num-complex 0.4.6` 的公式在 `re=0 & im=±Inf` 与 `Inf-Inf` 上**自身产 NaN**，且 `zero_small` 无法把 NaN 洗成 `+0`；**复输入 20 格的真值一格未取、现状一格未测**，本件只能当「落点 ＋ 待跑清单」，不能当通过依据。

---

## §7 落盘三元组

- 路径：`F:\软件开发\TensorLab\docs\review\2026-12-11-l2-cplx-inv-inf\PAPER-ASIN-ATANH-LOCI-AND-CMP-GRID.md`（**新建**）
- bytes / LF / CR / 口径B 行数 / sha256：**写入后实测，逐字见交付消息**（本件不自报未测值）
- 源码变体态抓取时点：2026-12-13 19:5x（同一 PowerShell 调用内逐文件 `ReadAllBytes` 自算 bytes/LF/CR/SHA256，未用 `Get-FileHash`）
- 时间基准：`TZ=China Standard Time (+08:00)`

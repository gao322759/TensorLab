# CPLX-INV-INF 只读定位：`asin`/`atanh` 复数分支直调 `num_complex`（改动预判 + 影响面）

> **性质：只读定位件。本件不改任何 `.rs`、不跑 cargo、不碰 `target`、不写实现、不取新真值。**
> 作者：numeric-core-lead；时间基准 `TZ=China Standard Time (+08:00)`；落盘三元组见文末。
> 站内既有真值来源（不重复取）：`docs\review\2026-12-09-l2-elfun-inv-inf\truth-inf0\TRUTH-INF0.md`（19,015 B / LF 207 / CR 0 / sha256 `8D603334F609BDEFEB6135D475CB313FB3BFE90D2B9962ECD0884378D9EDA9FD`），其真值端 = `D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe`（`26.1.0.3203278 (R2026a)`），TL 端 = 冻结锚 `docs\review\2026-12-09-l2-elfun-inv-inf\exe-frozen\tensorlab-E223E4F4.exe`（180,822,528 B / `E223E4F4154B69D2ABDE47D37308CA701D70166A78ACFAD5222F0C20B67E2396`）。
> 引用纪律：`<行号>|<原文>`；源码引用一律用 sha256（vendor 源码 mtime 无判别力）。

---

## 0. 结论（三条，先给判断）

**C1｜可达性：6 个直调点全部可达，且都只由「输入本身是复数」触发。**
`Value::Complex`（标量）与 `Value::ComplexTensor`（F64/F32 存储）两条入口分别落到 6 个直调点；**实数输入与实数 `±Inf` 输入完全不经过这 6 点**（走 `*_real_parts`，已对）；**GPU 路径完全不经过这 6 点**（全部回落实数路径）。

**C2｜修法：不可能"事后修补"，只能"前置分流"。**
`num_complex` 只返回 `(NaN, NaN)` 或 `(NaN, ±Inf)` 这类终值，**中间量不可观测**；且已推出的产生链显示 NaN 出现在**最后的复数乘 `-i × ln(...)`** 里（`0 × (-Inf)`），即使把 `ln` 的输出接住也没用。⇒ 改动只能落在**调用前**：按输入结构分类，命中类别的直接给解析值，其余原样直调。

**C3｜影响面：被严格限制在「复数输入 × 2 函数 × 3 形态」= 6 点；不许顺手改 `zero_small`、`map_complex_tensor`、实数分支与 GPU 分支。**
最容易被"顺手改"从而把影响面从 2 个函数放大到全部复数调用点的是 `zero_small`（见 §5.4）——**本单明令禁改**。

---

## 1. 六个直调点的坐标与入口链

源码三元组（本轮实测）：

| 文件 | bytes | LF/CR | sha256 |
|---|---|---|---|
| `third_party\runmat\runmat-runtime\src\builtins\math\trigonometry\asin.rs` | 29,619 | 731 / 0 | `15CC7332555E560C410096D0E6E2D04DA85C175A0A63CDC7F484C02EB3419AF7` |
| `third_party\runmat\runmat-runtime\src\builtins\math\trigonometry\atanh.rs` | 35,778 | 893 / 0 | `27F3D3751F2F494C422CE3AD7ECF99B6F4208EC163ED96B0B7341C326FD3BE1A` |
| `third_party\runmat\runmat-runtime\src\builtins\math\trigonometry\inverse_helpers.rs` | 23,532 | 651 / 0 | `257A37C0C1504E5F1ABEA41EDCAB591DF1892C21FC422D82CCAF474771D72D21` |
| `third_party\runmat\runmat-runtime\src\builtins\math\elementwise\complex.rs` | 69,746 | 1726 / 0 | `C579B2B03CAAE2EB524106FA2A7032A4D401946D08BF520655373D29BCB8D7D9` |

### 1.1 `asin` 侧（3 点）

| # | 点 | 入口链 | 形态 |
|---|---|---|---|
| A-1 | `asin.rs:364`｜`let result = Complex64::new(re, im).asin();`（函数 `asin_complex_value`，`asin.rs:363-366`，结果过 `zero_small`：`:365`） | `asin_builtin` `:197` → `match` `:207` → `Value::Complex(re, im) => Ok(asin_complex_value(re, im))` `:209` | 标量 f64 |
| A-2 | `asin.rs:373`｜`let result = Complex64::new(real, imag).asin();`（F64 闭包 `:372-375`） | `:210|Value::ComplexTensor(ct) => asin_complex_tensor(ct)` → `asin_complex_tensor` `:368` → `map_complex_tensor` `:369` | 张量 F64 |
| A-3 | `asin.rs:377`｜`let result = num_complex::Complex32::new(real, imag).asin();`（F32 闭包 `:376-379`） | 同上 | 张量 F32 |

### 1.2 `atanh` 侧（3 点）

| # | 点 | 入口链 | 形态 |
|---|---|---|---|
| T-1 | `atanh.rs:340`｜`let result = Complex64::new(real, imag).atanh();`（F64 闭包 `:339-342`） | `atanh_builtin` `:202` → `:215|Value::ComplexTensor(ct) => atanh_complex_tensor(ct)` → `:335` → `map_complex_tensor` `:336` | 张量 F64 |
| T-2 | `atanh.rs:344`｜`let result = num_complex::Complex32::new(real, imag).atanh();`（F32 闭包 `:343-346`） | 同上 | 张量 F32 |
| T-3 | `atanh.rs:392`｜`let result = Complex64::new(re, im).atanh();`（函数 `atanh_complex_scalar` `:391-394`，结果过 `zero_small` `:393`） | `:214|Value::Complex(re, im) => Ok(atanh_complex_scalar(re, im))` | 标量 f64 |

**注**：`asin_builtin` 的 `Complex` 分支在 `:209`，`atanh_builtin` 在 `:214`；两者都在 `match` 的**第二/第三支**，`Value::GpuTensor` 在其前（`asin.rs:208` / `atanh.rs:213`）⇒ GPU 先分流，不会落到复数点。

### 1.3 f32 分支的判定口径（`map_complex_tensor`）

`inverse_helpers.rs:402-433`：`pub(crate) fn map_complex_tensor<F64, F32>(tensor, builtin, map_f64, map_f32)`；按存储分派——
- `:414|ComplexStorage::F64(values) => ComplexStorage::F64(values.into_iter().map(map_f64).collect())`
- `:417|ComplexStorage::F32(values) => ComplexStorage::F32(values.into_iter().map(map_f32).collect())`
- `:420|ComplexStorage::Integer(_) => return Err(…)`（typed complex integer 直接报错，不进本缺陷面）

⇒ **f32 与 f64 是两条独立闭包**，修 f64 不覆盖 f32；两个 f32 点（`asin.rs:377`、`atanh.rs:344`）必须同步处理，否则 single 复数输入仍是旧行为。

---

## 2. 现行为（复用既有真值，不重复取）

来源：`truth-inf0\inf0_probe.out.txt`（722 B / LF 17 / CR **17** / sha256 `7898F7C8F9FEBC358A5ED8EBAE3D9CFC64DA3B7366038E54A8FE6A0F0C2EC710`，MATLAB 端 CRLF）与 `truth-inf0\inf0_probe2.out.txt`（596 B / LF 13 / CR **13** / sha256 `E50E52DCDE99A9F04BD77461EB857E848C6CCEB36FDE3B6BDFB413C3EAD27902`）。**以上两个 sha 本轮由我独立重算，与 `TRUTH-INF0.md` §1.1 表逐字一致。**

| 格 | 表达式 | R2026a 真值 re / im | TL 现行为（`E223E4F4`） | 判定 | 落点 |
|---|---|---|---|---|---|
| B3 | `asin(complex(0,Inf))` | `0` / `Inf` | `NaN` / `NaN` | FAIL | A-1/A-2/A-3 |
| B4 | `atanh(complex(0,Inf))` | `0` / `1.5707963267948966` | `NaN` / `NaN` | FAIL | T-1/T-2/T-3 |
| F1 | `asin(complex(0,-Inf))` | `0` / `-Inf` | `NaN` / `NaN` | FAIL | 同上 |
| F2 | `atanh(complex(0,-Inf))` | `0` / `-1.5707963267948966` | `NaN` / `NaN` | FAIL | 同上 |
| F3 | `asin(complex(0,1e16))` | `0` / `37.534508668464682` | **`NaN`** / **`Inf`** | FAIL（re+im 双错） | 同上 |
| F5 | `asin(complex(Inf,Inf))` | `0.78539816339744828` / `Inf` | `NaN` / `NaN` | FAIL | 同上 |
| F6 | `atanh(complex(Inf,Inf))` | `0` / `1.5707963267948966` | `NaN` / `NaN` | FAIL | 同上 |
| F4 | `atanh(complex(0,1e16))` | `0` / `1.5707963267948966` | `0` / `1.5707963267948966` | **SAME（必须保持）** | — |

**必读的两条边界**（`TRUTH-INF0.md` §2.3 / §2.5 / §4.2，行号按其 LF 口径）：
- 构造侧无缺陷：`complex(0,Inf)` 在 TL 侧能原样构造（`A7` **SAME**）⇒ B3/B4 是**纯 L2 反函数缺陷**，与乘法无关。
- `B1/B2`（`asin(Inf*1i)` / `atanh(Inf*1i)`）是**复合格**：输入在 TL 侧已被乘法污染成 `(NaN,Inf)`，**不得作为本单验收判据**（`TRUTH-INF0.md` §4 第 2 条）。
- `F4`（有限大虚部 1e16 的 `atanh`）**现在是对的**，修复不得把它改坏；这条同时说明「按幅值阈值一刀切」会误伤 `atanh`。

---

## 3. 机理推导（**推定·结构推导，未位级复算**）

> 依据 `num_complex` 的公开公式形态：`asin(z) = -i·ln(i·z + sqrt(1 − z²))`、`atanh(z) = ½·ln((1+z)/(1−z))`，以及复数乘 `(a,b)×(c,d) = (ac − bd, ad + bc)`。
> **未逐行核 `num_complex` 源码、未做位级复算**（与 `TRUTH-INF0.md` §3.3 同一等级），故本节全部标**推定**；但它**逐项复现了实测输出**，可作为改动方向的依据，不可作为验收证据。

### 3.1 `B3`：`asin(complex(0,Inf))` → `(NaN, NaN)`（复现）

`z = (0, Inf)`
1. `z·z = (0·0 − Inf·Inf, 0·Inf + Inf·0) = (−Inf, NaN)` ⇒ **`0 × Inf` 在这里进 NaN**
2. `1 − z² = (Inf, NaN)`；`sqrt` ⇒ `(NaN, NaN)`
3. `i·z = (0·0 − 1·Inf, 0·Inf + 1·0) = (−Inf, NaN)`
4. 相加 ⇒ `(NaN, NaN)`；`ln` ⇒ `(NaN, NaN)`；`−i × (NaN,NaN)` ⇒ `(NaN, NaN)` ✔ 与实测一致

### 3.2 `F3`：`asin(complex(0,1e16))` → `(NaN, Inf)`，真值 `(0, 37.53…)`（复现）

`z = (0, 1e16)`
1. `z·z = (−1e32, 0)`
2. `1 − z² = 1e32`（`1` 被吸收，无有效位）；`sqrt` ⇒ `1e16`
3. `i·z = (−1e16, 0)`；相加 `(−1e16 + 1e16)` ⇒ **相消到 `(0, 0)`**
4. `ln((0,0)) = (−Inf, 0)`
5. `−i × (−Inf, 0) = (0·(−Inf) − (−1)·0, 0·0 + (−1)·(−Inf)) = (NaN − 0, 0 + Inf) = (NaN, Inf)` ✔ **与实测逐位同型**

**这条是最重要的机理结论**：`F3` 的 `re = NaN` **不是** `sqrt`/`ln` 自己产出的，而是**最后一步复数乘里的 `0 × (−Inf)`**。⇒ ①与 `B3` 的 NaN 同源（「0 分量乘 Inf」）；②**"把中间量 clamp 一下"的修补方式无效**，因为 NaN 在末端乘法里才出现；③"按 |z| 设阈值"也无效——`F3` 的根因是**相消**，不是溢出（`1e32` 远未到 f64 溢出界）。

### 3.3 `atanh` 侧的结构差异（为何 `F4` 对、`B4` 错）

- `B4`（`z = (0, Inf)`）：`1+z = (1, Inf)`、`1−z = (1, −Inf)`，商 `(1,Inf)/(1,−Inf)` 的分子分母交叉项同样含 `Inf·Inf` 与 `0·Inf` ⇒ NaN。
- `F4`（`z = (0, 1e16)`）：`1+z = (1, 1e16)`、`1−z = (1, −1e16)`，商 `= (1·1 + 1e16·1e16, …)/|1−z|²` 分母 `1 + 1e32` 有限，无相消到 0 ⇒ 得 `(0, π/2)`，与真值一致。
⇒ `atanh` 的崩点只在**精确 `±Inf`**（与 `TRUTH-INF0.md` §2.5 的实测结论一致：「`atanh` 侧只在精确 `±Inf` 崩」）。

### 3.4 MATLAB 侧可用的结构判据（真值已证 3 格，`TRUTH-INF0.md` §3.3）

- `asin(0 + y·i) = 0 + asinh(y)·i`：`F3`（`asinh(1e16)=37.534508668464682` ✔）、`F1`（`asinh(−Inf)=−Inf` ✔）、`B3`（`asinh(+Inf)=+Inf` ✔）
- `atanh(0 ± Inf·i) = 0 ± π/2·i`：`B4` / `F2` ✔
- `F5` `asin(Inf + Inf·i) = π/4 + Inf·i`：**真值已登记，推导依据未给**（`TRUTH-INF0.md` §3.4 第 4 条）⇒ 本单**不预判**其实现。

---

## 4. 改动预判（只给方向与边界，不写代码、不给伪码）

### 4.1 唯一可行的形态：调用前分流

因为 NaN 在末端产生（§3.2），**任何"结果后处理"都不可能恢复**（`(NaN, Inf)` 里的 37.53 已经丢了）。⇒ 改动点只能是 **6 个直调点的上游**：在送入 `num_complex` 之前按输入结构分类。

分类必须同时满足三个约束：①覆盖 `B3/B4/F1/F2/F3/F6` 六个 FAIL 格；②保持 `F4` 与全部有限复数格**零变化**；③`f32` 与 `f64` 两条闭包**同构**（§1.3）。

### 4.2 需要先分清的五类输入（**其中 3 类缺真值，不许猜**）

| 类 | 结构 | 是否有真值 | 本单是否能预判 |
|---|---|---|---|
| K1 | `im == 0`（复数类型但实轴值，如 `complex(2,0)`） | **无**（未测"复数类型实轴输入"与实数输入的等价性） | **不能**：需先取真值 |
| K2 | `re == 0`（纯虚轴，含 `y = ±Inf`、`y = 1e16`） | **有**（B3/B4/F1/F2/F3 五格 + §3.4 恒等式） | 能：方向明确（走 `asinh`/`atan` 恒等式，避免相消） |
| K3 | 分量含精确 `±Inf` 且非轴向（如 `(Inf, Inf)`） | **部分有**（F5/F6 两格值已登记，F5 依据未给） | **不能**：F5 依据缺失 |
| K4 | 大有限非轴向（如 `(1e16, 1e16)`） | **无** | **不能**：无真值，禁猜 |
| K5 | 其余有限复数 | 有（现有测试护栏，§5.5） | 能：明确**不动** |

⇒ 本单只允许对 **K2** 形成结论；K1/K3/K4 必须补真值后才能进入实现单（§6）。

### 4.3 明确"不许动"清单（越界即扩大影响面）

1. `zero_small` / `zero_small_f32`（`asin.rs:396-402` / `:404-411`；`atanh.rs:407-415` / `:415-423`，阈值分别 `asin.rs:32|const ZERO_EPS: f64 = 1e-12;`、`atanh.rs:29|const ZERO_EPS: f64 = 1.0e-12;`）—— 理由见 §5.4。
2. `map_complex_tensor`（`inverse_helpers.rs:402-433`）—— 它是公共映射器，改它会牵动全部复数 builtin。
3. 实数分支 `asin_real_parts(_f32)`（`asin.rs:345` / `:354`）、`atanh_real_parts(_f32)`（`atanh.rs:351` / `:372`）—— 它们已经对（§5.1）。
4. GPU 分支 `asin_gpu`（`asin.rs:220-256`）、`atanh_gpu`（`atanh.rs:222-258`）—— 不经过本单 6 点（§5.2）。
5. 有限复数路径的公式本身 —— 现有测试以 `num_complex` 为基准逐值对比（§5.5），改公式必红。

---

## 5. 影响面（逐类给证据）

### 5.1 实数输入：**零变化**（含实数 `±Inf`）

- `asin` 实数：`asin_real` `:314` → `asin_tensor_real` `:320` → `map_real_tensor_promoting(..., asin_real_parts, asin_real_parts_f32)` `:321-326`。
- `asin_real_parts` `:345-352`：`:346|if value.is_nan() || value.abs() <= 1.0` 之外走 `:349-350`，`im = -value.abs().acosh().copysign(value)` ⇒ `asin(±Inf) = (±π/2, ∓Inf)`，与 `asin.rs:331-332` 记录的 R2026a 真值一致 ⇒ **实数 `Inf` 本来就对**。
- `atanh` 实数：`:351-370`，`±Inf` 由 `:361-369` 显式特判（`:366|(-0.0, -half_pi)` / `:368|(0.0, half_pi)`）⇒ 与 `:362-363` 记录的真值一致 ⇒ **本来就对**。
- 复数化时机：`inverse_helpers.rs:485|if mapped.iter().any(|(_, imag)| *imag != 0.0)`（f64）/ `:524`（f32）⇒ 实数 `Inf` 因 `im = ∓Inf ≠ 0` 被升成复数值，**但计算已由 `*_real_parts` 完成，没有第二次经过 `num_complex`**。

### 5.2 GPU：**不经过这 6 点**

`asin_gpu`（`:220-256`）三个出口全部是 `asin_tensor_real`（`:227`、`:246`、`:255`）；`atanh_gpu`（`:222-258`）三个出口全部是 `atanh_tensor_real`（`:229`、`:248`、`:257`）。⇒ 改这 6 点不改变任何 GPU 行为；反过来说，**GPU 侧不存在同类缺陷可修**（它已经在实数路径上）。

### 5.3 复数张量（多元素）：与标量**共用同一闭包**

A-2/A-3 与 T-1/T-2 的闭包由 `map_complex_tensor` 逐元素调用（`:415` / `:418`），与标量点 A-1/T-3 是**两套代码**。⇒ 修复必须**两套都改**：只改标量点会让「`asin(complex(0,Inf))` 修好、`asin([complex(0,Inf) complex(0,-Inf)])` 没修」，形成"看着修了"的半修状态（这正是 `TRUTH-INF0.md` §4 第 1 条担心的形态）。
**多元素真值未取**（`TRUTH-INF0.md` §3.4 第 3 条）⇒ 修复后必须补一组张量格。

### 5.4 `zero_small` 是**最危险的顺手改**（禁改，单独立项）

- 现实现（`asin.rs:396-402`）：`if value.abs() < ZERO_EPS { 0.0 } else { value }`；`atanh.rs:409` 同款。
- 三个后果：①**`-0.0` 被折成 `+0.0`**（`(−0.0).abs() = 0.0 < 1e-12` ⇒ 返回 `0.0`）⇒ 若某格真值要求 `-0`，复数路径会再次错，而**当前真值打印 `0` 无法区分 ±0**（§6）；②任何**合法极小非零** `re`（如 `±1e-16`）被抹成 `+0`；`asin` 实数路径正因此显式绕开 `zero_small`（`:342-344` 的三行注释就是在说这件事）；③它是**全部复数 builtin 的公共收敛器**，改它影响面从 2 个函数扩散到所有复数调用点。
- ⇒ 本单**明确不动** `zero_small`；若确有 `±0` 符号缺口，另立单并先补 `signbit` 级真值。

### 5.5 现有测试护栏（修后必须仍绿，且能区分"只加分支"与"改了公式"）

| 测试 | 断言方式 | 对本单的意义 |
|---|---|---|
| `asin.rs:642|fn asin_complex_scalar_input()`（`:642-652`） | 与 `Complex64::new(1.0, 2.0).asin()` 逐值比 `±1e-12` | 有限复数必须仍等于 `num_complex` ⇒ 只加前置分支则绿；改公式必红 |
| `atanh.rs:664|fn atanh_complex_inputs()`（`:664-680`） | 与 `input.atanh()`（`num_complex`）逐值比 `±1e-12` | 同上 |
| `asin.rs:456|fn asin_preserves_native_single_through_complex_promotion()` | single 经复数提升后的类型保持 | f32 路径一旦改动，这条会最先报 |
| `atanh.rs:479|fn atanh_preserves_native_single_through_complex_promotion()` | 同上 | 同上 |

### 5.6 上游 `G6` 是**验收陷阱**（跨单耦合，必须写进任何验收方案）

- `B1/B2`（`asin(Inf*1i)` / `atanh(Inf*1i)`）的**输入**在 TL 侧已被乘法侧污染成 `(NaN, Inf)`（`TRUTH-INF0.md` §2.1 A1、§4 第 2 条）⇒ 乘法侧未修时这两格永远 FAIL，**与本单是否修好无关**。
- ⇒ 本单验收**只准用**「输入相同、只有函数不同」的格：`B3/B4/F1/F2/F3/F6`（+ 保持 `F4` 与 SAME 格零变化）。**不得用 `B1/B2`**。
- 同时注意相反方向：G6 的窄口径（`P7 → (0,Inf)`、`N5` 仍 `(NaN,0)`、`N7` 仍 `(NaN,NaN)`、其余 19 格零变化）**不许在本单里被悄悄放宽**；本单不碰乘法侧，两单必须各自带格、互不代偿。

---

## 6. 下一步取证需求（**先真值后实现**；本单不取）

| # | 缺什么 | 为什么必须要 | 建议口径 |
|---|---|---|---|
| 1 | **`±0` 符号真值** | 现真值打印 `0`，无法区分 `+0/-0`；而 `zero_small` 会强制 `+0`（§5.4） | 用 `1/real(x)`、`signbit` 类探针（MATLAB 侧）落件，不用 `%.17g` 单独判 |
| 2 | **K1 格**：复数类型实轴输入（`asin(complex(2,0))` vs `asin(2)`） | 决定「`im == 0` 是否可直接走实数公式」 | 两侧同格，含 `complex(Inf,0)`、`complex(-2,0)` |
| 3 | **K4 格**：大有限非轴向（`complex(1e16,1e16)`、`complex(1e8,1e8)`） | 判「相消是否只在纯虚轴发生」 | 3~5 格，含 1e8/1e16/1e150 |
| 4 | **F5 依据**：`asin(Inf+Inf·i)=π/4+Inf·i` 的推导 | 只有真值、无依据 ⇒ 无法预判实现 | 补 3 个邻近格（`(Inf,1e16)`、`(1e16,Inf)`、`(Inf,-Inf)`） |
| 5 | **f32/single 真值** | f32 是独立闭包（§1.3），且 TL 侧 single 复数走 `ComplexStorage::F32` | MATLAB `single(...)` + 单精度探针 |
| 6 | **多元素张量格** | 张量与标量是两套代码（§5.3） | 一个 `1×2` 复数张量，含 `(0,Inf)` 与 `(0,-Inf)` |

**取证环境硬约束**：MATLAB `-sd` 必须是**纯 ASCII 目录**（仓内 CJK 路径会触发静默双空 = 坑 89）；证据文件用 PowerShell 重定向写回仓内 CJK 路径（`TRUTH-INF0.md` §1.2 的既有做法）。
**TL 侧锚**：`E223E4F4`（180,822,528 B）为既有真值对照锚；r13 新锚为 `target\debug\tensorlab.exe` 180,838,400 B / `DC623D4CF064D9769260CA51EB033F1C5DB7161D95C5B01D9B807BA74B8D4DA1` / mtime 2026-12-11 09:38:05.003 —— **两者不同锚，跨锚只比文本行为、不混算三元组**。

---

## 7. 未做 / 不声明（fail-closed）

| # | 未做 | 后果 |
|---|---|---|
| N1 | **未改任何 `.rs`、未跑 cargo、未碰 `target`** | 本件无编译/运行证据，只有静态定位与既有真值引用 |
| N2 | **未位级复算 `num_complex`** | §3 的机理全部是**推定**，不得升级为"已证"；`num_complex` 内部先产 NaN 的那一项仍未逐行核 |
| N3 | **未取新真值**（f32 / K1 / K4 / F5 依据 / `±0` / 多元素） | K1/K3/K4 类输入**无结论**，不得据此写实现 |
| N4 | **未做 GPU 侧复数验证** | 依据静态分流判断「GPU 不经过 6 点」；未实跑（`E223E4F4` 上无 GPU 复数格） |
| N5 | **未量化用户可见影响面**（哪些用例/哪些 builtin 会把复数喂进 `asin`/`atanh`） | 只给了"入口可达性"，没给调用点普查 ⇒ 若 Leader 需要，另开只读普查 |

---

## 8. 落盘三元组

- 路径：`F:\软件开发\TensorLab\docs\review\2026-12-11-l2-cplx-inv-inf\LOCALIZE-INV-INF.md`（**新建**）
- bytes / sha256 / mtime / LF / CR：见交付消息中的三元组（写入后实测，本件不自报未测值）
- 时间基准：`TZ=China Standard Time (+08:00)`

---

## 9. 改判声明（2026-12-11 11:15 Leader 裁定，**以本节点之后的结论为准**）

本件 §3 的机理论断、§6 的缺口清单（N3「未取新真值」、N2「推定」）已被后续四批取证**取代**，正文保留作历史，不再作为当前结论：

| 本件原判 | 改判后 | 依据 |
|---|---|---|
| §2 表中 **K1「无真值，不能预判」** | **有真值、可预判**：`im==0` 时 R2026a 输出 = 实数路径结果、逐位相同；TL 实数路径 6/6 逐位一致 ⇒「`im==0` 前置分流到实数路径」即达标判据，**不需容差** | `truth\TRUTH-INV-INF-R1.md` §2、§5.1、§2.1 |
| N2「`num_complex` 机理全部推定」 | **已证**：`num-complex 0.4.6 lib.rs:450-454`（`asin`）、`:560-570`（`atanh`）逐行 + 代数代入 + 闭式六档全中 + 条件数量级吻合 | `TRUTH-INV-INF-R1.md` §19 |
| N3「未取新真值（f32/K1/K4/F5/±0/多元素）」 | **已补**：59 个数据点（K1 12 / f32 13 / 张量 12 / K4 22 / F5 4 / 量级扫描 12 / R7），每格 `.m`/`.out`/`.err` 三件齐全 | 同上 §24 |
| Z10（`atanh(complex(2,0))` 虚部符号）**未列** | **并入本单**：错只在复数直调路径（`lib.rs:569` 对 `1-z=-1` 取 `+iπ` 侧），属「分支切割取侧」 | 同上 §14、§19.2 |
| K4「无真值、禁猜」 | **有真值，但出本单**（另立稳定算法单）；其中 4 格是**静默错值面**（不报错不报 NaN），须单列 | 同上 §13、§18、§22、§23 |

**当前权威件**：`docs\review\2026-12-11-l2-cplx-inv-inf\HANDOFF-INV-INF.md`（分类表改判、四条修正、f32 阈值独立、不修项清单）。
**本件 §3「推定」字样一律按上表升级，但正文不改写**（保留取证轨迹）。

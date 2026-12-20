# A 修法落地件 —— `asin.rs` / `atanh.rs` 复数分量分支（`TL-L2-CPLX-INV-INF` 第一刀）

**件性质**：源码改动落盘记录（用户裁决 ① = A + C；本件只交 **A**，C 待 Leader 单独放行）。
**范围**：只改两个文件的复数入口/闭包 ——
`third_party\runmat\runmat-runtime\src\builtins\math\trigonometry\asin.rs`、
`third_party\runmat\runmat-runtime\src\builtins\math\trigonometry\atanh.rs`
（标量 `Value::Complex` 入口 + `ComplexTensor` 两个闭包；f64 与 f32 各一份）。
**未做**：未编译、未跑 `cargo`/`rustc`/`link`/`cl`；未取 `target\` 任何指纹；未动 `Cargo.toml`/`Cargo.lock`/依赖；未改测试、未改断言、未动尺子；未改别的源码文件。
**时间基准**：`TZ=China Standard Time (+08:00)`；改动时段 2026-12-20 02:33–02:35。

---

## §1 逐文件三元组（改前 / 改后；LF=0x0A 计数，CR=0x0D 计数，sha256 自算）

| 文件 | 态 | bytes | LF | CR | sha256 | mtime |
|---|---|---|---|---|---|---|
| `asin.rs` | 改前 | 29,619 | 731 | 0 | `15cc7332555e560c410096d0e6e2d04da85c175a0a63cdc7f484c02eb3419af7` | 2026-12-11 00:53:23.094 |
| `asin.rs` | **改后** | 34,305 | 838 | 0 | `2cb173c04a14044813808cf22f302615b43dcb45b7e0a980abd1d2fa684c77da` | 2026-12-20 02:34:37.333 |
| `atanh.rs` | 改前 | 35,778 | 893 | 0 | `27f3d3751f2f494c422ce3ad7ecf99b6f4208ec163ed96b0b7341c326fd3be1a` | 2026-12-11 00:53:23.094 |
| `atanh.rs` | **改后** | 38,759 | 964 | 0 | `3a4d54ea1397c56ed1f3b26170b48e0a993eedb6f9388dc4870339ddd5c77e6b` | 2026-12-20 02:34:45.851 |

改前两个 sha256 与 `L2-RELEASE-READINESS.md` §4 的 M0 态锚一致（`15cc7332…3419af7` / `27f3d375…fd3be1a`）。

---

## §2 改了什么（改后行号）

### `asin.rs`
| 行 | 内容 |
|---|---|
| `:363-383` | 真值溯源注释（引用 RUN1 §3 表 B / RUN2 §2 §3 的格名）+ `const COMPONENT_LARGE_IM: f64 = 1.0e16;` |
| `:385-424` | 新增 `fn asin_complex_components(re: f64, im: f64) -> Option<(f64, f64)>` |
| `:426-459` | 新增 `fn asin_complex_components_f32(re: f32, im: f32) -> Option<(f32, f32)>` |
| `:461-467` | `asin_complex_value`：先查分量分支，命中直接返回；未命中保持原 `Complex64::asin` + `zero_small` |
| `:469-489` | `asin_complex_tensor`：f64 / f32 两个闭包同样先查分支，未命中保持原路径 |

### `atanh.rs`
| 行 | 内容 |
|---|---|
| `:335-355` | `atanh_complex_tensor`：f64 / f32 两个闭包先查分量分支（空行 352-355） |
| `:397-415` | 真值溯源注释 + `const COMPONENT_LARGE_IM: f64 = 1.0e16;` |
| `:417-437` | 新增 `fn atanh_complex_components(re: f64, im: f64) -> Option<(f64, f64)>` |
| `:439-457` | 新增 `fn atanh_complex_components_f32(re: f32, im: f32) -> Option<(f32, f32)>` |
| `:459-465` | `atanh_complex_scalar`：先查分支，命中直接返回；未命中保持原 `Complex64::atanh` + `zero_small` |

---

## §3 关键改后行原文（带行号）

### `asin.rs`
```
385|fn asin_complex_components(re: f64, im: f64) -> Option<(f64, f64)> {
386|    if re.is_nan() || im.is_nan() {
387|        return Some((f64::NAN, f64::NAN));
388|    }
390|    if re == 0.0 && im.is_infinite() {
391|        return Some((re, im));
392|    }
393|    if re.is_infinite() {
394|        let sign = if re.is_sign_negative() { -1.0 } else { 1.0 };
395|        if im == 0.0 {
397|            return Some((sign * std::f64::consts::FRAC_PI_2, -sign * f64::INFINITY));
398|        }
399|        if im.is_infinite() {
400|            return if re.is_sign_positive() && im.is_sign_positive() {
401|                Some((std::f64::consts::FRAC_PI_4, f64::INFINITY))
402|            } else {
403|                None
404|            };
405|        }
406|        return if re.is_sign_positive() {
407|            Some((std::f64::consts::FRAC_PI_2, f64::INFINITY))
408|        } else {
409|            None
410|        };
411|    }
416|    if im.is_finite() && im.abs() >= COMPONENT_LARGE_IM {
417|        let a = (re + 1.0).hypot(im);
418|        let b = (re - 1.0).hypot(im);
419|        let u = re / (0.5 * (a + b));
420|        let v = im.signum() * (im.abs().ln() + std::f64::consts::LN_2);
421|        return Some((u, v));
422|    }
423|    None
424|}
461|fn asin_complex_value(re: f64, im: f64) -> Value {
462|    if let Some((out_re, out_im)) = asin_complex_components(re, im) {
463|        return Value::Complex(out_re, out_im);
464|    }
465|    let result = Complex64::new(re, im).asin();
466|    Value::Complex(zero_small(result.re), zero_small(result.im))
467|}
473|        |(real, imag)| match asin_complex_components(real, imag) {
474|            Some(pair) => pair,
475|            None => {
476|                let result = Complex64::new(real, imag).asin();
477|                (zero_small(result.re), zero_small(result.im))
478|            }
479|        },
```
（摘录按盘上行号逐行抄，未改字；行 389/396/412-415/425/432 的注释行省略。）

### `atanh.rs`
```
339|        |(real, imag)| match atanh_complex_components(real, imag) {
340|            Some(pair) => pair,
341|            None => {
342|                let result = Complex64::new(real, imag).atanh();
343|                (zero_small(result.re), zero_small(result.im))
344|            }
345|        },
417|fn atanh_complex_components(re: f64, im: f64) -> Option<(f64, f64)> {
418|    if re.is_nan() || im.is_nan() {
419|        return Some((f64::NAN, f64::NAN));
420|    }
421|    let half_pi = std::f64::consts::FRAC_PI_2;
422|    if re.is_infinite() {
423|        if re.is_sign_negative() {
424|            if im == 0.0 {
426|                return Some((-0.0, -half_pi));
427|            }
428|            return None;
429|        }
430|        return Some((0.0, half_pi));
431|    }
433|    if im.is_infinite() || im.abs() >= COMPONENT_LARGE_IM {
434|        return Some((0.0, half_pi.copysign(im)));
435|    }
436|    None
437|}
459|fn atanh_complex_scalar(re: f64, im: f64) -> Value {
460|    if let Some((out_re, out_im)) = atanh_complex_components(re, im) {
461|        return Value::Complex(out_re, out_im);
462|    }
463|    let result = Complex64::new(re, im).atanh();
464|    Value::Complex(zero_small(result.re), zero_small(result.im))
465|}
```

**规则摘要（两条曲线，都以「命中实测分量形态才短路，其余返回 `None` 走原 `num-complex`」为原则）**

- `asin` 分量规则（`:385-424`，f32 镜像 `:426-459`）：
  1. 有 NaN 分量 → `(NaN, NaN)`（CMP-A5c）
  2. `re == ±0` 且 `im = ±Inf` → `(re, im)`（CMP-A1c / A2c；`re` 的 `±0` 符号照搬输入）
  3. `re = ±Inf`：`im == 0` → `(sign(re)·π/2, −sign(re)·Inf)`（CMP-A4c + 实轴 `asin(+Inf)`）；`im = ±Inf` 且同为正 → `(π/4, +Inf)`（CMP-A3c）；`im` 有限非零且 `re > 0` → `(π/2, +Inf)`（CMP-A9 / A10）；其余 `None`
  4. `im` 有限且 `|im| ≥ 1e16`：`u = re / ((hypot(re+1, im) + hypot(re−1, im))/2)`（即 `asin((A−B)/2)` 的无相消写法），`v = sign(im)·(ln|im| + ln2)`（CMP-A6 / A7 / A7c / A8）
- `atanh` 分量规则（`:417-437`，f32 镜像 `:439-457`）：
  1. 有 NaN 分量 → `(NaN, NaN)`（CMP-B5c）
  2. `re = +Inf` → `(0, π/2)`（CMP-B3c / B9 / B10）；`re = −Inf` 且 `im == 0` → `(−0, −π/2)`（CMP-B4c）；`re = −Inf` 且 `im ≠ 0` → `None`（未测形态，不发明）
  3. `im = ±Inf` 或 `|im| ≥ 1e16` → `(0, sign(im)·π/2)`（CMP-B1c / B2c / B6 / B7 / B8）

---

## §4 开放点裁定：**短路值不过出口 `zero_small`**

**取向**：分量分支返回的数对**就是最终值**，直接 `return Value::Complex(out_re, out_im)`（张量闭包同理 `return pair`），**不再过** `zero_small`（`asin.rs` 旧 `:365/:374/:378`、`atanh.rs` 旧 `:393/:341/:345`）。未命中分支的 `zero_small` 调用原样保留。

**理由（落事实）**：
1. `zero_small` 的 `ZERO_EPS = 1e-12` 会把**边界真值**当噪声清掉：`CMP-A8` 的 `re = 9.9999999999999998e-17`（= `1e-16`）会被归零成 `0`，而 MATLAB 真值就是 `1e-16`；`CMP-A7` 的 `re = −0` 会被改写成 `+0`。
2. 与同文件已确立口径一致：`asin_real_parts` 已在注释里写明「实部不过 `zero_small`」（`asin.rs:342-344`）；`atanh_real_parts` 同样只对 `atanh_real_outside_domain` 的 `re` 过 `zero_small`、对 `±Inf` 分支的 `(−0, −π/2)` 不过。

**它把 `CMP-A7` 的两处差定在哪一档**：

| `CMP-A7` 分量 | 不改（过 `zero_small`） | 本次取向（不过） |
|---|---|---|
| `re`（`−0`） | 被改写成 `+0` → **仍不符** | `re` 符号照搬输入 → **保住 `−0`**，与 ML `0x80000000` 同 |
| `im`（`−37.534508668464682`） | 1 ulp 差（旧值 `…474`） | 走 `−(ln(1e16) + ln2)`。本机 .NET 同一式算得 `37.534508668464682`（逐位=ML 真值）；**若窗内 Rust `f64::ln` 与 .NET 同值 → `A7` 逐位符；若低 1 ulp（`…674`）→ `A7` 落「`re` 已保 `−0`、`im` 仍 1 ulp 差（tol 内）」这一档** |

⇒ 取向结论：**`re` 这一半靠不过 `zero_small` 拿到；`im` 那一半不靠它，靠 `ln|im| + ln2` 的取整，窗内实测才能定档（本件不预判为已修）。**

---

## §5 A 落地后对 20 格 + 20 补格的**预期**（全部「预期·未实测」，窗内以实跑复核）

| 组 | 格 | 改前 | A 之后预期 | 依据 |
|---|---|---|---|---|
| RUN1 表 B（`c` 直构） | A1c / A2c / A3c / A4c | 不符（TL `NaN,NaN`） | **预期逐位符**（`(0,±Inf)` / `(π/4,+Inf)` / `(−π/2,+Inf)`） | 分支第 2、3 条 |
| RUN1 表 B | B1c / B2c / B3c / B4c | 不符 | **预期逐位符**（`(0,±π/2)` / `(0,+π/2)` / `(−0,−π/2)`） | 分支第 2、3 条；`−0` 靠 §4 取向 |
| RUN1 表 B | A5c / B5c | 值同（`NaN`）/位模式异 | **仍值同、位模式异**（TL `0x7FF80000` vs ML `0xFFF80000`）——另立待裁，A 不碰 | 分支第 1 条只给 `f64::NAN` |
| RUN1 表 A（`Inf*1i` 原写法 10 格） | A1…A5 / B1…B5 | 输入 10/10 断于 `0·Inf` 构造 | **仍断**：输入侧不在 A 的辖域，等 **C**（`times.rs:724`） | 见 §6 |
| RUN2 表 A2 | A6 / A7 / A8 | 不符（硬失败 2 格 + 小差 1 格） | **预期逐位符**（`A7` 的 `im` 取整风险见 §4） | 分支第 4 条 |
| RUN2 表 A2 | A9 / A10 | 不符（`NaN,NaN`） | **预期逐位符**（`(π/2, +Inf)`） | 分支第 3 条 |
| RUN2 表 A2 | B6 / B7 / B8 | 已逐位符 | **保持逐位符**（新分支给同值 `(0,±π/2)` / `(0,+π/2)`） | 分支第 3 条 |
| RUN2 表 A2 | B9 / B10 | 不符 | **预期逐位符**（`(0, π/2)`） | 分支第 2 条 |
| RUN2 `c` 格 | A6c…A10c / B6c…B10c | 与表 A2 同 | **同表 A2 预期**（`A7c` 输入 `re=+0` → 输出 `+0`，与 ML 一致） | 同分支 |

**口径**：以上均为**预期**，不是实测；本件不把任何格记成「已修」。窗内实跑后按实跑结果重新计数。

---

## §6 两处需要 Leader 知道的设计取舍

1. **阈值取 `1e16`**：`COMPONENT_LARGE_IM = 1.0e16` 是**实测格量级**（CMP-A6/A7/A8、B6/B7/B8）；`|im| ∈ (≈9.5e7, 1e16)` 这段（`1 + im²` 在 f64 下已被吞，结构上同病）**本次有意不碰**，仍走 `num-complex`，行为与改前一致，等有真值再决定要不要把阈值下移。
2. **A 不管输入构造**：`Inf*1i` / `-1e16*1i` 的 `re` 断在 `times.rs:724`（`0·Inf → NaN`），属 **C**（`TL-L2-CPLX-SCALAR-SCALE-R2`），本件未动 `times.rs`；RUN1 表 A 10 格要等 C 落完才可能脱离「输入断」。
3. **未测形态不发明值**：`re = −Inf` 且 `im ≠ 0` 的 `asin`/`atanh`、`im = ±Inf` 而 `re` 非零有限的 `asin` 等一律返回 `None`，保持 `num-complex` 原行为（多数会仍给 `NaN`，与改前一致，不做无真值依据的推广）。

---

## §7 合规与未做

- 未编译、未跑 `cargo`/`rustc`/`link`/`cl`；未取 `target\` 任何指纹；未动 `Cargo.toml`/`Cargo.lock`/依赖；未动测试/断言/尺子。
- 只改了 `asin.rs`、`atanh.rs` 两个文件；新增本件一份。
- 本件自身的 bytes / LF / CR / sha256：见交付消息（写入后自算）。

# 折叠边界实测表 —— 哪些形态在进入 `multiply_complex_f64` 之前就被「实数化」

> 全部为本机**实测**：TL 用冻结锚 `tensorlab-E223E4F4.exe`（180,822,528 B / `E223E4F4154B69D2ABDE47D37308CA701D70166A78ACFAD5222F0C20B67E2396`），ML 用 `D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe`（`MATLAB_VERSION=26.1.0.3203278 (R2026a)`，`EXIT=0`，`err` 0 B）。
> 零足迹：未改任何 `.rs`、未跑构建、未占构建窗。取证时刻 2026-12-11 04:46–04:56。

## 1 件与三元组

| 文件 | BYTES | LF | CR | LONE_CR | sha256 |
|---|---|---|---|---|---|
| `fold_probe.m`（TL 探针，13 格 + 5 条类型检查） | 2,753 | 106 | 0 | 0 | `6E6363F839BA5AAB423EB1B662FECC6F72428376A932CF07061258E5DB650CEF` |
| `fold_probe.out.txt`（TL 实测，`EXIT=0`） | 375 | 19 | 0 | 0 | `AAFA51C41F43C7BD6FC74D8A4778D788FF6369F649D37260AEC034FFC0209669` |
| `fold_probe.err.txt`（仅 `[VM 69.0 ms]` 计时行） | 13 | 1 | 0 | 0 | `B7A586D849B8D4CEDE9C260515225D206A4C0297C38D53CC67FEB79B10A65531` |
| `ml_fold_probe.out.txt`（ML 实测，`EXIT=0`） | 408 | 19 | **19** | 0 | `2E700D6C21A5694F9546775E9AE8ABC25575C42EC63CF04E8DF172D5F610DE72` |
| `ml_fold_probe.err.txt`（空） | 0 | 0 | 0 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` |
| ML 执行副本 `%TEMP%\foldprobe\ml_fold_probe.m`（`-sd` 必须纯 ASCII 路径） | 2,694 | 106 | 0 | 0 | `3245A3DB01F90F678642EF71E62B239684B28EE5F813384B561F1C18F35BE26D` |

**双侧同源**：两份 `.m` 逐行相同，**仅第 1 行注释不同**（已逐行 diff 验证，106 行对齐）。ML 输出为 CRLF（19/19），TL 输出为 LF（19/0），口径并排已标明。

## 2 边界机制（代码定位，只读）

`third_party\runmat\runmat-runtime\src\builtins\math\elementwise\times.rs`（68,067 B / LF 1,686 / CR 0 / `E05AAD5FD578A058FEA29827D46EC9F324E75F631424590837E0D10593D5F51A`）：

```rust
:713 fn scalar_times_value(lhs: &Value, rhs: &Value) -> Option<Value> {
:714     if matches!(lhs, Value::Tensor(_) | Value::ComplexTensor(_))
:715         || matches!(rhs, Value::Tensor(_) | Value::ComplexTensor(_))
:716     { return None; }
:719     let left  = scalar_complex_value(lhs).or_else(|| scalar_real_value(lhs).map(|v| (v, 0.0)))?;
:720     let right = scalar_complex_value(rhs).or_else(|| scalar_real_value(rhs).map(|v| (v, 0.0)))?;
:721     let (ar, ai) = left;  let (br, bi) = right;
:723     if ai != 0.0 || bi != 0.0 {
:724         return Some(Value::Complex(ar * br - ai * bi, ar * bi + ai * br));
:725     }
:726     Some(Value::Num(ar * br))
:727 }
```

- **判据**：`:723` 的 `ai != 0.0 || bi != 0.0`。**两个虚部都恰为 ±0 时走 `:726` 的纯实数乘 `ar*br`**（结果类型直接变 `Value::Num`，虚部不再存在），**否则**走 `:724` 四项公式。
- 因此「折叠」不是构造期行为：`complex(x,0)` 仍是复数（下表 T1–T5 实测 `class=double`、`isreal=0`，且 F10/F12 反证），**是乘法的路径选择**。
- 注意 `-0.0 != 0.0` 为 `false` ⇒ **`−0` 也落在实路径一侧**（边界含 −0）。
- 范围限定：`:714-718` 只对**非 `Tensor`/`ComplexTensor` 的 1×1 标量**生效 ⇒ **多元素复数张量一律走 `:946`**，不存在此捷径。

## 3 13 格实测表（TL 与 ML 双侧）

`R 预测` = `G6-UNIFIED-RULE-DESIGN.md` §2.1 规则在该格的推演值（本文件新测格用于交叉验证 R，非事后拟合）。

| 探针 | A | B | 路径 | TL（锚实测） | ML（R2026a 实测） | TL=ML | R 预测 | R 与 ML |
|---|---|---|---|---|---|---|---|---|
| F1 | `(Inf,0)` | `(Inf,1)` | 公式 | `(Inf,NaN)` | **`(Inf,Inf)`** | 否 | `(Inf,Inf)` | 符 |
| F2 | `(Inf,1)` | `(Inf,0)` | 公式 | `(Inf,NaN)` | **`(Inf,Inf)`** | 否 | `(Inf,Inf)` | 符 |
| F3 | `(NaN,0)` | `(2,0)` | **实路径** | `(NaN,0)` | `(NaN,0)` | **是** | —（不适用） | — |
| F4 | `(2,0)` | `(NaN,0)` | **实路径** | `(NaN,0)` | `(NaN,0)` | **是** | —（不适用） | — |
| F5 | `(Inf,0)` | `(0,0)` | **实路径** | `(NaN,0)` | `(NaN,0)` | **是** | —（不适用） | — |
| F6 | `(0,0)` | `(Inf,0)` | **实路径** | `(NaN,0)` | `(NaN,0)` | **是** | —（不适用） | — |
| F7 ★内侧 | `(Inf,0)` | `(2,0)` | **实路径** | `(Inf,0)` | `(Inf,0)` | **是** | —（不适用） | — |
| F8 | `(1,0)` | `(2,0)` | **实路径** | `(2,0)` | `(2,0)` | **是** | —（不适用） | — |
| F9 | `(3,4)` | `(Inf,0)` | 公式 | `(Inf,Inf)` | `(Inf,Inf)` | 是（两模型同值，不可判别） | `(Inf,Inf)` | 符 |
| F10 | `(Inf,Inf)` | `(Inf,0)` | 公式 | `(NaN,NaN)` | **`(Inf,Inf)`** | 否 | `(Inf,Inf)` | 符 |
| F11 | `(0,1)` | `(Inf,0)` | 公式 | `(NaN,Inf)` | **`(0,Inf)`** | 否 | `(0,Inf)` | 符 |
| F12 ★外侧 | `(2,Inf)` | `(2,0)` | 公式 | `(NaN,Inf)` | **`(4,Inf)`** | 否 | `(4,Inf)` | 符 |
| F13 | `(3,0)` | `(4,0)` | **实路径** | `(12,0)` | `(12,0)` | **是** | —（不适用） | — |
| T1 | `isreal(complex(1,0))` | — | — | `0` | `0` | 是 | — | — |
| T2 | `isreal(complex(Inf,0))` | — | — | `0` | `0` | 是 | — | — |
| T3 | `isreal(complex(NaN,0))` | — | — | `0` | `0` | 是 | — | — |
| T4 | `class(complex(Inf,0))` | — | — | `double` | `double` | 是 | — | — |
| T5 | `class(complex(Inf,1))` | — | — | `double` | `double` | 是 | — | — |

**边界两端代表格（Leader 要求的「各举一格」）**：
- **内侧**（双方虚部皆 0，走实路径）：F7 `complex(Inf,0)*complex(2,0)` → TL `(Inf,0)` / ML `(Inf,0)`。若走四项公式则 im 应为 `Inf*0 + 0*2 = NaN`，实测 im=0 ⇒ **确证实路径**。
- **外侧**（存在非零虚部，走公式）：F12 `complex(2,Inf)*complex(2,0)` → TL `(NaN,Inf)`。若 `(2,0)` 在构造期被折叠成实数 2，则 im 应为 `Inf*2 = Inf` 且 re=4，实测 re=NaN ⇒ **确证未折叠、走公式**。

## 4 结论（四条）

1. **边界判据**：1×1 标量、**双方虚部均恰为 ±0** ⇒ 实数乘（`times.rs:726`，虚部被丢弃）；否则 ⇒ 四项公式（`times.rs:724` / `:946`）。构造期不存在折叠（`complex(x,0)` 保持复数形态）。
2. **N5/N8 之谜已解，且不是缺陷**：`N5 (NaN,0)*(0,0)`、`N8 (Inf,0)*(Inf,0)` 走实路径（`NaN*0=NaN`、`Inf*Inf=Inf`，虚部恒 0），与 ML **逐格相同**（F3–F8、F13 七格全部 TL=ML）。⇒ 该路径**已对齐，禁止改动**。
3. **对 G6 的双刃已被拆开**：
   - **好的一面升级为「由机制保证」**：`N5`/`N8` 根本不进 `:946`，在 `:946` 上加闸门**在构造上不可能**触碰它们（不再是推定）。
   - **风险面收窄且明确**：所谓「折叠输入」= 双方虚部皆 0 的 1×1 标量，而 G6 的 `P7` 及其同族 `P3/P5/P6/P8/P9/P12` **全部**有非零虚部 ⇒ 全在公式侧（实测依据：这 7 格的锚值逐格等于朴素公式值）。**闸门加在 `:946` 即可覆盖全部 7 个目标格。**
   - **唯一遗留**：多元素复数张量没有实路径（`:714-718` 直接 `return None`），全走 `:946`；ML 侧对张量复数×复数在 Inf/NaN 边界的行为**未测**，落地前不能假定与标量同规则。
4. **规则 `R` 在 5 个新格上再次通过**：F1/F2/F10/F11/F12 为本轮新增、此前从未测过，`R` 的推演值与 ML **逐格相等**；其中 `F11 (0,1)*(Inf,0)`、`F12 (2,Inf)*(2,0)` 是 TL 现在错的格 ⇒ 同一改动会**顺带修好**，不增加回退风险。

## 5 仍未解释、且不进本单的三格

`P1 (Inf,Inf)*(0,0)` ML `(0,NaN)`、`P4 (0,0)*(Inf,Inf)` ML `(0,NaN)`、`P10 (Inf,Inf)*(Inf,Inf)` ML `(0,Inf)`：

- 这三格的 ML `re=0` **不能**由「实路径」解释（P10 双方虚部皆 Inf，不进实路径），也不能由「0 吸收」单独解释（P1 的 `im=NaN` 在 0 吸收下应为 0）。
- ⇒ 属**另一机制**（ML 的 `×(0,0)` 特例与 `Inf−Inf` 处理），本单**不覆盖、不猜、不塞进规则**。要推进须另立单并先做参数化实测（如 `(Inf,Inf)*(1,1)`、`(Inf,Inf)*(-1,-1)` 等）。

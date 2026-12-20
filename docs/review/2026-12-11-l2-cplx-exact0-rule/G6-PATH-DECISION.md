# G6 静态路径判定表：P7 走 `:724` 还是 `:946`（结论 = **D1，走 `:724`**）

- 性质：**静态阅读结论**，未编译、未运行。最终裁决仍是「先跑 P7 一格」那条判别步。
- 行号基准：`third_party/runmat/runmat-runtime/src/builtins/math/elementwise/times.rs`，整件 68,067 B / LF 1,686 / CR 0 / `E05AAD5F…D5F51A`（**改前基线，树未动**）。
- 本文件不记自身 bytes/sha（自指无解），以外部现采为准。行尾 LF。

## 0 结论（一句话）

`P7 = complex(Inf,0)*complex(0,1)` 的两个操作数**都是标量 `Value::Complex`**，因此
`times_host:746` 调用 `scalar_times_value:713` 后**在 `:724` 内联四项式处直接返回**，
`multiply_complex_f64:946` **永远不会被调用**。
⇒ **判定 = D1。patch 变体 A（只改 `:945-951`）对 P7 是空操作。** 变体 B（`:724` + `:946` 双点）才是 P7 的必要改动。

## 1 逐行判定表

| 步骤 | 位置 | 条件表达式（原文） | 本格取值 | 走哪条 |
|---|---|---|---|---|
| 1 | `times_host:746` | `if let Some(result) = scalar_times_value(&lhs, &rhs) { return Ok(result); }` | `lhs`/`rhs` 均标量复数 | **进入 `scalar_times_value` 并返回，`:749` 的分类与 `:751`/`:946` 不执行** |
| 2 | `:714-718` | `if matches!(lhs, Value::Tensor(_) \| Value::ComplexTensor(_)) \|\| matches!(rhs, …) { return None; }` | 两者都不是 tensor 变体（见 §2 步骤 c） | 不早退，继续 |
| 3 | `:719` | `scalar_complex_value(lhs).or_else(\|\| scalar_real_value(lhs).map(\|v\| (v, 0.0)))?` | 命中 `scalar_complex_value` → `(Inf, 0.0)` | 继续 |
| 4 | `:720` | 同上（rhs） | `(0.0, 1.0)` | 继续 |
| 5 | `:723` | `if ai != 0.0 \|\| bi != 0.0` | `ai=0.0`，`bi=1.0` ⇒ **true** | 进 `:724` |
| 6 | `:724` | `return Some(Value::Complex(ar * br - ai * bi, ar * bi + ai * br));` | `Inf*0 - 0*1 = NaN`，`Inf*1 + 0*0 = Inf` ⇒ 当前返回 `(NaN, Inf)` | **返回，结束** |

`multiply_complex_f64`（`:945` 起，函数体原 `:946`）在本格**不可达**。

## 2 为什么两个操作数是标量 `Value::Complex`（证据链，全为行号）

`complex(Inf,0)` 的运行路径（`third_party/runmat/runmat-runtime/src/builtins/math/elementwise/complex.rs`）：

| 步骤 | 位置 | 依据 |
|---|---|---|
| a | `complex.rs:186 fn complex_builtin(real, rest)` → `:187-192` `rest.len()==1` 时走双参 | P7 传两个实参 |
| b | `:329 async fn binary_complex` → `:356-358 compose_complex(&real_input, &imag_input)` | 双参入口 |
| c | `:510 fn compose_complex` → `:511` 若任一为整数存储走 `:512 compose_integer_complex`，否则 `:515 compose_floating_complex` | `Inf`/`0` 是 double ⇒ **浮动路径** |
| d | `:518 compose_floating_complex` → `:550 ComplexTensor::from_complex_storage(storage, shape)` → `:552 Ok(complex_tensor_into_value(ct))` | 产出 **1×1 F64** ComplexTensor |
| e | **`builtins/common/random_args.rs:250-262 fn complex_tensor_into_value`**：`if tensor.len() == 1 && tensor.numeric_dtype() == NumericDType::F64 { … Value::Complex(re, im) } else { Value::ComplexTensor(tensor) }` | **1×1 F64 被折叠成 `Value::Complex`** ⇒ 这就是 §1 步骤 2 判「不是 tensor 变体」的根据 |

`complex(0,1)` 同理 ⇒ `Value::Complex(0.0, 1.0)`。

## 3 什么时候会变成 D2（走 `:946`）

| 输入形态 | 结果变体 | 路径 |
|---|---|---|
| 两个 double 标量 `complex(a,b) * complex(c,d)`（**P7/P8/P12 等本批格**） | `Value::Complex` | **D1 → `:724`** |
| 任一操作数是 **single**（F32）1×1 | `Value::ComplexTensor`（`random_args.rs:251` 的 dtype 判据不满足） | D2 → `:714-718` return None → `:749` → `:751` → `:946` |
| 任一操作数是 ≥2 元素张量 | `Value::ComplexTensor` | D2 → `:946` |
| 实×实标量（`bi==ai==0`） | — | `:726 Some(Value::Num(ar*br))`（**N5/N8 依赖这一行**） |

所以「只要改 `:946` 就能修 P7」是错的；`:946` 只覆盖张量/single 路径。

## 4 对两个 patch 变体的影响

| 变体 | 改点 | 能修 P7 吗 | 备注 |
|---|---|---|---|
| A（已备 `patch\times-946-R.diff`，5,320 B / `67DE2DE6…`，`NOT APPLIED`） | 只改 `:945-951` 两函数体 | **否**（P7 走 `:724`） | 只对「张量 × 复数」与 single 路径有效 |
| B（待备） | `:724` 内联四项式 + `:946` 双点 | **是** | 两处必须同规则，否则标量与张量行为分叉 |

红线衔接：改 `:724` **落在**旧判据「`:713-727` 623 B 整段不变」之内，所以旧判据与「修 P7」直接冲突；收窄后的判据是
**`:726` 单行逐字节不变**（基线已采：`times_726_pre.txt` 30 B / `405DE9E8…98EB`，文本 `    Some(Value::Num(ar * br))`）
加上 N5/N8/F3–F8/F13 行为不变。自证脚本：`_times726_gate.ps1`（`-Capture` 采基线 / 默认比对，输出 `BYTE_IDENTICAL_TO_PRE` 与 `GATE_VERDICT`）。

## 5 未实测项（不许升格）

- 本判定**全部来自静态阅读**：`complex_tensor_into_value` 的 1×1 F64 折叠是代码明文，但「运行期 P7 真的走到 `:724`」仍需判别步（先跑 P7 一格：当前期望 `(NaN, Inf)`；若实测不是 `(NaN,Inf)`，说明这条链上还有我没读到的一层，判定表作废重来）。
- 变体 B 尚未落盘成 diff（`NOT APPLIED`），`git apply --check` 也尚未跑。

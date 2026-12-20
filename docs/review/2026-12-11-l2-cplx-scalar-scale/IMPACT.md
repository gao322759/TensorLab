# TL-L2-CPLX-SCALAR-SCALE — 影响面枚举（只读，开窗前）

> **本文件是只读影响面枚举。未改任何实现 / 用例 / 尺子，未进构建窗口，未动 `target`。**
> 取证时刻：2026-12-11 02:18–02:24（+08:00）
> 依据：`TRUTH-INF0.md`（`docs\review\2026-12-09-l2-elfun-inv-inf\truth-inf0\`，17,882 B / `DCE707BF…6BFEB0`）已证真值 + 本轮代码复核。
> 代码件：`third_party\runmat\runmat-runtime\src\builtins\math\elementwise\times.rs`

---

## 0 一条自纠（推翻 INF0 §3.2 的行号主因）

`TRUTH-INF0.md` §3.2 把 `real_to_complex:517` 写成「实标量被升级成复数」的主因 —— **错**。
- `2*complex(0,Inf)` 两个操作数都是标量，`times_host:746` 在 `scalar_times_value` 处就返回了，**根本到不了 `:814/:829/:838/:946`**。
- `real_to_complex:517` 只被 `apply_like_template:370-372`（`'like'` 原型转换）调用，属于另一条路。

**真缺陷点 = `scalar_times_value:713-727`**：
```
:719  let left  = scalar_complex_value(lhs).or_else(|| scalar_real_value(lhs).map(|v| (v, 0.0)))?;
:720  let right = scalar_complex_value(rhs).or_else(|| scalar_real_value(rhs).map(|v| (v, 0.0)))?;
:723  if ai != 0.0 || bi != 0.0 {
:724      return Some(Value::Complex(ar * br - ai * bi, ar * bi + ai * br));   // 交叉项 0*Inf → NaN
```
`2*(0,Inf)`：`ar=2, ai=0, br=0, bi=Inf` → `re = 2*0 − 0*Inf = 0 − NaN = NaN`，`im = 2*Inf + 0*0 = Inf` ⇒ **与实测 `(NaN, Inf)` 逐位一致**（`inf0_tl_probe2.out.txt` G2）。

---

## 1 路径矩阵：谁产 NaN、谁不产（全部按代码坐实）

| 操作数组合 | 实际走哪 | 是否产 NaN | 依据 |
|---|---|---|---|
| **实标量 × 复标量**（`Num/Bool/1×1 Tensor/1×1 Logical/1×1 Char` × `Complex`） | `times_host:746` → `scalar_times_value:713-727`（`:719-720` 提升 → `:724` 全公式） | **是（缺陷点）** | 代码 + G2 实测 |
| **复标量 × 复标量** | 同上 `:723-724`（两侧都是 complex） | **是**（`0*Inf` 交叉项） | 代码 + A5/A6/G3 实测 |
| **实标量 × 复张量** / **复张量 × 实标量** | `:753/:752` → `times_real_complex:867` / `times_complex_real:854` → `multiply_complex_real_storage:880`，逐分量 `(value.0*scalar, value.1*scalar)` | **否** | 代码（`:910/:933` 等臂） |
| **复张量 × 复张量** | `:751` → `times_complex_complex:807` → `:814/:821/:829/:838` → `multiply_complex_f64:945` | **是**（同 `0*Inf`） | 代码 |
| 实 × 实 | `:726` `Num(ar*br)` 或 `times_real_real:757` | 否 | 代码 |
| GPU 任一侧 | `times_builtin:294-296` → `times_gpu_pair:568` / `times_gpu_host_left:661` / `times_gpu_host_right:675` → 都回 `times_host:632/:672/:686` | **最终同源** | 代码 |
| `mtimes` 标量/退化情形 | `mtimes.rs:359` → `times_host(lhs, rhs)` | **最终同源** | 代码 + `path_tl_probe` D4 实测（`Inf * 1i` 与 `Inf .* 1i` 同值） |

**结论**：「实标量 × 复张量」这条**本来就是逐分量的，是对的**；坏的只有**标量路径**（`scalar_times_value`）和**复×复**（`:724` 与 `:946`）。

---

## 2 修法两档（范围要 Leader 裁，不能我自定）

### 档 1（最小，对齐本单 letter）：只把「实标量 × 复标量」改为逐分量缩放
- 判据：一侧是实（`ai==0` 且该侧来自实值），另一侧是复（`bi!=0`）⇒ 输出 `(ar*br, ar*bi)`（或对称的 `(br*ar, br*ai)`），不进 `:724` 全公式。
- 修好：**A1 `Inf*1i`、A2 `-Inf*1i`、A4 `Inf+Inf*1i`、G2 `2*complex(0,Inf)`、G4 `1i*Inf`**（5 格）。
- 修不好：**A5 `(Inf*1i)*1i`、A6 `NaN*1i`、G3 `(0,Inf)*(0,1)`、G6 `(Inf,0)*(0,1)`** —— 这四格的输入在修好档 1 之后**两侧都是 `Complex`**，仍走 `:724`/`:946` 全公式，`0*Inf` 照样 NaN（A6 复算：`(NaN,0)*(0,1)` → `re = NaN*0 − 0*1 = NaN`）。
- 风险：小。只动标量分支，不动 `:814/:829/:838/:946` 公共内核 ⇒ 张量/加速路径零影响。

### 档 2（完整，连「复×复」一起）：额外引入「系数为精确 0 的乘积项按 0 计」
- 即 `:724` 与 `:946/:950` 里，`a*b` 若 `a` 或 `b` 是**精确 `0.0`** 则该项计 `0`（含 `0*Inf`、`0*NaN`）。
- 修好：档 1 的 5 格 + A5 + A6 + G3 + G6（共 9 格）。
- **支撑强度**：现有 8 格 ML 实测（A1 A2 A5 A6 G1 G2 G3 G6）全部能被这一条**逐格**解释 —— 但只有 8 格，仍标 **推定**，未到已证。要坐实需再补 `(Inf,Inf)*(0,0)`、`(NaN,0)*(Inf,Inf)`、`(Inf,0)*(0,Inf)` 这类格（读、不开窗，可随时补）。
- 风险：动到复×复公共公式 ⇒ 需要「原 SAME 9 格逐位不变」实测护航，且 F32 路径一起动。

> 我的建议（供裁，不自决）：**分两步走**——先落档 1（范围小、能立刻把 5 格转对、给回归留观察期），G6/A5/A6/G3 另立「复×复零系数规则」单，等 ML 扩测把推定推到已证再动公共公式。

---

## 3 回归护栏清单（改后必须逐格验，一格不许退）

按 `TRUTH-INF0.md` §2 的 28 格：
- **原 SAME 9 格必须逐位不变**：A3 `Inf*0`、A7 `complex(0,Inf)`、C1 `1/(-0)`、C2 `1/(0)`、C3 `Inf+0`、C4 `Inf-Inf`、C5 `0*Inf`、F4 `atanh(complex(0,1e16))`、G1 `complex(0,Inf)*complex(1,1)`。
- **r10 已对齐的 15 格**（`AFTER-R10.md` 修复 15 格）一格不得回退。
- **原「逐位不变 19 格」**（`AFTER-R10.md`）不变。
- 特别注意：`0*Inf = NaN`（C5）**必须保持 NaN** —— 档 2 的「零系数项按 0」只许作用在**复数乘法**里，绝不能顺手改到实数乘法（`:726`、`times_real_real`）。

## 4 本单验收四格的现状（改前，已在仓）

| 格 | ML | TL 改前 | 证据 |
|---|---|---|---|
| `2*complex(0,Inf)` | `(0, Inf)` | `(NaN, Inf)` | `inf0_probe2.out.txt` / `inf0_tl_probe2.out.txt` G2 |
| `-1*complex(0,Inf)` | 未测 | 未测 | 需补 |
| `0*complex(0,Inf)` | 未测 | 未测 | 需补 |
| `complex(0,Inf)*2` | 未测 | 未测 | 需补 |

⇒ 验收要的四格里 **3 格改前值还没采**。这属于「不开窗也能做」的读侧工作：在 `E223E4F4` 锚上跑一个四格探针即可（同 `inf0_*` 口径，落仓 `truth-inf0\` 或新单元目录）。**等 Leader 放行我就采**。

## 5 需要 Leader 批的两件事

1. **修法范围**：档 1 / 档 2 / 先档 1 后档 2（我建议第三）。
2. **构建窗口**：改后实跑必须有一次 `cargo build -p tl-cli`（加窗口前我会先冻结 `third_party\runmat` 全树 `*.rs` sha 清单，把 `CHANGED=N` 变成可证 —— 这是上一窗口遗留的零成本改进）。

## 6 没覆盖 / 不可判

- **F32 路径**：本单验的四格全是 double；F32 的 `multiply_complex_f32:950` 与档 2 相关，但**没有 F32 真值**（ML 侧未测 single 复数），未覆盖。
- **复张量 × 复张量**：无 ML 真值格（只有标量格），未覆盖。
- **GPU 路径**：本机 `E223E4F4` 的 GPU 分支是否真跑过未确认（无 GPU 用例），不可判。
- **`times(...,'like',proto)` 路径**：走 `real_to_complex:514-517`，与被测格不同路，未验证是否另有 NaN 面。

# LOCALIZE-CMP-R1 — 比较结果的 class ＋ logical 基 `~=` 报错：只读定位

**合并范围**：`TL-L2-CMP-RESULT-NOT-LOGICAL`（结果类型错 + 段 A 定位）＋ `TL-L2-CMP-LOGICAL-NEQ-ERRORS`（logical 基 `~=` 报错 + Debug 串泄漏）。
**性质**：只读定位。**未跑 `tensorlab.exe`、未跑 MATLAB、未改任何 `.rs`、未认领新单、未取 `target` 指纹**（窗内明令禁止）。
**时间基准**：`TZ=China Standard Time (+08:00)`，采集完成于 2026-12-11 11:2x。
**源码锚**：`third_party\runmat\` 工作区当前内容（逐文件 bytes/LF/sha256 见 §10）。

---

## §0 结论摘要

1. **唯一分叉闸门**：`runmat-vm\src\ops\comparison.rs:10-12` 的 `rel_binary_use_builtin`。两端都是 `Value::Num` / `Value::Int` ⇒ 走 VM 内联标量路径，产出 `Value::Num`（class = double）；只要有一端不是，就 `call_builtin` 落到 `builtins\logical\rel\*`，产出 `LogicalArray`（class = logical）。
2. `==` / `~=` 的**张量与标量分支全部由 VM 内联自建 `Value::Tensor<f64>`**（不走 builtin），因此恒为 double，与操作数是否 1×1 无关 ⇒ 矩阵里 `==` 10 格、`~=` 10 格全错。
3. 关系 `< <= > >=` **只有 1×1（两端 Num/Int）走内联 `Value::Num`**，n×1 与 3×3 走 builtin ⇒ 8 格错、其余正确。**同一运算符两种结局，根因就是这一个布尔闸门**（段 A 问题的答案）。
4. logical 基 `~=` 5/5 报错的原因：`not_equal()` 里**没有一条 logical 分支**（`equal()` 有 7 条），`(LogicalArray, LogicalArray)` 落进 `_` 兜底 → `(&a).try_into::<f64>()` → `runmat-value\src\array\conversion.rs:94` 的 `format!("cannot convert {v:?} to f64")`。
5. 观察到的「2 处 Rust Debug 串」＝**同一格式化点 `conversion.rs:94` 的两个调用点** `comparison.rs:880` / `:881`（左/右操作数各一），**不是两个源头**；「3 处笼统 `RunMat:error`」是同一个 String 型错误在 identifier 为空时的落地 id（`runtime_error.rs:46-54`）。⇒ 整改点唯一。
6. VM 侧**不需要重写比较逻辑**：builtin `ne` 已经支持 LogicalArray（`ne.rs:490`），修法是把 `not_equal()` 的 fallback 改成与 `relation()` 同构的 builtin 分流。

---

## §1 `==` 的返回类型生成点

全部在 `runmat-vm\src\ops\comparison.rs` 的 `pub async fn equal`（`:486`）。

| 触发条件 | 位置 | 现状原文 | 产出 class |
|---|---|---|---|
| **标量/兜底（`1==1` 走这里）** | `:718` | `stack.push(Value::Num(if equal { 1.0 } else { 0.0 }));` | **double ✗** |
| Tensor × Tensor | `:642`-`:644` | `stack.push(Value::Tensor(` / `runmat_value::Tensor::new(out, ta.shape.clone()).map_err(\|e\| format!("eq: {e}"))?,` | **double ✗** |
| Tensor × (Num\|Int)（`[1 2 3]==2` 走这里） | `:656`-`:658` | `stack.push(Value::Tensor(` / `runmat_value::Tensor::new(out, t.shape.clone()).map_err(\|e\| format!("eq: {e}"))?,` | **double ✗** |
| (Num\|Int) × Tensor | `:670`-`:672` | 同上形态 | **double ✗** |
| Object 方法失败后的兜底 | `:574` / `:588` | `stack.push(Value::Num(if aa == bb { 1.0 } else { 0.0 }))` | **double ✗** |
| StringArray 系列 | `:685` / `:694` / `:703` | `stack.push(Value::Tensor(runmat_value::Tensor::new(out, sa.shape.clone())...` | **double ✗** |
| String × String | `:708` | `stack.push(Value::Num(if a_s == b_s { 1.0 } else { 0.0 }))` | double（MATLAB 亦为 logical，同病） |
| **logical 分支（唯一正确路径）** | `:505`-`:515` | `let push_logical =` … 1×1：`:508` `stack.push(Value::Bool(data[0] != 0));`；非标量：`:513` `stack.push(Value::LogicalArray(logical));` | **logical ✔** |
| logical × logical | `:602`-`:613` | `push_logical(out, la.shape.clone(), stack)?;` | logical ✔ |
| logical × Num/Int/Bool（双向） | `:615`-`:624` | `logical_eq_scalar` / `logical_eq_int_scalar` | logical ✔ |
| logical × Tensor（双向） | `:625`-`:626` | `logical_eq_tensor(la, tb, stack)?` | logical ✔ |
| 整数复数张量（7 条） | `:193` / `:211` / `:229` / `:255` / `:281` / `:295` / `:309` | `return Ok(Some(Value::Tensor(` | double ✗（见 §8） |

---

## §2 `~=` 的返回类型生成点

全部在 `runmat-vm\src\ops\comparison.rs` 的 `pub async fn not_equal`（`:724`）。

| 触发条件 | 位置 | 现状原文 | 产出 class |
|---|---|---|---|
| **标量/兜底（`1~=1`、以及所有 logical 操作数）** | `:884` | `stack.push(Value::Num(if !equal { 1.0 } else { 0.0 }));` | **double ✗** |
| Object 方法失败后的兜底 | `:761` / `:784` | `stack.push(Value::Num(if aa != bb { 1.0 } else { 0.0 }));` | double ✗ |
| Tensor × Tensor | `:808`-`:810` | `stack.push(Value::Tensor(runmat_value::Tensor::new(out, ta.shape.clone())...` | double ✗ |
| Tensor × (Num\|Int) | `:822`-`:824` | 同上形态 | double ✗ |
| (Num\|Int) × Tensor | `:836`-`:838` | 同上形态 | double ✗ |
| StringArray 系列 | `:851` / `:860` / `:869` | 同上形态 | double ✗ |
| String × String | `:874` | `stack.push(Value::Num(if a_s != b_s { 1.0 } else { 0.0 }))` | double ✗ |

**`not_equal()` 与 `equal()` 的结构差异（本单根因）**：`equal()` 有 `:593`-`:626` 一整段 logical/HandleObject/Symbolic 分支；`not_equal()` 只有 `:790`-`:792` 的 `HandleObject` 一条，**LogicalArray 与 Bool 完全没有分支** ⇒ 直接落 `:876`-`:885` 的 `_` 兜底。

---

## §3 `< <= > >=` 的返回类型生成点

| 运算符 | 分发（`runmat-vm\src\interpreter\dispatch\arithmetic.rs`） | 生成点 | 现状原文 |
|---|---|---|---|
| `<` | `:273`-`:284` `Instr::Less` → `relation(stack, "lt", "gt", \|aa, bb\| aa < bb, …)` | `comparison.rs:379`（主）/ `:350`、`:366`（Object 兜底） | `Value::Num(if scalar_relation(&a, &b, predicate)? {` |
| `>` | `:285`-`:296` `Instr::Greater` → `relation(stack, "gt", "lt", \|aa, bb\| aa > bb, …)` | 同上 `:379` / `:350` / `:366` | 同上 |
| `<=` | `:256`-`:272` `Instr::LessEqual` → `relation_inverted(… name: "le", inverse_name: "gt", right_name: "ge", right_inverse_name: "lt" …)` | `comparison.rs:474`（主）/ `:426`、`:459`（兜底）/ `:415`、`:448`（方法结果取反） | `Value::Num(if scalar_relation(&a, &b, spec.predicate)? {` |
| `>=` | `:297`-`:313` `Instr::GreaterEqual` → `relation_inverted(… name: "ge", inverse_name: "lt", right_name: "le", right_inverse_name: "gt" …)` | 同上 `:474` / `:426` / `:459` | 同上 |

非 1×1 的走 builtin：`comparison.rs:376`-`:378`（relation）与 `:471`-`:473`（relation_inverted）都是

```
if rel_binary_use_builtin(&a, &b) {
    call_builtin(name, a.clone(), b.clone()).await?
```

`==` / `~=` 的分发同样在 `arithmetic.rs`：`:314`-`:323` `Instr::Equal` → `comparison_ops::equal(...)`；`:324`-`:333` `Instr::NotEqual` → `comparison_ops::not_equal(...)`；两处的 `call_builtin` 闭包都是 `runmat_runtime::call_builtin_async(name, &[a, b])`（`eq` / `ne` 均已正确接线）。

---

## §4 段 A 必答：为什么 1×1 与 n×1 走了不同构造路径

`runmat-vm\src\ops\comparison.rs:10`-`:12` 原文：

```
fn rel_binary_use_builtin(a: &Value, b: &Value) -> bool {
    !matches!(a, Value::Num(_) | Value::Int(_)) || !matches!(b, Value::Num(_) | Value::Int(_))
}
```

判据真值表（对 `==`/`~=` 之外的四个关系运算符成立）：

| 左 / 右 | `rel_binary_use_builtin` | 走哪条 | class |
|---|---|---|---|
| Num / Num（`x=7; x<3`） | false | VM 内联 `scalar_relation` → `Value::Num` | double ✗ |
| Tensor / Num（`[1 2 3]>1`） | true | `call_builtin("gt")` → `builtins\logical\rel\gt.rs` | logical ✔ |
| Tensor / Tensor（3×3） | true | 同上 | logical ✔ |

**一句话**：class 不是运算符决定的，是 `rel_binary_use_builtin` 决定的；只有「两端都是 Num/Int」才会掉进内联分支。`x=7; x<3` 恰好两端都是 `Value::Num`，`[1 2 3]>1` 有一端是 `Value::Tensor`。

**为什么 `==`/`~=` 没有 1×1 vs n×1 的区别**：它们的内联分支（§1/§2）**对所有形态都自建 double**，张量路径也在 VM 内联（不像关系运算符那样交给 builtin），所以 5 种形态一起错。

**已正确的 110 格为什么正确**（对照，用于改动预判）：
- `& | xor ~`：`arithmetic.rs:334`-`:355` 直接 `call_builtin("not"/"and"/"or"/...)` → `builtins\logical\ops.rs`，规范化为 logical（`ops.rs:205`-`:208` 明确把 Bool/LogicalArray 原样返回）。
- 关系运算符的 n×1 / 3×3：同上，走 builtin。
- logical 基 `==` 5 格：走 §1 的 `push_logical`，1×1 出 `Value::Bool`、其余出 `LogicalArray`；`class` 判定在 `builtins\introspection\class.rs:123` `Value::Bool(_) | Value::LogicalArray(_) => "logical".to_string(),` ⇒ 两者都报 logical ✔。
- `true` / `islogical(...)`：不经过比较路径。

**层归属**：主因在 `runmat-vm`（VM 层，runtime 域）；本件按边界只出定位，不改 `.rs`。

---

## §5 logical 基 `~=` 的报错点（5/5）

### 5.1 报错点原文

`runmat-vm\src\ops\comparison.rs:876`-`:885`：

```
        _ => {
            let equal = if let Some(ordering) = scalar_order(&a, &b) {
                ordering == std::cmp::Ordering::Equal
            } else {
                let aa: f64 = (&a).try_into()?;
                let bb: f64 = (&b).try_into()?;
                aa == bb
            };
            stack.push(Value::Num(if !equal { 1.0 } else { 0.0 }));
        }
```

- `scalar_order`（`runmat-vm\src\ops\integer_comparison.rs:9`-`:18`）只认 `Int`/`Num` 四种组合，其余一律 `None` ⇒ Bool / LogicalArray **必然**落到 `try_into::<f64>`。
- `try_into` 的实现是 `runmat-value\src\array\conversion.rs:88`-`:97` 的 `impl TryFrom<&Value> for f64`，只匹配 `Num` / `Int`，其余走 `:94`。

### 5.2 对照：为什么 `==` 对而 `~=` 错

`equal()` 里 `:602`-`:626` 覆盖了 `logical×logical`、`logical×Num`、`logical×Int`、`logical×Bool`、`Num×logical`、`Int×logical`、`Bool×logical`、`logical×Tensor`、`Tensor×logical` 共 9 个 arm；`not_equal()` **一个都没有**。⇒ 同一运算符族「一个对一个错」不是 logical 基不支持比较，是 `not_equal()` 漏了分支。

### 5.3 修法可行性的静态证据（不需新增比较逻辑）

builtin `ne` 已经能吃 LogicalArray：`builtins\logical\rel\ne.rs:490`-`:492`

```
            Value::LogicalArray(array) => {
                Ok(NeOperand::Numeric(NumericBuffer::from_logical(array)))
            }
```

且 `ne_builtin`（`ne.rs:154`-`:165`）唯一可能拒绝非 GPU 输入的地方是 `select_comparison_output_source`（`builtins\logical\rel\integer_comparison.rs:70`-`:82`），该函数只挑 `GpuTensor`、其余返回 `Ok(None)` ⇒ LogicalArray 不会被它挡。

⇒ **修法**：把 `not_equal()` 的 `_` 兜底改成与 `relation()` `:376`-`:378` 同构——先 `if rel_binary_use_builtin(&a, &b) { … call_builtin("ne", …) }`，只剩 Num/Int 时再走 `scalar_relation` 式内联。`equal()` 同步加闸门以保持对称（否则 Cell/Struct 等仍走 `try_into`）。**这条同时消掉 Debug 串泄漏**（错误源被绕过，不是改文案）。

---

## §6 Rust Debug 串泄漏：确切位置

### 6.1 格式化点（唯一）

`runmat-value\src\array\conversion.rs:94`：

```
            _ => Err(format!("cannot convert {v:?} to f64")),
```

`{v:?}` 打的是 `Value` 的 derive Debug，而 `LogicalArray` 自身是 derive Debug（`runmat-value\src\array\logical.rs:1`-`:5`：`#[derive(Debug, Clone, PartialEq)]` / `pub struct LogicalArray {` / `pub data: Vec<u8>,` / `pub shape: Vec<usize>,`）⇒ 打印形态固定为 `LogicalArray(LogicalArray { data: […], shape: […] })`，与观测到的前缀逐字符一致。

### 6.2 「2 处」＝ 两个调用点，不是两个源头

- `runmat-vm\src\ops\comparison.rs:880`（转换左操作数）
- `runmat-vm\src\ops\comparison.rs:881`（转换右操作数）

同一 `not_equal()` `_` 分支内，先左后右；左不是 f64 就在 `:880` 抛、左是 f64 而右不是就在 `:881` 抛。5 个 logical `~=` 格共用这两个点。

### 6.3 全串长度（可算，非实测运行）

按上面的 Debug 形态拼出完整消息（`cannot convert ` 15 + Debug + ` to f64` 7）：

| 操作数形态 | 完整消息字符数 |
|---|---|
| 1×1 logical（data `[1]`, shape `[1, 1]`） | 77 |
| 1×3 logical（data `[1, 0, 1]`, shape `[1, 3]`） | 83 |
| 3×1 logical（data 3 项, shape `[3, 1]`） | 83 |
| 3×3 logical（data 9 项, shape `[3, 3]`） | 101 |

1×3 的完整原文（逐字符）：

```
cannot convert LogicalArray(LogicalArray { data: [1, 0, 1], shape: [1, 3] }) to f64
```

**关于「被截断」**：`…` / `...` 这类省略号在 RunMat 源码里**不存在于该路径**（`conversion.rs:94` 是整串 format，无长度上限截断）。⇒ 观测到的截断发生在**采集/展示端**（toolbox-lead 的打印或 REPL 呈现），不是引擎侧。**截断字节位置只能实测得到，本窗禁跑 exe ⇒ 未给**（见 §9）。

### 6.4 「笼统 `RunMat:error`」的来源链（同一错误的两面）

- `try_into::<f64>` 返回 `Err(String)`，经 `?` 走 `impl From<String> for RuntimeError`（`runmat-async\src\runtime_error.rs:179`-`:183`：`fn from(value: String) -> Self { RuntimeError::new(value) }`）——**不带 identifier**。
- 落地成异常时走 `exception_identifier("")`（`runmat-runtime\src\runtime_error.rs:46`-`:54`）：`if identifier.trim().is_empty() { … format!("{namespace}:error") }` ⇒ **`RunMat:error`**。

⇒ 「2 处 Debug 串」与「3 处笼统 `RunMat:error`」**不是两个缺陷、也不是两个泄漏点**，是同一个 String 错误在「显示消息」与「显示 id」两个面上的表现差异。判定它是同一源头的最小证据就是 §6.3 的完整串（下次窗口用 1 条单格实测核前缀即可闭合）。

### 6.5 同族其它 `{…:?}` 泄漏点（本单不可达，供 platform 台账）

| 位置 | 原文片段 | 本单是否可达 |
|---|---|---|
| `runmat-value\src\array\conversion.rs:83` | `_ => Err(format!("cannot convert {v:?} to i32")),` | 否（比较路径不转 i32） |
| `runmat-value\src\array\conversion.rs:106` | `_ => Err(format!("cannot convert {v:?} to bool")),` | 否 |
| `runmat-value\src\array\conversion.rs:134` / `:144` / `:161` | `to String` / `to Tensor` / `to Vec<Value>` 同形态 | 否 |
| `runmat-runtime\src\condition.rs:36` | `other => Err(invalid_condition(label, format!("{other:?}"))),` | 否（LogicalArray 在 `:17`-`:21` 已处理） |
| `runmat-runtime\src\lib.rs:478` | `other => Err(format!("cannot convert to string array: {other:?}")),` | 否 |
| `runmat-vm\src\ops\arrays.rs:193` | `"cannot convert {value:?} to symbolic scalar"` | 否 |

---

## §7 实现改动预判：改结果构造层能否修好 28 格且不碰 110 格

**结论：能。** 三组改动互不重叠，且都不触碰已正确的分支。

| # | 改动点 | 修的格 | 风险 / 注意 |
|---|---|---|---|
| A | `equal()` 的 `:642` / `:656` / `:670` 三处 `Value::Tensor<f64>` 改为 `LogicalArray::new(u8 向量, shape)`；`:718` 兜底与 `:574` / `:588` 改 `Value::Bool` | `==` 10 格 | `:718` 是通用兜底，也接 Cell/CharArray 等非数值类型；改 Bool 只影响「转换成功」分支，失败仍应报错（MATLAB 对 Cell 用 `==` 有专有语义）⇒ 建议把 `_` 兜底的错误分支也交给 builtin `eq`（见 A′） |
| A′ | `equal()` / `not_equal()` 的 `_` 兜底前置 `if rel_binary_use_builtin(&a, &b) { call_builtin(...) }`（与 `relation` `:376`-`:378` 同构） | `==`/`~=` 各 10 格 **＋** logical 基 `~=` 5 格报错 | 这是**一个改动同时解两张单**；`arithmetic.rs:318` / `:328` 已把 `call_builtin` 传进来，无需改签名 |
| B | `relation()` `:379` 与 `relation_inverted()` `:474` 的 `Value::Num` 改 `Value::Bool` | 1×1 关系 8 格 | 只影响「两端都是 Num/Int」的内联分支；`Value::Bool` 的 class 由 `class.rs:123` 判为 logical ✔；`class` 之外的 `islogical`/索引行为需随验收格核（MATLAB 一致，应为 logical） |

**不碰的 110 格**（逐条说明为什么不受影响）：

- `& | xor ~`：走 `call_builtin`，与 A/A′/B 无交集。
- 关系 n×1 / 3×3：`rel_binary_use_builtin` 为 true，走 builtin，不进 `:379` / `:474`。
- logical 基 `==` 5 格：`push_logical` 分支在 `_` 兜底之前命中（`:602`-`:626`），A′ 的闸门加在 `_` 里，不改变这些 arm 的落点。
- 关系 1×1 的 8 格是**要修**的格，不是 110 的一部分。

**取舍（若不做 A′）**：只改 A+B（改成 `Value::Bool` / `LogicalArray`）能修 20+8=28 格，但 logical 基 `~=` 5 格仍报错、Debug 串仍在；反之只做 A′ 能消掉 5 格报错并使 `==`/`~=` 的异类输入走 builtin，但**张量形态仍可能出 double**（builtin `eq`/`ne` 有 `restore_explicit_comparison_result`，非 GPU 时原样返回 `logical_result`，所以 A′ 单独做其实也能修 20 格——需在实现窗口用一格实测确认 `ne` builtin 对 double 张量入参返回 LogicalArray，而非 double）。⇒ **建议 A′ 为主、A 为兜底**，B 独立。

**必须单列的旁支**（不在 144 格矩阵内，不得混算验收）：
1. `typed_complex_integer_comparison` 的 7 处 `Value::Tensor`（`:193` / `:211` / `:229` / `:255` / `:281` / `:295` / `:309`）——整数复数张量比较同病。
2. `equal()` 的 StringArray 3 处（`:685` / `:694` / `:703`）与 `not_equal()` 的 3 处（`:851` / `:860` / `:869`）——`["a","b"]=="a"` 在 MATLAB 是 logical。
3. `equal()` `:708` / `not_equal()` `:874` 的 String×String 标量。

---

## §8 三条禁令的遵守与段 B 的处置

- **未跑 exe**：本件所有 class 结论来自源码路径 + 既有 144 格矩阵（toolbox-lead，`WIRING2-LOC-R4.md`），没有新增运行证据。
- **未跑 MATLAB**：本次不需要真值（真值已有 144 格矩阵）。
- **只读源码、未改 `.rs`、未认领新单**：本件只新增本文件。
- **段 B（`predict_int16_poisson` 3×3 崩点 trace）未做**：它要求跑冻结锚 exe，与本窗禁令冲突 ⇒ **阻塞**。可给的静态预判（**未验，不得当结论**）：若某轮 `numel(idx2)==1` 且比较结果为 `Value::Num(0.0)`（class double、值为 0），则 `t(idx2)` 拿到的是数值 0 下标 ⇒ 越界；该预判与 §4 的闸门机制相容（1×1 两端 Num ⇒ 内联 double），但**逐轮的 `numel`/`class`/实值必须实跑才能钉死**，留给下一窗。

---

## §9 未做 / 不声明（fail-closed）

| # | 未做 | 后果 |
|---|---|---|
| N1 | 段 B trace 未跑 | 「3×3 崩点 = A 的标量分支」仍是**待验推断**，不得写成结论；8×8 未崩的相容性同样未验 |
| N2 | 5 个 logical `~=` 格的「id 原串 / 是否截断 / 截断字节位置」未逐格实测 | §6.3 只给了**完整串长度**与「2 处 = 两个调用点」的静态判定；逐格归属标**未验** |
| N3 | `ne` builtin 对 double 张量入参的返回类型未实测 | §7 的「A′ 单独即可修 20 格」标**待验**（需 1 格实测：`[1 2 3]~=2` 的 class） |
| N4 | 未跑 cargo / 未改 `.rs` / 未取 `target\debug\tensorlab.exe` 指纹 | 本件不含编译或运行证据；窗内构建可能正在覆盖该 exe，按禁令未取 |
| N5 | 未普查「哪些别的 builtin 也把比较结果当 double 消费」 | 只给比较结果生成侧；下游消费侧若需要（如 `find`/`nnz`/逻辑索引），另开只读普查 |

---

## §10 只读引用三元组（源码，`sha256` 为准，不看 mtime）

| 文件（相对 `third_party\runmat\`） | bytes | LF | CR | sha256 |
|---|---|---|---|---|
| `runmat-vm\src\ops\comparison.rs` | 41,256 | 1,129 | 0 | `1A4A12AF77A0C788582978223C1D89830F72CA480D4C09D5885D3BFBD080768A` |
| `runmat-vm\src\ops\integer_comparison.rs` | 6,431 | 192 | 0 | `29FD246A4F5DECCFB679BEFCF0B8F0B96132BA3248BA7D6602A05911D060CED8` |
| `runmat-vm\src\interpreter\dispatch\arithmetic.rs` | 14,221 | 363 | 0 | `A8F971DF18956B2536844E5746433893B5D30942A2ED7E2BFCEA40DD1987D9CB` |
| `runmat-runtime\src\builtins\logical\rel\eq.rs` | 41,035 | 1,135 | 0 | `E227800485D09AB6FE0D968CEA45E8FD6BE44B3A6AA46B60A4E9DC603EAA6ECD` |
| `runmat-runtime\src\builtins\logical\rel\ne.rs` | 39,423 | 1,035 | 0 | `E9A895F75C369102AFDE482D4B2A64796E1479DB5724D7C8200C417EC6E57F7C` |
| `runmat-runtime\src\builtins\logical\ops.rs` | 38,525 | 984 | 0 | `1709A7A33537591D23D83D006D1027C47F9D4E83913098BBE056F2FE3D848270` |
| `runmat-runtime\src\builtins\introspection\class.rs` | 17,632 | 438 | 0 | `A09704251EB27138CA204C25F25951655DEB8BB30C3E8A52521F5038EC6AAACC` |
| `runmat-runtime\src\condition.rs` | 3,464 | 87 | 0 | `7DAE8A5DD1CAC75A8C9B1087988E787EDB12AEC6AA1F17D3795A96225DD88102` |
| `runmat-runtime\src\runtime_error.rs` | 4,931 | 134 | 0 | `43C815EAFD989CE8D492ECAC7A1C00CE7962A5A98F9C60C2A5A06D904208DDB0` |
| `runmat-async\src\runtime_error.rs` | 8,638 | 293 | 0 | `4094E7B75225E82BCE126D209DCEDAC214F73EAAE182C312DE570FBB6B66F6F6` |
| `runmat-value\src\array\conversion.rs` | 4,130 | 164 | 0 | `44819C1FF9044C79C0ED57A32AB416CBD8ED42BBE45D786986EF3E29DB26FC9F` |
| `runmat-value\src\array\logical.rs` | 1,087 | 38 | 0 | `52407F10D1398DACE30D2380B8C94FD695996739ED00EF6B314949A9090F9F45` |

引用既有证据（不重算）：`docs\review\...\WIRING2-LOC-R4.md` 7,130 B / LF 130 / `04EFAD6B…463138`（144 格矩阵，toolbox-lead 2026-12-11 06:08）。

---

## §11 落盘三元组

- 路径：`F:\软件开发\TensorLab\docs\review\2026-12-11-l2-cmp-result-type\LOCALIZE-CMP.md`（**新建**）
- bytes / LF / CR / sha256 / mtime：见交付消息（写入后实测，本件不自报未测值）
- 时间基准：`TZ=China Standard Time (+08:00)`

---

## §12 交接口径（Leader 2026-12-11 11:27:40 已认，写给 runtime-lead 落地时对照）

### 12.1 归属

`TL-L2-CMP-RESULT-NOT-LOGICAL` 与 `TL-L2-CMP-LOGICAL-NEQ-ERRORS` 的主因在 `runmat-vm`（运行时域），按团队规则「跨层缺陷一律回退所属层角色修复」，**实现归 runtime-lead；numeric-core-lead 不改 `comparison.rs`、不碰 `runmat-vm` 任何一行**。本件是这两单的输入（§1–§7 的生成点、闸门、修法预判与「不碰 110 格」理由），不是实现交付。

**板面状态与裁定的差（截至 2026-12-11 11:28:29，据 Leader 更正）**：

| 单 | 看板 assignee（现状） | 实际执行人（Leader 裁定） |
|---|---|---|
| `TL-L2-CMP-RESULT-NOT-LOGICAL` | numeric-core-lead | runtime-lead（等 `TL-L5-FIELD-ASSIGN-AUTOCREATE-R2` 收单后改派） |
| `TL-L2-CMP-LOGICAL-NEQ-ERRORS` | numeric-core-lead | runtime-lead（同上） |

改派未生效的原因：`update_task` 被「每个成员同一时刻只能有一个 in_progress 任务」挡下，runtime-lead 当时持有 `TL-L5-FIELD-ASSIGN-AUTOCREATE-R2`。⇒ **本文件先前写的「assignee 已改为 runtime-lead」是未发生的事实，已按此更正**（本件只记现状，不记意图）。若看板唤醒 numeric-core-lead 去认领这两单，应答「按归属归 runtime，我不认领」，不开工。

### 12.2 三条口径（原文照录，不得改口）

1. **段 B（`predict_int16_poisson` 3×3 崩点 trace）＝阻塞**：需跑冻结锚 `tensorlab.exe`，本窗禁跑 ⇒ 标**阻塞等下一窗**。**不许**用「推测崩在 X」顶替实测（§8 末尾的静态预判已明标「未验，不得当结论」）。
2. **5 个 logical `~=` 格的逐格 id 原串 / 截断位置＝未验**：§6.3 只给了**可算的完整串长度**（1×1=77、1×3/3×1=83、3×3=101 字符）与「2 处＝两个调用点」的静态判定；并已明写 **该路径源码无截断逻辑，截断发生在采集端**——**这条结论不改口**。逐格归属等下一窗单格实测闭合。
3. **旁支单列、不扩分母**：`typed_complex_integer_comparison` 的 7 处 `Value::Tensor` 与 StringArray 的 6 处，**单列、不并入 144 格矩阵验收**（§7 末尾）。

### 12.3 立刻能用的一条

「`equal` / `not_equal` 的 `_` 兜底前置 `rel_binary_use_builtin` 闸门」这**一个**改动同时解两单（结果类型错的一部分 ＋ logical 基 `~=` 5 格报错 ＋ Debug 串泄漏），因为 builtin `ne` 已支持 `LogicalArray`（`ne.rs:490`-`:492`）。**不要**按「两处 Debug 串」去找第二个源头——格式化点只有 `conversion.rs:94` 一个。

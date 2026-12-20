# 硬门 1 清单 + `core.rs:4276` 插入位置论证（只读取证，未改 `.rs`）

编制：2026-12-11 08:34–08:36。载体：源码文本 grep（`grep` 工具，全 `third_party\runmat` 树，glob `*.rs`）+ 定点 read；`class()` 四格为 **TL 实测**（见 §C）。
依据卡 r1 硬门 1 与 Leader 08:33 两条要求。

## A. `StoreMemberOrInit` 全调用点清单

**全树出现次数 `EXPECT_N=8`，`ACTUAL_N=8`**（grep 结果逐行如下，无省略）：

| # | file:line | 类别 | 归属语义路径 |
|---|---|---|---|
| 1 | `runmat-vm\src\bytecode\instr.rs:179` | 定义 | `StoreMemberOrInit(String)` 变体声明 |
| 2 | `runmat-vm\src\bytecode\instr.rs:529` | 登记（uses/effect 分组表） | 与其它 member 指令同组，声明读写效果 |
| 3 | `runmat-vm\src\accel\fusion.rs:120` | 登记（fusion 排除组） | 标记该指令**不可融合** |
| 4 | `runmat-vm\src\interpreter\runner.rs:999` | 登记（主循环分组臂） | 126 臂主循环内与其它 member 指令并列 |
| 5 | `runmat-vm\src\compiler\core.rs:1314` | **发射点 1/3** | `compile_mir_assign_from_slot` → `MirPlace::Member`（多输出/临时槽赋值） |
| 6 | `runmat-vm\src\compiler\core.rs:1789` | **发射点 2/3** | `compile_mir_assign_place`（带 `delete` 标志）→ `MirPlace::Member`（普通赋值 place） |
| 7 | `runmat-vm\src\compiler\core.rs:1967` | **发射点 3/3** | `emit_store_back_mir_member_chain` → `MirPlace::Member`（嵌套成员回写链） |
| 8 | `runmat-vm\src\interpreter\dispatch\object.rs:86` | **执行点 1/1** | handler → `:95 store_member_traced(..., allow_init=true, ...)` |

**计数口径**：发射点 `EXPECT_N=3 ACTUAL_N=3`；执行点 `EXPECT_N=1 ACTUAL_N=1`；登记/定义 4 处；合计 8。

### A.1 「只有字段赋值路径经过它」的证明

1. **发射面唯一**：全树 grep 只有 `core.rs:1314 / :1789 / :1967` 三处 `emit(Instr::StoreMemberOrInit(...))`，三者全部位于 `MirPlace::Member` 的编译路径内；未发现第四处（`EXPECT_N=3` 与 `ACTUAL_N=3` 相等，且 grep 无截断）。
2. **执行面唯一**：全树只有 `dispatch\object.rs:86` 一个 handler，且它是 `allow_init=true` 的**唯一**解释器消费点。
3. **兄弟指令不同路径**：`StoreMember`（`allow_init=false`）是**另一条指令**，不在本清单内；本单对 `:529` 的收窄只影响 `allow_init=true`，因此 `setfield` / MEX / subsasgn 路径（走 `StoreMember`）**结构上不受影响** —— 这是「不许让别人被顺带改」的落点。
4. **native 侧说明（避免过度断言）**：`runmat-native-executor\src\execute\mutation.rs:199` 的 `store_member_traced(...)` 是 `PlaceSegment::Member` 的**共享写点**，形参 `allow_init` 由上层传入，本清单 grep **未**在 native-executor 中发现 `StoreMemberOrInit` 字面 ⇒ 它不是该指令的发射/执行点。**其 `allow_init` 实际取值来源窗内待核**（本清单不断言）。

## B. `core.rs:4276` 插入位置论证（禁止改语义）

`emit()` 现文（`:4275-4288`，逐字）：

```rust
    pub fn emit(&mut self, instr: Instr) -> usize {
        match &instr {
            Instr::LoadVar(id) | Instr::LoadVarForIndexAssignment(id) | Instr::StoreVar(id) => {
                self.ensure_var(*id)
            }
            _ => {}
        }
```

**插入位置**：第 1 臂（`:4277`）的 alternation 内部，追加 `| Instr::LoadVarForFieldAssignment(id)`。

**为什么结构上不可能「抢臂」**（三条独立理由）：

1. **构造器模式互斥**：Rust 的 `Instr::X(id)` 只匹配构造器为 `X` 的值，不同变体在类型层面互斥；因此把新变体加进**同一个臂**的 alternation，与其它臂的匹配集合**交集恒为空**。这与「按顺序首个匹配获胜」的守卫模式（`if` guard）不同 —— 本处无守卫，不存在顺序敏感。
2. **绑定类型一致 ⇒ 无编译期歧义**：三/四个 alternative 都绑定 `id: &usize`（arm body 用 `*id`），或模式要求同一绑定名在每一 alternative 有同一类型，编译器强制此约束。
3. **重叠会被编译器点名**：若真出现不可达/重叠模式，rustc 会报 `unreachable_patterns`（warn）而非静默；因此「抢」这种事在本结构下既不可能发生、也会在编译期暴露。**`_ => {}` 位于最后，且新变体的语义（`ensure_var`）与兜底（不登记）不同，必须在第 1 臂而非兜底。**

**语义面说明**：该 match 只做 `ensure_var(id)`（扩容 `var_types` 并同步 `var_count`），不改任何值/控制流；不加新变体不会改变既有指令行为，但会让新指令**漏登记** ⇒ `var_types` 短于实际 slot ⇒ 后续 `set_var_type` 越界或类型推断错。故**必须加，且只加 `ensure_var` 这一件事**。

**同类需要并列新变体的其它分组点**（按 `INSTR-MATCH-SURVEY.md` §5，窗内逐个确认）：`instr.rs:529`（uses/effect）、`fusion.rs:120`（不可融合组）、`runner.rs:999`（主循环）、`instr.rs:398`（130 臂 uses/effect 表）。每处给 `EXPECT_N/ACTUAL_N`。

## C. `class()` 四格 TL 实跑（把「未验证」升级为「已核」）

载体：r11 冻结锚 `docs\review\2026-12-08-imag-juxt-truth\exe-frozen\tensorlab-DC88B52C.exe`，**180,822,528 B / sha256 `dc88b52c25492a4b836b6c63b6251340fb2956dc3f26292161a0c00eba443862`**（本轮现采）。
脚本 `F:\tl_tmp\fields\cl1.m` **285 B / sha256 `bc66ba3c95ca0689d139821cf7765ccf17dbdd7836c676a169582f9379310460`**。
捕获 `raw\cl1_tl.out.bin` **122 B / sha256 `90bbad1f2ea36780de78fcfdebac10732a4b8411cc70a7de3070620de52eccff`**，`raw\cl1_tl.err.bin` 13 B（仅 `[VM 29.0 ms]`），`exit=0`，采于 **2026-12-11 08:34:30.651**，逐字：

```
CL1BEGIN
C1_double=double
C2_int16=int16
C3_char=char
C4_cell=cell
C5_funchandle=function_handle
C6_complex=double
CL1END
```

**结论**：TL 对外 `class()` 输出与 `class_name_for_value`（`class.rs:116`）源码映射**逐格一致** ⇒ 插值取用同源后，产出的 class 名 == `class()` 输出。`double/int16/char/cell/function_handle` 上升为**已核**。
**`Complex → double` 仅登记为「已核事实」，不进本单**：本单 `:534-547` 只覆盖 `Num`/`Int`，`Complex` 仍走 `_ =>`（零改动），不得作为对齐证据、不得顺手扩入。

**来源路径（Leader 08:37 要求落字）**：六格取自 **`F:\软件开发\TensorLab\docs\review\2026-12-08-imag-juxt-truth\exe-frozen\tensorlab-DC88B52C.exe`**（r11 冻结副本）。未用 r12 锚 `B68AA427` 的原因：r13 构建窗正占用 `target`，r11/r12 均为冻结副本、只需读跑；本项只验 `class()` 输出、不涉及 r12 独有行为，故取 r11。

---

## D. 「`resolve.rs:529` 谓词换掉之后，全树还有谁会跟着变」（Leader 08:37 指出的缺项）

### D.1 `StoreMemberOrInit` 各调用点的**语义路径**归属

| # | file:line | 语义路径 |
|---|---|---|
| 1 | `instr.rs:179` | 定义（非路径） |
| 2 | `instr.rs:529` | 登记：uses/effect 分组（member 写指令组） |
| 3 | `fusion.rs:120` | 登记：**融合排除组**（不允许融合） |
| 4 | `runner.rs:999` | 主循环执行分组 → 转 dispatch |
| 5 | `core.rs:1314` | 发射：`compile_mir_assign_from_slot` → `MirPlace::Member` = **字段赋值（多输出/临时槽）** |
| 6 | `core.rs:1789` | 发射：`compile_mir_assign_place`（带 `delete` 标志）→ Member = **字段赋值（含 `delete S.a`）** |
| 7 | `core.rs:1967` | 发射：`emit_store_back_mir_member_chain` → Member = **字段赋值（嵌套回写）** |
| 8 | `object.rs:86` | 执行 → `store_member_traced(..., allow_init=true, ...)` |

**没有任何调用点属于**：索引赋值（走 `LoadVarForIndexAssignment` + `StoreIndex*`）、MEX、`subsasgn`（走 `setfield`/`StoreMember`）。⇒ 指令层面确实只有字段赋值。

### D.2 谓词 `resolve.rs:529` 的真实共享面（这才是「谁会跟着变」）

实现单点 `store_member`（`resolve.rs:582` 被调用，谓词在其函数体内的 `:529`）。全部消费者 `EXPECT_N=5`：

| # | 调用链 | allow_init | 受影响？ |
|---|---|---|---|
| 1 | `object.rs:75` → `store_member_traced` ← `Instr::StoreMember` | **false** | 否（`:529` 不进） |
| 2 | `object.rs:95` → `store_member_traced` ← `Instr::StoreMemberOrInit` | **true** | **是**（本单目标） |
| 3 | `object.rs:120` → `store_member_dynamic_traced` ← `StoreMemberDynamic` | false | 否 |
| 4 | `object.rs:145` → `store_member_dynamic_traced` ← `StoreMemberDynamicOrInit`（推定同族） | true | **是**（动态字段名 `S.('a')=1`，同样吃 `:529`） |
| 5 | `mutation.rs:199` → `store_member_traced`（native `PlaceSegment::Member`） | **由 Mir 传** | **是**（见 D.3） |
| 6/7 | `resolve.rs:763` / `:887`（inline 单测） | false | 否（base 为 `ClassRef`/`Object`，非 `Num`） |

### D.3 native 侧 `allow_init` 来源（原标「窗内待核」，现已查明）

`mutation.rs:32-46` 逐字逻辑：

```
let (delete, allow_init) = if let Some(mutation) = mutation {
    (mutation.kind == PlaceMutationKind::Delete,
     mutation.creation_policy != AssignmentCreationPolicy::ExistingOnly)
} else { (false, true) };
```

而 `creation_policy` 由 **`runmat-hir\src\lowering\ctx.rs:3888 creation_policy_for_place`** 决定：

- `deletion == true` ⇒ `ExistingOnly`
- `HirPlace::Binding(_)` ⇒ `CreateBinding`
- 索引 place ⇒ `CreateArrayByIndex`
- **Member place ⇒ `CreateStructFieldPath`**

⇒ **native 路径上「非 delete 的 Member 写」一律 `creation_policy != ExistingOnly` ⇒ `allow_init = true`**。

**这直接回答硬门 1 的问题**：`:529` 收窄**不只改解释器**，**native-accel 的 Member 写路径同样跟着变**。所以：
- 对缺陷①（`x=0; x.a=1` 静默建 struct）：native 路径上若 base 落到 `Value::Num(0.0)`，收窄后也一并转为报错 —— **方向正确、与解释器一致**，但**必须逐格实测**（native 与解释器是两条执行路径，不能只跑一条就宣称一致）。
- 既有 native/JIT 测试 `runmat-jit\tests\generic_execution.rs:1912`（`CreateArrayByIndex`）/`:1956`（`CreateStructFieldPath`）**是否覆盖 `Num(0.0)` + Member 组合**：窗内须实跑确认，未跑前标「未验证」。

## E. `Instr::LoadVarForFieldAssignment` 在全树 `match Instr` 上的落点清单

方法：以**兄弟指令** `LoadVarForIndexAssignment` 为锚扫全树（新指令运行期形状与之完全相同），逐处给出落点、臂行为、有无兜底、以及是否有机器保证。

| # | file:line | 落哪一臂（现状） | 该臂做什么 | 兜底 | 不加新变体会怎样 |
|---|---|---|---|---|---|
| 1 | `instr.rs:37-38` | 定义位 | 新增 `LoadVarForFieldAssignment(usize)` | — | 编译不过（预期） |
| 2 | `instr.rs:398` `effect()` | `:410-412` `LoadVar|LoadVarForIndexAssignment|LoadLocal => effect(0,1)` | 声明栈效果：弹 0 压 1 | **无 `_` 臂**（实测该函数区 `_ =>` 计数 0） | **E0004 编译错误**（机器保证） |
| 3 | `runner.rs:969` 主循环 | `:984` 组（与 `LoadVar`/`LoadVarForIndexAssignment` 并列） | 分派到 `dispatch` | **全文件余下无 `_ =>`**（实测计数 0） | **E0004**（机器保证） |
| 4 | `dispatch\mod.rs:505` | 新增臂（复制 `LoadVarForIndexAssignment` 结构） | 未赋值 ⇒ 推 0×0 张量；已赋值 ⇒ 正常 load | 主 dispatch 有 `_ => Ok(None)`（`:1820`） | 静默不处理 ⇒ 该指令**空过**（严重，必须人工加） |
| 5 | `core.rs:4277` `emit()` | 第 1 臂 alternation 追加 `| Instr::LoadVarForFieldAssignment(id)` | `ensure_var(id)`：扩容 `var_types` | 有 `_ => {}`（`:4280`） | 静默漏登记 ⇒ `var_types` 落后于 slot（必须人工加） |
| 6 | `call\builtins.rs:1057` `remap_instr_slots` | `:1059` 组追加 | 把 slot 按 `slot_remap` 重映射 | 有 `_ =>`（实测首个在 `:1134`） | 静默不重映射 ⇒ slot 错位（必须人工加） |
| 7 | `accel\graph.rs:103` | `:103` 组追加 | `handle_load_var(idx)`：图构建时按变量读取建模 | 有 `_ => self.mark_unknown()`（`:360`） | 保守失效：该段放弃图优化（不错语义，但丢优化） |
| 8 | `accel\fusion.rs:120` 附近 | 融合排除组（同 `StoreMemberOrInit` 组） | 标记不可融合 | 需窗内确认该组结构 | 保守：可能被误融合（须确认后列入） |
| 9 | `runmat-vm\tests\basics.rs:741` | 只读断言（`LoadVarForIndexAssignment`） | 测试：索引赋值必须走该指令 | — | **不改测试**；新指令不涉及该断言 |

**机器保证 vs 人工保证的分界（这是 Leader 要的口径）**：
- **有机器保证**（漏加即 E0004）：#2 `instr.rs:398`、#3 `runner.rs:969`。
- **无机器保证**（漏加会静默错，必须人工逐处加）：#4 dispatch、#5 emit、#6 remap、#7 graph、#8 fusion —— 因为都有 `_` 兜底。
⇒ 结论：`(a) 构造器互斥 / (b) 绑定类型一致` 是静态推理；**真正防误的是上表 #4–#8 五处「必须人工并列」的清单**，二者并列，不互相替代。


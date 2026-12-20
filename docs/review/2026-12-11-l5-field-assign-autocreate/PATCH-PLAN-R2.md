# PATCH PLAN — TL-L5-FIELD-ASSIGN-AUTOCREATE-R2（Step A）

状态：**只读预研产物**，未改任何 `.rs`。等 r13 关窗 + Leader 口头放行后执行；执行前须先跑 cstyle 4 格 SELFTEST（须 4 PASS）。
编制时间：2026-12-11 08:29–08:31。依据：卡 r1 + Leader 08:24/08:27/08:29 三条硬约束。

## 0. 改动总览（3 个 crate，4 处）

> **本节是 08:29 的初版（已过时），权威清单见 §9.1（9 个文件，含 `plotting.rs`）**。此后追加的 §8（谓词改前置判定 + Step C cell）与 §9（r14 census + 断言改法）都以 §9.1 为唯一口径；本节表格保留作演进痕迹，不再作为执行依据。

| # | 文件 | 位置 | 动作 | 归属 |
|---|---|---|---|---|
| 1 | `runmat-runtime\src\object\resolve.rs` | `:529-533` | **整条替换** `Value::Num(0.0) if allow_init` → `numel()==0 && allow_init` 的空值守卫 | 缺陷①（从错变对） |
| 2 | `runmat-runtime\src\object\resolve.rs` | `:534-547` | 报错臂改为 **class 名插值** + id `RunMat:structAssToNonStruct` | 缺陷①配套（message 对齐） |
| 3 | `runmat-vm\src\bytecode\instr.rs` | `:36-38` 附近 + `:398` uses/effect + effect 表 | 新增 `Instr::LoadVarForFieldAssignment(usize)` 全量登记 | 缺陷②（从错变对） |
| 4 | `runmat-vm\src\interpreter\dispatch\mod.rs` | `:505-549` 之后 | 新增同形 handler（未赋值 ⇒ 推 **0×0 张量**） | 缺陷② |
| 5 | `runmat-vm\src\compiler\core.rs` | `:1823-1827` 兜底臂 | `emit(Instr::LoadVar)` → `emit(Instr::LoadVarForFieldAssignment)` | 缺陷② |

> 第 3 条须按 `INSTR-MATCH-SURVEY.md` §5 的 58 行表逐行核对：凡是列出 `LoadVar` 的臂（尤其 `core.rs:4276` 的 `var_types` 登记组、`dispatch\mod.rs:387` 主 dispatch、`runner.rs:969` 主循环）都要判断是否需并列新指令。

## 1. 硬约束（Leader 08:29 定死）

1. **class 名必须同源取用**，不许在 `resolve.rs` 另建「内部枚举 → 类型名」映射表。
   - 同源点已确认：`runmat-runtime\src\builtins\introspection\class.rs:116`
     `pub(crate) fn class_name_for_value(value: &Value) -> String`
   - 可见性链已确认可用：`builtins\mod.rs:21 pub mod introspection;` → `introspection\mod.rs:10 pub mod class;` + `:51 pub use class::*;`
   - 调用写法：`crate::builtins::introspection::class_name_for_value(&base)`（`resolve.rs` 与 `class.rs` 同 crate）
   - 该函数实测映射（源码逐行）：`Num|Complex → "double"`、`Tensor/ComplexTensor → numeric_dtype().class_name()`、`Int(iv) → iv.class_name()`（**整型不归一，保留 int16/int8/uint32…**）、`CharArray → "char"`、`Cell → "cell"`、`Closure → "function_handle"`、`String/StringArray → "string"`、`Bool/LogicalArray → "logical"`。
2. **只插 class 名**；句式模板可写一条常量，**禁**把 5 个类型的整句各写一份。
   `format!("无法执行赋值，因为类型为 {cls} 的变量不支持使用点进行索引。")`
3. **`:556` 的 `_ =>` 与 Char/String/Closure 分支本单零改动**（str 族另有 identifier `noPublicFieldForClass`，Step B/另单）。
4. **占位必须是 0×0 张量**：`Tensor::new(Vec::new(), vec![0, 0])`，与 `dispatch\mod.rs:528-535` 索引赋值完全同构；**禁** `Value::Num(0.0)`。
5. **`allow_init == false` 路径一字不动**（`StoreMember` / `setfield` / MEX / subsasgn 不受影响）。

## 2. 各改动点写法（草案，窗内按四步法落）

### 2.1 `resolve.rs:529-533` 替换

现文（逐字，供替换锚点）：

```rust
        Value::Num(0.0) if allow_init => {
            let mut st = StructValue::new();
            st.fields.insert(field, rhs);
            Ok(Value::Struct(st))
        }
```

改为「`allow_init && numel()==0` 的通用空值守卫」——注意 `numel()` 须走既有公开口径（`Value::numel()`/`value_numel` 之类，窗内以源码实际函数名为准，**不许新写一个 numel 判定**）。`StructValue::new()` 产出 `[1 1]`，与 MATLAB 真值（前 `[0 3]` → 后 `[1 1]`）一致。

### 2.2 `resolve.rs:534-547` message/id

现文两处 `mex("StoreMember", "StoreMember on non-object")`（`:536`、`:542`）。
改为 id `RunMat:structAssToNonStruct` + 插值 message（class 名取 `base`，即被赋值目标值本身，**不是** rhs 类型）。
`double` 目标：须逐字等于 `无法执行赋值，因为类型为 double 的变量不支持使用点进行索引。`（86 B / 34 字符）。

### 2.3 新指令 `Instr::LoadVarForFieldAssignment(usize)`

- `instr.rs`：紧跟 `LoadVarForIndexAssignment` 声明；`uses` / `effect` 表按同组（读 var、effect 与 `LoadVar` 同）；`:398` 130 臂表、`:444`/`:529-532` effect 表各补一臂并给 `EXPECT_N`/`ACTUAL_N`。
- `dispatch\mod.rs`：复制 `:505-549` 结构，仅把「未赋值 ⇒ 推 0×0 张量」保留、把 errid 文案改为本语义（如 `FieldAssignmentBaseInit`），**已赋值分支与全局别名分支保持同形**。
- `runner.rs:969`（126 臂、无兜底）：必须补臂，否则编译期穷尽性检查会红 —— 这是天然的自检点。
- `core.rs:1814-1827` 兜底臂：`emit(Instr::LoadVar(slot))` → `emit(Instr::LoadVarForFieldAssignment(slot))`；**只改根**（嵌套层仍用 `LoadMemberOrInit` / `LoadMemberDynamicOrInit`）。
- `core.rs:4276` `var_types` 登记组：`LoadVar|LoadVarForIndexAssignment|StoreVar` 需并列新指令，否则类型登记漏。

## 3. 自检清单（窗内必做，失败即 ABORT）

1. 静态：head/tail 逐字相同；括号 delta；旧分支出现次数 `1→0`（`:529`）与新指令出现次数符合 `EXPECT_N`。
2. 穷尽性：新增枚举变体若某 `match` 不补臂 ⇒ `cargo check` 报 E0004，**这是免费的穷尽性证明**；报错清单必须贴报告（机械复核法见 `INSTR-MATCH-SURVEY.md` §6）。
3. 行为（交付后 TL 实跑，每格 bytes+sha）：
   - 缺陷①：`x=0; x.a=1` 须**报错**；`x2=0.0` 同；message 三项须 **86 B / 34 字符 / `819a547d…b01`**（与 MATLAB 真值逐字节相同，Leader 08:29 硬要求）。
   - 缺陷②：`u.a=1` 须成功 `class=struct size=[1 1] numel=1 fields=[a]`（对 `ua1_ml` 基准）。
   - 五空形态：`[]`/`zeros(0,0)`/`zeros(0,3)`/`''`/`{}` 加字段 ⇒ `struct [1 1] numel=1`。
   - 0 回退：`y=5`（已是 `RunMat:StoreMember`）及其它类型错误文本**须零变化**。
4. 新测点（Leader 08:29 批，防名字漂移，不作对齐证据）：断言「message 中的 class 名 == `class(该值)` 的输出」。
5. 每次编辑独立三元组（bytes/LF/CR/sha256），禁合并（R26.3）。

## 4. 未覆盖 / 待裁

- `string`、`char`、`cell`、`function_handle` 的 message 断言：本单**不写已对齐**（`:556` 与 char/cell 分支零改动）。其中 `string` 属 `noPublicFieldForClass` 异族（`raw\ia1_ml.out.bin`），char/cell/function_handle 与数值同族（`ia1` / `fa2`）。
- 整型（`Value::Int`）断言：`class_name_for_value` 保 `int16` 名，但 TL 内部整型是否与 MATLAB 同状态未验 ⇒ 标「未验证」。
- MEX / subsasgn / `ExpandedStruct`（`S.a=1; S(2).a=2`）未测。

## 5. 静态 / 动态字段名共用同一实现单点（Leader 08:46 硬约束「禁两份模板」）

**结构性事实（源码逐行）**：动态路径**本来就是静态路径的薄包装**，不存在第二份实现：

- `resolve.rs:560-572 store_member_dynamic` 函数体**只有一条语句**：`:571 store_member(base, name, rhs, allow_init, caller_function_name, on_write).await`
- `resolve.rs:575-591 store_member_traced`：`:582` 同样直调 `store_member`
- `resolve.rs:594 store_member_dynamic_traced` → `store_member_dynamic` → `store_member`

⇒ 四条调用链（`StoreMember` / `StoreMemberOrInit` / `StoreMemberDynamic` / `StoreMemberDynamicOrInit`）**全部汇入 `store_member` 一个函数**，`:529` 的谓词与 `:534-547` 的错误生成都在这一处。

**因此本单不需要「新建共享函数」——需要的是「不把现有单点拆成两份」**：
1. 收窄后的空值守卫写在 `store_member` 内；
2. message/id 生成若抽辅助函数，**只允许在 `resolve.rs` 内定义一处**，由该函数内的各分支调用同一份，**禁止**把模板复制到 `store_member_dynamic` 或 `dispatch\object.rs`；
3. 窗后自检（范围按 Leader 08:48 钉死，避免扫到测试断言自己触发假 ABORT）：
   - **扫描域**：仅生产源码 `third_party\runmat\**\src\**\*.rs`；**排除** `tests\`、`examples\`、`docs\`、`*.md`、`*.bin`。
   - **三项断言**：`SCANNED_FILES=N`（且先断言 `N > 0`，分母为 0 直接 ABORT，不许当「唯一」）、`EXPECT_N=1`、`ACTUAL_N=1`。
   - **锚串**：取单行内必然出现的子串 `不支持使用点进行索引`；命中后**必须回看该行确实含完整模板**（若模板跨行拼接则 grep 漏、`ACTUAL_N=0` 亦 ABORT —— 不许把「漏」当「唯一」）。
   - **内嵌测试**：`src\` 内部的 `#[cfg(test)] mod tests` 无法靠路径排除，命中若落在测试区须**逐条人工判定并单列**，不计入生产分母。

## 6. native「双路径」探针的自证条件（Leader 08:46 批，附自证）

探针必须先证明自己**真的走到 native**，否则无效：
- 断言 `used_jit == true`（或 `native_osr_transfers > 0`）；
- **若探针输出 `used_jit == false` ⇒ 该探针测的仍是解释器 ⇒ 判「探针无效」并如实上报**；
- **严禁**把「两格都 PASS」写成「两条路径各一格」（R28：跑两遍 ≠ 两个观测点）。
- 参照面（不改）：`runmat-core\tests\integration.rs:31/50` 已在断言 `used_jit`；本探针**另建**，不动现有 tests。

## 7. R27 三样齐（延到下一窗，不许省）

1. 正常版跑五空形态，记退出码与逐格判定；
2. **摘掉 `dispatch\mod.rs:1820` 那一臂**再跑，至少一格必须变红，记录哪格红、怎么红；
3. 恢复后重跑须全绿，并给出**恢复后文件 sha256 与摘臂前逐字节相同**的证据。

## 8. 空值谓词的最终形态 + Step C（cell 族）——2026-12-11 09:1x 追加

### 8.1 谓词只能写成「匹配之前的前置判定」，不能写成 match 臂
Rust 的 match guard 不允许 `.await`，所以 `base if allow_init && value_numel(&base).await? == 0` 这一写法**编译不过**。落地形态改为 `store_member` 里 `match base { … }` **之前**的一段：

```rust
if allow_init && !matches!(base, Value::ObjectArray(_)) {
    if crate::builtins::common::shape::value_numel(&base).await? == 0 {
        let mut st = StructValue::new();
        st.fields.insert(field, rhs);
        return Ok(Value::Struct(st));
    }
}
```

> **`ObjectArray` 排除项不是保守起见，是真值反证**：2026-12-11 09:19 实测（§8.7）空对象数组在 MATLAB 上**报 `MATLAB:emptyObjectDotAssignment`**，不是建 struct。若不排除，空 `ObjectArray` 会被误建成 struct —— 这正是「把免责声明写成设计」的反例。

> **为什么是「排除」而不是「在臂内特判」**：空对象数组的真值是一条**不同的 message（`对象为空时，不允许进行属性赋值。请使用下标赋值来创建数组元素。`）配一个不同的 id（`MATLAB:emptyObjectDotAssignment`）**，本单的模板与 id（`structAssToNonStruct` / `无法执行赋值，因为类型为 X 的变量不支持使用点进行索引。`）从语义上覆盖不了它。特判等于把第二套 message/id 塞进同一个前置判定，既违背「只插 class 名、不写多份整句」，也会把「不对齐」伪装成「已处理」。排除后该形态落 `:556`，**至少是报错而不是静默造 struct**——方向对，但**明确不对齐**，如实记入未覆盖。

- **同源**：`value_numel`（`runmat-runtime\src\builtins\common\shape.rs:68`）就是 `numel` builtin 用的那一个（`numel.rs:232-236` 调 `value_numel`），不另建形状推理、不另建类型表。
- 兜底分支 `_ => 1`（`shape.rs:84`）⇒ `Num(0.0)`、`Bool(false)`、`Struct`、`Object`、`HandleObject` 天然不命中；`Tensor`/`SparseTensor`/`ComplexTensor`/`LogicalArray`/`StringArray`/`SymbolicArray`/`CharArray`/`Cell`/`ObjectArray`/`GpuTensor` 按真实元素数。
- **顺序**：前置判定天然在 `:534`（Num/Int）与 `:555`（cell）**之前**，空 cell 不会被 cell 臂吃掉。
- 原 `:529 Value::Num(0.0) if allow_init` **删除**：它唯一的命中就是标量 `0`，而 MATLAB 对 `x=0; x.a=1` 是报错。

### 8.2 实测 5 行（+3 行补充）：r12 锚 `B68AA427`，脚本 `numprobe_tl.m`，捕获 `raw\numprobe_r12_tl.out.bin` 275 B / `e412439561310eee5699a9d8fa3470d70a1fc3bb99d2c033c5b51b10b325e8b9`

| 表达式 | class | numel（实测） | 新谓词判定 | MATLAB 真值 |
|---|---|---|---|---|
| `0` | double | **1** | 不命中 ⇒ 后续报错 | 报错 ✓ |
| `false` | logical | **1** | 不命中 | 报错 ✓（`lg1` L2） |
| `''` | char | **0** | 命中 ⇒ 建 struct | struct ✓（`sh2` P4） |
| `{}` | cell | **0** | 命中 ⇒ 建 struct | struct ✓（`cl2` C2） |
| `[]` | double | **0** | 命中 ⇒ 建 struct | struct ✓（`sh2` P1） |
| `zeros(0,3)` | double | **0** | 命中 | struct ✓（`sh2` P3） |
| `logical([])` | logical | **0** | 命中 | struct ✓（`lg1` L1） |
| `true` | logical | **1** | 不命中 | 报错 ✓ |

口径声明：树内**没有** `Value::numel()` 方法（全树 `fn numel` 只匹配到 `numel.rs` 的 builtin 与测试），元素数一律由 `shape.rs:68 value_numel` 计算；上表是**通过 `numel()` builtin 在 r12 冻结 exe 上实测**，与 `value_numel` 同源。

### 8.3 Step C（cell 族）的 MATLAB 真值（`cl2_ml.out.bin` 432 B / `84b26cdb2bcf124299aadb5fe0a585406dcaf7cdf7cc46c425174111fd9ab147`，err 0 B，exit=0）

- C1 `x={1}; x.a=1` → `id=[MATLAB:structAssToNonStruct]` / `msg=[无法执行赋值，因为类型为 cell 的变量不支持使用点进行索引。]`
- C3 `z={1,2}; z.a=1` → 同 id 同 msg
- C2 `y={}; y.a=1` → `class=struct size=[1  1] numel=1 isfield=1 fields=[a] val=1`

⇒ 空 cell 由 8.1 的前置判定直接解决（不需要动 `cell.rs`）；**非空 cell 必须报错**，这是 Step C 的唯一改动。

### 8.4 调用点与测试影响（决定「改函数本体」还是「加守卫」）

- `assign_cell_member` 的**生产**调用点唯一：`runmat-runtime\src\object\resolve.rs:555`。
- 另有**唯一一个单测**直接调它：`cell.rs:723-737 assign_cell_member_rejects_shape_mismatch_cell_rhs`，base 是 1×2 非空 cell（元素为 struct），断言 `RunMat:CellMemberRhsShapeMismatch`。
- ⇒ 若把**函数本体**改成「非空 base 即报 StoreMember」，该单测会先拿到新错误、断言必红 ⇒ **按 Leader 预置规则走守卫**：`assign_cell_member` 一字不动，只把 `:555` 臂改为返回 helper 生成的错误。函数此后「仅测试可达」，登记为可清理项（本单不删、不顺势删）。
- 用例面：项目内 `*.m` 共 **3678** 个（排除 `target`/`third_party`/`node_modules`/`.git`/`.agent_teams`/`.worktrees`；含 `crates`、`demos`、`docs`、`toolbox` 等），全扫 `\}` 后接 `.标识符` 的可执行行（先剥 `%` 注释），命中 **1** 行：`docs\review\2026-12-09-l7-c2d-ss-branch\probes\ml_foh_verify.m:13` 的 `A = S{i}.A;`（cell **元素**取 struct 字段，合法读，不是 cell 点赋值）⇒ **无用例/测试依赖旧行为**。

### 8.5 `store_member` 的最终臂序（Step A + Step C 合并后）

前置空值判定（8.1） → `Object`（`:404`） → `ClassRef`（`:474`） → `HandleObject`（`:500`） → `Listener`（`:521`） → `Num|Int`（原 `:534`，内含 `:536`/`:542` 共用 helper） → `Struct`（`:548`） → `Cell`（原 `:555`，改为 `Err(helper("cell"))`） → `_`（`:556`，共用 helper）。

### 8.6 待批与风险

1. `runmat-vm\tests\plotting.rs:1156`（`contains("StoreMember on non-object")`，输入走 `:542`）——已上报用户，未批前不动。
2. Step C 属「从错变对」，Leader 已表态可批，前置真值已交（8.3）；**代码仍不动，等口头放行 + r14 窗**。
3. 风险登记：`assign_cell_member` 的「逐元素转 struct」可能是 TL 扩展便利路径（`runmat_extensions` 政策下），改后该便利消失；若要保留必须另立扩展单，不在本单顺手做。
4. 风险登记：前置判定对 `ObjectArray`（`numel==0` 的空对象数组）会建 struct，MATLAB 对空对象数组点赋值的行为**未取真值**，本单不改、登记为未覆盖。

### 8.7 空 `ObjectArray` 真值（已补，结论与「建 struct」相反）——2026-12-11 09:19

夹具 `F:\tl_tmp\fields\EmptyCls.m`（286 B，`classdef` 带一个属性 `p`；仅测试夹具，**不在产品树内**）+ 脚本 `ob1.m`（947 B）。捕获 `raw\ob1_ml.out.bin` **531 B / `d8cb44614e9a99394803d766602425120c5b1d8b848991214edb3ebd693d381d`**，`err` 0 B，exit=0。

```
O1_before class=EmptyCls size=[0  0] numel=0
O1 id=[MATLAB:emptyObjectDotAssignment] msg=[对象为空时，不允许进行属性赋值。请使用下标赋值来创建数组元素。]
O3_before class=EmptyCls size=[0  2] numel=0
O3 id=[MATLAB:emptyObjectDotAssignment] msg=[对象为空时，不允许进行属性赋值。请使用下标赋值来创建数组元素。]
O2_before class=EmptyCls size=[1  1] numel=1 p=3
O2 id=[MATLAB:noPublicFieldForClass] msg=[类 'EmptyCls' 的属性 'a' 无法识别。]
```

结论三条：
1. 空对象数组 ⇒ **报错**（`MATLAB:emptyObjectDotAssignment`，另一句中文），不是 struct ⇒ 8.1 的谓词**必须排除 `Value::ObjectArray`**（已在代码块里写成 `!matches!(base, Value::ObjectArray(_))`）。
2. 非空对象加不存在的字段 ⇒ `MATLAB:noPublicFieldForClass`（`类 'X' 的属性 'y' 无法识别。`）——与 `string` 族同 id 大家族，**不属本单**，只登记。
3. 本单**不对齐**这两格，报告须写全三条（缺一不许）：
   ① **MATLAB 真值原文**：`id=[MATLAB:emptyObjectDotAssignment]`、`msg=[对象为空时，不允许进行属性赋值。请使用下标赋值来创建数组元素。]`（空 0×0 与 0×2 均同）；非空对象未知字段：`id=[MATLAB:noPublicFieldForClass]`、`msg=[类 'EmptyCls' 的属性 'a' 无法识别。]`。
   ② **TL 改后会给出什么**：排除后空 `ObjectArray` 落 `:556`，经 Step A 的统一 helper 得到 `id=[RunMat:structAssToNonStruct]` + `msg=[无法执行赋值，因为类型为 EmptyCls 的变量不支持使用点进行索引。]`（class 名由 `class.rs:155 Value::ObjectArray(array) => array.class_name()` 插值，同源；此条为**静态推演**，r14 实测后回填）。
   ③ **明确一句**：「id 与文案均不对齐，不计入对齐格数」——禁写「已接近」「语义一致」「方向一致」。
   要真对齐 `emptyObjectDotAssignment` 需第二句中文模板 + 第二条 id 规则 ⇒ 另立单 `TL-L5-EMPTY-OBJ-DOT-ASSIGN`（Leader 09:22 已记待排，**不建卡**，等 r13 关窗后看排期，避免看板虚胖），不并入本单。

### 8.8 用例面口径（可复核）与并发自查（「门跑了 ≠ 门判过了」）

**`3678` 的口径**：`[IO.Directory]::GetDirectories($root)` 逐顶层目录枚举，**跳过** `target`、`third_party`、`node_modules`、`.git`、`.agent_teams`、`.worktrees`（按目录名精确匹配，不是正则），再补根目录 `TopDirectoryOnly` 的 `*.m`；枚举用 `EnumerateFiles(..., AllDirectories)`。断言形态：
```
SCANNED_M_FILES=3678    (分母 > 0 已断言，否则 ABORT)
EXPECT_N=1
ACTUAL_N=1
```
模式：逐行先截掉 `%` 之后（`IndexOf('%')` 截断），再匹配 `\}\s*\.\s*[A-Za-z_]`；命中唯一一条 `docs\review\2026-12-09-l7-c2d-ss-branch\probes\ml_foh_verify.m:13`（`A = S{i}.A;`，cell 元素取字段，合法读）。
未覆盖：`.rs`/`.mlx`/字符串内嵌的 `.m` 片段；`{...}` 跨行的 cell 字面量（本模式的逐行匹配会漏）；三者列为已知盲区，不声称「全仓唯一」。

**并发自查（按新判据逐条问「两个同时跑会怎样」）**
- `probes\CHECK-MSG-SINGLE-POINT.ps1`：**只读**扫描，不写任何文件、不占注册表键、不写 `target` ⇒ 两个实例并行结果一致；唯一共享写面是 stdout，由调用方各自重定向。
- `numprobe_tl.m` / `emap_tl.m` / `emptass_tl.m` / `df3_tl.m` / `vprobe_tl.m`：脚本本身不写盘，但**捕获文件名固定**（`raw\<cell>_<anchor>_tl.out.bin`）⇒ 两个实例并行会互相覆盖捕获。规避：文件名里带锚（`r12`）且**同一锚同一脚本不许并行**；跨锚（新旧 exe 各跑一次）写不同文件，可并行。这条写进窗内执行清单。
- 用例面扫描脚本：只读 + 只打印 ⇒ 并行安全，无注册表/临时文件依赖。

## 9. r14 窗改动清单（含 `plotting.rs`）+ 断言改法（用户 09:23:33 已批）——2026-12-11 09:26 追加

### 9.1 r14 `.rs` census：预计 9 个文件，**多一条就是事故**

路径一律写**能直接打开的全路径**（09:30 Leader 复核：`F:\软件开发\TensorLab\runmat-vm` 不存在，`ROOT_RUNMAT_VM_EXISTS=False`；真身在 `third_party\runmat\` 下）。

| # | 文件（绝对路径） | 本单在它里面改什么 | 为什么必须改 |
|---|---|---|---|
| 1 | `F:\软件开发\TensorLab\third_party\runmat\runmat-runtime\src\object\resolve.rs` | §8.1 前置空值判定替换 `:529`；`:534-547` 三点改用统一 helper；`:555` cell 改报错 | 缺陷①（该报错处静默成功）＋ message/id 对齐；Step C 收口 cell 族 |
| 2 | `F:\软件开发\TensorLab\third_party\runmat\runmat-vm\src\bytecode\instr.rs` | 新指令 `LoadVarForFieldAssignment(usize)` 定义 + `effect()` + 操作数/分组登记 | 缺陷②（该成功处报错）需要一条「为写字段而读」的专指令 |
| 3 | `F:\软件开发\TensorLab\third_party\runmat\runmat-vm\src\compiler\core.rs` | `:1823-1827` 兜底臂由 `LoadVar` 改发新指令；`emit()` 与 `:4276` `var_types` 登记组并列 | 不并列即 `_ =>` 静默吞掉新指令（`INSTR-MATCH-SURVEY.md` §5） |
| 4 | `F:\软件开发\TensorLab\third_party\runmat\runmat-vm\src\interpreter\runner.rs` | `:969` 主循环新增臂 | 主循环无臂 ⇒ 运行期直接 `unreachable`/静默 |
| 5 | `F:\软件开发\TensorLab\third_party\runmat\runmat-vm\src\interpreter\dispatch\mod.rs` | `:505-549` 之后新增同形 handler（未赋值 ⇒ 推 **0×0 张量**）；`:1820` `_ =>` 组核实 | 新指令的唯一执行点；占位必须 0×0 而非 `Num(0.0)` |
| 6 | `F:\软件开发\TensorLab\third_party\runmat\runmat-vm\src\call\builtins.rs` | `remap_instr_slots`（`:1057` 一带）加新指令 | 函数调用槽位重映射漏掉 ⇒ 新指令操作数指向错槽 |
| 7 | `F:\软件开发\TensorLab\third_party\runmat\runmat-vm\src\accel\graph.rs` | `:103` 一带把新指令归入既有 `mark_unknown` 语义组（或显式臂） | 加速图层漏掉 ⇒ 图与被解释路径语义分叉 |
| 8 | `F:\软件开发\TensorLab\third_party\runmat\runmat-vm\src\accel\fusion.rs` | `:120` 融合排除组加新指令 | 被误融合 ⇒ 字段赋值被当纯读折叠 |
| 9 | `F:\软件开发\TensorLab\third_party\runmat\runmat-vm\tests\plotting.rs` | **仅 `:1156` 一行断言串** + 该测试追加 identifier 断言 | 用户 09:23:33 一次性授权；改 message 必使旧断言失真 |

**不计入 census（不是任何 crate 的编译输入）**：
- `F:\软件开发\TensorLab\.tmp\k13\**\*.rs` —— 历史快照（实测含 `fname-fix-20261210\base\runner.rs`，与 `runmat-vm\src\interpreter\runner.rs` 同名不同物）；**它不是 crate 源**，census 不进，也不许被改。
- `F:\软件开发\TensorLab\.tmp\` 下其余目录、各 crate 的 `target\**`、`third_party\runmat\target\**`。

census 口径：r14 关窗后对上述 9 个绝对路径逐一比 `bytes + sha256`，与窗内逐步记录的三元组对账；出现第 10 个 crate 内 `.rs` 变化即视为事故并上报。

### 9.2 `plotting.rs` 改前基线（先记，改后须贴新三元组）

**`F:\软件开发\TensorLab\third_party\runmat\runmat-vm\tests\plotting.rs`**（绝对路径，`ABS_TESTS_EXISTS=True` 实测）—— **56,926 B / LF 1276 / CR 0 / `bbc60b56064e0b302f6c50458ee60b44a61900df025128fb29ca69d556e06d89` / mtime 2006-07-24 09:21:28.000**（mtime 已被 third_party 统一抹平 ⇒ 跨版本只比 bytes+sha256，不比 mtime）。
被改对象：`#[test] fn invalid_axes_shaped_handle_member_access_reports_non_object()`（`:1143-1159`）里的 `:1156` 一行；输入在 `:1153`（`bad_axes_handle = 1049575; bad_axes_handle.Title = 'bad';`），`expect_err` 在 `:1154`，**均不动**。

### 9.3 断言改法（不降鉴别力）

```rust
    assert!(
        err.to_string().contains("无法执行赋值，因为类型为 double 的变量不支持使用点进行索引。"),
        "unexpected error: {err:?}"
    );
    assert_eq!(
        err.identifier(),
        Some("RunMat:structAssToNonStruct"),
        "unexpected id: {err:?}"
    );
```

- 逐字串：**34 字符 / 86 字节 / sha256 `819a547dd73a1c44d29737c35d41f28b9f8024815d94246ca079c3eb99de4b01`**（与 T-a 真值同串，非重新编排）。
- identifier 可用性已静态核过：`execute_source` 返回 `runmat_runtime::RuntimeError`（`runmat-vm\tests\support\mod.rs:41`，`use runmat_runtime::RuntimeError;` 在 `:5`），其 `identifier()` 返回 `Option<&str>`（`runmat-runtime\src\runtime_error.rs` 测试 `:110` 即 `assert_eq!(… .identifier(), Some("Acme:badsubscript"))`）。
- `mex` 链：`resolve.rs:23 fn mex(identifier, message) -> crate::runtime_error::semantic_error(...)`（`:24`）→ `semantic_error`（`runtime_error.rs:9-18`）取 `:` 后后缀并加当前命名空间（默认 `RunMat`）⇒ 传 `"structAssToNonStruct"` 得 `RunMat:structAssToNonStruct`，与今日 `mex("StoreMember", …)` 得 `RunMat:StoreMember` 同一机制（`emap` E1–E9 实测 id 均为 `RunMat:StoreMember`）。
- 禁用形态：`contains("不支持")`、`contains("类型为")`、只断言 `is_err()`、把断言改成 `!contains("StoreMember")`。

### 9.4 鉴别力双向必红（静态可判）与实测回填

- **旧断言在新代码下必红**：新代码 `:536`/`:542`/`:556` 三点全部改走统一 helper。**自采实测（09:31:19）**：扫 `F:\软件开发\TensorLab\third_party\runmat\**\*.rs` 共 `SCANNED_FILES=3273`，锚串 `StoreMember on non-object` `ACTUAL_N=4`，命中恰为 `runmat-runtime\src\object\resolve.rs:536`、`:542`、`:556` 与 `runmat-vm\tests\plotting.rs:1156` —— 与 Leader 09:30 独立扫描同结果（R27 推论：**没有第二个测试断言该串**，改动只让一个测试变红）。三点改完 ⇒ 该串在 crate 内 `ACTUAL_N=0`（窗内用 `CHECK-MSG-SINGLE-POINT.ps1` 的英文锚等价检查复核，期望 0）⇒ `contains("StoreMember on non-object")` 不可能命中。
- **新断言在旧代码下必红**：r12 锚实测同一输入（`emap` E1/E4 同路径族）产出 `id=[RunMat:StoreMember]` / `msg=[StoreMember on non-object]`，旧代码里没有任何中文常量 ⇒ 逐字串与 identifier 两条都不会命中。
- 上述两条写成报告里的固定句式，r14 后各贴一次实证（新代码下新断言绿 + 旧 exe 下新断言红，红的那次用 `cargo test` 原文行）。
- **扫描范围必须钉死（09:33 Leader 补）**：`ACTUAL_N` 只在 `F:\软件开发\TensorLab\third_party\runmat` 下、**路径含 `src\` 或 `tests\` 的 `*.rs`** 内统计（自采实测 `SRC_TESTS_SCANNED_FILES=3270` / `ACTUAL_N=4`）；**不含 `docs\`、`examples\`、`target\`、`.tmp\`**。
- **二进制那 24 处已独立复核（09:37:48）**：对 8 个 `exe-frozen\*.exe`（`DC88B52C`×2、`1A523765`、`BB986306`、`B68AA427`×2、`E223E4F4`、`88602334`）用 `FileStream` 8 MiB 分块 + 28 字节重叠的 ASCII 字节搜索，逐个 **`HITS=3`** ⇒ 24 处成立（非采信申报）。旁证意义：每个锚 exe 里该串恰 3 份，与「三个发射点（`:536`/`:542`/`:556`）各内联一份」吻合，但**它只是旁证，不是归属证据**（二进制里无法区分哪份属哪个臂）。
- **扫描根误设的后果**：`docs\` 目录本身就有命中（自采 `DOCS_HITS=58`：8 个 `docs\review\*\exe-frozen\*.exe` 二进制各 3 处 = 24；其余为本单自引文本，含 `PATCH-PLAN-R2.md` 自身 5 处、`RESOLVE-MSG-EMIT-MAP.md` 11 处、`SUPPLEMENT-EMPTY-CHAIN-AND-SCAN.md` 2 处、`TRUTH-AND-LAYERING.md` 1 处、`raw\*.out.bin` 3 件共 15 处）⇒ 那时 `ACTUAL_N` 会变成 58 而不是 0，**极易被误读成「还有第三处发射点」**。故扫描根只能是 `third_party\runmat`，且必须以 `src`/`tests` 下 `*.rs` 过滤。
- **工具事实（09:36 Leader 踩坑）**：对 `docs\` 做全树 `grep` 会 30 s 超时；`docs` 内的检索改「按文件名精确读」，`docs\` 全目录统计用 `[IO.Directory]::EnumerateFiles` + `ReadAllText` 逐文件数（本次 58 处即此法）。

### 9.5 落地顺序与时点（用户/Leader 约束）

1. **先实现、后改断言，同一窗（r14）**；禁止先改断言后改实现（会造出必然红的中间态）。
2. `plotting.rs` 只改 `:1156` 一行 + 追加 identifier 断言（同属该测试）；`:1149` 的 `LoadMember on non-object` 一字不动。
3. 测试输入、测试名、`#[ignore]`、删除测试：**全部禁止改动**。
4. 绿了必须贴 `cargo test -p runmat-vm --test plotting invalid_axes_shaped_handle_member_access_reports_non_object -- --nocapture` 的**原文行**，不许只写「通过」。
5. 待其他边界：空 `ObjectArray` 落 `:556` 后该测试之外的断言是否受影响——本单不动，仅登记。

### 9.6 命名空间风险（Leader 09:30 复核要求写进 §9）

`semantic_error`（`F:\软件开发\TensorLab\third_party\runmat\runmat-runtime\src\runtime_error.rs:9-18`）的 namespace 来自 `crate::context::legacy::error_namespace().unwrap_or_else(|| "RunMat".to_string())`，**不是硬编码**；同文件 `:104` 的测试名就叫 `semantic_errors_use_the_active_session_namespace`（`:104-117` 实测 `Acme:badsubscript` / `Acme:IndexOutOfBounds`）。⇒ 会话命名空间可被改变。

- **若 r14 实跑 `identifier()` 不等于 `RunMat:structAssToNonStruct`（例如变成 `<ns>:structAssToNonStruct`），那是发现，必须立即上报 Leader**：附实测 `identifier()` 原值、`err.to_string()` 全文、`err:?`。
- **绝对禁止**为了让它绿而把断言退化成 `contains("不支持…")`、`contains("类型为 double")`、`is_err()`、或删掉 identifier 那一条。降断言是「改尺子凑绿」，比红着更坏。
- 断言里 `Some("RunMat:structAssToNonStruct")` 是**目标值**，不是"大概值"；实际值不同就说明 message/id 对齐未达成，按三段式记账（已修：报/不报；未修：message 文本与 id 后缀）。
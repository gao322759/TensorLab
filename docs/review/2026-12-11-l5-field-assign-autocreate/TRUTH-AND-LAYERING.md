# TL-L5-FIELD-ASSIGN-AUTOCREATE — 真值 + 定层（只读取证，未改实现）

## 1. MATLAB R2026a 真值（脚本 F:\tl_tmp\fields\fa.m，2026-12-11 06:2x 实跑）

| 格 | 代码 | MATLAB 行为 | identifier / 备注 |
|---|---|---|---|
| FA1 | `S.a = 1`（S 未定义） | 自动建 1x1 struct，字段 `a`，值 double 1 | 无错误 |
| FA2 | `N.a.b = 1`（N 未定义） | 自动建嵌套 struct `N.a.b` | 无错误 |
| FA3 | `A(1).a = 1`（A 未定义） | 自动建 1x1 struct | 无错误 |
| FA4 | `A(1).a=1; A(2)=struct('b',2)` | 报错 `MATLAB:heterogeneousStrucAssignment` | 字段集不同才报；**纯增长未单独验证**（`A=struct('a',1); A(2)=struct('a',2)` 待重测） |
| FA5 | `x = 5; x.a = 1` | 报错 `MATLAB:structAssToNonStruct`（「类型为 double 的变量不支持使用点进行索引」） | CJK 正文因 PowerShell ANSI 解码成 mojibake，**id 是 ASCII、可信**；正文需 UTF-8 重取 |

## 2. TL（改前锚 `tensorlab-DC88B52C.exe`）同格现状（`raw\fb_tl.out.bin` 148 B，exit=0）

| 格 | TL 输出 | 判定 |
|---|---|---|
| FB1 `S.a = 1` | `ERRID=RunMat:UndefinedVariable` | **缺口**：MATLAB 成功，TL 报未定义 |
| FB2 `N.a.b = 1` | `ERRID=RunMat:UndefinedVariable` | **缺口** |
| FB3 `A(1).a = 1` | `ERRID=RunMat:UndefinedVariable` | **缺口** |
| FB5 `x = 5; x.a = 1` | `ERRID=RunMat:StoreMember` | 行为一致（都报错），id 名不同 |

复跑命令：`tensorlab.exe run F:\tl_tmp\fields\fb.m -TimeoutMs 90000`（捕获按 UTF-8 解码）。

## 3. 定层（根因，行号在被测文件 `runmat-vm\src\compiler\core.rs`）

- 赋值落点：`compile_mir_assign_from_slot` → `MirPlace::Member(base, member)` 分支 **:1311-1316**：
  `compile_mir_member_base_for_assignment(base,false)` → `LoadVar(value_slot)` → `StoreMemberOrInit(field)` → `emit_store_back_mir_member_chain`。
- 根因：`compile_mir_member_base_for_assignment` 的兜底臂 **:1823-1827**（`_ =>`，Local/Binding 基座）发的是 **`Instr::LoadVar(slot)`**（:1826），即「读一个可能未赋值的变量」；而未赋值的 slot 在
  `dispatch\mod.rs:479-497` 里命中 `slot_name == var_name` ⇒ 直接抛 `UndefinedVariable`（:492-495）。
- 对照：**同一文件里索引赋值（`A(i)=...`）不会撞这个问题**，因为 :1300 / :1776 发的是
  `Instr::LoadVarForIndexAssignment(slot)`，它在 `dispatch\mod.rs:522-542` 对未赋值 slot **返回空 0x0 tensor 占位**（:528-537）而不是报错。
  即：**「基座未赋值」这件事，索引赋值路径有专门指令，字段赋值路径没有**——这就是 FA1/FA2/FA3 失败的机器级原因。
- 嵌套成员本身是安全的（`:1812-1821` 用 `LoadMemberOrInit` / `LoadMemberDynamicOrInit`），坏的只有**根**。

## 4. 为什么本次没改代码（需要 Leader 裁决）

修法必须给「根基座」一个**能容忍未赋值的读取**，而占位值必须是**空 struct**（不是 0x0 tensor，否则 `StoreMemberOrInit` 会走 `RunMat:StoreMember` 报错，FB5 那条必须继续报错）：

- 方案 A（推荐语义、风险最高）：新增 `Instr::LoadVarForFieldAssignment(usize)`，仿 `LoadVarForIndexAssignment` 但占位为「0 字段 struct」。
  触及 `bytecode\instr.rs`（变体 + :410-413 的 uses/effect 匹配 + :481 附近 effect 表）、`interpreter\dispatch\mod.rs`（新臂）、`compiler\core.rs`（:1826 换成新指令）。
  **风险：新增枚举变体会让所有穷尽 `match Instr` 的地方（jit/native/accel 等）编译失败，而我此刻没有编译能力，无法在报清单前自证穷尽性。**
- 方案 B：不改指令集，在 `dispatch\object.rs:86-104` 的 `StoreMemberOrInit` 里把「0x0 空 tensor 基座」当作空 struct，
  并在 `:1826` 改发 `LoadVarForIndexAssignment`。改动小，但**会动 tensor 语义**（`A(1).a=1` 与 `[]` 加字段的边界要重验）。
- 方案 C：`MirPlace::Member` 在 MIR 层拆成「先建 struct 再赋值」，属于 HIR/MIR 改动，波及面更大。

→ 本单按卡片「只做取真值 + 定层」停手；**代码未改一个字节**。请裁决走 A/B/C 哪个，或本窗只放 cstyle 单。

## 5. 未覆盖（不得当不存在）

- FA4 的**纯增长**语义（字段集相同时 `A(2)=...` 是否允许）未单独验证。
- FA5 的 CJK 消息正文未取到干净 UTF-8（id 可信）。
- `ExpandedStruct`（`S.a=1; S(2).a=2` 的 1x2 struct 数组增长）未测。
- MATLAB 侧 `A(1).b = 2`（已存在 struct 加新字段）未测。

## 1b. 追加真值（2026-12-11 07:2x，R2026a；`raw\fb2_ml.out.bin` 193 B / `raw\fb3_ml.out.bin`）

**这一节推翻了两条既有前提，必须连同裁定一起重看。**

| 格 | 代码 | R2026a 实测 | 说明 |
|---|---|---|---|
| G1 | `x = []; x.a = 1` | **成功**：`class=struct`，`numel=1`，`fields=a`，`x.a=1` | 空 double **不是**报错，是被升级成 struct |
| G2 | `z = zeros(0,0); z.a = 1` | **成功**：`struct`，`fields=a` | 与字面量 `[]` 同 |
| G7 | `n = zeros(0,3); n.a = 1` | **成功**：`struct` | 非方零矩阵同样成功 |
| G5 | `c = ''; c.a = 1` | **成功**：`struct`，`fields=a` | 空 char 同样 |
| G6 | `k = {}; k.a = 1` | **成功**：`struct`，`fields=a` | 空 cell 同样 |
| G3 | `w = []; w(2) = 3` | `double` 1×2，值 `[0 3]` | 空值走**索引**赋值仍是 double 增长，不受本规则影响 |
| G4 | `y = 5; y.a = 1` | 报错 `MATLAB:structAssToNonStruct`，消息原文「无法执行赋值，因为类型为 double 的变量不支持使用点进行索引。」 | 非空的非 struct 才报错（UTF-8 已正确取到，替换掉此前 mojibake 版本） |
| FA8 | `B(1).a=1; B(2)=struct('b',2)` | 报错 `MATLAB:heterogeneousStrucAssignment`，消息「在不同结构体之间进行下标赋值。」 | 字段集不同才报；**FA7 纯增长成功**（`A=struct('a',1); A(2)=struct('a',2)` → numel=2） |
| FA9 | `C = struct('a',1); C.b = 2` | **成功**：`fields=a,b` | 已有 struct 加新字段合法 |

### 由此产生的两条语义订正（须 Leader 重裁，我不自行改设计）

1. **规则应表述为「`numel()==0` 的值加字段 ⇒ 变成 struct」**，而不是「未定义变量加字段 ⇒ 建 struct」。覆盖 `[]`、`zeros(0,0)`、`zeros(0,3)`、`''`、`{}` 五种空值。
2. **验收格里 `x=[]; x.a=1` 的判据写反了**：现卡 r1 写「须报错」，实测**必须成功变成 struct**。同理 `x=5; x.a=1` 才是「须报错」那条（`MATLAB:structAssToNonStruct`）。

### 对 A / B 的影响（据新证据重算）

- **B 的否决理由被推翻**：原否决理由「`x=[]; x.a=1` 在 R2026a 报错，0x0 占位无法区分从未定义与已定义为空」——实测两者在 MATLAB 里**结果相同**（都变 struct），所以「混同」不是缺陷，而是对齐。
- **A 单独实施会做错 FA6/G1**：`x=[]` 是已赋值变量，`LoadVar` 得 0×0 tensor，`StoreMemberOrInit` 仍报 `RunMat:StoreMember` ⇒ 与 MATLAB 不符。A 必须叠加「空值当空 struct」规则才完整。
- **A 与 B 的差别缩小**：两者都得在「空值 ⇒ struct」上做同一件事，区别只在指令层还是 `StoreMemberOrInit` 层。B 的改动面小（`object.rs:86-104` + `core.rs:1826` 换一个已有指令），且天然覆盖 `[]`；但 B 只覆盖 0x0，`zeros(0,3)`/`''`/`{}` 仍需在 `store_member` 里按 `numel()==0` 判。

## 2b. 硬门 4 / 硬门 5（2026-12-11 07:3x，只读 + MATLAB，未动 `.rs`、未跑 cargo）

### 硬门 5：形状真值（`raw\sh1_ml.out.bin` 571 B / `4cf6e033179c5b44e9460434d8d403eb54fbf62fc767cfca6ac7c90afb856a2a`）

五种空形态加字段后**全部是 `[1 1]` struct**，`isfield a=yes`、`fieldnames=[a]`、`numel=1`：

| 格 | 赋值前 | 赋值后 |
|---|---|---|
| SH1 | `[]`（double `[0 0]`） | `struct` **`[1 1]`** numel=1 fields=[a] |
| SH2 | `zeros(0,0)` | `struct` **`[1 1]`** fields=[a] |
| **SH3** | `zeros(0,3)`（`[0 3]`） | `struct` **`[1 1]`** ← **答案：不是 `[0 3]`** |
| SH4 | `''`（空 char） | `struct` **`[1 1]`** fields=[a] |
| SH5 | `{}`（空 cell） | `struct` **`[1 1]`** fields=[a] |
| SH6 | `zeros(0,3); v.a.b=1` | 外层 `struct [1 1]` fields=[a]，内层 `v.a` 也是 `struct [1 1]`（递归同规则） |
| SH7 | `struct('a',1); v.a=2` | 仍 `[1 1]` struct，值覆盖 |
| SH8 | `struct('a',1); v(1).a=5` | 仍 `[1 1]` |

⇒ 创建出来的 struct 形状固定 `[1 1]`，**不保留原空形状**。

### 硬门 4：`StoreMemberOrInit` 全调用点清单

**发射点（编译器，仅 `runmat-vm\src\compiler\core.rs`）3 处，全部是字段赋值路径，`EXPECT_N=3 ACTUAL_N=3`：**

| # | file:line | 所在函数 / 语义路径 |
|---|---|---|
| 1 | `compiler\core.rs:1314` | `compile_mir_assign_from_slot` → `MirPlace::Member`（多输出/临时槽赋值路径） |
| 2 | `compiler\core.rs:1789` | `compile_mir_assign_place`(带 `delete` 标志) → `MirPlace::Member`（普通赋值 place 路径） |
| 3 | `compiler\core.rs:1967` | `emit_store_back_mir_member_chain` → `MirPlace::Member`（**嵌套成员回写链**，`S.a.b=1` 的中间层） |

**执行点 2 处，共用同一实现（`EXPECT_N=2 ACTUAL_N=2`）：**

| # | file:line | 语义 |
|---|---|---|
| 1 | `runmat-vm\src\interpreter\dispatch\object.rs:86`（handler）→ `:95` 调 `obj_resolve::store_member_traced(..., allow_init=true, ...)` | 解释器路径 |
| 2 | `runmat-native-executor\src\execute\mutation.rs:199` → `runmat_runtime::object::resolve::store_member_traced(...)` | native-accel 路径 |

**实现单点**：`runmat-runtime\src\object\resolve.rs:575 store_member_traced` → `:582 store_member(...)`；`allow_init` 由调用点决定（`StoreMember` 传 `false`、`StoreMemberOrInit` 传 `true`）。
**结论：没有 MEX / subsasgn / struct 生长 等旁路发射点**（MEX 与 subsasgn 走 `StoreMember`/`setfield`，`allow_init=false`）。

### 2c. 【已作废：原文保留，订正见 §2c-ERRATA】设计上的一处新发现（直接影响写法，请复核）

`resolve.rs:529-533` **已经存在**一个 or-init 分支：

```rust
Value::Num(0.0) if allow_init => {
    let mut st = StructValue::new();
    st.fields.insert(field, rhs);
    Ok(Value::Struct(st))
}
```

即「默认槽值 `Num(0.0)` + allow_init ⇒ 建 struct」这条路**早就通了**，只是字段赋值路径在更早的 `LoadVar` 就抛了 `UndefinedVariable`，永远走不到这里。

由此最省且与你的裁决一致的做法：
- **新指令 `LoadVarForFieldAssignment(slot)`**：槽未赋值时推 **`Value::Num(0.0)`**（与 `vars.resize(..., Value::Num(0.0))` 的默认值一致），已赋值则正常 load；
- **谓词留在 store**：把 `:529` 那条从「仅 `Num(0.0)`」扩成「`allow_init && numel()==0`」，覆盖 `[]` / `zeros(0,3)` / `''` / `{}` 四种（`Num(0.0)` 天然满足）。`allow_init=false` 的老路径一字不动 ⇒ `subsasgn`/MEX 不受影响。
- 这样 `resolve.rs` 只改一处判据、`instr.rs`+`dispatch\mod.rs`+`core.rs:4276` 按普查表补，形状自然是 `[1 1]`（`StructValue::new()`），与硬门 5 真值一致。

### 2d. 报错格口径（回答你的提问）

`MATLAB:structAssToNonStruct` **不是我推断的，是 `err.identifier` 的原始输出**。`raw\fb3_ml.out.bin` 原行逐字：

```
G4 id=[MATLAB:structAssToNonStruct] msg=[无法执行赋值，因为类型为 double 的变量不支持使用点进行索引。]
```

同一行里 `msg` 是 `e.message`。两段都在 try/catch 内取，未做任何加工。

### 2c-ERRATA（2026-12-11 08:00 订正；原文按 R8-a 逐字保留在上）

**作废条目 1（方向级）**：上节「新指令推 `Value::Num(0.0)`」**作废**。理由（Leader 07:45 裁定，我复算认同）：`Num(0.0)` 与用户真写 `x = 0` 在值层同形（numel 都是 1），占位一旦用标量 0，`x=0; x.a=1` 就会与「未定义」同路静默建 struct，而 MATLAB 该格报错（§T-a 实测）。**改为：占位与 `LoadVarForIndexAssignment`（`dispatch\mod.rs:522-542`）完全相同的 0×0 张量 `Tensor::new(Vec::new(), vec![0,0])`。**

**作废条目 2（措辞级）**：上节「把 `:529` 那条从『仅 `Num(0.0)`』**扩成**『`allow_init && numel()==0`』」**作废**。正确写法是**替换**——原 `Value::Num(0.0)` 守卫整条去掉，换成 `allow_init && numel()==0` 的通用空值守卫，不是叠加；若保留标量 0 分支，`x=0; x.a=1` 仍会静默变 struct。

**仍然成立的**：`allow_init=false` 路径一字不动；谓词单点落 `StoreMemberOrInit`；shape 由 `StructValue::new()` 决定 ⇒ `[1 1]`。

**两句作废错话（原文引 + 紧跟订正）**
1. 原话：「`x=[]; x.a=1` 在 R2026a 报错」→ **订正**：R2026a 实测**成功**，`[]` 变 `struct [1 1]`（§3 成对真值 P1）。
2. 原话：「`x=[]; x.a=1` 须报错」→ **订正**：须**成功变 struct**；报错的是**非空非 struct** 的 `x=0` / `x=5`。

### T-a. 真 MATLAB 真值（`raw\ta1_ml.out.bin`，217 B / sha256 `c214a8c8e8b9e5111c78155fa68d945e8e4c0bc54d4b1521fe61d0de7ff67ae9`，采于 2026-12-11 07:47）

脚本 `F:\tl_tmp\fields\ta1.m`（490 B / sha256 `ba457d16e7417ff80fbf8ba4fa8819d758e87c77a9221d73fe6a90c8b87e1e1b`，ASCII-only），逐字：

```
TA1BEGIN
T1 id=[MATLAB:structAssToNonStruct]
T1 msg=[无法执行赋值，因为类型为 double 的变量不支持使用点进行索引。]
T2 OK class=struct numel=1
T3 id=[MATLAB:structAssToNonStruct]
TA1END
```

- T1 `x = 0; x.a = 1` ⇒ **报错**，`err.identifier` 原始值 `MATLAB:structAssToNonStruct`；
- T2 `u.a = 1`（未定义）⇒ **成功**，`struct numel=1`；
- T3 `x2 = 0.0; x2.b = 1` ⇒ 同 T1 报错。

**`ta1_ml.out.bin` 字节口径（补 Leader 07:59 要求；编码标签已按 08:07 订正）**：**ENC=UTF-8（无 BOM，首 8 字节 `54 41 31 42 45 47 49 4e` = `TA1BEGIN`）/ BYTES=217 / LF=6 / CR=6（CRLF）/ CHARS=165 / sha256 `c214a8c8e8b9e5111c78155fa68d945e8e4c0bc54d4b1521fe61d0de7ff67ae9`**。

**编码标签订正（原写「UTF-16 字符数=165」错误，作废）**：该 165 是**按 UTF-8 解码后的字符数**（.NET `string.Length`，本例全部为 BMP 字符故等于码点数），**不是 UTF-16**。证据三条：(a) 无 BOM（首两字节是 `0x54 0x41`，既非 `FF FE` 也非 `FE FF`）；(b) 217 为**奇数**，UTF-16 字节数必为偶数；(c) 字节分解**精确闭合**：139 个 ASCII 字符 ×1 B + 26 个非 ASCII 字符 ×3 B = **139 + 78 = 217 B**；若按 UTF-16LE 应为 165 × 2 = 330 B ≠ 217 B。**sha256 不受标签影响，只有标签错**——错误标签会诱导复核者拿错解码器、得出「sha 对不上」的假结论。

### T-a2. `u.a = 1`（未定义变量）四值真值基准

脚本 `F:\tl_tmp\fields\ua1.m`（240 B / sha256 `9da94038aa8ed0d7e5115b41adfc09ce7fe155854f3144e3d5358a45494ebe6e`），捕获 `raw\ua1_ml.out.bin` **88 B / ERR 0 B**（sha256 `f21f2e62d210cccb428ce15cb1f87cd37287810d8a8e38fea05181ffda832f3b`），采于 **2026-12-11 08:05:41.147**，`exit=0`，逐字：

```
UA1BEGIN
U1 class=struct size=[1  1] numel=1 isfield_a=1 fields=[a]
U2 u.a=1
UA1END
```

**四值**：`class=struct` / `size=[1 1]` / `numel=1` / `fields=[a]`（另 `isfield(u,'a')=1`、可读回 `u.a=1`）。这是「未定义变量加字段」的真值基准，逐格对 T2 用。

### T-b. 冻结锚 `B68AA427…` 上的当前 TL（`raw\tb_r12_ml.out.bin`，103 B，采于 2026-12-11 08:00:03.341–08:00:04.078）

**载体指纹（本轮现采，2026-12-11 07:59:20.900）**：路径 `docs\review\2026-12-11-l2-l7-lastwarn-wire\exe-frozen\tensorlab-B68AA427.exe`；**180,812,800 B / sha256 `b68aa42703101936808949e2143d5d64b30746312ed30d7edce4b5427c1ec08a` / mtime 2026-12-11 06:35:48.521** —— 与 Leader 给的 r12 锚三项全等，确系同一载体。

命令：`<锚> run "F:\tl_tmp\fields\ta1.m" -TimeoutMs 90000`，`exit=0`，stdout 逐字：

```
TA1BEGIN
T1 OK class=struct numel=1
T2 id=[RunMat:UndefinedVariable]
T3 OK class=struct numel=1
TA1END
```

stderr 13 B：`[VM 31.0 ms]`（仅耗时行）。

**判定（回答「既有缺陷还是死代码」）**

| 格 | MATLAB | r12 TL 现状 | `:529` 收窄的影响 | 性质 |
|---|---|---|---|---|
| T1 `x=0; x.a=1` | 报错 `MATLAB:structAssToNonStruct` | **静默建 struct**（`class=struct numel=1`） | 收窄后落 `:534` 报错 | **既有缺陷**；收窄是**「从错变对」**，须单列 |
| T3 `x2=0.0; x2.b=1` | 报错同 T1 | **静默建 struct** | 同上 | **既有缺陷**；**「从错变对」**，须单列 |
| T2 `u.a=1` | 成功 `struct numel=1` | `RunMat:UndefinedVariable` | 不受 `:529` 影响，由**新指令 0×0 占位**修 | **既有缺陷**；A 落地后**「从错变对」**，须单列 |

⇒ **`resolve.rs:529` 那条 `Value::Num(0.0) if allow_init` 不是死代码，是已触发的活缺陷路径**：r12 锚上 `x=0` / `x=0.0` 都被静默转成 struct。收窄是在修缺陷，**不能写成「不改变既有行为」**，必须按「从错变对」单列。

**本单缺陷计数 = 2，方向相反，各自单列，禁止合并成一句「对齐了」**

- **缺陷 ①（该报错处反而静默成功）**：T1/T3 —— `x=0` / `x=0.0` 上 TL 静默建 struct，MATLAB 报错。修法 = `:529` 收窄为 `allow_init && numel()==0`（**替换**，非扩成）。**单列「从错变对」，须给修前 r12 输出 + 修后输出成对**。
- **缺陷 ②（该成功处反而报错）**：T2 —— 未定义变量 `u.a=1` 上 TL 报 `RunMat:UndefinedVariable`，MATLAB 建 `struct [1 1] numel=1 fields=[a]`（§T-a2 四值）。修法 = 新指令 `LoadVarForFieldAssignment` 推 0×0 张量占位。**同样单列「从错变对」，与①分开记账**。

**message / identifier 对齐 —— 在本单范围内（Leader 08:05 明确不批准「另行排单」）**

本单验收原文即含「非空非 struct ⇒ 报错，**且 message 文本与 R2026a 对齐**」。因此：

1. **目标 message（逐字，取自 T-a raw）**：`无法执行赋值，因为类型为 double 的变量不支持使用点进行索引。`
2. **目标 identifier**：`RunMat:structAssToNonStruct`（项目惯例 `RunMat:` 前缀 + MATLAB 后缀；前缀不算缺陷，**后缀必须对上**，与既有 `RunMat:UndefinedVariable` 同构）。
3. **当前状态口径（不得写「已对齐」）**：
   - **已修（本单内）**：该报错的地方报错、该成功的地方成功（缺陷①②）。
   - **未修（挂本单遗留段，不推给别的单）**：message 文本与 id 后缀仍是 `RunMat:StoreMember` / 「StoreMember on non-object」，与①中目标值不一致。
4. 落地这句未修项时，**不许出现「因 ERRID 拆分族未闭环故另行处理」这类推走的措辞**；只能写「未修 + 目标字面值 + 待本单收口」。

### 3. 空值真值成对表（前值 + 后值）

补采脚本 `F:\tl_tmp\fields\sh2.m`（1,807 B / sha256 `ee2e227e58225f513cc5db7beafd90b23cbb102647ed278d0c861ac7be7304d4`），捕获 `raw\sh2_ml.out.bin` **800 B / ERR 0 B**，采于 **2026-12-11 08:01:14.377–08:01:24.889**，`exit=0`，MATLAB R2026a，逐字：

```
SH2BEGIN
P1_empty_literal before class=double size=[0  0] numel=0
P1_empty_literal after class=struct size=[1  1] numel=1 isfield_a=1 fields=[a]
P2_zeros00 before class=double size=[0  0] numel=0
P2_zeros00 after class=struct size=[1  1] numel=1 isfield_a=1 fields=[a]
P3_zeros03 before class=double size=[0  3] numel=0
P3_zeros03 after class=struct size=[1  1] numel=1 isfield_a=1 fields=[a]
P4_empty_char before class=char size=[0  0] numel=0
P4_empty_char after class=struct size=[1  1] numel=1 isfield_a=1 fields=[a]
P5_empty_cell before class=cell size=[0  0] numel=0
P5_empty_cell after class=struct size=[1  1] numel=1 isfield_a=1 fields=[a]
P6_nested_root before class=double size=[0  3]
P6_nested_root after class=struct size=[1  1] inner_class=struct inner_size=[1  1]
SH2END
```

- **`zeros(0,3)` 前值确为 `[0 3]`、后值 `[1 1]`** —— 硬门 5 那句问答的准确答案是「前 `[0 3]` → 后 `[1 1]`」，只给后值证明不了输入是 0×3；
- 五形态前值 class 依次 `double/double/double/char/cell`，**numel 全 0**；后值一律 `struct [1 1] numel=1 fields=[a]`；
- 嵌套 `zeros(0,3); v.a.b=1` 内外层均 `[1 1]`。

### 4. X3 message 字节指纹机械对撞（对 toolbox 独立采集点）
**取法与 locale**：`Get-Culture` = `zh-CN`，`$PSUICulture` = `zh-CN`，`[Text.Encoding]::Default` = `gb2312`；**解码用 `new UTF8Encoding($false)`**（MATLAB 输出是 UTF-8，与 ANSI/gb2312 无关）；对 `raw\fb3_ml.out.bin` 里 `G4 id=... msg=[...]` 那行用 `msg=\[(.*)\]\s*$` 取出括号内正文，`GetBytes` 后算 SHA256。采集时刻 **2026-12-11 07:52:00.821**。

**三项（本采集点）**
- `MSG_UTF8_BYTES=86`
- `MSG_CHARS=34`
- `MSG_SHA256=819a547dd73a1c44d29737c35d41f28b9f8024815d94246ca079c3eb99de4b01`
- 备用原始字节前 16 hex：`e697a0e6b395e689a7e8a18ce8b58be5`

**独立性口径（2026-12-11 08:05 订正，撤回旧表述）**：本采集点与 toolbox 那次是**同机、同 MATLAB R2026a、同 locale（zh-CN）、同脚本逻辑**的两次采集 ⇒ 只构成**可重复性**，**观测点仍为 n=1**，不构成「两个独立采集点」。旧表述「两个独立采集点确认」**作废**。独立性要求**条件不同**（不同 locale / 不同版本 / 不同机器 / 不同实现）且能解释差异来源；本项真正的第二观测点是 **r13 起跑后 platform 的交叉抽验**（不同人、不同脚本、不同时刻）。在此之前该 message 的结论是「单点可重复」，不是「双点确认」。

**locale 独立性声明**：`err.identifier`（`MATLAB:structAssToNonStruct`）是**纯 ASCII 常量，不受 locale 影响**；上表 `MSG_*` 三项只对「zh-CN locale 下这条中文 message 正文」成立，换 locale 则字节数/字符数/sha256 全变 —— 以后凡报 message 指纹，必须同时写 locale 取法与采集时刻。

### 5. 类型名插值真值（`int16` / `char` / `cell` / `string`，2026-12-11 08:25:17 采）

**Leader 08:24 裁决**：message 的分界不是「改几处」，而是 **MATLAB 按类型名插值、只有 identifier 统一**。本单 = Step A（只动 `:534-547` 数值非图形句柄分支，message 用类型名插值），`_ =>`（`:556`）与 Char/String/FuncHandle 一个字不动。

**补真值**（Leader 要求先取 `int16` 再动手）：脚本 `F:\tl_tmp\fields\ia1.m`（773 B / sha256 `886b1b1e861a5ba3d1e93a2894018fb9171667f8f16b00acb6829d0cc13501d7`），捕获 `raw\ia1_ml.out.bin` **506 B**（sha256 `3b66f00e3adfb4113c5c4a4ff396b1e1e2f4b271c3f32ebb12046a4ec869f744`）/ ERR 0 B，`exit=0`，逐字：

```
IA1BEGIN
I1 id=[MATLAB:structAssToNonStruct]
I1 msg=[无法执行赋值，因为类型为 int16 的变量不支持使用点进行索引。]
I2 id=[MATLAB:structAssToNonStruct]
I2 msg=[无法执行赋值，因为类型为 char 的变量不支持使用点进行索引。]
I3 id=[MATLAB:structAssToNonStruct]
I3 msg=[无法执行赋值，因为类型为 cell 的变量不支持使用点进行索引。]
I4 id=[MATLAB:noPublicFieldForClass]
I4 msg=[类 'string' 的属性 'a' 无法识别。]
IA1END
```

| 格 | 类型 | identifier | message 字符数 / UTF-8 B / sha256(UTF-8) |
|---|---|---|---|
| I1 | `int16` | `MATLAB:structAssToNonStruct` | 33 / 85 / `183b9bdbbfa14812ebb9f2dea7170bc1a1fa9f5380c745ef5937e067dab71eae` |
| I2 | `char` | `MATLAB:structAssToNonStruct` | 32 / 84 / `1a79e5a2dbc80a05d7cacde5987b42f17cc865b52229f95a5b602b608b73e183` |
| I3 | `cell` | `MATLAB:structAssToNonStruct` | 32 / 84 / `0ed51be954ba7c947c108c286eb3818494d90c7b7bc6dbb25df669db91cb9933` |
| I4 | `string` | **`MATLAB:noPublicFieldForClass`** | 24 / 42 / `ddbf38ef1e57226d9549bac2643398000733536bc49bc7279010cac16c3cf5e0` |
| （基准） | `double` | `MATLAB:structAssToNonStruct` | 34 / 86 / `819a547dd73a1c44d29737c35d41f28b9f8024815d94246ca079c3eb99de4b01` |

**结论 1（插值成立，且被字节数机械闭合验证）**：把类型名替换进去后长度完全自洽 —— `double`(6 ASCII) 34 字符/86 B vs `int16`(5 ASCII) 33 字符/85 B（差 1 字符 = 差 1 B）；`char`(4) / `cell`(4) 均 32 字符/84 B。三格 identifier 全为 `MATLAB:structAssToNonStruct`。
⇒ **数值分支（`Num`/`Int`）可以一次写对**：取值的 class name 插值，`double` 得目标串、`int16` 自动得 `int16` 串，不需要按类型写字面量分支。

**结论 2（Step B 的口径要改）**：`string` **不属于** `structAssToNonStruct` 族，走 `MATLAB:noPublicFieldForClass`（「类 'string' 的属性 'a' 无法识别。」）。⇒ Step B 若把 string 纳入，不能只靠「同一句插值」，须**另判族**；char/cell 与数值同族、只差类型名。

**采集方法订正（踩过一次，记下）**：`ProcessStartInfo` 未设 `StandardOutputEncoding` 时按控制台 ANSI（本机 `gb2312`/936）解码 MATLAB 的 UTF-8 输出，会得到 mojibake（首次采集即如此，已废弃并重采）。**必须显式 `$psi.StandardOutputEncoding=[Text.Encoding]::UTF8`**（含 stderr），再按 UTF-8 写盘、按 UTF-8 读回。（Leader 08:27 已给该坑留号 **112**；111 归 numeric 的 EOL 坑。）

### 6. `function_handle` 加字段真值（2026-12-11 08:27:49 采，回答 Leader「归哪族」）

脚本 `F:\tl_tmp\fields\fa2.m`（583 B / sha256 `13e392114fc0684416fab44064f00425f8140b36a783604c413f93358a06565f`），捕获 `raw\fa2_ml.out.bin` **447 B**（sha256 `5f48446309eb3ec943ceb7f98f14c0b7f132fc0cc47f7c0b0f6f32880404bbd9`）/ ERR 0 B，`exit=0`，逐字：

```
FA2BEGIN
F1 id=[MATLAB:structAssToNonStruct]
F1 msg=[无法执行赋值，因为类型为 function_handle 的变量不支持使用点进行索引。]
F2 id=[MATLAB:structAssToNonStruct]
F2 msg=[无法执行赋值，因为类型为 function_handle 的变量不支持使用点进行索引。]
F3 id=[MATLAB:structAssToNonStruct]
F3 msg=[无法执行赋值，因为类型为 function_handle 的变量不支持使用点进行索引。]
FA2END
```

- F1 `f=@sin; f.a=1`、F2 匿名函数、F3 `h.a.b=1`（嵌套成员）**三格同码同文**：id `MATLAB:structAssToNonStruct`，**43 字符 / 95 B / sha256 `cd19dc3cba6f02ed2ea5c7271393df2a401a93d9fc430e17a4a2506526049343`**，类型名 `function_handle`。
- **归族结论**：`function_handle` **与数值/`char`/`cell` 同族**（只差类型名，插值即可），**不属于** `string` 那个 `noPublicFieldForClass` 异族。
- **字节闭合**：以 `double` 34 字符/86 B 为基准，`function_handle`(15 ASCII) 替掉 `double`(6 ASCII) ⇒ +9 字符 / +9 B = **43 / 95**，与实测一致。

### 6b. 类型族划分（截至本轮实测，供 Step B 定界）

| 族 | identifier | message 句式 | 成员（已实测） |
|---|---|---|---|
| 主族（插值） | `MATLAB:structAssToNonStruct` | `无法执行赋值，因为类型为 <class> 的变量不支持使用点进行索引。` | `double` / `int16` / `char` / `cell` / `function_handle` |
| 异族 | `MATLAB:noPublicFieldForClass` | `类 '<class>' 的属性 '<field>' 无法识别。` | `string` |

**Step B 风险（实现侧）**：插值依赖 TL 的 class 名与 MATLAB 完全一致（`double` / `int16` / `char` / `cell` / `function_handle`）。若 TL 对某值内部 class 名不同（如整型保留 `int16` 还是统一 `double`），插值会自动产出**错的类型名**，必须逐类型核 `class()` 输出后再生效；未核过的类型不许写成已对齐。

### 7. 动态字段名赋值（`x.(f)=1`）真值 —— `object.rs:145 DynamicOrInit` 是否同族

Leader 08:43 要求：`:145` 也吃 `:529`，不得用「与 MATLAB 一致」推断，须补真值。脚本 `F:\tl_tmp\fields\df1.m`（1,044 B / sha256 `fd2d90f178149d9f138716910179f6d22ee8ccb3e55a80d6e6239c80190b176c`），捕获 `raw\df1_ml.out.bin` **364 B**（sha256 `5e8a1ec95858f21bb7ce7a776d5fa75f76e11262655a20a3417b5e0d1d9f648d`）/ ERR 0 B，`exit=0`，采于 **2026-12-11 08:45:25.488**，逐字：

```
DF1BEGIN
D1_before class=double size=[0  0] numel=0
D1 after class=struct size=[1  1] numel=1 isfield=1 fields=[a] val=1
D2_before class=double size=[1  1] numel=1
D2 id=[MATLAB:structAssToNonStruct]
D2 msg=[无法执行赋值，因为类型为 double 的变量不支持使用点进行索引。]
D3 after class=struct size=[1  1] numel=1 fields=[c]
DF1END
```

| 格 | 表达式 | 真值 |
|---|---|---|
| D1 | `x=[]; f='a'; x.(f)=1` | **成功**，前 `double [0 0] numel=0` → 后 `struct [1 1] numel=1 fields=[a] val=1` |
| D2 | `y=0; g='b'; y.(g)=1` | **报错** `MATLAB:structAssToNonStruct`，message 与静态格**同一串**（34 字符 / 86 B / `819a547d…de4b01`，已实测 `msg` 全等为 True） |
| D3 | `z=zeros(0,3); h='c'; z.(h)=1` | **成功**，后 `struct [1 1] numel=1 fields=[c]` |

**结论**：动态字段名路径与静态字段路径**语义完全一致**（空 ⇒ 建 struct；标量 0 ⇒ 报同一 id 与同一 message）⇒ `:529` 收窄 + 插值 message 同样适用于 `DynamicOrInit`，两者必须**同窗同改**，否则 `x.(f)=1` 与 `x.a=1` 会出现不一致（一个报中文 id、一个报英文）。

### 8. 「native 路径 vs 解释器路径」的可区分证据 —— 现状：**未拿到，故 n=1**

Leader 08:43 立规：「两次运行若其实走同一条路径，证明力等于一格；拿不出区分证据就照 n=1 写」。据实汇报：

- **native 入口链（已读源码定位）**：`runmat-core\src\generic_native\{compile,invoke,deopt,cache}.rs` + `runmat-jit\src\{tiering,compile,entry}\*`（tier-up / OSR 机制），**不是** CLI 开关，也不是 `Instr` 级开关。
- **可能可区分的痕迹字段**（源码存在，未验证是否为 CLI 可见）：`runmat-core\src\execution\types.rs:13 native_osr_transfers`、`:78 used_jit`；`runmat-core\src\session\config.rs:176` 有把 `native_osr_transfers` 打进统计串的行为。
- **未拿到**：命令行强制 native 的开关 / 环境变量（本次只找到 `RUNMAT_ACCEL_PROFILE`、`RUNMAT_FUSION_*`、`RUNMAT_WGPU_*` 等 **accelerate(wgpu)** 侧变量，属 GPU/融合，不等于 native-executor），也没有在 `tensorlab.exe run` 的 stderr 里看到 `used_jit` / `native_osr_transfers`（实测 stderr 只有 `[VM n ms]`）。
- ⇒ **报告按 n=1 写**：本单行为验证默认只覆盖解释器路径；native 侧「同改」目前是**源码级推断（D.3 的 `creation_policy` 链）**，不是实测。
- **窗后可行路径（建议给 Leader 选）**：用 Rust 侧测试面双跑 —— `runmat-core\tests\integration.rs:31/50` 已在断言 `used_jit`，可在同窗内加一格 `used_jit` 断言式探针（不改 `tests\` 现有文件，另建探针）；若 Leader 不许动测试，则 native 侧维持「未验证」并在报告单列。

### 9. 四条链 × 各一格真值（Leader 08:48：单点 ⇒ 爆炸半径是四条链）

| 链 | 探针（MATLAB R2026a） | id | message 字符/字节/sha256 | 来源 |
|---|---|---|---|---|
| `StoreMember`（静态，非 OrInit） | `w=5; w.a=1` | `MATLAB:structAssToNonStruct` | 34 / 86 / `819a547d…de4b01` | `fb3_ml.out.bin` G4 |
| `StoreMemberOrInit`（静态，allow_init=true） | `x=0; x.a=1`；`y=5; y.a=1` | 同上 | 34 / 86 / `819a547d…de4b01` | `ta1_ml.out.bin` T1、`fb3_ml.out.bin` G4 |
| `StoreMemberOrInit` + 空值 | `x=[]; x.a=1` | **无错** | —（成功建 struct） | `fb3_ml.out.bin` G1/G2 |
| `StoreMemberDynamic`（动态，非 OrInit） | **`w=5; f='a'; w.(f)=1`** | `MATLAB:structAssToNonStruct` | 34 / 86 / `819a547d…de4b01` | **`df2_ml.out.bin` E2（本轮新采）** |
| `StoreMemberDynamicOrInit` | `x=[]; f='a'; x.(f)=1`（成功）/ `y=0; g='b'; y.(g)=1` / **`y=5; g='b'; y.(g)=1`** | 空值无错；非空同 id | 34 / 86 / `819a547d…de4b01` | `df1_ml.out.bin` D1、D2；**`df2_ml.out.bin` E1（本轮补的唯一缺口格）** |

**本轮补采**：脚本 `F:\tl_tmp\fields\df2.m`，捕获 `raw\df2_ml.out.bin` **330 B**（sha256 `76ec6b04b5c13ca877c278e2a48d01942b713cac1feae17c9c5de76d941418f5`）/ ERR 0 B，`exit=0`，采于 **2026-12-11 08:48:52.835**，逐字：

```
DF2BEGIN
E1_before class=double size=[1  1] numel=1
E1 id=[MATLAB:structAssToNonStruct]
E1 msg=[无法执行赋值，因为类型为 double 的变量不支持使用点进行索引。]
E2 id=[MATLAB:structAssToNonStruct]
E2 msg=[无法执行赋值，因为类型为 double 的变量不支持使用点进行索引。]
DF2END
```

**结论（回应「四格 message 是否同串」）**：静态非 OrInit / 静态 OrInit / 动态非 OrInit / 动态 OrInit **四格的 id 与 message 完全同串**（34 字符 / 86 B / `819a547d…de4b01`，逐格实测 sha 相等）⇒ **`store_member` 单点内部不存在「按链分叉」**，无新缺陷；这也反证「`:534-547` 一处改完，四条链同时对齐」成立。
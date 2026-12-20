# match 面普查：新增 `Instr::LoadVarForFieldAssignment` 的爆炸半径

> 开工前置（硬门）· Leader 2026-12-11 06:55 裁定选 A 后要求先出本表。采于 06:56，**未改任何 `.rs`**。
> 扫描范围：`third_party\runmat` 全仓（排除 `target\`）。

## 0. 方法与口径

- 自动扫描：对每个 `.rs` 用「`match` 关键字 → 配对花括号切片 → 切片内含 `Instr::` 才算」提取 match 块，再在块内找 `^\s*_(=>|\s*if\b)` 判兜底。
- 规模：**含 `Instr` 的 match 块 88 个，分布 15 个文件**；其中 **无兜底 30 个**、**带兜底 58 个**。
- 口径局限（必须说清）：① 这是**文本级**扫描，不是 rustc 的穷尽性判定；② 嵌套在闭包/宏里的 `match` 可能被算进外层块；③ `if let` / `matches!` 不参与穷尽性，未计入；④ 「兜底」只判形态，**兜底具体走什么语义必须逐个读代码**（下表已读）。

## 1. 无兜底（30 个）：新增变体会**编译失败** ⇒ 安全，编译器会逼我补

关键两个：

| 文件:行 | 内容 | 为什么必须补 |
|---|---|---|
| `runmat-vm\src\bytecode\instr.rs:398` | `match self {`（130 个 `Instr::` 臂，无 `_`） | 指令的 `uses()/effect()` 模型；`:410-413` 把 `LoadVar(_) | LoadVarForIndexAssignment(_) | StoreVar(_)` 归为一组 ⇒ 新变体必须并进这个或相邻组，否则栈/贪心调度算错 |
| `runmat-vm\src\interpreter\runner.rs:969` | `match bytecode.instructions[pc].clone() {`（126 臂，无 `_`） | 解释器主循环，缺臂直接编译失败 |

其余 28 个全部在 `runmat-vm\src\compiler\core.rs`（`:701/1132/1259/1291/1379/1764/1837/1838/1958/1995/2039/2078/2080/2475/2504/2535/2562/2619/2659/2758/2776/2807/2848/3109/3155/3290/3349/4022`），都是编译器内部按 `Instr` 形态取数的辅助 match，同样会因缺臂而编译失败。

## 2. 带兜底（58 个）：漏臂**不报错**，必须逐个判「新变体落到兜底会不会走错语义」

按危害排序（只列与「一条 load 类指令」真正相关的；`tests\fusion_gpu.rs` 那 24 处是测试构造，兜底无害，不展开）：

| 文件:行 | 兜底实体 | 新变体落到兜底会怎样 | 结论 |
|---|---|---|---|
| `runmat-vm\src\compiler\core.rs:4276` | `match &instr { Instr::LoadVar(id) | Instr::LoadVarForIndexAssignment(id) | Instr::StoreVar(id) => {登记 var_types...} , _ => {} }` | **新变体不进 `var_types`**，`alloc_var` 相关类型推断会漏登记 ⇒ 静默错语义 | **最高危，必须显式加进这一组** |
| `runmat-vm\src\interpreter\dispatch\mod.rs:387` | 4 个兜底：`:388` `_ if indexing::dispatch_indexing(..)`、`:402` `_ if object::dispatch_object(..)`、`:405` `_ if arithmetic::dispatch_arithmetic(..)`、`:1820` `_ => Ok(None)` | 落 `Ok(None)` = 「本层不处理」⇒ 新指令进不了通用路径，运行期表现可能是未处理指令/空过 | **必须显式加臂（就加在 `LoadVar`/`LoadVarForIndexAssignment` 臂旁）** |
| `runmat-vm\src\interpreter\dispatch\object.rs:15` | `_ => Ok(false)` | 返回 false = 不由 object 层处理，本身安全（但若新指令语义要与 `StoreMemberOrInit` 联动，顺序要确认） | 可接受，需在改后确认一次 |
| `runmat-vm\src\accel\graph.rs:90` | 多处 `_ => self.mark_unknown()` / `_ => Type::Unknown` / `:1122 _ => vec![AccelGraphTag::Elementwise]` | 加速图推断成 Unknown ⇒ 放弃融合，**属保守退化，不产生错误结果** | 可接受；**但 `:1122` 的 `Elementwise` 兜底要确认不会把 load 当逐元素运算参与融合** |
| `runmat-vm\src\bytecode\compile.rs:319`、`:663` | `_ => false` / `_ => None` | 两个 21 臂的形态判定函数，兜底=「不是这种形态」，对 load 类指令语义上正确 | 可接受 |
| `runmat-vm\src\call\builtins.rs:1058`、`:1186` | `_ => ...`（27/21 臂） | 与 nargin/workspace 相关；load 类不参与 | 可接受 |
| `runmat-core\src\session\compile.rs:1406/1456/1498/1586` | `_ => {}` / `_ => return None` | 会话级扫描器，漏掉只是少一条信息 | 可接受，但要在报告里点名 |
| `runmat-core\src\workspace\emit.rs:315` | `_ => {}` | 同上 | 可接受 |
| `runmat-vm\src\compiler\core.rs:1807` | `match base { ... _ => { let slot = mir_place_slot(base)?; emit(LoadVar(slot)) } }` | **这就是本单要改的那一处**（`:1823-1827`）。改法：把 `_` 臂里 `:1826` 的 `Instr::LoadVar(slot)` 换成 `Instr::LoadVarForFieldAssignment(slot)` | 目标点，不是风险点 |

## 3. 选项 A 的落地清单（下一步，等窗）

1. `bytecode\instr.rs`：`:37` 旁加变体；`:410-413` 并进 load 组；若 `:481` 附近有显式 effect 表也要补。
2. `interpreter\dispatch\mod.rs`：`:505-549` `LoadVarForIndexAssignment` 臂**旁**加 `LoadVarForFieldAssignment` 臂，语义 = 未赋值 slot 推「0 字段 struct」占位，已赋值则正常 `load_var`。
3. `compiler\core.rs`：`:1826` 换指令；`:4276` 把新变体并进 `LoadVar | LoadVarForIndexAssignment | StoreVar` 那一组。
4. 其余 28 个无兜底站点由编译器逼补（预期 0 到数处，视变体是否参与那些形态判定）。
5. 回归边界（验收已定）：FB1/FB2/FB3 成功；FB5 `x=5; x.a=1` 仍 `RunMat:StoreMember`；新增 `x=[]; x.a=1` 须报错（**MATLAB 真值待取**）。

## 4. 未覆盖（不得当不存在）

- 文本扫描无法覆盖**宏展开**生成的 `match`（若有 `instr_dispatch!` 之类宏，需人工 grep 宏名）。
- 未对 58 个兜底站点逐个**读全**（已读 9 个高危/相关，其余按「与 load 无关」判定，依据是臂数与语义形态，**属推定**）。
- `nargout`/`nargin` 单（`builtins.rs:390-394`）也在同一 crate，改窗若合并需重新普查一次。

## 5. 逐行表（58 行，Leader 升级一）：判定类型只许三种

`EXPECT_N=58 ACTUAL_N=58`（由脚本对 58 行逐行断言，`equal=True`、`unclassified=0`）

分布：**已读全 47 / 类型排除 10 / 推定未验 1**。

| # | 文件:行 | 判定类型 | 依据 | 结论 |
|---|---|---|---|---|
| 1 | `runmat-core\src\session\compile.rs:1406` | 已读全 | 兜底 `_ => {}`：函数 id 重映射，未列出即不改 | 安全 |
| 2 | `runmat-core\src\session\compile.rs:1456` | 已读全 | 兜底 `_ => {}`：函数句柄绑定重写 | 安全 |
| 3 | `runmat-core\src\session\compile.rs:1498` | 已读全 | 兜底 `_ => {}`：cellfun/arrayfun 字面量探测 | 安全 |
| 4 | `runmat-core\src\session\compile.rs:1586` | 已读全 | 兜底 `_ => return None`：只认 `LoadString|LoadCharRow` 当句柄字面量；新 load 变体不得被当字面量 | 安全 |
| 5 | `runmat-core\src\tests.rs:3443` | 已读全 | 兜底 `_ => None`：测试里只找 `DeclareGlobalNamed`，新变体落到 None 无影响 | 窗后单测/探针覆盖 |
| 6 | `runmat-core\src\tests.rs:3453` | 已读全 | 兜底 `_ => false`：测试里只认 `StoreVar|StoreLocal` | 窗后单测/探针覆盖 |
| 7 | `runmat-core\src\workspace\emit.rs:315` | 已读全 | 兜底 `_ => {}`：只认 `StoreVar|StoreLocal` 取 slot | 安全 |
| 8 | `runmat-vm\src\accel\graph.rs:90` | 已读全 | 外层兜底 `_ => self.mark_unknown()`（保守放弃融合）；另 3 条 `_` 在内层 shape/type match，不接 Instr；:1122 `_ => vec![Elementwise]` 需窗后探针复核 | 需窗后探针 |
| 9 | `runmat-vm\src\bytecode\compile.rs:319` | 已读全 | 兜底 `_ => false`：形态判定否定 | 安全 |
| 10 | `runmat-vm\src\bytecode\compile.rs:663` | 已读全 | 兜底 `_ => None`：形态判定否定 | 安全 |
| 11 | `runmat-vm\src\bytecode\compile.rs:5159` | 已读全 | 测试断言里兜底 `_ => false`（找 CreateStructLiteral） | 窗后单测/探针覆盖 |
| 12 | `runmat-vm\src\bytecode\compile.rs:5174` | 已读全 | 测试断言里兜底 `_ => false`（找 CreateObjectLiteral） | 窗后单测/探针覆盖 |
| 13 | `runmat-vm\src\bytecode\compile.rs:6296` | 已读全 | 测试 filter_map 兜底 `_ => None`（找 IndexCell/IndexCellList end_offsets） | 窗后单测/探针覆盖 |
| 14 | `runmat-vm\src\bytecode\compile.rs:6348` | 已读全 | 测试 filter_map 兜底 `_ => None`（找 StoreIndexCell end_offsets） | 窗后单测/探针覆盖 |
| 15 | `runmat-vm\src\call\builtins.rs:1058` | 已读全 | 兜底 `_ => {}`：workspace 指令扫描，未列出即不处理 | 安全 |
| 16 | `runmat-vm\src\call\builtins.rs:1186` | 已读全 | 兜底 `_ => {}`：同上 | 安全 |
| 17 | `runmat-vm\src\compiler\core.rs:1168` | 类型排除（scrutinee 不是 Instr 的位置） | scrutinee=`effect`（生命周期 effect 值），非 Instr | 与本变体无关（穷尽性不在 Instr 上） |
| 18 | `runmat-vm\src\compiler\core.rs:1494` | 类型排除（scrutinee 不是 Instr 的位置） | scrutinee=`&call.callee`（callee 类型），非 Instr | 与本变体无关（穷尽性不在 Instr 上） |
| 19 | `runmat-vm\src\compiler\core.rs:1807` | 类型排除（scrutinee 不是 Instr 的位置） | scrutinee=`base`（`MirPlace`）——**本单的改点**，不是 Instr 的穷尽匹配 | 与本变体无关（穷尽性不在 Instr 上） |
| 20 | `runmat-vm\src\compiler\core.rs:2198` | 类型排除（scrutinee 不是 Instr 的位置） | scrutinee=`values.len()`（usize），非 Instr | 与本变体无关（穷尽性不在 Instr 上） |
| 21 | `runmat-vm\src\compiler\core.rs:2213` | 类型排除（scrutinee 不是 Instr 的位置） | scrutinee=`value`（MirRvalue），非 Instr | 与本变体无关（穷尽性不在 Instr 上） |
| 22 | `runmat-vm\src\compiler\core.rs:2217` | 类型排除（scrutinee 不是 Instr 的位置） | scrutinee=`op`（二元/一元运算枚举），非 Instr | 与本变体无关（穷尽性不在 Instr 上） |
| 23 | `runmat-vm\src\compiler\core.rs:2243` | 类型排除（scrutinee 不是 Instr 的位置） | scrutinee=`op`，非 Instr | 与本变体无关（穷尽性不在 Instr 上） |
| 24 | `runmat-vm\src\compiler\core.rs:3319` | 类型排除（scrutinee 不是 Instr 的位置） | scrutinee=`component`（MirIndexComponent），非 Instr | 与本变体无关（穷尽性不在 Instr 上） |
| 25 | `runmat-vm\src\compiler\core.rs:3950` | 类型排除（scrutinee 不是 Instr 的位置） | scrutinee=`operand`（MirOperand），非 Instr | 与本变体无关（穷尽性不在 Instr 上） |
| 26 | `runmat-vm\src\compiler\core.rs:3986` | 类型排除（scrutinee 不是 Instr 的位置） | scrutinee=`&constant.value`，非 Instr | 与本变体无关（穷尽性不在 Instr 上） |
| 27 | `runmat-vm\src\compiler\core.rs:4276` | 已读全 | **最高危**：`LoadVar|LoadVarForIndexAssignment|StoreVar => {登记 var_types}` 后 `_ => {}`；新变体落 `_` 就不进 var_types | 必改 |
| 28 | `runmat-vm\src\interpreter\dispatch\arithmetic.rs:27` | 已读全 | 外层兜底 `_ => Ok(false)`=不由算术层处理（安全）；`:188`/`:234` 为闭包内层 | 安全 |
| 29 | `runmat-vm\src\interpreter\dispatch\indexing.rs:1264` | 推定未验 | 只读了 `Index` 臂头，**外层兜底臂实体未读全**（另 4 条 `_` 疑为闭包内层）；列为窗后行为观测点 | 窗后行为观测点 |
| 30 | `runmat-vm\src\interpreter\dispatch\mod.rs:387` | 已读全 | **次高危**：4 条兜底（indexing/object/arithmetic 条件臂 + `:1820 _ => Ok(None)` 空过）；必须显式加臂 | 必改 |
| 31 | `runmat-vm\src\interpreter\dispatch\object.rs:15` | 已读全 | 兜底 `_ => Ok(false)`=不由 object 层处理 | 安全 |
| 32 | `runmat-vm\src\interpreter\runner.rs:852` | 已读全 | 兜底 `_ => None`：只为 `StoreVar` 取 global_aliases 快照 | 安全 |
| 33 | `runmat-vm\src\interpreter\runner.rs:856` | 已读全 | 兜底 `_ => None`：只为 `StoreLocal` 取 global_aliases 快照 | 安全 |
| 34 | `runmat-vm\src\runtime\globals.rs:120` | 已读全 | 兜底 `_ => {}`：只同步 `DeclarePersistent` 槽位 | 安全 |
| 35 | `runmat-vm\tests\fusion_gpu.rs:1804` | 已读全 | 测试 helper：`Instr::StoreVar(..) => Some(..), _ => None`；24 处结构全同（23 处逐字相同 + 1 处变量名 i） | 窗后单测/探针覆盖 |
| 36 | `runmat-vm\tests\fusion_gpu.rs:1821` | 已读全 | 测试 helper：`Instr::StoreVar(..) => Some(..), _ => None`；24 处结构全同（23 处逐字相同 + 1 处变量名 i） | 窗后单测/探针覆盖 |
| 37 | `runmat-vm\tests\fusion_gpu.rs:2024` | 已读全 | 测试 helper：`Instr::StoreVar(..) => Some(..), _ => None`；24 处结构全同（23 处逐字相同 + 1 处变量名 i） | 窗后单测/探针覆盖 |
| 38 | `runmat-vm\tests\fusion_gpu.rs:2071` | 已读全 | 测试 helper：`Instr::StoreVar(..) => Some(..), _ => None`；24 处结构全同（23 处逐字相同 + 1 处变量名 i） | 窗后单测/探针覆盖 |
| 39 | `runmat-vm\tests\fusion_gpu.rs:2182` | 已读全 | 测试 helper：`Instr::StoreVar(..) => Some(..), _ => None`；24 处结构全同（23 处逐字相同 + 1 处变量名 i） | 窗后单测/探针覆盖 |
| 40 | `runmat-vm\tests\fusion_gpu.rs:2233` | 已读全 | 测试 helper：`Instr::StoreVar(..) => Some(..), _ => None`；24 处结构全同（23 处逐字相同 + 1 处变量名 i） | 窗后单测/探针覆盖 |
| 41 | `runmat-vm\tests\fusion_gpu.rs:2325` | 已读全 | 测试 helper：`Instr::StoreVar(..) => Some(..), _ => None`；24 处结构全同（23 处逐字相同 + 1 处变量名 i） | 窗后单测/探针覆盖 |
| 42 | `runmat-vm\tests\fusion_gpu.rs:2392` | 已读全 | 测试 helper：`Instr::StoreVar(..) => Some(..), _ => None`；24 处结构全同（23 处逐字相同 + 1 处变量名 i） | 窗后单测/探针覆盖 |
| 43 | `runmat-vm\tests\fusion_gpu.rs:2643` | 已读全 | 测试 helper：`Instr::StoreVar(..) => Some(..), _ => None`；24 处结构全同（23 处逐字相同 + 1 处变量名 i） | 窗后单测/探针覆盖 |
| 44 | `runmat-vm\tests\fusion_gpu.rs:2698` | 已读全 | 测试 helper：`Instr::StoreVar(..) => Some(..), _ => None`；24 处结构全同（23 处逐字相同 + 1 处变量名 i） | 窗后单测/探针覆盖 |
| 45 | `runmat-vm\tests\fusion_gpu.rs:2752` | 已读全 | 测试 helper：`Instr::StoreVar(..) => Some(..), _ => None`；24 处结构全同（23 处逐字相同 + 1 处变量名 i） | 窗后单测/探针覆盖 |
| 46 | `runmat-vm\tests\fusion_gpu.rs:2813` | 已读全 | 测试 helper：`Instr::StoreVar(..) => Some(..), _ => None`；24 处结构全同（23 处逐字相同 + 1 处变量名 i） | 窗后单测/探针覆盖 |
| 47 | `runmat-vm\tests\fusion_gpu.rs:2896` | 已读全 | 测试 helper：`Instr::StoreVar(..) => Some(..), _ => None`；24 处结构全同（23 处逐字相同 + 1 处变量名 i） | 窗后单测/探针覆盖 |
| 48 | `runmat-vm\tests\fusion_gpu.rs:2954` | 已读全 | 测试 helper：`Instr::StoreVar(..) => Some(..), _ => None`；24 处结构全同（23 处逐字相同 + 1 处变量名 i） | 窗后单测/探针覆盖 |
| 49 | `runmat-vm\tests\fusion_gpu.rs:3018` | 已读全 | 测试 helper：`Instr::StoreVar(..) => Some(..), _ => None`；24 处结构全同（23 处逐字相同 + 1 处变量名 i） | 窗后单测/探针覆盖 |
| 50 | `runmat-vm\tests\fusion_gpu.rs:3206` | 已读全 | 测试 helper：`Instr::StoreVar(..) => Some(..), _ => None`；24 处结构全同（23 处逐字相同 + 1 处变量名 i） | 窗后单测/探针覆盖 |
| 51 | `runmat-vm\tests\fusion_gpu.rs:3275` | 已读全 | 测试 helper：`Instr::StoreVar(..) => Some(..), _ => None`；24 处结构全同（23 处逐字相同 + 1 处变量名 i） | 窗后单测/探针覆盖 |
| 52 | `runmat-vm\tests\fusion_gpu.rs:3391` | 已读全 | 测试 helper：`Instr::StoreVar(..) => Some(..), _ => None`；24 处结构全同（23 处逐字相同 + 1 处变量名 i） | 窗后单测/探针覆盖 |
| 53 | `runmat-vm\tests\fusion_gpu.rs:3693` | 已读全 | 测试 helper：`Instr::StoreVar(..) => Some(..), _ => None`；24 处结构全同（23 处逐字相同 + 1 处变量名 i） | 窗后单测/探针覆盖 |
| 54 | `runmat-vm\tests\fusion_gpu.rs:3754` | 已读全 | 测试 helper：`Instr::StoreVar(..) => Some(..), _ => None`；24 处结构全同（23 处逐字相同 + 1 处变量名 i） | 窗后单测/探针覆盖 |
| 55 | `runmat-vm\tests\fusion_gpu.rs:3831` | 已读全 | 测试 helper：`Instr::StoreVar(..) => Some(..), _ => None`；24 处结构全同（23 处逐字相同 + 1 处变量名 i） | 窗后单测/探针覆盖 |
| 56 | `runmat-vm\tests\fusion_gpu.rs:3898` | 已读全 | 测试 helper：`Instr::StoreVar(..) => Some(..), _ => None`；24 处结构全同（23 处逐字相同 + 1 处变量名 i） | 窗后单测/探针覆盖 |
| 57 | `runmat-vm\tests\fusion_gpu.rs:3970` | 已读全 | 测试 helper：`Instr::StoreVar(..) => Some(..), _ => None`；24 处结构全同（23 处逐字相同 + 1 处变量名 i） | 窗后单测/探针覆盖 |
| 58 | `runmat-vm\tests\fusion_gpu.rs:4192` | 已读全 | 测试 helper：`Instr::StoreVar(..) => Some(..), _ => None`；24 处结构全同（23 处逐字相同 + 1 处变量名 i） | 窗后单测/探针覆盖 |

### 5.1 推定未验（原样保留，不许改写成类型排除）

- `runmat-vm\src\interpreter\dispatch\indexing.rs:1264`：只读了 `Index` 臂头，**外层兜底臂实体未读全**（另 4 条 `_` 疑为闭包内层）；列为窗后行为观测点

### 5.2 类型排除的判定依据（10 行，逐行给 scrutinee）

- `runmat-vm\src\compiler\core.rs:1168`：scrutinee=`effect`（生命周期 effect 值），非 Instr
- `runmat-vm\src\compiler\core.rs:1494`：scrutinee=`&call.callee`（callee 类型），非 Instr
- `runmat-vm\src\compiler\core.rs:1807`：scrutinee=`base`（`MirPlace`）——**本单的改点**，不是 Instr 的穷尽匹配
- `runmat-vm\src\compiler\core.rs:2198`：scrutinee=`values.len()`（usize），非 Instr
- `runmat-vm\src\compiler\core.rs:2213`：scrutinee=`value`（MirRvalue），非 Instr
- `runmat-vm\src\compiler\core.rs:2217`：scrutinee=`op`（二元/一元运算枚举），非 Instr
- `runmat-vm\src\compiler\core.rs:2243`：scrutinee=`op`，非 Instr
- `runmat-vm\src\compiler\core.rs:3319`：scrutinee=`component`（MirIndexComponent），非 Instr
- `runmat-vm\src\compiler\core.rs:3950`：scrutinee=`operand`（MirOperand），非 Instr
- `runmat-vm\src\compiler\core.rs:3986`：scrutinee=`&constant.value`，非 Instr

## 6. 机械复核法（Leader 升级二）：两道互不替代的证据

### 6.1 无兜底 30 处 —— 交给 rustc 的 E0004

- 落码后先跑 `cargo check -p runmat-parser -p runmat-vm -p runmat-core`（**占窗，必须在窗内做，`cargo check` 也写 `target\`**）。
  - **硬约束（Leader 2026-12-11 07:01 追加）**：`cargo check` / `cargo test` 与构建窗**共用 `target\`**，窗外执行会撞 `Blocking waiting for file lock on build directory`（r13 首次起跑即因此中止、改以 R13-b 重跑）。⇒ **窗外一律不跑任何 `cargo check`/`cargo test`**，本节的 E0004 首检只能在窗内或窗后单独做。
- **期望 E0004 恰好 30 个**（与 §1 的无兜底表一一对应），修复后 **0 个**。
- 断言写法：把 `cargo check` 输出里 `error[E0004]` 的 `file:line` 抽出来，与 §1 的 30 个 `file:line` 做集合比对：
  - 子集成立且**一一对应** ⇒ 通过；
  - **出现表外的 `file:line`** ⇒ 说明文本扫描漏了 match 块（宏展开/嵌套），**必须先把 §1 补全再报**，不许直接补代码了事；
  - **表内有 `file:line` 没报 E0004** ⇒ 说明我误判为「无兜底」，要回去看它到底有没有 `_`。
- 首次报错清单（含每个 E0004 的 `file:line` 与 rustc 原文前两行）要**原样贴进本报告 §6.3**。

### 6.2 带兜底 58 处 —— 交给 §5 逐行表 + 窗后探针

- 编译器不会替我发现漏臂，只能靠 §5 的逐个判定；`必改` 两处（`compiler\core.rs:4276`、`dispatch\mod.rs:387`）由代码审查确认。
- 窗后行为探针（每个观测点一格）：FB1/FB2/FB3 建 struct 成功、FB5 仍 `RunMat:StoreMember`、新增 `x=[]; x.a=1` 报错；另加一格「struct 字段赋值后再读回」确认 `var_types` 登记正确（防 `core.rs:4276` 漏进 `_`）。

### 6.3 首次 E0004 清单（窗内填）

（待填：窗内 `cargo check` 首次报错的 `file:line` 全量清单）

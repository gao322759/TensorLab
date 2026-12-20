# FILENAME 单 · 修复施工单（只出方案，未动一行码）

生成：2026-12-09 22:00 · numeric-core-lead
对应单：`TL-L2-FILENAME-FUNC-VISIBILITY`
状态：**方案待 Leader 批；动码排在 CHAR（runtime）落地并跑完 compare 之后**（Leader 21:55 ③：一次构建只进一个行为改动）
配套：`CENSUS.md`（三清单）、`.tmp\k13\census\*`（raw）

---

## 0 先更正我自己的一句话（必须放在最前）

我在 21:5x 给你的消息里写「**未改任何源码**；前置普查一项都未落盘」。**前半句不准**。

**事实**：树里**已经存在 B1 的代码**，而且注释里直接写着本单编号：

```rust
// runmat-core\src\session\compile.rs:717-736
// TL-L2-FILENAME-FUNC-VISIBILITY (B1): the file stem is the only callable identity
// MATLAB grants an m-file. Record every declaration that must not leak into the
// session-wide name table (all but "first declaration whose leaf name == file stem").
if private_owner_scope.is_none() && !is_class_source {
    ...
    if !(is_first && leaf == stem) { out.loose_hidden_names.insert(name.clone()); }
}
```
以及字段声明 `compile.rs:252-257`（`pub loose_hidden_names: HashSet<String>`）。

**准确表述应为**：
- 我**本轮**（21:30 之后）没改任何源码；
- 但树里**早就有 B1 的一部分实现**，我上一句「未改任何源码」会让读者以为「这块从未开工」，**这是错的**；
- 该代码的**作者我未核实**（不能因为注释带本单编号就认定是我写的），我**不作归属声称**；
- 该代码**是否在冻结 exe `BB986306…79DE` 里**，我**未核实**（exe 早于本轮的判断需要检出信息，我拿不到）。

⇒ 结论：本单**不是「从零开工」**，是「**B1 已落一半、需要补齐并验证**」。下面按这个事实写。

---

## 1 缺陷定位（层归属 + 行号 + 文件 sha256）

### 1.1 层归属判定：**L2（内核 runtime 的名字解析/注册），不是 L3 interpreter**

| 环节 | 位置 | 归属 |
|---|---|---|
| 可见性集合生成 | `runmat-core\src\session\compile.rs:717-736`（`loose_hidden_names`） | 组合/注册阶段（runmat-core session） |
| 名字表结构 | `runmat-vm\src\bytecode\program.rs:162-193`（`resolve_name` / `insert_replacing_name`） | L2（runmat-vm 注册表） |
| 私有作用域解析 | `program.rs:166-176`（`resolve_name_in_private_scope`，键 `"{owner}.__private__.{name}"`） | L2 |
| 解析器消费点 | `runmat-vm\src\interpreter\runner.rs:674-692` | L2 侧闭包，**interpreter 只是调用者** |

**判定依据**：interpreter（L3）**没有自己的名字表**——它只是安装一个 resolver 闭包（`runner.rs:674`），真正的解析在 `FunctionRegistry`（`program.rs`）。改 interpreter 只能改「谁先谁后」，改不了「谁能被看见」。
⇒ **结论：归 L2。** 与任务书「不得用只在 toolbox 层打补丁绕过内核名字解析」一致：本方案不碰 `.m`、不碰 toolbox。

### 1.2 被审文件的指纹（供复核者对齐）

| 文件 | BYTES | sha256 |
|---|---|---|
| `runmat-core\src\session\compile.rs` | 71,532 | `27DA42032D11C19D1733CA51D75F7D17E4A3ABD8F35DECDFA884881D15DD074D` |
| `runmat-vm\src\bytecode\program.rs` | 32,482 | `8D3B639359950970FDB9544EDDE4E269B02C85C89186BAA429CACCEAC0EDD5AC` |
| `runmat-vm\src\interpreter\runner.rs` | 92,170 | `22C529FBBDF8B614EAE429E97196881DB5C4BE32035406890EAB07F213119C6A` |
| `runmat-vm\src\layout.rs` | 22,252 | `404322AEABEA155178D7D0AE56080AB7F366FED89F8A5AADBD853A8BBCFB5E17` |

---

## 2 机制现状：为什么 B1 只落了一半

已存在三段逻辑，串起来看缺口非常清楚：

1. **生成**（`compile.rs:717-736`）：松散源文件里，除「首个声明且叶名 == 文件 stem」之外，**全部**记进 `loose_hidden_names`。
2. **并入**（`compile.rs:960-963`）：`private_companion_function_names.extend(loose_hidden_names)`。
3. **只挡 session 表**（`compile.rs:1245-1266`）：
   - `:1246` `persist_function = source_id == primary_source_id && !private_companion_function_names.contains(display_name)`
   - `:1247` **`execution_registry.insert_replacing_name(function.clone())` —— 无条件**，被隐藏的名字照样进 execution 表的 `names`
   - `:1257-1259` 注释原文：`A name is published into the session-wide table only when its declaration belongs to the primary source. A missing entry hides the name (over-strict direction) instead of publishing it, so no fallback here can widen the visible set.`

4. **解析**（`runner.rs:674-692`）：
   - 先 `resolve_name_in_private_scope(active_function.private_owner_scope, name)`
   - 再 **回落全局** `registry_for_function_resolver.resolve_name(name)` ← **命中的正是 `:1247` 无条件发布的那一份**

**⇒ 缺口 = 第 4 步的全局回落**。`loose_hidden_names` 只把名字挡在 **session 表**外，**没挡 execution 表**；而跨文件调用在**同一次执行**里走的恰是 execution 表 ⇒ 缺陷仍在。
**⇒ 这也解释了为什么「B1 写完了但缺陷没消失」**：改动方向对，落点少了后半截。

---

## 3 两个候选方案（我推荐 A，但不替 Leader 选）

### 方案 A（推荐）：把「松散文件的 local」接进已有的 private-scope 机制

- 做法：对 `private_owner_scope.is_none()` 的松散源，给该文件一个**合成 owner 域**（复用 `compile.rs:225-244` `qualify_private_companion_functions` 已经在用的 `synthetic_private_function_name(owner, leaf)`），local 以 `"{owner}.__private__.{leaf}"` 注册；`FunctionBytecode.private_owner_scope`（`program.rs:55`）填该 owner。
- 同步：`:1247` 对 `loose_hidden_names` 成员**不进 `names` 表**（只进 `functions` 表，保证函数体可取）。
- 为什么推荐：**复用现成机制**（`private/` 目录已经这样工作），不新增解析期状态；`runner.rs` 一行不改；语义与 MATLAB「file-local」最接近。
- 代价/风险：合成域命名必须与 `private/` 的**不冲突**；`qualify_companion_functions`（`:123-131`，把 dot-free 名字直接改成 qualified）与它**同时作用于松散源**，两者顺序必须写清，否则名字被改两次。

### 方案 B（备选，diff 更小）：解析期守卫

- 做法：`execution_registry` 保留名字，但附一个「名字 → 声明 source」的映射；`runner.rs:686` 的回落处，仅当「命中函数与调用方 `source_id` 相同」或「命中函数是文件 stem 身份」时才接受。
- 为什么备选：改动集中在 1 个函数，但**引入新的解析期状态**，且要保证 `feval`/`cellfun`/句柄路径同样受约束（否则只堵直调，句柄旁路仍开）。
- 风险：`feval`/`cellfun`/匿名句柄的调用链里，**当前活动函数**未必是被调函数的同文件（`runner.rs:675` 的 `current_active_semantic_function`），守卫写错会**误杀合法调用**（假阳），这是任务书第 2 条明确禁止的。

> 两方案都**不改** `.m`、不改用例、不改容差；**都不碰** `toolbox` 层。

---

## 4 验收格（Leader 21:55 三条 → 可执行判据）

| # | Leader 的验收 | 可执行判据 | 证据形态 |
|---|---|---|---|
| 1 | 3 个 docs 调用方转报错 | 改后跑 `cell_m9.m` / `za12_body_bisect.m` / `za14_stack_which.m`，三格 **exit≠0** 且 identifier = `RunMat:UndefinedFunction` | 每格 raw（stdout/stderr 字节 + 三元组），三个调用方共 3 组 |
| 2 | 产品树 compare 零变化 | `toolbox_compare` FAIL=0 且 **KNOWN/WARN 计数与改前完全一致**（不自造新 WARN） | compare 报告三元组 + 计数对比表 |
| 3 | 71 个 local 名仍可在文件内调用 | 抽 6 个含 local 的 `toolbox` 文件（清单 B 前 6 个），各跑一例「同文件内调 local」，**必须成功且值不变** | 6 组 raw + 改前后逐值对照 |
| 4（我加） | a 布局不回归 | 只有 `fnA.m` 时 `fnA(3)` = **103** | 1 组 raw |
| 5（我加） | g5 布局结论 | `fnA.m` + `zb_dup.m` 并存时 `fnA(3)`：返 103 ⇒ (i) 重名后者胜自动消解；仍 503 ⇒ (i) 独立存在、另开单 | 1 组 raw + 一句结论（**不许推断收尾**） |
| 6（我加） | 分层门 | `cargo run -p xtask -- layers` 违规边 = 0，附原文 | 命令原文 + 输出原文 |
| 7（我加） | 假阳对照 | 3 个**本来合法**的调用格（跨文件调**主函数**）改后仍成功 | 3 组 raw |

**改前基线一律用冻结 exe `BB986306…79DE` 实跑**，不从源码推算、不采信自述。

---

## 5 动码顺序（等 Leader 放行后）

1. 先跑**改前 7 类格**的基线并落盘（含三元组）——**基线必须在改码前取完**，否则改前值拿不到。
2. 实现方案 A（或 Leader 裁 B），**只改 §1.1 表里那 4 个文件**，且先 `xxx.new` + 自检 + 原子替换。
3. 构建（独占窗口）→ 跑 §4 全部 7 类格 → 判。
4. 任一类回落性失败：**回滚该文件**，不留半成品（本夜已有 `E0609` 教训）。
5. 报告落 `docs\review\2026-12-09-l2-filename-func-visibility\REPORT.md`，四段输出。

---

## 6 明确不做（防走样）

- **不改**那 15 个 docs 文件、不改成同 stem、不归档（Leader 21:55 ② 已裁 (b)：原样保留，作负向对照）。
- **不改**任何用例 / 期望值 / 阈值 / 容差；新增测点先报 Leader。
- **不在 toolbox / `.m` 层打补丁**。
- **不并** K13 的 358 处同名主函数（已转 platform 定号）。
- **不动** `execution_registry` 以外表的语义；`session_registry` 的既有「over-strict 方向」注释**不改写**（它是本修的依据，不是障碍）。

---

## 7 未验证项（不得当已解决）

1. B1 代码**是否在冻结 exe `BB986306…79DE` 里**——未核实（缺检出信息）。
2. 方案 A 的合成 owner 域与 `qualify_companion_functions`（`:123-131`）的**作用顺序**——只读推导，未实跑验证。
3. `feval` / `cellfun` / 匿名句柄路径是否**同源受约束**——未核；这是方案 B 的主要风险，方案 A 亦须单独验。
4. `:1247` 无条件发布是否**另有他处依赖**（例如持久化/重载路径）——见 §8(b) 已核到 8 处；**是否还有第 9 处**仍未全树核。

---

## 8 追加（2026-12-09 22:0x · 应 Leader 22:07 ④ 要求，只补可核材料，不动码）

### 8.0 三条更正与口径（Leader 22:07 ②③ 订正）

- **B1 不在 HEAD**：`git show HEAD:…compile.rs`（HEAD=64ac33b，1780 行）搜 `TL-L2-FILENAME-FUNC-VISIBILITY` = **0**、`loose_hidden_names` = **0**；`third_party\runmat` 下 **31** 个 dirty 条目，`compile.rs` 为 ` M`。⇒ 本文所有引用均对**工作树**成立，**不对 HEAD 成立**。
- **exe 是否含 B1**：`compile.rs` mtime `2026-12-09 07:02:16.911` < exe 构建 `08:44:36.129`。**这是推断，不是结论**——未反编译、未实测，**不得当已知**。
- **路径订正（本文后半段一律用全路径）**：
  - `third_party\runmat\runmat-vm\src\interpreter\runner.rs`（**不是** `runmat-vm\src\runner.rs`，该文件不存在）
  - 注册表 `program.rs` = `third_party\runmat\runmat-vm\src\bytecode\program.rs`；`third_party\runmat\runmat-execution\src\identity\` 下另有一个同名文件，**本方案不涉及**。
- **另发现 v2 注释**：`runmat-core\src\session\compile.rs:1160-1164` 原文含 `TensorLab fork (TL-L2-FILENAME-FUNC-VISIBILITY, v2)`，` :1182-1192` 建 `remap_primary_sources`（按 **source_id** 判、不是按名字）。⇒ 树里是 **B1(v1 名字集) + v2(source 集)** 两段，非一段。

### 8.1 (a) A 方案与 `qualify_companion_functions` 的作用顺序（原文行号）

**执行顺序（同一函数内，自上而下）** —— 函数 `compose_loose_project_async`，`runmat-core\src\session\compile.rs:664-749`：

| 步 | 行号 | 原文/动作 |
|---|---|---|
| 1 | `:697` | `let mut body = program.body;` |
| 2 | `:698-700` | `private_owner_scope = source.is_private.then(‖ function_owner_scope_from_qualified_name(…))` |
| 3 | `:708-711` | class 源 → `qualify_companion_classdefs` |
| 4 | **`:712-716`** | `else if private_owner_scope.is_none() { if let Some(qualified) = source.function_qualified_name() { **qualify_companion_functions(&mut body, qualified);** } }` |
| 5 | **`:717-736`** | B1：读取**已被第 4 步改过**的 `name`，取 `leaf = name.rsplit('.').next()`，`if !(is_first && leaf == stem) { out.loose_hidden_names.insert(name.clone()) }` |
| 6 | `:737-746` | `out.extend_body(body, …)` |

**`qualify_companion_functions` 自己的语义**（`compile.rs:123-131`）：
```rust
fn qualify_companion_functions(stmts: &mut [runmat_parser::Stmt], qualified_name: &str) {
    for stmt in stmts {
        if let runmat_parser::Stmt::Function { name, .. } = stmt {
            if !name.contains('.') { *name = qualified_name.to_string(); }   // ← 整名替换为同一个字符串
        }
    }
}
```
**注意**：不是替换成 `qualified.<leaf>`，而是把文件内**所有** dot-free 函数改成**同一个** `qualified_name`。

**⇒ 由此得到两条静态结论（均为推论，需实测）**：
1. **`leaf == stem` 在多声明文件里失去区分度**：若 `qualified` 末段 == stem，则第 2 个及之后的声明 leaf 也 == stem，只剩 `is_first` 在区分。
2. **over-strict 风险**：被隐藏的那些声明，其字符串与主函数**同名** ⇒ `:1206` / `:1246` 的 `contains(&display_name)` 会**连主函数一起挡掉**（即主函数不进 session 表）。这与 v2 注释自述的「missing entry hides the name (over-strict direction)」是同一方向，但**触发条件不同**（这里是同名碰撞，不是缺条目）。
3. **对 A 方案的约束**：A 若引入 synthetic owner 域，**必须先按原始名判 leaf，再改名**（或把第 4 步改成 `qualified.leaf`），否则合成域会把同名碰撞带进去，A 的成功无法与 B 区分。
4. 另一条 compose 路径（indexed，`:598-660`）**只在 `:643` 调 `qualify_companion_functions`，没有 B1 块** ⇒ 两条路径顺序**不对称**，A 方案落地时需同时对齐，否则修一条漏一条。

### 8.2 (b) `:1247` 的依赖点（已核到 8 处，全路径）

**写入侧（谁往 execution registry 里塞）**
1. `runmat-core\src\session\compile.rs:1144` — `let mut execution_registry = session_registry.clone();`（起点＝session 表快照）
2. `runmat-core\src\session\compile.rs:1247` — `execution_registry.insert_replacing_name(function.clone());` **无任何过滤**
3. `runmat-core\src\session\compile.rs:1256` — `execution_registry.names.insert(name.clone(), new_id);`（`name_remaps` 循环内，**同样无过滤**；对应的 session 侧过滤在 `:1264`）
4. `runmat-core\src\session\compile.rs:1269-1271` — `bytecode.function_registry = execution_registry;` / `bytecode.bound_functions = …` / `bind_semantic_function_references(bytecode);`
5. `runmat-vm\src\call\builtins.rs:1155` — `merged.insert_replacing_name(function);`（另一处合并点）

**读取侧（谁会把 hidden 名解析出来 → 改动必须同时覆盖）**
6. `runmat-vm\src\interpreter\runner.rs:686` — `registry_for_function_resolver.resolve_name(name)`（本文所述的全局回落）
7. `runmat-vm\src\bytecode\program.rs:233-237` — `impl FunctionNameResolver for FunctionRegistry` → `fn resolve_function`，即把 `names` 直接交给 `runmat_runtime::call::descriptor`（**runtime 侧解析也走同一张表**）
8. `runmat-core\src\session\run.rs:261/262/298/308` — 运行前对 `compiled_registry` 的名字解析（含 `leaf_name` 回退与 `candidate` 遍历）
   另有 `runmat-core\src\session\compile.rs:1210/1458/1595/1616`、`runmat-core\src\executable\unit.rs:172`、`runmat-core\src\generic_native\invoke.rs:232` 亦读 `names`。

**⇒ 结论**：`loose_hidden_names` 只作用在 `:1206`/`:1264` 两处 session 侧判定；要让「跨文件调 local」失败，最小充分集至少含 **`:1247` + `:1256` + 上述读取侧 6/7/8** 的对齐，**只改 `:1247` 不够**。

### 8.3 新增「未验证」项（并入 §7，不替代）

5. **「运行时解析确实走 execution 表而非 session 表」未实测**——`runner.rs:663` 传的是 `&function_registry`，其来源我未逐层回溯到 `bytecode.function_registry`；在无构建的前提下，这是**静态推断**。
6. `:1256` 的 `name_remaps` 是否覆盖 loose 源（`current_registry` 是 bytecode 自带表，与 loose 源在何时合并）——未核。
7. §8.2 第 5 条 `builtins.rs:1155` 与本节 `:1247` 的**先后关系**——未核。

---

## 9 追加（2026-12-09 22:1x · 应 Leader 22:12 ②③）

### 9.1 v2 单列成节（不与 v1 混写）

Leader 22:12 ② 要求单列。以下**全部是原文**（工作树，非 HEAD）：

```rust
// runmat-core\src\session\compile.rs:1160-1164
// TensorLab fork (TL-L2-FILENAME-FUNC-VISIBILITY, v2): a function declared by a composed
// sibling file must stay invisible from other files. `bytecode.source_id` was set at
// :1060 and every function received a concrete source id at :1061-1066, so the predicate
// below is total: `None` is unreachable and is deliberately NOT treated as "primary"
// (that would make the visible set wider than MATLAB's).
```
```rust
// compile.rs:1187-1192
let mut remap_primary_sources: HashMap<runmat_hir::FunctionId, bool> = HashMap::new();
for function in current_registry.functions.values() {
    if let Some(new_id) = remap.get(&function.function).copied() {
        remap_primary_sources.insert(new_id, function.source_id == primary_source_id);
    }
}
```

**v1 / v2 对照表**

| | v1（名字集） | v2（source 集） |
|---|---|---|
| 载体 | `loose_hidden_names: HashSet<String>`（`:252-257`）→ 并入 `private_companion_function_names`（`:960-963`） | `remap_primary_sources: HashMap<FunctionId, bool>`（`:1187`） |
| 判据 | **名字字符串**是否在隐藏集里（`:1206`、`:1246`、`:1264` 三处 `contains`） | **`function.source_id == primary_source_id`**（`:1190`） |
| 生成时机 | 解析期逐文件扫描（`:717-736`） | remap 期逐函数判定（`:1188-1192`） |
| 已知缺陷 | 受 §8.1 同名碰撞污染（改了名之后再判 leaf） | 不依赖名字，**结构性免疫同名碰撞** |
| 覆盖面 | 只管 loose 源 | 对**所有** composed 源生效（predicate 自称 total） |

**⇒ 对 A 方案的直接影响（这条是可核的取舍依据，不是我拍脑袋）**：
A 若要「合成 owner 域」，其可见性判定应**复用 v2 的 `source_id` 判据**，而不是再造一份名字集。理由：v2 判据**不看名字**，因此 §8.1 里「多声明文件同名碰撞把主函数一起挡」的风险对它不成立；反过来，若 A 沿用 v1 的名字路径，就等于把 §8.1 的坑再引一次。
**我不替 Leader 选 A/B**，这里只给「若选 A 该复用哪一段」的依据。

### 9.2 【未验证·阻断性】「`:663` 与 `:674` 是否同一张表」——**同源已闭合，阻断项转移到另两处**

Leader 22:12 ③ 的质疑成立：原 §8.3 ⑤ 只写「静态推断」，没证明两者同源。现逐层回溯，**四跳全文**：

| 跳 | 位置 | 原文 |
|---|---|---|
| 创建（唯一） | `runmat-vm\src\interpreter\runner.rs:639` | `let function_registry = Arc::new(bytecode.function_registry());` |
| 第 1 次共享 | `runner.rs:642` | `let registry_for_function_invoker = Arc::clone(&function_registry);` |
| 第 2 次共享（闭包内 shadow） | `runner.rs:648` | `let function_registry = Arc::clone(®istry_for_function_invoker);` |
| `:663` 用的就是它 | `runner.rs:663` | `&function_registry,`（上表第 3 跳的 shadow 变量） |
| resolver 那份 | `runner.rs:672` | `let registry_for_function_resolver = Arc::clone(&function_registry);`（第 1 跳的 `Arc`） |

⇒ **`:663` 与 `:674/686` 是同一个 `Arc` 的两次 `clone`，指向同一份表**；该表唯一创建点是 `:639` 的 `bytecode.function_registry()`。**「不同源」的担忧可以排除**。
⇒ 向上再一跳：`compile.rs:1269` `bytecode.function_registry = execution_registry;` ⇒ 该表 ≡ `execution_registry`，即 `:1247` 无条件发布的那一张。**三跳闭合**。

**但阻断性不能整条摘掉**，剩余风险精确改挂到这里——`bytecode.function_registry` 全仓共 **8 处赋值**：

| # | 位置 | 赋值 | 解析前是否可能覆盖 |
|---|---|---|---|
| 1 | `runmat-core\src\session\compile.rs:1168` | `= session_registry.clone()` | 仅 `current_registry` 为空时走（`:1167` 早退分支），与主路径互斥 |
| 2 | `runmat-core\src\session\compile.rs:1269` | `= execution_registry` | **主路径**，即本次缺陷所在 |
| 3 | `runmat-vm\src\call\builtins.rs:1159` | `= merged`（`:1155` `merged.insert_replacing_name(function)`） | **未核** ← 第二个组装点 |
| 4 | `runmat-vm\src\program_execution.rs:177` | `= registry.clone()` | **未核** ← 第三个组装点 |
| 5 | `runmat-vm\src\interpreter\runner.rs:313` | `= function_registry.clone()` | 同表回写，不引入新表 |
| 6 | `runmat-static-analysis\src\frontend.rs:339` | 分析期 | 非执行期 |
| 7 | `runmat-core\src\executable\portable.rs:169` | `= FunctionRegistry::default()` | portable 解码路径 |
| 8 | `runmat-core\src\session\run.rs:1340` | `self.function_registry = function_registry_after_success` | session 侧表，非 bytecode |

**⇒ 阻断项状态**：原「`:663`/`:674` 是否同源」= **已闭合（静态，四跳原文）**；新阻断项 = **第 3、4 两处组装点是否在解析前覆盖主路径那张表**，未核。
**⇒ 运行期实测仍缺**：以上全是静态读码，无一次运行期观测；按团队条款，**静态闭合 ≠ 实测**，故本条整体仍标 **【未验证·阻断性】**，不并入「待核」。

### 9.3 状态标记订正

- §8.3 ⑤ 由「未实测」升级为 **【未验证·阻断性·部分闭合】**：同源部分已由 §9.2 四跳原文闭合；剩余为第 3、4 组装点。
- §7 / §8.3 其余 6 项**仍单列，不收口**。

---

## 10 追加（2026-12-09 22:2x · 应 Leader 22:19 ④：整表覆盖 vs 逐条插入）

> 编号说明：Leader 要求「作为 §9.3 单列」，但 §9.3 已被「状态标记订正」占位，为免交叉引用失效，本项落 **§10**，并在 §9.3 指明。

### 10.1 结论先行

Leader 的订正**成立**：`builtins.rs:1159` 与 `program_execution.rs:177` **不是「另一张表」，是对同一字段的整表覆盖写**。
但两处的**来源语义不同**，因此不能合成一句话——

| 位置 | 形态 | 基座来源 | 对 hidden 名的影响 |
|---|---|---|---|
| `runmat-vm\src\call\builtins.rs:1137-1160` | **merge（保基座）** | `:1139 let mut merged = parent_registry.clone();` | **取决于 parent 是谁**（见 §10.2） |
| `runmat-vm\src\program_execution.rs:145-186` | **重建（换来源）** | `:153` 从 serialized envelope 反序列化 | 取决于**打包时**用的是哪张表 |

### 10.2 `builtins.rs` 路径：方向判定（两个方向互斥，必须查清）

原文：`:1138 eval_registry = bytecode.function_registry.clone()` → `:1139 merged = parent_registry.clone()` → `:1155 merged.insert_replacing_name(function)`（只插 eval 单元自己的函数）→ `:1159 bytecode.function_registry = merged`。

⇒ **`:1155` 不是重建表，是把 eval 单元的函数追加到一个以 parent 为基座的克隆上。** 因此：

- **分支 A（parent = 执行表）**：hidden 名在基座里本来就有 ⇒ 覆盖后**仍在** ⇒ 缺口方向**不变**，A 方案的收益论证**成立**；
- **分支 B（parent = session 表）**：session 表已被 `:1206`/`:1264` 过滤 ⇒ hidden 名**消失** ⇒ 缺口**自动闭合**，A 的收益论证**作废**。

**时序**：该函数在 **eval 执行期**被调用（动态工作区 eval 路径），晚于 `:1247`（compile 期）。但因 `:1139` 是**克隆 parent 而非新建**，**晚调用不构成「把 :1247 插进去的名字覆盖掉」**——这是 Leader 问的「若之后」那一支的真实答案：**不是节点先后问题，而是基座来源问题**。

**当前取证程度**：
- 实参在 `:668-675`（`compile_dynamic_workspace_eval(builtin, &source, &frame.names, **function_registry**, source_id, requested_outputs)`），形参声明 `:832`，源头是 `:658` 的 `} = request;` 解构字段；
- runner 侧 `:663` 传给 builtins 的正是 §9.2 已证「同一个 `Arc`」的那份执行表；
- ⇒ **静态强推 = 分支 A（方向不变）**；但 **request 字段的构造处未逐行核** ⇒ 仍标 **【未验证】**，不写成结论。

### 10.3 `program_execution.rs` 路径：与 `:1247` 无先后关系

原文：`:146-152` 取 `ExecutableComponentKind::FunctionRegistry` 组件 → `:153 serde_json::from_slice(®istry_payload.bytes)` → `:176-178` 覆盖 `bound_functions` / `function_registry` / `layout` → `:180-185` 按 `entrypoint_kind` 分派。

⇒ 这是**worker/envelope 模式**：表来自**序列化件**，与 `:1247` 没有「之前/之后」这种关系，只取决于**打包那张表时的时点**。普通 in-process `run` 不走此路。
⇒ 对 A 方案的直接影响：**若产品主路径是 in-process，则此路可不计入 A 的收益论证**；具体走哪条需另核（未核）。

### 10.4 本节新增未验证项（单列，不收口）

8. `builtins.rs` 的 `parent_registry` 实参来源（分支 A vs B）——**未核**，这条直接决定 A 收益论证成不成立。
9. `program_execution.rs` 路径是否为产品主路径——**未核**。
10. 打包 side 对 `FunctionRegistry` 组件的取值时点——**未核**。

---

## 11 追加（2026-12-09 22:2x · 新增机制推论 + 采纳 runtime 的探针限制）

### 11.1 【新推论·可证伪】503 的机制不是「local 外泄」，是「本地作用域被全局抢先」

此前我只写「跨文件调 local 能成功＝可见性缺陷」。把 `runner.rs:674-692` 的**先后顺序**与 `layout.rs` 的 owner 推导合起来看，机制更具体：

1. `runner.rs:679-683` **先**查私有域：`resolve_name_in_private_scope(&function.private_owner_scope, name)`
2. `program.rs:166-176`：该函数在 `private_owner_scope.is_empty()` 或 `name.contains('.')` 时**直接返回 `None`**
3. `layout.rs:312-317` `private_owner_scope_from_name`：owner 由**函数名里的点**推出（`name.rsplit_once('.')`）；`layout.rs:319-346` 再从父函数继承
4. 松散单文件布局下，`compile.rs:712-716` 的 `qualify_companion_functions` 把 dot-free 名字改成 `qualified`，**名字里没有点** ⇒ owner = `""`（`layout.rs:345` 的 `String::new()`）
5. `:171` 判 `is_empty()` ⇒ 返回 `None` ⇒ **直落 `:686` 全局查表** ⇒ 命中 `fnA.m` 的**文件级主函数**（合法的文件身份）⇒ 返回 503

**⇒ 所以 503 不是「隐藏失败」，而是「查表顺序走到了第二档」**：`fnA` 作为文件身份本来就是可见的（这是对的），错的是**本文件自己的 local 应该先命中**（MATLAB 的**同文件 local 优先**语义），而私有域为空使它永远命中不到。

**⇒ 这解释了两件事**：① 为什么 B1/v2 写了而 503 不变（它们只挡「别人看我的 local」，没给「我自己的 local」一个能先命中的域）；② 为什么 A 方案能一石二鸟：合成 owner 域后，`:680` 先命中 local（503→103），`:1247` 不发布 hidden 名（别人看不到）。

**⇒ 可证伪预测（先落盘，再跑）**：
- 布局 g5（`fnA.m` + `zb_dup.m` 并存，`zb_dup.m` 内调 `fnA(3)`）：A 落地后应为 **103**；
- 若 A 落地后仍为 **503**，则本推论的「优先级」部分是错的，A 只解决了「别人能看到」而没解决「自己看不到」，须重开分析；
- 布局 a（只有 `fnA.m`）：`fnA(3)` 恒为 **103**，不随 A 变化（对照）。
- **注意**：以上全部是**静态推论**，一次运行都没做；按团队条款不得当结论。

### 11.2 采纳 runtime-lead 22:23 的探针限制（三条）

runtime 用同一方法踩到三个假信号，原文要点：① `outliers('abc')` → `RunMat:UndefinedFunction`（**函数没接线**，会得到假结论）；② `sub2ind([2 2],'a')` 在进入目标代码前就因元数报错（**没走到被测点**）；③ `corr('abc')` 的 message 是**双前缀 `corr: corr:`**（共享入口 `{name}: ` + 包装层再加一次），拿整条 message 逐字节比对会把无关缺陷算进判据。另：`normalize_error_namespace` **只在 `run.rs:1540-1543` 上层出口调用**，m 内 `try/catch` 读到原始串、CLI 不显示 identifier。

**对本单的影响**：
- 我的 B1/v2 探针**不以 message 文本为判据**，以**返回值为判据**（103 / 503 / `UndefinedFunction` / 其他），因此 ③ 的双前缀问题对我**不构成**判据污染；
- 但仍受 ① 约束：**必须先确认被测函数确实接线**（a 布局给出 103 基线，才有资格解释 g5 的 503）；
- ② 的教训直接适用：g5 布局必须**先跑 a 布局对照**，否则「没走到被测点」与「行为正确」不可区分。

### 11.3 冻结 exe 已含 debug-leak 修复（runtime 实测，转引不代核）

runtime 22:23 实测（`target\debug\tensorlab.exe`，sha 前置校验 `BB986306…79DE` / 180,847,104 B / mtime 08:44:36）+ 探针 `chk_classname_msg.m`：`exit=0` / stdout 432 B / sha `7BF119DBA6AFEB4CDAC4270F59A47B1F02996A9DC9F100989FC8ACE888DB786F` / stderr 14 B；两格 message 均为 `unsupported input type char` 形态、**无 `{:?}`**。
⇒ 该 exe **不可由 HEAD 重建**（`tensor.rs` 工作树 mtime 12-07 早于构建）。

**但我这条不借隔壁结论**：§7 第 1 项「B1/v2 是否在冻结 exe 内」**仍标未核**——debug-leak 已入 exe 不蕴含 B1/v2 已入；且即使已入，按 §11.1 缺口仍在，503 也不能反证。**同一份 exe 上两者独立**。

---

## 12 追加（2026-12-09 22:3x · 认账一处事实错误 + 闭合 §10.4 第 8 项）

### 12.1 认账：§10.2 里「实参来自 `:658` 的 `} = request;` 解构字段」是**错的**

复核原文后确认：
- `call\builtins.rs:643-646` `async fn eval_workspace_source(request: WorkspaceEvalRequest, function_registry: &FunctionRegistry)` —— `function_registry` 是**第二个独立形参**；
- `:647-658` 的 `let WorkspaceEvalRequest { … } = request;` 解构列表**不含** `function_registry`，结构体定义 `:630-641` 也没有该字段。

错误性质：**把相邻两行当成了同一来源**（`:645` 形参 vs `:658` 解构），属取证不严，不是笔误。原文保留不改，以 §12.2 更正并留痕。

### 12.2 `parent_registry` 实参来源：5 跳闭合（静态）

| 跳 | 位置 | 原文 |
|---|---|---|
| 1 | `runmat-vm\src\interpreter\runner.rs:639` | `let function_registry = Arc::new(bytecode.function_registry());`（唯一创建点，§9.2 已证） |
| 2 | `runmat-vm\src\interpreter\dispatch\calls.rs:223` | `function_registry,`（从 `ctx` 解构的字段） |
| 3 | `calls.rs:245-253` | `call_builtins::vm_dynamic_workspace_builtin(stack, name, arg_count, requested_outputs, **function_registry**, source_id)` |
| 4 | `runmat-vm\src\call\builtins.rs:420-427` | 形参 `function_registry: &FunctionRegistry` |
| 5 | `builtins.rs:645` → `:832` → `:1139` | `eval_workspace_source(request, function_registry)` → `compile_dynamic_workspace_eval(…, function_registry, …)` → `let mut merged = parent_registry.clone();` |

**⇒ `parent_registry` = 执行表（`:1269` = `execution_registry`）⇒ §10.2「分支 A（方向不变）」成立，「分支 B（A 的收益论证作废）」排除。**
即 `merge_eval_function_registry` **以执行表为基座**克隆后追加 eval 单元函数，`:1247` 插进 execution 表的 hidden 名**在 eval 路径上存活**，缺口方向不变。

**状态**：**静态闭合（5 跳原文）**、**无运行期实测** ⇒ 标「未验证·静态闭合」；§10.4 第 8 项由「未核」降级为「静态闭合待实测」，**不摘牌**。

### 12.3 §10.4 剩余三项状态不变

第 9 项（`program_execution.rs` 是否产品主路径）、第 10 项（打包侧取值时点）、§8.3 第 6 项（`:1256` `name_remaps` 是否覆盖 loose 源）——**均未核**。

---

## 13 追加（2026-12-09 22:4x · 改前基线已跑，见 BASELINE.md）

Leader 22:37 批的「取 A 时可立刻做（不构建）」已执行：**一次跑完、单脚本、冻结 exe、未构建**。
主产物：`docs\review\2026-12-09-l2-filename-func-visibility\BASELINE.md`；原件：`.tmp\k13\fname-baseline-20261209-2240\out\`；跑法：`baseline_fname.ps1`（内置 sha 前置校验，不符即 throw）。

**已跑 5 格（原文 + exit + 三元组全在 BASELINE.md §1）**：
- C1 `a 布局`：`fnA(3)` = **103**
- C2 `g5 布局`（`fnA.m` 与声明同名函数的 `zb_dup.m` 并存）：`fnA(3)` = **503**  ← 缺陷现状
- C3 `docs cell_m9`：EXIT 0、`M9_OK y=0`
- C4 六个清单 B 的 local 名（`bilinear_sub`/`sub_poly`/`inv_bilinear`/`fcdf_one`/`run_workload`/`tl_bench_loop`）：`which` 全 not found、`exist` 全 **0**
- C7 layers：`OK (13 manifests, 54 dependency edges checked)`，违规边 **0**（跑的是已存在的 `target\debug\xtask.exe` 800,768 B / `34C0C1D8…D5E2`，**未调用 cargo**）

**未跑 3 格，理由在 BASELINE.md §5**：C5 与 C3b/C3c 缺 companion `ztry`（跑了会得到假结论）；C6 compare 需 `cargo run`，在禁令内，只做档案指向。

**两条意外发现（已写入 BASELINE.md §4，直接改判据设计）**：
1. **`which` 不能用**：C1 目录明明有 `fnA.m`，`which('fnA')` 仍返回 `'fnA' not found.` ⇒ `which` 与调用解析**不同源**。本单后续判据**一律只用调用返回值 / 报错 identifier**，不用 `which`/`exist`。
2. **缺口范围（原假设窄）**：C4 六格（`which`/`exist`）说明「独立会话裸调 local」改前**就**不可见 ⇒ 结论（**措辞限定**）：**目前只证到：同一编译合成内可达（由调用判据证实，6/6 命中，见 `BASELINE-C4-RETEST.md`）；合成外可达性未验（原判据已作废，未重测）。** 在此之前不得引用本条。§11.1 的 503 机制与此一致。

**冻结**：本报告与 `out\` 目录**此后只读**，改后复跑用同一批脚本另建目录，不覆盖。
## 14 追加（2026-12-10 07:2x · 应 Leader 07:20/07:22：为待裁项 ④ 挂「反证材料」，**不改写 B1 原结论**）

**本节只挂证据与待答问题，不改 §3 的方案比较、不改 §9/§11 的既有结论。B 方案仍可被用户选中——但选它的人必须先回答 §14.3 那个问题。**

### 14.1 已实测事实（判据只用「调用返回值 / 报错 identifier」，不用 `which`/`exist`）
1. `feval` 与直接调用：3 布局 × 4 格 = **12 格全部同值**；句柄 `@f` 与直接调用：3 布局 = **6 格全部同值**（每格均为**独立进程**，逐目录 `WorkingDirectory`，未混跑）。⇒ 两者都没有「额外解析档」。
2. **已观测到两类 scoped 名均被无条件发布进全局表**（**不是全称否定**；「是否存在第三类」**未观测**）：
   - **`private\` 目录名**：`priv_test`（`outer.m` + `private\helper.m`）顶层 `helper(3)` = **703**，R2026a 同为 **703**（此格非缺陷，只证该名全局可达）；
   - **文件内 local 名**：`b_local`（`zb_dup.m` 首函数 `fnB` + 文件内 local `fnA`）的 `fnA(3)` 全局可达 = **503**，R2026a 为 `MATLAB:UndefinedFunction`；
   - 同类第二例：`stem_test` 中 `za.m` 的声明名 `fnA(3)` = **303**，R2026a 为 `MATLAB:UndefinedFunction`。
   ⇒ 名字在**发布阶段**即进入全局表（发布点见 §2/§10 对 `compile.rs:1247`/`:1256` 的引用），不是「解析时多走一档」。

### 14.2 本单缺陷的独立证实（三布局三证，均为 R2026a 真值对照，非推断）
1. `outer.m` 的非首函数 `outer_lit`/`outer_var`：TL **703** ／ R2026a **`MATLAB:UndefinedFunction`**；
2. `za.m` 的声明名 `fnA`：TL **303** ／ R2026a **`MATLAB:UndefinedFunction`**；
3. `b_local` 的句柄 `@fnA`：TL **503** ／ R2026a **`MATLAB:UndefinedFunction`**。

### 14.3 对方案 B（解析期守卫 `runner.rs:686`）的反证材料（**待答问题，不是结论**）
名字在发布端就已无条件进全局表 ⇒ 「解析期守卫」要拦它，必须**自己重建 owner 归属**；而 `503` 的成因恰是 owner 判不出来（发散单那条 `owner=""`，见 §11.1）。⇒ 走 B 必须先回答：**owner 从哪来？** 若仍「从名字里的点推」，拦不住 §11.1 那案例；若改成合成 owner，则已在做 A 的事。
**本节不据此宣布 B 不可用**，只把该问题挂到 ④ 下，由裁 ④ 的人回答。

### 14.4 另立缺口登记（**不并入本单**）：词干别名与函数体交叉错绑
- 最小复现：`za.m`＝`function y=fnA(x); y=x+500; end`、`zb.m`＝同名 `x+300`，同目录 + 探针脚本，`tensorlab-BB986306.exe run <探针>`。
- 实测：TL `za(3)`=**303**、`zb(3)`=**503**；R2026a `za(3)`=**503**、`zb(3)`=**303**（**正好互换**）。三文件变体（`za`=500/`zb`=300/`zc`=100）：TL `za`→103、`zb`→103、`zc`→303，**连跑 4 次（4 个独立进程）逐字节相同**。
- 规律判定：**既非轮转，也非按序偏移**；机制**未定**，本单不猜、不修。
- 已登记探针额度（**先登记、未跑**，Leader 批 2 条）：①`zd`=50 的 4 文件变体；②`za/zb` 声明 `fnA` 且 `fnA.m 并存`。给不出规律即写「机制未定」收手。

### 14.5 两件事必须拆开（防「结论比证据多走一步」，也防「比证据少走一步」）
- **「feval/句柄 与直接调用是否同源」＝ 不可区分**（判错形态 F）——**不写「同源」**；
- **「本单缺陷是否成立」＝ 已由 R2026a 真值证实**（§14.2 三证）。

## 15 修复点候选与「改完能否被现有格观测到」

| # | 位置 | 改什么 | 现有 6 格能否观测 |
|---|---|---|---|
| P1 | `compile.rs:1247` `execution_registry.insert_replacing_name()` | hidden/local 名不再无条件发布到全局名表 | **能**：`b_local` 的 `fnA(3)` / `feval('fnA')` / `@fnA` 三格应由 503 转 `UndefinedFunction` |
| P2 | `compile.rs:1256` `names.insert`（name_remaps） | 同上，堵第二处覆盖 | **能**：同上三格 |
| P3 | `compile.rs:1206/1246/1264` `loose_hidden_names` 过滤面 | 现只挡 session 表，需覆盖 `:1247` 与 `:1269` 写回的 `bytecode.function_registry` | **能（回归守卫）**：`a_only` 的 `fnA(3)`=103 必须保持 103 |

**必答的一条**：只停发布**不够**。`g5` 现状 `fnA(3)`=**503**，R2026a 应为 **103**——停发布只能使它变 `UndefinedFunction`（仍错）。要变 103 必须让「本文件 local 优先命中」，即 owner 域优先，也就是 A 那部分。⇒ **P1/P2 单独落地只是把「错的可见」变成「错的报错」**：有价值（fail-closed、不再静默错绑），但**不等于修好**。
**观测不到的部分**：§14.4 的词干交叉错绑在 P1/P2 后**预计不变**（别名配对问题，另单），不可用现有 6 格验收该缺口。

**【07:31 修正，与上一段并存，不删原文】**上面那句「要变 103 必须 owner 域优先」的**前提**是「`g5` 的 `fnA(3)` 走名表解析」。这一前提**未定**，且已知的一半与它无关。逐条：

1. **已给桥（推导，非预测）**：`compile.rs:1269` 把执行表写回 → `:1271` 调 `bind_semantic_function_references`（定义 `:1452`）→ `:1457-1461` 用 `registry.resolve_name(name)` 把 `Instr::CreateFunctionHandle(name)` 绑成 `CreateBoundFunctionHandle`，`:1497-1556` 用同一张表把 `feval` 的字面量字符串绑成 FunctionId。⇒ **`feval('x')` 与 `@x` 两类的可见性由执行表名字表直接决定**，P1/P2 一落地它们立刻改变；而这条路径**无论怎么改都给不出 103**（只能给「对的名字」或 `UndefinedFunction`）。
2. **未定**：**直接调用**在 lowering 时是绑成 `MirCallee::SemanticFunction`（指令携带 FunctionId）还是落成 `MirCallee::Dynamic`（⇒ `CallFevalMulti`，名字查找），**决定点未查到**。上一版用「`compiler\*.rs` 里没有 `resolve_name(` 调用」推出的方向**不成立**（缺失不导向方向），已撤回，此处记 **未定**。
3. **对 §14.3 那条 ④ 材料的修正**：原推论「要让 `g5` 得 103 只能 owner 域优先」——**被本批**修正为「**可能不需要 owner 域（若直接调用亦走名表），也可能是唯一路径（若编译期已 id 绑定）；待判别**」。这是该材料第一次被削弱，留痕如上。
4. **判别要不要做**：Leader 07:30 已裁**不做**——判别只决定「亏多少」，不决定「值不值」：确定项已是 4 修 4 破、净 0，且 4 格从「与 MATLAB 一致」变「报错」。逐格矩阵见 `FIX-MATRIX-P1P2.md`（33 格，四列）。


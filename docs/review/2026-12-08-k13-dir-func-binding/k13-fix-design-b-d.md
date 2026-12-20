# K13 修法设计（B 止血 / D 根治）——设计稿 v1，未落地

> 状态：**仅设计，未改任何 in-tree 源码、未起构建**（Leader 03:03 时序要求）。
> 关联：`S3-findings.md`（机制定稿）、`fix-route-compare.md`（A/B/D 判据与反例，其中 C1–C6 为底线，不被本文覆盖）。

## 0. 一条自我更正（先证伪自己）

`fix-route-compare.md` 与 03:01 消息里我写过「`Value::Closure` 没有 name 字段，是 B 的残留旁路」——**这条错了**。实测源码：

```
runmat-value\src\callable\closure.rs:4  pub struct Closure {
runmat-value\src\callable\closure.rs:5      pub function_name: String,
runmat-value\src\callable\closure.rs:6      pub bound_function: Option<usize>,
runmat-value\src\callable\closure.rs:7      pub captures: Vec<Value>,
```
`Closure` **有** `function_name`，所以 B 的一致性校验**可以覆盖闭包**。真正的问题不是"没有名字"，而是（见 §1 G2/G3/G4）：名字可能是合成名、按名解析到的可能不是创建者、以及存在多处把 handle 转成 Closure 的旁路。**请把原来那张"闭包无 name"的追踪单改成"旁路未覆盖"单**（内容见 §4）。

## 1. B 路（调用期名字一致性校验 + 具名恢复）设计

### 1.1 必须改到的分派点（实测行号）

| 位置 | 形态 | 现状 |
|---|---|---|
| `runmat-runtime\src\lib.rs:1589-1604` | `Value::BoundFunctionHandle { name, function }` → `CallableRequest::semantic` | `name` **只用于错误文案**（`:1602`） |
| `runmat-runtime\src\lib.rs:1605-1627` | `Value::Closure { bound_function: Some(f), function_name, captures }` | `function_name` 同样只用于文案（`:1625`） |
| `runmat-runtime\src\lib.rs:1576-1588` | `feval` 的 `Method` 分支 | 走 `CallableIdentity::Method`，本条不在 K13 范围，但同族 |
| `runmat-runtime\src\builtins\acceleration\gpu\arrayfun.rs:991-993` | `Value::BoundFunctionHandle{name,function}` → `Callable::Closure{ function_name: name, bound_function: Some(function) }` | **旁路**：handle 在此转成 Closure 后按 id 直调 |
| `runmat-runtime\src\user_functions.rs:47-54` | `CallableRequest::semantic` 硬编码 `BoundFunction(FunctionId(function))` + `CallableFallbackPolicy::None` | 策略固定，无法表达"单元"概念 |

### 1.2 判定规则（不改任何上游类型）

在「拿到执行期 `function_registry` + 取得句柄/闭包的 `(name, id)`」处插入：

```
match function_registry.get(FunctionId(id)) {
    None      => 维持现状（交给 previous_invoker / 报语义不可用）
    Some(f) if f.display_name == name => 放行（现状路径，零行为变化）
    Some(f)   => 名字不符 ⇒ 交叉单元嫌疑：
                 1) 优先 f 与句柄单元的私有作用域解析？（B 没有单元信息，跳过）
                 2) 在注册表 names 里按 name 解析（resolve_name_in_private_scope 优先、再 resolve_name）
                    命中 g ⇒ 以 g.function 调用，并输出一次显式诊断 "K13 rebound id=<n> -> <name> (slot mismatch)"
                    未命中 ⇒ 明确错误：cross-unit function handle '<name>' (id=<n>) cannot be resolved
}
```
要点：
- **判据只用「名字是否相符」+「能否按名解析」**，不碰 `local`（C2）。
- 只有"名字不符"分支改变行为 ⇒ 现有全部正常用例（`full`/`k3` 那两格）走原路径，属于**低风险止血**。
- 错误文案必须带 `name` + `id`（C3）。

### 1.3 B 的缺口（各自成条，不得写成"已解决"）

- **G1 同名不同体**：两个单元各有一个**同名**函数时，`display_name` 比对**通过**⇒静默错绑继续。K14（目录级污染）正是制造同名函数的现场。**B 对 G1 无效。**
- **G2 合成名/匿名名误拒**：闭包的 `function_name` 可能是合成名（如 `@(x)x` 形态或调用点生成的名字），与注册表 `display_name` 不一致 ⇒ B 可能把**合法调用**判成错绑而拒绝（假阳）。缓解：仅当 `name` 是合法标识符且能在 `names` 里解析时才做校验，否则降级为"放行 + 记诊断"——但这样 G1 的漏就更大，需在报告里写清取舍。
- **G3 按名恢复 ≠ 绑定到创建者**：`names` 是**全局**表且同名取最小 id（`program.rs:141-145`）⇒ "按名恢复"可能恢复到**另一个同名函数**。B 只能保证"名字对"，**不能保证"创建者那个函数"**。
- **G4 旁路未覆盖**：`arrayfun.rs:991-993` 等多处把 handle 转成 `Closure` 后按 `function: usize` 直调；若 B 只改 `lib.rs`，这些路径仍是原样静默错调。**必须逐点排查所有 `BoundFunctionHandle`/`bound_function` 消费点**（`grep -n "BoundFunctionHandle\|bound_function"`）后再宣布覆盖范围。

## 2. D 路（句柄携带 compilation-unit id）设计

### 2.1 `CompilationUnitId` 取值规则

- 形态：`pub struct CompilationUnitId(pub u32)`（与 `local_id!` 同族，但**单独定义**，不复用 `SourceId`——实测反例：`unit=0` 8 个函数 `src` 全为 0，`SourceId` 是函数粒度且会退化为常量）。
- 分配：由编译会话（session）持有单调计数器，**每个被编译出的 `Program`/`bytecode` 单元分配一个**，在同一 session 内唯一。
- **稳定性声明（必须写进文档）**：**不跨进程、不跨会话稳定**，仅用于运行期一致性判定；任何持久化（句柄存盘、跨 run 传递）都**不得**依赖该值，持久化必须改为按名重绑。
- 与 `FunctionId` 的关系：**`FunctionId` 保持 `usize(u32)` 不变**（不动 `CreateBoundFunctionHandle` 指令编码、不动 MIR、不动缓存格式）；unit 只出现在**值层**（`Value::BoundFunctionHandle` / `Closure`）。

### 2.2 判定规则

```
Some(f) if f.unit == handle.unit => 放行
Some(f) /* unit 不符 */          => 在该 unit 的函数索引里按名查（若注册表按 unit 建索引）
                                   命中 ⇒ 以该函数调用（这是真正的"回到创建者"）
                                   未命中 ⇒ 明确错误（带 name/id/unit）
None                             => 维持现状
```
- 判据是**单元相等**，天然覆盖 G1（同名不同体：单元不同即拒绝/重绑）。
- `source_id` 与 `unit` 是两套：`unit` 由 session 分配，`source_id` 保留原义。

### 2.3 载体与升版方案

| 项 | 方案 |
|---|---|
| 句柄 | `Value::BoundFunctionHandle { name: String, function: usize, unit: CompilationUnitId }` |
| 闭包 | `Closure { function_name, bound_function, unit: Option<CompilationUnitId>, captures }`（`bound_function: None` 时 unit 为 None） |
| 序列化 | `Value` 参与 serde ⇒ **载荷版本 +1**，CHANGELOG 记「句柄新增 unit 字段；无 unit 的旧句柄一律按"未知单元"处理」 |
| `CallableRequest` | 无 serde（`user_functions.rs:47-54` 仅 `Debug, Clone`）⇒ 加字段零序列化代价 |
| 旧缓存拒绝 | 读取端遇到旧版本载荷 **显式返回错误**（`K13_LEGACY_ARTIFACT_REJECTED`），**不得"能解就解"**（A 路反例①的同类要求，D 也要守） |
| 分层门 | 改 `runmat-value`/`runmat-vm`/`runmat-runtime`/`runmat-core` ⇒ 落地后 `cargo run -p xtask -- layers` 违规边必须=0（注意：`xtask layers` 只 walk `crates`/`apps`，`third_party\runmat` 不在其依赖图内 ⇒ **"无违规边"与"无越层"必须分开写**） |
| vendor patch | 沿用 P10 编号体系，逐文件 `.before` 四元组（bytes/LF/CR/sha256）+ 原子替换（`*.new` + rename） |

### 2.4 D 的反例（必须一起写进报告）

1. `source_id = None` 的函数（匿名/内建）没有 unit ⇒ 需兜底策略（拒绝 or 按名）。
2. unit id **不跨进程稳定** ⇒ 句柄若被持久化到文件/跨 run 传递，恢复后 unit 无意义 ⇒ 必须禁止或按名重绑（否则会引入新的静默错误）。
3. 同一 `.m` 在一次会话内被编译两次会得到**两个 unit** ⇒ 句柄跨 unit 传递在语义上应失败；需确认是否会出现"同一文件两 unit"的合法场景（`k13` 13 格里的 `unit=0/1` 已显示至少两 unit 并存）。
4. 旁路同 G4：`arrayfun` 等转换点必须一并带 unit，否则从旁路仍可错调。

## 3. 负向用例设计（三条，各需改前/改后两次实跑）

| # | 用例 | 构造 | 期望（修前） | 期望（修后） | 判别力 |
|---|---|---|---|---|---|
| N1 | 同名不同体（G1） | 目录 A、B 各含同名函数 `dupfn`（函数体不同：A 返回 1、B 返回 2），入口单元定义 `fnA` 并把 `@dupfn` 句柄交给**另一单元**的求解器调用 | 结果反映"错单元那个 dupfn"（按 K13 机制必然落错或落对，需实跑定） | 必须落到**创建单元**的 `dupfn`（D）；B 下预期仍错 ⇒ **B 的缺口由此格量化** | D6（区分"对/错绑定"） |
| N2 | 闭包/旁路（G2/G4） | 用 `arrayfun(@fnA, ...)` 形态，使 handle 经 `arrayfun.rs:991` 转成 `Closure` 后调用 | 按 `bound_function` 直调 ⇒ 可能错绑 | 与 N1 同判据；若 B 未覆盖该点 ⇒ 修后仍错（记录为未覆盖） | D6 |
| N3 | 旧缓存显式拒（C5） | 用**旧版本** bytecode/缓存文件喂**新**二进制 | 现状：能跑（无版本检查） | 必须**报错拒绝**，不得静默错读 | D5（"拒绝 vs 静默"） |

执行纪律（沿用本轮）：每格独立目录、`TENSORLAB_RUN_TIMEOUT_MS=90000`、显式超时、stdout/stderr 双流落盘、判数用 UTF-8 直读、结果三元组带 bytes/sha256。

## 4. 两张追踪单（内容已备，**我没有建单工具**）

> 事实说明：我的可用工具里只有 `view_task` / `claim_task` / `verify_task`，**没有"创建看板任务"的接口**（`tool_search` 查过，返回的是 cron/heartbeat，不是看板单）。所以下面两单的正文我拟好，**需要 Leader 或 platform-eng 落单**，我不擅自开工。

- **单 T1（G1 同名不同体未覆盖）**：现象=`display_name` 相同 ⇒ B 校验通过、静默错绑继续（K14 同族）；证据=本文 §1.3 G1；最小复现=N1 用例目录；验收=修后落到创建单元的函数，且修前实跑能复现错绑。
- **单 T2（handle→Closure 旁路未覆盖）**：现象=`arrayfun.rs:991-993` 等转换点在 `bound_function: usize` 后按 id 直调，绕过任何名字/单元校验；证据=源码行 + 本文 §0 更正（我先前误称"闭包无 name"，实际 `closure.rs:5` 有 `function_name`）；验收=旁路点全部纳入校验范围，或用同一判据在旁路前拒绝。

---

## 5. 修订（2026-12-09 03:2x–03:5x 新增实测；**只改设计，未改代码**）

> 依据：`k13-g1-samename.md` §2/§3/§11/§13（G1 三变体 + G2 零假阳测点 + B 组合表）、`k13-g4-closure-bypass.md`（枚举 + P1 取证）。以下每条都改变了 D 的设计，不是补充说明。

### 5.1 **匿名闭包在函数表里有 id ⇒ G4 是 D 的推论，不必单独打补丁**（改动面大幅缩小）

实测（`k13-g1-samename.md` §11.3 字面行）：`TABLE unit=1 slot=4 func=anonymous#2 src=1`——匿名闭包不是"游离对象"，它**是单元函数表里的一条**，有自己的 slot 与 id。
⇒ `Closure.bound_function` 的语义直接升级为 `(unit, slot)`；`arrayfun.rs:991` / `cellfun.rs:763` / `descriptor.rs:342` / `lib.rs:1606` 这些旁路点**不需要各自加校验**，只要构造闭包时带上 unit，判据就自动生效。
⇒ 结论：**G4 的修复 = D 落地的一个副作用**，不必为 G4 单独设计 patch。这是本轮对 D 最有利的一条。

### 5.2 判定规则必须保留"按 (unit, name) 重绑"，不能"unit 不等就一律拒"

实测（§11.2）：`local=false` 场景下名称兜底是**合法且正确**的路径（`G2A_OK 103`、`G2B_OK 1003`）。
⇒ §2.2 判定表第 2 行改为：unit 不符时**优先**在本 unit 的 `(name → id)` 索引里找回（这才是"回到创建者"），找不到再报错；**不得**因为"unit 不等"直接拒绝合法调用（否则立即复制 G2 假阳）。

### 5.3 新增缺口 G5：**同一单元内同名声明静默（后声明者获胜）**

实测（`k13-g1-samename.md` §13.0）：同目录两份都声明 `fnA`（体 `x+100` / `x+500`）⇒ 单元表只剩 `slot=2 func=fnA`，`503`，`EXIT=0`，无诊断。
⇒ D 落地时必须在**单元内**也显式化重名（报错，或至少登记一条 `k13_duplicate_decl` 诊断）；否则 D 之后同单元重名仍静默。**这是新增缺口，单独登记，不得算进 G1。**

### 5.4 unit id 必须绑到"编译产物（Program）"，不是"目录"

实测（`k13-g1-samename.md` §13.0）：同一目录在多次编译中出现过 `unit=1` **和** `unit=2`（同一份 `fnA` 两处）。
⇒ `CompilationUnitId` 的分配点必须是"每个被编译出的 `Program`/bytecode 单元一个"（§2.1 已如此写），但文档必须再补一句：**同一目录被重复编译会得到不同 unit**；跨 unit 传递句柄在语义上属于"跨编译产物传递"，必须走 §5.2 的重绑路径，不得视为等价。

### 5.5 载荷升版的落点已存在（P4），不必新造格式

`runmat-execution-artifact\src\bundle\validator.rs:12` 有 `EXECUTION_BUNDLE_SCHEMA_VERSION`，`archive\manifest_codec.rs:29/70/114/156/191` 有 `schema_version: u16` 的编解码与校验。
⇒ §2.3 的"载荷版本 +1 / 旧载荷显式拒绝"直接挂在这两个既有落点上；N3 的前提是"能产出真旧 bundle"，本轮已核**磁盘上没有任何 bundle/ValuePayload**（`k13-g4-closure-bypass.md` §3.2），故 N3 记「无法取得真实旧载荷（本轮）」。

### 5.6 负向用例增补两条（原 N1–N3 保留不变）

| # | 用例 | 构造 | 修前期望 | 修后期望 | 判别力 |
|---|---|---|---|---|---|
| N4 | 同单元重名（G5） | 同目录两份都声明 `fnX`（体不同），入口直接调用 | `503` 型：后声明者获胜、`EXIT=0` 无诊断（**已实测**） | 必须显式报错（或明确 last-wins 并出诊断） | D6 |
| N5 | 匿名闭包跨单元（G2/G1 变体） | A 定义 `@(x) x+1000`，交给 B 单元经 `feval` 调；另在 A 定义 `anonymous#1` 与 B 各一个 | `1003` 合法正确（**已实测**） | 仍必须 `1003`（零假阳）；同时 B 单元内的 `anonymous#1` 不得被误取 | D6 + 假阳对照 |

---

## 6. 定稿补两条（2026-12-09 03:3x，按 Leader 裁决）

### 6.1 「重绑失败」的报错形态写死（**禁止静默返回空/零**）

D 的判定是「先按 `(unit,name)` 重绑，找不到才报错」（§5.2）。报错形态必须固定为：

| 项 | 规定 |
|---|---|
| 错误标识符 | `RunMat:FunctionHandleUnitMismatch` |
| 严重级别 | **Error**（不是 Warning、不是 warning-then-continue）。理由：静默错绑→静默空值是"同一个坑换个面"，Warning 会让脚本继续跑出错误数值 |
| 载荷 | message 必须含三项：`name`（句柄携带的名字）、`id`（句柄携带的 slot）、`unit`（句柄携带的 unit id）+「创建单元与执行单元不一致且按名重绑失败」 |
| 返回值 | **不得**返回空值/零/`[]`/空闭包；不得走 `external boundary` 兜底去调用同名 builtin |
| fail-closed | 该错误必须可被 `try/catch` 捕获（`MException.identifier` 立即可见），且不吞栈 |
| 回归 | 用例 N1 + N4 + N5 的修后运行必须分别断言：N1 → 落到创建单元（正确值）或报上述 Error（二选一，由最终语义定）；N5 → 必须 `1003`（零假阳）；N4 → 必须报 Error |

### 6.2 `TL-K13-G4-CLOSURE-BYPASS` 职责变更（不 cancel，改为 D 落地后的验证单）

Leader 裁决：G4 的修复并入 D（§5.1），但"改动面变小"≠"已被验证"。该单从此**不派修复轮**，改为 **D 落地后的逐点复验单**，验收物为一张「点 → 验证方式 → 实测输出」表，覆盖：

- 降维点 **C1–C4**：`arrayfun.rs:991`、`cellfun.rs:763`、`call\closures.rs:15`、`arrayfun.rs:997`/`cellfun.rs:769`；
- id 直调点 **D1–D5**：`arrayfun.rs:1093`、`cellfun.rs:871`、`descriptor.rs:342`、`lib.rs:1606`、`timeit.rs:517`；
- 载荷点 **P1–P2**：`value_codec\decode.rs:369-391`、`encode.rs:119`。

每个点必须给出「判据自动生效」的实测证据，**不得**以"这条路径恰好没被触发"作为通过。旁支（`properties.rs:3648`/`fsurf.rs:1039`、`memoize.rs` 的 `bound_function` 相等比较）保持「未核」，复验时一并定性。

### 6.3 G5 状态（随 Leader 要求）

G5 = **待定缺陷**。MATLAB 真值本轮**无法取得**（三次启动全部失败，详见 `k13-g1-samename.md` §15），**不得推定补位、不得定缺陷方向**。D 落地时先按"同单元重名必须显式报错"实现会更安全，但这属于实现策略，不是缺陷定论。

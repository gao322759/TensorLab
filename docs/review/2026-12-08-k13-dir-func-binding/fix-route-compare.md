# K13 修法三路对比：A / B / D（判据 + 反例）

> 目的：把「修法路线」从主观偏好变成可判的对比。**每条路线都必须回答：它在什么输入上会漏？**
> 证据基础：`S3-findings.md`（dump 实测）、`slot_table_dump.tsv`（全量槽位表）、`REPORT.md` §12。
> 前置事实（均为源码/实测）：`Value::BoundFunctionHandle { name: String, function: usize }`（`runmat-value\src\value.rs:49-52`）；`CreateBoundFunctionHandle(FunctionId, String)`（`runmat-vm\src\bytecode\instr.rs:202`）；`CallableIdentity::BoundFunction(FunctionId)` 不含单元（`runmat-types\src\identity\callable.rs:5-17`）；`FunctionRegistry { functions, names, source_functions }`（`runmat-vm\src\bytecode\program.rs:129-145`）；`CallableRequest::semantic` 硬编码 `BoundFunction(FunctionId(function))` + `CallableFallbackPolicy::None`（`runmat-runtime\src\user_functions.rs:47-54`）。

## 0. 判据（任何修法都必须同时满足）

| # | 判据 | 为什么必须 |
|---|---|---|
| C1 | 同一 handle 在任何执行单元被调用，**要么落到创建时那个函数，要么明确失败**；不得落到第三个函数 | 这就是 K13 的定义 |
| C2 | **不得以 `local` 为判据** | 实测 `local=true` 13/13，2 对 11 错 |
| C3 | 失败必须**可见**（错误文案带名字/单元），不得静默 | 静默错调严重度高于报错 |
| C4 | 不改变 `names` 表既有语义（同名最小 id 胜出、私有作用域解析 `resolve_name_in_private_scope`） | 否则 K14/私有函数行为漂移 |
| C5 | 不破坏序列化 / 增量编译缓存 / MIR 编码，或**明确升版本** | 全仓 176 个错误级编译点的基线会大面积漂移 |
| C6 | 调用路径上不做 O(N) 全表扫描 | 热点在每次语义调用 |

## A 路：`FunctionId` 带单元限定（`FunctionId(unit, index)`）

- **做法**：`local_id!(FunctionId)` 从 `usize` 变为复合 key；`CreateBoundFunctionHandle` 编码、`FunctionRegistry` 键、`names` 值全部跟着变。
- **命中判据**：C1 ✓（id 本身不再有歧义）、C2 ✓、C3 ✓（错绑在类型层面不可能，剩余只会是"找不到"）、C6 ✓。
- **代价**：C5 ✗ —— `FunctionId` 有 `Serialize, Deserialize`（`runmat-types\src\identity\local.rs:3-9` 的 `local_id!` 宏统一派生），且 `runmat-hir\src\ids.rs` 直接 `pub use`；`FunctionId` 出现在 `CreateBoundFunctionHandle(FunctionId, String)` 的 **bytecode 指令编码**里 ⇒ 指令格式变更 ⇒ **MIR 可见变更 + 缓存失效 + 版本号/CHANGELOG**；下游 `tl-kernel` 等所有构造/比较 `FunctionId` 的点都要跟着改（编译期暴露，量大但机械）。
- **反例（会漏/会伤）**：
  1. **反序列化边界**：任何既往持久化的 bytecode/缓存里 `FunctionId` 是单 `usize`，改为复合后旧数据会被**静默错读**（若编码不兼容且未升级错误检查）——必须显式拒绝旧版本，而不是"能解就解"。
  2. **`local_id!` 宏是共用的**：`FunctionId` 与 `SourceId` 都来自同一宏；只改 `FunctionId` 会留下两套 `usize` 语义并存，任何 `as usize`/`x.0` 的临时转换点都会成为新的静默错绑源（当前 `runner.rs` 与 `lib.rs:1589-1604` 都在用裸 `function` 整数）。
  3. **并不修复"名字已知但表里没有"**：A 只保证 id 无歧义，**不会**给用户"为什么调不到"的可读诊断，需要额外补 C3 的文案与 `names` 兜底。

## B 路：调用期一致性校验 + 名字兜底（**不触上游类型**）

- **做法**：在 `Value::BoundFunctionHandle` 分派处（`runmat-runtime\src\lib.rs:1589-1604`）与 `CallableRequest::semantic` 的语义调用路径上，取**句柄自带的 `name`**，与"执行期 registry 中该 `FunctionId` 对应函数的 `display_name`"比较：
  - 相同 ⇒ 放行（保持现有行为）；
  - 不同 ⇒ **不许静默调用**：先在执行期 registry 的 `names` 里按 `name` 解析（`resolve_name_in_private_scope` 优先），命中则以该 id 调用；仍未命中 ⇒ 报明确错误（`cross-unit function handle '<name>' (id=<n>) cannot be resolved in the executing unit`）。
- **命中判据**：C1 部分 ✓（**变"要么对、要么明确失败"**，不再落到第三个函数）、C2 ✓（不看 `local`）、C3 ✓、C4 ✓（只在名字不符时介入）、C5 ✓（`Value`/`CallableRequest` 结构不变，无 serde 影响）、C6 ✓（`names` 是 HashMap 查询）。
- **实测支撑**：`min` 格句柄 `id=2`、执行期 slot 2 = `intlinprog`，而句柄名字是 `fnA` ⇒ 名字比对**必然不符** ⇒ 会被拦下。`full` 格 `id=5` 在执行期恰为 `tl_testobj_quad2`，若句柄名也是它则放行（结果本就正确）。
- **反例（会漏）**：
  1. **同名不同体**：两个单元各有一个同名函数（`K14 目录级污染` 的典型形态：`toolbox\optim_batch\lsqnonneg.m` 与别处同名），句柄名与错槽名**相同** ⇒ 校验通过，**静默错绑继续存在**。这是 B 的致命盲区，且与 K14 同族。
  2. **名字不可信/为空**：`name` 只用于错误文案（`lib.rs:1602` 的 `format!(...)`），匿名函数/`str2func` 走的路径可能给空名或别名 ⇒ 校验退化为"无法比对"，此时只能选择"拒绝"，**可能误伤当前工作中（偶然对）的调用**（如 `full` 那种撞对的情形）。
  3. **闭包路径未覆盖**：`Value::Closure { bound_function }`（`lib.rs:1605-1627`）同样携带 id 且**没有 name 字段**，若只改 `BoundFunctionHandle`，闭包调用仍会静默错调 ⇒ B 必须同时覆盖，或明确登记为未覆盖面。
  4. **只是事后纠错**：C1 的"要么对"依赖 `names` 表能解析到原名；若目标函数是**私有函数**（`private_owner_scope`）且创建单元不在场，名字解析同样失败 ⇒ 只能是"明确失败"，无法自动恢复正确绑定。

## D 路：句柄携带**创建单元身份**（unit tag）

- **做法**：`Value::BoundFunctionHandle`（及 `Closure`）增加创建单元标记 `unit`；调用期：`local = registry.get(FunctionId(n)).is_some()` 且 `registry.get(...).unit == handle.unit` 才放行；不一致 ⇒ 明确失败（或按名在创建单元不可得时失败）。
- **命中判据**：C1 ✓（能区分"同 id 不同单元"）、C2 ✓、C3 ✓、C4 ✓、C6 ✓。
- **代价**：C5 需评估 —— `Value` 参与序列化（`runmat-value`），加字段要升载荷版本；`CallableRequest` 无 serde（`runmat-runtime\src\user_functions.rs:47-54` 仅 `#[derive(Debug, Clone)]`）⇒ 这一侧零代价。
- **反例（会漏）——** 有两个是实测踩到的：
  1. **不能用 `SourceId` 当单元标记**：`full` 格实测 `unit=0`（工具箱单元）8 个函数的 `src` **全是 0**（`simulannealbnd … tl_testobj_scalar1` 均 `src=0`），而 `unit=1`（项目单元）是 `fnA src=3 / zam_sa src=4 / zaw1 src=5 / ztry src=2`（同一单元内 src 不同）。⇒ `SourceId` 是**函数粒度**（且可能退化为 0），**不是单元粒度**。拿它当 unit tag，工具箱单元内部会误判为"不同单元"或反之，**判据直接失效**。必须新增真正的 compilation-unit id。
  2. **`source_id = None` 的函数**：`FunctionBytecode.source_id` 是 `Option<SourceId>`（dump 用 `unwrap_or("-")` 兜底），匿名/内建函数没有 source ⇒ unit tag 缺失，必须有兜底策略（拒绝 or 按名），否则退化成 B 的盲区。
  3. **闭包与 `feval` 的其他入口**：`Value::Closure`、`feval` 的 Method 分支（`lib.rs:1576-1588`）都要一并覆盖，否则从旁路仍可错调。

## 三路对比（按判据）

| 判据 | A（id 带单元） | B（名字一致性校验） | D（句柄带 unit tag） |
|---|---|---|---|
| C1 不落第三函数 | ✓ | ✓（改判为明确失败） | ✓ |
| C2 不依赖 `local` | ✓ | ✓ | ✓ |
| C3 失败可见 | ✓（需补文案） | ✓（自带名字） | ✓ |
| C4 不动 `names` 语义 | ✓ | ✓ | ✓ |
| C5 序列化/编码/缓存 | ✗ 需升版本（指令+MIR+缓存） | ✓ 零改动 | △ `Value` 加字段需升载荷版本 |
| C6 性能 | ✓ | ✓ | ✓ |
| 主要反例 | 旧缓存/序列化静默错读；`local_id!` 双语义并存；无诊断 | **同名不同体**（K14 同族）漏；空名/闭包路径未覆盖；私有函数只能失败不能恢复 | **`SourceId` 不可当 unit tag（实测 `unit=0` 全 `src=0`）**；`source_id=None`；闭包/`feval` 旁路 |
| 触上游公共契约 | 是（`FunctionId`） | **否** | 是（`Value`） |

## 结论（建议，供 Leader/评审门裁决）

1. **先 B 止血**：它不触 `runmat-types` / `runmat-value` / 指令编码，能立刻把"静默错调"变成"明确失败"，而且用的是**已经存在的 `name` 字段**（`runmat-value\src\value.rs:49-52`）。必须同时覆盖 `Closure` 与 `feval` 的 Method 分支。
2. **根治选 D，但 unit tag 必须新建**，不得复用 `SourceId`（实测反例见上）。落地前：`.before` 副本四元组、vendor patch 编号（沿用 P10 体系）、原子替换（`*.new` + rename）、`cargo run -p xtask -- layers` 违规边=0、载荷升版本 + CHANGELOG。
3. **不建议 A**：它与 D 目标重叠但代价最大（MIR/缓存/序列化全域），且**不解决**"名字不可解析时无诊断"的问题；只有在"D 的 `Value` 载荷升版不可接受"时才回头考虑。
4. 三路都**不能**只改 `CallableFallbackPolicy`（见 `S3-findings.md` §5.0：`local` 恒 true，兜底路径从未被触发）。

## 更正（2026-12-09 03:05，追加不改原文）

本文 B 路「反例 3」写「`Value::Closure` 没有 name 字段」，**此说错误**。实测：

```
runmat-value\src\callable\closure.rs:5      pub function_name: String,
runmat-value\src\callable\closure.rs:6      pub bound_function: Option<usize>,
```

`Closure` 有 `function_name`，**B 可以覆盖闭包**。真正的旁路是 `runmat-runtime\src\builtins\acceleration\gpu\arrayfun.rs:991-993`：把 `BoundFunctionHandle{name,function}` 转成 `Callable::Closure{ function_name: name, bound_function: Some(function) }` 后**按 id 直调**，名字被搬走但从未校验。详见 `k13-fix-design-b-d.md` §0/§1.3 G4。**上表的判据 C1–C6 不变。**

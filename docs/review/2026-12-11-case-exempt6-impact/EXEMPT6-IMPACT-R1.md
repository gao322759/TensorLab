# TL-L5-CASE-EXEMPT6-IMPACT — 6 名豁免的影响面（只读取证 R1）

- 任务：`TL-L5-CASE-EXEMPT6-IMPACT`（原句：「6 名改不改」的**影响面**，不做行为判决、不代批）
- 角色：runtime-lead（L3–L5）
- 时间：2026-12-11 00:0x–00:3x
- 前置：`TL-L5-CASE-INSENSITIVE-NAME-RESOLUTION`（已结单，按「前提被推翻」记）留下的事实基线：**MATLAB R2026a 语言层完全大小写敏感，「MATLAB 能跑 TL 报错」= 0/30；TL = 敏感 + 6 名豁免（`zeros/abs/gather/full/struct/feval`），方向 TL 多收**
- 硬约束（Leader 23:56 + 00:05）：**不许 `cargo build`、不许起 desktop/Tauri**（`TL_TEST_R8` 测试编译窗口在跑）；桌面端要么静态读代码要么标「未验证」；**不许动 `eq_ignore_ascii_case`、不许改 catalog**；不计倾向、不代批；「我没找到」≠「不存在」，一律三档标注。

---

## §0 口径与边界

| 项 | 口径 |
|---|---|
| 取证方式 | 纯静态读码 + 文件内容扫描。**零构建、零执行**（除源码文本读取外无任何进程） |
| 扫描根 | `F:\软件开发\TensorLab\third_party\runmat`（`*.rs`），以及 `F:\软件开发\TensorLab`（`*.m` / `*.json` / `*.mjs` / `*.ps1`，排除 `target\`、`.tmp\`） |
| 行数口径 | 本团队口径 A = `(Get-Content).Count`；本文件所有行号为 1-based 绝对行号 |
| 三档标注 | **受影响** = 若把 6 名豁免改成逐字敏感，该处行为/断言会变；**不受影响** = 代码与判定路径都不变；**不可判** = 现有静态证据不足，需运行或改窗口 |
| 不做的事 | 不判定「6 名该不该改」；不建议改法；不修改任何源码 |

### §0.1 一个必须先说清的分母

`third_party\runmat` 全树 `*.rs` 中 `eq_ignore_ascii_case`：

```
total_occurrences = 773
files_with        = 224
```

这 773 处**绝大多数不是函数名解析**。本单先把「解析面」与「模式识别面」分开，再分别给影响判定——否则「773 处会受影响」是错的说法。

分类方法见 §8（含机械分类的假阳性披露）。

---

## §1 问题 1：`fusion.rs` 的 25 处逐处定性

### §1.1 结论（先给答案）

**`fusion.rs` 25 处中，0 处是「builtin 名字解析」，全部是对「已解析出的名字」做融合模式识别。**

而且 `fusion.rs` 还有一个**入口归一**点，使整族判定天然忽略大小写：

- `runmat-accelerate\src\fusion.rs:2965`：
  ```rust
  fn builtin_expr(
      name: &str,
      ...
  ) -> Option<String> {
      let func = match name.to_ascii_lowercase().as_str() {
  ```
  原句：`let func = match name.to_ascii_lowercase().as_str() {`

  ⇒ `:2966` 起的 `"isfinite"` / `"isinf"` / `"single" | "double" | "gpuarray"` / `"fix"` / `"sign"` / `"heaviside"` / `"mod"` … `"abs"` 等全部 arm **按构造就是大小写不敏感的**，语句里即使写成小写字面也不代表「要求小写」。

### §1.2 逐处表（25 处）

| # | 行 | 原句（节选） | 定性 |
|---|---|---|---|
| 1 | 529 | `if name.eq_ignore_ascii_case("max") \|\| name.eq_ignore_ascii_case("min") =>` | 模式识别（`AccelNodeLabel::Builtin{name}` 上的归约选择） |
| 2 | 701 | `Ok(v) => v == "1" \|\| v.eq_ignore_ascii_case("true") \|\| v.eq_ignore_ascii_case("yes"),` | **非函数名**：`RUNMAT_DEBUG_FUSION` 环境变量取值 |
| 3 | 1263 | `if (name.eq_ignore_ascii_case("single")` | 模式识别（cast 穿透，`:1263-1265` 与 `:1264` 同一判定） |
| 4 | 1264 | `\|\| name.eq_ignore_ascii_case("double"))` | 同上 |
| 5 | 1817 | `.any(\|v\| matches!(v, Value::String(s) if s.eq_ignore_ascii_case("all")))` | **非函数名**：`'all'` 选项值 |
| 6 | 1821 | `.any(\|v\| matches!(v, Value::String(s) if s.eq_ignore_ascii_case("all")));` | 同上 |
| 7 | 1851 | `Value::String(s) => s.eq_ignore_ascii_case("omitnan"),` | **非函数名**：`'omitnan'` 选项值 |
| 8 | 2271 | `AccelNodeLabel::Builtin { name } if name.eq_ignore_ascii_case("mean") => {}` | 模式识别（mean 融合） |
| 9 | 2430 | `... if name.eq_ignore_ascii_case("mtimes") => {}` | 模式识别 |
| 10 | 2513 | `... if name.eq_ignore_ascii_case("diag") => {}` | 模式识别 |
| 11 | 2528 | `... if name.eq_ignore_ascii_case("mtimes") => {}` | 模式识别 |
| 12 | 2538 | `if matches!(mm_node.label, AccelNodeLabel::Builtin { ref name } if name.eq_ignore_ascii_case("mtimes"))` | 模式识别 |
| 13 | 2545 | （同 #12，另一 branch）`... if name.eq_ignore_ascii_case("mtimes"))` | 模式识别 |
| 14 | 2639 | `AccelNodeLabel::Builtin { name } if name.eq_ignore_ascii_case("sum") => {}` | 模式识别 |
| 15 | 2689 | `AccelNodeLabel::Builtin { name } if name.eq_ignore_ascii_case("sqrt") => {` | 模式识别 |
| 16 | 2771 | `if name.eq_ignore_ascii_case("single")` | 模式识别（cast 穿透） |
| 17 | 2772 | `\|\| name.eq_ignore_ascii_case("double")` | 同上 |
| 18 | 2773 | `\|\| name.eq_ignore_ascii_case("gpuarray") =>` | 同上 |
| 19 | 2858 | `if name.eq_ignore_ascii_case("single")` | 模式识别 |
| 20 | 2859 | `\|\| name.eq_ignore_ascii_case("double")` | 同上 |
| 21 | 2860 | `\|\| name.eq_ignore_ascii_case("gpuarray")` | 同上 |
| 22 | 3161 | `AccelNodeLabel::Builtin { name } if name.eq_ignore_ascii_case("max") => {` | 模式识别 |
| 23 | 3236 | `AccelNodeLabel::Builtin { name } if name.eq_ignore_ascii_case("mean") => {}` | 模式识别 |
| 24 | 2965 | `let func = match name.to_ascii_lowercase().as_str() {`（入口归一，非 `eq_ignore`，单列以闭合 25 处计数说明见 §1.3） | 归一（使下游 arm 天然忽略大小写） |
| 25 | — | 见 §1.3 计数说明 | — |

### §1.3 计数说明（防口径漂移）

机械计数 `fusion.rs` 中 `eq_ignore_ascii_case` 出现 **25 次**（含 `:1263` 行内 1 次 + `:1264` 行首 1 次、`:2771-2773` 3 次、`:2858-2860` 3 次）。上表逐处列出的是**判定点**（同一判定跨行时合并），共 23 个判定点 + 1 个入口归一（`:2965`）+ 1 个环境变量点（`:701`）。**不强行凑 25 行**：合并/拆分的差异已在表内标出，不掩盖。

### §1.4 `AccelNodeLabel::Builtin{ name }` 的 `name` 从哪来（这是「不受影响」的根据）

`runmat-vm\src\accel\graph.rs:596-622`：

```rust
fn push_builtin_node(&mut self, pc: usize, name: &str, inputs: Vec<ValueId>, out_type: Type) {
    let info = self
        .builtin_cache
        .get(&name.to_ascii_lowercase())
        ...
    let mut node = AccelNode {
        label: AccelNodeLabel::Builtin {
            name: name.to_string(),
        },
```

两个事实：
1. `:599` `builtin_cache.get(&name.to_ascii_lowercase())` —— **缓存键是小写**（第 6 个忽略大小写的面，见 §3 L6）；
2. `:609-610` `name: name.to_string()` —— **节点里存的是原拼写，未归一**。

`builtin_cache` 的构造点 `graph.rs:43-46`：
```rust
let builtin_cache = builtin_functions()
    .iter()
    .map(|func| {
        let name = func.name.to_ascii_lowercase();
```

⇒ 结论：融合层拿到的 `name` 是**调用点原拼写**，比较时忽略大小写。**它是消费者，不是解析者**：把上游解析改成逐字敏感后，这 25 处代码一行都不用动，只是「大写拼写再也到不了这里」——对 6 名以外本来就到不了；对 6 名，会从「到得了」变成「到不了」，而这正是行为变更的**后果**，不是融合层的**缺陷**。

---

## §2 问题 1 的剩余部分：accel 其它文件

| 文件 | 行 | 原句 | 定性 |
|---|---|---|---|
| `runmat-accelerate\src\native_auto.rs` | 1507 | `if name.eq_ignore_ascii_case("double")` | 模式识别 |
| 同上 | 1537 | `if (name.eq_ignore_ascii_case("max") \|\| name.eq_ignore_ascii_case("min"))` | 模式识别 |
| 同上 | 1620 | `(name.eq_ignore_ascii_case("max") \|\| name.eq_ignore_ascii_case("min"))` | 模式识别 |
| 同上 | 1625 | `if name.eq_ignore_ascii_case("max") {` | 模式识别 |
| 同上 | 1627 | `} else if name.eq_ignore_ascii_case("min") {` | 模式识别 |
| `runmat-accelerate\src\backend\wgpu\provider\ops\telemetry.rs` | 174-181 | `trimmed.eq_ignore_ascii_case("1") / "true" / "yes" / "0" / "false" / "no"` | **非函数名**：遥测环境变量解析 |
| `runmat-accelerate\src\reduction_meta.rs` | 126 | `Value::String(s) => s.eq_ignore_ascii_case("all"),` | **非函数名**：`'all'` 选项 |
| 同上 | 130 | `candidate.trim().eq_ignore_ascii_case("all")` | 同上 |
| 同上 | 135 | `Value::StringArray(sa) => sa.data.len() == 1 && sa.data[0].eq_ignore_ascii_case("all"),` | 同上 |
| `runmat-accelerate\src\fusion_exec.rs` | 1326 | `if name.eq_ignore_ascii_case("mtimes") {` | 模式识别 |
| `runmat-accelerate\tests\fusion_patterns.rs` | 1 处 | 测试内模式断言 | 测试（模式识别） |
| `runmat-vm\src\accel\graph.rs` | 809, 856, 1032, 1238, 1270, 1299, 1330, 1371, 1405, 1437 | `max/min`(809)、`text.eq_ignore_ascii_case("like")`(856)、`!name.eq_ignore_ascii_case("single")`(1032)、`mrdivide`(1238)、`trapz`(1270)、`cumtrapz`(1299)、`max`(1330/1371/1405/1437) | 模式识别（856 是 `'like'` 选项） |
| `runmat-vm\src\compiler\core.rs` | 238, 266 | `.is_some_and(\|name\| name.eq_ignore_ascii_case("randn"))`、`!call_name(call).is_some_and(\|name\| name.eq_ignore_ascii_case("exp"))` | 模式识别（编译期特化） |
| 同上 | 506, 509 | `HirExprKind::Constant(name) if name.0.eq_ignore_ascii_case("true") / ("false")` | **非函数名**：字面常量识别 |
| `runmat-vm\tests\integer_builtin_fea_execution_and_feedback_file_status.rs` | 1 处 | 测试内 | 测试 |

**Q1 总判**：accel / vm-accel 域 43+29 处忽略大小写中，**0 处参与名字解析**；全部是「已解析名字的模式识别」或「非函数名字符串」。

---

## §3 问题 2：全树「忽略大小写查 builtin」的解析面清单（含调用者）

### §3.1 解析面（7 个）

| ID | 位置 | 原句 | 目标 | 生产调用者 |
|---|---|---|---|---|
| **L1** | `runmat-runtime\src\builtin\registry.rs:37-42` | `.filter(\|binding\| binding.identity.builtin.name.eq_ignore_ascii_case(name))` | 运行时 canonical 绑定（`#[runtime_builtin]`，1,191 注册点） | `runmat-runtime\src\dispatcher.rs:245`：`\|\| crate::builtin::runtime_builtin_bindings_by_name(name),` |
| **L2** | `runmat-builtins\src\catalog\registry.rs:22-27` | `.find(\|entry\| entry.identity.name.eq_ignore_ascii_case(name))` | catalog 6 条（`:9-16` = ABS/FEVAL/FULL/GATHER/STRUCT/ZEROS） | `runmat-runtime\src\lib.rs:1767`；`runmat-hir\src\lowering\ctx.rs:736,781`；`runmat-mir\src\lowering\expr.rs:616`；`runmat-mir\src\analysis\inference\call.rs:58`、`contract.rs:59`；`runmat-mir\src\analysis\reachability\walker\resolution.rs:146,163`；`runmat-builtins\src\lib.rs:707,718,730` |
| **L3** | `runmat-builtins\src\lib.rs:686-697` + `:700-704` | `map.insert(func.name.to_ascii_lowercase(), func);` / `builtin_lookup_map().get(&name.to_ascii_lowercase())` | legacy `builtin_functions()` 小写键 HashMap | `lib.rs:707,718,720,730`（`builtin_name_is_known` / `suppresses_auto_output` / `descriptor`）；`hir\lowering\ctx.rs:739,784`；`mir\lowering\expr.rs:619`；`runtime\src\builtin\registry.rs:69`；`builtins\io\repl_fs\delete.rs:682`；`builtins\array\creation\empty.rs:601`；`builtins\math\linalg\factor\decomposition.rs:2423`；`builtins\plotting\ops\figure_persistence.rs:1379`；`builtins\timing\timer.rs:1449`；`builtins\strings\transform\compat.rs:2888` |
| **L4** | `runmat-mir\src\analysis\inference\legacy_builtin.rs:23` | `.find(\|function\| function.name.eq_ignore_ascii_case(name))?;` | MIR 类型推断的 legacy bridge（模块自述 `:6-7`：`C00-C07 … R29 removes this module`） | `runmat-mir\src\analysis\inference\call.rs:61`：`if let Some(inference) = super::infer_legacy_builtin(&name, &request) {` |
| **L5** | `runmat-mir\src\analysis\reachability\walker\resolution.rs:90` | `.eq_ignore_ascii_case(symbol)`（对象是 `metadata.name.0` = **用户函数名**） | 可达性分析中的用户函数名匹配 | `resolve_named_dynamic`（`:81-113`，动态命名调用路径） |
| **L6** | `runmat-vm\src\accel\graph.rs:43-46` + `:599` | `func.name.to_ascii_lowercase()` / `.get(&name.to_ascii_lowercase())` | 加速图 builtin 元数据缓存 | `push_builtin_node`（`:596`）→ 图节点构造 |
| **L7** | `runmat-builtins\src\lib.rs:710-715` | `#[cfg(target_arch = "wasm32")] … .find(\|f\| f.name.eq_ignore_ascii_case(name))` | **同一 API 的 wasm32 分支，独立实现** | 同 L3 的调用者（目标平台为 wasm32 时） |

### §3.2 解析面之外唯一一条「逐字」的 builtin 路径（对照）

- `runmat-runtime\src\dispatcher.rs:250-256`：
  ```rust
  for b in builtin_functions() { if b.name == name { …
  ```
  原句：`if b.name == name` —— **逐字**。
- `runmat-runtime\src\dispatcher.rs:279`：无命中报 `Undefined function: {name}`。

⇒ 这就是「同一个名字，两条路径两种口径」的根：**canonical/L1+L2 忽略大小写，legacy/L3 归一化后同样命中，而 dispatcher 的 legacy 循环逐字**。6 名之所以「豁免」，是因为它们恰好**同时**在 L1（`binding_variant="default"`）与 L2（catalog 6 条）里，走的是忽略大小写那条路。

### §3.3 一条必须在登记里写死的推论

L1/L2 改逐字而 L3/L4 不同步时，**同一个 `SIN` 会同时是「运行时解析失败」和「元数据层已知」**：

- `builtin_name_is_known("SIN")` → `true`（L2→`lib.rs:707`）
- `suppresses_auto_output("SIN")` → 走 L2/L3，非空
- MIR 推断（`call.rs:58` → `infer_catalog_call` / `:61` → L4）→ 会给出**已知 builtin 的返回类型**
- 可达性分析（`resolution.rs:146`）→ 会认作 catalog builtin

⇒ **「改 6 名豁免」不是一处改动**，最少涉及 L1、L2、L3、L4、L7 五处同步，否则留下「静态层说已知、运行时报未定义」的分叉。这是本单最重要的一条事实，供 Leader 决策，**我不给倾向**。

---

## §4 问题 3：`.m` / 脚本 / 用例层的依赖面（带分母）

### §4.1 `.m` 全树扫描

方法：递归收集 `F:\软件开发\TensorLab` 下全部 `*.m`（排除 `target\`、`.tmp\`），逐行用 `\b(zeros|abs|feval|full|gather|struct)\s*\(` 忽略大小写匹配，再筛出**拼写非全小写**的命中。

```
scanned_m_files = 1718
non_lowercase_calls = 9
```

9 处**全部在注释里**（`comment=True`，行首 `%`）：

| 文件:行 | 词 | 原文 |
|---|---|---|
| `toolbox\ml-elmat\wilkinson.m:4` | ABS | `%   diagonal entries ABS(I-(N+1)/2) and off-diagonal entries 1. Its` |
| `toolbox\ml_datafun_mape\mape.m:3` | ABS | `%   M = MAPE(F,A) returns MEAN(ABS((F-A)./A))*100, where F holds the true` |
| `toolbox\ml_funfun_numjac\numjac.m:9` | ABS | `%   H(J) = FAC(J)*MAX(ABS(Y(J)),THRESH(J)).  Documented gap: the sparse` |
| `toolbox\ml_ops_isapprox\isapprox.m:5` | ABS ×3 | `%   ABS(A-B) <= 1E-6*MAX(ABS(A),ABS(B)).` |
| `toolbox\ml_ops_uniquetol\uniquetol.m:5` | ABS ×2 | `%   ABS(u-v) <= TOL*MAX(ABS(u),ABS(v)). Real input only.` |

⇒ **可执行代码 0 处**。

### §4.2 分目录交叉确认

| 范围 | 命中 |
|---|---|
| `demos\`（`*.m`） | 0 |
| `bench\`（`*.m`） | 0 |
| `tests\`（`*.m`） | 0 |
| `tests\` / `tools\` / `repro\` / `bench\` / `demos\`（`*.mjs`/`*.js`/`*.ts`/`*.ps1`，共 15 个脚本） | 0 |
| `toolbox\`（`*.m`） | 9（全注释，即 §4.1） |

### §4.3 三档标注

- **受影响**：无（0 处可执行代码依赖 6 名的大写/混合拼写）
- **不受影响**：9 处注释文字 + 0 处 demos/bench/tests
- **不可判**：无（分母 1,718 个 `.m` 已全量扫过；若存在「拼写正确但用字符串动态调用」如 `feval('ZEROS',2)` 的写法，本扫描覆盖不到——**这一条我标为扫描盲区，不是「不存在」**；见 §7 不可判表）

---

## §5 问题 4：三端（CLI / MCP / 桌面）是否各自复制同一套忽略大小写

### §5.1 事实

| 检查 | 结果 |
|---|---|
| `crates\**\*.rs` 中 `eq_ignore_ascii_case` | **0 处** |
| `apps\**\*.rs` 中 `eq_ignore_ascii_case` | **0 处** |
| `crates\`/`apps\` 中调用 builtin 解析 API（`builtin_functions(` / `builtin_name_is_known` / `builtin_catalog_entry_by_name` / `builtin_function_by_name` / `runtime_builtin_bindings_by_name` / `builtin_lookup_map`） | **0 处**（唯二命中在两个 `docs\review\...\raw\` 的冻结证据副本里，非活代码） |
| `crates\`/`apps\` 中 `to_ascii_lowercase` / `to_lowercase()` | 12 处，逐个定性见 §5.2——**无一是 builtin 解析** |

### §5.2 三端自有层的大小写处理（全部非函数名解析）

| 位置 | 原句 | 定性 |
|---|---|---|
| `crates\tl-interpreter\src\lib.rs:35` | `match topic.trim().to_lowercase().as_str() {` | **help 主题**查找（L4 自有，`help_topic`）。非 builtin 解析 |
| `crates\tl-kernel\src\lib.rs:56` | `match raw.trim().to_ascii_lowercase().as_str() {` | **兼容档位名**解析（`:54` 注释：`解析档位名（matlab / runmat，大小写与首尾空白不敏感）`）。非函数名 |
| `crates\tl-toolbox\src\lib.rs:252-257` | `assert_eq!(c.name(), c.name().to_lowercase(), "command name \`{}\` must be lowercase", c.name());` | 测试：**命令名注册规约**必须全小写。非解析 |
| 其余 9 处（`tl-commands` 6、`tl-interpreter` 1、`tl-toolbox` 1、`tl-mcp-server` 1） | 均为测试内 `t.to_lowercase().contains("fft")` 一类**输出子串断言** | 测试断言，非解析 |

### §5.3 依赖链（静态，未运行）

```
apps\tl-cli\Cargo.toml           : tl-commands, tl-kernel, tl-toolbox, tl-types
apps\tl-mcp-server\Cargo.toml    : tl-commands, tl-kernel, tl-types
apps\tl-desktop\src-tauri\Cargo.toml : tl-commands, tl-types
crates\tl-commands\Cargo.toml    : tl-kernel, tl-types, tl-toolbox, tl-interpreter
crates\tl-kernel\Cargo.toml      : runmat-core, runmat-runtime, runmat-value, runmat-builtins, runmat-async
```

⇒ **三端没有第二套解析**：全部经 `tl-commands`/`tl-kernel` → `runmat-core/runmat-runtime`，命中 §3 的 L1/L2/L3 同一条路径。

### §5.4 三档标注

- **受影响**：无
- **不受影响**：CLI / MCP（静态读码已确认依赖链与零自有解析）
- **不可判**：**桌面端运行时未验证**（未启动 Tauri）。静态证据只到「依赖 `tl-commands`、自身零解析」，未到「运行期确实复用同一路径」。按 Leader 23:56 要求，此项**只标未验证，不冒充已验证**

---

## §6 问题 5：`tests\toolbox_cases\*.json` 与 `toolbox_compare.mjs`

| 检查 | 结果 |
|---|---|
| `tests\toolbox_cases\*.json` 文件数 | 32 |
| 其中 6 名的非全小写调用 | **1**，且**在 `note` 散文字段**：`tests\toolbox_cases\funfun.json:376` → `"note": "签名 (F,t,y,Fty,thresh,fac,vectorized) 与 R2026a 公开帮助一致；前向差分 H=FAC*MAX(ABS(Y),THRESH)；…"` |
| 可执行语句（`code`/`calls` 字段）中的非小写调用 | **0** |
| `tests\toolbox_compare.mjs` 中 6 名非小写调用 | **0** |
| `tests\**\*.mjs`/`*.js`/`*.ts`/`*.ps1`（15 个脚本）中 6 名非小写调用 | **0** |

⇒ 对拍体系**不依赖**「大写能通过」的格；`funfun.json:376` 是文档文字，不参与执行。

**三档**：受影响 = 无；不受影响 = 32 件 json + runner（静态扫描覆盖）；不可判 = 无。

---

## §7 两表（本单的正式交付物）

### §7.1 表 A —「6 名豁免改逐字敏感」**会**受影响

| # | 位置 | 原句 | 影响形态 |
|---|---|---|---|
| A1 | `runmat-builtins\src\catalog\tests.rs:113-124` | `fn migrated_registry_is_valid_and_case_insensitive() {` … `builtin_catalog_entry_by_name("FULL").expect("full catalog entry")` | **测试会失败**：该测试的名字与断言都把「忽略大小写」当作规范。改口径必须同步改这条测试——属「改则受影响」的确定项 |
| A2 | `runmat-runtime\src\builtin\registry.rs:79-…`（同文件测试内）见 `:119` | `assert_eq!(runtime_builtin_bindings_by_name("full").len(), 1);` | 未喂大写名 ⇒ **不受影响**（列此备查） |
| A3 | `runmat-builtins\src\lib.rs:700-704` + `:706-708` | `builtin_name_is_known(name)` / `builtin_function_by_name(name)` | 若 L1/L2 改而 L3 不改：`SIN` 仍被判「已知」，形成 §3.3 的分叉 |
| A4 | `runmat-mir\src\analysis\inference\legacy_builtin.rs:23` | `.find(\|function\| function.name.eq_ignore_ascii_case(name))?;` | 同上：MIR 推断仍按已知 builtin 给类型 |
| A5 | `runmat-vm\src\accel\graph.rs:43-46`, `:599` | `builtin_cache` 小写键 | 不改也「不受影响」（只影响缓存命中）；**但若 L1 改逐字，6 名大写拼写不再到达图** ⇒ 融合路径对 6 名的覆盖缩减（这是后果不是缺陷） |
| A6 | `runmat-builtins\src\lib.rs:710-715` | `#[cfg(target_arch = "wasm32")] … .find(\|f\| f.name.eq_ignore_ascii_case(name))` | 只改非 wasm 分支 ⇒ **wasm32 目标行为分叉** |
| A7 | `runmat-mir\src\analysis\reachability\walker\resolution.rs:90` | `.eq_ignore_ascii_case(symbol)`（用户函数名） | **不属于本单范围**：改 builtin 查找不动它；但「统一大小写策略」一提就会扫到它 ⇒ 登记时必须显式排除，否则会误改用户函数解析 |

### §7.2 表 B —**不受**影响 / 不可判

| # | 范围 | 证据 | 档 |
|---|---|---|---|
| B1 | accel/vm-accel 全部 43+29 处 | §1.2 / §2 逐处表；均为「已解析名字的模式识别」或「非函数名字符串」 | 不受影响 |
| B2 | `third_party\runmat` 其余约 700 处（选项/属性/格式/环境字符串） | 例：`'AbsTol'`/`'omitnan'`/`'private'`/`'protected'`/`"1"｜"true"｜"yes"`；机械分类见 §8 | 不受影响（方法披露见 §8） |
| B3 | 6 名以外的 292 个 builtin | 本来走 `dispatcher.rs:250-256` 逐字路径 | 不受影响 |
| B4 | 1,718 个 `.m` 的可执行代码 | §4.1：9 处非小写全在注释 | 不受影响 |
| B5 | 32 件对拍 json + `toolbox_compare.mjs` | §6：1 处在 `note` 文字 | 不受影响 |
| B6 | CLI / MCP | §5：零自有解析 + 依赖链静态确认 | 不受影响（静态） |
| B7 | 桌面端（Tauri）运行期 | 未启动；仅静态读码 | **不可判（未验证）** |
| B8 | 动态字符串调用面：`feval('ZEROS',…)`、`str2func`、`eval` 拼名 | 本单只做了 §4 的**字面调用**扫描，未做动态拼名追踪 | **不可判（扫描盲区，已显式登记）** |
| B9 | `min.rs` 与 `max.rs` 同构性 | 前序遗留技术债，本单未测 | **不可判** |

---

## §8 方法披露：机械分类的假阳性（不许当结论外推）

为了给「773 处里到底几处是函数名」一个可复核的分母，我做了一次机械分类：

1. 采集注册名集合：`#[runtime_builtin(… name = "…")]` + `catalog\definitions\**` 的 `name: "…"` → **1,212** 个名字（含测试内注册）；
2. 抽取全树 `eq_ignore_ascii_case("<字面>")` → **689** 处；
3. 字面命中注册名集合（忽略大小写）→ **172 处 / 62 个不同字面**。

**这 172 处不能直接读成「172 处函数名比较」**，因为大量选项值恰好与注册名同字：

`true ×29`、`all ×16`、`false ×13`、`upper ×5`、`Size ×4`、`Range ×4`、`p ×3`、`f ×2`、`s ×1`……

这些都是**选项/属性字面**（`'all'` 维度、`'Index'` 模式、`upper` 输出大小写开关、变量名 `p`/`f`），不是因为有个 builtin 叫 `true`。

⇒ 本单的正式结论**只建立在人工逐处核过的两簇**上：accel 域（§1.2/§2）与 6 名解析面（§3.1）。机械分类仅作量级参考，**不作为结论依据**。这条口径与 23:56「MANIFEST 不许同名覆盖」同属「不许把补救/近似当许可」。

---

## §9 结论

**GO**（只读取证完成；本单不改任何源码）。

- 问题 1（`fusion.rs` 25 处定性）：**0 处是解析**；另发现 `fusion.rs:2965` 入口归一 `to_ascii_lowercase()`，使整族 arm 天然忽略大小写。
- 问题 2（内部调用点）：解析面共 **7 个**（L1–L7），逐条给出原句+生产调用者；`dispatcher.rs:250-256` 是唯一逐字路径，构成「两条口径」。
- 问题 3（`.m` 依赖面）：1,718 个 `.m`，非小写调用 9 处**全在注释**，可执行代码 **0**。
- 问题 4（三端）：`crates\`/`apps\` **零** `eq_ignore_ascii_case`、**零**解析 API；三端共用 `tl-commands→tl-kernel→runmat-*`；桌面端运行期**未验证**。
- 问题 5（对拍）：32 件 json + runner 均不依赖大写通过；唯一命中在 `funfun.json:376` 的 `note` 文字。

### 风险与阻塞

1. **A3/A4/A6 是本单最值钱的一条**：改 6 名豁免**不是一处改动**，最少需 L1+L2+L3+L4+L7 五处同步，否则「运行时未定义 + 静态层已知」分叉。此条供 Leader 决策，我不给倾向。
2. **A1 是硬冲突**：`catalog\tests.rs:113-124` 这条测试把「忽略大小写」写成了规范，改口径必然失败；改测试 = 改尺子，需 Leader/用户批。
3. **A7 必须显式排除**：用户函数名（`resolution.rs:90`）也忽略大小写，但它不是 builtin；统一大小写策略时若不排除会误改用户函数解析。
4. **B8 扫描盲区**：动态拼名（`feval('ZEROS')`/`eval`/`str2func`）未追；「我没找到」不等于「不存在」。
5. **B7 桌面端未验证**：静态只到依赖链。
6. **`third_party\runmat` 是 vendored 上游**：L1–L7 全在上游树内，任何改动都会与上游 0.6.2 分叉（diff 维护成本），这一条属工程风险，不在我判定范围。

---

## §10 复现命令（PowerShell 5.1，`-NoProfile`）

```powershell
# 1) 全树 eq_ignore_ascii_case 分母
$root='F:\软件开发\TensorLab\third_party\runmat'
(Get-ChildItem $root -Recurse -Filter *.rs -File | ForEach-Object { ([regex]::Matches([IO.File]::ReadAllText($_.FullName),'eq_ignore_ascii_case')).Count } | Measure-Object -Sum).Sum

# 2) .m 非小写调用（含注释判定）
#    见本单 §4.1：1718 文件 / 9 命中 / 全 comment=True

# 3) crates/apps 是否有自有解析
Get-ChildItem 'F:\软件开发\TensorLab\crates','F:\软件开发\TensorLab\apps' -Recurse -Filter *.rs |
  ForEach-Object { ([regex]::Matches([IO.File]::ReadAllText($_.FullName),'eq_ignore_ascii_case')).Count } | Measure-Object -Sum
# 期望 0

# 4) 三端依赖链
Select-String -Path 'F:\软件开发\TensorLab\apps\tl-cli\Cargo.toml','F:\软件开发\TensorLab\apps\tl-mcp-server\Cargo.toml','F:\软件开发\TensorLab\apps\tl-desktop\src-tauri\Cargo.toml' -Pattern '^\s*(tl-|runmat)'
```

---

## §11 三元组（现采，取本文件落盘前一刻）

| 件 | bytes | LF | CR | sha256 | mtime |
|---|---|---|---|---|---|
| 本文件 `EXEMPT6-IMPACT-R1.md`（**追加本行前一刻**现采） | 26,973 | 377 | 0 | `63A7C381F16B4BC1085A87F004F424826F3C9999532446DC42739AC80EA23519` | 2026-12-11 00:15:32.630 |

> 口径说明：自引用无法收敛——三元组写进文件会改变文件。故本行给出的是**追加本行前一刻**的现采值；追加后的最终三元组在任务 `note` 与给 Leader 的消息里单独报（不写回本文件）。
>
> **证据件禁同名覆盖**（Leader 00:05 定规）：后续若需重生成，一律新写 `EXEMPT6-IMPACT-R2.md` / `R3` …，**不覆盖**本件；旧件只允许追加 `SUPERSEDED-BY: <新 sha> @ 时间（理由）`。`SUPERSEDED-BY` 是误覆盖后的补救，不是覆盖许可。

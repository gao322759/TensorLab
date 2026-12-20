# RUN-EXPR-ECHO：A 方案设计 + 风险评估（不写实现、不起编）

- 时间：2026-12-07 15:0x
- 作者：runtime-lead
- 依据：leader 14:58 裁定——落点以我 14:57 的纠正为准（`MirStmtKind::Expr` 臂，非 `Discard` 臂）；本轮只要"设计 + 风险评估"
- 状态：**设计文档**。未改源码、未起 cargo、未占构建窗口
- 影响面评估见同目录 `2026-12-07-run-expr-echo-impact.md`（结论：0）

---

## §0 结论先行

1. **"不新增字段"的方案可行**，而且比扩字段干净一个数量级：
   **N2 = 把"抑制"的表达式语句在 HIR→MIR 下降时降成 `MirStmtKind::Assign { place: Local(fresh_temp), value }`**，
   让 `MirStmtKind::Expr` 从此**只表示"该回显的表达式语句"**，编译臂无条件 `EmitStackTop + Pop`。
   代价：MIR 语义从"语句种类"承载，而不是新增字段 ⇒ **40 处 `MirStmtKind::Expr` 匹配点一处都不用动**（类型没变）。
2. **但 MIR 不是难点，回显守卫才是。** `run.rs:1348` 的 `take_last_value_output().is_none()` 是**整轮单槽守卫**：
   一旦一条语句的回显写进 `last_value_output`，后面**末条赋值语句**的结束期回显就会被它误抑制。
   这条不解决，canary ②（末条只回显一次）会以"少打了一行"的形式绿，而 `1+1` ⏎ `y = 1+2` 会丢 `y = 3`
   —— 比"MIR 加字段"更容易翻车，也更容易被漏掉。
3. **结论：该修复应在冻结复跑之后做**（影响面 0，复跑数据不依赖它；而它要动 4 个文件、跨 4 个 crate，含回显语义本身）。

---

## §1 "不新增字段"的方案可行性（优先回答 leader 的第一问）

### 1.1 N2（推荐）：抑制语句降成"写临时 local 的赋值"

**改法**：`runmat-mir/src/lowering/stmt.rs:69` 现在写的是

```rust
HirStmtKind::ExprStmt(expr, _) => {           // ← suppressed 被 `_` 吃掉
    let value = lower_expr_with_replacements(...)?;
    stmts.extend(effect_stmts_for_rvalue(&value, stmt.span));
    stmts.push(MirStmt { kind: MirStmtKind::Expr(value), span: stmt.span });
}
```

改成：

```rust
HirStmtKind::ExprStmt(expr, suppressed) => {
    let value = lower_expr_with_replacements(...)?;
    stmts.extend(effect_stmts_for_rvalue(&value, stmt.span));
    stmts.push(MirStmt {
        kind: if *suppressed || is_muted_rvalue(&value) {        // ① 分号抑制 ② 零输出调用
            MirStmtKind::Assign { place: MirPlace::Local(ctx.fresh_temp(stmt.span)), value }
        } else {
            MirStmtKind::Expr(value)
        },
        span: stmt.span,
    });
}
```

其中 `is_muted_rvalue(&MirRvalue)` = `matches!(value, MirRvalue::Call(c) if c.requested_outputs == RequestedOutputCount::Zero || c.syntax == CallSyntax::Command)`。

**为什么可行（代码级依据）**：

| 需要的能力 | 现状证据 |
|---|---|
| MIR 层能分配临时 local | `runmat-mir/src/lowering/ctx.rs:75-80` `fresh_temp(span) -> MirLocalId`，`kind: MirLocalKind::Temporary`, `binding: None` |
| 临时 local 是既有的一等概念（不是新发明） | `runmat-native-codegen/src/ir/function.rs:64` `MirLocalKind::Temporary => Self::Temporary`；`runmat-vm/src/compiler/core.rs:4379` 已在编译器里构造 Temporary；`runmat-mir/tests/lowering.rs:821/1838/1934` 已在断言 Temporary 的存在 |
| `Assign` 到 `Local(temp)` 的编译路径已存在 | `runmat-vm/src/compiler/core.rs` `compile_mir_assign` + `mir_place_slot`（Assign 是主路径，无新增分支） |
| 求值语义不丢 | `Assign` 先 `compile_mir_rvalue` 再 `StoreVar`，**表达式照样求值**（`undefined_x;` 仍报错），不像"直接删语句"那样丢掉未定义变量错误 |

**优点**：
- **零 MIR 类型改动** ⇒ 40 处匹配点一处不改（见 §2），Serialize 不涉及（§3），native-codegen / JIT 不需要新分支。
- 编译臂可写成**无条件**回显（判据全在 lowering 一处），条件 3 的"等价"变成"同一处 lowering 里的一张表"，可逐条对照 HIR `expr_emit_disposition`。

**代价 / 风险**：
1. 每个被抑制的表达式语句**多一个临时 local**（`var_count` 增大，`runner.rs:1136` 的 `vec![Value::Num(0.0); var_count]` 随之变大）。demos/sicpvt 里 `fprintf(...);` 很密集，量级是"每抑制语句 +1 slot"，需实测内存与 `vars` 列表是否泄漏 `varNNN`（临时 local `binding: None`，是否进 `id_to_name` 待验证）。
2. `MirStmtKind::Assign` 在分析层会触发 `record_mutation` 类语义？——lowering 里 `record_mutation` 只对真实 place 调用（`ctx.rs:2076/2092`），临时 local 不调用，需确认新增路径不误报。
3. `take_assign_delete_flag`（`core.rs:1134`）对临时 local 必须返回 false，否则会走 delete-assign 分支。需实测/单测钉住。

### 1.2 N1（备选，不推荐）：抑制语句降成 `MultiAssign { targets: [Discard], value }`

- 好处：复用已有的 `~` 丢弃路径（`core.rs` `compile_mir_multi_assign` → `compile_mir_output_target_store` 的 `Discard => emit(Pop)`），不新增 local。
- **不推荐的原因（代码级）**：`compile_mir_multi_assign` 在存 target 之前无条件 `emit(Instr::Unpack(targets.targets.len()))`；
  对 `1+1` 这种单值右值会走 `_ => compile_mir_rvalue` 再 `Unpack(1)`，语义依赖 Unpack 对单值的行为（未验证）；
  且 native-codegen 把 `MirStmtKind::MultiAssign` 一律当"多输出赋值"处理（`native-codegen/src/lowering/function.rs:274` `NativeRvalueResult::MultiAssignment(...)`），
  对一个非调用右值可能落到不支持分支。**风险高于 N2，收益只是省一个 local。**

### 1.3 S1 / S2（"新增字段/新增变体"，即 leader 14:43 设想的 A）

| 方案 | 形态 | 编译期是否被强制检查 | 40 处匹配点 | 格式面 |
|---|---|---|---|---|
| **S1** | `MirStmtKind::Expr { value, suppressed: bool }` | ✅ 所有 `Expr(value)` 位置→**编译错误**，强制逐个人工确认 | 40 处全部要改（机械，但必须逐个看） | variant 字段变更 |
| **S2** | 新增变体 `MirStmtKind::ExprEcho(MirRvalue)` | ❌ 有 `_ =>` 的 match 会**静默**把它归到"无值语句"，语义悄悄错 | 只需改穷尽 match，但有 `_ =>` 的 12+ 处会静默错 | 新增 variant |

**S1 的唯一优势**是"编译器逼你全看一遍"；N2 的优势是"根本不用看"。**S2 不推荐**（静默错误面）。

---

## §2 40 处匹配点逐类处置

### 2.1 若选 N2：**0 处需要改**

类型没变 ⇒ 全部原样编译。这是我推荐 N2 的主要理由：把"40 处逐个人工确认"降为"1 处 lowering + 1 处编译臂"。

### 2.2 若选 S1（供 leader 若坚持扩字段时评估工作量）

清单（`MirStmtKind::Expr` 出现点，非 target 目录）：

**A 类：取值/转发（`Expr(value)` → `Expr { value, .. }`，机械、无语义判断）——24 处**

- `runmat-mir`：`construct.rs:218`、`remap.rs:207`、`analysis/dataflow.rs:403`、`:603`、`:712`、
  `analysis/spawn_safety.rs:35`、`:125`、`:317`、`analysis/engine/call_graph.rs:31`、`:83`、`:105`、`:133`、
  `analysis/engine/flow.rs:179`、`:278`、`analysis/inference/contract.rs:29`、`analysis/reachability/walker/visit.rs:242`、
  `analysis/regions/discover.rs:260`、`:282`、`analysis/regions/uses.rs:29`、`lowering/stmt.rs:74`（构造点）
- `runmat-core`：`generic_native/dependencies.rs:173`
- `runmat-vm`：`compiler/core.rs:1137`（本次要改的那一处）

**B 类：测试构造/断言（要跟着改断言字段，属"改测试"但只是适配类型，不改语义期望）——6 处**

- `runmat-mir/tests/lowering.rs:88`、`:127`、`:504`、`:1209`、`:1811`；`runmat-mir/src/analysis/reachability/tests.rs:66`

**C 类：native-codegen 消费点（12 处，需判断"是否必须传下去"）**

- `ir/verify.rs:776`、`:796`、`:872`、`:904`、`:980`（校验器，只看 value，**`..` 即可**）
- `lowering/assembly.rs:329`、`lowering/function.rs:282`、`:285`、`:315`、`:349`、`lowering/inventory.rs:56`、
  `lowering/operation.rs:236`、`:278`（把语句翻成 native IR，**`..` 即可**，因为 suppressed 对 native 无语义——native 不回显）

**D 类：`runmat-jit/tests/generic_execution.rs`（构造 MIR 的集成测试）**

- 不在上面的 grep 里（它构造 `MirStmtKind` 但不写 `::Expr`），S1 下若构造 `Expr` 会编译报错，需逐个补 `suppressed: false`。

**逐类处置结论（S1 情形）**：A 类 24 处全部"`..` 即可、默认不动语义"；B 类 6 处补字段；C 类 12 处"`..` 即可"；
**只有 `compiler/core.rs:1137` 一处需要真正的判据逻辑**。所以即便走 S1，也是"1 处语义 + 39 处机械"。

---

## §3 Serialize / Deserialize 与产物影响

- `MirStmtKind` 派生 `Serialize, Deserialize`（`runmat-mir/src/stmt.rs`），`MirRvalue` 同样。
- **但全仓没有把 MIR 落盘或跨进程传输**：`runmat-canonical-codec/src`、`runmat-execution-artifact/src` 里
  对 `runmat_mir` / `MirStmt` 的引用 **0 处**；也没有任何 `serde_json::to_*`/`bincode` 处理 `MirProgram` 的调用点。
- `tests/`、`tools/`、`docs/` 下无 `.snap/.golden/.expected`（前一份影响面报告已核）。
⇒ **S1 的字段变更不需要迁移、不需要版本号**；N2 连字段都没变，更无影响。

---

## §4 JIT / native-codegen 是否有独立语义

- **回显只发生在 VM 侧**：`runmat-vm/src/ops/stack.rs:25-36 emit_stack_top` → `console::record_value_output`。
  `runmat-native-codegen`（及其上层 `runmat-jit`）**没有任何回显/console 写入**（grep `record_value_output` 的调用者只有
  `runmat-vm/src/ops/stack.rs:33/47`、`runmat-vm/src/call/builtins.rs:732`、`runmat-core/src/session/run.rs:1365/1378`）。
- ⇒ 对 native/JIT 路径，本轮修复只有两种影响：
  1. N2：被抑制的表达式语句变成"写临时 local"，native 侧按普通 `Assign` 编译（已有能力，`NativeLocalKind::Temporary` 已映射）。
  2. S1：新增字段在 native 侧被 `..` 忽略，行为不变。
- **必须实测确认的一点**（当前**未验证**）：当某函数被 native/JIT 接管执行时，其语句级回显由谁负责？
  如果 native 路径不产生 `record_value_output`，那么被 JIT 的函数在**非末条表达式**上仍然不会回显——
  即"修复只在解释执行路径生效"。这是本设计最大的口径风险，必须写进最终报告，不得写成"已全面对齐"。

---

## §5 回显守卫冲突（新发现，比 MIR 更硬的一格）

现状（P7 之后的 `runmat-core/src/session/run.rs`）：

```rust
// :1348 结束期回显的总闸
&& runmat_runtime::console::take_last_value_output().is_none()
```

- `console::record_value_output`（`runmat-runtime/src/console.rs:179`）除了写 console entry，**还会** `state.last_value_output = Some(value)`；
  `take_last_value_output`（`:210`）是**取值并清空**。
- 今天 run 路径上语句级回显几乎为零（`EmitStackTop` 全树无构造点），所以这把闸等价于"执行期有没有发生过值回显"。

**问题**：一旦每条未抑制表达式语句都 `EmitStackTop`，
`1+1` ⏎ `y = 1+2`（MATLAB：`ans = 2` 然后 `y = 3`）里：
`1+1` 的回显把 `last_value_output` 写成 `Some(2)` ⇒ 末条**赋值语句**走结束期回显时被 `:1348` 判为"已回显" ⇒ **`y = 3` 丢失**。
这不是理论推演，是单槽语义的直接后果。

**两条修法（都要动 `runmat-runtime` 或 `run.rs`）**：

- **G1（推荐）**：给 runtime 加一个"只写 console entry、不写 `last_value_output`"的入口（如 `record_value_output_inline`），
  `emit_stack_top` 改用它；同时 `run.rs` 结束期对**表达式语句**那一支（`is_expression_stmt && Inline`）不再重复渲染
  （因为 inline 已无条件覆盖），`last_value_output` 槽恢复给 P7 的失败守卫专用。
  触及：`runmat-runtime/src/console.rs`（+1 函数）、`runmat-vm/src/ops/stack.rs`（改调用）、`runmat-core/src/session/run.rs`（条件微调）。
- **G2**：把 `last_value_output` 换成"序号比较"（执行前快照 `seq`，结束后比 `seq`），
  触及 `runmat-runtime/src/console.rs`（+1 计数器 + 访问器）、`run.rs:1348`。
  G2 语义更直白，但要重新推演 P7 的 5 处逻辑与 canary 6 例。

⇒ **这条决定了修复的真实规模：MIR 1 处 + VM 2 处 + runtime 1 处 + run.rs 1 处，跨 4 个 crate。**
（其中 `runmat-runtime` / `runmat-core` 属 numeric 域，需按 P7 模式 diff 同步 + `PATCHES.md`。）

---

## §6 `adversarial.rs` 30+ 用例的兼容性

- `nums(text)` = `text.split_whitespace().filter_map(parse::<f64>)` 抽**全部数字 token**，再按下标断言（`adversarial.rs:71-75`）。
  多一行 `ans = 2` 就整体错位 ⇒ 这是全仓**最敏感**的消费端。
- 实测扫描：这 30+ 用例的 `run(...)` 输入**全部以 `;` 结尾**（形如 `"S=ss(-1,1,1,0); [L,P]=kalman(S,1,1); fprintf('%.6f %.6f\\n',L,P);"`）。
- N2 下这些语句仍被抑制（`suppressed=true` ⇒ 降成 temp 赋值）⇒ **token 序列不变**；
  唯一新增回显会出现在"非末条且无分号"的语句上，而这些用例里没有该形态。
⇒ **兼容**。但必须把这条写成 canary：`fprintf(...);` 之后的数字 token 序列与修复前逐字相同。

---

## §7 风险清单

| # | 风险 | 触发条件 | 影响 | 缓解 |
|---|---|---|---|---|
| R1 | 结束期回显被单槽守卫误抑制（§5） | 只要有多条语句级回显 + 末条是赋值 | **用户看到少一行 `y = 3`**，比现在更糟 | 必须同批做 G1/G2，不能只改 MIR/编译臂 |
| R2 | 抑制语句降成 temp 赋值后 `var_count` 膨胀 | `fprintf(...);` 密集脚本 | 内存/`vars` 列表可能多出 `varNNN` | 实测 `vars` 输出；必要时加 `MirLocalKind::Temporary` 在 `id_to_name` 的过滤 |
| R3 | native/JIT 路径不回显（§4） | 函数被 JIT 接管 | 修复只在解释路径生效 | 报告口径写"解释路径已验证；JIT 路径待验证" |
| R4 | `take_assign_delete_flag` 对临时 local 误判 | 每次降级语句 | 走 delete-assign 分支 → 语义错 | 单测钉住 + 代码审 |
| R5 | `1+1;` 与 `1+1` 的 lowering 差异影响既有 MIR 形状测试 | `runmat-mir/tests/lowering.rs` 有形状断言 | 测试红（但不是语义错） | 逐条确认是"形状变了"而非"语义变了"，**不许改期望去迁就实现**；若确属形状，按实更新并注明 |
| R6 | 与 `TL-L5-RUN-PATH-STALE-SLOT` 同处 `run.rs` 回显块 | 两条同窗口做 | 证据混淆 | 两条 patch / 两节报告 / 两组 canary，绝不合并 |
| R7 | 构建代价 | — | 一次全量重编约 28 分钟（历史实测 28m26s），且需变异验证（另一次 6-7 分钟） | 排在 numeric build2 之后；不在复跑前做 |

---

## §8 结论

**A（无论 N2 还是 S1）应在冻结复跑之后做。** 理由三条：

1. **影响面 0**（前一份报告已量化）：runner 3223 用例、71 个回归脚本、门禁 asserts、Rust 进程内断言全部不受影响
   ⇒ 复跑数据**不依赖**这条修复，先做它换来的只是"多一行 `ans`"，而风险是"少一行 `y = 3`"（R1）。
2. **真实规模是 4 个 crate**（mir / vm / runtime / core），其中两处属 numeric 域，必须走 diff 同步 + `PATCHES.md`；
   在权威复跑前动 4 个 crate 的回显链路，是拿测量稳定性换一个不影响测量的收益。
3. 修复本身的**正确性依赖 R1 的守卫改造**，而守卫改造会重新触碰 P7 的 5 处逻辑与 6 例 canary —— 这属于"再动一次已经收口的结论"，
   应该在复跑锁定基线之后、以一个独立 patch（P12）做，并配独立的变异验证。

**若 leader 立项，建议的实施顺序**：① G1/G2 守卫改造（先做，单独可测：`1+1` ⏎ `y = 1+2` 两行都在）
→ ② N2 lowering 改造 + `Expr` 无条件回显 → ③ canary 三向 + 负对照 → ④ 变异验证 → ⑤ `PATCHES.md` P12（分 P12a/P12b/P12c 三条）。

---

## §9 本设计的证据边界（哪些是读码、哪些未验证）

- **已由代码定位（读码即可确认，非推测）**：`Discard` 只由 `~` 产生（`ctx.rs:2113`）；表达式语句丢值点在 `core.rs:1140`；
  suppressed 位在 `lowering/stmt.rs:69` 被 `_` 丢弃；`fresh_temp` 存在且 Temporary 已是一等概念；
  MIR 无落盘；native 不回显；`last_value_output` 单槽语义与 `:1348` 守卫原文。
- **未验证（明确列为待验证，不得当结论）**：
  1. `Unpack(1)` 对单值右值的行为（N1 的否决依据之一）；
  2. 临时 local 是否进 `id_to_name` / `vars` 列表（R2）；
  3. JIT 接管后语句级回显归属（R3）；
  4. `take_assign_delete_flag` 对临时 local 的返回值（R4）；
  5. `runmat-mir/tests/lowering.rs` 中是否有断言"抑制语句必须是 `Expr`"（R5）。
- 以上五项都需要**真跑测试**才能落定，本阶段按 leader 要求不起编，故一律标注"待验证"。

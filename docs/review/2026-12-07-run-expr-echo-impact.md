# RUN-EXPR-ECHO：影响面评估 + 改动点纠正 + 等价判据可行性（条件 1/3/6 答复）

- 时间：2026-12-07 14:5x（leader 14:43 裁定走 (b)，14:48 补充 asserts 探针口径）
- 作者：runtime-lead
- 状态：**动工前报告**（未改任何源码、未起 cargo）
- 对应任务：`TL-RUN-EXPR-ECHO`

---

## §0 结论先行（三条，按重要性）

### 0.1 改动点要纠正：正确臂是 `MirStmtKind::Expr`，不是 `MirOutputTarget::Discard`

leader 批准的位置是 `runmat-vm/src/compiler/core.rs:1279-1282` 的 `MirOutputTarget::Discard => emit(Instr::Pop)`。
**读码结论：那里不是表达式语句的丢弃点。**

- `MirOutputTarget::Discard` 的唯一构造来源是 HIR 的 `OutputTarget::Discard`（`runmat-hir/src/lowering/ctx.rs:2113-2115`），
  而 HIR 的 `OutputTarget::Discard` 只由 **多赋值里的 `~` 占位符** 产生：
  `AstStmt::MultiAssign` 分支里 `runmat_parser::MultiAssignTarget::Discard => Ok(crate::OutputTarget::Discard)`
  （`ctx.rs:2109-2130`）。即 `[~, idx] = max(a)` 这种写法。
- 表达式语句（`1+1`、`magic(2)`、`x`）走的是 `runmat-vm/src/compiler/core.rs:1137-1142`：

  ```rust
  MirStmtKind::Expr(value) => {
      self.pending_place_mutation = None;
      self.compile_mir_rvalue(value)?;
      self.emit(Instr::Pop);          // ← 真正的"丢值"在这里，1140 行
      Ok(())
  }
  ```

- 另两处 `Instr::Pop`：`core.rs:813`（`Await` 无 result）、`core.rs:1140`（表达式语句）、`core.rs:1280`（`~` 占位）。
  **只有 1140 是需要加 `EmitStackTop` 的那一处。**
- 后果提醒：若按字面改 1279，`[~, idx] = max(a)` 会把被 `~` 抛弃的那个输出回显出来（MATLAB 不回显），
  这是**假回显**，直接违反条件 3 的精神。

⇒ 仍在 `runmat-vm/src/compiler/core.rs` 同一文件、同一个 `compile_mir_stmt` / 相邻函数簇，**没有越到第二个文件**；
但落点与裁定文字不一致，按条件 1「发现必须动别处就停手回来说」——先报，等一句确认。

### 0.2 条件 3 的"等价"在当前 MIR 里**做不到单臂完成**：suppressed 位在 HIR→MIR 被丢弃

要判"该不该回显"，MATLAB 判据是：`非末条 且 未抑制 且 非零输出调用`。
其中"末条"由 `run.rs` 的 `display_context` 静态收集承担（既有能力），编译期只需判"未抑制"。
**但"未抑制"这个 bit 在 MIR 里不存在：**

- HIR 有它：`HirStmtKind::ExprStmt(HirExpr, bool)`（`runmat-hir/src/hir.rs`，第二字段 = suppressed）。
- HIR 下降时还把它用来算 `requested_outputs`（`ctx.rs:2057-2061`）：`suppressed ⇒ RequestedOutputCount::Zero`。
- **MIR 下降把它扔掉**：`runmat-mir/src/lowering/stmt.rs:69` 写的是 `HirStmtKind::ExprStmt(expr, _) => { ... MirStmtKind::Expr(value) }`，
  整个 `runmat-mir/src/lowering/stmt.rs` 里 `suppressed` 出现 **0 次**。
- 于是 `1+1;`（分号抑制）与 `1+1`（非末条、该回显）在 MIR 里**完全同形**：都是 `MirStmtKind::Expr(MirRvalue::Binary(...))`。

⇒ 在 `core.rs:1140` 单臂内，**canary ③（`1+1;` 不回显）与 canary ①（`1+1` 要回显）无法同时满足**——不是实现难度问题，是信息不存在。

### 0.3 可选的唯一"部分等价"通道：`MirCall.requested_outputs`（只覆盖调用类右值）

`MirRvalue::Call(MirCall { args, syntax, requested_outputs })`（`runmat-mir/src/rvalue.rs:58-63`）**保留了** requested 数。
而 HIR 的 `requested_outputs_for_expr_stmt`（`ctx.rs`）已经实现："分号抑制 ⇒ Zero /
被调函数声明零输出（`builtin_declares_zero_outputs`）⇒ Zero / 其余 ⇒ One"。

⇒ 只对 `MirRvalue::Call` 能做出**零假阳性**的判据：
`call.syntax != Command`（`disp 99` 这种命令语法要排除）`&& call.requested_outputs != Zero` ⇒ 回显。
但 `MirRvalue::Binary / Use / Unary / Range / Aggregate / Index / Member ...` **全都不带该信息**
⇒ `1+1`、裸变量 `x` 这类非末条表达式仍然不回显。

**致命处**：本轮记录在案的复现就是 Binary 型（B 组脚本 `1+1` ⏎ `disp('after')`，run 路径只出 `after`）。
⇒ 部分通道**修不掉这条复现**，只覆盖 `magic(2)` 这类"裸调用"。

---

## §1 三条技术路线与代价（请裁 A / D）

| | 做法 | 触及面 | 能否满足 canary ①②③ | 代价/风险 |
|---|---|---|---|---|
| **A（全量）** | 让 suppressed 位活到 MIR：`MirStmtKind::Expr` 扩成带 `suppressed: bool`（或新增 `ExprEcho(MirRvalue)` 变体），`lowering/stmt.rs:69` 写入，`compiler/core.rs:1140` 据此 gate | `runmat-mir`（2 文件 + 全部匹配点）+ `runmat-vm`（1 臂）。`MirStmtKind::Expr` 现有**匹配/构造点约 40 处**（runmat-mir 22、runmat-native-codegen 12、runmat-core 1、runmat-jit tests 等），改字段会**编译性破裂**全部匹配点，改动多为机械但要逐一确认 | ✅ 三条都能 | 跨 crate（runmat-mir ≠ runmat-core/vm，**超出 P7 特批域**）；`MirStmtKind` 派生 `Serialize/Deserialize`，若 MIR 进过序列化产物需评估格式；一次重编 ≈28 分钟（历史实测 28m26s） |
| **D（安全子集）** | 只在 `core.rs:1140` 加门：`MirRvalue::Call` 且 `syntax != Command` 且 `requested_outputs != Zero` 才 `EmitStackTop` | **单文件单臂**（完全符合条件 1） | ① 只能降级为"非末条**裸调用**回显"；③ 天然绿（Binary 不进回显）；② 靠 `run.rs:1348 take_last_value_output().is_none()` 守卫 | 零假回显、可立即做；但**修不掉 B 组复现**，`1+1`/裸变量仍沉默 ⇒ 交付口径要写"部分收口" |
| **C（P7 域内）** | 复用 `runmat-core/src/workspace/emit.rs` 的 HIR 级 `expr_emit_disposition`（它已有 suppressed 判据）在结束期渲染非末条结果 | runmat-core + VM 侧仍需"把被 Pop 的值捞出来"的通道 | 需新管道 | 更绕：值已被 `Pop` 丢弃，要在 VM 侧另加捕获 + 语句身份对齐，等于自造 A 的信息通道外挂 |

**我的建议**：**D 先落地，A 单独立项给 numeric**。
理由：D 是唯一零假阳性且不动第二文件的选项，能立刻把"裸调用不回显"这类**最常见**的 MATLAB 差异收掉；
A 是真收口（含 `1+1`），但它是 MIR 结构改动、跨三个 crate、40 处匹配点，按团队分层规矩属 numeric 域的结构变更，
不该夹在"运行时回显"这个语义任务里顺手做。若 leader 要一次收口，请明确按 A 执行，并把 `PATCHES.md` 记成
`P12a(runmat-mir)` + `P12b(runmat-vm)` 两条。

---

## §2 条件 6：影响面评估（已完成，结论：**零污染**，三条独立护栏）

### 2.1 runner（`tests/toolbox_compare.mjs`，最高风险面）

统计（脚本扫 `tests/toolbox_cases/*.json`，32 个 JSON、458 个函数）：

- 用例总数 **3223**，其中 `code` 不以 `;` 结尾的：**0**；`setup` 不以 `;` 结尾的：**0**。
- 生成脚本结构（`emitBlock`，`:228-268`）：每个用例是 `fprintf('CASE id')` + `try` + `setup` + `code` + 一段
  `fprintf('BEGIN ...')`/`D`/`V`/`END` 序列化代码 + `catch` + `end`。⇒ 用例语句**永远是非末条**，但**永远带分号**。
- 解析器（`parseOutput`，`:311-348`）只认 6 个前缀：`CASE `/`BEGIN `/`D `/`V `/`END `/`ERR `，其余行 `continue` **静默忽略**。
  回显行形如 `ans = 2`（行内）或 `ans =` + 空行 + 缩进数值行（块式），trim 后都不匹配上述前缀。

⇒ **即使**将来出现回显行，也进不了比对；当前用例 100% 带分号，更不会多行。
**预计受影响用例数 = 0**；`toolbox_compare` 的索引式断言（`Number()`/`V` 行/逐字 shape）不会被污染。

### 2.2 回归脚本（`tests/run_sicpvt_regression.ps1` + `tests/sicpvt` + `tests/sickh` + `demos`）

- 判据（`:51-64`）：`$code -eq 0` **且** stdout 里能 `-match 'PASS'` 到一行。不看具体行数、不做逐字比较。
- 扫描 71 个 .m（sicpvt 38 / sickh 23 / demos 10）中"非块关键字、非 `;`/`,`/`...` 结尾、括号配平"的可疑语句：**真命中 0 条**
  （2 条命中是 if 条件续行 `&& Y(i,2) <= 0.15` 之类，误报）。
⇒ 三个脚本集合的 stdout **不会**多出行，判定不变。

### 2.3 门禁（`tools/gates.ps1` asserts 探针）

platform 14:48 实测确认：只判 `rc≠0` / `-match 'expected numeric argument'` / `\berror\b`，**不做逐字比较**（leader 已转达）。
⇒ 不受新增 `ans = ...` 行影响。

### 2.4 Rust 进程内测试（按敏感度排序）

| 位置 | 判据 | 影响 |
|---|---|---|
| `crates/tl-commands/tests/engine_contract.rs:227-236` | `assert_eq!(lines(console_text()), vec![...])` **逐行精确** | 四条输入都是**单语句**（走末条路径），不变；`:236 disp(99) ⇒ ["99"]` 正是条件 3 的**负对照**，会当场抓住"零输出调用被回显" |
| `crates/tl-commands/tests/adversarial.rs`（30+ 用例） | `nums(text)` = `split_whitespace().filter_map(parse::<f64>)` 抽**全部数字 token** 后按下标比对 | **最敏感**：脚本里只要多一张 `ans = 2` 就整体错位。实测其全部输入均以 `;` 结尾 + `fprintf(...);` 收尾 ⇒ 现状 0 影响。**这也说明：任何"不 gate 分号"的写法（包括按字面改 1279 臂）会让这 30+ 用例 + 3223 条 runner 用例同炸** |
| `tl-commands/tests/sicpvt.rs:29`、`timeout_stop.rs:44` | `contains()` | 不受影响 |
| `apps/tl-cli/tests/cli.rs` | 只有 `contains` / 退出码，**无逐字 stdout 断言** | 不受影响 |

### 2.5 其他

- `tests/`、`tools/`、`docs/` 下 **无** `.golden/.expected/.snap` 文件 ⇒ 没有逐字对拍面。
- docs 里 10 处提到 `ans =`（architecture/gaps/host-commands/mcp/v0.1/上一轮 review）都是**正文描述**，不参与判定。
- 结论：**影响面 0**，不需要和 `TL-RUNNER-CASE-KNOWN` 联动协调。

---

## §3 待 leader 裁的两件事（一句话版）

1. 落点确认：改 `core.rs:1137-1142`（`MirStmtKind::Expr` 臂）而不是 `1279`（`~` 占位臂），是否照准？
2. 路线 A（跨 crate、真收口、~40 处匹配点）还是 D（单文件、零假阳性、修不掉 `1+1` 复现）？

裁定后我按选中的路线出：函数级 diff + 为何最小 + `PATCHES.md` 记 P12 + canary（①非末条回显 / ②末条只回显一次 / ③`1+1;` 不回显 / 负对照 `disp('after')`、`plot(...)` / REPL 不双打）。

## §4 本报告的证据边界

- 本报告全部结论来自**读码 + 仓库静态扫描**（`tests/toolbox_cases/*.json` 3223 用例、71 个 .m、40 处 `MirStmtKind::Expr` 匹配点），
  **未起 cargo、未跑二进制**——属"影响面预估"与"改动点定位"，不是运行时证据。
- 需真跑才能证的项（明确列为**待验证**）：
  1. `1+1;` 与 `1+1` 在 MIR 层面确实同形（当前是读码推理，未落 MIR dump）。
  2. 加 `EmitStackTop` 后 REPL 路径不双打（依赖 `run.rs:1348` 守卫，需实测）。
  3. `disp 99` 命令语法的 `CallSyntax` 实际取值（决定 D 路线是否要显式排除 `Command`）。

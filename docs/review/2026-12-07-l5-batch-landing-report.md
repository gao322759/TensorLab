# L5 本批四条落笔报告（A/B/C 已改，未构建）

时间：2026-12-07 20:20 前后 · 执行人：runtime-lead · 状态：**等 build3 窗口**

## ① 我没做到的一条（如实记录）

Leader 要求「每条改完记一条『改前三元组 → 改后三元组』」。**我只采到了改后，改前没采。**

原因：落笔前把"三元组"理解成了"产物文档的规格"，没有在动源码之前对 8 个源文件取 `sha256/bytes`；本仓 **`git` 在 PATH 不可用**（`git : 无法将"git"项识别为...`），事后无法从版本库补采。

⇒ 这是执行缺口，不是"没有变化"。

**标准表述（今后一律按此格式写）**：

> 改前未采三元组（git 不可用）；替代证据 = 全仓 mtime 范围扫描 8/8 精确命中 + 改动点可核；`edit_file` 调用次数未留存。

**更正留痕（2026-12-07 21:2x，根据 Leader 21:21 令）**：本节原写「替代证据 = … + edit_file 回执 12/12」、并在下方声称「8 个文件共 12 次 `edit_file`，每次回执均为 `1 replacement`」。**该说法无回执支撑**——工具返回值当时未落盘、会话已压缩，事后无法重建每次调用的原文与时刻。按 Leader 裁定改写为下面三句，原「12/12」表述**自本报告起作废**。

> `edit_file` 调用次数**未留存、无法出具**；原"12 次全部 1 replacement"的说法**无回执支撑，自本报告起作废，不得再被任何人引用**。可用的第一方材料为：**mtime 8/8 精确命中**（`scanned_rs_total=3401` / `hits=8` / `excluded_hits=0`）+ **改动点可核**（runtime 侧 6 个 use 行 + 7 个调用点 = 13 处；parser 2 处；runner 2 处）。**"改动点" ≠ "调用次数"，两者不得互换。**

（Leader 2026-12-07 20:20 独立复核：全仓 `.rs` `since 19:40:34` 命中**恰好 8 个文件**，与本报告 §② 的 8 个逐一对应，无第 9 个、无遗漏。2026-12-07 21:1x 由 runtime-lead 复跑同口径：`scanned_rs_total=3401` / `hits=8` / `excluded_hits=0`，明细见 `2026-12-07-b-item-mtime-receipt.md`。）

**常设纪律（2026-12-07 21:21 Leader 令，本仓一律适用）**：**凡引用行号必须同时给出该文件的 sha256**。理由：本节 §③ 的 7 个行号与当前文件有 6 处差 1（`bytes` 完全未变 ⇒ 内容未变，属计数口径差，成因未定论），**不带 sha 的行号会让后来人按错行改代码**。

## ② 改后三元组（行数口径 B = 数 0x0A 再 +1；mtime 为实际落笔时刻）

| # | 文件（相对 `third_party/runmat/`） | sha256 | bytes | lines(B) | mtime |
|---|---|---|---|---|---|
| 1 | `runmat-runtime/src/builtins/array/indexing/find.rs` | `790C8D77A9A25FF20E45FC6DBA6C41A705B48DB6C0A53754F4CF050E5DD3C4DE` | 82,739 | 2102 | 19:55:38 |
| 2 | `runmat-runtime/src/builtins/common/tensor.rs` | `93BACC8BB21824747FD84585C1408C27907015560441B7ECED7B4BA4693C685C` | 42,554 | 1110 | 19:55:39 |
| 3 | `runmat-runtime/src/builtins/math/elementwise/real.rs` | `51C8F2985C526B1C1E9A85D49CA1A9AAD93462E6CDCD59438297694AD6474262` | 23,251 | 569 | 19:55:40 |
| 4 | `runmat-runtime/src/builtins/math/ode/common.rs` | `188CA45AEEC34EC06677F76584B8C0CEE5EAF2418A2A3D20CD1DEDE43BFAD9E4` | 80,910 | 2346 | 19:59:51 |
| 5 | `runmat-runtime/src/builtins/common/linalg.rs` | `DEBB1E732DA482E9279D9C3009ACCB2E371740F6914C58322F1935A55608D7D9` | 11,627 | 356 | 19:59:51 |
| 6 | `runmat-runtime/src/builtins/control/pzmap.rs` | `E5730E8DF2424715BA40087C5443902F4ACF6D5EDEE637C396B6592647C5F640` | 24,344 | 645 | 19:59:52 |
| 7 | `runmat-parser/src/parser/expr.rs` | `EA72F2A9B44B005A394A2F5A90D516B97F26A9F4FD9BDA3238DDA1C92F281BC1` | 30,298 | 740 | 20:07:49 |
| 8 | `runmat-vm/src/interpreter/runner.rs` | `22C529FBBDF8B614EAE429E97196881DB5C4BE32035406890EAB07F213119C6A` | 92,170 | 2259 | 20:18:16 |

未改：`runmat-core/**` **零改动**（`run.rs:1177` 的第二层缺口已划出本单）。

## ③ 改动点（逐条）

### A. `runmat-runtime` 7 处文本（`{:?}` → `{}` + `class_name_for_value`）

复用范式：`runmat-runtime/src/builtins/introspection/class.rs:116 pub(crate) fn class_name_for_value(value: &Value) -> String`；每个文件各加 1 行
`use crate::builtins::introspection::class::class_name_for_value;`

| # | 文件:行（改后） | 原文（改后） | 绑定类型 |
|---|---|---|---|
| A1 | `array/indexing/find.rs:785` | `"find: unsupported input type {}; expected numeric, logical, or char data"` | owned ⇒ `&other` |
| A2 | `common/tensor.rs:261` | `"{name}: unsupported input type {}; expected numeric or logical values"` | owned ⇒ `&other` |
| A3 | `common/tensor.rs:579` | `"{name}: dimension must be numeric, got {}"` | owned ⇒ `&other` |
| A4 | `math/elementwise/real.rs:164` | `"unsupported input type {}; expected numeric, logical, or char input"` | owned ⇒ `&other` |
| A5 | `math/ode/common.rs:240` | `format!("{name}: options must be a struct, got {}", class_name_for_value(other))` | `&Value`（`Option<&Value>`）⇒ `other` |
| A6 | `common/linalg.rs:199` | `"{name}: tolerance must be a real scalar, got {}"` | `&Value`（`match &args[0]`）⇒ `other` |
| A7 | `control/pzmap.rs:281` | `"pzmap: expected a tf or ss object, got {}"` | owned ⇒ `&other` |

**范围外但需备案**：`common/tensor.rs:520` 仍有一处 `{:?}`，内容是
`"dims_from_value_async: GPU tensor values gpu_shape={:?} host_shape={:?} class={} elements={}"` ——
经读码判断是**内部日志/诊断串**（带函数名前缀、含 shapes），不在任务点名的 7 处之内，**未改**；是否也属"内部类型泄漏"不在本单判定，留待 Leader 裁。

### B. `runmat-parser/src/parser/expr.rs`（两个改点、机制不同）

**B1 `parse_matrix`（改后 `:583-635`）**：删除内层循环开头的
```
if self.consume(&Token::Newline) { continue; }
```
（原 `:591-593`，即"把换行当列分隔"的根因），并把行分隔判断改为
```
if self.consume(&Token::Semicolon) || self.consume(&Token::Newline) { self.skip_newlines(); continue; }
```
效果：`Newline` 在内层循环走 `_ => break` ⇒ 结束**行**而非结束**列**；`;` 语义不变。

**B2 `parse_cell`（改后 `:662`）**：行分隔判断由 `consume(Semicolon)` 改为
`consume(Semicolon) || consume(Newline)`；逗号列分隔与 `parse_expr` 逐元素解析不变。
原症状 `expected '}' to close cell literal` 的成因（`:553 consume(RBrace)` 失败）随之消失。

⇒ **两处不可合并**：`parse_cell` 是"遇 Newline 直接 break ⇒ 结构性报错"；`parse_matrix` 是"把 Newline 当列分隔 ⇒ 静默形状错"。修一处不能解决另一处。

### C. `runmat-vm/src/interpreter/runner.rs`（F1：成功/失败都回写）

- 起点：`:712-718` 插入内层 `let outcome: VmResult<()> = async {`（包裹 `_workspace_guard`、GC context、主循环、timing flush）；
- 终点：`:1138-1146` 块尾 `Ok(())` / `}` / `.await;` / `sync_initial_vars(initial_vars, &vars);` / `outcome?;` / `Ok(InterpreterOutcome::Completed(vars))`；
- 结构核对：该函数内**无 `return Ok(..)` 逃逸**（`grep 'return Ok('` 零命中）、`InterpreterOutcome::` 构造点只有一处（尾部）；块内 `return Err(..)` 现返回块而非函数；
- 被包裹体**故意保留原缩进**（不重排），以把 diff 压到最小；`third_party/runmat` 不是 workspace 成员，`cargo fmt --all --check` 不覆盖它（`tools/gates.ps1:439/440`）。

## ④ 旧行为断言检索（落笔前完成，结论：无既有断言依赖旧行为）

| 检查 | 命令（原文） | 结果 |
|---|---|---|
| 测试字符串里的"换行当列分隔"矩阵 | `grep '\[[0-9. ]+\\n[0-9. ]+\]'`（`crates/`、`third_party/runmat/` 各一次） | **0 命中 / 0 命中** |
| `.m` 夹具里的多行矩阵字面量 | PowerShell 扫 `tests/`+`demos/` 全部 **71 个 .m**，正则 `\[[^\[\]\r\n]*\r?\n[^\[\]]*\]` | **3 处命中，均为字符串/格式串**（`tests/sickh/k0_manifest.m`、`k11_report.m`、`k6_cooling.m`），**无数字矩阵字面量** |
| `.m` 夹具里的多行 cell | 同扫描，正则 `\{[^{}\r\n]*\r?\n[^{}]*\}` | **0 命中** |
| Rust 测试里的多行 cell | `grep '\{[^{}]*\\n[^{}]*\}'`（`crates/`） | 仅 `tl-kernel/src/debug.rs:568` 的 `%{...%}` 块注释样本，无关 |
| A 改动的旧错误文本断言 | `grep 'unsupported input type\|expected numeric or logical\|dimension must be numeric\|must be a real scalar\|must be a struct, got\|expected a tf or ss object'`（`crates/`） | **0 命中** |

**A 那条的可重跑命令原文（供照抄复跑）**：
```text
工具：grep 工具（ripgrep），output_mode=content, -n
path: F:\软件开发\TensorLab\crates
pattern: unsupported input type|expected numeric or logical|dimension must be numeric|must be a real scalar|must be a struct, got|expected a tf or ss object
结果：No matches found（2026-12-07 两次执行，落笔前一次、build3 等待期复跑一次，均 0 命中）
```

⇒ 本批改动**不需要改任何既有测试期望**；`engine_contract.rs:229` 未碰。

## ⑤ 回归覆盖清单（只给 target 名，本轮未跑）

| 覆盖面 | target |
|---|---|
| parser（唯一入口） | `cargo test -p tl-parser --lib`（`tl-parser/src/lib.rs` 内 **11 个 `#[test]`**；`crates/tl-parser` 无 `tests/` 目录） |
| VM 回写/回显语义（C） | `-p tl-kernel --test no_fake_echo_semantics`（6）、`--test workspace_persistence`、`--test cancel_single_statement_loop` |
| 解析+执行综合（B） | `-p tl-kernel --test kernel_canaries`、`--test classdef_path`、`--test k44_arity`（7）、`--test k2_scalar_colon`、`--test k41_anonymous_multioutput`、`--test k13_isolation_canary` |
| 已知绿基线 | `--test printf_format_g`（10）、`--test roots_cubic`（5） |
| L4 后处理 | `cargo test -p tl-interpreter --lib` —— `crates/tl-interpreter/tests/` **目录存在但为空**，**无独立 test bin**；库内 `#[test]` **2 个**（`src/lib.rs`）；`Cargo.toml` 仅依赖 `tl-kernel` / `tl-types` / `anyhow` |

## ⑥ 风险（必须挑明）

**C 的 `async{}` 包裹未经编译验证**（本轮禁 `cargo`）。逐项自查：无 `return Ok` 逃逸、守卫/GC context 均在块内、块尾 `Ok(())` 类型匹配、`sync_initial_vars` 在块外借用到 `vars` 时前置块已结束。
**若 build3 报错，最小回退方案**：撤掉 `async{}` 包裹，改为在 `run_interpreter_inner` 的**调用侧**失败分支补 `sync_initial_vars`（等价语义，改动点更靠外）。回退时**不许顺手改别的**（Leader 2026-12-07 20:20 明确）。

**未处理项：`common/tensor.rs:520`（内部日志串，用户可见性未验证）⇒ 拟另立单，不并入本批。**
原文：`"dims_from_value_async: GPU tensor values gpu_shape={:?} host_shape={:?} class={} elements={}"`。本批**未改**，build3 期间亦不动（Leader 裁决：build3 树已定型时加无测试覆盖的改动只扩大爆炸半径、不增加证据）。

## ⑦ 下一动作
**报 Leader「四条改完，等 build3 窗口」，停手**；起构建由 Leader 发令（`-j 1`、单 link、零环境变量），起构建前后均无第二个 `cargo`。

# L0：`RunReport::console_text()` Output 分支改正样拼接

任务：`TL-L0-CONSOLE-TEXT-VERBATIM`（Leader 2026-12-08 05:55 指派）
层级：L0 `crates\tl-types\src\payload.rs`
状态：**代码已改完，未起任何构建**（按 Leader 指令等 runtime 三单齐后一次编）

---

## 1 改前 / 改后三元组

| | bytes | mtime | 行数（口径B） | LF / CR | BOM | sha256 |
|---|---|---|---|---|---|---|
| 改前 | 4,792 | 2026-12-03 20:21:21 | 138 | 138 / 0 | 无 | `AD1E2589C1094FDFBADCD421E155EC2761C56DF4439A802DD7CB738E55FB6CF8` |
| 改后 | 5,789 | 2026-12-08 06:02:37 | 146 | 146 / 0 | 无 | `43DADF46E088EEADBF7D59B384DF94DFF5F1E5ED035D9EB6505DE2597F8B0B0E` |

改动规模：删 5 行（`Output` 分支里的 `if !text.ends_with('\n')` 三条及其括号）+ 加 13 行（全为注释）⇒ 净 **+8 行 / +997 B**。

**未动**：载荷字段结构、`payload` 版本号、serde tag 命名（`output` / `error` / `clearConsole`）、`RunReport` 其余字段、`ok()` 构造器。

## 2 改点上下文（`payload.rs` L95–124）

```rust
 95     /// 全部事件拼接为控制台文本（CLI/MCP 便捷用）
 96     pub fn console_text(&self) -> String {
 97         let mut out = String::new();
 98         for e in &self.events {
 99             match e {
100                 // Output 分支：**原样拼接，不补换行**。
101                 //
102                 // 内核按调用逐条产出 output entry（`fprintf('a=%d',1)` 不带换行时，文本就是
103                 // `a=1`），若在这里补 `'\n'`，会把本该拼在同一行的多次 `fprintf` 切开。
104                 // 根因定位见 `docs/review/2026-12-08-fprintf-newline-localization.md`：
105                 // 内核产出的字节是忠实的，缺的是「每条 entry 当一行」这层展示假设。
106                 //
107                 // 契约：必须与 `apps/tl-cli/src/main.rs::print_report` 的 Output 分支
108                 // **逐字节一致**（L8 侧已按同一口径改）；两侧不同步 = CLI 输出正确、MCP 输出错，
109                 // 这种分叉在验收里最难发现。
110                 StreamEntryPayload::Output { text } => out.push_str(text),
111                 // Error 侧**仍为行导向假设**：其文本本就带 `'\n'`，此处补换行兜底"未带换行"的
112                 // 极端情形。刻意**不**与 Output 分支对称修改——错误文本按行导向拼到 stdout 是
113                 // 既有行为，改成原样会把相邻错误粘连。
114                 StreamEntryPayload::Error { text } => {
115                     out.push_str(text);
116                     if !text.ends_with('\n') {
117                         out.push('\n');
118                     }
119                 }
120                 StreamEntryPayload::ClearConsole => out.clear(),
121             }
122         }
123         out
124     }
```

唯一行为改动是 **L110**；L114–119（Error 分支）与 L120（ClearConsole）**一个字符都没动**。

## 3 与 L8 侧一致性的依据（逐分支对照，不是"我觉得"）

对照对象：`apps\tl-cli\src\main.rs` L469–494 `fn print_report`，该文件当前 `sha256 = AD39E590A5045669F241498BB0A77156FA0EE704543002AA3DB7CF85F6E76A5A` / 20,934 B / mtime 2026-12-08 05:57:48（app-ide-lead 已按同一口径改完）。

| 分支 | L8 `print_report` | L0 `console_text` | 判定 |
|---|---|---|---|
| `Output` | `out.push_str(text)`（L482） | `out.push_str(text)`（L110） | **逐字节同构** |
| `Error` | push + 缺 `\n` 补 `\n`（L486–491） | push + 缺 `\n` 补 `\n`（L114–119） | **逐字节同构** |
| `ClearConsole` | `out.clear()`（L492） | `out.clear()`（L120） | 同构 |
| 末尾 | `print!("{out}")` 到 stdout | 返回 `String` | 仅输出通道不同，拼接语义相同 |

两侧**注释也写了互指契约**（L8 的 L480 指 `console_text`，L0 的 L107 指 `print_report`），防止后人只改一边。

## 4 连带风险（两条，都不在我的层，我都没动）

### 4.1 `display_events` 兜底路径会粘连（L2 面）

- `crates\tl-kernel\src\lib.rs` L430–439：仅当本次执行**完全没有** console 输出（`events.is_empty()`）时，才用 `outcome.display_events` 兜底生成 output entry。
- `echo_line` / `body_text`（`tl-types\src\display.rs` L254 / L106）产出的文本**不带 `\n`**。
- ⇒ 改后若该路径被触发且产生 ≥2 条 entry，会拼成 `x = 1y = 2` 这种串。
- 当前内核 `console::record_value_output` 会把回显写进 console 缓冲（lib.rs L424–429 的注释即此意），该兜底理论上是"宿主将来关掉内核回显"才走。
- **处置**：构建窗口用 Leader 给的反证 `x=42` 实测确认；若出现粘连，说明真的命中兜底，按 known-issue 登记并回头找 Leader 定改哪层（不建议在 `console_text` 里补 `\n`，那会立刻与 L8 分叉）。

### 4.2 MCP 侧会与 CLI 分叉（`apps/` 面，归 app-ide-lead）

- `apps\tl-mcp-server\src\main.rs` L166–175 `fn report_text()`：`let mut out = report.console_text();` 之后**直接** `out.push_str(&format!("ERROR: {}\n", …))`。
- 若 `out` 末尾无 `\n`（例如脚本只有 `fprintf('a=1')`），改后会变成 `a=1ERROR: …` —— 输出与错误粘连。
- 而 CLI 侧 `error` 走 `eprintln!` 到 stderr，天然不粘连 ⇒ **正是 Leader 警告的"CLI 对 / MCP 错"分叉**。
- 正确修法：MCP 在追加 `ERROR:` / `WARNING:` 之前，若 `!out.ends_with('\n')` 先补一个换行。
- **我没有替他改**（跨层/跨 owner）。此条请 Leader 转 app-ide-lead，与该单同批构建进入。

## 5 待验收（构建窗口内做，不在本文档预填）

| 反证 | 期望 |
|---|---|
| `disp(99)` | 单行 `99`，不与前后粘连 |
| `x=42` 回显 | 单行 `x = 42`（同时用于判定 §4.1 是否命中兜底） |
| `warning('m')` | 单行 |
| 带 `\n` 的 `fprintf` | 不合并、不补额外空行 |

| 正证 | 期望 |
|---|---|
| `fprintf('a=%d',1); fprintf(' b=%d\n',2);` | `a=1 b=2`（一行） |

## 6 看板记账受阻（如实登记）

`claim_task(TL-L0-CONSOLE-TEXT-VERBATIM)` 被状态机拒绝：

```
You already have an active task #TL-K2-INDEX-FORMS; complete it before claiming another.
```

即：**代码已改完，但该任务在我名下无法 claim，等于暂时背不了账**。需 Leader 先给 `TL-K2-INDEX-FORMS` 的结单口径（含"单测批空白"如何表述），结完后我再补 claim。此状态不隐瞒、不自己找绕法。

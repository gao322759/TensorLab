# L8 输出出口矩阵（只读取证）

- 任务：`TL-L8-OUTPUT-EXIT-MATRIX` —— 把"谁在哪打印了什么"做成可核对照矩阵，供后续修「stderr 双写」「Warning 前缀分叉」时直接用。
- 性质：**纯只读 + 文档**。未改任何源码/测试，未构建，未碰 `target\`，未跑 exe，未跑 cargo。
- 行数口径：**口径 B** = 文件内 0x0A 计数 + 1。字节数为文件真实字节数。
- 本文件**不重复 `docs\gaps.md` 的条目正文**，只做交叉引用（见 §5）。

## 1. 文件身份（同一文件只报一次，下文行号均指这些身份）

| 代号 | 文件 | bytes | LF | 行数（口径B） | sha256 |
|---|---|---|---|---|---|
| **F1** | `crates\tl-types\src\payload.rs` | 5,789 | 146 | **147** | `43dadf46e088eeadbf7d59b384df94dff5f1e5ed035d9eb6505de2597f8b0b0e` |
| **F2** | `apps\tl-cli\src\main.rs` | 20,934 | 545 | **546** | `ad39e590a5045669f241498bb0a77156fa0ee704543002aa3db7cf85f6e76a5a` |
| **F3** | `apps\tl-mcp-server\src\main.rs` | 12,075 | 286 | **287** | `1f6b8b43dffa0bfcc8bda095946eb99b415b7d1e969c5e7ab4889cabfb97c703` |
| **F4** | `crates\tl-commands\src\lib.rs` | 30,732 | 742 | **743** | `3b5d05f4fd8d50dec87fdbaa7d23170cdfb67443c825cf2c27db114d14a18ffc` |

四个文件的行尾均为纯 LF（CR = 0），采集于 2026-12-08 21:5x（冻结态，未改）。

## 2. 矩阵 A：出口函数级

| # | 出口 | Output 分支补不补换行 | Warning 前缀与走向 | Error 由谁打印 / 是否重复 | 出处 | 判定 |
|---|---|---|---|---|---|---|
| A1 | `RunReport::console_text()`（L0 载荷） | **不补**（`out.push_str(text)`） | 本函数**不产生** warning 行；内核若把 `Warning: …` 作为 Output 条目产出，则**原样透传** | 不打印（`StreamEntryPayload::Error` 条目会**补一次 `\n`** 后拼进返回值） | F1 `:96` / Output `:110` / Error `:114-119` | **一致**（与 F2 `:482` 同口径，两处注释互相指认契约） |
| A2 | `print_report`（CLI run/snapshot/resume/REPL 共用） | **不补**（`out.push_str(text)`） | `report.warnings` → **stderr**，前缀 `Warning: `（小写，带尾空格，行末 `\n`）；**另**内核 Output 条目里的 `Warning: ` 走 **stdout** | `report.error` → **stderr** `:498`，**且**被调用方再打一遍（见 A4/A5/A6） | F2 `:469`，分支 `:482` / `:486-491`，输出 `:495` / `:498` / `:501` / `:504` | Output **一致**；Warning **已登记缺口**（§5）；Error **待定**（重复，归因未定） |
| A3 | `report_text`（MCP 工具文本） | **不补**（`out.push_str(text)`），但追加 ERROR/WARNING 前**按需补一次 `\n`**（三边界守卫） | `report.warnings` → **工具文本**，前缀 `WARNING: `（**全大写**，行末 `\n`） | `report.error` → 工具文本 `ERROR: {msg}\n`，**本出口仅打一次、无重复** | F3 `:166` / `:167` / 守卫 `:178-181` / ERROR `:183` / WARNING `:186` | Output **一致**；Warning **已登记缺口**；Error **一致**（单写） |
| A4 | `run_script` 的错误副本打印点 | —（不输出 Output） | — | **再打一遍** `Error{line}: {msg}` → stderr，然后 `exit(1)` | F2 `:186-190` | **待定**（重复来源之一；层归属归非当事人单） |
| A5 | `run_then_snapshot`（`tensorlab snapshot`） | — | — | 同 A4 形态 | F2 `:202-206` | **待定**（同上） |
| A6 | `resume_and_run`（`tensorlab resume`） | — | — | 同 A4 形态 | F2 `:232-236` | **待定**（同上） |
| A7 | REPL 循环（`repl`） | `CommandResult::Text` 若不以 `\n` 结尾则**补一个换行**（`:429-432`）；`CommandResult::Report` 走 A2 | 同 A2（经 `print_report`） | **只经 A2 打一次**，REPL 自身**无**错误副本打印点 | F2 `:416` / `:429-432` / `:434` | **一致**（A2 对照点：REPL 无双写） |
| A8 | 超时通道（两处独立 `eprintln!`） | — | — | ① 看门狗线程 `:149-152`；② `exit_on_timeout` `:171-174`；③ `annotate_timeout` 把超时写进 `report.error`（F4 `:130-141`），由 A2 `:498` 打出 | F2 `:149-152` / `:171-174`；F4 `:130-141` | **待定**（③ 会在 `:185` 之后被 `exit_on_timeout` 抢先 `exit`，**A4 副本不执行**——即超时路径与普通错误路径的重复次数**不同**，需实测确认） |

## 3. 矩阵 B：打印点级（逐条 `print!`/`eprintln!`）

| # | 打印点 | 流向 | 内容形态 | 出处 | 判定 |
|---|---|---|---|---|---|
| B1 | Output 条目拼接 | —（拼进 `out`） | 原样，无补换行 | F1 `:110` | 一致 |
| B2 | Error 条目拼接 | —（拼进 `out`） | 原样 + 末尾缺 `\n` 时补一个 | F1 `:114-119` | 一致 |
| B3 | `print!("{out}")` | **stdout** | 全部 Output 条目（含内核 `Warning: …` 若作为 Output） | F2 `:495` | 一致 |
| B4 | `eprintln!("Error{line}: {}", err.message)` | **stderr** | `Error (line N): msg` / `Error: msg` | F2 `:498` | **待定**（A4/A5/A6 再打一遍） |
| B5 | `eprintln!("Warning: {}", w.message)` | **stderr** | `Warning: msg`（小写） | F2 `:501` | **已登记缺口**（§5） |
| B6 | `eprintln!("[{tier} {:.1} ms]", …)` | **stderr** | `[VM n ms]` / `[JIT n ms]` | F2 `:504` | **待定**（TL 自有计时行，MATLAB 无对应物；且它是"双写夹心"的中间行） |
| B7–B9 | 三个错误副本点 | **stderr** | `Error (line N): msg`，同 B4 | F2 `:188` / `:204` / `:234` | **待定**（重复来源） |
| B10 | `report_text` ERROR 追加 | MCP 工具文本 | `ERROR: {msg}\n` | F3 `:183` | 一致（单写；前缀 `ERROR: ` 无 `(line N)`，与 B4 形态不同 → 见 §4-D2） |
| B11 | `report_text` WARNING 追加 | MCP 工具文本 | `WARNING: {msg}\n`（全大写） | F3 `:186` | **已登记缺口**（§5） |
| B12 | `tool_text` / `tool_err` | MCP 工具文本 | `tool_err` = `error: {msg}`（**小写 `error:`**，工具层错误，非 m 运行错误） | F3 `:191-193` / `:195-197`；调用点 `:80-81` `:116` | **一致**（与 m 运行错误是两条不同通道，不可混算） |
| B13 | JSON-RPC 错误 | stdio 响应 `error` 字段 | `Method not found: …` | F3 `:119` | 一致（协议层，不属输出通道） |
| B14 | 看门狗 / `exit_on_timeout` | **stderr** | `Error: execution timed out after N ms` | F2 `:149-152` / `:171-174` | **待定**（与 B4 的 `TensorLab:Timeout` 文本是**两条不同**消息，不是同一句重复） |

## 4. 三端行为差异（逐条列，不合成一句）

- **D1 Output 换行**：F1 `:110` / F2 `:482` / F3 `:167` 三处**同口径**（原样、不补）——**本项三端一致**（这是本批已收口项）。
- **D2 Error 文本形态**：CLI `Error (line N): msg`（F2 `:498`/`:188`/`:204`/`:234`）vs MCP `ERROR: msg`（F3 `:183`）——**行号信息 CLI 有、MCP 无；大小写不同**。属通道差异，未登记缺口（本表新建，**待定**）。
- **D3 Warning 前缀**：CLI `Warning: `（小写，F2 `:501`）vs MCP `WARNING: `（全大写，F3 `:186`）vs MATLAB 本地化 `警告: `——**已登记缺口**，见 §5，本文不重写。
- **D4 Error 重复打印次数**：`run` / `snapshot` / `resume` 三条脚本路径**各打两次**（B4 + B7/B8/B9）；**REPL 只打一次**（仅 B4）。即同一颗 exe 内**路径不同、重复次数不同**。
- **D5 计时行**：`[VM n ms]` / `[JIT n ms]` 恒 stderr（F2 `:504`），**MATLAB 无对应输出**；它把两次 Error 文本隔开，是"双写夹心"形态的直接成因之一。
- **D6 工具层错误 vs 运行错误**：MCP 的 `error: {msg}`（F3 `:196`）与 `ERROR: {msg}`（F3 `:183`）**是两条通道**，前者不承载任何 `RunReport` 信息，统计时禁止合并。

## 5. 与 `docs\gaps.md` 的交叉引用（不重写条目）

- Warning 前缀分叉 → **`docs\gaps.md` 条目 `K-MCP-WARN-PREFIX`**（`docs\gaps.md:202`，登记于本批；判据 fail-closed：MCP 工具文本出现全大写 `WARNING:` 即判不一致）。本矩阵 §2/§3 中凡标「已登记缺口」的 Warning 行，一律指该条目，**此处不复述其正文、不改写其判据**。
- stderr 双写（B4 与 B7–B9）→ **尚未在 `gaps.md` 登记**；当前归属 `TL-L5-ERR-STDERR-DOUBLE-WRITE`（取证）+ `TL-L5-ERR-DOUBLE-WRITE-LAYER`（层归属，非当事人）。本矩阵对其一律标 **待定**，**不预判层级、不写修复方案**。

## 6. 事实 / 推断 / 不可判

**事实（读码所得，行号与 sha256 见 §1）**：
1. F1/F2/F3 的 Output 分支均为原样拼接，Error 条目分支均为"缺 `\n` 才补一个"（F1 `:110`/`:114-119`、F2 `:482`/`:486-491`、F3 `:167`）。
2. F2 在 `run_script`/`run_then_snapshot`/`resume_and_run` 三处**各自**在 `print_report` 之后又打一遍 `report.error`（`:186-190` / `:202-206` / `:232-236`）；REPL 路径没有这第三处（`:434` 只调 `print_report`）。
3. F2 `print_report` 的打印次序固定为 Error → warnings → `[tier ms]`（`:496-504`），故 `[VM …]` 行**恒夹在**两次错误文本之间（当错误确实被打两次时）。
4. F3 的 `report_text` 只追加一次 `ERROR:`、一次 `WARNING:`（`:182-187`），MCP 路径无重复打印点。
5. 调用 `run_script` 等路径的 `annotate_timeout` 会把超时写进 `report.error`（F4 `:130-141`），而 `exit_on_timeout`（F2 `:185`）在该副本打印点（`:186`）**之前**就 `exit`。

**推断（未实跑验证，需实测确认）**：
1. 由 2+3 ⇒ 脚本路径的 stderr 形态为「`Error …\n[VM n ms]\nError …\n`」，REPL 路径为单次；对应 Leader 21:44 采到的 `PA_*` 字节形态（本表未复采）。
2. 由 5 ⇒ **超时**路径的重复次数与普通错误路径不同（普通错误 2 次；超时可能只 1 次 + 一条 `execution timed out` 文案），故"双写恒定为 2"这个结论**可能只在非超时错误上成立**。

**不可判（缺证据，明写不猜）**：
1. `StreamEntryPayload::Error` 条目在真实运行里**是否会出现**、出现时是否与 `report.error` 同时存在 ⇒ 若同时存在，stdout 与 stderr 各有一份错误文本（B2 拼进 `out`→stdout；B4 打 stderr），需实测才能判定；本表**不猜**。
2. 双写是否与 MATLAB 一致 ⇒ 归 `TL-L5-ERR-STDERR-DOUBLE-WRITE` 的 Q3（真 MATLAB 实测），本表未做、不做。
3. 层归属（第二遍是"L8 打印点冗余"还是"上层该不该给 error 副本"）⇒ 归 `TL-L5-ERR-DOUBLE-WRITE-LAYER`（非当事人）。本表作者是 F2 所在层，**不自判**。

## 7. 声明

- 本次**只读 + 文档**：未改 F1–F4 任何文件（mtime 未变）、未构建、未碰 `target\`、未跑 exe / MATLAB / cargo。
- 本表**不含修复方案**，也**不把"已发现重复"写成"已修复"**。
- 所有行号对 F1–F4 的上述 sha256 有效；文件一变，行号即失效（引用者须重核 sha256）。

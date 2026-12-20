# identifier 三端可见性终检（TL-L8-ID-VISIBILITY-TRIPLE）

- 任务：`TL-L8-ID-VISIBILITY-TRIPLE`（Leader 2026-12-09 21:18 建单指派）
- 性质：**只读取证**。未改任何实现、未改门禁、未构建、未跑 `cargo test`。
- 本报告**不重复推导**已定事实：`normalize_error_namespace` 只在 `run.rs:1540-1543` 上层出口调 ⇒ CLI 里 id 没出现「既不等于改对、也不等于缺失」。本单只回答一件事：**到底显不显示**。

## 0. 结论表

| 端 | 结论 | 证据类型 | 依据 |
|---|---|---|---|
| **CLI**（`tensorlab run`） | **不可见** | 实测 + 代码行 | 4 格真跑原文全部无 identifier；`apps\tl-cli\src\main.rs:496` 只打印 `err.message` |
| **MCP**（stdio JSON-RPC `eval`） | **不可见** | 实测 + 代码行 | 4 条请求返回体原文无 identifier；`apps\tl-mcp-server\src\main.rs:183` 只拼 `err.message` |
| **桌面 UI**（Tauri 2） | **渲染层：会显示 identifier（已实测，L1 3/3 PASS）**；**端到端：未验** | **L1 = 渲染层实测（喂**假 IPC**）；端到端 = 读码推断** | L1：`.tmp\idvis\desktop_l1.mjs` 3/3 PASS（假 payload 下渲染出 `Error (RunMat:dot:InvalidInput): …`，`identifier=null`/`""` 均无括号）；末端：`ui\index.html:1804` 渲染式 + 调用点 `:1341`/`:1784` 接 `report.error` |

> **证据分级硬约束（Leader 2026-12-09 21:30 指令，本单底线）**：桌面 UI 这一格**不得**把"渲染层实测"与"端到端实测"混为一谈，也**不得**出现「桌面端可见」——L1 喂的是假 IPC，只证明"UI 拿到 identifier 就会显示"。
> **L1 执行记录（2026-12-09 22:0x，Leader 21:59 批准，零构建）**：脚本 `.tmp\idvis\desktop_l1.mjs`（9,882 B，零 npm 依赖，Edge headless + CDP），加载**仓库原件的** `ui\index.html`，走真实 Run 路径（`#run-btn`），断言 `#console` 文本。**3/3 PASS**（原始输出 `l1.out.txt` 1,137 B / `l1.err.txt` 0 B / `desktop_l1_result.json`）：
> - A 正例 `identifier="RunMat:dot:InvalidInput"` ⇒ `Error (RunMat:dot:InvalidInput): dot: unsupported input type char; expected numeric or logical values`
> - B 负对照 `identifier=null` ⇒ `Error: boom`（**无** `Error (`）
> - C 守门 `identifier=""` ⇒ `Error: boom`（**无括号**，`err.identifier ?` 判真值路径生效）
> 详见 `docs\review\2026-12-09-desktop-id-render-plan\PLAN.md` §8。
>
> **A 格注入值的出处（Leader 22:21 追问后补证 —— 不是自拟，是代码链上绑定的真实配对）**
> - `identifier = "RunMat:dot:InvalidInput"`：**逐字来自源码** `third_party\runmat\runmat-runtime\src\builtins\math\linalg\ops\dot.rs:103`（`DOT_ERROR_INVALID_INPUT.identifier`）。
> - `message`：**逐字来自真实 CLI 实测**——`.tmp\idvis\c3_dot.err.bin`（**99 B** / `10AC5136…AC5901C`）原文 `Error (line 1): dot: unsupported input type char; expected numeric or logical values` + `[VM 264.0 ms]`；注入值 = 去掉 `Error (line 1): ` 前缀与 `[VM …]` 计时行后的正文。
> - **二者是同一个错误对象，不是拼凑**：`dot.rs:492-495` 用 `format!("{DOT_NAME}: unsupported input type {:?}; expected numeric or logical values", other)`（`DOT_NAME="dot"`，`:30`；实参为 char 时 `{:?}` 渲染 `char`）→ `dot_invalid_input`（`:221-223`）→ `dot_error_with_message`（`:206-213`）把该 message 与 `DOT_ERROR_INVALID_INPUT` 的 identifier **在同一 builder 上绑定**。
> - **仍成立的一个限制**：该 (identifier, message) 配对**从未在单条真实输出里同时出现**，因为 CLI/MCP 都不打印 identifier（本单核心结论）——这正是 §8.3 措辞红线存在的原因，A 格的效力仍是「渲染分支证据」。

**一句话**：三端里 **CLI/MCP 两端不显示**（实测），**桌面 UI 的渲染层会显示 identifier**（L1 渲染层实测），**端到端未验**（L2 未做）。所以「identifier 三端都看不见」不成立；但「它在 CLI/MCP 上不可见」是硬事实。

## 1. 被测物三元组（**注意版本偏斜，不可混引**）

| 端 | 路径 | bytes | mtime | sha256 |
|---|---|---|---|---|
| CLI | `target\debug\tensorlab.exe` | 180,847,104 | 2026-12-09 08:44:36.129 | `BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE` |
| MCP | `target\debug\tl-mcp-server.exe` | 180,558,336 | **2026-12-09 01:11:06.802** | `7D776713393B2997501893C79876ABB10261101AF826435F5991C43F9663C319` |
| 桌面 | `target\debug\tensorlab-desktop.exe` | 190,544,896 | **2026-12-07 03:36:32.519** | 未取（见 §4：该 exe 未用于任何结论） |

- **MCP exe 比 CLI exe 早 7.5 小时**（01:11 vs 08:44），两者**不是同一次构建**。本单结论对 MCP 只限「该 exe 上的行为」；若后续重建 MCP，须复跑 §3。
- 桌面 exe 是 **12-07** 的构建，与当前源码不同期，**不用于任何结论**（理由见 §4.3）。

## 2. CLI：不可见（实测 4 格 + 代码行）

运行方式：`cmd /c "tensorlab.exe run <file>.m > out.bin 2> err.bin & echo !ERRORLEVEL! > code.txt"`（`cmd /v:on` 延迟展开，规避 `%ERRORLEVEL%` 解析期展开陷阱；重定向是**原始字节落盘**，不经 PowerShell 转码）。

| # | .m 内容 | exit | stdout | stderr 原文（UTF-8 解码） |
|---|---|---|---|---|
| 1 | `error('bareid','boom')` | 1 | 0 B | `Error (line 1): error: Treating an unqualified leading token as an error identifier is a RunMat extension; enable runmat compatibility mode to use it` + `[VM 28.0 ms]` |
| 2 | `zeros(-1)` | **0** | 9 B（`ans = ` 段） | 仅 `[VM 29.0 ms]`，**无错误** |
| 3 | `dot('a','b')` | 1 | 0 B | `Error (line 1): dot: unsupported input type char; expected numeric or logical values` + `[VM 27.0 ms]` |
| 4 | `error('MATLAB:test:myid','boom')` | 1 | 0 B | `Error (line 1): boom` + `[VM 28.0 ms]` |

**第 4 格是本端最硬的一格**：用户显式给了命名空间 id `MATLAB:test:myid`，stderr 里**只有 message `boom`，id 一文不现**。

代码依据（`apps\tl-cli\src\main.rs`，`print_report` 的错误分支）：

```rust
:496        eprintln!("Error{line}: {}", err.message);
```

⇒ CLI 的错误打印**根本不读 `err.identifier` 字段**（该字段在同一个 `DiagnosticPayload` 里，`print_report` 拿得到但没用）。

**补充取证（Leader 21:30 第③条，零构建）：`print_report` 是不是唯一出口 —— 是。**
`print_report` 定义在 `main.rs:467`，四个调用点全部落在它身上：`run_script:194`、`run_then_snapshot:206`、`resume_and_run:232`、**`repl:432`**（`CommandResult::Report(r) => print_report(&r)`）。
⇒ **REPL 与一次性 run 走同一处 `eprintln!`（`:496`）**，因此 REPL 路径同样不显示 identifier，不依赖"未测所以未知"。全文件对 `identifier` 无任何引用（`grep identifier apps\tl-cli\src\` = 0 命中），CLI 不存在第二处会打印 id 的出口。

口径边界：REPL 的**运行时行为**本单未实跑（无交互会话），此处结论来自**调用图**（同一函数同一行），属代码级判定，已在 §8 修订记录中标注。

## 3. MCP：不可见（实测 4 条 + 代码行）

运行方式：按 `main.rs:30`（`stdin.lock().lines()` 行分隔 JSON-RPC）把 4 条请求写入 `mcp_req.jsonl`，`cmd /c "type mcp_req.jsonl | tl-mcp-server.exe > mcp.out.bin 2> mcp.err.bin"`。stderr 0 B，stdout 431 B。

返回体原文（逐字节，`{"id":…}` 顺序即服务端输出顺序）：

```
{"id":1,"jsonrpc":"2.0","result":{"capabilities":{"tools":{}},"protocolVersion":"2025-06-18","serverInfo":{"name":"tensorlab","version":"0.7.0"}}}
{"id":2,"jsonrpc":"2.0","result":[{"text":"ERROR: dot: unsupported input type char; expected numeric or logical values\n","type":"text"}]}
{"id":3,"jsonrpc":"2.0","result":[{"text":"ERROR: boom\n","type":"text"}]}
{"id":4,"jsonrpc":"2.0","result":[{"text":"ans = \n","type":"text"}]}
```

对应请求：②`eval dot('a','b')` ③`eval error('MATLAB:test:myid','boom')` ④`eval zeros(-1)`。

- ③ 与 CLI 第 4 格**同输入**：返回体只有 `ERROR: boom`，**无 `MATLAB:test:myid`**。
- ② 只有 message，**无 `RunMat:dot:InvalidInput`**。

代码依据（`apps\tl-mcp-server\src\main.rs`，`report_text` 的尾部拼接）：

```rust
:182      if let Some(err) = &report.error {
:183          out.push_str(&format!("ERROR: {}\n", err.message));
:184      }
```

⇒ MCP 文本通道同样**只取 `err.message`**。

## 4. 桌面 UI：可见 —— **证据类型是"读代码"，不是实测**

### 4.1 渲染式原文

`apps\tl-desktop\ui\index.html:1802-1808`：

```js
:// MATLAB 风格错误报告：消息 + at line N + 调用栈，点击可跳转到出错行
:function logErrorReport(err) {
:  const lines = [`Error${err.identifier ? " (" + err.identifier + ")" : ""}: ${err.message}`];
:  if (err.line) lines.push(`    at line ${err.line}`);
:  for (const f of err.callstack || []) lines.push(`    in ${f}`);
:  logErrorJump(lines.join("\n"), err.line);
:}
```

即：**`identifier` 非空时会被渲染成 `Error (RunMat:dot:InvalidInput): …` 并显示在控制台区**。

### 4.2 调用点（确认接的是运行报告，不是死代码）

- `index.html:1341`：`if (report.error) logErrorReport(report.error);`（一段运行结果渲染）
- `index.html:1784`：`if (report.error) logErrorReport(report.error);`（另一段运行结果渲染，带 `durationMs`/`usedJit` 状态栏）

两处都是 `report.error`（= IPC `RunReport.error`，类型 `DiagnosticPayload`，`identifier` 是必填可选字段，见 `docs\architecture.md:201`）。

### 4.3 为什么**没有实跑**（三条，缺一不可）

1. **现有桌面 exe 是 2026-12-07 构建**，早于当前 `ui\index.html` 的历次改动；`apps\tl-desktop\src-tauri\tauri.conf.json:7` 是 `"frontendDist": "../ui"` ⇒ UI 资源在**构建期**打进二进制。**跑旧 exe 只能证明旧 UI 的行为，不能证明当前源码**。
2. **重建被冻结**：compare 窗口把构建固定在 `BB986306` 上，Leader 明确「不启动桌面构建，非构建不可先报批」。本单判断：**不需要为这张只读单去破冻结**。
3. **二进制字符串检索不可判**：对 `tensorlab-desktop.exe` 做明文检索，`clearConsole`/`minWidth`/`org.tensorlab.desktop` 命中（来自 Rust 侧字符串与配置），但 `logErrorReport`、`renderVars`、`viewBox`、`err.identifier ?` **全部未命中** ⇒ 嵌入的 UI 资源不是明文存放（压缩/打包），**无法用字符串佐证**，故不作证据。

**补充取证（Leader 21:30 第③条，零构建）：机器上有没有更近的 desktop 产物 —— 没有。**

`Get-ChildItem -Recurse -Filter *desktop*.exe`（限 `target\` 与仓库内非 `target` 目录）：

| 路径 | bytes | mtime | sha256 前 16 |
|---|---|---|---|
| `target\debug\tensorlab-desktop.exe` | 190,544,896 | 2026-12-07 03:36:32 | `5160C60584454636` |
| `target\debug\deps\tensorlab_desktop.exe` | 190,544,896 | 2026-12-07 03:36:32 | `5160C60584454636`（同上，同一产物） |
| `target\debug\deps\tensorlab_desktop-9d2d1471a45ab020.exe` | 180,929,024 | 2026-12-07 03:09:43 | `6E2CAF00178AB137` |
| `target\debug\deps\tensorlab_desktop-59bfd710c4029d54.exe` | 180,865,536 | 2026-12-04 01:01:34 | `8652675DA34DE791` |
| `target\debug\deps\tl_desktop_lib-af87e5ba69cdad2e.exe` | 180,922,880 | 2026-12-07 04:24:30 | `6C58B902B591974B` |
| `target\release\tensorlab-desktop.exe` | 156,183,040 | 2026-11-12 19:41:55 | `007D00D7AC99862B` |
| `dist\tensorlab-0.3.0-windows-x64\tensorlab-desktop.exe` | 156,183,040 | 2026-11-12 19:41:55 | （dist 副本） |
| `dist\tensorlab-0.2.1-windows-x64\tensorlab-desktop.exe` | 156,039,168 | 2026-10-18 12:46:36 | — |

⇒ **机器上「没有任何更近的」桌面产物**（最新仍是 2026-12-07 03:36:32，190,544,896 B，`5160C605…`；`deps\` 下同指纹同产物）。
**按 Leader 2026-12-09 21:45 指令固定表述（两句话分量不同，不得混用）**：这不是"我没测"，而是「**要测必须重建**」。本单**不做**重建，等 Leader 排窗口；重建后的自动化验证方案见 `docs\review\2026-12-09-desktop-id-render-plan\PLAN.md`。

⇒ 桌面端结论「**可见**」，依据是 **4.1 的渲染式 + 4.2 的两处调用点**，性质为**读码推断**。**未做 GUI 实跑**，本报告不把它表述为实测（见 §0 证据分级硬约束）。

### 4.4 与端上其它错误入口的关系

`apps\tl-desktop\src-tauri\src\lib.rs:266-270` 里宿主自身错误构造 `DiagnosticPayload { identifier: Some("TensorLab:Engine"), … }`，走同一 `report.error` → 同一 `logErrorReport` ⇒ 桌面端看到的会是 `Error (TensorLab:Engine): …`。即标识符在桌面端不仅可见，**还有宿主自造的那一类**。

## 5. 对优先级的影响（只给事实与推断标注，不替 Leader 定）

- **事实**：CLI 不可见、MCP 不可见、桌面可见。
- **事实**：三端拿到的 identifier 是**同一个字段**（`DiagnosticPayload.identifier`），差异只在**是否渲染**。
- **推断（标注为推断，未实测）**：若桌面是用户主要面，则 id 粒度差异（`RunMat:cross:InvalidInput` 覆盖三类原因）**在桌面端是用户可见的**；若主要面是 CLI/MCP，则同一差异对用户不可见。哪一面算"主要"，本报告不判断。

## 6. 顺带发现（**出范围，只记事实，不归因、不登记编号**）

`zeros(-1)`：CLI `exit=0`、stderr 仅计时行、stdout 有 `ans = ` 段；MCP 返回 `ans = \n`。即**两侧都未报错**（MATLAB 侧真值本单未取，故本节不判定是否缺陷，只记录"TL 侧未报错"这一事实）。

**原始字节已留档（Leader 21:30 第④条要求，供内核侧真值比对，勿丢）**：

| 文件 | bytes | HEX | 文本 | sha256 |
|---|---|---|---|---|
| `.tmp\idvis\c2_zeros.out.bin` | 9 | `0A 61 6E 73 20 3D 20 0A 0A` | `\nans = \n\n` | `E41907981243EDB9A58B2B22A023C16D664DE8643ABFB070E35DDC845C698697` |
| `.tmp\idvis\c2_zeros.err.bin` | 14 | `5B 56 4D 20 35 30 37 2E 30 20 6D 73 5D 0A` | `[VM 507.0 ms]\n` | `9ADEB39C19D0853B28EFAB404E3EAD88DA18F233A1410E48EF9858D6D47EBB99` |
| `.tmp\idvis\c2_zeros.code.txt` | 3 | `30 0D 0A` | `0` | `13BF7B3039C63BF5A50491FA3CFD8EB4E699D1BA1436315AEF9CBE5711530354` |

- 源文件 `.tmp\idvis\c2_zeros.m` = `zeros(-1)`（11 B，sha256 `77544F32EC11765A8B0F88C0082B49AA5CCE1D194DA2BF63D0DB4BD4F585CE63`）。
- 说明：该格首次跑计时为 `[VM 29.0 ms]`，本次留档这次是 `507.0 ms`（冷启动差异）；**计时行与结论无关**，两次数值输出一致（`\nans = \n\n`）。
- MCP 侧同输入返回体：`{"id":4,"jsonrpc":"2.0","result":[{"text":"ans = \n","type":"text"}]}`（§3 原文第 4 条）。

## 7. 边界与未做

1. **未实测桌面**（理由见 §4.3）；结论标为**读码推断**，不与实测并列。
2. **REPL 运行时行为未实跑**（无交互会话）；但已由调用图确定它与 run 共用 `print_report`（§2 补充取证），故"不显示 id"是代码级判定而非未知。
   **`plot` 工具：未实跑、未单独取证**——本节判它与 `eval` 同属 `report_text` 通道，属**代码路径推断**，**不是已验证**；Leader 2026-12-09 21:45 第⑥条要求保留该措辞，不得写成已验证。
3. **MCP exe 与 CLI exe 非同期构建**（§1），MCP 结论不外推到重建后的二进制。
4. 未碰 identifier 命名/映射任何实现；未跑 `cargo test`；未构建。
5. 未对 `zeros(-1)` 取 MATLAB 真值、未定性（§6，已交 Leader 转内核侧）。

## 8. 修订记录（2026-12-09 21:3x，按 Leader 21:30 指令）

改前副本已落 `.tmp\idvis\REPORT.before-2130.md`（**9,912 B / sha256 `31BB06ADF767B04C00BEF93C8CBEE7E55FF0E3853F1B5E54C20E32D693B4DA97`**，与本报告改名前的指纹逐位相同）。

| # | 位置 | 改前 | 改后 | 依据 |
|---|---|---|---|---|
| 1 | §0 结论表「桌面 UI」格 | 结论栏 `**可见**`、证据栏 `**读代码（未实跑）**` | 结论栏 `**可见**【证据等级 = 读码推断，未实跑；理由：现存 exe 为 2026-12-07 构建、frontendDist 构建期打包、fs 明文检索未命中】`，并在表下加**证据分级硬约束**：桌面格不得与 CLI/MCP 的实测并列 | Leader 21:30 第②条 |
| 2 | §2 末（原「REPL 未测」一句） | 「本单只测 `run` 子命令；REPL 交互路径未测」 | 补 `print_report` 四调用点（含 `repl:432`）与「全文件对 identifier 0 命中」⇒ 结论升级为**代码级判定**，并声明 REPL 行为未实跑 | Leader 21:30 第③条 |
| 3 | §4.3 末 | 无产物扫描 | 增 8 行 desktop 产物扫描表（最新仍为 2026-12-07 03:36） | Leader 21:30 第③条 |
| 4 | §6 | 仅文字描述 | 增 `zeros(-1)` 原始字节表（hex/文本/sha256/源文件指纹） | Leader 21:30 第④条 |
| 5 | §4.3 产物扫描结论句 | 「最新的桌面产物仍是 2026-12-07 03:36，没有任何更近的构建；桌面端实测必须重建」 | 改为 Leader 指定表述：「机器上**没有任何更近的**桌面产物（最新仍是 2026-12-07 03:36:32，190,544,896 B，`5160C605…`；`deps\` 下同指纹）」+ **这不是"我没测"，而是「要测必须重建」**；并指向 `docs\review\2026-12-09-desktop-id-render-plan\PLAN.md` | Leader 21:45 第②条 |
| 6 | §7 第 2 条 | 「`plot` 工具的错误返回亦未单独取证（走同一 `report_text`）」 | 拆成独立一句：**未实跑、未单独取证**，判同类属**代码路径推断、不是已验证**，保留「未实跑」字样 | Leader 21:45 第⑥条 |
| 7 | §0 结论表「桌面 UI」格 + "一句话" + 表下注 | 「**可见**【证据等级 = 读码推断，未实跑…】」；"一句话"写作「桌面端显示」 | 改为「**渲染层：会显示 identifier（已实测，L1 3/3 PASS）**；**端到端：未验**」，证据栏拆成「L1=渲染层实测（假 IPC）／端到端=读码推断」；"一句话"改为「桌面 UI 的渲染层会显示 identifier（L1 渲染层实测），端到端未验」；表下补 L1 执行记录三格原文。**全文不出现「桌面端可见」** | Leader 2026-12-09 21:59 第②③条（L1 批准 + 措辞红线） |
| 8 | — | — | 环境事实更正：`npx playwright --version` 打印 1.65.2 **不能证明 Playwright 已安装**；实测 PATH 无二进制、无包目录、无 `ms-playwright` 缓存、npm cache 0 命中且近 3 小时无写入 ⇒ L1 改用 **零依赖 CDP + Edge headless**，**未安装任何东西**。更正登记在 `PLAN.md` §8.1 | 自查（主动更正，见 §0 表下注） |
| 9 | §0 表下注（L1 执行记录之后） | 原只写"注入假 `__TAURI_INTERNALS__`"，未交代 A 格 identifier/message 的出处 | **纯追加**一段「A 格注入值的出处」：identifier 逐字出自 `dot.rs:103`；message 逐字出自 `c3_dot.err.bin`（99 B / `10AC5136…AC5901C`）；二者由 `dot.rs:492-495 → :221-223 → :206-213` 在同一个 builder 上绑定（**同一错误对象，非拼凑**）；并显式保留限制——该配对从未在单条真实输出里同时出现，A 格效力仍是「渲染分支证据」。前文一字未改 | Leader 2026-12-09 22:21 第③条 |
| 10 | §8 第 8 条（追加说明，不改原文） | 第 8 条写「实测 PATH 无二进制、无包目录、无 `ms-playwright` 缓存、npm cache 0 命中」——**未声明通道，且未扫非系统盘安装位** | **纯追加**：第 8 条所有阴性结论的通道 = **Windows PowerShell 进程**（`Test-Path`/`Get-ChildItem`/`where`），**非 WSL、非容器**；2026-12-11T04:0x 补扫非系统盘位 `D:\Program Files\nodejs\node_modules`，其中仅 `corepack`、`npm`，`playwright`/`playwright-core`/`playwright.cmd` 全 **False** ⇒ 阴性结论在 `D:\` 上仍成立（但仍不等于全盘穷举）。详见 `PLAN.md` §8.6 | platform-eng-lead 2026-12-11T04:0x 门禁口径更正（阴性结论必须带通道） |

**未改动**：§1 三元组、§3 MCP 原文、§4.1/4.2 渲染式与调用点、§5 影响判断、§9 复核入口——即所有既有实测原文与行号一律保持原样。

## 9. 复核入口

| 用途 | 命令/文件 |
|---|---|
| CLI 4 格原始字节 | `.tmp\idvis\c{1_bareid,2_zeros,3_dot,4_qualified}.{out,err}.bin` + `.code.txt` |
| CLI 复跑 | `cmd /v:on /c "tensorlab.exe run c4_qualified.m > o 2> e & echo !ERRORLEVEL!> c"` |
| MCP 请求与返回 | `.tmp\idvis\mcp_req.jsonl`、`mcp.out.bin`（431 B） |
| MCP 复跑 | `cmd /c "type mcp_req.jsonl \| target\debug\tl-mcp-server.exe > out 2> err"` |
| CLI 打印点 | `apps\tl-cli\src\main.rs:496` |
| MCP 拼接点 | `apps\tl-mcp-server\src\main.rs:182-184` |
| 桌面渲染式 | `apps\tl-desktop\ui\index.html:1804`（调用点 `:1341`、`:1784`） |
| 桌面资源打包方式 | `apps\tl-desktop\src-tauri\tauri.conf.json:7`（`frontendDist: ../ui`） |

（本报告不记录自身 sha：自指方程无解。复核者按 `Get-FileHash` + 0x0A 计数自行核算。）

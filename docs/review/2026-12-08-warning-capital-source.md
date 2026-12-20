# TL-WARNING-CAPITAL-SOURCE：大写 `WARNING:` 来源取证（只取证，不改实现）

- 任务：定位 MCP/CLI 输出里**全大写 `WARNING:`** 的产生位置与触发条件；本单**不产出任何代码改动**。
- 采集时间：2026-12-08 19:55–20:01（本机，Windows 10 / node v22.13.0）
- 结论先行：**可判定**。大写 `WARNING:` 由 **MCP 出口层 `apps\tl-mcp-server\src\main.rs:185-187` 的 `report_text()` 自行生成**，触发条件 = **`report.warnings` 非空**，只出现在 **MCP `tools/call` 的返回文本** 中；CLI 的 stdout/stderr 与 MCP 进程的 stderr **零出现**；与 `fprintf` 补换行那批改动**无因果关系**（改前即存在、单条 warning 即可复现）。

## 0. 采集口径（硬条逐条落地）

| 要求 | 执行 |
|---|---|
| 冻结副本，不用 `target\debug\*.exe` | CLI `target\artifacts\tensorlab-verbatim-016b163e-20261208-065504.exe`（180,771,328 B / `016B163ECC159932C4B66E5095B038C3C5513DCDAAF4E386D39564A7FED044FE`）；MCP `target\artifacts\tl-mcp-verbatim-07ee9d76-20261208-065504.exe`（180,564,480 B / `07EE9D76E22EA3CFB629550C7689467FE094CC1B710E1A0C8D78E2A82B71FE93`） |
| 跑前/跑后核副本未变 | 两次取 sha256 与 bytes，**均与 meta 记录一致**（`same=true`）⇒ 现役构建不干扰本取证 |
| stdout/stderr 分开、字节级 | Node `spawnSync(encoding:"buffer")` 取 Buffer 直写 `.bin`；**未用 PowerShell `>`**（避免 UTF-16LE）；**未用 `ReadToEnd()`** |
| 每格带 sha256 | 见 §2/§3/§4 每行 |
| 证据带 tag、禁同名覆盖 | 目录 `.tmp\k2probe\warnsrc\out\`，tag = `20261208-1955-tl` / `20261208-1958-ml` / `20261208-2001-extra`；脚本对已存在文件直接 `REFUSE overwrite` 退出 |
| 脚本 | `.tmp\k2probe\warnsrc\warnsrc.mjs`（三路径 × 三构造）、`matlab_probe.mjs`（R2026a 对拍）、`extra.mjs`（双 warning + 零假设对照） |

三构造（同一份 `.m` 同时喂三条路径）：

| id | 代码 | 用意 |
|---|---|---|
| `w1-only` | `warning('warn_here');` | 无任何前置输出 ⇒ 排除"前置输出"干扰 |
| `w2-c4-nonl` | `fprintf('a=1'); warning('warn_here');` | 原 c4 构造（无尾换行 + warning） |
| `w3-nl` | `disp(1); warning('warn_here');` | 前置输出**带**换行 |

## 1. 代码位（静态定位，供 §5 归因）

- **MCP 侧（大写来源）**：`apps\tl-mcp-server\src\main.rs:185-187`
  ```rust
  for w in &report.warnings {
      out.push_str(&format!("WARNING: {}\n", w.message));
  }
  ```
  该循环把 `report.warnings`（结构化诊断列表）以**全大写前缀**逐条追加到 `console_text()` 之后，整体作为 `tools/call` 的返回文本（`tool_text()` → `json!([{type:"text", text}])`）。
- **CLI 侧（小写，且走 stderr）**：`apps\tl-cli\src\main.rs:500-502`
  ```rust
  for w in &report.warnings {
      eprintln!("Warning: {}", w.message);
  }
  ```
  同一份 `report.warnings`，**前缀为 `Warning: `（小写）且写 stderr**。
- **stdout 里的小写 `Warning:`** 不是这两处产生的，而是**内核产出的控制台条目**（`StreamEntryPayload::Output`），由 `print_report:482` 原样写出 / 由 `console_text()` 原样拼接。

⇒ 静态上就存在**同源数据的两种前缀两种通道**：CLI `Warning: `→stderr，MCP `WARNING: `→工具文本。§2 的实测逐条印证。

## 2. TL 三路径实测（字节级，全部 tag `20261208-1955-tl`）

### 2.1 CLI `run`（真进程，`run <case>.m`）

| case | exit | stdout | stdout hex | stdout sha256 | stderr | stderr hex | stderr sha256 | 大写出现 |
|---|---|---|---|---|---|---|---|---|
| w1-only | 0 | `Warning: warn_here\n` (19 B) | `5761726E696E673A207761726E5F686572650A` | `D8463E4E6D1981CC09B33F6C825B31316CBE97980E11E0D3E634220700209FBE` | `Warning: warn_here\n[VM 124.0 ms]\n` (33 B) | `5761726E696E673A207761726E5F686572650A5B564D203132342E30206D735D0A` | `DD6F5B28AE27BCFF3DAB7A5E01FF8164DB4CF368DB3ED5C81F335A1E1E601D1F` | **无** |
| w2-c4-nonl | 0 | `a=1Warning: warn_here\n` (22 B) | `613D315761726E696E673A207761726E5F686572650A` | `E365D91338937713E21F82142DAE301B93FD360066138AFB14E1767BBBEA867E` | `Warning: warn_here\n[VM 64.0 ms]\n` (32 B) | `5761726E696E673A207761726E5F686572650A5B564D2036342E30206D735D0A` | `5BF35B4F48390248B88230F7C2E9FA3FF0DE88E7A62C58DBEE517B4AA3DE29B0` | **无** |
| w3-nl | 0 | `1\nWarning: warn_here\n` (21 B) | `310A5761726E696E673A207761726E5F686572650A` | `D6982337ABDF3B1B6754BE846A32868962AAFE88BFE7341F9AA8D389D1F527DB` | `Warning: warn_here\n[VM 147.0 ms]\n` (33 B) | `5761726E696E673A207761726E5F686572650A5B564D203134372E30206D735D0A` | `BFE7D55E0E24DDBC9E27CBC3BAAF6F6C80AA6A116C05DFBA314F735A5126DB73` | **无** |

### 2.2 CLI REPL（stdin 管道 = 非 TTY，喂 `<code>` + `exit`）

| case | exit | stdout（banner + 提示符） | stdout hex | stderr hex | 大写出现 |
|---|---|---|---|---|---|
| w1-only | 0 | 98 B | `54656E736F724C616220302E372E3020286B65726E656C3A2052756E4D617420302E362E322920E280942074797065202768656C702720666F7220686F737420636F6D6D616E64730A3E3E205761726E696E673A207761726E5F686572650A3E3E20` | `5761726E696E673A207761726E5F686572650A5B564D2031382E30206D735D0A` | **无** |
| w2-c4-nonl | 0 | 101 B | `54656E736F724C616220302E372E3020286B65726E656C3A2052756E4D617420302E362E322920E280942074797065202768656C702720666F7220686F737420636F6D6D616E64730A3E3E20613D315761726E696E673A207761726E5F686572650A3E3E20` | `5761726E696E673A207761726E5F686572650A5B564D2032302E30206D735D0A` | **无** |
| w3-nl | 0 | 100 B | `54656E736F724C616220302E372E3020286B65726E656C3A2052756E4D617420302E362E322920E280942074797065202768656C702720666F7220686F737420636F6D6D616E64730A3E3E20310A5761726E696E673A207761726E5F686572650A3E3E20` | `5761726E696E673A207761726E5F686572650A5B564D2031372E30206D735D0A` | **无** |

### 2.3 MCP stdio（`initialize` + `tools/call` → `eval`）

进程级：**stderr 全部 0 B**（sha256 `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855`，空文件标准值）；大写**只出现在进程 stdout 的 JSON 字符串里**（即工具返回文本内部），不在进程 stderr。

| case | 工具返回文本（逐字节） | 文本 hex | 进程 stdout sha256 |
|---|---|---|---|
| w1-only | `Warning: warn_here\nWARNING: warn_here\n` | `5761726E696E673A207761726E5F686572650A5741524E494E473A207761726E5F686572650A` | `E2FD726B2C124E827C1E6A37715FB9D8B700CB101EA8A9179CDD8E7C3A63F7F4` (249 B) |
| w2-c4-nonl | `a=1Warning: warn_here\nWARNING: warn_here\n` | `613D315761726E696E673A207761726E5F686572650A5741524E494E473A207761726E5F686572650A` | `01E543786C11C81305E9F765043C1022B47EDAD924543464BF61B00521725ECA` (252 B) |
| w3-nl | `1\nWarning: warn_here\nWARNING: warn_here\n` | `310A5761726E696E673A207761726E5F686572650A5741524E494E473A207761726E5F686572650A` | `6FD7B9AC6B31934C19CECADAC5B5E4FBC58F474E5138A88F2BD81C838D8AE9F4` (252 B) |

**读法（关键）**：
- `Warning: …`（小写）= `console_text()` 里的**内核控制台条目**（三路径都有）；
- `WARNING: …`（大写）= `report_text()` 在 `console_text()` **之后**追加的**结构化诊断尾行**，**只在 MCP 出现**；
- `w1-only` 无任何 `fprintf` 也有大写 ⇒ 大写**与"无尾换行的输出"无关**，只与 `report.warnings` 非空有关。

## 3. 追加对照（tag `20261208-2001-extra`）：每条 warning 恰好一行大写 + 零假设

| 构造 | 路径 | 大写计数（stdout/stderr） | 小写 `Warning: ` 计数（stdout/stderr） | 工具返回文本 hex |
|---|---|---|---|---|
| `warning('w1'); warning('w2');` | CLI run | 0 / 0 | 2 / 2 | — |
| 同上 | CLI REPL | 0 / 0 | 2 / 2 | — |
| 同上 | MCP eval | **2** / 0 | 2 / 0 | `5761726E696E673A2077310A5761726E696E673A2077320A5741524E494E473A2077310A5741524E494E473A2077320A` |
| `disp(1);`（无 warning） | CLI run | 0 / 0 | 0 / 0 | — |
| 同上 | CLI REPL | 0 / 0 | 0 / 0 | — |
| 同上 | MCP eval | **0** / 0 | 0 / 0 | `310A` |

⇒ 大写行数 == `report.warnings` 长度（2 条 warning ⇒ 2 行；0 条 ⇒ 0 行），**一一对应、逐条追加在末尾**。

## 4. 与 MATLAB R2026a 同构造对拍（tag `20261208-1958-ml`）

版本回执（同一次采集，原文）：stdout = `26.1.0.3203278 (R2026a)\r\n2026a\r\n`（32 B，sha256 `8C2A81EFDA5370D4FBA7B0FEB28EF19993C72764D35D570C48FB213216258168`），stderr = 0 B。
调用方式：`"D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" -batch "<code>"`，stdout/stderr 同样分离、Buffer 直写。

| case | exit | stdout（逐字节，`␈`=`0x08`） | stdout hex | stdout sha256 | stderr |
|---|---|---|---|---|---|
| w1-only | 0 | `[␈警告: warn_here]␈ \r\n`（24 B） | `5B08E8ADA6E5918A3A207761726E5F686572655D08200D0A` | `6B313B47E79E008FF1C0098ACA7006E0E6CB469AF534CB9445DC988B8E6BB1A9` | **0 B** |
| w2-c4-nonl | 0 | `a=1[␈警告: warn_here]␈ \r\n`（27 B） | `613D315B08E8ADA6E5918A3A207761726E5F686572655D08200D0A` | `6F3F6C9E810AF70B1BF07DF26743D44F6782A3B8B57895B865378D06AA0FDE8A` | **0 B** |
| w3-nl | 0 | `    1\r\n\r\n[␈警告: warn_here]␈ \r\n`（34 B） | `2020202020310D0A0D0A5B08E8ADA6E5918A3A207761726E5F686572655D08200D0A` | `B3B5904CC29FD5CEE7E10FDD3A87FEA61FD9E6405E01C935D021678F3130E7FB` | **0 B** |

MATLAB 读数（只陈述字节事实）：
1. **`w2` 上 warning 直接接在 `a=1` 之后**（`613D31` 紧跟 `5B08`），**没有插入任何换行** ⇒ 与 TL 的"不插分隔符"方向一致。
2. MATLAB 的 warning 形态是 `[` + `0x08`(退格) + `警告`（UTF-8 `E8ADA6E5918A`，中文 locale 本地化）+ `: ` + 消息 + `]` + `0x08` + 空格 + `CRLF`；**无任何全大写 `WARNING:` 形态**。
3. MATLAB 的 warning **全部走 stdout**（三格 stderr 均 0 B）；TL 是 stdout 有控制台条目 **且** stderr 有诊断行。
4. `w3` 上 MATLAB 先出 `    1\r\n` 再一个空行 `\r\n` 再 warning（`disp` 的块式/空行形态），TL 为 `1\n` 紧接 warning —— 属 `TL-DISPLAY-ANS-BLOCK` 类形态差异，本单不判。

## 5. 定性

**X（产生位置）**：`apps\tl-mcp-server\src\main.rs:185-187`，`report_text()` 内 `for w in &report.warnings { out.push_str(&format!("WARNING: {}\n", w.message)) }`。
**Y（触发条件）**：`report.warnings` 非空（每条 warning 一行），与被调代码是否先有输出、输出有无尾换行、是否走了本批 `fprintf` 改动**均无关**。
**路径**：只在 MCP `tools/call` 的返回文本中出现；CLI `run`、CLI REPL、MCP 进程 stderr 三处零出现。

**与"两单回看条款"的关系**：
- 大写 `WARNING:` 是 **MCP 出口层的自有形态、改前即存在**（改前 MCP c4 完整字节 `613D310A5761726E696E673A207761726E5F686572650A5741524E494E473A207761726E5F686572650A` 里就有 `5741524E494E47`），**不是本批改动引入**，也不是 `TL-WARNING-EVENT-JOIN` 所问的那个"拼接形态"本身。
- `TL-WARNING-EVENT-JOIN` 的问题（无尾换行输出与 `Warning:` 是否该隔行）由 MATLAB 真值判定；本单 §4 的 `w2` 已给出该真值的一手字节：**MATLAB 不插分隔符**（`a=1[␈警告…`）。该结论供 Leader 在该单裁定，本单不下裁定。

**与 toolbox "21 次采集零出现" 的调和**：大写只可能来自 **MCP `tools/call` 的返回文本**（或读 MCP 进程 stdout 原文）。若那 21 次采集读的是 **CLI 两流**（或 MCP 但 `report.warnings` 为空），零出现是**必然结果**，与我的 c4 不矛盾。需其本人核对采集通道才能最终闭环（见 §6）。

## 6. 仍未定 / 还需什么

1. **toolbox 那 21 次采集的通道**未核（需其脚本或采集侧说明）：若其中确有读 MCP 工具文本且 warnings 非空的格子，则与我结论冲突、须回来重查；否则零出现完全自洽。
2. **大写前缀本身是否为缺陷**未裁：MATLAB 无对应形态，CLI 用 `Warning: `（且 stderr）。属**出口层命名/通道不一致**，需 Leader 裁定是否另开单统一（本单不改实现）。
3. MATLAB 侧只取了一台机器的一种 locale（中文 `警告`）：换 locale 会改变 warning 文案，但不会产生全大写 `WARNING:`；未做多 locale 采集。

## 7. 本单边界

- **未改任何源码 / 测试 / 产物**；只新建取证脚本（`.tmp\k2probe\warnsrc\`）与本报告。
- 未使用 `target\debug\*.exe`（runtime 正在构建，现役路径随时可能被覆盖）。
- 证据目录：`.tmp\k2probe\warnsrc\out\`，共 **49 个文件**：**38 个 `.bin`**（每格 stdout/stderr 各一）+ **3 个 meta `.json`** + **5 个工具返回文本 `.txt`**；每格均记录 bytes 与 sha256（meta 文件：`20261208-1955-tl-meta.json` / `20261208-1958-ml-ml-meta.json` / `20261208-2001-extra-extra-meta.json`）。

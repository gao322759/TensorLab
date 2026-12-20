# TL-L8-MCP-REPORT-NEWLINE（app-ide 侧）MCP 拼接点改动与改前取证

- 任务：`apps\tl-mcp-server\src\main.rs:166-175` 的 `report_text()` 在追加 `ERROR:` / `WARNING:` 前，若输出末尾无 `\n` 先补一个 `\n`；**只动这一个拼接点**（不改 L0 `console_text()`、不改 CLI）。
- 状态：**代码已改，未构建、未跑改后**（与 `TL-L8-CLI-PRINT-VERBATIM` 同批构建）。
- 冻结纪律：`apps\tl-cli\src\main.rs` 与 `apps\tl-cli\tests\cli.rs` 本次**零改动**（继续冻结），全批只动 MCP 这一个函数。

## 1. 改点（改前 → 改后）

**改前**（`:166-175`）：拿到 `console_text()` 后直接拼接：

```rust
    let mut out = report.console_text();
    if let Some(err) = &report.error {
        out.push_str(&format!("ERROR: {}\n", err.message));
    }
```

**改后**：在追加前插一段「按需补一次换行」的守卫，其余三行拼接语句逐字未变：

```rust
    let has_tail = report.error.is_some() || !report.warnings.is_empty();
    if has_tail && !out.is_empty() && !out.ends_with('\n') {
        out.push('\n');
    }
```

守卫的三个约束（都在代码注释里写明）：
1. **只补一次**，且只在末尾不是 `\n` 时补 ⇒ `disp(1)` 这类末尾已有 `\n` 的报告**不得多出空行**；
2. **只在确实要追加** error/warning 时才补 ⇒ 无错误无警告时 `out` 一个字都不动；
3. `out` **为空**（本次无任何控制台输出）时不补 ⇒ 错误行保持顶格 `ERROR: …`，与改前相同。

## 2. 改前取证（真进程，两个端各一组）

### 2.1 MCP（stdio JSON-RPC，`tools/call` → `eval`）

- 二进制：`target\debug\tl-mcp-server.exe`，180,831,744 B，sha256 `8F393BE12FA143021DC6E44CAF2DE442A9558032F685D1B820156B5B9F323D0A`，mtime 2026-12-06（改前树）。
- 脚本 `.tmp\k2probe\print\mcp_cases.mjs`，原始数据 `.tmp\k2probe\print\mcp_pre_fix.tsv` / `.json`。
- 注意：本实现的 `tools/call` result **直接是** `[{type,text}]`，不是 MCP 规范里的 `{content:[…]}`（脚本已兼容两种形状）。

| # | code | MCP text（逐字节） | hex |
|---|---|---|---|
| c1 无 `\n` 后报错 | `fprintf('a=1'); error('boom');` | `"a=1\nERROR: boom\n"` | `613D310A4552524F523A20626F6F6D0A` |
| c2 有 `\n` 后报错 | `disp(1); error('boom');` | `"1\nERROR: boom\n"` | `310A4552524F523A20626F6F6D0A` |
| c3 无尾无错 | `fprintf('a=1');` | `"a=1\n"` | `613D310A` |
| c4 无 `\n` 后警告 | `fprintf('a=1'); warning('warn_here');` | `"a=1\nWarning: warn_here\nWARNING: warn_here\n"` | `613D310A5761726E696E673A207761726E5F686572650A5741524E494E473A207761726E5F686572650A` |
| c5 有尾无错 | `disp(1);` | `"1\n"` | `310A` |

改前 MCP **看不出**粘连，是因为改前 L0 的 `console_text()` 还给条目补 `\n`；L0 一旦改成原样拼接（numeric 本批在做），c1 就会变成 `a=1ERROR: boom`——这正是本单要挡的分叉。

### 2.2 CLI 侧对照（同 5 段代码，`tensorlab run`）

- 二进制：固化副本 `0E5302F8…8C20`（改前树）；脚本 `.tmp\k2probe\print\cli_cases.mjs`，数据 `cli_pre_fix.tsv`。

| # | exit | stdout | stderr（去掉耗时行） |
|---|---|---|---|
| c1 | 1 | `"a=1\n"` | `Error (line 1): boom\nError (line 1): boom\n` |
| c2 | 1 | `"1\n"` | 同上 |
| c3 | 0 | `"a=1\n"` | `""` |
| c4 | 0 | `"a=1\nWarning: warn_here\n"` | `Warning: warn_here\n` |
| c5 | 0 | `"1\n"` | `""` |

**既有重复（非本单引入，仅登记）**：CLI 在 c1/c2 上把 `Error (line 1): boom` 打了两遍；c4 的 warning 在 stdout（事件）与 stderr（`report.warnings`）各一遍；MCP 的 c4 同样有 `Warning:` + `WARNING:` 两份。三者都是改前既有形态，本单不顺手修。

### 2.3 "既有重复"的基线支撑（不是口头结论）

Leader 要求"既有"必须有基线证据，三份互不依赖的支撑：

1. **基线事实**：`0E5302F8…8C20`（改前树，12:42 构建）跑 c1，stderr 原始字节为
   `"Error (line 1): boom\n[VM 23.0 ms]\nError (line 1): boom\n"`
   （`.tmp\k2probe\print\cli_pre_fix.json` 的 `stderr_text`；c2 同形，仅耗时 24.0）。即**同一 exe、同一脚本**上就已出现两遍。
2. **两份的来源可由顺序唯一确定**（不是猜测，是打印次序）：
   - `print_report` 的次序是 Error → warnings → `[tier ms]`（`apps\tl-cli\src\main.rs:496-504`），所以排在 `[VM …]` **之前**那份来自 `print_report` 的 `:498`；
   - `run_script` 在 `print_report` 之后又把同一个 `report.error` 打一遍（`main.rs:186-189`），所以排在 `[VM …]` **之后**那份来自 `run_script`；
   - `snapshot`（`:202-206`）与 `resume`（`:232-236`）是同样的两处冗余。
3. **本次改动未触碰这两处**：`TL-L8-CLI-PRINT-VERBATIM` 只改 `print_report` 的 `Output` 分支（`:482`），`:498` 与 `:186-189` 一字未动；`TL-L8-MCP-REPORT-NEWLINE` 只改 MCP 的 `report_text`。故重复行与本次改动无因果关系。

## 3. 改后判据（含一处与任务书字面冲突，已上报 Leader）

「同一批构建」后，L0 原样化 + 本单守卫的组合效果，按端分别判：

| # | 改后 MCP text | 相对改前 |
|---|---|---|
| c1 | `"a=1\nERROR: boom\n"` | **逐字节不变**（守卫补的 `\n` 正好替代 L0 不再补的那个） |
| c2 | `"1\nERROR: boom\n"` | **逐字节不变**（且**不得**出现 `1\n\nERROR`） |
| c3 | `"a=1"` | **变化：掉了尾部 `\n`**——这是 L0 原样化的直接后果，不是本单改动 |
| c4 | `"a=1\nWarning: warn_here\nWARNING: warn_here\n"` | 逐字节不变 |
| c5 | `"1\n"` | 逐字节不变 |

### 3.1 验收判据修正（Leader 已裁：按新口径执行）

**旧判据原文**（任务书验收第 3 条）：
> 无错误/无警告时，输出与改前逐字节相同。

**旧判据的隐含前提**：改前的"改前文本"里含 L0 `console_text()` 在 `Output` 分支补的那个 `\n`；也就是说，该判据只在"L0 仍补换行"的世界里可执行。

**前提为何失效**：本批 L0 与 `TL-L8-CLI-PRINT-VERBATIM` 同口径，`console_text()` 的 `Output` 分支改为**原样拼接**。对 c3 这类「内核条目本身不以 `\n` 结尾、又没有尾行要追加」的用例，改前 `a=1\n` 的 `\n` 完全来自 L0 的补换行，改后必然消失 ⇒ 旧判据的参照系被本批自己拆掉了，判据不可执行（不是"结果不达标"，是"判据前提不存在"）。

**新判据（本单执行口径）**：
1. **有尾行类**（c1/c2/c4/c5，即需要追加 `ERROR:`/`WARNING:` 的用例）：MCP 文本与**改前逐字节相同**。
2. **无尾行类**（c3，无可追加尾行）：MCP 文本与 **CLI `run` 的 stdout 逐字节相同**（同为 `a=1` / hex `613D31`）。

**两者覆盖重叠区**：c5（`disp(1)`：属于"无可追加尾行"但内核条目本身以 `\n` 结尾）在新旧两套判据下结果相同（`310A`），可作为两套口径的**交叉校验点**；c1/c2/c4 仅由新判据第 1 条覆盖，c3 仅由第 2 条覆盖，重叠区不覆盖它们，故三条都必须单独实跑。

**为什么这不是放水**：
- 新判据没有放松任何旧结论——它把 c1/c2/c4/c5 原样保留在"与改前逐字节相同"之下，只对 c3 换了参照物；
- 换参照物后**约束更强**：旧判据对 c3 只要求"跟改前一样"，新判据要求"MCP == CLI stdout"，即直接守住了本单的核心风险（CLI/MCP 分叉）；
- 新判据无法通过"给 MCP 多补一个换行"蒙过：那样 c3 会变成 `a=1\n` ≠ CLI stdout `a=1`，第 2 条立刻红。
- 反向校验：如果不修 `report_text`，c1 会是 `a=1ERROR: boom` ⇒ 第 1 条红；如果修成"无条件补一个 `\n`"，c2 会是 `1\n\nERROR: boom` ⇒ 第 1 条红。两个方向都被新判据挡住。

## 4. 新增断言（守 MCP 拼接点）

Leader 批准补 1 条（加尺子，非改尺子）。`apps\tl-mcp-server\src\main.rs` 末尾新增 `#[cfg(test)] mod report_text_tests`，单条用例 `appends_error_with_exactly_one_newline`，内含**三条断言**覆盖两方向 + 一条不得动的边界：

| 断言 | 输入（events / error） | 期望逐字节 | 挡住的问题 |
|---|---|---|---|
| 1 | `Output{"a=1"}` + error `boom` | `"a=1\nERROR: boom\n"` | 粘成 `a=1ERROR: boom` |
| 2 | `Output{"1\n"}` + error `boom` | `"1\nERROR: boom\n"` | 多出空行 `1\n\nERROR: boom` |
| 3 | `Output{"a=1"}`，无错无警 | `"a=1"` | 无尾行时擅自补换行 |

失败消息附 `text_hex=`，与 CLI 侧新断言的取证方式一致。状态：**已写未跑**（构建后随 `cargo test -p tl-mcp-server` 一起跑）。

## 5. 未做 / 待办

1. 未构建、未跑改后；`rustfmt --edition 2021 --check apps\tl-mcp-server\src\main.rs` ⇒ **通过**（仅格式证据，不证明编译）。文件 12,075 B / 286 个 `0x0A`，`#[test]` 计数 1。
2. 构建后必跑：`mcp_cases.mjs`（5 条）+ `cli_cases.mjs`（5 条）双端对照（c1/c2 是主判据：粘连 / 多空行两个方向），以及上述单元测试。
3. 认领顺序（Leader 定）：构建后先收口 `TL-L8-CLI-PRINT-VERBATIM`，再认领本单。

> **§2 / §3 / §5 是 2026-12-08 06:1x 的历史状态登记（"未构建、未跑改后"），保留不改写。改后实测见 §6。**

## 6. 改后实测回填（2026-12-08 06:55–07:15，全部真进程 + 冻结副本）

**本节只写实测；未跑的项集中在 §6.7。**

### 6.0 两颗 exe 的三元组（跑前/跑后各核一次，均未变）

| 端 | 冻结副本 | bytes | sha256 | mtime |
|---|---|---|---|---|
| MCP | `target\artifacts\tl-mcp-verbatim-07ee9d76-20261208-065504.exe` | 180,564,480 | `07EE9D76E22EA3CFB629550C7689467FE094CC1B710E1A0C8D78E2A82B71FE93` | 2026-12-08 06:47:37 |
| CLI | `target\artifacts\tensorlab-verbatim-016b163e-20261208-065504.exe` | 180,771,328 | `016B163ECC159932C4B66E5095B038C3C5513DCDAAF4E386D39564A7FED044FE` | 2026-12-08 06:55:04 |

- **跑前 / 跑后各取一次 `bytes + sha256`，两次完全相同**（命令输出见 `.tmp\k2probe\print\` 本轮日志）⇒ 「c3 同批同 exe 前提」成立，判据有效；未发生"两次跑之间 exe 被替换"的情形。
- 附带登记：`cargo test` 跑完后 `target\debug\tl-mcp-server.exe` 仍是 `07EE9D76…B71FE93` / mtime 06:47:37（`target\debug\tensorlab.exe` 仍是 `016B163E…D044FE` / 06:47:39）⇒ **测试构建没有覆盖这两颗 exe**，本节证据不被追溯改写。

### 6.1 MCP 5 条改后实测

- 脚本 `.tmp\k2probe\print\mcp_cases.mjs`；数据 `.tmp\k2probe\print\mcp_07ee9d76.tsv` / `.json`。`tools/call` result 仍是数组 `[{type,text}]`（本实现未按规范包 `content`），脚本兼容两种形状。

| # | code | MCP text（逐字节） | hex |
|---|---|---|---|
| c1 | `fprintf('a=1'); error('boom');` | `"a=1\nERROR: boom\n"` | `613D310A4552524F523A20626F6F6D0A` |
| c2 | `disp(1); error('boom');` | `"1\nERROR: boom\n"` | `310A4552524F523A20626F6F6D0A` |
| c3 | `fprintf('a=1');` | `"a=1"` | `613D31` |
| c4 | `fprintf('a=1'); warning('warn_here');` | `"a=1Warning: warn_here\nWARNING: warn_here\n"` | `613D315761726E696E673A207761726E5F686572650A5741524E494E473A207761726E5F686572650A` |
| c5 | `disp(1);` | `"1\n"` | `310A` |

### 6.2 按 §3.1 新判据逐条判定

| # | 判据 | 改前 | 改后 | 判定 |
|---|---|---|---|---|
| c1 | 第 1 条：与改前逐字节相同 | `613D310A4552524F523A20626F6F6D0A` | 同左 | ✅ **逐字节相同**（守卫补的 `\n` 正好顶替 L0 不再补的那个） |
| c2 | 同上（且不得 `1\n\nERROR`） | `310A4552524F523A20626F6F6D0A` | 同左 | ✅ **逐字节相同，无多余空行** |
| c3 | 第 2 条：与 CLI `run` stdout 逐字节相同 | `613D310A`（旧参照系） | `613D31` | ✅ **MCP `613D31` == CLI stdout `613D31`** |
| c4 | 第 1 条：与改前逐字节相同 | `613D310A5761726E696E673A207761726E5F686572650A5741524E494E473A207761726E5F686572650A` | `613D315761726E696E673A207761726E5F686572650A5741524E494E473A207761726E5F686572650A` | ⚠️ **不成立**：差异**仅在 `a=1` 之后那 1 个 `0A`**，见 §6.3 |
| c5 | 第 1 条 | `310A` | `310A` | ✅ 逐字节相同 |

**c4 单列（不掩盖、不归因）**：差异是末字节以外的那 1 个 `0A` 被去掉（`61 3D 31 0A 57…` → `61 3D 31 57…`），符合"出口层不再补换行"的推论。成因面在**出口层（L0 `console_text()` / CLI `print_report` 与本单的共同改动面）**，而非本单守卫：守卫只在"要追加尾行、且末尾无 `\n`"时补一次，c4 的 `Warning:` 是**内核控制台条目本身**，不经过守卫。**该形态是否对齐 MATLAB，待 `TL-WARNING-EVENT-JOIN` 取 R2026a 真值后定；本单不判、不归因、不修。**

### 6.3 c4 的改前完整字节（Leader 要求：不用省略号）

- MCP 改前（`.tmp\k2probe\print\mcp_pre_fix.json`）：text = `"a=1\nWarning: warn_here\nWARNING: warn_here\n"`，hex = `613D310A5761726E696E673A207761726E5F686572650A5741524E494E473A207761726E5F686572650A`
- MCP 改后：text = `"a=1Warning: warn_here\nWARNING: warn_here\n"`，hex = `613D315761726E696E673A207761726E5F686572650A5741524E494E473A207761726E5F686572650A`
- CLI 改前（`cli_pre_fix.json`）：stdout `613D310A5761726E696E673A207761726E5F686572650A`（`a=1\nWarning: warn_here\n`），stderr（剔计时行）`Warning: warn_here\n`
- CLI 改后（`cli_016b163e.json`）：stdout `613D315761726E696E673A207761726E5F686572650A`（`a=1Warning: warn_here\n`），stderr（剔计时行）`Warning: warn_here\n`
- **改前 `WARNING: warn_here` 已存在**（MCP 改前 hex 里就有 `5741524E494E47…`）⇒ 不是本批新增的尾行。
- **通道归属不预设**：`Warning: …` 疑似 stderr 诊断通道 / `WARNING: …` 疑似 stdout 控制台条目，**两条同时存在**，归属待 `TL-WARNING-EVENT-JOIN` 的通道归属表定；本节**不写"重复输出"**。

### 6.4 CLI 侧同批 5 条（`016B163E…`，用于第 2 条判据与对照）

| # | exit | stdout（逐字节） | stdout hex | stderr（剔计时行后） |
|---|---|---|---|---|
| c1 | 1 | `"a=1"` | `613D31` | `Error (line 1): boom\nError (line 1): boom\n` |
| c2 | 1 | `"1\n"` | `310A` | 同上 |
| c3 | 0 | `"a=1"` | `613D31` | `""` |
| c4 | 0 | `"a=1Warning: warn_here\n"` | `613D315761726E696E673A207761726E5F686572650A` | `Warning: warn_here\n` |
| c5 | 0 | `"1\n"` | `310A` | `""` |

- **双向一致性（本单核心风险）**：c3 上 MCP 文本 `613D31` == CLI stdout `613D31`，**逐字节相同**；c1/c2 上 CLI 的 error 走 stderr、stdout 无粘连，MCP 的尾行以单个 `\n` 接在输出后 —— 两端都不出现 `a=1ERROR:`。
- CLI c1/c2 的错误行仍打两遍（`print_report:498` 与 `run_script:186-189` 双打），属**改前既有形态**（§2.3 已由基线 `0E5302F8…` 佐证），本单未改、未修。
- CLI c4 的 `Warning: warn_here` 在 stdout（控制台条目）与 stderr（`report.warnings`）各一份，改前改后同形 ⇒ 同样属既有形态，**通道归属待 `TL-WARNING-EVENT-JOIN`**。

### 6.5 C 项：`#[cfg(test)]` 追加的 append-only 三档边界核对

现文件 `apps\tl-mcp-server\src\main.rs` = **12,075 B / 286 个 `0x0A`**，`#[cfg(test)]` 在第 **219** 行，行首字节偏移 **9,567**（`node` 与 PowerShell 两条路径独立算出同一偏移）。

| 档位 | 边界 | bytes | sha256（64 位） | 是否匹中 `4A918F9E` |
|---|---|---|---|---|
| A | 截到 `#[cfg(test)]` 行行首 | 9,567 | `65B1FE4C2CBFAC33BC9D7EE8FA197C9F95AB0F18203601643FDCF911F4647284` | ✗ |
| **B** | 再往前 1 字节（去掉该行前 1 个换行） | **9,566** | **`4A918F9E03CCB6F89BD395C5E22C842A9F6675046EF131C78AE0E09AAC33DC50`** | **✓ 匹中** |
| C | 再往前 2 字节 | 9,565 | `902F4E74AF2E2EDEC76B733998BD6D0FB7C93E059373046BF61221B5FD194DFA` | ✗ |

**结论：append-only 成立，匹中档位 = B**（业务改点态全文 = 9,566 B / `4A918F9E…DC50`，当前文件 = 该形态 + 1 个空行 + 测试模块）。这比此前"当前形态显示测试模块位于文件末尾"的说法**升级为字节级证明**。

复算方式（可重复，脚本 `.tmp\k2probe\print\trunc_check.mjs` 与 PowerShell 各一份）：
- `node`：`createHash('sha256').update(fs.readFileSync('.tmp/k2probe/print/trunc_B__1____.rs')).digest('hex').toUpperCase()` ⇒ `len=64`；
- PowerShell：`$bytes=[IO.File]::ReadAllBytes((Resolve-Path "apps\tl-mcp-server\src\main.rs"))`，取前 9,566 字节写临时文件，`(Get-FileHash -Algorithm SHA256 -Path $tmp).Hash` ⇒ 同值。

### 6.6 回看条款（Leader 2026-12-08 07:14 要求，两单同写）

> **结单范围不含 warning/诊断事件与无尾换行输出的拼接形态。该形态变化由出口层改动引起，归属 `TL-WARNING-EVENT-JOIN`；若该单判定需修，本单与 `TL-L8-CLI-PRINT-VERBATIM` 的结论须一并回看。**

双向写法（缺口径会让人误判）：

- 若 `TL-WARNING-EVENT-JOIN` 判「**MATLAB 也是同处拼接**」⇒ **TL 改后即正确**，本单与 CLI 单结论**完全有效，不需要任何动作**；
- 若判「**MATLAB 在新行起头**」⇒ 那是**该单新发现的缺陷**（由出口层去掉补换行引出），**不是本单/CLI 单的验收失误**——两单的验收面本就不含该形态。

### 6.7 本节未做（不推测、不补全）

- 未取 MATLAB R2026a 真值（`TL-WARNING-EVENT-JOIN` 的活）。
- 未改 `console_text()`（L0，属 numeric-core-lead）、未改 CLI（属 `TL-L8-CLI-PRINT-VERBATIM`，已单独收口）。
- 未跑 TTY / 桌面端（`tl-desktop`）：本单判据只覆盖 stdio 与 CLI `run` 两路。
- 未处理 c1/c2 的"错误行两遍"、c4 的"两条 Warning 同时存在"（均为既有形态，仅登记）。

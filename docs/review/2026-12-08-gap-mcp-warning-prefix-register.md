# GAP-L8-MCP-WARNING-PREFIX 登记报告（app-ide 侧）

- 任务：把 `TL-WARNING-CAPITAL-SOURCE` 已查清的事实落成 `docs/gaps.md` 的正式缺口登记，供后续版本承接。
- 状态：**已登记**（口径：登记 ≠ 修复，见 §5）。
- 纪律：**本次仅文档**——未改任何 `.rs` / `.m` / 测试文件，未构建，未碰 `target`，未跑 exe。

## 1. 改动清单（bytes / 行数 / sha256）

> 行数一律**口径 B** = 文件内 LF 计数 + 1。

| 文件 | 改前 | 改后 | 变化 |
|---|---|---|---|
| `docs\gaps.md` | 97,005 B / LF 249 / **口径B 250 行** / sha256 `ddbf059b46f34c5e910c94db5f6c3ed5d7a05cbe33ffe656efab65c88767ea4c` | **100,799 B / LF 250 / 口径B 251 行** / sha256 `40f41ed151d183b890dfc6fb681c297ed77f18052795fffbd96a9e14c544b297` | +3,794 B，+1 行（新增缺口行），CR 249→250（**CRLF 保持一致，CR 数 == LF 数**，未引入混合行尾） |
| `docs\mcp.md` | 3,835 B / LF 138 / **口径B 139 行** / sha256 `23a14d744a8d8318d51906896933c920abfb4fcc6e5fe352cd94809fa21c89ad` | **4,127 B / LF 139 / 口径B 140 行** / sha256 `50fbca463cbf2bd3a36027a6f8e7c3207a4f9ad097ec68c306361d403c9ead07` | +292 B，+1 行（索引行），CR 0→0（**纯 LF**，与全文一致） |

**改前 `docs\mcp.md` 的 sha256 是重建值，不是采集值**，说明如下（避免把重建值当采集值引用）：
改前 sha 未在编辑前采集（`not-captured`）；本节的重建做法 = 取改后文件删掉新增的第 76 行、按原行尾重新拼装，
得 **3,835 B / LF 138**，与编辑前实测的 **3,835 B / LF 138** 逐位吻合 ⇒ 重建文本与改前文本等价，
故该 sha256 可作改前身份使用。`docs\gaps.md` 的改前 sha256 是**编辑前用 `certutil -hashfile` 采集**的真值。

## 2. 缺口条目落点与编号核查

- 位置：`docs\gaps.md:202`（K 表内，紧接 `K60` 之后、`> 门禁语义与实验铁律…` 注记之前）。
- 编号：**`K-MCP-WARN-PREFIX`**（沿用本表已有的**命名式编号**先例：`K-GATE-1..5`、`K-DOC-1`、
  `K-L5-RUN-ECHO`、`K-DISPLAY-ANS`、`K-RUNNER-SHA`、`P2-CRITERION-UNDECIDABLE`）。
- **不占数字编号**：K 表数字位现为 K1…K60，新增数字位会与后续并批撞号；命名式编号零冲突（同名前缀全文件
  `K-MCP-WARN-PREFIX` 命中 **1** 处 = 本条）。
- 六列结构：编号 ｜ 标题 ｜ 现象+证据 ｜ 影响面 ｜ 承接方式 ｜ 判据（fail-closed）。
- 机器核查（`node .tmp\gapmcp\verify.mjs`）：无残留转义反引号 / 竖线 7 个（6 列）/ 五个必备节齐全 /
  两处 `.rs` sha256 齐全 / 行内**不含**「已修复」字样——全部 OK。

## 3. 条目内引用的行号与文件身份

| 引用点 | 文件 | 行号 | 文件身份（本轮实测） |
|---|---|---|---|
| MCP 大写 `WARNING:` 唯一出口 | `apps\tl-mcp-server\src\main.rs` | `:185-187`（`for w in &report.warnings` → `out.push_str(&format!("WARNING: {}\n", w.message))`） | 12,075 B / LF 286 / 口径B 287 行 / sha256 `1f6b8b43dffa0bfcc8bda095946eb99b415b7d1e969c5e7ab4889cabfb97c703`（mtime 2026-12-08 06:13，**本轮未改**） |
| CLI 小写 `Warning:`（stderr 侧） | `apps\tl-cli\src\main.rs` | `:500-502`（`for w in &report.warnings` → `eprintln!("Warning: {}", w.message)`） | 20,934 B / LF 545 / 口径B 546 行 / sha256 `ad39e590a5045669f241498bb0a77156fa0ee704543002aa3db7cf85f6e76a5a`（mtime 2026-12-08 05:57，**本轮未改**） |
| 取证正文 | `docs\review\2026-12-08-warning-capital-source.md` | — | 12,753 B（2026-12-08 19:59） |

## 4. 索引行（第二处改动）

`docs\mcp.md:76`（紧随原有 `:75`「警告附 `WARNING: ...`」之后，**不改原句**）：

> 该 `WARNING: ` 前缀是 **MCP 出口自有形态**，与 CLI 的小写 `Warning: `、以及 MATLAB R2026a 的本地化 `警告: `（本地实测）三方不一致；已登记为缺口 [`gaps.md` K-MCP-WARN-PREFIX](gaps.md)，**下一版本处理，当前未修**（判据见该条目）。

另一候选台账 `docs\cli.md` 经查**无 warning/输出出口相关内容**（`findstr /i "warning"` 命中 0），
为免越界加无关行，**未改 `docs\cli.md`**。

## 5. 声明与未做事项

- **本次仅文档**：未改源码、未构建、未碰 `target\`、未跑任何 exe、未改任何断言的尺子。
- **登记 ≠ 修复**：条目内明确写「下一版本处理、本单只登记、不改实现」，并在判据栏写明「因本条未修，该判据
  现在必然命中（预期红）」——**不得**被读成"已修复"，也**不得**被读成"本批回归"。
- 未改动 `docs\gaps.md` 中任何既有条目（只增一行，未改字）；未写 `docs\decisions.md`、未升版本（无契约变更发生）。
- 与 `TL-WARNING-EVENT-JOIN` 的边界已写进条目：那条管「是否插分隔符」，本条管「前缀字面量与本地化」，**互相独立**。
- 条目里对 MATLAB 侧的表述按**实测**写为 `警告: `（zh-CN 本地化），不是 `Warning: `——任务书原文的
  「与 MATLAB `Warning: ` 三方不一致」按实测校正为「MATLAB 用本地化 `警告: `，故本实现的两个前缀
  `Warning: ` / `WARNING: ` 与 MATLAB 都不同字面量」；这是**事实校正，不是判据放宽**。

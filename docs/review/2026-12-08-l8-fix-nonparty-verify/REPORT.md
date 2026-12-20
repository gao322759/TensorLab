# L8 stderr 双写修复 · 非当事人复核（`TL-VERIFY-L8-FIX-NONPARTY`）

- 执行人：platform-eng-lead（**非当事人**：本单修复由 app-ide-lead 实施）
- 时间：2026-12-08 23:46–23:49
- 结论：**GO**。三硬判据全过，19 格 `bad=0`，MCP 真测 `ERROR: ` 前缀 + stderr **0 B**。桌面端**未验证**（本单未构建、未跑 `gui_smoke`）。
- 纪律声明：**不引用 app-ide 的 `.out.bin` / `.err.bin` / `summary.tsv` 作结论**；格定义按其 `docs\review\2026-12-08-l8-double-write-fix\REPORT.md`（19,689 B / `3BB877BB…82248C`）对齐，采集器、对照器、判据为本组新写（`.tmp\l8verify\capture.mjs` / `compare.mjs` / `mcp_probe.mjs`）。

---

## 1. 被测对象身份（自采三元组，复制前后各一次）

| 对象 | bytes | mtime | sha256 |
|---|---:|---|---|
| 新 exe 源 `target\debug\tensorlab.exe`（复制**前**） | 180,748,288 | 2026-12-08 23:16:50.284 | `EFDE428CBA4A925A8FF5AB9648FBBEE88C9C222DB3C140047743EE917037FE77` |
| 新 exe 副本 `.tmp\l8verify\tl-EFDE428C.exe` | 180,748,288 | 2026-12-08 23:16:50.284 | `EFDE428C…037FE77`（`COPY_IDENTICAL=True`） |
| 新 exe 源（复制**后**回取，23:46:57） | 180,748,288 | 2026-12-08 23:16:50.284 | `EFDE428C…037FE77` ⇒ 复制期间源**未被重建** |
| 改后源码 `apps\tl-cli\src\main.rs` | 20,911 | 2026-12-08 23:09:02.543 | `771F415990E0DFB0752B8A8FC25389CB16154EFEB8138DD86BBC67C0E71A3ACE` |
| 冻结基座 `target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe`（只读，采"改前"） | 180,750,848 | 2026-12-08 22:06:05.311 | `C6BAF9809B468271FF43868B8CEC6C66D0B9D068C38F516868F33F310CCDDAAD` |
| `apps\tl-cli\tests\cli.rs`（断言未被改） | 15,249 | 2026-12-08 06:02:36.721 | `111331B5131358CD71C6ED9171773F83D17172E0DF218FE6EB4D410F65CB7746` |

- **副本策略（按 Leader 23:45 指令改）**：不再放 `C:\tl-dw\`，一律落项目内 `.tmp\l8verify\`；`target\debug` 非冻结态 ⇒ 先复制、再回取源指纹，两向一致才开跑。
- **跑后只读复核（23:49:08）**：基座 `C6BAF980…`、`target\artifacts\tl-mcp-server-v2final-EEB97CF9…`、`main.rs`、`target\debug\tensorlab.exe` 四项三元组与开跑前**逐位相同** ⇒ 本单全程只读，未污染任何被测物。
- **报告措辞限定**：`target\debug\tensorlab.exe` 在跑后复核时仍是 `EFDE428C…`，但**这不能保证它今后不再被重建**（numeric 的编译任务在跑）；凡引用请以本文的三元组为准，不要以路径为准。

## 2. 采集方法与格定义（与 app-ide 对齐，不自己发明格）

- 格定义**逐条沿用**其 REPORT §3：5 类错误（`E1_syntax x = 1 +;` / `E2_undef_fn this_is_not_defined_xyz();` / `E3_error_fn error('boom');` / `E4_index_oob x = 5; x(2);` / `E5_undef_var boom_var`）× 3 路径（`run` / `snapshot <out> <script>` / `resume <session> <script>`）= 15 格；`snapshot_seed_ok`（`y = 2;`）= 1；`run_E6_timeout`（`while true; end` + `--timeout-ms 200`）= 1；REPL 两格（stdin `error('boom_repl')` / `1+1⏎error('boom_repl')⏎exit`）= 2。**合计 19 格**。
- **一处主动改进（不是放宽）**：两个 tag（before/after）**共用同一 cwd**（`.tmp\l8verify\work`），因此 `resume_*` stderr 里的绝对路径、会话文件大小在两轮里**天然相同**，不必像 app-ide 那样归一「工作目录名长度差 1 字节」。实测：`resume_*` 与 `snapshot_seed_ok` 的 `errB` 差额**恰好等于被删掉的重复行字节数**，无路径噪声残留。
- 采集器：`spawnSync(encoding: null)` 取**原始 Buffer**，逐格落 `.out.bin` / `.err.bin` / `.json`，并汇总 `summary.tsv`；`coreCount` 口径 = 取 stderr 中**第一条以 `Error` 开头的整行**，按整行出现次数计。
- 对照器（本组自写）判据：
  - 错误格：`exit` 同、`stdout` sha 同、`coreCount 2→1`、**改后 stderr（归一后）逐字等于改前 stderr 去掉尾部那一行重复**，且该重复行必须是改前的**最后一条**非空行；
  - 超时格：两侧 `exit=124`，改后同时含 `Execution cancelled by user` 与 `execution timed out after 200 ms`；
  - REPL 格：`exit`、`stdout` sha、`coreCount` 同，stderr 归一后逐字相等；
  - 成功格：`exit=0`、`stdout` sha 同。
  - 归一仅两样环境噪声：`[VM <n> ms]` → `[VM MASKED]`；`(<n> bytes)` → `(N bytes)`（同一 exe 同一 cwd 实测 389/392 都出现过，见 app-ide §5.3，本组两轮均为 392）。**行为本身零宽容**。

## 3. 19 格全表（before = `C6BAF980…`，after = `EFDE428C…`）

| # | 格 | exit | stdout B | errB | core | 判定 |
|---|---|---:|---:|---:|---:|---|
| 1 | `run_E1_syntax` | 1 → 1 | 0 → 0 | 164 → **88** | 2 → **1** | OK |
| 2 | `run_E2_undef_fn` | 1 → 1 | 0 → 0 | 134 → **74** | 2 → **1** | OK |
| 3 | `run_E3_error_fn` | 1 → 1 | 0 → 0 | 55 → **34** | 2 → **1** | OK |
| 4 | `run_E4_index_oob` | 1 → 1 | 0 → 0 | 133 → **73** | 2 → **1** | OK |
| 5 | `run_E5_undef_var` | 1 → 1 | 0 → 0 | 86 → **49** | 2 → **1** | OK |
| 6 | `snapshot_E1_syntax` | 1 → 1 | 0 → 0 | 164 → **88** | 2 → **1** | OK |
| 7 | `snapshot_E2_undef_fn` | 1 → 1 | 0 → 0 | 134 → **74** | 2 → **1** | OK |
| 8 | `snapshot_E3_error_fn` | 1 → 1 | 0 → 0 | 55 → **34** | 2 → **1** | OK |
| 9 | `snapshot_E4_index_oob` | 1 → 1 | 0 → 0 | 133 → **73** | 2 → **1** | OK |
| 10 | `snapshot_E5_undef_var` | 1 → 1 | 0 → 0 | 86 → **49** | 2 → **1** | OK |
| 11 | `resume_E1_syntax` | 1 → 1 | 0 → 0 | 261 → **185** | 2 → **1** | OK |
| 12 | `resume_E2_undef_fn` | 1 → 1 | 0 → 0 | 231 → **171** | 2 → **1** | OK |
| 13 | `resume_E3_error_fn` | 1 → 1 | 0 → 0 | 152 → **131** | 2 → **1** | OK |
| 14 | `resume_E4_index_oob` | 1 → 1 | 0 → 0 | 230 → **170** | 2 → **1** | OK |
| 15 | `resume_E5_undef_var` | 1 → 1 | 0 → 0 | 183 → **146** | 2 → **1** | OK |
| 16 | `run_E6_timeout`（`--timeout-ms 200`） | 124 → 124 | 0 → 0 | 98 → 98 | 1 → 1 | OK |
| 17 | `repl_err1` | 1 → 1 | 80 → 80 | 134 → 134 | 1 → 1 | OK |
| 18 | `repl_three_lines` | 1 → 1 | 90 → 90 | 147 → 147 | 1 → 1 | OK |
| 19 | `snapshot_seed_ok`（成功） | 0 → 0 | 0 → 0 | 114 → 114 | 0 → 0 | OK |

对照器原文末行：

```
# A=before(exe c6baf980) B=after(exe efde428c) cells=19 bad=0
```

**字节差额自洽核验**：15 个错误格的 `errB` 减量分别为 76 / 60 / 21 / 60 / 37（三类路径**完全同值**），恰好等于被删掉的重复行长度（例：`Error: Syntax error at position 7: unexpected token: Semicolon (found: ';')\n` = 76 B；`Error (line 1): boom\n` = 21 B）⇒ 减少的就是那一行重复，没有别的字节被顺手改掉。

## 4. 三条硬判据（逐条判，任一不符即 NO-GO）

| 判据 | 要求 | 本组实测 | 结论 |
|---|---|---|---|
| ① 错误格 stderr 核心消息 | 2 → 1 | 15/15 格 `coreCount` 2 → 1，且改后 stderr **逐字等于**改前去掉尾部重复行（`tailDupRemovedEq=true`、`tailDupIsLastLine=true` 全 15 格） | **符合** |
| ② 超时格 | `exit 124` 且两行不同文本**未合并** | 改后 `exit=124`、errB 98 未变，stderr = `Error (line 1): Execution cancelled by user\n[VM 198.0 ms]\nError: execution timed out after 200 ms\n`（两条不同文本，未粘成一行） | **符合** |
| ③ REPL 格 | 逐项与基座相等 | `repl_err1`：exit 1/1、stdout 80/80 B、errB 134/134、core 1/1，归一后 stderr **逐字相等**；`repl_three_lines`：exit 1/1、90/90 B、147/147、core 1/1，逐字相等 | **符合** |

- 判据 ① 的"逐字等于去掉尾部重复行"是比 `2→1` 更强的约束：它同时排除「把两行改成一行但要改文案」这种假修复。
- 判据 ② 顺带证否一件旧事：「stderr 全局恒两次」已被证伪（作废项），本单复核与之一致。

## 5. 关键格 stderr 原文（本组自采，非转引）

```
before/run_E1_syntax  (164B, core=2): "Error: Syntax error at position 7: unexpected token: Semicolon (found: ';')\n[VM 4.2 ms]\nError: Syntax error at position 7: unexpected token: Semicolon (found: ';')\n"
after /run_E1_syntax  ( 88B, core=1): "Error: Syntax error at position 7: unexpected token: Semicolon (found: ';')\n[VM 3.4 ms]\n"

before/resume_E1_syntax (261B, core=2): "workspace restored from …\.tmp\l8verify\work\ok_y2.tlsession (392 bytes)\nError: Syntax error …\n[VM 4.3 ms]\nError: Syntax error …\n"
after /resume_E1_syntax (185B, core=1): "workspace restored from …\.tmp\l8verify\work\ok_y2.tlsession (392 bytes)\nError: Syntax error …\n[VM 3.1 ms]\n"

before/snapshot_E2_undef_fn (134B, core=2): "Error (line 1): Undefined function: this_is_not_defined_xyz\n[VM 110.0 ms]\nError (line 1): Undefined function: this_is_not_defined_xyz\n"
after /snapshot_E2_undef_fn ( 74B, core=1): "Error (line 1): Undefined function: this_is_not_defined_xyz\n[VM 155.0 ms]\n"

before/run_E6_timeout (98B, exit=124): "Error (line 1): Execution cancelled by user\n[VM 205.0 ms]\nError: execution timed out after 200 ms\n"
after /run_E6_timeout (98B, exit=124): "Error (line 1): Execution cancelled by user\n[VM 198.0 ms]\nError: execution timed out after 200 ms\n"

before/repl_err1 (134B, core=1): "Error (line 1): boom_repl\n[VM 22.0 ms]\nError: 1 REPL line(s) failed in a non-interactive session (stdin is not a terminal); exiting 1\n"
after /repl_err1 (134B, core=1): "Error (line 1): boom_repl\n[VM 41.0 ms]\nError: 1 REPL line(s) failed in a non-interactive session (stdin is not a terminal); exiting 1\n"

before/repl_three_lines (147B): "[VM 21.0 ms]\nError (line 1): boom_repl\n[VM 21.0 ms]\nError: 1 REPL line(s) failed in a non-interactive session (stdin is not a terminal); exiting 1\n"
after /repl_three_lines (147B): "[VM 31.0 ms]\nError (line 1): boom_repl\n[VM 37.0 ms]\nError: 1 REPL line(s) failed in a non-interactive session (stdin is not a terminal); exiting 1\n"

before/after snapshot_seed_ok (114B, exit=0): "[VM 26.0 ms]\nworkspace snapshot written: …\work\ok_y2.tlsession (392 bytes)\n"   ← 两轮 errB 114/114 逐字只差 VM 毫秒
```

## 6. MCP 必须真测（不是"源码未改"推理）

**未重建的证据（表）**：`target\debug\tl-mcp-server.exe` 与冻结产物**逐字节相同** ⇒ 本轮 L8 改动没有重建 MCP 侧。

| 对象 | bytes | mtime | sha256 |
|---|---:|---|---|
| `target\debug\tl-mcp-server.exe`（源） | 180,544,000 | 2026-12-08 22:06:07.631 | `EEB97CF958C5CA8C029B1DD644BE18F2DFC2FD3F43C6A84019609AD7F7D187BE` |
| `.tmp\l8verify\tl-mcp-EEB97CF9.exe`（副本） | 180,544,000 | 2026-12-08 22:06:07.631 | `EEB97CF9…D187BE`（同 sha） |
| `target\artifacts\tl-mcp-server-v2final-EEB97CF9-20261208-220607.exe`（22:06 冻结产物） | 180,544,000 | 2026-12-08 22:06:07.631 | `EEB97CF9…D187BE` |
| `apps\tl-mcp-server\src\main.rs` | 12,075 | 2026-12-08 06:13:41.585 | `1F6B8B43DFFA0BFCC8BDA095946EB99B415B7D1E969C5E7AB4889CABFB97C703`（06:13，早于本单） |

**真实会话**（`mcp_probe.mjs`，一行一条 JSON-RPC 2.0，stdin 送入 5 条请求）：

```
initialize → tools/list → tools/call{name:"eval", code:"error('boom_mcp');"} → tools/call{name:"run", path:E3_error_fn.m} → tools/call{name:"eval", code:"disp(42);"}
```

实测（`mcp_after.summary.json`）：

| 项 | 值 |
|---|---|
| 进程 exit | **0** |
| **stderr** | **0 B** / `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`（空） |
| stdout | 1,105 B / `515ee902e03c44af95668efb8a84f2697f5a7aaf722704ce5059709e61162059`，非 JSON 行 0 |
| id 3（`eval` 报错） | `result[0].text` = `"ERROR: boom_mcp\n"`（16 B）⇒ **前缀 `ERROR: ` 成立** |
| id 4（`run` 报错） | `result[0].text` = `"ERROR: boom\n"`（12 B）⇒ **前缀 `ERROR: ` 成立** |
| id 5（正常 `disp(42)`） | `result[0].text` = `"42\n"`（3 B）⇒ 无错误时不加前缀 |

⇒ MCP 侧「错误走 `result[].text` 且带 `ERROR: ` 前缀、stderr 保持 0 B」**本组实测成立**，不是转引。

## 7. 桌面端：**未验证**（不写"不受影响"）

本单未构建 `tl-desktop`、未跑 `gui_smoke.mjs`，故对桌面端**没有任何实测**。按纪律只能写「未验证」，**不得**据"它走 `run_source_at_with_timeout`、不经过这三处调用点"来推断"不受影响"——那是代码推理，不是验收证据。桌面端回归需另开单或由 FINAL-REGATE 的四门禁覆盖。

## 8. 登记两条坑（只登记，未改代码/断言/runner）

**坑 47 · 并行 spawn 180MB exe 时时间型假红**

- 现象（app-ide 首轮，本组复核其原文）：`cargo test -p tl-cli` 18 条集成测试默认并行，`run_times_out_instead_of_hanging` 实测 **11.8974413 s** > 断言 `<10s` 而红；隔离重跑 0.61–0.62 s 通过、二轮全量 2.38 s 全绿。
- 本组旁证：本单 19 格**串行**执行，单次 spawn 耗时 279–533 ms（`summary.tsv` 的 `elapsedMs` 列），同一台机同一 exe。18 条并行各自 spawn 一颗 180MB exe 时，进程创建+缺页+调度被挤压到 10 s 量级是可解释的。
- **评估（建议，不代改）**：gate 侧跑 `-p tl-cli` 时，建议对含"墙钟阈值"的集成测试固定 `--test-threads=1`（或给该用例单独 `#[ignore]` + 串行阶段执行），否则会周期性产出与本单无关的时间型红。**本组未改该断言**——改断言就是改尺子。

**坑 48 · GBK 控制台吞掉首位数字（与坑 44 同族）**

- 现象：`11.8974413s` 在 GBK 控制台被显示成 `1.8974413s`，一度让「1.897 < 10 却失败」看似矛盾。
- 纪律：**判数一律 UTF-8 直读**（`[System.IO.File]::ReadAllText($p, UTF8Encoding($false))` 或从 `.json`/`.bin` 取原始字节），不得以控制台回显判数；报告里的时间/字节值必须来自文件或 Buffer 而非屏幕。

## 9. 与 app-ide 报的差异（不抹平，逐条解释）

| 项 | app-ide 报 | 本组实测 | 解释 |
|---|---|---|---|
| `run`/`snapshot` 类 errB | 164→88 / 134→74 / 55→34 / 133→73 / 86→49 | **完全相同** | 这些格 stderr 不含路径，与 cwd 无关 |
| `resume_*` errB | 265→188 / 235→174 / 156→134 / 234→173 / 187→149 | 261→185 / 231→171 / 152→131 / 230→170 / 183→146 | 其 cwd 名 `work_before`(11)/`work_after`(10) 差 1 字节且会话大小 392→389；本组两轮共用 `work`(4)，路径与会话大小**两轮完全相同**，故整体小 3–4 B。**core 与判定完全一致** |
| `snapshot_seed_ok` errB | 118→117 | 114→114 | 同上（路径与 `(392 bytes)` vs `(389 bytes)`） |
| `coreCount` / 判定 | 19 格 bad=0 | 19 格 bad=0 | 一致 |
| 超时格 | errB 98、两行未合并 | errB 98、两行未合并 | 一致 |

⇒ 两套独立采集在**全部 19 格的判据维度上一致**，仅 errB 的绝对值因 cwd 命名口径不同而整体偏移，属可解释差异，不构成分歧。

## 10. 更正登记（上一份报告的措辞，按 Leader 23:45 裁定）

上一份 `TL-EXE-LEDGER-BACKFILL-20261208` 报告里我写的是「删除区间 `[7725,12142)` 后重建 sha == 改前 sha」。**这句不完整**：只删中段留下 §L-1 尾段时，实算为 **25,593 B / `D885FDDC…CBC351B5`**（Leader 独立复算值），不等于改前 sha。

**正确措辞（以此为准）**：**删除插入段 `[7725,12142)` 且删除 `24,264` 之后的 §L-1 追加段**，重建 = **19,847 B / `3F3F23EEE1ACF7EB773B9B4A10159E7A0BB1A655A7D3879FAF3304C079B935FD`** = 改前 sha。

按纪律**未回写**那份报告正文，仅在此登记。

## 11. 事实 / 推断 / 不可判

**事实（原始字节或工具输出）**
1. 15 个错误格 `coreCount` 2→1，且改后 stderr 逐字等于改前去掉尾部重复行；`errB` 减量等于该行字节数。
2. 三类路径 exit 码不变（错误 1 / 超时 124 / 成功 0）；`stdout` sha 全 19 格不变（错误格与超时格恒为空输出 `e3b0c442…`）。
3. 超时格两行不同文本未合并；`[VM n ms]` 行 19 格全在。
4. REPL 两格逐项与基座相等（归一后 stderr 逐字相等）。
5. MCP：真会话 exit 0、stderr 0 B、错误 `result[0].text` 前缀 `ERROR: `；MCP exe 与 22:06 冻结产物逐字节相同。
6. 跑后复核：基座、MCP 产物、`main.rs`、`target\debug\tensorlab.exe` 四项三元组与开跑前逐位相同。

**推断（有依据未直接证）**
1. 坑 47 的 11.897 s 由并行 spawn + 机器负载造成——依据是串行 279–533 ms 与隔离重跑 0.61 s，但**未做 `--test-threads=1` 的完整对照**，故仍属推断（与本组未改断言一致）。
2. 新 exe 比基座小 2,560 B 属代码增减 + 链接布局，未做二进制段级 diff。

**不可判（本单无证据）**
1. 桌面端回归（未构建、未跑 `gui_smoke`）。
2. `[VM n ms]` 与 MATLAB 无此行的差异属既有登记项，本单不涉及、不重判。
3. `cargo test -p tl-cli` 全量是否稳定全绿（本单未跑该套测试；属 FINAL-REGATE 的四门禁范畴）。

## 12. 证据清单与命令原文

| 路径 | 说明 |
|---|---|
| `.tmp\l8verify\capture.mjs` | 本组采集器（4,325 B） |
| `.tmp\l8verify\compare.mjs` | 本组对照器（4,363 B，严格等值 + tail-dup removed） |
| `.tmp\l8verify\mcp_probe.mjs` | 本组 MCP 探针（2,831 B） |
| `.tmp\l8verify\before\` / `after\` | 各 19 格：`*.out.bin` / `*.err.bin` / `*.json` + `all.json` + `summary.tsv` |
| `.tmp\l8verify\work\` | 两轮**共用**的 cwd（6 个 `.m` + 会话文件） |
| `.tmp\l8verify\tl-EFDE428C.exe` / `tl-mcp-EEB97CF9.exe` | 冻结副本（各 180,748,288 / 180,544,000 B） |
| `.tmp\l8verify\mcp_after.stdout.bin` / `.stderr.bin` / `.summary.json` | MCP 原始字节（stdout 1,105 B / **stderr 0 B**） |

命令原文：

```
node .tmp\l8verify\capture.mjs <基座 C6BAF980….exe> before
node .tmp\l8verify\capture.mjs .tmp\l8verify\tl-EFDE428C.exe after
node .tmp\l8verify\compare.mjs
node .tmp\l8verify\mcp_probe.mjs .tmp\l8verify\tl-mcp-EEB97CF9.exe .tmp\l8verify\work\E3_error_fn.m .tmp\l8verify\mcp_after
```

## 13. 本报告的自我限定

1. 本报告**不**评价修复方案的优劣（是否该收口成 `exit_if_failed` 属设计判断），只回答"改后行为是否等于"改前减去重复行"。
2. 本报告**不**外推到全量对拍：19 格只覆盖 stderr 打印路径的三条子命令 + 超时 + REPL，与 3,223 例对拍口径无关。
3. 本报告的三元组均在本机 2026-12-08 23:46–23:49 采得；`target\debug` 非冻结态，凡引用请以本报告 sha 为准。

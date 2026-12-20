# 命令原文回取状态表（PARTIAL —— **未完成，勿当交付物引用**）

- 产出人：platform-eng-lead（非当事人）
- 目的：把 `RECHECK-LIST.md` 里标 `(原文待回取)` 的条目换成「该单原报告里的命令原文 + 出处行号」，供窗口关闭后逐条执行。
- 生成时刻：**2026-12-09 04:14**（构建窗口仍开，`cargo` PID 10536 / `rustc` PID 10092 存活）
- **本文件是过程件**：8 单中 **2 单取到逐字原文、4 单只取到形态、2 单该文件内根本没有命令**。**不得**据此执行任何门禁。
- 检索方式（可复现）：`grep -n` 于各单报告文件，模式 `\.exe|run "|命令|--script`；`-n` 行号与 `read_file` 同基准（1-based）。

---

## 状态总览

> 本表是**检索过程记录**（哪份文件查过、查到了什么）。**权威口径看下面「台账（原文/重建）」与「重建块 R1–R6」**：原文 **2 单 5 处**，重建 **6 单 6 块**。

| # | 结单 | 承载文件 | 逐字命令 | 形态 | 状态 |
|---|---|---|---|---|---|
| 1 | `TL-RUN-EXPR-ECHO` | `docs\review\2026-12-07-run-expr-echo-impact.md` | 无 | — | **未取到**（该文是影响面分析，非复现单） |
| 2 | `TL-L5-NO-FAKE-ECHO` | `docs\review\2026-12-07-no-fake-echo-r5-diagnosis.md` | 无 | **stdin 喂入** | **部分** |
| 3 | `TL-L0-CONSOLE-TEXT-VERBATIM` | `docs\review\2026-12-08-L0-console-text-verbatim.md` | 无 | — | **未取到**（该文件对 `\.exe\|run \|命令` **零命中**） |
| 4 | `TL-L8-CLI-PRINT-VERBATIM` | `docs\review\2026-12-08-cli-print-verbatim-app-ide.md` | 无 | `tensorlab run <script.m>` | **部分** |
| 5 | `TL-L5-FPRINTF-NEWLINE` | `docs\review\2026-12-08-fprintf-newline-localization.md` | 无 | `tensorlab.exe run <script.m>` | **部分** |
| 6 | `TL-L8-DOUBLE-WRITE-FIX` | `docs\review\2026-12-08-l8-double-write-fix\REPORT.md` | **有 3 条** | — | **取到** |
| 7 | `TL-L5-INDEX-OVERRUN-MSG` | `docs\review\2026-12-08-index-overrun-msg\REPORT.md` | **构建侧 + MATLAB 侧有** | exe 侧未命中 | **部分** |
| 8 | `TL-P0-ELFUN-3` | `docs\review\2026-12-09-p0-elfun-3\REPORT.md` | 无（只有判定行） | `--category elfun` | **未取到命令串** |

---

## 逐单明细（只写查到的，不补想象）

### 6. `TL-L8-DOUBLE-WRITE-FIX` —— **已取到**

- `REPORT.md:27`：`$ node .tmp\dwfix\recon.mjs`（逐格对照脚本的调用原文）
- `REPORT.md:214`：`## 5. cargo test -p tl-cli（实跑，两轮全量 + 隔离重跑）`
- `REPORT.md:238`：`cargo test -p tl-cli --test cli run_times_out_instead_of_hanging`（隔离重跑单条）
- 该单改后 exe：`REPORT.md:48` `target\debug\tensorlab.exe` **180,748,288 B** / `2026-12-08 23:16:50.284` / `EFDE428C…37FE77`

### 7. `TL-L5-INDEX-OVERRUN-MSG` —— **exe 侧已补（在验证脚本里，不在报告里）**

- **exe 调用原文**：`docs\review\2026-12-08-index-overrun-msg\verify_index_overrun_v2.ps1:56-59`
  ```
  function Invoke-Exe([string]$exe, [string]$script) {
      $psi = New-Object System.Diagnostics.ProcessStartInfo
      $psi.FileName = $exe
      $psi.Arguments = 'run "' + $script + '"'
  ```
  ⇒ **执行形式 = `<exe> run "<script.m>"`**，且 `:63` `$psi.WorkingDirectory = $repo`（**cwd = 仓库根**，与 §0.5 第 2 条前置一致）。
- 构建侧 `:81`：`cargo build -p tl-cli`（`C:\Users\admin\.cargo\bin\cargo.exe`），产物 `target\debug\tensorlab.exe`
- MATLAB 侧 `:28`：`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -batch "run('<driver.m>')"`（每格独立 `.m`、串行单实例；`bin\matlab.exe` 需提权不可用）
- 在盘脚本：`verify_index_overrun.ps1`（v1，**明确保留不改**作记录，见 v2 `:4`）、`verify_index_overrun_v2.ps1`、`index_overrun_expectations.tsv`、`index_overrun_expectations_v2.tsv`
- 改前/改后锚：`:7` `tensorlab-verbatim-016b163e…exe` / `016B163E…D044FE` / 180,771,328 B；`:8` `tensorlab-index-overrun-2a1078ce-20261208-195823.exe` / `2A1078CE…E9B61F` / 180,771,328 B
- ⚠ 该单自带警告 `:188`：**两版 exe 字节数相同**（180,771,328），「变了没」只能用 sha256 或实跑判，**禁用字节数**
- **附带取到（对 #4/#5 同用）**：`#4`/`#5` 报告的「`tensorlab run <script.m>`」与此处 `run "<script>"` **是同一形式**，故三单可用同一执行形态 `<exe> run "<script.m>"`（cwd = 仓库根）。

### 5. `TL-L5-FPRINTF-NEWLINE` —— **部分**

- `:26`：`print_report` 是 `tensorlab.exe run <script.m>` 的真实出口（`run_script` `main.rs:184`、`run_then_snapshot` `:200`、session 跑文件 `:230` 三处共用）
- 逐字命令（哪个 `.m`、哪些参数）**未在命中行内**，须读该文「命令/证据」段

### 4. `TL-L8-CLI-PRINT-VERBATIM` —— **部分**

- `:5`：覆盖范围 = `tensorlab run <script.m>` 的真实 stdout 出口（`print_report` 被 `:184`/`:200`/`:230` 与 `:434`（REPL）共用）
- `:196` 探针脚本：`.tmp\k2probe\print\check_timing_stream.mjs`（验 `[VM` 计时行走 stderr）
- 三元组：`:232` 主列 `tensorlab-build4-preserved-20261208-053516.exe` / 180,771,840 B / `3EFAC5A2…FC366`；`:233` 次列 `…superset-p7-unverified.exe` / 180,815,360 B / `0E5302F8…8C20`；`:234` 改后 `tensorlab-verbatim-016b163e-20261208-065504.exe` / 180,771,328 B / `016B163E…D044FE`

### 2. `TL-L5-NO-FAKE-ECHO` —— **部分（形态已知）**

- `:5`：采集时刻 2026-12-07 约 11:00，`target/debug/tensorlab.exe`，sha256 `598A62A1…`（非新建）
- `:99`：失败形态 = **`target/debug/tensorlab.exe` 598A62A1，stdin 喂入** ⇒ 执行方式 = **把脚本从 stdin 喂给 exe**，不是 `run <file>`
- 逐字命令行**未取到**

### 1 / 3 / 8 —— **未取到**

- 1 `2026-12-07-run-expr-echo-impact.md`：全文仅 `:61`/`:65`/`:144` 三处相关（判据条件、致命处描述、待查项），**无任何 exe 调用行**⇒ 该文不含复现命令，须转 `2026-12-07-repl-exit-code-and-zero-echo-runtime.md` 等单查。
- 3 `2026-12-08-L0-console-text-verbatim.md`：按 `\.exe|run |命令` 检索 **No matches found** ⇒ **该文件不含命令原文**，须转其上游/下游单。
- 8 `2026-12-09-p0-elfun-3\REPORT.md`：命中行只有判定结果（`:114` `[全类] 200 passed, 0 failed, …`；`:15` 改前 198/0 → 改后 200/0），**`--category elfun` 的完整命令行未在命中行内**。

---

## 台账（Leader 2026-12-09 04:14 裁：**原文 / 重建必须分开，不混一张表**）

| 类别 | 单数 | 处 | 明细 |
|---|---:|---:|---|
| **原文**（可在盘逐字引，可直接执行） | **2 单** | **5 处** | #6 `2026-12-08-l8-double-write-fix\REPORT.md:27`、`:238`；#7 `2026-12-08-index-overrun-msg\REPORT.md:81`（构建）、`:28`（MATLAB）、`verify_index_overrun_v2.ps1:56-59`（**exe 侧**） |
| **重建**（`ORIGIN=RECONSTRUCTED`） | **6 单** | 6 块 | #1 / #2 / #3 / #4 / #5 / #8，逐块见下 |

> **结论先行**：`RECHECK-LIST.md` 里 6 处 `(原文待回取)` **无法靠"回取"解决**（原报告根本没有逐字命令行），只能按 Leader 裁定走**重建**。重建块一律：① 显式标 `ORIGIN=RECONSTRUCTED`；② 附一句重建依据（哪份报告哪一段 + 按什么形态）；③ 结果必须标「**依据重建命令，非原始命令**」，并注「若日后找到原文需重跑对照」。
> **一条硬约束（对 6 块全适用）**：`run` 的参数是**脚本文件路径**（`verify_index_overrun_v2.ps1:59` `$psi.Arguments = 'run "' + $script + '"'`，`$script` 为 `.m` 路径），**未见任何"内联表达式"用法** ⇒ **重建命令一律写临时 `.m` 文件后 `run "<file>"`，不得写成 `run "fprintf('abc')"` 这种内联形态**（我 04:07 给 runtime 的 `fprintf` 提议用了内联形态，**此处更正**）。

---

## 重建块（6 块，逐块可直接执行）

### R1 `TL-RUN-EXPR-ECHO` — `ORIGIN=RECONSTRUCTED`

```
# 临时文件 tmp_expr_echo.m:
#   1+1
#   disp('after')
<exe> run "<临时目录>\tmp_expr_echo.m"
```

- **重建依据**：`2026-12-07-run-expr-echo-impact.md:65` 原文「B 组脚本 `1+1` ? `disp('after')`，run 路径只出 `after`」；调用形态取自 §台账「原文」第 5 处（`run "<file>"`，cwd = 仓库根）。
- **判定点**：stdout 是否**只**含 `after`、**缺** `ans = 2`（改后是否补上 `ans =` 块）。**逐字节 + 行数一起记**。

### R2 `TL-L5-NO-FAKE-ECHO` — `ORIGIN=RECONSTRUCTED`

```
# 从 stdin 喂入（注意：形态不是 run <file>）
#   disp(undefined_var)
<exe>            （stdin 送入失败脚本，非 TTY）
```

- **重建依据**：`2026-12-07-no-fake-echo-r5-diagnosis.md:99`「失败形态（`target/debug/tensorlab.exe` 598A62A1，**stdin 喂入**）」；`:5` 采集时刻与 exe sha `598A62A1…`（非新建）。
- **判定点**：失败时**不得**出现 `x = 0` 之类假回显；且**必须走 stdin 形态**，不得用 `run <file>` 替代（两者回显路径不同，换了形态等于换了判据）。

### R3 `TL-L0-CONSOLE-TEXT-VERBATIM` — `ORIGIN=RECONSTRUCTED`（**且本轮很可能无法执行**）

- **重建依据**：该单判据 = `console_text()` Output 分支**原样拼接**（`console.rs:240-284` 采集链）；承载文件 `2026-12-08-L0-console-text-verbatim.md` 对 `\.exe|run |命令` **零命中**，驱动入口未留存。
- **可用入口**：MCP 报告路径 / CLI `print_report`。⚠ **本轮 MCP 二进制未重建** ⇒ MCP 侧一律「**未验证（缺依赖）**」；重建只能落 CLI 侧，**且不能声称验证了 L0 的原始判据**。

### R4 `TL-L8-CLI-PRINT-VERBATIM` — `ORIGIN=RECONSTRUCTED`

```
# 临时 .m 内单行三段（依据 :152）
#   fprintf('p'); fprintf('q'); fprintf('r\n')
<exe> run "<临时目录>\tmp_verbatim3.m"
```

- **重建依据**：`2026-12-08-cli-print-verbatim-app-ide.md:5`（覆盖范围 = `tensorlab run <script.m>` 的 stdout 出口）+ `:152`（一行内三段被切成三行的复现形态）+ 台账第 5 处调用形态。
- **判定点**：stdout **逐字节**是否为 `pqr\n`（不得切成三行）。

### R5 `TL-L5-FPRINTF-NEWLINE` — `ORIGIN=RECONSTRUCTED`

```
# 临时文件 tmp_fprintf_abc.m 内容:  fprintf('abc')
<exe> run "<临时目录>\tmp_fprintf_abc.m"
# 对照档：tmp_fprintf_abc_loose.m 内容:  format loose; fprintf('abc')
```

- **重建依据**：`2026-12-08-fprintf-newline-localization.md:26`（`print_report` 是 `tensorlab.exe run <script.m>` 的真实出口）+ 台账第 5 处调用形态；MATLAB 真值两档都**不加尾换行**（该单既有事实）。
- **判定点**：stdout **恰好 3 B `abc`**、**无尾 `\n`**；**看字节，不看注释**（`console.rs:218-222` 注释不能当证据）。
- ⚠ 我 04:07 给 runtime 的提议写成 `run "fprintf('abc')"`（内联形态），**与 `run` 只收文件路径的事实不符，已在本文件更正**；若他已按内联跑过，那一格作废重跑。

### R6 `TL-P0-ELFUN-3` — `ORIGIN=RECONSTRUCTED`

```
node tests\toolbox_compare.mjs --category elfun
```

- **重建依据**：`tests\toolbox_compare.mjs:9` 与 `:836` 的 usage 原文 `node tests/toolbox_compare.mjs --category signal`；输出行由 `:959` 生成（`${PASS} passed, ${FAIL} failed, …`），与 elfun-3 报告 `:114` 的输出形态一致；判据（200/0）取自该单 `:15`。
- **判定点**：`200 passed, 0 failed`，且五分类（timeout/crash/warn/known/skipped）全 0；**exe 必须是 §3.0 的最终基座**（elfun-3 原基座 `C6BAF980…` 不合格）。
- **注意**：`--category` 是**严格相等**匹配（脚本 `:162` 明写「写成 `ops/datafun/io` 会静默变成 0 例」）⇒ 写成 `elfun` 以外的任何变体都会**静默 0 例**，那不是通过。

---

## 下一步（明确，不含猜测）

1. 对 #1/#3/#8：**换文件找**（各自的上游单/驱动脚本），找不到就写「该单未留存逐字命令，只能按形态重建」，并按 §3 的「命令原文出处（硬要求）」标明这是**重建**、不是原文。
2. 对 #4/#5/#7：读各自报告「命令/证据」段（预计每份 1–2 屏），取逐字行 + 行号。
3. 全部到齐后：重写 `RECHECK-LIST.md` §3 表的「执行方式」列，删掉 `(原文待回取)`，并给每条挂 `文件:行号`。

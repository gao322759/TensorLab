# TL-FINAL-REGATE 等待期准备件：方法 / 路径 / 模板（**数值全留空**）

- 产出人：platform-eng-lead
- 授权依据：team-leader 2026-12-09 03:09 明确「等待期批你提的三项」+ 三条限制（①只写方法与路径、任何数值一律留空、不许预先写预期结论；②不碰构建/target 指纹/基线抓取；③产出落报告位）
- 本文件**性质**：模板与口径。**本文不含任何实测数值、不含任何预判结论**。所有需要数字的位置一律写 `<留空>`。
- 本文件**不构成** FINAL-REGATE 的交付；`TL-FINAL-REGATE` 现为 `blocked`（`blocked by TL-L5-FORMAT-COMPACT-LOOSE + TL-K13-DIR-FUNC-BINDING`），解阻后另行产出正式报告。

---

## §1 文件级 diff 归纳（方法 + 字段模板）

### 1.1 为什么不能直接 `git diff`

- 本仓**无 git**（历次报告已多次确认）⇒ 拿不到「基线 commit → 当前 HEAD」的文件级 diff。
- 因此「文件级 diff」只能按 **双向核对** 得：
  - **声明腿**：各任务单的 `note` / 报告里**自己声明**改了哪些文件；
  - **现盘腿**：按文件**现盘三元组**（`bytes` / `LF` / `CR` / `口径B` / `sha256`）落表，供后续任何一次复跑对照。
- 两腿不重合 ⇒ 该行标 `UNRECONCILED`，**不得**自行补一个"应该是它改的"。

### 1.2 三元组采集口径（与既有全队口径一致）

| 项 | 采法 |
|---|---|
| `bytes` | `[System.IO.File]::ReadAllBytes($f).Length` |
| `LF` | 逐字节计 `0x0A` |
| `CR` | 逐字节计 `0x0D` |
| `口径B` | `LF + (末字节 ≠ 0x0A ? 1 : 0)` |
| `sha256` | `SHA256(ReadAllBytes)` 大写十六进制 |

> 铁律：**跨版本只比 `bytes + sha256`**。`LF` / `口径B` 只用于解释差异，不用于判"是否变过"。

### 1.3 模块分组（归属与 glob 范围）

| 组 | 归属责任人 | 路径范围（glob） | 说明 |
|---|---|---|---|
| 内核 | numeric-core-lead | `crates\tl-kernel\**`、`crates\tl-linalg\**`、`crates\tl-types\**` | L0–L2 |
| runmat | numeric-core-lead（K13 责任层） | `third_party\runmat\**`（排除 `**\target\**`） | 嵌入的 RunMat 副本 |
| L7 .m | toolbox-lead | `toolbox\**`（`*.m` 为主，另含 `*_cases` 无关） | 纯 m 工具箱 |
| runner / 尺子 | platform-eng-lead（口径）/ toolbox-lead（实现） | `third_party\runmat\runmat-vm\src\interpreter\runner.rs`、`tests\toolbox_compare.mjs` | 对拍尺子 |
| CLI / 三端 | app-ide-lead | `crates\tl-cli\**`、`crates\tl-commands\src\**`、`apps\tl-desktop\**` | L8 |
| 文档 | 各自 | `docs\**` | 只登记，不参与代码影响面 |

> 注：`runner.rs` 的**权威路径**是 `third_party\runmat\runmat-vm\src\interpreter\runner.rs`（另有一个 491,400 B 的 `third_party\runmat\runmat-runtime\tests\analysis\runner.rs`，**同名不同文件**，引用时必须写全路径，否则必错）。这是本轮新增的一条坑，建议登记进坑表（编号待 Leader 确认后落）。

### 1.4 每行字段模板（**数值位留空**）

```
| 组 | 文件（绝对路径） | bytes | LF | CR | 口径B | sha256 | 声明出处（单号 / 报告相对路径） | 意图 | 影响面 | 属本批? |
|----|------------------|-------|----|----|-------|--------|-------------------------------|------|--------|---------|
| 内核 | ... | <留空> | <留空> | <留空> | <留空> | <留空> | #TL-XXXX · docs\review\<dir>\REPORT.md | <一句：为什么改> | <一句：会波及谁> | 是/否/待核 |
```

### 1.5 三条禁止

1. **禁止用 mtime 证明内容改动**：mtime 只证明"文件被写过"，不证明"内容变了"。mtime 只能作 `UNRECONCILED` 行的**线索**，不能当证据。
2. **禁止把构建产物当源码改动**：`target\**` 一律不进本表。
3. **禁止把「同一任务单声明」当成「已核实」**：声明腿必须能被现盘腿对上，否则标 `UNRECONCILED`。

---

## §2 逐项复跑证据路径清单（六项，逐项独立、不许合并）

### 2.1 六项的既定归属

| # | 项 | 归属单 | 责任人 |
|---|---|---|---|
| 1 | K2（标量 `x(:)` 切片/赋值） | `#TL-FIX-K2` + `#TL-K2-INDEX-FORMS` | numeric-core-lead |
| 2 | 26 FAIL（L7 真实缺陷） | `#TL-L7-FIX-26FAIL` | toolbox-lead |
| 3 | 19 校验（abnormal 输入校验缺失） | `#TL-L7-FIX-VALIDATION-19` | toolbox-lead |
| 4 | 10 shape（WARN 分诊出的真缺陷） | `#TL-L7-FIX-WARN-31` | toolbox-lead |
| 5 | 21 用例本身错 | `#TL-L7-FIX-WARN-31` | toolbox-lead |
| 6 | runner 度量（244 条误归 KNOWN/WARN） | `#TL-FIX-RUNNER-METRICS` | toolbox-lead |

### 2.2 每项必须独立的字段（**数值位留空**）

```
### 项 <n>：<名称>
- 归属单：<单号>（note 路径：view_task(action='note')）
- 命令原文：<逐字，不缩写>
- EXIT：<留空>
- TIMED_OUT：<留空>
- elapsed：<留空>
- 前行为：<改前该批用例的桶归属 / 判红情况 —— 须带回执路径，无回执就写「无回执」>
- 后行为：<改后同一批用例的桶归属 / 判红情况 —— 同上>
- 差异：<仅"前→后"的定向说明，不许写成通过率>
- 证据路径：<报告绝对路径> + <raw 绝对路径>
- 证据级别（D6）：实测 / 变异体级 / 推断级
- 缺口：<缺哪一侧就写缺什么，不许用推断补>
```

### 2.3 硬约束（抄自任务正文 + D6）

- **逐项证据，不许合并**：六项各自给 exit code + elapsed + 前后行为差异。
- **「前行为」若取不到**（例如该单是在脏树上做的），就写「无回执」，**不得**用"推测原本会红"补位。
- **禁止出现任何"整体 before vs after 数字对比"**：`TL-FINAL-REGATE` 正文已明确 before 不可得（23:33:37 的 exe sha 未记录且已被覆盖）。
- 若引用 K2 的 before/after，**必须**写「范围限 438 例 K2 探针集」，不得外推到全量。

---

## §3 四门禁命令原文模板 + done 文件字段规范

### 3.1 四条门禁（命令原文，按现盘实际路径）

```powershell
# 1) fmt
cargo fmt --all -- --check

# 2) test（默认串行/限并行；5 个 test bin 并行链接会打穿内存）
cargo test -j 2

# 3) 分层门
cargo xtask layers

# 4) 对拍 + GUI 冒烟（两条独立命令，不是一条）
node tests\toolbox_compare.mjs
node apps\tl-desktop\ui\tests\gui_smoke.mjs
```

> 路径核实：`tests\toolbox_compare.mjs` 存在；`gui_smoke.mjs` 在 `apps\tl-desktop\ui\tests\`（另有 `apps\tl-desktop\src-tauri\tests\gui_smoke.rs` 为 Rust 侧）。`frozen\v0.2.0\...` 与 `.tmp\rotest\...` 下的是**历史副本**，不得当作本轮门禁对象。

### 3.2 done 文件字段规范（每个门禁一份，不许共用一份）

| 字段 | 取值域 | 采法 | 判读规则（**必须照此读**） |
|---|---|---|---|
| `EXIT` | 整数 | `$LASTEXITCODE` / `Start-Process -PassThru` 的 `ExitCode` | 必须写成数字；`$null` 要写成 `<null>` 并视为未跑 |
| `TIMED_OUT` | `True` / `False` | 是否触发超时强杀 | `True` ⇒ 该门禁**作废**，不许写"超时但基本通过" |
| `ARTIFACT_FRESH` | `yes` / `no` | 产物 mtime > 本次开跑时间 | `no` ⇒ 拿到的是旧产物 ⇒ **结论作废** |
| `EXE_BYTES` | 整数 | `ReadAllBytes().Length` | 与 `EXE_SHA` 成对出现，缺一不可 |
| `EXE_MTIME` | `yyyy-MM-dd HH:mm:ss.fff` | `Get-Item.LastWriteTime` | 只作辅助，**不得**单独作证据 |
| `EXE_SHA` | 64 位大写 hex | `SHA256(ReadAllBytes)` | 跨版本只比 `bytes + sha256` |
| `COMPILED_CRATES` | 多行原文 | cargo 输出里 `Compiling <crate> vX` 的**原文行** | **必须含目标 crate**；不含 ⇒ 该 crate 的测试结果是 `SKIP` 口径 = 未校验，**不等于**通过 |

### 3.3 判定顺序（缺一步就不许下结论）

1. `TIMED_OUT=False` 且 `EXIT` 为数字 → 才进入读判。
2. `ARTIFACT_FRESH=yes` → 否则产物旧，作废重取。
3. `COMPILED_CRATES` 含目标 crate → 否则 SKIP，不许算 pass。
4. 四门禁**每条单独给** `命令原文 + 关键输出原文`，不许只给结论。
5. 三项状态必须分栏写清：**已验证** / **未验证（缺依赖或未覆盖）** / **阻塞**，三者不得混写。

### 3.4 未验证项的记账（按 D6 + ⑦ 7.7-4）

- 12 类 `±Inf` 行为：`±Inf` 幅值**零覆盖** ⇒ 这些**不得**计入"已验证"；FINAL-REGATE 报"全绿"时须显式挂在未验证清单下。
- 推断级结论（含"若修 L 则 4 条推算转红"）：**不计入"已判红"条数**。
- `SKIP`：`matlab:false` 判 SKIP = **未校验**，不等于通过（runner `:627-629`）。

---

## §4 本文件的自我限定（自曝）

- 本文件**没有**任何数值。凡出现 `<留空>` 的位置，都是等解阻后实测填入的地方。
- 本文件**没有**跑任何门禁、**没有**碰 target、**没有**取任何基线指纹。撰写期间唯一执行过的读操作是 `Get-ChildItem` / `Test-Path` 定位路径。
- §1.3 里 `runner.rs` 同名两文件是本轮**新发现**，我只报路径与事实（两份都存在），**不**判定哪份是本轮该改的——这属 K13 责任层（numeric）。

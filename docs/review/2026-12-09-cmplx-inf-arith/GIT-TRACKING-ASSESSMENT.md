# 只读评估：`docs\review` 是否纳入版本控制

> 只读评估，**未执行任何 git 写操作**（无 add / commit / config）。采集时刻 2026-12-09 05:04（见消息内时间戳）。
> 评估人 numeric-core-lead；用途：Leader 上报用户裁决「`docs\review` 是否纳入版本控制」。
> 本文件不记录自身 sha/bytes（外部载体为汇报消息，遵守「活文件不记自身校验码」）。

## 1. 工具链事实（更正「本仓无 git」）

| 项 | 实测 |
|---|---|
| `where.exe git` | 无输出（错误信息：「用提供的模式无法找到文件」） |
| `Get-Command git` | 空 |
| 注册表 `HKLM\SOFTWARE\GitForWindows`、`WOW6432Node`、`HKCU` | **三个均 absent** |
| `C:\Program Files` 递归 | **0 命中** |
| `C:\Users\admin\AppData\Local` 递归 | **命中** `...\TensorLab\tools\MinGit\cmd\git.exe`、`...\MinGit\mingw64\bin\git.exe` |
| 实跑版本 | **git version 2.55.0.windows.5** |

⇒ 准确表述：**是 git 仓库，且有项目自带的可用 MinGit，只是不在 PATH。**

## 2. 追踪状态（结构性缺口：不是「没工具」，是「没入库」）

| 检查 | 结果 |
|---|---|
| `git ls-files -- docs/review` | **0 条** |
| `git ls-files -- docs/review/2026-12-09-cmplx-inf-arith` | 空 |
| `git log -- .../TASK-SHEET.md` | 空（无历史） |
| `git status --porcelain -- .../2026-12-09-cmplx-inf-arith` | **`?? docs/review/2026-12-09-cmplx-inf-arith/`** |
| `git check-ignore -v .../TASK-SHEET.md` | 无命中（**不是被 ignore**） |
| `.git\index`（523,701 B）内搜 `docs/review` | 搜不到 |
| `.git\logs\HEAD` | 有真实提交：`a307cad3…` / `a7d7de20…` / `658dfb74…`（作者 TensorLab） |

⇒ **旧版不可从 git 恢复**；但「可修」——把 `docs\review` 入库后，此后每版「改前 sha」都能拿到。

## 3. 规模（决定入库成本）

- `docs\review` 递归：**3,226 个文件 / 17,222,988 B / 16.43 MiB**
- 按扩展名（文件数 / 字节）：`.bin` 1405 / 245,801；`.m` 664 / 722,988；`.txt` 336 / 968,614；**`.md` 223 / 4,502,513**；**`.json` 206 / 8,862,248**；`.tsv` 136 / 644,544；`.log` 89 / 367,154；`.ps1` 65 / 250,193；`.cjs` 59 / 174,750；其余 13 类合计约 470 KB。
- **若执行 `git add docs/review`，实际入索引 = 3,149 个文件**（`git ls-files -o --exclude-standard -- docs/review` 计数）；**被忽略 77 个**（例：`.gitignore:23:*.log` 命中 `...\last-run-20261207-071454.log`）。
  - 口径提示：按扩展名统计 `.log` 有 **89** 个，与「3,226−3,149=77」差 **12**，说明被忽略的不止 `*.log`（或两套统计口径不同）。**未逐一核对，标待核。**

## 4. 仓库现状

| 项 | 值 |
|---|---|
| `git ls-files` 总数（现管文件） | **3,875** |
| `git status --porcelain` 总行数 | **432**，且**全部为 `??`（untracked）**，无 `M`/`A`/`D` |
| 根 `.gitignore` | 存在，54 行（本评估已通读） |

`.gitignore` 中与本议题相关的条目：

- `:23 *.log`（解释上面 77/89 的来源）
- `:38 /.tmp/`（**我方过程件不会污染索引**，支持可执行性）
- `:40` 注释原文：`# Standalone probe crates (e.g. .probe/schur-order: A2 极点顺序探针) — scratch 资产，不是产品代码、不进 workspace members、不进 git；结论与原始输出落 docs/review/*.md`
- **无任何条目排除 `docs/review`**（`check-ignore` 对目录内文件无命中）

## 5. 「为何一直没 add」——有据 / 无据分开写

- **有据**：`.gitignore` **没有任何**排除 `docs/review` 的规则；且 `:40` 的注释**明确把 `docs/review/*.md` 作为「结论与原始输出」的落点**。
  ⇒ 「被规则有意排除」不成立。
- **无据**：是否存在**人为决定**（例如嫌体积 / 认为临时性）从未 add——**无 ADR、无 commit message、无 ignore 条目可引**。**写「无据」，不猜。**
- **可核的旁证（不足以定论）**：仓库自带 MinGit ⇒ 项目本来就要做版本控制；`docs\review` 已达 16.43 MiB / 3,226 文件的量级，若要入库，**体积主要来自 `.json`（8.9 MB）与 `.md`（4.5 MB）**。

## 6. 三个可选口径（供裁决，不含倾向）

| 口径 | 入索引文件数 | 收益 | 代价 |
|---|---|---|---|
| A 全量入库 | 3,149 | 任何报告「改前 sha」可复核 | 仓库增重约 16 MiB；`.json` 占一半以上 |
| B 仅入库结论类（`*.md` + `*.tsv`，必要时 `*.ps1`/`*.m`） | 需再计数（`.md` 223 + `.tsv` 136 + `.ps1` 65 + `.m` 664） | 结论与台账可复核，原始 JSON 输出不入库 | 「原始输出」仍不可复核，需配台账 sha |
| C 不入库，改用外部台账 | 0 | 零仓库增重 | 只能记 sha，**旧版物理文件仍不可复核**（当前状态） |

> 三者均需用户裁决；本文件不推荐、不执行。

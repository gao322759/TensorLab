# 只读评估 v2：`docs\review` 是否纳入版本控制

> 只读评估，**未执行任何 git 写操作**（无 add / commit / config 写入）。采集 2026-12-09 05:07 前后。
> 评估人 numeric-core-lead。本文件不记自身 sha/bytes（外部载体＝汇报消息）。
> **v2 变更**：按 Leader 05:06 要求，①**收回**一条错误推理（见 §5），②清掉两个待核点（§3、§7），③**修正 v1 里的规模数字**（v1 未加 `-Force`，漏了 22 个隐藏属性文件）。

## 0. v1 数字更正（原表述 → 反例 → 新表述）

- **原表述**：`docs\review` = 3,226 文件 / 17,222,988 B / 16.43 MiB；`.bin` 1,405 个 / 245,801 B。
- **反例**：改成 `Get-ChildItem -Recurse -File -Force` 后为 **3,248 文件 / 17,284,123 B / 16.48 MiB**；`.bin` **1,417 个 / 247,959 B**。差 22 个文件 → 其中 12 个是 `.bin`。
- **原因**：v1 未加 `-Force`，漏掉带 **Hidden 属性**的文件；`hidden_attr_files` 复核显示这些文件**名字不以 `.` 开头**（`Where Name -like '.*'` 计数为 0），所以只按扩展名/名字统计看不出来。
- **新表述**：规模数字一律以 `-Force` 口径为 **3,248 / 17,284,123 B / 16.48 MiB**；`.md` = **226 个 / 4,555,577 B**。

## 1. 工具链事实

`where.exe git` 无输出；`Get-Command git` 空；注册表三处 `GitForWindows` 均 absent；`C:\Program Files` 递归 0 命中；
`C:\Users\admin\AppData\Local` 命中 `...\TensorLab\tools\MinGit\cmd\git.exe`，实跑 **git version 2.55.0.windows.5**。
⇒ **是 git 仓库，且有项目自带可用 MinGit，只是不在 PATH。**

## 2. 追踪状态

`git ls-files -- docs/review` = **0**；`git log -- .../TASK-SHEET.md` 空；`git status` = `?? docs/review/2026-12-09-cmplx-inf-arith/`；
`check-ignore` 对 `TASK-SHEET.md`/`VERSIONS.tsv` 无命中；`.git\index`（523,701 B）内搜不到 `docs/review`；
`.git\logs\HEAD` 有真实提交 `a307cad3…` / `a7d7de20…` / `658dfb74…`。
⇒ **旧版不可从 git 恢复；缺口原因是「没入库」，不是「没工具」。**

## 3. 待核点一（已清）：忽略清单完整，且**只有一条规则**

- `git ls-files -o --exclude-standard -- docs/review` = **3,159**
- `git ls-files -o --ignored --exclude-standard -- docs/review` = **89**，逐条 `check-ignore -v` 分组后**全部命中同一条规则**：
  **`.gitignore:23:*.log` → 89 files**
- 3,159 + 89 = **3,248 = 文件系统 `-Force` 总数**（分毫不差）
- 其它潜在规则源逐一排除：`core.excludesfile` **未设置**；`.git\info\exclude` 存在但**有效行 = 0**；`docs` 下**无嵌套 `.gitignore`**。

**v1 那「差 12」是我自己的计数口径造成的，不是隐藏规则**：
v1 用 `Measure-Object -Line` 统计 git 输出、又用**未加 `-Force`** 的目录枚举，两条口径不一致 ⇒ 差 12。
补一条旁证：`Compare-Object` 对 git 集合与文件系统集合做差集，实测 **fs_only=18 / git_only=18 且逐条同名**（如 `2026-12-02-P0B-改动记录.md`）——
`core.quotepath` **未设置（默认 true）**，git 会把非 ASCII 路径转义输出，未反转义才造成 18/18 的假差集；**真实差集 = 0**。

## 4. 待核点二（已清）：`.bin` 是什么

- **规模**：1,417 个 / 247,959 B；**平均 175 B**；**0 字节 178 个**；min 0、max 11,672。
- **内容**：不是二进制负载，而是**运行期 stdout/stderr 的原样捕获**（以 `.bin` 存以避免编码转换）。
  最大者 `MCPRAW_7d776713_accept.stdout.bin`（11,672 B）首 24 字节：`7b 22 69 64 22 3a 31 2c 22 6a 73 6f 6e 72 70 63 22 3a 22 32 2e 30 22 2c`
  ＝ `{"id":1,"jsonrpc":"2.0",` —— 即 **JSON-RPC 行**，纯文本内容。
- **分布（Top 5 目录）**：`raw` 364、`2026-12-09-format-compact-loose` 294、`2026-12-08-display-ans-block` 270、`2026-12-08-debug-string-leak` 135、`2026-12-08-index-overrun-msg` 90。
- **对入库判断的影响**：Leader 的判断成立——**A 档的真实代价是「对象数量」（+1,417 个近空对象、其中 178 个 0 字节），不是 +16 MiB 体积**。v1 用「+16 MiB」描述代价**不准确**，此处更正。

## 5. 收回一条错误推理（Leader 05:06）

- **原表述（v1 §5）**：「`.gitignore:40` 注释明确把 `docs/review/*.md` 当结论落点 ⇒『被规则有意排除』不成立」。
- **反例**：该注释原文区分的是「**scratch 资产不进 git**」与「**结论与原始输出落 `docs/review/*.md`**」——
  它只说 `docs/review` 是**结论的落点**，**没有说结论要不要进 git**。
- **新表述**：该注释**既不能证明应入库、也不能证明不应入库**，只能证明「**`docs/review` 不是 scratch 资产**」。
  ⇒ **注释 ≠ 行为证明**，不得用注释推断追踪策略。
- **仍然成立的部分**（与注释无关，只看规则）：`.gitignore` 中**没有任何条目排除 `docs/review`**（§3 的完整清单可证），
  所以「**被 ignore 规则排除**」这个具体说法不成立；至于「**有人刻意决定不 add**」，**无 ADR / 无 commit message / 无 ignore 条目 ⇒ 无据**，不猜。

## 6. 仓库现状

`git ls-files` = **3,875**；`git status --porcelain` = **432 行，全部 `??`**（无 M/A/D）；根 `.gitignore` 54 行已通读。

## 7. 三个口径（供用户裁决；本文件不推荐、不执行）

| 口径 | 入索引对象数 | 收益 | 代价 |
|---|---|---|---|
| A 全量入库 | **3,159** | 任何报告「改前 sha」可复核 | **+3,159 个对象（含 1,417 个近空 `.bin`、178 个 0 字节）**，+16.48 MiB；索引与历史会被近空对象稀释 |
| B 仅结论类（`.md` + `.tsv`，必要时 `.ps1`/`.m`） | 需定档后再计数 | 结论与台账可复核；把近空 `.bin` 与原始 JSON 挡在库外 | 原始输出仍不可复核，需配台账 sha |
| C 不入库，仅外部台账 | 0 | 零仓库增量 | 只能记 sha，**旧版物理文件仍不可复核**（当前状态） |

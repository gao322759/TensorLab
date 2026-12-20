# 门禁 raw 文件勘误索引（ERRATA）

> 建立时间：2026-12-07 13:3x（platform-eng-lead）
> 用途：**反向索引**——说明哪些历史门禁 raw 段的「整体退出码 = 0」不能当通过、哪些结论被它支撑过、以及现在该怎么引用。
> 配套：`docs/testing/gates-semantics.md`（判定语义与引用规则）、`docs/review/2026-12-07-gates-skip-semantics-report.md`（本轮负对照总报告）、`docs/gaps.md` K-GATE-1。

## 0. 一句话结论

**机制有缺陷，结论没被污染。** 旧退出逻辑只匹配 `*|FAIL|*`（`tools/gates.sh` L403-409；旧 `tools/gates.ps1` 同构），
`BLOCKED` / `SKIP` 因此被算成"非失败" ⇒ 整体 rc=0；**唯一受影响的历史实例是 `20261203T141546Z-12238`（5 个 stage 全 `BLOCKED`）**，
而引用它的那份报告**没有**把 rc=0 当通过——所以**不需要更正任何结论**，只需要把"rc=0 不等于通过"这条钉在文件上。

## 1. 逐条反向索引

| # | 文件 / 段 | 该段实际内容 | rc 为何不可信 | 引用方 | 支撑过什么结论 | 结论是否仍有效 | 处置 |
|---|---|---|---|---|---|---|---|
| E1 | `docs/review/P0A-gates-raw.md` · RUN `20261203T141546Z-12238`（2026-12-03 14:15:46 UTC） | `deps INFO` + **`fmt PASS`** + `check`/`layers`/`test`/`compare`/`gui` **五个 `BLOCKED`** | 旧逻辑只认 `FAIL`；`BLOCKED` 落进"非失败" ⇒ **整体 rc=0** | `2026-12-03-现状分析与下一步规划-v3.md` §0、`-v3.1.md` §0（均写明"证据主源"为该 RUN_ID） | 「门禁**只有 fmt 一格真绿**（rc=0，2s），其余 5 阶段全部**环境阻断**（既不是通过也不是失败）」 | **有效**，无需更正：该报告照抄 `BLOCKED` 原词、并明确写"本轮唯一可对外说绿的只有 fmt" | 已在 raw 末尾追加 ERRATA 块（本文件 §3）；本表登记反向索引 |
| E2 | 同文件更早 4 段：13:15:14 / 13:15:53 / 13:23:38 / 13:25:18 | 每段只有 `deps \| INFO`，`fmt/check/test/layers/compare/gui` **一条判定都没有**，`仓库 HEAD：n/a` | 不是退出码问题，是**根本没跑** | `2026-12-03-现状分析与下一步规划-v2.md` L44 / L268 | 该报告当时已自述「该批历史数据不能作为任何"已实测"的证据」 | **有效**（当时就判为不可用） | 维持原判，本条只作台账 |
| E3 | 同文件 RUN `20261203T232440Z-1880` 及之后各段 | 含 `SKIP` 判定（汇总表脚注已写"SKIP 不等于通过"） | 同一缺陷（`SKIP` 也落进"非失败"） | 未发现以之为通过证据的结论 | — | 按"未见被引用"处理，**不等于"确认无人引用"**（见 §2） | 引用前按本文件口径复核 |
| E4 | `docs/review/2026-12-06-gates-v0.8.md` | 开头即声明"历史 raw 只对旧树 `658dfb7` / `--no-matlab` 成立，**不作为本基线依据**" | 已自带边界 | — | — | 有效 | 维持 |

## 2. 边界（诚实声明，不许读成"没问题"）

- 我查的范围是**仓库内落盘的文件**（`docs/`、`tools/`、根 `*.md` 的文本引用）。**`target/` 与 `docs/review/` 之外、别人跑过但没有落盘 raw 的 gates 运行，我查不到。**
- **因此从本轮起执行一条硬规矩**：**凡是没有落盘 raw 文件的 gates 结论，一律不得作为证据引用。**
  "查不到"在别人眼里等于"可能没问题"，而"不得引用"是明确禁止——后者可执行。该条已写入 `docs/testing/gates-semantics.md`。
- 本节 E3 行写的"未发现引用"只代表**我没找到**，不代表"确认无人引用"。

## 3. 对 raw 文件做了什么（只追加，未改任何旧行）

在 `docs/review/P0A-gates-raw.md` **末尾追加**一个 `## ERRATA …` 块（不是一次运行、没有 `本次运行` 头、标了日期与作者），内容为：

- 凡汇总表出现 `BLOCKED` 或 `SKIP` 的 `rc=0` 段，该 `0` 不代表通过；
- 点名 E1 实例，并写明"结论未被污染"及理由；
- 现行判定口径（`SKIP`/未知判定 ⇒ `INCONCLUSIVE` rc=3；`FAIL` ⇒ 1；构建闸拒绝 ⇒ 4）；
- 提示 `tools/gates.sh` 仍未修（K-GATE-1），读到新 `rc=0` 段仍需复核。

> 施工记录（诚实留痕）：第一次追加用了双引号 here-string，PowerShell 把 `` ` `` 当转义符，`` `tools `` 被吃成 TAB、`` `0 FAIL `` 被吃成控制字符。
> 已按行定位截除该段并用**单引号 here-string** 重写，复核 `bytes=23229 / NUL=0 / TAB=0 / U+FFFD=0`。**旧行一行未动**（截除范围 = 我追加的那一段）。

## 4. 仍未关闭的部分：`tools/gates.sh` 本身

| 项 | 现状 | 证据 | 为什么本轮没直接改 |
|---|---|---|---|
| `tools/gates.sh` 退出码 | **仍然是 `FAIL` 才 rc=1，`BLOCKED`/`SKIP` 仍 rc=0** | L403-409 `case "$row" in *"\|FAIL\|"*) rc=1 ;;` ；文件头 L29 说明「仅 INFO/SKIP → 0」本身就是该错误策略的书面化 | 本机**没有可用 bash**：`C:\Windows\System32\bash.exe -c 'echo ok'` 报 `WSL (11 - Relay) ERROR: CreateProcessCommon:881: execvpe(/bin/bash) failed: No such file or directory`。**改 shell 却无法 `bash -n`/实跑，等于交一份没测过的修复书**，故只登记 + 给补丁，不落盘 |
| 需要的补丁（待 Leader 放行/由有 bash 的环境执行） | ① L403-409 换成"任一未知判定/未定判定 ⇒ rc=3"；② L29 注释同步；③ `stage_blocked` / `skip_gate` 的判定值纳入未定桶；④ 汇总表加 `SKIP` 计数列 | 与 `tools/gates.ps1` 现行实现同构（ps1 已实跑自检 S1–S4，见 `docs/review/2026-12-07-gates-skip-semantics-report.md` §S） | 见上 |

登记位置：`docs/gaps.md` K-GATE-1（验收标准已含"`BLOCKED`/`SKIP` 必须 rc≠0"）。

# (a) `arguments` 多输入语法块探测 + 前条件 1 树快照

采集者：toolbox-lead｜时间：2026-12-09 21:26–21:30｜被测 exe：`target\artifacts\tensorlab-filename-v2-BB986306-20261209-084436.exe`（180,847,104 B / `BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE`）

---

## §1 结论（三选一）：**不支持**

多输入语法块（`arguments` + `arguments (a,b)` + `arguments (a,b,c)`）在冻结 exe 上 **EXIT=1**，stderr 原文：

```
Error: unsupported function arguments-block kind
```

且 **stdout 0 B**（脚本首行的 `fprintf` 标签都没打出）⇒ 失败发生在**解析期、执行之前**。

**对照**：单一 `arguments` 块（含默认值）同一 exe 上 **EXIT=0**，输出 `F3 args_block_with_default` / `NOERR r=[7 0.05]` / `DONE`。
⇒ 失败因子是**多语法块形态本身**，不是「`arguments` 不被支持」、也不是探测手段的问题。

## §2 关键做法：先踩了一个陷阱，改隔离后重做

首轮把 4 种变体放在**同一个 `addpath` 目录**里跑，四格全部 EXIT=1 且 **stdout 0 B**，连第一个 `fprintf` 都没出。
说明：**TL 会在执行前解析 addpath 目录内的函数文件**；目录里只要存在一个语法不支持的 `.m`，整次运行**整体失败**，且失败点在跑起来之前。

⇒ 改为**每个变体独立目录**重做隔离（`p_plain\`、`p_ms\`，各自 `drv.m` + 一个函数文件）。
⇒ 作废组（**不作证据**）：`args_ms_probe.*`、`args_plain_probe.*`、`args_iso_probe.*`——同目录混放导致污染。

## §3 证据锚点

| 文件 | bytes | sha256 | LF | CR |
|---|---|---|---|---|
| `.tmp\imnoise\p_plain\probe_args_plain.m` | 105 | `34ED67925B6A3F4720FC1E302E1F35F275A20E3616ABEFB6F679294A67911EF8` | 7 | 0 |
| `.tmp\imnoise\p_plain\drv.m` | 319 | `042F94C926E9063B69CAB5D6BC4CB1F0D1D9AE2E648D353E29BF1A99336ECED8` | 10 | 0 |
| `.tmp\imnoise\p_ms\probe_args_ms.m` | 186 | `4CEE9F54F95E1301ABC4B575310562C4A80A97D039BA1CAEA2AED1CCF47FC2DD` | 12 | 0 |
| `.tmp\imnoise\p_ms\drv.m` | 305 | `D98A522AC63CD634E6BC9648AD171606E69E9C12FA13A3DFEF5671276C420C12` | 10 | 0 |
| `.tmp\streams\args_pp.stdout.txt` | 51 | `2268A025723DAEAF95364696FE985476F07F1626F4548C5F6C71C0D76A886BF5` | 3 | 0 |
| `.tmp\streams\args_pp.stderr.txt` | 15 | `EA1D746272893CA89379B18EFE722C49CA04A78A946B5CB20AFA066E5C405C62` | 1 | 0 |
| `.tmp\streams\args_pp.exit.txt` | 2 | `9A271F2A916B0B6EE6CECB2426F0B3206EF074578BE55D9BC94F6F3FE3AB86AA` | 1 | 0 |
| `.tmp\streams\args_pm.stdout.txt` | **0** | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 0 | 0 |
| `.tmp\streams\args_pm.stderr.txt` | 61 | `EB10AC5B21171F87CF76D81BCBCFAB7F58D751938EA91EC17394343049947D41` | 2 | 0 |
| `.tmp\streams\args_pm.exit.txt` | 2 | `4355A46B19D348DC2F57C046F8EF63D4538EBB936000F3C9EE954A27460DD865` | 1 | 0 |

`.exit.txt` 内容分别为 `0\n`（9A271F2A…）与 `1\n`（4355A46B…）⇒ 对照与主探测的 exit 明确不同，不是「都失败」。

## §4 对 D3 的处置（(b) 待用户裁项，代价写清）

> 关闭 D3（`imnoise(A,'salt & pepper',0)` 不得回退 0.05）需要区分「未提供第三参」与「显式给 0」。
> 途径 (a) `arguments` 多输入语法块 —— **已实测不支持**（`unsupported function arguments-block kind`，解析期失败）；
> 途径 (b) `nargin` 判定 —— 与 L7「禁 nargin/varargin」规范冲突。
> **若不为 `imnoise` 开这个口子，D3 只能登记为已知缺口，不得声称修复**；本单其余项（D1/C7/D4/D7/G2）不受影响。

## §5 顺带的机制发现（与 K13/K14 目录扫描同族）

「addpath 目录内存在语法不支持的 `.m` ⇒ 整次运行在执行前失败、stdout 0 B」这条，会让**探测类脚本产生假结论**（表现为「全灭」）。判据：**若所有变体同时失败且 stdout 0 B，先怀疑目录污染，而不是先怀疑每个变体各自不支持**。

---

## §6 前条件 1：改动前树快照

目录：`docs\review\2026-12-09-spfun-fcn-check\raw\`

| 文件 | bytes | sha256 | LF | CR |
|---|---|---|---|---|
| `git_head.txt` | 117 | `B77668FAA2780C348302C45E7E3A14728D74C98FD5CE1DCF55AF404CD4CF816E` | 2 | 0 |
| `git_status_toolbox.txt` | 195 | `63BA87AD4400FDB12CDC15AF1D3E6B1903B96D43E0260FB46C298A4033225E78` | 1 | 0 |
| `toolbox-tree-before-spfun.tsv` | 54,162 | `9520EF92C4837D19933DA09655B5167A4956E05E78C2F91C5F174DCDB2B349F2` | 530 | 0 |
| `TREE-SNAPSHOT-BEFORE.md` | 1,575 | `4A0095F7545DF6733AD167CE5ED69B5DA44566792B076837B920143829BD1D53` | 18 | 0 |

**必须声明的缺口**：本机 **`git` 不可用**（PATH 无 `git.exe`；`C:\Program Files\Git\cmd\git.exe`、`C:\Program Files (x86)\Git\cmd\git.exe`、`C:\Program Files\Git\bin\git.exe`、`%LOCALAPPDATA%\Programs\Git\cmd\git.exe` 均不存在）。
- HEAD **有替代来源**：直接读 `.git\refs\heads\main` ⇒ `64ac33b3f17c0303f08e7453eaf1ce3f78e83131`（`.git\HEAD` = `ref: refs/heads/main`）。
- `git status --porcelain -- toolbox` **属缺失项，不是等价替代**：文件内如实写「未采集」，未用其他命令冒充；旁证仅 `.git\index` 523,701 B / mtime `2026-12-09T05:03:58.6142452+08:00`。
- 树清单覆盖 `toolbox/` 下 **529** 个 `.m` 的 path+bytes+sha256（UTF-8 无 BOM、LF）⇒ 改动后可逐文件判等/判变。

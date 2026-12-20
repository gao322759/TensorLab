# 前条件 1 树快照（spfun 改动前）

采集者：toolbox-lead｜首采 2026-12-09 21:28，**重采 21:35（本文件为此版）**

## 一处自我订正（必须先读）

首版本文件写「**本机 `git` 不可用**」——**这是错的**。准确事实：`git` **不在 PATH 上，但装在本机**：
`C:\Users\admin\AppData\Local\TensorLab\tools\MinGit\cmd\git.exe`（`git version 2.55.0.windows.5`）。
我首采时只查了四个「常见安装路径」（`C:\Program Files\Git\…` 等），全部不存在，就下了「不可用」的结论——**属于把「我没找到」写成「不存在」**。由 Leader 与 platform-eng-lead 两方独立指出该路径后重采。

## 重采结果（真实命令输出）

| 项 | 结果 |
|---|---|
| `git rev-parse HEAD` | `64ac33b3f17c0303f08e7453eaf1ce3f78e83131` |
| 交叉验证（直读 `.git\refs\heads\main`） | `64ac33b3f17c0303f08e7453eaf1ce3f78e83131` ⇒ **MATCH**（无 detached / 无打包引用歧义） |
| `git status --porcelain --untracked-files=all -- toolbox` | **332 行**（即有 332 处未提交状态，含 modified / untracked） |
| `git diff --stat -- toolbox` | **24 行**尾部统计：**23 个文件变化，827 插入(+) / 196 删除(-)** |
| 树清单 | `toolbox-tree-before-spfun.tsv`：`toolbox/` 下 **529** 个 `.m`，逐条 path + bytes + sha256（UTF-8 无 BOM，LF） |

`git diff --stat` 涉及的 23 个文件（改动前既有未提交改动，**不是我做的**）：
`control/c2d.m`、`control/d2c.m`、`control/d2d.m`、`control/isdt.m`、`control/minreal.m`、`control/tf2zp.m`、`image/regionprops.m`、`optim_batch/ga.m`、`optim_batch/particleswarm.m`、`optim_batch/patternsearch.m`、`optim_batch/simulannealbnd.m`、`optim_extra/optimget.m`、`optim_fmincon/fmincon.m`、`optim_lsqlin/lsqlin.m`、`signal/convn.m`、`signal/decimate.m`、`signal/freqs.m`、`signal/kaiserord.m`、`stats/normfit.m`、`stats/ttest.m`、`stats/vartest.m`、`stats/zscore.m`、`stats_extra/mle/mle.m`

⚠ 注意 `status` 的 332 行与 `diff --stat` 的 23 个文件**不是同一口径**：前者含 untracked（未纳入版本控制的新文件），后者只统计**已跟踪文件的改动**。两数不可互相推导。

## 附件三元组

| 文件 | bytes | sha256 | LF | CR |
|---|---|---|---|---|
| `git_head.txt` | 270 | `D163A1EDF6E21F206F88EC74FEE054716B9C59CDD99BAA51929EF96416C14017` | 6 | 0 |
| `git_status_toolbox.txt` | 12,315 | `2A81298AF6E74675175D5304F591D3B98CF61B50CD4D6D2798379E5F590D8551` | 332 | 0 |
| `git_diffstat_toolbox.txt` | 1,282 | `80CC48BFE483048BFEE928B235884923CD832D6F496DA76F318DD1A5558A083C` | 24 | 0 |
| `toolbox-tree-before-spfun.tsv` | 54,162 | `9520EF92C4837D19933DA09655B5167A4956E05E78C2F91C5F174DCDB2B349F2` | 530 | 0 |

## git 侧 stderr（保留，勿丢）

`git status` 输出 4 条 warning（属**既有**属性，不是我引起的）：
`toolbox/optim_batch/ga.m`、`toolbox/optim_batch/particleswarm.m`、`toolbox/optim_batch/simulannealbnd.m`、`toolbox/optim_fmincon/fmincon.m` —— 「CRLF will be replaced by LF the next time Git touches it」。⇒ 这 4 个文件在工作树是 CRLF。

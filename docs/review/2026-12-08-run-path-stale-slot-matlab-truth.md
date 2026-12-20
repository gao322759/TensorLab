# TL-L5-RUN-PATH-STALE-SLOT — MATLAB R2026a 真值（冻结期先行采集）

采集时间：2026-12-08 06:22（构建期间）
MATLAB：`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe`，`-batch "run('<script>')"`
驱动：`run_matlab_run_path_truth_v2.ps1`（一个实例、一个场景一次 `-batch`、串行、每次 cap 300 s，全程单实例）
**本文件不绑我们的 exe**：真值只绑 MATLAB 版本，构建不会让它过期。TL 侧实跑验收必须等新 exe。

---

## 1. 一条必须先说的发现：原复现形态在 MATLAB 里不是"失败场景"

任务书给的最小复现是 `x = 1` ⏎ `y = error('boom')`。**在 MATLAB R2026a 里这个写法不是 abort 场景，而是一个不同的错误**：

```
错误使用 error
输出参数太多。
出错 <script> (第 2 行)
y = error('boom')
```

即 `error(...)` 没有输出参数，`y = error(...)` 触发 `TooManyOutputs`，**`boom` 根本没被抛出**。
所以我把真值分成两族，都采了、都留档：

- **Family A**（`y = error(...)`，赋值到 error 输出）：MATLAB 报"输出参数太多" ⇒ **不是合法 abort 场景，不能当期望值来源**。留档仅为诚实记录，并暴露一个独立差异：TL 在同样写法下报 `Error (line 2): boom`（TL 容忍了"把 error 赋给变量"），与 MATLAB 语义不一致 —— 这是 **C 类错误语义差异，登记不修**，不得混进本单判据。
- **Family B**（裸 `error(...)` 语句，MATLAB 合法的中止方式）：**本单期望值的唯一来源**。

（采集脚本早期版本用 `Start-Process -PassThru` 取 ExitCode 返回空字符串，导致第一份 TSV 的 `exit` 列全空；已改用 `System.Diagnostics.Process.ExitCode` 重采，v2 的 exit 是真实值。这个坑写进 §5。）

---

## 2. Family B 真值（本单判据来源）

| 场景 | 脚本 | exit | MATLAB stdout（原文，`||` 分行） | MATLAB stderr 首两行 |
|---|---|---|---|---|
| t1 单赋值后失败 | `x = 1` ⏎ `error('boom')` | **1** | `x =` \|\| `     1` | `错误使用 t1_assign_then_bare_error (第 2 行)` \|\| `boom` |
| t2 多赋值一成功后失败 | `x = 1+2` ⏎ `[a,b] = deal(1,2)` ⏎ `error('boom2')` | **1** | `x =` \|\| `     3` \|\| `a =` \|\| `     1` \|\| `b =` \|\| `     2` | `错误使用 t2_… (第 3 行)` \|\| `boom2` |
| t3 成功语句带分号后失败 | `x = 1;` ⏎ `error('boom3')` | **1** | **（空，0 行）** | `错误使用 t3_… (第 2 行)` \|\| `boom3` |
| s4 全成功回归 | `x = 1` ⏎ `y = 1+2` ⏎ `[a,b] = deal(1,2)` | **0** | `x =` \|\| `     1` \|\| `y =` \|\| `     3` \|\| `a =` \|\| `     1` \|\| `b =` \|\| `     2` | （空） |

三条覆盖项达成：`x = 1`（t1/s4）、`x = 1+2`（t2/s4）、`[a,b] = deal(1,2)`（t2/s4）各至少一次。
额外事实（照实记，不硬塞进四类）：
- `[a,b] = deal(1,2)` 在脚本里产生 **两个独立回显块**（`a = 1`、`b = 2`），**不产生 `ans`**。
- 失败语句本身**没有**回显（MATLAB 既不打印 `y =` 也不打印占位值）。
- 分号抑制在失败路径依然有效（t3 stdout 为空）。

---

## 3. 判据草案（等新 exe 后才能定稿为"实测 vs 真值"对照）

本单**只判"值"**，不判显示形态：

1. **t1**：stdout 必须体现 `x` 的值为 `1`（`x = 1` 或块式 `x =` + `     1` 均可，形态差异归 `TL-DISPLAY-ANS-BLOCK`）；**出现 `x = 0` 即判失败**。
2. **t2**：`x`=`3`、`a`=`1`、`b`=`2` 三个回显值全部正确；任一为 `0` 即失败。
3. **t3**：stdout 必须为空（不得因为"补点东西"而冒出 `x = 0`）。
4. **s4**：与改前逐字一致（回归，值不得被改动），exit=0。
5. exit code 对齐：t1/t2/t3 = 1，s4 = 0。

**明令禁止的"绿色"手段**（与本单验收第 1 条冲突的都不算通过）：
- 用"失败时不打回显"达成绿色 —— 那是把值错降级成信息缺失，属反作弊红线。
- 用块式/行内形态差异去解释或抵消"值为 0"这个事实。
- 把 Family A（`y = error(...)`）的产出当本单期望值 —— 那一族在 MATLAB 侧根本没抛 `boom`。

---

## 4. 与 `TL-DISPLAY-ANS-BLOCK` 的边界（防止互相抵赖）

MATLAB 侧回显是**块式**（`x =` 换行 + 右对齐值），TL 侧是**行内**（`x = 1`）。这条形态差异**不在本单范围**，已由 `TL-DISPLAY-ANS-BLOCK` 单独取证。
本单只认：**值**。所以两单可以同时存在，但**不许拿对方当挡箭牌**：
- 本单不能说"值对了但形态不同所以算过" —— 值对了就过，形态另算；
- 显示单不能说"值错是因为形态" —— 值是值、形态是形态。

---

## 5. 取证清单（`docs\review\2026-12-08-run-path-stale-precheck\`）

| 文件 | 内容 |
|---|---|
| `s1_assign_then_fail.m` / `s2_…` / `s3_…` / `s4_all_success.m` | Family A（`y = error(...)`）+ 全成功回归 |
| `t1_assign_then_bare_error.m` / `t2_…` / `t3_…` | Family B（裸 `error(...)`）—— 判据来源 |
| `*.out.txt` / `*.err.txt` | 每场景 stdout / stderr 原文（UTF-8，各 7 个） |
| `matlab_run_path_truth.tsv` | v2 汇总：`case / family / group / exit / elapsed_s / stdout_lines / stdout_joined / stderr_joined`，头 5 行 `#meta` |
| `run_matlab_run_path_truth.ps1` | v1（`Start-Process -PassThru`，exit 列全空 —— 已作废，留档示错） |
| `run_matlab_run_path_truth_v2.ps1` | v2（`System.Diagnostics.Process` + `ReadToEndAsync` + cap 300 s，exit 真实） |

耗时：7 次 `-batch` 串行，每次 7.3–8.1 s，合计约 53 s（单实例，未与编译抢核）。

**脚本写法坑登记**：
1. `Start-Process -PassThru` 之后取 `.ExitCode` 在本机返回**空字符串**（不是 0，是空）⇒ 必须用 `System.Diagnostics.Process` 直驱。
2. 顺序 `ReadToEnd()` 读 stdout 再读 stderr 会**管道死锁**（早前把 MATLAB 挂死 15 min 被迫 kill）⇒ 用 `ReadToEndAsync()` 再 `WaitForExit()`。

---

## 6. 状态

- 冻结期允许项（Leader 06:20 裁决③）：**已采集完成**，新增文件仅本目录，**未修改任何既有文件**。
- TL 侧实跑（bind 新 exe sha256 + 4 组对照 + `variable_array` 同步时机的调用方清单）**未开始**，等合并构建出 exe。
- 本单**未改一行源码**。

# P0-A 门禁原始输出（gates.ps1 自动生成）

> 由 `tools/gates.ps1` **追加**写入。请**整份回传**给团队，不要删改。
> ⚠ 追加模式：本文件保留历次运行的全部输出，**底部为最新一次**；
>   每段以 `## 本次运行：<RUN_ID>（时间 / HEAD / stage）` 分隔，**不是多份不同结果**。
> 机器：Unix 6.18.5.0；时间：2026-12-21 10:59:21 UTC


------------------------------------------------------------
## 本次运行：20261221T105921Z-10999（2026-12-21 10:59:21 UTC）
- 阶段参数：-Stage all；-Jobs 1；-TestJobs 0；test 有效并发=1；-ExcludeDesktop False；-NoMatlab True
- 仓库 HEAD：466f6be；未提交改动数：8


## stage: preflight（环境与版本）

| 项 | 值 |
|---|---|
| 系统 | Unix 6.18.5.0 |
| PowerShell | 7.4.6 |
| 运行 ID | 20261221T105921Z-10999 |
| git HEAD | 466f6be |
| 未提交改动数 | 8 |
| 环境补救 | 无 |
| git 路径 | `/usr/bin/git` |
| cargo 路径 | `/home/trae/.cargo/bin/cargo` |
| rustc 路径 | `/home/trae/.cargo/bin/rustc` |
| node 路径 | `/usr/local/bin/node` |
| cargo | cargo 1.99.0 (5f94df478 2026-08-27) |
| rustc | rustc 1.99.0 (b940084d7 2026-09-28) |
| node | v22.23.4 |


## 自检：合成判定（`-SelfTest`，不执行任何 stage）

- 注入判定：blocked
- 目的：证明**任何不在已知集合（PASS/FAIL/SKIP/INCONCLUSIVE/INFO）内的判定值，一律并入未定桶 => 整体 INCONCLUSIVE（rc=3）**。
- 历史背景：`BLOCKED` 是 2026-12-03 那轮 `tools/gates.sh` 产出的判定值，旧退出逻辑只匹配 `*|FAIL|*`，于是 5 个 BLOCKED 仍 rc=0。


## 汇总表

| stage | 判定 | 耗时 | 退出码 |
|---|---|---|---|
| selftest-blocked | BLOCKED | — | — |

### 结论计数（**SKIP 是一等列，不是脚注**）

| 结论 | PASS | FAIL | SKIP | INCONCLUSIVE | INFO | 整体退出码 |
|---|---:|---:|---:|---:|---:|---:|
| **INCONCLUSIVE** | 0 | 0 | 1 | 0 | 0 | 3 |

> **未定判定（不在 PASS/FAIL/SKIP/INCONCLUSIVE/INFO 内，已按未定计）**：selftest-blocked=BLOCKED
> 这一行存在的意义：历史的 `BLOCKED` 就是从这里溜过去、被算成"非失败"的。新增任何判定值时，必须同时更新本段归类。

> **GATE-SELFCHECK-FAIL**: selftest-blocked: 未知判定值 'BLOCKED'
> 判定→rc 越界（或判定值未知）⇒ **门禁自身故障** ⇒ 强制 INCONCLUSIVE(rc=3)。**以上计数表未反映这次强制降级，以本行为准。**
> 处置：修 `tools/gates.ps1` 的判定/rc 映射；**不得**为了跑绿而放宽或删除本自检（那就是改尺子）。

> [STOP] **本次整体结论 = INCONCLUSIVE，不是通过**：SKIP **1** 个、INCONCLUSIVE **0** 个。
> 「0 FAIL / n SKIP」**不等于绿** —— 未执行的检查不能算通过，也不能算失败，只能是未定。
> 要拿到 PASS，必须让这些 stage 真正跑起来（补前置件），或由人显式裁掉并留痕。



> 判定口径：PASS = 退出码 0；FAIL = 退出码非 0（原文见上）；**SKIP = 前置缺件未执行 => 整体降级为 INCONCLUSIVE（rc=3）**。
> 本表的「退出码」列是**规范判定码**（PASS=>0 / FAIL=>1 / INC=>3 / SKIP·INFO=>—）；
> 原生工具退出码（如 `cargo test` 的 101）单列在各 stage 正文的「原生工具退出码（表示层）」与该行 stdout 的 `toolRc=`，**不参与判定**。
> 即：**SKIP 一律不得等同于通过**；`0 FAIL` 只有在 `0 SKIP` 时才等于通过。
> 生成时间：2026-12-21 10:59:23 UTC；运行 ID：20261221T105921Z-10999；仓库 HEAD：466f6be
> 未提交改动数：8（本文件为追加模式，以上为本次运行）


------------------------------------------------------------
## 本次运行：20261221T110139Z-12362（2026-12-21 11:01:39 UTC）
- 阶段参数：-Stage all；-Jobs 1；-TestJobs 0；test 有效并发=1；-ExcludeDesktop False；-NoMatlab True
- 仓库 HEAD：466f6be；未提交改动数：10


## stage: preflight（环境与版本）

| 项 | 值 |
|---|---|
| 系统 | Unix 6.18.5.0 |
| PowerShell | 7.4.6 |
| 运行 ID | 20261221T110139Z-12362 |
| git HEAD | 466f6be |
| 未提交改动数 | 10 |
| 环境补救 | 无 |
| git 路径 | `/usr/bin/git` |
| cargo 路径 | `/home/trae/.cargo/bin/cargo` |
| rustc 路径 | `/home/trae/.cargo/bin/rustc` |
| node 路径 | `/usr/local/bin/node` |
| cargo | cargo 1.99.0 (5f94df478 2026-08-27) |
| rustc | rustc 1.99.0 (b940084d7 2026-09-28) |
| node | v22.23.4 |


## 自检：合成判定（`-SelfTest`，不执行任何 stage）

- 注入判定：blocked
- 目的：证明**任何不在已知集合（PASS/FAIL/SKIP/INCONCLUSIVE/INFO）内的判定值，一律并入未定桶 => 整体 INCONCLUSIVE（rc=3）**。
- 历史背景：`BLOCKED` 是 2026-12-03 那轮 `tools/gates.sh` 产出的判定值，旧退出逻辑只匹配 `*|FAIL|*`，于是 5 个 BLOCKED 仍 rc=0。


## 汇总表

| stage | 判定 | 耗时 | 退出码 |
|---|---|---|---|
| selftest-blocked | BLOCKED | — | — |

### 结论计数（**SKIP 是一等列，不是脚注**）

| 结论 | PASS | FAIL | SKIP | INCONCLUSIVE | INFO | 整体退出码 |
|---|---:|---:|---:|---:|---:|---:|
| **INCONCLUSIVE** | 0 | 0 | 1 | 0 | 0 | 3 |

> **未定判定（不在 PASS/FAIL/SKIP/INCONCLUSIVE/INFO 内，已按未定计）**：selftest-blocked=BLOCKED
> 这一行存在的意义：历史的 `BLOCKED` 就是从这里溜过去、被算成"非失败"的。新增任何判定值时，必须同时更新本段归类。

> **GATE-SELFCHECK-FAIL**: selftest-blocked: 未知判定值 'BLOCKED'
> 判定→rc 越界（或判定值未知）⇒ **门禁自身故障** ⇒ 强制 INCONCLUSIVE(rc=3)。**以上计数表未反映这次强制降级，以本行为准。**
> 处置：修 `tools/gates.ps1` 的判定/rc 映射；**不得**为了跑绿而放宽或删除本自检（那就是改尺子）。

> [STOP] **本次整体结论 = INCONCLUSIVE，不是通过**：SKIP **1** 个、INCONCLUSIVE **0** 个。
> 「0 FAIL / n SKIP」**不等于绿** —— 未执行的检查不能算通过，也不能算失败，只能是未定。
> 要拿到 PASS，必须让这些 stage 真正跑起来（补前置件），或由人显式裁掉并留痕。



> 判定口径：PASS = 退出码 0；FAIL = 退出码非 0（原文见上）；**SKIP = 前置缺件未执行 => 整体降级为 INCONCLUSIVE（rc=3）**。
> 本表的「退出码」列是**规范判定码**（PASS=>0 / FAIL=>1 / INC=>3 / SKIP·INFO=>—）；
> 原生工具退出码（如 `cargo test` 的 101）单列在各 stage 正文的「原生工具退出码（表示层）」与该行 stdout 的 `toolRc=`，**不参与判定**。
> 即：**SKIP 一律不得等同于通过**；`0 FAIL` 只有在 `0 SKIP` 时才等于通过。
> 生成时间：2026-12-21 11:01:40 UTC；运行 ID：20261221T110139Z-12362；仓库 HEAD：466f6be
> 未提交改动数：10（本文件为追加模式，以上为本次运行）


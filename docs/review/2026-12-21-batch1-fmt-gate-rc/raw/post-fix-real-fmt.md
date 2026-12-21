# P0-A 门禁原始输出（gates.ps1 自动生成）

> 由 `tools/gates.ps1` **追加**写入。请**整份回传**给团队，不要删改。
> ⚠ 追加模式：本文件保留历次运行的全部输出，**底部为最新一次**；
>   每段以 `## 本次运行：<RUN_ID>（时间 / HEAD / stage）` 分隔，**不是多份不同结果**。
> 机器：Unix 6.18.5.0；时间：2026-12-21 10:59:33 UTC


------------------------------------------------------------
## 本次运行：20261221T105933Z-11211（2026-12-21 10:59:33 UTC）
- 阶段参数：-Stage fmt；-Jobs 1；-TestJobs 0；test 有效并发=1；-ExcludeDesktop False；-NoMatlab True
- 仓库 HEAD：466f6be；未提交改动数：8


## stage: preflight（环境与版本）

| 项 | 值 |
|---|---|
| 系统 | Unix 6.18.5.0 |
| PowerShell | 7.4.6 |
| 运行 ID | 20261221T105933Z-11211 |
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

------------------------------------------------------------
## stage: fmt

```text
PS> cargo fmt --all -- --check
```

- 判定退出码（规范层）：**0** → **PASS**
- 原生工具退出码（表示层）：**0**
- 耗时：1s
- 尾部 40 行输出：

```text
（无输出）
```


## 汇总表

| stage | 判定 | 耗时 | 退出码 |
|---|---|---|---|
| fmt | PASS | 1s | 0 |

### 结论计数（**SKIP 是一等列，不是脚注**）

| 结论 | PASS | FAIL | SKIP | INCONCLUSIVE | INFO | 整体退出码 |
|---|---:|---:|---:|---:|---:|---:|
| **PASS** | 1 | 0 | 0 | 0 | 0 | 0 |



> 判定口径：PASS = 退出码 0；FAIL = 退出码非 0（原文见上）；**SKIP = 前置缺件未执行 => 整体降级为 INCONCLUSIVE（rc=3）**。
> 本表的「退出码」列是**规范判定码**（PASS=>0 / FAIL=>1 / INC=>3 / SKIP·INFO=>—）；
> 原生工具退出码（如 `cargo test` 的 101）单列在各 stage 正文的「原生工具退出码（表示层）」与该行 stdout 的 `toolRc=`，**不参与判定**。
> 即：**SKIP 一律不得等同于通过**；`0 FAIL` 只有在 `0 SKIP` 时才等于通过。
> 生成时间：2026-12-21 10:59:35 UTC；运行 ID：20261221T105933Z-11211；仓库 HEAD：466f6be
> 未提交改动数：8（本文件为追加模式，以上为本次运行）


------------------------------------------------------------
## 本次运行：20261221T110147Z-12567（2026-12-21 11:01:47 UTC）
- 阶段参数：-Stage fmt；-Jobs 1；-TestJobs 0；test 有效并发=1；-ExcludeDesktop False；-NoMatlab True
- 仓库 HEAD：466f6be；未提交改动数：10


## stage: preflight（环境与版本）

| 项 | 值 |
|---|---|
| 系统 | Unix 6.18.5.0 |
| PowerShell | 7.4.6 |
| 运行 ID | 20261221T110147Z-12567 |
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

------------------------------------------------------------
## stage: fmt

```text
PS> cargo fmt --all -- --check
```

- 判定退出码（规范层）：**0** → **PASS**
- 原生工具退出码（表示层）：**0**
- 耗时：1s
- 尾部 40 行输出：

```text
（无输出）
```


## 汇总表

| stage | 判定 | 耗时 | 退出码 |
|---|---|---|---|
| fmt | PASS | 1s | 0 |

### 结论计数（**SKIP 是一等列，不是脚注**）

| 结论 | PASS | FAIL | SKIP | INCONCLUSIVE | INFO | 整体退出码 |
|---|---:|---:|---:|---:|---:|---:|
| **PASS** | 1 | 0 | 0 | 0 | 0 | 0 |



> 判定口径：PASS = 退出码 0；FAIL = 退出码非 0（原文见上）；**SKIP = 前置缺件未执行 => 整体降级为 INCONCLUSIVE（rc=3）**。
> 本表的「退出码」列是**规范判定码**（PASS=>0 / FAIL=>1 / INC=>3 / SKIP·INFO=>—）；
> 原生工具退出码（如 `cargo test` 的 101）单列在各 stage 正文的「原生工具退出码（表示层）」与该行 stdout 的 `toolRc=`，**不参与判定**。
> 即：**SKIP 一律不得等同于通过**；`0 FAIL` 只有在 `0 SKIP` 时才等于通过。
> 生成时间：2026-12-21 11:01:49 UTC；运行 ID：20261221T110147Z-12567；仓库 HEAD：466f6be
> 未提交改动数：10（本文件为追加模式，以上为本次运行）


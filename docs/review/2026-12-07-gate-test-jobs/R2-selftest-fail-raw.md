# P0-A 门禁原始输出（gates.ps1 自动生成）

> 由 `tools/gates.ps1` **追加**写入。请**整份回传**给团队，不要删改。
> ⚠ 追加模式：本文件保留历次运行的全部输出，**底部为最新一次**；
>   每段以 `## 本次运行：<RUN_ID>（时间 / HEAD / stage）` 分隔，**不是多份不同结果**。
> 机器：Microsoft Windows NT 10.0.19045.0；时间：2026-12-07 07:47:47 UTC


------------------------------------------------------------
## 本次运行：20261207T074747Z-13092（2026-12-07 07:47:47 UTC）
- 阶段参数：-Stage all；-Jobs 1；-TestJobs 0；test 有效并发=1；-ExcludeDesktop False；-NoMatlab True
- 仓库 HEAD：64ac33b；未提交改动数：406


## stage: preflight（环境与版本）

| 项 | 值 |
|---|---|
| 系统 | Microsoft Windows NT 10.0.19045.0 |
| PowerShell | 5.1.19041.6456 |
| 运行 ID | 20261207T074747Z-13092 |
| git HEAD | 64ac33b |
| 未提交改动数 | 406 |
| 环境补救 | git => D:\Program Files\Git\cmd\git.exe；cargo => C:\Users\admin\.cargo\bin\cargo.exe |
| git 路径 | `D:\Program Files\Git\cmd\git.exe` |
| cargo 路径 | `C:\Users\admin\.cargo\bin\cargo.exe` |
| rustc 路径 | `C:\Users\admin\.cargo\bin\rustc.exe` |
| node 路径 | **未找到** |
| cargo | cargo 1.99.0 (5f94df478 2026-08-27) |
| rustc | rustc 1.99.0 (b940084d7 2026-09-28) |
| node | 未找到 |


## 自检：合成判定（`-SelfTest`，不执行任何 stage）

- 注入判定：fail
- 目的：证明**任何不在已知集合（PASS/FAIL/SKIP/INCONCLUSIVE/INFO）内的判定值，一律并入未定桶 => 整体 INCONCLUSIVE（rc=3）**。
- 历史背景：`BLOCKED` 是 2026-12-03 那轮 `tools/gates.sh` 产出的判定值，旧退出逻辑只匹配 `*|FAIL|*`，于是 5 个 BLOCKED 仍 rc=0。


## 汇总表

| stage | 判定 | 耗时 | 退出码 |
|---|---|---|---|
| selftest-fail | FAIL | — | 1 |

### 结论计数（**SKIP 是一等列，不是脚注**）

| 结论 | PASS | FAIL | SKIP | INCONCLUSIVE | INFO | 整体退出码 |
|---|---:|---:|---:|---:|---:|---:|
| **FAIL** | 0 | 1 | 0 | 0 | 0 | 1 |



> 判定口径：PASS = 退出码 0；FAIL = 退出码非 0（原文见上）；**SKIP = 前置缺件未执行 => 整体降级为 INCONCLUSIVE（rc=3）**。
> 即：**SKIP 一律不得等同于通过**；`0 FAIL` 只有在 `0 SKIP` 时才等于通过。
> 生成时间：2026-12-07 07:47:49 UTC；运行 ID：20261207T074747Z-13092；仓库 HEAD：64ac33b
> 未提交改动数：406（本文件为追加模式，以上为本次运行）


# P0-A 门禁原始输出（gates.ps1 自动生成）

> 由 `tools/gates.ps1` **追加**写入。请**整份回传**给团队，不要删改。
> ⚠ 追加模式：本文件保留历次运行的全部输出，**底部为最新一次**；
>   每段以 `## 本次运行：<RUN_ID>（时间 / HEAD / stage）` 分隔，**不是多份不同结果**。
> 机器：Microsoft Windows NT 10.0.19045.0；时间：2026-12-07 07:47:01 UTC


------------------------------------------------------------
## 本次运行：20261207T074701Z-15752（2026-12-07 07:47:01 UTC）
- 阶段参数：-Stage test；-Jobs 2；-TestJobs 4；test 有效并发=4；-ExcludeDesktop False；-NoMatlab True
- 仓库 HEAD：n/a（无 git 且无 .git/HEAD）；未提交改动数：n/a


## stage: preflight（环境与版本）

| 项 | 值 |
|---|---|
| 系统 | Microsoft Windows NT 10.0.19045.0 |
| PowerShell | 5.1.19041.6456 |
| 运行 ID | 20261207T074701Z-15752 |
| git HEAD | n/a（无 git 且无 .git/HEAD） |
| 未提交改动数 | n/a |
| 环境补救 | 已显式 -NoToolFallback：兜底探测关闭（负对照模式） |
| git 路径 | **未找到** |
| cargo 路径 | `F:\软件开发\TensorLab\.tmp\testjobs\shim\cargo.cmd` |
| rustc 路径 | **未找到** |
| node 路径 | **未找到** |
| cargo | [SHIM-CARGO] args: -V |
| rustc | 未找到 |
| node | 未找到 |

------------------------------------------------------------
## stage: test

```text
PS> cargo test --workspace -j 4
```
> note: JOBS=4（**显式并行 4**：多个 test bin 会并行链接，单份 PDB 1.1–1.27 GB，16 GB 机器极易被打穿；2026-12-07 15:00–15:2x 实测 5 bin 并行链接时内存剩余 ~400 MB、长时间无产物更新 ⇒ 若本 stage 出现 INC/超时，先降到 1 再判结论）；⚠ 参数冲突：-Jobs=2 与 -TestJobs=4 同时给出，按 -TestJobs=4 执行

- 退出码：**0** → **PASS**
- 耗时：0s
- 尾部 40 行输出：

```text
[SHIM-CARGO] args: test --workspace -j 4
```


## 汇总表

| stage | 判定 | 耗时 | 退出码 |
|---|---|---|---|
| test | PASS | 0s | 0 |

### 结论计数（**SKIP 是一等列，不是脚注**）

| 结论 | PASS | FAIL | SKIP | INCONCLUSIVE | INFO | 整体退出码 |
|---|---:|---:|---:|---:|---:|---:|
| **PASS** | 1 | 0 | 0 | 0 | 0 | 0 |



> 判定口径：PASS = 退出码 0；FAIL = 退出码非 0（原文见上）；**SKIP = 前置缺件未执行 => 整体降级为 INCONCLUSIVE（rc=3）**。
> 即：**SKIP 一律不得等同于通过**；`0 FAIL` 只有在 `0 SKIP` 时才等于通过。
> 生成时间：2026-12-07 07:47:03 UTC；运行 ID：20261207T074701Z-15752；仓库 HEAD：n/a（无 git 且无 .git/HEAD）
> 未提交改动数：n/a（本文件为追加模式，以上为本次运行）


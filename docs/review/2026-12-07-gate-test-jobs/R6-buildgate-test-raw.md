# P0-A 门禁原始输出（gates.ps1 自动生成）

> 由 `tools/gates.ps1` **追加**写入。请**整份回传**给团队，不要删改。
> ⚠ 追加模式：本文件保留历次运行的全部输出，**底部为最新一次**；
>   每段以 `## 本次运行：<RUN_ID>（时间 / HEAD / stage）` 分隔，**不是多份不同结果**。
> 机器：Microsoft Windows NT 10.0.19045.0；时间：2026-12-07 07:50:55 UTC


------------------------------------------------------------
## 本次运行：20261207T075055Z-13412（2026-12-07 07:50:56 UTC）
- 阶段参数：-Stage test；-Jobs 1；-TestJobs 0；test 有效并发=1；-ExcludeDesktop False；-NoMatlab True
- 仓库 HEAD：64ac33b；未提交改动数：406


## stage: preflight（环境与版本）

| 项 | 值 |
|---|---|
| 系统 | Microsoft Windows NT 10.0.19045.0 |
| PowerShell | 5.1.19041.6456 |
| 运行 ID | 20261207T075055Z-13412 |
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

------------------------------------------------------------
## stage: test

- 判定：**FAIL（构建闸拒绝执行，rc=4）**
- 原因：环境变量 `TL_NO_BUILD=1`（本轮明确禁止构建）；target 锁被占用：`F:\软件开发\TensorLab\target\debug\.cargo-lock`（有别的 cargo 正在构建，禁止并发抢锁）
- 被拒 stage：**test**
- target 目录（绝对路径）：`F:\软件开发\TensorLab\target`
- 锁文件探测：`F:\软件开发\TensorLab\target\debug\.cargo-lock` / `F:\软件开发\TensorLab\target\.cargo-lock`
- 探测时刻（本机 +08:00）：2026-12-07 15:52:57；UTC：2026-12-07 07:52:57 UTC
- TL_NO_BUILD 当前值：`1`
- 锁判定方式：对 `.cargo-lock` 做 `[IO.File]::Open(..., 'ReadWrite', 'None')` 尝试独占打开，
  打开失败 ⇒ 判定被占用。**文件存在 ≠ 被占用**（cargo 的空锁文件会留在磁盘上）。
- 说明：本 stage 会触发 `cargo build`/`cargo test`。**被拒 ≠ 通过、也 ≠ SKIP**；
  它是一次明确的失败，必须由人解除占用（或去掉 `TL_NO_BUILD`）后重跑。
- 参考：2026-12-07 12:32 的事故就是"compare 无条件先 `cargo build -p tl-cli`"，与 app-ide 抢锁。


## 汇总表

| stage | 判定 | 耗时 | 退出码 |
|---|---|---|---|
| test | FAIL | — | 4 |

### 结论计数（**SKIP 是一等列，不是脚注**）

| 结论 | PASS | FAIL | SKIP | INCONCLUSIVE | INFO | 整体退出码 |
|---|---:|---:|---:|---:|---:|---:|
| **FAIL** | 0 | 1 | 0 | 0 | 0 | 1 |


> **BUILD-GATE-BLOCKED**: test —— 该 stage 被**构建闸拒绝**（行内 rc=4）。
> rc=4 **仅作行内标记，不体现在进程退出码**（有 FAIL 时整体退出码恒为 1）；CI 若需"只对构建闸告警、不因普通 FAIL 阻塞"，按本行判别。

> 判定口径：PASS = 退出码 0；FAIL = 退出码非 0（原文见上）；**SKIP = 前置缺件未执行 => 整体降级为 INCONCLUSIVE（rc=3）**。
> 即：**SKIP 一律不得等同于通过**；`0 FAIL` 只有在 `0 SKIP` 时才等于通过。
> 生成时间：2026-12-07 07:52:58 UTC；运行 ID：20261207T075055Z-13412；仓库 HEAD：64ac33b
> 未提交改动数：406（本文件为追加模式，以上为本次运行）


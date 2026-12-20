# P0-A 门禁原始输出（gates.ps1 自动生成）

> 由 `tools/gates.ps1` **追加**写入。请**整份回传**给团队，不要删改。
> ⚠ 追加模式：本文件保留历次运行的全部输出，**底部为最新一次**；
>   每段以 `## 本次运行：<RUN_ID>（时间 / HEAD / stage）` 分隔，**不是多份不同结果**。
> 机器：Microsoft Windows NT 10.0.19045.0；时间：2026-12-07 07:53:34 UTC


------------------------------------------------------------
## 本次运行：20261207T075334Z-13032（2026-12-07 07:53:34 UTC）
- 阶段参数：-Stage asserts；-Jobs 1；-TestJobs 0；test 有效并发=1；-ExcludeDesktop False；-NoMatlab True
- 仓库 HEAD：64ac33b；未提交改动数：406


------------------------------------------------------------
## 本次运行：20261207T081915Z-11372（2026-12-07 08:19:15 UTC）
- 阶段参数：-Stage asserts；-Jobs 1；-TestJobs 0；test 有效并发=1；-ExcludeDesktop False；-NoMatlab True
- 仓库 HEAD：64ac33b；未提交改动数：406


## stage: preflight（环境与版本）

| 项 | 值 |
|---|---|
| 系统 | Microsoft Windows NT 10.0.19045.0 |
| PowerShell | 5.1.19041.6456 |
| 运行 ID | 20261207T081915Z-11372 |
| git HEAD | 64ac33b |
| 未提交改动数 | 406 |
| 环境补救 | git => D:\Program Files\Git\cmd\git.exe；cargo => C:\Users\admin\.cargo\bin\cargo.exe |
| git 路径 | `D:\Program Files\Git\cmd\git.exe` |
| cargo 路径 | `C:\Users\admin\.cargo\bin\cargo.exe` |
| rustc 路径 | `C:\Users\admin\.cargo\bin\rustc.exe` |
| node 路径 | `D:\Program Files\nodejs\node.exe` |
| cargo | cargo 1.99.0 (5f94df478 2026-08-27) |
| rustc | rustc 1.99.0 (b940084d7 2026-09-28) |
| node | v24.14.1 |

------------------------------------------------------------
## stage: asserts

- 判定：**FAIL（检查未执行，不是通过）**
- 原因：**未指定二进制（`-Exe`）或路径不存在**。按约定**不得回落到任何默认 exe** ——
  默认 exe 可能处于修复前/修复后不同状态，回落到它等于让门禁说谎。
- 传入值：`''`；解析后：`''`

```text
PS> powershell -ExecutionPolicy Bypass -File tools/gates.ps1 -Stage asserts -Exe <path-to-tensorlab.exe>
```


## 汇总表

| stage | 判定 | 耗时 | 退出码 |
|---|---|---|---|
| asserts | FAIL | — | 2 |

### 结论计数（**SKIP 是一等列，不是脚注**）

| 结论 | PASS | FAIL | SKIP | INCONCLUSIVE | INFO | 整体退出码 |
|---|---:|---:|---:|---:|---:|---:|
| **FAIL** | 0 | 1 | 0 | 0 | 0 | 1 |


> **EXE-REQUIRED**: asserts —— 该 stage **未传 -Exe**（行内 rc=2，按口径不回落默认 exe）。
> rc=2 **仅作行内标记，不体现在进程退出码**（同上，整体恒为 1）。

> 判定口径：PASS = 退出码 0；FAIL = 退出码非 0（原文见上）；**SKIP = 前置缺件未执行 => 整体降级为 INCONCLUSIVE（rc=3）**。
> 即：**SKIP 一律不得等同于通过**；`0 FAIL` 只有在 `0 SKIP` 时才等于通过。
> 生成时间：2026-12-07 08:19:17 UTC；运行 ID：20261207T081915Z-11372；仓库 HEAD：64ac33b
> 未提交改动数：406（本文件为追加模式，以上为本次运行）


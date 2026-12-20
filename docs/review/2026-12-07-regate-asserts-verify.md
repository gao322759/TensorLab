# P0-A 门禁原始输出（gates.ps1 自动生成）

> 由 `tools/gates.ps1` **追加**写入。请**整份回传**给团队，不要删改。
> ⚠ 追加模式：本文件保留历次运行的全部输出，**底部为最新一次**；
>   每段以 `## 本次运行：<RUN_ID>（时间 / HEAD / stage）` 分隔，**不是多份不同结果**。
> 机器：Microsoft Windows NT 10.0.19045.0；时间：2026-12-07 04:24:41 UTC


------------------------------------------------------------
## 本次运行：20261207T042441Z-15064（2026-12-07 04:24:41 UTC）
- 阶段参数：-Stage asserts；-Jobs 2；-ExcludeDesktop False；-NoMatlab True
- 仓库 HEAD：64ac33b；未提交改动数：396


## stage: preflight（环境与版本）

| 项 | 值 |
|---|---|
| 系统 | Microsoft Windows NT 10.0.19045.0 |
| PowerShell | 5.1.19041.6456 |
| 运行 ID | 20261207T042441Z-15064 |
| git HEAD | 64ac33b |
| 未提交改动数 | 396 |
| 环境补救 | git => D:\Program Files\Git\cmd\git.exe；cargo => C:\Users\admin\.cargo\bin\cargo.exe |
| cargo | cargo 1.99.0 (5f94df478 2026-08-27) |
| rustc | rustc 1.99.0 (b940084d7 2026-09-28) |
| node | v22.13.0 |

------------------------------------------------------------
## stage: asserts

- 判定：**FAIL**
- 原因：**断言恢复过早**：`k2_scalar_colon.rs` 仍是 `real(v)`/`imag(v)` 绕开形态，但当前二进制上 `fprintf('%d',1+2i)` **仍然报错**（PRINTF-G 语义未生效）=> 此时把断言改回原形态会掩盖缺陷

| 项 | 值 |
|---|---|
| 二进制 | `F:\软件开发\TensorLab\target\artifacts\tensorlab-k44-e274fd2d-20261207-112909.exe` |
| SHA-256 | `E274FD2D280F46E29DA3DE479EA747945B21A3DD56C3CC4B919DB8391EF54C12` |
| 字节 | 181098496 |
| mtime | 2026-12-07 03:29:09 UTC |
| 断言文件 | `crates/tl-kernel/tests/k2_scalar_colon.rs`（存在：True） |
| `real(v)` 行号 | 111, 191 |
| `imag(v)` 行号 | 111, 191 |
| 探针脚本 | `fprintf('%d',1+2i);` |
| 探针退出码 | 1 |
| 探针输出（前 300 字） | `tensorlab-k44-e274fd2d-20261207-112909.exe : Error (line 1): fprintf: expected numeric argument, got Complex(1.0, 2.0)  所在位置 F:\软件开发\TensorLab\tools\gates.ps1:449 字符: 18  +     $probeOut = (& $exePath run $probe 2>&1 | Out-String)  +                  ~~~~~~~~~~~~~~~~~~~~~~~~~~      + CategoryInfo   …` |

> 判据按**行为**判、不按任务状态判：任务状态会滞后，按状态判会误报。

> **交叉验证声明（必读）**：本次判定基于 `exe SHA=E274FD2D280F46E29DA3DE479EA747945B21A3DD56C3CC4B919DB8391EF54C12`（mtime 2026-12-07 03:29:09 UTC）。
> 本门禁**只观测该 exe 的实际行为**，与该 exe **是否包含 `TL-FIX-PRINTF-G`（`%g`/`%d` 复数）修复未做任何交叉验证**。
> **同样未知：该 exe 是否包含 P7（runtime `run.rs`）与 L8（app-ide）改动** —— 当前构建是多阶段改动的**超集**，每项都不确定，
> **不能**把这颗 exe 的结果读成"某个单一修复（如 K44）单独生效后的结果"。
> => **不要把这个"红/绿"当成"当前源码的结论"**：换了 exe 就要重跑；拿旧 exe 的绿当新代码的绿是无效证据。
> 权威做法：跑 `asserts` 时传 `TL-FULL-FROZEN-RERUN` 冻结的那颗 exe（`target\artifacts\` 下的固化副本），并在报告里同时粘贴 SHA 与 mtime。
> 注意：`target\debug\tensorlab.exe` **不是固化副本**，随时可能被重建或被 `cargo clean` 删掉；依赖它之前先要构建方固化到 `target\artifacts\`。

> 平台说明：本 stage 目前**仅在 `tools/gates.ps1`（Windows）实现**；`tools/gates.sh`（Linux/CI）**尚未同步** —— CI 侧不要以为已有此门禁。


## 汇总表

| stage | 判定 | 耗时 | 退出码 |
|---|---|---|---|
| asserts | FAIL | — | 1 |

> 判定口径：PASS = 退出码 0；FAIL = 退出码非 0（原文见上）；SKIP = 前置缺件未执行（不等于通过）。
> 生成时间：2026-12-07 04:24:47 UTC；运行 ID：20261207T042441Z-15064；仓库 HEAD：64ac33b
> 未提交改动数：396（本文件为追加模式，以上为本次运行）


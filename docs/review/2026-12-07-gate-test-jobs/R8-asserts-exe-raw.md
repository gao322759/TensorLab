# P0-A 门禁原始输出（gates.ps1 自动生成）

> 由 `tools/gates.ps1` **追加**写入。请**整份回传**给团队，不要删改。
> ⚠ 追加模式：本文件保留历次运行的全部输出，**底部为最新一次**；
>   每段以 `## 本次运行：<RUN_ID>（时间 / HEAD / stage）` 分隔，**不是多份不同结果**。
> 机器：Microsoft Windows NT 10.0.19045.0；时间：2026-12-07 08:20:54 UTC


------------------------------------------------------------
## 本次运行：20261207T082054Z-7068（2026-12-07 08:20:54 UTC）
- 阶段参数：-Stage asserts；-Jobs 1；-TestJobs 0；test 有效并发=1；-ExcludeDesktop False；-NoMatlab True
- 仓库 HEAD：64ac33b；未提交改动数：407


## stage: preflight（环境与版本）

| 项 | 值 |
|---|---|
| 系统 | Microsoft Windows NT 10.0.19045.0 |
| PowerShell | 5.1.19041.6456 |
| 运行 ID | 20261207T082054Z-7068 |
| git HEAD | 64ac33b |
| 未提交改动数 | 407 |
| 环境补救 | git => D:\Program Files\Git\cmd\git.exe；cargo => C:\Users\admin\.cargo\bin\cargo.exe |
| git 路径 | `D:\Program Files\Git\cmd\git.exe` |
| cargo 路径 | `C:\Users\admin\.cargo\bin\cargo.exe` |
| rustc 路径 | `C:\Users\admin\.cargo\bin\rustc.exe` |
| node 路径 | `F:\Program Files\WorkSwarm\resources\backend\runtime\node-runtime\node.exe` |
| cargo | cargo 1.99.0 (5f94df478 2026-08-27) |
| rustc | rustc 1.99.0 (b940084d7 2026-09-28) |
| node | v22.13.0 |

------------------------------------------------------------
## stage: asserts

- 判定：**INCONCLUSIVE**
- 原因：**该 SHA 在台账里有行，但「树状态」不足以判定为已知**（命中不确定性标记：**unknown`, `未验证**）—— 台账写明含未验证/未确定项，按 fail-closed 规矩**不可作为证据承载物**，故判 INCONCLUSIVE（不是通过、也不是失败）

| 项 | 值 |
|---|---|
| 二进制 | `F:\软件开发\TensorLab\target\artifacts\tensorlab-p7-fixed-20261207-133025.exe` |
| SHA-256 | `20C8F6614EF49DDD50E06783A4C128138061F7AB4048060451ACA69862BFB7DA` |
| 字节 | 181099008 |
| mtime（本机） | 2026-12-07 13:28:13 +08:00 |
| mtime（UTC） | 2026-12-07 05:28:13 UTC |
| 台账登记 | **已登记** |
| 台账 §产出方 | **UNKNOWN·未声明**（13:28:13 的构建者未公开声明；文件名含 `p7-fixed`，**不据文件名推断归属**） |
| 台账 §产出命令 | **UNKNOWN·未登记**（未复核；不作任何结论依据） |
| 台账 §树状态 | **按探针实测填（2026-12-07 14:0x，platform 本人在固化副本上跑，原文 `.tmp/runbook/`）**：<br>**实测含**：① P9/K44 arity —— `polyval(1)` ⇒ `Error (line 1): expected at least 2 args, got 1`、rc=1；② P10/K48 Cardano —— `roots([1 -4 6 -4])` 残差 `8.8817841970012523e-16`（与 `K48-roots-cubic-cardano.md` §7.0.5「修后」值逐字一致）；③ L8 exit 传播 —— 脚本报错 ⇒ 进程 rc=1（非 0）。<br>**实测不含**：④ `TL-FIX-PRINTF-G` A 项 —— `%g`⇒`5.`、`%.17g`(0)⇒`0.0000000000000000`、`%#g`(5)⇒`5.`、`%g`(1e-5)⇒`1.00000e-5`；⑤ 同任务 B 项 —— `fprintf('%d',1+2i)` ⇒ `expected numeric argument, got Complex(1.0, 2.0)`、rc=1。<br>**UNKNOWN·未验证**：⑥ P7（`no_fake_echo_semantics` 6 例）—— 只有 `cargo test` 能判，本轮禁构建；CLI 侧仅观测到「错误路径无裸 `0`」与「`1+1` 在 `run` 脚本模式下不回显 `ans`（MATLAB 会回显）」两点，**成因未定，不作结论**；⑦ K2 标量 `x(:)` —— 未做探针。<br>**使用限制**：本颗**不得**用于任何 PRINTF-G 相关结论；P7/K2 相关结论亦不可引用本颗。 |
| 树状态判定 | **未知（fail-closed）**：命中 `unknown`, `未验证` |
| 台账 §固化副本 | `target\artifacts\tensorlab-p7-fixed-20261207-133025.exe`（同 SHA/同 size，实核） |
| 台账文件 | `docs/testing/exe-ledger.md` |
| 断言文件 | `crates/tl-kernel/tests/k2_scalar_colon.rs`（存在：True） |
| `real(v)` 行号 | 111, 191 |
| `imag(v)` 行号 | 111, 191 |
| 探针脚本 | `fprintf('%d',1+2i);` |
| 探针退出码 | 1 |
| 探针输出（前 300 字） | `tensorlab-p7-fixed-20261207-133025.exe : Error (line 1): fprintf: expected numeric argument, got Complex(1.0, 2.0)  所在位置 F:\软件开发\TensorLab\tools\gates.ps1:645 字符: 18  +     $probeOut = (& $exePath run $probe 2>&1 | Out-String)  +                  ~~~~~~~~~~~~~~~~~~~~~~~~~~      + CategoryInfo       …` |

> 判据按**行为**判、不按任务状态判：任务状态会滞后，按状态判会误报。

> **交叉验证声明（必读）**：本次判定基于 `exe SHA=20C8F6614EF49DDD50E06783A4C128138061F7AB4048060451ACA69862BFB7DA`（mtime（本机）2026-12-07 13:28:13 +08:00）。
> 本门禁**只观测该 exe 的实际行为**，与该 exe **是否包含 `TL-FIX-PRINTF-G`（`%g`/`%d` 复数）修复未做任何交叉验证**。
> **树状态以 `docs/testing/exe-ledger.md` 的登记为准，不以上面这句推测为准**：该表的「产出方 / 产出命令 / 树状态」三元组缺一，
> 这颗 exe 就不配当证据（缺则本门禁已判 INCONCLUSIVE）。
> **并且：即使台账写着"含 P7/L8"，那些补丁在本轮仍可能是"未验证"状态** —— 不得把这颗 exe 的结果读成"某个单一修复单独生效后的结果"。
> => **不要把这个"红/绿"当成"当前源码的结论"**：换了 exe 就要重跑；拿旧 exe 的绿当新代码的绿是无效证据。
> 权威做法：跑 `asserts` 时传 `TL-FULL-FROZEN-RERUN` 冻结的那颗 exe（`target\artifacts\` 下的固化副本），并在报告里同时粘贴 SHA 与 mtime。
> 注意：`target\debug\tensorlab.exe` **不是固化副本**，随时可能被重建或被 `cargo clean` 删掉；依赖它之前先要构建方固化到 `target\artifacts\`。

> 平台说明：本 stage 目前**仅在 `tools/gates.ps1`（Windows）实现**；`tools/gates.sh`（Linux/CI）**尚未同步** —— CI 侧不要以为已有此门禁。


## 汇总表

| stage | 判定 | 耗时 | 退出码 |
|---|---|---|---|
| asserts | INCONCLUSIVE | — | 3 |

### 结论计数（**SKIP 是一等列，不是脚注**）

| 结论 | PASS | FAIL | SKIP | INCONCLUSIVE | INFO | 整体退出码 |
|---|---:|---:|---:|---:|---:|---:|
| **INCONCLUSIVE** | 0 | 0 | 0 | 1 | 0 | 3 |

> [STOP] **本次整体结论 = INCONCLUSIVE，不是通过**：SKIP **0** 个、INCONCLUSIVE **1** 个。
> 「0 FAIL / n SKIP」**不等于绿** —— 未执行的检查不能算通过，也不能算失败，只能是未定。
> 要拿到 PASS，必须让这些 stage 真正跑起来（补前置件），或由人显式裁掉并留痕。



> 判定口径：PASS = 退出码 0；FAIL = 退出码非 0（原文见上）；**SKIP = 前置缺件未执行 => 整体降级为 INCONCLUSIVE（rc=3）**。
> 即：**SKIP 一律不得等同于通过**；`0 FAIL` 只有在 `0 SKIP` 时才等于通过。
> 生成时间：2026-12-07 08:22:01 UTC；运行 ID：20261207T082054Z-7068；仓库 HEAD：64ac33b
> 未提交改动数：407（本文件为追加模式，以上为本次运行）


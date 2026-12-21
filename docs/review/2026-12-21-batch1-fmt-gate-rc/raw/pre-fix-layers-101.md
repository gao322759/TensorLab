# P0-A 门禁原始输出（gates.ps1 自动生成）

> 由 `tools/gates.ps1` **追加**写入。请**整份回传**给团队，不要删改。
> ⚠ 追加模式：本文件保留历次运行的全部输出，**底部为最新一次**；
>   每段以 `## 本次运行：<RUN_ID>（时间 / HEAD / stage）` 分隔，**不是多份不同结果**。
> 机器：Unix 6.18.5.0；时间：2026-12-21 10:58:11 UTC


------------------------------------------------------------
## 本次运行：20261221T105811Z-9894（2026-12-21 10:58:11 UTC）
- 阶段参数：-Stage layers；-Jobs 1；-TestJobs 0；test 有效并发=1；-ExcludeDesktop False；-NoMatlab True
- 仓库 HEAD：466f6be；未提交改动数：7


## stage: preflight（环境与版本）

| 项 | 值 |
|---|---|
| 系统 | Unix 6.18.5.0 |
| PowerShell | 7.4.6 |
| 运行 ID | 20261221T105811Z-9894 |
| git HEAD | 466f6be |
| 未提交改动数 | 7 |
| 环境补救 | 无 |
| git 路径 | `/usr/bin/git` |
| cargo 路径 | `/tmp/fakebin/cargo` |
| rustc 路径 | `/home/trae/.cargo/bin/rustc` |
| node 路径 | `/usr/local/bin/node` |
| cargo | fake cargo: simulating native rc=101 (negative control) |
| rustc | rustc 1.99.0 (b940084d7 2026-09-28) |
| node | v22.23.4 |

------------------------------------------------------------
## stage: layers

```text
PS> cargo run -p xtask -- layers
```
> note: 期望含「13 manifests, 54 dependency edges checked」与「layering invariants hold」；边数≠54 说明依赖已变，需与 docs/facts.md 对账

- 退出码：**101** → **FAIL**
- 耗时：0s
- 尾部 40 行输出：

```text
（无输出）
```


## 汇总表

| stage | 判定 | 耗时 | 退出码 |
|---|---|---|---|
| layers | FAIL | 0s | 101 |

### 结论计数（**SKIP 是一等列，不是脚注**）

| 结论 | PASS | FAIL | SKIP | INCONCLUSIVE | INFO | 整体退出码 |
|---|---:|---:|---:|---:|---:|---:|
| **INCONCLUSIVE** | 0 | 1 | 0 | 0 | 0 | 3 |

> **GATE-SELFCHECK-FAIL**: layers: FAIL 的 rc=101 不在 {1,2,4}
> 判定→rc 越界（或判定值未知）⇒ **门禁自身故障** ⇒ 强制 INCONCLUSIVE(rc=3)。**以上计数表未反映这次强制降级，以本行为准。**
> 处置：修 `tools/gates.ps1` 的判定/rc 映射；**不得**为了跑绿而放宽或删除本自检（那就是改尺子）。

> [STOP] **本次整体结论 = INCONCLUSIVE，不是通过**：SKIP **0** 个、INCONCLUSIVE **0** 个。
> 「0 FAIL / n SKIP」**不等于绿** —— 未执行的检查不能算通过，也不能算失败，只能是未定。
> 要拿到 PASS，必须让这些 stage 真正跑起来（补前置件），或由人显式裁掉并留痕。



> 判定口径：PASS = 退出码 0；FAIL = 退出码非 0（原文见上）；**SKIP = 前置缺件未执行 => 整体降级为 INCONCLUSIVE（rc=3）**。
> 即：**SKIP 一律不得等同于通过**；`0 FAIL` 只有在 `0 SKIP` 时才等于通过。
> 生成时间：2026-12-21 10:58:12 UTC；运行 ID：20261221T105811Z-9894；仓库 HEAD：466f6be
> 未提交改动数：7（本文件为追加模式，以上为本次运行）


------------------------------------------------------------
## 本次运行：20261221T105817Z-10003（2026-12-21 10:58:17 UTC）
- 阶段参数：-Stage layers；-Jobs 1；-TestJobs 0；test 有效并发=1；-ExcludeDesktop False；-NoMatlab True
- 仓库 HEAD：466f6be；未提交改动数：7


## stage: preflight（环境与版本）

| 项 | 值 |
|---|---|
| 系统 | Unix 6.18.5.0 |
| PowerShell | 7.4.6 |
| 运行 ID | 20261221T105817Z-10003 |
| git HEAD | 466f6be |
| 未提交改动数 | 7 |
| 环境补救 | 无 |
| git 路径 | `/usr/bin/git` |
| cargo 路径 | `/tmp/fakebin/cargo` |
| rustc 路径 | `/home/trae/.cargo/bin/rustc` |
| node 路径 | `/usr/local/bin/node` |
| cargo | fake cargo: simulating native rc=101 (negative control) |
| rustc | rustc 1.99.0 (b940084d7 2026-09-28) |
| node | v22.23.4 |

------------------------------------------------------------
## stage: layers

```text
PS> cargo run -p xtask -- layers
```
> note: 期望含「13 manifests, 54 dependency edges checked」与「layering invariants hold」；边数≠54 说明依赖已变，需与 docs/facts.md 对账

- 退出码：**101** → **FAIL**
- 耗时：0s
- 尾部 40 行输出：

```text
（无输出）
```


## 汇总表

| stage | 判定 | 耗时 | 退出码 |
|---|---|---|---|
| layers | FAIL | 0s | 101 |

### 结论计数（**SKIP 是一等列，不是脚注**）

| 结论 | PASS | FAIL | SKIP | INCONCLUSIVE | INFO | 整体退出码 |
|---|---:|---:|---:|---:|---:|---:|
| **INCONCLUSIVE** | 0 | 1 | 0 | 0 | 0 | 3 |

> **GATE-SELFCHECK-FAIL**: layers: FAIL 的 rc=101 不在 {1,2,4}
> 判定→rc 越界（或判定值未知）⇒ **门禁自身故障** ⇒ 强制 INCONCLUSIVE(rc=3)。**以上计数表未反映这次强制降级，以本行为准。**
> 处置：修 `tools/gates.ps1` 的判定/rc 映射；**不得**为了跑绿而放宽或删除本自检（那就是改尺子）。

> [STOP] **本次整体结论 = INCONCLUSIVE，不是通过**：SKIP **0** 个、INCONCLUSIVE **0** 个。
> 「0 FAIL / n SKIP」**不等于绿** —— 未执行的检查不能算通过，也不能算失败，只能是未定。
> 要拿到 PASS，必须让这些 stage 真正跑起来（补前置件），或由人显式裁掉并留痕。



> 判定口径：PASS = 退出码 0；FAIL = 退出码非 0（原文见上）；**SKIP = 前置缺件未执行 => 整体降级为 INCONCLUSIVE（rc=3）**。
> 即：**SKIP 一律不得等同于通过**；`0 FAIL` 只有在 `0 SKIP` 时才等于通过。
> 生成时间：2026-12-21 10:58:19 UTC；运行 ID：20261221T105817Z-10003；仓库 HEAD：466f6be
> 未提交改动数：7（本文件为追加模式，以上为本次运行）


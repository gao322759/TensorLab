# TL-ADDENDUM08-KALMAN-DISAMBIG —— kalman L/P 真值与 6（+2）条断言红绿逐条定级

- 任务：`#TL-ADDENDUM08-KALMAN-DISAMBIG`（承接 `#TL-DECISION-ADDENDUM-08`）
- 执行人：platform-eng-lead（**非当事人**：实现与用例均非我所写）
- 被检实现：`toolbox\control\kalman.m`（**只读，本轮未改**）
- 被检用例：`crates\tl-commands\tests\adversarial.rs`（**只读，本轮未改**）
- 真值机床：MATLAB `R2026a`，`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -batch`
- 本单性质：**只取证**。不改实现、不改断言基线、不动 tol / 比对口径 / `control.json` nw=2 口径（这四项属用户 ⑧ 裁决，Leader 已明示不代批）。

> **状态：本文件尚未收口。** §4 / §5 的 `cargo` 实跑段因构建锁被 `TL-L5-FORMAT-COMPACT-LOOSE` 的回归四跑占用而**未执行**（见 §7 阻塞），相关格位一律写 `待实测`，**不得**以推断补位。MATLAB 段（§2 / §3）已完成，属**实测级**。

---

## §1 干净闸门（跑前采，一次取齐）

采于 **2026-12-09 03:21:18**，落盘 `raw\PEL_CLEAN_TREE_GATE.txt`。

| 闸 | 实测 | 判 |
|---|---|---|
| `cargo` / `rustc` / `link` 存活 | `0` | 通过（构建窗口处于关闭态） |
| `third_party\runmat\runmat-vm\src\interpreter\runner.rs` | **92,170 B** / `22C529FBBDF8B614EAE429E97196881DB5C4BE32035406890EAB07F213119C6A` / mtime `03:05:17.652` | 与 Leader 给定值**逐位相同** |
| grep `K13_DUMP`（`third_party\runmat`，`*.rs`/`*.toml`） | 命中文件数 **0** | 通过 |
| grep `K13DUMP` | 命中文件数 **0** | 通过 |
| grep `k13_` | 命中文件数 **0** | 通过 |

> **同名不同文件（本轮新发现，引用必错）**：另有 `third_party\runmat\runmat-runtime\tests\analysis\runner.rs` = 491,400 B。它**不是**本闸对象；引用 `runner.rs` 必须写全路径。已登记，编号待 Leader 确认。
>
> 该闸的有效性限于 **03:21:18**。此后 03:23:32 起 runtime-lead 的 FORMAT 回归四跑占用构建锁，闸门状态**已失效**，§4 复跑前须重采。

---

## §2 MATLAB R2026a 真值（**实测级**）

- 探针：`raw\pel_kalman_truth.m`（我方独立编写，**未复用** `2026-12-09-kalman-pl\probes\` 任何脚本）
- 输出：`raw\PEL_MATLAB_KALMAN_TRUTH.out.txt`；`stderr` 空（`raw\PEL_MATLAB_KALMAN_TRUTH.err.txt` = 0 B）
- 执行：`MATLAB.exe -batch "run('…\pel_kalman_truth.m')"`，**EXIT=0**，`elapsed=11.2 s`，`out=1,074 B`
- 口径一律 `口径B = LF(0x0A) + (末字节 ≠ 0x0A ? 1 : 0)`

### 2.1 三个**合法**规模（噪声输入数与 `QN` 阶数匹配）

| 规模 | 模型 | `L` 真值 | `P` 真值 | `P*C'/R`（连续式） | `P*C'/(R+C·P·C')`（离散式） | ARE 残差 |
|---|---|---|---|---|---|---|
| 1×1 | `ss(-1,1,1,0)`, `Q=1`, `R=1` | `0.41421356237309548` | `0.41421356237309526` | `0.41421356237309526` | `0.29289321881345254` | `-6.66e-16` |
| 2×2 | `A=[0 1;-2 -3]`, `B=eye(2)`, `C=[1 0]`, `QN=eye(2)`, `R=1` | `L11=0.67196334044171513`<br>`L21=-0.27423263455120517` | `P11=0.67196334044171502`<br>`P12=-0.27423263455120522`<br>`P22=0.33695450005865457` | `0.67196334044171502` | `0.40190076192949864` | `1.554e-15` |
| 3×3 | `A=[0 1 0;0 0 1;-1 -2 -3]`, `B=eye(3)`, `C=[1 0 0]`, `QN=eye(3)`, `R=1` | `L11=1.2624232402525584` | `P11=1.2624232402525601` | `1.2624232402525601` | `0.55799605387347084` | `8.438e-15` |

**读法（只陈述，不推荐）**：三档 `ARE` 残差均 `≤ 8.44e-15` ⇒ MATLAB 侧 `P` 满足连续 Riccati 代数方程；三档 `L` 与 `P*C'/R` **逐位相等** ⇒ MATLAB 的 `L` 走**连续式**；离散式值与之**显著不同**（1×1 差 `1.2132e-1`、2×2 差 `2.7006e-1`、3×3 差 `7.0443e-1`）。

### 2.2 两条**非法 / 奇异**输入（ASCII 探针实测）

| 场景 | MATLAB 实测 | 说明 |
|---|---|---|
| `adversarial.rs:288` 的系统 `ss([0 1;-2 -3],[0;1],[1 0],0)` + `kalman(S,eye(2),1)` | **ERR**，`identifier = Control:design:kalman2`，消息 `QN 矩阵最多只能有 1 行。` | 该系统的噪声输入数 = 1，而 `QN=eye(2)` ⇒ **MATLAB 侧不可评**。⇒ `:294`/`:295` 这一组**没有 MATLAB 可比的真值** |
| `kalman(ss(-1,1,1,0),1,0)`（`R=0`） | **ERR**，`identifier = Control:design:kalman4` | `:299` 断言的 TL 文案 `R must be a positive scalar` 是 **TL 自有文案**；两侧 identifier **不同**，本轮只记录、不判优劣 |

---

## §3 断言逐条红绿（MATLAB 真值侧已定，TL 实测侧待 §4）

> 逐字复制的断言原文来自 `adversarial.rs`（只读）。

### 3.1 断言原文与"检查的是 L 还是 P"

| 位置 | 断言原文（逐字） | 检查对象 | 凭什么判定 |
|---|---|---|---|
| `:281` | `close(v[0], 0.292893, 1e-5, "kalman 1x1 L");` | **L** | `:277` `[L,P]=kalman(S,1,1); fprintf('%.6f %.6f\n',L,P);` ⇒ `v[0]=L`、`v[1]=P` |
| `:282` | `close(v[1], 0.414214, 1e-5, "kalman 1x1 P");` | **P** | 同上，`v[1]=P` |
| `:294` | `close(v[0], 0.4019, 1e-3, "kalman 2x2 L11");` | **L(1,1)** | `:288-289` `[L,P]=kalman(S,eye(2),1); fprintf('%.4f %.4f\n',L(1,1),P(1,1));` ⇒ `v[0]=L(1,1)` |
| `:295` | `close(v[1], 0.6720, 1e-3, "kalman 2x2 P11");` | **P(1,1)** | 同上，`v[1]=P(1,1)` |
| `:812` | `close(a[0], 0.2929, 1e-3, "kalman 1 L");` | **L** | `:804` `[L,P]=kalman(S,1,1); fprintf('%.4f %.4f\n',L,P);` ⇒ `a[0]=L` |
| `:813` | `close(b[0], 0.4019, 1e-3, "kalman 2 L");` | **L(1,1)** | `:808` `fprintf('%.4f %.4f\n',L(1,1),P(1,1));` ⇒ `b[0]=L(1,1)` |
| `:814-816` | `assert!((a[0] - b[0]).abs() > 0.05, "kalman must depend on the system");` | 两个 **L** 之差 | 同 `:812`/`:813` 的取值链 |
| `:299` | `assert_err(&report, "kalman R=0", "R must be a positive scalar");` | **错误文案** | `:298` `kalman(S,1,0)` 的报错路径 |

**打印精度限制（判读前必须知道）**：`:277` 用 `%.6f`、`:289`/`:804`/`:808` 用 `%.4f` ⇒ 该组用例能读到的数值分辨率分别是 `1e-6` 与 `1e-4`。`:294`/`:295`/`:812`/`:813` 的 `tol` 是 `1e-3`，仍大于 `1e-4`，**不构成精度陷阱**；但"实测值"列只能写到 4 位小数，更细的差**无法从本用例读出**。

### 3.2 三条基线与 MATLAB 真值的对照（**实测级**，纯 MATLAB 侧算术）

| 断言 | 基线（期望值） | 基线等于谁（MATLAB 实测算术） | MATLAB 真值是否满足该断言 |
|---|---|---|---|
| `:281` 1×1 **L** | `0.292893` | **`Lmixed` = 0.29289321881345254**（= 离散式），**不是** `L` 真值 `0.414214` | **不满足**：\|`0.414214` − `0.292893`\| = `1.2132e-1` ≫ `1e-5` |
| `:282` 1×1 **P** | `0.414214` | `P` 真值 `0.41421356237309526` | **满足**：\|Δ\| = `4.4e-7` < `1e-5` |
| `:294` 2×2 **L11** | `0.4019` | **`Lmixed11` = 0.40190076192949864**（离散式，取 `G=eye(2)` 合法模型） | **不可直接判**：该用例系统在 MATLAB **非法**（§2.2）。若拿合法同族模型 `L11=0.671963` 比 ⇒ `\|Δ\|=2.7006e-1` ≫ `1e-3`（**不满足**），但**这两者不是同一系统，不作结论** |
| `:295` 2×2 **P11** | `0.6720` | `P` 真值 `0.67196334044171502` | **满足**：\|Δ\| = `3.7e-5` < `1e-3`（前提：按同族合法模型；该系统本身 MATLAB 不可评） |
| `:812` 1×1 **L** | `0.2929` | 同 `:281`（离散式） | **不满足**：\|Δ\| = `1.2132e-1` ≫ `1e-3` |
| `:813` 2×2 **L11** | `0.4019` | 同 `:294`（离散式） | **不可直接判**（MATLAB 非法系统） |

**由此可定（实测级）**：`L` 的四条基线（`:281` `:294` `:812` `:813`）与 **离散式** 逐位一致；`P` 的两条基线（`:282` `:295`）与 **MATLAB 真值** 一致。⇒ 同一用例内 **L 基线取自实现（自指），P 基线取自 MATLAB**，两者**不同源**。这一条不依赖任何 cargo 实跑。

---

## §4 `cargo` 实跑（**已实测，2026-12-09 05:02 收口**）

> 阻塞已于 2026-12-09 04:2x 解除（占锁方四跑结束，详见 §7）。下表三段均为**实测级（D6）**。

| 项 | 命令原文 | EXIT | elapsed | 结果 |
|---|---|---|---|---|
| 定向 1 | `cargo test -p tl-commands --test adversarial kalman` | `0` | `206.5 s` | **1 passed / 0 failed**（`kalman_scalar_analytic_and_singular_r`）；含 `Compiling tl-commands v0.7.0` 原文行；**该段跑在 03:21:18 闸门窗口内（03:21:30–03:24:57），有效** |
| 定向 2 | `cargo test -p tl-commands --test adversarial anti_cheat_two_inputs_change_outputs` | **`101`** | **`32.9 s`** | **1 跑 0 passed / 1 failed**（`finished in 26.78s`）。panic 在 `adversarial.rs:866:5` `freqs must depend on the system` ⇒ **红在 `freqs`，不在 kalman**；kalman 断言 `:812` `:813` `:814` **位于 panic 点之前、未触发失败**。原文 `PEL_CARGO_ANTICHEAT_KALMAN_2.out.txt`（5,155 B）+ `.meta.txt` |
| 全量 | `cargo test -p tl-commands -j 2 --no-fail-fast` | **`101`** | **`1710.7 s`** | **41 passed / 7 failed / 48**，`error: 3 targets failed`（`--lib` / `--test adversarial` / `--test engine_contract`）。原文 `PEL_CARGO_FULL_TLCOMMANDS.out.txt`（12,642 B / LF 276 / CR 276 / `38B8EC44263F56DDCCF847B0DA307761552332CF6FB68C659982AF682639036F`），`ENDED=2026-12-09 05:02:36.291` |

> **`--no-fail-fast` 为本次显式新增**：默认 fail-fast 会在第一个失败 test bin 处停，无法回答「是否另有红」。该理由已写入 `.meta.txt` 的 `NOTE=`。

> 定向 1 已给出**实测级**结论：`kalman_scalar_analytic_and_singular_r` 整体通过 ⇒ `:281` `:282` `:294` `:295` **四条在该次运行中全部 GREEN**（`close` 未触发）。⇒ **Leader 任务正文「`:294`/`:295` 继续保持红」与实测不符；我 ⑧ 里"现在是绿的"这一推断与实测一致。** 二者现由实测收敛，不再是"两个推断撞车"。

**逐 target 明细（全量）**

| target | passed | failed | result | 耗时 |
|---|---|---|---|---|
| `--lib` `unittests src\lib.rs` | 10 | **1** | **FAILED** | 105.93 s |
| `--test adversarial` | 6 | **5** | **FAILED** | 146.28 s |
| `--test engine_contract` | 19 | **1** | **FAILED** | 65.79 s |
| `--test jit_tiering` | 2 | 0 | ok | 6.51 s |
| `--test sicpvt` | 1 | 0 | ok | 18.84 s |
| `--test timeout_stop` | 3 | 0 | ok | 0.58 s |
| Doc-tests | 0 | 0 | ok | 0.00 s |

**7 条失败的完整清单**

1. `tests::demo_reports_have_expected_shape` — `src\lib.rs:474:13` — `demo signal_toolbox failed: Some("band edges must lie between 0 and fs/2")`
2. `anti_cheat_two_inputs_change_outputs` — `adversarial.rs:866:5` — `freqs must depend on the system`
3. `batch_optimizers_track_a_second_target` — `adversarial.rs:50:5` — `minus: array sizes are not compatible for broadcasting … (dimension 1: 2 vs 3)`
4. `fmincon_rejects_scalar_and_handles_infeasible_constraints` — `adversarial.rs:78:5` — `expected -0.5 ± 0.01, got 0`
5. `c2d_d2c_d2d_degenerate_cases` — `adversarial.rs:78:5` — `expected -1.80952 ± 0.0001, got -1.809675`
6. `signal_degenerate_and_anti_cheat_cases` — `adversarial.rs:78:5` — `expected 0.89443 ± 0.00001, got 0.19612`
7. `all_demos_run_without_errors` — `engine_contract.rs:433:17` — 与第 1 条**同根因**（`demo signal_toolbox`），另带 `:491:10 demo sweep panicked`

> 第 2–6 条与 `2026-12-08-failed-run-vars-binding\REPORT.md:299` **同 5 条、同期望值、同实得值逐字相同** ⇒ 这一夜 **0 修复、0 新增**。其中第 2 与第 6 条**同源**（都是 `freqs` 不随输入系统变化），可并为一条 `freqs` 缺陷。
> 第 1 与第 7 条**同根因**，详见 `FULL-TEST-VERDICT.md` §4 / §7：`demos\signal_toolbox.m:50` 用旧版 4 边写法，`kaiserord.m:38` 的 R2026a 约定拒绝 `fr==1`；**MATLAB R2026a 同样报错**，故错在 demo、不在实现。

---

## §5 是否另有红源（**实测级已回答**）

**答案：没有 kalman 红。** 全量 7 条红中 kalman 相关 **0 条**：

- 定向 2（覆盖 `:812` `:813` `:814`）的失败点是 `:866` 的 `freqs` 断言，**在 kalman 断言之后**，kalman 段未触发失败；
- 全量 7 条红的 panic 点分别为 `src\lib.rs:474` / `adversarial.rs:866` / `:50` / `:78`×3 / `engine_contract.rs:433`，**无一条落在 kalman 断言上**。

**但必须同时写清两点，否则「无 kalman 红」会被读成「kalman 没问题」：**
1. kalman 的三条 anti-cheat 断言与四条 L 断言，**期望值取自 TL 自身离散实现**（非 MATLAB 真值）⇒ 通过只能写「**未失败（自指绿·不能作为实现正确的证据）**」。
2. `kalman.m:41` / `:84` 的公式与 MATLAB 真值不符（K51）**仍是真实缺陷**，只是它不在用例侧判红。



---

## §6 三档计数（D6）

| 级别 | 条数 | 明细 |
|---|---|---|
| **实测** | **7** | ①§2 三规模 MATLAB 真值 + §2.2 两条非法输入；②§4 定向 1（`:281` `:282` `:294` `:295` 四条 GREEN）；③§4 定向 2（红在 `:866` `freqs`，kalman 段未失败）；④§4 全量（7 红 / 41 绿 / 48 例，无 kalman 红） |
| **变异体级** | `0` | 本单未做变异体 |
| **推断级** | `0`（原 ⑧ 的 4 条推算已由定向 1 升为实测后剔除） | — |

> D6：**推断级不得计入「已判红」**。就本单测量范围（`adversarial.rs` 的 kalman 断言 + 三次实跑），**kalman 相关「已判红」条数 = 0**。
>
> **该「0」的三条限定，缺一条就是误读**：
> 1. 只限 kalman 断言；**全量池里另有 7 条红**（见 §4），其中 5 条是老红、2 条是 demo 同根因红；
> 2. **不得**读作「kalman 无风险」——`kalman.m:41` / `:84` 的公式与 MATLAB 真值不符（K51）本身是真实缺陷，只是它**不**在用例侧判红；
> 3. kalman 断言通过属**自指绿**（期望值取自 TL 离散实现，非 MATLAB 真值），**不能作为实现正确的证据**。

---

## §7 风险与阻塞（**阻塞已解除**）

1. ~~**阻塞（已发生，外部原因）**：`cargo test` 两次触发 `Blocking waiting for file lock on build directory`。占锁方为 `TL-L5-FORMAT-COMPACT-LOOSE` 的回归四跑（PID 10536 起于 03:23:32）。~~ **已解除**：占锁四跑于 2026-12-09 04:2x 结束，`REMAIN_CARGO_RUSTC=0`；定向 2 起于 04:24:44、全量起于 04:34:05，均在锁释放后，**未抢锁、未绕道**（未用 `--offline` / 未另指定 `CARGO_TARGET_DIR`，保持「同树同 target」前提）。
2. **收口状态**：§4 / §5 / §6 **已回填**（2026-12-09 05:0x）。全量日志 `EXIT=101`、`ELAPSED_SEC=1710.7`、`ENDED=05:02:36.291`；取证时 `Get-Process cargo,rustc` 返回空 ⇒ build 窗口已关，取 sha 合纪律。
3. **`toolbox\control\kalman.m` 未改、`adversarial.rs` 未改、`control.json` 未改、tol 未动**（本单硬约束）。
4. **`PREFIX` 类风险不适用于本单**：本单只读实现与用例，产出只有本报告、`raw\` 与同目录 `FULL-TEST-VERDICT.md`。
5. **新增风险（不在本单范围，但必须挂在此处）**：全量暴露了 **2 条此前无台账登记的 demo 红**（`demos\signal_toolbox.m:50`，自 2026-12-07 起）。根因、MATLAB 实测裁定与双向对拍见 `FULL-TEST-VERDICT.md` §4 / §7 / §10；门禁覆盖缺口见其 §8 / §12 与 `docs\kernel-notes.md` 坑 70 / 72。**本单不改 demo。**


---

## §8 未做 / 不做

- 未改任何实现 / 用例 / 基线 / tol / `control.json`。
- 未做 `G≠I` 的 K51(b) 复现（已在 `gaps.md:150` 登记，`TL-L7-KALMAN-PL-CONSISTENCY` 不重复，本单亦不重复）。
- 未验证 `[kest,L,P]` 输出契约（K51 第②步）。
- 未对 `R≠1` / `R` 为矩阵 / `Q` 非对角做扩展面。

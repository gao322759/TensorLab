# REST 补跑 · mixed-tree 单轮 test 结果（非 before 基线）

> **标题口径（勿改）**：本文是「含 K2 补丁 + 部分 .m 已修」的 **mixed-tree 单轮 test 结果**，**不是 before 基线**，不得当作 before 引用。
> 任务：TL-GATE-BASELINE-REST（r1 收窄：compare 段取消，只交 test 段 + layers）
> 生成时间：2026-12-07 03:30 起稿，**03:50 定稿收口**（止损点：03:50 或 nff 出完，二选一先到）
> 收口状态：nff（pid 9884）**未杀、未重跑**，到 03:50 仍无 `test result:` 行（log 10 244 B @03:36:03）；结论按「已跑到的 target 定格」给出，不再等
> 被测二进制（唯一固化副本）：	arget\artifacts\tensorlab-ac7ff940-20261207-003901.exe
>   sha256 = AC7FF940F0834B422678641FD6DB93914DCD58215E06E27D452886AF8B1AEB97（180 988 416 B，mtime 00:39:01）
> 工作树：HEAD 64ac33b3f17c0303f08e7453eaf1ce3f78e83131，脏条目 367
> 证据目录：C:\Users\admin\AppData\Local\Temp\tl-gates\（	est-full.log / 	est-nff.log / layers-rest.log / manual\*.log / est-summary.tsv）

---
## 【REST 补跑 · 完整 before 基线】2026-12-07

> 本节把「分段基线」（`docs/review/2026-12-06-gates-v0.8.md` 上一节，23:08–00:08）与「REST 补跑」（00:22–01:24 test-full、01:25– test-nff）合并为一份完整 before 口径。
> **明确标注每一段的来源与有效性**，不得把作废数据当结论。

### R-1. 本任务范围变更（compare 段取消，2026-12-07 03:20 裁决）

原任务为「compare 全量 + test 全量 + layers 重跑（before 完整版）」，现**收窄为 test 段 + layers**，compare 段**取消且不跑**。取消理由（两条独立成立，任一条即足以否定其对照价值）：

1. **它不是 before**：树含 K2 补丁 —— `third_party/runmat/runmat-vm/src/interpreter/dispatch/indexing.rs` mtime **01:10:39** < nff 启动 **01:25:07**，compare 排在 nff 之后跑，必然读到补丁版。
2. **它也不是"当前干净状态"**：toolbox 在 **02:30–03:05** 修改了 5 个 `.m`（`c2d`/`isdt`/`isct`/`freqs`/`zscore`/`fmincon`），compare 若跑将读到**已修版本**。

⇒ 既非 before、也非当前状态，跑出的数字**说不清对应哪个源码状态**，34 分钟与当前紧张资源不值得。**当前状态的权威口径改由 `TL-FULL-FROZEN-RERUN`（冻结窗口 + 固化副本 + 单轮全量）提供。**

**因此本报告不得被称为「基线」或「before」**，只能称：**「含 K2 补丁 + 部分 `.m` 已修 的 mixed-tree 单轮 test 结果」**。

### R0. 口径声明（先读这条）

| 段 | 时间窗 | 来源 | 有效性 |
|---|---|---|---|
| fmt | 23:08 | 分段基线 | ✅ 有效（无 `.m` 依赖、无 exe 依赖） |
| build-cli | 23:10–23:33:37 | 分段基线 | ✅ 有效（`EXIT=0`，1392s） |
| layers（首跑） | 23:08–23:10 | 分段基线 | ⚠️ BLOCKED-BY-LOCK（99s 等锁，无判据） |
| test（首跑） | 23:10 | 分段基线 | ⚠️ BLOCKED-BY-LOCK（6s 等 package cache，无判据） |
| gui | 00:03:28–00:03:41 | 分段基线旁挂 | ✅ 有效（不依赖 exe，24 断言） |
| **compare** | 23:33:56–00:08:08 | 分段基线 | ❌ **作废**（见 §R1） |
| layers（before/after） | 00:11 / 00:18 | ARCH-VERSION 轮 | ✅ 有效（各 `violations 0`） |
| test-full | 00:22:00–01:24:12 | REST 补跑 | ⚠️ 不完整（首失败 target 中止，只 4 个 target） |
| test-nff | 01:25:07– | REST 补跑 | ⚠️ **含 K2 补丁 + 编译期树有变动**，只能算「混合树单轮」，**不能作为 before**（见 §R0.1） |

### R0.1 nff 不是「before 完整版」——标签与对照降级（不可绕过）

`cargo test --workspace --no-fail-fast -j 2`（pid 9884）于 **01:25:07** 启动，但它读到的树**已经含 K2 补丁**：

```
third_party/runmat/runmat-vm/src/interpreter/dispatch/indexing.rs   mtime 2026-12-07 01:10:39   git: M
   01:10:39 < 01:25:07  ⇒  nff 编译任何一个 crate 时，读到的都是 K2 补丁版
```
配套新文件 `crates/tl-kernel/tests/k2_scalar_colon.rs`（`??`，01:53:07 创建）被 nff 在 02:19–02:26 编成 `target\debug\deps\k2_scalar_colon-6790a2830333df1a.exe` —— **这个产物的存在本身就是"nff 含 K2 补丁树"的物证**。

**正确标签：`含 K2 补丁的基线`，不是 `before 完整版`。**

**进一步：nff 是一轮「混合树」，不能代表任何单一源码状态。** 编译期（01:25:07 之后）仍有写入的脏文件共 8 条，其中**真正会进编译产物的只有 2 条**（其余为 `docs/**`、`tests/toolbox_compare.mjs` 等非编译输入）：

| 时间 | 状态 | 文件 | 对 nff 的影响 |
|---|---|---|---|
| 01:46:55 | `M` | `crates/tl-commands/tests/adversarial.rs` | **纯注释改动**（我改的 KNOWN-K13 说明），无行为变化；但该 target 在改动后被重编 |
| 01:53:07 | `??` | `crates/tl-kernel/tests/k2_scalar_colon.rs` | **新增测试文件**，02:19–02:26 才被编 → 该 target 反映的是 01:53 之后的树 |
| 01:46:59 / 02:03:11 / 02:20:30 / 02:23:12 / 02:32:20 | `M`/`??` | `docs/gaps.md`、`docs/cli.md`、`docs/testing/toolbox-report.md`、`docs/review/`、`docs/testing/artifact-freeze.md` | **不进编译**，零影响 |

⇒ 精确表述：**核心库源码（含 `indexing.rs` 的 K2 补丁）在 nff 启动前已定稿、全轮一致；编译期变动仅限两个 test-only 文件（新增 `k2_scalar_colon.rs`、注释改动 `adversarial.rs`）。** 因此不能说"早期编的 crate 与晚期编的 crate 源码状态不同"——库层不存在这个问题，只有测试 target 存在。
（另需纠正一处：`crates/tl-kernel/tests/classdef_path.rs` 虽为 `M`，但 mtime = **2026-11-25 22:45:40**，早于 nff 启动，**不属于"编译期间变动"**。）

**before/after 对照必须降级 —— 但只对 toolbox 全量对拍成立，对 K2 不成立。两种 before 必须分开写：**

| before | 用于 | 可得性 | 依据 |
|---|---|---|---|
| `23:33:37` compare 所用 exe | **toolbox 全量对拍** | ❌ **不可得** | 该产物 `00:39:01` 被 `cargo test` 段重链覆盖，sha256 当年未记录 |
| `target\artifacts\tensorlab-ac7ff940-20261207-003901.exe`（sha256 `AC7FF940F0834B422678641FD6DB93914DCD58215E06E27D452886AF8B1AEB97`，180 988 416 B，mtime 00:39:01） | **K2 探针集 438 例** | ✅ **可得**（已固化副本 + 有 before 数据） | `.tmp\k2probe\tl.exe` 同 sha 同大小；`tl_before.json`（01:22:38，197 922 B）用它跑完：**62 函数 / 438 例 = SERIALIZE 262 / FUNC 72 / OK 104**（我方独立聚合复核，与 numeric 一致） |

- K2 这条**有真 before/after**，因为 `00:39:01` 早于 `indexing.rs` 补丁落盘 `01:10:39`，该二进制**物理上不可能含 K2 补丁**；范围限定在 **438 例探针集**，不是 3212 全量。
- toolbox 这条**只能降级**为：① **文件级 diff**（说明改了什么）；② **针对性复跑**（每个修复项在同一用例/同一命令下重跑，给 exit code + elapsed）。任何"整体 before vs after 数字对比"都缺 before 一侧的合法数据，**不得出现**。
- 两条不可混：**不得因为 K2 有 before，就认为 toolbox 全量对照也能做整体比较**。

### R1. compare 段作废裁定（不可当基线）

`tests/toolbox_compare.mjs` 在 **23:33:56** 启动，结束时 `2728 passed / 2 failed / 151 warn / 275 known / 52 skipped`（TensorLab 侧 458/458，MATLAB 侧 3068 例 16 批）。

作废依据（两条独立）：

1. **工作树在 compare 运行期间被改动，且改的是 `.m`**：`mtime ∈ [23:33:56, 00:08:08]` 命中 4 个 `.m`，全部在 `toolbox/optim_batch/` —— `ga.m`(23:35:38)、`simulannealbnd.m`(23:35:38)、`particleswarm.m`(23:35:41)、`patternsearch.m`(23:35:41)，各 +3 行 bounds 顺序守卫。`toolbox/**/*.m` 是运行时 `Engine::mount_toolbox()` 从磁盘挂载（无 `include_str!`、无 build.rs），故 compare 启动后改 `.m` 会立刻影响后续用例 → **前段旧版、后段新版混算**。
2. **二进制无固化**：compare 用的是 `23:33:37 cargo build -p tl-cli` 的产物，**该产物 sha256 当时未记录**，事后只能靠 mtime 推断；且 `00:39:01` 该 exe 被 `cargo test` 段重写（因 `apps/tl-cli/src/main.rs` +139/−15 新增 `--timeout-ms` 通路，mtime 23:52:35）→ 现 exe 已非 compare 所用二进制。

处置：保留为**历史参考并标注作废**，不得在终报/验收中引用其统计数字。FINAL-REGATE 必须「固化副本 + 冻结工作树」重跑一次。

### R2. 五分类构成规则（leader 要求，来自 `tests/toolbox_compare.mjs` 判定链 ~441–506 行）

| 分类 | 触发条件（判定链顺序） | 语义 |
|---|---|---|
| **FAIL** | TensorLab 超时（>30s，疑似死循环/超大分配）；TensorLab 崩溃；TensorLab 未返回结果；abnormal 用例 TensorLab 也未拒且 MATLAB 也报错以外的情况；`!ml`（MATLAB 未返回）；数值误差 > tol | **缺陷或不可解释差异** |
| **WARN** | abnormal 用例 TensorLab 接受越界输入未报错（且 MATLAB 亦接受）；`!tl.ok && !ml.ok`（双方均拒绝）；shape mismatch 但数值一致 | **非缺陷性差异** |
| **KNOWN** | `!tl.ok && kernelLimit(tl.error)`（RunMat 内核限制 K2 标量切片 / K21 logical 张量运算） | **已登记内核限制** |
| **SKIP** | `noMatlab \|\| !c.matlab`（无可对比 MATLAB 实现：Global Optimization 未授权、API 子集差异）；MATLAB 侧崩溃用例 | **无从对比** |
| **PASS** | 其余数值在 tol 内且 shape 一致 | 一致 |

**关于 52 个 SKIP**：它的构成来自「`matlab:false` 的用例」+「MATLAB 崩溃用例」。注意**不能用当前树直接分解这 52**：当次 compare 跑的是 **3208 例**（旧编号快照 `matlab_cases.m` 23:33:49），当前树已 **3212 例**（`tools/toolbox_cases/optimization.json` 00:01:43 改动 +15/−11、`signal.json` +6/−3，新增 4 个守卫用例），两者不同源 → 只给规则、不给分解数（给了就是伪精确）。
**56 个绘图用例（graphics，虚拟 GPU 下 MATLAB 图形栈不可用）是在 MATLAB 批之外被排除的**，不进入 3208/3212 这一分母，**也不等于那 52**——两者不可相加、不可互相解释。

### R3. 用例集 3208 vs 3212（同源性判定）

- compare 当次：**3208**（旧编号）。
- 当前树：**3212**（按 `tests/toolbox_cases/*.json` 逐函数 normal+boundary+abnormal 求和）。
- 差异来源：`tests/toolbox_cases/optimization.json` **+15/−11**、`signal.json` **+6/−3**（mtime 00:01:43，晚于 compare 启动 23:33:56）。
- 编号映射原则：**按函数名 + 语义对齐，不按 ID**。`bvp4c-normal-1..7` 等 ID 稳定，可直接对齐。
- 结论：compare 的 3208 与 FINAL-REGATE 的 3212 **不是同一分母**，两份统计不可逐项相减。

### R4. bvp4c 的 2 个 FAIL —— 超时链假失败（机制已确证，当次触发为推断）

**代码事实（HEAD 与工作树版本一致）**：
| 项 | 值 | 出处 |
|---|---|---|
| runner 整函数预算 | **120s** | `tests/toolbox_compare.mjs`：`caseTimeoutMs = Number(getArg("--timeout", "120")) * 1000` |
| runner 逐用例重跑预算 | **30s** | 同上：`Math.min(caseTimeoutMs, 30000)` |
| CLI 内建默认超时 | **30 000 ms** | `crates/tl-commands/src/lib.rs:75 DEFAULT_RUN_TIMEOUT_MS` |
| CLI 超时退出码 | **124**（另有 +5s 硬看门狗） | `apps/tl-cli/src/main.rs` `TIMEOUT_EXIT_CODE` / `HARD_TIMEOUT_GRACE` |

⇒ **链条**：整函数累计 >30s → **CLI 内建 30s 先自超时退出 124** → runner 只见 `status !== 0` → 记 **`CRASH`**；runner 的 120s 预算**根本没传给 CLI**，所以永远到不了 `TIMEOUT` 标签（除非撑过 120s）。

**今晚实测复现（02:0x，负载：13 rustc + 1 link）**：

| 运行 | 预算 | 实测 | 退出码 |
|---|---|---|---|
| 整函数 bvp4c | 默认（CLI 30s） | **31.41s** | **124**（stderr：`Execution cancelled by user` + `execution timed out after 30000 ms`） |
| 整函数 bvp4c | `--timeout-ms 120000` | **63.64s / 56.00s** 两次 | 0 |
| 对比 00:24:45 那次 | `--timeout-ms 120000` | **15.79s** | 0 |

负载差约 **3.5–4×**；单例 6.23 / 2.24 / 1.40s（00:24）说明**单例不是问题，整函数批量累计 + 负载才是**。

**已确认**：bvp4c 不是死循环、不是 OOM（44.6MB）、不是算法缺陷。
**推断（当次）**：compare 当次 bvp4c 整函数累计 >30s ⇒ 触发上述链。**依据是机制 + 今晚 124 复现，不是当次退出码**——当次退出码**结构性丢失**（`run()` 只存 `crashed = status !== 0` 布尔，不存 `status`；`last-run.log` 每次 `openSync(...,"w")` 覆盖）。
**处置措辞**：「bvp4c 的 2 个 FAIL 由 30s 内建超时链导致，可归零，依据是机制 + 复现」，**不写「真实失败数归零」**。

### R4b. CRASH 的普遍性（7 次）与「2728 passed 要不要打折」

`compare.log` 中 `CRASH -> case-by-case` **共 7 次**，`TIMEOUT (…)` 标签 **0 次**：

```
#11  allmargin [.......]    #143 bvp4c        [HH.....]   #302 ga           [.......]
#25  margin    [.......]    #148 bvpxtend     [......]    #305 simulannealbnd [.......]
#26  minreal   [.......]
```

- **CRASH 是普遍现象**（7 个函数整函数跑被 CLI 30s 掐断），不是 bvp4c 个体问题。
- 但**只有 bvp4c 的重跑出现 `H`（2 例）**；其余 6 个函数的重跑标记全为 `.`（7 例均成功）。日志全域 **`C`（真崩溃）= 0**。
- **判定是否失真取决于重跑标记，不取决于整函数是否 CRASH**：整函数被掐后 runner 逐用例各起独立进程重跑，标记 `.` ⇒ 每条用例都产出了真实数值，其 PASS/WARN/KNOWN 判定**不因整函数 CRASH 而失真**，只是测法从「整函数一次跑」降级为「逐例单进程」。真正无结果的只有 `H`/`C`。
- ⇒ **「2728 passed」不需要打折**；被超时链污染的只有 **bvp4c 的 2 例**。

**测法降级表（7 个 CRASH 函数全列，含 RNG 等价性判断）**

| # | 函数 | 重跑标记 | 是否随机相关 | 测法等价性 |
|---|---|---|---|---|
| 11 | `allmargin` | `.` | 否 | 等价 |
| 25 | `margin` | `.` | 否 | 等价 |
| 26 | `minreal` | `.` | 否 | 等价 |
| 143 | `bvp4c` | `HH` | 否 | **失真（唯一）** |
| 148 | `bvpxtend` | `.` | 否 | 等价 |
| 302 | `ga` | `.` | **是** | 降级 + RNG 状态与整函数跑不同 |
| 305 | `simulannealbnd` | `.` | **是** | 降级 + RNG 状态与整函数跑不同 |

> 随机相关两条的依据：`ga`/`simulannealbnd` 的输出依赖 RNG 流位置。整函数批量跑时所有用例**共享一条 RNG 流**；逐例重跑是**每次新进程、RNG 从默认种子重启、无 JIT 预热**。因此「重跑成功」只证明「在新 RNG 状态下该用例通过」，**不能与整函数一次跑通的结果直接并列**。此风险与 `gaps.md` 11.1「RNG 顺序耦合」同一件事，两种测法各暴露一次。

**CRASH 函数群的判定交集（直接解析当次固化报告 `toolbox-report.2026-12-07-baseline.md`，sha256 `4224E663…`）**

解析自校验：PASS 2728 / FAIL 2 / KNOWN 275 / SKIP 52 与汇总表逐项吻合（WARN 数到 152，多出的 1 条是「判定口径」表内的 WARN 行本身，案子级 151）。

| 函数 | PASS | FAIL | WARN | KNOWN | SKIP |
|---|---|---|---|---|---|
| `allmargin` | 2 | 0 | 0 | **5** | 0 |
| `margin` | 2 | 0 | 0 | **5** | 0 |
| `minreal` | 2 | 0 | 0 | **5** | 0 |
| `bvp4c` | 5 | **2** | 0 | 0 | 0 |
| `bvpxtend` | 6 | 0 | 0 | 0 | 0 |
| `ga` | 2 | 0 | 0 | **5** | 0 |
| `simulannealbnd` | 2 | 0 | 0 | **5** | 0 |
| **合计** | **21** | **2** | **0** | **25** | 0 |

⇒ **KNOWN ∩ CRASH = 25**（占 275 的 9.1%）、**WARN ∩ CRASH = 0**、**FAIL ∩ CRASH = 2**。

> **口径限定（必须与表同读）**：这 25 条 KNOWN 均为 `!tl.ok && kernelLimit(tl.error)`（K2 标量 `x(:)` / K21 同类引擎限制），本质是**引擎没算出来 → 未验证**，**不是「算出来但与 MATLAB 不同」的已裁定差异**。因此只能说「分类稳定、可复现、不是侥幸通过」，**不能说「已验证为已知差异」**。**25 条不计入已裁定差异；后续 275 KNOWN 的 K-SER / K-FUNC 拆分口径不变**（不得用 `275 − 25 = 250` 去当「已知差异」数）。
> 同理，`ga`/`simulannealbnd` 各 2 条 PASS 共 4 条是在**降级测法**（逐例单进程、RNG 重新播种）下得到的数值，**不得与确定性函数的 PASS 混在同一列而不加标注**。

**另两处口径写死**：

1. **WARN 152 vs 案子级 151**：正文汇总表写 151，是案子级；解析时若把「判定口径」表格里那一行 `| WARN | 非缺陷性差异… |` 也算进去会得到 152。**多出的 1 条是口径说明表头行本身，不是用例**。
2. **SKIP 52 的构成（按 runner 的 `GRAPHICS_RE` 复核，非照抄旧结论）**：

   | 构成 | 条数 | 涉及函数 |
   |---|---|---|
   | 绘图用例被排除（MATLAB 图形栈不可用：向日葵虚拟显卡 OrayIddDriver，一建图即 Access Violation） | **24** | `pspectrum` 5、`pzplot` 5、`anova2` 5、`bode` 3、`bodemag` 3、`nichols` 3 |
   | 函数级无 MATLAB 对应（`matlab:false`：无可对比实现/未授权/API 子集差异） | **28** | `istft` 5、`btri` 5、`imnoise` 5、`maxNumCompThreads` 5、`stft` 4、`kalman` 4 |
   | **合计** | **52** | |

   **上表 24/28 是当次运行的事实**：这 52 条是当次 runner 用 `GRAPHICS_RE` 实际筛出来的，24+28 是这台机器当次执行的分法，报告以此为准。
   > 另按 case-classification 的函数级口径统计为 **19 绘图排除 / 33 函数级 `matlab:false`**，总数同为 52；两种数法分母与判定单位不同（用例代码命中正则 vs 函数标记），**不可混用**，待与 toolbox-lead 对齐后择一。

   **根因（比数字本身重要）**：`GRAPHICS_RE` 命中的用例本在 `matlab:true` 候选里，被剔除后置 `c.matlab = false`，因此**「绘图排除」与「函数级 `matlab:false`」在数据模型上不是互斥枚举** —— 这就是两种数法结果不同的根因。不写这条，下一个人拿 19 去和 24 对，会以为谁算错了。

- **诚实边界**：该结论依赖「runner retry 标记完整」。当次报告本体**已固化**（`target/toolbox-tests/toolbox-report.2026-12-07-baseline.md`，765 594 B，mtime 00:26:15，sha256 `4224E6639E8C95D5C8BB7096837F67B64078F93E2B74ABA46E92BF792A76257F`，另有副本在 `docs/review/logs-2026-12-06-baseline/`），但 `git status` 显示 `docs/testing/toolbox-report.md` 为 `D`（被 runner「失败即归档」搬走，02:06 又有一轮写回同名文件）→ **单点路径不可靠，报告必须带时间戳 + sha 固化**。

### R4c. 本轮暴露的证据管理缺陷（已转 toolbox-lead）

1. 报告单点覆盖：`docs/testing/toolbox-report.md` 被后续运行归档/覆盖 → **我们这轮的报告已丢失**。应落 `docs/testing/reports/toolbox-report-<yyyymmdd-HHMMSS>.md`。
2. `last-run.log` 单文件覆盖写 → 被掐进程的 stderr 事后不可取。
3. `run()` 不保存退出码 → 无法事后区分 124 与真崩溃。
4. `target/toolbox-tests/tl/*.m` 每轮整体重写 → 无法用脚本 mtime 还原执行时刻。
5. 硬要求：runner 落 `{name, status, elapsed}` + 每例 final status + `H`/`C` 原因码。

### R5. cargo test 段

- **test-full（00:22:00–01:24:12，`cargo test --workspace -j 2`，EXIT=101，3704s）**：**注意 —— 不带 `--no-fail-fast` 时 cargo 在第一个失败 target 处直接中止**，因此只跑了 4 个 target：
  | target | 结果 | 耗时 |
  |---|---|---|
  | `tensorlab` bin unit | 0 passed / 0 failed | 0.07s |
  | `tl-cli` `tests/cli.rs` | **14 passed / 0 failed** | 17.99s |
  | `tl-commands` lib unit | **11 passed / 0 failed** | 102.02s |
  | `tl-commands` `tests/adversarial.rs` | **10 passed / 1 FAILED** | 119.96s |
  → 该轮**不是全量**，`tl-kernel` / `tl-interpreter` / `tl-types` / `tl-desktop` / `tl-mcp-server` / `xtask` 等 target 从未执行。
- **test-nff（01:25:07 起，`cargo test --workspace --no-fail-fast -j 2`）**：全量，结果见 §R6。

### R6. test-nff 结果（**部分覆盖：手工跑已完成链接的 target**）

nff（`cargo test --workspace --no-fail-fast -j 2`，pid 9884，01:25:07 起）到 03:30 仍未出第一行 `test result:`：全量 rebuild 期间被另一个 `cargo build -p tl-cli`（numeric，pid 9576，01:38:18 起）以 **744.7% CPU / 1 个 rustc 单进程占 ~7.4 核**压住，可用内存一度只剩 **2.9GB / 15.9GB**，我的两个 `link.exe` 只有 **2.1% / 1.6%** 占用（60 秒双点采样，03:01:17→03:02:17）。杀毒（MsMpEng/DefenderCoreService/SearchIndexer）与 System 同窗口 **Δ=0.0s**，F: 盘剩 584.5GB —— **不是杀毒、不是磁盘**。

按 leader 裁决，**不杀 nff、改手工执行已完成链接的测试二进制**（`--test-threads=1`），以便在等待期拿到真实 pass/fail。

#### R6.1 【绿】在 mixed 树上**仍然成立**的 test 证据（单列，勿与 `%g` 失败混表）

| target（deps 内二进制） | exit | 结果 | 耗时 | 备注 |
|---|---|---|---|---|
| `timeout_stop-1ffef69f802bd12c.exe` | 0 | **3 passed / 0 failed** | 1.53s | — |
| `classdef_path-034a2fc43fc98549.exe` | 0 | **2 passed / 0 failed** | 0.75s | 用 03:08:58 relink 后的最终产物复跑（02:48 那版先跑也是 2 passed，但当时 link 仍在写，不采信） |
| `gui_smoke-c44d338b7c5a0199.exe` | 0 | **1 passed / 0 failed** | 42.07s | desktop 侧 GUI 冒烟 |
| `k41_anonymous_multioutput-67e637cdfb3cc477.exe` | 0 | **3 passed / 0 failed** | 35.46s | 03:35:49 relink 后（171.9MB）才跑成；前两次因 exe 被在飞 link 锁定，重试 10 次后解锁 |
| `tensorlab_desktop-9d2d1471a45ab020.exe` | 0 | 0 tests（空 target） | 0.00s | — |

**这一批合计 9 个测试用例全绿**，是本轮**唯一一批「在混合树上仍然成立」的 test 证据**。它们证明的是：当前树（含 K2 补丁 + 部分 `.m` 已修）在这些 target 上**无回归**；不证明其它 target、也不证明 `%g` 已修。

#### R6.2 【红】`k2_scalar_colon`：1 passed / 7 failed —— 红因是 `%g`，不是 K2

| target | exit | 结果 | 耗时 |
|---|---|---|---|
| `k2_scalar_colon-6790a2830333df1a.exe` | **101** | **1 passed / 7 failed** | 30.26s |

**覆盖范围（必须与结论同读）**：
- 手工跑**得到结果**的 target：**6 个**（5 个有测试 + 1 个空）：`timeout_stop`、`classdef_path`、`gui_smoke`、`k41_anonymous_multioutput`、`tensorlab_desktop`(空)、`k2_scalar_colon`。其中 **5 绿 / 1 红**（红 = `%g`）。
- **可跑但未跑成**：`workspace_persistence-3b23e7c052dfce4f.exe`（03:38:00 链接、03:42:43 relink 到 268MB）**exe 一直被在飞的 `link.exe` 锁住**，03:40–03:46 共 **10 次重试**全部失败（`Start-Process`：另一程序正在使用此文件）⇒ **按"未覆盖"计，不按失败计**。同类情况先在 `k41` 出现（03:26–03:30 五次失败），03:40 后才解锁跑成。
- **未覆盖**：`tl-cli`（`cli.rs`）、`tl-commands`（`lib` + `adversarial.rs`）、`tl-kernel` 主 target、`tl-toolbox`、`tl-interpreter`、`tl-jit`、`tl-mcp-server`、`workspace_persistence`、`k13_*`/`k28_*`/`k36_*`/`engine_contract`/`mex_probe`/`sicpvt`/`mcptd...` 等其余 target —— nff 未编到。deps 里虽有 22:xx/01:1x 的旧二进制，但**不代表当前树，一律不拿来充数**。
- **只能称「6 个 target 有结果 / N 未覆盖」**，**不得称「全量 test 通过」**，也不得把 R6.1 的 5 绿当作"整体健康"、把 R6.2 的 1 红当作"整体有病"。
- **环境差异**：手工跑没有 cargo 的统一调度与 cargo 注入的环境变量；`--test-threads=1` 与 cargo 默认并行不同 —— 若后续出现只在手工跑复现的失败，须按并行/串行差异另判。

**⚠️ `k2_scalar_colon` 后续会变绿，但那个绿不代表 `%g` 修好了**（leader 要求写死，防误读）：numeric 已把该测试文件的打印从 `%g` 换成 `%d`（断言值仍取 MATLAB 真值，且全是整数），所以该 target 重跑**会是绿的**；**但 `%g`/`%.17g` 打尾点的实现缺陷依旧存在，且当前没有任何测试覆盖它**。⇒ 任何人看到 `k2_scalar_colon` 绿，**不得据此认为 `%g` 已修复或已回归覆盖**；`%g` 的验证要看 `TL-FIX-PRINTF-G` 自己的用例。

**layers 段（保留，低成本）**：直接用已构建的 `target\debug\xtask.exe layers`（不触发 cargo 锁、不参与构建竞争）：
```
xtask layers: OK (13 manifests, 54 dependency edges checked)
crates: tl-cli, tl-commands, tl-desktop, tl-interpreter, tl-jit, tl-kernel, tl-linalg,
        tl-mcp-server, tl-mesh, tl-mex, tl-parser, tl-toolbox, tl-types
layering invariants hold
```
`exit=0`，用时 2.3s。日志 `C:\Users\admin\AppData\Local\Temp\tl-gates\layers-rest.log`。

**`k2_scalar_colon` 7 条失败：不是 K2 没修好，是 `fprintf('%g')` 打尾点**（这是本轮最有价值的一条）
- 断言模板 `fprintf('%s %d %d %g\n', class(v), size(v,1), size(v,2), v)`，期望 `"double 1 1 5"`（MATLAB 真值），实际 `"double 1 1 5."`；7 条失败全是同一形状（值/类/形状都对，只多一个 `.`），见 `k2_scalar_colon.rs:53/78/97/143`。
- **用 pre-K2 副本 `target\artifacts\tensorlab-ac7ff940-20261207-003901.exe`（00:39:01）实测，缺陷早已存在**：`fprintf('%g',5)`→`5.`（MATLAB `5`）；`fprintf('%d',5)`→`5` ✓；`fprintf('%.17g',0)`→`0.0000000000000000`（MATLAB `0`）；`disp(5)`→`5` ✓（`disp` 走另一条路）。
- ⇒ **断言正确、实现有缺陷**；K2 侧补丁版 `x(:)` 已不再报 `Slicing only supported on tensors`（pre-K2 同脚本报，exit 1）。
- **影响面**：`tests/toolbox_compare.mjs` 的 `parseOutput` 用 `Number(...)` 解析，`"5."`→`5` ⇒ **不污染 toolbox 数值对拍**；影响限定于 K2 canary 断言、逐字比对 fprintf 文本的用例、人眼可读输出。
- 归口：`fprintf`/`sprintf` 的 `%g` 族格式属 L3–L5（runtime-lead）；已同步 numeric-core-lead（K2 canary 作者）与 leader，**我不改他人的测试也不改格式化实现**。

**证据留存**：每 target 的完整 stdout/stderr 在 `C:\Users\admin\AppData\Local\Temp\tl-gates\manual\<target>.log`（含 `.err`）。nff 本体继续跑，出 `test result:` 后本节按全量结果替换。

### R7. 唯一真 FAIL 的定性：K13（已登记缺陷），不是 L7 算法

`batch_optimizers_track_a_second_target`（`crates/tl-commands/tests/adversarial.rs:204`）panic 于 `assert_ok`：

```
batch optimizers: unexpected error: Some("minus: array sizes are not compatible for broadcasting:
broadcast: non-singleton dimension mismatch (dimension 1: 2 vs 3)")
```

定性结论：**K13 目录级函数解析污染（错绑）**，归口 **L0–L2 内核**（`docs/gaps.md` K13 / `kernel-notes.md` §25，canary `k13_isolation_canary`）。决定性隔离：`toolbox/optim_batch/ga.m` 原样复制到脚本同目录 → `GA_SAMEDIR OK 3.60952e-6 -9.24721e-5`（正确解），留在 `optim_batch` 就错绑。完整证据 `docs/review/2026-12-07-K13-batch-optim-fail-定位.md`。

**门禁口径**：在 K13 修复或 `optim_batch` 拆目录落地前，该测试登记为 **KNOWN-K13**，不计入「未定性 FAIL」，也不得被当成 flaky 反复重跑。

### R8. 测量方法学缺口（本轮自己承认的）

1. compare 所用二进制 **sha256 缺失**（当时未固化副本），只能靠 mtime 推断。
2. compare 运行期间工作树被改（4 个 `.m`），**该段内部不一致**。
3. test-full 因缺 `--no-fail-fast` **只跑了 4 个 target 就中止**，曾被误读为「全量只有 1 个失败」。
4. 两个指纹（REST_START dirty=58 / `167e4769…`，REST_END dirty=59 / `4e630eb1…`）说明树在测量中持续漂移。
5. 已落盘治理规则：`docs/testing/artifact-freeze.md`（门禁前固化 exe → 报告只引用副本 sha；**`--out-dir` 才是 target 归属唯一硬证据**）。

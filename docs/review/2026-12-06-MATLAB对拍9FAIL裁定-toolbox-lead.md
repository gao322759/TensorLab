# 真 MATLAB 对拍 9 个 FAIL 逐条裁定与修复（ga / simulannealbnd）

- 作者：toolbox-lead
- 日期：2026-12-06 初稿 / 2026-12-07 回填基线（`TL-GATE-BASELINE` 完成后按其实测口径补写 §12；本文结论范围已按其"compare 未完成"收窄）
- 对象：`tests/toolbox_cases/optimization.json` 中 `ga` / `simulannealbnd`（裁定基线各 7 例；本轮各追加 1 条 `lb==ub` 守护用例后为 8 例，见 §8.1）
- 结论：**9 个 FAIL 全部消解**——8 条转 PASS，1 条（`ga-b4`）转 KNOWN（内核缺陷 K2）；另修掉 2 条 WARN（a7 边界校验）
- 结论范围（**必须带上**）：本文所有 PASS/FAIL 数字仅覆盖 **optimization 的 14 例实测矩阵**；**全量对拍尚未完成**（基线 compare 的 MATLAB 侧跑到 9/16），因此本文**不构成**"全量对拍 FAIL=0"，见 §12
- 变更范围：仅 L7 `toolbox/optim_batch/`，**未碰内核**、未改用例断言、未删用例

> ## ⚠ 读前必看（决定"9 FAIL 清零"是什么意思）
>
> 这 9 条用例在 `tests/toolbox_cases/optimization.json` 中全部标记 **`"matlab": false`**，即**没有 MATLAB 参考值**（旧报告 MATLAB 值列即 `N/A`；`ga`/`simulannealbnd` 是随机/迭代算法，MATLAB 侧结果依赖 RNG 与默认参数）。
>
> 所以这 9 条 FAIL 的失败性质是 **"TensorLab 按 MATLAB 语义跑不起来"（报 `Not enough input arguments.`）**，**不是"数值与 MATLAB 不一致"**。相应地，"9 FAIL 已清零"的真实含义是 **"9 个用例从跑不起来变成能按 MATLAB 语义跑起来"**，**不是**"数值上对齐了 9 个函数"。
>
> 任何后续引用（门禁报表、发布说明、进度汇报）都必须带上这一句限定：**`matlab:false` ⇒ 判定依据是"能否按语义跑通 + 无异常告警"，不是数值一致性**。
>
> **范围限定（2026-12-07 回填）**：本文所有 PASS/FAIL 数字**仅覆盖 optimization 的 14 例实测矩阵**；全量对拍**尚未完成**（基线 compare 的 MATLAB 侧只跑到 9/16），本文**不构成**"全量对拍 FAIL=0"。详见 §12。

> ## 📌 口径更新（2026-12-07 00:22，全量对拍已跑完）
>
> 全量 compare 已完成（旧编号集 **3208 用例**，MATLAB 侧 16 批全跑完，exit=1，2052 s）：
>
> ```
> 2728 passed, 2 failed, 151 warn, 275 known, 52 skipped
> ```
>
> （合计校验：2728+2+151+275+52 = **3208** ✓，确认就是本文所处的同一用例集。）
>
> **当期两条 FAIL 只有 `bvp4c-normal-1` / `bvp4c-normal-2`**（TensorLab 超时 >30 s，MATLAB 侧 ok），**与 ga / simulannealbnd 无关**。
>
> ### 由此对本文的三点界定
>
> 1. **本文裁定的 9 条，其 FAIL 状态来源于 12-04 旧报告**。在当前全量对拍中，这 9 条**不再计为 FAIL**（落入 WARN / KNOWN 桶；本文 14 例实测为 PASS 12 / KNOWN 2 / WARN 0）。所以"**9 FAIL 消解**"应读作"**历史 FAIL 列表已不成立**"，**不是**"当期对拍还剩 9 个要修"。
> 2. **本文的实际工作仍然成立且有价值**：① "旧证据作废"这条现在被全量对拍**彻底证实**（当期不再有这 9 条 FAIL）；② a7 的 `lb>ub` 校验缺失是**真缺陷**，修复与 4 条反向 guard 用例**保留、不回退**（它们是独立于 FAIL 计数的真实价值）；③ §11 三项可比性风险（RNG 顺序耦合 / ID 位移 / vendor 补丁未追踪）**与当期 FAIL 数无关，全部有效**。
> 3. **严禁把"9 FAIL 消解"与"全量 2 FAIL（bvp4c）"混读**：前者是**历史列表的清理**，后者是**当期真实剩余缺陷**，两者不是同一维度（时间维度 vs 当期状态；optimization vs bvp4c）。

---

## 0. 一句话结论

旧报告里那 9 条 FAIL 的失败原文全部是 `Not enough input arguments.`，根因是 `arguments` 块默认值未生效（L3 侧）与内核切片限制 K2，**不是** ga/simulannealbnd 的算法或数值问题（这 9 条 `"matlab": false`，**没有 MATLAB 参考值可比**，见文首"读前必看"）；旧证据已随用例改动而失效。当前二进制对**本文 14 例矩阵**复核：FAIL 0、WARN 0（**全量对拍尚未完成**，见 §12，不得读成"全量 FAIL=0"），另修掉 lb>ub 静默接受（a7）。

---

## 1. 旧证据作废声明（必读）

| 项 | 事实 |
|---|---|
| 旧报告 | `docs/testing/toolbox-report.md`，生成时间 **2026-12-04 08:23:08**（712,259 B）。**注**：该文件现已不在 `docs/` 下——门禁重跑会把上一份报告改名为 `target/toolbox-tests/toolbox-report.prev.md`（同名同大小同时间戳，已核对），本文引用的即是这份 `prev` |
| 用例文件改动时间 | `tests/toolbox_cases/optimization.json`，**2026-12-04 18:52:44** |
| 时间关系 | 旧报告比用例改动早 **10 小时 29 分**，其记录的调用形式已不是现行用例 |
| 旧报告原文（例） | `\| ga-normal-1 \| normal \| fun=@(x) sum((x-[1;2]).^2); [x,fval]=ga(fun,2); \| error: Not enough input arguments. \| N/A \| **FAIL** \| TensorLab 报错：Not enough input arguments. \|` |
| 现行用例（例） | `fun=@tl_testobj_quad2; [x,fval]=ga(fun,2,[],[],[],[],[],[],[],[]);`（10 参显式） |

**作废理由**：① 旧报告的用例文本与现行用例文件不一致（调用参数个数不同）；② 旧的失败原文 `Not enough input arguments` 在当前二进制上已不可复现（见 §4）；③ 旧报告的判定依赖一个已被替换的可执行文件（生成于 12-04，当前二进制 mtime 为 2026-12-06 23:32:50）。
因此**本裁定不引用旧报告的失败结论作为现状依据**，仅把它作为"9 条 FAIL 的出处"记录在案。

---

## 2. 判定口径与一个重要限定

9 条用例在 `optimization.json` 中均标记 `"matlab": false`（`ga` / `simulannealbnd` 属随机/迭代算法，结果依 RNG 与默认参数变化，不做 MATLAB 数值比对；旧报告的 MATLAB 值列即显示 `N/A`）。

因此这 9 条的判定依据是**TensorLab 侧能否按 MATLAB 语义正确运行**，而不是"与 MATLAB 数值是否相等"。这一点必须写明，否则"真 MATLAB 对拍 9 FAIL"会被误读成"数值不一致"。

判定规则（`tests/toolbox_compare.mjs`）：
- `kind=abnormal` 且 TensorLab 报错 → PASS；不报错 → WARN
- `kind!=abnormal` 且 TensorLab 报错 → FAIL
- 错误消息命中 `Slicing ... only supported on tensors` → KNOWN（映射到内核缺陷 K2）

---

## 3. 9 条逐条裁定

| # | 函数 | 用例 ID | 旧报告证据原文 | 裁定类别 | 根因 | 处置 | 复核结果（2026-12-06） |
|---:|---|---|---|---|---|---|---|
| 1 | `ga` | `ga-normal-1` | `error: Not enough input arguments.` / FAIL | **A（TensorLab 缺陷，非 L7）** | `arguments` 块默认值未生效（L3 解释器侧，归属核查见 §3.1） | 已由运行时侧修复；用例改为 10 参显式 | PASS `x=0.99582 2.00006 fval=1.74487e-5` |
| 2 | `ga` | `ga-normal-2` | 同上 | A（同上） | 同上 | 同上 | PASS `x=1.0002 2 fval=3.81098e-8` |
| 3 | `ga` | `ga-normal-3` | 同上 | A（同上） | 同上 | 同上 | PASS `x=0.99751 1.99803 2.99968 fval=1.01745e-5` |
| 4 | `ga` | `ga-boundary-4` | 同上 | **A（根因在内核 K2）** | `nvars=1` 时对 `pop(i,j)` 的标量切片赋值触发内核限制 | **登记为内核缺陷 K2，L7 不绕过、不打补丁**（见 §5） | KNOWN `Slicing assignment only supported on tensors or string arrays` |
| 5 | `ga` | `ga-boundary-5` | 同上 | A（同上 #1） | `arguments` 默认值 | 已修复（运行时） | PASS `x=1 1 fval=1` |
| 6 | `simulannealbnd` | `sa-normal-1` | 同上 | A（同上 #1） | 同上 | 同上 | PASS `x=0.98847 2.01955 fval=0.00052` |
| 7 | `simulannealbnd` | `sa-normal-2` | 同上 | A（同上 #1） | 同上 | 同上 | PASS `x=0.99842 2 fval=2.48627e-6` |
| 8 | `simulannealbnd` | `sa-normal-3` | 同上 | A（同上 #1） | 同上 | 同上 | PASS `x=1.01182 2.03475 3.08429 fval=0.00845` |
| 9 | `simulannealbnd` | `sa-boundary-5` | 同上 | A（同上 #1） | 同上 | 同上 | PASS `x=1 1 fval=1` |

**统计：A 类 9 条（其中 8 条根因 L3 `arguments` 默认值、1 条根因内核 K2），B 类 0 条，C 类 0 条。**

### 3.1 `arguments` 默认值"已由运行时侧修复"的归属核查（Leader 追问项）

| 项 | 结论 |
|---|---|
| 触发点（现二进制已不再命中） | `third_party/runmat/runmat-vm/src/interpreter/dispatch/mod.rs:473–478`：加载 `missing_input_slots` 中的槽位时报 `Not enough input arguments.`；默认值被填上后该分支不再进入 |
| `git log --since=2026-12-01` | **只有 1 个提交**：`64ac33b`（2026-12-03 15:33:41，作者署名 `TensorLab`），内容是整体 vendor `third_party/runmat @ a26ec81` + 本地补丁（K34/K41/P3-P6） |
| `git log --all --grep=arguments` | **0 命中**（无针对该缺陷的独立提交） |
| `third_party/runmat/PATCHES.md` | 无 `arguments` 相关补丁条目 |
| 归属判定 | **来源 = HEAD `64ac33b` 的 Vendor 升级一揽子带入；改动者未知（无独立提交、无 PATCHES 条目），不能归属到任何具体成员** |

**诚实限定**：12-04 那次失败也可能来自"当时本地构建与 HEAD 不一致"（工作区存在未提交改动），因此不能断言"12-04 → 12-06 之间存在一次针对该缺陷的修复"。本文只主张事实：**当前二进制不再触发该分支，且仓库内查不到这条修复的提交归属**。


补充说明两条不在 9 条内但同批复核的用例：
- `sa-boundary-4`（旧报告已判 KNOWN K2，非 FAIL）——现状仍 KNOWN，与旧报告一致。
- `ga-abnormal-7` / `sa-abnormal-7`（原 `abnormal-6`，`nvars=0`、`x0=[]`；ID 位移见 §8.2）——现状 PASS（TensorLab 报 `Index 1 out of bounds (1 to 0)`）。消息质量一般，但属"按预期报错"，未改。

**RNG 说明**：TensorLab 当前 `rand` 在进程内为确定序列，同一批用例重复执行结果**逐位相同**（实测连续 6 次一致）。因此本批复核结果可稳定复现，不存在"跑一次过、再跑一次挂"的随机性。

---

## 4. 修复前后对比（14 例全矩阵）

同一份用例脚本 `target/tmp-9fail/probe4.m`，两次运行：

- **before**：`target/tmp-9fail/probe4.log`，二进制 mtime **2026-12-06 21:39:51**，未含 a7 校验
- **after**：`target/tmp-9fail/probe4-postfix.log`，二进制 mtime **2026-12-06 23:32:50**，含 a7 校验

| 用例 | before | after | 变化 |
|---|---|---|---|
| `ga-n1` | PASS `x=0.99582 2.00006 fval=1.74487e-5` | PASS（逐位相同） | 无 |
| `ga-n2` | PASS `x=1.0002 2 fval=3.81098e-8` | PASS（逐位相同） | 无 |
| `ga-n3` | PASS `x=0.99751 1.99803 2.99968 fval=1.01745e-5` | PASS（逐位相同） | 无 |
| `ga-b4` | ERR `Slicing assignment only supported on tensors or string arrays` → KNOWN | 同左 → KNOWN | 无（K2） |
| `ga-b5` | PASS `x=1 1 fval=1` | PASS `x=1 1 fval=1` | 无 |
| `ga-a6` | ERROK `Index 1 out of bounds (1 to 0)` | 同左 | 无 |
| `ga-a7` | **UNEXPECTED-OK `x=0 0 fval=0`**（静默接受 lb>ub） | **ERROK `lower bounds must not exceed upper bounds`** | **WARN → PASS** |
| `sa-n1` | PASS `x=0.99459 1.97505 fval=0.00065` | PASS `x=0.98847 2.01955 fval=0.00052` | 无（RNG 流位置前移，见下） |
| `sa-n2` | PASS `x=0.99951 2 fval=2.38116e-7` | PASS `x=0.99842 2 fval=2.48627e-6` | 无 |
| `sa-n3` | PASS `x=1.04605 1.96667 3.07944 fval=0.00954` | PASS `x=1.01182 2.03475 3.08429 fval=0.00845` | 无 |
| `sa-b4` | ERR `Slicing only supported on tensors` → KNOWN | 同左 → KNOWN | 无（K2） |
| `sa-b5` | PASS `x=1 1 fval=1` | PASS `x=1 1 fval=1` | 无 |
| `sa-a6` | ERROK `Index 1 out of bounds (1 to 0)` | 同左 | 无 |
| `sa-a7` | **UNEXPECTED-OK `x=0 0 fval=0`** | **ERROK `lower bounds must not exceed upper bounds`** | **WARN → PASS** |

`simulannealbnd` 的数值在两次运行间有差异，**原因已查明**，既不是"内核改动导致 RNG 序列变化"，也不接受用"正常随机波动"一句话带过：

判据（`target/tmp-9fail/probe8.m` / `probe9.m`，日志 `probe8.log` / `probe9.log`）：
- **种子可完全重置流**：`rng(42); a=rand; rng(42); b=rand` → `a==b`（0.6800231656097514）；`rng()` 在 TensorLab 中可用。
- **前序消耗不影响结果**：probe8 = 先跑 3 条完整 `ga`（各消耗数千次 `rand`）→ `rng(7)` → 4 条 sa；probe9 = 直接 `rng(7)` → 同 4 条 sa。两者 17 位有效数字**逐位相同**（如 `sa-n1 x=1.0414062022218915 2.0047370902143333 fval=0.0017369136061389`）。
- **差异的真实来源是本批改动本身**：before 中 `ga-a7` 会**完整跑一次 GA**（消耗数千次 `rand`），after 中 `ga-a7` 在校验处**立即报错、零次 `rand`**；因此排在 a7 之后的 `sa-*` 起跑位置整体前移。
- **反向印证**：`ga-n1/n2/n3/b5` 在 before/after 间**逐位相同**，正因它们跑在 a7 之前、消耗未变。若内核 RNG 真发生变化，ga 侧不可能逐位相同。

**诚实限定**：旧二进制（mtime 21:39:51）已被新构建覆盖，**无法用旧二进制复跑固定 seed 做直接 A/B**；上述结论由两条实测支撑——① 同二进制内改变前序消耗即可复现同类位移；② 设种子可完全重置流。将来若需严格 A/B，应在改动前后各留一份二进制副本。

**结论口径**：`sa-*` 的 before/after 数值差 = **同一脚本内的 RNG 流位置变化（由本批 a7 修复引起）**，**不是回归，也不是内核行为变更**；对拍判定（PASS）不受影响。


**总数变化（14 例）**：before = PASS 10 / KNOWN 2 / WARN 2 / FAIL 0 → after = **PASS 12 / KNOWN 2 / WARN 0 / FAIL 0**。

> 表内 `a6` / `a7` 是本文的行文简写：`a6` = `nvars=0` 异常用例（原 ID `*-abnormal-6`，现 `*-abnormal-7`），`a7` = `lb>ub` 异常用例（原 ID `*-abnormal-7`，现 `*-abnormal-8`）；`b4` / `b5` 分别为 `*-boundary-4`（K2）/ `*-boundary-5`，ID 未变。完整映射见 §8.2。

### 4.1 a7 专项前后对比（你的裁决 #2 要求）

| # | 场景 | 修复前 | 修复后 |
|---:|---|---|---|
| 1 | `ga(fun,2,[],[],[],[],[2;2],[0;0])` | 静默返回 `x=[0;0]` | `error('ga:boundsOrder','lower bounds must not exceed upper bounds')` |
| 2 | `simulannealbnd(fun,[0;0],[2;2],[0;0])` | 静默返回 `x=[0;0]` | `error('simulannealbnd:boundsOrder', ...)` |
| 3 | `particleswarm(fun,2,[2;2],[0;0])` | 静默返回 | `error('particleswarm:boundsOrder', ...)` |
| 4 | `patternsearch(fun,[0;0],[],[],[],[],[2;2],[0;0])` | 静默返回 | `error('patternsearch:boundsOrder', ...)` |
| 5 | `ga` 合法 `lb==ub=[1;1]`（定值变量） | 正常 `x=1,1 fval=1` | **不变**，仍 `x=1,1 fval=1` |
| 6 | 既有正常用例 `ga-b5` | `x=1,1 fval=1` | **不变** |
| 7 | 既有正常用例 `sa-b5` | `x=1,1 fval=1` | **不变** |

证据：`target/tmp-9fail/probe5.m` / `probe5.log`。校验用**严格大于**（`any(lo > hi)`），`lb==ub` 保持合法，未放宽任何既有判据。

---

## 5. K2 登记（内核缺陷，转 numeric-core-lead）

| 项 | 内容 |
|---|---|
| 缺陷编号 | **K2**（沿用既有编号） |
| 现象 | `Slicing assignment only supported on tensors or string arrays`（`ga-b4`）/ `Slicing only supported on tensors`（`sa-b4`） |
| 触发 | `nvars=1` / `x0` 为标量的情形下，对标量做二维切片赋值（如 `pop(i,j) = v`、`cand(k) = v` 于 1×1 矩阵） |
| 影响用例 | `ga-boundary-4`、`simulannealbnd-boundary-4`（后者旧报告已为 KNOWN） |
| 本轮处置 | **不在 L7 绕过、不打补丁、不降级为 WARN**；按 KNOWN 记录，等内核修复 |
| 归属 | 内核（L2/L3 切片语义），非 L7 |

---

## 6. 并发污染留痕（不删）

- 观测：`%TEMP%` 在 23:00–23:16 持续新建 `tl-gui-*`（另见 21:56 / 22:03 的 `playwright-artifacts-*`），说明复核窗口内机器上有其他 TensorLab 进程在跑。
- 异常：本人探针共运行 **7 次**，其中**首次 1 次**出现无法复现的异常——`ga` 内部报 `minus: array sizes are not compatible for broadcasting ... (dimension 1: 2 vs 3)` 与 `2x1`，随后 **6 次连跑全部稳定通过**。
- 定性与处置：**未定性**，保留记录，不因"后 6 次稳定"而删除。可能原因（未验证）：并发进程写同名临时资源、或首次运行的编译/缓存路径差异。
- 影响面：本裁定的所有结论均以**修复前后各一次完整矩阵 + a7 专项 7 项**为证据，且 `ga` 侧两次逐位一致，未受该异常影响；但若将来出现同类间歇性错误，应先排除并发因素再归因代码。

---

## 7. "m 源文件运行时挂载，改动无需重编译"的理由说明

任务原本预留了"编译验证"一步，经核实**不需要**，依据四类：

1. **代码路径**：`crates/tl-kernel/src/lib.rs` 的 `Engine::new()`（L73）调用 `mount_toolbox()`（L84–110），后者枚举 `toolbox/` 子目录并拼出 `addpath('<dir>');` 的 **m 源码字符串**交给解释器执行；函数体由解释器按路径在调用时解析。
2. **无内嵌机制**：`crates/**/*.rs` 全量搜索 `include_str!` / `include_bytes!` / `include_dir!` / `rust_embed` → **0 命中**；`crates/*/build.rs` → **不存在**。
3. **发行物是外部资源目录**：`dist/tensorlab-0.3.0-windows-x64/toolbox/optim_batch/ga.m` 存在，打包为整目录分发。
4. **行为级反证**：二进制 mtime = **2026-12-06 23:32:50**，而 4 个 `optim_batch/*.m` 的改动落在 **23:37 之后**（`ga.m` SHA-256 = `2211E8A1180C49299DF0E11DF8752C00D7251A0F89A014D2397BD7B8ABD11CB7`）；23:39 用**这个早于改动的二进制**跑出了新的 `boundsOrder` 报错 ⇒ 未重建即生效。

**诚实的限定（务必保留）**：`toolbox_dir()` 的兜底分支使用 `env!("CARGO_MANIFEST_DIR")`，那是一个**编译期固化的路径字符串**，不是文件内容；仓库挪位会让该兜底失效。它只影响"启动时去哪里找 `toolbox/`"，不影响"内容是否内嵌"。

因此：**a7 改完即生效，编译验证一步删除**；本裁定的全部证据均为真二进制实跑。

---

## 8. 变更清单与校验值

| 文件 | 改动 | SHA-256 |
|---|---|---|
| `toolbox/optim_batch/ga.m` | 加 `any(lo>hi)` 校验（插入于上界展开之后、种群初始化之前） | `2211E8A1180C49299DF0E11DF8752C00D7251A0F89A014D2397BD7B8ABD11CB7` |
| `toolbox/optim_batch/simulannealbnd.m` | 同上 | `E6143D996FCD57EC05592AC1B95F62DEE71A078401D243F355645718C9216D17` |
| `toolbox/optim_batch/particleswarm.m` | 同上（同类缺陷，Leader 授权同批） | `2685258F88FBD78405E08ED62FE96164847AA927B48DF4E8B8B470E4B8852A28` |
| `toolbox/optim_batch/patternsearch.m` | 同上 | `62812A296DC94E3B5FD9396B90A367B1920B1CF15681FFD2518C7388B3AD9861` |

算法出处（沿用各文件头，未改）：
- `ga`：Holland, *Adaptation in Natural and Artificial Systems*, 1975（实数编码 GA，锦标赛选择 + 混合交叉 + 高斯变异 + 精英保留）
- `simulannealbnd`：Kirkpatrick, Gelatt & Vecchi, *Science* 220, 1983（几何降温 + Metropolis 接受）
- `particleswarm`：Kennedy & Eberhart, *Proc. IEEE ICNN*, 1995（全局最优 PSO + 惯性权重）
- `patternsearch`：Hooke & Jeeves, *J. ACM* 8(2), 1961（逐坐标探索移动 + 步长减半）

### 8.1 用例文件改动（Leader 批准的 a7 反向守护用例）

| 文件 | 改动 | 校验 |
|---|---|---|
| `tests/toolbox_cases/optimization.json` | 4 个函数的 `boundary` 各追加 1 条 `lb==ub`（定值变量）用例 | `ConvertFrom-Json` 解析 OK；`optimization.json` 70 → **74**，全量 `tests/toolbox_cases/*.json` 3208 → **3212** |

追加的用例原文：

```
ga               fun=@tl_testobj_quad2; [x,fval]=ga(fun,2,[],[],[],[],[1;1],[1;1],[],[]);
particleswarm    fun=@tl_testobj_quad2; [x,fval]=particleswarm(fun,2,[1;1],[1;1]);
patternsearch    fun=@tl_testobj_quad2; [x,fval]=patternsearch(fun,[0;0],[],[],[],[],[1;1],[1;1]);
simulannealbnd   fun=@tl_testobj_quad2; [x,fval]=simulannealbnd(fun,[0;0],[1;1],[1;1],[]);
```

实跑证据（`target/tmp-9fail/probe10.m` / `probe10.log`）：4 条全部 `x=1. 1. fval=1.`，确定、无报错 ⇒ 校验写成 `any(lo>hi)` 没有误伤合法的 `lb==ub` 定值变量情形。

**未改动**：任何内核 crate、`docs/parity-base-matlab.md`（一字未动）；9 条历史用例的用例原文与断言未动（本次只追加，不删不改）。

### 8.2 用例 ID 位移（追加用例的副作用，必须披露）

`tests/toolbox_compare.mjs` 的 ID 生成是**按函数一个跨 kind 递增的 `seq`**（L154–158：`id = ${fn.name}-${kind}-${seq}`）。因此在 `boundary` 里追加一条，会让**该函数后续 abnormal 用例的编号整体 +1**：

| 用例内容 | 追加前 | 追加后 |
|---|---|---|
| `nvars=1`（K2 案例） | `ga-boundary-4` | `ga-boundary-4`（**不变**） |
| 二维边界 | `ga-boundary-5` | `ga-boundary-5`（**不变**） |
| **新增 `lb==ub` 守护** | — | `ga-boundary-6` |
| `nvars=0` 异常 | `ga-abnormal-6` | **`ga-abnormal-7`** |
| `lb>ub` 异常（本文 a7） | `ga-abnormal-7` | **`ga-abnormal-8`** |

`simulannealbnd` / `particleswarm` / `patternsearch` 同规则（分别对应 `-boundary-6` 与 `-abnormal-7/-8`）。实体清单见 `target/tmp-9fail/idcheck.mjs` 输出。

**影响提示**：正在跑的基线在 23:33:49 已把用例快照进 `target/toolbox-tests/matlab_cases.m`，那份报告仍用**旧编号**（a7 = `abnormal-7`）；下一次重跑起才有 `boundary-6` 与新 abnormal 编号。引用 ID 时必须说明是哪一版编号，避免"同号不同案"。**完整映射表、FINAL-REGATE 的对照规则，以及由此暴露的三条门禁可比性风险（RNG 顺序耦合 / ID 不稳定 / vendor 补丁未追踪），见 §11。**



---

## 9. 复现

```powershell
# 14 例矩阵（不写报告、不碰 docs）
$env:TENSORLAB_RUN_TIMEOUT_MS='900000'
.\target\debug\tensorlab.exe run .\target\tmp-9fail\probe4.m      # 全矩阵
.\target\debug\tensorlab.exe run .\target\tmp-9fail\probe5.m      # a7 专项 7 项
.\target\debug\tensorlab.exe run .\target\tmp-9fail\probe3.m      # arguments 默认值（2 参调用）
.\target\debug\tensorlab.exe run .\target\tmp-9fail\probe9.m      # rng(7) 基线（无前序消耗）
.\target\debug\tensorlab.exe run .\target\tmp-9fail\probe8.m      # 先耗 ga 三次再 rng(7)，应与 probe9 逐位相同
.\target\debug\tensorlab.exe run .\target\tmp-9fail\probe10.m     # 4 条 lb==ub 守护用例
```

超时放宽说明：`run` 默认 30 s 会截断 ga 批（14 例合计约 108 s），故批跑用 `TENSORLAB_RUN_TIMEOUT_MS=900000`（900 s）。此放宽**仅用于对拍批跑**，与 `run_times_out_instead_of_hanging`（归属 app-ide-lead，目的是证明超时会退出）口径相反，不可混用。

脚本与日志：`target/tmp-9fail/{probe.m,probe3.m,probe4.m,probe5.m,probe8.m,probe9.m,probe10.m}`、`{probe4.log,probe4-postfix.log,probe5.log,probe8.log,probe9.log,probe10.log}`。

---

## 10. 未决与后续

1. **基线重跑回填**：**已完成，见 §12**。结论：基线 compare **未跑完**（MATLAB 侧 9/16），**FAIL 数无结论**；因此本文的 FAIL=0 仅覆盖 optimization 14 例，不能外推为全量。基线快照（`target/toolbox-tests/matlab_cases.m`，23:33:49）不含本轮追加的 4 条守护用例，其分母是 3208 + 旧编号；3212 口径要等下一次重跑才体现。
2. ~~a7 反向守护建议（未实施）~~ → **已批准、已实施**：见 §8.1（4 条 `lb==ub` 用例，`probe10.log` 实跑全通过）。**用例总数口径更正**：先前引用的 `721 → 725` 是文档中的陈旧数字（`docs/2026-12-02-现状分析与下一步规划.md` 已标注 721 / 486 / 3180 三值漂移，属"文档数字落后于实测"的又一例证）；按现行 `tests/toolbox_cases/*.json` 实测为 **3208 → 3212**（`optimization.json` 70 → 74）。门禁 before/after 分母请以 3208/3212 为准，ID 映射与对照规则见 §11.2。
3. **错误消息质量**（Leader 已批准为**独立 delta**，不进本轮）：`nvars=0` 的异常用例（现 `ga-abnormal-7` / `sa-abnormal-7`，原 `abnormal-6`）目前报 `Index 1 out of bounds (1 to 0)`，属"能报错但不是有意设计"；后续补显式参数校验。
4. **c2d(ss) 缺口**：另一条 L7 delta（`toolbox/control/c2d.m` 只支持 tf，路线评估见 `target/tmp-9fail/c2d-ss-backlog.md`），与本批分开追溯，不在本文范围。
5. **K2 修复**：等内核侧排期；修复后这两条可望由 KNOWN 转 PASS。
6. **三条门禁可比性风险**：见 §11（供 `TL-FINAL-REGATE` 直接引用），本轮**只登记不改**。

---

## 11. 门禁可比性风险（供 FINAL-REGATE 引用）

> **严禁混读提示**：本文的"9 FAIL 消解"是**历史 FAIL 列表的清理**（对象=12-04 旧报告，在本文件 9 条范围内）；**当期全量对拍的真实剩余 FAIL 是 `bvp4c-normal-1` / `bvp4c-normal-2` 两条**（TensorLab 超时，MATLAB 侧 ok），与本文件无关。本节三项风险**与当期 FAIL 数无关，全部有效**。

> 本节由本轮复核**顺带揭出**，与 9 条 FAIL 的修复无关，但会影响任何"改前/改后对拍"结论的可靠性。三条均**只登记、不改动**（改 runner / 改 vendor 追踪机制超出 L7 与本轮范围）。

### 11.1 风险一：对拍用例之间没有 RNG 隔离（顺序耦合）

- **现象**：`tests/toolbox_compare.mjs` 把同一函数的多条用例串成一段 m 脚本顺序执行，**用例之间共用同一条 `rand` 流**，没有任何 per-case 的 `rng` 重置或 seed 注入。
- **实测证据**：probe8（先跑 3 条完整 `ga` 各消耗数千次 `rand`，再 `rng(7)`，再跑 4 条 `sa`）与 probe9（直接 `rng(7)`，同 4 条 `sa`）在 `rng(7)` 之后**17 位有效数字逐位相同** ⇒ 只要显式设种子，前序消耗就不影响结果；反过来说，**不设种子时前序消耗必然改变后续用例数值**。
- **本轮的实例**：a7 修复把 `ga-a7` 的 `rand` 消耗从"数千次"变成"0 次"，于是它之后的 `sa-n1/n2/n3` 数值整体位移（见 §4）。**这不是回归**，但如果有人只比较数字而不看顺序，就会误判为"改 A 导致 B 回归"。
- **危害**：① 假回归（改一条用例 → 后面所有随机类用例数值变化）；② 随机类函数的 before/after **永远无法逐位比对**，只能靠容差，削弱证据强度。
- **改进建议（未实施）**：每条用例执行前强制 `rng(<确定性 seed>)`（例如由 `function + kind + 序号` 派生），或在 runner 里给随机类函数注入显式 seed 参数。**本轮不改**：会改变全部随机类用例的既有数值基线，需单独 delta 与批准。

### 11.2 风险二：用例 ID 不稳定（`seq` 跨 kind 递增）

- **设计缺陷**：`tests/toolbox_compare.mjs` L154–158 的 ID 是 `${fn.name}-${kind}-${seq}`，而 `seq` 是**该函数内跨 kind 连续递增**的计数器。⇒ **任何一个 kind 里加/删一条用例，该函数后续所有用例编号整体位移**，历史对拍记录按 ID 追索立即失效。
- **本轮实例**：在 4 个函数的 `boundary` 末尾各加 1 条守护用例，导致 abnormal 编号 +1（`abnormal-6 → 7`、`abnormal-7 → 8`）。若按 ID 对齐前后报告，会出现"`abnormal-7` 从 PASS 变 FAIL"这类**纯编号造成的假回归**。
- **改进建议（未实施）**：ID 改用稳定语义键（`kind/function/case-name` 或对用例代码取稳定哈希），使增删用例不影响既有序号。**本轮不改**：改 ID 方案会让**所有**现存报告与文档引用同时失效，须与门禁 owner 一起做一次性迁移。

#### 11.2.1 旧 ID → 新 ID 映射表（按「函数名 + 用例语义」对齐）

> **禁止按 ID 对齐**：下表每一行以"用例语义"为主键，ID 只是两侧的标号。

| # | 用例语义 | `ga` 旧(3208) → 新(3212) | `particleswarm` 旧 → 新 | `patternsearch` 旧 → 新 | `simulannealbnd` 旧 → 新 |
|---:|---|---|---|---|---|
| 1 | `nvars=1` 标量边界（**K2**） | `boundary-4` → `boundary-4` | 同 | 同 | 同 |
| 2 | 二维边界（lb/ub 正常） | `boundary-5` → `boundary-5` | 同 | 同 | 同 |
| 3 | **新增** `lb==ub` 守护（定值变量） | **（无）→ `boundary-6`** | **（无）→ `boundary-6`** | **（无）→ `boundary-6`** | **（无）→ `boundary-6`** |
| 4 | `nvars=0` / `x0=[]` 异常 | `abnormal-6` → **`abnormal-7`** | 同 | 同 | `x0=[]`：`abnormal-6` → **`abnormal-7`** |
| 5 | `lb>ub` 异常（本文 a7） | `abnormal-7` → **`abnormal-8`** | 同 | 同 | 同 |

`normal-1/2/3` 在 4 个函数上均**不变**。实体 ID 清单由 `target/tmp-9fail/idcheck.mjs`（复刻 runner L145–173 的编号逻辑）对现行 JSON 输出，可重跑复核。

#### 11.2.2 对照表必须声明的前提（FINAL-REGATE 用）

1. **分母不得压回 3208**：压回等于把新增的 4 条覆盖藏起来，属掩盖。FINAL-REGATE 用 **3212**。
2. **两侧口径不同源**：正在跑的 `TL-GATE-BASELINE` 把用例快照落在 `target/toolbox-tests/matlab_cases.m`（生成于 **23:33:49**），该次运行是 **3208 例 + 旧编号**；本轮改动之后的重跑是 **3212 例 + 新编号**。对照表必须显式写明这一点。
3. **多出的 4 条不是修复成果**：after 侧 PASS 数若比 before 多 4 条，那是**新增覆盖**（`lb==ub` 守护用例），不能算"修好了 4 个用例"。
4. **对齐方式**：按「函数名 + 用例语义（§11.2.1 的主键）」对齐，逐行标注旧/新 ID；任何"某 ID 由 PASS 变 FAIL"的结论都必须先排除编号位移因素再下判断。
5. **文档数字落后于实测的又一处例证**：用例总数长期被写作 **721**（`docs/testing.md`、`docs/2026-12-02-现状分析与下一步规划.md` 已自标 721 / 486 / 3180 三值漂移），而现行 JSON 实测是 **3208**。凡引用用例数，一律现算、不抄文档。

### 11.3 风险三：vendor 补丁未被逐条追踪

- **现象**：`third_party/runmat` 以整包 vendor 方式引入，`git log --since=2026-12-01` 只有 **1 个提交** `64ac33b`（2026-12-03 15:33，作者署名 `TensorLab`），内容为"vendor `runmat@a26ec81` + 本地补丁（K34/K41/P3-P6）"；`git log --all --grep=arguments` **0 命中**，`third_party/runmat/PATCHES.md` 也无 `arguments` 条目。
- **后果**：像"`arguments` 块默认值生效"这种**语义级行为变化**无法追溯到具体补丁与验证用例（见 §3.1）。在"逐例对齐 R2026a"的项目里，任何语义变化都应有可追的 patch 条目 + 对应回归用例。
- **改进建议（未实施）**：`PATCHES.md` 改为逐条登记 `patch-id → 触及文件 → 行为影响 → 验证用例`；每次 vendor 升级必须附"行为差异对照"（哪些语义变了、由哪条用例证明）；`arguments` 这条应补登记。**本轮不改**：属工程治理与 vendor 流程，需 platform-eng-lead 主导。

### 11.4 三条风险的当前影响面

| 风险 | 是否影响本文 §3/§4 的结论 | 理由 |
|---|---|---|
| 11.1 RNG 顺序耦合 | **不影响** | §4 的数值差已归因为顺序位移，且判定均为 PASS；未把数值相等当作证据 |
| 11.2 ID 不稳定 | **不影响本文**，影响"跨报告按 ID 对照" | §3 的 ID 引用已按 §11.2.1 标注新旧两版；本文所有结论按"函数名 + 用例语义"表述 |
| 11.3 vendor 未追踪 | **部分影响**：§3.1 只能给出"来源=vendor 升级、改动者未知" | 无法进一步定位到补丁与验证用例，只能如实登记 |

---

## 12. 基线回填（`TL-GATE-BASELINE`，2026-12-07 00:05:34 completed）

### 12.1 基线实际口径（原样引用，分段交付）

| 段 | 结果 |
|---|---|
| fmt | exit0 / 1s **PASS**（无输出） |
| build-cli | exit0 / 1392s（**仅作锁归因，不是能力证据**） |
| gui | exit0 / 13s **24 passed, 0 failed**（断言集 21→24，新增 3 条结构级断言，旧 21 条无回归） |
| layers | **BLOCKED-BY-LOCK**（等锁 99s；日志只有锁提示，**无 `xtask layers:` 判定行**） |
| cargo test（全量 workspace） | **BLOCKED-BY-LOCK**（等锁 6s；**无 `test result:` 行**） |
| compare | **未完成**：TensorLab 侧 **458/458** 已执行完；MATLAB R2026a 侧 **3068 用例按 200/批分 16 批**，至本轮结束跑到 **9/16**；**56 个绘图用例**因本机 MATLAB 图形栈不可用被排除；进程未杀，交 `TL-GATE-BASELINE-REST` 收口 |

原始证据：`docs/review/2026-12-06-gates-v0.8.md`（分段总表、各段原文、并发持锁快照、复现命令）与 `docs/review/logs-2026-12-06-baseline/`（`summary.tsv` + 各段 `.log`）。

### 12.2 差异回填：FAIL 数

| 期望 | 基线实测 |
|---|---|
| 任务描述"若 FAIL 数不是 9，以实测为准" | **基线没有给出 compare 的 FAIL 数**——MATLAB 侧只跑到 9/16，未进入两侧比对阶段；日志里既无 `FAIL` 也无 `PASS` 汇总行 |
| 本文原有措辞 | 原 §0 写"当前二进制复核：FAIL 0"，易被读成全量；**已改为**"本文 14 例矩阵 FAIL 0，全量对拍尚未完成（见 §12）" |

**因此本文不对全量 FAIL 数作任何断言**，只主张：optimization 14 例 before/after 实测 PASS 10→12、KNOWN 2、WARN 2→0、FAIL 0，以及 a7 反向验证。

**后续（2026-12-07 00:22）**：`TL-GATE-BASELINE-REST` 段已把 compare 跑完——**2728 passed / 2 failed / 151 warn / 275 known / 52 skipped**（3208 例，exit=1，2052 s），两条 FAIL 为 `bvp4c-normal-1/2`（超时），与本文 9 条无关。本节记录的"基线时刻未完成"是**当时的真实状态**，不改写；当期结论见文首「口径更新」。

### 12.3 五个数字的口径（基线暴露的计数混乱，务必分清）

| 数字 | 含义 | 来源/核对方式 |
|---:|---|---|
| **458** | **函数条目数**（每函数生成一段 m 脚本，TL 侧按此计数） | 现算：`tests/toolbox_cases/*.json` 共 **32 个文件、458 个 functions**（`@($c.functions).Count` 求和 = 458）⇒ 基线的"458/458"是**函数**进度，不是用例进度 |
| **3208** | 本轮改动**前**的用例数（基线快照口径，旧编号） | 逐函数 normal+boundary+abnormal 求和 |
| **3212** | 本轮改动**后**的用例数（现况，新编号） | 同上，+4 条 `lb==ub` 守护 |
| **3068** | **MATLAB 侧实际比对**的用例数 | **精确推导**：`3208 − 84 − 56 = 3068`；其中 84 = 基线快照时 `matlab:false` 的用例数（现况 88，含本轮新增 4 条），56 = 绘图用例（图形栈不可用，仅 TL 侧执行） |
| **88 / 12** | `matlab:false` 的**用例数 88 / 函数数 12**（现况） | 现算（同表方法）；基线时点为 84 例 / 12 函数（函数数不变） |

> 结论：**458（函数）、3208/3212（用例）、3068（MATLAB 可比用例）是三种不同单位，不能互相加减**。`FINAL-REGATE` 的 before/after 必须写明用的是哪一种，建议统一用**用例数 3212**并注明 3068 的构成。

### 12.4 对本文结论的影响

| 本文结论 | 受基线影响 | 处置 |
|---|---|---|
| 9 条 FAIL 全部消解（8 PASS / 1 KNOWN） | 无（基线未给 FAIL，无法冲突） | 维持；证据为本文 14 例实测 |
| before/after PASS 10→12、WARN 2→0、FAIL 0 | 无 | 维持；明确标注"14 例矩阵" |
| a7 修复有效（WARN→PASS） | 无 | 维持；`probe5.log` / `probe4-postfix.log` |
| "门禁全绿 / 全量对拍通过" | **不成立** | 本文**从未**作此断言；§0 与文首已加范围限定 |
| layers / cargo test | **未验证**（BLOCKED-BY-LOCK） | 属 platform 段，本文不引用为证据 |



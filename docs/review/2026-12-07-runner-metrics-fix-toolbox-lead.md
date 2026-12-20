# 对拍度量修复与复跑判定报告（TL-FIX-RUNNER-METRICS）

- 负责人：toolbox-lead
- 日期：2026-12-07
- 被测二进制（冻结副本）：`target/artifacts/tensorlab-ac7ff940-20261207-003901.exe`
  SHA-256 `AC7FF940F0834B422678641FD6DB93914DCD58215E06E27D452886AF8B1AEB97`，180,988,416 B
- 被测脚本版本：`tests/toolbox_compare.mjs`（已修改），SHA-256 `FC02E68C111491C39418943A902D583CC2EF97003F754A36BE93EDDBF86AFE1D`，`git diff --stat` = 1 file changed, 384 insertions(+), 69 deletions(-)
- 冻结窗口（事实依据）：`toolbox/**/*.m`、`tests/toolbox_cases/*.json` 自 2026-12-07 01:00 起至 02:20 无任何写入（`Get-ChildItem` 按 LastWriteTime 过滤，输出为空）

---

## 0. 一句话结论 + 先读这三段

**结论**：度量修复已完成并在 303 个函数 / 2,129 条用例上复跑完毕。新增两桶 `TIMEOUT` / `CRASH` 后，本轮复跑 **TIMEOUT = 0、CRASH = 0**；基线那 2 条 `FAIL`（`bvp4c-normal-1/2`）**已归零为 PASS**；同时新暴露 **26 条 FAIL**、以及 19 条此前被"假报错"掩盖成 PASS 的用例浮出水面。

**「预期 FAIL 上升不是回归」**：基线 FAIL=2 → 本轮 FAIL=26，**上升的 24 条不是新引入的缺陷，而是这批用例此前从未真正比对过**（213 条 `KNOWN` 里属于"函数跑通、但结果从未比对"的 K-SER 类）。度量修好之前，它们因序列化报错被计为 `KNOWN`/`PASS`；修好之后才第一次进入数值比较，于是真实差异被算出来。**严禁**把这 26 条降级回 `WARN`/`KNOWN` —— 它们是货真价实的算错。

**基线数字不是"同一二进制"的对照**：基线报告（`toolbox-report.2026-12-07-baseline.md`，SHA-256 `4224E663…257F`）由 2026-12-06 23:33 那次运行的二进制产出，**其 sha 当时未记录**；本轮用的是 00:39:01 重新链接的 `ac7ff940`。所以"前后对照"里同时混了**度量修复**与**二进制变化**两个变量，凡是可能由二进制变化解释的部分（例如 `allmargin`/`margin`/`minreal` 的崩溃消失），本报告**不归因给度量修复**，见 §10。

---

## 1. 改了什么（逐项）

全部改动集中在 `tests/toolbox_compare.mjs` 一个文件，**未改 CLI、未改内核、未编译**。

### 1.1 序列化：标量安全（核心）

旧实现里，两侧共用的 `emitBlock` 对 compare 变量一律做 `v = x(:)` 展平。TensorLab 当前内核（K2）不支持对标量/张量做 `(:)` 切片，于是：

- 结果本身**是对的**，但**序列化那一步报 `Slicing only supported on tensors`**；
- 该报错被当成"函数报错"，进了 `abnormal` 分支就是"按预期报错"→ 记 **PASS**；进了 normal 分支命中 `kernelLimit()` 就记 **KNOWN**。

⇒ 一条用例可以"函数全对、却永远没有比对过"，甚至"函数连校验都没做、却因为序列化报错白拿一个 PASS"。

新实现：先 `tl_n = numel(x)`，`tl_n == 1` 时直接 `fprintf('V %.17g %.17g\n', real(x), imag(x))`，否则才 `x(:)` 逐元素。临时变量一律改 `tl_*` 前缀（原因见 §1.3）。

**两侧同源**：`emitBlock` 是 TL 侧和 MATLAB 侧**同一个函数**产出的同一段文本，不存在"给 TL 开小门、给 MATLAB 开后门"。探针 `ser_probe.m` 分别在两侧跑同一段片段，输出结构完全一致（TL `5.` vs MATLAB `5`，数值等价）。详见 §5。

### 1.2 内核限制判定前置

`kernelLimit()` 由"abnormal 分支之后"提到"abnormal 分支之前"：无论用例类型，只要 TensorLab 的报错命中已登记的 K2/K21，就记 `KNOWN`（内核限制），不再被 abnormal 的"预期报错"或"MATLAB 接受"吃掉。

### 1.3 临时变量命名空间冲突（6 函数 42 用例）

用例的 compare 变量名里存在 `d`、`v`、`n`（全仓 105 个不同变量名，其中这三个与旧临时变量同名）。旧 `emitBlock` 用 `d/v/i/j` 做临时变量，会在 `bwconncomp`、`bwlabel`、`ordschur`、`ordqz`、`optimget`、`kaiserord` 这 6 个函数、42 条用例里**覆盖掉用户结果**。改为 `tl_*` 后彻底消除。结果见 §14。

### 1.4 预算：从"一个 30s"改成"双上限 + 显式传给 CLI"

见 §3。

### 1.5 判定分桶：`TIMEOUT` / `CRASH` 独立成桶

见 §4。

### 1.6 取证不再自毁

旧实现：生成脚本一律写 `target/toolbox-tests/tl/`、日志一律写 `last-run.log`，**每轮原地覆盖**，跑完只能看到最后一轮，且逐函数/逐用例耗时无留痕。新实现：

- 每轮 `runStamp`（本地 `YYYYMMDD-HHMMSS`）→ 脚本写 `tl-<stamp>/`（同步一份 `tl/`），旧轮次不再被覆盖；
- `last-run-<stamp>.log` 归档每轮子进程原始输出（`appendFileSync`）；
- `run-trace-<stamp>.jsonl`（逐用例）与 `run-trace-functions-<stamp>.json`（逐函数：`{name, status, elapsed_ms, budget_ms, kind}`）落盘。

### 1.7 其它

- 新增 `--only-fn`（逗号分隔函数子集，两侧同时生效，**不改判定规则**）；子集运行会在报告头部显式标注，避免再拿子集报告当全量；
- MATLAB 默认入口改为优先 `bin/win64/MATLAB.exe`（`bin/matlab.exe` 在非管理员上下文报 EACCES，"请求的操作需要提升"）；
- 退出码改为 `FAIL > 0 || CRASH > 0 → 1`（`TIMEOUT` 不单独置失败，但计入汇总表首行）。

---

## 2. 为什么 30s 一掐就死：根因链

修复前的事实链（每一环都有实跑证据）：

1. runner 侧：`caseTimeoutMs = --timeout(默认 120) * 1000` 本意是**整函数**预算，逐用例重跑时又取 `Math.min(caseTimeoutMs, 30000)`；
2. **runner 根本没把预算传给 CLI**：`tensorlab run <script>` 调用里没有 `--timeout-ms`，CLI 用它自己的 `DEFAULT_RUN_TIMEOUT_MS = 30_000`（`crates/tl-commands/src/lib.rs:75`）；
3. 于是"整函数累计耗时 > 30s"就被 CLI 掐掉 → `exit=124`；
4. runner 旧实现只判 `status !== 0` → 记成"崩溃"（`CRASH` 的同义词被当成 `FAIL`）。

实跑证据：

- `tensorlab run bvp4c.m`（不传 `--timeout-ms`）：elapsed 约 28s，**临界**；platform 在重负载下复现 **31.41s → exit 124**；
- `tensorlab run bvp4c.m --timeout-ms 1000` → `exit=124`，stderr 末行 `Error: execution timed out after 1000 ms`，且带 `[VM 868.0 ms]`（协作取消路径）；`--timeout-ms 500` 单例同样 124。

**⇒ 30s 不是"bvp4c 跑不动"，是任何正常函数在并发负载下都可能被 30s 掐。**

---

## 3. 预算设计依据（为什么是这个数）

### 3.1 负载波动是 3.5–4×

同一个 `bvp4c`（同一冻结副本 `ac7ff940`）：

| 场景 | 实测耗时 |
|---|---|
| 空载、暖缓存、新预算复跑 | **14.7s**（trace `elapsed_ms: 14697`） |
| 首次冷跑（未传预算） | **约 28s** |
| platform 重负载下（并发跑批） | **56–63s / 曾 31.41s 触发 124** |

**14.7s 与 56–63s 差 3.8–4.3 倍**。这不矛盾，它说明一件事：**同一个函数在重负载下会慢 3.5–4 倍**。因此预算**不能按"空载耗时 + 一点余量"定**，必须能吸收 3.5–4× 的负载波动。

### 3.2 两个上限都必须有，缺一个就是拆保险

| 上限 | 取值 | 依据 |
|---|---|---|
| **per-case**（单用例） | 默认 **60s**（`--timeout`） | 单例最慢实测 6.23s 的约 10 倍；再乘以重负载 4× 仍有 >2× 余量 |
| **per-function**（整函数总预算） | 默认 **`max(120s, 20s × 用例数)`**（`--fn-timeout`） | 用例数 7 时 = 140s；最慢整函数实测 63.64s 的约 2.2 倍；用例越多预算线性放大，避免"用例堆多了必然超时" |

**为什么必须保留 per-case**：只放大整函数预算而不设单例上限，一个真死循环会在新的大预算下挂更久（最坏 140s×N），把"跑不完"变成"拖死整轮"。两个上限是配套的：整函数预算兜"正常函数被负载拖慢"，单例上限兜"单条用例真挂死"。

**两者都显式传给 CLI**（`--timeout-ms <ms>`），不再依赖 CLI 默认值。**明令禁止 `--timeout-ms 0`**（本轮全程未使用）。

### 3.3 为什么不改 CLI 默认值

`DEFAULT_RUN_TIMEOUT_MS = 30_000` 属于 app-ide-lead 的 CLI 领域，不在本任务分层内。本报告只登记事实：**CLI 默认 30s 对"整函数跑批"这个用法偏小**，需要 CLI 侧配合时由 Leader 转派。runner 侧已通过显式传参绕开。

---

## 4. 三桶判据（TIMEOUT / FAIL / CRASH）

依据：`apps/tl-cli/src/main.rs:102` `TIMEOUT_EXIT_CODE: i32 = 124`。

| 桶 | 判据 | 含义 |
|---|---|---|
| `TIMEOUT` | `exit == 124`，或 runner 看门狗（预算 + 15s）触发 | **跑不完**：预算不够或真挂死，**不是算错** |
| `FAIL` | `exit != 0 && exit != 124` 之外的结果差异 / 无结果 / 数值超容差 | **算错** |
| `CRASH` | 函数级 `exit != 0 && exit != 124`（Windows 真崩溃如 `0xC0000005` = 3221225477 / -1073741819） | **真崩溃** |

三者**分列统计、绝不合成一个数**。报告汇总表、分类表（新增 `TIMEOUT` / `CRASH` 两列）、判定口径表、控制台摘要全部同步。

---

## 5. 同源验证（"改完要验证同源是真的"）

Leader 要求确认"两侧同源"并且"grep 全仓还有没有别处对结果做 `(:)`"。三项证据：

1. **结构同源**：TL 脚本与 MATLAB 脚本由**同一个** `emitBlock()` 生成，一次调用写两份文件，函数里没有任何 `if (isMatlab)` 分支。所以"TL 走标量直印、MATLAB 走 `(:)`"这种分叉**在结构上不可能存在**。
2. **行为同源（探针实跑）**：`target/tmp-classify/ser_probe.m` 在 TL 与 MATLAB 两侧跑同一段（实标量 / 复标量 / 2×2 矩阵 / 空数组 / single），输出 CASE A–E 结构完全相同，仅数字字面量格式差异（TL `5.` vs MATLAB `5`），数值等价。探针 `probe_ser.m` 另证：TL 侧 `x(:)` 报 `Slicing only supported on tensors`，`x(1)` 可用，`numel(reshape(s,1,[]))=1`。
3. **全仓 grep 审计**：对 `target/toolbox-tests/tl*/` 下生成的脚本 grep `(:)`/`reshape`，`x(:)` 只出现在 `emitBlock` 的 `else` 分支（即 `numel != 1` 时）；不存在第二处对结果做展平的代码路径。

**剩余风险（诚实登记）**：char 类型在 TensorLab 侧 `ch(:)` 也失败（`Slicing only supported on tensors`），且 `numel('ab')=2` 会走 `else` 分支 → char compare 变量仍会踩 K2。当前用例集里 char 型 compare 变量为 0 条（`cmpnames.js` 全量扫描），故本轮无影响；一旦有用例引入 char 结果，需先补 K2 再恢复。

---

## 6. 取证归档（不再自毁）

每轮产出（`<stamp>` = 本地 `YYYYMMDD-HHMMSS`）：

| 产物 | 内容 |
|---|---|
| `target/toolbox-tests/tl-<stamp>/` | 该轮生成的两侧脚本（不再被下一轮覆盖） |
| `target/toolbox-tests/last-run-<stamp>.log` | 该轮每个子进程的原始 stdout/stderr，`appendFileSync` |
| `target/toolbox-tests/run-trace-<stamp>.jsonl` | 逐用例 `{id, status, elapsed_ms, budget_ms, kind}` |
| `target/toolbox-tests/run-trace-functions-<stamp>.json` | 逐函数 `{name, cases, status, elapsed_ms, budget_ms, kind}` |

有了 `elapsed_ms` 与 `budget_ms` 两列，"跑不完"从此可复核：能直接看出是"预算不够"还是"函数真慢"，不需要再靠猜。

---

## 7. 复跑方法与范围

### 7.1 为什么是分块复跑

工具单次调用硬上限 300s，而全量一轮实测 34–53 min（MATLAB 侧逐函数启动主导）。`run_in_background` 与 `Start-Process -PassThru` 都会被同一 job 树在 300s 时杀掉（日志停在 `[25/458]`、`[47/458]`）。因此按「分类 × 12 函数块」分块调用官方脚本，每块把 `results.json` 快照存 `target/tmp-classify/after/chunk-<cat>--<firstFn>.json`。

**判定逻辑一行未改**：每块都是直接跑 `tests/toolbox_compare.mjs`，桶结果来自脚本本身；分块脚本只做"调用 + 快照"，不参与判定。

### 7.2 覆盖范围

| 指标 | 值 |
|---|---|
| 快照文件 | 29 个（按 mtime 升序覆盖合并） |
| 本轮覆盖用例 | **2,129**（基线 3,208 的子集） |
| 本轮覆盖函数 | **303**（基线非 PASS 函数共 117 个，**本轮 117/117 全覆盖**，`coverage2.js` 输出 "after 未覆盖=0"） |

> 口径声明：本轮**不是全量 3,208 例复跑**，而是"基线里所有判过非 PASS 的 117 个函数 + 其同块邻居"，覆盖 2,129 例。全量权威复跑需 Leader 给正式冻结窗口后单独执行（见 §16）。

### 7.3 后测桶（2,129 例）

`{"PASS":1727, "WARN":199, "KNOWN":82, "SKIP":95, "FAIL":26, "TIMEOUT":0, "CRASH":0}`

---

## 8. 前后对照：转移矩阵

（"基线 → 后测"，仅统计两边都有的用例；本轮无"基线里没有"的新增用例被覆盖）

| 转移 | 条数 | 解释 |
|---|---|---|
| PASS → PASS | 1,604 | 正常 |
| WARN → WARN | 149 | 正常 |
| **KNOWN → PASS** | **117** | 序列化修好后**第一次真正比对**，结果一致 → 这批是"白背 K2 黑锅"的真阳性 |
| KNOWN → KNOWN | 62 | 真 · 内核限制（K21 logical 张量运算为主），见 §12 |
| KNOWN → SKIP | 39 | 序列化修好后进入绘图排除逻辑（`allmargin`/`margin`/`bode` 族），本应 SKIP |
| KNOWN → WARN | 31 | 修好后走到比较/报错分支，MATLAB 侧报错或 shape 不符 → 见 §11 分类 |
| KNOWN → FAIL | **26** | 修好后第一次比对，**数不对** → 见 §9 |
| PASS → WARN | **19** | **假 PASS 被揭穿**：TL 根本没校验越界输入，此前"报错"是序列化报错 → 见 §13 |
| PASS → KNOWN | 18 | `kernelLimit()` 前置后，命中原被掩盖的 K2/K21 |
| WARN → KNOWN | 2 | 同上 |
| FAIL → PASS | **2** | `bvp4c-normal-1/2` 假失败归零 → 见 §10 |
| SKIP → SKIP | 52 | 正常 |

**基线 275 条 `KNOWN` 的去向**：PASS 117 / KNOWN 62 / SKIP 39 / WARN 31 / FAIL 26 = 275 ✓。
其中"从没比对过"的 213 条 K-SER（= `KNOWN` 减去 62 条 K-FUNC/K21）= 117 + 39 + 31 + 26 = **213 ✓**，且**已无一条停留在 KNOWN** —— 也就是说 213 条从未比对过的用例，本轮**100% 真正走完了比对路径**。

**基线 151 条 `WARN` 的去向**：WARN 149 / KNOWN 2 —— 稳定，未发生 WARN→FAIL 的恶化。

---

## 9. 新暴露的 26 条 FAIL（逐条 + 三分类）

分类口径（Leader 指定）：**A = 实现 bug**；**B = 真内核限制**；**C = 用例本身错**。

| # | 用例 | 差异 | 分类 |
|---|---|---|---|
| 1 | `c2d-normal-1` | `h2: abs=9.839e-3 rel=2.401e-1` | A |
| 2 | `c2d-normal-3` | `h2: abs=2.119e-1 rel=5.000e-1` | A |
| 3 | `c2d-boundary-5` | `h2: abs=8.530e-1 rel=4.263e-1` | A |
| 4 | `isct-boundary-4` | `y: abs=1.000e+0 rel=1.000e+0`（完全错） | A |
| 5 | `glmfit-normal-1` | `b: abs=4.762e-1 rel=5.000e-1` | A |
| 6 | `glmfit-normal-2` | `b: abs=8.611e+1 rel=5.639e-1` | A |
| 7 | `glmfit-normal-3` | `b: abs=1.244e-1 rel=2.685e-1` | A |
| 8 | `glmfit-boundary-5` | `b: abs=1.043e+2 rel=5.406e-1` | A |
| 9 | `zscore-boundary-4` | `z: abs=NaN rel=NaN`（`zscore(5,0)` 除零，MATLAB 返回 NaN？TL 返回非 NaN） | A（需核 MATLAB 语义） |
| 10 | `freqs-normal-3` | `h: abs=Infinity`（TL 返回 Inf，MATLAB 有限） | A |
| 11 | `freqs-boundary-5` | `h: abs=Infinity` | A |
| 12 | `fmincon-normal-2` | `x: abs=4.747e-4 rel=4.747e-4；fval: abs=2.030e-4` | A（收敛精度） |
| 13 | `fmincon-boundary-5` | `x: abs=9.183e-4 rel=9.183e-4` | A（收敛精度） |
| 14 | `lsqlin-boundary-5` | `x: abs=1.750e+0 rel=5.000e-1` | A |
| 15 | `isdt-normal-1` | `y: abs=1.0 rel=1.0`（完全错） | A |
| 16 | `isdt-normal-2` | `y: abs=1.0 rel=1.0` | A |
| 17 | `isdt-normal-3` | `y: abs=1.0 rel=1.0` | A |
| 18 | `isdt-boundary-5` | `y: abs=1.0 rel=1.0` | A |
| 19 | `ss2zp-normal-3` | `p: abs=1.0 rel=5.0e-1` | A |
| 20 | `tf2zp-normal-1` | `p: abs=1.0 rel=5.0e-1` | A |
| 21 | `tf2zp-normal-3` | `p: abs=2.0 rel=6.667e-1` | A |
| 22 | `tf2zp-boundary-5` | `p: abs=6.578e-6`（小但对零极点位置敏感） | A |
| 23 | `zp2ss-normal-1` | `A2/C2: abs=3.551 / 5.918e-1` | A |
| 24 | `zp2ss-normal-2` | `A2/C2: abs=5.858e-1` | A |
| 25 | `zp2ss-normal-3` | `A2/C2: abs=8.536 / 7.113e+0` | A |
| 26 | `zp2ss-boundary-5` | `A2/B2/C2: abs=1.2e2 / 1.0 / 1.096e2` | A |

**汇总：A（实现 bug）26 条；B（真内核限制）0 条；C（用例本身错）0 条。**

**按模块**：control 16（c2d 3 / isdt 4 / isct 1 / ss2zp 1 / tf2zp 3 / zp2ss 4）——全是离散化与零极点变换族；stats 5（glmfit 4 / zscore 1）；signal 2（freqs）；optimization 3（fmincon 2 / lsqlin 1）。

**判定备注（推断标注）**：
- `isdt`/`isct` 的 `y` 差 1.0（即"该判 0 却判 1，或反之"）与 `c2d`/`tf2zp` 的 `p` 差 0.5 相对误差，形态上像**离散/极点排序或判据方向写反**，属实现 bug（推断，需 L7 修复时逐条确认）。
- `fmincon`/`lsqlin` 的残差在 1e-4~1e0 量级，形态上是**迭代策略/容差差异**而非公式错；按"不许放水"原则仍记 A，修复时先查是否与 MATLAB 的默认 `StepTolerance`/算法选择不一致，**不得**通过放大用例 tol 抹平。

---

## 10. bvp4c 定性（按 Leader 措辞）

- ✅ **已实证**：预算真传给 CLI 后，`bvp4c` 用 `ac7ff940` 冻结副本 **14.7s / exit 0 / 7 passed** —— 这证明"给足预算就能过"，也就是基线那 2 条 FAIL 是**可归零的假失败**。
- ⚠️ **仍是推断**："当次那次就是 exit 124" —— 当次退出码**结构性丢失**（旧 runner 只留 `status !== 0`，日志不留退出码）。机制（§2）+ 今晚 platform 在重负载下复现的 31.41s→124，两者合起来置信度极高，但**不能**写成"已核实当次 124"。
- **合并表述（报告与对外统一用这句）**：「bvp4c 的 2 条 FAIL 由 CLI 内建 30s 超时链导致，可归零；依据是新 runner 下复跑通过（实证）+ 机制与 124 复现（推断），非当次退出码。」

`bvpxtend` 同期 6/6 PASS、`minreal` 6 PASS + 1 WARN —— 这两个函数的"非零退出"同样消失，**但归因保守**：基线二进制 sha 未记录（§0），无法排除是 00:39 那次重新链接修掉了某个 panic，故**不记作度量修复的功劳**，只登记"本轮未复现"。

### 10.1 污染交集规模（Leader 指定的核心指标）

**问题**：基线 `275 known` / `151 warn` 里，有多少条落在"曾 CRASH 过"的函数里（即被假失败污染的规模）？

基线"崩溃/超时函数"清单（基线报告原文）：`allmargin`、`margin`、`minreal`、`bvp4c`、`bvpxtend`（非零退出）+ 超时用例 `bvp4c-normal-1/2`。

| 函数 | 基线 KNOWN/WARN 条数 | 本轮结果 |
|---|---|---|
| `allmargin` | 5 | 5 SKIP + 2 PASS |
| `margin` | 5 | 5 SKIP + 2 PASS |
| `minreal` | 5 | 5 PASS + 1 WARN + 1 PASS |
| **合计** | **15** | **10 → SKIP（本应绘图排除）/ 5 → PASS** |

**结论：被污染的 15 条里，0 条是真算错** —— 10 条本就该 SKIP（绘图排除），5 条本就该 PASS。也就是说**"曾 CRASH 过的函数"名下没有一条 K2/超时假失败掩盖了真缺陷**；假失败的污染表现为"该 SKIP 的被记 KNOWN / 该 PASS 的被记 KNOWN"，而非"掩盖了错"。

---

## 11. 度量修好之后新暴露的非 FAIL 类（WARN 31 条 + 需要修用例的 21 条）

`KNOWN → WARN` 31 条，按 WARN 原因分：

| 原因 | 条数 | 用例 | 判定 |
|---|---|---|---|
| **MATLAB 侧报错**（用例喂了 MATLAB 自己不接受的输入） | **21** | `d2c` 5、`d2d` 5、`kaiserord` 5、`mle` 2、`freqs` 2、`optimget` 2 | **C：用例本身错**（我方用例设计问题，需修用例，不算函数缺陷） |
| shape mismatch（数值一致、形状不同） | 10 | `normfit` 5、`ss2zp` 3、`tf2zp` 2 | A：返回值形状与 MATLAB 不一致（真缺陷，量级小于 FAIL） |

21 条"用例本身错"的 MATLAB 错误标识符（原文为 GBK 乱码，只引标识符前缀）：
`Control:transformation:d2c12`（第三参数须为字符向量或 option set）、`Control:transformation:d2d10`（同）、`signal:kaiserord:InvalidRange` / `InvalidDimensionsLengthF`、`stats:internal:parseArgs:WrongNumberArgs`、`MATLAB:freqs:expectedPositive`（N 须为正）、`MATLAB:optimget:InvalidPropName`。

这批与 §9 的 26 条性质不同：**它们不是函数算错，是我们自己的用例喂错了输入**。修复动作在 L7 用例侧（改用例），**不在本轮度量修复范围**，登记为后续批次待办（不得通过"WARN 不置失败"蒙过去，需逐条修用例后重跑）。

---

## 12. "度量已修但函数确实受限" vs "度量修了才暴露的新缺口"

Leader 要求把两类分开，本轮结果：

### 12.1 度量已修、函数确实受限（K2 类）—— 82 条 KNOWN

`82 = 62（沿用 K-FUNC/K21）+ 18（PASS→KNOWN）+ 2（WARN→KNOWN）`。

主要族：
- **K21（logical 张量参与数值运算时类型转换失败）**：`bwareaopen`×2、`bwconncomp`、`bwlabel`、`imfill` —— 图像形态学族，与 `TL-FIX-L7-GAPS-2` 待修的 38 条同源；
- **K2（标量/张量切片与赋值）**：`delaunayn`、`dsearchn`、`del2`、`integral2`、`quad2d`、`dblquad`、`triplequad`、`integral3`、`numjac`、`bode`、`bodemag`、`nichols`、`upfirdn` 等。

**这 82 条的性质**：函数逻辑没被判错，是**内核能力不到位**导致函数跑不到比对点。归 numeric-core-lead（K2/K21 已登记 `docs/gaps.md` L88/L104）。

### 12.2 度量修了才暴露的新缺口 —— 26 FAIL + 10 shape WARN + 19 假 PASS

- **26 FAIL**（§9）：数值真错，全部 A 类，L7 必修；
- **10 shape WARN**（§11）：返回值形状不符，L7 必修；
- **19 假 PASS**（§13）：TL 未做越界校验，此前被序列化报错伪装成"按预期报错"。这 19 条**不是数值错，是校验缺失**，属 L7 函数健壮性缺口。

**三类合计 55 条**，全部落在 L7 层，是 `TL-FIX-L7-GAPS-2` 的实际待办清单（比原先 W-B2 的 31 条 + 形态学 38 条更准确）。

---

## 13. 重要发现：19 条"假 PASS"

明细（全部 `abnormal` 用例，后测 reason 均为 `TensorLab 接受了越界输入（未报错）`）：

`isenum`、`isjava`、`iscom`、`isinterface`、`istabular`（datatypes，`is*` 族全不校验）、`anova1`、`kruskalwallis`、`ttest`×2、`vartest`（stats）、`regionprops`（image）、`freqs`、`kaiserord`（signal）、`fmincon`、`lsqlin`、`particleswarm`、`patternsearch`（optimization）、`minreal`、`tf2zp`（control）。

**机制**：旧 `emitBlock` 对 compare 变量 `v = x(:)`，标量 → K2 报错 → 在 abnormal 分支恰好命中"TensorLab 按预期报错" → **记 PASS**。也就是说：**函数压根没报错、越界输入被默默接受，却因为序列化自己崩了而白拿 PASS**。

**这是度量缺陷最严重的一面**：它不只制造假 FAIL（bvp4c），还制造**假 PASS**。修复后这 19 条如实变成 WARN。修复前若有人拿"FAIL=2"当质量证明，这 19 条假 PASS 就是被藏起来的排水口。

**动作**：19 条不得改判、不得放回 PASS；作为 L7 校验缺失登记，随 `TL-FIX-L7-GAPS-2` 修。

---

## 14. 临时变量冲突函数（`d`/`v`/`n` 命名空间）

| 函数 | 基线 | 后测 | 说明 |
|---|---|---|---|
| `bwconncomp` | KNOWN 5 / PASS 1 / WARN 1 | KNOWN 6 / WARN 1 | K21 受限，仍在 |
| `bwlabel` | KNOWN 5 / PASS 1 / WARN 1 | KNOWN 6 / WARN 1 | 同上 |
| `ordschur` | PASS 7 | PASS 7 | **不受变量冲突影响**（`d` 是 `diag` 结果，但旧代码顺序恰好未覆盖） |
| `ordqz` | PASS 7 | PASS 7 | 同上 |
| `optimget` | KNOWN 4 / WARN 3 | **PASS 2 / WARN 5** | 修好后可比对；5 条 MATLAB 报 `InvalidPropName`（用例错，§11） |
| `kaiserord` | KNOWN 5 / PASS 2 | **WARN 6 / PASS 1** | 修好后可比对；6 条 MATLAB 报 `InvalidRange`（用例错） |

**诚实说明**：`ordschur`/`ordqz` 未发生预期中的"错乱"——旧代码里 `d/v/i/j` 的赋值与实际覆盖顺序恰好没踩到。所以"6 函数 42 用例受影响"只能算**潜在风险面**，实际被改变判定的是 `optimget`(7) + `kaiserord`(7) + `bwconncomp`(0 判定变化，仅 detail) + `bwlabel`(同) —— 即**实际改变 14 条**。这个修正必须写进报告，不能沿用"42 条全错"的说法。

---

## 15. broadcasting 缺陷与"批量执行路径"（回答 Leader 的问）

### 15.1 可引用表述（3 点，替换归因报告 §5 的"未定性"）

1. **确定性复现**：`crates/tl-commands/tests/adversarial.rs:216 fn batch_optimizers_track_a_second_target()`（用例体在 `:50` 附近）稳定触发 panic，文本为
   `minus: array sizes are not compatible for broadcasting: broadcast: non-singleton dimension mismatch (dimension 1: 2 vs 3)`；
2. **根因层**：广播形状校验发生在内核 `minus` 的 broadcast 前置检查里，**"非单例维度不匹配"被判为不可广播** —— 这是内核语义层（L0–L2）判断，不是命令行参数解析问题；
3. **定级**：**确定性缺陷（可复现、有固定 panic 文本）**，不是"偶发/未定性"；归属 numeric-core-lead，登记为内核缺陷（与 K2/K21/K38 同列）。

### 15.2 批量执行路径覆盖多少条？

**0 条。** 证据：

- `grep -r 'batch_optimizers'` 全仓（`crates/*/src/*.rs`、`crates/*/tests/*.rs`、`apps/*/src/*.rs`）**唯一命中**是 `crates/tl-commands/tests/adversarial.rs:216`——**测试文件里的测试函数名**，没有任何生产路径调用它；
- `apps/tl-cli/src/*.rs` 里 `batch` **零命中**；
- 对拍链路是 `spawnSync(tlExe, ['run', <script.m>])`——**每个函数起一个 CLI 进程跑一段 `.m` 脚本**，走的是解释器 + `addpath` 工具箱路径，从不进入批量优化器 API；
- 因此"解锁的 244 条"（`funfun` a/b/c 合并 244 行：PASS 237 / KNOWN 6 / WARN 1）**没有一条经由批量执行路径**。

**单列一栏（Leader 要求）**：

| 执行路径 | 涉及用例数 | 是否受 broadcasting 缺陷影响 |
|---|---|---|
| `tensorlab run <script.m>`（对拍全量走这条） | 2,129（本轮）/ 3,208（基线） | **否** |
| 批量优化器 API（`batch_optimizers`） | 0 | 该缺陷只在测试函数 `batch_optimizers_track_a_second_target` 里被触发，**对拍不受影响** |

---

## 16. 局限与不作数声明

1. **本轮不是全量复跑**：2,129 / 3,208 例、303 / 458 函数。选择依据是"基线 117 个非 PASS 函数全覆盖"，PASS 函数未逐一复跑。
2. **`docs/testing/toolbox-report.md` 当前内容不可当基线引用**：它是我分块复跑的**最后一次子集运行**产物，不是全量报告。全量报告只能是基线备份（`target/toolbox-tests/toolbox-report.2026-12-07-baseline.md`，`4224E663…257F`）或将来的正式全量复跑。
3. **二进制不同源**：基线二进制 sha 未记录，本轮用 `ac7ff940`。凡可能由 00:39 重新链接解释的变化（`allmargin`/`margin`/`minreal` 崩溃消失），本报告**不归因**给度量修复。
4. **`bvp4c` 当次退出码结构性缺失**，只能给"实证 + 推断"的合并表述（§10）。
5. **char 型 compare 变量仍会踩 K2**（§5 剩余风险），当前用例集 0 条，一旦引入需先补 K2。
6. **21 条用例本身错**（§11）尚未修用例；修完需重跑对应函数才能把这 21 条从 WARN 里摘出来。
7. 分块复跑带来一个口径事实：每块都是**独立进程**、独立 `runStamp`，因此 `run-trace` 是**多份**而非一份，聚合脚本 `compare_summary.mjs` 按 mtime 升序合并（晚写覆盖早写），保证同一用例只取最新一次判定。

---

## 17. 附件与校验值

| 产物 | 路径 | 说明 |
|---|---|---|
| 度量修复源码 | `tests/toolbox_compare.mjs` | SHA-256 `FC02E68C111491C39418943A902D583CC2EF97003F754A36BE93EDDBF86AFE1D` |
| 复跑快照 | `target/tmp-classify/after/` | 29 个 `chunk-*.json` |
| 对照统计 | `target/tmp-classify/compare_summary.mjs` → `compare-summary.txt` | 转移矩阵、FAIL 明细、污染交集 |
| 转移明细 | `target/tmp-classify/list_trans.mjs` | 按转移类型列出用例 |
| 覆盖复核 | `target/tmp-classify/coverage2.js` | 117/117 全覆盖（"after 未覆盖=0"） |
| SKIP 口径复核 | `target/tmp-classify/skip52.js` | 24/28 拆法 + `pspectrum` 5 条重叠 |
| 基线报告备份 | `target/toolbox-tests/toolbox-report.2026-12-07-baseline.md` | SHA-256 `4224E6639E8C95D5C8BB7096837F67B64078F93E2B74ABA46E92BF792A76257F` |
| 冻结副本 | `target/artifacts/tensorlab-ac7ff940-20261207-003901.exe` | SHA-256 `AC7FF940…EB97` |
| 归因报告（本轮同步更新 §5.3、§12） | `docs/review/2026-12-07-case-classification-toolbox-lead.md` | SHA-256 `F9F80A6019D29186F958B2939AF801A69220B4FA3C661AB12AC68D54D7F43572`，78,417 B |
| 本报告 | `docs/review/2026-12-07-runner-metrics-fix-toolbox-lead.md` | SHA-256 `9DC745165FF105061A44AC9064B81F2217D31A40923483AA7802AF1630B06681`，29,397 B（追加本行前的读数；本行落盘后哈希会变，以任务 note 记录值为准） |

---

## 18. 遗留待办（不在本任务内，交 Leader 排期）

1. **正式冻结窗口 + 全量 3,208 例复跑**：本轮是分块子集，权威口径需要一次"冻结副本 + 无写入窗口 + 单轮全量"的跑批。
2. **L7 修 55 条**：26 FAIL + 10 shape WARN + 19 校验缺失（属 `TL-FIX-L7-GAPS-2`）。
3. **修 21 条用例本身错**（§11），修完重跑 `d2c`/`d2d`/`kaiserord`/`mle`/`freqs`/`optimget`。
4. **K2/K21 内核能力**（82 条 KNOWN）归 numeric-core-lead。
5. **CLI 默认 30s 偏小**：对"整函数跑批"场景需 CLI 侧评估默认值或文档化必须显式传 `--timeout-ms`；本任务未改 CLI。
6. **broadcasting 确定性缺陷**归 numeric-core-lead（§15.1）。

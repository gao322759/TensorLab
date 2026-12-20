# globaloptim 两条口径登记 + SKIP detail 诚实化（TL-GAP-REG-GLOBALOPT）

- 日期：2026-12-07
- 负责人：toolbox-lead（L7 工具箱与对标）
- 任务：`TL-GAP-REG-GLOBALOPT`（Leader 2026-12-07 14:52 派发）
- 授权范围（Leader 原话）：**修 SKIP detail 真实理由 + gaps 三条 + 证据入档，不动实现 / 不动 tol / 不动 `matlab` 标志**
- 冻结二进制（全部 TL 侧实证均出自同一份副本）：`target/artifacts/tensorlab-k44-e274fd2d-20261207-112909.exe`，181,098,496 B，SHA-256 `E274FD2D280F46E29DA3DE479EA747945B21A3DD56C3CC4B919DB8391EF54C12`

---

## 1 交付了什么

| # | 交付物 | 状态 |
|---|---|---|
| 1 | `docs/gaps.md` 新增 **K55 / K56 / K57**（含每条「若判 V2.0」的分支写法） | 已完成 |
| 2 | runner SKIP detail 改为如实原因（新增可选字段 `skipReason`） | 已完成 |
| 3 | 证据入档 `docs/review/2026-12-07-globalopt-v20-evidence/`（7 个原始文件） | 已完成 |
| 4 | 复跑核对：verdict 与分桶**未变** | 已完成（见 §4） |
| — | 修实现 / 改 tol / 改 `matlab` 标志 | **未做（不在授权内，且结论未定，见 §5）** |

---

## 2 gaps.md 三条登记（摘要）

### K55 — `particleswarm` 的 `fval` 与 `x` 是否自洽：**未定性**

- 曾经观察：不加种子的 `fun=@(x) (x-1)^2; [x,fval]=particleswarm(fun,1);` 连跑 3 次逐位相同，`x=2.0002307377320467`、`fval=2.0000001597197028`，而 `(x-1)^2=1.0004615287039944` ⇒ 看似不自洽。
- **该观察本身有硬伤（必须写明）**：那次输出用 2 个 `%.17g` 格式符打印，却打出 **3 个数值** ⇒ 序列化时 `numel(x) > 1`，**无法确认 `fval` 对应哪个 `x` 分量**，也无法排除是打印/序列化口径而非实现算错。
- **复现失败**：把同一调用改写成 runner 同款序列化（`numel==1` 直接打 `real/imag`），两种脚本形态各跑 3 次：
  - 形态①「块前一句 `fprintf`，块内 `clear;` 起」→ **3/3 `ERR Not enough input arguments.`**
  - 形态②「块前有已执行 warm-up 块，块内不再 `clear`」→ **3/3 `ERR Not enough input arguments.`**
  ⇒ 连 `particleswarm` 都没跑起来，观察的那组数值无法重放。
- 结论口径：**未定性**，与 K56 的「脚本形态敏感」高度可疑同源；**归因待 `TL-TRIAGE-SIMULANNEAL`（runtime）出结论后重测**。不得在此之前写成「已确认的实现缺陷」。

### K56 — `simulannealbnd` 空 `x0` 语义未对齐；且同一调用成败由脚本形态/工作区状态决定

- **(a) 空 `x0`（定性清楚、可复现）**：`[x,fval]=simulannealbnd(fun,[])`
  - MATLAB R2026a：稳定报 `globaloptim:simulannealcommon:initialPoint`「You must provide an initial point.」（3/3）
  - TensorLab 三态：①脚本首条即调用 ⇒ `Not enough input arguments.`；②前面有 `clear;` ⇒ `minus: array sizes are not compatible for broadcasting … (dimension 1: 0 vs 2)`，加 `rng(1)` 后变 `(0 vs 3)`；③先跑过 `particleswarm` 用例再调用 ⇒ **不报错，返回 `x=[]`、`fval=0`**
  - 缺口定位：`toolbox/optim_batch/simulannealbnd.m:14-15` 直接 `n=numel(x0); x=x0(:);`，**缺 `isempty(x0)` 入口拒绝**
  - **该条用例（`simulannealbnd-abnormal-7`）在报告里 PASS 是桶规则命中**（`tests/toolbox_compare.mjs:608-618`：abnormal 且 `!tl.ok` ⇒ PASS），**不等于与 MATLAB 对齐**
- **(b) 形态敏感的 `Not enough input arguments.`（未定性，归因已派 runtime）**：同一个 `[x,fval]=simulannealbnd(fun,0)`
  - runner 内：3/3 稳定 FAIL（`simulannealbnd-boundary-4`，`last-run-20261207-143427.log:138`）
  - `c11.m` / `e1.m` 形态：3/3 报错（`Not enough input arguments.` / broadcast `0 vs 2`）
  - 另一份 6-case 矩阵脚本：**6/6 全部返回正常数值**（`A_OK fval=7.2220899078725619e-7` … `F_OK numel=0 fval=0`）
  ⇒ 只能写「结果由脚本形态/工作区状态决定，未能归因到单一语句」；这类 PASS/FAIL **不构成与 MATLAB 对齐的证据**
- **V2.0 分支（写法，不是结论）**：若 `TL-TRIAGE-SIMULANNEAL` 判为 **globaloptim 局部问题** ⇒ 按 **V2.0** 登记（(a) 在 V2.0 补入口校验）；若判为**核心执行语义缺陷**（`arguments` 块 / 调用 ABI 层）⇒ **升级为本轮必修**，由 runtime 开单，本条改为引用该单。

### K57 — `matlab:false` 是「口径选择」，不是「MATLAB 缺工具箱」

- **事实**：MATLAB R2026a 装有 **Global Optimization Toolbox 26.1**（`ver` 原文 `26.1.0.3203278`），`exist('particleswarm')=2`、`exist('simulannealbnd')=2` ⇒ 参照侧完全可用。
- **真实原因**：① 输出形状不同（本实现 `x=gbest'` / `x=xb` **列向量** vs R2026a **行向量**）；② 算法实现不同（固定 12 粒子/50 代 PSO、固定 2000 次几何降温 SA，无 `MaxStallIterations`/`FunctionTolerance`/`HybridFcn`）；③ 随机流不同（`rng(42)` 后首个 `rand`：TL `0.6800231656097514` vs ML `0.37454011884736249`）。
- **措辞更正**：旧 detail 一律写「未与 MATLAB 对比（无对应函数/工具箱）」，对这两个函数**等于把"我们选择不对比"说成"客观没有可比对象"，属口径不诚实**。已修为用例侧 `skipReason` → `未与 MATLAB 对比：<真实原因>`。

---

## 3 改了哪些代码/数据（逐处）

| 文件 | 改动 | 影响面 |
|---|---|---|
| `tests/toolbox_compare.mjs` | `caseList` 构造（原 `:210-221`）新增 `skipReason: fn.skipReason \|\| ""`；SKIP 分支（原 `:627-629`）detail 改为 `c.skipReason ? \`未与 MATLAB 对比：${c.skipReason}\` : "未与 MATLAB 对比（无对应函数/工具箱）"` | **仅 detail 文本**。verdict 判定链、分桶、`matlab` 标志、tol、比对口径**一律未动** |
| `tests/toolbox_cases/optimization.json` | `particleswarm`、`simulannealbnd` 各加 1 个 `skipReason` 字段；`simulannealbnd.note` 追加 15:0x 复核结论（e1/c11 同形态复现、矩阵脚本全正常 ⇒ 形态敏感） | 用例代码、`matlab` 标志、tol 均未改 |
| `docs/gaps.md` | 新增 K55 / K56 / K57 | 79,843 B / 218 行 / `U+FFFD`=0（改后核） |

**未改**：`toolbox/optim_batch/particleswarm.m`、`toolbox/optim_batch/simulannealbnd.m`、任何 tol、任何 `matlab` 标志、`results.json` 以外的历史归档。

---

## 4 复跑核对（证明 verdict 未变）

命令（跑前 `Get-CimInstance Win32_Process -Filter "Name='node.exe'"` = **0**，无并发）：

```
node tests/toolbox_compare.mjs --only-fn particleswarm,simulannealbnd \
  --tensorlab target/artifacts/tensorlab-k44-e274fd2d-20261207-112909.exe
```

结果（原始 stdout：`docs/review/2026-12-07-globalopt-v20-evidence/runner_recheck_onlyfn.log`）：

```
[1/2] 15:05:07 tensorlab particleswarm ... done 25.0s/160s
[2/2] 15:05:33 tensorlab simulannealbnd ... done 71.2s/160s
> MATLAB R2026a (0 cases)

4 passed, 1 failed, 0 timeout, 0 crash, 0 warn, 0 known, 11 skipped
```

逐函数分桶（`results.json` 机器可读核对）：

| 函数 | 用例数 | SKIP | PASS | FAIL | 与改前 |
|---|---|---|---|---|---|
| particleswarm | 8 | 6 | 2 | 0 | **一致** |
| simulannealbnd | 8 | 5 | 2 | 1 | **一致** |
| 合计 | 16 | 11 | 4 | 1 | **一致**（16 = 11+4+1 自洽） |

- 唯一 FAIL 仍是 `simulannealbnd-boundary-4`，detail 原文 `TensorLab 报错：Not enough input arguments.`（**未变**）。
- SKIP detail 变化前后：改前 11 条全是同一句「未与 MATLAB 对比（无对应函数/工具箱）」；改后 11 条均为 `未与 MATLAB 对比：<真实原因>`，且含 `K56` / `V2.0` 字样（脚本核对 `saSkipHasK56=true saSkipHasV2=true`）。
- **口径**：SKIP ＝ 未校验，**不得读作「两侧一致」**；本次改动**不增加也不减少**任何通过数。

---

## 5 自我更正（必须留档，不许悄悄改）

**我 2026-12-07 14:5x 上报给 Leader 的 ③「`particleswarm` 的 `fval` 不自洽＝真实现缺陷」这一口径，在本单复核后必须降级。**

- 为什么降级：证据链有两个硬伤 ——（i）原始那组数值来自**一次格式符与数值个数不匹配**的输出（2 个格式符打了 3 个值），`fval` 对应哪个 `x` 未知；（ii）用 runner 同款序列化复现时，**同一调用在两种脚本形态下 3/3 都报 `Not enough input arguments.`**，连函数体都没进。
- 降级到什么：**未定性**。`gaps.md` K55 已按「未定性」写入，并明确写「不得在此之前写成已确认的实现缺陷」。
- 同类更正（同一批证据的另一半）：我 14:5x 上报过「`clear;` 后首条调用必错」的**最小复现**。15:0x 复核发现**同一形态换脚本即不再成立**（6-case 矩阵脚本 6/6 全部正常返回），故 K56 只写「由脚本形态/工作区状态决定，未能归因到单一语句」，**不再声称能最小复现到单一语句**。
- 归因仍归 `TL-TRIAGE-SIMULANNEAL`（runtime）。本单**不写结论**，Leader 已明确「别提前写结论」。

### 5.1 Leader 撤回留痕 + 唯一可判伪项的结果（2026-12-07 15:14）

- Leader 2026-12-07 15:14 明确**撤回** 14:52 的「`particleswarm` fval 不自洽＝真实现缺陷」判据（他记为**第 4 次自我更正**），并给出失效点：原捕获是 2 个 `%.17g` 打出 3 个值 ⇒ `numel(x)>1` ⇒「`fval` 与单分量 `x` 配对」本身不成立（目标还可能是 `Σ(xi-1)^2`），叠加复现侧函数体没进去 ⇒ 任何「缺陷」结论都无证据。
- **口径纪律**：K55 保持**未定性**，**不许反向写成「已排除缺陷」**，也不许写成「已确认为缺陷」。
- **唯一可判伪的校验（未能执行）**：若 14:2x 那 3 个原始数值还在，算一次 `(x1-1)^2+(x2-1)^2` 是否 ≈ `fval=2.0000001597197028` —— 等于则登记「配对口径错误、非缺陷」，不等于则保持未定性。**实测无法执行**：那次是 ad-hoc stdout 未落盘；探针目录 `C:\Users\admin\AppData\Local\Temp\tl-probe\seed\` 全量检索 `2.0000001597197028` / `2.0002307377320467` **0 命中**（34 个文件全扫），只活下来两个数，而当时至少打了 3 个值 ⇒ 向量还原不出来，**校验作罢，结论仍为未定性**。
- K56/§6.7 的「最小复现」字样处理：`docs/gaps.md` K56 已补「runner 内 3/3 FAIL 仅是可复现观测、不据以推断触发条件；『最小复现到单一语句』口径已作废」；`docs/testing/artifact-freeze.md` L344 原文**前**已插 `**[已被紧邻下方 15:0x「复核更正」段作废：正文一字未删，保留作历史取证]**`（原文一字未删），与 `2026-12-07-cases-seed-and-move.md` L166 的处置一致。

---

### 5.2 尺子（runner）字符级污染留档 + 引用行号新规则

**事故（本人，2026-12-07 15:13–15:14，约 1 分钟窗口）**：我在给 `tests/toolbox_compare.mjs` 打 `TL-RUNNER-CASE-KNOWN` 的补丁时，**手打进去 1 个 `U+FFFD`**（`"在 tol 内，仍按已登记口<FFFD>径归类"`，正确应为「口径」）。发现方式：紧接着的 grep 自查输出里该字显示为 `?`，逐字符扫描确认 `FFFD=1`；**15:14 用脚本定点替换为「口径」，复扫 `FFFD=0`**。

- **影响面判定（决定性证据）**：该字符只出现在 `KNOWN-CASE` 分支的 detail 字符串里，而该分支在这一分钟窗口内**从未被执行**（当时用例文件中还没有任何 `known` 声明，功能刚写入、未跑过）；且事故窗口内**没有任何 runner 复跑**。
- **污染窗口自查（Leader 15:23 要求，逐文件扫 `U+FFFD` 与 `NUL`）**：

| 文件（窗口内产出） | 时间 | FFFD | NUL |
|---|---:|---:|---:|
| `target/toolbox-tests/results.json`（GAP-REG 那次复跑的结果） | 15:06:45 | 0 | 0 |
| `target/toolbox-tests/last-run-20261207-150459.log` | 15:06:44 | 0 | 0 |
| `target/toolbox-tests/matlab_cases.m` | 15:05:06 | 0 | 0 |
| `target/toolbox-tests/run-trace-20261207-150459.jsonl` / `run-status.json` | 15:06:44/45 | 0 | 0 |
| `docs/testing/toolbox-report.md` | 15:06:45 | 0 | 0 |
| `docs/testing/artifact-freeze.md` | 15:15:39 | 0 | 0 |
| `docs/review/2026-12-07-cases-seed-and-move.md` | 15:10:03 | 0 | 0 |
| `tests/toolbox_cases/optimization.json` | 15:03:28 | 0 | 0 |
| 证据目录 `2026-12-07-globalopt-v20-evidence/*`（10 个文件） | 15:00–15:06 | 0 | 0 |

- **结论（可直接引用）**：**GAP-REG 那次复跑（4 PASS / 1 FAIL / 11 SKIP，15:05–15:06）的产出全部 `FFFD=0`，「4 PASS/1 FAIL/11 SKIP」这组数可以继续引用，无需重跑**；污染字符只存在于 runner 源码里约 1 分钟，且落在未被执行的字符串常量中。
- **当前尺子三元组（15:2x）**：`tests/toolbox_compare.mjs`｜**47,733 B**｜ReadAllLines=922 / LF=922 / CRLF=0｜`U+FFFD`=0、`NUL`=0｜SHA-256 `2439286E1FF31E570723628293B66C7E317BC079017566BF6C8B27390BD17058`。
- **新规则（凡引用 runner 行号一律照此，否则文档必然互相矛盾）**：`toolbox_compare.mjs` 已从早期 ~640 行长到 **922 行**，此前文档里的 `:604` / `:627` 一类引用**已经漂移**（`skipReason` 如今在 `:721` 一带、SKIP 分支在 `:725` 一带）。今后引用**一律写「sha 前 8 位 + 行号」**，例如 `2439286E:721`；只写行号不算合格引用。


## 6 证据清单（`docs/review/2026-12-07-globalopt-v20-evidence/`）

| 文件 | 内容 | 采集方式 |
|---|---|---|
| `ml_exist_and_rng42.txt` | MATLAB 侧 `exist('particleswarm')`/`exist('simulannealbnd')`=2、`ver` 原文 `26.1.0.3203278`、`rng(42)` 后首个 `rand`=0.37454011884736249 | `MATLAB.exe -batch`，原始 UTF-8 采集 |
| `ml_particleswarm_simulannealbnd_rng1.txt` | MATLAB 侧 `rng(1)` 后 `particleswarm` `0.99999324989575256 / 4.5563907351359126e-11`（3/3）、`simulannealbnd(fun,[])` 稳定报 `initialPoint` | 同上 |
| `tl_particleswarm_fval_selfcheck.txt` | TL 形态①（`clear;` 起块）3 次跑：**3/3 `ERR Not enough input arguments.`** | 冻结 exe `run`，逐次独立进程 |
| `tl_particleswarm_fval_selfcheck_warmctx.txt` | TL 形态②（warm-up 后、块内不 `clear`）3 次跑：**3/3 同错** | 同上 |
| `tl_simulanneal_context_matrix.txt` | TL 6-case 矩阵脚本（A–F）：**全部返回正常值**（`A_OK fval=7.2220899078725619e-7`、`E_OK numel=0 fval=0` …） | 同上 |
| `tl_recheck_c11_e1.txt` | TL `c11.m` / `e1.m` 复跑：`E_clear_sa ERR Not enough input arguments.`、`G_clear_ps OK`、`H_clear_rng_sa OK`；`e1` 三态原样复现（`0 vs 2` / `0 vs 3`） | 同上 |
| `runner_boundary4_raw.txt` | runner 日志 `last-run-20261207-143427.log` 第 136–139 行（`simulannealbnd-boundary-4` 的 ERR 原文） | 既有归档截取 |
| `runner_recheck_onlyfn.log` | 本单复跑的 runner stdout + stderr | 见 §4 |

---

## 7 证据局限（未验证项，不得当成已验证）

1. **K55 的原始两组数值是旧的、无法重放**——它只能作为「曾经观察到」的记录，**不能作为缺陷证据**。「`fval` 与 `x` 是否自洽」在稳定可跑的上下文里**尚未测过**。
2. **「列向量 vs 行向量」的形状差**：来自读码（`particleswarm.m:77`、`simulannealbnd.m:66`）与 `matlab:false` 的既有登记，**未用 `nvars>=2` 的逐例实测确认**（`particleswarm` 侧曾有「推断，未逐例实测」标注，本轮未改这一判断）。
3. **「脚本形态决定结果」的机制**未定位（不做，归 runtime）。本单只记录「同一调用在不同脚本形态下结果不同」这一现象，**不解释原因**。
4. 本次 `--only-fn` 子集复跑：MATLAB 侧 0 cases（两个函数 `matlab:false`），因此**复跑只证明 TL 侧与分桶未变，不产生任何新的对齐证据**。

---

## 8 后续动作（指向别人的单，不是我的）

| 事项 | 归属 |
|---|---|
| `Not enough input arguments.` 一族 / 空 `x0` 根因 | **`TL-TRIAGE-SIMULANNEAL`（runtime）** |
| globaloptim 两条的 V2.0 落地（补 `isempty(x0)` 校验、fval 自洽性重测） | V2.0 批次（本单只登记） |
| `matlab:false → true` | **改尺子，须用户本人批**；按 K51 四步顺序（先修实现→对齐契约→改标志→重采参照） |
| 极点 4 条 FAIL → KNOWN-CASE | `TL-RUNNER-CASE-KNOWN`（本人持单） |

---

## 附录 A：`artifact-freeze.md` 并发复核的口径脚注（Leader 2026-12-07 14:54 要求）

Leader 要求统一行数口径并「SHA 优先、行数只作辅助」。留档如下：

- **我复核时报的值**：`46,460 B` / `388 行` / SHA-256 `997C2720888DE1FF58BDC6B6076A97032E66E5687C5D85E506BF281750DB8D97` / `U+FFFD`=0。
- **行数统计方式（我用的命令）**：
  ```powershell
  $s = [System.Text.Encoding]::UTF8.GetString([System.IO.File]::ReadAllBytes($p))
  ([regex]::Matches($s, "`n")).Count     # = 388
  @(Get-Content $p -Encoding UTF8).Count # = 388（同一时刻两者相等，文件末尾有换行）
  ```
  即**口径是「LF 计数」（等价 `Get-Content` 行数，因该文件以换行结尾）**；文件全文 **LF 换行、`CRLF` 计数为 0**。
- **与 platform 报的 387 差 1 的原因（可能，非结论）**：同字节不同行数只可能来自统计方式或统计时刻差异——① 若某方按「末尾空行不计 / `split` 后丢弃尾部空串」计，就会少 1；② 若两方测量时刻之间文件被追加过一行，也会差 1。**我无法从自己这边区分这两者，故只给方法不给归因。**
- **以 SHA 为准**：`997C2720…750DB8D97` = 我复核到的确切断面；行数只作辅助。
### 附录 A.1 当前断面（2026-12-07 15:1x，Leader 要求补）

- **当前值**：`48,359 B` / **ReadAllLines = 394、LF = 394、CRLF = 0** / SHA-256 `10F79A9DBF991592C75704DE4E04D71BDC01619B4DC5FBB2E855F7BA2783FA35` / `U+FFFD` = 0。
- **链路闭合（Leader 实测 + 本人复核一致）**：`47,068`（我 15:0x 测到的前态）→ platform 改 §6.5 真名 `−22 B` ⇒ `47,046` → 我 §6.7 追加复核更正段 `+1,313 B / +2 行` ⇒ **`48,359`**；`47,068 − 22 + 1,313 = 48,359` ✅，无第三方写入。§6.7 只有一个标题（L331），我的更正段为块引用（L346），无编号冲突；platform 的 §6.5 未被覆盖（本次复核逐条确认 `规则 A/B/C/D` 各 1 次、§6.1–§6.7 齐全）。
- **行数口径自此统一**：一律报 `ReadAllLines` **并同时给 LF / CRLF**；`388` vs `387` 那笔不再投入。`997C2720…750DB8D97` 只适用于 14:5x 那个历史断面，「以 SHA 为准」的规则不变。

### 附录 A.2 原「补充事实」段（保留原文）

- **补充事实（本单 15:0x 实测，供 platform 参考）**：该文件此后**又发生了变化**——2026-12-07 15:0x 实测 `47,068 B / 392 行（LF=392, CRLF=0, 末尾有换行）/ SHA-256 B2489387E2210F7276B42C909526F94982F132B7A4A6E13E73B1E40C90DF98D1 / U+FFFD=0`。**我未再改动 §6.7 以外的任何内容**；若需要「当前断面」的权威值，请以 platform 侧最后一次 commit 的 SHA 为准。

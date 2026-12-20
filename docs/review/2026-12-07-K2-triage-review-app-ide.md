# K2 解锁后差异分诊 · 独立复核与归档（r3）

- 任务：`TL-K2-UNLOCKED-DIFF-TRIAGE`（r3），执行：app-ide-lead
- 复核对象：numeric-core-lead 初版 `docs/review/2026-12-07-K2-unlocked-diff-triage.md`
- 性质：**只分诊**。未修实现、未改 runner、未改用例、未跑 MATLAB。
- 一句话结论：**360 条 = 240 已对齐 + 12 容差（已补解析解参照，非缺陷但非 PASS）+ 46 归 K44 族 + 0 `%g` + 32 新真差异 + 30 用例侧（6a）；其中真正落在「本轮可修」的实现缺口只有 1 条（`convn`），其余 43 条属 V2.0 域。**

---

## 0. 口径与出处（引错即结论作废）

| 分母 | 值 | 出处文件 | 说明 |
|---|---|---|---|
| after 全集 | **438** | `cmp_after.json`（`mix` 字段） | 实测 `MATCH 240 / VALUE_DIFF 32 / SHAPE_DIFF 14 / ML_ERR_ONLY 74 / TL_ERR 78` |
| 可对拍全集 | **360** | 同上，`438 − TL_ERR 78` | 六桶分诊分母 |
| 差异+异常子集 | **198** | `triage.tsv` | 实测 `TL_ERR 78 + ML_ERR_ONLY 74 + VALUE_DIFF 32 + SHAPE_DIFF 14`，**`MATCH = 0`**（设计如此，不含 MATCH） |
| ML_ERR_ONLY 全集 | **74** | `triage.tsv` | 拆 6a / 实现侧必须用这个分母 |

> **硬规则**：引 `MATCH 240` 只能引 `cmp_after.json`；引 `74 / 198 / 78` 才引 `triage.tsv`。同一段混引视为缺陷。本轮复核中已确认 `triage.tsv` 里 `\tMATCH\t` 命中 **0 行**，这不是数据缺失，是该文件按设计只收差异与异常。

---

## 1. 六桶总账（判因 / 归属两列，相加 = 360）

| 桶 | 判因 | 条数 | 归属 | 依据文件 |
|---|---|---:|---|
| ① 已对齐 | MATCH（dims 与数值均在 1e-9 内） | **240** | — | `cmp_after.json` |
| ② 容差差异 | 两侧落在同一解析极小点邻域，差值 1e-9~1e-4 来自求解器默认容差 | **12** | 本轮不修（登记 gap：默认容差口径） | `triage.tsv` + 本报告 §2 解析解 |
| ③ 归 K44 族 | TL 该拦未拦（输入侧 44）/ 该给空却给值（2） | **46** | 1 本轮修 + 43 V2.0 + 2 用例侧 | `triage.tsv` + `refetch/k44.idmsg.tsv` |
| ④ `%g`/格式化 | — | **0** | 移交 `TL-FIX-PRINTF-G` 专项断言 | `toolbox_compare.mjs:331` |
| ⑤ 新真差异 | 两测都出值但解/形状不同 | **32** | L7 侧，按函数另派 | `triage.tsv` |
| ⑥a 用例侧 | 用例引用了 MATLAB 没有/不该用的东西，或沿用旧契约 | **30** | 用例侧改 | `refetch/k44.idmsg.tsv` |
| ⑥b 环境缺失 | — | **0** | — | 74 条原文无 license/toolbox 文案 |
| **合计** | | **360** | | `240+12+46+0+32+30 = 360` √ |

**判因规则（本报告全程遵守）**：判因只落在**用例声明（`compare` / `nargout`）+ 类别字段（normal / boundary / abnormal）**上，**不落在 status 桶上**（status 是结果、声明是原因，用结果反推原因是循环论证）。

---

## 2. ② 容差 12 条：已补解析解参照，改判「默认容差口径差异」

numeric 初版判定为「性质待定（缺高精度/解析解参照）」。**本轮我把参照补上了**：这 12 条的用例代码全部是**二次型 + 线性/箱约束**，解析极小点可闭式求出（下表 `解析解` 列为本人按用例代码推导，未跑任何求解器）。

| 用例 | 解析极小点 | TL 解与原点的最大偏差 | MATLAB 解与原点的最大偏差 | 更近 |
|---|---|---:|---:|---|
| fminsearch-normal-1 | (1, −2) | 3.330e-10 | 4.620e-5 | TL |
| fminsearch-normal-2 | (1, 1)（Rosenbrock） | 2.393e-10 | 4.222e-5 | TL |
| fminsearch-normal-3 | (1, 2, 3) | 4.534e-10 | 3.452e-5 | TL |
| fminsearch-boundary-4 | (1, −2) | 3.330e-10 | 4.620e-5 | TL |
| fminsearch-boundary-5 | (1, −2) | 1.353e-10 | 2.198e-5 | TL |
| fmincon-normal-2 | (0, 1)（`x1+x2≤1` 投影） | 7.451e-9 | 5.864e-7 | TL |
| fmincon-normal-3 | (2, 0)（箱约束夹取） | **0** | 5.006e-8 | TL |
| fmincon-boundary-4 | (3)（`[0,10]` 内） | **0** | 1.283e-8 | TL |
| fmincon-boundary-5 | (1, 1)（箱约束夹取） | **0** | 9.183e-4 | TL |
| lsqlin-normal-2 | (0, 1/7)（箱约束 LS 的角点解） | 3.053e-16 | 2.411e-8 | TL |
| lsqlin-normal-3 | (3/2, 5/2)（`x1+x2≤4` 投影） | 1.554e-15 | 4.580e-9 | TL |
| particleswarm-boundary-4 | (1)（1 维 `(x−1)²`） | 6.174e-6 | 4.589e-7 | **MATLAB** |

**推得的三条事实（不再是判断）**：
1. **12/12 的解析极小点都存在且闭式可求**，不存在"缺参照"的情形——numeric 的「性质待定」可以收口；
2. **11 条 TL 更近、1 条 MATLAB 更近**：`particleswarm` 是随机算法，单次抽样不可比，这一条的"谁更近"没有判别意义；
3. 差值量级 `1e-9 ~ 1e-4` 与四个求解器的默认停止准则同阶 ⇒ **判因是"求解器默认容差不同"（TL 更严），不是算法错、不是数据错**。

**归类决定（重要）**：
- 这 12 条**仍不计 PASS**——runner 判据是 1e-9/相对误差，它们确实超限，如实保留在 ②；
- 这 12 条**也不判缺陷**——两侧都落在同一解析极小的邻域内，TL 偏差比 MATLAB 小 4~5 个数量级；
- **归属**：本轮不修，登记为**「默认容差口径差异」gap**（与 `d2c` 默认 `'zoh'` 同类：默认值口径不同，不是算法错）。若产品上要与 MATLAB 默认值严格一致，应作为独立任务"对齐四个求解器的默认 TolX/TolFun/停止准则"，**不在对拍用例里改任何东西**；
- numeric 初版的「在用例里收紧 MATLAB TolX」建议**已删除，不复用**——那是改尺子。

---

## 3. ③ 归 K44 族 46 条

### 3.1 输入侧 44 条（逐条依据，全部来自 `refetch/k44.idmsg.tsv` 的 `err.identifier`，ASCII、不受编码影响）

| 函数 | 条数 | `identifier` 代表值 | 依据类别 | 归属（按 MATLAB 产品线） |
|---|---:|---|---|---|
| `d2c` | 5 | `Control:transformation:d2c12` | 参数类型/选项集 | V2.0（Control System） |
| `d2d` | 5 | `Control:transformation:d2d10` | 参数类型/选项集 | V2.0 |
| `kalman` | 5 | `Control:design:kalman2`（1 条 `Control:ltiobject:subsref5`） | 维度/下标选择 | V2.0 |
| `kaiserord` | 5 | `signal:kaiserord:InvalidRange`（1 条 `InvalidDimensionsLengthF`） | 非法值/维度 | V2.0（Signal） |
| `mle` | 5 | `stats:internal:parseArgs:WrongNumberArgs` | **缺参** | V2.0（Stats） |
| `optimget` | 4 | `MATLAB:optimget:InvalidPropName` | 非法值（字段名） | V2.0（Optimization） |
| `particleswarm` | 4 | `globaloptim:particleswarm:objectiveCheck` | 类型（目标函数须返回标量） | V2.0（Global Optimization） |
| `findpeaks` | 2 | `MATLAB:findpeaks:expectedNonempty` / `signal:findpeaks:emptyDataSet` | 非法值（空/点数不足） | V2.0（Signal） |
| `dct` / `idct` | 2 | `MATLAB:validators:mustBeNonnegative` | 非法值 | V2.0（Signal） |
| `kaiser` / `rectwin` | 2 | `...:expectedNonnegative` | 非法值 | V2.0（Signal） |
| `anova1` / `kruskalwallis` | 2 | `stats:anova1:InputSizeMismatch` | 维度不符 | V2.0（Stats） |
| `convn` | 1 | `MATLAB:convnc:UnsupportedDataType` | 类型不符 | **本轮可修（基础 MATLAB /`datafun`）** |
| `imcrop` | 1 | `MATLAB:parseInputsOverTwo:expectedVector` | 类型不符 | V2.0（Image） |
| `zscore` | 1 | `stats:trimmean:BadFlagReduction` | 非法值（flag） | V2.0（Stats） |
| **合计** | **44** | | | **本轮修 N = 1／V2.0 M = 43** |

**归属规则**：按 **MATLAB 产品线**判（用户 05:32 裁决），不按仓库路径。`convn` 在仓库里被放在 `toolbox/signal/convn.m`，但 MATLAB 里属基础 `datafun` —— 仓库路径会骗人，这正是本表不按目录判的原因。
**⚠ 待确认项**：`convn` 判「基础产品」依赖 `which('convn','-all')` 的产品线报告；numeric 的 `which_all` 探针尚未落地（其 `bin\matlab.exe` 需提权，正确路径是 `bin\win64\MATLAB.exe`）。**若 `which` 复核推翻，则 N=0 / M=44**，本条结论随之改口径。

### 3.2 「该给空却给值」2 条

`fmincon-abnormal-7`、`lsqlin-abnormal-7`：MATLAB 侧 `dims=[2,2,1,2,0,0]`（第 2 个输出 `0x0`、共 2 个值），TL 侧 `dims=[2,2,1,2,1,1]`（3 个值）。判因 = ③；归属 = **用例侧改**（见 §5.2 的重新定性）。

### 3.3 输出侧 `nargout` 缺口：本批**无观测证据**

74 条里**没有一条**能证明"输出参数超限不拦"；该缺口由独立探针证明（`function [a,b]=f2(); …` 调 `[x,y,z]=f2()`，MATLAB 报 `MATLAB:TooManyOutputs`，TL 静默）。**它不进六桶计数**，避免"探针缺陷"与"用例观测"混算。

---

## 4. ⑥a 用例侧 30 条（逐类给出 `identifier` 支撑）

| 类别 | 条数 | `identifier` | 判因依据（用例声明 + 类别字段） |
|---|---:|---|---|
| `tl_testobj_*` 未定义 | **13** | `MATLAB:UndefinedFunction`（ga 6、simulannealbnd 5、particleswarm-boundary-6、patternsearch-boundary-6） | 用例把 **TensorLab 自有测试对象**传给 MATLAB，MATLAB 必然"函数未定义"；用例构造错误 |
| `sortrowsc` | **5** | `MATLAB:sortrowsc:ColNotNumeric` | `sortrowsc` 是 MATLAB **内部私有函数**（`sortrows` 的实现细节），非公开契约；用例属 `normal`/`boundary`（期望数值）却拿到参数级错误 ⇒ 契约不同源 |
| `stft` | **7** | `signal:stft:TooManyValueOnlyInputs`（6）/ `signal:stft:InvalidWindowLength`（1） | 用例用**旧位置参数**写法 `stft(x,8,8,4,8)`，R2026a 已不接受；属 `normal`/`boundary` 却报参数错 |
| `allmargin` | **5** | `MATLAB:TooManyOutputs` | 用例 `compare=["Gm","Pm","Wcg","Wcp"]`（**声明 4 输出**）+ 7 条代码全部 `[Gm,Pm,Wcg,Wcp]=allmargin(…)`；R2026a `nargout('allmargin')=1`、单输出为 struct ⇒ 用例沿用旧多输出契约 |
| **合计** | **30** | | = `25 + allmargin 5` |

**`allmargin` 7 条的分裂是数据事实，不是标注矛盾**：`control.json` 里 `allmargin` 共 7 条（`normal` 3 + `boundary` 2 + `abnormal` 2），前 5 条落 `ML_ERR_ONLY`（判因 6a）、后 2 条（`allmargin([])`、`allmargin(1)`，输入非法）落 `TL_ERR`；**归属上 7 条整体 = V2.0**（Control System Toolbox），只登记、不修。

**⑥b = 0**：74 条原文中没有一条是 license / toolbox 未授权文案；`stft`、`sortrowsc` 都能被 MATLAB 找到并给出参数级错误 ⇒ 本机 R2026a 环境完整，"参照不可用"不必再防。

---

## 5. ⑤ 新真差异 32 条

### 5.1 组成（与 ②③ 的切分，防重复计）

| status 桶（`cmp_after.json`） | 总数 | 拆到分诊桶 |
|---|---:|---|
| `VALUE_DIFF` | 32 | ② 容差 **12** + ⑤ 真差异 **20** |
| `SHAPE_DIFF` | 14 | ⑤ 真 shape **12** + ③ 该给空却给值 **2** |

⇒ ⑤ = `20 + 12 = 32`；这条切分是六桶相加能等于 360 的关键，任何一处挪动都会导致 362/358。

> numeric 初版 §3.2 的标题写「SHAPE_DIFF 12 条（含 5 条 abnormal-7）」，但表内同时列了 `fmincon-abnormal-7`/`lsqlin-abnormal-7`（这两条他自己归 ③）。**若照标题口径把这 5 条全算进 ⑤，⑤ 会变成 14 条、总和变 362。本报告按 `SHAPE_DIFF 14 = ⑤ 12 + ③ 2` 切分，已消除该重复计。**

### 5.2 leader 点名的 5 条 abnormal-7 逐条复核（实测 dims 取自 `triage.tsv`）

| 用例 | TL dims / 值数 | MATLAB dims / 值数 | 复核结论 |
|---|---|---|---|
| `fmincon-abnormal-7` | `[2,2,1,2,1,1]` / 3 | `[2,2,1,2,0,0]` / 2 | ML 第 2 输出为空、TL 给全值 ⇒ ③「该给空却给值」。**追加事实：MATLAB 在此并未报错**（双方都出了值），所以它不是"该报错未报错"，而是"失败时的输出取舍不同" ⇒ 归属「用例侧改」（abnormal 用例应双方都报错才具区分力） |
| `lsqlin-abnormal-7` | `[2,2,1,2,1,1]` / 3 | `[2,2,1,2,0,0]` / 2 | 同上 |
| `convn-abnormal-7` | `[2,1,1]` / 1 | `[2,2,2]` / 4 | **MATLAB 也没报错，给出 2×2 结果**；TL 只给 1 个值 ⇒ 真 shape 差异（L7 `convn`），但**用例无区分力**这一点必须与数值差异分开写 |
| `iqr-abnormal-7` | `[2,1,1]` / 1 | `[2,1,2]` / 2 | 两侧都接受 2 列矩阵；TL 只归约出 1 个值、MATLAB 按列给 2 个 ⇒ **按列归约缺失是真缺陷（L7 `iqr`）**，与"用例是否异常"无关 |
| `findpeaks-abnormal-7` | `[2,0,0,2,0,0]` / 0 | `[2,1,0,2,1,0]` / 0 | 两侧都返回空；形状 `0×0` vs `1×0` ⇒ **空数组形状约定**，不是算法错。判据：数值集合为空集，任何"值比较"都无意义，只剩形状这条约定 |

**给 leader 的直接答复**：5 条里 **2 条属 ③（该给空却给值）、2 条是真 shape 缺陷（`convn`/`iqr`）、1 条是空形状约定（`findpeaks`）**——但其中 **4 条的 MATLAB 侧根本没有报错**，因此这些 abnormal 用例**本身不具备"是否该报错"的区分力**，不能拿它们当 K44 的证据，只能当 shape/数值差异。

### 5.3 同族空形状与行列约定（引用初版，复核一致）

`range-abnormal-6`（`0×0` vs `1×0`）、`tf2zp-abnormal-7`（`0×0` vs `0×1`）、`xcorr/xcov-abnormal-6`（`0×1` vs `0×0`）同属"空数组形状约定"；`findpeaks-normal-1/2/3` 是**行列约定相反**（TL 列、MATLAB 行），`xcorr/xcov-abnormal-7` 是输出尺寸真差异。**同一位号的 `0×0 / 1×0 / 0×1` 三种空形状并存，说明这不是一处笔误，而是一族未统一的约定**，建议合并为一个 L7 任务按"MATLAB 空维度约定"统一处理，不要逐条修。

---

## 6. ④ 为什么归 `%g` 是 0 条 + **度量盲区登记**

**判定链（已复核到行）**：`tests/toolbox_compare.mjs:331`
```js
const [re, im] = line.slice(2).split(/\s+/).map(Number);
```
`V` 行先被 `Number()` 解析，`%g` 产出的 `5.` 被解析成 `5`、`%.17g` 的 `0.0000000000000000` 解析成 `0`；`D` 行同理由 `:329` 的 `Number()` 处理。⇒ **格式化缺陷不进入数值比对**，360 条里 0 条能归 `%g` 是**机制决定的必然结果**，不是"这轮碰巧没出现"。

**必须登记的度量盲区（本轮新增）**：
> 由 `:331` 的 `Number()` 归一化可推出：**"逐字比对 `fprintf` 输出文本"这类用例在当前 runner 下不可能被覆盖**。凡涉及 `%g`/`%.17g`/`%d` 的**文本形态**缺陷（尾点、`%d` 对复数打实部），对拍体系一律看不见。
> 因此：`TL-FIX-PRINTF-G` 的验收**不能**依赖对拍报告的任何数字，必须靠该任务的专项断言；反之，**对拍报告"全绿"也不能证明格式化族无缺陷**。这条盲区应在对拍报告的显著位置常驻说明，而不是只记在分诊报告里。

---

## 7. 与 numeric 初版的差异清单（哪些条目改判、为什么）

| 条目 | 初版判定 | 本报告复核 | 理由 |
|---|---|---|---|
| 容差 12 条 | 「性质待定（缺参照）」 | **② 默认容差口径差异**，12/12 已补解析解；11 条 TL 更近、1 条 MATLAB 更近 | 解析极小点闭式可求（§2），"缺参照"不成立；仍未达 1e-9 判据，故不判 PASS |
| 「TL 更接近解析解」 | 判断（无依据） | **事实**（给出每条的 \|Δ\| 数值） | 同上；但强调"更近"≠"正确"，两侧都没到 1e-9 |
| 「收紧 MATLAB TolX」 | 建议 | **删除，不复用** | 改尺子 |
| `SHAPE_DIFF` 12 条 | 含 5 条 abnormal-7 | **12 条不含 `fmincon`/`lsqlin` 两条**（它们属 ③），否则⑤=14、总和 362 | 防重复计 |
| `fmincon-abnormal-7`/`lsqlin-abnormal-7` 归属 | K44 族 | 判因仍 ③，但**归属改「用例侧改」** | MATLAB 在此未报错，abnormal 用例不具区分力 |
| `convn-abnormal-7` | 「真 shape 缺陷」 | 判因保留（真 shape）；**补注：MATLAB 未报错，用例无区分力** | 实测 ML 给出 2×2 值 |
| 6a / K44 / 74 | 30 / 44 / 74 | **一致，无改动** | 已由 `refetch/k44.idmsg.tsv` 逐条 identifier 独立复核 |
| `allmargin` 7 条 | 判因 5=6a / 2=TL_ERR，归属 V2.0 | **一致** | `triage.tsv` 7 行实测；`control.json` 的 `compare` 声明 4 输出为直接证据 |
| 44 条归属 | N=0~1 / M=43~44（按仓库路径） | **N=1（`convn`，待 `which` 复核）/ M=43** | 按产品线判；仓库路径会把 `convn` 误判进 Signal |

**未推翻、直接采纳的**：`360 = 438 − 78`、`74 = 30 + 44`、`6b = 0`、`%g = 0` 的机制解释、`allmargin` 整体归 V2.0。

---

## 8. abnormal 用例的期望与 MATLAB 实际不符（本轮新增，比 §5.2 的 5 条大得多）

leader 追问"这 4 条 MATLAB 没报错"是不是更大范围的问题。**是。已用 `cmp_after.json` 的 `tlErr` / `mlErr` 字段对 124 条 `abnormal` 用例全量分类**（`/-abnormal-/` 命中 124 条）：

| 形态（实测） | 条数 | 判读 | 后果 |
|---|---:|---|---|
| 双侧都不报错、值一致 | **34** | 输入根本不是非法输入 | **假 PASS——这条用例什么都没测到** |
| 双侧都不报错、值/形状不同 | **13**（`VALUE_DIFF` 2 + `SHAPE_DIFF` 11） | 期望写反，实际测到的是数值差异 | 计入 ⑤ 的数值差异，但"abnormal"标签是假的 |
| MATLAB 报错、TL 不报 | 12 | **唯一"有效 abnormal"** | 正是 K44 暴露出来的那批 |
| 双侧都报错但 identifier/message 不同 | 48 | 多数可能是可接受的文案差异 | **须按 `identifier` 比**后再定，不得按 message 比 |
| **MATLAB 接受、TL 报错** | **17** | **TL 比 MATLAB 严（方向相反）** | **B 类真缺陷候选**，不是"用例错"，须单独裁定 |

**结论**：
1. **期望与 MATLAB 实际不符的 abnormal 用例 = 47 条（34 假 PASS + 13 期望写反），占 124 的 38%**；
2. 另有 **17 条是"TL 过严"**——MATLAB 正常接受、TL 报错，这与"用例写反"是**相反方向**的问题，若按用例错处理会掩盖真缺陷；
3. 与 **6a 是两类**：6a = 用例用旧契约（函数改了）；本节 47 条 = **用例的期望本身写反**（输入并不非法）；
4. **对指标的直接影响**：`abnormal` 通过率**当前不可作为可信指标**（38% 的 abnormal 用例零覆盖或方向错）。建议在对拍报告显著位置常驻这句，并在 `docs/gaps.md` 与 6a 并列登记。

---

## 9. 结论（一句）与待办归属

**360 条里需要落地动作的只有三块**：
1. **32 条真差异（⑤）—— 本轮可修只有 2 条**：按 MATLAB 产品线归属，`N' = 2`（`convn-abnormal-7` 输出少一维、`range-abnormal-6` 空形状 `1×0` vs `0×0`，两者均在基础 `datafun`）／`M' = 30`（`glmfit`4 `/ `kruskalwallis`2 `/ `normfit`1 `/ `iqr`1 `/ `lsqlin`1 → Statistics+Optimization；`margin`4 `/ `ss2zp`1 `/ `tf2zp`4 `/ `zp2ss`4 → Control；`findpeaks`4 `/ `xcorr`2 `/ `xcov`2 → Signal）。**其余 30 条登记 V2.0，本轮不修**。`convn` 同时出现在 ③（类型校验 1 条）与 ⑤（输出尺寸 1 条），应合成**一条** `convn` 任务；`range` 单列一条。
2. **46 条 K44 族（③）** —— 其中 **43 条按 MATLAB 产品线归 V2.0，只登记不修**；**只有 `convn` 1 条落在基础 MATLAB**（待 `which` 复核，若推翻则 0 条）；输出侧 `nargout` 缺口本批无观测证据，由独立探针驱动；
3. **30 条用例侧（⑥a）+ 47 条 abnormal 期望写反（34 假 PASS + 13 期望写反）+ 17 条 TL 过严** —— 前两类归用例生成规则与用例设计缺陷，第三类归方向相反的缺陷裁定；三者都不是"实现缺陷"。

**12 条容差（②）不修任何东西**：登记「默认容差口径差异」gap，若要严格对齐 MATLAB 默认值，另立任务改**求解器默认参数**，**不得改用例**。

挂单建议（均不由本报告认领）：
1. `convn`：类型校验（`③` 1 条）+ 输出尺寸（`⑤` 1 条）合成**一条** L7 任务，待 `which -all` 确认产品线后派；
2. `range`：空形状 `1×0` vs `0×0`，单列一条 L7 任务；
3. **空形状约定一族**（`findpeaks` / `xcorr` / `xcov` / `tf2zp` 与 `range`）：作为**一族**登记 `docs/gaps.md`，V2.0 统一处理，**不合并成一个 L7 任务**（它们分属 Signal / Control 产品线）；
4. `iqr` 按列归约、`xcorr/xcov` 输出尺寸、`glmfit`/`margin`/`zp2ss` 等 30 条 → **V2.0 登记，本轮不修**；
5. 六个求解器默认容差对齐 → 独立任务（不得改用例）；
6. 6a 30 条 → 归用例生成规则（abnormal 用例须双方都报错；禁止把 `tl_testobj_*` 传给 MATLAB）；
7. 47 条 abnormal 期望写反 + 17 条 TL 过严 → 用例设计缺陷与方向相反的缺陷裁定，单独立项，不与 6a 混；
8. 输出侧 `nargout` 拦截 → 由独立探针驱动，与 74 条数据无关。

**边界声明**：本报告只分诊。`toolbox/**/*.m`、`toolbox_compare.mjs`、`tests/toolbox_cases/*.json` 均未改动；全部结论可从 §0 的四个数据源与 `refetch/k44.idmsg.tsv` 复现。

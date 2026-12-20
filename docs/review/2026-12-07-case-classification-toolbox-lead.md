# 对拍用例分类归因：151 WARN / 275 KNOWN / 52 SKIP 逐条明细与隐藏缺口识别

- 作者：toolbox-lead
- 日期：2026-12-07
- 数据源：`docs/testing/toolbox-report.md`（2026-12-07 00:21 全量对拍产物，3208 用例 / 458 函数 / MATLAB R2026a），源文件 SHA-256 `4224E6639E8C95D5C8BB7096837F67B64078F93E2B74ABA46E92BF792A76257F`
- 性质：**只读分析**。未修改任何实现、用例文件、`parity` 文档；本文件为唯一新增产物
- 解析与复现脚本：`target/tmp-classify/{parse.mjs,analyze2.mjs,dump.mjs,rerun.mjs,rerun_stats.mjs,summarize.mjs}`，中间数据 `rows2.json` / `rerun.json` / `details.txt`

---

## 0. 结论摘要（先看这 6 条）

| # | 结论 | 关键数字 |
|---:|---|---|
| 1 | 题目给的 5 个数字可完整复算，五类互斥不重叠 | 2728 + 2 + 151 + 275 + 52 = **3208** = 全量用例数 ✓ |
| 2 | **KNOWN 里有 213 / 275（77.5%）不是函数失败**：函数已算出结果，是**报告序列化阶段**（`v = x(:)` 对标量）撞上内核 K2 才报错 | SERIALIZE 213 / FUNC 62，涉及 56 个函数 |
| 3 | 真正"调用阶段就失败"的 KNOWN 只有 62 条 / 29 个函数，集中在图像形态学与 control 变换 | 见 §6.2 |
| 4 | WARN 151 条里**零条**是「数值不对却只报 warn」（数值超差一律判 FAIL，见 R11）；但 52 条是「TensorLab 与 MATLAB 在输入校验/支持范围上真有分歧」，另有 3 条是 TensorLab 静默接受非法输入并返回结果 | W-A2 21 + W-B2 31 + W-C1 过宽 3 |
| 5 | WARN 里有 33 条与 KNOWN 的 213 条**同因**：都是内核 K2 卡在序列化，被记成两个不同的桶 | W-B1 33 |
| 6 | `56` 与 `52` 不是同一维度的数字 | 56 = 被排除出 MATLAB 批处理的**用例数**；52 = 最终判 SKIP 的用例数；差的 4 条不是"少了"，而是这 56 条里有 21 条判 KNOWN、16 条判 PASS，同时 SKIP 里还含 33 条函数级 `matlab:false` |

---

## 1. 方法与可复现性

### 1.1 解析口径

从报告逐行解析明细表（格式 `| \`用例ID\` | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |`），按 `## \`函数名\`` 段落归属函数：

```
node target/tmp-classify/parse.mjs     # 解析 32 个分类文件 → rows.json，核对 5 个桶计数
node target/tmp-classify/analyze2.mjs  # 重建 matlab 标志 / 绘图排除，输出规则分布
node target/tmp-classify/rerun.mjs     # 复跑 112 个相关函数的 TL 脚本，定位报错阶段（FUNC / SERIALIZE）
node target/tmp-classify/rerun_stats.mjs
```

**计数自校验**（必须通过才算数据可用）：

- 解析行数 = **3208**，与报告汇总 "用例 3208" 一致；
- 五个桶逐一对齐：PASS **2728** / FAIL **2** / WARN **151** / KNOWN **275** / SKIP **52**；
- 函数数 = **458**，与报告 "函数 458" 一致。

### 1.2 关键补充实验：报错发生在哪个阶段

报告本身不区分「函数算不出来」与「函数算出来了、但序列化结果时出错」。为此把 `tests/toolbox_compare.mjs` 生成的 TL 脚本（`target/toolbox-tests/tl/<fn>.m`，含 `clear;` + 用例代码 + 序列化代码）**原样复跑**一遍，逐用例记录：

- `FUNC`：该用例 `BEGIN` 之前就出现 `ERR` → 错误发生在**被测函数调用内**；
- `SERIALIZE`：先出现 `BEGIN`/`V` 行、之后才 `ERR` → 函数**已经算出数值**，错误发生在**报告序列化代码**（`d = size(x); v = x(:);`）；
- `OK`：复跑无错。

复跑覆盖 **112 个函数 / 784 个用例**，无一超时。样例（`ga`）：

```text
CASE ga-normal-1
V 0.9958232763911123 0.0000000000000000     ← x 已算出
V 2.0000603258502689 0.0000000000000000
ERR ga-normal-1 Slicing only supported on tensors   ← 随后序列化 fval（标量）时撞 K2
```

> 结论：这类用例的报告判定是 KNOWN，但**函数本身跑通了**；它从未与 MATLAB 比对过，正确状态是「**未验证**」而不是「已知限制」。

---

## 2. 判定规则条文（可复用，非逐条手判）

### 2.1 一级规则：直接来自 runner 的判定代码

规则完全由 `tests/toolbox_compare.mjs` L441–506 决定。把代码逻辑抄成条文：

| 规则 | 触发条件 | 判定 | 说明文本形态 |
|---|---|---|---|
| **R1** | 该用例超时 / 进程崩溃 / 无任何 TL 结果 | `FAIL` | `TensorLab 超时（>30s…）` / `TensorLab 崩溃：…` |
| **R2** | `kind=abnormal` 且 TL **未报错** | `WARN` | `TensorLab 接受了越界输入（未报错）` |
| **R3** | `kind=abnormal` 且 TL 报错，且 MATLAB 未报错 | `WARN` | `TensorLab 按预期报错：…；MATLAB 接受了该输入` |
| **R4** | `kind=abnormal` 且 TL 报错（其余情形，含无 MATLAB 对照） | `PASS` | `TensorLab 按预期报错：…` |
| **R5** | `kind≠abnormal` 且 TL 报错，错误命中 `kernelLimit()`（K2/K21/K38 文本） | `KNOWN` | `RunMat 内核限制 K2/K21：…` |
| **R6** | `kind≠abnormal` 且 TL 报错，MATLAB 也报错 | `WARN` | `双方均报错：…` |
| **R7** | `kind≠abnormal` 且 TL 报错，其余（MATLAB ok / 无对照） | `FAIL` | `TensorLab 报错：…` |
| **R8** | TL ok 且该函数 `matlab:false`（含被绘图正则排除者） | `SKIP` | `未与 MATLAB 对比（无对应函数/工具箱）` |
| **R9** | TL ok 且 MATLAB 报错 | `WARN` | `MATLAB 报错：…` |
| **R10** | TL ok、MATLAB ok、数值在 tol 内、但形状不同 | `WARN` | `shape mismatch（数值一致，形状不同）` |
| **R11** | TL ok、MATLAB ok、`max_abs<=tol || max_rel<=tol` 且形状一致 | `PASS` | `max_abs=… max_rel=…` |

> 注意 R5 的关键取舍：**`kernelLimit()` 只在 `kind≠abnormal` 分支生效**（runner L464 位于 L453 的 `abnormal` 分支之后）。于是「内核限制恰好出现在 abnormal 用例」时，会被 R3 吞掉记成 WARN —— 这就是 §5 中 W-B1 的来源。

### 2.2 二级规则：本次新增，用于把桶内条目落到「四级归因」

一级规则只决定**桶**，不决定**性质**。本报告追加两条可机械执行的二级规则：

**S1（细分键）**：`桶 × MATLAB 侧结果类型`。MATLAB 侧只有三种：`ok` / `error` / `N/A`（无对照）。

| WARN 细分 | 条件 | 默认归因 |
|---|---|---|
| `W-A1` | R2 且 MATLAB **也 ok** | ④ 容差内正常差异（**用例设计不成立**，无参考价值） |
| `W-A2` | R2 且 MATLAB **error** | ② 真实缺口（**缺输入校验**，小） |
| `W-A3` | R2 且 MATLAB **N/A** | ③ 不可判（无参考） |
| `W-B1` | R3 且报错阶段 = **SERIALIZE** | ③ **度量缺陷**（非函数缺口） |
| `W-B2` | R3 且报错阶段 = **FUNC** | ② 真实缺口（**校验过严/实现范围窄**，小~中） |
| `W-C1` | R9（TL ok, MATLAB error） | 分两种：用例/环境副作用（如 MATLAB 持久化状态污染）或 TL 过宽 |
| `W-D1` | R10 | ④ 容差内正常差异 |

**S2（报错阶段键）**：`KNOWN` 再按 §1.2 的 `FUNC` / `SERIALIZE` 二分：

| KNOWN 细分 | 条件 | 归因 |
|---|---|---|
| `K-FUNC` | 报错发生在函数调用内 | ② 已登记已知差异（**真·内核限制**，见 `docs/gaps.md` L88 K2 / L104 K21 / L120 K38） |
| `K-SER` | 函数已算出值、序列化阶段报错 | ③ **度量缺陷**（结果未经比对 → **未验证**，不得记「已知限制」） |

### 2.3 四级归因定义（本报告统一口径）

| 级别 | 含义 | 典型判据 |
|---|---|---|
| ① 真实缺口 | 功能不可用 / 语义与 MATLAB 不符，需改代码 | `FAIL`；`W-A2`；`W-B2`；`W-C1` 中 TL 过宽者 |
| ② 已登记已知差异 | 有明确登记位置的既知限制 | `K-FUNC`（K2/K21/K38） |
| ③ 环境或工具限制 | 参考侧不可用 / 度量手段受限 | `SKIP`；`K-SER`；`W-B1`；`W-A3`；MATLAB 图形栈排除 |
| ④ 容差内正常差异 | 数值在 tol 内、或双方行为一致、或用例本身不成立 | 形状差异；双方均报错；`W-A1`；`W-C1` 中的状态污染 |

---

## 3. 四级归因汇总

| 归因级别 | 条数 | 占非 PASS 总数 | 构成 |
|---|---:|---:|---|
| ①真实缺口 | 59 | 12.3% | WARN:W-B2=31；WARN:W-A2=21；WARN:W-C1=3；WARN:W-B1=2；FAIL:—=2 |
| ②已登记已知差异 | 62 | 12.9% | KNOWN:K1/FUNC=51；KNOWN:K3/FUNC=9；KNOWN:K2/FUNC=2 |
| ③环境或工具限制 | 302 | 62.9% | KNOWN:K1/SERIALIZE=153；SKIP:—=52；KNOWN:K3/SERIALIZE=39；WARN:W-B1=31；KNOWN:K2/SERIALIZE=21；WARN:W-A3=6 |
| ④容差内/用例不成立 | 57 | 11.9% | WARN:W-A1=33；WARN:W-C1=21；WARN:W-D1=3 |
| **合计** | **480** | 100% | WARN 151 + KNOWN 275 + SKIP 52 + FAIL 2 |

> 非 PASS 条目总数 480 = 151 + 275 + 52 + 2。任何「其他/杂项」类目在本报告为 **0 条**（全部落到上述四级 + 具体细分键）。

---

## 4. SKIP 52 条逐条原因（含 56 vs 52 的解释）

### 4.1 56 与 52 为什么不同

两个数字来自**不同维度**，不是同一个集合的两种数法：

| 数字 | 定义 | 来源 |
|---|---|---|
| **56** | `matlab:true` 的用例中，命中 `GRAPHICS_RE`（`plot/figure/bode/anova1/...` 或 `spectrum` 等会建图窗的调用）而被**排除出 MATLAB 批处理**的用例数 | runner L228–236；本次用同一正则对 32 个用例文件重算，得 **56**，与基线日志 `跳过 56 个绘图用例` 完全一致 ✓ |
| **52** | 最终判定为 `SKIP` 的用例数 | runner L476：`tl.ok && (!c.matlab)` |

这 56 条被排除后 `c.matlab` 被置 false，但它们**不必然**判 SKIP —— 还取决于 TL 侧结果：

- TL 侧正常（非 abnormal、无报错）→ R8 → **SKIP**；
- TL 侧 abnormal 用例未报错 → R2 → **WARN**；
- TL 侧撞内核限制 → R5 → **KNOWN**；
- TL 侧按预期报错（abnormal）→ R4 → **PASS**。

本次实测的分布：

| 绘图排除的 56 条最终判定 | 条数 |
|---|---:|
| KNOWN | 21 |
| SKIP | 19 |
| PASS | 16 |
| **合计** | **56** |

因此 **56 = 19(SKIP) + 21(KNOWN) + 16(PASS)** 才成立；反向看 **SKIP 52 = 19(绘图排除) + 33(函数级 matlab:false)**。两个数字都对，但**不能互相解释**。

### 4.2 SKIP 52 条逐条

| 函数 | 条数 | 用例 ID | 原因 |
|---|---:|---|---|
| `pzplot` | 5 | pzplot-normal-1, pzplot-normal-2, pzplot-normal-3, pzplot-boundary-4, pzplot-boundary-5 | 绘图栈排除（无 MATLAB 对照） |
| `maxNumCompThreads` | 5 | maxNumCompThreads-normal-1, maxNumCompThreads-normal-2, maxNumCompThreads-normal-3, maxNumCompThreads-boundary-4, maxNumCompThreads-boundary-5 | 函数级 matlab:false（无对应 MATLAB 实现） |
| `imnoise` | 5 | imnoise-normal-1, imnoise-normal-2, imnoise-normal-3, imnoise-boundary-4, imnoise-boundary-5 | 函数级 matlab:false（无对应 MATLAB 实现） |
| `btri` | 5 | btri-normal-1, btri-normal-2, btri-normal-3, btri-boundary-4, btri-boundary-5 | 函数级 matlab:false（无对应 MATLAB 实现） |
| `istft` | 5 | istft-normal-1, istft-normal-2, istft-normal-3, istft-boundary-4, istft-boundary-5 | 函数级 matlab:false（无对应 MATLAB 实现） |
| `pspectrum` | 5 | pspectrum-normal-1, pspectrum-normal-2, pspectrum-normal-3, pspectrum-boundary-4, pspectrum-boundary-5 | 函数级 matlab:false（无对应 MATLAB 实现） |
| `anova2` | 5 | anova2-normal-1, anova2-normal-2, anova2-normal-3, anova2-boundary-4, anova2-boundary-5 | 绘图栈排除（无 MATLAB 对照） |
| `kalman` | 4 | kalman-normal-1, kalman-normal-2, kalman-boundary-4, kalman-boundary-5 | 函数级 matlab:false（无对应 MATLAB 实现） |
| `stft` | 4 | stft-normal-2, stft-normal-3, stft-boundary-4, stft-boundary-5 | 函数级 matlab:false（无对应 MATLAB 实现） |
| `bode` | 3 | bode-normal-1, bode-normal-2, bode-normal-3 | 绘图栈排除（无 MATLAB 对照） |
| `bodemag` | 3 | bodemag-normal-1, bodemag-normal-2, bodemag-normal-3 | 绘图栈排除（无 MATLAB 对照） |
| `nichols` | 3 | nichols-normal-1, nichols-normal-2, nichols-normal-3 | 绘图栈排除（无 MATLAB 对照） |

**函数级 `matlab:false` 的函数**（`matlab:false` 是函数级声明，故其全部用例都不进 MATLAB 批处理）：`allmargin`(7/7)、`kalman`(7/7)、`maxNumCompThreads`(7/7)、`imnoise`(7/7)、`btri`(7/7)、`ga`(7/8)、`particleswarm`(7/8)、`patternsearch`(7/8)、`simulannealbnd`(7/8)、`istft`(7/7)、`pspectrum`(7/7)、`stft`(7/7)

---

## 5. WARN 151 条逐条（细分 + 证据）

### 5.1 分布

| 细分 | 条数 | 函数数 | 归因 | 处理建议 |
|---|---:|---:|---|---|
| `W-A1` 越界用例被接受，且 MATLAB 也接受 → 用例设计不成立（无参考价值） | 33 | 27 | — | ④ 用例设计不成立：该 abnormal 用例 MATLAB 也接受 → 改用例（换成 MATLAB 真会拒绝的输入） |
| `W-B1` TensorLab 报错但 MATLAB 接受，且报错来自内核 K2 序列化阶段 → 度量缺陷（非函数缺口） | 33 | 23 | — | ③ 度量缺陷：函数已跑通，是序列化撞 K2 → **先修度量**（runner 序列化标量），再重判 |
| `W-B2` TensorLab 报错但 MATLAB 接受，报错发生在函数调用内 → TensorLab 校验过严/实现缺口 | 31 | 23 | — | ① 校验过严/实现范围窄（小~中） |
| `W-C1` TensorLab 接受但 MATLAB 报错 → 用例/环境问题为主（逐条已判） | 24 | 8 | — | ①/④ 逐条判：状态污染改用例；TL 过宽补校验 |
| `W-A2` 越界用例被接受，MATLAB 报错 → TensorLab 缺输入校验（真实差异，小） | 21 | 20 | — | ① 补输入校验（成本小） |
| `W-A3` 越界用例被接受，无 MATLAB 对照（matlab:false 函数） | 6 | 4 | — | ③ 无参考，暂不可判；建议补 MATLAB 可对比口径后再判 |
| `W-D1` 形状不同但数值一致 → 容差内正常差异 | 3 | 1 | — | ④ 容差内正常差异，无需处理 |

### 5.2 逐条明细（151 行，按细分键排序）

| # | 用例 ID | 函数 | 细分 | TensorLab | MATLAB | 证据（说明栏原文摘录） |
|---:|---|---|---|---|---|---|
| 1 | `acker-abnormal-7` | `acker` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 2 | `bwdist-abnormal-6` | `bwdist` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 3 | `bwdist-abnormal-7` | `bwdist` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 4 | `czt-abnormal-6` | `czt` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 5 | `czt-abnormal-7` | `czt` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 6 | `dct-abnormal-6` | `dct` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 7 | `dlqr-abnormal-6` | `dlqr` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 8 | `edge-abnormal-7` | `edge` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 9 | `freqs-abnormal-6` | `freqs` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 10 | `idct-abnormal-6` | `idct` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 11 | `imadjust-abnormal-6` | `imadjust` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 12 | `imclose-abnormal-6` | `imclose` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 13 | `imdilate-abnormal-6` | `imdilate` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 14 | `imerode-abnormal-6` | `imerode` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 15 | `imfill-abnormal-7` | `imfill` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 16 | `imopen-abnormal-6` | `imopen` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 17 | `imrotate-abnormal-7` | `imrotate` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 18 | `kaiser-abnormal-6` | `kaiser` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 19 | `lsqnonneg-abnormal-6` | `lsqnonneg` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 20 | `mat2gray-abnormal-6` | `mat2gray` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 21 | `nlinfit-abnormal-6` | `nlinfit` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 22 | `range-abnormal-6` | `range` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 23 | `range-abnormal-7` | `range` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 24 | `rectwin-abnormal-6` | `rectwin` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 25 | `strel-abnormal-7` | `strel` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 26 | `tf2zp-abnormal-7` | `tf2zp` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 27 | `tukeywin-abnormal-6` | `tukeywin` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 28 | `tukeywin-abnormal-7` | `tukeywin` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 29 | `xcorr-abnormal-6` | `xcorr` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 30 | `xcorr-abnormal-7` | `xcorr` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 31 | `xcov-abnormal-6` | `xcov` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 32 | `xcov-abnormal-7` | `xcov` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 33 | `zscore-abnormal-7` | `zscore` | W-A1 | ok | ok | TensorLab 接受了越界输入（未报错） |
| 34 | `convn-abnormal-6` | `convn` | W-A2 | ok | error | TensorLab 接受了越界输入（未报错） |
| 35 | `dct-abnormal-7` | `dct` | W-A2 | ok | error | TensorLab 接受了越界输入（未报错） |
| 36 | `dlqr-abnormal-7` | `dlqr` | W-A2 | ok | error | TensorLab 接受了越界输入（未报错） |
| 37 | `findpeaks-abnormal-6` | `findpeaks` | W-A2 | ok | error | TensorLab 接受了越界输入（未报错） |
| 38 | `idct-abnormal-7` | `idct` | W-A2 | ok | error | TensorLab 接受了越界输入（未报错） |
| 39 | `imadjust-abnormal-7` | `imadjust` | W-A2 | ok | error | TensorLab 接受了越界输入（未报错） |
| 40 | `imcrop-abnormal-7` | `imcrop` | W-A2 | ok | error | TensorLab 接受了越界输入（未报错） |
| 41 | `imquantize-abnormal-6` | `imquantize` | W-A2 | ok | error | TensorLab 接受了越界输入（未报错） |
| 42 | `imquantize-abnormal-7` | `imquantize` | W-A2 | ok | error | TensorLab 接受了越界输入（未报错） |
| 43 | `imrotate-abnormal-6` | `imrotate` | W-A2 | ok | error | TensorLab 接受了越界输入（未报错） |
| 44 | `imtranslate-abnormal-7` | `imtranslate` | W-A2 | ok | error | TensorLab 接受了越界输入（未报错） |
| 45 | `initial-abnormal-6` | `initial` | W-A2 | ok | error | TensorLab 接受了越界输入（未报错） |
| 46 | `kaiser-abnormal-7` | `kaiser` | W-A2 | ok | error | TensorLab 接受了越界输入（未报错） |
| 47 | `label2rgb-abnormal-6` | `label2rgb` | W-A2 | ok | error | TensorLab 接受了越界输入（未报错） |
| 48 | `mle-abnormal-7` | `mle` | W-A2 | ok | error | TensorLab 接受了越界输入（未报错） |
| 49 | `optimget-abnormal-6` | `optimget` | W-A2 | ok | error | TensorLab 接受了越界输入（未报错） |
| 50 | `place-abnormal-7` | `place` | W-A2 | ok | error | TensorLab 接受了越界输入（未报错） |
| 51 | `rectwin-abnormal-7` | `rectwin` | W-A2 | ok | error | TensorLab 接受了越界输入（未报错） |
| 52 | `ss2tf-abnormal-6` | `ss2tf` | W-A2 | ok | error | TensorLab 接受了越界输入（未报错） |
| 53 | `upfirdn-abnormal-7` | `upfirdn` | W-A2 | ok | error | TensorLab 接受了越界输入（未报错） |
| 54 | `zscore-abnormal-6` | `zscore` | W-A2 | ok | error | TensorLab 接受了越界输入（未报错） |
| 55 | `imnoise-abnormal-6` | `imnoise` | W-A3 | ok | N/A | TensorLab 接受了越界输入（未报错） |
| 56 | `imnoise-abnormal-7` | `imnoise` | W-A3 | ok | N/A | TensorLab 接受了越界输入（未报错） |
| 57 | `istft-abnormal-6` | `istft` | W-A3 | ok | N/A | TensorLab 接受了越界输入（未报错） |
| 58 | `pspectrum-abnormal-7` | `pspectrum` | W-A3 | ok | N/A | TensorLab 接受了越界输入（未报错） |
| 59 | `stft-abnormal-6` | `stft` | W-A3 | ok | N/A | TensorLab 接受了越界输入（未报错） |
| 60 | `stft-abnormal-7` | `stft` | W-A3 | ok | N/A | TensorLab 接受了越界输入（未报错） |
| 61 | `bwconncomp-abnormal-7` | `bwconncomp` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 62 | `bwlabel-abnormal-7` | `bwlabel` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 63 | `chi2inv-abnormal-6` | `chi2inv` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 64 | `chi2inv-abnormal-7` | `chi2inv` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 65 | `chi2pdf-abnormal-6` | `chi2pdf` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 66 | `convn-abnormal-7` | `convn` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 67 | `evalfr-abnormal-6` | `evalfr` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 68 | `fcdf-abnormal-6` | `fcdf` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 69 | `findpeaks-abnormal-7` | `findpeaks` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 70 | `fmincon-abnormal-7` | `fmincon` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 71 | `freqresp-abnormal-6` | `freqresp` | W-B1 | error: Slicing assignment only supported… | ok | TensorLab 按预期报错：Slicing assignment only supported on tensors or string arrays；MA… |
| 72 | `goertzel-abnormal-6` | `goertzel` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 73 | `goertzel-abnormal-7` | `goertzel` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 74 | `imcrop-abnormal-6` | `imcrop` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 75 | `iqr-abnormal-6` | `iqr` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 76 | `iqr-abnormal-7` | `iqr` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 77 | `lsqlin-abnormal-7` | `lsqlin` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 78 | `moment-abnormal-6` | `moment` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 79 | `moment-abnormal-7` | `moment` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 80 | `normfit-abnormal-6` | `normfit` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 81 | `normfit-abnormal-7` | `normfit` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 82 | `optimget-abnormal-7` | `optimget` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 83 | `paren-abnormal-6` | `paren` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 84 | `paren-abnormal-7` | `paren` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 85 | `punct-abnormal-6` | `punct` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 86 | `punct-abnormal-7` | `punct` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 87 | `sortrowsc-abnormal-6` | `sortrowsc` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 88 | `sortrowsc-abnormal-7` | `sortrowsc` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 89 | `subsindex-abnormal-6` | `subsindex` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 90 | `subsindex-abnormal-7` | `subsindex` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 91 | `vartest-abnormal-6` | `vartest` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 92 | `zp2tf-abnormal-6` | `zp2tf` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 93 | `zp2tf-abnormal-7` | `zp2tf` | W-B1 | error: Slicing only supported on tensors | ok | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| 94 | `avifinfo-abnormal-6` | `avifinfo` | W-B2 | error: expected at least 1 args, got 0 | ok | TensorLab 按预期报错：expected at least 1 args, got 0；MATLAB 接受了该输入 |
| 95 | `calendar-abnormal-7` | `calendar` | W-B2 | error: Not enough input arguments. | ok | TensorLab 按预期报错：Not enough input arguments.；MATLAB 接受了该输入 |
| 96 | `cdf2rdf-abnormal-6` | `cdf2rdf` | W-B2 | error: Inputs must be square matrices of… | ok | TensorLab 按预期报错：Inputs must be square matrices of the same size.；MATLAB 接受了该输入 |
| 97 | `cdf2rdf-abnormal-7` | `cdf2rdf` | W-B2 | error: The second input must be diagonal… | ok | TensorLab 按预期报错：The second input must be diagonal.；MATLAB 接受了该输入 |
| 98 | `chi2pdf-abnormal-7` | `chi2pdf` | W-B2 | error: gammaln: input must be nonnegativ… | ok | TensorLab 按预期报错：gammaln: input must be nonnegative: input values must be nonnega… |
| 99 | `cholupdate-abnormal-7` | `cholupdate` | W-B2 | error: The first input must be upper tri… | ok | TensorLab 按预期报错：The first input must be upper triangular.；MATLAB 接受了该输入 |
| 100 | `decic-abnormal-7` | `decic` | W-B2 | error: decic: number of free components … | ok | TensorLab 按预期报错：decic: number of free components (2) must equal the number of eq… |
| 101 | `fcdf-abnormal-7` | `fcdf` | W-B2 | error: gammaln: input must be nonnegativ… | ok | TensorLab 按预期报错：gammaln: input must be nonnegative: input values must be nonnega… |
| 102 | `fminsearch-abnormal-6` | `fminsearch` | W-B2 | error: x0 must have at least 2 elements … | ok | TensorLab 按预期报错：x0 must have at least 2 elements (use fminbnd for 1-D)；MATLAB 接受… |
| 103 | `fminsearch-abnormal-7` | `fminsearch` | W-B2 | error: x0 must have at least 2 elements … | ok | TensorLab 按预期报错：x0 must have at least 2 elements (use fminbnd for 1-D)；MATLAB 接受… |
| 104 | `imresize-abnormal-7` | `imresize` | W-B2 | error: SCALE must be a positive number | ok | TensorLab 按预期报错：SCALE must be a positive number；MATLAB 接受了该输入 |
| 105 | `logm-abnormal-7` | `logm` | W-B2 | error: Matrix logarithm of a singular ma… | ok | TensorLab 按预期报错：Matrix logarithm of a singular matrix does not exist.；MATLAB 接受了… |
| 106 | `months-abnormal-7` | `months` | W-B2 | error: semantic function months expected… | ok | TensorLab 按预期报错：semantic function months expected 2 inputs, got 3；MATLAB 接受了该输入 |
| 107 | `normest-abnormal-6` | `normest` | W-B2 | error: Tolerance must be a nonnegative s… | ok | TensorLab 按预期报错：Tolerance must be a nonnegative scalar.；MATLAB 接受了该输入 |
| 108 | `normest-abnormal-7` | `normest` | W-B2 | error: Tolerance must be a nonnegative s… | ok | TensorLab 按预期报错：Tolerance must be a nonnegative scalar.；MATLAB 接受了该输入 |
| 109 | `pagelsqminnorm-abnormal-6` | `pagelsqminnorm` | W-B2 | error: A and B must have the same number… | ok | TensorLab 按预期报错：A and B must have the same number of pages.；MATLAB 接受了该输入 |
| 110 | `parallel-abnormal-6` | `parallel` | W-B2 | error: LoadMember on non-object | ok | TensorLab 按预期报错：LoadMember on non-object；MATLAB 接受了该输入 |
| 111 | `parallel-abnormal-7` | `parallel` | W-B2 | error: LoadMember on non-object | ok | TensorLab 按预期报错：LoadMember on non-object；MATLAB 接受了该输入 |
| 112 | `pca-abnormal-6` | `pca` | W-B2 | error: X must have at least two rows | ok | TensorLab 按预期报错：X must have at least two rows；MATLAB 接受了该输入 |
| 113 | `pca-abnormal-7` | `pca` | W-B2 | error: X must have at least two rows | ok | TensorLab 按预期报错：X must have at least two rows；MATLAB 接受了该输入 |
| 114 | `rgb2ycbcr-abnormal-6` | `rgb2ycbcr` | W-B2 | error: RGB must be an M-by-N-by-3 image | ok | TensorLab 按预期报错：RGB must be an M-by-N-by-3 image；MATLAB 接受了该输入 |
| 115 | `series-abnormal-6` | `series` | W-B2 | error: LoadMember on non-object | ok | TensorLab 按预期报错：LoadMember on non-object；MATLAB 接受了该输入 |
| 116 | `series-abnormal-7` | `series` | W-B2 | error: LoadMember on non-object | ok | TensorLab 按预期报错：LoadMember on non-object；MATLAB 接受了该输入 |
| 117 | `ss2tf-abnormal-7` | `ss2tf` | W-B2 | error: ss2tf currently supports single-i… | ok | TensorLab 按预期报错：ss2tf currently supports single-input systems only；MATLAB 接受了该输入 |
| 118 | `ss2zp-abnormal-7` | `ss2zp` | W-B2 | error: semantic function ss2zp expected … | ok | TensorLab 按预期报错：semantic function ss2zp expected 4 inputs, got 5；MATLAB 接受了该输入 |
| 119 | `tf2ss-abnormal-6` | `tf2ss` | W-B2 | error: denominator leading coefficient m… | ok | TensorLab 按预期报错：denominator leading coefficient must be non-zero；MATLAB 接受了该输入 |
| 120 | `tf2ss-abnormal-7` | `tf2ss` | W-B2 | error: Index 1 out of bounds (1 to 0) | ok | TensorLab 按预期报错：Index 1 out of bounds (1 to 0)；MATLAB 接受了该输入 |
| 121 | `wiener2-abnormal-6` | `wiener2` | W-B2 | error: the neighbourhood size must be od… | ok | TensorLab 按预期报错：the neighbourhood size must be odd and positive；MATLAB 接受了该输入 |
| 122 | `wiener2-abnormal-7` | `wiener2` | W-B2 | error: the neighbourhood size must be od… | ok | TensorLab 按预期报错：the neighbourhood size must be odd and positive；MATLAB 接受了该输入 |
| 123 | `ycbcr2rgb-abnormal-6` | `ycbcr2rgb` | W-B2 | error: YCBCR must be an M-by-N-by-3 imag… | ok | TensorLab 按预期报错：YCBCR must be an M-by-N-by-3 image；MATLAB 接受了该输入 |
| 124 | `zp2ss-abnormal-7` | `zp2ss` | W-B2 | error: denominator must have degree at l… | ok | TensorLab 按预期报错：denominator must have degree at least 1；MATLAB 接受了该输入 |
| 125 | `addpref-boundary-4` | `addpref` | W-C1 | ok | error | MATLAB 报错：MATLAB:addpref:PreferenceAlreadyExists 棰勮椤� "p" 宸插瓨鍦ㄤ簬缁� "tl_addpref_… |
| 126 | `addpref-boundary-5` | `addpref` | W-C1 | ok | error | MATLAB 报错：MATLAB:addpref:PreferenceAlreadyExists 棰勮椤� "n" 宸插瓨鍦ㄤ簬缁� "tl_addpref_… |
| 127 | `addpref-normal-1` | `addpref` | W-C1 | ok | error | MATLAB 报错：MATLAB:addpref:PreferenceAlreadyExists 棰勮椤� "a" 宸插瓨鍦ㄤ簬缁� "tl_addpref_… |
| 128 | `addpref-normal-2` | `addpref` | W-C1 | ok | error | MATLAB 报错：MATLAB:addpref:PreferenceAlreadyExists 棰勮椤� "v" 宸插瓨鍦ㄤ簬缁� "tl_addpref_… |
| 129 | `addpref-normal-3` | `addpref` | W-C1 | ok | error | MATLAB 报错：MATLAB:addpref:PreferenceAlreadyExists 棰勮椤� "s" 宸插瓨鍦ㄤ簬缁� "tl_addpref_… |
| 130 | `findpeaks-boundary-5` | `findpeaks` | W-C1 | ok | error | MATLAB 报错：signal:findpeaks:emptyDataSet 鏁版嵁闆嗗繀椤诲寘鍚嚦灏� 3 涓噰鏍枫€� |
| 131 | `gmres-boundary-5` | `gmres` | W-C1 | ok | error | MATLAB 报错：MATLAB:gmres:PreConditioner1Size 棰勬潯浠跺瓙蹇呴』鏄ぇ灏忎负 5 鐨勬柟闃垫墠鑳戒笌闂澶у皬鍖归厤銆… |
| 132 | `initial-boundary-5` | `initial` | W-C1 | ok | error | MATLAB 报错：Control:analysis:utCheckComputability1 浠呯姸鎬佺┖闂存ā鍨嬫敮鎸佸垵濮嬫潯浠跺搷搴斻€� |
| 133 | `initial-normal-1` | `initial` | W-C1 | ok | error | MATLAB 报错：Control:analysis:utCheckComputability1 浠呯姸鎬佺┖闂存ā鍨嬫敮鎸佸垵濮嬫潯浠跺搷搴斻€� |
| 134 | `initial-normal-2` | `initial` | W-C1 | ok | error | MATLAB 报错：Control:analysis:utCheckComputability1 浠呯姸鎬佺┖闂存ā鍨嬫敮鎸佸垵濮嬫潯浠跺搷搴斻€� |
| 135 | `initial-normal-3` | `initial` | W-C1 | ok | error | MATLAB 报错：Control:analysis:utCheckComputability1 浠呯姸鎬佺┖闂存ā鍨嬫敮鎸佸垵濮嬫潯浠跺搷搴斻€� |
| 136 | `mle-boundary-4` | `mle` | W-C1 | ok | error | MATLAB 报错：stats:internal:parseArgs:WrongNumberArgs 鍙傛暟鐨勬暟鐩笉姝ｇ‘銆� |
| 137 | `mle-normal-2` | `mle` | W-C1 | ok | error | MATLAB 报错：stats:internal:parseArgs:WrongNumberArgs 鍙傛暟鐨勬暟鐩笉姝ｇ‘銆� |
| 138 | `optimget-boundary-5` | `optimget` | W-C1 | ok | error | MATLAB 报错：MATLAB:optimget:InvalidPropName 閫夐」鍚嶇О 'Missing' 鏃犳硶璇嗗埆銆傛湁鍏冲彲鑳藉€硷紝璇峰弬闃… |
| 139 | `sortrowsc-boundary-4` | `sortrowsc` | W-C1 | ok | error | MATLAB 报错：MATLAB:sortrowsc:ColNotNumeric 绗簩涓弬鏁板繀椤讳负鍙岀簿搴﹀€笺€� |
| 140 | `sortrowsc-boundary-5` | `sortrowsc` | W-C1 | ok | error | MATLAB 报错：MATLAB:sortrowsc:ColNotNumeric 绗簩涓弬鏁板繀椤讳负鍙岀簿搴﹀€笺€� |
| 141 | `sortrowsc-normal-1` | `sortrowsc` | W-C1 | ok | error | MATLAB 报错：MATLAB:sortrowsc:ColNotNumeric 绗簩涓弬鏁板繀椤讳负鍙岀簿搴﹀€笺€� |
| 142 | `sortrowsc-normal-2` | `sortrowsc` | W-C1 | ok | error | MATLAB 报错：MATLAB:sortrowsc:ColNotNumeric 绗簩涓弬鏁板繀椤讳负鍙岀簿搴﹀€笺€� |
| 143 | `sortrowsc-normal-3` | `sortrowsc` | W-C1 | ok | error | MATLAB 报错：MATLAB:sortrowsc:ColNotNumeric 绗簩涓弬鏁板繀椤讳负鍙岀簿搴﹀€笺€� |
| 144 | `tfdata-boundary-4` | `tfdata` | W-C1 | ok | error | MATLAB 报错：MATLAB:math:mustBeNumericCharOrLogical 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鏁板€笺€佸瓧绗︽垨閫昏緫… |
| 145 | `tfdata-boundary-5` | `tfdata` | W-C1 | ok | error | MATLAB 报错：MATLAB:math:mustBeNumericCharOrLogical 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鏁板€笺€佸瓧绗︽垨閫昏緫… |
| 146 | `tfdata-normal-1` | `tfdata` | W-C1 | ok | error | MATLAB 报错：MATLAB:math:mustBeNumericCharOrLogical 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鏁板€笺€佸瓧绗︽垨閫昏緫… |
| 147 | `tfdata-normal-2` | `tfdata` | W-C1 | ok | error | MATLAB 报错：MATLAB:math:mustBeNumericCharOrLogical 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鏁板€笺€佸瓧绗︽垨閫昏緫… |
| 148 | `tfdata-normal-3` | `tfdata` | W-C1 | ok | error | MATLAB 报错：MATLAB:math:mustBeNumericCharOrLogical 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鏁板€笺€佸瓧绗︽垨閫昏緫… |
| 149 | `findpeaks-normal-1` | `findpeaks` | W-D1 | ok | ok | shape mismatch（数值一致，形状不同） |
| 150 | `findpeaks-normal-2` | `findpeaks` | W-D1 | ok | ok | shape mismatch（数值一致，形状不同） |
| 151 | `findpeaks-normal-3` | `findpeaks` | W-D1 | ok | ok | shape mismatch（数值一致，形状不同） |

### 5.3 广播缺陷与 `parallel`/`series` 报错的定级（2026-12-07 更新，**取代此前的"未定性"措辞**）

此前本文对 `parallel-abnormal-6/7`、`series-abnormal-6/7` 的 `LoadMember on non-object`、以及批量优化器的广播报错只记作"未定性"。现按实测与代码核实改为**可引用表述**（三点）：

1. **确定性复现**：`crates/tl-commands/tests/adversarial.rs:216 fn batch_optimizers_track_a_second_target()`（用例体在 `:50` 附近）稳定触发 panic，文本
   `minus: array sizes are not compatible for broadcasting: broadcast: non-singleton dimension mismatch (dimension 1: 2 vs 3)`；
2. **根因层**：广播形状校验发生在内核 `minus` 的 broadcast 前置检查里 ——"非单例维度不匹配"被判为不可广播，属内核语义层（L0–L2）判断，**不是**命令行参数解析问题，也**不是** L7 算法问题（`ga.m` 复制到隔离目录可跑出正确解）；
3. **定级**：**确定性缺陷**（可复现、有固定 panic 文本），与 `docs/review/2026-12-07-K13-batch-optim-fail-定位.md` 的 K13 归口一致（错绑目标不同 → 症状文本会变），归 **numeric-core-lead**。

**批量执行路径覆盖多少条（单列一栏）**：

| 执行路径 | 涉及用例数 | 是否受该缺陷影响 |
|---|---:|---|
| `tensorlab run <script.m>`（对拍全量走这条） | 2,129（本轮复跑）/ 3,208（基线） | **否** |
| 批量优化器 API（`batch_optimizers`） | **0** | 只在测试函数 `batch_optimizers_track_a_second_target` 内触发 |

证据：`grep -r 'batch_optimizers'` 在 `crates/*/src/*.rs`、`crates/*/tests/*.rs`、`apps/*/src/*.rs` **唯一命中**为 `crates/tl-commands/tests/adversarial.rs:216`（测试函数定义），无任何生产路径调用；`apps/tl-cli/src/*.rs` 中 `batch` 零命中；对拍链路是 `spawnSync(tlExe, ['run', <script.m>])`，逐函数起独立进程跑 `.m` 脚本，从不进入批量优化器 API。⇒ "度量修复后解锁的 244 条"里**没有一条**经由批量执行路径。

详见 `docs/review/2026-12-07-runner-metrics-fix-toolbox-lead.md` §15。

---

## 6. KNOWN 275 条（按报错阶段二分）

### 6.1 分布

| 细分 | 条数 | 函数数 | 语义 |
|---|---:|---:|---|
| `K-SER`（序列化阶段才报错） | 213 | 56 | **函数已算出结果**，序列化标量时撞 K2 → 该用例**从未与 MATLAB 比对**，实际状态是「未验证」 |
| `K-FUNC`（调用阶段就报错） | 62 | 29 | 函数**确实跑不出来**，且报错命中 K2/K21 文本 → 真·内核限制 |

> 这一条直接改变 KNOWN 的**语义**：275 里只有 62 条能称「已知限制」，其余 213 条应记「未验证」。**「KNOWN」 目前被当成「可接受的已知差异」，但其中 77.5% 连一次数值比对都没做过。**

### 6.2 KNOWN 逐函数明细（275 条全部列出 ID）

| 函数 | 条数 | K-SER | K-FUNC | 用例 ID 列表 | 备注 |
|---|---:|---:|---:|---|---|
| `allmargin` | 5 | 5 | 0 | allmargin-normal-1, allmargin-normal-2, allmargin-normal-3, allmargin-boundary-4, allmargin-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `c2d` | 5 | 5 | 0 | c2d-normal-1, c2d-normal-2, c2d-normal-3, c2d-boundary-4, c2d-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `d2c` | 5 | 5 | 0 | d2c-normal-1, d2c-normal-2, d2c-normal-3, d2c-boundary-4, d2c-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `d2d` | 5 | 5 | 0 | d2d-normal-1, d2d-normal-2, d2d-normal-3, d2d-boundary-4, d2d-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `evalfr` | 5 | 5 | 0 | evalfr-normal-1, evalfr-normal-2, evalfr-normal-3, evalfr-boundary-4, evalfr-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `isct` | 5 | 5 | 0 | isct-normal-1, isct-normal-2, isct-normal-3, isct-boundary-4, isct-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `isdt` | 5 | 5 | 0 | isdt-normal-1, isdt-normal-2, isdt-normal-3, isdt-boundary-4, isdt-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `margin` | 5 | 5 | 0 | margin-normal-1, margin-normal-2, margin-normal-3, margin-boundary-4, margin-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `minreal` | 5 | 5 | 0 | minreal-normal-1, minreal-normal-2, minreal-normal-3, minreal-boundary-4, minreal-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `parallel` | 5 | 5 | 0 | parallel-normal-1, parallel-normal-2, parallel-normal-3, parallel-boundary-4, parallel-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `series` | 5 | 5 | 0 | series-normal-1, series-normal-2, series-normal-3, series-boundary-4, series-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `ss2zp` | 5 | 5 | 0 | ss2zp-normal-1, ss2zp-normal-2, ss2zp-normal-3, ss2zp-boundary-4, ss2zp-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `tf2ss` | 5 | 5 | 0 | tf2ss-normal-1, tf2ss-normal-2, tf2ss-normal-3, tf2ss-boundary-4, tf2ss-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `tf2zp` | 5 | 5 | 0 | tf2zp-normal-1, tf2zp-normal-2, tf2zp-normal-3, tf2zp-boundary-4, tf2zp-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `zp2ss` | 5 | 5 | 0 | zp2ss-normal-1, zp2ss-normal-2, zp2ss-normal-3, zp2ss-boundary-4, zp2ss-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `bwareaopen` | 5 | 0 | 5 | bwareaopen-normal-1, bwareaopen-normal-2, bwareaopen-normal-3, bwareaopen-boundary-4, bwareaopen-boundary-5 | 全为调用期失败；err=error: [3, 3] }) to f64 |
| `bwconncomp` | 5 | 0 | 5 | bwconncomp-normal-1, bwconncomp-normal-2, bwconncomp-normal-3, bwconncomp-boundary-4, bwconncomp-boundary-5 | 全为调用期失败；err=error: [3, 3] }) to f64 |
| `bwdist` | 5 | 0 | 5 | bwdist-normal-1, bwdist-normal-2, bwdist-normal-3, bwdist-boundary-4, bwdist-boundary-5 | 全为调用期失败；err=error: [3, 3] }) to f64 |
| `bwlabel` | 5 | 0 | 5 | bwlabel-normal-1, bwlabel-normal-2, bwlabel-normal-3, bwlabel-boundary-4, bwlabel-boundary-5 | 全为调用期失败；err=error: [3, 3] }) to f64 |
| `imerode` | 5 | 0 | 5 | imerode-normal-1, imerode-normal-2, imerode-normal-3, imerode-boundary-4, imerode-boundary-5 | 全为调用期失败；err=error: cannot convert Bool(true) to f64 |
| `imfill` | 5 | 0 | 5 | imfill-normal-1, imfill-normal-2, imfill-normal-3, imfill-boundary-4, imfill-boundary-5 | 全为调用期失败；err=error: [3, 3] }) to f64 |
| `imopen` | 5 | 0 | 5 | imopen-normal-1, imopen-normal-2, imopen-normal-3, imopen-boundary-4, imopen-boundary-5 | 全为调用期失败；err=error: cannot convert Bool(false) to f64 |
| `paren` | 5 | 5 | 0 | paren-normal-1, paren-normal-2, paren-normal-3, paren-boundary-4, paren-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `punct` | 5 | 5 | 0 | punct-normal-1, punct-normal-2, punct-normal-3, punct-boundary-4, punct-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `subsindex` | 5 | 5 | 0 | subsindex-normal-1, subsindex-normal-2, subsindex-normal-3, subsindex-boundary-4, subsindex-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `fminsearch` | 5 | 5 | 0 | fminsearch-normal-1, fminsearch-normal-2, fminsearch-normal-3, fminsearch-boundary-4, fminsearch-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `fmincon` | 5 | 4 | 1 | fmincon-normal-1, fmincon-normal-2, fmincon-normal-3, fmincon-boundary-4, fmincon-boundary-5 | 混合；err=error: Slicing only supported on tensors |
| `lsqlin` | 5 | 4 | 1 | lsqlin-normal-1, lsqlin-normal-2, lsqlin-normal-3, lsqlin-boundary-4, lsqlin-boundary-5 | 混合；err=error: Slicing only supported on tensors |
| `intlinprog` | 5 | 4 | 1 | intlinprog-normal-1, intlinprog-normal-2, intlinprog-normal-3, intlinprog-boundary-4, intlinprog-boundary-5 | 混合；err=error: Slicing only supported on tensors |
| `ga` | 5 | 4 | 1 | ga-normal-1, ga-normal-2, ga-normal-3, ga-boundary-4, ga-boundary-5 | 混合；err=error: Slicing only supported on tensors |
| `particleswarm` | 5 | 5 | 0 | particleswarm-normal-1, particleswarm-normal-2, particleswarm-normal-3, particleswarm-boundary-4, particleswarm-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `patternsearch` | 5 | 4 | 1 | patternsearch-normal-1, patternsearch-normal-2, patternsearch-normal-3, patternsearch-boundary-4, patternsearch-boundary-5 | 混合；err=error: Slicing only supported on tensors |
| `simulannealbnd` | 5 | 4 | 1 | simulannealbnd-normal-1, simulannealbnd-normal-2, simulannealbnd-normal-3, simulannealbnd-boundary-4, simulannealbnd-boundary-5 | 混合；err=error: Slicing only supported on tensors |
| `kaiserord` | 5 | 5 | 0 | kaiserord-normal-1, kaiserord-normal-2, kaiserord-normal-3, kaiserord-boundary-4, kaiserord-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `chi2inv` | 5 | 5 | 0 | chi2inv-normal-1, chi2inv-normal-2, chi2inv-normal-3, chi2inv-boundary-4, chi2inv-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `iqr` | 5 | 5 | 0 | iqr-normal-1, iqr-normal-2, iqr-normal-3, iqr-boundary-4, iqr-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `moment` | 5 | 5 | 0 | moment-normal-1, moment-normal-2, moment-normal-3, moment-boundary-4, moment-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `normfit` | 5 | 5 | 0 | normfit-normal-1, normfit-normal-2, normfit-normal-3, normfit-boundary-4, normfit-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `range` | 5 | 5 | 0 | range-normal-1, range-normal-2, range-normal-3, range-boundary-4, range-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `ttest` | 5 | 5 | 0 | ttest-normal-1, ttest-normal-2, ttest-normal-3, ttest-boundary-4, ttest-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `vartest` | 5 | 5 | 0 | vartest-normal-1, vartest-normal-2, vartest-normal-3, vartest-boundary-4, vartest-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `anova1` | 5 | 5 | 0 | anova1-normal-1, anova1-normal-2, anova1-normal-3, anova1-boundary-4, anova1-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `glmfit` | 5 | 5 | 0 | glmfit-normal-1, glmfit-normal-2, glmfit-normal-3, glmfit-boundary-4, glmfit-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `kruskalwallis` | 5 | 5 | 0 | kruskalwallis-normal-1, kruskalwallis-normal-2, kruskalwallis-normal-3, kruskalwallis-boundary-4, kruskalwallis-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `optimget` | 4 | 4 | 0 | optimget-normal-1, optimget-normal-2, optimget-normal-3, optimget-boundary-4 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `freqs` | 4 | 4 | 0 | freqs-normal-2, freqs-normal-3, freqs-boundary-4, freqs-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `chi2pdf` | 4 | 4 | 0 | chi2pdf-normal-1, chi2pdf-normal-3, chi2pdf-boundary-4, chi2pdf-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `fcdf` | 4 | 4 | 0 | fcdf-normal-1, fcdf-normal-3, fcdf-boundary-4, fcdf-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `regionprops` | 3 | 2 | 1 | regionprops-normal-1, regionprops-boundary-4, regionprops-boundary-5 | 混合；err=error: Slicing only supported on tensors |
| `bode` | 2 | 0 | 2 | bode-boundary-4, bode-boundary-5 | 全为调用期失败；err=error: Slicing assignment only supported on … |
| `bodemag` | 2 | 0 | 2 | bodemag-boundary-4, bodemag-boundary-5 | 全为调用期失败；err=error: Slicing assignment only supported on … |
| `freqresp` | 2 | 0 | 2 | freqresp-boundary-4, freqresp-boundary-5 | 全为调用期失败；err=error: Slicing assignment only supported on … |
| `nichols` | 2 | 0 | 2 | nichols-boundary-4, nichols-boundary-5 | 全为调用期失败；err=error: Slicing assignment only supported on … |
| `convn` | 2 | 0 | 2 | convn-normal-3, convn-boundary-4 | 全为调用期失败；err=error: Slicing assignment only supported on … |
| `goertzel` | 2 | 2 | 0 | goertzel-boundary-4, goertzel-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `mle` | 2 | 2 | 0 | mle-normal-3, mle-boundary-5 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `acker` | 1 | 0 | 1 | acker-boundary-4 | 全为调用期失败；err=error: Slicing assignment only supported on … |
| `initial` | 1 | 0 | 1 | initial-boundary-4 | 全为调用期失败；err=error: Slicing only supported on tensors |
| `kalman` | 1 | 1 | 0 | kalman-normal-3 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `lsim` | 1 | 0 | 1 | lsim-boundary-4 | 全为调用期失败；err=error: Slicing only supported on tensors |
| `place` | 1 | 0 | 1 | place-boundary-4 | 全为调用期失败；err=error: Slicing assignment only supported on … |
| `imclose` | 1 | 0 | 1 | imclose-boundary-4 | 全为调用期失败；err=error: Slicing only supported on tensors |
| `imdilate` | 1 | 0 | 1 | imdilate-boundary-4 | 全为调用期失败；err=error: Slicing only supported on tensors |
| `medfilt2` | 1 | 0 | 1 | medfilt2-boundary-4 | 全为调用期失败；err=error: Slicing assignment only supported on … |
| `strel` | 1 | 1 | 0 | strel-boundary-4 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `uniquetol` | 1 | 1 | 0 | uniquetol-boundary-4 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `lsqnonneg` | 1 | 0 | 1 | lsqnonneg-boundary-4 | 全为调用期失败；err=error: Slicing assignment only supported on … |
| `czt` | 1 | 0 | 1 | czt-boundary-4 | 全为调用期失败；err=error: Slicing assignment only supported on … |
| `dct` | 1 | 1 | 0 | dct-boundary-4 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `findpeaks` | 1 | 1 | 0 | findpeaks-boundary-4 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `idct` | 1 | 1 | 0 | idct-boundary-4 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `kaiser` | 1 | 1 | 0 | kaiser-boundary-4 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `rectwin` | 1 | 1 | 0 | rectwin-boundary-4 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `stft` | 1 | 1 | 0 | stft-normal-1 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `xcorr` | 1 | 1 | 0 | xcorr-boundary-4 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `xcov` | 1 | 1 | 0 | xcov-boundary-4 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |
| `pca` | 1 | 0 | 1 | pca-boundary-4 | 全为调用期失败；err=error: Slicing assignment only supported on … |
| `zscore` | 1 | 1 | 0 | zscore-boundary-4 | 全为序列化缺陷（函数跑通）；err=error: Slicing only supported on tensors |

---

## 7. 两份清单（路线图直接输入）

### 7.1 WARN 中疑似真实缺口（按优先级）

**判定原则**：只有「功能上不可用 / 语义与 MATLAB 真不一致」才入清单；「用例写错」与「度量缺陷」不入。

#### 7.1.1 P1 — TensorLab 拒绝 MATLAB 接受的输入（功能范围窄，W-B2，31 条）

| 用例 ID | 函数 | TensorLab 报错 | 判读 |
|---|---|---|---|
| `avifinfo-abnormal-6` | `avifinfo` | error: expected at least 1 args, got 0 | expected at least 1 args, got 0 → MATLAB 接受 |
| `calendar-abnormal-7` | `calendar` | error: Not enough input arguments. | Not enough input arguments. → MATLAB 接受 |
| `cdf2rdf-abnormal-6` | `cdf2rdf` | error: Inputs must be square matrices of the same size. | Inputs must be square matrices of the same size. →… |
| `cdf2rdf-abnormal-7` | `cdf2rdf` | error: The second input must be diagonal. | The second input must be diagonal. → MATLAB 接受 |
| `chi2pdf-abnormal-7` | `chi2pdf` | error: gammaln: input must be nonnegative: input values must… | gammaln: input must be nonnegative: input values m… |
| `cholupdate-abnormal-7` | `cholupdate` | error: The first input must be upper triangular. | The first input must be upper triangular. → MATLAB… |
| `decic-abnormal-7` | `decic` | error: decic: number of free components (2) must equal the n… | decic: number of free components (2) must equal th… |
| `fcdf-abnormal-7` | `fcdf` | error: gammaln: input must be nonnegative: input values must… | gammaln: input must be nonnegative: input values m… |
| `fminsearch-abnormal-6` | `fminsearch` | error: x0 must have at least 2 elements (use fminbnd for 1-D… | x0 must have at least 2 elements (use fminbnd for … |
| `fminsearch-abnormal-7` | `fminsearch` | error: x0 must have at least 2 elements (use fminbnd for 1-D… | x0 must have at least 2 elements (use fminbnd for … |
| `imresize-abnormal-7` | `imresize` | error: SCALE must be a positive number | SCALE must be a positive number → MATLAB 接受 |
| `logm-abnormal-7` | `logm` | error: Matrix logarithm of a singular matrix does not exist. | Matrix logarithm of a singular matrix does not exi… |
| `months-abnormal-7` | `months` | error: semantic function months expected 2 inputs, got 3 | semantic function months expected 2 inputs, got 3 … |
| `normest-abnormal-6` | `normest` | error: Tolerance must be a nonnegative scalar. | Tolerance must be a nonnegative scalar. → MATLAB 接… |
| `normest-abnormal-7` | `normest` | error: Tolerance must be a nonnegative scalar. | Tolerance must be a nonnegative scalar. → MATLAB 接… |
| `pagelsqminnorm-abnormal-6` | `pagelsqminnorm` | error: A and B must have the same number of pages. | A and B must have the same number of pages. → MATL… |
| `parallel-abnormal-6` | `parallel` | error: LoadMember on non-object | LoadMember on non-object → MATLAB 接受 |
| `parallel-abnormal-7` | `parallel` | error: LoadMember on non-object | LoadMember on non-object → MATLAB 接受 |
| `pca-abnormal-6` | `pca` | error: X must have at least two rows | X must have at least two rows → MATLAB 接受 |
| `pca-abnormal-7` | `pca` | error: X must have at least two rows | X must have at least two rows → MATLAB 接受 |
| `rgb2ycbcr-abnormal-6` | `rgb2ycbcr` | error: RGB must be an M-by-N-by-3 image | RGB must be an M-by-N-by-3 image → MATLAB 接受 |
| `series-abnormal-6` | `series` | error: LoadMember on non-object | LoadMember on non-object → MATLAB 接受 |
| `series-abnormal-7` | `series` | error: LoadMember on non-object | LoadMember on non-object → MATLAB 接受 |
| `ss2tf-abnormal-7` | `ss2tf` | error: ss2tf currently supports single-input systems only | ss2tf currently supports single-input systems only… |
| `ss2zp-abnormal-7` | `ss2zp` | error: semantic function ss2zp expected 4 inputs, got 5 | semantic function ss2zp expected 4 inputs, got 5 →… |
| `tf2ss-abnormal-6` | `tf2ss` | error: denominator leading coefficient must be non-zero | denominator leading coefficient must be non-zero →… |
| `tf2ss-abnormal-7` | `tf2ss` | error: Index 1 out of bounds (1 to 0) | Index 1 out of bounds (1 to 0) → MATLAB 接受 |
| `wiener2-abnormal-6` | `wiener2` | error: the neighbourhood size must be odd and positive | the neighbourhood size must be odd and positive → … |
| `wiener2-abnormal-7` | `wiener2` | error: the neighbourhood size must be odd and positive | the neighbourhood size must be odd and positive → … |
| `ycbcr2rgb-abnormal-6` | `ycbcr2rgb` | error: YCBCR must be an M-by-N-by-3 image | YCBCR must be an M-by-N-by-3 image → MATLAB 接受 |
| `zp2ss-abnormal-7` | `zp2ss` | error: denominator must have degree at least 1 | denominator must have degree at least 1 → MATLAB 接… |

**判读要点（逐类）**：

- **确属功能缺口**：`ss2tf-abnormal-7`（TL 明说 `currently supports single-input systems only`，MATLAB 支持 MIMO 的 `iu` 参数）、`ss2zp-abnormal-7`（`expected 4 inputs, got 5`）、`tf2ss-abnormal-7` / `parallel` / `series` 的 `LoadMember on non-object` 与 `Index 1 out of bounds`（这是**实现内部崩溃式报错**，不是有意校验）、`wiener2`×2（`[0 0]`/`[-1 -1]` 邻域 MATLAB 有定义行为）；
- **属于「过严」而非「缺失」**：`fminsearch-abnormal-6`（`x0` 单元素）、`cdf2rdf`×2、`normest`×2、`imresize`、`rgb2ycbcr`、`ycbcr2rgb`、`cholupdate`、`logm`、`pagelsqminnorm`、`decic`、`avifinfo` — 这些 TensorLab 报了**合理但 MATLAB 不做**的校验/限制，改法是把限制放宽到与 MATLAB 一致。

#### 7.1.2 P2 — TensorLab 接受 MATLAB 拒绝的输入（缺校验，W-A2，21 条）

| 用例 ID | 函数 | 用例代码 | MATLAB 拒绝理由（摘） |
|---|---|---|---|
| `convn-abnormal-6` | `convn` | y=convn(a,b,'bad'); | `MATLAB:convnc:UnsupportedDataType` |
| `dct-abnormal-7` | `dct` | y=dct(x,-2); | `MATLAB:validators:mustBeNonnegative` |
| `dlqr-abnormal-7` | `dlqr` | [K,S,e]=dlqr(A,B,-Q,1); | `Control:design:lqr2` |
| `findpeaks-abnormal-6` | `findpeaks` | [pks,locs]=findpeaks([]); | `MATLAB:findpeaks:expectedNonempty` |
| `idct-abnormal-7` | `idct` | x=idct(y,-2); | `MATLAB:validators:mustBeNonnegative` |
| `imadjust-abnormal-7` | `imadjust` | J=imadjust(A,[1 0],[0 1]); | `images:imadjust:lowMustBeSmallerThanHigh` |
| `imcrop-abnormal-7` | `imcrop` | B=imcrop(A,[]); | `MATLAB:parseInputsOverTwo:expectedVector` |
| `imquantize-abnormal-6` | `imquantize` | J=imquantize(A,[]); | `MATLAB:imquantize:expectedVector` |
| `imquantize-abnormal-7` | `imquantize` | J=imquantize(A,[8 5 2]); | `MATLAB:imquantize:expectedIncreasing` |
| `imrotate-abnormal-6` | `imrotate` | J=imrotate(A,45,'bad'); | `images:imrotate:unrecognizedInputString` |
| `imtranslate-abnormal-7` | `imtranslate` | J=imtranslate(A,[1 2 3]); | `images:imtranslate:threeDimensionalTranslationImageMismatch` |
| `initial-abnormal-6` | `initial` | [y,tout]=initial(sys,[1],t); | `Control:analysis:utCheckComputability1` |
| `kaiser-abnormal-7` | `kaiser` | w=kaiser(-5,0.5); | `MATLAB:kaiser:expectedNonnegative` |
| `label2rgb-abnormal-6` | `label2rgb` | RGB=label2rgb(L,[1 0 0]); | `images:label2rgb:colormapNumColorsTooSmall` |
| `mle-abnormal-7` | `mle` | phat=mle([],'normal'); | `stats:internal:parseArgs:WrongNumberArgs` |
| `optimget-abnormal-6` | `optimget` | v=optimget(opts,'Missing'); | `MATLAB:optimget:InvalidPropName` |
| `place-abnormal-7` | `place` | K=place([1 0;0 1],[0;0],[-1;-2]); | `Control:design:place4` |
| `rectwin-abnormal-7` | `rectwin` | w=rectwin(-5); | `MATLAB:rectwin:expectedNonnegative` |
| `ss2tf-abnormal-6` | `ss2tf` | [num,den]=ss2tf(A,B,C,D,2); | `Controllib:general:IncorrectIU` |
| `upfirdn-abnormal-7` | `upfirdn` | y=upfirdn(x,h,2,-1); | `MATLAB:upfirdn:expectedPositive` |
| `zscore-abnormal-6` | `zscore` | z=zscore(x,2); | `stats:trimmean:BadFlagReduction` |

共性：**参数合法性校验缺失**（非递增 levels、非法插值方法名、非正定 R、维数不匹配、空输入等）。修复成本 **小**（每处 1–3 行 `error('fn:reason', ...)`），但注意 `arguments` 块声明与消息全小写无句号的既有规范。

#### 7.1.3 P3 — 度量缺陷（不是函数问题，但必须修，否则永远看不到真结果）

**同一个根因，两个桶**：以下条目与 §6.1 的 `K-SER` 完全同因（runner 的 `v = x(:)` 对标量在 K2 下报错），只是恰好落在 abnormal 用例上被记成 WARN：

- `W-B1` 33 条（其中 31 条报错发生在序列化阶段、2 条发生在调用阶段，见 §5.1）；涉及 `sortrowsc`/`paren`/`punct`/`subsindex`/`chi2inv`/`iqr`/`moment`/`normfit`/`evalfr`/`freqresp`/`goertzel`/`fmincon`/`lsqlin` 等 23 个函数：函数已跑通，序列化标量撞 K2；
- `K-SER` 213 条：同上，量级更大；与上面的 W-B1 合计 **244 条**，修一次度量就能让它们重新进入真实比对。
两处同因：runner 的 `v = x(:)` 对**标量结果**在 K2 下报错。修法在测试侧（对标量走 `v = x` 或 `reshape(x,1,[])`），**不动内核**。修完后这 244 条会重新进入真实比对，是最高性价比的一步。

#### 7.1.4 明确排除的（不算缺口）

- `W-A1` 33 条：MATLAB 也接受 → **用例写错**（应改为 MATLAB 真拒绝的输入）；
- `W-C1` 24 条（TL ok / MATLAB error），逐条定性后的构成：**用例或环境原因 21 条** —— `addpref` 5（MATLAB 持久化偏好在重复运行间未清理，报 `PreferenceAlreadyExists`）、`sortrowsc` 5（R2026a 要求第 2 参数为 double，用例传了字符串）、`tfdata` 5（MATLAB 侧 `mustBeNumericCharOrLogical`，`sys` 在 MATLAB 侧不是合法输入）、`initial` 4（MATLAB 只支持状态空间模型）、`mle` 2（MATLAB 侧 `WrongNumberArgs`，调用形式待复核）；**TensorLab 过宽 3 条** —— `gmres-boundary-5`（前置条件子尺寸不匹配仍返回结果）、`optimget-boundary-5`（未知选项名返回默认值而非报错）、`findpeaks-boundary-5`（1 个采样点仍返回峰值）。
- `W-D1` 3 条：形状不同数值一致，容差内。

### 7.2 KNOWN 中可修项（标成本）

| 类 | 条数 | 具体 | 修法 | 成本 |
|---|---:|---|---|---|
| A. 度量缺陷（假 KNOWN） | 213 | 见 §6.2 中标"全为序列化缺陷"的 49 个函数 | 改进 runner 序列化（标量→不做标量 (:)），或内核修 K2 | **小**（测试侧）/ **中**（内核） |
| B. 真内核 K2：图像形态学 | 38 | `bwareaopen`/`bwconncomp`/`bwdist`/`bwlabel`/`imerode`/`imfill`/`imopen`（各 5）、`imclose`/`imdilate`/`medfilt2`（各 1） | 报错为 `[3, 3] }) to f64` / `cannot convert Bool(...) to f64` → **K21/K38**：logical 参与算术。L7 可用 `double(...)`/`~` 显式转换规避 | **小**（L7 规避，逐个函数） |
| C. 真内核 K2：control 变换 | 12 | `bode/bodemag/freqresp/nichols`（各 2）、`acker/place/initial/lsim`（各 1） | 均为 `Slicing only supported on tensors`，出在 boundary 用例 | **中**（需定位到具体切片语句；多数是 L7 内可改写） |
| D. 真内核 K2：其余函数调用期失败 | 12 | `lsqnonneg`/`convn`/`czt`/`pca`/`regionprops`/`fmincon`/`lsqlin`/`intlinprog`/`ga`/`simulannealbnd`/`patternsearch` 等 | 同上，多为 boundary/单用例 | **小~中** |
| E. 内核本身修 K2/K21 | 全部 62 条 | K2（标量不是张量）、K21/K38（logical↔f64） | 内核支持标量切片 / 隐式 logical→double | **大**（归 numeric-core-lead） |

> 结论：**KNOWN 里「可修」的绝大多数（213 条）修在测试侧或 L7 规避，不必等内核**；真正必须等内核的是「函数调用期就抛 K2」的 62 条，其中图像形态学 10 个函数可用 `double()`/`~` 在 L7 先行规避。

---

## 8. 按函数聚合表（非 PASS 函数 117 个）

口径：仅列 WARN/KNOWN/SKIP/FAIL 任一 > 0 的函数；`P`=PASS 数，其余为对应桶条数。完整 458 函数见 `target/tmp-classify/perfn.json`。

| 函数 | 分类 | P | WARN | KNOWN | SKIP | FAIL | 主导细分 |
|---|---|---:|---:|---:|---:|---:|---|
| `parallel` | control | 0 | 2 | 5 | 0 | 0 | K1/SERIALIZE(5) W-B2(2) |
| `series` | control | 0 | 2 | 5 | 0 | 0 | K1/SERIALIZE(5) W-B2(2) |
| `tf2ss` | control | 0 | 2 | 5 | 0 | 0 | K1/SERIALIZE(5) W-B2(2) |
| `sortrowsc` | datafun | 0 | 7 | 0 | 0 | 0 | W-C1(5) W-B1(2) |
| `bwdist` | image | 0 | 2 | 5 | 0 | 0 | K1/FUNC(5) W-A1(2) |
| `imnoise` | image | 0 | 2 | 0 | 5 | 0 | SKIP(5) W-A3(2) |
| `paren` | ops | 0 | 2 | 5 | 0 | 0 | K1/SERIALIZE(5) W-B1(2) |
| `punct` | ops | 0 | 2 | 5 | 0 | 0 | K1/SERIALIZE(5) W-B1(2) |
| `subsindex` | ops | 0 | 2 | 5 | 0 | 0 | K1/SERIALIZE(5) W-B1(2) |
| `optimget` | optimization | 0 | 3 | 4 | 0 | 0 | K1/SERIALIZE(2) K2/SERIALIZE(2) |
| `fminsearch` | optimization | 0 | 2 | 5 | 0 | 0 | K1/SERIALIZE(5) W-B2(2) |
| `findpeaks` | signal | 0 | 6 | 1 | 0 | 0 | W-D1(3) K1/SERIALIZE(1) |
| `stft` | signal | 0 | 2 | 1 | 4 | 0 | SKIP(4) W-A3(2) |
| `chi2inv` | stats | 0 | 2 | 5 | 0 | 0 | K1/SERIALIZE(5) W-B1(2) |
| `iqr` | stats | 0 | 2 | 5 | 0 | 0 | K1/SERIALIZE(5) W-B1(2) |
| `moment` | stats | 0 | 2 | 5 | 0 | 0 | K1/SERIALIZE(5) W-B1(2) |
| `normfit` | stats | 0 | 2 | 5 | 0 | 0 | K1/SERIALIZE(5) W-B1(2) |
| `range` | stats | 0 | 2 | 5 | 0 | 0 | K1/SERIALIZE(5) W-A1(2) |
| `evalfr` | control | 1 | 1 | 5 | 0 | 0 | K1/SERIALIZE(5) W-B1(1) |
| `initial` | control | 1 | 5 | 1 | 0 | 0 | W-C1(4) K2/FUNC(1) |
| `ss2zp` | control | 1 | 1 | 5 | 0 | 0 | K1/SERIALIZE(5) W-B2(1) |
| `tf2zp` | control | 1 | 1 | 5 | 0 | 0 | K1/SERIALIZE(5) W-A1(1) |
| `zp2ss` | control | 1 | 1 | 5 | 0 | 0 | K1/SERIALIZE(5) W-B2(1) |
| `bwconncomp` | image | 1 | 1 | 5 | 0 | 0 | K1/FUNC(5) W-B1(1) |
| `bwlabel` | image | 1 | 1 | 5 | 0 | 0 | K1/FUNC(5) W-B1(1) |
| `imerode` | image | 1 | 1 | 5 | 0 | 0 | K1/FUNC(5) W-A1(1) |
| `imfill` | image | 1 | 1 | 5 | 0 | 0 | K1/FUNC(5) W-A1(1) |
| `imopen` | image | 1 | 1 | 5 | 0 | 0 | K1/FUNC(5) W-A1(1) |
| `fmincon` | optimization | 1 | 1 | 5 | 0 | 0 | K1/SERIALIZE(4) K1/FUNC(1) |
| `lsqlin` | optimization | 1 | 1 | 5 | 0 | 0 | K1/SERIALIZE(4) K1/FUNC(1) |
| `istft` | signal | 1 | 1 | 0 | 5 | 0 | SKIP(5) W-A3(1) |
| `pspectrum` | signal | 1 | 1 | 0 | 5 | 0 | SKIP(5) W-A3(1) |
| `vartest` | stats | 1 | 1 | 5 | 0 | 0 | K1/SERIALIZE(5) W-B1(1) |
| `chi2pdf` | stats | 1 | 2 | 4 | 0 | 0 | K1/SERIALIZE(4) W-B1(1) |
| `fcdf` | stats | 1 | 2 | 4 | 0 | 0 | K1/SERIALIZE(4) W-B1(1) |
| `addpref` | configtools | 2 | 5 | 0 | 0 | 0 | W-C1(5) |
| `allmargin` | control | 2 | 0 | 5 | 0 | 0 | K3/SERIALIZE(5) |
| `bode` | control | 2 | 0 | 2 | 3 | 0 | SKIP(3) K3/FUNC(2) |
| `bodemag` | control | 2 | 0 | 2 | 3 | 0 | SKIP(3) K3/FUNC(2) |
| `c2d` | control | 2 | 0 | 5 | 0 | 0 | K1/SERIALIZE(5) |
| `d2c` | control | 2 | 0 | 5 | 0 | 0 | K2/SERIALIZE(5) |
| `d2d` | control | 2 | 0 | 5 | 0 | 0 | K2/SERIALIZE(5) |
| `isct` | control | 2 | 0 | 5 | 0 | 0 | K1/SERIALIZE(5) |
| `isdt` | control | 2 | 0 | 5 | 0 | 0 | K1/SERIALIZE(5) |
| `kalman` | control | 2 | 0 | 1 | 4 | 0 | SKIP(4) K3/SERIALIZE(1) |
| `margin` | control | 2 | 0 | 5 | 0 | 0 | K3/SERIALIZE(5) |
| `minreal` | control | 2 | 0 | 5 | 0 | 0 | K1/SERIALIZE(5) |
| `nichols` | control | 2 | 0 | 2 | 3 | 0 | SKIP(3) K3/FUNC(2) |
| `tfdata` | control | 2 | 5 | 0 | 0 | 0 | W-C1(5) |
| `pzplot` | control | 2 | 0 | 0 | 5 | 0 | SKIP(5) |
| `maxNumCompThreads` | elmat | 2 | 0 | 0 | 5 | 0 | SKIP(5) |
| `bwareaopen` | image | 2 | 0 | 5 | 0 | 0 | K1/FUNC(5) |
| `btri` | numerics | 2 | 0 | 0 | 5 | 0 | SKIP(5) |
| `intlinprog` | optimization | 2 | 0 | 5 | 0 | 0 | K1/SERIALIZE(4) K1/FUNC(1) |
| `ga` | optimization | 2 | 0 | 5 | 0 | 0 | K3/SERIALIZE(4) K3/FUNC(1) |
| `particleswarm` | optimization | 2 | 0 | 5 | 0 | 0 | K3/SERIALIZE(5) |
| `patternsearch` | optimization | 2 | 0 | 5 | 0 | 0 | K3/SERIALIZE(4) K3/FUNC(1) |
| `simulannealbnd` | optimization | 2 | 0 | 5 | 0 | 0 | K3/SERIALIZE(4) K3/FUNC(1) |
| `freqs` | signal | 2 | 1 | 4 | 0 | 0 | K2/SERIALIZE(2) K1/SERIALIZE(2) |
| `kaiserord` | signal | 2 | 0 | 5 | 0 | 0 | K2/SERIALIZE(5) |
| `ttest` | stats | 2 | 0 | 5 | 0 | 0 | K1/SERIALIZE(5) |
| `anova1` | stats | 2 | 0 | 5 | 0 | 0 | K3/SERIALIZE(5) |
| `anova2` | stats | 2 | 0 | 0 | 5 | 0 | SKIP(5) |
| `glmfit` | stats | 2 | 0 | 5 | 0 | 0 | K1/SERIALIZE(5) |
| `kruskalwallis` | stats | 2 | 0 | 5 | 0 | 0 | K3/SERIALIZE(5) |
| `mle` | stats | 2 | 3 | 2 | 0 | 0 | W-C1(2) K2/SERIALIZE(2) |
| `convn` | signal | 3 | 2 | 2 | 0 | 0 | K1/FUNC(2) W-A2(1) |
| `goertzel` | signal | 3 | 2 | 2 | 0 | 0 | K1/SERIALIZE(2) W-B1(2) |
| `freqresp` | control | 4 | 1 | 2 | 0 | 0 | K1/FUNC(2) W-B1(1) |
| `regionprops` | image | 4 | 0 | 3 | 0 | 0 | K1/SERIALIZE(2) K1/FUNC(1) |
| `czt` | signal | 4 | 2 | 1 | 0 | 0 | W-A1(2) K1/FUNC(1) |
| `dct` | signal | 4 | 2 | 1 | 0 | 0 | K1/SERIALIZE(1) W-A1(1) |
| `idct` | signal | 4 | 2 | 1 | 0 | 0 | K1/SERIALIZE(1) W-A1(1) |
| `kaiser` | signal | 4 | 2 | 1 | 0 | 0 | K1/SERIALIZE(1) W-A1(1) |
| `rectwin` | signal | 4 | 2 | 1 | 0 | 0 | K1/SERIALIZE(1) W-A1(1) |
| `xcorr` | signal | 4 | 2 | 1 | 0 | 0 | W-A1(2) K1/SERIALIZE(1) |
| `xcov` | signal | 4 | 2 | 1 | 0 | 0 | W-A1(2) K1/SERIALIZE(1) |
| `pca` | stats | 4 | 2 | 1 | 0 | 0 | W-B2(2) K1/FUNC(1) |
| `zscore` | stats | 4 | 2 | 1 | 0 | 0 | K1/SERIALIZE(1) W-A2(1) |
| `acker` | control | 5 | 1 | 1 | 0 | 0 | K1/FUNC(1) W-A1(1) |
| `dlqr` | control | 5 | 2 | 0 | 0 | 0 | W-A1(1) W-A2(1) |
| `place` | control | 5 | 1 | 1 | 0 | 0 | K1/FUNC(1) W-A2(1) |
| `ss2tf` | control | 5 | 2 | 0 | 0 | 0 | W-A2(1) W-B2(1) |
| `zp2tf` | control | 5 | 2 | 0 | 0 | 0 | W-B1(2) |
| `bvp4c` | funfun | 5 | 0 | 0 | 0 | 2 | FAIL(2) |
| `imadjust` | image | 5 | 2 | 0 | 0 | 0 | W-A1(1) W-A2(1) |
| `imclose` | image | 5 | 1 | 1 | 0 | 0 | K1/FUNC(1) W-A1(1) |
| `imcrop` | image | 5 | 2 | 0 | 0 | 0 | W-B1(1) W-A2(1) |
| `imdilate` | image | 5 | 1 | 1 | 0 | 0 | K1/FUNC(1) W-A1(1) |
| `imquantize` | image | 5 | 2 | 0 | 0 | 0 | W-A2(2) |
| `imrotate` | image | 5 | 2 | 0 | 0 | 0 | W-A2(1) W-A1(1) |
| `strel` | image | 5 | 1 | 1 | 0 | 0 | K1/SERIALIZE(1) W-A1(1) |
| `wiener2` | image | 5 | 2 | 0 | 0 | 0 | W-B2(2) |
| `cdf2rdf` | matfun | 5 | 2 | 0 | 0 | 0 | W-B2(2) |
| `normest` | matfun | 5 | 2 | 0 | 0 | 0 | W-B2(2) |
| `lsqnonneg` | optimization | 5 | 1 | 1 | 0 | 0 | K1/FUNC(1) W-A1(1) |
| `tukeywin` | signal | 5 | 2 | 0 | 0 | 0 | W-A1(2) |
| `avifinfo` | audiovideo | 6 | 1 | 0 | 0 | 0 | W-B2(1) |
| `lsim` | control | 6 | 0 | 1 | 0 | 0 | K2/FUNC(1) |
| `decic` | funfun | 6 | 1 | 0 | 0 | 0 | W-B2(1) |
| `edge` | image | 6 | 1 | 0 | 0 | 0 | W-A1(1) |
| `imresize` | image | 6 | 1 | 0 | 0 | 0 | W-B2(1) |
| `imtranslate` | image | 6 | 1 | 0 | 0 | 0 | W-A2(1) |
| `label2rgb` | image | 6 | 1 | 0 | 0 | 0 | W-A2(1) |
| `mat2gray` | image | 6 | 1 | 0 | 0 | 0 | W-A1(1) |
| `medfilt2` | image | 6 | 0 | 1 | 0 | 0 | K1/FUNC(1) |
| `rgb2ycbcr` | image | 6 | 1 | 0 | 0 | 0 | W-B2(1) |
| `ycbcr2rgb` | image | 6 | 1 | 0 | 0 | 0 | W-B2(1) |
| `cholupdate` | matfun | 6 | 1 | 0 | 0 | 0 | W-B2(1) |
| `logm` | matfun | 6 | 1 | 0 | 0 | 0 | W-B2(1) |
| `pagelsqminnorm` | matfun | 6 | 1 | 0 | 0 | 0 | W-B2(1) |
| `gmres` | numerics | 6 | 1 | 0 | 0 | 0 | W-C1(1) |
| `uniquetol` | ops | 6 | 0 | 1 | 0 | 0 | K1/SERIALIZE(1) |
| `upfirdn` | signal | 6 | 1 | 0 | 0 | 0 | W-A2(1) |
| `nlinfit` | stats | 6 | 1 | 0 | 0 | 0 | W-A1(1) |
| `calendar` | timefun | 6 | 1 | 0 | 0 | 0 | W-B2(1) |
| `months` | timefun | 6 | 1 | 0 | 0 | 0 | W-B2(1) |

---

## 9. 对路线的直接含义（批批次划分建议）

| 批次 | 内容 | 覆盖条数 | 成本 | 前置 |
|---|---|---:|---|---|
| **B0 度量修复（最高优先）** | runner 序列化标量不再 `(:)`；顺带把 `kernelLimit()` 判定移到 abnormal 分支之前 | 213 KNOWN(K-SER) + 31 WARN(W-B1 序列化部分) = **244** | 小 | 需 platform 同意改测试脚本（本轮禁止） |
| **B1 用例纠正** | `W-A1` 33 条换成 MATLAB 真拒绝输入；`W-C1` 中用例/环境原因 21 条（`addpref`/`sortrowsc`/`tfdata`/`initial`/`mle`）改用例或加 setup 清理 | 54 | 小 | 无 |
| **B2 校验补齐** | `W-A2` 21 条补输入校验；`W-C1` 中 TL 过宽 3 条（`gmres`/`optimget`/`findpeaks`）；`initial` 补 ss-only 校验 | 25 | 小 | 无 |
| **B3 放宽过严校验** | `W-B2` 31 条（`fminsearch`/`cdf2rdf`/`normest`/`imresize`/`logm`/`cholupdate`/`decic`…） | 31 | 小~中 | 无 |
| **B4 MIMO 控制变换补实现** | `ss2tf`/`ss2zp`/`tf2ss` 的 MIMO 与 5 参形式；`parallel`/`series` 的空系统语义 | 8 | 中 | 无 |
| **B5 L7 规避 K21/K38** | 图像形态学 10 个函数加 `double()`/`~` 规避 | 38 | 小 | 无 |
| **B6 内核 K2/K21 修复** | 标量切片、logical→f64 | 62（+213 若不在 B0 修） | 大 | numeric-core-lead |
| **B7 环境项** | 56 绘图用例需可用图形栈或改用 headless 对比口径 | 56 | 中 | 基础设施 |

---

## 10. 不确定项与自我限定

1. **`SERIALIZE` 判定依赖复跑**：复跑用的是当前 `target/debug/tensorlab.exe` 与 23:33:49 生成的 TL 脚本；若二进制在之后被改动，个别用例的阶段可能改变（本次 112 函数全部复跑成功、无超时）。
2. **未与 MATLAB 复核的项**：`K-SER` 213 条结论只是「函数跑通、未比对」，**不能推断数值正确**；要确认必须修好序列化后重跑。
3. **MATLAB 侧报错文本存在编码损坏**（报告里 `MATLAB:...` 之后中文为 GBK 乱码）。本报告只引用其错误标识符前缀，不引用中文释义，避免二次误读。
4. **并发影响**：本次分析在同一棵树上进行，期间其他成员仍在改码；`W-A1`/`W-C1` 的部分判读（尤其 `addpref` 的状态污染）对运行顺序敏感，复现时请按 `tests/toolbox_compare.mjs` 的原始顺序。
5. **未做的事**（按任务边界）：没有改任何实现、用例、`parity` 文档；没有重跑全量对拍（会覆盖基线证据）；没有对 WARN/KNOWN 之间做人工「抢救式」重判以外的改动。

---

## 11. 附：本报告使用的中间产物

| 文件 | 内容 |
|---|---|
| `target/tmp-classify/rows2.json` | 3208 条结构化明细（含规则键、MATLAB 类型、绘图命中） |
| `target/tmp-classify/details.txt` | WARN/KNOWN/SKIP 逐条原文摘录（945 行） |
| `target/tmp-classify/rerun.json` | 112 函数 / 784 用例的复跑阶段数据 |
| `target/tmp-classify/rerun_stats.txt` | 判定 × 规则 × 阶段交叉表 |
| `target/tmp-classify/summary.txt` | WARN/KNOWN/SKIP/FAIL 分项汇总 |
| `target/tmp-classify/perfn.json` | 458 函数 pass/warn/known/skip/fail 聚合 |

---

## 12. 度量修复后的实际复跑结果（2026-12-07 02:20 追加，本节**覆盖**第 7 节的预期值）

第 7 节写的是"修一次度量可让 244 条重新进入真实比对"的**预估值**。度量修复已落地并在 2,129 条用例 / 303 个函数上复跑完成，实测结果如下（详见 `docs/review/2026-12-07-runner-metrics-fix-toolbox-lead.md`）：

| 项 | 结果 |
|---|---|
| 基线 275 条 `KNOWN` 的去向 | PASS **117** / KNOWN **62** / SKIP **39** / WARN **31** / FAIL **26**（合计 275 ✓） |
| 从未真正比对过的 K-SER 213 条 | 117 + 39 + 31 + 26 = **213 ✓**，且**已无一条停留在 KNOWN** → 213 条 100% 真正走完比对路径 |
| `bvp4c-normal-1/2` 两条 FAIL | **归零为 PASS**（新 runner 下 14.7s / exit 0 / 7 passed） |
| 新增 `TIMEOUT` 桶 | **0** 条（预算显式传给 CLI 后无函数被 30s 掐） |
| 新增 `CRASH` 桶 | **0** 条（`allmargin`/`margin`/`minreal` 的"非零退出"本轮未复现；但因基线二进制 sha 未记录，**不归因**给度量修复） |
| 新暴露 `FAIL` | **26 条**（control 16 / stats 5 / signal 2 / optimization 3，全部为实现 bug，已逐条列在度量报告 §9） |
| 反方向的意外收获 | 19 条 `abnormal` 用例此前因**序列化报错**被记成 PASS（"按预期报错"），实测是"TensorLab 根本没校验越界输入" → 修复后如实变 WARN。**假 PASS 比假 FAIL 更危险**，这 19 条不得改回 PASS |

**结论修正**：第 7 节"244 条同因、修一次即可解锁"的判断**在主因上成立**（213 条 K-SER 确实全部解锁），但**解锁的结果不是"全 PASS"**——其中 26 条首次比对即判错、31 条暴露为 MATLAB 侧不接受该输入的形状/校验分歧。因此"修度量 = FAIL 会上升"是**预期行为，不是回归**。

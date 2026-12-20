# 决策单页：identifier 修复在现有门禁下**结构上不可见**

> 呈交对象：用户（人工评审门）。呈交人：platform-eng-lead。时刻：2026-12-09 22:0x。
> 本页只摆事实与代价，**不推荐、不选边、不代替裁决**。凡「估计」处一律标注。

---

## 1. 事实：`toolbox_compare.mjs:718-728` 一个分支产出四类结果，共 912 条

| # | 分支条件 | 产出 | 条数 | 是否读 MATLAB 侧 |
|---|---|---|---:|---|
| 1 | `tl.ok` 真 | `WARN`「TensorLab 接受了越界输入（未报错）」 | **95** | **否** |
| 2 | `!tl.ok` ∧ `ml.ok` 真 | `WARN`「按预期报错：X；MATLAB 接受了该输入」 | **32** | 只读 `ml.ok`，不读 message/identifier |
| 3 | `!tl.ok` ∧ `ml` 报错（有对照） | **默认 `PASS`**「按预期报错：X」 | **756** | **否** |
| 4 | `!tl.ok` ∧ `c.matlab=false`（无对照） | **默认 `PASS`**（`else` 里根本不给 verdict 赋值） | **29** | 无对照可比 |

**一句话**：该分支自始至终不读 MATLAB 的 message / identifier，且不区分「有没有 MATLAB 对照」。其中 127 条 WARN + 785 条 PASS。

---

## 2. 本轮实证：一个纯粹的 identifier 修复，在这份报告里**一次都看不见**

同一段（seg28 sparfun）、同一 exe、同一用例，`toolbox` 把 `spfun.m` 内的 `narginchk(2,2)` 改为显式 `error('MATLAB:minrhs',…)`（目的是让 identifier 对齐 MATLAB）。改动前后 compare 报告的 detail 列：

| 用例 | 改动前 detail | 改动后 detail | 结论 |
|---|---|---|---|
| `spfun-abnormal-6` | `real: invalid input: unsupported input type double; expected numeric, logical, or char input` | `First argument must be a function handle or a character vector naming a function.` | **变了**（message 层） |
| `spfun-abnormal-7` | `Not enough input arguments.` | `Not enough input arguments.` | **逐字相同** |

- 两版 `spfun-abnormal-7` 的 **verdict 都是 `PASS`**，**detail 逐字相同**。
- 原因：**报告 detail 列只记 `tl.error` 的 message，不记 identifier**。改的是 identifier（`RunMat:NotEnoughInputs` → `MATLAB:minrhs`），message 在两侧本来就都是 `Not enough input arguments.`。
- ⇒ **这次修复是真实发生的，但在这份报告里「结构上无法被看到」**——不是「可能漏掉」，是**没有任何字段能承载这个变化**。

---

## 3. 后果：所有 identifier 类工作都无法验收

以下登记项的实现改动，**在现有报告下无法判定是否生效**：

| 编号 | 内容 | 验收依赖 |
|---|---|---|
| K62 | 输出个数前置校验缺失（`MATLAB:TooManyOutputs` vs `RunMat:NotEnoughOutputs`） | identifier + 时机 |
| K64 | `error('bareid')` 形态差 | identifier（空串 vs `RunMat:compatibility:…`） |
| K65 | TL 内部口径矛盾（裸 `plus`） | identifier（`plus` vs `RunMat:plus`） |
| K70 | `narginchk` identifier 不一致 | identifier（`MATLAB:narginchk:notEnoughInputs` vs `RunMat:NotEnoughInputs`） |
| 756 条 | 双方均报错、判 PASS | 从未比对过 message / identifier |

**结论**：不解决这一点，「identifier 对齐」这一整类工作**只能靠报告之外的手工探针**（行级证据）来验收，不能进门禁。而门禁是唯一可复算、可回归的通道。

---

## 4. 代价：改动后可能从绿变红的条数

| 改法 | 进入比对的条数 | **上限** | 说明 |
|---|---:|---:|---|
| 改 `:745-752`：双方都报错时也比对 message/identifier | 756 | **756** | 上限 = 全部进比对 |
| 改 `:718-721`：`tl.ok` 时也读 MATLAB 侧 | 95 | **95** | 上限 = 全部进比对 |
| `matlab:false` 的 29 条 | 29 | **0** | 无 MATLAB 对照，改了也仍是 PASS/SKIP |
| **合计上限** | — | **851** | 95 + 756 |

- **上面 851 是最坏情况的上限估计，不是预测**。真实转红条数取决于「TL 与 MATLAB 的 message/identifier 究竟有多少不同」，**本轮没有逐条比对过，故无法给出实际数**。
- 已知会转红的至少 **21 条**（`accepted_invalid` 中「MATLAB 明确报错」的子集，TL 静默接受）；另有 `tl_strict` 32 条属「TL 报错但 MATLAB 接受」，改法不同、不在此列。
- **不得把 851 当缺陷数报出去**：它衡量的是「门禁会变得多严格」，不是「代码有多少 bug」。

---

## 5. 需要用户裁的问题（一句话）

> 是否允许在**下一轮**（非本轮）修改 `toolbox_compare.mjs:718-728`，使 `abnormal` 用例在**双方都报错**时也比对 message / identifier？
> 允许 ⇒ 上面的 851 条会重新进入比对，可能一次性见红，但 identifier 类修复从此可验收。
> 不许 ⇒ identifier 类工作（K62/K64/K65/K70）**只能靠行级探针验收**，不进回归门禁，本轮报告必须写明这一限制。

---

## 6. 本轮我做了什么 / 没做什么

- **做了**：把该分支的四面数据逐条分类计数（95 / 32 / 756 / 29，机器扫 32 份段报告得出）；用 seg28 前后两跑给出「identifier 不可见」的实证；给出改动的上限代价估计。
- **没做**：**没有改 `toolbox_compare.mjs` 一个字节**（尺子未改，`4cccd0eab7c4b4f4d7b8c79f1ce84908c1ccf2f3a1e725ab68b93b015d8b8f35` / 52,060 B 未变）；**没有把 851 当缺陷数报出**；**没有替用户做决定**。

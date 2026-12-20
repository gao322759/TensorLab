# `gaps.md` 登记草案（abnormal 用例审计产出）

- 来源任务：`TL-ABNORMAL-AUDIT`（app-ide）
- 主报告：[2026-12-07-abnormal-audit-app-ide.md](2026-12-07-abnormal-audit-app-ide.md)
- 用法：**我不改 `docs/gaps.md`**（本任务约束为只读分析）。以下条目拍成与 `gaps.md` **§C 测试覆盖缺口** 完全一致的列格式，由 platform 或 toolbox 直接粘贴到 `docs/gaps.md` §C 表尾；编号 C7 / C8 / C9 为建议值，落地时按现有最大编号顺延。

---

## 建议追加到 §C「测试覆盖缺口」的三条

```markdown
| C7 | **abnormal 用例 47 条不具区分力或方向写反** | 62 函数批次实测 124 条 abnormal 中：**34 条假 PASS**（`status=MATCH` 且两侧 `tlErr`/`mlErr` 均空——用例喂的是合法输入，两侧都不报错且值一致，**PASS 不构成证据**）、**13 条期望写反**（`VALUE_DIFF`/`SHAPE_DIFF` 且两侧不报错——输入合法却声明为 abnormal）。合计 **47/124 = 37.9%**。⇒ **abnormal 类通过率当前不得作为验收指标**；与 6a（用例沿用旧契约）**并列但不同类**：6a 是"函数改了、用例没跟"，本条是"用例期望本身写反"。典型：`sortrowsc-abnormal-6`、`paren-abnormal-6`、`moment-abnormal-6`（假 PASS）；`convn-abnormal-7`、`xcorr-abnormal-7`、`range-abnormal-6`（期望写反）。详见 [review/2026-12-07-abnormal-audit-app-ide.md](review/2026-12-07-abnormal-audit-app-ide.md) §1 | 改用例：假 PASS 把输入换成**真非法值**（越界/错类型/错维度/缺必填）或**降级为 normal**；期望写反改输入或改判类别。**禁止只改期望值**（等于把"没测到"洗成"通过"） |
| C8 | **17 条「MATLAB 接受、TL 报错」——TL 过严（方向相反）** | 与 C7 方向**相反**：这批是用例对、**实现过严**。形态三分类：**A 内部错误当用户错误泄漏 6 条**（`parallel`/`series` 的 `LoadMember on non-object` 4 条、`tf2ss-abnormal-7` 的 `Index 1 out of bounds`、`zscore-abnormal-7` 的 `if condition: expected scalar logical`）；**B TL 自设额外校验 7 条**（`fminsearch` 2 条要求 `x0` ≥2 元素、`tf2ss` 分母首项、`zp2ss` 分母阶数、`ss2zp` arity 4 vs 5、`chi2pdf`/`fcdf` 的 `gammaln` 非负）；**C `lb>ub` 校验 4 条**（`ga`/`particleswarm`/`patternsearch`/`simulannealbnd-abnormal-8`，**MATLAB 侧是否接受尚未 raw 复核，不可判因**）。归属临时口径 **`N''=2`（`fminsearch` 2 条，条件：`which -all` 确认属 `matlab/funfun`）/ `M''=15`**；若 `fminsearch` 不在 `toolbox\matlab\` ⇒ `N''=0 / M''=17`。详见主报告 §2 | 按 `which -all` 实测路径定归属（不按仓库路径/产品线名字）；A 类建议**按"一处内部错误"登记**而非按函数拆（`LoadMember on non-object` 全批出现 15 次：48 条双报错里 11 + 本 17 条里 4） |
| C9 | **48 条双报错只有 message、无 MATLAB `identifier`** | `cmp_after.json` 不存 `identifier`；`refetch` 那 74 条只覆盖 `ML_ERR_ONLY`。⇒ 本轮只能做**语义三分类**：① 一致仅文案 **16**、② 语义等价（同一拒绝点）**14**、③ 拒绝理由不同 **18**（其中 3 条实为 6a 旧契约、11 条两侧各自撞不同检查点、4 条 TL 先崩在内部实现上：`anova1-abnormal-7` 越界、`regionprops-abnormal-7` 空 logical、`simulannealbnd-abnormal-7` 未校验 `x0` 崩在广播减法、`ga-abnormal-7` 报 arity）。`message` 还会因本地化换引号形态，**不能按字符对齐**。详见主报告 §3 | 采集链扩展：把这 48 条并入 raw Buffer 采集（复用 `.tmp\k2probe\refetch\run_refetch.mjs`），补 `identifier` 后把三分类升级为 identifier 比对；在补齐前，报告引用本条必须写"语义判定"、不得写"identifier 不同" |
```

---

## 建议追加到 §C 之后的常驻说明（对拍报告口径）

> **abnormal 类用例当前通过率不作为可信指标。** 62 函数批次实测 124 条 abnormal 中：34 条为**零覆盖**（双侧均不报错、值一致，PASS 不构成证据）、13 条**期望写反**（输入合法却期望报错）、17 条**方向相反**（MATLAB 接受而 TL 报错，属实现过严）——三者合计 **64 / 124 = 51.6129%** 不具区分力或方向可疑。另有 48 条双报错中 18 条两侧拒绝理由不同。
> **上述计数仅对 62 函数批次（`cmp_after.json`，438 行）成立，不得外推为冻结集结论；冻结集共 917 条 abnormal（458 函数 / 3223 用例），具体比例须在全量重跑后重算。**

---

## 一条「已交付报告与实测冲突」的登记建议（不属 §C，建议单列或写进 §F 关闭记录旁）

| 项 | 报告原文 | 实测 | 判据 | 处置 |
|---|---|---|---|---|
| `freqs-abnormal-6`、`optimget-abnormal-7` | `docs/review/2026-12-07-warn-31-toolbox-lead.md` §3.4 / §6 标注「未动，性质是 **TL 校验缺失**」（意即 MATLAB 报错、TL 接受） | 两条**双侧都不报错、值一致（`MATCH`）** | `cmp_after.json` 的 `status` / `tlErr` / `mlErr` 三字段 | 它们实为**假 PASS（零覆盖）**，不是"TL 校验缺失"。已转 platform raw Buffer 直采复跑，以区分"MATLAB 当时确实没报错"（**用例设计缺陷**）与"`mlErr` 抽取漏了"（**度量缺陷**）——两者处置完全不同，不得靠推断定性 |

> 价值大于那 2 条用例本身：它是**"报告叙述结论与实测数据不一致"的实例**，说明定性结论必须回挂到可复核字段（`status`/`tlErr`/`mlErr`），不能只留在文字叙述里。

---

## 已排除项（**不要**再登记，避免重复挂单）

| 项 | 结论 | 依据 |
|---|---|---|
| 「WARN-31 的 16 条转 PASS 落在 34 条假 PASS 中」 | **不成立**：34 条假 PASS **全部** `abnormal-*`，16 条转 PASS **全部** `normal-*`/`boundary-*`，id 空间不相交 ⇒ 重叠恒为 0（结构性必然，非抽样） | 主报告 §6.3 |
| 「12 条容差是缺陷」 | **不成立**：12 条全落在 4 个优化函数（`fminsearch`5 `fmincon`4 `lsqlin`2 `particleswarm`1），有解析极小点，**11 条 TL 更近**，判因「默认容差口径差异（TL 更严）」、不判缺陷、不计 PASS | `2026-12-07-K2-triage-review-app-ide.md` §2 |
| 「收紧 MATLAB `TolX` 让 TL 过关」 | **禁止**：那是改尺子 | Leader 定稿 |
| 「⑤ 32 条并成 3 个任务」 | **已撤回**：实测 `N'=2 / M'=30`（`convn-abnormal-7`、`range-abnormal-6`） | 主报告 §6.3 |

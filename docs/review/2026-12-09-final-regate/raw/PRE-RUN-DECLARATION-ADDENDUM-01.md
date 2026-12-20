# PRE-RUN-DECLARATION ADDENDUM-01 —— 全量声明 N 的口径修正（3,153 → 3,097）

> **本 addendum 是 `PRE-RUN-DECLARATION.md`（08:51:07 / 3,937 B / `2922715b…0bd62`）的唯一生效修正。**
> 原文件**保持原样不改**（已被多份消息与产物引用，改它等于灭证）。凡与本文冲突，以本文为准。
> 产生原因：起跑后 seg03 守卫 `EXPECTED_CASES=FAIL` 抓出 —— 守卫无误，是**我的预检口径漏了一个剔除面**。

## 一、旧值 / 新值 / 差分

| 项 | 值 |
|---|---|
| 旧值（PRE-RUN-DECLARATION.md §二 所载，**作废**） | **3,153** |
| 新值（生效） | **3,097** |
| 差分 | **56** |

## 二、算式原文（分步）

```
3,241（全量用例）
−   88（matlab:false，12 个函数）
−   56（绘图跳过 GRAPHICS_RE）
= 3,097（runner 声明行 `> MATLAB R2026a (<N> cases)` 的 N）
```

分步：`3,241 − 88 = 3,153`；`3,153 − 56 = 3,097`。

## 三、漏掉的那个剔除面（为什么差分是 56）

runner（`tests\toolbox_compare.mjs:398-402`）除 `matlab:false` 外，还有第二条剔除规则：

```js
const GRAPHICS_RE = /\b(plot|plot3|figure|bode|bodemag|nichols|nyquist|pzplot|pzmap|margin|allmargin|
  semilogx|semilogy|loglog|histogram|bar|barh|stairs|stem|area|errorbar|imshow|imagesc|surf|mesh|
  contour|contourf|spectrogram|pspectrum|subplot|anova1|anova2|kruskalwallis|boxplot|qqplot|cdfplot)\s*\(/i;
const mlCandidates = caseList.filter((c) => c.matlab);
const mlCases = mlCandidates.filter((c) => !GRAPHICS_RE.test(c.setup || "") && !GRAPHICS_RE.test(c.code || ""));
```

原因（源码 `:393-397` 原文意）：本机 MATLAB R2026a 图形栈不可用（向日葵虚拟显卡 OrayIddDriver，一建图窗即 Access Violation；`-softwareopengl` 在 R2026a 已删除），故**会创建图窗的用例一律不进 MATLAB 批处理，只由 TensorLab 侧执行**。
⇒ 这是**环境性剔除**，性质**不同于** `matlab:false`（后者是「该函数无法与 MATLAB 逐值对齐」）。

静态复算（32 段全量）结果：只有两段存在绘图跳过 —— **control 35 例、stats 21 例**，合计 **56**。

## 四、分段实测对照（三段声明行原文值）

| 段 | category | 我的静态复算 N | 运行声明行 N | 一致 |
|---|---|---|---|---|
| seg01 | audiovideo | 54 | `> MATLAB R2026a (54 cases)` | 是 |
| seg02 | configtools | 7 | `> MATLAB R2026a (7 cases)` | 是 |
| seg03 | control | **171** | `> MATLAB R2026a (171 cases)` | 是 |

（seg03: `220 − 14(matlab:false 2 函数) − 35(绘图跳过) = 171`）

## 五、修正后守卫重跑结论

用修正值重跑 `check_case_count.ps1`：

| 段 | `-ExpectedCases` | `EXPECTED_CASES` | 结论 |
|---|---|---|---|
| seg01 audiovideo | 54 | `PASS | observed=declared=54 | expected=== 54` | `CASECOUNT_VERDICT=PASS` |
| seg02 configtools | 7 | `PASS | observed=declared=7 | expected=== 7` | `CASECOUNT_VERDICT=PASS` |
| seg03 control | 171 | `PASS | observed=declared=171 | expected=== 171` | `CASECOUNT_VERDICT=PASS` |

## 六、一句话定性

**旧值 3,153 错在预检时只减了 `matlab:false`（88），漏了 `GRAPHICS_RE` 这条环境性剔除面（56）；不是 runner 问题，也不是实现问题。**
守卫 `EXPECTED_CASES` 这一项的存在意义正在于此：它用「声明行 vs 我给的独立值」把口径错误挡住，而不是让它混进结论。

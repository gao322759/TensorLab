# abnormal 用例全局审计（app-ide 版）

- 任务：`TL-ABNORMAL-AUDIT`
- 口径裁决：`team-leader` 06:57 / 07:15 两次裁定
- 数据源（全部只读，未改用例、未改实现、未跑 runner）：
  - `.tmp\k2probe\cmp_after.json`（438 行，`tlErr` / `mlErr` / `status`）
  - `.tmp\k2probe\triage.tsv`（198 行差异+异常子集）
  - `tests\toolbox_cases\*.json`（冻结集，`node -e` + `JSON.parse` 直读）
  - `.tmp\k2probe\ab48.tsv` / `ab48.fixed.tsv`（本轮生成：48 条双报错明细 + GBK 反解文本）
- 结论一句话：**abnormal 用例当前不能作验收指标** —— 62 函数批次里 124 条中 **47 条（37.9%）期望与 MATLAB 实际不符**、**34 条零覆盖**、**17 条方向相反（TL 过严）**；且**这组数字只对 62 函数批次成立，全量 917 条必须重算**。

- **修订记录**
  - rev1（2026-12-07 07:30）：初版，`N''=2（待 which）/ M''=15`。
  - **rev2（2026-12-07 10:05）：用户范围裁决「`toolbox` 除 `matlab`/`shared` 外本轮不实现」+ Leader `which -all` 实测 ⇒ §2.1 归属列更新、`N''` 定稿为 **6/11**、新增 §2.3 归属重判增补（含 ⑤ 重算 `N'=11 / M'=21`）、§6 挂单改 9 条。判因一律未动。**
  - **rev3（2026-12-07 10:25）：§2.3 回填 Leader 10:21 提供的 6 组 `which -all` 实测（`margin`/`allmargin`/`kalman`/`d2c`/`d2d` → `control` 系列，确认 V2.0）；`dct`/`idct` → `images\images\private` + `signal\signal`，K44 不受影响。**仅 `intlinprog` 仍待** platform 的 458 函数 `which` 表。两个 N/M 均不变。**
  - **rev4（2026-12-07 10:50）：48 条双报错逐字对照完成（`intlinprog` 亦已实测为 `toolbox\optim\optim\` ⇒ V2.0，§2.3(b) 待核清零）。§3.1 补「MATLAB 侧无 identifier、TL 侧 47/48 有」；§3.2 ① 类改称「命名体系不同」并补两个反例；§6.2 挂单增第 10（identifier 未规范化）、第 11（随机算法用例不可复现）。判因与 `N''/N'` 均不变。**

---

## 0. 分母与口径（先看这节，否则所有数字都读错）

### 0.1 `124` 是批次样本，`917` 才是全量

| 数据集 | 规模 | 用途 |
|---|---|---|
| `cmp_after.json`（本轮 all 审计对象） | **438 行 / 62 个函数** | 每函数 7 条 = 3 normal + 2 boundary + abnormal 6/7；`ga`/`particleswarm`/`patternsearch`/`simulannealbnd` 各 8 条（多一条 abnormal-8） |
| 冻结 `tests\toolbox_cases\*.json`（32 个） | **458 个函数 / 3223 条用例 / 917 条 abnormal** | `TL-FULL-FROZEN-RERUN` 的实跑对象 |

实测命令（可复现）：

```powershell
node -e "const fs=require('fs');const c=JSON.parse(fs.readFileSync('.tmp/k2probe/cmp_after.json','utf8'));const m={};for(const r of c.results){const f=r.id.replace(/-[a-z]+-\d+$/,'');m[f]=(m[f]||0)+1}const d={};for(const k in m)d[m[k]]=(d[m[k]]||0)+1;console.log(d,m)"
# -> {"7":58,"8":4}
node -e "const fs=require('fs');const d='tests/toolbox_cases';let t=0,f=0,a=0;for(const x of fs.readdirSync(d).filter(y=>y.endsWith('.json'))){const j=JSON.parse(fs.readFileSync(d+'/'+x,'utf8'));for(const fn of (j.functions||[])){f++;a+=(fn.abnormal||[]).length;t+=(fn.normal||[]).length+(fn.boundary||[]).length+(fn.abnormal||[]).length}}console.log(f,t,a)"
# -> 458 3223 917
```

> **固定表述（Leader 07:15 采纳，写入本报告）**
> 「62 函数批次的 abnormal 审计结果**不能外推为冻结集结论**；其判断（abnormal 通过率不可信）成立且方向更强，但**具体比例必须在 917 条全量上重算**。」

### 0.2 判据定义（唯一口径）

| 形态 | 判据（`cmp_after.json` 字段，不看文本观感） | 条数 |
|---|---|---:|
| 假 PASS（零覆盖） | `status==='MATCH'` 且 `tlErr` 空 且 `mlErr` 空 | **34** |
| 期望写反 | `status` ∈ {`VALUE_DIFF`,`SHAPE_DIFF`} 且两侧均无 err | **13** |
| 有效 abnormal（MATLAB 报、TL 不报） | `status==='ML_ERR_ONLY'` | 12 |
| 双报错 | `status==='TL_ERR'` 且 `mlErr` 非空 | **48** |
| TL 过严（MATLAB 接受、TL 报错） | `status==='TL_ERR'` 且 `mlErr` 空 | **17** |
| 合计 | | **124** |

`triage.tsv` 不含 `MATCH` 行（设计如此），**引 `34` 只能引 `cmp_after.json`**。

---

## 1. 47 条「用例设计缺陷」登记草案

### 1.1 形态分布

| 形态 | 条数 | 涉及函数（条数） | 性质 |
|---|---:|---|---|
| 假 PASS（双侧不报错、值一致） | **34** | 26 个函数：`chi2inv`2 `goertzel`2 `moment`2 `paren`2 `punct`2 `sortrowsc`2 `subsindex`2 `zp2tf`2，其余 18 个各 1（`anova1` `bwconncomp` `bwlabel` `chi2pdf` `dct` `evalfr` `fcdf` `freqs` `idct` `imcrop` `iqr` `kaiser` `normfit` `optimget` `range` `rectwin` `strel` `vartest`） | **零覆盖**：用例什么都没测到，PASS 不构成证据 |
| 期望写反（输入合法却期望报错） | **13** | `xcorr`2 `xcov`2，其余各 1：`convn` `findpeaks` `fmincon` `iqr` `kruskalwallis` `lsqlin` `normfit` `range` `tf2zp` | **输入根本不是非法值**，用例声明与 MATLAB 实际相反 |
| 合计 | **47** | 37 个函数 | 占 124 的 **37.9%** |

典型用例（各 3）：

| 形态 | 典型 id | 实测现象 |
|---|---|---|
| 假 PASS | `sortrowsc-abnormal-6`、`paren-abnormal-6`、`moment-abnormal-6` | 两侧都不报错且数值完全一致（`MATCH`） |
| 期望写反 | `convn-abnormal-7`、`xcorr-abnormal-7`、`range-abnormal-6` | 两侧都不报错但形状/值不同（`SHAPE_DIFF`/`VALUE_DIFF`） |

### 1.2 影响

1. **abnormal 通过率不可作可信指标**：47/124 的用例对「健壮性」零区分力或方向相反；
2. 若把 abnormal PASS 计入"健壮性达标"，等于**用没测到的东西证明测到了**；
3. `34` 条假 PASS 里含 `optimget-abnormal-7`（按 `which -all` 属**基础 MATLAB**）—— **假 PASS 不是实现缺陷，仍属用例侧**，不要因为它落在基础域就去改实现。

### 1.3 修复方向（登记，不自行执行）

| 形态 | 修法 | 不许的做法 |
|---|---|---|
| 假 PASS | 把输入换成**真非法值**（越界/错类型/错维度/缺必填），或**降级为 normal 用例**并明确它测的是"合法输入不报错" | 保留原输入、只改期望（会把"没测到"洗成"通过"） |
| 期望写反 | 二选一：① 改输入为真非法值（保持 abnormal 语义）；② 改判为 normal/boundary 用例（承认输入合法） | 为了让对拍变绿而放宽 `compare` 字段 |

**与 6a 的区别（必须并列、不能混）**：6a 是「用例沿用了函数已变更的旧契约（输出个数/位置参数）」，函数侧无错；本节 47 条是「**用例期望本身写反**」，函数侧也无错 —— 两者都是**用例侧缺陷**，但成因与修法不同，登记时分开。

---

## 2. 17 条「MATLAB 接受、TL 报错」（TL 过严）—— 缺陷形态细分 + 归属

### 2.1 逐条实测（`cmp_after.json`：`status=TL_ERR` 且 `mlErr` 空）

| # | 用例 | TL 报错原文 | 仓库路径 | MATLAB 产品线（`which -all` 实测） | 归属 |
|---|---|---|---|---:|
| 1 | `fminsearch-abnormal-6` | `x0 must have at least 2 elements (use fminbnd for 1-D)` | `toolbox/optimization/fminsearch.m` | **基础 MATLAB**：`D:\...\toolbox\matlab\optimfun\optimfun\fminsearch.m`（Leader 09:53 实测） | **本轮** |
| 2 | `fminsearch-abnormal-7` | 同上 | 同上 | 同上 | **本轮** |
| 3 | `ga-abnormal-8` | `lower bounds must not exceed upper bounds` | `toolbox/optim_batch/ga.m` | Global Optimization | V2.0 |
| 4 | `particleswarm-abnormal-8` | 同上 | `toolbox/optim_batch/particleswarm.m` | Global Optimization | V2.0 |
| 5 | `patternsearch-abnormal-8` | 同上 | `toolbox/optim_batch/patternsearch.m` | Global Optimization | V2.0 |
| 6 | `simulannealbnd-abnormal-8` | 同上 | `toolbox/optim_batch/simulannealbnd.m` | Global Optimization | V2.0 |
| 7 | `parallel-abnormal-6` | `LoadMember on non-object` | `toolbox/control/parallel.m` | Control System | V2.0 |
| 8 | `parallel-abnormal-7` | 同上 | 同上 | Control System | V2.0 |
| 9 | `series-abnormal-6` | 同上 | `toolbox/control/series.m` | Control System | V2.0 |
| 10 | `series-abnormal-7` | 同上 | 同上 | Control System | V2.0 |
| 11 | `ss2zp-abnormal-7` | `semantic function ss2zp expected 4 inputs, got 5` | `toolbox/control/ss2zp.m` | **shared** `toolbox\shared\controllib\general\`（Leader 实测） | **本轮** |
| 12 | `tf2ss-abnormal-6` | `denominator leading coefficient must be non-zero` | `toolbox/control/tf2ss.m` | **shared** `toolbox\shared\controllib\general\`（Leader 实测） | **本轮** |
| 13 | `tf2ss-abnormal-7` | `Index 1 out of bounds (1 to 0)` | 同上（`tf2ss`） | **shared**，同上 | **本轮** |
| 14 | `zp2ss-abnormal-7` | `denominator must have degree at least 1` | `toolbox/control/zp2ss.m` | **shared** `toolbox\shared\controllib\general\`（Leader 实测） | **本轮** |
| 15 | `chi2pdf-abnormal-7` | `gammaln: input must be nonnegative: input values must be nonnegative` | `toolbox/stats_pdf/chi2pdf.m` | Statistics and ML | V2.0 |
| 16 | `fcdf-abnormal-7` | 同上 | `toolbox/stats_pdf/fcdf.m` | Statistics and ML | V2.0 |
| 17 | `zscore-abnormal-7` | `if condition: expected scalar logical or numeric value, got numeric array` | `toolbox/stats/zscore.m` | Statistics and ML | V2.0 |

**N'' / M''（2026-12-07 09:53 定稿，范围裁决 + `which -all` 实测后的最终值）**

- **`N'' = 6`（本轮修）**：`fminsearch` 2（`toolbox\matlab\optimfun\optimfun\`）+ `tf2ss` 2、`zp2ss` 1、`ss2zp` 1（`toolbox\shared\controllib\general\`）
- **`M'' = 11`（V2.0 只登记）**：`parallel` 2、`series` 2（`toolbox/control/`）、`ga` 1、`particleswarm` 1、`patternsearch` 1、`simulannealbnd` 1（Global Optimization）、`chi2pdf` 1、`fcdf` 1（`toolbox/stats_pdf/`）、`zscore` 1（`toolbox/stats/`）
- 校验：6 + 11 = 17 ✔

**口径变化的两个来源（都必须记住）**：
1. 用户范围裁决：**`toolbox` 子表除 `matlab`、`shared` 外，本轮不实现，留 V2.0**；
2. `which -all` 实测把"仓库路径/产品线名字"的推断全部推翻：`fminsearch` 在 `matlab/optimfun`、`tf2ss`/`zp2ss`/`ss2zp` 在 `shared/controllib/general` —— **它们在仓库里都放在 `toolbox/control/` 下**，按仓库路径判会全部误判成 V2.0（我 06:57 版就是这么判的）。

> 早前版本的 `N''=2 / M''=15`、以及"若 `which` 显示 `fminsearch` 不在 `toolbox\matlab\` ⇒ `0/17`"**均已作废**，不要复用。

> **判据纪律（Leader 07:08 定，必须遵守）**：函数归属的唯一可信判据是 `which -all` 的实际路径，**不是仓库路径、也不是产品线名字**。
> 现成反例：`convn`（仓库 `toolbox/signal/`、MATLAB `datafun`）、`optimget`（仓库 `optim_extra/`、MATLAB `matlab/optimfun`）。
> 上表「MATLAB 产品线」列**均未经 `which` 实测**，仅作待核清单；**请 numeric 把上表 13 个函数（含 `fminsearch`）一并 `which -all`**，回来我只改归属列、不动条数。

### 2.2 缺陷形态三分类（这才是「该不该修」的依据）

| 形态 | 条数 | 用例 | 性质 |
|---|---:|---|---|
| **A. TL 内部错误当用户错误泄漏**（TL 在合法输入上抛内部异常/类型转换错） | 6 | `parallel-abnormal-6/7`、`series-abnormal-6/7`（`LoadMember on non-object`）、`tf2ss-abnormal-7`（`Index 1 out of bounds`）、`zscore-abnormal-7`（`if condition: expected scalar logical`） | **最严重**：MATLAB 静默给出结果，TL 直接崩在内部实现上。即便归属 V2.0，「内部错误不该当用户错误」这条应作全局缺陷登记 |
| **B. TL 自设额外校验（比 MATLAB 严）** | 7 | `fminsearch-abnormal-6/7`（`x0` 要求 ≥2 元素）、`tf2ss-abnormal-6`（分母首项非零）、`zp2ss-abnormal-7`（分母阶数 ≥1）、`ss2zp-abnormal-7`（arity 4 vs 5）、`chi2pdf-abnormal-7` / `fcdf-abnormal-7`（`gammaln` 非负） | TL 在校验层"多加一道门"；有的是合理加固、有的是把 MATLAB 的合法输入判死 ⇒ **须逐条对 MATLAB 实测确认**后再判"过严缺陷"还是"可接受的加固" |
| **C. `lb > ub` 校验（4 个全局优化函数同一条）** | 4 | `ga/particleswarm/patternsearch/simulannealbnd-abnormal-8` | **不可判因**：MATLAB 侧 `mlErr` 为空，但我未用 raw 采集复核该批输入；MATLAB 对 `lb>ub` 通常也应报错 ⇒ **先复核，不能凭推断定性**（推断值 ≠ 证据） |

**A 类建议不按产品线挂单**：6 条里有 4 条是同一个 `LoadMember on non-object` 内部错误（`parallel`/`series`），它同时出现在 §3 的 ② 类 11 条里 —— 这是一个**跨函数的共用内部错误文本**（全批 15 次），应作为**一条**「L7 错误信息规范化 / 内部错误不得直出」登记，而不是按函数拆 6 条。

### 2.3 归属重判增补（2026-12-07 09:53 范围裁决后；**只改归属，判因一律不动**）

> **rev3 更新（10:21）**：Leader 提供的 6 组 `which -all` 实测结果已回填——`margin`/`allmargin`（`control\ctrlanalysis`）、`kalman`（`control\ctrldesign\@ss`+econ）、`d2c`/`d2d`（`control\ctrlobsolete`）**全部确认 V2.0**；`dct`/`idct`（`images\images\private` + `signal\signal`）**不影响 K44**。**仅 `intlinprog` 仍待 platform 的 458 函数 `which` 表**。`N''=6 / M''=11`、`N'=11 / M'=21` 均不变。

**裁决原文**：`toolbox` 子表**除 `matlab`、`shared` 外**，本轮不实现，留 V2.0。

**（a）17 条：`N''` 从 2 → **6**，`M''` 从 15 → **11**（已在 §2.1 表内改完）**

| 新归属 | 条数 | 用例 | 判据 |
|---|---:|---|---|
| 本轮 | **6** | `fminsearch-abnormal-6/7`（`matlab/optimfun`）、`tf2ss-abnormal-6/7`、`zp2ss-abnormal-7`、`ss2zp-abnormal-7`（`shared/controllib/general`） | 用户裁决 + Leader `which -all` 实测 |
| V2.0 | **11** | `parallel`2、`series`2（`control`）、`ga`/`particleswarm`/`patternsearch`/`simulannealbnd` 各 1（Global Optimization）、`chi2pdf`/`fcdf`（`stats_pdf`）、`zscore`（`stats`） | 同上（均不在 `matlab/`、`shared/` 下） |

**（b）48 条双报错里归属随之变动的条目（判因不动）**

| 分组 | 用例 | 原归属 | 新归属 | 依据 |
|---|---|---|---|---|
| §3.3 ② | `evalfr-abnormal-7`、`isct-abnormal-6/7`、`isdt-abnormal-6/7`（共 5） | V2.0 | **本轮** | `evalfr/isct/isdt` → `toolbox\shared\controllib\engine\`（Leader 实测） |
| §3.4 ③-2 | `ss2zp-abnormal-6`、`zp2ss-abnormal-6`（共 2） | V2.0 | **本轮** | `toolbox\shared\controllib\general\` |
| 已核（V2.0 确认） | `margin-abnormal-6/7`、`kalman-abnormal-6`、`d2c-abnormal-6/7`、`d2d-abnormal-6/7`、`allmargin-abnormal-6/7`（共 **9**） | V2.0 | **V2.0** | `which -all` 实测（Leader 10:21）：`margin`/`allmargin` → `toolbox\control\ctrlanalysis\`；`kalman` → `toolbox\control\ctrldesign\@ss\` + econ；`d2c`/`d2d` → `toolbox\control\ctrlobsolete\` —— **全在 `control`，不属 `matlab`/`shared`** |
| 已核（V2.0 确认） | `intlinprog-abnormal-6/7`（2） | V2.0 | **V2.0** | `which -all` 实测（app-ide，Leader 10:25 限域例外）：`D:\Program Files\MATLAB\R2026a\toolbox\optim\optim\intlinprog.m` ⇒ **Optimization Toolbox，不是 `shared/optimlib`**，本轮的疑点排除、`N''/M''` 不增不减 |

**（c）连带影响：⑤ 32 条的 `N'` / `M'` 也必须重算（**这条 Leader 未点，但同一条裁决直接改变结果**）**

⑤ 32 条 = 12 条容差 + 20 条真差异。12 条容差判「默认容差口径差异（TL 更严）」**不判缺陷**，故不进 `N'/M'`（即便 `fminsearch`/`fmincon`/`lsqlin` 都因落在 `matlab`/`shared` 而进本轮，**也不增加真活**）。

20 条真差异重判后：

| 新归属 | 条数 | 用例（条数） | 依据 |
|---|---:|---|---|
| 本轮 | **9** | `lsqlin`1（`shared/optimlib`）、`ss2zp`1 + `tf2zp`3 + `zp2ss`4（`shared/controllib/general`） | Leader `which -all` 实测 |
| V2.0 | **11** | `kruskalwallis`2、`glmfit`4、`normfit`1（stats）、`margin`4（control） | 同上 |

⇒ **`N'` 从 2 → 11（2 + 9），`M'` 从 30 → 21**（2 + 9 + 21 = 32 ✔）。
原 `N'=2 / M'=30`（`convn-abnormal-7` + `range-abnormal-6` 两条）**被本增补取代**，不可再用。
（`convn`/`range` 两条的 `which -all` 仍待 numeric 落地；若它们落在 `shared`/`matlab`，`N'` 不变——它们在 `N'` 里本来就是"本轮"。）

**（d）不受影响的桶（已核，明确不动）**

| 桶 | 条数 | 为什么不动 |
|---|---:|---|
| 6a（用例侧契约不符） | 30 | `sortrowsc`（MATLAB 内部私有）、`stft`（signal）、`ga`/`simulannealbnd`/`patternsearch`/`particleswarm`（Global Optimization）、`allmargin`（control）—— **无一条在 `matlab/` 或 `shared/`** |
| K44（输入侧） | 44 | 仍是 `N=5 / M=39`（`optimget` 4 + `convn` 1 已由 Leader 07:08 更正）；44 条里无 `shared` 域函数。**`dct`/`idct` 已核**：`which -all` → `toolbox\images\images\private\` + `toolbox\signal\signal\`（Leader 10:21 实测）⇒ 不属 `matlab`/`shared`，**K44 的 `N/M` 不受影响** |
| 假 PASS + 期望写反 | 47 | 属**用例侧缺陷**，不参与归属判定 |

---



## 3. 48 条「双报错」三分类

### 3.1 方法与诚实声明

`cmp_after.json` **只存 `message` 文本，不存 MATLAB `identifier`**；`refetch` 那 74 条（`k44.idmsg.tsv`）只覆盖 `ML_ERR_ONLY`，**不含这 48 条**。
⇒ **本节是「语义三分类」，不是 identifier 字符串比对**。

> **rev4 更新（10:45）：逐字对照已完成，落盘 [`2026-12-07-ab48-identifier-evidence-app-ide.md`](2026-12-07-ab48-identifier-evidence-app-ide.md)。**
> 两侧 raw Buffer 采集（ML `C:\Users\Public\k2ml\ml_all.m` 的块、TL `.tmp\k2probe\tl_snapshot` 的块，**代码一字未改只改 catch**），48/48 两侧命中，`U+FFFD=0`/`?=0`/往返 `compare=0`。
> 实测结果：**identifier 逐字相同仅 2 条**（都在 ③ 组的 `kaiserord`）、**message 逐字相同 0 条**；**TL 侧 47/48 有 identifier**（`RunMat:*` / `<fn>:<field>` 体系），另发现 1 条**不可复现**（`simulannealbnd-abnormal-7` 本次 TL 未报错）与 3 条 **identifier 实为截断的 Rust Debug 串/英文句子**。
> ⇒ 本节的三分类**判因与条数不变**，但 ① 类应改称「**命名体系不同**」（见 §3.2 注）。

`mlErr` 是 GBK 误读产物，本轮用 `.tmp\k2probe\ab48.fixed.tsv` 做 936→UTF-8 反解后人工判读（**只作可读参考，不作逐字节基准**，理由见 `docs/testing/matlab-output-encoding.md` §7.2）。

### 3.2 三个数

| 分类 | 条数 | 定义 | 处置 |
|---|---:|---|---|
| ① 语义一致，**identifier 命名体系不同**（原表述"仅语言/文案差异"已按 rev4 收窄） | **16** | 同一校验点、同一拒绝理由；实测 **identifier 逐字相同 0/16、message 逐字相同 0/16** —— 差异不是"文案"而是**命名体系 + 语言** | **可接受**，登记「命名体系差异」，不计缺陷 |
| ② 语义等价（同一拒绝点，TL 文案不同或泄漏内部错误） | **14** | 两条都因**同一个非法输入**被拒，TL 的报错点与 MATLAB 同族 | 不计缺陷；其中泄漏内部错误的并入 §2.2 A 类的「错误信息规范化」 |
| ③ 语义不同（拒绝**理由**不同） | **18** | 同一输入两侧各自撞上**不同**校验点 | 逐条给判因（见 3.4） |
| 合计 | **48** | | |

**rev4 逐字层面的两个反例（都很有价值）**：
- **① 组 16 条 identifier 全不同名**，但语义逐字对译。典型 `ttest-abnormal-6/7`：ML `stats:ttest:BadAlpha` / TL `ttest:BadAlpha`（**只差产品线前缀**），message 是同一句话的中英对译 ⇒ 说明"差异"在**命名体系**，不在语义。
- **③ 组有 2 条 identifier 逐字相同**（`kaiserord-abnormal-6/7` 都是 `signal:kaiserord:InvalidRange`），但两侧 `message` 指向**不同非法点**（ML 报"频带边缘频率必须介于 0 和 Fs/2"，TL 报"f 必须含 2*numel(a) 个边界"）⇒ **identifier 相等不能判"同因"**，反过来 identifier 不同也不能判"不同因"。
- 结论：**只靠 identifier 做 48 条的机器判定不成立**，必须 identifier + message 语义双轨；本报告的三分类仍以此为准。

### 3.3 ② 的逐条清单（14 条，不计缺陷）

| 用例 | TL | MATLAB（反解后） |
|---|---|---|
| `bwconncomp-abnormal-6` | `[3, 3] }) to f64` | 要求第 2 个输入 `CONN` 为有效连通性设定符 |
| `bwlabel-abnormal-6` | `[3, 3] }) to f64` | `BWLABEL1` 要求 `CONN` 为 4 或 8 |
| `c2d-abnormal-6` | `sample time must be positive` | 第二个输入必须为有限正标量 |
| `c2d-abnormal-7` | `supported methods: zoh, tustin` | 离散化方法必须为下列之一（zoh/foh/impulse/tustin/matched/least-squares/damped） |
| `evalfr-abnormal-7` | `LoadMember on non-object` | 未定义与 `'double'` 输入对应的函数 `'evalfr'` |
| `intlinprog-abnormal-6` | `Index out of bounds` | `'Integer'` 参数值无效，索引必须为正整数 |
| `intlinprog-abnormal-7` | `Index out of bounds` | 整数约束索引必须在 `[1 numVars]` 内 |
| `isct-abnormal-6` | `LoadMember on non-object` | 未定义与 `'double'` 输入对应的函数 `'isct'` |
| `isct-abnormal-7` | 同上 | 同上 |
| `isdt-abnormal-6` | 同上 | 未定义与 `'double'` 输入对应的函数 `'isdt'` |
| `isdt-abnormal-7` | 同上 | 同上 |
| `kalman-abnormal-7` | `LoadMember on non-object` | 未定义与 `'double'` 输入对应的函数 `'kalman'` |
| `minreal-abnormal-6` | `tol must be a real nonnegative scalar` | 第二个输入必须为实数值 |
| `minreal-abnormal-7` | `LoadMember on non-object` | 未定义与 `'double'` 输入对应的函数 `'evalfr'` |

> ② 里 **7 条**是 `LoadMember on non-object` —— 与 §2.2 A 类同源，属**一处**实现缺陷（见 §2.2 末）。

### 3.4 ③ 的逐条判因（18 条）

**③-1 用例沿用旧契约（6a，不是缺陷）—— 3 条**

| 用例 | TL | MATLAB | 判因 |
|---|---|---|---|
| `allmargin-abnormal-6` | `LoadMember on non-object` | `输出参数太多。`（`MATLAB:TooManyOutputs`） | 6a：用例写 4 输出，R2026a `nargout('allmargin')=1` |
| `allmargin-abnormal-7` | 同上 | 同上 | 6a，同上 |
| `mle-abnormal-6` | `unsupported distribution` | `参数的数目不正确。` | 6a：用例用位置参数 `mle(x,'normal')`，R2026a 只接受 name-value |

**③-2 同一非法输入、两侧各自撞不同检查点（都拒绝，非缺陷）—— 11 条**

| 用例 | TL | MATLAB | 说明 |
|---|---|---|---|
| `d2c-abnormal-6` | `tf: numerator coefficients must be finite` | 第二个输入必须为字符向量或选项集 | TL 先撞 model 校验，MATLAB 先撞参数类型 |
| `d2c-abnormal-7` | `argument #2 failed class validation (expected double)` | 转换方法必须为下列之一 | **值得单独看**：TL 期望第 2 参数是 `double`，MATLAB 期望是方法名 ⇒ 签名残留旧形态（`TL-L7-*` 侧） |
| `d2d-abnormal-6` | `tf: numerator coefficients must be finite` | 第二个输入必须为有限正标量 | 同 d2c-abnormal-6 |
| `d2d-abnormal-7` | `supported methods: zoh, tustin` | 第三个输入必须为字符向量或选项集 | TL 撞方法名校验，MATLAB 撞类型校验 |
| `kaiserord-abnormal-6` | `f must contain 2*numel(a) band edges` | 频带边缘频率必须介于 0 和 `Fs/2` | WARN-31 §4 已知：该用例输入同时违反两条 |
| `kaiserord-abnormal-7` | `band deviations must be positive` | 同上 | 同上 |
| `kalman-abnormal-6` | `R must be a positive scalar.` | `QN` 矩阵最多只能有 1 行 | **参数序号错位**：TL 把非法值归到 `R`，MATLAB 归到 `QN` ⇒ 需人工核参数位置 |
| `margin-abnormal-6` | `LoadMember on non-object` | `输入参数的数目不足。` | ML 报 arity，TL 报对象类型 |
| `margin-abnormal-7` | 同上 | 同上 | 同上 |
| `ss2zp-abnormal-6` | `semantic function ss2zp expected 4 inputs, got 5` | `IU` 不能超过系统输入的数目 | **TL arity 过严**（5 输入被判死），与 K44 输出/输入侧 arity 同族 |
| `zp2ss-abnormal-6` | `denominator must have degree at least 1` | `必须为本征系统。` | TL 查阶数，MATLAB 查 proper |

**③-3 TL 在合法/近似合法输入上先崩（实现缺陷候选）—— 4 条**

| 用例 | TL | MATLAB | 判因 |
|---|---|---|---|
| `anova1-abnormal-7` | `Index out of bounds` | `X 与 GROUP 的长度必须相同` | TL 应在长度校验处报错，却越界崩溃 ⇒ **错误点错位 + 内部错误泄漏** |
| `ga-abnormal-7` | `Not enough input arguments.` | `变量的数量(NVARS)必须为正整数` | TL 报 arity，MATLAB 报值域 ⇒ TL 可能在解析阶段就少取参数 |
| `regionprops-abnormal-7` | `if condition: expected scalar logical or numeric value, got logical array with 0 elements` | `索引超出数组范围。` | TL 内部类型错误直出（`if` 条件拿到空 logical） |
| `simulannealbnd-abnormal-7` | `minus: array sizes are not compatible for broadcasting … 0 vs 2` | `You must provide an initial point.` | **TL 未校验必填 `x0`，先崩在广播减法** ⇒ 最典型的"校验缺失表现为崩溃" |

---

## 4. 「已交付报告与实测冲突项」（Leader 07:15 要求单列）

| 项 | 报告原文 | 实测 | 判据 | 处置 |
|---|---|---|---|---|
| `freqs-abnormal-6` | `2026-12-07-warn-31-toolbox-lead.md` §3.4/§6：「未动，性质是 **TL 校验缺失**」（意即 MATLAB 报错、TL 接受） | **双侧都不报错、值一致（`MATCH`）** | `cmp_after.json` 该行 `status=MATCH`、`tlErr`/`mlErr` 均空 | **假 PASS（零覆盖）**，不是"TL 校验缺失"。已转 platform raw 复跑以区分"MATLAB 当时真没报错"（用例设计缺陷）vs"`mlErr` 抽取漏了"（度量缺陷） |
| `optimget-abnormal-7` | 同上（§6 表列为"非法选项名 / 非法 opts 被 TL 接受"） | **双侧都不报错、值一致（`MATCH`）** | 同上 | 同上 |
| `mle-abnormal-7` | 同上 | 确为 `ML_ERR_ONLY`（在 K44 那 74 条内） | `triage.tsv` / `k44.idmsg.tsv` | **报告正确，不动** |

> 这一节的价值大于那 2 条用例本身：它是**"报告结论与实际数据不一致"的实例**，说明对拍报告里的定性结论必须回挂到可复核的字段（`status`/`tlErr`/`mlErr`），不能只留在叙述里。

---

## 5. 给 `TL-FULL-FROZEN-RERUN` 报告的常驻说明（可直接引用）

> **abnormal 类用例当前通过率不作为可信指标。** 62 函数批次实测 124 条 abnormal 中：34 条为**零覆盖**（双侧均不报错、值一致，PASS 不构成证据）、13 条**期望写反**（输入合法却期望报错）、17 条**方向相反**（MATLAB 接受而 TL 报错，属实现过严）——三者合计 **64 / 124 = 51.6129%** 不具区分力或方向可疑。另有 48 条双报错中 18 条两侧拒绝理由不同。
> **上述计数仅对 62 函数批次（`cmp_after.json`，438 行）成立，不得外推为冻结集结论；冻结集共 917 条 abnormal，具体比例须在全量重跑后重算。**

（比例给到小数点后 4 位，按 Leader 要求不做整数化。`64/124 = 0.516129…`）

---

## 6. 结论与挂单建议

### 6.1 结论

**GO-WITH-RISK** —— 四件事全部交付，且 09:53 范围裁决后归属已重判（`N''=6 / M''=11`，并连带把 ⑤ 重算为 `N'=11 / M'=21`）。剩余风险三条：
1. §2.2 **C 类 4 条**（`ga`/`particleswarm`/`patternsearch`/`simulannealbnd-abnormal-8` 的 `lb>ub`）MATLAB 侧未 raw 复核，**判因未定**；
2. **48 条无 MATLAB `identifier` 原文**，只能语义三分类；
3. §2.3(b) 里 **7 条待核归属**（`intlinprog-abnormal-6/7` 疑在 `shared/optimlib`，若成立则本轮 +2）。

### 6.2 挂单建议（9 条，均不属我领域，交 Leader 派）

| # | 建议挂给 | 内容 | 依据 |
|---|---|---|---|
| 1 | platform | 用例集清理：47 条（34 假 PASS + 13 期望写反），按 §1.3 修法；**不得只改期望** | §1 |
| 2 | platform / `TL-FULL-FROZEN-RERUN` | 常驻说明写入报告，并用**全量 917 条**重算比例 | §0.1、§5 |
| 3 | platform | raw Buffer 复跑 `freqs-abnormal-6`、`optimget-abnormal-7`，定性"用例缺陷"vs"度量缺陷" | §4 |
| 4 | platform | 采集链扩展：48 条双报错补 `identifier`（复用 `refetch\run_refetch.mjs`），把 §3 从语义三分类升级为 identifier 比对 | §3.1 |
| 5 | numeric | `which -all` 补测 **§2.3(b) 的 7 条待核**（`intlinprog`、`margin`、`kalman`、`d2c`、`d2d`、`allmargin`）+ `dct`/`idct`（查 K44 是否受影响） | §2.3(b)(d) |
| 6 | **numeric / 本轮（范围已定）** | `fminsearch` 2 条（`x0` 要求 ≥2 元素）+ `tf2ss` 2 + `zp2ss` 1 + `ss2zp` 1 = **`N''=6` 真活**，按 §2.2 B 类逐条对 MATLAB 实测确认"过严"而非"合理加固" | §2.1、§2.3(a) |
| 7 | toolbox（全域，一条） | **「内部错误不得当用户错误直出」**：`LoadMember on non-object`（全批 15 次：48 条里 11 + 17 条里 4）、`Index out of bounds`、`if condition: expected scalar logical`、`minus: array sizes…broadcast` —— 按**一处**登记，不按函数拆 | §2.2 A、§3.3 |
| 8 | toolbox / V2.0 | `simulannealbnd` 未校验必填 `x0`（先崩在广播减法）、`anova1` 越界先于长度校验、`kalman` 错误参数序号错位、`parallel`/`series` 的 `LoadMember` —— 三条"校验缺失表现为崩溃/错位" + 1 条内部错误 | §3.4 ③-3、③-2 |
| 9 | Leader（裁决） | §2.2 **C 类 4 条** `lb>ub`：先 raw 复核 MATLAB 是否接受；若接受则与 `fminsearch` 同属"过严"、进本轮；若不接受则是用例错 | §2.2 C |
| 10 | toolbox（全域，与第 7 条合并为一处） | **「TL identifier 未规范化」**：3 条 identifier 实为**截断的 Rust Debug 串/英文句子**（`bwconncomp-abnormal-6`、`bwlabel-abnormal-6` 的 `cannot convert LogicalArray(LogicalArray { data: [1, 0, 0, 0, 1, 0, 0, 1, 1], shape`、`regionprops-abnormal-7` 的 `Matrix must be square for matrix power`）；另 `MATLAB:uniquetol:TolArg` 用了 `MATLAB:` 前缀但末段名与 MATLAB 不同，易被误判"已对齐" | [ab48 证据](2026-12-07-ab48-identifier-evidence-app-ide.md) §3.2、§3.4 |
| 11 | platform（用例集） | **随机算法用例不可复现**：`simulannealbnd-abnormal-7` 在 `cmp_after` 里报 `minus: broadcast`、本次同二进制重跑**不报错** ⇒ 该类 abnormal 用例须**固定随机种子或从对拍集剔除**（`particleswarm-boundary-4` 同类） | ab48 证据 §3.3 |

### 6.3 与既有结论的关系

- **WARN-31 的 16 条转 PASS 不受影响**：34 条假 PASS **全部**是 `abnormal-*`，16 条转 PASS **全部**是 `normal-*`/`boundary-*`，**id 空间不相交 ⇒ 重叠恒为 0**（结构性必然，非抽样）。
- **44 条 K44 归属表按 Leader 07:08 更正为 `N=5 / M=39`**（`convn` 1 + `optimget` 4 本轮；判据以 numeric 的 `which -all` 为准，见 `docs/review/2026-12-07-k44-function-ownership.md`）。本报告 §2 的 17 条**不复用**那张表的结论，独立按 `which` 判据重列。范围裁决后经核：44 条里无 `shared`/`matlab` 域新增（唯一待核 `dct`/`idct`）。
- **⑤ 32 条的 `N'/M'` 已被 §2.3(c) 重算为 `N'=11 / M'=21`**（原 `N'=2 / M'=30` 作废）：`lsqlin`1 + `ss2zp`1 + `tf2zp`3 + `zp2ss`4 = 9 条因落在 `shared` 进本轮，`convn`/`range` 2 条保持本轮。**实测 32 条 `VALUE_DIFF` 无 `optimget`**，落点 `fmincon`4 `fminsearch`5 `glmfit`4 `kruskalwallis`2 `lsqlin`3 `margin`4 `normfit`1 `particleswarm`1 `ss2zp`1 `tf2zp`3 `zp2ss`4。
- 12 条容差**全部落在 4 个优化函数**（`fminsearch`5 `fmincon`4 `lsqlin`2 `particleswarm`1），判因「默认容差口径差异（TL 更严）」、不判缺陷 ⇒ **即便 `fminsearch` 属基础 MATLAB，也不增加真活**。此处理方式按 Leader 要求作为**范例**写进本报告：**判因诚实、不动用例、不判缺陷、不改尺子**。

---

## 附：复核命令

```powershell
# 34 假 PASS / 13 期望写反 / 17 TL 过严 / 48 双报错
node -e "const c=require('./.tmp/k2probe/cmp_after.json');const ab=c.results.filter(r=>/-abnormal-/.test(r.id));console.log([ab.filter(r=>r.status==='MATCH'&&!r.tlErr&&!r.mlErr).length,ab.filter(r=>(r.status==='VALUE_DIFF'||r.status==='SHAPE_DIFF')&&!r.tlErr&&!r.mlErr).length,ab.filter(r=>r.status==='TL_ERR'&&!r.mlErr).length,ab.filter(r=>r.status==='TL_ERR'&&r.mlErr).length]);"
# -> [34,13,17,48]
```

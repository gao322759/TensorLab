# 10 条 FAIL 候选判据的变异测试（证明「新尺子不是橡皮图章」）

> 任务：`TL-RERUN-10FAIL-MUTATION`（Leader 2026-12-08 23:52 指派）
> 归档目录：`docs/review/2026-12-08-rerun-10fail-mutation/`
> 受测物（唯一）：`target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe`
> 　180,750,848 B / mtime 2026-12-08 22:06:05 / `C6BAF9809B468271FF43868B8CEC6C66D0B9D068C38F516868F33F310CCDDAAD`
> 对照物：`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe`（26.1.0.3203278）
> 基线数据：`target\toolbox-tests\results.json`（6,298,855 B / 2026-12-08 23:31:06.232 / `583BA4D0C5EC2A3538C7B2D70BE626990360962395C8341C6C007AC04B7128E2`）

---

## §0 边界与版本说明

### §0.1 边界（先声明，后动手）

1. **本单只产证据，不改任何尺子。** 未改动：`tests\toolbox_compare.mjs`、任何用例（`tests\toolbox_cases\**`）、任何 tol、任何实现（`toolbox\**`、`third_party\**`）、`docs\gaps.md` 的任何**判据**（只在 B 表追加了一条**缺口登记行** B12，见 §6，属"登记"不属"判据"）。
2. **受测 exe 只用冻结产物** `C6BAF980…`；**未使用** `target\debug\`（Leader 明示该目录已变为 `EFDE428C…`，当基座即错锚）。旧 exe（`2A1078CE… / 016B163E… / 3EFAC5A2…`）未参与本单任何结论。
3. 证据文件与分诊报告**共用同一目录** `docs\review\2026-12-08-rerun-10fail-triage\raw\`、`…\probes\`（同一次会话采集，不复制、不搬动，避免两套 sha）。
4. 分诊报告 `…\2026-12-08-rerun-10fail-triage\REPORT.md`（28,538 B / `6FEE106F…6892B6`）**未被改动**；本单对它的更正按"记录错了就在台账加更正行、不回写记录"的既定规矩处理（见 §5）。

### §0.2 本文件是第 2 版：第 1 版作废，原因写在明处

| 版本 | 三元组 | 状态 |
|---|---|---|
| 第 1 版 | 20,342 B / LF 245 / `EA62CA0472E2300B30A668415EC071FE3911A44CED6D0E8F77CB70ECE03ECCDB` | **作废**（未交付给任何人） |
| 第 2 版（本文件） | 见任务 `note`（文件不能自证自身 sha） | 有效 |

**作废原因**：第 1 版把判定式写成 `maxAbs ≤ tol` **且** `maxRel ≤ tol`（AND）。这是**我自己加的严格度**，与受测 runner 的实际语义不一致——`tests\toolbox_compare.mjs:773` 是 `if (!(e.abs <= c.tol || e.rel <= c.tol))`，即 **abs 或 rel 任一在 tol 内即算过（OR）**。尺子若比被测对象更严，就会给出"更漂亮的 FAIL 抓取率"却与真实门禁行为不符，属于量具失真。第 2 版改为 OR，**并逐项重跑了全部判定**，δ\* 表与结论随之变化（§2.2、§2.3、§3.1 已按 OR 重算；两张判定表也重新生成，见 §8）。
这条自纠是本单最有价值的产出之一：**我自己的第一版尺子就"比尺子更严"，如果不自查就会拿一份比门禁更凶的表去说服人。**

---

## §1 尺子的复算口径（Leader 两次索要，这里给全）

### §1.1 zp2ss（A 族）——不变量是什么、怎么算、容差怎么定

| 项 | 口径 |
|---|---|
| 比较的量 | 传递函数的**取值** `H(s) = C·((s·I − A) \ B) + D`（标量，单输入单输出） |
| 频点集 | `s ∈ {0.7, 2.3, −0.35, 1.9, 3.1, −2.6}`（6 个实数点，**全部非极点**；4 个用例的极点集为 {−2,−3}/{−1,−2}/{−3,−4}/{−4,−5,−6}，采样点与最近极点距 ≥0.6） |
| 判定式 | `pass ⇔ (max_i |ΔH_i| ≤ tol) 或 (max_i |ΔH_i| / max(1,|H_ML(s_i)|) ≤ tol)` —— **abs 或 rel 任一满足即过**，与 `toolbox_compare.mjs:773` 的 `e.abs <= c.tol || e.rel <= c.tol` **逐字同语义** |
| tol | **1e-8**，即用例自身的 tol（`zp2ss-*` 各用例 tol=1e-8），**不另立容差** |
| 相对量的分母 | `max(1, |H_ML(s_i)|)`：防止小值把相对误差放大（s=3.1 附近 H≈0.13，s=−2.6 附近 H≈6.67，跨度 50 倍） |
| 不是 tf 系数比、不是 zpk 系数比 | 两侧都**没有** `ss2tf`/`ss2zpk`（TL 侧未实现）；用它们等于拿"尚未对拍过的量具"去验证另一个量具。而 `\`、`eye`、矩阵乘法两侧都已逐例验证过 |
| 为什么 6 点就够（判据依据） | 3 阶严格真分式 `num(s)/den(s)`：`num` 3 个系数、`den` 4 个系数，比值只有 **6 个自由度**。6 个互异且非极点的实点上取值相等 ⇒ 有理函数恒等（Vandermonde 非奇异）。2 阶只需 4 个自由度，6 点属**超定** |
| 实际余量 | 真实 TL vs ML 的 6 点最大差：R1 `7.994e-15`、R2 `6.883e-15`、R3 `3.908e-14`、R5 `6.217e-15`（相对量 ≤2.28e-14）⇒ tol=1e-8 留有 **6 个量级**余量 |

**为什么用 6 点而不是 2 点**（实测，不是推断）：把 `A(1,1)` 注入 1e-6 后——

| 口径 | 最大差 | 相对 tol=1e-8 的余量 |
|---|---|---|
| 只用 `s=0.7 / 2.3` 两点（R1） | `1.461e-8` | 仅 **1.5×** |
| 6 点（R1） | `7.222e-5` | **7200×** |
| 6 点（R2 / R3 / R5） | `5.642e-6` / `3.316e-6` / `5.718e-7` | 56× / 33× / 5.7× |
| 2 点（R2 / R3 / R5） | `6.645e-8` / `3.961e-8` / `1.113e-8` | 6.6× / 4.0× / 1.1× |

结论要说准：**2 点不是抓不到，而是余量薄到 1.1–6.6×tol**，任何一处实现偏差叠加就可能压线放行。采用 6 点是**为余量**（≥5.7×），不是为"2 点根本抓不到"。

### §1.2 B 族三格

| 用例族 | 比较的量 | tol | 依据 |
|---|---|---|---|
| glmfit（4 条） | `eta` 向量（6 点线性预测子）+ 残差偏差 `dev`；**完全分离的 2 条只比 `dev`** | 1e-8（用例 tol） | `glmfit` 默认自动加截距列 ⇒ `b` 不唯一（秩亏）或 MLE 不存在（完全分离）；而 `eta=X·b` 与 `dev` 在**所有** MLE 解上唯一（实测 TL↔ML：eta 相对差 ≤1.138e-13、dev 差 ≤2.109e-15） |
| lsqlin（1 条） | `resnorm` | 1e-8（用例 tol） | `C=ones(6,2)` 秩 1 ⇒ 解集是直线 `x1+x2=3.5`；`x` 不唯一，`resnorm` 唯一（两侧实测同为 17.5） |
| fmincon（1 条） | `fval`（本例无约束；不比 `x`） | **1e-4**（用例 tol） | `x=[1,1]` 处 `x1` 方向零梯度，最优解在该方向是一个区间；`fval` 唯一且是用户真正关心的量 |

---

## §2 A 族（zp2ss×4）双向结果

证据：`raw\P9_ZP2SSA.{TL,ML}.out.bin`、`raw\P8_ZP2SS6.{TL,ML}.out.bin`、判定表 `raw\ruler-mutation-A-sweep-214records.tsv`、`raw\ruler-mutation-verdicts.tsv`（三元组见 §8）。
求值器自检：**纯 JS 独立实现 vs 两侧 .m 算出的 H，8/8 通过，最大差 `3.908e-14`（tol 1e-12）** ⇒ 尺子的实现不依赖某一侧引擎。

### §2.1 必须 PASS 的方向：同一传递函数的**不同合法 realization**

`SIM` = 相似变换（A'=T\(A·T)、B'=T\B、C'=C·T、D'=D；T₂=[2 1;0 1]，T₃=[2 1 0;0 1 0.5;0 0 1]）；`PERM` = 状态重排（反转状态顺序，**显式逐元素搬运**，不用 `A(perm,perm)` 以免依赖索引特例）。**两侧引擎各自都跑这两个变体**（否则"合法"是我们自封的）。

| 用例 | 变体 | 矩阵逐元素最大差（TL 侧） | 与 ML 的 6 点 H 最大差 | 判定 |
|---|---|---|---|---|
| normal-1 | SIM | `dA=1.0 dB=0.5 dC=1.0` | 1.172e-13 | **PASS** |
| normal-1 | PERM | `dA=7.0 dB=1.0 dC=0.0`（C=[1,1] 对称，A、B 已变） | 1.972e-13 | **PASS** |
| normal-2 | SIM | `dA=1.0 dB=0.5 dC=0.0` | 3.331e-15 | **PASS** |
| normal-2 | PERM | `dA=3.0 dB=1.0 dC=2.0` | 8.882e-16 | **PASS** |
| normal-3 | SIM | `dA=2.0 dB=0.5 dC=4.0` | 1.030e-13 | **PASS** |
| normal-3 | PERM | `dA=13.0 dB=1.0 dC=6.0` | 9.592e-14 | **PASS** |
| boundary-5 | SIM | `dA=41.62 dB=0.5 dC=31.5` | 6.217e-15 | **PASS** |
| boundary-5 | PERM | `dA=120.0 dB=1.0 dC=105.0` | 4.441e-15 | **PASS** |

**矩阵逐元素确实不同（差 0.5～120），传递函数却在 1e-13 内一致 ⇒ 判 PASS。** 这正是 `zp2ss` 4 条 FAIL 的根因：旧判据比 `A2/C2` 逐元素，把合法 realization 差异判成错。
MATLAB 侧同样成立（SIM 的 `dA` 2.5～6.87、PERM 的 `dA` 3.0～5.48，H 差 ≤1.11e-16，全 PASS）⇒ 该方向不是 TL 特有性质。

### §2.2 必须 FAIL 的方向：注入真实偏差 + 「注入量级 → 判定」扫描

量级 δ ∈ {1e-9, 1e-8, 1e-7, 1e-6, 1e-5, 1e-4, 1e-3}；注入量 = `δ·max(1,|原值|)`；目标 = `A(1,1)`、`B(1)`、`C(1)`、`D(s=0)`、`极点 p₁`（按 zpk 真值面注入，**不是** realization 变换）、`增益 k×(1+δ)`。共 **24 组 × 7 档 = 168 档**。

| 用例 | A11 | B1 | C1 | D | 极点 p₁ | 增益 k |
|---|---|---|---|---|---|---|
| normal-1 | **1e-9** | 1e-8 | 1e-8 | 1e-8 | 1e-8 | 1e-8 |
| normal-2 | 1e-8 | 1e-7 | 1e-8 | 1e-7 | 1e-8 | 1e-8 |
| normal-3 | **1e-9** | 1e-7 | **1e-9** | 1e-7 | 1e-8 | 1e-7 |
| boundary-5 | 1e-8 | 1e-7 | 1e-8 | 1e-7 | 1e-7 | 1e-7 |

（表内 = **可判最小注入量级 δ\***，即该档及更大各档全部判 FAIL；统计：δ\*=1e-9 共 3 组、1e-8 共 13 组、1e-7 共 8 组）

- **单调性 24/24 组「PASS→FAIL」无一次反转**（`P` 全在 `F` 之前）。
- **最钝的目标也只到 δ\*=1e-7**：相对偏差 1e-7 及以上一律 FAIL；对"实现真的错了"这类量级（通常 ≥1e-3）**有 ≥4 个量级余量**。
- δ < δ\* 的档位落在 tol 之内，**判 PASS 才是正确的**（判 FAIL 即冤杀）。例：normal-2 的 `D`（=0）注入 1e-8 使 H 恰好变 `1.000e-8`，与 tol 相等，按判据里的 `<=` 属**边界通过**；同一目标注入 1e-7（变 `1.000e-7`）即越界判 FAIL —— 所以该组 δ\*=1e-7。

### §2.3 预登记失败：我原来要求"每档都 FAIL"，实测有 31 档没 FAIL

- 预登记的保守期望是"任何 δ 都必须 FAIL"；实测 **31 档判 PASS**，全部满足 δ < δ\*（或在 tol 内）。
- 这不是尺子不灵：tol=1e-8 的口径下，1e-9 级注入本来就在容差内，硬判 FAIL 就是**冤杀（假阳性）**。正确说法：**尺子有分辨率下限 δ\*（最钝 1e-7），下限以内按设计放行**。
- 这 31 档里还有一条是 B 族的：`lsqlin` 的 `x1+x2=3.5001`（偏离最优解集 1e-4）——resnorm 只升到 `17.50000006`（abs 6.0e-8、rel 3.4e-9），按 OR 语义 **PASS**。也就是说：**resnorm 尺子对"解集附近 1e-4 内的漂移"是放行的**，这是 tol 的必然结果，必须写明，不能假装它连 1e-4 都能抓。
- 把这两条写在此处，是为了防止有人拿"你们的扫描表里居然有 PASS"反过来指尺子是橡皮章：判据是**双向**的（合法差异 PASS / 偏差 FAIL），不是单向"全 FAIL 才叫有牙"。

---

## §3 B 族（glmfit / lsqlin / fmincon）双向结果

### §3.1 真缺陷必须 FAIL（17 档通过、1 档按 tol 放行）

| 族 | 构造的真偏差 | 判定 |
|---|---|---|
| glmfit G1/G3 | `eta×1.05`、`eta×1.5`、`eta×3`（dev 不变） | **FAIL ×6**（maxRelEta=5.0e-2 / 5.0e-1 / 2.0） |
| glmfit G1/G3 | `dev×1.05`、`dev×10` | **FAIL ×4**（devRel 5.0e-2 / 5.7e-3 / 9.0 量级） |
| lsqlin | `x1+x2 = 3.501 / 3.52 / 3.6 / 4.0` | **FAIL ×4**（resnorm 17.500006 / 17.5024 / 17.56 / 18.5；rel 3.4e-7 起） |
| lsqlin | `x1+x2 = 3.5001` | PASS（resnorm rel 3.4e-9，在 tol 内 —— 见 §2.3） |
| fmincon | `fval = 1.01 / 1.1 / 2.0`（劣于 MATLAB 的 1.0000012433513994） | **FAIL ×3**（rel ≥9.99e-3，tol=1e-4） |

关键点：**lsqlin 的尺子对"解集内游走"放行、对"离开解集"抓得住**（3.501 起即 FAIL），这正是把"逐元素比 x"换成"比 resnorm"想要的性质。

### §3.2 非唯一性必须 PASS（不冤杀）

| 现象 | 实测 | 判定 |
|---|---|---|
| lsqlin 两个不同解 `[1.75,1.75]` / `[3.5,0]`（`x` 差 1.75，相对 50%） | 两者 resnorm 均 17.5，与 ML 差 0 | **PASS** |
| glmfit G1 两份 `b` 差 50%（TL `0.47619047619047683` vs ML `0`） | `eta` 相对差 7.772e-16、`dev` 相对差 3.284e-16 | **PASS** |
| glmfit G3 两份 `b` 差（TL `-0.1244…` vs ML `0`） | eta 相对差 1.138e-13、dev 2.109e-15 | **PASS** |
| glmfit G2/G5 完全分离（`b` 相对差 1.838e-1 / 1.061e-1） | 两侧 `dev` 均 ~0（差 ≤2.665e-15），`eta` 不可辨识 ⇒ 只看 dev | **PASS** |
| zp2ss 4 条（§2.1） | 矩阵差 0.5～120，H 差 ≤1.97e-13 | **PASS** |

**残余风险（必须写明）**：分离用例的尺子对 `b` **没有牙**——这是定义域限制（MLE 不存在，`b` 无可判真值），不是尺子缺陷；代价是"分离用例里 b 算错"只能靠 `dev` 间接反映。若某实现让分离用例的 `dev` 也错、但错得互相抵消，尺子会放过。

---

## §4 「known 机制会不会是逃生通道」检验

Leader 的担心：known 能吸收任意错误 ⇒ 分桶是逃生通道。**结论：不能吸收任意错误；可吸收面 = 硬编码 4 条 + 内核限制闭集。**

### §4.1 代码事实（`tests\toolbox_compare.mjs`，只读）

- `KNOWN_CASE_WHITELIST`（:250–254）**硬编码**：`K53 → {ss2zp-normal-3, tf2zp-normal-1, tf2zp-normal-3}`、`K54 → {tf2zp-boundary-5}` ⇒ **容量恰 4 条**（`tools\analysis\known_escape_check.cjs` 从源码正则解析得同一结果，非手抄）。
- 三道闸（:243–254 注释 + :275–301 实现）：① gap 必须在 `docs\gaps.md` 存在且未关闭、reason 非空且不含模糊词（`待查/待定/TODO/…`）；② 声明必须落在白名单；③ 全量运行时白名单必须被**完整**声明，缺一条即 `declErrors`（退出码 3 不可判定）。
- 任一条不满足 ⇒ `knownInvalid` ⇒ **判 FAIL**（:692–696，fail-closed），不会静默降级成 PASS/SKIP。
- 机制级 `KNOWN`（:714–717）只在 **TL 的报错文本命中已登记内核限制表** 时触发；TL 正常返回错值一律不进 KNOWN。

### §4.2 数据事实（`results.json` 实测）

| 桶 | 条数 | 实际构成 |
|---|---|---|
| KNOWN | 40 | **全部**命中内核限制 `K21`（`K21` 在 `docs\gaps.md` 中存在：`exists_in_gaps.md=true`） |
| KNOWN-CASE | 4 | `ss2zp-normal-3` / `tf2zp-normal-1` / `tf2zp-normal-3`（K53）+ `tf2zp-boundary-5`（K54），**4/4 在白名单内** |
| FAIL | 10 | 与白名单**交集 = 0** ⇒ 本单这 10 格的真缺陷**不可能**被 known/known-case 吸收 |

`zp2ss×4 / glmfit×4 / fmincon / lsqlin` 这 10 个 case id 都不在白名单内，且 TL 侧是**算出了错值**（不是报错）⇒ 既不能走 KNOWN（要求 TL 报错且命中内核限制），也不能走 KNOWN-CASE（不在白名单）⇒ **只能落 FAIL**。这就是"分桶不是逃生通道"的实证。

### §4.3 残余风险（我不隐去）

1. **白名单 4 条里的 case 若有真缺陷被塞进去，会记 KNOWN-CASE 而非 FAIL**（数值仍完整留在 `detail`，且 KNOWN-CASE 不计入 PASS）。这是 2026-12-07 用户裁决确立的设计，不是本单能改的；写在此处是为了不让"FAIL=0"被误读成"全对"。
2. KNOWN 的入口依赖 `kernelLimit()` 的**错误文本匹配**，属字符串面；若真缺陷恰好抛出与 K21 同形的错误文本，会被记 KNOWN。**本单未做该对抗测试**（需构造特定错误文本的用例，属改用例，越界）。

---

## §5 更正：我在分诊报告里把 WARN 153 的分桶说错了

上一份交付（`…\2026-12-08-rerun-10fail-triage\REPORT.md` §3）写的是「WARN 153 = 23 条 ML 侧报错型 + **130 条数值差型**」。本单按 runner 判定分支（:720/:725/:747/:763/:791）逐条重新分桶，**"130 条数值差型"这个说法是错的**：

| 桶（判定分支） | 条数 | detail 前缀 |
|---|---|---|
| `:720` TL 接受了越界输入（未报错） | **95** | `TensorLab 接受了越界输入（未报错）` |
| `:725` TL 报错但 MATLAB 接受 | **32**（24 个函数） | `TensorLab 按预期报错：…；MATLAB 接受了该输入` |
| `:763` MATLAB 报错（TL 接受） | **23**（addpref 5 / initial 5 / tfdata 5 / sortrowsc 5 / lsim 1 / gmres 1 / findpeaks 1） | `MATLAB 报错：…` |
| `:791` 数值一致但形状不同 | **3** | `shape mismatch（数值一致，形状不同）` |
| 合计 | **153** | — |

**WARN 里"单纯数值差"的条数 = 0**：数值比不过 tol 的走 FAIL（:787–789），不走 WARN。因此 130 不是"数值差型"，而是 **95 + 32 + 3 = 130 条语义问题**（TL 越界校验缺失 / TL 过严 / 形状不一致）。
按既定规矩：**不回写分诊报告原文**，以本节为更正台账；引用 WARN 分桶一律引本表与 `raw\warn-buckets-153records.tsv`（§8 有三元组）。

顺带（只作规模证据，不另立单、不修）：95 条 `TL 接受越界输入` 的分布 ≈ `image/*` 22、`signal/*` 17、`stats/*` 13、`control/*` 12、`ops/*` 6、`datafun/*` 2、`optimization/*` 3、`timefun/*` 1 等（逐条见该 TSV）。这属 L7 越界校验面，需另立单裁决。

---

## §6 `addpref` 行为差异进 gaps（只追加 B 表一行）

新行 **B12**：`addpref`/`ispref`/`rmpref` 偏好**不跨进程持久化**——MATLAB 落盘、跨会话可见；TensorLab 仅进程内（`raw\P6_PEEK.TL.out.bin` 14 B vs `raw\P6_PEEK.ML.out.bin` 15 B；同 group 重复 `addpref`：TL exit 0、ML exit 1 且报 `MATLAB:addpref:PreferenceAlreadyExists`，见 `raw\P5B_ADD2.*.bin`）。影响与"待定"计划写在行内。

改动三件套（自证非覆盖、可复原）：

| 项 | 值 |
|---|---|
| 改前 `docs\gaps.md` | 100,799 B / LF 250 / CRLF 250 / 口径B 250 / `40F41ED151D183B890DFC6FB681C297ED77F18052795FFFBD96A9E14C544B297` |
| 插入位置 | **在字节 4,758 处插入 949 字节**（`GAP-B12` 行 + CRLF，紧接 B11 行之后） |
| 插入段 sha256 | `4D0965524AAEC6BD3DA74161BE695839694232F4CC656BB0EF6B316CE02BA590` |
| 删除该区间后重建 | 100,799 B / sha `40F41ED1…C544B297` = **改前值（逐字节复原）** |
| 改后 `docs\gaps.md` | 101,748 B / LF 251 / CRLF 251 / 口径B 251 / `4D959E731EA8C75CC518DE8CCD87316D109A18CFADB6D88B9A4BBAEC7E46C438` |

风险提示：`docs\gaps.md` 是 runner `known-case` 闸 1 的数据源（:256–269）。B12 编号是 `B` 前缀，不匹配 `^K\d+$`，**不会**被 `gapRowOf` 命中，也不影响 K53/K54 白名单判定（改后复跑 `known_escape_check.cjs`，结果不变：KNOWN 40=K21、KNOWN-CASE 4=白名单、交集 0）。

---

## §7 复现命令（逐条可跑，全部已固化为仓库内脚本）

```bat
cd /d F:\软件开发\TensorLab

:: 0) 受测物三元组（只用冻结 exe）
node tools\analysis\triplet.cjs "target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe"

:: 1) A 族变体探针：TL 侧 / MATLAB 侧各一次（同名 --id 会拒绝覆盖，重采请换 --id）
node tools\analysis\capture_bytes.cjs --id P9_ZP2SSA --side TL --label v2final-C6BAF980 ^
  --bin "target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe" --cwd "F:\软件开发\TensorLab" ^
  --outdir "docs\review\2026-12-08-rerun-10fail-triage\raw" --timeout 300 ^
  -- run "docs\review\2026-12-08-rerun-10fail-triage\probes\p9_zp2ss_familyA.m" --timeout-ms 120000
node tools\analysis\capture_bytes.cjs --id P9_ZP2SSA --side ML --label R2026a ^
  --bin "D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" --cwd "F:\软件开发\TensorLab" ^
  --outdir "docs\review\2026-12-08-rerun-10fail-triage\raw" --timeout 300 ^
  -- -batch "run('docs/review/2026-12-08-rerun-10fail-triage/probes/p9_zp2ss_familyA.m')"

:: 2) 6 点不变量 + A(1,1) 变异（p8；两侧各一次，同上换 --id P8_ZP2SS6）

:: 3) A 族判定表（214 行；文件已存在会拒绝覆盖）
node tools\analysis\ruler_mutation_v2.cjs

:: 4) 分辨率下限 δ* + 单调性（读上表；要求 reversals=0）
node tools\analysis\mutation_sweep_summary.cjs "docs/review/2026-12-08-rerun-10fail-triage/raw/ruler-mutation-A-sweep-214records.tsv"

:: 5) B 族判定表（36 行）
node tools\analysis\ruler_mutation.cjs

:: 6) WARN 153 分桶（只读；加 --write <path> 才落盘且拒绝覆盖）
node tools\analysis\warn_buckets.cjs

:: 7) known 逃生通道检验（要求 交集=0）
node tools\analysis\known_escape_check.cjs
```

---

## §8 交付物与三元组（口径B = LF(0x0A) + 末字节非 LF 时 +1；本批全部以 LF 结尾，故 B=LF）

| 产物 | bytes | LF | CRLF | 口径B | sha256 |
|---|---:|---:|---:|---:|---|
| 探针 `probes\p8_zp2ss_ruler6.m` | 2,540 | 68 | 0 | 68 | `2FC3C8626656D46C422922DFFADEC8C9F77E6D776ADD8A1412BA7C6A005F0830` |
| 探针 `probes\p9_zp2ss_familyA.m` | 5,978 | 160 | 0 | 160 | `B4DA2182ABD27840A58B3E46B91C00B75BF0404151186142EC39BBA69E9570E9` |
| `raw\P8_ZP2SS6.TL.out.bin` | 1,014 | 8 | 0 | 8 | `A4BAEDA10511E31B5AE24D337A26C1321A6B12EDE3E7E3757B29FA8AD51A4F14` |
| `raw\P8_ZP2SS6.ML.out.bin` | 1,026 | 8 | 8 | 8 | `BDFB737F564BA012768393364DBBA906E6C09B34291D271893BDF8C80858019E` |
| `raw\P9_ZP2SSA.TL.out.bin` | 2,560 | 12 | 0 | 12 | `B169648A2E4A3B0A12F25BDA26832E39C0FF9CF095EF04B0B174EC1C08EB2555` |
| `raw\P9_ZP2SSA.ML.out.bin` | 2,868 | 12 | 12 | 12 | `9C7EE3890229363D42A2A230CCDAA67E7999AE4610E5680370553ABF781FFAFB` |
| `raw\probe-manifest-17records.tsv` | 2,623 | 18 | 0 | 18 | `7CC75145A45EB9922B8D994CF438C4C6C1FE353B537449EBC23E057EEA4A2E73` |
| `raw\ruler-mutation-verdicts.tsv`（36 行） | 4,338 | 37 | 0 | 37 | `D49BCED1AAAA0D3C337CBE3D2910E8DABDD83830343B92F201784569A9B8826A` |
| `raw\ruler-mutation-A-sweep-214records.tsv`（214 行） | 21,720 | 215 | 0 | 215 | `F5D976FC944DAF8D3FEFCEB010CCEAEFAE9B4F89AD50721C2278298A98D2276C` |
| `raw\warn-buckets-153records.tsv`（153 行） | 15,793 | 154 | 0 | 154 | `B2C8D2F518F15D81CB52DDF8966311C687314BA91182EC44D862D4EE91DB97B4` |
| 工具 `tools\analysis\ruler_mutation.cjs` | 10,713 | 230 | 0 | 230 | `F89DF958585F3814D5A63B7F87D34D8ACC898F2C7EDAD40F39AA8258E2498808` |
| 工具 `tools\analysis\ruler_mutation_v2.cjs` | 13,230 | 308 | 0 | 308 | `870A672C98AE023C0D09701792DCAF55C353EBF7386D572191167C1672E3BE92` |
| 工具 `tools\analysis\mutation_sweep_summary.cjs` | 2,202 | 54 | 0 | 54 | `7E3CF8374D40BAF9F1892188E7D77A11C7C55D3E2A0B9241A8E8441B8363B56B` |
| 工具 `tools\analysis\warn_buckets.cjs` | 2,945 | 62 | 0 | 62 | `1A51E2F50DADF66692DBAF31E0CF3602AE815C891AC388449BD3DCF70EF85548` |
| 工具 `tools\analysis\known_escape_check.cjs` | 2,687 | 58 | 0 | 58 | `BAE1AD6AB094F1FF47BFF1ACDF2D6837167C8998975C36DA5D15503483D51C06` |
| 登记 `docs\gaps.md`（含 B12） | 101,748 | 251 | 251 | 251 | `4D959E731EA8C75CC518DE8CCD87316D109A18CFADB6D88B9A4BBAEC7E46C438` |

> 判定表文件名自带记录数（36 / 214 / 153），避免"表名冒充全量"的历史坑；`raw\probe-manifest-17records.tsv` 是 17 条采集记录的 manifest（原 15 条 manifest 未动，新增 P8/P9 两组共 4 个 bin+json ⇒ 17 条）。

---

## §9 事实 / 推断 / 不可判 / 结论

**事实（有字节）**
1. 合法 realization（相似变换 / 状态重排）矩阵逐元素差 0.5～120，6 点 H 差 ≤1.97e-13；TL 与 MATLAB 两侧各自成立 ⇒ 候选 zp2ss 判据对非唯一性判 **PASS**。
2. 6 类注入 × 4 用例 × 7 档 = **168 档**，24 组判定**单调无反转**；可判最小量级 δ\* ∈ {1e-9（3 组）, 1e-8（13 组）, 1e-7（8 组）}，**最钝 1e-7** ⇒ 对 ≥1e-7 的相对偏差一律 FAIL。
3. B 族真缺陷 17 档全 FAIL；`lsqlin x1+x2=3.5001`（偏离 1e-4）按 OR 语义 PASS（resnorm rel 3.4e-9）；非唯一性 5 类全 PASS。
4. **KNOWN 40 条全部命中 K21**；**KNOWN-CASE 4 条 = 白名单 4 条**；**10 条 FAIL 与白名单交集 0**。
5. **WARN 153 = 95 + 32 + 23 + 3**，数值差型 **0**（更正分诊报告 §3 的"130 条数值差型"）。
6. `docs\gaps.md` 已在字节 4,758 处插入 B12（949 B），删除后逐字节复原改前 sha。
7. 我自己的**第 1 版尺子**用 AND 语义（比 runner :773 的 OR 更严），已作废并重跑（§0.2）。

**推断（未直接实测）**
- 尺子对"实现级错误"（量级通常 ≥1e-3）有 ≥4 个量级余量——依据是 δ\* ≤ 1e-7 与错误量级的常识对比，**不是**实测某具体实现错误样本。

**不可判**
- KNOWN 入口的错误文本匹配面是否会误吸真缺陷：需构造"TL 抛 K21 同形文本但算错"的用例，属改用例，本单不做。
- 分离用例（G2/G5）的 `b` 是否算对：MLE 不存在，`b` 无真值可判，只能由 `dev` 间接约束。

**结论：GO-WITH-RISK**
候选判据（zp2ss 6 点传递函数 / glmfit eta+dev / lsqlin resnorm / fmincon fval）**双向都验过**：对非唯一性 PASS、对真偏差 FAIL，抓得住 ≥1e-7 的相对偏差，分桶侧 known 通道不可吸收任意错误。"改判据能让 FAIL 10→0"这一结论**不再只是我的自证**。
风险：①仍是**门禁口径变更**，必须用户裁决（本单未落任何改动）；②分离用例对 `b` 无牙、KNOWN-CASE 白名单 4 条可掩蔽缺陷（既有设计）；③WARN 里 95 条 TL 越界校验缺口量级不小，属 L7 面，需另立单裁决。

---

## §10 追加（2026-12-09 01:25）：风险按「卷」判 + 重采等价性 + gaps 现状

### §10.1 Leader 更正了风险口径，本报告据此重新定性

01:20 我先收到的规则是"23:53–01:19 时间窗内落盘的产物一律作废重跑"，01:23 Leader 更正为：**风险按卷判，不按时间窗判** —— C: 才是 0 字节的那个，F: 全程 558 GB 空闲；落在 `F:\软件开发\TensorLab\…` 下的文件（报告、探针输出、脚本产物）**没有截断风险，不必作废**；真正可疑的只有"经过 C: 落盘"的东西（`%TEMP%` 中间件、`.jiuwenswarm` 会话/DB、"先写 C: temp 再复制进项目"的两步操作）。

本单**全部产物写在 F:** ⇒ 按新口径无需作废。我在收到更正前已经做的一次重采/重算因此变成了一次**额外的截断反证**，结果如下（这一节因此不是"改正错误"，而是"补一份独立证据"）。

### §10.2 重采/重算等价性（对"磁盘满导致静默截断"的直接反证）

| 产物 | 窗口内采集（23:53–23:57，F:） | 恢复后重采（01:22，F:） | 结论 |
|---|---|---|---|
| `raw\P9_ZP2SSA.TL.out.bin` vs `raw\P9B_ZP2SSA.TL.out.bin` | 2,560 B / `B169648A2E4A3B0A12F25BDA26832E39C0FF9CF095EF04B0B174EC1C08EB2555` | 2,560 B / 同 sha | **逐字节相同** |
| `raw\P9_ZP2SSA.ML.out.bin` vs `raw\P9B_ZP2SSA.ML.out.bin` | 2,868 B / `9C7EE3890229363D42A2A230CCDAA67E7999AE4610E5680370553ABF781FFAFB` | 2,868 B / 同 sha | **逐字节相同** |
| `raw\ruler-mutation-A-sweep-214records.tsv` | 21,720 B / `F5D976FC944DAF8D3FEFCEB010CCEAEFAE9B4F89AD50721C2278298A98D2276C` | 重算后同 bytes 同 sha | **逐字节相同** |
| `raw\ruler-mutation-verdicts.tsv` | 4,338 B / `D49BCED1AAAA0D3C337CBE3D2910E8DABDD83830343B92F201784569A9B8826A` | 重算后同 bytes 同 sha | **逐字节相同** |

处置说明（保持可追溯、不隐藏）：
- 重采使用新 id `P9B_ZP2SSA`（`capture_bytes.cjs` 拒绝同名覆盖），`raw\P9B_ZP2SSA.{TL,ML}.{out,err}.bin/.json` 现存在，与 `P9_ZP2SSA.*` **两套并存但内容相同**；报告正文引用的是 `P9_ZP2SSA.*`（首次采集），二者等价。
- 重算前我曾把两张判定表移到 `raw\invalid-diskfull-window\*.INVALID-diskfull-window.tsv`，重算后新表与箱内两份**逐字节相同**（sha 见上表）。因此 §8 表中的三元组**继续有效**，无需改写；箱内两份仅作"改名留痕"的副本，不改变任何结论。
- 结论：**本单没有任何格子需要标 INCONCLUSIVE**——不是因为"时间窗内也可能没事"，而是因为产物在 F:（按卷判无风险）**且**重采重算逐字节相同（独立反证未截断）。

**这条反证的成立前提（不许当万能句用）**：两次采集必须走**同一条代码路径、同一份输入、同一颗 exe**。本次核对的前提是：

- 两侧（TL / MATLAB）用**同一个探针脚本** `probes\p9_zp2ss_familyA.m`（5,978 B / `B4DA2182ABD27840A58B3E46B91C00B75BF0404151186142EC39BBA69E9570E9`，两次采集之间未修改）；
- TL 侧用**同一颗冻结 exe** `C6BAF980…`（两次采集之间未替换），MATLAB 侧同为 R2026a `26.1.0.3203278`；
- 采集器 `tools\analysis\capture_bytes.cjs` 两次之间未改动；
- 两次之间唯一的差异是 `--id`（`P9_ZP2SSA` → `P9B_ZP2SSA`，因工具拒同名覆盖）与落盘时间。

若上述任一前提在未来被破坏（换脚本 / 换 exe / 改采集器），"逐字节相同"就**不再**构成"未被截断"的证据——它只说明两次都得到同一个结果，而同一份错误的输入可以稳定地错两次。

### §10.3 `docs\gaps.md` 现状更正（我写入之后被他人继续修改）

| 时点 | bytes | sha256 |
|---|---:|---|
| 我插入 B12 后（23:53） | 101,748 | `4D959E731EA8C75CC518DE8CCD87316D109A18CFADB6D88B9A4BBAEC7E46C438` |
| **当前（2026-12-09 01:16:38 之后）** | **107,396** | `00F29ADCB7ABD6D7AA1A504233BCB74C8F233696D0DFB9E5B47B1B1D671EA7FE` |

核查结果（可核事实，不含推测）：**我插入的 B12 行仍在第 31 行**，B 表共 12 行；第 59 行另有 `### B12 附：zp2ss 典型形基底差异（编号 K-ZP2SS-BASIS）` 一节。101,748 → 107,396 的增量发生在 23:53 之后；同一共享文档由多名 owner 追加属设计使然。本报告只声明**哪一行是我写的、什么时候写的**（B12，第 31 行，23:53，插入三件套见 §6），不对他人段落的作者与动机作任何判断。
因此 §6 表里"改后 101,748 B"应理解为**我这次写操作结束时的快照**，不是当前值；当前值以上表为准。我的插入三件套（插入偏移 4,758 / 插入段 sha `4D096552…02BA590` / 删段复原 `40F41ED1…C544B297`）不变。

### §10.4 本轮操作留下的临时物

`raw\invalid-diskfull-window\` 目录下两份 `*.INVALID-diskfull-window.tsv`（与现役表逐字节相同）——保留以便复核"我曾按时间窗口径作废并重算"这一过程；如需清理请指示，我不自行删除。

---

## §11 给用户裁决用的显要条目（含本单自己找出的两项薄弱点）

> 按 Leader 2026-12-09 01:27 要求：**候选判据的薄弱点不得只留在附录里**。判据改不改由用户裁决，本单只负责把下面两条原样摆到台面上。

**薄弱点 A（lsqlin 分辨率）**：`resnorm` 判据在 tol=1e-8 下，对"解离开最优解集 `x1+x2=3.5`、但只偏 1e-4"的情形**放行**——实测 `x1+x2=3.5001` 时 resnorm 仅从 17.5 升到 17.50000006（abs 6.0e-8、rel 3.4e-9，按 `abs≤tol 或 rel≤tol` 通过）；要到 `x1+x2=3.501`（偏 1e-3）才判 FAIL（rel 3.4e-7）。
**含义**：若接受该判据，等于接受"最优解集附近 1e-4 量级的漂移不算错"。这属判据取舍，须用户决定是否收紧（收紧＝改 tol 或口径，本单不做）。

**薄弱点 B（分离用例对 `b` 无牙）**：`glmfit` 完全分离用例（G2/G5）因 MLE 不存在、`b` 无可判真值，判据**只比 `dev`**。实测两份 `b` 相差 1.838e-1 / 1.061e-1（相对 18% / 11%）仍判 PASS。
**含义**：若某实现把分离用例的 `b` 算错而 `dev` 恰好接近 0，判据不会察觉。这是定义域限制而非实现取舍，但用户须知悉"这两格 PASS ≠ `b` 正确"。

**本单未覆盖的第三处**：`kernelLimit()` 用错误文本匹配决定 KNOWN，本轮**未做**"抛 K21 同形文本但算错"的对抗实验（需改用例，越权）。

**留存物**：`raw\invalid-diskfull-window\` 内两份 `*.INVALID-diskfull-window.tsv` 与现役表逐字节相同，按 Leader 01:27 要求**保留为物证、不清**；该目录另有 `README.md` 说明留存理由与复核命令。

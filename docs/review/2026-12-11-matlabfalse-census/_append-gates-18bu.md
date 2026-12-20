
### 18 补（2026-12-11T05:0x，可判句 + 边界 + 一处数字订正）

**可判句（照此读，不再描述式表述）**：

1. `tests\toolbox_compare.mjs:718` 的 `c.kind === "abnormal"` 分支**早于** `:765` 的 `c.compare` 循环 ⇒ **abnormal 永不进入数值比对**（不是"通常不比"，是"到不了"）。
2. `:718` 命中后只判「**是否报错**」：`tl.ok ⇒ WARN`（`:720`）、`!tl.ok ⇒ verdict` 保持 `:687` 的 `"PASS"`（`:723` 只写 detail）⇒ **不校 error id**；因此 **877 例有 MATLAB 对照的 abnormal 只提供「报没报错」一个自由度**。
3. **边界（必 PASS 的具体样本）**：`imnoise(A,'poisson',1)` 在 R2026a 报 `images:imnoise:tooManyPoissonInputs`，TL 现报 `images:imnoise:unknownNoiseType` ⇒ **两者 identifier 不同，本门禁下该格仍必 PASS**。谁想说「该格已对齐」，必须出示 id 级证据，不能用本门禁的 PASS。

**数字订正（本节正文「`matlab:false` 显式 52 + graphics 强制降级 56」按 R8 保留原句，以本行为准）**：
SKIP 108 的正确两栏是 **有意豁免 68 + 工具能力不足被迫降级 40**（逐函数派生，见 `docs\review\2026-12-11-matlabfalse-census\census3.out.txt`）。原「52」的错因：用 `94 − 42` 计算，把 abnormal 侧的 26 误按 42 扣除；`94 = 68（E1）+ 26（A1）`、`56 = 40（E2）+ 16（A2）`。

**补两个口径数**：`执行数 = 3,248 − 108 = 3,140`（abnormal 计入执行、不计入数值断言）；故三记完整形为 **登记 3,248 / 执行 3,140 / 带数值断言 2,221**。

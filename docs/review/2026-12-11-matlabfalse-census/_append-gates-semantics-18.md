## 18 abnormal 桶：只判「报没报错」，既不校错误 id、也不比数值（2026-12-11T05:0x platform-eng，机制缺口）

- **定性**：本节记的是**门禁机制缺口**，**不是**某个成员的实现差距。凡「某函数 abnormal 格 PASS」的表述，都不构成「错误行为已对齐」的证据。
- **代码事实**（现读 `tests\toolbox_compare.mjs`）：判定链顺序为 `:692 knownInvalid` → `:697 TIMEOUT` → `:701 CRASH` → `:707 !tl` → `:714 内核限制` → **`:718 kind === "abnormal"`** → `:741/:745 !tl.ok` → `:753 noMatlab || !c.matlab` → `:759/:762 MATLAB 侧` → **`:765-796` 才读 `c.compare`**。
  - 缺口一「**不校错误 id**」：`:718` 命中后，`tl.ok` ⇒ `WARN`（`:720`）；`!tl.ok` ⇒ **只写 detail（`:723`），`verdict` 保持 `:687` 的默认 `"PASS"`**。⇒ **TensorLab 报什么 identifier 都算「按预期报错」**。
  - 缺口二「**不比数值**」：`:718` 在 `:765` **之前** ⇒ **abnormal 永远到不了数值比对**。`c.matlab` 为真时对照只用于把「TL 没报错」抬成 `WARN`，数值一分不比。
  - `:724` 的追加 `WARN` 需 `c.matlab && ml && ml.ok`；`matlab:false` 的条目**永不命中**该行。
- **实例（2026-12-11，`imnoise`）**：R2026a 真 identifier `images:imnoise:tooManyPoissonInputs`（toolbox-lead 实测，`J=imnoise(A,'poisson',1)`）在本门禁里**无断言载体**；TL 现报 `images:imnoise:unknownNoiseType` 也照样 PASS。⇒ 接线时要照抄 R2026a 的 identifier，但**门禁不会替你守这一条**。
- **分母要三记（与本节同因）**：`3,248` 是「**格表登记数**」，不是判别力。按 `:718`/`:753`/`:765` 逐例归类（2026-12-11 全量派生，四桶和 = 3,248，EXPECT/ACTUAL 双记相等）：
  - **带数值断言 2,221（68.38%）**：`normal/boundary` ∧ `matlab:true` ∧ 非 graphics ∧ `compare` 非空 ⇒ 只有这一档会走到 `:765`。
  - 执行但 `compare` 为空：**0**。
  - **SKIP 108**：`normal/boundary` × (`matlab:false` 显式 52 + graphics 强制降级 56)。
  - **abnormal 919，永不比对**：其中 **877 例有 MATLAB 对照也不比数值**，42 例无对照（`:724` 不命中）。
  - ⇒ 今后凡报分母，写明**登记数 / 执行数 / 带数值断言数**三档；只报 3,248 会把 919 + 108 例当成绩效。
- **推论（写用例时必守）**：想让「某越界输入必须报某个 identifier」成为门禁能力，**格表表达不了**，必须新增机制（expected-error-id 断言或独立分桶）；在此之前，任何「abnormal PASS」只能读作「报了错」，**不得读作「报对了」**。
- **本节不改任何 stage 判据、不改 runner 代码**，只固定读法与分母口径。



## 11. 收口追加（2026-12-11T05:2x–05:3x platform-eng；按 team-leader 05:17、05:30 两封指令）

### 11.1 【自曝】曾把「唯一留档」放在 `%TEMP%`

- **事实**：`lang.json.orig` / `parity_case_dedup.cjs.orig` 这两份是 `lang.json`、`parity_case_dedup.cjs`（均为**未跟踪件**、无 blob 权威基）PRE 状态的**唯一留档**，此前存放在 `%TEMP%\tensorlab-pre-20261211\`。**未跟踪件没有 git 基，`%TEMP%` 一清就再无第三方可核来源** —— 这是本批最危险的一处存放位置，违反「证据不得放 `%TEMP%`」。
- **触发**：team-leader 2026-12-11 05:17 提出「我正要按目录年龄清 `%TEMP%`」；若再晚一步清理，本节 §9 的 PRE 权威性就只剩我这边的转述。
- **已修**：搬到仓内 `docs\review\2026-12-11-ruler-tracking-audit\ruler-backup\provenance\`，**保留 mtime**，搬后逐件核 sha 相等**之后**才删除 `%TEMP%` 原件。三元组见 11.2。
- **纪律**：证据件一落地就必须在**仓内**；`%TEMP%` 只允许放可重取的中间文件。凡「未跟踪件 PRE」这种不可再生证据，**不得**只存一份在 `%TEMP%`。

### 11.2 搬移三元组（现采，脚本 `move_provenance.ps1`）

| 件 | bytes | sha256 | mtime（UTC 保留） | `%TEMP%` 原件 |
|---|---|---|---|---|
| `lang.json.orig` | 6,314 | `E7CD03D5…302CCEFE` | `2026-11-22T08:16:56.5298564Z` | 已删（先核 sha 相等） |
| `parity_case_dedup.cjs.orig` | 2,464 | `BC50D240…1C110A6B` | `2026-12-08T11:44:30.4480957Z` | 已删（先核 sha 相等） |

搬后 `%TEMP%\tensorlab-pre-20261211\` **仍在但 0 文件**（`TEMP_FILES_LEFT=0`），`ALL_EQUAL=True`。两件与 §3 报的 PRE 逐位相同 ⇒ 内容未变，只挪了位置。

**顺带实测（team-leader 05:17 给出，本文记录）**：`%TEMP%` 现 **113,835 个文件 / 19,281,222,396 B（≈17.96 GiB）**，比此前口径 6.07 GB 大两倍 ⇒ 清理范围须重新核，不能沿用旧数。

### 11.3 `docs\gaps.md` K80：三段压成一张沿革表

- **指令**：team-leader 2026-12-11 05:17「把 §K80 的三块（原句 / 订正 / 再订正）压成一张沿革表，三列＝版本、值、缺陷，再在末尾给一次现采。**别继续往同一段追加**」。
- **做法**：`gaps.md` 原 **L899–931（含第 932 空行）** 共 **34 行** → 替换为 **35 行**（标题 + 沿革表 5 行 + 机制链 4 环 + 现行结论 3 句 + 复现/处置/纪律/未覆盖）。`DELTA_BYTES=-688`。
- **原文保全（非删除）**：旧 34 行逐字抽到 `ruler-backup\provenance\gaps-K80-three-blocks-PRE.md`（**7,517 B / LF 42 / CR 42 / BARE_LF 0 / 无 BOM / `109C3275…0C2CE995`**）；改写前整件快照 `provenance\gaps.md.K80PRE`（**245,769 B / LF 1,092 / `48E2A91F…595B0781`**，与改写前 PRE 逐位相同）。
- **可逆性证明**：脚本在写盘**之前**先验证 `prefix + 旧34行 + suffix` 重建后与 PRE **逐字节相等**（`REVERSE_EXACT=True`，长度 245,769，首差字节不存在），验证通过才写。⇒ 该压缩**双向可逆**，不是覆盖式删除。
- **沿革表新增一行「机制」**（原三块里没有，来自 toolbox-lead 05:21/05:30）：见 11.4。
- **现采（`docs\gaps.md`，此后一次）**：**245,865 B / LF 1,094 / CR 1,094 / BARE_LF 0 / LONE_CR 0 / 无 BOM / `AF3C3ABA…D218751B`**。（按 R9，此数**只写在本文件**，不写回 `gaps.md` 自身。）

### 11.4 int16+poisson 机制：四环（platform-eng 现采 R2026a 源码复核）

| 环 | 源码位置（R2026a 安装目录，只读） | 事实 |
|---|---|---|
| 1 | `toolbox\matlab\images\im2double.m:65` | `d = (double(img) + 32768) / 65535` ⇒ **λ 就是这个数** |
| 2 | `toolbox\images\images\imnoise.m:29/:31-33/:67-69` | `classIn=class(a)` 在 `:29`；`:32` 已把 a 转 double；`:67` 的 `isa(a,'int16')` 守卫因此**恒假 = 死代码** |
| 3 | `+images\+internal\algimnoise.m:31` `switch classIn` | 只有 `uint8/uint16/single/double` 四支，**无 int16 支** ⇒ 不做 `round(a*65535)` 重标定，`[0,1]` 的 a 直接当 λ 进 Poisson 采样（`:49-70`；`a<50` 恒真 ⇒ 走 `:51-60` 拒绝法） |
| 4 | 同文件 `:86-96` 截断 + `:102-103` `changeClass('int16',b)` → `im2int16` | 截断 `switch classIn` 同样**无 int16 支**；末步 `grayto16`+`uint16toint16` ⇒ `K=0 → -32768`、`K≥1 → 65535(饱和) → 32767` |

**交叉验算**：x=1000 ⇒ `λ=33768/65535=0.51535` ⇒ `1−e^(−λ)=0.4025`；记录 `k/N=1612/4096=0.39355`，差 0.009 ≈ 1.2σ（N=4096 时 p 的 sd≈0.0077）⇒ 机制与观测**相容**。⇒ K80 原「成因未定 / 两种候选模型都复现不出」一句**作废**，改为「机制四环，可复核」。
**边界（不得当已证）**：platform-eng **只核了源码链与一行算术，未复跑 toybox 的 t6**（44 个 (格,seed) `mismatch=0` 按其文件与七元引用）；`single`（×1e6）与 `uint8`（×255）两档未测。

### 11.5 「位级跟」不可达（新依赖声明）

- `toolbox\image\imnoise.m` 现采 **5,627 B / `0BF2557D…BCE36FE`**；`.tmp\wiring2\step0_rand_compare.txt` 现采 **2,018 B / `0118C55E…BF85A561`** ⇒ TL 与 R2026a 的 `rand` **不同流**。
- ⇒ 依赖：**`imnoise` int16 位级跟 ⟸ `rand` 同流**（新单 `TL-L2-RAND-TWISTER-PARITY`）。**不得**把 int16 支实现成「正确 poisson」或「同分布近似」后声称已对齐；`toolbox\image\imnoise.m` **零改动**，已写入 `gaps.md` K80。
- 文本备件：`docs\review\2026-12-11-imnoise-int16-poisson-truth\WIRING2-CLOSE-R1.md` §2（现采 **3,289 B / `8BE0C923…AB5E30`**）。

### 11.6 `META-RULES.md` 新增 R20 / R21（本批唯一写者 = platform-eng）

- **R20**：写「某记录数值不自洽」前**必须先读产生该数值的脚本**（输入形状 / 种子 / 同流前置三件，缺一只能写「记录缺字段」）。
- **R21**：随机量「可复现」= **形状 + 种子 + 同流内前置调用位置**，三者缺一不可（`rng` 是**流**不是函数）。
- 两条均含「原句（team-leader 05:17 逐字）+ 触发实例（K80 ② / t4）+ 反例」。
- 现采：**69,738 B / LF 620 / CR 620 / BARE_LF 0 / 无 BOM / `A34237B8…043BDF96`**；PRE `3F0F0D3F…9AE056AD`（65,572 B）。追加后**前 65,572 字节与 PRE 逐字节相等**（独立复核 `FIRST_DIFF=-1`）。

### 11.7 本轮三处口径订正（均为我方记账错误或表述不严）

1. **`j7` stderr 引用不全**：现采整行为 `Error: Syntax error at position 29: expected ')' after indices (found: 'i') (expected: ))` —— 含 `found:` 冒号与尾部 `(expected: ))`；转述版（`found 'i'`）不得作 R8-a 定位串。
2. **「r10 == r11 逐字节相同」只对 `.out.bin` 成立**：`.err.bin` 因 `[VM n ms]` 计时行**必然不同**（`j4_r10.err=EC7825CE…` vs `j4_r11.err=FEBBFF16…`；`j7_r10.err=59018F83…` vs `j7_r11.err=3FB8DC6C…`）。记账句固定为「out 逐字节相同；err 仅计时行不同」，否则会被误读成 r11 回归。
3. **【自曝】脚本断言失效**：`append_meta_r20_r21.ps1` 第一版把 `EQUALS_PRE` 写成 `$same = ($trim.Length - $pre.Length)`（**减号**而非 `-eq`）⇒ `$same=0` ⇒ `if ($same)` 跳过比较 ⇒ 打印 `EQUALS_PRE=0`，是一次**空断言**（与 R17「左侧数字必须由脚本派生」同族：断言必须真的比过）。已改用独立的 `Same()` 函数逐字节比较，并用**独立重算**复核（前 65,572 B 与快照 sha 相同、`FIRST_DIFF=-1`）确认追加等价于纯追加。

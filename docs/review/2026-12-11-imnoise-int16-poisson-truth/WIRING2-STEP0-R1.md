# WIRING-2 Step 0 结果：位级前核 **不成立** ⇒ 位级跟不可达，停手

- 时刻：2026-12-11T05:23–05:25（本地）
- 任务：`TL-L7-IMNOISE-POISSON-WIRING-2`（用户 04:36 已裁「int16 poisson 跟 R2026a 的静默错值」= 位级跟）
- Step 0 规则（卡原文）：「不一致 ⇒ 位级跟不可达，**立即停手报 Leader**，不得自行改成『正确 poisson』或『同分布近似』」
- **本轮未改 `toolbox\image\imnoise.m`**；改前快照见 §3。

## §1 Step 0.1 —— TL `rand` 流 vs R2026a `rand` 流（实测）

证据文件：`.tmp\wiring2\step0_rand_compare.txt`（2,018 B / `0118C55E…5A561`），探针 `.tmp\wiring2\t_step0.m`、`t_step0b.m`。

| 场景 | TL | MATLAB R2026a | 相等 |
|---|---|---|---|
| seed 20261211 `rand(1,5)` | `0.038170047365107429 0.086462745133986441 0.91745329798613218 0.57210513918564743 0.1350218004613668` | `0.57348462456004323 0.80508175086740019 0.1846527170976392 0.67936774971772407 0.92709875316103452` | **0/5** |
| seed 20261211 **显式** `rng(…,'twister')` | 同上（与默认一致） | 同上 | **0/5** |
| seed 42 显式 `rng(42,'twister')` `rand(1,3)` | `0.6800231656097514 0.3965841262523313 0.18945432216539715` | `0.37454011884736249 0.95071430640991617 0.73199394181140509` | **0/3** |

结论：TL 的 `rng/rand` 存在且可跑，**默认**与**显式 twister** 两条路径都与 R2026a 的 twister **不同流**（不是默认 generator 选错的问题，是 twister 实现/播种不同）。⇒「同 seed 逐元素一致」不可达。

## §2 Step 0.2 —— `poissrnd` 依赖（实际调用，非 `which`）

TL：`rng(20261211); y=poissrnd(100)` ⇒ `STEP0 POISSRND ok val=95 cls=double`。`poissrnd` 可用、能出产物（数值 95 是随机抽样值，此处只证「可调用、返回 double」）。

## §3 结论与未改证据

- int16 poisson 的逐元素轨道 = 对 rand 流做 Knuth 采样结果；TL 与 R2026a 的 rand 流不同 ⇒ **无法在 TL 复算 R2026a 的逐元素输出**。「位级跟」前提不成立。
- 按 Step 0 规则：**停手**，不实现、不改 `imnoise.m`，不改成「正确 poisson」/「同分布近似」。
- **`toolbox\image\imnoise.m` 改前（=改后，本轮零改动）**：`bytes=5627` / `sha=0BF2557D0960B1D4E279A2EC780B188398BB5C57B8DB3248B13DAECC4BCE36FE` / `LF=143` / `CR=0` / `BARE_LF=143` / `mtime=2026-12-10T20:40:26.8728616+08:00`。

## §4 两处小账（Team-Leader 05:23 第四项）

1. **两份 SEVEN-ELEMENTS 的权威范围**：二者 **scope 不相交、非替代关系**，均当前有效，不设 `SUPERSEDED`：
   - `SEVEN-ELEMENTS.txt`：step-1 产物（`INT16-POISSON-TRUTH-R1.md` + `t1..t4` + 其 stdout）。
   - `SEVEN-ELEMENTS-MECHANISM.txt`：step-2 产物（`MECHANISM-PREREGISTRATION-R1.md`、`predict_int16_poisson.m`、`t5/t6` + `INT16-POISSON-MECHANISM-R1.md`）。
   - 若要单一指针，请按 **scope** 引用，不要互相 `SUPERSEDED`（否则会把另一 scope 的七元一并作废）。
2. **§6「`:7` uint16 走 `randn` 耗 4096 次」来源**：**源码得来，非反推**。依据 `algimnoise.m:67-70`：`idx1=find(a>=50); b(idx1)=round(a(idx1)+sqrt(a(idx1)).*randn(size(idx1)))`。uint16(32768)：`im2double`→[0,1]，classIn uint16 → `a=round(a*65535)≈32768≥50` ⇒ 命中该支，一次 `randn(size(idx1))` 生成 4096 个正态数（推进同一条 twister 流）。

## §5 订正留痕（Team-Leader 05:23 第二项，要求不抹除错要求）

- **原要求（Team-Leader 2026-12-11 05:19）**：step-2 候选模型「必须先解释阈值结构」。
- **实测（2026-12-11 05:22 t6）**：不存在阈值；只有 `λ=(x+32768)/65535` 的 `Bernoulli(1−e^{−λ})`。
- **撤回（Team-Leader 2026-12-11 05:23）**：该硬要求撤回，并以本条留痕。**不因最终结论对就把错要求抹掉。**

## §6 七元（本轮 Step 0 证据件）

- `.tmp\wiring2\t_step0.m`：694 B / `872F0F8F43959BDEBDCB2FE28BC84C2336F03209274B7EFBD0976A41C4D5B387` / LF 24 / CR 0 / BARE_LF 24 / mtime 05:23:26.8673010
- `.tmp\wiring2\t_step0b.m`：705 B / `1F28C88BF08710302D5FC23F5DA5ED3AF0BA53051AACEE2C8C082B2796404484` / LF 23 / CR 0 / BARE_LF 23 / mtime 05:23:59.8923437
- `.tmp\wiring2\step0_rand_compare.txt`：2,018 B / `0118C55ECF1F5523B5B6BB09437E196B2D4406667799D0D5AD1BB8B1BF85A561` / LF 29 / CR 0 / BARE_LF 29 / mtime 05:24:27.4710625
- `toolbox\image\imnoise.m`（改前=改后）：5,627 B / `0BF2557D…BCE36FE` / LF 143 / CR 0 / mtime 2026-12-10T20:40:26.8728616

## §7 SEVEN 双档判据（写死；Team-Leader 2026-12-11 05:25 采纳并纠正其先前要求）

- **判据：是否互标 `SUPERSEDED` 由 scope 是否相交决定**：
  - scope **相交**（同一批产物被新表覆盖）⇒ 旧的标 `SUPERSEDED-BY: <新表>`；
  - scope **不相交**（各覆盖不同产物集）⇒ **各留、均当前有效，禁止互标 SUPERSEDED**（互标会把另一 scope 的七元一并误废）。
- 本目录现状：`SEVEN-ELEMENTS.txt`（step-1：TRUTH-R1 / t1-t4）与 `SEVEN-ELEMENTS-MECHANISM.txt`（step-2：mechanism / t5-t6）**scope 不相交 ⇒ 均有效、不互标**。
- 本条来源：Team-Leader 先前要求「旧的一份标 SUPERSEDED」，05:25 明确采纳我的异议并纠正该要求（对不相交 scope 不成立）。

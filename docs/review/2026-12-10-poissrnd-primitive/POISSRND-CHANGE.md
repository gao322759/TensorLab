# `poissrnd` 新增实现（`TL-L7-POISSRND-PRIMITIVE`）——改动与验收

执行者：toolbox-lead｜落地时刻：2026-12-10 23:19:48（读数 23:35 前）
授权链：Leader 2026-12-10 20:07 裁定②（先交真值再写码）→ 23:05（只读取真值批准）→ 23:10 四条裁决 → **23:11 裁决落点**：`toolbox\stats_extra\poissrnd.m`（Leader 自认 20:07「落 `toolbox\stats\`」的判断只用「目录存在」一条，撞 K13/K14，改判 A）。
先决件：`POISSRND-TRUTH.md`（真值，§6/§7/§8 为 23:10 四条裁决的取证补录）、`POISSRND-SCAN.md`（阈值扫描与 1/√λ 校正前/后对照）。
被测 TL 全程冻结：`target\artifacts\tensorlab-filename-v2-BB986306-20261209-084436.exe` = 180,847,104 B / `BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE`。

---

## §1 交付物

| 项 | 内容 |
|---|---|
| 新增文件 | `toolbox\stats_extra\poissrnd.m` |
| 三元组 | **6,687 B / LF 172 / CR 0 / `7B6CB6D7C6A374302F0700F76D0931A159E6907BF5AD76F64A8C7E565F5E7A0A` / mtime `2026-12-10T23:19:48.304`** |
| 落点理由 | `toolbox\stats_extra\` 原 **m_count = 0**（空目录），同族先例 `stats_pdf\`=2（`chi2pdf`/`fcdf`）、`optim_extra\`=1（`optimget`）；`toolbox\stats\` 已有 **9 个**语义函数（`chi2inv` 594 / `iqr` 209 / `moment` 258 / `normfit` 961 / `pca` 1651 / `range` 183 / `ttest` 1045 / `vartest` 1164 / `zscore` 571 B），塞新复杂函数即撞 K13/K14 |
| 算法 | λ < **1000**：**精确逆变换**（CDF 在 log 空间累加，`log k!` 用求和，避免 λ→1000 时 `exp(-λ)` 下溢；`Y = #(k: CDF(k) < U)`）；λ ≥ **1000**：正态近似 `round(λ + √λ·randn)` |
| 开关理由 | 见 `POISSRND-SCAN.md` §2：纯正态近似在 λ=100 的 skew 偏差 5.12σ、λ=300 3.41σ、λ=1000 2.30σ ⇒ **最小可用 1000**，无经验常数 |
| 语义面 | 见 §3 表（13 格逐格与 R2026a 对照，12 格一致，1 格 identifier 差异见 §4 风险 1） |
| 未动的 | `toolbox\image\imnoise.m`（整树判等 `CHANGED=0` 自证）、`tests\toolbox_compare.mjs`、`tests\toolbox_cases\image.json`、`tests\*` 与全部 tol、判据、用例 |

**关于 `varargin`**：本文件**零 `nargin`**。`:1` 的第三参尾是**真正的变长尺寸尾**（不给尺寸 / 给一个尺寸向量 / 给 m,n,… 个标量维度），`arguments` 的单一定长签名表达不了「尺寸向量或维度列表」这一形态，故走 `varargin`；它**没有**被用来声明任何定长可选参数（`λ` 的形状判断全在正文）。这条与 K1 不冲突：K1 禁的是「用 nargin/varargin 代替 `arguments` 声明可选参数」，本文件的可选参数只有尺寸尾一种形态且是变长的。

## §2 整树判等（本单「只增不改」的机械自证）

尺子：`docs\review\2026-12-10-l2-sind-cosd-degree\scripts\m_tree_diff.ps1` 的同构变体 `docs\review\2026-12-10-poissrnd-primitive\scripts\m_tree_diff_expect.ps1`（3458 B，多一个 `-ExpectAdded`：新增文件在本单是**合法结果**，原尺子把任何 ADDED 判 NOT_OK；原尺子文件零改动）。
manifest 生成：`docs\review\2026-12-10-imnoise-distribution-family\scripts\m_tree_manifest.ps1`（未改）。

链式口径：**before = 上一单（localvar）改后** `.tmp\d3_dist\M-LVPOST-EX.txt`（261,645 B / LF 1716 / CR 1716 / `25DCBFBE0409BCF63DE856EF10D1862ED2537925C64A32FF09412FC8159D8771`）。

现采 after：`.tmp\prnd\M-PRPOST.txt`（261,954 B / LF 1718 / CR 1718 / `75CD0768838D129332653415A4A34126A2A9766293EEE81C4ED2A95A03A04457`，`ALL_M=8680 / KEPT=1714 / SKIPPED=6966`）；把**他人**探针行剔除后的等价件 `.tmp\prnd\M-PRPOST-EX.txt`（261,782 B / LF 1717 / CR 1717 / `6BE9BC9AF4EFCF821473FE49CB6035333242E6B479BB0C4A374DADAEB38FD0AB`）。

原样判等（未剔除）：

```
CHANGED=0  ADDED=2  REMOVED=0
--- ADDED ---
  docs\review\2026-12-09-debug-leak-siblings\chk_shared_entry_probe.m  (749 B  sha=808EB626E5C4998AC29AE8CFD60440507E63070311ED1ECC26001A0E57F36202)
  toolbox\stats_extra\poissrnd.m  (6687 B  sha=7B6CB6D7C6A374302F0700F76D0931A159E6907BF5AD76F64A8C7E565F5E7A0A)
VERDICT=NOT_OK
```

剔除后（`-ExpectAdded toolbox\stats_extra\poissrnd.m`，无 `-ExpectChanged`）：

```
BEFORE_FILES=1712  AFTER_FILES=1713
CHANGED=0  ADDED=1  REMOVED=0
--- ADDED ---
  toolbox\stats_extra\poissrnd.m  (6687 B  sha=7B6CB6D7C6A374302F0700F76D0931A159E6907BF5AD76F64A8C7E565F5E7A0A)
EXPECT_CHANGED_MATCH=True (expected none, got none)
EXPECT_ADDED_MATCH=True (1 files)
VERDICT=OK
TAKEN_AT=2026-12-10 23:24:38.290
```

**读法（不许多走一步）**：`CHANGED=0` ⇒ 树里**没有任何既存 `.m` 被改**（含 `imnoise.m` 仍是 5,627 B / `0BF2557D…BCE36FE`）；`ADDED=1` 且 sha 逐位等于本单交付件 ⇒ 本单对 `.m` 树的全部影响就是新加这一个文件。**唯一例外件**是 runtime-lead 的探针 `chk_shared_entry_probe.m`（749 B / `808EB626…`），它在上一单就用同一 sha 出现过一次、与本次同类探针，剔除后判等成立——这一条**不是**我能担保的内容，只登记为「他人并发新增」。

## §3 证据：逐格形态对照（N = 1 单点观测，只证形态不证分布）

原始流：`.tmp\streams\tl_pr_cells2.stdout.txt` = `.tmp\streams\tl_pr_cells3.stdout.txt` = **4,222 B / 42 LF / sha `34442BA769DC0D7481B19EFD640964402130DC9AB5074DEF4B2E41FC84287686`**（两次独立进程**逐字节同 sha** ⇒ 同种子 `rng(20261210/11/12)` 下可复现）。

| # | 调用 | TL（实测） | R2026a（实测） | 一致 |
|---|---|---|---|---|
| a | `poissrnd(5)` | `NOERR` double `[1 1]` | `NOERR` double | ✅ |
| b | `poissrnd(5,2,3)` / `(5,[2 3])` | `[2 3]` / `[2 3]` | `[2 3]` / `[2 3]` | ✅ |
| c | `poissrnd(5,3)` | `[3 3]` | `[3 3]` | ✅ |
| d | `poissrnd(5,[2 3 2])` | `[2 3 2]` | `[2 3 2]` | ✅ |
| e | `poissrnd(5,-1,3)` | `[0 3]`（负维夹 0） | `[0 3]` | ✅ |
| f | `poissrnd([1 2;3 4])` | `[2 2]` 全整数，`allint=1` | `[2 2]` 全整数 | ✅ |
| g | `poissrnd([1 2;3 4],2,3)` | `ERR stats:poissrnd:InputSizeMismatch` | 同 id | ✅ |
| h | `poissrnd(-1)` | `NOERR` `isnan=1` `[1 1]` | `NOERR` `NaN`，`lastwarn` 空 | ✅ |
| i | `poissrnd(NaN)` | `NOERR` `isnan=1` | 同 | ✅ |
| j | `poissrnd(Inf)` | `NOERR` `isinf=1` | 同 | ✅ |
| k | `poissrnd(-1,2,3)` | `[2 3]` 全 `NaN` | `[2 3]` 全 `NaN` | ✅ |
| l | `poissrnd(0,2,3)` | `[2 3]` 全 0 | 全 0 | ✅ |
| m | `poissrnd(single(1))` | class **single** | class **single** | ✅ |
| n | `poissrnd(1,'like',single(1))` | `ERR MATLAB:NonScalarInput` | 同 id | ✅（id 按真值照抄） |
| o | `poissrnd(int8(1))` | `ERR poissrnd:UnsupportedLambdaClass` | `ERR MATLAB:rand:invalidPrototype` | ❌ 见 §4 风险 1 |

分布侧（同 N = 10,000、同三种子，样本 `100×100`）：`λ = 2.5 / 10 / 100` 走精确分支、`1e3 / 1e5 / 1e8 / 1e10 / 1e12` 走正态分支，**逐档 relstd / kurt 全部落在 ML 的 3 种子散度内或 2σ 内**（唯一「边界过」是 λ=1e2 的 kurt：0.0882 vs ML 极差 0.0790，但 < 2σ = 0.0980——两侧都是精确取样器，这是抽样噪声不是偏差）。全表见 `POISSRND-SCAN.md` §1。
开关下沿 λ=999（精确分支）三 seed：relstd 0.9958620 / 1.0089173 / 1.0046860，kurt 2.9447828 / 2.9528978 / 2.9623340（解析 3.001001，偏差 0.97σ），skew 0.0021480 / 0.0270701 / 0.0063720（解析 0.031638，偏差 0.81σ）⇒ 无系统性偏差。

## §4 风险与阻塞

1. **identifier 差距（已登记，未硬造近似）**：`poissrnd(int8(1))` 在 R2026a 是在内部 `rand` 处炸的 `MATLAB:rand:invalidPrototype`（内部泄漏，语义上不可忠实复制）。本实现用自有的 `poissrnd:UnsupportedLambdaClass` 明确拒绝整型 λ。**这是已知 identifier 差距**，按 Leader 23:10 裁决③的口径「TL 表达不了就登记，不许硬造近似」处理；我**没有**去伪造 `MATLAB:rand:invalidPrototype`（那个 id 在不走 rand 的实现里是谎）。
2. **精确分支代价**：λ 逼近开关（999）时 kmax = ⌈λ + 12√λ + 20⌉ = **1,399**，1e4 次抽样的整脚本墙钟 **9.5 s**（`tl_pr_boundary MS=9544`，含 3 seed）。即：λ∈[500,1000) 的批量调用是「正确但慢」。若 Leader 认为不可接受，`POISSRND-SCAN.md` §3 已备好「校正前/后」两套数，一行改成 `round(λ+√λ z+(z²−1)/6)` 并把开关降到 30 即可（λ=30 时 skew 偏差 1.00σ）；**本轮不擅自改**，因为那会拿「λ∈[30,1000) 的零误差」换一个 <1σ 的近似误差。
3. **λ 为混合数组时走逐元素循环**：全部元素 ≥ 1000 时走向量化 `round(λ+√λ·randn)`（快）；只要**有一个**元素 < 1000，就退化为逐元素（每个元素各自 1,399 次向量运算）——大图 + 小 λ 的混合数组会明显慢。本单只做 primitive，未做性能优化。
4. **未接线**：本单**不**把 `imnoise('poisson')` 接到本函数（那属上一单 `TL-L7-IMNOISE-DISTRIBUTION-FAMILY` 的语义面，且 `imnoise.m` 本轮整树判等 `CHANGED=0`）。是否另立一单把 poisson 噪声从「内联近似」切到 `poissrnd`，需 Leader 裁。
5. **int16 poisson** 仍按 Leader 裁决③**不做**，只并入 `docs\gaps.md` K80 预留位。
6. **`docs\gaps.md` K80 的措辞需更新**：K80 现在写的是「TL 无 `poissrnd`（差异确证）」，本单已实现该原语 ⇒ 那条缺口的事实基础变了。**我不擅自改**（编号与措辞归 Leader/platform，且 K81 待平台统一核号），请 Leader 定：改成「`imnoise` 的 poisson 通路未接线 / int16 未支持」，还是保留原句另加一行状态。
7. **未覆盖用例**：`tests\toolbox_cases\image.json` 里 imnoise 的 7 格用例不覆盖 `poissrnd`（本单未加用例，`image.json` 是尺子级文件、须用户批）；本函数的验证全部落在本文件与 `POISSRND-SCAN.md` 的实跑证据上。

## §5 结论

**GO-WITH-RISK** —— `toolbox\stats_extra\poissrnd.m`（6,687 B / `7B6CB6D7…5E7A0A`）已落地，λ<1000 精确、λ≥1000 正态近似且经同 N 同种子扫描证明差落在散度内，13 格形态对照 12 格一致、1 格 identifier 差距已登记；整树判等 `CHANGED=0 / ADDED=1（本文件）/ REMOVED=0 ⇒ VERDICT=OK`；风险集中在「整型 λ 的 identifier 差距」「λ∈[500,1000) 的精确分支变慢」「gaps.md K80 措辞待裁」三项，均已在 §4 列明，不需返工即可由 Leader 裁定后收口。

## §6 本单文档三元组（读数 23:32 前，逐项现采；本仓 review 文档一律 LF）

| 文件 | bytes | LF | CR | sha256 | mtime |
|---|---|---|---|---|---|
| `docs\review\2026-12-10-poissrnd-primitive\POISSRND-TRUTH.md`（+§6/§7/§8 补录后） | 13,545 | 167 | 0 | `E26D2819302457A5DF0227E974E4C50A2CD601CD6E21D6A71565EEC4C3432378` | `2026-12-10T23:21:45.987` |
| `docs\review\2026-12-10-poissrnd-primitive\POISSRND-SCAN.md` | 12,939 | 138 | 0 | `9203A4F626553CCAAD5C4C15241E381A6A9213F635AABE8208669B54A1A151F4` | `2026-12-10T23:31:41.126` |
| `docs\review\2026-12-10-poissrnd-primitive\POISSRND-CHANGE.md`（本文件，不含本节自指） | 10,487 | 95 | 0 | `FD159E4719F1A4BC90EFAF12AACB9EB1E4893B6ED295B8C51F427FA2ADB9D69B` | `2026-12-10T23:31:59.390` |
| `docs\review\2026-12-10-poissrnd-primitive\scripts\m_tree_diff_expect.ps1` | 3,458 | 95 | 0 | `A52F835E7ED334CFB1693E5E34F8B224F73280CBC50C5AB2F9C80843D7BDBB0A` | `2026-12-10T23:22:00.904` |

（本文件写自己的 sha 不成立——自指；核对时按 §6 的 hash 命令在同一工作目录现采。上面的 mtime/sha 对应「不含 §6 本节」的版本。）

## §7 team-leader 2026-12-10 23:32 裁定记录（三条全批 + 两条代裁）

| 事项 | 裁定 |
|---|---|
| 1. 验收口径（新增文件单） | **批**「`CHANGED=0 / ADDED=1` 且 sha = 本件」。Leader 自认原模板缺陷：把「改 `.m` 单」的「无 ADDED」套到了「**新增文件**单」上。以后新增类单子按本条判据。`m_tree_diff_expect.ps1`（3,458 B / `A52F835E…DBB0A`）**批为新增取证手段**：原尺子零改动、只加 `-ExpectAdded`，属「加测点」不是「改尺子」。 |
| 2. `docs\gaps.md` K80 | **只增不改、分两句**：主体已关闭（原句保留作历史，不再作现行缺口引用）+ 子项仍开（int16 未支持，并入本条不单列号）。已按 Leader 原话追加，见 §7.1。 |
| 3. `imnoise` poisson 接线 | **另立单**，不塞本单：接线要另一组真值与另一套判据（「该用原语还是内联」「能否与 R2026a 逐格对上」），塞进来会把刚结的单重新打开。 |
| 4. 开关 1000 | **不降**。梯度 5.12σ/3.41σ/2.30σ 已证明 30/50/100 不够；「精确 vs 近似」在此没有性能对手（poissrnd 暂无高频调用方，imnoise 未接线）⇒ 慢不是理由。λ∈[500,1000) 的 9.5 s / N=1e4 / 3 seed 记为**已知代价，不优化**。 |
| 5. 混合数组退化逐元素 | 登记为**已知代价，不修**。 |

⇒ 本单 §4 的「风险 2（精确分支代价）」「风险 3（混合数组逐元素）」「风险 4（未接线）」按上表**转为已知代价/另立单**，不再是待裁项；「风险 1（identifier 差距）」「风险 6（K80 措辞）」已分别登记与关闭。

### §7.1 K80 订正追加（只增不改，机械自证）

插入位置：`### K81` 标题之前（K80 处置行之后），只插入、不改任何既存字节。
before＝`.tmp\prnd\gaps.before-k80fix.md`（204,850 B / LF 913 / CR 913 / `BC1A84BA07A41765C7B1F965D5CBE25AC2DD12A3D8B469BE6B33D699081DCAB7` / mtime `2026-12-10T23:08:16.480`）。
after＝**205,909 B / LF 919 / CR 919 / bareLF 0 / `183C46656FDB28942852CA483B0E711816A2BF021D311C30A27F3DE89437127D` / mtime `2026-12-10T23:34:49.2019872+08:00`**（Δ bytes **+1,059**、Δ LF **+6**、Δ CR **+6**）。

机械自证两项（脚本 `.tmp\prnd\insert_block.ps1`，ASCII-only，先校验 pre-state sha 再写）：

```
REVERSE_SHA=BC1A84BA07A41765C7B1F965D5CBE25AC2DD12A3D8B469BE6B33D699081DCAB7
REVERSE_MATCH=True          # 反向移除本段后逐字节回到旧 sha ⇒ 只增不改成立
PREFIX_IDENTICAL=True       # 插入点之前逐字节相等
SUFFIX_IDENTICAL=True       # 插入点之后逐字节相等
bareLF=0                    # 无裸 LF（CRLF 纪律）
```

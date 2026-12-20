# imnoise `speckle` 分布改造（对齐 R2026a）—— 改动、整树判等与逐格验收

执行者：toolbox-lead｜改动时刻：2026-12-10 20:24:50（mtime）｜任务：`TL-L7-IMNOISE-DISTRIBUTION-FAMILY`
授权：Leader 2026-12-10 20:07 裁定「① speckle：批准，立即开工」（标签：Leader 调度决定，用户未裁，可随时推翻）
被测 exe（全程未变）：`target\artifacts\tensorlab-filename-v2-BB986306-20261209-084436.exe` = 180,847,104 B / `BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE` / mtime `2026-12-09T08:46:12.0724236+08:00`

**只改一个文件**：`toolbox\image\imnoise.m`

---

## §1 改前 / 改后（六元）

| 项 | 改前 | 改后 |
|---|---|---|
| bytes | 3,752 | **4,263** |
| LF / CR | 112 / 0 | **122 / 0** |
| sha256 | `A73395344CAEC764358C9734B7C9B900CC6F4D952CD2AE3B9497FE48809F853C` | **`A433E513BCD882E4BEA748177DF9611766A6BF43C0BF210F63DA08C3F4B6E23A`** |
| mtime | `2026-12-10T19:26:23.5265998+08:00` | **`2026-12-10T20:24:50.1525430+08:00`** |
| 读数时刻 | 20:24:40.465 | 20:32:24.192 |

**可回取**：改前件已落**两份**副本：
- `.tmp\stage\imnoise.before-dist.m`（临时位置）
- `docs\review\2026-12-10-imnoise-distribution-family\imnoise.before-dist.m.bak` = 3,752 B / LF 112 / CR 0 / `A73395344CAEC764358C9734B7C9B900CC6F4D952CD2AE3B9497FE48809F853C` / mtime `2026-12-10T19:26:23.5265998+08:00`（复制保留原 mtime，读数 20:36:55.771）

**扩展名必须是 `.m.bak` 不能是 `.m`**：`docs\review` 在整树判等（`*.m`）范围内，放 `.m` 会让还原点变成 ADDED 污染下一代基线。`*.m` 过滤器不匹配 `.m.bak`，已核实全树 manifest 的 FILES 计数不受其影响（见 §3-before/after 均为 1712）。
`git ls-files --error-unmatch toolbox/image/imnoise.m` = **TRACKED（exit 0）**，但 HEAD 里是 1,226 B 的旧版（批次 A 之前），**不能用 git 当还原点** ⇒ 还原点以这两份副本为准（同上单口径）。

## §2 改了哪几行（共 3 处，另含 3 行注释）

1. **头注释 1 行**：`speckle` 的默认值由 `default V=0.04` 更正为 `default V=0.05`（原注释与实现都不对；实测 MATLAB 默认 = 0.05，见 `DIST-TRUTH.md` §3.1）。
2. **`speckle` 分支的逻辑（原 1 行 → 新 1 行）**：
   - 旧：`J = Icalc + Icalc .* randn(sz) * sqrt(b);`（正态、σ=√b、b 恒取第 4 参默认 0.01）
   - 新：`J = Icalc + Icalc .* (sqrt(3 * v) * (2 * rand(sz) - 1));`（**均匀** `n ~ U(−√(3v), +√(3v))`，方差恰为 v）
   - `v` 的来源：`v = 0.05; if nargin >= 3; v = a; end` —— 第 3 个位置参数即 v（MATLAB 就是第 3 参），`arguments` 的常量默认无法区分「未传」与「显式 0」，故用 `nargin` 只回答存在性（与 salt & pepper 同一写法）。
3. **`v` 的非负/标量校验 2 行**：`if numel(v) ~= 1 || ~(v >= 0) → error('images:imnoise:invalidVariance', …)`。依据是真值（见 §5）：MATLAB 对 `-0.1` / `NaN` / `[]` 三种输入都报 `images:imnoise:invalidVariance`。

**没说到的**：`gaussian` 与 `salt & pepper` 分支一行未改；`b < 0` 的既有 `invalidVariance` 检查原样保留（未回退）。

## §3 整树判等（按 Leader 指定的尺子）

尺子：`docs\review\2026-12-10-l2-sind-cosd-degree\M-BASELINE-20261210.txt`（261,065 B / LF 1712 / CR 1712 / `56B4226F5B10E447478EA4A5B303140902832B69AE50CBFDFC561DF5F7A6772B`）+ `...\scripts\m_tree_diff.ps1`（2,455 B / LF 66 / `13613719AC5AED3CE05FE19B2CC7359326ACAC65B237E2B8DDA7958E1D23E780`）。

**尺子自校（先证尺子可用，再证改动）**：我用自写生成器 `scripts\m_tree_manifest.ps1`（2,385 B / LF 50 / `E1F1FAEE97ADFF17459EF4BCDAD31125B1A55FC998793F4D17261D4DAE1507D6`）在**改动前**重采全树，与 numeric 的 baseline 逐路径比对：

```
BEFORE_FILES=1708
AFTER_FILES=1712
CHANGED=0  ADDED=4  REMOVED=0
--- ADDED ---
  docs\review\2026-12-10-l2-sind-cosd-degree\accept-1e16\deg_1e16.m
  docs\review\2026-12-10-l2-sind-cosd-degree\gaps-K79\asin_probe.m
  docs\review\2026-12-10-l2-sind-cosd-degree\gaps-K79\asin_probe2.m
  docs\review\2026-12-10-l2-sind-cosd-degree\gaps-K79\inv_probe.m
```

- **CHANGED=0** ⇒ 我的生成器与 numeric 的 baseline 在 1,708 个文件上**sha 全等**，尺子可用。
- 那 4 个 ADDED 是 numeric-core-lead 在 baseline（19:45:26）之后于**它自己的 review 目录**里新增的探针 `.m`，不是我的改动。为不把别人的文件算进我的账，判等改用「改前我自采的 manifest」作 before。

**本次改动判等（before = 改动前自采，after = 改动后自采）**：

```
BEFORE_FILES=1712
AFTER_FILES=1712
CHANGED=1  ADDED=0  REMOVED=0
--- CHANGED ---
  toolbox\image\imnoise.m  (3752 B -> 4263 B)
EXPECT_CHANGED_MATCH=True (1 files)
VERDICT=OK
```

manifest 文件：`M-PREEDIT.txt` = 261,645 B / LF 1716 / CR 1716 / `EE69CC833DC2D282AED0644E922E00596EB8876A58E8BA6976484182E86E7347`（20:21:48）；`M-POST.txt` = 261,645 B / LF 1716 / CR 1716 / `6934D13B373200F18F6977A11886146BD968FB26B225E99DD22CE90DC4839299`（20:26:42）。两份的字节数相同是巧合（同一路径同一长度），**判等靠 sha，不靠 size**。

## §4 数值验收（同种子 20261210，N=100 → **10,000 样本**，`n = J./A - 1`）

**口径（Leader 2026-12-10 20:34 纠正后）**：每个统计量后面都挂 N。**同 N 才能比**；下表 TL 侧与 MATLAB 真值列**全部是 N=10,000**（100×100 网格 = 10,000 像素）。MATLAB 在 N=1e6 另有一组真值，**只作旁证，不与 N=1e4 的实测相减**。

| 格（N=10,000 两侧同 N） | 改前 TL（N=1e4） | **改后 TL（N=1e4）** | MATLAB 真值（同种子 20261210，N=1e4） | MATLAB 解析值 |
|---|---|---|---|---|
| 缺省（无第 3 参） | std=0.09998546042913857｜kurt=2.9847841994172648 | **std=0.22333274373209758｜kurt=1.8004540710672574** | std=0.22451479153787765｜kurt=1.788643441825581 | σ=√0.05=0.2236068｜kurt=1.8 |
| v=0.01 | std=0.09998546042913857（**与缺省逐位相同**） | **std=0.099877439317302127**｜kurt=1.8004540710672412 | std=0.10040606716657779 | σ=0.1 |
| v=0.05 | std=0.09998546042913857（同上） | **std=0.22333274373209758**（**与缺省行逐位相同**） | std=0.22451479153787765 | σ=0.2236068 |
| v=0.1 | std=0.09998546042913857（同上） | **std=0.31584019510792727**｜kurt=1.8004540710672581 | std=0.31751186314623481 | σ=0.3162278 |

**种子噪声的实测标尺（同 N=10,000，各跑三个种子 20261210/11/12）** —— 这是「差多少才算差」的唯一依据：

| 侧 | kurt@seed10 | kurt@seed11 | kurt@seed12 | 三点极差 | 三点均值 |
|---|---|---|---|---|---|
| MATLAB（`ml_s9`） | 1.788643441825581 | 1.8031893575815399 | 1.8050338846417511 | 0.0163904428 | 1.7989555613 |
| TL（`tl_seed2`） | 1.8004540710672574 | 1.7812480956151644 | 1.7860357669675655 | 0.0192060044 | 1.7892459779 |

| 侧 | std@seed10 | std@seed11 | std@seed12 |
|---|---|---|---|
| MATLAB | 0.22451479153787765 | 0.22321915107770263 | 0.22360359611663533 |
| TL | 0.22333274373209758 | 0.22535591994523288 | 0.22470147520218231 |

逐条验收（Leader 四条件，逐条对账）：

1. **v 生效性（本单最强一格）**：改前四格 std **全部逐位相同**（`0.09998546042913857`）；改后四格 std **互不相同**且随 √v 走。**同种子下 v=0.01/0.05/0.1 由「逐位相同」变为「逐位不同」**——这是「参数从被吞到生效」的直接证据，不靠任何外部真值。
2. **σ ∝ √v**：改后 0.099877 / 0.223333 / 0.315840 对解析值 0.1 / 0.2236068 / 0.3162278，**三档同为 −0.12%**。同一条均匀流按 √v 缩放（正是 MATLAB 的做法：改前真值里 v=0.01/0.04/0.05/0.1 的 kurt/skew/min/max 也逐位相同，只有幅度按 √v 变化），**−0.12% 是样本自身的偏移，不是实现偏差**（同 N 的 MATLAB 也同样偏低：0.224515 对 0.223607 = +0.41%）。
3. **kurt ≈ 1.80（同 N=10,000 比）**：TL 1.800454（N=10,000）vs MATLAB 同种子同 N 1.788643（N=10,000），差 **0.011811**；而上面实测的种子极差是 **0.016390（MATLAB 三点）/ 0.019206（TL 三点）**，六点合看 1.7812–1.8050（极差 0.023786）。⇒ **该差值小于同 N 的种子散度，属于抽样噪声，不构成分布形状偏差**；两侧三点均值 1.798956（ML）/ 1.789246（TL）夹住解析值 1.8。
   （旁证，**不相减**：MATLAB N=1e6 的 kurt=1.8011940243743785。它只说明大样本收敛到 1.8；**不能用它去减 N=1e4 的实测**——这是本单原本的口径错误，Leader 20:34 指出，此处已改。）
   改前的 2.9847841994172648（N=10,000）是正态特征 ⇒ 分布形状确已从正态换成均匀。
4. **半宽/σ ≈ √3**：改后三档 0.38716440/0.22333274=**1.7336**；0.17314518/0.09987744=**1.7336**；0.54753315/0.31584020=**1.7336**（解析 √3=1.73205，+0.09%）。改前该比值随样本量缓增（正态特征）。
5. **缺省行 == 显式 0.05 行，逐位相同**：改后两行的 mean/std/kurt/skew/min/max **全字段逐位相同** ⇒ 缺省值确为 0.05（与 MATLAB 的「默认行≡显式 0.05 行」同一现象）。
6. **可复现**：`tl_cells_post` 与 `tl_cells_post2` 两次独立进程 stdout **同 sha**（`7CD375E6D932…`）⇒ 同种子波动 0；**跨种子**波动见上表（这才是「差多少算差」的量级）。

## §5 边界格：改前/改后 vs MATLAB 真值（真值来自 `.tmp\streams\ml_s5.stdout.txt`，同种子二次运行同 sha）

| 输入 | MATLAB R2026a | 改前 TL | 改后 TL | 判定 |
|---|---|---|---|---|
| `speckle(A,-0.1)` | `ERR images:imnoise:invalidVariance` | `NOERR` | **`ERR images:imnoise:invalidVariance`** | 改后对齐 |
| `speckle(A,0)` | `NOERR`，`J` 与 `A` **完全相同**（`same=1`） | `NOERR`，`same=0`（v 被忽略，仍在加噪） | **`NOERR`，`same=1`** | 改后对齐 |
| `speckle(A,NaN)` | `ERR images:imnoise:invalidVariance` | `NOERR` | **`ERR images:imnoise:invalidVariance`** | 改后对齐 |
| `speckle(A,[])` | `ERR images:imnoise:invalidVariance` | `NOERR` | **`ERR images:imnoise:invalidVariance`** | 改后对齐 |
| `speckle(A,1.5)` | `NOERR`（输出被钳到 [0,1]） | 未采 | 未采 | 未采（无校验要求，只影响幅度） |
| `speckle(A,0.05,0.01)` 四参 | `ERR images:imnoise:tooManySpeckleInputs` | `NOERR` | `NOERR` | **未修（登记，见 §7-1）** |

## §6 门禁用例五格（`tests\toolbox_cases\image.json` imnoise 块，一字未改）

改前/改后**逐字相同**：

```
GATE gaussian          NOERR class=double
GATE saltpepper_005    NOERR class=double
GATE speckle_01        NOERR class=double
GATE sp_0              NOERR class=double
GATE sp_1              NOERR class=double
GATE bad               ERR id=images:imnoise:unknownNoiseType
GATE empty_gaussian    NOERR class=double size=[0 0] numel=0
```

- 三格 normal（gaussian / salt & pepper 0.05 / speckle 0.1）仍 `NOERR` ✓
- 两格 abnormal：`'bad'` 仍报 `images:imnoise:unknownNoiseType` ✓；`[]`+`gaussian` 仍 `NOERR` `[0 0]`。
- **提醒一处口径**：Leader 原话是「两格 abnormal 报错不变」，但 `imnoise([],'gaussian')` 按 MATLAB 真值**本来就 `NOERR double [0 0]`**（上单 `D3-DECISION.md` §1 的 M9 格），它不报错才是对齐；这一格改前改后都是 `NOERR`，「不变」成立。

## §7 未做 / 未定（逐项）

1. **四参 `speckle` 的 id 未对齐**：MATLAB `images:imnoise:tooManySpeckleInputs`，TL 仍 `NOERR`（第 4 参落到 `b` 被忽略）。属**参数个数校验族**，本单未授权改，**只登记不动**。要修请另批。
2. **`nargin` 现在出现 2 处**（`speckle` 与 `salt & pepper`）。上单的五条件之一是「`nargin` 仅一处」，那是上单的约束；本单 Leader 批准「沿用已批的 `nargin >= 3`」，故这里是按批准新增，**不是回退**。若要求恢复「仅一处」，请明示，我改。
3. **`poisson` / `localvar` 未动**：按 Leader 裁定 ②④，poisson 另立 `TL-L7-POISSRND-PRIMITIVE`（前置 = 本单 + localvar），localvar 单独一单。
4. **`tests\toolbox_compare.mjs` / `tests\toolbox_cases\image.json` / `docs\gaps.md` 一格未动**（尺子一级改动须用户批）。`toolbox_compare` 本轮**未跑**（会覆盖写 `docs\testing\toolbox-report.md`，须构建窗口）。
5. **N=1e6 的 TL 侧 kurt 未取**：TL 的钳位是逐像素解释循环，1e6 像素一次调用成本远高于 1e4（本单主证据用 1e4，见 §4-3 的差值 0.0007）。

## §8 三元组清单（读数时刻 20:32:24）

| 文件 | bytes | LF | CR | sha256 |
|---|---|---|---|---|
| `toolbox\image\imnoise.m`（改后） | 4,263 | 122 | 0 | `A433E513BCD882E4BEA748177DF9611766A6BF43C0BF210F63DA08C3F4B6E23A` |
| `.tmp\stage\imnoise.before-dist.m`（改前副本） | 3,752 | 112 | 0 | `A73395344CAEC764358C9734B7C9B900CC6F4D952CD2AE3B9497FE48809F853C` |
| `docs\review\2026-12-10-imnoise-distribution-family\imnoise.before-dist.m.bak`（改前副本，正式位置） | 3,752 | 112 | 0 | `A73395344CAEC764358C9734B7C9B900CC6F4D952CD2AE3B9497FE48809F853C` |
| `.tmp\d3_dist\ml\s9_speckle_seeds.m`（种子噪声标尺，ML 侧） | 596 | 18 | 0 | `B199EBDAE121C36C7C8D0D9D976015B79A62760440E9A609392433B7FB4E8606` |
| `.tmp\d3_dist\tl\cells_seed2.m`（种子噪声标尺，TL 侧） | 423 | 16 | 0 | `CF0335B7FD4BB58516AAC21008567811E25325ACB2AA01CBBDE8B1D2D5BA451A` |
| `ml_s9.stdout.txt` | 252 | 5 | 5 | `46F6E30388BB4345252826739196BFB623DF6A9187EBB3FC56FE1CDBB6B1C3B6` |
| `tl_seed2.stdout.txt` | 248 | 5 | 0 | `C66C2D71029906A42B381264C9CE5F9D3DA72B24AE8D57AD802856689754FFD9` |
| `.tmp\d3_dist\M-PREEDIT.txt` | 261,645 | 1716 | 1716 | `EE69CC833DC2D282AED0644E922E00596EB8876A58E8BA6976484182E86E7347` |
| `.tmp\d3_dist\M-POST.txt` | 261,645 | 1716 | 1716 | `6934D13B373200F18F6977A11886146BD968FB26B225E99DD22CE90DC4839299` |
| `…\scripts\m_tree_manifest.ps1` | 2,385 | 50 | 0 | `E1F1FAEE97ADFF17459EF4BCDAD31125B1A55FC998793F4D17261D4DAE1507D6` |
| `.tmp\d3_dist\tl\cells.m` | 3,619 | 136 | 0 | `07D6B9B742602367D689D98624DA0A13B2F79DA18CC71055D04C29CC4E8560C1` |
| `.tmp\d3_dist\ml\s5_speckle_edges.m` | 1,242 | 31 | 0 | `C6B1EA2B1800C34DDCC065BE13A5BD0B27C997D737E3C066565159266F72BEFB` |
| `tl_cells_pre.stdout.txt` | 1,015 | 30 | 0 | `AF3ED24461BFD8FB108D897B625D79A4B733A45D9DC79C34BADFEB6F512141B5` |
| `tl_cells_post.stdout.txt` | 1,240 | 30 | 0 | `7CD375E6D932E08204D5FBA646AFA72FDE1190BF16CFA13CC87B5819CF106F0B` |
| `tl_cells_post2.stdout.txt` | 1,240 | 30 | 0 | `7CD375E6D932E08204D5FBA646AFA72FDE1190BF16CFA13CC87B5819CF106F0B`（同 sha ⇒ 可复现） |
| `ml_s5.stdout.txt` / `ml_s5b.stdout.txt` | 461 / 461 | 9 / 9 | 9 / 9 | `D6F064D8FD42DD823E359D6D7C5259C908C719B8B819E91CB5D28B3D88383CF0`（两次同 sha） |
| 全部 `*.exit.txt` | 2 | 1 | 0 | `9A271F2A916B0B6EE6CECB2426F0B3206EF074578BE55D9BC94F6F3FE3AB86AA` |

MATLAB stdout 为 CRLF（LF=CR），TL stdout 为 LF（CR=0）：**跨侧不 sha 比对**。

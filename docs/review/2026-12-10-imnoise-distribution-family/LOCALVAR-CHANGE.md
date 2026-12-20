# imnoise `localvar` 分布补实现（对齐 R2026a）—— 链式基线的第二环

执行者：toolbox-lead｜改动时刻：2026-12-10 20:40:26（mtime）｜任务：`TL-L7-IMNOISE-DISTRIBUTION-FAMILY`
授权：Leader 2026-12-10 20:34「localvar 批准，但加一条链式要求」（标签：Leader 调度决定，用户未裁，可随时推翻）
被测 exe（全程未变）：`target\artifacts\tensorlab-filename-v2-BB986306-20261209-084436.exe` = 180,847,104 B / `BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE` / mtime `2026-12-09T08:46:12.0724236+08:00`

**只改一个文件**：`toolbox\image\imnoise.m`（与 speckle 同一文件 ⇒ 按 Leader 要求逐单成链，本环 before = speckle 环 after）

---

## §1 六元（链式：上一环的「改后」= 本环的「改前」）

| 项 | 改前（= speckle 环改后） | 改后（localvar） |
|---|---|---|
| bytes | 4,263 | **5,627**（+1,364） |
| LF / CR | 122 / 0 | **143 / 0**（+21 LF，CR 恒 0） |
| sha256 | `A433E513BCD882E4BEA748177DF9611766A6BF43C0BF210F63DA08C3F4B6E23A` | **`0BF2557D0960B1D4E279A2EC780B188398BB5C57B8DB3248B13DAECC4BCE36FE`** |
| mtime | `2026-12-10T20:24:50.1525430+08:00` | **`2026-12-10T20:40:26.8728616+08:00`** |
| 读数时刻 | 20:32:24（`SPECKLE-CHANGE.md` §1） | 22:55:03.482 / 23:01:46.817 两次读数同值 |

### §1b「只增不改」的机械自证（不是「我看过了」）

把本环新增的 3 处**反向移除**（恢复头注释、删 `is_localvar` 两行、删整个 localvar 分支），重建出的文件：

```
.tmp\stage\rebuilt_before_localvar.m  = 4,263 B / LF 122 / CR 0
                                      = A433E513BCD882E4BEA748177DF9611766A6BF43C0BF210F63DA08C3F4B6E23A
```

与「改前」sha **逐字节相等** ⇒ 证明 4,263→5,627 的差异**恰好只有本环这三处新增**，别处一字节未动。
改后件副本：`.tmp\stage\imnoise.after-localvar.m` = 5,627 B / LF 143 / CR 0 / `0BF2557D…BCE36FE`（同改后）。

## §2 改了哪几行（3 处新增，不含任何改写）

1. **头注释 +2 行**：`%   J = IMNOISE(I,'localvar',V) …` 两行说明。
2. **校验顺序表 +2 行**：新增第 5 条 `localvar V -> toofewLocalVarInputs / invalidLocalVarianceValueAndSize`。
3. **白名单 +1 行 / 条件 +1 处**：`is_localvar = strcmpi(type,'localvar');`；`if ~(is_gaussian || is_speckle || is_localvar || is_sp)`。
4. **`localvar` 分支 +17 行**（含 6 行注释）：
   - `if nargin < 3 → error('images:imnoise:toofewLocalVarInputs', …)`
   - `if ~isequal(size(a),sz) || ~all(a(:) >= 0) || ~all(a(:) < Inf) → error('images:imnoise:invalidLocalVarianceValueAndSize', …)`
   - `J = Icalc + sqrt(a) .* randn(sz);`

### §2b `nargin` 第 3 处：本处的理由（Leader 要求「第 3 次用前先说明」）

- 第 1 处（salt & pepper）/ 第 2 处（speckle）的理由都是「`arguments` 常量默认值无法区分『未传』与『显式传 0』」。
- **第 3 处（localvar）的理由不同**：`arguments` 块是**单一定长签名**，无法表达「某参数只在这一个 `type` 下必填」。localvar 的 V 必填（缺 → `toofewLocalVarInputs`），而同一位置的 `a` 在 gaussian/speckle 下可省 ⇒ 只能由 `nargin` 回答「是否传入」。参数本身仍全部由 `arguments` 声明，没有用 `nargin/varargin` 声明或填充任何参数。
- `nargin` 现共 **3 处**（L69 speckle / L83 localvar / L99 salt & pepper）。要收敛请明示，我按指示改。

## §3 整树判等（链式：before = speckle 环 after 的 manifest）

尺子：`docs\review\2026-12-10-l2-sind-cosd-degree\scripts\m_tree_diff.ps1`（2,455 B / LF 66 / `13613719…1D23E780`）。
manifest 生成器：`docs\review\…-imnoise-distribution-family\scripts\m_tree_manifest.ps1`（2,385 B / LF 50 / `E1F1FAEE…1507D6`），调用时用 `-ExecutionPolicy Bypass -File`（本机执行策略禁止直接 `&` 运行 `.ps1`）。

| manifest | bytes | LF | CR | sha256 | 采集时刻 |
|---|---|---|---|---|---|
| `M-POST.txt`（speckle 环 after = 本环 before） | 261,645 | 1716 | 1716 | `6934D13B373200F18F6977A11886146BD968FB26B225E99DD22CE90DC4839299` | 20:26:42 |
| `M-LVPOST.txt`（localvar 环 after，**原样**） | 261,817 | 1717 | 1717 | `6F7FCDCC8972D93B5EBF42425FC3AEA5B8082555DCBF3303C5B945F7E7E7006D` | 22:54:17 |
| `M-LVPOST-EX.txt`（同上，**剔除他人新增探针 1 行**） | 261,645 | 1716 | 1716 | `25DCBFBE0409BCF63DE856EF10D1862ED2537925C64A32FF09412FC8159D8771` | 22:56:0x |

**判等 A（原样，未剔除）**：

```
BEFORE_FILES=1712  AFTER_FILES=1713
CHANGED=1  ADDED=1  REMOVED=0
  CHANGED: toolbox\image\imnoise.m  (4263 B -> 5627 B)
  ADDED  : docs\review\2026-12-09-debug-leak-siblings\chk_shared_entry_probe.m
EXPECT_CHANGED_MATCH=True (1 files)
VERDICT=NOT_OK        ← NOT_OK 的唯一原因就是那 1 个 ADDED
```

**那 1 个 ADDED 不是我的**（可核对）：`chk_shared_entry_probe.m` = 749 B / LF 19 / CR 0 / `808EB626E5C4998AC29AE8CFD60440507E63070311ED1ECC26001A0E57F36202` / mtime **`2026-12-10T22:17:41`**，落在 `docs\review\2026-12-09-debug-leak-siblings\`（runtime-lead 的 review 目录，CHAR 入口相关探针），内容是 `function emit(tag,f)` 探针脚本。它的 mtime 晚于 `M-POST`（20:26:42）、早于我的 `M-LVPOST`（22:54:17），**本单的写操作只有 `imnoise.m` 与本单 review 目录下的文档**。

**判等 B（剔除该 1 行后，其余 1,716 行原样）**：

```
BEFORE_FILES=1712  AFTER_FILES=1712
CHANGED=1  ADDED=0  REMOVED=0
  CHANGED: toolbox\image\imnoise.m  (4263 B -> 5627 B)
EXPECT_CHANGED_MATCH=True (1 files)
VERDICT=OK
```

⇒ 「除 `imnoise.m` 外，整个树的 `.m` 一个字节没动（1712 个既有路径 sha 全等）」成立；唯一的 ADDED 有 mtime 与目录归属可指认。

## §4 数值格（同种子 20261210，**N=10,000 = 100×100 像素**，两侧同 N；每格都挂 N）

| 格（N=10,000） | 改前 TL（4,263 B，localvar 被白名单拒） | **改后 TL** | MATLAB R2026a 真值（`ml_s7`，同种子 N=10,000） | 解析值 |
|---|---|---|---|---|
| V=0.01 | `ERR images:imnoise:unknownNoiseType` | std=**0.099985460429138556**｜kurt=**2.9847841994172666** | std=0.10026042544815957｜kurt=2.9870653962212224 | σ=√0.01=0.1 |
| V=0.04（±0.5 触界钳位） | 同上 | std=**0.19775136400548543**｜kurt=**2.7527844743839611** | std=0.19830898436928371｜kurt=2.7691591110824811 | 钳位后 ≈0.19774 |
| V=0（恒等） | 同上 | `same=1` | `same=1`（`ml_s6` zerov） | — |
| 分块（左半 0.01 / 右半 0.04，各 n=5,000） | 同上 | leftstd=**0.10019539966321707**｜rightstd=**0.19708028135015701** | leftstd=0.099625199215689172｜rightstd=0.19945727994910964 | 0.1 / 0.19774 |

**改前格必须写清口径**：`localvar` 在 4,263 B 版上**没有复测**（该版已被本环替换）。它报 `unknownNoiseType` 这一条是在 3,752 B 版实测的（`tl_dist_m1`）；4,263 B 版相对 3,752 B 的差异由 `SPECKLE-CHANGE.md` §2 逐行列明（只动 speckle 分支与注释），**白名单未动** ⇒ 该格结论是「推定相同」，不是「本版实测」。这是链式基线不可避免的一格，如实标注。

**种子噪声标尺（同一 N=10,000，三个种子 20261210/11/12，`ml_s10` vs `tl_lv_seed2`）** —— 「差多少才算差」的依据：

| 量（N=10,000） | MATLAB 三点 | 三点极差 | TL 三点 | 三点极差 | **同种子（20261210）两侧差** |
|---|---|---|---|---|---|
| V=0.01 std | 0.10026042544815957 / 0.099961048176094386 / 0.10029729079629074 | 0.00033624 | 0.099985460429138556 / 0.10072925339075911 / 0.099280059886503819 | 0.00144919 | **0.00027497**（< 极差） |
| V=0.01 kurt | 2.9870653962212224 / 2.9843670720236299 / 3.0100446537807461 | 0.0256776 | 2.9847841994172666 / 3.0072405376199036 / 3.0012533156859686 | 0.0224563 | **0.0022812**（≪ 极差） |
| V=0.04 std | 0.19830898436928371 / 0.19770054131131629 / 0.19834015297111945 | 0.00063961 | 0.19775136400548543 / 0.19909896355670029 / 0.19653655355763525 | 0.00256241 | **0.00055762**（< 极差） |
| V=0.04 kurt | 2.7691591110824811 / 2.7543993004989762 / 2.7648509798440504 | 0.0147598 | 2.7527844743839611 / 2.7644493086221731 / 2.7888532105960251 | 0.0360687 | **0.0163746**（< 极差） |

⇒ 四个量的同种子跨侧差**全部小于同 N 的种子散度**：σ 与 kurt 的偏差都在抽样噪声内，实现没有可测的形状偏差。V=0.04 的 kurt≈2.75（不是 3）**是** ±0.5 钳位的解析后果，两侧同现。

## §5 边界格 / 校验格（真值来自 `ml_s6` + 本环新增 `ml_s11`，两侧逐格同 id）

| 输入（4×4 或 2×4 图） | MATLAB R2026a | 改后 TL |
|---|---|---|
| `localvar`（不传 V） | `ERR images:imnoise:toofewLocalVarInputs`（`ml_s11` noarg） | **`ERR images:imnoise:toofewLocalVarInputs`**（`tl_cells_lv2`） |
| V 为负矩阵 | `ERR images:imnoise:invalidLocalVarianceValueAndSize`（`ml_s6` neg） | **同 id**（`tl_cells_lv` lv_neg） |
| V 含 NaN | 同上（`ml_s6` nan） | **同 id**（lv_nan） |
| V 含 Inf | 同上（`ml_s6` inf） | **同 id**（lv_inf） |
| V 标量 | 同上（`ml_s6` scalar） | **同 id**（lv_scalar） |
| V 尺寸不足（4×1 / 2×3） | 同上（`ml_s6` partial） | **同 id**（lv_partial_size） |
| V 尺寸偏大（8×8 / 4×8） | 同上（`ml_s6` double_size） | **同 id**（lv_double_size） |
| V 为同 numel 但形状不同（16×1 / 8×1） | 同上（`ml_s6` vector） | **同 id**（lv_vector）——**这一格是最锋利的一格**：numel 相等仍必须报错，只有 `isequal(size(...))` 能过 |
| V 为 `[]` | `ERR images:imnoise:invalidLocalVarianceValueAndSize`（`ml_s11` emptyV） | **同 id**（`tl_cells_lv2` emptyV） |
| V 全零（同尺寸） | `NOERR`，`same=1`（`ml_s6` zerov / `ml_s11`） | **`NOERR same=1`** |
| uint8 图 + V=0.01（4×4，`uint8(128)`） | `NOERR class=uint8 min=88 max=165`（`ml_s11`） | `NOERR class=uint8 min=70 max=153`（`tl_cells_lv2`，**不同 RNG 流**，16 个样本的 min/max 不可逐值比） |
| uint8 路径的分布（N=10,000） | `ml_s8`：std=0.10025957286665074｜kurt=2.9880453450210225｜minq=34｜maxq=218 | `tl_probe4`：std=0.099986919835819088｜kurt=2.9849356402948621｜minq=39｜maxq=225 |
| **强度映射形式** `imnoise(Av,'localvar',IM,Vv)`（向量图 + 向量映射 + 向量方差） | `ERR MATLAB:griddedInterpolant:NonUniqueCompVecsPtsErrId`（`ml_s6` mapvec） | **`NOERR`**，std=0.41499559826399246（= √0.5 ⇒ 把 IM 当 V、忽略第 4 参 Vv；`tl_lv_map`，且 3 参与 4 参两格统计量逐位相同 ⇒ 第 4 参确实被忽略） |

⇒ 除最后一行（强度映射形式）外，**11 格 id/行为全部对齐**。最后一行是**未实现**（不是不可判）：MATLAB 该形式要的是「强度映射 + 逐映射点方差」，TL 完全没有这条通路。

## §6 门禁 / 其它噪声族「一个字没动」的机械证据

同种子、同一份 7 格门禁用例（`tests\toolbox_cases\image.json` imnoise 块，**一字未改**），localvar 环改前（`tl_cells_post`，4,263 B）与改后（`tl_cells_lv`，5,627 B）的 GATE 段**逐字节相同**：

```
GATE gaussian          NOERR class=double
GATE saltpepper_005    NOERR class=double
GATE speckle_01        NOERR class=double
GATE sp_0              NOERR class=double
GATE sp_1              NOERR class=double
GATE bad               ERR id=images:imnoise:unknownNoiseType
GATE empty_gaussian    NOERR class=double size=[0 0] numel=0
```

⇒ gaussian / salt & pepper / speckle 三族行为未被本环触碰（也与整树判等 CHANGED=1 相互印证）。

**必须补的一句（Leader 2026-12-10 23:05 要求，防止后人读成「已受门禁保护」）**：`tests\toolbox_cases\image.json` 的 imnoise 块是 `"compare": []` + `"matlab": false`，**门禁不比对任何 imnoise 数值**。所以上面 7 格只证明「本环没有把这三族弄回归」，**不证明「imnoise 的分布语义受门禁保护」**——数值层面的保障来自本文 §4/§5 的对拍，不来自门禁。谁要新增 imnoise 的数值保护，必须另改 `image.json`（尺子级，须用户批）。

## §7 未做 / 未定（逐项）

1. **localvar 的强度映射形式未实现**（真值：`MATLAB:griddedInterpolant:NonUniqueCompVecsPtsErrId`，仅该网格点不唯一的情形取到；一个「网格唯一」的映射真值**没取到**）。TL 现行为：4 参调用把第 3 参当 V、静默忽略第 4 参。**本单未授权做，也未登记进 `docs/gaps.md`**（`gaps.md` 是尺子一级文件，须用户批）。
2. **`poisson` 仍未动**：按 Leader 裁定 ②，另立 `TL-L7-POISSRND-PRIMITIVE`（前置 = 本单完成），落点 `toolbox\stats\poissrnd.m`。
3. **四参 `speckle` 的 `tooManySpeckleInputs`** 仍未修（只登记，Leader 已批）。
4. **`nargin` 现 3 处**（见 §2b），其中第 3 处理由与前两处不同。
5. **`tests\toolbox_compare.mjs` / `tests\toolbox_cases\image.json` / `docs\gaps.md` 一格未动**；`toolbox_compare` 未跑（会覆盖写 `docs\testing\toolbox-report.md`，须构建窗口）。

## §8 三元组清单（读数时刻 22:55:03 / 23:01:46，两次同值）

| 文件 | bytes | LF | CR | sha256 |
|---|---|---|---|---|
| `toolbox\image\imnoise.m`（改后） | 5,627 | 143 | 0 | `0BF2557D0960B1D4E279A2EC780B188398BB5C57B8DB3248B13DAECC4BCE36FE` |
| `.tmp\stage\imnoise.after-localvar.m` | 5,627 | 143 | 0 | `0BF2557D…BCE36FE` |
| `.tmp\stage\rebuilt_before_localvar.m`（反向重建 = 改前） | 4,263 | 122 | 0 | `A433E513…6E23A` |
| `docs\review\…-imnoise-distribution-family\imnoise.before-dist.m.bak` | 3,752 | 112 | 0 | `A73395344CAEC764358C9734B7C9B900CC6F4D952CD2AE3B9497FE48809F853C` |
| `.tmp\d3_dist\M-POST.txt` | 261,645 | 1716 | 1716 | `6934D13B…839299` |
| `.tmp\d3_dist\M-LVPOST.txt` | 261,817 | 1717 | 1717 | `6F7FCDCC…7E7006D` |
| `.tmp\d3_dist\M-LVPOST-EX.txt` | 261,645 | 1716 | 1716 | `25DCBFBE0409BCF63DE856EF10D1862ED2537925C64A32FF09412FC8159D8771` |
| `.tmp\d3_dist\ml\s7_localvar_small.m` | 1,365 | 40 | 0 | `7B09572C84A2F26FD955B9C39C89B9DAD1A56CD9DC7BF5407DED0C8D444DE4C8` |
| `.tmp\d3_dist\ml\s10_localvar_seeds.m` | 820 | 24 | 0 | `3D07C1B1826B4615BC5879F0EAA045331E1F2A3CFAA1909652E4D6245F8B8D74` |
| `.tmp\d3_dist\ml\s11_localvar_gaps.m` | 1,078 | 34 | 0 | `F7B1A264B911CA6B1E2BB7F04250F4F81405F81338D3A44F5B59887E0F3BFF6C` |
| `.tmp\d3_dist\ml\s8_randn_uint8.m` | 717 | 21 | 0 | `BB3F1C8348FDF2C6D04CD011D7CF954FFD27548775BFA62A23BF155385D03888` |
| `.tmp\d3_dist\tl\cells_lv.m` | 4,556 | 177 | 0 | `E8C0FDDF547FFDEB2369A261A082D107128DBB230306FC554DC86957E3FF643D` |
| `.tmp\d3_dist\tl\cells_lv2.m` | 872 | 33 | 0 | `825317F3B881F3E99E2F79420E92069E36B204F057845628239EEEF82D5858E4` |
| `.tmp\d3_dist\tl\cells_lv_seed2.m` | 733 | 23 | 0 | `71BC63AD5149E110E1AD8A39510D7312B8D98146BD015E3A5FF03ACA451A346F` |
| `.tmp\d3_dist\tl\lv_map.m` | 755 | 27 | 0 | `5EA36388F8D63E639656B7AC4417651DC2F627AD951426CE928FA03EB731640C` |
| `ml_s7.stdout.txt` | 407 | 6 | 6 | `01AB867F7D1DA8880025FF51FEE3385C07518264358E13856DD7B7954F98EED9` |
| `ml_s10.stdout.txt` | 526 | 8 | 8 | `8BA606A38F319E86797EA316D24E5FD34BB5E4AF8C723918A09E741EA1420CD2` |
| `ml_s11.stdout.txt` | 214 | 6 | 6 | `9A30E84E8A019F092ACC8D779B0819AEA517CDB26FD4BF31D21B303BC9F1C501` |
| `tl_cells_lv.stdout.txt` | 1,403 | 42 | 0 | `36C38098F6735AA1B66C915790CA286961458C870D0FC05087FCBF8D53B7AB7E` |
| `tl_cells_lv2.stdout.txt` | 212 | 10 | 0 | `F0E595D758C4492389959295B91E89FE57119FC88C159F3DD5C79528BB8F8856` |
| `tl_lv_seed2.stdout.txt` | 519 | 8 | 0 | `0DF0672B3ED805C2D3BDD51DE2047C6E7EA15409A284DDB5C23AECB121C13B79` |
| `tl_lv_map.stdout.txt` | 195 | 4 | 0 | `1D32047FC076AB4B164C45ED08B27EEAAC6E9D20A3884EFCD78E6E8F66C69C52` |

**本文自身不列 sha**（自指不可能成立）：需要核对时按上表同一命令现采 `LOCALVAR-CHANGE.md` 与 `SPECKLE-CHANGE.md`。

MATLAB stdout 为 CRLF（LF=CR），TL stdout 为 LF（CR=0）：跨侧不 sha 比对。

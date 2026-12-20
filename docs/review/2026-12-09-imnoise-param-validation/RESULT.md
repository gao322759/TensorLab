# `TL-L7-IMNOISE-PARAM-VALIDATION` 结项材料（验收四件套）

整理者：toolbox-lead｜时间：2026-12-09 22:47
被测 exe：`target\artifacts\tensorlab-filename-v2-BB986306-20261209-084436.exe` = 180,847,104 B / `BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE` / mtime `2026-12-09T08:46:12.0724236+08:00`
**本轮未构建、未跑 `toolbox_compare`**（构建冻结于该 exe）；改动全部落在 `toolbox\image\imnoise.m`（纯 m），**exe 三元组因此不变**——这是「改 m 不改 exe」的必然结果，不是漏采。

验收四件套对应关系：
| 验收项 | 本文件章节 | 一手证据文件 |
|---|---|---|
| 真值原文 | §2 | `EMPTY-IMAGE-TRUTH.md` §2/§4（八格三元组全表） |
| 定层依据 | §3 | 本节即结论，依据为文件级定位 |
| 逐格对照表 | §5 | `EMPTY-IMAGE-TRUTH.md` §7（三方逐格）+ `BATCH-A-RESULT.md` §3（十二格） |
| 正常路径不回归 | §6 | `BATCH-A-RESULT.md` §3 + 整树逐文件判等 |

---

## §1 任务单点名的两格：现状

| 格 | 用例原文 | 现状 | 依据 |
|---|---|---|---|
| `imnoise-abnormal-6` | `J=imnoise(A,'bad');` | **已解决**：改后 `ERR images:imnoise:unknownNoiseType`，与 MATLAB 同 id | 修前 `NOERR`（静默成功）→ 修后报错，见 §5 第 8 格 |
| `imnoise-abnormal-7` | `J=imnoise([],'gaussian');` | **未定论，等用户裁决** | 真值实测：MATLAB 与 TL **都是 `NOERR double [0 0]` 无 warning**；是否属「用例期望错」或「`matlab:false` 误报」须改判，属改尺子，归用户 |

**禁止措辞（本轮有效）**：对 `abnormal-7` 不写「已修复」，也不写「是缺陷 / 是误报」。定性由用户裁；本文件只提供真值。

---

## §2 真值来源（MATLAB R2026a，八格，每格独立一次 `-batch`）

- 窗口：**2026-12-09 22:20 → 22:24**；Leader 批准并附六条条件，逐条执行
- 可执行文件：`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe`（**未用** `bin\matlab.exe` 提权 stub）
- 输入：两侧同一字面量 `A = [16 2 3 13; 5 11 10 8; 9 7 6 12; 4 14 15 1] / 16`（**不用 `magic`**，防两侧实现差异污染锚点）
- 每格 stdout **均 > 0 B**（最小 108 B）、stderr **均 0 B**、exit **均 `0\n`**
- 编码/行尾：MATLAB stdout = **UTF-8 + CRLF**；TL stdout = **LF**。msg 段字节实测 `E6 97 A0 … E3 80 82` 严格 UTF-8 解码为「无法识别的噪声类型: 'bad'。」——按 GBK 解会乱码，**不得据此称 MATLAB 输出乱码**

八格结果与全套三元组见 `EMPTY-IMAGE-TRUTH.md` §2、§4。

## §3 定层依据：**归 L7 纯 m，无需动内核**

**判定**：缺陷与修复均在 L7（`toolbox/**/*.m`，`addpath` 挂载），**不涉及 L0–L2 内核**。

依据（四条，均为文件级/行为级可核）：
1. **改动点唯一**：本轮只改 `toolbox\image\imnoise.m`；整树逐文件判等显示与改动前树相比 **DIFF_LINES=2（同路径一删一增）⇒ 恰好 1 个文件变**（§6）。
2. **错误由 m 抛出**：修后 `images:imnoise:unknownNoiseType` / `MATLAB:imnoise:invalidType` / `images:imnoise:invalidVariance` / `images:imnoise:invalidNoiseDensity` 四个 id 全部由 `imnoise.m` 内 `error('…','…')` 产生，不依赖内核新增任何 identifier。
3. **前置能力已在内核可用、无需改内核**：改前先探测过所需原语，全部可用——`uint8/uint16/int16` 饱和构造、`round`（远离零：`round(2.5)=3`、`round(-2.5)=-3`）、`isa`、`ischar`、字符串拼接、`strcmpi`。
4. **exe 未变**：修前修后同一 exe（`BB986306…79DE`）即可复现行为变化 ⇒ **这一格的行为可由 m 层改变**；**不足以判定根因在 m 层**（内核缺陷可被 m 层绕开——K65 裸 `plus` 即同类现象）。定层为 L7 的依据是 ①②③，④ 仅作辅助。

**关于 ④ 的边界（自我限定，防过度推论）**：④ 只能支持「m 层对本章程有影响力」，不能支持「内核侧无缺陷」。本轮已有一个反例就摆在同一份材料里：第 6 格（`imnoise(uint8([]),'gaussian')`）修前的 `ERR id=plus` 是**内核侧**的整数×double 混算现象，我在 m 里先归一到 double 域把它**绕开**了——行为变了，内核缺陷未修（见 `K65-INSTANCE-AND-PIT-DIRPOLLUTION.md` §1）。同理，§7 的 `'poisson'`/`'localvar'` 说明 m 与内核对噪声类型的支持边界尚未查清。

## §4 本轮改了什么（批次 A：收紧类）

`toolbox\image\imnoise.m`：**1,226 B / LF 48 / CR 0 / `45C6E4D3D841DF67DE28F731348A41795F3357D196AD646DF5CC9A7E88A7F17C`**
→ **3,580 B / LF 110 / CR 0 / `A6972D34DEFE99E7FC1C6CE6497B78C7280B65A26D15938E6DCF3E236188A0B5`**

| 项 | 内容 | 对齐 identifier |
|---|---|---|
| C7 | `I` 类型白名单（仅 `double/single/uint8/uint16/int16`） | `MATLAB:imnoise:invalidType` |
| D1 | 噪声类型白名单（gaussian / speckle / salt & pepper） | `images:imnoise:unknownNoiseType` |
| D4 | 高斯与 speckle 的 `b < 0` | `images:imnoise:invalidVariance` |
| D7/G3 | salt & pepper 的 `d < 0 || d > 1` | `images:imnoise:invalidNoiseDensity` |
| G2/D5 | 整型归一化：`uint8 → /255`、`uint16 → /65535`、`int16 → (x+32768)/65535`，加噪后 clamp 再 `round` 回转 | 行为对齐 |

**校验顺序**（实测对齐 MATLAB）：`I` 类型 → 噪声类型 → 方差 → 密度；`type` 大小写不敏感（C9 保持）。

**未做（不得当已完成）**：
- **D3**：`imnoise(A,'salt & pepper',0)` 仍 `changed=3`（MATLAB `changed=0`）。判据未获批准，**保持「已知缺口」登记**，`D=0` 那格不动、不静默、不改通过。
- **G4/D8**：`a` 的 class 放开，等 CHAR 入口落地后走**批次 B**（方向与批次 A 相反，必须分提交、分回归，否则回归变化无法归因）。

### §4.1 批次 A2：D3 已修（**Leader 调度决定，用户未裁，可随时推翻**）

> **裁决**：选 A——`nargin` 仅作「第三参是否被传入」的存在性判定。下达时刻 2026-12-10 19:25，标签按 Leader 要求写作「Leader 调度决定（用户未裁，可随时推翻）」，**不写作定案**。
>
> **对 K1 的解释（Leader 原话，照抄）**：K1 禁的是「用 `nargin`/`varargin` 声明或填充可选参数」那种旧式写法 —— 也就是用它们替代 `arguments` 块。方案 A 里参数**全部仍由 `arguments` 块声明并校验**，`nargin` 只回答一个 `arguments` 块本身答不出的问题：「第三参到底有没有被传入」。因为 `a double = 0.05` 的常量默认值**在语义上无法区分「未提供」与「显式传 0」** —— 这不是风格问题，是表达力缺口。**用唯一能表达该信息的原语，不算绕过声明机制。**

| 项 | 值 |
|---|---|
| 改前（= §4 上表的「改后」值，此处作改前） | 3,580 B / LF 110 / CR 0 / `A6972D34DEFE99E7FC1C6CE6497B78C7280B65A26D15938E6DCF3E236188A0B5` / mtime `2026-12-09T21:55:14.0126037+08:00` |
| **改后（批次 A2）** | **3,752 B / LF 112 / CR 0 / `A73395344CAEC764358C9734B7C9B900CC6F4D952CD2AE3B9497FE48809F853C`** / mtime `2026-12-10T19:26:23.5265998+08:00` / 读数 `2026-12-10T19:26:37.622+08:00` |

**改动面（逐行 diff 证明，共 3 行）**：`if a > 0` → `if nargin >= 3`（1 行逻辑）+ 新增 2 行注释（说明「常量默认值无法表达未传入」与「`nargin` 仅此一处」）；文件行数 110 → 112；**无其他行变动**。

**Leader 五条件对账**：

| # | 条件 | 落实情况 |
|---|---|---|
| 1 | `nargin` 只出现在存在性判定一处 | 代码命中仅 `imnoise.m:68`；`:65` 是注释里提到该词；无第二处使用 |
| 2 | 只改 1 行逻辑 + 2 行注释 | 逐行 diff 仅上述 3 行，行数 110→112 |
| 3 | 重跑 19 格给三列；`D3g`/`D3h` 不得变静默接受 | 见 §5.1；两格仍为 `ERR`（`RunMat:plus:SizeMismatch` / `RunMat:InvalidConditionType`），与改前逐字相同，**未变静默接受** |
| 4 | 负密度 id 与 MATLAB 逐字相同 | `R5` → `ERR id=images:imnoise:invalidNoiseDensity`，与 M12 逐字相同 |
| 5 | `RESULT.md` 旧值保留为改前、不覆盖、不改写历史 | 本节为**新增**；§4 上文「未做（不得当已完成）」中 D3 那条是**批次 A 时点**的记录，原样保留，由本节关闭，不改写 |

（位置说明：§7 的未决项表格**未改**——Leader 授权范围仅 §4/§5；D3 的现行状态以本节与 §5.1 为准。）

## §5 逐格对照（修前 / 修后 / MATLAB，同一 exe，只换 `imnoise.m`）

修前件从 git 取回（`imnoise.m` 为 **TRACKED**）：`.tmp\imnoise_l7b\before\imnoise.m` = 1,226 B / LF 48 / `45C6E4D3…F17C`，与 `raw\imnoise.m.before-batchA` 逐字段相同。

| 格 | 表达式 | 修前 TL | 修后 TL | MATLAB |
|---|---|---|---|---|
| 1 | `imnoise([],'gaussian')` | `NOERR double [0 0]` | `NOERR double [0 0]` | 同 |
| 2 | `imnoise([],'salt & pepper')` | `NOERR double [0 0]` | 同 | 同 |
| 3 | `imnoise([],'bad')` | **`NOERR double [0 0]`（静默）** | **`ERR images:imnoise:unknownNoiseType`** | 同修后 |
| 4 | `imnoise([],'speckle')` | `NOERR double [0 0]` | 同 | 同 |
| 5 | `imnoise(zeros(0,0),'gaussian')` | `NOERR double [0 0]` | 同 | 同 |
| 6 | `imnoise(uint8([]),'gaussian')` | **`ERR id=plus`** | **`NOERR uint8 [0 0]`** | 同修后 |
| 7 | `imnoise(A,'gaussian')`（锚点） | `NOERR double [4 4] min=0.072272 max=1.000000` | **逐位相同** | `NOERR double [4 4]` |
| 8 | `imnoise(A,'bad')`（= abnormal-6） | **`NOERR double [4 4]`（静默）** | **`ERR images:imnoise:unknownNoiseType`** | 同修后 |

批次 A 的十二格（C1/C7/C8/C4-D3/G2/G3/G4/C9/N1/N2/N3/N4）见 `BATCH-A-RESULT.md` §3——四格 identifier 全对齐、G2 结构对齐、C9/N1/N4 行为不变、N2/N3 class 保持（**无 MATLAB 真值，不算对齐证明**）。

### §5.1 批次 A2 逐格三列（改前 / 改后 / MATLAB 真值）

同一 exe、同一脚本（`.tmp\d3_var\base\d3_cells.m` = 4,652 B / LF 162 / CR 0 / `0162FBFA3E44E21C8921E6B5F8BF1878E3EEC5835AD16607A27905E1C13F37EF`），只换 `imnoise.m`。

- 改前流：`.tmp\streams\tl_d3_base2.stdout.txt` = 1,573 B / LF 46 / CR 0 / `B55493DD9052C2905CEE07A74622639EF333F4EBD1C4143BB3C4218AD0F32867`
- 改后流：`.tmp\streams\tl_d3_after.stdout.txt` = **1,665 B / LF 47 / CR 0 / `AA3CDC5B0A253F78208A1FE30FA5AB5FF1E805760F29B99E7A95CD933C496C30`**
- 该 sha 与候选实现 A 的探针流 `.tmp\streams\tl_d3_vA.stdout.txt`（1,665 B / 同 sha）**逐字节相同** ⇒ 落地的 `imnoise.m` 与已验候选实现行为等价；`tl_d3_after2` 二次运行**同 sha** ⇒ 同一 exe 内可复现
- MATLAB 真值：`.tmp\streams\ml_d3_m1..m12.stdout.txt`（12 格，UTF-8 + CRLF，逐字原文见 `D3-DECISION.md` §1）

| 格 | 调用 | MATLAB R2026a | 改前（3,580 B） | **改后（3,752 B）** |
|---|---|---|---|---|
| D3a | sp `0` | `changed=0` | `changed=3` | **`changed=0`** ✓ |
| D3b | sp 默认 | `changed=0`（随机，本次未抽到） | 3 | 3 |
| D3c | sp `0.05` | 未采（随机路径） | 3 | 3 |
| D3d | sp `1` | `changed=15` | 15 | 15 |
| D3e | gaussian `0` | 未采 | `NOERR` | `NOERR` |
| D3f | gaussian `-1` | `NOERR`（M5） | `NOERR` | `NOERR` |
| D3g | gaussian `[]` | `ERR images:imnoise:invalidMean` | `ERR RunMat:plus:SizeMismatch` | **`ERR` 同 id（未变静默）** |
| D3h | sp `[]` | `ERR images:imnoise:invalidNoiseDensity` | `ERR RunMat:InvalidConditionType` | **`ERR` 同 id（未变静默）** |
| R1 | `uint8` + `bad` | `images:imnoise:unknownNoiseType` | ✓ | ✓ |
| R2 | `'abc'`,`gaussian` | `MATLAB:imnoise:invalidType` | ✓ | ✓ |
| R3 | gaussian `0,-0.01` | `images:imnoise:invalidVariance` | ✓ | ✓ |
| R4 | sp `1.5` | 未采（`>1` 侧未测） | `images:imnoise:invalidNoiseDensity` | 同 |
| **R5** | sp `-0.1` | **`ERR images:imnoise:invalidNoiseDensity`**（M12） | `NOERR changed=1` | **`ERR` 同 id** ✓ |
| R6 | `'GAUSSIAN'` | 未采 | `NOERR` | `NOERR` |
| R7 | speckle `0.1` | 未采 | `NOERR` | `NOERR` |
| R8 | gaussian 默认 | 未采 | `NOERR`（max 0.27028080670310145） | `NOERR`（max 0.21431762651689745）——随机路径位移，非回归 |
| R9 | `imnoise([],'gaussian')` | `NOERR double [0 0]` | ✓ | ✓ |
| R10 | `Ad` + `bad` | `images:imnoise:unknownNoiseType` | ✓ | ✓ |
| S1 | speckle 默认模型 | `std=0.111519 kurt=1.8042 range=[-0.1936 0.1936]` | `std=0.049457 kurt=2.9214` | `std=0.049453 kurt=2.9241` |

**两处随机路径位移的成因（不是回归）**：`R5` 现在**在撒噪之前**就报错，比改前少消耗 16 次 `rand`，故其后的 `R8`/`S1` 数值必然错位；这两格本就没有 MATLAB 逐值真值，不作对齐主张。

**耗时记录（只记录，不解读）**：改后首次 `MS=80,355`、二次 `MS=10,562`；改前 `MS=10,323`；候选实现 A 探针 `MS=8,765`。**未观察到 `nargin` 带来的稳定耗时差异，不下结论。**

## §6 正常路径不回归（三条独立证据）

1. **锚点值逐位相同**：第 7 格 `min=0.072272 max=1.000000` 修前修后**逐位相同**（同一 exe 内随机路径可复现；跨构建未测，不作结论）。
2. **C9/N1/N4 行为不变**：`imnoise(double,'GAUSSIAN')`、`'speckle'`、`'gaussian'` 均 `NOERR`、class/size 不变。**注**：这三格走随机路径，**不能用「逐字节不变」验**，本轮按「行为不变」交付，不声称逐字节相同。
3. **整树逐文件判等**：`toolbox` 下 529 个 `.m` 与「spfun 改动后」的树逐文件判等 ⇒ **DIFF_LINES=2（同路径一删一增）**，即恰好只改了 `imnoise.m`：
   - 本轮树清单：`.tmp\stage\toolbox-tree-after-imnoise.tsv` = 54,163 B / LF 530 / CR 0 / `D0D9C5C9F75296A2B0AB70E5A1ADB2693160406F9B32478F77E3303414950AD7`（530 行 = 表头 1 + 文件 529）
   - 对照件：`docs\review\2026-12-09-spfun-fcn-check\raw\toolbox-tree-after-spfun.tsv`
   - 差异两行：`toolbox/image/imnoise.m  3580  A6972D34…A0B5`（增）／`toolbox/image/imnoise.m  1226  45C6E4D3…F17C`（删）

## §7 未决项（阻塞都在外部，不在我这边）

| 项 | 等谁 | 我在此之前不做的事 |
|---|---|---|
| `abnormal-7` 定性 | **用户**（Leader 转呈） | 不写「已修复」，不写「是缺陷/是误报」 |
| D3 处置（`nargin` 开口子 vs 已知缺口） | **用户** | 不动 `D=0` 那格，不把它改成通过 |
| G4/D8（批次 B） | CHAR 入口落地 | 不提前改，不与批次 A 混提交 |
| image 段 `toolbox_compare` | Leader 给窗口（排在 CHAR 之后、关窗之后） | 不擅自跑（会覆盖写 `docs\testing\toolbox-report.md`） |
| `'poisson'` / `'localvar'` 两类噪声 | 见 §7.1（单列为「未实现/过严」，待 platform 定号） | 不写成 unknown 型缺陷，不静默、不写成「缺省合理」 |

### §7.1 单列登记：`imnoise` 未实现 `'poisson'` / `'localvar'` 两类噪声（**未实现/过严**）

**现象**：MATLAB R2026a 的 `imnoise` 支持 `'poisson'` 与 `'localvar'` 两类噪声；TL 侧对这两类目前走不到对应分支，落到类型白名单之外。

**当前实测行为（成文后补测，脚本与流均已落盘）**：
- 脚本 `.tmp\imnoise_l7b\TL_poisson.m` = 906 B / LF 28 / CR 0 / `DFED7208D56C537A239168379F3937C413E99A6C121E297F89038060AE09E0D4`
- 流 `.tmp\streams\imnoise_poisson.stdout.txt` = **307 B / LF 10 / CR 0 / `B3FFDC3B74729A4ADC162A34FD32AEA8F7D10A6DEE675DF7ACC686F01D9E4A90`**（stderr 15 B / `D6C6F767AD85D3EBB5AF83F1E86F02410E7342BF4E909493E08BF18297AA358F`；exit 2 B / `0\n`）

```
P1 poisson               -> ERR id=images:imnoise:unknownNoiseType  msg=Unrecognized noise type: 'poisson'.
P2 localvar              -> ERR id=images:imnoise:unknownNoiseType  msg=Unrecognized noise type: 'localvar'.
P3 poisson + 方差参数     -> ERR id=images:imnoise:unknownNoiseType  msg=Unrecognized noise type: 'poisson'.
```
（P3 说明：即使补上第三个参数，仍是类型白名单先命中，与参数个数无关。）

**定性**：**未实现 / 过严**——即「TL 少支持了两类合法输入」，**不是** unknown 型缺陷（unknown 型缺陷指的是非法输入被静默接受，方向相反）。

**边界与依据**：
- 依据是「MATLAB 支持该两类」（真值来自 MATLAB R2026a 文档行为；**本轮未逐格采集这两类在 MATLAB 下的数值输出**，故只登记「支持/不支持」，不登记数值）。
- 批次 A 的白名单是为对齐 D1（非法类型必须报 `unknownNoiseType`）而设；**同一处白名单同时把两类合法输入判成非法**，这是收紧类改动的已知副作用，登记在案。
- 处置未定：可选「补实现两类」（属新增能力，需单列批次）或「先登记缺口」（本轮现状）。**在用户/platform 定号前不擅自补实现**，以免与 CHAR 入口、批次 B 的提交边界纠缠。

## §8 附件（一手证据）

| 文件 | 定位 |
|---|---|
| `EMPTY-IMAGE-TRUTH.md` | 八格真值 + 三方逐格 + 全套三元组（10,033 B） |
| `BATCH-A-RESULT.md` | 批次 A 改动清单 + 十二格复跑（8,557 B） |
| `K65-INSTANCE-AND-PIT-DIRPOLLUTION.md` | K65 实例登记 + 目录污染坑条（7,900 B） |
| `EVIDENCE.md` | 本单总取证（36,368 B） |
| `K64-K65-K66-REG-v2-gaps.md` | 三条登记项 gaps 粘贴版（7,672 B，现行） |
| `raw\imnoise.m.before-batchA` | 改前 m 副本 1,226 B / `45C6E4D3…F17C` |

# D3 裁决纸：`imnoise` 第三参数「未提供」与「显式 0」不可区分

整理者：toolbox-lead｜时间：2026-12-10 19:25｜任务：`TL-L7-IMNOISE-PARAM-VALIDATION`（r1）
被测 exe：`target\artifacts\tensorlab-filename-v2-BB986306-20261209-084436.exe` = 180,847,104 B / `BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE` / mtime `2026-12-09T08:46:12.0724236+08:00`
**本轮零代码改动**：`toolbox\image\imnoise.m` 全程未动，19:10:40 复采 = 3,580 B / LF 110 / CR 0 / `A6972D34DEFE99E7FC1C6CE6497B78C7280B65A26D15938E6DCF3E236188A0B5` / mtime `2026-12-09T21:55:14.0126037+08:00`。所有候选实现只以**新函数名**（`imnoise_vA` / `imnoise_vD`）放在 `.tmp\d3_var\` 下跑，不进 `toolbox`。

---

## §0 一句话（先给结论，细节在后）

D3 与「负密度」不是两条缺陷，是**同一行代码**（`imnoise.m:65-68` `d = 0.05; if a > 0; d = a; end`）的两个投影。三版实测：

| 候选 | 修掉的 | 新增的问题 | 与 L7 规范 |
|---|---|---|---|
| **A：`nargin` 判存在性** | D3a（`changed` 3→**0**）、R5 负密度（`NOERR`→**报错且 id 与 MATLAB 相同**） | **无**（确定性结论只有这 2 格变；随机路径数值格因 rand 消耗位移而不同，见 §4.2） | 与 K1「禁 nargin/varargin」**字面冲突** |
| **D：`[]` 当哨兵** | 同上 2 处 | **2 处**：`D3g`/`D3h` 由「报错」变「**静默接受**」（MATLAB 两格都报错） | 不冲突 |
| **B：现状不动** | — | 2 处错值留档 | 不冲突 |

⇒ **我建议 A**，代价是 A 需要你一句话裁「K1 的 nargin 禁令是否覆盖『仅作存在性探测』」。若裁「不许」，则落 **B** 并登记缺口；**D 我不建议**——它把两格从「报错」改成「静默给值」，方向与本单缺陷同类。

## §1 MATLAB R2026a 真值（12 格，逐格独立 `-batch`）

- 可执行文件：`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe`（**未用** `bin\matlab.exe` 提权 stub）
- 窗口：**2026-12-10 19:13:52.726 → 19:21:55.592**（m1–m11 一次连续采集，m12 单跑）
- 12 格全部 `EXIT=0`、stderr **0 B**、stdout **63–204 B**（>0）
- 输入：`A = [16 2 3 13; 5 11 10 8; 9 7 6 12; 4 14 15 1] / 16`

逐字输出（从 `.tmp\streams\ml_d3_m*.stdout.txt` 原样）：

```
M1  sp_d0 class=double size=[4 4] numel=16 changed=0 allEq=1 min=0.0625 max=1
M2  sp_default class=double size=[4 4] changed=0 min=0.0625 max=1
M3  sp_d1 class=double size=[4 4] changed=15 min=0 max=1
M3b sp_d0_uint8 class=uint8 changed=0
M4  gauss_NaN ERR id=images:imnoise:invalidMean msg=对于 'gaussian' 噪声，均值必须为实数标量。
M5  gauss_m1 NOERR class=double size=[4 4] min=0 max=0.240992
M6  sp_NaN ERR id=images:imnoise:invalidNoiseDensity msg=对于 'salt & pepper' 噪声，噪声密度必须为介于 0 和 1 之间(包含两者)的标量。
M7  gauss_empty ERR id=images:imnoise:invalidMean msg=对于 'gaussian' 噪声，均值必须为实数标量。
M8  sp_empty ERR id=images:imnoise:invalidNoiseDensity msg=对于 'salt & pepper' 噪声，噪声密度必须为介于 0 和 1 之间(包含两者)的标量。
M9  empty_gaussian NOERR class=double size=[0 0] numel=0
M10 empty_bad ERR id=images:imnoise:unknownNoiseType msg=无法识别的噪声类型: 'bad'。
M11 speckle_default std=0.111519 kurt=1.8042 range=[-0.1936 0.1936]
M11 speckle_v004 std=0.100272 kurt=1.7923 range=[-0.1732 0.1731]
M11 ratio_default_over_v004=1.1122
M12 sp_neg_density ERR id=images:imnoise:invalidNoiseDensity msg=对于 'salt & pepper' 噪声，噪声密度必须为介于 0 和 1 之间(包含两者)的标量。
M12b sp_d0p25 NOERR changed=4
```

## §2 三条关键事实（每条都能回到上面某一行）

1. **D3 真值成立**：`imnoise(A,'salt & pepper',0)` ⇒ `changed=0`、`allEq=1`（M1）；uint8 路径同样 `changed=0`（M3b）。**显式 0 在 MATLAB 里就是零噪声**，不是「按默认 0.05 撒噪」。
2. **负密度必须报错**：`imnoise(A,'salt & pepper',-0.1)` ⇒ `ERR images:imnoise:invalidNoiseDensity`（M12）。
3. **空图像不报错**：`imnoise([],'gaussian')` ⇒ `NOERR double [0 0] numel=0`（M9）；只有 `imnoise([],'bad')` 才报 `unknownNoiseType`（M10）。

## §3 现状（shipped 3,580 B）的两处错值 —— 含对我上一轮措辞的更正

| 格 | 调用 | MATLAB | 现状实测 | 性质 |
|---|---|---|---|---|
| D3a | `imnoise(A,'salt & pepper',0)` | `changed=0` | **`NOERR changed=3`** | 静默给错值 |
| R5 | `imnoise(A,'salt & pepper',-0.1)` | `ERR invalidNoiseDensity` | **`NOERR changed=1`** | **非法输入被静默接受** |

R5 是我本轮新测出来的，**上一轮没测到**。原因写清楚：

- `BATCH-A-RESULT.md` §1 记「**D7/G3** salt & pepper 的 `d<0 || d>1` ⇒ `invalidNoiseDensity`」——**这句话过宽**。实测该检查只在 `a > 0` 分支成立（`a=-0.1` 时 `if a > 0` 不成立 ⇒ `d` 仍是 0.05 ⇒ 检查永不触发）。
- 上一轮 G3 用 `1.5`（命中 `a>0` 分支）通过，**负侧从未被测**，我却把结论写成两侧都对齐了。这一条以本文件为准，`BATCH-A-RESULT.md` §1 那行应读成「**只对 `a>0` 一侧成立**」。

## §4 三个候选：先探能力，再逐格实跑

### §4.1 能力探针（先跑后写，三个探针各自独立目录，防预解析污染）

| 探针 | 目的 | 结果（原样） |
|---|---|---|
| `.tmp\d3_probe\ng\` | `arguments` 块函数里 `nargin` 是否可用 | `NG call3 nargin=3` / `NG call1 nargin=1`，`EXIT=0`，stdout 41 B |
| `.tmp\d3_probe\ed\` | `arguments` 块 `b double = []` + `isempty` | `ED default=0.05` / `ED zero=0` / `ED explicit_empty=0.05` / `ED two=2`，`EXIT=0`，stdout 63 B |
| `.tmp\d3_probe\nan\` | `arguments` 块 `b double = NaN` + `isnan` | **不可用**：stderr `Error: unsupported arguments default value; expected literal number, string, true, false, or []`，EXIT=1、stdout 0 B |

两条从探针直接读出的边界：
1. **`nargin` 在 TL 里可用**，且在带 `arguments` 块的函数里返回调用方实参数（3 / 1）⇒ 候选 A 技术上可行。
2. **默认值只允许字面量 `number|string|true|false|[]`** ⇒ NaN 哨兵路线在 TL 里**不存在**；哨兵只能用 `[]`（候选 D）。`[]` 能区分「未提供」与「显式 0」（`ED zero=0` vs `ED default=0.05`），但**不能区分「未提供」与「显式 `[]`」**（`ED explicit_empty=0.05`）——这正是候选 D 全部代价的来源。

### §4.2 逐格实测（同一 exe、同一脚本、只换函数名）

脚本 `.tmp\d3_var\{base,vA,vD}\d3_cells.m`（三份除函数名外逐字节相同：base 4,652 B / vA 4,709 B / vD 4,709 B）。
**跨侧只比「是否报错 / id / changed 是否为 0」**——两侧输入不同（MATLAB 用 `A=magic/16`，TL 沿用批次 A 的 `Ad=uint8(0:15)/255`，为与既有证据可比），**故不比 min/max 数值**。

| 格 | 调用 | MATLAB | base（现状） | vA（nargin） | vD（`[]` 哨兵） |
|---|---|---|---|---|---|
| D3a | sp `0` | `changed=0` | `changed=3` ✗ | **`changed=0`** ✓ | **`changed=0`** ✓ |
| D3b | sp 默认 | `changed=0`（随机，本次未抽到） | 3 | 3 | 3 |
| D3c | sp `0.05` | 未采（随机路径） | 3 | 3 | 3 |
| D3d | sp `1` | `changed=15` | 15 | 15 | 15 |
| D3e | gaussian `0` | 未采（null 与默认等价） | `NOERR` | `NOERR` | `NOERR` |
| D3f | gaussian `-1` | `NOERR`（M5） | `NOERR` | `NOERR` | `NOERR` |
| D3g | gaussian `[]` | **`ERR invalidMean`** | `ERR RunMat:plus:SizeMismatch` | 同 base | **`NOERR`** ✗ |
| D3h | sp `[]` | **`ERR invalidNoiseDensity`** | `ERR RunMat:InvalidConditionType` | 同 base | **`NOERR changed=1`** ✗ |
| R1 | `uint8` + `bad` | `unknownNoiseType` | ✓ 同 id | ✓ | ✓ |
| R2 | `'abc'`,`gaussian` | `MATLAB:imnoise:invalidType` | ✓ 同 id | ✓ | ✓ |
| R3 | gaussian `0,-0.01` | `invalidVariance` | ✓ 同 id | ✓ | ✓ |
| R4 | sp `1.5` | **未采**（`>1` 侧的 MATLAB 行为本轮没测，只有 M12b 证明 `0.25` 合法） | `invalidNoiseDensity` | 同 | 同 |
| **R5** | sp `-0.1` | **`ERR invalidNoiseDensity`** | **`NOERR changed=1`** ✗ | **`ERR` 同 id** ✓ | **`ERR` 同 id** ✓ |
| R6 | `'GAUSSIAN'` | 未采 | `NOERR` | `NOERR` | `NOERR` |
| R7 | speckle `0.1` | 未采 | `NOERR` | `NOERR` | `NOERR` |
| R8 | gaussian 默认 | 未采 | `NOERR` | `NOERR` | `NOERR` |
| R9 | `imnoise([],'gaussian')` | **`NOERR [0 0]`** | ✓ 同 | ✓ | ✓ |
| R10 | `Ad` + `bad` | `unknownNoiseType` | ✓ 同 id | ✓ | ✓ |
| S1 | speckle 默认模型 | 见 §7 | 见 §7 | 见 §7 | 见 §7 |

**逐格判等结论（逐行比对 `Compare-Object`，不是印象）：**
- **vA vs base：确定性结论（是否报错 / id / changed 是否为 0）只有 2 格变**——D3a（3→0）、R5（`NOERR changed=1`→`ERR` 同 id）。其余 17 格的「报错与否 + id」逐格相同（含两格框架错 `RunMat:plus:SizeMismatch` / `RunMat:InvalidConditionType` 原样保留）。
- **vD vs base：确定性结论 4 格变**——D3a、R5 同上；**D3g、D3h 由「报错」变「静默接受」**（`D3h` 还给出 `changed=1`）。
- **必须注明的随机路径位移**：R5 在 vA/vD 里**在撒噪之前就报错**，比 base 少消耗 16 次 `rand` ⇒ 其后的随机格数值必然错位（实测 R8 `max` 0.27028080670310145 → 0.21431762651689745 → 0.23973118283531536；S1 `std` 0.049457 → 0.049453 → 0.049455）。这些是**随机路径数值**，三版都不是「对齐/不对齐」的证据，只作记录。

## §5 三个选项，各自改了什么、代价几个格

### 选项 A —— 用 `nargin` 判「第三参是否被传入」
- **一句话**：`d = 0.05; if nargin >= 3; d = a; end`（参数仍全部由 `arguments` 块声明，`nargin` 只做存在性探测）。
- **改了会怎样**：修 D3a 与 R5 两处，**其余 17 格的「是否报错 + id」逐格不变**（含两格框架错 `RunMat:plus:SizeMismatch` / `RunMat:InvalidConditionType` 原样保留）⇒ **确定性结论 0 回归**。随机路径格（R8/S1）数值会因 R5 提前报错少消耗 16 次 `rand` 而错位，属随机路径、不作对齐主张。
- **代价（数字）**：影响 0 个现在对的格；不动 `image.json` 任何用例（其中 `salt & pepper` 三例：`0.05` / `0` / `1`，见 `tests\toolbox_cases\image.json:301,305,306`；`0` 那格才是 D3a）。
- **冲突点（要你裁的正是这条）**：L7 规范 K1「可选参数一律用 `arguments` 块声明（禁 `nargin`/`varargin`）」。A 的参数确实全在 `arguments` 块里，`nargin` 只用于「是否传入」，**是否算违规由你定**。

### 选项 B —— 不开这个口子，D3 与 R5 永久登记为已知缺口
- **一句话**：`imnoise.m` 不动，`if a > 0` 保留。
- **代价（数字）**：2 格永久错值——D3a `changed=3`（真值 0）、R5 负密度静默接受（真值报错）。其中 D3a 正对着 `imnoise-boundary-4` 那格（`imnoise(A,'salt & pepper',0)`）。
- **不冲突**：与 K1 无冲突。

### 选项 D —— `arguments` 块用 `[]` 当哨兵（我在你给的两条之外补的第三条）
- **一句话**：`a double = []` + `isempty(a)` 判「未提供」。**不碰 `nargin`，与 K1 零冲突**，探针已实测 TL 支持。
- **改了会怎样**：修 D3a、R5；但 `D3g`（显式 `[]` 作均值）与 `D3h`（显式 `[]` 作密度）由**报错**变**静默接受**（`D3h` 还给出 `changed=1` 这种编出来的值），而 MATLAB 这两格都报错。
- **代价（数字）**：**2 处回归**。
- **我的判断**：本单缺陷的名字就是「非法输入被静默接受」，D 用同一个手法又引入两处同类现象，**不建议**。

### 若 A 获批，改动范围（预估，未实施）
`imnoise.m` 内 **1 行逻辑 + 2 行注释**：`:66` `if a > 0` → `if nargin >= 3`；`:70` 密度检查位置不变。改后必须重跑 §4.2 全 19 格 + 采新三元组 + 更新 `RESULT.md` §4/§5（该文件现冻结，需你一句授权）。

## §6 与你 19:08 指令的三处对齐（不是抗命，是前提要先更正）

1. **「空图像已实测确认应报错而未报」不成立**：M9 实测 MATLAB `NOERR double [0 0]`；12-09 22:20 八格窗口的空族 5 格也全部与 TL 同（`EMPTY-IMAGE-TRUTH.md` §2/§7）。⇒ ① 里「把空图像校验补上」这一项，**按真值不该补**——补了会变成「TL 报错、MATLAB 不报」，与真值反向。
2. **「非法噪声类型补校验」已完成**：abnormal-6 修后 `images:imnoise:unknownNoiseType`，C1/C7/C8/G3 四组 id 已对齐（`BATCH-A-RESULT.md` §3）。
3. **真正剩下的就是 D3 + 负密度这 2 格**，二者同源、同一行代码，**不能只修一条**（只修负密度也要动同一行，等于把同一处改两次，违背「分提交可归因」）。

⇒ 所以 ① 的「交单」我没做：不是拖，是这张纸落地后**要么 A 要么 B**，而 A/B 之间只差你一句话；现在结单会把「D3 与负密度错值还在」写进结单记录。

## §7 附带发现（未纳入本单，请 platform 定号）：`speckle` 默认方差与分布双重偏差

实测（同尺寸 100×100、常数 0.5）：

| 侧 | 默认 `imnoise(I,'speckle')` | 显式 `imnoise(I,'speckle',0.04)` |
|---|---|---|
| MATLAB（M11） | `std=0.111519 kurt=1.8042 range=[-0.1936 0.1936]` | `std=0.100272 kurt=1.7923 range=[-0.1732 0.1731]` |
| TL（S1） | `std=0.049455/0.049453/0.049457 kurt=2.92` | —（未采） |

- MATLAB 默认：`0.5*sqrt(V)` 反解得 **V≈0.05**，端点 `±0.5*sqrt(3V)=±0.1936` 与观测完全吻合 ⇒ **均匀分布**（kurt≈1.80）。
- TL 默认：`std≈0.0495` ⇒ **V=0.01**；`kurt≈2.92` ⇒ **正态**（`randn`）。
- **两处偏差**：默认方差 `0.01` vs `0.05`；分布 `正态` vs `均匀`。显式传参时 TL 用 `sqrt(b)` 缩放，均匀/正态形状差异仍在。
- 另：`imnoise.m` 头部注释写「speckle 默认 V=0.04」也不准（真值 ≈0.05），但注释不在本轮范围，**未改**。
- 处置：**未修、未定号**。本单只登记，请 platform 定号后单列批次（属放开/改正方向，与 D3 不混）。

## §8 一条观察（未深查，不作结论）

三版在 `D3e` 上给出**逐位相同的值** `min=0 max=0.24930730390576825`，`D3b`/`D3c` 三版 `changed` 均 3 ⇒ 同一脚本内 `rand` 序列逐次可复现，疑似**每进程同种子**。若成立即可解释「`d=0.05` 在 16 像素上稳定 `changed=3`」（期望值 0.8）。**仅观察，不据此改任何东西、不用于任何对齐主张。**

## §9 附件与三元组

全部取证件六元清单：`.tmp\stage\d3-artifacts.tsv`（72 行 = 表头 1 + 记录 71）。

关键件（bytes / LF / CR / sha256）：

| 文件 | bytes | LF | CR | sha256 |
|---|---|---|---|---|
| `toolbox\image\imnoise.m`（未改） | 3,580 | 110 | 0 | `A6972D34DEFE99E7FC1C6CE6497B78C7280B65A26D15938E6DCF3E236188A0B5` |
| `.tmp\d3_var\base\d3_cells.m` | 4,652 | 162 | 0 | `0162FBFA3E44E21C8921E6B5F8BF1878E3EEC5835AD16607A27905E1C13F37EF` |
| `.tmp\d3_var\vA\d3_cells.m` | 4,709 | 162 | 0 | `35893C8831E3D4CD8C4C5B4789B0DA6C3D1FCB2DCCB8C4EC3F6FD0D3D56E1745` |
| `.tmp\d3_var\vD\d3_cells.m` | 4,709 | 162 | 0 | `B8F462176B163E04C97EA4A76F4CB5B474CF3BDBF426B2369CAD72F60A6DED37` |
| `.tmp\d3_var\vA\imnoise_vA.m` | 2,652 | 92 | 0 | `727D538F36C9C51276F0A2A7BF6790502DED294148DCF26BD592AC25CAA04F07` |
| `.tmp\d3_var\vD\imnoise_vD.m` | 2,738 | 96 | 0 | `919816F8200908A2ADD3316175355A56182B9C4F76B44F70AA166E907ECD43` |
| `.tmp\streams\tl_d3_base2.stdout.txt` | 1,573 | 46 | 0 | `B55493DD9052C2905CEE07A74622639EF333F4EBD1C4143BB3C4218AD0F32867` |
| `.tmp\streams\tl_d3_vA.stdout.txt` | 1,665 | 47 | 0 | `AA3CDC5B0A253F78208A1FE30FA5AB5FF1E805760F29B99E7A95CD933C496C30` |
| `.tmp\streams\tl_d3_vD.stdout.txt` | 1,460 | 45 | 0 | `E677DC2E7A067349D1C1406EB19135D42E68DBFAB61379B345A284C5AC2DE65B` |
| `.tmp\streams\ml_d3_m1.stdout.txt` | 84 | 2 | 2 | `6B37610ED1EC76FEEAEE20D6A7D0E50FF74234CC6115784F82CB21A928B6D4CC` |
| `.tmp\streams\ml_d3_m9.stdout.txt` | 63 | 2 | 2 | `B3C2BDFC4FF9545FB82CB35E1C3526A487552D53FE6588D986442E630E6C2C69` |
| `.tmp\streams\ml_d3_m12.stdout.txt` | 204 | 3 | 3 | `C9AE4CCE2FE4B82695ED70DBE83BB4197AC004CC4175DB2160FD0537F250731F` |

- 12 份 ML stderr 全部 0 B（`E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855`）；MATLAB stdout 为 **UTF-8 + CRLF**（LF=CR）。
- 三份 TL 脚本 exit 均为 `0\n`（2 B / `9A271F2A916B0B6EE6CECB2426F0B3206EF074578BE55D9BC94F6F3FE3AB86AA`）；stderr 分别 16 / 15 / 16 B（`[VM …ms]` 计时，**同长不同 sha 属正常，整行字节不可作判据**）。
- `.tmp\streams\tl_d3_base.*`（stdout 10 B / stderr 103 B / exit 4 B `CA2EBDF9…`）是**首次 base 跑撞 30 s 默认超时**的残留（`Error: execution timed out after 30000 ms`），**不是结果数据**，以 `tl_d3_base2.*`（`--timeout-ms 180000`）为准。

## §10 需要你一句话的三选一

- **A**：开 `nargin` 口子（修 2 处、0 回归、需你确认不违 K1）→ 我立即改 3 行 + 重跑 19 格 + 采新三元组
- **B**：不开（2 处错值留档，`imnoise-boundary-4` 那格保持已知缺口）
- **D**：`[]` 哨兵（不违 K1，但 2 处回归，我不建议）
- 附加可选（实施前要先探 `isscalar`/`isreal` 是否可用）：把 `[]`/`NaN` 的 `invalidMean` / `invalidNoiseDensity` 校验也补齐，使 `D3g`/`D3h` 的 id 与 MATLAB 一致——**这是加校验方向，与 A 不冲突，但属新增项，须你点头另算一格**。

---

## §11 Leader 裁决（2026-12-10 19:25）：「Leader 调度决定（用户未裁，可随时推翻）」

**裁决：选 A。** 标签按 Leader 要求写作「Leader 调度决定（用户未裁，可随时推翻）」，**不写作定案**。§10 的三选一由此答复，§10 原文保留不删。

**对 K1 的解释（Leader 原话，照抄）**：

> K1 禁的是「用 `nargin`/`varargin` 声明或填充可选参数」那种旧式写法 —— 也就是用它们替代 `arguments` 块。方案 A 里参数**全部仍由 `arguments` 块声明并校验**，`nargin` 只回答一个 `arguments` 块本身答不出的问题：「第三参到底有没有被传入」。因为 `a double = 0.05` 的常量默认值**在语义上无法区分「未提供」与「显式传 0」** —— 这不是风格问题，是表达力缺口。**用唯一能表达该信息的原语，不算绕过声明机制。**

**五条件（Leader 原话要点；逐条对账见 §12）**：① `nargin` 只出现在存在性判定一处；② 只改 1 行逻辑 + 2 行注释，不许顺手改别的；③ 重跑 19 格给「改前/改后/MATLAB」三列，`D3g`/`D3h` 必须证明**没有**变成静默接受；④ 负密度那格 identifier 必须与 MATLAB **逐字相同**；⑤ `RESULT.md` 授权更新 §4/§5，旧值保留为「改前」、不覆盖、不改写历史，须给三元组 + 截断复原证明。

## §12 实施与验证（批次 A2，已完成）

**改动（逐行 diff，共 3 行；文件行数 110 → 112）**：

```
         d = 0.05;
-        if a > 0
+        if nargin >= 3
             d = a;
（另新增 2 行注释：`a` 的常量默认值无法表达「未传入」；`nargin` 仅此一处，参数仍由 `arguments` 声明）
```

- **改前**：3,580 B / LF 110 / CR 0 / `A6972D34DEFE99E7FC1C6CE6497B78C7280B65A26D15938E6DCF3E236188A0B5`（改前副本 `.tmp\stage\imnoise.before-D3.m` 同 bytes 同 sha ⇒ 内容可回取）
- **改后**：**3,752 B / LF 112 / CR 0 / `A73395344CAEC764358C9734B7C9B900CC6F4D952CD2AE3B9497FE48809F853C`** / mtime `2026-12-10T19:26:23.5265998+08:00` / 读数 `2026-12-10T19:26:37.622+08:00`

**关键四格（19 格全表见 `RESULT.md` §5.1）**：

| 格 | MATLAB R2026a | 改前（3,580 B） | 改后（3,752 B） |
|---|---|---|---|
| D3a `sp 0` | `changed=0` | `changed=3` | **`changed=0`** ✓ |
| R5 `sp -0.1` | `ERR images:imnoise:invalidNoiseDensity` | `NOERR changed=1` | **`ERR` 同 id** ✓ |
| D3g `gaussian []` | `ERR images:imnoise:invalidMean` | `ERR RunMat:plus:SizeMismatch` | **`ERR` 同 id（未变静默接受）** |
| D3h `sp []` | `ERR images:imnoise:invalidNoiseDensity` | `ERR RunMat:InvalidConditionType` | **`ERR` 同 id（未变静默接受）** |

**等价性交叉验证**：改后流 `.tmp\streams\tl_d3_after.stdout.txt` = 1,665 B / LF 47 / CR 0 / `AA3CDC5B0A253F78208A1FE30FA5AB5FF1E805760F29B99E7A95CD933C496C30`，与**候选实现 A 的探针流** `.tmp\streams\tl_d3_vA.stdout.txt` **逐字节相同**；二次运行 `tl_d3_after2`（`MS=10,562`）**同 sha** ⇒ 落地的 `imnoise.m` ≡ 已验候选实现 A，且同一 exe 内可复现。

**五条件对账**：

| # | 条件 | 落实 |
|---|---|---|
| 1 | `nargin` 仅一处 | 代码命中仅 `imnoise.m:68`；`:65` 为注释提到该词；无第二处 |
| 2 | 只改 3 行 | 逐行 diff 仅上述 3 行；行数 110→112；无其他变动 |
| 3 | 19 格三列 + `D3g`/`D3h` 不变静默 | `RESULT.md` §5.1；两格仍 `ERR`，id 与改前逐字相同 |
| 4 | 负密度 id 逐字相同 | `R5` → `ERR id=images:imnoise:invalidNoiseDensity`（M12 同） |
| 5 | `RESULT.md` 旧值保留 + 复原证明 | 追加 §4.1/§5.1 后 = **17,467 B / LF 196 / CR 0 / `450E62ABDE11E68E6293640B796A61A72AE9371A8ACFCF8464177688B2860EED`**；移除两个插入块后的重建件 `.tmp\stage\RESULT.reverted-D3.md` = **11,745 B / `456C3FD6E1776DA44B3A34ED9E4B9A5F1C55EB5953C1F55028C034B81E2D47D0`**，与改前副本**逐字节相等** |

**改动面的第二重证明（整树逐文件判等，不只 diff）**：`toolbox` 529 个 `.m` 全量清单与「批次 A 后」清单按路径逐条比对 ⇒ **diff_lines=1**，唯一 CHANGED 为 `toolbox/image/imnoise.m`（3,580 / `A6972D34…A0B5` → 3,752 / `A7339534…853C`），**无 ADDED、无 REMOVED**。新清单 `.tmp\stage\toolbox-tree-after-D3.tsv` = 54,163 B / LF 530 / `CB414E4512367329557D355428B632B5D5A3A9F384A125C33E706A55328C720F`。

**有意未做的（非遗漏）**：`RESULT.md` §7 未决项表格未改——授权范围仅 §4/§5，D3 的现行状态以 §4.1/§5.1 为准；`BATCH-A-RESULT.md` 未改——其 §1 过宽措辞以本文件 §3 的自纠为准，动它需另批。

## §13 本单文件三元组（bytes / LF / CR / sha256，读数 2026-12-10T19:31 前后）

| 文件 | bytes | LF | CR | sha256 |
|---|---|---|---|---|
| `toolbox\image\imnoise.m`（**改后**） | 3,752 | 112 | 0 | `A73395344CAEC764358C9734B7C9B900CC6F4D952CD2AE3B9497FE48809F853C` |
| `.tmp\stage\imnoise.before-D3.m`（改前副本） | 3,580 | 110 | 0 | `A6972D34DEFE99E7FC1C6CE6497B78C7280B65A26D15938E6DCF3E236188A0B5` |
| `docs\…\RESULT.md`（**追加后**） | 17,467 | 196 | 0 | `450E62ABDE11E68E6293640B796A61A72AE9371A8ACFCF8464177688B2860EED` |
| `.tmp\stage\RESULT.before-D3.md`（改前副本） | 11,745 | 136 | 0 | `456C3FD6E1776DA44B3A34ED9E4B9A5F1C55EB5953C1F55028C034B81E2D47D0` |
| `.tmp\stage\RESULT.reverted-D3.md`（复原重建件） | 11,745 | 136 | 0 | `456C3FD6E1776DA44B3A34ED9E4B9A5F1C55EB5953C1F55028C034B81E2D47D0` |
| `.tmp\stage\block41.md`（插入块 1） | 2,652 | 25 | 0 | `F46AAD1059D9B2D862F7ED00FF872B3E95E936094BF6E90F7CB59C238CE4FB57` |
| `.tmp\stage\block51.md`（插入块 2） | 3,070 | 35 | 0 | `E9BC3297A23AE12708CAEE7D68CD5D9522B29563739F323F2E4CEA87D6052CAB` |
| `.tmp\streams\tl_d3_after.stdout.txt` | 1,665 | 47 | 0 | `AA3CDC5B0A253F78208A1FE30FA5AB5FF1E805760F29B99E7A95CD933C496C30` |
| `.tmp\streams\tl_d3_after.stderr.txt` | 16 | 1 | 0 | `23B1600BD233D4CB62FB5043D3329E9F54A003A5717AF5400FF1A526581B93DF` |
| `.tmp\streams\tl_d3_after.exit.txt` | 2 | 1 | 0 | `9A271F2A916B0B6EE6CECB2426F0B3206EF074578BE55D9BC94F6F3FE3AB86AA`（`0\n`） |
| `.tmp\streams\tl_d3_after2.stdout.txt` | 1,665 | 47 | 0 | `AA3CDC5B0A253F78208A1FE30FA5AB5FF1E805760F29B99E7A95CD933C496C30`（同 sha） |

**另**：§7 的 `speckle` 发现按 Leader 19:25 指令**交 platform 定号，不并入本单**；本轮仍未修。

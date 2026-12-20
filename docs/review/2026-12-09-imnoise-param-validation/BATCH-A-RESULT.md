# imnoise 批次 A（收紧类）改动与复跑结果

执行者：toolbox-lead｜时间：2026-12-09 21:56–22:03｜任务：`TL-L7-IMNOISE-PARAM-VALIDATION`
被测 exe：`target\artifacts\tensorlab-filename-v2-BB986306-20261209-084436.exe`（180,847,104 B / `BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE`，mtime 2026-12-09T08:46:12.0724236+08:00）

**只改一个文件**：`toolbox\image\imnoise.m`

| 项 | 改前（备份 `raw\imnoise.m.before-batchA`） | 改后 |
|---|---|---|
| bytes | 1,226 | **3,580** |
| sha256 | `45C6E4D3D841DF67DE28F731348A41795F3357D196AD646DF5CC9A7E88A7F17C` | **`A6972D34DEFE99E7FC1C6CE6497B78C7280B65A26D15938E6DCF3E236188A0B5`** |
| LF / CR | 48 / 0 | 110 / 0 |

## §1 批次 A 实施了哪几项

| 项 | 实现位置 | 对齐 identifier |
|---|---|---|
| **C7** `I` 类型白名单 | 函数体首段：`isa(I,…)` 仅允许 `double/single/uint8/uint16/int16` | `MATLAB:imnoise:invalidType` |
| **D1** `type` 白名单 | `strcmpi` 判 gaussian / speckle / salt & pepper，其余（含非 char）报错 | `images:imnoise:unknownNoiseType` |
| **D4** 负方差 | `(is_gaussian || is_speckle) && b < 0` ⇒ 报错（salt & pepper 不使用 `b`，不拦） | `images:imnoise:invalidVariance` |
| **D7/G3** 密度范围 | salt & pepper 分支内 `d < 0 || d > 1` ⇒ 报错 | `images:imnoise:invalidNoiseDensity` |
| **G2/D5** 整型入参 | `uint8 → /255`、`uint16 → /65535`、`int16 → (x+32768)/65535` 进 [0,1] 域计算，末尾 `round` 后按原 class 回转 | 行为对齐（无 id） |

顺序依据（实测）：MATLAB 的校验顺序是 **I 类型 → 噪声类型 → 方差 → 密度**；`type` 大小写不敏感（C9 不动）。

### 为什么整型用 `/255` 而不是裸 `double(I)`（这决定 G2 是否真对齐）

MATLAB 侧 `imnoise(uint8 0..15,'gaussian')` 得 `max=99`，而 `imnoise(double 0..1,'gaussian')` 得 `max≈0.389`。
`0.389 × 255 ≈ 99` ⇒ MATLAB 是**先归一化到 [0,1] 加噪、再映射回原 class**，不是「在 0..255 域直接加噪」（后者 max 只会在 15 附近）。故本实现按 /255、/65535 归一化，末尾 `round` 回转。

## §2 能力前置探测（先测后写）

`.tmp\imnoise\TL_caps_imnoise.m` 1,139 B / LF 40 / CR 0 / `668D3089C3B5A1EDB6134D296A7D5D0E256B5EE95A4C0D33D24C287B2EF32089`，EXIT=0，stdout 223 B / `EA912C9A3B4BF2385F6F8AE2DA2F47D63DEABB96CFDCDC3C4F70307FA747B89E` / LF 11：

- `uint8([1.4 2.6 300 -5])` ⇒ `[1 3 255 0]`（饱和截断正常）
- `uint16(...)` ⇒ `[1 3 300 0]`；`int16(...)` ⇒ `[1 3 300 -5]`
- `round([1.4 2.5 -2.5])` ⇒ `[1 3 -3]`（远离零取整，与 MATLAB 一致）
- `isa` 三型全 1；`['…''' t '''.']` 拼接正常；`strcmpi` 三格 1/1/0

## §3 复跑（同一 exe、同一脚本十二格）

脚本 `.tmp\imnoise_verify\TL_imnoise_batchA_verify.m` 3,204 B / LF 103 / CR 0 / `6F01FF75309DF0C8BC296A9F8CBEF785277783BAEE1ABD7D13448C437410FB17`
流：stdout 1,104 B / LF 30 / CR 0 / `FD4FE54EEE3059BC2914D92CC99EA39B869BD4E561F60AC419879BDE967ACACC`；stderr 15 B（`[VM 4410.0 ms]`）/ `3ECAE5DC92D51C10B45A3BC7783338C4B3C0CF1B23968EE05C5AECD05A0C4BE6`；exit 2 B / `9A271F2A916B0B6EE6CECB2426F0B3206EF074578BE55D9BC94F6F3FE3AB86AA`（`0\n`）；MS=4,788

| 格 | 调用 | 改后实测 | MATLAB 真值 | 判定 |
|---|---|---|---|---|
| C1 | `imnoise(uint8,'bad')` | `ERR images:imnoise:unknownNoiseType` | `images:imnoise:unknownNoiseType` | **对齐** |
| C7 | `imnoise('abc','gaussian')` | `ERR MATLAB:imnoise:invalidType` | `MATLAB:imnoise:invalidType` | **对齐** |
| C8 | `imnoise(double,'gaussian',0,-0.01)` | `ERR images:imnoise:invalidVariance` | 同 id（error 非 warning） | **对齐** |
| D3/C4 | `imnoise(double,'salt & pepper',0)` | `NOERR changed=3` | `NOERR changed=0` | **未修（D3 单列待裁，见 §4）** |
| G2 | `imnoise(uint8 4×4,'gaussian')` | `NOERR class=uint8 size=[4 4] min=0 max=47` | `NOERR class=uint8 size=[4 4] min=0 max=99` | **结构对齐**（class/size 同；min/max 依赖 RNG，不可逐值比） |
| G3 | `imnoise(double,'salt & pepper',1.5)` | `ERR images:imnoise:invalidNoiseDensity` | 同 id | **对齐** |
| G4 | `imnoise(double,'gaussian','a')` | `ERR RunMat:ArgumentValidationClass` | `NOERR double [4 4]` | **未修（批次 B 等 CHAR 入口）** |
| C9 | `imnoise(double,'GAUSSIAN')` | `NOERR class=double size=[4 4] min=0 max=0.1986` | `NOERR` | **行为不变**（大小写不敏感仍成立） |
| N1 | `imnoise(double,'speckle',0.1)` | `NOERR class=double min=0 max=0.0573` | `NOERR` | 通过 |
| N2 | `imnoise(uint16 4×4,'gaussian')` | `NOERR class=uint16 min=0 max=61548` | 未采（本轮无 M 窗口） | 通过（class 保持） |
| N3 | `imnoise(int16 4×4,'gaussian')` | `NOERR class=int16 min=-32768 max=32219` | 未采 | 通过（class 保持） |
| N4 | `imnoise(double 0..1,'gaussian')` | `NOERR class=double min=0 max=0.1787` | `NOERR double [4 4]` | 通过 |

## §4 未修 / 未验（不许当已完成）

1. **D3 未修**：`imnoise(A,'salt & pepper',0)` 仍 `changed=3`，MATLAB `changed=0`。原因是 `a` 的常量默认值无法区分「未提供」与「显式 0」；多输入语法块**实测不支持**（见 `2026-12-09-spfun-fcn-check\PROBE-ARGS-MULTISYNTAX.md`），`nargin` 与 L7 规范冲突。**待用户裁；裁决前不得写任何形式的「D3 已修复」。**
2. **G4/D8 未动**：需 CHAR 入口落地后按批次 B 单独提交（放开校验，方向与 A 相反，**不得与 A 混提交**）。
3. **C9 的「逐字节不变」无法按字节验**：C9 走随机路径，两次运行数值必然不同。我按**行为不变**（`NOERR` + 同 class/size + 仍接受大写）交付，**不声称逐字节相同**。若要字节级对照，须先固定 RNG 种子，属另一件事。
4. **N2/N3 无 MATLAB 真值**：本轮未开 M 窗口，故 uint16/int16 的 class 保持只是「结构自洽」，**不是与 MATLAB 对齐的证明**。
5. 正式门禁（`toolbox_compare` image 段）未跑：属 platform 写入目标，须其给窗口。

## §5 顺带修掉的一个坑（记录）

`.tmp\imnoise\` 目录里先前放过一个多语法块探针文件，导致**该目录下的任何 TL 脚本在执行前整体失败**（`Error: unsupported function arguments-block kind`，stdout 0 B）。已把那批探针移入 `.tmp\imnoise\_quarantine\`，隔离后重跑正常。判据同前：**全格同时失败且 stdout 0 B ⇒ 先怀疑目录污染**。

## §6 原始 WARN 两格（`imnoise-abnormal-6 / -7`）的当前状态

任务单点名的两格是 `imnoise(A,'bad')` 与 `imnoise([],'gaussian')`，两者原本都只是 WARN（因 `matlab:false` 无真值）。现状：

| 格 | 用例原文 | 改后实测 | 是否已解决 |
|---|---|---|---|
| abnormal-6 | `J=imnoise(A,'bad');` | `ERR images:imnoise:unknownNoiseType` / `Unrecognized noise type: 'bad'.` | **已解决**（C1 格已对齐 MATLAB 真值） |
| abnormal-7 | `J=imnoise([],'gaussian');` | `NOERR class=double size=[0 0] numel=0` | **未定论：缺 MATLAB 真值** |

abnormal-7 的空图像族我逐格实测（脚本 `.tmp\imnoise_l7b\TL_imnoise_empty.m` 1,627 B / LF 52 / CR 0 / `FA037A7ED5F3DDBD2A0E9506041929F1F02751F3FCC9FE9EBCD13E72F25D61D1`；流 `.tmp\streams\imnoise_empty.stdout.txt` 440 B / LF 14 / CR 0 / `C37F2593601B083A78903C0C2824615E046E81D604B9DF4F6A7A26173E9FAC6D`），EXIT=0：

| 调用 | TL 实测 |
|---|---|
| `imnoise([], 'gaussian')` | `NOERR class=double size=[0 0] numel=0` |
| `imnoise([], 'salt & pepper')` | 同上 |
| `imnoise([], 'speckle')` | 同上 |
| `imnoise(zeros(0,0), 'gaussian')` | 同上 |
| `imnoise(uint8([]), 'gaussian')` | `NOERR class=uint8 size=[0 0] numel=0` |

**为什么不据此判缺陷**：报告里的 WARN 文案「TensorLab 接受了越界输入（未报错）」是 `matlab:false` 无真值时 runner 的兜底措辞，它**不包含「MATLAB 会报错」这一前提**。空输入本身很可能是 MATLAB 的合法输入（逐元素运算自然传播 `[]`）。若 MATLAB 同样返回 `[]`，则 abnormal-7 的 WARN 是**误报**、不是缺陷；若 MATLAB 报错，才需要补非空校验。

⇒ **abnormal-7 的定性等 MATLAB 真值**（已在申请 M 窗口：`imnoise([],'gaussian')`、`imnoise([],'salt & pepper')`、`imnoise([],'bad')`，采集 `class/size/numel` + warning + 报错 id/msg 原文）。真值到手前：**不写「已修复」，也不写「是缺陷」**。已备好 MATLAB 侧脚本 `.tmp\imnoise_l7b\ML_imnoise_empty.m`（八格：空族 5 + 非空锚点 2 + 非法类型 1）。

# `imnoise` 空图像族八格真值（MATLAB R2026a ↔ TensorLab 对称采集）

采集者：toolbox-lead｜窗口起止：**2026-12-09 22:20 → 22:24（+08:00）**（开始＝发出「开始」消息时刻；结束＝最后一次读盘取证时刻，实测 `22:24:07`）
MATLAB：`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -batch`（**未用** `bin\matlab.exe` 提权 stub）
TL exe：`target\artifacts\tensorlab-filename-v2-BB986306-20261209-084436.exe`（180,847,104 B / `BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE`）
窗口状态：跑前确认无 `tensorlab.exe` / `cargo` / `rustc` / `MATLAB` 进程；跑期间未构建、未 compare。

**本文件只交真值原文与对照，不做定性。** 定性（abnormal-7 是缺陷 / 是误报）按 Leader 条件 5 由 Leader 转呈用户裁定。

## §1 输入定义（两侧同一字面量，不用 `magic`）

```matlab
A = [16 2 3 13; 5 11 10 8; 9 7 6 12; 4 14 15 1] / 16;
```
理由：`magic` 若两侧实现不一致会污染锚点格（M7/T7），故锚点必须用字面量。

## §2 八格对照

MATLAB 每格**一次独立 `-batch`**（`ML_cell(k)`，k=1..8）；TL 侧一次运行跑八格（`TL_cell8.m`），格号一一对应。

| 格 | 表达式 | MATLAB 实测 | TL 实测 | 对照 |
|---|---|---|---|---|
| M1/T1 | `imnoise([], 'gaussian')` | `NOERR class=double size=[0 0] numel=0`，`WARN id=`（空）`WARN msg=`（空） | `NOERR class=double size=[0 0] numel=0` | **同** |
| M2/T2 | `imnoise([], 'salt & pepper')` | 同上（无 warning） | 同上 | **同** |
| M3/T3 | `imnoise([], 'bad')` | `ERR id=images:imnoise:unknownNoiseType`；msg=`无法识别的噪声类型: 'bad'。` | `ERR id=images:imnoise:unknownNoiseType`；msg=`Unrecognized noise type: 'bad'.` | **id 同，msg 文案不同（语言）** |
| M4/T4 | `imnoise([], 'speckle')` | `NOERR class=double size=[0 0] numel=0`（无 warning） | 同上 | **同** |
| M5/T5 | `imnoise(zeros(0,0), 'gaussian')` | `NOERR class=double size=[0 0] numel=0`（无 warning） | 同上 | **同** |
| M6/T6 | `imnoise(uint8([]), 'gaussian')` | `NOERR class=uint8 size=[0 0] numel=0`（无 warning） | 同上 | **同（class 保持 uint8）** |
| M7/T7 | `imnoise(A, 'gaussian')` | `NOERR class=double size=[4 4] numel=16`（无 warning） | `NOERR class=double size=[4 4] numel=16 min=0.072272 max=1.000000` | **结构同；数值随 RNG 不可逐值比** |
| M8/T8 | `imnoise(A, 'bad')` | `ERR id=images:imnoise:unknownNoiseType`；msg=`无法识别的噪声类型: 'bad'。` | 同 id；msg=`Unrecognized noise type: 'bad'.` | **id 同** |

**两条可直接读出的真值事实（不含定性）**：
1. MATLAB **接受空图像**：`[]`、`zeros(0,0)`、`uint8([])` 配三种合法噪声类型全部 `NOERR` 且返回**同 class 的空数组**，**不产生 warning**。
2. MATLAB 在空图像下**仍先校验噪声类型**：`imnoise([],'bad')` 报 `images:imnoise:unknownNoiseType`（而非因空而提前返回）。

## §3 编码与行尾（两处口径差异，别当成行为差异）

- MATLAB stdout：**UTF-8 + CRLF**。实测 `ml_cell3.stdout.txt` 的 msg 段十六进制为
  `E6 97 A0 E6 B3 95 E8 AF 86 E5 88 AB E7 9A 84 E5 99 AA E5 A3 B0 E7 B1 BB E5 9E 8B 3A 20 27 62 61 64 27 E3 80 82`
  ⇒ 严格 UTF-8 解码得「无法识别的噪声类型: 'bad'。」（若按 GBK 解码会得到乱码，**不要**据此说 MATLAB 输出乱码）。
- TL stdout：**LF**（`imnoise_cell8.stdout.txt` LF=19 / CR=0）。
- 行尾与文案语言差异**不构成行为差异**，判对齐以 `identifier + class + size + numel + 是否报错/是否 warning` 为准。

## §4 附件三元组（bytes + sha256 + LF/CR，行数口径 B＝数 0x0A）

### MATLAB 侧（每格 stdout 均 > 0 B；stderr 全 0 B；exit 全为 `0\n`，sha `9A271F2A916B0B6EE6CECB2426F0B3206EF074578BE55D9BC94F6F3FE3AB86AA`）

| 文件 | bytes | sha256 | LF | CR |
|---|---|---|---|---|
| `.tmp\streams\ml_cell1.stdout.txt` | 109 | `FE0A18842DDAA9742E51B96B9078A553BFD35BEC05D3821D6A5E1DD03162362B` | 5 | 5 |
| `.tmp\streams\ml_cell2.stdout.txt` | 114 | `6AC95D1A06D1E0E6ACF412248843DA85A103730959C71B23383A2824B38F80E5` | 5 | 5 |
| `.tmp\streams\ml_cell3.stdout.txt` | 125 | `3DDE1338B6F550295910130848D7F5CBE54E905FD693AFC9F1E74D23A1F2E5BD` | 4 | 4 |
| `.tmp\streams\ml_cell4.stdout.txt` | 108 | `A4F092DC8B7D5FB8E82B209C9A4131669909E4580D9A414759616EAA398BD13F` | 5 | 5 |
| `.tmp\streams\ml_cell5.stdout.txt` | 117 | `890DE98D3BFEAC40C9AE3802EE3604ABBDD1D25CE55DFC47822F21055A962F92` | 5 | 5 |
| `.tmp\streams\ml_cell6.stdout.txt` | 115 | `686C0E90A37D5E8DB71AB97D0DC4CA9BF481B62DC8C714514774CA6C4EB4EA3B` | 5 | 5 |
| `.tmp\streams\ml_cell7.stdout.txt` | 109 | `ECB8DC7177755704E0259573A851897914FBAD2EFF4DB28A39038CF8259AD76E` | 5 | 5 |
| `.tmp\streams\ml_cell8.stdout.txt` | 124 | `A971FEDEB7D9268D7C57B531C48701D31E9A6FF3839B1583DB531A798F9CBFB0` | 4 | 4 |

（`ml_cell1..8.stderr.txt` 均 **0 B**，sha `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855`；`ml_cell1..8.exit.txt` 均 2 B / LF 1 / CR 0 / `9A271F2A…3AB86AA`。）

### TL 侧

| 文件 | bytes | sha256 | LF | CR |
|---|---|---|---|---|
| `.tmp\streams\imnoise_cell8.stdout.txt` | 724 | `AA1FED6F282DE02EC1588B17A2BBCE0289EFA8C131E12FC26411243E76DBF6D6` | 19 | 0 |
| `.tmp\streams\imnoise_cell8.stderr.txt` | 15 | `157C714FFB84626E3FDEBA23DA460EA925582054C2B7A3CF0552FE0421E0D51A` | 1 | 0 |
| `.tmp\streams\imnoise_cell8.exit.txt` | 2 | `9A271F2A916B0B6EE6CECB2426F0B3206EF074578BE55D9BC94F6F3FE3AB86AA` | 1 | 0 |

### 脚本

| 文件 | bytes | sha256 | LF | CR |
|---|---|---|---|---|
| `.tmp\imnoise_l7b\ml\ML_cell.m` | 1,657 | `707B21E5C18B71FD1AC52E744166CEB12E1C9FC357552C369FCFC4CA0952C9D1` | 47 | 0 |
| `.tmp\imnoise_l7b\TL_cell8.m` | 2,321 | `746C55D716365EE81F66BC5EBCE8198431862F820AF2D3BF9DCFE0E055D3C882` | 68 | 0 |

## §5 途中一次目录污染（第三例，记录备查）

第一次跑 TL 八格失败：`EXIT=1`、**stdout 0 B**、stderr `Error: undefined variable 'lastwarn'`。
原因：我把 `ML_cell.m`（内含 `lastwarn`，TL 无此内置）与 TL 脚本**放在同一目录** `.tmp\imnoise_l7b\`，TL 执行前解析整目录 ⇒ 整次失败。
处置：MATLAB 侧脚本移入子目录 `.tmp\imnoise_l7b\ml\`，重跑即通（724 B stdout）。
⇒ 再次印证既定判据：**整次失败 + stdout 0 B ⇒ 先怀疑目录污染**；两侧脚本必须分目录放。

## §6 与任务单第二格的对应

任务单 `imnoise-abnormal-7` = `J=imnoise([],'gaussian');`，本文件 M1/T1 即该格。
真值事实：**MATLAB 该调用 `NOERR`、返回 `[0 0]` 空 double、无 warning；TL 同。**
定性不在本文件内给出（见抬头）。

## §7 修前 / 修后 / MATLAB 三方逐格（同一 exe，只换 `imnoise.m`）

修前件从 git 取回（`imnoise.m` 是 TRACKED）：`.tmp\imnoise_l7b\before\imnoise.m` = **1,226 B / LF 48 / CR 0 / `45C6E4D3D841DF67DE28F731348A41795F3357D196AD646DF5CC9A7E88A7F17C`**（与 `raw\imnoise.m.before-batchA` 逐字段相同）；驱动 `.tmp\imnoise_l7b\TL_before8.m`（2,380 B），`addpath` 该目录后跑同八格，流 `.tmp\streams\imnoise_before8.stdout.txt` = **690 B / LF 18 / CR 0**（全套三元组见 §7.2）。**该次 addpath 生效已由行为自证**（B3/B8 为修前静默，见下表）。

| 格 | 表达式 | **修前 TL** | **修后 TL** | MATLAB | 结论 |
|---|---|---|---|---|---|
| 1 | `imnoise([],'gaussian')` | `NOERR double [0 0]` | `NOERR double [0 0]` | 同 | **修前修后都与 MATLAB 同** |
| 2 | `imnoise([],'salt & pepper')` | `NOERR double [0 0]` | 同 | 同 | 同 |
| 3 | `imnoise([],'bad')` | **`NOERR double [0 0]`（静默）** | **`ERR images:imnoise:unknownNoiseType`** | `ERR images:imnoise:unknownNoiseType` | **本轮修复项，对齐** |
| 4 | `imnoise([],'speckle')` | `NOERR double [0 0]` | 同 | 同 | 同 |
| 5 | `imnoise(zeros(0,0),'gaussian')` | `NOERR double [0 0]` | 同 | 同 | 同 |
| 6 | `imnoise(uint8([]),'gaussian')` | **`ERR id=plus` / `integer arrays can only be combined with scalar double values`** | **`NOERR uint8 [0 0]`** | `NOERR uint8 [0 0]` | **G2 归一化的连带修复，对齐** |
| 7 | `imnoise(A,'gaussian')` | `NOERR double [4 4] min=0.072272 max=1.000000` | **同（逐位相同）** | `NOERR double [4 4]` | **锚点未回归** |
| 8 | `imnoise(A,'bad')` | **`NOERR double [4 4]`（静默）** | **`ERR images:imnoise:unknownNoiseType`** | `ERR images:imnoise:unknownNoiseType` | **任务单 abnormal-6，真修复** |

**从这张表能读出的事实**：
- 任务单点名的两格里，**只有第 8 格（`imnoise(A,'bad')`）是缺陷**（修前静默成功，MATLAB 报错），修后已对齐；
- **第 1 格（`imnoise([],'gaussian')`）修前修后都与 MATLAB 一致**，本轮改动没有触及它，也没有把它改坏；
- 第 6 格是本轮 G2 整型归一化的**连带修复**：修前任何非标量 `uint8` 输入都会在 `plus` 处失败（`integer arrays can only be combined with scalar double values`），修后与 MATLAB 一致；
- 第 7 格 min/max 在修前/修后**逐位相同**（`0.072272` / `1.000000`）⇒ 同一 exe 内随机路径可复现（这是observed fact；是否跨构建可复现未测，不作结论）。

### §7.2 修前八格全套三元组

| 文件 | bytes | sha256 | LF | CR |
|---|---|---|---|---|
| `.tmp\streams\imnoise_before8.stdout.txt` | 690 | `A6B354C6E09C9B3752A41E7D0154764586CE0DF941E7CEA642558C5B54B4563E` | 18 | 0 |
| `.tmp\streams\imnoise_before8.stderr.txt` | 15 | `6AF2CEF59EDBCECC0563D31B1A40F33055103803678BA013969550EAF5A72C64` | 1 | 0 |
| `.tmp\streams\imnoise_before8.exit.txt` | 2 | `9A271F2A916B0B6EE6CECB2426F0B3206EF074578BE55D9BC94F6F3FE3AB86AA` | 1 | 0 |
| `.tmp\imnoise_l7b\TL_before8.m`（修前驱动） | 2,380 | `AD9F3432642F6C95853C072921BC29D073FDB1003F7430D46A6187CD7F44AFD5` | 69 | 0 |
| `.tmp\imnoise_l7b\before\imnoise.m`（git HEAD 版） | 1,226 | `45C6E4D3D841DF67DE28F731348A41795F3357D196AD646DF5CC9A7E88A7F17C` | 48 | 0 |



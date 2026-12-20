# K65 实例消解登记 + 新坑条候选（两侧脚本必须分目录）

整理者：toolbox-lead｜时间：2026-12-09 22:29
来源：`docs\review\2026-12-09-imnoise-param-validation\EMPTY-IMAGE-TRUTH.md` §7 三方逐格；本文件只整理登记与坑条，不改 `gaps.md`、不自起编号。

---

# 一、K65 项下登记：一个实例已消除，K65 本身未修

**挂靠项**：K65（TL 内部口径矛盾：MATLAB `MATLAB:mixedClasses` ↔ TL 裸 `plus`）
**登记句式（建议 gaps.md 原文照此，不要改写）**：

> **K65 的一个实例已由 imnoise 侧改动消除，K65 本身未修。**

## 1.1 现象（修前，实测）

`imnoise(uint8([]), 'gaussian')` 在修前 `imnoise.m` 上：

```
CELL=B6 expr=imnoise(uint8([]),'gaussian')
  ERR id=plus
  msg=integer arrays can only be combined with scalar double values
```

同一时刻 MATLAB R2026a 对同一格：`NOERR class=uint8 size=[0 0] numel=0`（无 warning）。

## 1.2 最小复现

```
# 修前 m（从 git 取回，imnoise.m 是 TRACKED）
git show HEAD:toolbox/image/imnoise.m > <tmp>\before\imnoise.m
# 驱动（addpath 到该目录）
<tl-exe> run <tmp>\TL_before8.m      # 只看 B6 格
```
- 修前件：1,226 B / LF 48 / CR 0 / `45C6E4D3D841DF67DE28F731348A41795F3357D196AD646DF5CC9A7E88A7F17C`
- 驱动：`.tmp\imnoise_l7b\TL_before8.m` 2,380 B / LF 69 / CR 0 / `AD9F3432642F6C95853C072921BC29D073FDB1003F7430D46A6187CD7F44AFD5`
- 证据流：`.tmp\streams\imnoise_before8.stdout.txt` 690 B / LF 18 / CR 0 / `A6B354C6E09C9B3752A41E7D0154764586CE0DF941E7CEA642558C5B54B4563E`

## 1.3 修后（同一 exe，只换 m）

```
CELL=T6 expr=imnoise(uint8([]),'gaussian')
  NOERR class=uint8 size=[0 0] numel=0
```
与 MATLAB 一致。证据流：`.tmp\streams\imnoise_cell8.stdout.txt` 724 B / LF 19 / CR 0 / `AA1FED6F282DE02EC1588B17A2BBCE0289EFA8C131E12FC26411243E76DBF6D6`。

## 1.4 边界（何时会 / 何时不会发生）

| 情形 | 修前是否触发裸 `plus` | 说明 |
|---|---|---|
| 整数类（uint8/uint16/int16）**非标量**入参参与 double 常量运算 | **会** | 本轮实例即此类：`uint8` 数组与 double 系数逐一相加 |
| 整数类 + **标量** double | **不会** | 早前 G6 实测：`uint8 2 3` 正常；TL 允许整数数组与标量 double 混算 |
| 全 double 入参 | **不会** | 不涉及整数提升路径 |

⇒ **触发面 = 「整数数组 × 非标量 double」这一组合**，与本轮 G2 的归一化改动正交：本次是让 imnoise 内部先归一到 double 域、末尾回转，从而**绕开了**该组合，而**不是**修好了 `plus` 的诊断口径。裸 identifier 现象在其它仍做同类混算的函数里照旧。

## 1.5 不得据本条关 K65 的理由

本条消除的是**一个调用路径上的实例**，K65 的根因（整数与 double 混算时 TL 报裸 `plus` 而 MATLAB 报 `MATLAB:mixedClasses`）**未动**，其它函数仍可复现。若拿本条把 K65 标成已解决，会把「一个实例消失」误读成「根因修复」。

---

# 二、新坑条候选（交 platform 定号，我不自起号）

**候选标题**：TL 执行前预解析**函数文件** ⇒ 目录内混入一个含 TL 无内置的 `.m` **函数文件**，会让**整次运行失败且 stdout 0 B**（两侧脚本必须分目录）

## 2.0 断点记录：本条第一版机制描述**已被实跑否证并改写**

第一版我按印象写成「目录里**任何** `.m` 都会污染」，并据此写了最小复现。实跑结果是：
- 污染源写成**脚本** `[msg,id]=lastwarn;`（无 `function` 头）⇒ `EXIT=0`、stdout **25 B**，**不触发**；
- 同一内容改成**函数文件** `function y=x(k) … lastwarn … end` ⇒ `EXIT=1`、stdout **0 B**、stderr `Error: undefined variable 'lastwarn'`，**触发**。

⇒ 触发条件是「目录内存在 TL 无法解析的**函数文件**」，**不是**「任何 `.m`」。以下以实测为准。

## 2.1 现象

TL 在开始执行脚本前，会解析脚本所在目录（以及 `addpath` 目录）内的函数文件。目录里只要存在**一个**它处理不了的东西——多语法 `arguments` 块、或引用了它没有的内置（如 `lastwarn`）——**整次运行在执行前失败，stdout 为 0 B**，stderr 只有一行与该脚本本身无关的错误。

## 2.2 三个实证（同一轮内三次咬到）

| # | 情形 | 表现 |
|---|---|---|
| 1 | 四个 `arguments` 语法变体（均为**函数文件**）放同一目录 | **全部变体同时失败**，`Error: unsupported function arguments-block kind`，stdout 0 B |
| 2 | `.tmp\imnoise\` 残留 `probe_args_ms.m`（多语法块**函数文件**），此后任何在该目录跑的 TL 脚本 | `unsupported function arguments-block kind`，stdout 0 B；移入 `_quarantine\` 后即通（223 B stdout） |
| 3 | `.tmp\imnoise_l7b\` 内混放 MATLAB 侧 `ML_cell.m`（**函数文件** `function ML_cell(k)`，体内 `lastwarn`），与 TL 脚本同目录 | `EXIT=1`、stdout **0 B**、stderr `Error: undefined variable 'lastwarn'`；把 MATLAB 脚本移入 `.tmp\imnoise_l7b\ml\` 后同一 TL 脚本即通（724 B stdout） |

## 2.3 最小复现（第 3 例，已实跑，四组对照）

被测脚本 `t.m`（自身完全合法）`.tmp\pit_repro\t.m` = 136 B / LF 5 / CR 0 / `A3E578C1B1CA68122CCA9D508D7D7D0EA41B457B76E581C3F850ACCB5434C697`：

```matlab
fprintf('T_OK hello\n');
y = 1 + 2;
fprintf('T_OK y=%d\n', y);
fprintf('DONE\n');
```

| 目录内污染源 | 运行结果 | 流文件（`.tmp\streams\`） |
|---|---|---|
| 无（干净） | `EXIT=0`，stdout **25 B** / LF 3 / `C3962327AE8EF32B1D5265A91C1B494A2DD14B8DDB5F2B53B862859A0FA11AC2` | `pit_clean.*` |
| `x.m` = **脚本** `[msg,id]=lastwarn;` | `EXIT=0`，stdout **25 B**（同 sha）⇒ **不触发** | `pit_dirty.*` |
| `x.m` = **函数文件** `function y=x(k) … lastwarn … end` | `EXIT=1`，stdout **0 B**，stderr 50 B / LF 2 / `95C6A9F8526DC41CF602674491CCD537BD7B906628BC5DAB65EDDDE637762234`（`Error: undefined variable 'lastwarn'`） | `pit_dirty_fn.*` |
| 删掉 `x.m` 再跑 | `EXIT=0`，stdout **25 B**（同 sha）⇒ 恢复 | `pit_clean2.*` |

两次干净态 stdout 同 sha（`C3962327…11AC2`）；stderr 各 13 B 但 sha 不同（`EC7825CE…` / `4EA7FEE7…` / `CA380828…`）——那是 `[VM n ms]` 耗时不同所致，**同长不同 sha 属正常，整行字节不可作判据**。

> **判据：同 sha256 才是同内容；size 相同既不能证明内容相同，也不能证明内容不同。** 三例：干净态三次 stderr 均 13 B 而 sha 各异，差异仅来自 `[VM n ms]` 计时，无行为含义 ⇒ 字节长度不可作等价性判据，只有摘要可以。

**本判据由 Leader 于 22:32 下发，适用范围：全组所有产物（不限于本文件）。**

## 2.4 判据（分诊顺序，别搞反）

**整次失败 + stdout 0 B ⇒ 先怀疑目录污染，不要先怀疑语言特性/不支持该语法。**
下一步动作固定为：把被测脚本移到**只含它自己**的干净目录重跑。

## 2.5 纪律

1. **TL 侧与 MATLAB 侧脚本必须分目录**（本轮把 MATLAB 脚本放进 `ml\` 子目录即解决）；
2. **探测类脚本一个变体一个目录**，跑完即清或移入 `_quarantine\`；
3. 任何「整次失败 + stdout 0 B」的结论，在排除目录污染之前**不得**写成「TL 不支持某特性」。

## 2.6 边界

- 只覆盖「执行前预解析**函数文件**」这一机制；**同目录的纯脚本文件不会触发**（已实测，见 §2.3）。
- 单文件自身语法错误会呈现相同表象（整次失败 + stdout 0 B），故必须用「移到干净目录重跑」做分诊，不能仅凭 stderr 一行判定。
- 与 K13/K14（目录级解析污染）同族，但本条的新增点是：**污染源不必是同语种脚本**——一个 MATLAB 专用内置名（`lastwarn`）就足够让整目录失效。

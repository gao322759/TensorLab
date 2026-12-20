# K2 第二面：标量索引读路径修复（`x(1,1)` / `x(end)` / `Bool` / `Complex` / `char`）

> 状态：**改后实测完成**（改前取证 + 代码改动 + 单窗口构建 + 60 条改后矩阵 + 3 条下游 canary 全部落盘）。
> 剩余 `【待执行】` 仅单测与分层门，按 Leader 指令排在 `runtime-lead` 的 13+23 格之后，**不预填、不推测**（坑 40：被测对象在度量期间会变，构建中不取 target 指纹）。
> 被测 exe 指认：改前 `614F2B43F23AB873029253778D60CF1874BBFB738297CCB714EFBD19CEFEA457`（180,756,480 B / 2026-12-07 21:11:12），改后 `3EFAC5A29848FA63A35E6081B3DFFACE765333BD201AD084BB272C64825FC366`（180,771,840 B / 2026-12-08 05:35:16）。

## 0 一句话

`x = 5; x(end)` / `x = 5; x(1,1)` / `b = true; b(1)` / `z = 1+2i; z(1)` / `s = 'abc'; s(1)` 五种标量读形态在 TL 上一律报错，
MATLAB R2026a 侧全部有正常结果。根因是**四个非张量标量变体（`Num` / `Bool` / `Complex` / `CharArray`）没有索引 arm**，
在 `Instr::IndexSliceExpr` 的 `_ => numeric` 与 `perform_indexing` 的 `_ =>` 兜底里被吞掉。

## 1 现象

| 形态 | TL 改前原文 | MATLAB R2026a |
|---|---|---|
| `x = 5; x(end)` | `Error (line 2): Index out of bounds` | `5` |
| `x = 5; x(1,1)` | `Error (line 2): Slicing only supported on tensors` | `5` |
| `b = true; b(1)` | `Error (line 2): Cannot index value of type Bool(true)` | `logical 1` |
| `z = 1+2i; z(1)` | `Error (line 2): Cannot index value of type Complex(1.0, 2.0)` | `1+2i` |
| `s = 'abc'; s(1)` | `Error (line 2): Cannot index value of type CharArray(CharArray { data: ['a', 'b', 'c'], shape: [1, 3], rows: 1, cols: 3 })` | `'a'` |

## 2 最小复现集（同树同 exe）

- 受验 exe（改前）：`F:\软件开发\TensorLab\target\debug\tensorlab.exe` = `614F2B43F23AB873029253778D60CF1874BBFB738297CCB714EFBD19CEFEA457` / 180,756,480 B / `2026-12-07 21:11:12`；
  其冻结副本 `F:\软件开发\TensorLab\target\artifacts\tensorlab-printfg-614f2b43-20261207-211112.exe` 三元组实测完全相同（sha256 / bytes / mtime 逐项相等）。
- 用例目录：`.tmp\k2index\cases\`（24 条）、`.tmp\k2index\cases2\`（15 条路径探针）、`.tmp\k2index\cases3\`（8 条类型探针）、`.tmp\k2index\cases4\`（13 条放宽反证，Leader 03:25 附加条件③指定），共 **60 条**（24+15+8+13=60）。
- 运行器：`.tmp\k2index\Invoke-K2Cases.ps1 -Exe <path> -Tag before|after`（单目录）；
  此后新增 `.tmp\k2index\Invoke-K2All.ps1 -Exe <path> -Tag <tag>`（三目录一次跑完，个案 stdout / stderr / exit 分别落盘 + 一份 SUMMARY，SUMMARY 头记录被测 exe 的 sha256 / bytes / mtime）。每条用例 `exe run "<case>.m"`。
- **改前有三个批次，互为独立复算**：

| 批次 | 时间 | 覆盖 | 被测 exe | 落盘 |
|---|---|---|---|---|
| `before` | 2026-12-08 03:18:10 | 24 条（`cases\`） | `target\debug\tensorlab.exe`（sha256 `614F2B43…CEFEA457`） | `.tmp\k2index\res_before\`（49 个文件 = 24×2 + SUMMARY） |
| `before2` | 2026-12-08 03:41:13 | 47 条（`cases\`+`cases2\`+`cases3\`） | 冻结副本 `tensorlab-printfg-614f2b43-20261207-211112.exe`（sha256 `614F2B43…CEFEA457` / 180,756,480 B / 21:11:12） | `.tmp\k2index\res_before2\`（95 个文件 = 47×2 + SUMMARY） |
| **`before3`（改前基线，以它为准）** | 2026-12-08 04:05:11 | **60 条（四目录全覆盖）** | 同一冻结副本（同上三元组） | `.tmp\k2index\res_before3\`（121 个文件 = 60×2 + SUMMARY） |

  **为什么要跑 `before2`**：`cases2\`（15 条路径探针）与 `cases3\`（8 条类型探针）此前是临时手跑，**原始 stdout/stderr 从未落盘**，只有结论被抄进对话。改前侧若没有原文件，就无法与改后逐条对账。`before2` 用与被测 live exe 三元组完全相同的冻结副本，一次跑完 47 条，把改前侧的 23 条补齐为文件证据。
  **为什么要跑 `before3`**：Leader 03:25 附加条件③要求「改点 B 放宽必须带反证」，点名了 `x=[1 2 3]; x(1,1)`、`A(1,1)`、`x=[]; x(1,1)`、3 维数组。这 4 类在原 47 条里只有 `A(1,1)`（c02）有基线，其余没有 ⇒ 新建 `cases4\` 13 条，用同一冻结副本跑出改前侧，与改后同批对照。
  **交叉核对（可复算，两次）**：
  - `before` vs `before2`：24 条重合用例剔除 `[VM xx.x ms]` 计时行后 stdout+stderr 全等，**SAME=14 / STILL-FAIL=10 / REGRESSION=0 / CHANGED-ERR=0**（14+10=24）。
  - `before2` vs `before3`：47 条重合用例 **SAME=26 / STILL-FAIL=21 / REGRESSION=0 / CHANGED-ERR=0 / ONLY-B=13**（26+21=47，13 即新加的 `cases4\`）。
  - ⇒ 同一二进制三次独立运行结果稳定，`before3` 的 60 条可直接当作改前基线；脚本 `.tmp\k2index\Compare-K2Batches.ps1` 已用上述两次核对自测。
- **另有 1 个独立小批（不进 60 条主账）**：`.tmp\k2index\cases5\`（3 条下游 canary：`fmincon`/`lsqlin`/`mle` 标量入参），批次 `down_before`（2026-12-08 04:27:46，同一冻结副本），用途见 §10a。
- **改后批次**：`after`（2026-12-08 05:37:27，exe `3EFAC5A2…FC366`），同一棵树、同一 60 条、同一 runner（`Invoke-K2All.ps1 -Tag after`），落盘 `.tmp\k2index\res_after\`；对照报告 `compare_before3_vs_after.md`。
- **下游小批改后**：`down_after`（2026-12-08 05:39:49，同一 exe），3 条，落盘 `res_down_after\`；对照见 `.tmp\k2index\compare_down_manual.md`（3/3 输出不变，仅 VM 计时行不同）。**`Compare-K2Batches.ps1` 的 case 清单写死四个主账目录、不认 `cases5\`**，直接跑它会得到 `ONLY-B=60` 的空对空结果——那份机器产物 `compare_down_before_vs_down_after.md` 已作废、仅留作"工具覆盖不全"的证据，不作判据。

## 3 真实输出（改前 / 改后对照）

**【改后实测完成】** 2026-12-08 05:37:27，被测 exe `target\debug\tensorlab.exe` = **180,771,840 B / 2026-12-08 05:35:16 / `3EFAC5A29848FA63A35E6081B3DFFACE765333BD201AD084BB272C64825FC366`**（下文一律以该 sha 指认，不再称"新 exe"）。60 条一次跑完，逐条 out/err 落盘 `.tmp\k2index\res_after\`，摘要 `after_SUMMARY.txt` 头自记同一三元组。

对照对象：`.tmp\k2index\res_before3\`（同树、改前冻结 exe `614F2B43…FEA457` / 180,756,480 B / 21:11:12 的同内容副本），分类器 `Compare-K2Batches.ps1 -TagA before3 -TagB after`，报告 `.tmp\k2index\compare_before3_vs_after.md`。

**分类计数**：SAME=33 / **FIXED=11** / **REGRESSION=0** / STILL-FAIL=15 / CHANGED-ERR=1 / ONLY-A=0 / ONLY-B=0

**自核等式（三条，逐条写出来）**

1. 七桶求和：`33 + 11 + 0 + 15 + 1 + 0 + 0 = 60` ✓
2. 按「改前通过与否」二分：改前通过 `33` + 改前失败 `27`（= FIXED 11 + 仍失败 16）= `60` ✓
3. 按「改后通过与否」二分：改后通过 `44`（= SAME 33 + FIXED 11）+ 改后失败 `16`（= STILL-FAIL 15 + CHANGED-ERR 1）= `60` ✓

> **口径说明（Leader 要的三组数怎么对到 60）**：`REGRESSION=0`、`FIXED=11`、`UNCHANGED-FAIL=16`（= STILL-FAIL 15 + CHANGED-ERR 1，两者都是「改前错、改后仍错」，只是 r13 的文案变了）。这三者只覆盖**改前就失败的那 27 条**，`0 + 11 + 16 = 27` ✓，**不等于 60**；差出的 33 条是「改前过、改后也过」（SAME）。所以凑满 60 的等式是 `33 + 27 = 60`，不是 `REGRESSION+FIXED+UNCHANGED-FAIL = 60`。这一条如果不写清，下一轮复核会拿 27 去对 60 然后判我漏报。

**FIXED 11 条（逐条给改前报错原文 → 改后 exit/stdout）**

| case | 表达式 | 改前 exit / 原文 | 改后 exit | 改后 stdout | 值是否正确（MATLAB 语义） |
|---|---|---|---|---|---|
| c06_get_end_single | `x=7; disp(x(end))` | 1 / `Error (line 2): Index out of bounds` | 0 | `7` | ✓ |
| s02_scalar_end | `x=5; disp(x(end))` | 1 / 同上 | 0 | `5` | ✓ |
| s01_scalar_x11 | `x=5; disp(x(1,1))` | 1 / `Slicing only supported on tensors` | 0 | `5` | ✓ |
| p01_scalar_end | `x=5; disp(x(end))` | 1 / `Index out of bounds` | 0 | `5` | ✓ |
| p04_scalar_end_1 | `x=5; disp(x(end,1))` | 1 / `Index out of bounds` | 0 | `5` | ✓ |
| p07_scalar_11 | `x=5; disp(x(1,1))` | 1 / `Slicing only supported on tensors` | 0 | `5` | ✓ |
| s05_bool_b1 | `b=true; disp(b(1))` | 1 / `Cannot index value of type Bool(true)` | 0 | `logical 1` | 值 ✓；显示形态见 §6「诚实登记 C」 |
| s06_complex_z1 | `z=1+2i; disp(z(1))` | 1 / `Cannot index value of type Complex(1.0, 2.0)` | 0 | `1 2` | 值 ✓（实部虚部）；显示形态见 §6「诚实登记 C」 |
| s10_char_s1 | `s='abc'; disp(s(1))` | 1 / `Cannot index value of type CharArray(…data: ['a','b','c']…)` | 0 | `a` | ✓ |
| q04_logical_end | `b=true; disp(b(end))` | 1 / `Index out of bounds` | 0 | `1` | 值 ✓；显示形态见 §6「诚实登记 C」 |
| q05_complex_end | `z=1+2i; disp(z(end))` | 1 / `Index out of bounds` | 0 | `1+2i` | 值 ✓；显示形态见 §6「诚实登记 C」 |

改前原文出处：`.tmp\k2index\res_before3\before3_<case>.err.txt`；改后：`res_after\after_<case>.{out,err}.txt`。**改后 stderr 只剩 `[VM xx.x ms]` 计时行，无任何 `Error`** —— 这是"不是靠吞错误过关"的证据。

**REGRESSION = 0**：改前 exit 0 且改后 exit≠0 的条目 **一条都没有**。三个防过头对照（`x(1,2)` / `x(2,2)` / `x(0)`）全部仍在改前那一档，见 §5c。

**STILL-FAIL 15 条 + CHANGED-ERR 1 条（改后仍失败，逐条归属）**

| 条目 | 改后原文 | 归属 | 备注 |
|---|---|---|---|
| c07_get_empty | `Index 1 out of bounds (1 to 0)` | C 类 | 与改前逐字相同 |
| c08_get_oob | `Index 4 out of bounds (1 to 3)` | C 类 | 与改前逐字相同 |
| s03_scalar_x2 | `Slicing only supported on tensors` | C 类 | 与改前逐字相同 |
| s11_char_scolon | `Slicing only supported on tensors` | **D2 另单** | 改前改后**逐字相同**（`s='abc'; s(:)` 走切片路径，不在本单改的 read arm 上），本单未动它 |
| p12_char_range / p13_char_empty / p14_char_end | `Slicing only supported on tensors` | D2 另单 | char 切片三连，本单未放行 |
| q06_char_end | `Slicing only supported on tensors` | D2 另单 | 同上 |
| p15_scalar_end_minus1 | `Index out of bounds` | 改前既有缺口 | `x=5; x(end-1)`；MATLAB 报「Index must not exceed 1」，属越界报错族，**本单未改** |
| r04_empty_e11 | `Row index 1 out of bounds (1 to 0)` | 改前既有（越界族） | 措辞与 MATLAB 不同，C 类 |
| r08_scalar_12 | `Slicing only supported on tensors` | **防过头对照** | 改前改后逐字相同 ✓ |
| r09_scalar_22 | `Slicing only supported on tensors` | **防过头对照** | 改前改后逐字相同 ✓ |
| r10_scalar_0 | `Index out of bounds` | **防过头对照** | 改前改后逐字相同 ✓ |
| r11_scalar_frac | `Unsupported index type: expected numeric scalar, got Num(1.5)` | 第 4 处 Debug 串泄漏 | 改前改后逐字相同，**未修**（§6） |
| q08_struct_end | `Undefined variable: t` | 废用例 | 我自己的坏用例，不计账 |
| **r13_char_ab_11** | 改前 `Cannot index value of type CharArray(CharArray { data: ['a','b'], shape: [1,2], rows: 1, cols: 2 })` → 改后 `Slicing only supported on tensors` | **D2（Leader 04:34 裁定并入）** | 详见 §5c 诚实登记 B |

## 4 15 条路径定位探针（改前，用于把三条路径分离）

| 探针 | 表达式 | 改前 | 走向 |
|---|---|---|---|
| p01 | `x=5; x(end)` | `Index out of bounds` | IndexSliceExpr（含 end） |
| p02 | `x=5; x(1:end)` | `5` | 表达式范围路径 |
| p03 | `x=5; x(end:end)` | `5` | 表达式范围路径 |
| p04 | `x=5; x(end,1)` | `Index out of bounds` | IndexSliceExpr |
| p05 | `x=5; x([])` | `0 0` | 切片路径 |
| p06 | `x=5; x(:)` | `5` | 切片路径 |
| p07 | `x=5; x(1,1)` | `Slicing only supported on tensors` | Instr::Index |
| p08 | `x=5; x(:,:)` | `5` | 切片路径 |
| p09 | `x=5; x(1:1)` | `5` | 表达式范围路径 |
| p10 | `b=true; b(:)` | `logical` | 切片路径 |
| p11 | `z=1+2i; z(:)` | `1` | 切片路径 |
| p12 | `s='abc'; s(1:2)` | `Slicing only supported on tensors` | 切片路径（char 无 arm） |
| p13 | `s='abc'; s([])` | `Slicing only supported on tensors` | 切片路径（char 无 arm） |
| p14 | `s='abc'; s(end)` | `Slicing only supported on tensors` | 切片路径（char 无 arm） |
| p15 | `x=5; x(end-1)` | `Index out of bounds` | IndexSliceExpr |

上表每一格的改前原文均可在 `.tmp\k2index\res_before2\before2_p01_scalar_end.err.txt` … `before2_p15_scalar_end_minus1.err.txt` 逐条查到（此前只有结论、无原文件，`before2` 批次补齐）。

**改后同一 15 条**（exe `3EFAC5A2…FC366`，`.tmp\k2index\res_after\after_p*.{out,err}.txt`）：

| 探针 | 表达式 | 改后 exit | 改后原文 | 与改前比 |
|---|---|---|---|---|
| p01 | `x=5; x(end)` | 0 | `5` | **FIXED**（改前 `Index out of bounds`） |
| p02 | `x=5; x(1:end)` | 0 | `5` | 同 |
| p03 | `x=5; x(end:end)` | 0 | `5` | 同 |
| p04 | `x=5; x(end,1)` | 0 | `5` | **FIXED**（改前 `Index out of bounds`） |
| p05 | `x=5; x([])` | 0 | `0       0` | 同（MATLAB 返回空 `[]`，此处沿用既有空数组显示，C 类，本单未动） |
| p06 | `x=5; x(:)` | 0 | `5` | 同 |
| p07 | `x=5; x(1,1)` | 0 | `5` | **FIXED**（改前 `Slicing only supported on tensors`） |
| p08 | `x=5; x(:,:)` | 0 | `5` | 同 |
| p09 | `x=5; x(1:1)` | 0 | `5` | 同 |
| p10 | `b=true; b(:)` | 0 | `logical` | 同 |
| p11 | `z=1+2i; z(:)` | 0 | `1` | 同 |
| p12 | `s='abc'; s(1:2)` | 1 | `Error (line 2): Slicing only supported on tensors` | 同（D2） |
| p13 | `s='abc'; s([])` | 1 | 同上 | 同（D2） |
| p14 | `s='abc'; s(end)` | 1 | 同上 | 同（D2） |
| p15 | `x=5; x(end-1)` | 1 | `Error (line 2): Index out of bounds` | 同（越界族，本单未改） |

**小结**：15 条路径探针里本单只动了 **3 条（p01 / p04 / p07）**，其余 12 条**逐字未变**——这条路径分离表的作用是划边界，不是凑功劳。

## 5 24 条语料回归 + 否证表

**否证表（改前就能过，本单不制造缺陷）**：c01 `x(2)`=20、c02 `A(1,1)`=1、c03 `x(end)`=30、c04 `b(1)`=5（向量）、c05 `z(1)`=42（double 标量）、c09/c10/c11/c12 四条赋值、s12 `x(end-1)`=2、s09 `c(1)`=`[1]`、s04 `x=5; x(1)`=5、s07/s08 标量赋值。

**缺陷账（可对账）**：真缺陷 **6 条** = c06/s02、s01、s05、s06、s10、s11。**本单覆盖 5 条**（c06/s02、s01、s05、s06、s10），s11（`s(:)` char 切片）归 **D2 另单**、不计入本单。自核等式 **6 = 5 + 1**。

**§5c 追加发现（原 6 条之外，事后登记、不追溯划账）**：`s = 'ab'; s(1,1)`（r13）也是真缺陷——MATLAB 返回 `'a'`，TL 报 `Cannot index value of type CharArray(…)`。它不在原来那 6 条里，我在此之前没测过「char 双下标单元素读」。⇒ **缺陷总账更新为 7**，自核等式 **7 = 5（本单覆盖）+ 1（s11 → D2）+ 1（r13 → 归属待 Leader 定，D1 残项或并入 D2）**。不许把它当成「原 6 条之一」蒙过去，也不许因为实现已合并就当作已修。

**C 类（行为一致、仅文案不同）3 条，本单一字未改、登记待裁**：c07 `e=[]; e(1)` → `Index 1 out of bounds (1 to 0)`；c08 `x(4)` → `Index 4 out of bounds (1 to 3)`；s03 `x=5; x(2)` → `Slicing only supported on tensors`（MATLAB：`Index exceeds the number of array elements. Index must not exceed 1.`）。

**改后 24 条逐条 before/after**（`res_before3\before3_*` vs `res_after\after_*`）：

| case | 表达式要点 | 改前 exit / 输出·原文 | 改后 exit / 输出·原文 | 判定 |
|---|---|---|---|---|
| c01 | `x=[10 20 30]; x(2)` | 0 / `20` | 0 / `20` | SAME |
| c02 | `A=[1 2;3 4]; A(1,1)` | 0 / `1` | 0 / `1` | SAME |
| c03 | `x=10:10:30; x(end)` | 0 / `30` | 0 / `30` | SAME |
| c04 | `b=[5 6]; b(1)` | 0 / `5` | 0 / `5` | SAME |
| c05 | `z=42; z(1)` | 0 / `42` | 0 / `42` | SAME |
| **c06** | `x=7; x(end)` | 1 / `Index out of bounds` | **0 / `7`** | **FIXED** |
| c07 | `e=[]; e(1)` | 1 / `Index 1 out of bounds (1 to 0)` | 1 / **逐字相同** | STILL-FAIL（C 类） |
| c08 | `x=1:3; x(4)` | 1 / `Index 4 out of bounds (1 to 3)` | 1 / **逐字相同** | STILL-FAIL（C 类） |
| c09 | `x=1:3; x(2)=5` | 0 / `1  5  3` | 0 / `1       5       3` | SAME |
| c10 | `A=zeros(2); A(1,1)=7` | 0 / 矩阵 | 0 / 同 | SAME |
| c11 | `b=[true false true]; b(1)=9` | 0 / `9 2 3` | 0 / `9       2       3` | SAME |
| c12 | `z=5; z(1)=9` | 0 / `5` | 0 / `5` | SAME |
| **s01** | `x=5; x(1,1)` | 1 / `Slicing only supported on tensors` | **0 / `5`** | **FIXED** |
| **s02** | `x=5; x(end)` | 1 / `Index out of bounds` | **0 / `5`** | **FIXED** |
| s03 | `x=5; x(2)` | 1 / `Slicing only supported on tensors` | 1 / **逐字相同** | STILL-FAIL（C 类，**不许改成 MATLAB 文案**） |
| s04 | `x=5; x(1)` | 0 / `5` | 0 / `5` | SAME（否证行） |
| **s05** | `b=true; b(1)` | 1 / `Cannot index value of type Bool(true)` | **0 / `logical 1`** | **FIXED**（显示形态见 §6 诚实登记 C） |
| **s06** | `z=1+2i; z(1)` | 1 / `Cannot index value of type Complex(1.0, 2.0)` | **0 / `1 2`** | **FIXED**（同上） |
| s07 | `x=5; x(1,1)=9` | 0 / `9` | 0 / `9` | SAME（赋值侧未改，§8） |
| s08 | `x=5; x(end)=9` | 0 / `9` | 0 / `9` | SAME（同上） |
| s09 | `c={1,2}; c(1)` | 0 / `[1]` | 0 / `[1]` | SAME |
| **s10** | `s='abc'; s(1)` | 1 / `Cannot index value of type CharArray(…['a','b','c']…)` | **0 / `a`** | **FIXED** |
| s11 | `s='abc'; s(:)` | 1 / `Slicing only supported on tensors` | 1 / **逐字相同** | STILL-FAIL（**D2 另单**） |
| s12 | `r=[1 2 3]; r(end-1)` | 0 / `2` | 0 / `2` | SAME |

**24 条自核**：SAME 14 + FIXED 6 + STILL-FAIL 4 = **24** ✓（与 §2 里 `before` vs `before2` 那一档的 14/10 划分一致：当时 10 条失败，其中 6 条本单修好、4 条留给 C 类与 D2）。

### 5b 8 条类型探针（标量类型 × `end` 索引矩阵）

目的是把「哪些标量类型在 `end` 路径上本来就是好的」与「哪些是这条路径的缺口」分开，避免把既有能力算成本单功劳。

| 探针 | 表达式 | 改前 exit | 改前原文 | 改前归属 |
|---|---|---|---|---|
| q01 | `x=[5]; x(end)` | 0 | `5` | 1×1 **Tensor**，走既有 `Tensor` arm，本来就能过 |
| q02 | `x=[5]; x(1,1)` | 0 | `5` | 同上（1×1 Tensor） |
| q03 | `int8(5); x(end)` | 0 | `5` | **`Int`** 标量，`IndexSliceExpr` 已有 `Value::Int` arm，本来就能过 |
| q04 | `true; b(end)` | 1 | `Error (line 2): Index out of bounds` | `Bool` 无 arm → 落 `_ => numeric`，`end` 未被替换。**本单修** |
| q05 | `1+2i; z(end)` | 1 | `Error (line 2): Index out of bounds` | `Complex` 无 arm，同上。**本单修** |
| q06 | `s='a'; s(end)` | 1 | `Error (line 2): Slicing only supported on tensors` | 错误来自 `read_scalar_like_slice` 的 `SliceNonTensor`（**切片路径**，不是 `Instr::Index`）⇒ 属 **D2**，本单修复面不含此路径 |
| q07 | `x=5; x(end)=9` | 0 | `9` | **赋值侧**，走 `StoreSlice` 的 end_mask，本来就能过（§8 known-asymmetry 的实测依据） |
| q08 | struct 用例 | 1 | `Error (line 1): Undefined variable: t` | **我自己的坏用例**（变量名写错），不计缺陷、不进账 |

改前原文落盘：`.tmp\k2index\res_before2\before2_q0*_{...}.out.txt|.err.txt`。**改后同一 8 条**（`res_after\after_q0*`）：

| 探针 | 改后 exit | 改后输出 / 原文 | 判定 |
|---|---|---|---|
| q01 `x=[5]; x(end)` | 0 | `5` | SAME（改前就过，**不是我修的**） |
| q02 `x=[5]; x(1,1)` | 0 | `5` | SAME（同上） |
| q03 `int8(5); x(end)` | 0 | `5` | SAME（同上） |
| **q04** `b=true; b(end)` | **0** | **`1`** | **FIXED** |
| **q05** `z=1+2i; z(end)` | **0** | **`1+2i`** | **FIXED** |
| q06 `s='abc'; s(end)` | 1 | `Error (line 2): Slicing only supported on tensors` | 逐字不变（**D2 的账**，改后仍坏属预期内） |
| q07 `x=5; x(end)=9` | 0 | `9` | SAME（赋值侧，本来就能过） |
| q08 | 1 | `Error (line 1): Undefined variable: t` | 逐字不变（废用例） |

**8 条自核**：SAME 4（q01 / q02 / q03 / q07）+ FIXED 2（q04 / q05）+ 仍失败 2（q06 / q08）= **8** ✓。**本单在类型矩阵上真正修好的只有 q04、q05 两条**，`Bool` 与 `Complex` 的 `end` 路径；`Int`（q03）与 1×1 `Tensor`（q01/q02）是既有能力，不许算进本单。

> 记账提醒（防重复计功）：q01/q02/q03/q07 是**改前就能过**的对照行，不是本单修好的；q06 是 **D2 的路径**，改后仍坏属预期内、算 D2 的账；q08 是废用例。本单真正修好的必须落在 q04/q05 与 §5 的 5 条缺陷上。

### 5c 13 条放宽反证（`cases4\`，Leader 03:25 附加条件③）

改点 B 把 `Num` 的准入条件从「`indices.len()==1 && indices[0]==1.0`」放宽为「`[1]` 或 `[1,1]`」，**必须证明只影响标量、不影响张量**，且**不得放宽到非身份下标**。下表是改前实测：

| 反证 | 表达式 | 改前 exit | 改前输出 / 原文 | 这条要证明什么 |
|---|---|---|---|---|
| r01 | `x = [1 2 3]; x(1,1)` | 0 | `1` | **向量走 `Tensor` arm，不受放宽影响**（Leader 点名） |
| r02 | `A = [1 2; 3 4]; A(1,1)` | 0 | `1` | 矩阵同理（与 c02 互为复核） |
| r03 | `A(2,1)` | 0 | `3` | 非首元素也走 `Tensor` arm |
| r04 | `e = []; e(1,1)` | 1 | `Row index 1 out of bounds (1 to 0)` | 空数组走 plan 越界分支；MATLAB 同样报错，仅措辞不同 |
| r05 | `ones(2,2,2); x(1,1,1)` | 0 | `1` | **3 维数组走 `Tensor` arm**（Leader 点名） |
| r06 | `x(2,2,2)` | 0 | `1` | 3 维非首元素 |
| r07 | `x = 5; x(1,1,1)` | 0 | `5` | **标量 3 下标走的是切片路径，改前就过** ⇒ 证明 `Instr::Index` 只吃 ≤2 下标，放宽 2 下标不会牵连 3 下标 |
| r08 | `x = 5; x(1,2)` | 1 | `Slicing only supported on tensors` | **防放宽过头**：非身份下标必须仍报错 |
| r09 | `x = 5; x(2,2)` | 1 | 同上 | 同上 |
| r10 | `x = 5; x(0)` | 1 | `Index out of bounds` | 0 下标仍报错 |
| r11 | `x = 5; x(1.5)` | 1 | `Unsupported index type: expected numeric scalar, got Num(1.5)` | 见下方「诚实登记 A」 |
| r12 | `b = [true false]; class(b(1,1))` | 0 | `logical` | 逻辑向量走 `LogicalArray`/张量 arm |
| r13 | `s = 'ab'; s(1,1)` | 1 | `Cannot index value of type CharArray(CharArray { data: ['a', 'b'], shape: [1, 2], rows: 1, cols: 2 })` | 见下方「诚实登记 B」 |

**改后同一 13 条**（`res_after\after_r*`）：

| 反证 | 改后 exit | 改后原文 | 判定 |
|---|---|---|---|
| r01 `x=[1 2 3]; x(1,1)` | 0 | `1` | 输出不变 ✓（向量仍走 `Tensor` arm，放宽未牵连） |
| r02 `A(1,1)` | 0 | `1` | 不变 ✓ |
| r03 `A(2,1)` | 0 | `3` | 不变 ✓ |
| r04 `e=[]; e(1,1)` | 1 | `Error (line 2): Row index 1 out of bounds (1 to 0)` | **逐字不变** ✓ |
| r05 `ones(2,2,2); x(1,1,1)` | 0 | `1` | 不变 ✓（3 维） |
| r06 `x(2,2,2)` | 0 | `1` | 不变 ✓ |
| r07 `x=5; x(1,1,1)` | 0 | `5` | 不变 ✓（标量 3 下标走切片路径） |
| **r08 `x=5; x(1,2)`** | **1** | **`Error (line 2): Slicing only supported on tensors`** | **防过头成立** ✓ 逐字不变 |
| **r09 `x=5; x(2,2)`** | **1** | **`Error (line 2): Slicing only supported on tensors`** | **防过头成立** ✓ 逐字不变 |
| **r10 `x=5; x(0)`** | **1** | **`Error (line 2): Index out of bounds`** | **防过头成立** ✓ 逐字不变 |
| r11 `x=5; x(1.5)` | 1 | `Unsupported index type: expected numeric scalar, got Num(1.5)` | 逐字不变（第 4 处泄漏，**未修**） |
| r12 `class(b(1,1))` | 0 | `logical` | 不变 ✓ |
| r13 `s='ab'; s(1,1)` | 1 | `Error (line 2): Slicing only supported on tensors`（改前是 `Cannot index value of type CharArray(…)`） | **文案变了，仍报错** ⇒ CHANGED-ERR，归 **D2** |

**三条硬性要求逐条核**：
1. `r01/r02/r03/r05/r06/r07/r12` 仍 0 且输出不变 —— **全部满足**（7/7）；
2. `r08/r09/r10` 仍报错 —— **全部满足**，且错误原文与改前**逐字相同**，说明放宽点没有溢出到非身份下标；
3. `REGRESSION = 0` —— 全批 60 条无一例"改前过、改后错"，见 §3 自核等式。

**唯一文案变动是 r13**，方向是「把 Rust 内部表示 `CharArray { data: [...], shape: [...] }` 换成 `Slicing only supported on tensors`」——**这是泄漏面缩小，不是行为改善**：MATLAB 该式返回 `'a'`，TL 仍报错。所以 r13 **登记为 D2，绝不许写"已修"**。

**诚实登记 A（不是本单修好的，也不许算进来）**：r11 的 `Num(1.5)` 是**第 4 处 Rust 内部表示泄漏**，走的不是本单修的 `Num|Int` 那一支（而是索引类型校验）。§6 说的「3 处 Debug 串消失」只涵盖 `Bool` / `Complex` / `CharArray` 三处，**r11 这处改后仍会漏**，`TL-L5-DEBUG-STRING-LEAK` 的影响面因此**只缩小、未清零**。

**诚实登记 B（本单覆盖不到的真实缺口）**：批准口径是「`CharArray` 单元素读」，但实现**只放行了线性单下标 `s(k)`**；`s(1,1)` 这种双下标单元素读仍报错（MATLAB 返回 `'a'`）。原因是 `[1,2]` 在 `perform_indexing` 里与线性下标 `1:2` 无法区分，我不敢猜语义。⇒ 这是本单的 **known-limitation**，须由 Leader 决定归 D1 残项还是并入 D2；**不得**在结单里写成「char 单元素读已支持」。

## 6 顺带消除的 3 处 Rust Debug 串泄漏（副产品，双记）

改前原文照抄（证据）：

```text
Error (line 2): Cannot index value of type Bool(true)
Error (line 2): Cannot index value of type Complex(1.0, 2.0)
Error (line 2): Cannot index value of type CharArray(CharArray { data: ['a', 'b', 'c'], shape: [1, 3], rows: 1, cols: 3 })
```

- 成因：这三个变体落到 `perform_indexing` 末尾 `_ => Err(format!("Cannot index value of type {base:?}"))`，把 Rust 内部表示当消息吐给用户。
- 本单修读路径后这三条**自然不再出现**（正确实现的副产品，未为消除而额外设计）。
- **本单不认领、也不结清 `TL-L5-DEBUG-STRING-LEAK`**；该单影响面是否缩小，由该单 owner 复核。
- **本单之外还有第 4 处同类泄漏，改后仍会漏**：`x = 5; x(1.5)` → `Unsupported index type: expected numeric scalar, got Num(1.5)`（§5c r11）。它走的是索引类型校验分支，不在本单修的 `Num|Int` arm 上，**不要把「3 处消失」读成「该类问题清零」**。

**诚实登记 C（改后新观察到、本单不认领、不修）——同一值在三条路径上显示形态不一致**

| 值 | 路径 | 改后显示串 | MATLAB 显示 |
|---|---|---|---|
| `true` | `b(1)`（`Instr::Index` → `perform_indexing` 的 `Bool` arm） | `logical 1` | `  1` |
| `true` | `b(end)`（切片路径 → `read_scalar_like_slice`） | `1` | `  1` |
| `true` | `b(:)`（切片路径，**改前既有**） | `logical` | `  1` |
| `1+2i` | `z(1)`（`Complex` arm） | `1 2` | `1.0000 + 2.0000i` |
| `1+2i` | `z(end)`（切片路径） | `1+2i` | `1.0000 + 2.0000i` |
| `1+2i` | `z(:)`（切片路径，**改前既有**） | `1` | `1.0000 + 2.0000i` |

- **值都是对的**（`s06` 的 `1 2` 就是实部/虚部；`q05` 的 `1+2i` 是同一值的另一种写法），不一致的只是**显示串**。
- 为什么不在本单修：显示格式化属 L0 `tl-types` 的 `Display` 契约面，动它要改全仓显示口径并升契约版本；**本单没有缺陷驱动它**（不是索引语义问题）。按「改动必须由缺陷驱动 / 顺手对称是最大回归风险」的红线，**登记不修**。
- **给下游的告警**：`k2_scalar_colon.rs` 现有期望是 `1 2`（`z(1)` 那条路径）；**不要**因为看到 `1+2i` 就改断言，两种串来自不同路径，改一边另一边会红。
- 建议另单：L0 收口「逻辑标量 / 复数标量的显示串统一」，本单只留证据。

## 7 改动面（详见 `.tmp\k2index\change-report.md`）

| 文件 | 行号区间 | 增/删 |
|---|---|---:|
| `runmat-vm\src\interpreter\dispatch\indexing.rs` | L2037–2050（`IndexSliceExpr` 的 `match &base`） | +14 / −0 |
| `runmat-runtime\src\builtins\common\indexing.rs` | L24–33（helper）、L584–595（`Num|Int`）、L596–608（`Bool|Complex`）、L609–643（`CharArray`） | +60 / −0 |

### 7b 改前静态自审（未构建，只为不浪费构建窗口）

构建窗口是一次性资源，先在源码层面把「明显编译不过」的风险排掉，避免开窗即失败：

| 检查项 | 结论 | 依据 |
|---|---|---|
| `runmat_value::CharArray` 路径能否解析 | 能 | 同文件 L215 已有 `ca: &runmat_value::CellArray`，说明 `runmat_value::` 前缀在本 crate 可用 |
| `Value::CharArray` 是否重复 arm（unreachable pattern） | 否，全文件仅 L609 一处 | `grep 'Value::CharArray'` 只命中 L609 |
| `positive_integer_index` 是否在本文件可用 | 是 | 同文件 L564 已用它取 row/col |
| `ca.rows.max(1)` / `ca.cols.max(1)` 类型 | `usize`，`1` 字面量按 `usize` 推断，成立 | L626–627 |
| 线性→行主序偏移的算术 | `page=lin0/(r*c)`、`row=lin0%r`、`col=(lin0/r)%c`、`offset=page*r*c+row*c+col`；1×N 时退化为 `offset=k-1` | L628–633；与 `CharArray::to_column_major` 的逆运算一致 |
| vm 侧 `vec![1usize; (*dims).max(1)]` → `&shape` 传 `&[usize]` | 成立（`&Vec<usize>` 自动解引用），与相邻 `Value::Int` arm 传 `&tensor.shape` 同构 | L2042–2049 对比 L2051–2065 |
| `numeric` / `end_numeric_exprs` / `vars` / `range_dims` 在新 arm 内是否在作用域 | 是，与紧随其后的 `Value::Int` arm 共用同一批绑定 | L2037–2066 |

> 这只是静态自审，**不替代编译**；「编译通过」也仍不算证据（项目铁律），真正的证据是 §10 的构建 + 测试 + 分层门与 §5/§5b/§5c 的改后实跑。

## 8 known-asymmetry（登记，不在本单改）

读侧 `IndexSliceExpr` 有 `Num/Bool/Complex/CharArray`（新）与既有 `Tensor`/`Int` arm；**赋值侧 `StoreIndexSliceExpr` 缺 `Int`（其余标量变体亦缺）**。
当前**无缺陷驱动**：`x = 5; x(end) = 9`（q07）与 s08 实测通过，说明标量 `end` 赋值走 `StoreSlice`(end_mask) 而非这条 match。需真实失败用例才动。

## 9 D2 另单（不在本单范围）

`read_scalar_like_slice`（vm `indexing.rs:98–174`）只认 `LogicalArray` 与 `Num/Int/Bool/Complex` 标量；CharArray 被 colon/多维检查直接判 `SliceNonTensor`
⇒ `s(:)` / `s(1:2)` / `s([])` / `s(end)` 仍坏（s11、p12、p13、p14）。修它等于新建"CharArray plan 化读写"能力面（读写对称 + 独立 canary），**另单**。

## 10 回归与分层门

**构建**：`cargo build -p tl-cli` 单窗口完成，`Finished \`dev\` profile [unoptimized + debuginfo] target(s) in 55m 37s`，`error[` 计数 0（详见 §10b）。

**单测与分层门（尚未执行，按 Leader 指令排队）**：`cargo test -p tl-kernel --lib`、5 个基线 test bin `--no-fail-fast` 逐 bin 报数（基线 36 passed / 0 failed / 1 ignored；`mex_probe` 的 `#[ignore]` 属 K12 预期红，单列）、`cargo run -p xtask -- layers` 违规边数——**Leader 明令 `cargo test` 那批要先等 `runtime-lead` 的 13+23 格跑完，两人不许同时占机**，故本节暂为 `【待执行】`，不预填任何数字。**唯一一次已起跑的尝试在 05:59:16 被主动终止、未跑完，不作数，见 §10c。**

### 10a 门外风险（改前就已存在，先报备免误记账）

去风险时在 `crates\tl-commands\tests\adversarial.rs` 发现 3 条断言与**改前冻结二进制实测行为**不一致，均无 `#[ignore]`：

| 测试 | 断言 | 改前 exe 实测 |
|---|---|---|
| L106–110 `fmincon_rejects_scalar_and_handles_infeasible_constraints`（名字里的 `rejects` 已过时：K2 P8 后标量入参被接受，见测试体内注释；**不改名**，由 `platform-eng-lead` 决定，理由是证据文档按名/行号落盘，改名要多背一层映射） | `x=fmincon(@(v) v^2,1);` 报错含 `Slicing only supported on tensors` | **exit 0，x = `0`** |
| L145–149 `lsqlin_handles_singular_and_infeasible_constraints` | `x=lsqlin(1,2);` 同上 | **exit 0，x = `2`** |
| L561–565 `stats_degenerate_cases` | `p=mle(5);` 同上 | **exit 0，p = `5  0`** |

- 证据：`.tmp\k2index\res_down_before\`（3 条逐条 out/err + SUMMARY，批头自记被测 exe 三元组 `614F2B43…CEFEA457` / 180,756,480 B / 21:11:12）。
- **成因推断（含未闭合环）**：三者都踩「标量入参 + K2 缺口」，而 K2 第一面（`PATCHES.md` P8）早已并入改前 exe ⇒ 断言可能变 stale。**我没跑 `cargo test -p tl-commands`**（需编译，本单无窗口），因此只能说「断言期望 ≠ 改前实测行为」，**不能说「这三个测试现在是红的」**；已转 `platform-eng-lead` 在其窗口定性。
- **记账边界**：这 3 条**不是**本单修好的，**不得**计入本单；但它们会出现在全量 `--no-fail-fast` 里，**不得**按「K2 改动引入的回归」记账。
- 本单改后对它们的判据是 **输出不变**（仍 exit 0，`0` / `2` / `5 0`）——用 `Compare-K2Batches.ps1 -TagA down_before -TagB down_after` 判定。

### 10b 构建观测（2026-12-08 04:39:52 起，单窗口）

#### 判据修正记录（本轮真实发生过一次误判，留档以免重犯）

| 项 | 内容 |
|---|---|
| **旧判据** | 「`err.log` 长度 + 最新 `*.rmeta` mtime **双不前移**」即判卡。由 `team-leader` 04:45 拍定，本单 04:45–05:13 照此执行 |
| **为何必然误报** | `*.rmeta` 在**编译早期**就产出；同一 crate 之后还要 codegen 出 `*.o` / `*.rlib` / `*.d`。到 codegen 阶段，最新 `rmeta` 自然停住，而 `.rlib` / `.d` / `.o` 继续前移 ⇒ **拿 rmeta 当唯一产物探针，在 codegen 阶段必然误判「卡」**。`err.log` 同理：cargo 只在 crate 边界打 `Compiling` 行，`runmat-runtime` 没有下游 crate，整段静默是正常的 |
| **误判实例** | 05:13:33 观测到 `err.log` 4,954 B / 05:05:58 与最新 rmeta 05:05:57 **双双停住 7.5 分钟** ⇒ 按旧判据触发上报；随即被第三信号否证：rustc 17228 的 CPU 由 04:49 的 17.45 s 涨到 **420.64 s**，`librunmat_vm.rlib` 05:11:29、`runmat_core-*.d` 05:14:29 新写 |
| **新判据（05:15 生效，替换旧的）** | **卡 = 「`target\debug\deps` 下任一文件近 8 分钟无新写」且「rustc 合计 CPU 增量 = 0」，两者同时成立。** 单看 `*.rmeta` 或单看 `err.log` 都不构成判据 |
| **提出者 / 归属** | 缺陷由 `numeric-core-lead` 实测中发现并提出修正；旧判据由 `team-leader` 拍定，`docs\gaps.md` 的 known-issue「构建停滞判据用 rmeta 单探针必然误报」由其登记 |

**环境事实（留档，防止后来者把「低 CPU」误读成数据造假）**：本机 **12 逻辑核**；总内存 **16,252 MB**；构建起步空闲 **7,325 MB**、tick#2 空闲 **4,681 MB**；`runmat-runtime` 为本仓最大 crate，历来最后收束。

**tick 实测**（署名口径：**由 `numeric-core-lead` 实测，`platform-eng-lead` 未复核**——该标注由其本人要求，避免这组数据被当成双方共同背书）

| tick | 时刻 | 进程 | 合计 CPU | 新写产物 | `err.log` | 判读 |
|---|---|---|---|---|---|---|
| #1 | 04:45:14 | cargo×1 + rustc×3（轮换） | 3.48 s | `runmat_hir.rmeta` 04:44:09 | 1,850 B / 04:44:11 | 低 CPU 属 crate 边界静默期（parser→hir 已完、runtime 未进 codegen） |
| #2 | 04:49:49 | cargo×1 + rustc×1 | 20.02 s | `runmat_mir.rmeta` 04:48:48 | 1,850 B / 04:44:11 | CPU 转密集（4.4 min +16.54 s）；rustc 工作集 3,059 MB、系统空闲 4,681 MB ⇒ **无内存压力** |
| #3 | 05:19:17 | cargo×1 + rustc×2 | rustc 17228 单进程 420.64 s | `runmat_runtime-*.rcgu.o` **05:19:15**（近 8 分钟新写 147 个文件） | 4,954 B / 05:05:58（**正常静默**） | `runmat-runtime` codegen 进行中，**未卡** |
| #4 | 05:23:44 | cargo×1 + rustc×3 | 4,041.23 s（合计） | `runmat_core-*.rcgu.o` 05:22:02（新写 464 个） | 5,029 B / 05:21:27 | runtime codegen 收尾 |
| #5 | 05:28:07 | cargo×1 + rustc×3 | 3,745.67 s | `tl_toolbox-*.d` 05:28:02（新写 129 个） | 5,191 B / 05:25:50 | **runmat 全链已过，转 TensorLab 自身 crate** |
| #6 | 05:33:06 | cargo×1 + rustc×2 | 6.09 s（新起 link 进程，计数归零重算） | `tensorlab.pdb` 05:32:50 | 5,337 B / 05:31:20 | 链接中；`target\debug\tensorlab.exe` 仍是旧 180,756,480 B / 21:11:12 |
| **收束** | **05:35:30** | **0** | — | 新 exe 05:35:16 | 5,411 B | **`Finished`，见下** |

#### 构建结论

```
Finished `dev` profile [unoptimized + debuginfo] target(s) in 55m 37s
```

- 单窗口：04:39:52 起跑（承 04:34:2x 被掐断那次，同窗口续跑），05:35:30 收束，**用时 55m 37s**（含 parser 改动牵连的 `runmat-runtime` 全量重编）。
- 错误行计数：`error[` / `^error` = **0**；`build_after2.out.log` = **0 B**。
- **退出码口径**：分离启动的 cargo 进程对象在收束后已消失，**拿不到真实退出码**；上文结论只能给推断值 0（依据：`Finished` 行存在 + 错误行计数 0 + 新 exe 已落盘）。此处如实标注为推断项，不写成实测。
- 新 `target\debug\tensorlab.exe` 三元组：**180,771,840 B** / **2026-12-08 05:35:16** / **`3EFAC5A29848FA63A35E6081B3DFFACE765333BD201AD084BB272C64825FC366`**（旧基线 180,756,480 B / 21:11:12 / `614F2B43…FEA457`，**+15,360 B**）。
- 硬链接：`fsutil hardlink list` 两向互指、`fsutil file queryfileid` 两边同为 `0x0000000000000000000300000038b69a` ⇒ `target\debug\tensorlab.exe` 与 `target\debug\deps\tensorlab.exe` **仍是同一 inode，未断开**，两条路径等价。
- 后续所有「改后」取证只用这一颗 exe，**不再重编**。

### 10c 单测批中止记录（05:49:22 起跑 → 05:59:16 主动终止，**未跑完、不作数**）

- **起因**：`runmat-parser` 的 `expr.rs` / `mod.rs` 在 05:47–05:48 被并发改动（`{1 {2 3}}` 那单）。Leader 05:49 裁定「丙」：只跑到 05:58 拿**一个信号**——新 parser 能否编过——然后停，不在缺另外两处改动的树上烧 40 分钟。
- **信号结果：`error[` / `^error` 命中数 = 0**（`t1_lib.err.log`，4,240 B，末次写入 05:58:39）。已编过 `runmat-parser` → `runmat-hir` → `runmat-mir`，正在编 `runmat-accelerate` / `runmat-native-codegen`。⇒ **新 parser 两文件能编过**，这是本批唯一有价值的结论。
- **终止现场**（05:58:57 快照）：cargo pid 13696（start 05:49:28）+ rustc 2500 / 11972 / 18000；`deps` 近 8 分钟新写 **7** 个文件，最新 `runmat_accelerate-*.d` 05:56:46。**尚未进入 `runmat-runtime` codegen**，按裁定不必等当前 crate 收尾即可停。
- **终止顺序（父树优先）**：05:59:16 先停 cargo 13696 → 2 s 后进程表仍短暂可见（`cargo alive=True`，实际正在退出）→ 清 rustc 2500/11972/18000 → 再清驱动 `powershell` 1932 与 `cmd` 6124（**防它把后续 step 接着起**）。05:59:23 复核：cargo / rustc / link / rust-lld **进程数 = 0**，驱动 wrapper 全灭，**无 `rust-lld` 残留**。
- **本批不作为验收依据**：它编的是「K2 改动 + parser 改后、但缺 `fprintf` 换行与 `-2i` 并置两处」的**中间态树**，树还会再变。因此**既不写"改前 parser"，也不写"最终树验证"，写"中间态树，已作废"**。
- **收尾树状态**（05:59:34 采，不是构建中途态）：

| 文件 | bytes | mtime | LF / CR | sha256 |
|---|---|---|---|---|
| `runmat-parser\src\parser\expr.rs` | 32,295 | 2026-12-08 05:47:51 | 792 / 0 | `A639DBB0CA50C54A11D970D80ABAF0A18038BA2CB83A85DCF25B7EA4162BBD6D` |
| `runmat-parser\src\parser\mod.rs` | 5,205 | 2026-12-08 05:47:37 | 159 / 0 | `F924C932923317965B7CB821331579EDBC37BDC554BF471E60A30FED601DF650` |
| `runmat-vm\…\dispatch\indexing.rs`（本单改，L2037–2050） | 127,449 | 2026-12-08 03:26:35 | 3,125 / 0 | `CE23C8359F031FEE20003677B7BE99F361B2DBC4728B4201DAEA55D5821C26F4` |
| `runmat-runtime\…\builtins\common\indexing.rs`（本单改，L24–33 / L584–643） | 44,633 | 2026-12-08 03:26:50 | 1,132 / 0 | `42B9CCCF4074AAE99827CBEA7971E36348574C3FF1B882110124CD4FA596B967` |
| `target\debug\tensorlab.exe` | 180,771,840 | 2026-12-08 05:35:16 | — | `3EFAC5A29848FA63A35E6081B3DFFACE765333BD201AD084BB272C64825FC366`（**未变**：本批只编测试目标，没重编 exe） |

- **前三次起跑失败**（05:43:25 / 05:47:03 / 05:47:57）**没有产出任何测试结果**：前两次被工具调用超时连带掐死（`t1_lib.err.log` 分别 0 B / 3,952 B，末行 `Compiling tl-kernel`）；第三次驱动脚本自身跑完了，但 7 个 step 全部 `LAUNCH-FAILED`——真因是**中文绝对路径写进 ASCII-only 的 `.ps1`**（PS 5.1 按 ANSI 读 ⇒ `DirectoryNotFoundException`）。改用 `$PSScriptRoot` 推路径 + WMI `Win32_Process Create` 分离后，**05:49:22 才真正起跑**。**这三次都无任何测试结论，不得引用，包括不得说"跑过一半"。**

- tick#1 曾记「疑似 I/O 或内存压力」，**已在 tick#2 当场作废**：+16.54 CPU 秒与 4,681 MB 空闲内存同时否证之。
- **测量脚本自身缺陷已披露**：一次采样里把辅助函数命名为 `CP`，撞了 PowerShell 的 `cp` 别名导致差值行报错；CPU 数字取自 `Get-Process` 进程表本身，非失败行输出，结论不受影响。
- **04:34:2x 有一次被工具超时（300 s 封顶）连带掐死的构建尝试**，未产出任何 `tl-cli` 产物（`build_after.err.log` 末次写入 04:34:39，只有 `Compiling runmat-gc` / `runmat-runtime`，无 `Finished`、无 `error[`）。**04:39:52 是同一次窗口的续跑，不是第二次构建**；续跑日志已出现 `Compiling runmat-parser`，且 `expr.rs` mtime 04:34:42 晚于起点，证明 parser 改动是从**改后**源码重编，不是残留。

## 11 定论与处置

**结论：`GO-WITH-RISK`。** 本单承诺的 5 条缺陷**全部修好且值正确**，60 条语料 **REGRESSION = 0**，防过头对照 **成立**；未闭合项是「单测 + 分层门尚未执行」（Leader 排期，不是失败）与「改后新观察到的显示形态不一致」（诚实登记，不修）。以下每一条都能对到 §3/§5/§5b/§5c/§10b 的具体表格。

### 11.1 验收项逐条对照

| 验收要求（Leader 03:15 起的口径） | 结果 | 证据位置 |
|---|---|---|
| 五种形态 normal + 边界 | **通过**：24 语料 14 SAME + 6 FIXED + 4 仍失败（4 条分别归 C 类 / D2） | §5 表 |
| 同树同 exe 改前/改后对照 | **通过**：同一棵树，改前 `614F2B43…FEA457`（`before3`）、改后 `3EFAC5A2…FC366`（`after`），各 60 条 | §3、§10b |
| 越界报错与 MATLAB 不同形则登记 known-difference | **通过**：C 类 3 条（c07/c08/s03）逐字未动，登记在 §5 | §5、§5c |
| `cargo test -p tl-kernel --lib` + 5 基线 bin | **未执行**（Leader 明令先等 runtime 的 13+23 格，避免抢核） | §10 `【待执行】` |
| 分层门 `xtask layers` | **未执行**（同上批次） | §10 |
| 6 = 5 + 1 对账 | **成立**：本单 5 条（c06/s02、s01、s05、s06、s10）+ s11 → D2 = 6 | §5 |
| 缺陷总账 7 = 5 + 1 + 1 | **成立**：再 + r13 → D2 | §5、§5c |
| 改点 B 放宽必须带反证 | **成立**：r01/r02/r03/r05/r06/r07/r12 输出不变，r08/r09/r10 仍报错且**逐字未变** | §5c |
| 赋值侧 `Int` arm 不补、登记 known-asymmetry | **遵守**：`StoreIndexSliceExpr`/赋值侧一个字未动，s07/s08/q07 输出不变 | §8 |
| C 类一个字符不许动 | **遵守**：c07/c08/s03 改后与改前**逐字相同** | §5 |
| 下游 3 条 canary 输出不变 | **成立**：`fmincon` → `0`、`lsqlin` → `2`、`mle` → `5       0`，只差 VM 计时行 | §10a、`.tmp\k2index\compare_down_manual.md` |
| 不许改判据/期望值/case 文件来凑 PASS | **遵守**：本轮唯一改动的工具是 `Compare-K2Batches.ps1`，改动只有两处——①`cases4` 纳入扫描（原本漏掉 13 条反证）、②摘要取 exit 的正则补 `r` 前缀；**判据与期望值一个字未动** | 见 11.4 |

### 11.2 本单不做 / 不认领（防误记账）

- **不认领** `TL-L5-DEBUG-STRING-LEAK`：3 处 Debug 串是修读路径的副产品，第 4 处（`Num(1.5)`）**改后仍漏**。
- **不认领** 赋值侧 `Known-asymmetry`（读侧新增 4 个标量 arm，赋值侧缺 `Int`）：无缺陷驱动。
- **不认领** 下游 3 条 stale 断言（`adversarial.rs`）：改前改后输出都是 `0`/`2`/`5 0`，**不是本单造成的**。
- **不认领** C 类 3 条文案差异；**不认领** r13 / s11（归 D2）。
- **不声明** 「char 单元素读已支持」：只放行线性单下标 `s(k)`，`s(1,1)` 仍报错（r13 归 D2）。

### 11.3 待裁项（唯二）

1. **`x(2)` 文案（canary A/B）**：已由 Leader 裁定 **B**——不改文案、`k2_scalar_colon.rs` 的 canary 继续 `#[ignore]`。报告按要求单列原文供用户裁决是否需要**方案 A**（对齐 MATLAB 文案并对齐后 un-ignore）或**方案 C**（另立"错误消息质量"专单）；**`contains("exceed")` 不得修改、不得放宽**。
   - TL 现文案：`Slicing only supported on tensors`
   - MATLAB 文案：`Index exceeds the number of array elements. Index must not exceed 1.`
2. **r13 归属**：本单按 Leader 04:34 裁定**并入 D2**（与 s11 同一能力面）。若用户改为归 D1 残项，只需改 §9 的挂载点，不影响本单结论。

### 11.4 工具改动披露（不改判据，只补覆盖）

本轮为做"60 条全覆盖"动了 `.tmp\k2index\Compare-K2Batches.ps1` **两处**（另记一条未修的残留局限），均属**取证工具**、不参与判定阈值：

1. 扫描目录清单补 `cases4`（原先只扫 `cases`/`cases2`/`cases3`，会把 13 条反证静默漏掉，报出 `ONLY-B` 而不是漏报——这次正是靠它暴露的）；
2. `Read-SummaryExits` 的 case 名正则 `^(c|s|p|q)\d+_` 补 `r`（否则 13 条反证的 exit 全读成 `<none>`）；
3. **该工具残留的已知局限（保留，勿删）**：case 清单是从 `cases\` + `cases2\` + `cases3\` + `cases4` 四个主账目录**枚举**出来的，**不认 `cases5\`**。因此对它直接跑 `-TagA down_before -TagB down_after` 会拿 60 条主账去对 3 条下游批，产出 `ONLY-B=60` 的**空对空**结果（`compare_down_before_vs_down_after.md` 即此产物，已作废、仅作"工具覆盖不全"的证据保留）。3 条下游 canary 因此改为逐条直读文件对照，落盘 `compare_down_manual.md`，判据不变。
   - **为什么不顺手修**：它不影响本单任何结论；而"顺手改工具"和"顺手改判据"在复核者眼里长得很像，宁可留一条显式局限 + 一份手工对照，也不给下一轮增加"到底改过什么"的核账成本。
   - 若后续要把下游 canary 常态化，正确做法是给该脚本加 `-CaseDirs` 参数（与 `Invoke-K2All.ps1` 对齐），**由那条专单去改**，不塞进本单。

**分类判据（SAME/FIXED/REGRESSION/STILL-FAIL/CHANGED-ERR 的定义）与任何期望值均未改动。**

### 11.5 剩余动作（顺序固定，不并行）

1. 等 `runtime-lead` 的 13+23 格跑完；
2. 跑 `cargo test -p tl-kernel --lib` + 5 个基线 bin `--no-fail-fast`，逐 bin 报数，`mex_probe` 的 `#[ignore]` 单列为 K12 预期红；
3. 跑 `cargo run -p xtask -- layers`，违规边数必须 0；
4. 回填 §10 的 `【待执行】`，再出最终定论；若 (2)(3) 有红，按「红是谁的」重新归属，**不预填、不猜**。
5. `known-asymmetry`（赋值侧）与诚实登记 C（显示形态）各开一条登记，不塞进本单。

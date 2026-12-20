# P5 行为级复核 —— 20 格期望表（**只落盘，未运行**）

> 生成时间：2026-12-09 07:4x（等待构建窗口内，未执行任何用例、未读 `target\` 产物）
> **规则（Leader 07:39）**：期望值**只许引用已落记录**并给「文件:行」；**禁重新推导**、**禁把当前 TL 行为当期望值**。
> 判据分层沿用 §19.5：**A（无 Rust Debug token）= 对齐相关**；**B（含类名）仅 11 格有口径支撑**；**C/D = 仅回归**；**禁把 20 格混成一列 PASS**。

## 0. 20 格的构成（5 函数 × 4 变异，一一对应，无遗漏无重复）

`bandwidth / ishermitian / issymmetric / symrcm / isdiag` × `char / string / cell / sparse`

| # | 用例文件 | 被测函数 | 变异 | 判据 | 期望值来源（文件:行 / 报告节） |
|---|---|---|---|---|---|
| 1 | `dl_bandwidth.m` | bandwidth | char | A + B | A：§19.5；B 类名 `char`：`verify_dlfix.ps1:53`（源自 §19 真值）|
| 2 | `dx_bw_string.m` | bandwidth | string | A + B | 同上，`string`，`verify_dlfix.ps1:53` |
| 3 | `dx_bw_cell.m` | bandwidth | cell | A + B | 同上，`cell`，`verify_dlfix.ps1:53` |
| 4 | `dz_bw_sparse.m` | bandwidth | sparse | A + B | `double`：`verify_dlfix.ps1:49-51`（`SparseTensor::class_name()` ⇒ `runmat-value\src\array\sparse.rs:843`）|
| 5 | `dl_ishermitian.m` | ishermitian | char | A + B | `char`：`verify_dlfix.ps1:54` |
| 6 | `dx_ih_string.m` | ishermitian | string | **A only** | §19.2 记红 + `verify_dlfix.ps1:67-70`（`$pendingTruth`）|
| 7 | `dx_ih_cell.m` | ishermitian | cell | **A only** | 同上 |
| 8 | `dz_ih_sparse.m` | ishermitian | sparse | A + B | `double`：`verify_dlfix.ps1:54` + `sparse.rs:843` |
| 9 | `dl_issymmetric.m` | issymmetric | char | A + B | `char`：`verify_dlfix.ps1:55` |
| 10 | `dx_is_string.m` | issymmetric | string | **A only** | §19.2 + `verify_dlfix.ps1:67-70` |
| 11 | `dx_is_cell.m` | issymmetric | cell | **A only** | 同上 |
| 12 | `dz_is_sparse.m` | issymmetric | sparse | A + B | `double`：`verify_dlfix.ps1:55` + `sparse.rs:843` |
| 13 | `dl_symrcm.m` | symrcm | char | A + B | `char`：`verify_dlfix.ps1:56` |
| 14 | `dx_symrcm_string.m` | symrcm | string | **A only** | §19.2 + `verify_dlfix.ps1:67-70` |
| 15 | `dx_symrcm_cell.m` | symrcm | cell | **A only** | 同上 |
| 16 | `dz_symrcm_sparse.m` | symrcm | sparse | A + B | `double`：`verify_dlfix.ps1:56` + `sparse.rs:843` |
| 17 | `dl_isdiag.m` | isdiag | char | A + B | `char`：`verify_dlfix.ps1:57` |
| 18 | `dx_isdiag_string.m` | isdiag | string | **A only** | §19.2 + `verify_dlfix.ps1:67-70` |
| 19 | `dx_isdiag_cell.m` | isdiag | cell | **A only** | 同上 |
| 20 | `dz_isdiag_sparse.m` | isdiag | sparse | **D（必须仍成功）** | `verify_dlfix.ps1:72`（`$expectOk` ⇒ 输出 `1`；§20 记录 `isdiag(sparse)` 仍成功）|

**分层计数（写死，防滑）**：A 适用 **20/20**；B 有支撑 **11 格**（#1-5、#2-3 已含、#4、#8、#12、#16 = 逐一：1,2,3,4,5,8,9,12,13,16,17）；A-only **8 格**（#6,7,10,11,14,15,18,19）；D **1 格**（#20）。

## 1. 「净字节」的口径（P5 要说清，不混）

- **净字节 = 同一用例、同一 exe 之外的对照**：`stderr` 的 **bytes + sha256** 与**改前基线**逐格比对，只报「变 / 未变」及新旧 bytes，**不做数值差推导**。
- **改前基线只能取**：`tl_regress_before.tsv`（8 格合法输入，C 级）与 §18.5 的 34 格实测记录；**错误格的改前字节以 `TL_before_*.stderr.bin` 为准**（若某格无 before 文件，则该项写「无改前字节，只有改后」——不得倒推）。
- **禁止**：把「净字节变化」写成「对齐证明」；`{:?}` 消失只证 A，不证对齐（§19.5、§17 结单口径）。

## 2. 「`{:?}` 残留 0」的定义（两个面，分别断言）

1. **源码面**：5 个 `.rs` 中 `unsupported input type {:?}` 的**匹配数 = 0**（`apply_patch.ps1` 收据已显示 `debug_sites_left` 0/0/0/0/0；P5 在最终树上**重算一次**）。
2. **运行面**：20 格 `stderr` 中不得出现 `CharArray(`, `CharArray {`, `Cell(`, `CellArray {`, `String(`, `Tensor(`, `Num(`, `SparseTensor(`（`verify_dlfix.ps1:48` 的 `$banned`，逐字复制，**不新增不删减**）。

## 3. 未做声明

- 本文件**未运行任何用例**、**未对最终 exe 取指纹**、**未读 `target\` 产物**。
- 期望表**未新增任何真值**：8 格 string/cell 仍是 A-only（§19.2 记红），**没有**因为「看起来该报错」就补 B。

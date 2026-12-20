# TL-L2-FILENAME-FUNC-VISIBILITY 只读普查（2026-12-09）

> 单号：`TL-L2-FILENAME-FUNC-VISIBILITY`（K13-U6 / G5 根因 ii）
> 性质：**只读普查**，本轮**未改任何一行源码**，未构建。
> 目的：先量化「修 ii（文件名必须=首函数名、且只有首函数对外可见）」的**破坏面**，再决定改不改、怎么改。
> 时刻口径：本文件内所有时刻取自 `Get-Item.LastWriteTime` / `Get-Date`，未用估算。

## 1. 两条要回答的问题

1. 仓库里有多少 `.m` 的**首函数名 ≠ 文件名**（这类文件在 MATLAB 里不可按文件名调用）。
2. 有多少**跨文件引用**指向「只作为 local function 存在」的名字（这类引用现在靠 TL 的宽松扫描才能跑，修 ii 后会变 `Undefined function`）。

## 2. 全库口径（排除 `.tmp` / `target` / `.git`）

| 指标 | 值 |
|---|---|
| `.m` 文件总数 | **1,564** |
| 含 `function` 声明的文件 | **897** |
| **首函数名 ≠ 文件名** 的文件 | **9** |
| 其中位于**源码/交付树**（`toolbox` / `demos` / `tests` / `repro` / `dist` / `frozen`） | **0** |
| 其中位于 `docs\review\`（探针/驱动，非交付代码） | **9**（见 §4） |

结论：**源码树里没有「文件名≠首函数名」的文件**；该病态布局只存在于 `docs\review` 的历史探针里。

## 3. 作用域口径（`toolbox` + `demos` + `tests` + `repro`，共 605 个 `.m`）

| 指标 | 值 | 说明 |
|---|---|---|
| 作用域 `.m` 总数 | **605** | 交付代码 + 用例 |
| 含 `function` 声明 | **542** | 其余 63 个是脚本 |
| 首函数声明条数 / 唯一名 | **542 / 521** | 21 个名字跨目录重复（同名主函数并存，与 K13-U1 同族） |
| local（非首）函数声明条数 / 唯一名 | **64 / 64** | 全部 64 个都不重名 |
| **local-only 名字**（既无同名主函数、也无同名 `.m` 文件） | **64** | 见 §5 |
| **跨文件引用位点**（指向 local-only 名字） | **0** | 三种形态分别计数，见下 |

跨文件引用按**三种形态**分别扫（判据见 §6）：

| 形态 | 正则 | 位点数 |
|---|---|---|
| 直接调用 | `(?<![A-Za-z0-9_.])NAME[ \t]*\(` | **0** |
| 句柄 | `@\s*NAME\b` | **0** |
| 字符串名（`feval`/`str2func`/`cellfun`/`arrayfun`/`structfun`/`bsxfun`） | `(?:feval\|str2func\|…)\s*\(\s*'NAME'` | **0** |

⇒ **在本仓库的 `.m` 面上，修 ii 的破坏面 = 0 个位点**（不是「小」，是「零」）。

## 4. 9 个「文件名≠首函数名」文件（全在 `docs\review\`）

| 文件名 | 首函数名 | 位置 |
|---|---|---|
| `cell_myprobe.m` | `myprobe` | `docs\review\2026-12-07-emptyarg-singleout-cells\` |
| `mlv_driver.m` | `mlv_fmt` | `docs\review\2026-12-08-failed-run-vars-binding\` |
| `mlv2_driver.m` | `mlv_fmt` | 同上 |
| `mlv3_driver.m` | `mlv_fmt` | 同上 |
| `mlv4_driver.m` | `mlv_fmt` | 同上 |
| `pa_fnA.m` | `fnA` | `docs\review\2026-12-08-premise-audit\probes\` |
| `pa_fnB.m` | `fnB` | 同上 |
| `zaw2.m` | `ztry` | `docs\review\2026-12-08-solver-zeroarg\` |
| `k13_probe_calls_user_fn.m` | `k13_probe_inner` | `docs\review\2026-12-09-format-compact-loose\` |

- 这 9 个文件**都不含 local function**（`locals=0`），是单函数探针。
- 它们**本来就不可按文件名调用**（MATLAB 亦如此）；现行走法是用 CLI `run <路径>.m` 按**路径**执行，不经名字解析 ⇒ 修 ii 对它们无行为影响（此判断**未逐一跑批验证**，见 §7 边界 ③）。

## 5. 64 个 local-only 名字（按前缀分组，明细见 `.tmp\k13\census\localonly_summary5.tsv`）

- 迭代求解器辅助（`ml_sparfun_*` 家族）：`bicg_ax`、`bicgstab_ax`、`bicgstabl_ax`、`cgs_ax`、`lsqrv_apply`、`lsqrv_minv`、`lsqrv_mtimes`、`lsqrv_norm`、`minrv_apply`、`minrv_relres`、`minrv_solve`、`qmrv_apply`、`qmrv_applyadj`、`qmrv_pre`、`qmrv_preadj`、`qmrv_rhs`、`qmrv_solve`、`qmrv_solveadj`
- 控制/系统（`control\c2d.m` / `d2c.m`）：`bilinear_sub`、`c2d_ss`、`d2c_tustin`、`d2c_zoh`、`inv_bilinear`、`solve_lin`、`sub_poly`
- 信号/图像（`signal` / `image`）：`tl_cheby1`、`tl_filter`、`tl_filtfilt`、`tl_pad`、`tl_zi`、`tl_mag`、`tl_contrib`、`tl_cubic`、`tl_kernel`、`tl_jet`、`tl_nms`
- 线性代数/稀疏：`logm_scaled`、`ordschur_swap`、`pageeig_order`、`pl_comp`、`qd_houseqr`、`qi_houseqr`、`qu_houseqr`、`emv_one`、`eq_match`、`nd_order`、`nested_fill`、`numgrid_fill`、`numgrid_inside`、`numgrid_nested`
- 统计/优化：`fcdf_one`、`tl_betacf`、`project_point`、`qp_core`、`qp_step`、`lsq_core`
- IO/报告：`fmt_fixed`、`ws_body`、`xml_esc`、`xml_num`、`dir_len`、`sicem_band_grid`、`sicem_opt`、`sickh_port_cost`

> 全部 64 个名字**没有任何跨文件引用**（§3）。即：它们只被**自己所在的文件**调用，修 ii 后仍在本文件内可见 ⇒ 行为不变。

## 6. 判据与复算方式（可复核）

- 声明解析：逐行匹配 `^\s*function\b`；首条 = 主函数；其余 = local。名字取三种形态之一（`function name(`、`function ... = name`、`function name`）。
- 首函数名与文件名比较：`[IO.Path]::GetFileNameWithoutExtension`。
- local-only：local 名字集合 **减去** 主函数名字集合；再对每个名字检查作用域内是否存在同名 `.m`。
- 跨文件位点：整行以 `%` 开头的跳过；正则见 §3；**排除**该名字在自己文件内的出现（自己声明过的名字跳过）。
- 计数方式：`List` + `Sort-Object -Unique`（**不用** `Hashtable.Count`，原因见 §7 边界 ①）。

## 7. 边界（**不得**被读成「已证明零风险」）

1. **计数实现缺陷（已作废两组中间数据）**：早期脚本（`census1.ps1` / `census3.ps1` / `census4.ps1`）把主函数名集合同时用 `Hashtable` 记账，`PRIMARY_NAME_KINDS` 打印值恒为 **1**（与逐文件样本矛盾，根因未定）。`census1` 的**不匹配清单**来自 `List`，未受影响；但 `census3/4` 的 `PRIMARY_NAME_KINDS` 一行**不可引用**。最终口径以 `census5.ps1`（List 计数）为准：`PRIM_DECLS=542 / PRIM_UNIQUE=521 / LOCAL_UNIQUE=64 / LOCAL_ONLY=64 / CROSSFILE_HITS=0`；`census6.ps1` 补句柄/字符串形态 = 0。
2. **静态扫描，未执行**：没有任何 `.m` 被运行；结论是「**文本上不存在**跨文件引用」，不是「运行时不会发生」。
3. **未覆盖动态构造的名字**：`feval(['f' 'nA'])`、变量拼名、`eval` 之类未被扫描（正则只认字面量）。
4. **未覆盖 Rust 侧注册**：若某个工具箱函数是在 Rust 侧注册/内嵌（不经 `toolbox\*.m`），「文件名=函数名」规则对它**不适用**，本普查不涉及。
5. **打包副本**：`dist\`（231 个 `.m`）与 `frozen\`（116 个）也在全库口径内，**0 个**不匹配；但它们是副本，未验证是否与源码同步。
6. **9 个探针文件的调用方式未逐一验证**：判「按路径跑、不经名字解析」是基于历史执行记录（`run <路径>`），未逐文件复跑确认。

## 8. 对修复方案的含义（**不含实现**）

- 破坏面在 `.m` 面为 **0 位点** ⇒ Leader 担心的「所有跨文件调 local 的 `.m` 从能跑变报错」在本仓库**没有实例**。
- 真正的风险点转移到**实现侧**：TL 现在如何把「目录里所有 `.m` 的所有函数」装进可见表（L2 目录扫描 / L3 解析后注册 / 缓存），改 ii 要动的是**那个注册点**，而不是 64 个 local function。故下一步应先做**代码定位（只读）**：找注册点 → 出改动清单 → 再评估是否需要构建窗口。
- 修完必须按 Leader 判据**实测**回跑 G5 原格：返 `103` ⇒ (i) 自动消解；仍 `503` ⇒ (i) 独立存在另开单。

## 9. 产物清单

| 文件 | 用途 |
|---|---|
| `census1.ps1` | 全库「文件名≠首函数名」清单（`filename_mismatch.tsv` 有效） |
| `census2.ps1` / `census_buckets.ps1` | 分布统计（`.m` 按目录） |
| `census5.ps1` | **最终口径**：`localonly_summary5.tsv` / `crossfile_local_calls5.tsv` |
| `census6.ps1` | 句柄/字符串形态引用：`handle_string_refs.tsv`（0 行） |
| `census3.ps1` / `census4.ps1` / `census_debug*.ps1` | 中间过程；`PRIMARY_NAME_KINDS` 一行**不可引用**（§7①） |

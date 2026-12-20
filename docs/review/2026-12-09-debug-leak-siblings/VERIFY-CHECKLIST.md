# DEBUG-LEAK 验收清单（pre-flight / run / post-flight）

> 用法：**按顺序逐项打勾，任一项不符就停手**，不要跳到下一步再回头查。
> 原则（Leader 06:12 认可）：**长链路验收先钉不变量，再跑被测对象**——先排除干扰项，比事后解释失败便宜一个数量级。

## 0. 不可变前提（每次跑之前重申）

- 基座 `B3569631`（`tensorlab-fmt3-B3569631-20261209-031823.exe`）**只当改前侧**，永不作改后基座。
- `target\debug\` 现役 exe **不得**当基线；构建窗口内只许看存在性/mtime，**不取产物指纹**。
- `fmt2` / `D0286B78` / `A9E30D42` 永不作构建成功或验收依据。
- 行数一律口径 B（`ReadAllLines` 或数 `0x0A` +1）；跨版本只比 **bytes + sha256**。
- 同一张表两列相符 **不是**验证；交叉验证必须换表（坑 77）。
- **同一表内两列相符只当「必要条件」，永不当充分条件**：`bytes` 与 `sha` 出自同一份收据、两个 digest 出自同一脚本、`before` 与 `after` 同表——它们相符只说明"表自己没矛盾"，不说明"表填对了"。**要充分性，必须换一张独立来源的表。**

## 1. Pre-flight（跑被测对象之前，全部只读）

| # | 检查 | 通过判据 | 实测 |
|---|---|---|---|
| P1 | 基线完好 | `tl_regress_before.tsv` 8 行与 `TL_before_*.stdout.bin` 的 bytes+sha **8/8 相符** | ok=8 bad=0（06:09） |
| P2 | 补丁落盘 | 5 文件 sha **逐个等于** `REPORT.md` §20.4(a) 期望表 | 待测 |
| P3 | 残留站点 | 5 文件 `unsupported input type \{:\?\}` 计数 **合计 0** | 待测 |
| P4 | 构建三证据 | ① cargo 退出码 0 ② exe mtime 晚于起跑 ③ 日志含 `Compiling runmat-runtime v…` 原文行 | 待测 |
| P5 | 基座非空转 | 新 exe sha **≠** numeric 交窗 exe sha（相同 ⇒ 补丁没进产物，停手） | 待测 |
| P6 | 基线不被覆盖 | 验收产物一律新 `-Tag`，不覆盖 `TL_before_*` / `TL_dl1..dl5_*` | 待测 |

**P2 期望值（改后 bytes / sha256）**| 文件 | bytes | sha256 |
|---|---:|---|
| `bandwidth.rs` | 37,050 | `8F2B7DD998DF0C66F4645D6B924D9ED767BB62EA174E1BDB13A24749086C7EB3` |
| `ishermitian.rs` | 43,352 | `2B738067F06B743100D634D320E5B6DAA34AA4BC08EE048C9AB3FA7F65079114` |
| `issymmetric.rs` | 42,162 | `3A36202F7C6EB62B3CFFE0565ED75516778F9FE6B87E60D7730864134C8D0C02` |
| `symrcm.rs` | 29,053 | `73D6BA33B80C0E4097E3C28C0DCD229A8A059B69CEBEC6B7A52225B772F6CBA3` |
| `diagonal_triangular.rs` | 44,653 | `1C05B21E8764A240B5CE206BFDCED2A57D8885EAE579D2FAB49140A3F4781FB6` |

**P2 / P4 / P5 的联动关系（缺一不可，写在判据里而不是靠人记）**

- **P2 过** ⇒ 源码层真的落盘了（5 文件 sha 逐个等于期望表）；
- **P4 过** ⇒ cargo 真的重编了那个 crate（日志含 `Compiling runmat-runtime v…` 原文行）；
- **P5 过** ⇒ 产物真的变了（新 exe sha ≠ numeric 交窗 exe sha）。

**反例三种，各自说明「单看一条会误判」**：

| 组合 | 含义 | 后果 |
|---|---|---|
| P2 过、P4 不过 | 源码改了但没重编 | **白改**（exe 仍是旧的） |
| P4 过、P5 不过 | 编了但没链进最终产物 | **编了没用**（增量/缓存/另一 profile 抢镜） |
| P5 过、P2 不过 | 产物变了但不是你要的内容 | **变了但不是你要的**（别人的改动或半成品进了产物） |

> **判定纪律（写死）：P2、P4、P5 三条须同时成立；任一不过即停手查因，不得以其余两条解释为通过。**

## 2. Run（顺序固定，不并行）

1. 发「**我起 build 了**」→ `build_dlfix.ps1 -Tag dlfix1`（`-j 1 -p tl-cli --bin tensorlab`）。
2. 构建完 → 立刻**冻结副本**到 `target\artifacts\`（文件名带 tag + 时间），记三元组（路径/bytes/sha/mtime）。
3. 发「**我起 verify 了**」（platform 同时在 MATLAB 上起 `toolbox_compare`）。
4. `verify_dlfix.ps1 -Repo <repo> -Exe <冻结副本> -ExpectSha256 <sha> -Tag dlfix1`。

## 3. Post-flight（判定口径，一个都不许省）

- **A（对齐相关）**：26 个错误格 stderr **无** `CharArray(`/`CharArray {`/`Cell(`/`CellArray {`/`String(`/`Tensor(`/`Num(`/`SparseTensor(`。
- **B（仅回归）**：14 个有真值支撑的格含期望类名；**不作对齐证据**。
- **A-only 11 格**：`dx_{ih,is,symrcm,isdiag}_{string,cell}` + `dx_cross_{string,cell}` + `dx_dot_struct` —— 只判 A。
- **C（仅回归）**：8 个 `rg_*` 与基线 **逐字节相同**（exit + stdout bytes + stdout sha）。
- **D（仅回归）**：`dz_isdiag_sparse` 仍成功返回 `1`。
- **全绿要报 N/N**；出现 `exit=124` 记**未验证**（180 s 已够长），不判 FAIL。
- 报告结论只允许 §17 的结单口径：**「5 处 Debug 泄漏已消除；其中 4 个 sparse 格转为『文案自相矛盾』，仍未对齐，根因在 L2 不接受 sparse」**，**禁写「5 处已修复」**。

## 4. 收尾

- 产物落 `docs\review\2026-12-09-debug-leak-siblings\`，新文件不覆盖旧文件（同名路径覆盖是「改前不可核」的根因）。
- 本次结果写 `REPORT-ADDENDUM-01.md`，**不动**已冻结的 `REPORT.md`（43,872 B / `DFA6DD02…5659`）。

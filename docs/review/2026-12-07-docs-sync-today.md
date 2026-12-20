# 今日文档收口（2026-12-07 下午批）＋ raw 证据链回溯审计

- 任务：`TL-DOC-SYNC-TODAY`（Leader 2026-12-07 14:48 开单；14:55 追加 raw 回溯审计）
- 执行：platform-eng-lead ｜ 时区 `+08:00`
- 约束遵守：**不改代码逻辑以外的用例/实现**、**不重写他人条目**（只做索引/登记/引用）、冲突只列不改、文档 `U+FFFD=0 / NUL=0`
- 一句话结论：8 项事实**逐项有落点**（清单见 §1）；raw 回溯审计**未发现历史丢失**（12-03 那次 5×BLOCKED 的 raw 原文在盘上，逐格核过），但**今日 14:53 真丢过一次**（已修 + 已强制）；发现 **3 处失效引用**（证据链不完整，不自行改结论，交裁）；`artifact-freeze.md` 与 toolbox 的并发编辑**最终状态已核**。

---

## 1. 八项事实 → 落点清单

| # | 事实 / 裁定 | 落点（文件 → 章节） | 状态 |
|---:|---|---|---|
| 1 | **mtime / cargo 缓存陷阱**（`run.rs` 内容未变、mtime `12:21:14→14:21:55`；mtime 也是构建正确性的一部分） | `docs/testing/artifact-freeze.md` → **§6.6(a) 锚点更正表** + **§6.6(c) 规则 A–D** + §1 摘要指针 | **已办**（14:4x） |
| 2 | **P7 无条件收口**（pre≡post 10 格逐字相同 ⇒ 排除过界） | `docs/testing/patch-status.md`（新建）→ **P7 行「已收口（含排除证据）」**；联动 `exe-ledger.md` **E-1**、`2026-12-07-frozen-rerun-runbook.md` §2 三行候选表 + §2.1 收口段 | **已办**（本次） |
| 3 | **门禁 fail-open 修复**（树状态 fail-closed） | `docs/testing/gates-semantics.md` → **§10.5**（规则 + 前后对照 + 台账写作规范 + 「门禁不报 INC ≠ 已过门槛」**过渡约束已解除**）；前后对照全文 `docs/review/2026-12-07-gate-unknown-failclosed.md` | **已办**（14:4x） |
| 3′ | **`rc=` 同名异义修复 + 三码不变量**、**`\berror\b` 不收紧** | `gates-semantics.md` → **§10.6** / **§10.7**；`gaps.md` **K-GATE-4 → 已修** | **已办**（14:5x，Leader 14:55 确认） |
| 3″ | **raw 落盘健康闸**（写失败 ⇒ 强制 INC） | `gates-semantics.md` → **§10.8**；`gaps.md` **K-GATE-5** | **已办**（本次） |
| 4 | **整数 conversion 退化规则 = 已对齐行为** | 权威真值：`docs/review/2026-12-07-K52-printf-format-g-evidence/ml_integer_degeneracy.md` **§1 规则 / §2 真值表 33 格**；索引与「不得当缺陷修回去」写在 `docs/gaps.md` 表后**「索引（非缺陷）」块** | **已校验可检索**（本次加索引） |
| 5 | **`%b` = TensorLab 扩展项** | 同上文件 **§2 表 `B_1p2i` / `B_2i`**（MATLAB 返回**空串**）；索引与禁令同 `gaps.md`「索引（非缺陷）」块 | **已校验可检索**（本次加索引） |
| 6 | **run 路径非末条表达式不回显 `ans`**（已知缺陷，归 runtime） | `docs/gaps.md` → **K-L5-RUN-ECHO**（指向任务 `TL-RUN-EXPR-ECHO`、改点 `runmat-vm`、**与 P7 无关**）；台账 `exe-ledger.md` E-1 | **已办**（本次） |
| 7 | **显示形态差异（ans 块式 vs 行内）＝待裁决** | `docs/gaps.md` → **K-DISPLAY-ANS**（唯一受力断言 `crates/tl-commands/tests/engine_contract.rs:229`，**app-ide 域**，改形态须等价替换 + 用户批准，严禁弱化成 `contains("ans")`） | **已办**（本次） |
| 8 | **runner 用例级 known 机制** | `docs/gaps.md` → **K-RUNNER-KNOWN**（机制意图 + **KNOWN-CASE ≠ PASS**；落定后改引用回填） | **已办**（本次，待回填） |
| — | 并发编辑准则 | 本报告 **§5** | **已办**（本次） |

> 索引纪律：上述每条**只在所列位置给权威表述**，其它处（台账、runbook、patch-status、本报告）**只引用不重写**。唯一例外是"删除/更正旧错误表述"——那些按 §3 走裁决，不自行改。

---

## 2. raw 证据链回溯审计（Leader 14:55 追加要求）

### 2.1 方法

对 `docs/**/*.md` 全文正则提取所有 `docs/review/...` 与 `.tmp/...*.md` 引用（84 条路径），逐个 `Test-Path`。**只审计"引用存在性"，不重跑任何 stage**。

| 项 | 数 |
|---|---:|
| 引用的 md 路径（去重） | **84** |
| 实有 | **75** |
| 缺失 | **9** |
| 其中「占位/通配写法」（非真实路径，不算缺陷） | 4（`.tmp/skip-semantics/V1/V2/N1/S1-S4*.md`、`.tmp/unknown-test/docs/reg1..reg4.md`、`.tmp/unknown-test/docs/rev-<变体>-PRE.md`、`docs/review/<层>-<项>.md`） |
| **真缺失** | **3**（见 §2.3） |

### 2.2 12-03 那次「5 阶段 BLOCKED」的 raw —— **在盘上，未丢失**

`docs/review/P0A-gates-raw.md`（23,229 B）**含该轮完整段落**：

```
## ===== 本次运行：20261203T141546Z-12238（2026-12-03 14:15:46 UTC）=====
## stage: preflight        （Linux 6.18.58.1-microsoft-standard-WSL2 x86_64；rustc 1.100.1）
...
L100 | check   | BLOCKED | — | —
L101 | layers  | BLOCKED | — | —
L102 | test    | BLOCKED | — | —
L103 | compare | BLOCKED | — | —
L104 | gui     | BLOCKED | — | —
```

⇒ **不是静默丢失**。附带更正一个我自己的统计口径错误：我先前用 `## 本次运行` 计数得"4 段"，漏掉了这一段——因为 **`gates.sh` 的段落头是 `## ===== 本次运行：… =====`（带 `=====`）**，与 `gates.ps1` 的 `## 本次运行：…` 不同写法。**按正确正则，该文件含 5 个运行段（含 20261203T141546Z）**。这类"不同工具不同段落头"本身就是下一批要统一的格式债。

### 2.3 三处引用异常（**15:1x 按 Leader 复核更正：2 条是"引用写错"，1 条是真缺失**）

> **更正说明（重要）**：本节初版把三条都写成"文件缺失"，**其中两条是我的检索方法错误**——不是文件不存在。两种严重度完全不同，混为一谈会让人误判整份证据链。原判已撤回，逐条见下。

| # | 引用方 | 实际情况 | 严重度 | 处置 |
|---:|---|---|---|---|
| 1 | `docs/testing/artifact-freeze.md` §6.5 | **引用写错（文件一直在）**：原引 `2026-12-07-lapack-eig-a2-probe-results.md`，真实文件是 `docs/review/2026-12-07-a2-probe-results.md`（**11,961 B**，mtime 12:38:56，`Test-Path -LiteralPath` = True） | 改一行字，证据链完整 | **已修正**（15:1x 把 §6.5 引用改为真名） |
| 2 | 同上 | **引用写错（文件一直在）**：原引 `2026-12-07-lapack-eig-a2-pure-rust-schur-order.md`，真实文件是 `docs/review/2026-12-07-a2-pure-rust-schur-order.md`（**10,934 B**，mtime 12:27:58，`Test-Path` = True） | 同上 | **已修正**（同上） |
| 3 | `docs/review/2026-12-06-gates-v0.8.md` | **真缺失**：`docs/review/2026-12-06-全量分桶统计-toolbox-lead.md` —— `Test-Path -LiteralPath` 返回 **False**；`docs/` 下 `*分桶统计*` 零命中 | 结论保留但**不可复核** | 按 Leader 裁走 (b)：标「**未落盘·不可复核**」，结论不动；登记 `gaps.md` K-DOC-1 |

**我的检索错在哪（可复现）**：
- `PATCHES.md`：用了 `Get-ChildItem -Filter 'PATCHES*.md' -Recurse -Depth 1` ⇒ **`third_party/runmat/PATCHES.md` 在第 2 层被截掉**（真实：31,249 B，mtime 13:56:22）。
- 两份 A2 文档：用了 `Name -match 'lapack-eig-a2'` ⇒ **我假设文件名带 `lapack-eig-` 前缀**，实际文件名是 `2026-12-07-a2-*`，故零命中。

⇒ **教训（已写进 §5 准则）**：报"缺失"必须先写清**搜索命令与范围**，并给出按文件名**精确 `Test-Path`** 的正向结果；**没做过 `Test-Path` 的"零命中"不得记为缺失**。

### 2.4 今日真丢过一次（已修 + 已强制）

14:53 我对 `.tmp\rcfix\N_ASSERTS_INC.md` 写 raw，**该目录当时不存在** ⇒ 原 `Write-RawNoBom` 每写一次抛一次异常，**raw 0 字节、stdout 结论完整**。这正是 Leader 说的"缺失的证据连被质疑的机会都没有"。
处置：父目录自动创建 + **写后读回校验** + `RawSick` ⇒ **强制 INC(rc=3)**，负对照 R-A/R-B/R-C 见 `gates-semantics.md` §10.8。这条**不是纸面规则**：R-A 实测阶段行 PASS 也被拉成 `INCONCLUSIVE / 3`。

---

## 3. 一致性自检与冲突清单（**只列不改**）

### 3.1 已消除的重复表述（同事实→单权威）

| 事实 | 权威位置 | 改为引用/不再重复的位置 |
|---|---|---|
| P7 状态 | `docs/testing/patch-status.md`（P7 行） | `exe-ledger.md` E-1、`runbook` §2/§2.1、本报告 §1 |
| 树状态 fail-closed 规则 | `gates-semantics.md` §10.5 | `runbook` §2.1（改为引用 + 结论）、`exe-ledger.md` E-2 |
| `rc=` 三码不变量 | `gates-semantics.md` §10.6 | `gaps.md` K-GATE-4（只写"已修 + 指向 §10.6"） |
| raw 必须落盘 | `gates-semantics.md` §10.8（机器强制） + §7（引用纪律） | `gaps.md` K-GATE-5 |
| 整数退化 / `%b` | `ml_integer_degeneracy.md` §1/§2 | `gaps.md`「索引（非缺陷）」块（只索引） |
| 4 条极点 known-difference | `artifact-freeze.md` §6.5 | 本报告不复述数值 |

### 3.2 争议项处置（**15:1x 按 Leader 裁定更新**）

| # | 议题 | 我的初判 | Leader 裁定 | 现状 |
|---:|---|---|---|---|
| C1 | 补丁登记处 | 「全仓无 `PATCHES.md`」⇒ 新建 `patch-status.md` 当权威 | **撤回**：`third_party/runmat/PATCHES.md`（31,249 B，13:56:22）**一直存在**，P7/P8/P9/P10 都登记在里面；`patch-status.md` **降级为视图**，首行必须写明权威来源 | **已改**：`patch-status.md` 标题改「视图（非权威）」，首行写权威路径 + sha，并留痕我的检索错因 |
| C2 | §6.5 证据文件 | 「两份 A2 证据文件不存在」 | **撤回前两条**：它们是**引用写错**（真名 `2026-12-07-a2-probe-results.md` / `...-a2-pure-rust-schur-order.md`）；**第三条算真缺失**，按 (b) 标「未落盘·不可复核」 | **已改**：§6.5 引用改真名；`gaps.md` K-DOC-1 重写为「2 条引用错误（已修正）+ 1 条未落盘」 |
| C3 | 段落头格式不一（`gates.sh` 用 `## ===== 本次运行：` / `gates.ps1` 用 `## 本次运行：`） | 建议统一 | **历史 raw 是证据，改格式等于改证据**：原文一个字符都不动；只在准则里定义"今后统一格式"，登记为格式债 | **只记债**，`P0A-gates-raw.md` 未动 |
| C4 | `P0A-gates-raw.md` 旧段带 BOM + `BLOCKED` 判定 | 已由 ERRATA 覆盖 | **同意**：原样保留、不删不改 | 未动 |

## 4. 并发编辑核对（Leader 14:53 要求）

| 文档 | 今天改过它的人 | 最终状态 | 核对依据 |
|---|---|---|---|
| `docs/testing/artifact-freeze.md` | **我**（§6.6 + §1 指针 + §6 抬头口径块）、**toolbox-lead**（§6.7 + §6.1 FFFD 修复） | **已核，无覆盖** | 46,460 B 时点 sha `997C2720…DB8D97`（与 toolbox 报的一致）⇒ §6.6 L296 / §6.7 L331 / §7.1–7.4 L355/364/374/379 全在；规则 A–D 逐条命中；FFFD=0、NUL=0。**我加口径块后**：47,068→现 392 行、sha `B2489387…DF98D1`（Leader 已独立复核） |
| `docs/gaps.md` | **numeric-core-lead**（K 系列今日多条）、**我**（K-GATE-4 改已修 + 新增 K-GATE-5/K-DOC-1/K-L5-RUN-ECHO/K-DISPLAY-ANS/K-RUNNER-KNOWN + 索引块） | **已核，无覆盖** | K 行总数 **60**；抽查 K13/K34/K44/K45/K48/K52 **全部在场**；FFFD=0、NUL=0 |
| `docs/testing/gates-semantics.md` | **我**（§10.5–§10.8） | **已核** | 10 个 H2 / 13 个 H3；§10.1–§10.8 齐全；FFFD=0、NUL=0 |
| `docs/testing/exe-ledger.md` | **我**（第 31 行 + 勘误 E-1..E-4） | **已核** | 7 条 SHA 行原样保留（正则计数=7）；只追加 |
| `docs/review/` 新增报告目录 | 多人（numeric / runtime / toolbox / 我） | **各自独立文件，无同名冲突** | 均为新增独立文件名；本报告亦独立命名 |
| `docs/testing/patch-status.md` | **仅我**（新建） | 新增 | 2 个 H2、27 行、FFFD=0 |

> **局限（照实说）**：我没有这些文件的第二副本，所以"无覆盖"的证据形态是**"逐节在场 + SHA + 行数"**，不是"与备份逐字节比对"。因此**从本次起**：改共享文档前先算 SHA 留痕，改完复核并报新三元组。

---

## 5. 共享文档并发编辑准则（Leader 批，落成文字）

**适用文件（点名）**：`docs/testing/artifact-freeze.md`、`docs/gaps.md`、`docs/testing/toolbox-testing-guide.md`、`docs/testing/gates-semantics.md`、`docs/testing/patch-status.md`（新增，本准则同样适用）。

**动作序列（五步，不得跳）**：

1. **读**：`read_file` 读全目标段，确认要插入的锚点文本存在且唯一。
2. **算 SHA 留痕**：记下改前 `sha256 + 字节 + 行数`（行数用 `(Get-Content -Encoding UTF8).Count` 口径）。
3. **`workspace_meta(action="lock", path=<文件>)`**：拿独占锁（默认 300 s 超时）；拿不到说明有人在改，**等**，不要"直接写"。
4. **改**：优先**追加**（只增不改）；必须插中间时用"按行号插入"，改完全文复核 **标题数 / 行数 / `U+FFFD` / `NUL` / 新 SHA**。
5. **`unlock`**，并在交接处（任务 `note` 或消息）报**新三元组**。

**三条禁止**：
- **禁止**无锁直写（今天 `artifact-freeze.md` 差点因此分叉）。
- **禁止**用 `split("`n")` 统计行数（末尾换行会多算 1 行，已在 §6 抬头写死禁用）。
- **禁止**用"整体覆盖式 write"改共享文档（`write_file` 覆盖 = 抹掉别人的新增段落；只能追加或按行插入）。

**第四条禁止（Leader 2026-12-07 15:07 新增，因我本次翻车）**：
- **禁止**把"我没找到"写成"项目里没有"。报「文件缺失」必须三件齐全：① **搜索命令原文 + 范围**（含 `-Depth`/`-Recurse`/路径）；② 按文件名**精确 `Test-Path -LiteralPath` 的返回结果**（True/False 都要贴）；③ 若 True，附**字节数 + mtime + sha256 前 16 位**。
- **没做过 `Test-Path` 的"零命中"不得记为缺失**，只能记「未定位」，且必须写明"未定位 ≠ 不存在"。
- 同一条纪律适用于"某某不存在/PATCHES.md 没有/某报告没写过"这类**否定式断言**——否定式断言比肯定式更贵，因为错了会把整个证据链判死。

**改完必须做的「三件自检」（Leader 2026-12-07 15:26 定为硬规矩，不再靠偶然发现）**：

| # | 自检 | 命令形态 | 不通过的含义 |
|---:|---|---|---|
| 1 | **标题唯一性** | 对每级标题计数：`([regex]::Matches($s,[regex]::Escape('## X'))).Count`，期望 **=1** | ≥2 ⇒ 发生"前置/重复插入"（E-9 就是这么发现的） |
| 2 | **表格行计数** | 用**行首精确匹配**而非全文匹配：`$_ -match '^\| \*\*P3\*\* \|'` | 用全文 `-match` 会把说明单元格里的同名 token 也数进去，产生假重复（Leader 15:26 指出我把 §1 分类表里的 `**P2**` 当成了重复行） |
| 3 | **sha + 三元组** | `Get-FileHash` + `ReadAllBytes().Length` + `ReadAllLines().Count` + `LF/CRLF/FFFD/NUL/BOM` | sha 变了**不代表改对了**；前两件不过时，sha 再新也不算完成 |

- 三件缺一，**不得宣称"已改完"**；报告里要把三件结果一起贴出来（不是只贴 sha）。
- 切片类改动（`Substring`/区间替换）额外要求：**先校验 `IndexOf` 返回值 `-ge 0` 且 `s < e`**，否则 `Substring(0,$null)` 会被当成 0，把新内容**前置到文件开头**（E-9 的真实成因）。
**发现冲突时**：**停止写入** → 在 `docs/review/` 记一条冲突（时间 + 双方内容 + 建议）→ 报 Leader 裁。**不自行和解、不取平均。**

---

## 6. 自检

1. 8 项是否逐项有"文件 + 章节"？→ 是（§1 表，含 3 项子项）。
2. 同一事实是否只留一个权威？→ 是（§3.1 六条）。
3. 是否有我擅自改掉的旧结论？→ **无**；4 条冲突全部只列（§3.2），P7/§6.5 结论一字未改。
4. raw 审计是否给出"应有/实有/缺失"？→ 是（§2.1：84 / 75 / 9）。**15:1x 更正**：9 条里真缺失只有 **1** 条（"全量分桶统计"），另 **2** 条是我把"引用写错"误报成"文件缺失"（文件一直在，`Test-Path`=True），已修引用并撤回（见 §2.3 / §7）。
5. 缺失是否进 `gaps.md`？→ 是（**K-DOC-1**，15:1x 重写为「2 条引用错误（已修正）+ 1 条未落盘」），并写明"只有结论、没有原始文件"。
6. 编码：本报告 FFFD=0 / NUL=0 / 无 BOM；被改文档全部复核。
7. 是否改代码/用例/实现？→ 只改 `tools/gates.ps1`（Leader 14:50/14:55 授权范围：`rc=` + raw 健康闸）；**用例零改动**。
---

## 7. 更正记录（2026-12-07 15:1x，Leader 复核后）

**性质**：本节是本报告**唯一**的更正入口。§1–§6 正文中与本节冲突处，**以本节为准**。

| # | 我先前的错误（原文） | 事实（实测） | 严重度 | 处置 |
|---:|---|---|---|---|
| E-5 | 「本仓库没有 `PATCHES.md`，全仓核对无结果」 | **`third_party\runmat\PATCHES.md` 存在**：31,249 B / mtime 2026-12-07 13:56:22 / sha256 `9266429D6D715B45…` / 203 行；P7(L93)、P8(L105)、P9(L116)、P10(L127) 均登记在案 | **双权威风险**（我已新建 `patch-status.md` 自称权威） | 撤回；`patch-status.md` **降级为视图**，首行写「权威在 `third_party/runmat/PATCHES.md`」 |
| E-6 | 「`2026-12-07-lapack-eig-a2-probe-results.md` 不存在」 | **存在**（真名无 `lapack-eig-` 前缀）：`docs\review\2026-12-07-a2-probe-results.md` = 11,961 B / mtime 12:38:56 / `Test-Path`=True | 把"引用写错"误报成"证据缺失" | 撤回；§6.5 引用改真名 |
| E-7 | 「`2026-12-07-lapack-eig-a2-pure-rust-schur-order.md` 不存在」 | **存在**（真名同上规律）：`docs\review\2026-12-07-a2-pure-rust-schur-order.md` = 10,934 B / mtime 12:27:58 / `Test-Path`=True | 同上 | 撤回；§6.5 引用改真名 |
| — | 第三条（`2026-12-06-全量分桶统计-toolbox-lead.md`） | **确实不存在**：`Test-Path`=False，`docs\` 下 `*分桶统计*` 零命中 | — | **维持原判**，按 (b) 标「未落盘·不可复核」 |

**错因（可复现，不是"手滑"）**：
1. `PATCHES.md`：`Get-ChildItem -Filter 'PATCHES*.md' -Recurse -Depth 1` ⇒ **`-Depth 1` 只到根的第 1 层子目录**，`third_party/runmat/PATCHES.md` 是第 2 层，被截断。正确做法：`-Recurse` 不限深度，或直接 `Test-Path 'third_party\runmat\PATCHES.md'`。
2. 两份 A2 文档：`Where-Object { $_.Name -match 'lapack-eig-a2' }` ⇒ **把"我预期的命名"当成了"实际命名"**，pattern 本身就把真名排除在外。正确做法：按**引用里的完整字符串**做 `Test-Path`，命不中再降级为模糊搜。

**已落地的加固**：§5 新增「第四条禁止」（报缺失必须贴搜索命令 + `Test-Path` 正向结果；"零命中 ≠ 不存在"）；`docs/gaps.md` K-DOC-1 已重写为「2 条引用错误（已修正）+ 1 条未落盘」。

**未改动的部分（防过度更正）**：C3/C4 依裁**原样保留**（`P0A-gates-raw.md` 一个字符未动）；§1 的 8 项收口事实、§2.1/§2.2 的 raw 审计数字、§4 并发核对结论均不受本次更正影响。
### 7.1 追加更正 E-8（2026-12-07 15:2x）：**我自己违反了一次并发准则**

| 项 | 内容 |
|---|---|
| 事实 | 给 `docs/testing/patch-status.md` 加「验收门（Leader 15:14）」说明时，**未 `lock` 直接写**；且脚本里 `$i` 取值为 `-1`（未命中）时，`$tl[$i]` 在 PowerShell 中**取的是末行**而非报错，导致说明被贴到文件末尾脚注行（L27「三者分工」句尾），而不是目标行（L25 `TL-FIX-PRINTF-G`）。 |
| 发现方式 | 写后复核「该行是否含新文字」时发现目标行未变、脚注行变长；随即按行定位确认误贴。 |
| 修正 | 加锁后：① 从 L27 摘除误贴内容、脚注原样还原；② 用 `TrimStart().StartsWith('| \`TL-FIX-PRINTF-G\`')` 精确定位后写入 L25；③ 复核行数 27 不变、FFFD=0、NUL=0。 |
| sha 链 | 误写态 `95507FB0A99F29901F86200A9EA235E85D6D4226F984F89AA713EB942789742F` → 修正态 `B124464BFFA829CBD82BC5E76C21CF9B3D7B2BF3EF8DFB0A0F7F635C17DAA53D`（3,996 B / 27 行 / LF=27 / CRLF=0） |
| 教训 1 | **写共享文档先 `lock`，没有"小改可以例外"**——本条违反的正是我在 §5 第 3 步自己写下的规则。 |
| 教训 2 | **负索引不报错而是"取末行"**：谁用 `$arr[$i]` 定位行，**必须先断言 `$i -ge 0`**，否则改动会"成功了但改到了别的行"——这比直接报错危险，因为它静默。 |

### 7.2 追加更正 E-9（2026-12-07 15:2x）：清单 §1 重写时的**静默误贴**

| 项 | 内容 |
|---|---|
| 事实 | 按 Leader 15:21 裁定重写 `docs/review/2026-12-07-exe-accept-printfg-checklist.md` §1 时，脚本里写成 `$s=t.IndexOf(...)`（漏 `$`，被 PowerShell 当成命令名报错但**不中断**），`$s/$e` 为空 ⇒ `Substring(0,$null)` 视作 0、`Substring($null)` 视作 0 ⇒ 新 §1 块被**前置**到整份文件之前，形成"两份 §1"。 |
| 发现方式 | 自检 `P1..P9` 计数应为各 1 次却出现 2 次；`## 1. 结论计算` 出现 2 次。 |
| 修正 | 定位标题 `# \`TL-EXE-ACCEPT-PRINTFG\`` 的下标（1,044）> 0 ⇒ 判定有误贴前缀 ⇒ 摘除前缀；再按 `## 1.`/`## 2.` 正确区间替换；复核结构：标题与 §0/§0.1/§1/§2/§3/§4/§5 **各出现 1 次**，章节顺序正确，末行仍为「待放行」。 |
| sha 链 | 初版 `CEF9B8F7C694933AF1399190F4A1F400DEE56A7D24AB4BE411C9DD4F348BC54B` → 误贴态 `7BF77F0C6ECE0D9053D7080A36EC93E8F9D0FCAFCFB8D49A3679F77A88A87E7A` → 修正态 `54498BA7CDBA4EAC0F1DACEEF620784902CAA1BFDD21F3BAF779CB9974D2B6E2`（9,528 B / 96 行） |
| 教训 | **`IndexOf` 返回值必须校验 `-ge 0` 且 `s < e` 才允许切片**；切片类改动做完必须做**结构自检**（章节计数 / 编号计数 / 末行），只看 sha 变了不算验证通过。 |

### 7.3 追加更正 E-10（2026-12-07 15:40）：**影子验证没生效，4 次真实 `cargo test` 被拉起**

| 项 | 内容 |
|---|---|
| 事实 | 做 `TL-GATE-TEST-JOBS` 的并发度负对照时，我建了 `cargo.cmd` 影子并放进 PATH 首部，**但没加 `-NoToolFallback`**。`tools/gates.ps1` 的「环境补救」把 `C:\Users\admin\.cargo\bin` 重新塞回 PATH 并**盖掉影子** ⇒ 15:40:33–15:41:11 的 4 个用例各自起了 **一次真实 `cargo test --workspace`**。 |
| 发现方式 | 读 T1 的 raw 前几行，看到 `环境补救 | git => …；rustc => …` 与 `cargo 路径 | C:\Users\admin\.cargo\bin\cargo.exe`，且 cargo 版本行不是我的 `[SHIM-CARGO] args: -V`。 |
| 处置 | 按「`StartTime ≥ 15:38` 且 `Id ≠ 18084`（numeric 的构建）」过滤，**只终止我自己的 powershell 进程**（5488/8848/16880），未触碰他人的 cargo/rustc。 |
| 损害实测（非推断） | `target` 全量扫描：**15:37:46 → 15:43 之间 0 个文件写入**（`incremental` 同窗口 0 变更）；`.cargo-lock` 可独占打开（无锁残留）；numeric 的 `cargo 18084` 在其 5 个 test bin 于 **15:37:46** 全部落盘后已自然结束；`live exe` 仍 13:28:13 ⇒ **无产物污染**。 |
| 性质（Leader 16:31 认定） | 不是「运气好」，是那 4 次 `cargo test --workspace` **还没来得及写盘就被终止**；同样窗口若撞在链接阶段，毁的是别人的产物，**不可逆**。 |
| 教训 | **「我放了影子」≠「跑的是影子」**。通过判据两条缺一不可：① 被调命令的**实际参数落盘** ② 运行前后 `Get-Process cargo,rustc` 为 **0**。已落 `gates-semantics.md` **§4.4 通则 1**。 |

### 7.4 追加更正 E-11（2026-12-07 15:4x）：**我把工具 shell 的 `PATH` 改坏并残留，导致 4 次调用零输出挂死**

| 项 | 内容 |
|---|---|
| 事实 | 为跑影子我执行过 `$env:PATH='<shim>;C:\Windows\system32;…'`。该进程环境在**后续命令里仍然有效**，于是 `-Stage preflight` / `-Stage asserts` 多次出现 **60–240 s 零输出、无退出码**。 |
| 误判风险 | 这种「零输出挂死」**看起来极像被测对象回归**（我一度怀疑是我刚改的 `asserts` 路径）。 |
| 排除方式 | 从注册表恢复 `PATH`（`[Environment]::GetEnvironmentVariable('PATH','Machine')` + `'User'`）后，`-Stage asserts`（缺 `-Exe`）**8 s 内正常返回 `FAIL rc=2 + EXE-REQUIRED: asserts`** ⇒ 证明挂起是环境被我自己改坏，不是脚本回归。 |
| 教训 | **环境变量改造只在子进程作用域内做**；改完必须回读 `$env:PATH` 并贴原文。已落 `gates-semantics.md` **§4.4 通则 2**，并**同时更正了 §4.3 那段探针的「仅影响本子进程」注解**（工具 shell 里执行时会残留）。 |

### 7.5 由 E-10 / E-11 产生的两条通则（权威在 `gates-semantics.md §4.4`）

1. **影子验证通过判据**：① 实际参数落盘 ② 真实进程镜像 = 0。两条缺一不得宣称「验证通过」。
2. **环境变量只在子进程作用域内改**：禁用工具 shell 持久改 `PATH`；改完回读并贴原文。

> 本节只做索引，不复述原文；两处冲突时以 `gates-semantics.md §4.4` 为准。

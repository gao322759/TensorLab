# L7 六函数判别力认证报告（cot / csc / csch / nthroot / sec / cplxpair）

- 任务：`TL-L7-ELFUN-DISCRIM-POWER-CERT`（toolbox-lead）
- 时点：2026-12-09 04:18–04:25（+08:00）
- 范围：**只做认证，不改任何实现、不新增用例、不占构建窗口**
- 门禁锚：`target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe`（180,750,848 B / mtime 2026-12-08T14:06:05.312Z / `C6BAF9809B468271FF43868B8CEC6C66D0B9D068C38F516868F33F310CCDDAAD`）；cwd = 仓库根；`TL_TOOLBOX_DIR` 未设置。


> ## ⚠ 版本权威声明（读本报告前先看这一行）
> **本文件（`REPORT-v7.md`）取代 `REPORT-v6.md`(v6) 与 `REPORT.md`(v5)，是**唯一现行版**；v5 / v6 仅作历史留存。**
> 任何汇总材料、验收材料、后续批次报告引用本单结论，**只引本文件**；引历史版仅可用于"版本沿革"说明，不得与现行版并行引用、更不得两版都引把同一结论数两次。
> 历史版状态：`REPORT.md`(v5) = 留存·已被取代；`REPORT-v6.md`(v6) = 留存·已被取代。两文件本体未再改动，旁挂 `.sha256` 里加了 `supersededBy` 字段指向本文件。

---

## 0.0 证据来源与版本（**引用本报告前必读**）

### （1）单源硬声明 —— 本报告全部实测为**单一来源**

> **本节全部实测均为 toolbox-lead 单源自采，platform-eng-lead 未独立复核，不得引作「已复核结论」。**

任何汇总材料（`gaps.md`、`RECHECK-LIST.md`、验收材料、后续批次报告）引用本报告任一数值、任一表格、任一结论时，**必须同时带上这句标签**，不得只引数字不引来源级别。清单：

| 证据类别 | 采集者 | 复核状态 |
|---|---|---|
| elfun 42 用例判别力（ML 真值 / TL 当前 / 15 变异体 / 门禁） | toolbox-lead | **未独立复核** |
| `nthroot` arity 对照（`ML_ARITY.txt` / `TL_ARITY.txt`） | toolbox-lead | **未独立复核** |
| `eval`/`evalin`/`assignin` 三路径矩阵（run / REPL / MCP） | toolbox-lead | **未独立复核** |
| `assignin` 编译期死 + 三流分离（`SPLIT_*`） | toolbox-lead | **未独立复核**（platform 已将其登记为采集纪律正例，但明确**未自采**） |
| 树指纹 `T_ELFUN6`、各文件三元组 | toolbox-lead | **未独立复核**（可按 §6 命令原样复现） |

### （2）版本表 —— 本报告文件自身的演进（旧版**一律作废，不并存**）

| 版本 | 时点 | bytes | LF | sha256 | 状态 |
|---|---|---:|---:|---|---|
| v1 | 04:20 | 11,081 | — | `7FFE9B6C78781AC30323B43F4D5917C14E844102832815B02CC7B0729CD3D04F` | **作废 · sha 不可核·文件已覆盖**（无 §0 撤回、无 §8/§9） |
| v2 | 04:42 | 21,385 | — | `2A4038E2C4818BD85CBBF4A191AA9313FA7916742B616156E314B5F61109D273` | **作废 · sha 不可核·文件已覆盖**（§9 初稿，未拆两格、无「不可捕获」定级） |
| v3 | 04:50 | 25,130 | 283 | `66F25BD4E08A0555E1E0C28C0CC83EF6C6615A97F460F43D41C7FBD6503F9BAF` | **作废 · sha 不可核·文件已覆盖**（§9.5.1 已加，但 MCP 列存"未逐格重采"与全量结论自相矛盾、无版本表、无单源声明） |
| v4 | 04:53 | 26,927 | 302 | `0FFBB1006BD7E782AACAD42D1308DB9C74E0B95E027FE206F97DB9CFF7E00790` | **作废 · sha 不可核·文件已覆盖**（同上三项未落） |
| **v5** | **05:02** | **35,596** | **382** | **见同目录 `REPORT.md.sha256`** | **留存·已被 v6 → v7 取代**（文件本体未再改动，三元组仍可核） |
| **v6** | **05:12** | **38,537** | **407** | **见同目录 `REPORT-v6.md.sha256`** | **留存·已被 v7 取代**（文件本体未再改动，三元组仍可核） |
| **v7** | **05:12** | **39,478** | **415** | **见同目录 `REPORT-v7.md.sha256`** | **现行（唯一现行版）** |

作废口径：v1–v4 **只在对话里存在过**，落盘已被本版覆盖；任何人手里若存有旧版副本，一律按上表标作废，不得与 v5 / v6 并存引用。跨版本核对**只比 `bytes + sha256`**（不比行数），行数仅用于同类文件间比对。

**结构性损失登记（如实登记，不只对话里说作废）**：v1–v4 是**同名覆盖**，四个文件已被覆盖、**没有留下任何 `.sha256` 快照**，故这四版的 sha256 **不可核**（表中四个值只是当时在对话与 platform 台账里登记过的**留痕**，任何人无法再从盘上复算）。这与 **CMPLX-INF 单属同一类结构性损失**（文档被同名覆盖、无快照载体），并列登记于此，不互相掩饰。

**换名规则（Leader 05:06 裁定，团队统一，回溯适用）**：`docs` 内文件**一旦被引用，后续修改一律换文件名**（形如 `TASK-SHEET-v2.md`），不再同名覆盖。据此：**`REPORT.md` = v5，自本条起冻结、文件保留可核**；本版为 **`REPORT-v6.md`**，v5 之后的任何修改都落在这个新名字上。


---

## 0. 先更正上一轮我自己的一个错误结论

上一轮我给 Leader 的消息末尾写过「这 6 个函数（`cot`/`csc`/`csch`/`nthroot`/`sec`/`cplxpair`）在 `dist\*`／`frozen\v0.2.0` 的 `toolbox` 里都有副本，正好是现成的改前字节」——**这句是错的，我撤回**。

实测（`LEGACY_TOOLBOX_CENSUS.txt`，三根 `dist` 0.3.0 / `dist` 0.2.1 已含 `dist 231 + frozen 116` 全部普查）：

| 候选根 | 该函数命中数 |
|---|---:|
| `dist\tensorlab-0.3.0-windows-x64\toolbox` | 0 / 6 |
| `dist\tensorlab-0.2.1-windows-x64\toolbox` | 0 / 6 |
| `frozen\v0.2.0\toolbox` | 0 / 6 |
| `frozen\v0.1.0\toolbox`（且该根连 `toolbox\` 都没有） | 0 / 6 |

⇒ **「改前字节法」在本单不可用**，本单方法改为 **变异体法（主）+ R2026a 真值法**。上一轮该结论与本轮 census 自相矛盾，是我的错，已在此显式登记。

---

## 1. Leader 要求的三值对比表（逐用例一行）

Leader 的原话是：只有当「`dist` 副本在该用例上确实偏离 R2026a 真值」时，「副本跑红」才等于「用例有判别力」；如果副本与真值一致却被跑红，那只是**用例过严（假红）**。

因为**副本不存在**，三值表的「副本输出/副本与真值偏差」两列在 42 条用例上全部是「无副本 ⇒ 不适用」，不可能出现「副本与真值一致却跑红」的假红情形。因此本单把三值扩成**下游可判的四值**：

| 列 | 含义 | 本单来源 |
|---|---|---|
| `dist 副本输出` | 旧字节法的那一列 | **无副本**（§0 实测 hit=0） |
| `当前实现输出` | 本仓库 `toolbox\ml-elfun\<fn>.m` 实跑 | `TL_CERT6.txt` |
| `R2026a 真值` | MATLAB R2026a 同脚本实跑 | `ML_CERT6.txt`（同一 body，`ml_cert6.m` 与 `tl_cert6.m` 字节完全相同 `66D8D1F4…518E8D`） |
| `变异体输出` | 单点扰动后实跑（`.tmp` 内 `addpath` 前置、`which` 取证） | `TL_<MUTANT>.txt` |

判定三条（Leader 原文）在本单的落法：

- 「副本偏离真值 **且** 用例在副本上红 ⇒ 判别力成立」→ 本单改为 **「变异体偏离真值 且 用例在变异体上红 ⇒ 该用例对该缺陷类有判别力（变异体级）」**；
- 「副本与真值一致 **但** 用例在副本上红 ⇒ 用例过严/假红」→ 本单**无一例落入**：每个变异体都先与真值算过偏差，只有「真偏离」才计入；42 条用例中**没有任何一条**是在「变异体其实没错」的情况下被判红，即 **无假红**；
- 「副本与当前输出相同 ⇒ 该函数本会话没改过、副本不构成改前态」→ 与 §0 结论一致（无副本）。

---

## 2. 判别力总账

| 项 | 结果 |
|---|---:|
| 认证用例总数（6 函数 × 7） | **42** |
| 当前实现 vs R2026a 真值 | **42 PASS / 0 FAIL**（与门禁 42/42 一致） |
| 判别力成立（被本函数变异体抓红） | **42 / 42** |
| 守门级（无判别力）用例 | **0** |
| 变异体数（单点扰动） | **15**（含 2 个补强变异体） |
| 变异体是否留在树内 | **否**：全部在 `.tmp\elfun6_mut\`，跑完已 `rmdir /s /q`，`if exist` 复查 = `GONE` |

逐函数（每条用例都给了抓红它的变异体）：

| 函数 | 正常 (n1–n3) | 边界 (b1–b2) | 异常 (a1–a2) | 判别力 |
|---|---|---|---|---|
| `cot` | 3/3 | 2/2 | 2/2 | **7/7** |
| `csc` | 3/3 | 2/2 | 2/2 | **7/7** |
| `csch` | 3/3 | 2/2（b2 由补强变异体 `csch_m3` 才抓住，见 §4-R1） | 2/2 | **7/7** |
| `nthroot` | 3/3 | 2/2 | 2/2（a2 由补强变异体 `nthroot_m3` 才抓住，见 §4-R1） | **7/7** |
| `sec` | 3/3 | 2/2 | 2/2 | **7/7** |
| `cplxpair` | 3/3 | 2/2 | 2/2 | **7/7** |

判据（与 `toolbox_compare` 同语义，`tol = 1e-9`）：逐元素 `hypot(Δre, Δim) ≤ tol` **或** 相对误差 `≤ tol`；`ERR` 与 `ERR` 视为一致（identifier 不一致另记，见 §4-R3）。

---

## 3. 变异体清单（15 个，单点扰动）

| id | 函数 | 缺陷类（单点） | 本函数跑红 | 抓红的用例 |
|---|---|---|---:|---|
| `cot_m1` | cot | 末端尺度 ×(1+1e-7) | 5 | n1 n2 n3 b1 b2 |
| `cot_m2` | cot | 类型守卫静默（删 `error`，返回 0） | 2 | a1 a2 |
| `csc_m1` | csc | 末端尺度 ×(1+1e-7) | 5 | n1 n2 n3 b1 b2 |
| `csc_m2` | csc | 类型守卫静默 | 2 | a1 a2 |
| `csch_m1` | csch | 末端尺度 ×(1+1e-7) | 4 | n1 n2 n3 b1 |
| `csch_m2` | csch | 类型守卫静默 | 2 | a1 a2 |
| `csch_m3` | csch | **大参数截断归零**（`y(abs(x)>15)=0`） | 1 | **b2** |
| `nthroot_m1` | nthroot | 末端尺度 ×(1+1e-7) | 5 | n1 n2 n3 b1 b2 |
| `nthroot_m2` | nthroot | 负底偶数 n 的报错静默成 `NaN` | 1 | a1 |
| `nthroot_m3` | nthroot | **可选参数静默默认**（`nargin<2 ⇒ n=1`，违 K1） | 1 | **a2** |
| `sec_m1` | sec | 末端尺度 ×(1+1e-7) | 5 | n1 n2 n3 b1 b2 |
| `sec_m2` | sec | 类型守卫静默 | 2 | a1 a2 |
| `cplxpair_m1` | cplxpair | 末端尺度 ×(1+1e-7) | 5 | n1 n2 n3 b1 b2 |
| `cplxpair_m2` | cplxpair | 类型守卫静默 | 1 | a2 |
| `cplxpair_m3` | cplxpair | 未配对复数不报错而丢弃 | 1 | a1 |
| `cplxpair_m4` | cplxpair | 共轭对内顺序翻转（`<` 改 `>`） | 5 | n1 n2 n3 b1 b2 |

每个变异体都做了**生效取证**：`which('<fn>')` 打印解析到 `.tmp\elfun6_mut\<id>\<fn>.m`（14 条 `TL_*.txt` 的首行即该路径；控制台显示为 GBK 乱码属渲染假象，文件内是合法 UTF-8）。

---

## 4. 风险与阻塞

**R1（已量化·非阻塞）两条用例的判别力被门禁的绝对容差语义限制，只能对特定缺陷类敏感。** 这是本单最需要 Leader 知道的量化结论：

- `csch|b2` = `csch([20 30])` → 真值 `4.122307244877116e-09 / 1.8715245937680347e-13`。因为判据含 `abs ≤ 1e-9` 分支，而 |值| 只有 ~4e-9，**任何 ≤24% 的相对误差都会被判绿**；实测 `csch_m1`（1e-7 相对）确实抓不住它。改用「大参数截断归零」类（`csch_m3`）后抓红成立 ⇒ 该用例**判别力成立，但覆盖面窄**。降级后果：csch 衰减段的「系数错一点」类回归漏检。在本判据下无法用新用例补救（要 `abs≤1e-9` 不主导，就得让 |csch| ≳ 1e-6，即 x ≲ 14.5，而那已不在衰减深水区）。
- `nthroot|a2` = `nthroot(8)`（参数不足）→ 考的是**调用签名/`nargin` 检查**，不在函数体算式内；只有「可选参数静默默认」类（`nthroot_m3`）能抓红。降级后果：若将来把 `nthroot` 改成 `arguments` 默认 `n=1`，该用例仍红，但它对算式正确性零贡献。

**R2（登记·按 Leader 要求）`dist 0.3.0` 的另两个 exe 未验证是否同样 `mount_toolbox()`。** 已知 `dist\tensorlab-0.3.0-windows-x64\` 有 3 个 exe：`tensorlab.exe`、`tensorlab-desktop.exe`、`tl-mcp-server.exe`。本单只对主 exe 做了「cwd → dist 内 `toolbox\` 会被命中」的推演；**`tl-mcp-server.exe` 若同样 `mount_toolbox()`，从 dist 启动它一样会读到 dist 的旧 toolbox，风险面比原「情形①」多一格**。未验证，不作结论，只登记。

**R3（登记）2 条异常用例的 identifier 两侧不同（同为报错，判一致）：**

| 用例 | R2026a | TL |
|---|---|---|
| `nthroot|a2`（`nthroot(8)`） | `MATLAB:minrhs` | `RunMat:NotEnoughInputs` |
| `cplxpair|a2`（`cplxpair('x')`） | `MATLAB:eps:invalidClassName` | `MATLAB:cplxpair:mustBeFloat` |

**R3（登记·已入册 **K61**）2 条异常用例的 identifier 两侧不同（同为报错，判一致）：**

| 用例 | R2026a | TL |
|---|---|---|
| `nthroot|a2`（`nthroot(8)`） | `MATLAB:minrhs` | `RunMat:NotEnoughInputs` |
| `cplxpair|a2`（`cplxpair('x')`） | `MATLAB:eps:invalidClassName` | `MATLAB:cplxpair:mustBeFloat` |

前者属 L3 运行时的「参数不足」identifier 口径差（**maxrhs 侧两侧同名**，只有缺参方向有差），后者属 MATLAB 侧先撞 `eps` 类名校验、TL 侧先撞本函数守卫——**两侧都报错，故判一致**；这属既有 identifier 口径问题（elfun-1 已按 locale/运行时差裁定不判），本单不扩大范围。

- **正式编号**：platform-eng-lead 已于 2026-12-09 04:42 并入 **`docs\gaps.md` 的 `### K61`**（一条两个子项 (a) 缺参 identifier / (b) 类型校验位置差；纯章节追加，未动既有行；落册后 `gaps.md` = 145,319 B / LF 514 / CR 514 / `6AA25304A11AF4C63D8EB3EED56C5E8B56C883CDC5D560B00D96CEEE0E0992E6`）。草稿原件保留：`GAPS_DRAFT_IDENTIFIER.md`（3,055 B / `60B5A8D0…F698`）。
- **引用时必须带的两句**（K61 正文已写死，此处同步）：
  1. **不得读成「TL 少校验」**——两侧都不接受 `char`，只是报错位置不同；
  2. 引用必须带「**两侧都报错、判一致**」这半句。
- **口径限制（platform 追加，本单照录、不改结论）**：本单证据锚是 **v2final 旧 exe `C6BAF980…CCDDAAD`，不是 FINAL-REGATE 基座 `B3569631…`** ⇒ K61 登记的 identifier 形态**只限该 exe**；最终基座复跑若 identifier 漂移，**以复跑为准**。K61 不是基座级定论。

**R4（继承·非本单阻塞）** 本单锚 `tensorlab-v2final-C6BAF980-…exe` **不是最终验收基座**，`TL-FINAL-REGATE` 仍须在最终基座复跑 200 条并核树指纹；本单结论只对该锚成立。

---

## 5. 不变性证据：本单零实现改动

- 树指纹（口径不换，`tree_digest2.cjs`）：`T_ELFUN6` scoped = **956 文件 / 350 目录 / `E56AF5AD4A4DAAA318F0F920702956879174CACB28329A825A845F2F1107EC2C`**，toolbox = **529 / 285 / `CBE6CAAAE465E8EDE81B376E90A7D42717140F3DCC8C867D87321E090AF8134F`**
- 与 elfun-3 终态 `T_ELFUN3` 的 `E56AF5AD…EC2C` / `CBE6CAAA…134F` **完全相同** ⇒ 本单**没有动任何 `.m`**（`docs/review/` 与 `.tmp/` 均在树指纹排除集内）。
- `tests\toolbox_cases\elfun.json` = 18,996 B / LF 555 / `22723669928E9114D05DC5DDCAE1CDF88B36F310DEB3CF173D6ABE3BB34B8C3F`，**仍是 200 条**（与 elfun-3 交付一致，本单未增删用例）。
- 六函数现行三元组：`cot.m` 482 B `262D2F8C…2042`、`csc.m` 537 B `2457D97E…9663`、`csch.m` 586 B `890F47B2…4C96`、`nthroot.m` 1,896 B `83748CA2…6589`、`sec.m` 533 B `A600BE1A…A6C1`、`cplxpair.m` 4,076 B `27011BAE…D86AB`。

---

## 6. 交付物与证据清单

| 文件（`docs\review\2026-12-09-p0-elfun-6-cert\probes\`） | 内容 |
|---|---|
| `ml_cert6.m` / `tl_cert6.m` | 同 body 的 42 用例采集脚本（字节相同） |
| `ML_CERT6.txt` | R2026a 真值 42 行 |
| `TL_CERT6.txt` | 当前实现 42 行 |
| `TL_<MUTANT>.txt` ×15 | 各变异体 42 行 + `which` 取证行 |
| `GATE_CERT6.txt` | 官方门禁 `--only-fn` 六函数：`42 passed, 0 failed, 0 timeout, 0 crash, 0 warn, 0 known, 0 known-case, 0 skipped` |
| `DISCRIM_TABLE.txt` | 42 × 15 红绿矩阵 + 逐变异体明细 + 当前实现 vs 真值 |
| `DISCRIM_VERDICT.txt` | 逐用例判别力判定（42 条全 `via`，0 条守门） |
| `CASE_ROWS.txt` | 逐用例「真值 / 当前实现 / 抓红变异体」三列 |
| `MUTANT_INDEX.txt` | 15 个变异体的变更点、脚本、raw、退出码 |
| `TREE_ELFUN6.txt` | 本单时点树指纹 |
| `TRIPLES6.txt` | 20 条三元组（锚 exe + 六函数 + 关键产物） |
| `gen_cert6.cjs` / `rows_cert6.cjs` / `run_mutants.cjs` / `run_mutants2.cjs` / `compare_cert6.cjs` | 生成器 / 变异体执行器 / 比对器（含 §4-R1 的容差语义实现） |
| `arity_probe.m` / `ML_ARITY.txt` / `TL_ARITY.txt` | §8 arity 面两侧对照探针与 raw |
| `e1..e9*.m` / `eval_truth{,_tl}.m` / `repl_input{,2,3}.txt` | §9 三路径探针（run / REPL）脚本与输入 |
| `split_streams.cjs` / `SPLIT_STREAMS.txt` / `SPLIT_*.{stdout,stderr}.txt` | §9.5 三流严格分离采集（stdout/stderr/exit 各落独立文件，全程不 `2>&1`） |
| `mcp_probe.cjs` / `mcp_probe3.cjs` / `mcp_probe4.cjs` | §9 MCP 采集器（历史版本，配对方式有缺陷，结论已在 §9.5.2 更正） |
| **`mcp_probe4b.cjs`** / **`TL_EVAL_MCP_V5.txt`** | **§9.1 MCP 列权威采集器与 raw**（按 `request id` 精确配对，11 格全有响应） |

---

## 7. 结论

**GO** —— 42/42 用例判据与 R2026a 一致（0 FAIL）、42/42 用例被判据外的单点缺陷抓红（判别力实测/变异体级）、零实现改动（树指纹与 `T_ELFUN3` 全等）、变异体已清出树外；两条用例的覆盖面限制（`csch|b2` 的绝对容差主导、`nthroot|a2` 的 arity 属性）已量化登记，属可接受降级并给出后果，`tl-mcp-server.exe` 的 mount 风险按 Leader 要求登记为未验证。

**限定词保留（Leader 04:21 裁定，据此写最终报告）**：本单结论的正确表述是 **「elfun 26/26 的判别力经*变异体级*认证」**，**不是「已证明无错」**。变异体是缺陷类抽样（15 个单点扰动），抓得住「这一类」错，抓不住「所有」错。

---

## 8. 追加（04:22，答 Leader 关于 `nthroot|a2` 能否新增 arity 用例）

**结论：不需要新增，也不建议新增——该缺陷类已被 `nthroot|a2` 直接覆盖。**

理由分三层，均有实测支撑：

1. **现有 `nthroot|a2` 就是那条"直接考 arity"的用例**。它的代码是 `nthroot(8)`，正是单参缺参调用；`nthroot_m3`（把 `nargin<2` 静默默认成 `n=1` 的单点变异体）实跑已把它抓红（`DISCRIM_TABLE.txt` 中 `nthroot|a2 × nthroot_m3 = 1`）。Leader 建议的"`nthroot([8 27],3)` 与单参 `nthroot(8)` 对照"，其中两参那一半已在 `nthroot|n1`（`nthroot([8 27],3)` → `[2 3]`），单参那一半就是 `a2`——两条分叉都已各有一条用例。
2. **再加一条同分叉用例，判别力增益为 0**：同一代码路径、同一报错出口，新用例只能重复覆盖，且会把 `elfun.json` 从 200 条推到 201 条、需重跑全类门禁并改动树指纹，收益为零而引入一次不必要的全局状态变更。
3. **arity 面行为在 TL 侧本来就是对的，只差 identifier**。补充取证（`arity_probe.m`，两侧同 body，raw 见 `ML_ARITY.txt` / `TL_ARITY.txt`）：

| 探针 | R2026a | TL | 判 |
|---|---|---|---|
| `nthroot(8)` | `ERR MATLAB:minrhs` | `ERR RunMat:NotEnoughInputs` | 同为报错，identifier 异 |
| `nthroot([8 27])` | `ERR MATLAB:minrhs` | `ERR RunMat:NotEnoughInputs` | 同上 |
| `nthroot(8,3,1)` | `ERR MATLAB:TooManyInputs` | `ERR RunMat:TooManyInputs` | **identifier 同名** |
| `nthroot([8 27],3)` | `OK [2 3]` | `OK [2 3]` | 一致 |

⇒ 缺参与多参**两侧都报错**，`TooManyInputs` 两侧同名，唯一差异是"缺参"的 identifier（`minrhs` vs `NotEnoughInputs`）。所以本项**不是"不可补救"**，而是**已覆盖 + 无需新增**。

**附带须知**：`arity_probe.m` 首版用 `eval` 驱动，TL 直接报 `RunMat:DynamicWorkspaceRequiresVm`（`eval` 在 TL 不可用），已改为逐条显式语句重采。这条坑对任何"用 eval 拼用例"的采集脚本都成立。

**文档边界**：两条 identifier 口径差（`nthroot(8)` 的 `minrhs` vs `NotEnoughInputs`；`cplxpair('x')` 的 `eps:invalidClassName` vs `mustBeFloat`）**不由本单写入 `docs\gaps.md` / `kernel-notes.md`**（共享文档 platform 独占持笔），改以独立草稿提交编号：`docs\review\2026-12-09-p0-elfun-6-cert\GAPS_DRAFT_IDENTIFIER.md`。**已编号为 K61**（见 §4-R3）。

---

## 9. 追加（04:42，Leader 追问：`eval` / `evalin` / `assignin` 三路径实测）

> 性质声明：本节是**横切探针**（不属于 elfun 判别力认证的结论），由 §8 那句"`arity_probe.m` 用了 `eval` 就报 `DynamicWorkspaceRequiresVm`"引起。**本单不改任何实现**。

### 9.1 三路径 × 三函数矩阵（每格：实测 → MATLAB 真值）

| 形态 | ① run 脚本模式 | ② REPL（非 TTY 管道） | ③ MCP `tools/call eval` | R2026a 真值 |
|---|---|---|---|---|
| `eval('1+1')` | **OK 2** | **OK 2** | **OK 2** | 2 |
| `s='1+1'; eval(s)`（变量实参） | **OK 2** | —（同一 builtin，未逐格重采） | **OK 2**（C3） | 2 |
| `c={'1+1'}; eval(c{1})`（**花括号索引实参**） | **ERR `RunMat:DynamicWorkspaceRequiresVm`** | **ERR `dynamic workspace builtin requires VM workspace context`** | **ERR `dynamic workspace builtin requires VM workspace context`**（C4） | **2（正常）** |
| `evalin('base','x')`（x=42） | **OK 42** | **OK 42** | **OK 42**（C5） | 42 |
| `names={'z'}; evalin('base',names{1})`（**花括号索引实参**） | **ERR `RunMat:DynamicWorkspaceRequiresVm`** | **ERR `dynamic workspace builtin requires VM workspace context`** | **ERR `dynamic workspace builtin requires VM workspace context`**（C6） | **9（正常）** |
| `assignin('base','w',3)` **单独一次 call（无静态读）** | **OK** | **OK** | **OK**（C7 无输出无错；C8 `vars` 出现 `w` `1x1 double` preview `3`；C9 另一次 call `disp(w)` = **3**） | OK |
| `assignin('base','q',7); disp(q)` **同一 snippet 内静态读** | **整脚本编译期死、零执行**（`EXIT=1`、stdout **0 B**、stderr 73–75 B；连 `disp('BEFORE')` 都不执行，见 §9.5） | **OK**（跨行：下一行 `disp(y)` = 1；`vars` 出现 `y 1x1 double`） | **ERROR `undefined variable 'q'`**（C10）**+** **`vars` 里没有 `q`**（C11）——**两格必须成对读**：单看 C10 会被误判成「执行了但变量没进去」，只有 C11 才能钉到「编译期判死、`assignin` 根本没被执行」 | **OK q=7** |

**MCP 列的证据基线（04:58 权威重采，按 `request id` 精确配对，不靠响应增量计数）**：`probes\TL_EVAL_MCP_V5.txt`（2,208 B / LF 122 / `29D2602D3B5BC79648ACD10424FEE709C17B19E8E68E8F6496F1AE5699D43F53`），采集器 `probes\mcp_probe4b.cjs`（3,895 B / `3633EE9F9E91CA5510759718CEF1AA5F295018CB9F8F5E21393BBC1CBB2437D0`），11 格 `REQ_ID=3…13` **全部 `GOT=yes`**（无一格缺响应）。⇒ v3/v4 中 MCP 列"未逐格重采"的缺口**已消除**，本列现在是**逐格实测**，不再有"全量结论配局部证据"的自相矛盾。

raw（含历史版本）：`probes\TL_e1_eval.txt`、`TL_e2_evalin.txt`、`TL_e3_assignin.txt`、`TL_e4_eval_forms.txt`、`TL_e5_eval_dyn.txt`、`TL_e6_brace.txt`、`TL_e7_assignin_readback.txt`、`TL_EVAL_RUN.txt`、`TL_EVAL_REPL.txt`、`TL_EVAL_REPL2.txt`、`TL_EVAL_TRUTH.txt`、`TL_EVAL_MCP.txt`、`TL_EVAL_MCP2.txt`、`TL_EVAL_MCP_FULL.txt`（v4 时代的旧采集，配对方式有缺陷、已被 V5 取代）、**`TL_EVAL_MCP_V5.txt`（权威）**、`ML_EVAL.txt`、`ML_EVAL_TRUTH.txt`；驱动脚本 `e1..e7*.m`、`eval_truth.m`、`mcp_probe.cjs`、`mcp_probe3.cjs`、`mcp_probe4.cjs`、**`mcp_probe4b.cjs`（权威）**。

### 9.2 触发条件收敛（`DynamicWorkspaceRequiresVm` 到底由什么引起）

| 探针 | 形态 | 结果 |
|---|---|---|
| P1 | `eval('1+1')` 字面量 | OK 2 |
| P5 | `s='1+1'; eval(s)` 变量 | OK 2 |
| P6 | for 循环内 `eval('1+1')` | OK 2 |
| P8 | `s8=['1' '+1']; eval(s8)` 编译期可折叠拼接 | OK 2 |
| P9 | `s9=num2str(2); eval([s9 ' + 1'])` **运行期拼串** | OK 3 |
| P10 | `f=@() '1+1'; eval(f())` 句柄无参调用 | OK 2 |
| P11 | `g=@(k) ['1+' k]; eval(g('1'))` 句柄带参调用 | OK 2 |
| **P7 / P15** | **`eval(codes{1})` / `eval(c15{1})` 花括号索引直接作实参** | **ERR `RunMat:DynamicWorkspaceRequiresVm`** |
| P12 | `s12=c{1}; eval(s12)`（**先落变量再 eval**） | OK 2 |
| P13 | `fprintf('%s', c13{1})` 花括号索引作 fprintf 实参 | OK（花括号索引本身没问题） |
| P14 | `s14=c14{1}` 花括号索引赋值 | OK `abc` |

⇒ **唯一触发变量是「花括号索引表达式直接作为 `eval`/`evalin` 的实参」**；把它先赋给普通变量（P12）或换成运行期拼串（P9）/句柄返回值（P10/P11）都不触发。**花括号索引本身是好的**（P13/P14）。

### 9.3 回答 Leader 的三个问题

1. **`eval` 是完全不可用，还是仅某路径不可用？**
   **都不是。三条路径（run / REPL / MCP）上 `eval`、`evalin`、`assignin` 都已实现且可用**——常量实参、变量实参、运行期拼串、句柄返回值共 6 种形态在 run 路径全部 OK 并给出 R2026a 同值。真正不可用的只是**一种调用形态**（花括号索引实参），而且该形态在**三条路径上一致失败**（REPL/MCP 报同一句 `dynamic workspace builtin requires VM workspace context`）。⇒ **与执行路径无关，是同一个形态级实现缺口**，既不是"设计边界（路径差异）"，也不是"`eval` 没实现"。

2. **`run` 路径为何不可用？** —— 前提不成立：`run` 路径下动态工作区**是建了也能用的**。反证两条：`evalin('base','x')` 在 run 下读回 `42`（`e2`）；`assignin('base','y',1)` 后再用 `evalin('base','y')` 读回 `1`（`M2a`/`M2b`）——写入真的落进 base。所以失败**不是**"run 下不建动态工作区"，而是这个 builtin 在"实参无法静态确定"时走的那条**VM 工作区回退路径**在三处都拿不到上下文。附带的第二个独立缺口：**`assignin` 写入的变量若在同一编译单元内被静态引用，整个脚本在编译期就挂**（`TL_EVAL_RUN.txt` 只有一行 `undefined variable 'y'`、连 P1 都没打印）；REPL 跨行与 MCP 跨调用都正常 ⇒ 这是**单编译单元静态解析 vs 动态写**的不一致，比花括号那条更硬（MATLAB 无静态解析，同脚本直接 `y=1`）。

3. **影响面：`toolbox\` 里多少 `.m` 用到 `eval`？**
   **0 个文件**。全 529 个 `.m` 全量 grep：
   - `(eval|evalin|assignin)\(` —— **0 命中**（同工具对 `fprintf\(` 能正常命中，测过尺子可用）；
   - `\beval\b`（词级）—— **0 命中**；
   - `eval` 子串命中 44 个文件，逐条看全是**注释或单词**（`evaluated`、`evalfr.m` 这类函数名、`nFevals`/`Reassigning`）；
   - `inputParser` —— **0 命中**。
   ⇒ 对 TL 自带工具箱**零影响**；风险面只落在**用户脚本 / 第三方 m 代码**（MATLAB 兼容性面）。据此我建议：**这条不该按 L7 工具箱缺口立单**，应归 L3/L5（动态工作区与静态解析）；具体归层与是否立案由 Leader 裁，本单只交实测。

### 9.4 另一条采集坑（对任何用 eval 造用例的脚本都成立）

`eval` 在 TL 上不需要 VM 就能跑，但**用 `eval` 去驱动"批量用例"很危险**：一旦把代码串放进 cell 再用 `eval(c{1})` 取，就会撞 §9.2 那个缺口，看起来像"TL 没有 eval"，实际是**采集脚本自己踩了形态坑**。我 `arity_probe.m` 首版就是这么栽的（所以上一轮那句"TL 没有 eval"的表述不准确，正确说法是"TL 上 `eval(花括号索引)` 这种形态不可用"）。

---

## 9.5 `assignin` + 同编译单元静态引用：**编译期死 + 不可捕获**（exit code 仅作佐证）

> 标签顺序按 Leader 04:50 裁定调整：**主标签 =「不可捕获」**；`EXIT=1` 与 stderr 为非空**降为佐证**（能被门禁抓到，但**用户抓不到**）。

采集方式：**三流严格分离**（`spawnSync(..., {encoding:null})`，stdout / stderr / exit code 各自取，全程不做 `2>&1` 合并）。驱动脚本 `probes\split_streams.cjs`，raw `probes\SPLIT_STREAMS.txt` + `probes\SPLIT_*.{stdout,stderr}.txt`。

**核心事实（主标签的支撑）**：把静态引用包进 `try/catch` 也救不回来——`probes\e9_static_uncatchable.m` 里 `disp('BEFORE-TRY')`、`disp('INSIDE-TRY')`、`disp('TAIL-AFTER-TRY')` **三行全未执行**，`CAUGHT|…` **一行也没有**，stdout **0 B**。⇒ 错误发生在**编译期**、**脚本内无任何手段兜住**。在 MATLAB 里写 `try … assignin … catch` 的人，到 TL 上这层保护**完全失效**。

| 格 | 问题 | 实测（**佐证位，不再是主标签**） |
|---|---|---|
| **(a)** | stderr 到底有没有内容（"没打印"只证明 stdout 空） | **有内容，不是无诊断的死**：`Error: undefined variable 'y'\n[VM 1594.8 ms]\nError: undefined variable 'y'\n`（`e8` 75 B；`e7` 73 B）。**注意消息重复两遍**，属本仓已知的 stderr 双写形态（本单只登记、不归因）。 |
| **(b)** | 退出码是多少；是否 `EXIT=0` 且两流皆空 ⇒ 假绿级 | **`EXIT=1`**，stdout **0 B**，stderr 75 B ⇒ **不是假绿级**。**但这一栏只是佐证**：`EXIT=1` **门禁能抓到、用户抓不到**——用户在脚本内没有任何手段拿到它（见上「核心事实」）。 |

**危害分级的六维对照（据此刻意不并写）**：

| 维度 | `eval(c{1})` 花括号形态 | `assignin` 变量的同编译单元静态引用 |
|---|---|---|
| 错误时机 | **运行期** | **编译期**（前序语句都没跑） |
| **能否 `try/catch`（主判据）** | **可以**（`e6` 里 P15 被抓住并打印 `ERR|RunMat:DynamicWorkspaceRequiresVm`） | **不可以**（`e9` 零捕获） |
| 前置语句是否执行 | **是**（P12/P13/P14 均执行） | **否**（零执行） |
| `EXIT`（佐证） | **0**（try/catch 接住后正常结束） | **1** |
| stdout / stderr（佐证） | 153 B / 15 B（stderr 仅 `[VM ms]`） | **0 B** / 73–75 B |
| 危害定性 | 有声、**可捕获**、可绕过（先落变量） | **编译期硬死、不可捕获**、拖死整脚本；`EXIT=1` 仅为佐证 ⇒ 非假绿 |

**Leader 假设的处置**：Leader 04:45 的"可能是无声静默死 ⇒ 假绿级"**已被实测证伪**（`EXIT=1`、stderr 75 B），Leader 已于 04:50 自行撤回并记一笔（"把应当并列的两种可能，说成了有方向的判断"）；**但缺陷等级不降**——正确标签是**「不可捕获」**，本单按此定级，`exit code` 降为佐证位。

## 9.5.1 入口一致性（Leader 04:50 要求单列，不塞进 assignin 行备注）

同一脚本、同一 exe、同一形态，**三个入口行为不一致**：

| 入口 | `assignin('base',…)` 后读该变量（同编译单元 / 同一 snippet） | 行为 |
|---|---|---|
| **run 脚本模式** | `exe run script.m`，`assignin` 与静态读在同一 `.m` | **挂**：编译期死、零执行、不可捕获（`EXIT=1`） |
| **REPL 交互**（非 TTY 管道） | 跨行：`assignin(...)` 一行、`disp(y)` 下一行 | **OK**（`disp(y)` = 1；`vars` 清单出现 `y 1x1 double`） |
| **MCP** | **干净调用**：单独一次 `tools/call` 只做 `assignin('base','w',3)`（无静态读） | **OK 且落库**（C7 无错；C8 `vars` 出现 `w 1x1 double` preview `3`） |
| **MCP** | **跨调用读回**：再一次 call `disp(w)` | **OK = 3**（C9）⇒ 写入在 session 内**持久**，跨调用可读 |
| **MCP** | **同一 `tools/call` snippet 内静态读**：`assignin('base','q',7); disp(q)` | **挂**（C10 `ERROR: undefined variable 'q'`）；**且 `vars` 里没有 `q`**（C11）⇒ `assignin` 未被执行 |

**MCP 侧的机制结论（V5 新增，先前未判明）**：MCP 与 run **同一机制、同一后果**——同一编译单元内静态引用 ⇒ 编译期先判死，**整个 snippet 零执行**（连 `assignin` 那一步都没跑，`vars` 无 `q` 是直接证据），而不是"`assignin` 写了但读不到"。因此"拆两次 call OK"与"同 snippet 挂"**不是矛盾，是同一条规则的两个面**：跨编译单元 ⇒ 正常；同编译单元 ⇒ 编译期死。

**证据成对规则（Leader 05:06 裁定）**：C10 单独看 = 「执行了但变量没进去」；**C10 + C11 才 = 「编译期判死、根本没执行」**。两格**必须成对引用**，拆开即失去判别力——这也解释了为什么 §9.1 那一行我写成两格并列而不是合成一句。

## 9.5.2 旧结论与 V5 的冲突及其处置（自我更正登记）

v4 报告与更早的对话里，MCP 这一格出现过**两个互斥的说法**，我必须在此登记清楚，否则等于让读者自己去猜该信哪个：

| 时点 | 采集器 | 当时结论 | 现在判定 |
|---|---|---|---|
| 04:47 | `mcp_probe3.cjs` | 「拆两次 call OK，`vars` 显示 `y` preview 5、`disp(y)` = 5」 | **结论成立**（V5 的 C7/C8/C9 用同构实验 `w=3` 复现：干净 assignin → vars 有值 → 跨调用读回 3） |
| 04:56 | `mcp_probe4.cjs` | 「同 snippet ERROR `undefined variable 'w'`；**拆两次也 ERROR**，`vars` 无 `w`」 | **对"同 snippet"部分成立，对"拆两次"部分失效**——该脚本按"响应增量 delta"归属结果，`RESPONSES_DELTA=0` 导致响应错格计数，且其"拆两次"那一步的前置 snippet 本身已被编译期判死（`assignin` 从未执行），故第二步当然找不到变量 |
| **04:58** | **`mcp_probe4b.cjs`** | 按 `request id` 精确配对，11 格全有响应 | **采信**：干净调用 + 跨调用读回 = OK；同 snippet = 编译期死且 `assignin` 未执行 |

⇒ **我 04:56 那轮"MCP 结论与旧结果冲突、未定论"的表述，根因是我自己的采集器归属方式有缺陷（按 delta 而非按 request id），不是 TL 行为不确定。** 该缺陷已修正（`mcp_probe4b.cjs`），此处显式更正。

**危害描述（Leader 指定措辞，原文采用）**：

> **用户在 REPL 里验证通过 → 换 run 提交 → 整脚本零执行。**

即：入口间判定标准不一致，靠 REPL/MCP 跨行验证过的代码，改成 `.m` 脚本 `run` 时**整脚本零执行且脚本内不可兜住**；反向亦然（run 里挂的写法在 REPL 上看起来完全正常）。这一条与「不可捕获」是两个独立维度：前者是**入口间不一致**，后者是**脚本内不可兜住**。

## 9.5.3 采集器缺陷登记（**独立事实**，与被测行为分开记）

Leader 05:06 要求：**工具缺陷与被测缺陷必须分开登记**，否则后人分不清哪条是真行为。故单列于此。

| 项 | 内容 |
|---|---|
| 缺陷载体 | `probes\mcp_probe4.cjs`（v4 时代的 MCP 采集器，**仍在目录内、未删**） |
| 缺陷内容 | 以**响应增量 delta** 归属结果：发出第 k 格后统计新增响应条数，把「新出现的若干条」当作第 k 格结果 |
| 失效条件 | 第 k 格响应未在其等待窗口内到达（`RESPONSES_DELTA=0`）⇒ 该格被判「无响应」，而**迟到的响应被计入第 k+1 格的 delta** ⇒ 其后各格**整体错位** |
| 本单后果 | 04:56 我据此得出「MCP 拆两次 call 也失败、`vars` 无 `w`」，与 probe3 相反，一度判为「未定论」 |
| 谁复用会重犯 | 任何沿用 probe4 结构（单连接顺序发 + delta 计数）的 MCP 探针 |
| 正确做法 | 按 **`request id` 建 Map 配对**（`id → result`），每格只取自己 `id` 那条。参考实现 `probes\mcp_probe4b.cjs`（3,895 B / `3633EE9F9E91CA5510759718CEF1AA5F295018CB9F8F5E21393BBC1CBB2437D0`），本次 11 格 `GOT=yes` 全中 |
| 处置 | **保留 probe4 原样作历史、不删不修**，防止被后人误当权威；其结论的有效范围已在 §9.5.2 逐行标注 |

**与被测行为的关系**：本缺陷**只影响"哪一格结论归给哪一格"**，不影响被测仓库的任何行为；`run` / REPL 两列走逐条脚本 + 三流分离，不经 delta 归属，**不受影响**。

## 9.6 顺带核实：`evalfr.m` 与 eval 家族无关

`toolbox\control\evalfr.m` 全文 11 行：函数体只有 `arguments` 块 + `sys.Numerator` / `sys.Denominator` / `polyval(num, s) / polyval(den, s)`，**不引用** `eval` / `evalin` / `assignin` / `inputParser`。文件名与注释里的 `EVALFR`/`Evaluate` 只是**名字命中**，与 §9.3 的 44 个 `eval` 子串命中同性质。

## 9.7 平台要求的口径（本节结论的正式表述，按 platform-eng-lead 04:47 意见采用）

> **实测现象（未定层、未立单、未占号）**：① `eval(花括号索引)` / `evalin('base',<花括号索引>)` 在 run、REPL、MCP 三路径上**一致**报 `RunMat:DynamicWorkspaceRequiresVm`（REPL/MCP 文案：`dynamic workspace builtin requires VM workspace context`），而把索引结果先落到普通变量再 `eval` 则正常；② `assignin` 写入的变量若在同一编译单元内被静态引用，run 与 MCP 均**编译期即死**（run：`EXIT=1`、stdout 0 B、stderr 有声、不可 `try/catch`、整脚本零执行；MCP：`ERROR: undefined variable`、且 `vars` 无该变量 ⇒ `assignin` 未被执行）；**但 `assignin` 的干净调用在 REPL 跨行与 MCP 跨调用均正常且持久**，故**不构成"动态工作区整体不可用"**。是否立单、归哪一层，待 Leader 裁。

（本单不写缺陷等级、不做层归属、不占 K 号。本节所有实测均为 **toolbox-lead 单源自采、platform-eng-lead 未独立复核**，引用须带此标签——见 §0.0。）

---

## 9.9 本版（v7）的 sha256 在哪（自引用说明）

版本表 v5 / v6 两行的 sha256 单元格都写**旁挂文件**，不是内嵌哈希。原因：**把哈希写进文件本身会改变文件的哈希**，任何"文件内自带自己的 sha256"必然错。口径单一、无二义：

- **v7 旁挂**：`docs\review\2026-12-09-p0-elfun-6-cert\REPORT-v7.md.sha256`（现行）
- **v6 旁挂**：`docs\review\2026-12-09-p0-elfun-6-cert\REPORT-v6.md.sha256`（历史，`supersededBy` 指向 v7）
- **v5 旁挂**：`docs\review\2026-12-09-p0-elfun-6-cert\REPORT.md.sha256`（v5 文件 `REPORT.md` 已冻结保留）
- **口径**：对该文件的**整份字节序列**直接求 sha256（不删行、不改写、不做任何归一化）；bytes = 文件字节数；LF = `0x0A` 计数
- **旁挂文件自身不参与**被描述文件的哈希，也不记录自己的 sha（自指无解，故不写）
- **复现（PowerShell，cwd = 仓库根）**：

```powershell
$p = 'docs\review\2026-12-09-p0-elfun-6-cert\REPORT-v7.md'
$b = [IO.File]::ReadAllBytes($p)
"bytes=" + $b.Length
"lf="    + ([Text.Encoding]::UTF8.GetString($b).Split([char]10).Length - 1)
"sha="   + ([BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash($b))).Replace('-','')
```

> v1–v4 四版**不可核**（文件已被同名覆盖、无快照，见版本表下方结构性损失登记）；v5 与 v6 各自有旁挂文件，可核。引用任一一版时，**bytes 与 sha256 必须同时对上其旁挂文件**，只对一个即视为不一致。

---

## 9.10 本节（§9）全部结论的来源级别

§9 的每一个数值都来自 **toolbox-lead 单源自采**；platform-eng-lead 04:55 明示"未自采、只写转引"，故 §9 任何结论**不得被引作「已复核」**，引用须带 §0.0（1）那句标签。

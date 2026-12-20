# K55 取证记录：`particleswarm` 的 `fval` 到底对应什么

> 状态：**阶段取证稿（v2，2026-12-07 18:4x）**。构建窗口内**离线整理**，未启动任何新进程（未跑 `tensorlab`、未起 MATLAB）；全部数字来自本单窗口前已落盘的实测产物（下文逐个给字节数 / 行数 口径B / sha256 全 64 位），以及用例集 `note` 中已登记的历史实测。
> 结论只对「`fval` 与 `x` 是否自洽」这一问作答；**名字相关的那两条已降格为「只报观测事实、不归因」**（另立 L3/L5 单），不得用本稿为其结案。
> 证据已冻结到 `docs/review/2026-12-07-k55-particleswarm-fval/`（`target\` 会被 `cargo clean` 扫掉），三元组见该目录 `TRIPLETS.md`；`target/k55/final/`、`target/k55/matrix/` 原件**字节未动**、各标 `SUPERSEDED-BY.txt`。

## 0. 三选一的结论

**非缺陷（解释为 X）**：

> **X = `fval` 就是全局最优粒子的适应度 `gbestf`，`x` 是同一个粒子的位置（`gbest'`，列向量）。**
> 在 `%.17g` 下 `fval − fun(x) = 0.0000000000000000`（逐位相等），且用**同一算法、同一 rng 流**的独立复刻逐位重现 `x` 与 `gbestf`（差值同样为 0）。
> 最初「`fval` 不自洽＝真缺陷」的印象，来自 **4 位默认显示**（`disp` 只有 4 位小数）+ 一条**与函数名/调用上下文相关**的异常路径（§5），而不是 `fval` 的语义。

## 0.1 数字勘误（v1 → v2，Leader 字节级复算发现）

| 项 | v1 我报的 | 权威实测 | 说明 |
|---|---|---|---|
| 本文件行数 | 105 | **104** | 105 是「按 `\n` 切分」的元素个数（文件以换行结尾 ⇒ 末尾多出一个空元素）。`bytes=9,992` / `LF=104` / 末字节=`0x0A` / **口径B(`ReadAllLines`)=104** |

这条暴露的是**口径本身的缺陷**，不是我抄错：旧规则「口径 B = `ReadAllLines` 或 数 `0x0A` 再 +1」**只在文件不以换行结尾时才相等**；以换行结尾时后者多算 1。本稿此后一律按：

> **`lines(口径B) = LF(0x0A 的个数) + (末字节不是 `0x0A` 时为 1，否则为 0)`**，等价 .NET `ReadAllLines`。

同源例子：`final_evidence.txt` 也是 `LF=474` / 末字节 `0x0A` ⇒ 口径B=**474**（按 `\n` 切分得 475）。

## 1. 被测对象

| 项 | 值 |
|---|---|
| 实现 | `toolbox/optim_batch/particleswarm.m`（79 行，2,433 B，CRLF=79；**本单未改一行**） |
| 语义（读代码即得） | `x = gbest'`（第 77 行）、`fval = gbestf`（第 78 行），`gbestf` 只在 `f < gbestf` 时与 `gbest` **成对更新**（第 70–73 行） |
| 算法 | 12 粒子 / 50 代 / `w=0.72` / `c1=c2=1.49` / 边界 clamp（第 31–35 行） |
| 实测所绑二进制 | `target/artifacts/tensorlab-k44-e274fd2d-20261207-112909.exe`，181,098,496 B，sha256 `E274FD2D280F46E29DA3DE479EA747945B21A3DD56C3CC4B919DB8391EF54C12` |

## 2. 证据 A：高精度自洽性（4 组配置 × 3 跑）

产物（**冻结副本**）：`docs/review/2026-12-07-k55-particleswarm-fval/raw_final/final_evidence.txt`，15,262 B / **474 行（口径 B）** / sha256 `630105EF2DE4066F029EDD05A3FEECFF9C1C83F432BA4CBA46C9B3FF83D23CD5`。原件 `target/k55/final/final_evidence.txt` **字节未动**并已标 superseded（两份 sha 相同，可互证）。
每组探针各跑 3 次，**3 次输出逐字符相同**（`3RUNS: IDENTICAL`），`status(run1)=0`，单跑 31.6–52.0 s。

| 探针 | 目标函数 | nvars | seed | `numel(x)` | `x`（`%.17g`） | `fval` | `fun(x)` | `fval − fun(x)` |
|---|---|---|---|---|---|---|---|---|
| f1 | `tl_testobj_scalar1` = `(x−1)²` | 1 | 42 | 1 | `0.9999950016392972` | `2.4983609715087965e-11` | `2.4983609715087965e-11` | `0.0000000000000000` |
| f2 | `tl_testobj_quad2` = `sum((x−[1;2]).^2)` | 2 | 42 | 2 | `1.0034657928062447`, `2.0006793311872277` | `1.2473210637757798e-5` | `1.2473210637757798e-5` | `0.0000000000000000` |
| f3 | `tl_testobj_quad3` = `sum((x−[1;2;3]).^2)` | 3 | 42 | 3 | `0.996027888406159`, `1.9957148644411873`, `2.9805300839685462` | `0.0004132176875432` | `0.0004132176875432` | `0.0000000000000000` |
| f4 | `tl_testobj_scalar1` | 1 | 7 | 1 | `0.9996534615287779` | `1.2008891203696702e-7` | `1.2008891203696702e-7` | `0.0000000000000000` |

同一产物里还打印了「`fval` 是否等于别的量」，用来**逐个否掉替代假设**（全部为 1 变量与 2/3 变量配置）：

| 候选解释 | 判据 | 实测 |
|---|---|---|
| `fval` = 单分量代价 `fs(x(i))` | `CAND_SINGLE[i]` | 只有 nvars=1 时偶然相等；nvars=2/3 时差 −0.99…、−4.88… ⇒ 否 |
| `fval` = `sum(x)` | `SUM_X` | f1：`0.9999950016392972` vs `2.498e-11` ⇒ 否 |
| `fval` = 第 1 个粒子的适应度 `fit(1)` | `REPL_FIT1` | f1 差 `−0.001721361033408` ⇒ 否 |
| `fval` = 第 1 个粒子的历史最优 `pbestf(1)` | `REPL_PBESTF1` | f1 差 `−0.0001005505854808` ⇒ 否 |
| `fval` = 当前 12 粒子均值 | `REPL_MEANFIT` | f1 差 `−0.0021607665745303` ⇒ 否 |
| `fval` = 当前 12 粒子最小值 / 历史最差 | `REPL_MINFIT` / `REPL_MAXPBESTF` | 均不为 0 ⇒ 否 |
| **`fval` = 全局最优 `gbestf`** | `REPL_GBESTF`，且 `x` vs `REPL_X` | **4/4 组差值全为 `0.0000000000000000`（含 `D_X1_MINUS_REPLX1`）⇒ 是** |

## 3. 证据 B：独立复刻（oracle，不调用被测实现）

`final_evidence.txt` 内嵌的复刻脚本用**纯 m 语义**在探针里重算一遍同一算法（`np=12 / maxit=50 / w=.72 / c1=c2=1.49`、`rng(seed)` 后按同一 `rand`/`randn` 调用序列推进、同样 clamp、同样 `xr = gbest'`），**不调用 `particleswarm`**，再把结果与实现返回值比对：

- `REPL_X[i]` 与 `X[i]`：f1–f4 全部逐位相同（`D_X1_MINUS_REPLX1 = 0.0000000000000000`）；
- `REPL_GBESTF` 与 `fval`：f1–f4 全部 `D_FVAL_MINUS_REPLGBESTF = 0.0000000000000000`。

即：**给定同一随机流，这份 `.m` 输出的 `x`/`fval` 与「按代码字面重算」的结果逐位一致**。对拍意义上这比「拿 MATLAB 跑一遍比数值」更强——它验证的是「实现 == 代码字面语义」，而不是「实现 == 某个黑盒参考」。

## 4. 证据 C：用例集自带的同向实测

`tests/toolbox_cases/optimization.json` 中 `particleswarm` 的 `note` 已登记（历史实测，非本轮）：

- TensorLab，`rng(1)`，`fun=@(x)(x-1)^2`，`nvars=1`：`x = 1.0001473359653925`，`fval = 2.1707886698144191e-08` → `(x−1)² = 2.1708e-08`，**自洽**；
- MATLAB R2026a 同 `rng(1)`：`0.99999324989575256 / 4.5563907351359126e-11`，亦 3/3 相同。

注意这条同时说明：**匿名句柄本身不是必失败**——该用例就是 `@(x)(x-1)^2` 且跑通、且 `fval` 与 `x` 自洽。§5(a) 的异常因此不能简单归因为「anon 句柄不支持」。

## 5. 只报观测事实、不归因的两条（**不是** `fval` 语义问题；已另立 L3/L5 单）

> 本节**只陈述实测到的现象与静态核对结果，不做归因**——归因属于 L3/L5 的单，本单不越界。

证据目录（冻结副本）：`docs/review/2026-12-07-k55-particleswarm-fval/raw_matrix/`，汇总 `matrix.txt` 4,396 B / 59 行（口径 B）/ sha256 `760B4E942457A1521E657A6282186F0D399F14B44501BFA6A300CAE4D66B5786`；每 case 3 跑，3 份日志逐字节相同。

| case | 调用 | 结果（3/3 相同） |
|---|---|---|
| A | 真名 `particleswarm` + `@tl_testobj_scalar1`（与 `.m` 同目录） | OK，`x=0.9998`，`fval=5.8383e-08`（4 位显示） |
| B | 真名 + 外部目录 `@k55obj` | **`Not enough input arguments.`**，1.2–1.5 s |
| C | 真名 + anon `@(x)(x-1)^2` | OK，`x=1.5005`，`fval=0.5000`（4 位显示） |
| D | 改名副本 `psw_copy` + `@k55obj` | OK，`0.9998 / 5.8383e-08` |
| E | 改名副本 + 同一 anon | OK，`0.9998 / 5.8383e-08` |
| F | 真名 + `@k55obj`，无 try/catch | 进程级 `Error: Not enough input arguments.`（无哨兵） |

**静态核对（本轮新增、只读）**：`psw_copy.m` 与真名文件 LF 归一后**仅第 1 行函数名不同**（真名 2,433 B 含 79 个 CRLF，副本 2,349 B 全 LF；`rand` 3 处、`randn` 1 处、`fun(` 2 处两侧相同）。脚本：`docs/review/2026-12-07-k55-particleswarm-fval/raw_driver/static_cmp.cjs`。

观测事实（**归因不在此处**）：同一份 body、同一个 exe，只改函数名/所在目录，C 与 E 的结果就不同；真名 + 外部文件句柄则报参数不足（B/F，3/3）。这两条已移交 L3/L5 另单；本单**不为它定性**。

**必须点明的自我纠错**：case C 的 `0.5000` 是 `disp` 的 4 位显示，本轮**不能**用它反推「`fval` 与 `x` 不自洽」——若按该显示值硬算，`(1.5005−1)² = 0.2505 ≠ 0.5`，但 4 位显示不足以支撑这个判断，而未定性的正确表述是「真名 + anon 这条路径上执行的到底是不是这份 body，尚未确定」。我此前把 C 的数当成结论级数据是错的。

## 6. 探针自审（本单踩过的自身缺陷，一并留档）

1. 首轮 4 个探针全部 `Error: Not enough input arguments.`（1.6 s，无哨兵）——**是我的探针缺 `addpath`**，不是被测实现的问题；`resolve/resolve.txt`（2,022 B / sha256 `E5CD00C19732A5737F487AE3C64DA3CA990C23BFCC33EB50B2CE4A8073F16D32`）已证明：无 `addpath` 时 `h = particleswarm` 报 `undefined variable`，`exist('particleswarm') = 2`。
2. 复制脚本把 c1 的内容写进 c2 文件名 → `Function source '…psw_c2.m' does not define 'psw_c2'.`，我自己的 bug。
3. 生成 anon 时漏写参数 `@(v-1)^2` → `Syntax error at position 102: expected ')' after anonymous function parameters`；修成 `@(v) <expr>`。
4. **空结果先判 `numel > 0` 再 `sprintf`**（否则 0×1 也会照常打印，制造"有输出"的假象）；本轮 `final_evidence.txt` 每条都以 `NUMEL_X=` 打头。
5. 每个探针的**源码原文 + 执行命令 + stdout** 一并落盘（`SCRIPT_SOURCE` / `RUN1_OUT_BEGIN…END` / `status(run1)=`），不靠记忆复述。
6. `disp` 默认 4 位小数**不能**作为数值证据；判定一律 `%.17g`。

## 7. 还缺什么（若要把 §5 也定性）

1. **真名 + anon 的高精度探针**：固定 `rng`，同时打印 `numel(x)`、全部分量 `%.17g`、`fval`、手工 `fun(x)`、复刻 `gbestf`，并与「改名副本 + 同一 anon」逐项对照。预计 1 次运行（约 40 s）× 3 跑即可判定「真名路径执行的到底是不是这份 body」。**放行条件**：Leader 已定「等阶段二退出、发令再跑」——`link` 期间不起进程。
2. **runner 侧真实分桶**：`optimization.json` 里 `particleswarm` 是 `matlab:false`（`skipReason`：返回形状 `x=gbest'` 列向量 vs R2026a 行向量 + 算法实现不同），因此对拍时整函数判 SKIP —— 也就是说**现役用例从未真正校验这份实现**；要拿到真实 PASS/FAIL 需在复跑窗口内单独看这 8 条的分桶。
3. **MATLAB 对照**：对「`fval` 语义」一问**非必需**（§3 的复刻已是更强 oracle）；若要回答「本实现与 R2026a 的 PSO 是否同解」，才需要 MATLAB，且须等 build2 放行。

## 8. 给后人的一句防误读

> 本稿的「非缺陷」**只覆盖** `fval ↔ fun(x) ↔ gbestf` 的自洽性（已到 `%.17g` 逐位相等 + 独立复刻逐位重现）。
> 它**不覆盖**「真名 vs 改名副本行为不同」与「真名 + 外部文件句柄报 `Not enough input arguments.`」这两条现象——那两条属 L3/L5 调用派发层，仍在未定性状态，引用本稿为它们结案是**误读**。
> 另：`raw_matrix/` 里的 `0.9998` / `0.5000` 都是 4 位显示值，**不得**作为 `%.17g` 级证据引用。
> 再另：本稿的「非缺陷」是我方对拍结论，**不等于**该函数已通过校验——`optimization.json` 里 `particleswarm` 是 `matlab:false`，复跑时整函数判 SKIP，等于**未测**（§7.2）。

## 9. 证据冻结位置与可复算方式

| 项 | 位置 |
|---|---|
| 正文 | 本文件 |
| 冻结目录 | `docs/review/2026-12-07-k55-particleswarm-fval/`（`raw_final/` = 探针 `.m` + 3 跑日志 + 汇总；`raw_matrix/` = 6 case × 3 跑 + 汇总；`raw_driver/` = 驱动脚本 `final.cjs` 与 `static_cmp.cjs`） |
| 三元组表 | 同目录 `TRIPLETS.md`（bytes / LF / endsLF / **lines(口径B)** / CRLF / sha256 全 64 位 / 源 mtime），由 `freeze_evidence.cjs` 生成 |
| 复算 | `node docs/review/2026-12-07-k55-particleswarm-fval/freeze_evidence.cjs --check`（只比对不复制，不符则打印 `MISMATCH` 并 exit 1） |
| 原件 | `target/k55/final/`、`target/k55/matrix/`、`target/k55/final.cjs`、`target/k55/static_cmp.cjs` —— **字节未动**，各目录内有 `SUPERSEDED-BY.txt` 指向本目录 |

> 为什么三元组放 `TRIPLETS.md` 而不是往每个原始日志的文件头插一段：原始日志是**机器输出转录**，在文件头插字会改字节，`sha256` 就不再是证据指纹（那份 15,262 B / `630105EF…` 的原文也就不可追溯了）。所以原始件保持字节不变，三元组单独成表 —— 这与「shared16 口径文档」用 body-sha 排除头块是同一思路，只是原始件连头块都不该有。

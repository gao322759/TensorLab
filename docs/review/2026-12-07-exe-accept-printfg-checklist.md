# `TL-EXE-ACCEPT-PRINTFG` 验收清单（**九项探针 + build2 门**）

> 建立：2026-12-07 15:1x ｜ 维护：platform-eng-lead ｜ 性质：**只增不改**（追加式更新，旧条目保留）
> 本文是 `TL-EXE-ACCEPT-PRINTFG` 的**执行脚本化清单**：先写死判据，再等产物，**不允许拿到 exe 之后再想怎么判**。
> 清单来源：Leader 2026-12-07 15:14 裁定（七项 → **九项**，新增两条 build1/build2 指纹）+ 14:5x 既有七项。

---

## 0. 硬门：**只接受 build2 之后的树产物**（15:14 裁定）

| 事实 | 内容 |
|---|---|
| build1 树 | `format.rs` **不含**整数退化规则（`%d` 遇超 i64 值→退化 `%e`；`%u` 走精确整数） |
| build2 树 | **含**上述整数退化规则（build1 之后追加） |
| 门禁规则 | **build1 树的 exe ⇒ 必判 `INCONCLUSIVE`（rc=3），不得判 PASS**；连"PRINTF-G 未生效"的 FAIL 都不给，因为该树**根本不该被这道门验收** |
| 依据 | Leader 2026-12-07 15:14 实核；规则所在源码位置属 numeric 域，**我未独立核对**（不得在此写"我核实了"） |
| 现状（15:14 只读实核） | cargo pid **18084** 存活（start 14:34:38，`--test printf_format_g`）；5 个 rustc（3508/6832/14096/15864/17556，start 15:00:27）仍在链接；`target\debug\tensorlab.exe` mtime 仍 **13:28:13**（旧树，181,099,008 B）⇒ **build2 未出** |

**因此本条门当前唯一合法动作 = 等待。** 拿到任何 exe 前先做 §0.1 树归属判定。

### 0.1 树归属判定（先判树，再判补丁）

1. `target\artifacts\` 有该 exe 的**不可变副本**（活体 `target\debug\*.exe` 不作证据承载物，§7.4）；
2. 该副本在 `docs/testing/exe-ledger.md` **有行**，且「树状态」列**明确不含** `未验证/未登记/未知/TBD`；**台账查无该 SHA 的行 ⇒ `INC`，且只报 Leader、不得代补行**（§7.2「谁构建谁固化」：台账行是构建方的证据，我补行等于替人作证）；
3. 该行的构建时刻 **晚于 build2 的 `format.rs` 落地时刻**（以 numeric 交付时给出的 commit/时间戳为准）；
4. 前三条任一不成立 ⇒ **直接 `INCONCLUSIVE`，不再往下跑探针**（省掉"跑了也没资格"的成本）。

---

## 1. 结论计算（fail-closed，且**不许用"没查成"洗白"查出来是坏的"**）

**两类 INC 必须分开算**（Leader 2026-12-07 15:21 裁定；理由：把 FAIL 吞进 INC，与"FAIL 降 WARN/KNOWN"是同一类洗白，只是换了个口袋）：

| 类别 | 成员项 | 语义 | 处置 |
|---|---|---|---|
| **资格类 INC** | §0 树归属四步、**P1**（sha 前后不一致 ⇒ 对象在执行期间被换过）、**P3**（改动清单缺失/无法逐项复核）、**P5 的"拒跑"分支**（新鲜度 <60 s）、**P6**（三元组不全）、**P7**（台账固定与断言检查顺序反了） | **对象本身不够格当证据** ⇒ 其上任何 FAIL 都不算数 | 整体 **`INCONCLUSIVE`（rc=3）**，报告须写「资格不足，FAIL 不成立」 |
| **旁证类 INC** | **P2**（二进制串检**天然查不全**）、**P4**（mtime 不可读）、**P5 的"算不出"分支**（mtime 读不到） | 只削弱旁证强度，**不影响主判据** | **存在 FAIL ⇒ 判 `FAIL`**，报告并列「另有 N 项旁证类未判定」；无 FAIL ⇒ `INCONCLUSIVE` |

**判定顺序（写死，不许临场改）**：

1. **先算资格类**：任一资格类 INC ⇒ 整体 `INCONCLUSIVE`，**立即结束**，不进入第 2 步（此后 FAIL 不成立，也不许写"其实它 FAIL 了"）；
2. **再算 FAIL**：任一 `FAIL` ⇒ 整体 `FAIL`，报告写「另有 N 项旁证类未判定」；
3. 无 FAIL 且九项全 `PASS` ⇒ `PASS`；否则 `INCONCLUSIVE`。

- **`INC` 永不等于通过**（`gates-semantics.md` §8 / §10.5 同口径）；**`INC` 更不许等于"掩盖 FAIL"**。
- 任一项结论必须绑定**原文字节**；raw/stdout 没落盘成功的结论**不得引用**（§10.8 raw 健康闸）。
- **反例（本条为何存在）**：P2 因"二进制串检不完备"必然 INC，若不分类就会把 P8 的明确 FAIL 洗成 INC——那等于给补丁发了一张"未判定"的免罪符。
- **P5 死条款（Leader 2026-12-07 15:26 追加，写死不许绕）**：P5 走「算不出」分支（mtime 读不到）时，只要 **P1 / P6 / P7 全过**、且 **P8 / P9 中有 FAIL** ⇒ **一律判 `FAIL`**。**不许**因为"mtime 没读到"就把一个确定的 FAIL 降成 `INCONCLUSIVE`。
  - 理由：`mtime` **本就不参与判定**（P4「只记录不比对」），读不到只削弱旁证，**不剥夺对象资格**；而「<60 s 拒跑」意味着对象可能正在被覆盖 ⇒ 那一支才是资格类。
  - 一句话记法：**旁证缺失不赦免主判据；对象可疑才剥夺资格。**
## 2. 九项探针

> 每条四列：**判什么 / 怎么判 / 失败归哪类 / 原文落哪**。命令中 `$EXE` = 该副本绝对路径，`$OUT` = `docs/review/<本次日期>-exe-accept-printfg/`。

| # | 判什么 | 怎么判（命令/方法） | 失败归类 | 原文落盘 |
|---:|---|---|---|---|
| **P1** | exe 身份自证：**sha + 字节在本次执行前后一致**（防执行期间被替换） | 开跑前、收尾各一次 `Get-FileHash $EXE -Algorithm SHA256` + `(Get-Item $EXE).Length`；两次不一致 ⇒ 结论作废 | INC | `P1-sha-before.txt` / `P1-sha-after.txt` |
| **P2** | 非生产标记零命中：路径/符号里无 `debug-assert`、`vari ant`、`test-only`、`fake`、`mock`、`hardcode` 等**变异/调试痕迹** | `Select-String -Path $EXE -Pattern 'debug_assertions|variant|test-only' -AllMatches`（二进制可读性差，须同时记录"该法不完备"） | INC（查不到 ≠ 干净，只能记"未发现"） | `P2-strings.txt` |
| **P3** | 他人改动有**书面状态**：本轮 printf 面改动来自 numeric，不是我在树上私改 | **本机无 git**（15:2x 实核：`Get-Command git` 返回空；`third_party\runmat\.git` 不存在）⇒ **不得用 `git status --porcelain`，且"无 git"不构成 INC 理由**。改为两条清单核对：① numeric 交付时给「改动文件清单 + 每文件 sha256/字节」，我**现盘逐项复核**；② 我自报「本轮未触碰清单」（我只改 `docs/**` 与 `tools/gates.ps1`，**不碰** `third_party/runmat/**`） | FAIL（清单与实际不符、或存在我未申报的改动）；清单缺失/无法复核 ⇒ **资格类 INC** | `P3-manifest-numeric.txt` / `P3-manifest-self.txt` |
| **P4** | mtime **只记录不比对**（mtime 不是身份，SHA 才是） | 记录副本 mtime，**不**参与 PASS/FAIL 判定 | —（永不 FAIL，永不作 PASS 依据） | `P4-mtime.txt` |
| **P5** | 产物新鲜度可疑判定：副本 mtime 距**开跑时刻 < 60 s** ⇒ 可能被当场覆盖/正在写 | 计算 `now - mtime`：`<60s` ⇒ **拒跑**（资格类）；mtime 读不到 ⇒ **算不出**（旁证类，见 §1 死条款：P1/P6/P7 全过且 P8/P9 有 FAIL ⇒ 仍判 `FAIL`） | 拒跑 ⇒ **资格类 INC**；算不出 ⇒ **旁证类 INC** | `P5-freshness.txt` |
| **P6** | 三元组齐备：`sha256 + 字节 + mtime` 三件齐全并写进报告 | 报告缺任一 ⇒ 结论不可复核 | INC | 报告正文 |
| **P7** | 断言恢复在**台账固定之后**：先补齐 `exe-ledger` 行，再谈断言是否恢复 | 顺序检查（台账行时间 ≤ 断言检查时间） | INC（顺序反了即失去可比性） | `P7-order.txt` |
| **P8** | **指纹①（build1/build2 区分）**：`sprintf('%d', 2^63)` **不报错**，且输出**退化为 `%e` 形式** | `$EXE -e "s= sprintf('%d', 2^63); disp(s)"` ⇒ 期望无 error、无 `expected numeric argument`、形态为指数记法（如 `9.223372e+18`） | FAIL | `P8-d-int-degeneracy.txt` |
| **P9** | **指纹②（build1/build2 区分）**：`sprintf('%u', 2^63)` = **精确整数** `9223372036854775808` | 同上命令换 `%u` ⇒ 期望逐字 `9223372036854775808`（不得出现 `1.844674e+19` 之类） | FAIL | `P9-u-exact.txt` |

**P8/P9 的定位（重要）**：它们**不是**"PRINTF-G 功能全对"的证明，而是**树状态指纹**——用来回答"这颗 exe 到底是 build1 还是 build2"。若 P8/P9 呈现 build1 行为（报错或非精确），**先按 §0 判树归属**：若台账显示该树本就 build1 ⇒ `INC`；若台账声称 build2 却行为如 build1 ⇒ **`FAIL` 且记为台账失真**（这比补丁没修更严重）。

---

## 3. 与既有门禁的衔接

1. **前置四步（Leader 14:5x 定）**：① 台账有行 → ② `asserts`（`-Stage asserts -Exe <副本>`）→ ③ 本九项探针 → ④ 断言形态核对（是否 `assert_eq!` 逐字、是否被弱化）。**顺序不可换**：台账没行时 `asserts` 必判 INC，跑了也白跑。
2. `asserts` 的判据是**行为**（`probeRc -ne 0`、`-match 'expected numeric argument'`、`(?i)\berror\b`），**不做 stdout 逐字比较**；`TL-RUN-EXPR-ECHO` / `TL-MIR-ECHO-IMPL` 改 run 路径 stdout 形态**不会**让 asserts 变红——但这**不代表**可以忽略形态变化，形态仍要按 `TL-DISPLAY-ANS-BLOCK` 的断言清单单独看。
3. 本门结论写进 `docs/review/<日期>-exe-accept-printfg.md`，并在 `exe-ledger.md` 追加一行（不改旧行）。

---

## 4. 口径（一次定死，后面所有行数都按这个）

| 量 | 口径 |
|---|---|
| 行数 | **`.NET ReadAllLines(...).Count`**（`[System.IO.File]::ReadAllLines` 或 `Get-Content` 等价），**同时报 LF 与 CRLF 计数**；禁用 `split("`n")`（末尾换行多算 1 行） |
| 字节 | `(Get-Item).Length` / `[System.IO.File]::ReadAllBytes().Length` |
| 编码 | 数据/报告 `.md` **无 BOM**；供 PS 5.1 `-File` 执行的 `.ps1` **必须留 BOM** |
| FFFD / NUL | 每份被改文档复核 `U+FFFD=0` / `NUL=0` |
| sha | `Get-FileHash -Algorithm SHA256`，报**全长 64 位** |

---

## 5. 执行记录（build2 交付后填，在此之前本表为空 = 未执行）

| # | 结果 | 原文 | 备注 |
|---:|---|---|---|
| P1 | 未执行 | — | 等 build2 |
| P2 | 未执行 | — | — |
| … | 未执行 | — | — |

> **本文件当前状态：`待放行`。** 未放行的原因不是"还没开始"，而是 §0 的 build2 门未满足——**这类"等"必须写清等什么，否则会退化成遗忘**。

# 门禁 SKIP 语义：负对照实跑 + 历史假绿回溯（platform-eng-lead）

> 2026-12-07 13:2x ｜ 对应 Leader 12:27（①②③）与 13:22（①催进度、②新规矩）的要求
> 一句话结论：**三组负对照已闭环**（P-A rc=1 / P-B rc=0 假绿复现 / P-C rc=3）；**历史假绿已定位到 `docs/review/P0A-gates-raw.md` 最早一段的 5 × BLOCKED**；
> 新规矩（可粘块必须指向固化副本）已落 `artifact-freeze.md` §7.4。

---

## 一、P-A / P-B / P-C（三组都先断言前提，前提成立才跑）

### P-A｜`-Stage fmt` + cargo 剔除 —— 证明 fmt/check/layers/test 缺 cargo 是 **FAIL（红）不是 SKIP**

- 前提断言（本次事故教训的落地）：
  ```
  STRIPPED-PATH-ENTRIES removed pattern: cargo|rustup
  PRECHECK cargo = <EMPTY>
  PRECHECK node  = F:\Program Files\WorkSwarm\resources\backend\runtime\node-runtime\node.exe
  PRECHECK-OK: cargo 确认为空
  ```
- 结果：
  ```
  ## stage: fmt
  cmd: cargo fmt --all -- --check
  fmt        FAIL   1s     rc=1
  === 结论：FAIL ｜ PASS=0 FAIL=1 SKIP=0 INCONCLUSIVE=0 INFO=0 ｜ 整体退出码=1 ===
  PROBE-EXITCODE(P-A-fmt-cargo-missing) = 1
  ```
- **为什么这不是"为了证明不构建而先构建了"**：`fmt` 内部确实是 `cargo fmt`，但 cargo 已被**断言剔除**，命令只产生 `CommandNotFoundException` → rc=1，**没有发生任何构建**。
- 原文：`.tmp\skip-semantics\P-A2-fmt-cargo-missing.md`

### P-B｜修前基线 + `-Stage gui` + 造缺 node（回归对照）—— 证明"假绿"真实存在

- 前提断言：`PRECHECK node = <EMPTY>` → `PRECHECK-OK: node 确认为空`
- 结果：
  ```
  gui        SKIP   —      rc=—
  stage      判定     耗时     退出码
  gui        SKIP   —      rc=—
  PROBE-EXITCODE(P-B-gui-prefix-node-missing) = 0
  ```
  ⇒ **SKIP 掉一个 stage，整体仍 rc=0** —— 这就是"0 FAIL / n SKIP"被渲染成绿的机制。
- 原文：`.tmp\skip-semantics\P-B2-gui-prefix.md`

### P-C｜修后版本 + 同一场景 —— 证明 SKIP ⇒ INCONCLUSIVE

- 结果：
  ```
  gui        SKIP   —      rc=—
  === 结论：INCONCLUSIVE ｜ PASS=0 FAIL=0 SKIP=1 INCONCLUSIVE=0 INFO=0 ｜ 整体退出码=3 ===
  !! 有 1 个 stage 未执行（SKIP）=> 本次不构成通过（INCONCLUSIVE）
  PROBE-EXITCODE(P-C-gui-postfix-node-missing) = 3
  ```
- 原文：`.tmp\skip-semantics\P-C2-gui-postfix.md`

### 实验过程中我先踩的两个坑（都记进 `docs/testing/gates-semantics.md` §4）

1. **假 `-Browser` 造不出 SKIP**：`Resolve-Browser` 会回落到候选列表（Edge/Chrome），第一次 P-B/P-C 因此**真的跑了 gui 并 PASS（12s/26s）**，等于没造出 SKIP ⇒ 实验无效，弃用。
2. **过滤模式两次没命中**：
   - 只过滤 `nodejs` —— 本机 node 实际在 `…\WorkSwarm\…\node-runtime\node.exe`，**不含 `nodejs`** ⇒ 过滤无效 ⇒ 被测对象照常往下跑并**真的触发了 `cargo build -p tl-cli`**（即 12:32 抢锁事故的直接原因）；
   - 改过滤 `node` —— node 仍从 `…\jiuwenswarm\runtime\npm\global\node.exe` 解析到（该条目只含 `npm`）⇒ **被前置断言拦下（exit 99）**，没有浪费第二次实验。
   ⇒ 铁律：**造缺件必须①打印探测 ②断言为空 ③断言不成立即中止**。

---

## 二、回溯清单（方法 + 结果；不含"没找到就没影响"）

**方法**：在 `docs/review/**`、`docs/testing/**` 下 grep：`^| cargo | 未找到`、`^| rustc | 未找到`、`未提交改动数 | n/a`、`SKIP.*rc=0`、`0 FAIL.*SKIP`、`BLOCKED`。

| 报告 | 症状 | 是否已被对外引用 | 判定 |
|---|---|---|---|
| **`docs/review/P0A-gates-raw.md`（最早一段，12-03 那轮）** | **5 个 stage 判 `BLOCKED`**（check/layers/test/compare/gui）；脚注写"不等于通过也不等于失败"，但旧退出逻辑只匹配 `*|FAIL|*` ⇒ **该轮整体 rc=0** | **是**（P0-A 门禁原始输出，曾回传引用） | **假绿实例，且比 SKIP 更早**：`BLOCKED` 这种未在计数表里的判定，同样被算成非失败 |
| 同文件另 3 段（12-03 / 12-04 ×2） | `cargo 1.99.0` **有版本行**；`未提交改动数 n/a`（git 不在 PATH） | 否 | 仅"HEAD/dirty 绑不上"，非假绿 |
| `docs/review/2026-12-07-asserts-gate-frozen-exe.md`（platform 12:20） | `cargo 未找到` / `未提交 n/a` | 该次只跑 `asserts`，**不涉 cargo stage** | 无假绿；但"判定绑不上 HEAD"是真的 |
| `docs/review/2026-12-07-kaiserord-bands-toolbox-lead.md` 的 `15 SKIP` | **不同层**：runner 的用例级 SKIP，不是门禁 SKIP | — | 不受影响（口径不许混） |

**未定性（如实写）**：`target/` 与 `docs/review/` 之外是否还有别人跑过、结果未落盘的 gates 运行，我查不到。
我只能保证：**我手上能查到的都在上表**，不能保证"世界上没有第五份"。

---

## 三、Leader 13:22 新规矩落盘

写进 `docs/testing/artifact-freeze.md` **§7.4**：

> **面向用户或脚本的「可粘块」里，路径必须指向不可变对象（固化副本）；不得出现 `target\debug\*.exe` 这类会被构建覆盖的活体路径。**

- "可粘块"判定很宽：正文代码块、命令块、给用户的"复制这段跑一下"、脚本默认 `-Exe`、摘要/清单里的路径**都算**。
- **自检方法**：把块单独摘出来 grep `target\\debug`，出现即不合格 —— **正文正确不豁免块内错误**。
- 出处与后果：app-ide 清单正文写对了固化副本，摘要块与 cmd 分支却写 `target\debug\tensorlab.exe` ⇒ **后果不是"未验证"，是"验证了一个错对象"**。

---

## 四、顺带完成（都与 exe 账同源）

1. **`docs/testing/exe-ledger.md` 建账**：6 颗 exe 全登记。新增 `0E5302F8…BD8C20`（180,815,360 B / 本机 `2026-12-07 12:42:36` / `cargo test -p tl-cli` 产物 / 含 L8 + P7（未验证）/ app-ide 已固化 `tensorlab-l8-0e5302f8-20261207-124236-superset-p7-unverified.exe`）—— **我没有代劳复制**（谁的构建谁固化）。
2. **`gates.ps1` 三处升级**，全部实跑验证：
   - **构建闸**：`TL_NO_BUILD=1` 或 `.cargo-lock` 被**独占占用**（`[IO.File]::Open(...,'None')` 真判，不看文件存在）⇒ 拒绝执行，**FAIL rc=4**，raw 打 **target 绝对路径 + 锁文件路径 + 探测时刻（本机+UTC）+ 被拒 stage 名 + `TL_NO_BUILD` 当前值**。实测：`-Stage check` + `TL_NO_BUILD=1` ⇒ `check FAIL rc=4`，无任何构建发生（`.tmp\skip-semantics\P-D-buildgate.md`）。
   - **`-Exe` 查台账**：T1 已登记+树状态齐全（`E274FD2D…`）⇒ 按行为判 **FAIL rc=1**；T2 有行但树状态"未登记"（`AC7FF940…`）⇒ **INCONCLUSIVE rc=3**；T3 台账完全没有的 SHA ⇒ **INCONCLUSIVE rc=3**。
   - **探测绝对路径回显**：preflight 增 `git/cargo/rustc/node 路径` 四行（如 `cargo 路径 | C:\Users\admin\.cargo\bin\cargo.exe`），用于区分 rustup shim 与真实 toolchain。
3. **`docs/testing/gates-semantics.md`**：判定语义表（PASS/FAIL/SKIP/INCONCLUSIVE/INFO + rc 0/1/3/4）、SKIP 来源清单、构建闸、实验铁律与可复制探针片段。
4. **`docs/gaps.md`**：新增 K-GATE-1（`gates.sh` 未同步——可追踪条目，不再是"三处文字里写着未同步"）、K-GATE-2（`fmt` 故意不接构建闸的理由）。
5. **prep §3.5**：补 `0E5302F8` 行、时区统一为"本机 +08:00"、加多颗 exe 三元组硬规矩与 `target\debug` 已被覆盖的活证据。

---

## 五、结论

**GO-WITH-RISK**

- 已闭环：三组负对照（P-A rc=1 / P-B rc=0 / P-C rc=3）、`-Exe` 台账三态、构建闸实测拦截。
- 已定位：历史假绿 = `P0A-gates-raw.md` 最早一段 **5 × BLOCKED 且整体 rc=0**；**且该段是 `tools/gates.sh`（Linux/WSL）产出的，不是 `gates.ps1`** —— 见 §六 ①。
- 仍未做（受本轮禁令约束）：`compare` 一次未跑；`fmt/check/layers/test` 全量未跑；`gates.sh` 未同步（**这不是"少功能"，它今天仍在产假绿**，见 §六 ① 末）。

---

## 六、Leader 13:23 三问的答复（①② 可能推翻"已修"，我按实测答，不缩口径）

### ① `BLOCKED` 这个入口，修后的代码会不会漏？—— **ps1 不漏（实测 rc=3）；但"12-03 那个 BLOCKED"根本不是 ps1 产出的，它来自 `gates.sh`，而 `gates.sh` 我今天没修**

先把归属说清（这是本轮我最重要的更正）：

| 问题 | 实测答案 | 证据 |
|---|---|---|
| 现在的 `tools/gates.ps1` 还会不会产出 `BLOCKED`？ | **不会**：全文件没有 `BLOCKED` 分支（它只有 PASS/FAIL/SKIP/INCONCLUSIVE/INFO） | `grep -n BLOCKED tools/gates.ps1` 无命中；`SKIP` 只来自 5 个 `Invoke-Skip` 站点 |
| 假如有值落进 `BLOCKED`（或任何未知值），现在会怎样？ | **进未定桶 ⇒ 整体 `INCONCLUSIVE` rc=3**，并在汇总表点名 | 下表 S1–S4 实跑 |
| 那 12-03 的 `BLOCKED` 是谁产的？ | **`tools/gates.sh`**（raw 文件头就是 `由 tools/gates.sh 追加写入`；该脚本 L128-141 `stage_blocked()` 追加 `BLOCKED`，L403-409 只认 `FAIL` ⇒ rc=0） | `P0A-gates-raw.md` 头部声明 + `tools/gates.sh` 上述行号 |
| `gates.sh` 现在修好了吗？ | **没有，一行都没改**；它今天跑出 `SKIP`/`BLOCKED` 仍然 rc=0 | K-GATE-1 与 `docs/gaps.md` §E-0 |

**所以你担心的"同一个 bug 的另一个入口"确实存在——但它在另一个文件里。** 我上一份报告写"`BLOCKED` 不在计数表里被算成非失败"，读起来像是我修 `gates.ps1` 时漏了它；**准确说法是：`BLOCKED` 从来不是 `gates.ps1` 的产物，我修的 `gates.ps1` 本来就不会产出它，12-03 的真凶 `gates.sh` 我至今没动。** 这一点必须写清，否则会让人以为"改了 ps1 就安全了"。

**ps1 侧的实测（新增自检通道 `-SelfTest`，只注入合成判定、不跑任何 stage、不构建、不联网）**：

```text
=== S1: 只有 BLOCKED（复刻 12-03 形态）===
selftest-blocked BLOCKED       —      rc=—
=== 结论：INCONCLUSIVE ｜ PASS=0 FAIL=0 SKIP=1 INCONCLUSIVE=0 INFO=0 ｜ 整体退出码=3 ===
EXITCODE(S1)=3
=== S2: fmt PASS + 5 BLOCKED（12-03 的 6 stage 形态）===
=== 结论：INCONCLUSIVE ｜ PASS=1 FAIL=0 SKIP=5 INCONCLUSIVE=0 INFO=0 ｜ 整体退出码=3 ===
EXITCODE(S2)=3
=== S3: 未知判定值（RESERVE）===
=== 结论：INCONCLUSIVE ｜ PASS=0 FAIL=0 SKIP=1 INCONCLUSIVE=0 INFO=0 ｜ 整体退出码=3 ===
EXITCODE(S3)=3
=== S4: 全 PASS（对照，应 rc=0）===
=== 结论：PASS ｜ PASS=1 FAIL=0 SKIP=0 INCONCLUSIVE=0 INFO=0 ｜ 整体退出码=0 ===
EXITCODE(S4)=0
```

raw 里的点名行（证明不是"悄悄并入 SKIP 就完事"）：

```text
S3: > **未定判定（不在 PASS/FAIL/SKIP/INCONCLUSIVE/INFO 内，已按未定计）**：selftest-reserve=reserve
S2: > **未定判定（…）**：selftest-blocked=BLOCKED；…（共 5 条）
```

原文文件：`.tmp/skip-semantics/S1-blocked.md` / `S2-pass-plus-blocked.md` / `S3-unknown.md` / `S4-allpass.md`。

**为什么 `gates.sh` 我没改**：本机没有可用 bash ——
`C:\Windows\System32\bash.exe -c 'echo ok'` 实测报 `WSL (11 - Relay) ERROR: CreateProcessCommon:881: execvpe(/bin/bash) failed: No such file or directory`。
连 `bash -n` 都跑不了的 shell 改动我不落盘（那正是"代码已改"式的假交付）。**补丁内容与行号已写进 `docs/gaps.md` §E-0**，需要有 bash 的环境执行并附实跑原文。

### ② 那次历史假绿到底支撑了什么结论？—— **查清了：它被 `现状分析与下一步规划-v3.1` 当"证据主源"，但那份报告没把 rc=0 当通过，所以结论不需要更正**

三问逐条答：

1. **被谁引用、支撑了什么**：`docs/review/2026-12-03-现状分析与下一步规划-v3.1.md` 文首写明「证据主源：`docs/review/P0A-gates-raw.md` 最新 RUN_ID 段 `20261203T141546Z-12238`」（v3.0 同）。它支撑的结论是 §0 摘要与门禁汇总表：「**只有 fmt 一格真绿（rc=0，2s），其余 5 阶段全部 `环境阻断`（既不是通过也不是失败）**」，并照抄了 `BLOCKED` 原词，还引了 raw 的判读口径"BLOCKED 不等于通过也不等于失败"。
2. **是否仍有效**：**有效，不需要更正。** 该报告没有把 rc=0 当通过；它对外只主张"fmt 绿"。所以假绿是**机制层**缺陷，**没有污染结论层**。需要说清的边界是：这只证明"作者读得仔细"，**不是机制保证**——任何人只看退出码就会误读，这正是缺陷的危害。
   另：更早的 `-v2.md` 已自行判定 4 段只有 `deps INFO`、`HEAD：n/a` 的历史段"不能作为任何已实测证据"，那条也仍然正确。
3. **处置（落到文件上，两种都做了）**：
   - `docs/review/P0A-gates-raw.md` **末尾追加 ERRATA 块**（只追加，旧行一行未动）：凡汇总表含 `BLOCKED`/`SKIP` 的 `rc=0` 段一律不代表通过，点名 E1 实例并注明"结论未被污染"，附现行判定口径与 `gates.sh` 未修的提示。
   - 新建 **`docs/review/2026-12-07-gates-raw-errata.md`**：反向索引（哪个文件哪段、为何作废、支撑过什么、现在怎么引用），含 E1–E4 四条与"查不到 ≠ 没问题"的边界。

### ③ 引用边界收紧（已写入 `docs/testing/gates-semantics.md` §7）

> **凡是没有落盘 raw 文件的 gates 结论，一律不得作为证据引用。**

- 我原话"`target/` 与 `docs/review/` 之外别人跑过但没落盘的 gates 运行，我查不到"保留（诚实），但**处置从"查不到"升级为"不得引用"**——前者在别人眼里等于"可能没问题"，后者是明确禁止、可执行。
- 同节还加了引用前三核：① `RUN_ID` 与 `仓库 HEAD`；② 汇总表里是否含 `BLOCKED`/`SKIP`（有 ⇒ 该段 rc=0 不可当通过）；③ 是否已被 ERRATA 覆盖。

### 本节新增/改动文件清单

| 文件 | 动作 |
|---|---|
| `tools/gates.ps1` | 新增 `-SelfTest` 通道；未知判定点名（`$unknown` 汇总入 raw）；注释标明"二值判断是该 bug 的源头形态"。`Parser::ParseFile` = PARSE OK |
| `docs/testing/gates-semantics.md` | 新增 §6（未知判定/`BLOCKED`/自检通道表）、§7（无 raw 不得引用 + 引用前三核） |
| `docs/review/P0A-gates-raw.md` | 末尾**追加** ERRATA 块（无 BOM、NUL=0、TAB=0） |
| `docs/review/2026-12-07-gates-raw-errata.md` | **新建**：反向索引 + 边界 + 施工留痕（含我 first-attempt 双引号 here-string 把 `` `tools `` 吃成 TAB 的翻车记录） |
| `docs/gaps.md` | 新增 §E-0：`gates.sh` 缺陷**行号表**、最小补丁、**本机改不了的证据**（WSL bash 报错原文） |

---

## 七、判定值 → 退出码：穷举表（Leader 13:29 要求，做完这块闭环）

**穷举方法**：不靠"我记得还有哪几种"，而是 `Summary.Add` 全量 grep —— `gates.ps1` 里向汇总写行的位置**只有 8 处**，下表就是这 8 处。不在这 8 处的判定值不可能出现；万一出现（移植/改动），也进不了"非失败"（第 8 行 fail-closed）。

| # | 判定值 | 产出位置（文件:行） | 行内 rc | 计入桶 | **整体 rc** | 为什么合法 |
|---|---|---|---|---|---|---|
| 1 | `PASS` | `gates.ps1:236`（`run_gate`：`rc -eq 0`）、`:601`（asserts 探针成功） | 0 / — | `$cnt.PASS` (L675) | **0**，且需 0 FAIL/0 SKIP/0 INCONCLUSIVE **且 ≥1 PASS** | 唯一能产生"通过"。`0 PASS` 一律 rc=3 ⇒ "什么都没跑"不会退化成 0 |
| 2 | `FAIL` | `:236`（`rc -ne 0`）、`:313`（构建闸拒绝 **rc=4**）、`:494`（asserts 缺 `-Exe` **rc=2**）、`:605`（断言恢复过早 rc=1） | 1/4/2/1 | `$cnt.FAIL` (L675) | **1**（L685） | 失败侧，不会假绿。⚠ **行内 4/2 不会进整体码**（整体只能是 0/1/3），要区分"被构建闸拒"须看汇总表 rc 列或 `!! 构建闸拦截` 行 |
| 3 | `SKIP` | `:267`（`Invoke-Skip` 默认值）＋调用点 `:432`（compare 无 node）、`:447/448/450/465`（gui 四类缺件） | — | `$cnt.SKIP` (L675) | **3**（L686） | 未执行 ≠ 通过（12:27 硬红线修的点） |
| 4 | `INCONCLUSIVE` | `:606`（asserts：SHA 未登记台账 / 树状态未登记） | 3 | `$cnt.INCONCLUSIVE` (L675) | **3**（L686） | 二进制来路不明 ⇒ 不可作证据，"没查成"要明说 |
| 5 | `INFO` | `:387`（`deps` 永远 INFO）、`:607` 承载 asserts 两种 INFO（`:594` 测试文件不存在、`:596` 断言已恢复） | — | `$cnt.INFO` (L675) | **不影响** | **唯一合法的"非失败"**：它**不代表任何检查结论**（deps 只解释原因；asserts 的 INFO 语义就是"本检查不适用（**不算通过**）"）。**只跑 deps 必须 rc=3**（0 PASS），已验证 |
| 6 | `BLOCKED` | **ps1 无此字面量**（grep 无命中）；历史来源 `gates.sh:131` `stage_blocked()` | — | `else` 分支 ⇒ `$cnt.SKIP++` + 点名（L677-681） | **3** | fail-closed。**该值在 `gates.sh` 里至今未修（§9）** |
| 7 | 空集合（`-Stage preflight`） | 无 `Summary.Add` 被调用 | — | 全 0 | **3**（L686 `PASS -eq 0`） | "什么都没查"必须 rc=3 |
| 8 | 任何未知值（`WARN`/`RESERVE`/新词） | 只可能来自移植/改动，或 `-SelfTest reserve` | — | `$cnt.SKIP++` + 点名 | **3** | **fail-closed 核心**：不在已知 5 词（L670）里 ⇒ 当"没查成"，并写进 raw 的「未定判定」行 |

**兜底**：整体码只有 `0/1/3` 三个出口 —— `$rcAll` 只在 L683-686 被赋值，末行 `if ($summaryRc -ne 0) { exit $summaryRc } else { exit 0 }`（L783）。**没有任何"不置位就退出 0"的路径。**

**本轮实测（原文 `.tmp/skip-semantics/V1/V2/N1/S1-S4*.md`）**：

```text
E1 TL_NO_BUILD=1 + -Stage check ⇒ check FAIL rc=4；!! 构建闸拦截 …；结论 FAIL｜整体退出码=1   EXITCODE=1
E2 -Stage asserts（缺 -Exe）   ⇒ asserts FAIL rc=2；结论 FAIL｜整体退出码=1                   EXITCODE=1
N1 -Stage preflight（空集合）  ⇒ 结论 INCONCLUSIVE｜PASS=0 …｜整体退出码=3                     EXITCODE=3
S1 blocked / S2 pass+blocked×5 / S3 reserve ⇒ 3 / 3 / 3 ；S4 全 PASS ⇒ 0
```

**结论**：`gates.ps1` 侧"非失败即放行"的入口**只剩 `INFO` 一个**，而它代表"本行不构成检查结论"、且永远无法单独给出 rc=0。`SKIP` / `BLOCKED` / 未知值全部落在 rc=3。**唯一仍敞着的入口是 `gates.sh`（§9），它不在 ps1 里、也不在本机能验证的范围里。**

### 七之补：行内 `rc=4 / rc=2` 塌缩成整体 `1` —— 按方案 (b) 落定（Leader 13:32 裁决）

- **已落定**：整体退出码**语义不动**（仍 0/1/3），但 raw 汇总表与 stdout **各输出一行固定关键字**：
  `BUILD-GATE-BLOCKED: <stage>`（行内 rc=4，构建闸拒绝）/ `EXE-REQUIRED: <stage>`（行内 rc=2，asserts 缺 -Exe），
  并紧随写明「仅作行内标记，不体现在进程退出码」。
- **实测**：E1 `TL_NO_BUILD=1 + -Stage check` ⇒ 整体 rc=1 + `BUILD-GATE-BLOCKED: check`（raw L63）；E2 `-Stage asserts` ⇒ 整体 rc=1 + `EXE-REQUIRED: asserts`（raw L59）；E3 对照（普通 FAIL）⇒ 两标记**各 0 条**（不误报）。
- 契约与用法见 `docs/testing/gates-semantics.md` §10（含"改名即破坏 CI 契约"的警告）；§8 表格第 2 行已同步改为"区分靠标记，不靠退出码"。
- 原文：`.tmp/skip-semantics/V1b-buildgate-marker.md` / `V2b-exerequired-marker.md` / `V3-plainfail.md`。

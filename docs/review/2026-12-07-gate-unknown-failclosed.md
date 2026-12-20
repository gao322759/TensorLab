# 门禁「树状态未知」判定改为 fail-closed —— 修复与前后对照

- 任务：`TL-GATE-UNKNOWN-FAILCLOSED`（Leader 2026-12-07 14:26 开单）
- 执行：platform-eng-lead（工程支撑负责人）
- 时点：2026-12-07 14:2x–14:4x（时区统一 `+08:00`）
- 改动文件：`tools/gates.ps1`（唯一实现改动点）
- 结论一句话：`-Exe` 台账门禁原先把「树状态含 `UNKNOWN`/`未验证`」判成**已知**（fail-open），现已改为**显式枚举 + fail-closed**；五组负对照 V1–V4 由 `rc=1`（误放行）变为 `rc=3`（`INCONCLUSIVE`），V5 干净三元组两版均 `rc=1` 且判「已知」（防误伤），回归 R1–R4 全部与改前一致；**rc 契约未变（仍只有 0/1/3）**。

---

## 0. 缺陷本体（我自己曝的，先钉死证据）

`asserts` 阶段判定顺序中，「树状态是否已知」这一格原来的实现是：

```powershell
# 旧（fail-open）：只有命中「未登记」「未知」两个词才判未知
$ledgerTreeKnown = $ledgerFound -and ($ledgerTree -match '\S') -and ($ledgerTree -notmatch '未登记|未知')
```

失败模式：台账如实写「**UNKNOWN·未验证**」时，字面既不等于「未登记」也不等于「未知」⇒ `-notmatch` 成立 ⇒ **被判定为「已知」**，于是门禁继续往下走，拿一颗来路不明的 exe 给出了 `PASS`/`FAIL` 这种「有结论」的判定。这与本组硬红线（`SKIP`/未知不得等同通过、宁可「没查成」也不判通过）直接冲突：**它是一个 fail-open 出口，和 12:3x 修掉的 `BLOCKED` 假绿同类**。

> 注意：这次不是「门禁判错了一个 stage」，而是**门禁对「证据本身不可靠」这件事没有 fail-closed**。它的危害比某个 stage 判错更大——判错能发现，放行给结论会被下游当证据引用。

---

## 1. 改法（显式枚举 + fail-closed）

```powershell
# 新（fail-closed）：列出全部「不确定性标记」，出现任一即判未知
$unkMarkers = @('unknown','unverified','未验证','未登记','未知','tbd','?')
$ledgerTreeLower = $ledgerTree.ToLowerInvariant()
$ledgerTreeHits  = @($unkMarkers | Where-Object { $ledgerTreeLower.Contains($_) })
$ledgerTreeKnown = $ledgerFound -and ($ledgerTree -ne '') -and ($ledgerTreeHits.Count -eq 0)
```

配套：
- 新增 `$treeVerdictText`，把「已知 / 未知（fail-closed）+ 命中清单 / 空」写进 raw 表格新增行 `| 树状态判定 | ... |`，**判定过程不再只活在代码里**；
- `INCONCLUSIVE` 的原因文案里点名命中的标记（`命中不确定性标记：**unknown`, `未验证**`），便于事后 grep；
- 大小写不敏感（`ToLowerInvariant` 后做 `Contains`），`UNKNOWN`/`Unknown` 都能命中。

**方向性说明**：这是「新增判定值时自动进未定桶（`rc=3`）」的保守方向——将来台账出现我没想到的新词（如 `pending`），只要不落在枚举里仍会被判「已知」。**枚举的完备性靠人来维护**，这一点是已知残留风险，写在 §5，不掩饰。

---

## 2. 负对照（隔离根，防污染真实台账）

隔离根：`F:\软件开发\TensorLab\.tmp\unknown-test\`
- `tools\gates.ps1` = 改后版本；`tools\gates-pre-failclosed.ps1` = **改前（fail-open）副本**，仅注入文件名差异，逻辑未动；
- `docs\testing\exe-ledger.md` = 假台账（每变体一行）；
- 每轮输出落 `docs\rev-<变体>-PRE.md` / `-POST.md`，日志 `docs\rev-log.txt`。
- `$Root` = 脚本所在目录的父目录 ⇒ 放 `.tmp\unknown-test\tools\` 时 `$Root` 正是隔离根，真实仓库不受影响。

| # | 台账「树状态」写法（假台账原文） | 改前（fail-open） | 改后（fail-closed） | 改后 raw「树状态判定」行 |
|---|---|---|---|---|
| V1 | `UNKNOWN·未验证` | **FAIL，rc=1**（误判已知 ⇒ 放行给结论） | **INCONCLUSIVE，rc=3** | `**未知（fail-closed）**：命中 \`unknown\`, \`未验证\`` |
| V2 | `未验证` | **FAIL，rc=1** | **INCONCLUSIVE，rc=3** | `**未知（fail-closed）**：命中 \`未验证\`` |
| V3 | `TBD` | **FAIL，rc=1** | **INCONCLUSIVE，rc=3** | `**未知（fail-closed）**：命中 \`tbd\`` |
| V4 | `待定?` | **FAIL，rc=1** | **INCONCLUSIVE，rc=3** | `**未知（fail-closed）**：命中 \`未验证\`, \`?\`` |
| V5 | 干净三元组（产出方/命令/树状态均明确，无任何不确定词） | FAIL，rc=1 | **FAIL，rc=1（不变）** | `**已知**：未命中任何不确定性标记` |

- V1–V4 是「该判未知的四种写法」，改前**四种全部被当成已知**（这正说明原来的 `-notmatch` 不是漏一个词，而是**方向反了**：它在问「是不是恰好写了这两个词」，而不是「有没有不确定信息」）。
- **V5 是防误伤对照**：改后仍判「已知」、rc 与改前一致 ⇒ 修复没有把正常台账一起打成 `INCONCLUSIVE`。没有 V5，「全判未知」也能让 V1–V4 变绿，那是假修。

> 现场翻车（保留）：V5 第一版假台账我写成「…无未验证项」，命中 `未验证` 被误判未知 ⇒ 这正是 fail-closed 在正常工作。台账写作注意：**树状态里不要写含标记词的否定句**，要写「N 项全部实测」而不是「无未验证项」。此点已写进 `docs/testing/gates-semantics.md` §10.5。

## 3. 回归（确认没碰坏老语义）

| # | 用例 | 结果 | 期望 |
|---|---|---|---|
| R1 | `-SelfTest pass` | `PASS`，rc=0 | 一致 |
| R2 | `-SelfTest blocked` | `INCONCLUSIVE`，rc=3 | 一致 |
| R3 | `TL_NO_BUILD=1` + `-Stage check` | `FAIL`，rc=1，raw 含 `BUILD-GATE-BLOCKED: check` | 一致 |
| R4 | `-Stage asserts` 缺 `-Exe` | `FAIL`，rc=1，raw 含 `EXE-REQUIRED: asserts` | 一致 |

⇒ 构建闸与 `-Exe` 必传两条 13:3x 的裁定（方案 b：行内标记、rc 恒 1）**未受本次改动影响**；`rc` 契约仍是 **0/1/3**，本次没有新增退出码。

---

## 4. 真实台账上的副作用（Leader 已预料，按「门禁变对了」口径）

台账第 31 行（`20C8F661…`，`tensorlab-p7-fixed-20261207-133025.exe`）的「树状态」里如实写着 `P7 回显 / K2 标量` 两类 `UNKNOWN·未验证`。同一命令、同一颗 exe、同一台账，三阶段原文：

| 时点 | 前置状态 | `-Stage asserts` 结果 | 原文 |
|---|---|---|---|
| 14:0x（补台账行之前） | 台账无该 SHA | `INCONCLUSIVE` rc=3 | `.tmp/runbook/asserts-p7fixed.md` |
| 14:1x（我补台账行后） | 台账有行、树状态含 `UNKNOWN·未验证` | **`FAIL` rc=1** ← **fail-open 现场** | `.tmp/runbook/asserts-p7fixed-afterledger.md` |
| 14:3x（fail-closed 改完） | 同上 | **`INCONCLUSIVE` rc=3** | `.tmp/runbook/asserts-p7fixed-afterfailclosed.md` |
| **14:46（收口复跑，当前磁盘状态）** | 同上 | **`INCONCLUSIVE`，整体退出码 3**，`RUN_ID=20261207T064616Z-11436`、`git HEAD=64ac33b` | `.tmp/runbook/asserts-p7fixed-final1545.md` |

改后 raw 关键行：

```text
- 判定：**INCONCLUSIVE**
- 原因：**该 SHA 在台账里有行，但「树状态」不足以判定为已知**（命中不确定性标记：**unknown`, `未验证**）—— 台账写明含未验证/未确定项，按 fail-closed 规矩**不可作为证据承载物**，故判 INCONCLUSIVE（不是通过、也不是失败）
| 树状态判定 | **未知（fail-closed）**：命中 `unknown`, `未验证` |
| asserts | INCONCLUSIVE | — | 3 |
```

**口径（凡引用必须用这句）**：
> `p7-fixed` 的 `asserts` 由 `FAIL`（rc=1）变为 `INCONCLUSIVE`（rc=3），**不是"修复让它变绿"，而是门禁终于把"这颗 exe 的树状态含未验证项 ⇒ 不配作证据"如实说了出来**。`FAIL` 是在**用一颗来路不明的 exe 下结论**，`INCONCLUSIVE` 是**拒绝下结论**——后者才是正确状态。

**反向禁令**：不得把这次变化写成「p7-fixed 通过了 asserts」「fail 变 inc = 问题解决了」。`INCONCLUSIVE` 从来不是通过；它与 `PASS` 的距离，就是「没查成」与「查成且干净」的距离。

---

## 5. 残留风险（如实登记）

1. **枚举完备性靠人维护**：`$unkMarkers` 是白名单式枚举，台账出现枚举外的新不确定词（如 `pending`、`待跑`）仍会被判「已知」。缓解：`gates-semantics.md` §10.5 已写明台账「树状态」列的禁用词与写法规范；后续如新增词需同步加进枚举（同一条纪律：改枚举要留负对照）。
2. **`?` 标记的误伤面**：`?` 作为子串会命中任何含问号的树状态文本（含正常疑问句）。当前台账里没有这类写法；但这意味着**台账文本里不要出现问号**，同样写进 §10.5。
3. **`asserts` 探针的判据不是逐字比对**（Leader 14:43 问的 stdout 形态影响）：`tools/gates.ps1` 断言阶段对 stdout 只做三条判据——`$probeRc -ne 0`、`-match 'expected numeric argument'`、`-match '(?i)\berror\b'`（整词、大小写不敏感，匹配 stdout+stderr 合并文本）。**没有任何逐字/`ans = N` 形态比较** ⇒ `TL-RUN-EXPR-ECHO` 改变 run 路径 stdout 形态**不会**让 asserts 变红；但残留脆性在第三条：任何新增文案里出现整词 `error` 都会被当成失败（如将来把 probe 改成多语句、输出里带 `error` 的告警文本）。收紧方案（未擅自实施，待裁）：把 `\berror\b` 只在 `$probeRc -ne 0` 时才匹配。

4. **新发现（本次修复暴露，已登记 `docs/gaps.md` K-GATE-4，未擅自改）**：`asserts` 的 **stdout 行内 `rc=`** 打印的是 `$probeRc`（探针进程退出码），而 **raw 汇总表的 `rc` 列**用的是**判定→rc 映射**（FAIL⇒1 / INC⇒3 / PASS⇒0）——两个不同的量同名 `rc`。14:46 实测同一次运行里 stdout 显示 `asserts INCONCLUSIVE — rc=1`、raw 表显示 `3`、进程退出码 `3`。
   - 为什么改前看不出来：改前 `INCONCLUSIVE` 只来自「台账无行」，那时探针根本没跑，`$probeRc=0`，两者恰好一致；fail-closed 之后 INC 也会在「探针跑过且报错」时出现，分裂才第一次显形。
   - 危害：**极易被读成「FAIL(rc=1)」**，与 Leader 反复强调的"口径不许混"直接冲突。
   - 建议（需 Leader 裁，属对外输出格式变更）：① stdout 字段改名 `probeRc=`；或 ② stdout 同打 `verdictRc=3 probeRc=1`。任一方案都要配 INC/PASS/FAIL 三组负对照。

---

## 6. 证据位置

| 内容 | 路径 |
|---|---|
| 改前（fail-open）副本 | `.tmp/unknown-test/tools/gates-pre-failclosed.ps1` |
| 改后实现 | `tools/gates.ps1` |
| V1–V5 前后对照 raw | `.tmp/unknown-test/docs/rev-<变体>-PRE.md` / `-POST.md` |
| V1–V5 日志 | `.tmp/unknown-test/docs/rev-log.txt` |
| R1–R4 回归 raw | `.tmp/unknown-test/docs/reg1..reg4.md` |
| 真实台账三阶段 | `.tmp/runbook/asserts-p7fixed.md` / `-afterledger.md` / `-afterfailclosed.md` |
| 收口复跑（14:46，当前磁盘状态） | `.tmp/runbook/asserts-p7fixed-final1545.md`（`RUN_ID=20261207T064616Z-11436`） |
| 本次修复暴露的新缺陷登记 | `docs/gaps.md` **K-GATE-4**（stdout 行内 `rc=` 与 raw `rc` 列同名异义） |
| 语义权威件 | `docs/testing/gates-semantics.md` §10.5 |

## 7. 自检

1. 改前后**唯一**差异是树状态判定（及新增 raw 行/文案）？→ 是，`rc` 契约、构建闸、`-Exe` 必传、`-SelfTest` 均未动，R1–R4 逐项复跑一致。
2. 负对照是否覆盖「该判未知」与「不该判未知」两侧？→ V1–V4 前者、V5 后者；V5 两版同判，证明非全判未知。
3. 有无用真实台账制造污染？→ 无，V1–V5 全在 `.tmp/unknown-test/` 隔离根，真实台账只读。
4. 结论是否都带 rc？→ 是，全部给出「判定 + rc + raw 路径」。
5. 是否把 `INCONCLUSIVE` 说成通过？→ 无，§4 明令禁止。
6. 是否在未获批准时改了别人的断言/用例？→ 无，本次只改 `tools/gates.ps1`；`engine_contract.rs` 那条精确断言只报清单，未动。
7. 文件编码？→ 本报告 `.md` 无 BOM；`tools/gates.ps1` 保留 BOM（PS 5.1 要求）。

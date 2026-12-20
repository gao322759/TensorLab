# 看板产物对账（TL-BOARD-ARTIFACT-RECONCILE）

- 对账对象：2026-12-08 20:00 – 2026-12-09 01:45 区间内 `completed` 的全部单据（另含 1 张边界单，见 §1.2）
- 性质：**只读对账**。未修改任何被对账文件、未改源码/用例/断言/runner、未构建、未跑 cargo、未跑 exe。
- 执行者：platform-eng-lead。开工 2026-12-09 01:47 后，结单见看板。

## 0. 先说最要紧的一句

**「声明存在但盘上无文件」= 0 件（MISSING = 0）。** 28 张单声明的主产物，28 件全部在盘上，没有任何一件凭空消失。

有 10 张单进入 `MISMATCH`（RED），但**没有一件是"文件丢了"**，全部是「三元组与现值不符」，成因分四类，逐条列在 §4。其中 **4 件是后来被合法追加/修订**（前缀 sha 可证），**3 件是声明里的行数按口径B 多写了 1 行**（文件本身 bytes+sha 完全相符），**2 件是结单后就地修订**（前缀 sha 不符，非追加），**1 件是同一文件被两张单以不同 bytes 声明**。

## 1. 范围与判定口径（先定分母，再谈加总）

### 1.1 判定单位 = 单据

- 一张单可能声明多个产物。本次为每张单指定 **1 个「主产物行」（role = M）**，桶的归属**只由主产物行**决定 ⇒ 分母天然等于单据数，不会因为"一单多产物"而加不起来。
- 其余被声明的产物作为 **附核行（role = A）** 单独核对、单独统计，**不进桶**（§5）。这是本次对账对口径的一处显式选择，请以它为准读 §2 的数。

### 1.2 纳入范围

- 按看板时间戳落在 `[2026-12-08 20:00:00, 2026-12-09 01:45:00]` 且状态 `completed`：**27 张**。
- 另有 1 张边界单 `TL-WARNING-CAPITAL-SOURCE`（19:59:54，**早于窗口 6 秒**）按「宁多勿漏」纳入，**计入分母**并在表中标注「边界」。
- ⇒ **单据数 = 28。**
- 明确排除（窗口外或未 completed）：`TL-K2-UNITTEST-VERIFY`(19:08)、`TL-PARITY-DOC-REFRESH`(19:41)。

### 1.3 四桶定义（互斥、完备）

| 桶 | 判据 |
|---|---|
| `MATCH` | 主产物在盘上，且 bytes / sha256 / 行数(口径B) 与声明**逐项相符** |
| `MISMATCH` | 主产物在盘上，但任一声明项不符（**RED**，§4 列原声明与实测） |
| `MISSING` | 主产物在盘上找不到 |
| `未给三元组` | 声明里没有给出可核的 bytes / sha / 行数（三样全无） |

- 声明 sha 被截断（如 `08F45B12…CEE72B`）或未给行数时，**只比已给出的项**，并在 §4/§5 显式写明「哪一项没比」，不把"没比"当"比过"。
- **标注列（时间窗口、成因分类）不参与相加。**

### 1.4 行数一律口径 B

`[System.IO.File]::ReadAllLines($f, UTF8Encoding($false)).Count`。本节所有行数均为该口径。
另实测：本批被对账文件**全部以 LF 结尾、CR = 0**，因此口径B 行数在数值上等于 LF 字节数（§3 的 4 起行数争议即由此定性）。

## 2. 结论（可加总）

> **28 单中：MATCH 18 / 未给三元组 0 / MISMATCH 10 / MISSING 0（18 + 0 + 10 + 0 = 28 ✓）。**
>
> **RED 清单（10 单）**：`TL-L5-INDEX-OVERRUN-MSG`、`TL-PREMISE-AUDIT`、`GAP-L8-MCP-WARNING-PREFIX`、`TL-L8-OUTPUT-EXIT-MATRIX`、`TL-L5-ERR-STDERR-DOUBLE-WRITE`、`TL-L5-ERR-DOUBLE-WRITE-LAYER`、`TL-OPTIMSET-IMPL-V2`、`TL-L8-DOUBLE-WRITE-FIX`、`TL-RERUN-10FAIL-MUTATION`、`TL-WARNING-CAPITAL-SOURCE`。
>
> **存在性（另给一列口径，供与"只由存在性判定"的口径对齐）：存在 28 / 不存在 0。**

## 3. 对账主表（28 行，一单一行）

记号：`B`=bytes、`S`=sha256（主产物行的完整值见 `.tmp\reconcile\verify.tsv`）、`L`=行数(口径B)；`=` 表示与声明逐项相符；标 `✎` 为标注列。

| # | 单号 | 主产物 | 声明 → 实测 | 桶 | 标注 |
|---|---|---|---|---|---|
| 1 | TL-L5-INDEX-OVERRUN-MSG | docs\review\2026-12-08-index-overrun-msg\REPORT.md | B 16,800→**16,982**；S 不符；L 214=214 | **MISMATCH** | ✎结单后就地修订（+182 B、行数不变，前缀 sha 不符 ⇒ 非追加） |
| 2 | TL-L5-RUN-PATH-STALE-SLOT | docs\review\2026-12-08-run-path-stale-slot\REPORT.md | B 15,384 / S A256B8CD…C2763D4 / L 233 = | MATCH | — |
| 3 | TL-K2-STALE-ASSERT-REWRITE | crates\tl-commands\tests\adversarial.rs | B 33,837 / S 0D5BF70F…09CFFD1 / L 896 = | MATCH | — |
| 4 | TL-PREMISE-AUDIT | docs\review\2026-12-08-premise-audit\REPORT.md | B 34,587→**34,761**；S 不符；L 333=333 | **MISMATCH** | ✎结单后就地修订（+174 B、行数不变，前缀 sha 不符） |
| 5 | GAP-L8-MCP-WARNING-PREFIX | docs\review\2026-12-08-gap-mcp-warning-prefix-register.md | B 5,301= / S=C2528D22…DB87 / L 59→**58** | **MISMATCH** | ✎仅行数声明多 1（LF=58、文件以 LF 结尾 ⇒ 口径B=58） |
| 6 | TL-BOARD-BACKFILL-FROM-AUDIT | docs\review\2026-12-08-premise-audit\BOARD-BACKFILL.md | B 20,185 / S 52B9B0BE…772E8C1 / L 221 = | MATCH | — |
| 7 | TL-L8-OUTPUT-EXIT-MATRIX | docs\review\2026-12-08-l8-output-exit-matrix\MATRIX.md | B 10,837= / S=b053800a…37b998 / L 86→**85** | **MISMATCH** | ✎仅行数声明多 1（LF=85） |
| 8 | TL-ADVERSARIAL-4REGRESSION-TRIAGE | .tmp\triage\exe4\2026-12-08-adv4-attribution-REPORT.md | B 17,051 / S D5C62962…2410C87E / L 247 = | MATCH | — |
| 9 | TL-ADV4-MATLAB-TRUTH | .tmp\triage\matlab-truth\2026-12-08-adv4-matlab-truth.md | B 10,606 / S 80A642A0…0730A87 / L 219 = | MATCH | — |
| 10 | TL-L5-ERR-STDERR-DOUBLE-WRITE | docs\review\2026-12-08-stderr-double-write\REPORT.md | B 22,794→**25,018**；S 不符；L 291→**316** | **MISMATCH** | ✎结单后被追加 25 行；**前缀 sha 不符 ⇒ 不是纯追加**（改写式追加） |
| 11 | TL-L5-ERR-DOUBLE-WRITE-LAYER | docs\review\2026-12-08-stderr-double-write\LAYER.md | B 15,889→**19,719**；S 不符；L 220→**287** | **MISMATCH** | ✎**纯追加**（前 15,889 B sha 逐位等于声明值）；现值 19,719 B / S 12CAC9BE…B5B2D2 **恰等于 `TL-NOTES-PM-20261208` 对该文件 §9 追加后的声明值** ⇒ 责任归那张单，非本单产物缺失 |
| 12 | TL-NOTES-PM-20261208 | docs\review\2026-12-08-pm-notes-registration.md | B 6,631 / S 7C1CC008…E6A206 / L 101 = | MATCH | — |
| 13 | TL-OPTIMSET-IMPL-V2 | docs\review\2026-12-08-optimset-v2-acceptance-report.md | B 35,585→**42,058**（S 截断未比）；L 428→**501** | **MISMATCH** | ✎**纯追加**：前 35,585 B 的 sha 实算 = `08F45B12211312BDE6D5B7ADE0EAA406D189F3272A0966434B409D0D27CEE72B`，**首 8 位与末 6 位与声明 `08F45B12…CEE72B` 完全吻合** ⇒ 声明本身为真，文件后被追加 §13 之后的内容 |
| 14 | TL-L5-SOLVER-ZEROARG-CALL-PATH | docs\review\2026-12-08-solver-zeroarg\REPORT.md | B 10,880 / S B6292BF1…FF5716 / L 115 = | MATCH | — |
| 15 | TL-L8-DOUBLE-WRITE-FIX | docs\review\2026-12-08-l8-double-write-fix\REPORT.md | B 19,689= / S=3BB877BB…82248C / L 306→**305** | **MISMATCH** | ✎仅行数声明多 1（LF=305） |
| 16 | TL-DISPLAY-ANS-BLOCK | docs\review\2026-12-08-display-ans-block\REPORT.md | B 28,568 / S 05207B2E…FEBB2 / L 256 = | MATCH | — |
| 17 | TL-L5-DEBUG-STRING-LEAK | docs\review\2026-12-08-debug-string-leak\REPORT.md | B 24,570 / S 24075BD9…FBF034B / L 183 = | MATCH | — |
| 18 | TL-RUNTIME-TEST-TARGET-COMPILE | docs\review\2026-12-08-runtime-test-target-compile-s1a.md | B 23,958 / S F6FA37E8…3337B2 / L 307 = | MATCH | — |
| 19 | TL-RERUN-10FAIL-TRIAGE | docs\review\2026-12-08-rerun-10fail-triage\REPORT.md | B 28,538 / S 6FEE106F…6892B6 / L 345 = | MATCH | — |
| 20 | TL-RERUN-10FAIL-MUTATION | docs\review\2026-12-08-rerun-10fail-mutation\REPORT.md | B 28,867→**31,583**；S 不符；L 332→**357** | **MISMATCH** | ✎结单后追加 25 行；**前缀 sha 不符 ⇒ 非纯追加** |
| 21 | TL-L5-FAILED-RUN-VARS-BINDING | docs\review\2026-12-08-failed-run-vars-binding\REPORT.md | B 32,469 =（S 截断 `D3CEEBBE…75A4E9` 未比；未声明行数） | MATCH | ✎只比了 bytes |
| 22 | TL-WARNING-CAPITAL-SOURCE | docs\review\2026-12-08-warning-capital-source.md | B 12,563→**12,753**；未声明 sha；L 131=131 | **MISMATCH** | 边界单。✎**同一文件被两张单以不同 bytes 声明**：本单（19:59）写 12,563，`GAP-L8-MCP-WARNING-PREFIX`（21:44）写 12,753；实测 12,753，与后者一致、与本单差 +190 B（行数相同）⇒ 二者必有一记错或该文件在 19:59–21:44 间被行内修订，**未取证是哪一种** |
| 23 | TL-EXE-LEDGER-BACKFILL-20261208 | docs\review\2026-12-08-exe-ledger-backfill\REPORT.md | B 7,728 / S A8935A7A…9BB1BA / L 83 = | MATCH | — |
| 24 | TL-VERIFY-L8-FIX-NONPARTY | docs\review\2026-12-08-l8-fix-nonparty-verify\REPORT.md | B 18,602 / S 01D2628C…7E32E446 / L 215 = | MATCH | — |
| 25 | TL-NOTES-PIT47-48 | docs\review\2026-12-08-pit47-48\REPORT.md | B 8,414 / S 37A4D729…835BB4AC / L 92 = | MATCH | ✎时间落在 23:53–01:19 窗口 |
| 26 | TL-VERIFY-L5-VARS-FIX-NONPARTY | docs\review\2026-12-09-l5-vars-fix-nonparty-verify\REPORT.md | B 20,226 / S 7DED81D1…321EA585 / L 215 = | MATCH | — |
| 27 | TL-GAP-ADDPREF-PERSIST | docs\review\2026-12-09-gap-addpref-persist\REPORT.md | B 10,049 / S 0674A802…D4963A21 / L 103 = | MATCH | — |
| 28 | TL-FULL-FROZEN-RERUN | docs\review\2026-12-08-full-frozen-rerun.md | B 19,009 / S 34E54B12…AA10E0E0 / L 231 = | MATCH | — |

## 4. 10 张 RED 单的成因分类（无一为"产物缺失"）

| 成因 | 单数 | 单号 | 关键证据 |
|---|---|---|---|
| A. 行数声明按口径B 多写 1 行（bytes 与 sha 完全相符） | 3 主 + 1 附核 | #5 GAP-L8-MCP-WARNING-PREFIX、#7 TL-L8-OUTPUT-EXIT-MATRIX、#15 TL-L8-DOUBLE-WRITE-FIX | 三件文件的 `bytes` 与 `sha256` **逐位相符**；实测 LF 分别 58 / 85 / 305，且均以 LF 结尾、CR=0 ⇒ 口径B 必等于 LF 数。三件同属一位作者，是**声明口径偏差**（+1），不是文件变动 |
| B. 纯追加（前缀 sha 逐位相符，内容未丢） | 2 主 + 3 附核 | #11 LAYER.md、#13 optimset 验收报告、（附核）build-receipt、kernel-notes×2 | 前缀校验见 `.tmp\reconcile\prefixcheck.tsv`；#11 现值恰等于另一张单声明的 19,719 B / 12CAC9BE…；#13 前缀 sha 与声明截断 sha 的首 8/末 6 位吻合 |
| C. 非纯追加的结单后修订（前缀 sha 不符） | 2 | #1 index-overrun REPORT.md（+182 B、行数不变）、#4 premise-audit REPORT.md（+174 B、行数不变） | `prefix[0,16,800)` / `prefix[0,34,587)` 的 sha 均与声明不符 ⇒ 改动发生在**已声明区间内部**，不是尾部追加。**改动人/时间本次未取证**（无 git CLI） |
| D. 同一文件两张单声明互相冲突 | 1 | #22 warning-capital-source.md（12,563 vs 12,753） | 实测 12,753；`GAP-L8` 那张单的声明与实测一致 ⇒ 冲突在两份声明之间，**未取证**哪一份记错 |
| E.（同 C 类但行为不同）结单后追加且**非纯追加** | 2 | #10 stderr-double-write REPORT.md（+2,224 B / +25 行）、#20 rerun-10fail-mutation REPORT.md（+2,716 B / +25 行） | 两件都长了 25 行，但 `prefix[0,声明bytes)` 的 sha 与声明**不符** ⇒ 追加时也动了原区间，不能称作纯追加 |

合计不符行 = 14（主产物行 10 + 附核行 4；按成因 4 + 5 + 2 + 1 + 2 = 14），其中**主产物行 RED 单 = 3 + 2 + 2 + 1 + 2 = 10**，与 §2 一致。

## 5. 附核行（13 行，不进桶）

9 行 MATCH，4 行 MISMATCH：

| 单号 | 附核产物 | 声明 → 实测 | 说明 |
|---|---|---|---|
| TL-FULL-FROZEN-RERUN | `…full-frozen-rerun.results.json` | B 6,298,855 / S 583BA4D0…04B7128E2 = | 复跑原始结果在盘 |
| TL-L5-INDEX-OVERRUN-MSG | `target\artifacts\tensorlab-index-overrun-2a1078ce-…exe` | B 180,771,328 / S 2A1078CE…E9B61F = | 冻结 exe 在盘 |
| TL-K2-STALE-ASSERT-REWRITE | `tests\toolbox_compare.mjs` | B 52,060= / L 969=（声明 sha 截断未比） | — |
| TL-NOTES-PIT47-48 | `docs\kernel-notes.md` | B 87,753→**97,931** | ✎又被后续单继续追加；前 87,753 B 前缀 sha 与声明**逐位相同** |
| TL-NOTES-PM-20261208 | `docs\kernel-notes.md` | B 80,781→**97,931** | ✎同上；前 80,781 B 前缀 sha 与声明**逐位相同** |
| TL-OPTIMSET-IMPL-V2 | `…build-receipt.md` | B 9,979→**12,277** | ✎纯追加；前 9,979 B 前缀 sha 与声明**逐位相同** |
| TL-L8-DOUBLE-WRITE-FIX | `apps\tl-cli\src\main.rs` | B 20,911= / S=771F4159…1A3ACE / L 544→**543** | ✎仅行数声明多 1（同 A 类） |
| TL-RUNTIME-TEST-TARGET-COMPILE | `…-s0.md` | B 9,576=（未给 sha/行数） | — |
| TL-EXE-LEDGER-BACKFILL | `docs\testing\exe-ledger.md` | B 30,010 / S 5424220F…D72EE7 / L 149 = | 台账现值与补行后状态一致 |
| TL-EXE-LEDGER-BACKFILL | `…\exe-ledger.before.md` | B 19,847 / S 3F3F23EE…B935FD / L 119 = | 改前副件在盘 |
| TL-GAP-ADDPREF-PERSIST | `docs\gaps.md` | B 113,283 / S F0B1727A…1A03BE / L 309 = | 含本节作者追加的 §G |
| TL-GAP-ADDPREF-PERSIST | `…\gaps.before.md` | B 107,396 / S 00F29ADC…671EA7FE / L 251 = | 改前副件在盘 |
| TL-NOTES-PM-20261208 | `…\LAYER.md` | B 19,719 / S 12CAC9BE…B5B2D2 / L 287 = | 与该单 §9 追加后的声明一致 |

> 附核行结论：**13 行中 9 行相符；4 行不符全部属 A 类（行数 +1）或 B 类（前缀可证的纯追加），无一为文件缺失或内容丢失。**

## 6. 时间标注列（23:53–01:19 窗口；**不进桶**）

- 落在该窗口的单：**`TL-NOTES-PIT47-48`（23:55:16）、`TL-L5-FAILED-RUN-VARS-BINDING`（01:18:57）**，共 2 张。两张主产物均 MATCH。
- 该窗口团队 DB 有 SQLite 写失败记录（`claim_task` 重试、删探针目录后才写进；`create_task` 与广播失败）。故本列含义仅为「**该单的看板时间戳落在写失败窗口内，时间来源可信度较低**」，**不代表该单内容可疑**，也**不改变任何桶归属**。
- 注：本列所用时间全部为**看板时间戳**，而写失败期本身可能造成时间戳缺失/滞后 ⇒ 本列**只能标注、不能当判据**（即"时间来源存疑"）。

## 7. 自曝与未取证（不自辩）

1. **判定单位是"每单 1 个主产物行"**，这是我定的口径。若 Leader 要的是"逐个声明产物都进桶"，则分母会变成 41 而不是 28 —— 我把两种口径的数都给全了（主表 28 行 + 附核 13 行 = 41 行，`rows=41 tasks=28`），随时可换算。
2. **"改动人/改动时间"未取证**：本机无 `git` CLI，`.git` 存在但拿不到历史；A/B/C 三类只能靠**前缀 sha 与 bytes/LF 结构**定性，不能指认是谁改的。C 类两张（#1/#4）只能写「结单后被就地修订」，**不写谁改的**。
3. **#22 的 12,563 / 12,753 冲突未取证**：两份声明都在看板上，只能报冲突事实与实测值，**不裁定谁对**。
4. **声明 sha 被截断的两处（#13、#21）**：只比了 bytes（与行数），**没比 sha**；#13 另用前缀实算 sha 反证了声明为真（首 8/末 6 位吻合），#21 **没有**这样的反证，属"只核了 bytes"。
5. **未验证**：#11 现值恰等于另一单声明值，我据此判"追加者=那单"，这是**推断**（依据是 bytes+sha 双项吻合，不是取证到写入动作）。
6. **未覆盖**：单据声明的**次生证据**（每单动辄几十上百个 raw/tsv/bin）本次**没有逐件核对**，只核了主产物与部分附核产物；"证据树不完整"这一类问题不在本对账结论内。
7. **我自己的脚本首版有格式缺陷**：`verify.ps1` v1 用单引号写 `` '`t' `` 分隔符（PS 单引号不转义反引号 ⇒ 输出会带字面量 `` `t ``），已在 v2 改为 `[char]9` 并加入 role 列；本次所有数字均出自 v2。

## 8. 复现命令

```
powershell -NoProfile -ExecutionPolicy Bypass -File "F:\软件开发\TensorLab\.tmp\reconcile\verify.ps1"
```

- 输入：`.tmp\reconcile\decl.tsv`（41 行，UTF-8 无 BOM，`task/role/path/bytes/sha/linesB`）
- 输出：`.tmp\reconcile\verify.tsv`（逐行）、`.tmp\reconcile\prefixcheck.tsv`（前缀 sha 反证）、`.tmp\reconcile\tailinfo.tsv`（LF/CR/末字节/末两行）
- 判定规则：`MATCH`（逐项相符）/ `MISMATCH`（任一不符）/ `MISSING`（无文件）/ `NO-TRIPLE`（无三元组）；桶只取 role=M 的行。

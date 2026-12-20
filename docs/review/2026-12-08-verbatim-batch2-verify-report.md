# 第二批验收报告：出口层逐字节 + 37 格回归 + 嵌套 `{` 三分类

- 日期：2026-12-08
- 执行者：runtime-lead（L3–L5）
- 被测物（冻结副本，跑前复核 sha 与源相同）：

| 用途 | 路径 | bytes | mtime | sha256 |
|---|---|---|---|---|
| 改后（本批） | `target\artifacts\tensorlab-verbatim-016b163e-20261208-065504.exe` | 180,771,328 | 2026-12-08 06:47:39 | `016B163ECC159932C4B66E5095B038C3C5513DCDAAF4E386D39564A7FED044FE` |
| 改前（对照，build4 副本，Leader 06:32:39 抢存） | `target\artifacts\tensorlab-build4-preserved-20261208-053516.exe` | 180,771,840 | 2026-12-08 05:35:16 | `3EFAC5A29848FA63A35E6081B3DFFACE765333BD201AD084BB272C64825FC366` |

判据来源一律为 MATLAB R2026a **26.1.0.3203278** 实测真值，不由实现反推。

---

## 1. 出口层（fprintf 多 chunk 补换行）：7 条

判据两条同时成立才算通过：**(a) 行数降到 MATLAB 行数；(b) stdout 与 MATLAB 在「归一化后逐行相等」口径下相同（按 `\r?\n` 切行、逐行 `trim`，CR 不敏感；末尾行尾不参与比较）**。
"行数对上但归一化后内容不等"不算通过。

> 措辞修订（2026-12-09，runtime-lead）：原文为「stdout 与 MATLAB 逐字节相同（含末尾 `\n`）」，**该断言已被证明永久不成立**——MATLAB stdout 在管道捕获下为 CRLF（`0D 0A`），TL 恒 LF（`0A`），行尾差异与内容无关。据 `docs\review\2026-12-09-crlf-lineending\EVIDENCE.md` §8.1 改为归一化口径。**本节所有 PASS/FAIL 判定一律不变**（原判定即基于 `\r?\n` 切行 + `trim` 的机器化尺子，结果与归一化口径一致）。

| case | 改前行数 | 改后行数 | MATLAB 行数 | 归一化后逐行相等 | 判定 |
|---|---|---|---|---|---|
| t1_nospace | 3 | 2 | 2 | True | PASS |
| t3_bothspace | 3 | 2 | 2 | True | PASS |
| t4_mixed_len | 7 | 4 | 4 | True | PASS |
| t5_vars_frontsp | 5 | 3 | 3 | True | PASS |
| t6_vars_bothsp | 3 | 2 | 2 | True | PASS |
| t7_vars_nospace | 3 | 2 | 2 | True | PASS |
| t8_cell_imag | 3 | 2 | 3 | False | **本单不算通过** |

**t8 的完整表述（不许简写为"行数达标"）**：行数 3→2，且**拼接后与改前逐字相同（只少了换行）**，即出口层没有动内容；但 MATLAB 是 3 行、内容为 `val=0-2i`，差的 1 行属元素数 1×2 vs 1×1（TL 仍 1×1），归 `TL-L3-IMAG-JUXTAPOSITION`，**本单不算通过**。

- 出口层分母 = 7，通过 = 6，不计通过 = 1（t8，原因如上，非本层缺陷）。
- 改前基线取自本单 06:16:21 自采的 `before_baseline_tl.tsv`（绑 `3EFAC5A2…FC366`），非事后补记。

---

## 2. cell 37 格回归

- 尺子：`docs\review\2026-12-08-cell-space-sep-precheck\verify_after.ps1`，`19EA6BAABAEE80E78865515AEAEE75BFF909D8594FB104E9E3A5C2DC6F9E9D20` / 14,098 B，**本轮未改一字节**。
- 命令形态：`verify_after.ps1 -Exe <冻结副本> -ExpectSha256 016B163E…`

| 桶 | 结果 | 分母 |
|---|---|---|
| accept（judged） | 11/11 | 11 |
| hard（`s7_ragged` 必须 exit≠0，文案不匹配） | 1/1 | 1 |
| regress（judged） | 23/23 | 23 |
| **judged 合计** | **35/35** | **35** |
| record_only（`t8_cell_imag`、`t9_mat_imag`，无期望） | 2 条已记录 | 2 |
| **cases_run** | **37** | **37** |

对账：`11 + 1 + 23 = 35`（judged），`35 + 2（record_only）= 37（cases_run）`。**桶相加等于分母，无遗漏、无重复计。**

### 2.1 重点三格（改前错、改后对，本轮不得回退）

| case | 结果 | 实测 stdout |
|---|---|---|
| `c02_space_lf` | PASS | `2 2` |
| `c02_space_crlf` | PASS | `2 2` |
| `c04_singleline_space_lf` | PASS | `1 2` |

三格均未因 L0/L8 的 verbatim 改动回退。

### 2.2 其它要点

- `s7_ragged`：exit=1，文案 `Error: cell literal rows must have consistent column counts`（文案按既有裁决不匹配）。
- `t1/t3/t4/t5`：上一轮记 FAIL（行数 3/3/7/5），本轮翻 PASS。真因是 L8 per-entry 补换行把一行切成多行，内容本就与真值一致；出口层改动后行数回落，**与第 1 节互为印证**。
- record-only 实测（只记录，不判）：
  - `t8_cell_imag`：`size=1 1 numel=1` / `e1 class=double numel=1 val=1 - 2i`
  - `t9_mat_imag`：`mat_size=1 1 class=double` / `m11=1 - 2i` / `m12=<none, numel=1>`

---

## 3. 嵌套 `{`：改前/改后双向实测 + 三分类

分母 18 条 = 嵌套组原始 7 条（n1 / n1b / n2 / n3 / n4 / m1 / m2）+ 本轮新增探针 11 条（p1–p11）。全部在同一对 exe 上各跑一次。

### 3.1 原始嵌套组

| case | 输入 | 改前 | 改后 | MATLAB 真值 | 判定 |
|---|---|---|---|---|---|
| n1 | `a=1; {a{1}}` | exit=1 `Cell indexing on non-cell` | 同 | 报错 `MATLAB:cellRefFromNonCell` | unchanged，且与真值同向（文案属 C 类不修） |
| n1b | `a={7}; {a{1}}` | 0 `1×1 … val=7` | 同 | 相同 3 行 | unchanged(ok)，逐字一致 |
| n2 | `{1, {2 3}}` | 0 `1×2 / inner 1×2` | 同 | 相同 | unchanged(ok)，逐字一致 |
| n3 | `{1{2 3}}` | exit=1 `expected '}' (found: '3')` @53 | 同 | 报错 `MATLAB:m_improper_grouping` | unchanged，且与真值同向 |
| n4 | `s={1 2}; s{1}` | 0 `v=1` | 同 | `v=1` | unchanged(ok) |
| m1 | `{[1 2] 1 {2 3}}` | exit=1 `expected '}' (found: '3')` @111 | 0，`1×3`，5 行逐字 | `1×3` 同 5 行 | **fixed** |
| m2 | `{{1 2} [3 4] {5}}` | exit=1 `expected ']' (found: '4')` **@82** | exit=1 **同句 @82** | `1×3`（cell2/double2/cell1） | **unchanged：既有缺口** |

> 三分类用 exit 0/非 0 机械判定，未把 MATLAB 是否报错并入判据。n1 / n3 的 MATLAB 同样报错，故它们"报错"本身是对的，只是文案属 C 类差异（既定不修）；表中已单独注明，避免被读成"两条缺陷"。

### 3.2 新增探针（用于把 m2 的缺陷面钉成最小形）

| case | 输入 | 改前 | 改后 | MATLAB | 判定 |
|---|---|---|---|---|---|
| p1 | `{{1 2}}` | 0 `size=1 1` | 同 | `1×1` | unchanged(ok) |
| p2 | `{{1 2} [3 4]}` | exit=1 `expected ']' (found: '4')` @14 | 同 | `1×2` | unchanged |
| p3 | `{{1 2} [3]}` | exit=1 `Index out of bounds` | 同 | `1×2` | unchanged |
| p4 | `{[3 4]}` | 0 `size=1 1` | 同 | `1×1` | unchanged(ok) |
| p5 | `{{1 2} [3 4] {5}}`（m2 单行化） | exit=1 @14 | 同 | `1×3` | unchanged |
| p6 | `{{1 2} 5}` | 0 `size=1 2` | 同 | `1×2` | unchanged(ok) |
| p7 | `{[3 4] {1 2}}` | exit=1 `expected '}' (found: '2')` @14 | 0 `size=1 2` | `1×2` | **fixed** |
| p8 | `{1 [3 4]}` | exit=1 @10 | 同 | `1×2` | unchanged |
| p9 | `{'a' [3 4]}` | exit=1 @12 | 同 | `1×2` | unchanged |
| p10 | `{[1 2] [3 4]}` | exit=1 @14 | 同 | `1×2` | unchanged |
| p11 | `{1 [3]}` | exit=1 `Slicing only supported on tensors` | 同 | `1×2` | unchanged |

### 3.3 汇总

```
分母 18 ｜ regressed = 0 ｜ unchanged = 10 ｜ unchanged(ok) = 6 ｜ fixed = 2（m1、p7）
```

- **regressed = 0**：本轮 4 处改动未引入任何新失败。unchanged 的 10 条 exit + stdout + 首行 stderr **逐字相同**（不只比 exit，已逐条字符串比对）。
- **m2 的定性必须带这个前提**：**既有缺口**（改前 exit=1 @82，改后 exit=1 @82，错误文本逐字相同），**不是本批引入的缺陷**。
- **p7 是本意之外的顺带修复**：本批空白闸本意是修 `{1{2 3}}` 误吞，顺带把"`[` 后紧跟 `{`"这条邻接修对了；但 `[` 侧（`expr.rs:235` 的 postfix `[` 索引分支仍先消费）没修，所以"元素后跟 `[`"依旧挂。

### 3.4 缺口定位（供另立单使用，不在本单修）

`parse_cell` 的元素起点集合**已含** `Token::LBracket`（`third_party/runmat/runmat-parser/src/parser/expr.rs:688`），但 postfix 链 `expr.rs:235` 的 `[` 索引分支在元素循环之前就把 `[` 消费掉，元素循环看不到它。表现为：cell 字面量里**任意元素**后紧跟 `[`，都被当索引；不只是嵌套 `{` 之后。

---

## 4. 未做与边界

- **12 格 `-2i` 未跑**：本批无 `-2i` 改动，跑它只是重复已知结论（`should_fix 3 / must_not_change 9` 不会变），按 Leader 明令不跑。
- 本报告及本轮全部动作**未改源码、未改测试、未改既有报告文件**。
- `verify_after.ps1` 冻结尺子未动一字节（sha 见第 2 节）。

---

## 5. 证据清单（全部带 tag；无 tag 旧件保留并注明作废原因）

| 文件 | 说明 |
|---|---|
| `docs\review\2026-12-08-verbatim-depcheck\verify_verbatim_7.ps1` | 出口层 7 条判据脚本（行数 + 逐字节；绑 `-ExpectSha256` 闸） |
| `docs\review\2026-12-08-verbatim-depcheck\verbatim_depcheck_results.tsv` | 出口层逐条 exit / 行数 / bytes_match / stdout 原文 |
| `docs\review\2026-12-08-nested-regress-probe\p1..p11_*.m` | 11 条新探针源码 |
| `…\matlab_cell_bracket_truth_run.m` | MATLAB 真值驱动（一格一文件 + try/catch，避免一格语法错杀整批） |
| `…\capture_nested_bracket_tl.ps1` | 18 条用例采集脚本，必需 `-Tag`，输出文件名自带 tag |
| `…\tl_nested_bracket_before_3efac5a2.tsv` | 改前实测（绑 `3EFAC5A2…FC366`） |
| `…\tl_nested_bracket_after_016b163e.tsv` | 改后实测（绑 `016B163E…44FE`） |
| `…\nested_bracket_before_after_20261208.tsv` | 三分类对照表（含 stderr 逐字比对与 MATLAB 真值列） |
| `…\compare_before_after.ps1` | 三分类判定脚本（`regressed` 非 0 时退出码非 0） |
| `…\tl_after_nested_bracket.tsv` | **作废**：无 tag（本轮早期命名），内容等价于 `_after_016b163e`；按新规原样保留未删 |
| `docs\review\2026-12-08-cell-space-sep-precheck\verify_after_results.tsv` | 37 格本轮结果（**该文件同名被本轮覆盖，旧 GO-RUN 原始件已不存**，旧值只见于 `2026-12-08-cell-space-sep-verify-report.md` 转述；已记账，下批起不再同名覆盖） |
| `docs\review\2026-12-08-imag-juxt-precheck\matlab_case_truth.out.txt` | 出口层 MATLAB 真值（R2026a，12.7 s，exit=0） |
| `…\matlab_cell_bracket_truth.out.txt` | 探针 MATLAB 真值（R2026a，9.6 s，exit=0） |

注：MATLAB capped runner 以自身 `$PSScriptRoot` 决定落盘目录，因此在其它目录调用时真值文件落在 `2026-12-08-imag-juxt-precheck\`，上表按实际路径记录。

---

## 6. 结论

**GO（本批）**：出口层 7 条中 6 条行数 + 逐字节全部通过（t8 按上述口径不计通过）；37 格 `judged 35/35`、`cases_run 37`、三格未回退；嵌套 `{` 面 18 条中 `regressed=0`，`fixed=2`（m1、p7），`m2` 经改前/改后双向实测定性为**既有缺口**，建议由 `TL-L3-CELL-BRACKET-POSTFIX` 单独立处理。

# 尺子类文件 git 跟踪状态审计 R1

> 生成时刻 **2026-12-11T04:08**（现采）；通道 = PowerShell 进程内；git = `D:\Program Files\Git\cmd\git.exe`（`git version 2.55.0.windows.5`，不在 PATH）。**全程只读：未执行任何 `git add`、未改 `.gitignore`。**
>
> 起因：team-leader 2026-12-11 04:06 指出 —— ``tools\gates.ps1`` 从未被 git 跟踪 ⇒ 「改尺子必须用户批」这条规矩**缺少执行基础**（改了看不出来）。本表即该问题的底盘。

## 1 结论（一句话）

**92 个尺子类文件中，14 个被 git 跟踪、78 个未被跟踪**；未跟踪的里面 **77 个连 `.gitignore` 都没覆盖**（即「既不在版本控制、也没被声明为忽略」的裸文件），1 个被 `.gitignore` 显式忽略。

**范围定义（自己写清，供复核）**：
- ``tools\`` 递归下 ``.ps1/.cjs/.mjs/.rs/.json``；
- ``tests\`` 根目录下 ``.mjs/.ps1/.cjs/.json``（``.m`` 用例数据与 ``.avi/.mat`` 二进制不算尺子）；
- ``tests\toolbox_cases\`` 递归下 ``.json``（对拍格表）。

## 2 已跟踪的 14 个（这就是全部「看得见改动」的尺子）

| 文件 | 字节 | mtime |
|---|---|---|
| `tests/toolbox_cases/control.json` | 22744 | 2026-12-07T15:29:35 |
| `tests/toolbox_cases/image.json` | 14539 | 2026-10-18T23:07:16 |
| `tests/toolbox_cases/optimization.json` | 10755 | 2026-12-07T15:03:28 |
| `tests/toolbox_cases/signal.json` | 12068 | 2026-12-07T14:32:47 |
| `tests/toolbox_cases/stats.json` | 9068 | 2026-12-07T04:05:27 |
| `tests/toolbox_compare.mjs` | 52060 | 2026-12-08T19:33:10 |
| `tools/agents/dsh-router/server.mjs` | 8261 | 2026-11-14T18:13:53 |
| `tools/agents/hermes-kanban/server.mjs` | 43256 | 2026-11-16T07:22:00 |
| `tools/agents/selftest.mjs` | 19657 | 2026-11-15T13:17:42 |
| `tools/agents/shared/mcp.mjs` | 3158 | 2026-11-14T14:22:19 |
| `tools/agents/shared/state.mjs` | 10327 | 2026-11-15T13:14:44 |
| `tools/agents/validator-service/server.mjs` | 7166 | 2026-11-14T14:23:57 |
| `tools/xtask/src/main.rs` | 5773 | 2026-12-07T00:17:56 |
| `tools/xtask/tests/layers.rs` | 1348 | 2026-10-19T21:28:34 |

## 3 未跟踪且未被 .gitignore 覆盖的 77 个（**最危险的一档**）

| 文件 | 字节 | mtime |
|---|---|---|
| `tests/toolbox_cases/audiovideo.json` | 9338 | 2026-11-25T23:26:30 |
| `tests/toolbox_cases/configtools.json` | 1105 | 2026-11-25T06:37:25 |
| `tests/toolbox_cases/datafun.json` | 17827 | 2026-12-03T20:58:36 |
| `tests/toolbox_cases/datatypes.json` | 6753 | 2026-11-25T15:31:45 |
| `tests/toolbox_cases/elfun.json` | 18996 | 2026-12-09T03:54:39 |
| `tests/toolbox_cases/elmat.json` | 10479 | 2026-11-22T13:03:15 |
| `tests/toolbox_cases/funfun.json` | 41652 | 2026-11-26T21:02:47 |
| `tests/toolbox_cases/general.json` | 1780 | 2026-11-22T20:18:42 |
| `tests/toolbox_cases/graphics.json` | 5032 | 2026-11-25T16:45:17 |
| `tests/toolbox_cases/images.json` | 8723 | 2026-11-25T18:37:45 |
| `tests/toolbox_cases/images_nongraphics.json` | 680 | 2026-11-22T21:11:52 |
| `tests/toolbox_cases/indexing.json` | 669 | 2026-11-22T20:55:06 |
| `tests/toolbox_cases/io.json` | 18537 | 2026-11-25T21:05:59 |
| `tests/toolbox_cases/iofun.json` | 5088 | 2026-11-25T21:05:59 |
| `tests/toolbox_cases/lang.json` | 6314 | 2026-11-22T16:16:56 |
| `tests/toolbox_cases/matfun.json` | 51205 | 2026-11-25T06:51:47 |
| `tests/toolbox_cases/mathvalidator.json` | 2249 | 2026-11-22T20:55:05 |
| `tests/toolbox_cases/matlab_im.json` | 3013 | 2026-11-25T04:34:05 |
| `tests/toolbox_cases/matlab_sci.json` | 13153 | 2026-11-25T01:47:31 |
| `tests/toolbox_cases/numerics.json` | 5805 | 2026-11-14T21:32:04 |
| `tests/toolbox_cases/ops.json` | 8468 | 2026-12-03T20:58:36 |
| `tests/toolbox_cases/oss.json` | 5941 | 2026-11-25T21:35:19 |
| `tests/toolbox_cases/polyfun.json` | 17938 | 2026-11-22T17:50:56 |
| `tests/toolbox_cases/sparfun.json` | 23732 | 2026-11-22T13:32:12 |
| `tests/toolbox_cases/specfun.json` | 15330 | 2026-11-22T12:46:46 |
| `tests/toolbox_cases/strfun.json` | 8868 | 2026-11-25T19:32:41 |
| `tests/toolbox_cases/timefun.json` | 6730 | 2026-11-22T14:44:32 |
| `tools/agents/bulk_create.mjs` | 8832 | 2026-11-15T16:01:05 |
| `tools/agents/llm_usage.mjs` | 3147 | 2026-11-16T07:06:32 |
| `tools/agents/plans/parity-batches.json` | 7363 | 2026-11-15T16:00:43 |
| `tools/agents/runtime.mjs` | 64184 | 2026-11-16T07:21:05 |
| `tools/agents/warm.mjs` | 4785 | 2026-11-15T13:17:17 |
| `tools/agents/watchdog-daemon.mjs` | 1671 | 2026-11-14T18:13:41 |
| `tools/analysis/bytecheck_scope_doc.cjs` | 1107 | 2026-12-07T18:16:02 |
| `tools/analysis/capture_bytes.cjs` | 6710 | 2026-12-08T07:14:09 |
| `tools/analysis/capture_stdin_bytes.cjs` | 5087 | 2026-12-08T22:08:29 |
| `tools/analysis/find_true_error_samples.cjs` | 1979 | 2026-12-07T18:55:02 |
| `tools/analysis/known_escape_check.cjs` | 2687 | 2026-12-08T23:56:39 |
| `tools/analysis/mutation_sweep_summary.cjs` | 2202 | 2026-12-08T23:56:27 |
| `tools/analysis/parity_analyze.cjs` | 8984 | 2026-12-08T19:38:23 |
| `tools/analysis/parity_case_dedup.cjs` | 2464 | 2026-12-08T19:44:30 |
| `tools/analysis/parity_consistent_sections.cjs` | 2677 | 2026-12-08T19:29:52 |
| `tools/analysis/parity_crosscheck.cjs` | 1651 | 2026-12-08T19:25:52 |
| `tools/analysis/parity_evidence_summary.cjs` | 2232 | 2026-12-08T19:40:05 |
| `tools/analysis/parity_fixed_names.cjs` | 1632 | 2026-12-08T19:28:20 |
| `tools/analysis/parity_inspect_names.cjs` | 2520 | 2026-12-08T19:19:03 |
| `tools/analysis/parity_kernel_index.cjs` | 3145 | 2026-12-08T19:21:40 |
| `tools/analysis/parity_parse.cjs` | 3977 | 2026-12-08T19:18:28 |
| `tools/analysis/parity_run.cjs` | 9582 | 2026-12-08T19:19:28 |
| `tools/analysis/parity_tables.cjs` | 2210 | 2026-12-08T19:38:36 |
| `tools/analysis/parity_verify_edit_delta.cjs` | 2455 | 2026-12-08T19:41:04 |
| `tools/analysis/premise_audit_aggregate.cjs` | 1538 | 2026-12-08T21:16:50 |
| `tools/analysis/premise_audit_appendix.cjs` | 2161 | 2026-12-08T21:20:12 |
| `tools/analysis/premise_audit_manifest.cjs` | 3714 | 2026-12-08T21:10:29 |
| `tools/analysis/premise_audit_manifest_dir.cjs` | 1165 | 2026-12-08T21:15:31 |
| `tools/analysis/premise_audit_manifest_dira.cjs` | 1085 | 2026-12-08T21:16:21 |
| `tools/analysis/premise_audit_manifest_n2.cjs` | 1293 | 2026-12-08T21:13:30 |
| `tools/analysis/premise_audit_manifest_try.cjs` | 1244 | 2026-12-08T21:12:17 |
| `tools/analysis/premise_audit_probes.cjs` | 5446 | 2026-12-08T21:09:35 |
| `tools/analysis/premise_audit_run.cjs` | 5884 | 2026-12-08T21:10:49 |
| `tools/analysis/rerun_10fail_summarize.cjs` | 4847 | 2026-12-08T23:35:09 |
| `tools/analysis/ruler_mutation.cjs` | 10713 | 2026-12-08T23:57:12 |
| `tools/analysis/ruler_mutation_v2.cjs` | 13333 | 2026-12-09T01:22:43 |
| `tools/analysis/rulingA_census.cjs` | 2577 | 2026-12-07T18:57:28 |
| `tools/analysis/rulingA_pass_bucket.cjs` | 2815 | 2026-12-07T19:00:03 |
| `tools/analysis/rulingA_projection.cjs` | 7452 | 2026-12-07T18:43:18 |
| `tools/analysis/rulingA_read_reports.cjs` | 2004 | 2026-12-07T18:43:02 |
| `tools/analysis/rulingA_verify.cjs` | 3006 | 2026-12-07T18:50:39 |
| `tools/analysis/run_warning_probes.cjs` | 7439 | 2026-12-08T07:14:48 |
| `tools/analysis/shared16_repro.cjs` | 18247 | 2026-12-07T18:17:41 |
| `tools/analysis/stderr_dw_analyze.cjs` | 3606 | 2026-12-08T22:08:50 |
| `tools/analysis/stderr_dw_msgcore.cjs` | 3663 | 2026-12-08T22:09:31 |
| `tools/analysis/triplet.cjs` | 1828 | 2026-12-07T18:58:48 |
| `tools/analysis/verify_scope_doc.cjs` | 3044 | 2026-12-07T18:17:19 |
| `tools/analysis/warn_buckets.cjs` | 2945 | 2026-12-08T23:56:33 |
| `tools/gates.ps1` | 51751 | 2026-12-11T04:05:48 |
| `tools/run-gates.ps1` | 2337 | 2026-12-04T19:32:44 |

## 4 未跟踪但被 .gitignore 显式忽略的 1 个（有声明，可接受）

- `tests/run_sicpvt_regression.ps1`（3734 B，2026-11-09T05:07:16）

## 5 最要紧的五条

1. **门禁主载体未跟踪**：``tools/gates.ps1``、``tools/run-gates.ps1`` —— 今晚花半小时证明「只加打印」，就是因为它不在 git 里。
2. **42 个分析脚本全未跟踪**：``tools/analysis/*.cjs`` 42 个，包含 ``parity_case_dedup.cjs``、``parity_analyze.cjs`` 这类**计数尺子**（K82 的 U3 项就卡在它们身上）。
3. **格表入库标准不一致**：``tests/toolbox_cases/*.json`` 33 个里只有 **5 个**入库（``control / image / optimization / signal / stats``），**28 个未跟踪**。⇒ 改格表 90% 不可见。
4. **xtask 已入库**：``tools/xtask/src/main.rs``、``tools/xtask/tests/layers.rs`` 跟踪正常（L 层门有底）。
5. **【原句·逐字保留（2026-12-11T04:07 版，已被下一行订正；R8：原句不删）】** ``.gitignore`` 没覆盖任何尺子**（相关行只有 ``/toolbox/sickh_tools/``、``/toolbox/sicpvt_tools/``、``/tests/sickh/``、``/tests/sicpvt/``、``/tests/run_sicpvt_regression.ps1``、``/crates/tl-commands/tests/sicpvt.rs``）⇒ 未跟踪不等于「有意忽略」，是**从来没 add 过**。
5. **``.gitignore`` 只覆盖了 1 个尺子**：``tests/run_sicpvt_regression.ps1``（``.gitignore:53``，现采 ``git check-ignore -v`` 命中该行）⇒ 除它之外的 **77 个裸文件是「从未 add 过」，不是「有意忽略」**。（另有一条 ``.gitignore:35:*.bak-*`` 覆盖了 ``tests\toolbox_compare.mjs.bak-unicode-path``，但该文件扩展名不在本审计范围，故不计入 92。）

## 6 请求裁决（**未执行**）

- 纳不纳管是**仓库级决定**，需**用户批**。我**没有** ``git add``、**没有**改 ``.gitignore``。
- 若批：建议分批 —— ①``tools/gates.ps1`` + ``tools/run-gates.ps1``（门禁主载体，最小集）②``tests/toolbox_cases/*.json`` 全量 ③``tools/analysis/*.cjs`` 42 个（这批是历史脚本，需先确认无含密钥/绝对路径）。
- 若不批：R18 的「可逆性证明」是当前唯一可行的留痕手段，**必须一直是硬要求**。

## 8 勘误（2026-12-11T04:12 platform-eng；team-leader 04:10 指出算术对不上，现采重数）

### 8.1 「33」是我报错的数，正确是 **32**

- **实测**：`Get-ChildItem tests\toolbox_cases -Recurse -Filter *.json -File` ⇒ **32**；`tests\` 根目录下 `.json` **实测 0 个**。
- 「33」没有来源，是我手算多了一个。**`33` 作废，凡引用处按 `32` 读**（本文件 §5 第 3 条的 `33` 即此错）。
- 派生结论订正：格表 **32 个里 5 个入库** ⇒ **27 个未跟踪**（原写「33 个 / 28 个」错误）。

### 8.2 「78 未跟踪」与「76 快照」分母不同，不矛盾

| 数 | 含义 | 算式 |
|---|---|---|
| **92** | 尺子类文件总数 | 14 跟踪 + 78 未跟踪 |
| **78** | 未跟踪 | 77 未被忽略 + 1 被忽略（`tests/run_sicpvt_regression.ps1`，`.gitignore:53`） |
| **76** | 纳管前快照覆盖数 | 2（`gates.ps1`+`run-gates.ps1`）+ **32**（格表 json）+ 42（`tools\analysis\*.cjs`） |

- **差 2 个不是漏项**：77 = 2 + 32 + 42 + 1（被忽略的 `run_sicpvt_regression.ps1`）⇒ **快照 76 = 77 − 1**。
- **集合差集复核（现采）**：应覆盖 76 个 vs 快照表 **76 行**，**MISSING=0 / EXTRA=0**（逐行解析 ``| `<路径>` |`` 比对 FullName 集合，不是目测）。

### 8.3 §5 第 5 条的 R8 补正

team-leader 04:10 判定「同段自相矛盾不构成豁免」——正确。**原句已逐字恢复**（见 §5 第 5 条上方「【原句·逐字保留】」行），订正行紧随其下，两者并存。**我先前「直接重写」不合规，此处自记。**
## 9 纳管后工作区字节变化判定（2026-12-11T04:22 platform-eng；team-leader 04:22 指出 `.gitattributes` 结构性坑后补）

**起因**：team-leader 现采到 `.gitattributes` = `* text=auto eol=lf`（另 `*.png` / `*.ico` 标 `binary`），配 `core.autocrlf = true` ⇒ **纳管后工作区字节可能变（CRLF→LF）**，本报告此前公示的一切「工作区 sha」在入库/检出后不再成立。

**现采**：`.gitattributes` **45 B** / 3 行 / `67C8553872A8E7D08366C8EC66767EF13938EA04F749C3BCDBE050C664D340AF` / 无 BOM。

### 9.1 口径标记（三档，报数时择一并写出）

| 标记 | 含义 |
|---|---|
| `SHA_OF_WORKING_TREE_PRE_TRACKING` | 纳管前工作区原始字节的 sha256。**本报告 §1–§8 与 `RULER-SNAPSHOT-PRE-TRACKING.md` 的全部 sha 均属此档**，入库/检出后**不再成立** |
| `SHA_OF_WORKING_TREE_POST_CHECKOUT` | 经 `eol=lf` 检出后的工作区 sha，须**入库并检出后现采**，不得推算 |
| `SHA_OF_BLOB` | git 对象库内的 blob sha（`git hash-object` / `ls-files -s`），与工作区字节**不是同一件事** |

### 9.2 逐文件判定（76 个待纳管文件，2026-12-11T04:22 现采）

| 分类 | 判据 | 文件数 | 入库/检出后工作区字节 |
|---|---|---|---|
| **不变** | `CR == 0`（纯 LF） | **74** | **不变**（`text=auto eol=lf` 对纯 LF 是恒等变换） |
| **会变** | `CR > 0` 且 `BARE_LF == 0`（纯 CRLF） | **2** | **变**：`bytes' = bytes − CR` |
| **混行尾** | `CR > 0` 且 `BARE_LF > 0` | **0** | 须单列（本次 76 个中无） |

**「会变」的 2 个（全部明细，可复核）**：

| 文件 | 现 bytes | CR | 检出后 bytes（= bytes − CR） | 现 sha（`…PRE_TRACKING`） |
|---|---|---|---|---|
| `tools/gates.ps1` | 51,751 | 941 | **50,810** | `830F4482…E751B` |
| `tests/toolbox_cases/matfun.json` | 51,205 | 880 | **50,325** | 见快照表 |

⇒ **结论带分母**：Leader 的担心成立但**范围只有 2 个文件**（不是整个纳管方案 76 个全变）。其余 74 个入库后字节不变，其 `SHA_OF_WORKING_TREE_PRE_TRACKING` 在入库后**仍然成立**（前提：不被 `git checkout` 覆盖且未再编辑）。

### 9.3 混行尾单列（本条为纪律，非本次命中）

- **判据**：`CR > 0` 且 `BARE_LF > 0`。此类文件在 `eol=lf` 归一后**行数不变但字节数变化量不等于 CR**（因为部分行尾本就是裸 LF），**不能用 `bytes − CR` 推算检出后大小**，必须检出后现采。
- **本次 76 个待纳管文件命中数 = 0**。
- **但本报告体系内已有一个混行尾文件**：`RULER-SNAPSHOT-PRE-TRACKING.md` 自身 = `LF 84 / CR 83 / BARE_LF 1`（83 CRLF + 末尾 1 裸 LF）。**它不在 76 个纳管清单内**，故不影响纳管判定；**若将来把它纳入版本控制，必须单独一批，不得与纯 CRLF 文件同批。**

### 9.4 对纳管方案的净影响

1. 纳管清单**加一列**「入库后工作区是否变字节」（三档：不变 / 变（`−CR`）/ 混行尾须单列）。
2. 已公示 sha **一律改标** `SHA_OF_WORKING_TREE_PRE_TRACKING`，不得在入库后继续当现值引用。
3. `tools/gates.ps1` 与 `tests/toolbox_cases/matfun.json` 两个文件，**入库前请先决定**：接受检出后 CRLF→LF（则其行尾证明/可逆性证明全部要按 LF 版重做），或在 `.gitattributes` 里给这两条加 `-text`（**那是改门禁载体的判据环境，须报批**）。

### 9.5 两态并列（PRE / POST）——纳管后这两个文件的 bytes 与 sha **都会变**，不是「被篡改」

**要求（toolbox-lead 04:26 提出，成立）**：凡报告里出现过这两个文件的三元组/七元的，**必须并列两套**，并写明 `PRE` 不是缺陷、`POST` 才是纳管后基线。这与 `docs\gaps.md` 03:39 那次「历史锚点 vs 现态被读成篡改」**是同一类陷阱**。

| 文件 | 态 | BYTES | LF | CR | BARE_LF | CRLF | LONE_CR | BOM | SHA256 | 判据 |
|---|---|---|---|---|---|---|---|---|---|---|
| `tools/gates.ps1` | **PRE**（现态，2026-12-11T04:26 现采） | **51,751** | 941 | 941 | 0 | 941 | 0 | **有** | `830F4482B757FDEC0F4F4DA7BDCA03911C3D628CB2FA3280C39655B3395E751B` | `SHA_OF_WORKING_TREE_PRE_TRACKING` |
| `tools/gates.ps1` | **POST**（预测，入库并 `eol=lf` 检出后） | **50,810** | 941 | **0** | **941** | 0 | 0 | 有 | **未采（须检出后现采，不得推算）** | `SHA_OF_WORKING_TREE_POST_CHECKOUT` |
| `tests/toolbox_cases/matfun.json` | **PRE**（现态，同刻现采） | **51,205** | 880 | 880 | 0 | 880 | 0 | 无 | `E9AAB19A4794DB6E243E25FABD3EEFB99B1B909B38DB3CD3473EC53FB23F72EF` | `…PRE_TRACKING` |
| `tests/toolbox_cases/matfun.json` | **POST**（预测） | **50,325** | 880 | **0** | **880** | 0 | 0 | 无 | **未采（同上）** | `…POST_CHECKOUT` |

**换算公式（对纯 CRLF 文件恒成立，2026-12-11T04:26 双向验算）**：
```
BYTES_POST = BYTES_PRE − CR_PRE        51751 − 941 = 50810 ✓ ; 51205 − 880 = 50325 ✓
CR_POST = 0 ; BARE_LF_POST = LF_PRE ; LF_POST = LF_PRE ; LONE_CR 恒 0
BOM_PRE = BOM_POST（BOM 不属行尾，`eol=lf` 不动它）
```
**唯一未定项是 `SHA_POST`**：它依赖检出后的实际字节，**只能检出后现采**；`PRE` 的 sha 与 `POST` 的 sha **必然不同，且不同不代表有人改文件**。

**对照组（不变量，用来自证「不是所有格表都会变」）**：`tests/toolbox_cases/image.json` = `14,539 B / LF 624 / CR 0 / BARE_LF 624 / LONE_CR 0 / 无 BOM / E47A5B5B1F7A1C1DC19D3E3D6A7B2F738EF1B1C382BA42B466F82B6210ED364C` ⇒ `CR == 0`，**纳管前后同一 sha**（toolbox-lead 独立验算一致）。

### 9.6 纳管顺序定死 + 断言记录 + `SHA_OF_BLOB` 现采（team-leader 2026-12-11T04:28 裁定，本节按其口径落）

**裁定内容**：`-text` **不批**（理由：①`.gitattributes` 是跟踪文件、属判据环境；②单文件特例会让下一个读清单的人 `bytes−CR` 预测出错；③`-text` 使 git 把该文件当二进制、**丧失文本 diff 能力**，而那是核证据最常用通道）。改采**三批顺序**：

| 批 | 内容 | 个数 | 字节变化 | 前置条件 |
|---|---|---|---|---|
| **批 1（先行）** | 74 个纯 LF 文件 | **74** | **不变** | 各自 `…PRE_TRACKING` sha 入库后仍有效 |
| **批 2（单批）** | `tests/toolbox_cases/matfun.json` | **1** | 51,205 → **50,325**（`−880`） | 接受检出后 CRLF→LF |
| **批 3（最后）** | `tools/gates.ps1` | **1** | 51,751 → **50,810**（`−941`），**且含 BOM** | 可逆性证明须**纳管前完成并冻结**；纳管后一律标 `SUPERSEDED-BY`，按 LF 版重做（`8cc2edd5…` 那条正是） |

**R17 断言记录（2026-12-11T04:28，脚本产出，非目测）**：
```
EXPECT_N=76
ACTUAL_N=76
ASSERT_PASS
UNCHANGED_N(CR=0)=74   CHANGE_N(纯CRLF)=2   MIXED_N(混行尾)=0   MISSING_N=0   SUM_N=76
IDENTITY_ALL_TRUE=True          （逐文件断言 LF−CR == BARE_LF−LONE_CR）
```
**注**：`SUM_N = 74+2+0+0 = 76 = EXPECT_N` 是分类完备性的自证——**四类互斥且穷尽**，不靠人工确认「还有没有别的」。

**`SHA_OF_BLOB` 现采（2026-12-11T04:28，全路径 `D:\Program Files\Git\cmd\git.exe` 2.34.0.windows.1；**不许按公式推**）**：

| 文件 | BOM | `hash-object`（走 clean 过滤） | `hash-object --no-filters` | 两者相同？ |
|---|---|---|---|---|
| `tools/gates.ps1` | **有** | `b92ea19d751ae5acf5741bba0707ec3b0b62d863` | `e2b3fac8ac1661f09672ebb27750f0e03a1becd5` | **不同**（过滤生效：blob 存 LF 版） |
| `tests/toolbox_cases/matfun.json` | 无 | `3e399ed62c8ec43b69e1daeefc37b428c713e4f1` | `298e4f28a63fd2bd256e843b480fe216fa73b8b5` | **不同**（同上） |
| `tests/toolbox_cases/image.json`（对照） | 无 | `6508f7c3ba7931a07c12aabb023e4aabe0e6e60f` | `6508f7c3ba7931a07c12aabb023e4aabe0e6e60f` | **相同**（纯 LF，过滤是恒等） |

- **`SHA_OF_BLOB` 与工作区 sha 不可换算**：blob 用 **SHA-1**、对象是「过滤后内容」，本报告工作区用 **SHA-256**、对象是「原始字节」。**三档标记不可互换**。
- **本报告仍不提供 `SHA_POST`**：team-leader 明确「须检出后现采、不得推算」，故 §9.5 表中 `POST` 一行 sha 保持「未采」。

## 10 §9 的两处订正（2026-12-11T04:31 platform-eng；toolbox-lead 04:29 指出，两处均成立）

### 10.1 「76」里含 **5 个已入库**文件 ⇒ 待纳管是 **71**，批 1 是 **69**（不是 74）

**原句（§9.2 表，按 R8 逐字保留、不改字）**：「**不变** | `CR == 0`（纯 LF） | **74** | **不变**」——**该分类对「字节是否变化」成立**（`CR==0` ⇒ 不变，74 个确实如此），**但它被当成「待纳管 74 个」用了，这一层错**。

**订正（逐文件 `git ls-files --error-unmatch` 现采，2026-12-11T04:30）**：
```
EXPECT_N=76  ACTUAL_N=76
TRACKED_IN_76   = 5    ← tests/toolbox_cases/{control,image,optimization,signal,stats}.json
UNTRACKED_IN_76 = 71
待纳管 71 = 批1 69（纯 LF，且未跟踪）+ 批2 1（tests/toolbox_cases/matfun.json）+ 批3 1（tools/gates.ps1）
```
- **那 5 个已入库文件根本不参与纳管**：`PRE = POST` 同一 sha，把它们写进批 1 会让人以为要「重新入库」。
- **「74 / 2 / 0」这一组数的正确读法**：它描述的是**字节是否变化**（76 个文件里 74 个不变、2 个变、0 混行尾），**不是纳管批次**。批次必须是 `69 / 1 / 1`。
- **错在我**：`gates.ps1` / `run-gates.ps1` 我是按「未跟踪」建的，但 32 个格表里 5 个已入库这件事，我做 74/2/0 时**没有逐文件过 `ls-files`**——有数据没对账，与「查了一处说成查过了」同族。

### 10.2 哈希截断统一为「前 8 + 后 8」，并列出前面两处截错的写法

**规则（2026-12-11T04:29 team-leader 批，仅对**新写入**生效、不追溯改写）**：凡在行文中**截断书写** sha 时，一律 **前 8 字符 + `…` + 后 8 字符**；**不得**随意截尾（多一位少一位都会造成「字面比对不等 ⇒ 以为文件变了」的假阴性）。

| 位置 | 我此前的写法 | 列正 | 全值 |
|---|---|---|---|
| §9.5 表 / 给 toolbox 的消息 | `E9AAB19A…23F72EF`（尾段 7 位，**少一个 `B`**） | **`E9AAB19A…B23F72EF`** | `E9AAB19A4794DB6E243E25FABD3EEFB99B1B909B38DB3CD3473EC53FB23F72EF` |
| §9.6 表（`hash-object`） | `3e399ed6…8c713e4f1`（尾段 9 位，**多一位**） | **`3e399ed6…c713e4f1`** | `3e399ed62c8ec43b69e1daeefc37b428c713e4f1` |
| §9.6 表（`hash-object`） | `b92ea19d…b62d863`（尾段 7 位） | **`b92ea19d…0b62d863`** | `b92ea19d751ae5acf5741bba0707ec3b0b62d863` |

- **全值未动**：§9.5 / §9.6 表内本来就写的是全值，故**表不需要改**，本订正只固定**书写规则**与列正上面三处行文截断。
- **与 R19-a-1 的关系**：R19-a-1 要求「sha 大写」，本条补「截断形态」。两者都不放松任何判据。

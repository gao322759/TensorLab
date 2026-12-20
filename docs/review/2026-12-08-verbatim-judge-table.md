# 逐行判据表（verbatim 输出）+ 改前基线 —— 交给两位 owner

对象：
- `TL-L0-CONSOLE-TEXT-VERBATIM` → numeric-core-lead：`crates\tl-types\src\payload.rs:96-116` `console_text()` **Output 分支**
- `TL-L8-CLI-PRINT-VERBATIM` → app-ide-lead：`apps\tl-cli\src\main.rs:469-498` `print_report` **Output 分支**

**这张表是唯一验收标准。改完只看这张表，不看自己实现跑成什么样。**
判据来源：MATLAB R2026a **跑同一批脚本文件**得到的真值（`docs\review\2026-12-08-imag-juxt-precheck\matlab_case_truth.out.txt`，exit=0，31 s，`@MATLAB_VER 26.1.0.3203278 (R2026a)`），**不是**从实现反推。

---

## 1. 判据：逐行期望文本（改后必须一字不差）

运行方式：`target\debug\tensorlab.exe run docs\review\2026-12-08-cell-space-sep-precheck\<case>.m`
比对方式：**stdout 按 `\r?\n` 切分、丢弃尾部空行、逐行 `-eq` 比对**；同时 `exit code` 必须 `0`。
（注意：空白与顺序都要对，`val=-1` 前的空格属于内容的一部分。）

> **路径口径（app-ide-lead 06:19 提出，采纳）**：`target\debug\tensorlab.exe` 是活体，合并构建后会被覆盖成新 sha。
> **§2 的三元组（`3EFAC5A2…FC366` / 180,771,840 B / 2026-12-08 05:35:16）是唯一绑定物，路径仅作示意。**
> 复跑时先把 exe `copy` 到 `target\artifacts\<sha256 前 8 位>-verbatim.exe` 再跑，避免"拿另一棵树的输出比这张表"。
> 本表**不与** app-ide-lead 的 7 条 before-hex（绑固化副本 `0E5302F8…8C20` / 180,815,360 B / 2026-12-07 12:42:36，含 12-07 P7 补丁）交叉引用——两棵树，各自自证。

### t1 `t1_nospace.m` — `p = {1-2}` → 2 行
```
size=1 1 numel=1
e1 class=double numel=1 val=-1
```

### t3 `t3_bothspace.m` — `p = {1 - 2}` → 2 行
```
size=1 1 numel=1
e1 class=double numel=1 val=-1
```

### t4 `t4_mixed_len.m` — `p = {1 -2 3}` → 4 行
```
size=1 3 numel=3
e1 class=double numel=1 val=1
e2 class=double numel=1 val=-2
e3 class=double numel=1 val=3
```

### t5 `t5_vars_frontsp.m` → 3 行
```
size=1 2 numel=2
e1 class=double numel=1 val=1
e2 class=double numel=1 val=-2
```

### t6 `t6_vars_bothsp.m`（不在 37 分母内，同判据）→ 2 行
```
size=1 1 numel=1
e1 class=double numel=1 val=-1
```

### t7 `t7_vars_nospace.m`（不在 37 分母内，同判据）→ 2 行
```
size=1 1 numel=1
e1 class=double numel=1 val=-1
```

### t8 `t8_cell_imag.m`（r7 RECORD-ONLY，**不许算通过**）
改后行数应变 2 行，但**内容仍错**（TL 侧 `size=1 1`，MATLAB 真值 `size=1 2` 且第二个元素是 `-2i`）：
```
size=1 1 numel=1          <- 与真值不符（真值 1 2）
e1 class=double numel=1 val=1 - 2i
```
⇒ **t8 只验"行数由 3 变 2"，不得因为行数对齐就宣称该格通过**；内容缺陷归 `TL-L3-IMAG-JUXTAPOSITION`。

---

## 2. 改前基线（已存档，`before_baseline_tl.tsv`）

| 用例 | 改前 stdout 行数 | 改前 stdout（`||` 分行） | 改后应为 |
|---|---|---|---|
| `t1_nospace` | 3 | `size=1 1 numel=1` \|\| `e1 class=double numel=1` \|\| ` val=-1` | 2 行 |
| `t3_bothspace` | 3 | 同上 | 2 行 |
| `t4_mixed_len` | 7 | `size=1 3 numel=3` \|\| `e1 …numel=1` \|\| ` val=1` \|\| `e2 …numel=1` \|\| ` val=-2` \|\| `e3 …numel=1` \|\| ` val=3` | 4 行 |
| `t5_vars_frontsp` | 5 | `size=1 2 numel=2` \|\| `e1 …` \|\| ` val=1` \|\| `e2 …` \|\| ` val=-2` | 3 行 |
| `t6_vars_bothsp` | 3 | `size=1 1 numel=1` \|\| `e1 …` \|\| ` val=-1` | 2 行 |
| `t7_vars_nospace` | 3 | 同上 | 2 行 |
| `t8_cell_imag` | 3 | `size=1 1 numel=1` \|\| `e1 …` \|\| ` val=1 - 2i` | 2 行（内容仍错） |

基线绑定 exe 三元组（不可换成别的 exe 再比）：
```
captured_at = 2026-12-08 06:16:21
exe         = target\debug\tensorlab.exe
sha256      = 3EFAC5A29848FA63A35E6081B3DFFACE765333BD201AD084BB272C64825FC366
bytes       = 180,771,840
mtime       = 2026-12-08 05:35:16
state       = PRE-FIX（补换行仍在 print_report / console_text 的 Output 分支生效）
```
证据文件：`docs\review\2026-12-08-imag-juxt-precheck\before_baseline_tl.tsv`（UTF-8，含 `#meta` 表头）。

---

## 3. 反向影响面：全量扫描结果（不是抽样）

扫描范围：`tests\sickh\**\*.m` + `tests\sicpvt\**\*.m`，规则 = "fprintf 格式串不含 `\n`"（即会产生非换行结尾 chunk 的脚本）。

```
scanned_files = 61
files_with_nonnewline_fprintf = 1
  tests\sickh\k6_cooling.m  <= 'K6 PASS  cooling scan ok: best=%s, peaks=[' ;; '  %.3g' ;; '  ] Pa-proxy, ranks=[' ;; '  %.2f'
```

`k6_cooling.m` 是唯一一个用多块 fprintf 拼一行的既有脚本。它的断言侧：
`tests\run_sicpvt_regression.ps1:59-60` 只要求 **exit=0 且输出中存在匹配 `PASS` 的行**，而 `PASS` 就出现在第一块里 ⇒ **改后仍是 PASS，不会由真通过翻成失败**（改后该行会由 4 行并回 1 行，属"恢复作者本意"，非回归）。

其余断言侧复查：
- `tests\toolbox_compare.mjs`（及 `.bak`）：所有 fprintf 格式串都带 `\n`（`:330/345/347/348/351/355/358/363/364`）⇒ 不受影响。
- `crates\tl-commands\tests\engine_contract.rs:227-236` 用 `lines()` 比 `x = 42` / `1 + 1` / `disp(99)`，全是行导向输出 ⇒ 不受影响；`:366 contains("q=27")`、`:408`、`adversarial.rs`、`sicpvt.rs`、`timeout_stop.rs` 为子串/存在性断言 ⇒ 不受影响。

**结论：现有用例集里没有"靠补换行才通过"的断言；唯一输出形态变化的是 `k6_cooling.m`，且其断言不受影响。**

---

## 3.1 MCP 侧追加判据（app-ide-lead 06:19 报称：同批实为三处）

第三处拼接点：`apps\tl-mcp-server\src\main.rs:166-176` `report_text()`（在 `console_text()` 之上加"末尾无 `\n` 才补一个"守卫）。本文件已只读复核该函数存在且注释写明边界。

MCP 侧验收两条（任一现象出现即判不合格）：
1. **不得粘连**：`fprintf('a=%d',1)` 后接错误时，不得出现 `a=1ERROR:` 这种把错误行焊在输出尾的形态。
2. **不得多空行**：`disp(1)`、无分号 `x = 42` 这类末尾本就有 `\n` 的报告，不得再被补出第二个换行。

---

## 4. 改动约束（两位 owner 共同）

1. **只改 Output 分支，Error 分支留原样**（错误文本本就来自 `record_console_line`，已带 `\n`）。这是建议，两位 owner 可自行判断，不接受不算错。
2. **两处必须同批改**：只改一处 = CLI 与 MCP（`tl-mcp-server\src\main.rs:167`）stdout 分叉。
3. 改后自检三格（不得变）：
   - `fprintf('x\n')` → 单行 `x`
   - `fprintf('%d\n', 1)` → 单行 `1`
   - `disp(1)` / 无分号 `x = 42` → 各 1 行（不带额外空行）
4. 真值来源固定：本表第 1 节；改动后**不要**用自己的实现输出当期望值回填。
5. 我负责构建后跑 37 格并报 `accept x/11 ｜ hard 1/1 ｜ regress 23/23`；**若分母因新增格变化，我会单独说明增量与来源**。

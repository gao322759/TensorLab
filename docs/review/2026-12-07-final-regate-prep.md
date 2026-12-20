# `TL-FINAL-REGATE` 前置材料（文件级 diff 清单 + 证据索引）

- **状态**：**仅材料准备，未提交、未跑全量复跑**。
- **等两件事**：① `TL-FULL-FROZEN-RERUN` 解锁；② 用户裁决「是否要为 shared 其余子目录新增函数对拍」（分母口径）。
- **生成时间**：2026-12-07 11:1x（UTC+8）。**HEAD**：`64ac33b`（`chore(vendor): vendor third_party/runmat @ a26ec81 …`，2026-12-03）。

> 本文件的作用：让门禁一解锁就能「照着清单跑 + 照着索引核对」，不用现场再查一遍「这轮到底改了什么、证据在哪」。
> 所有数字都来自本轮实跑，未跑的一律标「未测」，不估算。

---

## 1. 工作区全貌（实测）

| 项 | 值 | 采集命令 |
|---|---|---|
| 已跟踪文件改动 | **96 个**（`git diff --numstat` 96 行） | `git diff --numstat` |
| 改动规模 | **+4 884 / −2 204**（`git diff --stat` 汇总；含 docs 与第三方 vendor） | `git diff --stat` |
| 未跟踪条目 | **311 条**（目录按条目计） | `git status --porcelain` |
| 未跟踪分布 | `tests/toolbox_cases` 27（28 个 json 里 4 个已跟踪）、`crates/tl-kernel` 12（canary）、`docs/testing` 6、`tools/agents` 6、`toolbox/ml_*` 等约 250 个逐函数目录 | 同上 |
| 原始清单落盘 | `.tmp/utf8fix/git-status-prep.txt`、`.tmp/utf8fix/git-numstat.txt` | — |

---

## 2. 文件级 diff 清单（按域分组；「属谁」是我依据 path/任务归属的判断，**冲突以 Leader 认定为准**）

### 2.1 内核 / vendor（唯一需要 vendor patch 台账的部分）

| 文件 | +/− | 属 |
|---|---|---|
| `third_party/runmat/runmat-vm/src/interpreter/dispatch/indexing.rs` | +303/−21 | numeric（K2 第二面 `Instr::Index`） |
| `third_party/runmat/runmat-runtime/src/call/function_abi.rs` | +17/−0 | numeric（K44 arity） |
| `crates/tl-kernel/src/lib.rs` | +14/−0 | numeric |
| `crates/tl-kernel/tests/classdef_path.rs` | +3/−1 | numeric |
| `crates/tl-types/src/display.rs` | +172/−0 | numeric（`%g` / 显示族） |
| `crates/tl-types/src/lib.rs` `payload.rs` | +2/−0、+8/−0 | numeric（契约） |
| `crates/tl-mex/src/lib.rs`、`crates/tl-mesh/Cargo.toml` | +1/−1 各 | numeric / app |
| 新增 canary（未跟踪）：`crates/tl-kernel/tests/` 12 个 —— `k2_scalar_colon.rs`、`k44_arity.rs`、`k41_anonymous_multioutput.rs`、`k13_isolation_canary.rs`、`k13_toolbox_{control,image,signal}_canary.rs`、`k28_continue_semantics.rs`、`k36_classdef_canary.rs`、`p1_6_interrupt_handle.rs`、`mex_probe.rs`、`cancel_single_statement_loop.rs` | — | 各层各自 |

> **门禁要点**：两个 `third_party` 文件属 vendor 改动，复核时**必须有 `PATCHES.md`（或等价台账）条目**写明「改了什么 / 为什么 / 上游是否已有修复」。这是本清单里唯一可能被反作弊门直接卡住的项。

### 2.2 测试基础设施（度量层，改动本身就属"度量变更"）

| 文件 | +/− | 说明 |
|---|---|---|
| `tests/toolbox_compare.mjs` | **+403/−70** | 含 §6.1 的编码修复（`:496` `"gbk"`→`"utf8"`、`:367` fatal 解码 + 降级告警 + trace）＋他人未提交改动（同一文件混着，**提交时需拆分**） |
| `tools/gates.ps1`（未跟踪） | 新增 `asserts` 只读门禁 | 见 §4 |
| `tools/gates.sh`（未跟踪） | 未同步 `asserts` | Windows 侧先落地，`.sh` 待跟 |
| `tools/run-gates.ps1`、`tools/gates.ps1.orig-nobom`、`tools/vendor_commit.sh` | 未跟踪 | 辅助脚本 |

### 2.3 用例集（度量分母）

| 文件 | +/− | 状态 |
|---|---|---|
| `tests/toolbox_cases/control.json` | +22/−11 | 已跟踪、本轮**未改**；SHA `6D0476CE…F167B7` |
| `tests/toolbox_cases/optimization.json` | +18/−14 | **本轮改过 1 处**（`optimget` `[]` 用例 abnormal→boundary），SHA `E5F98B16…03FB2`，见 `artifact-freeze.md` §6.2 `24′` |
| `tests/toolbox_cases/signal.json` | +14/−9 | 本轮**未改**；含 kaiserord 迁移（追认） |
| `tests/toolbox_cases/stats.json` | +4/−4 | 本轮**未改** |
| 其余 28 个 json（未跟踪） | — | 未进 git，仅靠 §6.2 冻结表定位版本 |

### 2.4 toolbox 实现（L7）

`kaiserord.m` +102/−28、`d2c.m` +121/−7、`d2d.m` +49/−8、`c2d.m` +42/−72、`optimget.m` +55/−4、`fmincon.m` +123/−0、`decimate.m` +19/−36、`freqs.m` +29/−2、`regionprops.m` +28/−0、`tf2zp.m` +18/−1、`mle.m` +15/−3、`zscore.m` +9/−1、`isdt/minreal/ga/particleswarm/patternsearch/simulannealbnd/lsqlin/normfit/ttest/vartest` 少量。

### 2.5 应用三端 / 命令门面

`apps/tl-cli/src/main.rs` +139/−15、`apps/tl-cli/tests/cli.rs` +66/−0、`apps/tl-desktop/**`（含 `ui/index.html` +147/−9、`gui_smoke.mjs` +318/−39）、`apps/tl-mcp-server/**`、`crates/tl-commands/**`（`lib.rs` +209/−1、`engine_contract.rs` +139/−16、`adversarial.rs` +14/−2）、新增 `crates/tl-commands/tests/timeout_stop.rs`。

### 2.6 文档

`docs/README.md` +150/−33、`docs/cli.md` +54/−2、`docs/decisions.md` +96/−0、`docs/gaps.md` +63/−8、`docs/testing.md` +55/−27、`docs/testing/toolbox-report.md` +34/−1 362（**runner 每轮自动覆盖，不是人工改动**）、`docs/roadmap.md`、`docs/kernel-notes.md`、`docs/parity-checklist.md` 等；未跟踪文档 9 份（`docs/facts.md`、`docs/testing/artifact-freeze.md`、`docs/testing/matlab-output-encoding.md`、`docs/testing/parity-triage.md`、`docs/review/`（本轮全部报告）、`docs/toolboxes/numerics.md`、`docs/ui/ui-app-framework-feasibility.md` 等）。

---

## 3. 复跑证据索引（每项：命令 → 产物 → 结论 → 可复现性）

| # | 事项 | 命令 / 脚本 | 产物 | 结论 | 可复现 |
|---|---|---|---|---|---|
| 1 | runner 编码修复 A/B | `node tests/toolbox_compare.mjs`（A 轮，单实例） | `target/toolbox-tests/run-trace-20261207-064135.jsonl`（A）与 `…-055825.jsonl`（基线）；`.tmp/utf8fix/{results-before-signal.json,results-A.json,diff-A-vs-baseline.json}` | 汇总 89/0/0/0/33/0/15 两轮**相同**；`results.json` U+FFFD **26→0**、`?` 两轮 0；归档日志 24→0；逐条 diff 137 vs 137，`verdict 差 0`、`field 差 17`（**全为 `ml.error` 文本**）；trace 中 `decode-not-fatal=0` | 是（需单实例） |
| 2 | 用例集漂移 | `node .tmp/utf8fix/cases_diff.mjs …` | `docs/review/2026-12-07-case-set-drift.md`（10 870 B） | 32 文件 / 458 函数 / **3 223 例**（1 379/927/917）；与 01:23 版比：输入一致 408、输入已变 **22**、批内消失 **8**（408+22+8=438 闭合）、不在批内 2 793 | 是 |
| 3 | 74 条按当前用例集重取 | `node .tmp/k2probe/refetch/build_refetch_current.mjs …` + `run_refetch.mjs` | `docs/review/2026-12-07-k44-refetch-current.md`；`.tmp/k2probe/refetch/cur.*`（stdout 7 730 B） | `cases_seen=74`、**`iderr_rows=51`**、`cases_without_error=23`、fatal OK、U+FFFD=0；对照旧版：**51 完全一致 / 0 仅 message 变 / 0 identifier 变 / 23 不再报错** | 是（旧脚本 `refetch_k44` 复跑得 74 行，见 `k44c.*`） |
| 4 | `optimget` 真值 | `.tmp/k2probe/refetch/probe_optimget*.m` + `run_refetch.mjs` | `docs/review/2026-12-07-optimget-7cases-matlab.md`；`probe_optimget_extra/order/emptyval.txt` | 7 条中仅 `abnormal-6` 报 `InvalidPropName`；补测：空 struct → `nonExistentField`、`[]` → default、`[]`+非法名 → 仍返回 default、字段值为 `[]` → 回落 default、2 参数无 default → 返回 `[]` | 是 |
| 5 | 458 函数归属 | `build_which_all.mjs` + `run_refetch.mjs` + `parse_which_all.mjs` | `docs/review/2026-12-07-458fn-which-all.md`；`.tmp/k2probe/refetch/which_all.tsv`（458 行） | 282 `toolbox\matlab` / 106 其他产品 / 14 `controllib` / 2 `optimlib` / 52 built-in / 1 `btri`（MATLAB 无此函数）= 458 | 是（17.0 s） |
| 6 | 用例集已批准变更 | `node tests/toolbox_compare.mjs --only-fn optimget` / `--only-fn kaiserord` | `docs/review/2026-12-07-case-set-approved-edits.md`；`artifact-freeze.md` §6.2 `24′`、§6.4；`.tmp/utf8fix/after-{optimget,kaiserord}.results.json` | `optimget` **6P+1W → 7P+0W**；`kaiserord` **8P/0W**（前后一致，本任务未改该文件） | 是（单实例） |
| 7 | runner 非并发安全 | `--only-fn normfit,ss2zp,tf2zp` 两次 | `artifact-freeze.md` §6.3 | 并发轮 **3P/15F/3W** vs 串行 **13P/4F/4W**，差 **12 条** | 是 |
| 8 | `asserts` 只读门禁 | `powershell -File tools/gates.ps1 -Stage asserts -Exe target/debug/tensorlab.exe` | `.tmp/utf8fix/gates-asserts-test.md`（测试运行） | 二进制 `SHA-256 CFC6235D…06A2`、`2026-12-06 22:38:19 UTC`；`real(v)`/`imag(v)` 在 **111、191** 行；探针 `fprintf('%d',1+2i)` 退出码 1、报 `expected numeric argument, got Complex(1.0, 2.0)` ⇒ **FAIL「断言恢复过早」**（这正是当前应有判定） | 是 |

**未取证 / 未定性（必须在 REGATE 报告里如实留着）**

- **`freqs-abnormal-6`：已取证 · 待批准改分类**（2026-12-07 11:27）。`freqs(b,[1 0 0],w)` 在 MATLAB **正常返回** 8 个复数、TL 同样正常返回且数值一致 ⇒ 判**用例设计缺陷**（`a=[1 0 0]` 在 `w>0` 时碰不到零点，是合法分母），**不是 mlErr 抽取漏**；`freqs-abnormal-7`（`w=-1`）双方都报错，**有效 abnormal、保留**。Leader 已定：`abnormal-6` **移入 normal/boundary，列入用户待批清单**；**本轮不许动文件**（我未动）。证据：`docs/review/2026-12-07-freqs-abnormal-forensics.md`。
- `kalman-normal-3` **未定性**（输入与旧版逐字相同、旧脚本两次报 `Control:ltiobject:subsref5`、隔离/顺序复跑均 `IDOK L=2x1`），**不进任何计数**。

---

## 3.5 exe 身份账（引用任何跑分前先看这一节）

**这颗 `E274FD2D…4C12` 是「超集 exe」，不是「某个单一修复」的产物**：

| 项 | 值 |
|---|---|
| 运行路径 | `target\debug\tensorlab.exe`（**非固化，会被重建/clean 掉**） |
| **固化副本（已存在）** | **`target\artifacts\tensorlab-k44-e274fd2d-20261207-112909.exe`** |
| SHA-256 | `E274FD2D280F46E29DA3DE479EA747945B21A3DD56C3CC4B919DB8391EF54C12` |
| 字节 | **181,098,496 B**（该尺寸在 `target\artifacts\` 中**唯一**；但"尺寸唯一"只是本颗的特例，不可当通用判别法） |
| mtime（本机 +08:00） | **`2026-12-07 11:29:09`**（UTC 写法见 `docs/testing/exe-ledger.md`，本文件起统一用本机时间，不再混用两种时区） |
| 已知包含 | **P8（K2）**、**P9（K44）** |
| **未验证是否包含** | **P7（runtime `run.rs`）**、**L8（app-ide）** |
| 未验证是否包含 | `TL-FIX-PRINTF-G`（`%g` 尾点 / `%d` 复数）—— 实测该 exe 上 `fprintf('%d',1+2i)` **仍报错**，至少这一项**未生效** |

**同一轮内还有第二颗（2026-12-07 12:42:36 出现，Leader 12:53 通告 + platform 12:5x 独立 `Get-FileHash` 复核）**：

| 项 | 值 |
|---|---|
| 运行路径 | `target\debug\tensorlab.exe`（现已被这颗覆盖，**仍非固化**） |
| **固化副本（已存在）** | **`target\artifacts\tensorlab-l8-0e5302f8-20261207-124236-superset-p7-unverified.exe`**（**app-ide 自己固化**，命名带 `superset-p7-unverified`——"谁的构建谁固化"，platform 没有代劳） |
| SHA-256 | `0E5302F842DCEA7C4FFFD98C01DCDA2322CA33C9B9D4C40E5068C37DC5BD8C20` |
| 字节 | 180,815,360 B |
| mtime（本机 +08:00） | `2026-12-07 12:42:36` |
| 产出方 / 产出命令 | **app-ide** / `cargo test -p tl-cli` 产物（Leader 12:53 判定） |
| 已知包含 | **L8**、**P7（但"未验证"）** |
| 未验证 | `TL-FIX-PRINTF-G` —— 本轮**未在该颗上跑过** `fprintf('%d',1+2i)` 探针，**状态未知**（不要拿 11:29 那颗的结论套过来） |

> **新增硬规矩（Leader 2026-12-07 12:53 定，已写进 `docs/testing/artifact-freeze.md` §7）**：
> **同一轮内出现多颗 exe 时，每颗都必须有「产出方 + 产出命令 + 树状态（含哪些未验证补丁）」三元组，缺一即不可作为任何证据的承载物。**
> 光靠 SHA 只能证明"是同一颗"，证明不了"是什么树"——**这颗账本在 `docs/testing/exe-ledger.md`，只追加不覆盖**。
> 门禁侧已强制：`-Stage asserts -Exe <path>` 会查台账，**查不到该 SHA 或树状态未登记 ⇒ INCONCLUSIVE（rc=3）**，不静默放行。

> **引用规矩（Leader 2026-12-07 11:54 定）**：任何引用这颗 exe 的结论**必须带一句**
> 「该结果为多阶段改动（P8+P9，且 P7/L8 未验证）的**超集** exe 产出，**不得**读成『K44 单独修复后的结果』」。
> **固化状态（2026-12-07 12:02 Leader 实核 + 12:05 platform 独立 `Get-FileHash` 复核）**：**已固化** —— 路径/SHA/字节/mtime 见上表；
> `181,098,496` 这个尺寸在 `target\artifacts\` 中**唯一**，故**本颗**无同尺寸异 SHA 歧义（注意：目录里另有 `598a62a1` 与 `k2done-cfc6235d` **同为 181,056,000 B 而 SHA 不同**，所以"尺寸唯一"只是本颗的特例，不能当通用判别法，见下）。
> **通则（仍然成立，不要因这一颗补上就放松）**：**跑门禁/出结论前，用的必须是 `target\artifacts\` 下的固化副本，而不是 `target\debug\` 下的活体**；
> 活体会被重建或 `cargo clean` 删掉，依赖它之前一律先要构建方固化并记录 SHA。

**更早产物也要绑 exe（历史跑分）**：本文件 §3 里 `optimget` / `kaiserord` 的 before/after 计数（10:55–11:01 执行）
绑定的二进制是 **`CFC6235D…06A2`（mtime 本机 `2026-12-07 06:38:19`，即 UTC `2026-12-06 22:38:19`）**，不是上面两颗；三者不可混引。

**本地实核（platform 2026-12-07 12:05 与 12:5x 两次 `Get-FileHash` 扫目录，不转述他人结论）**：

| 文件 | 字节 | SHA-256（前 8 / 后 6） |
|---|---:|---|
| `tensorlab-ac7ff940-20261207-003901.exe` | 180,988,416 | `AC7FF940…1AEB97` |
| `tensorlab-k2after-4d49d626-20261207-033936.exe` | 180,836,352 | `4D49D626…B50600` |
| `tensorlab-598a62a1-20261207-034740.exe` | 181,056,000 | `598A62A1…921B0E` |
| `tensorlab-k2done-cfc6235d-20261207-063819.exe` | 181,056,000 | `CFC6235D…FA06A2` |
| `tensorlab-l8-0e5302f8-20261207-124236-superset-p7-unverified.exe` | 180,815,360 | `0E5302F8…BD8C20` |
| `tensorlab-k44-e274fd2d-20261207-112909.exe` | **181,098,496** | **`E274FD2D…EF54C12`** |

- ✅ **k44 固化副本实核通过（12:05）**：SHA 与当时 `target\debug` 活体**逐字符一致**（`E274FD2D280F46E29DA3DE479EA747945B21A3DD56C3CC4B919DB8391EF54C12`），字节 181,098,496，mtime 本机 `2026-12-07 11:29:09`。
  > ⚠ 12:5x 复扫时 `target\debug\tensorlab.exe` **已变成 `0E5302F8…BD8C20`**（12:42:36 的 `cargo test` 产物）—— 活体已被覆盖，**这正是"必须依赖 `target\artifacts\` 固化副本"的活证据**。
- ⚠ **一处需要说准的地方（避免把"尺寸唯一"当通用证明）**：`181,098,496` 这个尺寸在目录里**唯一**，所以本颗无同尺寸歧义；
  但目录本身**已有一对同尺寸异 SHA**——`598a62a1` 与 `k2done-cfc6235d` **都是 181,056,000 B**，差别只在 SHA。
  ⇒ **判别 exe 一律用 SHA-256，绝不能用"字节数"或文件名里的短 SHA 当身份**（已升格为硬规矩：`docs/testing/artifact-freeze.md` §7.1）。

---

## 4. `asserts` 门禁（本轮新增，只读）

**判据（Leader 2026-12-07 11:04 定，按行为判、不按任务状态判）**：`crates/tl-kernel/tests/k2_scalar_colon.rs` 仍存在 `real(v)`+`imag(v)` **绕开形态**，且当前二进制上 `fprintf('%d',1+2i)` **仍报错** ⇒ **FAIL「断言恢复过早」**。

- `-Exe` **必传**；未传或路径不存在 ⇒ **FAIL「未指定二进制，检查未执行」**，**不回落到默认 exe**（默认 exe 可能处于修复前/后不同状态，回落等于让门禁说谎），退出码 2。
- 判定表回显二进制 **SHA-256 + 字节 + mtime**，让「这次门禁验的是哪颗二进制」可追溯。
- **交叉验证声明（门禁输出里也有）**：判定只观测**该 exe 的实际行为**，与「该 exe 是否包含 `TL-FIX-PRINTF-G` 修复」**未做交叉验证**；同时**未知是否包含 P7（runtime `run.rs`）与 L8（app-ide）改动** —— 当前构建是多阶段超集，**不能**读成"某个单一修复（如 K44）单独生效的结果"；**旧 exe 的绿不能当新代码的绿**。
  > 实例：2026-12-07 11:29 numeric 重建了 `target\debug\tensorlab.exe`（SHA 由 `CFC6235D…06A2` → `E274FD2D…4C12`），门禁自动跟着报新 SHA —— 若门禁不带 SHA，这个变化就会被无声吞掉。
- 出现 `real(v)`/`imag(v)` 的**行号**一并落盘（当前 **111、191**）。
- **反向通过条件**：绕开形态仍在但二进制已能 `%d` 打实部 ⇒ PASS（此时断言可以恢复，恢复动作本身不属本门禁）。
- 实现注意（已踩过并修）：`Get-Content` 必须 `-Encoding UTF8`，否则 PS 5.1 按 936 读会把中文续字节当双字节前导、**吞掉换行**，行号报错（实测把 111 行报成 88 行）。
- `tools/gates.sh` **未同步**该 stage（Windows 侧先落地）。

### 4.1 工具侧两处修复（2026-12-07 12:20–12:25，**跑 asserts 时踩出来的真缺陷**）

用固化副本 `target\artifacts\tensorlab-k44-e274fd2d-20261207-112909.exe` 跑 `-Stage asserts` 时，preflight 报了：

```
| git HEAD | （git 不可用，取自 .git/HEAD：ref: refs/heads/main） |
| 未提交改动数 | n/a |
| cargo | 未找到 |
| rustc | 未找到 |
```

**这不是环境噪声，是会让 REGATE 假绿的缺陷**：`fmt / check / layers / test` 四个 cargo 类 stage 在 cargo 缺失时判 **SKIP**，
而 `SKIP ≠ 通过` 只写在脚注里，**汇总表只显示"没有 FAIL"** —— 这正是最容易被读成"全绿"的形态。

| 修复 | 内容 | 证据 |
|---|---|---|
| ① 工具兜底探测 | 启动时若 `git/cargo/rustc` 不在 PATH，按候选路径（`D:\Program Files\Git\cmd\git.exe`、`%USERPROFILE%\.cargo\bin\cargo.exe|rustc.exe`）探测并前置到 `$env:PATH`；**补救结果写进 preflight 新增的「环境补救」行** | 修复后同一命令：`git HEAD 64ac33b`、`未提交改动数 396`、`cargo 1.99.0 (5f94df478 2026-08-27)`、`rustc 1.99.0 (b940084d7 2026-09-28)`、`环境补救 git => D:\Program Files\Git\cmd\git.exe；cargo => C:\Users\admin\.cargo\bin\cargo.exe` |
| ② raw 写入去 BOM | `Out-File -Encoding utf8`（PS 5.1 **必带 `EF BB BF`**）→ `[IO.File]::WriteAllText/AppendAllText + UTF8Encoding($false)` | 旧：首 6 字节 `EF BB BF 23 20 50`（`﻿# P`）⇒ 下游 `^# P0-A` / `^CASE ` 首行锚定会漏一条；新：首 6 字节 `23 20 50 30 2D 41`（`# P0-A`） |

- **这就是 `matlab-output-encoding.md` §4.5 反向提醒的自家实例**：我们自己的门禁脚本一直在写 BOM。
  已有的旧 raw（`docs/review/P0A-gates-raw.md` 等）**头部仍带 BOM**，解析时必须先剥。
- **副作用（必须知道）**：PATH 补好后 `-Stage all` 会**真的跑 cargo**。本轮 **`target` 被 numeric 占用，仍然不许跑 cargo 类 stage**；
  所以本轮只跑过 `asserts`（只读：读文件 + 跑一个 `fprintf` 探针），未触发任何 cargo 命令。
- 本轮 asserts 实跑结果（固化副本）：**FAIL rc=1「断言恢复过早」**，回显 `SHA E274FD2D…4C12` / `181098496 B` / mtime `2026-12-07 03:29:09 UTC` / `real(v)`&`imag(v)` 行号 **111, 191** / 探针 rc=1 `fprintf: expected numeric argument, got Complex(1.0, 2.0)`。
  原文：`docs/review/2026-12-07-regate-asserts-verify.md`（无 BOM 版）；修复前那一跑留在 `docs/review/2026-12-07-asserts-gate-frozen-exe.md`（带 BOM，作为缺陷证据）。
- **口径提醒**：preflight 现报「未提交改动数 **396**（HEAD `64ac33b`）」，与本文件 §1/§2 早前记的「96 已跟踪改动 + 311 未跟踪」
  **不是同一口径、也不是同一时点**（前者是 `git status --porcelain` 行数，后者是按 `git diff --numstat` 与未跟踪清单分列统计），**两者不可互相校验，也不可混引**。

---

## 5. 门禁待跑清单（解锁后按此顺序，**单实例串行**）

| 顺序 | stage | 前置 | 备注 |
|---:|---|---|---|
| 0 | 冻结校验（跑前） | — | 32 个 json 逐个 SHA-256 与 `artifact-freeze.md` §6.2 对表（**注意 `optimization.json` 已变，基准取 `24′` 行**）；`kaiserord.m` 建议一并纳入（它回退会让 8P/0W 掉回去） |
| 1 | `preflight` | — | 自动执行；HEAD + 未提交数绑定 |
| 2 | `fmt` | cargo | `cargo fmt --all -- --check` |
| 3 | `check` | cargo | `cargo check --workspace` |
| 4 | `layers` | cargo | 期望「13 manifests, 54 dependency edges checked」+「layering invariants hold」；边数≠54 说明依赖变了，需与 `docs/facts.md` 对账 |
| 5 | `test` | cargo；必要时 `-Jobs 1` 避链接 OOM | 新增 12 个 canary 在这里跑 |
| 6 | `compare` | **runner 单实例**、MATLAB R2026a | `--no-matlab` 与真 MATLAB 两档都要，别混口径 |
| 7 | `gui` | node≥18 + Chrome/Edge + 版本单源 | 缺件走 SKIP（≠通过） |
| 8 | `asserts` | `-Exe <冻结 exe>` | 见 §4；**不传 -Exe 就是 FAIL**。当前唯一已固化的候选是 `target\artifacts\tensorlab-k44-e274fd2d-20261207-112909.exe`（`E274FD2D…4C12`）；**不要传 `target\debug\tensorlab.exe`**（活体会被重建/clean） |
| 9 | 冻结校验（跑后） | — | 与跑前逐字节比对；不一致即**作废该轮** |

---

## 6. 范围与口径（1–3 待裁；4 已定稿但引用须带限定；REGATE 报告开头必须先声明，不要先跑后裁）

1. **shared 分母**：已实测 458 个用例函数里只有 `controllib` 14 + `optimlib` 2 落在 `toolbox\shared`，**已在分母内**；`shared` 其余子目录（`sigbldr`/`coder`…）**没有作为被调用函数进用例集** ⇒ 争议实质是「**要不要新增函数**」，不是「补漏算」。
2. **`kaiserord` 第 8 条**（`kaiserord([0 0.4 0.5 0.9],a,dev,2)`）：Leader 已裁**保留**，要求在 `artifact-freeze.md` 单独标注「toolbox 早前加入、不在用户批准 7 条清单内、platform 实跑验证为有效 abnormal」，并作为附录项上报用户。
3. **`6a=30` 的构成**里 `sortrowsc 5` 性质是「**未文档化的 built-in**」（`which -all` = `built-in (toolbox\matlab\datafun\sortrowsc)` + 12 个类方法），不做实现对齐；`stft 7`、`allmargin 5` 仍属 V2.0。
4. **（已定稿，不必再裁，但引用必须带限定）「21 条」不是 K44 的分母**：Leader 2026-12-07 12:04 定稿、numeric 逐条重判 ⇒
   **21 = 16 条值域/类型/尺寸校验缺口（`mustBeNonnegative`、`InputSizeMismatch`、`expectedNonempty`、`InvalidPropName`、`kalman2`、`convnc:UnsupportedDataType`、`BadFlagReduction`、`WrongNumberArgs` 等）+ 4 条 particleswarm 两侧本来都报错 + 1 条当前 json 已无该 id（`optimget-abnormal-6` 已位移为 `abnormal-7`）**。
   ⇒ 一律读作「**21 条非 arity 输入校验缺口**」，**另立清单**，**不得**作 K44 验收分母、**不得**与 `6a=30` 相加成"总缺口"；
   ⇒ **K44 验收口径 = 双探针 + 7 test canary**。详见 `docs/review/2026-12-07-k44-refetch-current.md` §5.1。

---

## 7. 一句话给 Leader

材料齐了：**96 个已跟踪改动 + 311 条未跟踪 + 8 项证据索引 + 9 步门禁顺序 + 3 条待裁**。
真跑只差两件事：`TL-FULL-FROZEN-RERUN` 解锁、用户对 shared 分母的那句裁决。

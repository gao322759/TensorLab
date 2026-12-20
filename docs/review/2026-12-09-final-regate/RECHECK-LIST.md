# FINAL-REGATE 必重验清单（FORMAT 改动波及面）

- 产出人：platform-eng-lead（**非当事人**：`format` / `console` / `display` 实现均非我所写）
- 触发：team-leader 2026-12-09 03:43 指令 —— `TL-L5-FORMAT-COMPACT-LOOSE` 是**修复单**，改的是**输出渲染主路径**；"只重跑 42 格"= 用局部验收给全局背书（假绿）。
- 修订：2026-12-09 03:47 按 Leader 03:46 意见改三处 —— ①「通行判定」升格为**纳入规则**并置于头部；②`TL-L5-FPRINTF-NEWLINE` 由「可能（中）」降为「**可能（未知）**」（**注释不能当行为证据**）；③补「重验能力边界」与「逐条执行方式」。
- 本文件性质：**纯清单 + 判断 + 依据**。**未跑任何命令、未取任何 target 指纹**。所有判定均为**判断级**（D6），不进"已判红/已判绿"任何计数。

**本版新增目录（2026-12-09 03:50–04:12，涨量一览）**

| 新增节 | 一句话 | 性质 |
|---|---|---|
| **§0.5 基座前置自检** | 可执行断言脚本 `precheck_base.ps1` + 四条 PASS/FAIL + 实跑留痕 + 源码锚 | **硬前置** |
| **§3.0 基座定性规则** | 不锁 sha，基座 = FORMAT 收尾实采三元组；六条口径（窗口内只 `mtime`+`bytes`、正式门禁取 artifacts 冻结副本、42 格不重跑…） | **终局口径** |
| **§3d 03:23:32 那次 cargo test** | 发起者（`run_tests_fmt3.ps1` run #1）+ 结果为**证据空洞** | 取证记录 |
| **§3e `TL-P0-ELFUN-3`** | 基座不合格 ⇒ 必重验（清单 7 → **8 单**）；digest 标「口径未统一·待闭合」 | 结单增补 |
| **§0.5b 对拍跑后自检**（04:41 新增） | `check_case_count.ps1` 升为**强制前置**（与 §0.5 成「跑前 + 跑后」一对）；FAIL ⇒ 该次对拍整体作废；5 例自测留痕 | **硬前置** |
| **§5.0 第 0 号前置（判据已更正）** | 判据改为「冻结副本 sha == `verify_fmt3_build.txt` 记录的 `EXE_SHA256`」；debug 只作旁证；实测 **PASS** | **里程碑** |
| **§5.1 FORMAT 与并发（改写）** | FINAL-REGATE 拆**段 A / 段 B**（③ 未定 ⇒ 文本形态敏感判据全归段 B）；FORMAT 固定写法；runtime 四跑口径 = 未验证 | **调度口径** |

---

## §0 纳入规则（**头部规则；新增单可自判，不靠逐单点名**）

凡已结单满足**任一**条件，**一律**进必重验清单：

1. 判据里出现「stdout **逐字节**相同/不同」「两档输出**完全一致**」；
2. 判据里出现「**空行**」「**行数**」「`ans =` 形态」「块式输出」；
3. 判据的**输入**是 `console_text()` / `print_report()` / capture 文本；
4. 判据依赖「**裸 `format` 调用后行为不变**」。

**三条依据（写死，不因单而异）**：

- `runmat-value\src\display.rs:40-51` —— `DisplaySpacing`：`format loose`（MATLAB 默认）= 每个自动显示值**前后各一空行**；`format compact` = 无空行。
- `runmat-runtime\src\builtins\io\format.rs:85-87` —— 裸 `format` **同时重置**精度与间距（`format compact; format; 2` 恢复 loose 空行）；`:105-112` 显示 `compact`/`loose` 两分支现已**实际生效**。
- `runmat-runtime\src\console.rs:179` `record_value_output` + `:197-200` —— **compact 去掉 `name =` 与值之间的空行**，正是自动显示块形态的判点。

> 采用规则而非枚举的理由：逐单点名永远有漏；按**判据类型**自判不会漏。

---

## §0.5 基座前置自检（**硬前置：跑任何对拍/门禁前先过这一段**）

> 来源：Leader 2026-12-09 04:00 硬要求（由 toolbox-lead 对 `mount_toolbox()` 的源码取证触发）。源码行号与候选顺序我**独立复核**过，见本节末「我复核到的实现事实」。

**脚本（可执行件，不是文档承诺）**：`docs\review\2026-12-09-final-regate\precheck_base.ps1`（3,821 B，ASCII only，PS 5.1 可跑）

```
powershell -NoProfile -ExecutionPolicy Bypass -File docs\review\2026-12-09-final-regate\precheck_base.ps1 -Repo <仓库根> -Exe <被测 exe 绝对路径>
```

输出**逐项** `PRECHECK <item>=<PASS|FAIL> | observed=<…> | expected=<…>`，末行 `PRECHECK_VERDICT=`；**exit 0 = 全 PASS，exit 1 = 有 FAIL**（可直接当门禁返回值用）。

| # | 断言 | 为什么（源码锚） | 违规后果 |
|---|---|---|---|
| 1 | `TL_TOOLBOX_DIR` **未设置**（仅 unset/空 为 PASS；已设则打印其值并 FAIL） | `toolbox_dir()` 的**第一优先级**就是它（`crates\tl-kernel\src\lib.rs:478-483`） | 同一 exe 被指向任意 toolbox，门禁结论与仓库树脱钩 |
| 2 | `cwd` = **仓库根** | `cwd\toolbox` 是候选链**最后一档**（`lib.rs:504-506`） | cwd 落在 `dist\…` / `frozen\v0.2.0\` 且 exe 侧候选全落空时，addpath 的是旧副本 |
| 3 | 被测 exe 在 `target\artifacts\` 或 `target\debug\` 下，**且路径不含 `\dist\` / `\frozen\`** | exe 侧候选 = 从 exe 目录**向上 6 级**逐级试 `<d>\toolbox` 与 `<d>\resources\toolbox`（`lib.rs:486-495`） | 直接跑 `dist\…\tensorlab.exe` ⇒ 首个命中即同级 `toolbox\` 旧副本 |
| 4 | **无 `cargo`/`rustc`/`link` 存活**（构建窗口已关） | §3.0 第 1 条 | 窗口内取指纹或跑对拍 = 证据不可复现 |

**实测上溯（2026-12-09 04:06，按候选序逐级 `Test-Path` 实采）**：

| exe | L0 | L1 | L2 | 首个命中 |
|---|---|---|---|---|
| `dist\tensorlab-0.3.0-windows-x64\tensorlab.exe` | **toolbox=True** | False | True（仓库根） | **L0 = 同级 `toolbox\`**（107 个 `.m`） |
| `target\debug\tensorlab.exe` | False | False | **True（仓库根）** | **L2 = 仓库 `toolbox\`**（529 个 `.m`） |
| `frozen\v0.2.0\tensorlab.exe` | — | — | — | **形态不存在**（实测 `frozen\` 下 `.exe` 共 **0** 个）：frozen 是源码副本、无自启动路径 ⇒ **没有可试的对象**，不得记作「无 hit」 |

⇒ **决定命中与否的首要变量是 exe 所在目录**；`cwd` 是第 4 档**最后兜底**，只在前三档全落空时才生效。故「**exe 落在 `dist\…` / `frozen\…` 下 ⇒ 上溯首命中同级副本**」是 **1 号杀手**，单独占一行。

**实跑留痕（2026-12-09 04:02，窗口未关 ⇒ 第 4 条如实判 FAIL）**

```
PRECHECK TL_TOOLBOX_DIR_UNSET=PASS | observed=<unset> | expected=<unset>
PRECHECK CWD_IS_REPO_ROOT=PASS | observed=F:\软件开发\TensorLab | expected=F:\软件开发\TensorLab
PRECHECK EXE_UNDER_TARGET=PASS | observed=F:\软件开发\TensorLab\target\debug\tensorlab.exe | expected=F:\软件开发\TensorLab\target\{artifacts|debug}\*.exe
PRECHECK NO_BUILD_PROCESS=FAIL | observed=cargo:10536,rustc:10092 | expected=<none>
PRECHECK_VERDICT=FAIL
SCRIPT_EXIT=1
```

⇒ 它**不是装饰**：在当前的**真实状态**下就是 FAIL。这条既是它可用的证明，也说明「文档写'应为空'」与「可执行断言」确实不是一回事。

**我复核到的实现事实（`crates\tl-kernel\src\lib.rs` 只读复核，非当事人）**

- `mount_toolbox()` `:84-110`：只取 `toolbox_dir()` 的**单一目录** → `collect_toolbox_dirs()` → 每个子目录一条 `addpath('…')`；找不到目录仅 `eprintln!` 警告，**不阻断**引擎。
- `toolbox_dir()` `:477-512`，`find(|p| p.is_dir())` ⇒ **首个存在者胜**，顺序为：
  1. `TL_TOOLBOX_DIR`（须 `is_dir()`）`:478-483`
  2. exe 所在目录**向上 6 级**，每级试 `<d>\toolbox`、`<d>\resources\toolbox` `:486-495`
  3. `env!("CARGO_MANIFEST_DIR")\..\..\toolbox` —— **编译期烧进二进制的仓库绝对路径** `:498-503`
  4. `cwd\toolbox` `:504-506`
- `collect_toolbox_dirs()` `:515-540`：递归枚举、**根目录在前**、子目录按名排序、跳过 `.` 开头目录。

**为什么当前门禁是安全的（且只是"当前恰好"）**：门禁固定「artifacts/debug 下的 exe + 仓库根 cwd」，`TL_TOOLBOX_DIR` 未设 ⇒ 第 2 档在 `target\debug` 上溯 2 级即命中仓库 `toolbox\`，永远跑不到第 4 档。**但这是状态安全、不是结构安全**：换 cwd、换 exe 路径、或导出该变量，任一发生即「同一颗 exe 不同实现」。故升为**门禁前置**。

**增量事实（我实测，2026-12-09 04:00）**：`dist\tensorlab-0.2.1-windows-x64\toolbox`（mtime 10-18 12:49:48）、`dist\tensorlab-0.3.0-windows-x64\toolbox`（11-12 19:56:53）、`frozen\v0.2.0\toolbox`（10-17 13:55:48）—— **三份副本都在盘**，风险不是假设。

### §0.5b 对拍**跑后**自检（Leader 2026-12-09 04:41 令：升为**强制前置**，与 §0.5 并列成「跑前 + 跑后」一对）

**脚本**：`docs\review\2026-12-09-final-regate\check_case_count.ps1` — **6,161 B** / `4407F1F03E55EC9B774D46FAF6CDCBA170580050F726471659A366E49C4855E9`

```
powershell -NoProfile -ExecutionPolicy Bypass -File docs\review\2026-12-09-final-regate\check_case_count.ps1 `
    -Log <toolbox_compare 的 stdout 捕获文件> -ExpectedPassed <预期通过数> -ExpectedCases <预期用例数>
```

**硬约束（Leader 04:41 裁）**：每次 `toolbox_compare` 跑完**必须立刻**跑它；**FAIL ⇒ 该次对拍结果整体作废**，不许"只当参考"。**不改 `tests\toolbox_compare.mjs`（尺子，改须用户批）** —— 缺口由这个外部检查件兜住。

**它挡的是什么**（完整机制见 `docs\kernel-notes.md` 坑 65）：`toolbox_compare` 的汇总行在「跑了 0 例」与「跑全且全过」两种情形下**都是 `0 failed`、退出码都是 0**。真静默通道是 `--only-fn`（无白名单 ⇒ 函数名写错 ⇒ `caseList` 空 ⇒ 早退 ⇒ **不打印 `batch` 行** ⇒ 全 0 ⇒ `exit 0`）。`--category` 写错名**不会**静默（`:163-167` 有白名单守卫 ⇒ `abort` ⇒ exit 1）；`:162` 那句注释已与实现相反。

**检查项**：`SUMMARY_PRESENT` / `SUMMARY_NONZERO`（八桶求和 > 0）/ `PASSED_POSITIVE` / `DECLARED_CASES`（`> <label> (<N> cases)` 的 N > 0）/ `BATCH_TOTAL_EQ_DECL`（各 chunk 之和 == N）/ **`PASSED_LE_DECLARED`**（`passed <= N`，唯一不需调用方输入的内部自洽检查）/ `EXPECTED_PASSED` / `EXPECTED_CASES`。任一 FAIL ⇒ **exit 1**。

**故意不做（同属严谨，不是漏项）**：
- 不强制 `passed == N`：`matlab:false` 的用例计 `skipped`，图形用例在无 MATLAB 图形栈的机器上整批跳过 ⇒ 合法运行也可能 `passed < N`，强制相等会**造假红**。要精确比必须显式传预期。
- 不把「没有 `batch` 行」一律判 FAIL：`--no-matlab` 形态本来就没有 `(N cases)` / `batch` 行（`--no-matlab` 时该检查项报 `SKIPPED`）。

**自测（5 例实跑，2 正 3 反）**：`check_case_count_selftest.txt` — **5,164 B** / `BBF1332977E12DB543EDF5DA74E184F4321386F5FE3BA5BF97D114B17A0BCF0B`

| 例 | 输入 | 期望 | 实测 |
|---|---|---|---|
| CASE1 | 真件 `TL_ELFUN3_FINAL_FULL.out.txt`（200 例） | PASS | **PASS / exit 0** |
| CASE2 | 真件 `TL_ELFUN3_BASELINE.out.txt`（198 例） | PASS | **PASS / exit 0** |
| CASE3 | 空跑形态（0 cases / 0 passed / 无 batch 行） | FAIL | **6 项 FAIL / exit 1** |
| CASE4 | 声明 198 而 passed 200（给预期） | FAIL | **2 项 FAIL / exit 1** |
| CASE5 | 同上反例，**不给预期** | FAIL | **1 项 FAIL**（靠 `PASSED_LE_DECLARED`）/ exit 1 |

**粒度限制（引用时必须带）**：`> <label> (N cases)` 与 `batch i/M (k cases)` 数的是 **MATLAB 侧用例数（`mlCases`）**，不是总用例数 ⇒ 写「**MATLAB 侧实跑 N 例**」，不写「总用例 N 条」。

**正例（可复现，非我自采 · toolbox-lead 提供并被其纪律验证）**：三流分离采集 —— `spawnSync(encoding:null)` 把 stdout / stderr / exit code 各自落成独立文件，**全程不 `2>&1`**。正因为分离，才抓到「**stdout 0 B 但 stderr 75 B、EXIT=1**」这个三合一事实；合并采集会把它误读成「静默死」。命令：`node docs\review\2026-12-09-p0-elfun-6-cert\probes\split_streams.cjs`；产物 `probes\SPLIT_STREAMS.txt`（1,054 B / `72CAB95B…1647`）等四件。⇒ 本条纪律的实质：**结论必须能被第三方用同样命令复现，不靠当事人叙述**。

---

## §1 改动面（现盘事实，近 3 小时被改的 `.rs`）

| 文件 | bytes | mtime | 在渲染链上的位置（grep 锚点） |
|---|---:|---|---|
| `third_party\runmat\runmat-value\src\display.rs` | 18,044 | 01:34:51 | `:40-51` `DisplaySpacing`；`:59` `set_display_spacing`；`:68` `format_number`；`:147` `fmt_compact` |
| `third_party\runmat\runmat-value\src\lib.rs` | 994 | 01:34:53 | 导出面（随 `display.rs` 新类型走） |
| `third_party\runmat\runmat-runtime\src\builtins\io\format.rs` | 12,926 | 01:35:06 | `:82` `format_builtin`；`:105-112` `compact`/`loose` 实际生效；`:194` `test_spacing_modes_do_not_change_numeric_format` |
| `third_party\runmat\runmat-runtime\src\console.rs` | 14,849 | 01:35:19 | `:96` `record_console_output`；`:138` `record_console_line`；`:179` `record_value_output`；`:197-200` compact 去空行；`:218-222` `apply_display_spacing`；`:240-284` `begin_capture`/`finish`/`captured_text` |
| `third_party\runmat\runmat-core\src\session\run.rs` | 97,828 | 01:04:20 | run 路径求值/回显主文件 |
| `third_party\runmat\runmat-vm\src\interpreter\runner.rs` | 92,170 | 03:05:17 | **仅 mtime 被 touch**；bytes/sha 与干净锚一致（`22C529FB…119C6A`） |

**判读（只陈述）**：`format.rs:105-112` + `display.rs:40-51` 合起来说明**自动显示块的空行形态**在本轮被改动过；这不是"多一个开关"。

---

## §2 重验能力边界（**写死，防将来误以为可做 before/after**）

| 能做 | 不能做 |
|---|---|
| 「**改后 exe 输出**」 vs 「**该单原验收标准**」（原报告写死的期望值/判据/真值锚） | 「改后」 vs 「改前」 |
| 用该单原报告里的**命令原文**在同一 exe 上复跑 | 重新构造"改前行为"再对比 |

**为什么不能做 before/after**：本仓**无 git**；这批 `.rs` 的**改前原件已被覆盖**（01:04–01:35 落盘，03:0x 起构建反复读取），**拿不到改前 sha**。按坑 55 的纪律：**拿不到改前 sha 必须显式写明"拿不到"**，不得静默跳过，也不得用"注释/自述"补位。这与 `TL-FINAL-REGATE` 的既定口径（不做整体 before 对照）一致。

---

## §3 必重验清单（**8 单**：原 7 单 + 04:00 追补 `TL-P0-ELFUN-3`）

### §3.0 基座定性规则（Leader 2026-12-09 03:55 定 —— **终局口径，覆盖此前一切说法**）

> 本清单 03:53 版写过的「候选 `B3569631…`」、03:48 版写过的「`B3569631…` 定性作废」，**两种说法一律以本节为准**。

**不锁任何 sha 前缀。** 基座 = **FORMAT 收尾时 `target\debug\tensorlab.exe` 的实采三元组**（`bytes` + `sha256` + `mtime`）：

- 若 = `B3569631…` / 180,759,040 B / `2026-12-09 03:18:23` ⇒ **就是它**，并注明「源码面含 01:04–01:35 修复（依据：03:05:17 之后无 `.rs` 改动，实测）」；
- 若变了 ⇒ 用新三元组，`B3569631…` 降为「**修复前参照**」。

**口径细化（我补，不改 Leader 裁决）**：

1. 三元组须在**构建窗口关闭后**实采（干净闸门：无 `cargo` / `rustc` / `link` 存活）。窗口内 `target` 只许看**存在性 / mtime**，**不得取指纹**。
2. 若之后有人再跑 `cargo build -p tl-cli --bin tensorlab`，而**源码面未变、exe sha 却变了** ⇒ 属**构建非确定性**，单独立项，**不得据此改基座**。
3. **禁用不变**：`C6BAF980…`（= 修改前基线，4/0/17）、`D0286B78…`（= 补丁构建，**非验收物**）。
4. **构建窗口内的判定手段（Leader 2026-12-09 04:00 批，**全员适用**）**：窗口内判断「目标产物是否被重写」**只许用 `mtime` + `bytes`** —— 重写必然改 `mtime`，未被重写则 `sha256` 必同，取 `sha256` 不是必需动作。**`sha256` 只在窗口关闭后采。** 违反即视为过程瑕疵，该值不得入证。
5. **正式门禁的 exe 一律取 `target\artifacts\` 冻结副本**，不用 `target\debug\` 实时文件；`debug` 只作**临时对照**，且必须过 `mtime` + `bytes` 自证。**理由 = 与源码解耦**：artifacts 副本不会被后续构建改写（坑 36-补「mtime 搬旧 ⇒ cargo fresh 假绿」正是这种改写形态）。**理由不是「`debug` 会读错 `toolbox\`」** —— 上溯 2 级两者都落在仓库根，读的是同一个 `toolbox\`，**行为等价**；把理由写成 toolbox 会误导后人去重跑。
6. **42 格不需要重跑**（Leader 04:10 裁，我实测支持）：基座 exe 在 `target\debug`，但已冻结为 `target\artifacts\tensorlab-fmt3-B3569631-20261209-031823.exe`（**180,759,040 B / mtime `2026-12-09 03:18:23`** —— 窗口内我只验 `bytes`+`mtime`；`sha256` 相同系 Leader 报，**我窗口内未采**），两者上溯同一 `toolbox\` ⇒ **行为等价**，42 格结论对 artifacts 副本同样成立。报告只需写清「exe 路径 = `target\debug`、sha = `B3569631…`、与 artifacts 冻结副本逐字节相同」。**不得为「用 artifacts」而重跑 42 格**。

**命令原文出处（硬要求）**：一律引用该单原报告「命令/证据」段，不重新设计；下表"命令"列给的是**可执行形态**，标 `(原文待回取)` 者表示我未核到原文 ⇒ **执行前必须回该单报告取原文、并把「命令原文 + 出处行号」落盘到本次重验的 raw 下**。**不得**把我写的形态当原文引用，也不得凭记忆复述。

> **命令状态裁定（Leader 2026-12-09 04:14 + 我 04:15 回取结果）**：6 处 `(原文待回取)` **已证实无法"回取"**（原报告根本没有逐字命令行）⇒ 改为**重建**，逐块命令 + 重建依据见 `raw\cmdorig\CMDOORIG-STATUS.md` 的 **R1–R6**，一律标 `ORIGIN=RECONSTRUCTED`，其结果必须写「**依据重建命令，非原始命令**」。
> **原文只有 2 单 5 处**：#6 `2026-12-08-l8-double-write-fix\REPORT.md:27`、`:238`；#7 `2026-12-08-index-overrun-msg\REPORT.md:81`（构建）、`:28`（MATLAB）、`verify_index_overrun_v2.ps1:56-59`（**exe 侧**）。
> **一条硬约束**：`run` 只收**脚本文件路径**（`verify_index_overrun_v2.ps1:59`）⇒ 重建命令**不得**写成 `run "fprintf('abc')"` 这类内联形态；临时 `.m` + `run "<file>"`。

| # | 结单 | 判定 | 依据（文件:段落） | 执行方式（exe / 命令 / 判定点） |
|---|---|---|---|---|
| 1 | `TL-RUN-EXPR-ECHO` | **可能（最高）** | `session\run.rs`（01:04:20）；`console.rs:179`/`:197-200` | exe 同上；命令 `<exe> run "x=5; x"`（原文待回取）；判定点：`ans =` 块**前后空行数**、compact/loose 两档差异 |
| 2 | `TL-L5-NO-FAKE-ECHO` | **可能（高）** | 回显槽走同一条 `console.rs:179 record_value_output` | exe 同上；命令：REPL 非 TTY 喂失败脚本（原文待回取）；判定点：失败时**不得**出现 `x = 0` 之类假回显 |
| 3 | `TL-L0-CONSOLE-TEXT-VERBATIM` | **可能（高）** | `console.rs:240-284` `begin_capture/finish/captured_text` 是 `console_text` 的采集链 | exe 同上；命令：走 MCP / `print_report` 的 Output 分支（原文待回取）；判定点：`console_text()` 末尾**是否被补换行**（原样拼接） |
| 4 | `TL-L8-CLI-PRINT-VERBATIM` | **可能（高）** | 同 #3：被原样输出的字节由采集链决定 | exe 同上；命令：CLI `print_report`（原文待回取）；判定点：输出**逐字节**等于 capture 文本 |
| 5 | `TL-L5-FPRINTF-NEWLINE` | **可能（未知）** | 见下方「降级说明」 | exe 同上；命令 `<exe> run "fprintf('abc')"`；判定点：stdout 是否为 `abc` **无尾换行**（MATLAB 不补）——**看字节，不看注释** |
| 6 | `TL-L8-DOUBLE-WRITE-FIX` | **可能（中）** | `console.rs:138 record_console_line` 与 `:240` capture 的交互决定"记两次" | exe 同上；命令：`run`/`snapshot`/`resume` 三处失败路径（原文待回取）；判定点：stderr **是否重复两遍** |
| 7 | `TL-L5-INDEX-OVERRUN-MSG` | **可能（低）** | 文案由内核产生（不在改动清单）；`display.rs:68 format_number` 不改文案 | exe 同上；命令 `<exe> run "x=5; x(2)"`；判定点：文案逐字 = R2026a 真值 |

### §3b runtime-lead 补的 3 条候选（我的判定，非"要求收"）

| 候选单 | 我的判定 | 理由 / 落位 |
|---|---|---|
| `TL-L5-FPRINTF-NEWLINE` | **已在清单 = #5**（可能·未知） | 他以为漏了，其实已在 #5。判据正是 stdout 逐字节，撞 `console.rs:197-200` 的 loose 前置空行 ⇒ 必须**实跑看字节**，不能靠注释 |
| `TL-L8-MCP-REPORT-NEWLINE` | **进清单，但只能标「未验证」** | 本轮 **MCP 二进制未重建** ⇒ 该单对 MCP 侧的行为主张在本轮 exe 上**无法验证**；重验须另建 MCP 二进制，否则一律写「未验证（缺依赖）」 |
| `TL-L5-FAILED-RUN-VARS-BINDING` + `TL-L5-RUN-PATH-STALE-SLOT` | **不进"必重验"，进"抽验建议"** | 判据走 `vars` 而非 stdout 间距 ⇒ 不受间距轴影响；但 `record_value_output` 被改过 ⇒ 建议各抽 1 格确认 `vars` 与 stdout 仍自洽（自洽性抽验 ≠ 必重验） |

### §3c exe 时间线（回答「03:23 的构建到底在编什么」）

| 时刻 | 事件 | 我的级别 |
|---|---|---|
| 01:04:20–01:35:19 | 6 个 `.rs` 落盘（`session\run.rs` / `display.rs` / `runmat-value\lib.rs` / `format.rs` / `console.rs` 等） | **实测**（mtime + bytes） |
| 03:05:17 | `runner.rs` **仅 mtime 被 touch**（bytes/sha 仍 `22C529FB…119C6A`） | **实测** |
| 03:05:53 | fmt3 构建起：`cargo build -j 1 -p tl-cli --bin tensorlab`，`cargo_pid=7960` | **实测**（`.tmp\start_fmt3.txt` 1,393 B：`args=` / `cargo_pid=` / `started=` 行原文） |
| **03:18:47** | fmt3 收尾 `EXIT=0` / `TIMED_OUT=False` / `ARTIFACT_FRESH=yes` / `ELAPSED_SEC=775`，产出 exe `B3569631…` / 180,759,040 B / mtime `03:18:23` | **实测**（`.tmp\done_fmt3.txt` 336 B + `docs\review\2026-12-09-format-compact-loose\verify_fmt3_build.txt` @03:19:17 的 `EXE_SHA256=` / `EXE_BYTES=` / `EXE_MTIME=` 行原文） |
| **03:18:47 → 03:23:32** | **`crates` + `third_party` 下 `.rs` 无任何改动** | **实测**：以 00:42 为 cut 的全量 `.rs` 扫描，最晚一个 `.rs` 是 03:05:17 |
| 03:23:32 | **`cargo test -j 1 -p runmat-runtime format`** 起（**test 目标，非 `--bin`**） | **实测·原生命令行**：`Win32_Process` 取 PID 10536 的 `CommandLine` = `"C:\Users\admin\.rustup\toolchains\stable-x86_64-pc-windows-msvc\bin\cargo.exe" test -j 1 -p runmat-runtime format`，`CreationDate` = `2026/12/9 3:23:32` |
| 03:25:26 | 新出现 fingerprint 单元 `runmat-runtime-0e1dd719930dbf68`（此前不存在） | **实测**（目录名 + mtime；**未取其内容**） |

**判断（分两条，级别不同，不得混读）**

1. **实测级**：该窗口内**没有任何 `.rs` 改动**；03:23 的构建**新建了一个此前不存在的 fingerprint 单元**。⇒ 它**不是**"同一编译单元的重复重链"（重复重链不会新建 fingerprint 目录），而是**在编一个此前没编过的编译单元**——与 `cargo test -p runmat-runtime` 需要编 **test 目标（`--test` 承载）+ dev-dependencies** 的形态一致。
2. **实测级（03:55 由推断级升级）**：03:23:32 那次进程的**命令行原文**已取到（见上表末行）＝ `cargo test -j 1 -p runmat-runtime format`，**是 `test` 目标，不是 `cargo build --bin tensorlab`** ⇒ 该次构建**不产 `target\debug\tensorlab.exe`**；`tensorlab.exe` 仍是 fmt3 @03:18:23 产出的 `B3569631…`。
3. **由此确认（终局）**：01:04–01:35 的 format / console / display 修复**已编进 `B3569631…`**（fmt3 是真正的 `--bin tensorlab` 构建：`verify_fmt3_build.txt` 的 `Compiling` 原文含 `runmat-vm` / `runmat-core` / `tl-commands` / `tl-cli`）。⇒ **`B3569631…` 是含修复的 exe**，Leader 03:19 的**结论成立**（当时理由是"纯验收单产物"，不成立，已由本条替换）。
   ⚠ 仍受 §3.0 第 1 条约束：**最终三元组须在构建窗口关闭后实采**，实采结果 != `B3569631…` 时以实采为准。

### §3e `TL-P0-ELFUN-3`（Leader 04:00 追补，**不进「已验收」列**）

| 项 | 内容 |
|---|---|
| 判定 | **必重验（基座不合格，已成事实）** |
| 为何不合格 | 该单自己写死基座 = `target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe`（**180,750,848 B / `2026-12-08T14:06:05.312Z` / `C6BAF980…9DDAAD`**）+ 新 `.m`；`REPORT.md:8` 原文自述「**该 exe 不是最终验收基座**」，`:254` R5 亦自陈「本批 200/0 不能替代最终基座验收」。⇒ 与 §3.0 的基座规则直接冲突 |
| 依据（文件:行） | `docs\review\2026-12-09-p0-elfun-3\REPORT.md:6-8`（基座三件套 + 不是最终基座）、`:15`/`:114`（`--category elfun` **200 passed / 0 failed**，改前 198/0，五分类全 0）、`:124`/`:139`（`T_ELFUN3`）、`:143`（基座口径写死）、`:254`（R5） |
| 重验动作 1 | 在**最终基座 exe** 上重跑 `--category elfun`，判据 = **200 passed / 0 failed**（含五分类 failed/timeout/crash/warn/known/skipped 全 0）；命令原文须回取该单报告「命令/证据」段后落盘 |
| 重验动作 2 | 复核其 **§8 未验证清单**（`:232` 起，**推断级·不得当已验**）：含 `cosd` 度数域归约缺失（`cosd(1e15)` 相对误差 4.81e-3、`1e16` 5.90e-2，仅 `secd` 绕行、其余 `xxxd` 族未绕行未验证）、`single` 类型提升差异（`sech(single(1))` 末位差 3.2e-8）、复数整体 `mat2str` 只打约 5 位（elfun-2 须按同口径复核） |
| 重验动作 3 | 核对树指纹是否仍为 `T_ELFUN3`（scoped 956 / toolbox 529）**或其后继**；**变了就是后继树，须重算并重登，不能沿用本单数字** |
| ⚠ digest 口径警告 | 本单 `:16` 自称「口径与 runtime 对齐（§4.3）」，但 toolbox 侧**尚欠「956 scoped digest 与 runtime `861035B6…` 的逐行 diff」**（只解释了口径不同，未给逐行证明）⇒ 本清单引用这两个 digest 时**一律标「口径未统一·待闭合」**，**不得并排当等价**。本单自身 digest：`T_ELFUN3_PRE` = `C7F25912…476B4E`（956）/ `162ACAFA…ED2FEE`（529）；`T_ELFUN3` = `E56AF5AD…07EC2C`（956）/ `CBE6CAAA…AF8134F`（529） |
| 注意 | 本单 `:214` 的 **347 = dist 231 + frozen 116**（elfun-3 报告口径，Leader 转述；**我未自核**）。⚠ **`117` 争议已闭合（我先前错口径，自曝）**：`117` = **整个** `dist\tensorlab-0.3.0-windows-x64\` 下 `.m` 总数，`107` = 其 `toolbox\` **子目录**口径，差 10 = `demos\*.m`；0.2.1 为 114/104、frozen v0.2.0 为 111/101，三处差值同为 10 ⇒ **两数都对、两个口径**，`117` **不是误计**。引用时**必须带口径**（整目录 / toolbox 子目录） |

---

### §3d 03:23:32 那次 `cargo test` 的**发起者与结果**（Leader 04:00 追问，**结论＝证据空洞**）

**发起者（实测·父进程链原文）**：

```
cargo PID=10536  PPID=11464   (rustup.exe, start 03:23:32, cmd="C:\Users\admin\.cargo\bin\cargo.exe" test -j 1 -p runmat-runtime format)
PPID 11464 的父进程 = PID 12684  powershell.exe  start 03:23:28
  cmd="C:\Windows\System32\WindowsPowerShell\v1.0\powershell.EXE" -NoProfile -ExecutionPolicy Bypass -File F:\软件开发\TensorLab\docs\review\2026-12-09-format-compact-loose\run_tests_fmt3.ps1 -Tag B3569631
```

⇒ 发起者是 **runtime-lead 的 FORMAT 四跑脚本 `run_tests_fmt3.ps1`（`-Tag B3569631`）的 run #1**；其 `$runs[0]` 原文即 `@('test','-j','1','-p','runmat-runtime','format')`（脚本 `:14`）。`cargo.exe` 在 `C:\Users\admin\.cargo\bin` 下是 **rustup 代理**，所以真正的父进程是 `rustup.exe`，再上溯才是 powershell —— 只查一层会被 rustup 挡住。

**结果：拿不到 —— 证据空洞（**不得**默认绿，也**不得**默认红）**

- 该四跑**至今未结束**（04:01 实测 `cargo`+`rustc` 仍存活；`rustc` CPU 累计 1,062 s、WS 4,145 MB，正在编 `runmat-runtime`）。
- `docs\review\2026-12-09-format-compact-loose\test_runmat_runtime_format_B3569631.log` **1,792 B，mtime 03:28:21**，末两行停在 `Compiling runmat-macros` / `Compiling runmat-runtime`，**无 `test result:` 行**。
- 汇总件 `verify_tests_B3569631.txt`（脚本 `:32` 才写）**不存在** ⇒ `EXIT=` / `passed failed` 均未产出。

**已知的一条可用事实（实测）**：该 log 首行是 `Blocking waiting for file lock on build directory`（PS 经 `2>&1 | Out-File` 转成 `NativeCommandError`，内容仍真实）⇒ 它 03:23:32 起先在**等我的锁**（我的 kalman 测试 03:21:30–03:24:57 占着）⇒ **fmt3 与本次 test 无重叠（你核的对），但本次 test 与我的 kalman 跑有重叠**，这是它 37 分钟只走完 compile 阶段的直接原因之一。

**待补（不催，等四跑收尾）**：`EXIT=`、`test result:` 原文行、`verify_tests_B3569631.txt` 全文；届时按 D6 挂**实测级**。

---

### 降级说明（#5，**Leader 03:46 拦截，已改**）

- 我原先的反向依据是 `console.rs:218-222` 的**注释**「`fprintf` output is untouched」。
- **注释是设计意图，不是行为证明** —— 这与"当事人自述 ≠ 证据"是同构错误，**撤回该依据**。
- 故只能判 **可能（未知）**。唯一出路：在 FORMAT 后的 exe 上**实跑**一条无尾换行 `fprintf` 看字节。跑出之前，"fprintf 本体不受影响"**不得**写成结论。
- 附带保留（仍可能受影响）：若某单判据是**整段 stdout 逐字节**，同流里 `fprintf` 与自动回显混排，空行变化仍会改整段字节 ⇒ 判据层面仍须重验。

---

## §4 不在本清单范围内（说明边界，**不得读成"全部安全"**）

- 纯数值对拍（`toolbox_compare` 的数值比较）：比的是解析后的数值，不是字节 ⇒ 不因空行改动而变。**但**若某 case 的 `normal`/`boundary` 判据含行数或空行，则落进 §0 第 2 条。
- 内核逻辑单（K2 / K13 / K44 等）：不受影响。
- 本清单**不判断**这些结单"结论对不对"，只判断"是否须在新 exe 上重验"。**重验后旧结论如何作废、是否重验，属 Leader 决定。**

---

## §5 调度约束（Leader 03:46 裁定 + 04:13 追加第 0 号前置）

### §5.0 **第 0 号前置（Leader 04:13 立项、04:32 更正判据 —— 本节为更正后的终局写法）**

> **判据已被 Leader 更正一次，旧写法作废。** 旧判据「`sha256(artifacts)` 必须等于 `sha256(target\debug\tensorlab.exe)`」**注定不成立、且不成立也不代表基座有问题** —— 依据：runtime-lead 04:29 报来事实「`target\debug\tensorlab.exe` 已被 numeric 的诊断构建覆盖过」。debug 本来就会被后续构建改写。

**现行判据（唯一）：冻结副本 == 当时构建记录里那颗**

```
sha256( target\artifacts\tensorlab-fmt3-B3569631-20261209-031823.exe )
  ==  verify_fmt3_build.txt(@03:19:17) 中记录的  EXE_SHA256
```

- **成立** ⇒ 基座成立，方可进入后续闸（段 A → K13 → 干净树三闸）。
- **不成立** ⇒ `TL-FINAL-REGATE` 不启动：先查冻结副本是否被替换/搬运（`mtime` 搬旧是坑 36-补形态）。
- **debug 相同与否只是旁证**，不进判据；debug 变了**不算异常**。

**实测结果（2026-12-09 04:19:59 采，窗口关闭态）：PASS**

| 项 | 实测三元组 |
|---|---|
| `target\artifacts\tensorlab-fmt3-B3569631-20261209-031823.exe` | 180,759,040 B / mtime `2026-12-09 03:18:23` / **`B356963109DF5F2197FFBF0AA12103B99364EB4079D6FB2A74987AD3E625A929`** |
| `verify_fmt3_build.txt`（1,563 B / 04:33 重读原文） | `EXE_BYTES=180759040` / `EXE_MTIME=2026-12-09 03:18:23` / `EXE_SHA256=B356963109DF5F2197FFBF0AA12103B99364EB4079D6FB2A74987AD3E625A929` |
| 判 | **逐位相同 ⇒ PASS** |

**采样条件（必须写明，否则不算窗口关闭态）**：04:19:59 采时 `Get-Process cargo,rustc,link` = **0**；04:23:26 **二次确认仍为 0** 之后我才开下一个窗口。⇒ 该次采样是**窗口关闭态实测**，不是旁证。

**旁证（仅记录，不作判据）**：同一时点 `target\debug\tensorlab.exe` 与冻结副本 **bytes / mtime / sha 三项全同**。

**为什么必须绑 `target\artifacts\`（两层理由，并列）**
1. **与源码解耦**：冻结副本不会被后续构建改写，而 `target\debug` 会。
2. **debug 事实上已被改写（不是理论风险）**：诊断构建覆盖过 `target\debug\tensorlab.exe`（runtime-lead 04:29 报、Leader 04:32 采纳）⇒ 这正是**坑 36-补**（`mtime` 搬旧 / 目标被重建导致"跑的是旧东西"）的实况形态，已从"理论风险"升级为"已发生"。

**为什么它比 FORMAT 更根本**：FORMAT 红 = **行为不对**；基座不实 = **量错了东西**。本清单 3,223 例全部要在这颗 exe 上跑。

### §5.1 FORMAT 与并发（04:4x 按 Leader 04:08/04:29/04:30 三裁改写）

- **FORMAT 不再阻塞第 0 号前置**，但 **`TL-FINAL-REGATE` 不得整段启动，须拆两段**（Leader 04:29）：
  - **段 A（现在可跑）**：文件级 diff、树指纹、数值对拍（`toolbox_compare` 的数值比较）、尺寸/类型/identifier 类判据、文件存在性。判据原则：**不涉及「输出文本 / 换行 / 间距 / 空格」的一律归段 A**。
  - **段 B（等裁决项 ③ 落定）**：所有对 stdout 文本形态敏感的判据 —— 标量/向量回显、空行、`format` 相关、任何拿字符串逐字节比对的断言。
  - **拿不准就归段 B**（宁可晚一次，不要跑两遍还混口径）。
  - 理由：裁决项 ③ 一旦落地，**标量回显的字节就变了**，段 B 判定会全部作废；现在整段跑 = 拿几小时回归去赌一个未定项。
- **FORMAT 42 格的报告固定写法（Leader 04:29，措辞不随 ③ 的结论变化）**：
  > **「FORMAT 42 格：0 fail；21 个判定格中 13 通过、8 个因外部裁决项 ③ 未定而无法判定」**
  **禁止**写「FORMAT 通过」。
- **`-p runmat-runtime format` 本轮口径（runtime-lead 04:20 实测，我收录）**：`cargo test -j 1 -p runmat-runtime format` 起 `03:23:32`、硬帽 `04:20` 仍停在 `Compiling runmat-runtime v0.6.2`（rustc 51.4 min / CPU 2145.1 s / WS 4466.8 MB），log **无 `test result:`** ⇒ 记 **未验证（编译超时未完成），不记绿不记红**；`engine_contract` / `tl-kernel` 两跑 = **未验证·已取消**；`runmat-core` 的 `tests.rs:13236` = **已知红仍在（依据历史实跑证据，本轮未复跑）**。杀前记录落盘 `docs\review\2026-12-09-format-compact-loose\verify_tests_B3569631_cancelled.txt`（558 B）。判据机械化为一条（Leader 04:08/04:14 裁）：**log 有没有 `test result:` 行**。

---

## §6 我未做 / 无法做（自曝）

- 未跑任何 `cargo` / `node` / exe。
- ⚠ **过程瑕疵（自曝，2026-12-09 03:56）**：为回答 Leader 03:55 的 ③，我在**构建锁仍被占用**（`cargo` PID 10536 存活）的情况下对 `target\debug\tensorlab.exe` **取了 sha256**，违反「构建窗口内 target 只许看存在性/mtime」的约定。得到的值（180,759,040 B / 03:18:23 / `B3569631…`）**不计入任何证据**，本文件所有 `B3569631…` 表述改引 03:19:17 的 `verify_fmt3_build.txt`（窗口外落盘件）；**最终三元组仍须窗口关闭后重采**。Leader 04:00 批并已规则化：**窗口内判断目标是否被重写只许 `mtime` + `bytes`，`sha256` 只在窗口关闭后采** ⇒ 写入 §3.0 第 4 条，全员适用。
- **单方报告·第三方未复现（Hashtable 计数）**：numeric-core-lead 报「PS 5.1 `$h=@{}` 累加 500+ 不同键后 `$h.Count` 打印 1」。我做最小复现：**600 个键、key 类型 = `String`（`'k'+$i`）**、`$h.Count` = **600**、`$h.Keys | Measure-Object` = **600**、同批 `List` 亦 600/600（PS `5.1.19041.6456`）⇒ **未复现**。故：**不登记为坑**，**也不写"已证伪"** —— 600 键未复现 ≠ 不成立，key 类型 / 构造方式 / 取值位置（pipeline、函数体、`&{}` 内）都可能就是变量。**若 numeric 交出逐字最小复现脚本则重评。**
- 未做文件 diff：**无 git + 改前原件已覆盖 ⇒ 拿不到改前 sha**（按坑 55 纪律显式写明，不用注释/自述补位）。
- 上表 7 条判定全部是**判断级**；**没有一条**是我实跑得出的行为结论。
- 命令原文多数标 `(原文待回取)`：我没逐单读其报告的命令段，执行前必须回取，**不得**把我写的形态直接当原文。

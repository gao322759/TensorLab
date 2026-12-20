# TL-L5-DEBUG-STRING-LEAK — 内核 builtin 报错泄漏 Rust Debug 串（11 条）

任务：#TL-L5-DEBUG-STRING-LEAK（`docs/review/2026-12-07-internal-error-leak-scan.md` 的 11 条范围内泄漏用例）
执行者：runtime-lead　　时间：2026-12-08 20:49–21:20　　结论：**GO-WITH-RISK（前提失效 / 目标态已达成 / 非本单所为 / 修复来源未定位）**

> **本单未改动任何代码、任何测试、任何 tol、任何 `toolbox/**` 的 `.m`。**
> 立项时（12-07 审计）的 11 条泄漏，**在当前工作树上已不存在**：6 个产生点的源码全部已是
> `class_name_for_value(...)`（MATLAB 类名），`{:?}` 一个不剩；四点夹逼的 exe 行为也证实
> 泄漏在 **12-07 18:23:54 → 21:11:12** 之间消失，与源码 mtime（**19:55–19:59**）落在同一窗口。
> 因此本单的"改前 vs 改后"两栏，**"改后"一栏不是我的改动**，而是现役树的实跑结果。

---

## 1. 交付物

| # | 交付物 | 路径 |
|---|---|---|
| 1 | 本报告（四段式） | `docs/review/2026-12-08-debug-string-leak/REPORT.md` |
| 2 | 11 条用例定义（从 `tests/toolbox_cases/*.json` 按 `toolbox_compare.mjs` 的 id 规则重建） | `debug_leak_cases.tsv`、`extract_debug_leak_cases.mjs` |
| 3 | 四点夹逼的 CLI 原始字节流 + 退出码 + stdout/stderr sha256 | `TL_{pre_E274FD2D,probe_A9E30D42,after_614f2b43,before_2a1078ce}_<case>.std{out,err}.bin`，汇总 `tl_debug_leak_{pre_E274FD2D,probe_A9E30D42,after_614f2b43,before_2a1078ce}.tsv` |
| 4 | 机器判定表（Debug 形态命中数，逐流 CLEAN/DEBUG-LEAK） | `verdict_debug_leak_20261208.tsv`，脚本 `verify_no_debug_leak.ps1` |
| 5 | MATLAB R2026a 真值（11 格 message + identifier 原文，exit code 采到） | `MATLAB_dl*.std{out,err}.bin`、`matlab_truth_debug_leak_20261208.tsv`、`matlab_truth_pzmap_arity_20261208.tsv`、`matlab_pzmap_resolve_20261208.tsv`、`run_matlab_psi.ps1`、`matlab_probe_map.tsv` |
| 6 | MCP 出口（3 格，`run` 工具） | `MCP_mcp4338ff18_dl0*.std{out,err}.bin`、`capture_mcp_case.ps1` |
| 7 | 同族剩余泄漏实测（**范围外**，只登记） | `fam01_remaining_probe.m`、`TL_fam_2a1078ce_fam01_remaining_probe.std{out,err}.bin`、`tl_family_remaining_2a1078ce.tsv` |
| 8 | 回归测试尝试记录（被锁挡下） | `target/artifacts/test_debug_string_leak_20261208.log.out/.err` |

**代码交付：无。** 本单没有可提交的 diff —— 见 §2.3。

---

## 2. 证据

### 2.1 四点夹逼：泄漏窗口 = (12-07 18:23:54, 12-07 21:11:12)

四颗冻结副本全部在 `target\artifacts\`，逐颗核 sha256 后才跑（`capture_tl_run.ps1` 内 `-ExpectSha256` 不匹配直接抛错）：

| 点 | exe（`target\artifacts\`） | bytes | mtime | sha256 | 11 格机器判定 |
|---|---|---|---|---|---|
| ① | `tensorlab-k44-e274fd2d-20261207-112909.exe` | 181,098,496 | 12-07 11:29:09 | `E274FD2D280F46E29DA3DE479EA747945B21A3DD56C3CC4B919DB8391EF54C12` | **10 DEBUG-LEAK / 1 CLEAN** |
| ② | `tensorlab-printfg-a9e30d42-20261207-182354.exe` | 180,701,184 | 12-07 18:23:54 | `A9E30D4203BF496A8DA626E7C9A90F325AFE5EDD59C5D6B09F660E458D34D6EE` | **10 DEBUG-LEAK / 1 CLEAN** |
| ③ | `tensorlab-printfg-614f2b43-20261207-211112.exe` | 180,756,480 | 12-07 21:11:12 | `614F2B43F23AB873029253778D60CF1874BBFB738297CCB714EFBD19CEFEA457` | **11 CLEAN / 0 DEBUG-LEAK** |
| ④ | `tensorlab-index-overrun-2a1078ce-20261208-195823.exe` | 180,771,328 | 12-08 19:58:23 | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` | **11 CLEAN / 0 DEBUG-LEAK** |

- ① ② 的"10 条"= 3×`find` + 3×`ode` + 2×`pinv` + 2×`pzmap`；第 11 条 `spfun-abnormal-6` 在 ① ② ③ ④ **四颗 exe 上都是 `NOERR`**（见 §2.4）。
- ③ 的存在把窗口下界钉在 **18:23:54 之后、21:11:12 之前**；源码 mtime（§2.3：`19:55:38`–`19:59:52`）**完整落在窗口内**。两点一致，非巧合。
- **`A9E30D42` 的用途声明**：Leader 台账中该产物为**作废 exe**。此处**只作行为探针**（其行为是真实观测），**不引其 sha 当锚、不当基线**；真正当锚的是 ①③④。
- `spfun-abnormal-6` 早在 ①（11:29）就已不报错 ⇒ 审计基线（12-07 00:26 那份报告）记录的 `real: invalid input: ... SparseTensor(...)` 在 **12-07 00:26→11:29** 之间就已改变，与本次文案修复不是同一件事。

> 机器判定口径（`verify_no_debug_leak.ps1`，对每条 stdout/stderr 的原始字节流跑 5 组正则）：
> `[A-Z]\w+\([A-Z]\w+ \{`（`Cell(CellArray {`）、嵌套变体、`\b(Num|Bool|Int|Complex)\(-?\d`、`storage: (F64|…)`、`col_ptrs:|row_indices:|shape: \[`。
> 命中 0 ⇒ `CLEAN`，≥1 ⇒ `DEBUG-LEAK`。**不是人眼扫的**。

### 2.2 三栏对照：改前（①/②）｜现役（③/④，同串）｜MATLAB R2026a 真值

MATLAB 侧：`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -batch "run('<abs>.m')"`，PSI 取 exit code，**11 次运行全部 exit=0、stderr=0 B**（真相在 stdout 的 `err.message` 里）。
MATLAB 版本：`26.1.0.3203278 (R2026a)`。

| # | 用例 | 改前（`E274FD2D`/`A9E30D42`）原文 | 现役（`2A1078CE`）原文 | MATLAB R2026a 真值（message 原文） |
|---|---|---|---|---|
| 1 | `colamd-abnormal-6` | `find: unsupported input type Cell(CellArray { data: [Tensor(Tensor { storage: F64([]), shape: [0, 0], rows: 0, cols: 0 }), ×4], shape: [2, 2], rows: 2, cols: 2 }); expected numeric, logical, or char data` | `find: unsupported input type cell; expected numeric, logical, or char data` | `输入数组必须为双精度、单精度或逻辑值类型。`（id `MATLAB:colamdmex:InvalidDataTypeForSparse`） |
| 2 | `colperm-abnormal-6` | 同上（同一 `find` 消息） | `find: unsupported input type cell; expected numeric, logical, or char data` | `数据类型无效。参量必须为数值、字符或逻辑值。`（`MATLAB:math:mustBeNumericCharOrLogical`） |
| 3 | `dmperm-abnormal-6` | 同上 | `find: unsupported input type cell; expected numeric, logical, or char data` | `数据类型无效。参量必须为双精度值、单精度值或逻辑值。`（`MATLAB:math:mustBeFloatOrLogical`） |
| 4 | `spfun-abnormal-6` | **`NOERR`**（无任何报错） | **`NOERR`**（无任何报错） | `要计算的函数必须表示为字符串标量、字符向量或 function_handle 对象。`（`MATLAB:feval:argMustBeStringOrHandle`） |
| 5 | `ode45-abnormal-7` | `ode45: options must be a struct, got CharArray(CharArray { data: ['b', 'a', 'd'], shape: [1, 3], rows: 1, cols: 3 })` | `ode45: options must be a struct, got char` | `位置 1 处的参数无效。 第一个参数必须是通过 ODESET 创建的 options 结构体。`（`MATLAB:odeget:Arg1NotODESETstruct`） |
| 6 | `ode78-abnormal-7` | 同 5，前缀 `ode78:` | `ode78: options must be a struct, got char` | 同 5（同一 id） |
| 7 | `ode89-abnormal-7` | 同 5，前缀 `ode89:` | `ode89: options must be a struct, got char` | 同 5（同一 id） |
| 8 | `pagepinv-abnormal-6` | `pinv: tolerance must be a real scalar, got CharArray(CharArray { data: ['a', 'b', 'c'], shape: [1, 3], rows: 1, cols: 3 })` | `pinv: tolerance must be a real scalar, got char` | `Second input must be a real numeric tolerance.`（`MATLAB:pagepinv:invalidSecondArgumentClass`）**注意：MATLAB 这句是英文**，未本地化 |
| 9 | `pagepinv-abnormal-7` | `pinv: unsupported input type CharArray(CharArray { data: ['a', 'b', 'c'], shape: [1, 3], rows: 1, cols: 3 }); expected numeric or logical values` | `pinv: unsupported input type char; expected numeric or logical values` | `第一个输入必须为单精度值或双精度值。`（`MATLAB:pagesvd:inputType`） |
| 10 | `pzplot-abnormal-6` | `pzmap: expected a tf or ss object, got Num(1.0)` | `pzmap: expected a tf or ss object, got double` | 只取到 `pzmap` 部分：`Wrong number of input arguments.`（**空 identifier**，见下方注 a） |
| 11 | `pzplot-abnormal-7` | `pzmap: expected a tf or ss object, got Tensor(Tensor { storage: F64([]), shape: [0, 0], rows: 0, cols: 0 })` | `pzmap: expected a tf or ss object, got double` | 同 10 |

**两件事必须分开记账（Leader 明确要求）：**

- **(A) "不再含 Rust Debug 串"：11/11 达成。** 现役 exe 上 11 格的 message 里**只有 MATLAB 类名**（`cell` / `char` / `double`），机器判定 `CLEAN`（§2.1）。
- **(B) "与 MATLAB 一致"：11/11 不一致。** 措辞、句式、identifier 全部不同（TL `RunMat:*` vs MATLAB `MATLAB:*`）；`#4` 更严重 —— TL **根本不报错**（语义缺口，见 §2.4）。**这些差异本单一律只登记、不修改**：
  - 差异 1：TL 在 `colamd/colperm/dmperm` 三格把错误归因到内部 `find`（消息前缀 `find:`），MATLAB 归因到 `colamdmex` / `mustBeNumeric…` / `mustBeFloat…` 三处不同来源；
  - 差异 2：`ode45/78/89` TL 说 "options must be a struct"，MATLAB 说"第一个参数必须是 ODESET 创建的 options 结构体"（且带"位置 1 处"的位置化措辞）；
  - 差异 3：`pinv` 两格 TL 一律 `pinv:` 前缀，MATLAB 分别是 `pagepinv:` 与 `pagesvd:`；
  - 差异 4：`pzmap` 两格 TL 给出 "expected a tf or ss object, got double"，MATLAB 在本机解析到的 `pzmap` 上给的是参数个数错误（注 a）；
  - 差异 5：除 `pagepinv-abnormal-6`（MATLAB 恰为英文）外，MATLAB 全部为中文（locale 产物），TL 为英文 —— 属既登记项「错误文案本地化」，本单不碰。

> **注 a（`pzplot` 两格的 MATLAB 真值为何不是"模型类型"错误）**：
> `which('pzmap')` 实测为 `D:\Program Files\MATLAB\R2026a\toolbox\control\ctrlobsolete\pzmap.m`，`nargin('pzmap')=4`、`nargout('pzmap')=2`。
> 即本机 R2026a 的解析顺序命中的是 **ctrlobsolete 变体**，`pzmap(1)` 直接以"输入参数个数不对"告终（空 identifier）。为避免输出参数个数混淆，另加 `p = pzmap(1)` 单输出探针（`dl12`/`dl13`），**同样**是 `Wrong number of input arguments.`。
> 另：`pzplot` 本身会建图窗，被 `tests/toolbox_compare.mjs:398-406` 的 `GRAPHICS_RE` **整例排除**（本机虚拟显卡建图必崩），故这两格在正式对拍里本来**没有** MATLAB 对照；上表第 10/11 行只是把 `pzmap` 子调用单独取真值，**不能当作 pzplot 的真值**。

### 2.3 源码 6 处：现状原文 + sha256 + 行数（口径 B）

口径 B = `[System.IO.File]::ReadAllLines(...).Count`（不认 `Get-Content` 的口径 A）。

| # | 文件（相对 `third_party/runmat/runmat-runtime/src/builtins/`） | bytes | 行数(B) | sha256 | mtime | 相关行现状 |
|---|---|---|---|---|---|---|
| 1 | `array/indexing/find.rs` | 82,739 | 2101 | `790C8D77A9A25FF20E45FC6DBA6C41A705B48DB6C0A53754F4CF050E5DD3C4DE` | 12-07 19:55:38.931 | `:785` `"find: unsupported input type {}; expected numeric, logical, or char data",` + `:786` `class_name_for_value(&other)` |
| 2 | `math/elementwise/real.rs` | 23,251 | 568 | `51C8F2985C526B1C1E9A85D49CA1A9AAD93462E6CDCD59438297694AD6474262` | 12-07 19:55:40.289 | `:164` `"unsupported input type {}; expected numeric, logical, or char input",` + `:165` `class_name_for_value(&other)` |
| 3 | `math/ode/common.rs` | 80,910 | 2345 | `188CA45AEEC34EC06677F76584B8C0CEE5EAF2418A2A3D20CD1DEDE43BFAD9E4` | 12-07 19:59:51.752 | `:240` `format!("{name}: options must be a struct, got {}", class_name_for_value(other)),` |
| 4 | `common/linalg.rs` | 11,627 | 355 | `DEBB1E732DA482E9279D9C3009ACCB2E371740F6914C58322F1935A55608D7D9` | 12-07 19:59:51.109 | `:199` `"{name}: tolerance must be a real scalar, got {}",` + `:200` `class_name_for_value(other)` |
| 5 | `common/tensor.rs` | 42,554 | 1109 | `93BACC8BB21824747FD84585C1408C27907015560441B7ECED7B4BA4693C685C` | 12-07 19:55:39.812 | `:261` `"{name}: unsupported input type {}; expected numeric or logical values",` + `:262` `class_name_for_value(&other)` |
| 6 | `control/pzmap.rs` | 24,344 | 644 | `E5730E8DF2424715BA40087C5443902F4ACF6D5EDEE637C396B6592647C5F640` | 12-07 19:59:52.166 | `:281` `"pzmap: expected a tf or ss object, got {}",` + `:282` `class_name_for_value(&other)` |

- 六个文件 `{:?}` 命中数（逐行扫）：`find.rs`=0、`real.rs`=0、`ode/common.rs`=0、`common/linalg.rs`=0、`control/pzmap.rs`=0、`common/tensor.rs`=**1**。
- **`common/tensor.rs` 那一处 `{:?}` 是 `tracing::trace!` 日志，不是用户可见消息**（`tensor.rs:519-524`）：
  ```
  519:  tracing::trace!(
  520:      "dims_from_value_async: GPU tensor values gpu_shape={:?} host_shape={:?} class={} elements={}",
  ```
  它经 `tracing` 输出到日志层，不进 `err.message`，**不构成泄漏**；本单未动它。
- 复用范式已核：`class_name_for_value` 定义在 `builtins/introspection/class.rs:116`（`pub(crate) fn`，`Value::Cell → "cell"`、`CharArray → "char"`、`Tensor/SparseTensor → 数值类名`，如 `double`、`Bool/LogicalArray → "logical"`、`Struct → "struct"`…），全 crate 16 个文件在用；审计报告点名的"已有正确范式"`common/validation.rs:2220` 属实（`:28` `use crate::builtins::introspection::class::class_name_for_value;`，`:2220` `format!("expected text, got {}", class_name_for_value(other))`）。

### 2.4 两条非泄漏的真缺口（只登记，本单不修）

1. **`spfun-abnormal-6`（`y=spfun(1,sparse(2,2))`）在 ① ② ③ ④ 四颗 exe 上都是 `NOERR`** —— 非法首参被静默接受。
   MATLAB 真值：`要计算的函数必须表示为字符串标量、字符向量或 function_handle 对象。`（`MATLAB:feval:argMustBeStringOrHandle`）。
   → 这是**语义缺口**，不是文案泄漏。Leader 已另立 `TL-L7-SPFUN-ILLEGAL-ARG`（`depends_on` 本单），并要求先定归属层（若 `spfun` 属 L7 toolbox-m 则交回本单）。**本单不碰。**
2. **同族剩余泄漏（范围外，实测仍漏）**：现役 `2A1078CE` 上
   | 探测输入 | 实测 message（原文） | 源码位置 |
   |---|---|---|
   | `bandwidth('a')` | `bandwidth: invalid input: unsupported input type CharArray(CharArray { data: ['a'], shape: [1, 1], rows: 1, cols: 1 }); expected numeric or logical values` | `math/linalg/structure/bandwidth.rs:339` |
   | `ishermitian('a')` | `ishermitian: invalid input: unsupported input type CharArray(CharArray { … }); expected numeric or logical matrix` | `math/linalg/structure/ishermitian.rs:384`（另 `:555` 同形态） |
   | `issymmetric('a')` | 同 ishermitian（前缀 `issymmetric:`） | `math/linalg/structure/issymmetric.rs:384`（另 `:555`） |
   | `symrcm('a')` | `symrcm: invalid input: unsupported input type CharArray(CharArray { … }); expected numeric or logical values` | `math/linalg/structure/symrcm.rs:201` |

   机器判定：`fam_2a1078ce_fam01_remaining_probe` → **DEBUG-LEAK（8 处命中）**。
   另：`ops/cross.rs:519`、`ops/dot.rs:493`、`solve/det.rs:356`、`factor/eig.rs:1770` 静态仍含 `{:?}`，但**实测 `dot/cross/det('a'…)` 打的是 `…: unsupported input type char; …`（无 Debug）**，说明这些行**未被我的探针路径命中**，是否可达未验证 —— 按"未验证"记账，不主张已泄漏。
   **这 4 个函数（`bandwidth/ishermitian/issymmetric/symrcm`）不在审计的 9 个范围内函数里，也不在本单 11 格内**，故只登记、不修，等 Leader 派单。

### 2.5 MCP 出口（同一个树、另一条出口）

`tl-mcp-server-index-overrun-4338ff18-20261208-200214.exe`（180,564,480 B / 12-08 20:02:14.409 / `4338FF183F98D864683BBC76F0543F8D5FC4752E58735071397428CB7A2A1040`），`initialize` → `tools/list` → `tools/call{run}`：

| 用例 | MCP 返回 `result[0].text` 原文 | 判定 |
|---|---|---|
| `dl01_colamd_a6` | `CASE colamd-abnormal-6\nERR colamd-abnormal-6 ID <RunMat:find:InvalidInput>\nERR colamd-abnormal-6 MSG <find: unsupported input type cell; expected numeric, logical, or char data>\n` | CLEAN |
| `dl05_ode45_a7` | `… MSG <ode45: options must be a struct, got char>` | CLEAN |
| `dl09_pagepinv_a7` | `… MSG <pinv: unsupported input type char; expected numeric or logical values>` | CLEAN |

与 CLI 出口逐字一致（同一 builtin 消息源），无 Debug 串。

### 2.6 回归与测试覆盖

- **回归测试：结论 = 「结果真实、缓存出处未认证」，且 2 passed ≠ tl-interpreter 全绿**（细节见 §3.1）。
  - 最终采用的证据：21:31 起重跑（`cargo` pid 3176，`EXITCODE=0`、`Finished ... in 12m 24s`、`2 passed / 0 failed / 0 ignored`，`0.42 s`）。
  - **必须同时记住的三条限制**：① 该 lib **只有 2 个测试**（`help_lists_topics`、`demo_runner_reports_errors`），**不等于 tl-interpreter 全绿**，更不代表 `tl-interpreter` 的集成/CLI 侧；② 只适用于 §3.1 标注的**树状态**，**不等于对现役 exe `C8D4F622…CE81FE` 的结论**（源码领先于 exe）；③ `cargo clean -p` 未做，3080 那轮（**未执行**）的增量缓存按坑 41 不可信 ⇒ **缓存出处不背书**。
  - 另两轮不可采信：21:13 轮被 build 锁挡（`BLOCKED-BY-OTHER-OWNER`）；21:15:04 轮跑完但编译窗口跨过 21:15:10 的 `optimset.rs` 改动 ⇒ **锚不确定，作废**。
- **本单没有可回归的代码改动**（diff 为空），因此"改动是否波及正常路径"在本单**结构性不适用**；但我仍做了等价检查：11 格 + 3 格 MCP + 1 格同族探针的 stdout/stderr **逐字节落盘且机器判定**，无一条把正常路径文本改坏（`CLEAN` 是逐流跑出来的，不是推断）。
- **覆盖缺口（新发现，建议登记）**：全仓 `crates/**/tests/**` 对 `unsupported input type` / `options must be a struct` / `tolerance must be a real scalar` / `expected a tf or ss object` 四个串的断言数 = **0**。也就是说 12-07 那次文案修复**没有任何测试锁定**，谁再改回 `{:?}` 都不会被 CI 抓到。

---

## 3. 风险与阻塞

1. **前提失效但"修复来源未定位"（不可消解）**：`.git` 目录在，但本机**无 `git` 可执行文件**（`Get-Command git` 失败，常见路径均不存在）；`.git/logs/HEAD` 最后一次提交是 **12-03 23:33**，12-07 的改动**未入库**，无法 blame。按铁律写"未定位"，**不默认归任何成员**。→ 建议 Engineering 侧补一个可用的 git 工具链，否则同类问题永远无法归因。
2. **这 11 格的"目标态"依赖一棵未提交的工作树**：修复只存在于工作区，一次误回滚（`git checkout -- .` / 重新 vendor）就会全部复发，且**无测试兜底**（§2.6）。风险等级：中。
3. **`spfun` 那格是语义缺口，不是文案缺口**：本单只能证"不再泄漏"，证不了"该报错"。已在 `TL-L7-SPFUN-ILLEGAL-ARG` 追踪，**两单不得合并**。
4. **同族还有真泄漏**（`bandwidth/ishermitian/issymmetric/symrcm` 4 处，实测可达）→ 说明 12-07 那次修复**只覆盖了审计点名的 6 个点，没有做同类清面**。建议为剩余 4 处（+`eig.rs:1770` 待验证）立一个"同族清面"单，**不要并进本单**。
5. **`pzplot` 两格无正式 MATLAB 对照**（`GRAPHICS_RE` 整例排除 + 本机 `pzmap` 解析到 ctrlobsolete 变体），其"与 MATLAB 一致"结论**永久不可达**，只能登记差异。
6. **MATLAB 真值方法学修正（供后续单复用）**：`run('<abs>.m')` 要求**文件名是合法 MATLAB 标识符**。本单第一轮用 `colamd-abnormal-6.m` 这类带连字符的文件名，`run` 把首段当函数名，11 格全部打成 `输入参数的数目不足。`（假失败）。已改为 `dl01_colamd_a6.m` 并留 `matlab_probe_map.tsv` 做映射。
7. **未验证项（不得写成已通过）**：`cargo test -p tl-interpreter --lib`（见下方 21:15 锚事件，等树冻结重跑）；`crates/tl-kernel` 侧涉及这些 builtin 的现存测试（同上）；`cross/dot/det/eig` 那 4 处 `{:?}` 是否可达（探针未命中）；`pzplot` 自身的 MATLAB 真值（不可取）。

### 3.1 回归测试的锚事件（21:15 起那两轮，**均不计入本单结论**）

| 尝试 | 起点 | 产出 | 采信结论 |
|---|---|---|---|
| `cargo test -p tl-kernel --test no_fake_echo_semantics` | 早于 21:04:35 的 `C8D4F622`，结束早于 21:15:10 | `Finished test profile ... in 32m 24s` → **6 passed / 0 failed / 0 ignored**（`0.19 s`） | **干净**，可采信（Leader 已核：跑在 `C8D4F622` 之后、`21:15:10` 之前）。日志 `target/artifacts/test_stale_slot_20261208.log` |
| `cargo test -p tl-interpreter --lib` | 21:15:04 | `Finished ... in 6m 57s` → `tl_interpreter-661b3dace1ecfa06.exe` **2 passed / 0 failed**（`0.36 s`） | **不采信**：该测试二进制 21:16:54 落盘，**编译窗口跨过 21:15:10 的 `optimset.rs` 改动**，编的是改前还是改后源码不可确定 ⇒ 记「锚不确定」，**不写通过、也不写失败** |

- 我 21:18:35 起的那轮（`cargo` pid 3080，父 `rustup` 2836，父父 = 我的 PowerShell 8960）**结局 = 未跑成**：我 21:19 kill 的是它的父 shell，cargo 存活继续编（`librunmat_runtime-e185bad2…rlib` 落盘 21:30:03），随后 **21:30:09 自行退出**；**exit code 未采集**，日志尾部无 `Finished` / `test result` / `error[`，`target\debug\deps` 无新 `tl_interpreter-*.exe` ⇒ **测试未执行**。根因（我的操作失误）：kill 父 shell 后 cargo 写进度时管道断。
- 21:31 起的重跑（`cargo` pid 3176，21:32:07 → 21:44:33，`ELAPSED=746s`）**结果真实**：`EXITCODE=0`、`Finished test profile ... in 12m 24s`、`running 2 tests`、**`test result: ok. 2 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out`**（0.42 s），用例 `tests::help_lists_topics` ok、`tests::demo_runner_reports_errors` ok。日志 `target/artifacts/test_tl_interpreter_20261208_clean.log`（5,668 B）。
  - **树状态标注（必读）**：本轮跑在 `optimset.rs` = 24,747 B / 21:15:10.161 / `2F5F8C0CDC18BB7D5FB59539E947E90B7DE0C53804BFB5CB3774B9098B4AF95D`、`indexing.rs` = `CCC9580365333ECEB4E91174274AA51B30FDC75F176C796575877B44C2520FCE` / 19:31:20（未变）的树上。
    **该结论只适用于这个树状态，不等于对现役 exe `C8D4F6229EA61DAD0E474D89977B4C2E01226215C7214A59D20FCFB323CE81FE`（180,750,848 B / 21:04:35）的结论 —— 两者不是同一状态，源码领先于 exe。**
  - **缓存出处未认证**：`cargo clean -p` **没做**（坑 41）。3080 那轮增量缓存不可信，3176 踏在这份缓存上编 ⇒ 结果真实、**缓存出处我不背书**；如需钉死，须在 numeric 重建后做一次 `cargo clean -p tl-interpreter` + 重跑。
- 两次 cargo 均**未触碰** `target\debug\tensorlab.exe`（实测仍 21:04:35 / 180,750,848 B / `C8D4F622…CE81FE`）：`cargo test -p tl-interpreter --lib` 不构建 `apps/tl-cli`。
- 纪律（Leader 21:18 全队升级，本成员遵守）：**任何人起 cargo 期间，其他人不得修改源码；要改源码先报窗口。**

---

## 4. 结论

**GO-WITH-RISK** —— 「前提失效（本机已不成立）/ 目标态已达成（11 格 0 处 Rust Debug 串，机器判定 + 双出口实测）/ 非本单所为（0 行代码改动）/ 修复来源未定位（无 git，12-07 改动未入库）」。

- 达成的是 **(A) 不泄漏**（11/11）；**(B) 与 MATLAB 一致** **11/11 未达成**，全部登记为差异，本单不修，**不得写成"已对齐"**。
- **范围声明（必读）**：**本单只覆盖审计点名的 11 点**。同类缺陷**并未被消灭**——同族另有 **4 处真泄漏**（`bandwidth` / `ishermitian` / `issymmetric` / `symrcm('a')` 现役 exe 实测仍打 `CharArray(CharArray { data: ['a'], … })`），**已另立单 `TL-L5-DEBUG-LEAK-SIBLINGS` 承接**；`cross` / `dot` / `det`（及 `eig.rs:1770`）的 `{:?}` 静态仍在，但探针**未命中**，按**未验证**记账，不主张已泄漏也不主张已修好。
- 本单**不宣称**修复了泄漏；也**不宣称**回归通过：回归栏 = 「**未验证：锚不确定（21:15:04 轮）+ 21:18:35 轮未跑成**」；21:31 重跑结果真实（2 passed / 0 failed）但**缓存出处未认证**，且**只适用于 §3.1 标注的树状态，不等于对现役 exe `C8D4F622` 的结论**。
- 供 Leader 决策的三个后续项（均不属本单）：① `TL-L7-SPFUN-ILLEGAL-ARG`（已立）；② **同族 4 处泄漏清面 = `TL-L5-DEBUG-LEAK-SIBLINGS`（已立，不并进本单）**；③ 为这 6 处文案补断言（当前 `crates/**/tests/**` 断言数 = 0）。

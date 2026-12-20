# r12 回归报告（`TL-R12-REGRESSION`，非当事人执行）

- 任务来源：team-leader 2026-12-11 06:39 下发；本报告由 platform-eng-lead（工程支撑组）独立执行，**不参与 r12 的实现**。
- 被验对象：**r12 冻结件** `docs\review\2026-12-11-l2-l7-lastwarn-wire\exe-frozen\tensorlab-B68AA427.exe`
  = **180,812,800 B / `B68AA42703101936808949E2143D5D64B30746312ED30D7EDCE4B5427C1EC08A` / mtime `2026-12-11 06:35:48.521`**（本报告执行时 06:53:11 现采，逐项与 Leader 独立采样一致；**未跑 `target\debug\tensorlab.exe`**）。
- 对照锚（r11）：`docs\review\2026-12-09-l2-elfun-inv-inf\exe-frozen\tensorlab-DC88B52C.exe`
  = **180,822,528 B / `DC88B52C25492A4B836B6C63B6251340FB2956DC3F26292161A0C00EBA443862` / mtime `2026-12-11 05:04:48.775`**（06:53:11 现采；`2026-12-08-imag-juxt-truth\exe-frozen\` 下同名副本**同字节同 sha**，三处相同口径见 `REPORT-R11.md §1`）。
- 结论一句话：**r12 在 18 格并置矩阵与 4 格 guard 上零回归；`cargo test` 因源树在同一时段被 r13 编辑过、且与 `TL_BUILD_R13` 抢 `target` 锁，其结论只对应「执行时刻的磁盘内容」；全量对拍用冻结副本、不受影响。**

---

## 1. 交付物

| 交付物 | 位置 |
|---|---|
| 本报告 | `docs\review\2026-12-11-l2-l7-lastwarn-wire\REPORT-R12-REGRESSION.md` |
| 三门禁脚本（**本轮唯一被执脚本**） | `docs\review\2026-12-11-case-exempt6-impact\offline-red\r12_gates.ps1` — **1,886 B / LF 29 / CR 0 / 无 BOM / `75EC84F027EFCA877F63F1C18F673FB67994B3471835967017BEB0235EFB23E4`** / mtime `2026-12-11 06:44:13.105` / 采于 `07:05:17.754` |
| 门禁原始日志 | `F:\tl_tmp\r12\gate-cargo-test.log`、`gate-xtask-layers.log`、`gate-cargo-fmt.log` |
| 全量对拍原始日志 | `F:\tl_tmp\r12\parity-r12.log` ＋ runner 自身归档 `target\toolbox-tests\*` |
| 18 格 r12 原始件 | `docs\review\2026-12-08-imag-juxt-truth\raw\<case>_r12.out.bin`（18 件）＋ `cases-guard\g{1..4}.r12.out.bin`（4 件） |
| CLI 抽验脚本 | `F:\tl_tmp\r12\sp\s1.m`、`s2.m`、`s3.m`（临时件，内容见 §2.5） |

**关于「为什么用 `case-exempt6-impact` 那份脚本」（Leader 07:03 点名）**：该脚本是本轮**新写**的（mtime `06:44:13.105`），只因我把「脚本落哪个评审目录」按当时手上已有目录沿用，与单号不对应属**命名问题、不影响可复核性**——
- 它 **06:44:20 才被首次执行**（日志首行 `=== BEGIN cargo-test 2026-12-11 06:44:20 ===`），**mtime 早于首次执行 7 秒** ⇒ **执行期间与执行之后均未被改动**（若改过，mtime 会晚于 `BEGIN`）。
- 全文件 **1,886 B / 29 行 / 无 BOM / 纯 ASCII**（R23：ASCII 锚串 + `$PSScriptRoot` 派生项目根，故无 CP936 误码面）。
- 有改动才需 R19 快照；**本轮无临场改动，故无快照可给**，上述 mtime-早于-BEGIN 即为其证明。

---

## 2. 证据

### 2.1 三门禁：**当前树门禁**（不是 r12 门禁，理由见 §2.6）

**`cargo test` 命令行原文（不留「跑了 cargo test」这种说法）**

```
CARGO=C:\Users\admin\.cargo\bin\cargo.exe
ARGS=test
CARGO_TARGET_DIR_SET=False
```
—— 即 **无 `-p`（全工作区默认成员集）、无 `--test-threads`（cargo 默认并发）、无 `--no-run`（真跑）**，`cwd = F:\软件开发\TensorLab`，未设 `CARGO_TARGET_DIR`。日志首行 `=== BEGIN cargo-test 2026-12-11 06:44:20 ===`。

**`cargo xtask -- layers`**：`ARGS=run -p xtask -- layers`（同一脚本、串行在 `cargo test` 之后）。
**`cargo fmt --all --check`**：`ARGS=fmt --all --check`。

**执行结果（原文）**

| 门 | 结果 | 原文/说明 |
|---|---|---|
| `cargo test` | **中止·环境资源耗尽** | 启动 `06:44:20`；日志 `F:\tl_tmp\r12\gate-cargo-test.log` 末次写入 `07:59:41.133`（13,082 B / `5455D4530C607126A35B57BE5467B227BCA243520A6C6128EA020B1DBCD32011`）；`EXIT=-1`；`CUT_AT=2026-12-11 08:08:18.360` |
| `cargo xtask -- layers` | **无效（被误伤）** | 日志 `gate-xtask-layers.log`：`BEGIN 08:08:19` → `EXIT=-1` → `END 08:08:20`（仅 1 s、无任何输出）。它在 `cargo test` 被掐后 1 s 启动，其 rustup 代理进程同批被停 ⇒ **该门无有效结果，不得记为通过或失败** |
| `cargo fmt --all --check` | **FAIL（当前树）** | 日志 `gate-cargo-fmt.log`（18,259 B）`EXIT=1`，差异落在 `crates\tl-kernel\tests\roots_cubic.rs`（rustfmt 要求增补 `+` 行） |

**`cargo test` 中止的写法（逐字采用 team-leader 2026-12-11 08:12 的规定措辞）**

> 本轮 `cargo test`：**未进入测试执行阶段**。编译期失败，根因 `os error 1455`（页面文件太小 / 提交内存耗尽）；同一 `libnum_bigint` 的 7 个历史版本与 3 个 rmeta 全部 mmap 失败，排除单文件损坏。**不产生任何 PASS/FAIL 计数，不得作为门禁结果。** 终止方式：**被终止**（非自然退出），时刻 `2026-12-11 08:08:18.360`，执行者 platform-eng-lead。`EXIT=-1` 与 cargo 标准失败码 101 不一致，原因：**进程被 `Stop-Process` 终止后，包装脚本读到的 `$LASTEXITCODE` 为 Windows 的 `0xFFFFFFFF`，PowerShell 呈现为 `-1`**。

- 根因原文（日志第 198–200 行区段）：`= note: failed to mmap rmeta metadata: '…\deps\libnum_bigint-2665e3ab46130dbb.rmeta'` / `= note: failed to mmap file '…\deps\libnum_bigint-2665e3ab46130dbb.rlib': 页面文件太小，无法完成操作。(os error 1455)`；其后 `E0786 invalid metadata` / `E0463 can't find crate` 均为**同一原因的下游表现**，不是多个独立缺陷。⇒ **未执行 `cargo clean`（按 Leader 令禁止）**。
- 提交内存量化（`08:07` 现采，**采于事发之后 ⇒ 只作「事后状态」，不作「事发瞬间提交已耗尽」的证据**，team-leader 08:15 纠正已采纳）：`Win32_OperatingSystem`：`TotalVisibleMemorySize=16,641,840 KB`、`FreePhysicalMemory=3,575,792 KB`、`TotalVirtualMemorySize=38,116,216 KB`、`FreeVirtualMemory=13,861,572 KB`；`Win32_PageFileUsage`：`Name=D:\pagefile.sys`、`AllocatedBaseSize=20,971 MB`、`CurrentUsage=4,199 MB`、`PeakUsage=13,119 MB`（**高水位是页面文件自创建以来的峰值，不是 07:59–08:05 的瞬间值**）。
  - **可用作硬结论的一条（算术闭合，不依赖采样时刻）**：`TotalVisibleMemorySize 16,641,840 KB` + `AllocatedBaseSize 20,971 MB = 21,474,304 KB` ⇒ 合计 **38,116,144 KB**，与 `TotalVirtualMemorySize 38,116,216 KB` 相差 **72 KB** ⇒ **系统只有 D: 一个页面文件，C: 未参与提交空间的构成**。
  - **不成立的一条**：`PeakUsage 13,119 / AllocatedBaseSize 20,971 = 62.6%`，**与「提交被顶满」不相容** ⇒ 内存数据 **不能**证明事发瞬间提交耗尽。
  - ⇒ 根因标注改为：**推断·高置信但未由内存数据证实**，依据只有 `os error 1455`（`ERROR_COMMITMENT_LIMIT`）错误码本身 + 同一 `libnum_bigint` 的 7 个历史版本与 3 个 `.rmeta` 全部 mmap 失败（排除单文件损坏）。
  - **未解释两项（并列，不择一）**：① 尖峰未被采样（`PeakUsage` 为自创建以来高水位，可能落在更早时刻）；② 另有原因（`D:` 卷仅 **4.36 GB** 空闲 ⇒ 系统管理页面文件**无法按需扩展**，这与「峰值只有 62.6% 却报 `1455`」相容）。两条均标「未解释」，不写成结论。
- 终止留证：`F:\tl_tmp\r12\cut-at.txt`（251 B / `C54C22C3D6F39347265F0F076111B5DDF37F5B84B99D668087B5F9CE97585E5C`），内含 `CUT_AT` 与 `CARGO_LEFT=0 / RUSTC_LEFT=0 / RUSTUP_LEFT=0 / TENSORLAB_LEFT=0 / MY_WINDOW_PROCS_LEFT=0`。**日志保留未删未改名。**

### 2.2 全量对拍（r12 冻结副本）

**两种口径一次写清（不混用）**

- **口径 A（runner 原生八桶，分母 = 本轮用例数）**：`PASS + FAIL + WARN + KNOWN + KNOWN-CASE + SKIP + TIMEOUT + CRASH = 用例数`（runner 自带桶核算式，逐桶原样计数）。此口径回答「每条用例落进哪个桶」。
- **口径 B（可判定通过口径）**：**已验证通过只算 `PASS`**；`SKIP`（＝未校验，见 `docs\testing\toolbox-testing-guide.md` 铁律 2）、`KNOWN-CASE`（**≠ PASS**，见同文件「KNOWN-CASE 的含义与边界」）、`KNOWN`（内核限制）、以及 abnormal 桶里「TL 静默接受、MATLAB 报错」的 `WARN`（铁律 1：该分支根本不读 MATLAB 侧）**一律不计入通过**。此口径回答「到底有多少条真的对上了」。**因此「0 FAIL」不构成通过结论。**

**运行参数（原文）**：`node tests\toolbox_compare.mjs --tensorlab <r12 冻结件>`；runner 自记 `target\toolbox-tests\run-status.json` 的 `argv` 与 `tlExe` 均指向 `docs\review\2026-12-11-l2-l7-lastwarn-wire\exe-frozen\tensorlab-B68AA427.exe`；**458 例全程同一 exe，无切换点**。起点 `07:03:03`（`[1/458] audiowrite`），收尾 `PARITY_EXIT=1`。

**分母与八桶（口径 A，取自 runner 报告 `docs\testing\toolbox-report.md` 原句，非复述）**

| 指标 | 值 |
|---|---|
| 函数 | **458** |
| 用例（分母） | **3,248** |
| PASS | **2,924** |
| FAIL | **20** |
| WARN | **152** |
| KNOWN（机制级） | **40** |
| KNOWN-CASE（用例级已裁定） | **4** |
| SKIP | **108** |
| TIMEOUT | **0** |
| CRASH | **0** |

报告原句：`PASS 2924 + FAIL 20 + WARN 152 + KNOWN 40 + KNOWN-CASE 4 + SKIP 108 + TIMEOUT 0 + CRASH 0 = 3248；分母（本轮用例数）= 3248 ⇒ 相等 ✅`。

**口径 B（可判定通过口径，team-leader 2026-12-11 08:20:59 定主口径）**：**唯一当前可称「通过」的数 = `2,136`**（= `normal 1,269` + `boundary 867`，有 MATLAB 对照且数值在 tol 内）；**中间档 `2,892`**（= 2,136 + 756「双方均报错」，**前提未满足**：须先实现错误 id/文案比对并裁定算术口径，未裁定前只能并列、不得作结论）；**`2,924` 为脚本原样输出，仅作对照**。不计通过：`SKIP 108` + `KNOWN-CASE 4` + `KNOWN 40` = 152，另 `WARN 152` 全部不计通过（含 abnormal 桶「TL 静默接受」94、「TL 报错但 MATLAB 接受」32、normal/boundary「双方均报错」23、`shape mismatch` 3）。**⇒ 单写「只有 20 FAIL」或单写「90.02%」都不构成通过结论。**

**分母四方核对（team-leader 2026-12-11 07:56 要求）**
1. 分母**字段名与值**：`docs\testing\toolbox-report.md` 第 29 行 `| 用例 | 3248 |`；第 39 行「分母（本轮用例数）= **3248** ⇒ 相等 ✅」。**3,248 = 3,248 ⇒ 相等，不存在缺口。**
2. **16 个 batch 的实例数**：runner 日志逐批原文 `batch 1/16 (200 cases)` … `batch 15/16 (200 cases)`、`batch 16/16 (98 cases)` ⇒ `15×200 + 98 = 3,098`（`EXPECT_N=3,098 / ACTUAL_N=3,098`）。**它不等于 3,248，差 150**：这 16 批只装**送进 MATLAB 比对的用例**（`tests\toolbox_compare.mjs` 的 `mlCases` 切片，`batch` 行长在 `4CCCD0EA:632-636`）。

   **差 150 的 id 集核对（2026-12-11 08:2x，只读静态重算，未跑 cargo / 未碰 `target`）**
   - 脚本：`F:\tl_tmp\r12\ml-idset.mjs`、`ml-idset2.mjs`（纯读 `tests\toolbox_cases\*.json` 与 `docs\testing\toolbox-report.md`）；输出 `ml-idset.out.txt` / `ml-idset2.out.txt`。
   - 口径复现（同一份 `toolbox_compare.mjs`，sha8 `4CCCD0EA`）：`caseList` 由 `category.functions[].normal|boundary|abnormal` 逐条生成 `id = <fn>-<kind>-<seq>`（`:196-236`）；`mlCandidates = caseList.filter(matlab !== false)`（`:400`）；`mlCases = mlCandidates - GRAPHICS_RE 命中`（`:398-401`，图形栈不可用剔除）。
   - 结果：`ALL_CASES EXPECT_N=3,248 / ACTUAL_N=3,248`（**与报告分母 3,248 相等**）；`ML_CASES EXPECT_N=3,098 / ACTUAL_N=3,098`（**与 16 批合计 3,098 相等**）；`NO_ML_N=150`，其构成 **`matlab:false` 94 + 图形剔除 56 = 150**（`EXPECT_N=ACTUAL_N`）。
   - **差 150 全部落在「无 MATLAB 对照」集合，机制已定（不是推断）**：这 150 例中 **108 落 `SKIP`**（与报告 SKIP 桶 108 相等，且 `SKIP ⊄ NO_ML` 的反例数 = 0 ⇒ SKIP 全部来自该集合），**32 落 `PASS`**、**10 落 `WARN`**，`108 + 32 + 10 = 150` 闭合。
   - **32 条落 PASS 是本轮的第二个度量缺陷（已定位，不属行为回归）**：`42 = 32 + 10` 全部是 `abnormal` 类、MATLAB 侧 `N/A`。机制：`:687` 默认 `let verdict = "PASS"`；abnormal 分支（`:718-728`）在 `tl.ok === false` 时**只赋 `detail`（「TensorLab 按预期报错：…」）、不赋 `verdict`**，而该 `else if (c.kind === "abnormal")` 既然命中，后面 `!tl.ok && !c.matlab ⇒ SKIP`（`:741-744`）**不再执行**（else-if 短路）⇒ 32 条停在默认 `PASS`。样例原文：`| `allmargin-abnormal-6` | abnormal | `[Gm,Pm,Wcg,Wcp]=allmargin([]);` | error: LoadMember on non-object | N/A | **PASS** | TensorLab 按预期报错：LoadMember on non-object |`。
   - **42 条 id 全集（逐条列出，`EXPECT_N=42 / ACTUAL_N=42`）**：`allmargin-abnormal-6/7`、`anova1-abnormal-6/7`、`anova2-abnormal-6/7`、`bode-abnormal-6/7`、`bodemag-abnormal-6/7`、`btri-abnormal-6/7`、`ga-abnormal-7/8`、`imnoise-abnormal-10/11/12/13`、`istft-abnormal-6/7`、`kalman-abnormal-6/7`、`kruskalwallis-abnormal-6/7`、`margin-abnormal-6/7`、`maxNumCompThreads-abnormal-6/7`、`nichols-abnormal-6/7`、`particleswarm-abnormal-7/8`、`patternsearch-abnormal-7/8`、`pspectrum-abnormal-6/7`、`pzplot-abnormal-6/7`、`simulannealbnd-abnormal-7/8`、`stft-abnormal-6/7`。
   - **「42 未解释」正式关闭（2026-12-11 08:25，team-leader 令）**：`abnormal` 里 `ML = N/A` 共 **42** 条（= `PASS 32` + `WARN 10`），**与「16 批合计 3,098 vs 分母 3,248 的差 42」数值相同**。两条**不同聚合路径**（① 批次数推导 ② 逐例 ML 列匹配）互相印证 ⇒ 差 42 = 无 MATLAB 对照的 abnormal 用例。**按 R28 记法**：同源语料、同机同版本 ⇒ **只记「两条不同聚合路径互证」，不记两个独立观测点**。
   - **对结论的影响（口径 B 必须改写）**：`PASS 2,924` 中含 **32 条无 MATLAB 参照**者 ⇒ **真正「有对照且数值通过」的上界是 2,924 − 32 = 2,892**。修正 runner 之后，PASS 数会降到 ≤2,892（32 条应转 SKIP）。**本条只报证据，不改别人的尺子**（runner 属 toolbox-lead 事务，条款草案已单列待批）。

   **同一默认值泄漏的第二个受害者：`abnormal` 且「双方均报错」（2026-12-11 08:2x 追加，team-leader 08:18:43 追问方向的反向结论）**
   - **先答「会不会把本该 FAIL 的记成 PASS」**：`tl.ok === true` 的 abnormal **不会**落默认 PASS —— 原文 `4CCCD0EA:718-721` `} else if (c.kind === "abnormal") { if (tl.ok) { verdict = "WARN"; detail = "TensorLab 接受了越界输入（未报错）"; }`。实测 `abnormal` 且 **TL 列 = ok** 共 **94** 条，桶分布 `WARN 94 / PASS 0 / KNOWN 0` ⇒ **该方向无第二个洞**。
     - **自我订正（2026-12-11 08:2x）**：我 08:20 报的「126 条」**是错的**——当时的匹配式 `\| abnormal \|.*\| ok \|` 会越过 TL 列、命中的是 **ML 列**，把「TL 报错但 MATLAB 接受」的 32 条一并算进了 `TL ok`。正确值 = **94**。`126 = 94 + 32`，两数各有归属，见下表。
   - **`abnormal` 919 条完整分桶（`EXPECT_N=919 / ACTUAL_N=919`，七块闭合）**

     | TL 列 | ML 列 | 桶 | 数量 | 判定依据 |
     |---|---|---|---:|---|
     | `error` | `error` | **PASS** | **756** | `:722-728` 只赋 `detail`、**不赋 `verdict`** ⇒ 停默认 `PASS`；`:745-748`「双方均报错 ⇒ WARN」被短路 |
     | `error` | `error` | KNOWN | 5 | `:714-717` 内核限制（K2/K21） |
     | `error` | `N/A` | **PASS** | **32** | 同上默认值泄漏；本用例**无对照** |
     | `error` | `ok` | WARN | 32 | `:724-726`「MATLAB 接受了该输入」 |
     | `ok` | `error` | WARN | 21 | `:719-721` |
     | `ok` | `N/A` | WARN | 10 | `:719-721` |
     | `ok` | `ok` | WARN | 63 | `:719-721` |
     | 合计 | | | **919** ✅ | `756+5+32+32+21+10+63 = 919` |

   - **`WARN 152` 的分解（`EXPECT_N=152 / ACTUAL_N=152`，四块闭合）**：`abnormal` 126（= 94「TL 接受了越界输入」+ 32「TL 报错但 MATLAB 接受」）+ `normal` 15（12「双方均报错」+ 3 `shape mismatch`）+ `boundary` 11（「双方均报错」）= **152**；team-leader 猜的 `126 + 26` 成立，**26 = normal 15 + boundary 11**。
   - **第二个受害者（756 条)的定性**：abnormal 用例里 `tl.ok=false` 且 `ml.ok=false` 共 761 条（PASS 756 + KNOWN 5），`:722-728` 只赋 `detail`（「TensorLab 按预期报错：<错误原文>」）、不赋 `verdict`，`:745-748` 被短路 ⇒ **这 756 条的真实含义只是「双方均拒绝」，MATLAB 的错误 id 与文案从未参与比对**，按 team-leader 08:20:59 令**不得称「通过」，只称「双方均拒绝（未比对 id/文案）」**。同一事实在 abnormal 桶记 `PASS`、在 normal/boundary 桶记 `WARN` ⇒ **口径不一致**，属反作弊里的**弱断言**。
   - **`PASS 2,924` 的完整分解 + 三个数（禁只写一个）**：`normal 1,269 + boundary 867` = **2,136**（有对照且数值通过，**唯一当前可称「通过」**）｜`abnormal 双方均报错 756`｜`abnormal 无对照 32`；`1,269+867+756+32 = 2,924` ✅。
     - **主口径 = `2,136`**（严格档）；**中间档 = `2,892`**（= 2,136 + 756，**前提未满足**：须先实现 id/文案比对并裁定「双方均报错算不算通过」，未裁定前**只能并列展示、不得作结论**）；**`2,924` = 脚本原样输出，仅作对照**。
   - **处置**：`:687` 默认 `"PASS"` + `:722-728` 缺 `verdict` + `:745-748` 短路 = **同一根因三处**，并为一张单交**用户批**后才许动 runner；本报告只作证据，**不改 runner**。
3. **458 的集合定义**：报告第 10 行原句「范围：`toolbox/` 下全部公开 m 函数（不含 RunMat 内置函数）」：即 **`toolbox\` 目录下有对拍用例的公开 m 函数集合**，与「2,213 唯一函数名」（含 RunMat 内置等）**不是同一集合**；筛选规则落点为 `tests\toolbox_cases\*.json` 的键（每个函数 3 正常 / 2 临界 / 2 异常，报告第 11 行）。
4. 3,248 与 3,248 相等 ⇒ **不编「逐桶去向分析」**。

**FAIL 20 明细（runner 判定原值，按函数分列，一条不改）**

| 函数 | FAIL 用例数 | 用例 id | 差异摘录 |
|---|---|---|---|
| `zp2ss` | 4 | `zp2ss-normal-1/2/3`、`zp2ss-boundary-5` | `A2: abs=3.551e+0 rel=7.101e-1` 等（A2/C2 系统性偏） |
| `acot`/`acotd`/`acoth`/`atand` | 4 | `acot-normal-3`、`acotd-normal-3`、`acoth-boundary-4`、`atand-boundary-6` | `abs=3.142e+0 rel=1.888e+0` / `abs=1.800e+2`（复数分支/单位分支） |
| **`lastwarn`** | **6** | `lastwarn-normal-1/2/3/4`、`lastwarn-boundary-5/6` | `y: abs=1.000e+0 rel=1.000e+0`（`numel`/`isempty`/`class` 全反）；`normal-4` `abs=8.000e+0` |
| `fmincon` | 1 | `fmincon-boundary-5` | 见报告 `fmincon` 段 |
| `lsqlin` | 1 | `lsqlin-boundary-5` | 见报告 `lsqlin` 段 |
| `glmfit` | 4 | `glmfit-normal-1/2/3`、`glmfit-boundary-5` | 见报告 `glmfit` 段 |

> **`lastwarn` 的 6 条即 team-leader 06:41 定性的那族缺陷**（`Value::String` ⇒ 1×1 string ⇒ `numel('')=1 / isempty('')=false / class=string`；`lastwarn.rs:203-207`），**按令记「已定位缺陷，r13 窗修复」，一条不降级**。
> **其余 14 条（`zp2ss` 4 / `acot*` 4 / `glmfit` 4 / `fmincon` 1 / `lsqlin` 1）本单不给归因**：**r11 没有可对照的全量对拍记录**（`REPORT-R11.md` 只含 imag 18 格 + guard + 3 条并置形式，**无八桶**），故「是否 r12 新引入」**未验证**。可用的最近归档是 `target\toolbox-tests\toolbox-report.prev.md`（55,800 B，2026-12-09 21:53），但其为 **252 用例**的子集运行，**规模不同、不可逐桶对照** ⇒ 记为「**无基线可比，未判定归属**」，不写成「回退」也不写成「无变化」。

### 2.3 18 格验收矩阵 + 4 格 guard 在 r12 上复跑

单批跑完全部 18 格（`RUN-PROBES.ps1 -Exe <r12 冻结件> -Tag r12`，`run <case>.m -TimeoutMs 90000`，18 格 `exit=0` 全绿），机检 `CHECK18.ps1 -Mode check -Tag r12`：

```
SUMMARY tag=r12 total=18 pass=18 fail_or_error=0
GUARD_SUMMARY tag=r12 fail=0
```

**重点 4 格（改前/改后与 MATLAB 真值一致，逐条原样）**

| 格 | r12 实测 | 机检判读 |
|---|---|---|
| `i01` `[1 -2i]` | 46 B | `PASS shaTable=647310273769d07e… shaNow=daa342250399df7b… matches MATLAB truth` |
| `i05` `[1 -2i 3]` | 54 B | `PASS shaTable=fbbdd284a4e7ef8a… shaNow=59d33ee9ae24fb70… matches MATLAB truth` |
| `i08` `{1 -2i}` | 44 B | `PASS shaTable=77c99c2198d48cb0… shaNow=4eb7964bcfd6e267… matches MATLAB truth` |
| `n01` `[a -2i]` | 46 B | `PASS shaTable=cc2048a2f7688496… shaNow=2bcc60a1e381dbac… matches MATLAB truth` |

其余 14 格判读均为 `sha identical`（与 EXPECT 表逐字节一致）。4 格 guard（`g1`–`g4`，矩阵外间距语义**零外溢**）：`outB = 5 / 5 / 7 / 21`，`GUARD g1..g4 PASS sha identical`。

> 说明：`shaTable ≠ shaNow` 的三格（`i01/i05/i08/n01`）**不是回归** —— 机床登记的是「旧值 sha」，判据是**数值等于 MATLAB 真值**；`CHECK18.ps1` 把这两类判读分别打印（`matches MATLAB truth` / `sha identical`），本轮两者都判 PASS。
> 一处过程瑕疵（如实记）：首次 `-Mode check` 因 guard 的 `g*.r12.out.bin` 尚未生成而报 `GUARD … ERROR missing`、`GUARD_SUMMARY fail=4`，补跑 guard 4 格后 `fail=0` —— **属取件命名时序，不是回归**（与 `REPORT-R11.md §4` 同型）。

### 2.4 三端抽验

| 端 | 结果 | 备注 |
|---|---|---|
| CLI | **3/3 通过** | ①`--version` → `TensorLab 0.7.0 (kernel: RunMat 0.6.2)`，`exit=0`；②`x = 1 + 1; disp(x)` → `2`，`exit=0`；③`a = [1 2 3]; disp(size(a)); disp(sum(a))` → `1 3` / `6`，`exit=0`。全部用 r12 冻结副本。 |
| MCP | **未验证** | `target\debug\tl-mcp-server.exe` 现采 mtime **`2026-12-09 01:11:06`**，**早于 r12（06:35:48）两天**，不是 r12 的产物；拿它抽验不能作为 r12 的 MCP 证据。⇒ 记 **未验证**，不记通过。 |
| 桌面端 | **未验证** | `target\debug\tensorlab-desktop.exe` mtime `2026-12-07 03:36:32`，非 r12 产物；GUI 需真浏览器/真进程，本单不展开。 |

### 2.5 源侧改动复采：**两个时刻、两个真值**（按 team-leader 07:01 的三行格式）

```
06:38:20 采得 0（来源=本次采样，含义=r12 窗关后即刻快照）
06:57 采得 2（来源=platform 复采，含义=r13 编辑中）
成因=numeric 改 lastwarn.rs 06:44:03 / runtime rename expr.rs 06:52:00
```

- 明细（cut `2026-12-11 05:46:10`，三处 `EXPECT_RS_TOTAL>0` 均成立）：`runmat-runtime\src` 共 1,102 个 `.rs` → `ACTUAL_N(changed)=1`：`…\src\builtins\diagnostics\lastwarn.rs`，mtime `06:44:03`；`runmat-parser\src` 共 13 个 → `ACTUAL_N=1`：`…\src\parser\expr.rs`，mtime `06:52:00`；`crates\**` 共 37 个 → `ACTUAL_N=0`。
- **两种写法本文明文禁止**：①把 06:57 的 `2` 写成「推翻」06:38:20 的 `0`；②把 `0` 写成「现仍为 0」。**两次都是各自时刻的真值**，中间确实发生了两次编辑。
- 后果：r12 冻结件**未被重编**（mtime 仍 `06:35:48.521`），但**源树已不是 r12 那棵树**。

### 2.6 门禁的效力边界（写成可判定的一句，防以后被拿当绿）

> **「本次 `cargo test` 的源码树在运行期间被修改过两次（`lastwarn.rs` 06:44:03 / `expr.rs` 06:52:00），故其结论的适用范围仅限『执行时刻的磁盘内容』，不得标注为任何 exe 版本的门禁结果。」**

配套事实：`cargo test`（PID 16108，`06:44:22` 起）与 `TL_BUILD_R13` 的 `cargo build`（PID 14780，`06:59:17` 起）**共用同一个 `target\` build directory lock**，后者落到 `Blocking waiting for file lock`。可证等待区间：`t_lock_wait_start=06:59:17.485`（毫秒值转引 numeric）→ `t_observe=07:04:37.171`（此刻 14780 已结束）⇒ **下界 ≈ 2 min 28 s、上界 ≤ 5 min 19 s**；不推导更长时长。该工程事实已按 Leader 令记入 `docs\kernel-notes.md` **坑 103**（不占缺陷号）：起跑前置检查是 `Get-Process cargo,rustup,rustc` **为空**，不是只看 `tensorlab.exe`。

### 2.7 顺带落库（不属本单验收，但由本单过程产生）

| 文件 | 写入 | 现态（现采） |
|---|---|---|
| `docs\gaps.md` | K89 三处（族 a 不符处订正行 / runtime 第二独立观测点 / Leader 06:29 降级要求撤回留痕） | **287,248 B / LF 1,245 / CR 1,245 / BARE_LF 0 / 无 BOM / `4F653F3033B0F00B97E1E5F3F5902BE162C7A84E49A3867BE4CF428542E0AE54`** |
| `docs\review\2026-12-09-final-regate\META-RULES.md` | **R25.1**（Leader 第 9 次「已有判别证据后又要求降级」）＋ **R25.2**（自洽抵消：第四形态）＋ **R25.2 实证段**（往返态通过 vs 原始态 P1/P6 翻转，结论「往返一致 ≠ 与规范一致，只有外部真值能破」） | **89,282 B / LF 744 / CR 744 / BARE_LF 0 / 无 BOM / `2B1CB4A4C703B7DAF10CB1DBA574D94B1C8708A8995BED8BEA774A3F8473CCC9`** |
| `docs\kernel-notes.md` | **坑 103**（cargo 与构建窗共用 `target` 锁） | **248,577 B / LF 1,574 / CR 0 / BARE_LF 1,574 / 无 BOM / `763C7D1F287D9508AF3F49993AD51DD4FE6AF24AF51738E44B0A734E8DBB1CCE`** |

三次写入均先落**真字节快照**（`provenance\gaps.md.BASE-before-K89land.20261211-063236`、`META-RULES.md.BASE-before-R25.20261211-065224`、`META-RULES.md.BASE-before-R252ev.20261211-071038`、`kernel-notes.md.BASE-before-pit103.20261211-071038`，`SNAPSHOT_Same()=True`），插入/追加均给 `A_LEN=B_LEN` 与 `SAME=True / FIRST_DIFF=-1`。

---

## 3. 风险与阻塞

1. **【高】门禁不能当 r12 绿**：源树在门禁运行期间被 r13 编辑两次（§2.6），故本单只能交「当前树门禁」。**影响**：r12 的 `cargo test`/`layers`/`fmt` 三个门禁事实**在本单内没有得到独立确认**。**建议**：r13 窗（`R13-b` 干净重跑）关窗后，对**与 r12 同源的对照点**再跑一次三门禁，或在 r13 报告里明确「r13 门禁」并以此代替。
2. **【中】5 格翻转 + A1/A2 文案变化（Leader 06:41 已定性，本单不作缺陷新判）**：`N1/N2/N3/B1/B2` 由「`lastwarn` 返回 `Value::String` ⇒ 1×1 string ⇒ `numel('')=1 / isempty('')=false / class=string`」导致（`lastwarn.rs:203-207`，toolbox-lead 定位）；`P1/P6` 字段颠倒（`warning.rs:353,1115` 元组序 vs `lastwarn.rs:200` 解包序），**`P4` 因 set→get 两错相抵而假通过**；`A1/A2` MSGLINE 69→52 B、68→51 B，`EXIT=1` 与 identifier 不变。出处：`R12-WINDOW-CLOSE-PROBE-REPORT.md`（7,759 B / LF 126 / `387E26A4D812D4F58287242F886706CD00965B05B41BB4CC551F239353274844` / 06:41:02）＋ `docs\review\2026-12-11-l2-l7-lastwarn-wire\REPORT-LASTWARN-R12.md`（**43,068 B / `1484A898B7B9F06F59AFB508B2F84598D10F3DC8D5FB1A5DEEF1EA9CC81C95F0` / LF 507 / CR 0 / LONE_CR 0 / 无 BOM / mtime `2026-12-11T07:25:08.4078951`**，toolbox-lead 非当事人验收 **NO-GO**；其 §14.2 后插一行订正 L503 — 202 B / `4D302BE7…`，指向 `R12-ERRATA-46MIN.md` = 3,537 B / `E242549A1231E9645170347B48D5C4E195412B97313AA4B612A42C3CEEB4C8D1` / LF 53 / 07:10:19。**旧值 37,047 B / `84DC7BFE…` 与 42,006 B / `E72A8848…` 均已作废、不再引用**）。**处置**：全部记「已定位缺陷，r13 窗修复」，**不降级任何 FAIL、不漏判 abnormal 桶**。
3. **【中】`KNOWN-CASE` 与 `SKIP` 不得计入通过**（口径 B）；本单若出现 `0 FAIL` 也必须同时给 `PASS` 与 `SKIP/KNOWN-CASE` 数。
4. **【低】MCP / 桌面端未验证**：无 r12 对应二进制（§2.4）。

---

## 3.5 取证脚本自身缺陷（**自报**，供后来人复用同一脚本时避免重踩）

写 `docs\kernel-notes.md`（坑 104/105/106/109/110 + 坑 100/98 两条附注）的脚本 `docs\review\2026-12-11-case-exempt6-impact\offline-red\append_pits104_110.ps1` 在**同一轮里自己出过两次错**，两次都记在这里，理由：**下次谁复用这个脚本，就会重复踩同一个坑**。

### 3.5.1 缺陷一：prefix 判定过粗 ⇒ 写在断言里被拦下（**未写入，零副作用**）

- **现象原文**：`NEW_SECTIONS|EXPECT_N=5|ACTUAL_N_regex=5|ACTUAL_N_prefix=6` → `ABORT_NEW_SECTIONS EXPECT=5 GOT_A=5 GOT_B=6`。
- **根因**：第二路判定用 `$_.StartsWith('### 坑 1')`，而**附注标题 `### 坑 100 附注（…` 也以 `### 坑 1` 开头** ⇒ 把 1 条附注误计成 1 条新坑。两路口径**不是同一集合**。
- **后果**：脚本在**写盘之前** ABORT ⇒ 复核 PRE 仍为 `248,577 B / 763C7D1F…`、`Test-Path *.part` = False ⇒ **零副作用**。
- **改法**：第二路改为「5 个**精确标题**（`### 坑 104：` … `### 坑 110：`）各出现**恰好 1 次**」，逐条打印 `OCCURRENCES`。
- **教训（可复用）**：`StartsWith` 一类**前缀判定**天然会把「同前缀的更长子标题」算进来；计数前先确认「候选集合」两侧同源。

### 3.5.2 缺陷二：写后自检拿「整文件计数」比「片段计数」 ⇒ 口径混用导致假 ABORT

- **现象原文**：`LIVE_HEADINGS|PIT_1xx=6|ANNEX=2|CITED=7` 与 `READBACK_SAME_AS_WRITTEN=False` → `ABORT_LIVE_READBACK`。
- **根因**：`LIVE_*` 是**整文件**计数（其中 `### 坑 103：` 在追加前就存在），却拿去与**片段**计数（5）直接相等比较 ⇒ 6 ≠ 5，误判失败。**数据本身没有问题**：同一份输出里 `APPEND_ONLY|Same=True|FIRST_DIFF=-1|APPENDED=8,959`、`TAIL|BYTES=8,959|SHA256=EA31875B…|Same_as_FRAGMENT=True`、`MTIME_ADVANCED=True` 三项已先证成。
- **改法（实际执行的复核）**：改用**同一集合的分母**——`EXPECT_N = 基线 + 片段`，得 `PIT 6 = 1 + 5`、`ANNEX 2 = 0 + 2`、`CITED 7 = 0 + 7`，并逐条断言 `104/105/106/109/110` 各 `OCCURRENCES=1`（证明**没有重复追加**）、`坑 103/100/98` 原条目仍在；复核脚本 `verify_pits104_110.ps1`，输出 `RESULT=PASS`。
- **教训（= R17 的正面写法）**：**分子与分母必须来自同一集合**；「整文件」「片段」「本次运行」三种集合不可互相代替。判定必须写成 `EXPECT_N = f(同一集合)` 而非手写常量，且**失败时先怀疑口径、再怀疑数据**。

#### 3.5.2.1 `READBACK_SAME_AS_WRITTEN` 这个 flag 名与实际实现**不符**（第三处自错，必须写清，否则后人会误判「这轮写坏了」）

- **该 flag 不是字节比较**。原文行（`append_pits104_110.ps1`，行号为该脚本现态）：
  - `:140` `$Live1 = [regex]::Matches($LiveText, ('(?m)' + $RE_PIT)).Count`
  - `:141` `$Live2 = [regex]::Matches($LiveText, ('(?m)' + $RE_ANNEX)).Count`
  - `:142` `$Live3 = [regex]::Matches($LiveText, ('(?m)' + $RE_CITED)).Count`
  - `:143` `'LIVE_HEADINGS|PIT_1xx=' + $Live1 + '|ANNEX=' + $Live2 + '|CITED=' + $Live3`
  - `:144` `'READBACK_SAME_AS_WRITTEN=' + ($Live1 -eq $NewA -and $Live2 -eq $AnnA -and $Live3 -eq $CitA)`
  - `:145` `if (-not ($Live1 -eq $NewA -and $Live2 -eq $AnnA -and $Live3 -eq $CitA)) { throw 'ABORT_LIVE_READBACK' }`
- **两侧到底是什么**：左边 `$Live1/$Live2/$Live3` = **写盘后整份文件**里「坑标题 / 附注标题 / 被引原行」的**条数**；右边 `$NewA/$AnnA/$CitA` = **本次片段**里同样三种标题的**条数**。⇒ **`False` 的含义是「两个不同集合的条数不相等」（6 vs 5），不含任何字节比较成分，不能推出「写盘出错」。**
- **真正的字节级证明在别处，且已通过**：`POST_EXPECT_BYTES=257,536 / ACTUAL_N=257,536`、`APPEND_ONLY|Same=True|FIRST_DIFF=-1|APPENDED=8,959`、`TAIL|BYTES=8,959|SHA256=EA31875B…|Same_as_FRAGMENT=True`、`MTIME_ADVANCED=True`。**其中 `Same_as_FRAGMENT=True` 才是「读回字节 == 打算写入的字节」那条断言**。
- **命名缺陷（要改的地方）**：该 flag 应叫 `HEADING_COUNT_SAME_ACROSS_DIFFERENT_SETS`；名叫 `SAME_AS_WRITTEN` 会让人读成字节比较，属**名实不符**——这是本脚本第三处自错，与 3.5.2 同一处断言。
- **给后来人的一句话**：见到 `READBACK_SAME_AS_WRITTEN=False` **先看它比的是什么**；本脚本里它比的是「整文件条数 vs 片段条数」，**不是**「读回字节 vs 预期字节」。

### 3.5.3 写前快照（**绝对路径，可逐字打开复核**）

- `F:\软件开发\TensorLab\docs\review\2026-12-11-ruler-tracking-audit\ruler-backup\provenance\kernel-notes.md.BASE-before-pit104-110.20261211-083312`
- 三元组：**248,577 B / `763C7D1F287D9508AF3F49993AD51DD4FE6AF24AF51738E44B0A734E8DBB1CCE` / LF 1,574 / CR 0 / 无 BOM / mtime 08:33:13.614**；首行原文 `# RunMat 0.6.2 内核嵌入笔记`；与 PRE 态 `Same_as_PRE=True`。
- 同目录另有：`kernel-notes.md.BASE-before-pit103.20261211-071038`（246,828 / `24B1459B…`）、`kernel-notes.md.BASE-before-pit102.20261211-061926`（243,250 / `57032017…`）、两份 `STATE.*`（246,828 / 同 `24B1459B…`）。
- **注**：该目录在 `…\2026-12-11-ruler-tracking-audit\ruler-backup\provenance\`，**不在** `…\2026-12-11-case-exempt6-impact\` 下 —— 按后者拼路径必然 `PathNotFound`。

## 4. 结论

**NO-GO** —— 三条独立理由，缺一不可：

1. **对拍有 20 条 FAIL，且其中 6 条属 r12 自身改动引入**（`lastwarn-normal-1/2/3/4`、`lastwarn-boundary-5/6`），已定位到 `lastwarn.rs:203-207`，**按令不降级**。其余 14 条（`zp2ss` 4 / `acot*` 4 / `glmfit` 4 / `fmincon` 1 / `lsqlin` 1）**无 r11 全量基线可比，归属未判定**。
2. **三门禁全部不可用**：`cargo test` 中止于编译期（`os error 1455`，未进入测试执行，不产生任何 PASS/FAIL 计数）；`cargo xtask -- layers` 因与被掐进程同批而 `EXIT=-1`、无输出（无效）；`cargo fmt --all --check` 在**当前树**上 `EXIT=1`（`crates\tl-kernel\tests\roots_cubic.rs`）。⇒ **本单不能给出 r12 的门禁结论**。
3. **行为面零回归只覆盖一个点**：18 格并置矩阵 `18/18 PASS`、4 格 guard `fail=0`、CLI 三例 `exit=0`，这只说明 **imag 那条修复在 r12 上未回退**，**不覆盖** `lastwarn` / `warning` / 其余 19 条 FAIL 所在面。

**可以说的正面结论（不加码）**：r12 在 imag 并置这一条上的行为与 r11 一致且对齐 MATLAB 真值（`i01/i05/i08/n01` 逐格 `matches MATLAB truth`，矩阵外间距语义 `sha identical`）。
**不可以说的**：r12「门禁全绿」「对拍无回归」「可以发版」——三条本单都没有证据支持。

## 3.6 内核笔记第二批入表：坑 111 / 112 / 113（另起一组账，不与 104–110 那组合并）

本节记录 `docs\kernel-notes.md` 的**第二次**本轮编辑（team-leader 2026-12-11T08:41:24 给条款并令「一次写 111+112+113、一份 PRE 快照、一组三元组」）。

- **写入方式**：纯追加文末；PRE 快照四步法（临时件 → 自检 bytes+sha → 刷 mtime → rename），任一步失败即 `ABORT`；旧条目 103/104/105/106/109/110 全部仍在且各出现 1 次。
- **PRE 快照（绝对路径）**：`F:\软件开发\TensorLab\docs\review\2026-12-11-ruler-tracking-audit\ruler-backup\provenance\kernel-notes.md.BASE-before-pit111-113.20261211-084456` = **257,536 B / `F0CF510CF8371DB85FA79E4D3C9962FD1B1657F5FEA131A734AE2F413E347A47` / LF 1,639 / CR 0 / 无 BOM / mtime 08:44:57.416**。
- **写后态**：**262,691 B / `5136C4B9BD0D3C456C3CF988A9683B0C908E0979F6B33F397C96A2EFEAE0BBF5` / LF 1,676 / CR 0 / BARE_LF 1,676 / 无 BOM / mtime 08:44:57.875**；`APPENDED_BYTES=5,155`。
- **append-only 字节证据（R22，两个独立程序各算一遍）**：
  - 写脚本自检：`PREFIX_BYTES_EQUAL_TO_PRE|Same=True|PRE_LEN=257,536|FIRST_DIFF=-1`；`TAIL_BYTES_EQUAL_TO_FRAGMENT|Same=True|FRAG_BYTES=5,155|TAIL_BYTES=5,155|FIRST_DIFF=-1|TAIL_SHA256=ECE441DC…`；`MTIME_ADVANCED=True|PRE=08:33:14.401|POST=08:44:57.875`。
  - 独立复核脚本：`PREFIX_BYTES_EQUAL_TO_SNAPSHOT|Same=True|FIRST_DIFF=-1`；`TAIL_BYTES_EQUAL_TO_FRAGMENT|Same=True|FIRST_DIFF=-1`；`APPEND_ONLY_VERDICT=HOLDS`。
- **R17 断言（分子分母同集合，数字全部脚本派生）**：

| 断言 | EXPECT_N | ACTUAL_N | 分母构成 |
|---|---|---|---|
| 坑标题（`^### 坑 \d{3}`，regex 法） | 13 | 13 | 快照 10 + 片段 3 |
| 坑标题（行首前缀法，含 1–2 位坑号） | 83 | 83 | 快照 80 + 片段 3 |
| 被引原文行（`- 原行 N`） | 18 | 18 | 快照 7 + 片段 11 |
| 九条坑号各出现 1 次 | 9 | 9 | 103/104/105/106/109/110/111/112/113 |
| `SELF_METRIC_GUARD`（片段内搜写后 sha / 写后 bytes） | 0 / 0 | 0 / 0 | 片段全文 |

- **13 与 83 不是矛盾**：本文件坑号有 1–2 位（如 `### 坑 38：`）与 3 位两种写法，`\d{3}` 只命中 3 位 = 13，行首前缀法命中全部 = 83；两条各自与自己的分母同集合，故都成立。**13 不得被引用为「标题总数」**。
- **与坑 38 的关系**：坑 38 记的是「`(Get-Content).Count` 会**丢行**」，坑 111 补的是**混合 EOL（cmd 的 `echo` 写 CRLF、cargo 只写 LF）导致切分口径本身失效**——同向、不同机制，**不合并**。
- **111 的现场数（我自己复采）**：`F:\tl_tmp\r13\build-r13b.log` 08:42:13.521 = **5,093 B / LF 94 / CR 4**，4 个 CRLF 全是 cmd `echo` 行（`LOG_MODE=FRESH ` / `==== START … ====` / `CARGO_ABS=` / `CWD=`）；team-leader 08:23:36 采得 2,100 B / LF 38 / CR 4（同一文件在增长，历史值）。采读时该文件正被 cargo 持有，`ReadAllBytes` 抛 `IOException` ⇒ 只能共享读（坑 106）。
- **三条坑的等级**：111 与 112 已在成员现场造成**作废重采**（112 更会把排查方向带偏成「真值不一致」）；113 属**静默反转型**——不红门、只反结论，故判「比一次红门更难发现」。
- **本批三份产物各自一组三元组（禁合并）**：

| 产物 | 绝对路径 | BYTES | SHA256 | LF | CR | BOM | 读数时刻 |
|---|---|---|---|---|---|---|---|
| 追加片段 | `F:\软件开发\TensorLab\docs\review\2026-12-11-case-exempt6-impact\offline-red\_pit111-113-append.txt` | 5,155 | `ECE441DCB98C3F55EC723387858B75D69880A65857E571DF89917AC41E664797` | 37 | 0 | 无 | 08:45:30 |
| 写脚本 | `…\offline-red\append_pits111_113.ps1` | 7,319 | `38732BA1F4D74EC27C9169DE039D0964E14982005DD3EF4E180EE0FA410867C1` | — | — | 无 | 08:45:30 |
| 验证脚本 | `…\offline-red\verify_pits111_113.ps1` | 5,218 | `AF3AFD0F201D7AA4418439FD0F99584B650D26486F349825DBE6817FF67B1325` | — | — | 无 | 08:45:30 |
| 写脚本输出 | `F:\tl_tmp\r12\pit111-113-append.out.txt` | 1,857 | `A91CFCD46412D43C11D17B4E8D7C1D2CD41B2BBB606AC3A14F283CDF05559A19` | 24 | 24 | 无 | 08:45:24 |
| 验证输出 | `F:\tl_tmp\r12\verify-pits111-113.out.txt` | 1,197 | `0026C197617395C0D115610CB5F4B5C14B56003A379FCE1DF5E11BDB472F0782` | 22 | 22 | 无 | 08:45:24 |

- **两个脚本 `NONASCII=0`**（CJK 全由码点构造：`[char]0x5751` 等），符合坑 100 的规避要求。
- **本报告的自身三元组不写进本报告正文**（活文件自指无解）——只在对外消息里报，见交接记录。


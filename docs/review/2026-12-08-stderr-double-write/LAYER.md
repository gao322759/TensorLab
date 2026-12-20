# LAYER.md —— stderr 双写的层归属 + 对字节比对的影响

> 单号：`TL-L5-ERR-DOUBLE-WRITE-LAYER`（owner = platform-eng-lead，**非当事人**：本单不属 tl-cli / tl-interpreter 任何一方）
> 上游：`TL-L5-ERR-STDERR-DOUBLE-WRITE`（completed，toolbox-lead）
> 生成时刻：2026-12-08 22:3x（+08:00）
> 范围：只回答 Q2（层归属，含 Leader 22:26 追加的四问）与 Q4（比对影响）。**不动源码、不改断言、不跑 cargo、不改尺子。**

---

## 0. 结论摘要

| 问题 | 结论 | 级别 |
|---|---|---|
| **Q2 双写在哪两层** | 两处打印**都在同一个文件** `apps\tl-cli\src\main.rs` 里，属 **L8 应用门面（CLI 出口层）内部重复**，**不在 L5/runtime** | **直接证据** |
| Q2-① 为何脚本 2 次、超时/REPL 各 1 次 | 子命令都走「`print_report`(①) + 单独 `eprintln`(②)」两段；超时被 `exit(124)` 短路②；REPL 只走① | **直接证据（源码 + 实测双向）** |
| Q2-② 超时两行谁先 | **先 ①**（`print_report`，文本 = `report.error.message`），**后**超时专用文案（`exit_on_timeout`） | **直接证据（源码定序）** |
| Q2-③ REPL 的 `[VM]` 为何"前置" | 不是前置：`[VM]` 行数 = **被求值的行数**；"前置"那个是**上一行成功求值**产生的，**是该格属性、非路径属性**（与 Leader 修正口径一致） | **直接证据（实测 4 格）** |
| Q2-④ 次序是否翻转 | **不翻转**。`print_report` 内部恒定 `Error → Warning → [VM]`；看似"VM 在 Error 前"必是**上一行的 VM** | **直接证据（源码 :496-504 恒定序）** |
| **Q4 `adversarial.rs` 会否假失败** | **不会**（走库 `run_file`，不 spawn CLI；断言读 `report.error.message`） | **直接证据** |
| **Q4 `toolbox_compare.mjs` 会否假失败** | **当前不会**（`parseOutput` 只认 6 个标记前缀、无 else 兜底，`Error:`/`[VM]` 被丢弃；双写不改 exit code） | **直接证据**，含一条**风险提示** |

---

## 1. 证据基座（冻结副本三元组，单列）

**本报告全部实测只用 `2A1078CE`**（Leader 硬线②：不含 V2 终版 `C6BAF980…`）：

| 对象 | mtime | bytes | sha256 |
|---|---|---|---|
| `target\artifacts\tensorlab-index-overrun-2a1078ce-20261208-195823.exe` | 2026-12-08 19:58:23.460 | 180,771,328 | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| 复制到 `C:\tl-dw\tl-2A1078CE.exe`（为避开中文路径被 cmd 按 GBK 解析） | 同上 | 180,771,328 | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |

**`IDENTICAL=True`**（逐字节相同，复制未改变内容；复制只为让 cmd 重定向命令全 ASCII）。
**未使用** `target\debug\` 下任何 exe。

---

## 2. 事实（实测）

### F1. 路径矩阵：我的独立 6 格实测

运行方式：`cmd.exe /c <内联 .cmd>` + `> out 2> err`（cmd 字节级重定向），exit 取 `Start-Process` 的 `ExitCode`。
`errB` 与 `MASK_SHA` 见 §2.3；`核心串次数` 按**消息核心串**计数，不用 `Error` 关键词（Leader 硬线①）。

| tag | 命令 / stdin | exit | outB | **errB** | err 原文（逐行） | 核心串次数 |
|---|---|---:|---:|---|---|---:|
| `DW_RUN` | `run err1.m`（`x = 1 +;`） | **1** | 0 | **164** | `Error: Syntax error at position 7: …` / `[VM 2.2 ms]` / `Error: Syntax error at position 7: …` | **2** |
| `DW_SNAPSHOT` | `snapshot snap.bin err1.m` | **1** | 0 | **164** | 同上结构（`[VM 2.6 ms]`） | **2** |
| `DW_REPL_OK` | stdin `1+1\nexit\n` | **0** | 87 | **13** | `[VM 53.0 ms]` | 0 |
| `DW_REPL_ERR1` | stdin `error('boom_repl')\n` | **1** | 80 | **134** | `Error (line 1): boom_repl` / `[VM 51.0 ms]` / `Error: 1 REPL line(s) failed …` | **1** |
| `DW_REPL_3L` | stdin `1+1\nerror('boom_repl')\nexit\n` | **1** | 90 | **147** | `[VM 70.0 ms]` / `Error (line 1): boom_repl` / `[VM 78.0 ms]` / `Error: 1 REPL line(s) failed …` | **1** |
| `DW_REPL_Y` | stdin `y = 2;\nboom_repl\n` | **1** | 83 | **158** | `[VM 71.0 ms]` / `Error: undefined variable 'boom_repl'` / `[VM 0.4 ms]` / `Error: 1 REPL line(s) failed …` | **1** |

**新增事实（上游未覆盖）**：`snapshot` 子命令**也双写**（errB=164、核心串 2 次）⇒ ② 不是 `run_script` 独有，而是**三个 `*script` 子命令同构**。

### F2. 与上游三格做 mask 后逐字节对照（独立复现）

mask 规则：`\[VM [0-9.]+ ms\]` → `[VM MASKED]`；sha256 对 mask 后 UTF-8 字节计算。

| 上游 raw | 上游 bytes / maskSHA | 我的文件 | 我的 bytes / maskSHA | MASK_IDENTICAL |
|---|---|---|---|---|
| `raw\Q1_E7A_REPL_OK2.TL.err.bin` | 13 / `667CC3116631…9250BB`* | `DW_REPL_OK.err.bin` | 13 / `667CC311…9250BB` | **True** |
| `raw\Q1_E7C_REPL_ERR1.TL.err.bin` | 134 / `9BEF4D53A6AE…33AE219` | `DW_REPL_ERR1.err.bin` | 134 / `9BEF4D53…33AE219` | **True** |
| `raw\Q1_E7_REPL.TL.err.bin` | 148 / `12103994EA44…FC0D9217` | `DW_REPL_3L.err.bin` | **147** / `12103994…FC0D9217` | **True** |

\* 全 64 位：`667CC311661BF06E7C7BC31D8C96D9CC26BAB22CA031906A9D572652519250BB`。
**stdin 字节亦完全一致**：上游 `probes\repl_a_two_lines_ok.txt` = 9 B `1+1\nexit\n`；`repl_c_one_line_err.txt` = 19 B `error('boom_repl')\n`；`repl_input.txt` = 28 B `1+1\nerror('boom_repl')\nexit\n` —— **与我三份 stdin 逐字节相同**（LF 换行）。
⇒ 第 3 组 148 vs 147 的 1 字节差**仅来自 `[VM n ms]` 数值位数**（mask 后 sha 相同），不是结构差异。

### F3. 源码：打印点只有两处（含 3 处同构冗余）

`apps\tl-cli\src\main.rs`（只读，未改动）：

```rust
// :178 run_script
    print_report(&report);                 // :184  → ①
    exit_on_timeout(timed_out, timeout);   // :185  → 超时在此 exit(124)，② 不可达
    if let Some(err) = &report.error {     // :186
        eprintln!("Error{line}: {}", err.message);   // :188  → ②
        std::process::exit(1);
    }

// :195 run_then_snapshot  → 同构：:200 ① / :202-206 ②
// :218 resume_and_run     → 同构：:230 ① / :232-236 ②

// :469 print_report
    print!("{out}");                       // :495  stdout（Output/Error 事件）
    if let Some(err) = &report.error {     // :496
        eprintln!("Error{line}: {}", err.message);   // :498  → ①
    }
    for w in &report.warnings { … }        // :500-502
    eprintln!("[{tier} {:.1} ms]", …);     // :504  → [VM]
```

`print_report` 调用点全集（grep 结果）：`:36`(run) / `:46`(snapshot) / `:56`(resume) / **`:434`(REPL)**。
REPL 分支 `:426-435` 对 `CommandResult::Report(r)` **只调 `print_report(&r)`**，**没有** ②；另有两条**不同文本**的 `eprintln`：`:418`（行超时）、`:439`（会话级"N REPL line(s) failed"）。

---

## 3. Q2 结论：层归属（逐条回答 Leader 四问）

### Q2 主结论

**双写 = L8 CLI（`apps\tl-cli\src\main.rs`）同一个文件里两个打印点各打一次**，即**应用门面出口层的重复打印**。
**不是** L5/runtime 层重复产出错误事件 —— 反证有三条：

1. **stdout 为 0 字节**（`DW_RUN`/`DW_SNAPSHOT` 的 `outB=0`）。若 runtime 产了两次 `StreamEntryPayload::Error` 事件，`print_report` 的 `out` 会非空（:486-491 会把它拼进 stdout）。
2. **REPL 只有 1 次**。REPL 与脚本共用同一个 `print_report`（即共用 ①、也共用 runtime 的事件流）⇒ 若重复在 runtime，REPL 也该 2 次。它没有 ⇒ 重复**只在** ② 这个脚本专属点。
3. **超时只有 1 次**。同一 `print_report` 已打出 ①，② 被 `exit(124)` 短路 ⇒ 次数差完全由**控制流**解释，不需要 runtime 参与。

⇒ 归口：**L8 应用门面（app-ide 域）**，具体是「子命令层重复打印了 `report.error`」，修法属 L8，**不涉及 L5/runtime**。本报告不提出修法（不在本单范围）。

### Q2-① 为何脚本 2 次、超时 / REPL 各 1 次

| 路径 | ① `print_report` | ② `run_script` 尾部 | `exit_on_timeout` | 核心串次数 |
|---|---|---|---|---|
| 脚本普通错误 | ✅ 打印 | ✅ 打印 → `exit(1)` | 不触发 | **2** |
| 脚本超时 | ✅ 打印 | ❌ **被 `exit(124)` 短路** | ✅ 打印**另一行文本** | **1**（另一行不同） |
| REPL（非交互） | ✅ 打印（`:434`） | ❌ 该函数根本没被调 | 不触发 | **1**（+ 会话级另一行） |
| snapshot | ✅ | ✅（`:202-206`） | 不触发 | **2**（实测） |
| resume | ✅（`:230`） | ✅（`:232-236`，**按源码推定，未实测**） | 不触发 | 推定 2 |

### Q2-② 超时两行文本谁先产生

**先 ①，后超时文案**，中间夹 `[VM]`（三者都在 `print_report` 之内或之后，次序由代码固定）：

1. `print_report` `:498` → `Error (line 3): Execution cancelled by user`
   （文本来自 `report.error.message`＝"Execution cancelled by user"，`line=3`）
2. `print_report` `:504` → `[VM 199.0 ms]`
3. 回到 `run_script` `:185` `exit_on_timeout` → `:171-175` `Error: execution timed out after 200 ms` → `exit(124)`

⇒ 两行**文本不同**因为**来源不同**（一份是报告的 error 消息、一份是 CLI 超时专用文案）；**核心消息只出现 1 次**。

### Q2-③ `[VM]` 行数：是"被求值的行数"，不是输入行数、不是恒 1

| stdin | 被求值行 | `[VM]` 个数 | 实测 errB | 说明 |
|---|---|---:|---:|---|
| `1+1\nexit\n` | `1+1` | **1** | 13 | `exit` 不求值 ⇒ 不产 `[VM]` |
| `error('boom_repl')\n` | 1 行 | **1** | 134 | 错误行本身产 1 个 |
| `1+1\nerror('boom_repl')\nexit\n` | 2 行 | **2** | 148 | 第一行的 `[VM]` 在前 |
| `y = 2;\nboom_repl\n` | 2 行 | **2** | 158 | 同上 |
| `\nboom_repl\n` | 1 行（空行不产） | **1** | 145 | 与单行错**同 sha** |

⇒ **"前置 `[VM]`"= 上一行成功求值的产物**，是该格的**输入构成属性**，与路径无关（Leader 22:26 的修正口径成立；我 22:21 那条"路径属性"的写法作废）。

### Q2-④ 次序是否翻转：**不翻转**

`print_report` 内部序**恒定**：`Error(:496-499) → Warning(:500-502) → [VM](:503-504)`。
所以"VM→Error→VM"**不是翻转**，而是三段拼接：`[上一行的 VM]` + `[本行 Error]` + `[本行 VM]`。
单行错时没有"上一行"⇒ 只剩 `Error → [VM]`，看起来"次序不同"，实为**少了一段**而非**换了顺序**。

---

## 4. Q4 结论：对两条尺子的假失败影响

### 4.1 `crates\tl-commands\tests\adversarial.rs` —— **不会假失败**

| 依据 | 位置 | 说明 |
|---|---|---|
| Harness 走**库调用** | `adversarial.rs:41-46`：`tl_commands::run_file(&mut self.engine, …)` | 进程内调用，**不 spawn `tensorlab.exe`** ⇒ `apps\tl-cli\src\main.rs` 的 `eprintln` 根本不在执行路径上 |
| 断言只读结构体字段 | `:59-68`：`report.error.as_ref().map(|e| e.message.clone())` + `message.contains(needle)` | 既不读 stderr，也不读 `console_text()` |
| `assert_ok` 才读 console | `:49-56`：`report.console_text()` | 但只在**成功**分支使用；成功格不双写 |

⇒ 双写发生在 CLI 进程出口，**对 adversarial 完全不可见**。

### 4.2 `tests\toolbox_compare.mjs` —— **当前不会假失败**，但有一条风险

| 依据 | 位置 | 说明 |
|---|---|---|
| stderr **确实**进入捕获文本 | `:461` `spawnSync(cmd, cmdArgs, { cwd: root, stdio: ["ignore", fd, fd], … })` | stdout **与** stderr 合并写同一 fd ⇒ 双写文本会出现在 `res.stdout` 里 |
| 但解析只认标记行 | `:411-448` `parseOutput()` | 分支只有 `CASE ` / `BEGIN ` / `D ` / `V ` / `END ` / `ERR ` 六种，**无 `else` 兜底**（`:446-447` 直接 `return results`） ⇒ `Error: …` 与 `[VM …]` **全部被丢弃** |
| 崩溃判定依 exit code | `:544` `res.crashed`、`:546` `if (res.timeout \|\| res.crashed)` | 双写不改变 exit code（脚本错误路径仍 exit 1、成功仍 0） |

**风险提示（不改尺子，仅登记）**：当前安全**依赖 `parseOutput` 的"无 else 兜底"这一实现细节**。若将来给 `parseOutput` 加"未知行保留/告警"分支，或改用整段文本相等/包含比对，则 stderr 双写会**立即**造成假失败。建议在 `gates-semantics` 侧登记为"隐式依赖"，而非当前的"不会发生"。

---

## 5. 不可判 / 未验证（诚实边界）

1. **`resume` 路径未实测**：按源码 `:230`/`:232-236` 与 `run_script` **逐行同构**推定 2 次，**未跑**（需先有快照文件且脚本再失败，成本高于收益，且不影响层归属结论）。级别：**推断（源码同构）**，非实测。
2. **MCP 路径未实测**：MCP 走 `tl_types::RunReport::console_text()`（见 `print_report` `:480-481` 注释），**不调** `print_report` 也不调 `run_script` ⇒ 理论 0 次 `eprintln`。但**未实跑 MCP 会话验证**，标 **未验证**。
3. **上游 raw 目录非全量引用**：该目录实有 **62 个文件**（`.bin`/`.json`/`.tsv`/探针），本报告只引用其中 **3 格 `.err.bin`**（Leader 硬线③：旧"14 格 / 28 .bin"是旧数，不得当全量）。三格原始 sha 我重新算过，与 Leader 22:26 给的一致。
4. **`[VM]` 的 `ms` 数值不参与判定**：本报告所有比对用 mask 后 sha 或字节数，未把 wall time 当判据。

---

## 6. 过程瑕疵自曝

1. **首版驱动用环境变量传参给 cmd，`%ARGS%` 展开为空** ⇒ RUN/SNAPSHOT 两格实际跑成了 REPL（stdout 出现 banner、errB=0），数据作废；且 `echo %ERRORLEVEL%>"file"` 因变量空而打印"ECHO 处于关闭状态"。改内联 `.cmd` + `Start-Process` 的 `ExitCode` 后修正，**旧四格作废并重跑**。
2. **`$env:TEMP` 实际落在中文路径**（`f:\软件开发\...`），用 ASCII 编码写 `.cmd` 会把中文路径打成 `?` ⇒ 报"文件名、目录名或卷标语法不正确"。改固定 `C:\tl-dw` 后成功。**同一类 PS 5.1/编码坑今天第三次**（前两次：`&&` 语法、UTF-8 脚本被 GBK 读）。
3. **第一次向上游 raw 取对照时猜错了文件名**（漏了 `.TL.` 中缀），返回 MISSING；列目录后修正，未据此下任何结论。

---

## 7. 证据文件清单（可复核）

| 文件 | 说明 |
|---|---|
| `C:\tl-dw\DW_{RUN,SNAPSHOT,REPL_OK,REPL_ERR1,REPL_3L,REPL_Y}.{out,err}.bin` | 6 格原始字节 |
| `C:\tl-dw\runner_*.cmd` | 每格实际执行的 cmd（ASCII，含 exit 重定向） |
| `C:\tl-dw\stdin_{ok,err1,3l,y}.txt` | stdin 原始字节（9/19/28/12 B，LF） |
| `C:\tl-dw\tl-2A1078CE.exe` | 冻结副本（sha 同原件） |
| `.tmp\triage\run_dw3.ps1` | 本轮驱动脚本（ASCII 内容） |
| 上游 | `docs\review\2026-12-08-stderr-double-write\REPORT.md`（25,018 B / LF 316 / `378A7243…109712F`，**superseded 版**，旧 22,794 B 作废）与 `raw\*.bin` |

复算一条命令（mask 后 sha 对照）：

```powershell
$f='docs\review\2026-12-08-stderr-double-write\raw\Q1_E7_REPL.TL.err.bin'
$t=[Text.Encoding]::UTF8.GetString([IO.File]::ReadAllBytes($f))
$m=[regex]::Replace($t,'\[VM [0-9.]+ ms\]','[VM MASKED]')
[BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($m))).Replace('-','')
# => 12103994EA4436C639E9B7BC42902AEF409E66ECD9E244805A225768FC0D9217
```

---

## 8. 一句话交接

**双写完全在 L8 CLI（`apps\tl-cli\src\main.rs`）内部**：`print_report` 打一次、`*script` 子命令尾再打一次；超时/REPL 各只 1 次是**控制流**（`exit(124)` 短路 / REPL 不调该函数）与**逐行求值**（`[VM]` 行数=求值行数）造成的，**不是 runtime 层重复产出**。**两条尺子当前都不会假失败**（adversarial 走库、mjs 的 parseOutput 丢弃非标记行），但 mjs 的安全性依赖"无 else 兜底"这一实现细节，已登记为风险。

---

## 9. 补充实测（22:4x 补做，覆盖 §5 第 1、2 条）

> §5 第 1 条（`resume` 未实测）与第 2 条（MCP 未验证）**自本节起失效**，以本节实测为准；按"记录错了靠台账更正、不回写历史"的纪律，§5 原文保留不动。

### 9.1 `resume` 路径：**双写，实测 2 次**

先 `tensorlab snapshot s.tlsession ok_y2.m`（`ok_y2.m` = `y = 2;`，成功）取得会话文件，再 `tensorlab resume s.tlsession err1.m`（`err1.m` = `x = 1 +;`）。

| tag | exit | outB | errB | errSHA |
|---|---:|---:|---:|---|
| `RS_SNAPSHOT_OK` | 0 | 0 | 80 | `1621A7778E7184CF76757036EF046CE2D290F64ABE647BE4DA1D489C635016E6` |
| **`RS_RESUME_ERR`** | **1** | **0** | **227** | `8E27191F3384507674F815B44D276E89FA6CF6F44DDE6F9BB215EFDAF80F1D57` |

会话文件 `sess_ok.tlsession`：392 B / `A0122FDDA9F87516EF497D788EBF875BCB6CA8BA1D053ACE60E140E7183D79B1`。

`RS_RESUME_ERR` 的 stderr 原文（227 B）：

```
workspace restored from C:\tl-dw\sess_ok.tlsession (392 bytes)
Error: Syntax error at position 7: unexpected token: Semicolon (found: ';')
[VM 1.6 ms]
Error: Syntax error at position 7: unexpected token: Semicolon (found: ';')
```

⇒ **核心串 2 次、`[VM]` 居中**，与 `run` / `snapshot` 完全同构 ⇒ ② 在 `resume_and_run` `:232-236` 确实生效。**§5 第 1 条升级为直接证据。**

### 9.2 MCP 路径：**0 次 `eprintln`，实测**

二进制：`target\artifacts\tl-mcp-server-index-overrun-4338ff18-20261208-200214.exe`，mtime 2026-12-08 20:02:14.409 / 180,564,480 B / `4338FF183F98D864683BBC76F0543F8D5FC4752E58735071397428CB7A2A1040`（复制到 `C:\tl-dw` 后 `IDENTICAL=True`）。**与 CLI 的 `2A1078CE` 是不同产品，三元组单列，不混用。**

用 JSON-RPC 三条输入实测（`initialize` + `tools/call eval error('boom_repl')` + `tools/call run err1.m`）：

| exit | outB | **errB** | errSHA |
|---:|---:|---:|---|
| **0** | 366 | **0** | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855`（空文件） |

stdout 三条响应（原文）：

```json
{"id":1,"jsonrpc":"2.0","result":{"capabilities":{"tools":{}},"protocolVersion":"2025-06-18","serverInfo":{"name":"tensorlab","version":"0.7.0"}}}
{"id":2,"jsonrpc":"2.0","result":[{"text":"ERROR: boom_repl\n","type":"text"}]}
{"id":3,"jsonrpc":"2.0","result":[{"text":"ERROR: Syntax error at position 7: unexpected token: Semicolon (found: ';')\n","type":"text"}]}
```

⇒ **stderr 恒 0 字节**；错误走 `result[].text`（前缀 `ERROR: `，注意与 CLI 的 `Error: ` 不同），**不经 `print_report`**。**§5 第 2 条升级为直接证据：MCP 路径 0 次。**
源码佐证：`apps\tl-mcp-server\src` 全目录 grep `eprintln|println|print!` **零匹配**。

### 9.3 全路径终表（无推定残留）

| 路径 | 核心串次数 | errB | 级别 |
|---|---:|---:|---|
| `run` | **2** | 164 | 实测 |
| `snapshot` | **2** | 164 | 实测 |
| `resume` | **2** | 227 | **实测（本节新增）** |
| REPL 单行错 | 1 | 134 | 实测 |
| REPL 3 行 | 1（2 个 `[VM]`） | 147/148 | 实测 |
| 超时 | 1（另一行文案不同） | 98 | 源码 + 上游 raw |
| **MCP** | **0** | **0** | **实测（本节新增）** |

② 只在三个 `*script` 子命令生效；① 是四路径共用；MCP 两条都不经 ⇒ **层归属结论不变**（L8 CLI 内部）。

### 9.4 本节新增过程瑕疵

用 `write_file` 写 `.ps1` 时把项目路径写成**中文字面量**，PS 5.1 按 GBK 解析脚本 ⇒ 路径变成 `F:\杞�浠跺紑鍙慭TensorLab`，MCP 首跑作废（那 89 B 的 stderr 是 cmd 报"不是内部或外部命令"，不是 MCP 输出）。改 `$PSScriptRoot` 推导 + 全 ASCII 后成功。**同一编码坑今日第 4 次**（前三次：`&&` 语法、UTF-8 脚本被 GBK 读、`$env:TEMP` 落中文路径）。

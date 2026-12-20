# `TL-FULL-FROZEN-RERUN` 冻结复跑 Runbook（可照抄清单）

> 建立：2026-12-07 13:5x（platform-eng-lead）｜ 状态：**清单已完成，等解封**（本轮禁跑任何会构建的 stage，`compare` 尤禁）
> 配套：`docs/testing/exe-ledger.md`（二进制身份）、`docs/testing/artifact-freeze.md`（§6.2 用例冻结、§7 exe 硬规矩）、`docs/testing/gates-semantics.md`（§1 判定语义、§8 穷举表、§10 行内 rc 标记）
> 本文只写"解封后一步就位要做的动作"，不重复语义推导。

## 0. 现在能不能跑

| stage | 本轮状态 | 依据 |
|---|---|---|
| `preflight` / `deps` / `asserts` | 只读，可跑 | 不碰 target，不构建 |
| `fmt` | **不许跑** | Leader 12:34/13:22：本轮禁跑构建类 stage |
| `check` / `layers` / `test` | **不许跑** | 同上（`cargo` 会抢 target 锁） |
| `compare` | **一次都不许跑** | 13:37 放行范围明列 `compare` 禁止；且它内部**无条件** `cargo build -p tl-cli`（`gates.ps1` `Invoke-Compare`） |
| `gui` | 可跑（不构建） | 13:37 放行 `gui`/`preflight`/`asserts` |

## 1. 阶段 0：两个**硬前置**（不满足就不要开跑，跑出来也是红）

### 0-a 选定的 exe 必须在台账里有「产出方 + 产出命令 + 树状态」三元组

`-Exe` 会按 SHA 查 `docs/testing/exe-ledger.md`；查不到或"树状态"未登记 ⇒ **`INCONCLUSIVE`（rc=3）**，不是通过、也不是失败。

实测（2026-12-07 13:5x 补行**前**、14:0x 补行**后**，同一条命令）：

```text
# 补行前（SHAS 20C8F661… 无台账行）
asserts    INCONCLUSIVE  —      rc=3
=== 结论：INCONCLUSIVE ｜ PASS=0 FAIL=0 SKIP=0 INCONCLUSIVE=1 INFO=0 ｜ 整体退出码=3 ===
!! 未定项：SKIP=0、INCONCLUSIVE=1 => 本次不构成通过

# 补行后（台账第 31 行：树状态按探针实测填写，PRINTF-G 明确记为"实测不含"）
asserts    FAIL  —      rc=1
=== 结论：FAIL ｜ PASS=0 FAIL=1 SKIP=0 INCONCLUSIVE=0 INFO=0 ｜ 整体退出码=1 ===
```

⇒ 两个判定都是**对的**：没台账行时它"不可作证据"（INC）；补行后它"确实是红的"（FAIL，因为 PRINTF-G 未生效而断言仍处绕开形态）。
**关键**：`INC ⇒ FAIL` 的转变不是因为 exe 变好了，而是因为**信息变全了** —— 这正是台账存在的意义。原文：`.tmp/runbook/asserts-p7fixed.md`（补行前）、`asserts-p7fixed-afterledger.md`（补行后）。

### 0-b `TL-FIX-PRINTF-G` 必须真的落地（否则 `asserts` 必红，且不是探测问题）

**本轮新增的实测（我本人跑，三颗固化副本，`.tmp/runbook/probe_printf.m`）**：

```m
fprintf('%d', 1+2i);
fprintf('\nPROBE-OK\n');
```

| exe | 结果 | rc |
|---|---|---|
| `tensorlab-p7-fixed-20261207-133025.exe`（`20C8F661…`） | `Error (line 1): fprintf: expected numeric argument, got Complex(1.0, 2.0)` | 1 |
| `tensorlab-k44-e274fd2d-20261207-112909.exe`（`E274FD2D…`） | 同上，逐字相同 | 1 |
| `tensorlab-l8-0e5302f8-…-superset-p7-unverified.exe`（`0E5302F8…`） | 同上，逐字相同 | 1 |

**结论（必须说准，别混两个 P7）**：

- `p7-fixed` 里的 **P7 = runtime `run.rs` 回显守卫（no-fake-echo，`TL-L5-NO-FAKE-ECHO`）**，定义见 `PATCHES.md` 与 `2026-12-07-K44-arity.md` §归属声明；
- **`TL-FIX-PRINTF-G`（`fprintf('%d',<复数>)`）是另一件事，在三颗 exe 上都没有生效**；
- 因此 **当前不存在"全部修复都在里面"的 exe**。`asserts` 的判据正是"断言是否恢复过早"：只要 `k2_scalar_colon.rs` 仍是 `real(v)`/`imag(v)` 绕开形态、而二进制仍报这个错，`asserts` 就应判 **FAIL（rc=1）** —— 这是**设计正确**，不是为了绿而改它。

## 2. 用哪颗 exe（判断规则 + 当前的诚实答案）

| 候选 | SHA-256 | 字节 / mtime(+08:00) | 已知补丁集 | 能否作 REGATE 主 exe | 原因 |
|---|---|---:|---|---|---|
| `tensorlab-p7-fixed-20261207-133025.exe` | `20C8F6614EF49DDD50E06783A4C128138061F7AB4048060451ACA69862BFB7DA` | 181,099,008 / 13:28:13 | **台账第 31 行（2026-12-07 14:0x 补，树状态按探针实测填）**：实测含 P9(K44 arity) / P10(K48 Cardano) / L8 exit；**实测不含 PRINTF-G（A 项 `%g` 与 B 项 `%d` 复数都不对）**；K2 标量 `x(:)` 仍记 `UNKNOWN·未验证`（需单独探针）；P7 已于 14:40 由 runtime 的 pre≡post 实测**排除过界**（非本颗独立复跑） | **暂不能** | `asserts` 现判 **`INCONCLUSIVE` rc=3**（14:3x 实测：fail-closed 生效后，树状态含 `UNKNOWN·未验证` ⇒ 门禁如实拒绝下结论，口径正确）；真正的拦路是 **PRINTF-G 未生效** |
| `tensorlab-k44-e274fd2d-20261207-112909.exe` | `E274FD2D280F46E29DA3DE479EA747945B21A3DD56C3CC4B919DB8391EF54C12` | 181,098,496 / 11:29:09 | P8+P9；**P7 过界已由 runtime 实测排除（pre≡post，非本颗独立复跑）**、L8 未验证；PRINTF-G 未生效（实测） | **暂不能** | 同上，且更旧 |
| `tensorlab-l8-0e5302f8-…-superset-p7-unverified.exe` | `0E5302F842DCEA7C4FFFD98C01DCDA2322CA33C9B9D4C40E5068C37DC5BD8C20` | 180,815,360 / 12:42:36 | L8 + P7（**runtime 实测 pre≡post、判无过界**；文件名里的 `p7-unverified` 是**产出时点**的状态标签，按 §7 只增不改、不改名）；PRINTF-G 未生效（实测） | **暂不能** | 同上 |
| 更早三颗（`AC7FF940` / `4D49D626` / `598A62A1` / `CFC6235D`） | 见台账 | — | 树状态"未登记" | **不能** | 台账判 INCONCLUSIVE |

### 2.1 REGATE 主 exe 的**准入门槛**（下一颗 exe 必须同时满足 5 条，缺一不用）

1. 位于 `target\artifacts\`（**不可变副本**，不是 `target\debug\*.exe`）；
2. 在 `docs/testing/exe-ledger.md` 有行，且「树状态」列**明确**列出含哪些补丁、**不含**"未验证/未登记/未知"字样；
3. 该树 **含 `TL-FIX-PRINTF-G` 且我用 §1-0-b 探针实测通过**（`fprintf('%d',1+2i)` 不报错）；
4. 该树含 **P8 / P9 / P7 / L8**（若不含，必须在台账写明"该轮只验 X，与 Y 无关"，并在报告口径里逐项限定）；
5. **同树判定成立**：构建时刻之后全仓 `.rs` 零变动（排除 `target/`、`.probe/`、`.tmp/`），且报告写明依据。

> **⚠ 门槛 2 的判定方式（2026-12-07 14:4x 更正：机器局限已修）**：原写法是「门禁只做子串判断 `树状态 -notmatch '未登记|未知'`，**认不出 `UNKNOWN·未验证`**，所以必须由人复核」——**这条机器局限已经不存在了**。
> `tools/gates.ps1` 已改为**显式枚举 + fail-closed**：树状态出现 `unknown` / `unverified` / `未验证` / `未登记` / `未知` / `tbd` / `?` 任一（大小写不敏感）即判「未知」⇒ `asserts` 判 `INCONCLUSIVE`（rc=3），并把命中清单写进 raw 的 `| 树状态判定 | … |` 行。
> 因此现在：**门禁报 `INCONCLUSIVE` 就是它真的查不成**（不再需要打折解读）；`FAIL`/`PASS` 才是在给出结论。
> 我刚补的 `20C8F661…`（台账第 31 行）含 `UNKNOWN·未验证` 项 ⇒ **门禁现在会如实判它 `INCONCLUSIVE`**（14:3x 实测 rc=1 → rc=3），所以它只能作过程登记，不能作 REGATE 主 exe —— 这个结论没变，但依据从「人复核」变成「门禁口径」。
> 前后对照与三组负对照：`docs/review/2026-12-07-gate-unknown-failclosed.md`。

> **为什么现在没有一颗合格**：不是我们没有 exe，而是**"含哪些补丁"这件事目前只有一颗有新证据、却缺台账行**；而 `asserts` 这条门禁**故意**卡在 `PRINTF-G` 上。所以 REGATE 的正确顺序是：**PRINTF-G 落地 → 构建 → 产出方固化 + 台账登记 → 我复跑**。

> **P7 的待验状态已收口（2026-12-07 14:40 Leader 转述 runtime 实测）**：`run` 路径回显守卫 P7 **不过界**——`0E5302F8`（pre）与 `20C8F661`（post）在 run / REPL 两路各 5 个脚本、10 格输出**逐字相同** ⇒ 无 P7 过界证据。**§2 表中原先"P7 未验证"的表述按此更新**；但该结论**不是我在本颗 exe 上独立复跑得出的**，引用时必须写清来源（`TL-EXE-ACCEPT-PRINTFG` 的 P7 门槛仍由 app-ide/runtime 侧产出方证据承载）。

## 3. 执行清单（解封后照抄；一条一条跑，不合并、不"顺手"加 stage）

**统一约定**：raw 全部追加到**同一个**独立文件 `docs/review/2026-12-07-full-frozen-rerun-raw.md`（避免与历史段混读）；每 stage 一次运行、各自一条 `RUN_ID`。

```powershell
$PS  = 'C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe'
$ROOT= 'F:\软件开发\TensorLab'
$RAW = 'docs/review/2026-12-07-full-frozen-rerun-raw.md'
$EXE = 'target\artifacts\<REGATE 主 exe 文件名>'      # 见 §2.1 门槛，先核 SHA
```

| # | 命令 | 必读判据 |
|---|---|---|
| 1 | `& $PS -NoProfile -File "$ROOT\tools\gates.ps1" -Stage preflight -RawOut $RAW` | 回显 `git HEAD` / 未提交数 / `cargo`·`rustc` 版本 / 环境补救路径；**记下 HEAD** |
| 2 | `... -Stage deps -RawOut $RAW` | 缺失项计数（INFO，不判通过） |
| 3 | `... -Stage fmt -RawOut $RAW` | 只跑 rustfmt |
| 4 | `... -Stage check -RawOut $RAW` | 若输出 `BUILD-GATE-BLOCKED: check` ⇒ 被人为/锁挡住，不是代码问题 |
| 5 | `... -Stage layers -RawOut $RAW` | 分层不变式 |
| 6 | `... -Stage test -Jobs 2 -RawOut $RAW` | 链接 OOM 时才降 `-Jobs 1`；用 `-ExcludeDesktop` **必须**在报告写明"排除 ≠ 通过" |
| 7 | `... -Stage asserts -Exe "$ROOT\$EXE" -RawOut $RAW` | **`-Exe` 必传**（不回落默认 exe）；查台账三态；`EXE-REQUIRED` 标记出现即说明漏传 |
| 8 | `... -Stage compare -RawOut $RAW` | **档 A**：`--no-matlab`（仅 TensorLab 侧） |
| 9 | `... -Stage compare -NoMatlab:$false -RawOut $RAW` | **档 B**：真 MATLAB R2026a（`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe`；**`bin\matlab.exe` 会 EACCES**） |
| 10 | `... -Stage gui -Browser "<Edge/Chrome 绝对路径>" -RawOut $RAW` | 缺件会 SKIP ⇒ 整体 INC；**不许把 gui 的 SKIP 读成"桌面没问题"** |

**compare 两档不混（硬要求）**：

- 两次运行 ⇒ **两条 RUN_ID、两份判定**；**禁止**把档 A 的数字与档 B 的数字合并成一个"通过率"。
- 档 A 的分母是"TensorLab 能跑通的用例"，档 B 才含"MATLAB 真值对拍"；**两个分母不可互校**。
- 每档写明：命令原文、用例数（取自输出，**不手写**）、FAIL 条数、`tol` 取值（**不许改**）。

> `-Stage all` **不用于本轮 REGATE**：它会一把跑完 8 个 stage，出问题时无法定位是哪一步污染了 raw；分 step 跑每条都有独立 RUN_ID 与退出码。

## 4. 跑前 / 跑后冻结校验（两次，缺一次该轮作废）

**校验对象（三类）**：

| 类 | 对象 | 依据 |
|---|---|---|
| A. 用例集 | `tests/toolbox_cases/*.json` **32 个全量** | `artifact-freeze.md` §6.2（runner 全量加载，无白名单） |
| B. 冻结文件 | `control.json` / `optimization.json` / `stats.json` / `signal.json`（§6.2 明文冻结） | 同上，mtime 晚于 01:23 的那 4 个 |
| C. 二进制 | `$EXE` 的 SHA-256 与字节数 | `exe-ledger.md` §使用规则 1（判别只用 SHA） |

**可粘片段（跑前、跑后各执行一次，输出到两个文件后 diff）**：

```powershell
$ROOT = 'F:\软件开发\TensorLab'
$out  = 'docs/review/2026-12-07-frozen-manifest-PRE.txt'   # 跑后改 -POST
$lines = @()
Get-ChildItem "$ROOT\tests\toolbox_cases" -Filter *.json | Sort-Object Name | ForEach-Object {
  $lines += ('{0}  {1}  {2}' -f $_.Name, $_.Length, (Get-FileHash $_.FullName -Algorithm SHA256).Hash)
}
$exe = Get-Item "$ROOT\target\artifacts\<REGATE 主 exe 文件名>"
$lines += ('EXE  {0}  {1}  {2}' -f $exe.Name, $exe.Length, (Get-FileHash $exe.FullName -Algorithm SHA256).Hash)
$lines += ('HEAD  {0}' -f (& 'D:\Program Files\Git\cmd\git.exe' -C $ROOT rev-parse HEAD))
$lines += ('DIRTY {0}' -f ((& 'D:\Program Files\Git\cmd\git.exe' -C $ROOT status --porcelain) | Measure-Object).Count)
[IO.File]::WriteAllLines("$ROOT\$out", $lines, (New-Object System.Text.UTF8Encoding($false)))
Compare-Object (Get-Content "$ROOT\docs\review\2026-12-07-frozen-manifest-PRE.txt") `
               (Get-Content "$ROOT\docs\review\2026-12-07-frozen-manifest-POST.txt")
```

**不一致怎么办（没有"以最后一次为准"这个选项）**：

| 差异 | 处置 |
|---|---|
| 任一 case json 的 SHA 变了 | **该轮作废**。按 `artifact-freeze.md` §6.2 规矩登记「旧 SHA → 新 SHA + 用例名 + 原因 + 批准人」后重跑；没有批准的改动 = 该轮不得作为口径 |
| 那 4 个冻结文件变了 | 同上，且**必须**过人工评审门 |
| exe 的 SHA 变了 | 说明跑中被覆盖 ⇒ **立即停**，改用固化副本重跑（这正是"只信固化副本"的理由） |
| `HEAD` 变了（有人提交） | 记录新 HEAD，报告里两段分开写；**不许**把两棵树的数字并列成一个结果 |
| 只有未提交数变化 | 逐条比对 `git status`，确认改动文件是否落在被测面；落上就作废 |

## 5. 结果口径（报告里必须这么写，禁止裸"0 FAIL"）

> **`0 FAIL` 只有在 `PASS ≥ 1` 且 `SKIP = 0` 且 `INCONCLUSIVE = 0` 时才算通过；否则为 `INCONCLUSIVE`（rc=3）。单独写"0 FAIL"不构成通过结论。**

附加三条：

1. **每个数字必须绑一个 RUN_ID + HEAD + exe SHA**，否则不可引用（`gates-semantics.md` §7：没有落盘 raw 的结论不得引用）。
2. **`SKIP` / `INCONCLUSIVE` 必须与被测面一起写**（"5 个 stage 里 2 个未执行" ≠ "5 个都过了"）。
3. **行内 `rc=4` / `rc=2`** 只能通过标记引用：`BUILD-GATE-BLOCKED: <stage>` / `EXE-REQUIRED: <stage>`；**不许**写"退出码 4 说明被构建闸拒"（整体码只有 0/1/3）。

**禁止表达清单**（出现即返工）：`门禁全绿`、`0 FAIL 即通过`、`全部通过（含 2 SKIP）`、`与上次一致`（未标 exe/HEAD 时）。

## 6. 失败时怎么办（不改判据、不改被测对象）

| 类型 | 处置 | 归口（打回对象） |
|---|---|---|
| `FAIL`（普通） | **不降级、不改 `tol`、不改用例、不换 exe 重跑到绿**；出最小复现 + 断言原文，按层打回 | L0–L2 `numeric-core-lead`；L3–L5 `runtime-lead`；L7 `toolbox-lead`；Figure `viz-lead`；L8/三端 `app-ide-lead` |
| `INCONCLUSIVE`（台账/检出缺陷） | 补台账行或补探测，不允许"手写 SHA 了事" | `exe-ledger.md` 由**产出方**登记；门禁方 `platform-eng-lead` |
| 构建被闸拒（`BUILD-GATE-BLOCKED`） | 先解占用（等构建方结束）再重跑；**不许**绕过闸 | `platform-eng-lead` 协调 |
| 已知差异（如极点顺序） | 只能登记 `known-difference` + **批准人**（用户裁决），且报告里与该轮 FAIL 分开列 | Leader 汇总、用户裁决 |
| 环境缺件（SKIP） | 如实判 `INCONCLUSIVE`；补齐前置件后重跑 | `platform-eng-lead` |

**一句话**：这一轮的绿只能靠"真跑 + 真修"得到，任何为了让数字变好看的操作都属于造假。

## 7. 证据放哪

| 内容 | 位置 |
|---|---|
| 门禁 raw（全部 stage） | `docs/review/2026-12-07-full-frozen-rerun-raw.md` |
| 冻结清单 | `docs/review/2026-12-07-frozen-manifest-PRE.txt` / `-POST.txt` |
| 探针脚本与输出 | `.tmp/runbook/`（过程物）+ 报告里引用原文 |
| **不得**放进证据链 | `target/` 下任何路径（会被构建覆盖）、`target\debug\*.exe`（活体，随时被替换） |

> **自检说明（防误判）**：本文出现 `target\debug\*.exe` 的**两处都是禁止性表述**（§2.1 第 1 条、本表），**均不在任何可粘代码块内**。
> 按 `artifact-freeze.md` §7.4 的自检法（把可粘块单独摘出来 grep）复核时，判据是"**是否位于代码块内**"，而不是"全文是否出现该字符串"。

## 8. 一页速查（解封那一刻按这 8 行执行）

1. 核 §2.1 五条门槛 → 选定 exe → **抄下文件名 + SHA256 + 字节 + mtime**。
2. 跑 §4 的 PRE 清单。
3. 按 §3 表 1→7 顺序跑（`preflight → deps → fmt → check → layers → test → asserts -Exe`）。
4. 若 asserts 出现 `FAIL … PRINTF-G 语义未生效` ⇒ **停**，这不是本轮能"修绿"的东西，回 §1-0-b 打回 runtime。
5. compare 档 A（`--no-matlab`）单独跑 → 单独记。
6. compare 档 B（`-NoMatlab:$false`）单独跑 → 单独记，**不与档 A 合并**。
7. 跑 §4 的 POST 清单 → `Compare-Object` 必须为空（否则按 §4 表处置）。
8. 报告按 §5 口径写；FAIL 按 §6 打回，**不改判据**。

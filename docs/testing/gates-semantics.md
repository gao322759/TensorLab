# 门禁判定语义与实验铁律（`tools/gates.ps1`）

> [!WARNING]
> **两个门禁脚本的语义不一致，且 `gates.sh` 那侧是坏的**：
> - `tools/gates.ps1`（Windows）：`SKIP` / 未知判定 ⇒ **INCONCLUSIVE（rc=3）**，已实跑验证（§6、§8）。
> - **`tools/gates.sh`（Linux/CI）：`SKIP` / `BLOCKED` 仍然会 rc=0 —— 未修，本机无 bash 无法验证（§9）。**
> - **因此：任何引用 `gates.sh` 输出的结论，必须先看 `docs/review/2026-12-07-gates-raw-errata.md` 与 `docs/gaps.md` §E-0。** 看到 `gates.sh` 的 `rc=0` 不要当通过。

> 建立：2026-12-07 12:5x ｜ 维护：platform-eng-lead ｜ **事故驱动，只增不改**
>
> 这份文档只记两件事：① **门禁的判定语义与退出码**（谁都不许"看着像绿"就放行）；② **做门禁实验时的铁律**（造缺件必须先断言）。

---

## 1. 判定语义（2026-12-07 12:3x 按 Leader 硬红线重写）

| 判定 | 含义 | 计数为一等列 | 对整体结论的影响 |
|---|---|---|---|
| `PASS` | stage 真的执行了且 rc=0 | 是 | 只有在 **0 FAIL、0 SKIP、0 INCONCLUSIVE** 时整体才是 PASS |
| `FAIL` | stage 执行了但 rc≠0（**指原生工具 rc**；判定层统一记 1，原生值另见 `toolRc=`，见 §19）；或本 stage 被**构建闸**拒绝（rc=4） | 是 | 整体 = FAIL（rc=1） |
| `SKIP` | 前置件缺失，**未执行** | **是（不是脚注）** | 整体 = **INCONCLUSIVE（rc=3）** |
| `INCONCLUSIVE` | 输入不可信/未定（如 `-Exe` 的 SHA 未登记台账） | 是 | 整体 = **INCONCLUSIVE（rc=3）** |
| `INFO` | 仅解释性条目（`deps` 明细、`asserts` 的"不适用"） | 是 | 不影响结论；但 **0 PASS 时整体仍 INCONCLUSIVE** |

**整体退出码（进程退出码）只有三态**：`0 = PASS`，`1 = FAIL`，`3 = INCONCLUSIVE`。
**`rc=4`（构建闸拒绝）与 `rc=2`（asserts 缺 -Exe）是「行内退出码」**，只出现在汇总表的 `退出码` 列，**不会**成为进程退出码；
要区分它们请看可机读标记 `BUILD-GATE-BLOCKED` / `EXE-REQUIRED`（§10，2026-12-07 13:3x Leader 裁决方案 b 落地，已实测）。
**2026-12-21 起**：汇总表 `退出码` 列只放**规范判定码**（PASS⇒0 / FAIL⇒1 / INC⇒3），`cargo test` 的原生 101 等值一律走 `toolRc=`，不再进该列（§19）。

> **对外表述模板（写任何报告/汇报时照抄，防止"0 FAIL"被读成全绿）**：
> 「**`0 FAIL` 只有在 `PASS ≥ 1` 且 `SKIP = 0` 且 `INCONCLUSIVE = 0` 时才算通过**；否则为 `INCONCLUSIVE`（rc=3）。」
> —— 单独写"0 FAIL"**不构成**通过结论，必须把这三个限定一起写出来。

> **硬红线（Leader 2026-12-07 12:27 原话）**：`SKIP` 不得再等同于"通过"。
> 现状问题不在探测兜底，而在**语义**：只要某个 stage 因环境缺失被 SKIP，整体结论就不能是"通过"，必须显式判 `INCONCLUSIVE`（rc≠0），
> 并把 **SKIP 数量作为一等列**打印出来——「0 FAIL / 4 SKIP」绝不能渲染成绿灯。
>
> **旧行为（已修）**：`$failed = Summary | Where-Object { -like '*|FAIL|*' }; if ($failed) { exit 1 } else { exit 0 }`
> ⇒ SKIP 不是 FAIL ⇒ **rc=0** ⇒ 汇总表只有"没有 FAIL"，读起来就是绿。

### 1.1 哪些 stage 会真的产生 SKIP

| SKIP 来源 | 触发条件 |
|---|---|
| `compare` | 未找到 `node` |
| `gui` | ① `apps/tl-desktop/ui/tests/gui_smoke.mjs` 不存在 ② 未找到 `node` ③ 未找到 Chrome/Edge（`-Browser` 给的路径也不存在时会**回落到候选列表**，回落成功则照常执行、不 SKIP）④ 无法从根 `Cargo.toml` 的 `[workspace.package] version` 解析版本 |

> **⚠️ 指针（2026-12-11T04:06 platform-eng 追加；上表行内文字一字未改）**：上表 `compare` / `gui` 两行的「未找到 `node`」触发条件，**在本机从未成立** —— `node: command not found` 是 **WSL bash 通道**的报错，同一份 raw 的 Windows 侧记着 `node | v22.22.2`（`docs\review\P0A-gates-raw.md:20/:42` vs `:308`）。**凡以「无 node」为由判出的 `SKIP` / `BLOCKED` 一律作废、逐轮重判**（该轮真实阻断要按当轮 raw 重新归因），**跨 2026-12-07 前后的 `SKIP`/`BLOCKED` 与 `PASS`/`FAIL` 计数禁止直接比较**。通道清单与解析路径判据见 **§16**。

> **边界声明（Leader 2026-12-07 12:37 要求写清）**：`gui` 只覆盖"前置件缺失"这一类 SKIP 的**一条路径**，
> **不能据此宣称"所有 SKIP 都已修正"**。真正的修正在 `Write-Summary` 的**集中裁定**里（不在各个 site 上），
> 所以上表任一 site 产生的 SKIP 都会让整体降级；但**"别的 stage 会不会新增 SKIP"这件事，只能靠新加 site 时遵守同一约定**。

### 1.2 `fmt / check / layers / test` 缺 cargo 时是 **FAIL（红）**，不是 SKIP（**事后更正，有实跑**）

- 代码路径：`Invoke-Fmt/Check/Layers/Test` → `Invoke-Gate` → `Invoke-Expression 'cargo ...'` → `CommandNotFoundException` → `catch { rc = 1 }` ⇒ **FAIL**。
- 实跑证据（P-A）：cargo 从子进程 PATH 剔除（并断言 `Get-Command cargo` 为空）后跑 `-Stage fmt` ⇒ **`fmt FAIL rc=1`，整体 rc=1**。
- **所以"假绿"的范围比最初说的窄**：最初我把"4 个 cargo stage 全中招"当成结论，那是**读码推断、未经实跑**，是错的；
  真实范围是 **`compare` / `gui` 两处 `Invoke-Skip`**。这条更正已同步给 Leader。

---

## 2. 构建闸（`Assert-CanBuild`，2026-12-07 12:4x 加）

**事故**：2026-12-07 12:32，platform 用 `-Stage compare` 做负对照，`compare` 的实现是
`cargo build -p tl-cli; if ($LASTEXITCODE -eq 0) { node ... }` —— **无条件先编**，与 app-ide 的 `cargo test -p tl-cli` 抢同一个 target 锁（幸未抢到）。

**规矩**（钉在入口，不靠人记）：`check` / `layers` / `test` / `compare` 执行前先过 `Assert-CanBuild`：

| 条件 | 行为 |
|---|---|
| 环境变量 `TL_NO_BUILD=1` | **拒绝执行**，判 FAIL，rc=4 |
| `target\debug\.cargo-lock` 或 `target\.cargo-lock` **被独占占用** | **拒绝执行**，判 FAIL，rc=4 |

- **锁判定方式**：对 `.cargo-lock` 做 `[IO.File]::Open($p,'Open','ReadWrite','None')` 尝试独占打开，失败 ⇒ 被占用。
  **文件存在 ≠ 被占用**（cargo 的空锁文件会留在磁盘上）。
- **拒绝时 raw 必须能还原现场**（Leader 要求）：打出 **target 绝对路径 + 锁文件路径 + 探测时刻（本机 +08:00 与 UTC）+ 被拒 stage 名 + `TL_NO_BUILD` 当前值**。
- `fmt` 不设构建闸：`cargo fmt --check` 只跑 rustfmt、不编、不碰 target 锁。

---

## 3. `-Exe` 的语义（2026-12-07 12:53 升级）

`-Exe` 必传、未传/路径不存在判 FAIL（rc=2）、**不回落默认 exe**。在此之上：

1. 回显该二进制的 **SHA-256 / 字节 / mtime（本机 +08:00 与 UTC 两种）/ 断言形态行号 / 行为探针 rc 与输出**；
2. **查台账** `docs/testing/exe-ledger.md`，回显该 SHA 的「产出方 / 产出命令 / 树状态」；
3. **查不到该 SHA ⇒ 判 `INCONCLUSIVE`（rc=3）**；**有行但树状态未登记 ⇒ 也判 `INCONCLUSIVE`**。
   理由：光有 SHA 只能证明"是同一颗"，证明不了"这颗里有哪些补丁、哪些未验证"；**来路不明的二进制不配当门禁证据**。

实跑（2026-12-07 12:5x）：

| 用例 | `-Exe` | 期望 | 实得 |
|---|---|---|---|
| T1 | 台账已登记且树状态齐全（`E274FD2D…`） | 按行为判 | **FAIL rc=1**（断言恢复过早） |
| T2 | 台账有行但树状态"未登记"（`AC7FF940…`） | INCONCLUSIVE | **INCONCLUSIVE rc=3** |
| T3 | 台账完全没有的 SHA（拿 `where.exe` 当替身） | INCONCLUSIVE | **INCONCLUSIVE rc=3** |

---

## 4. 实验铁律：**造"缺件/坏件"必须先断言前提，再跑被测对象**

> 这条比任何一个缺陷都值钱，因为它防的是**"实验前提为假"这类静默错误**——实验照样跑完、结论照样"成立"，但什么都没证明。

### 4.1 两个真实翻车（同一天、同一个动作、连续两次）

1. **过滤模式没命中**：想造"缺 node"，用 `-notmatch 'nodejs'` 过滤 PATH；但本机 node 实际解析到
   `F:\Program Files\WorkSwarm\resources\backend\runtime\node-runtime\node.exe` —— 该 PATH 条目**不含 `nodejs`** ⇒ 过滤没生效 ⇒ `node` 仍在 ⇒ 被测对象照常往下跑，**并且真的触发了 `cargo build`**（就是 12:32 那次抢锁事故）。
2. **还有第二个兜底**：改成 `-notmatch 'node'` 后，node 仍能从 `C:\Users\admin\.jiuwenswarm\runtime\npm\global\node.exe` 解析到（该条目只含 `npm`）⇒ 加了**前置断言**后当场被拦下（`exit 99`），**没有浪费第二次实验**。

### 4.2 规矩（照抄即可）

> **造缺件 ⇒ 必须①打印探测结果 ②断言它确实为空/确实指向坏路径 ③断言不成立就中止（不要"继续跑跑看"）。**

### 4.3 可复制的探针片段（PS 5.1，注意脚本必须存成 **UTF-8 with BOM**）

```powershell
# 1) 制造"缺件"：仅影响本子进程
$env:PATH = ($env:PATH -split ';' | Where-Object { $_ -and $_ -notmatch 'node|npm' }) -join ';'
# 2) 断言前提（缺件必须真的缺）
$n = Get-Command node -ErrorAction SilentlyContinue
if ($n) { "PRECHECK-FAIL: 期望 node 为空，实际 = $($n.Source) => 前提不成立，中止"; exit 99 }
"PRECHECK-OK: node 确认为空"
# 3) 才允许跑被测对象
& powershell -NoProfile -File .\tools\gates.ps1 -Stage gui
"EXITCODE = $LASTEXITCODE"
```

> ⚠ **PS 5.1 的坑**：`.ps1` 脚本文件若存成 **UTF-8 无 BOM**，5.1 会按 ANSI/936 解析，中文注释直接乱码、甚至报「字符串缺少终止符」。
> 所以：**数据/报告文件去 BOM，`.ps1` 脚本必须留 BOM**（详见 `matlab-output-encoding.md` §4.5）。
> 我这次的驱动脚本就是先被这条坑了一次（写文件时无 BOM ⇒ 解析失败）。

---

### 4.4 影子验证与环境变量隔离（E-10 / E-11 通则，2026-12-07 16:3x Leader 裁定落文档）

> 这两条来自同一天我在 `TL-GATE-TEST-JOBS` 里的两次真实翻车，**与 §4 同源**：都是「实验前提被静默破坏、实验却照样跑完」。

**通则 1：「我放了影子」≠「跑的是影子」。** 用替身（`cargo.cmd` 之类只回显参数的假命令）验证命令行构造时，**通过判据两条缺一不可**：

1. **被调命令的实际参数落盘**——要拿到**它实际收到的**参数（例如假命令 `echo %*` 的落盘输出），不是「我预期它收到的参数」，更不是「我看了一眼代码觉得应该是这个」；
2. **真实进程镜像不存在**——运行前后 `Get-Process cargo,rustc` 必须为 **0**。「跑完了、没报错」不等于「没跑真的」；E-10 就是这样：4 次真实 `cargo test --workspace` 被拉起、替身一次都没跑，而输出里照样有正常结论。

> E-10 的根因特别值得记：本脚本的「环境补救」会把 `~/.cargo/bin` **重新塞回 PATH 并盖掉影子**。⇒ **替身要生效，必须同时加 `-NoToolFallback`**；否则你测的是真命令，不是替身。

**通则 2：环境变量改造只在子进程作用域内做。**

- 禁止在**工具 shell**（会跨命令复用进程环境）里持久改 `PATH` 等变量——E-11 就是改坏后残留，导致随后 4 次调用（含 `-Stage preflight`）**零输出挂死**，看起来极像被测对象回归；
- 正确做法：① `Start-Process` 用独立环境/参数块起子进程；或 ② 在**局部作用域**改、用完立刻从注册表恢复（`[Environment]::GetEnvironmentVariable('PATH','Machine')` + `'User'`）；
- **改完必须回读** `$env:PATH` 并把原文（长度 / 首段 / 是否仍含替身目录）贴进报告——这一步就是「改动生效性自证」，与通则 1 的第 1 条是同一条纪律。

> ⚠ **对上文 §4.3 的更正**：那段探针的注释写「仅影响本子进程」，但在**工具 shell 里执行时它改的是调用它的那个 shell**，而工具 shell 会跨命令复用 ⇒ 实际会**残留**。照 §4.3 抄之前，先按通则 2 补「回读 + 恢复」两步，否则就是 E-11 的复刻。

---
## 5. 其他已生效的工具侧约定

| 约定 | 说明 |
|---|---|
| 环境兜底探测 | 启动时若 `git/cargo/rustc` 不在 PATH，按候选路径探测并前置（`D:\Program Files\Git\cmd\git.exe`、`%USERPROFILE%\.cargo\bin\cargo.exe|rustc.exe`）；**preflight 的「环境补救」行 + 各工具的绝对路径行**必须回显，否则无法判别"探测到的是 rustup shim 还是真实 toolchain" |
| `-NoToolFallback` | 关掉兜底（负对照实验专用），否则"缺 cargo"这一场景根本无法复现 |
| raw 写入去 BOM | 旧 `Out-File -Encoding utf8` 会给报告加 `EF BB BF`，导致 `^# P0-A` 首行锚定失效；现改为 `[IO.File]::WriteAllText/AppendAllText + UTF8Encoding($false)` |
| 平台差异 | `asserts` 与本文语义目前**只在 `tools/gates.ps1`（Windows）实现**；`tools/gates.sh`（Linux/CI）**未同步**，已在 `docs/gaps.md` 登记 |

---

## 6. 未知判定值不得静默放行（含历史的 `BLOCKED`）

**规则**：判定值的合法集合只有 `PASS` / `FAIL` / `SKIP` / `INCONCLUSIVE` / `INFO`。**任何不在这个集合里的值，一律并入未定桶 ⇒ 整体 `INCONCLUSIVE`（rc=3）**，并在汇总表下方点名（`> 未定判定（…）：<stage>=<值>`）。

- 这不是理论洁癖：`BLOCKED` 就是**已经发生过**的漏网值——2026-12-03 那轮 `tools/gates.sh` 产出 `5 × BLOCKED`，旧退出逻辑只匹配 `*|FAIL|*` ⇒ 整体 rc=0。详见 `docs/review/2026-12-07-gates-raw-errata.md`。
- 实现要点（`tools/gates.ps1`）：计数时 `if ($cnt.ContainsKey($v)) {...} else { $cnt.SKIP++; $unknown.Add(...) }` —— **不要写 `if (FAIL) {fail} else {pass}` 那种二值判断**，那是这个 bug 的源头形态。
- **自检通道**：`gates.ps1 -SelfTest <判定>[,<判定>…]` 只注入合成判定行、**不执行任何 stage**（不构建、不联网），用于证明退出码语义而不依赖任何一对真实环境。已实跑：

| 组合 | 结果 | 退出码 |
|---|---|---|
| `-SelfTest blocked` | `INCONCLUSIVE`（SKIP=1，并点名 `selftest-blocked=BLOCKED`） | **3** |
| `-SelfTest pass,blocked×5`（复刻 12-03 的 6 stage 形态） | `INCONCLUSIVE`（PASS=1、未定 5） | **3** |
| `-SelfTest reserve`（任意新造值） | `INCONCLUSIVE` | **3** |
| `-SelfTest pass`（对照） | `PASS` | 0 |

> 新增任何判定值时，**必须同时更新本段归类与 `Write-Summary` 的已知集合**，否则它会立刻被当成"未定"而使整体 `INCONCLUSIVE`（这是有意的保守方向：宁可判"没查成"，也不判"通过"）。

## 7. 证据边界：**没有落盘 raw 的 gates 结论，一律不得引用**

- 门禁结论的唯一证据载体是**落盘的 raw 文件**（默认 `docs/review/P0A-gates-raw.md`，按 `RUN_ID` 分段，每段含 stage 命令原文、退出码、耗时、尾部输出与汇总表）。
- **聊天里的一句话、截图、他人转述、"我记得跑过"** —— 全部**不得**作为证据引用。
- 我查不到的范围必须如实说成"查不到"，但对外处置一律按"**不得引用**"执行：
  "查不到"在别人眼里等于"可能没问题"，而"不得引用"是明确禁止，后者可执行。
- 引用旧 raw 前先核三件事：① 该段 `RUN_ID` 与 `仓库 HEAD`；② 汇总表里是否有 `BLOCKED`/`SKIP`（有 ⇒ 该段 `rc=0` 不可当通过）；③ 是否已有 ERRATA 块覆盖它（见 `docs/review/2026-12-07-gates-raw-errata.md`）。

---

## 8. 穷举表：`tools/gates.ps1` **可能产出的每一个判定值** → 退出码

**这张表是"穷举而非抽样"的证明。** 判据不是"我记得还有哪几种"，而是：`gates.ps1` 里向 `$Summary` 写行的位置只有 **8 处**（`Summary.Add` 全量 grep 可复现），下表按这 8 处逐一给出判定值；不属于这 8 处的判定值**不可能出现**，而万一出现（别人改代码/移植）它也进不了"非失败"——见末行 fail-closed。

（行号对应 2026-12-07 13:4x 版 `tools/gates.ps1`，38,584 B）

| # | 判定值 | 由谁产出（文件:行） | 行内 rc 列 | **计入哪个桶** | **整体退出码** | 为什么这个映射是合法的 |
|---|---|---|---|---|---|---|
| 1 | `PASS` | `gates.ps1:236`（`run_gate` 通用：`rc -eq 0` ⇒ PASS）；`gates.ps1:601`（asserts 探针成功） | 0 / — | `$cnt.PASS`（L675） | 若 0 FAIL/0 SKIP/0 INCONCLUSIVE **且 ≥1 PASS** ⇒ **0** | 唯一能给出"通过"的值。**单独存在才有意义**：`0 PASS` 一律 rc=3，所以"什么都没跑"不会退化成 0 |
| 2 | `FAIL` | `gates.ps1:236`（`rc -ne 0`）；`:313`（**构建闸拒绝**，rc=4）；`:494`（asserts 未传 `-Exe`，rc=2）；`:605`（asserts 判"断言恢复过早"，rc=1） | 1 / 4 / 2 / 1 | `$cnt.FAIL`（L675） | **1**（L685：`FAIL>0` ⇒ 1） | 失败侧，**不会假绿**。⚠ **行内 rc 的细分（4/2）不会出现在整体退出码里**——整体只可能是 0/1/3。**区分能力由可机读标记提供，不靠退出码**，见 §10 |
| 3 | `SKIP` | `gates.ps1:267`（`Invoke-Skip`，默认 `-Verdict 'SKIP'`）；调用点 `:432`（compare 无 node）、`:447/:448/:450/:465`（gui 四类缺件） | — | `$cnt.SKIP`（L675） | **3**（L686） | **不是非失败**：未执行的检查不能算通过。这就是 2026-12-07 12:27 硬红线修的点 |
| 4 | `INCONCLUSIVE` | `gates.ps1:606`（asserts：SHA 未登记台账 / 台账"树状态"未登记） | 3 | `$cnt.INCONCLUSIVE`（L675） | **3**（L686） | 二进制来路不明 ⇒ 不可作证据，既不讲通过也不讲失败，**明确判"没查成"** |
| 5 | `INFO` | `gates.ps1:387`（`deps` 明细，永远 INFO）；`:607` 承载 asserts 的两种 INFO（测试文件不存在 `:594`、断言已恢复 `:596`） | — | `$cnt.INFO`（L675） | **不影响**（既不 PASS 也不算 SKIP） | **合法非失败的唯一理由**：它**不代表任何检查结论**——deps 只是解释"后面为什么 FAIL/SKIP"，asserts 的 INFO 语义是"本检查不适用（**不算通过**）"。⚠ 因此**只跑 `deps` 一轮必须 rc=3**（0 PASS）而不是 0，已验证 |
| 6 | `BLOCKED` | **`gates.ps1` 里根本没有这个字面量**（全文件 grep 无命中）；历史由 `tools/gates.sh:131`（`stage_blocked()`）产出 | — | 若出现 ⇒ 落进 L677-681 的 `else` ⇒ `$cnt.SKIP++` 并点名 | **3**（L686） | fail-closed。**且这是 12-03 假绿的原始入口——在 `gates.sh` 里至今未修**，见 §9 |
| 7 | 空集合（一个 stage 都没跑，如 `-Stage preflight`） | 无 `Summary.Add` 被调用 | — | 全 0 | **3**（L686：`$cnt.PASS -eq 0`） | "什么都没查"必须 rc=3。实测：`-Stage preflight` ⇒ `PASS=0 … 整体退出码=3` |
| 8 | 任何**未知值**（`WARN`、`RESERVE`、别人新加的词……） | 只可能来自将来被改动/移植的代码，或 `-SelfTest reserve` | — | `$cnt.SKIP++` + `$unknown` 点名（L677-681） | **3** | **fail-closed 的核心**：不在已知集合 ⇒ 当成"没查成"，并写进 raw 的「未定判定」行。已知集合只有 5 个词（L670） |

**兜底（代码层面）**：整体码只有 `0 / 1 / 3` 三个出口 —— `Write-Summary` 的 `$rcAll` 只被 L683-686 三处赋值，`$summaryRc -ne 0 ? exit $summaryRc`（L783）。**没有任何路径会"不置位就退出 0"**。

**实测（本轮，原文留 `.tmp/skip-semantics/`）**：

```text
E1 构建闸：TL_NO_BUILD=1 + -Stage check
   check      FAIL   —      rc=4
   !! 构建闸拦截：check —— 环境变量 TL_NO_BUILD=1（本轮明确禁止构建）
   结论：FAIL ｜ PASS=0 FAIL=1 SKIP=0 INCONCLUSIVE=0 INFO=0 ｜ 整体退出码=1        EXITCODE=1
E2 asserts 缺 -Exe
   asserts    FAIL   —      rc=2
   结论：FAIL ｜ … FAIL=1 … ｜ 整体退出码=1                                        EXITCODE=1
N1 -Stage preflight（空集合）
   结论：INCONCLUSIVE ｜ PASS=0 … ｜ 整体退出码=3                                  EXITCODE=3
S1/S2/S3/S4（BLOCKED / pass+blocked×5 / reserve / 全 PASS）
   3 / 3 / 3 / 0
```

**由此得到一条能对外说的话**：`gates.ps1` 侧"非失败即放行"的入口**只有 `INFO` 一个**，而 `INFO` 的语义是"本行不代表任何检查结论"，且它永远无法单独给出 rc=0（0 PASS ⇒ rc=3）。`SKIP`、`BLOCKED`、任意未知值全部落在"未定 ⇒ rc=3"。

## 9. `tools/gates.sh`（Linux/CI）**仍在产假绿，未修，本机无法验证**

> **Windows 下 `gates.sh` 的 `SKIP`/`BLOCKED` 仍然会 rc=0（未修，本机无 bash 无法验证）。任何引用 `gates.sh` 输出的结论，必须先看 `docs/review/2026-12-07-gates-raw-errata.md` 与 `docs/gaps.md` §E-0。**

- 缺陷位置：`tools/gates.sh` L403-409（`case "$row" in *"|FAIL|"*) rc=1`——只有 FAIL 才置位）、L29（文件头注释把"仅 INFO/SKIP → 0"写成设计意图）、L128-141（`stage_blocked()` 产 `BLOCKED`）、L112-127（`skip_gate()` 产 `SKIP`）。
- 补丁内容与行号：`docs/gaps.md` §E-0；**需要有 bash 的环境执行并附 `bash -n` + 一次"缺 node + gui"实跑原文**。
- 为什么本机改不了：`C:\Windows\System32\bash.exe -c 'echo ok'` ⇒ `WSL (11 - Relay) ERROR: CreateProcessCommon:881: execvpe(/bin/bash) failed: No such file or directory`。**跑不了一句的 shell 补丁不落盘**——那正是"代码已改"式假交付。

---

## 10. 行内 rc 细分的裁定：**不传播，但可机读**（方案 b，2026-12-07 13:3x Leader 裁决并已落地）

### 10.1 问题（为什么这条必须落定，而不是记在报告里）

`rc=4`（构建闸拒绝）当初就是为"能与普通 FAIL 区分"才特意选的；`rc=2`（asserts 未传 `-Exe`）同理。
但实测：有 FAIL 时**整体退出码恒为 1**，`4`/`2` 不进进程退出码。

| 场景 | 命令行 | 行内 rc 列 | 整体退出码 |
|---|---|---|---|
| 构建闸拒绝 | `TL_NO_BUILD=1` + `-Stage check` | `check FAIL … rc=4` | **1** |
| asserts 缺 `-Exe` | `-Stage asserts` | `asserts FAIL … rc=2` | **1** |

⇒ **区分能力被退出码吞掉了，且此前没有任何地方说明**。这是"未声明的降级"，必须补。

### 10.2 裁定（b）：整体退出码不动，加两行**固定关键字**的可机读标记

**理由（照 Leader 原话）**：不动退出码语义，避免破坏现有调用方；但标记必须真的存在——
否则将来某个 CI 想"只对构建闸告警、不因普通 FAIL 阻塞"，会因为分不出来而**一律放行或一律阻塞**，又是一次口径事故。

**标记契约（改名 = 破坏性变更，CI 会断）**：

| 标记 | 出现条件 | 载体 | 语义 |
|---|---|---|---|
| `BUILD-GATE-BLOCKED: <stage[,stage…]>` | 存在行内 `rc=4` 的 FAIL 行 | **raw 汇总表**（`> **BUILD-GATE-BLOCKED**: …`）+ **stdout**（纯文本一行） | 该 stage 被构建闸拒绝（`TL_NO_BUILD=1` 或 target 锁被占） |
| `EXE-REQUIRED: <stage[,stage…]>` | 存在行内 `rc=2` 的 FAIL 行 | 同上 | 该 stage 未传 `-Exe`（按口径不回落默认 exe） |

- 两行都**紧随**写明：`rc=4 / rc=2 仅作行内标记，不体现在进程退出码（有 FAIL 时整体退出码恒为 1）`。
- **整体退出码语义完全未变**：仍是 `0 = PASS`、`1 = FAIL`、`3 = INCONCLUSIVE`。
- CI 用法：`grep -q 'BUILD-GATE-BLOCKED' raw.md` 或捕获 stdout 里的同名行；**不要**试图用退出码区分。

### 10.3 实测（原文：`.tmp/skip-semantics/V1b-buildgate-marker.md`、`V2b-exerequired-marker.md`、`V3-plainfail.md`）

```text
E1 TL_NO_BUILD=1 + -Stage check
   结论：FAIL ｜ PASS=0 FAIL=1 SKIP=0 INCONCLUSIVE=0 INFO=0 ｜ 整体退出码=1        EXITCODE=1
   BUILD-GATE-BLOCKED: check  (行内 rc=4；整体退出码仍为 1，rc=4 不进进程退出码)
   raw L63: > **BUILD-GATE-BLOCKED**: check —— 该 stage 被**构建闸拒绝**（行内 rc=4）。

E2 -Stage asserts（缺 -Exe）
   结论：FAIL ｜ … ｜ 整体退出码=1                                                  EXITCODE=1
   EXE-REQUIRED: asserts  (行内 rc=2；整体退出码仍为 1，rc=2 不进进程退出码)
   raw L59: > **EXE-REQUIRED**: asserts —— 该 stage **未传 -Exe**（行内 rc=2，按口径不回落默认 exe）。

E3 对照：普通 FAIL（`-SelfTest fail`）⇒ 两个标记 **各 0 条**（不会误报），整体 rc=1。
```

> **不误报**同样是要求：标记只在真的出现 rc=4 / rc=2 的行上生成，普通 FAIL 不产生任何标记（E3 实测 0 条）。否则"看到标记就当构建闸"又会误判。

### 10.4 与 §8 穷举表的关系

§8 说的是"判定值 → 整体退出码"的映射；本节说的是"**FAIL 内部的子类型怎么被外部看见**"。
两者一起才能回答"CI 到底能不能区分"。**结论：整体码只承载三态（0/1/3），细分靠标记，不靠退出码。**

### 10.5 关联修正：台账「树状态」未知判定改为 **fail-closed**（2026-12-07 14:2x–14:4x，Leader 14:26 开单 `TL-GATE-UNKNOWN-FAILCLOSED`）

> 归在本节下是循 Leader 14:26 的要求；内容属**判定语义**，与 `rc` 细分正交。

**改前（fail-open，已作废）**：`$ledgerTreeKnown = $ledgerFound -and ($ledgerTree -match '\S') -and ($ledgerTree -notmatch '未登记|未知')`
⇒ 台账如实写 `UNKNOWN·未验证` 时字面不含那两个词，**被判成「已知」**，门禁拿着来路不明的 exe 继续给出 `PASS`/`FAIL`。

**改后（fail-closed）——本文件这一行就是规则，实现照此写**：

> **台账「树状态」列出现以下任一标记（大小写不敏感、子串匹配）即判「未知」⇒ `asserts` 判 `INCONCLUSIVE`（rc=3）：**
> **`unknown`、`unverified`、`未验证`、`未登记`、`未知`、`tbd`、`?`**
>
> `已知` 的成立条件 = **台账有该 SHA 的行** ∧ **树状态非空** ∧ **上述标记一个都不命中**。
> 判定结果必须落到 raw 新增行 `| 树状态判定 | … |`（写明「已知」或「未知（fail-closed）+ 命中清单」），**不得只存在于代码逻辑里**。

**前后对照（原文见 `docs/review/2026-12-07-gate-unknown-failclosed.md` §2）**：

| 台账树状态写法 | 改前 | 改后 | 改后 raw 行 |
|---|---|---|---|
| `UNKNOWN·未验证` | FAIL rc=1（误判已知） | **INCONCLUSIVE rc=3** | `未知（fail-closed）：命中 \`unknown\`, \`未验证\`` |
| `未验证` | FAIL rc=1 | **INCONCLUSIVE rc=3** | `未知（fail-closed）：命中 \`未验证\`` |
| `TBD` | FAIL rc=1 | **INCONCLUSIVE rc=3** | `未知（fail-closed）：命中 \`tbd\`` |
| `待定?` | FAIL rc=1 | **INCONCLUSIVE rc=3** | `未知（fail-closed）：命中 \`未验证\`, \`?\`` |
| 干净三元组 | FAIL rc=1 | **FAIL rc=1（不变，防误伤）** | `**已知**：未命中任何不确定性标记` |

**`rc` 契约不变**：整体退出码仍只有 `0/1/3`，本节没有新增任何退出码。

**台账写作规范（新增，硬要求）**——本条是 fail-closed 的直接约束，不遵守就会把自己写成「未知」：

1. **不要在「树状态」里写含标记词的否定句**。✗ `无未验证项`（命中 `未验证`）、✗ `不含 unknown`（命中 `unknown`）；✓ `七项全部实测通过`、✓ `四项已实测、三项待跑` 除外（后者应写 `四项实测`）。
2. **不要在「树状态」里用问号**（`?` 是标记，任何疑问句都会命中）。
3. **要表达"不清楚"就直说**，写 `UNKNOWN`／`未验证` 是**正确做法**——fail-closed 会如实降级为 `INCONCLUSIVE`，这比含糊措辞被判「已知」安全得多。

**口径变化（与 §6 的衔接）**：§6 曾把「门禁没报 `INCONCLUSIVE` ≠ 已过门槛」当作**过渡期约束**来提醒（因为那时门禁会把未知判成已知）。本次修复后，这句话从"提醒你别信门禁"变成**已修事实**：**门禁报 `INCONCLUSIVE` 就是它真的查不成**，不需要再打折解读；而"报 `PASS` 才是有结论"。仍保留一条：`INCONCLUSIVE` 永远不是通过（见 §1）。

### 10.6 `rc=` 同名异义已修 + **三码不变量**（2026-12-07 14:5x，Leader 裁决 K-GATE-4 方案②细化）

**改前（已作废）**：`asserts` 的 stdout 行内 `rc=` 打的是**探针进程退出码**（`Show-SummaryLine ... $probeRc`），而 raw 汇总表的 `rc` 列打的是**判定→rc 映射**。同一个标签 `rc=`，两个不同的量。14:46 实测同一次运行：stdout `asserts INCONCLUSIVE — rc=1`、raw 表 `3`、进程 `3` —— 极易被读成 "FAIL(rc=1)"。

**改后（现行口径，写死）**：

| 输出位置 | 字段 | 语义 |
|---|---|---|
| stdout 每 stage 行 | `rc=<判定码>` | **判定→rc 映射**，与 raw 表 `rc` 列**同名同义** |
| stdout 每 stage 行 | `probeRc=<探针退出码>` | 仅 `asserts` 行出现；**探针自己的退出码**，不承载判定语义 |
| raw 汇总表 | `rc` 列 | 判定→rc 映射 |
| 进程退出码 | — | 整体三态，仍是 0/1/3 |

> **不变量（门禁自检已实现，越界即门禁自身故障）**：
> **`stdout 的 rc=` == `raw 表的 rc 列`**；且**非 FAIL 行必须等于进程退出码**（`PASS⇒0`、`INCONCLUSIVE⇒3`）。
> **唯一例外**是 §10.2 方案(b) 的两个行内特例：`FAIL` 行的 rc 允许 `4`（构建闸拒绝）/ `2`（asserts 未传 `-Exe`），此时进程码仍为 `1`。
> 任一判定行的 rc 落在这个表之外 ⇒ 打印 **`GATE-SELFCHECK-FAIL: <明细>`**（raw + stdout 各一份，可 grep）并**强制整体判 `INCONCLUSIVE`(rc=3)**。处置：修判定/rc 映射，**不得**为跑绿而放宽或删除自检。

**负对照（原文：`.tmp/rcfix/`）**：

| # | 用例 | stdout 行 | 结论 | 进程 rc | 说明 |
|---|---|---|---|---|---|
| N1 | `-SelfTest pass` | `selftest-pass PASS — rc=0` | PASS | **0** | 三码一致（raw 0 / stdout 0 / 进程 0） |
| N2 | `-SelfTest fail` | `selftest-fail FAIL — rc=1` | FAIL | **1** | 同上 |
| N3 | `-SelfTest rcmismatch`（故意注入 `PASS|—|1` 坏行） | `selftest-rcmismatch PASS — rc=1` | **INCONCLUSIVE** | **3** | 打出 `GATE-SELFCHECK-FAIL: selftest-rcmismatch: PASS 的 rc=1，应为 0`，**强制降级** |
| N4 | `-SelfTest pass,inc`（未知判定值） | `selftest-inc inc — rc=—` | **INCONCLUSIVE** | **3** | `GATE-SELFCHECK-FAIL: … 未知判定值 'inc'` |
| N5 | `-Stage asserts -Exe <p7-fixed>`（真跑） | `asserts INCONCLUSIVE — rc=3 probeRc=1` | INCONCLUSIVE | **3** | raw 表 `3`、汇总行 `rc=3` ⇒ 三码一致；`probeRc=1` 独立可见（不再被误读成判定码） |
| N6 | `-Stage asserts`（缺 `-Exe`） | `asserts FAIL — rc=2` | FAIL | **1** | §10.2 方案(b) 特例仍成立，`EXE-REQUIRED: asserts` 照旧出现，**未被自检误判** |

N3/N4 是**自检本身的负对照**：没有它们，"自检永不触发"和"自检修好了"从外部看起来一样。

**顺带修掉的一个证据风险**：`-RawOut` 指向不存在的目录时，原实现每次写入都抛异常、**raw 静默丢失而 stdout 仍有结论**（直接违反 §7「没有落盘 raw 的 gates 结论不得引用」）。现 `Write-RawNoBom` 会在父目录缺失时建目录（只建目录，不动已有文件）。实测：对深层新路径 `.tmp\rcfix\deep\a\b\N_DEEPDIR.md` 运行 ⇒ 目录自动创建、raw 落盘 2,639 B、无异常。

### 10.7 `\berror\b` 判据**不收紧**（2026-12-07 14:50 Leader 裁定）

`asserts` 行为判据里的 `$probeOut -match '(?i)\berror\b'` **保持现状，不许改成"仅 rc≠0 时匹配"**。

- **理由**：它检的是"**TL 打了 error 却 exit 0**"这种**静默失败**。把匹配收窄到"仅 rc≠0"，等于只保留失败的另一半，是**削弱反作弊**，不是简化。
- **将来若真出现误报**（例如某段字符串里合法含有整词 `error`），处置方式是：**逐条核实 + 加带理由的白名单**——每条白名单必须写清"**为何这段 error 文本是合法的**"（一句话理由 + 出处）。**不得整体放宽匹配**，也不得用"注释掉这行"绕过。
- 同源纪律见 §8：判定值集合只许收紧不许放宽；放宽必须走人工评审门。
### 10.8 raw 落盘健康闸：**结论必须伴随已落盘的 raw**（2026-12-07 14:55 Leader 要求，已实现）

> 触发事实：2026-12-07 14:53 实撞 —— `-RawOut` 指向不存在的目录时，`Write-RawNoBom` **每写一次抛一次异常**，raw 一个字节没落盘，而 stdout 仍打出了完整结论（`N_ASSERTS_INC` 首跑）。Leader 判语：**「错误判定至少能被质疑，缺失的证据连被质疑的机会都没有。」**

**规则（现行实现，写死）**：

1. `-RawOut` 的父目录缺失 ⇒ **自动创建**（只建目录，不建/不删文件）。
2. 每次写入后**立即读回校验**：文件存在 ∧ 长度 > 0。不满足 ⇒ 置 `$script:RawSick` 并回显 **`RAW-WRITE-FAIL: <绝对路径> : <异常原文>`**。
3. `$script:RawSick` 为真 ⇒ **强制整体 `INCONCLUSIVE`（rc=3）**，无论各 stage 判定是什么（阶段行自身判定照原样显示，便于定位）。
4. 因此：**凡是 `-RawOut` 没落盘成功的运行，拿到的都不是 PASS**。这条与 §7「没有落盘 raw 的 gates 结论一律不得引用」互为闭环——§7 是引用纪律，本节是**机器强制**。

**负对照（原文：`.tmp/rcfix/`）**：

| # | 用例 | 现象 | 结论 / 进程 rc |
|---|---|---|---|
| R-A | `-RawOut .tmp\rcfix\BLOCKER.txt\impossible.md`（父"目录"其实是文件 ⇒ 必写失败） | 打 `RAW-WRITE-FAIL` 6 次（异常原文含绝对路径）；阶段行仍 `selftest-pass PASS — rc=0` | **INCONCLUSIVE / 3**（阶段 PASS 也救不回来） |
| R-B | 同参数换成可写的 `.tmp\rcfix\reg_ok.md` | 无 `RAW-WRITE-FAIL`；raw 落盘成功 | **PASS / 0**（正常路径未被误伤） |
| R-C | 深层新路径 `.tmp\rcfix\deep\a\b\N_DEEPDIR.md` | 目录自动创建、raw 2,639 B | PASS / 0 |

**回归要求**：改本节实现时，R-A（必须降级）与 R-B（必须不误伤）两条都要重跑并贴原文——只有 R-A 会退化成"永远不降级/永远降级"两种假修。

### 10.9 `test` 阶段的并发度默认值：**默认串行（`-j 1`）**（2026-12-07 15:3x，任务 `TL-GATE-TEST-JOBS`）

**背景（实测，不是推测）**：2026-12-07 15:00–15:2x，`cargo test` 一次带 **5 个 test bin 并行链接**，每个 PDB **1.1–1.27 GB**，
16 GB 机器可用内存被压到 **~400 MB**，5 个 `rustc` 自 15:00:27 起长时间无产物更新，直到 **15:36:50–15:37:46** 才逐个写盘：
`no_fake_echo_semantics`(15:36:50) / `k44_arity`(15:36:50) / `roots_cubic`(15:36:59) / `printf_format_g`(15:37:23) / `k2_scalar_colon`(15:37:29)。

**为什么这不是"慢"，而是门禁缺陷**：门禁自己把机器压死 ⇒ 跑出超时/无响应 ⇒ 产出 `INCONCLUSIVE` 或假 `FAIL`。
那是**用环境问题污染证据**：一个"因为机器被打穿所以没跑完"的结论，事后无法复核。

**默认值契约（改名/改默认都是破坏性变更，须走裁定）**：

| 项 | 契约 |
|---|---|
| 默认并发 | **`-j 1`（串行）**。`-TestJobs` 未传 ⇒ 走默认 1 |
| 覆盖方式 | `-TestJobs N`（推荐）；兼容别名 `-Jobs N`（保留，只为不打断既有调用方） |
| 覆盖后果 | **不是禁止**，但 note 与 raw **必须**写明并发度 + 内存风险；冲突（两者都显式传且不等）时以 `-TestJobs` 为准并在 note 里写出冲突原文 |
| 可回溯 | `Begin-Run` 的「阶段参数」行固定写 `-Jobs x；-TestJobs y；test 有效并发=z`；raw 的 `> note:` 固定写 `JOBS=z` 与否 |

**为什么默认值能"收口"而不改语义**：只改**传给 cargo 的 `-j` 值**与**note 文本**，
`Invoke-Gate` 的判定链路（退出码 → PASS/FAIL/`Summary` → 整体 rc 0/1/3）**一行未动**，因此 §8 穷举表、§10.2 的
`BUILD-GATE-BLOCKED`/`EXE-REQUIRED` 标记、§10.6 的三码不变量与 `probeRc` 全部保持原样。

**回归（原文见 `docs/review/2026-12-07-gate-test-jobs/`）**：

| 组 | 用例 | 结果 |
|---|---|---|
| 默认 | 不带并发参数 | `cmd: cargo test --workspace -j 1`；note `JOBS=1（默认串行…）`；PASS / 0 |
| 覆盖 | `-TestJobs 4` | `-j 4`；note 含「**显式并行 4**」+ PDB 1.1–1.27 GB / ~400 MB 风险；PASS / 0 |
| 兼容 | `-Jobs 3` | `-j 3`；note 同上；PASS / 0 |
| 冲突 | `-Jobs 2 -TestJobs 4` | `-j 4`；note 含「⚠ 参数冲突：-Jobs=2 与 -TestJobs=4…按 -TestJobs=4 执行」 |
| 排除 | `-ExcludeDesktop` | `cargo test --workspace --exclude tl-desktop -j 1`；排除说明保留 |
| 语义 | `-SelfTest pass/fail/rcmismatch/inc/blocked` | **改前后同结论**：0/PASS、1/FAIL、3/INC+`GATE-SELFCHECK-FAIL`、3/INC（未知值）、3/INC（`BLOCKED`） |
| 语义 | `TL_NO_BUILD=1 -Stage test` | FAIL rc=4 + `BUILD-GATE-BLOCKED: test`，进程 1 |
| 语义 | `-Stage asserts` 缺 `-Exe` | FAIL rc=2 + `EXE-REQUIRED: asserts`，进程 1 |
| 语义 | `-Stage asserts -Exe <20C8F661…>` | **INCONCLUSIVE rc=3 probeRc=1**（与改前逐字一致） |

**并发度实测证据的来源限制（照实写）**：上表前五行用**`cargo` 影子**（一个只回显参数并 `exit 0` 的 `cargo.cmd`）+ `-NoToolFallback` 取得，
目的是**在不触发任何真实构建**的前提下证明"传进 cargo 的 `-j` 到底是多少"。影子只能证明**命令构造**，不能证明构建行为；
后者由 15:00–15:37 的实跑数据（PDB 大小、内存、写盘时刻）承担。
**注意**：`-NoToolFallback` 是必须的——脚本的"环境补救"会把真实 `~/.cargo/bin` 塞回 PATH 并**盖掉**影子，
若不关掉，影子测试会变成真的 `cargo test`（2026-12-07 15:40 我踩过这个坑，见报告 §5）。

**Leader 裁定（2026-12-07 16:31，随 `TL-GATE-TEST-JOBS` 验收一并落定）**

| # | 裁定 | 含义（照抄引用即可，不再重开讨论） |
|---|---|---|
| R1 | `-j 1` 的**真实收益仍未实测** ⇒ 补跑项保留 | build2 出结果后跑一次 `-Stage test -ExcludeDesktop`（`-j 1`）并贴内存/耗时曲线。**在此之前不得把「命令构造正确」写成「内存收益已验证」** |
| R2 | **「严格单 bin（`--test` 逐 bin）」明确不做**（否决项） | 目标是「跑完且不被自己压死」，`-j 1` 已解决；逐 bin 会改变产物复用与耗时结构，收益不确定、风险更高。以后再有人提，引用本条，**不要重开讨论** |
| R3 | `-Jobs` 默认 2→1 的公告**不广播全队** | 本节已写即够；复跑启动说明里补一句即可（广播会唤醒每个成员各跑一轮，开销与团队规模成正比） |

---

## 11. runner 判定顺序：**`matlab:false` 不保护报错用例**（2026-12-07 18:0x，runtime-lead 实测发现；本单只落文档事实，不改代码）

> **位置说明**：本节独立成节、不并入 §8。§8 是 `tools/gates.ps1`（门禁）的判定值穷举表；本节讲的是 `tests/toolbox_compare.mjs`（对拍 runner）的**度量口径**，是另一条度量面——两者混在一张表里会造成"同表不同工具"的误读。

### 11.1 现行顺序（代码事实，`tests/toolbox_compare.mjs`，2026-12-07 18:0x 现盘行号）

```
:713  } else if (c.kind === "abnormal") {      // abnormal 桶规则（TL 报错＝按预期 ⇒ PASS/WARN）
:724  } else if (!tl.ok) {                      // ← normal / boundary 桶：TL 报错先到这里
:725      if (!noMatlab && c.matlab && ml && !ml.ok) {  // 仅「c.matlab 为真」才可能 WARN
:729      } else { verdict = "FAIL"; ... }              // ← matlab:false 落这里
:732  } else if (noMatlab || !c.matlab) { verdict = "SKIP"; }  // ← SKIP 要求 tl.ok 为真
```

**关键点：`:724` 早于 `:732`**。`:732` 的 SKIP 分支带隐含前提 `tl.ok === true`，因为走到它说明前面的 `!tl.ok`（`:724`）与 `abnormal`（`:713`）都没命中。

**行号漂移登记（2026-12-07 18:4x，runner 按裁决 A 加 `matlab:false` 短路之后；**上文代码摘录按旧 sha `DDE14800` 记录，不改写**）**

现行 runner = **`97640FDA208B8F3C4CB9941DB77EBD8498D37121F74D87E9B3943BC594ED41B1`**（51,451 B / 964 行，口径 B），本组只读复核：

| 分支 | 本 §11.1 摘录中的旧行号 | **现行行号** | 说明 |
|---|---:|---:|---|
| abnormal 桶 | `:713` | **`:713`** | 未漂移（`c.kind === "abnormal"` 仍在 :713） |
| **新增：`matlab:false` 短路** | —（不存在） | **`:736`** ⇒ `:737 verdict = "SKIP"` | 本次修复点，位于 `!tl.ok` 之前 |
| `!tl.ok`（TL 报错） | `:724` | **`:740`** | +16 |
| 原 SKIP 分支 | `:732` | **`:748`** | +16（`:749 verdict = "SKIP"`） |

⇒ **§11.1–§11.2 所描述的"`:724` 早于 `:732`"结构已不存在**：现在 `:736` 的短路先命中，`matlab:false` 的报错用例在 `:737` 直接记 SKIP。**§11.1–§11.3 的表述保留为"修复前状态"的历史记录**（`gaps.md` K58 等引用旧行号处同理），**引用时以本登记 + `docs/testing/artifact-freeze.md §6.8` 为准**；转桶实测（88 条：PASS 18 / FAIL 0 / WARN 6 / SKIP 64）与"64 条是上界≠实测 1 条"的说明也登记在 §6.8。

**结构判据（优于行号，改尺子后仍然有效）**：`matlab:false ⇒ SKIP` 的那段**必须**出现在只写 `!tl.ok` 的那段**之前**；用 `Select-String -Path tests\toolbox_compare.mjs -Pattern '!tl\.ok|!c\.matlab'` 看两行的相对顺序即可判定。

### 11.2 语义后果（这是本节要登记的缺陷事实）

**normal / boundary 桶里，`matlab:false` 的函数只要 TensorLab 侧报错，就落 `:729` 判 `FAIL`**，而"本机不与 MATLAB 对拍、该判 SKIP"的语义根本没生效。
`:725` 的 WARN 分支显式要求 `c.matlab` 为真，所以 `matlab:false` 连"双方均报错"的 WARN 通道也走不到，直接 FAIL。

**已发生的受害者**：e1 构建下的 **`simulannealbnd-boundary-4`**——TL 侧报 `Not enough input arguments.`（该错误的上下文敏感性见 `docs/gaps.md` **K56(b)**），runner 判 **FAIL**；而该函数 `matlab:false`（`tests/toolbox_cases/optimization.json:184`），按口径本应是"未校验/SKIP"。

### 11.3 暴露面（静态统计，读 `tests/toolbox_cases/*.json`，未执行 runner / 未跑 MATLAB）

`matlab:false` 的函数共 **12 个**，落在 `:724 → :729` 路径上的 **normal+boundary 用例 = 64 条**（normal 36 + boundary 28），另有 abnormal 24 条走 `:713` 桶规则：

| 文件 | 函数 | normal | boundary | abnormal |
|---|---|---|---|---|
| control.json | `allmargin` | 3 | 2 | 2 |
| control.json | `kalman` | 3 | 2 | 2 |
| elmat.json | `maxNumCompThreads` | 3 | 2 | 2 |
| image.json | `imnoise` | 3 | 2 | 2 |
| numerics.json | `btri` | 3 | 2 | 2 |
| optimization.json | `ga` | 3 | 3 | 2 |
| optimization.json | `particleswarm` | 3 | 3 | 2 |
| optimization.json | `patternsearch` | 3 | 3 | 2 |
| optimization.json | `simulannealbnd` | 3 | 3 | 2 |
| signal.json | `istft` | 3 | 2 | 2 |
| signal.json | `pspectrum` | 3 | 2 | 2 |
| signal.json | `stft` | 3 | 2 | 2 |

> 口径：`matlab:false` 来自 `toolbox_compare.mjs:218` 的 `matlab: fn.matlab !== false`（缺省为真）；全库另有 12 个函数**缺该字段**（按默认 true 处理），不计入上表。

### 11.4 这是不是设计意图？——**能确证的只有"口径冲突"，"缺陷"尚待裁定**

**证不出"设计意图"的理由（代码侧）**：`:725` 显式要求 `c.matlab`、`:713` 给 abnormal 单独开门，说明作者是有意识地按 `matlab` 标志分流——但**没有任何一处**表达"`matlab:false` 也豁免 TL 自身报错判定"。实现事实上把 `matlab:false` 解释为 **"只关掉对拍，不关掉 TL 报错判定"**。

**证不出"不是缺陷"的理由（文档侧）**：用例集自己的 note 把 `matlab:false` 说成"判 SKIP＝未校验"，三处现状：
- `tests/toolbox_cases/optimization.json:145`（`particleswarm`）："本组维持 matlab:false：**判 SKIP＝未校验**，不得当作「两侧一致」"；
- `tests/toolbox_cases/elmat.json:62`（`maxNumCompThreads`）："matlab:false …对比降级为 **SKIP/PASS**"；
- `tests/toolbox_cases/numerics.json:23`（`btri`）："按 toolbox-testing-guide §0.2 置 matlab:false → **正常/临界用例判定 SKIP**"。

⇒ **可确证的结论**：**代码与用例 note 对 `matlab:false` 的语义说法不同**（note 说"判 SKIP"，实现在 TL 报错时判 FAIL）。**不能由"顺序"单独推出"缺陷"**，因为先决问题是口径本身：

| 若裁定 | 则 | 影响范围 |
|---|---|---|
| **`matlab:false` 应豁免 TL 报错判定**（即 note 的说法为准） | **缺陷成立**：现行实现在 64 条 normal+boundary 用例上，把"未校验"记成"失败" | 上表 12 个函数；已发生 1 例（`simulannealbnd-boundary-4`）。**分桶计数会被这类 FAIL 抬高 FAIL 数** |
| **不豁免**（TL 报错就是失败，与是否对拍无关） | **不是缺陷**，但必须**统一措辞**：改 3 处 note 或改 guide §0.2，否则同一条度量口径存在两种说法 | 文档/口径层，无计数影响 |

**用户裁决（2026-12-07 18:37）= A —— `matlab:false` 应豁免 TL 报错判定（以用例 note 的口径为准）**

- **裁定后果**：**缺陷成立**（不是"不豁免、只需统一措辞"那一支）。现行实现在 **64 条 normal + boundary 用例**上，把「未校验」记成了「失败」。
- **受害面（静态统计口径见 §11.3）**：**12 个 `matlab:false` 函数 × 64 条 normal + boundary 用例**（normal 36 + boundary 28）；abnormal 的 24 条**不走本缺陷路径**（它们先进 `:713` 的 abnormal 桶），不得并进来算。
- **已发生实例**：`simulannealbnd-boundary-4`（`:724` 早于 `:732` 的直接命中）。
- **修复单**：**`TL-RUNNER-MATLABFALSE-SKIP`（toolbox-lead）**。修法二选一，上文已列：**顺序对调**（把 `:732` 的 `matlab:false` 分支提到 `:724` 之前）或 **`:724` 前加 `matlab:false` 短路**。两者都属"动判定顺序＝动度量口径（改尺子）"——**本裁决即对该改动的放行依据**。
- **修后必须连同这句一起引用**：该类由 **FAIL → SKIP**，而 **`SKIP` = 未校验** ⇒ **相关分段仍不得写「通过」**；`0 FAIL` 的成立条件**不变**，仍是 **`PASS ≥ 1` 且 `SKIP = 0` 且 `INC = 0`**。**"改判成 SKIP" 不是"变绿"。**
  - **边界补充（既有口径，非本次新增）**：`matlab:false` 的用例本来就落在「非 `matlab:true` 的 172 条」内（`docs/testing/shared16-rerun-scope.md §6`），**不在 3051 主范围**；故修后主范围分母不变，但**全量 3223 的 `SKIP` 数不会降到 0**——`SKIP = 0` 这个条件只对 **3051 主范围**谈。
- **时序说明**：本节标题与 L482 起的"尚待裁定"表述是**落文当时（18:0x）的状态记录**；裁决之后**以本块为准**，上文正文**不改写**（只追加本条）。
- **执行面落点**：复跑剧本 `docs/testing/frozen-rerun-runbook.md §5` 已同步为「口径已裁（A）：修复后该类应不存在；若仍出现 ⇒ 按**修复未生效/回归**报警，不再单列」，且 §1 前置检查新增「确认 runner 已含 `matlab:false` 短路，否则不得开跑」。

**本节不做的事**：**不改 runner 代码**（`:724`/`:729`/`:732` 一字未动）。修法有两条——**顺序对调**（把 `:732` 的 `matlab:false` 分支提到 `:724` 之前）或 **`:724` 前加 `matlab:false` 短路**——**动判定顺序等于动度量口径（改尺子）**，须另立单并先交用户裁决。

### 11.5 交叉引用与顺带更正

- **同一事实的 runtime 侧登记点**：`docs/gaps.md` **K56(b)**（K56 主行在 `gaps.md:153`，"归因锁档"小节在 `gaps.md:160`）；本节只登记 runner 侧的判定顺序事实，根因归 `TL-TRIAGE-SIMULANNEAL`。
- **顺带更正（引用口径）**：`gaps.md` K56 里写的 "abnormal 桶规则（`tests/toolbox_compare.mjs:608-618`）" **行号已失效**——现盘 `:608-618` 是 MATLAB 输出编码（`utf8` vs 旧 `gbk`）的讨论；**abnormal 桶规则现盘在 `:713-723`**。引用时以本节行号为准（行号会随文件变动，判断"是哪个分支"请以代码文本为准，不要以行号为准）。

## 12. 九项探针（P1–P9）首次执行结果：**P2 判 INC ⇒ 整体 `INCONCLUSIVE`（rc=3）**（2026-12-07 21:21，本节按原文登记，不改判）

> **一句话结论**：本次 `TL-EXE-ACCEPT-PRINTFG` 的 P1–P9 **整体判定 = `INCONCLUSIVE`（进程 `rc=3`）**，**不是 PASS**。九项里 8 项 PASS、**P2 = INC**。INC 按本文 §1 / §6 / §8 的既有语义处理——**未知/不可判定值不得静默放行**。**不得**把本次表述为"基本通过""除 P2 外通过""8/9 通过"一类可能被读成 PASS 的措辞。

- **权威原件**：`F:\软件开发\TensorLab\.tmp\kfixprintg\accept_printfg\l1_VERDICT.txt`（17 行，21:21:18 落盘；原文全文见下，符合 §7"没有落盘 raw 的 gates 结论不得引用"）。
- **受验对象**：`target\artifacts\tensorlab-printfg-614f2b43-20261207-211112.exe`——sha `614F2B43F23AB873029253778D60CF1874BBFB738297CCB714EFBD19CEFEA457` / 180,756,480 B / mtime `2026-12-07 21:11:12`（三元组另见 §3 与 `testing/exe-ledger.md` L33、E-8）。

### 12.1 原件全文（逐行抄录，不转述）

```
TL-EXE-ACCEPT-PRINTFG  P1..P9  result
exe     = F:\软件开发\TensorLab\target\artifacts\tensorlab-printfg-614f2b43-20261207-211112.exe
triple  = 614F2B43F23AB873029253778D60CF1874BBFB738297CCB714EFBD19CEFEA457 | 180756480 B | 2026-12-07 21:11:12
now     = 2026-12-07 21:21:18

P7  class=Q  PASS ledger row present (2 line(s)); assertions were restored 19:2x, before build3
P2  class=S  INC  P2 INC (82 hit line(s): cannot separate benign symbol names from real markers)
P3  class=Q  PASS 8 file(s) re-verified against the on-disk tree
P4  class=-  PASS mtime recorded only, not part of any verdict
P5  class=Q  PASS freshness 579.2 s >= 60 s
P6  class=Q  PASS sha256 + bytes + mtime all present
P8  class=-  PASS exponential degeneration, exe exit=0
P9  class=-  PASS exact integer printed; exe exit=0
P1  class=Q  PASS sha256/length identical before and after

VERDICT = INCONCLUSIVE  (rc=3)
reason  = no FAIL, but undecided: P2
```

### 12.2 逐门判定（登记口径：原样，不改措辞）

| 门 | class | 判定 | 原文要点 |
|---|---|---|---|
| P1 | Q | PASS | `sha256/length identical before and after` |
| **P2** | **S** | **INC** | **`82 hit line(s): cannot separate benign symbol names from real markers`** —— **判据无法区分「良性符号名」与「真实标记」；命中 82 行，未做分类** |
| P3 | Q | PASS | `8 file(s) re-verified against the on-disk tree` |
| P4 | - | PASS | `mtime recorded only, not part of any verdict` |
| P5 | Q | PASS | `freshness 579.2 s >= 60 s` |
| P6 | Q | PASS | `sha256 + bytes + mtime all present` |
| P7 | Q | PASS | `ledger row present (2 line(s)); assertions were restored 19:2x, before build3` |
| P8 | - | PASS | `exponential degeneration, exe exit=0` |
| P9 | - | PASS | `exact integer printed; exe exit=0` |

- **`VERDICT = INCONCLUSIVE (rc=3)`**，`reason = no FAIL, but undecided: P2`。
- **注意 `no FAIL` 不等于 PASS**：本次是"没有判失败，但有门判不出来"，正落进 §1 / §6 已定义的未定桶；按 §8 的映射**整体 `rc=3`**，**不可引用为通过**。

### 12.3 P2 = INC 的性质（只描述事实，不判该门对不对）

- P2 的判据是**源码/产物的标记扫描**；本次命中 **82 行**，工具自报**无法把「良性符号名」与「真实标记」分开** ⇒ 结论是**判不出来（INC）**，不是"扫到了问题"，也不是"没扫到问题"。**两种误读都必须防**。
- **因此**：本单不满足放行资格；`TL-EXE-ACCEPT-PRINTFG` 的九项门**仍未通过**，后续任何"已验收"的表述都不得引用本次结果。
- 相关待裁项登记在 `gaps.md` 的 `P2-CRITERION-UNDECIDABLE` 行（**先不指派、先不写修法**）。

### 12.4 硬线（Leader 2026-12-07 21:25 明令，本节据此写死）

- **任何人不得为了让 `VERDICT` 变成 PASS 去调整 P2 的判据。** P2 的问题是**"尺子分不清"**；**改判据 = 改尺子 = 让失败消失**，属禁止项。
- 要动 P2，只能走**用户裁决**并**另立单**（改尺子类改动必须先裁后改），且改动须按 §7"改前三元组 + 回执原文"留证。
- 82 行的分类取证由 numeric 侧提供，**原样呈用户裁决**；本组只负责登记，不替 P2 下结论、不替用户选方案。

### 12.5 小注：`gaps.md` 那次登记的**证据等级**（照 Leader 2026-12-07 21:28 口径原样落文）

> `gaps.md` **L199**（`P2-CRITERION-UNDECIDABLE` 行）为**纯插入式修改**（`old_string` = L198 末段，`new` = 同段 + CRLF + 新行），本机无 git、未留改前副本 ⇒ **只能给"纯插入构造 + 结构校验 + 关键片段全在"，不能给字节级 diff**；**不得据此声称做过逐字节比对**。

- **为什么要单列这条**：**结构校验能证明"没动别人"，不能证明"动的恰好只是这些字节"**。两者混为一谈，明天就会有人拿结构校验当 diff 用。
- 已做的结构校验（可复核）：`L198` 仍为 `| K-RUNNER-SHA | …本表**不逐条改写**旧行（只增不改） |`、`L198_LEN=553`、`FIELDS=7`、关键片段全在；`L197`/`L200`/`L201` 相对关系显示**下方整体恰好下移 1 行**；`CR=247=RAL`（CRLF 未被写坏）。
- **证据等级**：本条属**"未动他人"级**（范围可核），**不属"改了什么"级**（内容前后差异须靠改前/改后三元组或 diff，见团队约定 §7.3）。

## 13. 人工评审门对「结构性失效的字符串判据」的覆盖（2026-12-07 裁决①=A 的机制登记）

### 13.1 机制（一句话）

当某个门的**判据本身结构性失效**（不是"判错"，而是"分不清"）时，允许由**已登记的人工裁决**对该门给出结论。**此类覆盖只对那一次已登记的裁决生效，不自动适用于后续任何构建。**

### 13.2 本次实例（`TL-EXE-ACCEPT-PRINTFG` / P2）

- **门与判据**：P2 = 对受验 exe 做字符串扫描（`Select-String`），命中的行作为"造假标记"线索。
- **原判（未改）**：`INC` —— `P2 INC (82 hit line(s): cannot separate benign symbol names from real markers)`；整体 **`VERDICT = INCONCLUSIVE (rc=3)`**（原件与逐门见 §12）。
- **取证**：`docs/review/2026-12-07-exe-accept-printfg/P2-forensics.md`（16,410 B / 110 行，口径 B）——见 13.4 数据。
- **裁决**：用户 **2026-12-07 21:4x 裁决① = A（人工评审后裁 PASS）** ⇒ `TL-EXE-ACCEPT-PRINTFG` 放行依据成立。裁决页 `docs/review/2026-12-07-exe-accept-printfg/ruling-A-p2-human-pass.md` = **8,957 B / 95 行（口径 B）/ `5828AD71EA62B1EC4DCEF40E5275535318343B85028825721B68843719B83E18` / mtime `2026-12-07 21:52:36`**（本组 2026-12-07 21:55 独立复算，三项与 Leader 报值一致）。
- **看板状态的如实登记**：`TL-EXE-ACCEPT-PRINTFG` **仍为 `pending`**，`claim_task` / `complete` 两条路都被状态机拒（numeric 名下 active 槽位被 19:45 的 stale `TL-K2-INDEX-FORMS`(in_progress) 占着）⇒ **结单动作待 2026-12-08 补**。**即：裁决意义上已放行，看板意义上未结单**——两个口径都要写，不许只写其一。
- **关键区分**：`l1_VERDICT.txt` **仍记 `INC`**；这里的 PASS 来自**人工裁决**，**不是**把 INC 改判成 PASS，也**不是**判据变有效。判据缺陷另登 `gaps.md` **K59**。

### 13.3 适用范围（红线，必须与 13.1 一起引用）

- **只适用于已登记的人工裁决**，且登记必须具备四要素：**门号 + 受验 exe 三元组 + 裁决人与时间 + 裁决页路径**。缺任一项 ⇒ 覆盖不成立。
- **不自动适用于后续任何构建**：下一颗 exe 的 P2 仍按**原判据**跑；要再次覆盖，必须**再次登记裁决**。
- **不得**把本节读成"以后 P2 可以人工放过"——**不得**为未来的 exe 开空白通行证，**不得**让"人工裁决覆盖"成为默认路径。
- 与 §12.4 不冲突：§12.4 禁止"为让 `VERDICT` 变 PASS 去调 P2 判据"；本节是"**判据不动，结论由人裁**"，两件事。

### 13.4 实测数据（引用取证页，本组不重算；口径见下）

| 项 | 数 | 来源 |
|---|---:|---|
| 命中**位**数 | **242** | `l1_P2-classification.txt` 头行 `total_matches` |
| ├ rustc / stdlib | **138**（近距 132 + 远距弱归属 6） | 同上 |
| ├ 第三方 registry（`.cargo\registry\...`） | **65**（近距 62 + 远距 3） | 同上 |
| ├ **本项目路径**（`third_party\runmat\...` / `crates\...` / `apps\...`） | **7** | 同上；逐条见取证页 §2 |
| └ 未溯源（最近 token 只是裸文件名） | **32** | 同上 |
| **算术自核** | `138 + 65 + 7 + 32 = 242` | 与 `total_matches = 242` 一致 |
| 本项目 7 条的性质 | **全部**是英文单词 **`invariant`**（判据词 `variant` 是它的子串），位于本项目 panic / 错误消息**字面量** | 取证页 §2 |
| `fake` 命中 | **40** 条，**全部良性归因**：HDF5 fake-object 机制 **38**（`H5Ffake.c` 10 / `H5T.c` 4 / `H5S.c` 4 / `H5private.h` 20）+ GPU/驱动后端枚举串 **1**（`...swiftshaderllvmpipeFake map`）+ 第三方断言消息 **1**（`assertion failed: fake_iter.next().is_none()`） | 取证页 §3 |
| **值级造假标记**（`FAKE` / `fake_return` 一类） | **0** | 取证页 §3「两条 0」 |
| `.text` 命中 | **0**（**不作无罪证据**：字符串常量本就在 `.rdata` / `.data`） | 取证页 §4.2 |

- **口径提醒（不可互换）**：**242 是"匹配位"数，82 是"行"数**（exe 里一行 = 换行分隔的二进制 blob，一个 blob 可含 1–N 个位）。两个数不可互换、不可相加。
- **取证方法的天花板（照录，不美化）**：归属是**启发式猜测**，不是 PE 符号表/调试信息解析；"某字符串是否真会被打印给用户""某段代码是否执行过"**用串检判不了**——这正是 P2 原判据在二进制上**无区分力的根源**，也是本次需要人工门的原因。
- **不得**把本节数据读成"无造假标记的证明"：32 条未溯源、6+3 条为远距弱归属（2.4–10.8 KB）。


## 14. 树状态通告（2026-12-11 03:18:36–03:28，`lastwarn` 单的枝叶；本节由 team-leader 2026-12-11 03:25:52 令落）

> 自 **2026-12-11T03:18:36** 起 `toolbox/ml_lang_lastwarn/lastwarn.m` 曾被改名停用（`.disabled`），并于 **2026-12-11T03:28** 回退；**当前树状态正常**（回退后 592 B / LF 18 / CR 0 / `00A09A3E9EF282D53BAD7C22DB92970FB2C179E13809E3A23512B86078BEBF47`，mtime 仍 2026-11-22T16:02:14.542）。`lastwarn` 的对齐验收见 `TL-L2-L7-LASTWARN-WIRE` 结单。

- **为什么写在这里**：停用窗口内，`tests/toolbox_cases/lang.json` 的 7 格（N1–N3 / B1 / B2 / A1 / A2）会因 `Undefined function: lastwarn` 由 PASS 变 ERR —— 该红是**人工制造**的，不是缺陷。**若你的 raw 落在 03:18:36–03:28 之间且这些格红，按本条作废重跑，不要登记为缺陷。**
- **判定不变量（本通告不动任何判据）**：`INCONCLUSIVE` 永远不是通过（§1）；本节只解释一段窗口期的红，既不放松也不收紧任何 stage。
- **同期的第二类假绿（一并提示）**：窗口内工作树里曾同时出现未编译的 `warning.rs` / `lastwarn.rs` / `mod.rs` 改动 —— **「`.rs` mtime 变了」不等于「代码已能编进去」**，门禁读数只认已落盘的 exe + 台账树状态（§10.5），不认源码 mtime。
- **对齐结论的唯一出处**：`TL-L2-L7-LASTWARN-WIRE` 结单；本节**不含**任何对齐判断。
- **（2026-12-11 03:39:47 追加）构建期树占用：与「停用窗口」同类，都属于「不可用作基线」** —— runtime 侧构建窗口在跑（`cargo` 的 **`StartTime`=2026-12-11 03:14:20**、新 `rustc` 的 `StartTime`=2026-12-11 03:35:36、旧 `rustc` **PID 12292** 的 `StartTime`=2026-12-11 03:24:33 —— 该三项时刻**采于 2026-12-11T03:38、来源=`Get-Process` 的 `StartTime` 字段**；PID 12292 在采样时**仍在进程表内、无退出时刻可读**。**`03:24:33` 是启动时刻，不是结束时刻**；上一版这里写成「活到 03:24:33」是**缺字段名导致的读错**，已按 R15 补例订正），`target\debug\tensorlab.exe` 的 **mtime 仍是 01:45:10.828（不是本次构建产物）**。⇒ **截至 2026-12-11T03:39:47，凡以工作树 `.rs` 或该 exe 为基线的门禁结论都不可用**；不是谁写错了，是**树在动**。读数前请自行现采 mtime / pid，**不要把本行当现值**。

## 15 阴性结论审计标记（2026-12-11T03:58 platform-eng；引本文件 §1.1 / §7 / §9 之前先读本节）

- **审计来源**：`docs\review\2026-12-11-negative-claims-audit\NEGATIVE-CLAIMS-AUDIT-R1.md`（13 条清单）。本节**只标判级，不改本文件任何既有句子**（R8 只增不改）。
- **重要更正（平台侧自己的错）**：§1.1 的表（`:44` / `:45`）**不是阴性结论，是「SKIP 触发条件」规则表** —— 审计初稿曾把它读成「本机无 node」的历史断言，**该读法已撤回**。`:44` 说的是「门禁代码在什么条件下 SKIP」，不是「这台机器没有 node」。
- **实证：node 一直可用；历史「本机无 node」源自观测通道错误。** `docs\review\P0A-gates-raw.md:20` / `:42` 的原始证据是 `bash: line 1: node: command not found` —— 那是 **WSL bash 通道**的报错；**同一文件 `:308` 已记 `node | v22.22.2`**（Windows 侧实测）。同一份日志里两种结果并存 ⇒ 「本机无 node」是**用错通道得出的伪因**，与本轮「本机无 git」（只查 PATH）同族。该轮 `compare` 的真实阻断原因是 **`cargo build` 无 crate 缓存**（文件 `:85` 自己写明了），不是 node。
- **现采（2026-12-11T03:52–03:56 只读）**：`node` → `F:\Program Files\WorkSwarm\resources\backend\runtime\node-runtime\node.exe`（创建 **2026-12-06T18:24:45**）；PATH 另含 `D:\Program Files\nodejs\`，其 `node.exe` 创建 **2026-03-24T02:46:18**；`node -v` = **v22.13.0**；`npm` → `C:\Users\admin\.jiuwenswarm\runtime\npm\bin\npm.cmd`。
  **⚠️ 版本会变**：12-07 那轮是 **v22.22.2**，今日 03:51 是 **v22.13.0** ⇒ 版本不能跨时刻假设。
- **`msedgedriver`（`:45` ③）**：本轮**已扫 4 处**——`%LOCALAPPDATA%\Microsoft\EdgeWebDriver`（**目录本身不存在**）、项目 `tools\`、`Program Files (x86)\Microsoft\Edge\Application`（只有 `msedge.exe`，**无 msedgedriver**）、项目 `tools\msedgedriver.exe` **未找到**。**未扫**：`%LOCALAPPDATA%` 全树、用户下载目录 ⇒ 只能写「**已扫 4 处未找到，未穷举**」，**不得写「不存在」**。另：**Edge 本体已装**（`Program Files (x86)\Microsoft\Edge\Application\msedge.exe` 存在），**Chrome 未装**（`C:\Program Files\Google\Chrome\Application\chrome.exe` 不存在）。

**分母边界（硬话；跨这两段引用数字时必须遵守，team-leader 2026-12-11T03:52 令落）**

> `compare` / `gui` 两段的分母**不是**「node 可见之日」变更的 —— node 一直可用（见上）；真正的变更是**观测通道**从 WSL bash 换到 Windows 侧。
> ⇒ **跨 2026-12-07 之前那段的 `SKIP` / `BLOCKED` 与之后的 `PASS` / `FAIL` 计数禁止直接比较**；任何跨边界比较必须同时标注当次 **node 的观测通道 + 实际版本**（例：`WSL bash 通道 → command not found` / `Windows 侧 v22.22.2` / `Windows 侧 v22.13.0`）。
## 16 通道与解析路径（2026-12-11T04:03 platform-eng；报「工具不存在 / 某版本」前先读本节）

### 16.1 通道清单（写死；不许再用「通道」二字泛指）
1. `WSL bash`（`bash -c`、`C:\Windows\system32\bash.exe`）
2. `PowerShell`（本机 PS 5.1 进程内）
3. `cmd`
4. `计划任务`（`schtasks` 起的独立会话，PATH 与交互式不同）
5. `MCP`（外部服务进程）
6. `宿主内嵌`（宿主 App 自带 runtime / 内嵌 node）

**没有清单时，「通道」只是又一个形容词。** 缺通道描述一律按「未穷举」处理（坑 61 旁支·补 / ·再补）。

### 16.2 解析路径判据（与通道同级，缺一不算）
报「某工具不存在 / 某版本」前必须同时给出三件：
- **哪个通道**；
- **`Get-Command <name> | Select-Object -First 1` 的 `.Source`**（解析到的绝对路径）；
- **版本开关的原始输出**（`-v` / `-V` / `--version`）。

**只记版本不记路径 = 没记**：同一台机器上两个不同的 node 都会答「我有 node」。

### 16.3 本机实测（2026-12-11T03:59，通道 = PowerShell 进程内）
| 项 | 值 |
|---|---|
| `Get-Command node` → `.Source` | `F:\Program Files\WorkSwarm\resources\backend\runtime\node-runtime\node.exe` |
| 该文件 `-v` | `v22.13.0` |
| `D:\Program Files\nodejs\node.exe` `-v` | `v24.14.1` |
| PATH 中 `...\node-runtime` 位置 | 第 **3**、**8** 项 |
| PATH 中 `D:\Program Files\nodejs\` 位置 | 第 **22**、**38** 项 |
| 12-07 raw 记的版本 | `v22.22.2`（`docs\review\P0A-gates-raw.md:308`） |
| 第三处解析候选（`Get-Command node -All` 第 3 项，2026-12-11T04:06 现采） | `C:\Users\admin\.jiuwenswarm\runtime\npm\global\node.exe`，`v22.13.0`，83,208,848 B，mtime 2025-01-06T17:06:22 | 
| PATH 条目总数 | 48（`node-runtime` 在 3、8；`D:\...\nodejs\` 在 22、38） |

**只记版本，三个 node 都叫『有 node』。** —— 这句是本节的判据原话（team-leader 2026-12-11 04:04 要求原样保留）。

⇒ **`v22.22.2` 的承载者未定位**：现存两处都不是它 ⇒ 当时解析到的是**第三个位置**，本表未穷举。**这本身就是「必须记路径」的证据** —— 只记版本，三个不同的 node 都叫「有 node」。
⇒ 「node 从 `v22.22.2` 降到 `v22.13.0`」**不是降级**，是 PATH 顺序变了（宿主 runtime 插在 D 盘安装位之前）。

### 16.4 门禁侧落实（只打印，不改判定）
- 落点：`tools\gates.ps1` 的 `deps` 阶段，在 ` = Resolve-Browser` 之前、`foreach ( in )` 之后插入一段 `Write-Host`，逐个打印 `cargo / rustc / rustfmt / cmake / cl / node` 的 `.Source`。
- **不动**：判定逻辑、汇总表列、`` 行数（表格行数变化会破坏下游解析）。
- 实跑证据（2026-12-11T04:04，`powershell -NoProfile -ExecutionPolicy Bypass -File tools\gates.ps1 -Stage deps`）：输出含 `node -> F:\Program Files\WorkSwarm\resources\backend\runtime\node-runtime\node.exe`；`deps` 行 `INFO — rc=—`，进程 **rc=3**（`deps` 属 INFO 档，符合 §1）。
- 文件指纹：改造前 **50,870 B / `8cc2edd5…`**；改造后 **51,751 B / LF 941 / CR 941 / BARE_LF 0 / `830f4482…`**（`ce1f6dfc…` 是块内注释节号订正前的中间值，已被取代）。
- ⚠️ 该文件是 **UTF-8 with BOM**。用 `New-Object Text.UTF8Encoding($false)` 整文件重写会**静默抹掉 BOM**，PS 5.1 随后按 ANSI 读 ⇒ 中文串乱码、`powershell -File` 抛解析错（本机实测落在 `gates.ps1:117 字符:56`）。**写回前先读原 BOM，按原样写**（本例用 `UTF8Encoding($true)` 才把文件还原到 `8cc2edd5…`）。
## 17 格表分母口径：`32` 是格表数，`33` 是「把阶段检查点一起数了」（2026-12-11T04:22 platform-eng）

- **正确定义**：格表集合 = **`tests\toolbox_cases\*.json`**，当前 **32** 个（六种口径同值：`-Filter *.json` / 含隐藏 / 全部条目 / `[IO.Directory]::GetFiles` 顶层与递归；该目录**无子目录、无其他后缀**）。
- **`33` 的来源（已复现，可复核）**：把扫描根取成 **`tests\`** 再递归 `*.json` ⇒ **33**，差额 **1** 个 = **`tests\sicpvt\_sict_stage14_ckpt.json`**（984 B / mtime 2026-11-08T20:36:58.995）。
- **定论**：该文件是 **SICP-VT 阶段检查点**，**不是格表**，**永不进格表分母**。凡看到「33 个格表」即按本条订正为 32；「数的范围 ≠ 声称的范围」是本条要防的唯一错误。
- **连带口径**：`git ls-files tests/toolbox_cases` = **5**（`control` / `image` / `optimization` / `signal` / `stats`）⇒ **5 入库 / 27 未跟踪**，分母 32。**「仅入库 5 个」必须以 32 为分母写，不得以 33 为分母。**
- **本条不改任何 stage 判据**，只固定分母。
## 18 abnormal 桶：只判「报没报错」，既不校错误 id、也不比数值（2026-12-11T05:0x platform-eng，机制缺口）

- **定性**：本节记的是**门禁机制缺口**，**不是**某个成员的实现差距。凡「某函数 abnormal 格 PASS」的表述，都不构成「错误行为已对齐」的证据。
- **代码事实**（现读 `tests\toolbox_compare.mjs`）：判定链顺序为 `:692 knownInvalid` → `:697 TIMEOUT` → `:701 CRASH` → `:707 !tl` → `:714 内核限制` → **`:718 kind === "abnormal"`** → `:741/:745 !tl.ok` → `:753 noMatlab || !c.matlab` → `:759/:762 MATLAB 侧` → **`:765-796` 才读 `c.compare`**。
  - 缺口一「**不校错误 id**」：`:718` 命中后，`tl.ok` ⇒ `WARN`（`:720`）；`!tl.ok` ⇒ **只写 detail（`:723`），`verdict` 保持 `:687` 的默认 `"PASS"`**。⇒ **TensorLab 报什么 identifier 都算「按预期报错」**。
  - 缺口二「**不比数值**」：`:718` 在 `:765` **之前** ⇒ **abnormal 永远到不了数值比对**。`c.matlab` 为真时对照只用于把「TL 没报错」抬成 `WARN`，数值一分不比。
  - `:724` 的追加 `WARN` 需 `c.matlab && ml && ml.ok`；`matlab:false` 的条目**永不命中**该行。
- **实例（2026-12-11，`imnoise`）**：R2026a 真 identifier `images:imnoise:tooManyPoissonInputs`（toolbox-lead 实测，`J=imnoise(A,'poisson',1)`）在本门禁里**无断言载体**；TL 现报 `images:imnoise:unknownNoiseType` 也照样 PASS。⇒ 接线时要照抄 R2026a 的 identifier，但**门禁不会替你守这一条**。
- **分母要三记（与本节同因）**：`3,248` 是「**格表登记数**」，不是判别力。按 `:718`/`:753`/`:765` 逐例归类（2026-12-11 全量派生，四桶和 = 3,248，EXPECT/ACTUAL 双记相等）：
  - **带数值断言 2,221（68.38%）**：`normal/boundary` ∧ `matlab:true` ∧ 非 graphics ∧ `compare` 非空 ⇒ 只有这一档会走到 `:765`。
  - 执行但 `compare` 为空：**0**。
  - **SKIP 108**：`normal/boundary` × (`matlab:false` 显式 52 + graphics 强制降级 56)。
  - **abnormal 919，永不比对**：其中 **877 例有 MATLAB 对照也不比数值**，42 例无对照（`:724` 不命中）。
  - ⇒ 今后凡报分母，写明**登记数 / 执行数 / 带数值断言数**三档；只报 3,248 会把 919 + 108 例当成绩效。
- **推论（写用例时必守）**：想让「某越界输入必须报某个 identifier」成为门禁能力，**格表表达不了**，必须新增机制（expected-error-id 断言或独立分桶）；在此之前，任何「abnormal PASS」只能读作「报了错」，**不得读作「报对了」**。
- **本节不改任何 stage 判据、不改 runner 代码**，只固定读法与分母口径。

### 18 补（2026-12-11T05:0x，可判句 + 边界 + 一处数字订正）

**可判句（照此读，不再描述式表述）**：

1. `tests\toolbox_compare.mjs:718` 的 `c.kind === "abnormal"` 分支**早于** `:765` 的 `c.compare` 循环 ⇒ **abnormal 永不进入数值比对**（不是"通常不比"，是"到不了"）。
2. `:718` 命中后只判「**是否报错**」：`tl.ok ⇒ WARN`（`:720`）、`!tl.ok ⇒ verdict` 保持 `:687` 的 `"PASS"`（`:723` 只写 detail）⇒ **不校 error id**；因此 **877 例有 MATLAB 对照的 abnormal 只提供「报没报错」一个自由度**。
3. **边界（必 PASS 的具体样本）**：`imnoise(A,'poisson',1)` 在 R2026a 报 `images:imnoise:tooManyPoissonInputs`，TL 现报 `images:imnoise:unknownNoiseType` ⇒ **两者 identifier 不同，本门禁下该格仍必 PASS**。谁想说「该格已对齐」，必须出示 id 级证据，不能用本门禁的 PASS。

**数字订正（本节正文「`matlab:false` 显式 52 + graphics 强制降级 56」按 R8 保留原句，以本行为准）**：
SKIP 108 的正确两栏是 **有意豁免 68 + 工具能力不足被迫降级 40**（逐函数派生，见 `docs\review\2026-12-11-matlabfalse-census\census3.out.txt`）。原「52」的错因：用 `94 − 42` 计算，把 abnormal 侧的 26 误按 42 扣除；`94 = 68（E1）+ 26（A1）`、`56 = 40（E2）+ 16（A2）`。

**补两个口径数**：`执行数 = 3,248 − 108 = 3,140`（abnormal 计入执行、不计入数值断言）；故三记完整形为 **登记 3,248 / 执行 3,140 / 带数值断言 2,221**。

## 19 原生 rc 与规范 rc 分离（2026-12-21 platform-eng；本机验收 `cargo fmt` rc=1 / `gates.ps1` 强制 rc3 事故的根因之一）

**现象（2026-12-20 本机验收，HEAD `466f6be`）**：`gates.ps1` 那一轮 `cargo test` 原生退出码 **101**（cargo 的"测试失败"约定值），`Invoke-Gate` 把它原样写进汇总表 `退出码` 列 ⇒ 判定/rc 一致性自检按「FAIL 的 rc 必须 ∈ {1,2,4}」判**越界** ⇒ `GATE-SELFCHECK-FAIL` ⇒ **强制整体 INCONCLUSIVE（rc=3）**。
结果：**一次真实的红被钉成"未定"**，而且"门禁自身故障"的说法还会让人去查脚本，查了也查不出——脚本没错，是把两个不同量塞进了同一个 `rc=`。

**根因**：`rc=` 同时承载了两个语义层。

| 层 | 值域 | 谁能决定 | 用途 |
|---|---|---|---|
| 表示层（原生工具 rc） | 任意（`cargo test` 101、MSBuild 1、bash 127/137…） | 各工具自己 | 留痕、排障 |
| 判定层（规范 rc） | `PASS⇒0`、`FAIL⇒1`、`INCONCLUSIVE⇒3`、`SKIP/INFO⇒—`；行内特例 `4`=构建闸拒绝、`2`=asserts 缺 `-Exe` | **本文件 §1 / §10** | 进 Summary 行 = raw 汇总表 `退出码` 列 = stdout `rc=`，供自检 |

**改法（只归一化表示层，判定层与自检判据一字未改）**：

1. `Invoke-Gate` 先取 `$toolRc`（原生），再算 `$verdict`，**存进 Summary 的是规范码** `$rc = PASS?0:1`。
2. 原生值单独出现：raw 正文新增一行 `- 原生工具退出码（表示层）：**101**（≠ 规范码；此处只作留痕，不参与判定与自检）`；stdout 汇总行以 `toolRc=101` 追加在 `rc=1` 之后。
3. `Write-Summary` 的自检逻辑**未改**：合法集合仍是 `FAIL ⊂ {1,2,4}`，越界/未知判定值仍 `GATE-SELFCHECK-FAIL` + 强制 `rc=3`。
4. **不采用"把 101 加进白名单"**：那等于让"表示层有多少种 rc"决定"判定层合法值"，下一个工具（MSBuild 1、bash 137）又要再改一次尺子。

**实测（负对照：`PATH` 前置一个 `exit 101` 的假 `cargo`，只跑 `-Stage layers`，不构建、不联网；raw 见 `docs/review/2026-12-21-batch1-fmt-gate-rc/`）**：

```text
改前（HEAD 466f6be 的 gates.ps1）
EXITCODE=3
layers     FAIL   0s     rc=101
=== 结论：INCONCLUSIVE ｜ PASS=0 FAIL=1 SKIP=0 INCONCLUSIVE=0 INFO=0 ｜ 整体退出码=3 ===
GATE-SELFCHECK-FAIL: layers: FAIL 的 rc=101 不在 {1,2,4}

改后（本节这一版）
EXITCODE=1
layers     FAIL   0s     rc=1 toolRc=101
=== 结论：FAIL ｜ PASS=0 FAIL=1 SKIP=0 INCONCLUSIVE=0 INFO=0 ｜ 整体退出码=1 ===
（raw） - 判定退出码（规范层）：**1** → **FAIL**
（raw） - 原生工具退出码（表示层）：**101**（≠ 规范码；此处只作留痕，不参与判定与自检）
```

**自检回归矩阵（改后，`-SelfTest` 只注入合成判定行、不跑任何 stage）**：

| 注入 | 期望 | 实测 |
|---|---|---|
| `pass` | PASS / rc=0 | `EXIT=0`，`结论：PASS` |
| `rcmismatch`（坏行：PASS 却带 rc=1） | **必须失败** ⇒ `GATE-SELFCHECK-FAIL` + rc=3 | `EXIT=3`，`GATE-SELFCHECK-FAIL: selftest-rcmismatch: PASS 的 rc=1，应为 0` |
| `skip` | rc=3 | `EXIT=3` |
| `blocked`（历史未知值） | rc=3 + 未知判定值点名 | `EXIT=3`，`GATE-SELFCHECK-FAIL: selftest-blocked: 未知判定值 'BLOCKED'` |
| `info` | 0 PASS ⇒ rc=3 | `EXIT=3` |
| 真实 `-Stage fmt` | 当前树 fmt 已修 ⇒ PASS / rc=0 | `EXIT=0`，`fmt PASS 1s rc=0 toolRc=0` |

**判读要点**：看到 `rc=1 toolRc=101` 要读成「**stage 失败**（规范码 1），失败原因是工具原生返回 101」，**不是**"门禁故障"；`GATE-SELFCHECK-FAIL` 从此只应出现在**真的**判定/rc 映射被写坏时（如 `-SelfTest rcmismatch`）。

**补充实测（真实 cargo，非替身）**：云端沙箱无 C 链接器（`error: linker 'cc' not found`）⇒ `cargo run -p xtask -- layers` 原生 **rc=101**，改后脚本输出 `layers FAIL 6s rc=1 toolRc=101`、`EXITCODE=1`。同一颗原生 101，**改前读作"门禁故障/未定"，改后读作"stage 失败"** —— 这正是本节的语义修正。
注意：该 101 是**环境缺件**（不能编译）而不是"分层被破坏"，所以它只能证明 rc 映射修好了，**不能**当作 `layers` 门禁通过的证据。

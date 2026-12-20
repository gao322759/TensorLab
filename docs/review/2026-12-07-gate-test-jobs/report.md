# `TL-GATE-TEST-JOBS` 交付报告：`test` 阶段并发默认值收口

> 日期：2026-12-07 15:3x–15:5x ｜ 执行：platform-eng-lead ｜ 范围：只改 `tools/gates.ps1` + 两份文档
> 证据包：本目录 13 份 raw（`T1`–`T5` 并发度，`R1`–`R8` 语义回归）

---

## 1. 交付物

1. **`tools/gates.ps1`**（唯一代码改动）
   - 新增参数 `-TestJobs`（默认 `0` = 未指定 ⇒ 串行）；`-Jobs` 降级为**兼容别名**（默认值 `2 → 1`）。
   - 新增 `Get-EffectiveTestJobs`（解析优先级：`-TestJobs > 0` ＞ `-Jobs` ＞ 1）与 `Get-TestJobsNote`（note 文本）。
   - `Invoke-Test`：命令改为 `cargo test --workspace [--exclude tl-desktop] -j <有效并发>`；note 固定写 `JOBS=<n>`，
     `n>1` 时追加「显式并行 + PDB 1.1–1.27 GB / ~400 MB 内存打穿」风险提示；`-Jobs` 与 `-TestJobs` **都被显式传且不等**时追加冲突说明。
   - `Begin-Run` 的「阶段参数」行新增 `-TestJobs x；test 有效并发=y`（可回溯）。
   - 新增脚本级 `$script:JobsExplicit = $PSBoundParameters.ContainsKey('Jobs')`——因为 `-Jobs` 有默认值 1，
     **不能靠值判断"是否显式传入"**（否则默认场景会误报参数冲突）。
2. **`docs/testing/gates-semantics.md` 新增 §10.9**：默认并发契约、覆盖方式、为何默认串行（含本次实测内存数据）、回归表、证据来源限制。
3. **`docs/kernel-notes.md` 新增坑 37**：并行 test bin 链接打穿内存（现象 / 根因 / 危害 / 正确做法 / 判据）。

**未改动**：`Invoke-Gate`、`Show-SummaryLine`、`Write-Summary`、`Assert-CanBuild`、判定→rc 映射、`probeRc`、fail-closed 逻辑、`asserts` 全部逻辑；未动 tol / runner / 用例 / 业务代码。

---

## 2. 证据

### 2.1 并发度（用 `cargo` 影子 + `-NoToolFallback`，**不触发真实构建**）

| 用例 | 命令行 | 实际传给 cargo | note（raw 原文） | 结论/进程 rc |
|---|---|---|---|---|
| T1 默认 | `-Stage test` | `cargo test --workspace -j 1` | `JOBS=1（默认串行：一次只链接一个 test bin，内存≈单份 PDB）` | PASS / 0 |
| T2 覆盖 | `-TestJobs 4` | `... -j 4` | `JOBS=4（**显式并行 4**…1.1–1.27 GB…~400 MB…先降到 1 再判结论）` | PASS / 0 |
| T3 兼容 | `-Jobs 3` | `... -j 3` | `JOBS=3（**显式并行 3**…同上）` | PASS / 0 |
| T4 冲突 | `-Jobs 2 -TestJobs 4` | `... -j 4` | 同上 + `⚠ 参数冲突：-Jobs=2 与 -TestJobs=4 同时给出，按 -TestJobs=4 执行` | PASS / 0 |
| T5 排除 | `-ExcludeDesktop` | `cargo test --workspace --exclude tl-desktop -j 1` | `JOBS=1…；**已显式排除 tl-desktop**…排除不等于通过` | PASS / 0 |

> 影子的作用是**只证命令构造**（`-j` 到底传了几）；构建行为本身由 15:00–15:37 的实跑数据承担，两者分工写进 §10.9。

### 2.2 语义回归（改前后逐条同结论）

| 用例 | 改后实测 | 改前（14:2x–14:5x 记录） | 一致 |
|---|---|---|---|
| `-SelfTest pass` | PASS / rc=0 / 进程 0 | 同 | ✅ |
| `-SelfTest fail` | FAIL / rc=1 / 进程 1 | 同 | ✅ |
| `-SelfTest rcmismatch` | INC / 进程 3 + `GATE-SELFCHECK-FAIL: PASS 的 rc=1，应为 0` | 同 | ✅ |
| `-SelfTest inc`（未知判定值） | INC / 进程 3 + `GATE-SELFCHECK-FAIL: 未知判定值 'inc'` | 同 | ✅ |
| `-SelfTest blocked`（历史值） | INC / 进程 3 + `未知判定值 'BLOCKED'` | 同 | ✅ |
| `TL_NO_BUILD=1 -Stage test` | FAIL rc=4 + `BUILD-GATE-BLOCKED: test` / 进程 1 | 同（当时用 check，本次用 test，同一构建闸） | ✅ |
| `-Stage asserts` 缺 `-Exe` | FAIL rc=2 + `EXE-REQUIRED: asserts` / 进程 1 | 同 | ✅ |
| `-Stage asserts -Exe 20C8F661…` | **INC rc=3 probeRc=1** / 进程 3 | 同（14:3x 记录 `asserts INCONCLUSIVE — rc=3 probeRc=1`） | ✅ |

**三码不变量与标记仍在**：raw 中 `BUILD-GATE-BLOCKED` / `EXE-REQUIRED` / `GATE-SELFCHECK-FAIL` 三行照旧产出；
整体退出码仍只有 0/1/3；`rc=4`/`rc=2` 仍只作行内标记。

---

## 3. 影响与代价（如实写）

1. **`-Stage all` / `-Stage test` 会变慢**：默认 `-j 1` 下编译/链接串行。这是**有意用时间换证据可信**；
   需要快时显式 `-TestJobs N`，note 与 raw 会留下"你选了并行"的痕迹。
2. **`-j` 不是"单 bin"本身**：`-j` 只控制编译/链接并行度；要"严格一次只跑一个 test binary"需改成 `--test <name>` 逐个跑（会改变输出形态与耗时结构）。
   本次**按任务书取"串行/限并行"路线**，未做逐 bin 拆分——若后续要"严格单 bin"，属另一次裁定。
3. **`-Jobs` 语义变化（默认 2 → 1）**：这是**行为默认值变更**，已在 `.PARAMETER` 与 §10.9 写明；
   既有调用方若依赖"默认并行 2"会变慢，但不会得到错误结论。

---

## 4. 事故与自我更正（必须留痕）

### 4.1 E-10：影子被"环境补救"盖掉 ⇒ 4 次真实 `cargo` 被拉起（15:40:33–15:41:11）

- **事实**：首次做影子测试时我只把 `cargo.cmd` 放进 PATH 首部，**没加 `-NoToolFallback`**。脚本的"环境补救"把真实
  `C:\Users\admin\.cargo\bin` 塞回 PATH 并**盖掉影子** ⇒ 4 个并发用例实际各起了一次**真实** `cargo test --workspace`。
  15:41 发现后按"启动时间 ≥ 15:38 且 ≠ numeric 的 pid"过滤，**只终止了我自己的 powershell 进程**（5488/8848/16880），
  未动 numeric 的构建。
- **损害评估（实测，不推断）**：
  - `target\debug\deps` 与 `target` 全量扫描：**15:37:46 之后到 15:43 之前无任何构建产物写入** ⇒ 我这 4 次没有产出/污染产物；
  - `.cargo-lock` 现可独占打开 ⇒ 无锁残留；
  - numeric 的 `cargo 18084` 在我操作前（15:37:46 五个 test bin + PDB 全部落盘）**已自然完成**，`live exe` 仍是 13:28:13 ⇒ 未被我的动作影响。
- **正确做法（已写进 §10.9 末段）**：影子测试**必须**同时满足 ① `cargo.cmd` 在 PATH 首部 ② `-NoToolFallback`，
  否则影子根本不生效。**"我放了影子"不等于"跑的是影子"** —— 这条与今天的 E-8/E-9 是同一类：**改动生效性必须自证**。

### 4.2 E-11：我把工具 shell 的 `PATH` 改坏并残留，导致后续 4 次调用"零输出挂死"

- **事实**：为跑影子我执行过 `$env:PATH='<shim>;C:\Windows\system32;...'`。该进程的 `PATH` 在后继调用中**仍然有效**
  （工具 shell 会复用进程环境），于是 `gates.ps1` 的启动探测在这套残废 PATH 下迟迟拿不到结论，表现为
  **`-Stage preflight` / `-Stage asserts` 跑 60–240 s 零输出**。
- **排除过程（可复现）**：先把 PATH 从注册表恢复（`[Environment]::GetEnvironmentVariable('PATH','Machine'/'User')`），
  再跑 `-Stage asserts`（缺 `-Exe`）⇒ **8 s 内正常返回 `FAIL rc=2 + EXE-REQUIRED`** ⇒ 证明挂起是环境被我自己改坏，不是脚本回归。
- **教训**：实验用的环境变量改动**必须在本条命令内用完即恢复**，或干脆在子进程里设（`Start-Process` + 环境块）；
  **一次改坏要连累后面好几条结论**，而"零输出挂死"看起来特别像被测对象的问题（本例差点被误判成 asserts 回归）。

---

## 5. 风险与阻塞

| 风险 | 影响 | 建议 |
|---|---|---|
| `-j 1` 让全量 test 变慢（本仓 5 个 test bin、PDB 各 ~1.2 GB） | 单次 `-Stage test` 时长上升 | 需要时显式 `-TestJobs 2/3`；不要为了"快"把默认值调回去，那等于把今天的坑重新埋上 |
| 严格"一次一个 test binary"未实现（`-j` 只限编译/链接并行度） | 5 个 bin 仍会在同一 `cargo test` 里被依次编译/链接 | 若后续要求"逐 bin 跑 + 逐个判"，需另立任务（会改输出形态与判定粒度） |
| `-Jobs` 默认值 2→1 属行为变更 | 老调用方变慢 | 已在 `.PARAMETER`/§10.9 写明；若 Leader 认为需要公告，我再补一条 CHANGELOG 级说明 |
| 真实 `cargo test` 未在本轮跑过（build1/build2 窗口禁构建） | 默认值只由影子证明"命令构造"，**未证明**"串行后内存确实平稳" | **建议在 build2 之后补跑一次 `-Stage test -ExcludeDesktop`（`-j 1`），把内存曲线与耗时贴进来**；本次报告已标明"补跑待办" |

---

## 6. 结论

**GO-WITH-RISK**

- 默认值收口完成、语义零变化（8 条回归逐条同结论，`INCONCLUSIVE rc=3 probeRc=1` 与改前逐字一致）；
- 文档已落 `gates-semantics.md §10.9` 与 `kernel-notes.md 坑 37`；
- **风险**：`-j 1` 的实际收益（内存平稳 + 耗时）尚未在真实 `cargo test` 上实测——本轮处 build1/build2 窗口，
  只允许"不触发构建"的回归；该项已登记为 build2 后的补跑项。
- 附带留痕：E-10（影子被环境补救盖掉 ⇒ 4 次真实 cargo 被拉起并终止，无产物污染）与 E-11（我把 PATH 改坏导致 4 次零输出挂死）。

---

## 7. Leader 验收裁定与后续动作（2026-12-07 16:31）

1. **语义 8 条改前后逐字同** —— Leader 已认；三元组（`gates.ps1` 50,870/928、`report.md` 8,998/114、`gates-semantics.md`/`kernel-notes.md`）已实核，坑 37 在 `kernel-notes.md` **L237**。
2. **`-j 1` 真实收益仍未实测 ⇒ 补跑项保留**：build2 出 exe 后跑一次 `-Stage test -ExcludeDesktop`（`-j 1`），贴内存/耗时曲线。**在此之前不得把「命令构造正确」写成「内存收益已验证」**（本报告 §2.1 已标注影子只证命令构造）。
3. **「严格单 bin（`--test` 逐 bin）」列为否决项**，登记在 `gates-semantics.md §10.9` 裁定表 R2；以后有人提，引用该行，不重开讨论。
4. **`-Jobs` 默认 2→1 的公告不广播全队**：`§10.9` 已写即够，复跑启动说明里补一句（裁定 R3）。
5. **E-10 / E-11 的两条通则已落 docs**：权威在 `gates-semantics.md §4.4`（影子验证通过判据 + 环境变量只在子进程作用域内改），索引在 `docs/review/2026-12-07-docs-sync-today.md §7.3–§7.5`；同时更正了 `gates-semantics.md §4.3` 那句「仅影响本子进程」的错误注解。
6. Leader 独立复扫我的 E-10「无污染」结论成立，但**性质要写清**：不是运气好，是那 4 次 `cargo test --workspace` **还没写盘就被终止**；同窗口若撞链接阶段，毁的是他人产物、**不可逆**（已写进 `docs-sync-today.md §7.3` 的「性质」行）。

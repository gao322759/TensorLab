# R6 门关/门开实测（2026-12-10 22:17，被测 exe `1A523765`）

> 被测物：`docs\review\2026-12-09-debug-leak-siblings\exe-frozen\tensorlab-1A523765.exe`
> bytes 180,784,128 ／ sha256 `1A5237657C2F34E5BC45D4357F4F72F60521040E148B9EAC11C59BCC22075417` ／ mtime 2026-12-10 22:07:32
> 采集器：`capture_tl_run_r6.ps1`（本轮新增 `-CompatMode`，`''` = 不传该参数）
> 纪律：一格一进程、串行、`--timeout-ms 240000`（与 R1 基线同参数）；并发存在的 build-r8 属 numeric，与本报告无关。

## 1 门关态 R1 逐字节（验收项 ①）

| 读法 | 参与文件 | bytes | stdout sha256 | exit |
|---|---|---:|---|---:|
| 基线（`BB986306`，2026-12-09 22:38:09） | `TL_door_closed_baseline_chk_door_closed_baseline.stdout.bin` | 1,483 | `E787A5554013DE5AB16360612B076DD5E603F5647748B1F2B3386230135A8FA8` | 0 |
| 新件 + `--compat-mode matlab` | `TL_door_closed_r6_chk_door_closed_baseline.stdout.bin` | 1,483 | `E787A555…A8FA8`（同） | 0 |
| 新件 + **不传该参数**（纯默认） | `TL_door_default_r6_chk_door_closed_baseline.stdout.bin` | 1,483 | `E787A555…A8FA8`（同） | 0 |

- 三份 stdout **逐字节相同**（同 bytes、同 sha256、同 16 进制 dump 前缀），11 格错误文案与标识符一字未变。
- **两种读法都对上**：说明「显式 `--compat-mode matlab`」与「默认不传」是同一档，默认仍是关门。
- stderr 13 B 不同（`B7D50FD7…` / `D2E8B7A6…` / `DB943809…`）：内容是 `[VM n ms]`，**属测量开销**，不作结果差异。
- elapsed 3,125 ms vs 基线 477 ms：并发构建占 F: 所致，**不属语义差异**（同一 exe 复跑 541 ms 即回到基线量级）。

## 2 门开态 11 格（验收项 ②）：**未达成「通」**

同一探针 `chk_door_closed_baseline.m`（11 格 A1–A9 + B1–B2），`--compat-mode runmat`：

- stdout 873 B ／ sha256 `A9BAA33C6568CAD949AF28C1EB3F36593FCB6C67A3A86177762852546CFD1DD9` ／ exit 0。
- **NO_ERROR 计数 = 0/11**。11 格全部从「入口拒绝 char」变成**下游另一种错误**：

> **订正 R1（2026-12-10 22:50 追加，只增不改，原句保留不撤）**：上面这个 `0/11` 是用 `chk_door_closed_baseline.m` 的 `emit(tag, @() expr)` 测的，`emit` 体内是 `f();`——**丢弃返回值**。R1 探针已证明 `RunMat:CellIndexType / Unsupported cell index type` 对**纯 double** 输入同样触发（`@() sum(1:3)`、`@() size(ones(2))`、`@() histcounts(1:3)` 全中），**与 char 无关、与门态无关**，且在老锚 `BB986306` 上逐字复现（新锚与老锚门关输出 sha 同为 `8499DE95FB6EB17ED5B57C3DA18BA815B20245ECA594B34CBE39A37485F0AA00`）⇒ **`0/11` 测的是 nargout-0 这个通用缺陷，不是 char 家族通过率，不得再被引用为 char 对齐度**。改用取值形态 `v = expr` 复采的结果见 `docs\review\2026-12-10-l5-char-family-phase2\TRUTH-AND-CURRENT-R1.md` §2/§3（门开 11 格：8 格能取回值、3 格报错；而这 11 格在 R2026a 真值里只有 3 格该成功）。本节下方的「判定」段与 11 格表**保持原文不动**，其错误文案列仍可作为「门开态下游变了」的记录，但不再是「11 格必通不成立」的判据。本单不重开。

| 格 | 门关（入口拒） | 门开（下游错） |
|---|---|---|
| A1 corr | `unsupported input type char` | `corr: name-value options must be provided in pairs` |
| A2 histcounts | 同上 | `RunMat:CellIndexType / Unsupported cell index type` |
| A3 tsne | 同上 | 同上 |
| A4 boxplot | 同上 | 同上 |
| A5 filter2(1,'abc') | 同上 | 同上 |
| A6 filter2('abc',1) | 同上 | 同上 |
| A7 histogram2('abc','def') | 同上 | 同上 |
| A8 histogram2(1,'def') | 同上 | `histogram2: X and Y must contain the same number of elements` |
| A9 sub2ind | 同上 | `RunMat:sub2ind:IndexBounds` |
| B1 qqplot | 同上 | `RunMat:CellIndexType` |
| B2 mvnrnd | 同上 | `RunMat:CellIndexType` |

**判定**：全局门 `runmat_extensions_enabled()` 只撤掉了**共享入口**的拒绝；这 11 个函数各自的 char 处理路径**未因此获得支持**。⇒ 「门开 11 格必通」**不成立**，需另立工作项（原 A 的 19 点逐函数工作并未被 (a) 取代）。

## 3 决定性入口探针（证明门真的生效了）

`chk_shared_entry_probe.m`（`sum/mean/max/double/numel` 五格，MATLAB 真值已知）：

| 格 | MATLAB 真值 | 门关（matlab） | 门开（runmat） |
|---|---|---|---|
| S1 `sum('abc')` | 294 | 报错 `sum: unsupported input type char` | **294** ✓ |
| S2 `double('abc')` | 97,98,99 | 97,98,99（不经该入口） | 97,98,99 ✓ |
| S3 `numel('abc')` | 3 | 3 | 3 ✓ |
| S4 `mean('abc')` | 98 | 报错 `mean: unsupported input type char` | **98** ✓ |
| S5 `max('abc')` | `'c'`(99) | 报错 `expected numeric or logical input` | **同样报错**（门开后未变） |

⇒ 结论三条：
1. 门**确实**开合有效，且开态下 `sum`/`mean` 走通共享入口并与 MATLAB 真值一致（294 / 98）。
2. `max` **不走**共享入口（门开态仍拒绝 char）⇒「共享入口」覆盖不全，`max` 类需单独处理。
3. 未定性现象（登记，不作结论）：S2/S3/S4 在**两种门态下都**先成功打印，随后又抛 `RunMat:CellIndexType`；同一现象在门关态也存在，与门无关，成因未查。

## 4 未做 / 边界

- 11 格的 **MATLAB 真值**（验收项 ③）尚未采集：需要一份 `-batch` 真值脚本，本轮未写。
- 全局副作用清单（验收项 ④，全量对拍）未开始。
- `cargo run -p xtask -- layers`（验收项 ⑤）、`revert-proof-r6.ps1`（验收项 ⑥）未执行。
- 本文所有输出均为**同一颗** `1A523765` 产物，未混入 `target\debug\` 活体。

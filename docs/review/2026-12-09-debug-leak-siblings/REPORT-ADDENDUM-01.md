# REPORT-ADDENDUM-01 — DEBUG-LEAK 验收阶段（2026-12-09 06:30 起）

> 载体约定：`REPORT.md` 已于 43,872 B / 449 行（口径 B）/ `DFA6DD02…5659` **冻结**，后续一切新增**只写本文件**，本文件同样**只增不改**（正文演进一律末尾追加）。
> 本文件当前状态：**未冻结**（仍在追加中）。

## A0. 方法节：这一轮学到的四条（Leader 06:38 要求记录）

### A0.1 判定构建阶段要用**状态量**，不要用**耗时经验量**

- **状态量（可用）**：`target\debug\deps\` 里正在落盘的文件形态 + 进程集构成。

  | 观测 | 含义 |
  |---|---|
  | `*.rcgu.o` 在增长（长度/mtime 持续变） | 仍在该 crate 的 **codegen** 阶段 |
  | 出现 `*.rlib` / `*.rmeta` 对应本 crate | 该编译单元**已完成**（进入/越过归档） |
  | 进程集出现 `link.exe`（或 `rustc` 转去做链接） | 已进入**链接**阶段 |

- **经验量（不可用）**：`build_fmt3` 的 12 min 55 s、曾经的 13 min / 15 min / 40–60 s 等**全部作废**，不得作为「超过阈值即异常」的判据。
- **理由（写死）**：**构建阶段是状态量，耗时是经验量**。两个构建的基线不同（改动面、crate 规模、`-j` 并发、上游是否连带重编），把 A 的耗时当 B 的阈值 = **跨对象相减**，属本单已多次禁用的错误类型。
- **本轮实证（06:35:53 → 06:38:52）**：
  - `rustc` PID 8096 CPU 时间 **748.44 → 809.86 → 922.55 秒**（60 s 挂钟涨 61.42 s ⇒ 单核满载 ~102%），`cargo` 6856 CPU 恒 **1.67 秒**（cargo 只做调度，几乎不吃 CPU）。
  - `deps` 中 `runmat_runtime-e185bad2ea192022.*.rcgu.o` 持续新增：06:34:30 / 06:34:51 / 06:35:35 / 06:35:49 / 06:36:13 / 06:36:54 / 06:38:36 / 06:38:47 / 06:38:52（最后一个长度 0 ⇒ 正在写）。
  - 全程**无 `link.exe`**，`tensorlab.exe` 保持 180,772,864 B / mtime 06:15:09 **未被覆盖** ⇒ 与「尚在 codegen」自洽。

### A0.1b **`crate-hash` 不是构建标识**，每次都变的那个后缀才是（本轮实测订正）

- **事实（06:50 实测，`deps` 目录）**：
  - `runmat_runtime-ba3454f3*.rcgu.o` 共 **461** 个，mtime 范围 **12-08 22:50:06 → 12-09 04:19:57**，**落在本轮窗口（>06:17）的 0 个**。
  - `runmat_runtime-e185bad2*.rcgu.o` 共 **215** 个，mtime 最早 **12-07 17:03:42**，其中 **141 个**落在本轮窗口内。
  - ⇒ **`e185bad2ea192022` 这个 hash 在 12-07 的多轮构建里就已存在**，**同一个 hash 横跨多天多轮构建**。**按 hash 分组建模会把不同轮次的构建混成一组。**
- **真正的每轮标识是 `.rcgu.o` 文件名的第 4 段**：本轮窗口内 **143 个 `.o` 文件的第 4 段只有 1 个值 `0d6fxj5`**；历史轮次则是 `0b0nogc`（12-08 22:5x）、`154ysrb`（12-09 04:0x–04:19）。
- **命名订正（07:05 由 rustc 命令行反证，我不该叫它 extra-filename）**：实测 `rustc` 命令行原文含 **`-C metadata=f2e6355d9fe4dbd3 -C extra-filename=-e185bad2ea192022`** ⇒ **`extra-filename` 就是第 2 段那个 hash（`e185bad2ea192022`）**，它**跨天复用**；第 4 段（`0d6fxj5`/`0b0nogc`/`154ysrb`）**rustc 未在命令行命名**，只能按「每轮不同」经验使用。**因此前文的「第 4 段 = extra-filename」是错称，已改为「第 4 段」，并保留其实测行为（每轮唯一）。**
- **判据订正（写死，双向表述）**：
  - **正确**：看**同一窗口内 `extra-filename` 的取值个数** ⇒ **1 个 = 单轮构建**（慢也是慢）；**出现第 2 个 = 重编循环**（指纹不稳定 / 某文件 mtime 变动触发），须重排窗口。
  - **错误（点名，禁再用）**：**按 crate-hash 分组**。crate-hash 只反映 crate 元数据（版本 / feature / 编译器），**与源码是否变动无关**，且**跨天复用**；按它分组既会把「老文件」算成本轮，也会把「本轮重编」看漏——**直接产生假结论**。
- **本轮结论**：窗口内 `extra-filename` 唯一（`0d6fxj5`）⇒ **`runmat-runtime` 只被编了一次，没有被反复重编**；33 min 属「单纯慢」（大 crate、`-j 1`、debug info 大）。
- **旁证**：截至 06:50:52 仍**没有** `runmat_runtime-*.rlib` / `*.rmeta`（`Get-ChildItem` 双扩展名查询均返回空），进程集无 `link.exe` ⇒ 仍在 codegen。

### A0.2 CPU 时间增量：分辨「在算」与「卡死/等锁」- 采两次（间隔 60 s）`(Get-Process -Id <pid>).CPU`；**差值接近 60 ⇒ 在算**，**差值≈0 ⇒ 高度疑似卡死或等锁**，须立即上报并附两次数值与进程数。
- **定位**：这是**当前现场的判断手段，不进本单验收判据**（判据仍是 §17 结单口径 + P1–P6 + A/B/C/D 分层）。理由是 CPU 增量判「有没有在干活」，判不了「干得对不对」。

### A0.3 脚本尾部非终止错误会污染退出码（观测坑）

- 现象：采样脚本末尾 `Get-Process -Name link` 在无 `link` 进程时抛非终止错误，容器把整条命令记为 `ExitCode=1`，**但 stdout 数据完整**。
- 规则：**看到 `ExitCode≠0` 先分清是「脚本逻辑失败」还是「尾部惰性查询失败」**；后者不得据此判定取证失败。写脚本时对可选进程查询一律加 `-ErrorAction SilentlyContinue` 后再统一取数。

### A0.4 本轮 `build_dlfix1` 的可核凭据（不含耗时推断）

- `.tmp\start_dlfix1.txt`（334 B）：`started=2026-12-09 06:17:20`、`cwd=F:\软件开发\TensorLab`、`cargo=C:\Users\admin\.cargo\bin\cargo.exe`、`args=build -j 1 -p tl-cli --bin tensorlab`、`cargo_version=cargo 1.99.0 (5f94df478 2026-08-27)`、`TEMP/TMP=F:\...\.tmp\temp_dlfix1`。
- **PID 双值订正**：该文件 `:6` 记 `cargo_pid=3452` 是**启动 wrapper 的 PID**；实测真正干活的 `cargo` 是 **6856**、`rustc` 是 **8096**。两者**不是同一进程的两种记法**，报告中一律写实测值并标注 3452 为 wrapper PID。
- 日志缺口如实登记：`.tmp\build_dlfix1.log` **在构建期内不存在**（cargo 输出于进程退出时落盘）⇒ 本轮**不能**提供 `Compiling runmat-core` / `Compiling runmat-runtime` 两行原文；**不补、不猜**。该两行由 numeric v2 的构建日志提供（`runmat-runtime` 依赖 `runmat-core`，v2 必然连带重编 `runmat-runtime`）。

## A0.5 「40 min 是 crate 本身慢，还是被 `-j 1` 拖住」——**判不了**，附实测与受控实验方案

**机器实测**：`i7-10750H`，**6 物理核 / 12 逻辑核**（`Win32_Processor` + `Win32_ComputerSystem.NumberOfLogicalProcessors=12`）。

**观测（都是实测）**
- 本轮我的 `rustc`（8096）：60 s 挂钟 CPU 时间 **+61.42 s** ⇒ **≈1 个逻辑核满载（12 核的 ~8.5%）**，全程**只有一个 `rustc`**。
- numeric 的 `rustc`（13580，07:05 采样）：**`Threads=6`**，20 s 采样 CPU **+15.91 s ⇒ ≈80% 单核**。
- ⇒ **在多核机器上，单 crate 的 codegen 实际只用了 ~1 核**，**没有多核并行 codegen 发生**。

**机制（推断，标注为推断）**：`cargo -j N` 限制的是**同时编译的 crate 数**；`rustc` 的 CGU/LLVM 并行 codegen 通过 **jobserver 令牌**限流，`-j 1` 时令牌只有 1 ⇒ **单 crate 内 codegen 也基本串行**。**我未能直接测得 rustc 继承的 jobserver 令牌数**（进程句柄拿不到），故这一句是**机制推断 + 观测一致**，不是实测。

**结论：判不了「40 min 由 `-j 1` 造成」。** 理由两条：
1. **缺同 crate 的 `-j N` 对照实验**——没有对照组，任何归因都是猜。
2. **反向线索**：`build_fmt3` 同为本脚本的 `-j 1`、同一 crate、**12 min 55 s 完成**。该数字**只用于排除「`-j 1` 是唯一充分原因」**（若它是唯一原因，同参数不会差 3 倍以上），**绝不用作阈值**——这正是 A0.1 禁的跨对象相减。

**下一轮该不该改 `-j`？给方案，不给结论**：做**一次**受控实验——同一 crate 用 `-j 6`（=物理核数）或 cargo 默认并行重编一次，记录 ①墙钟 ②`rustc` 核占用 ③产物大小/sha 是否变化；与 `-j 1` 的读数比对后，才可下「`-j` 影响多大」的结论。**在此之前不动 `-j`。**

## A0.6 「`12m55s` vs `>40min`」不可比的**目录级证据**，以及一处**依赖方向订正**

### A0.6.1 `target\debug\incremental\` 实测（Leader 07:07 给的候选原因，按推断登记）

| incremental 会话目录 | CreationTime | LastWriteTime | 体量 |
|---|---|---|---|
| `runmat_runtime-3sz81lhwp8oa3` | **2026-12-07 18:00:09** | **2026-12-09 07:03:16** | 11,637 MB |
| `runmat_runtime-161jlyyglodj2` | 2026-12-08 22:27:33 | **2026-12-09 03:28:21** | 7,604 MB |
| `runmat_runtime-0zirhchpf44g7` | 2026-12-08 22:28:18 | 2026-12-08 22:30:14 | 608.1 MB |

- **`build_fmt3`（exe 时间 03:18:23、构建窗口 ~03:18–03:31）对应的是 `161jlyyglodj2`**（该目录最后写入 03:28:21）；**本轮（06:17–06:57 我的、07:0x numeric 的）对应的是 `3sz81lhwp8oa3`**（最后写入 07:03:16，创建于 12-07 18:00:09）。
- ⇒ **两轮用的是不同的 incremental 会话目录** ⇒ **不是同一个缓存状态** ⇒ 「同一 crate 同一参数、一个 12m55s 一个 >40min」这个对比**在缓存维度上就不成立**。这与 Leader 的候选解释（`-C metadata` 变化导致「从零/不同缓存」）**方向一致**。
- **但只能按推断登记**：本目录**不能证明** `3sz81lhwp8oa3` 内本轮是「全量重算」还是「部分命中」——需读 `-Z incremental-info`（未启用）才能定论。**因此不写「已确认是从零全量」。**
- **`12m55s` 从此不作任何进一步推断**（Leader 07:07 指令）。`-C metadata` 本轮实测 `f2e6355d9fe4dbd3`；**`build_fmt3` 那轮的 metadata 推不出**（其增量目录名 `161jlyyglodj2` 是会话 hash，不是 metadata 值）⇒ **写「推不出」，不猜**。

### A0.6.2 依赖方向订正（我的错，且是我先前给 Leader 的论据）

- **我先前写**：「`runmat-runtime` 依赖 `runmat-core`，故 v2 必然连带重编 `runmat-runtime`」。**方向写反了。**
- **实测原文**：`third_party\runmat\runmat-core\Cargo.toml:183-186`（非 wasm 目标）
  `[target.'cfg(not(target_arch = "wasm32"))'.dependencies.runmat-runtime]` / `version = "=0.6.2"` / `features = ["plot-core"]`；`:196-199` 为 wasm 目标同构（`plot-web`）。
  ⇒ **`runmat-core` 依赖 `runmat-runtime`**，`runmat-runtime` **不依赖** `runmat-core`。
- **旁证**：numeric 的 `rustc` 命令行（07:05 采样）**`--extern` 列表里没有 `runmat_core`**，只有 `runmat_accelerate_api` / `runmat_analysis_core` / `runmat_analysis_fea` / `runmat_async` / `runmat_builtins` / `runmat_execution` 等。
- **结论是否受影响**：**不受**。「P4 的 `Compiling runmat-runtime` 两行将由 v2 日志提供」**仍然成立**，但**理由要换成**：v2 的最终 exe 构建会**重编 `runmat-runtime` 本身**（我在 06:17 改过它的 5 个源文件，上次成功构建的 exe 是 06:15 的、早于我的补丁），**与 `runmat-core` 的依赖方向无关**。原句「因为 runmat-runtime 依赖 runmat-core」**作废**。

## A0.7 观测冻结与一条方法论：判「构建是否真的开始过」，用**产物落盘时刻**，不用 **pid 存在**

**观测载体（已冻结，勿再写）**：`.tmp\obs_build_v2.md` = **1,855 B / 21 行（口径 B）/ sha256 `4FF51CFD1F9CDCA6F4723025B33A40005670876B006FCBB92A0DCC94E9EB1CB1`**（此三元组记在**本报告**里，不写回该文件 —— 遵守「sha 若不写在被它描述的自身文件里更可信」的留档约定）。

**三条被锁定的客观量（只作事实，不含原因）**
1. `deps` 中 `runmat_runtime-*.rlib` / `*.rmeta` 计数 = **0** ⇒ **runtime 补丁至今没有任何可用产物**。
2. **本轮已进入 `runmat-runtime` 的编译单元（日志有 `Compiling runmat-runtime`），但 `deps` 里未产出 `.rcgu.o`**（`runmat_runtime-*.rcgu.o` 在 07:02:56–07:08 **零新增**，末次 mtime `06:57:20`；`.rlib`/`.rmeta` 计数 **0**）。
   - **措辞订正 A（Leader 07:10）**：原句「未进入 `runmat-runtime` 的 codegen」把「编译单元已进入」与「`deps` 产物未出」混成一件 ⇒ 已收窄为「已进入编译单元、但 `deps` 侧零产物」。
   - **措辞订正 B（Leader 07:16，**这句现在才是最终版**）**：原句「未产出**任何** codegen 产物」**仍然过强**。该 crate 配置为 **`-C incremental` + `debuginfo=2`**，codegen **先把 CGU bitcode 写入 `target\debug\incremental\**\*.pre-lto.bc`**，**`deps\*.rcgu.o` 是更晚才落盘的东西**。因此**正确表述是：未产出 `.rcgu.o`**；**该结论不能推出「未进入 codegen」**。
   - **判据规则（写死，防下一个人重犯）**：**判「codegen 是否开始」要按该 crate 的编译配置选产物** —— 有 `-C incremental` 时先看 `incremental\**\*.pre-lto.bc`（numeric 实测：07:15:58.503 / 07:16:00.910 / 07:16:04.112，后者 2,661,996 B，全部晚于 07:10:05 起跑），**不能只看 `deps\*.rcgu.o`**。
3. `target\artifacts\` 前四**无 07:0x 时段产物** ⇒ 该轮**未产出任何 exe**。

**边界（Leader 07:10 划定，07:16 再确认）**：以上三条只支持「该轮**未产出 `.rcgu.o` 与 exe**」，**不支持**任何关于失败原因或「是否进入 codegen」的断言。**原因等日志，不猜。**

**方法论（Leader 07:10 提出、07:16 打补丁后的完整版）**：
> **判断「构建是否真的开始过」，用产物落盘时刻，不用 `pid` 存在。**`pid` 存在只证明「进程起来了」，它可能仍在 typecheck / 等锁 / 已死但未回收。
> **但「盯哪个产物」取决于 crate 配置**：`-C incremental` + `debuginfo=2` 下先出 `incremental\**\*.pre-lto.bc`，`deps\*.rcgu.o` 更晚；**只盯 `.rcgu.o` 会误判「codegen 没开始」**。
> **并且只能看「最新 mtime 与起跑时刻的先后」，不能看「文件在不在」**：`06:57:20.467` 那个 `.rcgu.o` 是**上一轮遗留**，**「文件存在」≠「本轮产生」**。

**与前序事故的对应**：本单早前吃过「pid 拿到就当起跑」的亏（05:55 / 06:01 两次假起跑），本条是同一纪律的**正向用法**；而「文件存在 ≠ 本轮产生」与 §A1 的「锚点 vs 现文件」是**同一族错误**（把静态存在当成动态发生）。

### A0.8 numeric 07:02:56 那轮的**已知事实**（出处：Leader 07:10 转述 numeric 日志，非我实测）

- **零 error 行**、日志 801 B、**末行 `Compiling runmat-runtime v0.6.2`**、**无 `Compiling runmat-core`**（与 §A0.6.2 的依赖方向订正自洽：**core 依赖 runtime**，故 core 的改动不会先于 runtime 被编）。
- **该轮并非编译失败**：是被**工具调用的 300 s 上限**杀掉了包装进程。真实起跑 `07:02:56.217`。
- **与我的客观量的算术一致性（不是新证据，只做交叉核对）**：`07:02:56.217 + 300 s ≈ 07:07:56`，而我的采样显示进程在 `(07:06:05, 07:08:03]` 内归零 ⇒ **时间点吻合**。
- **一处必须收回的推论**：我原先据「`.rcgu.o` 零新增」推断「300 s 内未产出 codegen 产物」——**该推论不成立**（见 §A0.7 订正 B：`-C incremental` 下 codegen 先写 `incremental\**\*.pre-lto.bc`，`.rcgu.o` 更晚）。**正确表述只能是「`deps` 侧 `.rcgu.o` 零新增」，不能推「codegen 未开始」。**
- **对判据的含义**：本轮的「无产物」**不能**被读成「crate 编不动」或「代码有错」——它首先是被**外部 300 s 上限**中止的产物。

## A0.9 P5 前置只读预检（07:27，等待构建窗口内做，不涉构建、不涉 target）

**目的**：把「验收脚本自己能跑」这件事在**开跑之前**确认掉，避免窗口内才发现脚本坏了（对应 §0 原则：先钉不变量）。

| 项 | 结果 |
|---|---|
| `verify_dlfix.ps1` 语法解析 | **0 错误** |
| `capture_tl_run.ps1` 语法解析 | **0 错误** |
| `apply_patch.ps1` 语法解析 | **0 错误** |
| `run_matlab_psi.ps1` 语法解析 | **0 错误** |
| 用例 `.m` 总数 | **39**（`dl_*`=8、`dx_*`=13、`dz_*`=7、`rg_*`=8，另 3 个为 `ml_truth_*` 真值脚本） |

- **本次未做的事（写清以免被当成已做）**：**未**跑任何用例、**未**读 `target\` 任何产物、**未**对最终 exe 取指纹（构建期内，禁）；`capture_tl_run.ps1` 的 `-BinPath` 仍指向 `target\debug\tensorlab.exe`，P5 时必须**显式传最终 exe 的绝对路径**，不得用默认值。

## A1.10 `git diff HEAD -- <5 个 .rs>` 实测（撤销 §A1.4 末条限制的依据）

**工具（不在 PATH、不在项目树）**：`C:\Users\admin\AppData\Local\TensorLab\tools\MinGit\cmd\git.exe` ⇒ `git version 2.55.0.windows.5`。

**命令原文**
```
& git -C F:\软件开发\TensorLab rev-parse --short HEAD
& git -C F:\软件开发\TensorLab diff HEAD --stat -- <5 个 .rs 的绝对仓库相对路径>
& git -C F:\软件开发\TensorLab diff HEAD -- <同上> | Out-File .tmp\gitdiff_dlfix_vs_HEAD.txt -Encoding utf8
```

**输出（`diff --stat` 原文）**
```
 .../src/builtins/math/linalg/structure/bandwidth.rs               | 4 ++--
 .../src/builtins/math/linalg/structure/diagonal_triangular.rs     | 4 ++--
 .../src/builtins/math/linalg/structure/ishermitian.rs             | 8 ++++----
 .../src/builtins/math/linalg/structure/issymmetric.rs             | 8 ++++----
 .../runmat-runtime/src/builtins/math/linalg/structure/symrcm.rs   | 4 ++--
 5 files changed, 14 insertions(+), 14 deletions(-)
```
`HEAD` = **`64ac33b`**；diff 文件 `.tmp\gitdiff_dlfix_vs_HEAD.txt` = **5,776 B / 97 行（口径 B）/ sha256 `64818566ECDDCE71EA3C46D5024DC7C61EBA124D2ACDA93BDA0DB5CDACDDB94D`**。

**逐 hunk 归属核对（7/7 全属 DEBUG-LEAK 7 站点，逐行看过）**
| hunk | 文件 | 行区间 | 变化 |
|---|---|---|---|
| 1 | `bandwidth.rs` | `@@ -336,8 +336,8 @@` `value_into_tensor_for` | `{:?}`→`{}` + `other`→helper |
| 2 | `diagonal_triangular.rs` | `@@ -506,8 +506,8 @@` `matrix_from_host_value` | 同 |
| 3 | `ishermitian.rs` | `@@ -381,8 +381,8 @@` `impl MatrixInput` | 同（`matrix` 文案）|
| 4 | `ishermitian.rs` | `@@ -552,8 +552,8 @@` `value_into_tensor_for` | 同（`values` 文案）|
| 5 | `issymmetric.rs` | `@@ -381,8 +381,8 @@` `impl MatrixInput` | 同（`matrix` 文案）|
| 6 | `issymmetric.rs` | `@@ -552,8 +552,8 @@` `value_into_tensor_for` | 同（`values` 文案）|
| 7 | `symrcm.rs` | `@@ -198,8 +198,8 @@` `value_into_tensor_for` | 同 |

- **每个 hunk 的 `-` 行只有两句**：format 串行与 `other` 行；**`+` 行只有两句**：`{}` 版串与 `helper(...)` 行。**没有任何 hunk 触及 `match`/arm/守卫/错误码**（与 §A1.5 的 anchor token 检查互证：**不同族的两个证据，非同一张表的自证**）。
- **归属结论（按 Leader 07:39 口径写）**：这 5 个文件的**全部未提交改动 = 7 站点本身**，**逐 hunk 核对：7 个 hunk 全属 DEBUG-LEAK 7 站点**。

**边界（必须与上面同框写，防被当"与上一轮构建源码的差异"）**：`git diff HEAD` 证明的是「**与 `HEAD`（`64ac33b`）的差异**」，**不等于**「与上一轮构建所用源码的差异」——上一轮构建所用源码可能还含有他人已提交/未提交的改动，本命令**不覆盖**该问题。

## A1.11 P5 取证材料已落盘但**未运行**（Leader 07:39 指令 (b)）

| 文件 | bytes | 行数（口径 B） | sha256 |
|---|---|---|---|
| `P5-CASES-EXPECT.md`（20 格期望表 + 净字节/`{:?}` 口径） | 4,537 | 50 | `C4F00766A254FD72283721834CCD38426B0E344A36A51F3C1F1E787C015EC90B` |
| `p5_netbytes.ps1`（P5 复核脚本，**0 个语法错误、纯 ASCII**） | 5,906 | 115 | `A777E97F08D07B18B4952BB45BEC1A70BC1FCD8C362C5B6218C34166C8C636E5` |

- **20 格构成**：5 函数 × 4 变异；**分层写死**：A 适用 20/20、B 有支撑 **11 格**、A-only **8 格**（string/cell on ishermitian/issymmetric/symrcm/isdiag，§19.2 记红）、D **1 格**（`dz_isdiag_sparse` 必须仍成功）。
- **期望值只引已落记录**（`verify_dlfix.ps1:48/49-51/53-57/67-70/72`、`sparse.rs:843`、§19/§19.2/§19.5/§20），**未新增任何真值、未把当前 TL 行为当期望**。
- **`p5_netbytes.ps1` 的三个硬前置**：① `-Exe` 的 sha256 必须等于传入的 `-ExpectSha256`（**只按 sha 认 exe**）；② 20 格用例必须齐 20（否则 throw）；③ 源码侧 `unsupported input type {:?}` 匹配数必须 0。
- **未运行**：本文件与脚本本次**均未执行**，未读 `target\` 产物、未对最终 exe 取指纹。

## A0.11 numeric v2 构建（07:10:05–07:49:21）**死于链接期**，且可能与我 killed 的那轮有关（推断，记我账）

**事实（均为原文/实测）**
- `.tmp\k13\build-v2-run.out` 原文：`START=2026-12-09 07:10:05.038 EXIT=101 END=2026-12-09 07:49:21.867` / `LOG_BYTES=863263`。
- 失败日志（numeric 已改名为 `.tmp\k13\build-v2-fail-link.log`，863,263 B；我在 07:51 读到尾部）末两行：
  - `F:\软件开发\TensorLab\target\debug\deps\tensorlab.exe : fatal error LNK1120: 1189 个无法解析的外部命令`
  - `error: could not compile `tl-cli` (bin "tensorlab") due to 1 previous error`
- 其前为大批 `librunmat_runtime-e185bad2ea192022.rlib(...0nsycjw.rcgu.o) : error LNK2019: 无法解析的外部符号 anon.<hash>.<name>.llvm.<hash>`，函数集中在 `serde_json` / `jpeg_decoder` / `rustfft` / `nalgebra` 的 monomorphization。
- **性质**：`error` 行仅 2 条（1 条 `error:` + 1 条 `fatal error`），其余 2040 行全是 `LNK2019` ⇒ **类型检查全过、`librunmat_runtime-*.rlib` 已产出，死在 `link.exe`**。**不是编译错误。**

**推断（明确标注为推断，需 numeric 复现验证）**：`anon.*.llvm.*` 大批缺失是**incremental CGU 缓存不自洽**的典型形态。**我那轮 06:17–06:57 是被自己的 watchdog 在 codegen 中途终止**（`EXIT=-1 / TIMED_OUT=True`），死前向同一会话 `runmat_runtime-3sz81lhwp8oa3` 连续写入 143 个 `.0d6fxj5.rcgu.o`。**杀掉 codegen 中的 rustc 可能留下半写增量缓存**，后续构建复用它即缺 CGU 符号。**责任在我**（40 min 上限是我设的）。

**建议动作（未执行，需 Leader 批或交 numeric）**：若 v3（07:52:30 起，cargo 2192 / rustc 4680）**以同样 `LNK1120` 收场**，则改走**清 `runmat-runtime` 增量缓存后重编**（`cargo clean -p runmat-runtime` 等价操作，或删 `target\debug\incremental\runmat_runtime-3sz81lhwp8oa3`，11,637 MB）。**代价大，故先看 v3 是否复现。**

**边界**：本节**未**证明因果关系（只证「形态相符 + 时间相符」）；**未**执行任何删除/清理；**未**读被 v3 占用的 `build-v2.log`。

## A0.10 等待边界（Leader 07:39 指令二：写进产物，不只写聊天）

- **谁在等**：`runtime-lead`（本单 `TL-L5-DEBUG-LEAK-SIBLINGS` 负责人）。
- **等到什么**：**numeric 报出最终 exe 三元组**（绝对路径 + bytes + sha256 + mtime，构建结束时刻）。**只按 sha256 认 exe**。
- **自设上限**：**无**。理由：**超时放弃等于跳门**——本单唯一的硬判据是最终 exe 上的行为级 P5，没有它无法结单。
- **状态定性（Leader 07:39）**：本单处于**待命**，**不算停滞**；看板无法表达该依赖（`add_blocked_by` 被系统拒绝，原文见 Leader 通报）。下次被系统催办，直接引用本条，不重新评估。
- **待命期间允许做且已做**：① `git diff HEAD`（§A1.10）；② P5 材料落盘不运行（§A1.11）；③ §A1.4 决议（撤销，不执行）。
- **待命期间禁止**：起 verify / P5 / build / 任何门禁；不碰 `target\` 下产物（构建期内，禁对产物取指纹）。

## A1. 7 站点「只改字符串字面量 / format 串、未动分支条件」的代码级证据

**证据类型（先声明，避免被当 git diff 用）**：**补丁锚点对 + 现文件行内容**。**取证侧无可用 git 可执行文件**（详见 §A1.7，勿读成「本项目无法做文件级 diff」）；因此本节**不声称**「全文件唯一差异」，只证明「补丁替换掉的那两个 token、以及替换后的现行内容」。

### A1.1 每个站点被替换的**全部**内容（`apply_patch.ps1:18-40` 的 `old`/`new` 锚点对）

7 个站点、**每个站点只有两处变化**：① format 串里 `{:?}` → `{}`；② 参数 `other` → `crate::builtins::introspection::class::class_name_for_value(&other)`。除这两处外 `old` 与 `new` **逐字符相同**。

| # | 站点 | tag | 变化 1 | 变化 2 |
|---|---|---|---|---|
| 1 | `bandwidth.rs` | `bandwidth:339` | `unsupported input type {:?}; expected numeric or logical values` → `{}` | `other` → `$helper` |
| 2 | `ishermitian.rs` | `ishermitian:384` | `… {:?}; expected numeric or logical matrix` → `{}` | `other` → `$helper` |
| 3 | `ishermitian.rs` | `ishermitian:555` | `… {:?}; expected numeric or logical values` → `{}` | `other` → `$helper` |
| 4 | `issymmetric.rs` | `issymmetric:384` | `… {:?}; expected numeric or logical matrix` → `{}` | `other` → `$helper` |
| 5 | `issymmetric.rs` | `issymmetric:555` | `… {:?}; expected numeric or logical values` → `{}` | `other` → `$helper` |
| 6 | `symrcm.rs` | `symrcm:201` | `… {:?}; expected numeric or logical values` → `{}` | `other` → `$helper` |
| 7 | `diagonal_triangular.rs` | `diagonal_triangular:509` | `… {:?}; expected numeric, logical, sparse, complex, or gpuArray matrix` → `{}` | `other` → `$helper` |

`$helper = 'crate::builtins::introspection::class::class_name_for_value(&other)'`（`apply_patch.ps1:15`）。

### A1.2 「未动分支条件」的直接论证（不是常识话，是锚点内容论证）

- **锚点里不含任何控制流 token**：7 个 `old` 串中**无** `match` / `=>` / `if` / `else` / `return` / `&&` / `||` / 比较运算符。替换只能命中 `format!` 宏的**字面量行**与**实参行**，物理上不可能改到 arm 条件或守卫。
- **`old` 串必须唯一匹配**（脚本对每站点做唯一性断言，`applied=7 failed=0` 即 7 个锚点各自唯一命中一次）⇒ 替换范围就是那两行，**无跨行吞并**。
- **分支结构在替换前后同一 arm**：7 处全部位于 `other =>`（catch-all 分支）内部；`other` 变量本身仍是 `match` 的绑定，只把它**读出来**变成类名传给 helper，**不增删任何取值路径**。
- **错误码/错误类型未变**：`&BANDWIDTH_ERROR_INVALID_INPUT`、`&ISHERMITIAN_ERROR_INVALID_INPUT`、`&ISSYMMETRIC_ERROR_INVALID_INPUT`、`&SYMRCM_ERROR_INVALID_INPUT`、`ctx.invalid_input` 全部保留原位（见 A1.3 上下文），故 `e.identifier` / 错误种类**零变化**，变的只是 message 文本内的类型呈现方式。

### A1.3 现文件实况（`grep -n -C4 'unsupported input type'`，7 处 format 站点原文）

- `bandwidth.rs:338-341`：`format!(` / `"unsupported input type {}; expected numeric or logical values",` / `crate::builtins::introspection::class::class_name_for_value(&other)` / `),`，外层 `other => Err(bandwidth_error_with_detail(&BANDWIDTH_ERROR_INVALID_INPUT, …))`
- `ishermitian.rs:383-386`：`format!(` / `"… {}; expected numeric or logical matrix"` / `…class_name_for_value(&other)`，外层 `other => { return Err(ishermitian_error_with_detail(&ISHERMITIAN_ERROR_INVALID_INPUT, …)); }`
- `ishermitian.rs:554-557`：`format!(` / `"… {}; expected numeric or logical values"` / `…class_name_for_value(&other)`，外层 `other => Err(ishermitian_error_with_detail(&ISHERMITIAN_ERROR_INVALID_INPUT, …))`
- `issymmetric.rs:383-386`：形状与 `ishermitian.rs:383-386` 同（`ISSYMMETRIC_ERROR_INVALID_INPUT`，`matrix` 文案）
- `issymmetric.rs:554-557`：形状与 `ishermitian.rs:554-557` 同（`ISSYMMETRIC_ERROR_INVALID_INPUT`，`values` 文案）
- `symrcm.rs:200-203`：`format!(` / `"… {}; expected numeric or logical values"` / `…class_name_for_value(&other)`，外层 `other => Err(symrcm_error_with_detail(&SYMRCM_ERROR_INVALID_INPUT, …))`
- `diagonal_triangular.rs:508-511`：`format!(` / `"… {}; expected numeric, logical, sparse, complex, or gpuArray matrix"` / `…class_name_for_value(&other)`，外层 `other => Err(runtime_error_with_detail(ctx, ctx.invalid_input, …))`

### A1.4 例外与边界（如实登记，不掩盖）

- `ishermitian.rs:1141-1146` 有单元测试 `rejects_unsupported_input_type`，断言 `message.contains("unsupported input type")`。该测试**只看前缀、不看 `{}` 还是 `{:?}`** ⇒ 补丁**不破坏**它（`{}` 版仍含该前缀），但这也说明**现有单测无法区分 Debug 泄漏与被修版本**，A/B/C/D 分层与实跑断言才是判据。
- ~~本节**未**证明「这 5 个文件除 7 处外无其他未记录改动」——缺 `git diff` 手段，**不给该结论**。~~
- **该限制已撤销（07:43，Leader 07:39 指令 (a)）**：用 `C:\Users\admin\AppData\Local\TensorLab\tools\MinGit\cmd\git.exe` 跑出 `git diff HEAD -- <这 5 个 .rs>`，**逐 hunk 核对结果：7 个 hunk、14 增 14 删，全部且仅为 DEBUG-LEAK 7 站点**（证据见 §A1.10）。**撤销依据**：git 由 Leader 07:10/07:39 提供路径（`git version 2.55.0.windows.5`），命令与输出原文见 §A1.10。

### A1.5 「7 个锚点不含控制流 token」的**检查命令与输出原文**（Leader 06:50 要求：只差一行命令）

脚本 `check_anchor_tokens.ps1`（1,003 B，ASCII-only；**用 `$PSScriptRoot` 定位 `apply_patch.ps1`，不内嵌非 ASCII 路径**）：读出 `apply_patch.ps1` 里所有 `^\s*old = ` 行，逐行用 `String.Contains` 对 token 集合做**字面**匹配（不是正则），命中即列出。

```
& powershell -NoProfile -ExecutionPolicy Bypass -File .\check_anchor_tokens.ps1
```

**实际输出（原文，EXIT=0）**：

```
check_script   = check_anchor_tokens.ps1
anchor_file    = apply_patch.ps1
anchor_rule    = ^\s*old = 
tokens_checked = match => if else return && || == != < >
old_lines_found = 7
line 20: tokens_hit = NONE
line 23: tokens_hit = NONE
line 26: tokens_hit = NONE
line 29: tokens_hit = NONE
line 32: tokens_hit = NONE
line 35: tokens_hit = NONE
line 38: tokens_hit = NONE
```

- **7 个锚点（`apply_patch.ps1:20/23/26/29/32/35/38`）全部 `NONE`** ⇒ 「补丁替换不到任何分支条件/守卫」由**可复跑的命令**支撑，不再只是断言。
- **该检查的边界（写清，防止被夸大）**：它证明的是「**被替换的那段文本**里没有控制流 token」，**不**证明「函数体内别的地方没变」——后者仍受 A1.4 末条的同一限制（无 `git diff`）。
- 顺带记一个 PS 5.1 坑（本轮实测）：`.ps1` 内嵌非 ASCII 路径时，5.1 按 ANSI 读文件会把路径读坏（报 `F:\杞�浠跺紑鍙慭TensorLab\...`）。**对策：脚本内一律 ASCII + `$PSScriptRoot` 相对定位**，路径由调用方在命令行传。

### A1.6 本目录全部 `.ps1` 的 ASCII 自检（Leader 06:52 要求：只登记，不修）

- **检查命令**：`Get-ChildItem *.ps1` → 逐字节统计 `> 0x7F` 的个数 + 首字节是否 `EF BB BF`（BOM）+ 以 GBK 解码后逐行找非 ASCII。
- **结果（06:53:0x 实测）**：

| 脚本 | bytes | `>0x7F` 字节数 | BOM | 非 ASCII 行 |
|---|---|---|---|---|
| `apply_patch.ps1` | 6,533 | **0** | 无 | 无 |
| `build_dlfix.ps1` | 5,508 | **0** | 无 | 无 |
| `capture_tl_run.ps1` | 4,322 | **0** | 无 | 无 |
| `check_anchor_tokens.ps1` | 1,003 | **0** | 无 | 无 |
| `run_matlab_psi.ps1` | 2,893 | **0** | 无 | 无 |
| `verify_dlfix.ps1` | 7,120 | **0** | 无 | 无 |

- **结论：本目录 6 个 `.ps1` 全部纯 ASCII、无 BOM ⇒ 对坑 81 免疫，无需修。**
- **必须订正一处归因（否则坑 81 会记错对象）**：本轮真正被打中的**不是** `apply_patch.ps1`，而是我**当时刚写的 `check_anchor_tokens.ps1` 第一版**——那一版在 `param()` 里内嵌了 `'F:\软件开发\TensorLab'` 这个**中文字面量路径**，才被 5.1 读坏；改成 ASCII + `$PSScriptRoot` 后（现 1,003 B 版本）即通过。
- **归因差异的实际后果**：`apply_patch.ps1` 从未含非 ASCII，**不存在「下次谁用 UTF-8 无 BOM 保存它就会坏」的隐患**；隐患属于「**写含中文字面量的脚本**」这一类，不属某个具体脚本。

### A1.7 关于「`git` 不在 PATH」的**订正**（Leader 07:03 指出，属证据强度事实）

**结论：`git` 不在 PATH 只说明裸命令不可用，绝不等于「本项目无法做文件级 diff」。原句「无法出 `git diff`」已按本节订正，措辞改为「取证侧无可用 git 可执行文件」。**

**我方取证环境的三次实测（06:53–07:03，全部只读）**：
1. `where git`（`cmd /c where git`）⇒ **空输出**（未找到）。
2. 常见安装路径逐个 `Test-Path` ⇒ **全 False**：`C:\Program Files\Git\cmd\git.exe`、`C:\Program Files (x86)\Git\cmd\git.exe`、`%LOCALAPPDATA%\Programs\Git\cmd\git.exe`、`C:\Users\admin\scoop\shims\git.exe`、`C:\ProgramData\chocolatey\bin\git.exe`、`C:\Users\admin\.cargo\bin\git.exe`、`D:\Git\cmd\git.exe`、`F:\Git\cmd\git.exe`。
3. **Leader 提到的 `F:\软件开发\TensorLab\tools\MinGit\cmd\git.exe` ⇒ `Test-Path` False，该路径不存在**；`tools\` 下递归 `-Depth 4` 找 `git.exe` ⇒ **零命中**；`F:\软件开发` 与 `C:\Users\admin` 两棵树 `-Depth 3` 递归找 `git.exe` ⇒ **零命中**（耗时 30.4 s，未越界搜索全盘）。

**据此可下的判断（分清三层，不混）**：
- **已确认**：**我的执行环境**里没有可用的 `git` 可执行文件（上述三次实测）。
- **已确认**：`.git` 目录存在（含 `hooks/info/logs/objects/refs/worktrees`）⇒ 仓库本身是完整的，**只是我没有客户端**。
- **不能下的判断**：**不能**据此说「本机没有 git」——numeric 在同一时段跑成功 `git diff --stat`（3 files changed, 211 insertions(+), 22 deletions(-)）**就是本机存在可用 git 的直接反证**；只能是**各自的执行环境/PATH 不同**。**「本项目无法做文件级 diff」是错误断言，不得写入任何报告。**

**本轮为何仍未采用 git diff（如实说明，不掩饰）**：我**没有**找到 numeric 所用的 `git.exe` 路径（`tools\MinGit` 不存在），因此**不是「有原因不用」，而是「取不到那个客户端」**。按 Leader 要求写实：**本轮证据强度本可以更高**——若能从 numeric 处取得 `git.exe` 绝对路径（或由他代跑 `git diff` 后把输出给我），§A1 的「全文件唯一差异」这一级证据是可以补上的，届时 §A1.4 末条的限制应当撤销。**该项列为后续可补事项，不写成「已尽力」。**

### A1.7b 上段的**再订正**：客户端**存在**，是我搜索范围不够（记红）

- **Leader 07:10 给出路径，实测通过**：`C:\Users\admin\AppData\Local\TensorLab\tools\MinGit\cmd\git.exe` ⇒ `Test-Path` **True**，`git --version` ⇒ **`git version 2.55.0.windows.5`**。
- **我的搜索为什么漏掉（写清，供别人避坑）**：我做的是「常见安装路径 9 个逐个 `Test-Path`」+「`F:\软件开发` 与 `C:\Users\admin` **两棵树 `-Depth 3`** 递归」。该路径位于 **`C:\Users\admin\AppData\Local\TensorLab\tools\MinGit\cmd\`**（`C:\Users\admin` 下**第 6 层**），**远超 `-Depth 3`**；而 `%LOCALAPPDATA%\Programs\Git\cmd` 那条我也只查了 `Programs\Git`，**没查 `TensorLab\tools` 这一支**。
- ⇒ **「取不到那个客户端」这句不准确，正确说法是：客户端存在，我的搜索深度与候选清单不足**。**这条记红**，并修正纪律：**声称「本机/本项目没有 X」前，搜索必须覆盖 `%LOCALAPPDATA%` 下的项目专属目录（如 `AppData\Local\<Project>\tools\`）并说明搜索深度**。
- **A1.4 末条限制的撤销条件不变**：仍以「实际跑出 `git diff HEAD -- <那 5 个 .rs>` 并逐 hunk 判归属」为准，**不因拿到路径而提前撤销**。

**一条通用纪律（Leader 07:04 指定必须记，比 git 本身更重要）**：**同一台机器上不同成员的可达路径可能不同**，因此「**我这儿没有 X**」永远**不能**推出「**本项目没有 X**」。凡写「无法做某事」前，必须写清是**谁的执行环境**不可达，并**先问同一动作是否已被他人跑通**（本轮 numeric 跑通 `git diff --stat` 就是反例）。

**后续补证据的预定口径（拿到 `git.exe` 后执行，Leader 07:04 下令）**：
- **只跑** `git diff HEAD -- <那 5 个 .rs 文件>`，**不许全仓 diff**。
- **必须逐 hunk 判归属**：若这 5 个文件里混着他人未提交改动，本节只能写「**这 5 个文件的全部未提交改动**」；**只有全部 hunk 都属 DEBUG-LEAK 7 站点时**，才可写「逐 hunk 核对：N 个 hunk 全属 DEBUG-LEAK 7 站点」。两者**差一个归属**，不得混用。
- **边界（写死）**：`git diff HEAD` 证明的是「**与 HEAD 的差异**」，**不等于**「与上一轮构建所用源码的差异」，报告中**不得**写成后者。
- 撤销 §A1.4 末条限制时，须注明**撤销依据：谁提供的 git、何时、命令原文**。

## A1.8 `build_dlfix1` 结案：**超时被自己的 watchdog 掐断，未产出新 exe**（记红）

- **`.tmp\done_dlfix1.txt` 原文**：`EXIT=-1`、`TIMED_OUT=True`、`MAX_MINUTES=40`、`ELAPSED_SEC=2400`、`STARTED=2026-12-09 06:17:20`、`FINISHED=2026-12-09 06:57:20`、`ARTIFACT_FRESH=no`、`EXE_BYTES=180772864`、`EXE_MTIME=2026-12-09 06:15:09`、`ARGS=build -j 1 -p tl-cli --bin tensorlab`。
- **exe 三元组（本轮未更新，仍是 numeric v1 产物 · 中间产物·非最终）**：`target\debug\tensorlab.exe` = 180,772,864 B / mtime `2026-12-09 06:15:09.766` / sha256 `6E7C12E09A58F21D46D0C3A6948559F65DD0A521171AB7BC7BDC8B44B9CDAB11`。
- **日志**：`.tmp\build_dlfix1.log` **0 字节**，`Compiling runmat-core` / `Compiling runmat-runtime` **两行未捕获**（进程被 watchdog 终止，cargo 输出未落盘）⇒ **不补、不猜**。
- **两条后果（不得含糊）**：
  1. **「补丁能过编译」本轮未证明**——2400 s 全部消耗在 `runmat-runtime` 的 codegen（至 06:50 仍无 `*.rlib`/`*.rmeta`、无 `link.exe`，从未进入链接）。该结论只能由 numeric v2 的构建证明。
  2. **40 min 上限是 `build_dlfix.ps1` 的脚本参数（`MAX_MINUTES=40`），判断错误在我**：按本轮实测，`-j 1` + debug info 下该 crate 的 codegen 已超 40 min，上限应设 ≥90 min 或不设。**本轮不重跑**（v2 覆盖同一编译面），**参数等到构建窗结束后再改**。
- **记红一条流程过失**：Leader 06:35 指示「判到在算就继续等」时，我回「在算」**但未同时告知「脚本有 40 min 硬上限，届时会被自己掐断」**——该前提缺失使「继续等」变成了「等到被掐」。后续凡报告「在算」，**必须同句带上该任务自身的超时/上限条件**。

### A0.12 v2 链接失败的**形态签名**（只读、可复算，供 v3 对照；**不含原因断言**）

**做法（可复算；脚本 `analyze_lnk_groups.ps1`）——归组规则写死，避免口径漂移**：
- `LNK2019`（「符号 X 由函数 Y 引用」）按**引用方 Y** 的 crate 标记归组；
- `LNK2001`（「符号 X 被多个目标引用」）按**符号自身**的 crate 标记归组；
- `anon.<32hex>.<name>.llvm.<name>` 这类 thunk **不含 crate 名**，故落入 `OTHER`（除非引用方带标记）。**`OTHER` 大不是「没分类」，是 thunk 本身无名**。

**输入指纹**：`.tmp\k13\build-v2-fail-link.log` = 863,263 B / mtime `2026-12-09 07:49:21.623` / sha256 `9E63F1B619749D637793C3F2124077842EB81BE795936F49E3618A37F2369955` / `ReadAllLines` **2157 行**（其中含 `LNK2019` 或 `LNK2001` 的 **2036** 行）。

**总账 + 一条独立交叉核对**：`LNK2019` = 1093 行（去重符号 **1093**）、`LNK2001` = 943 行（去重符号 **398**）；**并集去重 = 1189**，与链接器自报的 `LNK1120: 1189 个无法解析的外部命令` **逐数相符**。这是两套互不依赖的计数（我的正则 vs MSVC 的计数）第一次对齐，可当作「解析没漏行」的**必要条件**（不是充分条件，坑 77）。

**按 crate 分组（行数；v3 复现时这两列可直接比）**

| 组 | `LNK2019`（按引用方） | `LNK2001`（按符号） |
|---|---|---|
| `runmat_runtime`（本体 / builtins / analysis） | 605 | 77 |
| `serde_json` | 321 | 11 |
| `serde_core`（含 `serde_yaml` 的 `custom` 实例） | 143 | 7 |
| `rustfft` | 8 | 0 |
| `nalgebra` | 6 | 0 |
| `jpeg_decoder` | 5 | 0 |
| `hashbrown` | 3 | 0 |
| `OTHER`（thunk 无 crate 名；其中 2 行引用方为 `runmat_types`） | 2 | 848 |

**三处结构量（比分组更能和 v3 对齐）**
1. 日志中出现的**唯一 rlib**：`librunmat_runtime-e185bad2ea192022.rlib`（1 个）。
2. **唯一 `extra-filename`** = `e185bad2ea192022`；**唯一第 4 段** = `0nsycjw`。
3. 引用侧涉及 **57 个 CGU 哈希**。

⇒ **全部未解析引用都出自同一轮、同一份 `runmat-runtime` 产物**；跨 crate 的差别只在于「谁引用了谁的实例化」。

**样例原文**：各组至多 3 行原文落在 `.tmp\k13\lnk-signature-v2.txt`（17,756 B / 89 行 / sha256 `0803560ABC712B036A0A0D447F47931110DE8A2F8A48BD18121838DB83E92823`），**消息里不重复贴**（单行 >300 字符）。

**边界（必须同写）**：以上全部是**形态**，**不构成原因**。「同一轮单 crate 产物里出现 1189 个未解析符号」既可能是增量/CGU 不自洽，也可能是别的机制（泛型实例未落地、codegen-units 组合、链接顺序）。**判不了**。

**与 v3 的对照条款（Leader 07:54 给出的前提，非我实测）**：v3 于 `07:52:30` 起跑，且 numeric 先做了 `cargo clean -p runmat-runtime`（报 Removed 3858 files / 20.5 GiB），即**从零重建**。故：
- 若 v3 **仍复现**同形态（尤其 `distinct_symbols ≈ 1189`、单 rlib/单 `extra-filename`），则我此前的「增量缓存被半写污染」假设**被证伪**，**不得**再以「污染」作解释；
- 若 v3 **成功**，则本节是本单**唯一一次失败形态的画像**，替代「口头描述不可复现的链接失败」。

### A0.13 自审：本文件中**依赖「已灭失/不可再核」证据**的表述清单（Leader 08:20 指令 (c)）

**自审方法（可复算）**：先把本文件引用到的**每一个外部载体**重新取一次 `存在性 + bytes + 行数 + sha256`（只读 `.tmp\`、`docs\`；**不碰 `target\`**）；再逐条比对各表述所依赖的载体是否仍可核。

**证据等级定义（本节新立，供后续沿用）**
| 等级 | 定义 | 可否复算 |
|---|---|---|
| **L1 原件在位** | 被引文件仍在且 `bytes/行数/sha256` 与文中记录一致 | **可**（给命令即可复算） |
| **L2 采样级** | 当时仅**实时读取目录/进程**，输出**未落盘**；对象此后已被删除或已退出 | **不可** |
| **L3 转述级** | 原件已被覆盖或从未持有原件，内容来自当场阅读记录或他人转述 | **不可** |
| **L4 窗口内不可核** | 对象在 `target\` 下，构建窗口内禁查（纪律约束，不是证据消失） | 待窗口结束后可核 |

**载体复核实测（`2026-12-09 08:2x`，只读）**

| 载体 | 现值 | 等级 |
|---|---|---|
| `REPORT.md` | 43,872 B / 449 行 / `DFA6DD02…5659`（未变） | **L1** |
| `REPORT-ADDENDUM-01.md`（本文件） | 42,779 B / 380 行 / `72AE4849…B164`（追加前的自身指纹） | **L1**（自指，见下方免责） |
| `.tmp\obs_build_v2.md` | 1,855 B / 21 行 / `4FF51CFD…1CB1`（未变） | **L1** |
| `.tmp\gitdiff_dlfix_vs_HEAD.txt` | 5,776 B / 97 行 / `64818566…B94D`（未变） | **L1** |
| `.tmp\k13\build-v2-fail-link.log` | 863,263 B / 2,157 行 / `9E63F1B6…9955`（未变） | **L1** |
| `.tmp\k13\lnk-signature-v2.txt` | 17,756 B / 89 行 / `0803560A…2823`（未变） | **L1** |
| `.tmp\done_dlfix1.txt` | 340 B / 14 行 / **`33D514B4B91CD77F…`**（文中原只记 340 B，sha 为新补） | **L1** |
| `.tmp\start_dlfix1.txt` | 334 B / 9 行 / **`AD5EC1C2904B7AD3…`**（sha 为新补） | **L1** |
| `.tmp\build_dlfix1.log` | **0 B** / `E3B0C442…`（空文件即该 sha，与"未落盘"一致） | **L1**（可证"确实为空"） |
| `.tmp\build_dlfix1.log.err` | 809 B / 15 行 / `4FFD6EA5…` | **L1** |
| `P5-CASES-EXPECT.md` / `p5_netbytes.ps1` | 4,537 B / `C4F00766…` ；5,906 B / `A777E97F…`（均未变） | **L1** |
| **`.tmp\k13\build-v2-run.out`** | **0 B，且正被 v3 进程独占（`Get-FileHash` 报"正由另一进程使用"），mtime `07:52:27.851`**；numeric 于 `08:05:56` 做的 `.v3-snapshot-0806` 副本**也是 0 B** | **原件已灭失**（L3） |
| **`.tmp\k13\build-v2.log`** 的 v2 版内容 | 该路径**现被 v3 占用**，现长 801 B / mtime `07:52:55.656`。**注意：与 v2 的 801 B 是同字节数的巧合**，不得把现值当 v2 证据 | **原件已被覆盖**（L3） |
| `target\debug\deps\librunmat_runtime-e185bad2ea192022.rlib` | 已随 `cargo clean -p runmat-runtime` 删除（Leader 08:20 转述 Removed 3858 files / 20.5 GiB） | **已灭失**（L3） |
| `target\debug\incremental\runmat_runtime-3sz81lhwp8oa3`（11,637 MB） | 同上，已被 clean 删除 | **已灭失**（L2→L3） |
| `target\debug\tensorlab.exe` 三元组 | 构建窗口内**禁查** | **L4** |

**逐条待订正清单（`文件:行` + 原文片段 + 现值等级 + 应改成什么）**

| # | 位置 | 原文片段（截） | 现值等级 | 应改成 |
|---|---|---|---|---|
| 1 | 本文件 **:21** | 「`rustc` PID 8096 CPU 时间 **748.44 → 809.86 → 922.55 秒**」 | **L2**（进程已退出，采样未落盘） | 保留数值，**加标注**「实时采样，未落盘，不可复算；口径 `(Get-Process).CPU`」 |
| 2 | **:22** | 「`.rcgu.o` 持续新增：06:34:30 / 06:34:51 / …」 | **L2**（该 crate 产物已被 clean 删除） | 加标注「目录快照已随 clean 灭失，**不可再现**」 |
| 3 | **:23** | 「`tensorlab.exe` 保持 180,772,864 B / mtime 06:15:09 **未被覆盖**」 | **L4** | 加标注「target 侧，构建窗口内无法复核」 |
| 4 | **:28-31** | 「`ba3454f3*` 共 **461** 个 … `e185bad2*` 共 **215** 个，其中 **141** 个落在本轮窗口」 | **L2** | 加标注「`deps` 该 crate 产物已随 clean 删除，计数不可复算」 |
| 5 | **:37** | 「截至 06:50:52 仍**没有** `runmat_runtime-*.rlib` / `*.rmeta`」 | **L2** | 同上标注 |
| 6 | **:58-59** | 「`rustc`（8096）：+61.42 s」「`rustc`（13580）**Threads=6**，20 s +15.91 s」 | **L2** | 同上标注（进程号已不存在） |
| 7 | **:76-78** | incremental 三目录表（11,637 MB / 7,604 MB / 608.1 MB） | **L2**（至少 `3sz81lhwp8oa3` 已被 clean 删除） | 表下加「体量与时刻为当时 `Get-ChildItem` 采样，目录现已被删除」 |
| 8 | **:99-104** | 「`deps` 中 `.rlib`/`.rmeta` 计数 = **0**」「`.rcgu.o` 末次 mtime `06:57:20`」「`artifacts` 无 07:0x 产物」 | **L2** | 加标注；**结论边界不变**（本就只作事实） |
| 9 | **:103** | numeric pre-lto.bc `07:15:58.503 / 07:16:00.910 / 07:16:04.112`（2,661,996 B） | **L2（他人采样转述）** | 标注出处为 Leader 转述，且原件已被 clean 删除 |
| 10 | **:117-120** | 「零 error 行、日志 801 B、末行 `Compiling runmat-runtime v0.6.2`」 | **L3**（文中已标「Leader 转述」，级别正确） | **补一句陷阱提示**：`build-v2.log` 现值 801 B 是 **v3** 写的，**同字节数纯属巧合**，不得反引 |
| 11 | **:190** | 「`.tmp\k13\build-v2-run.out` 原文：`START=… EXIT=101 END=… LOG_BYTES=863263`」 | **降为 L3**（原件已被 v3 覆盖为 0 B，且被独占锁定） | 改为「**原件已灭失**；本行为我 07:5x 读到时的记录 + Leader 07:54 转述，**不可再复算**」 |
| 12 | **:191-193** | fail-link 末两行（`LNK1120: 1189…` / `could not compile tl-cli`） | **L1**（文件在位，sha 与本表一致） | 无需改，可**补**「可复算：对 `build-v2-fail-link.log` 取 sha 比对」 |
| 13 | **:194** | 「函数**集中在** `serde_json` / `jpeg_decoder` / `rustfft` / `nalgebra` 的 monomorphization」 | **事实需收窄**（被 §A0.12 量化修正） | 改为「按行数，最大组是 **`runmat_runtime` 605** 与 **`serde_json` 321**；`jpeg_decoder` 5 / `rustfft` 8 / `nalgebra` 6 **合计 19 行，属零星**」——**原「集中」二字不成立** |
| 14 | **:195** | 「类型检查全过、`librunmat_runtime-*.rlib` **已产出**，死在 `link.exe`」 | 半 L1 半 L3 | 改「rlib **本身**已随 clean 删除；『已产出』仅由**日志引用行**支撑（日志在位，L1）」 |
| 15 | **:197** | 「连续写入 **143** 个 `.0d6fxj5.rcgu.o`」 | **L2** | 加标注（目录已删） |
| 16 | **:199** | 「建议 … 删 `incremental\runmat_runtime-3sz81lhwp8oa3`，11,637 MB」 | **建议已失效** | 改为「**该建议已被抢先执行**：numeric 做了 `cargo clean -p runmat-runtime`（Leader 08:20 转述）；本条只留历史」 |
| 17 | **:335** | 「`.tmp\done_dlfix1.txt` 原文：`EXIT=-1` …」 | **L1** | 可补 sha `33D514B4…` |
| 18 | **:336** | exe 三元组 180,772,864 B / `06:15:09.766` / `6E7C12E0…` | **L4** | 加标注「target 侧，窗口内禁查；且该 exe **非最终产物**」 |
| 19 | **:3** | 「`REPORT.md` 43,872 B / 449 行 / `DFA6DD02…5659` 冻结」 | **L1**（复核一致） | 无需改 |
| 20 | **:128-133** | 脚本 parse **0 错误**、`.m` 总数 **39** | **L1（08:2x 已复跑，结论一致）** | 无需改；可**补**「另 `p5_netbytes.ps1` / `analyze_lnk_groups.ps1` 亦为 0 错误 ⇒ 现共 6 个脚本 0 错误」 |
| 21 | **:241-247** | §A1.3 七处现文件内容（行号+文案） | **L1（08:2x 已 grep 复跑，逐条一致）** | 无需改；行号实测为 `339/340`、`509/510`、`384/385`、`555/556`、`384/385`、`555/556`、`201/202` |
| 22 | **:291-296** | 6 个 `.ps1` bytes 全 `>0x7F`=0、无 BOM | **L1**（bytes 复核一致） | 无需改；可补 sha 前缀 |
| 23 | **:251** | `ishermitian.rs:1141-1146` 单测 `rejects_unsupported_input_type` | **L1**（现文件 `:1145` 仍为 `assert!(message.contains("unsupported input type"))`） | 无需改 |

**共性归因（比逐条订正更重要的一条纪律）**：`L2` 项**全部**是两类对象——
1. **已退出进程的瞬时计数器**（`.CPU`、`Threads`）；
2. **已被 `clean` 删除的目录快照**（`deps\*.rcgu.o`、`incremental\*`）。
⇒ **对策（写死）**：凡要引用这两类对象，**必须在同一步把读取结果落盘成文件并给 sha256**，否则正文只能写「采样级」，**不得**在后续章节里被当作可复算证据二次引用（本轮 §A0.12 的 `lnk-signature-v2.txt` 就是按此做的**正例**）。

**本节自身的一条免责**：本表引用的「本文件 42,779 B / 380 行 / `72AE4849…`」是**追加本节之前**的自身指纹；本节追加后本文件已变（新指纹见交付报文），**自指 sha 一律只能由外部记录引用**（沿用本单既有约定）。

### A0.13b CPU 取值口径与「2 倍差」的算术澄清（Leader 08:20 指出，属证据强度事实）

**我的取值方法（如实）**：`(Get-Process -Id <pid>).CPU`，即 .NET `Process.TotalProcessorTime` 的**秒数**，**是所有线程 kernel+user 时间之和**，**未除以核数**；「≈97% 单核」是指「1 s 挂钟里消耗 0.97 s CPU 秒 ⇒ 相当于一个逻辑核的 97%」，**不是**「整机 12 核的 97%」。**我未使用任何其它计数器**（未用 `Get-Counter`）。

**「差约 2 倍」不成立——那是跨时刻比较**（本单 06:32 已被 Leader 自己撤回的同类错误）：
- 我报的两点：`08:07:39` → **730.75**；`08:08:39` → **788.92**（Δ**+58.17 s / 60.0 s**）。
- Leader 实测：`08:20:16` → **1,481.0**，与我的**最后一点**相差 692.08 CPU 秒，而两点之间挂钟差 **11 min 37 s = 697.0 s** ⇒ `692.08 / 697.0 = **99.3%**`。**同一 pid、同一计数器、线性自洽**。
- 我另在 `08:25:54.417` 取到 **1,815.422**：与 Leader 的 1,481.0 相差 334.42 s，挂钟差 **338.4 s** ⇒ **98.8%**。**三条独立读数落同一条直线上 ⇒ 计数器一致，无 2 倍偏差。**
- ⇒ **结论：「绝对值不可引」这句话本身不成立**；真正不能做的是**把不同时刻的绝对值直接相减/相除当速率**。**可引用的量是「同一 pid、同一计数器、同一次采样内」的 Δ。**

**Leader 要求的口径已照办**：同一 pid（4680）、同一计数器（`Process.CPU`）、间隔 ≥5 min 的两点 —— 见下一节实测。

### A0.13c 按 Leader 口径的 CPU 两点实测（pid 4680，间隔 305.6 s，只读）

```
counter = System.Diagnostics.Process.CPU  (TotalProcessorTime, 秒, 全线程 kernel+user 之和, 未除核数)
pid     = 4680        process_start = 2026-12-09 07:52:55.665
t1      = 2026-12-09 08:25:54.417   cpu1 = 1,815.422
t3      = 2026-12-09 08:31:00.057   cpu3 = 2,118.578
wall    = 305.6 s
delta   = 303.156 CPU 秒  ->  core_fraction = 0.9919  (≈ 99.2% 单核)
```

- **判读**：Δ/挂钟 = **99.19%** ⇒ 该 `rustc` 在整段 5 min 内**稳定占满约一个逻辑核**，**在算，不是卡死、不是等锁**（对照码：差值≈0 才是卡死）。
- **口径边界（写死）**：本数值只说明「有没有在干活」，**判不了「干得对不对」**，也**不进本单验收判据**（沿用 §A0.2 的定位）。
- **可引用形态**：**同一 pid、同一计数器、同一次采样的 Δ/挂钟**。**不得**把本次 `2,118.578` 与其它时刻的绝对值相减后当速率用（§A0.13b 澄清的正是这一点）。
- **未落盘免责**：本节数值来自实时采样，**未落盘成文件** ⇒ 按 §A0.13 自定的纪律，属 **L2 采样级**，同样**不可复算**；除非后续把采样写入文件并给 sha256（下一轮起照此办）。

### A0.13d 两处接收订正（Leader 08:31，含我 §A0.13 表中一处**错**要收回）

**(1) CPU 条文定稿（Leader 08:31 自认跨时刻相减，并给第四条点）**
- Leader 补测：`2,165.016 @ 08:31:47.672`，与我的 `2,118.578 @ 08:31:00.057` 相隔 **47.615 s**，Δ**46.438** ⇒ **97.5%**。至此四条点（`730.75 / 788.92 / 1,815.422 / 2,118.578` + Leader 的 `1,481.0 / 2,165.016`）**全部落在同一条直线上**。
- **定稿条文（写死）**：**CPU 绝对值可引，但必须与采集时刻成对出现**；**速率只能在「同一 pid + 同一计数器」上用两点 `Δcpu/Δt` 算**；**脱离时刻单独出现的绝对值不可引**。
- **同时澄清一条更细的边界**：**「60 s 短间隔不足以下结论」是错的**——同 pid、同计数器、**两点**即可算速率；**不足的从来不是间隔长度，而是「只有一点」**。

**(2) 我 §A0.13 表 `:10` 行的「同字节数纯属巧合」**——**该判断错误，收回**。
- **Leader 08:31 给出正确机制**：`build-v2.log` 现值 801 B 与 v2 同为 801 B，**不是巧合**，而是**相同输入下的确定性前缀**（同一条 deprecated warning + 同一行 `Compiling runmat-runtime`）。
- **危险恰恰在这里（比巧合更该记）**：**「日志字节数没变」会被误读成「没进展」**，而它在**确定性前缀阶段本来就该不变**。
- ⇒ **判进度的合法信号只剩两个**：① **CPU 两点 Δ**（证明在算）；② **产物落盘时刻**（§A0.7）。**日志字节数不得单独用作进度判据**，也不得用作「卡住」的证据。
- 级别说明：本条的机制解释来自 Leader（**L3 转述**）；我侧对该日志**读取被 v3 独占锁阻断**（`Get-FileHash` 报"正由另一进程使用"），**未独立验证**，故不写成我实测。

### A0.14 v3 里程碑客观量（`08:42` 采样；**不碰 `target\`**，只用进程元数据 + `.tmp\k13` 元数据）

**为什么能记**：以下全部来自 **进程表 / WMI 命令行 / `.tmp` 文件长度与 mtime**，**未读取任何 `target\` 文件内容、未取任何 target 指纹**。

| 观测 | 值 | 说明 |
|---|---|---|
| `rustc` **PID 4680**（`--crate-name runmat_runtime`） | `08:31:00` 仍在（CPU 2,118.578）→ `08:42:31` **已消失** | **`runmat-runtime` 该编译单元已结束**（且不是唯一单元：见下一行，构建继续 ⇒ 是**成功结束**，不是失败中止） |
| `cargo` PID 2192 | **仍在**（PPID 14016），CPU 2.25 s | 命令行原文：`cargo.exe build -j 1 -p tl-cli --bin tensorlab` |
| 新 `rustc` **PID 13696** | `08:41:21` 起，PPID = **2192**（cargo 直接子进程） | 命令行原文（截）：`rustc.exe --crate-name tensorlab --edition=2021 apps\tl-cli\src\main.rs … --crate-type bin --emit=dep-info,link -C embed-bitcode=no -C debuginfo=2 -C metadata=4d22724d28059c85 …` ⇒ **正在编 `tensorlab` 这个 bin** |
| 新 `link.exe` **PID 3372** | `08:41:46` 起，PPID = **13696** | 命令行原文（截）：`…\MSVC\14.51.36231\bin\HostX64\x64\link.exe @…\target\debug\deps\rustceNbC0z\linker-arguments` ⇒ **已进入最终链接** |
| `.tmp\k13\build-v2.log` | 801 B → **5,979 B**，mtime `08:40:39.060` | **内容仍被占用无法读取**（`ReadAllBytes` 报"正由另一进程使用"）⇒ 按 §A0.13d，**长度变化只作"越过确定性前缀"的旁证，不作进度判据** |
| `.tmp\k13\build-v2-run.out` | 仍 **0 B** / mtime `07:52:27.851` | **尚无 `EXIT=`**，启动器未收尾 |
| `.tmp\k13\build-v2-times.txt` | 34 B，`START=2026-12-09 07:52:30.700` | 与 Leader 通报一致 |

**可下的最小结论（只到这一步，不越界）**
1. **`runmat-runtime` 在 v3（从零重建）下编译通过** —— 依据：该 rustc 退出后 cargo **继续**派出下一个 rustc 并最终进入 `link.exe`；若该 crate 失败，cargo 会在其退出处终止，不会出现下游 bin 的链接（**这是"进程关系 + 阶段推进"，不是"编译日志说成功"**）。
2. ⇒ **P4 的「补丁能过编译」这一级，在 v3 上已获得事实支撑**（00 起点、非增量继承），**但仍不等于行为已对齐**（判据仍是 P5）。
3. **`LNK1120` 是否复现，此刻未定** —— 最终链接**正在进行**，结果只能等 `build-v2-run.out` 出现 `EXIT=`。**不预测**。

**级别**：本表为**实时采样（L2）**；`.tmp` 两项有长度/mtime 可复核，但**内容不可读**，故相关因果判断只写"能到哪一步"，不写失败的归因。

### A0.15 **P5 行为级复核已在最终 exe 上跑完：VERDICT=PASS（pass=33 / fail=0）**

**被测 exe（只按 sha256 认）**：`F:\软件开发\TensorLab\target\debug\tensorlab.exe` = **180,847,104 B / mtime `2026-12-09 08:44:36.129` / sha256 `BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE`**
**构建收据**：`START=2026-12-09 07:52:30.700 EXIT=0 END=2026-12-09 08:44:41.255`；日志 `Finished \`dev\` profile [unoptimized + debuginfo] target(s) in 52m 09s`，`Compiling runmat-runtime v0.6.2` → `…→ runmat-core → tl-* → tl-cli`，**零 error、零 `LNK` 行** ⇒ **P4「补丁能过编译」已证**（从零 13 crate）。

**执行**（先声明「我起 P5 了」再跑；脚本 `p5_netbytes.ps1` + `capture_tl_run.ps1`，`-Tag p5v3`，`-TimeoutMs 180000`）：
```
#src residue unsupported_input_type_debug=0  (bandwidth.rs=0 ishermitian.rs=0 issymmetric.rs=0 symrcm.rs=0 diagonal_triangular.rs=0)
... 20 格 A 全 PASS ...
#summary pass=33  fail=0
P5 VERDICT=PASS  wrote=…\p5_verify_p5v3.txt
```

**分层结果（禁混成一列 PASS，按 §17 口径分列）**
| 层 | 覆盖 | 结果 |
|---|---|---|
| **A**（无 Rust Debug token：`CharArray(`/`Cell(`/`String(`/`Tensor(`/`Num(`/`SparseTensor(` 等） | **20/20** | **20 PASS / 0 FAIL** |
| **B**（错误文案含正确类名） | **11 格**（5 个 `dl_*`=char；`dx_bw_string/bw_cell`=string/cell；4 个 `dz_*_sparse`=double） | **11 PASS / 0 FAIL** |
| **B（A-only，无真值）** | **8 格**（`dx_{ih,is,symrcm,isdiag}_{string,cell}`，§19.2 记红） | **8 SKIP（不是 PASS）** |
| **D**（`dz_isdiag_sparse` 必须仍成功） | 1 格 | **PASS，stdout=`1`** |
| **SRC**（源码侧 `unsupported input type {:?}` 残留） | 5 文件 | **0** |

**文案实测原文（`stderr.bin` 逐字节读出，取四类代表）**
- `dl_bandwidth` → `bandwidth: invalid input: unsupported input type **char**; expected numeric or logical values`
- `dx_bw_string` → `… unsupported input type **string**; …`；`dx_bw_cell` → `… **cell**; …`
- `dz_bw_sparse` → `… unsupported input type **double**; expected numeric or logical values` ← **sparse 格：文案自相矛盾**
- `dz_ih_sparse` → `… unsupported input type **double**; expected numeric or logical matrix` ← 同上
- `dl_isdiag` → `… unsupported input type **char**; expected numeric, logical, sparse, complex, or gpuArray matrix`
- `dz_isdiag_sparse` → `stderr` 仅 `[VM 26.0 ms]`，`stdout=` `1` ⇒ **isdiag 不变，合法稀疏仍成功**

**结单口径（照 §17 原文执行，不改写）**：「**5 处 Debug 泄漏已消除**；其中 **4 个 sparse 格转为『文案自相矛盾』，仍未对齐**，根因在 **L2 不接受 sparse**，由 `TL-L2-SPARSE-MATRIX-FUNC-ACCEPTANCE` 承接」。**不写「5 处已修复」；不发明 `sparse double`。**

**产物指纹（口径：bytes / 行数 / sha256）**
| 文件 | bytes | 行数（口径 B） | sha256 |
|---|---|---|---|
| `p5_verify_p5v3.txt` | 2,691 | 48 | `8EB2724139B78B0A316F093EE0C6C5EB3FFAB0136E2E74273D43DB8EBE58F584` |
| `tl_p5v3_p5_20.tsv` | 3,663 | 28 | `878CB3DC9E07E00033212CADBC70A38CA00817726DB6BD29D7D49F64957E78C2` |
| 逐格原始字节 `TL_p5v3_p5_<cell>.{stdout,stderr}.bin` | **41 个**（20×2 + 1 tsv 的伴生） | — | 逐格 sha 已记入 verify txt |

**边界（必须同写）**
1. 该 exe 是**合并树**产物：同时含 numeric 在 `runmat-core\src\session\{run,compile,mod}.rs` 的改动 ⇒ **P5 结果不能单独归因于本单 7 站点**。
2. **8 个 A-only 格仍无真值**（§19.2 记红）⇒ 它们**只过了 A 层**，**不得**计入「对齐」。补真值＝改尺子，**须用户批**，本单未做。
3. 「增量缓存被半写污染」假设：v3 从零成功 ⇒ **既未证伪也未证明**（无对照），**不得再作解释理由**。
4. 本节的 `EXIT=0` 与 `END` 有**原件在位可复算**（`.tmp\k13\build-v2-run.out` 82 B），与 §A0.11 的 v2 收据（原件已灭失、L3）**级别不同**，不可混引。

---

## A2 `TL-L5-CROSS-CHECK-ORDER`（G2）取证：真因是「char 无隐式数值转换」，不是「校验顺序错位」

本节为 2026-12-09 20:11–20:22 在 exe `BB986306…` 上的实跑取证。**未改任何源码、未改任何用例与断言**（任务书：未拿到真值前不得改实现）。

### A2.1 被测物三元组

| 角色 | 对象 | bytes | 时刻 | sha256 |
|---|---|---|---|---|
| 被测 exe | `target\debug\tensorlab.exe` | 180,847,104 | mtime `2026-12-09 08:44:36.129` | `BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE` |
| 真值侧 | MATLAB | — | stdout 首行 `MATLAB=26.1.0.3203278 (R2026a)` | — |

`20:11:25` 复核：该 exe 与本单 08:52 建档时为**同一份**（bytes + mtime + sha 三项相符），故本单结果与被 P5 复核过的最终 exe 同源。

### A2.2 cross 真值矩阵（12 格，按 Leader 要求分两组）

MATLAB 侧 `-batch` 单次执行，`ELAPSED_MS=14340`，`TIMEOUT_120s=false`；stdout 为 **UTF-8**（按 UTF-8 解码，不按 GBK）。

**组 A「同参数、维长=3」（应当成功）**

| 格 | 调用 | R2026a | TL（`BB986306…`） |
|---|---|---|---|
| C2 | `cross('abc','def')` | **OK** `class=double size=[1 3]`，值 `-3 6 -3` | **ERR** `RunMat:cross:InvalidInput` / `cross: unsupported input type char; expected numeric or logical values` |
| C5 | `cross([1 2 3],[4 5 6])` | **OK** `double [1 3]`，值 `-3 6 -3` | **OK** `shape=[1 3] cls=[double]`，值 `-3 6 -3`（逐值一致） |
| C7 | `cross([1 2 3],'abc')`（double×char） | **OK** `double [1 3]`，值 `-96 192 -96` | **ERR** 同上 char 文案 |

**组 B「维度/尺寸不合」（应当失败）**

| 格 | 调用 | R2026a | TL（`BB986306…`） |
|---|---|---|---|
| C1 | `cross('a','b')`（char 1x1） | ERR `MATLAB:cross:InvalidDimAorBForCrossProd` / 「在获取交叉乘积的维度中，A 和 B 的长度必须为 3。」 | ERR `RunMat:cross:InvalidInput` / `unsupported input type char; …` |
| C3 | `cross('ab','cd')`（char 1x2） | ERR 同 id / 同文案 | ERR 同 char 文案 |
| C11 | `cross('abc','de')`（1x3 vs 1x2） | ERR 同 id / 同文案 | ERR 同 char 文案 |
| C12 | `cross('a','b',2)` | ERR 同 id / 同文案 | ERR 同 char 文案 |
| C4 | `cross([1 2],[3 4])` | ERR 同 id / 同文案 | ERR `inputs must have a dimension of length 3` |
| C6 | `cross([1;2],[3;4])` | ERR 同 id / 同文案 | ERR `inputs must have a dimension of length 3` |
| C8 | `cross(1,2)`（标量） | ERR 同 id / 同文案 | ERR `inputs must have a dimension of length 3` |
| C9 | `cross([1 2 3],[4 5 6],1)` 显式 dim=1 | ERR 同 id / 同文案 | ERR `cross: dimension 1 must have length 3` |
| C10 | `cross([1 2 3],[4 5 6],3)` 显式 dim=3 | ERR 同 id / 同文案 | ERR `cross: dimension 3 exceeds the number of array dimensions (2)` |

### A2.3 顺序结论（判据写死，结论与立项时的假设相反）

判「校验顺序错位」的正确判据是**两组同时看**：
- 组 A ≥1 格成功、组 B 全失败 ⇒ 该校验顺序与 MATLAB 一致；
- 若组 A 也失败于「类型」，且组 B 只在 char 格落到「类型」、其余落到「维度」，则差异由**类型转换缺失**产生，而非先后次序。

实测：
1. **组 A 3 格里 TL 只成功 1 格（C5），失败的 C2/C7 全部是 char** ⇒ 同参数组已分裂，且分裂因子唯一 = `char`。
2. **组 B 9 格里 MATLAB 9/9 同一个 id**（`MATLAB:cross:InvalidDimAorBForCrossProd`）；TL 却给出 **3 类**文案（char 类型 4 格、无长度 3 维 3 格、显式 dim 2 格）⇒ 维度不合组也分裂。
3. 关键反证：若真因是「类型校验排在维度校验之前」，那么即便把顺序调成维度优先，**C2（char 1x3，维度合法）仍然会报类型错**，而 MATLAB 在 C2 上是**成功**的。顺序调整无法解释 C2 ⇒ **顺序假设被证伪**。
4. 事实层面的「先报类型」是对的（代码确实在维度检查前失败），但它只是症状：失败发生在**从来没进入数值化之后**的那一步。

⇒ **结论：MATLAB 的 `cross` 没有「类型错」这一支**（char 一律先隐式转 double）；TL 的差异来自「char 不被转成 double」，不是「两个校验的先后」。立项时「MATLAB 报维度错、TL 报类型错 ⇒ 校验顺序错位」的因果**不成立**，此处显式订正。

### A2.4 根因（源码可见，非推断）

- 公共数值化函数 `runmat-runtime\src\builtins\common\tensor.rs:251-265` `fn value_into_tensor_impl`：match 分支只有 `Tensor` / `LogicalArray` / `Num` / `Int` / `Bool`，其余落入 `other => Err(\"{name}: unsupported input type {}; expected numeric or logical values\")` —— **没有 `Value::CharArray` 分支**。
- `runmat-runtime\src\builtins\math\linalg\ops\cross.rs:430-433`：`tensor::value_into_tensor_for(CROSS_NAME, lhs_host)` 与 `(…, rhs_host)` 两处调用该函数，失败即 `.map_err(cross_invalid_input)` ⇒ 报 `RunMat:cross:InvalidInput`。这两行在 `ensure_same_size` / `resolve_dimension` **之前**，因此 char 永远到不了维度检查。
- char→double 在本仓**不是公共能力，而是每个 builtin 各自复制的私有 helper**：`math\elementwise\plus.rs:1040-1043` `fn char_array_to_tensor(chars: &CharArray)`（`chars.data.iter().map(|&ch| ch as u32 as f64)`），同形复制还出现在 `minus.rs:1015`、`ldivide.rs:1179`、`diag.rs:2121`、`kron.rs:782`、`issorted.rs:1668`、`gpuarray.rs:1433`。`cross` 与 `sum` 恰好**没有**这份 helper。

### A2.5 连带面（4 个探针，证明这是函数族缺口而非 cross 单点）

| 探针 | R2026a | TL（`BB986306…`） |
|---|---|---|
| P1 `'abc' + 0` | OK `double [1 3]` = `97 98 99` | OK `cls=[double]` = `97 98 99` |
| P2 `'a' * 2` | OK `double [1 1]` = `194` | OK `cls=[double]` = `194` |
| P3 `double('abc')` | OK `double [1 3]` = `97 98 99` | OK `cls=[double]` = `97 98 99` |
| P4 `sum('abc')` | OK `double [1 1]` = `294` | **ERR** `RunMat:sum:InvalidInput` / `sum: invalid input: sum: unsupported input type char; expected numeric or logical values` |

⇒ 运算符层（P1/P2）与显式转换（P3）**有** char→double；走 `value_into_tensor` 的 builtin（P4 `sum`、C2/C7 `cross`）**没有**。差异原因是「复制了 helper 的函数有，没复制的没有」，属**函数族级不一致**。

### A2.6 定层与修复方案（本轮只评估，不实施）

**层归属：L5**（`runmat-runtime` builtins 公共转换层），在我的域内；但**改它属于行为语义变更**，按团队约定须用户批，且本轮任务书明令「未拿到真值前不得改实现」——真值已拿到，仍**不在本单实施**。

三条候选，按影响面从小到大：

1. **最小面**：给 `cross` 加一份本地 `char_array_to_tensor`（与 `plus.rs:1040` 同形），只动 `cross` 一个函数。副作用：cross 与 sum 等仍不一致，同族缺口继续分散。
2. **归口**：在 `value_into_tensor_impl` 增加 `Value::CharArray(ca) => …`，一处覆盖所有消费方。**代价是一次覆盖多个函数族**的行为语义变更；且不能假定所有消费方都该转换（`issorted`/`kron` 等各有独立路径与既有语义），须先列全调用点、逐函数对 MATLAB 真值复核。
3. **不改**：只登记缺陷与证据。

建议：先做 **2 的调用面盘点**（`value_into_tensor` / `value_into_tensor_for` 全部调用点 + 各自在 MATLAB 下对 char 的既有语义），再在 1 与 2 之间选。**禁止在未列调用面的情况下直接做 2。**

### A2.7 证据指纹（bytes / sha256；行数口径 B = `ReadAllLines`）

| 文件 | bytes | sha256 |
|---|---|---|
| `docs\review\2026-12-09-debug-leak-siblings\tl_g2v3_cross_12.tsv` | 4,572 | `78B6CF2F9EA04BE5DE5FD3EFB4FB6992EDC21B7AFBA76E71798BC0C9C18FE7FD` |
| `.tmp\ml_cross_truth.m` | 1,400 | `0F7C77E2F8D2E395C7F7DD1C73348F71583F553367D77915722D816C6AA4D454` |
| `.tmp\ml_cross_truth.stdout.txt`（**UTF-8**） | 1,934 | `80095CD90BF526D838CE74F16866615E59A490028B5D5E62DEDCB94F3F1C6116` |
| `.tmp\ml_cross_truth.stderr.txt` | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` |
| `.tmp\ml_cross_conv.m` | 529 | `801AE465999140DB3C4770ECC53D0C14D8ED55227789BF1E9B7F7599688FE138` |
| `.tmp\ml_cross_conv.stdout.txt`（**UTF-8**） | 265 | `6DDC74AFE223A0C7C289D4214365D9238352966BE6D09C2B7B9CD81B65C27E03` |
| `TL_g2v3_g2_c1..c12.{stdout,stderr}.bin` | 逐格不同 | 逐格 sha 见 `tl_g2v3_cross_12.tsv` 的 `stdout_sha256` / `stderr_sha256` 两列（12 行，无不填） |

用例 `.m` 13 个（`g2_c1..g2_c12` + `g2_charconv`，纯 ASCII）：

| 文件 | bytes | sha256 |
|---|---|---|
| `g2_c1.m` | 242 | `6E63797BA974B97772906C0AA69F66520A44239AD60758E230C38737E03092D7` |
| `g2_c2.m` | 246 | `FABC2D4E43BE54EFE246A22B732D6CE4C0CE7A85B6160B78C7C4F5791181CA55` |
| `g2_c3.m` | 244 | `8B01F06B1255D8D52EC57225C60A07653160F4807868146C8C8B779EEA09B03E` |
| `g2_c4.m` | 246 | `37CF0A195F4D6209E9A9E89F2514F47741363001D2AC23516540D4176C27BA01` |
| `g2_c5.m` | 250 | `FCA08B9AD62B4F1A336A1EC41E59F2D4BB78A33BD63AADFEC11FC24CE06A3705` |
| `g2_c6.m` | 246 | `6D6DFC65B91A4F93ECA104FE407876778D5811CD479E921BFE5EEDBF3C66667A` |
| `g2_c7.m` | 248 | `F8A6062C631EE4B07E4E2D84F19C722E1239B4ED7C2DC78FB8F9AE1012ED10A0` |
| `g2_c8.m` | 238 | `51B0B567DD7D02DADBE095010CF820D7C0DE3449B22FFB632335CE0E18E62463` |
| `g2_c9.m` | 252 | `63E1FB651B72F29EA690650116032D2E9F3EA576BF03BC307FDCDE0AA0B0CBD3` |
| `g2_c10.m` | 252 | `96CE20F2DA18A764A3DC20D616D994FEE17DE643704228148EF2FDDDC84D73DE` |
| `g2_c11.m` | 245 | `5E21B8EC9221DE30C0646BE49133495C39A0A329407A258DFA8650F896354FA1` |
| `g2_c12.m` | 244 | `589F5A472C347208CEB3E9D55D28DB5D2402890A76C615401E6B017952ECFE03` |
| `g2_charconv.m` | 699 | `2FAA60E2D8A63D67155112057EFF156F68F8B273D407B57FA6159FDAC0FF0A98` |

TL 侧采集命令原文（`capture_tl_run.ps1`，含 exe sha 硬前置）：

```
powershell -NoProfile -ExecutionPolicy Bypass -File .\capture_tl_run.ps1 -Exe F:\软件开发\TensorLab\target\debug\tensorlab.exe -ExpectSha256 BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE -Tag g2v3 -Cases g2_c1,...,g2_c12 -TsvName tl_g2v3_cross_12.tsv -TimeoutMs 180000
```

MATLAB 侧命令原文（单次 `-batch`，120 s 自设上限，全程 `TIMEOUT_120s=false`、`ELAPSED_MS=14340`，无残留 `MATLAB` 进程）：

```
D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -batch "run('F:\软件开发\TensorLab\.tmp\ml_cross_truth.m')"
D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -batch "run('F:\软件开发\TensorLab\.tmp\ml_cross_conv.m')"
```

### A2.8 边界（如实登记，不掩盖）

- 只覆盖 `double` 精度与 char/string 类；**single / complex / logical / GPU 路径未测**（未验证）。
- C11（1x3 vs 1x2）在 MATLAB 报的是**维度** id 而不是尺寸错；TL 修好 char 转换后会先撞 `ensure_same_size` 的「A and B must be the same size」。标识同为 `RunMat:cross:InvalidInput`、文案不同 ⇒ 属**修后待验**项，不得预先写成「已对齐」。
- id 命名粒度差异（`MATLAB:cross:InvalidDimAorBForCrossProd` 单一 id vs `RunMat:cross:InvalidInput` 一把抓）属 **G3′ `TL-L8-ERRID-GRANULARITY`** 范围，本节只登记、不判、不修。
- 本节不构成「cross 已可修」的批准：任何源码改动仍须 Leader/用户批，且需另开实施单（含改前改后三元组与回归格）。

# Windows 本机验收执行手册（2026-12-20 验收包）

> 适用机器：用户 Windows 权威树 `F:\软件开发\TensorLab`（下文称 **RepoRoot**）。
> 本包位置：`docs\review\2026-12-20-windows-acceptance\`。
> 本手册只做**编排与证据收集**，不改变任何验收口径；所有命令均能在仓库现有脚本/文档中找到依据，推导或无依据处统一在 [§11 TODO 与无依据项](#11-todo-与无依据项) 标注，不编造。

---

## 0. 证据边界与真实性声明（先读）

1. 本验收包由云端沙箱生成。云端沙箱**没有 Rust / MATLAB / PowerShell**，包内 `.ps1` 与 `.m` 脚本**未在云端执行过**，也未做 PowerShell 语法实机校验；两份脚本均刻意保持**纯 ASCII 内容**（规避 Windows PowerShell 5.1 把无 BOM 非 ASCII 当 ANSI 读的问题，以及 MATLAB 坑 89）。
2. 云端仓库快照的 HEAD 是沙箱分支提交，**不是**用户 Windows 权威树的 HEAD。Windows 侧实际 HEAD / 工作区状态以脚本第 00 步现场快照为准，本手册不预设其值。
3. 本次工作**只读仓库文档并新增本验收包文件**：未改产品代码、未改 `docs/testing/exe-ledger.md` 等既有文档、未 `git add/commit/push`。
4. 脚本不会把任何缺失工具导致的跳过写成 PASS。状态只有四种：**PASS / FAIL / SKIP / INCONCLUSIVE**；`SKIP = 未校验`，`INCONCLUSIVE = 证据不足或门禁返回 3`，二者都不是通过。
5. 门禁/对拍的最终数字结论由回传 raw 由团队/Ledger 复核后给出；本脚本只机械记录退出码与产物，**不替代人读八桶报告**。

---

## 1. 任务来源：12-03 v3.1 §9 原文口径

依据文件：[../2026-12-03-现状分析与下一步规划-v3.1.md](../2026-12-03-现状分析与下一步规划-v3.1.md)。

§9 标题为「**待用户裁决（v2 的 14 项 → 收敛为 7 项）**」，其中**第 1 项**逐字原文（该文件 L196）：

> **HEAD 断点后的门禁重跑**：14:15 的 raw 属 `658dfb7`，当前树已是 `64ac33b`——用户 Windows 侧是否以新 HEAD 重跑 `gates.ps1 -Stage all` 并回传（否则门禁结论仍只对旧树成立）。

同文件附录（L208–L211）补充了历史口径：

> - 所有门禁结论均引 raw 的 `20261203T141546Z-12238` 段（该段属 HEAD `658dfb7`）；**未运行任何自己的门禁**（本机缺件，§1）。
> - 未在 `git status` 353 与预期 348–350 的差异上给结论——**无 14:02 基线快照，该差异未证伪**（§5）。

**因此 §9 对本次验收的硬性要求只有一条字面动作**：在 Windows 权威树的**当前 HEAD** 上重跑 [`tools/gates.ps1 -Stage all`](../../../tools/gates.ps1) 并**回传其 raw 文件全文**（gates 结尾固定提示「请把该文件**全文回传**给团队。」）。

用户另行要求的 `fmt / layers / test -j1 / toolbox 全量 + lang / gui_smoke / rand 参考值 / 执行前快照` 是围绕该重跑补齐的证据链，其编排依据见 §4–§8；其中「执行前快照」的具体清单是**依据既有文档推导**，§9 本身没有定义「快照」的独立操作形态（见 [§11](#11-todo-与无依据项) TODO-1）。

---

## 2. 依据文件清单（均为仓库现有文件）

| 用途 | 文件 |
|---|---|
| §9 重跑原文 | [../2026-12-03-现状分析与下一步规划-v3.1.md](../2026-12-03-现状分析与下一步规划-v3.1.md) L191–L211 |
| 门禁实现与退出码 | [`tools/gates.ps1`](../../../tools/gates.ps1)（参数 L49–L65；兜底工具 L97–L99；stage：fmt L452、layers L459–L463、test L491–L509、compare L511–L517、gui L521–L544、asserts L556+；汇总退出 0/1/3 在 Write-Summary L747–L883） |
| 本机环境注入启动器（参考） | [`tools/run-gates.ps1`](../../../tools/run-gates.ps1)（硬编码本机 MSVC 14.51.36231 / SDK 10.0.26100.0 / node 路径 / C 盘满时 TEMP 改 `target\tmp`，L25–L55） |
| 冻结复跑剧本（对拍权威编排） | [../../testing/frozen-rerun-runbook.md](../../testing/frozen-rerun-runbook.md) |
| 二进制固化规则 | [../../testing/artifact-freeze.md](../../testing/artifact-freeze.md) |
| exe 台账（只追加） | [../../testing/exe-ledger.md](../../testing/exe-ledger.md) |
| 门禁语义 | [../../testing/gates-semantics.md](../../testing/gates-semantics.md) |
| 发布检查单 | [../../releasing.md](../../releasing.md) |
| 开发环境要求 | [../../development.md](../../development.md) L5–L12 |
| rand 4 seed×624 基线 | [../2026-12-11-l2-rand-twister-parity/RAND-PARITY-R1-ML-BASELINE.md](../2026-12-11-l2-rand-twister-parity/RAND-PARITY-R1-ML-BASELINE.md) |
| rand 换生成器风险处置 | [../2026-12-11-l2-rand-twister-parity/RAND-GENERATOR-MITIGATION-PLAN.md](../2026-12-11-l2-rand-twister-parity/RAND-GENERATOR-MITIGATION-PLAN.md) |

---

## 3. 前置条件

| 组件 | 要求（出处） | 现场核验/备注 |
|---|---|---|
| 操作系统 | Windows 10/11 x64（[development.md](../../development.md) L10） | 脚本按 **Windows PowerShell 5.1** 兼容编写；无需安装 PowerShell 7 |
| Rust | stable，**文档实测 1.99.0 MSVC toolchain**（[development.md](../../development.md) L9 原文「stable（实测 1.99.0，MSVC toolchain）」） | 仓库**没有** `rust-toolchain*` 文件，根 `Cargo.toml` 也**没有** `rust-version` 字段（2026-12-20 云端核实）⇒ **1.99.0 是文档实测版本，不是强制 MSRV**；现场以 `rustup show` / `cargo --version` 为准并回传（TODO-2） |
| Visual Studio | 2022/2026 Community，含「使用 C++ 的桌面开发」负载；CMake 用 VS 自带（实测 4.3.1-msvc1）（development.md L11–L12） | 若链接器报缺 MSVC/SDK，可参考 [`tools/run-gates.ps1`](../../../tools/run-gates.ps1) L25–L53 的环境注入（其中版本号是 2026-12 该机器的实测硬编码，**若与现场不符以现场安装为准**，TODO-3） |
| Node.js | **≥ 18**（runbook §1 第 8 项） | 历史本机路径 `C:\Users\admin\.workbuddy\binaries\node\versions\22.22.2-6\node.exe`（[`tools/run-gates.ps1`](../../../tools/run-gates.ps1) L10）；脚本会依次探测 PATH、`C:\Program Files\nodejs`、workbuddy 版本目录 |
| MATLAB | **R2026a**，可执行文件必须是 `D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe`（runbook §1 第 4 项；R1 §0 记录版本 `26.1.0.3203278 (R2026a)`） | runbook 明确：**不接受**退到 `bin\matlab.exe`（非管理员上下文 `EACCES`）。装在其他盘/目录时用 `-MatlabExe` 显式传 win64 路径 |
| Git / MinGit | 任一可用 git 即可；[`tools/gates.ps1`](../../../tools/gates.ps1) L97 自带 `D:\Program Files\Git`、`C:\Program Files\Git`、scoop 候选 | 2026-12-09 附录记录该机器另有 `C:\Users\admin\AppData\Local\TensorLab\tools\MinGit\cmd\git.exe`（2.55.0）与 `D:\Program Files\Git\cmd\git.exe`（2.34.0）；脚本已补 MinGit 候选，并探测 RepoRoot 内 `tools\MinGit\cmd\git.exe`（2026-12-09 时该仓库内路径 Test-Path=False，现场以探测结果为准） |
| 磁盘 | F: 盘 **Free ≥ 5 GB**（runbook §1 第 5 项，**经验阈值非实测结论**） | 脚本记录 C/D/F 余量。另：[`tools/run-gates.ps1`](../../../tools/run-gates.ps1) L30–L35 记录 2026-12 时 **C: 盘曾满（0 字节）**，故本脚本默认把 `TEMP/TMP` 指向 `RepoRoot\target\tmp`；加 `-KeepSystemTemp` 可关闭 |
| 浏览器（gui_smoke） | Edge 或 Chrome 任一 | 候选与 `gui_smoke.mjs` L76–L83 一致：`C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe`、`C:\Program Files\Microsoft\Edge\Application\msedge.exe`、`C:\Program Files\Google\Chrome\Application\chrome.exe`；其他路径用 `-Browser` 传 |

执行前还需满足（runbook §1）：

- **无残留 `cargo/rustc/link/tensorlab/MATLAB/node` 进程**；若有，**等它自己结束，不要强杀**（强杀可能损坏增量缓存，runbook §1 第 6 项）。脚本只检测记录，不替用户杀进程。
- `toolbox/**/*.m` 开跑后**冻结**：这些文件运行时热挂载，跑期间改动会使同一轮结果内部不一致（[artifact-freeze.md](../../testing/artifact-freeze.md) §2 反例 1、§3）。
- **不要执行 `cargo clean`**：`target\toolbox-tests\` 下保存着对拍证据（runbook 路径在其下），clean 会一并删除。磁盘不足时按 runbook §1 第 5 项归档**旧轮**（保留最近 2 轮），不得删除当轮要引用的文件。

---

## 4. 「清理 / 冻结 exe 三元组」的确切含义

仓库文档里「三元组」有**两组并存含义**，脚本都记录，避免口径混淆：

1. **二进制身份三元组 = SHA-256 / 字节数 / mtime（带 `+08:00`）**
   （[artifact-freeze.md](../../testing/artifact-freeze.md) §1 与 §6.6(c)：内容纯净性只由 SHA+字节判，mtime 只记录、不推断内容。）
2. **台账三元组 = 产出方 / 产出命令 / 树状态（含未验证补丁）**
   （[artifact-freeze.md](../../testing/artifact-freeze.md) §7.2；[exe-ledger.md](../../testing/exe-ledger.md) L9–L19 的 7 列把两组三元组合一：SHA-256｜字节｜mtime｜产出方｜产出命令｜树状态｜固化副本。）

**冻结动作（脚本第 04b 步自动执行，逐字落地 artifact-freeze.md §1 规则）**：

1. `cargo build -p tl-cli` 产出 `target\debug\tensorlab.exe`（bin 名是 `tensorlab`，见 artifact-freeze.md §5）；
2. 两次采样 mtime/长度，间隔 **≥ 10 秒**不变，且能用 `[System.IO.File]::Open($path,'Open','Read','Read')` 打开（防 link.exe 仍在写）；最多重试 6 次；
3. 计算完整 64 位 SHA-256，复制为 `target\artifacts\tensorlab-<sha8>-<源mtime(yyyyMMdd-HHmmss)>.exe`，**不用 `-Force`**；同名文件已存在则只复核 SHA，不一致立即报错（竞态必须暴露，不静默修）；
4. 产出：
   - `exe-triple-<stamp>.json`（身份三元组 + 固化路径 + HEAD/branch/dirty 数）；
   - `exe-ledger-row-fragment-<stamp>.md`（**7 列台账行片段，脚本不会自动写入 `docs/testing/exe-ledger.md`**——该台账只追加且树状态需人工确认，由用户/Leader 复核后手工追加，见 [§11](#11-todo-与无依据项) TODO-5）。

**关于「清理」的边界（重要）**：仓库文档**没有**「删除/清理 exe 三元组」的流程；相反，`target\artifacts\` 规定**只增不改**，既有固化副本（如 artifact-freeze.md §1 登记的两颗）**不得覆盖、不得删除**。因此本包的「清理」只包含执行前卫生：归档旧 `toolbox-report.md`、检测残留进程、记录磁盘与 TEMP 去向；**不删除任何 exe、不 clean target**。若用户本机另有「清理旧 exe」的特定操作意图，属 TODO-4，需先与 Leader 确认哪些可删——验收脚本不做删除。

> 门禁 `gates.ps1 -Stage asserts -Exe <path>` 会按台账第 1 列匹配 SHA；**新固化 SHA 若尚未手工追加台账，asserts 判 INCONCLUSIVE（rc=3）是设计内的诚实结果**（[artifact-freeze.md](../../testing/artifact-freeze.md) §7.2、[exe-ledger.md](../../testing/exe-ledger.md) L13），不是脚本失败，也不得为了变绿而伪造台账行。

---

## 5. 一键执行（推荐）

把本目录整体放到权威树同位置后，在普通 PowerShell（无需管理员）中执行：

```powershell
cd F:\软件开发\TensorLab\docs\review\2026-12-20-windows-acceptance
Unblock-File .\Invoke-WindowsAcceptance.ps1, .\ml_rand_state_refs.m
powershell -ExecutionPolicy Bypass -File .\Invoke-WindowsAcceptance.ps1
```

脚本默认：

- RepoRoot = 脚本所在目录上溯三级（校验存在 `tools\gates.ps1` 与 `Cargo.toml`，失败可 `-RepoRoot` 显式指定）；
- Stamp = 本机时间 `yyyyMMdd-HHmmss`（精确到秒）；
- 回传目录 = `F:\软件开发\TensorLab\acceptance-return\<Stamp>\`；
- MATLAB 自动探测 `D:`/`C:` 的 R2026a `bin\win64\MATLAB.exe`；浏览器按 gui_smoke 候选探测；
- rand 的 MATLAB 工作目录默认 `F:\tl_tmp\tl_rand_ref\<Stamp>\`（**纯 ASCII**，规避坑 89；F: 不存在时退 `C:\tl_tmp\...`）。

常用可选参数：

```powershell
powershell -ExecutionPolicy Bypass -File .\Invoke-WindowsAcceptance.ps1 `
  -MatlabExe "D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" `
  -Browser "C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" `
  -Zip
```

- `-Zip`：结束时在 `acceptance-return\` 下生成 `tensorlab-acceptance-return-<HOST>-<Stamp>.zip`。
- `-SkipGatesAll`：跳过第 09 步 `gates.ps1 -Stage all`（**不建议**，因为它正是 §9 第 1 项点名动作；仅在已单独跑过并收集 raw 时使用）。
- `-KeepSystemTemp`：保留系统 TEMP（默认改写为 `RepoRoot\target\tmp`）。
- `-MatlabRefDir <ASCII 路径>`：自定义 rand 脚本的 MATLAB 工作目录。

**耗时预期（务必预留）**：第 03 步全工作区测试、第 05 步全量 MATLAB 对拍（runbook 主范围 434 函数 / 3051 条 `matlab:true` 用例，另有非 true 用例）、第 09 步 `gates -Stage all`（其内部**又会**跑一遍 fmt/check/layers/test 与默认 `--no-matlab` 的 compare，见 §7 说明）可能各需数十分钟到数小时；runbook 记载仅 `cargo test --workspace` 长构建就可超过 90 分钟。脚本单步失败**不会中止**后续步骤（依赖冻结 exe 的对拍步骤在冻结失败时记 INCONCLUSIVE）。

---

## 6. 命令顺序、raw 落盘与依据

所有文件都落在 `acceptance-return\<Stamp>\`（下表 `<S>` = Stamp）。每个外部命令的 stdout/stderr 分别重定向到 `.out.log` / `.err.log` 两个文件（不能共用一个文件）。

| 序号 | 实际执行的命令（工作目录 RepoRoot） | 主要 raw 落盘 | 依据 |
|---|---|---|---|
| 00 | 环境/git/用例 JSON 哈希/`toolbox/**/*.m` 字节/磁盘/进程快照（脚本内部命令：`git rev-parse HEAD`、`rev-parse --abbrev-ref HEAD`、`log -1 --oneline`、`status --porcelain=v1`、`diff --stat`、`Get-FileHash tests\toolbox_cases\*.json` 等） | `00-env-snapshot-<S>.txt/.json`、`00-git-snapshot-<S>.txt`、`00-toolbox-cases-hashes-<S>.txt`（含与 runbook §1 第 3 项登记的 `control.json`/`optimization.json` 2026-12-07 历史哈希的 MATCH/DRIFT 对照，**信息性、不是新 HEAD 的通过闸**）、`00-toolbox-mbytes-<S>.txt`、`00-toolbox-report-preexisting-<S>.md`（若旧报告存在） | runbook §1 十项前置（第 3 项要求 32 个 json 逐个哈希；§4.1 引 `shared16-rerun-scope.md §6` 的 32 json/458 函数/3223 用例基线）；artifact-freeze.md §4（源码指纹+二进制指纹同时记录）；gates.ps1 preflight |
| 01 | `cargo fmt --all -- --check` | `01-fmt-<S>.out.log` / `.err.log` | 用户指定；gates.ps1 fmt stage（L452 同款）；AGENTS.md 检查清单 |
| 02 | `cargo xtask layers` | `02-layers-<S>.out.log` / `.err.log` | 用户指定；`.cargo/config.toml` 别名 `xtask = run --package xtask --`；gates.ps1 layers stage 调 `cargo run -p xtask -- layers`（L459–L463）。**注意**：gates note 里的「13 manifests, 54 dependency edges」是历史边数，若现场边数变化属正常，以实际输出与 `docs/facts.md` 对账，脚本不据此硬判 |
| 03 | `cargo test --workspace -j 1` | `03-test-workspace-j1-<S>.out.log` / `.err.log` | 用户指定 `-j 1`；gates.ps1 test stage 默认即串行（`-TestJobs 0 → -j 1`，L491–L509） |
| 04a | `cargo build -p tl-cli` | `04a-build-cli-<S>.out.log` / `.err.log` | runbook §2.1；artifact-freeze.md §1 |
| 04b | 冻结 `target\debug\tensorlab.exe` → `target\artifacts\tensorlab-<sha8>-<mtime>.exe` | `04b-freeze-<S>.log`、`exe-triple-<S>.json`、`exe-ledger-row-fragment-<S>.md` | artifact-freeze.md §1、§7；exe-ledger.md |
| 05 | `node tests/toolbox_compare.mjs --tensorlab "<冻结副本>" --matlab "D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" --timeout 60 --ml-chunk 200` | 控制台 `05-compare-full-<S>.out/.err.log`；产物归档子目录 `05-compare-full\`（见 §8） | **runbook §2.2 逐字命令**（全量，**不加** `--category/--only-fn/--no-matlab`）；参数存在性已于 2026-12-20 在 `tests/toolbox_compare.mjs` 核实：`--timeout` 默认 60（L43）、`--ml-chunk` 默认 200（L598）、`--tensorlab/--matlab`（L49/L55） |
| 06 | `node tests/toolbox_compare.mjs --category lang --tensorlab "<冻结副本>" --matlab "<win64 MATLAB>" --timeout 60 --ml-chunk 200` | `06-compare-lang-<S>.out/.err.log` + `06-compare-lang\` 归档 | 用户明确要求 `--category lang`；`tests/toolbox_cases/lang.json` 存在且内含 `"category": "lang"`（2026-12-20 核实）；`--category` 严格相等匹配（runner L160–L167）。**顺序上必须在 05 产物全部复制归档之后才启动**（runner 三个共享覆盖点，见 §8） |
| 07 | `node apps\tl-desktop\ui\tests\gui_smoke.mjs --browser "<探测到的浏览器>" --expected-version <根 Cargo.toml 的 [workspace.package] version>`（同时设 `TL_EXPECTED_VERSION`） | `07-gui-smoke-<S>.out.log` / `.err.log` | 用户指定 gui_smoke；版本不写死，脚本用正则从根 `Cargo.toml` 解析（云端快照为 `0.7.0`，L21，**现场以实际为准**）；gui_smoke.mjs L62–L71 缺版本即 exit 1，L103 找不到浏览器打印 `GUI SMOKE SKIPPED (treated as failure)` |
| 08 | MATLAB：`MATLAB.exe -sd "F:\tl_tmp\tl_rand_ref\<S>" -batch ml_rand_state_refs`（脚本从本目录复制到该 ASCII 工作目录，并设 `TL_RAND_REF_OUT`） | `08-rand-ref-matlab-<S>.out/.err.log`；`08-rand-ref\rand_states_4x624_<S>.json/.csv`、`rand_states_summary_<S>.txt` | R1 基线 §0/§4 + 缓解计划（见 §9） |
| 09 | `powershell -NoProfile -ExecutionPolicy Bypass -File tools\gates.ps1 -Stage all -Exe "<冻结副本>"`（探测到浏览器时追加 `-Browser "<path>"`） | `09-gates-all-console-<S>.out/.err.log`、`09-P0A-gates-raw-copy-<S>.md`（gates 追加写的 `docs\review\P0A-gates-raw.md` **全文复制**）、可能还有 `09-p0a-gates-temp-<S>.log` | **§9 第 1 项字面动作**；gates.ps1 参数 L49–L65、退出语义见 §7 |

收尾文件：`STEP-SUMMARY-<S>.csv/.json/.md`（每步状态、退出码、起止时间、耗时、日志路径、备注）与 `RETURN-MANIFEST-<S>.txt`（回传目录内全部文件的字节数 + SHA-256 清单）。

---

## 7. 关于第 09 步 `gates.ps1 -Stage all` 与第 05/06 步的关系（口径张力，如实说明）

这是本验收包中最容易误读的一处，**两条轨道都保留，不互相替代**：

1. **§9 字面要求**是在新 HEAD 重跑 `gates.ps1 -Stage all` 并回传 raw。脚本第 09 步照做，并传 `-Exe <冻结副本>` 供 asserts 阶段做台账 SHA 匹配。
2. 但 [`tools/gates.ps1`](../../../tools/gates.ps1) 的 compare stage 默认 `$NoMatlab=$true`（参数默认值 L57），实际跑的是 `node tests/toolbox_compare.mjs --no-matlab`，且**先 `cargo build -p tl-cli`**（gates.ps1 L511–L517）。[frozen-rerun-runbook.md](../../testing/frozen-rerun-runbook.md) §2.1 明确：**冻结复跑禁止用 `gates.ps1 -Stage compare`**，因为重建会覆盖 `target\debug\tensorlab.exe`，使绑定具体 SHA 的冻结对象失效。
3. 因此「**MATLAB 同口径全量对拍**」由第 05/06 步**直接调 runner + 显式 `--tensorlab` 指向 `target\artifacts\` 冻结副本 + 显式 win64 MATLAB** 独立承担；第 09 步 gates all 承担 §9 要求的门禁重跑（其内部 `--no-matlab` compare 与重复 test 属 gates 自身口径，raw 原样保留，不修饰）。
4. 第 09 步会向 `docs\review\P0A-gates-raw.md` **追加**一个新 RunId 分段（UTC 格式 `yyyyMMddTHHmmssZ-<PID>`，gates.ps1 L117），这是 gates 脚本的既有正常行为；脚本在 gates 结束后把该文件**全文**复制进回传包（包含 2026-12-03 历史分段 `20261203T141546Z-12238` 等，属正常，**不要截断、不要只保留新段**）。
5. gates 退出码语义（Write-Summary）：**0 = PASS；1 = FAIL；3 = INCONCLUSIVE**（存在 SKIP 或 0 个 PASS；raw 落盘不健康也强制 INC）。脚本把 3 映射为 INCONCLUSIVE，其他非零为 FAIL。

> 若需要 [`tools/run-gates.ps1`](../../../tools/run-gates.ps1) 里的 MSVC/PATH/TEMP 注入环境，可在一个先运行过该注入的窗口中再调用本收集脚本；但 **`run-gates.ps1` 不透传 `-Exe`**（其参数表 L14–L21 无 `-Exe`），不能用它替代第 09 步带 `-Exe` 的直接调用，否则 asserts 会因缺 `-Exe` 直接 FAIL（gates.ps1 对缺失/不存在的 `-Exe` 判 FAIL，不回落默认 exe）。

---

## 8. 对拍产物归档与「失败时保留什么」

### 8.1 每轮 compare 后立即复制（runner 有三个覆盖写共享点）

`results.json`、`docs/testing/toolbox-report.md`、`target/toolbox-tests/tl/*.m` 每轮被覆盖（[artifact-freeze.md](../../testing/artifact-freeze.md) §3、runbook §2.4）。脚本在第 05、06 步各自结束后**立刻**把以下内容复制到独立子目录（带本包 Stamp，runner 自身文件保留其 runner stamp 原名）：

- `target\toolbox-tests\results.json` → `results-<S>.json`（并记录源文件 mtime/字节；串行纪律要求其 mtime 落在本次运行窗口内，artifact-freeze.md §3）；
- `docs\testing\toolbox-report.md` → `toolbox-report-<S>.md`；
- `target\toolbox-tests\run-status.json` → `run-status-<S>.json`、`FAILED.md` → `FAILED-<S>.md`（若存在）；
- 最新的 `last-run-<runnerStamp>.log`、`run-trace-<runnerStamp>.jsonl`、`run-trace-functions-<runnerStamp>.json`；
- 最新的 `tl-<runnerStamp>\` 脚本目录整目录复制（纯文本，体积小）；
- `COLLECT-MANIFEST-<S>.txt`：记录 `target\toolbox-tests\` 下全部 `tl-*` 目录的 mtime/文件数。

### 8.2 失败/中断时的纪律（runbook §2.5、§6）

- **不要删除** `FAILED.md`、`run-status.json`、`last-run-*.log`、`run-trace-*.jsonl`、gates raw；**不要删了原地重跑**装作没发生。
- 一轮全量只跑一次；无论 runner rc=0/1/3，**先归档、先记录，再谈重跑**。
- 确需重跑：使用**新的 Stamp**，旧轮文件加 `superseded-` 前缀或整体移入 `superseded-<旧Stamp>\`，并在回传说明中写清重跑原因、上一轮 rc 与关键桶数、绑定的 exe SHA。
- 中途中断（断电/关窗）：`last-run-<S>.log` 是唯一时间线，照实回传；半份 `results.json` 不得引用，该轮按 ABORTED 标注。
- `TIMEOUT`（CLI rc=124）只写「未跑完」，不得写成通过，也不直接并入 FAIL；`CRASH` 保留退出码原值（如 `-1073741819` / `0xC0000005`）。

### 8.3 读 runner 结果的口径（脚本不替代人判）

- 八桶定义以 `tests/toolbox_compare.mjs` L781–L843 与 runbook §3.1 为准：**只有 PASS 计通过**；FAIL/WARN/KNOWN/KNOWN-CASE/SKIP/TIMEOUT/CRASH 均不计 PASS。
- 硬约束：八桶之和 = 本轮用例分母，runner 报告自带「相等 ✅ / 不相等 ❌」，引用数字前先确认相等。
- **runner rc=0 不等于通过**：其退出码只看 FAIL/CRASH（runbook §3.2），全员 SKIP/WARN/TIMEOUT 也可能 rc=0；严格通过条件是 `PASS ≥ 1 且 SKIP = 0 且 INC = 0`（分类子集按其自身分母读，`--category lang` 不得与全量分母相加）。
- 全量命令**禁止**用 `--no-matlab` 出「干净结果」替代 MATLAB 同口径轮次（runbook §2.5）；MATLAB 缺失时脚本记 **INCONCLUSIVE** 而非自动降级。

---

## 9. rand 参考值步骤（第 08 步）口径

依据：

- [RAND-PARITY-R1-ML-BASELINE.md](../2026-12-11-l2-rand-twister-parity/RAND-PARITY-R1-ML-BASELINE.md)（**「4 seed × 624 字 = 2496」规格的实际出处**：§0 种子集与 `%.17g`、§4 的 625×1 uint32 布局与逐字相等结论、§1 硬锚 A1、§3 seed 0 特判、§8 uint32 饱和坑）；
- [RAND-GENERATOR-MITIGATION-PLAN.md](../2026-12-11-l2-rand-twister-parity/RAND-GENERATOR-MITIGATION-PLAN.md)（换生成器的风险处置：adversarial 容差、optimization.json 三个旧值更新、kmeans 显式 Start、隐式随机依赖两臂对拍）。

种子固定为 `[0, 1, 42, 20261211]`，每 seed 输出：

- `words`：`rng(s,'twister')` 后 `State(1:624)` 转 double 的 **624 个十进制字**（CSV 长表 `seed,word_index_0_based,word_dec`，索引 0–623 与 R1 公式 `mt[0..623]` 对齐，共 **2496 数据行**）；
- `indexField`：`State(625)`（静止态 R1 实测恒为 624；若非 624 只告警记录不中断）；
- `defaultPathStateEqual`：`rng(s)` 与 `rng(s,'twister')` 的 State/Type 是否相同；
- `first5Words` 与 `first5Rand17g`：前 5 个状态字与新流前 5 个 `rand`（`%.17g` 字符串，避免 JSON 数字往返歧义）；
- seed 0 额外做硬锚自检：`rng(0,'twister'); rand` 必须等于 `0.81472368639317894`；hex 比较统一使用 `num2hex` 的 IEEE 754 大端显示 `3FEA1237688ABA7B`。R1 中的 `7BBA8A683712EA3F` 是 x86/x64 小端内存字节序，脚本会将其按字节反转后再比较；不一致脚本直接报错（说明 MATLAB 版本/算法偏离 R2026a 基线）；
- 每个 seed 还会用 R1 §4 登记的 first5 状态字做硬断言（四行常量已内嵌于 `ml_rand_state_refs.m`），不一致直接 `error`，不产出误导性参考。

JSON `meta` 记录：`version`、`version('-release')`、`rng().Type`、生成器说明（MT19937 32-bit）、State 布局、seed 数、每 seed 字数、`%.17g` 格式、依据文档相对路径、输出目录、告警。**注意：MATLAB 没有独立的「rng 算法版本号」可打印**，rng 算法版本只能由「R2026a + MT19937 + State 625 布局 + 硬锚」共同钉住（脚本注释中已写明）。

脚本与工作目录均为 ASCII（R1 §0 记载原 R1 工作目录 `F:\tl_tmp\lastwarn\rand` 即为此规避坑 89；R1 原始 `ml_rand_state625.m` 等在仓库外 `F:\tl_tmp\...`，本仓库内 Glob 不到任何 `ml_rand*.m`，故本包的 `ml_rand_state_refs.m` 是**依据 R1 文档数值口径新写的等价生成脚本，不是 R1 原脚本**，见 TODO-6）。

---

## 10. 最终回传清单（摘要，完整版用模板）

跑完后回传**整个目录** `acceptance-return\<Stamp>\`，或用 `-Zip` 生成的 `tensorlab-acceptance-return-<HOST>-<Stamp>.zip`，并填写 [RETURN-CHECKLIST.template.md](RETURN-CHECKLIST.template.md)（复制为 `RETURN-CHECKLIST.<Stamp>.md` 放在回传目录内）。必回传：

1. `00-*` 快照 5 件；
2. `01` fmt、`02` layers、`03` test 的 out/err 日志；
3. `04a` build 日志、`04b` freeze 日志、`exe-triple-*.json`、`exe-ledger-row-fragment-*.md`；
4. `05-compare-full*` 控制台日志 + `05-compare-full\` 全部归档；
5. `06-compare-lang*` 控制台日志 + `06-compare-lang\` 全部归档；
6. `07-gui-smoke*` 日志；
7. `08-rand-ref\`（JSON + CSV + TXT + MATLAB 日志）；
8. `09-gates-all-console*` 与 `09-P0A-gates-raw-copy-*.md`（§9 要求的 gates raw 全文）；
9. `STEP-SUMMARY-*.csv/.json/.md` 与 `RETURN-MANIFEST-*.txt`，以及填好的回传清单。

**默认不要回传**：`target\artifacts\*.exe`（约 180 MB/颗）、整个 `target\` 目录、`node_modules\`；若团队明确要求 exe 本体再单独传冻结副本（以 `exe-triple` 中的 SHA 命名为准）。

**回传方式**：上传到本次任务对话 / 父 Agent 指定的接收目录；不要把云端沙箱内部路径（如 `/trae/shared/...`）当成用户 Windows 路径——那是沙箱隔离路径，用户机器上不存在。

---

## 11. TODO 与无依据项

1. **§9「快照」的具体形态**：§9 原文（L196）只明确「以新 HEAD 重跑 `gates.ps1 -Stage all` 并回传」；12-03 报告附录提到的「14:02 基线快照」已缺失、**无法补历史**。本包第 00 步快照清单是依据 runbook §1、artifact-freeze §4 与 gates preflight **推导**的开跑前证据包；若 Leader/用户对「快照/门禁重跑口径」另有指定（例如指定必须包含某命令输出），以补充指令为准。
2. **Rust 1.99.0 非强制版本**：仓库无 `rust-toolchain`、根 `Cargo.toml` 无 `rust-version`；1.99.0 仅为 development.md 记载的实测版本。现场版本与 1.99.0 不一致时如实回传，不要为对齐版本擅自升级/降级工具链。
3. **MSVC/SDK 路径**：[`tools/run-gates.ps1`](../../../tools/run-gates.ps1) 中的 `14.51.36231` / `10.0.26100.0` 是 2026-12 该机器的硬编码；本收集脚本**不硬编码 MSVC 路径**（cargo 通常经 vswhere 自动发现）。仅当链接失败时参考该脚本注入，并回传实际 MSVC/SDK 版本。
4. **「清理 exe 三元组」无删除流程依据**：仓库文档只定义冻结与 `target\artifacts\` 只增不改，未授权删除任何 exe/旧产物；本包不做删除性「清理」。若用户原意包含清理旧 exe/旧轮目录，请明确范围后另做。
5. **台账行片段需人工追加**：脚本只生成 `exe-ledger-row-fragment-<S>.md`，不自动改 `docs/testing/exe-ledger.md`（只追加 + 树状态/产出方需人工核实）。是否追加、由谁追加，按团队台账维护流程（exe-ledger 抬头：维护 platform-eng-lead）。
6. **R1 原始 MATLAB 脚本不在仓库内**：`ml_rand_state625.m`、`ml_rand_matrix.m` 等位于 R1 文档记录的仓库外目录 `F:\tl_tmp\lastwarn\rand\`，本仓库 Glob `**/ml_rand*.m` 无结果。本包 `ml_rand_state_refs.m` 为按 R1 数值口径新写的等价脚本；若用户希望直接复用 R1 原脚本，需从当时的 `F:\tl_tmp\...` 目录取回（R1 §0 留有这些文件的 SHA-256 可验真）。
7. **`--category lang` 的归档编排为推导**：runbook §2 只编排了全量（§2.2）与 shared16 子集 `--only-fn`（§2.3），没有 `--category lang` 专节；本包按用户明确要求加入，并依据 runner 覆盖写纪律把它排在全量归档之后。lang 分类的用例规模/桶数现场读报告，不预设数字。
8. **脚本未在云端实机验证**：云端无 `pwsh/powershell`，`.ps1` 仅做了纯 ASCII 与静态结构自检；首次在 Windows 运行如遇语法/执行策略问题，把报错窗口截图与 `00-env-snapshot` 回传，不要自行改口径绕过。
9. **gates all 与冻结复跑的张力**：见 §7。两条轨道并存是忠于两份依据的结果；若 Leader 裁决只保留其中一条，按裁决调整，本包不替用户二选一。
10. **云端 HEAD 不等于 Windows HEAD**：云端快照分支提交（沙箱）不得填入 Windows 台账/报告；一切版本身份以第 00 步 Windows 现场 git 快照与 `exe-triple-*.json` 为准。

---

## 12. 故障速查（均有文档依据）

- **`cargo`/`rustc` 找不到**：脚本已补 `%USERPROFILE%\.cargo\bin`；仍失败时在装了 Rust 的「x64 Native Tools Command Prompt for VS」或参考 `tools\run-gates.ps1` 的窗口中运行。
- **`link.exe` / Windows SDK 错误**：装 VS C++ 负载与 SDK；记录完整 err 日志，不要杀 cargo 进程。
- **MATLAB 报 EACCES/权限**：确认用的是 `bin\win64\MATLAB.exe` 而非 `bin\matlab.exe`（runbook §1.4）。
- **MATLAB 脚本中文/路径报错（坑 89）**：确认第 08 步工作目录是纯 ASCII（默认 `F:\tl_tmp\tl_rand_ref\<S>`），且 `ml_rand_state_refs.m` 未被另存为带 BOM/非 ASCII 内容。
- **gui_smoke 找不到浏览器**：传 `-Browser`；mjs 把 skip 当失败 exit 1，脚本会把该步改记 INCONCLUSIVE 并保留原始日志。
- **C: 盘满 / `database or disk is full` / mmap 失败**：脚本默认已把 TEMP 指到 `RepoRoot\target\tmp`（run-gates.ps1 同款处置）；仍不足时清理磁盘，不要 `cargo clean`（先备份 `target\toolbox-tests`）。
- **gates asserts 报 SHA 不在台账 / rc=3**：先看 `exe-ledger-row-fragment-*.md` 是否已按流程追加；未追加前 INCONCLUSIVE 是预期结果。

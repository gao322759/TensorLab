# TensorLab 文档索引

> **唯一入口（2026-12-02 重建）**：本页覆盖仓库内全部 **77 份权威文档**（含本索引与 `facts.md`）。
> 项目宪法在仓库根的 [AGENTS.md](../AGENTS.md)；**所有数字类事实的唯一出处是 [facts.md](facts.md)**（由 `tools/docs/gen_facts.py` 生成，勿手改）。
> 研究副产物（32 份）单列在 [§9](#9-研究副产物未纳入版本控制不进产品原路径不变)，**未纳入版本控制、不进产品、原路径不变**。
>
## 检索须知（先读这一条）

本仓库里除权威文档外，还有**大量衍生副本**：`frozen/`（历史版本快照）、`dist/`（打包产物内的 doc 快照）、
`.tmp/`（临时实验目录）、`.agents/`（agent 工作区）、`third_party/`（vendored 上游仓库）。
它们合计 280+ 份 Markdown，**是快照，不是现行文档**。

- 引用任何文档，**一律回到权威路径**：根 `*.md`、`docs/**`、`packaging/`、`repro/`、`tools/`、`toolbox/`。
- **禁止**在副本目录里做「文档一致性断言」或检索（把 2026 年的 v0.1 镜像当成今天的能力，是假证据）。
  该规则由 `tools/docs/check_retrieval_boundary.py` 检查，CI job 为 `docs-retrieval-boundary`（`.github/workflows/docs-retrieval-boundary.yml`）。
  确需在脚本里列出副本目录（例如统计副本总数）时，该行必须带允许标记 `retrieval-boundary: allow` 并写明理由。
- 数字类事实只看 [facts.md](facts.md)；`python3 tools/docs/gen_facts.py --no-derived` 可得到**完全排除副本**的口径
  （此时 `Markdown 总数 == 权威文档数` 即证明副本未混入）。
- **索引硬约定**：**谁新建 `docs/review/*.md`，谁就在同一轮把它登记进本文 §8 索引表**，否则 `--check-index` 必红。
  机器生成日志（如 `docs/review/P0A-gates-raw.md`）例外：**§8 索引行要保留（便于检索），但不计入任何文档计数**
  （`gen_facts.py` 的 `EXCLUDE_FILES` 已排除，facts.md 的口径行会印出该排除项）。

> 分类导航：[1 上手与贡献](#1-上手与贡献) · [2 使用与协议](#2-使用与协议) · [3 架构与内核](#3-架构与内核) · [4 测试与对标](#4-测试与对标) · [5 工具箱](#5-工具箱) · [6-ui-与桌面端](#6-ui-与桌面端) · [7-发布法务与变更](#7-发布法务与变更) · [8-评审过程与工程协作](#8-评审过程与工程协作) · [9 研究副产物](#9-研究副产物未纳入版本控制不进产品原路径不变)

---

## 1. 上手与贡献

| 文档 | 定位 |
|---|---|
| [README.md](../README.md) | 对外门面：特性、安装、快速开始 |
| [AGENTS.md](../AGENTS.md) | 项目宪法：使命边界、L0-L8 分层、检查清单、IPC 契约 |
| [development.md](development.md) | 环境搭建、构建、调试、环境坑 1–7 |
| [contributing.md](contributing.md) | 贡献流程与四项门禁检查清单 |

## 2. 使用与协议

| 文档 | 定位 |
|---|---|
| [cli.md](cli.md) | `tensorlab` CLI 参考（run / REPL / 退出码） |
| [mcp.md](mcp.md) | MCP stdio 服务器参考（握手、5 个工具、协议细节） |
| [host-commands.md](host-commands.md) | 宿主命令注册表（help / vars / clear / figures / version / mex） |
| [language-support.md](language-support.md) | m-script 语法与内置函数支持范围 |
| [ui-desktop.md](ui-desktop.md) | 桌面端 UI 结构、SVG 渲染器与脚本调试器 |

## 3. 架构与内核

| 文档 | 定位 |
|---|---|
| [architecture.md](architecture.md) | 分层架构（L0-L8）、数据流、图窗管线、命令注册表、IPC 契约 |
| [kernel-notes.md](kernel-notes.md) | RunMat 0.6.2 嵌入 API 笔记与已验证的坑 ★ 改内核相关代码前必读 |
| [decisions.md](decisions.md) | 架构决策记录 ADR-001…013（含 2026-12-02 回灌的「影响与现行状态」） |
| [facts.md](facts.md) | **静态事实基线（生成文件）**：文档规模 / manifest 与依赖边 / toolbox 规模 / help 主题 / demos；需实跑项只登记命令 |
| [jit-benchmarks.md](jit-benchmarks.md) | V0.3 JIT 基准与启动时间（含 R2023b 历史基线说明） |
| [gaps.md](gaps.md) | 已知差距：A 实现偏离 / B 功能缺口 / C 测试缺口 / D 工程 / K 内核坑 K1–K43 / E 语义 / F 关闭记录 |

## 4. 测试与对标

| 文档 | 定位 |
|---|---|
| [testing.md](testing.md) | 测试策略与按观察视角的分层组织（数字一律见命令输出） |
| [testing/toolbox-testing-guide.md](testing/toolbox-testing-guide.md) | 工具箱白盒测试方法论（3 正常 + 2 临界 + 2 异常） |
| [testing/toolbox-report.md](testing/toolbox-report.md) | 自写 m 函数逐轮测试报告 |
| [parity-base-matlab.md](parity-base-matlab.md) | **R2026a 对标唯一事实源**：逐函数对照总表 |
| [parity-checklist.md](parity-checklist.md) | 对标**已分类索引**（按语言/数值领域快速定位，不再自称唯一清单） |

## 5. 工具箱

| 文档 | 定位 |
|---|---|
| [toolboxes/README.md](toolboxes/README.md) | 工具箱总览（产品箱与研究箱的分界） |
| [toolboxes/signal.md](toolboxes/signal.md) | 信号处理工具箱清单（`toolbox/signal/`） |
| [toolboxes/image.md](toolboxes/image.md) | 图像处理工具箱清单（`toolbox/image/`） |
| [toolboxes/control.md](toolboxes/control.md) | 控制系统工具箱清单（`toolbox/control/`） |
| [toolboxes/optimization.md](toolboxes/optimization.md) | 优化工具箱清单（`toolbox/optimization/` + `optim_*` 隔离目录） |
| [toolboxes/statistics-ml.md](toolboxes/statistics-ml.md) | 统计与机器学习工具箱清单（`toolbox/stats*`） |
| [toolboxes/numerics.md](toolboxes/numerics.md) | 数值迭代支撑包（btri / gmres / pcg） |

## 6. UI 与桌面端

| 文档 | 定位 |
|---|---|
| [ui/integration-assessment.md](ui/integration-assessment.md) | M4 集成评估：R2026a 范式 UI 接入 tl-desktop |
| [ui/matlab-r2026a-ui-plan.md](ui/matlab-r2026a-ui-plan.md) | R2026a 风格 UI 重建计划（clean-room） |
| [ui/r2026a-reference/check-report.md](ui/r2026a-reference/check-report.md) | M3 Check 报告：原型 vs R2026a 参考 |
| [ui/r2026a-reference/design-tokens.md](ui/r2026a-reference/design-tokens.md) | UI 设计 token（像素复测 v1） |

## 7. 发布、法务与变更

| 文档 | 定位 |
|---|---|
| [../CHANGELOG.md](../CHANGELOG.md) | 变更日志（**已发行的唯一版本口径**之一） |
| [releases/v0.1.md](releases/v0.1.md) | v0.1.0 发布说明与冻结声明（历史，保持原样） |
| [releases/v0.2.md](releases/v0.2.md) | v0.2.0 发布说明与冻结声明（历史，保持原样） |
| [releases/v0.2.1.md](releases/v0.2.1.md) | v0.2.1 发行说明（Windows MSI / 便携 ZIP，历史） |
| [releases/v0.3.0.md](releases/v0.3.0.md) | v0.3.0 发行说明（调试器 + UI 对齐，历史） |
| [roadmap.md](roadmap.md) | 版本路线图（v0.1–v0.3 已发为历史；**当前发行基线 v0.7.0**，见 `:93`/`:95` 版本口径块） |
| [releasing.md](releasing.md) | 发布流程与冻结操作 |
| [attribution.md](attribution.md) | 第三方组件与许可归属 |
| [security.md](security.md) | 安全模型（本地代码执行边界） |
| [../packaging/README.md](../packaging/README.md) | 跨平台打包（Windows / macOS / Linux 产物与脚本） |

## 8. 评审、过程与工程协作

| 文档 | 定位 |
|---|---|
| [review/2026-12-02-现状分析与下一步规划.md](review/2026-12-02-现状分析与下一步规划.md) | 本轮全仓现状分析与下一步规划（含 §2.3 十一个问题、§8 待裁决项） |
| [review/2026-12-02-P0B-改动记录.md](review/2026-12-02-P0B-改动记录.md) | P0-B 单一事实源改造的逐项改动记录（文件 / 旧值 / 新值 / 依据） |
| [review/2026-12-02-P0B-bc-改动记录.md](review/2026-12-02-P0B-bc-改动记录.md) | P0-B 续（b/c 组口径修正）的逐项改动记录：11 个 `.md` 的文件:行 / 旧值 / 新值 / 依据 / 未处理原因 / 待裁决 4 项 |
| [review/2026-12-02-P0B2-标注记录.md](review/2026-12-02-P0B2-标注记录.md) | P0-B2「研究副产物只标注不动手」的 32 条清单、暂缓项与验收自证（零删除 / 零移动 / 双向存在性） |
| [review/P0-A-门禁执行手册.md](review/P0-A-门禁执行手册.md) | P0-A 门禁执行包使用手册（前置依赖 / 5 项判据 / 3 条已知坑 / 回传要求） |
| [review/2026-12-03-K13-标注记录.md](review/2026-12-03-K13-标注记录.md) | K13 文档口径标注（只标未定论）：冲突原句、9 目录规模表、判定表 9/9 无法判定、边界声明 |
| [review/3d-rendering-proposal.md](review/3d-rendering-proposal.md) | 3D 渲染立项评估（决策材料，非实现）：现状「只解析不渲染」定位、工作量估计、待拍板 |
| [review/P0A-gates-raw.md](review/P0A-gates-raw.md) | P0-A 门禁原始输出（`tools/gates.ps1` **自动生成/追加写入**，勿手改、不作事实源；回传用） |
| [review/2026-12-03-现状分析与下一步规划-v2.md](review/2026-12-03-现状分析与下一步规划-v2.md) | **报告 v2.0 收口版**：本轮执行清单（状态三分：已实现未验证/文档已改/未执行）、新发现（未入库三处/死依赖/版本口径/UI stop 未覆盖/K13 未定论/文档-代码漂移）、未验证清单、分歧保留、待裁决、覆盖表 |
| [review/2026-12-03-现状分析与下一步规划-v3.1.md](review/2026-12-03-现状分析与下一步规划-v3.1.md) | **报告 v3.1（当前传阅件，取代 v3.0）**：只回灌 runmat 入库结果与 HEAD 断点——`658dfb7 → 64ac33b` 单一提交、`3623 files / 1,696,209 insertions`、**3623 是文件数 ≠ 46 个 crate**、提交面纯净可复现（`658dfb7..64ac33b` 全 `A`，零 `D/M/R`）、**`git status` 353 未证伪（无 14:02 基线快照）**、本机 git 无身份配置须内联 `-c`；其余九件事实与 v3.0 一致 |
| [review/2026-12-03-现状分析与下一步规划-v3.md](review/2026-12-03-现状分析与下一步规划-v3.md) | **报告 v3.0 收口版（已被 v3.1 取代，保留供溯源）**：九件事实逐条带行号——仅 `fmt` 真绿（`rc=0`）/ 其余 5 阶段 `BLOCKED` 及 7 处缺件硬原因 / `rustfmt` 解析 ≠ 编译 / 版本口径 B 落地与四处硬编码技术债 / 入库状态与"干净克隆里 p1-6 看守不编译" / 分层门「一个根因三处失效 + 一处死代码」(`main.rs:100-101,113,116-124,126-135`) / `13 manifests` 为正确口径 / `tl-mesh` 三方定性（存在三周、305 行、5 例、零引用，待裁决）/ 未验证清单不缩短 / 分歧并列（crate 源） |
| [review/2026-12-03-版本口径冲突.md](review/2026-12-03-版本口径冲突.md) | 四套版本事实并列（只列事实与选项，不选边；对应 v2 §3.3 与待裁决第 2 项）；**顶部已加 2026-12-03 裁决：选 B** |
| [review/2026-12-03-裁决记录.md](review/2026-12-03-裁决记录.md) | **用户三条裁决的落定记录**：①版本口径 = B（v0.7.0 发行基线）②`third_party/runmat` 入库 ③27 份对拍 json 与 `timeout_stop.rs` 不入库原地保留；含影响面、明确保留清单、仍写 0.3.0 待 owner 决定的两处残留 |
| [../tools/agents/README.md](../tools/agents/README.md) | Hermes + DSH + Trae 多 agent 并行架构（工程协作工具） |
| [../repro/README.md](../repro/README.md) | K13 / K14 目录级污染最小复现与上游 issue 草案 |
| [../repro/k13-isolation/README.md](../repro/k13-isolation/README.md) | K13 隔离交付实验（`quadprog` 能否放进独立顶级目录） |
| [README.md](README.md) | 本索引（唯一入口，覆盖全部权威文档） |

## 9. 研究副产物（未纳入版本控制 / 不进产品 / 原路径不变）

> **状态声明**：以下 **32 份**为 SiC-PVT / SiC-KH 研究线与内核批次的过程产物。
> 它们**未被 git 跟踪**（`.gitignore` 显式排除或从未 `git add`）、**不进入产品发布**、**原路径保持不变**。
> **未被 git 跟踪（慎改，改前请自行备份）**：这些文件不在版本控制内，误删/误改无法用 `git checkout` 找回；本轮治理**只标注、不做任何移动/删除/重命名**。
> 引用时请注明「研究副产物，非产品文档」；不要据此推断产品能力。

| 文档 | 定位 |
|---|---|
| [sicpvt/README.md](sicpvt/README.md) | +sicpvt 插件包说明与已知限制 |
| [sicpvt/stage-00-report.md](sicpvt/stage-00-report.md) | 阶段 0：插件脚手架 & TensorLab 注册 |
| [sicpvt/stage-01-report.md](sicpvt/stage-01-report.md) | 阶段 1：热力学 & Hertz–Knudsen 动力学 |
| [sicpvt/stage-02-report.md](sicpvt/stage-02-report.md) | 阶段 2：2D 轴对称稀薄多组分传质 |
| [sicpvt/stage-03-report.md](sicpvt/stage-03-report.md) | 阶段 3：传热 + 热弹性应力 |
| [sicpvt/stage-04-report.md](sicpvt/stage-04-report.md) | 阶段 4：移动界面 + 边界条件 + 禁区校验 |
| [sicpvt/stage-05-report.md](sicpvt/stage-05-report.md) | 阶段 5：DOE / RSM / GP / 贝叶斯优化 / NSGA-II |
| [sicpvt/stage-06-report.md](sicpvt/stage-06-report.md) | 阶段 6：自动后处理指标 + VTK |
| [sicpvt/stage-07-report.md](sicpvt/stage-07-report.md) | 阶段 7：炉标定套件 |
| [sicpvt/stage-08-report.md](sicpvt/stage-08-report.md) | 阶段 8：基准算例 + CI 回归 |
| [sicpvt/stage-09-report.md](sicpvt/stage-09-report.md) | 阶段 9：第三方适配层 |
| [sicpvt/stage-10-report.md](sicpvt/stage-10-report.md) | 阶段 10：可选扩展（3D 非对称坩埚） |
| [sicpvt/stage-10-1-2-report.md](sicpvt/stage-10-1-2-report.md) | 阶段 10.1 / 10.2：连续介质传质 + LP |
| [sicpvt/stage-10-3-doping-report.md](sicpvt/stage-10-3-doping-report.md) | 阶段 10.3：痕量掺杂模块（N 掺杂 + 钒半绝缘） |
| [sicpvt/stage-11-report.md](sicpvt/stage-11-report.md) | 阶段 11：炉体几何模板 + 全局传热升级 |
| [sicpvt/stage-11b-wall-report.md](sicpvt/stage-11b-wall-report.md) | 阶段 11 续：壁面分段辐射网络 + 屏蔽层 |
| [sicpvt/stage-12-report.md](sicpvt/stage-12-report.md) | 阶段 12：发热体电气 + RF 感应 |
| [sicpvt/stage-13-report.md](sicpvt/stage-13-report.md) | 阶段 13：气相模型升级（Bosanquet 过渡区） |
| [sicpvt/stage-14-report.md](sicpvt/stage-14-report.md) | 阶段 14：准瞬态长晶步进（+sict） |
| [sicpvt/stage-15-report.md](sicpvt/stage-15-report.md) | 阶段 15：缺陷与多型预测（+sicdef） |
| [sicpvt/stage-16-report.md](sicpvt/stage-16-report.md) | 阶段 16：3D 非对称工况（偏心 / 线圈遮挡） |
| [sickh/knowhow-package-plan.md](sickh/knowhow-package-plan.md) | PVA 范式 SiC-PVT Know-How 工艺包设计与实施计划 |
| [kernel-v04-report.md](kernel-v04-report.md) | v0.4 内核批次报告（canary 批 + 数值支持包） |
| [kernel-v05-report.md](kernel-v05-report.md) | v0.5-C 内核批次报告（频域电磁 + GSD-300 对标） |
| [../repro/k13-isolation/README.md](../repro/k13-isolation/README.md) | K13 目录级解析污染的隔离复现与验证说明（`repro.sh --repeat N`）；**该路径同时登记于 §8**，此处为其"研究副产物"归属 |
| [testing/parity-triage.md](testing/parity-triage.md) | R2026a parity 分诊与逐批实跑记录（Phase 0–4） |
| [toolboxes/sic-dependency-audit.md](toolboxes/sic-dependency-audit.md) | +sic* 依赖面静态审计（sic-dep-audit-01） |
| [toolboxes/numerics.md](toolboxes/numerics.md) | v0.4 数值支持包与 canary 批的工作记录（在研，非产品文档）；**该路径同时登记于 §5 工具箱**，此处为其"研究副产物"归属 |
| [../RUN_REPORT.md](../RUN_REPORT.md) | v0.7 P0–P2 基础 MATLAB 对齐的逐分类对拍总账（**v0.7 发行基线的批次台账**；2026-12-03 裁决 B） |
| [../plan.md](../plan.md) | 内核增强计划 v0.4–v0.7（**v0.7 发行基线所含各批的计划文件**；2026-12-03 裁决 B） |
| [../SiC-PVT Plan.md](../SiC-PVT Plan.md) | Trae Coder Solo 执行方案（SiC-PVT 求解器侧 playbook） |
| `toolbox/+sicpvt/北方华创 GSD‑300SiC｜8英寸感应PVT 对标基准工况.md` | 8 英寸感应 PVT 对标基准工况（路径含空格与全角字符，按原路径引用） |

---

## 维护约定（2026-12-02 起）

1. **新增文档必须在本页登记**；未登记的文档视为不存在。校验：`python3 tools/docs/gen_facts.py --check-index` 应输出 `missing: []`。
2. **数字不手写**：文档规模、依赖边数、toolbox 规模、help 主题、demos 一律引用 [facts.md](facts.md)；测试 passed / FAIL / GUI 断言等需实跑的数字，只写「待实跑 + 命令」，不填值。
3. **版本口径（2026-12-03 裁决 B 生效）**：**唯一真值 = `Cargo.toml` 的 `[workspace.package] version`**，当前为 **`0.7.0`**（`tauri.conf.json:4`、UI About/静态兜底、`Cargo.lock` 14 个 workspace 成员同步为 0.7.0）；已发行内容以 `CHANGELOG.md` 的 `0.7.0` 节为准。**`plan.md` / `RUN_REPORT.md` 不再标"在研/非发行基线"**——它们是 **v0.7 发行基线的批次计划与实跑总账**。历史版本说明见 `docs/releases/`（`v0.1`/`v0.2`/`v0.3.0`，**历史记录，不代表当前版本**）。裁决依据与影响面见 [review/2026-12-03-裁决记录.md](review/2026-12-03-裁决记录.md)。
4. **研究副产物**：保持在 §9，不移动、不删除、不并入产品文档索引。

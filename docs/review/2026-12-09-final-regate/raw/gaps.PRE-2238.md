# 已知差距与限制

> v0.1 的诚实清单。每条标注：影响、原因、计划。功能对标状态见 [parity-checklist.md](parity-checklist.md)。
> 已交付报告的后续更正统一登记在 [`docs/ERRATA.md`](ERRATA.md)（E-001 树指纹失效 / E-002 demo `:56`–`:57` 刹车句 / E-003 R2026a `stft` name-value 知识）。本文件只记待办缺口，不回写已交付报告。

## A. 与计划文档不一致的实现选择

计划文档写的是"Monaco 编辑器 + Plotly 绘图"，实际采用自研实现。**功能可用，但字面偏离**。

| # | 项 | 实际实现 | 偏离原因 | 计划 |
|---|---|---|---|---|
| A1 | 编辑器 | 自研 overlay 高亮（textarea + `pre`） | Monaco 约 5MB 且通常需 CDN/npm，与"离线、无 CDN、包体可控"冲突 | 可复议，见 [decisions.md](decisions.md) ADR-005 |
| A2 | 绘图 | 自研 FigureScene→SVG 渲染器 | Plotly.js 全量约 3.5MB | 可复议，见 ADR-004 |

**A1 带来的具体缺失**：无自动补全、无括号匹配、无多光标、无内联错误波浪线、无查找替换、无 minimap。
**A2 带来的具体缺失**：无缩放/平移/hover tooltip/图例点击开关；大数据（>10k 点）无 WebGL 加速；
3D 图（`surf`/`mesh`/`plot3`/`contour`）未实现渲染。

## B. 功能缺口

| # | 缺口 | 影响 | 计划 |
|---|---|---|---|
| B1 | 5 个工具箱未完整 | `toolbox/` 共 103 个纯 m 函数（Signal 19 / Image 28 / Stats 17 / Control 29 / Optimization 10）；各领域可用函数（内核 + 工具箱）已达 20–30 个，Optimization 共 20 个（`quadprog` 仍受 K13 阻塞） | v0.2 已交付；剩余项见各工具箱文档 |
| B2 | MEX 透明调用按**路线 A（编译期通用包装）**落地；运行期热插拔仍缺 | **口径已改判（2026-12-06，见 `docs/decisions.md` ADR-014）**：原表述「MEX 仅能加载/探测」与「宿主函数不能注册」**均作废**（前者低估能力、后者被实测证伪，理由见 ADR-014「被否备选」）。现行结论：① `tl-mex` 的 `MexLibrary::load` + `mexFunction` 入口探测**可用**（真实二进制实测 `entry mexFunction found at 0x…`，对照 `kernel32.dll` 为 `NOT found`）；② 透明 m 调用走**编译期包装**——把 `mexFunction` 适配成 Rust 函数并用 `inventory::submit!` 注册为内置函数静态编入二进制（探针实测注册后可被 m 按名调用并返回 42）；③ **仍缺** native 运行期插入 API（hot-plug）与 `mxArray` ABI（二进制级兼容）。适用范围/不适用范围/前提条件与被否备选见 ADR-014。 | v0.3：路线 A 包装层（实现任务，不在文档口径内） |
| B4 | `.mat` 读写**部分**可用 | 实测 `save`/`load` 与 MATLAB R2023b **v7 双向兼容**（TensorLab 存的文件 MATLAB 可读，MATLAB 默认存的 v7 文件 TensorLab 可读）；`-v7.3`（HDF5）报错 `MATLAB v7.3 MAT-files are HDF5-backed and are not supported yet` | v7.3 按需支持 |
| B5 | 文件 IO **部分**可用 | 实测可用：`fopen`/`fprintf`/`fread`/`fwrite`/`fclose`/`textscan`；缺失：`fscanf`（`Undefined function`）等 | 按需补齐 |
| B6 | 3D/图像类绘图未渲染；2D 已补齐 `errorbar` 与直方图 bin 语义 | 内核能导出全部 scene kind。桌面 SVG 渲染器**已渲染（7 类）**：`line`/`stairs`/`scatter`/`bar`/`stem`/`area`/`error_bar`；直方图无独立 kind，按 `bar` + `histogram_bin_edges` 的 bin 边界定位/定宽、x 刻度取 bin 边界。**降级（11 类，子图内显式输出 `not rendered: <kind>`）**：`surface`/`mesh`/`line3`/`scatter3`/`contour`/`contour_fill`/`patch`/`pie`/`quiver`/`reference_line`/`unsupported`。**仍不保真**：`bar` 的 `orientation`(barh)/`group_index`/`group_count`/`stack_offsets`/`labels`；直方图柱宽 = bin 宽 × `bar_width`（内核默认 0.95）→ 与 MATLAB 柱边相接存在 5% 视觉间隙。逐项证据见下方「B6 附」 | v0.3 候选（3D） |
| B8 | 变量预览上限 | ≤4096 元素的 CPU 变量预览已提升到 **128** 个数值；>4096 元素仍用快照预览（16 个）；非数值类型显示 `—` | 按需继续提升（变量编辑器） |
| B9 | `help` 只有 **9** 个主题 | `fft`/`plot`/`eig`/`inv`/`det`/`magic`/`linspace`/`fprintf`/`strcat`；非 MATLAB 全文档 | 随内置函数增长同步维护 |
| B10 | 表达式语句的匿名结果值不单独暴露 | `RunReport.resultText` 恒为 `None`（`outcome_to_report` 固定写入 `None`；控制台文本里含 `ans = ...`） | 按需 |
| B11 | 调试器为宿主层语句级实现 | 断点/单步基于**源码插桩 + 阻塞式内置函数**（内核无调试 API）：粒度到语句行（`else`/`case`/`end` 等结构行不暂停）；暂停期间变量面板不刷新；无 `dbstop in <fn>`、条件断点、`dbstack`；调试路径仅在**当前文件**生效（进入其它 .m 函数不暂停）。见 [ui-desktop.md](ui-desktop.md) §四 | 待内核提供调试钩子 |
| B12 | `addpref`/`ispref`/`rmpref` 偏好**不跨进程持久化** | 实测（2026-12-08，证据 `docs/review/2026-12-08-rerun-10fail-triage/`）：① 同一进程内 `addpref` 后 `ispref` 两侧均为真；② 进程退出后新起进程查 `ispref`，TensorLab=**0**、MATLAB R2026a=**1**（`raw/P6_PEEK.ML.out.bin` 15 B / `raw/P6_PEEK.TL.out.bin` 14 B）；③ 同一 group 重复 `addpref`：TensorLab exit 0，MATLAB exit 1 且报 `MATLAB:addpref:PreferenceAlreadyExists`（`raw/P5B_ADD2.ML.out.bin`/`.err.bin`）。含义：MATLAB 的偏好是**落盘状态**、跨会话可见；TensorLab 仅进程内。任何依赖「上次运行留下的偏好」的脚本在 TensorLab 上会得到与 MATLAB 不同的结果；也让「同一 group 名」的用例在 MATLAB 侧不可重复运行（副作用留在用户偏好目录）。 | 待定：落盘位置/文件格式/`rmpref` 清理语义需先定，属行为面设计，非本轮修复项 |（措辞更正见 B12-CORR）
| **B12-CORR** | **B12 措辞更正（最小指针改判，不改原句）** | 三条须一起读：① 原措辞把 `addpref`/`ispref`/`rmpref` 三者并列，易被读成**三者都已实现**；② 实测 **`rmpref` 未实现** —— `rmpref('tlverify')` 返回 `Error (line 1): Undefined function: rmpref`，**exit 1**；③ `addpref`/`ispref` **已实现**，但**只在本进程内生效、不跨进程**（MATLAB 有 `prefdir` 落盘、TL 没有）。两进程真值见 §G（`docs/review/2026-12-09-gap-addpref-persist/`），与 `docs/review/2026-12-08-rerun-10fail-triage/`（P5B/P6 探针）互为独立旁证。 | 本条**只更正措辞，不改 B12 原句任何一字**；是否归 KNOWN-CASE、是否实现 `rmpref`、落盘位置/文件格式由用户裁，本单不预判、不修 |

### B6 附：可视化 kind 覆盖表（2026-12-06 实测收口）

`kind` 全集取内核 FigureScene 的 serde 定义 `third_party/runmat/runmat-plot/src/event.rs:233-585`
（`ScenePlot`，`#[serde(tag="kind", rename_all="snake_case")]`）。**覆盖表算术可核对：**

| 维度 | 数量 | 清单 |
|---|---|---|
| `ScenePlot` 变体总数 | **18** | — |
| 渲染器真实渲染（2D） | **7** | `line` `stairs` `scatter` `bar` `stem` `area` `error_bar` |
| 显式降级（占位文本，不静默丢弃） | **11** | `surface` `mesh` `line3` `scatter3` `contour` `contour_fill` `patch` `pie` `quiver` `reference_line` `unsupported` |
| 合计校验 | 7 + 11 = **18** ✓ | 与变体总数一致 |

注：直方图**不是**独立 kind（内核 `histogram()` 走 `BarChart` + `set_histogram_bin_edges`，
`runmat-runtime/src/builtins/plotting/ops/histogram.rs:436-440`，导出为 `Bar` 变体并携带
`histogram_bin_edges`，`event.rs:2002-2005`），因此「渲染 7 类」里已含直方图语义，
不存在「histogram kind 未覆盖」的第 19 项。

| # | 项 | 当前真实状态 | 证据 | 结论 |
|---|---|---|---|---|
| B6-1 | `errorbar` | 真实绘制误差棒：每点 1 条竖线 + 上下 2 条 cap；按 `err_low`/`err_high`（负/正向幅度）算端点；`orientation` 支持 Vertical/Horizontal/Both；`marker_style` 非空才画点；cap 半宽由 `cap_width` 像素换算 | `apps/tl-desktop/ui/index.html` 的 `error_bar` 分支；`gui_smoke.mjs` 断言 12 条线段 / 4 竖线 / 8 caps / 端点与 cap 重合 / 不对称方向生效 | **已实现**（结构级） |
| B6-2 | `histogram`（bar+edges） | 按 bin 边界定位：柱中心 = 相邻边界均值、宽 = bin 宽 × `bar_width`；x 刻度取 bin 边界（≤9 bin）；y 域强制含 0（柱高正比于计数） | `gui_smoke.mjs` 断言 x 刻度 = `["0","1","3","4","5"]`、柱宽比 `[1,2,1,1]`、柱高比 `[1,5,1,1]`；真机快照 `fixtures/figure_scene_mcp_real.json` 回放同断言 | **已实现**（结构级） |
| B6-3 | 3D（`surface`/`mesh`/`line3`/`scatter3`/`contour`/`contour_fill`）与其余 11 类 | 不渲染，子图内输出 `not rendered: <kind>` + `3D / unsupported kind — see docs/gaps.md B6`，并保留子图标题 | `gui_smoke.mjs` 断言 surface 子图文本含 `not rendered` 与 `surface`；真机 `surf` 导出回放同断言 | **降级**（明确标注；原因：SVG 渲染器无 3D 投影/光照，原生 GPU 渲染器未接入桌面 UI） |

**仍然存在的诚实限制**：像素级正确性未验证（C2 不变）；`bar` 的 `barh`/分组/堆叠/`labels` 不保真；
直方图柱宽随内核 `bar_width`（默认 0.95）而非 MATLAB 的柱边相接；`error_bar` 的 cap 长度为像素近似换算。

### B12 附：`zp2ss` 典型形基底差异（编号 `K-ZP2SS-BASIS`，2026-12-07 裁定）

| 项 | 内容 |
|---|---|
| 现象 | `zp2ss` 4 条用例（`zp2ss-normal-1/2/3`、`zp2ss-boundary-5`）在真 MATLAB 对拍中判 **FAIL**：A/B/C 元素值不同（如 n=2 时 TL 给 `A=[-5,-6;1,0]`、MATLAB 给 `A=[-5,2.4494897;-2.4494897,0]`） |
| 性质 | **状态空间实现的相似变换不唯一，不是算错**。TL 走 `zp2tf → tf2ss` 得可控标准形（companion）；MATLAB 用 sqrt 缩放典型形（n=2：`A=[[-a1,-g],[g,0]]`，`g=sqrt(a2)`；n=3：1×1 块 + 2×2 块，`g=sqrt(30)=5.4772`） |
| 等价性证据（已实测） | `zp2ss → ss2tf` 往返：`num=[0 0 2], den=[1 3 2]` 与 `num=[1 3 2], den=[1 7 12]`，与输入传递函数逐系数一致 ⇒ 转换语义正确，差异只在基底 |
| 本轮处置 | **runner 未改动，4 条仍计 FAIL**。理由（Leader 2026-12-07 裁定）：KNOWN 桶的唯一入口是 `!tl.ok && kernelLimit(tl.error)`（`tests/toolbox_compare.mjs:547-600`），`zp2ss` 正常返回不能进 KNOWN；为它新开一条"按用例 id 的降级登记表"会把"严禁把 FAIL 降级成 WARN/KNOWN"的硬线打穿——**KNOWN 桶天生带"已被消化"的暗示**，读者容易误以为无需处理，留在 FAIL 里才看得见它仍待办 |
| 下一批计划（A 路线） | 用 MATLAB R2026a **先采样** n=2..6 的 `A` 矩阵，反推 sqrt 缩放的**分块规则**；**规则明确才动手实现**，n≥4 规则不明确则退回"用例改为传递函数等价性比较"（B 路线）并在此继续登记为已知差异，**不逐阶猜** |
| 与 K 表的关系 | 不占用 K 表编号：K 表登记的是"内核能力缺失导致工具箱受限"，本条是**工具箱实现选择与 MATLAB 的基底差异**，不是内核缺陷 |
| 证据 | `docs/review/2026-12-07-l7-fix-26fail-toolbox-lead.md` §6（4 条逐条 TL 值 vs MATLAB 值 + 往返实测） |

## C. 测试覆盖缺口

| # | 缺口 | 影响 | 计划 |
|---|---|---|---|
| C2 | 图窗渲染无像素级验证 | GUI 断言到**结构级**（轴数量、折线点数、刻度标签、viewBox），不能确认"画对了"（颜色/像素位置） | v0.3 |
| C4 | 仅 Windows 验证 | macOS/Linux 行为未知（大栈线程、路径分隔、HDF5 构建方式） | v0.3 |
| C5 | 大量内核能力"未验证" | [parity-checklist.md](parity-checklist.md) 中仍有 **38 处 🟡**（内核声明支持但未端到端验证） | v0.3 优先清 |
| C6 | **`matlab:false` 函数的对拍盲区（度量可见性项，非缺陷）** | 用例 json 里 `matlab:false` 的函数**没有数值对拍**，判定只能在 TL 单侧做（"TL 报错=符合预期"→PASS / "TL 接受越界输入"→WARN），**不能证明算法正确**。与 `particleswarm`/`patternsearch` 的 `matlab:false` 同类。signal 分类现有 **21 条**：`istft`/`stft`/`pspectrum` 各 7 条（normal 3 + boundary 2 → SKIP 15；abnormal 6 → 直判 2 PASS / 4 WARN）。这些 PASS/WARN **不得**与"真数值对齐"混计。报告必须显式列出这批 id 与判定方式（范例见 [review/2026-12-07-kaiserord-bands-toolbox-lead.md](review/2026-12-07-kaiserord-bands-toolbox-lead.md) §7.5）。runner 侧：`mlCases` 只含 `matlab:true` 且未被 `GRAPHICS_RE` 剔除的用例，控制台 `> MATLAB R2026a (N cases)` 的 N 是**子集数不是分母**（见 [testing/artifact-freeze.md](testing/artifact-freeze.md) §3） | 待工具链侧评估能否为这些函数补 MATLAB 对照；在此之前按盲区标注，不计入"对齐" |
| C7 | **`optimget-abnormal-7` 是「被误标成 abnormal 的合法输入」** | `tests/toolbox_cases/optimization.json` 里 `optimget-abnormal-7` 的代码是 `v=optimget([],'MaxIter',7);`。R2026a 实测**正常返回 `7`**（`docs/review/2026-12-07-optimget-evidence/ml_og_empty.log`，E1），即空 options 是**合法输入**、不是异常输入。runner 的 abnormal 分支先于数值比较，两侧都 ok 时归 **WARN**（说明写"接受了越界输入"），所以这条会长期 WARN——它反映的是**用例分类问题**，不是缺陷。**建议**移入 `boundary`（或 `normal`），但**改测试用例需 Leader 报用户批准**，本层不自行改。2026-12-07 实证 |
| C8 | **abnormal 桶把「MATLAB 报错 + TL 静默」最高判 WARN、永不 FAIL（分桶口径待升级）** | **机制（源码级）**：`tests/toolbox_compare.mjs:608-618` 的 abnormal 分支是 `if (tl.ok) verdict="WARN"`（detail 写"TensorLab 接受了越界输入（未报错）"），**该分支根本不看 MATLAB 侧**（只有"TL 报错而 MATLAB 接受"才追加一句）⇒ **两侧行为相反**这种最严重形态在 abnormal 桶**只能落 WARN**，而 WARN 既不计红又与"已知/待办"混桶。**实证**：`convn-abnormal-6`（TL rc=0 静默 / MATLAB `MATLAB:convnc:UnsupportedDataType` / 判 **WARN**；`docs/review/logs-2026-12-06-baseline/toolbox-report.2026-12-07-baseline.md:4683`）。**处置（2026-12-07 Leader 裁决）**：**本轮不动 runner**；先在口径文档写实话（已落 `docs/testing/toolbox-testing-guide.md` §1 铁律 1/2：**WARN 不代表通过、SKIP 不代表通过**），**改尺子留给下一批**，且**必须与「16 条非 arity 缺口」中 15 条 V2.0 函数用例（signal 4 / images 3 / stats 4 / control 4）一并处置**——否则现在升级，红的全是 V2.0 函数，会把本轮冻结口径污染成一片红。**登记不排期**。关联 C6（`matlab:false` 盲区）、C7（用例分类错致长期 WARN）。2026-12-07 由 `convn-abnormal-6` 现状核查发现 |

## D. 工程与环境

| # | 项 | 说明 |
|---|---|---|
| D1 | 仓库已初始化 git，但终端无 `git` 可执行文件 | `.git` 隐藏目录存在（仓库已初始化）；开发终端 PATH 中没有 `git`，无法执行 `git status/log/tag`，因此冻结仍以文件标记落地、无法核对 tag | 将 git 加入 PATH 后补 tag |
| D2 | 开发机杀软会锁死新编译 exe | 见 [decisions.md](decisions.md) ADR-009；实测运行中的 `tl-mcp-server.exe` 也会被短暂占用（`The process cannot access the file...`） | 复制副本运行 / 等待后重试 |
| D3 | 冷构建耗时 | debug 全量分钟级；单独重编 `tl-desktop` 约 7 分钟；release + LTO 约 60 分钟；全量测试约 40 分钟（见 [jit-benchmarks.md](jit-benchmarks.md) 与 [testing.md](testing.md)） | v0.3 测试提速 |
| D4 | 需要 VS 自带 CMake | 系统 CMake 不识别 VS 2026 生成器，见 [development.md](development.md) 坑 2 | — |
| D5 | release 二进制约 148–156 MB | 实测：`tensorlab-desktop.exe` 156,038,656 B、`tensorlab.exe` 148,066,816 B、`tl-mcp-server.exe` 148,102,656 B（约 141–149 MiB），与"包体 < 30MB"目标差距大 | strip/LTO/裁剪内核特性 |
| D6 | 无 CI | 无 `.github/workflows`，无自动构建/测试流水线 | v0.3 |
| D7 | 反复运行 `tensorlab.exe` 会偶发残留占用 | 表现为 `failed to remove file ... (os error 5)` 或 `The process cannot access the file because it is being used by another process`；`taskkill /F` 偶发 `Access is denied`；见 [development.md](development.md) 坑 4 变体 | 复制副本运行 / 重试 |
| D8 | `cargo xtask` 依赖 `.cargo/config.toml` 别名 | 已补上（`xtask = "run --package xtask --"`）；缺失时报 `no such command: xtask`，见 [development.md](development.md) 坑 7 | — |

## K 表：内核能力缺口（限制工具箱实现）

> 原节标题误写为 `## D2`，与 D 表（工程与环境）的 D2 行重名，已改为无编号标题，避免交叉引用歧义。

由 RunMat 0.6.2 缺失导致的实现受限项（详见 [kernel-notes.md](kernel-notes.md) 坑 14/17/19/20/22）：

| 编号 | 缺失/受限 | 影响 |
|------|-----------|------|
| K1 | ~~文件函数不支持 `nargin`/`varargin`/`varargout`~~ **2026-12-07 实测更正：文件函数内三者均可用**（`nargin`=2、`varargin` 长度=3、`nargout`=0 均实跑正确）。历史表述已过期，保留原句仅作追溯 | 工具箱可用 `nargin` 守卫，但**不要依赖它做必填校验**（见 K44：用 `arguments` 块声明必填更贴近 MATLAB）；`arguments` 块仍是声明可选参数的首选写法 |
| K2 | 标量 `x(:)`／切片赋值报错。**读/写切片面已修**（vendor patch：`runmat-vm/.../dispatch/indexing.rs`，标量按 1x1 喂切片选择器）。**残留**：标量的「非切片」读形态 `x(1,1)` / `x(end)` / `x(2)` / `b(1)` / `z(1)` 仍报错（走 `Instr::Index`→`generic_index` 的另一条分支）；`s(:)`（CharArray）仍报错 | 438 例探针集实测：262 条 SERIALIZE **全部消除**（248→OK、14→错误前移），可对拍用例 104→360；完整证据与残留清单见 [review/2026-12-07-K2-scalar-colon.md](review/2026-12-07-K2-scalar-colon.md)，内核笔记见 kernel-notes 坑 33；canary `k2_scalar_colon` 终轮 **8 pass / 0 fail / 1 ignored**（`#[ignore]` 冻结残留读形态） |
| K3 | `reshape` 在个别函数体内触发栈溢出 | 需规避并单独实跑验证 |
| K4 | `min`/`max` 偶发编译期误判（`reduction dimensions use one-based indexing`） | 索引/边界钳制一律用标量 `if` |
| K6 | 无 `expm` | state-space `c2d` 不可行（tf 路径可后续实现） |
| K7 | 无 `padarray`/`im2col`/`colfilt`/`nlfilter`/`im2col` | 形态学/滤波用显式循环实现（性能较低） |
| K8 | `classdef` 依赖路径源身份 | 0.6.2 解析器支持 classdef，且会按源路径发现**同目录** class 文件（`Vec2` 实测通过）。v0.3-dev 已新增 `Engine::run_path`（读盘）与 `Engine::run_at`（执行缓冲区文本 + 用磁盘路径做 companion 发现）；`run_file`/demo/MCP `run` 走 Path，桌面编辑器在文件已保存时经 `run_at` 支持 classdef。未保存缓冲区、CLI REPL、MCP `eval` 无路径，仍为 Text。`zpk`/`pid` 等模型对象尚待实现 |
| K9 | `exist()` 对算子式内置函数返回 0 | 覆盖统计不能只看 `exist`（如 `abs` 实际可用） |
| K10 | `filtfilt` 要求信号长度 > `3*(nfilt-1)` | 短信号需回退 `filter` |
| K11 | 无 `chi2inv`/`gammainc`/`erfc`/`betainc`/`poly` | 已用 `chi2cdf`+二分补齐 `chi2inv`；其余按需自实现 |
| K12 | 无**运行期**宿主函数注册 API（**链接期**注册可用；MEX 透明调用按 [ADR-014](decisions.md) 走编译期包装） | **部分成立（2026-12-03，未实测，待工具链复核）**：成立的是「没有**运行期**注册 API」——`Value::ExternalFunctionHandle` 只是类方法句柄名。三张表各自点名：`runmat_builtins::BuiltinFunction`（inventory 收集，**链接期**只读）、`runmat_runtime::RuntimeBuiltinBinding`（native 走 inventory 提交，仅 wasm32 有 thread-local `submit`）、`wasm_registry`（整体 `cfg(wasm32)`，native 为空实现）——三者都没有 `register_builtin`/`insert` 类运行期插入入口。**不成立**的是「宿主函数完全不可注册」这一绝对说法：`BuiltinFunction::new` 字段全 pub + `inventory::submit!` 构成**链接期**扩展开口（`crates/tl-kernel/src/debug.rs:228` 已在生产代码注册 `__tl_debug__`）；该开口能否真被 m 按名调到**尚未实测**，探针见 `crates/tl-kernel/tests/mex_probe.rs`（`cargo test -p tl-kernel --test mex_probe`，输出 `K12-VERDICT: callable` 或 `undefined` 即定论）。`tl-mex` 因此仍实现为**动态库加载/入口探测桥**（`mex load <path>`）。另：`mxArray` 二进制布局未公开，照抄违反 clean-room 红线。**2026-12-06 实跑定论（工具链可用，已坐实）**：运行 `target/debug/deps/mex_probe-*.exe --nocapture` 输出 `K12-VERDICT: callable  (tl_mexprobe() == 42 ⇒ K12「不能注册」为假)`，`1 passed; 1 ignored` ⇒ 「链接期 `inventory::submit!` 注册的宿主函数可被 m 按名调用」**成立**，原「不能注册宿主函数」为假；真正成立的是「无运行期插入 API」+「`mxArray` ABI 零实现」。另用 `rustc --crate-type cdylib` 造 9KB 测试库经真实二进制 `mex load` 实测：`entry mexFunction found at 0x...`（kernel32.dll 则 `NOT found`）⇒ 加载+入口探测本机可用。可立即走的路线：把 MEX 包成 Rust crate 内 inventory 内置函数静态编入主二进制（链路已验证）。权威记录见 `docs/review/2026-12-06-kernel-3verdicts.md` §二。**路线已定稿**：即 [ADR-014](decisions.md)「路线 A 编译期通用包装」；适用范围/不适用范围/前提条件、以及被否备选（①「仅能加载/探测」②「宿主函数不能注册」③ 只等上游运行期 API 作唯一路线 ④ 先自研 mxArray ABI 作近期路线）与其否决理由见该 ADR。 |
| K13 | **目录级函数解析污染**（`quadprog` 阻塞） | **复现条件（2026-11-14 收窄）**：同一目录下**语义函数定义数 ≥ 3** 时目录级解析表错位（2 个正常；3/4 个均错）。与文件名（`zzz.m`/`aaa.m` 同错）、文件个数（3 个单函数文件同错）、`arguments` 块、局部函数是否被调用**均无关**。最小复现 `repro/k13-quadprog-pollution/`（`fminsearch.m` + `quadprog.m`，一个目录 + 两个 `.m`）；症状取决于错绑目标：2 参数兄弟 → `Not enough input arguments`，1 参数兄弟 → **静默错值**（实测应为 f=5，无报错却返回 0 或 3，取决于错绑到哪个兄弟）。计数**按目录**：跨目录不累加。**隔离交付可行**（实测）：`toolbox/optimization/`（2 定义）与独立顶级目录 `toolbox/optim_quadprog/`（公开 + 局部 = 2 定义）并存时 fminsearch 解 (1,2)、quadprog 正常；`Engine::mount_toolbox` 递归枚举 `toolbox/*`，新目录零代码改动即可挂载。坏布局对照：把 `quadprog.m` 塞回 `optimization/`（4 定义）则 fminsearch 立即失败。**建议路径：独立包目录 `toolbox/optim_quadprog/`**（同 `optim_extra`/`optim_lsqlin` 惯例），禁止进 `toolbox/optimization/`。canary `crates/tl-kernel/tests/k13_isolation_canary.rs`（阈值/收窄/静默错值/跨目录隔离/整棵 toolbox 挂载/坏布局 6 个测试），`bash repro/k13-isolation/repro.sh --repeat 3` 可重复验证【上游 issue 草稿见 `repro/README.md`，待提交】。**2026-12-03 标注（未定论，不改上述阈值）**：本条「定义数 ≥3 即错位」与在用现状存在**未解释冲突**——`toolbox/` 下 9 个目录定义数均 ≥3 且由 `Engine::mount_toolbox` 无条件挂载在用：`ml-elfun` 26、`ml-specfun` 26、`ml-elmat` 18、`stats` 9、`optim_batch` 5、`control` 30 文件/33 定义、`image` 28/33、`signal` 19/25、`sickh_tools` 4/3。本条『定义数 ≥3 即错位』与这 5 个目录的在用现状冲突——`ml-elfun` 26 / `ml-specfun` 26 / `ml-elmat` 18 / `stats` 9 / `optim_batch` 5 个定义，且前三个有历史对拍全过台账（182/182/121 PASS），却一直由 `mount_toolbox` 挂载在用、未见静默错值报告；原因尚未查明。静态判定表 9/9 为「无法判定」（本机无 cargo，未实跑）；已补 3 条整目录挂载数值 canary（control/image/signal）但**未执行**。证据：`artifacts/2026-12-02/chat-1/outputs/k13-canary-brief.md`（§2 判定表 + **§5 静态收窄**）与 `docs/review/2026-12-03-K13-标注记录.md`。§5 另记：上述对拍台账出自三份 `target/report-*.md`，**未随附本容器**、无法二次核验；`:433` 记删 10 个 K13 实验桩后 elmat 复跑仍 0 FAIL；`stats` / `optim_batch` **无任何静态证据**；`k13_isolation_canary.rs` 6 个测试**全部走 inline `SourceInput::Text`**，其中仅 `:327` 涉及整棵 toolbox 挂载且不取 control/image/signal 真值。倾向「规则描述不完整」，但**无静态证据可判，仍需工具链**（不写「已澄清/已排除」）。**2026-12-06 工具链实跑收窄（4 个 canary 全跑完）**：`k13_isolation_canary` **6/6 pass**（含 3 定义错绑、1 参数兄弟静默错值、跨目录隔离、独立包目录、坏布局）⇒ **合成 repro 的 K13 仍复现，缺陷未消失**；但 `k13_toolbox_image_canary`（28 文件/33 定义）**3/3 pass**、`k13_toolbox_signal_canary`（19/25）**2/2 pass** ⇒ 整目录挂载取真值全部正确，**「定义数 ≥3 即错位」的绝对表述不成立**，阈值应改述为「**特定目录布局下解析表错绑**（同文件公开+局部函数、调用参数个数等组合），与单目录定义数无严格等价关系」。`k13_toolbox_control_canary` 2 pass / 1 fail，失败项错误为 `Undefined property 'Numerator' for class ss`（`c2d(ss)` 输入），**与 K13 无关**，属 L7 toolbox `c2d` 缺陷（`c2d(tf)` 数值正确：num=0.09516、den=[1 -0.90484]），已转 toolbox-lead。权威记录见 `docs/review/2026-12-06-kernel-3verdicts.md` §三·A。**2026-12-07 新实证（门禁侧）**：`toolbox/optim_batch/`（5 定义）下四个求解器 ga / simulannealbnd / particleswarm / patternsearch **单独调用与「按 demo 顺序连续调用」均错绑**，报错文本在 `Not enough input arguments` / `minus ... (dimension 1: 2 vs 3)` / `Matrix must be square for matrix power: 2x1` 之间漂移（同一脚本连跑 14 次全失败，变的是错绑目标）；决定性隔离：把 `ga.m` 原样复制到脚本同目录即返回正确解 `(3.6e-6, -9.2e-5)`。**批准 L7 侧按 `optim_quadprog` 惯例拆独立包目录缓解，但缓解 ≠ 修复：K13 状态只能是「已缓解（L7 侧规避），内核缺陷仍在」，canary `k13_isolation_canary` 保留；若拆分后再出现其它目录多函数错绑新案例，即证明缓解只盖住了这一个面。** 证据 `docs/review/2026-12-07-K13-batch-optim-fail-定位.md`。**2026-12-08 机制定位（S1 独立复现 + S2 只读源码；被测物冻结副本 `C6BAF980…`）**：错绑点是**裸 `FunctionId` 跨单元解析**——句柄值只存 `{name, function: usize}`（`third_party\runmat\runmat-value\src\value.rs:49-52`），创建时嵌入**当前编译单元**的 `FunctionId`（`runmat-vm\src\bytecode\instr.rs:202`），调用身份 `CallableIdentity::BoundFunction(FunctionId)` 无 unit/source 限定（`runmat-types\src\identity\callable.rs:5-17`），执行期拿 `function.0` 直接问「**正在运行的**那个单元」的 invoker（`runmat-runtime\src\call\descriptor.rs:460-471` / `530-541`；invoker 由 `runmat-vm\src\interpreter\runner.rs:639-651` 以 `bytecode.function_registry()` 安装）。故句柄在 A 单元（入口脚本 + 该目录被合成进来的伴随函数）创建、在 B 单元（`simulannealbnd.m` 自己的单元）帧内调用时，`n` 被拿去索引 **B 的函数表**；`CallableFallbackPolicy::None` ⇒ **无名字兜底、静默调用错误函数**（比报错严重一个数量级：无异常可抓，只能看症状漂移）。**判别量不是「单目录定义数」、也不是文件名重名，而是「`fnA` 在该目录合成单元里落到第几槽」**：同为 4 个 `.m`，`fnA` 在首位 = `NotEnoughInputs`，两个 `aa*` 排在 `fnA` 之前 = `SizeMismatch`；同为 5 个 `.m`，`fnA` 首位 = 正常出解，`aa01/aa02` 在前 = `Matrix must be square`；加入的 pad 文件**从未被调用**（`trace` 格零 `HIT_`）⇒ 错绑目标不在入口目录内。最小复现格（脚本 279 B `39F690A1…CB911B` 逐字节相同、cwd=仓库根、`TENSORLAB_RUN_TIMEOUT_MS=90000`、只有目录 `.m` 集合是变量）：2 个 `.m` → stdout **84 B** / sha `7ED0B8F07583056565A6C028CF84E87210A1281AD7CFAFAC8D98DD0B8CDCE71A` / `RunMat:NotEnoughInputs`；21 个 `.m` → **94 B** / `BC1CF85A9F726CD308D39738190B50E6ECB190B4F509009EF34E8468CF868BE7` / 正常解 (0.96572971800932383, 2.0285537128733129)；6 个 `.m` → **181 B** / `A7B004979D3EC0FC6FA7942A1B786B25724F73B69F00E041003AA811D05216B2` / `minus:SizeMismatch`；`ord4z` 布局 → **76 B** / `FA8484CDF7365F8A6131FE30205971ED1484E8BF215639FCDC4D67D650BAFF08` / `Matrix must be square: 2x1`。**四种字节长度互不相同 ⇒ 症状可机检，不必靠人读文本。** 同时否掉两个解释：句柄本身没造错（4 个目录里 `func2str(@fnA)`=`fnA`、`h([3 4])`=8，探针输出逐字节相同）；解析到的求解器文件没变（`which('simulannealbnd')` 在两目录里逐字节相同，均指向 `toolbox\optim_batch\simulannealbnd.m`）。**边界两条**：① 只含 5 个无关 `.m` 的目录就能「正常」⇒ 主目录的成功是**槽位巧合**，与 `toolbox\optim_batch\` 布局无关，**L7 拆分既不修此缺陷、也不得被引用为已修**；② 「`n` 具体命中 B 表哪个函数名」**仍不可判**（`tensorlab.exe --help` 只有 clear/figures/help/mex/vars/version，无 binding dump；`err.stack` 为空），需 instrumented build 标定 `n → 目标函数` 映射。责任层经团队 2026-12-08 裁定为 **L2（RunMat 嵌入面）**，parser 与调用点实参构造已由 S1/S2 排他；完整证据 `docs/review/2026-12-08-k13-dir-func-binding/REPORT.md`。**2026-12-09 口径修正（同一缺陷，只改述法、不改结论与状态）**：上段「判别量 = `fnA` 在该目录合成单元里落到第几槽」**表述过强**——`min/k1/k2/k3/k4` 的 `fnA` 序号**全为 0**（都是文件名序首位），却分别是 `NotEnoughInputs`/`NotEnoughInputs`/`NotEnoughInputs`/**正常出解**/`SizeMismatch` 三种结果，故**单靠句柄槽号不足以判别**，必须靠 instrumented dump 把「槽号 → 执行期单元里的实际命中」交叉出来。更准确的述法：判别量是「**执行期被索引的那个单元的函数表内容/长度**」与「句柄携带的槽号」**共同**决定命中谁。另两条可核事实：① `full` 目录已由 21 个 `.m` 增至 **23 个 `.m`**（新增 `probe2.m` / `which_probe.m` 等**脚本**），其中**仅 4 个含 `function` 声明**（`fnA,zam_sa,zaw1,ztry`），plain 复跑 stdout 仍为 `BC1CF85A…`（94 B）⇒ 合并进同一编译单元的是**含 `function`/`classdef` 声明的文件**，与目录里 `.m` 的个数无关；**任何以 `.m` 计数为判据的说法一律作废**。② 13 格按「带声明函数数 / `fnA` 序号」重排的相关性表见 `REPORT.md` §13 与 `.tmp\k13\s3\predicted_fns.tsv`（392 B，纯文件系统统计、无构建）。**2026-12-09 单变量因果（顺序反转实验，新证据）**：三个新目录**函数集合与函数体逐字节相同**（`fnA` 53 B / `pad01` / `pad02` 33 B、入口脚本 279 B `39F690A1…`），**只改文件名**以改变声明序 ⇒ `fnA` 槽位 0（`ctl0`，3 个函数）出 **84 B `7ED0B8F0…CE71A`（NotEnoughInputs）**；槽位 2（`rev2`，同样 3 个函数）出 **181 B `A7B00497…5216B2`（minus:SizeMismatch）**；槽位 1（`rev1`，2 个函数）回到 84 B 同上。两轮独立运行一致，且产物 sha 与既有四态**逐字节相同** ⇒ ① **槽位是因果变量**（此前「同一 id 三种结果」不等于「id 无关」：命中后是报错还是出错值还取决于被索引单元的 B 表内容，二者相乘）；② 错绑目标**同族**，非随机；③ **文件名 ≠ 函数名**——`fnA` 声明在 `c_fnA.m` 里仍被正常解析并调用（只是绑错槽），故合并单元按**声明的函数名**登记。证据 `.tmp\k13\revroot\`、`.tmp\k13\s3\out_rev\`、`calibration_rev.tsv`；详见 `REPORT.md` §14 |
| K14 | **目录级污染（编译错误错位归属）** | 向已有工具箱目录新增 `.m` 会让同目录旧函数编译失败，甚至把调用错误绑定到同目录另一个函数（`semantic function lsqnonneg expected 2 inputs, got 9`）；典型报错会把兄弟文件的错误归到 `lsqlin.m`（`local may be read before it is assigned`）。最小复现 `repro/k14-lsqlin-pollution/`（一个目录 + 两个 `.m`）。规避：新增复杂函数放独立子目录（`toolbox/optim_*`、`toolbox/stats_extra/*`）；详见 kernel-notes 坑 26 |
| K16 | **切片后缀转置被忽略** | **仍复现**：`x(2:end-1)'` 返回列向量（`30x1`），完整 `x'` 正常（`1x32`），导致隐式广播成矩阵。规避：逐元素循环或显式构造；canary `k16_slice_suffix_transpose_is_ignored`；坑 28 |
| K18 | **struct 的残留限制** | 无 `isstruct`/`iscell`（用 `strcmp(class(x),...)`）；结构体数组不能自动扩展（`s(2).a=2` 报 `Struct subscript out of bounds`），只能用 `struct('f',{...})` 构造；坑 31 |
| K19 | **性能上限由 RunMat 执行层决定** | release 对标 MATLAB R2023b：`script_loop_5k` 405ms vs 0.04ms、`function_calls_100` 917ms vs 0.023ms、`matmul_300` 236ms vs 3.5ms、`fft_16k` 83ms vs 2.8ms、`vector_math_100k` 139ms vs 16ms。诊断：`used_jit=true`、`native_osr_transfers=0`（顶层脚本循环从未 OSR）、`vectorized_native_regions>0`；release/debug steady 几乎相同；20 次预热（越 specialized 阈值 16）无改善。函数调用路径拆解：跨文件空函数约 **4.4ms/次**，同文件局部 helper 省约 25%，`@` 句柄无收益；根因是 `session/run.rs` 每次调用都做文件搜索 + 读源码 + project/companion 发现。TensorLab 无法替换内置实现（K12）且 tiering 配置仅 `pub(crate)` 测试接口，因此标量循环/数值内核的进一步优化需上游改动。详见 [jit-benchmarks.md](jit-benchmarks.md) §四/§4.1 |
| K20 | **文件函数内 `max(向量, 标量)` 被降维解释** | 编译报 "reduction dimensions use one-based indexing"（脚本上下文同名调用正常，见 K4 的表亲）。规避：循环截断。canary `k20_max_vector_scalar_fails_to_compile_in_file_function`；2026-11-04 阶段 15 实证 |
| K21 | **布尔/字符与字面量的 `==`/`~=` 比较强转 f64 失败** | `b == true` 报 "cannot convert Bool(true) to f64"；`s ~= '6H'` 报 "cannot convert CharArray..."。规避：`~x` / `strcmp`。canary `k21_bool_and_char_comparison_coerce_to_f64`；2026-11-04 阶段 13/15 实证 |
| K22 | **循环内对 struct 字段读取值做预分配索引存储失败** | `s(k) = a.f`（循环内）报 "Slicing assignment only supported on tensors"；算术物化 `*1`/`+0` 无效。规避：concat 累积 `s = [s, a.f]`。canary `k22_indexed_store_of_struct_field_value_in_loop_fails`；2026-11-04 阶段 16 实证 |
| K23 | **字段 + end/区间切片复合读取失败** | `a.f(:, end - 1)` 报 "getfield: invalid index element"（普通矩阵同形态正常）。规避：先取局部变量再切片。canary `k23_field_end_slice_read_fails`；2026-11-04 阶段 16 实证 |
| K24 | **文件函数内循环花括号生长被编译期拒绝** | `c = {}` + 循环内 `c{k} = ...` 报 "index for dimension 1 is outside the proven bound 0"。注意：列区间切片赋值 `P(:, a:b) = ...` 与单次字面索引花括号存储在**隔离目录**下正常（sic3d 首版观测到的对应失败是 K13/K14 污染假象）。规避：行块堆叠矩阵 + concat。canary `k24_cell_growth_and_column_range_assign_fail_in_file_functions`；2026-11-04 阶段 16 实证 |
| K25 | **脚本上下文包调用的降级受同脚本后续语句影响** | `a1 = pkg.f(...)` 的可编译性取决于 `a1.phi` 后续是否被读入局部变量（sicpvt.asymmetry.solve 的 probe16c/j 复现；无泛化最小复现）。规避：包调用返回值字段立即读入局部变量。canary `k25_package_result_fields_read_into_locals_work`（仅兼容模式）；2026-11-04 阶段 16 实证 |
| K26 | **转置结果的二维（双索引）读取越界** | `V = v1'; V(idx, :)` 报 "Index out of bounds"；`V(idx)` 一维正常；普通矩阵双索引正常；转置 operand 参与矩阵乘正常。规避：`reshape(v, 1, n)` 物化代替转置。canary `k26_transposed_value_two_index_read_fails`；2026-11-04 v0.4 numerics 实证 |
| K27 | **列向量的 1-D 区间读取归一化为行向量** | `c = (1:5)'; c(1:3)` 返回 1x3（MATLAB 应为 3x1）；且竖向 concat 生长的列向量做 1-D 区间读取直接报 "cannot convert Tensor to f64"（横向 concat 行向量正常）。规避：数值算法内部统一行主序存储 + 横向 concat + `reshape(., n, 1)` 物化。canary `k27_column_vector_range_read_normalises_to_row`；2026-11-04 v0.4 numerics 实证 |
| K28 | **`continue` 被编译为 break** | 循环内 `continue` 终止整个循环（sicem.eddy_axisym 的 q_surf 累计全零根因；`doe_run.m` 的 continue 从未实际执行故此前未暴露）。规避：嵌套 if 改写。2026-11-05 v0.5-C stage18 实证。**2026-12-03 更新：已修复（未编译验证）**——while/for 改用 `header_id`（`third_party/runmat/runmat-mir/src/lowering/control_flow.rs:25,71,104,139`）；canary 已落地 `crates/tl-kernel/tests/k28_continue_semantics.rs`（5 例，主例断言 `s==9`）。**修复未经编译/运行验证**（本机 `rustc` 缺失、`cargo +stable test` `REAL_RC=101`），**待工具链复核**；原「规避：嵌套 if 改写」保留为当时的临时手段，不再是推荐做法。**2026-12-06 真实二进制实跑复核（工具链可用）**：7 例探针（for/while/嵌套/双层 if/continue 后仍有语句/continue 后死代码）全部与 MATLAB 一致（`CASE1 s=9`、`CASE2 a=215`、`CASE3 total=135`、`CASE4 w=9 k=5`、`CASE5 n=15`、`CASE6 q=30`、`CASE7 m=9`）⇒ **K28 语义缺陷已消除，现状为非缺陷**；`control_flow.rs` 的 `header_id` 修复属上游 fork，本层未改。附带发现：canary `k28_continue_does_not_reset_accumulator_to_zero` 的断言算错（写 115，正确 215，漏了 `i=5` 也执行 `s=s+100`），**已改为 215**。权威记录见 `docs/review/2026-12-06-kernel-3verdicts.md` §一 |
| K29 | **包级 lowering 连坐（非字面量 arguments 默认值）** | 包目录任一文件带 `opts = struct()` 类默认值 → 整包所有函数报 "unsupported arguments default value"，错误归属到被调用的兄弟函数名（stage11c 报 heater_electrical.m、stage12 报 skin_depth.m）。规避：arguments 默认值只允许字面量/`[]`。2026-11-05 v0.5-C 回归实证（stage11c/stage12 连坐失败→修复后补跑 PASS） |
| K30 | **栈溢出组合触发** | `turns=0 + 非零 a_bc Dirichlet + N=234` 同现时 VM 线程溢出（0xC00000FD）；各条件单独或 N≈100 均正常。规避：组合规避；最小化复现待做。2026-11-05 v0.5-C stage18 制造解探针实证 |
| K31 | **稠密复数回除性能塌方** | N=234 单解 ~3.5 min、N=414 ~30 min（实/复同系统结果逐位一致——正确性无虞，纯性能）；较实数慢 1–2 个量级。规避：验证网格 ≤N≈300；生产路径等 Rust L1 复数求解器（K12 注册前置）。2026-11-05 v0.5-C 实证 |
| K32 | **脚本上下文的字段+区间切片复合读取（K23 家族扩展）** | `design.actual(i,:)`（脚本内）同样报 "getfield: invalid index element"；此前仅记录文件函数上下文。规避不变：字段先取局部再切片。2026-11-05 v0.5-C GSD DOE 实证 |
| K33 | **新增文件触发目录级 lowering 随机失败 + 错误归属漂移（K13/K14 的组合升级）** | 向 toolbox 树新增 sickh 生态 ~24 文件后：同一文件在不同入口脚本下时编译过时编译炸（`local may be read before it is assigned` / `brace indexing requires a cell-like value` / `Slicing assignment` 等文本随机归属到无关文件）。可证伪定位的真毒形态：(a) 函数调用参数语境下的 cell `{k}`/string `(k)` 索引被展开为逗号列表（两步物化规避）；(b) 运行时大小 `cell(n)` 与一切数组增长赋值被拒（固定容量+切片规避）；(c) `reshape(x,1,n)`/空维度 reshape（列向量直传规避）；(d) `struct('f',cellval)` 展开为 struct array 混合体（动态字段赋值规避）；(e) `isfinite([])` 产生 0 元素逻辑数组（numel 前置检查规避）；(f) `reshape(h,[],1)` 空维度（逐元素复制规避）；(g) string 数组字面量构造 `["a","b",...]` 与单值 `for dir = -1`、多输出局部函数在新增文件组合下随机失败（字面量 fprintf 行 + 单 struct 输出 + 预分配方向向量规避）；(h) 参数数组在函数内的 `(i,j)` 双索引循环读取（单列 API + 调用方逐列调用规避）。**架构规避**：治理层函数降为 plain 函数（`sickh_tools/` + 测试伴随目录 `tests/sickh/`），包函数只做装配，循环逻辑脚本侧内联。物理编排层调用图（k3/k5/k6/k7）稳定通过。2026-11-08 sickh M0-M3 实证；最小复现待做 |
| K34 | **词法层尾随点浮点吞掉元素级算子（`2.*y` → `2.` `*`）** | logos Float 正则 `\d+\.(\d+)?` 允许「有小数点无小数位」，故 `x.^2.*y` 被 lex 成 `Float(2.)` + `Star`（矩阵乘）而非 `Integer(2)` + `DotStar`，矩阵输入结果错。[已修复] `runmat-lexer/src/tokenizer/mod.rs::tokenize_detailed` 后处理：尾随点浮点紧邻 `* / \ ^` 时拆为整数 + 点算子；`tests/operators.rs::trailing_dot_float_does_not_swallow_elementwise_operator` 钉死。2026-11-23 Phase 1 批 2 实证 |
| K35 | **文件函数内入参重赋值 + 循环内调用函数句柄 → 编译器栈溢出** | 形如 `function f(F,t,y,...)` 中 `y = reshape(y,numel(y),1);`、`fac = sqrt(eps)*ones(n,1);`（重赋值**入参**且改变形状），随后 `for j=1:n ... F(t,yp) ... end` → 进程 `0xC00000FD`（栈溢出）。各片段单独均正常；改用局部变量（`yy/fv/thv`，不重赋值入参）即通过。规避：入参先复制到局部变量再变形。2026-11-23 Phase 1 批 3 `numjac` 实证；最小复现待做 |
| K36 / K37 | （未使用，历史预留） | 两个编号从未启用，空号原因无记录；**编号不回收**——已有 canary 文件名与外部审计文档按 K 号引用，重排编号会破坏可追溯性。补充新缺口时请从 K44 起顺延 |
| K38 | **logical 与数值标量比较失败（K21 变体）** | `if isfile(f)==0` / `logical == 0` 报 `cannot convert Bool(...) to f64`；而 `double(logical)` 正常。规避：判存在/判空统一用 `~logical`（`~isfile(f)`）、`isempty`，或用 `strcmp`/`isequal` 结果直接进 `if`。2026-11-25 批 37 `aviinfo` 用例实证 |
| K39 | **CharArray 不支持标量/区间索引** | `c=avifinfo(f); c(1)` 报 `Cannot index value of type CharArray`（与批 18 `matfinfo` 记录同源）。规避：`double(c)` 整体转数值、`numel(c)`/`size(c,1)`/`size(c,2)` 取形状、`isequal(c,'text')` 判内容。2026-11-25 批 37 实证 |
| K40 | **行向量赋值给列切片失败** | `X(:,c) = x(a:b)`（右侧 `x` 为行向量）报 `shape mismatch for slice assign`；`X(:,c)=x(a:b)'` 或 `X(r,:)=xr(...)` 正常。规避：构造轨迹/Toeplitz 类矩阵按**行**构建。2026-11-26 批 47 `trenddecomp` 实证 |
| K41 | **多输出匿名函数传递缺陷** | `f=@(x) deal(x,2); [p,q]=f(7)` 报 `deal: the number of outputs must match the number of inputs unless there is exactly one input`；而直接 `[a,b,c]=deal(1,2,3)` 正常。**[已修复]** 根因：HIR lowering 把匿名函数体固定按 1 个输出 lowering（`HirPlace::Binding(__anon_out)`）。修法（`runmat-hir/src/lowering/ctx.rs` 的 `AstExpr::AnonFunc`）：函数体是直接调用（`FuncCall`/`DottedInvoke`）时改为 `varargout` ABI + `nargout` 隐式绑定，语句降为 `[__anon_out{1:nargout}] = body`，body 以 `RequestedOutputCount::CurrentFunctionNargout` 降级；非调用体保持原单输出路径。看门狗 `crates/tl-kernel/tests/k41_anonymous_multioutput.rs` 3/3（多输出转发 / 单输出不变 / 超输出报错）。2026-11-26 实证 |
| K42 | **cell-of-char 的 strjoin 不支持** | `strjoin(fieldnames(s)', ',')`（`fieldnames` 返回 1×N cell of CharArray）报 `cannot convert to string array`。规避：手工循环 `fprintf` 字段名。2026-11-26 批 46 解结构探针实证 |
| K43 | **VM 匿名函数回调成本 ~2.3ms/次** | 2000 次多输出匿名调用 5.48s、单输出 4.57s（约 2.3ms/次，debug 构建）。后果：任何需要上千次用户回调的 m 层算法（典型 `pdepe` 方法线：Nx=10 时每次 RHS 约 19 次 pdefun 回调）在 120s 用例预算内不可交付；`pdepe`/`pdeval` 因此仍为阻塞项（语法已由 K41 解锁，需内核侧 Rust 实现或 JIT 快速路径）。2026-11-26 实测 |
| K44 | **`arguments` 块必填参数缺参调用不拦截**（输入侧单向缺口）。RunMat 把缺省且无默认值的形参保留为「未赋值槽位」，只有函数体**恰好读了**它才报 `Not enough input arguments.`（那是「读未赋值变量」的副作用），体内不读则**静默成功** ⇒ 少传参数形态的 abnormal 用例假通过 | **已修（P9，vendor patch `runmat-runtime/src/call/function_abi.rs` 的 `prepare_function_inputs_async`：defaults+validate 之后，任一 `default_value.is_none() && fixed[i].is_none()` ⇒ `NotEnoughInputs`）**。canary `crates/tl-kernel/tests/k44_arity.rs`（7 test 全绿，含「脚本顶层调独立函数文件多取输出」防探针陷阱）；K2 面 `k2_scalar_colon` 8/0/1 零回归；5 个 `nargin` 守卫函数（isenum/isjava/iscom/isinterface/istabular）仍报错。**输出侧无缺陷（本轮复核）**：`[x,y,z]=f2()` 在 4 二进制 × 9 调用形态均拒绝；04:27「静默返回」探针属调用形态陷阱（`tl run <函数文件>.m` 只定义不执行=exit0 零输出；REPL 打印错误但 exit=0），判据必须是错误文本不是退出码。**口径更正**：旧的「输入侧 44 / 21 条」**不是 arity 清单**——21 条逐条实跑：16 条是值域/类型/尺寸校验缺口（`mustBeNonnegative`/`InputSizeMismatch`/`InvalidPropName` 等）、4 条（particleswarm）两侧本来就都报错、1 条 id 已消失 ⇒ **K44 命中 0 条，收益是通用语义而非用例计数**。见 [review/2026-12-07-K44-arity.md](review/2026-12-07-K44-arity.md) |
| K45 | **`kaiserord` 4 处「都拒绝但 identifier 不同」的对齐差异** | 编号按 Leader 2026-12-07 指定（K44 = arity 少传参不拦，由数值内核侧登记，与本条无关）。本层已按 R2026a 对齐 `kaiserord` 的数值与主拒绝路径（见 [review/2026-12-07-kaiserord-bands-toolbox-lead.md](review/2026-12-07-kaiserord-bands-toolbox-lead.md)），但下列 4 处两侧「行为一致（都拒绝）、错误码不同」，按「完全对齐」口径登记为缺口：①**A 非交替（相邻同类型频带）时 MATLAB 自身分类不唯一**——`A=[1 0 1 1]` 报 `signal:kaiserord:SignalErrPassbands`，`A=[1 0.5 1]` 报 `signal:kaiserord:SignalErrStopbands`，规律未唯一确定，TL 统一按「奇偶位判通带/阻带」归到 `SignalErrStopbands`；②**负 `dev`**：MATLAB 报 `shared_signalwavelet:util:integer:ArgumentMustBeIntegerValued`（"参数必须为整数值"，与本函数语义无关的内部路径），TL 报 `kaiserord:dev`（`band deviations must be positive`）；③**`numel(A)==1`**：MATLAB 报 `MATLAB:badsubscript`，TL 报 `kaiserord:bands`；④**`ftype` 字符串无任何用例断言**：`nb=3` 且 `A(1)≠0` 时 MATLAB 返回 `'stop'`（非 `'DC-1'`），TL 按观测实现但无断言支撑。复现：`target/tmp-classify/w31/ml_k7.log`、`ml_k9.log`、`ml_k10.log`、`tl_k4.log`。2026-12-07 实证 |
| K46 | **`allmargin` 输出契约：R2026a 是单输出 struct，本实现仍多输出** | **契约事实（R2026a 实测，`target/tmp-classify/w31/ml_allmargin.log`，exit=0）**：`nargout('allmargin') = 1`；单输出 `class = struct`，字段恰 7 个：`GainMargin` `GMFrequency` `PhaseMargin` `PMFrequency` `DelayMargin` `DMFrequency` `Stable`（`1/(s+1)^2`：`GainMargin=zeros(1,0)`、`Stable=true`；`1/(s-1)`：`Stable=false`）；任何多输出写法一律 `MATLAB:TooManyOutputs`（实测原文 `输出参数太多。`，2 输出与 7 输出均如此）。**左侧缺口（分开记）**：①**用例侧**——`tests/toolbox_cases/control.json` 的 5 条 `allmargin` 用例写的是**旧契约** `[Gm,Pm,Wcg,Wcp]=allmargin(...)`（4 输出，`matlab:false`，从未与 MATLAB 对照），属**桶 6a「用例按旧契约写」**，不是实现缺陷；②**实现侧**——`toolbox/control/allmargin.m`（48 行/1,217 B）签名仍是 `[Gm,Pm,Wcg,Wcp]`，**没有 struct 返回**（其头部注释已自承"MATLAB returns a struct here; this kernel build returns numeric vectors"）。**归属**：Control System Toolbox ⇒ 按用户 2026-12-07 05:32 裁决归 **V2.0**，本轮不修、不改用例。**交叉引用**：`TL-FIX-ARITY-K44` r2 已把 allmargin 从"输出侧证据"中撤掉（避免把"多输出不被拒"误判成内核缺陷）——查 K44 时不要再把本条当内核问题。**附注①（"用例没换过版本"的唯一证据）**：**副本路径 `docs/testing/scripts/cmp_allmargin_cases.mjs`（1,264 B，SHA-256 `954B2202748E56207BB7A8328282378B822302F202F74268FFC128497F06BED3`，与 `target/tmp-classify/w31/` 下原文件逐字节相同；在仓库根执行 `node docs/testing/scripts/cmp_allmargin_cases.mjs` 即可复跑——`target/` 会被 `cargo clean` 清掉，故以此副本为准）**。该脚本把参照脚本 `C:\Users\Public\k2ml\ml_all.m`（mtime 01:23:12）里的 7 条 allmargin CASE 与当前 `tests/toolbox_cases/control.json` 的 7 条逐条比对 —— **按函数名 + 参数内容比对，7 条一一对应、用例代码与参数逐条相同** ⇒ `matlab:false` 是**后来置上的**，用例本身未换版本。（**口径警告：id 字符串不可跨版本直接匹配**——旧集 `boundary` 从 4、`abnormal` 从 6 起编号，新集从 1 起，全局按 id 比得 onlyLog 250 / onlyJson 3035；本组 `allmargin` 的 id 字符串两侧恰好相同，脚本唯一的 `id 集合完全一致: false` 假警报来自生成代码 `fprintf('CASE ...-1\n')` 的转义尾巴 `\n` 被正则并入 id。凡跨版本比对一律按**函数名 + 参数内容**，禁止拿 `triage.tsv` 的 id 去当前 json 直接查。）同一脚本还闭合了分类链路：`ml_all.m` 按 **4 输出** `[Gm,Pm,Wcg,Wcp]` 展开并逐输出序列化，而 R2026a `nargout=1`、多输出必 `TooManyOutputs` ⇒ 7 条在 MATLAB 侧**全部报错**；TL 侧仅 `allmargin([])`/`allmargin(1)` 两条报错 ⇒ `ML_ERR_ONLY 5 + TL_ERR 2 = 7`。**附注②（待用户裁决，本层未执行）**：这 5 条现为 `matlab:false` 的"僵尸条目"——既不参与数值比对、又在 `ML_ERR_ONLY` 里占位（归桶 6a：期望数值却撞 `TooManyOutputs`）；**是否移出用例集、或显式标 V2.0 挂起，属改测试用例，需用户批准**，本层不动作。**2026-12-07 10:26 用户已裁决（`TL-CASES-APPROVED-EDITS` C 项）：保留这 5 条与 `matlab:false`，不移出、不删除，由 platform 登记为「V2.0 挂起」**；登记见 `docs/testing/artifact-freeze.md` §6.4 与 `docs/review/2026-12-07-case-set-approved-edits.md`。2026-12-07 实证 |
| K47 | **`optimset` 返回零字段结构体（R2026a 为 55 字段）** | **实测**：MATLAB R2026a `numel(fieldnames(optimset)) = 55`（`Display MaxFunEvals MaxIter TolFun TolX FunValCheck OutputFcn PlotFcns … UseParallel`，初值全为 `[]`）；TL（`tensorlab-k2done-cfc6235d…exe`）`numel(fieldnames(optimset)) = 0`。**后果（本轮实测）**：`optimget(optimset,'TolFun')` 在 MATLAB 返回 `[]`，在 TL（`optimget` 已按 MATLAB 语义对齐后）报 `MATLAB:nonExistentField` —— **根因在 `optimset` 侧，不在 `optimget`**（`optimget` 判"已知选项名但结构体无此字段"就是报 `nonExistentField`，与 R2026a 一致）。见 [review/2026-12-07-optimget-nonexistent-field.md](review/2026-12-07-optimget-nonexistent-field.md) §5。复现：`docs/review/2026-12-07-optimget-evidence/ml_optimget2.log`（`nfields=55`）与 `tl_optimget_sem_after.log`（`nfields=0`）。**归属**：~~基础 MATLAB（`toolbox\matlab\optimfun`）侧 L7~~ → **实现体在 RunMat 内置函数** `third_party/runmat/runmat-runtime/src/builtins/math/optim/optimset.rs`（`optimset_builtin`，以 `StructValue::new()` 空结构体起底），**不是 L7 `.m`**；2026-12-07 实测「在 `toolbox/optim_extra/` 放一个 marker `optimset.m` 完全被忽略」⇒ **补 L7 `.m` 遮蔽不了 builtin，K47 无法在 L7 层修**，须由 third_party/runmat 侧改 builtin。**完整规格（55 字段保序 + 默认值 + 合并/边界语义 + 4 个错误 identifier 真值表）见 [review/2026-12-07-optimset-55fields-spec.md](review/2026-12-07-optimset-55fields-spec.md)**。**同批复现的 3 条相关缺陷**：(a) `optimset(f,'Bogus',1)` **静默接受未知选项名**（MATLAB 报 `MATLAB:optimset:InvalidParamNameWithLink`）；(b) `optimset([])` **报错** `RunMat:optimset:InvalidArgument`（MATLAB 返回 55 字段）；(c) `optimset('GradObj','on')` 把字段名改写成 `SpecifyObjectiveGradient`（MATLAB 保留 `GradObj`，来源 `third_party/runmat/runmat-runtime/src/builtins/math/optim/common.rs:336-348` 的别名映射）。**未修**（`TL-L7-OPTIMSET-FIELDS` 只取证）。2026-12-07 实证 |
| K48 | **`roots` 三次分支（Cardano）返回非根值**（实系数、一实根 + 一对共轭复根形态） | **已修（2026-12-07，vendor patch P10）**。修前：`roots([1 -4 6 -4])`（真根 `2, 1±1i`）给 `2.3660-0.2113i / 0.6340+0.7887i / 1-0.5774i`，`max|polyval| = 1.2171612389003688`；同一伴随矩阵经 `eig` 求值正确 ⇒ 错在三次闭式分支。**根因**：旧 `cubic_roots` 对 `-q/2 ± sqrt(Δ)` 一律 `powf(1.0/3.0)` 取复立方根主值，`Δ>0` 时 `-q/2-sqrt(Δ)` 为负实数、主值落到 `e^{iπ/3}` 而非实数 `cbrt`。**修法**：度 3 分派——实系数走判别式三分支（`Δ>0` 实数 `cbrt` / `Δ=0` 闭式重根（三重根**逐位精确**，不打散）/ `Δ<0` 三角式），复系数落回「伴随矩阵 + Schur」。**影响面**：`poly`/`residue`/`tf2zp`/`ss2zp`（三阶分母）等全部下游。**与极点顺序正交**：修完 `roots` 仍可能与 MATLAB 顺序不同（`TL-ORDER-A-ROOTS`；A2 探针实测实 Schur 仅 16/24）。**判据陷阱**：`polyval` 残差小推不出根准（重根残差是偏移的 m 次方），见 [testing/root-accuracy-metric-trap.md](testing/root-accuracy-metric-trap.md)。证据与自检见 [review/2026-12-07-K48-roots-cubic-cardano.md](review/2026-12-07-K48-roots-cubic-cardano.md)。canary `crates/tl-kernel/tests/roots_cubic.rs`（5 test，含分派指纹）；**实测 5 passed / 0 failed**（2026-12-07 13:51，`cargo test -p tl-kernel --test roots_cubic`），真 exe `tensorlab-p7-fixed-20261207-133025.exe` 上该残差最大值 `8.8818e-16`（修前 `1.2171612389003688`） |
| K50 | **`convn` 缺 `shape` 白名单校验（本轮范围，1 条）；且 MATLAB 自身 identifier 与 message 自相矛盾，本实现**照抄不修通**。** | **缺口（实测）**：`a=[1 2;3 4]; b=[1 0;0 1]; convn(a,b,'bad')` —— MATLAB R2026a 报 `MATLAB:convnc:UnsupportedDataType` / `SHAPE 必须为 'full'、'same' 或 'valid'。`；TL（`tensorlab-k44-e274fd2d-20261207-112909.exe`）**rc=0 静默跑完**（`__CASE_END__` 正常打印）⇒ 典型的 **TL 更宽松**。用例 `convn-abnormal-6`。**归属（`which -all` 实测首条）**：`…\R2026a\toolbox\matlab\datafun\convn.m` ⇒ **本轮范围**（`toolbox/matlab`），不是 V2.0（其余解析项 `@tall`/`@codistributed`/`@gpuArray` 不影响归属）。L7 落位 `toolbox\signal\convn.m`（66 行）。修法（A 档，未执行）：入口对 `shape` 做 `'full'|'same'|'valid'` 白名单校验。**⚠ 口径警告（防"好心修红"）**：MATLAB R2026a 的这个 identifier（`UnsupportedDataType`，意为"不支持的数据类型"）与它自己的 message（`SHAPE 必须为…`，意为"参数值不在白名单"）**自相矛盾**；本实现**按 Leader 2026-12-07 12:39 裁决照抄原文**，`identifier` 与 `message` 均不改通顺 —— **「名字说得通」不是目标，「`try/catch` 行为对齐」才是**。后来者若把 `UnsupportedDataType` "修正"成 `InvalidShape` 之类，对拍会立刻转红。**本条为本轮唯一可立即排期的输入校验缺口**；同批其余 15 条属 V2.0。证据：`docs/review/2026-12-07-nonarity-16-validation-gaps.md` §2.1 / §9、`docs/review/2026-12-07-nonarity-16-evidence/`（`ml_nonarity_result.txt`、`tl_nonarity_16.json`、`ml_which_nonarity.log`）。**未修**（本轮只出清单）。2026-12-07 实证 | **【已修 2026-12-07 16:2x，`TL-CONVN-ABNORMAL6`】** 白名单已落地（`toolbox/signal/convn.m`，`strcmpi` 三选项、校验置于 3-D 检查之前、三处分派改 `strcmpi`）；`convn-abnormal-6` WARN→PASS（`changed=1 missing=[]`，八桶 `6+1=7`）。**identifier/message 仍按本条照抄原文**（`MATLAB:convnc:UnsupportedDataType` + 中文 message，未通顺化）。另实测出三条 MATLAB 事实：SHAPE **大小写不敏感**、string 标量合法、**SHAPE 校验先于维度检查**。见 `docs/review/2026-12-07-convn-abnormal6.md`。

| K51 | **`kalman` 连续系统用了离散增益公式；且完全忽略噪声输入矩阵 `G`（`sys.B`）** | **归属：V2.0（Control System Toolbox）——本轮不修实现、不开单**（Leader 2026-12-07 13:27 裁决）。两处**独立**缺陷，均为 2026-12-07 `TL-KALMAN-CASE-NW2` 实测暴露（此前被 `matlab:false` 掩盖：该组在报告里是 SKIP，数值从未与 MATLAB 比过）。(a) **连续增益公式错**：`toolbox/control/kalman.m:84` 写 `L = P*C'/(R + C*P*C')`（离散式 `S=R+CPC'`），连续系统应为 `L = P*C'/R`；单状态分支 `kalman.m:41` 的 `L = P*c/(R + c*P*c)` 同病。**自证**：MATLAB 实测 `P*C'/R = [0.414213562373095; 8.489e-18]` 与 3 输出 `L` 逐位相同；TL 给 `0.29289321881345`（= `P11/(1+P11)`，正是离散式）。`P`（Riccati 解）两侧完全一致 ⇒ 只有 `L` 错。影响面：**全部连续系统 + 单状态分支**；(b) **`G` 被忽略**：`kalman.m:19` `B = sys.B;` 赋值后全文不再使用（`grep '\bB\b'` 仅命中第 4 行注释与第 19 行赋值），`H` 耦合块直接用 `Q(i,j)`（`kalman.m:60-64`）⇒ 状态噪声强度应为 `G*QN*G'`，实现当成 `QN`。`G=I` 时恰好等价（故 nw=2 用例数值与 nw=1 逐位相同，可反证 `G` 未参与）。**未修**（本单只取调整用例 + 取证）。修法顺序建议：先修 (a)(b)，再把输出契约对齐 `[kest,L,P]`，最后才能把该组 `matlab:false → true`（改口径需用户批）。**⚠ SKIP 不代表通过**：`kalman` 组在用例集里是 `matlab:false` ⇒ runner `:627-629` 判 **SKIP**（"未与 MATLAB 对比"），**这 4 条 normal/boundary（nor-1/2、bnd-4/5）的数值从未被校验**，下一批的人不得把它们当成"测过了、没问题"（baseline 报告 `:387/388/390/391`）。**V2.0 处理顺序（定死）**：①先修 K51 的 (a)(b) → ②输出契约对齐 `[kest,L,P]` → ③再 `matlab:false → true` → ④再重采参照（参照已备：`docs/review/2026-12-07-kalman-nw2-evidence/ml_refs_kalman_nw2.txt`）。**最小复现（可直接复核）**：`ss([-1 0;0 -2],[1 0;0 0.5],[1 0],[0 0])` + `QN=eye(2)`、`R=1`（nw=2）—— MATLAB `P22=0.0625`（= 0.25/4，用上了 `G*QN*G'`）、`L1=0.414213562373095`；TL `P22=0.25`（**4 倍**，`G` 被忽略）、`L1=0.29289321881345`（离散式）。证据：`docs/review/2026-12-07-kalman-nw2-case-fix.md` §4、`docs/review/2026-12-07-kalman-nw2-evidence/`（`tl_p6_*.log`、`ml_refs_kalman_nw2.txt`）。2026-12-07 实证 |
| K52 | **`dct`/`idct` 在 MATLAB 侧被 `images\private` 遮蔽：`which -all` 首条不是 `signal`** | **实测（`which dct -all`）**：首条 `…\R2026a\toolbox\images\images\private\dct.m`，次条 `…\toolbox\signal\signal\dct.m`；`idct` 同构。**遮蔽的实际含义**：①`private/` 下的函数**只对其父目录（`toolbox\images\images`）内的函数可见**，其他位置调用时按 MATLAB 路径解析规则**不可达**——但 `which -all` 仍把它列在首位，因为它按"文件搜索"报候选，不按"调用是否可达"过滤；②因此**对拍脚本一旦不在 images 目录上下文，`dct` 实际解析到的可能是 `signal` 版**，而做"归属判定"时按首条会把 `dct` 误记成 images 专属；③两版实现不同（images 版以图像处理语义包装），**拿错版本的参照会让数值比对假红/假绿**。**用途**：凡用 `which -all` 首条做归属判定，须同时看：路径是否含 `\private\`、候选是否同一 toolbox、调用方目录上下文。本条**不影响** `docs/review/2026-12-07-nonarity-16-validation-gaps.md` 的归属结论（`dct`/`idct` 两条候选都属 V2.0）。证据：`docs/review/2026-12-07-nonarity-16-evidence/ml_which_nonarity.log`（1,957 B，SHA-256 `041FEEFC55B6BE1B1604024D9D9CF5AA68E42154E3B1BD07B30CFE0D9ACBB419`）。2026-12-07 实证 |
| K53 | **极点顺序：`tf2zp`/`ss2zp` 的极点顺序与 MATLAB 不同（3 条 known-difference，用户裁决 C＝不可对齐）** | **性质**：集合相同、**仅顺序不同**，排序后逐元素差 **0**。**用例（全部 `matlab:true`、`tol=1e-8`，真的比过）**：`ss2zp-normal-3`（ML `[-2,-1]` / TL `[-1,-2]`，runner `p: abs=1.000e+0 rel=5.000e-1`）、`tf2zp-normal-1`（同，`abs=1.000e+0 rel=5.000e-1`）、`tf2zp-normal-3`（ML `[-3,-1]` / TL `[-1,-3]`，`abs=2.000e+0 rel=6.667e-1`）。**根因**：顺序完全由内核 `roots()` 决定（`tf2zp.m` 原文注释「The pole ORDER is intentionally left untouched」；`ss2zp` 无独立排序逻辑），MATLAB 侧是 LAPACK 的 Schur 顺序。**为何不可对齐**：①A 方案（本机拉 LAPACK）判死——无 `gfortran/gcc/make`、`Cargo.lock` 无 `lapack`/`blas` 条目；②A2 方案（纯 Rust 实 Schur）判死——24 条随机多项式真值表 V1/V2 **均 16/24**，且平衡零差异。**用户 2026-12-07 裁决 C：登记为不可对齐，不再尝试实现层复刻**。**判定归属**：登记**不改** runner/tol/比对口径（排序后再比＝方案 D 已否）/断言/用例，**这 3 条在报告里仍是 `FAIL`，不是 `KNOWN`**。**本层未改** `roots`/`tf2zp.m`/`ss2zp.m`/`zp2ss.m`。依据：`docs/review/2026-12-07-lapack-eig-feasibility.md`、`-a2-pure-rust-schur-order.md`、`-a2-probe-results.md`、`docs/review/2026-12-07-pole-order-4fail-evidence.md`、冻结登记 `docs/testing/artifact-freeze.md` §6.5。2026-12-07 实证 |
| K54 | **`tf2zp-boundary-5` 三重根：**不是顺序问题**，ML/QR 自身舍入导致集合不同（单列，不得并入 K53）** | **性质**：`tf2zp([1 0 0],[1 3 3 1])`（`(s+1)^3`）—— TL 给精确 `-1,-1,-1`；MATLAB 给共轭对 `-0.99999671095512865 ± 5.6968468871118996e-06i` + `-1.000006578089738`，最大偏差 **6.578e-6 ≈ 1.086×eps^(1/3)**（`eps^(1/3)=6.0555e-6`，实部偏 `3.289e-6`、虚部偏 `5.697e-6`，全部落在重根必然扰动尺度上）。runner `p: abs=6.578e-6 rel=6.578e-6`（= `p(3)` 实部偏差）。**关键**：重数为 `m` 的根在双精度下必然被扰动到 `O(eps^(1/m))`，要求两侧一致等于**要求实现更不准**；因此**即使极点顺序全对齐（K53 解决）这条仍会差**，必须单独裁决"容差/条件数口径"。用户 2026-12-07 裁决 C：登记 known-difference，**单列、不得与 K53 的 3 条合并计数**。**判定仍是 FAIL**（不改 tol）。依据同 K53，另见 `docs/review/2026-12-07-pole-order-4fail-evidence.md` §4。2026-12-07 实证 |
| K55 | **`particleswarm` 的 `fval` 与 `x` 是否自洽——曾观察到不自洽，但本轮无法复现，登记为「未定性」** | **性质说明（先说这条是什么）**：本节记的是「一次观察 + 一次失败的复现」，**不是已定性的实现缺陷**。**观察（2026-12-07 14:2x，`TL-CASES-SEED-AND-MOVE` 期间）**：不加种子的 `fun=@(x) (x-1)^2; [x,fval]=particleswarm(fun,1);`，同一脚本连跑 3 次逐位相同，输出 `x=2.0002307377320467`、`fval=2.0000001597197028`；而按该 `x` 直接算目标函数 `(x-1)^2=1.0004615287039944` ⇒ 两者对不上。**这条观察本身有瑕疵，必须写明**：那次输出是用 2 个格式符 `%.17g %.17g` 打印的，却打出了 3 个数值 ⇒ 序列化时 `numel(x) > 1`，**无法确认 `fval` 到底对应哪一个 `x` 分量，也无法排除是「打印/序列化口径」而非「实现算错」**。**复现失败（2026-12-07 15:0x 本单复核）**：把同一调用改写成 runner 的同款序列化（`numel==1` 直接打 `real/imag`），两种脚本形态各跑 3 次——①「块前有 `fprintf` 再 `clear;`」⇒ **3/3 全部 `ERR Not enough input arguments.`**；②「块前有一个已执行的 warm-up 块、块内不再 `clear`」⇒ **同样 3/3 `ERR Not enough input arguments.`**。即：连 `particleswarm` 本身都没跑起来，观察 1 的那组数值**无法重放**。**结论（按证据能支撑的最强口径）**：`fval`/`x` 不自洽**未定性**；它与 K56 的「脚本形态敏感」高度可疑同源（同一调用在 runner 里 PASS、在探针脚本里 3/3 报错），**归因待 `TL-TRIAGE-SIMULANNEAL`（runtime 侧）出结论后重测**，不得在此之前写成「已确认的实现缺陷」。**Leader 2026-12-07 15:14 已撤回 14:52 的「真实现缺陷」判据（Leader 记为第 4 次自我更正），并明确「未定性 ≠ 已排除缺陷」，本条不得反向写成「已排除」**。**该判据唯一可判伪的配对口径校验（按 `(x1-1)^2+(x2-1)^2` 是否 ≈ `fval=2.0000001597197028` 判定）无法执行**：14:2x 那次是 ad-hoc stdout，未落盘；探针目录 `C:\Users\admin\AppData\Local\Temp\tl-probe\seed\` 全量检索 `2.0000001597197028` 与 `2.0002307377320467` **0 命中**，只剩消息里记录的 2 个数值（而当时至少打出 3 个值），**不足以还原向量，校验作罢**；结论维持「未定性」。**本轮不修、不改 tol、不改用例、不改 `matlab` 标志**。证据：`docs/review/2026-12-07-globalopt-v20-evidence/`（`tl_particleswarm_fval_selfcheck.txt`、`tl_particleswarm_fval_selfcheck_warmctx.txt`、`runner_boundary4_raw.txt`）。2026-12-07 实证 |
| K56 | **`simulannealbnd` 空 `x0` 语义未与 R2026a 对齐；且同一调用的成败由**脚本形态/工作区状态**决定（`Not enough input arguments.` 一族）** | **(a) 空 `x0` 语义缺口（定性清楚，可复现）**：`fun=@(x) sum(x.^2); [x,fval]=simulannealbnd(fun,[]);` —— MATLAB R2026a **稳定报** `globaloptim:simulannealcommon:initialPoint`「You must provide an initial point.」（3/3）；TensorLab 侧**三种形态、三种结果**：①脚本第 1 条即调用 ⇒ `Not enough input arguments.`；②前面有 `clear;` ⇒ `minus: array sizes are not compatible for broadcasting: non-singleton dimension mismatch (dimension 1: 0 vs 2)`，加 `rng(1)` 后同一错变 `(0 vs 3)`（维度数随随机流变）；③前面跑过 `particleswarm` 用例再调用 ⇒ **不报错，返回 `x=[]`、`fval=0`**。⇒ **缺的是「空 `x0` 必须拒绝」这条入口校验**（实现 `toolbox/optim_batch/simulannealbnd.m:14-15` 直接 `n=numel(x0); x=x0(:);`，`n=0` 时不报错，后续 `zeros(0,1)` 运算才炸；炸在不同语句就报不同错）。**该条在用例集里是 `simulannealbnd-abnormal-7`，报告显示 PASS —— 那是「按预期报错」的桶规则命中（`tests/toolbox_compare.mjs:608-618`：abnormal 且 `!tl.ok` ⇒ PASS），不等于与 MATLAB 对齐**。**(b) 形态敏感的 `Not enough input arguments.`（未定性，归因已派 runtime）**：同一个 `[x,fval]=simulannealbnd(fun,0)`（标量 `x0`）—— 在 runner 里 3/3 稳定 FAIL（`simulannealbnd-boundary-4`，`last-run-20261207-143427.log:138`），在 `c11.m`/`e1.m` 形态里也 3/3 报错（`ERR Not enough input arguments.` / broadcast `0 vs 2`），**但在另一份 6-case 矩阵脚本里 6/6 全部返回正常数值**（`A_OK fval=7.2220899078725619e-7` … `F_OK numel=0 fval=0`）。⇒ **结论只能是「结果由脚本形态/工作区状态决定，未能归因到单一语句」**，这类 PASS/FAIL **不构成与 MATLAB 对齐的证据**；（**runner 内 3/3 FAIL 仅是可复现的观测，不据以推断触发条件**；「最小复现到单一语句」的口径**已作废**，见 `docs/testing/artifact-freeze.md` §6.7 的 L344「已作废」标记与紧邻其下的复核更正段）归因见 **`TL-TRIAGE-SIMULANNEAL`（runtime 侧）**，本层只登记事实、不判根因、不改实现。**V2.0 分支（Leader 要求的写法，不是结论）**：若 `TL-TRIAGE-SIMULANNEAL` 判定为 **globaloptim 局部问题**（仅 `optim_batch` 实现/用例侧）⇒ 按 **V2.0** 登记，(a) 在 V2.0 补入口校验（`isempty(x0)` ⇒ `simulannealbnd:initialPoint` 类错误）、(b) 随 `TL-TRIAGE-SIMULANNEAL` 结论处理；若判定为**核心执行语义缺陷**（`arguments` 块 / 调用 ABI 层）⇒ **升级为本轮必修**，由 runtime 侧开单，届时本条改为引用该单，本轮仍不修。**本轮不动实现、不动 tol、不动 `matlab` 标志**。证据：`docs/review/2026-12-07-globalopt-v20-evidence/`（`tl_simulanneal_context_matrix.txt`、`tl_recheck_c11_e1.txt`、`tl_particleswarm_fval_selfcheck*.txt`、`ml_particleswarm_simulannealbnd_rng1.txt`）。2026-12-07 实证 |
| K57 | **`particleswarm`/`simulannealbnd` 的 `matlab:false` 是「口径选择」，不是「MATLAB 缺工具箱」；runner 的 SKIP detail 已改为如实原因** | **事实（可复核）**：MATLAB R2026a **装有 Global Optimization Toolbox 26.1**（`ver` 原文 `26.1.0.3203278`），`exist('particleswarm')=2`、`exist('simulannealbnd')=2` ⇒ **参照侧完全可用，不存在"没有可比对象"**。这两个函数仍是 `matlab:false`（⇒ runner `tests/toolbox_compare.mjs:627-629` 判 **SKIP**）的真实原因是**我们选择不对比**：①**输出形状不同**——本实现按 `x=gbest'`（`toolbox/optim_batch/particleswarm.m:77`，列向量）、`x=xb`（`simulannealbnd.m:66`，列向量）返回，R2026a 按行向量返回；②**算法实现不同**——本实现是固定 12 粒子/50 代（PSO）、固定 2000 次几何降温（SA）的简化实现，没有 MATLAB 的 `MaxStallIterations`/`FunctionTolerance`/`HybridFcn` 等停止准则与选项，两侧随机流也不同（`rng(42)` 后首个 `rand`：TL `0.6800231656097514` vs ML `0.37454011884736249`）。**措辞更正（本条的重点）**：旧 runner 把 SKIP 的 `detail` 一律写成「未与 MATLAB 对比（无对应函数/工具箱）」，对这两个函数**是把"我们选择不对比"说成"客观没有可比对象"，属口径不诚实**。已修：用例侧新增可选字段 `skipReason`（`tests/toolbox_cases/optimization.json` 的 `particleswarm`/`simulannealbnd`），runner 侧在 `:627-629` 用 `未与 MATLAB 对比：${skipReason}`，无该字段时保持旧文本。**改动范围严格限定在 detail 文本：verdict 仍为 SKIP、分桶不变、`matlab` 标志不变、tol 不变、比对口径不变**（复跑核对见 `docs/review/2026-12-07-globalopt-v20-register.md` §4）。**口径铁律**：SKIP ＝ 未校验，**永远不得读作"两侧一致"**；`matlab:false → true` 属改尺子，须用户本人批，且按 K51 的四步顺序（先修实现→再对契约→再改标志→再重采参照）。证据：`docs/review/2026-12-07-globalopt-v20-evidence/ml_exist_and_rng42.txt`。2026-12-07 实证 |
| K58 | **`convn` 空操作数语义与 R2026a 不符（`convn-abnormal-7` 实测）；且该条被 runner 的 abnormal 分支判成 WARN、数值从未被比对** | **① 度量盲区（根因，不是用例问题）**：runner `tests/toolbox_compare.mjs`（sha `DDE14800`）`:713-717` 的 abnormal 分支只判 `if (tl.ok) verdict="WARN"`，**不读 `ml.ok`、不做数值比较** ⇒「MATLAB 与 TL 都不报错、但结果不同」在这一桶**天花板就是 WARN**，而报告里 WARN 不计入红数 ⇒ 真差异被掩住。**本条证据不取自 runner verdict**（修好后它仍是 WARN），全部来自独立探针（见「证据」）。**② MATLAB R2026a 实测真值（13 例，逐字落盘 `probe_convn_empty_matrix_ml.out.txt`）**：`convn([1 2;3 4],[],'full'/'same'/'valid')` 三形态**均返 `2×2` 全零**；`convn([],[1 2],'full')` → `1×2`、`'same'/'valid'` → `0×0`；`convn(7,[],任何 SHAPE)` → `1×1` 全零；`convn(zeros(0,3),[1 1],'full')` → `1×4`、`'same'` → `0×3`、`'valid'` → `0×2`；`convn([],[],'full')` → `0×0`。**归纳规则**（已写进 `convn.m` 头注）：空 B ⇒ `zeros(size(A))`（与 SHAPE 无关）；空 A 且 `'same'` ⇒ `zeros(size(A))`；空 A 且 `'full'` ⇒ 逐维 `max(A+B-1, max(A,B))`；空 A 且 `'valid'` ⇒ 逐维 `max(A-B+1, 0)`。**③ 修前 TL（同一探针）**：13 例中 **10 例不符** —— `BEMPTY_FULL` 给 `1×1`（应 `2×2`）、`BEMPTY_SAME/VALID` 抛 `RunMat:IndexOutOfBounds`、`AEMPTY_FULL` 给 `0×1`（应 `1×2`）、`AEMPTY_VALID` 抛 `convn:valid`（应 `0×0`）、`SCALAR_BEMPTY_*` 给 `0×0` 或抛越界（应 `1×1` 零）、`AEMPTY0x3_FULL` 给 `0×4`（应 `1×4`）、`AEMPTY0x3_VALID` 抛 `convn:valid`（应 `0×2`）；`AEMPTY_SAME`、`AEMPTY0x3_SAME`、`BOTH_EMPTY_FULL` 3 例原本就对。**④ 修后（`convn.m` 101 行 / 3,521 B / SHA-256 `88DC59D1…25B55A`）**：13 例**逐例 size + 逐元素值全部与 MATLAB 一致**（`probe_convn_empty_matrix_tl.after.txt`），**无第二层差异**；同函数 7 条用例回归 `changed=0`（verdict 与 detail 逐条相同：6 PASS / 1 WARN），`convn-abnormal-7` **判定仍为 WARN**（符合预期，不能拿它当修好的证据）。**⑤ 口径铁律**：本条验收**不得**引用 runner verdict；若要让它进红/绿判定，须由用户裁定改 abnormal 分桶口径（见 C8 / V2.0），本层不动 runner。证据：`docs/review/2026-12-07-convn-abnormal6.md` §7、`target/toolbox-tests/`（`probe_convn_empty_matrix_ml.out.txt`、`probe_convn_empty_matrix_tl.before.txt`、`probe_convn_empty_matrix_tl.after.txt`、`convn-emptyfix-diff.txt`、`convn-emptyfix.log`）。2026-12-07 实证 |
 **实测（`which dct -all`）**：首条 `…\R2026a\toolbox\images\images\private\dct.m`，次条 `…\toolbox\signal\signal\dct.m`；`idct` 同构（`…\images\images\private\idct.m` → `…\signal\signal\idct.m`）。**遮蔽的实际含义**：①`private/` 下的函数**只对其父目录（`toolbox\images\images`）内的函数可见**，其他位置调用时按 MATLAB 路径解析规则**不可达**——但 `which -all` 仍把它列在首位，因为它按"文件搜索"报候选，不按"调用是否可达"过滤；②因此**对拍脚本一旦不在 images 目录上下文，`dct` 实际解析到的可能是 `signal` 版**，而做"归属判定"时按首条会把 `dct` 误记成 images 专属；③两版实现不同（images 版以图像处理语义包装），**拿错版本的参照会让数值比对假红/假绿**。**用途**：凡用 `which -all` 首条做归属判定，须同时看：路径是否含 `\private\`、候选是否同一 toolbox、调用方目录上下文。本条**不影响** `docs/review/2026-12-07-nonarity-16-validation-gaps.md` 的归属结论（`dct`/`idct` 两条候选都属 V2.0）。证据：`docs/review/2026-12-07-nonarity-16-evidence/ml_which_nonarity.log`（1,957 B，SHA-256 `041FEEFC55B6BE1B1604024D9D9CF5AA68E42154E3B1BD07B30CFE0D9ACBB419`）。2026-12-07 实证 |

> §K 编号顺延约定：新增从 **K44 起**（K36/K37 空号不回收）。**K48/K49 是待批草案编号，本条避开用 K50**，避免与尚未采纳的草案撞号。

#### K56(b) 归因锁档：`Not enough input arguments.` 一族锁定为「探针上下文现象·未定论」（runtime-lead 2026-12-07 18:1x，Leader 已同意口径降级）

**这是给 K56(b) 的收尾登记，不是新 K 号**（避免与 toolbox 侧编号节奏冲突）。**截至 2026-12-07 18:12，所有能想到的单一变量解释都已被实测否掉，按 Leader 令停止加格子，就地锁定。**

| 观测格 | 调用（关键差异只有一个） | 目录 | 结果 |
|---|---|---|---|
| normal-1 | `simulannealbnd(@tl_testobj_quad2,[0;0],[],[],[])`（**命名** fun） | runner `target\toolbox-tests\tl\` | 过 |
| M8 | 同上原文，改在探针目录 | `.tmp\p2\` | **过闸／未跑完（EXIT=124）**（进到 2000 次迭代） |
| M6 | `simulannealbnd(@(x)(x-1)^2,[0;0],[],[],[])`（**匿名** fun） | `.tmp\p2\` | 挂：`RunMat:NotEnoughInputs` / `Not enough input arguments.` |
| M4/M5/N2 | 匿名 + 标量 `x0` + 空 `lb/ub`（1 或 2 输出） | `.tmp\p2\` | 挂（同一报错） |
| N1 | 匿名 + 标量 `x0` + **非空** `lb,ub` | `.tmp\p2\` | 过闸／未跑完（EXIT=124） |
| M7 | **`fmincon`** 匿名 + 8 个 `[]` 默认值形参 | `.tmp\p2\` | **正常返回** `x=[1;2] fval=0 ef=1` |
| M9 | 自写带默认值 `arguments` 的函数 `myprobe(fun,x0,lb=[],ub=[],options=[])` + 匿名 fun + `[]` | `.tmp\p2\` | **正常**（`nargin 5`，标记 `MYPROBE_CALLED`） |
| M10 | 插桩影子副本（`.tmp\p2\simulannealbnd.m`，**非逐字**：含 fprintf 标记、`maxit 2000→3`）+ 匿名 fun | `.tmp\p2\` | **不再报 `NotEnoughInputs`**；只打出 `SA_M2_ARGS_OK lb_empty=1 …` 后 **EXIT=124** 超时（marker 可见性受重定向 stdout 缓冲影响，**不能据此定位行号**） |

**能得出的最强口径（只有这一条）**：`simulannealbnd` 在匿名 fun 下 4/4 挂、命名 fun 下 2/2 过闸（两处目录一致）——**而 `fmincon` 匿名、自写带默认值函数匿名、以及插桩副本匿名都不挂** ⇒ **不存在单一变量解释**：不是 fun 形态（fmincon 反例）、不是目录（M8 排除）、不是"匿名 fun 传给带默认值 `arguments` 的 .m 函数"这个通用形状（M9 反例）。**机制未定论，本轮不开第三轮**（Leader 2026-12-07 18:05 令）。

**连带作废（勿复活）**：本轮中途提出并已实测推翻的四个判断——①"省略尾参即失败"；②"同级目录有函数副本才成功"（降级为探针上下文）；③"单输出 × 空实参是交集判据"（M5 推翻 `out_count`）；④"匿名 fun 是轴"（M7 推翻）。四次都是**对照实验**推翻推理，没有一次靠推理自我修正。
**影响面**：按④推出的"optimization 里 7 条会判 FAIL"清单已标 `superseded`（`docs/review/2026-12-07-anonfun-impact-candidates.md`），**M=0，不进 `TL-FULL-FROZEN-RERUN` 前置**。

**附一条 runner 事实（与上述推翻无关，长期有效，务必单独引用）**：**`matlab:false` 不保护报错用例**——`tests/toolbox_compare.mjs` 里 `:724 !tl.ok` 分支**早于** `:732 noMatlab/`matlab:false` → SKIP`，所以 normal/boundary 桶里 `matlab:false` 函数只要 TensorLab 报错就走 `:729` **判 FAIL**（`simulannealbnd-boundary-4` 即此）。不要把 `matlab:false` 读成"该函数报错无所谓"。**该判定顺序缺陷的正式落文归 platform-eng-lead（`docs/testing/gates-semantics.md` 侧，Leader 2026-12-07 18:08 已派单）**，本条只作交叉引用，不在本文件展开。

**证据**：`docs/review/2026-12-07-emptyarg-singleout-cells/`（`cell7-anon-vector-empty-M6.*`、`cell_m7-verify.*`、`cell_m8-verify.*`）+ `.tmp\p2\m9.*`、`.tmp\p2\m10.*`、`.tmp\p2\simulannealbnd.m.instrumented-keep`；归因全文 `docs/review/2026-12-07-argdefault-trailing-attribution.md` §8.14–§8.14.2。基线 exe sha256 `20C8F6614EF49DDD50E06783A4C128138061F7AB4048060451ACA69862BFB7DA`（13:28:13）。


### K 附：门禁工具缺口（不属于内核/工具箱能力，但同样会产错证据）

| # | 项 | 现状 | 影响 | 计划 |
|---|---|---|---|---|
| K-GATE-1 | **`tools/gates.sh`（Linux/CI）未同步 `tools/gates.ps1` 的门禁语义** | Windows 侧已具备：`asserts` stage（`-Exe` 必传 + 台账查表 + 行为判据）、**SKIP⇒INCONCLUSIVE(rc=3)** 裁定、**构建闸**（`TL_NO_BUILD=1` / target 锁被占 ⇒ FAIL rc=4）、环境兜底探测与绝对路径回显、raw 去 BOM。**`gates.sh` 一条都没有**。 | CI 侧会以为"跑过门禁"：① 没有 `asserts`，断言恢复过早不会被拦；② 若沿用旧退出码语义，`SKIP` 会被算成非失败 ⇒ **假绿**；③ 没有构建闸，CI 上并发构建会抢锁。 | 本轮不催（Windows 先落地，Leader 2026-12-07 12:34 明确）。下次动 CI 时**先移植语义、再移植 stage**，验收标准：用 `gates.sh` 跑一次"缺 node + `-Stage gui`"必须得 `INCONCLUSIVE`/rc≠0。 |
| K-GATE-2 | **`gates.ps1` 的 `fmt` 未接入构建闸** | `cargo fmt --all -- --check` 实际只跑 rustfmt（读源码、不编、不碰 target 锁），故**故意**不拦。 | 无（记录以免后人误以为漏加）。 | 若将来 `fmt` 改为触发构建，必须一并接入。 |
| K-GATE-3 | **CI 侧尚无人按可机读标记判别「构建闸拒绝」** | `gates.ps1` 已输出 `BUILD-GATE-BLOCKED: <stage>`（行内 rc=4）与 `EXE-REQUIRED: <stage>`（行内 rc=2），且整体退出码只有 0/1/3（见 `testing/gates-semantics.md` §10）。 | 若某 CI 用退出码区分「构建闸告警」与「普通 FAIL」，会一律分不出 ⇒ 一律放行或一律阻塞。 | 接 CI 时按标记 grep，**不要**改退出码语义；标记改名即破坏契约。`gates.sh` 侧两个标记都没有（随 K-GATE-1 一并移植）。 |
| K-GATE-4 | **`asserts` 的 stdout 行内 `rc=` 与 raw 表的 `rc` 列是两个不同的量，却同名 `rc`** | `gates.ps1` L666 `Show-SummaryLine $name $verdict '—' $probeRc` —— stdout 打的是**探针进程退出码**；而 raw 汇总表与整体退出码用的是**判定→rc 映射**（L619–621：FAIL⇒1 / INCONCLUSIVE⇒3 / PASS⇒0）。2026-12-07 14:46 实测：台账树状态含 `UNKNOWN·未验证` ⇒ raw 表 `asserts INCONCLUSIVE … 3`、整体退出码 **3**，但 stdout 行是 `asserts INCONCLUSIVE — rc=1`（探针因 PRINTF-G 未生效而报错）。 | **fail-closed 修复把这个分裂首次暴露**：改前 `INCONCLUSIVE` 只来自「台账无行」，那时探针压根没跑（`$probeRc=0`），两者恰好一致；改后 INC 也会在「探针跑过且报错」时出现，于是 stdout `rc=1` 与整体 `rc=3` 并排，**极易被读成 FAIL(rc=1)**。 | **未擅自改**（改 stdout 字段名属对外输出格式变更，需 Leader 裁）。建议二选一：① stdout 字段改名 `probeRc=`（语义显式）；② stdout 同打 `verdictRc=3 probeRc=1`。任选一项都要配负对照（INC / PASS / FAIL 各一次）并同步 `testing/gates-semantics.md` §8、§10。  **【已修 2026-12-07 14:5x】** 方案②细化落地：stdout 一律 `rc=<判定码> probeRc=<探针码>`，`rc=` 与 raw 表 `rc` 列同名同义；写死不变量「`stdout rc` == `raw rc 列`；非 FAIL 行必须等于进程退出码」，唯一例外是 §10.2 的 `rc=4`/`rc=2` 行内特例（进程仍 1）。脚本内已实现**判定/rc 一致性自检**：越界 ⇒ 打 `GATE-SELFCHECK-FAIL:` 并强制 INCONCLUSIVE(rc=3)。负对照 6 组（PASS/FAIL/注入 PASS+rc=1/未知判定值/真跑 asserts INC/缺 -Exe 特例）见 `testing/gates-semantics.md` §10.6。 |
| K-GATE-5 | **`-RawOut` 写失败时 raw 静默丢失，而 stdout 照出结论**（2026-12-07 14:53 实撞） | 原 `Write-RawNoBom` 直接 `[IO.File]::WriteAllText`，父目录缺失/不可写时**每写一次抛一次异常**，raw 一个字节都没落盘，但汇总与结论仍打到 stdout。实撞记录：`.tmp\rcfix\` 目录当时不存在 ⇒ `N_ASSERTS_INC` 首跑有 stdout 结论、raw 文件不存在。 | **比判定错更危险**：错误判定至少能被质疑，缺失的证据**连被质疑的机会都没有**；直接违反本组「没有落盘 raw 的 gates 结论不得引用」。 | **已修**（2026-12-07 14:5x）：① 父目录缺失自动建；② **写后读回校验**（存在且长度>0）；③ 失败/读回为空 ⇒ `$script:RawSick` ⇒ **强制整体 INCONCLUSIVE(rc=3)** + `RAW-WRITE-FAIL:` 回显。负对照：`-RawOut .tmp\rcfix\BLOCKER.txt\impossible.md`（父"目录"其实是文件）⇒ 打 `RAW-WRITE-FAIL` ×6、阶段行 PASS 但整体 **INCONCLUSIVE / 进程 rc=3**；正常路径回归仍 PASS rc=0。规则见 `testing/gates-semantics.md` §10.6。 |
| K-DOC-1 | **文档引用失效：2 条"引用写错"（已修正）+ 1 条真"未落盘"**（2026-12-07 15:1x 按 Leader 复核更正） | **① 引用写错（已修正，2026-12-07 15:1x）**：`testing/artifact-freeze.md` §6.5 原引 `2026-12-07-lapack-eig-a2-probe-results.md` / `...-lapack-eig-a2-pure-rust-schur-order.md`，**真实文件名不带 `lapack-eig-` 前缀**，是 `docs/review/2026-12-07-a2-probe-results.md`（11,961 B）/ `docs/review/2026-12-07-a2-pure-rust-schur-order.md`（10,934 B），二者**一直存在**；已把 §6.5 两处引用改为真名。**② 真缺失（未落盘·不可复核）**：`docs/review/2026-12-06-gates-v0.8.md` 引 `docs/review/2026-12-06-全量分桶统计-toolbox-lead.md` —— `Test-Path -LiteralPath` 返回 False，`docs/` 下 `*分桶统计*` 零命中 ⇒ 文件确实不存在。 | ① 的严重度：**改一行字**，证据链完整；② 的严重度：**结论保留但不可复核**（两件事不可混为一谈，混谈会让人误判整份证据链）。 | ② 按 Leader 裁定走 (b)：**标「未落盘・不可复核」，结论保留、注明证据缺失**；不自行删结论、不改口径。**方法教训（本节即刻生效）**：报"文件缺失"必须先写清**搜索命令与范围**，并给出按文件名**精确 `Test-Path`** 的正向结果；**没做过 `Test-Path` 的"零命中"不得记为缺失**（本次两条即因「按 `-Depth 1` 找 `PATCHES.md`」+「假设文件名带 `lapack-eig-` 前缀」而误判）。 |
| K-L5-RUN-ECHO | **`run` 路径「非末条」未抑制表达式不回显 `ans`**（2026-12-07 14:4x 定性） | 脚本 `1+1` / `x=5;` / `disp('after')` 在 TL `run` 下只输出 `after`；MATLAB 输出 `ans = 2` + `after`。**单条** `1+1` 两版 exe 均正常回显 ⇒ 条件是"非末条"，不是"run 模式" | 与 MATLAB 输出形态不一致；脚本类证据（含我用过的回显探针）不可直接互校 | 归 **runtime `TL-RUN-EXPR-ECHO`**（改点 `runmat-vm` 编译期 `Discard`/`EmitStackTop` 死路径）；**与 P7 无关**（pre≡post 逐字相同）。台账与 runbook 已按此更正（`exe-ledger` E-1）。 |
| K-DISPLAY-ANS | **数值回显形态差异：MATLAB 块式 vs TL 行内**（2026-12-07 14:38 开单，**待裁**） | MATLAB：`ans =` + **空行** + 右对齐值（`     2`）；TL：行内 `ans = 2` | **唯一受力断言**：`crates/tl-commands/tests/engine_contract.rs:229`（`assert_eq!(lines(..), vec!["ans = 2"])`，行级精确相等）——属 **app-ide-lead 域（tl-commands = L8 门面）**；其余 5 处命中（范围未注明；2026-12-07 复核：全仓**文本命中** 42 处/22 文件（不含 `.bak`，含 `docs/` 叙述 25 处与 `third_party/` 13 处），其中**断言受力点 8 处** = crates 1 + third_party 7，明细见 `docs/review/2026-12-07-display-ans-block-impact.md`）均为弱断言/桩数据/注释，`toolbox_cases/*.json` **0 条**，`toolbox_compare.mjs` 只比 `y=` 值。**该条目的「5 处」为旧计数（范围未注明），如需引用请用 8 处受力点口径。** | **待 `TL-DISPLAY-ANS-BLOCK` 取证**：不改形态 ⇒ 零动作；改形态 ⇒ 由 app-ide **等价替换**（存在 `ans =` 行 + 值行右对齐等于 2）+ 贴前后实测，**单列进人工评审门**；**严禁**改成 `contains("ans")` 式弱化（判反作弊违规）。 |
| K-RUNNER-KNOWN | **runner 缺「用例级 known」机制**（用户裁选项 2，2026-12-07 14:14 开单） | 4 条已裁极点顺序差异（`ss2zp-normal-3` / `tf2zp-normal-1` / `tf2zp-normal-3` / `tf2zp-boundary-5`）目前只能靠报告登记性质，无法进分桶结果 | 不改 runner 就永远显示 FAIL；改分桶又等于"改尺子" | 待 **`TL-RUNNER-CASE-KNOWN`** 落定：机制意图 = 用例级 known + **fail-closed 引用 gaps 编号**（无编号不得判 known）；口径 **KNOWN-CASE ≠ PASS**（不计入通过数）。落定后本行改为引用回填。**【已落地 2026-12-07 15:4x】用例级 KNOWN-CASE 机制上线**，本行引用回填：① 声明形式 `"known": { "<case-id>": { "gap": "K53", "reason": "…" } }`（用例类别 JSON 内，按 id）；② fail-closed 三道闸：gap 必须在 gaps.md 存在且未关闭 + reason 非空非模糊 / 声明必须在白名单内 / 全量运行白名单必须声明齐；**触发时该用例记 FAIL（不静默降级），stdout 打 `KNOWN-DECL-ERROR:`，整体退出码 3（不可判定），`results.json` 与报告照常落盘**；③ 白名单现为 K53 三条（`ss2zp-normal-3`、`tf2zp-normal-1`、`tf2zp-normal-3`）+ K54 一条（`tf2zp-boundary-5`），新增须用户裁；④ 报告分八桶并给「桶相加 = 分母」核算式，另设 KNOWN-CASE 登记表；⑤ **KNOWN-CASE ≠ PASS**，数值差异照旧写进 detail。实测（`--only-fn ss2zp,tf2zp`，同一批数据新旧 runner 各跑一次）：14 例中**仅这 4 条**由 FAIL 转 KNOWN-CASE（8 PASS / 2 WARN 逐条不变），桶和 8+0+2+0+4+0+0+0=14=分母。见 `docs/review/2026-12-07-runner-known-case.md`。 |
| K-RUNNER-SHA | **runner（尺子）sha 已变更：`DDE14800…9775E8` → `97640FDA…94ED41B1`**（2026-12-07 18:4x，用户裁决 A ⇒ `TL-RUNNER-MATLABFALSE-SKIP`） | 本表 K57 行引用 runner `:627-629`、K58 行引用 sha `DDE14800` 与 `:713-717`——**这些是历史值**；现行 runner = `97640FDA208B8F3C4CB9941DB77EBD8498D37121F74D87E9B3943BC594ED41B1`（51,451 B / **964 行** 口径 B），abnormal 桶**未漂移**（仍自 `:713` 起），`!tl.ok` `:724→:740`、原 SKIP `:732→:748`，新增 `matlab:false` 短路 `:736` | 照抄旧行号会指到错分支；照抄旧 sha 会把两把尺子的读数混用 | **唯一登记 = `testing/artifact-freeze.md §6.8`**（含改动位置表 + 转桶实测 88 条 + "上界≠实测"说明）；本表**不逐条改写**旧行（只增不改） |
| P2-CRITERION-UNDECIDABLE | **九项探针 P2 的判据无法区分「良性符号名」与「真实标记」**（2026-12-07 21:21 首次执行 P1–P9 暴露；**待用户裁决**，本行先不指派、不写修法） | 权威原件 `F:\软件开发\TensorLab\.tmp\kfixprintg\accept_printfg\l1_VERDICT.txt`（17 行，21:21:18 落盘）：`P2  class=S  INC  P2 INC (82 hit line(s): cannot separate benign symbol names from real markers)` —— **命中 82 行、未做分类**（工具自报良性符号名与真实标记分不开）；其余 8 门 PASS（P1/P3/P4/P5/P6/P7/P8/P9）；**整体 `VERDICT = INCONCLUSIVE (rc=3)`**，`reason = no FAIL, but undecided: P2`。逐门登记见 `testing/gates-semantics.md §12` | **本次九项门整体不可判（rc=3），不具备放行资格**（按 `testing/gates-semantics.md` §1/§6/§8 未定桶语义处理）。**不得**表述为"基本通过""除 P2 外通过""8/9 通过"一类会被读成 PASS 的说法；`TL-EXE-ACCEPT-PRINTFG` 不得据此写"已验收" | **待用户裁决**：(a) 人工评审 82 行后定案；(b) 维持 INC 不追；(c) 另立单修尺子。**硬线：禁止为让 `VERDICT` 变成 PASS 去调 P2 判据**（P2 的问题是"尺子分不清"；改判据=改尺子=让失败消失）。82 行分类取证由 numeric 侧提供后**原样**呈用户。本行**先不指派、先不开单、不写修法** |
| K59 | **P2 的字符串判据在二进制上无区分力（判据缺陷；**不是**本单是否通过的结论）**（2026-12-07 21:5x，裁决①=A 后登记） | 受验 exe `614F2B43…FEA457` 实测：`Select-String` 得 **82 行**，位级展开 **242 匹配位**，按 origin 归属 **242 = 138 + 65 + 7 + 32**（rustc/stdlib 138 ＝ 近距 132 + 远距弱归属 6；第三方 registry 65 ＝ 62 + 3；**本项目路径 7**；未溯源 32）。**本项目 7 条全部是英文单词 `invariant`**（判据词 `variant` 是它的子串），位于本项目 panic / 错误消息字面量；`fake` 命中 40 条**全部良性**（HDF5 fake-object 机制 38 + GPU/驱动枚举串 1 + 第三方断言消息 1），**值级造假标记（`FAKE` / `fake_return`）0 处**。取证：`docs/review/2026-12-07-exe-accept-printfg/P2-forensics.md`（16,410 B / 110 行 口径 B）。本次裁决：`docs/review/2026-12-07-exe-accept-printfg/ruling-A-p2-human-pass.md`（**2026-12-07 21:55 已落地并独立复算**：**8,957 B / 95 行 口径 B / `5828AD71EA62B1EC4DCEF40E5275535318343B85028825721B68843719B83E18` / mtime `2026-12-07 21:52:36`**） | 该判据对"值级造假"**既不能判有、也不能判无**：① `.text` 命中 0 属正常（字符串常量本就在 `.rdata`/`.data`），**不作无罪证据**；② 约 40 条落在"错误路径会被打印"的诊断模板上——"**会输出给用户**"成立，"**是否真被打印**"用串检**判不了**（方法天花板）。**后果**：单靠 P2 只能得 `INC` ⇒ 整体长期钉在 `INCONCLUSIVE`(rc=3)，且"P2 PASS"这件事会失去证据含义 | 修复方向（**未实施，仅登记**）：① **词界匹配**（`\binvariant\b` 类，排除子串误命中）；② **白名单**（rustc / registry 路径与已知诊断串）；③ **只审本项目路径命中的值级标记**（把 origin 归属纳入判据，替代全局串检）。改判据属**改尺子**，须用户裁决 + 另立单，**不得为让 VERDICT 变 PASS 而改**。**本行登记 = 提高可见性，≠ 降级结论**：`TL-EXE-ACCEPT-PRINTFG` 的放行依据是**已登记的人工裁决**（裁决①=A，机制见 `testing/gates-semantics.md` §13），**不是** P2 判据变有效 |
| K60 | **`TL-EXE-ACCEPT-PRINTFG` 的两项验收测量未采集**（链接阶段耗时 / 内存峰值；2026-12-07 21:55 裁定"不改验收条目、改登记缺口"） | **实测项（照写）**：构建耗时 **30 m 24 s**（`cargo build -p tl-cli` 自报 `Finished "dev" profile … in 30m 24s`）；派生 **`elapsed` = 1,826.9 s**（= `k1_all_done` `21:11:29.983` − `k1_out` `20:41:03.041`，**派生值、非脚本记录**）；exe mtime **`2026-12-07 21:11:12`**；`format.rs` **`5278034E29A94B6611CB19B0AA18B84640D71A1A26654BD9ECEC6DCF9B1A00A4`（49,053 B，本轮未改）**。**未采集项**：链接阶段耗时 = **`not-captured`**；内存峰值（RSS）= **`not-captured`** | 两项本轮**取不到真值**：build3 发令口径为**零环境变量、不插探针、不额外起进程**，构建期间无法采集 RSS 峰值，也没有给链接阶段单独计时。**后果**：验收正文第 5 条**未满足**；该 exe 的"链接耗时 / 内存峰值"两栏在任何报告中**只能写 `not-captured`**，不得留空（留空会被读成"正常"） | **解除条件**：**需单独安排一次带 RSS 采样的受控构建**才能取得真值（单独窗口 + 显式采样，不与本轮混算）。**禁止项**：**不得用历史 13 GB 读数代填**（不同树、不同构建、不同测量口径）。**不改任务正文第 5 条**——改验收条目让缺口消失＝改尺子，禁止；本行只登记缺口 |
| K-MCP-WARN-PREFIX | **MCP 出口告警前缀 `WARNING: `（全大写）与 CLI、与 MATLAB 三方不一致**（2026-12-08 20:00 定性：**登记、不判缺陷、不开修**，理由见「影响面」末两条边界） | **现象（三出口三形态，均为实测）**：① **MCP**：`WARNING: <msg>`（**全大写**），且**只**出现在 `tools/call` 返回的工具文本里，实现 `apps\tl-mcp-server\src\main.rs:185-187`（`out.push_str(&format!("WARNING: {}\n", w.message))`）；② **CLI**：`Warning: <msg>`（**小写**，带尾随空格），**且有两条来源**——stdout 侧来自内核控制台条目（`StreamEntryPayload::Output`），stderr 侧来自 `report.warnings` 的 `eprintln!("Warning: {}", w.message)`（`apps\tl-cli\src\main.rs:500-502`）；③ **MATLAB R2026a（本机 zh-CN）**：`警告: <msg>`（**本地化前缀，根本没有 `Warning: ` 这个字面量**），整条被 `[` + `0x08` + 文本 + `]` + `0x08` + 空格 + `CRLF` 包裹，**走 stdout、stderr 0 B**。**证据**：引用行号的两个文件身份 = `apps\tl-mcp-server\src\main.rs`（12,075 B，sha256 `1f6b8b43dffa0bfcc8bda095946eb99b415b7d1e969c5e7ab4889cabfb97c703`）、`apps\tl-cli\src\main.rs`（20,934 B，sha256 `ad39e590a5045669f241498bb0a77156fa0ee704543002aa3db7cf85f6e76a5a`）；取证正文 `docs\review\2026-12-08-warning-capital-source.md`（12,753 B）：MCP 侧 `w1-only`（脚本无 `fprintf`）**同样出现**大写 `WARNING:` ⇒ **与 printf / 无尾换行改动无因果**；CLI 的 run 与 REPL 两流**零出现**；MCP 进程 stderr **全 0 B**（sha256 `E3B0C442…B7852B855`）；双 warning ⇒ **恰 2 行**、0 warning ⇒ **0 行**；MATLAB 物证 27 B = `613D315B08E8ADA6E5918A3A207761726E5F686572655D08200D0A`（sha256 `6F3F6C9E810AF70B1BF07DF26743D44F6782A3B8B57895B865378D06AA0FDE8A`），同名 stderr 0 B。 | **影响面**：同一条警告，MCP 客户端看到 `WARNING:`（大写、无括号、无本地化）、CLI 用户看到 `Warning:`（小写、且 stdout/stderr 两路都出现）、MATLAB 用户看到 `警告:`（本地化 + 退格擦除方块包裹）——**三方不一致**。两条必须写清的边界：① **MATLAB 没有 MCP 通道 ⇒ `WARNING:` 无对照物、不可对拍**，这正是本单"不判缺陷、不开修"的理由，**不等于"已确认 MCP 形态正确"**；② 前缀大小写与流向的差异属**通道设计差异**，不是数值/语义差异，**不得**据此推断任何计算结果不同。与 `TL-WARNING-EVENT-JOIN` **互相独立**：那条管的是「warning 与无尾换行输出之间是否插分隔符」（已裁：MATLAB 同处拼接、不插），本条只管**前缀字面量与本地化**。 | **承接方式**：下一版本处理（**本单只登记、不改实现**——`.rs` 一个字未动、未构建、未碰 target）。候选方向**均未实施、未排序、须用户裁**：① 统一为小写 `Warning: `；② 保留大小写差异但在 `docs/mcp.md` 显式声明为**通道约定**并写明理由；③ 对齐 MATLAB 本地化形态（成本最高，且 MCP 侧无对照物、判据无法闭环）。三者任一都会改出口文本 = 触及 `docs/mcp.md` 契约与 IPC payload v0.1 的对外形态，**须升版本 + CHANGELOG**。 | **判据（fail-closed）**：对 **MCP `tools/call` 返回文本**判定——**出现全大写 `WARNING:` 即判「与 CLI/MATLAB 不一致」**。因本条未修，该判据**现在必然命中（预期红，不是新缺陷，也不构成"本批回归"）**。限定范围：只判 MCP 工具返回文本；本仓库源码/测试内出现该字面量属实现，不计入。**不得**把「CLI 侧零出现」当断言用（单个零结果无信息量），也**不得**以本条已登记为由把该判据当 PASS。 |

> 门禁语义与实验铁律的权威说明见 [testing/gates-semantics.md](testing/gates-semantics.md)；二进制身份台账见 [testing/exe-ledger.md](testing/exe-ledger.md)；历史 raw 勘误索引见 [review/2026-12-07-gates-raw-errata.md](review/2026-12-07-gates-raw-errata.md)。

### E-0. K-GATE-1 补：`gates.sh` 的缺陷行号、补丁内容与「本机改不了」的证据（2026-12-07 13:3x）
`tools/gates.sh` 不只是"少几个 stage"，**它今天仍在产出假绿**，位置可指到行：

| 位置 | 现状 | 问题 |
|---|---|---|
| `tools/gates.sh` L403-409 | `case "$row" in *"\|FAIL\|"*) rc=1 ;; esac` | **只有 `FAIL` 会置 rc=1**；`BLOCKED`、`SKIP`、任何未知判定全都落进"非失败" ⇒ 整体 rc=0 |
| `tools/gates.sh` L29 | 文件头注释写「退出码：全部 PASS → 0；任一 FAIL → 1；**仅 INFO/SKIP → 0**」 | 把错误策略**书面化**成设计意图，后人照抄会更难拆 |
| `tools/gates.sh` L128-141 | `stage_blocked()` 向 SUMMARY 追加 `BLOCKED` | 产出的判定值不在计数集合里 |
| `tools/gates.sh` L112-127 | `skip_gate()` 追加 `SKIP`（默认值） | 同上 |

**12-03 那桩历史假绿就是这个文件、这几行产生的**（`P0A-gates-raw.md` RUN `20261203T141546Z-12238`，5 × `BLOCKED` ⇒ rc=0；反向索引见 `review/2026-12-07-gates-raw-errata.md`）。

**需要的最小补丁（未执行）**：① L403-409 改为「`FAIL`⇒1；存在 `SKIP`/`BLOCKED`/未知值⇒3；否则 0」；② L29 注释同步；③ 汇总表加 `SKIP` 计数列与点名行；④ `skip_gate` 的 `BLOCKED` 取值纳入未定桶。语义与 `tools/gates.ps1` 现行实现完全同构（ps1 已用 `-SelfTest` 实跑 S1–S4 验证，见 `testing/gates-semantics.md` §6）。

**为什么本轮没直接改**：本机**没有可用的 bash**——`C:\Windows\System32\bash.exe -c 'echo ok'` 实测报
`WSL (11 - Relay) ERROR: CreateProcessCommon:881: execvpe(/bin/bash) failed: No such file or directory`。
改 shell 却连 `bash -n` 都跑不了，等于交一份没测过的修复书；按本轮"证据优先"口径，**只登记补丁、不落盘未验证改动**。需要在有 bash 的环境（CI 或用户机 WSL）执行并附 `bash -n` + 一次 `缺 node + -Stage gui` 的实跑原文。

## E. 语义层面的注意点

| # | 项 | 说明 |
|---|---|---|
| E1 | 字符串拼接不能用 `+` | `+` 对 char 做**数值加法**（实测 `'a'+'b'` → `195`，与 MATLAB 一致），拼接用 `strcat` |
| E2 | 回显格式由内核决定 | 内核 console streams 是回显的权威来源；`display_events` 仅在本次执行**无 console 输出**时兜底匿名值（避免 `x = 42` 后多一行 `42`）。`format` 由内核实现，宿主不可调整；`format short g;` 写成带分号的复合语句会报语法错（`format` 只接受一个参数） |
| E3 | 图窗 payload 不可 round-trip | 剥离 `*_source` 后无法 `import_figure_scene`（见 ADR-007） |
| E4 | `magic(4)` 奇异 | 与真 MATLAB 一致（实测 `inv(magic(4))` 报 `matrix is singular to working precision`）；demo 因此用 `magic(5)` |
| E5 | `help` 依赖宿主拦截 | 内核**未定义** `help`：绕过 `tl-commands` 直接执行 `help('x')` 得到 `Undefined function: help`（不是栈溢出）；文档必须经宿主 `help_topic` 提供 |

## F. 关闭记录

（每关闭一条，从上面移到此处并注明版本）

| # | 关闭于 | 说明 |
|---|---|---|
| B3 | v0.3-dev | JIT 在宿主层暴露：`Engine::with_jit(false)`、`Engine::kernel_stats()`（jit_compiled / interpreter_fallback / osr / vectorized_regions）与 `tensorlab bench --no-jit` |
| B7 | v0.2.1（2026-10-18） | Windows MSI（84.41 MiB）+ 便携 ZIP 已发行，见 [releases/v0.2.1.md](releases/v0.2.1.md)；打包脚本见 [packaging/](../packaging/) |
| C1 | v0.2 | 桌面端 UI 自动化：`gui_smoke.mjs`（Node + 无头 Edge + CDP，断言条数以脚本输出为准：高亮、About/F1/Escape、Run 输出/变量表/SVG、图窗结构、REPL、历史、错误样式、右键复制、`Ctrl+L`、`clearConsole`），经 `src-tauri/tests/gui_smoke.rs` 接入 `cargo test` |
| C3 | v0.3-dev | 性能基准：`tensorlab bench`（10+5 协议）、`bench/matlab_bench.m`、`jit_tiering.rs` canary 与 [jit-benchmarks.md](jit-benchmarks.md) |
| K5 | v0.3-dev（2026-10-17） | 「无 struct」结论错误：`struct()` 构造、字段读写、动态字段、`getfield`/`setfield`/`fieldnames`/`isfield`、`struct('f',{...})` 数组均实测可用。已交付 `strel`/`bwconncomp`/`regionprops` 并接入形态学函数；残留限制见 K18 |
| K15 | v0.3-dev（2026-10-17） | **工具箱函数内的匿名闭包丢环境**已不复现：分离 helper / 同文件局部 helper 均正常（解 ≈ `[1.90909, 1]`）；canary `k15_closure_keeps_captured_environment` 防回退；坑 27 |
| K17 | v0.3-dev | **标量归约/单根返回差异已对齐 MATLAB**：`max([1 5 3])` 返回 `1x1` 标量；`roots([1 -2])` 返回 `1x1`，`p(1)` 可用；canary `k17_scalar_reduction_and_single_root_are_matlab_compatible` 防回退；坑 29 |
| K52-printf | v0.3-dev（2026-12-07） | **`sprintf`/`fprintf` 格式化族已对齐 MATLAB R2026a**（`%g` 尾点与去零、`%e` 指数符号/两位、复数 × 数值 conversion 取实部、整数 conversion 退化规则）：实现 `third_party/runmat/runmat-runtime/src/builtins/common/format.rs`（`5278034E…B1A00A4`），补丁登记 `third_party/runmat/PATCHES.md` **P11**，canary `crates/tl-kernel/tests/printf_format_g.rs`（10 test）。真值 33 格见 `docs/review/2026-12-07-K52-printf-format-g-evidence/ml_integer_degeneracy.md`。**验证状态**：`cargo test -p tl-kernel` 5 个 target ⇒ 35 passed / 1 failed / 1 ignored，唯一红是 **canary 断言自身多写 1 个尾空格**（`wl10_2d`，MATLAB 两次实跑均 10 字符，实现与 MATLAB 逐字节一致），修法为改断言（待用户门批准），见 `docs/review/2026-12-07-printf-g-failure.md`。**注意**：本行与编号 K52 的 `dct`/`idct` private 遮蔽条目**不是同一件事**，格式化族在正文中以「K52-printf」引用，避免与 K52 撞号 |
| 取消盲区 | v0.3-dev（2026-12-07） | **「单语句空体恒真循环（`while true; end`）不响应中断」当前不复现**：原上报方（L8 app-ide-lead）已撤回，根因是其探测窗口命中的**旧 exe 被后续构建覆盖**（无法回溯哈希，属取证缺陷）。双方条件对齐后四种形状——单语句空体 while、`while true; x=1; end`、前置语句 + 空体 while、`for i=1:1e12; end`——全部在置位后 **< 2s** 自取消（CLI 端 `exit 124` + `[VM ~300–500 ms]` + `Execution cancelled by user`）。内核侧回归用例 `cancel_single_statement_empty_while_true` 系列（`cargo test -p tl-kernel --test cancel_single_statement_loop`，**4/4 pass**，内置 6s 测试看门狗、反向对照可失败）防回退；真实遗留问题在 L8 侧**硬看门狗宽限 2s→5s**（并发争抢时会抢在协作式取消前退出，已由 app-ide-lead 修并写进 docs/cli.md）；坑 32 |

> **索引（非缺陷，禁止当缺陷修回去）**：① **整数 conversion 退化规则 = MATLAB 实测行为、已对齐**，真值表 33 格与规则见 `docs/review/2026-12-07-K52-printf-format-g-evidence/ml_integer_degeneracy.md` §1（规则）/§2（逐格原文）；② **`%b` 是 TensorLab 扩展项**：MATLAB R2026a 无 binary conversion，`sprintf('%b',1+2i)` / `sprintf('%b',2i)` 均返回**空串**（同文件 §2 表 `B_1p2i` / `B_2i`）⇒ **不得把"TL 支持 `%b`"登记为差异，也不得为对齐 MATLAB 而删掉 `%b`**（删扩展属产品决策，非对齐修复）。

## G. 2026-12-09 追加登记（TL-GAP-ADDPREF-PERSIST）

> 本节为**纯追加**（不改上方任何一行）：只登记实测到的行为差异、影响面与复现格。
> **不预判判据怎么改**（是否归 KNOWN-CASE、是否改用例），**也不声明已修复**——判据由用户裁。
> 上方 §B 的 **B12**（`addpref`/`ispref`/`rmpref` 偏好不跨进程持久化）是同一件事的另一次独立取证（`docs/review/2026-12-08-rerun-10fail-triage/`，P5B/P6 探针）。本节是**第二套独立证据**：真值用 `bin\win64\MATLAB.exe -batch` 两进程序列自取，TL 侧用 22:06 冻结产物，两处互为旁证、互不替代。

### G1. 两进程真值（单进程内两侧都「对」，只有跨进程才暴露）

每一步都是**一次独立进程**。MATLAB 侧命令：`"D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" -batch "mlproc('<mode>')"`；TL 侧：`tensorlab-v2final-C6BAF980-20261208-220605.exe run <case.m>`（180,750,848 B / 2026-12-08 22:06:05.311 / `C6BAF9809B468271FF43868B8CEC6C66D0B9D068C38F516868F33F310CCDDAAD`），cwd 固定 `.tmp\addpref\work`。MATLAB 版本 `26.1.0.3203278 (R2026a)`，全部步骤 exit 0、stderr 0 B。

| # | 动作（每次都是新进程） | MATLAB R2026a 实测 | TensorLab（C6BAF980）实测 |
|---|---|---|---|
| 1 | 清态：`rmpref('tlverify')` | `RM_ERR MATLAB:rmpref:GroupMustExist`（本来就无此 group） | `Error (line 1): Undefined function: rmpref`，**exit 1** —— TL 无 `rmpref` |
| 2 | `ispref('tlverify','mykey')` | `0` | `0` |
| 3 | **同一进程**内 `addpref` → `ispref` → `getpref` | `SAME_ISPREF 1` / `SAME_GETPREF abc` | `1` / `abc` |
| 4 | **新进程** `ispref('tlverify','mykey')` | **`1`** | **`0`** ← 缺口所在 |
| 5 | **新进程** `getpref('tlverify','mykey')` | `GETPREF abc` | `Error (line 1): getpref: preference 'tlverify/mykey' does not exist`，**exit 1** |
| 6 | **新进程**再次 `addpref` 同一 group/key | `ADD2_ERR MATLAB:addpref:PreferenceAlreadyExists` | `ADD2_OK`，exit 0（静默成功） |
| 7 | 清理 `rmpref('tlverify')` → 再 `ispref` | `RM_OK` → `ISPREF 0` | `Undefined function: rmpref` → `0` |

第 3 行与第 4 行的对照是本条的**全部要害**：两侧在**同一进程内行为一致**（都能 add 后立刻读到），差异只在「进程退出后状态还在不在」。因此任何单进程内自测都会得出「无差异」的错误结论。

### G2. 差异定性（四处，前一处是根，后三处是它的连坐）

1. **落盘位置（根）**：MATLAB 实测 `prefdir` = `C:\Users\admin\AppData\Roaming\MathWorks\MATLAB\R2026a`（`ml_dir.stdout.bin` 原文），偏好是**磁盘状态**、进程退出后仍在；TensorLab 只在进程内存里，进程一退出即丢。
2. **重复 `addpref`**：MATLAB 因为「已经存在」而报 `MATLAB:addpref:PreferenceAlreadyExists`；TensorLab 每次都当新键写入并 exit 0。⇒ 同一脚本在 MATLAB 上**不可重复运行**（第二次会红），在 TensorLab 上可以。这是第 1 条的直接后果，不是独立缺陷。
3. **`getpref` 取缺失键**：两侧都报错，但**标识与文案都不同**——MATLAB `MATLAB:getpref:GroupDoesNotExist`（`ml_getpref_missing.stdout.bin`），TensorLab `getpref: preference 'tlverify/mykey' does not exist`。
4. **`rmpref` 缺失**：TensorLab 侧 `rmpref` 是 `Undefined function`，不是「有不持久化的版本」，而是**没有这个函数**。

### G3. 影响面

- 依赖「上次运行留下的偏好」的脚本：MATLAB 上第二次运行看到的是**上次的值**，TensorLab 上每次都是初始状态 ⇒ 同一脚本两侧结果可以不同，且**差异表现为「某次运行才出现」**，很难在单次回归里看出来。
- 任何以 `addpref` 幂等为前提的清理/初始化流程：TensorLab 不报错、MATLAB 报错，两侧退出码不同。
- 工具箱用例侧：把这类用例放进对拍集，**MATLAB 侧第一次跑通、第二次跑红**（副作用留在用户 `prefdir`），属于「用例自身不可重复」，不是实现回归。
- 注意边界：本差异**只影响跨进程**。同一进程内 `addpref`/`ispref`/`getpref` 两侧一致（G1 第 3 行），因此不能拿「单进程里能读到」当作本条不存在。

### G4. 复现格（最小可复跑，全部命令 ASCII、不依赖中文路径）

```text
# MATLAB 侧（每行都是一次独立进程；-batch 参数里不要放中文路径）
"D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" -batch "mlproc('rm')"        # 清态（无 group 时报 GroupMustExist）
"D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" -batch "mlproc('ispref')"    # 期望 0
"D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" -batch "mlproc('same')"      # 同进程：SAME_ISPREF 1 / SAME_GETPREF abc
"D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" -batch "mlproc('ispref')"    # 新进程：1  ← 持久化
"D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" -batch "mlproc('add2')"      # PreferenceAlreadyExists
"D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" -batch "mlproc('rm')"        # 清理

# TensorLab 侧（同样每行一次独立进程）
<exe> run cases\tl_ispref.m       # 0
<exe> run cases\tl_sameproc.m     # 1 / abc（同进程一致）
<exe> run cases\tl_ispref.m       # 0  ← 新进程丢了
<exe> run cases\tl_getpref.m      # Error: preference ... does not exist，exit 1
<exe> run cases\tl_add2.m         # ADD2_OK，exit 0（MATLAB 在同行会报错）
<exe> run cases\tl_rmpref.m       # Undefined function: rmpref，exit 1
```

证据目录：`.tmp\addpref\`（`mlproc.m` / `cases\tl_*.m` / `runall.ps1` / `out\*.stdout.bin` / `out\*.stderr.bin` / `manifest.tsv`）。TL 侧 stderr 里的 `[VM xx.x ms]` 是易变的诊断行，不参与判据。
## H. 2026-12-09 判据缺陷登记（判据基准绑定了错误实现的残差）

> 本节为**纯追加**（不改上方任何一行）。登记对象是**判据缺陷（尺子的问题）**，不是实现缺陷；**不声明任何修复**，也不预判修法。
> 编号用 `D-` 前缀单列「判据缺陷」族，**不占 K 数字位**（K1…K60 继续留给行为缺口）。理由：判据缺陷的承接口径、fail-closed 判据、责任人（改尺子须用户批）与行为缺口不同，混编后"该由谁修"读不出来；命名式编号在本表已有先例（K-GATE-1..5 / K-DOC-1 / K-L5-RUN-ECHO / K-DISPLAY-ANS / K-RUNNER-SHA / K-MCP-WARN-PREFIX）。
> 本节登记由 `TL-BOARD-ARTIFACT-RECONCILE`（对账期间）按 Leader 01:52 指令落盘；`gaps.md` 自此**单一写入者 = platform-eng-lead**，其他成员只提供材料。

### H1. `D-CRIT-BASELINE-WRONG-IMPL` —— 反作弊阈值 `0.1` 是按错误实现的残差校准的

| 列 | 内容 |
|---|---|
| **现象** | `crates\tl-commands\tests\adversarial.rs` 的反作弊断言把「两个不同调用的结果必须相差 **> 0.1**」写死，而 0.1 是照**错误实现**的实测差值（0.18732）留余量定的。实现一旦按 MATLAB 对齐，差值降到 **0.09662 < 0.1**，断言立刻假红 ⇒ **把「改对了」判成「改坏了」**。方向性错误：修对即判红，比漏测更危险。 |
| **位置**（对下列三元组有效） | 文件 `crates\tl-commands\tests\adversarial.rs` = 33,837 B / 口径B **896** 行 / LF 896 / CR 0 / `0D5BF70F49383C3D3A55D4BC3585A874DBA83F87D8DBC74A9918CC89409CFFD1`。<br>① 断言本体：`anti_cheat_two_inputs_change_outputs`（`:751` 起），两格输入 `:859` `h=freqs([1],[1 1],1)` 与 `:863` `h=freqs([2],[1 2],1)`，断言 `:867-868` `(nums(&a)[0]-nums(&b)[0]).abs() > 0.1, "freqs must depend on the system"`。<br>② 同源期望值：`signal_degenerate_and_anti_cheat_cases`（`:629` 起）`:672` `close(v[1], 0.70711, 1e-5, "freqs w=1")`、`:673` `close(v[2], 0.89443, 1e-5, "freqs second system")` —— 这两个数正是 **w=1 语义（旧行为）**的值。 |
| **最小复现** | 真值（MATLAB R2026a，标量第三参 = **点数 N**，N=1 ⇒ w=10）：<br>`[h,w]=freqs([1],[1 1],1); abs(h)` ⇒ `0.099503719020998915`（= 1/√101，逐位）；<br>`[h,w]=freqs([2],[1 2],1); abs(h)` ⇒ `0.19611613513818402`；<br>⇒ 正确实现下两格差值 `|0.1961161−0.0995037| = 0.0966124…` **< 0.1 ⇒ 断言必红**。<br>TL 侧同两格（当前实现，已与真值一致）：`h=freqs([1],[1 1],1); fprintf('%.17g\n',abs(h));` ⇒ `0.09950…`，`h=freqs([2],[1 2],1); …` ⇒ `0.19612…`。<br>旧（错误）实现 w=1 语义：`0.70711` / `0.89443`，差值 `0.18732` **> 0.1 ⇒ 通过**。 |
| **证据出处** | 真值：`.tmp\triage\matlab-truth\2026-12-08-adv4-matlab-truth.md`（10,606 B / 219 行(B) / `80A642A04260FE2BA626FDB42312399DE28FB926E0A29E93C0277C06F0730A87`），两格逐位真值 + 同会话自算 2/√104=0.19611613513818404；<br>TL 实测与断言/实现分歧定性：`.tmp\triage\exe4\2026-12-08-adv4-attribution-REPORT.md`（17,051 B / 247 行(B) / `D5C62962F142A8C9FB39DEE8641CFAC9F87F8EE872BAD19D5A7D2B452410C87E`）§核心结论 4（「断言按频率语义 w=1 期望 0.89443」）与 §5（同源判定）。 |
| **一处措辞更正（按实测写，不照抄）** | Leader 01:52 的原文把两数对调成「错误实现差 `0.09662`、正确实现差 `0.18732`」。按上表逐位数值，方向相反：**错误实现（w=1）差 0.18732；正确实现（N 语义）差 0.09662**。本条目按实测方向登记；若 Leader 另有依据请指出，本节不擅自改动其口径之外的内容。 |
| **影响面** | ① freqs 标量第三参语义一旦按 MATLAB 对齐落地，本文件**两处**同时红（`:867` 的 `>0.1` 与 `:673` 的 `0.89443`）；② 这类「阈值/期望值取自被测实现自身运行结果、无独立出处」的断言，会使"修对=判红"，且红/绿与实现正确性**反相关**；③ 同族另有 **5 条待普查**，不在本节范围（普查交 `TL-TESTS-WRONG-BASELINE-SWEEP`，owner = app-ide；本节只登记本条第 1 例，**不产出普查结论**）。 |
| **承接方式** | **登记 ≠ 修复**。本节只登记，未改断言、未改 runner、未改实现（改尺子须用户本人批）。普查与逐条定级由 `TL-TESTS-WRONG-BASELINE-SWEEP` 承接；本条的最终处置（改阈值 / 改期望值 / 改为与真值对比）由用户裁。 |
| **判据（fail-closed）** | 凡形如「两个不同输入的结果必须相差 ≥ X」或「某格必须等于 Y」的反作弊断言，其 X / Y 必须能追溯到 **MATLAB R2026a 真值**或与本缺陷无关的独立来源（并附三元组）；**凡取自被测实现自身运行结果且无独立出处者，一律判 INCONCLUSIVE**，不得据此断言"修复无效"或"回归"。本条在该规则下当前状态 = `INCONCLUSIVE·判据待改`（不是 PASS，也不是 FAIL）。 |

### H2. 同族：`adversarial.rs:673` 的期望值取的是 w=1 值（**实现对、用例错**）

- **位置**：`crates\tl-commands\tests\adversarial.rs:673`，`close(v[2], 0.89443, 1e-5, "freqs second system")`。
- **`0.89443` 的来历**：`2/√(1+4) = 0.89442719`，即「标量第三实参当作频率 1 rad/s」语义下的值（w=1，旧行为）。
- **R2026a 真值**（`ML_FREQS_ARGFORM.out.txt`，`57CE737F…B0CC5E0`）：`numel(第三实参)==1 ⇒ 点数 N=1 ⇒ w = logspace(0.01,10,1) = 10`，`|h| = 0.1961161351`。
- **判定**：TL 当前给 `0.19612`，与 MATLAB **逐位一致** ⇒ **实现正确、用例期望错误**。本条目**不改用例**（属用户裁决项 ①），只登记。
- **与 H1 的关系**：两条同源于「freqs 标量第三参」这一个语义分歧，但缺陷面不同——H1 是**阈值**（`>0.1`）按错误实现残差校准，本条是**期望值**取了错误语义的绝对值；故分列，不合并。
- **本条状态**：`用例期望错误 · 待用户裁决`（不是实现缺陷，也不是判据缺陷）。

**措辞精化（2026-12-09）**：H 节标题「绑定了错误实现的残差」为初稿旧签，**作废**。经 `adversarial.rs:858-869` 逐行核对与实跑（`panicked at adversarial.rs:866:5: freqs must depend on the system`，`docs\review\2026-12-09-tree-red-triage\raw\ADV_ANTICHEAT_858_869.out.txt` 457 B / LF 15 / CR 0 / `81A094E9085B25164C60DAC8B238BDB3A937ADBC916207AA689EC3C2E1C18F78`），精确表述为「**判别力绑定在 freqs 的标量解释上**」——改「标量=频率」它绿、改「标量=点数」它红；它测的是**语义选择**，不是"是否依赖系统"。（路径按现盘实测写全：该文件在 `docs\review\2026-12-09-tree-red-triage\raw\` 下；Leader 原文简写为 `raw\ADV_…`，按项目根拼接不存在。）

### H3. kalman 用例内 P 与 L 期望值不同源（疑似桶②）

- 位置：`crates\tl-commands\tests\adversarial.rs` kalman 2×2 用例（断言本体 `:286-295`；`:294` `close(v[0], 0.4019, 1e-3, "kalman 2x2 L11")`、`:295` `close(v[1], 0.6720, 1e-3, "kalman 2x2 P11")`），`L11` 期望 `0.4019`，同一用例 `P` 期望 `0.6720`。
- **事实**：同用例内 **P 期望取连续 ARE 真值**（`P11=0.6719633404`），**L 期望取当前实现输出**（`L11=0.4019007619`，与 `P11/(P11+R)` 差 `0`）。
- **真值取得方式**：连续型真值**用等价式取得**（状态噪声注入增广对象 + 独立 `care` 互证）；字面调用 `kalman(S,eye(2),1)` 在 MATLAB **非法**（`QN` 最多 1 行），**不构成同形对拍**。
- **离散形态已自灭**：`SYS_Ts=0`；若按离散读，`P11` 会是 `1.2386948174`(Ts=1) 或 `1.6273099766`(Ts=0.1)，与同用例 `:295` 的 `0.6720` 直接矛盾。
- **影响**：该断言"通过"用的是实现自身输出 ⇒ 增益公式一旦改对，此断言转红；**与 H1 同型（通过 ⇔ 实现错误），但成因不同**（H1 是阈值，H3 是期望值取自实现）。
- **实现侧线索，不构成结论**：当前 kalman 为混合公式——P 走连续 ARE，增益分母用 `(CPC'+R)`。
- **出处**：`docs\review\2026-12-09-bare-decimal-provenance\REPORT.md` §8（18,777 B / LF 304 / `D2380199…44085`）。
- **未定性**：P 与 L 应否统一公式属实现语义，交 L7 取证；**本条不声明修复**。

## I. 2026-12-09 K13 目录级函数绑定错绑（L2）缺口登记

> **纯追加节**，不改上方任何一行。
> **写入者说明（例外）**：本节由 `numeric-core-lead` 按 Leader 特批写入（本文件自 2026-12-09 起「单一写入者 = platform-eng-lead」），platform-eng-lead **只核不改**。
> **责任层**：L2（RunMat 嵌入面）。L7 侧拆分/改名只是**缓解**，**不得**据以称「K13 已解决」。
> **登记 ≠ 修复**：本节的每一条都处于 **fail-closed**（未修），任何「已解决/已通过」的结论不能引用本节，只能引用修复单 + 行为证据。
> 一手报告：`docs\review\2026-12-08-k13-dir-func-binding\REPORT.md` §15（含 §15.9 / §15.9.1），明细 `k13-g1-samename.md` §1–§16。

### I.1 缺口头（六条，全部未修）

| 编号 | 缺口 | 实测现象（数值为冻结 exe 实跑） | 证据 | 状态 / 承接 |
|---|---|---|---|---|
| **K13-U1** | 跨目录同名不同体静默错绑 | `proj\fnA.m`(`x+100`) 与 `addpath` 引入的 `sub\fnA.m`(`x+200`)，句柄经 `feval`/`cellfun`/直调均得 `203`（= 错单元那个体），MATLAB 语义应为 `103` | `.tmp\k13\g1\`（`G1_DIRECT/G1_FEVAL/G1_CELLFUN 203`，对照 `CTL_Y 103`，`EXIT=0`）；`k13-g1-samename.md` §1–§4 | **未修** · 归 `TL-K13-D-UNIT-ID`（需用户批） |
| **K13-U2** | `feval` / `cellfun` 路径的同一错绑 | 同上三形态全 `203`（不是单一路径问题） | 同上 | **未修** · 归 `TL-K13-D-UNIT-ID` |
| **K13-U3** | 同目录同名不同体 | `fnA.m`(`x+100`) + `zb_dup.m`(声明名 `fnA`，`x+500`) ⇒ TL `503`；MATLAB `103` | `.tmp\k13\g1b\`（`G1B_DIRECT/G1B_FEVAL 503`）；`.tmp\k13\g5\`（MATLAB `103`，stdout 248 B / `149313D519EF765F1921AFDB91837F15B30A23BC47C3024753E48ADA6D2A4F12`） | **未修** · 见 I.2（G5 已分层立单） |
| **K13-U4** | **84 B 异名撞位组** | 句柄语义落到 `callee=intlinprog` 一类**异名**函数，输出 `84 B`（NotEnoughInputs 形态）——与 G1 同级 fail-closed；**不得以「名字校验路线本可拦」为由不登记**（该路线已被 Leader 裁决不采纳） | `.tmp\k13\s3\calibration_*.tsv` 13 格中该格；`S3-findings.md` | **未修** · 归 `TL-K13-D-UNIT-ID` |
| **K13-U5** | 伪名污染：`anonymous#<n>` 跨单元**不唯一** | 编译期计数器，`unit=1` 与 `unit=2` 都出现 `anonymous#2`；`src=1`（命名函数为 `src=2`） | `.tmp\k13\g2\out_dump\`（`TABLE unit=1 slot=4 func=anonymous#2 src=1`）；`k13-g1-samename.md` §11 | **未修** · 归属 `TL-K13-D-UNIT-ID`（伪名保留，不删） |
| **K13-U6** | **G5：文件名 ≠ 函数名时 local function 被外部调到** | MATLAB：`which('fnA')`=空、`fnA(3)`=`MATLAB:UndefinedFunction`、`zb_dup(3)`=`503`；TL：`fnA(3)`=`503` | `.tmp\k13\g5b\`（`mlb_stdout.txt` 288 B / `4E9A178A2CC774E6EABFC4E3E8694B9B9BA866F93A823ED8A42DEA2DA7A63B11`）；`k13-g1-samename.md` §16.4；`REPORT.md` §15.9.1 | **缺陷 · 根因已分层 · 已立单 `TL-L2-FILENAME-FUNC-VISIBILITY`**（与 D 解耦） |

### I.2 G5 根因分层（a/b 双侧实测，结论已定）

- **实验 a**（只有 `fnA.m`）：MATLAB `103` = TL `103` ⇒ 单文件场景**无缺陷**（排除「只剩一个文件也坏」）。
- **实验 b**（只有 `zb_dup.m`：主函数 `fnB` + 文件内 local `fnA`）：MATLAB `which('fnA')`=空、`fnA(3)`=**`UndefinedFunction`**、`zb_dup(3)`=`503`；TL `fnA(3)`=**`503`** ⇒ **TL 缺「文件名=函数名」可见性规则**（根因 ii **成立**）。
- **分层判定**：**ii 是必要条件**（实现可见性规则后，`zb_dup.m` 的 local `fnA` 不进可见函数表 ⇒ G5 原格应返 `103` ⇒ 缺陷消失）；**i（单元内同名后者胜）只在原格叠加**。
- ⇒ 处置：**G5 不进 `TL-K13-D-UNIT-ID` 的验收范围**；修 ii 后**必须实测**回跑 G5 原格：返 `103` ⇒ i 自动消解；仍 `503` ⇒ i 独立存在，另开单。**不许推断收尾**。
- **风险（已由 Leader 标注为高风险前置）**：修 ii 会让现存「跨文件调 local function」的 `.m` **从能跑变报错**（破坏性变更）⇒ 该单要求**先普查再改**（枚举「文件名≠首个函数名」的 `.m`、枚举跨文件调 local 的位置、评估影响面），依赖面大必须先报 Leader；等级可能升为「需用户批」。
- **附事实（不作证据用）**：MATLAB R2026a `-batch` 在该布局下**不发** `Function name does not match file name` 一类告警（三次 `lastwarn` 全空）⇒ **靠 warning 检测病态布局不可行**；规则证据只用三件：`which` 空 + `UndefinedFunction` + `zb_dup(3)=503`。已入 `docs\kernel-notes.md` 坑 62。

### I.3 已裁决的路线与关联单（登记，不重复判定）

| 项 | 结论 | 出处 |
|---|---|---|
| 责任层 | L2（RunMat 嵌入面）；L7 拆分只缓解 | `REPORT.md` §11 |
| 路线 A（`FunctionId` 自带单元） | **否决**（MIR 可见改动、缓存失效、无诊断） | `REPORT.md` §12.2 |
| 路线 B（调用期名字一致性校验） | **不采纳**（唯一起效的 #3 格需其余格让行，且会引入未取真值的「拒绝」新行为） | `k13-route-decision.md`；`k13-g1-samename.md` §13 |
| 路线 D（`CompilationUnitId` + `(unit,name)` 重绑） | **唯一路线**，设计已定稿（`k13-fix-design-b-d.md` §6），**实施需用户书面批准** | 同上 |
| `TL-K13-G4-CLOSURE-BYPASS` | 不 cancel，改职责为 **D 落地后的逐点复验单**（C1–C4 / D1–D5 / P1–P2 每点须证「判据自动生效」） | Leader 03:26 |
| `TL-L2-FILENAME-FUNC-VISIBILITY` | 承接 K13-U6（根因 ii），与 D **解耦**，`depends_on` 空 | Leader 03:37 |

### I.4 fail-closed 引用模板（下游/门禁引用本节时照抄）

```
K13-U<n>（fail-closed，未修）：见 docs\gaps.md §I.1；
行为证据 docs\review\2026-12-08-k13-dir-func-binding\（REPORT §15 / k13-g1-samename.md）；
责任层 L2；不得据「L7 已改名/已拆分」判定已解决。
```

## J. 2026-12-09 toolbox 目录来源可被「exe 位置 / cwd / `TL_TOOLBOX_DIR`」改变（门禁基座风险，L2）

> **纯追加节**，不改上方任何一行。写入者：`platform-eng-lead`（本文件自 2026-12-09 起单一写入者）。
> **登记 ≠ 修复**：本隐患**未修**，本节任何内容都**不得**被引用为「已解决 / 已加固」；J.6 是**门禁前置断言（缓解）**，不是修复。

### J.1 现象（一句话）

**同一颗 `tensorlab.exe`，换一种启动方式就能加载另一个 `toolbox\`**（`dist\` / `frozen\` 下的历史发布副本，或任意目录），从而执行**不同的 m 实现**；而当前门禁固定「artifacts/debug 下的 exe + 仓库根 cwd + 未设 `TL_TOOLBOX_DIR`」，恰好落在安全那一侧。⇒ 这是「**同一 exe 不同函数实现**」类风险，与「同 cwd 不同实现」同族。

### J.2 触发条件（三种，均可源码证 + 盘上可验）

1. **直接启动 `dist\<ver>\tensorlab.exe`** —— 其同级**确有 `toolbox\`**。我实测：`dist\tensorlab-0.3.0-windows-x64\toolbox` = **107** 个 `.m` / 顶层子目录 14；`dist\tensorlab-0.2.1-windows-x64\toolbox` = 104 / 11；`frozen\v0.2.0\toolbox` = 101 / 11（对照：仓库 `toolbox` = **529** / 263）。
   ⚠ **口径未对齐（如实登记）**：elfun-3 报告 `:230` 记 0.3.0 副本为「117 个 `.m`」，我实测 **107**；两数不一致，成因未查（可能计数口径不同或其间文件变动）。**引用时须写清是谁测的哪一次**，不得取平均、不得并排当等价。
2. **`cwd` 落在 `dist\…` 或 `frozen\v0.2.0\` 内启动** —— `cwd\toolbox` 是候选链**最后一档**（`lib.rs:504-506`）。
3. **设置 `TL_TOOLBOX_DIR`** —— 候选链**第一优先级**（`lib.rs:478-483`，须 `is_dir()` 才采纳，指向不存在则跳过）。

### J.3 源码依据（`crates\tl-kernel\src\lib.rs`，只读复核，我只核不改实现）

- `mount_toolbox()` `:84-110`：只取 `toolbox_dir()` 返回的**单一目录** → `collect_toolbox_dirs()` → 每个子目录一条 `addpath('…')`；找不到/为空仅 `eprintln!` 警告，**不阻断**引擎。
- `toolbox_dir()` `:477-512`：`candidates.into_iter().find(|p| p.is_dir())` ⇒ **首个存在者胜**，顺序为
  1. `TL_TOOLBOX_DIR` `:478-483`
  2. exe 所在目录**向上 6 级**，每级试 `<d>\toolbox` 与 `<d>\resources\toolbox` `:486-495`
  3. `env!("CARGO_MANIFEST_DIR")\..\..\toolbox` —— **编译期烧进二进制的仓库绝对路径** `:498-503`
  4. `cwd\toolbox` `:504-506`
- `collect_toolbox_dirs()` `:515-540`：递归枚举、**根目录在前**、子目录按名排序、跳过 `.` 开头目录。
- ⇒ **实现本身不扫 `dist` / `frozen`**；风险不来自"扫描"，而来自**候选链首命中**。

### J.4 为什么现在的门禁是安全的（**且只是"当前恰好"**）

门禁固定「`target\artifacts\…` 或 `target\debug\…` 下的 exe + 仓库根 cwd + 未设 `TL_TOOLBOX_DIR`」⇒ 第 2 档在 `target\debug` 上溯 2 级即命中仓库 `toolbox\`，**永远跑不到第 3、4 档**。`probes\TL_WHICH.out.txt`（256 B / `CA072301…0AE2D2`）实测 `which(secd)` = `…\TensorLab\toolbox\ml-elfun\secd.m`，与此一致。
**但这是状态安全、不是结构安全**：第 3 档把**编译机的仓库绝对路径**写进了二进制 —— 换机器/换目录布局后，同一颗 exe 的兜底来源会变，门禁却不会报错。

### J.5 后人换 cwd / 换 exe 会怎样（后果逐条，不夸大）

- **只换 cwd**（exe 不变、仍是 `target\{artifacts,debug}` 下的）：exe 侧候选先命中仓库 `toolbox\` ⇒ **实际不受影响**。cwd 是**最后兜底**，单独换它通常无害 —— 这点必须写清，否则会被读成"随便换个 cwd 就污染"，那是过度告警。
- **换 exe 位置到 `dist\<ver>\`**：第 2 档首命中 `dist\<ver>\toolbox`（107 个 `.m`，历史发布版）⇒ **双向污染，方向不可预测**：既可能把已修缺陷「复现回来」判红，也可能在旧实现上偶然判绿；两种结果都**与仓库树无关**，而报告里通常看不出区别。
- **导出 `TL_TOOLBOX_DIR`**：直接改基座，且 `which(...)` 证据会指向被指的目录 —— 只要不打印该变量，事后无法从报告回溯。
- **换机器/换检出目录**（第 3 档）：`CARGO_MANIFEST_DIR` 兜底路径可能已不存在 ⇒ 静默落到第 4 档（cwd）；若 cwd 又不是仓库根，则 `mount_toolbox()` 只在 stderr 打一行警告，**对拍侧表现为"函数缺失"而不是"基座错误"**。

### J.6 对策（已落地，可执行，不是文档承诺）

`docs\review\2026-12-09-final-regate\precheck_base.ps1`（3,821 B，ASCII only）：四条断言 —— ① `TL_TOOLBOX_DIR` 未设；② cwd = 仓库根；③ exe 在 `target\artifacts\`/`target\debug\` 下且路径不含 `\dist\`、`\frozen\`；④ 无 `cargo`/`rustc`/`link` 存活。逐项输出 `PRECHECK <item>=<PASS|FAIL> | observed=… | expected=…`，**exit 1 = 中止本次门禁**。
实跑留痕（2026-12-09 04:02，窗口未关 ⇒ 第 4 条如实 FAIL、`SCRIPT_EXIT=1`）见 `docs\review\2026-12-09-final-regate\RECHECK-LIST.md` §0.5。

### J.7 未做 / 边界（防被读成"已收口"）

- **未改实现**：让 `--version` / 启动日志打印实际 `toolbox_dir()`、或加 `TL_TOOLBOX_STRICT=1` 时"找不到就非零退出"，属 **L2 结构性改造**，需单独立项与用户批准；此处**只建议，不声明**。
- **未核对 107 vs 117** 的差异成因（J.2 已如实并列两数）。
- **未验证** `<d>\resources\toolbox` 分支在本仓库现有产物中是否真实存在（源码有该候选，盘上未逐一核）。
- 本节**不判断**任何已结单的数字是否因此失真；只登记「基座可由启动环境改变」这一结构性事实与门禁缓解。

### J.8 精确化修订（2026-12-09 04:05–04:08，Leader 要求三段式；**本节取代 J.1–J.5 的表述框架**，J.1–J.5 仅留作过程记录）

#### （零）先更正我自己的一处错（自曝）

J.2 写「`117` 与实测 `107` 不一致、成因未查」，并暗指报告可能误计 —— **这个判断错在我口径**。实测查明：`117` 是**整个版本目录** `dist\tensorlab-0.3.0-windows-x64\` 下的 `.m` 总数，`107` 只是它 `toolbox\` **子目录**的 `.m` 数，**差 10 = `demos\` 下 10 个 demo 脚本**。同法三个副本全对得上：

| 目录 | 整目录 `.m` | `toolbox\` 内 `.m` | 差（=`demos\`） |
|---|---:|---:|---:|
| `dist\tensorlab-0.3.0-windows-x64` | **117** | **107** | 10 |
| `dist\tensorlab-0.2.1-windows-x64` | **114** | **104** | 10 |
| `frozen\v0.2.0` | **111** | **101** | 10 |

⇒ **两个数都对，只是两个口径**；elfun-3 报告的 `117` **不是误计**。Leader 04:05 裁「`117` 作废改 `107`」所依据的正是我这份错口径比较，**请一并撤回该判**；我引用 `107` 时只能说「**`toolbox\` 子目录口径**」。
差 10 明细（`dist\tensorlab-0.3.0-windows-x64\demos\`，全为 `.m`）：`control_demo.m` 1,321 B、`fft_demo.m` 711、`hello_world.m` 345、`image_toolbox.m` 1,428、`matrix_ops.m` 682、`optim_demo.m` 1,451、`plot_demo.m` 512、`signal_toolbox.m` 1,489、`solve_demo.m` 418、`stats_toolbox.m` 914。

#### （一）机制（候选序，**实测级**）

候选序（`crates\tl-kernel\src\lib.rs:477-512`）：`TL_TOOLBOX_DIR` → **exe 上溯 6 级**（每级试 `<d>\toolbox` 与 `<d>\resources\toolbox`）→ 编译期 `CARGO_MANIFEST_DIR\..\..\toolbox` → `cwd\toolbox`；`find(|p| p.is_dir())` ⇒ **首个存在者胜**。实测上溯结果：

| exe | L0 | L1 | L2 | 首个命中 |
|---|---|---|---|---|
| `dist\tensorlab-0.3.0-windows-x64\tensorlab.exe` | **toolbox=True** | False | True（仓库根） | **L0 = 同级 `toolbox\`（107 个 `.m`）** |
| `target\debug\tensorlab.exe` | False | False | **True（仓库根）** | **L2 = 仓库 `toolbox\`（529 个 `.m`）** |
| `frozen\v0.2.0\tensorlab.exe` | — | — | — | **形态不存在**（实测 `frozen\` 下 `.exe` 共 **0** 个）：frozen 是**源码副本、无自启动路径** ⇒ **根本没有可试的对象**，**不得记作「无 hit」** |

⇒ **决定命中与否的首要变量是 exe 所在目录**（不是 cwd）；`cwd` 是第 4 档**最后兜底**，只在前三档全部落空时生效（典型：便携部署 —— 编译期烧进二进制的仓库绝对路径在目标机上不存在）。

#### （二）影响面（**分级，不是一律假绿**）

- **elfun 26 函数**：在四个候选根**命中 0** ⇒ 从副本启动对 elfun 是 **假红 / 崩溃**，**不是假绿**。
- **真会「改了没生效」的是 control / image / optim**：`toolbox\` 副本与仓库内容不同的 `.m` 数 —— `dist` 0.3.0 **23**、`dist` 0.2.1 **52**、`frozen` v0.2.0 **54**（Leader 转述 + toolbox 实测；**我未逐文件 diff，标未自核**）。
- `frozen` 侧的正确记法是「**形态不存在**」，不是「无 hit」：frozen 是**源码副本、无自启动路径**（实测 `.exe` 共 0 个），所以「从 frozen 目录启动 exe」这一形态**根本没有可试的对象**；其 `toolbox\` 旧副本只能经 **cwd 兜底**或 **`TL_TOOLBOX_DIR`** 被命中。两句话在天花板上不同：「无 hit」会被后人读成「试过、没命中」，「形态不存在」才说明**是环境缺件**。

#### （三）门禁要求（**已落，可执行**）

`docs\review\2026-12-09-final-regate\precheck_base.ps1` 四条断言：① `TL_TOOLBOX_DIR` 未设置；② cwd = 仓库根；③ exe 在 `target\artifacts\`/`target\debug\` 且路径不含 `\dist\`、`\frozen\`；④ 无 `cargo`/`rustc`/`link` 存活。**任一 FAIL ⇒ exit 1，中止本次门禁**。窗口内/外各一次的实跑留痕见 `RECHECK-LIST.md` §0.5。

### J.9 更正：`503` 归属与「过宽」证据形态（numeric 2026-12-09 04:16 报，Leader 已知会；我核过现文）

- **作废的说法**：「`g5b` 下 **TL** 的 `zb_dup(3)` 得 `503`」。实测更正：`g5b` 该格 **TL 侧直接失败**（`undefined variable 'lastwarn'`，退出码 1，stdout **0 B**）；**`503` 是 MATLAB 的输出**。⇒ **「TL 曾在 `zb_dup(3)` 上给 503」不得再引**。
- **我核现文的结果（§I 无需改写，但引用不完整）**：§I.1 `K13-U6` 与 §I.2 实验 b 的写法均为「MATLAB … `zb_dup(3)`=`503`；**TL** `fnA(3)`=`503`」 —— **没有把 `zb_dup(3)` 的 `503` 记到 TL 头上**，结论方向不受影响。**但**：`K13-U6` 行**证据列只给了 `.tmp\k13\g5b\mlb_stdout.txt`（MATLAB 侧）**，**TL `fnA(3)=503` 的出处没在同一格标出** ⇒ 属**引用不完整**（不是结论错），后人会读成「g5b 里 TL 也跑出 503」。**引用该格必须同时给出 TL 侧出处**，否则不得引用。
- **「过宽」的证据形态改用新版 matrix §9 / §10**（含新增 `g5i`：MATLAB `503` vs TL **`903`** 的**静默错绑**）。**不得**按「TL 曾给 503」落笔。
- **matrix 新三元组**：`docs\review\2026-12-09-filename-func-visibility\k13-matlab-truth-matrix.md` = **21,589 B / LF 279 / CR 0 / 口径B 279 / `60C4517B5FEE75241573B2D2893CDAB7BD31E4982E2EFEE48ADD8B4C1C35D1A6`**（mtime `2026-12-09 04:16:24.927`）。旧值 `12,178 B / 164 / 7313F2AE…2F4D408` **已被覆盖，不得再引**。
- **启动形态与构建同一性（已补齐，可引）**：MATLAB 侧每个样本**一次冷启动、单实例串行**（bat 内两条独立命令行 = 两个进程，不共享 workspace；未用 `bin\matlab.exe` 提权 stub）；TL 侧 `Start-Process -ArgumentList @('run','<probe>.m') -NoNewWindow -Wait -PassThru` 取 `.ExitCode`。**全部 TL 数据来自同一颗 exe** `tensorlab-v2final-C6BAF980-20261208-220605.exe`（`ReadAllBytes().Length` = **180,750,848**），**无跨构建拼表**。
- **定性仍未定**（是否 breaking / 升版本 / CHANGELOG）：由 Leader 裁，本节只登记事实与引用纪律。

**§J.9 补记（2026-12-09 04:18，numeric 补齐取证后）**

- **`C6BAF980…` 的构建同一性升为「numeric 本轮实测」**（原按「引用既有登记」记，现改）。判定依据是他给出的**命令行原文 + 输出原文**三行：`(Get-Item -LiteralPath $exe).Length` / `(Get-FileHash … -Algorithm SHA256).Hash` / `(Get-Item …).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss.fff')`，输出 `EXE_BYTES=180750848` / `EXE_SHA256=C6BAF9809B468271FF43868B8CEC6C66D0B9D068C38F516868F33F310CCDDAAD` / `EXE_MTIME=2026-12-08 22:06:05.311`。
  ⚠ **它是 `tensorlab-v2final` 那颗旧 exe，不是 §3.0 的最终基座**（基座是 `B3569631…`）；两颗粒子不得混用。
- **`g5b` 下 TL 侧失败的直接原因已定**：TL **没有 `lastwarn`**（`Error: undefined variable 'lastwarn'`、退出码 `1`、stdout `0 B`），故那一格 TL 侧根本没跑到 `zb_dup(3)`。旁证：`docs\review\2026-12-09-l2-base-api-lastwarn-nargin\pre-evidence.md`（5,888 B / LF 103 / CR 0 / 口径B 103 / `B01790DAE1FD02E221769142029C82FC701E5C2A110026B3D540587A38E07C5C`，mtime 04:18:34.539）—— 该文另证 `nargin('<name>')` 在 TL **只接受 0 实参**（`nargin('sin')` 等一律 `RunMat:TooManyInputs`），MATLAB 分别给 `1`/`2`/`narginout:notValidMfile` ⇒ **接口形状差异（0 元 vs 1 元），不是数值差异**；TL 因此**无法区分函数存在/不存在**。
- **引用口径纪律（本条对后续所有引用生效）**：同一份证据若在两处出现，**必须引同一套口径** —— 构建同一性一律带 sha256 命令行与输出原文；MATLAB 启动形态一律「每脚本冷启动、单实例串行（未用 `bin\matlab.exe` 提权 stub）」。**不得**一处标「实测」、另一处标「引用」。
- **仍不定性**：`TL-L2-BASE-API-LASTWARN-NARGIN` 属接口形状缺失，是否 breaking / 升版本 / CHANGELOG 由 Leader 裁；本节只登记事实与引用纪律。

### K61：`elfun` 族 identifier 口径差两条 —— **两侧都报错、仅 `identifier` 不同**，判一致（不构成行为缺陷）；引用时必须带「两侧都报错」这半句（2026-12-09，toolbox-lead 起草、platform-eng 定号入库）

- **本条的用途不是"缺陷"，是"可引用的编号"**：避免后续每单重复讨论同一类「都拒绝、错误码不同」。**当 `try/catch` 行为判据用**：`catch` 到的错误码不同 ⇒ 用户侧 `catch` 分支会走不同路径，属**可观察差异**；但两侧**都抛错、都不返回数值**，故不判 FAIL。
- **（a）缺参调用的 identifier**：`nthroot(8)`、`nthroot([8 27])` —— R2026a `MATLAB:minrhs`；TL `RunMat:NotEnoughInputs`。
  - **注意方向性**：`maxrhs` 侧两侧**同名**（`nthroot(8,3,1)` 两侧均 `TooManyInputs`）⇒ **只有"缺参"方向有差**。
  - **在办关联**：可作 `TL-L5-ARGC-IDENTIFIER-FAMILY`（参数个数族 identifier 盘点）的实测样本之一。
- **（b）类型校验位置差**：`cplxpair('x')` —— R2026a `MATLAB:eps:invalidClassName`（MATLAB 在校验路径上**先撞 `eps` 的类名校验**）；TL `MATLAB:cplxpair:mustBeFloat`（由本函数自身类型守卫直接拦）。
  - **不得读成"TL 少校验"**：两侧**都不接受 `char`**，只是报错位置不同。若将来要逐字对齐 identifier，须在 `cplxpair` 内改为先走 `eps` 类名检查或换 identifier，属实现侧选择，**本条不主张改**。
- **证据锚（同一颗 exe，构建同一性给 sha256 原文，非引用级）**：`target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe` —— 180,750,848 B / mtime `2026-12-08T14:06:05.312Z` / **`C6BAF9809B468271FF43868B8CEC6C66D0B9D068C38F516868F33F310CCDDAAD`**；raw 四件：`docs\review\2026-12-09-p0-elfun-6-cert\probes\ML_CERT6.txt`、`TL_CERT6.txt`、`ML_ARITY.txt`、`TL_ARITY.txt`。草稿原件：`docs\review\2026-12-09-p0-elfun-6-cert\GAPS_DRAFT_IDENTIFIER.md`（3,055 B / LF 36 / `60B5A8D0BD7F0C4256C000CECED43DA23B759CF6DB506A6FFD337552F74EF698`）。
- **口径限制**：该 exe 是 **v2final 旧 exe，不是 FINAL-REGATE 基座 `B3569631…`** ⇒ 本条结论只限「该 exe 上的 identifier 形态」；最终基座复跑时若 identifier 漂移，**以复跑为准**，本条不覆盖。
- **编号形式说明**：本条以**章节形式追加**（不改上方既有表格行），以免动到 `K59`/`K60` 所在表格的既有行；编号按「当前已占最大值 + 1」取 **K61**（当前最大 `K60`）。

### K-GATE-6：`toolbox_compare.mjs:162` 的注释与 `:163-167` 的实现**相反** —— **尺子上的错误说明**（2026-12-09，platform 实测；numeric 建议登记，我定号）

- **事实（`read_file` 1-based 行号，实测）**：`tests\toolbox_compare.mjs:162` 注释逐字为「`// 参数陷阱：--category 取严格相等匹配（见下），写成 "ops/datafun/io" 会静默变成 0 例。`」；而 `:163-167` 实际是
  ```
  if (categoryFilter && !validCategories.includes(categoryFilter)) {
    console.error(`unknown --category value: "${categoryFilter}"`);
    console.error(`valid values (${validCategories.length}): ${validCategories.join(", ")}`);
    abort(`unknown --category value "${categoryFilter}"`, { validCategories });
  }
  ```
  配 `:154-155` `process.exit(1)` ⇒ **写错分类名是 fail-closed（abort + exit 1），不会静默 0 例**。注释描述的是「加白名单守卫之前」的行为，现已过期。
- **危害（已经发生过一次）**：2026-12-09 04:21 Leader 据这条注释下判据「`--category` 写错 ⇒ 静默 0 例」，据此要我立门禁；04:41 我回原件核后当场撤回。**这是「注释 ≠ 行为证明」在尺子本身上的实例**——不是实现 bug，是**文档说反了**。
- **真静默通道另有一处（非本条，见 `kernel-notes.md` 坑 65）**：`--only-fn`（`:27-28` 取参、`:199` / `:319` 过滤）**无任何白名单校验**；函数名写错 ⇒ `caseList` 为空 ⇒ `:600` `if (!cases.length) return` 早退 ⇒ `:634` 的 `batch i/M (k cases)` 行不打印 ⇒ 汇总全 0 ⇒ `:969` `process.exit(counts.FAIL>0||counts.CRASH>0?1:0)` = **0**。
- **处置：不修 mjs**（它是尺子，改尺子须用户批）⇒ 缓解手段为**外部检查件** `docs\review\2026-12-09-final-regate\check_case_count.ps1`（6,161 B / `4407F1F03E55EC9B774D46FAF6CDCBA170580050F726471659A366E49C4855E9`），**对拍跑完强制跑它，FAIL ⇒ 该次对拍结果整体作废**（Leader 2026-12-09 04:41 裁）；5 例自测留痕 `check_case_count_selftest.txt`（5,164 B / `BBF1332977E12DB543EDF5DA74E184F4321386F5FE3BA5BF97D114B17A0BCF0B`）。
- **引用纪律**：①凡引「某分类 N/0」必须附「**MATLAB 侧实跑 M 例**」（`(N cases)`/`batch` 数的是 `mlCases`，不是总用例数）；②`:162` 的注释**不得**作行为依据；③若将来改 mjs 修正注释，属**改尺子**，须用户批 + 同步 `testing/artifact-freeze.md` 的 runner sha 登记。
### K62【状态：已确认·自报级】：输出个数前置校验缺失 —— `y = f()` 而 `f` 声明 0 个输出时，MATLAB 在**进函数体前**报 `MATLAB:TooManyOutputs`，TL 进体后才由 `nargoutchk` 报 `RunMat:NotEnoughOutputs`（**本轮新登记** 2026-12-09；runtime-lead 报、platform-eng 定号）

- **现象**：`f` 声明 0 个输出，调用处写 `y = f()`。
  - MATLAB R2026a：**进函数体之前**就报 `MATLAB:TooManyOutputs` /「输出参数太多。」
  - TensorLab（`target\debug\tensorlab.exe` = 180,847,104 B / 08:44:36.129 / `bb986306a5732a154d307afdee85ad4931a30773b3aad7c7f3ca8d8330cd79de`）：**不报该错**，直接进函数体，随后由 `nargoutchk` 那条路径报 `RunMat:NotEnoughOutputs` / `nargoutchk: expected at least 2 output arguments, got 1`。
  - 缺口＝「请求输出个数 > 声明输出个数」的**前置校验**缺失；**报错时机也不同**（进体前 vs 进体后）。
- **最小复现**：定义 `function f()\nend`（0 输出），调用 `y = f();` —— 观察报错 **identifier** 与**时机**（是否已进函数体）。
- **证据锚点（runtime-lead 自报级，platform 未复算）**：`docs\review\2026-12-09-argc-identifier-family\probes\ml_argc_ns_extra.stdout.bin` = 539 B / `67F5D015688A1B9A09E701F99D0662969973D6376631B7B90525320D38470F92`（UTF-8 无 BOM、CRLF），内含 `N04 …ERRID=MATLAB:TooManyOutputs ERRMSG=输出参数太多。`、`N05` 同；TL 对照格 `TL_argcns2_argc_ns_extra.stdout.bin` = 564 B / `D6A0ED18…C60E`。
  - **这仍是同一次运行的第二个锚点，不是双源**：该 `.bin` 由 `capture_ml_run.ps1` 单次 `-batch` 产出（同目录 `.meta.txt` 记 `timed_out=False`）；第二个独立 sha 需重跑 MATLAB，**待持 M 窗时补**。
- **边界（原样保留，防被读成已排期）**：缺口独立成立，但**不并入本轮 identifier 结论**（那是两件事：一个改 identifier 分段、一个加输出个数前置校验）；Leader 已裁「下一批 arity 实现一并纳入，不单独立单」——**这不等于已排期修复**，只是合并到后续 arity 批次时一并处理。
- **说明文档**：`docs\review\2026-12-09-argc-identifier-family\ADDENDUM-02-NS-ARITY.md` §4c（**runtime-lead 载体**）。**本文件不替该载体记三元组**——「度量不得写在被度量对象内部」已由 Leader 2026-12-09 21:28 定为**全队标准**：版本链（v0→v1→v2）改记在**外部载体** `docs\review\2026-12-09-argc-identifier-family\ADDENDUM-02-VERSIONS.md`，sha 由该载体自报，platform 未复算。platform 于 **2026-12-09 21:28** 只复核「§4c 可达且非空」，**不记 bytes / sha**。（此前本条曾替 runtime 记 `9D0B70B8…E0B` / 11,532 B，已按新标准撤除——平台不代签他人载体。）
- **同批编号（全部已落正文，无「待追加」项）**：K63（char 归一策略适用边界，numeric）**正文见下**；K64（`error('bareid')` 形态差，toolbox G5）/ K65（TL 内部口径矛盾，toolbox G1 + runtime）/ K66（`arguments` 层拒 char，toolbox D8）**正文见下**；K67（`xtask layers` 对 L1–L8 的 `runmat-*` 外部依赖零校验，runtime B 单）**正文见下**。
### K63【状态：已确认】：`char` 归一策略**缺少适用边界的显式声明** —— `overflow: Saturate` 的作用域没有在文档层写清（**本轮新登记** 2026-12-09；numeric-core-lead 报、platform-eng 定号）

- **来源**：numeric-core-lead；载体 `docs\review\2026-12-09-argc-identifier-family\char-datflow-r3-20261209-2145.md` §6（**13,903 B / LF 175 / `3FE9A31B…32C9`**，**numeric-core-lead 自报级，platform 未复算**）。
- **定性（Leader 2026-12-09 21:18 裁定的最终口径，勿再扩写）**：`char.rs:159-177` 的 `overflow: Saturate` **缺少适用边界的显式声明**。
  - **本条不含「类型层」**（Leader 2026-12-09 21:39 在拿到 MATLAB 真值后裁定的最终口径）：`runmat-value\src\array\character.rs:25-46` 的 `CharArray::new` / `new_with_shape` 只校验长度与 shape、**无任何码点→码元转换**。**TL 的 `char` 以 Rust 标量存储 ⇒ 代理区在编码上不可表示**——这是**能力缺口**，与本条的「策略边界没写清」不是一回事，已另立 **K68**。
  - **MATLAB R2026a 真值（numeric-core-lead 2026-12-09 21:39 实测；自报级，platform 未复算）**：`double(char(65535))` = **65535**（TL 同）；`double(char(62976))` = **62976**；`double(char(55357))`（孤立高代理 `0xD83D`）= **55357 原样保存**；`double(char(1114111))`（`0x10FFFF`）= **65535**。
    - ⇒ **「类型层无归一动作」与 MATLAB 一致，有真值支撑**，不是「设计如此」的推测。
    - ⇒ `char(0x10FFFF)` → `65535` 的原因是「**>0xFFFF 无法用单个 UTF-16 码元表达**」，**不是「码点非法」**——孤立代理被原样保存即可反证 MATLAB 不校验码点合法性，写成「非法码点被拒」是错的因果。
  - **本条真正未闭合的偏差只剩字面量构造路径**：TL `double('😀')` = **128512** / MATLAB = **65535**。**落点是「字面量构造路径的适用边界没写清」**，不是笼统的「归一策略缺失」。

- **最小复现（可粘贴）**：
  - 路径 A（字面量）：`disp(numel('😀'))` / `disp(double('😀'))`
  - 路径 B（builtin，饱和）：`disp(double(char(128512)))` / `disp(numel(char(128512)))` / `disp(double(char(65535)))`
- **两侧逐字（TL = `tensorlab.exe` `bb986306…79de`；ML = R2026a）**：
  - `numel('😀')`：TL `1` / ML `1`（**一致**）
  - `double('😀')`：TL **`128512`** / ML **`65535`** ⇒ **差 62,977**，这是本条唯一可观察差异
  - `double(char(128512))`：双侧 `65535`（**一致**）；`numel(char(128512))`：双侧 `1`（**一致**）
  - `double(char(65535))`：TL `65535` / ML **待补**（numeric 尚未采，**不得写「未知」**）
- **证据锚点（numeric-core-lead 自报级，platform 未复算）**：§6.3 列 13 个文件（5 探针 `.m`、5 个 TL stdout、MATLAB 侧 `m\astral_char_ml_20261209-2057.out.txt` = 916 B / LF 33 / `B6DD0D9A…8A55`、`.bin` = 20 B / `A1688CD4…5AC5`）；另两个 **0 B 失败运行件已标「失败运行·作废，保留不删」**——0 B 不当跑过。
- **范围（防被读成已收口）**：`19` = **转换点数**，覆盖 **37** 个已核调用点；**最终影响面 = 转换点 × 调用者全枚举集**，`19` 不是最终范围。权威白名单 = `docs\review\2026-12-09-debug-leak-siblings\WHITELIST-19.md` **v2**（**24,622 B / LF 237 / CR 0 / HEAD4 `23 20 43 48` / `24AAA7A63311A86292A2B27DE4106F3B2843BDA7BD3D12CA428BD41CE4F0B465`**；Leader 2026-12-09 21:28 独立复采一致，platform 亦复采一致；v1 22,041 B / `F09CC87720882326345C5F0CCA77A84479F1FB6A9443B05A3ED1BBD212DEB8B3` **作废**）。6 个非纯薄别名文件（`linkage`/`descriptive` 新增，另 4 个在 r2）判据已 **6/6** 补齐。
  - **排除项 5 个不是同一性质（防读歪）**：`classlin:1549` / `:1561` = **`[判据不足 = UNKNOWN]`**（悬案，无真值即不可判，两格同进同退）；`cat:841` / `:1040` / `:1424` = **`[证实不相关]`**（结论，翻案需类别分派逻辑变化，补真值不够）。
- **交叉引用（三方已收敛，原样保留）**：**K66**（`arguments` 声明层拒 char）与本条**同病根、不同位置**；但 K66 那一层**不调用共享转换入口** ⇒ `TL-L2-CHAR-IMPLICIT-CONV-FIX` 改好了**也不会**让这些函数变通，属**假修复风险**。两条分开登记、互相可见。
### K64【状态：已确认】：`error` 无冒号 identifier 的形态差 —— MATLAB 退化为无 identifier 且**丢弃第二实参**，TL 由 compat 门显式拒绝（**本轮新登记** 2026-12-09；toolbox-lead 报 G5、platform-eng 定号）

- **现象**：`error('bareid','boom')` 两侧形态不同。MATLAB 退化为「无 identifier 的报错且丢弃第二个实参」；TensorLab 由 compat 门显式拒绝。按 K61 属可观察差异、不判 FAIL，但必须登记。
- **最小复现（可粘贴）**：
  ```matlab
  try
    error('bareid', 'boom');
    fprintf('  NOERR unexpected\n');
  catch e
    fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
  end
  ```
- **两侧逐字**：MATLAB R2026a ⇒ `ERR id=`（**空串**）/ `msg=bareid`（`'boom'` 被丢弃，未出现在 message 中）；TensorLab ⇒ `ERR id=RunMat:compatibility:ErrorUnqualifiedIdentifierExtension` / `msg=error: Treating an unqualified leading token as an error identifier is a RunMat extension; enable runmat compatibility mode to use it`。判读方式为 `catch` 内 `fprintf` 打印 `e.identifier` / `e.message`，非肉眼。
- **证据锚点（toolbox-lead 自报级，platform 未复算）**：`.tmp\imnoise\ML_imnoise_tail5.m` 1,335 B / LF 45 / CR 0 / `F8E633828A9678878484AEAA9121A3D2F43492B8686B125FFAD0E36EADF477C2`；`.tmp\imnoise\ML_imnoise_tail5.stdout.bin` 489 B / LF 14 / CR 14 / `7974405C5CC86D15C1CD690B3EF508DBB5199C54EE46D290FBE6A9B2F2842139`（CRLF、UTF-8、首 4 字节 `47 31 20 75`）；`.tmp\imnoise\ML_imnoise_tail5.stderr.bin` 0 B / `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855`；`.tmp\imnoise\TL_imnoise_tail.m` 1,571 B / LF 53 / CR 0 / `64017F3A04E9A747D8CCAB486EC6FDB377EED081E42D3E8BB6086F7257B36848`；`.tmp\streams\imnoise_tail.stdout.txt` 717 B / LF 17 / CR 0 / `B10603A6BBC92008CBD186009CC4B6E9F9A2A5F5C1E66564B500C73643DD6F71`；`.tmp\streams\imnoise_tail.stderr.txt` 15 B / LF 1 / CR 0 / `57E56BB635D575864515748ADE305827ABB6E7957B194AFFC809381C2E590917`；`.tmp\streams\imnoise_tail.exit.txt` 2 B / `9A271F2A916B0B6EE6CECB2426F0B3206EF074578BE55D9BC94F6F3FE3AB86AA`。
- **边界**：会发生 ⇒ m 内 `try/catch` 读取、`error` 第一实参不含冒号。不会发生 ⇒ 第一实参带冒号（`error('a:b','msg')` 的 `e.identifier` 原样保留为 `a:b`）；**未捕获逃逸到 CLI 时 CLI 不打印 identifier**（n=1 实测 `.tmp\imnoise\TL_ns_uncaught.m` 29 B / LF 1 / CR 0 / `FA0D8731F96034FE539238008004C53717E1CE4C3FAB39A31B2A4206250EBA72`），故 CLI 通道**既不能证有也不能证无**，不可作验收方式；两次 MATLAB `-batch` 的 exit code **未采集，不补 0**。
### K65【状态：已确认】：TL 内部口径矛盾 —— compat 门拒无冒号 id ⇔ 内核在混类运算路径吐无命名空间 `plus`（**本轮新登记** 2026-12-09；toolbox-lead 报 G1、platform-eng 定号）

- **现象**：同一运行时内，compat 门拒绝无冒号 identifier（见 K64 的 TensorLab 输出），而内核在整型与双精度混合运算路径直接产出无命名空间 identifier `plus`。两处口径不一致。
- **最小复现（可粘贴）**：
  ```matlab
  try
    v = uint8([1 2]) + [0.5 0.5];
    fprintf('  NOERR class=%s vals=%.17g %.17g\n', class(v), double(v(1)), double(v(2)));
  catch e
    fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
  end
  ```
- **两侧逐字**：MATLAB R2026a ⇒ id `MATLAB:mixedClasses` / msg `整数只能与同类的整数或双精度标量值组合使用。`；TensorLab ⇒ id **`plus`（无命名空间）** / msg `integer arrays can only be combined with scalar double values`。矛盾成立方式为「本条 TensorLab 输出」与「K64 的 TensorLab 输出」**并列**：一处拒绝无冒号、一处产出无冒号。
- **证据锚点（toolbox-lead 自报级，platform 未复算）**：同 K64 的 7 件（G1 与 K64 的 G5 在同一脚本、同一次执行内产出；文件名、bytes、sha256、LF/CR 见 K64 条）。
- **边界**：会发生 ⇒ **仅 m 内 `catch` 可见的原始串**。不会发生 ⇒ 逃逸到会话边界后被重写：`third_party\runmat\runmat-core\src\session\compile.rs:1275-1283` 的 `normalize_error_namespace` 只切第一段冒号前、suffix 原样保留，`session\run.rs:1540-1543` 每次上层 run 都调用 ⇒ **CLI 侧看到的是 `RunMat:plus`，裸 `plus` 不可能从 CLI 复现**，故「m 内 `catch`」是唯一复现方式。
  - **附注（不作本条证据，防被读成数值缺陷）**：本条**不是**内核数值缺陷——`uint8([1 2]) + 0.5` 两侧同为 `NOERR class=uint8 vals=2 3`；按 K61 视角 identifier 不同本身即可观察差异，故两侧「都拒」**不得**写成「行为一致」。
### K66【状态：已确认】：`arguments` 声明层拒 char —— MATLAB 隐式转数值，TL 在**进函数体前**就拒（**本轮新登记** 2026-12-09；toolbox-lead 报 D8、platform-eng 定号）

- **现象**：`arguments` 中声明为 `double` 的形参，在**进入函数体之前**就把 char 实参拒掉；MATLAB 则把 char 隐式转成数值接受。凡「形参声明为数值类 + MATLAB 允许 char 隐式转数值」的函数族都命中，故按全局缺口登记。
- **最小复现（可粘贴）**：
  ```matlab
  A0 = reshape(uint8(0:15), 4, 4);
  Ad = double(A0) / 255;
  try
    J = imnoise(Ad, 'gaussian', 'a');
    fprintf('  NOERR class=%s size=%s\n', class(J), mat2str(size(J)));
  catch e
    fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
  end
  ```
- **两侧逐字**：MATLAB R2026a ⇒ `NOERR class=double size=[4 4]`（`'a'` 被隐式转为 `97`；判读方式为 `class(J)` 与 `mat2str(size(J))` 打印，非肉眼）；TensorLab ⇒ `ERR id=RunMat:ArgumentValidationClass` / `msg=Function 'imnoise' argument #3 failed class validation (expected double)`。
- **证据锚点（toolbox-lead 自报级，platform 未复算）**：同 K64 的 7 件（G4 与 K64 的 G5 在同一脚本、同一次执行内产出）。
- **边界**：会发生 ⇒ 形参在 `arguments` 中声明为具体数值类、实参为 char、且该函数在 MATLAB 中允许 char 隐式转数值。不会发生 ⇒ 形参未声明 class，或 MATLAB 本身也拒 char 的函数。
- **必须原样收录的一句（toolbox-lead 定稿，一字不改）**：该层（`arguments`/签名校验层）**不调用**共享转换入口 ⇒ `TL-L2-CHAR-IMPLICIT-CONV-FIX` **改好了也不会让这些函数变通**，属**假修复**风险；「放开形参 class」属该函数**自身签名校验**，与「char→double 转换器」必须**分开记**。
- **交叉引用**：与 **K63**（`overflow: Saturate` 缺少适用边界的显式声明）为同一病根的两头，分开登记但须互相看见。同族先例 `fitdist` 的 `map_err(|_| …)` 把入口错误常量替换，同样属「改动须落到该点自身，不能指望共享入口」。
### K67【状态：已确认】：`xtask layers` 对 L1–L8 的 `runmat-*` **外部依赖零校验** —— 「0 违规」在 runmat 方向上从来没有含义（**本轮新登记** 2026-12-09；runtime-lead 报、platform-eng 定号）

- **现象**：分层门只走 `tl-*`。`tools\xtask\src\main.rs:44-77` 的 `find_workspace_manifests` 只 walk `crates/`、`apps/`（深度 ≤4）⇒ `third_party\runmat` **永不进入 `discovered`**；`main.rs:119-128` 对不在 `discovered` 的依赖名当 external 处理，**仅 `self_layer == Some(0)` 时按 `L0_ALLOWED_EXTERNAL`（`serde`/`serde_json`/`runmat-value`）校验，其它层直接 `continue` 零检查**；`main.rs:14-28` 的 `LAYERS` 只给 10 个 `tl-*` 层号，`runmat-*` **无层号、无隐式映射**。
- **定性**：不是「通过了」，是「**没被问过**」。它让「分层门通过」这句话在 runmat 方向上没有含义——任何人拿「0 违规」给 runmat 侧背书都是误读。
- **实测后果（runtime-lead 本轮采，非推断）**：13 manifest / **54 条依赖键**（与 xtask 报的 54 对齐 ⇒ 它数的就是 `[dependencies]` + `[dev-dependencies]` 的键）；其中 **6 条目标为 `runmat-*`**：`tl-types`(L0)→`runmat-value` 走 L0 allowlist **通过**；`tl-kernel`(L2)→`runmat-async` / `runmat-builtins` / `runmat-core` / `runmat-runtime` / `runmat-value` **5 条被 `else` + `continue` 静默放过**。反向边 `runmat-*`→`tl-*` = **0**（46 个 runmat manifest，`tl-*` 键 0、`path` 指 `tl-` 0）。
- **证据锚点（runtime-lead 自报级，platform 未复算）**：`docs\review\2026-12-09-debug-leak-siblings\LAYERS-COVERAGE-B.md` **4,979 B**（含逐 crate 矩阵、15 个 `use runmat_core` 落点、`frozen\` / `.tmp\rotest\` 历史副本单列）。
- **本条必须随附的限定语（Leader 2026-12-09 21:28 定，一字不许简化）**：「0 违规」仅覆盖 `tl-*` 13 crate / 54 边；`third_party\runmat` 不在扫描范围、其层属本轮未验证；且「tl-kernel 之外禁止 `use runmat_core`」这条铁律**目前唯一机械证据是 grep（B3 实测 0 处越层）**，**layers 门并不校验它**——两个证据来源覆盖不同面，**不许互相背书**。
### K68【状态：已确认】：`CharArray` 以 Rust `char` 存储 ⇒ **代理区 D800–DFFF 结构性不可表示**（能力缺口，**本轮新登记** 2026-12-09；runtime-lead 报、platform-eng 定号）

- **现象**：`double(char(55357))`（孤立高代理 `0xD83D`）——**MATLAB R2026a 原样返回 `55357`**；**TensorLab 报错、exit 1**：`char: UTF-16 surrogate code unit U+D83D cannot be represented by the current RunMat CharArray scalar-value storage`。
- **性质：不是「归一策略选错」，是「存储单元天生装不下」**——Rust `char` 是 Unicode 标量值，**结构性不含代理区**；MATLAB 的 `char` 是 UTF-16 **码元**序列，代理区是合法码元。**这是表达能力缺口，不是策略/文档问题**，故与 K63 分开登记（Leader 2026-12-09 21:42 裁：并入会让「文档边界没写清」与「能力缺失」混成一条，以后无法追踪）。
- **最小复现（可粘贴）**：
  ```matlab
  disp(double(char(55357)))
  ```
- **两侧逐字**：MATLAB R2026a ⇒ `55357`（原样保存，**不校验码点合法性**）；TensorLab ⇒ `error: char: UTF-16 surrogate code unit U+D83D cannot be represented by the current RunMat CharArray scalar-value storage`，**exit 1**。
- **与「字面量构造路径」是同一个根，报告里必须写成一组、不得列成两条独立缺陷**：TL `double('😀')` = **128512**（码点直存）vs MATLAB = **65535**（UTF-16 码元拆分后取首码元）。
- **同族反证（支撑「不可表示」而非「非法被拒」）**：numeric-core-lead 2026-12-09 21:39 实测 `double(char(1114111))`（`0x10FFFF`）→ **65535**，原因是「**>0xFFFF 无法用单个 UTF-16 码元表达**」，**不是「码点非法」**；`double(char(62976))` → **62976** 原样。**（numeric 自报级，platform 未复算）**
- **证据锚点**：本条证据由 runtime-lead 与 numeric-core-lead 分别提供，**均为自报级，platform 未复算**；platform 本轮只核了「`char` 存储为 Rust `char`」这一结构性事实在 `runmat-value\src\array\character.rs:25-46` 的代码形态可达。
- **漏网格（一并登记，不重开旧单）**：报错串 `RunMat CharArray scalar-value storage` 属**内部类型术语泄漏**，与已完成的 `TL-L5-DEBUG-STRING-LEAK` **同族，是该族漏网的一格**。**只登记，不重开旧单**，下一批统一处理。
- **边界**：会发生 ⇒ 构造/转换出代理区码元（`char(55357)`、字面量含非 BMP 字符取码元路径）。不会发生 ⇒ 纯 BMP（≤0xFFFF）字符，两侧行为一致（`double(char(65535))` 双侧 65535）。
### K69【状态：已排除】：6 个数组构造器把**负尺寸静默截断为 0** —— `zeros(-1)` 与 `zeros(0)` 输出完全相同，用户无法分辨（**本轮新登记** 2026-12-09；runtime-lead 报、platform-eng 定号）

- **现象**：`zeros(-1)` / `zeros(-1,2)` / `zeros(2,-1)` 在冻结 exe 上**全部 exit 0 且不报错**，分别产出 `0×0` / `0×2` / `2×0`。
- **代码依据（可复算）**：`zeros.rs:235` → 共享解析器 `common\random_args.rs:79`；判据 `:162-175`（float 路径 `if value <= 0.0 { return Ok(0); }`）与 `:177-182`（整数路径 `.max(0)`）；**docstring 自陈 `Signed negative sizes clamp to zero`**。被 **6 个构造器共用**：`zeros` / `ones` / `inf` / `nan` / `rand` / `randn`。
- **最小复现（可粘贴）**：
  ```matlab
  disp(size(zeros(-1)))
  disp(size(zeros(-1,2)))
  disp(size(zeros(2,-1)))
  ```
- **TL 实测（冻结 exe `bb986306…79de`，脚本先校 sha）**：`0×0` / `0×2` / `2×0`，**三格 exit 均为 0，无任何错误输出**。
- **最狠的一句**：**`zeros(-1)` 与 `zeros(0)` 输出完全相同** —— 用户无法分辨自己的非法输入被静默吞掉。这与 L8 的 `ans = ` 空回显**是两件事**（前者是「把非法尺寸算成合法空」，后者是「算出空却打印成空」），**必须分列、分开修**。
- **MATLAB 真值：尚未取** ⇒ **本条定性为「TL 语义与 MATLAB 不一致（未验证）」**。**在真值回来之前，不得写成「已确认偏差」、不得写成「MATLAB 报错」**（MATLAB 对 `zeros(-1)` 报什么错、报不报错，本轮均未实测）。
- **证据锚点（runtime-lead 自报级，platform 未复算）**：TL 三格脚本与 stdout 由 runtime-lead 采；**platform 未复跑，未复算**。MATLAB 五格窗口已由 Leader 批准、正在跑。
- **边界**：会发生 ⇒ 尺寸参数为负（含混合：任一维为负）。不会发生 ⇒ 尺寸为 0 或正（`zeros(0)` 是合法空，MATLAB 同）。
- **翻转记录（2026-12-09 21:48，Leader 裁定；真值到位后本条 `[已排除]`）**：**MATLAB R2026a 同样把负尺寸截断到 0，TL 与 MATLAB 全对齐，非缺口。**
  - **MATLAB 真值**（`ml_zeros_neg.out.bin` 236 B / `8909AA5E…198B` / CRLF / stderr 0 B；numeric-core-lead 采，**自报级，platform 未复算**）：`zeros(-1)` → `rows=0 cols=0 numel=0`；`zeros(-1,2)` → `0×2`；`zeros(2,-1)` → `2×0`；`ones(-1)` → `0×0`；`rand(-1)` → `0×0`；**全部 NO_ERROR**，与 TL 逐格同形。
  - **「`zeros(-1)` 与 `zeros(0)` 输出相同」这件事 MATLAB 也一样** ⇒ 原文「最狠的一句」**不构成差异**，保留原文仅为追踪。
  - **TL 侧补格**：`ones(-1)` / `rand(-1)` 与 `zeros(-1)` 同 sha `86287F10…F5BC`（同 sha 即同输出）。
  - **「6 构造器共用 clamp」的定性改为「对齐面」**：它不是缺陷面，而是**已与 MATLAB 对齐的共享实现**；改动它才是制造差异。
  - **编号保留、不复用**（编号不共号是既定规矩）。
  - **方法学价值（Leader 指定引用）**：runtime 自评「**若真动手，会把 MATLAB 正确行为改坏（负尺寸变报错 = 制造新差异）**」—— 这是本轮「**修之前先取证**」最有力的例证：一个看起来像漏校验的地方实际是对齐的，**补校验等于制造新缺陷**。
  - **注**：L8 那条已重新归因**不归内核**：CLI `exit=0` 无错误输出是**正确行为**，真问题只剩 MCP 返回 `ans = `（空回显），**纯 L8 显示层**，已转 app-ide。**不得再挂在 zeros 上。**
### K70【状态：待验证】：TL 的 `narginchk` identifier 与 MATLAB 不一致 —— 逼得 toolbox 用显式 `error` 局部规避（**本轮新登记** 2026-12-09；runtime-lead 报、toolbox-lead 一手取证、platform-eng 定号）

- **现象**：函数体内 `narginchk(2,2)`、调用时只给 1 个实参 —— **TL 报 `RunMat:NotEnoughInputs`**，**MATLAB 报 `MATLAB:narginchk:notEnoughInputs`**。
- **最小复现（可粘贴）**：
  ```matlab
  % arity_probe.m
  function y = arity_probe(a, b)
      narginchk(2,2);
      y = a;
  end
  % 调用：arity_probe(1)
  ```
- **两侧逐字（证据等级分列，不得混）**：
  - **TL 侧（toolbox-lead 一手实测，有文件 + 行号）**：`.tmp\streams\spfun_p3_caps.stdout.txt` = 258 B / LF 10 / CR 0 / `D6528C901A655FCA9F45B6409E1672345B21A915C6715901A0360029DBF89090`；**第 2 行** `ERR id=RunMat:NotEnoughInputs`；**第 3 行** `msg=narginchk: expected at least 2 input arguments, got 1`；EXIT=0。驱动 `.tmp\spfun_p3\drv.m` 929 B / `BBE09092…202121`，被测函数 `.tmp\spfun_p3\arity_probe.m` 72 B / `92633E4E…ADC144`。
  - **MATLAB 侧（引自 numeric-core-lead 的 ARGC 22 格实测；toolbox-lead 与 platform 均未复算）**：`MATLAB:narginchk:notEnoughInputs`。
- **危害（为什么必须单独登记）**：toolbox 为了让 `spfun('sqrt')` 复现 `MATLAB:minrhs`，把 `narginchk(2,2)` 换成了显式 `error('MATLAB:minrhs',…)` —— **这是局部规避，不是修好**。`narginchk` 本身的 identifier 差异仍在，下一个用 `narginchk` 的函数还会踩。
- **边界**：会发生 ⇒ 任何函数体内用 `narginchk` 且实参个数越界。不会发生 ⇒ 不调用 `narginchk` 的路径。
  - **重要**：该差异在 `toolbox_compare` 报告里**结构上不可见** —— 报告 detail 只记 message，而两侧 message 都是 `Not enough input arguments.`，**逐字相同**（实证见 `raw\SPFUN-ABNORMAL7-IDENTITY-BLIND.md`）。
### K71【状态：已确认·自报级】：共享入口的原始错误被 `map_err(|_| …)` 吞掉、换常量文案 —— **模式级，已知 3 处**（**本轮新登记** 2026-12-09；runtime-lead 报、platform-eng 定号）

- **现象**：入口层把真实错误 `map_err(|_| 常量文案)` 掉，调用方再也看不到原始错误。已确认 **3 处同构**：
  1. `fitdist.rs:1350-1351` —— `map_err(|_| invalid_for(name, "…expected numeric input"))`
  2. `classification_linear.rs:754` —— 表格 predictor 列，逐列 `predictor_names`，文案 `must be numeric`
  3. `classification_linear.rs:1526` —— predict 路径，**与 1 / 2 完全同构**
- **定性：模式级缺口，不拆成三条**。危害是「**任何统一收口方案在这 3 点全部失效，得到假修复**」；拆成三条会让人以为是个别问题。
- **强制要求（写进任何 CHAR 收口 / 入口改造的验收清单）**：**必须逐点点名这 3 处并各自设独立验收格；不许用「入口改好了所以全局生效」推定。**
- **最小复现**：任一走这 3 处的函数（`fitdist` 传 char；`fitcsvm` / `predict` 传 char 列）—— 观察报错文案是**常量串**而非入口原始错误。
- **证据锚点（runtime-lead 自报级，platform 未复算）**：三处均为 runtime-lead 读码比对同构得出；`fitdist` 同族先例已在 K63 / K66 交叉引用中提及。
- **边界**：会发生 ⇒ 命中这 3 个 `map_err(|_|)` 站点。不会发生 ⇒ 走其它未替换错误的路径。
### K72【状态：已确认·自报级】：产品树 `toolbox/` 内部 **17 处**跨文件同名主函数（K13 同族，单独定号）（**本轮新登记** 2026-12-09；numeric-core-lead 普查、platform-eng 定号）

- **现象**：`toolbox/` 产品树内部存在 **17 处同名主函数**分布在不同文件，命中哪个取决于 `addpath` 路径顺序 —— 与 **K13**（目录级函数绑定错绑）**同族**，但**不并入 K13 正文**（K13 已有自己的编号体系与载荷方案）。
- **不为其余同名定号的理由**：全库 358 处跨文件同名主函数的其余部分（`dist`↔`frozen` 101 / `dist`↔`toolbox` 107 / `dist` 内部 103 / `docs`↔`toolbox` 17 / 余 8）属「**证据目录与产品树重名**」，**不进产品、风险面不同**，只记录不定号。
- **证据锚点（numeric-core-lead 自报级，platform 未复算）**：`docs\review\2026-12-09-l2-filename-func-visibility\CENSUS.md`。
- **旁证（同批普查，修复面极窄）**：`文件名 ≠ 首函数名` 的 12 个文件**全部在 `docs/review/**/probes/`**，产品树（`toolbox/tests/demos/dist/frozen/bench/repro`）**全部为 0**；`local` 函数声明 95 处 / 71 唯一名，**没有一个被别的文件调用** ⇒ 修可见性对产品代码**零回归**。Leader 已裁：15 个 docs 文件（12 错名 + 3 调用方）**原样保留**，修复落地后它们「从能跑变报错」恰好是**修复生效的正向证据**。
- **边界**：会发生 ⇒ 同名文件都在搜索路径上且调用不带目录限定。不会发生 ⇒ 唯一名。
### K73【状态：已确认】：m 树可回取性仅 **107 / 529（20.2%）** —— 改动前「有 sha 清单」不足以取回内容（**本轮新登记** 2026-12-09；team-leader 报面、platform-eng 实测点数并定号）

- **现象**：`toolbox` 盘上 **529 个 `.m`**，git 只跟踪 **107 个** ⇒ **422 个不在版本控制内**。三口径实测求和恰为 529：

| 口径 | 数 | 含义 | git 能否取回内容 |
|---|---:|---|---|
| tracked | **107** | 已入库 | 能（`git show HEAD:<path>`） |
| untracked，未被忽略 | **307** | 从未 `add`；`git check-ignore toolbox/ml_sparfun_spfun/spfun.m` 退出码 **1** ⇒ 不是被忽略 | **不能** |
| untracked，被 `.gitignore` 忽略 | **115** | 连 `add` 都进不去 | **不能（永久）** |
| **合计** | **529** | ✓ 与盘上 `.m` 计数一致 | **可回取 107 / 529 = 20.2%** |

- **命令原文（可复算）**：
  ```powershell
  git ls-files -- toolbox                                        # 107
  git ls-files --others --exclude-standard -- toolbox            # 307 (.m) / 309 (全部)
  git ls-files --others --ignored --exclude-standard -- toolbox  # 115 (.m) / 121 (全部)
  ```
- **判定纪律**：逐文件 `git ls-files --error-unmatch <path>`，**禁止按目录推定** —— `toolbox/image/imnoise.m` tracked（exit 0）、`toolbox/ml_sparfun_spfun/spfun.m` untracked（`pathspec did not match`），同属 toolbox。
- **已实际发生一次（不是理论风险）**：`spfun.m` 修前 **889 B / `0A6F868E…396C7A`** 在 git 中**不存在**（`git ls-files -- toolbox/ml_sparfun_spfun` = 0，`git ls-tree -r HEAD` 无任何 spfun），盘上已被 **1,732 B / `91d509b8…AEC65`** 覆盖 ⇒ **修前内容永久丢失，只剩 sha 清单** —— ⚠ **该判断已订正，见紧随的「订正」块：内容没丢。**。**「改动前留 sha 清单」这条纪律在 m 树上对 79.8% 的文件无效。**
- **与树指纹的关系（两面都要写）**：
  - **救命面**：`check_tree_label.ps1` 的 m_tree 指纹走 `Get-ChildItem`（**盘上真值**，不是 git 索引）⇒ 这 422 个被改，指纹照样会动。若改走 git 索引，它们的改动**完全不可见**。
  - **打脸面**：反过来，**「被跟踪」也不能当作「内容可取回」的证明**，只有快照算。
- **缓解（Leader 2026-12-09 22:17 立为硬禁则）**：**不得对 `third_party\runmat` 下任何文件执行 `git checkout --` / `git restore` / `git stash`（含 `-p` 与目录级批量）** —— 那里未提交的改动**就是已验收的修复本体**，回退等于静默撤销且无人收到报错。需要「干净基线」时用**快照副本 + 独立临时检出**。
- **连带结论（Leader 指定写入报告）**：**可验收物 ≠ 可从版本库重建的物**。冻结 exe `bb986306…79de`（180,847,104 B / 08:44:36.129）**无法由 `HEAD=64ac33b` 重建**：`runmat-runtime\src\builtins\common\tensor.rs` 的 mtime 为 **2026-12-07 19:55:39**，早于构建 1 天多，其未提交改动（debug-leak 修复本体）**极可能已编进 exe**（**推断，未实测**）。
- **订正（2026-12-09 22:26，team-leader 指出；platform 22:27 实算复核）**：**修前内容并未丢失。**
  - 盘上存在 **`.tmp\spfun_before\spfun.m` = 889 B / ReadAllLines 27 / LF 27 / CR 0 / `0a6f868e18b685a1c2267af50e2e3f971a0e352c166a5e86716405d236396c7a` / mtime 2026-12-09 22:00:24.432**（platform 自算，与 leader 22:26 消息所给三字段全等）。
  - **本条实例的正确表述**：**「回取依赖人工重建，不依赖版本库」**，**不是**「内容已丢失」。原文「永久丢失」四字作废。
  - **platform 的查漏口径（按「我没找到 ≠ 不存在」自报）**：只查了 ①git（`ls-files --error-unmatch`、`ls-tree -r HEAD`）②`toolbox\` 目录扫描 —— **没查 `.tmp\`**。leader 用「全盘按 `Length -eq 889` 搜 + `Select-String '0A6F868E'` 交叉定位」找到。
  - **由此收紧的规矩**：查「某内容是否存在」时，**仓库与目标目录都不是全集**；必须全盘按 size / 内容特征反查，并写明「我查了哪几处、用的是哪条命令」。
  - **不变的部分**：sha 只能证「变了」，**要取回内容仍须人工重建或事先落副本**；m 树上 79.8% 的文件不在版本库里，这条结论不受订正影响。### K74【状态：已确认】：行数度量被解码器污染 —— 裸 `Get-Content` 吞掉 `0x0A`，行数**系统性偏小**（**本轮新登记** 2026-12-09；team-leader 报、platform-eng 全库 sweep 证实并定号）

- **现象**：PS 5.1 `Get-Content` 默认按 **ANSI（本机 GBK）** 解码 UTF-8 文本。CJK 字符的尾字节落在 GBK 前导区（0x81–0xFE）时，解码器把紧随其后的 `0x0A` 当作续字节吞掉 ⇒ **行数偏小，偏差与 CJK 密度成正比**。
- **实测（三法对照，扫 `docs\`、`docs\review\2026-12-09-final-regate\`、其 `raw\` 的 `*.md/*.txt/*.tsv`）**：**受影响文件 109 个**。最严重几例：

| 文件 | 裸 `(Get-Content).Count` | `-Encoding UTF8` | `ReadAllLines` | LF | 差额 |
|---|---:|---:|---:|---:|---:|
| `docs\kernel-notes.md` | 437 | 1,136 | 1,136 | 1,136 | **−699** |
| `docs\decisions.md` | 210 | 345 | 345 | 345 | −135 |
| `docs\development.md` | 166 | 277 | 277 | 277 | −111 |
| `docs\roadmap.md` | 97 | 189 | 189 | 189 | −92 |
| `docs\architecture.md` | 126 | 210 | 210 | 210 | −84 |
| `FINAL-REPORT.md` | 283 | 363 | 363 | 363 | −80 |
| `raw\gaps.STEP1-2131.md` | 559 | 560 | 560 | 560 | **−1** |

- **两个判据边界样本（用来验证判据本身）**：`raw\SEG-TABLE-FULL-32.md` ⇒ `bare=78 / u8=78 / ReadAllLines=78 / LF=77`，**尾无换行 ⇒ `LF = B − 1`**，符合规则；`docs\parity-base-matlab.md` ⇒ `bare=u8=2728 / LF=2727`，**全 ASCII ⇒ 不触发该偏差**（证明偏差只对 CJK 文件成立，不是普适噪声）。
- **危害**：行数是「产物是否存在、覆盖多少」的主要标量。一个偏小 699 的数字会让人以为文档比实际短得多，且**没有任何报错**。与 **K73 同族**：都是用一个「看起来可信的单值」替代了本该交叉验证的真值。
- **规矩（Leader 2026-12-09 22:19 立为硬规矩，本文件照录）**：
  1. 行数**必须同时报 LF 计数** —— LF 与编码无关，是唯一不随解码器变的真值。
  2. 三数一致性：`A(UTF8) == B(ReadAllLines)`；**无尾换行 `LF = B − 1`，有尾换行 `LF = B`**；不满足即自检失败。
  3. **只给一个数 = 没有数**。未注明 `-Encoding UTF8` 的单值行数，一律复算或标「口径不明·不采信」。
  4. 口径 A 的完整写法固定为 `(Get-Content -Encoding UTF8).Count` —— 不是可省的修饰。
- **全表与复算命令**：`docs\review\2026-12-09-final-regate\raw\METRIC-DEFECTS-TREE-FP-AND-LINE-COUNT.md`。
- **边界**：会发生 ⇒ 任何用裸 `(Get-Content).Count` 统计含 CJK 的文件。不会发生 ⇒ 用 `ReadAllLines` / `-Encoding UTF8` / `LF` 计数，或文件全 ASCII。
### K75【状态：已确认】：错误信息**同名前缀连写两次**（`xxx: xxx: …`），`histcounts` 反向缺外层前缀（**本轮新登记** 2026-12-09；runtime-lead 实测 8 例、platform-eng 定号）

- **现象**：8 例实测中 6 例命中「同一函数名前缀出现两次」，1 例（`histcounts`）反向**完全没有外层前缀**：

| 函数 | 实际 message 形态 | 形态 |
|---|---|---|
| `corr` / `tsne` / `boxplot` / `qqplot` / `mvnrnd` | `xxx: xxx: …` | **前缀重复** |
| `filter2` | `filter2: invalid input: filter2: …` | **内嵌重复** |
| `histogram2` | `histogram2: cannot retain X data: histogram2: …` | **内嵌重复** |
| `histcounts` | 无外层 `histcounts: ` | **反向缺前缀** |

- **根因**：**共享入口已经给消息加上 `{name}: ` 前缀，包装层又各自再加一次**（`histcounts` 是包装层自己拼前缀、又没走共享入口，故反向缺）。
- **危害**：①与 MATLAB 的 message 逐字不一致，任何 message 级比对都会判差异；②**前缀重复会让「哪个函数报的」这条定位信息失真**；③同一 batch 里若一半有前缀一半没有，无法用统一规则剥离。
- **必须单独立单，不许混进 CHAR 批**：混进去就无法判断「本批到底有没有生效」—— 前置前缀与 char 转换是两件事。
- **证据等级**：runtime-lead 自报级（platform 未复算 8 例原文）。
- **边界**：会发生 ⇒ 走「共享入口 + 包装层加前缀」这条组合路径的函数。不会发生 ⇒ 只走共享入口的纯薄别名；或包装层完全不拼前缀。
### K76【状态：已确认】★本轮最重★：`toolbox_compare.mjs:328-368` **用一个 `try/catch` 同时包住「被测函数调用」与「harness 序列化」**，两者失败被合并成同一个 `tl.error`（**本轮新登记** 2026-12-09；platform-eng 实跑裁定、team-leader 定号）

- **机制**：`emitBlock()` 生成的驱动脚本把三件事放在**同一个 `try` 里**：
  1. 执行用例代码（`:334`）
  2. **harness 自己注入的序列化语句**（`:344-358`：`size()` / `numel()` / `real()` / `imag()`）
  3. 任一失败都进 `:360 catch err` → `:364` 打印 `ERR <id> <err.message>` → 被 `:440-443` 收成 `tl.error`
  ⇒ **报告 detail 无法区分「被测函数报的错」与「harness 序列化器报的错」。**
- **决定性实验（2026-12-09 22:27，platform-eng，冻结 exe + 修前 m 树）**：
  - `.tmp\spfun_before\spfun.m` = 889 B / LF 27 / CR 0 / `0a6f868e18b685a1c2267af50e2e3f971a0e352c166a5e86716405d236396c7a`
  - **驱动 A（只调用，不序列化）**：`spfun(1,sparse(2,2))` → **`NOERR n=4`** ⇒ 修前 spfun **静默成功**
  - **驱动 B（逐字复刻 `:344-358` 序列化）**：
    ```
    STEP1_NOERR numel=4
    STEP2_CLASS=double
    STEP3_SIZE_OK ndims=2
    ERR id=RunMat:real:InvalidInput
    MSG=real: invalid input: unsupported input type double; expected numeric, logical, or char input
    ```
  - 日志：`out_cwd_before.txt` = 101 B / `7fa7e98c80b86ec2948bbab0c01560f1fa63a946e530bcbe96e6b6625330d05c`；`out_serialize_before.txt` = 217 B / `7d3afa04721c8580388eab0603b790092b2a0ef52ba2f642117cfd54c8faa8b8`；驱动 `drv3.m` = 541 B / `d455f106d58b74abd47a81fe87fec23b0de11d55109a7010566ddfa812144df1`
  - ⇒ 原件段报告 `spfun-abnormal-6` 里那条 `real: invalid input: unsupported input type double …` **与驱动 B 的 `real(y)` 输出逐字相同**，**它不是 spfun 报的，是 harness 序列化语句报的。**
- **可信度边界的精确表述（team-leader 2026-12-09 22:29 指定原话）**：
  > **detail 确实是 m 内 `e.message` 原文，harness 不伪造文案；但这个 `e` 可能来自 harness 自己注入的序列化语句。这就是 95 条 detail 的可信度边界。**
- **受影响面量化（2026-12-09 22:34，platform 扫 36 份段报告、按 `case_id+verdict` 去重）**

| 桶 | 总数 | detail 由**序列化器**产出 | detail 为**被测函数**报错 | 无 message（固定文案） |
|---|---:|---:|---:|---:|
| **abnormal PASS** | **785** | **4**（0.5%） | 781 | 0 |
| **WARN** | **153** | **0** | 32 | 121 |

  四条序列化器 detail 明细：
  - `PASS nccreate-abnormal-6` :: `real: invalid input: unsupported input type output_list; expected numeric, logical, or char input`
  - `PASS spfun-abnormal-6` :: `real: invalid input: unsupported input type double; expected numeric, logical, or char input`
  - `PASS str2mat-abnormal-7` :: `double: invalid input: conversion to double from cell is not possible`
  - `PASS strvcat-abnormal-7` :: `double: invalid input: conversion to double from cell is not possible`
- **定性：数量上是浅伤（4/785 = 0.5%），性质上是重伤**：这 4 条是**假 PASS** —— 被测函数**根本没有报错**（`spfun` 静默返回了 numel=4 的结果），只是它返回的值**不可序列化**。也就是说：**「TensorLab 按预期报错」这句判词，在 4 个用例上描述的是 harness 自己的失败。**
- **附带确认（与既有统计对得上）**：785 条 abnormal PASS 与「四处门禁盲区」② 记的 **785 条 PASS** 完全一致，互相印证。
- **处置：本轮不动 `:328-368`，只做量化**（team-leader 2026-12-09 22:29 裁）：**改尺子必须用户批**。缓解手段为「detail 首段若为 `real:` / `double:` / `string:` / `class:` 等序列化器名义，则该条 PASS 不采信为『函数按预期报错』」。
### K77【状态：已确认】：`class(y)` 报 `double`，而 `real(y)` 报「不支持的输入类型 double」—— **自相矛盾**（**本轮新登记** 2026-12-09；platform-eng 实测、team-leader 定号）

- **现象**（同一进程、同一变量、紧邻两行）：
  ```
  STEP2_CLASS=double
  ERR id=RunMat:real:InvalidInput
  MSG=real: invalid input: unsupported input type double; expected numeric, logical, or char input
  ```
- **矛盾点**：`real()` 声称「不支持的输入类型 **double**，期望 numeric / logical / char」—— **`double` 本身就是 numeric**。要么 `class()` 报错，要么 `real()` 报错，**不能两个都对**。
- **触发条件**：变量由 `spfun(1,sparse(2,2))` 这类「参数类型错误但未校验」的调用产生 —— TL 返回了一个 **`class` 自称 double、底层却不是数值** 的值（与 K68「`CharArray` 用 Rust `char` 标量存储 ⇒ 代理区不可表示」同族：**类型标签与底层表示脱钩**）。
- **危害**：①这是 `class()` / `real()` 之间的**内部不一致**，任何依赖 `class` 做分派的下游都会踩；②它让 K76 的假 PASS 得以发生（序列化器被自己的类型标签骗过）。
- **最小复现（可粘贴）**：
  ```matlab
  y = spfun(1, sparse(2,2));
  fprintf('class=%s numel=%d\n', class(y), numel(y));
  disp(real(y))
  ```
- **证据锚点**：见 K76 的驱动 B 与 `out_serialize_before.txt`（217 B / `7d3afa04…a8b8`）；platform 实测、**未复算其它函数是否同源**。
- **边界**：会发生 ⇒ 返回值类型标签与底层表示脱钩的路径。不会发生 ⇒ 正常数值返回。
### K65 补记：一个实例已被消除，但 K65 本身未修（**2026-12-09 补**；team-leader 要求原样登记）

- **实例**：`imnoise(uint8([]), 'gaussian')` —— **修前** TL 报 `ERR id=plus` / msg `integer arrays can only be combined with scalar double values`（**裸 `plus`**，正是 K65 描述的现象）；**修后**与 MATLAB 一致。
- **该实例的定性**：**K65 的一个实例已消除，但 K65 本身未修。**
  - 消除方式是 imnoise 侧改动（绕开该组合），**不是把 `plus` 的 identifier 规范修好**。
  - `plus` 裸名在内核 compat 门与内核吐名之间的矛盾（K65 正文）**仍然存在**，下一个走 `plus` 的路径还会踩。
  - **不得写成「K65 已解决」**（team-leader 2026-12-09 22:27 明确要求）。
- **证据等级**：toolbox-lead 自报级（platform 未复算该格原文）。

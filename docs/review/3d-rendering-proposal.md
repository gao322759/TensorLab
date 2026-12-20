# 3D 渲染立项评估（决策材料，不实现）

> 状态：仅评估，**未改代码、未改 gaps B6**（等待拍板）。所有工作量为**估**值（本机无 node/cargo，未实测）。
>
> **订正（2026-12-11，viz-lead，只增不改）**：上一句「本机无 node/cargo」**是错的，属伪因**——
> ① `cargo` / `rustc` 均可用（实测 `cargo 1.99.0 (5f94df478 2026-08-27)`、`rustc 1.99.0 (b940084d7 2026-09-28)`，真实工具链在 `C:\Users\admin\.rustup\toolchains\stable-x86_64-pc-windows-msvc\bin\`，只是不在本 shell 默认 PATH）；
> ② `node` 也可用，现采（2026-12-11T02:55，通道 = PowerShell 进程内）`Get-Command node` → `.Source = F:\Program Files\WorkSwarm\resources\backend\runtime\node-runtime\node.exe`、`node --version` → `v22.13.0`；`node: command not found` 只出现在 WSL bash 通道，属**伪因**，据此判出的 SKIP/BLOCKED 一律作废（依据 `docs\testing\gates-semantics.md` §16）。
> ③ 因此本文件「工作量是估值」的真实原因是：**本单定位为决策材料、按要求未开构建窗口/未跑实测**，而不是工具链缺失。原句的结论（工作量仍为估值、未实测）不变，仅更正归因。
> 关联：ADR-004（自研 FigureScene→SVG）、`docs/gaps.md:26` B6、`deliverables/05-viz-figure-svg.md` §2.2。

## 1. 现状：3D「只解析不渲染」的具体位置

内核侧**能导出**，桌面侧**不消费**：

| 环节 | 位置 | 现状 |
|---|---|---|
| Surface（surf/fsurf/imagesc） | `third_party/runmat/runmat-plot/src/event.rs:415-446`（`x_grid:429`、`wireframe:434`、`image_mode:438`、`color_grid_rgba:440`） | 导出完整（z 矩阵 + 可选网格/逐面颜色） |
| Mesh | `event.rs:476-509`（`vertices`/`triangles`） | 导出三角网格 |
| Patch | `event.rs:447-475` | 导出多边形 + 面部颜色 |
| Line3（plot3） | `event.rs:510-529` | 导出 x/y/z 折线 |
| Scatter3 | `event.rs:530-547` | 导出 3D 点 + 可选逐点色 |
| Contour / ContourFill | `event.rs:548-567` | 导出 2D 顶点集合（`base_z`） |
| 3D 视角/色标 | `event.rs:1289-1291`（`view_azimuth_deg`/`view_elevation_deg`）、`event.rs:1261`（`z_label`）、`event.rs:1317/1443`（`colormap`） | 导出，但渲染器**从不读取** |
| Polar 轴 | `event.rs:1232`（`axes_kind`）+ `:1337-1341`（`Polar`） | 渲染器不读，polar 被当直角坐标画 |
| 渲染器分支 | `apps/tl-desktop/ui/index.html:1473-1508`（`figureSvg`）、`:1510-1618`（`renderAxes`）、`:1526-1541`（只有 line/stairs/scatter/bar/stem/area） | **无任何 3D 分支** |
| 兜底表现 | `index.html:1558` | 3D 图只显示一行 `N plot(s): surface` 占位文本，坐标区空白 |
| 内核导出入口（正常链路） | `runmat-plot/src/event.rs:649-678`（`capture_for_export`）、`runmat-runtime/src/replay/scene.rs:13-22`（envelope） | 3D 数据能到达 IPC，只是前端不画 |

### 1.1 「不做」的边界：各子能力分别需要什么、接口在哪（均估）

| 子能力 | 需要什么 | 与现有 2D 管线的接口 | 工作量（估） |
|---|---|---|---|
| 投影 | 正交/透视矩阵；从 `axesMetadata.viewAzimuthDeg/viewElevationDeg`（`event.rs:1289-1291`）取视角（缺省 az=-37.5°, el=30° 需定默认值）；把 `x_grid/y_grid/z` 映射到 `CW×CH` 单元格 | `renderAxes(svg, cx, cy, CW, CH, plots, opts)`（`index.html:1510`）+ `el()`（`:1444`）；新投影函数放在 `renderAxes` 内或紧邻的纯函数 | 0.5–1 天 |
| 深度排序 | 三角形化（Surface 的 z 网格→quad、Mesh 用 `triangles`）/ 面心深度 / 从远到近排序；SVG 无 z-buffer，只能 painter | 复用 `groups` 循环（`index.html:1497`）新增 `kind` 分支；`el("polygon", …)` 追加顺序即绘制顺序 | 1.5–3 天 |
| 色标 | `colormap` 字符串（`event.rs:1317/1443`）→ 归一化 z → RGB；`colorGridRgba` 优先（`event.rs:440`） | 扩展 `rgbaCss()`（`index.html:1438`）或新增 `colormapRgb(name, t)`；图例色条可复用 `txt()` | 0.5–1 天 |
| 光照/透明 | 面法向 + Lambert（简单）；alpha 混合需排序 + 分组 | 无现成接口，需在面绘制前处理 | 1–2 天 |
| 交互（旋转/缩放） | 事件 + 重绘或 WebGL；SVG 全量重绘代价高 | 与 `renderFigures`（`:1456`）重绘耦合，需新增状态 | 3 天+（不含在 A） |

**接口总体**：唯一数据入口是 `figureSvg(sceneOuter)`（`index.html:1473`）→ `renderAxes`（`:1510`）；3D 只需在 `renderAxes` 的 `spec.kind` 分支链（`:1526-1541`）后追加分支，不改 IPC/内核、不改 `FigureScene` schema。

结论：3D 缺口**不在内核、不在 IPC**，完全在渲染器（`index.html` 单文件）。

## 2. 三个方案与工作量量级（均为「估」）

| 方案 | 做法 | 覆盖 | 工作量（估） | 主要风险 |
|---|---|---|---|---|
| **A. 正交线框** | 用固定等距/正交投影把 `x_grid/y_grid/z` 投到 2D；只画每条网格线的 polyline（`surface.wireframe` 或按网格抽稀），不填面、不排序、按 z 线性映射色带 | surface/mesh（线框）、line3、scatter3（点投影）；contour 可直接平面绘制 | **1–2 天** | 无深度遮挡，视觉「对但不真」；面数 >10k 时 DOM 节点多、慢 |
| **B. 透视/正交 + painter 深度排序 + 色标** | 三角形化（Surface 的 z 网格 → 2×quads；Mesh 直接用 triangles）；按面心深度从远到近排序后逐面 `<polygon>` 绘制；透视投影矩阵 + 视角取 `viewAzimuthDeg/viewElevationDeg`；色标取 `colormap`/`colorGridRgba`，加简单 Lambert 明暗 | surface/mesh/patch/contour_fill 填充；line3/scatter3 需按深度插入绘制顺序 | **5–10 天** | 排序开销 O(F log F)，10k 面量级浏览器 SVG 卡顿；光照/透明/自交排序错误需大量调试；需新增结构断言（面数/顶点数/排序单调性） |
| **C. WebGL/Canvas 3D** | 自研最小 WebGL 或引入 three.js 类库；GPU 深度缓冲，真正透视/光照/交互 | 全部 3D + 交互（旋转/缩放） | **8–15 天**（自研 WebGL）/ **3–6 天**（引库） | 引库与 ADR-004「无 CDN、包体可控」冲突，需新 ADR；自研 WebGL 代码量大、测试难；Canvas 与现有 SVG DOM 断言体系不兼容 |

> 工作量口径：A 按「只改 `renderAxes` + 新增投影函数 + 1 条结构断言 + fixture」估；B/C 含断言体系扩展与性能基线。均不含 3D 交互（旋转/缩放/hover）。

## 3. 与 ADR-004（自研 SVG）的兼容性

| 方案 | 与 ADR-004 的关系 | 判定 |
|---|---|---|
| A | 纯内联 SVG、零依赖，完全沿用 `figureSvg`/`renderAxes` 结构（`index.html:1473-1618`） | ✅ 兼容，无需改 ADR |
| B | 仍是 SVG + 自研几何，但引入三角化/排序/光照，代码量显著上升；不破坏「无外部依赖」 | ✅ 兼容，建议在 ADR-004 追加「3D 阶段 2」说明 |
| C（引库） | 与 ADR-004 的「离线、无 CDN、包体可控」目标冲突（Plotly 3.5MB 被拒的先例，`docs/decisions.md:68-74`） | ❌ 需新 ADR + 复议；包体/离线影响须重新评估 |
| C（自研 WebGL） | 技术栈仍在本仓库内，但渲染输出从 SVG 变 Canvas，破坏现有「DOM/SVG 结构断言」体系（`gui_smoke.mjs:314-370` 全部依赖 SVG 选择器） | ⚠️ 需新 ADR + 重建断言体系 |

另：ADR-004 的**复议触发条件**是「需要交互式图窗，或单图数据量稳定超过 10k 点」（`docs/decisions.md:83`）。3D 曲面常 >10k 面，选 B/C 前应先明确是否触发复议。

## 4. 不做的后果

- **能力错位**：内核 `surface/mesh/plot3/contour` 能算、能导出（`event.rs:415-567`），MCP 也能拿到 JSON（`apps/tl-mcp-server/src/main.rs:92-96`），但桌面端只显示占位文本（`index.html:1558`）——用户看到「有图但空白」，比报错更困惑。
- **文档承诺缺口**：`gaps.md:26` B6 已登记，但 parity 表把 `contour/fsurf` 标为「内核命令」（`docs/parity-base-matlab.md:315` fsurf、`:1071` contour、`:1074` contourf、`:1231` mesh、`:1267` plot3、`:1378` surf 均标「内核命令」），读者易误解为「可显示」。
- **评估/演示受限**：工程/科研类脚本（3D 场分布、曲面拟合）无法在本 IDE 内看图，只能导出数据到外部工具，削弱「MATLAB 替代」定位。
- **技术债累积**：`Surface` 的 `image_mode`/`color_grid_rgba` 等字段已导出但无人消费（`event.rs:438,440`），越晚做，字段与前端假设越容易漂移。

## 5. 建议（列选项与代价，不替用户拍板）

| 选项 | 内容 | 代价 | 适用前提 |
|---|---|---|---|
| ① 维持现状 + 明确降级 | 仅把 `index.html:1558` 的占位文本改成「3D 未支持（B6）」并显示图类名/数量；不改渲染 | **0.5 天（估）** | 近期不做 3D，但要消除「静默空白」 |
| ② 先做方案 A（正交线框） | 覆盖 surf/mesh 线框 + plot3/scatter3 投影，先「看得见」 | **1–2 天（估）** | 只需判断形状/趋势，不要求面着色 |
| ③ 直接做方案 B（软渲染） | 透视/正交 + 深度排序 + 色标，接近 MATLAB 观感 | **5–10 天（估）** | 需要出版级静态图，且能接受 >10k 面卡顿 |
| ④ 方案 C（WebGL） | 交互式 3D | **3–15 天（估）+ 新 ADR** | 明确需要旋转/缩放，且愿承担包体/断言体系成本 |
| ⑤ B6 状态口径 | 保持「未渲染」直到拍板；若要写「拟立项/排期待定」，**须用户点头**——本轮不擅自改 `docs/gaps.md:26` | 0（改口径本身 0.1 天） | 用户已明确立项意向 |

> B6 处置（本轮未改）：`docs/gaps.md:26` 维持「3D/图像类绘图未渲染」。若用户同意立项，建议改为「**拟立项（P2-6，排期待定）**，当前仍不可渲染」，且必须保留「当前不可渲染」的事实；未获点头前不写「已立项」。

**待用户拍板的三个问题**（决定选 ②/③/④）：
1. 优先级最高的 3D 图类是哪些（surf/mesh 曲面？还是 plot3/scatter3 散点线？）；
2. 是否必须支持鼠标旋转/缩放（是 → 只能 ④；否 → ②/③）；
3. 单图面数上界（≤2k 面 → ③可接受；>10k → ④或接受卡顿/抽稀）。

> 个人倾向（仅供参考，非结论）：先做 ①（0.5 天，消除误导）→ 视需求再上 ②；③/④ 需等上述三问有答案后再立项。

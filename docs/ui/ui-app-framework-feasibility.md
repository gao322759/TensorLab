# UI / 交互 / App 技术框架可行性草案

> 状态：**可行性评估 + 技术框架草案（只读评估，不实现、不 commit）**
> 裁决回填（2026-12-06 / task-12）：对象图归属 = **方案 B（Engine 侧常驻 HG2 对象图 + 改写 runmat `get`/`set`/`findall` builtin）**；跨层分工：内核侧 = numeric-core-lead，L8 宿主接口 = app-ide-lead。
> 作者：app-ide-lead（应用与三端负责人）
> 触发：用户问「UI / 交互 / app 能否设计技术框架」，涉 uitools / uicomponents / guide / charts 及 app 打包。
> 边界：本文只做设计评估与证据引用，不含任何代码改动；冻结契约（RunReport / 流标签）不动。
> 上游依据：`docs/ui/matlab-r2026a-ui-plan.md`、`docs/ui/integration-assessment.md`、`docs/ui-desktop.md`、`docs/parity-base-matlab.md`、`docs/gaps.md`、`docs/decisions.md`、`apps/tl-desktop/src-tauri/src/lib.rs`、`crates/tl-types/src/payload.rs`、`third_party/runmat/runmat-plot/src/gui/*`。

---

## 0. 明确判断（先给结论）

**可以设计，但需 X / Y / Z 三件前置，且不是「现有 SVG 快照 + 加几个控件」的增量，而是一次架构跨越。**

- **X｜常驻图形对象图（HG2 句柄属性模型）**：新建一个**跨 run 存活、可寻址、可读写、可事件驱动**的对象图（figure / axes / uicontrol / uipanel / uitable … + `get`/`set`/`findall`/`findobj`/`gobjects`）。这是当前架构的最大缺口——现行模型是「每次 `run` 产出一份**一次性 FigureScene 快照**」（ADR-007：渲染载荷 ≠ round-trip 载荷），根本没有可回写、可被 m 再次访问的对象实体。**归属裁决（用户 2026-12-06）= 方案 B：对象图常驻 Engine（`RwLock<Graph>` 挂 `Engine`），`get`/`set`/`findall` builtin 改写 runmat 内核直接读写它。**
- **Y｜事件 / 回调循环 + 与引擎的协作**：事件泵放宿主侧，但**回调执行必须 marshal 回单线程引擎**（64 MiB 大栈线程，ADR-006）。基础回调（click → 跑一次 m 回调）用现有 `run` 通道即可；但 `uiwait`/`uiresume`、timer、`ValueChanged` 高频回调需要**内核配合**（详见 §4，受 K12 / K43 / K19 约束）。
- **Z｜渲染后端选型 + 独立 IPC 契约**：渲染后端二选一（继续自研 SVG / 复用 runmat-plot 的 wgpu+egui，见 §2.2 权衡）；且**必须新增一套独立 UI/事件 IPC 契约**（对象属性、UI 事件），与已冻结的 `RunReport v0.1` **解耦、单独版本号**，绝不动冻结契约。**Z 前置（裁决 B 后）= Engine 侧常驻 HG2 对象图 + `get`/`set`/`findall` builtin（改写 runmat 的 `get`/`set`/`findall`）；跨层分工：内核侧（runmat builtin 改写）= numeric-core-lead，L8 宿主接口（对象图装配 / 三端 / 事件）= app-ide-lead。**

一句话：**骨架可设计、路径可分段落地，但「对象图 + 事件协作」是硬前置，「渲染后端」是选型项，「契约」是红线。** GUIDE(6)/App Designer(3) 的可视化设计器不在近期范围，只做运行期宿主兼容。

> **裁决回填（2026-12-06 / task-12）**：对象图归属定为 **方案 B —— Engine 侧常驻 HG2 对象图（`RwLock<Graph>` 挂 `Engine`）+ 改写 runmat 内核 `get`/`set`/`findall` builtin 直接读写**。跨层分工：内核侧（builtin 改写，属上游/数值内核层）= **numeric-core-lead**；L8 宿主接口（对象图装配、三端一致性、事件回路、契约）= **app-ide-lead**。原「对象图归属二选一（未定）」表述**作废**，方案 A 作为被否备选记档（见 §4.3）。内核实现不在本任务，属后续独立工作流。

---

## 1. 现状盘点（证据）

### 1.1 三端与桌面端结构（Tauri 2）

- 桌面端 = **Tauri 2 + 单个静态 HTML**，前端 `apps/tl-desktop/ui/index.html`（`tauri.conf.json` 的 `frontendDist: "../ui"` 编译期内嵌；无 npm / 无构建 / 无 CDN）。
  - Rust 侧：`apps/tl-desktop/src-tauri/src/lib.rs`（`run` / `stop` / `vars` / `app_info` / `read_text_file` / `write_text_file` / `debug_*`）。UI 线程不跑引擎，`spawn_engine_thread()` 起 **64 MiB 栈线程**独占 `Engine`，`mpsc` 收发（ADR-006）。
  - 能力清单：`src-tauri/capabilities/default.json` = `core:default + dialog:*`；文件读写走自研命令不走 `tauri-plugin-fs`（ADR-010）。
  - 打包：`tauri.conf.json` 的 `bundle.active=true, targets:"all"`，wix zh-CN，`packaging/build-windows.ps1|build-unix.sh`——即**宿主应用自身**已有安装包能力。
- 三端入口统一：`crates/tl-commands/src/lib.rs`（L8 门面：`run_source` / `repl_line` / `repl_line_at_debug` / `host_command` / `demos`）。CLI、桌面、MCP 都只 import 本 crate。
- MCP：`apps/tl-mcp-server`，stdio JSON-RPC 2.0，**5 工具 = `run` / `eval` / `plot` / `vars` / `reset`**（`main.rs:63-70`）。

### 1.2 IPC 契约现状（冻结，红线）

`crates/tl-types/src/payload.rs`：`PAYLOAD_VERSION = "v0.1"`，冻结形状：

- `RunReport { events, resultText, error, warnings, variables, figures, durationMs, usedJit }`
- 事件流 `StreamEntryPayload`：tag = `output` / `error` / `clearConsole`（**camelCase，由 `stream_entry_tags_are_camel_case` 钉死**）
- `FigurePayload { handle, sceneJson }` —— 注意 `handle` 只是**内核 figure 句柄号**，`sceneJson` 是一次性快照，**没有跨 run 的属性回写通道**。
- 契约语义是「形状版本」：任何字段增删改名 / 流标签变化必须升版本 + CHANGELOG（`docs/ui-desktop.md`、`payload.rs` 注释）。

> 这条决定了：UI/交互新增的「对象属性读写 + 事件」**不能塞进 RunReport v0.1**，只能另开契约（Z）。

### 1.3 runmat-plot `gui/` 能力（渲染后端候选的真实边界）

读了 `third_party/runmat/runmat-plot/src/gui/mod.rs` 及子模块：

| 模块 | 真实状态 | 能否复用为「通用控件框架」 |
|---|---|---|
| `native_window.rs` | 真实实现：跨平台原生窗口 + WGPU 渲染引擎（注释："world-class WGPU rendering engine"） | 只承载**图窗**，不是控件系统 |
| `plot_overlay.rs` / `overlay/`（egui） | 真实：egui overlay 画工具栏/轴标签/网格/标题，`PlotOverlay` 结构含 toolbar/sidebar/axes rect 缓存 | 只覆盖**图窗工具条 + 标注** |
| `product_ui.rs` | 真实：egui 工具栏原语（text/icon/primary 按钮、主题 token） | 只是 toolbar 按钮原语，无输入框/表格/布局 |
| `controls.rs` | **`pub struct PlotControls { /* TODO: Implement */ }` 占位** | ❌ 空壳 |
| `widgets.rs` | **`pub struct PlotWidget { /* TODO: Implement */ }` 占位** | ❌ 空壳 |
| `lifecycle.rs` / `window.rs` / `thread_manager.rs` | 窗口生命周期/线程管理 | 基础设施，非控件 |

**结论**：runmat-plot 是「**绘图 + 图窗工具栏 overlay**」的库，**不是通用 GUI 控件框架**；`controls`/`widgets` 仍是 TODO 占位。复用它能拿到的是「wgpu 高性能 2D/3D 绘制 + egui 工具栏」，拿不到 uicontrol/uitable/uipanel 这一层。

### 1.4 覆盖现状（`debug/parity-base-matlab.md` §三按子目录表，2026 当前快照）

> 注：任务书里的 `uitools 105 / uicomponents 25 / guide 6 / charts 16` 是较早的口径；**以当前 `parity-base-matlab.md` 实测为准**：`uitools 111`、`charts 18`，其余一致。

| 子目录 | 函数数 | 已覆盖 | 覆盖率 | 说明 |
|---|---:|---:|---:|---|
| `graphics` | 457 | 133 | 29.1% | 含 `get`/`findobj`/`gobjects`/`figure`/`axes` 等内核命令，但**对象模型不完整** |
| `uitools` | 111 | 6 | 5.4% | dialog 类少量有，交互工具几乎全缺 |
| `uicomponents` | 25 | 0 | **0.0%** | `uibutton`/`uicheckbox`/`uidropdown`/`uieditfield`/`uigridlayout`/`uigauge`/`uihtml` 等全未实现（`uitable` 属 graphics 侧，同样未实现） |
| `guide` | 6 | 0 | **0.0%** | `guide`/`guidefunc`/`gui_mainfcn` 等全未实现 |
| `charts` | 18 | 2 | 11.1% | 只有 `fcontour`/`fsurf` 命中，`ezplot`/`fplot` 等未实现 |
| `appdesigner` | 3 | 0 | **0.0%** | `appdesigner`/`mlappfinfo` 未实现 |

逐函数确认（同文件明细）：`uicontrol` / `uimenu` / `uicontextmenu` / `uiaxes` / `findall` = **未实现**；`get` / `findobj` / `gobjects` = 内核命令存在，但**缺少完整 HG2 属性/父子树语义**。

### 1.5 回调/事件基础设施（关键空白）

对 `crates/**/*.rs` grep `uiwait|uiresume|Callback|callback|uifigure|UIFigure` ⇒ **零命中**。
即：当前**没有任何 UI 事件循环、没有回调注册、没有 uiwait/uiresume、没有 uifigure 容器**。这是从零起建的部分。

### 1.6 相关内核坑（边界约束，引自 `docs/gaps.md`）

- **K12**：无**运行期**宿主函数注册 API；但**有链接期扩展开口**（`inventory::submit!` + `BuiltinFunction::new` 全 pub，`tl-kernel/src/debug.rs:228` 已在生产注册 `__tl_debug__`）。运行期是否真被 m 调到仍属「未实测探针」。
- **K43**：VM 匿名函数回调 **≈2.3 ms/次**（debug 构建实测）。→ 高频 UI 回调（滑块拖动、mousemove）在 m 层不可行。
- **K19**：普通函数调用路径 ≈4.4 ms/次（跨文件）/ 略省同文件。→ 每帧回调更不可行。

---

## 2. 分层框架草案

### 2.1 分层与 ASCII 框图

```
┌─────────────────────────────────────────────────────────────────────────────┐
│  F. App 打包层   宿主应用打包(Tauri MSI 已有) │ 用户 m App 打包(exportapp/mlapp 需新建) │
├─────────────────────────────────────────────────────────────────────────────┤
│  E. 事件/回调循环  事件泵(宿主Tauri/前端) → 事件队列 →【marshal到引擎线程】→ 调 m 回调 │
│                    uiwait/uiresume(需内核 blocking-builtin 配合, 见 §4)  │ timer  │
├─────────────────────────────────────────────────────────────────────────────┤
│  D. 布局引擎       uigridlayout / uiflowlayout / 绝对 Position / 锚定 + 尺寸约束求解    │
├─────────────────────────────────────────────────────────────────────────────┤
│  C. 控件层         uicontrol(pushbutton/edit/text/slider/checkbox/popup) / uipanel /   │
│                    uitable / uilabel / uiaxes / uimenu / uicontextmenu                  │
│                    —— 每个控件 = 对象图里的一个节点 + 属性集 + 命中区域(rect)            │
├─────────────────────────────────────────────────────────────────────────────┤
│  B. 渲染后端       [二选一] (B1) 自研 SVG(figureSvg 扩展)  |  (B2) runmat-plot wgpu+egui │
│                    输入: 对象图 → 场景快照 → 绘制(含控件 chrome + 图窗内容)              │
├─────────────────────────────────────────────────────────────────────────────┤
│  A. 对象图 / HG2   常驻 handle 图: 节点(类型/父子/属性/Z序/位置) + get/set/findall/       │
│     (句柄属性模型)  findobj/gobjects + 属性变更通知(→ 触发重绘/回调)                     │
│                    ★ m 世界与事件世界的【唯一真相源】(Rust 侧持有, 跨 run 存活)          │
└─────────────────────────────────────────────────────────────────────────────┘
        ▲ get/set/findall (m → A)              ▲ 事件(UI → E)           ▲ RunReport(已冻结,只读)
        │                                       │                        │
   runmat 内核 builtin 桥                 Tauri invoke / 原生事件        现有三端不变
```

### 2.2 各层职责与落点

| 层 | 职责 | 落点（现有代码复用/新建） | 备注 |
|---|---|---|---|
| **A 对象图/HG2** | handle 注册表、节点类型、父子树、属性 schema、`get/set/findall`、属性变更广播 | **新建**（建议独立 crate，如 `tl-hg`/`tl-ugraphics`，L8 门面暴露，Engine 侧共享 `RwLock<Graph>`） | 必须跨 run 存活；是最大新建量 |
| **B 渲染后端** | 对象图 → 场景 → 像素/DOM | 复用 `figureSvg()`（`index.html` ~250 行，ADR-004）并扩展控件 chrome；或接 `runmat-plot` wgpu/egui | 见下方权衡 |
| **C 控件层** | uicontrol/uipanel/uitable/uimenu… 的属性集与命中区域 | 新建（属性集映射到 A 的节点 schema） | 25 个 uicomponents + 部分 graphics 控件 |
| **D 布局引擎** | grid/flow/绝对定位 + 尺寸约束 | 新建（纯计算，可在 A 之后以 m 或 Rust 实现） | 先做绝对 Position，再做 uigridlayout |
| **E 事件/回调** | 事件泵、事件队列、回调 marshal、uiwait 阻塞语义、timer | 新建（宿主侧泵 + 引擎侧 blocking-builtin） | 与内核边界关键，见 §4 |
| **F App 打包** | 宿主打包 / 用户 App 打包 | 宿主已有（Tauri bundler）；用户 App 打包新建 | 见 §3 阶段 4 |

**渲染后端权衡（Z）**：

- **B1 继续自研 SVG**：复用现有 `figureSvg` 与单文件 `index.html`，零新依赖、与 Tauri WebView 同栈、2D 足够、改动最小；**弱点**：3D/交互重绘/大量控件性能一般，控件 chrome 要自己画 DOM/SVG。
- **B2 复用 runmat-plot（wgpu+egui）**：性能与 3D 强、工具栏 overlay 现成；**弱点**：与 Tauri WebView 是**两套渲染栈**（要么进程内嵌 wgpu 子窗口、要么独立原生窗口——`native_window.rs` 的主线程/EventLoop 约束在 macOS 很硬），`controls`/`widgets` 仍占位，集成成本最高，且会绕开已冻结的 WebView 范式。
- **草案倾向**：**近期走 B1（SVG）**保交付，**对象图 A 与渲染后端 B 解耦设计**，为未来切 B2 留接口（A 只输出抽象场景，不绑 SVG）。

### 2.3 与现有 IPC 的关系（契约红线）

- **不动** `RunReport v0.1` / 流标签。图窗渲染仍走 `figures[].sceneJson` 快照（向后兼容）。
- **新增**独立契约 `UIChannel v0.1`（示例，草案未定稿）：
  - `ObjProps { handle, class, parent, props: map }`（对象图快照/增量）
  - `UIEvent { handle, event: "ButtonPushedFcn"|"ValueChangedFcn"|"CloseRequestFcn", payload }`（控件 → 宿主 → 引擎）
  - 单独的 `PAYLOAD_VERSION_UI = "v0.1"`，与 `RunReport` 版本独立演进，各自 CHANGELOG。
- 三端一致性：MCP/CLI 无 GUI 时，UI 事件通道可空实现（控件对象图仍可在内存存在，供 `get/set` 与脚本逻辑）。

---

## 3. 最小可行子集 + 分阶段路线

**最小可行子集（MVP，先做这些）**：`figure` + `uicontrol`（pushbutton / edit / text）+ `uipanel` + **最小事件环**（click、编辑回车 → 回调）+ `get/set/findall` + **SVG 渲染**。用它可以跑通「点击按钮 → 执行 `disp('hi')` 回调 → 界面文本变化」与 `get(btn,'String')` 的闭环——证明对象图 + 事件 + 渲染三段打通。

| 阶段 | 内容 | 验收（真进程/结构断言） | 依赖/风险 |
|---|---|---|---|
| **P0 契约与骨架**（1–2 周） | 定义 HG2 对象图 schema（figure/axes/3 类 uicontrol 最小属性集）+ `UIChannel v0.1` 契约草案；确定 Engine 侧对象图（裁决 B）与渲染后端解耦接口 | schema 评审通过；契约有版本号 + CHANGELOG 占位；不动 RunReport | 无 |
| **P1 最小事件环（MVP）** | figure + uicontrol(pushbutton/edit/text) + uipanel；click/回车 → 回调（经 `run` 通道 marshal 到引擎线程）；`get/set/findall`；SVG/前端 DOM 控件渲染 | 真跑：按钮回调执行、`get(btn,'String')` 取值正确；前端结构断言（控件数/命中） | E 回调 marshal |
| **P2 布局 + 控件扩展** | `uigridlayout`/绝对 Position；slider/checkbox/dropdown/uitable；`ValueChangedFcn`（**节流**，见 §4 K43） | 布局结构断言；高频事件合并验证 | K43 节流 |
| **P3 uiwait/uiresume + 对话框 + timer** | 内核 blocking-builtin 协作；`msgbox`/`errordlg`/`questdlg` 等 uitools 对话框；timer | `uiwait` 阻塞-唤醒端到端实跑 | **需内核配合**（§4） |
| **P4 App 打包 + GUIDE/AppDesigner 兼容** | 宿主打包已具备；新增「用户 m App 打包」子集（exportapp 子集 / 独立窗口 app）；GUIDE(6)/appdesigner(3) 只做运行期宿主兼容，不做可视化设计器 | 打包产物可运行；clean-room 合规 | 成本最高，需裁定范围 |

---

## 4. 与内核 / 解释器边界（回调是否需内核支持，K12 / K43 影响）

**核心事实**：`crates/**/*.rs` 中 `callback|uiwait|uifigure` **零命中**，故这是新建子系统，且**回调无法只靠前端完成**——回调是 m 代码，必须回到引擎执行。

### 4.1 基础回调（不需要新内核能力）

`button clicked → run 回调` 可通过现有 `tl_commands::repl_line(_at)` 通道，把回调代码 marshal 到 64 MiB 引擎线程执行（与 `run` 命令同路）。**这条 MVP 路径不触及 K12/K43 的结构性阻塞**，只需保证对象图（裁决 B：Engine 内 `RwLock<Graph>`）是引擎与宿主共享的内存实体。

### 4.2 `uiwait`/`uiresume`/timer/高频 ValueChanged（需内核配合）

- **`uiwait` 语义 = 让解释器在 m 执行中途阻塞，等 UI 事件再恢复**。现有唯一同类先例是调试器的 **blocking builtin**（`tl-kernel/src/debug.rs` 的 `__tl_debug__`：发事件后在 `Condvar` 上阻塞，等宿主 `resume`）。`uiwait` 应复用同一模式：内核注册一个可阻塞、可被宿主唤醒的 builtin。
  - **K12 影响**：注册该 builtin 走的是**链接期 `inventory::submit!` 开口**（不需要运行期注册 API）——与 `__tl_debug__` 同法，**结构上可行**；但「链接期注册的宿主函数能否被 m 按名调用」仍属 `gaps.md` 记的**未实测探针**（`mex_probe.rs`），落地前需先跑探针定论。
- **K43 / K19 影响**：匿名回调 ~2.3 ms/次、普通调用 ~4.4 ms/次 ⇒ **高频事件（滑块拖动逐帧、mousemove）绝不能每帧回调 m**。必须：原生/前端先做即时视觉反馈（拖动中只改本地渲染），**只在离散事件（release / debounce 后）触发一次 m 回调**；`ValueChangedFcn` 默认节流。

### 4.3 对象图归属裁决（用户 2026-12-06 = 方案 B；A 为被否备选）

「m 的 `get/set/findall` 如何命中对象图」原为 A / B 两条互斥路线，**用户已于 2026-12-06 裁决 = 方案 B**（本任务仅回填裁决，内核侧实现不在本任务，属后续独立工作流）：

- **✅ 裁定采用：方案 B（Engine 侧常驻对象图 / 深耦合）** —— 常驻 HG2 对象图以 `RwLock<Graph>` 挂 `Engine`，**改写 runmat 内核 `get`/`set`/`findall` builtin 直接读写它**。**优点**：m 侧 `get/set/findall` 语义最自然、无「宿主函数对 m 可见」的注册问题（不需要走 K12 链接期开口去暴露对象访问）。**代价（已确认）**：**触碰内核分层**——改 runmat 内核属上游/数值内核层。
  - **跨层分工**：**内核侧**（改写 runmat `get`/`set`/`findall` builtin、对象图数据结构）= **numeric-core-lead**；**L8 宿主接口**（对象图装配、三端一致性、事件回路、契约）= **app-ide-lead**。须遵守「下游不得改上游产出、跨层缺陷/改动回退所属层」纪律。
- **❌ 被否备选：方案 A（L8 宿主侧对象图 / 低耦合）** —— 对象图常驻 L8 新建 crate，m 经宿主 builtin/命令访问，基础回调走宿主 `run` 通道。**否决理由（一句）**：B 更贴合宿主 `get/set/findall` 的语义一致性，但**确认触碰内核分层**——接受该跨层代价以换取 m 侧语义自然。此方案仅作备选记档，不采用。

> 本节已由「归属二选一（未定）」改为「**裁决 = B**」；内核侧 `get/set/findall` 的改写实现不在本任务范围（后续独立工作流，由 numeric-core-lead 承接）。

### 4.4 渲染后端与内核的边界

渲染后端（B）只消费对象图快照，**不反向改内核数值**；`figure`/`axes`/`plot` 等内核绘图命令产出仍归内核（numeric-core / viz 的 Figure 域）。app-ide 只负责「把对象图装配到三端 + 控件 + 事件」，**不实现数值渲染/绘图算法**（属 viz / numeric-core）。

---

## 5. 风险与开放问题

| # | 风险/开放问题 | 影响 | 建议 |
|---|---|---|---|
| R1 | 对象图是**全新常驻子系统**，与现有「一次性 FigureScene 快照」模型正交 | 工作量被低估的风险 | 单独立项，P0 先出 schema 评审 |
| R2 | 回调 marshal 与「引擎单线程 + 调试暂停占线程」竞争 | 事件期间 run 被拒/卡死 | 复用 `debug` 的暂停/拒绝语义；事件泵与 run 串行化 |
| R3 | `uiwait` 依赖未实测的链接期 builtin 注册（K12 探针） | P3 可能受阻 | 先跑 `mex_probe.rs` 定论再排期 |
| R4 | K43 高频回调 ~2.3ms/次 | 交互手感 | 前端本地即时反馈 + 回调节流 |
| R5 | B2（wgpu/egui）与 Tauri WebView 双栈、且 macOS 主线程 EventLoop 约束 | 集成成本高 | 近期走 B1；对象图（裁决 B）与渲染后端解耦留口 |
| R6 | GUIDE/App Designer 属可视化设计器 + clean-room 红线 | 不应承诺 | 仅做运行期宿主兼容，明确不做设计器 |
| R7 | `uicomponents 0%`、`uitools 5.4%`、`guide/appdesigner 0%` | 覆盖率基数极低 | 分批：MVP 先 figure+3 控件，再扩 |

---

## 6. 证据索引（本草案引用）

- Tauri2 目录/线程模型：`apps/tl-desktop/src-tauri/src/lib.rs`（`spawn_engine_thread` 64 MiB、`run`/`vars`/`stop`、`mpsc`）、`tauri.conf.json`（`frontendDist:"../ui"`、`bundle.targets:"all"`）、`capabilities/default.json`、`packaging/build-*.{ps1,sh}`。
- 桌面端现状：`docs/ui-desktop.md`（布局、`figureSvg()`、控制台 REPL、调试、capabilities）、`docs/ui/integration-assessment.md`（三步集成、DOM 契约、ADR-004/005 保留）。
- IPC 冻结契约：`crates/tl-types/src/payload.rs`（`PAYLOAD_VERSION="v0.1"`、`RunReport`、`StreamEntryPayload` tag、`FigurePayload{handle,sceneJson}`）、`stream_entry_tags_are_camel_case` 测试。
- L8 门面：`crates/tl-commands/src/lib.rs`（`run_source`/`repl_line`/`repl_line_at`/`host_command`/`demos`/timeout）。
- runmat-plot `gui/` 能力：`third_party/runmat/runmat-plot/src/gui/{mod,native_window,plot_overlay,product_ui,controls,widgets}.rs`（`controls`/`widgets` 为 TODO 占位；`native_window` 为 WGPU 窗口；`plot_overlay` 为 egui 图窗 overlay）。
- 覆盖现状：`docs/parity-base-matlab.md` §三（graphics 457/133、uitools 111/6、uicomponents 25/0、guide 6/0、charts 18/2、appdesigner 3/0；`uicontrol`/`uimenu`/`uicontextmenu`/`uiaxes`/`findall` 未实现）。
- 内核边界：`docs/gaps.md`（K12 无运行期注册 API / 有链接期开口；K43 匿名回调 ~2.3ms/次；K19 调用 ~4.4ms/次）、`docs/decisions.md` ADR-004/005/006/007/009/010。
- MCP 5 工具：`apps/tl-mcp-server/src/main.rs:63-70`（run/eval/plot/vars/reset）。
- **裁决记录（task-12 回填）**：用户 2026-12-06 裁定对象图归属 = **方案 B**（Engine 侧常驻 HG2 对象图 `RwLock<Graph>` + 改写 runmat `get`/`set`/`findall` builtin；跨层分工：内核侧 numeric-core-lead / L8 宿主接口 app-ide-lead）；方案 A 为被否备选。

---

### 附：一句话给非技术读者的版本

现在的 TensorLab 能「写脚本 → 出图」，但还没有「能点的界面 + 会响应的按钮」。要设计 UI 技术框架**可以**，但要先补三块地基：**记住每个控件状态的对象表（X）**、**点击后能把 m 代码叫回来跑的回路（Y，`uiwait` 要内核配合）**、**选好用什么画界面并定一套新契约（Z，不能改冻结的老契约）**。建议先做「一个图窗 + 一个按钮 + 一个文本框，点了能跑一句代码」的最小闭环，再逐步加布局、表格、对话框与打包。

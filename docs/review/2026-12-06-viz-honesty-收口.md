# 可视化诚实性收口（errorbar / histogram / 3D B6）

- 任务：`TL-VIZ-HONESTY`（可视化诚实性收口）
- 负责人：viz-lead
- 日期：2026-12-06
- 结论：**GO**（errorbar 真实误差棒、直方图 bin 边界语义已实现并有结构级证据；3D 等 11 类明确降级并登记）
- 改动边界：仅可视化管线（`apps/tl-desktop/ui/index.html` 的 FigureScene→SVG 渲染器 + 其 GUI 测试/夹具 + 文档）。**未改内核、未改上游 schema、未引外部绘图库**。

---

## 0. 方法与证据基线

| 证据类型 | 命令 / 位置 | 结果 |
|---|---|---|
| 结构级 GUI 断言 | `node apps/tl-desktop/ui/tests/gui_smoke.mjs --expected-version 0.7.0` | **24 passed, 0 failed**（改动前 21 passed / 改动前新增断言 2 failed） |
| 内核真机导出 | `target/debug/tl-mcp-server.exe` 的 MCP `plot` 工具（JSON-RPC over stdio） | 真实导出 `error_bar` / `bar+histogram_bin_edges` / `surface` 三类 payload，字段与渲染器读取一致 |
| 载荷契约 | `third_party/runmat/runmat-plot/src/event.rs:233-585`（`ScenePlot`，`tag="kind"`, `snake_case`）、`:1992-2054`（Bar / ErrorBar 导出） | 渲染器字段逐项对齐（见 §2 对照表） |
| 直方图语义来源 | `runmat-runtime/src/builtins/plotting/ops/histogram.rs:436-440` | `BarChart::new(labels, render_counts)` + `set_histogram_bin_edges(edges)`；`values` 长度 = `edges` 长度 − 1 |
| 覆盖表算术 | `docs/gaps.md`「B6 附」 | 18 = 7（已渲染）+ 11（已降级）✓ |

> 说明（2026-12-06 更正）：**上一版报告里「本机 `cargo`/`rustc` 不在 PATH」的结论是错的，特此更正。**
> 实际 `cargo`/`rustc` 均可用，只是不在本 shell 的默认 PATH 里（该 PATH 未含 rustup 的 bin 目录），当时未做绝对路径自查：
> - `%USERPROFILE%\.cargo\bin\cargo.exe --version` → `cargo 1.99.0 (5f94df478 2026-08-27)`
> - `%USERPROFILE%\.cargo\bin\rustc.exe --version` → `rustc 1.99.0 (b940084d7 2026-09-28)`
> - 真实工具链位置：`C:\Users\admin\.rustup\toolchains\stable-x86_64-pc-windows-msvc\bin\cargo.exe`（`.cargo\bin` 下是 rustup shim）
>
> **相关 crate 测试（存在）**：`apps/tl-desktop/src-tauri/tests/gui_smoke.rs`，测试名 `desktop_ui_smoke_test_passes`
> （测试体只 spawn `node ui/tests/gui_smoke.mjs`，并把 `CARGO_PKG_VERSION` 作为 `TL_EXPECTED_VERSION` 传入）。
> - `cargo test -p tl-desktop --test gui_smoke --no-run` 实际输出：`Blocking waiting for file lock on build directory`
>   —— 同时刻 `cargo build -p tl-cli`（PID 12516，23:10:28 起）正持有 `target/` 构建锁，不是工具链缺失；为避免与批次内其它成员的构建抢 CPU/锁，我停止了自己排队的 cargo 任务（PID 12576）。
> - 改用**同源已构建测试二进制**运行（Rust 侧本次未被修改，行为等价于 `cargo test` 该用例）：
>   `target\debug\deps\gui_smoke-c44d338b7c5a0199.exe --nocapture`
>   → `24 passed, 0 failed` + `test desktop_ui_smoke_test_passes ... ok`
>   + `test result: ok. 1 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 4.75s`。
> 因此 GUI 证据是「已构建二进制 + headless Edge」+「crate 级测试二进制」，不是静态推断；未重新编译 Rust 的唯一原因是构建锁被占用，且本次改动不含 Rust 代码。
>
> **同类更正**：上一版「本机 git CLI 不可用」也是错的。`git` 位于 `D:\Program Files\Git\cmd\git.exe`
> （`git version 2.34.0.windows.1`，`git rev-parse --short HEAD` → `64ac33b`），只是**不在 PATH**上，
> 用 `where.exe git` / `Get-Command git` 都查不到，需要绝对路径调用。真实 `git status` / `git diff --stat` 见 §4。

> **运行环境口径补记（2026-12-11，viz-lead；依据 platform-eng-lead 2026-12-11T04:04 口径更正与 `docs\testing\gates-semantics.md` §16，只增不改）**
>
> - 本报告 §0 表格里那条 `node apps/tl-desktop/ui/tests/gui_smoke.mjs --expected-version 0.7.0` 证据（2026-12-06 采集）**当时未记录 node 的解析路径与版本**。按 §16.2「只记版本不记路径 = 没记」，该次运行环境属**历史值，不跨期比较**：不得用它的通过数（24）与 2026-12-07 之后任何门禁计数直接相加/相减。
> - 补采（2026-12-11T02:55，通道 = PowerShell 进程内）：`Get-Command node` → `.Source = F:\Program Files\WorkSwarm\resources\backend\runtime\node-runtime\node.exe`，`node --version` → `v22.13.0`；`where.exe node` 三处 = 上述 node-runtime、`D:\Program Files\nodejs\node.exe`、`C:\Users\admin\.jiuwenswarm\runtime\npm\global\node.exe`。**该补采值只描述 02:55 时刻，不能回填成 12-06 的版本。**
> - 「本机无 node」是**伪因，已作废**：`node: command not found` 出自 WSL bash 通道；同一份 raw 的 Windows 侧有 `node | v22.22.2`（承载者未定位）。本条针对的是「node 缺失 ⇒ SKIP/BLOCKED」这类判定，与本报告的 GUI 证据无关——本报告的证据是「已构建二进制 + headless Edge」实跑，`24 passed / 0 failed` 是脚本自身汇总行，不是门禁 SKIP。
> - 「node 降级」不成立（真因是 PATH 顺序）；本报告未写过 node 版本，故无「降级」表述需订正。
> - **同名不同义（2026-12-11T04:15 补，强调）**：`24 passed / 0 failed` 只是 `gui_smoke.mjs` **自身的断言汇总行**——它既不进 `cargo test` 的 `test result:` 计数，也**不是**门禁的 `PASS`/`SKIP` 计数。同类陷阱如 `SKIPPED=6966`（manifest 过滤后的跳过数）：看着都像「通过/跳过」计数，实际分属不同层、不同分母。凡引用 `24`，须同时写明「脚本自身断言数（2026-12-06，node 路径/版本未记 ≠ 不跨期比较）」。
> - **分层补充（2026-12-11T04:15，采纳 platform-eng-lead 补充边界）**：历史 `gui` 阶段的 `SKIP` 来自**门禁脚本层**（`tools\gates.ps1` 的 `Invoke-Skip`，compare/gui 两处调用点），触发条件是 `Test-CommandExists node` 为假；而 `node` 在本机**一直存在**（三处可解析）⇒ **直接原因是当次通道解析不到 `node`（如 WSL bash 通道），不是本机缺 node**。测试程序内部（`gui_smoke.rs`）无 skip 分支（`panic!`），两层不可混写。

---

## 1. 逐项收口

### 1.1 errorbar

**改动前真实状态（实测，非推测）**

`gui_smoke.mjs` 新增断言在改动前运行，输出原文：

```
FAIL figure renders real error bars from the kernel error_bar payload:
     errorbar axes title missing (group only has: "1 plot(s): error_bar")
```

结论：内核下发的 `error_bar` plot **完全没有图元**，子图里只剩占位文本 `1 plot(s): error_bar`——
既没有误差棒，也没有折线，更谈不上 `err_low`/`err_high`。

**改动后真实状态**

`apps/tl-desktop/ui/index.html` `renderAxes` 新增 `error_bar` 分支：

- `x/y` 取点；`err_low`/`err_high` 按**幅度**语义（下端 = `y − err_low`，上端 = `y + err_high`，
  与 `runmat-plot/src/plots/errorbar.rs:385-386` 的原生渲染一致）；
- `orientation` 支持 `Vertical` / `Horizontal` / `Both`；`x_err_low`/`x_err_high` 非零时画横向误差棒；
- cap 半宽由 `cap_width`（像素）换算到对应轴数据单位后绘制；
- `marker_style` 非空时才画中心点，`line_style` → 虚线段；
- 误差棒端点计入轴范围（否则端点会被裁掉）。

**结构级断言（`gui_smoke.mjs`，真实跑通输出）**

```
ok   figure renders real error bars from the kernel error_bar payload
```

断言内容（不是「截图看着对」）：

- 3 个子图、viewBox = `0 0 1240 270`；
- 误差棒线段 **12 条** = 4 点 ×（1 竖线 + 2 cap），其中竖线 4 条、cap 8 条；
- **每个竖线端点 y 必须与某个 cap 的 y 重合**（cap 不能悬空）；
- 不对称方向必须生效：`err_low` 全 0.5 → 下端最低的是第 1 个点；`err_high` 含 1.0 且 `y=5` → 上端最高的是第 4 个点；
- cap 长度 > 0（不是退化成点）；payload `marker_style=null` → 中心圆点数为 0。

**结论**：**已实现（结构级）**。文档：`docs/gaps.md` B6 行 + 「B6 附」B6-1、`docs/ui-desktop.md` §三 渲染。

---

### 1.2 histogram（内核以 `bar` + `histogram_bin_edges` 下发）

**改动前真实状态（实测输出原文）**

```
FAIL histogram follows bin edges and 3D kinds degrade explicitly:
     x ticks are not bin edges: ["0","0.6","1.2","1.8","2.4","3"]
```

结论：直方图被当成「按索引的普通柱状图」画——x 轴是 `0..3` 的等距数值刻度，**bin 边界完全丢失**；
柱宽按「索引均分」而不是真实 bin 宽（非等距 bin 会被画错宽度）。

**改动后真实状态**

- 识别 `bar` 携带 `histogram_bin_edges`（长度 = `values` 长度 + 1）时走直方图语义：
  柱中心 = 相邻边界均值，柱宽 = bin 宽 × `bar_width`，x 域取首尾 bin 边界；
- x 刻度直接取 bin 边界值（bin 数 ≤ 8 时），否则退回等距刻度；
- y 域强制包含 0（此前 `ymin=1, ymax=5` 时轴下端落在 0.68，柱子被截断、柱高不再正比于计数——顺带修正）。

**结构级断言（真实跑通输出）**

```
ok   histogram follows bin edges and 3D kinds degrade explicitly
ok   kernel-exported error_bar / histogram / surface scenes render from the raw payload
```

断言内容：

- `edges=[0,1,3,4,5]` → x 刻度必须严格等于 `["0","1","3","4","5"]`（不是等距数值）；
- 4 根柱，柱宽比 = bin 宽比 `[1,2,1,1]`（容差 0.05 px）；
- 柱高比 = counts 比 `[1,5,1,1]`（容差 0.5 px），证明 y 域含 0 且高度正比计数；
- 真机快照回放（`fixtures/figure_scene_mcp_real.json`，内核 `histogram(..., [0 1 3 4 5])` 原样导出，
  `values=[1,5,1,1]`、`bar_width=0.95`）跑同一组断言。

**结论**：**已实现（结构级）**——bin 边界/计数/宽度映射正确；归一化值来自内核 `values`（`apply_histogram_normalization` 已在 `histogram.rs:430` 完成），渲染器只做几何，不二次归一化。

**诚实限制**：柱宽 = bin 宽 × `bar_width`（内核默认 **0.95**），MATLAB 直方图柱边相接，故有 5% 视觉间隙；已在 gaps B6 与 ui-desktop 记录，未改内核默认值。

---

### 1.3 3D（B6）

**真实状态**：`surface` / `mesh` / `line3` / `scatter3` / `contour` / `contour_fill` / `patch` / `pie` /
`quiver` / `reference_line` / `unsupported` 共 **11 个 `ScenePlot` 变体**无渲染分支。

**改动后行为（不再静默空白）**：子图内输出
`not rendered: <kind>` + `3D / unsupported kind — see docs/gaps.md B6` + `N plot(s)`，并保留子图标题。

**断言（真实跑通输出）**：两处——合成 3 子图夹具与**内核真机 `surf` 导出快照**，均断言 surface 子图文本含
`not rendered` 与 `surface`，且标题 `Surface Plot` 仍在。

**结论**：**降级（明确标注）**。原因如实记录：ADR-004 的自研渲染器只有 2D SVG 图元，无 3D 投影/光照/深度排序；
`runmat-plot` 的原生 GPU 3D 渲染器未接入桌面 UI（见 `docs/review/3d-rendering-proposal.md`）。

---

## 2. schema 一致性对照（渲染器读取 vs 内核导出）

内核真机导出（`tl-mcp-server` 的 `plot` 工具，2026-12-06）实际字段：

```
handle undefined kinds ["error_bar"]
  keys: axes_index,cap_width,color_rgba,err_high,err_low,kind,label,line_style,line_width,
        marker_edge_color,marker_face_color,marker_filled,marker_size,marker_style,
        orientation,visible,x,x_err_high,x_err_low,y
  error_bar x=[1,2,3,4] y=[2,4,3,5] err_low=[0.5,0.5,0.5,0.5] err_high=[0.25,0.5,0.75,1]
            orientation=Vertical cap_width=6
handle undefined kinds ["bar"]
  bar values=[1,5,1,1] edges=[0,1,3,4,5] labels=["[0.000, 1.000)",...] bar_width=0.95
handle undefined kinds ["surface"]
  keys: alpha,axes_index,color_grid_rgba,color_limits,colormap,flatten_z,image_mode,kind,
        label,shading_mode,visible,wireframe,x,x_grid,y,y_grid,z
```

| 内核字段 | 渲染器读取 | 处理 |
|---|---|---|
| `kind: "error_bar"` | `spec.kind === "error_bar"` | 分支命中（旧代码写成 `"errorbar"` 故不可达，已修） |
| `err_low` / `err_high` | 下端 `y−err_low` / 上端 `y+err_high` | 与原生渲染一致（`errorbar.rs:385-386`） |
| `x_err_low` / `x_err_high` | 横向棒（`Horizontal`/`Both`） | 全 0 时不画 |
| `orientation`（`"Vertical"` 等） | 小写归一后匹配 | Vertical / Horizontal / Both |
| `cap_width`（像素，默认 6） | 换算成数据单位作半宽 | cap 有长度 |
| `marker_*`（可能 `null`） | 仅在 `marker_style` 非空时画点 | null 时 0 个点 |
| `bar.histogram_bin_edges`（len = n+1） | bin 中心/宽度/x 域/刻度 | 命中直方图语义 |
| `bar.values` | 柱高（已由内核归一化） | 不二次归一化 |
| `bar.bar_width`（0.95） | 柱宽系数 | 保留内核值（间隙已登记） |
| `layout.axesRows/axesCols`、`metadata.axesMetadata[{title,xLabel,yLabel,gridEnabled}]` | 子图布局与标题/轴标签/网格 | 与既有实现一致 |
| `*_source` 字段 | — | 内核导出前已剥离（真机导出无该字段） |
| 额外字段（`legendEntries`、`axesStyle`、`position`、`backgroundRgba`、`polar_histogram_display_style` 等） | 忽略 | 不影响渲染（真机快照回放已通过） |

---

## 3. 覆盖表（可核对）

来源：`ScenePlot` 18 个变体（`event.rs:233-585`）。

| 维度 | 数量 |
|---|---|
| 变体总数 | 18 |
| 已渲染（`line` `stairs` `scatter` `bar` `stem` `area` `error_bar`） | 7 |
| 已降级（11 类，显式 `not rendered`） | 11 |
| 校验 | 7 + 11 = 18 ✓ |

直方图**不是**独立 kind（走 `bar` + `histogram_bin_edges`），因此不存在第 19 项，也不应把
「直方图」与「bar」重复计数。

### 与既有文档的冲突点（按实测为准，原样报出）

1. `docs/ui-desktop.md`（改动前）写「支持的 kind（仅 2D）：line/stairs/scatter/bar/stem/area」并把
   `errorbar` 标为**未实现**、`histogram` 标为**按索引绘制**——与本次实测不符（errorbar 已实现为真实误差棒；
   直方图已按 bin 边界）。**已按实测改写该节**。
2. `docs/ui-desktop.md`（改动前）写 gui_smoke「覆盖 **19 条断言**」，而当时实际跑出的是 **21 passed**
   （文档落后于测试）。本次新增 3 条后为 **24 passed**，已同步为 24。
3. `docs/gaps.md` B6 原写「部分 bar（忽略 …/`histogram_bin_edges`）」「`errorbar` 分支不可达且不画误差棒」
   ——已按实测改写。
4. **不构成冲突但易混用**：`docs/parity-base-matlab.md` / `docs/review/2026-12-06-parity分布复核-toolbox-lead.md`
   里的 `graphics 457 / 已覆盖 133 / 未实现 324`（457 = 133 + 324）是**MATLAB 函数级**口径（内核命令 + toolbox-m），
   与本文的**渲染 kind 级**覆盖（18 = 7 + 11）是**两个维度**，不能相加或互证；两者各自内部算术均自洽。

---

## 4. 改动清单

**改动边界声明（给 app-ide-lead 核对是否撞车）**

- `apps/tl-desktop/ui/index.html` 属**渲染器**（FigureScene → SVG），不是 L8 门面；
- **我的改动不含 L8 facade**（`crates/tl-commands` 下没有任何我的编辑；该目录本批被其它成员改动：`src/lib.rs`、`tests/engine_contract.rs`、新增 `tests/timeout_stop.rs`，见下方归属说明）；
- **我的改动不含 IPC payload v0.1**（`crates/tl-types/src/payload.rs` 本批被其它成员新增 `PAYLOAD_VERSION = "v0.1"` 常量与注释；`RunReport/FigurePayload` 字段未变）；
- **未改 FigureScene schema**（`third_party/runmat/runmat-plot/src/event.rs` 在 `git status` 中未出现 = 未被任何人改动，`schemaVersion` 仍为 4，无新字段）；
- **未引外部绘图库 / CDN / 远程资源**（仍是 ADR-004 自研 SVG，无 npm 依赖）；
- 只写前端（`ui/` 下的渲染器与测试/夹具）+ `docs/`。`.tmp/` 下的探测脚本用于取证，已被 `.gitignore`（`/.tmp/`）忽略，不属于交付。

本次我名下的路径（`git` 实测可用：`D:\Program Files\Git\cmd\git.exe --version` → `git version 2.34.0.windows.1`；它**不在 PATH 上**——`where.exe git` 与 `Get-Command git` 都未命中，必须绝对路径调用；`git rev-parse --short HEAD` → `64ac33b`。上一版「git CLI 不可用」是**结论错误**，原因是只查了 PATH 与 C 盘常见位置，没查 `D:\Program Files\Git`，同样属于「没做绝对路径自查」）：

> **git 二进制出处（2026-12-11 补记，viz-lead，只增不改）**：本机 `Get-Command git -All` = **0 命中**（PATH 无 git），但**存在两个 git**——
> `D:\Program Files\Git\cmd\git.exe` = `git version 2.34.0.windows.1`、`C:\Users\admin\AppData\Local\TensorLab\tools\MinGit\cmd\git.exe` = `git version 2.55.0.windows.5`。
> **本节（及全文）所有 `git status --porcelain` / `git diff` 读数均由 D 盘 2.34.0 跑出**，未用 MinGit 2.55.0 复核；不同版本对 `core.autocrlf`、`--no-index` 的行为可能不同，后人复跑须写全路径 + 版本。

```text
$ git status --porcelain -- <上表 7 个路径>
 M apps/tl-desktop/ui/index.html
 M apps/tl-desktop/ui/tests/gui_smoke.mjs
 M docs/gaps.md
 M docs/ui-desktop.md
?? apps/tl-desktop/ui/tests/fixtures/figure_scene_errorbar_hist.json
?? apps/tl-desktop/ui/tests/fixtures/figure_scene_mcp_real.json
?? "docs/review/2026-12-06-viz-honesty-\346\224\266\345\217\243.md"

$ git diff --stat -- <上表 4 个已跟踪文件>
 apps/tl-desktop/ui/index.html          | 156 +++++++++++++-
 apps/tl-desktop/ui/tests/gui_smoke.mjs | 357 +++++++++++++++++++++++++++++----
 docs/gaps.md                           |  51 ++++-
 docs/ui-desktop.md                     |  28 ++-
 4 files changed, 532 insertions(+), 60 deletions(-)
```

> **时效声明（2026-12-11T04:16，viz-lead）**：上面 `git status` / `git diff --stat` 是 **2026-12-06 采集值**。此后我在 `docs/ui-desktop.md`、本报告、`docs/review/3d-rendering-proposal.md` 做过多次**只增订正**（`docs/ui-desktop.md` 三轮只增，末态 **21,310 B / LF 312 / CR 0 / `21C9511B8EF64AA2DF188115CE95364F948A3B599A22D1693A913A77236B3FC1`**），故 `docs/ui-desktop.md` 的 `28 ++-` 与 `4 files changed` 汇总**均已过期**。04:16 用 `D:\Program Files\Git\cmd\git.exe` 复核：`docs/ui-desktop.md` = **29 insertions(+) / 5 deletions(−)**，其中那 5 处删除属 **12-06 未提交**的「19 条→24 条」改写，不是 12-11 的订正；其余三项（`index.html`、`gui_smoke.mjs`、`gaps.md`）我未再动，不受本声明影响。

> **判等七元（R19-a-1；2026-12-11T04:18 现采，原始字节直读，sha256 大写）**：本报告证据链里两个**已跟踪**源文件的真实行尾——**逐个字节数 CR，不引 `git diff`**（本仓 `core.autocrlf = true`，git 对 CRLF 文件的「相同/未变」结论是假证）：
> - `apps\tl-desktop\ui\index.html`：**91,546 B / LF 2,186 / CR 0 / BARE_LF 2,186 / BOM 无 / `C4B4772693E74C64B6D42D641E529D58F81618A2C5D88B6A2730E82D19EDE4E2` / mtime 2026-12-06T23:15:40.7157693+08:00** ⇒ **纯 LF**（此后我未再动，mtime 停在 12-06）
> - `apps\tl-desktop\ui\tests\gui_smoke.mjs`：**46,189 B / LF 877 / CR 0 / BARE_LF 877 / BOM 无 / `C2B8567DCB561347187F791B16A9D089FD8FDE097F71B69CE98013D01D0F5BF2` / mtime 2026-12-06T23:14:16.1568208+08:00** ⇒ **纯 LF**（同上，未再动）
> 两条都是工作区实测（CR=0），故本文引用其 `git status`（`M`）不受 autocrlf 假证影响；但**引用任何行尾/未变结论前仍以字节 CR 为准**。

**归属说明（`git status` 是工作区级，避免误读）**：批次内其它成员也改了 `crates/tl-commands/src/lib.rs`、
`crates/tl-types/src/payload.rs`、`crates/tl-kernel/src/lib.rs` 等文件，**这些不是我的改动**。可核对的归属证据：

- `third_party/runmat/runmat-plot/src/event.rs` 在 `git status` 中**未出现** → FigureScene schema（`schemaVersion=4`）未被本次改动触碰；
- `crates/tl-types/src/payload.rs` 的 diff 是新增 `PAYLOAD_VERSION = "v0.1"` 常量与文档注释（版本口径改动，非图表相关），不是渲染器改动；
- `apps/tl-desktop/ui` 目录的 status 里只有 `index.html`、`tests/gui_smoke.mjs` 与新增 `tests/fixtures/`，我的改动集合严格等于上表 7 个路径（4 改 + 3 新）。

| 文件（相对 `F:\软件开发\TensorLab`） | 状态 | 最后写入 | 大小 |
|---|---|---|---|
| `apps/tl-desktop/ui/index.html` | 改 | 2026-12-06 23:15:40 | 91,546 |
| `apps/tl-desktop/ui/tests/gui_smoke.mjs` | 改 | 2026-12-06 23:14:16 | 46,189 |
| `apps/tl-desktop/ui/tests/fixtures/figure_scene_errorbar_hist.json` | 新增 | 2026-12-06 23:11:53 | 3,320 |
| `apps/tl-desktop/ui/tests/fixtures/figure_scene_mcp_real.json` | 新增 | 2026-12-06 23:11:31 | 8,570 |
| `docs/gaps.md` | 改 | 2026-12-06 23:23:31 | 33,351 |
| `docs/ui-desktop.md` | 改 | 2026-12-06 23:19:07 | 18,539 |
| `docs/review/2026-12-06-viz-honesty-收口.md` | 新增 | 2026-12-06 23:31:03 | 19,312 |

改动内容：

| 文件 | 改动 |
|---|---|
| `apps/tl-desktop/ui/index.html` | 新增 `error_bar` 真实误差棒分支；`bar`+`histogram_bin_edges` 的 bin 边界定位/定宽/刻度；柱状/直方图 y 域含 0；未实现 kind 的显式降级文本（保留子图标题）；顶部 schema 注释与能力边界注释同步 |
| `apps/tl-desktop/ui/tests/gui_smoke.mjs` | 新增 3 条结构级断言（error_bar / histogram+B6 / 内核真机快照回放），共 24 条 |
| `apps/tl-desktop/ui/tests/fixtures/figure_scene_errorbar_hist.json` | 新增夹具：1×3 子图，`error_bar` + 直方图 `bar` + `surface`，字段值取自内核真机导出 |
| `apps/tl-desktop/ui/tests/fixtures/figure_scene_mcp_real.json` | 新增：**内核真机导出原样快照**（3 张 figure，`tl-mcp-server` `plot` 工具采集） |
| `docs/gaps.md` | B6 行改写 + 新增「B6 附：可视化 kind 覆盖表（2026-12-06 实测收口）」 |
| `docs/ui-desktop.md` | §三 渲染的「支持/未支持 kind」按实测改写；§七 断言数 19 → 24 |
| `docs/review/2026-12-06-viz-honesty-收口.md` | 本报告 |

---

## 5. 遗留风险

1. **像素级未验证**（C2 不变）：断言到图元/坐标/序号级，颜色与像素位置未比对；不得据此宣称「像素级正确」。
2. **bar 保真度**：`barh`（`orientation`）、分组/堆叠、`labels` 刻度仍不保真（与本次收口无关，继续登记在 B6）。
3. **直方图柱间隙**：柱宽随内核 `bar_width`（默认 0.95），与 MATLAB 柱边相接差 5%；渲染器不擅自改语义。
4. **3D 未实现**：11 类降级，需走 `3d-rendering-proposal.md` 立项决策，不在本次范围。
5. **夹具时效性**：`figure_scene_mcp_real.json` 是 2026-12-06 的快照，内核 scene schema 升版（当前 `schemaVersion=4`）后需重采。
6. **工具链与并发**：`cargo 1.99.0` / `rustc 1.99.0` 可用（见 §0 更正），但本次窗口内 `target/` 构建锁被批次内其它成员的 `cargo build -p tl-cli` 占用，未能重新编译；crate 级证据改用已构建的 `gui_smoke` 测试二进制（1 passed / 24 条 JS 断言全过）。本次改动不含 Rust 代码，若门禁需要在干净环境复跑，命令为
   `cargo test -p tl-desktop --test gui_smoke`（需先释放构建锁）。
7. **外部命令自查方式**：`git` 在 `D:\Program Files\Git\cmd\git.exe`（**不在 PATH**），`cargo`/`rustc` 在 `%USERPROFILE%\.cargo\bin`（**不在本 shell 的默认 PATH**）。两者都不能用「默认 PATH 查不到」来断定缺失；本机应使用 `where.exe <cmd>` / `Get-Command <cmd>` 或直接绝对路径自查（PowerShell 下 `where` 是 `Where-Object` 别名，不能用于查外部命令）。

---

## 6. 结论

**GO** —— errorbar 与直方图已从「静默降级/按索引画」改为真实语义并有可复现结构断言（含内核真机导出回放）；3D 等 11 类明确降级并写入覆盖表（18 = 7 + 11）；文档按实测对齐，冲突点已列出交 Leader 汇总。

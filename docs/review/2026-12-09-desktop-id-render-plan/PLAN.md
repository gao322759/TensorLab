# 桌面 identifier 渲染实测方案（**只出方案：不动代码、不构建**）

- 建单依据：Leader **2026-12-09** 21:45 第⑤条。前置任务 `TL-L8-ID-VISIBILITY-TRIPLE` 已结单，报告 `docs\review\2026-12-09-id-visibility-triple\REPORT.md`。
- 现实约束：桌面最新产物是 **2026-12-07 03:36:32**（190,544,896 B / `5160C605…`，`deps\` 下同指纹），机器上**没有任何更近的**产物 ⇒ 端到端实测**必须重建**。本方案给的是"重建排到窗口时怎么验"，以及"**现在零构建能做到哪一步**"。

## 0. 要验证的命题（一句可判真假的话）

> 桌面端在收到 `error.identifier` 非空时，控制台区渲染 `Error (<identifier>): <message>`；identifier 为空/缺省时渲染 `Error: <message>`。

## 1. 结论先行：拆两层，L1 零构建，L2 需重建

| 层 | 手段 | 证到什么 | 成本 |
|---|---|---|---|
| **L1 渲染层** | Playwright 无头浏览器加载**仓库里的 `ui\index.html` 原件**，注入假 `__TAURI_INTERNALS__`，喂一条 identifier 非空的 RunReport，断言 `#console` 文本 | 「**渲染式会显示 id**」（给定该 payload） | **零 Rust 构建**，约 30–40 min |
| **L2 端到端** | `tauri-driver` + `msedgedriver` WebDriver 驱动**重建后的 app**：键入报错表达式 → 点 Run → 读 `#console` | 「**全链路会显示 id**」 | 一次桌面全量重建 + 3–5 h |

**关键判断：不必依赖"人工点 GUI 目视"**。L1 已能把渲染层自动化；L2 也能全自动（WebDriver）。人工目视只作 L2 的兜底退路。

## 2. L1：零构建的渲染层实测（**现在就能做**）

### 2.1 已探明的前置事实（均为源码/环境实测，非推测）

| 事实 | 出处 |
|---|---|
| HTML 是**单文件自包含**：91,546 B，两个内联 `<script>`（L6 仅从 localStorage 恢复主题且有 try/catch；L752 是主脚本），**无任何外链 js/css** | `ui\index.html`（L6-13、L752） |
| 无 CSP（`csp: null`）⇒ `file://` 直接加载不被拦 | `src-tauri\tauri.conf.json:21` |
| UI 自带 **invoke shim**：`if (window.__TAURI_INTERNALS__) return window.__TAURI_INTERNALS__.invoke(cmd, args ?? {})` ⇒ 在脚本执行前注入该对象即可接管全部 IPC | `ui\index.html:2176-2182` |
| 需要打桩的命令（源码枚举）：`app_info`(:1297)、`run`(:1334/:1775)、`plugin:event\|listen`(:1080)、`debug_state`(:1098)、`debug_set_breakpoints`(:1021)、`debug_resume`(:1056)、`stop`(:1820)、`read_text_file`/`write_text_file`/`plugin:dialog\|open`/`save`（仅在走文件操作时） | 各调用行 |
| 断言对象：`#console`（:662）；输入框 `#src`（:647）；触发入口 `run()`（:1766）或动态生成的 `#run-btn`（:822/:845） | 同上 |
| 工具链**已具备**：node **v22.13.0**、Playwright **1.65.2**（本机实测），无需下载 | `node -v` / `npx playwright --version` |

> ⚠️ **本行已作废，见 §8.1**：`node v22.13.0` 成立；「Playwright 1.65.2 已装」**不可证实**（`npx playwright --version` 的输出不能证明安装），L1 实际用零依赖 CDP + Edge headless，**未用 Playwright**。

### 2.2 脚本骨架（伪代码，保留作设计说明；**实际执行用的是零依赖 CDP 脚本，见 §8.2**）

```js
// plan-desktop-id-render.mjs —— 未执行，仅示意
const FAKE_REPORT = {
  events: [], resultText: null,
  error: { identifier: "RunMat:dot:InvalidInput",
           message: "dot: unsupported input type char; expected numeric or logical values",
           line: 1, callstack: [], severity: "error" },
  warnings: [], variables: [], figures: [], durationMs: 1.2, usedJit: false,
};
const page = await ctx.newPage();
await page.addInitScript((rep) => {           // 必须在页面脚本之前注入
  window.__TAURI_INTERNALS__ = { invoke: async (cmd) =>
    cmd === "run" ? rep : cmd === "app_info" ? { version: "0.7.0" } : {} };
}, FAKE_REPORT);
await page.goto("file:///F:/软件开发/TensorLab/apps/tl-desktop/ui/index.html");
await page.fill("#src", "dot('a','b')");
await page.click("#run-btn");                 // 或 page.evaluate(() => run())
const text = await page.locator("#console").innerText();
```

### 2.3 三条断言（正例 + 负对照 + 守门，**防弱断言**）

| # | 输入 | 期望 | 抓什么 |
|---|---|---|---|
| ① 正例 | `identifier: "RunMat:dot:InvalidInput"` | `#console` 含 `Error (RunMat:dot:InvalidInput): dot: unsupported input type char` | 渲染**确实**拼了 id |
| ② 负对照 | `identifier: null` | 含 `Error: boom` 且**不含** `Error (` | 证明①不是"任何文本都通过"的假断言 |
| ③ 守门 | `identifier: ""`（空串） | 退化为**无括号**（`:1804` 用 `err.identifier ?` 判真值） | 抓"被改成无条件拼接"的回归 |

### 2.4 失败退路（L1）

- 若页面在无头环境下因某项 Tauri API 缺失而中断 → 逐个补桩（`{}` 默认返回已覆盖多数），必要时拦 `pageerror` 定位；
- 若 `#run-btn` 未生成（ribbon 未渲染）→ 直接 `page.evaluate(() => run())`；
- 全部失败 → 退回"读码 + 行号"（即当前报告 §4 的证据等级），并明写 L1 不可行与原因。

## 3. L2：端到端（**须重建，排队等窗口**）

### 3.1 前置依赖（本机现状实测）

| 依赖 | 现状 | 说明 |
|---|---|---|
| 桌面全量重建 | **未做**（最近产物 2026-12-07） | 占构建窗口，时长需实测；UI 资源构建期打包（`frontendDist: ../ui`） |
| `tauri-driver` | **未安装**（`where tauri-driver` 空） | 安装方式 `cargo install tauri-driver`——**这本身也是一次 Rust 编译**，同样吃 CPU |
| `msedgedriver` | **未安装**（`where msedgedriver` 空） | 版本**必须匹配** WebView2 运行时：本机 **158.0.4370.61**（注册表 `EdgeUpdate\Clients\{F3017226-…}` 实测）⇒ 须取 158.x 驱动 |

### 3.2 步骤

1. 重建桌面二进制（Leader 排窗口）；
2. 起 `tauri-driver`（默认监听 4444）；
3. WebDriver 会话 attach 到 desktop 二进制（capabilities 指定 `tauri:options.application`）；
4. 设 `#src` = `dot('a','b')` → 点 `#run-btn` → 等 `#console` 稳定；
5. 断言同 §2.3 的 ①（可加 ② 需要真实产生 `identifier=null` 的错误，较难，可只做 ①）。

### 3.3 预计耗时与不确定性

- 3–5 小时。**主要不确定性是驱动版本匹配**（WebView2 158.x 对应驱动）与首次会话调试，不是脚本本身。

### 3.4 失败退路（按优先级）

1. 驱动装不上 / 版本不匹配 → 退回 **L1 + 人工目视一次**（截图留证），并在报告里把该格标为「**人工单点，非自动化**」；
2. 构建窗口长期拿不到 → 只交 L1，明写「**端到端未验**」；
3. 两种情况都不得把 L1 结果改写为"桌面可见（实测端到端）"。

## 4. 证据等级与措辞纪律（本方案的红线）

- **L1 通过** 只能写：「渲染层在给定 payload 下会显示 identifier」——**不等于**"桌面端到端可见"。
- **L2 通过** 才能写：「桌面端可见（实测）」。
- 任何一层未做，就必须保留「未实跑 / 未端到端验证」字样，**不得**因为 L1 绿了就把措辞升级。
- 复用本次任务已立的双标格式：`可见【证据等级 = X；理由 = …】`。

## 5. 明确不做

1. 不改 `ui\index.html`、不改 `src-tauri\src\lib.rs`，**不加任何测试专用钩子**（会污染产品代码；若将来要加，需单独批准 + 契约影响评估）。
2. 不猜 payload 形状：以 `crates\tl-types\src\payload.rs` 与 `apps\tl-desktop\src-tauri\src\lib.rs` 的 `RunReport` 序列化为准；L1 的假 report 字段必须与该契约对齐。
3. 不把 L1 的假 IPC 说成"真实 IPC 已验"。

## 6. 风险清单

| # | 风险 | 影响 | 缓解 |
|---|---|---|---|
| R1 | 假 IPC 与真 IPC 字段差异（severity 拼写、callstack 结构、camelCase 标签） | L1 通过但 L2 红 | L1 的 payload 严格照 `payload.rs` 写；L2 复核 |
| R2 | 方案绑定行号（`:1804`），UI 后续改动使断言点失效 | 误判 | 每次执行前重新定位渲染式，不硬编码行号 |
| R3 | 无头 Chromium 与 WebView2 行为差异 | L1 绿 ≠ WebView2 绿 | L1 只声明覆盖 JS 渲染逻辑 |
| R4 | 驱动需联网下载 | 离线不可用 | 提前确认网络；否则走 §3.4 退路 |

## 7. 复核入口（本次**均未执行**）

| 用途 | 命令/文件 |
|---|---|
| 渲染式 | `apps\tl-desktop\ui\index.html:1804`（调用点 `:1341`、`:1784`） |
| invoke shim | 同文件 `:2176-2182` |
| 该方案依赖的既有结论 | `docs\review\2026-12-09-id-visibility-triple\REPORT.md`（§0 证据分级、§4.3 产物扫描） |
| 工具链 | `node -v` ⇒ **v22.13.0**（成立）；`npx playwright --version` 的 1.65.2 **不能证明已安装**，见 §8.1 更正 |
| L1 执行脚本与原始输出 | `.tmp\idvis\desktop_l1.mjs`（9,882 B）；`l1.out.txt`（1,137 B）/ `l1.err.txt`（0 B）/ `desktop_l1_result.json` |
| WebView2 版本 | 注册表 `HKLM:\SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}` ⇒ `pv=158.0.4370.61` |

（本方案不记录自身 sha：自指方程无解。）

## 8. 修订记录（2026-12-09 22:0x，L1 执行后）

### 8.1 环境事实更正（**本方案 §2.1 表里"Playwright 已装"一句作废**）

上一版写「工具链已具备：node v22.13.0、Playwright 1.65.2（本机实测）」，依据是 `npx playwright --version` 打印了 `Version 1.65.2`。**该依据不足**，实现前逐项核查后结论相反：

| 检查 | 结果 |
|---|---|
| `where playwright` | **空** |
| `npm ls -g --depth=0` | 只有 `npm@10.9.2` |
| `npm root -g` 下是否有 `playwright` / `playwright-core` | **均无** |
| `%LOCALAPPDATA%\ms-playwright`（浏览器二进制缓存） | **不存在** |
| npm 缓存 `_cacache\index-v5` 中 `playwright` 索引 | **0 命中** |
| npm 缓存近 3 小时内被写入的文件 | **0**（⇒ 那次 `npx` 未落盘任何东西） |
| 项目 `node_modules` | **不存在**（仓库无 `package.json`） |
| PATH 上 `playwright.cmd/.exe/.ps1` | **0 个** |

⇒ **不能声称 Playwright 已安装**。`npx playwright --version` 的输出来源用磁盘状态无法解释，**本方案不作推断**。
⇒ 因此 L1 **没有使用 Playwright**，改用团队既有做法：零依赖 Node 脚本 + 本机 Edge headless + CDP（与 `apps\tl-desktop\ui\tests\gui_smoke.mjs` 同构）。**未安装任何东西、未联网下载。**

### 8.2 L1 已执行（2026-12-09 22:0x，Leader 21:59 批准）

- 脚本：`.tmp\idvis\desktop_l1.mjs`（9,882 B，零 npm 依赖，ASCII-only 便于 GBK 控制台）
- 被测对象：**仓库原件的** `apps\tl-desktop\ui\index.html`（91,546 B），经本地 http server 提供，Edge headless 加载，用 `Page.addScriptToEvaluateOnNewDocument` 在页面脚本前注入假 `__TAURI_INTERNALS__`；每格用**独立 target**，避免 shim 叠加。
- 驱动路径：真实 Run 路径——设 `#src` 后 `document.getElementById('run-btn').click()`（与 `gui_smoke.mjs:355` 同一手法）；生效证据：`invoke` 记录里出现 `{"cmd":"run","args":{"source":"dot('a','b')","path":null}}`。
- 结果：**3/3 PASS**（exit=0）

| 格 | 注入 payload | `#console` 实际文本（原文） | 判定 |
|---|---|---|---|
| A 正例 | `identifier: "RunMat:dot:InvalidInput"` | `…buffer.Error (RunMat:dot:InvalidInput): dot: unsupported input type char; expected numeric or logical values\n    at line 1` | **PASS** |
| B 负对照 | `identifier: null` | `…buffer.Error: boom\n    at line 1`（**无 `Error (`**） | **PASS** |
| C 守门 | `identifier: ""` | `…buffer.Error: boom\n    at line 1`（**无括号**，`err.identifier ?` 判真值生效） | **PASS** |

- 原始输出：`.tmp\idvis\l1.out.txt`（1,137 B）/ `l1.err.txt`（0 B）/ `desktop_l1_result.json`。

### 8.3 措辞红线（L1 通过后仍生效）

L1 喂的是**假 IPC**。它证明的是「**UI 拿到 identifier 就会显示**」，**不证明后端把 identifier 送进了 payload**。故：**只能说「渲染层在给定 payload 下会显示 identifier」**，**不得**写成「桌面端可见」；端到端仍需 L2 或读码证据（`:1341`/`:1784` 接 `report.error`）。

### 8.4 建议（未执行，需批准）
可把 L1 的三格固化为仓库内测试（例如与 `gui_smoke.mjs` 并列的 `ui/tests/error_id_render.mjs`），防止 `:1804` 被改成无条件拼接。**本单未加**：新增仓库测试文件属于改测试体系，需 Leader/用户批准。

### 8.5 A 格注入值的出处（Leader 22:21 第③条追问，补证）

Leader 追问：A 格那串 `RunMat:dot:InvalidInput` 从哪来？若由我手写，A 格只证「**若** payload 带 identifier，UI 会显示」，正例要降一级。**核查结论：不是自拟，是同一个错误对象上的真实配对**，两条字段各有出处：

| 字段 | 值 | 出处（可复核） |
|---|---|---|
| `identifier` | `RunMat:dot:InvalidInput` | **逐字源码**：`third_party\runmat\runmat-runtime\src\builtins\math\linalg\ops\dot.rs:103`（`DOT_ERROR_INVALID_INPUT.identifier = Some("RunMat:dot:InvalidInput")`） |
| `message` | `dot: unsupported input type char; expected numeric or logical values` | **逐字实跑**：`.tmp\idvis\c3_dot.err.bin`（**99 B** / `10AC5136…AC5901C`）原文 `Error (line 1): dot: unsupported input type char; expected numeric or logical values` + `[VM 264.0 ms]`；注入值 = 去前缀/去计时行后的正文 |

**二者不是拼凑**（这是关键）：`dot.rs:492-495` 对非数值输入执行
`Err(dot_invalid_input(format!("{DOT_NAME}: unsupported input type {:?}; expected numeric or logical values", other)))`
（`DOT_NAME = "dot"`，`:30`；实参是 char 时 `{:?}` 渲染出 `char`）→ `dot_invalid_input`（`:221-223`）→ `dot_error_with_message`（`:206-213`）在**同一 builder** 上 `with_identifier(identifier)`，而传入的 descriptor 正是 `DOT_ERROR_INVALID_INPUT`。⇒ **message 与 identifier 是在同一处、同一次构造里绑定的**，不是我事后配对。

**仍保留的限制（不掩盖）**：该 (identifier, message) 配对**从未在单条真实输出中同时出现**——因为 CLI（`main.rs:496`）与 MCP（`main.rs:183`）都只打印 `err.message`，这正是本单的核心结论。所以 A 格的效力仍是**「渲染分支证据」**，不是「后端到端产出该 identifier 的证据」；要闭合最后一段只能靠 L2。

**若平台/内核侧日后要一条铁证**：在 `tl-commands` 测试里直接断言 `report.error.identifier == "RunMat:dot:InvalidInput"`（`describe_failure` 已拼 identifier，`crates\tl-interpreter\src\lib.rs:77-87`），那条会是"实测产出"，可把 A 格从"源码+实跑文本各自有据"升级为"真实 payload 实测"。本单未做：跑测试需要构建。

### 8.6 阴性结论的通道标注 + 非系统盘安装位补扫（platform 2026-12-11T04:0x 口径更正后补做）

platform-eng 的更正：**报「某工具不存在」前，必须先报「我在哪个通道里看的」**；缺通道描述的阴性结论一律按「未穷举」处理，候选位置含**非系统盘安装位**与**宿主进程自带 runtime**。

**本发明文中的三类阴性结论，逐条重述通道并补扫：**

| 原措辞 | 原措辞的通道（补记） | 2026-12-11 04:0x 补扫结果 | 现应读作 |
|---|---|---|---|
| §2.1 `:77` `tauri-driver` **未安装** | Windows PowerShell 会话的 `where` | `C:\Users\admin\.cargo\bin\tauri-driver.exe` = **False**（`cargo install` 落点）；与 platform 独立复核一致 | **仍未找到**（两处通道一致），非"不存在"的绝对断言 |
| §2.1 `:78` `msedgedriver` **未安装** | 同上，仅 `where` | `%USERPROFILE%\Downloads\msedgedriver.exe` = False、`C:\Program Files (x86)\Microsoft\Edge\Application\msedgedriver.exe` = False；**`%LOCALAPPDATA%` 全树未扫** | **改为「未穷举」**，不写"不存在"（platform 亦只扫 4 处、未穷举） |
| §8.1 `playwright` 系列「均无 / 不存在 / 0 命中」 | Windows PowerShell 会话 PATH + `npm root -g` + 项目 `node_modules` + `%LOCALAPPDATA%\ms-playwright` + npm `_cacache` | **补扫非系统盘安装位**：`D:\Program Files\nodejs\node_modules` 仅 `corepack`、`npm` 两目录，`playwright` / `playwright-core` / `playwright.cmd` 全 **False** | **阴性结论在非系统盘安装位上仍成立**（本次覆盖到 `D:\`，但仍不等于全盘穷举） |

**通道声明（本次全部命令）**：Windows PowerShell 进程内的 `Test-Path` / `Get-ChildItem` / `where`，**不是 WSL、不是容器**。这一点对本案关键——platform 查到的 `node: command not found` 来自 **WSL bash 通道**，与 Windows 侧 `node | v22.22.2`、今日 `node -v` = `v22.13.0` 并不矛盾，**两端不能互相证伪**。

**使用提醒**：本方案 §7「复核入口」里的任何阴性结果，复核者应连同通道一起读；跨通道（WSL ↔ Windows 进程）比较工具存在性属**无效比较**。

### 8.7 node 版本必须连 `.Source` 一起写（platform 2026-12-11T04:04 要求后现采）

**本机有 3 个 `node`，PATH 顺序决定解析结果**（通道：Windows PowerShell 进程；`Get-Command node -All`）：

| `Get-Command -All` 顺序 | `.Source` | `.Version` | PATH 位置 |
|---|---|---|---|
| 1（**实际解析到**） | `F:\Program Files\WorkSwarm\resources\backend\runtime\node-runtime\node.exe` | **22.13.0.0** | 3/48（同目录亦在第 8 位） |
| 2 | `D:\Program Files\nodejs\node.exe` | **24.14.1.0** | 22/48（同目录亦在第 38 位） |
| 3 | `C:\Users\admin\.jiuwenswarm\runtime\npm\global\node.exe` | 22.13.0.0 | 未单独列出 |

- `node -v` 实测 = **`v22.13.0`**；`D:\Program Files\nodejs\node.exe -v` 实测 = **`v24.14.1`**。
- ⇒ **本方案 §2.1 / §7 里「node v22.13.0」的完整写法应是**：`v22.13.0`，`.Source = F:\Program Files\WorkSwarm\resources\backend\runtime\node-runtime\node.exe`，PATH 3/48。
- ⇒ **L1 实测（§8.2）所用的 node 就是上面这个 v22.13.0**；**不是** `D:\Program Files\nodejs` 的 v24.14.1。若换 shell/PATH 顺序，同一脚本可能跑在 v24 上，**结论需按 v24 复核**——这一点本方案未验。
- ⇒ 判据三件（platform 口径）：**通道 + `Get-Command <name>` 的 `.Source` + 版本原文**。缺任一件的版本声明都不可作为环境事实。
- 仍未定位：12-07 raw 记的 `node | v22.22.2` **承载者不明**（本机现采三处均非该版本），故该数与今日结果**不可直接比较**。

# 测试

> **测试数量不在文档里手写**：当前值一律以命令输出为准，静态可数项见 [facts.md](facts.md)（其中标 `[需 cargo 实跑]` 的项即「待实跑」）。
> 历史基线仅作版本演进记录，且**只对当时有效的 HEAD 成立**，不代表当前：
> - v0.1：94 个测试 / 11 个目标（历史记录，未复核）
> - v0.2（2026-10-17）：102 个测试 / 13 个目标（历史记录，未复核）
> - v0.3-dev（2026-10-18）：原写「该版测试总数/测试目标数」一对数字，**该配对已无法由代码复核**——`#[test]` 静态计数为 171（含 `#[tokio::test]`），与该版记录的总数不等，属不同口径；故本文不再复述该数字，改为「见命令输出」。
> - 冷构建 + 全量测试约 40 分钟（链接重）；`cargo test --workspace -j 1` 可避免并发链接冲突。
>
> 应跑命令（四个数字各自的自证方式）：
> ```bash
> cargo test --workspace                              # 通过/失败数：看每条 `test result:` 行
> cargo test --workspace -- --list | grep -c ': test' # 目标内用例数，可逐个测试目标核对
> grep -rn '#\[test\]\|#\[tokio::test\]' crates apps tools --include=*.rs | wc -l  # 静态用例数（≠通过数）
> node apps/tl-desktop/ui/tests/gui_smoke.mjs         # GUI 断言条数与 pass/fail
> node tests/toolbox_compare.mjs                      # 对拍用例数与逐例结果
> ```

## 一、为什么这样组织

测试按**观察视角**分层，而不是按目录：

| 类型 | 观察对象 | 位置 | 数量 |
|---|---|---|---|
| 白盒单测 | 单个函数/模块的内部行为 | 各 crate 的 `#[cfg(test)] mod tests` | 见 `cargo test --workspace -- --list`（原写 58，未复核） |
| 跨层集成 | `tl-commands` 的**公开 API**（不看内部） | `crates/tl-commands/tests/` | 见命令输出（原写 30，未复核） |
| 内核契约 | 内核行为/回归看守（canary、classdef Path） | `crates/tl-kernel/tests/` | 见命令输出（原写 6，未复核） |
| 黑盒 | **独立进程**的 argv/stdin/stdout/stderr/退出码 | `apps/*/tests/` | 见命令输出（原写 26，未复核） |
| GUI 自动化 | 真实 `index.html` + 无头浏览器 + CDP | `apps/tl-desktop/ui/tests/` + `src-tauri/tests/` | 1 个测试目标，断言条数见 `node apps/tl-desktop/ui/tests/gui_smoke.mjs` 输出（原写 11，未复核） |
| Toolbox 白盒（MATLAB 对比） | `toolbox/*.m` 自写函数与 MATLAB R2026a **逐例数值对比** | `tests/toolbox_compare.mjs` + `tests/toolbox_cases/` | 见 `node tests/toolbox_compare.mjs` 输出（原记一个三位数用例数，未复核；用例 JSON 份数见 facts.md） |
| 架构守门 | 分层不变量 | `tools/xtask/tests/` | 1 |

## 二、明细

> 计数为 **2026-12-03 按 `grep -c '#[test]'` 静态计数**（被核文件 `#[tokio::test]`=0，故计数即测试函数数）；**以各 `cargo test` 输出为准**。本机 `rustc` 缺失、`cargo +stable test` `REAL_RC=101` ⇒ **表内数字是声明数，不是通过数，本轮未运行任何测试**。
> **工具链前提已更正（2026-12-06）**：`cargo 1.99.0` / `rustc 1.99.0` **可用**，位于 `C:\Users\admin\.cargo\bin`（不在 PATH，需先加 PATH）；上面「`rustc` 缺失 / `REAL_RC=101`」是 2026-12-03 的历史状态。本表数字仍**保持为声明数**（本轮未做全量 `cargo test`），但已可实跑，判据是各 `cargo test` 输出；已实跑的部分见 `docs/review/2026-12-06-kernel-3verdicts.md`（`k28_continue_semantics` 5/5 pass、`mex_probe` 1 pass 1 ignored、`k13_*` 系列 6/6+3/3+2/2+2/1 与 `engine_contract run_file` 3/3）。
> **状态限定（2026-12-03，依赖阻断期）**：本表数字**全部为静态计数，依赖阻断期一个用例都没运行**，**不代表通过**；`#[test]` 数量与断言强度无关。逐文件取证命令与明细见 `outputs/testing-counts-handoff.md`（platform-eng-lead，14:24）。
> **合计 202 个用例** = 源码内嵌单测 88（`crates/*/src/*.rs`）+ `tests/` 集成测试 114（`crates/*/tests`、`apps/*/tests`、`tools/xtask/tests`）；下表各行相加 = 202（自检见本表末行）。


| 目标 | 数量 | 关注点 |
|---|---|---|
| `tl-types`（单测） | 16 | `class_name` / `size_of` / `body_text` / `compact` / `echo_line`；`StreamEntryPayload` 的 tag 命名契约 |
| `tl-linalg`（单测） | 11 | LU 分解、`det` 置换符号、`solve`/`inv` 往返、奇异矩阵一律返回 `None` |
| `tl-mesh`（单测） | 5 | L1 结构化圆柱 FVM 网格（`r, θ, z`）；**新 crate（`Cargo.toml` 建于 12-03 14:16），此前全表未收录**（`crates/tl-mesh/src/lib.rs`） |
| `tl-parser`（单测） | 11 | tokenize **不变量**（token 文本无缝拼回原行）、`start` 为绝对字节列、注释吞行、多字节列号 |
| `tl-kernel`（单测） | 20（2026-12-03 更正：原写 10，只算了 `src/lib.rs`，漏掉 `src/debug.rs` 的 10 个；`grep -c '#\[test\]' crates/tl-kernel/src/*.rs`） | 图窗 `*_source` 剥离、数值预览格式化、`variable_table` 排版、`kernel_stats`、变量预览扩展、AOT 函数重复调用、toolbox 目录枚举 |
| `tl-kernel/tests/classdef_path.rs` | 2（2026-12-03 更正：原写 1，文件内有两个 `#[test]`） | `SourceInput::Path` 加载同目录 classdef：`class(p)=='Vec2'`、`p.magnitude()==5` |
| `tl-kernel/tests/kernel_canaries.rs` | 13 | 内核升级回归看守：K13/K14 目录级污染、K15 闭包环境、K16 切片转置、K17 标量归约 |
| `tl-kernel/tests/k13_isolation_canary.rs` | 6 | K13 看门狗：目录级函数解析污染的触发条件与隔离交付可行性 |
| `tl-kernel/tests/k13_toolbox_control_canary.rs` | 3 | K13 整目录挂载 canary（control，33 个函数定义） |
| `tl-kernel/tests/k13_toolbox_image_canary.rs` | 3 | K13 整目录挂载 canary（image，33 个函数定义） |
| `tl-kernel/tests/k13_toolbox_signal_canary.rs` | 2 | K13 整目录挂载 canary（signal，25 个函数定义） |
| `tl-kernel/tests/k28_continue_semantics.rs` | 5 | K28 看门狗：`continue` 必须跳到循环头而非重跑前缀语句 |
| `tl-kernel/tests/k36_classdef_canary.rs` | 3 | K36 看门狗：classdef 最小对象能力（路线 C · Phase 3 前提） |
| `tl-kernel/tests/k41_anonymous_multioutput.rs` | 3 | K41 看门狗：匿名函数多输出转发 |
| `tl-kernel/tests/mex_probe.rs` | 2 | K12 判定探针：链接期 `inventory::submit!` 注册的宿主函数可否按名调用 |
| `tl-kernel/tests/p1_6_interrupt_handle.rs` | 2 | P1-6：`Engine::interrupt_handle()` 与内核中断标志同一性断言 |
| `tl-kernel/tests/workspace_persistence.rs` | 1 | Workspace 快照/恢复 canary（`export_workspace_state(Force)`） |
| `tl-toolbox`（单测） | 9 | 命令元数据完整且小写、注册表有序无重、`find` 命中/未命中、help 分派、`mex` 子命令 |
| `tl-mex`（单测） | 3 | 缺失库报错含路径；加载系统库成功且不误报 `mexFunction` |
| `tl-interpreter`（单测） | 2 | help 主题表（含未知主题）、错误路径 |
| `tl-commands`（单测） | 11 | demo 验收（10 个）、变量预览、repl 路由、help 拦截（宿主命令优先）、payload camelCase、**工具箱纯 m 函数挂载与数值回归（4 条，含 struct 返回值）** |
| `tl-commands/tests/engine_contract.rs` | 20（2026-12-03 按 `grep -cE '^\s*#\[test\]'` 计数；以 `cargo test -p tl-commands --test engine_contract` 输出为准） | **契约**：RunReport 键名 camelCase、事件 tag 小写、图窗 envelope 且无 `*_source`、**回显不重复**、文件执行（含同目录 classdef）、10 demo 全绿（64 MiB 栈线程）、`DEMOS` 与 `demos/` 一致 |
| `tl-commands/tests/adversarial.rs` | 11 | 退化/反例：空输入、标量、奇异矩阵、不可行约束、非法 method；防作弊（两组输入输出必须变化） |
| `tl-commands/tests/jit_tiering.rs` | 2 | `Engine::with_jit(false)` 保持 VM；重复脚本循环进入 JIT 且 steady-state 改善 |
| `tl-commands/tests/timeout_stop.rs` | 3 | P1-6 执行超时/停止集成测试（64 MiB 栈线程）；**该文件未入库（用户 2026-12-03 裁决③），干净克隆中 target 不存在** |
| `tl-commands/tests/sicpvt.rs` | 1 | SiC-PVT 插件回归（经 tl-commands 公开 API 跑 Stage-8 基准脚本）；**被 `.gitignore:41` 排除，干净克隆里不存在**（`git check-ignore -v` 实证） |
| `apps/tl-cli/tests/cli.rs` | 14（2026-12-03 由 12 增至 14：P1-6 新增 2 例；以 `cargo test -p tl-cli --test cli` 输出为准） | 独立进程：`version`/`help` 输出、**5 个 demo 全部 exit 0 且有 stdout**、fprintf 可见、缺失参数/文件/未知子命令的失败语义、运行出错 exit 1 + stderr、REPL（求值/`exit`/EOF/出错后继续） |
| `apps/tl-mcp-server/tests/mcp_stdio.rs` | 16（2026-12-03 由 14 增至 16：P1-5 新增 2 例；以 `cargo test -p tl-mcp-server --test mcp_stdio` 输出为准） | 独立进程：`initialize` 握手、`tools/list` 5 工具与 schema、`eval`/`plot`/`vars`/`reset`/`run`、未知工具、**坏 JSON 不崩**、**通知不回包**、多请求 id 对应 |
| `apps/tl-desktop/src-tauri/tests/gui_smoke.rs` | 1 | 启动 Node harness：真实 `ui/index.html` + 无头 Edge + CDP；断言编辑器高亮、About 版本对话框、Run 输出/变量表/SVG 图、控制台 REPL 与历史、错误样式、右键复制、`Ctrl+L` 清空、`clearConsole`（断言条数见脚本输出，本文不写死） |
| `tools/xtask/tests/layers.rs` | 1 | 分层不变量（把 `cargo xtask layers` 纳入 `cargo test`） |
| **合计（自检）** | **202** | 逐行相加：源码内嵌单测 88 + `tests/` 集成测试 114；与 `testing-counts-handoff.md` §一 的 `grep -rc` 汇总口径一致 |

## 三、设计原则

### 1. 断言"应该怎样"，不是"现在怎样"

测试暴露缺陷时**改代码**，不把错误行为写进断言。v0.1 期间由此发现并修复：

- `tl-parser::Token.start` 恒为 0（断言"应为绝对字节列" → 红 → 修）
- MCP 对 JSON-RPC 通知回包（断言"通知不得有响应" → 红 → 修）
- 控制台回显重复（断言"精确等于 `x = 42`" → 红 → 修）

### 2. 钉死跨进程契约

跨 IPC 的名字一旦错位，症状往往极其隐蔽（v0.1 就因 serde tag 大小写不一致导致**所有**控制台输出丢失）。
因此契约用测试钉死：

- `stream_entry_tags_are_camel_case` —— tag 只能是 `output` / `error` / `clearConsole`
- `run_report_json_keys_are_camel_case` / `variable_entries_expose_camel_case_fields`
- `figure_payload_serializes_camel_case`
- 各 payload 的**反例**也断言：不得出现 `class_name` 这类 snake_case 泄漏

### 3. 避免脆弱断言

- 不用单个数字断言（banner 里也有数字），如 CLI 测试断言 `ans` 而非 `2`
- **不用绝对体积阈值**：图窗 payload 只断言"不含 `*_source` 键"这一精确契约，而非"< N KB"
- 涉及内核**进程级全局状态**（figure handle 计数）时，遍历全部导出图、不依赖顺序
- 用 `trim()`/逐行比较替代整串相等，容忍无关空白

### 4. 黑盒测试怎么找到二进制

Cargo 为集成测试提供 `CARGO_BIN_EXE_<binname>`。名称含连字符时不总是可靠，因此测试里做了回退：

```rust
fn server_bin() -> PathBuf {
    if let Ok(p) = std::env::var("CARGO_BIN_EXE_tl-mcp-server") { return p.into(); }
    // 回退：<target>/<profile>/deps/<test>.exe → <target>/<profile>/<bin>[.exe]
}
```

### 5. MCP 测试的会话模型

写入全部请求 → 关闭 stdin（服务器在 EOF 处退出）→ 收集所有 stdout 行 → 逐行 `serde_json` 解析。
简单、无竞态、无需超时管理。

### 6. 对抗性测试（AI 生成代码）

AI 生成的实现**默认不可信**。测试不是“证明它能跑”，而是“尽力证明它不能跑”：

- **三类用例**：
  1. 参考值：已知解析解或 MATLAB 期望值（如 `intlinprog → [4,0], f=-12`）；
  2. 退化输入：空、标量、1×1、单元素、奇异矩阵、重复极点、零长度信号；
  3. 反例：非法参数、维度不匹配、不可行约束 —— 断言错误消息与退出语义。
  实现见 `crates/tl-commands/tests/adversarial.rs`（覆盖 v0.2 新增的 34 个函数）。
- **防作弊**：同一函数至少用两组不同输入，确认输出随输入变化；
  拒绝“返回硬编码常量也能过”的断言；不接受“结果非空/有输出”作为正确性证据。
  同一文件中的 `anti_cheat_two_inputs_change_outputs` 覆盖 fmincon/lsqlin/intlinprog/
  kalman/c2d/mle/glmfit/freqs/goertzel/convn。
- **真实环境**：数值函数必须在 `target/debug/tensorlab.exe` 实跑；GUI 必须用无头浏览器
  驱动真实 `index.html`（见 `apps/tl-desktop/ui/tests/gui_smoke.mjs`）。
- **Golden values**：`engine_contract.rs::all_demos_run_without_errors` 对
  `optim_demo` / `control_demo` 的关键打印行做**逐字快照断言**（`fmincon`、
  `lsqlin`、`intlinprog`、`kalman`、`c2d`、`dlqr` 等）；GUI 测试额外断言轴数量、
  折线点数与刻度标签，而不是只判断 `<polyline>` 存在。
- **已知对抗性发现（暂不修复，测试中标注）**：
  - `intlinprog` 在不可行约束上可能长时间不返回，CI 只测合法分支和非法 `intcon`；
  - `nlinfit` 对发散指数模型会触发内核 SVD 的 NaN panic，CI 只测收敛模型与
    模型返回长度错误的反例；
  - `dlqr(...,R=0)` 未做校验，当前返回有限值；
  - 重复极点系统的 `margin` 报 `Pm=0°`（不是 `Inf`），demo 快照固定了当前行为。
- **重构安全网**：每轮“架构加固”前后都跑全量测试；测试红时改代码，不把错误行为写进断言。

> 判断标准：如果测试只能证明“AI 说它对了”，那它就不是测试。

## 四、运行

```bash
# 日常快速全量：不编译 Tauri 桌面 crate；GUI smoke 直接跑 Node
cargo test --workspace --exclude tl-desktop -j 2
node apps/tl-desktop/ui/tests/gui_smoke.mjs

# 完整（含桌面 crate 的 Rust 包装测试，冷构建会慢很多）
cargo test --workspace -j 1

cargo test -p tl-types           # 单 crate（快）
cargo test -p tl-commands --lib  # 单目标
cargo test -p tl-cli --test cli  # 单个黑盒目标

# 看失败详情
cargo test -p tl-commands --test engine_contract -- --nocapture
cargo test -p tl-kernel --lib formats_scalar -- --nocapture

# toolbox m 函数与 MATLAB R2026a 对比白盒测试（强制要求与经验库见下方指南）
node tests/toolbox_compare.mjs --category signal   # 单分类
node tests/toolbox_compare.mjs                     # 全量（用例数见输出，本文不写死）
```

> **Toolbox 白盒测试**：每个 `toolbox/*.m` 函数 3 正常 + 2 临界 + 2 异常用例，与 MATLAB
> R2026a 逐例数值对比，判定 PASS/FAIL/WARN/KNOWN/SKIP。新函数**必须**同步提交用例
> （`AGENTS.md` 改动检查清单强制项）。方法论、RunMat 陷阱与 MATLAB 语义对齐经验库见
> [testing/toolbox-testing-guide.md](testing/toolbox-testing-guide.md)，
> 每轮结果报告见 [testing/toolbox-report.md](testing/toolbox-report.md)。

## 五、未覆盖（已知）

| 未覆盖 | 原因 | 计划 |
|---|---|---|
| 桌面端 UI（HTML/JS 渲染器、文件菜单、FigureScene→SVG） | 需要 WebDriver/tauri-driver 或 JS 测试运行时 | v0.2 |
| 图窗渲染的像素级正确性 | 同上 | v0.2 |
| 跨平台（macOS/Linux） | 无对应构建环境 | v0.2 打包阶段 |
| 性能回归 | 无基准框架 | v0.3（配合 JIT 目标） |

桌面端 UI 目前靠后端契约测试间接保障：数据正确性有保证（`engine_contract.rs`），
但"渲染出来长什么样"无人验证。

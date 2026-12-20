# P0-A 门禁执行手册（在自有环境执行）

> 背景：本容器网络仅 ~42 KB/s、无 gcc/cmake/node，Rust 工具链与 46 个 vendored crate **无法在本机装成**（apt 需 2–2.6 h，rustup 再 1.3 h，之后还要编译）。因此门禁改为**在具备工具链的机器上执行**。
> 本目录交付的是**执行包**，不含任何安装、构建或代码改动。
> 产物：`tools/gates.sh`（Linux/macOS/WSL）、`tools/gates.ps1`（Windows）、本手册。
> 执行结果**全部追加**到 `docs/review/P0A-gates-raw.md`——跑完请把这个文件**全文回传**。

## 本机工具链现状（2026-12-03 13:57 UTC 实测；**13:36–13:37 已装好**）

这段改过两次，按时间读，别把旧结论当现状：

| 时间（UTC） | 状态 | 证据 |
|---|---|---|
| 12:57–13:35 | **半装**：`stable-.../bin` 只有 `cargo`，无 `rustc`、无 registry、`settings.toml` 无 `default_toolchain` | `cargo +stable test -p tl-parser --offline` → `REAL_RC=101`，`error: rustc -vV (exit status: 1)` / `installation interrupted` |
| 13:36–13:37 | **装好**：`rustup` `cargo-clippy` `rustc` `rustfmt` `rustdoc` 等落到 `/root/.cargo/bin`，`toolchains/stable-.../bin` 补齐 `rustc`/`rustfmt`/`rustdoc`，`settings.toml` 出现 `default_toolchain = "stable-x86_64-unknown-linux-gnu"` | 见下方实测 |
| 13:57 | 版本确认 + 首个真门禁结果 | `cargo --version` → **cargo 1.100.1**；`rustc -V` → **rustc 1.100.1**；`rustfmt --version` → **rustfmt 1.11.0-stable**（均满足 `Cargo.lock` v4 所需 ≥1.78） |

```
$ export PATH="$HOME/.cargo/bin:$PATH"     # ← 关键：工具 shell 不 source ~/.profile，cargo 不在默认 PATH
$ cargo --version        → cargo 1.100.1 (3acc79c0c 2026-11-05)
$ rustc -V               → rustc 1.100.1 (20ddd0171 2026-11-25)
$ rustfmt --version      → rustfmt 1.11.0-stable (20ddd01716 2026-11-25)
$ ls /root/.cargo/registry
No such file or directory   # ← 仍无 crate 缓存：fmt 能跑，check/test/layers 不能
```

**因此本机能跑到哪一步**（同样是实测，不是推测）：

| 门禁 | 本机现状 | 原因 |
|---|---|---|
| `deps` / `preflight` | ✅ 可跑 | 纯检查 |
| `fmt` | ✅ 可跑（**已跑，rc=1，10 处 diff**，见下） | 只需 `rustfmt` |
| `check` / `layers` / `test` / `compare` | ❌ 暂不可跑 | 无 crate 缓存，`cargo fetch --locked` 正在拉（crates.io index + 依赖树，本机 ~42 KB/s） |
| `gui` | ❌ 不可跑 | 无 `node`、无浏览器 |

`fmt` 首次实跑（2026-12-03 13:55 UTC，`cargo fmt --all -- --check`，`FMT_RC=1`）：10 处 Diff，涉及
`crates/tl-types/src/display.rs`(3)、`crates/tl-kernel/tests/k13_toolbox_control_canary.rs`、`crates/tl-commands/tests/engine_contract.rs`、
`crates/tl-commands/src/lib.rs`、`apps/tl-mcp-server/src/main.rs`、`apps/tl-desktop/src-tauri/tests/gui_smoke.rs`、
`apps/tl-desktop/src-tauri/src/lib.rs`、`apps/tl-cli/src/main.rs`。**只记录不代改**：改动落在各 owner 的文件上，由 leader 分派或授权后统一 `cargo fmt --all`。

> 重装/清理提示：如需重置，`rustup toolchain uninstall stable && rustup toolchain install stable`（或 `rustup self uninstall`）；
> **不要手工删 `/root/.rustup`**（系统目录，删改需用户批准）。

## 0. 一句话开始

**Linux / macOS / WSL：**

```bash
bash tools/gates.sh deps      # 先看缺件（不安装）
bash tools/gates.sh all       # 跑全部门禁，结果写入 docs/review/P0A-gates-raw.md
```

**Windows PowerShell：**

```powershell
powershell -ExecutionPolicy Bypass -File tools/gates.ps1 -Stage deps
powershell -ExecutionPolicy Bypass -File tools/gates.ps1 -Stage all
```

两个脚本**只跑命令、只写 `docs/review/P0A-gates-raw.md`**：不含 `rm`、不暂存/不提交、不联网安装、不改任何源码。

---

## 1. 前置依赖清单

| 依赖 | 最低要求 | 为什么 | 缺了会怎样 |
|---|---|---|---|
| Rust stable (`cargo`/`rustc`) | **≥ 1.78** | `Cargo.lock` 为 **v4 格式**，v4 由 Cargo 1.78 引入，低于此版本直接拒绝解析锁文件 | 所有 cargo 门禁 FAIL |
| `rustfmt`（`rustup component add rustfmt`） | 随 stable | `fmt` 门禁 | `fmt` FAIL（`cargo fmt` 未安装） |
| CMake | ≥ 3.20 建议 | `hdf5-metno` 以源码静态编译 HDF5（`crates/tl-kernel/Cargo.toml:18`） | `check`/`test` 在 `hdf5-metno-src` 处失败 |
| C/C++ 编译器 | MSVC / gcc / clang 任一 | 同上（HDF5 是 C 库） | 同上 |
| Node.js | **≥ 18** | `tests/toolbox_compare.mjs`、`apps/tl-desktop/ui/tests/gui_smoke.mjs`（零 npm 依赖，仅用内置模块） | `compare`/`gui` SKIP（脚本会标 SKIP，不是 PASS） |
| 浏览器 Chrome/Edge | 任一 | `gui_smoke.mjs` 用 CDP 驱动无头浏览器；脚本内置候选**只有 Windows 路径**，Linux/macOS 必须显式传 `BROWSER=/path/to/chrome` | Linux/macOS 下 `gui` SKIP |
| Linux 桌面端系统库 | `libwebkit2gtk-4.1-dev`、`libgtk-3-dev`、`libsoup-3.0-dev`、`librsvg2-dev`、`pkg-config` | Tauri 2 的 `tl-desktop` crate | workspace 级 `check`/`test` 会在此中断（见坑 ②） |
| Windows | **无需上述系统库** | WebView2 随系统 | — |
| MATLAB R2026a | 仅**完整对拍**需要 | `toolbox_compare.mjs` 默认调 `D:/Program Files/MATLAB/R2026a/bin/matlab.exe` | 用 `--no-matlab`（脚本默认）只跑 TensorLab 侧 |

依赖检查由 `gates.sh deps` / `gates.ps1 -Stage deps` 自动完成（**只检查、不安装**）。

---

## 2. 五项门禁：命令、预期输出与判据

每条门禁统一判据：**退出码 0 = PASS，非 0 = FAIL（原文照抄，不修饰）**；前置缺件未跑 = **SKIP（不等于通过）**。

### 2.1 `fmt` —— 格式门

```bash
cargo fmt --all -- --check
```

- **预期**：无输出、退出码 0。
- **判据**：任何一行 diff 输出即 FAIL。修复方式 `cargo fmt --all` 后重跑（本轮**不改代码**，若失败请原样回传，由代码主责人处理）。

### 2.2 `check` —— 类型/编译门

```bash
cargo check --workspace
```

- **预期**：`Finished ... [unfinished]`，退出码 0。
- **判据**：`error[E....]` 任意一条即 FAIL。冷构建耗时较长（十几分钟量级，视机器）。

### 2.3 `layers` —— 分层门（架构硬约束）

```bash
cargo run -p xtask -- layers
```

- **预期输出（原文形态，`tools/xtask/src/main.rs:147-161`）**：

  ```text
  xtask layers: OK (13 manifests, 54 dependency edges checked)
    layering invariants hold
  ```

- **判据**：
  1. 末行必须是 `layering invariants hold`；
  2. `13 manifests` = 当前工作区 crate 数（`crates/` + `apps/`，不含 `tools/xtask`）；
  3. **`54 dependency edges checked`** 是 2026-12-02 静态复算值（13 个 manifest 的 `dependencies`+`dev-dependencies` 键数，口径同 `docs/facts.md`）。**边数 ≠ 54 说明依赖关系已变化**——不要当成"脚本坏了"，请把实际数字与差异一起回传，我们会用它更新 `docs/facts.md` 与 `docs/architecture.md`（后者目前写的 43 是 v0.3 前的历史值）。
- 该门禁同时被 `tools/xtask/tests/layers.rs` 纳入 `cargo test`，所以 `test` 失败于 `layers` 属同一根因。

### 2.4 `test` —— 测试门

```bash
cargo test --workspace -j 2          # 默认；链接 OOM 时用 JOBS=1
```

- **预期**：每个测试目标打印一行 `test result: ok. N passed; 0 failed; ...`，最后退出码 0。
- **判据**：任意 `FAILED` / `test result: FAILED` / 非 0 退出码即 FAIL。
- **注意**：passed 数**不要**与文档里任何数字对齐后再判断"对不对"——文档旧数字（125/94/102/171 等）来源不一，已列入待实跑项。请以本次实测值为新基线，写进回传内容。
- **显式排除开关**：`EXCLUDE_DESKTOP=1 bash tools/gates.sh test`（PowerShell：`-ExcludeDesktop`）会加 `--exclude tl-desktop`，并在 `P0A-gates-raw.md` 里**显式写明排除了哪个 crate 及原因**。排除不等于通过。

### 2.5 `compare` —— toolbox 对拍门

```bash
cargo build -p tl-cli                                   # mjs 需要 target/debug/tensorlab
node tests/toolbox_compare.mjs --no-matlab              # 无 MATLAB 时
node tests/toolbox_compare.mjs                          # 有 MATLAB R2026a 时（真对拍）
```

- **预期**：逐函数 PASS/WARN/KNOWN/SKIP 明细 + 汇总行；退出码 0。
- **判据**：出现 `FAIL` 逐例条目即 FAIL。用例总数与函数数**以输出为准**（`docs/facts.md` 里 toolbox `.m` 528 个、用例 JSON 31 份是静态值，不是用例数）。
- 脚本选择：`NO_MATLAB=0 bash tools/gates.sh compare` 走真对拍；默认 `--no-matlab`。

### 2.6 `gui` —— 桌面端 GUI 门（需 node + 浏览器）

```bash
BROWSER=/path/to/chrome bash tools/gates.sh gui
# Windows: powershell -File tools/gates.ps1 -Stage gui -Browser "C:/Program Files/Google/Chrome/Application/chrome.exe"
```

- **预期**：若干条断言逐条 `[ok]`，退出码 0（`gui_smoke.mjs` 文件头：`Exit code 0 = all assertions passed`）。
- **判据**：任一条断言失败或进程抛异常即 FAIL。
- **绝不静默通过**：缺 node、缺浏览器、`BROWSER` 路径不存在、脚本不存在 → 一律记 **SKIP** 并写明原因（`gates.sh` 的 `skip_gate`），不会算 PASS。

---

## 3. 三条已知坑（务必先读，能省一轮返工）

### ① 克隆环境的测试目标比开发机少（`.gitignore` 排除了测试源）

仓库里有些测试源**被 `.gitignore` 排除或从未入库**（例如 `crates/tl-commands/tests/sicpvt.rs`）。后果：

- 在**干净克隆**上跑 `cargo test --workspace`，集成测试**目标数会少于原始开发机**，`passed` 数自然偏小；
- 这不是回归，也**不代表删除测试**。回传时请注明"本次为干净克隆/含本地未跟踪测试源"，我们据此对账。

**不要**为了"补齐数字"去创建/恢复这些文件——本轮边界是只跑门禁，不改代码。

### ② `tl-desktop` 的 webkit2gtk 会让 workspace 级门禁中断

`apps/tl-desktop/src-tauri` 依赖 Tauri 2 → Linux 上要 `pkg-config` 找到 `webkit2gtk-4.1`、`gtk+-3.0`、`libsoup-3.0`。

- 缺库时，`cargo check --workspace` / `cargo test --workspace` 会**在编译期直接失败**，看起来像"整个 workspace 挂了"，其实只是桌面 crate。
- 处置顺序：**先装系统库**（`libwebkit2gtk-4.1-dev libgtk-3-dev libsoup-3.0-dev librsvg2-dev pkg-config`）；确实装不上再用 `EXCLUDE_DESKTOP=1`：
  - 结果必须写成「test（排除 tl-desktop）」，**不许**写成「test PASS」；
  - `gui` 门禁相应降级为 SKIP（它测的就是桌面 UI）。

### ③ DrvFs / 慢盘下 `git` 写盘极慢、别在门禁前后做 git 操作

本容器实测 `git add` 约 **2.1 s/文件**（DrvFs + 2.1 万个文件的 vendored 目录）。因此：

- 门禁执行期间**不要** `git add` / `git commit` / `git stash`（会让 `git status` 采集本身变成瓶颈）；
- 我们只关心 `docs/review/P0A-gates-raw.md` 的内容，**不需要**你提交任何东西；
- 若你的机器也在网络盘/挂载盘上，`cargo build` 会格外慢，建议把 `target/` 放在本地盘（`CARGO_TARGET_DIR`）。

---

## 4. 回传要求（验收口径）

1. 跑完把 **`docs/review/P0A-gates-raw.md` 全文回传**（脚本自动生成，含每个 stage 的命令原文、退出码、耗时、尾部 40 行输出、末尾汇总表）。
2. 若某条门禁是 SKIP，请说明缺什么（脚本已写入原因，确认一下即可）。
3. 若 `layers` 的依赖边数 ≠ 54，请单列一行差异说明（实际值 + 你改动过依赖吗）。
4. 如果 `test` 用了 `EXCLUDE_DESKTOP`，请确认 `raw` 文件里那条 note 还在（不允许手工删掉排除说明）。

---

## 5. 附：如果之后要做 CI（本轮不做，仅备忘）

同一套命令可直接映射成 4 个 job：`fmt` / `check` / `layers` / `test`（Linux）。三点注意：

- **runner 上必须装** `cmake`、C/C++ 编译器（否则 `hdf5-metno` 编译失败）、`webkit2gtk-4.1` 系列（否则桌面 crate 失败）或在该 job 上 `--exclude tl-desktop` 并写进 job 名。
- 缓存 `target/` 与 `~/.cargo`，否则每次冷构建都是十几分钟到几十分钟。
- **脚本类工具不要写在慢挂载盘上做全仓遍历**：本轮 `tools/docs/gen_facts.py` 曾因 `Path.rglob('*.md')` 扫到 `target/`（`du -sh target` 本身 >120 s 未返回）与 `.agents/cargo-target`（3.2 GB、仅 1 份 md）而超时；改为按目录分治 + 剪掉 `.git`/`target`/`node_modules`/`cargo-target` 后，热缓存约 20 s。CI 上同一坑会再踩一次，务必沿用剪枝写法。

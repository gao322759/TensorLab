# 2026-12-07 架构与版本口径收口（TL-ARCH-VERSION）

> 执行者：platform-eng-lead　|　任务：TL-ARCH-VERSION　|　上游：TL-GATE-BASELINE（分段基线）
> 口径裁决：team-leader 2026-12-06 23:09「按当前工作树出基线」、00:18「先 before/after layers，版本对齐放后」。
> 本文所有结论均来自真实命令输出，原文见文末「证据日志」。

## 一、结论速览

| 项 | 结论 |
|---|---|
| `tl-mesh` 层级 | **归 L1**（`tools/xtask/src/main.rs` 的 `LAYERS` 表新增 `("tl-mesh", 1)`） |
| 依赖方向 | `tl-mesh` 的 `Cargo.toml` **无 `[dependencies]` 段**（不依赖任何内部 crate）；工作区内**无任何 crate 依赖它**（全仓 manifest 命中仅根 `members` 声明）→ 归 L1 不产生同层互依 |
| 违规边 | **0**（before / after 两次实跑均为 13 manifests / 54 dependency edges / `layering invariants hold`） |
| 版本单一真值 | 根 `Cargo.toml` 的 `[workspace.package] version = "0.7.0"` |
| 本次是否升版 | **否**，仍 0.7.0（只统一「声明形式」与「读取来源」，不改版本号） |
| 是否触发全量重编译 | **否**。版本号未变，构建缓存键不变；after layers 仅重编 xtask 用时 12s |

## 二、before / after layers 对比（原文）

**before layers**（未做任何改动，补 TL-GATE-BASELINE 的缺口；锁已退）
```text
$ cargo run -p xtask -- layers
xtask layers: OK (13 manifests, 54 dependency edges checked)
  crates: tl-cli, tl-commands, tl-desktop, tl-interpreter, tl-jit, tl-kernel, tl-linalg, tl-mcp-server, tl-mesh, tl-mex, tl-parser, tl-toolbox, tl-types
  layering invariants hold
EXITCODE=0 SECONDS=303
（stderr 有 1 次 `Blocking waiting for file lock on build directory` 后 `Compiling xtask v0.7.0 ... Finished in 5m 02s`）
```

**after layers**（`LAYERS` 加 `tl-mesh` + 两处 `version.workspace = true` 之后）
```text
$ cargo run -p xtask -- layers
xtask layers: OK (13 manifests, 54 dependency edges checked)
  crates: tl-cli, tl-commands, tl-desktop, tl-interpreter, tl-jit, tl-kernel, tl-linalg, tl-mcp-server, tl-mesh, tl-mex, tl-parser, tl-toolbox, tl-types
  layering invariants hold
EXITCODE=0 SECONDS=12
（stderr: `Compiling xtask v0.7.0 ... Finished in 11.57s` —— 只重编 xtask，无全量重编译）
```

**两次对比**：manifests 13→13，依赖边 **54→54**，违规边 **0→0**，判定 `layering invariants hold` 不变。
> **为什么边数没变**：`tl-mesh` 本来就没有任何依赖边，归层前它作为「app」不受层规则约束、也不贡献边；归层后它受 L1 规则约束，但无依赖可违规。因此**边数不变不是"没生效"，而是"生效后仍然合规"**。验证生效的正确判据是：`xtask layers` 的 crate 列表里含 `tl-mesh`（两次都含），且它若日后引入 `tl-linalg`（同层）或 `tl-kernel`（上层）依赖会立刻报违规——这正是本次收口要拿到的机械约束。

## 三、版本声明清单（对齐前后）

| # | 位置 | 对齐前 | 对齐后 | 处理 |
|---|---|---|---|---|
| 1 | `Cargo.toml` `[workspace.package] version` | `0.7.0` | `0.7.0` | 已是真值，未动（此前批次已从 0.3.0 升为 0.7.0） |
| 2 | `crates/tl-mesh/Cargo.toml` | `version = "0.7.0"`（**硬编码**） | `version.workspace = true` | **改为继承**（消除重复声明） |
| 3 | `tools/xtask/Cargo.toml` | `version = "0.7.0"`（**硬编码**） | `version.workspace = true` | **改为继承**（消除重复声明） |
| 4 | `apps/tl-desktop/src-tauri/tauri.conf.json` | `"version": "0.7.0"` | `"version": "0.7.0"` | 已对齐，未动 |
| 5 | `apps/tl-desktop/ui/index.html` `#about-version` / `appInfo.version` | `0.7.0`（含口径注释） | `0.7.0` | 已对齐，未动 |
| 6 | 其余 11 个成员 crate 的 `Cargo.toml` | 无 `version` 行（`version.workspace = true`） | 不变 | 已走继承 |
| 7 | `Cargo.lock` | `tl-mesh 0.7.0` / `xtask 0.7.0` | **不变**（仍 0.7.0） | 无需改；改声明形式不影响锁定版本 |
| 8 | `tests/toolbox_compare.mjs` 报告头 | 硬编码 `- TensorLab：0.2.1（debug）` | 改为**运行时从根 `Cargo.toml` 读取** `[workspace.package] version` | **修根因**：报告头不再滞后 |
| 9 | `docs/cli.md` REPL 示例 banner | `TensorLab 0.2.1 (kernel: RunMat 0.6.2)` | `TensorLab 0.7.0 (kernel: RunMat 0.6.2)` | 文档示例对齐 |
| 10 | `docs/testing/toolbox-report.md` 报告头 | `0.2.1`（由 #8 的旧生成器写出） | `0.7.0` | 已生成产物手工同步；下次跑 compare 由修正后的生成器自动正确 |

## 四、刻意**不改**的「0.3.0 / 0.2.1」残留及理由（避免把历史写成现状）

| 位置 | 内容 | 为什么不改 |
|---|---|---|
| `docs/releases/v0.2.1.md`、`v0.3.0.md`、`v0.1.md`、`v0.2.md` | 历史发行说明，标题/产物名/哈希 | **历史版本号合法存在**；`docs/review/2026-12-03-裁决记录.md` 已明令"历史发布记录保持原样不改写" |
| `docs/review/2026-12-02-*`、`2026-12-03-*` | 历史评审/现状分析记录中的 0.3.0 | 属"当时的版本事实"，改写即篡改记录 |
| `docs/facts.md`、`docs/review/2026-12-06-gates-v0.8.md` | 索引行、基线口径声明中引用 `0.3.0→0.7.0` 的变迁 | 描述的就是版本变迁本身，必须保留 |
| `docs/toolboxes/sic-dependency-audit.md`、`docs/parity-base-matlab.md` | `tensorlab version` 输出实录 / 对拍时点标定（0.3.0） | 是**实录**与**对拍时点标定**，已加时点注；改数字等于篡改证据 |
| `dist/tensorlab-0.2.1-windows-x64/`、`dist/tensorlab-0.3.0-windows-x64/` | 实际发行产物**目录名** | 是磁盘上真实存在的产物实体，改名会让目录与发行说明/哈希对不上；`dist/` 当前**没有** 0.7.0 产物，写 0.7.0 即为不实 |
| `README.md:30-31` | `tensorlab-0.3.0-windows-x64.msi/.zip` 下载链接 | 指向的是**已发行的 0.3.0 产物文件名**；在真出 0.7.0 安装包之前改成 0.7.0 会指向不存在的文件 |
| `.tmp/`、`frozen/v0.1.0`、`frozen/v0.2.0`、`.agents/backup/` | 工作副本/冻结快照/备份 | 非当前工作树声明，不属于"全仓版本声明"，且改动会污染冻结基线 |

> 判定口径：**当前工作树中"声称自己是什么版本"的地方必须唯一等于 0.7.0**（上表第三节 #1–#10 已全绿）；**描述历史或实录的地方保留当时数字并需可追溯**（第四节）。两者不是"残留"而是"历史"。

## 五、可复跑的校验方法

```powershell
# 1) 单一真值来源
Select-String -Path Cargo.toml -Pattern '^\s*version\s*='      # 期望 [workspace.package] 下 = "0.7.0"
# 2) 无成员再写死版本号（期望输出为空）
Get-ChildItem -Recurse -Filter Cargo.toml | Where-Object { $_.FullName -notmatch '\\target\\|third_party|\.tmp|frozen|dist' } |
  Select-String -Pattern '^\s*version\s*=\s*"'
# 3) 硬证据：分层门
cargo run -p xtask -- layers
# 4) 报告头版本（下次跑 compare 后自动为 0.7.0）
node tests/toolbox_compare.mjs --no-matlab   # 或直接看 docs/testing/toolbox-report.md 第 5 行
```

## 六、改动文件清单（本任务）

| 文件 | 改动 |
|---|---|
| `tools/xtask/src/main.rs` | `LAYERS` 新增 `("tl-mesh", 1)` + 归层理由注释 |
| `crates/tl-mesh/Cargo.toml` | `version = "0.7.0"` → `version.workspace = true` |
| `tools/xtask/Cargo.toml` | `version = "0.7.0"` → `version.workspace = true` |
| `AGENTS.md` | 分层表 L1 增加 `tl-mesh` 行 |
| `docs/architecture.md` | ASCII 分层图 L1 增加 `tl-mesh`；「未入表成员待裁决」段改为「已归 L1 + 证据」 |
| `CHANGELOG.md` | `[Unreleased]` 增「架构/版本口径收口」条（明确不升版） |
| `tests/toolbox_compare.mjs` | 报告头版本改为运行时读 `Cargo.toml`（修根因） |
| `docs/cli.md` | REPL 示例 banner 0.2.1 → 0.7.0 |
| `docs/testing/toolbox-report.md` | 报告头 0.2.1 → 0.7.0（生成产物同步） |

## 七、风险与遗留

1. **`tests/toolbox_compare.mjs` 属 toolbox-lead 域**：本次仅改"报告头版本读取"4 行，未动对拍逻辑与判据。若 toolbox-lead 同时整文件重写，本改动可能被覆盖——覆盖不影响门禁正确性（只是报告头退回硬编码），需重做。
2. **`dist/` 无 0.7.0 产物**：版本已统一到 0.7.0 但**没有对应的 0.7.0 安装包**（`dist/` 最新为 0.3.0），README 下载链接仍指向 0.3.0。这是"版本口径已对齐、发行物未跟进"，属于发布环节遗留，**不是**本次收口范围。
3. **`cargo test --workspace` 全量仍未跑**（基线阶段 BLOCKED-BY-LOCK）：本次改动触及 `Cargo.toml`×2、`main.rs`、`xtask/Cargo.toml`，虽 after layers 已编译通过，但**未经全量 test 验证**，交 TL-GATE-BASELINE-REST 收口。

## 八、证据日志

- `docs/review/logs-2026-12-06-baseline/layers-before.log`（before layers 原文）
- `docs/review/logs-2026-12-06-baseline/layers-after.log`（after layers 原文）
- 平台：Windows 10.0.19045；cargo 1.99.0 / rustc 1.99.0 / node v24.14.1

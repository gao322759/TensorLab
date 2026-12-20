# `xtask layers` 覆盖面 + runmat↔tl 依赖事实（只读采集）

> 目的：回答 Leader 三个问题——① 54 条边里有没有目标是 `runmat-*` 的、扫描器是跳过还是映射、跳过几条；② `runmat-*` 有没有反依赖 `tl-*`；③ `use runmat_core` 在 tl-kernel 之外有几个。全部只读，未改码、未构建（xtask 自身缓存命中 1.94s）。

## 0 口径

- 依赖键解析：逐 `Cargo.toml` 读 `[dependencies]` / `[dev-dependencies]` / `[target.*.dependencies]` 节内 `name = …` 键（**与 `xtask` 同语义**：后者取 `["dependencies","dev-dependencies"]` 两张表的键）。
- 扫描对象：`crates/**` + `apps/**`（13 个 manifest，与 xtask 报的 `13 manifests` 一致）；`third_party\runmat` 下 46 个 manifest。
- 无 BOM / UTF-8 读取；排除 `target\`、`node_modules\`、`icons\`。

## 1 `xtask layers` 实际行为（代码依据）

- `find_workspace_manifests`（`tools\xtask\src\main.rs:44-77`）只 `walk(root.join("crates"))` 与 `walk(root.join("apps"))`，深度 ≤ 4 ⇒ **`third_party\runmat` 永不进入 `discovered`**。
- 依赖判定（`main.rs:119-128`）：`discovered` 里查不到 ⇒ 当 **external**；只有 `self_layer == Some(0)` 时才按 `L0_ALLOWED_EXTERNAL`（`main.rs:31` = `serde`/`serde_json`/`runmat-value`）校验，**其它层 `continue`，零检查**。
- `LAYERS`（`main.rs:14-28`）只有 10 个 `tl-*` 有层号；`runmat-*` **无任何层号**，不存在隐式映射。

## 2 54 条边的构成（与 xtask 报数完全对齐）

| crate | 层 | 依赖键数 | 其中指向 `runmat-*` |
|---|---|---|---|
| `tl-types` | L0 | 3 | **`runmat-value`（1）** |
| `tl-linalg` | L1 | 0 | — |
| `tl-mesh` | L1 | 0 | — |
| `tl-kernel` | L2 | 11 | **`runmat-async`、`runmat-builtins`、`runmat-core`、`runmat-runtime`、`runmat-value`（5）** |
| `tl-parser` | L3 | 2 | — |
| `tl-interpreter` | L4 | 3 | — |
| `tl-jit` | L5 | 3 | — |
| `tl-mex` | L6 | 2 | — |
| `tl-toolbox` | L7 | 5 | — |
| `tl-commands` | L8 | 7 | — |
| `tl-cli`（app） | 未分层 | 6 | — |
| `tl-mcp-server`（app） | 未分层 | 6 | — |
| `tl-desktop`（app） | 未分层 | 6 | — |
| **合计** | | **54** | **6** |

**结论**：54 条边中 **6 条目标为 `runmat-*`**；**5 条被静默放过**（`tl-kernel` 的 5 条，走 `else`+`continue`），**1 条走 L0 allowlist 并通过**（`tl-types` → `runmat-value`）。**无隐式层映射**。
⇒ 「0 违规」这一结论对 **tl→runmat 方向同样是空白**；对 runmat 家族内部层属则完全没有覆盖。

## 3 反向依赖：`runmat-*` → `tl-*`

- 扫 `third_party\runmat` 下 **46 个 `Cargo.toml`**（排除 `target\`）的 `[dependencies*]` 节：
  - 键名形如 `tl-*` 的：**0**
  - `path =` 指向 `tl-` 的：**0**
- **反向边 = 0**，runmat 家族不依赖 TensorLab 任何 crate，方向干净。

## 4 `use runmat_core` 落点

全仓（排除 `third_party\`、`target\`）共 **15 个 .rs 文件**命中 `use\s+runmat_core`，**全部属于 tl-kernel 本体或其历史副本**：

| 类别 | 路径 | 命中数 |
|---|---|---|
| 本体 | `crates\tl-kernel\src\lib.rs` | 4 |
| 本体测试 | `crates\tl-kernel\tests\classdef_path.rs` | 2 |
| 本体测试 | `crates\tl-kernel\tests\k13_isolation_canary.rs` | 2 |
| 本体测试 | `crates\tl-kernel\tests\k28_continue_semantics.rs` | 2 |
| 本体测试 | `crates\tl-kernel\tests\k36_classdef_canary.rs` | 2 |
| 本体测试 | `crates\tl-kernel\tests\k41_anonymous_multioutput.rs` | 2 |
| 本体测试 | `crates\tl-kernel\tests\kernel_canaries.rs` | 2 |
| 本体测试 | `crates\tl-kernel\tests\no_fake_echo_semantics.rs` | 3 |
| 历史副本 | `frozen\v0.1.0\crates\tl-kernel\src\lib.rs` | 4 |
| 历史副本 | `frozen\v0.2.0\crates\tl-kernel\src\lib.rs` | 4 |
| 历史副本 | `.tmp\rotest\crates\tl-kernel\src\lib.rs` | 4 |
| 历史副本 | `.tmp\rotest\crates\tl-kernel\tests\classdef_path.rs` | 2 |
| 历史副本 | `.tmp\rotest\crates\tl-kernel\tests\kernel_canaries.rs` | 2 |
| 历史副本 | `.tmp\rotest\frozen\v0.1.0\crates\tl-kernel\src\lib.rs` | 4 |
| 历史副本 | `.tmp\rotest\frozen\v0.2.0\crates\tl-kernel\src\lib.rs` | 4 |

- **tl-kernel 之外 = 0 个文件**（`crates\` / `apps\` 内非 tl-kernel 路径零命中）。
- 规范「tl-kernel 之外禁止 `use runmat_core`」**当前成立**；`frozen\` 与 `.tmp\rotest\` 是历史快照，不计入现行面，但**已如实列出**（若将来有人把它们当基线比对，应知道它们也含该 use）。

## 5 本轮必须随结论一起引用的限定句（Leader 21:20 裁定）

> 「分层门 0 违规」**仅覆盖 tl-\* 13 个 crate / 54 条依赖边**；`third_party\runmat` **不在扫描范围**，其层属**本轮未验证**；且 `tl-* → runmat-*` 的 6 条边里有 5 条走 `else`+`continue`（外部依赖不校验），故「0 违规」对 tl→runmat 方向亦无覆盖。任何人不许用该 0 违规为 runmat 侧背书。

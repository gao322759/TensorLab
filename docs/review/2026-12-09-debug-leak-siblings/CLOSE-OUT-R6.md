# TL-CHAR-ENTRY-OPENED 收尾记录（R6，2026-12-10 22:36）

> 取向：**用户裁决 2026-12-10 18:52 —— (a) 通模式档（env / CLI，全局全开）**；此前「A（19 独立 descriptor）+ 门恒关」的 Leader 调度决定已作废。
> 本文件在被请求结单的**当刻**重新现采全部三元组；未照抄任何先前报数。

## 0 锚点（唯一被测物，重新现采于 2026-12-10 22:36）

**基于的副本**：`docs\review\2026-12-09-debug-leak-siblings\exe-frozen\tensorlab-1A523765.exe`

| 项 | 值 |
|---|---|
| bytes | **180,784,128** |
| sha256 | **`1A5237657C2F34E5BC45D4357F4F72F60521040E148B9EAC11C59BCC22075417`** |
| mtime | **2026-12-10 22:07:32.589** |

- 一切门态实测（`DOOR-STATE-RESULT-R6.md` / `SIDE-EFFECT-LIST-R6.md`）**全部**跑在这份副本上，未用 `target\debug\` 路径。
- 旧锚 `docs\review\2026-12-09-final-regate\exe-frozen\tensorlab-BB986306.exe`：180,847,104 B / `BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE` / 2026-12-09 08:44:36.129 —— **冻结未动**（bytes/sha/mtime 与登记一致）。
- `target\debug\tensorlab.exe` 在 22:36 现采仍为 180,784,128 B / 22:07:32.589，但 numeric 的 build-r8（cargo 7548 / rustc 20472）**仍在跑**，随时可能覆盖 ⇒ **不作锚点**，仅登记为「同一时刻的活体旁证」。

## 1 验收项逐条状态

| # | 验收项 | 判定 | 证据位置 |
|---:|---|---|---|
| ① | 门关态 R1 逐字节 = `E787A555…A8FA8` | **PASS** | `DOOR-STATE-RESULT-R6.md` §1：`--compat-mode matlab` 与**不传参数**两种读法均 1,483 B / `E787A5554013DE5AB16360612B076DD5E603F5647748B1F2B3386230135A8FA8` |
| ② | 门开态 11 格「必通」 | **RED（0/11）** | 同上 §2：11 格全部由「入口拒绝 char」变为下游错误（`name-value options must be provided in pairs` / `RunMat:CellIndexType` / `X and Y must contain the same number of elements` / `sub2ind:IndexBounds`） |
| ③ | 门开 11 格 MATLAB 真值 | **未采，移交二期单** | 真值脚本未写；本单不以未采项号称通过 |
| ④ | 全局副作用清单（全量对拍） | **PASS（11/11 相同）** | `SIDE-EFFECT-LIST-R6.md` §2/§3；函数级副作用面**明写不在覆盖范围**，由全量复跑 2930 用例承担 |
| ⑤ | `xtask layers` 违规边 0 | **PASS（输入等价已取证）** | `xtask layers: OK (13 manifests, 54 dependency edges checked)` + `layering invariants hold`；13 份 manifest 全早于既有 `xtask.exe`（2026-12-07 06:03:38.834），且源码 `tools\xtask\src\main.rs` 只 walk `crates\`/`apps\`、**不读根 `Cargo.toml`** ⇒ 走既有二进制**等价**，风险项降级为已消解 |
| ⑥ | revert 双向证明 | **PASS（三文件）** | `common\tensor.rs` 42,554→43,619 B（`93BACC8B…`→`B3EA428F…`）、`tl-kernel\lib.rs` 33,444→36,687 B（`E2EF4D06…`→`2062817…`）、`tl-cli\main.rs` 20,911→22,715 B（`771F4159…`→`57A06E4B…`）；forward 与 revert==before 均 True |
| ⑦ | 新 exe 登记 + 固化 | **PASS** | `docs\testing\exe-ledger.md` 已追加 `1A523765…` 一行（产出方/命令/树状态/固化副本）；固化副本命名 `tensorlab-1A523765.exe`；旧锚未覆盖/未移动/未重命名 |

## 2 本单定论（只到这四句，不多说）

> **订正 R1（2026-12-10 22:50 追加，只增不改，原句保留不撤）**：上表 ②「RED（0/11）」与下句 3「门开态 0/11『通』」的**计数口径有缺陷**。那个 `0/11` 由 `chk_door_closed_baseline.m` 的 `emit()` 产出，`emit` 体内是 `f();`（**丢弃返回值**）；而 `RunMat:CellIndexType` 对**纯 double** 同样触发（`@() sum(1:3)`、`@() size(ones(2))`），**与 char 无关、与门态无关**，且在老锚 `BB986306` 上逐字复现（新锚/老锚门关输出 sha 同为 `8499DE95…85F0AA00`）⇒ **`0/11` 测的是 nargout-0 通用缺陷，不是 char 通过率，不得再被引用为 char 对齐度**。取值形态复采见 `docs\review\2026-12-10-l5-char-family-phase2\TRUTH-AND-CURRENT-R1.md`（门开 11 格：8 格能取回值、3 格报错；这 11 格在 R2026a 真值里只有 3 格该成功）。上表 ② 行与定论 3 **保留原文**，本单**不重开**，污染用本订正行处理；二期单 `TL-L5-CHAR-FAMILY-PHASE2` 目标已由 Leader 改写为「8 格该报错的报对 identifier、3 格该成功的对值」。

1. **门生效已证**：`sum('abc')` 门关报错 → 门开 **294**；`mean('abc')` 门关报错 → 门开 **98**（均与 MATLAB 真值一致）；`double`/`numel` 两态一致。
2. **门关不回归已证**：11 格 char 探针 stdout 与 R1 基线逐字节相同，且**默认（不传参）仍关门**。
3. **11 格记红**：门开态 0/11「通」，红因是「这些函数自身的 char 路径未修」，不是门没开 —— 11 格不因本单结单而消失，已由 `TL-L5-CHAR-FAMILY-PHASE2` 承接。
4. **机制缺口单列**：`max('abc')` 门开态仍报 `expected numeric or logical input` ⇒ `max` 不走共享入口（与 11 格不同源），一并移交二期单。

## 3 主产物清单（三元组为 22:36 现采）

| 文件（`docs\review\2026-12-09-debug-leak-siblings\`） | bytes | LF | CR | sha256 |
|---|---:|---:|---:|---|
| `SIDE-EFFECT-LIST-R6.md` | 9,541 | 90 | 0 | `88BA8C02EA12179D86F58FC350CFDCB7E27839B17B934B93D8A6C2D17957C00F` |
| `DOOR-STATE-RESULT-R6.md` | 4,594 | 66 | 0 | `32EAD55A2F98D29928D17A8E065915027CB9AE79E10E3571B31AB0BCE0279C2F` |
| `CONSTRUCTION-ORDER-CHAR.md`（r6） | 56,632 | — | 0 | `01E29C1C71D86D6217F1B776E226557D1AC848A2BBCA456B72D8BC02C0759647` |

**SUPERSEDED-BY 指针（2026-12-10 22:50 追加；上表原值一字不动，保留为 22:36 的事实快照）**

- `DOOR-STATE-RESULT-R6.md` → `SUPERSEDED-BY: 537842093CCB45C52C4380F2A35C5A092D3A430AA5264BF0E1719AE1471CAE9B @ 2026-12-10 22:48:34.124`（订正 R1：§2 新增 nargout-0 `CellIndexType` 订正段；原 4,594 B / LF 66 / `32EAD55A…79C2F` 保留）
- `CLOSE-OUT-R6.md`（本文件**自身**，不在上表）→ 同上订正，22:48:38.337 时为 6,823 B / LF 61 / `78B189FB…2D5A`；**本文件自身指纹不入表**（自指方程无解：写入即变），以 Leader 侧现采为准。
- `SIDE-EFFECT-LIST-R6.md`、`CONSTRUCTION-ORDER-CHAR.md`：本轮**未改动**，上表原值即为现行值。

**须纠正一处旧报数**：施工单在写入 §7.6 后曾报 56,584 B / `17040259…EFDD1`；此后按 Leader 要求补了「（已被 2026-12-10 18:52 用户裁决作废）」一句，文件随之变化 ⇒ **现值为 56,632 B / `01E29C1C…59647` / mtime 2026-12-10 19:53:06.929**。旧数不再引用。

## 4 挂起尾巴（均不阻塞本单结单）

1. **build-r8 关窗后**跑一次 `cargo run -p xtask -- layers` 作**独立补证**（不改本单结论；失败则另立单）。
2. **`cargo test`（Rust 单测面）** 交 platform 的全量门（Step6/Step7），不由本单背。
3. **11 格 + `max` 机制缺口** → `TL-L5-CHAR-FAMILY-PHASE2`（前置 = 本单结单）。

## 5 未验 / 不外推

- 本单全部结论**只对** `1A5237657C2F34E5BC45D4357F4F72F60521040E148B9EAC11C59BCC22075417` 成立；不含 numeric 22:13:02 改动的 `sind.rs`/`cosd.rs`/`degree_helpers.rs`（晚于本颗 mtime）。
- 函数级副作用面、Rust 单测面、`tl-mcp-server`/desktop 两端二进制 —— **均未验**。
- 「11/11 相同」≠「全局无副作用」；本单不声称 char 已可用，只声称「入口已可承载、门可开、默认仍关、门关逐字节未变」。

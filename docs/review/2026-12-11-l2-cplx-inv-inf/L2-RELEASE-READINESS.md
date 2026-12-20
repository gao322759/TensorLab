# L2-RELEASE-READINESS — `TL-L2-CPLX-INV-INF` 放行就绪件（只读 · 零编译 · 零改码）

> 采集 2026-12-20 02:17（+08:00）。本件只报盘上当前值；不改任何文件、不跑构建、不开窗。

## 1 已就绪件（当前盘上自采，sha256 全值）

| 件 | BYTES | LF | CR | sha256 | 与 Leader 记录 |
|---|---|---|---|---|---|
| 纸面件 `PAPER-ASIN-ATANH-LOCI-AND-CMP-GRID.md` | 15,433 | 175 | 0 | `6f0b129600a559cc059fd2fbdef1d388be44f382bd670b0e29c3f3a3569d5909` | 一致 |
| `CMP-RUN1-INV-INF-FIRST-BATCH.md` | 11,482 | 127 | 0 | `43a2def2fc21aa7de86d35588c2b880cbdea0ffb2fcfa6f67060f481ba174898` | 一致 |
| `CMP-RUN2-INV-INF-SECOND-BATCH.md` | 8,700 | 122 | 0 | `64990565af56dff752877ff4c0ac8e74c5c99312346ae116883d3fc013766581` | 一致 |
| `FIX-OPTIONS-ASIN-ATANH-CPLX.md`（含 §7 追加） | 10,263 | 105 | 0 | `7be51968f4e9998b98c206fa78a0f8d3f6140f1ea4e0f0594a725be10a0e197a` | §7 追加后值我 01:44 已报、**Leader 未回核**；追加前 7,771 / `61ddd104…d17971e` 已作废 |

## 2 放行后动作（一句话一条，不写实现）

- **选 A**：第一刀 = `asin.rs:209-210`（或 `:363-366`/`:368-382`）与 `atanh.rs:214-215`（或 `:391-394`/`:335-349`）的复数入口/闭包加分量分支（同时定短路值过不过出口 `zero_small`）；验收 exe = 放行窗新构并冻结的 exe，回放 RUN1/RUN2 的 20 格探针。
- **选 B**：第一刀 = 以自写函数替换 `asin.rs:364/:373/:377`、`atanh.rs:392/:340/:344` 的 `num-complex` 调用；验收 exe 同上，但 20 格不够，须补 f32 与有限复数补格。
- **选 C**：第一刀 = `times.rs` 标量×复数 `:724`（草稿 `times-724-946-R-B.diff`，NOT APPLIED；属 `TL-L2-CPLX-SCALAR-SCALE-R2`）；验收 exe = 同窗新构 exe + 该单 20 格 before/after（RUN1 表 A 10 格输入就此可测）。
- **选 D**：第一刀 = `Cargo.lock:3989-3992` 或 vendor 补丁 `num-complex lib.rs:450-454`/`:560-570`；验收 exe = 同窗新构 exe + 20 格回放，另须补 `asin`/`atanh` 以外调用方回归。
- 统一：验收 exe 一律用放行窗自构并冻结的新 exe（`target` 现物与源码不配对，**不用**；`exe-frozen\tensorlab-380bf0df.exe` 只能当改前锚）。

## 3 回归护栏（出处 + 清单）

- 出处：`docs\review\2026-12-09-l2-elfun-inv-inf\AFTER-R10.md`（19,998 B / LF 204 / CR 0 / sha256 `84a67aca965a282110884213ac48c091db11e7220dd77a000cd5867fa7ba9fc2`）§1「统计（三档）」。
- **35 格逐位不变 19 格**：`A3 A5 B3 B4 B5 B6 B7 C3 C5 C6 C7 D1 D2 E1 E4 E5 F3 F7 F8`（D1/D2 仍 `NaN`，按裁定出 L2、不算「通过」）。
- **r10 已对齐 15 格**（改前 FAIL/错值 → 改后逐位=真值）：`A1 A2 A4 B1 B2 C1 C2 C4 E2 E3 F1 F2 F4 F5 F6`。
- 另 `A6 asin(-2)` 归「tol 内 1 ulp 改善」，**不记修复**（读法警告见该件 §1）。
- **放行后第一轮先跑**：35 格探针 `.tmp\stage\inv\inv_after_probe.m`（2,954 B / sha256 `cda3c44cf1a12776315d2ae55f70f15faf15306f25ab6272351770911f37e24e`）→ 对 `raw-inv-after-r10\inv_after_probe.stdout.bin`（1,561 B / LF 35 / sha256 `5c0fdcbcca3a3d5adc74ab296d6b763b756a50c579071cf11de150617e21b2e4`）逐字比「19 格逐位不变 + 15 格逐位=真值」；任一位变化即停，通过后才跑 CMP 20 格探针（`truth\inv_inf_cmp*.m` 四件）。

## 4 当前锚（源码 = M0 态、未改；本次自采）

| 文件 | BYTES | LF | CR | sha256 | mtime |
|---|---|---|---|---|---|
| `…\builtins\math\trigonometry\asin.rs` | 29,619 | 731 | 0 | `15cc7332555e560c410096d0e6e2d04da85c175a0a63cdc7f484c02eb3419af7` | 2026-12-11 00:53:23.094 |
| `…\builtins\math\trigonometry\atanh.rs` | 35,778 | 893 | 0 | `27f3d3751f2f494c422ce3ad7ecf99b6f4208ec163ed96b0b7341c326fd3be1a` | 2026-12-11 00:53:23.094 |
| `…\builtins\common\shape.rs` | 6,870 | 195 | 0 | `799cd0cd6d26967c8f541a1fe1f014d0d416dee466a4356032a02c8303802358` | 2006-07-24 09:21:28.000（vendor 归一，不作品版依据） |

`asin.rs` / `atanh.rs` 的 sha256 与 `FIX-OPTIONS` §6、纸面件 §1 登记值一致 ⇒ **M0 态、本单未改过任何一行**。
本件自身 BYTES / LF / CR / sha256：见交付消息（写入后实测）。

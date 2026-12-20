# 补丁状态视图（**视图，非权威**）

> **权威在 `third_party/runmat/PATCHES.md`（31,249 B，mtime 2026-12-07 13:56:22，sha256 `9266429D6D715B45…`）；本文件仅为"按状态聚合的视图"，冲突一律以权威为准。**
>
> 建立：2026-12-07 15:0x ｜ **降级为视图：2026-12-07 15:1x（Leader 裁定）** ｜ 维护：platform-eng-lead
>
> **为什么降级（我方错误，留痕）**：我曾误判"补丁无统一登记处"——检索命令是 `Get-ChildItem -Filter 'PATCHES*.md' -Recurse -Depth 1`，而 `third_party/runmat/PATCHES.md` 位于第 2 层，被 `-Depth 1` 截掉；于是新建本文件并自称"权威"。Leader 裁定：**双权威是本项目最不能接受的形态，比没有索引危险得多** ⇒ 权威归 `PATCHES.md`，本文件只做横向视图，**不得在此产生任何新结论**。

## 使用规则（视图的边界）

1. **本文件不写新事实**：每条只能**引用** `PATCHES.md` 的补丁编号/小节或产出方报告；发现与权威不一致 ⇒ **以权威为准**，并在此追加一行「视图陈旧」说明。
2. **状态取值只有五个**：`未开始` / `实现中` / `已实现未验证` / `已收口（含排除证据）` / `已放弃（含理由）`。
3. **`已收口（含排除证据）`的含义**：要么实测通过，要么实测证明"它不是某现象的原因"——**必须在「依据」列写清是哪一种**（P7 属后者，不是"白盒用例全绿"）。
4. 不覆盖旧行：状态变化追加新行并注明「取代上一行」。

## 视图（聚合自 `PATCHES.md` §2 与各产出方报告）

| 补丁 | 权威位置 | 层 / 归属 | 状态 | 依据（引用） |
|---|---|---|---|---|
| **P7** `TL-L5-NO-FAKE-ECHO`（失败语句回显未赋值槽的占位 0） | `third_party/runmat/PATCHES.md` **§2 P7**（L93 起；canary 对应表 L150） | L3–L5 / runtime-lead | **已收口（含排除证据）** | runtime 2026-12-07 14:37：pre `0E5302F8…` / post `20C8F661…` 两版 **5 脚本 × run/REPL = 10 格逐字相同、5 组 EXIT=0** ⇒ **无过界证据**。我方 14:40 独立复验 4 格（单条 `1+1` 两版均 `ans = 2`；三语句脚本两版均只出 `ECHO-END`）。**未覆盖** `cargo test no_fake_echo_semantics` 白盒 6 例（本轮禁构建）。`exe-ledger.md` E-1 同步。 |
| P8 K2 标量切片/赋值 | `PATCHES.md` §2 P8（L105 起） | L0–L2 / numeric | 已实现未验证（本颗 exe 未实测） | `exe-ledger.md` 第 31 行树状态记 `K2 标量 x(:)` = `UNKNOWN·未验证` |
| P9 K44 arity（必填缺参不拦） | `PATCHES.md` §2 P9（L116 起） | L0–L2 / numeric | 已收口（`20C8F661` 实测） | `polyval(1)` ⇒ `Error (line 1): expected at least 2 args, got 1`、rc=1（原文 `.tmp/runbook/`） |
| P10 K48 Cardano | `PATCHES.md` §2 P10（L127 起） | L0–L2 / numeric | 已收口（`20C8F661` 实测） | `roots([1 -4 6 -4])` 后 `polyval` 残差 `8.8817841970012523e-16`，与 `K48` §7.0.5「修后」逐字一致 |
| L8 exit 传播 | `docs/review/2026-12-07-repl-exit-code-and-zero-echo-runtime.md` | L8 / app-ide | 已收口（`20C8F661` 实测） | 脚本报错 ⇒ 进程 rc=1（非 0） |
| `TL-FIX-PRINTF-G` | `PATCHES.md` §2 + `docs/review/2026-12-07-K52-printf-format-g.md` | L0–L2 / numeric（builtins 面） | **实现中** | 任务 14:00:51 起 in_progress；**三颗固化 exe 上均未生效**：`fprintf('%d',1+2i)` 全部 `expected numeric argument, got Complex(1.0, 2.0)`、rc=1 ｜ **验收门（Leader 15:14）：只接受 build2 之后的树产物**（build1 的 `format.rs` 不含整数退化规则）；build1 产物 ⇒ `INCONCLUSIVE` rc=3，不得判 PASS。依据：`exe-ledger.md` E-5 + `docs/review/2026-12-07-exe-accept-printfg-checklist.md`（九项探针） |

> 三者分工：**`PATCHES.md` = 补丁级权威**；**`exe-ledger.md` = exe 级权威**（哪颗二进制含哪些补丁、哪些未验证）；**本文件什么都不是**，只是二者的横向索引。

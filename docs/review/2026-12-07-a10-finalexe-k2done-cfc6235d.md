# A10 抽验：K2 完成态 exe `CFC6235D`（21 例）终局对照

> 任务：`TL-VERIFY-A10-FINALEXE`（指派给 toolbox-lead）
> 结论：**21 例 = 13 PASS / 4 FAIL / 4 WARN / 0 TIMEOUT / 0 CRASH / 0 KNOWN / 0 SKIP**，与 `598A62A1` 基线**逐条完全相同（diff 为空）**，**无新增 FAIL**、**4 条极点顺序 FAIL 仍 FAIL**。
> 日期：2026-12-07　运行窗口：`07:14:54.337` → `07:15:12.670`（独占，无并发）

## 1. 被测二进制（两个 exe 必须分清）

| 角色 | 路径 | 大小 | mtime | SHA-256 |
|---|---|---:|---|---|
| **本轮（K2 完成态）** | `target/artifacts/tensorlab-k2done-cfc6235d-20261207-063819.exe` | 181,056,000 B | 2026-12-07 06:38:19 | `CFC6235DE701EA83B367BB61EC1C57525BF8A6E0425107142E7D1040ADFA06A2` |
| 基线（K2 中间态） | `target/artifacts/tensorlab-598a62a1-20261207-034740.exe` | 181,056,000 B | 2026-12-07 03:47:40 | `598A62A1DC9F92EEB951013206DF711993DE36E960D4EE8108C68A82EF921B0E` |

**查重陷阱（leader 提醒，本轮实测确认）**：两者**大小完全相同（均 181,056,000 B）但 sha 不同** ⇒ 尺寸不能当身份。本轮开跑前由脚本实测 sha = `CFC6235D…06A2`，与 leader 给出的值一致，未误用中间态副本。

落盘前复核（脚本输出原文）：`大小 181056000 B | mtime 12/07/2026 06:38:19 | sha256 CFC6235DE701EA83B367BB61EC1C57525BF8A6E0425107142E7D1040ADFA06A2`。

## 2. 运行条件与「未被插写」证据

| 检查项 | 实测 | 判据 |
|---|---|---|
| 并发检查（跑前） | `无其他 node.exe 进程 OK` | 必须空表 |
| runStart / runEnd | `07:14:54.337` / `07:15:12.670` | — |
| `target/toolbox-tests/results.json` | mtime **07:15:12.648**，40,678 B | 落在 [start,end] 内 ⇒ 本轮自写，未被插写 |
| `docs/testing/toolbox-report.md` | mtime **07:15:12.510**，7,338 B | 同上 |
| 最新 trace | `run-trace-20261207-071454.jsonl`，1,120 B，mtime 07:15:12 | 名称时间戳 == 本轮启动时刻 |
| 脚本判定 | `共享写点核对：results.json 与报告 mtime 均落在本轮窗口内 OK` | 三共享写点（`tl/*.m`、报告、`results.json`）均已按 §artifact-freeze 核对 |

> `results.json` 只有 40,678 B（platform 全量轮是 674,541 B）——`--only-fn` 只写 21 条，属预期，不是截断。

**在同一命令内完成快照**（未"先跑后复制"）：

| 快照 | 大小 | mtime | SHA-256 |
|---|---:|---|---|
| `target/tmp-classify/w31/a10-finalexe-20261207-071512.md` | 7,338 B | 07:15:12 | `C1C3E30812634DA0A370746549B492A644EF391AFDAC41410222C2C16B08FA16` |
| `target/tmp-classify/w31/a10-finalexe-20261207-071512.results.json` | 40,678 B | 07:15:12 | `FA32A2A3C41A2E68F1476D77ACB922CB8AD916343C41A5E041F30AE5DF6A8063` |

**耐久副本（`cargo clean` 会清空 `target/`，故在 `docs/review/` 里另留一份全量证据）**：`docs/review/2026-12-07-a10-finalexe-k2done-evidence/`

| 文件 | 大小 | SHA-256 |
|---|---:|---|
| `a10-finalexe-20261207-071512.md` | 7,338 B | `C1C3E308…FA16`（同上，逐字节相同） |
| `a10-finalexe-20261207-071512.results.json` | 40,678 B | `FA32A2A3…8063`（同上） |
| `last-run-20261207-071454.log` | 13,800 B | `F689E7E7BC5B7DDDEC23D9E76B485C5DF6D8C3D3F5021A717318CD615B381F0E` |
| `run-trace-20261207-071454.jsonl` | 1,120 B | `6798A044C7127AF060B4E97AD09CC0D65E6D6F3911B46E09A26B1BD6051AD2AB` |

（`last-run.log` 是单文件覆盖写、下一轮即被覆盖，本轮已随运行即刻复制留存。）

命令：`node tests/toolbox_compare.mjs --only-fn normfit,ss2zp,tf2zp --tensorlab target/artifacts/tensorlab-k2done-cfc6235d-20261207-063819.exe --timeout 60`
执行脚本：`docs/testing/scripts/a10_finalexe_check.ps1`（本轮新增 3b 段：共享写点窗口核对 + results.json 快照）。
runner 退出码 **1**（有 FAIL，属预期）。

## 3. 逐条对照（两个 exe）

「598A62A1」列取自基线快照 `target/tmp-classify/w31/a10-baseline-598a62a1.md`（7,305 B，06:33:19，SHA `B61F3EEB1B1FD2841581E9B3611B33BB7F9DE1262061120C9845DEB16AC2E8EF`）。

| 用例 | 类型 | 598A62A1 | CFC6235D | 一致 | 差异量值（两 exe 同） |
|---|---|---|---|---|---|
| `ss2zp-normal-1` | normal | PASS | PASS | ✓ | max_abs=0 max_rel=0 |
| `ss2zp-normal-2` | normal | PASS | PASS | ✓ | max_abs=0 max_rel=0 |
| `ss2zp-normal-3` | normal | **FAIL** | **FAIL** | ✓ | `p`: abs=1.000e+0 rel=5.000e-1 |
| `ss2zp-boundary-4` | boundary | PASS | PASS | ✓ | max_abs=0 max_rel=0 |
| `ss2zp-boundary-5` | boundary | PASS | PASS | ✓ | max_abs=0 max_rel=0 |
| `ss2zp-abnormal-6` | abnormal | PASS | PASS | ✓ | 两侧同拒（TL：expected 4 inputs, got 5；ML：`Controllib:general:IncorrectIU`） |
| `ss2zp-abnormal-7` | abnormal | WARN | WARN | ✓ | TL 拒 / ML 接受（既有口径差） |
| `tf2zp-normal-1` | normal | **FAIL** | **FAIL** | ✓ | `p`: abs=1.000e+0 rel=5.000e-1 |
| `tf2zp-normal-2` | normal | PASS | PASS | ✓ | max_abs=0 max_rel=0 |
| `tf2zp-normal-3` | normal | **FAIL** | **FAIL** | ✓ | `p`: abs=2.000e+0 rel=6.667e-1 |
| `tf2zp-boundary-4` | boundary | PASS | PASS | ✓ | max_abs=0 max_rel=0 |
| `tf2zp-boundary-5` | boundary | **FAIL** | **FAIL** | ✓ | `p`: abs=6.578e-6 rel=6.578e-6 |
| `tf2zp-abnormal-6` | abnormal | PASS | PASS | ✓ | 两侧同拒（TL：denominator must have nonzero leading coefficient；ML：`Controllib:general:DenomZeroLeadCoef`） |
| `tf2zp-abnormal-7` | abnormal | WARN | WARN | ✓ | TL 接受越界输入（既有口径差） |
| `normfit-normal-1` | normal | PASS | PASS | ✓ | max_abs=1.776e-15 max_rel=3.579e-16 |
| `normfit-normal-2` | normal | PASS | PASS | ✓ | max_abs=3.109e-15 max_rel=6.934e-16 |
| `normfit-normal-3` | normal | PASS | PASS | ✓ | max_abs=4.885e-15 max_rel=1.365e-15 |
| `normfit-boundary-4` | boundary | PASS | PASS | ✓ | max_abs=1.839e-13 max_rel=2.023e-14 |
| `normfit-boundary-5` | boundary | PASS | PASS | ✓ | max_abs=3.553e-15 max_rel=1.558e-15 |
| `normfit-abnormal-6` | abnormal | WARN | WARN | ✓ | TL 接受越界输入（既有口径差） |
| `normfit-abnormal-7` | abnormal | WARN | WARN | ✓ | TL 接受越界输入（既有口径差） |

**机器化 diff（不靠人眼）**：抽取两份快照中所有 `| \`<fn>-<kind>-N\`` 用例行，21 vs 21 行，`Compare-Object` 结果 **`DIFF: none (逐条完全相同)`**。

## 4. 三源自洽（分母校验）

1. 报告汇总表：`函数 3 | 用例 21 | PASS 13 | FAIL 4 | WARN 4 | KNOWN 0 | SKIP 0 | TIMEOUT 0 | CRASH 0` ⇒ **13+4+4 = 21** ✓
2. 分类汇总表：`control 2 函数 / 14 用例 / 8 PASS / 4 FAIL / 0 TIMEOUT / 0 CRASH / 2 WARN` + `stats 1 函数 / 7 用例 / 5 PASS / 0 FAIL / 0 / 0 / 2 WARN` ⇒ 用例 **14+7 = 21** ✓；PASS **8+5 = 13** ✓；FAIL 4 ✓；WARN **2+2 = 4** ✓
3. 逐条表逐行计数：**21 行** ✓（7 条/函数 × 3 函数）

三源一致，无"桶相加 ≠ 分母"。

## 5. 四条 FAIL 的性质（不是新发现，是既有裁定）

| 用例 | TL vs MATLAB | 差异性质 | 根因/归属 |
|---|---|---|---|
| `ss2zp-normal-3` | `p` 差向量 abs=1.0、rel=0.5 | 极点**排列顺序**不同，集合相同 | `toolbox/control/ss2zp.m` 极点排序未按 MATLAB 约定；**既有裁定不修** |
| `tf2zp-normal-1` | `p` abs=1.0、rel=0.5 | 同上 | `toolbox/control/tf2zp.m` 同上 |
| `tf2zp-normal-3` | `p` abs=2.0、rel=0.667 | 同上 | 同上 |
| `tf2zp-boundary-5` | `p` abs=6.578e-6、rel=6.578e-6 | 三重极点附近的**数值顺序/微扰**，量级 1e-6 | 同上（`[1 3 3 1]` 三重极点） |

**口径声明（如实）**：本轮 runner 报告只给**差向量量值**（abs/rel），**未导出两侧的极点序列**；上表"极点排列顺序"是沿用既有裁定的定性描述，**本轮未重新取证两侧序列**。若需要"TL 值 vs MATLAB 值"的逐元素原始数组，需另跑一次导出（本报告不臆造数字）。

**重要**：这 4 条在本轮**没有变绿**（正确），也没有从 FAIL 变成 TIMEOUT/CRASH。

## 6. A 类 shape 修复的终局判定

- **13 条 PASS 全部仍 PASS**，含 A 类 10 条 shape 修复的对应用例（`normfit` 5 条行/列 shape；`ss2zp`/`tf2zp` 的空零点 shape 对应 `ss2zp-normal-1/-2`、`ss2zp-boundary-4/-5`、`tf2zp-normal-2`、`tf2zp-boundary-4`）⇒ **K2 完成态未引入 shape 回归**。
- **无任何 PASS → FAIL**；无需按 leader 约定"立刻停"上报。
- 按 leader 约定：4 条极点顺序 FAIL **照样计 FAIL**，未标注为已知、未绕过。

## 7. 对「06:33:19 基线数字待复核」的处置结论

- 06:33:19 那份基线（`598A62A1`）曾在文档里标「待复核」（双向污染风险）。本轮在新 exe、新时间窗（07:14:54–07:15:12，`node.exe` 空表、`results.json` mtime 落在窗口内）得到**21 行逐条完全相同**的结果。
- **推论边界（不夸大）**：这只证明该组数字**可重现**、且与 K2 完成态一致；**不能**反证 06:32:16 那轮当时确实无并发。⇒ 基线文档的「待复核」标记可解除为「已在新 exe 上重现」，但"当时无并发"仍只有 trace 时间线（无第三 trace）作间接证据。
- `docs/review/2026-12-07-a10-baseline-598a62a1.md` 文首 ⚠ 块已按此更新（见该文件 §0 尾部一行「复核结果」）。

## 8. 影响面与风险

- 本轮仅 3 个函数 21 例的**子集运行**，不代表全量；全量结论另由门禁轮出。
- runner 并发安全性仍未修（三个共享写点），本轮靠"空表 + mtime 窗口"逐轮把关，属**流程性补偿**而非根治（缺陷登记见 `docs/testing/artifact-freeze.md` §3）。
- 未改任何 `.m`、未改用例、未改断言；本轮唯一改动的工程文件是执行脚本 `docs/testing/scripts/a10_finalexe_check.ps1`（新增 3b 段核对，UTF-8 with BOM）。

## 9. 复跑方式

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File docs/testing/scripts/a10_finalexe_check.ps1 `
  -Exe target/artifacts/tensorlab-k2done-cfc6235d-20261207-063819.exe
# 仅做并发+sha 检查：加 -CheckOnly
```

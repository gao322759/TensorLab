# B 项回执：改点 mtime 漂移扫描 + edit_file 回执（第一方）

时间：2026-12-07 21:19–21:21 · 执行人：runtime-lead · 性质：**只读**
约束遵守情况：全程**未起 cargo、未跑 exe、未跑 MATLAB、未取 exe 指纹**。

## 0. 固定起手式（先落 TEMP，再列目录）

```
TEMP=f:\软件开发\UAVWAL~1\TMP_US~1
F:\软件开发\UAVWallOBSTCLsMonitor\.tmp_user
```

## 1. 扫描命令原文（可复跑）

```powershell
"TEMP=$env:TEMP"; (Get-Item $env:TEMP).FullName
$root='F:\软件开发\TensorLab'
$cut=[datetime]'2026-12-07 19:40:34'
$excl='\\(target|\.tmp|node_modules|\.git|dist|\.worktrees)\\'
$all=Get-ChildItem -LiteralPath $root -Recurse -File -Filter *.rs -ErrorAction SilentlyContinue |
      Where-Object { $_.FullName -notmatch $excl }
$hits=$all | Where-Object { $_.LastWriteTime -ge $cut } | Sort-Object LastWriteTime
"cut=$($cut.ToString('yyyy-MM-dd HH:mm:ss'))"
"scanned_rs_total=$($all.Count)"
"hits=$($hits.Count)"
foreach($f in $hits){
  $rel=$f.FullName.Substring($root.Length+1)
  $lines=[System.IO.File]::ReadAllLines($f.FullName).Count
  "{0} | {1} | {2} | {3}" -f $rel,$f.Length,$f.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'),$lines
}
# 排除区内是否存在更新的 .rs（证明没有"藏在排除目录里的第 9 个"）
$ex=Get-ChildItem -LiteralPath $root -Recurse -File -Filter *.rs -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -match $excl -and $_.LastWriteTime -ge $cut }
"excluded_hits=$($ex.Count)"
```

## 2. 扫描范围与排除声明（"恰好 8 个"的前提）

- **范围**：`F:\软件开发\TensorLab` **全仓递归**（不是只扫 `third_party/runmat` + `crates`；`apps`、`tests`、`tools`、根目录脚本树全部在内）。
- **排除的目录**：`target/`、`.tmp/`、`node_modules/`、`.git/`、`dist/`、`.worktrees/`（含任意层级同名目录）。
- **排除区自证**：同一条命令对排除区单独计数 `excluded_hits=0` ⇒ 排除目录里**没有**任何 `.rs` 的 mtime ≥ `19:40:34`，所以"8 个"不是靠排除掉东西凑出来的。
- **分母**：范围内 `.rs` 共 **3,401** 个（`scanned_rs_total=3401`）。
- **未排除**：`.bak`、`docs/`、`third_party/` 里的非 runmat 部分 —— 全部在扫描范围内，没有命中。

## 3. 命中的 8 个文件（mtime ≥ 2026-12-07 19:40:34）

行数口径：下表 `lines(B-ReadAllLines)` = `[System.IO.File]::ReadAllLines(...).Count`；
同口径的另一种实现（数 `0x0A` 再 `+1`）= 下表值 **+1**（8 个文件末尾均有换行，故恒差 1，与 20:20 报告 §② 的 2102/1110/569/2346/356/645/740/2259 逐一对应）。

| # | 相对路径 | bytes | mtime | lines (B-ReadAllLines) |
|---|---|---|---|---|
| 1 | `third_party\runmat\runmat-runtime\src\builtins\array\indexing\find.rs` | 82,739 | 2026-12-07 19:55:38 | 2101 |
| 2 | `third_party\runmat\runmat-runtime\src\builtins\common\tensor.rs` | 42,554 | 2026-12-07 19:55:39 | 1109 |
| 3 | `third_party\runmat\runmat-runtime\src\builtins\math\elementwise\real.rs` | 23,251 | 2026-12-07 19:55:40 | 568 |
| 4 | `third_party\runmat\runmat-runtime\src\builtins\common\linalg.rs` | 11,627 | 2026-12-07 19:59:51 | 355 |
| 5 | `third_party\runmat\runmat-runtime\src\builtins\math\ode\common.rs` | 80,910 | 2026-12-07 19:59:51 | 2345 |
| 6 | `third_party\runmat\runmat-runtime\src\builtins\control\pzmap.rs` | 24,344 | 2026-12-07 19:59:52 | 644 |
| 7 | `third_party\runmat\runmat-parser\src\parser\expr.rs` | 30,298 | 2026-12-07 20:07:49 | 739 |
| 8 | `third_party\runmat\runmat-vm\src\interpreter\runner.rs` | 92,170 | 2026-12-07 20:18:16 | 2258 |

- **时间窗**：19:55:38 – 20:18:16，与你给的区间逐秒一致。
- **无漂移**：上表 `bytes` 与 20:20 落笔报告 §② 的 8 个 `bytes` **逐项完全相同**（82,739 / 42,554 / 23,251 / 11,627 / 80,910 / 24,344 / 30,298 / 92,170）⇒ build3 期间这 8 个文件**一个字节都没被改**（含 build 脚本、formatter 等外部动作）。

## 4. 有没有第 9 个 `.rs` 被动过

**0 个。**

判定依据 = 同一条命令的计数输出：

```
scanned_rs_total=3401
hits=8
excluded_hits=0
```

即：范围内 3,401 个 `.rs` 中，mtime ≥ 19:40:34 的只有 8 个；排除区另计为 0 个。**8 + 0 = 8，无第 9 个。**

## 5. edit_file 第一方回执：**未留存，无法出具**（如实登记为未取证）

Leader 要的"逐次 `1 replacement` 原文 + 大致时刻"表格，**我出不来**。原因：

- 当时那 12 次 `edit_file` 的工具**返回值没有被落盘**，只在会话上下文里，会话已被压缩；事后无从重建每次调用的原文与时刻。
- 我能给的第一方材料只有两类，**都不是工具回执**：
  (a) 落笔当时自己写的改动点清单（本仓 `docs/review/2026-12-07-l5-batch-landing-report.md` §③，A1–A7 / B1–B2 / C）；
  (b) 现在对改后文件的可核计数（见下）。

### 5.1 现在可核的改动点（第一方、只读、可复跑）

命令：`grep 'use crate::builtins::introspection::class::class_name_for_value;|class_name_for_value\('`，范围 `third_party/runmat/runmat-runtime/src/builtins`。

| 文件 | 新增 `use` 行 | 新增调用点（当前行号） | 小计 |
|---|---|---|---|
| `array/indexing/find.rs` | `:22` | `:786` | 2 |
| `common/tensor.rs` | `:10` | `:262`、`:580` | 3 |
| `math/elementwise/real.rs` | `:16` | `:165` | 2 |
| `common/linalg.rs` | `:3` | `:200` | 2 |
| `math/ode/common.rs` | `:8` | `:240` | 2 |
| `control/pzmap.rs` | `:22` | `:282` | 2 |
| **合计（runtime 侧）** | **6** | **7** | **13** |
| `runmat-parser/src/parser/expr.rs` | — | B1 `parse_matrix` / B2 `parse_cell` | 2 |
| `runmat-vm/src/interpreter/runner.rs` | — | C：`:712-718` 起、`:1138-1146` 止 | 2 |

**这 13+2+2 是"改动点"，不是"edit_file 调用次数"**，两者不能互换。

### 5.2 必须一起登记的偏差（不改就等于伪证）

1. **"12 次 edit_file"这个数字现在没有任何第一方回执支撑** ⇒ 建议在落笔报告 §① 与 P3 清单 E1 里把它降级为 `UNVERIFIED`，或改写为：
   > 改前未采三元组（git 不可用）；替代证据 = 全仓 mtime 范围扫描 8/8 精确命中（3,401 分母、排除区 0）+ 改动点可核（runtime 13 处 / parser 2 处 / runner 2 处）；`edit_file` 调用次数未留存。
2. **行号偏差**：落笔报告 §③ 的 7 个行号与**当前文件**差 1（`find.rs:785→786`、`tensor.rs:261→262`、`:579→580`、`real.rs:164→165`、`linalg.rs:199→200`、`pzmap.rs:281→282`），仅 `ode/common.rs:240` 两侧相同。因为 `bytes` 完全没变，可排除"内容被改"，**成因未逐文件确认，标为未定论**，不当作结论。

## 6. 未做 / 边界

- 未取任何 exe 的 sha/bytes/mtime（按令由 numeric 自报 + platform 复算）。
- 未跑 `m1_*` 回归（等 platform 判"逐项一致"后由 Leader 发令）。
- 未改任何源码与既有文档；本文件为唯一新增产物。

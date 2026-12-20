# TL-GAP-B12-CORR 交付报告：`gaps.md` B12 最小指针改判

- 性质：**文档改判**，未改任何源码/用例/断言/runner，未构建、未跑 cargo、未跑 exe。
- 方法：**按字节切 → 行末追加 / 中段插入 → 拼回**，全程 `File.ReadAllBytes` / `WriteAllBytes`，不经文本编辑器、不做行尾规范化。
- 范围：只碰 `docs\gaps.md` 的两处（B12 行末、B12 行之后插入一行）。**未改 B12 原句、未改他人段落、未顺手整理任何其他行。**

## 1. 三件套（分开给，逐项可复算）

### 1.1 ① 行内追加（B12 原行 → 新行）

| 项 | 值 |
|---|---|
| 原 B12 行（不含行尾 CRLF） | **947 B** / sha256 `D86297FD05E5F3540139B4D013FF05F61630B7300BE3CDED5B13141DB44E11F7` |
| 追加段（文本，UTF-8 无 BOM） | `（措辞更正见 B12-CORR）` = **30 B** / sha256 `9D6F1C6CD110643014E255DD1DE915EB573DC57D95F01798E940E68DB43F1DEE` |
| 新 B12 行（不含行尾 CRLF） | **977 B** = 947 + 30 / sha256 `65590398627664D3F6C8AF2BC0994468F3A96E6647C6D6D12DBBEAB6C2CA1B6D` |
| 原句是否改动 | **未改一字**：改后行前 947 B 的 sha256 回读 = `D86297FD…4E11F7`，与改前**逐位相同**（`EQUAL=True`） |

- **落点选择（显式声明）**：追加在**行末**、即该表格行最后那个 ` |` 之后，**没有插进任何单元格内部**。
  理由：B12 的末单元格文本以 ` |` 收尾，若把指针写进末单元格，就必须改动该单元格内容，与「原句一个字不改」直接冲突。markdown 渲染时最后一个 `|` 之后的文本不参与成表，因此既满足「行末追加」，也不破坏表格结构（改后该行 `|` 计数 = 5，与 B 表 4 列表头一致，未变）。
- 改后行尾部回读：`…非本轮修复项 |（措辞更正见 B12-CORR）`

### 1.2 ② 中段插入（新增 `B12-CORR` 表行）

| 项 | 值 |
|---|---|
| 插入偏移 | **5,737**（= B12 行起点 4,758 + 新行 977 + CRLF 2），即**紧接 B12 行的 CRLF 之后、原第 32 行空行之前** |
| 插入段 | **802 B** = 行文本 800 B + CRLF 2 B / **LF 1** / sha256 `EEB73FC37F5E34BBF9A99C91637A4652388D02B68477260737AD80053232D5E8` |
| 段源副件 | `.tmp\reconcile\b12corr_row.md`（800 B，UTF-8 无 BOM，单行无行尾换行；拼装时由脚本补恰一个 CRLF） |
| 位置合规 | 插入行以 `| **B12-CORR** |` 开头、4 个单元格（`|` 计数 = 5），是 **B 表内的合法续行**，表格未被截断 |
| 等价校验（关键） | **删掉插入段 + 把 B12 行还原成 947 B 原行** ⇒ 重建 sha256 = `F0B1727ADB6947F44613C175C02DE2EA6EF14DC4EB06A80E5F144F0C791A03BE` = **改前 sha**（`rebuildEqOrig=True`，`REBUILD_EQUALS_ORIG`） |

> 只删插入段会得到「已替换 B12 行」的中间态，因此按要求做了**两步还原**的等价校验（删段 + 还原替换行），
> 不接受「diff 看着一样」、也不用「前缀相同」代替它。

### 1.3 ③ 改前副件

`docs\review\2026-12-09-gaps-b12-corr\gaps.before.md` = **113,283 B** / LF 309 / CR 309 / 口径B 309 / sha256 `F0B1727ADB6947F44613C175C02DE2EA6EF14DC4EB06A80E5F144F0C791A03BE`
（写入后回读，bytes/sha 与改前逐位相同）

## 2. 改前 / 改后总账

| | 改前 | 改后 | 闭合 |
|---|---|---|---|
| bytes | 113,283 | **114,115** | +832 = 30（追加）+ 802（插入段）✓ |
| LF | 309 | **310** | +1（插入 1 行）✓ |
| CR | 309 | **310** | +1 ✓ |
| 口径B 行数（`ReadAllLines`） | 309 | **310** | +1 ✓ |
| 裸 LF（前一字节非 0x0D 的 0x0A） | 0 | **0** | 未混入裸 LF ✓ |
| sha256 | `F0B1727A…1A03BE` | `CB827A3D70885A34F847E951C5C383E3EF042B881FBC97AFA1FCBE3177BABBA8` | — |
| 前缀 [0, 4,758) | — | — | `PREFIX_IDENTICAL=True` ✓ |

**硬校验结论：`CR == LF == 口径B 行数` 三数相等（310 == 310 == 310），且裸 LF = 0 ⇒ 通过。** 全文仍为纯 CRLF。
按 Leader 01:55 的临时规则并列记账：本文件末字节 = 0x0A，故「按 0x0A+1 记账」为 311（不采用，仅并列注明）。

## 3. 新增条目 B12-CORR 的三项内容（逐条对应任务书）

1. **原措辞易被误读**：B12 把 `addpref`/`ispref`/`rmpref` 三者并列，读者会以为三者都已实现 —— 新行首句即写明「易被读成三者都已实现」。
2. **`rmpref` 未实现**：实测 `rmpref('tlverify')` ⇒ `Error (line 1): Undefined function: rmpref`，**exit 1**。
3. **`addpref`/`ispref` 存在但不跨进程**：单进程内两侧一致；MATLAB 有 `prefdir` 落盘（新进程 `ispref=1`），TL 无（新进程 `ispref=0`）。
- 证据去向写在新行里：§G（`docs/review/2026-12-09-gap-addpref-persist/`）与 `docs/review/2026-12-08-rerun-10fail-triage/`（P5B/P6）**两套独立取证互为旁证**。
- 边界写在新行里：**只更正措辞，不预判判据怎么改**；是否归 KNOWN-CASE、是否实现 `rmpref`、落盘位置/格式由用户裁。

## 4. 自曝（过程瑕疵，不自辩）

1. **`b12splice.ps1` 首跑失败**：我把项目根写成中文字面量 `'F:\软件开发\TensorLab'`，PS 5.1 按 ANSI(936) 读 `.ps1` ⇒ 路径变成 `F:\杞�浠跺紑鍙慭TensorLab`，`ReadAllBytes` 抛 `DirectoryNotFoundException`，**未写入任何字节**（失败发生在读取阶段，脚本在写盘前先做完全部校验）。已改为 `(Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path` 后重跑。这是今晚**第 N 次**同类编码坑，已确认「.ps1 里不许出现任何非 ASCII 字面量」应升级为硬规矩（含中文路径）。
2. **脚本是"先校验后落盘"**：所有 throw 都发生在 `WriteAllBytes($gaps, …)` 之前；失败即未写。首跑失败那次 `gaps.md` 保持 113,283 B / `F0B1727A…`（重跑时读到的改前值即为证）。
3. **未做**：未验证 markdown 渲染效果（无渲染器可跑）；未核 B 表其余行是否还有同类措辞问题（不在本单范围，发现即报不即改）。
4. **顺手发现、单独报、本单未修**：§G 与 §H 之间的编号体系（K 数字位 / 命名式 K-xxx / D- 判据缺陷族）目前并存，属编号治理问题，需 Leader 裁一次口径，不在本单处理。

## 5. 复现命令

```
powershell -NoProfile -ExecutionPolicy Bypass -File "<项目根>\.tmp\reconcile\b12splice.ps1"
```
（脚本内所有路径由 `$PSScriptRoot` 派生，无中文字面量；`gaps.md` 路径 = `$PSScriptRoot\..\..\docs\gaps.md`）

脚本自检项（任一不满足即 throw，不落盘）：`line 31 is B12`、`B12 行以 CRLF 结尾`、`裸 LF == 0`、`CR == LF == 口径B`、`PREFIX_IDENTICAL`、`REBUILD_EQUALS_ORIG`。

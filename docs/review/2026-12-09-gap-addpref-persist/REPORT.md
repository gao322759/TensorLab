# TL-GAP-ADDPREF-PERSIST · 登记缺口：`addpref`/`ispref`/`getpref` 跨进程持久化差异

- 取证时间：2026-12-09 02:0x（+08:00）
- 性质：**纯登记单**。不改 TL 实现、不改任何断言/用例/尺子、不动 `tests\toolbox_compare.mjs`、不改既有报告。
- 主产物：`docs\gaps.md` 文末新增 **§G**（纯追加）；证据树 `.tmp\addpref\`（45 件，含 `manifest.tsv`）

## §0 结论先行

**缺口成立，且没有被推翻**：MATLAB R2026a 的偏好是**磁盘状态**（进程退出后仍在，实测落盘目录 `C:\Users\admin\AppData\Roaming\MathWorks\MATLAB\R2026a`），TensorLab 只在**进程内存**里。

要害在「两进程」这一步：**同一进程内两侧行为完全一致**（`addpref` 后立刻 `ispref` 都是 `1`、`getpref` 都是 `abc`）。所以任何单进程内的自测都会得出「无差异」的错误结论——本缺口只在跨进程暴露。

按任务书要求：本报告**不写判据该怎么改**（是否归 KNOWN-CASE / 是否改用例由用户裁），**也不写「已修复」**。gaps.md 新增节同样只写行为差异 + 影响面 + 复现格。

## §1 环境与被测产物

- MATLAB：`26.1.0.3203278 (R2026a)`，`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -batch "mlproc('<mode>')"`（**不是**需提权的 `bin\matlab.exe`）；`prefdir` 实测 = `C:\Users\admin\AppData\Roaming\MathWorks\MATLAB\R2026a`
- TensorLab（冻结产物）：`target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe` = **180,750,848 B / 2026-12-08 22:06:05.311 / `C6BAF9809B468271FF43868B8CEC6C66D0B9D068C38F516868F33F310CCDDAAD`**（**未用** `target\debug\tensorlab.exe`）
- 两侧 cwd 一致：`.tmp\addpref\work`（TL）/ `.tmp\addpref`（MATLAB，需在 pwd 上找 `mlproc.m`）
- MATLAB 全部 **10** 次调用 **exit 0、stderr 0 B**（9 次在 `runall.ps1` 序列里 + 1 次单独的缺失键 `getpref`）；TL 侧共 7 次进程调用，其中 `getpref`（缺失键）与 `rmpref` 两次 **exit 1**，其余 exit 0

## §2 两进程真值（每一步都是一次独立进程）

| # | 动作（新进程） | MATLAB R2026a | TensorLab（C6BAF980） |
|---|---|---|---|
| 0 | `prefdir` | `C:\Users\admin\AppData\Roaming\MathWorks\MATLAB\R2026a` | —（无此概念） |
| 1 | 清态 `rmpref('tlverify')` | `RM_ERR MATLAB:rmpref:GroupMustExist` | `Error (line 1): Undefined function: rmpref`，exit 1 |
| 2 | `ispref('tlverify','mykey')` | `ISPREF 0` | `0` |
| 3 | **同一进程**内 `addpref` → `ispref` → `getpref` | `SAME_ISPREF 1` / `SAME_GETPREF abc` | `1` / `abc` |
| 4 | **新进程** `ispref` | **`ISPREF 1`** | **`0`** ← 缺口 |
| 5 | **新进程** `getpref` | `GETPREF abc` | `Error (line 1): getpref: preference 'tlverify/mykey' does not exist`，exit 1 |
| 6 | **新进程**再 `addpref` 同一 group/key | `ADD2_ERR MATLAB:addpref:PreferenceAlreadyExists` | `ADD2_OK`，exit 0 |
| 7 | `rmpref` 清理 → 再 `ispref` | `RM_OK` → `ISPREF 0` | `Undefined function: rmpref` → `0` |
| 8 | 缺失键 `getpref`（清态后单独一次） | `GETPREF_ERR MATLAB:getpref:GroupDoesNotExist` | `getpref: preference 'tlverify/mykey' does not exist` |

原始输出（UTF-8 直读、按字节保存）：

| 文件 | 字节 | sha256 | 内容 |
|---|---|---|---|
| `out\ml_dir.stdout.bin` | 64 | `548E5365…4EC924E52` | `PREFDIR C:\Users\admin\AppData\Roaming\MathWorks\MATLAB\R2026a` |
| `out\ml_ispref_before.stdout.bin` | 10 | `C002B0C4…B68040396` | `ISPREF 0` |
| `out\ml_sameproc.stdout.bin` | 33 | `0A654ABC…CEBAF4AE` | `SAME_ISPREF 1` + `SAME_GETPREF abc` |
| `out\ml_ispref_after.stdout.bin` | 10 | `5AB0F685…9CBA3A0B` | `ISPREF 1` |
| `out\ml_getpref_after.stdout.bin` | 13 | `D45D4EAD…6A3AD1D` | `GETPREF abc` |
| `out\ml_add2.stdout.bin` | 49 | `074B12E1…2991691A` | `ADD2_ERR MATLAB:addpref:PreferenceAlreadyExists` |
| `out\ml_getpref_missing.stdout.bin` | 46 | `7865F2D5…9895F618` | `GETPREF_ERR MATLAB:getpref:GroupDoesNotExist` |
| `out\tl_ispref_before.stdout.bin` | 2 | `9A271F2A…E3AB86AA` | `0` |
| `out\tl_sameproc.stdout.bin` | 6 | `C3CE0914…D923B881` | `1` + `abc` |
| `out\tl_ispref_after.stdout.bin` | 2 | `9A271F2A…E3AB86AA`（与 before **同 sha**） | `0` |
| `out\tl_getpref_after.stderr.bin` | 149 | `E8BE3CAB…309F1773` | `Error (line 1): getpref: preference 'tlverify/mykey' does not exist`（+ 尾部重复一次，exit 1） |
| `out\tl_add2.stdout.bin` | 8 | `E5A7C661…DE2D7E7` | `ADD2_OK` |
| `out\tl_rm.stderr.bin` | 100 | `3FA534EF…6FD65093` | `Error (line 1): Undefined function: rmpref`（exit 1） |

`tl_ispref_before` 与 `tl_ispref_after` **同 sha**（`9A271F2A…E3AB86AA`，2 B = `0\n`）——两次独立进程读到的字节完全一致，这是「没落盘」最直接的字节级证据。

## §3 差异定性（一处根因 + 三处连坐）

1. **落盘（根）**：MATLAB 偏好写在 `prefdir` 下的磁盘文件里，进程退出后仍在；TensorLab 只在进程内存，进程一退出即丢。
2. **重复 `addpref`**：MATLAB 报 `MATLAB:addpref:PreferenceAlreadyExists`，TensorLab 静默 exit 0。⇒ 同一脚本在 MATLAB 上**第二次运行会红**，在 TensorLab 上不会。这是第 1 条的后果，不是独立缺陷。
3. **`getpref` 取缺失键**：两侧都报错，但标识与文案都不同（`MATLAB:getpref:GroupDoesNotExist` vs `getpref: preference 'tlverify/mykey' does not exist`）。
4. **`rmpref` 缺失**：TensorLab 侧是 `Undefined function: rmpref`（**没有这个函数**），不是「有不持久化的版本」。

## §4 影响面（已写入 gaps.md §G3）

- 依赖「上次运行留下的偏好」的脚本：MATLAB 第二次看到的是上次的值，TensorLab 每次都回到初始态 ⇒ 两侧结果可不同，且差异表现为「某次运行才出现」，单次回归看不出来。
- 以 `addpref` 幂等为前提的初始化/清理流程：两侧退出码与报错行为不同（0 vs 非 0、无错误 vs `PreferenceAlreadyExists`）。
- 用例侧：这类用例进对拍集后 **MATLAB 侧第一次通过、第二次报红**（副作用留在用户 `prefdir`），属「用例自身不可重复」，不是实现回归。
- 边界（必须一起写，否则会被误用成「这条不存在」）：**本差异只影响跨进程**；同一进程内两侧一致（§2 第 3 行）。

## §5 `docs\gaps.md` 修订（纯追加三件套）

| 项 | 值 |
|---|---|
| 改前 | **107,396 B** / 口径 A **251** 行 / 口径 B **251** 行 / LF **251** / CR **251**（全文 CRLF）/ 无 BOM / 末字节 `0x0A` / sha256 `00F29ADCB7ABD6D7AA1A504233BCB74C8F233696D0DFB9E5B47B1B1D671EA7FE` |
| 追加段 | 起点偏移 **107,396**；**5,887 B** / LF **58** / CR **58** / sha256 `A89F0966BD05B2BE3D61314E4A295B6535673314244715108C981A2FAFA00F28` |
| 改后 | **113,283 B** / 口径 A **309** 行 / 口径 B **309** 行 / LF **309** / CR **309** / 无 BOM / 末字节 `0x0A` / sha256 `F0B1727ADB6947F44613C175C02DE2EA6EF14DC4EB06A80E5F144F0C791A03BE` |
| 算术 | 107,396 + 5,887 = **113,283**（余 0）；251 + 58 = **309**（余 0） |
| 前缀校验 | 取改后文件前 107,396 B 计 sha256 = `00F29ADC…671EA7FE` = 改前 sha ⇒ **`PREFIX_IDENTICAL=True`**，既有内容逐字节未变 |
| 改前副件 | `docs\review\2026-12-09-gap-addpref-persist\gaps.before.md` = 107,396 B / `00F29ADC…671EA7FE`（**与改前同字节同 sha**，落盘后回读复核） |

- **为什么必须保留 CRLF**：该文件全文 251 行全部是 CRLF（LF=CR=251）。追加段先在临时文件里以 LF 写，再做 `LF→CRLF` 规范化后按**字节拼装**（`File.WriteAllBytes`，不经文本重编码），改后 LF=CR=309，未混入单独 LF。
- 追加段源文件：`.tmp\addpref\gap_section.md` 5,828 B / `C4C9C32E…11795761`（该文件是 LF；拼装时规范化，故与段实际写入字节 5,887 B 不同——差 58 B = 58 个 CR，账目闭合）。
- 段内不记自身指纹、不记 gaps.md 改后值（坑 40 推论 c：活文件不记自身指纹）；本报告记的是**改前/追加段**的指纹，改后值只在交付 note 与本表出现一次。

## §6 自曝

1. `runall.ps1` 里日志格式串用了**单引号包裹的 `` `t ``**，PS 单引号内反引号不转义 ⇒ `out\runall.log.txt` 里是字面 `` `t `` 而不是制表符。**不影响任何判据**（判据只用 `*.stdout.bin`/`*.stderr.bin` 的字节与文本），但日志可读性差，如实记录。
2. `Add-Content -Encoding UTF8` 在 PS 5.1 下给 `runall.log.txt` 写了 BOM（文件首字节 `EF BB BF`）。同上，只是日志文件，不是证据文件。
3. MATLAB 首轮若把中文路径写进 `-batch` 参数会 exit 0 但 stdout 0 B（同一坑在 L5 复核单里踩过一次）；本单从一开始就用「ASCII 命令行 + `-WorkingDirectory` + 路径写在 `.m` 内」，故未复现。
4. 本单**没有**去翻 TL 源码确认「偏好到底存在哪个结构里」——只做行为取证。若后续要改实现，落盘位置/格式/`rmpref` 语义仍需单独设计（属行为面设计，不是本轮修复项，B12 行也已这样写）。

## §7 未验证

1. 桌面端（Tauri）：**未验证**，未跑 GUI。
2. TensorLab 侧同名键**覆盖**语义（同一进程内 `addpref` 两次同键是否覆盖）**未测**——本单只测了「跨进程不落盘」。
3. `rmpref` 缺失是否波及其它函数（如依赖 `rmpref` 的清理脚本）**未测**，只记录「该函数不存在」。
4. MATLAB 偏好文件的具体文件名/格式**未取证**（只取到 `prefdir` 目录），不影响本缺口判定。

## §8 结论

- 缺口**成立**，未被推翻：MATLAB 持久化、TensorLab 仅进程内；单进程内两侧一致，故必须以两进程取证。
- 已按「纯追加」方式登记进 `docs\gaps.md` §G，含两进程真值表、四处差异定性、影响面与可复跑复现格；**未预判判据改法、未声明已修复**。
- 机器无残留副作用：MATLAB 侧 `rmpref` 清理后 `ISPREF 0` 已验证（§2 第 7 行）。

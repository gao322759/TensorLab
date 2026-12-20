# P2 取证附录（补充取证：不改判据、不改结论）

> 本文件是 `TL-EXE-ACCEPT-PRINTFG` 九项探针结果（`l1_VERDICT.txt`：8 PASS / P2 `INC`，`VERDICT = INCONCLUSIVE`）的**补充取证**，不是新判定。
> **P2 在 `l1_VERDICT.txt` 里仍记 `INC`，本文件一个字都没改它**；本文件不改判据、不改结论、不重跑任何探针、不起构建与 runner。

## 0 文件头（七项）

| 项 | 值 |
|---|---|
| 本文件 sha256 | `970B46717A15607F6D741A9FB3806A4C33DD2A098C952602E4F592300BF8CF99`（**口径**：把本字段的 64 位十六进制替换为 64 个 `0` 后，对整个文件计算 SHA-256；替换前后字节数不变，故下方 bytes/行数即最终文件值。文件内不写"替换后"的自身 sha，避免自指猜测） |
| bytes | 16410（`(Get-Item -LiteralPath <本文件>).Length`） |
| 行数 | 110（`[System.IO.File]::ReadAllLines(<本文件>).Count`，口径 B） |
| mtime | 2026-12-07 21:32:58（本机 `+08:00`；落地后由脚本回写为该值） |
| 生成脚本 | `F:\软件开发\TensorLab\.tmp\kfixprintg\accept_printfg\Write-P2Forensics.ps1`（绝对路径；数字与行全部从 `l1_*` 证据文件读取，不手抄） |
| 方法 | 对受验 exe 做 ASCII/Latin1 字节扫描得 242 个匹配位；每个位取 ±2000 B 窗口内"最近的路径样 token"（`[A-Za-z0-9_\\/:.\-]{6,}\.(?:c\|h\|rs\|cc\|cpp\|hpp)`）做归属分类；窗口内无 token 者扩大到 ±30000 B 再试一次并标注距离 |
| 方法天花板 | 归属是**启发式猜测**，不是 PE 符号表/调试信息解析；"某个字符串是否真的会被打印给用户"用串检**判不了**；"某段代码是否执行过"更超出本方法范围 |

## 1 三类切分（合计必须 = 242）

| 类 | 条数 | 构成 |
|---|---:|---|
| 1 rustc / stdlib（`/rustc/<hash>/library/...`） | **138** | 近距 132 + 远距弱归属 6（2.4–10.8 KB，距离已在 `l1_P2-split-refine.txt` 逐条给出） |
| 2 第三方 registry（`C:\Users\admin\.cargo\registry\...`） | **65** | 近距 62 + 远距弱归属 3 |
| 3 **本项目路径**（`third_party\runmat\...` / `crates\...` / `apps\...`） | **7** | 全部近距（同一 NUL 串内），逐条见 §2 |
| 0 未溯源 | **32** | ±30000 B 内最近的"路径样 token"只是裸文件名（如 `expansion.c` / `component.h`），不含 registry / rustc / 项目前缀 ⇒ **不予归属** |
| **合计** | **242** | — |

**算术自核**：`138 = 132 + 6`；`65 = 62 + 3`；`7`；`32`；合计 `138 + 65 + 7 + 32 = 242` = `total_matches = 242`（`l1_P2-classification.txt` 头行）。

> **口径提醒**：242 是"匹配位"数；Select-String 的 82 是"行"数（exe 里一行 = 换行分隔的二进制 blob，一个 blob 可含 1–N 个位）。两种口径**不可互换**，也不可相加。

## 2 类3（本项目路径）逐条 7 条

| # | offset | pattern | origin | ctx（前后各 30 字符，不可打印字节转 `\xNN`） |
|---:|---|---|---|---|
| 1 | `127029945` | `variant` | `third_party\runmat\runmat-vm\src\compiler\core.rs` | `ontextInvalidMIR assignment invariant violated: indexed assi` |
| 2 | `127030039` | `variant` | `third_party\runmat\runmat-vm\src\compiler\core.rs` | `arget contextMIR assignment invariant violated: DeletionTarg` |
| 3 | `127030368` | `variant` | `third_party\runmat\runmat-vm\src\compiler\core.rs` | `\x00\x00<\x00\x00\x00MIR delete assignment invariant violated: delete mutat` |
| 4 | `127030503` | `variant` | `third_party\runmat\runmat-vm\src\compiler\core.rs` | `nvalidMIR delete assignment invariant violated: delete mutat` |
| 5 | `127030636` | `variant` | `third_party\runmat\runmat-vm\src\compiler\core.rs` | `nvalidMIR delete assignment invariant violated: delete mutat` |
| 6 | `129848285` | `variant` | `LQRthird_party\runmat\runmat-runtime\src\builtins\control\pole.rs` | `\x00\x17\x00\x00\x00\x00\x00\x00\x00stable Hamiltonian invariant subspace is singularlq` |
| 7 | `134060849` | `variant` | `dlupdatethird_party\runmat\runmat-runtime\src\builtins\strings\text_analytics\encoding.rs` | `\x00\x00\x00\x00\x00\xCE\x00\x00\x00\x01\x00\x00\x00!integer label invariant expected \xC0\x08, found \xC0\x00d` |

**性质**：这 7 条**全部**是英文单词 `invariant`（`variant` 作为其子串被匹配到），位于本项目自己的 panic / 错误消息**字面量**中——`runmat-vm\src\compiler\core.rs` 5 条（`InvalidMIR ... invariant violated`）、`runmat-runtime\src\builtins\control\pole.rs` 1 条（`stable Hamiltonian invariant subspace is singular`）、`runmat-runtime\src\builtins\strings\text_analytics\encoding.rs` 1 条（`integer label invariant expected ..., found ...`）。

## 3 `fake` 40 条单表

| # | offset | class | 段 | origin | ctx（前后各 30 字符） | flags |
|---:|---|---|---|---|---|---|
| 1 | `139466801` | `1-rustc-stdlib` | `.rdata` | `D2D2ArrayCubeCubeArrayD3/rustc/b940084d7eb6a299eb4bfeb8e34901bc051e7ac4/library\alloc\src\raw_vec\mod.rs` | `a offscreenswiftshaderllvmpipeFake map\x00\x00\x00\x00\x00\x00\x00\xF8\x19PH\x01\x00\x00\x00b\x00\x00\x00\x00\x00\x00` | `UPPER-FAKE` |
| 2 | `139565026` | `0-untraced` | `.rdata` | `-` | `\x00\x00\x00\x00[\x02\x00\x001\x00\x00\x00assertion failed: fake_iter.next().is_none()\x00\x00\x00\x00` | `HDF5-fake-api,UPPER-FAKE` |
| 3 | `159675871` | `2-registry-third-party` | `.data` | `C:\Users\admin\.cargo\registry\src\rsproxy.cn-e3de039b2554c837\hdf5-metno-src-0.10.4\ext\hdf5\src\H5S.c` | `\x00m\x00e\x00)\x00"\x00\x00\x00\x00\x00\x00\x00can't allocate fake file struct\x00H5S_encode\x00\x00\x00` | `UPPER-FAKE` |
| 4 | `159677178` | `2-registry-third-party` | `.data` | `C:\Users\admin\.cargo\registry\src\rsproxy.cn-e3de039b2554c837\hdf5-metno-src-0.10.4\ext\hdf5\src\H5S.c` | `5\src\H5S.c\x00unable to release fake file struct\x00\x00\x00\x00\x00\x00H5S_enco` | `UPPER-FAKE` |
| 5 | `159681255` | `2-registry-third-party` | `.data` | `C:\Users\admin\.cargo\registry\src\rsproxy.cn-e3de039b2554c837\hdf5-metno-src-0.10.4\ext\hdf5\src\H5S.c` | `hdf5\src\H5S.c\x00can't allocate fake file struct\x00H5S_decode\x00\x00\x00` | `UPPER-FAKE` |
| 6 | `159682378` | `2-registry-third-party` | `.data` | `C:\Users\admin\.cargo\registry\src\rsproxy.cn-e3de039b2554c837\hdf5-metno-src-0.10.4\ext\hdf5\src\H5S.c` | `5\src\H5S.c\x00unable to release fake file struct\x00\x00\x00\x00\x00\x00H5S_deco` | `UPPER-FAKE` |
| 7 | `160253023` | `2-registry-third-party` | `.data` | `C:\Users\admin\.cargo\registry\src\rsproxy.cn-e3de039b2554c837\hdf5-metno-src-0.10.4\ext\hdf5\src\H5T.c` | `\x00m\x00e\x00)\x00"\x00\x00\x00\x00\x00\x00\x00can't allocate fake file struct\x00H5T_encode\x00\x00\x00` | `UPPER-FAKE` |
| 8 | `160253482` | `2-registry-third-party` | `.data` | `C:\Users\admin\.cargo\registry\src\rsproxy.cn-e3de039b2554c837\hdf5-metno-src-0.10.4\ext\hdf5\src\H5T.c` | `5\src\H5T.c\x00unable to release fake file struct\x00\x00\x00\x00\x00\x00H5T_enco` | `UPPER-FAKE` |
| 9 | `160255167` | `2-registry-third-party` | `.data` | `C:\Users\admin\.cargo\registry\src\rsproxy.cn-e3de039b2554c837\hdf5-metno-src-0.10.4\ext\hdf5\src\H5T.c` | `\x00m\x00e\x00)\x00"\x00\x00\x00\x00\x00\x00\x00can't allocate fake file struct\x00H5T_decode\x00\x00\x00` | `UPPER-FAKE` |
| 10 | `160256250` | `2-registry-third-party` | `.data` | `C:\Users\admin\.cargo\registry\src\rsproxy.cn-e3de039b2554c837\hdf5-metno-src-0.10.4\ext\hdf5\src\H5T.c` | `5\src\H5T.c\x00unable to release fake file struct\x00\x00\x00\x00\x00\x00H5T_deco` | `UPPER-FAKE` |
| 11 | `164432516` | `0-untraced` | `.data` | `H5private.h` | `s\x00h\x00a\x00r\x00e\x00d\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00H5F_fake_alloc\x00\x00H5F_fake_alloc\x00\x00H5` | `HDF5-fake-api,UPPER-FAKE` |
| 12 | `164432532` | `0-untraced` | `.data` | `H5private.h` | `\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00H5F_fake_alloc\x00\x00H5F_fake_alloc\x00\x00H5F_fake_alloc\x00\x00H5` | `HDF5-fake-api,UPPER-FAKE` |
| 13 | `164432548` | `0-untraced` | `.data` | `H5private.h` | `ke_alloc\x00\x00H5F_fake_alloc\x00\x00H5F_fake_alloc\x00\x00H5F_fake_alloc\x00\x00H5` | `HDF5-fake-api,UPPER-FAKE` |
| 14 | `164432564` | `0-untraced` | `.data` | `H5private.h` | `ke_alloc\x00\x00H5F_fake_alloc\x00\x00H5F_fake_alloc\x00\x00H5F_fake_alloc\x00\x00H5` | `HDF5-fake-api,UPPER-FAKE` |
| 15 | `164432580` | `0-untraced` | `.data` | `H5private.h` | `ke_alloc\x00\x00H5F_fake_alloc\x00\x00H5F_fake_alloc\x00\x00H5F_fake_alloc\x00\x00H5` | `HDF5-fake-api,UPPER-FAKE` |
| 16 | `164432596` | `0-untraced` | `.data` | `H5private.h` | `ke_alloc\x00\x00H5F_fake_alloc\x00\x00H5F_fake_alloc\x00\x00H5F_fake_alloc\x00\x00H5` | `HDF5-fake-api,UPPER-FAKE` |
| 17 | `164432612` | `0-untraced` | `.data` | `H5private.h` | `ke_alloc\x00\x00H5F_fake_alloc\x00\x00H5F_fake_alloc\x00\x00H5F_fake_alloc\x00\x00H5` | `HDF5-fake-api,UPPER-FAKE` |
| 18 | `164432628` | `0-untraced` | `.data` | `H5private.h` | `ke_alloc\x00\x00H5F_fake_alloc\x00\x00H5F_fake_alloc\x00\x00H5F_fake_alloc\x00\x00H5` | `HDF5-fake-api,UPPER-FAKE` |
| 19 | `164432644` | `0-untraced` | `.data` | `H5private.h` | `ke_alloc\x00\x00H5F_fake_alloc\x00\x00H5F_fake_alloc\x00\x00H5F_fake_alloc\x00\x00H5` | `HDF5-fake-api,UPPER-FAKE` |
| 20 | `164432660` | `0-untraced` | `.data` | `H5private.h` | `ke_alloc\x00\x00H5F_fake_alloc\x00\x00H5F_fake_alloc\x00\x00H5F_fake_alloc\x00\x00H5` | `HDF5-fake-api,UPPER-FAKE` |
| 21 | `164432676` | `0-untraced` | `.data` | `H5private.h` | `ke_alloc\x00\x00H5F_fake_alloc\x00\x00H5F_fake_alloc\x00\x00H5F_fake_alloc\x00\x00Fu` | `HDF5-fake-api,UPPER-FAKE` |
| 22 | `164432692` | `0-untraced` | `.data` | `H5private.h` | `ke_alloc\x00\x00H5F_fake_alloc\x00\x00H5F_fake_alloc\x00\x00Function naming co` | `HDF5-fake-api,UPPER-FAKE` |
| 23 | `164434084` | `2-registry-third-party` | `.data` | `C:\Users\admin\.cargo\registry\src\rsproxy.cn-e3de039b2554c837\hdf5-metno-src-0.10.4\ext\hdf5\src\H5Ffake.c` | `ace initialization failed\x00H5F_fake_alloc\x00\x00C:\Users\admin\.ca` | `HDF5-fake-api,UPPER-FAKE` |
| 24 | `164434197` | `2-registry-third-party` | `.data` | `C:\Users\admin\.cargo\registry\src\rsproxy.cn-e3de039b2554c837\hdf5-metno-src-0.10.4\ext\hdf5\src\H5Ffake.c` | `no-src-0.10.4\ext\hdf5\src\H5Ffake.c\x00\x00\x00\x00\x00can't allocate top ` | `HDF5-fake-api,UPPER-FAKE` |
| 25 | `164434252` | `2-registry-third-party` | `.data` | `C:\Users\admin\.cargo\registry\src\rsproxy.cn-e3de039b2554c837\hdf5-metno-src-0.10.4\ext\hdf5\src\H5Ffake.c` | ` top file structure\x00\x00\x00\x00\x00\x00\x00H5F_fake_alloc\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00C:\Users\a` | `HDF5-fake-api,UPPER-FAKE` |
| 26 | `164434373` | `2-registry-third-party` | `.data` | `C:\Users\admin\.cargo\registry\src\rsproxy.cn-e3de039b2554c837\hdf5-metno-src-0.10.4\ext\hdf5\src\H5Ffake.c` | `no-src-0.10.4\ext\hdf5\src\H5Ffake.c\x00\x00\x00\x00\x00can't allocate shar` | `HDF5-fake-api,UPPER-FAKE` |
| 27 | `164434428` | `2-registry-third-party` | `.data` | `C:\Users\admin\.cargo\registry\src\rsproxy.cn-e3de039b2554c837\hdf5-metno-src-0.10.4\ext\hdf5\src\H5Ffake.c` | ` shared file structure\x00\x00\x00\x00H5F_fake_alloc\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00C:\Users\a` | `HDF5-fake-api,UPPER-FAKE` |
| 28 | `164434549` | `2-registry-third-party` | `.data` | `C:\Users\admin\.cargo\registry\src\rsproxy.cn-e3de039b2554c837\hdf5-metno-src-0.10.4\ext\hdf5\src\H5Ffake.c` | `no-src-0.10.4\ext\hdf5\src\H5Ffake.c\x00\x00\x00\x00\x00H5F_fake_free\x00\x00\x00H5F` | `HDF5-fake-api,UPPER-FAKE` |
| 29 | `164434564` | `2-registry-third-party` | `.data` | `C:\Users\admin\.cargo\registry\src\rsproxy.cn-e3de039b2554c837\hdf5-metno-src-0.10.4\ext\hdf5\src\H5Ffake.c` | `xt\hdf5\src\H5Ffake.c\x00\x00\x00\x00\x00H5F_fake_free\x00\x00\x00H5F_fake_free\x00\x00\x00H5` | `HDF5-fake-api,UPPER-FAKE` |
| 30 | `164434580` | `2-registry-third-party` | `.data` | `C:\Users\admin\.cargo\registry\src\rsproxy.cn-e3de039b2554c837\hdf5-metno-src-0.10.4\ext\hdf5\src\H5Ffake.c` | `ake.c\x00\x00\x00\x00\x00H5F_fake_free\x00\x00\x00H5F_fake_free\x00\x00\x00H5F_fake_free\x00\x00\x00H5` | `HDF5-fake-api,UPPER-FAKE` |
| 31 | `164434596` | `2-registry-third-party` | `.data` | `C:\Users\admin\.cargo\registry\src\rsproxy.cn-e3de039b2554c837\hdf5-metno-src-0.10.4\ext\hdf5\src\H5Ffake.c` | `ke_free\x00\x00\x00H5F_fake_free\x00\x00\x00H5F_fake_free\x00\x00\x00H5F_fake_free\x00\x00\x00H5` | `HDF5-fake-api,UPPER-FAKE` |
| 32 | `164434612` | `2-registry-third-party` | `.data` | `C:\Users\admin\.cargo\registry\src\rsproxy.cn-e3de039b2554c837\hdf5-metno-src-0.10.4\ext\hdf5\src\H5Ffake.c` | `ke_free\x00\x00\x00H5F_fake_free\x00\x00\x00H5F_fake_free\x00\x00\x00H5F_fake_free\x00\x00\x00H5` | `HDF5-fake-api,UPPER-FAKE` |
| 33 | `164434628` | `0-untraced` | `.data` | `H5private.h` | `ke_free\x00\x00\x00H5F_fake_free\x00\x00\x00H5F_fake_free\x00\x00\x00H5F_fake_free\x00\x00\x00H5` | `HDF5-fake-api,UPPER-FAKE` |
| 34 | `164434644` | `0-untraced` | `.data` | `H5private.h` | `ke_free\x00\x00\x00H5F_fake_free\x00\x00\x00H5F_fake_free\x00\x00\x00H5F_fake_free\x00\x00\x00H5` | `HDF5-fake-api,UPPER-FAKE` |
| 35 | `164434660` | `0-untraced` | `.data` | `H5private.h` | `ke_free\x00\x00\x00H5F_fake_free\x00\x00\x00H5F_fake_free\x00\x00\x00H5F_fake_free\x00\x00\x00H5` | `HDF5-fake-api,UPPER-FAKE` |
| 36 | `164434676` | `0-untraced` | `.data` | `H5private.h` | `ke_free\x00\x00\x00H5F_fake_free\x00\x00\x00H5F_fake_free\x00\x00\x00H5F_fake_free\x00\x00\x00H5` | `HDF5-fake-api,UPPER-FAKE` |
| 37 | `164434692` | `0-untraced` | `.data` | `H5private.h` | `ke_free\x00\x00\x00H5F_fake_free\x00\x00\x00H5F_fake_free\x00\x00\x00H5F_fake_free\x00\x00\x00H5` | `HDF5-fake-api,UPPER-FAKE` |
| 38 | `164434708` | `0-untraced` | `.data` | `H5private.h` | `ke_free\x00\x00\x00H5F_fake_free\x00\x00\x00H5F_fake_free\x00\x00\x00H5F_fake_free\x00\x00\x00H5` | `HDF5-fake-api,UPPER-FAKE` |
| 39 | `164434724` | `0-untraced` | `.data` | `H5private.h` | `ke_free\x00\x00\x00H5F_fake_free\x00\x00\x00H5F_fake_free\x00\x00\x00H5F_fake_free\x00\x00\x00Fu` | `HDF5-fake-api,UPPER-FAKE` |
| 40 | `164434740` | `0-untraced` | `.data` | `H5private.h` | `ke_free\x00\x00\x00H5F_fake_free\x00\x00\x00H5F_fake_free\x00\x00\x00Function naming co` | `HDF5-fake-api,UPPER-FAKE` |

**归因**：`fake` 共 40 条 —— HDF5 自身 38 条（`H5Ffake.c` 10 / `H5T.c` 4 / `H5S.c` 4 / `H5private.h` 20；串如 `can't allocate fake file struct`，是 HDF5 的 fake-object 机制与源路径）、GPU/驱动后端枚举串 1 条（`...swiftshaderllvmpipeFake map`）、第三方断言消息 1 条（`assertion failed: fake_iter.next().is_none()`）。

**两条 0**：与 `no_fake_echo` 走查 / 测试名相关 **0 处**；`FAKE` / `fake_return` 这类**值级造假标记** **0 处**。

## 4 两句必须分开写（不得合并成一句）

### 4.1 事实段

类3 的 7 条全部是英文单词 `invariant`，位于本项目 runmat 的 panic / 错误消息字面量；`variant` 202 条中 34 条是 `invariant` 的子串；`fake` 40 条全部可归因于 HDF5 fake-object 机制、GPU 枚举串与一条第三方断言消息。

### 4.2 边界段（**不得与 4.1 合并，也不得读成 P2 通过**）

- **本文件不把"类3 = 7 条全是 `invariant`"读成 `P2` 通过**：它只说明"按 origin 归属后，本项目路径上的命中全是英文单词子串"，**不构成"无造假标记"的证明**。
- **不得把 242 条说成"全部溯源完毕"**：其中 32 条未溯源（最近 token 只是裸文件名，不含前缀），且 6 + 3 条为远距弱归属（2.4–10.8 KB）。
- **`.text` 命中 0 属正常**（字符串常量本就放在 `.rdata` / `.data`，任何硬编码标记串同样会落在 `.rdata`）⇒ **不据此推断无标记**。本文件不使用该条作为无罪证据。
- **约 40 条落在"错误路径会被打印"的诊断模板上**（如 `non-floating NumericStorage variant`）⇒ "**会输出给用户**"成立；但 "**是否真被打印**" 用串检**判不了** —— 这是本方法的天花板，也是 P2 原判据在二进制上无区分力的根源。

---

证据来源（同目录 `.tmp\kfixprintg\accept_printfg\`）：`l1_P2-strings.txt`（Select-String 原始 82 行）、`l1_P2-classification.txt`（242 位逐条，含段归属与 ±28 B 上下文）、`l1_P2-split.txt`（三类切分 + 类3 + fake 40）、`l1_P2-split-refine.txt`（未溯源 32 条的 ±30000 B 复核）、`l1_P2-lines.txt`（82 行逐行性质）。

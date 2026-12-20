# TL-OPTIMSET-IMPL-V2 构建回执 + 首轮验收结果

> 生成人：numeric-core-lead　时间：2026-12-08 21:1x
> 冻结口径：行数一律口径B（`[System.IO.File]::ReadAllLines`）；`(Get-Content).Count` 在 UTF-8 无 BOM 文件上可能丢行（`kernel-notes.md` 坑 38），即使 Δ=0 也不代表可安全使用。

## 1. 构建（PASS，但 EXIT 未取证）

| 项 | 实测 |
|---|---|
| `Finished` 原文 | ``    Finished `dev` profile [unoptimized + debuginfo] target(s) in 47m 59s`` |
| `error[` 计数 | **0** |
| `^error` 计数 | **0** |
| `generated N warning` 汇总行 | 3（全为 vendored 弃用告警：runmat-gc 1 / runmat-execution-artifact 2） |
| 窗口 | 20:17:01 起，Finished 落盘时 21:05:00 |
| 日志 | `.tmp\optimset\build_v2.err.log`（5,330 B）/ `build_v2.out.log`（0 B，cargo 进度走 stderr） |
| **EXIT 码** | **未取证**：cargo 退出后 `Start-Process -Wait` 驱动（PID 14168）未返回、`build_v2.done.txt` 从未写出，21:11 由 `Stop-Process` 收掉。**不写 exit=0** |

第一次尝试（20:11:58→20:14:03）FAIL：`EXIT=101`、`error[`=1（`E0422 LogicalArray` @ `math/optim/common.rs:365`，导入缺失）；修在 `common.rs:2` 后于 20:16:57 重启，即上表这次。

## 2. 产物三元组

- `target\debug\tensorlab.exe` | 180,750,848 B | 2026-12-08 21:04:35 | `C8D4F6229EA61DAD0E474D89977B4C2E01226215C7214A59D20FCFB323CE81FE`
- `target\debug\tl-mcp-server.exe` | 180,544,000 B | 2026-12-08 21:04:31 | `FADF71C44A15D5AEBC4566F3D6958E1892F243E698AB6074A0D7E90698EC957B`

## 3. 源文件三元组（改后）

| 文件 | bytes | mtime | 行数(口径B) | sha256 |
|---|---:|---|---:|---|
| `math\optim\optimset.rs` | 24,739 | 20:09:37 | 659 | `7BFADEE27C003E3CDC9C62A205B4FA480A05C1CDC62177B32C944DE261FC494B` |
| `math\optim\common.rs` | 31,086 | 20:16:49 | 885 | `3701185FBFA3469EC3A33F52517EED7AC8DE46D628A9E42577A39A0367022C05` |
| `math\optim\fminunc.rs` | 62,555 | 20:10:47 | 1708 | `A2AF3C0C94F1AB6F75894DD2B54A32E6CB45889158327A873B6090D9438F78EF` |

改前零改动基线（`optimset.rs`）：17,795 B / mtime 2006-07-24 09:21:28 / `917653C7F66D99DA85B3D99EA12717FD5EFD377BEDCF33C35026CB552E12FD3E`。
**新增/删除逐行拆分：未取证**（本机无 git 客户端、`third_party` 不在版本控制下，无法与改前基线做逐行 diff）；可给的是净变化口径B 459→659（+200）与逐处替换块清单。

## 4. 首轮验收（新 exe `C8D4F622…`）

| 验收 | 结果 |
|---|---|
| ① `numel(fieldnames(optimset))` | **55** |
| ② 字段名 + 顺序 | 逐字同序（T1 输出 1–55 与规格 §2 表一致） |
| ③ `optimget(optimset,'TolFun')` / `(…,42)` | `isempty`=1 / `42` |
| ④ M1/M2/M3/N1/N3/N4/E1/E5/E7 | 全部符合（55 字段、`Bogus` 丢弃、`GradObj` 保名、顺序不变） |
| ⑤ R1–R9 | 与改前**逐字节相同**（两侧 OUT 均 390 B，`R6` 报 `MATLAB:optimget:InvalidPropName`） |
| 反向 4 条 | `isempty(optimset)`=0 ✓；`isempty(optimget(…,'TolFun'))`=1 ✓；`42` ✓；`Bogus` 报 `MATLAB:optimget:InvalidPropName` ✓ |
| 求解器容 `[]`（§8.2） | `acc_solvers.m` 改前/改后 **OUT 240 B 完全相同**：fminunc `0 / -1.49012e-08 / 2.22045e-16`；fmincon `0 / 0 / 0`；lsqnonlin `3 / 4 / 1.81745e-20` |
| `optimoptions` 三条 | 改前/改后 **逐字节相同**（254 B）：O1 8 字段；O2 `TolX=1e-08 MaxIter=50`；O3 `SOG=1` |

原始输出：`.tmp\optimset\res_after\`（C 七格）、`.tmp\optimset\m_after\`（六份 .m 探针，含 SUMMARY）与对照批 `res_before\`、`m_beforeA\`。

## 5. 本轮发现的两件事

1. **我自己的缺陷（待修）**：B1 文案重复前缀 —— 实测 `optimset: unrecognized option name: unrecognized option name 'Bogus'. …`（`error.message` 与 detail 各拼一次）。已改为单前缀，需再构建一次。
2. **语义变化（MATLAB 已核，不是回退）**：`optimset('SpecifyObjectiveGradient',true)` 改前被接受（别名映射副作用）、改后报 `MATLAB:optimset:InvalidParamNameWithLink`。真 MATLAB R2026a 实测：
   - `optimset('SpecifyObjectiveGradient',true)` → `SOG_ERROR id=MATLAB:optimset:InvalidParamNameWithLink`（中文 locale 文案，只登记不落地）
   - `optimset('GradObj','on')` → `numel=55 hasGradObj=1 hasSOG=0`，值 `on`
   - 冲突式 `optimset('GradObj','on','SpecifyObjectiveGradient',false)` → 同 identifier 报错
   ⇒ 改后行为与 MATLAB 一致。求解器侧 SOG 通路改由 `struct('SpecifyObjectiveGradient',true)` 探针证明（新增 c1b/c2b 两格）。

## 6. 重建后（第 3 次构建）

> 本节由 numeric-core-lead 于 2026-12-08 22:55 左右**纯追加**：§1–§5（首轮记录，4,567 B / LF 58 / 21:15:35 / `6568C272…9003C22`）一个字节未改，追加后已做前缀比对复核（见 §6.7）。

### 6.1 触发原因

首轮产物 `C8D4F622…CE81FE` 的 B1 文案是**双前缀**（§5 第 1 条）。源文件于 **21:15:10** 改成单前缀后冻结：

| 文件 | bytes | 行数(口径B) | mtime | sha256 |
|---|---:|---:|---|---|
| `math\optim\optimset.rs` | 24,747 | 659 | 2026-12-08 21:15:10 | `2F5F8C0CDC18BB7D5FB59539E947E90B7DE0C53804BFB5CB3774B9098B4AF95D` |

首轮那份 24,739 B（20:09:37 / `7BFADEE2…FC494B`）**已不在盘上**，不可复现、不可逐行 diff。

### 6.2 构建回执（第 3 次）

| 项 | 实测 |
|---|---|
| 驱动 | `.tmp\optimset\build_v2c.cmd`，WMI 分离启动，21:57:08（cmd PID 5176 / cargo PID 5324） |
| 命令 | `cargo build -p tl-cli -p tl-mcp-server`（`-j` 未指定、无环境变量、无 clean） |
| `Finished` 原文 | ``    Finished `dev` profile [unoptimized + debuginfo] target(s) in 9m 05s`` |
| `error[` 计数 | **0** |
| `^error` 计数 | **0** |
| `Finished` 出现次数 | 1 |
| `generated N warning` 汇总行 | 3（runmat-gc 1 / runmat-execution-artifact 2 / accelerate 若干，全为 vendored 告警） |
| 日志 | `.tmp\optimset\build_v2c.err.log` 4,339 B / 85 行 / 22:06:14；`build_v2c.out.log` 0 B |
| **EXIT 码** | **未取证**：`build_v2c.cmd` 缺 EXIT 行（驱动模板缺陷，见 §6.5），`build_v2c.done.txt` 只有 `START=` / `CMD=` / `END=` 三行。**不追认 0，也不追认任何其它值。** |

替代证据（EXIT 缺失时不靠猜测补位）：

1. `Finished … in 9m 05s` + `error[`=0 + `^error`=0；
2. `target\debug\deps\librunmat_runtime-e185bad2ea192022.rlib` = 1,373,655,262 B / **21:30:03.791**（rmeta 21:24:34）——晚于源文件冻结 21:15:10；
3. exe 链接时刻 22:06:05 / 22:06:07，晚于该 rlib。

### 6.3 产物三元组（重建后 = V2 终版）

| 产物 | bytes | mtime | sha256 |
|---|---:|---|---|
| `target\debug\tensorlab.exe` | 180,750,848 | 2026-12-08 22:06:05 | `C6BAF9809B468271FF43868B8CEC6C66D0B9D068C38F516868F33F310CCDDAAD` |
| `target\debug\tl-mcp-server.exe` | 180,544,000 | 2026-12-08 22:06:07 | `EEB97CF958C5CA8C029B1DD644BE18F2DFC2FD3F43C6A84019609AD7F7D187BE` |

**必须自己说清的限定**：两个 exe 的 bytes 与首轮（§2）**完全相同**（180,750,848 / 180,544,000），只有 sha 变了。因此「sha 变了」只证「产物变了」，**不证**内含 `optimset.rs` 24,747 B；内含版本由 §6.2 的时间序 + 单前缀实跑（验收报告 §12.3 / §13）共同坐实。

### 6.4 首轮 vs 重建后：唯一差异就是 B1 前缀

`tl_opt_set.m` 输出逐行 diff：**只有第 74 行不同**。

- 首轮：`msg=optimset: unrecognized option name: unrecognized option name 'Bogus'. …`（双前缀）
- 重建后：`msg=optimset: unrecognized option name 'Bogus'. …`（单前缀）

其余 73 行零变化。逐项 25 条验收见 `docs\review\2026-12-08-optimset-v2-acceptance-report.md` §13。

### 6.5 cmd 驱动模板（坑 46）——唯一正确写法

```bat
>>"%DONE%" echo EXIT=%ERRORLEVEL%
```

- **反例（错）**：`echo EXIT=%ERRORLEVEL%>>"%DONE%"` —— `%ERRORLEVEL%` 紧邻 `>>` 时被 cmd 解析成"句柄 N 重定向"（`%ERRORLEVEL%` 展开成 `0` 即 `>>0`），整行不落盘，`done.txt` 里永远不会有 EXIT 行。
- 反例实测：`exittest.cmd` 三行试验，落盘产物仅 **13 B**，其中 `A1=` 那一行彻底消失（`A2=` / `A3=` 保留），证明缺陷在书写形式而非 `%ERRORLEVEL%` 本身。
- 自证（与第 3 次构建、与 v3 单元测试**都无关**，只证模板）：`exittest2.cmd` 内 `cmd /c exit 3` 后按正确写法落盘，得到 `EXIT=3`。
  - 产物 `.tmp\optimset\exittest2.txt`：**76 B** / mtime 2026-12-08 22:51:12.483 / sha256 `A3E052B9914E5258F1501DE1C593291CAE31BA80AEF69A98BC2ED0070FB9543B`
  - 内容三行：`START=2026/12/08 周二 22:51:12.41` / `EXIT=3` / `END=2026/12/08 周二 22:51:12.48`
  - 注：驱动整体退出码是 0（最后一条命令是 `echo`），`EXIT=3` 才是被捕获的那个值——模板证的是"捕获行能落盘且值正确"，不是"驱动退出码等于子命令退出码"。

### 6.6 读"另一个进程正在写的文件"的方法论

本轮两次踩到同一坑，记在这里：

- `Get-ChildItem` 的 `.Length` 与 `[System.IO.File]::ReadAllBytes` 对**被写入锁住的日志**会返回 0 B / 空内容，且**不报错**——"读到 0 字节"不等于"文件是 0 字节"。
- 正确做法：`Get-Item` 后**先 `$fi.Refresh()`** 再取 `.Length` / `.LastWriteTime`；要内容用 `Get-Content -Tail`，或 `New-Object System.IO.FileStream(path, Open, Read, FileShare::ReadWrite)` 读（`FileShare::ReadWrite` 才不会被写端拒绝）。
- 实测反例（22:51:46）：`ReadAllText` 直接抛 `文件正由另一进程使用`；同一时刻 `Refresh()` 给出的真实大小是 **177,948 B**，mtime 22:48:45.409。
- 由此得一条硬规则：**凡读另一个进程正在写的文件，先 `Refresh()`，再怀疑数字。**

### 6.7 追加后自检（前缀比对）

追加前后的口径B/字节/sha256 与 `prefix[0, 4567)` 的比对结果，登记在 `docs\review\2026-12-08-optimset-v2-acceptance-report.md` §13.6。

## 6.8 §6.5 的补充：坑 46 是**数据相关**的（纯追加，23:0x）

§6.5 说"缺陷写法永远不落盘 EXIT 行"——这句在 22:59 被现实修正了一半，必须补清：

- `unittest_v3.cmd` 第 9 行是缺陷写法 `echo EXIT=%ERRORLEVEL%>> "%DIR%unittest_v3.done.txt"`。v3 在 22:30 起跑后 `done.txt` 一直只有 78 B / 两行（`START=` `CMD=`），符合"丢行"。
- 但 22:59:13 终止 cargo 后，**驱动 cmd shell 自己**写出了 `EXIT=-1` 与 `END=`，文件变成 120 B。**不是**本人手工补写，也没有伪造。
- 规则：`%ERRORLEVEL%` 展开成**纯非负数字**时，紧邻 `>>` 的数字串被解析成句柄号 ⇒ 整行被重定向吃掉；展开成**带符号值**（`-1`）时 `>>` 按普通重定向处理 ⇒ 整行落盘。
- 结论不变、但理由更硬：缺陷恰好吞掉"退出码非负"这个最常见场景（成功 `0`、编译失败 `101`），所以模板**必须**用 `>>"%DONE%" echo EXIT=%ERRORLEVEL%`。
- `EXIT=-1` 的语义：`Stop-Process -Force` 的 TerminateProcess 退出码，是**终止痕迹**，不是 cargo 的编译失败码，任何人都不得引用为"cargo 返回 -1"。

详见 `docs\review\2026-12-08-optimset-v2-acceptance-report.md` §13.8 与 `.tmp\optimset\unittest_v3.TERMINATED.md`。

## 6.9 坑 46 的 2×2 实测矩阵（纯追加，23:0x）

§6.8 的"数据相关"结论已在 23:03 用四格最小驱动实测（`坏/好写法 × cmd /c exit 0 / exit 3`）：

| 格 | 产物 bytes | EXIT 行 |
|---|---:|---|
| 坏 × exit 0 | 36（只有 START/END） | **无** |
| 坏 × exit 3 | 36（只有 START/END） | **无** |
| 好 × exit 0 | 44 | **有**（`EXIT=0`） |
| 好 × exit 3 | 44 | **有**（`EXIT=3`） |

- 坏写法对**任何纯非负退出码**都丢行（`0` 与 `3` 一样），并会把路径文本当普通文本打到控制台；
- 好写法两种退出码都落盘且值正确；
- `-1`（`Stop-Process -Force` 的终止痕迹）能写出来，是因为它带符号、不被当成句柄号——**异常形态恰好被放过，所以"看到 EXIT 行"更危险**。

驱动与产物：`.tmp\optimset\m1_bad_exit0.*`、`m2_bad_exit3.*`、`m3_good_exit0.*`、`m4_good_exit3.*`（各 `.cmd` 181/181/182/182 B，结果 `.txt` 36/36/44/44 B）。详见验收报告 §13.9。

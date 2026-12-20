# `TL-WARNING-EVENT-JOIN` 取证：warning 事件与无尾换行 `fprintf` 的字节形态

> **本文件只做取证，不做定性。** 不改 L0/L3 代码、不改用例/runner/tol、不预设修复位置。
> 全文不出现"缺陷"字样；对 TL 与 MATLAB 的差异只写「与该 MATLAB 真值字节相同/不同」，性质由 `runtime-lead` 裁定。
> 任务：`TL-WARNING-EVENT-JOIN`（取证 half 由 toolbox-lead 执行，定性 half 归 runtime-lead）。
> 采集时间：2026-12-08 07:12–07:18 +08:00。

## 0. 三侧被测对象（三元组，全部由脚本现算，不用转述值）

| 侧 | 路径 | bytes | sha256 | mtime (+08:00) |
|---|---|---:|---|---|
| TL_PRE（本批改动**之前**） | `target/artifacts/tensorlab-build4-preserved-20261208-053516.exe` | 180,771,840 | `3EFAC5A29848FA63A35E6081B3DFFACE765333BD201AD084BB272C64825FC366` | 2026-12-08 05:35:16 |
| TL_POST（本批改动**之后**） | `target/artifacts/tensorlab-verbatim-016b163e-20261208-065504.exe` | 180,771,328 | `016B163ECC159932C4B66E5095B038C3C5513DCDAAF4E386D39564A7FED044FE` | 2026-12-08 06:47:39 |
| ML（真值） | `D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe` | — | — | 版本回执见 §0.1 |

补充事实：
- `target\debug\tensorlab.exe` 与上表 TL_POST **逐字节相同**（同 bytes、同 sha256、同 mtime）⇒ 本轮 TL_POST 不需要再区分副本与现役。
- `A9E30D4203BF496A8DA626E7C9A90F325AFE5EDD59C5D6B09F660E458D34D6EE`（180,701,184 B / 2026-12-07 18:23:54）为**作废 exe**，本轮**未使用**、本文件不引用任何绑它的结论。

### 0.1 MATLAB 版本回执（原文，不改写）

`-batch "disp(version); disp(version('-release')); disp(computer); disp(feature('DefaultCharacterSet'))"` 实测 stdout（48 B，CRLF×4）：

```
26.1.0.3203278 (R2026a)
2026a
PCWIN64
UTF-8
```

⇒ 版本串原文 `26.1.0.3203278 (R2026a)`，release `2026a`，平台 `PCWIN64`，默认字符集 **UTF-8**（这解释了 MATLAB 输出为 UTF-8 且**本地化中文**：`警告`、`位置`、`错误使用`）。

## 1. 采集方法（含一次被纠正的错误，留档）

### 1.1 为什么不能用 `>` 重定向

PowerShell 5.1 的 `>` / `2>` 是 `Out-File` 的别名，默认写 **UTF-16LE + BOM + 行尾改写**。用它采集会得到"看起来跑通了"的假字节：`len` 会翻倍、`hex` 每隔一字节多一个 `00`、`sha256` 全错，且**不报错**。本单起草时我第一版命令正是这么写的（已被 Leader 当场纠正），此处留档以免后人重犯。

### 1.2 实际采用的方式

`tools/analysis/capture_bytes.cjs`：`spawnSync(bin, argv, { encoding: null })` ⇒ stdout/stderr **直接是 Buffer**，`fs.writeFileSync` 原样落盘，**全程零文本解码**；`--` 之后的参数原样透传给被测程序（不在工具里硬编码 TL 的 CLI 形态或 MATLAB 参数）。

**硬闸自检（命中即 exit 2、拒绝写记录、必须重采，禁止"转换回来"）**：

| 检查 | 判据 | 本轮结果 |
|---|---|---|
| C1 | 前两字节不是 UTF-16 BOM（`FF FE` / `FE FF`） | 21 次采集全部通过 |
| C2 | 不出现任何 `0x00` 字节 | 21 次采集全部通过 |
| C3 | 不出现"偶数长度且每个奇数位都是 `0x00`" | 21 次采集全部通过 |

**逐条顺序**：先只跑 `P3`（`warning('warn_here');` 单独）三条侧，人工看 `first16Hex` 确认是 ASCII 真字节，再跑其余 6 条。`P3` 的 TL 侧首 16 字节为 `57 61 72 6E 69 6E 67 3A 20 77 61 72 6E 5F 68 65`（`Warning: warn_he`）——纯 ASCII，无 BOM、无 `00`。

### 1.3 通道纪律

每侧每个 probe 的 stdout / stderr **分别采集**（`out.bin` / `err.bin` 两个文件），**绝不 `2>&1`**。因为两侧可能把 `Warning:` 写进不同通道，通道归属必须先定、再比字节。

### 1.4 已知变量：`[VM <num> ms]` 计时 token

TL 的 **stderr** 每条都带一行 `[VM <num> ms]`（如 `[VM 24.0 ms]`），数值每次运行都不同 ⇒ 原始 `sha256` 对 TL stderr **不可跨运行比较**。本文件因此同时给出 `masked_sha256`（把 `[VM <num> ms]` 规约为 `[VM <N> ms]` 后再算），**屏蔽动作显式登记、不静默**。stdout 侧本轮未检出该 token，故 stdout 用原始 `sha256` 即可。

## 2. 通道归属表（主体结果）

`offset` 为**流内 0-based 字节偏移**；`Warning:`/`WARNING:` 分别检索（大小写敏感）。

| probe | 侧 | exit | stdout（内容 / bytes / masked 说明） | stderr（内容 / bytes） | `Warning:` 落位 |
|---|---|---:|---|---|---|
| **P3** `warning('warn_here');` | TL_PRE | 0 | `Warning: warn_here\n` / 19 | `Warning: warn_here\n[VM n ms]\n` / 32 | stdout@0 **且** stderr@0 |
| P3 | TL_POST | 0 | `Warning: warn_here\n` / 19 | `Warning: warn_here\n[VM n ms]\n` / 32 | stdout@0 **且** stderr@0 |
| P3 | ML | 0 | `[\x08警告: warn_here]\x08 \r\n[\x08> 位置：P3 (第 1 行)\r\n位置: run (第 100 行)]\x08 \r\n` / 83 | **空** / 0 | 无 ASCII `Warning:`（本地化为 `警告:`@stdout@2） |
| **P1** `fprintf('a=1'); warning(...)` | TL_PRE | 0 | `a=1\nWarning: warn_here\n` / 23 | `Warning: warn_here\n[VM n ms]\n` / 33 | stdout@4, stderr@0 |
| P1 | TL_POST | 0 | `a=1Warning: warn_here\n` / 22 | `Warning: warn_here\n[VM n ms]\n` / 33 | stdout@3, stderr@0 |
| P1 | ML | 0 | `a=1[\x08警告: warn_here]\x08 \r\n[> 位置：P1 …]\x08 \r\n` / 86 | **空** / 0 | 无 ASCII（`警告`@stdout@5） |
| **P2** `fprintf('a=1\n'); warning(...)` | TL_PRE | 0 | `a=1\nWarning: warn_here\n` / 23 | `Warning: warn_here\n[VM n ms]\n` / 32 | stdout@4, stderr@0 |
| P2 | TL_POST | 0 | `a=1\nWarning: warn_here\n` / 23 | `Warning: warn_here\n[VM n ms]\n` / 32 | stdout@4, stderr@0 |
| P2 | ML | 0 | `a=1\r\n[\x08警告: warn_here]\x08 \r\n[> 位置：P2 …]\x08 \r\n` / 88 | **空** / 0 | 无 ASCII（`警告`@stdout@7） |
| **P4** `fprintf('a=1'); fprintf('b=2');` | TL_PRE | 0 | `a=1\nb=2\n` / 8 | `[VM n ms]\n` / 13 | — |
| P4 | TL_POST | 0 | `a=1b=2` / 6 | `[VM n ms]\n` / 13 | — |
| P4 | ML | 0 | `a=1b=2` / 6 | **空** / 0 | — |
| **P5** `fprintf('a=1'); disp('x');` | TL_PRE | 0 | `a=1\nx\n` / 6 | `[VM n ms]\n` / 14 | — |
| P5 | TL_POST | 0 | `a=1x\n` / 5 | `[VM n ms]\n` / 14 | — |
| P5 | ML | 0 | `a=1x\r\n` / 6 | **空** / 0 | — |
| **P6** `fprintf('a=1'); error('boom');` | TL_PRE | 1 | `a=1\n` / 4 | `Error (line 1): boom\n[VM n ms]\nError (line 1): boom\n` / 56 | — |
| P6 | TL_POST | 1 | `a=1` / 3 | 同 TL_PRE（masked sha 相同）/ 56 | — |
| P6 | ML | 1 | `a=1` / 3 | `{\x08错误使用 P6 (第 1 行)\r\nboom\r\n\r\n出错 run (第 100 行)\r\n…^^^^^\r\n}\x08 \r\n` / 157 | — |
| **P7** `fprintf('a=1'); warning(...); fprintf('c=3');` | TL_PRE | 0 | `a=1\nWarning: warn_here\nc=3\n` / 27（`c=3`@23） | `Warning: warn_here\n[VM n ms]\n` / 32 | stdout@4, stderr@0 |
| P7 | TL_POST | 0 | `a=1Warning: warn_here\nc=3` / 25（`c=3`@22） | `Warning: warn_here\n[VM n ms]\n` / 32 | stdout@3, stderr@0 |
| P7 | ML | 0 | `a=1[\x08警告: warn_here]\x08 \r\n[> 位置：P7 …]\x08 \r\nc=3` / 89（`c=3`@86） | **空** / 0 | 无 ASCII（`警告`@stdout@5） |

完整 21 行（含全部 `sha256` / `masked_sha256` / LF / CRLF / endsLF）见 `docs/review/2026-12-08-warning-event-join/raw/summary.md`（11,431 B / 153 行(口径B) / `FF892660F975C8D9F6C82FBAB8D7588EA05642B76C1BAAAD9BD261A303BB75EE`），原始字节在同目录 `P*.{TL_PRE,TL_POST,ML}.{out,err}.bin` + 同名 `.json`。

## 3. 事实清单（只陈述字节，不下判语）

1. **P4（双 `fprintf`，无 warning）**：TL_POST stdout 与 ML stdout **逐字节相同**——两者 `sha256` 同为 `94C1DC2F3087F8BDAB990BDA40608B0E51606354ECEA4B052C409A5004DC8128`（6 B，`a=1b=2`，无尾换行）；TL_PRE 为 `a=1\nb=2\n`（8 B，多了 2 个 `0A`）。
2. **P6 stdout**：TL_POST 与 ML **逐字节相同**（`sha256` 同为 `C22FEA5D7428E5CF47EF6354C97C9223C95D6DCDC3E0D2300FF79056B1FF3D85`，3 B，`a=1`）；TL_PRE 为 `a=1\n`（4 B）。
3. **P1（无尾换行的 `fprintf` 后接 warning）**：`a=1` 与警告之间——TL_PRE **有** `0A`（`Warning:`@stdout@4）；TL_POST **无** `0A`（`Warning:`@stdout@3，紧贴 `a=1`）；**ML 亦无**（`a=1` 后 offset 4 直接是 `[`，`警告`@stdout@5）。
4. **P2（有尾换行的对照）**：三侧都在新行起警告（TL `a=1\n` + `Warning:…`；ML `a=1\r\n` + `[警告…`）。
5. **P7（警告后再 `fprintf`）**：三侧 `c=3` 都在警告块**之后**（TL_PRE@23、TL_POST@22、ML@86），即 stdout 里没有出现"事件异步挤出"导致的顺序倒置。
6. **P3（单独 warning）**：TL 两侧 stdout **`sha256` 完全相同**（`D8463E4E6D1981CC09B33F6C825B31316CBE97980E11E0D3E634220700209FBE`）⇒ 本批改动未触及该形态；TL 的 stderr 另有一份同样文本 + `[VM n ms]`；**ML 的 stderr 为空**，警告全在 stdout。
7. **P6 stderr 的错误文本在 TL 侧出现两次**（同一条流内）：`Error (line 1): boom` 分别在 offset **0** 与 **35**，中间夹 `[VM n ms]\n`；TL_PRE 与 TL_POST 的 stderr **masked sha 相同**（`75BB3B611995C86F58D0B2B7BAE00DF1CF896AC097472B6643FDED86DCF2AE7E`）⇒ 该双写形态在改动前后**一致**。ML stderr 为单块（157 B）+ 位置/caret。
8. **通道差异（单列，不与字节粘连混谈）**：TL 把 warning 文本同时写 stdout 与 stderr；ML 只写 stdout（stderr 0 B）。P3/P1/P2/P7 四组一致如此。
9. **行尾差异（单列）**：ML 全部为 `CRLF`（P1/P2/P3/P5/P6/P7 的 stdout/stderr 中 CRLF=LF）；TL 全部为 `LF`（CRLF=0）。
10. **本地化与装饰差异（单列）**：ML 警告块为 `[\x08警告: <msg>]\x08 \r\n[\x08> 位置：<脚本> (第 N 行)\r\n位置: run (第 100 行)]\x08 \r\n`（UTF-8、含 `0x08` 退格装饰、含来源位置块）；TL 为纯 `Warning: <msg>\n`，无位置块、无 `0x08`。
11. **大写 `WARNING:` 在 21 次 CLI 采集中零出现**：`stdout` 与 `stderr` 两侧、7 个 probe、两颗 exe 全部没有。app-ide 报告的改前字节里那条 `WARNING: warn_here` **在本口径下未复现**。

## 4. 不能由字节判定的部分（明确留白，禁止猜）

1. **大写 `WARNING:` 的来源**：本单 CLI 口径（`tensorlab run <file>` + `-batch`）下不存在该串。它若真实存在，只能来自**另一个出口路径**（如 MCP 适配层的包装/回显）。**来源归属不可由本单字节判定**；需要在该出口侧单独采集才有结论。
2. **"`Warning:` 与 `WARNING:` 是否同源"**：在只有本单数据的情况下，无对象可比。若将来拿到同时含两者的字节，判定方法已在方法学里定死：按**流名 + 流内绝对 offset + 行间间隔字节**表达，间隔为 `0` 才算紧邻，不得用"看着像"。
3. **`[VM n ms]` 的含义**（如是否为 VM 启动/执行耗时）不是本单能回答的问题，仅记录为"TL stderr 上的可变 token"。

**补记（2026-12-08 20:02 append，只补口径边界，不改上文任何判定）**：本轮采集仅覆盖 CLI 的 stdout/stderr 两流，未采集 MCP `tools/call` 返回文本；经 app-ide 另采证实大写 `WARNING:` 仅出现于 MCP 工具文本（`apps\tl-mcp-server\src\main.rs:185-187` 的 `format!("WARNING: {}\n", w.message)`，条件 `report.warnings` 非空；同一批 warnings 在 CLI 侧走 `main.rs:500-502` 的 `Warning: ` 小写并走 stderr），故本处「零出现」是**采集面所限**，不是该形态不存在。本节第 1 条的「来源归属不可由本单字节判定」**保持不变**：本文件的职责是取证，判定不在本文件面上。

## 5. 与 MATLAB 真值的关系（只做机械对照，不判性质）

- **无尾换行时不插换行**：ML 在 P1/P7 的 `a=1` 之后**没有** `0A`/`0D0A`，直接接警告块；TL_POST 亦然（P1@3、P7@3）；TL_PRE 在此处插了 `0A`。
- **纯 `fprintf` 场景**：P4、P6 的 stdout 上，TL_POST 与 ML **逐字节相同**（同 `sha256`）。
- **有尾换行场景**：P2 三侧均在新行起警告，TL 与 ML 的差异只剩 CRLF/LF、语言与警告块装饰。
- **通道**：ML 只在 stdout；TL 双写 stdout+stderr ⇒ 与"粘连"无关的独立差异项。

以上四条均为**字节事实**；「TL_POST 是否即正确行为/是否需要修、修在哪一层」由 `runtime-lead` 裁定，本文件不预设。

## 6. 复现方式（零猜测）

```bat
rem 1) 采集器自检过的原始字节（每 probe × 每侧一组 .bin/.json）
node tools\analysis\run_warning_probes.cjs                  rem 全量 7×3
node tools\analysis\run_warning_probes.cjs --only P3        rem 只跑单条（先跑它验字节真伪）

rem 2) MATLAB 版本回执
node tools\analysis\capture_bytes.cjs --id V0 --side ML --label matlab-version-receipt ^
  --bin "D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" --outdir "docs\review\2026-12-08-warning-event-join\raw" ^
  --timeout 300 -- -batch "disp(version); disp(version('-release')); disp(computer); disp(feature('DefaultCharacterSet'))"

rem 3) 三元组（逐个列文件，cmd 不展开通配符）
node tools\analysis\triplet.cjs docs\review\2026-12-08-warning-event-join\raw\summary.md
```

**注意**：本报告的每个数字都来自上述脚本输出；若手工复跑，`[VM n ms]` 与 `sha256`（TL stderr）必然与本文件不同——那不算证据冲突，跨运行比较请用 `masked_sha256`。

## 7. 证据清单（三元组）

| 项 | bytes | lines(口径B) | sha256 |
|---|---:|---:|---|
| `raw/summary.md`（21 行通道归属 + 逐 token 落位 + visible） | 11,431 | 153 | `FF892660F975C8D9F6C82FBAB8D7588EA05642B76C1BAAAD9BD261A303BB75EE` |
| `raw/V0.ML.out.bin`（MATLAB 版本回执原文） | 48 | 4 | `B20779C158D5037418E7FED687F3053187C8951F977DB7B96A06550E70BE6ED9` |
| `tools/analysis/capture_bytes.cjs`（采集器，含 C1/C2/C3 硬闸） | 6,710 | 190 | `76560DF3491BDEBDEEE373F8D2D184A2B471188CEF9DF872859EA176BF962EBE` |
| `tools/analysis/run_warning_probes.cjs`（驱动器 + 汇总） | 7,439 | 191 | `58C117E9197D306394ACCDBCD8955A163ABC6708092684585177E12D98B51125` |
| `tools/analysis/triplet.cjs`（三元组申报器） | 1,828 | 60 | `BB2F35EE9DE302E66472EDD6D1403D82A3B9286D15838499547AC6B72DAB11CF` |
| `raw/` 目录合计 | 67 个文件 / 47,980 B | — | 各文件 sha 见同名 `.json` 内的 `stdout.sha256` / `stderr.sha256` |

`capture_bytes.cjs` 说明：本单开始时首版为 6,098 B（`7D00D77290E75FF93E27800975B4A1D4D04D7E226C72911621D52677BCAA48D3`），随后因 MATLAB 侧输出为 UTF-8 中文、`latin1` 视图不可读，增加了 `visibleUtf8` / `utf8Valid` 两个字段（**只加视图，不动采集与自检逻辑**），故当前为 6,710 B。该文件是本单**新建**的工具，不是既有文件；未改动任何既有文件。

## 8. 裁决登记（取证完成后追加）

> **性质标注**：本节是**取证完成后**追加的裁决登记，不是取证内容。§1–§4 的取证原文与全部字节**未改一字**；本节只记录 Leader 依据既有字节作出的裁决。

### 8.1 裁决依据（引本文件既有字节，不用形容词）

| 依据 | 字节事实（本文件出处） |
|---|---|
| P1 无尾换行 | ML：`a=1`（offset 0–2）后 **offset 3 即 `[`**，无 `0A`，`警告`@stdout@5（§2 表 P1/ML 行）<br>TL_POST：`a=1` 后 `Warning:`@stdout@**3**，无 `0A`（§2 表 P1/TL_POST 行）<br>TL_PRE：`Warning:`@stdout@**4**，即 `a=1` 与警告之间**多一个 `0A`**（§2 表 P1/TL_PRE 行） |
| P7 顺序对照 | 三侧 `c=3` 均在警告块之后：TL_PRE@23、TL_POST@22、ML@86（§2 表 P7 行）；**无"事件异步挤出"导致顺序倒置** |
| P2 有尾换行对照 | 两侧尾换行时，TL 与 ML 均在**新行**起警告（§3 事实 4） |

### 8.2 裁决结论

- **MATLAB 在同一位置同样拼接**（`a=1` 后不换行、警告直接接）⇒ **TL_POST 的形态与 MATLAB 一致，本单无需修改，关闭**。
- `a=1` 与警告之间插入 `0A` 的是 **TL_PRE**，该 `0A` 本身即本批要修的缺陷现象，故 TL_PRE 的形态不作对齐基准。

### 8.3 受此裁决影响的相关单

- `TL-L8-CLI-PRINT-VERBATIM`：结论**维持有效**。
- `TL-L8-MCP-REPORT-NEWLINE`：结论**维持有效**。
- 两者**无需回看修改**。

## 9. 下一批登记项（草案，交 platform 统一登记进 `docs/gaps.md`）

> 本文件只出草案文本，**不改 `docs/gaps.md` 正文**。四项均**不在本批修**。

| # | 现象 | 证据位置 | 是否本批引入 | 建议归属 |
|---:|---|---|---|---|
| ① | **warning 通道双写**：TL 把 warning 文本同时写 stdout 与 stderr（stderr 侧另带 `[VM n ms]` 行）；**ML 的 stderr 全空（0 B）**，警告只在 stdout。7 个 probe 一致 | §2 表 P3/P1/P2/P7 各侧 stderr 列；§3 事实 8 | 非本批引入（TL_PRE 同形态） | L3/L5 出口侧 |
| ② | **P6 error 文本在 TL stderr 同一流内出现两次**：`Error (line 1): boom` 位于流内 offset **0** 与 **35**，中间夹 `[VM n ms]\n`；TL_PRE 与 TL_POST 的 stderr **masked sha 相同**（`75BB3B611995C86F58D0B2B7BAE00DF1CF896AC097472B6643FDED86DCF2AE7E`） | §2 表 P6 行；§3 事实 7 | **既有行为、非本批引入** | L3/L5 出口侧 |
| ③ | **大写 `WARNING:` 在本单 21 次采集中零出现**（7 probe × 3 侧 = TL_PRE / TL_POST 两颗 exe + ML，共 21 次；`stdout` 与 `stderr` 两条流均无）。**来源不可判定** | §3 事实 11；§4 第 1 条 | 不可判定（无基准可比） | 出口侧另行单独采集 |
| ④ | **行尾与装饰差异**：ML 全 `CRLF` + 警告块含 `0x08` 退格装饰 + 来源位置块（`> 位置：… / 位置: run (第 100 行)`）+ 本地化中文（`警告`/`位置`/`错误使用`）；TL 全 `LF`、无装饰、无位置块、英文 | §3 事实 9、10；§2 全表 | 非本批引入（TL_PRE 同形态） | runtime / 本地化，下一批另行立项 |

**关于 ③ 的措辞纪律**：只能写「来源不可判定」或「未复现」，**不得**写成"不存在"或"既有重复输出"——本单的字节不足以支持这两种断言（详见 §4 第 1、2 条）。

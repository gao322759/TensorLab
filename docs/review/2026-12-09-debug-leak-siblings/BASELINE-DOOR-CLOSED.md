# 门关态回归基线（DOOR-CLOSED BASELINE）

- 被测物：`F:\软件开发\TensorLab\target\debug\tensorlab.exe`
- bytes 180,847,104 / sha256 `BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE` / mtime 2026-12-09 08:44:36
- 采集时刻：2026-12-09 22:38:09（单次采集，一次跑全，未分批）
- 采集脚本：`capture_tl_run.ps1`（`-ExecutionPolicy Bypass -File`）
- 探针：`chk_door_closed_baseline.m`
- 性质：**只读实测**。未构建、未改码、未动源码、未动判据。

## 0 用途（唯一）

将来构建窗口一开、门控落地后，**门关态必须逐字不变**——本文件是「只加门控、没有动既有行为」的唯一比对基准。
比对口径：逐格比 `identifier` 全串 + `message` 全串；mismatch 任一字即该格判「门关态被改动」。

## 1 集合定义（避免同型病：分母必须带定义与清单）

Leader 原话为「A1–A9 九格 + 那 6 个双前缀格」。实测澄清：**A1–A9 内部的双前缀就是 7 格**（A1/A3/A4/A5/A6/A7/A8），加上 P1-B 两格（B1/B2）共 9 格；「6」与实测不符（Leader 第 5 处计数偏差）。

⇒ 本基线取**并集全集 11 格**，不重复计数、不拆批：
- P1-A 九格：A1–A9
- P1-B 可达两格：B1 qqplot、B2 mvnrnd

## 2 逐格原文（三种形态分列，不合并）

### 2.1 双前缀族（9 格）

| 格 | 调用 | identifier 全串 | message 全串 |
|---|---|---|---|
| A1 | `corr('abc','def')` | `RunMat:corr:InvalidArgument` | `corr: corr: unsupported input type char; expected numeric or logical values` |
| A3 | `tsne('abc')` | `RunMat:tsne:InvalidArgument` | `tsne: tsne: unsupported input type char; expected numeric or logical values` |
| A4 | `boxplot('abc')` | `RunMat:boxplot:InvalidArgument` | `boxplot: boxplot: unsupported input type char; expected numeric or logical values` |
| A5 | `filter2(1,'abc')` | `RunMat:filter2:InvalidInput` | `filter2: invalid input: filter2: unsupported input type char; expected numeric or logical values` |
| A6 | `filter2('abc',1)` | `RunMat:filter2:InvalidInput` | `filter2: invalid input: filter2: unsupported input type char; expected numeric or logical values` |
| A7 | `histogram2('abc','def')` | `RunMat:histogram2:InvalidArgument` | `histogram2: cannot retain X data: histogram2: unsupported input type char; expected numeric or logical values` |
| A8 | `histogram2(1,'def')` | `RunMat:histogram2:InvalidArgument` | `histogram2: cannot retain Y data: histogram2: unsupported input type char; expected numeric or logical values` |
| B1 | `qqplot('abc')` | `RunMat:qqplot:InvalidArgument` | `qqplot: qqplot: unsupported input type char; expected numeric or logical values` |
| B2 | `mvnrnd('abc','abc')` | `RunMat:mvnrnd:InvalidArgument` | `mvnrnd: mvnrnd: unsupported input type char; expected numeric or logical values` |

子形态（必须分开记，不可并成一句）：A5/A6 在双前缀之间多一层 `invalid input:`；A7/A8 多一层 `cannot retain X data:` / `cannot retain Y data:`；A1/A3/A4/B1/B2 为纯双前缀。三类叠加深度不同，将来比对必须逐字。

### 2.2 反向形态：无外层前缀（1 格）

| 格 | 调用 | identifier 全串 | message 全串 |
|---|---|---|---|
| A2 | `histcounts('abc')` | `histcounts` | `unsupported input type char; expected numeric or logical values` |

A2 的 identifier 是**裸名**（无 `RunMat:` 命名空间）、message **无函数名前缀**。与 2.1 方向相反，不可合并叙述；亦不可作为任何验收依据（裸名无命名空间、不具区分力）。

### 2.3 单前缀形态（1 格）

| 格 | 调用 | identifier 全串 | message 全串 |
|---|---|---|---|
| A9 | `sub2ind([2 2],1,'a')` | `RunMat:sub2ind:InvalidInput` | `sub2ind: unsupported input type char; expected numeric or logical values` |

A9 单前缀、真报错。曾被我与 Leader 分别误述为「吐子串不报错」，本行以实测原文为准。

## 3 形态计数（分母带定义）

- 分母 11 = 本基线全集（P1-A 九格 + P1-B 可达两格）
- 双前缀 9/11：A1、A3、A4、A5、A6、A7、A8、B1、B2
- 无前缀 1/11：A2（histcounts）
- 单前缀 1/11：A9（sub2ind）
- 9 + 1 + 1 = 11，闭合。

## 4 「exit code」口径说明

单进程采集，进程 **exit=0**（一次跑全，非分批）。
每格无独立 exit code 可测：探针内 `try/catch` 捕获后打印 `ID=…|MSG=…`。
⇒ 每格的「是否抛错」观测量为 **caught（抛出并被捕获）**：**11/11 格全部抛出**，无 `NO_ERROR` 行。
将来比对时「格由抛出变不抛」或「由不抛变抛出」即判门关态被改动。

## 5 采集件三元组

| 文件 | bytes | LF | CR | A(UTF8) | B | sha256 |
|---|---|---|---|---|---|---|
| `chk_door_closed_baseline.m` | 815 | 23 | 0 | 23 | 23 | `A5BADFF8064593C0554C219E8D1E338D64DF1CC2092F9AE7A1410C070E9944B9` |
| `TL_door_closed_baseline_chk_door_closed_baseline.stdout.bin` | 1483 | — | — | — | — | `E787A5554013DE5AB16360612B076DD5E603F5647748B1F2B3386230135A8FA8` |
| `TL_door_closed_baseline_chk_door_closed_baseline.stderr.bin` | 13 | — | — | — | — | `B7D50FD7E38871AF4DE799FBDAB1894FCCA90B778662604A5E69A3BC315A09E2` |
| `tl_door_closed_baseline.tsv` | 3641 | 9 | 9 | 9 | 9 | `44BBBEFDF60F0E749BA223E1BDB5246938F5E8C9FB4787BD336738822BC47E19` |

口径注：A 列一律 `(Get-Content -LiteralPath <p> -Encoding UTF8).Count`；B 列为裸 `Get-Content`（GBK 口径），仅作对照。`.tsv` 出现 LF=9/CR=9 是采集脚本行尾混入所致，属实测原样记录，不作清洁化处理。
`BASELINE-DOOR-CLOSED.md` 自身的三元组不写进本文件（自指 sha 无解），记在 Leader 回报这一外部载体上。

stderr 13 B 内容 `[VM 82.0 ms]\n`，剥去 `^\s*\[VM\s+[0-9]+(?:\.[0-9]+)?\s*ms\]\s*` 前缀后为**空**（无真实 stderr）。

## 6 复采命令

```
$ps = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
& $ps -NoProfile -ExecutionPolicy Bypass -File `
  "F:\软件开发\TensorLab\docs\review\2026-12-09-debug-leak-siblings\capture_tl_run.ps1" `
  -Exe "F:\软件开发\TensorLab\target\debug\tensorlab.exe" `
  -ExpectSha256 "BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE" `
  -Tag door_closed_baseline -Cases "chk_door_closed_baseline" `
  -TsvName "tl_door_closed_baseline.tsv" -TimeoutMs 240000
```

脚本先校验 exe sha256，不符即 throw —— 复采在错误 exe 上不可能「静默成功」。

## 7 声明

- 本基线**只记门关态**，不构成任何「与 MATLAB 对齐」的证据；char 走数值路径的期望值不在本文件内。
- 本文件不改任何判据、不改用例、不改期望、不改阈值。
- 采集完成后本文件与其采集件转只读，后续如需修订另立 `-R2` 文件，不就地改数。

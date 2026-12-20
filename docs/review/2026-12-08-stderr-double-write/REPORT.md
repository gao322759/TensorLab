# 取证报告 — `TL-L5-ERR-STDERR-DOUBLE-WRITE`（错误路径 stderr 双写：MATLAB 真值 + 双写恒定性）

- 报告生成：2026-12-08（r1 范围：**只做 Q3 真 MATLAB 真值 + Q1 双写恒定性**；层归属与比对影响已移出，见 §0）
- 受测物：TL 冻结 exe（见 §2.0）+ `D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe`
- 证据目录：`docs\review\2026-12-08-stderr-double-write\{probes,raw}\`

---

## 0. 本报告不做什么（范围声明，防止被越读）

| 问题 | 归属 | 本报告的态度 |
|---|---|---|
| 哪一层打了两次（`apps\tl-cli` 的哪个打印点） | `TL-L5-ERR-DOUBLE-WRITE-LAYER`（非当事人） | **不写、不推断、不引用他人结论当判定** |
| 会不会让 `toolbox_compare` / adversarial 逐字节比对假失败 | 同上 | **不答**（本报告只给"打几次"的字节事实） |
| 修不修、怎么修 | 各层 owner | **不给方案** |

本报告只回答两件事：**① 真 MATLAB 的错误消息在 stderr 里出现几次；② TL 侧"同一错误文本出现两次"是否恒定**（按 Leader 22:07 追加要求，测点从"脚本路径"扩到"脚本 / 超时 / REPL"三条路径；MATLAB 侧**只做普通错误**，不硬凑超时/REPL 对照物）。

---

## 1. 交付物

| # | 文件 | 作用 |
|---|---|---|
| 1 | `docs\review\2026-12-08-stderr-double-write\REPORT.md` | 本报告 |
| 2 | `…\probes\q3_e1_syntax.m` / `q3_e2_index.m` / `q3_e3_nargin.m` | Q3 三类普通错误（语法错 / 索引越界 / 缺参） |
| 3 | `…\probes\q1_e4_stdout_then_error.m` | stdout 先有输出再报错（`fprintf('a=1'); error('boom_q1');`） |
| 4 | `…\probes\q1_e5_undef_fn.m` | 未定义函数 |
| 5 | `…\probes\q1_e6_timeout_loop.m` + `--timeout-ms 200` | 超时路径格 |
| 6 | `…\probes\repl_input.txt` | REPL 路径格 stdin（`1+1` / `error('boom_repl')` / `exit`） |
| 7 | `…\raw\<id>.<side>.out.bin / .err.bin / .json` | **14 格**原始字节三件套（每格独立 id，无同名覆盖） |
| 8 | `…\raw\stderr-dw-analysis-14records.tsv` | 14 格机器汇总（含 masked sha） |
| 9 | `…\raw\stderr-dw-msgcore-16rows-14records.tsv` | 按**消息核心串**计数的 14 格表（16 行 = 有的格登记了两条待数串） |
| 10 | `tools\analysis\capture_bytes.cjs`（复用）/ `capture_stdin_bytes.cjs`（新增）/ `stderr_dw_analyze.cjs` / `stderr_dw_msgcore.cjs` | 采集与分析 |

两张阶段一表（10 格，含 ML 3 格 + TL 6 格+…）保留为 `stderr-dw-analysis.tsv`（2,657 B / LF 11 / `D2CE16684BEB60870FEA499411A96BFFFEA3DB5E5F69DCFCE0C8412438F4B162`）与 `stderr-dw-msgcore.tsv`（535 B / LF 11 / `71887E32670C3B438FD42DDFFDD36A6DB4E15EFE2661A44F1BC5F83C07C4BE81`）——它们是在加两格测点**之前**的快照，**不被后续表替代、也不替代后续表**。

---

## 2. 证据

### 2.0 被测物、采集方法与 exe 归属

| 角色 | 路径 | bytes | sha256 |
|---|---|---:|---|
| TL 主用 | `target\artifacts\tensorlab-index-overrun-2a1078ce-20261208-195823.exe` | 180,771,328 | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| TL 对照（仅 E4 一格） | `target\artifacts\tensorlab-verbatim-016b163e-20261208-065504.exe` | 180,771,328 | `016B163ECC159932C4B66E5095B038C3C5513DCDAAF4E386D39564A7FED044FE` |
| MATLAB | `D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe` | 136,920 | `7D9B6DCC3295142C762FB92CDDBFB56E2752393503FECFF3465828B0BC93C381` |

**exe 归属声明（Leader 22:09 要求）**：**本批全部证据基于 `2A1078CE`（2026-12-08 19:58 构建），不含 V2 终版 `C6BAF980…`（22:06:05）**。后续若要拿 V2 终版验收，必须重登记三元组，**不得与本报告数字混用**。

采集方法（与 `TL-PREMISE-AUDIT` 同一套，逐格自检通过）：
- Node `spawnSync(..., { encoding: null })` ⇒ stdout/stderr 直接是 Buffer，`fs.writeFileSync` 原样落盘，**全程不经文本解码**（规避 PowerShell 5.1 `>` 写 UTF-16LE 的假字节）。
- 自检 C1 无 UTF-16 BOM / C2 无 `0x00` / C3 无"奇数位全 0x00"；命中即 exit 2 **拒写**。
- 一格一进程；TL cwd = `…\2026-12-08-stderr-double-write\probes`。
- REPL 格用新增的 `capture_stdin_bytes.cjs`（把 stdin 字节原样喂给子进程，仍 `encoding:null`，仍带 C1–C3 与 REFUSE OVERWRITE）。

### 2.1 Q3 真 MATLAB 真值（**5 格：任务书要求的 3 类 + 2 类补充**）

MATLAB 侧全部 `-batch "run('<file>.m')"`，stdout 除 E4 外均为 **0 B**。

| 格 | 脚本 | exit | stdout B | stderr B | stderr sha256 | **消息核心串在 stderr 出现次数** |
|---|---|---:|---:|---:|---|---:|
| `Q3_E1_SYNTAX` | `x = [1 2;` | 1 | 0 | 273 | `036DB75CADA5EF51F791D8C980699E6F1EA8B75D97EAB54F5BDBF0B095CA778F` | **1**（`语句不完整或为空`） |
| `Q3_E2_INDEX` | `x = 5; y = x(2);` | 1 | 0 | 236 | `0F1C4F76DB463502A8ADD41DAABC86C366AE84D45A1879D374ECF86079F6682B` | **1**（`索引超过数组元素的数量`） |
| `Q3_E3_NARGIN` | `q = numel();` | 1 | 0 | 234 | `ED3214BCCAF619E19ED0422A791C02A683888800110B4E8CA19C145A38435DA9` | **1**（`输入参数的数目不足`） |
| `Q3_E4_ML_STDOUT_FIRST`（补） | `fprintf('a=1'); error('boom_q1');` | 1 | 3 | 181 | `62B8A59D5C5F28BB539A6C4897D1B28A2F18BF8C3ADB5D0EB4C9E3FF98295E85` | **1**（`boom_q1`） |
| `Q3_E5_ML_UNDEF`（补） | `z = nosuchfn_q1(1);` | 1 | 0 | 247 | `21A5A308DD18B72D95891E1D1782F3D1ED087193884D6A8173CB06D4580339BC` | **1**（`无法识别`） |

**ML stderr 的形态（逐字原文，`\b` = 0x08）**：

```
E1: {\b错误: 文件: …\q3_e1_syntax.m 行: 2 列: 1\r\n语句不完整或为空。\r\n\r\n出错 run (第 100 行)\r\nevalin('caller', strcat(scriptStem, ';'));\r\n^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^\r\n}\b \r\n
E2: {\b索引超过数组元素的数量。索引不能超过 1。\r\n\r\n出错 q3_e2_index (第 2 行)\r\ny = x(2);\r\n    ^^^^\r\n出错 run (第 100 行)\r\n…^^^^…\r\n}\b \r\n
E3: {\b错误使用 numel\r\n输入参数的数目不足。\r\n\r\n出错 q3_e3_nargin (第 1 行)\r\nq = numel();\r\n    ^^^^^^^\r\n出错 run (第 100 行)\r\n…^^^^…\r\n}\b \r\n
E4: {\b错误使用 q1_e4_stdout_then_error (第 2 行)\r\nboom_q1\r\n\r\n出错 run (第 100 行)\r\n…^^^^…\r\n}\b \r\n
E5: {\b函数或变量 'nosuchfn_q1' 无法识别。\r\n\r\n出错 q1_e5_undef_fn (第 1 行)\r\nz = nosuchfn_q1(1);\r\n^^^^^^^^^^^^^^^^^^^\r\n出错 run (第 100 行)\r\n…^^^^…\r\n}\b \r\n
```

**MATLAB 特征（只登记）**：`\x08` 装饰 2 个/格（`{\b` 与 `}\b`）；行尾全 CRLF；**无 `[VM n ms]` 行**；消息只出现 1 次，随之而来的是**栈帧**（`出错 <脚本> (第 N 行)` + 源码行 + caret，再 `出错 run (第 100 行)`）。

### 2.2 Q1 双写恒定性 — TL **脚本路径**（5 类错误 / 7 次运行 / 2 颗 exe）

| 格 | 错误类型 | exe | exit | stdout B | stderr B | stderr sha256 | 消息出现次数 |
|---|---|---|---:|---:|---:|---|---:|
| `TL_E1_SYNTAX` | 语法错 | 2A1078CE | 1 | 0 | 134 | `A9D8240B3E4A8D595169209E13A836E204938F7BAEBA121D20A5197679B9C886` | **2** |
| `TL_E2_INDEX` | 索引越界 | 2A1078CE | 1 | 0 | 184 | `9C7F365567F526DE73B9EA15EFB09C02388AEE60FAE0439367F26263744A9B89` | **2** |
| `TL_E3_NARGIN` | 缺参 | 2A1078CE | 1 | 0 | 110 | `41D3A18AE8E6D2C0786919E30518D35A7C5D5DC771C7AC944D5D5305D4DBA72E` | **2** |
| `TL_E4_R1` | stdout 非空后报错 | 2A1078CE | 1 | 3 | 63 | `60A3CD10DE122DD27B2EE3456282898AC764303BA498B47D9FB2A9B2CEB0989E` | **2** |
| `TL_E4_R2`（重复跑） | 同上 | 2A1078CE | 1 | 3 | 61 | `EA7F40798B3EE571E3B9983DAFCB6BF407ECC9E56E5A28913B049A5639F6163E` | **2** |
| `TL_E4_EXE2` | 同上 | 016B163E | 1 | 3 | 62 | `A12FAB281F2E2AFC4F5277BD8A8572DB13F6FED6EA34BB40299C65040803D5CA` | **2** |
| `TL_E5_UNDEF` | 未定义函数 | 2A1078CE | 1 | 0 | 111 | `E30C0BDD09A9F483ECFF96B2499790BB73DB7C547A3FDDEEC3E17FA30AD6CE3E` | **2** |

逐字原文（`\n` 为 LF，TL 侧无 CRLF）：

```
E1: Error: Syntax error at position 10: unexpected end of input\n[VM 394.6 ms]\nError: Syntax error at position 10: unexpected end of input\n
E2: Error (line 2): Index exceeds the number of array elements. Index must not exceed 1.\n[VM 993.0 ms]\nError (line 2): Index exceeds the number of array elements. Index must not exceed 1.\n
E3: Error (line 1): expected at least 1 args, got 0\n[VM 219.0 ms]\nError (line 1): expected at least 1 args, got 0\n
E4: Error (line 2): boom_q1\n[VM 1354.0 ms]\nError (line 2): boom_q1\n     （stdout 侧 = a=1，3 B，无尾换行）
E5: Error (line 1): Undefined function: nosuchfn_q1\n[VM 2214.0 ms]\nError (line 1): Undefined function: nosuchfn_q1\n
```

⇒ 脚本路径上，**同一错误文本恒 2 次、两次之间恒夹 1 个 `[VM n ms]`、`[VM n ms]` 恒只出现 1 次**；`stdout` 是否已非空**不影响**该形态（E4 证）。

### 2.3 Q1 恒定性 — TL **超时路径**（`--timeout-ms 200`，`Q1_E6_TIMEOUT`）

| exit | stdout B | stderr B | stderr sha256 | `[VM n ms]` 次数 |
|---:|---:|---:|---|---:|
| **124** | 0 | **98** | `C315DD7FE5106B9E46DA86DD76FC8A3B9FA54C2B9DD16467CA053E679A1EADAD` | 1 |

全文（98 B，逐字）：

```
Error (line 3): Execution cancelled by user\n[VM 199.0 ms]\nError: execution timed out after 200 ms\n
```

**这一格的决定性事实**：stderr 里确实有**两行 `Error`**，但**不是同一文本**——
- 第 1 行 `Error (line 3): Execution cancelled by user` 出现 **1 次**；
- 第 2 行 `Error: execution timed out after 200 ms` 出现 **1 次**（且它在 `[VM n ms]` **之后**）。

⇒ **超时路径不双写**。**若有人只用"Error 出现 2 次"来判双写，会在这一格误判成"也双写"**（与 §2.7 的 ML 坑同型）。

### 2.4 Q1 恒定性 — TL **REPL 路径**（stdin 非 TTY，`Q1_E7_REPL`）

| exit | stdout B | stdout sha256 | stderr B | stderr sha256 | `[VM n ms]` 次数 |
|---:|---:|---|---:|---|---:|
| 1 | 90 | `1795AF1E5E93B698ACEF64A7CBB10E809FDCC87D39A855D3A9A0E146C7F16618` | 148 | `3D72D5B3FB82931CD857EB38121C8300165038CF76490409B7E4822161E7DA5D` | **2** |

stdout 全文（90 B）：`TensorLab 0.7.0 (kernel: RunMat 0.6.2) — type 'help' for host commands\n>> ans = 2\n>> >> `
stderr 全文（148 B，逐字）：

```
[VM 24.0 ms]\nError (line 1): boom_repl\n[VM 124.0 ms]\nError: 1 REPL line(s) failed in a non-interactive session (stdin is not a terminal); exiting 1\n
```

**这一格的决定性事实**：脚本里那条错误 `boom_repl` 只出现 **1 次**；后面那条 `Error: 1 REPL line(s) failed…` 是**另一条会话级消息**（不是同一条重复）。`[VM n ms]` 出现 **2 次**，且**第一个 `[VM]` 在错误行之前**——与脚本路径的"错误行在前、`[VM]` 夹中间"次序相反。

⇒ **REPL 路径不双写**。

#### 2.4.1 补记（2026-12-08 22:1x append，只补两格新测点，**不改上文任何判定**）

补记原因：`app-ide-lead` 2026-12-08 22:14 提出一个关于**本报告 §2.4 那格**的解释——"两个 `[VM]` 应对应两行输入（`boom` + `exit`/空行），不是双打"。该解释**未被字节支持**，为把边界钉死，追加两格隔离实验（**本节之外全文一字未改**）。

| 格 | stdin（`\n` 结尾） | stdin B | exit | stdout B | stdout sha256 | stderr B | stderr sha256 | `[VM n ms]` 次数 |
|---|---|---:|---:|---:|---|---:|---|---:|
| `Q1_E7A_REPL_OK2` | `1+1\nexit\n` | 9 | **0** | 87 | `B1320741CEF4458EC1BF375BA0FE431F1AC76971D5859901D04354E7AE887EAD` | 13 | `948D19EF33D05D440508B41AA4C22156EA1434A0EF0B9248D35395B6382E44B1` | **1** |
| `Q1_E7C_REPL_ERR1` | `error('boom_repl')\n` | 19 | **1** | 80 | `E6FA0C59D050A479FDE7C6D46E4179DA5E287374234A75936B86C0765E955D24` | 134 | `59701C45FA529F7B5FEBBA830565D65223B68E44C5C060F36D98D7C815A205AD` | **1** |

stderr 全文（逐字）：

```
E7A : [VM 25.0 ms]\n
E7C : Error (line 1): boom_repl\n[VM 24.0 ms]\nError: 1 REPL line(s) failed in a non-interactive session (stdin is not a terminal); exiting 1\n
E7  : [VM 24.0 ms]\nError (line 1): boom_repl\n[VM 124.0 ms]\nError: 1 REPL line(s) failed in a non-interactive session (stdin is not a terminal); exiting 1\n
```

**三格对照得出的字节事实（只陈述，不解释机制）**：

1. **`[VM n ms]` 行数 ≠ 输入行数**：`1+1\nexit\n`（2 行输入）只产生 **1** 个 `[VM]` 行（E7A）。
2. **同一条错误（`boom_repl`）在 1 行输入与 3 行输入下，`[VM]` 行数不同**：E7C（只有错误行）= 1 个；E7（先有成功行 `1+1` 再报错）= 2 个 ⇒ **多出的那 1 个 `[VM]` 行随"报错前是否已有一行被成功求值"而变**，与"有没有 `exit`"无关（E7A 有 `exit` 仍只有 1 个）。
3. **`[VM]` 与错误行的字节次序不固定**：E7C 是 `错误行 → [VM]`；E7 是 `[VM] → 错误行 → [VM]`。故"`[VM]` 恒在错误行之后"或"恒在之前"**两种说法都不成立**。
4. 本补记**不涉及**任何打印点/层的归因；"为什么如此"仍属 `TL-L5-ERR-DOUBLE-WRITE-LAYER`。


### 2.5 恒定性判据：`[VM n ms]` 的 mask 规则（**可照做原文**）

`[VM n ms]` 是**每轮变量**，所以跨运行比 stderr 只能比"把该 token 抹掉之后"的字节。本报告使用的精确规则如下（这就是第三方复算要照抄的原文）：

1. **对象**：`raw\<id>.TL.err.bin`（**只对 stderr**；stdout 不做 mask，也不参与"逐字相同"断言）。
2. **读法**：`fs.readFileSync(path)` 取 **Buffer**，再 `.toString("utf8")` 解码成字符串（本批 stderr 全为 ASCII，故字符串级替换与字节级替换等价）。
3. **模式**：正则 `const RE = /\[VM [0-9.]+ ms\]/g;` —— 方括号是**字面量**（正则里已转义 `\[` `\]`）；`[0-9.]+` 匹配耗时数字（如 `35.0`、`1354.0`、`8.6`）；` ms]` 前有**一个空格**。
4. **替换**：`masked = text.replace(RE, "[VM <masked>]")`。
5. **取指纹**：`sha256(Buffer.from(masked, "utf8"))`，十六进制大写 ⇒ 记为 `errMaskedSha`。
6. **只按字节，不按行**：不做 trim、不删空行、不规整行尾；除 `[VM n ms]` 外**一个字节都不动**。

复算命令（逐条可跑，输出应与下表一致）：

```bat
cd /d F:\软件开发\TensorLab
node -e "const fs=require('fs'),c=require('crypto');const RE=/\[VM [0-9.]+ ms\]/g;for(const id of ['TL_E4_R1','TL_E4_R2','TL_E4_EXE2']){const t=fs.readFileSync('docs/review/2026-12-08-stderr-double-write/raw/'+id+'.TL.err.bin').toString('utf8');console.log(id+' '+c.createHash('sha256').update(Buffer.from(t.replace(RE,'[VM <masked>]'),'utf8')).digest('hex').toUpperCase())}"
```

**结果**：`TL_E4_R1` / `TL_E4_R2` / `TL_E4_EXE2` 三格（两次重复跑 + **换用第二颗 exe**）的 `errMaskedSha` **完全相同**：

```
11B362594E9C5D6BD27B6550ABD190070323DDDFE6A8947CDE9F1C245237C1C8
```

（对应的未 mask sha 三者互不相同：`60A3CD10…` / `EA7F4079…` / `A12FAB28…`，差异全部落在 `[VM …]` 的数字上——这正是必须 mask 的原因。）

同类旁证（同族不同错误）：`TL_E1/E2/E3/E5` 的 `errMaskedSha` 见 `raw\stderr-dw-analysis-14records.tsv` 第 `errMaskedSha` 列，均可按上式复算。

### 2.6 两张机器生成表（禁手抄）

| 表 | bytes | LF | 口径B | sha256 |
|---|---:|---:|---:|---|
| `raw\stderr-dw-analysis-14records.tsv` | 3,696 | 15 | 15 | `D24571A2C924E435853DE1A4CF45F378F3F06E44A2B4E7D847FA5BAE9DFBFC94` |
| `raw\stderr-dw-msgcore-16rows-14records.tsv` | 538 | 17 | 17 | `DC7274ACF76062417B09F39425D26CAB18F3572BA1A850F679607A276852D975` |

**自我更正（照实登记）**：`stderr_dw_msgcore.cjs` 首版把 ML 的 E5 计数串写成函数名 `nosuchfn_q1`，而 ML stderr 里**源码回显行也含该函数名** ⇒ 数出 2 次（假"。已把计数串收紧为消息里独有的 `无法识别`（TL 侧仍用完整消息 `Undefined function: nosuchfn_q1`）后重生成；首版那张 16 行表已删除，未留作证据。**同一类风险对任何用人名/函数名当计数串的做法都成立**（见 §2.7）。

### 2.7 坑清单（**Leader 22:09 要求第 1 条，原文照录**）

1. **MATLAB 的"出错"出现 2 次 = 栈帧，不是消息重复。** 例：E2 的 stderr 含 `出错 q3_e2_index (第 2 行)` 与 `出错 run (第 100 行)` 两条——一条是脚本帧、一条是 `run` 帧，**消息本体只出现 1 次**。
   ⇒ **判定口径（原文）：用「消息核心串」计数**——ML 侧 `语句不完整或为空` / `索引超过数组元素的数量` / `输入参数的数目不足` / `boom_q1` / `无法识别`；TL 侧 `unexpected end of input` / `Index must not exceed 1` / `expected at least 1 args` / `boom_q1` / `Undefined function: nosuchfn_q1`。**不用 "Error" / "错误" / "出错" 关键词计数**——那样会把 ML 判成"也双写"。
2. **TL 超时路径的"两行 Error"不是双写**（§2.3）：两行文本不同，各 1 次。
3. **TL REPL 路径的"两条 Error"不是双写**（§2.4）：第二条是会话级消息，且 `[VM]` 出现在错误行**之前**。
4. **计数串不能用人名/函数名**：源码回显行里也有函数名（§2.6 自我更正）。
5. **`[VM n ms]` 位置**是路径指纹：脚本路径 = `错误行 → [VM] → 错误行`（`[VM]` 中置，1 个）；超时路径 = `错误行 → [VM] → 另一条错误行`（1 个）；REPL 路径 = `[VM] → 错误行 → [VM] → 会话消息`（2 个，前置）。

---

## 3. 事实 / 推断 / 不可判

### 3.1 事实（全部由上表字节支撑）

1. **真 MATLAB 三类普通错误，消息核心串各出现 1 次**（E1/E2/E3），补充两类（E4 stdout 先非空、E5 未定义函数）同样各 1 次；ML stderr 无 `[VM n ms]`。
2. **TL 脚本路径（非超时）：同一错误文本恒 2 次，中间恒夹 1 个 `[VM n ms]`**——5 类错误、7 次运行、2 颗 exe（`2A1078CE` + `016B163E`），无一例外；`stdout` 已非空时（E4，stdout=3 B `a=1`）形态不变。
3. **TL 超时路径（exit 124）：不双写**——stderr 98 B，两条 `Error` **文本不同**，各 1 次，`[VM 199.0 ms]` 夹在两者之间。
4. **TL REPL 路径（stdin 非 TTY，exit 1）：不双写**——`boom_repl` 1 次；随后是会话级消息 1 次；`[VM n ms]` 2 个且第一个在错误行之前。
5. **mask `[VM n ms]` 后**，E4 三格（含换 exe）`errMaskedSha` 三者逐位相同 = `11B362594E9C5D6BD27B6550ABD190070323DDDFE6A8947CDE9F1C245237C1C8`。
6. ML 的 stderr 差异面（与"打几次"无关，仅登记）：行尾全 CRLF（TL 全 LF）；`\x08` 装饰 2 个/格；多一层栈帧与 caret；无 `[VM n ms]`。

### 3.2 推断（有判据、但仍是推断）

1. **"双写"是脚本普通错误路径的属性，不是全局属性**。判据：同一 exe、同一颗二进制上的三条路径（脚本 2 次 / 超时 1 次 / REPL 1 次）互不相同，而错误类型从语法错到运行期错都覆盖到了 ⇒ 差异不来自"错误种类"，与"走哪条路径"共变。**这只是相关性陈述，不给机制。**
2. **ML 的"1 次"是消息层面的 1 次，不是"输出更少"**：ML stderr 比 TL 长得多（181–273 B vs 61–184 B），因为它带本地化栈帧与 caret。⇒ 任何"ML 更安静"的直觉在字节上不成立。

### 3.3 不可判（明确留白）

1. **哪一层打的两次** —— 不在本单范围（`TL-L5-ERR-DOUBLE-WRITE-LAYER`）。本报告**没有**任何能定位到具体打印点的字节证据，故**不给候选层清单，也不排他**。
2. **对逐字节比对的影响** —— 不在本单范围。本报告只提供"打几次"这一输入事实，是否构成假失败需由该单结合比对器的实际口径判断。
3. **超时路径第 2 行与第 1 行的因果次序**（谁先产生）—— 单次采集无法判定先后，只能说它们在同一流里的字节次序。
4. **REPL 路径在真 TTY 下的形态** —— 本格是 stdin 管道（非 TTY），真 TTY 交互未采 ⇒ 不得外推。
5. **`[VM n ms]` 的语义** —— 本单不解释，只当作"可变 token + 路径指纹"使用。

### 3.4 转引（不作为判定依据）

- app-ide-lead 2026-12-08 21:49/21:51 给出的"两个打印点 + MCP 单写对照"，**其自述定性为「当事人自证 · 待独立复核」**；本报告未复核、未采用、不背书。
- `docs\review\2026-12-08-l8-output-exit-matrix\MATRIX.md`：**其自身身份经本轮实算** = 10,837 B / LF 85 / CRLF 0 / endsWithLF true / 口径B 85 / `B053800A116E6FE098D17894BE6A3D3AD407494650E1845459283ADDC637B998`（与 Leader 转述一致）。**引用其任何行号都必须带这个 sha**（文件一变行号即失效）。

---

## 4. 与 MATLAB 的差距（Q3 结论，本单的"闸"）

**结论：确为缺口，差距 = 同一条错误消息在 TL 侧多打一次。**

| 维度 | MATLAB R2026a | TL（脚本路径） |
|---|---|---|
| 消息出现次数 | **1** | **2** |
| 消息之间隔了什么 | —（无第二次） | `[VM n ms]`（1 个，中置） |
| `[VM n ms]` 行 | 无 | 有（1 个） |
| 行尾 | CRLF | LF |
| 装饰 | `\x08` 2 个/格 + 栈帧 + caret | 无装饰、无帧、无 caret |

因此**不适用**"ML 也只打两次 ⇒ 已对齐、不是缺陷"这一分支；归因单保留。

---

## 5. 风险与阻塞

1. **单点 exe**：本批绑 `2A1078CE`，**不含 V2 终版 `C6BAF980…`**。若后续验收用 V2 终版，必须重采并重登记三元组。
2. **"5 类错误"不等于"所有错误"**：语法错 / 索引越界 / 缺参 / 未定义函数 / 显式 `error()` 五类已覆盖；**求解器类错误、警告后错误、批量错误**（一条脚本多次报错）未采 ⇒ 不得外推"双写对任何错误都成立"。
3. **"同一错误文本恒两次"这句只在脚本非超时路径成立**（§2.3/§2.4 已证伪全局版）。任何人把这句写成"全局恒定"都是错的。
4. **ML 侧只有 5 格、单次运行**：ML 侧未做重复跑，故"ML 恒 1 次"是"5 格各 1 次"，不是"ML 在所有条件下恒 1 次"。
5. **REPL 格非 TTY**：stdin 管道下的行为，真 TTY 未验（§3.3-4）。
6. **`[VM n ms]` mask 只在 ASCII 上等价于字节级替换**：若将来 stderr 含非 ASCII，第 2.5 节的"字符串级 == 字节级"前提失效，须改为 Buffer 上的字节替换。

---

## 6. 复现（零猜测）

```bat
cd /d F:\软件开发\TensorLab

rem 1) MATLAB 三主例（每例约 10-16 s；自检不过会 exit 2 并拒写）
node tools\analysis\capture_bytes.cjs --id Q3_E1_SYNTAX --side ML --label matlab-R2026a ^
  --bin "D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" ^
  --cwd "F:\软件开发\TensorLab\docs\review\2026-12-08-stderr-double-write\probes" ^
  --outdir "docs\review\2026-12-08-stderr-double-write\raw" --timeout 300 ^
  -- -batch "run('q3_e1_syntax.m')"

rem 2) TL 脚本路径（任取一格）
node tools\analysis\capture_bytes.cjs --id TL_E2_INDEX --side TL --label index-overrun-2A1078CE ^
  --bin "target\artifacts\tensorlab-index-overrun-2a1078ce-20261208-195823.exe" ^
  --cwd "F:\软件开发\TensorLab\docs\review\2026-12-08-stderr-double-write\probes" ^
  --outdir "docs\review\2026-12-08-stderr-double-write\raw" --timeout 60 ^
  -- run q3_e2_index.m --timeout-ms 60000

rem 3) 超时路径格（exit 124）
node tools\analysis\capture_bytes.cjs --id Q1_E6_TIMEOUT --side TL --label index-overrun-2A1078CE-timeout ^
  --bin "target\artifacts\tensorlab-index-overrun-2a1078ce-20261208-195823.exe" ^
  --cwd "F:\软件开发\TensorLab\docs\review\2026-12-08-stderr-double-write\probes" ^
  --outdir "docs\review\2026-12-08-stderr-double-write\raw" --timeout 60 ^
  -- run q1_e6_timeout_loop.m --timeout-ms 200

rem 4) REPL 路径格（stdin 管道，无子命令 ⇒ REPL）
node tools\analysis\capture_stdin_bytes.cjs --id Q1_E7_REPL --side TL --label index-overrun-2A1078CE-repl ^
  --bin "target\artifacts\tensorlab-index-overrun-2a1078ce-20261208-195823.exe" ^
  --stdin-file "docs\review\2026-12-08-stderr-double-write\probes\repl_input.txt" ^
  --cwd "F:\软件开发\TensorLab\docs\review\2026-12-08-stderr-double-write\probes" ^
  --outdir "docs\review\2026-12-08-stderr-double-write\raw" --timeout 60

rem 5) 两张汇总表（表名带记录数；已存在则 REFUSE OVERWRITE）
node tools\analysis\stderr_dw_analyze.cjs
node tools\analysis\stderr_dw_msgcore.cjs
```

**注意**：重跑必然得到**不同的 stderr sha**（`[VM n ms]` 是每轮变量）——那不算证据冲突；跨运行比较请用 §2.5 的 mask 规则。

---

## 7. 结论

**GO-WITH-RISK** —— Q3 已给出闸结论（**MATLAB 消息 1 次、TL 脚本路径 2 次 ⇒ 确为缺口，多打一次**）；Q1 已给出**分路径**的恒定性（脚本普通错误 2 次 / 超时 1 次 / REPL 1 次，5 类错误 × 7 次运行 × 2 颗 exe 支撑，mask 后三次同 sha）。风险是结论的**边界**：只对 `2A1078CE`、只对这 5 类错误、REPL 只对非 TTY 成立；层归属与比对影响本报告**零结论**，交 `TL-L5-ERR-DOUBLE-WRITE-LAYER`。

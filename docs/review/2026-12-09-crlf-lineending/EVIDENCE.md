# 行尾差异（TL `0A` vs MATLAB `0D 0A`）取证与影响面盘点

> 只读取证单。本文件回答 leader 04:38 的三个问题 + 核对 s01/s02 的 bytes 一致性。
> 未改任何源码、未改任何判据、未改任何用例。

## 0. 版本表（本文件自带，防同名覆盖）

| 版本 | 时间 | bytes | sha256 | 一句话 |
|---|---|---|---|---|
| v1 | 2026-12-09 04:5x | 11,019 | `391ABD8C3A29EB455A34C0E5B46AB7428062E23626B708B10E8FE60870F9E3A2` | 首次成文：MATLAB 侧机制实测 + TL 侧源码定位 + 存量盘点 + s01/s02 对账 |

（口径：bytes = 文件长度；行数口径 B = 数 `0x0A` + 1 = 190；LF=189、CR=0。）

---

## 1. 证据文件清单（本目录）

| 文件 | bytes | sha256 |
|---|---|---|
| `crlf_mech.m` | 699 | `D79D82DD0DECBDAD8C1E5583C51BD282B400CE0A692EC111CB822ED22DED35C4` |
| `run_crlf_mech.ps1` | 3993 | `5DA319BC06C5E57E11E5ED4245B1B8A3FEA8B4C00D3AAB07172DFC0BD46D6654` |
| `crlf_mech_result.tsv` | 649 | `49977AD4000737731DF7D4D9C7AA944AAA1D41C6B5FBF22AC5DD6117E9C49177` |
| `crlf_stdout.bin` | 28 | `F123C1A31459A0EEDF7261FFF84E092EC2D76C80A4BF18608D2DE0ABA2C46E85` |
| `crlf_stderr.bin` | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` |

运行环境：MATLAB `D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -batch "run('<abs>.m')"`，`-TimeoutMs` 等效 `CapSeconds=180`；
实测 `EXIT=0  ELAPSED_SEC=16  TIMED_OUT=False`；捕获方式 = **管道**（`RedirectStandardOutput=true` + `BaseStream.CopyToAsync`），不是文件重定向。

---

## 2. 问题 1：MATLAB 的 CRLF 是「重定向产物」还是「输出语义」

### 2.1 探针设计（`crlf_mech.m`）

```
fprintf(1, 'A_LF\n');      % 裸 LF
fprintf(1, 'B_CRLF\r\n');  % 显式 CR LF
fprintf(1, 'C_END\n');     % 裸 LF
fw = fopen('fopen_w.txt', 'w');  fprintf(fw, 'X\n'); fclose(fw);   % 文本模式文件
fb = fopen('fopen_wb.txt','wb'); fprintf(fb, 'Y\n'); fclose(fb);   % 二进制模式文件
```

### 2.2 实测字节

```
stdout (管道, 28 B) = 41 5F 4C 46 0D 0A | 42 5F 43 52 4C 46 0D 0D 0A | 43 5F 45 4E 44 0D 0A | 44 4F 4E 45 0D 0A
                      'A_LF'      <CR><LF>  'B_CRLF'      <CR><CR><LF>  'C_END'      <CR><LF>  'DONE'      <CR><LF>
fopen_w.txt (2 B)  = 58 0A     ('X' + LF, 未翻译)
fopen_wb.txt (2 B) = 59 0A     ('Y' + LF, 未翻译)
stderr            = 0 B
```

### 2.3 判读

- 脚本写的是**裸 LF**，落盘得到的却是 `0D 0A` ⇒ **存在 LF→CRLF 的翻译**，MATLAB 的 `fprintf` 负载本身不含 CR。
- 脚本写 `\r\n` 得到 `0D 0D 0A` ⇒ 显式 CR 原样保留、裸 LF 再被翻译一次 ⇒ 翻译发生在**流层**（Windows 文本模式 stdout 流），不在 `fprintf` 语义层。
- `fopen(...,'w')` 写文件**不翻译**（`58 0A`），`'wb'` 也不翻译（`59 0A`）⇒ 翻译只挂在 **stdout 流**上，不是 MATLAB 文件层、更不是 PowerShell 管道的产物。
- 因此「**只有重定向到文件才 CRLF**」不成立：本次是**管道**捕获，同样 CRLF。
- 「**控制台直出**是否也 CRLF」：本 harness 内**未实测**（所有子进程 stdout 都是管道）。按 Windows CRT 文本模式与 handle 类型无关的机理，控制台亦应为 CRLF —— 记为**高置信推断，未实测**；要钉死必须开交互式会话人工观察，本轮不做。

---

## 3. 问题 2：TL 的 `0A` 是硬编码还是平台策略

### 3.1 源码定位（只读）

| 位置 | 原文 | 含义 |
|---|---|---|
| `apps\tl-cli\src\main.rs:493` | `print!("{out}");` | 结果正文整体一次 `print!` 写出 |
| `apps\tl-cli\src\main.rs:427` | `print!("{t}");` | REPL transcript 同样 `print!` |
| `apps\tl-cli\src\main.rs:399` | `print!(">> ");` | 提示符 |
| `apps\tl-cli\src\main.rs:502` | `eprintln!("[{tier} {:.1} ms]", …)` | 计时行走 stderr（坑 54） |

- Rust `std` 的 `print!`/`println!` 直接向 stdout 写 UTF-8 字节，**Windows 上不做文本模式翻译**（没有 MSVCRT 那层 `\n`→`\r\n`）。
- 文本构造侧无平台换行分支：`third_party\runmat\runmat-runtime\src\console.rs` 搜 `\r\n` / `CRLF` / `line_ending` = **0 命中**；
  `third_party\runmat\runmat-value\src\display.rs`（18,044 B）搜 `\r`、`\n` = **0 命中**（该文件根本不构造换行转义）。
- 边界：以上为**三处输出路径文件的定向检索**，不是 `third_party` 全树穷举（全树 grep 会 30 s 超时，见既有坑）。

### 3.2 实测字节（`B3569631` 42 格，`tl_fmt_B3569631.tsv` hex 列统计）

```
rows=42   total_0D_in_42_hex=0   total_0A_in_42_hex=108
```

⇒ TL 在 42 次真进程里**一个 `0D` 都没发过**。

### 3.3 结论（问题 2）

TL 的 `0A` **不是「平台策略选错」，而是构造上就没有平台换行策略**：正文由 `\n` 拼、由 Rust `print!` 原样写出。
⇒ 只要不改实现，TL 在 Windows 上**永不**与 MATLAB 的 stdout 逐字节相同。

---

## 4. 问题 3：存量「逐字节」类措辞盘点（粗略）

### 4.1 数量

| 口径 | 命中 | 文件数 |
|---|---|---|
| docs 下含「逐字节」 | 253 | 76 |
| 其中「逐字节相同」 | 116 | 39 |
| 「逐字节一致」 | 28 | 21 |
| 「逐字节比对」 | 16 | 13 |
| 「逐字节对比」 | 1 | 1 |
| 同句含 `stdout`/标准输出/控制台 | 58 | — |
| 同句含 `MATLAB`/真值/对拍 | 42 | — |

点名（命中数前几）：`2026-12-08-mcp-report-join-newline-app-ide.md` 18、`2026-12-09-format-compact-loose\REPORT.md` 16、
`2026-12-08-optimset-v2-acceptance-report.md` 16、`2026-12-08-cli-print-verbatim-app-ide.md` 15、
`2026-12-08-k13-dir-func-binding\REPORT.md` 12、`kernel-notes.md` 7。

### 4.2 机器化对拍：全部 CR 不敏感（关键结论）

| 尺子 | 归一化写法 | 是否受行尾影响 |
|---|---|---|
| `tests\toolbox_compare.mjs`（L7 主对拍） | `:415 for (const raw of text.split(/\r?\n/))` + `:416 line.trim()`，MATLAB 与 TL 走同一 `parseOutput` | 否 |
| `docs\review\2026-12-09-format-compact-loose\verify_post.ps1`（FORMAT 42 格） | `:30 $t = $body -replace "\`r\`n", "\`n"` | 否 |
| `docs\review\2026-12-08-cell-space-sep-precheck\verify_after.ps1`（cell 37 格） | `:168 foreach ($l in ($s -split "\`r?\`n"))` + `:170 [regex]::Replace($t,'[ \t]+',' ')` | 否（还折叠空白） |
| `tests` 目录全树搜 `CRLF`/`\r\n` | 仅 `tests\toolbox_cases\oss.json` 1 处（无关） | — |

⇒ 现有**机器化**结论没有一条是「靠 TL 与 MATLAB 字节相等」立的，因此**不会因为行尾而变成不可能通过**。

### 4.3 真正的问题在**措辞**（1 处点名）

- `docs\review\2026-12-08-verbatim-batch2-verify-report.md:18` 写：「**(b) stdout 与 MATLAB 逐字节相同（含末尾 `\n`）**」，表头 `:21` 列名也是「逐字节」。
- 但该单的尺子 `verify_after.ps1:168/:170` 实际做的是 **CR 归一化 + 空白折叠后的逐行相等**。
- 判读：**结论不必翻红**（归一化只会更松，不会更严），但那单 PASS **不能当「字节等同」证据**，措辞应降级为「归一化后逐行相等」。
- 同类措辞在 `2026-12-08-mcp-report-join-newline-app-ide.md`、`2026-12-08-cli-print-verbatim-app-ide.md` 亦见，是否逐条改写需 leader 决定（属改判据/改措辞，我不动）。

### 4.4 这条**早已登记过**（不是新洞）

`docs\review\2026-12-08-display-ans-block\REPORT.md:131`：
> **F5 换行符**：TL 只发 `LF`(0x0A)；MATLAB 发 `CRLF`(0x0D 0x0A)。任何逐字节对拍必须先归一化，否则每一格都会「不等」。

⇒ 12-08 已把事实与对策写死；本单只是**独立复现该事实**，并把「MATLAB 侧机制」测到字节级（新增：翻译在流层、`fopen('w')` 不翻译）。
缺的不是发现，是**执行纪律**（尺子是否真的归一化，见 §4.2：机器化尺子都做了）。

---

## 5. 一致性核对：s01 / s02 的 bytes（含我自己的错）

数据源 `docs\review\2026-12-09-format-compact-loose\tl_fmt_B3569631.tsv`（TL 真进程，`B3569631`）：

| 用例 | 档 | bytes | hex |
|---|---|---|---|
| `s01_scalar` | `m0`（默认=loose） | 10 | `0A 61 6E 73 20 3D 20 32 0A 0A` |
| `s01_scalar` | `mc`（compact） | 8 | `61 6E 73 20 3D 20 32 0A` |
| `s01_scalar` | `ml`（显式 loose） | 10 | 与 `m0` 逐字节相同（sha `14529EAB…` 同） |
| `s02_mat2` | `m0` | 23 | `0A 61 6E 73 20 3D 0A 0A 20 20 31 20 20 32 0A 20 20 33 20 20 34 0A 0A` |
| `s02_mat2` | `mc` | 20 | `61 6E 73 20 3D 0A 20 20 31 20 20 32 0A 20 20 33 20 20 34 0A` |
| `s02_mat2` | `ml` | 23 | 与 `m0` 逐字节相同 |
| `s04_row` | `m0` / `mc` | 19 / 16 | 前者 `0A…0A0A`，后者 `61 6E 73 20 3D 20 20 20 31 20 20 32 20 20 33 0A` |

- 与 hex 并排材料**一致**：s01 的 `m0` 10 B = `0A 61 6E 73 20 3D 20 32 0A 0A`、`mc` 8 B = `61 6E 73 20 3D 20 32 0A`，逐字节吻合。
- Δ = (lead 差) + (gap 差) + (trail 差)：
  - `s01`：`1/0/1` vs `0/0/0` ⇒ **Δ2 B**（10−8=2）。
  - `s02`：`1/1/1` vs `0/0/0` ⇒ **Δ3 B**（23−20=3）。
  - `s04`：`1/1/1` vs `0/0/0` ⇒ **Δ3 B**（19−16=3）。

### 5.1 我自己的错，按红记

我在 04:37 那条里写「`s02`：m0 23 B / mc 20 B，**恰好差 2 B**」——**算错**：23−20=**3**。
- 「loose 比 compact 只差 1 lead + 1 trail = 2 B」只对标量（行内）形态成立；**块式输出 gap（`ans =` 与数字之间的空行）也会差 1**，故 3 B。
- 该句作废；**判据 A 的「7/7」不需要重算**——`verify_post.ps1` 的 A 只断言 `lead(ml)=lead(mc)+1` 且 `trail(ml)=trail(mc)+1`，与 bytes 算术无关，7/7 仍成立。
- 但「diff 永远是 2 B」这个**隐含说法**作废，正确表述是 **Δ2（行内）/ Δ3（块式）**。

### 5.2 你引的 23/17 与我的 23/20 不是同一个对象

- `23 / 17` = **MATLAB** 的 `s01`（CRLF + 块式 + 每行 `ans =` 后空行）：loose 23 B / compact 17 B。
- `23 / 20` = **TL** 的 `s02_mat2`（LF + 块式）在 `m0` / `mc` 两档。
- 两组**不可直接相减**（行尾不同、且 `s01`≠`s02`）。TL 的 `s01` 是 `10 / 8`。

---

## 6. 三拆裁决口径（供 Leader/用户）

按 leader 04:38 指示，三件事**分开裁**，不捆进 ③：

1. **块式 vs 行内**（标量回显是否给 `ans =` 后方另起一行/两侧空行）
2. **行尾**（TL 保持 LF / TL 改 CRLF / 判据归一化后再比）——本文件给的是事实与影响面，不含选择
3. **块内空行数**（`ans =` 与数值之间 0 行还是 1 行）

---

## 7. 结论

**GO（本单为只读取证，结论即交付物）**

- MATLAB 的 CRLF 是 **stdout 文本模式流层的 LF→CRLF 翻译**（管道与文件重定向同样触发，`fopen('w')` 不触发）；「控制台直出」本轮**未实测**。
- TL 的 LF 是 **构造上就没有平台换行策略**（`print!` 原样写 + 全文无 `\r\n` 逻辑），42 格 0 个 `0D`。
- 存量机器化对拍**全部 CR 不敏感**，无「天生不可能通过」的绿结论；风险集中在 **`2026-12-08-verbatim-batch2-verify-report.md:18` 一类过强措辞**（结论可保留、措辞应降级），以及 12-08 已登记但需持续执行的 F5 纪律。

---

# 8. 「逐字节」措辞逐单改写表（Leader 04:58 批准项）

口径：**只改措辞，不动任何 PASS/FAIL**；若某单改写后发现结论会变，立即停手报 Leader（本表逐条核过，**没有一条结论会变**）。

## 8.1 需要改写的（跨语言 + 以「字节相等」为据）——**已于 2026-12-09 05:2x 落地，逐单列，禁批量替换**

| 单号（文件:行） | 原措辞 | 实际尺子（文件:行） | **改写后措辞（已落地，非建议）** | 结论是否变化 |
|---|---|---|---|---|
| `docs\review\2026-12-08-verbatim-batch2-verify-report.md:18`（表头 `:21` 同）+ 新增修订注 `:21` | 「(b) stdout 与 MATLAB **逐字节相同**（含末尾 `\n`）」 | `docs\review\2026-12-08-cell-space-sep-precheck\verify_after.ps1:168`（`-split "\`r?\`n"`）+ `:170`（`[regex]::Replace($t,'[ \t]+',' ')`） | 「(b) stdout 与 MATLAB 在「**归一化后逐行相等**」口径下相同（按 `\r?\n` 切行、逐行 `trim`，CR 不敏感；末尾行尾不参与比较）」；表头「逐字节」→「**归一化后逐行相等**」；并加一段修订注说明原断言永久不成立、**本节 PASS/FAIL 一律不变** | **否**（改后实测：`True` 单元格 6 个 / `False` 1 个，与原 6 PASS / 1 不算通过 完全一致） |
| `docs\testing\matlab-printf-format-baseline.md:41` | 「`MATLAB 原文` 是**逐字节真值**」 | 同文件 `:27`：采集方式 = MATLAB 内 `unicode2native(s,'UTF-8')` 转 hex、只打印 hex | 「`MATLAB 原文` 是 MATLAB 侧 `unicode2native(s,'UTF-8')` 得到的**内容字节真值**——口径限定为该表达式输出串本身，**不含 stdout 行尾**；stdout 行尾为 CRLF 而非 LF 属另一问题」 | **否**（对象本就是表达式串，与行尾无关；表内 hex 一列未动） |

**改写后版本值（口径 B，`Get-FileHash` 复算，2026-12-09 05:26 后）**

| 文件 | bytes | 行数（B） | sha256 |
|---|---:|---:|---|
| `docs\review\2026-12-08-verbatim-batch2-verify-report.md` | 10,655 | 158 | `B91A120742BC44580053DFE28782DF4D0AD887819000D3447648CB025BE5976C` |
| `docs\testing\matlab-printf-format-baseline.md` | 13,422 | 220 | `34327B6D5F4386F68765DB51256288B226DDFBDFD943420EF94F01A344CC48F6` |

**记红（自证规则违反，自报·Leader 05:28 定级并入台账）**：这两个文件在改写**前**的 bytes/sha 未落盘留存（先前只记录了「需改写」清单，没按自证规则先补版本行就动手），因此上表**只有改写后值**，无法给出改前/改后 diff 的字节差。弥补手段：改后 PASS/FAIL 计数逐格复核（`True`×6 / `False`×1，与改前一致），且改动范围限于 `:18`/`:19`/`:21`/`:22` 与 `:41` 四处措辞，未触碰任何判定单元格。后续同类跨成员/跨单改写，先补版本行再动手。

**这不是孤立事故——本仓第 3 例「同名单路径覆盖导致改前不可核」**

| 序 | 例 | 覆盖对象 | 改前状态 | 后果 |
|---|---|---|---|---|
| 1 | `cmplx-inf-arith` | 同名报告路径反复覆写 | **不可知** | 改前结论无法回溯核对 |
| 2 | `p0-elfun-6-cert` | 同名报告路径反复覆写 | **不可知** | 同上 |
| 3 | **本例**：`docs\review\2026-12-08-verbatim-batch2-verify-report.md`、`docs\testing\matlab-printf-format-baseline.md` | 单路径就地改写，改前未记 bytes/sha | **永久不可知**（10,655 B/`B91A1207…976C`、13,422 B/`34327B6D…48F6` 只是改后值） | 改前字节差无法复算，只能靠判定单元格计数间接自证 |

- **根因同一个**：`docs` 不在版本控制里，改一次覆盖一次，**没有可回退的历史对象** ⇒ 改前 vs 改后无法用 `Get-FileHash` 复算。决定项 ⑫（docs 纳入版本控制）不落地，这例会继续复发。
- 记法约定：以上三例**互引可见**，任何后续单再发生同类覆盖，按第 4 例登记，不得单独归档。

## 8.2 需要标「未验证」但**不必改措辞**的

| 单号 | 原措辞 | 事实 | 处置 | 结论是否变化 |
|---|---|---|---|---|
| `docs\review\2026-12-08-full-frozen-rerun.results.json`（7 处 note，同为 writestruct XML）＋ `logs-2026-12-06-baseline\toolbox-report.2026-12-07-baseline.md:2937` ＋ `docs\testing\toolbox-report.md.bak-before-optfix:2932` | 「XML 输出与 R2026a **逐字节一致**」 | 对象是**文件内容**；MATLAB 的 `fopen(...,'w')` 实测**不翻译** LF（本文件 §2.2：`58 0A`）⇒ 断言在原理上可成立；但**未核实** MATLAB 侧 XML 究竟走 `fopen` 还是 `xmlwrite`（内置 Java 层可能自行写字节） | 措辞保留，**标「未验证·写入路径待核」** | **否** |

## 8.3 已收敛、无需改（列出以证明不是漏项）

| 单号 | 已写死的正确口径 |
|---|---|
| `2026-12-08-display-ans-block\REPORT.md:131` | F5：「TL 只发 LF；MATLAB 发 CRLF；任何逐字节对拍必须先归一化」 |
| `2026-12-09-kalman-pl\REPORT.md:153` | 「跨两侧只比归一化后的字段值，**不比原始字节**：MATLAB 侧 CRLF、TL 侧 LF，且 TL 多 1 行 `[VM n ms]`」 |
| `2026-12-07-K2-scalar-colon.md:487` / `:505`、`2026-12-07-K2-unlocked-diff-triage.md:44` / `:45` | 「只可用于定性分桶，**不可用于文案逐字节对拍**」 |
| `2026-12-07-abnormal-audit-app-ide.md:201` | 「只作可读参考，**不作逐字节基准**」 |

## 8.4 与行尾无关的命中（同句出现「逐字节」但两侧同为 TL / 对象为 sprintf 串 / 与行尾无涉）

`2026-12-09-format-compact-loose\REPORT.md:239`（m0 与 ml 都是 TL）、`:486`（判据 A/D 均为 TL 内部）、`:465`（脚本描述）、
`2026-12-08-display-ans-block\REPORT.md:84`／`:118`（TL 三格 sha 相同）、
`2026-12-08-optimset-v2-build-receipt.md:44`（改前/改后同为 TL）、`2026-12-08-index-overrun-msg\REPORT.md:195`（掩码后 TL 内部）、
`2026-12-07-printf-g-failure.md:89`／`:127`、`2026-12-07-K52-printf-format-g.md:235`（对象是 `sprintf` 串的 hex）、
`gaps.md:115`／`:145`／`:249`（K13/K46/K52 条目正文）、`exe-ledger` / `bare-decimal` / `kalman` 的账目行。

## 8.5 数量守恒（本表自证）

- `docs` 下「逐字节」总命中 **253**（76 个 md）；同句含 `stdout`/标准输出 **58**；同句含 `MATLAB`/真值/对拍 **42**（去掉 `.json` 与 `.bak` 重复记账后为 44 行人工清单）。
- 本表分类：需改写 **2 行（2 个文件）**；标未验证 **3 个文件（9 行）**；已收敛 **4 个文件（6 行）**；与行尾无关 **其余全部**。
- **未做全树 `.json`/`.bak`/日志目录穷举**（只扫 `docs` 下 `*.md`）；`.json` 命中来自 `full-frozen-rerun.results.json` 单文件 7 行，已在 8.2 计入。

---

## 9. 证据文件留档约定（append-only，Leader 05:30 裁定，方案乙）

Leader 指出我先前「先记版本行再改正文」的漏洞：**版本行记的是即将消失的对象**——执行序是「写版本行（记 sha A）→ 改正文 → 文件变 sha C」，sha A 对应的文件已不存在，等于把墓碑立在坟外。据此定两条：

**9.1 两个解，采乙（改前留档副本）**
- 甲｜换名（`EVIDENCE-v2.md`）：v1 本体不动，sha 永远可核；代价是已发生的引用会断链。
- **乙｜改前留档副本**：`Copy-Item <file> .tmp\archive\<name>_<sha前8位>.md`，再改本体。文件名不变、引用不断裂、改前版本有物理留存、sha 可核。**采乙。**

**9.2 更根本：证据文件「只增不改」**
正文演进一律用**末尾追加新章节**，不改写既有段落。这样已有内容的 sha 语义不被破坏，也不产生「改前不可知」。**按覆盖式改写，留档只能补救一次；按追加式，第 4 例的土壤当场消失。**

**9.3 本约定的首次落地（物理证据，已校验）**

| 文件 | 改前 bytes | 改前 sha256 | 留档副本 | 副本 sha 校验 |
|---|---:|---|---|---|
| `docs\review\2026-12-09-crlf-lineending\EVIDENCE.md` | 17,888 | `2F7E5EEDF4EC5D49D60083E958A4F86127339C9AA50524682ED4A554FD4996C6` | `.tmp\archive\EVIDENCE_2F7E5EED.md` | **相同（True）** |
| `docs\review\2026-12-09-debug-leak-siblings\REPORT.md` | 25,286 | `F8271AF2E96B8CA5C6E7DF69984A4EFDE46E9D8A30BE1B348082FAA00C4927CA` | `.tmp\archive\REPORT_F8271AF2.md` | **相同（True）** |

- 说明：本节 §9 是**追加**进 `EVIDENCE.md` 的，故本节写入后本体 sha 已偏离 `2F7E5EED`；但**被偏离的那一版已在 `.tmp\archive\EVIDENCE_2F7E5EED.md` 物理留档**，可随时 `Get-FileHash` 复核 ⇒ 从本版起「改前可核」成立。
- 本单 §8.1 那次是**覆盖式改写**（已发生，属第 3 例，不可补救），本约定只对未来生效；不据此回溯宣称 §8.1 已可核。

### 9.4 本条的自我限定（Leader 05:33 指出：§9 本身第三次踩了同一坑）

- **`ADAA4D32…410A` 是 §9 追加完成时刻的值，后续任何追加即失效**；本条**不构成对该版本的可核承诺**。它可核的唯一理由是那份文件已被 `.tmp\archive\EVIDENCE_ADAA4D32.md`（19,927 B，副本 sha 与名一致 · 校验 True）**外部留档**——留档才是凭据，正文里那串 sha 只是路标。
- 机理与 §9 开头同源：**作者记自身 ⇒ 对象随即被自己改变**。这是该机理在本单的第 3 次显形（① 原「先记版本行再改正文」方案；② §8.1 覆盖式改写；③ §9.3 自记 sha）。原样进 `docs/kernel-notes.md` 备录。
- **副本命名统一为「被留档那一版自己的 sha 前8位」**，语义前缀一律去掉（语义在 sha 面前冗余，sha 才是唯一可核标识）：`EVIDENCE_2F7E5EED.md`、`EVIDENCE_ADAA4D32.md`、`REPORT_F8271AF2.md`。原 `EVIDENCE_v2appended_ADAA4D32.md` 已改名为 `EVIDENCE_ADAA4D32.md`，三份副本 `Get-FileHash` 前8位与文件名**逐一相符（True/True/True）**。
- 推论（写成规则，避免再议）：**任何 sha 值若只写在被它描述的文件自身里，就自证无效**，必须同时存在外部留档副本或由消息/台账另行记录。

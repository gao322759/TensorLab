# REPORT-LASTWARN-R13 — lastwarn 接线修复的 r13 关窗复跑（8 条判据 + 三态 + 首跑/重跑两组）

> 本文件为**新建**件，不写回 `REPORT-LASTWARN-R12.md`（冻结件 43,068 B / `1484A898…C81C95F0`，本轮一字未动）。
> 术语沿用 r12：`TL` = TensorLab（本文实测对象），`ML` = MATLAB R2026a（真值来源）。
> 报告口径：凡本文出现「实测」，都指本机上可复现的二进制实跑输出；凡「推断·未证」都显式标注；归属不清楚的留白，不写成结论。

---

## 0. 冻结信息（本次到底测了什么）

| 项 | 值 |
|---|---|
| 被测二进制（唯一锚） | `F:\软件开发\TensorLab\target\debug\tensorlab.exe` |
| 字节数 | 180,838,400 B |
| SHA256 | `DC623D4CF064D9769260CA51EB033F1C5DB7161D95C5B01D9B807BA74B8D4DA1` |
| mtime | `2026-12-11T09:38:05.0033316`（7 位小数；Leader 处记录到 3 位 `09:38:05.003`，是 `ToString` 精度取舍差异，**不是值差异**） |
| 关窗依据（第三方） | r13 构建 `EXIT=0`、`Finished dev profile … in 85m 06s`、日志 6,826 B / mtime `09:38:16.111` |
| 首跑驱动 | `r13\r13_run_all.ps1`（4,119 B / `5C6112F2…B23697`），12 次调用，stdout 采样时刻 `2026-12-11T09:40:52` |
| 补充跑驱动 | `r13\r13_run_extra.ps1`、`r13\r13_run_ml.ps1`、`r13\r13_derive2.ps1`、`r13\r13_msgsrc.ps1`、`r13\r13_verify_run1.ps1`（台账见 §2.7） |
| 本轮是否用过 cargo | **没有**。全程只调已构建好的 exe；`cargo test` / rustup 进程未被触碰 |

**可重复性 vs 独立性（R28，严格按 Leader 09:43 纠正后口径）**：锚三元组我于 09:40:52 自采、Leader 于 09:40:53 采，两次读到同一组值。**同机、同文件、同路径、无中间写入** ⇒ 这只证明**读值可重复**，观测点仍为 **n=1**。本文**不**把它写成「两点互证」。真正的独立第二观测点（不同条件）仍待 platform 侧交叉抽格。

---

## 1. 交付物

1. `docs\review\2026-12-11-l2-l7-lastwarn-wire\REPORT-LASTWARN-R13.md`（本文件）
2. `docs\review\2026-12-11-l2-l7-lastwarn-wire\r13\RUN1-PROBE-LINES.txt` — 首跑 12 行 `PROBE|` 的**转录件**（首跑 stdout 未落盘，已如实标注为转录、非捕获），并由 `r13_verify_run1.ps1` 用磁盘上的 24 个捕获文件重算 48 个数字逐行校验（`12/12` 全 MATCH）
3. `docs\review\2026-12-11-l2-l7-lastwarn-wire\r13\` 下的补充探针与输出：
   - 归因：`r13_fprintf_empty.m` / `r13_fprintf_empty2.m` + `_r13b.out/err`
   - 三态判别版：`tl_crossrun_A2.m` / `tl_crossrun_B2.m` / `tl_crossrun_C1.m`（复跑）/ `tl_crossrun_C2b.m` + `_r13b.out/err`
   - 真值侧：`docs\review\2026-12-11-l5-field-assign-autocreate\raw\ml_fprintf_empty.m` / `ml_fprintf_empty2.m` + `ml_fprintf_empty2.out/err`
   - 派生与台账：`r13_derive.ps1`（v1，有缺陷、保留）/ `r13_derive2.ps1`（LF 修正版）/ `report-warnings-derived-r13.txt` / `report-warnings-derived-r13b.txt` / `r13_msgsrc.ps1` / `r13_ledger.ps1` / `r13_verify_run1.ps1`
4. 首跑 12 组原始捕获件 `r13\<base>_r13.out.txt` / `.err.txt`：**未覆盖、未改写**（补充跑一律写 `_r13b` 后缀新文件）

---

## 2. 证据

### 2.1 首跑形态（分母不许动）

**12 次调用，退出码形态 `11 × 0 + 1 × 1`**。那唯一一个 `1` 是 `tl_crossrun_C2`，保留在分母里，**不剔除、不改写成「11/11 通过」、不标 SKIP**。无 `exit 124`，即**本轮无超时**（Leader 09:41 提醒的 F: 盘 16,537,357,280 B 并发写，在本轮采样时刻尚未造成超时；此后若重跑出现超时，按「超时 + 当时有并发写 F:」如实登记，**不放大 `--timeout-ms` 掩盖**）。

### 2.2 12 行 `PROBE|` 原文 + stdout 定位

**stdout 落盘情况（必须说清，否则第三人无法定位）**：首跑驱动的 stdout **没有**被重定向到文件——这是本轮的一个取证缺陷，如实登记。因此我把当时 12 行 `PROBE|` 逐行**转录**为
- 路径：`docs\review\2026-12-11-l2-l7-lastwarn-wire\r13\RUN1-PROBE-LINES.txt`
- 字节数 / SHA256 / 行数口径：见 §2.7 台账（`LINES` 口径 = 全部物理行，含 16 行 `#` 说明头）
- 文件头内已声明：**这是转录件，不是捕获件**，强度低于捕获

**可校验性**：`PROBE|` 行里每个字段都是磁盘上某个捕获文件的字节数与 sha256。`r13_verify_run1.ps1` 把这 12 行解析出来，回到磁盘重算 12×(out bytes+sha, err bytes+sha) = 48 个数字，逐行输出 MATCH/MISMATCH，结果是：

```
VERIFY1_SUMMARY|PROBES=12|FULLY_MATCHED=12|NOT_MATCHED=0
```

即：转录与磁盘捕获**逐项一致**，任一转录错误都会当场暴露。12 行原文如下（与 `RUN1-PROBE-LINES.txt` 中的行逐字相同）：

```
PROBE|gate_lastwarn_cells|EXIT=0|OUT_BYTES=388|OUT_SHA256=604D9A5686A3BBAA067C02291671D0064A6F10DDCB29B65002C48FA140ABD341|ERR_BYTES=24|ERR_SHA256=223D1D2A441109D7C231047708DE658ADC2183E3158725004BBFF70B3E596467
PROBE|tl_lastwarn_semantics|EXIT=0|OUT_BYTES=493|OUT_SHA256=6AA843D14246972B24CCBD1443D6371A38A636B755F81285896ACC64B9EEA6E5|ERR_BYTES=58|ERR_SHA256=5A181BC5B9DB48D1F0377BB42DB85B9610350CC1614E688BC06E30E079294054
PROBE|tl_l05|EXIT=0|OUT_BYTES=273|OUT_SHA256=352F1E90D51E4B8AD68C991E41AAC8D6207100E4EF1633AD2D339CE29B93733A|ERR_BYTES=37|ERR_SHA256=7960EC40245E74CC96A0E5C459040D2039AFB4D48FB599364AACAB1131B2630A
PROBE|tl_warn_only|EXIT=0|OUT_BYTES=486|OUT_SHA256=2C4F6820C1707A930790459708128B4E63038ACF733731F10ADBBCCE0FE60B11|ERR_BYTES=166|ERR_SHA256=1A17666CA65D8FC0E7ACC699FD84B624F6B255CD6B16E2C4A90EB6419B496920
PROBE|tl_warn_edge|EXIT=0|OUT_BYTES=130|OUT_SHA256=A9E5D530F13A7FA5A02FF4D04B15AED1BE7849D75E8678C1B314C3DDB28D6F29|ERR_BYTES=38|ERR_SHA256=2402C4F8F66CBBC172D352F3640E6CECFA1BBC41D08061FB73904A6628A216EB
PROBE|report_warnings_probe|EXIT=0|OUT_BYTES=165|OUT_SHA256=F311E4674FD16E49FCEF5B80D8A8CAD5FCA7CC746DA94AA92F1CAABC6911AF12|ERR_BYTES=66|ERR_SHA256=829CC70010E3B665025B0CF7DD6FE049CAE85F9AB36D4A4916A85E30DBF2F7DE
PROBE|L05-A1|EXIT=1|OUT_BYTES=0|OUT_SHA256=E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855|ERR_BYTES=65|ERR_SHA256=AFC7BC3AE82E54713FA2E5FF92027A8E7E02B6882453A3124D1FA6FFFAB6AD09
PROBE|L05-A2|EXIT=1|OUT_BYTES=0|OUT_SHA256=E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855|ERR_BYTES=64|ERR_SHA256=44790175F775F741513DDE2760A73F34DF1A6DB8F4ABC493F86E332AB33D8A58
PROBE|tl_crossrun_A|EXIT=0|OUT_BYTES=195|OUT_SHA256=6205F51D0D4BB75E05B1F7425D140B40AC27B60B7C7FB35A0EAB2C9F308007CD|ERR_BYTES=59|ERR_SHA256=9D4E00FB7CBF7E600E6808CAF6BC8968427C5D4471F55CB76E90807AC11CEB51
PROBE|tl_crossrun_B|EXIT=0|OUT_BYTES=257|OUT_SHA256=BE76AC074F5AF79CE13D6DC0166A38887E26BB47398A7E840309F4FA924D92C0|ERR_BYTES=59|ERR_SHA256=3BED43020205D57DD8E768B100C206B9D4DEA6533FC325D24B7CEE81BA405DE7
PROBE|tl_crossrun_C1|EXIT=0|OUT_BYTES=148|OUT_SHA256=3CFD90CEF2D54F3BCA9F0501F283E04A29A8F167DB37ADF203DF0F45D46CEFA1|ERR_BYTES=40|ERR_SHA256=36B9CE8FDE5715717476041BC6AA65B9EA44AC54ED60D1560D853F6D4F85A0DB
PROBE|tl_crossrun_C2|EXIT=1|OUT_BYTES=18|OUT_SHA256=C4FF389F47ACB4C07514691B82AC7CE8070420EC3C15D13CC0E73980B51F688B|ERR_BYTES=87|ERR_SHA256=19D205078457CAAC94F421D05CBA51E058A0223963EBD6A003013701805682B1
```

（以上 12 行即 `PROBE|` 行原文，**未重排成表格、未改写字段顺序**。）

### 2.3 8 条判据逐条判定（权威源：`R13-FIX-NOTES.md §6`）

判据期望在运行**之前**已写入 `R13-LASTWARN-BASELINE-TABLE.txt`（7,073 B / `D6F5EF30…C98CCF14` / LF 110 / mtime `07:54:45.1837288`），早于 09:40:52 的首跑 ⇒ 属预注册，不是事后拟合。下表的「实测原文」全部摘自 `r13\*_r13.out.txt` / `.err.txt`（逐字可 grep）。

| # | 判据 | 实测原文（节选，逐字） | 判定 |
|---|---|---|---|
| 1 | `CELL\|N1..B2` 回到 `[0 1]/[0 0]/[0 1]/[0 1]/[1 1]` | `CELL\|N1\|y1=0\|y2=1` / `CELL\|N2\|y1=0\|y2=0` / `CELL\|N3\|y1=0\|y2=1` / `CELL\|B1\|y1=0\|y2=1` / `CELL\|B2\|y1=1\|y2=1` | **PASS** |
| 2 | `N4` 空记录形态 = 0×0 char（原始四件） | `CELL\|N4\|nclass=char\|n1=0\|n2=0\|nnumel=0\|nischar=1` | **PASS** |
| 3 | `P1` 逐字：被 `off` 抑制的警告仍记录且可取回 | `OUT\|P1\|msg_len=14\|msg=[suppressed msg]\|id_len=8\|id=[MyPkg:s1]` | **PASS** |
| 4 | `P2`/`P3`/`P4`/`P6` 常规语义 | `OUT\|P2\|msg=[onlymsg]\|id_len=0`；`OUT\|P3\|prev=[kept msg]\|after_msg_len=0\|after_id_len=0`；`OUT\|P4\|msg=[set by user]\|id=[Set:Id]`；`OUT\|P6\|msg=[displayed msg]\|id=[D:one]` | **PASS** |
| 5 | `P7` 升级为错误后不记录、query 不回退 | `OUT\|P7\|THROW\|id=MyPkg:e1`；`OUT\|P7\|QUERY\|id=[]\|state=[none]` | **PASS** |
| 6 | `report-warnings` 派生件仍 127 B / `221EF58B…ADCA41` | `DERIVED_B\|BYTES=127\|SHA256=221EF58B5545DE38681C9B1F98C6E32D5D0730BC93444CF076C9CCEBB1ADCA41\|COUNT=2` | **PASS** |
| 7 | `A1`/`A2` 均 `EXIT=1`、identifier 不变、MSGLINE sha 不变 | `PROBE\|L05-A1\|EXIT=1…`、`PROBE\|L05-A2\|EXIT=1…`；`CELL\|A1\|ERR\|id=RunMat:TooManyOutputs`、`CELL\|A2\|ERR\|id=RunMat:TooManyInputs`；MSGLINE 见 §2.3.1 | **PASS**（附派生口径订正，见下） |
| 8 | 全部 8 组探针用**同一个** exe | 12 行 `PROBE` 的 `EXE|` 行唯一：`EXE\|tensorlab.exe\|180838400 B\|DC623D4C…8D4DA1\|2026-12-11T09:38:05.0033316` | **PASS** |

#### 2.3.1 判据 7 的 MSGLINE 口径订正（我自己的派生 bug，不是实现差异）

`r13_derive.ps1`（v1）用 `-split "`r`n"` 切行，但这批 stderr 捕获是 **LF-only**，于是整份文件落进「第 1 行」，算出的「message 行 sha」退化成整文件 sha：
`MSGLINE|L05-A1|BYTES=65|SHA256=afc7bc3a…` —— 65 B 正是 L05-A1 的 ERR 文件全长（与该行 `ERR_SHA256=AFC7BC3A…` 相同），自证是退化结果。
**我没有把 v1 当作「实现不符」**，而是先定位到派生规则，再用 `r13_derive2.ps1`（按 LF 切）重算，并另写 `r13_msgsrc.ps1` 把期望值的来源钉住：

```
MSGLINE2|L05-A1|BYTES=51|SHA256=4a8895691c7e7875ab2677fe5033177cd2f5bcb717c93a344b73879eb98bc44a|TEXT=[Error (line 1): lastwarn: too many output arguments]|LINE_COUNT=3
MSGLINE2|L05-A2|BYTES=50|SHA256=1b132770425059fc57ea70fe461e19966bfd3c1dbf15aa92d21fc504be2f93c1|TEXT=[Error (line 1): lastwarn: too many input arguments]|LINE_COUNT=3
```

期望值为 `8e482484…` / `9a2022be…`。`r13_msgsrc.ps1` 对 10 个候选编码形态逐一算 sha，命中答案是**「message 文本 + 一个 LF」**：

```
CAND|a1_lf|8e482484cf4a6aa67e91bb29f9eb0f0d9b1a14680fe0e30a9a4e4c86a577302f|bytes=52
CAND|a2_lf|9a2022bec7d54b9a970d5537148248f83a65953945b4ec8ddf9ee012b18a1f99|bytes=51
CAND|a1_plain|4a889569…c44a|bytes=51      <- 不带 LF，不符
CAND|a1_crlf|335a4e82…4570|bytes=53        <- 带 CRLF，不符
CAND|a1_uni|aaab05f4…0313|bytes=102        <- UTF-16，不符
CAND|a1_textonly|ee1e54c7…f4f1|bytes=35    <- 只取 message 正文，不符
```

两条期望值与「文本 + `\n`」**逐字节命中**；`A1`=52 B、`A2`=51 B 也对得上基线里的字节数（51/50 是不带 LF 的口径，两者不矛盾，因为基线字节数记的是文本长度）。另外 `r13_msgsrc.ps1` 确认这两个 sha **不在** r12 报告与 r12 基线表里（`SRC|REPORT-LASTWARN-R12.md|HITS=0`、`SRC|R12-LASTWARN-BASELINE-TABLE.txt|HITS=0`），来源是 `R13-FIX-NOTES.md §6 第 7 条` 本身——即**口径写在判据里，我按它复算并命中**，不是反向凑数。
结论：判据 7 的「identifier 不变」（`RunMat:TooManyOutputs` / `RunMat:TooManyInputs`，与 r12 记录一致）+「MSGLINE sha 不变」+「EXIT=1」三项均成立。

**locale 溯源（Leader 07:48 硬要求）**：本节出现的 message 字节数/sha 均为 **TL 侧英文错误行**（`lastwarn: too many output arguments` 等），取自 stderr 捕获文件，采于时刻 `2026-12-11T09:40:52`；本机 locale 取法为 `feature('locale')`（脚本 `xchk_locale.m`，1,554 B / `164EB8FD…4AA8FF`，采于 `2026-12-11T07:51:19`，输出 `xchk_locale.out.txt` 800 B / `ED6A4623…FCB6E0`），得到 `fl_messages=zh_CN.UTF-8`、`culture=zh-CN`、`DefaultCharacterSet=UTF-8`。但这两条 message 是**纯 ASCII 英文**，且来自 TL 的参数校验路径，**不随 locale 变化**——`identifier`（`RunMat:TooManyOutputs` / `RunMat:TooManyInputs`）同理**不受 locale 影响**，单独声明。

### 2.4 warning 产生面零回归（跨锚逐字节对照）

| 探针 | r12 记录 | r13 实测 | 结论 |
|---|---|---|---|
| `tl_warn_only` | 486 B / `2C4F6820…E60B11` | 486 B / `2C4F6820C1707A930790459708128B4E63038ACF733731F10ADBBCCE0FE60B11` | **逐字节相同** |
| `tl_warn_edge` | 130 B / `A9E5D530…28D6F29` | 130 B / `A9E5D530F13A7FA5A02FF4D04B15AED1BE7849D75E8678C1B314C3DDB28D6F29` | **逐字节相同** |

即：本轮修的是 `lastwarn` 的返回对位次与返回类型，**没有碰到警告的产生/显示面**。`tl_warn_only` 里的两处差异（`W4 query-numel=3`、`W5 ERR id=[fprintf: fprintf]`）是 r11 就存在的既有缺口，**非本窗回归**，不并入本单。

### 2.5 三态 A / B / C（首版无判别力 → 判别版重做，两组都留）

**首版设计缺陷（自报）**：`tl_crossrun_A`（195 B / `6205F51D…8007CD`）里两段 inner 脚本发的是**同一条**消息，因此「记录被清空」与「记录被同值覆盖」无法区分 ⇒ 该设计**没有判别力**，其数据不能支撑任何结论。首版文件与输出**保留不删**，仅作历史登记。

**判别版（`cr_inner_a.m` 发 `cr:one`/`first msg`，`cr_silent.m` 完全不发警告）**：

- **态 A（裸两次 run，中间不夹任何调用）** — `tl_crossrun_A2`：OUT 165 B / `AF5E31F3…AB1E8B`，ERR 32 B / `E9472081…9718F5`，`EXIT=0`
  ```
  BEGIN crossrun_A2
  Warning: first msg
  identifier: cr:one
  INNERA|hit
  SILENT|hit
  CROSSA2|msg_len=9|id_len=6
  CROSSA2|msg=[first msg]
  CROSSA2|id=[cr:one]
  END crossrun_A2
  ```
  ⇒ 两段 `run()` 之间没有任何调用，记录**存活**（`msg_len=9`、`id=[cr:one]`）。**态 A 结论：脚本运行边界不清空记录**。判定条件是事前写定的（`msg_len>0` ⇒ 存活），未因结果改动。

- **态 B（复现 confound 作对照）** — `tl_crossrun_B2`：OUT 228 B / `EFA6FA09…05F77`，ERR 32 B / `B18337A6…ADDFB6`，`EXIT=0`
  ```
  BEGIN crossrun_B2
  Warning: first msg
  identifier: cr:one
  INNERA|hit
  CROSSB2|mid_id=[cr:one]|mid_state=[last]
  CROSSB2|mid_msg_len=9
  SILENT|hit
  CROSSB2|msg_len=9|id_len=6
  CROSSB2|msg=[first msg]
  CROSSB2|id=[cr:one]
  END crossrun_B2
  ```
  ⇒ 在中间插入 `warning('on','all')` + `warning('query','last')` + 一次 `lastwarn` 读取之后，记录仍存活。**态 B 只作 confound 对照，不得冒充态 A**。

- **态 C（跨进程 CLI，只观测）** — `tl_crossrun_C1`（OUT 148 B / `3CFD90CE…D46CEFA1`，与首跑**同 sha**）建记录、`tl_crossrun_C2b`（OUT 64 B / `3AF013E4…0E49F`，ERR 13 B / `CA380828…65826`）为**另一个进程**读取：
  ```
  BEGIN crossrun_C2b
  CROSSC2B|msg_len=0|id_len=0
  END crossrun_C2b
  ```
  ⇒ 新进程读到空记录。**这一格只是观测，不升格为语义结论**（TL 无跨进程状态持久化，与「每个 MATLAB 会话从空开始」的现象相容，但本轮没有做 ML 侧同格对照，故不写成等价性结论）。

**登记在案的旁证（非 8 条判据内，不动判定）**：态 B 的 `mid_state=[last]`。MATLAB 的 `warning('query','last')` 返回的 `state` 是 `on`/`off`/`error` 一类的状态字，出现 `last` 可疑；但本轮**没有**对 ML 侧同格取真值，因此只作观察记录，不擅自定性为缺陷。

### 2.6 首跑 `EXIT=1` 的归因（`tl_crossrun_C2`）——结论与我的初始倾向相反

首跑 `tl_crossrun_C2`：OUT 18 B（只有 `BEGIN crossrun_C2`）/ ERR 87 B / `EXIT=1`。ERR 全文（87 B，逐字）：

```
Error (line 6): fprintf: not enough input arguments for format specifier
[VM 190.0 ms]
```

我在先前消息里倾向判断「很可能是脚本自身问题」。按 Leader 09:43 的规矩（定性靠证据不靠倾向），做了两步最小复现，**结果推翻了那个倾向**：

1. **TL 侧最小复现** `r13_fprintf_empty2.m`（960 B / `ABF7030B…9CAB`）+ OUT 273 B / `72A7F8D3…90CE0`、ERR 13 B / `76B6DD17…0A16A`，`EXIT=0`：
   ```
   U1|a_numel=0|a_r=1|a_c=0|a_class=char        <- 字面量 '' 是 1x0 char
   U2|b_numel=0|b_r=0|b_c=0|b_class=char        <- char([]) 是 0x0 char
   U4|id=RunMat:fprintf:InvalidFormat
   U5|msg=[fprintf: not enough input arguments for format specifier]|mlen=1
   U7|m_numel=0|m_r=0|m_c=0|m_class=char|id_numel=0   <- 新进程的 lastwarn 空值 = 0x0 char
   ```
2. **ML R2026a 真值同格** `ml_fprintf_empty2.m`（790 B / `3EA28704…6842E`）+ OUT 193 B / `50B85F14…C4535`、ERR 0 B / `E3B0C442…7852B855`（空 stderr），`EXIT=0`：
   ```
   M|U1|a_numel=0|a_r=0|a_c=0|a_class=char      <- ML 里 '' 就是 0x0
   M|U2|b_numel=0|b_r=0|b_c=0|b_class=char
   M|U3|[]
   M|U3|NOERR
   ```

**归因结论（三条，逐条分开）：**
- **① C2 这一格的无效性**：我的探针把 `lastwarn` 的空值（0×0 char）直接喂给 `%s`，在 TL 上触发 `fprintf` abort，于是这一格**没有产出观测值**。正确表述是「**该格无效，需修脚本重跑**」——已用 `tl_crossrun_C2b`（guarded：只在 `msg_len>0` 时才 `%s`）重跑，重跑有效（§2.5 态 C）。**首跑无效 / 重跑有效**两组都保留。
- **② 这不是「我的脚本写错了」**：同一段代码在 ML R2026a 上正常输出 `[]`（`M|U3|NOERR`）。所以我的探针是**合法 MATLAB 代码**，abort 来自实现侧行为差异。
- **③ 实现侧差异（越界登记，不在本单 8 条判据内）**：TL 的 `fprintf` 不接受 **0×0 char** 作为 `%s` 的实参，报 `RunMat:fprintf:InvalidFormat` / `fprintf: not enough input arguments for format specifier`；ML 接受并输出空串。同格还暴露另一条：TL 里字面量 `''` 是 **1×0** char，ML 里是 **0×0** char。这两条属 **L3（语言与运行时）**，本单不判、不修、不改判据，登记后移交。
  **重要**：正因为 r13 把 `lastwarn` 空值改成了 ML 正确的 **0×0**，才会撞上 `fprintf` 不收 0×0 这条 L3 缺口——即缺陷是**被正确修复暴露出来的**，不是 lastwarn 修复引入的新错。

### 2.7 七元台账（`bytes / sha256 / LF / CR / BARE_LF / LONE_CR / BOM / mtime`）

断言 `LONE_CR = CR − (LF − BARE_LF) = 0` 全部 `ASSERT_LONE_CR=OK`。以下为 `r13_ledger.ps1` 实采（路径相对 `docs\review\2026-12-11-l2-l7-lastwarn-wire\r13\`）：

```
LEDGER|r13_run_extra.ps1|BYTES=2877|SHA256=8742E61456B522A870A8D94C6F5B5EBCC4AC68D136C6AB03EDA6FA5E536686F2|LF=49|CR=0|BARE_LF=49|LONE_CR=0|BOM=NONE|MTIME=2026-12-11T09:45:29.4784174
LEDGER|r13_run_ml.ps1|BYTES=2426|SHA256=428ED71E2FB53382EAC88FEAFA995414F2E1A561060CBF89705CCEA79CBC6087|LF=35|CR=0|BARE_LF=35|LONE_CR=0|BOM=NONE|MTIME=2026-12-11T09:47:55.0757215
LEDGER|r13_derive.ps1|BYTES=1889|SHA256=4CC491F07F4A157F45DE92E4CF3ECD77B3270CD8CCCED960D441B0657EF5438C|LF=37|CR=0|BARE_LF=37|LONE_CR=0|BOM=NONE|MTIME=2026-12-11T09:44:28.0512643
LEDGER|r13_derive2.ps1|BYTES=2314|SHA256=A98AE273AE95E01D8E499531C06F062C4BF41A9882CD140520E6108EA938A85E|LF=43|CR=0|BARE_LF=43|LONE_CR=0|BOM=NONE|MTIME=2026-12-11T09:50:06.0377371
LEDGER|r13_msgsrc.ps1|BYTES=2361|SHA256=B6FD3A2A99A35DD1F221719704F11186EFF502354BCA00EBE84F1253162CB4AB|LF=48|CR=0|BARE_LF=48|LONE_CR=0|BOM=NONE|MTIME=2026-12-11T09:52:06.3586232
LEDGER|r13_fprintf_empty.m|BYTES=822|SHA256=E288FFC9C1640C45A33C5D877A477CDDC45593EAE81E0400B0D9346A4FCC4B78|LF=25|CR=0|BARE_LF=25|LONE_CR=0|BOM=NONE|MTIME=2026-12-11T09:44:26.8232122
LEDGER|r13_fprintf_empty2.m|BYTES=960|SHA256=ABF7030BB0A5E9BAC0FFE4C9E7B3D55DF6502BE21566FE91D9FAF9FDF3329CAB|LF=22|CR=0|BARE_LF=22|LONE_CR=0|BOM=NONE|MTIME=2026-12-11T09:47:43.6523920
LEDGER|r13_fprintf_empty_r13b.out.txt|BYTES=171|SHA256=0ED457FE9AB7D806915BC1BA57CC3468443F7B710F9BA3ED3FA7696352454A6E|LF=6|CR=0|BARE_LF=6|LONE_CR=0|BOM=NONE|MTIME=2026-12-11T09:47:02.0785947
LEDGER|r13_fprintf_empty_r13b.err.txt|BYTES=13|SHA256=C4FF187E0AA55AF93EB5133BBF308B48E839FC81A12C66AAB6771D091F7E35D5|LF=1|CR=0|BARE_LF=1|LONE_CR=0|BOM=NONE|MTIME=2026-12-11T09:47:02.8192758
LEDGER|r13_fprintf_empty2_r13b.out.txt|BYTES=273|SHA256=72A7F8D30B543DA76A9A0D307E76786FE114A4E3E497E63F6BCC60B6A0690CE0|LF=7|CR=0|BARE_LF=7|LONE_CR=0|BOM=NONE|MTIME=2026-12-11T09:48:08.8291421
LEDGER|r13_fprintf_empty2_r13b.err.txt|BYTES=13|SHA256=76B6DD172517C988637FD0FA604CC59A3F86DBF8D768CC2524AC9DEC7DD0A16A|LF=1|CR=0|BARE_LF=1|LONE_CR=0|BOM=NONE|MTIME=2026-12-11T09:48:09.7010123
LEDGER|tl_crossrun_A2_r13b.out.txt|BYTES=165|SHA256=AF5E31F367015F94B321FDE91A8B06A0C62C9801447A7ECE52A7CC31D6AB1E8B|LF=9|CR=0|BARE_LF=9|LONE_CR=0|BOM=NONE|MTIME=2026-12-11T09:47:04.0547887
LEDGER|tl_crossrun_A2_r13b.err.txt|BYTES=32|SHA256=E9472081897D4184D3013EEE6A64E749AC6992805738FEBCE963C2E9B29718F5|LF=2|CR=0|BARE_LF=2|LONE_CR=0|BOM=NONE|MTIME=2026-12-11T09:47:05.0105333
LEDGER|tl_crossrun_B2_r13b.out.txt|BYTES=228|SHA256=EFA6FA09B217FB5D227F6AA740F3C2DA79A798430D07561876D021E70FB05F77|LF=11|CR=0|BARE_LF=11|LONE_CR=0|BOM=NONE|MTIME=2026-12-11T09:47:06.0436469
LEDGER|tl_crossrun_B2_r13b.err.txt|BYTES=32|SHA256=B18337A6F253F100377875E93CE5AE2DA883D73AC830BB2A6F3614B919ADDFB6|LF=2|CR=0|BARE_LF=2|LONE_CR=0|BOM=NONE|MTIME=2026-12-11T09:47:07.0876142
LEDGER|tl_crossrun_C1_r13b.out.txt|BYTES=148|SHA256=3CFD90CEF2D54F3BCA9F0501F283E04A29A8F167DB37ADF203DF0F45D46CEFA1|LF=5|CR=0|BARE_LF=5|LONE_CR=0|BOM=NONE|MTIME=2026-12-11T09:47:08.1103947
LEDGER|tl_crossrun_C1_r13b.err.txt|BYTES=40|SHA256=36B9CE8FDE5715717476041BC6AA65B9EA44AC54ED60D1560D853F6D4F85A0DB|LF=2|CR=0|BARE_LF=2|LONE_CR=0|BOM=NONE|MTIME=2026-12-11T09:47:09.1652401
LEDGER|tl_crossrun_C2b_r13b.out.txt|BYTES=64|SHA256=3AF013E4FB90AF80078EFACADCE21043015075CECCBB3BC76E48CF25BA70E49F|LF=3|CR=0|BARE_LF=3|LONE_CR=0|BOM=NONE|MTIME=2026-12-11T09:47:10.2005815
LEDGER|tl_crossrun_C2b_r13b.err.txt|BYTES=13|SHA256=CA3808285DA35C703168A380A59403D14DA27F33383B2CCDD037658F8EF65826|LF=1|CR=0|BARE_LF=1|LONE_CR=0|BOM=NONE|MTIME=2026-12-11T09:47:10.9771441
LEDGER|report-warnings-derived-r13.txt|BYTES=127|SHA256=221EF58B5545DE38681C9B1F98C6E32D5D0730BC93444CF076C9CCEBB1ADCA41|LF=5|CR=5|BARE_LF=0|LONE_CR=0|BOM=NONE|MTIME=2026-12-11T09:49:55.7098727
LEDGER|report-warnings-derived-r13b.txt|BYTES=127|SHA256=221EF58B5545DE38681C9B1F98C6E32D5D0730BC93444CF076C9CCEBB1ADCA41|LF=5|CR=5|BARE_LF=0|LONE_CR=0|BOM=NONE|MTIME=2026-12-11T09:50:21.5821711
```

ML 真值侧（路径相对 `docs\review\2026-12-11-l5-field-assign-autocreate\raw\`）：

```
LEDGER|ml_fprintf_empty.m|BYTES=862|SHA256=E1CAB17121EB37A4C42F0673D0747B2B325AB119DDEA0C1FD8D3AEEF2127B6D0|LF=24|CR=0|BARE_LF=24|LONE_CR=0|BOM=NONE|MTIME=2026-12-11T09:45:31.6687073
LEDGER|ml_fprintf_empty2.m|BYTES=790|SHA256=3EA28704FD16BB2A782F15315BBF4F8EA03884907B60ACC0D2C4D2BE4E26842E|LF=20|CR=0|BARE_LF=20|LONE_CR=0|BOM=NONE|MTIME=2026-12-11T09:47:44.8667502
LEDGER|ml_fprintf_empty2.out.txt|BYTES=193|SHA256=50B85F1449DFEF9A0E30FA2969B1E03B0A9817D4C76640098D9E8D7411FC4535|LF=7|CR=7|BARE_LF=0|LONE_CR=0|BOM=NONE|MTIME=2026-12-11T09:48:23.5013976
LEDGER|ml_fprintf_empty2.err.txt|BYTES=0|SHA256=E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855|LF=0|CR=0|BARE_LF=0|LONE_CR=0|BOM=NONE|MTIME=2026-12-11T09:48:11.6816150
```

转录件与工具脚本（路径相对 `docs\review\2026-12-11-l2-l7-lastwarn-wire\r13\`）：

```
LEDGER|RUN1-PROBE-LINES.txt|BYTES=3517|SHA256=B87B5CD2B58DB00FFA5522E9E6ABEEF35DBE8B3DC9C6614EE5C554F04A7FD167|LF=28|CR=0|BARE_LF=28|LONE_CR=0|BOM=NONE|MTIME=2026-12-11T09:52:53.5415718
LEDGER|r13_verify_run1.ps1|BYTES=2305|SHA256=FE75E7359C5353DF7A5AC52A400369090ABCBF434403873D05D4EDA7B166421A|LF=43|CR=0|BARE_LF=43|LONE_CR=0|BOM=NONE|MTIME=2026-12-11T09:53:01.9331176
LEDGER|r13_ledger.ps1|BYTES=2662|SHA256=84CB2352E705DFD5C2BBFB60C419E250C9BF5932AE47E38D1160462692A06549|LF=53|CR=0|BARE_LF=53|LONE_CR=0|BOM=NONE|MTIME=2026-12-11T09:53:33.2354301
```

`RUN1-PROBE-LINES.txt` 的「行数口径」：**28 行**（= 16 行 `#` 说明头 + 12 行 `PROBE|`），LF=28、CR=0、无 BOM，故此件 LF 数即行数且 `LONE_CR=0` 成立。
**本报告自身的台账无法写进本报告**（自引用会改自身 sha）。本文件定版值由 `r13_ledger.ps1` 在保存后立即采集，并在给 Leader 的回执消息里给出 `BYTES / SHA256 / LF / CR / BOM / mtime`，可随时用 `Get-FileHash` 复核。

> **口径提醒（Leader 07:27）**：`BARE_LF = LF − CR` 只在 `LONE_CR = 0` 时成立。本表里 `report-warnings-derived-*.txt` 与 `ml_fprintf_empty2.out.txt` 都是 **CRLF 件**（LF=CR=5/7、BARE_LF=0、LONE_CR=0），因此**不能**把「LF 数」当「独立行数」直接搬用；它们的「行数」等于 CR 数。

---

## 3. 风险与阻塞

1. **越界观察 A（移交 L3，未关闭）**：TL `fprintf` 拒收 0×0 char 作为 `%s` 实参（`RunMat:fprintf:InvalidFormat`），ML 接受并输出空串。证据见 §2.6。影响面：任何把 `lastwarn()` / `strtrim` / 空 char 结果直接交给 `%s` 的用户脚本，在 TL 上会 abort 而在 ML 上不会。
2. **越界观察 B（移交 L3，未关闭）**：TL 里字面量 `''` 是 **1×0** char，ML 是 **0×0** char（`U1` vs `ML U1`）。这条与 r13 的 lastwarn 空值（0×0，正确）并存，两处形态不一致。
3. **越界观察 C（只记录）**：`warning('query','last')` 在 TL 返回 `state=[last]`。**没有** ML 同格真值，故不定性。
4. **观察 D（只记录）**：TL 的 `e.message` 在 `U5` 里 `mlen=1`（`numel` 为 1，疑为 1×1 string 而非 char），而 ML 的 `e.message` 是 char。本轮未做专项取证，不作结论。
5. **取证缺陷（如实登记）**：首跑驱动 stdout 未落盘，`PROBE|` 行只能以转录件形式提交（已用磁盘重算 48 个数字自校验 12/12 MATCH，强度可接受但低于捕获）。后续轮次驱动必须把 stdout 重定向落盘。
6. **派生规则敏感性**：判据 7 的 MSGLINE 期望值口径是「文本 + 一个 `\n`」，与「文本裸串」差一个字节即 sha 全变。这条已写进本报告，避免下轮重复踩。
7. **F: 盘并发写**：Leader 09:41 通报的 16,537,357,280 B 复制到 `F:\d-offload\` 在本轮采样窗口内未造成超时；若后续重跑出现 `exit 124`，按「超时 + 当时有并发写 F:」登记，两组并存。

---

## 4. 结论

**GO-WITH-RISK** —— r13 的 8 条判据在同一锚 `DC623D4C…8D4DA1` 上**8/8 全部 PASS**（含 lastwarn 返回对位次、返回类型、空记录 0×0 形态、抑制仍记录、升级为错误不记录、query 不回退、report-warnings 派生件逐字节不变、warning 产生面零回归），r13 接线修复可以收单；风险在于本轮**同时**暴露了 3–4 条 L3 侧差异（尤以 `fprintf` 收 0×0 char 一条最可能影响用户脚本），它们不在本单判据内、未修复、需另立单项交 L3 负责人。

---

## 覆盖了什么 / 没覆盖什么

**覆盖了什么**
- 同一锚上 12 次调用、8 条判据逐条判定（判据期望预注册于 `R13-LASTWARN-BASELINE-TABLE.txt`，mtime 早于运行）
- `lastwarn` 的 7 个 gate 格（N1–N4、B1、B2、A1、A2）与 7 个语义格（P1–P7）
- 空记录形态的原始四件（class/1×2 size/numel/ischar）
- `report-warnings` 派生件的逐字节还原（127 B / `221EF58B…ADCA41`）
- A1/A2 的 `EXIT=1` + identifier 不变 + message 行 sha 不变（含派生口径订正）
- warning 产生面跨锚逐字节零回归（`tl_warn_only` / `tl_warn_edge`）
- 三态 A/B/C：判别版 A2（不夹调用）、B2（复现 confound）、C1→C2b（跨进程只观测）
- C2 首跑 abort 的归因链：TL 最小复现 + ML R2026a 真值同格对照
- 全部件的七元台账与 `LONE_CR=0` 断言

**没覆盖什么**
- `warning('query','last')` 的 `state` 取值语义（无 ML 同格真值）
- MATLAB 侧 `run()` 边界是否也不清空 lastwarn（本轮只测了 TL，ML 侧未做同格 ⇒ 等价性属「推断·未证」）
- `e.message` 在 TL 的类型（string vs char）专项取证
- 0×0 char 进 `%s` 这条 L3 缺口的行级定位与修复（属 L3，未做）
- `imnoise` / poisson 等其他 L7 面（与本单无关，未触碰）
- 跨机器 / 跨 MATLAB 版本 / 跨 locale 的独立性第二观测点（本轮仍 n=1，只证可重复性）
- 桌面 / MCP 三端上的同类行为（未涉及）

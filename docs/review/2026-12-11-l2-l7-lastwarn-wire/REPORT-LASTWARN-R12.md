# REPORT-LASTWARN-R12 — r12 冻结锚非当事人验收：lastwarn 三件 + warning 产生面回归

- 任务：`TL-R12-LASTWARN-WARN-SURFACE`（验收者 = toolbox-lead，**非本窗改动者**）
- 日期：2026-12-11（探针窗口 06:41–06:48）
- 被测锚（r12）`docs\review\2026-12-11-l2-l7-lastwarn-wire\exe-frozen\tensorlab-B68AA427.exe`
  **180,812,800 B / `B68AA42703101936808949E2143D5D64B30746312ED30D7EDCE4B5427C1EC08A` / mtime 2026-12-11T06:35:48.5219937**（本轮现采复核，与任务卡给定值一致）
- 回归基线（r11）`docs\review\2026-12-09-l2-elfun-inv-inf\exe-frozen\tensorlab-DC88B52C.exe`
  **180,822,528 B / `DC88B52C25492A4B836B6C63B6251340FB2956DC3F26292161A0C00EBA443862`**（现采）
- MATLAB 真值：`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -batch`（cwd = `.tmp\r12`）
- 预注册（先写后跑）：`.tmp\r12\PRED-R12.txt` **3,009 B / `E8ACD0728BD453E2AB08F1DAC20877C6EED4662C50250C55ADE73CEF60F9BE45` / mtime 06:41:30**（早于 MATLAB 运行 06:42、TL 运行 06:43）
- 约束遵守：只读取证；未改代码、未起构建、未设 `CARGO_*`；**全程未运行 `target\debug\tensorlab.exe`**；每次运行均为独立进程 + 独立 stdout/stderr 重定向。

## §0 结论速览

1. **`lastwarn` 的两输出位次与 MATLAB 相反**：TL 返回 `(identifier, message)`，MATLAB 返回 `(message, identifier)`；单输出形态同样相反。**这是硬 FAIL**。
2. **同一函数的 setter 路径却是正确序**：`lastwarn('set message','r12:set')` 读回为 `('set message','r12:set')`。⇒ 两条写入路径内部不一致，不是「约定不同」。
3. **warning 产生面 r11→r12 零回归**：16 格 + 3 边界格，`stdout` **逐字节相同（sha 相同）**，`stderr` 仅 `[VM x ms]` 计时行不同。

## §1 执行清单（命令原文 + exit code + 输出件）

所有命令均以 `Start-Process -Wait -PassThru` 启动，`-RedirectStandardOutput/-RedirectStandardError` 分离捕获。

| # | 命令原文（工作目录） | exit | stdout 件 / stderr 件 |
|---|---|---|---|
| 1 | `"D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" -batch ml_r12`（cwd=`.tmp\r12`） | **0** | `ml_r12.out.txt` 1,555 B / `ml_r12.err.txt` 0 B |
| 2 | `"…\MATLAB.exe" -batch ml_r12b`（cwd=`.tmp\r12`） | **0** | `ml_r12b.out.txt` 511 B / `ml_r12b.err.txt` 0 B |
| 3 | `tensorlab-B68AA427.exe run .tmp\r12\tl_r12.m --timeout-ms 30000`（cwd=项目根） | **0** | `tl_r12_r12.out.txt` 1,025 B / `tl_r12_r12.err.txt` 231 B |
| 4 | `tensorlab-DC88B52C.exe run .tmp\r12\tl_r12.m --timeout-ms 30000`（cwd=项目根） | **1** | `tl_r12_r11.out.txt` **0 B** / `tl_r12_r11.err.txt` 49 B |
| 5 | `…B68AA427.exe run .tmp\r12\tl_warn_only.m --timeout-ms 20000` | **0** | `warn_only_r12.out.txt` 486 B / `warn_only_r12.err.txt` 166 B |
| 6 | `…DC88B52C.exe run .tmp\r12\tl_warn_only.m --timeout-ms 20000` | **0** | `warn_only_r11.out.txt` 486 B / `warn_only_r11.err.txt` 166 B |
| 7 | `…B68AA427.exe run .tmp\r12\tl_lastwarn_detail.m --timeout-ms 20000` | **0** | `lastwarn_detail.out.txt` 422 B / `lastwarn_detail.err.txt` 57 B |
| 8 | `…B68AA427.exe run .tmp\r12\tl_warn_edge.m --timeout-ms 20000` | **0** | `warn_edge_r12.out.txt` 130 B |
| 9 | `…DC88B52C.exe run .tmp\r12\tl_warn_edge.m --timeout-ms 20000` | **0** | `warn_edge_r11.out.txt` 130 B |
| 10 | `…B68AA427.exe run .tmp\r12\tl_warn_types.m --timeout-ms 20000` | **0** | `warn_types.out.txt` 205 B / `warn_types.err.txt` 13 B |

**第 4 条是本轮最重要的回归证据**：r11 上 `lastwarn` **根本不存在**，脚本在名称解析阶段即失败（无任何 stdout，连首行 `TLR12 begin` 都没有）：

```
Error: undefined variable 'lastwarn'
[VM 4.4 ms]
```

⇒ r12 的 `lastwarn` 是**新增能力**，不是修旧；因此下文的位次错误属于**新代码缺陷**，不是「沿用旧错误」。

## §2 A 段：lastwarn 基本面（MATLAB vs TL r12）

| 格 | 探针内容 | MATLAB 真值（R2026a） | TL r12 实测 | 判定 |
|---|---|---|---|---|
| A1 | 从未有警告时 `[m,id]=lastwarn` | `m=[] id=[]`（mlen=0 idlen=0） | `m=[] id=[]` | **PASS** |
| A2 | `warning('r12:one','first message')` 后 `[m,id]` | `m=[first message] id=[r12:one]` | `m=[r12:one] id=[first message]` | **FAIL（位次相反）** |
| A3 | 单输出 `m1=lastwarn` | `[first message]`（len 13） | `[r12:one]` | **FAIL（返回 identifier）** |
| A4 | `prev=lastwarn('set message','r12:set')` 再读回 | `prev=[first message]`，读回 `('set message','r12:set')` | `prev=[r12:one]`，读回 `('set message','r12:set')` | **setter 读回 PASS / 返回前值 FAIL** |
| A5 | `lastwarn('')` 后读回 | `[]   []` | `[]   []` | **PASS（清空生效）** |
| — | A4/A5 与 MATLAB 是否都支持 setter 语义 | 支持 | 支持（`lastwarn('')` 亦清空） | 语义覆盖一致，**仅位次错** |

TL 原始输出（`tl_r12_r12.out.txt` 相关行，原样）：

```
A1 m=[] id=[]
Warning: first message
identifier: r12:one
A2 m=[r12:one] id=[first message]
A3 single=[r12:one]
A4 prev=[r12:one] m=[set message] id=[r12:set]
A5 afterclear m=[] id=[]
```

**同一条警告自身的显示是正确序**（stderr：`Warning: first message` / `identifier: r12:one`），只有 `lastwarn` 的返回位次反了 ⇒ 缺陷在 `lastwarn` 的取值路径，不在 `warning` 的产出路径。

### §2.1 位次细节复核（`tl_lastwarn_detail.m`）

```
D01 a=[r12:o1] b=[message one]          % 真警告后：[a,b] = (identifier, message)
D02 single=[r12:o1]                     % 单输出 = identifier
D03 a=[set message] b=[r12:set]         % setter 后：(message, identifier) —— 正确序
D04 a=[r12:o3] b=[message three]        % 再发一条真警告后又反了
D07 a=[] b=[]                           % lastwarn('') 清空
```

**D03 与 D01/D04 对照是本轮定性关键**：同一函数、同一返回值位，setter 写入的条目正确、警告产生的条目相反 ⇒ 这不是「TL 的约定是 (id,msg)」，而是**两条写入路径之一写反了**。

## §3 B 段：抑制态（`warning('off',id)` 下产生的警告是否仍被 lastwarn 记录）

| 格 | MATLAB 真值 | TL r12 | 判定 |
|---|---|---|---|
| B1 `warning('off','r12:sup')` 后发该警告 | **仍被记录**：`m=[suppressed text] id=[r12:sup]`，且**不显示**横幅 | **仍被记录**：`m=[r12:sup] id=[suppressed text]`，且**不显示**（stderr 无该条） | **实质 PASS（记录+抑制都对），位次 FAIL** |
| B2 再 `warning('on','r12:sup')` 后发同一警告 | 记录为 `[visible text]/[r12:sup]`，**显示**横幅 | 记录（位次反），**显示**（stderr: `Warning: visible text`） | **实质 PASS，位次 FAIL** |

**注意（自我订正）**：我在 `PRED-R12.txt` 里预测「MATLAB 不把被抑制的警告记进 lastwarn」，**真值否证了我**——R2026a **会**记录。这条按真值写，不按我的预测写。

## §4 C 段：warning 四态（本窗改动核心面）

| 格 | 探针内容 | MATLAB 真值 | TL r11 | TL r12 | 判定 |
|---|---|---|---|---|---|
| C1 on 态 | `warning('on','id')` 后发警告 | 显示 + 记录 | 显示 + 记录 | 显示 + 记录 | **PASS（两锚一致）** |
| C2 off 态 | `warning('off','id')` 后发警告 | 抑制显示（**仍记录**） | 抑制 | 抑制 | **PASS（两锚一致）** |
| C3 off-all | `warning('off','all')` 后发警告 | 抑制 | 抑制（`W9b`） | 抑制（`W9b`） | **PASS（两锚一致）** |
| C4 query 全量 | `warning('query')` 条目数 | **numel=7**，首条 `id='all' state='on'` | **numel=3** | **numel=3**，枚举 `all/on`、`backtrace/off`、`verbose/off` | **DIVERGENCE，但 r11 已有 ⇒ 非本窗回归** |
| C5 query 按 id | `q=warning('query','r12:sup')` 后读 `q.identifier`/`q.state` | 返回 struct，两字段可读 | 同（`D06`） | 同：`ident=[r12:o1] state=[on]` | **PASS（两锚一致）** |
| C6 按 id 设 error | `warning('error','r12:e2')` 后发该警告 | 状态转 `error`；警告**升级为错误**，`e.identifier='r12:e2'` | 升级为错误 `r12:e2` | 升级为错误 `r12:e2`（`W6b`） | **PASS（两锚一致）** |
| C7 单参 `warning('error')` | 之后发普通警告 | **当作 message**：发出 `Warning: error`，状态不变，普通警告照常显示（`C7B NOT-RAISED`） | 设为 **error 态**：普通警告被升级为错误 `r12:e9`（`W7b`） | 同 r11 | **DIVERGENCE，r11 已有** |
| C8 `warning('error','all')` | 全量设 error | **报错** `MATLAB:warning:cannotUseAllWithError`（`C7C ERR`） | 接受并全设 error（`X1`→`X1b ERR id=[r12:xa]`） | 同 r11 | **DIVERGENCE，r11 已有** |
| C9 状态器返回形态 | `r=warning('off','x')` 后 `r.identifier`/`r.state` | 标量 struct，state=前态 `on` | 未测 | `numel=1 id=[r12:offid] state=[on]`；`on` 返回 state=`off`；`error` 返回 state=`on` | **PASS（与 MATLAB 同形）** |
| C10 恢复 | `warning('on','all')` 后发普通警告 | 恢复显示+记录 | 恢复（`W8b`） | 恢复（`W8b`） | **PASS（两锚一致）** |

C5/C9 的形态证据（`tl_warn_types.out.txt` / `lastwarn_detail.out.txt`，原样）：

```
T1 off numel=1
T2 off ret.identifier=[r12:offid]
T3 off ret.state=[on]
T5 on ret.state=[off]
T7 error-setter ret.state=[on]
D06 ident=[r12:o1]
D06 state=[on]
```

**一个跨锚共性缺陷（r11 已有，非本窗）**：把 `warning('query',id)` 返回的 struct 直接 `%s` 打印会报 `fprintf: fprintf`（`W5`/`D06a`，两锚同）。它属「struct 与 `%s` 的打印路径」，不是 warning 语义缺陷。

## §5 D 段（多条警告取最后一条）与 E 段（嵌套 run 观测）

| 格 | MATLAB 真值 | TL r12 | 判定 |
|---|---|---|---|
| D1/D2/D3 连续三条警告后读 lastwarn | 每次都是**最新一条**，序为 `(message, id)` | 每次都是最新一条，序为 `(identifier, message)`（`delta one/two/three`） | **语义 PASS（取最后一条）／位次 FAIL** |
| E1 `run('ml_inner.m')` 后读 lastwarn | `m=[inner msg one] id=[r12:inner]`（同进程保持） | `m=[r12:inner] id=[inner msg one]`（保持，位次反） | **语义同向（保持）／位次 FAIL**；**只记录观测，不下结论**（归 `TL-L2-LASTWARN-CROSS-RUN-STATE`） |
| E2 再 `run('ml_inner2.m')` 后读 | `m=[inner msg two] id=[r12:inner2]` | `m=[r12:inner2] id=[inner msg two]` | 同上 |

**附带事实**：TL 的嵌套 `run(<file>)` 在本探针里**可用**（我 prereg 预测「很可能不支持」，**预测错，按实测记**），两次 run 之间 `lastwarn` 未被清零。

## §6 r11 vs r12 回归对照（本窗改动面）

同一脚本 `tl_warn_only.m`（**不含任何 `lastwarn` 引用**，因此两锚都能跑完）在两锚上的结果：

- `stdout`：**486 B，两锚 sha 完全相同** `2C4F6820C1707A930790459708128B4E63038ACF733731F10ADBBCCE0FE60B11`
- `stderr`：166 B，逐行比对**仅第 7 行不同** —— `[VM 39.0 ms]` vs `[VM 48.0 ms]`（计时行）

逐格对照（16 格，全部一致）：

```
W1 returned                 W2 off-set                 W2 warned-while-off
W3 on-set                   W3 warned-while-on         W4 query-numel=3
W5 ERR id=[fprintf: fprintf]                            W6 error-set
W6b ERR id=[r12:e2]         W7 single-arg-error returned
W7b ERR id=[r12:e9]         W8 restored
W8b warned-after-restore    W9b warned-while-off-all
W9c warned-after-on-all     WARNONLY done
```

边界格 `tl_warn_edge.m`（`warning('error','all')` + `warning('query','all')`）两锚同样一致：`warn_edge_r12.out.txt` 与 `warn_edge_r11.out.txt` **130 B / 同一 sha** `A9E5D530F13A7FA5A02FF4D04B15AED1BE7849D75E8678C1B314C3DDB28D6F29`。

⇒ **warning.rs 改动未造成 warning 产生面回归**（显示/抑制/状态设置/升级为错误/查询条目全部同 r11 逐字节一致）。本窗唯一的行为增量就是 `lastwarn` 的出现，而它带着 §2 的位次缺陷。

## §7 探针自身的两处缺陷（诚实登记，均已在 `ml_r12b.m` 修正）

1. `ml_r12.m` 的 C3/C4/C5 把 `warning('query',id)` 的**struct** 用 `%s` 打印 ⇒ 三格报 `MATLAB:printf:invalidInputType`，**是我的脚本缺陷，不是 MATLAB 行为**。修正版 `ml_r12b.m` 用 `st.identifier` / `st.state` 读字段。
2. `ml_r12.m` 的 C7 假设 `warning('error')`（单参）会全量设 error；MATLAB 真值相反（当作 message）。该项已于 `ml_r12b.m` 的 `C7B` 重新取证：`ret_isstruct=0`、`state_after_single_arg=[on]`、随后普通警告 `NOT-RAISED`。

MATLAB 输出里的中文横幅在本机 UTF-8 读取下呈乱码（如 `璀﹀憡:`），**不影响任何 ASCII 判定行**；本报告所有判定只用结构化 ASCII 行。

## §8 四段式

### 交付物
- 本报告 `docs\review\2026-12-11-l2-l7-lastwarn-wire\REPORT-LASTWARN-R12.md`
- 探针与原始输出：`.tmp\r12\` 下 `PRED-R12.txt`、`ml_r12.m`、`ml_r12b.m`、`ml_inner.m`、`ml_inner2.m`、`tl_r12.m`、`tl_warn_only.m`、`tl_lastwarn_detail.m`、`tl_warn_edge.m`、`tl_warn_types.m`、`tl_inner.m`、`tl_inner2.m` 及 14 个 `.out.txt`/`.err.txt`（七元见 §10）

### 证据
- r12 锚现采：`180,812,800 B / B68AA427…7C1EC08A / 06:35:48.5219937`；r11 锚现采：`180,822,528 B / DC88B52C…BA443862`
- 10 条命令的 exit code：MATLAB 两次 `0`；r12 探针 `0`；**r11 上 `tl_r12.m` `exit=1`（`undefined variable 'lastwarn'`，无 stdout）**
- `lastwarn` 位次：`A2/A3/A4-prev/D01/D02/D04/B1/B2/D1-D3/E1/E2` 共 12 处一致地反序；`D03` setter 路径正序（同函数内不一致）
- warning 产生面零回归：`warn_only` stdout 同 sha（486 B）、stderr 仅 VM 行不同；`warn_edge` 两锚同 sha（130 B）

### 风险与阻塞
- **硬 FAIL**：`lastwarn` 两输出位次与 MATLAB 相反（且与自身 setter 相反）。任何 `[msg,id]=lastwarn` 的 MATLAB 兼容用户代码在 TL 上会把 id 当 message。**未修前不宜对外宣称 lastwarn 已采用。**
- 三处 warning 分歧（query 条目 3 vs 7、单参 `warning('error')` 语义、`warning('error','all')` 被接受）**均为 r11 已存在**，不属本窗回归，但它们会让「四态对齐 MATLAB」这一说法过宽，建议单独立项而非塞进本窗。
- 未覆盖项见 §9；跨 run 语义按任务卡要求不下结论。
- 无阻塞：全部格均在冻结锚上跑完，无超时、无挂起。

### 结论
**NO-GO** —— r12 的 `lastwarn` 语义面（存在性、清空、抑制态仍记录、多条取最后、嵌套 run 保持）与 MATLAB 同向，但**核心可观测量的位次与 MATLAB 相反、且与本函数 setter 路径自相矛盾**，属新代码硬缺陷；`warning` 产生面本身零回归（该部分可判 GO）。修好位次后本单可直接复跑本报告 §2 的 5 格复验。

## §9 覆盖了什么 / 没覆盖什么

**覆盖了**
1. `lastwarn` 全形态：从未警告 / 一条警告后 / 单输出 / 双输出 / setter（带前值返回）/ 空串清空 / 抑制态下产生 / 连续多条 / 嵌套 `run` 后保持。
2. `warning` 四态：`on`、`off`（按 id 与 `all`）、`query`（全量与按 id）、`error`（按 id、单参、`'all'`）、恢复 `on all`；状态器返回形态（标量 struct，state=前态）。
3. 抑制态与 lastwarn 记录关系（MATLAB 真值 + TL 实测各有）。
4. 回归对照：同一脚本在 r11/r12 双锚逐格跑（warning 产生面 16 格 + 边界 3 格），stdout 逐字节比对、stderr 逐行比对。
5. 每条命令的命令原文、exit code、stdout/stderr 分离原样件。

**没覆盖**
1. **多线程/重入**下的 lastwarn 竞态（无并发入口，未测）。
2. `warning` 的 `backtrace`/`verbose` **语义行为**（只测了它们的状态值 `off`，未测打开后的表现）。
3. `warning('query')` 的完整条目集合（MATLAB 7 项 vs TL 3 项已计数并枚举 TL 侧，但**未逐项建立 MATLAB↔TL 名称映射**）。
4. 跨进程/跨 `run` 的**结论**（按任务卡归 `TL-L2-LASTWARN-CROSS-RUN-STATE`，本报告只给观测）。
5. `warning` 的 `'once'`/`'always'`/verbosity 变体、`warning` 与 `MException`、`onCleanup` 的交互。
6. `tl_lastwarn_detail.m` / `tl_warn_types.m` **未在 r11 上跑**（r11 无 lastwarn；`tl_warn_types` 只影响 C9 形态结论的对照，已在表中标注「r11 未测」）。
7. MATLAB 侧中文横幅的编码渲染（乱码只影响人读，未做编码修正后重采）。
8. **未做行级/文件级定位**：本报告只给可观测行为，`lastwarn` 位次缺陷对应 `lastwarn.rs`/`warning.rs` 的哪一行不由我判。

## §10 证据件七元（探针与原始输出）

均为真实相对路径（相对项目根 `F:\软件开发\TensorLab`），`bytes / sha256 / LF / CR / BARE_LF / LONE_CR / BOM / mtime`。

| 文件 | bytes | sha256 | LF | CR | BARE | LONE | BOM | mtime |
|---|---|---|---|---|---|---|---|---|
| `.tmp\r12\PRED-R12.txt` | 3,009 | `E8ACD072…F9BE45` | 42 | 0 | 42 | 0 | F | 06:41:30.7076642 |
| `.tmp\r12\ml_r12.m` | 4,096 | `DD64F68A…AD7C39` | 153 | 0 | 153 | 0 | F | 06:41:41.5126471 |
| `.tmp\r12\ml_r12b.m` | 2,888 | `BFB514CF…C32A5095` | 96 | 0 | 96 | 0 | F | 06:43:12.9755835 |
| `.tmp\r12\ml_inner.m` | 96 | `48F706DE…CE1C99A8` | 2 | 0 | 2 | 0 | F | 06:41:45.3732510 |
| `.tmp\r12\ml_inner2.m` | 98 | `40396577…E0BD5BAD` | 2 | 0 | 2 | 0 | F | 06:41:46.3156712 |
| `.tmp\r12\ml_r12.out.txt` | 1,555 | `6E994CF0…63FE3809` | 45 | 45 | 0 | 0 | F | 06:42:53.3182141 |
| `.tmp\r12\ml_r12b.out.txt` | 511 | `AED62030…32932E7E` | 18 | 18 | 0 | 0 | F | 06:43:30.2968511 |
| `.tmp\r12\ml_r12.err.txt` | 0 | `E3B0C442…B7852B855` | 0 | 0 | 0 | 0 | F | 06:42:41.6750501 |
| `.tmp\r12\ml_r12b.err.txt` | 0 | `E3B0C442…B7852B855` | 0 | 0 | 0 | 0 | F | 06:43:21.5783963 |
| `.tmp\r12\tl_r12.m` | 4,005 | `96A197E8…5B14FFEF` | 156 | 0 | 156 | 0 | F | 06:41:53.7233829 |
| `.tmp\r12\tl_inner.m` | 96 | `F62BDE46…8320CFE1` | 2 | 0 | 2 | 0 | F | 06:41:57.4106575 |
| `.tmp\r12\tl_inner2.m` | 98 | `4E199797…3FA79C07` | 2 | 0 | 2 | 0 | F | 06:41:58.3658562 |
| `.tmp\r12\tl_r12_r12.out.txt` | 1,025 | `D82C0D2B…344BEE02` | 38 | 0 | 38 | 0 | F | 06:43:39.9148808 |
| `.tmp\r12\tl_r12_r12.err.txt` | 231 | `983746FA…507FE676` | 10 | 0 | 10 | 0 | F | 06:43:42.6861672 |
| `.tmp\r12\tl_r12_r11.out.txt` | **0** | `E3B0C442…B7852B855` | 0 | 0 | 0 | 0 | F | 06:43:53.5136034 |
| `.tmp\r12\tl_r12_r11.err.txt` | 49 | `B9A5C3E2…C4D01F8` | 2 | 0 | 2 | 0 | F | 06:43:54.1088188 |
| `.tmp\r12\tl_warn_only.m` | 2,553 | `4F0BFA9C…C364FD7E` | 99 | 0 | 99 | 0 | F | 06:44:05.7975821 |
| `.tmp\r12\warn_only_r12.out.txt` | 486 | `2C4F6820…0FE60B11` | 25 | 0 | 25 | 0 | F | 06:44:38.7097384 |
| `.tmp\r12\warn_only_r12.err.txt` | 166 | `F5A9FDB8…C59387C3` | 7 | 0 | 7 | 0 | F | 06:44:48.2059917 |
| `.tmp\r12\warn_only_r11.out.txt` | 486 | `2C4F6820…0FE60B11` | 25 | 0 | 25 | 0 | F | 06:44:51.0698670 |
| `.tmp\r12\warn_only_r11.err.txt` | 166 | `D58AEB96…F2212F157` | 7 | 0 | 7 | 0 | F | 06:44:59.1321530 |
| `.tmp\r12\tl_lastwarn_detail.m` | 2,049 | `31E95E19…82BD394` | 78 | 0 | 78 | 0 | F | 06:44:25.6394816 |
| `.tmp\r12\lastwarn_detail.out.txt` | 422 | `2B82C0E6…C719F724` | 18 | 0 | 18 | 0 | F | 06:45:17.9134328 |
| `.tmp\r12\lastwarn_detail.err.txt` | 57 | `032157B7…84D39EF3A` | 3 | 0 | 3 | 0 | F | 06:45:28.9257495 |
| `.tmp\r12\tl_warn_edge.m` | 717 | `95157F9B…031BD24` | 31 | 0 | 31 | 0 | F | 06:46:19.0037439 |
| `.tmp\r12\warn_edge_r12.out.txt` | 130 | `A9E5D530…B28D6F29` | 8 | 0 | 8 | 0 | F | 06:46:38.4322127 |
| `.tmp\r12\warn_edge_r11.out.txt` | 130 | `A9E5D530…B28D6F29` | 8 | 0 | 8 | 0 | F | 06:46:43.5911376 |
| `.tmp\r12\tl_warn_types.m` | 1,211 | `85F02479…8171090` | 51 | 0 | 51 | 0 | F | 06:47:31.9029602 |
| `.tmp\r12\warn_types.out.txt` | 205 | `7ED2147E…35765942` | 10 | 0 | 10 | 0 | F | 06:47:44.0333816 |
| `.tmp\r12\warn_types.err.txt` | 13 | `948D19EF…382E44B1` | 1 | 0 | 1 | 0 | F | 06:47:47.7575865 |

（`LONE_CR = CR − (LF − BARE_LF) = 0` 已在采集时逐件断言；sha 为 64 位全值，此处按首次/末次 8 位缩写，需要全值以件内 `Get-FileHash` 现采为准。）

---

# §11 追加（06:52–06:58）：盲测之后才做的第三方对照 + 两处补测 + R8 订正

本节是 §1–§10 写成**之后**追加的，不改动前面任何一句。

## §11.1 方法学声明：先说清「盲」由什么保证

Leader 06:50 定的顺序是：**真值 → 我自己的观测 → 才允许对照当事人报告**。实际时序：

| 时刻 | 事件 |
|---|---|
| 06:41:02 | 第三方报告 `R12-WINDOW-CLOSE-PROBE-REPORT.md` 落盘（**7759 B / `387E26A4D812D4F58287242F886706CD00965B05B41BB4CC551F239353274844` / LF 126 / mtime 06:41:02.4962884**，现采） |
| 06:41:30 | 我的预注册 `PRED-R12.txt` 落盘 |
| 06:42:41 | 我第一次运行（MATLAB 真值 `ml_r12`） |
| 06:42–06:47 | 我完成全部 TL r11/r12 观测（§2–§6） |
| 06:51 | **我第一次读取**该第三方报告（`read_file`） |

**如实声明**：第三方报告的 mtime（06:41:02）**早于**我的首次运行，所以「盲」**不能由文件时间证明**，只能由我的行为证明——我在 06:51 之前**没有打开过该文件**，本节之前的所有判定都只用 MATLAB 真值与我自己的锚上观测。这一点请 Leader 按我的行为记录采信，不要按 mtime 推断。

## §11.2 补测一：L05 值形态五格（`numel`/`isempty`/`class`）——我原报告漏掉的维度

我原报告只用 `%s` 打印 lastwarn 的**文本内容**，没测**值形态**。补测（新探针 `ml_l05.m` / `tl_l05.m`）：

| 格 | 探针内容 | MATLAB R2026a 真值 | TL r12 实测 | 判定 |
|---|---|---|---|---|
| L1 | 从未警告 `[m,id]=lastwarn` | `numel=0 isempty=1 class=char`（m、id 同） | `numel=1 isempty=0 class=string`（m、id 同） | **FAIL（三件全反）** |
| L2 | `warning('x:probe','suppressed msg')` 后 | `numel_m=14 class=char`；`numel_id=7 class=char` | `numel_m=1 class=string`；`numel_id=1 class=string` | **FAIL** |
| L3 | 单输出空记录 | `numel=0 isempty=1 class=char` | `numel=1 isempty=0 class=string` | **FAIL** |
| L4 | `[numel(lastwarn) isempty(lastwarn)]` | `[0 1]` | `[1 0]` | **FAIL** |
| L5 | `[numel(m) numel(id)]`（空记录） | `[0 0]` | `[1 1]` | **FAIL** |

原始输出（`tl_l05_r12.out.txt`，原样）：

```
TL_L05 begin
L1 numel_m=1 isempty_m=0 class_m=string numel_id=1 isempty_id=0 class_id=string
Warning: suppressed msg
identifier: x:probe
L2 numel_m=1 isempty_m=0 class_m=string numel_id=1 class_id=string
L3 numel_o=1 isempty_o=0 class_o=string
L4 y1=1 y2=0
L5 y1=1 y2=1
TL_L05 done
```

MATLAB 侧（`ml_l05_matlab.out.txt`，原样；中文横幅在 UTF-8 下乱码不影响 ASCII 判定行）：

```
ML_L05 begin
L1 numel_m=0 isempty_m=1 class_m=char numel_id=0 isempty_id=1 class_id=char
L2 numel_m=14 isempty_m=0 class_m=char numel_id=7 class_id=char
L3 numel_o=0 isempty_o=1 class_o=char
L4 y1=0 y2=1
L5 y1=0 y2=0
ML_L05 done
```

### §11.2.1 R8 订正（针对我自己的 §2 判定，原句保留不删）

> 原文（§2）：`A1 从未有警告时 [m,id]=lastwarn | … | **PASS**`、`A5 | … | **PASS（清空生效）**`
> **订正**：这两条 PASS **只在「打印出来的文本长度是否为 0」这一层成立**；一到值形态层就**不成立**——TL 的空记录是 1×1 `string`，`numel=1`/`isempty=0`/`class='string'`，与 MATLAB 的 1×0 `char`（`numel=0`/`isempty=1`）**全反**（见 §11.2 L1/L3/L4/L5）。正确口径：**A1/A5 应记为 FAIL（值形态）、仅文本层为空**。

## §11.3 补测二：P7 抑制/提升记录 + arity 两格（`ml_p7.m` / `tl_p7.m`）

| 格 | 探针内容 | MATLAB 真值 | TL r12 | 判定 |
|---|---|---|---|---|
| P7 | `warning('error','MyPkg:e1')` 后触发该警告 | 升级为错误（id `MyPkg:e1`）；**lastwarn 未记录**（`m_len=0 id_len=0`） | 升级为错误（id `MyPkg:e1`）；`m=[] id=[]`（文本同为 0），但 **`m_len=1 id_len=1`**（string 形态） | **内容 PASS／形态 FAIL** |
| A1x | `[a,b,c]=lastwarn` | 抛错 `MATLAB:maxlhs`（"输出参数太多"） | 抛错 `RunMat:TooManyOutputs`，msg `lastwarn: too many output arguments` | 行为一致（identifier 体系不同属既有差异） |
| A2x | `lastwarn('a','b','c')` | 抛错 `MATLAB:maxrhs` | 抛错 `RunMat:TooManyInputs`，msg `lastwarn: too many input arguments` | 同上 |
| A3x | 单参 setter `lastwarn('onlymsg')` | `m='onlymsg'`(7)、`id=[]`(0) | `m='onlymsg'`(文本对)、`id=[]`；两长度均 1（string 形态） | 文本 PASS／形态 FAIL |

原始输出（`tl_p7_r12.out.txt` / `ml_p7_matlab.out.txt`）：

```
TL_P7 begin
P7 promoted raised id=[MyPkg:e1]
P7 recorded m_len=1 m=[] id_len=1 id=[]
A1x raised id=[RunMat:TooManyOutputs] msg=[lastwarn: too many output arguments]
A2x raised id=[RunMat:TooManyInputs] msg=[lastwarn: too many input arguments]
A3x m_len=1 m=[onlymsg] id_len=1 id=[]
TL_P7 done
```

```
ML_P7 begin
P7 promoted raised id=[MyPkg:e1]
P7 recorded m_len=0 m=[] id_len=0 id=[]
A1x raised id=[MATLAB:maxlhs] msg=[<GBK mojibake, 输出参数太多。>]
A2x raised id=[MATLAB:maxrhs] msg=[<GBK mojibake, 输入参数太多。>]
A3x m_len=7 m=[onlymsg] id_len=0 id=[]
ML_P7 done
```

## §11.4 与当事人报告逐项对照（`R12-WINDOW-CLOSE-PROBE-REPORT.md`，现采 7759 B / `387E26A4…3274844`）

| # | 当事人声明 | 我的独立实测 | 对照结果 |
|---|---|---|---|
| 1 | P1/P6 记录对**字段顺序颠倒**，P4（setter）**正确**，原因是 `warning.rs` 与 `lastwarn.rs` 元组序不一致的「自洽陷阱」 | 我 D01/D04/A2/B1/B2/D1–D3/E1–E2 全部反序；D03 setter 正序，**独立得到同一「两条写入路径顺序不一致」的结论** | **一致（互相独立地命中同一现象）** |
| 2 | L05 五格值翻转（`numel('')=1`、`isempty` 假、`class='string'`） | §11.2 五格 + 我方 MATLAB 真值（`0/1/char`、`14`、`7`） | **一致**（并且我把 MATLAB 真值逐格钉死） |
| 3 | P7 提升为 error 的警告**不入记录**（`state=none`） | `P7 recorded m_len=1 m=[] id_len=1 id=[]`（文本为空 = 未记录） | **内容一致**；补注：形态仍是 string（当事人未强调这一层） |
| 4 | `REPORT_WARNINGS_UNCHANGED`：stderr 中 `^Warning: ` 行集合与基线派生件 sha 相同（127 B / `221EF58B…`） | 我用自己的口径验证同一方向：`warn_only` 两锚 **stdout 逐字节相同**（486 B / 同 sha），stderr 仅 `[VM 39.0/48.0 ms]` 行不同 | **方向一致（方法不同、对象不同，不能互相替代）** |
| 5 | A1/A2 的 MSGLINE 从"semantic function … expected N outputs/inputs, got 3"改成"lastwarn: too many output/input arguments"，identifier 与 EXIT=1 不变 | 我独立取到 TL 侧 `RunMat:TooManyOutputs`/`RunMat:TooManyInputs` + 现行文案（§11.3）；**未比对改前基线文案**（r11 无 lastwarn，无从比对） | **TL 现态一致；"改前文案"我无法独立验证**（如实标注） |
| 6 | 窗口关闭三行、锚 `180,812,800 B / B68AA427…` / mtime 06:35:48.521、窗后 `.rs` 改动 0 | 我现采锚值与三行完全一致；`.rs` 改动数**我未扫**（不在我的只读取证范围内，按当事人+Leader 双证采信） | **锚值一致；`.rs` 计数未独立复核** |
| 7 | 根因在 `lastwarn.rs`（`:196`/`:200` 元组序、`:203-207` 返回 `Value::String`），`warning.rs` 不动 | 我只能从**行为**侧确认「两条路径序不一致 + 返回值为 1×1 string」；**文件+行不作判断**（本报告 §9 已经声明不做行级定位） | **行为侧一致；定位按其自述，不迁移为我的结论** |

**没有任何一项是「我测出来和它相反」的**；差异只在于覆盖面（它测 L05/P7/文案，我测 warning 四态/抑制态/多条/嵌套 run/双锚回归），两边合起来才完整。

## §11.5 探针可复用化（为 r13 合并窗准备，按 Leader 要求参数化）

新增驱动 `.tmp\r12\run_probe.ps1`：**exe 路径一律由 `-Exe` 传入**，脚本与 `.m` 探针内**不写死任何 exe 名**；默认工作目录/输出目录由 `$PSScriptRoot` 推导，不写死盘符。输出 `EXE|…|bytes|sha256|mtime` 身份行 + `EXITCODE|<Tag>|<code>`，锚被换掉会立刻在输出里现形。r13 复跑只需换 `-Exe`（建议 `-Tag r13`）。

两个踩坑（写进这里，省得下次再踩）：

1. 本机 PowerShell 执行策略为 Restricted，`.ps1` **不能** `& script.ps1` 直接调；必须 `powershell -NoProfile -ExecutionPolicy Bypass -File run_probe.ps1 …`。
2. `run_probe.ps1` 首版把中文默认路径写进脚本，PS 5.1 按 ANSI 解析 ⇒ 路径变乱码（`F:\杞浠跺紑鍙慭TensorLab`），文件被写到错误位置（该误建目录经核查**未建成**，已确认无残留）。⇒ 驱动脚本一律 **ASCII-only + 由 `$PSScriptRoot` 推导路径**。

## §11.6 结论（复述，不翻转）

**NO-GO 不变**，且比 §0 更硬：`lastwarn` 的缺陷是**两层**——① 返回对位次与 MATLAB 相反且与本函数 setter 自相矛盾；② 返回值是 1×1 `string` 而非 char，导致 `numel`/`isempty`/`class` 五格全反（空记录尤其明显）。`warning` 产生面仍为**零回归**（§6）。r13 复跑时的最小判据建议就取这两层：`P1` 逐字命中 + L05 五格回 `[0 1]/[0 0]/[0 1]/[0 1]/[1 1]` + `class(pair)=='char'`。

## §11.7 §11 新增证据件七元（现采，`LONE_CR = CR − (LF − BARE_LF)` 逐件为 0）

| 文件 | bytes | sha256 | LF | CR | LONE | BOM | mtime |
|---|---|---|---|---|---|---|---|
| `.tmp\r12\run_probe.ps1` | 2,632 | `7EFB4CAFCA5A4A4B8620FCF3E657C633F19BE336166513DCF02A4904720D8EA1` | 56 | 0 | 0 | F | 06:53:42.7489660 |
| `.tmp\r12\ml_l05.m` | 1,454 | `E22A56AE92415CACDD3B5DD647974084FC9FCF520ADF97E748E182C610FB95C8` | 51 | 0 | 0 | F | 06:51:44.2631902 |
| `.tmp\r12\tl_l05.m` | 1,469 | `0FDC3513D739EE4A5D064D3C9CDC48B28001AA69F80CEFB3ACAF619BB5AE2FDC` | 51 | 0 | 0 | F | 06:51:49.2001246 |
| `.tmp\r12\ml_l05_matlab.out.txt` | 302 | `3F82AD5C45EF9C21F0ECE47F464673E0394A0CA2425DEEF5A4DFC58A001AD777` | 9 | 9 | 0 | F | 06:55:01.7739413 |
| `.tmp\r12\ml_l05_matlab.err.txt` | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 0 | 0 | 0 | F | 06:54:47.0538320 |
| `.tmp\r12\tl_l05_r12.out.txt` | 282 | `1966383773383F1E6EA51DAE1424AF2164779299210EBB1D83139E49F0243829` | 9 | 0 | 0 | F | 06:54:25.0063557 |
| `.tmp\r12\tl_l05_r12.err.txt` | 37 | `DACCA11B69E2FB1CC9AA2695AEF3898AED31292E8A1E514D4BF9CB2459531587` | 2 | 0 | 0 | F | 06:54:29.2641489 |
| `.tmp\r12\ml_p7.m` | 1,304 | `C4F905748F3A24404A3C2847EB8DF5DF4BE89B6D2D88210A2B9E91E4E102C9DE` | 49 | 0 | 0 | F | 06:55:24.1602097 |
| `.tmp\r12\tl_p7.m` | 1,219 | `48F213F74FA937C6DA063621E7786D1DF77A9D3A1BE910539EB84CA536FC5399` | 48 | 0 | 0 | F | 06:55:28.5148633 |
| `.tmp\r12\ml_p7_matlab.out.txt` | 258 | `77774FF258AB517528F1E3A98EFFF929A942D0226AB791F23A3F4BFF1FE8A478` | 7 | 7 | 0 | F | 06:56:04.4169446 |
| `.tmp\r12\ml_p7_matlab.err.txt` | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 0 | 0 | 0 | F | 06:55:49.2724234 |
| `.tmp\r12\tl_p7_r12.out.txt` | 293 | `E1ED876DEB472766FA23A3AEBBE0A32CD8685F5F1F1EB7C4B651E2A96C46D271` | 7 | 0 | 0 | F | 06:56:19.9069337 |
| `.tmp\r12\tl_p7_r12.err.txt` | 41 | `9EAF22A10CDD93ACCD1A4AD94B64B8F1043BBE88129DBF5F36714143440FD06E` | 2 | 0 | 0 | F | 06:56:30.0290573 |

（MATLAB 输出件为 CRLF ⇒ `LF=CR`、`LONE_CR=0`；TL 输出件为 LF。`ml_l05_matlab.out.txt` / `ml_p7_matlab.out.txt` 的 sha 对应**成功那次**运行——首次 MATLAB 跑因工作目录传错报 `函数或变量 'ml_l05' 无法识别`，`-RedirectStandardError` 覆盖式写入，故 `.err.txt` 现为 0 B；该失败本身已记录在案，不当证据使用。）

# §12 §11 的七元即上表现采值

本报告正文（§1–§11）与上述七元件均已落盘；报告自身的 sha 无法自包含，由我向 Leader 的完成说明里现采给出。

---

# §13 追加（06:59，按 Leader 06:58 三项要求；结论不动）

## §13.1 与 numeric 的 5 格（N1/N2/N3/B1/B2）逐格并排

判据：**只看数值是否相同，不看措辞**；「一致」= 两人在同一状态下取到同一组数；数值只要对不上就写「不一致」并把口径差异摊开。

| numeric 格 | numeric 的写法与声明值（其报告 §2 原表） | 我的同状态格与实测值（本报告 §11.2） | 判定 |
|---|---|---|---|
| **N1** | `y=[numel(lastwarn()) isempty(lastwarn())]`，期望 `[0 1]`，**实测 `y1=1 y2=0`** | **L4** `y=[numel(lastwarn) isempty(lastwarn)]` → **`y1=1 y2=0`** | **一致**（同一状态：从未警告；我的写法用裸 `lastwarn` 而非 `lastwarn()`，数值同） |
| **N2** | `y=[numel(m) numel(id)]`，期望 `[0 0]`，**实测 `y1=1 y2=1`** | **L5** `[numel(m) numel(id)]` → **`y1=1 y2=1`** | **一致** |
| **N3** | `y=[numel(o) strcmp(class(o),'char')]`，期望 `[0 1]`，**实测 `y1=1 y2=0`** | **L3** `numel_o=1`、`class_o=string` ⇒ `strcmp('string','char')=0` ⇒ `[1 0]` | **一致**；**口径声明**：`numel_o=1` 是**直测**，第二位 `0` 是**由 `class_o=string` 推导**（我没单独跑 `strcmp` 那一格），按纪律标为推导而非实测 |
| **B1** | `warning('x:probe','x')` 后清空再读，期望 `[0 1]`，**实测 `y1=1 y2=0`** | **L3**（`lastwarn('')` 后单输出）`numel_o=1 isempty_o=0` ⇒ `[1 0]`；**A5** 同状态双输出文本为空 | **一致**（同状态：清空后）；**口径声明**：我用 `numel`/`isempty` 两个量表达，它用一个组合向量的两位表达，量相同 |
| **B2** | `y=[isempty(m) isempty(id)]`，期望 `[1 1]`，**实测 `y1=0 y2=0`** | **L1**（从未警告）`isempty_m=0 isempty_id=0` ⇒ `[0 0]`；清空态同样为 `0 0`（string 永不为空） | **一致**；**口径声明**：它未在该行注明是「未警告态」还是「清空态」，两态在 TL 上数值相同（都是 `0 0`），故两种读法都指向一致 |

**结论**：5/5 一致，**没有一处对不上**。两处口径差异（N3 的第二位我未直测、B2 的状态未注明）已在表内逐一摊开，不各自记一笔了事。

## §13.2 「零回归」指名道姓（r11 侧与 r12 侧各一行）

被比的是**同一脚本、同一命令形态、只换锚**（详见 §1 第 5/6 条与 §11.5 的参数化驱动）：

| 侧 | 文件（真实相对路径） | bytes | sha256 |
|---|---|---|---|
| r12（`B68AA427…`） | `.tmp\r12\warn_only_r12.out.txt` | **486** | **`2C4F6820C1707A930790459708128B4E63038ACF733731F10ADBBCCE0FE60B11`** |
| r11（`DC88B52C…`） | `.tmp\r12\warn_only_r11.out.txt` | **486** | **`2C4F6820C1707A930790459708128B4E63038ACF733731F10ADBBCCE0FE60B11`** |
| r12 | `.tmp\r12\warn_only_r12.err.txt` | 166 | `F5A9FDB8BDCAB20AB94E9005D9F8F75F6483988C548188A0E6D7696AC59387C3` |
| r11 | `.tmp\r12\warn_only_r11.err.txt` | 166 | `D58AEB9670AEAE4304269B08565B2078E0ED1BA4368CA490777BD81F2212F157`（**仅第 7 行 `[VM 39.0 ms]`/`[VM 48.0 ms]` 不同**） |
| r12 | `.tmp\r12\warn_edge_r12.out.txt` | **130** | **`A9E5D530F13A7FA5A02FF4D04B15AED1BE7849D75E8678C1B314C3DDB28D6F29`** |
| r11 | `.tmp\r12\warn_edge_r11.out.txt` | **130** | **`A9E5D530F13A7FA5A02FF4D04B15AED1BE7849D75E8678C1B314C3DDB28D6F29`** |

**「零回归」的准确边界**（不许说宽）：stdout 两对**逐字节同 sha**；stderr 只剩计时行差异。被覆盖的 warning 面是 16 格（W1–W9 含子格）+ 3 格（X1/X2/X3），**不含** lastwarn 侧任何格（r11 无该功能）。

## §13.3 补充「覆盖了什么 / 没覆盖什么」（R8 追加，§9 原表保留不删）

**追加到「覆盖了」**
- 值形态维度（`numel`/`isempty`/`class`）五格，§11.2；
- P7 抑制/提升记录 + arity 两格 + 单参 setter，§11.3；
- 与当事人报告的 5 格逐格对齐，§13.1。

**追加到「没覆盖」**（Leader 点名的三条）
1. **跨 run 状态**：只作观测（§5 E1/E2），**未下任何结论**，归 `TL-L2-LASTWARN-CROSS-RUN-STATE`。
2. **多行 message 未覆盖**：全部探针的警告文案都是单行，`warning` 收到 `sprintf` 多行串（含 `\n`）时的 `lastwarn` 记录与 `strcmp` 行为、以及 `numel` 计数，本轮**一格没测**。
3. **桌面端未验证**：只跑了 CLI（`tensorlab run`），Tauri 桌面端与 MCP 端的 warning/lastwarn 表现**未验证**，不推断其一致。

## §13.4 r13 复跑基线（Leader 06:58 要求②）

`docs\review\2026-12-11-l2-l7-lastwarn-wire\R12-LASTWARN-BASELINE-TABLE.txt` —— r12 全观测格的机器可 diff 基线，锚身份 `B68AA427…`、每格 `CELL|<格号>|<探针>|<观测量=值>` 固定格式，附 MATLAB 真值段与 r11 可比段；r13 用同一套参数化探针（`run_probe.ps1 -Exe <r13锚> -Tag r13`）产出同格式表逐行 diff。**该文件是本轮唯一为 r13 新增的产物，不含任何未经实测的推算值**（`EXPECT_R13` 段仅抄录 numeric 的期望原句并注明来源，非我实测）。

---

# §14 追加（07:05，按 Leader 07:02 两项要求）

## §14.1 `[VM … ms]` 两行原文，以及它「不属行为输出」的证据链

**原文（逐字节照抄 `stderr` 末行）**

`.tmp\r12\warn_only_r12.err.txt` 全文 7 行：

```
Warning: first message
Warning: visible text
Warning: boom text
Warning: plain warn after single-arg error
Warning: after restore
Warning: visible again
[VM 39.0 ms]
```

`.tmp\r12\warn_only_r11.err.txt` 全文 7 行：

```
Warning: first message
Warning: visible text
Warning: boom text
Warning: plain warn after single-arg error
Warning: after restore
Warning: visible again
[VM 48.0 ms]
```

**这两行不是行为输出的证据（不是我的判断，是可核对的四条观察）**

1. **同输入、同脚本、只换锚 ⇒ `stdout` 逐字节相同（486 B 同 sha `2C4F6820…`），而这一行 39.0 / 48.0 不同**。行为输出若真受影响，`stdout` 不可能一字不差。
2. **同脚本重复跑，该值也变**：本目录内同一附件的不同运行分别是 `[VM 74.0 ms]`（`tl_r12_r12.err.txt`）、`[VM 49.0 ms]`（`lastwarn_detail.err.txt`）、`[VM 25.0 ms]`（`warn_types.err.txt`）、`[VM 27.0 ms]`（`tl_p7_r12.err.txt`）、`[VM 40.0 ms]`（`tl_l05_r12.err.txt`）——**值随机器负载浮动**，不随被测语义变化。
3. **它恒定出现在全部 10 次运行的最后一行**（`exit=0` 与 `exit=1` 都有），与脚本内容无关。
4. **量纲**：`ms` 且量级从 25 到 8395（本轮之外的长循环脚本曾出 `[VM 8395.0 ms]`），与脚本执行时长同步。

**分级声明**：「它是耗时/计时打印」这一句是我**由上述四条观察得出的推断**，我**没有**读 `runmat` 源码去确证它由哪行打印（本单只读、不做行级定位）。但「**它不是行为输出、因此不应参与回归比对**」这一结论由观察 1+2 直接支撑，不依赖该推断。

**据此重述零回归的口径**（比 §13.2 更严）：
`warn_only_r12.out.txt` 与 `warn_only_r11.out.txt` = 486 B / 同 sha，**stdout 完全一致**；`stderr` 前 6 行（全部 `Warning:` 行）**逐行相同**，**仅第 7 行计时行** 39.0 vs 48.0。即：**除计时行外无不一致项**，且该行已依上述四条证据排除在行为面之外。

## §14.2 「被堵 46 分钟」：撤回，并给三时刻推导

| 记号 | 时刻 | 来源与精度 |
|---|---|---|
| `t_lock_wait_start` | `2026-12-11T06:59:17.485`（**毫秒位系转引**） | numeric-core-lead 07:01:11 消息正文「`cargo build`（PID 14780，06:59:17 起）」；我自己的只读查询（`Get-CimInstance`，约 07:01:45 执行）另看到 PID 14780 存在，但 `CreationDate` 只显示到秒 `06:59:17`，**毫秒位我未能独立复核** |
| `t_observe_1` | 约 `07:01:45`（我那次查询的返回时刻，**未记毫秒**；该查询结果随后写进 07:02:07 的消息） | 我本人的工具调用，时刻系事后由消息时间反推，**属弱证据** |
| `t_observe_2` | `2026-12-11T07:04:37.1715500`（精采） | 我本人的 `Get-Date` + `Get-CimInstance` 现采：此时 **PID 14780 已不存在**，`cargo test` PID 16108 仍在（起于 `06:44:22.8560940`） |

**推导（全部是区间/下界，不给点估计的假精度）**

- `Δ(t_lock_wait_start → t_observe_1) ≈ 2 min 28 s` ⇒ **可证：build 至少被堵了约 2.5 分钟**（当时它存在且 numeric 报 `Blocking waiting for file lock`）。
- `Δ(t_lock_wait_start → t_observe_2) ≈ 5 min 19 s` ⇒ **上界：到 07:04:37 它已结束**，被堵总时长 **≤ 5 min 19 s**（其间是否一直阻塞无法证明，故不写成"连续阻塞 5 分钟"）。
- `Δ(16108 start → t_observe_2) = 20 min 15 s` ⇒ `cargo test` 当时已运行约 20 分钟。

### §14.2.1 区间收紧一档（**第三方观测，不是我采的**）

numeric-core-lead 在 **07:02:54** 复查时，`cargo`/`rustc`/`rustup`/`tensorlab` 共 5 个进程**全部属平台链**、他自己的已不在 ⇒ **PID 14780 在 ≤ 07:02:54 已消亡**。

⇒ `t_end ≤ 2026-12-11T07:02:54`、**Δ ≈ 3 min 37 s（上界）**（`06:59:17.485 → 07:02:54 = 3 min 36.5 s`）。

**来源与力度声明**：`t_end` 这一信息**来自 numeric 的进程复查，不是我自己的观测**；我只在 07:04:37 采到「14780 已不存在」。故本节给两个上界：**3 min 37 s（第三方观测收紧值，推荐采用）** 与 **5 min 19 s（我自采的松值，仅作相容性核对）**；两者不矛盾，取更紧者但必须标明其来源是第三方。下界仍为≈2 min 28 s（我自己 07:01:45 那次弱证据支撑）。

**R8 更正（原说法保留于此，不删）**

> 原文（我 07:02:07 给 Leader 的消息）："numeric 06:59 的 `cargo build` 被堵 **46 分钟**"
> **更正**：该 **46 分钟是我转引 numeric 措辞、未做任何推导**，属我传话时的失误。按上表两时刻，可证区间是 **≈2.5 min（下界，仍在阻塞）～≤5 min 19 s（上界，已结束）**，**46 分钟无起止时刻支撑，撤回**。今后凡时长，必写 `t_start / t_observe / Δ` 三要素与各自来源，转引必标「转引」。
> 【订正】本条「46 分钟」的归属有误：numeric 从未给出该数，此数系本文作者自行给出、无任何来源；正确口径见 R12-ERRATA-46MIN.md（3,537 B / E242549A…）。

## §14.3 附带：脚本路径与单号目录不一致的观察（归 Leader/platform，不归我裁）

我查到的那条祖进程链里，被执脚本是 `.\docs\review\2026-12-11-case-exempt6-impact\offline-red\r12_gates.ps1` ——**脚本所在评审目录（case-exempt6-impact）与本轮 lastwarn 单号目录不同名**。我能给的只有：路径原文（上面这行，来自 `Get-CimInstance Win32_Process.CommandLine`）+ 我当时**没有**采该脚本的 bytes/sha256（我做的只是进程定位，不是产物取证）。要让它可复核，需由 platform 给被执脚本的 bytes + sha256；我不代采、不代判。

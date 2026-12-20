# L05 可归因验证集（开窗前交付，**无任何量测结果**）

- 状态：`PRE-WINDOW`。本文件只有**预期**，不含任何"已通过"结论。
- **判别力声明（写死，不许改写）**：**本轮验收的判别力来自 P1/P7 判别器，不来自 L05 那 7 格（0/7）。**
  后来人看到"7 格通过"时**不得**理解为覆盖面是 7 —— 那 7 格只是"不许翻车"的负向护栏，一格的判别力都没有。
- 本文件自身不记 bytes/sha（自指无解）；以外部现采为准。
- 行尾：LF（CR=0）。

## 0 已落盘事实（**编辑已完成，构建未做**）

按 Leader 05:21 令，`third_party/runmat/runmat-runtime/src/builtins/diagnostics/` 三件已用四步法落盘
（临时文件 → 自检 → 刷 mtime → rename；自检失败即 ABORT 且不碰目标）。脚本与逐行输出：`_land_stage.ps1`
（6,006 B，UTF-8 **带 BOM**，见 §7 坑 98）、`_land_stage.out.txt`（5,500 B，CRLF，PowerShell 写）。

| 文件 | 改前 | 改后 |
|---|---|---|
| `warning.rs` | 58,181 B / LF 1592 / CR 0 / 无 BOM / `79FE7DBA…D0AD0` | 58,968 B / LF 1609 / CR 0 / 无 BOM / `839135C5…0A27C3` |
| `mod.rs` | 194 B / LF 8 / CR 0 / 无 BOM / `29F394AF…7FF234` | 212 B / LF 9 / CR 0 / 无 BOM / `5E2F0C16…A6B45C` |
| `lastwarn.rs` | ABSENT | 7,670 B / LF 209 / CR 0 / 无 BOM / `1ACA2936…F27FB23` |

- mtime 已刷：`warning.rs` 05:24:51.533、`mod.rs` 05:24:52.141、`lastwarn.rs` 05:24:52.506（均晚于 r11 锚 exe 的 05:04:48.775）。
- `git status --porcelain .../diagnostics` = **3 行**（2 `M` + 1 `??`），无第四行、无 `.g6tmp` 残留。
- 语义增量（与改前逐行 diff，`HUNKS=2 / ADDED=18 / REMOVED=1`）：①`:486` 记录条件 `Display | AsError` → `Display | Suppress`（+3 行注释）②新增 `last_warning_snapshot` / `replace_last_warning` 两个 `pub(crate)` 函数。
- **`warning_store::push` 未跟着挪**：仍在 `Display` 臂与 `AsError` 臂内、内容逐字未变（行号仅因上文 +17 偏移：`:496→:513`、`:500→:517`）；`Suppress` 臂仍不 push。
  改后两臂**原文**（按文本搜，不按行号；行号会随以后的编辑漂）：

  ```rust
          WarningAction::Suppress => Ok(Value::Num(0.0)),
          WarningAction::Display => {
              print_warning(&identifier, &message);
              warning_store::push(&identifier, &message);
              Ok(Value::Num(0.0))
          }
          WarningAction::AsError => {
              warning_store::push(&identifier, &message);
              if identifier == warning_default_identifier() {
                  Err(warning_error_with_message(
                      message,
                      &WARNING_ERROR_PROMOTED_TO_ERROR,
                  ))
              } else {
                  Err(warning_flow(&identifier, message))
              }
  ```
  可机械核的判据：`Suppress` 臂内**没有** `warning_store::push`；`Display`/`AsError` 两臂内各**恰好一条**，且参数都是 `(&identifier, &message)`。

- 未动：`MANAGER :339`、`record_last` 调用点（`:487→:504`，同一行未改）、`last_warning :1027`、`Default :1038`、读出口 `:589-597` 区段。

## 1 ① L05 那 7 格逐格预期（来源 `L05-expected.tsv` 3,741 B / `58707F4F…`）

| 组 | 格 | 代码 | 值预期 | 判别力 |
|---|---|---|---|---|
| normal | N1 | `lastwarn(''); y=[numel(lastwarn()) isempty(lastwarn())];` | `[0 1]` | **NO** |
| normal | N2 | `lastwarn(''); [m,id]=lastwarn(); y=[numel(m) numel(id)];` | `[0 0]` | **NO** |
| normal | N3 | `lastwarn(''); o=lastwarn(''); y=[numel(o) strcmp(class(o),'char')];` | `[0 1]` | **NO** |
| boundary | B1 | `warning('x:probe','x'); lastwarn(''); y=[numel(lastwarn()) isempty(lastwarn())];` | `[0 1]` | **NO** |
| boundary | B2 | `lastwarn(''); [m,id]=lastwarn(); y=[isempty(m) isempty(id)];` | `[1 1]` | **NO** |
| abnormal | A1 | `[m,id,j]=lastwarn();` | `THROW` | **NO** |
| abnormal | A2 | `y=lastwarn('a','b','c');` | `THROW` | **NO** |

**为什么 0/7 有判别力**：每格都先 `lastwarn('')` 清空再读，记录条件从未被激励。因此
**"7/7 通过"不能证明记录条件改对了**，只有"7/7 不翻转"这一条负向价值。

A1/A2 的**文案**允许变（`semantic function lastwarn expected N outputs, got 3` → `lastwarn: too many output arguments`）：
必须保的是 **EXIT=1 + identifier**（`RunMat:TooManyOutputs` / `RunMat:TooManyInputs`），文案变化要逐字报出，
不许因为"门禁只看 exit code"就默认没事。

## 2 ② `report-warnings` 基线必须逐字节不变

- 基线：`report-warnings-baseline.txt` 127 B / `221EF58B5545DE38681C9B1F98C6E32D5D0730BC93444CF076C9CCEBB1ADCA41`
  （`report-warnings-baseline-recheck.txt` 同 bytes 同 sha，03:31 复采）。
- 判据：窗后用同一 `report_warnings_probe.m` 重跑，输出 **bytes + sha256 都必须与基线相同**（不是"行数相同"）。
- **静态上为什么应当不变**（这是可归因性，不是结论）：`warning_store::push` 的两个调用点只在 `Display` 臂与
  `AsError` 臂内，本次 diff 对它们一个字节都没改；`Suppress` 臂改前后都不 push。所以抑制态不进入
  report warnings，报告内容只可能因 Display/AsError 路径变化而变——而那条路径没有改。
- 若 sha 变：**立即停手报错**，不许解释成"文案差异"。

## 3 ③ `lastwarn('')` 清空语义 + 跨 run 串状态（结论：**未修，跨 run 仍串**）

### 3.1 清空语义（代码级证据，`STATIC_ONLY_NOT_RUN`）

- `lastwarn.rs:153-159 normalize_lastwarning`：`message.is_empty() && identifier.is_empty()` → `None`；
- `:191` 单参 → `normalize_lastwarning(message, String::new())`，即**设消息同时清 id**；
- `:196` 双参 → 两者都设；`:196` 传入空串空 id ⇒ `None` ⇒ 记录清空；
- 返回值是 `std::mem::replace` 的**改前**值（`warning.rs:364`），所以 `prev=lastwarn('')` 拿到的是清空前的消息（P3）。

### 3.2 跨 run 串状态：**未修**（明写，不含糊）

- 事实（静态，可复核）：`runmat-core/src/session/run.rs:516` 每次 `execute` 只调
  `runmat_runtime::warning_store::reset()`；而 `last_warning` 存在
  `builtins/diagnostics/warning.rs:339` 的进程级 `static MANAGER`。全仓搜索 `warning_store::` 只有
  `run.rs:516 reset` / `:1529 take_all` 两处调用，**没有任何地方在每次 run 前重置 `MANAGER`**。
- `WarningManager::reset`（`warning.rs:1066`，`:1072` 置 `last_warning = None`）只被两处调用：
  `:576`（`warning('on')`/`warning('off')` 的全清语义）与 `:1240-1241`（单测）。**不在执行入口**。
- 后果：同一进程内第二次 `execute` 会**继承上一次 run 的 `last_warning`**（以及 `warning('off'/'error')`
  设下的 identifier 规则）；跨进程不受影响（CLI 每进程一次 run 时无差异）。
- 为什么不在这张单里修：修法必须改 `runmat-core` 的执行入口，而且**只能改一半**——
  只清 `last_warning` 会与"MATLAB 里 `warning('off','id')` 在同一 session 内跨脚本保留"的语义打架；
  连规则一起清则是另一处行为变更。两者都超出本单「记录条件 + builtin 接线」的范围，且违反
  「一次窗口只改一样」。**建议单开一张卡**，判据写成「同进程两次 execute：第一次 `warning('off','MyPkg:s1')`
  + 触发，第二次直接读 `lastwarn`，期望与 R2026a 同 session 行为一致（记录保留、规则保留）或明确声明偏离」。
- 对本单验收的影响：**无**。7 格 L05 每格先 `lastwarn('')` 自清；P1/P7 探针也各自先清空。

## 4 ④ 集合级断言与真正的判别器

### 4.1 集合级断言（不是逐格"看着对"）

1. `CHANGED_VALUE_CELLS = ∅`：7 格的值集合改前后必须**完全相同**（预期全不变；任何一格翻转即 STOP）。
2. `MSGLINE` 可能变的只有 `{A1, A2}` ⊆ {A1, A2}：变化集合必须**恰等于**该集合的子集，且每格逐字给 PRE/POST。
   `N1/N2/N3/B1/B2` 的 MSGLINE/exit 一律必须不变。
3. `REPORT_WARNINGS_UNCHANGED`：sha 相等（§2）。
4. `P1_RECORDED` 与 `P7_NOT_RECORDED` 同时成立（下面 4.2）。

### 4.2 真正的判别器（ML 真值已实测，来源 `ml_lastwarn_states3.out.txt` 553 B）

| 探针 | ML 实测真值（R2026a） | 改后 TL 必须 | 若违反说明什么 |
|---|---|---|---|
| `tl_lastwarn_semantics.m` **P1**（`warning('off','MyPkg:s1')` 后触发） | `S7: msg=[suppressed msg] id=[MyPkg:s1]` | `OUT\|P1\|msg_len=14\|msg=[suppressed msg]\|id_len=8\|id=[MyPkg:s1]` | 记录条件没生效 / builtin 未接上（`:187-198` 未走到 `MANAGER`） |
| **P7**（`warning('error','MyPkg:e1')` 后触发） | `S4: THROW id=MyPkg:e1` 后 `msg=[] id=[]` | `OUT\|P7\|THROW\|id=MyPkg:e1` 且随后查询为空 | 条件写反（仍含 `AsError`） |
| P2/P3/P4/P6（控） | 设值/清空/双参/正常显示 | 见 `tl_lastwarn_semantics.m` 各格 | builtin 的取值/设值路径坏了 |
| P5 | `lastwarn(5)` 抛 `MATLAB:string` 类 | `OUT\|P5\|ERR\|id=…` | 类型守卫坏了 |

`L05-expected.tsv:23` 的原话已写明：**真正的验收是 P1 与 P7 这两格，不是那 7 个门禁格。**

### 4.3 P1/P7 的 R2026a 原始输出锚（有值、有指纹，不是"结论"）

**证据文件**：`ml_lastwarn_states3.out.txt`
553 B / LF 13 / CR 13 / 无 BOM / `8FEC8AE1AE6E4702EE62D133759DEC1AAC826DF367A1B8963FC7FE4E5F02B648`
（mtime 2026-12-11 02:56:43.819；同批 stderr `ml_lastwarn_states3.err.txt` = **0 B** / `E3B0C442…B855`（空文件 sha））。
**产生它的脚本**：`ml_lastwarn_states3.m` 2,410 B / LF 83 / CR 0 / `C3E2E11399902248F8D936E7E28DBE3B77407AFA0C5E215561BCC229CA35500B`。

| 对应本单探针 | ML 格 | 原始输出行（逐字） | 产生行 |
|---|---|---|---|
| **P1**（抑制态必须**记录**） | S7 | `OUT\|S7\|msg_len=14\|msg=[suppressed msg]\|id_len=8\|id=[MyPkg:s1]` | `.m:64-68`（`:64 lastwarn('')` 先清空 → `:65 warning('off','MyPkg:s1')` → `:66 warning('MyPkg:s1','suppressed msg')` → `:68` 打印） |
| **P7**（提升为 error 必须**不记录**） | S4 | `OUT\|S4\|THROW\|id=MyPkg:e1` + `OUT\|S4\|msg_len=0\|msg=[]\|id_len=0\|id=[]` | `.m:39-48`（`:39 lastwarn('')` 先清空 → `:40 warning('error','MyPkg:e1')` → `:42` 触发 → `:45` 记录 THROW → `:47-48` 读 `[m,id]`） |

- 两格**都先 `lastwarn('')` 再触发**（`.m:39` / `.m:64`），所以 S4 的 `msg=[] id=[]` **不是**"读到上一次残留"，而是"确实没记录"。
  S7 的 `msg_len=14` 与 `suppressed msg` 长度一致（14 字符），id 长度 8 = `MyPkg:s1` 的长度，逐位自洽。
- 两个原始输出行同时给出 **THROW 的 identifier**（`MyPkg:e1`）与**记录为空**，所以 P7 的判定不是只看"抛不抛"，
  而是"抛了之后记录必须为空"——这正是条件写反时唯一会露出的地方（若仍含 `AsError`，S4 会读到 `promoted msg` / `MyPkg:e1`）。
- 附带两条同文件旁证（同一机制的不同路径）：S1/S2（全局 `off` 后仍记录 `msg=[global off msg] id=[MyPkg:g1]`）、
  S10（普通显示记录 `msg=[s:1] id=[]`，即 char 输入的 id 就是它自己）。


## 5 STOP 规则（开会话窗后按此执行，不许临场放宽）

- N1/N2/N3/B1/B2 任一值翻转 → 停手上报（`L05-expected.tsv:24` 已预先裁定，不许改门禁去迁就实现）。
- P1 记录为空 → 停手上报（记录条件或 builtin 接线失败）。
- P7 记录非空 → 停手上报（条件写反）。
- `report-warnings` sha 变 → 停手上报。
- 编译失败或 `git status` 出现第 4 个文件 → 停手上报。

## 6 本单尚未实测的项（不许升格为"已验"）

- 三件落盘后**从未编译**：`lastwarn` 的 `runtime_builtin` 注册、`BuiltinDescriptor` 常量是否满足宏与
  `is_builtin` 可见性，全部是**未实测**（历史坑 K84：`ctx.rs:3183 call_for_name` 里 external 先于 builtin）。
- `class(lastwarn(''))` 必须报 `char`（N3 的风险列）：`Value::String` 经 tl 层显示/`class` 映射后是否为 `char`，
  只在实跑后才知道。
- A1/A2 文案确切形态（改前 MSGLINE：A1 69 B / `5BB7353F…B4138`、A2 68 B / `648D9BBD…6ADEE`，取自
  `L05-A1A2-pre-anchor.txt` 3,825 B / `B89B18D6…AD9`）——两种结果都必须如实报，含差异行。
- 抑制态是否影响 `report warnings`（静态推断不变，仍需实测 sha）。
- 跨 run 串状态：**静态推断成立，未运行验证**（本单不修）。

## 7 本次执行踩到的坑（登记，不立新号）

**坑 98（已有家族，重复发现）**：Windows PowerShell 5.1 执行 `.ps1` 时按 ANSI/GBK 解码无 BOM 文件，
脚本里含 CJK 路径（`F:\软件开发\…`）会被解成 `F:\杞浠跺紑鍙慭…`，`Test-Path` 全 False、`ReadAllBytes` 抛
`DirectoryNotFoundException`。修法：`.ps1` 写成 **UTF-8 带 BOM**（本次 `_land_stage.ps1` 即 3 字节 BOM + 6,003 B 正文）。
与坑 97（PS 反引号生成 CR）、`.bat` 必须 ANSI/GBK 是同一族：**Windows 侧脚本的编码必须按宿主解码器选，不是统一 UTF-8**。

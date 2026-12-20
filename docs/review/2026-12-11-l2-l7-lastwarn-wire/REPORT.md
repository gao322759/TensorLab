# TL-L2-L7-LASTWARN-WIRE 只读一期（内核能力边界 / 抑制态记录点 / L05 风险判定）

- 单元：`docs/review/2026-12-11-l2-l7-lastwarn-wire/`
- 锚（TL 侧唯一合法基座）：`docs/review/2026-12-09-l2-elfun-inv-inf/exe-frozen/tensorlab-E223E4F4.exe`
  — 180,822,528 B / `E223E4F4154B69D2ABDE47D37308CA701D70166A78ACFAD5222F0C20B67E2396`（本次实跑前校验一致）
- 真值：`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe`，`MLVER|26.1.0.3203278 (R2026a)`
- **本单只读**：未改任何实现 / 用例 / 尺子；未开构建窗口；未动未跟踪文件（`toolbox/ml_lang_lastwarn/lastwarn.m` 仍是 `??`）。

## 0 口径

1. 三元组 = `Length` / LF / CR / `sha256`。ML 侧输出是 CRLF（LF=CR），TL 侧是 LF（CR=0）。
2. 「已证」= 有代码行号 + 锚上实测或真值实测；「推定」= 只有单侧实测 + 代码推演。两者分开写，不互相升格。
3. 无效 identifier 的判定规则（新增真值）：`component:id` 的 **id 段以数字开头时整体被当作 message 文本**（见 §2 的 S10），这与「抑制态是否记录」是两个不同的事，不可混读。

## 1 内核能力边界（`last_warning` 能做什么）

| 项 | 内容 | 依据 |
|---|---|---|
| 存储位置 | `static MANAGER: Lazy<Mutex<WarningManager>>`，进程级单例 | `runmat-runtime/src/builtins/diagnostics/warning.rs:339` |
| 访问面 | `with_manager()` 为**模块私有** `fn` | 同文件 `:345-351` |
| 存的是什么 | `last_warning: Option<(String, String)>`，只有 **(id, message)** 两项 | `:1010`；写入点 `:1098-1100` `record_last()` |
| 写入点唯一 | `record_last` 只有 **1 个调用处**：`emit_warning` 内 `:487` | 全文检索 `record_last` 仅 `:487` + `:1098` |
| 写入条件（现状） | `if matches!(action, WarningAction::Display | WarningAction::AsError) { record_last(...) }` | `:484-490` |
| 动作分派 | `action_for()`：rules map → global `default_mode` → `Once` 首/次 | `:1066-1096` |
| 抑制分支 | `WarningAction::Suppress => Ok(Value::Num(0.0))`，**不记录、不入交付缓冲** | `:492-493` |
| 交付缓冲（勿混） | `warning_store::push` 只在 Display(`:496`)/AsError(`:500`)，由 `run.rs:1529 take_all()` 取走；每次执行开始 `run.rs:516 reset()` | `warning.rs:496/:500`、`run.rs:516/:1529` |
| 清空路径 | `reset()` 会清 `last_warning`（`:1055`）；`reset_defaults_only()` **不清**（`:1058-1064`） | 同文件 |
| 已有读出口 | **有**，`warning('query','last')` 读 `mgr.last_warning`（`warning.rs:589-597` 的 set 路径 + 查询路径） | 锚实测见下 |
| 作用域 | `MANAGER` **不随每次执行重置**（`run.rs:516` 只重置 `warning_store`）⇒ 同一进程内多次 `run`（REPL / MCP / 桌面）会**串状态**；`tensorlab run` 一进程一次执行时无影响 | `run.rs:513-517` 读取；多次执行行为**本单未实测**（见 §6 未核） |

**锚上实测（`tl_querylast.out.txt`，EXIT=0）**

| 格 | 构造 | `warning('query','last')` 读出 |
|---|---|---|
| D | 进程刚起，未发任何警告 | `id=[]` `state=[none]` |
| A | `warning('off','s:1')` + 该 id 发警告 | `id=[]` `state=[none]` ⇒ **抑制态确实没记录** |
| C | `warning('off','all')` + 发警告 + 恢复 | `id=[]` `state=[none]` ⇒ **全局抑制也没记录** |
| B | 正常显示一条警告 | `id=[d:1]` `state=[last]` ⇒ 记录 |

**锚上实测（`tl_warning_states.out.txt`，EXIT=0）**：TL 支持 `warning('off','all')`/`on','all'`（T1）、支持 `once`（T2，第二次被抑制、只打印 `once first`）、支持 `error` 提升（T3 `THROW|id=e:1`）、`warning('query','last')` 返回 struct 且 `id=[e:1]`（T4）⇒ **提升为错误这条路径在 TL 上是记录的**。

## 2 R2026a 真值：哪些状态会被记录（`ml_lastwarn_states3.out.txt`）

| 格 | 构造（identifier 均合法） | msg | id | 记录？ |
|---|---|---|---|---|
| S7 | `warning('off','MyPkg:s1')` + `warning('MyPkg:s1','suppressed msg')` | `suppressed msg` (14) | `MyPkg:s1` (8) | **记录** |
| S1 | `warning('off','all')` + `warning('MyPkg:g1','global off msg')` | `global off msg` (14) | `MyPkg:g1` (8) | **记录** |
| S2 | 随后 `warning('on','all')` 再读 | 同上（14/8） | 同上 | 记录不变 ⇒ **恢复模式不清记录** |
| S4 | `warning('error','MyPkg:e1')` + 触发提升（`THROW|id=MyPkg:e1`） | `''` (0) | `''` (0) | **不记录** |
| S5 | 随后 `warning('on','MyPkg:e1')` 再读 | `''`/`''` | — | 仍空 |
| S6 | `clear` 后再读 | `suppressed msg` (14) | `MyPkg:s1` | **`clear` 不清记录**（承接 S7） |
| S10 | `warning('s:1','payload text')`（id 段数字开头） | `s:1` (3) | `''` (0) | 被当 **message** 而非标识符 ⇒ 记录的是 `s:1` |
| S8 | `warning('once','o:1')` | — | — | ERR `MATLAB:warning:OnceAndAlwaysObsolete` ⇒ **R2026a 已不接受 `once`** |

汇总：**Display 记录 / id 特定抑制记录 / 全局抑制记录 / 提升为错误不记录 / 恢复与 clear 不清记录**。

## 3 两处**反向**（两侧都有实测支撑，已证）

| 工况 | R2026a | TL 现状 | 依据 |
|---|---|---|---|
| 抑制态（id 特定 & 全局） | **记录** | **不记录** | 真值 S7/S1 vs `warning.rs:484-490` + 锚上 `tl_querylast` A/C 格 |
| 提升为错误（`warning('error',id)`） | **不记录** | **记录** | 真值 S4 vs 代码 `:484-490` 含 `AsError` + 锚上 `tl_warning_states` T3/T4 |

⇒ 修法**不能只是「把 record 从 if 里挪出来」**：那会修好抑制态、但把 AsError 的假记录留着（S4 会成新错格）。正确形态是「**无条件记录 + 显式排除 AsError**」，或等价地「`Display | Suppress` 记录，`AsError` 不记录」。

## 4 落点与两种落地形态（改码须 Leader 批窗口，本单不动）

**共同落点**：`third_party/runmat/runmat-runtime/src/builtins/diagnostics/warning.rs`
- 记录条件：`:484-490`（改成 `Display | Suppress`；`AsError` 不记录）
- 状态读写：`:1010` / `:1098-1100` / `:1055`（清空已有）
- 交付缓冲 `warning_store::push`（`:496/:500`）**不要跟着挪**——它是 report 的 warnings 列表来源，放开会改输出侧语义（会牵动已结的 warning 双写/输出族结论）。

**形态 A（推荐）：把 `lastwarn` 实现成 runtime builtin（L2），并让 L7 的 m stub 退出**
- 依据：`#[runtime_builtin(name=...)]` 注册后进入 `runmat_builtins::builtin_name_is_known`（`runmat-builtins/src/lib.rs:706-708`），而 HIR 的**裸标识符零参调用**分支正是 `is_builtin(name)`（`runmat-hir/src/lowering/ctx.rs:2494`）⇒ **顺带修掉 lastwarn 的无括号形式**（`m = lastwarn` / `[m,id] = lastwarn`），这是 m stub 形态永远拿不到的。
- 代价：Arity 与错误面要在 Rust 侧重建（`lastwarn(5)` 要报文本类型错、3 输出要报错、3 输入要报「参数太多」），并保证 `lastwarn('')` 返回清空前的 msg。
- 前提：`toolbox/ml_lang_lastwarn/lastwarn.m` 与 builtin 同名共存时谁生效 **本单未验证**（需改后实跑）；该 stub 是 git 未跟踪文件，删/留是 repo 纪律问题，**待 Leader 定，不在本单动**。

**形态 B（不推荐）：保留 m stub，另加隐藏 builtin 供其调用**
- 代价：`lastwarn` 仍走 m 函数通道 ⇒ 裸调用缺口**继续存在**；且要新增一个非 MATLAB 的隐藏名字，口径更脏。

## 5 L05 会不会被改坏——答案

- **只接线、不改 `:484-490`** ⇒ L05（`warning('off','MyPkg:supp')` 后发警告再读）必然读到空，而真值是 `suppressed msg`/`MyPkg:supp` ⇒ **L05 变成新错格**。此句现在有双侧实测支撑（真值 S7/L05 + 锚 A/C 格），但在本报告仍按**推定（改法推演）**记，不写「已证」。
- **按 §3 的正确记录条件改**（`Display | Suppress` 记录、`AsError` 不记录）⇒ L05/S1/S7 类一次覆盖，且 S4（提升为错误）不会被记错。

## 6 自纠（R8 范式：原判断作废但保留过程）

- 我的中间稿曾把 `ml_lastwarn_states` 第一版 S1 的 `msg=[g:1] id=[]` 读成「全局抑制时记录的是标识符本身」。**该判断作废**：v3 的 S10 证明 `warning('s:1','payload text')`（id 段数字开头）会被整体当 message，`g:1` 属同族无效 identifier；换成合法 id `MyPkg:g1` 后 S1 得到 `msg=[global off msg] id=[MyPkg:g1]`。第一版（v1）与第二版（v2）探针**保留在仓内**（v1 因 `once` 已废弃在 catch 内二次抛错中止；v2 因 identifier 非法全部走 `unknownSettingOrId` 分支），不是废件而是负控。

## 7 未核 / 未测（不许当已完成）

1. **未改码、未开窗**；上述记录条件改动是**方案**，未实施。
2. 未测「同一进程多次 `run`（REPL/MCP/桌面）时 `last_warning` 是否跨执行残留」——代码上是（`run.rs:516` 只重置 `warning_store`），**但未实跑验证**；若成立，属会话模型面，本单不修。
3. 未测 `AsError` 之外还有没有第三种动作（如 `warning('verbose')`/`backtrace` 类）会影响记录；`WarningAction` 只有 `Suppress/Display/AsError` 三值（`:998-1002`），故闭集。
4. 未测 builtin 与同名 m 文件的优先级（形态 A 的前提）。
5. 未测 `lasterr` / `lasterror` 是否同款 stub（`lang.json:83-102` / `:124-142`）。
6. 未跑 `toolbox_compare` / `cargo test`（本单无实现改动）。
7. 反向多收登记（不修）：TL 支持 `warning('once',id)`，R2026a 已报 `MATLAB:warning:OnceAndAlwaysObsolete`（S8）。

## 8 结论

**GO-WITH-RISK（一期只读闭环；改码待 Leader 批构建窗口，未批不动）**

- 能力边界：状态已在内核（`last_warning`，进程级、只有 id+msg、已有 `warning('query','last')` 读出口），stub 注释「kernel exposes no warning state」**已过时**——这是事实性过时，不是设计缺口。
- 抑制态记录点：`warning.rs:484-490` 的 `if matches!(action, Display | AsError)`；抑制分支在 `:492-493` 直接返回。
- L05 判定：只接线不动记录条件会造新错格；且另有**反向**（TL 记了 AsError 而 ML 不记）同样要一起改，否则 S4 会成新错格。
- 形态建议：A（runtime builtin + L7 stub 退出），理由是可顺带修掉 `lastwarn` 的裸调用形式（`ctx.rs:2494`）；但「同名 m 文件与 builtin 谁生效」未验证，未跟踪文件的删留**待 Leader 裁定**。

## 9 产物三元组

| 文件 | bytes | LF | CR | sha256 |
|---|---|---|---|---|
| `ml_lastwarn_states.m`（v1，含已废弃 `once`） | 2,261 | 73 | 0 | `79B91B800B894A3BD8209B4756271EF2DC8A3F9716A0E6C81F55A8ACB9D78586` |
| `ml_lastwarn_states.out.txt` | 242 | 5 | 5 | `7507B76D3F6E472775E2DC633025554E38B6A1E60728F712A6F94DE5AC449EB8` |
| `ml_lastwarn_states.err.txt` | 171 | 7 | 7 | `FD5CCA9045F18B42D978B3CC06D02E70C208E0680A9DE6B72B5F98B64A092EBA` |
| `ml_lastwarn_states2.m`（v2，非法 identifier 负控） | 2,417 | 88 | 0 | `E1CF80D9E723A388F18A9E0DAD2E18BC73FD5F8B144F72438C802F53E67BBCDB` |
| `ml_lastwarn_states2.out.txt` | 448 | 11 | 11 | `84459A5761EA43589AF62B00FFB93100655E7B7ADC7E65E0D6E40F6FBBF13D8A` |
| `ml_lastwarn_states2.err.txt` | 0 | 0 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` |
| `ml_lastwarn_states3.m`（v3，正式真值） | 2,410 | 83 | 0 | `C3E2E11399902248F8D936E7E28DBE3B77407AFA0C5E215561BCC229CA35500B` |
| `ml_lastwarn_states3.out.txt` | 553 | 13 | 13 | `8FEC8AE1AE6E4702EE62D133759DEC1AAC826DF367A1B8963FC7FE4E5F02B648` |
| `ml_lastwarn_states3.err.txt` | 0 | 0 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` |
| `tl_warning_states.m` | 1,446 | 51 | 0 | `DCE5E0469991D3700745CB461437B080F543CDFBB71043B4359181E31E6CEB97` |
| `tl_warning_states.out.txt` | 271 | 12 | 0 | `4E7B15BDDEA7296812442EEF61037A989871E9C3520835A6791C8E456D9B3D74` |
| `tl_warning_states.err.txt` | 55 | 3 | 0 | `2620F9DD1B4978A64D5471CCB36D25A2175765DDEF3A28606D22133A65E64C45` |
| `tl_querylast.m` | 1,400 | 45 | 0 | `B1FE2D07E99519296224A2740C512DBB957B6F5189323F0849015E015FD1E030` |
| `tl_querylast.out.txt` | 178 | 8 | 0 | `DCB81D567F62C9441EE060B67CEB113B8A9370FC065808A5ADB479C5907277C6` |
| `tl_querylast.err.txt` | 36 | 2 | 0 | `F07247CE5079367BB140D8498997FCE4797B5D4655986D0689848F963DBA146A` |

被引用件（现采，只读未改）：
- `toolbox/ml_lang_lastwarn/lastwarn.m` — 592 B / `00A09A3E9EF282D53BAD7C22DB92970FB2C179E13809E3A23512B86078BEBF47`（git `??`，mtime 2026-11-22 16:02:14.542）
- `third_party/runmat/runmat-runtime/src/builtins/diagnostics/warning.rs` — 58,181 B / `79FE7DBA28AA9A07495B8798A622253667DE96BFAB07BC063A423D00C46D0AD0`
- `third_party/runmat/runmat-hir/src/lowering/ctx.rs:2494`（`is_builtin(name)` 在裸调用分支内）
- `third_party/runmat/runmat-builtins/src/lib.rs:706-708`（`builtin_name_is_known`）
- `third_party/runmat/runmat-core/src/session/run.rs:513-517`（每执行只重置 `warning_store`）、`:1529`（`take_all`）

---

# 二期补证（Leader 02:59:56 三项要求；全部只读：未开窗 / 未改实现 / 未改用例 / 未动未跟踪文件）

本段**追加**，§0–§9 原句一字未删；凡与原句冲突处，以本段为准并注明订正。

## 10.1 自纠件 SUPERSEDED-BY 标记（判据⑨：作废的东西不许复活）

已按 Leader 要求，在 v1/v2 探针**文件头写入 ASCII 作废横幅**（不是只在本报告里写「留仓作负控」）：

- `ml_lastwarn_states.m`：`SUPERSEDED-BY: ml_lastwarn_states3.m` / `STATUS: VOID as a truth source` / 理由①在 catch 内二次触发已废弃的 `warning('once',...)` 致整篇中止（EXIT=1、out 242 B）②S1 的 `msg=[g:1]` 曾被误读为「全局抑制记录了标识符」，该读法作废，由 v3/S10 取代 / 明写「不得引用本文件及其 .out 的值」。
- `ml_lastwarn_states2.m`：同款横幅；理由为 id 段数字开头 ⇒ 所有 `warning(...)` 走 `unknownSettingOrId`，状态机根本没被驱动（out 448 B、无 throw）。

**注意（口径）**：横幅是注释，**未重跑**，故 v1/v2 的 `.out.txt` / `.err.txt` 三元组**不变**，只有 `.m` 源文件三元组因加注释而变化（新值见 §10.7）。

## 10.2 受影响格全集（改法会动到哪些既有格）

**检索口径**：`tests/toolbox_cases/` 全目录 grep `lastwarn|warning\(|lasterr|lasterror` ⇒ 命中**仅** `lang.json` 的 `lasterr`（`:83-102`）、`lastwarn`（`:105-123`）、`lasterror`（`:124-142`）三块；`warning('query','last')` 在用例集内**零命中**。三块中只有 `lastwarn` 会读 `last_warning`（`lasterr`/`lasterror` 读的是错误状态，不受 `:484-490` 影响）。

**改前观测**：锚 `E223E4F4` 实跑 `gate_lastwarn_cells.m`（新件，逐格回放 7 个用例体），`EXIT=0`，原文 `gate_lastwarn_cells.out.txt`：

| 格 | 用例体（lang.json 行） | 改前观测（锚，本次实跑） | 改后预期 | R2026a 真值 |
|---|---|---|---|---|
| N1 | `lastwarn(''); y=[numel(lastwarn()) isempty(lastwarn())]`（:110） | `y=[0 1]` | `[0 1]` | `[0 1]`（lang.json 期望，`matlab:true`；本单未重跑） |
| N2 | `lastwarn(''); [m,id]=lastwarn(); y=[numel(m) numel(id)]`（:111） | `y=[0 0]` | `[0 0]` | `[0 0]`（同上） |
| N3 | `lastwarn(''); o=lastwarn(''); y=[numel(o) strcmp(class(o),'char')]`（:112） | `y=[0 1]` | `[0 1]` | `[0 1]`（同上） |
| B1 | `warning('x:probe','x'); lastwarn(''); y=[numel(lastwarn()) isempty(lastwarn())]`（:115） | `y=[0 1]` | `[0 1]` | `[0 1]`（同上） |
| B2 | `lastwarn(''); [m,id]=lastwarn(); y=[isempty(m) isempty(id)]`（:116） | `y=[1 1]` | `[1 1]` | `[1 1]`（同上） |
| A1 | `[m,id,j]=lastwarn()`（:119） | ERR `RunMat:TooManyOutputs`（expected 2 got 3） | ERR（同） | ERR（ML `MATLAB:maxrhs`，本次未重跑） |
| A2 | `y=lastwarn('a','b','c')`（:120） | ERR `RunMat:TooManyInputs`（expected 1 got 3） | ERR（同） | ERR（ML `MATLAB:maxrhs`，本次未重跑） |

**为什么改后这 7 格一格不动**（逐格判据，不打包）：N1–N3、B2 每格**先 `lastwarn('')` 清空再读**，B1 在发警告后**立刻清空**再读 —— 记录条件改的是「`last_warning` 里存什么」，而这些格读到的是清空后的空态，**记录值从不浮现**；A1/A2 只测参数/输出个数，与记录条件无关。

**L05 必须在表里（Leader 点名）**：L05 是**真值格**（`ml_lastwarn.m` 的 L05：`warning('off','MyPkg:supp')` 后发警告再读 ⇒ ML `suppressed msg`/`MyPkg:supp`），**不是门禁用例**（全用例集 grep 该形态零命中）。改后 TL 从「读到空」变为「读到 suppressed msg」，是**由错变对**；它既不进分母，也就不存在「被改坏」。⇒ 「L05 会坏」只发生在「只接线、不改记录条件」这一种改法下（§5 推定），本段按正确记录条件改，L05 反而转正。

**结论**：受影响格全集 = 上表 7 格 + 真值格 L05；7 格改后逐格不变，L05 由错转对，**门禁分母不变**（未新增用例）。

## 10.3 `warning_store::push` 不挪 —— 机检（不是论证）

机检件 `push_unchanged_check.txt`（新件，`_push_check.ps1` 生成；脚本按 `$PSScriptRoot` 解析路径，正文纯 ASCII），对被检文件 `third_party/runmat/runmat-runtime/src/builtins/diagnostics/warning.rs`（58,181 B / `79FE7DBA28AA9A07495B8798A622253667DE96BFAB07BC063A423D00C46D0AD0`）逐项断言：

| 断言 | 结果 |
|---|---|
| `warning_store::push` 出现行号 = `496,500`（仅两处） | PASS |
| `mgr.record_last(` 调用行号 = `487`（仅一处） | PASS |
| push 行**不在**记录条件窗口 `484..490` 内 | PASS |
| `:486` 原文 = `if matches!(action, WarningAction::Display \| WarningAction::AsError) {` | PASS |
| `:493` 原文 = `WarningAction::Suppress => Ok(Value::Num(0.0))` | PASS |
| `:494` Display 臂 / `:499` AsError 臂 | PASS |
| **OVERALL** | **PASS** |

机检件同时把 `484..510` 原文逐行粘贴进 `push_unchanged_check.txt` 供逐字复核。**逻辑含义**：拟改窗口 `484..490` 与 `print_warning`(`:495`)/`warning_store::push`(`:496`,`:500`)/`Err(...)`(`:502`,`:507`) **行区间不相交** ⇒ 报告 warnings 的来源集合（Display + AsError）**逐格不变**。

**动态旁证**（锚上，`tl_warning_states.out.txt`）：Suppress 路径（T2 第二次）不打印；Display 路径（T2 第一次）打印 `Warning: once first` + `identifier: o:1`；AsError 路径（T3）不打印只抛。与 `push` 只在 Display/AsError 一致。

## 10.4 S4 / T3 / T4 同格对照（ML 真值原样贴出）

- ML 真值文件：`docs/review/2026-12-11-l2-l7-lastwarn-wire/ml_lastwarn_states3.out.txt` — 553 B / LF 13 / CR 13 / `8FEC8AE1AE6E4702EE62D133759DEC1AAC826DF367A1B8963FC7FE4E5F02B648`；探针 `ml_lastwarn_states3.m` 的 S4 在 `:37-51`。**原样两行**（文件第 8–9 行）：

```
OUT|S4|THROW|id=MyPkg:e1
OUT|S4|msg_len=0|msg=[]|id_len=0|id=[]
```

⇒ R2026a：提升为错误**之后**读 `lastwarn` 得到 `msg=''` / `id=''` ⇒ **不记录**。

- TL 现状：新件 `tl_aserror_record.m` **用与 ML 完全相同的标识符 `MyPkg:e1`**（旧 T3/T4 用的是 `e:1`，属 ML 侧无效 identifier 族，故本次补同 id 格），锚上实跑 `EXIT=0`，`tl_aserror_record.out.txt`（225 B / LF 9 / CR 0 / `F6B0670DE05B5ABB1EAD4661B5C2C31F18A4947C2AEF074DC3C619B1373202FA`）第 5 行：

```
OUT|A1|QUERY|id=[MyPkg:e1]|state=[last]
```

⇒ TL 现状：提升为错误**仍被记录**（与 ML 反向，§3 第二行成立，现为**同 identifier** 的实测）。**改后预期**：A1 应变为 `id=[]` / `state=[none]`。
- 控制格 A2（同 id、Display 模式）：`OUT|A2|QUERY|id=[MyPkg:e1]|state=[last]` ⇒ Display 记录，改后**仍记录**（不许误伤）。

## 10.5 「MANAGER 不随执行重置」方向订正（原 §1 末行补充，原句不删）

- **进程起点必须为空 —— 已证**：`impl Default for WarningManager`（`warning.rs:1013-1024`）里 `last_warning: None`（`:1021`）；锚上 D 格（进程刚起未发任何警告）`warning('query','last')` ⇒ `id=[]` `state=[none]`（`tl_querylast.out.txt`）。两条独立支撑。
- **会话内跨命令持久 —— 方向正确、非缺陷**：MATLAB 的 `lastwarn` 在会话内本就跨命令保留，故「同一进程多次 run 串状态」在 REPL/桌面会话里与 MATLAB 同向，**不应按缺陷登记**。
- **多 session / 相互独立进程 —— 本单未实测**（明写：未实测，不写「已对齐」）。代码上 `MANAGER` 是进程级 `static`（`:339`），每个进程各自一份；但「两个独立进程之间是否互不影响」「MCP 多会话是否共享同一进程」**未实跑**。

## 10.6 形态 A 的「顺带修 `m = lastwarn`」撞单订正（原 §4 该 bullet 的范围收窄）

原 §4 写「builtin 进 `is_builtin` ⇒ 顺带修掉无括号形式」。**范围订正**：通用裸调用缺口 `ctx.rs:2490-2516` 正由 `TL-L5-BARE-CALL-HIR` 取证、归 runtime-lead。**本单不碰 `ctx.rs`、不改任何 HIR 代码**；本单只在「`lastwarn` 自身改成 builtin 后，其裸形式是否可用」这一点上做**改后实跑**验证（待窗口）。同一个缺口不得被两单各修一遍，最终口径由 Leader 合并。

## 10.7 二期产物三元组（现采）

| 文件 | bytes | LF | CR | sha256 |
|---|---|---|---|---|
| `ml_lastwarn_states.m`（v1，**已加作废横幅**） | 3,086 | 84 | 0 | `2BBE0FA87853AD16B80EB6D43FE3CEFB427E7E3D2BDE19E18A873BF1EE90B1DD` |
| `ml_lastwarn_states2.m`（v2，**已加作废横幅**） | 3,045 | 96 | 0 | `D2711D154203C73BF41D3BCBC513CED21C2C1862AB53612E402D7365A85D92D7` |
| `gate_lastwarn_cells.m` | 2,063 | 64 | 0 | `61D3B6F357D3615AE9190915D8EA548013A1DC29538643B8F58D6DA967D479B3` |
| `gate_lastwarn_cells.out.txt` | 373 | 12 | 0 | `9361CD044F1E8E7A4571A6E9DFE75C2F0DAC0174BCE0518DEDAABF9A7ED9A2EF` |
| `gate_lastwarn_cells.err.txt` | 25 | 2 | 0 | `1CE5DB8A8C998C58C1692382D4AF69759185FA04638DD76D1AFD2B5475A61303` |
| `tl_aserror_record.m` | 1,154 | 35 | 0 | `4E57785E96BB94CCDBD4C5F101A43E9DD39BAD26125960212F25DF05E0060264` |
| `tl_aserror_record.out.txt` | 225 | 9 | 0 | `F6B0670DE05B5ABB1EAD4661B5C2C31F18A4947C2AEF074DC3C619B1373202FA` |
| `tl_aserror_record.err.txt` | 59 | 3 | 0 | `A22B474B6041132531EFC9BDDDC084FF9B5258F6162A0C90ED0D99D314264406` |
| `push_unchanged_check.txt`（机检输出） | 1,639 | 44 | 44 | `0D039AD0A712CE26E00261CA19B45F72B82C24EA7545464FDC5F9234460C5F86` |
| `_push_check.ps1`（机检脚本） | 2,539 | 49 | 0 | `3BB4EA6004D1B57B6180C554B501C3AEFD6E020B50224D6AC46EA00C0FC00849` |
| `_run_probe.ps1`（探针运行器） | 687 | 12 | 0 | `B63CE4FDCB132540F38BE33E3E92EF6DD0BFACF34E1FD488CF1E1B61601C5FA9` |
| `_triples.ps1`（三元组现采） | 460 | 10 | 0 | `87DBD05C4233FFB95B84929C00D1AE1F4DFD191C2C4AD4489F57FBB01BC22724` |

（`push_unchanged_check.txt` 由 PS 5.1 `Set-Content -Encoding UTF8` 写出，故 LF=CR=44；其余新增 `.m`/`.out` 为 LF、CR=0。）

## 11 二期结论（对 §8 的增补，§8 原句不删）

**GO-WITH-RISK 不变**（一期只读闭环 + 二期三项补证完成；**构建窗口仍未开、改码仍未做**）。

- 三项补证全部完成且可机检：①受影响格全集 = 7 个门禁格（改后逐格不变，锚上实跑为据）+ 1 个真值格 L05（由错转对）；②`push` 不挪由行区间不相交机检 PASS 支撑；③S4 的 ML 真值已按路径+sha 原样贴出，并有同 identifier 的 TL 实测反向对照。
- 仍挂账：**构建窗口**（Leader 批）、**L05 是否算「推定」**（§5 仍按推定记，本段不改其档）、**多 session / 独立进程**（未实测）、**builtin 与同名 m 谁生效**（未验证）、**未跟踪 stub 删留**（Leader 已裁：保留不删，归待用户裁第 8 项）。

## 12 开窗前文字补两条（Leader 03:06 要求；只追加）

### 12.0 口径：两条链、两个文件，不混

| 文件（全路径） | 体量链 | 状态 |
|---|---|---|
| `docs/review/2026-12-11-l2-base-api-lastwarn-nargin/REPORT.md` | 22,759 → 26,846 B | 已结（§11 追加订正） |
| `docs/review/2026-12-11-l2-l7-lastwarn-wire/REPORT.md` | 13,037 → 23,926 B（本节追加后再变） | 本单，进行中 |

以后所有体量/行数报数**一律带全路径**。

**活文件自指**：本文件**不记录自身 sha/字节数**（§9 / §10.7 两表均无 `REPORT.md` 行）——`sha = f(内容含 sha)` 无解。本文件三元组只在**外部载体**（交付消息 / 冻结后的台账）记录。

### 12.1 `[a b]` 的口径：每格两个数分别是什么断言

`y` 是 **1×2 double**（`isempty`/`strcmp` 的 logical 参与 `[...]` 拼接被提升为 double）；门禁 `compare:["y"]`、`tol:0`，逐元素比。

| 格 | y1 是什么断言 | y2 是什么断言 | 本次实测 |
|---|---|---|---|
| N1 | `numel(lastwarn())` = 返回 char 的**字符数**（空 char ⇒ 0） | `isempty(lastwarn())` = **是否为空**（真 ⇒ 1） | `[0 1]` |
| N2 | `numel(m)` = 第 1 输出（msg）字符数 | `numel(id)` = 第 2 输出（id）字符数 | `[0 0]` |
| N3 | `numel(o)` = `o=lastwarn('')` 返回值的字符数 | `strcmp(class(o),'char')` = **类型是否 char** | `[0 1]` |
| B1 | 同 N1 的 y1 | 同 N1 的 y2 | `[0 1]` |
| B2 | `isempty(m)` = msg 是否为空 | `isempty(id)` = id 是否为空 | `[1 1]` |
| A1 | 无 y1/y2 数值；断言是「`[m,id,j]=lastwarn()` **必须报错**」 | 同左 | ERR `RunMat:TooManyOutputs` |
| A2 | 无 y1/y2 数值；断言是「`lastwarn('a','b','c')` **必须报错**」 | 同左 | ERR `RunMat:TooManyInputs` |

⇒ `[0 1]` 读法是「msg/id 长度 = 0 **且** 该值为空」，**不是**「0 个警告、1 个空态」之类的猜读。

### 12.2 §10.2 的真结论：**门禁不覆盖本改动**（写死这一句）

- 上表 7 格**改前 = 改后 = R2026a 真值**：N1–N3/B2 每格先 `lastwarn('')` 清空再读，B1 发警告后**立刻清空**再读，A1/A2 只测 arity ⇒ **这 7 格对「记录条件是否改成 `Display | Suppress`」零判别力**。
- 因此：**门禁不覆盖本改动**。`toolbox_compare` 全绿**不能**作为「lastwarn 已对齐」的证据；本次改动的判别证据只能来自 §10.4 的同 identifier 对照、L05/S1/S7 真值格，以及开窗后的验收件。
- 与「待用户裁第 7 项：是否新增一格『发警告后不清空直接读』」是同一件事的两面：不加格 ⇒ 该缺口永久无门禁覆盖；加格 ⇒ 改门禁分母，须用户批。

### 12.3 开窗后验收追加项（不预付，改完再交）

1. 新增交付件 `post-change-report-warnings.txt`：跑一个**带 warning 且必须含抑制态**的用例（`warning('off',id)` 后对同 id 发警告），把 **report 的 warnings 集合**（来源 = `warning_store`）与改前**逐格**比。
2. **基线**：现在（未改）先用同一用例采一次，记集合 + 三元组；改后在同名件再采一次，**逐格比，允许变化格数 = 0**。
3. **口径**：集合按 `(identifier, message)` 有序对逐条列，**条数与内容都比**（只比条数不够）。
4. 定位说明：§10.3 是**静态**结论（证明「没改到 push」），**不构成行为断言**；本条才是行为验收。

## 13 构建前 API 侦察结论（只读；未开窗、未写码；含一条 R8 自纠）

### 13.1 多输出 builtin 撑得住（已证，读源码）

| 问题 | 答案 | 依据 |
|---|---|---|
| 0/1/2/3 个输出怎么拿 | `crate::output_count::current_output_count() -> Option<usize>` | `runmat-runtime/src/output_count.rs:46-57` |
| 怎么返回多输出 | `Value::OutputList(Vec<Value>)`；0 输出返回空 `Vec` | `runmat-value/src/value.rs:41`；先例 `array/creation/ndgrid.rs:205-232` |
| 需要补位怎么办 | `output_list_with_padding(count, outputs)` | `output_count.rs:63-71` |
| builtin 函数签名 | 同步 `fn(args: Vec<Value>) -> BuiltinResult<Value>`（`warning` 即此形） | `diagnostics/warning.rs:412` |
| 新 builtin 要手改注册表吗 | **不要**，`inventory` 自动收集 | `runmat-builtins/src/lib.rs:671-678` |
| `builtin_name_is_known` 会自动看到吗 | 会（`builtin_catalog_entry_by_name` 或 `builtin_function_by_name`） | `runmat-builtins/src/lib.rs:706-708` |
| arity / 类型怎么拦 | 在 fn 内自查；类型面用 `Value::CharArray` / `Value::String`，其余报错 | 与 `warning` 的 `value_to_string` 同路子 |

### 13.2 **结构性阻塞：形态 A 照现在写法等于白改**（R8 自纠，原 §4 判断作废）

**新证据（读源码，已证）**：
- HIR 名称解析顺序：`resolve_scoped_function_name`（`ctx.rs:3222`）→ **`external_function_names`（`:3227`，toolbox 函数在此）** → `known_project_symbols`（`:3246`）→ 才轮到 **`is_builtin`（`:3240`）**。
- toolbox 挂载：`tl-kernel/src/lib.rs:169-195 mount_toolbox` 对 `collect_toolbox_dirs`（`:600-624`，**只跳过 `.` 开头的目录**）返回的每个子目录做 `addpath`。

⇒ `toolbox/ml_lang_lastwarn/` 一定在搜索路径上，`lastwarn.m` 一定进得了 external 解析面，**m stub 永远压在 builtin 前面**。因此「加一个 runtime builtin 让它自然优先」**不成立**，改了也是零行为变化。

**R8 订正**：§4 形态 A 的「builtin 进 `builtin_name_is_known` 后自然优先」**作废**；该判断只在「HIR 先查 `is_builtin`」的前提下成立，而实际顺序相反。保留原句，此段为订正。

### 13.3 三条路线（未裁，未动手）

- **O1（建议）**：stub **不删**，`toolbox/ml_lang_lastwarn/lastwarn.m` 改名 `lastwarn.m.disabled`（同目录、内容不动、不再被解析）⇒ builtin 生效。副作用：`docs/parity-base-matlab.md:1778` 仍指旧路径，需另改（文档不属本单）。
- **O2**：stub 留原位，改为调用新隐藏 builtin（如 `__tl_lastwarn`）读真实状态；arity/类型留在 m。代价：实现路线回到 m stub，且裸调用缺口仍归 `TL-L5-BARE-CALL-HIR`。
- **O3**：改 HIR 解析顺序让 builtin 优先——**越界**（`ctx.rs` 属 runtime 单），不做。

### 13.4 `post-change-report-warnings.txt` 的改前基线（锚 `E223E4F4`，现在采集）

- 探针 `report_warnings_probe.m`（Display / Suppress / AsError 三态各发一条），锚上 `EXIT=0`。
- 原始 stderr `report_warnings_probe.err.txt` 三行原样：`Warning: display-msg-one` / `Warning: promoted-msg-three` / `[VM 30.0 ms]`。
- 抽取件 `report-warnings-baseline.txt` — 127 B / LF 5 / CR 5 / `221EF58B5545DE38681C9B1F98C6E32D5D0730BC93444CF076C9CCEBB1ADCA41`；集合 `COUNT|2`，`CELL|1|display-msg-one`、`CELL|2|promoted-msg-three`。
- **判别力**：抑制态那条**不在集合里**（`warning_store::push` 只在 Display/AsError）。改后若抑制态混进来、或 Display/AsError 少一条，`(identifier,message)` 逐格比就 >0 —— 这条是行为断言，不是静态论证。

### 13.5 本节新增件三元组

见 §14（已现采，本节只登记语义与基线指纹）。

## §14 O1 落地：代码已写（未构建）+ 附件三元组

### 14.0 状态

- **O1 已裁**（Leader 03:15）：stub 改名 `lastwarn.m.disabled`，保留文件、退出解析；O2/O3 否决。
- **代码已写，未编译、未构建、未开窗口**。`warning.rs` 已改（记录条件 + 两个 `pub(crate)` 访问器），新增 `diagnostics/lastwarn.rs`，`mod.rs` 加 `pub mod lastwarn;`。
- §13.3「未裁，未动手」**作废**，由本节取代。

### 14.1 改名取证（判据⑰：可回取）

- 前置记录件 `lastwarn-m-before-rename.txt` — 551 B / LF 15 / CR 15 / `E18B7CF601F57C7585580D863582202B85864CD036433495597EE4CC096DB01D`，内含 PRE/POST 全字段。
- PRE：`toolbox\ml_lang_lastwarn\lastwarn.m` — 592 B / LF 18 / CR 0 / `00A09A3E9EF282D53BAD7C22DB92970FB2C179E13809E3A23512B86078BEBF47` / mtime UTC `2026-11-22T08:02:14.5422553Z`。
- POST：`toolbox\ml_lang_lastwarn\lastwarn.m.disabled` — 592 B / LF 18 / CR 0 / **同一 sha** / **同一 mtime**。
- 记录：`OLD_PATH_EXISTS_AFTER|False`、`CONTENT_IDENTICAL|True`（改名不动内容、不动 mtime）。
- 执行器 `_rename_stub.ps1` — 1,727 B / LF 44 / CR 0 / `3AF15A29808B0C418BC616EDED537492ADE1C4EAD13E6AC7248FEE24B21BA792`。

**14.1.1 回滚（03:26 Leader 指令）**：`lastwarn.m.disabled` → `lastwarn.m` 已改回。理由：新 exe 落地前 m 停用会让 `tests/toolbox_cases/lang.json` 的 7 个 `lastwarn` 门禁格由 PASS 变 ERR，而另有 4 个成员随时可能触发对拍；这中间的红是人为造的假红。回滚后 592 B / LF 18 / CR 0 / 同一 sha `00A09A3E…BEBF47` / 同一 mtime `2026-11-22T08:02:14.5422553Z`，`.disabled` 不存在。回滚记录件 `lastwarn-m-restore-20261211.txt` — 392 B / LF 7 / CR 7 / `B29C6ACF4DF03549B855EE7244C44508C2A85AD4DAE1C010023E4F1B51C18FE7`。**开窗时再改一次**（两条 rename 换零假红）。

### 14.2 全树引用清单（字符串 `ml_lang_lastwarn`）

**零命中**（逐目录 grep 实测，非「grep 没命中」口头结论）：`crates/`、`apps/`、`tools/`、`tests/`、`toolbox/`（除该目录自身）、`third_party/`（`*.rs`）、`demos/`、`packaging/`、`repro/`、`frozen/`，以及根级 `AGENTS.md`、`plan.md`、`CHANGELOG.md`、`README.md`、`RUN_REPORT.md`。

`docs/` 下命中分三类：

1. **活指针 1 处**：`docs/parity-base-matlab.md:1778`（`lang` / `toolbox-m` 实现列）。**本单不动**，转 platform 改（文档单一写者制）。
2. **生成快照 1 处**：`docs/review/2026-12-08-parity-refresh/parity_rows.json:12007`（`"impl"` 字段），与 (1) 同源旧快照，不属本单，刷新与否报 Leader 定。
3. **历史证据 20 处**：`mtree_pre_fmt3.tsv` / `mtree_T_FMT*.tsv` / `TREE_ELFUN2*.txt` / `TREE_ELFUN3*.txt` / `TREE_ELFUN6.txt` / `CENSUS_M.txt` / `git_status_toolbox.txt` / `toolbox-tree-before(spfun|after-spfun).tsv` / `M-BASELINE-20261210.txt` / `M-AFTER-2026121{0,1}.txt`，另有本单与上游单两份 `REPORT.md`。全部是**过去时冻结快照/叙述**，按判据⑰不改。

### 14.3 实现文件三元组

| 文件 | 改后 | 改前 |
| --- | --- | --- |
| `third_party\runmat\runmat-runtime\src\builtins\diagnostics\warning.rs` | 59,015 B / LF 1609 / CR 0 / `332B4AF509E0E861ED2069864B4F8CD0630CE09FE79AFF4B3B837B4755EA87CF` | 58,181 B / `79FE7DBA28AA9A07495B8798A622253667DE96BFAB07BC063A423D00C46D0AD0` |
| `...\diagnostics\lastwarn.rs`（新） | 7,663 B / LF 209 / CR 0 / `D7989DD50EF67F44BFF8F881E2C690CB93E5A7740188A17DC972375E1021B89D` | — |
| `...\diagnostics\mod.rs` | 212 B / LF 9 / CR 0 / `5E2F0C1665E6694FE06F7910E252B799BD11ECC9F282CB03EA4CA6F36DA6B45C` | 加一行 `pub mod lastwarn;` |

改动点：

- 记录条件 `:503`：`matches!(action, WarningAction::Display | WarningAction::AsError)` → `... Display | WarningAction::Suppress`，`:504` 记录调用不变。
- 新增模块内访问器：`pub(crate) fn last_warning_snapshot()`（`:356`）与 `pub(crate) fn replace_last_warning(next)`（`:363`）——`WarningManager` 类型仍私有，未扩大可见性到类型级。
- `warning_store::push` 两处（`:513` / `:517`）与 `print_warning`（`:512`）**原地未动**（机检见 14.4）。

### 14.4 改后机检（`push_unchanged_check_post.txt`）

- 件：1,997 B / LF 51 / CR 51 / `211EE1F12922FA70152E82E47910F58DA205135A76991B9FDBF85B6B0E9724E9`（UTF-8 带 BOM、CRLF，由 `Out-File -Encoding utf8` 写出；本 `REPORT.md` 为 LF，两种口径不互比）。
- 结果：`GUARD_LINES=503`、`PUSH_LINES=513,517`、`RECORD_CALL_LINES=504`、`PRINT_WARNING_LINES=512`；`CHECK_1..7` 全 `PASS`，`OVERALL=PASS`；件内贴 `500..530` 原文。
- 口径变更：`_push_check.ps1` 改为**按文本定位 guard**（不写死行号），故改前/改后同脚本可跑；改前固定行号版原样留存为 `_push_check_preexec.ps1`（2,505 B / LF 49 / CR 0 / `932D464C16C4B1FE437CED20176A3AAB99C87DA31AF8C75A074D7E4060869A51`），**只在 `79FE7DBA…` 上有效**。升级后 `_push_check.ps1` — 3,280 B / LF 63 / CR 0 / `908575EF40425A445A341C0EB908A754A2895308091042D854E58BF01EF0E570`（§10.7 记的是旧脚本三元组，对旧脚本仍成立）。
- **定级**：机检仍是「观测语句不在 guard 内」的静态/结构断言；行为断言靠 14.7 的 `post-change-report-warnings.txt`。

### 14.5 `ctx.rs` 两处澄清（回应 Leader 03:15）

同一文件 `runmat-hir/src/lowering/ctx.rs`，**两个阶段的函数，不是同一段逻辑**：

- `:3183 fn call_for_name` —— **调用点被叫方解析（带括号调用）**：`:3222 resolve_scoped_function_name` → `:3227 external_function_names` → `:3246 known_project_symbols` → `:3240 is_builtin`。**m 压过 builtin 的证据在此**。
- `:2451 fn lower_expr_semantic` → `:2455 fn lower_expr_semantic_requested` —— **表达式降级**：`:2472-2516` 是 `AstExpr::Ident`（**裸标识符、无括号**）分支，`:2494 is_builtin(name)` 在此，末尾 `:2513-2515` 报 `undefined variable`。**裸调用缺口的证据在此**。

结论：`:2494-2516` 与 `:3222-3246` **不可互换引用**。前者管裸名，后者管带括号调用；两处都查 builtin，但阶段不同 ⇒ 本单阻塞归后者，`TL-L5-BARE-CALL-HIR` 归前者。

### 14.6 结构性事实（转 platform 定号，本单不改）

> `toolbox/` 下每个**非点开头**子目录都会被加进搜索路径 ⇒ 该目录里的 `X.m` 永远压过同名 builtin `X`；因此「新增 builtin 取代 m 实现」在不先让 m 退出解析的前提下**恒为零行为变化**，且门禁会全绿。

证据：`crates/tl-kernel/src/lib.rs:169-195`（`mount_toolbox`）+ `:600-624`（`collect_toolbox_dirs`，仅跳过 `.` 开头目录）+ `ctx.rs:3227` 先于 `:3240`。

### 14.7 待办（窗口后行为验收）

- 等 runtime `IMAG` 关窗后开我的构建窗口（按占用排）；关窗后立刻采 exe bytes + sha256。
- `tl_lastwarn_semantics.m`（2,381 B / LF 84 / CR 0 / `C5A775F4615808D0763506329F7E13F0981987496DBEBE050CC683A5ABD7ECEA`）七格：P1 抑制态必须读到 `suppressed msg` + `MyPkg:s1`（**证明真走到 builtin**）；P2 `lastwarn('onlymsg')` 清 id；P3 `lastwarn('')` 返回清空前 msg；P4 双参设置；P5 `lastwarn(5)` 必须报错；P6 Display 仍记录；P7 AsError 必须 `state=[none]` 且不记录。
- `gate_lastwarn_cells.m` 七格与改前逐字比（`[0 1]` 口径同 §12.1）；`tl_aserror_record.m` A1 必须由「THROW + 记录」变「THROW + 不记录」；`report_warnings_probe.m` 与 `report-warnings-baseline.txt` 逐 `(identifier,message)` 比，允许变化格数 = 0。

## §15 撤回（Leader 03:28 指令）：in-tree 三处已撤，补丁移出 `third_party`

### 15.0 为什么撤

把**未编译**的 in-tree 改动留在树里，runtime 的窗口构建的是整棵树：`lastwarn.rs` 只要有一个编译错，它的窗口会红在**一批它从没碰过的文件**上，责任归因比「假红」更难查。且不能用 `cargo check` 去赌——会抢 `target` 目录锁，等于给正在跑的窗口添堵。

### 15.1 撤回结果（`git checkout --` 两文件 + 删除新增文件）

| 文件 | 撤回后 | 撤回前（我的改动） |
| --- | --- | --- |
| `...\diagnostics\warning.rs` | **58,181 B / LF 1592 / CR 0 / `79FE7DBA28AA9A07495B8798A622253667DE96BFAB07BC063A423D00C46D0AD0`（＝改前值，逐字节对上）** | 59,015 B / `332B4AF5…87CF` |
| `...\diagnostics\mod.rs` | **194 B / LF 8 / CR 0 / `29F394AF3EED77B151DADFD0AD458C4A04009D7B1EF1F3BDF802EFB6837FF234`（改前值，此前未单独报，此处补报）** | 212 B / `5E2F0C16…B45C` |
| `...\diagnostics\lastwarn.rs` | **已删除**（`LASTWARN_RS_EXISTS=False`） | 7,663 B / `D7989DD5…B89D` |

`git status --porcelain -- third_party/runmat/runmat-runtime/src/builtins/diagnostics` → **空**（目录回到干净）。`third_party/runmat` 全树另有 40 条 `M` 是他人在途改动，**与本单无关**，未动。

### 15.2 补丁落盘（`third_party` 之外，自己窗口再落）

- `patch\diagnostics.diff` — 2,340 B / LF 49 / CR 49 / `A83711B6A92E6E9F3609FBF65563C6082C6BC58CCD464F0474B8F1AA84D018C4`（`git diff` 原样，覆盖 `warning.rs` + `mod.rs`）。
- `patch\lastwarn.rs.new` — 7,663 B / LF 209 / CR 0 / `D7989DD50EF67F44BFF8F881E2C690CB93E5A7740188A17DC972375E1021B89D`（与 §14.3 的新增件同一 sha，内容未变）。

### 15.3 作废与保留

- §14.3 表里三处 in-tree 的「改后」值**作废**（SUPERSEDED-BY §15），仅作补丁内容指纹保留。
- `push_unchanged_check_post.txt` 针对的是**已撤版本**，只证明「补丁本身满足 push 不动」；**改后机检必须开窗落码后重跑**。
- §14.7 的验收格不变。

### 15.4 纪律（Leader 立的账）

`改 in-tree 源码一律四步：临时文件 → 自检 → 刷 mtime → rename`；**违反即令回滚**。我已违反一次（直接落盘 `write_file`/`edit_file`），已按令回滚，认账。

## §16 等窗三件事（零 in-tree footprint）：基线复核 / rename 就绪暂存 / API 侦察

### 16.1 抑制态基线复核（锚 `E223E4F4`，03:32 重跑）

- 重跑 `report_warnings_probe.m`（锚校验通过：180,822,528 B / `E223E4F4…2396`，`EXIT=0`），抽取到**新件** `report-warnings-baseline-recheck.txt`（不改基线件）。
- 结果：127 B / LF 5 / CR 5 / `221EF58B5545DE38681C9B1F98C6E32D5D0730BC93444CF076C9CCEBB1ADCA41`，与 `report-warnings-baseline.txt` **逐字节相同**（`IDENTICAL=True`）；集合仍是 `display-msg-one` + `promoted-msg-three`，抑制态**不在**集合里。
- 口径：这是「同一锚、同一探针、隔一轮重采」的复现性证据；不代表「改后仍相同」，改后比法是 §16.4。

### 16.2 rename 就绪暂存（`patch\stage\`，在 `third_party` 之外）

由 `_stage_build.ps1` 从**当前（已回滚）文件**派生，只替换两处 guard/accessor 与一行 `pub mod`：

| 暂存件 | 三元组 |
| --- | --- |
| `stage\warning.rs` | 58,968 B / LF 1609 / CR 0 / `839135C528AE84AE6ECFBD968B086A10A609707996050221A3480B5E240A27C3` |
| `stage\mod.rs` | 212 B / LF 9 / CR 0 / `5E2F0C1665E6694FE06F7910E252B799BD11ECC9F282CB03EA4CA6F36DA6B45C` |
| `stage\lastwarn.rs` | 7,670 B / LF 209 / CR 0 / `1ACA293652D15F2E92AA1BEAB7C6F814EE99B349E6619C1375FF5BC34F27FB23` |

- 自检标记全 True：`MARK_GUARD`（`Display | Suppress`）、`MARK_ASERROR_GONE`、`MARK_SNAPSHOT_FN`、`MARK_REPLACE_FN`、`MARK_PUSH_COUNT2`（仍是 2 处）、`MARK_MOD_LASTWARN`、`MARK_LW_NAME/DESCRIPTOR/OUTPUTLIST/OUTCOUNT/STRING_ARG`。
- 一处口径修正：`stage\lastwarn.rs` 把 `build_runtime_error(message)` 改成 `build_runtime_error(message.into())`，与错误构造器具体 bound 解耦（`impl Into<String>` 参数不能保证同时满足 `Display`/`ToString`）。
- 旧件 `lastwarn.rs.new`（7,663 B / `D7989DD5…`）保留为**撤回前那一版**的指纹，不复用。
- 踩坑记录：暂存构建脚本里 `` `reset` `` 的反引号被 PowerShell 当转义，产出 `CR` 1 个、`LF` 不变——靠三元组 `CR0`→`CR1` 才发现；已改为无反引号正文并重建（现 `CR 0`）。

**四步执行器** `_stage_apply.ps1` 已就绪：①staged→`<target>.tmp` ②自检（标记 + 字节数，失败即 `ABORT` 且不碰目标）③刷 mtime ④`Move-Item -Force` 覆盖，末了打印落盘后三元组与 `MATCH_STAGED`。**未运行**（须在窗口内）。

### 16.3 API 侦察（逐项现读源码，非记忆）

| 约定 | 证据 | 结论 |
| --- | --- | --- |
| 取请求输出数 | `runmat-runtime\src\output_count.rs:46-57` `current_output_count() -> Option<usize>` | 成立 |
| 多输出返回 | `Value::OutputList(Vec<Value>)`；`output_count.rs:63-71 output_list_with_padding` | 成立 |
| 0 输出返回空列表 | `runmat-vm\src\call\builtins.rs:574-576` 同款 `Value::OutputList(Vec::new())` | 成立 |
| 文本标量判定口径 | `runmat-vm\src\call\builtins.rs:606-610` `CharArray{rows==1} => data.iter().collect()` / `StringArray{data.len()==1}` | 与暂存件 `text_scalar` 同构 |
| `CharArray` 字段 | `runmat-value\src\array\character.rs:4-10` `data: Vec<char>`、`rows: usize` | 成立 |
| `with_identifier` 收 `&str` 也收 `String` | `dispatcher.rs:105` 传字面量；`interaction.rs:87` 传 `.to_string()` | 两种都行 |
| `accel = "metadata"` | `runmat-macros\src\lib.rs:366-379` 未知 tag 落到 `_ => quote!{}` 被丢弃 | 无害但也**不产生 accel tag**（与 `warning` 一致） |
| 只 `name` 是必填属性 | `runmat-macros\src\lib.rs:192-197` 仅 `name` 做 `expect` | 其余属性可选 |
| 注册靠 inventory | `runmat-builtins\src\lib.rs:671-708` | 无需手改注册表 |

未坐实（明写未实测）：新 builtin 在 HIR `is_builtin` 上是否**立刻可见**、「`descriptor`/`keywords` 对新名字的目录指纹有何影响」——两者都只能靠一次真编译 + 实跑确认，**不能靠读码断言**。

### 16.4 两处外部订正（platform 03:31 通报，已核）

1. **解析顺序订正（R8）**：§13.2 写的 `known_project_symbols(:3246)` 先于 `is_builtin(:3240)` **是错的**。真实顺序：`:3222 resolve_scoped_function_name` → `:3227 external_function_names` → `:3235 method_like_syntax` → `:3240 is_builtin` → `:3246 known_project_symbols`。核心结论不变（external 在 builtin 之前 ⇒ m 压过 builtin）。原文保留，此处为订正。
2. **K84 已定号**：platform 写入 `docs\gaps.md:1006`（228,735 B），并把「同名 m 与 builtin 共存谁生效」记为**未覆盖（无行为实测）**——与本单口径一致：代码行号只能证明解析顺序，不能证明运行时行为。
3. **`.disabled` 不在位**：结单 note 一律按「`lastwarn.m` 在位、592 B / `00A09A3E…BEBF47`、mtime 2026-11-22T16:02:14.542」写；停用窗口 03:18:36–03:28 的人工红由 platform 登记在 `docs\testing\gates-semantics.md:639`。

### 16.5 两道落盘判据（Leader 03:41 + platform 03:39 给的，可执行形态）

**判据一：改单 = 只有三处变（before/after 两份 status 判等）**

`third_party/runmat` 下有 40 条他人累积 `M`，只看「`diagnostics` 目录空不空」分辨不出谁改的。做法：

- 落盘**前**采 `status-before-20261211-0341.txt`（本件已采）：40 条 / 2,732 B / LF 40 / CR 0 / `E4318A0EFB5FAC3717601C6A73159AC0F29E7BD0FE825E234C1F2942E0E6C347`。
- 落盘后采 after，由 `_status_gate.ps1` 判：`ADDED_COUNT==3`（`warning.rs`=` M`、`mod.rs`=` M`、`lastwarn.rs`=`??`）、`REMOVED_COUNT==0`。
- **只有** `ADDED=3 / REMOVED=0` 且三条形态对，才允许继续往下采新 exe 指纹；否则按「树被动过」处理。

**判据二：声称「builtin 生效」必须同时出示 A 与 B**（platform 03:39 钉的实验纪律）

- **A：该 exe 内含该 builtin**（例：`findstr` 打 exe，见 `lastwarn: too many input arguments`）；
- **B：该 `.m` 已退出解析**（`toolbox\ml_lang_lastwarn\` 下无 `lastwarn.m`）。
- 缺 A ⇒ 测的是「m 能被解析」；缺 B ⇒ 测的是「builtin 能工作」；**两者都不是优先级证据**。
- 已知事实：锚 `E223E4F4` **不含** `lastwarn` 内建（platform 正负对照：裸名 ABSENT、`lastwarn: too many input arguments` ABSENT、阳性 `warning: invalid input arguments` PRESENT、随机串 ABSENT）⇒ 「锚上 `lastwarn` 走 m」成立，但原因是**没有 builtin 可选**，不能拿来证明「有 builtin 时 m 仍赢」；「同名共存谁生效」按未覆盖记（`docs\gaps.md:1018`）。
- 本单 P1 抑制态格（`suppressed msg` + `MyPkg:s1`）**不能单独当 A**：它只证明「有东西在工作」；A 的证据必须是 exe 字符串核对。

### 16.6 一条未复现说法的留痕（防止后来人当结论）

我在过程中说过「`git diff --no-index NUL <file>` 在部分版本会把 `NUL` 当路径、可能给出空 diff」。**该说法未复现，platform 03:47 实测否掉**：本机 MinGit 2.55.0.windows.5 下 `NUL` 与 `/dev/null` 结果**完全相同**（`EXIT=1`、347 字符），且有正向对照（比另一文件 437 字符）证明通道有效，故**不立号**。

- 本 `REPORT.md` 正文**从未**把该说法写成结论（本段之前全文无 `NUL` / `no-index` 字样，可核）；
- `_regen_diff.ps1` 保留 `/dev/null` 的理由仅为「跨版本稳」，**不等于** `NUL` 是缺陷；
- 同文件里「NUL base」的过期注释 03:48 已改正（1,662 B / LF 34 / CR 0 / `5667F6B846…31194F27`）。
- **本段纯追加自证（指针）**：见外部件 `_selfproof-16.6-removed.txt`；把 §16.6 整段截断后应回到 **47,917 B / LF 494 / CR 0 / `C0B9B7CA2BBF658270099AD242826AC8633F6D61B96CEE5987EE8AEA2A536AF8`**。本句写在段**内**，截断时随之消失，故不构成自指；自证件内部不写它自己的 sha。

## 17. 等窗期产物补记（§16 新件三元组 · L05 预期表 · A1/A2 pre-baseline）

本节全部在**构建窗口未开、`third_party` 零足迹**的前提下产出：只写本单元目录，未碰任何 `.rs`，未启任何构建。§17 与 §16.6 同理为纯追加段，自证指针写在 §17.7 段内。

### 17.1 §16 新增件的三元组（此前只报过名字与部分数字，此处一次补全）

报数口径：`BYTES` = `ReadAllBytes().Length`；`LF`/`CR`/`LONE_CR` 分列（只报 bytes+sha 会漏掉静默 CR 类坑，坑 97 即为例）；`LONE_CR` = 不被 LF 跟随的 CR。

| 文件 | BYTES | LF | CR | LONE_CR | sha256 |
|---|---|---|---|---|---|
| `_status_gate.ps1` | 2,211 | 35 | 0 | 0 | `B44FAEF741872D5804E64C51F97935A279E8C7A9C0979113D535DD0D78BCF4B0` |
| `_stage_apply.ps1` | 3,134 | 60 | 0 | 0 | `24573C09248C29FD8EF0680BDEF9C311A479E6D266CAE0C5F985D667D24B7449` |
| `_sha_gate.ps1` | 5,585 | 130 | 0 | 0 | `93AC40443B790469E046A7DFBEB34E177A348193A9DDE556B9221B577A7044C1` |
| `_regen_diff.ps1` | 1,662 | 34 | 0 | 0 | `5667F6B84936A4484DE197A1D9A4AC2F1CFA0E6F9BD456D32E7719DC31194F27` |
| `_run_probe_ab.ps1` | 2,571 | 56 | 0 | 0 | `8FA21C69D59A7643FF0D9F6C75B2A99B214FD89A4CE233D47E19A078FA177271` |
| `sha-manifest-before.txt`（43 条） | 5,807 | 43 | 0 | 0 | `4E516D9BF1B5F94E639181BDA7F08BD2EA9E07405B47EC04FDE8FF94DDD186A3` |
| `status-before-20261211-0341.txt`（40 条） | 2,732 | 40 | 0 | 0 | `E4318A0EFB5FAC3717601C6A73159AC0F29E7BD0FE825E234C1F2942E0E6C347` |
| `report-warnings-baseline-recheck.txt` | 127 | 5 | 5 | 0 | `221EF58B5545DE38681C9B1F98C6E32D5D0730BC93444CF076C9CCEBB1ADCA41` |
| `ab-log.txt` | 154 | 1 | 1 | 0 | `11717BF1681F9155E88466086F7E32812BB876B705380D587E03B20A006C96A5` |
| `repro-97-backtick-cr.ps1` | 1,939 | 33 | 0 | 0 | `A42F1EB92BBA25EF748A7077F93EC7A3451C3B4C98FAFEE545102E9A6E46014D` |
| `repro-97-bad.txt` | 18 | 0 | 1 | **1** | `7486601EF0851EA0E38A28C9C6D99C9EA267C2156CF84784159E09D121C68529` |
| `repro-97-safe.txt` | 18 | 0 | 0 | 0 | `BD9F3EA0A88E17882936626891F0BF0341A1710CD85F823648F83EFDB5EA2BCC` |
| `_selfproof-16.6-removed.txt` | 47,917 | 494 | 0 | 0 | `C0B9B7CA2BBF658270099AD242826AC8633F6D61B96CEE5987EE8AEA2A536AF8` |

- `repro-97-bad.txt` 的 `LONE_CR=1` 就是坑 97 的物证本体：18 B 且 `LF=0`，与 `repro-97-safe.txt` **bytes 相同、sha 不同**，只有 CR 计数/码点能分辨。
- `report-warnings-baseline-recheck.txt` 与 `ab-log.txt` 各有 1/5 个 CR，属**native 进程输出捕获**（TL 侧控制台按 CRLF 写），与本报告主体 LF 并存不矛盾；两处口径都已分列。

### 17.2 L05 七格预期表 `L05-expected.tsv`

`3,741 B / LF 24 / CR 0 / LONE_CR 0 / 58707F4F25C71F727EBA880F487D6217E3256B115F42822FFF8291B20224FDCF`（此前 2,270 B / 16 行）

- **核心结论（今晚最重要的一句）**：`lang.json:105-123` 的 7 个 `lastwarn` 门禁格，**判别力 = 0/7**——每一格第一步就是 `lastwarn('')` 清空再读，记录条件根本没被触发。故「7/7 全绿」不能当作本改动的验收证据；真判据只有 `tl_lastwarn_semantics.m` 的 P1（抑制态须读到 msg）与 P7（AsError 须不记录）。
- 表头新增 8 条规矩（`EXPECT_RULES=8 | ACTUAL_RULES=8 | True`，`EXPECT_ROWS=24 | ACTUAL_ROWS=24 | True`），其中两条原样写入：**bytes 相同 ≠ 内容相同**；**bytes 不同 ≠ 文案变了**（首跑 83 B 只因 `975.0` 比 `89.0` 多一位数字）。凡 stderr 全文 sha 只能当「该次运行的快照」，不得当「文案指纹」。
- 已知风险写进表而非事后补：N3 依赖 `class('')` 仍报 `char`；A1/A2 的 identifier 打算保留但文案会变——**若门禁比文案就会翻**，标「未验证」。

### 17.3 A1/A2 pre-baseline `L05-A1A2-pre-anchor.txt`

`3,825 B / LF 38 / CR 0 / LONE_CR 0 / B89B18D641AC81D1B4BE8BA03E2E207902A09B31EDCA6E663B9A62DA31942AD9`

动机：A1/A2 承诺的是「identifier 保留、文案变」。**没有 pre 就只能判断「新文案长什么样」，判断不了「它有没有变」**——后者才是承诺能否兑现的判据。全部用冻结锚 `tensorlab-E223E4F4.exe`（180,822,528 B / `E223E4F4…2396`），**不是** `target\debug`、不是 `deps`。

改前真值（原文，未格式化、未 trim）：

| 用例 | 脚本 | EXIT | stderr | MSGLINE（首行 + 其 LF） |
|---|---|---|---|---|
| A1 | `[m,id,j]=lastwarn();` | 1 | 82 B / `0AB64B0E…97AC6` | 69 B / `5BB7353FEAC84F4BF4833D7E33A00C366796E38F0627871825AA7E1E781B4138` |
| A2 | `y=lastwarn('a','b','c');` | 1 | 81 B / `27CED61D…131C2` | 68 B / `648D9BBD764503535D2179F8A645F12518D046826EEA04C643F5AE5A68A6ADEE` |

首行原文：A1 = `Error (line 1): semantic function lastwarn expected 2 outputs, got 3`；A2 = `Error (line 1): semantic function lastwarn expected 1 inputs, got 3`（`1 inputs` 语法不通顺，但那是现态真值，照录）。

- **跑时噪声实测**：同一锚、同一脚本、4 次独立运行 → `[VM …]` 分别为 **975.0 / 72.0 / 64.0 / 89.0 ms**，文件 **83 / 82 / 82 / 82 B**。首跑 83 B 只因 `975.0` 比 `89.0` 多一位数字。故**整文件逐字 diff 是恒假判据**（在必然不同的集合上 FAIL），判据落在 MSGLINE。
- 传输两条通路交叉核对（`Start-Process -RedirectStandardError` vs `cmd.exe 2>`）MSGLINE 同 sha，排除重定向路径影响。
- verbatim 自检：两个块从报告文件里按字节反抽回来与源 `-stderr-pre.txt` 逐字节比 → A1 `True`（82 B）、A2 `True`（81 B）。

### 17.4 一条 bat 编码观测（重复发现，不立号）

本次第一次包装调用用了 **UTF-8** 的 `.bat`，`cmd.exe` 直接「系统找不到指定的路径」，**一个字节 stderr 都没产生**；同一条命令改按 ANSI/GBK（`Encoding.Default`）写就正常。留证三件：

| 文件 | BYTES | LF | CR | sha256 |
|---|---|---|---|---|
| `L05-A1-repro-bat-utf8-FAILS.bat` | 370 | 1 | 1 | `7CFB56964C02D1F7FE2F6CB401987D3ACE062E6F662E996CE3DBD1DB90A4CFCA` |
| `L05-A2-repro-bat-utf8-FAILS.bat` | 370 | 1 | 1 | `C27357F7EF5CCB7CCAF16693AF3AF5D2B5D3DBF6A7B1F6E16CA05F83FEE6F9D0` |
| `L05-A1-repro-bat-gbk-WORKS.bat` | 362 | 1 | 1 | `F5AE9F58AAC4D4802D37D8DDA222648DA32A1ECDAEA4063D0BA2D7918DB2CD9D` |

定性与定号（Leader 04:34、platform 既定口径）：「`.bat` 必须 ANSI/GBK 写」**已是既有规格**（构建形态裁决里就有），本次属**重复发现**而非新坑；且它是**报错型**（当场「系统找不到指定的路径」），不满足 R16① 静默条件，**不立号**。留证价值只在于「这条规格有多容易踩」的第二个独立观测点。

### 17.5 用户裁决（2026-12-11 04:36:24）——只登记，未执行

| # | 裁决 | 对与本单的约束 |
|---|---|---|
| ① | `TL-K13-D-UNIT-ID` 批，采用解法方案 | **硬约束：不动 L0 载荷契约**（不改 `tl-types` 载荷布局）；若「不改载荷就解不了」→ **停手报 Leader**，不自行扩大范围 |
| ② | `int16 poisson` **quiet 复刻** R2026a 静默错值 | 无警告、无报错、结果逐位一致；**不许顺手修成「正确」**（那会变成与 MATLAB 不对齐）。验收三件齐：逐元素相等 + 无 warning + exit 0 |
| ③ | 6 个豁免名 `zeros/abs/gather/full/struct/feval` 撤豁免、真实现 | `catalog\tests.rs:113-124` 断言随实现更新；**改前必须落 bytes+sha+mtime 快照**，改后给可逆性证明 |
| ④ | `max('abc')`→99 / `min('abc')`→97 保留不改 | 那是 MATLAB 真值（`max('abc')` = `'c'` = 99），回退反而错；**只登记为已核对项，不动实现** |

队列表（窗关后按序，不许插队）：1 `lastwarn` 四步落盘 + 五件自证（含 r11 首行 MSGLINE 对比）→ 2 `int16 poisson` quiet 复刻 → 3 六豁免名撤除 → 4 `TL-K13-D-UNIT-ID` 解法 → 5 `TL-K13-G4-CLOSURE-BYPASS`（建议立单跟踪、本轮不修，只登记）。**本单只做第 1 项**；②③④ 属后续单或只登记，未动任何一行实现。

### 17.6 当前状态（客观陈述）

- **静态足迹**：`third_party\runmat\runmat-runtime\src\builtins\diagnostics` 的 `git status --porcelain` 输出 **0 行**；`warning.rs` 58,181 B / `79FE7DBA…D0AD0`（已回滚原样）、`mod.rs` 194 B / `29F394AF…`、`lastwarn.rs` 不存在；无 `*.tmp` 残留。
- **待落盘件**：`patch\stage\` 三件在位（`warning.rs` 58,968 B / `839135C5…`、`mod.rs` 212 B / `5E2F0C16…`、`lastwarn.rs` 7,670 B / `1ACA2936…`），随时可走四步；**尚未运行**。
- **阻塞**：r11 构建窗独占（`cargo` PID 2892 自 04:24:43 起跑，未出 END）。按窗口纪律：一次只开一个、按占用排、我不许抢窗、不许 `cargo check` 去赌编译。
- **未实测（明写）**：新 builtin 在 HIR `is_builtin` 上是否立刻可见、`descriptor/keywords` 对目录指纹的影响、A1/A2 文案在 r11 版的确切形态——三者都只能靠真编译 + 实跑确认。

### 17.7 本段纯追加自证（指针）

追加前 `REPORT.md` = **49,051 B / LF 503 / CR 0 / `A14E1F17DBC62E05222F1A053BDFEF4373579A86B6C6DFA0C0E6D99B4D606E42`**。把 §17 整段（本节标题至本行）截断后应逐字节回到上述三元组。**指针写在本段内部**，截断时随之消失，故不构成自指；本报告不记录自己追加后的 sha（活文件不记自身度量）。

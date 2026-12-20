# TL-L2-BASE-API-LASTWARN-NARGIN 取证报告（第一期：只读取证）

- 单元：`docs/review/2026-12-11-l2-base-api-lastwarn-nargin/`
- 对拍锚（TL 侧唯一合法基座）：`docs/review/2026-12-09-l2-elfun-inv-inf/exe-frozen/tensorlab-E223E4F4.exe`
  — 180,822,528 B / `E223E4F4154B69D2ABDE47D37308CA701D70166A78ACFAD5222F0C20B67E2396`
- MATLAB 真值：`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe`，`MLVER|26.1.0.3203278 (R2026a)`（探针 stdout 第 2 行）
- TL 版本：`TLVER|0.6.2`（探针 stdout 第 2 行）
- **本单未改任何实现 / 用例 / 尺子；未开构建窗口；未跑 toolbox_compare。**

## 0 口径

1. 三元组 = `ReadAllBytes().Length` / LF / CR / `sha256`。ML 侧探针输出是 **CRLF**（LF=CR），TL 侧是 **LF**（CR=0），两者并排时按各自口径读，不互相套用。
2. 「值差」指两侧都返回了值但值不同；「双错误」指两侧都报错（含 identifier 是否相同单列）；「SAME」指两侧同值。
3. 每格独立设置状态（先清空或先显式设置），因此格与格之间不靠执行顺序。
4. 未跑到的面一律写「未测」，不写「不存在」。

## 1 交付物

| 文件 | 说明 |
|---|---|
| `ml_lastwarn.m` / `ml_lastwarn.out.txt` / `.err.txt` | R2026a 真值，lastwarn 16 格（L01–L16） |
| `ml_nargin.m` / `ml_nargin.out.txt` / `.err.txt` | R2026a 真值，nargin 16 格（N01–N16） |
| `aux2args.m` `aux0args.m` `auxvarargin.m` `aux_mixed.m` `aux_narginreport.m` `aux_script.m` `aux_warn.m` | 真值/对照用的被调用单元（两侧同一批文件） |
| `tl_lastwarn.m` / `.out.txt` / `.err.txt` | TL 侧 lastwarn 网格（**整篇不可执行**，见 §3.1） |
| `tl_lastwarn_negctl.m` / `.out.txt` / `.err.txt` | 负控：证明失败发生在**载入期**（stdout 0 B，`BEFORE` 未打印） |
| `tl_lastwarn2.m` / `.out.txt` / `.err.txt` | TL 侧 lastwarn 16 格，改用括号形式（可与真值逐格比对） |
| `tl_nargin.m` / `.out.txt` / `.err.txt` | TL 侧 nargin 16 格 |
| `tl_bare_toolbox.m` / `tl_bare_toolbox_paren.m` / `tl_bare_userfn.m` / `tl_bare_lastwarn2.m` / 各 `.out.txt` `.err.txt` | 裸调用（无括号）判别组：toolbox 函数 vs 同目录用户函数 |
| `tl_after_warn_read.m` / `.out.txt` / `.err.txt` | 决定性格：发出警告后立刻读 lastwarn |

## 2 R2026a 真值（逐格，`ml_lastwarn.out.txt` / `ml_nargin.out.txt` 原文）

### 2.1 lastwarn（16 格）

| 格 | 输入 | msg | id | 备注 |
|---|---|---|---|---|
| L01 | `lastwarn('')` 后读 | `''` (len 0) | `''` (len 0) | 无警告态 |
| L02 | `warning('MyPkg:demo1','hello world')` | `hello world` (11) | `MyPkg:demo1` (11) | |
| L03 | `warning('MyPkg:fmt','value %d of %s',5,'x')` | `value 5 of x` (12) | `MyPkg:fmt` (9) | 记录的是**格式化后**文本 |
| L04 | `warning('plain message')` | `plain message` (13) | `''` (0) | 无 id 时 id 为空 |
| L05 | `warning('off','MyPkg:supp')` 后发该 id 警告 | `suppressed msg` (14) | `MyPkg:supp` (10) | **抑制态也记录**（关键） |
| L06 | `warning('on',…)+发警告` | `restored msg` (12) | `MyPkg:supp` | |
| L07 | `lastwarn('set by user','Set:Id')` | `set by user` (11) | `Set:Id` (6) | 双参设置合法 |
| L08 | `mm = lastwarn`（单输出） | `set by user` (11) | — | |
| L09 | `lastwarn('')` | `''` / `''` | — | |
| L10 | 清空后 `warning('MyPkg:after','after clear')` | `after clear` (11) | `MyPkg:after` | |
| L11 | `lastwarn('onlymsg')` | `onlymsg` (7) | `''` (0) | **单参设置会把 id 清成空** |
| L12 | `lastwarn(1,2,3)` | ERR `MATLAB:maxrhs` 「输入参数太多。」 | | 状态不变 |
| L13 | `lastwarn(5)` | ERR `MATLAB:string`「消息文本 必须为文本标量。」 | | |
| L14 | `lastwarn('a','b','c')` | ERR `MATLAB:maxrhs` | | |
| L15 | `mm2 = lastwarn('')`（有输出参的清空） | 返回**清空前的 msg** `kept msg` (8)，清空后 `''`/`''` | | 返回值=旧 msg |
| L16 | 另一函数文件里 `warning('Aux:id1','from aux function')` | `from aux function` (17) | `Aux:id1` (7) | 跨单元也记录 |

### 2.2 nargin('<name>')（16 格）

| 格 | 输入 | R2026a |
|---|---|---|
| N01 | `nargin('aux2args')`（2 形参） | double 2 |
| N02 | `nargin('aux0args')`（0 形参） | double 0 |
| N03 | `nargin('auxvarargin')`（`varargin`） | double **-1** |
| N04 | `nargin('aux_mixed')`（1 定参 + `varargin`） | double **-2** |
| N05 | `nargin('aux_narginreport')`（2 形参） | double 2 |
| N06 | `nargin('sin')` | double 1 |
| N07 | `nargin('max')` | double 4 |
| N08 | `nargin('plot')` | double **-1** |
| N09 | `nargin('ishermitian')` | double 2 |
| N10 | `nargin('aux_script')`（脚本） | ERR `MATLAB:nargin:isScript`「aux_script 是一个脚本。」 |
| N11 | `nargin('no_such_fun_xyz')` | ERR `MATLAB:narginout:notValidMfile`「不是有效的 MATLAB 文件。」 |
| N12 | `nargin('aux2args','extra')` | ERR `MATLAB:maxrhs` |
| N13 | `nargin(5)` | ERR `MATLAB:narginout:BadInput`「参数必须为字符向量、字符串标量或函数句柄。」 |
| N14 | 函数体内 `nargin`（控制格，1 实参 / 2 实参） | 1 与 2 |
| N15 | 脚本级裸 `nargin` | ERR `MATLAB:narginout:NoStack`「您只能从 MATLAB 函数中调用 nargin/nargout。」 |
| N16 | `nargin('')` | ERR `MATLAB:narginout:notValidMfile` |

## 3 TL 现行为（锚 E223E4F4）

### 3.1 lastwarn：SAME 2 / 值差 12 / 双错误 2（16 格）

TL 侧一律**返回空**：发过警告后立刻读也是空（`tl_after_warn_read.out.txt`：`POSTWARN|numel=0|msg=[]`、`POSTWARN2|numel_m=0|numel_id=0`，同次运行里 stdout 上已打出 `Warning: ttt` / `identifier: MyPkg:t`）。

| 格 | R2026a | TL | 判定 |
|---|---|---|---|
| L01 | `''`/`''` | `''`/`''` | SAME |
| L02 | `hello world`/`MyPkg:demo1` | `''`/`''` | 值差 |
| L03 | `value 5 of x`/`MyPkg:fmt` | `''`/`''` | 值差 |
| L04 | `plain message`/`''` | `''`/`''` | 值差 |
| L05 | `suppressed msg`/`MyPkg:supp` | `''`/`''` | 值差 |
| L06 | `restored msg`/`MyPkg:supp` | `''`/`''` | 值差 |
| L07 | OK 设置成功 | ERR `RunMat:TooManyInputs`「semantic function lastwarn expected 1 inputs, got 2」 | 值差（TL 拒绝合法用法） |
| L08 | `set by user` | `''` | 值差 |
| L09 | `''`/`''` | `''`/`''` | SAME |
| L10 | `after clear`/`MyPkg:after` | `''`/`''` | 值差 |
| L11 | `onlymsg`/`''` | `''`/`''` | 值差 |
| L12 | ERR `MATLAB:maxrhs` | ERR `RunMat:TooManyInputs` (expected 1, got 3) | 双错误，identifier 不同 |
| L13 | ERR `MATLAB:string` | **NOERR** | 值差（TL 少拦：`lastwarn(5)` 静默通过） |
| L14 | ERR `MATLAB:maxrhs` | ERR `RunMat:TooManyInputs` (got 3) | 双错误，identifier 不同 |
| L15 | 返回旧 msg `kept msg` | 返回 `''`（且 L15a 双参设置本身被判 `TooManyInputs`） | 值差 |
| L16 | `from aux function`/`Aux:id1` | `''`/`''` | 值差 |

**裸调用（无括号）形式**：`x = lastwarn`（`tl_lastwarn_negctl.m`）与 `[m,id] = lastwarn`（`tl_bare_lastwarn2.m`）都是 `Error: undefined variable 'lastwarn'`、**EXIT=1、stdout 0 B**——`BEFORE` 没打印，说明失败在**载入期**，整篇脚本不执行，脚本内的 `try/catch` 捕不到。这也是 §3.1 网格脚本 `tl_lastwarn.m` 只能拿到 0 B stdout 的原因。

### 3.2 nargin('<name>')：SAME 1 / FAIL 15（16 格）

| 格 | R2026a | TL | 判定 |
|---|---|---|---|
| N01–N13、N16（14 格） | 见 §2.2 | 全部 ERR `RunMat:TooManyInputs`「nargin takes 0 arguments」 | 14 FAIL（同一错误，同一根因） |
| N14（函数体内 `nargin` 变量） | 1 / 2 | `v1=1 w1=-1 v2=2 w2=9` | SAME（两侧同值，TL 已支持隐式 `nargin` 槽） |
| N15（脚本级裸 `nargin`） | ERR `MATLAB:narginout:NoStack` | double **0**（静默） | FAIL（TL 少拦，且返回一个假值） |

## 4 落点与层归属（`文件:行`；已证 / 推定 分开标）

**① `nargin` 名字形式 → L5（runmat-vm 内建分派），不是 L2（已证）**
- `third_party/runmat/runmat-vm/src/call/builtins.rs:390-394`：`VmIntrinsicBuiltin::Nargin` 先 `validate_intrinsic_arg_count(intrinsic.name(), args.len(), 0)?` —— **形参个数被硬编码为 0**，随后才读 `call_counts.last()`。所以 `nargin('名字')` 在任何执行前就被判「参数太多」。
- 报错文案逐字来源：同文件 `:356-374`，格式串 `"{builtin} takes {expected} arguments"`。
- 为什么它不走普通 builtin 表：`third_party/runmat/runmat-hir/src/lowering/ctx.rs:2556`（`matches!(name, NARGIN_BUILTIN_NAME | NARGOUT_BUILTIN_NAME)` 单独成支）与 `:4034-4040`（`is_builtin()` 对 `nargin`/`nargout` 直接返回 true）。⇒ 名字形式**只能**由这段 VM 内部实现，runtime 层没有对应入口。
- 无 1 参分支可用：`runtime` 侧只有 `narginchk`/`nargoutchk`（`runmat-runtime/src/builtins/introspection/arity_check.rs:434/523/532`），没有 `nargin`/`nargout` 的**名字查询**实现。
- 推论（推定）：`nargout('<name>')` 同款同因（`builtins.rs:395-399` 同样 0 参硬编码）；本单**未测**其真值。

**② `lastwarn` 恒空 → L7 表层文件 + L2 内核导出（跨层，已证 + 推定）**
- 已证（行为）：锚上「发警告后立刻读」得空（`tl_after_warn_read.out.txt`），13 个读到值的格全为空。
- 已证（落点）：实现在 `toolbox/ml_lang_lastwarn/lastwarn.m`（592 B），文件自述：
  「Clean-room implementation. Documented gaps: the kernel exposes no warning state, so this implementation always reports the empty fresh-session state. The single optional STATUS argument (the LASTWARN('') reset form) is accepted and ignored.」
  正文只有 `arguments status = ''` 与 `msg=''; id='';` 三行有效语句。
  **该目录在 git 里是未跟踪状态**（`git status --porcelain -- toolbox/ml_lang_lastwarn` 输出 `?? toolbox/ml_lang_lastwarn/`），文件 mtime `2026-11-22 16:02:14.542`，锚 exe mtime `2026-12-11 01:45:10.828`。
- 推定（内核侧）：内核**其实已有**警告状态，stub 注释「the kernel exposes no warning state」与代码不符——
  `third_party/runmat/runmat-runtime/src/builtins/diagnostics/warning.rs:1010` 字段 `last_warning: Option<(String, String)>`；`:1098-1100` `record_last()`；`:1055` `reset()` 里清空；`:589-597` `warning('off','last')` 已在使用 `mgr.last_warning`。
  缺的是**读/写/清 的对外出口**（builtin 或 host API），不是状态本身。
- 推定（记录条件，与真值冲突）：同文件 `:484-490` 只在 `WarningAction::Display | WarningAction::AsError` 时调 `record_last` ⇒ 抑制态不记录；而真值 **L05 证明 R2026a 抑制态也记录**（`suppressed msg`/`MyPkg:supp`）。若照现状接线，L05 会是新错格。

**③ 裸调用形式（无括号）→ L5 HIR（已证，且**不是 lastwarn 专属**）**
- `third_party/runmat/runmat-hir/src/lowering/ctx.rs:2490-2516`：裸标识符只有三种出路（`function_names` / `external_function_names` 里命中 → 当零参调用；否则当变量读；都不中 → `HirError "undefined variable '{name}'"`）。`lastwarn` 走的是第三条。
- 判别组已证（同一锚、同一目录约定）：
  - `p = prefdir`（toolbox 函数，无括号）→ `Error: undefined variable 'prefdir'`，EXIT=1，stdout 0 B（`tl_bare_toolbox.*`）
  - `p = prefdir()`（加括号）→ `PARENS_TOOLBOX|len=40`，EXIT=0（`tl_bare_toolbox_paren.*`）
  - `y = aux0args`（**同目录用户函数**，无括号）→ `BARE_USERFN|y=42`，EXIT=0（`tl_bare_userfn.*`）
  ⇒ 差异不在「无括号」本身，而在**解析通道**：toolbox 注册通道的函数不在 `external_function_names` 里，裸调用不可解析。**这是通用缺口，不只 lastwarn。**

## 5 前提订正（任务单原话不删，只追加订正）

1. 任务单「缺口 1：TL 无 `lastwarn`」→ **订正**：TL **有** `lastwarn`，是 `toolbox/ml_lang_lastwarn/lastwarn.m` 的**恒空 stub**（未跟踪文件），`lastwarn('')` 与 `lastwarn()` 都能正常返回空。单里记录的 `undefined variable 'lastwarn'` 只在**无括号**形式复现，且是 §4③ 的通用 HIR 缺口，不是「函数不存在」。
2. 任务单「缺口 2：`nargin('<name>')` 误报 `TooManyInputs`」→ **成立**，且落点精确到 `runmat-vm/src/call/builtins.rs:390-394`（0 参硬编码）。层归属是 **L5**，不是 L2。
3. 任务单标题「L2 基础接口缺失」→ **订正为跨层**：lastwarn 的读取面在 L7（表层 m 文件）+ L2（runtime 暴露警告状态）；nargin 名字形式与裸调用形式都在 L5。**纯 L2 单无法关闭这三条。**
4. 真值侧订正一条：ML 的 `lastwarn('onlymsg')` 会把 id 清空（L11），`lastwarn('')` 的**返回值是清空前的 msg**（L15）——两条都不在任务单描述里，是新增真值约束。

## 6 `lastwarn` 与既有 warning 事件链的交互（必答 3）

- `TL-WARNING-EVENT-JOIN`（已 cancel）的结论面是**输出侧时序**：warning 事件与无尾换行 `fprintf` 的输出粘连。本单落点是**状态侧**（`WarningManager.last_warning` 内存态，不产生任何输出）⇒ **两个面不重叠**，接 `lastwarn` 不需要回改该结论。
- 但接 `lastwarn` **会碰到 warning 的既有语义**一处：抑制态是否记录（§4②「记录条件」）。这属于状态侧改动，仍不触输出侧；同一处若要改，建议单独立口径并补 L05 回归格（真值已备）。
- 观测到的、与本单无关的既有现象（仅登记，不改判）：锚上 `warning('MyPkg:t','ttt')` **同时**向 stdout（`Warning: ttt` + `identifier: MyPkg:t`）与 stderr（`Warning: ttt`）写出（`tl_after_warn_read.out.txt` / `.err.txt`）；这与已结单的双写族一致，本单不作为新发现主张。

## 7 既有用例面的一个盲区（必须让 Leader 知道）

`tests/toolbox_cases/lang.json:105-123` 已存在 `lastwarn` 用例（normal 3 / boundary 2 / abnormal 2，`matlab:true`、`tol:0`），但**每一格的表达式都先 `lastwarn('')` 清空再断言空**：

- `"lastwarn(''); y=[numel(lastwarn()) isempty(lastwarn())];"`
- `"warning('x:probe','x'); lastwarn(''); y=[…]"`（发完警告**立刻清空**再断言）

⇒ 恒空 stub 与正确实现**在这些格上给出同一个 y**，用例结构本身无法判别「是否真的记录过警告」。这与 `TL-TESTS-WRONG-BASELINE-SWEEP` 那类「基线自证」同型，但**不是**同一个单。
**本单未跑 `toolbox_compare`，因此不断言门禁当前是红还是绿**；只主张：这 7 格不具备判别力，任何 lastwarn 修复都需要**新增**一格「发警告后不清空直接读」。

## 8 未核 / 未测 / 风险

未核（本单没做，不许当已完成）：
1. 未跑 `toolbox_compare` 与 `cargo test -p tl-commands`（第二期才需要；本单无实现改动）。
2. 未测 `nargout('<name>')` 真值与 TL 行为（推定同款，见 §4①）。
3. 未测 `nargin(fh)` 函数句柄形式、`nargin` 对 class 方法/包函数的返回（真值未采）。
4. 未测 `lasterr` / `lasterror` 是否同一 stub 模式（`lang.json:83-102` / `:124-142` 有同结构用例，注释同款「内核无状态钩子」）——**未开箱核对**，只登记。
5. 未测三端出口（CLI/MCP/桌面）上 `lastwarn` 行为是否一致。
6. 未统计「toolbox 注册通道函数裸调用失败」的受影响函数数量（只证了 `prefdir` 与 `lastwarn` 两点）。

风险：
1. **跨层拆分风险**：单名 L2，实测三条缺口分属 L2/L5/L7。若按原单派给 L2 一人做，nargin 与裸调用两块根本无法在 L2 关闭；建议按 §4 拆三张（L5-nargin、L5-bare-call、L2+L7-lastwarn）。
2. **未跟踪文件风险**：`toolbox/ml_lang_lastwarn/lastwarn.m` 是工作区未跟踪文件，任何「重建树/清理工作区」的动作都会让它消失，届时 `lastwarn` 会从「恒空」退化为「undefined function」。
3. **记录条件风险**：直接接线不改 `warning.rs:484-490`，会在 L05 制造新错格（抑制态不记录）。
4. **误判风险**：`nargin` 在函数体里（N14）已正确，若有人把「函数体内 nargin 正常」当作「nargin 无缺陷」，会漏掉名字形式整族 14 格。

## 9 结论

**GO-WITH-RISK —— 第一期取证闭环（真值 / 现行为 / 落点 / 层归属 四件齐），但单名前提出的层归属与实测不符（L2→实际 L2+L5+L7），修复须另批窗口且须拆单。**

- 真值：lastwarn 16 格、nargin 16 格，双侧 raw 全部落仓（§2 表逐格可回取）。
- 现行为：lastwarn SAME 2 / 值差 12 / 双错误 2；nargin SAME 1 / FAIL 15（14 格同根因 + 1 格脚本级静默 0）。
- 落点：三处 `文件:行` 已给，且**两处是通用缺口**（VM 0 参硬编码、toolbox 裸调用不可解析），不是 lastwarn/nargin 专属。
- 未改任何实现/用例/尺子；未开窗；未跑门禁。

## 10 产物三元组（`ReadAllBytes().Length` / LF / CR / sha256）

锚校验（本单每次实跑前都取）：`tensorlab-E223E4F4.exe` 180,822,528 B / `E223E4F4154B69D2ABDE47D37308CA701D70166A78ACFAD5222F0C20B67E2396`（与上单一致）。

探针源与被调用单元（全部 ASCII、LF）：

| 文件 | bytes | LF | CR | sha256 |
|---|---|---|---|---|
| `ml_lastwarn.m` | 4,543 | 157 | 0 | `E3EFBFD9458036ED3CBAF54B7F5B3B1575B30409352744F89CB603C40BE91880` |
| `ml_nargin.m` | 3,436 | 135 | 0 | `A06548AA9E6AD560D266DB4A8800F4841EC1F9D00E38340DC6466A0E640A6126` |
| `aux2args.m` | 43 | 3 | 0 | `15702FECD8694995474F1EF010C205625F4988E47C620679825155BC9CDD3565` |
| `aux0args.m` | 36 | 3 | 0 | `C7AD1129CB271501E163CF9B0F3EAA6AE0023928DCA2BFCD8997E80D5E23A564` |
| `auxvarargin.m` | 60 | 3 | 0 | `07B85E7D79B78E50396B77B9350B446B0B703960F7A5AC2E7B288D2305391891` |
| `aux_mixed.m` | 65 | 3 | 0 | `EC8548AA90CD0B9CE73A8972EEFFD5CE4813B06EFE7E4A500F9F32CBFD8420A9` |
| `aux_narginreport.m` | 95 | 8 | 0 | `A0125AEA59336AA03F1B1CD61774E0DF7F3083AD99CFEF0072F771BD7BA6B78A` |
| `aux_script.m` | 70 | 2 | 0 | `D6A65F3839C04D1B14982137E22F28158FBC6026CFC2DA287495457EBC50EBC7` |
| `aux_warn.m` | 64 | 3 | 0 | `E803005262605F4A7341A339D79C0414F973E58974683A845FF3381394D44F78` |
| `tl_lastwarn.m` | 4,427 | 156 | 0 | `A0B8B02BC644C4841C96813BBFE1DBF5250815603216ACAB903C8BDD0F5A6320` |
| `tl_lastwarn2.m` | 4,752 | 163 | 0 | `704E3284882BE8531F748410A278486DDB63D754D86839953F0218D04027DDE6` |
| `tl_lastwarn_negctl.m` | 280 | 6 | 0 | `9AE879535FEC746DF4ECA34906CB4B280AEDA4C621AEB9E7D5BE2A25133C24A0` |
| `tl_nargin.m` | 3,439 | 135 | 0 | `F121BD85EE27EA9A1D11235A06C0A432C8F4477AB5F51F47DE8ECE90EE3044E3` |
| `tl_bare_toolbox.m` | 147 | 3 | 0 | `917CB41550D7B5BAC8DE43602D45D4C3C653B501CBE24EBD55929A417187FFEB` |
| `tl_bare_toolbox_paren.m` | 141 | 3 | 0 | `2B880E661EB5136CAEDF4ED47A6EEA858EB8F58C04E60B44459ACC04BAFA5DEF` |
| `tl_bare_userfn.m` | 139 | 3 | 0 | `808EB7A335D89DEBFA757A5E80385ADE156F7EC9A4A822D4405DE511C9AEAF5B` |
| `tl_bare_lastwarn2.m` | 176 | 3 | 0 | `4F5045B5F4865EED2AA25479A8BF13162983C92746E8DA2D7261DF22B933FBB7` |
| `tl_after_warn_read.m` | 281 | 6 | 0 | `4DDBF8169DAF06C8868E66089E7E8B0127BC8C13D5C50EC4619367097F711B39` |

输出件（ML 侧 CRLF：LF=CR；TL 侧 LF）：

| 文件 | bytes | LF | CR | sha256 |
|---|---|---|---|---|
| `ml_lastwarn.out.txt` | 1,445 | 32 | 32 | `57DC4E1F6AA697D1568F5E95FCEC803D840F57F020E58B058CE93ABB29F2BED9` |
| `ml_lastwarn.err.txt` | 0 | 0 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` |
| `ml_nargin.out.txt` | 866 | 19 | 19 | `318522D1C535D76992E19DC4A92111970948604655E67506D5CF167FB36756FA` |
| `ml_nargin.err.txt` | 0 | 0 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` |
| `tl_lastwarn.out.txt` | 0 | 0 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` |
| `tl_lastwarn.err.txt` | 49 | 2 | 0 | `CFC96100119658B83D954355D28A827F562661595D7D3732611748DD0E690542` |
| `tl_lastwarn_negctl.out.txt` | 0 | 0 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` |
| `tl_lastwarn_negctl.err.txt` | 49 | 2 | 0 | `927CD37C98FD176E8A95E365B5EB8BB7B47D461E8E1C1AFE1F3AC2856E25D05C` |
| `tl_lastwarn2.out.txt` | 1,215 | 33 | 0 | `AC658F1EBCDAF1A27556E40C63F72AF44E35C20278CD71F8B57FB3DB13ED464E` |
| `tl_lastwarn2.err.txt` | 174 | 8 | 0 | `C5759C843CC219288CF5290C3576AF65B5BD7A88CEF1A06250304A886C179242` |
| `tl_nargin.out.txt` | 1,036 | 19 | 0 | `39FC388048F3CE3C8DE3EC5ADD4A6BBE60542021C3E56F2FDDD07FCB21F5D8F7` |
| `tl_nargin.err.txt` | 14 | 1 | 0 | `98B6BD61C3C0539DF728446EB3C2A66E3232E859867747D189FE834EF526561A` |
| `tl_bare_toolbox.out.txt` | 0 | 0 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` |
| `tl_bare_toolbox.err.txt` | 49 | 2 | 0 | `377DDE5FF5D16F653C82C68BA015405FF9AA14DA86D705B8520A95B363EEB483` |
| `tl_bare_toolbox_paren.out.txt` | 22 | 1 | 0 | `310B8EF211D976BF34AFF72C644D6B4602EBC7891924784E682DB4AACAB4D103` |
| `tl_bare_toolbox_paren.err.txt` | 14 | 1 | 0 | `FB38C1F06D368D7DF664C746BEB7249830DB41A8158231A0FB289699D0C6B6DD` |
| `tl_bare_userfn.out.txt` | 17 | 1 | 0 | `C362C885D9445CD0F92BBEF77C500FABC6A6E42CCDF5B84270E1985B3CBF72A9` |
| `tl_bare_userfn.err.txt` | 13 | 1 | 0 | `AD7BF4B270AA4D518801553DB97F28F59A8AECF6A3A2CC5E48A55E154A5C03DC` |
| `tl_bare_lastwarn2.out.txt` | 0 | 0 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` |
| `tl_bare_lastwarn2.err.txt` | 50 | 2 | 0 | `45F42602108120575C774AE8564381D66FC1B5AFDDD8B670656F6AFD6E5789F6` |
| `tl_after_warn_read.out.txt` | 88 | 4 | 0 | `9A32E63EA09DC1626BA0D271D94B4FB06A8B6102377C10025008DC5C23B3D4F0` |
| `tl_after_warn_read.err.txt` | 27 | 2 | 0 | `F4495447F20D8DA227CC28FEF6A1A344F14C8E80CC4CEABE494C5869968B93AA` |

被引用的既有文件（只读，未改）：
- `toolbox/ml_lang_lastwarn/lastwarn.m` — 592 B（git 状态 `??` 未跟踪；mtime `2026-11-22 16:02:14.542`）
- `tests/toolbox_cases/lang.json` — lastwarn 用例在 `:105-123`、lasterr 在 `:83-102`、lasterror 在 `:124-142`
- `third_party/runmat/runmat-vm/src/call/builtins.rs` — `:356-374`（`takes N arguments` 文案）、`:390-394`（nargin 0 参硬编码）、`:395-399`（nargout 同款）
- `third_party/runmat/runmat-hir/src/lowering/ctx.rs` — `:2490-2516`（裸标识符三分支）、`:2556`、`:4034-4040`
- `third_party/runmat/runmat-runtime/src/builtins/diagnostics/warning.rs` — `:484-490`（记录条件）、`:589-597`（`'last'` 目标）、`:1010`（`last_warning` 字段）、`:1055`（reset 清空）、`:1098-1100`（`record_last`）
- `third_party/runmat/runmat-runtime/src/builtins/introspection/arity_check.rs` — `:434/:523/:532`（仅有 narginchk/nargoutchk，无 nargin/nargout 名字查询）

## 11 追加订正（Leader 2026-12-11 02:50 指令；上文原句一律不删，此处只追加）

### 11.1 前提错 A：「TL 无 lastwarn」→ 实为「有实现但恒空」

- 原文（保留，不改）：任务单「【缺口 1：TL 无 `lastwarn`】实测：`lastwarn` → `Error: undefined variable 'lastwarn'`」。
- 订正：TL **有** `lastwarn`。落点是 `toolbox/ml_lang_lastwarn/lastwarn.m`（592 B，git 未跟踪 `??`，mtime `2026-11-22 16:02:14.542`），正文有效语句只有 `arguments status = ''` 与 `msg=''; id='';` —— 即**永远返回空**。
- 由此**修法性质改变**：不是「新建一个 builtin」，而是「**把既有 stub 接到内核真实状态 + 删掉过时注释**」。stub 内注释「the kernel exposes no warning state」与内核代码不符（见 §11.3）。
- 单里那句 `undefined variable 'lastwarn'` 成立范围**仅限无括号形式**（`x = lastwarn` / `[m,id] = lastwarn`），且属 §4③ 的通用 HIR 缺口（`runmat-hir/src/lowering/ctx.rs:2490-2516`），**不是**「函数不存在」。判别组三点已证（`prefdir` 失败 / `prefdir()` 成功 / 同目录 `aux0args` 成功）。

### 11.2 前提错 B：单名「L2 基础接口缺失」→ 实为 L2 + L5 + L7 跨三层

- 原文（保留，不改）：任务单标题「L2 基础接口缺失：lastwarn 未实现 + nargin('<name>') 误报 TooManyInputs」。
- 订正（逐条给层与落点）：

| 缺口 | 归属层 | 落点（`文件:行`） | 性质 |
|---|---|---|---|
| lastwarn 恒空 | **L7**（表层 m 文件）+ **L2**（runtime 暴露警告状态） | `toolbox/ml_lang_lastwarn/lastwarn.m`（全文）+ `runmat-runtime/src/builtins/diagnostics/warning.rs:1010/:1098-1100` | 接线，非新建 |
| nargin 名字形式 | **L5** | `runmat-vm/src/call/builtins.rs:390-394`（形参个数硬编码 0）、文案 `:356-374` | 与 L2 无关 |
| 无括号函数名被当变量 | **L5** | `runmat-hir/src/lowering/ctx.rs:2490-2516` | 通用缺口（`prefdir` 同款） |

⇒ **纯 L2 单关不掉任何一条**；按此拆成 L5-nargin / L5-bare-call / L2+L7-lastwarn 三张（Leader 已按此建单）。

### 11.3 lastwarn 的**三语义**（R2026a 真值，逐条带证据格）

| 语义 | R2026a 行为 | 证据格 | 证据文件 |
|---|---|---|---|
| **读**（`msg = lastwarn` / `[msg,id] = lastwarn` / `lastwarn()`） | 返回**最近一次被记录**的 warn 的 msg 与 id；从未有警告时两侧均为空 `''`；**无 id 的警告 id 为空串** | L01/L02/L04/L08/L10/L16 | `ml_lastwarn.out.txt` |
| **设 msg（单参）**：`lastwarn('onlymsg')` | msg 变为 `onlymsg`，且 **id 被清成空串** `''`（不是保留旧 id） | L11 | 同上 |
| **清空 + 返回旧值**：`lastwarn('')` | 清空状态，**返回值是清空前的 msg**（L15 返回 `kept msg`），返回后读得 `''`/`''` | L09/L15 | 同上 |
| （附）双参设值 `lastwarn('m','Id')` | 合法，msg/id 同时被设 | L07 | 同上 |

TL 现状对这三语义：读 → 恒空；单参设 msg → 接受但无效果（L11 TL 仍 `''`/`''`）；`lastwarn('')` 返回 `''`（真值应为清空前的 msg，L15 TL `ret_len=0`）；双参设值 → 被 ABI 拒绝 `RunMat:TooManyInputs`（stub 只声明 1 入参）。

### 11.4 记录条件风险——**保持「推定」，不得升格为「已证」**

- **推定**（源码读 + 真值对照，但未在锚上构造出「抑制态被记录」的直接观测样本，因为 TL 侧根本没有可读状态）：`runmat-runtime/src/builtins/diagnostics/warning.rs:484-490` 只在 `WarningAction::Display | WarningAction::AsError` 时调 `record_last`；而 R2026a 真值 **L05 明确记录抑制态**（`suppressed msg` / `MyPkg:supp`）。
- 因此：**照现状直接接线，L05 会成为新错格**。这一句是**推定**，本报告不写「已证」；验证路径已排入 `TL-L2-L7-LASTWARN-WIRE` 的只读一期（内核能力边界 + 抑制态记录点）。
- 同一处若改动，属**状态侧**，不触及 `TL-WARNING-EVENT-JOIN`（输出侧时序）的既有结论（见 §6）。

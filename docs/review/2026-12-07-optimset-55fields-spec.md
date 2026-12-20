# `optimset` 字段集合对齐 R2026a：取证与规格（`TL-L7-OPTIMSET-FIELDS`）

> 本文件是**取证 + 规格**，不含任何"已修/已对齐/转 PASS"。
> 被测二进制：`target/artifacts/tensorlab-k2done-cfc6235d-20261207-063819.exe`（181,056,000 B，06:38:19，SHA `CFC6235DE701EA83B367BB61EC1C57525BF8A6E0425107142E7D1040ADFA06A2`）
> MATLAB：R2026a，`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -batch`（免提权）
> 日期：2026-12-07　原始日志：`docs/review/2026-12-07-optimset-evidence/`（UTF-8，两侧 U+FFFD 计数 0）

## 0. 结论摘要（先看这段）

1. **K47 的修复点不在 L7**。`optimset` 在 TL 里是 **RunMat 内置函数**（`third_party/runmat/runmat-runtime/src/builtins/math/optim/optimset.rs`），**不是** `toolbox/**` 下的 `.m`。实测证明**再加一个 L7 `.m` 也遮蔽不了它**（§6 标记文件实验：marker 被完全忽略）⇒ 修复只能落在 `optimset.rs`（属 numeric-core-lead 的 third_party/runmat 领域），**L7 层无解**，与极点顺序 `roots` 同构。
2. **TL 现状实测**：`isempty(optimset)` = **0**（和 MATLAB 一样），但 `numel(fieldnames(optimset))` = **0**（MATLAB 55）⇒ TL 是"**空字段结构体**"，不是 `[]`。这一点很重要：它和 `optimget` 的 `[]` 分支不会串（`isempty` 为 0，`[]` 短路分支不触发），真正的问题是**字段根本不存在**，于是 `optimget(optimset,'TolFun')` 走进 `isfield`-失败分支报 `nonExistentField`，而 MATLAB 返回 `[]`。
3. **另发现 2 条新缺陷（不在 K47 描述里，建议单独立项/补进 K47）**：
   - **`GradObj` 被错误改名为 `SpecifyObjectiveGradient`**：TL `optimset('GradObj','on')` 得到字段 `SpecifyObjectiveGradient`；**MATLAB 保留 `GradObj`**（实测 E5）。来源是 `common.rs:336-348 canonical_option_name` 的别名映射，与 R2026a 不符。
   - **`optimset([])` 报错**：TL 抛 `RunMat:optimset:InvalidArgument`；MATLAB 返回 55 字段结构体（实测 N4）。
4. **本文件给出可直接抄的规格**：55 个字段名（保序）+ 全部默认值 `[]`（`double`，0×0）+ 合并语义 + 4 个错误 identifier 真值表。numeric 按 §7 改 `optimset.rs` 即可，不必再跑 MATLAB。

## 1. 归属取证

**MATLAB**（`ml_opt_set.log` S0）：
```
D:\Program Files\MATLAB\R2026a\toolbox\matlab\optimfun\optimfun\optimset.m
D:\Program Files\MATLAB\R2026a\toolbox\mbc\mbcdata\@cgoptimstore\optimset.m  % cgoptimstore method
```
⇒ R2026a 的 `optimset` 本体就是一个 `.m`（基础 MATLAB 目录，不在 shared）。

**TL**（代码级）：
- `toolbox/**` 下**没有** `optimset.m`（`Get-ChildItem -Recurse -Filter optimset*.m` 只命中 `toolbox\optim_extra\optimget.m`）；
- `crates/**` 里 `optimset` 只出现在一处测试（`tl-commands/tests/adversarial.rs:189`）；
- 实现文件：`third_party/runmat/runmat-runtime/src/builtins/math/optim/optimset.rs`（`#[runtime_builtin(name = "optimset", category = "math/optim", ...)]`，197-245 行 `optimset_builtin`）。
- TL 侧 `which optimset -all` 在 `run` 模式**无输出**（`tl_opt_set.log` 第 1 行后为空），不能用它判归属；归属以代码位置 + §6 实验为准。

## 2. MATLAB `optimset` 的 55 个字段（顺序为真值，全部默认 `[]`）

`f = optimset; numel(fieldnames(f))` = **55**；`class(f)`=`struct`，`isstruct`=1，**`isempty(f)`=0**，`numel(f)`=1，`size(f)`=[1 1]。
**每个字段的初始值都是 `[]`**：`size=[0 0]`、`class=double`、`isempty=1`（55 个逐一实测，见 `ml_opt_set.log` S1）。

| # | 字段 | # | 字段 | # | 字段 |
|---:|---|---:|---|---:|---|
| 1 | `Display` | 20 | `GradObj` | 39 | `NoStopIfFlatInfeas` |
| 2 | `MaxFunEvals` | 21 | `HessFcn` | 40 | `ObjectiveLimit` |
| 3 | `MaxIter` | 22 | `Hessian` | 41 | `PhaseOneTotalScaling` |
| 4 | `TolFun` | 23 | `HessMult` | 42 | `Preconditioner` |
| 5 | `TolX` | 24 | `HessPattern` | 43 | `PrecondBandWidth` |
| 6 | `FunValCheck` | 25 | `HessUpdate` | 44 | `RelLineSrchBnd` |
| 7 | `OutputFcn` | 26 | `InitBarrierParam` | 45 | `RelLineSrchBndDuration` |
| 8 | `PlotFcns` | 27 | `InitTrustRegionRadius` | 46 | `ScaleProblem` |
| 9 | `ActiveConstrTol` | 28 | `Jacobian` | 47 | `SubproblemAlgorithm` |
| 10 | `Algorithm` | 29 | `JacobMult` | 48 | `TolCon` |
| 11 | `AlwaysHonorConstraints` | 30 | `JacobPattern` | 49 | `TolConSQP` |
| 12 | `DerivativeCheck` | 31 | `LargeScale` | 50 | `TolGradCon` |
| 13 | `Diagnostics` | 32 | `MaxNodes` | 51 | `TolPCG` |
| 14 | `DiffMaxChange` | 33 | `MaxPCGIter` | 52 | `TolProjCG` |
| 15 | `DiffMinChange` | 34 | `MaxProjCGIter` | 53 | `TolProjCGAbs` |
| 16 | `FinDiffRelStep` | 35 | `MaxSQPIter` | 54 | `TypicalX` |
| 17 | `FinDiffType` | 36 | `MaxTime` | 55 | `UseParallel` |
| 18 | `GoalsExactAchieve` | 37 | `MeritFunction` | | |
| 19 | `GradConstr` | 38 | `MinAbsMax` | | |

> 注意：`fieldnames` 的**顺序就是这张表的顺序**，不是字母序（`TolFun` 在 `MaxIter` 之后、`UseParallel` 在最后）。合并/新增后**顺序不变**（实测 M1/M2/M3、E7）。

## 3. 合并与边界语义（MATLAB 实测真值）

| 编号 | 调用 | 结果 | identifier |
|---|---|---|---|
| M1 | `optimset(f,'MaxIter',123)` | 55 字段，顺序与 base **完全相同**；`MaxIter=123`，`TolFun`/`Display` 仍 `[]` | — |
| M2 | `optimset(f,'TolFun',1e-9,'Display','off')` | 55 字段，`TolFun=1.0000000000000001e-09`，`Display='off'` | — |
| M3 | `optimset(f,'maxiter',7)` | 55 字段，字段名存成 **`MaxIter`**（大小写不敏感匹配 + 规范名），值 7 | — |
| N1 | `optimset('MaxIter',50)` | 55 字段，`MaxIter=50`，其余 `[]`，顺序同 base | — |
| N2 | `optimset('Display')`（单个字符串） | **报错** | `MATLAB:optimset:FcnNotFoundOnPath`，msg `未提供默认选项: 路径中不存在函数 'display'。`（注意消息里函数名**被转小写**） |
| N3 | `optimset()` | 55 字段，`isempty=0` | — |
| N4 | `optimset([])` | 55 字段（**不报错**） | — |
| N5 | `optimset(struct('MaxIter',10))` | 55 字段，`MaxIter=10`，其余 `[]` | — |
| E1 | `optimset(struct('Bogus',1))` | **55 字段，`Bogus` 被丢弃**（未知字段被过滤） | — |
| E2 | `optimset(f,'TolX',1,'TolX',2)` | 55 字段，`TolX=2`，`TolX` 只出现 1 次（后者胜） | — |
| E4 | `optimset('MaxIter',50,'TolX')`（奇数个） | **报错** | `MATLAB:optimset:ArgNameValueMismatch`，msg `参数必须以名称-值对组的形式出现。` |
| E5 | `optimset(f,'GradObj','on')` | 55 字段，**字段名就是 `GradObj`**（不映射成 `SpecifyObjectiveGradient`） | — |
| E6 | 值类型 | 保留原类：`TolFun`→`double`，`Display`→`char`，`MaxIter`→`double`，`UseParallel`→`logical` | — |
| E7 | `optimset(struct('TolX',1e-8,'MaxIter',33))` | 55 字段，前五个仍是 `Display,MaxFunEvals,MaxIter,TolFun,TolX`；`TolX=1e-08`、`MaxIter=33` | — |
| E8 | `optimset('TolX')`（单个字符串） | **报错** | `MATLAB:optimset:FcnNotFoundOnPath`，msg 含 `'tolx'`（小写） |
| B1 | `optimset(f,'Bogus',1)` | **报错** | `MATLAB:optimset:InvalidParamNameWithLink`，msg `参数名称 'Bogus' 无法识别。请参阅文档中的选项表，了解可接受的选项参数列表。请注意，某些参数仅受 OPTIMOPTIONS 支持。链接到选项表` |
| B2 | `optimset(f,'MaxIter')`（奇数个） | **报错** | `MATLAB:optimset:ArgNameValueMismatch` |

**与 `optimget` 的联动（S6/E9）**：
- `optimget(optimset,'TolFun')` → `[]`（`isempty`=1，**不报错**）；`optimget(optimset,'MaxIter')` → `[]`；`optimget(optimset,'TolFun',42)` → **42**（字段值为 `[]` ⇒ 用 default）；`optimget(optimset('MaxIter',9),'MaxIter')` → **9**；`optimget(optimset('Display','off'),'Display')` → `'off'`。

## 4. TL 现状实测（同一套探针，`tl_opt_set.log` / `tl_opt_set2.log`）

| 项 | MATLAB | TL | 差异性质 |
|---|---|---|---|
| `isempty(optimset)` | 0 | **0** | 相同（但机理不同：TL 是 0 字段，MATLAB 是 55 字段全 `[]`） |
| `numel(optimset)` / `length` | 1 / 1 | 1 / 1 | 相同 |
| `numel(fieldnames(optimset))` | **55** | **0** | **核心缺口（K47）** |
| `isfield(optimset,'TolFun'/'TolX'/'MaxIter'/'UseParallel')` | 1/1/1/1 | **0/0/0/0** | 同上 |
| `optimset(f,'MaxIter',123)` 后再取 `TolFun` | 55 字段、`TolFun=[]` | **报错 `Undefined field 'TolFun'`**（`RunMat:error`） | 合并以空结构体为底 ⇒ 未设字段根本不存在 |
| `optimset(f,'TolFun',1e-9,'Display','off')` | 55 字段 | **2 字段** | 缺 53 个默认字段 |
| `optimset(f,'maxiter',7)` | 55 字段、名 `MaxIter` | **1 字段**、名 `MaxIter` | 大小写规范一致，缺默认字段 |
| `optimset('MaxIter',50)` | 55 字段 | **1 字段** | 同 |
| `optimset()` | 55 字段 | **0 字段** | 同 |
| `optimset([])` | 55 字段 | **报错 `RunMat:optimset:InvalidArgument`** | **新缺陷** |
| `optimset('Display')` / `optimset('TolX')` | 报错 `FcnNotFoundOnPath` | 报错 `RunMat:optimset:InvalidArgument`（msg `optimset: invalid argument: expected option name/value pairs`） | identifier 不同（两者都报错，属可接受差异，但 identifier 需登记） |
| `optimset(f,'Bogus',1)` | **报错 `InvalidParamNameWithLink`** | **不报错，静默新增 1 字段** | **真缺陷**：未知选项名被接受 |
| `optimset(f,'MaxIter')`（奇数个） | 报错 `ArgNameValueMismatch` | 报错 `InvalidArgument` | 行为一致，identifier 不同 |
| `optimset(struct('Bogus',1))` | 55 字段、`Bogus` 丢弃 | **1 字段（保留 Bogus）** | **真缺陷**：未知字段未过滤 |
| `optimset('GradObj','on')` | 字段名 `GradObj` | 字段名 **`SpecifyObjectiveGradient`** | **真缺陷**：别名映射 `common.rs:336-348` 与 R2026a 不符 |
| `optimset(struct('TolX',1e-8,'MaxIter',33))` | 55 字段 | **2 字段** | 同核心缺口 |
| `optimget(optimset,'TolFun')` | `[]` | **报错 `MATLAB:nonExistentField`** | K47 的直接可观测后果 |
| `optimget(optimset,'TolFun',42)` | **42** | **报错 `MATLAB:nonExistentField`** | 同上（default 也救不了，因为字段不存在） |
| `optimget(optimset('MaxIter',9),'MaxIter')` | 9 | **9** | 相同（字段存在时一致） |

## 5. 关键实验：L7 `.m` **无法**遮蔽 builtin

**目的**：确认"在 `toolbox/optim_extra/` 加一个 `optimset.m`"能否把 builtin 覆盖掉（若是，则 K47 可留在 L7 修；若不是，必须回 third_party/runmat）。

**做法**（`tl_shadow_test.log`）：
1. 写入 `toolbox/optim_extra/optimset.m`：`function s = optimset(varargin)` / `s = struct('MarkerX',1);`（129 B，UTF-8 无 BOM）；
2. 跑 `tl_shadow_probe.m`（`numel(fieldnames(optimset))` + `isfield(s,'MarkerX')`）；
3. 删除标记文件（已确认删除，`toolbox/optim_extra/` 现只有 `optimget.m`）。

**结果**（rc=0）：
```
numel(fieldnames)=0
has MarkerX=0
```
⇒ **`optimset` 走的仍是 builtin，toolbox `.m` 完全没被调用**。
**对照**：`optimget` 在 `third_party/**` **没有任何 builtin**（`glob **/optimget*` → 无命中），所以 `toolbox/optim_extra/optimget.m` 会生效（本任务里它的英文小写 msg `unrecognized field name in the options structure` 就出现在 TL 输出里）。

⇒ **解析顺序：builtin 优先于 `toolbox/**` 的 `.m`**。K47 **不可能**在 L7 层修好。

## 6. 修复规格（交给 numeric，改 `optimset.rs`）

1. **底稿**：任何形式（无参、`[]`、结构体入参、名值对入参）都以 §2 的 **55 字段、按该顺序、值全为 `[]`(double 0×0)** 起始；
2. **合并**：把入参结构体的字段**按名（大小写不敏感）覆盖到 55 字段底稿上，顺序不变**；入参里**不在 55 名单中的字段直接丢弃**（E1）；
3. **名值对**：名字先按 55 名单做**大小写不敏感匹配并规范化为表内写法**（E3）；**未命中即报 `MATLAB:optimset:InvalidParamNameWithLink`**（B1，TL 现在静默接受）；
4. **值类型保留**入参原类（E6）；
5. **奇数列**（`optimset(f,'MaxIter')`、`optimset('MaxIter',50,'TolX')`）报 `MATLAB:optimset:ArgNameValueMismatch`；
6. **单字符串形式**（`optimset('Display')`）报 `MATLAB:optimset:FcnNotFoundOnPath`，消息里函数名**转小写**（N2/E8）；
7. **删除 `GradObj → SpecifyObjectiveGradient` 的别名映射**（E5；`common.rs:336-348` 至少这一条与 R2026a 冲突，其余别名如 `TolFun`/`StepTolerance` 的映射**未取证，不要顺手改**）；
8. **不要**把未知名字的检查做成"缺字段就报错"式的收窄——`optimget` 侧要保持 §3 末尾那 5 条联动行为不变。

## 7. 验收对照（leader 给的 5 条，修后逐条可验）

| # | 验收项 | 当前（TL） | 目标 |
|---|---|---|---|
| ① | `numel(fieldnames(optimset))` | 0 | **55** |
| ② | 字段名集合逐字相等 | 差 55 个 | 与 §2 表**逐字 + 同序**相等 |
| ③ | `optimget(optimset,'TolFun')` | 报 `nonExistentField` | **两侧均 `[]`**（`isempty`=1） |
| ④ | ≥3 条带参合并一致 | 字段数 2/1/1 vs 55 | M1/M2/M3 + E7 四条一致 |
| ⑤ | optimget 原 9 条真值表不回归（R1–R9） | 全绿 | 不变 |

> ### ⚠ 验收第 ⑤ 条的唯一反向破坏路径（实现方必读）
> **`optimget` 的 `[]` 短路分支依赖 `isempty(第一个参数)`。** 本改动把 `optimset` 从"0 字段结构体"改成"55 字段、全空 double 的结构体"后，**必须确认 `isempty(optimset)` 仍然 = 0**（当前实测就是 0，不能变 1）。
> 若这里变成 1（例如把 55 个字段值填成 0×0 时顺带把结构体本身判成空），`optimget(optimset,'TolFun',42)` 会被 `isempty(opts)` 短路分支**直接返回 default，而不是走"字段存在但值为空 ⇒ 用 default"**——两条路径结果相同（都是 42）**纯属巧合**，而 `optimget(optimset,'TolFun')`（不带 default）会**错误地返回 `[]` 而不是走字段路径**，且 `optimget(optimset,'Bogus')` 会**不再报 `InvalidPropName`**（`[]` 分支不校验名字）。这三条要一起验：
> ```matlab
> isempty(optimset)                      % 必须 0（不能因改 55 字段变成 1）
> isempty(optimget(optimset,'TolFun'))   % 必须 1（MATLAB 侧同为 1）
> optimget(optimset,'TolFun',42)         % 必须 42
> optimget(optimset,'Bogus')             % 必须报 MATLAB:optimget:InvalidPropName（不能被 [] 分支吃掉）
> ```
> 现状对照（TL 实测）：`optimget(optimset,'Bogus')` 见 `docs/review/2026-12-07-optimget-evidence/tl_og_bogus.log` —— 现在报 `InvalidPropName`，改完**不得退化**。


## 9. 遮蔽结论的二次加固（回应"marker 是否因 `varargin` 解析失败才被忽略"）

第一版 marker 用的是 `function s = optimset(varargin)`，存在"TL 解析不了 `varargin` 函数文件 ⇒ 静默回退 builtin"这种替代解释，故做了**不带 `varargin` 的复核实验**（`tl_shadow_probe2.m`）：

```matlab
function s = optimset()      % 无 varargin、无 local function、129 B、UTF-8 无 BOM
% TEMP marker v2 (no varargin)
s = struct('MarkerX', 1);
end
```

脚本同时测两种调用形式：

```
call with parens:    numel=0 hasMarker=0
call without parens: numel=0 hasMarker=0
=== END ===
```

⇒ **结论不变、且排除了解析失败这一替代解释：`optimset` 的 builtin 无条件优先于 `toolbox/**` 的 `.m`。**
（同目录的 `toolbox/optim_extra/optimget.m` 却生效——`third_party/**` 无 `optimget` builtin——说明 `optim_extra` 在 `run` 模式下确实在路径上，不是"目录没加载"。）
实验后 marker 已删除，`toolbox/optim_extra/` 现只有 `optimget.m`（本轮未改任何 `toolbox/**` 实现）。

## 10. 落地清单（给改 `optimset.rs` 的人，逐条可勾）

> 本人不改该文件（属 third_party/runmat 领域），此处只把改动拆成无歧义步骤，避免实现方猜。

| # | 改动 | 验收动作 |
|---|---|---|
| 1 | 新增 `const OPTIMSET_FIELD_NAMES: [&str; 55]`，顺序**逐字**等于 §2 表（不是字母序） | `fieldnames` 打印与 §2 表逐行比对 |
| 2 | 新增 `fn base_options() -> StructValue`：按上表顺序插入 55 个键，值统一为 **0×0 空 double**（`Tensor::new(Vec::<f64>::new(), vec![0,0])` 之类），**不得**用 `Value::Num(0.0)` 或空字符串 | `isempty(s.TolFun)`=1、`size`=[0 0]、`class`=double；`isempty(optimset)`=0、`numel`=1、`numel(fieldnames)`=55 |
| 3 | `optimset_builtin` 起底改为 `base_options()`；结构体入参**只按名单覆盖**、未知字段丢弃、顺序不变 | E1：`optimset(struct('Bogus',1))` → 55 字段无 Bogus；E7 前 5 名仍 `Display,MaxFunEvals,MaxIter,TolFun,TolX` |
| 4 | 名值对名字走名单匹配（`eq_ignore_ascii_case`），命中则写**表内写法**；**未命中报错** | M3：`'maxiter'` → 字段名 `MaxIter`；B1：`'Bogus'` → `MATLAB:optimset:InvalidParamNameWithLink` |
| 5 | 奇数列报 `MATLAB:optimset:ArgNameValueMismatch` | B2、E4 两条 |
| 6 | 单字符串形式（1 个参且非结构体）报 `MATLAB:optimset:FcnNotFoundOnPath`，消息内函数名转小写 | N2：`optimset('Display')`、E8：`optimset('TolX')` |
| 7 | `optimset([])` 返回 55 字段（现在抛 `RunMat:optimset:InvalidArgument`） | N4 |
| 8 | 删掉 `common.rs:336-348` 里 `"specifyobjectivegradient" \| "gradobj" => "SpecifyObjectiveGradient"` 这一条（其余别名未取证，别动） | E5：`optimset('GradObj','on')` 字段名仍是 `GradObj` |
| 9 | 错误描述符补 3 个（`InvalidParamNameWithLink` / `ArgNameValueMismatch` / `FcnNotFoundOnPath`），identifier 与 message **原文照抄 §3 表** | 逐条打 identifier + message |
| 10 | 单测补：55 字段保序、默认值 `[]`、合并保序、未知名报错、奇数列报错、`[]` 入参 | `cargo test -p runmat-runtime optimset` |
| 11 | 回归：`node tests/toolbox_compare.mjs --only-fn optimget` 与 optimget 9 条真值表 | 现 6 PASS/1 WARN 不得退化 |

**注意**：第 2 步的"空 double"表示法要先用探针确认 `isempty`/`size`/`class` 三个语义都成立，再去改第 3 步；若 RunMat 侧 `[]` 只能由特定构造得到，以探针结果为准（这一条我不下结论，因为我没有实证过 RunMat 的 `[]` 构造方式）。

**另一个必须守住的量**：改完第 2 步后 **`isempty(optimset)` 必须仍为 0**（当前实测 0）。它是 `optimget` 里 `isempty(opts)` 短路分支的判据，一旦变 1，`optimget(optimset,'TolFun')` 与 `optimget(optimset,'Bogus')` 都会被 `[]` 分支吃掉——详见 §7 末尾的 ⚠ 块（那里给了 4 行必跑断言）。

## 11. 证据清单（`docs/review/2026-12-07-optimset-evidence/`）

| 文件 | 大小 | SHA-256 | 内容 |
|---|---:|---|---|
| `ml_opt_set.log` | 4,171 B | `8FF90D2E12AFCE0E41FD44CB874448066D3B25B180FDC9C6ABA740E211FF81F5` | MATLAB：`which -all`、55 字段逐字段 size/class/isempty、base 标量、M1–M3、N1 |
| `ml_opt_set2.log` | 1,095 B | `4F0D7710044F2F27E1673912E43139680C5E89C5117FF43808EB9724B61B1058` | MATLAB：N2–N5、B1、B2、R1–R4 |
| `ml_opt_set3.log` | 1,082 B | `9EC86177E1B846D2479978A1E52A00EBB77C7A4EBCEBB22365DA6BD1F7983CC5` | MATLAB：E1、E2、E3、E4、E5、E6、E7、E8、E9 |
| `tl_opt_set.log` | 1,383 B | `7C7958882DA0048131FC2D77E9CD89C2356E6C553765B3E875782D44569BB53C` | TL 同套探针（T0–T6） |
| `tl_opt_set2.log` | 588 B | `9EB09B3C522365BD890B544E29C9FBA44BD65ED5E2D59BE4EC5806858D7430C2` | TL：GradObj 别名、oldopts 未知字段、合并、单字符串、optimget default |
| `tl_shadow_test.log` | 332 B | `81B1DC91D2AEC722178A9A225A68A354E24BC22AAD331C72EE45381D8150F22D` | **遮蔽实验**：marker `.m` 被忽略（§5） |
| `opt_set_truth.m` / `opt_set_truth2.m` / `opt_set_truth3.m` | 3,301 / 2,378 / 2,662 B | — | MATLAB 探针脚本 |
| `tl_opt_set.m` / `tl_opt_set2.m` / `tl_shadow_probe.m` | 3,754 / 1,763 / 152 B | — | TL 探针脚本 |

**两侧 UTF-8 采集**，U+FFFD 计数均为 0（raw bytes 解码，不用控制台代码页）。

复跑：
```powershell
# MATLAB（工作目录 = 脚本所在目录）
& 'D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe' -batch opt_set_truth
& 'D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe' -batch opt_set_truth2
& 'D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe' -batch opt_set_truth3
# TL（注意：PowerShell `*>` 会写成 UTF-16，须用 ProcessStartInfo + UTF-8 解码）
target/artifacts/tensorlab-k2done-cfc6235d-20261207-063819.exe run tl_opt_set.m --timeout-ms 60000
target/artifacts/tensorlab-k2done-cfc6235d-20261207-063819.exe run tl_opt_set2.m --timeout-ms 60000
```

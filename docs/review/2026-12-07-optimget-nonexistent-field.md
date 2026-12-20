# `optimget` 不存在字段语义对齐（R2026a `nonExistentField`）

> 任务：`TL-L7-OPTIMGET-RESTORE`（误取消后恢复）
> 结论：**`optimget` 已按 R2026a 语义实现**（选项名合法性 / 字段缺失 / 空 options 三个分支全部对齐）；`--only-fn optimget` 7 例由 **5 PASS + 2 WARN** 变为 **6 PASS + 1 WARN**，`abnormal-6` 转 **PASS（真报错）**；唯一残留 WARN 是**用例被误标成 abnormal**（`C7`），不是缺陷；另发现 `optimset` 零字段缺口（`K47`），本轮未修。
> 日期：2026-12-07　被测二进制：`target/artifacts/tensorlab-k2done-cfc6235d-20261207-063819.exe`（181,056,000 B，06:38:19，SHA `CFC6235DE701EA83B367BB61EC1C57525BF8A6E0425107142E7D1040ADFA06A2`）

## 1. 归属：`which -all` 实测原文（不以仓库路径为准）

```
>> which('optimget','-all')
D:\Program Files\MATLAB\R2026a\toolbox\matlab\optimfun\optimfun\optimget.m
```

⇒ **基础 MATLAB**，属本轮范围。仓库路径 `toolbox/optim_extra/optimget.m` 只是 TL 的落位，与归属无关（与 `convn`「仓库在 signal、MATLAB 在 datafun」同一类陷阱）。证据：`docs/review/2026-12-07-optimget-evidence/ml_optimget.log`。

## 2. MATLAB R2026a 基准（三组探针，逐项实测）

### 2.1 名字/字段的三分支（`ml_optimget.log` + `ml_optimget2.log`）

| 探针 | 调用 | MATLAB 结果 | identifier |
|---|---|---|---|
| P01 | `optimget(struct(),'NoSuchField')` | 报错 | `MATLAB:optimget:InvalidPropName` |
| P02 | `optimget(struct(),'NoSuchField',7)` | 报错（**default 不救**） | `MATLAB:optimget:InvalidPropName` |
| P07 | `optimget(struct('Foo',1),'Foo')` | 报错（**validity 由 OPTIMSET 名单决定，不由结构体字段决定**） | `MATLAB:optimget:InvalidPropName` |
| P11 | `optimget(struct(),42)` | 报错（消息里 `42` 被当 `'*'`） | `MATLAB:optimget:InvalidPropName` |
| P03 | `optimget(struct(),'Display')` | 报错（**已知选项名 + 无该字段**） | `MATLAB:nonExistentField` |
| P04 | `optimget(struct(),'Display','iter')` | 报错（**default 不救**） | `MATLAB:nonExistentField` |
| P10 | `optimget(struct(),'MaxIter',400)` | 报错 | `MATLAB:nonExistentField` |
| P06 | `optimget(struct('display','off'),'Display')` | 报错（**字段查找大小写敏感**） | `MATLAB:nonExistentField` |
| P08 | `optimget(optimset,'TolFun')` | `[]`（double，0×0） | — |
| P05 | `optimget(optimset('Display','off'),'Display')` | `'off'` | — |
| P12 | `optimget(5,'Display')` | 报错 | `MATLAB:optimget:Arg1NotStruct` |
| Q3 | `optimget(struct('TolFun',[]),'TolFun',7)` | `7`（**字段存在但为空 → 用 default**） | — |
| Q4 | `optimget(struct('TolFun',5),'TolFun',7)` | `5` | — |

| B1 | `optimget(struct(),'Bogus')`（空 struct + **非法名**） | 报错 | `MATLAB:optimget:InvalidPropName` |
| B2 | `optimget(struct(),'Bogus',7)` | 报错（default 不救） | `MATLAB:optimget:InvalidPropName` |
| B3 | `optimget(struct(),'MaxIter')`（空 struct + 合法名、无 default） | 报错 | `MATLAB:nonExistentField` |

> **B1/B2 的意义（推翻一条外部推断）**：空 struct 下**先校验选项名**，不是"先查字段"。所以 `struct()`+`'Bogus'` 报的是 `InvalidPropName`、`struct()`+`'MaxIter'` 才报 `nonExistentField`。判定顺序 = `isempty` → `isstruct` → **名字合法性** → 字段存在性 → 取值。TL 同一探针同样报 `InvalidPropName`（`…/tl_og_bogus.log`），**无反向差异**。原始字节：UTF-8、U+FFFD 计数 0。

原文消息（两列对照见 §6）：
- `InvalidPropName`：`选项名称 'NoSuchField' 无法识别。有关可能值，请参阅 OPTIMSET。`
- `nonExistentField`：`无法识别的字段名称 "Display"。`
- `Arg1NotStruct`：`第一个参数必须是通过 OPTIMSET 创建的 options 结构体。`

### 2.2 空第一参数是「短路」分支（`ml_og_empty.log`）

| 探针 | 调用 | MATLAB 结果 |
|---|---|---|
| E1 | `optimget([],'MaxIter',7)` | `7` |
| E2 | `optimget([],'MaxIter')` | `[]` |
| E3 | `optimget([],'Display','iter')` | `'iter'` |
| **E4** | `optimget([],'Missing',7)` | **`7`（连名字都不校验）** |
| **E5** | `optimget([],'Missing')` | **`[]`（不报错）** |
| E6 | `optimget(5,'MaxIter',7)` | `MATLAB:optimget:Arg1NotStruct` |
| E7 | `optimget([],[],7)` | `7` |
| E8 | `optimget(zeros(0,0),'MaxIter',7)` | `7` |
| E9 / E10 | `optimget({},…,7)` / `optimget('',…,7)` | `7` |
| E11 | `optimget(struct(),'MaxIter',400)` | `MATLAB:nonExistentField` |

⇒ 判定顺序必须是：**`isempty(opts)` → 直接返回 default（不校验名字/类型）** → `~isstruct` → 名字合法性 → 字段缺失 → 取值/空值替换 default。E11 与 E1 的对照说明「空」和「空结构体」是两回事（`isempty(struct())` 为 false）。

### 2.3 `optimset` 的字段集合（参考值）

`numel(fieldnames(optimset)) = 55`（`Display MaxFunEvals MaxIter TolFun TolX FunValCheck OutputFcn PlotFcns ActiveConstrTol Algorithm … TypicalX UseParallel`，初值全 `[]`）。TL 侧为 **0** → 见 §7 `K47`。

## 3. TL 修改前行为（实测，`tl_optimget_sem_after.log` 的对照基线来自同一探针的前置跑）

`toolbox/optim_extra/optimget.m` 原实现（13 行 / 222 B）：

```matlab
function val = optimget(opts, name, default)
    arguments
        opts
        name
        default = []
    end
    val = default;
    try
        val = getfield(opts, name);
    catch
        val = default;
    end
end
```

实测：**所有分支都 OK、错误全部被 `catch` 吞掉**——`optimget(struct(),'NoSuchField')` → `[]`；`optimget(struct(),'Display','iter')` → `'iter'`；`optimget(struct('Foo',1),'Foo')` → `1`。即"该拒绝未拒绝"。

## 4. 实现变更

| 项 | 修改前 | 修改后 |
|---|---|---|
| 文件 | `toolbox/optim_extra/optimget.m` | 同 |
| 大小 / 行数 | 222 B / 13 行 | **2,900 B / 65 行** |
| SHA-256 | （旧实现，内容见 §3） | `EBF027FCFF19029E9959303179CD1FCDCE914F59E53FEB3D87D66D2EC66594D1` |

新逻辑（按 §2 的实测判定顺序）：`isempty(opts)` 短路 → `isstruct` → 名字在 55 项 OPTIMSET 名单内（`strcmpi`，大小写不敏感）→ `isfield`（大小写敏感）→ `getfield` → 值为空则用 default。错误 identifier 与 MATLAB 同名：
`MATLAB:optimget:Arg1NotStruct` / `MATLAB:optimget:InvalidPropName` / `MATLAB:nonExistentField`。
**message 用英文小写无句号**（遵 L7 规范「msg 全小写无句号」；任务允许 message 不必逐字，只要求 identifier + 语义对齐）；与 MATLAB 中文原文的两列对照见 §6。

## 5. 对拍：before / after（同一二进制、同一用例集）

- 命令：`node tests/toolbox_compare.mjs --only-fn optimget --tensorlab <k2done exe> --timeout 60`
- 环境：跑前 `node.exe` 空表；`results.json` 与报告 mtime 均落在启动→结束窗口内（after 轮：启动 10:14:16.725，`results.json` 10:14:31.660，报告 10:14:31.659）；每轮结束后**同命令内**快照。
- 用例集：`tests/toolbox_cases/optimization.json`（mtime 04:05，7 例），**未改一个字符**。

| 用例 | before（旧实现） | after（新实现） | 依据 |
|---|---|---|---|
| `optimget-normal-1` | PASS | **PASS** | max_abs=0 |
| `optimget-normal-2` | PASS | **PASS** | max_abs=0 |
| `optimget-normal-3` | PASS | **PASS** | max_abs=0 |
| `optimget-boundary-4` | PASS | **PASS** | max_abs=0 |
| `optimget-boundary-5` | PASS | **PASS** | max_abs=0 |
| `optimget-abnormal-6` `v=optimget(opts,'Missing');` | **WARN**（TL ok / MATLAB 报错） | **PASS**（两侧均 `InvalidPropName`） | 修复点 |
| `optimget-abnormal-7` `v=optimget([],'MaxIter',7);` | WARN | WARN | **用例分类问题**，见 §7 `C7` |
| **合计** | **5 PASS / 0 FAIL / 2 WARN**（7） | **6 PASS / 0 FAIL / 1 WARN**（7） | 5+2=7 ✓ / 6+1=7 ✓ |

快照：`target/tmp-classify/w31/optimget-before-r2.md`（4,720 B，SHA `85D7FD6FD5CF8B0C90EDDD11A577F870A9B58A4CA259EC14DEAF92DCB8C8AFA0`）、`optimget-fixed-20261207-101431.md`（4,857 B，SHA `3D89B2D55D0CC78DC6EEB3EAE58955E25DA4FAED57E92580D80BCD8A87A0A47A`）。
before 轮所用的旧实现是**按原文件逐行复刻**（221 B；原文件 222 B，差 1 字节为末尾换行，逻辑逐行相同）；跑完立即恢复了新实现（恢复后 SHA 与保存副本 `EBF027FC…94D1` 一致）。

**正例不回归**：5 条合法查询（含 default 路径 `normal-3`、`boundary-4/5`）全部仍 PASS，`max_abs=0`。

### 5.1 任务 r1 的九条真值表：MATLAB 与 TL 逐行实跑（同一最终 exe）

脚本 `og_truth9.m`（`opts = struct('MaxIter',100,'TolX',1e-6)`），同一份代码在两侧各跑一次：
`docs/review/2026-12-07-optimget-evidence/ml_truth9.log`（MATLAB）与 `…/tl_truth9.log`（TL，`tensorlab-k2done-cfc6235d…exe`，EXIT=0）。

| # | 调用 | MATLAB 实测 | TL 实测 | 一致 |
|---|---|---|---|---|
| R1 | `optimget(opts,'MaxIter')` | `OK 100` | `OK 100` | ✓ |
| R2 | `optimget(opts,'TolX')` | `OK 1e-06` | `OK 1e-06` | ✓ |
| R3 | `optimget(opts,'MaxIter',42)` | `OK 100`（**default 被忽略**） | `OK 100` | ✓ |
| R4 | `optimget(opts,'TolX',0)` | `OK 1e-06` | `OK 1e-06` | ✓ |
| R5 | `optimget(opts,'TolX',[])` | `OK 1e-06` | `OK 1e-06` | ✓ |
| R6 | `optimget(opts,'Missing')` | `ERR MATLAB:optimget:InvalidPropName`｜`选项名称 'Missing' 无法识别。有关可能值，请参阅 OPTIMSET。` | `ERR MATLAB:optimget:InvalidPropName`｜`option name not recognized; see optimset for the list of valid option names` | identifier ✓ / 语义 ✓ |
| R7 | `optimget([],'MaxIter',7)` | `OK 7` | `OK 7` | ✓ |
| R8 | `optimget(struct(),'Display')` | `ERR MATLAB:nonExistentField`｜`无法识别的字段名称 "Display"。` | `ERR MATLAB:nonExistentField`｜`unrecognized field name in the options structure` | identifier ✓ / 语义 ✓ |
| R9 | `optimget(struct(),'Display','iter')` | `ERR MATLAB:nonExistentField`（**default 不救**） | `ERR MATLAB:nonExistentField` | ✓ |

**9/9 与 MATLAB 一致**（数值逐字符相同，identifier 逐个相同；message 仅语言不同）。
四条语义的落点：①字段存在 ⇒ 取字段值、default 忽略（R3/R4/R5）；②第一参 `[]` ⇒ 返回 default、不报错（R7，且 E4/E5 证明连名字都不校验）；③非法选项名 ⇒ `InvalidPropName`（R6）；④合法名但无该字段（含空 struct）⇒ `nonExistentField`、default 不救（R8/R9）。
**补充边界（9 条之外，Q3 实测）**：字段**存在但值为 `[]`** 时 MATLAB **会**用 default（`optimget(struct('TolFun',[]),'TolFun',7)` → `7`）。TL 同（`tl_optimget_sem_after.log` 的 Q3 = 7）。这与「default 一律忽略」不矛盾——忽略的是**非空字段值**上的 default。


## 6. 两列对照：identifier + message

| 场景 | MATLAB R2026a 原文 | TL（修后） |
|---|---|---|
| 选项名不在 OPTIMSET 名单 | `MATLAB:optimget:InvalidPropName`　`选项名称 'Missing' 无法识别。有关可能值，请参阅 OPTIMSET。` | `MATLAB:optimget:InvalidPropName`　`option name not recognized; see optimset for the list of valid option names` |
| 已知选项名但结构体无该字段 | `MATLAB:nonExistentField`　`无法识别的字段名称 "Display"。` | `MATLAB:nonExistentField`　`unrecognized field name in the options structure` |
| 第一参数非空且非结构体 | `MATLAB:optimget:Arg1NotStruct`　`第一个参数必须是通过 OPTIMSET 创建的 options 结构体。` | `MATLAB:optimget:Arg1NotStruct`　`first argument must be an options structure created by optimset` |

identifier 三对**完全一致**；message 语言不同（已声明，按 identifier + 语义比对）。

## 7. 遗留（已登记，未在本轮处理）

- **`C7`（用例分类）**：`optimget-abnormal-7` 的 `v=optimget([],'MaxIter',7);` 在 R2026a **正常返回 7**，是合法输入；runner 的 abnormal 分支把它记 WARN。**建议移入 boundary/normal**，但改用例需 Leader 报用户批准，本层未动。
- **`K47`（`optimset` 零字段）**：MATLAB 55 字段、TL 0 字段 ⇒ `optimget(optimset,'TolFun')` MATLAB 返回 `[]`、TL 报 `nonExistentField`。**根因在 `optimset` 侧**，不在 `optimget`；不在本任务范围。两条均已写入 `docs/gaps.md`。

## 8. 影响面

- `optimget` 在 `toolbox/**` 内**无任何调用者**（`grep "optimget"` 只命中自身）⇒ 改动不外溢，不会打断其它函数。
- 行为变化是"从静默给值 → 按 MATLAB 报错"：任何**依赖静默回退**的调用方会由"拿到默认值"变为"抛错"。本轮已确认 toolbox 内无调用方；kernel/其它层若曾调用 `optimget` 需另行排查（超出 L7 范围）。
- 未改内核、未改用例、未改断言。

## 9. 复跑方式与证据清单

```powershell
# 并发空表 → 跑 → 同命令内快照
Get-CimInstance Win32_Process -Filter "Name='node.exe'"
node tests/toolbox_compare.mjs --only-fn optimget --tensorlab target/artifacts/tensorlab-k2done-cfc6235d-20261207-063819.exe --timeout 60
```

| 证据 | 路径 |
|---|---|
| `which -all` + P01–P15 | `docs/review/2026-12-07-optimget-evidence/ml_optimget.log`（1,770 B） |
| Q1–Q9（55 字段等） | `…/ml_optimget2.log`（1,203 B） |
| E1–E11（空参数短路） | `…/ml_og_empty.log`（627 B） |
| TL 修后语义（Q1–Q9） | `…/tl_optimget_sem_after.log`（1,890 B） |
| TL 修后语义（E 系列） | `…/tl_og_empty_after.log`（1,444 B） |
| 极点顺序证据（附于本任务，供 `TF2ZP/SS2ZP` 裁定用） | `…/ml_poleorder.log`、`…/ml_pole_key.log`、`…/tl_pole_order.log` |

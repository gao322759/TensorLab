# char 家族：R2026a 真值 vs TensorLab 两档现值（含一条对我方 R6 口径的报红）

> 用途：`TL-L5-CHAR-FAMILY-PHASE2` 的**备料**。本文只交数据与调用链证据，**不写修法、不写结论**。
> 采集时刻：2026-12-10 22:40–22:52（+08:00）。采集期间 build-r8 持 `target` 锁，全程只读，未碰 `.rs`、未碰构建。

## 1 被测物与命令

| 侧 | 被测物 | 命令 |
|---|---|---|
| MATLAB | `26.1.0.3203278 (R2026a)` | `MATLAB.exe -batch "char_family_matlab"`，工作目录 `.tmp\stage\imag-truth` |
| TensorLab 新锚 | `docs\review\2026-12-09-debug-leak-siblings\exe-frozen\tensorlab-1A523765.exe`（180,784,128 B / `1A5237657C2F34E5BC45D4357F4F72F60521040E148B9EAC11C59BCC22075417`） | `run ".tmp\stage\imag-truth\char_family_tl.m" --timeout-ms 240000 --compat-mode matlab\|runmat` |
| TensorLab 老锚（仅用于第 4 节归因） | `docs\review\2026-12-09-final-regate\exe-frozen\tensorlab-BB986306.exe`（180,847,104 B / `BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE`） | 同上，无 `--compat-mode` 参数 |

脚本：`char_family_matlab.m`（1,634 B）、`char_family_tl.m`（5,037 B）。原始输出：`char_family_matlab.out.txt`、`char_family_tl_closed.out.txt`、`char_family_tl_open.out.txt`。
**未使用** `target\debug\tensorlab.exe`。

**门开列的取值口径**：`v = <expr>;` —— 取回返回值。这一点很关键，第 4 节说明原因。

## 2 三列并排（11 格 A1–A9/B1–B2 + 3 格参照 S1/S4/S5）

| 格 | 表达式 | MATLAB R2026a | TL 门关 | TL 门开（取值形态） |
|---|---|---|---|---|
| A1 | `corr('abc','def')` | ERR `MATLAB:invalidType`（要求 double/single） | ERR `RunMat:corr:InvalidArgument`（unsupported input type char） | ERR `RunMat:corr:InvalidArgument`（**name-value options must be provided in pairs**） |
| A2 | `histcounts('abc')` | ERR `MATLAB:histcounts:NonNumericInput` | ERR `histcounts`（char 拒绝） | **OK double 1×10** |
| A3 | `tsne('abc')` | ERR `stats:internal:utils:NumericRequiredNamed` | ERR `RunMat:tsne:InvalidArgument` | **OK double 1×2** |
| A4 | `boxplot('abc')` | ERR `stats:boxplot:XNumeric` | ERR `RunMat:boxplot:InvalidArgument` | **OK double 1×6** |
| A5 | `filter2(1,'abc')` | **OK double 1×3 = [97 98 99]** | ERR `RunMat:filter2:InvalidInput` | **OK 1×3 = [97 98 99]（与真值逐值相同）** |
| A6 | `filter2('abc',1)` | **OK double 1×1 = [98]** | ERR `RunMat:filter2:InvalidInput` | **OK 1×1 = [98]（与真值逐值相同）** |
| A7 | `histogram2('abc','def')` | ERR `MATLAB:unrecognizedStringChoice` | ERR `RunMat:histogram2:InvalidArgument` | **OK double 1×1** |
| A8 | `histogram2(1,'def')` | ERR `MATLAB:histogram2:invalidType` | ERR `RunMat:histogram2:InvalidArgument` | ERR `RunMat:histogram2:InvalidArgument`（X and Y must contain the same number of elements） |
| A9 | `sub2ind([2 2],1,'a')` | ERR `MATLAB:sub2ind:IndexOutOfRange` | ERR `RunMat:sub2ind:InvalidInput`（char 拒绝） | ERR `RunMat:sub2ind:IndexBounds`（Index exceeds the number of columns in dimension 2.） |
| B1 | `qqplot('abc')` | **OK `matlab.graphics.primitive.Line` 3×1**（确实画了图） | ERR `RunMat:qqplot:InvalidArgument` | **OK double 3×1（类型与真值不同）** |
| B2 | `mvnrnd('abc','abc')` | ERR `MATLAB:math:mustBeFloat` | ERR `RunMat:mvnrnd:InvalidArgument` | **OK double 1×3** |
| S1 | `sum('abc')` | OK **294** | ERR `RunMat:sum:InvalidInput` | OK **294**（与真值相同） |
| S4 | `mean('abc')` | OK **98** | ERR `RunMat:mean:InvalidInput` | OK **98**（与真值相同） |
| S5 | `max('abc')` | OK **double 99** | ERR `RunMat:max:InvalidInput` | ERR `RunMat:max:InvalidInput`（expected numeric or logical input） |

## 3 计数（只报算术，不作解释）

**14 格整体（11 格 + S1/S4/S5）**

| | 与真值「报错/成功」一致 | 不一致 |
|---|---|---|
| TL 门关 | **8 / 14**（真值报错的 8 格都报错） | 6 / 14（真值成功的 6 格全被拒） |
| TL 门开 | **8 / 14**（A1、A5、A6、A8、A9、B1、S1、S4） | 6 / 14（A2、A3、A4、A7、B2 误成功；S5 误报错） |

两档各 8/14，但**错的是互补的两组**。

**只看 11 格（A1–A9、B1、B2）**

- 真值**成功**的只有 **3 格**：A5（`[97 98 99]`）、A6（`[98]`）、B1（Line 句柄）。
- 真值**报错**的有 **8 格**：A1、A2、A3、A4、A7、A8、A9、B2。
- TL 门开：成功 8 格（A2、A3、A4、A5、A6、A7、B1、B2），报错 3 格（A1、A8、A9）。
  - 该成功的 3 格都成功了（A5/A6 逐值相同；B1 类型不同）。
  - 该报错的 8 格里，**5 格被放过**（A2、A3、A4、A7、B2）。
- TL 门关：11 格全报错。⇒ 8 格「报错」正确，3 格「报错」错误。

**只登记、不解释**：`max('abc')` 在 R2026a 是**成功**且返回 `double 99`，TL 两档都拒绝。⇒ 「char 家族」在 R2026a 的语义是「按 char 的码值当数值看」（`sum`=294、`mean`=98、`max`=99、`filter2` 直接吃码值），而这与「该报错的 8 格」并存——**哪一格该宽容、哪一格该拒绝，由每个函数自己的规则决定，不存在一条统一的 char 规则**。

## 4 报红：我方 R6「门开 11 格 0/11」的测量口径有缺陷

R6 的 11 格是用 `chk_door_closed_baseline.m` 的 `emit(tag, @() expr)` 测的，`emit` 内部是 `f();`——**丢弃返回值**。今天追加三组对照，结果如下（全部真跑，脚本与输出都在 `.tmp\stage\imag-truth\`）：

| 探针 | 门开 | 门关 | 老锚 BB986306 |
|---|---|---|---|
| `num_histcounts_stmt` = `@() histcounts(1:3)` 丢弃输出 | ERR `RunMat:CellIndexType` | ERR `RunMat:CellIndexType` | ERR `RunMat:CellIndexType` |
| `num_sum_stmt` = `@() sum(1:3)` 丢弃输出 | ERR `RunMat:CellIndexType` | ERR `RunMat:CellIndexType` | ERR `RunMat:CellIndexType` |
| `num_size_stmt` = `@() size(ones(2))` 丢弃输出 | ERR `RunMat:CellIndexType` | ERR `RunMat:CellIndexType` | ERR `RunMat:CellIndexType` |
| `char_histcounts_stmt` = `@() histcounts('abc')` 丢弃输出 | ERR `RunMat:CellIndexType` | ERR `histcounts`（char 拒绝） | ERR `histcounts` |
| `char_histcounts_assign` = `v = histcounts('abc')` 取值 | OK numel=10 | ERR `histcounts` | ERR `histcounts` |

三条硬事实：

1. `RunMat:CellIndexType / Unsupported cell index type` **对纯 double 输入同样触发**（`sum(1:3)`、`size(ones(2))`）。
2. 触发条件与 char、与门态**都无关**：只要「函数被丢弃返回值地调用」（语句形式、在匿名句柄/函数内），任何内置函数都抛它；顶层脚本语句形式不抛（`ctx1_top_stmt|OK`）。
3. 它在**老锚 `BB986306` 上一样复现** ⇒ 不是 r7 改动引入的回归。

**所以**：R6 的「门开 11 格 0/11、11 格全报错」在取值形态下不成立——A2/A3/A4/A5/A6/A7/B1/B2 八格能取回值。R6 那次的 11 格测到的其实是上面这个 `nargout=0` 通用缺陷，**不是 char 家族的通过率**。这条红记在我名下：口径缺陷，不是环境问题。R6 已签署的 0/11 数字不撤回原始记录，但**不能再被当成 char 家族的对齐度**引用。

同类影响面提醒（未逐项复测，仅指出）：R6 里凡是用 `emit()` 包着测的格（11 格、入口探针 S1/S2/S3/S5 的报错项）都带这个口径；`chk_shared_entry_probe.m` 中能打印出 294/98 的那两格是因为把返回值传给了 `fprintf`（取值形态），所以那两格是干净的。

## 5 `max` 的调用链：它不走共享入口

| 事实 | 证据位置 |
|---|---|
| 共享入口是 `value_into_tensor_impl`，char 臂在 guard 内 | `third_party\runmat\runmat-runtime\src\builtins\common\tensor.rs:267`（函数体）、`:276-278`（`Value::CharArray(chars) if crate::compatibility::runmat_extensions_enabled() => character_to_tensor(&chars)`）、`:292-294`（`pub fn value_into_tensor_for` 转发到 impl） |
| `sum` 走共享入口 | `builtins\math\reduction\sum.rs:766` `tensor::value_into_tensor(value).map_err(sum_invalid_input)?` |
| `mean` 走共享入口 | `builtins\math\reduction\mean.rs:1781` `tensor::value_into_tensor_for("mean", value)` |
| `max` **不走**共享入口 | `builtins\math\reduction\max.rs:1264` 起 `fn materialize_for_max(name, value) -> BuiltinResult<InputData>`，自己 `match value`；`:1292-1300` 把 `Value::String / StringArray / **CharArray** / SparseTensor / Symbolic / SymbolicArray / Cell` 一并归入 `Err(max_invalid_input("{name}: expected numeric or logical input, received non-numeric value"))`。全文件**没有** `value_into_tensor` / `value_into_tensor_for` 调用（`grep -n "value_into_tensor"` 在 `builtins\math\reduction\` 下命中 `bounds/cummax/cummin/cumprod/cumsum/cumtrapz/diff/gradient/mean/median/moving/prod/std/sum/var`，**不含 max.rs / min.rs**） |
| `min` 与 `max` 同构（代码级观察，**未实测**） | `builtins\math\reduction\min.rs:1023` `fn materialize_for_min(...)`，`:1051-1059` 同样把 `Value::CharArray(_)` 归入 `expected numeric or logical input` |

⇒ 「`max` 两档都报错」的机制位置已定位到 `materialize_for_max` 自己的 match，与共享入口的 char 臂无关；门开也不能改变它。**本文不对修法作任何主张。**

## 6 边界（本文不覆盖）

- 门开态那 5 格「误成功」只登记了 `class/numel`，**未比较数值内容**（MATLAB 侧无真值可比，因为它报错）。
- 未测 `min`、未测 `sort`/`strcmp` 等其它 char 相关内置。
- 未测多行 char（`['abc';'def']`）、空 char `''`、Unicode char（码值 >255）。
- 未测 `nargin/nargout` 显式的 `nargout(f,0)` 形式；第 4 节的触发条件只验证到「语句形式 + 在句柄/函数内」这一层，未下沉到 VM 侧代码。
- 第 4 节的归因只用了两个锚（`1A523765`、`BB986306`），未回溯更早的锚。
- 第 2 节 MATLAB 侧只用 `-batch` 单入口，未用 GUI 复核。

## 7 产物三元组（现采，2026-12-10 22:46）

格式：`path | bytes | LF/CR | sha256 | mtime`。口径 A（行数）未用；跨版本只比 bytes + sha256。

| 产物 | bytes | LF | CR | sha256 | mtime |
|---|---|---|---|---|---|
| `docs\review\2026-12-10-l5-char-family-phase2\TRUTH-AND-CURRENT-R1.md`（本文，**添加本节前的版本**） | 10,098 | 109 | 0 | `FDAECBBE8132781BD4E00A805C39CB5DAA422D6F62CDFBFBD3DD846D5A027D89` | 22:45:50.323 |
| `.tmp\stage\imag-truth\char_family_matlab.out.txt` | 2,012 | 51 | 51（MATLAB 出 CRLF） | `5CB4E617DA3A47D4C0D5FE1DB7C666C726C0A9D43E8591B35CC9C7E6A9B47486` | 22:40:27.173 |
| `.tmp\stage\imag-truth\char_family_tl_closed.out.txt` | 2,070 | 44 | 0 | `82B04705006918A6BF95B7051466829AE75F8A77655E9A40511435292686D8A7` | 22:40:49.409 |
| `.tmp\stage\imag-truth\char_family_tl_open.out.txt` | 1,084 | 38 | 0 | `58E0D6B630022F70A3D82C898E7786FDD664829F9587396904CFBBB7D9487094` | 22:40:50.875 |
| `.tmp\stage\imag-truth\nargout0_generic_runmat.out.txt` | 460 | 8 | 0 | `0C42AA5CA0D2A9B51259655119B1B92AEB4CAF039D473F346C4AA3717C7D5FDF` | 22:45:02.575 |
| `.tmp\stage\imag-truth\nargout0_generic_matlab.out.txt`（新锚） | 556 | 8 | 0 | `8499DE95FB6EB17ED5B57C3DA18BA815B20245ECA594B34CBE39A37485F0AA00` | 22:45:03.500 |
| `.tmp\stage\imag-truth\nargout0_generic_BB986306.out.txt`（老锚） | 556 | 8 | 0 | `8499DE95FB6EB17ED5B57C3DA18BA815B20245ECA594B34CBE39A37485F0AA00` | 22:45:25.528 |
| `.tmp\stage\imag-truth\anon_handle_runmat.out.txt` | 243 | 8 | 0 | `12CA6C482E6B074DA7C0C35B76194FAF64CDFCE39E11AA0589E70CC60006C10F` | 22:44:35.918 |
| `.tmp\stage\imag-truth\chk_nargout0_generic.m` | 869 | 32 | 0 | `C2B2BFFF2AFC2099EA164F41AB15FD12659DB95C6C5F77902BA652A2D97C6DC1` | 22:44:50.655 |
| `.tmp\stage\imag-truth\chk_anon_handle.m` | 1,589 | 60 | 0 | `3E3DF77F772FF713AD992DAF75B1871F9EF7BED6514241A86DD21D366EC4B211` | 22:44:23.639 |
| `.tmp\stage\imag-truth\chk_boundary_split.m` | 1,053 | 46 | 0 | `DD27B7766B0C9BF9B81DEF686FA91A04855419E60EB393024E7424F8D3BE64C8` | 22:43:59.442 |
| `.tmp\stage\imag-truth\chk_nargout_split.m` | 1,699 | 63 | 0 | `75FC91B1ABC8F675F578F9E457F7064FB077C1094689EC0F23130842E83326A9` | 22:43:27.754 |

**一个可复算的旁证**：新锚门关输出与老锚 BB986306 门关输出 **sha256 完全相同**（`8499DE95…AA00`），⇒ 第 4 节那条 `CellIndexType` 在两代二进制上行为逐字一致。

本文档自身的最新三元组在 `note` 里现采给出（本节写入后 sha 已变，不以表格值代表终稿）。

## 8 复现命令

```powershell
# MATLAB 真值
& 'D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe' -batch "char_family_matlab"   # 工作目录 .tmp\stage\imag-truth
# TensorLab 两档（固化副本，绝不用 target\debug）
& 'docs\review\2026-12-09-debug-leak-siblings\exe-frozen\tensorlab-1A523765.exe' run ".tmp\stage\imag-truth\char_family_tl.m" --timeout-ms 240000 --compat-mode matlab
& 'docs\review\2026-12-09-debug-leak-siblings\exe-frozen\tensorlab-1A523765.exe' run ".tmp\stage\imag-truth\char_family_tl.m" --timeout-ms 240000 --compat-mode runmat
# 第 4 节的归因探针
& 'docs\review\2026-12-09-debug-leak-siblings\exe-frozen\tensorlab-1A523765.exe' run ".tmp\stage\imag-truth\chk_nargout0_generic.m" --timeout-ms 240000 --compat-mode runmat
& 'docs\review\2026-12-09-final-regate\exe-frozen\tensorlab-BB986306.exe' run ".tmp\stage\imag-truth\chk_nargout0_generic.m" --timeout-ms 240000
```

**Caveat（口径提醒）**：MATLAB 的 stdout 是 **UTF-8**，`ProcessStartInfo` 默认按系统 OEM(936) 解码会得到乱码。取 MATLAB 输出必须显式
`$psi.StandardOutputEncoding = New-Object System.Text.UTF8Encoding($false)`；我第一次采就成了乱码，已重采（乱码版本 2,177 B，正确版本 2,012 B，两次程序判定结果一致，只是中文消息不同）。

## 9 门开 5 格「误成功」的返回值形态（class / numel / 元素 sha 三件）

被测物同上（`1A523765` 固化副本），脚本 `chk_open_form5.m`（2,318 B）。原始输出 `open_form5_runmat.out.txt`：548 B / LF 17 / CR 0 / `5E8B48D500C62F7F1C2CAFE5C0FFDF2D3D3CF49662B23D623EE4ECEACD65E952`；**连跑两次逐字节相同**（同一 exe 对该探针确定性，不外推为随机算法可复现）。

**元素 sha 口径（可复算）**：对每个 `elements=` 整行（含行尾那个空格、不含换行符）按 UTF-8 取 SHA-256。元素格式 `%.17g` + 单空格分隔。

| 格 | 表达式 | class | numel | size | 元素（全量） | `elements=` 行 bytes / sha256 |
|---|---|---|---:|---|---|---:|---|
| A2 | `histcounts('abc')` | double | 10 | 1×10 | `1 0 0 0 0 1 0 0 0 1` | 29 / `B22C427486A5BC4B5551276993F2ACDAE00DAD1F0195232B2C5DAF668C9BD2A3` |
| A3 | `tsne('abc')` | double | 2 | 1×2 | `0 0` | 13 / `0C08866865626A865F944917B8B207C88EC67B9E7BB2DC92C20CB245EE9E3DDF` |
| A4 | `boxplot('abc')` | double | 6 | 1×6 | `1099511627776 1099511627777 1099511627778 1099511627779 1099511627780 1099511627781` | 93 / `73E4A31E8842853067D191118BFDDCD3B749208CE725F7F13F3227C950EB637E` |
| A7 | `histogram2('abc','def')` | double | 1 | 1×1 | `1099511627782` | 23 / `AD2ECD7CAB1E9FDE03E4BCB8D502D2ED5225E213BA40D35A9153B0CB0C130493` |
| B2 | `mvnrnd('abc','abc')` | double | 3 | 1×3 | `114.90429638266482 86.471714807692024 102.87523330884301` | 66 / `DFC3C7463601F060E7EF83EC050BC79509AC543E8CEEEB04907C9F1D41D5BABA` |

**形态事实（只记录，不判定成因）**

- A4 的 6 个元素是 `2^40 + {0,1,2,3,4,5}`（`2^40 = 1099511627776`）连号，A7 的 1 个元素是 `2^40 + 6` 连号续位 ⇒ 两者是**同一族的连号整数**，不是 char 码值（97/98/99），也不是统计量。
- A2 返回 10 个元素的 0/1 计数型形态（含三个 1）。
- A3 返回两个 0。
- B2 返回 3 个非整数浮点。
- 这 5 格在 R2026a 真值里**全部报错**（见 §2），因此**没有可比的数值真值**；上表记录的是 TL 侧返回值形态本身，作为二期单修完后「是否不再产出这些形态」的对照基线。

## 10 探针自检（正控 / 负控）——测点脚本也会坏

按 Leader 22:47 的要求，任何探针先证明它能区分再拿去取证。本次用到的探针及其自检状态：

| 探针 | 形态 | 正控（真值成功格） | 负控（真值报错格） | 能区分？ | 结论 |
|---|---|---|---|---|---|
| `char_family_tl.m`（取值形态 `v = expr`） | 14 格 | S1 `sum`→294、S4 `mean`→98、A5→`97 98 99`、A6→`98`（均与真值一致） | A1→ERR、A8→ERR、A9→ERR | **能** | 本文件 §2 的取值形态列**可用** |
| `char_family_matlab.m` | 14 格 | 同左（真值侧本身） | 同左 | **能** | 真值列可用 |
| `chk_door_closed_baseline.m`（`emit()` 内 `f();`，**丢弃返回值**） | 11 格 | 无（真值成功的 A5/A6/B1 也报错，即正控**失败**） | A1/A8/A9 报错（负控"通过"但原因是同一个通用缺陷） | **不能** | **坏探针**：正控失败即应作废；它产出的 `0/11` 见 §4 报红 |
| `chk_shared_entry_probe.m`（把返回值传给 `fprintf`） | 5 格 | S1=294、S4=98、S2=97,98,99、S3=3 | S5 `max`→ERR | **能** | R6 §3 那四格可用 |
| `chk_nargout0_generic.m` | 6 格（3 个数值对照 + 2 个 char + 1 个取值参照） | `char_histcounts_assign`→OK numel=10 | `num_*_stmt` 全报错（同缺陷） | **能**（它就是为定位缺陷而写的判别探针） | §4 归因可用 |
| `chk_boundary_split.m` / `chk_anon_handle.m` / `chk_nargout_split.m` | 4 / 6 / 12 格 | `ctx1..ctx4` 全 OK（顶层/函数内语句与赋值） | 匿名句柄丢弃返回值→`CellIndexType` | **能** | §4 的触发条件可用 |
| `chk_open_form5.m` | 5 格 | 无正控（5 格真值全报错，**本探针不打算判对错**，只记形态） | — | 不适用 | 仅作形态记录，不作判据 |

**留档要求已满足**：上述 7 个探针脚本 + 全部原始输出都在 `.tmp\stage\imag-truth\`，其中坏探针 `chk_door_closed_baseline.m`（在 `docs\review\2026-12-09-debug-leak-siblings\`）**原样保留，不修改**，作为「正控失败即作废」的反例。

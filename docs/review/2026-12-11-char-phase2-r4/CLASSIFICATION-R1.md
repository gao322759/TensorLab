# TL-L5-CHAR-FAMILY-PHASE2（r4）— 锚裁定 · 正控 · 11 格 (i)/(ii) 归类（R1）

- 任务：`TL-L5-CHAR-FAMILY-PHASE2` r4（负责人 runtime-lead）
- 本文只做三件事：**交换锚正控**、**做 11 格 (i)/(ii) 归类**、**报窗口计划**。本文**不改一行源码**。
- 采集时刻：2026-12-11 00:1x–00:3x（+08:00）。全程零构建、零 `cargo`、零 `.rs` 改动。

---

## §1 锚裁定（按 Leader 00:23 指令）

| 角色 | 文件（全路径） | bytes | mtime | sha256 |
|---|---|---|---|---|
| **主锚（本单被测物）** | `F:\软件开发\TensorLab\docs\review\2026-12-10-l2-sind-cosd-degree\exe-frozen\tensorlab-88602334.exe` | 180,770,304 | 2026-12-10 23:28:50.139 | `886023346D623C74CC22CBB558413674E9DE865F16FD409ECDCF5014DB311BDF` |
| **对照锚（r7，保留）** | `F:\软件开发\TensorLab\docs\review\2026-12-09-debug-leak-siblings\exe-frozen\tensorlab-1A523765.exe` | 180,784,128 | 2026-12-10 22:07:32.589 | `1A5237657C2F34E5BC45D4357F4F72F60521040E148B9EAC11C59BCC22075417` |
| **已弃用（不得再作门态被测物）** | `F:\软件开发\TensorLab\target\artifacts\tensorlab-verbatim-016b163e-20261208-065504.exe` | 180,771,328 | 2026-12-08 06:47:39.979 | `016B163ECC159932C4B66E5095B038C3C5513DCDAAF4E386D39564A7FED044FE` |

**弃用理由（行为级，非推测）**：在该 exe 上 `TENSORLAB_COMPAT_MODE=RunMat` 与不设该变量**结果完全相同** —— `sum('abc')` 两种情况下都是 exit=1 `sum: invalid input: sum: unsupported input type char; expected numeric or logical values`。即「门开」在该二进制上取不到。用它做门开态取证，会把全部「门开」格测成「门关」（红绿全假）。

---

## §2 换锚前必须交的正控（Leader 00:23 要求，已交）

全部在 **r8 主锚**上实跑，`run <file> --timeout-ms 240000 --compat-mode matlab|runmat`：

| # | 探针 | 门态 | exit | 输出/错误原文 |
|---|---|---|---|---|
| P1 | `sumchar.m` = `x = sum('abc'); disp(class(x)); disp(x);` | `matlab`（关） | 1 | `Error (line 1): sum: invalid input: sum: unsupported input type char; expected numeric or logical values` |
| P2 | 同上 | `runmat`（开） | **0** | `class=` `double` / `val=` `294` |
| P3 | `capos.m` = `ZEROS(3)` + `AbS(-1)` + `Zeros(2)` | `matlab` | **0** | `ZEROS size` `3 3`；`ZEROS a11` `0`；`AbS` `1`；`Zeros size` `2 2` |
| P4 | `cbad.m` = `SIN(1)`（负控） | `matlab` | 1 | `Error (line 1): Undefined function: SIN` |
| P5 | `frc.m` = `d = [1 -2i]; disp(size(d));`（旁证，非本单） | `matlab` | 0 | `juxt size` `1 1`（虚数并置缺陷在 r8 仍在，供 `IMAG-JUXTAPOSITION-V2` 用） |

⇒ **P1/P2 证明「门在 r8 上真的能开」**（换锚前置条件满足）；**P3 证明 6 名豁免（`ZEROS`/`AbS`/`Zeros`）在当前二进制上仍成立**；**P4 证明探针能区分成功/失败**（不是永远绿）。

原始件：`F:\软件开发\TensorLab\.tmp\stage\charp2\`（`sumchar.m`/`capos.m`/`cbad.m`/`frc.m` + 对应 `.out.txt`/`.err.txt`）。

### §2.1 前一轮 14 格门态结果用的是哪个 exe（Leader 回查 ①）

**是 r7 `1A523765`，不是 `016B163E`。** 出处：`F:\软件开发\TensorLab\docs\review\2026-12-10-l5-char-family-phase2\TRUTH-AND-CURRENT-R1.md` §1 第 11 行原句：

> `docs\review\2026-12-09-debug-leak-siblings\exe-frozen\tensorlab-1A523765.exe`（180,784,128 B / `1A523765…075417`） | `run ".tmp\stage\imag-truth\char_family_tl.m" --timeout-ms 240000 --compat-mode matlab|runmat`

同文 §1 第 15 行另有原句：**未使用** `target\debug\tensorlab.exe`。

**该批的门能开，正控如下**（00:1x 现跑，同一个 r7 二进制）：
- `sum('abc')` 门关 = exit 1 `sum: invalid input: sum: unsupported input type char; …`
- `sum('abc')` 门开 = exit 0 → `double 294`

⇒ 上一轮「门开 A2/A3/A4/A7/B2 误成功」**不需要重判**，那批结论的门态是真的。

### §2.2 r7 与 r8 的 14 格逐格比对（Leader 要求「不许取其一」）

同一脚本 `F:\软件开发\TensorLab\.tmp\stage\imag-truth\char_family_tl.m`（5,037 B）在 r8 上重跑两态，与 r7 已有输出做**逐行**比对：

| 对比 | 行差异数 |
|---|---|
| r7 门关 `char_family_tl_closed.out.txt` vs r8 门关 `C_cf_closed.out.txt` | **0** |
| r7 门开 `char_family_tl_open.out.txt` vs r8 门开 `C_cf_open.out.txt` | **0** |

⇒ 两锚在 14 格上**逐字节同构**（输出 2,070 B / 1,084 B 两侧一致），**无逐格差异可报**。

---

## §3 11 格逐格 (i)/(ii) 归类

### §3.1 判据（可复核，不靠印象）

对每一格查该 builtin 实现文件内是否命中共享 char 入口：

```
grep -n "value_into_tensor\|value_into_tensor_for\|character_to_tensor\|runmat_extensions_enabled" <fn>.rs
```

- **命中 `value_into_tensor_for(...)`** ⇒ 该函数把入参交给共享门 ⇒ 门开时 `Value::CharArray` 被 `character_to_tensor` 吸收成 F64 ⇒ 该格差异是**共享门吸收的必然后果 ⇒ (i)**。
- **零命中（且自己 `match` 拒绝 CharArray）** ⇒ **另有独立校验缺失 ⇒ (ii)**。

### §3.2 表（真值 / 门关 / 门开 取自 §1 已核过的 14 格表，逐格附注入点行号）

| 格 | 表达式 | R2026a 真值 | TL 门关 | TL 门开 | 注入点（共享门命中行） | 归类 |
|---|---|---|---|---|---|---|
| A1 | `corr('abc','def')` | ERR `MATLAB:invalidType` | ERR `RunMat:corr:InvalidArgument` | ERR `RunMat:corr:InvalidArgument`（**name-value options must be provided in pairs**） | `builtins\stats\summary\corr.rs:383` `tensor::value_into_tensor_for(NAME, gathered)` | **(i)**：吸收后 char 变 1×3 数值，第二个 char 被当 name-value 参对 ⇒ 报 pairs。已报错，仅 identifier/语义与真值不同 |
| A2 | `histcounts('abc')` | ERR `MATLAB:histcounts:NonNumericInput` | ERR（char 拒绝） | **OK double 1×10** | `builtins\stats\hist\histcounts.rs:345` `tensor::value_into_tensor_for(BUILTIN_NAME, value)` | **(i)** 误成功（应报错） |
| A3 | `tsne('abc')` | ERR `stats:internal:utils:NumericRequiredNamed` | ERR `RunMat:tsne:InvalidArgument` | **OK double 1×2** | `builtins\stats\ml\tsne.rs:300` / `:514` 两处 `value_into_tensor_for(NAME, …)` | **(i)** 误成功 |
| A4 | `boxplot('abc')` | ERR `stats:boxplot:XNumeric` | ERR `RunMat:boxplot:InvalidArgument` | **OK double 1×6** | `builtins\stats\summary\boxplot.rs:714`（另 `:1195/:1415/:1527`） | **(i)** 误成功；返回值是真绘图句柄 `2^40+k`（另见 `TL-L5-PLOT-CHAR-GATE` r2） |
| A5 | `filter2(1,'abc')` | **OK double 1×3 = [97 98 99]** | ERR `RunMat:filter2:InvalidInput` | **OK 1×3 = [97 98 99]**（逐值同） | `builtins\image\filters\filter2.rs:383`（另 `:385/:465`） | **(i)**，且**门开已对齐**（无待办） |
| A6 | `filter2('abc',1)` | **OK double 1×1 = [98]** | ERR `RunMat:filter2:InvalidInput` | **OK 1×1 = [98]**（逐值同） | 同上 | **(i)**，**门开已对齐** |
| A7 | `histogram2('abc','def')` | ERR `MATLAB:unrecognizedStringChoice` | ERR `RunMat:histogram2:InvalidArgument` | **OK double 1×1** | `builtins\plotting\ops\histogram2.rs:667`（x）/ `:676`（y） | **(i)** 误成功 |
| A8 | `histogram2(1,'def')` | ERR `MATLAB:histogram2:invalidType` | ERR `RunMat:histogram2:InvalidArgument` | ERR `RunMat:histogram2:InvalidArgument`（**X and Y must contain the same number of elements**） | 同上 | **(i)**：已报错，仅 identifier/触发点不同（1 vs 3 个元素） |
| A9 | `sub2ind([2 2],1,'a')` | ERR `MATLAB:sub2ind:IndexOutOfRange` | ERR `RunMat:sub2ind:InvalidInput`（char 拒绝） | ERR `RunMat:sub2ind:IndexBounds`（**Index exceeds the number of columns in dimension 2.**） | `builtins\array\indexing\sub2ind.rs:254` `tensor::value_into_tensor_for("sub2ind", materialised)` | **(i)**：吸收后 `'a'`→97 越界，报的是越界而非类型 |
| B1 | `qqplot('abc')` | **OK `matlab.graphics.primitive.Line` 3×1** | ERR `RunMat:qqplot:InvalidArgument` | **OK double 3×1**（类型与真值不同） | `builtins\stats\summary\qqplot.rs:375` `tensor::value_into_tensor_for(NAME, gathered)` | **(i)** + 绘图返回类型问题：char 吸收不解释「Line vs double」，后者属 `PLOT-CHAR-GATE` 范畴 |
| B2 | `mvnrnd('abc','abc')` | ERR `MATLAB:math:mustBeFloat` | ERR `RunMat:mvnrnd:InvalidArgument` | **OK double 1×3** | `builtins\stats\random\mvnrnd.rs:419` `tensor::value_into_tensor_for(NAME, gathered)` | **(i)** 误成功 |
| **S5** | `max('abc')` | **OK double 1×1 = 99**（本次现采） | ERR `RunMat:max:InvalidInput` | ERR `RunMat:max:InvalidInput`（**两态逐字相同**） | **零命中**：`builtins\math\reduction\max.rs` 全文只有 `:2993/:3011/:3421` 三处 `push_runmat_extensions_enabled`，**全在 `#[cfg(test)]` 内**；`materialize_for_max` 自持 `match`（`:1264`），char 归错 `:1292-1300` | **(ii)** 独立校验缺失 |
| **S5'** | `min('abc')` | **OK double 1×1 = 97**（本次现采，补齐原单「未实测」） | ERR `RunMat:min:InvalidInput` | ERR `RunMat:min:InvalidInput`（两态同句） | **零命中**：`min.rs` 无 `value_into_tensor*`/`character_to_tensor`/`compatibility::`（0 处）；`:1023 fn materialize_for_min`、char 臂 `:1051-1059`（消息点 `:1058`） | **(ii)** |

### §3.3 计数（分子 + 分母都给）

- **11 格（A1–A9、B1、B2）分母 = 11**
  - (i) = **11 / 11**
  - (ii) = **0 / 11**
  - 细分：(i) 中「门开已对齐」2 格（A5、A6）；「门开已报错、仅 identifier/语义不同」3 格（A1、A8、A9）；「门开误成功」5 格（A2、A3、A4、A7、B2）；「门开成功但类型不同」1 格（B1，附带绘图返回类型问题）。
- **参照格 3 格（S1 `sum`、S4 `mean`、S5 `max`）分母 = 3**
  - (i) = 2（S1、S4：门开已与真值一致 294 / 98）
  - (ii) = 1（S5 `max`）；同构补测 S5' `min` 亦 (ii) ⇒ **(ii) 实测集合 = {max, min}，2 个函数**

### §3.4 这一节的直接后果（只陈述，不主张）

**11 格内没有一个 (ii)。** 即：本单在 11 格上**不存在「按 (ii) 直接修」的对象**；要改 11 格里任何一格，都等于给共享门的吸收结果加**例外**，属行为判决（Leader 明令不代批、须用户批准）。
**(ii) 只出现在 14 格参照组里的 `max`/`min`。**

---

## §4 `max`/`min` 的两态行为格（Leader 已接受，此处留完整记录）

| 项 | `max('abc')` | `min('abc')` |
|---|---|---|
| R2026a 真值（本次现采，`bin\win64\MATLAB.exe -batch`） | `class=double size=[1 1] val=99` | `class=double size=[1 1] val=97` |
| TL 门关（r8） | exit 1 `Error (line 1): max: invalid input: max: expected numeric or logical input, received non-numeric value` | exit 1 `Error (line 1): min: invalid input: min: expected numeric or logical input, received non-numeric value` |
| TL 门开（r8） | exit 1，**与门关逐字相同** | exit 1，**与门关逐字相同** |
| identifier（代码级；CLI 只回显文案） | `RunMat:max:InvalidInput`（`max.rs:384`；构造器 `:503 fn max_invalid_input`；消息 `:1298-1300`） | `RunMat:min:InvalidInput`（`min.rs` 同构；消息 `:1058`） |
| 正控（证明探针能区分） | `max([1 2 3])` 门关 exit 0 → `double 3` | — |
| 门控正控 | `sum('abc')` 门关 err / 门开 `double 294`（见 §2 P1/P2） | 同 |

附带真值（本次现采）：`max('abc','def')` 在 R2026a **报错** `第二个参量无效。要指定其他参量，请使用 max(A,[],...)。`（exit=1）⇒ 若将来给 `max` 开 char 臂，必须只开「单参」路径，不得顺手放开「第二个 char 位置参数」。

---

## §5 门关整树判等：现在还没做（本文无改动，故无回归可测）

本单截至本文**未改任何源码**，因此「门关整树判等」尚不产生对象。它只在窗口内改完 `max.rs`/`min.rs` 后才有意义，方案见 §6。

---

## §6 窗口计划（若要动 `max`/`min` 这两个 (ii)）——**待 Leader 批**

> 前提：`TL_TEST_R8` 测试编译窗口必须先关；一次只开一个窗口；不碰 6 名与 L1–L7 大小写（不属本单）。

**改动面（2 文件，各 1 处 char 臂）**

1. `F:\软件开发\TensorLab\third_party\runmat\runmat-runtime\src\builtins\math\reduction\max.rs`
   - `:1292-1300` 的 `Value::String(_) | Value::StringArray(_) | Value::CharArray(_) | Value::SparseTensor(_) | ...` 里**把 `Value::CharArray(_)` 从错误臂摘出**，改为：门开时（`crate::compatibility::runmat_extensions_enabled()`）走 `tensor::value_into_tensor_for(name, value)` 转 `InputData::Real`，门关时保持现有 `max_invalid_input(...)` 文案（逐字不变）。
2. `F:\软件开发\TensorLab\third_party\runmat\runmat-runtime\src\builtins\math\reduction\min.rs`
   - `:1051-1059` 同构处理（`min_invalid_input`，消息点 `:1058`）。
3. 两文件各加 1 组单测：门开 `max('abc')` → 99 / `min('abc')` → 97；门关 → 原 identifier；`max([1 2 3])` 不变（防回归）。**不改任何既有断言**。

**窗口形态（三选一，等你点）**

| 方案 | 形态 | 预估时长 | 预估内存 |
|---|---|---|---|
| W1 | 现有 r8 构建链路的增量构建（只 2 个 crate 变动：`runmat-runtime` 及其下游），产物直接落到 `target\artifacts\` | 复用 r8 增量特征：**6–12 min**（r8 全量曾 58m37s，本次不是全量） | cargo+rustc 峰值按 r8 同量级估 **3–4 GB**（未实测，标未测） |
| W2 | 计划任务（Task Scheduler）在窗口内一次性跑 `build + 复制 exe-frozen + 三元组现采` | 同上 + 1 min | 同上 |
| W3 | 你指定的 bat | 听你 | 听你 |

**窗口内必做的验收序列（顺序固定）**

1. 改前现采两文件三元组（`bytes / LF / CR / sha256 / mtime`）；
2. `cargo build --release -p runmat-runtime`（或项目既有构建入口，按你指定的那一个）；
3. 产物复制为 `docs\review\2026-12-11-char-phase2-r8-fix\exe-frozen\tensorlab-<新前8>.exe` + 现采三元组；
4. **正控**：`sum('abc')` 两态（必与 §2 P1/P2 同）；
5. **目标格**：`max('abc')`/`min('abc')` 门开 → 99 / 97，门关 → 原文案逐字；
6. **负控/守门**：`max([1 2 3])`=3、`max('abc','def')` 仍报错、`max('abc')` 不改变「第二个参量」语义；
7. **门关整树判等**：用 r8 与修后 exe 各跑同一批 `.m`（demos 全量 + `tests\**\*.m` + `tests\toolbox_cases` 对拍 runner），比 stdout sha 与退出码；`CHANGED` 只允许出现在 `max`/`min` 的 char 用例上，其余 0 差异；
8. 全流程不碰 6 名与 L1–L7 大小写。

**若你判「`max`/`min` 的 char 是否该被接受」属行为判决**（因为它放宽的是「输入接受面」），那就**本单不改**，我把 §3 归类表与 §4 两态行为格原样交付，等用户裁。**我不代判、不先改再问。**

---

## §7 未做 / 不可判（三档标注）

| 项 | 档 | 依据 |
|---|---|---|
| 11 格里 (i)/(ii) 的归因 | 已判（代码级 + 行为级双证） | §3.1 判据 + §3.2 每格行号 |
| `max.rs`/`min.rs` 改动后的实际耗时与内存 | **未测** | 未开窗口；§6 的 6–12 min / 3–4 GB 是**估算，不是实测**，不许当数据引用 |
| `histogram2` 的 A8 identifier 是否应改成 MATLAB 同义 | 不可判（行为/口径） | 属 identifier 粒度族，与 `TL-L8-ERRID-GRANULARITY` 同族，需那套口径统一，不在本单 |
| B1 的 `Line` vs `double` | 转 `TL-L5-PLOT-CHAR-GATE`（r2，blocked by 本单） | 绘图返回类型，与 char 吸收无因果 |
| `016B163E` 上「门开」不可用是「无门」还是「门坏」 | 不可判 | 只做了行为取证（两态同结果），未做二进制/代码级归属；**不影响本单换锚结论** |
| 门关整树判等的基线数字 | 未做 | 见 §5（本单至今无改动，无对象） |

---

## §8 结论

**GO-WITH-RISK**（归类与锚裁定完成，实现待批）

1. **锚**：主锚改 r8 `88602334…311BDF`，换锚正控已交（§2 P1/P2）；r7 保留为对照锚，14 格**逐行 0 差异**（§2.2）；`016B163E` 因「门开不可用」弃用（行为级证据）。
2. **11 格归类**：**(i) = 11/11，(ii) = 0/11** —— 11 格内没有可自主修的对象；改任何一格都需用户批行为判决。
3. **(ii) 只存在于 `max`/`min`**（参照组）：两态文案逐字相同 + 代码级零命中共享门；MATLAB 真值 `max=99`、`min=97`（本次现采）。
4. **风险**：若把 `max`/`min` 的 char 接受视为「放宽输入面」的行为变更，则本单在改动前必须由用户裁一次；我不代判（§6 末段）。

---

## §9 三元组（追加本行前一刻现采）

| bytes | LF | CR | bareLF | sha256 | mtime |
|---|---|---|---|---|---|
| 16,984 | 198 | 0 | 198 | `84B5513301C8D027E7C130FB7720307AA327044E1F4C53F8AEDD96B8221267CB` | 2026-12-11 00:24:59.867 |

> 自引用不收敛：本表给的是**追加前一刻**的现采值，最终三元组单独上报（不写回本文件）。证据件禁同名覆盖：重生成一律写 `CLASSIFICATION-R2.md`。

---

# 追加段（r4 单，00:27 Leader 裁定后补记；只增不改，§1–§9 原文一字不动）

## 10 结构性结论：PHASE2 的 11 格部分是「零代码改动」结论，决定权推给 `TL-L5-PLOT-CHAR-GATE`

11 格归类结果为 **(i)=11/11、(ii)=0/11**：11 格里**没有一格**是「函数自己的独立校验缺失」，**全部是共享 char 门（`tensor.rs:262-284`）的后果**。由此：

1. 改任何一格 = 给共享门**加例外**（单点白名单），而不是修某函数的漏检 ⇒ 属**行为判决**，本单不许动。
2. 因此本单 11 格部分的交付结论就是「**零代码改动**」——不是「没做完」，是「在本单口径下无可自主改动项」。
3. 决定权被推回 `TL-L5-PLOT-CHAR-GATE` 那张单。三种立场中，**只有「在共享门内加白名单拦」能同时满足用户 18:52 的 (a) 裁决与 R2026a 真值**——而那是**改共享门语义**，须用户批。**本文不替该单下任何结论，只记录这条通路。**

配套事实（同一次测量，供该单直接引用）：真值「成功」的只有 A5 `filter2(1,'abc')`→`[97 98 99]`、A6 `filter2('abc',1)`→`[98]`、B1 `qqplot('abc')`→`Line` 3×1 三格；真值「报错」的 A1/A2/A3/A4/A7/A8/A9/B2 八格门开态里**5 格被放过**（A2/A3/A4/A7/B2）、3 格仍报错（A1/A8/A9）。「哪格宽容、哪格拒绝，由每个函数自己的规则决定，不存在统一 char 规则」——这句同样属于该单，不属于本单。

## 11 门开态接受面扩宽（显式单列，不藏在 §6 里）

Leader 放行的 `max`/`min` 单参 char 改动，**在门开态把这两格从「报错」变成「成功」**：

| 格 | 门关（现状=改后必须不变） | 门开（改前） | 门开（改后目标） | R2026a 真值 |
|---|---|---|---|---|
| `max('abc')` | ERR `max: invalid input: max: expected numeric or logical input, received non-numeric value` | 逐字同左 | **OK double 1×1 = 99** | OK `double 99` |
| `min('abc')` | ERR `min: invalid input: min: expected numeric or logical input, received non-numeric value` | 逐字同左 | **OK double 1×1 = 97** | OK `double 97` |

**这是「放宽输入接受面」**：范围 = `max`/`min` × 门开 × 单参，其余全部不动。它落在用户 18:52 (a) 裁决覆盖面内、Leader 已批，但它**仍是可被用户否决的行为变更**，故单列于此，供上呈。

## 12 双参守门基线（r8 实测，两态；补上此前「未测」的 TL 侧）

| 格 | 脚本 | 门关 | 门开 | R2026a |
|---|---|---|---|---|
| D1 | `max('abc','def')` | ERR `Error (line 1): max: invalid input: max: expected numeric or logical input, received non-numeric value`，exit=1 | **逐字同左**，exit=1 | ERR（`第二个参数无效…请使用 max(A,[],…)`） |
| D2 | `min('abc','def')` | ERR `Error (line 1): min: invalid input: min: expected numeric or logical input, received non-numeric value`，exit=1 | **逐字同左**，exit=1 | ERR（同构） |

⇒ 双参在 TL 侧**两态都报错**（此前只测过 ML 侧，TL 侧标注为「未测」，此处补齐）。**改后双参必须仍 exit=1**，这是本单硬守门之一。探针与原始输出：`.tmp\stage\charp2\mx2.m` / `mn2.m` 与 `D_mx2_closed|open.*.txt`、`D_mn2_closed|open.*.txt`。

## 13 补丁与窗口料（已在 `.tmp` 就位，**未落源码、未构建**）

| 件 | 路径 | 状态 |
|---|---|---|
| 补丁应用器（默认干跑，`-Apply` 才写） | `.tmp\stage\charp2\patch\APPLY-PATCH.ps1` | 已干跑通过，**未 Apply** |
| 补丁说明书 | `.tmp\stage\charp2\patch\PATCH-SPEC.md` | 已写入 |
| 窗口构建 bat（ASCII/GBK 安全、`>>` 累积、无管道） | `.tmp\stage\charp2\patch\build-r10.bat` | 已写入，**未运行** |

改法要点：门开在 `max_builtin`(`max.rs:606`) / `min_builtin`(`min.rs:491`) 的**入口**，用 `rest.is_empty()` 守「单参」，复用共享入口 `tensor::value_into_tensor_for`；`materialize_for_max:1292-1300` / `materialize_for_min:1051-1059` 的 char 拒绝臂**一字不动** ⇒ 门关与多参形态由结构保证不变。

改前源文件三元组（干跑现采）：`max.rs` 133,705 B / LF / `E58F31A378EB499E00C4D594ED498BBEF3DA108BEB87CBA9FDFDD5149482A4FD`；`min.rs` 112,919 B / LF / `CC3E0990C361C467E6A0737EB916FBB05089DDBAF68D37021D53624DD9F68412`。改后（干跑推算，**未写盘**）：`45D8DFCF3874CC9D54BC48D622C64A6187CAC0450CD9FE45A2B859CBCEBD9432` / `2CBD3158BB64E84E0E114CE024996B195AE876B4283D4DC4404CB05ACB5F4A71`——**推算值不当作测量值，Apply 后重采**。

单测：可加但不计验收证据（本环境 `cargo test` 324 errors 编不过）；验收只认「真二进制探针 + 改前/改后逐格」。


## 14 本文档自身的三元组更替记录（追加式，只增不改）

| 版本 | bytes | LF | CR | sha256 | mtime |
|---|---|---|---|---|---|
| R1（00:25 报给 Leader，覆盖 §1–§9） | 17,088 | 198 | 0 | `9C8090B8CB1972305401C2CD16452C54916D164F9CE4C7D5894327A575670370` | 2026-12-11 00:25:09.784 |
| R1b（追加 §10–§13 后） | 21,845 | 246 | 0 | `70E774C9540EFFAED75B96413E51426B16B8CD4E3939171A1D2DEBD8846EC7D9` | 2026-12-11 00:34:57.262 |

- 追加源：`.tmp\stage\charp2\patch\APPEND-R1b.md`（4,757 B）。
- 算术自证未覆盖原文：17,088 + 4,757 = 21,845（bytes）；198 + 48 = 246（LF）。**§1–§9 一个字节没动**，这不是"承诺"，是加法。
- 旧值 `9C8090B8…5670370` **不撤**，按团队约定视为 `SUPERSEDED-BY: 70E774C9540EFFAED75B96413E51426B16B8CD4E3939171A1D2DEBD8846EC7D9 @ 2026-12-11 00:34:57（追加 §10–§13，只增不改）`。
- **已知限制**：本文档无法自包含"最终 sha256"——写上它就会改它。权威现采值以本轮报给 Leader 的消息载荷为准，或直接 `Get-FileHash` 现采，不引本文自述。
---

## 15 订正与装树记录（00:37–00:39，Leader 核对后）

### 15.1 订正：§13 里「cargo 调用逐字抄 `build-r8.bat`」这句是错的

- **事实**（读两份 bat 原文）：`build-r8.bat` 是 `C:\Users\admin\.cargo\bin\cargo.exe build -p tl-cli`，**没有 `-j`**；`build-r10.bat` 是 `... build -p tl-cli -j 4`。
- **定性**：这是**刻意偏离**，不是逐字抄。理由 = r8 链接阶段 FreePhysical 谷底只剩 **79 MB**，加 `-j 4` 封住并发 rustc 峰值。两脚本**唯一相同处**是包名 `-p tl-cli`。
- 已改写三处：`build-r10.bat` 注释、`PATCH-SPEC.md` §6、本条 §15。**§13 原句按「只增不改」保留**，以本条为订正——保留是为了让"下次照抄就出错"这个坑留下痕迹，不是承认原句可用。
- 记名：此错由我（runtime-lead）引入，Leader 核出。

### 15.2 自检加强：打「算出来的值」+ 降序证据（负控）

| 项 | 实测输出 |
|---|---|
| `max.rs` anchorCount | **1**（expect 1） |
| `max.rs` msgMarkerCount | **before=1 after=1 equal=True** |
| `max.rs` helperDef / helperRef | **1 / 2** |
| `max.rs` bytes | 133,705 → 134,587（**delta +882**），newline=LF |
| `min.rs` anchorCount | **1** |
| `min.rs` msgMarkerCount | **before=1 after=1 equal=True** |
| `min.rs` helperDef / helperRef | **1 / 2** |
| `min.rs` bytes | 112,919 → 113,801（**delta +882**），LF |

负控（**降序证据**，不是只有升序）：

| 负控 | 实测 | 期望 |
|---|---|---|
| NEG-A `anchorCount(real anchor)` | **1 → guard True** | 1 / True |
| NEG-B `anchorCount(文件侧截掉 1 字符)` | **0 → guard False** | 0 / False |
| NEG-B2 `anchorCount(anchor 中间删 1 字符)` | **0 → guard False** | 0 / False |
| NEG-C `msgCount(未动)` | **1 → equal True** | 1 / True |
| NEG-D `msgCount(文案被改写)` | **0 → equal False** | 0 / False |
| NEG-E `already-patched 检测（干净树）` | **False** | False |
| NEG-F `检测器遇到已打补丁文本` | **True → 会拒绝二次应用** | True |

**自检的已知限制（记下来，别当成万能）**：锚点用子串匹配，只能证「**存在且恰好 1 次**」，**证不了"未被编辑"**——例如只在锚点尾部截 1 字符，截断后的串仍是原文子串（首次尝试 `anchor` 尾部截断得 count=1，**是坏负控，已改**为文件侧截断 + 中间删字符才拿到 0）。这条限制写在 `APPLY-PATCH.ps1` 的 `-SelfTest` 输出里。

### 15.3 装树结果（我这 2 件，第 15 行口径：bytes / sha256 / mtime）

| 文件 | 改前 bytes / sha256 | 改后 bytes / sha256 | 改后 mtime（ms） | 结构 |
|---|---|---|---|---|
| `max.rs` | 133,705 / `E58F31A378EB499E00C4D594ED498BBEF3DA108BEB87CBA9FDFDD5149482A4FD` | 134,587 / `45D8DFCF3874CC9D54BC48D622C64A6187CAC0450CD9FE45A2B859CBCEBD9432` | 2026-12-11 00:38:46.773 | LF 3,699 / CR 0 / 无 BOM / helper 出现 2 次 |
| `min.rs` | 112,919 / `CC3E0990C361C467E6A0737EB916FBB05089DDBAF68D37021D53624DD9F68412` | 113,801 / `2CBD3158BB64E84E0E114CE024996B195AE876B4283D4DC4404CB05ACB5F4A71` | 2026-12-11 00:38:46.845 | LF 3,149 / CR 0 / 无 BOM / helper 出现 2 次 |

- 写入方式：`WriteAllText` 直写原路径（**非** `Move-Item`/`Rename-Item`，不带旧 mtime），写后**显式再 touch 一次** mtime 防坑 87。
- **改后 sha 与 §13 干跑推算值逐字相同**（`45D8DFCF…` / `2CBD3158…`）⇒ 写盘字节级一致，推算=实测在此格成立（但推算值仍不当测量值使用）。
- 窗口期承诺：从 00:38 起至 numeric 报出 `EXIT=` 前，我不再动 `third_party\runmat\` 与 `toolbox\` 下任何文件，不起任何构建，写入范围限 `docs\review\` 与 `.tmp\stage\charp2\`。

### 15.4 三套对拍（分开报，**尚未开跑**）

| 套 | 内容 | 状态 |
|---|---|---|
| ① | 门关态 14 格逐字节不变 | 待 r10 出二进制后开跑（改前基线 = r8） |
| ② | 门开单参 `max('abc')`→99 / `min('abc')`→97 | 同上 |
| ③ | 双参 `max('abc','def')` / `min('abc','def')` 改后仍 **exit=1 且文案逐字相同** | 同上；改前基线已实测（§12） |

**不合「全过」**：三套各自给分子/分母，任一格 FAIL 单列。

---

## 16 口径分权与备料声明（00:40，Leader 复核后追加；§15.2 原文按「只增不改」保留，以本条为准）

### 16.1 三个断言各管一件事，谁都不许替谁

| 断言 | 管什么 | 证据形式 | 明确**不能**证明什么 |
|---|---|---|---|
| **锚点命中**（`anchorCount == 1`） | **位置正确**：改动落在该落的那一行、且只落一次 | 脚本内 `[regex]::Matches` 计数 = 1 | **证不了内容正确**——子串匹配对「尾部截 1 字符」仍然命中（`count` 仍为 1），只能证"存在且恰好 1 次" |
| **sha 对账**（改后件 == 干跑推算件） | **内容正确**：写进磁盘的字节就是我算出来的那串 | 改后 `sha256` 与 dry-run 推算值逐字相同 | 证不了"改动落在正确位置"（位置错了但保持幂等一样能对账） |
| **整树判等**（`CHANGED=6 / ADDED=0 / REMOVED=0`） | **范围正确**：只有该动的 6 件动了，别的一格没碰 | numeric 的整树判等表 | 证不了这 6 件内部改得对 |

**所以 §15.2 的叙述方式改成**：锚点是位置证据，sha 对账才是内容证据，整树判等是范围证据；**三者互不替代，也不许拿其一当"全对"**。§15.2 里写的数字与负控全部有效，只是**不许被读成"锚点通过 ⇒ 内容对"**。

### 16.2 `build-r10.bat` 是备料，**未使用，勿误用**

- 状态：**备料、未使用**。本次窗口构建由 numeric-core-lead 用 **r8 那一行原命令（`cargo.exe build -p tl-cli`，无 `-j`）** 起。
- 原因：我这份带 `-j 4`，**一用就把"与 r8 同条件对比"这个基线废掉**——那正是本窗口唯一要保住的东西。
- 警示：下次有人翻到 `build-r10.bat` 就当窗口脚本跑，会同时踩两个坑（并行度不同 ⇒ 与 r8 不可比；构建者不是唯一 ⇒ 归因失效）。**用之前先看这一条。**

### 16.3 我这边动作到此为止

装树已按批准执行完。自本条起至 numeric 报出 `EXIT=` 前：**不碰 `third_party\runmat\`、不碰 `toolbox\`、不起构建、不跑对拍、不写 `target\`**。三套对拍（① 门关 14 格逐字节 ② 门开单参 99/97 ③ 双参 exit=1 且文案逐字相同）等二进制交回后再开，**分开报、各给分子/分母**。

---

## 17 r10 构建失败（EXIT=101）归因、修复与复测（00:52）

### 17.1 事实

| 归属 | 条数 | 位置 | 错误码 |
|---|---|---|---|
| **我** | **6** | `max.rs:595` ×3、`min.rs` ×3，全部 `originates in the attribute macro runtime_builtin` | E0277 |
| numeric | 1 | `atan.rs:335` | E0593 |

### 17.2 根因（不是类型问题，是插入位置）

我的 helper 被插在 **`#[runtime_builtin(...)]` 与 `async fn max_builtin` 之间**：

```
#[runtime_builtin( ... )]        ← 属性
/// RunMat-only extension ...     ← 我的注释
fn absorb_single_char_argument(name: &'static str, value: Value, rest: &[Value])
async fn max_builtin(...)        ← 真正的宿主
```

**属性按"紧邻下一个 item"绑定，于是绑到了 helper**，宏拿 `&'static str` / `&[Value]` 去套 `TryFrom<&Value>` ⇒ 必然 E0277。`min.rs` 同形。**签名与逻辑没错，挂错了宿主。**

### 17.3 修法（机械移动，不设计）

helper 连同其 `///` 注释**整体移到 `#[runtime_builtin(...)]` 之前**；`async fn max_builtin` / `min_builtin` 紧贴属性闭合行。签名、门控条件、错误映射**一字不动**。

### 17.4 复测（结构断言，全部打出实际值）

| 断言 | `max.rs` | `min.rs` |
|---|---|---|
| `helperDef` / `helperRefs` | **1 / 2** | **1 / 2** |
| `msgMarkerCount` | **1** | **1** |
| helper 在属性之前 | **True** | **True** |
| `async fn <name>` 的**上一行** | `)]`（626 行） | `)]`（511 行） |
| 坏模式 `)]` + 换行 + `///` 计数 | **0** | **0** |

### 17.5 字节守恒：**这是比 sha 更强的"只搬不写"证据**

| 文件 | 修前 bytes | 修后 bytes | 修后 sha256 | 修后 mtime（ms） |
|---|---|---|---|---|
| `max.rs` | 134,587 | **134,587**（Δ0） | `BF7F308F33538E1CEE702A12727C74DD0380B147337C1904697F20B47A21AB83` | 2026-12-11 00:52:59.821 |
| `min.rs` | 113,801 | **113,801**（Δ0） | `EF8456BBA20A0C38670FB6E9B93D514104FDB47B3B0553556E0C847FDE04C6DA` | 2026-12-11 00:52:59.852 |

**Δ0 字节 = 只搬位置、一个字符没增删**。sha 变了（位置变了），字节数不变——两者一起才说明"纯移动"。

### 17.6 我自己的一处测量错（记我名下）

修完第一次报数我写的是 **134,585 / 113,799**，差 2 字节。原因是**拿字符串 `.Length`（字符数）当字节数**：`max.rs:1324` 有一个 **pre-existing** 的 `–`（U+2013，UTF-8 3 字节 / 1 字符），所以 `chars = bytes − 2`。改成 `[IO.File]::ReadAllBytes().Length` 后与修前完全一致（Δ0）。**跨版本只比 bytes+sha256，不比 chars**——这条团队口径今天在我手里又踩了一次。

### 17.7 口径补丁：锚点管不了"属性绑定"，要加结构断言

本次失败正好落在 §16.1 那张表划出的盲区：**锚点断言只证"文本存在且恰好 1 次"**，它管不了"这段文本与 `#[runtime_builtin]` 的**邻接关系**"——而编译器管的正是邻接。因此新增一条结构断言（已跑）：

> **`async fn <builtin_name>` 的前一行必须是属性闭合行 `)]`；且坏模式 `)]` + 换行 + `///` 计数必须为 0。**

这条与"锚点/位置""sha/内容""整树/范围"并列，各管一件事，互不替代。

### 17.8 责任归属（不推）

- 错由我引入（把 helper 插在属性与函数之间）；**Leader 主动认领"批补丁时只看了新增行、没看新增块的落点"**，我记录但不同意让他单独背——具体落点是我写的，我看过 diff 却没看邻接。
- `GO-WITH-RISK` 这个标注在此兑现：**零验证装树的代价就是这 6 条 E0277**，唯一能抓到它的是编译器，不是我的自检。

### 17.9 下一步

交 numeric 起第二次构建（他仍是唯一构建者，用 r8 原命令无 `-j`）。我这边：不碰树、不起构建、不跑对拍，等 `EXIT=`。

---

## 18 r10 对拍结果（三套分开报；被测物 `E223E4F4`）

**被测物（唯一合法载体，未回落 `target\debug`）**：`docs\review\2026-12-09-l2-elfun-inv-inf\exe-frozen\tensorlab-E223E4F4.exe` — **180,822,528 B / mtime 01:45:10.828 / `E223E4F4154B69D2ABDE47D37308CA701D70166A78ACFAD5222F0C20B67E2396`**（我 01:48 现采，与 numeric 广播逐字相同）。
**对照锚**：r8 `docs\review\2026-12-10-l2-sind-cosd-degree\exe-frozen\tensorlab-88602334.exe` — 180,770,304 B / `886023346D623C74CC22CBB558413674E9DE865F16FD409ECDCF5014DB311BDF`。
**探针与原始字节**：`.tmp\stage\charp2\probes-r10\`（17 个 `.m` + 每格 `.out.bin`/`.err.bin`，按 `<tag>_<exe>_<mode>` 命名）。
**口径**：stdout 比**字节 sha256**；stderr 先剔除 `[VM …]` 计时行再逐字比；两态均**显式**传 `--compat-mode matlab|runmat`，不靠"默认应该是关的"。

### 18.0 开跑前的两态可区分性（坑 91 的正控/负控，同一被测物上）

| 格 | 门开 `--compat-mode runmat` | 门关 `--compat-mode matlab` |
|---|---|---|
| **正控** `sum('abc')` | **exit=0，OUT `294`** | exit=1，ERR `sum: invalid input: sum: unsupported input type char; expected numeric or logical values` |

⇒ **同一个 `E223E4F4` 上，门开/门关给出不同结果** ⇒ 该 exe 真吃到开关，后续"门开 99/97"不是"门开着但没生效"的假绿。正控 `sum` 与结论格同走 `tensor.rs:267 value_into_tensor_impl` 的 char 臂。

### 18.1 套一：门关态 14 格逐字节不变 — **14 / 14 SAME（DIFF=0）**

r8 门关 vs `E223E4F4` 门关，逐格：exit 全 `1/1`；stdout 字节 sha256 **相等**；stderr（剔 `[VM]`）**逐字相等**。

| 格 | exit | OUT 相等 | ERR 相等 | 判定 |
|---|---|---|---|---|
| A1 `corr('abc')` | 1/1 | True | True | SAME |
| A2 `histcounts('abc')` | 1/1 | True | True | SAME |
| A3 `tsne('abc')` | 1/1 | True | True | SAME |
| A4 `boxplot('abc')` | 1/1 | True | True | SAME |
| A5 `filter2(1,'abc')` | 1/1 | True | True | SAME |
| A6 `filter2('abc',1)` | 1/1 | True | True | SAME |
| A7 `histogram2('abc','def')` | 1/1 | True | True | SAME |
| A8 `histogram2(1,'def')` | 1/1 | True | True | SAME |
| A9 `sub2ind([2 2],1,'a')` | 1/1 | True | True | SAME |
| B1 `qqplot('abc')` | 1/1 | True | True | SAME |
| B2 `mvnrnd('abc','abc')` | 1/1 | True | True | SAME |
| S1 `sum('abc')` | 1/1 | True | True | SAME |
| S4 `mean('abc')` | 1/1 | True | True | SAME |
| S5 `max('abc')` | 1/1 | True | True | SAME |

- **补一格（不在 14 格表内，本单新增函数）**：`min('abc')` 门关 — r8 与 `E223E4F4` 均 exit=1，ERR **逐字相同**（`min: invalid input: min: expected numeric or logical input, received non-numeric value`）⇒ 门关态 min 亦不变。
- **方法披露**：A1 的表达式我按注入点清单取 `corr('abc')`，若历史 A1 用的是别的表达式，**不影响本套结论**——本套比对的是"同一探针在两个 exe 上是否相同"，不是"探针是否与历史 A1 同名同形"。

### 18.2 套二：门开单参 — **2 / 2 达成**（给实际输出原文）

| 格 | r8（改前基线） | `E223E4F4`（改后） | R2026a 真值 |
|---|---|---|---|
| `max('abc')` | exit=1，ERR `Error (line 1): max: invalid input: max: expected numeric or logical input, received non-numeric value` | **exit=0**，OUT 逐字：`double` / `     1     1` / `99` | `double 99` |
| `min('abc')` | exit=1，ERR `Error (line 1): min: invalid input: min: expected numeric or logical input, received non-numeric value` | **exit=0**，OUT 逐字：`double` / `     1     1` / `97` | `double 97` |

⇒ 与 R2026a 真值**逐值相同**（99 / 97，class=double，1×1）。

### 18.3 套三：双参 — **4 / 4 单元全等，exit 均 1/1**

| 格 | 态 | r8 | `E223E4F4` | ERR 相等 | OUT 相等 | exit 相等 |
|---|---|---|---|---|---|---|
| `max('abc','def')` | 门关 matlab | exit=1，`max: …received non-numeric value` | 同左 | True | True | True (1/1) |
| `max('abc','def')` | 门开 runmat | exit=1，同左 | 同左 | True | True | True (1/1) |
| `min('abc','def')` | 门关 matlab | exit=1，`min: …received non-numeric value` | 同左 | True | True | True (1/1) |
| `min('abc','def')` | 门开 runmat | exit=1，同左 | 同左 | True | True | True (1/1) |

⇒ **只开单参**这一条守住了：双参在门开态仍报错、文案逐字不变，没有因为 char 臂放开而变成"两个 char 求 max"的成功路径。

### 18.4 ⚠️ 必须上呈用户的行为变更（不藏）

**本单引入「门开态接受面扩宽」**：`max`/`min` 单参 char 由「报错」变为「成功」，范围 = 这两个函数 × 门开态（`--compat-mode runmat` / `TENSORLAB_COMPAT_MODE=runmat`）× **单参**。它落在用户 18:52 (a) 裁决覆盖面内、Leader 已批，**但它仍是一条可被用户否决的行为变更**——若用户选择"char 一律拒绝"，这 2 格应回退为报错，本单的改动即是错的。**此处显式标注，不做默默对齐。**

### 18.5 边界（本套不覆盖）

- 只测 `max`/`min` 的 char 单参 + 双参；`nanmax`/`nanmin` 未测（未改动）。
- 未测 `max('abc', [], 2)` 之类"带选项"的形态（按设计 `rest` 非空即原样走旧路径，但**未实测**）。
- 未测桌面/MCP 三端（本单只验 CLI 二进制）。
- 门开态另有 11 格仍为共享门后果（§10），不在本单改动范围。

---

## 19 §18 汇报质量补正（Leader 01:52 核后要求；只追加，§18 原文一字不动）

### 19.1 补正一：套一的 stdout 那半是"空对空"，不构成证据

Leader 逐字节比了 34 个文件后发现：**17 对 `out.bin` 全部是 0 B**。因此「stdout sha256 全相等」在数学上**恒真**（空文件对空文件），对"行为不变"**零信息量**。

**套一的正式证据改为一句话**：

> **套一证据 = `err.bin` 剔除计时行后逐字相等，17 / 17；`stdout` 因全部为空文件，不构成证据。**

物理上本来如此：14 格在门关态**全部报错**（exit=1），报错路径不产出 stdout，所以 `out.bin` 恒 0 B。此前把它列进证据列，属于**用恒真式充数**——记我名下。

### 19.2 补正二：17 个探针 ≠ 14 个历史格，逐名对照如下

| 类别 | 数量 | 探针名 | 本单处置 |
|---|---|---|---|
| **历史 14 格**（§2 门关基线沿用） | 14 | `A1`–`A9`（9）、`B1`、`B2`（2）、`S1`、`S4`、`S5`（3） | 一字不动，只比两代 exe |
| **本轮新增** | 3 | `MN1` `min('abc')`、`MX2` `max('abc','def')`、`MN2` `min('abc','def')` | 本单新函数/新守门格 |
| **合计** | **17** | | |

**三个新增格各自证明什么**：

| 探针 | 证明的目标 | 结果 |
|---|---|---|
| `MN1` `min('abc')` | `min` 单参：门关态**必须仍报错**（与 14 格同口径），门开态**必须出 97** | 门关 r8/r10 均 exit=1 且 ERR 逐字相同；门开 r10 exit=0 → `double` / `1 1` / `97` |
| `MX2` `max('abc','def')` | 「**只开单参**」守门：双参在**两态**都必须仍报错、文案逐字不变 | 门关/门开 × 两代：exit 全 `1/1`，ERR 逐字相等 |
| `MN2` `min('abc','def')` | 同上，`min` 侧 | 同 MX2 |

⇒ **"17 对全比过"与"14/14 SAME"不是同一个数**：14/14 讲的是历史 14 格，17/17 讲的是**门关态 stderr 去计时行后逐字相等**（含 3 个新增格）。两个数并排但**分母不同**，此前写法容易被读成 17=14。

### 19.3 补正三：剔除规则写成可复现的机械判据（并附复算结果）

**判据（机械、可复现）**：

1. 正则 **`^\[VM [\d.]+ ms\]$`**（整行匹配）；
2. **每条 `err.bin` 恰好剔除 1 行**（实测 17/17 两侧都恰好 1 行）；
3. 剔除后**行数与内容逐字相等**（实测剔除后两侧各剩 **1 行**，内容相等）。

**为什么要剔除，写明理由**：这一行是 **VM 毫秒计时**，每次运行都不同（Leader 抽 A1/A5/MX2 看到的差异就只有 `[VM 29.0 ms]` vs `[VM 22.0 ms]`），**与行为无关**。不写这个理由，"剔除"看起来就像"选择性比对"。

**复算（2026-12-11 01:53 按上述判据重跑，非沿用此前结论）**：

| 探针 | out A/B (B) | VM 行数 A/B | 剔除后行数 A/B | 剔除后相等 |
|---|---|---|---|---|
| A1–A9、B1、B2、S1、S4、S5、MN1、MX2、MN2（17 格逐格） | 全部 `0/0` | 全部 `1/1` | 全部 `1/1` | **全部 True** |

**汇总：pairs=17，errEqAfterStrip=17，每条恰好 1 行 VM=17。**

### 19.4 负控未执行的如实交代（保持）

- **原设计负控未执行**：`NEG1.m`（`SIN(1)` 应报 `Undefined function: SIN`）**我忘了建文件**，跑出 `Error: 系统找不到指定的文件。 (os error 2)`——那是"探针不存在"，**不是**负控结果。
- **替代证据**：负控由**同格门关**承担——`E223E4F4` 上 `sum('abc')` 门开 `294` / 门关 `sum: invalid input: sum: unsupported input type char; expected numeric or logical values`（同一被测物、同一函数、两态可区分）。
- **性质差别要说清**：同格门关证的是"**该 exe 会随开关改变行为**"，与"某个不存在函数应报 Undefined"是两件事；前者足以支撑"门开 99/97 不是假绿"，**但不能冒充 `SIN` 那条负控**。此项按"未执行 + 有替代"记，不按"已完成"记。

### 19.5 上呈项不变

§18.4 的「门开态接受面扩宽」**原话不动**，由 Leader 原样上呈用户裁决（含"若用户选 char 一律拒绝，这 2 格应回退、本单改动即为错"）。本补正**不改其性质**，也不新增第二条行为变更。

---

## 20 状态口径（按 Leader 01:53 令定稿；只此一条，不新增证据）

**本单 `max`/`min` 两格的状态，一律写作：**

> **「改动已实现、门开态接受面扩宽，待用户确认方向」** —— **不得写成「已对齐」。**

配套读法（纠正本文前面几处措辞的暗示）：

| 本文原措辞 | 应读作 | 不应读作 |
|---|---|---|
| §18.2 标题「2 / 2 达成」 | 探针**达到了设计预期值**（99 / 97，与 R2026a 真值逐值相同） | 这两格**已对齐** |
| §18.1「14 / 14 SAME」 | 门关态 stderr 去计时行后**与改前逐字相同** | 14 格**都对 MATLAB 了** |
| §19.3「17 / 17」 | 门关态**不变性**成立（含 3 个新增格） | 17 格**都对齐** |

**为什么必须这样写**：这两格的"对"是**与 R2026a 一致的结果**，但达成方式是**放宽输入接受面**——一条必须由用户裁决的行为变更（§18.4）。在用户裁决前，它既不是"未做"，也不是"已对齐"，而是**"已实现、方向待批"**。写成"已对齐"等于把一个待裁决的行为变更当成既成事实。

**裁决权归属**：Leader 原话——"在你收到我的终裁之前，不要把这 2 格写成已对齐"。**本单在此停住，等用户/Leader 终裁**；若终裁为"char 一律拒绝"，`max.rs`/`min.rs` 两处 helper 应整体回退，本文 §18 的套二/套三转作"错误改动的证据"保留（不改写、不删除）。

---

## 21 订正：本文「『已对齐』全书零出现」这句是错的（Leader 02:30 核后追加；只追加，正文一字不动）

**原声称**（见本单结单报文第 2 条）：本文「已对齐」**全书零出现**，可 grep 复核。

**实测（02:31 现采，`grep -n '已对齐|回退'` 全文件）**：`已对齐` 命中 **8 处 / 7 行**——

| 命中行 | 性质 | 处置 |
|---|---|---|
| L85、L86、L100 | `filter2` A5/A6 的「门开已对齐」——**这是另一批格，本身是正确表述** | **保留不动**，不得为整齐而改真话 |
| L549 | 禁令原句「不得写成「已对齐」」 | 保留 |
| L555、L559（该行 2 处）、L561 | 讨论/订正表正文，正是**禁止**把 2 格写成结论式 | 保留 |

⇒ **断言与复核结果相反。正确说法是**：§18 里 `max`/`min` 那 2 格**没有被写成结论式「已对齐」**（`L549` 明文禁止、`L561` 写明停住等终裁）；**不是**「全书零出现」。把"某个局部没写"说成"全书没有"，是给了一个会翻车的验证方式。

**同类订正（指路名不存在）**：「回退**预案**」四字在本文 **0 命中**；§20 标题是「状态口径」，也**不含**「回退预案」。此前报文里「§20 回退预案」是一个查不到的指路。正确称法：**回退条款**，`L474`（§18.4，显式标注可被否决）、`L541`（§19 补正）、`L561`（§20 裁决权归属）。

> 口径分歧原样保留（不自行和解）：Leader 报「`回退` 4 处 = L474/L541/L549/L561」；我 02:31 现采为 **3 处 / 3 行 = L474/L541/L561**，`L549` 该行不含「回退」二字（其正文见上表）。两数并列，以各自命令原文为准，待任一方复核后收敛。

**纪律（自记，非他加）**：今后凡写「可 grep 复核」「零出现」「无一处」，**必须先真跑一次并报命中数**；给别人的验证方式本身也要验过——**光跑对拍不收这句的自查，等于把风险转给复核者**。

> 分歧收敛（02:32，Leader 复核）：Leader 原报「回退 4 处含 L549」有误，
> 实际 `回退` 仅 3 处 / 3 行（L474 / L541 / L561）；L549 命中词为 `已对齐`，
> 系 Leader 用 OR 正则 `已对齐|回退` 时未区分命中词所致。本节以 3 处为准。
---

## 22 订正：`§18.0` 对「坑 91」的引用已失效（platform 02:58 定号后追加；只追加，§18.0 原文一字不动）

- **原引用**：`L420` 标题「18.0 开跑前的两态可区分性（坑 91 的正控/负控，同一被测物上）」。
- **现状（platform 现采，kernel-notes.md `1ADEF1E9…0EF047`）**：`kernel-notes.md` 中「坑 91」**无正文**（命中 0），只有 platform 新增的 `### 编号说明：坑 91`（`L1312`）；其内容**已并入坑 87**（`kernel-notes.md:1295-1302`）。按坑 86 先例，platform **不复用 91 号**（复用会让既有引用指到别的坑上），也不替他人补写正文。
- **故本节读法订正为**：`§18.0` 的正控/负控 = **坑 87 的条目内容**（`kernel-notes.md:1295-1302`），不是「坑 91」。**「坑 91」这个号在本仓目前是一个空号 + 编号说明**，引用它等于引用一个查不到正文的名字——与坑 86 同一类问题。
- **处置**：本单**不要求** platform 为 91 补正文（那会为一条错误引用反向造条目）；错误在我这边的指路，由我加这一行订正。以后引用坑 87 请直接写 `kernel-notes.md:1295-1302` 或「坑 87」，不写「坑 91」。

---

## 23 精度订正：`§22` 的 `:1295-1302` 应称「补记 A（并入坑 87）」（platform 03:01 指出；只追加，§22 原文一字不动）

- **我 §22 的写法**：把 `kernel-notes.md:1295-1302` 称作「坑 87 的条目内容」。
- **订正**：`:1295-1302` 是 **补记 A（并入坑 87、不新增编号）**，**不是坑 87 正文**；坑 87 正文在 `:1227`，讲的是 `Move-Item`/`Rename-Item` 继承 mtime 那件事。
- **后果（为何要订正）**：按「坑 87」去 grep 会先落到 `:1227` 的 mtime 条目上，**找不到正控/负控**。指路名对、落点错，等于下一次检索仍要重走一遍。
- **以后写法定为**：`补记 A（并入坑 87，kernel-notes.md:1295-1302）`。指向「坑 87 家族」这个说法本身没错，缺的只是二级落点。
- **来源**：platform 03:01 单播；我未复核 `kernel-notes.md`（该文件单一写者是他，我不重复采），本条按他给的落点记，**事实责任归他、引用订正责任归我**。

> 连带结论（platform 定案，我不改口）：坑 91 号 = **空号 + `### 编号说明：坑 91`（`L1312`）+ 指向补记 A，永不补正文**；「引用方已于 03:00 自行订正」不单独为它写一次 `kernel-notes.md`。
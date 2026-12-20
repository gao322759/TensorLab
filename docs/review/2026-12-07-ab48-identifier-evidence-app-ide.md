# 48 条双报错：identifier + message 逐字对照（原始采集证据包）

- 任务：`TL-ABNORMAL-AUDIT` 的短板补齐（Leader 10:25 派单）
- 目的：把主报告 §3 的「语义三分类（16/14/18）」升级为「**逐字对照**」。**判因一个不改**，原三分类保留
- 采集：2026-12-07 10:35，两侧各自 raw Buffer 采集，代码**一字未改**，只改 catch 打印内容
- 交付形态：本文件 + `.tmp\k2probe\both\` 下全套脚本与原始字节

---

## 0. 采集链自证（两侧都过三件套）

| 项 | MATLAB 侧 | TL 侧 |
|---|---|---|
| 入口 | `D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -batch both_ml` | `.tmp\k2probe\tl.exe run both_tl.m` |
| 退出码 | 0 | 0 |
| stdout 字节数 | **12316** | **6261** |
| sha256 | `A6682434 CBCF3473 C0C61CBA 8D3E043B 8796F241 EB9F59FB 49B38324 643230E8` | `F4B546A3 24FCD621 0EF965D9 BF4BEB47 139681CE 4D36A512 F7828F94 3D5F4C4E` |
| `TextDecoder('utf-8',{fatal:true})` | OK | OK |
| 往返 `Buffer.compare` | true | true |
| `U+FFFD` 计数 | **0** | **0** |
| `?` 计数 | **0** | **0** |
| 取证行数 | 48 个 `MID`（identifier+message 各 hex） | 47 个 `TLM` + 47 个 `TLID` |

**代码来源（同一份，未改）**：
- MATLAB 侧块来自 `C:\Users\Public\k2ml\ml_all.m`（即产出 `ml_out.log` 的那份脚本，438 个 CASE 块）；
- TL 侧块来自 `.tmp\k2probe\tl_snapshot\<fn>.m`（`toolbox_compare.mjs` 生成、TL 实际跑过的那份）；
- 48 条 id 由 `cmp_after.json` 筛 `status=TL_ERR && mlErr 非空 && /-abnormal-/` 得出；**两侧都 48/48 命中块**（`build_both.mjs` 输出 `{"ids":48,"mlBlocks":48,"tlBlocks":48}`）。
- 只改了两件事：`fprintf('CASE id')` → `IDCASE`；`catch` 里 `fprintf('ERR …, err.message)` → 打印 `identifier` + `message`（ML 侧再转 UTF-8 hex，绕开控制台代码页）。

复跑：

```powershell
cd F:\软件开发\TensorLab
node .tmp\k2probe\both\build_both.mjs
node .tmp\k2probe\both\run_both.mjs
node .tmp\k2probe\both\compare_both.mjs
```

---

## 1. 三个数先说（逐字层面）

| 指标 | 条数 | 说明 |
|---|---:|---|
| 两侧都拿到 identifier | **47 / 48** | 唯一缺的是 `simulannealbnd-abnormal-7`——**TL 侧本次没有报错**（见 §3.3） |
| **identifier 逐字相同** | **2 / 48** | 都是 `signal:kaiserord:InvalidRange`（`kaiserord-abnormal-6/7`），而它们恰好属于原 **③ 语义不同**组 |
| **message 逐字相同** | **0 / 48** | 一条都没有（中文/英文/措辞全不同） |
| ML 侧 identifier 去重数 | **37** | MATLAB 的 `<产品线>:<函数>:<码>` 体系 |
| TL 侧 identifier 去重数 | **31** | `RunMat:*` + `<fn>:<field>` 混合体系 |

**这一节直接回答"能不能按 identifier 判"**：
- **不能按「identifier 相等」判一致**——① 组 16 条语义一致但 identifier **全部不同**；
- 也**不能按「message 相等」判**——0 条相同；
- 但**可以做「体系映射」**：TL 已在 47 条里给出了 identifier，足以支撑「同点不同名」的机器判定（见 §3.4）。

---

## 2. 分组对照（原三分类保留，逐字层面统计）

| 原分组 | 条数 | identifier 相同 | message 相同 | TL 未报错 | 结论 |
|---|---:|---:|---:|---:|---|
| ① 语义一致仅文案差异 | 16 | 0 | 0 | 0 | **语义一致成立**，但 **identifier 全部不同名** ⇒ 应改称「**命名体系差异**」，比"文案差异"准确 |
| ② 语义等价（同一拒绝点） | 14 | 0 | 0 | 0 | 同上；且 TL 侧有 7 条 identifier 退化为 `RunMat:LoadMember` |
| ③ 拒绝理由不同 | 18 | 2 | 0 | 1 | 唯一的 2 条 identifier 相同落在本组（`kaiserord`）——**identifier 相同 ≠ 理由相同** |
| 合计 | 48 | 2 | 0 | 1 | |

**未命中分组的 id**：无（48 条全部对齐原三分类）

---

## 3. 五条关键发现（均为本轮实测）

### 3.1 TL 侧**有** identifier（修正我主报告 §3.1 的说法）

我原先写「48 条无 MATLAB `identifier`，只能语义三分类」。准确表述应是：
- **MATLAB 侧确实没有**（`cmp_after.json` 只存 `message`，`refetch` 那批 74 条只覆盖 `ML_ERR_ONLY`）；
- **TL 侧这次实测 47/48 都给出了 identifier**，且分两类：
  - **规范化型**：`RunMat:LoadMember`(11)、`RunMat:IndexOutOfBounds`(3)、`RunMat:tf:InvalidCoefficients`(2)、`RunMat:InvalidConditionType`、`RunMat:TooManyInputs`、`RunMat:NotEnoughInputs`
  - **函数自带型**：`ttest:BadAlpha`(2)、`d2c:method`(2)、`glmfit:shape`/`glmfit:distr`、`c2d:Ts`/`c2d:method`、`kalman:invalidR`、`mle:distr`、`freqs:numPoints`、`fmincon:EmptyX`、`lsqlin:FirstTwoArgsEmpty`、`particleswarm:expectedPositive`、`patternsearch:initialPoint`、`regionprops:unrecognizedStringChoice`、`strel:shape`、`tf2zp:DenomZeroLeadCoef`、`kruskalwallis:size`、`tf2ss:order`、`minreal:tol`

### 3.2 **有 TL "identifier" 其实是句子 / 截断的 Rust Debug 串**（可登记的实现缺陷）

| 用例 | TL 侧 identifier | 问题 |
|---|---|---|
| `bwconncomp-abnormal-6`、`bwlabel-abnormal-6` | `cannot convert LogicalArray(LogicalArray { data: [1, 0, 0, 0, 1, 0, 0, 1, 1], shape` | **Rust 结构体 Debug 串被当 identifier，且被截断** |
| `regionprops-abnormal-7` | `Matrix must be square for matrix power` | 一句英文句子 |
| `ana`（见下表） | 同上形态 | — |

⇒ 这类"identifier"含 `{ data: [...]`、空格、句子，**不能用于任何程序化判定**，属**错误对象构造缺陷**（与主报告 §2.2 A 类"内部错误直出"同源，但这次是**identifier 字段**层面的泄漏）。

### 3.3 `simulannealbnd-abnormal-7` 在 TL 侧**本次不报错**（不可复现）

- `cmp_after.json`：`status=TL_ERR`，TL 报 `minus: array sizes are not compatible for broadcasting … 0 vs 2`
- 本次重跑（同一份 `tl_snapshot` 块、同一二进制）：**没有 ERR、没有 TLM 行**
- 原因高度可疑：`simulannealbnd` 是**随机算法**，维度不匹配的算术只在某些随机迭代路径上触发
- ⇒ **该用例不可复现，不能作证据**；同时为「`particleswarm-boundary-4` 属随机算法、无判别意义」再添一例：**随机算法的 abnormal 用例必须固定种子或从对拍集剔除**

### 3.4 identifier 命名体系对照（供实现方决定要不要对齐）

| MATLAB 体系 | TL 体系 | 例 |
|---|---|---|
| `MATLAB:TooManyOutputs` | `RunMat:LoadMember` | `allmargin-abnormal-6` |
| `Controllib:general:DenomZeroLeadCoef` | `tf2zp:DenomZeroLeadCoef` | 末段对上了，**少了 `Controllib:general` 前缀** |
| `MATLAB:uniquetol:UnsupportedTypeForTol` | `MATLAB:uniquetol:TolArg` | **TL 主动用了 `MATLAB:` 前缀但末段名不同** ⇒ 易被误认为"已对齐" |
| `optim:intlinprog:IntegerConstraint:…` | `RunMat:IndexOutOfBounds` | 完全不映射 |

**建议（不属我领域，交 Leader 派）**：若要让 identifier 可用于机器判定，需**单独一条「identifier 对齐」缺口**，按"同一非法输入 → 同一末段码"的映射表落地；**不要**为对拍而改 identifier（会波及所有错误路径与既有断言）。

### 3.5 判因未变（重申）

- ① 16 / ② 14 / ③ 18 的**分类不变**，逐字数据只作**佐证/细化**：① 类不是"文案不同"而是"**命名体系不同**"；
- 主报告 §2.2 的 A/B/C 形态、§2.3 的归属（`N''=6 / M''=11`、`N'=11 / M'=21`）**均不变**；
- 本文件**不改用例、不碰实现、不跑 runner 全量**。

---

## 4. 48 条逐字对照表（原文，未改写）

> `identifier` 用反引号原样给出；`message` 为原文（MATLAB 侧由 UTF-8 hex 解码回原文，TL 侧由 stdout 原始字节解码）。
> "ident" 列：`同` = identifier 逐字相同（仅 2 条，均在 ③）。

| 用例 | 原分组 | MATLAB identifier | MATLAB message | TL identifier | TL message | ident |
|---|---|---|---|---:|---|---|---|
| allmargin-abnormal-6 | ③ | `MATLAB:TooManyOutputs` | 输出参数太多。 | `RunMat:LoadMember` | LoadMember on non-object | 异 |
| allmargin-abnormal-7 | ③ | `MATLAB:TooManyOutputs` | 输出参数太多。 | `RunMat:LoadMember` | LoadMember on non-object | 异 |
| anova1-abnormal-7 | ③ | `stats:anova1:InputSizeMismatch` | X 和 GROUP 的长度必须相同。 | `RunMat:IndexOutOfBounds` | Index out of bounds | 异 |
| bwconncomp-abnormal-6 | ② | `images:validate:badScalarConn` | 函数 BWCONNCOMP 要求第 2 个输入 CONN 为有效的连通性设定符。标量连通性设定符必须为 1、4、6、8、18 或 26。 | `cannot convert LogicalArray(LogicalArray { data: [1, 0, 0, 0, 1, 0, 0, 1, 1], shape` | [3, 3] }) to f64 | 异 |
| bwlabel-abnormal-6 | ② | `images:bwlabel1:badConn` | BWLABEL1 函数要求其第二个输入参数 CONN 为 4 或 8。 | `cannot convert LogicalArray(LogicalArray { data: [1, 0, 0, 0, 1, 0, 0, 1, 1], shape` | [3, 3] }) to f64 | 异 |
| c2d-abnormal-6 | ② | `Control:transformation:c2d05` | "c2d" 命令的第二个输入参数必须为有限正标量。 | `c2d:Ts` | sample time must be positive | 异 |
| c2d-abnormal-7 | ② | `Control:transformation:c2d06` | "c2d" 命令的离散化方法必须设置为下列值之一: 'zoh'、'foh'、'impulse'、'tustin'、'matched'、'least-squares' 或 'damped'。 | `c2d:method` | supported methods: zoh, tustin | 异 |
| d2c-abnormal-6 | ③ | `Control:transformation:d2c12` | "d2c" 命令的第二个输入参数必须为字符向量或选项集。有关详细信息，请键入 "help d2cOptions"。 | `RunMat:tf:InvalidCoefficients` | tf: numerator coefficients must be finite | 异 |
| d2c-abnormal-7 | ③ | `Control:transformation:d2c08` | "d2c" 命令的转换方法必须设置为下列值之一: 'zoh'、'foh'、'tustin' 或 'matched'。 | `d2c:method` | supported methods: zoh, tustin | 异 |
| d2d-abnormal-6 | ③ | `Control:transformation:d2d06` | "d2d" 命令的第二个输入参数必须为有限正标量。 | `RunMat:tf:InvalidCoefficients` | tf: numerator coefficients must be finite | 异 |
| d2d-abnormal-7 | ③ | `Control:transformation:d2d10` | The third input argument of the "d2d" command must be a character vector or an option set. Type "help d2dOptions" for more details. | `d2c:method` | supported methods: zoh, tustin | 异 |
| evalfr-abnormal-7 | ② | `MATLAB:UndefinedFunction` | 未定义与 'double' 类型的输入参数相对应的函数 'evalfr'。 | `RunMat:LoadMember` | LoadMember on non-object | 异 |
| fmincon-abnormal-6 | ① | `optimlib:fmincon:EmptyX` | 初始点必须非空。 | `fmincon:EmptyX` | initial point x0 must not be empty | 异 |
| freqs-abnormal-7 | ① | `MATLAB:freqs:expectedPositive` | N 应为 正值。 | `freqs:numPoints` | number of points must be a positive scalar | 异 |
| ga-abnormal-7 | ③ | `globaloptim:ga:notValidNvars` | 变量的数目(NVARS)必须为正整数。 | `Matrix must be square for matrix power` | 0x1 | 异 |
| glmfit-abnormal-6 | ① | `stats:glmfit:InputSizeMismatchX` | X 和 Y 中的观测值数量必须匹配。 | `glmfit:shape` | x and y must have the same number of rows | 异 |
| glmfit-abnormal-7 | ① | `stats:glmfit:BadDistribution` | Response variable distribution name must be the name of a supported distribution. | `glmfit:distr` | unsupported distribution | 异 |
| intlinprog-abnormal-6 | ② | `optim:intlinprog:IntegerConstraint:NonPositiveIntegerInput` | 'Integer' 参数的值无效。 整数约束中的每个索引都必须为正整数。 | `RunMat:IndexOutOfBounds` | Index out of bounds | 异 |
| intlinprog-abnormal-7 | ② | `optim:intlinprog:IntegerConstraint:IntegerIndexOutOfBounds` | 整数约束中的每个索引必须为范围 [1 numVars] ([1 1])内的整数。 | `RunMat:IndexOutOfBounds` | Index out of bounds | 异 |
| isct-abnormal-6 | ② | `MATLAB:UndefinedFunction` | 未定义与 'double' 类型的输入参数相对应的函数 'isct'。 | `RunMat:LoadMember` | LoadMember on non-object | 异 |
| isct-abnormal-7 | ② | `MATLAB:UndefinedFunction` | 未定义与 'double' 类型的输入参数相对应的函数 'isct'。 | `RunMat:LoadMember` | LoadMember on non-object | 异 |
| isdt-abnormal-6 | ② | `MATLAB:UndefinedFunction` | 未定义与 'double' 类型的输入参数相对应的函数 'isdt'。 | `RunMat:LoadMember` | LoadMember on non-object | 异 |
| isdt-abnormal-7 | ② | `MATLAB:UndefinedFunction` | 未定义与 'double' 类型的输入参数相对应的函数 'isdt'。 | `RunMat:LoadMember` | LoadMember on non-object | 异 |
| kaiserord-abnormal-6 | ③ | `signal:kaiserord:InvalidRange` | 频带边缘频率必须介于 0 和采样频率 Fs 的一半之间。 | `signal:kaiserord:InvalidRange` | band edges must lie between 0 and fs/2 | **同** |
| kaiserord-abnormal-7 | ③ | `signal:kaiserord:InvalidRange` | 频带边缘频率必须介于 0 和采样频率 Fs 的一半之间。 | `signal:kaiserord:InvalidRange` | band edges must lie between 0 and fs/2 | **同** |
| kalman-abnormal-6 | ③ | `Control:design:kalman2` | QN 矩阵最多只能有 1 行。 | `kalman:invalidR` | R must be a positive scalar. | 异 |
| kalman-abnormal-7 | ② | `MATLAB:UndefinedFunction` | 未定义与 'double' 类型的输入参数相对应的函数 'kalman'。 | `RunMat:LoadMember` | LoadMember on non-object | 异 |
| kruskalwallis-abnormal-7 | ① | `stats:anova1:InputSizeMismatch` | X 和 GROUP 的长度必须相同。 | `kruskalwallis:size` | X and GROUP must have the same length | 异 |
| lsqlin-abnormal-6 | ① | `optimlib:lsqlin:FirstTwoArgsEmpty` | LSQLIN 的前两个参数不能为空矩阵。 | `lsqlin:FirstTwoArgsEmpty` | the first two arguments must not be empty | 异 |
| margin-abnormal-6 | ③ | `MATLAB:narginchk:notEnoughInputs` | 输入参数的数目不足。 | `RunMat:LoadMember` | LoadMember on non-object | 异 |
| margin-abnormal-7 | ③ | `MATLAB:narginchk:notEnoughInputs` | 输入参数的数目不足。 | `RunMat:LoadMember` | LoadMember on non-object | 异 |
| minreal-abnormal-6 | ② | `Control:transformation:minreal3` | "minreal" 命令的第二个输入参数必须为实数值。 | `minreal:tol` | tol must be a real nonnegative scalar | 异 |
| minreal-abnormal-7 | ② | `MATLAB:UndefinedFunction` | 未定义与 'double' 类型的输入参数相对应的函数 'evalfr'。 | `RunMat:LoadMember` | LoadMember on non-object | 异 |
| mle-abnormal-6 | ③ | `stats:internal:parseArgs:WrongNumberArgs` | 参数的数目不正确。 | `mle:distr` | unsupported distribution | 异 |
| particleswarm-abnormal-7 | ① | `MATLAB:particleswarm:expectedPositive` | nvars 应为 正值。 | `particleswarm:expectedPositive` | nvars must be a positive integer scalar | 异 |
| patternsearch-abnormal-7 | ① | `globaloptim:patternsearch:initialPoint` | You must provide an initial point. | `patternsearch:initialPoint` | you must provide an initial point | 异 |
| regionprops-abnormal-6 | ① | `MATLAB:regionprops:unrecognizedStringChoice` | 第 1 个输入, PROPERTIES, 应与以下值之一匹配: 'LabelName', 'Area', 'Centroid', 'BoundingBox', 'SubarrayIdx', 'MajorAxisLength', 'MinorAxisLength', 'Eccentricity', 'Orientation', 'ConvexHull', 'ConvexImage', 'ConvexArea', 'Circularity', 'Image', 'FilledImage', 'FilledArea', 'EulerNumber', 'Extrema', 'EquivDiameter', 'Solidity', 'Extent', 'PixelIdxList', 'PixelList', 'Perimeter', 'PerimeterOld', 'MaxFeretProperties', 'MinFeretProperties', 'BoundaryCoordinates', 'PixelValues', 'WeightedCentroid', 'MeanIntensity', 'MinIntensity', 'MaxIntensity' 输入 'BadProp' 与任何有效值均不匹配。 | `regionprops:unrecognizedStringChoice` | properties must match one of the documented property names | 异 |
| regionprops-abnormal-7 | ③ | `MATLAB:badsubscript` | 索引超出数组范围。 | `RunMat:InvalidConditionType` | if condition: expected scalar logical or numeric value, got logical array with 0 elements | 异 |
| simulannealbnd-abnormal-7 | ③ | `globaloptim:simulannealcommon:initialPoint` | You must provide an initial point. | `<NO TLID>` | <TL NO ERROR> | 异 |
| ss2zp-abnormal-6 | ③ | `Controllib:general:IncorrectIU` | IU 不能超过系统输入的数目。 | `RunMat:TooManyInputs` | semantic function ss2zp expected 4 inputs, got 5 | 异 |
| strel-abnormal-6 | ① | `MATLAB:strel:unrecognizedStringChoice` | 第 1 个输入, STREL_TYPE, 应与以下值之一匹配: 'arbitrary', 'square', 'diamond', 'rectangle', 'octagon', 'line', 'disk', 'sphere', 'cube', 'cuboid' 输入 'bad' 与任何有效值均不匹配。 | `strel:shape` | unsupported structuring element shape: bad | 异 |
| tf2zp-abnormal-6 | ① | `Controllib:general:DenomZeroLeadCoef` | 分母必须有非零首项系数。 | `tf2zp:DenomZeroLeadCoef` | the denominator must have a nonzero leading coefficient | 异 |
| ttest-abnormal-6 | ① | `stats:ttest:BadAlpha` | ALPHA 必须为介于 0 和 1 之间的标量。 | `ttest:BadAlpha` | alpha must be a scalar strictly between 0 and 1 | 异 |
| ttest-abnormal-7 | ① | `stats:ttest:BadAlpha` | ALPHA 必须为介于 0 和 1 之间的标量。 | `ttest:BadAlpha` | alpha must be a scalar strictly between 0 and 1 | 异 |
| uniquetol-abnormal-6 | ① | `MATLAB:minrhs` | 输入参数的数目不足。 | `RunMat:NotEnoughInputs` | Not enough input arguments. | 异 |
| uniquetol-abnormal-7 | ① | `MATLAB:uniquetol:UnsupportedTypeForTol` | 容差值必须为单精度或双精度类型的正实数满标量。 | `MATLAB:uniquetol:TolArg` | TOL must be a nonnegative real scalar. | 异 |
| vartest-abnormal-7 | ① | `stats:vartest:BadAlpha` | ALPHA 必须为介于 0 和 1 之间的标量。 | `vartest:BadAlpha` | alpha must be a scalar strictly between 0 and 1 | 异 |
| zp2ss-abnormal-6 | ③ | `Controllib:general:improperSystem` | 必须为本征系统。 | `tf2ss:order` | denominator must have degree at least 1 | 异 |

---

## 5. 对主报告的修订建议（不改判因，只改表述）

1. §3.1 那句「48 条**无** MATLAB identifier 原文」补一句：**MATLAB 侧无、TL 侧有（47/48）**，逐字对照已完成并落盘在本文件；
2. §3.2 的 ① 类名称从「完全一致仅语言/文案差异」改为「**语义一致、identifier 命名体系不同**」（16 条 identifier 全不同名，0 条 message 相同）；
3. §3.2 增一行：**③ 组里有 2 条 identifier 相同**（`kaiserord`），证明 **identifier 相等不足以判"同因"**；
4. §6.2 挂单增补一条：**「TL identifier 未规范化（含 2 条为截断的 Rust Debug 串、1 条为英文句子）」**，与"内部错误直出"合并为一处登记。

---

## 附：文件清单

| 文件 | 作用 |
|---|---|
| `.tmp\k2probe\both\build_both.mjs` | 生成两侧取证脚本（48 id，块定位 48/48） |
| `.tmp\k2probe\both\both_ml.m` / `both_tl.m` | 两侧待跑脚本（只改 catch，代码未改） |
| `.tmp\k2probe\both\run_both.mjs` | raw Buffer 采集 + 三件套判定 |
| `.tmp\k2probe\both\both_ml.stdout.bin` / `both_tl.stdout.bin` | 原始字节（12316 B / 6261 B） |
| `.tmp\k2probe\both\both_ml.raw.txt` / `both_tl.raw.txt` | 严格 UTF-8 解码文本 |
| `.tmp\k2probe\both\both.table.tsv` / `both.table.json` | 48 行三列对照（§4 的来源） |
| `.tmp\k2probe\both\both.summary.json` | 自证指标汇总 |
| `.tmp\k2probe\which\which_intlinprog.m` | `intlinprog` 单函数 `which -all`（Leader 10:25 限域例外） |

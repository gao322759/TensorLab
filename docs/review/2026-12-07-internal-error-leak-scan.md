# 2026-12-07 范围内函数的「错误消息泄漏」审计（只出清单，不改代码）

任务：`TL-L7-INTERNAL-ERROR-SCAN`（「范围内函数的错误消息泄漏审计」）
范围：MATLAB 侧归属 `toolbox/matlab/**` 与 `toolbox/shared/**` 的函数（归属以 `which -all` 实测为准）
产物性质：**清单 + 证据**。本轮**未改动任何代码、用例、tol、runner、`third_party/**`**。

---

## 0. 结论（给用户看的一屏）

1. **范围内 = 9 个函数**（8 个在 `toolbox/matlab`、1 个在 `toolbox/shared`），在现有对拍证据里共有 **18 条去重的「TL 报错」用例**，其中 **11 条属于错误消息泄漏**（Rust `Debug` 结构串进了用户可见消息），**7 条是正常英文错误文本、不构成泄漏**。
2. **11 条泄漏无一条出自 L7 的 `.m` 文件**：全部由函数**调用的内核内置函数**产生（`find`、`real`、`pinv`、`pzmap`、`ode45/78/89`）。范围外（Image Processing，V2.0）另有 10 个函数同族泄漏，作附录。
3. 泄漏形态只有一种：**Rust `Debug` 值格式化（`{:?}`）被写进用户可见消息**，例如
   `find: unsupported input type Cell(CellArray { data: [Tensor(Tensor { storage: F64([]), shape: [0, 0], ...`
   —— 暴露了内部类型名、字段名、存储枚举与形状，用户/脚本可直接读到。
4. 类型 2「内部路径/crate 名/`.rs:` 行号」与类型 4「截断」**在范围内均未发现**；类型 3「未本地化占位」只发现「模糊 `unsupported input type`（不含类型信息）」这类弱表述，且都不在这些泄漏行里。
5. 泄漏**不影响本轮任何 PASS/FAIL 判定**（runner 只看「是否报错」，不比消息文本），因此**不建议为它动用例、动 tol**；修法归属在内核，属 numeric/runtime 层。
6. ⚠ **本清单是下限，不是全集**。依据与未覆盖来源见 §6，请勿把它当全集使用。

---

## 1. 口径与证据来源

| 项 | 口径 |
|---|---|
| 「范围内」 | MATLAB `which -all` 命中的首个路径落在 `matlabroot\toolbox\matlab\**` 或 `matlabroot\toolbox\shared\**` |
| 「泄漏」 | 用户可见消息里出现内部实现细节：①Rust `Debug` 结构串（`Xxx { field: ... }`、`Some(...)`、`Vec<...>`）；②内部路径/crate 名/`fn xxx`/`.rs:` 行号；③占位式表述（`TODO`/`not supported yet`/裸 `unsupported` 无信息）；④截断串 |
| 「TL 报错」 | 对拍报告表格里 TensorLab 列以 `error:` 开头的行（等价于 `results.json` 中 `tl.ok=false`） |
| identifier vs message | 两者**分开记**：本次清单主体是 **message**（函数/内核把话写错），identifier 层面的截断只在 §4 附录登记，修法在 runner/内核的错误对象构造 |
| 严重度 | 高＝泄漏出现在 normal/boundary 用例；中＝只在 abnormal（错误路径）但含内存布局/字段名；低＝表述模糊但无内部细节 |

**扫描来源（全部是已落盘的历史证据，未重跑任何用例、未编译）**：

- 41 份含对拍表行的报告（清单与行数见 `leak-scan-sources.json`），主源是
  `docs/review/logs-2026-12-06-baseline/toolbox-report.2026-12-07-baseline.md`（3,208 用例 / 765,594 B / 00:26）
  以及 `docs/testing/toolbox-report.md`（11:02）、`target/tmp-classify/**` 的分模块报告。
- 抽取结果：**TL 报错行 2,876 条 / 涉及 452 个函数 / 去重后 1,140 条用例** → 命名 `leak-scan-raw.csv`。
- 泄漏模式命中：**81 行 / 19 个函数** → `leak-scan-leaky.csv`。
- 归属判定：对这 19 个函数跑一次真 MATLAB `which -all`（`ml_which_scan.log`，脚本 `which_scan.m`）：
  **9 个范围内 + 10 个范围外（全部 `toolbox/images`）**。
  - 范围内 8 个（`toolbox/matlab`）：`colamd`、`colperm`、`dmperm`、`spfun`（以上 `sparfun`）、`ode45`、`ode78`、`ode89`（`funfun`）、`pagepinv`（`matfun`）
  - 范围内 1 个（`toolbox/shared`）：`pzplot`（`toolbox\shared\controllib\graphics\charts\pzplot.m`）
  - 范围外 10 个（`toolbox/images`）：`bwareaopen`、`bwconncomp`、`bwdist`、`bwlabel`、`imfill`、`imclose`、`imdilate`、`imerode`、`imopen`、`strel`

---

## 2. 主表：范围内 11 条泄漏用例

> 错误原文为该报告单元格原样（表格单元格在生成时被 `clip()` 截到 200 字符，末尾 `…` 是单元格截断，**不是** TL 侧截断），完整上下文见 `leak-scan-raw.csv` 对应行与 §7 证据路径。

| # | 函数 | 归属（`which -all` 实测首条） | 范围内 | 触发用例 id | 错误原文（≤200 字） | 泄漏类型 | 修法归属 | 严重度 |
|---|---|---|---|---|---|---|---|---|
| 1 | `colamd` | `toolbox\matlab\sparfun\colamd.m` | 是 | `colamd-abnormal-6` | `find: unsupported input type Cell(CellArray { data: [Tensor(Tensor { storage: F64([]), shape: [0, 0], rows: 0, cols: 0 }), Tensor(Tensor { storage: F64([…` | ①Rust Debug | 内核（`find` 内置） | 中 |
| 2 | `colperm` | `toolbox\matlab\sparfun\colperm.m` | 是 | `colperm-abnormal-6` | 同上（同一 `find` 消息） | ①Rust Debug | 内核（`find` 内置） | 中 |
| 3 | `dmperm` | `built-in (…\toolbox\matlab\sparfun\dmperm)` | 是 | `dmperm-abnormal-6` | 同上（同一 `find` 消息） | ①Rust Debug | 内核（`find` 内置） | 中 |
| 4 | `ode45` | `toolbox\matlab\funfun\ode45.m` | 是 | `ode45-abnormal-7` | `ode45: options must be a struct, got CharArray(CharArray { data: ['b', 'a', 'd'], shape: [1, 3], rows: 1, cols: 3 })` | ①Rust Debug | 内核（`ode/common.rs`） | 中 |
| 5 | `ode78` | `toolbox\matlab\funfun\ode78.m` | 是 | `ode78-abnormal-7` | 同 4，前缀 `ode78:` | ①Rust Debug | 内核（同上共享实现） | 中 |
| 6 | `ode89` | `toolbox\matlab\funfun\ode89.m` | 是 | `ode89-abnormal-7` | 同 4，前缀 `ode89:` | ①Rust Debug | 内核（同上共享实现） | 中 |
| 7 | `pagepinv` | `toolbox\matlab\matfun\pagepinv.m` | 是 | `pagepinv-abnormal-6` | `pinv: tolerance must be a real scalar, got CharArray(CharArray { data: ['a', 'b', 'c'], shape: [1, 3], rows: 1, cols: 3 })` | ①Rust Debug | 内核（`pinv` 共享校验） | 中 |
| 8 | `pagepinv` | 同上 | 是 | `pagepinv-abnormal-7` | `pinv: unsupported input type CharArray(CharArray { data: ['a', 'b', 'c'], shape: [1, 3], rows: 1, cols: 3 }); expected numeric or logical values` | ①Rust Debug | 内核（`pinv` 共享校验） | 中 |
| 9 | `pzplot` | `toolbox\shared\controllib\graphics\charts\pzplot.m` | 是 | `pzplot-abnormal-6` | `pzmap: expected a tf or ss object, got Num(1.0)` | ①Rust Debug（枚举变体 `Num(…)`） | 内核（`pzmap` 内置） | 中 |
| 10 | `pzplot` | 同上 | 是 | `pzplot-abnormal-7` | `pzmap: expected a tf or ss object, got Tensor(Tensor { storage: F64([]), shape: [0, 0], rows: 0, cols: 0 })` | ①Rust Debug | 内核（`pzmap` 内置） | 中 |
| 11 | `spfun` | `toolbox\matlab\sparfun\spfun.m` | 是 | `spfun-abnormal-6` | `real: invalid input: unsupported input type SparseTensor(SparseTensor { rows: 1, cols: 1, col_ptrs: [0, 0], row_indices: [], storage: F64([]) }); expecte…` | ①Rust Debug | 内核（`real` 内置） | 中 |

**关键判据（为什么说「不是 L7 的锅」）**：

- 全树检索 `toolbox/**` 的 `.m`：`CharArray|LogicalArray|SparseTensor|StructValue|GpuTensor` **零命中**，即 L7 没有一处自己拼内部类型名。
- `toolbox/**` 里也没有这些消息前缀（`options must be a struct`、`tolerance must be a real scalar`、`expected a tf or ss object`、`unsupported input type`）——只在 §5 给的内核源码里存在。
- `pagepinv.m` 只做转发（`B = pinv(A, varargin{1});`，见 `toolbox\ml_matfun_pagepinv\pagepinv.m:6/16`），`pzplot.m:13` 只调 `pzmap(sys)`，`colamd/colperm/dmperm` 都只是把 cell 传给内核；`ode45/78/89` 在 `toolbox/**` 下**根本没有 `.m`**（是 RunMat 内置）。

---

## 3. 同族但**不构成**泄漏的 7 条（保证 18 = 11 + 7）

| 函数 | 触发用例 id | 错误原文 | 判定 |
|---|---|---|---|
| `colamd` | `colamd-abnormal-7` | `Index out of bounds` | 普通英文错误，无内部细节 |
| `colperm` | `colperm-abnormal-7` | `sparse: subscript exceeds matrix dimensions` | 普通英文错误 |
| `dmperm` | `dmperm-abnormal-7` | `Index out of bounds` | 普通英文错误 |
| `ode45` | `ode45-abnormal-6` | `expected at least 3 args, got 2` | 内核 arity 消息，不含值内容 |
| `ode78` | `ode78-abnormal-6` | 同上 | 同上 |
| `ode89` | `ode89-abnormal-6` | 同上 | 同上 |
| `spfun` | `spfun-abnormal-7` | `Not enough input arguments.` | 内核 arity 消息 |

> 说明：`Index out of bounds` / `Not enough input arguments.` 这类**是**我们与 MATLAB 都不一致的口径问题（MATLAB 有 `MATLAB:xxx` identifier + 中文消息），但**不属于**本次「内部实现泄漏」的范畴，故只在表里登记、不计入泄漏数。是否另案处理由 Leader 定。

---

## 4. 附录：范围外（V2.0 / Image Processing）与 identifier 层面的泄漏

不在本任务范围内，仅供后续排期参考，**不计入本表统计**。

范围外这 10 个函数合计 **100 条 TL 报错行 / 50 条去重用例**，分两族：

| 族 | 函数 | 触发用例 | 错误原文（节选） | 泄漏类型 | 修法归属 |
|---|---|---|---|---|---|
| Debug 族（7 个） | `bwareaopen`、`bwconncomp`、`bwdist`、`bwlabel`、`imfill`、`imerode`、`imopen` | `*-normal-*` / `*-boundary-*` 等，**76 条原始行 / 38 条去重用例** | 完整消息是 `cannot convert LogicalArray(LogicalArray { data: [...], shape: [...], rows: …, cols: … }) to f64` 的多行串；报告单元格里只留了**末段残尾** `[3, 3] }) to f64`（短形态为单行 `cannot convert Bool(true) to f64`） | ①Rust Debug（+ identifier 侧截断） | 内核（`runmat-value` 值转换） |
| 占位式族（5 个） | `imclose`、`imdilate`、`imerode`、`imopen`、`strel` | `*-abnormal-6/7`，**10 条原始行** | `unsupported structuring element shape: bad` | ③占位式（**来自 L7 自身** `toolbox\image\strel.m:84`，非 Debug 串） | 函数自身（`toolbox/image` 属 images，范围外） |

> `imerode`、`imopen` 同时出现在两族（`cannot convert …` 与 `structuring element` 各一组用例），故两族行数不可直接相加当作函数数。

**identifier 截断（另一类，修法在 runner/内核）**：`bwconncomp-abnormal-6`、`bwlabel-abnormal-6`、`regionprops-abnormal-7` 三条的 **identifier** 分别是截断的 Rust Debug 串/英文句（`cannot convert LogicalArray(LogicalArray { data: [1, 0, 0, 0, 1, 0, 0, 1, 1], shape`、`Matrix must be square for matrix power`），证据在 app-ide 的
`docs/review/2026-12-07-ab48-identifier-evidence-app-ide.md` §3.2/§3.4；
**本次没有重跑这些用例去取 `err.identifier` 原文**（Leader 要求重跑先报窗口），故只做引用，不重复主张。
范围内 9 个函数**未观测到** identifier 截断。

---

## 5. 根因定位（代码级，只读，未改）

| 泄漏来源 | 产生点 | 关键代码 |
|---|---|---|
| `find`（colamd/colperm/dmperm） | `third_party/runmat/runmat-runtime/src/builtins/array/indexing/find.rs:784` | `"find: unsupported input type {:?}; expected numeric, logical, or char data"` |
| `real`（spfun） | `.../builtins/math/elementwise/real.rs:160-166` | `format!("unsupported input type {:?}; expected numeric, logical, or char input", other)` |
| `ode45/78/89` 共享校验 | `.../builtins/math/ode/common.rs:239` | `format!("{name}: options must be a struct, got {other:?}")` |
| `pinv` 容差校验（pagepinv-abnormal-6） | `.../builtins/common/linalg.rs:198` | `"{name}: tolerance must be a real scalar, got {other:?}"` |
| `pinv` 输入类型校验（pagepinv-abnormal-7） | `.../builtins/common/tensor.rs:260` | `"{name}: unsupported input type {:?}; expected numeric or logical values"` |
| `pzmap`（pzplot） | `.../builtins/control/pzmap.rs:279` | `format!("pzmap: expected a tf or ss object, got {other:?}")` |
| 范围外 images 的 `cannot convert` | `third_party/runmat/runmat-value/src/array/conversion.rs:94` | `format!("cannot convert {v:?} to f64")` |

**同族还有更多（未逐条枚举、不主张总数）**：`builtins/math/**` 下以 `unsupported input type {:?}` / `{other:?}` 形态出现的用户可见消息至少还有
`factor/eig.rs:1363`、`ops/cross.rs:519`、`ops/dot.rs:493`、`solve/det.rs:356`、`structure/bandwidth.rs:339`、`structure/ishermitian.rs:555`、`structure/issymmetric.rs:555`、`structure/symrcm.rs:201` 等处。

**修法方向（只给方向，不含实现）**：仓库里已有正确范式——`.../builtins/common/validation.rs:2220` 用
`format!("expected text, got {}", class_name_for_value(other))` 打印 **MATLAB 类名**而不是 `Debug` 值。同族泄漏点把 `{:?}` 换成「类名/形状的 MATLAB 风格摘要」（如 `class()` + `size()`）即可，语义不涉及判定口径。

---

## 6. 边界声明（**本清单是下限，不是全集**）

**依据了哪些来源**：
1. 41 份对拍报告表格（含 3,208 用例的全量基线报告）→ 2,876 条 TL 报错行、452 个函数、1,140 条去重用例。
2. 一次真 MATLAB `which -all`（19 个命中函数的归属实测）。
3. `docs/review/2026-12-07-ab48-identifier-evidence-app-ide.md` 的 identifier 侧证据（引用，不重复验证）。
4. 只读代码定位（§5 七个产生点，逐条 `grep` 到行）。

**明确未覆盖的来源（因此清单必然不是全集）**：
1. **没有对拍记录的报错不可见**：只有进过对拍表（`toolsbox_compare` 跑到）的用例才有 message 原文；未纳入用例集的函数、未触发过的错误分支（例如只在大输入/超时路径才到的分支）完全不可见。
2. **成功路径不可能泄漏但也不可见**：本审计只扫 TL **报错**行；warning 文本、`disp` 输出、图窗/桌面端错误气泡、CLI stderr 的另一套格式都未纳入。
3. **identifier 侧未重跑**：`results.json` 只存 `error`（message），不含 identifier；identifier 泄漏仅靠 app-ide 既有证据，**未取得新样本**。
4. **未做 `{:?}` 静态全量清点**：`builtins/math/**` 里 `{:?}` 命中 187 个 `.rs` 文件，但绝大多数出现在 Debug 实现/测试/日志里，**不能**据此报「N 处泄漏」；因此表里只给逐条核对过的产生点，同族用「至少还有…」表述。
5. 范围内 9 个函数是从「模式命中的 19 个函数」经 `which -all` 过滤得到；`which -all` 只反映**本机 R2026a 安装的解析顺序**（如 `dmperm` 只给 builtin 记录），换机需重测。

**复现方式**：`powershell -NoProfile -ExecutionPolicy Bypass -File docs\review\2026-12-07-internal-error-scan-evidence\leak_scan_extract.ps1 -OutDir <dir>`
（脚本按自身位置推导项目根，ASCII-only 以避免 PowerShell 5.1 的编码坑；本次复跑得到同一组数字：`tlErrorRows=2876 uniqueFn=452 reports=41`）。

---

## 7. 证据清单

| 文件（`docs/review/2026-12-07-internal-error-scan-evidence/`） | 大小 | SHA-256 |
|---|---|---|
| `ml_which_scan.log`（19 函数 `which -all` 原始输出） | 2,723 B | `BCB40013933FDAD30C152E9CCA624CF33CCDB816053F73410DCA1EACC3552BE9` |
| `which_scan.m`（MATLAB 探针） | 460 B | `A54F3B9069861BAFDB2B2674D7CAEE5C4FAAEDA988E92E3B0D3E0764A6386AF1` |
| `leak-scan-raw.csv`（2,876 条 TL 报错行） | 448,567 B | `56B0B9F27BC81EC1E1F9705771433CD7BF6D49586808EEDF97CA2B82626F9C13` |
| `leak-scan-leaky.csv`（81 条模式命中） | 17,423 B | `51924FEC900F1E4E7E35AD0F8F6BACB7C3F0950FCDAC319C397B5EC5A2D535BF` |
| `leak-scan-sources.json`（41 份来源报告 + 行数） | 7,046 B | `B9FE1527BD6FC3CC184CCB39A0504D9DB56B6701D9EEF56B34BC65D8667FE6C4` |
| `leak_scan_extract.ps1`（可复现抽取脚本） | 3,927 B | 见目录内 `Get-FileHash` |

原始报告（只读引用，未修改）：
`docs/review/logs-2026-12-06-baseline/toolbox-report.2026-12-07-baseline.md`、
`docs/testing/toolbox-report.md`、
`target/tmp-classify/**`、
`docs/review/2026-12-07-ab48-identifier-evidence-app-ide.md`。

> 本轮**未**产生、也**未**修改任何 `.m`、用例、tol、runner、`third_party/**` 文件；`target/` 下只新增了中间 CSV/JSON，已全部复制到本证据目录。

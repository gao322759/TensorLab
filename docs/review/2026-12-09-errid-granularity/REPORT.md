# 错误 identifier 映射粒度取证（TL-L8-ERRID-GRANULARITY）

- 任务：`TL-L8-ERRID-GRANULARITY`（Leader 2026-12-09 08:52 指派）
- 执行：app-ide-lead
- 性质：**只取证与定层，不动实现**。未改任何源码、未改判据、未构建。
- 被测 exe（任务指定冻结版，实测时 sha 逐位相符）：

```
路径     F:\软件开发\TensorLab\target\debug\tensorlab.exe
bytes    180,847,104
mtime    2026-12-09 08:44:36.129
sha256   BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE
```

MATLAB 侧：`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -nosplash -batch`，`version` = `26.1.0.3203278 (R2026a)`。

## 0. 结论摘要

1. **粒度确实粗，而且比"一函数一 ID"更粗**：TL 对同一函数用**同一个** `RunMat:<fn>:InvalidInput` 覆盖了**至少三种不同语义**（类型不支持 / 维度长度不为 3 / 两实参尺寸不一致）；MATLAB 在这三种场合给的是**不同 identifier**（`InvalidDimAorBForCrossProd` vs `math:mustBeNumericCharOrLogical`）。
2. **出处在 vendored RunMat，不在 TL 的 L8 代码**：identifier 是每个 builtin 静态声明的 `BuiltinErrorDescriptor.identifier`（`third_party\runmat\...\cross.rs:100-105`），TL 侧只在 `crates\tl-kernel\src\lib.rs:544`（`d.code.clone()`）与 `:569`（`re.identifier()`）**原样透传**。<u>定层结论：映射粒度的决定权在上游 RunMat 的 descriptor 表，L8 侧没有"再映射"逻辑可调。</u>
3. **影响面（可枚举、已枚举）**：`third_party\runmat` 内共 **348 处**声明、覆盖 **339 个不同函数**，每个函数都只挂 **1 个** `:InvalidInput`（另有 9 个函数声明了两次）。
4. **是否契约**：`identifier` **是**对外可见字段（IPC payload v0.1 的 `DiagnosticPayload` 成员，架构文档与契约测试均锁定），且 M 层 `try/catch` 按 identifier 分支 ⇒ 属**可观察差异**；按 `docs\gaps.md:505-514`（K61）已确立的判定口径，**两侧都报错、仅 identifier 不同 ⇒ 不判 FAIL，登记差异即可**。**升版与否我不裁定**（见 §5.3）。

## 1. 双向真值表（22 格，MATLAB × TL，全部原文）

原文文件：`.tmp\errid\matlab_truth.txt`、`.tmp\errid\tl.out.txt`。

| # | 输入 | MATLAB R2026a identifier / 结果 | TL identifier（`BB986306`） | 语义对照 |
|---|---|---|---|---|
| 01 | `cross('a','b')` | `MATLAB:cross:InvalidDimAorBForCrossProd`（长度必须为 3） | `RunMat:cross:InvalidInput`（"unsupported input type char"） | MATLAB 先报**维度**，TL 先报**类型** |
| 02 | `cross('abc','def')` | **NOERROR** `num=[-3 6 -3]` | `RunMat:cross:InvalidInput`（类型错） | **行为相反**（MATLAB 隐式转码） |
| 03 | `cross([1 2],[3 4])` | `MATLAB:cross:InvalidDimAorBForCrossProd` | `RunMat:cross:InvalidInput`（"inputs must have a dimension of length 3"） | 语义**同**，ID 不同 |
| 04 | `cross([1 2 3],[4 5 6])` | **NOERROR** `[-3 6 -3]` | OK | 一致 |
| 05 | `cross([1 2],[3 4 5])` | `MATLAB:cross:InvalidDimAorBForCrossProd` | `RunMat:cross:InvalidInput`（"A and B must be the same size"） | 语义同（都拒绝），ID 不同 |
| 06 | `cross({1 2 3},{4 5 6})` | `MATLAB:math:mustBeNumericCharOrLogical`（"必须为数值、字符或逻辑值"） | `RunMat:cross:InvalidInput` | MATLAB 归到**库级** `math:*`，TL 归函数级 |
| 07 | `dot('a','b')` | **NOERROR** `num=9506` | `RunMat:dot:InvalidInput` | **行为相反** |
| 08 | `dot('abc','def')` | **NOERROR** `num=29696` | `RunMat:dot:InvalidInput` | **行为相反** |
| 09 | `dot([1 2],[3 4 5])` | `MATLAB:dot:InputSizeMismatch` | `RunMat:dot:InvalidInput`（"must be the same size"） | 语义同，ID 不同 |
| 10 | `dot({1 2},{3 4})` | `MATLAB:math:mustBeNumericCharOrLogical` | `RunMat:dot:InvalidInput` | 同上 |
| 11 | `bandwidth('a')` | `MATLAB:bandwidth:inputType` | `RunMat:bandwidth:InvalidInput` | 语义同，ID 不同 |
| 12 | `bandwidth([1 2 0;3 4 0;0 0 0])` | **NOERROR** `num=1` | OK | 一致 |
| 13 | `bandwidth({1,2})` | `MATLAB:bandwidth:inputType` | `RunMat:bandwidth:InvalidInput` | 语义同，ID 不同 |
| 14 | `ishermitian('a')` | `MATLAB:isHermitian:inputType` | `RunMat:ishermitian:InvalidInput` | 语义同，**大小写也不同**（`isHermitian` vs `ishermitian`） |
| 15 | `ishermitian([1 2;3 4])` | **NOERROR** `class=logical` | OK | 一致 |
| 16 | `ishermitian({1,2})` | `MATLAB:isHermitian:inputType` | `RunMat:ishermitian:InvalidInput` | 同上 |
| 17 | `erf('a')` | `MATLAB:math:mustBeFloat` | `RunMat:erf:InvalidInput` | MATLAB 库级 `math:*` |
| 18 | `gamma('a')` | `MATLAB:math:mustBeFloat` | `RunMat:gamma:InvalidInput` | 同上 |
| 19 | `factorial('abc')` | `MATLAB:factorial:unsupportedType` | `RunMat:factorial:InvalidInput` | 语义同，ID 不同 |
| 20 | `sum('abc')` | **NOERROR** `num=294` | `RunMat:sum:InvalidInput` | **行为相反** |
| 21 | `abs('a')` | **NOERROR** `num=97` | `RunMat:compatibility:AbsCharacterInputExtension`（"enable runmat compatibility mode"） | TL 有**独立** ID 族（扩展），默认拒绝 |
| 22 | `'a'*'b'` | **NOERROR** `num=9506` | `RunMat:mtimes:InvalidInput` | **行为相反** |

### 1.1 从表里能直接读出的三件事

- **MATLAB 的粒度是「函数 × 原因」，且有一部分下沉到库级**：`cross` 用 `cross:InvalidDimAorBForCrossProd`，`dot` 用 `dot:InputSizeMismatch`，`bandwidth`/`isHermitian` 用 `<fn>:inputType`，而 `erf`/`gamma`/`cross(cell)` 用 `math:mustBeFloat` / `math:mustBeNumericCharOrLogical`、`factorial` 用 `factorial:unsupportedType`。**不是"一函数一 ID"，也不是"一原因一 ID"**，是按实现路径自然分叉。
- **TL 的粒度是「一函数一 ID」，且跨原因复用**：同一个 `RunMat:cross:InvalidInput` 同时覆盖 01（类型）、03（长度≠3）、05（尺寸不匹配）三种原因；这三格的 **message 各不相同**（`unsupported input type char` / `inputs must have a dimension of length 3` / `A and B must be the same size`）⇒ **区分度只存在于 message，不存在于 identifier**。
- **少数位置 TL 反而更细**：`abs('a')` 用 `RunMat:compatibility:AbsCharacterInputExtension`，与 `InvalidInput` 不是同一族。所以不能说"TL 一律更粗"，只能说"TL 的 `InvalidInput` 这一族内部不分原因"。

## 2. 定层：决定点在上游 descriptor，L8 只透传

源码原文（`third_party\runmat\runmat-runtime\src\builtins\math\linalg\ops\cross.rs:100-105`）：

```rust
const CROSS_ERROR_INVALID_INPUT: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.CROSS.INVALID_INPUT",
    identifier: Some("RunMat:cross:InvalidInput"),
    when: "Inputs are unsupported or incompatible for cross product.",
    message: "cross: A and B must be the same size.",
};
```

注意 `when` 字段自述的覆盖面就是「unsupported **or incompatible**」——**一个 descriptor 被设计成同时承接"类型不支持"与"尺寸不兼容"两类原因**，这就是粒度粗的源头，不是运行期误判。

TL 侧的唯一接触点（`crates\tl-kernel\src\lib.rs`）：

```
:542  fn diagnostic_payload(d: &RuntimeDiagnostic, source: &str) -> DiagnosticPayload {
:544      identifier: Some(d.code.clone()),
:569  RunError::Runtime(re) => DiagnosticPayload { identifier: re.identifier().map(str::to_string), ...
```

⇒ **L8 没有映射表、没有白名单、没有改写**，只有 `d.code` / `re.identifier()` 的原样搬运。因此：
- 要改粒度，改的是 `third_party\runmat` 的 descriptor 表（**上游**，且本仓以 vendored 形式携带 ⇒ 属 vendor patch 动作）；
- L8 侧唯一可做的是**消费侧**（如实登记差异、或在宿主层做映射），但做映射会引入"TL 自造 identifier"，与本项目"对齐 MATLAB"的口径冲突，**不建议、也不在本单范围**。

## 3. 影响面枚举（可复算，非抽样）

**方法**（原文命令）：

```powershell
$root='F:\软件开发\TensorLab\third_party\runmat'
$pat='identifier:\s*Some\("RunMat:[A-Za-z0-9_]+:InvalidInput"\)'
Get-ChildItem -Path $root -Recurse -Filter *.rs -File | Select-String -Pattern $pat -AllMatches
```

**结果**（`.tmp\errid\enum_invalidinput.txt`，37,023 B）：

```
HIT_LINES     = 348      ← 声明行数
UNIQUE_NONEMPTY = 339    ← 不同函数数（= 不同 identifier 数，一一对应）
UNIQUE_FN     = 339
FILE_LINES    = 37,023 B
```

⇒ **339 个函数**各挂 1 个 `RunMat:<fn>:InvalidInput`，其中 9 个函数在同一文件里声明了两次（348−339=9）。示例函数名（按字母序前 15）：`abs, acos, acosh, addDependencyDetails, addEntityDetails, addLemmaDetails, addPartOfSpeechDetails, addSentenceDetails, addTypeDetails, all, allfinite, and, angle, any, arrayfun`。

**边界（必须随清单一起引用）**：
- 该枚举只覆盖 **`third_party\runmat` 内声明的 builtin descriptor**（Rust 侧）。
- **不含** `toolbox\**\*.m`（L7 纯 m 工具箱）抛出的 identifier —— 那部分不在本枚举内，不能据 339 这个数说"全库只有 339 处"。
- 本枚举是**声明面**，不是**触发面**：某个 descriptor 是否真被走到，取决于运行期；本单只对 §1 的 22 格给了触发实测。

## 4. 是否对外契约（定性 + 依据，不裁定升版）

### 4.1 是"对外可见"的三条依据

1. **IPC payload 字段**：`docs\architecture.md:201` 明写
   `error: Option<DiagnosticPayload>,  // { identifier, message, line, callstack, severity }`。
2. **契约测试锁定键集**：`crates\tl-commands\tests\engine_contract.rs:38`
   `const DIAGNOSTIC_KEYS: &[&str] = &["callstack", "identifier", "line", "message", "severity"];`
   —— 键集漂移会让测试红，说明该字段被当作冻结契约的一部分在守。
3. **M 层可观察**：`try/catch` 分支可用 `ME.identifier` 判等（本单 TL 侧 22 格就是这么取的），identifier 不同 ⇒ 用户 catch 分支走不同路径。

### 4.2 但**三端的文本通道都不显示它**

- CLI：`tensorlab run` 只打印 `Error (line N): <message>`，**不含 identifier**。本单实测（未捕获形态，`BB986306`）：
  `cross('a','b')` ⇒ exit=1、stdout 0 B、stderr 原文 `Error (line 1): cross: unsupported input type char; expected numeric or logical values`（另有 `[VM 43.0 ms]`）。
  与 `crates\tl-commands\tests\adversarial.rs:211` 的注释自述一致（该处自述："CLI `tensorlab run` 只打印 `Error: <message>`，不输出 identifier"）。
- MCP：`apps\tl-mcp-server\src\main.rs:183` 只有 `out.push_str(&format!("ERROR: {}\n", err.message));` —— **不带 identifier**。
- 桌面：payload 里带（`apps\tl-desktop\src-tauri\src\lib.rs:266-270` 自造 `TensorLab:Engine`），但这是 IPC 层，UI 是否渲染未在本单核实。

⇒ 结论：**identifier 属"契约字段但非默认展示内容"**。它在 catch 语义与 IPC 消费方可见，在 CLI/MCP 文本里不可见。

### 4.3 判定口径（沿用已入库的 K61，不新造尺子）

`docs\gaps.md:505-514`（K61，2026-12-09 入库）已确立：

> 当 `try/catch` 行为判据用：`catch` 到的错误码不同 ⇒ 用户侧 `catch` 分支会走不同路径，属**可观察差异**；但两侧**都抛错、都不返回数值**，故不判 FAIL。

据此：本单 22 格中，**两侧都报错**的 13 格属「可观察差异、不判 FAIL」；**行为相反**的 6 格（02/07/08/20/22 + 半格 01）不属 identifier 粒度问题，属 char 隐式转换面（另由 `TL-L5-DOT-CHAR-IMPLICIT-CONV` / `TL-L5-CROSS-CHECK-ORDER` 处理），**不得混算进本条**。

**升版与否我不裁定**：若后续要"逐字对齐 identifier"，改动点在 vendor descriptor 表（上游），且会影响 `try/catch` 既有行为，属 breaking 候选 —— 交 Leader / 用户裁。

## 5. 与既有编号的关系（避免重复讨论）

| 编号/单号 | 关系 |
|---|---|
| K61（`docs\gaps.md:505-514`） | **同族、已定口径**：「两侧都报错、仅 identifier 不同 ⇒ 可观察差异，不判 FAIL」。本条是其**类型/维度原因**方向的扩展样本 |
| K45（`gaps.md:145`） | `kaiserord` 4 处 identifier 不同，同一类 |
| K47（`gaps.md:147`） | `optimset` 侧 identifier 真值表，同一类取证范式 |
| `TL-L5-ARGC-IDENTIFIER-FAMILY` | 在办的「参数个数族 identifier 盘点」，与本条**互补**（那条管 arity，本条管 type/dim） |
| `TL-L5-DOT-CHAR-IMPLICIT-CONV` / `TL-L5-CROSS-CHECK-ORDER` | **不同问题**：那两条是「TL 报错 vs MATLAB 不报错」的行为相反，不是 identifier 粒度。**不得并成一句** |

## 6. 边界与未做

1. **未做全库触发枚举**：只对 22 格实测；339 个声明里哪些真被走到未逐一触发（触发需要逐函数构造非法输入，属另一单的工作量）。
2. **未核实桌面 UI 是否渲染 identifier**（只核到 IPC payload 层）。
3. **未评估 vendor patch 成本**（属上游改动，不在 L8 单内）。
4. **未对 `.m` 工具箱侧 identifier 取样**（`toolbox\**` 不在本枚举范围）。
5. 本单**未改任何实现/判据**，也**未**把任何差异写成"已修"或"KNOWN 降级"。

## 7. 复核入口

| 用途 | 命令/文件 |
|---|---|
| MATLAB 真值（22 格原文） | `.tmp\errid\errid_matlab.m` → `.tmp\errid\matlab_truth.txt` |
| TL 真值（同 22 格原文） | `.tmp\errid\errid_tl.m` → `.tmp\errid\tl.out.txt` / `tl.err.txt` |
| CLI 未捕获错误形态实测 | `.tmp\errid\one_uncaught.m` → `one.out.txt`（0 B）/ `one.err.txt`（无 identifier） |
| 受影响函数枚举 | `.tmp\errid\enum_invalidinput.txt`（348 行，含 `path<TAB>line<TAB>identifier`） |
| 被测 exe 身份 | `Get-FileHash target\debug\tensorlab.exe -Algorithm SHA256` ⇒ `BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE` |
| 透传点 | `crates\tl-kernel\src\lib.rs:542-580` |
| descriptor 声明样例 | `third_party\runmat\runmat-runtime\src\builtins\math\linalg\ops\cross.rs:100-105` |
| 契约字段 | `docs\architecture.md:201`、`crates\tl-commands\tests\engine_contract.rs:38` |

（本报告不记录自身 sha：自指方程无解。复核者按 `Get-FileHash` + 0x0A 计数自行核算。）

## 8. 映射表形状提案（**只设计，未落地任何代码**）

> 本节为 Leader 20:16 指令的第 3 项。**设计文本，不是实现**；本轮构建冻结（compare 绑在 `BB986306` 上），未编译、未改源码。

### 8.1 先否掉一条路：L8 出口侧建表不可行

L8 侧能拿到的只有 `identifier` + `message` 两个**字符串**。要区分 `cross` 的「类型不支持 / 长度≠3 / 尺寸不匹配」三类原因，只能对 message 做文本匹配（`unsupported input type` / `dimension of length 3` / `same size`）。这是脆弱设计：

- message 是自由文本，改一个措辞映射就静默失效，且**没有编译期保护**；
- identifier 变更会改 `try/catch` 语义（§4.3），属契约面改动，必须在**生成点**一次改对，不应在出口二次加工；
- 一旦 L8 自造 identifier，就与「对齐 MATLAB」口径冲突（§2 已述 TL 只有透传、没有映射表）。

### 8.2 建议形状：上游 descriptor 化 + 派生 ID

| 步 | 动作 | 是否需要 MATLAB 出处 |
|---|---|---|
| ① | `BuiltinErrorDescriptor` 旁边加 `cause: BuiltinErrorCause`（**封闭枚举**），把 `when` 那句自由文本结构化 | 否（实现侧自定） |
| ② | 建目标表 `(fn, cause) → MATLAB identifier` + `source` 字段指到真值文件行号 | **是，每条都要** |
| ③ | identifier 由 `(fn, cause, 目标表)` **派生**，不手写 339 处；表落成数据文件（如 `error_map.toml`）以便机器校验 | — |

`BuiltinErrorCause` 首版取值域（封闭、可扩但要改版本）：`ArityTooFew` `ArityTooMany` `TypeRejected` `SizeMismatch` `DimensionInvalid` `ValueOutOfRange` `ShapeInvalid` `Internal`。

派生表的两条机器校验（缺一不可）：
1. **双向差集为空**：代码里出现的 `(fn,cause)` 集合 ↔ 表里的键集合，两个方向的差集都必须为空（防"表里多一条死项 / 代码里漏一条"）。
2. **出处强制**：每条目标 ID 必须带 `source`（真值文件名 + 行号）；**缺出处的不许命名**，保留现 `RunMat:<fn>:InvalidInput` 并在表里标 `unverified`。这条防"猜 ID"。

### 8.3 兼容与放量

- identifier 变更 = `try/catch` 语义变更 ⇒ 需 version + CHANGELOG（本单**不裁定**升版，见 §4.3）。
- **不建议双报/别名**：`catch` 只能拿到一个 id，双报只会制造歧义。
- 放量分批：**pilot = §1 已实测的 10 个函数族**（`cross` `dot` `bandwidth` `ishermitian` `erf` `gamma` `factorial` `sum` `mtimes` `abs`）；pilot 跑通后按 `enum_invalidinput.txt` 的 339 行分批，每批 20–30 函数、每批先补真值再命名。
- **规模提示（不要低估）**：339 函数 × 平均 2–3 因果 ⇒ 目标表量级 **700–1000 条**，每条都要 MATLAB 出处 ⇒ 这是**按函数分批的真值采集工程**，不是一个 patch。

### 8.4 明确不做的三件

1. 不在 L8 用 message 正则重映射；
2. 不把多原因压成"等价"（违反本单禁令）；
3. 不在补真值前给 ID 起名（哪怕"看起来显然"）。

## 9. 文件编码与指纹（防止 GBK/UTF-16 误读）

| 文件 | bytes | sha256 | 编码（实测） |
|---|---|---|---|
| `.tmp\errid\matlab_truth.txt` | 2,231 | `E5CB6B10529E5168B3BC9E2D5649EA1B477F1070A2EF5F8E40C61FA89BBE6F42` | **UTF-8，无 BOM**（NUL=0，非 ASCII 819 B；819/3=273 整 ⇒ 273 个三字节汉字，**819 为奇数故不可能是 GBK**） |
| `.tmp\errid\tl.out.txt` | 5,316 | `CF073ADEB02D347BD4A22327428DE718F4139AC556E97A15E2142B9155DF716A` | **UTF-16LE 带 BOM**（NUL=2657）——PS 5.1 `>` 重定向的既有坑，**不是 UTF-8** |
| `.tmp\errid\tl.err.txt` | 678 | `C2E02F5A23491F1EC158469F7503FAA7D28F83327A8036B4EA3C3B1A385513BA` | UTF-16LE 带 BOM |
| `.tmp\errid\one.err.txt` | 896 | `2B5B9C407BE840873ABC1F50FC42EE5A4DEFA3A80FD5D082DC25338107D84CAC` | UTF-16LE 带 BOM |
| `.tmp\errid\enum_invalidinput.txt` | 37,023 | `C0A48BC62A6F1690390B14261BC332AA19C49171C3C0F15F2C219D287A9928BC` | UTF-8 带 BOM |
| `.tmp\errid\errid_matlab.m` | 1,882 | `F74F47C47C7F7321E7D9F3BF4B9D7F3A4B52AFE1B2927FB6E2ED1E279C332915` | ASCII 为主（非 ASCII 12 B＝4 个 UTF-8 汉字） |
| `.tmp\errid\errid_tl.m` | 4,053 | `12EA2C9605587E0BBD4CAF6507B617333B36CD90030647F42955B176A0CB78B7` | 纯 ASCII（非 ASCII 0 B） |

**读法提示**：`tl.out.txt` / `tl.err.txt` / `one.err.txt` 三件是 UTF-16LE，用 `Get-Content -Encoding UTF8` 或 GBK 编辑器直读会看到 NUL 交错；**这三件的全部内容已逐字转录进 §1 表与 §4.2 正文**，复核时以报告正文为准，需要原始字节再用 `[System.IO.File]::ReadAllBytes` + UTF-16LE 解码。

`matlab_truth.txt` 的 UTF-8 判定另有一条独立依据：MATLAB R2020a 起 `.m` 与 `fopen` 默认编码为 UTF-8；本机 R2026a 同。


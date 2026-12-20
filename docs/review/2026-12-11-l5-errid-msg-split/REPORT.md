# `TL-L5-ERRID-MSG-SPLIT` 取证报告：identifier 从 message 尾部切出（`rfind`，不是首个）

> 只读取证。**未改任何 `.rs`、未编译、未起 rustc、未写 `target\`、未改 `tests\`。**
> 运行体：冻结锚 `tensorlab-DC88B52C.exe`（`docs\review\2026-12-08-imag-juxt-truth\exe-frozen\`，180,822,528 B / `dc88b52c25492a4b836b6c63b6251340fb2956dc3f26292161a0c00eba443862` / mtime 2026-12-11 05:04:48.775），只喂 `.m`，不触构建产物。
> 本报告所有 `bytes / LF / CR / sha256` 见 `docs\review\2026-12-11-l5-errid-msg-split\raw\` 下同名产物。

## 1. 结论先行

| 项 | 结论 |
|---|---|
| 层 | **`runmat-runtime`（错误→`MException` 物化层）**，不在 parser、不在 VM 执行器、不在 CLI |
| 派生点 | `third_party\runmat\runmat-runtime\src\runtime_error.rs:24-44`（函数 `exception_from_error`） |
| 调用点 | `third_party\runmat\runmat-vm\src\interpreter\dispatch\exceptions.rs:25`（`redirect_exception_to_catch` 内） |
| 切分规则 | **`rfind(": ")`（最后一个 `: `）**，不是首个；无 `: ` 再退到 `rfind(':')`；都没有则 `RunMat:error` |
| Leader 推断 | **方向对、位置错**：是「最后一个」不是「首个」。族 A 的 id 尾是 `shape`（`shape: ` 是**第二个** `: `） |
| 只在何时发生 | 仅当 `error.identifier()` 为 `None`（错误由纯 `String` 构造，如 `format!("cannot convert {v:?} to f64")`）；**有 identifier 的错误完全不切分**（本报告 §3 的两条阳性对照实证） |

## 2. 定层：文件 + 行 + 条件表达式原文

`third_party\runmat\runmat-runtime\src\runtime_error.rs`（本报告引用时未改动）：

```rust
pub fn exception_from_error(error: &RuntimeError) -> runmat_value::MException {   // :24
    if let Some(identifier) = error.identifier() {                                // :25
        return runmat_value::MException::new(identifier.to_string(), error.message().to_string());
    }
    let message = error.message();
    if let Some(index) = message.rfind(": ") {                                    // :29  <-- 切点
        let (identifier, detail) = message.split_at(index);
        return runmat_value::MException::new(
            exception_identifier(identifier),                                     // :32
            detail.trim_start_matches(':').trim().to_string(),                     // :33  <-- 丢弃分隔符
        );
    }
    if let Some(index) = message.rfind(':') {                                     // :36  <-- 无空格兜底
        let (identifier, detail) = message.split_at(index);
        return runmat_value::MException::new(
            exception_identifier(identifier),
            detail.trim_start_matches(':').trim().to_string(),
        );
    }
    runmat_value::MException::new(exception_identifier(""), message.to_string())   // :43  <-- 回落
}
```

配套 `exception_identifier`（`:46-54`）：`trim()` 后为空 ⇒ `format!("{namespace}:error")`（namespace 缺省 `RunMat`），这就是族 B 的 `RunMat:error`。

消息源（族 A/B 的原始串）在 `third_party\runmat\runmat-value\src\array\conversion.rs:94`：

```rust
_ => Err(format!("cannot convert {v:?} to f64")),
```

—— 一个**裸 `String`**，不带 identifier；因此落到 `:25` 的 `else` 分支，被 `:29` 切。这就是「同一缺陷、不同数据 → 不同 identifier」的机制。

## 3. 判别实验（用既有 exe，3 组不同 `: ` 位置 + 2 条阳性对照）

设计：同一表达式 `L ~= L`（`L = logical(mod((1:n)',2))`）。**被抓版本**打印 `e.identifier` / `e.message`；**不抓版本**让错误不经过 catch，stderr 给出**未被切分的原串**，二者对照即可判定切点。

原串（pristine，从 stderr 剥掉 `Error (line N): ` 前缀）与实测 id 长度：

| 格 | n | 原串长度 | 首个 `: ` 位置 | 末个 `: ` 位置 | 实测 id 长度 | id == 首个切片 | id == 末个切片 | 丢弃字节 |
|---|---|---|---|---|---|---|---|---|
| `g2` | 2 | 80 | 47（`data: `） | **62**（`shape: `） | **62** | False | **True** | 2 |
| `g9` | 9 | 101 | 47 | **83** | **83** | False | **True** | 2 |
| `g20` | 20 | 135 | 47 | **116** | **116** | False | **True** | 2 |

- **若按「首个 `: `」切，id 长度三组都应是 47**；实测 62 / 83 / 116 ⇒ 三组全部否决「首个」，全部命中「末个」。**Leader 推断的「首个」这一半被推翻，「按 `: ` 切、分隔符丢失、无则回落」这一半被证实。**
- id 长度是 `: ` 位置的函数：本族单数字 data 时 **`id_len = 56 + 3n`**（n=2/9/20 → 62/83/116，三组全中）。
- 实测 id 原文（`g9`，含空格）：
  `cannot convert LogicalArray(LogicalArray { data: [1, 0, 1, 0, 1, 0, 1, 0, 1], shape`
  实测 msg 原文：`[9, 1] }) to f64`（16 B）。二者之间正好丢掉 `: ` 两个字节。
- 与 Leader 给的 toolbox 锚一致：族 A 83 B / 族 A' 116 B，与 `g9` / `g20` 同值 ——**独立复现，不是转述**。

**阳性对照①（无 `: ` ⇒ 回落）**：`R = true ~= true;` →
`ID=[RunMat:error]`、`MSG=[cannot convert Bool(true) to f64]`（exit 0，catch 内打印）。
证明 `:43` 分支真实存在，且回落时 msg **保留完整原文**（不丢字）。

**阳性对照②（有 identifier ⇒ 完全不切分）**：`R = {'a:b'} + 1;` →
`ID=[RunMat:plus:InvalidInput]`、`MSG=[plus: invalid input: unsupported operand type Cell(CellArray { data: [CharArray(CharArray { data: ['a', ':', 'b'], shape: [1, 3], rows: 1, cols: 3 })], shape: [1, 1], rows: 1, cols: 1 }); expected numeric or logical data]`。
这条 message 内部有 **多处 `: `（含内容里的字面 `':'`）**，但 id 与 msg 都完好 ⇒ 切分**只发生在 identifier 缺失时**。
另一条同型：`R = abs(true) + 1;` → `ID=[RunMat:compatibility:AbsLogicalInputExtension]`，msg 原文完整（含 `abs: ` 前缀）。

> 由此把「故障面」说清：不是「所有错误 id 都被污染」，而是**所有由裸 `String` 构造（无 identifier）的错误**被污染，数量见 §4。

## 4. 影响面（口径写明，给分母）

口径：`*.rs` 全文件扫描，统计**双侧引号内**含 `": "` 的字面量出现次数。这是**上界**（含 JSON、格式串、非错误文案），不是「错误文案条数」。

| 根 | 文件数 | 含命中的文件 | 含 `: ` 的字面量 | 全部引号字面量 |
|---|---|---|---|---|
| `third_party\runmat\runmat-value\src` | 37 | 2 | 9 | 494 |
| `third_party\runmat\runmat-runtime\src` | 1102 | 866 | 16,801 | 156,387 |
| `third_party\runmat\runmat-builtins\src` | 26 | 6 | 31 | 702 |
| `crates` | 37 | 26 | 145 | 2,614 |
| **合计** | **1,202** | **900** | **16,986** | **160,197** |

收紧口径（只统计落在「像错误构造」行上的字面量，行内出现 `err|bail|message|panic|fail`，大小写不敏感）：

| 根 | 文件数 | 命中行 | 这些行上含 `: ` 的字面量 |
|---|---|---|---|
| `runmat-value\src` | 37 | 110 | 8 |
| `runmat-runtime\src` | 1102 | 75,949 | 8,891 |
| `runmat-builtins\src` | 26 | 192 | 21 |
| `crates` | 37 | 522 | 48 |
| **合计** | **1,202** | **76,773** | **8,968** |

`EXPECT_N` / `ACTUAL_N`：`EXPECT_N(files)=1202`、`ACTUAL_N(files)=1202`（全部读到，无缺失）；`EXPECT_N(roots)=4`、`ACTUAL_N(roots)=4`。
**仍未量化**：这 8,968 处里究竟多少是「裸 String → 无 identifier 路径」，需要按 `build_runtime_error(...)` 的实参类型逐个判，属下一单（不在本单范围）。

## 5. 与 `TL-L5-DEBUG-STRING-LEAK` / `-SIBLINGS` 的关系（不合并）

| 维度 | 串泄漏两单 | 本单 |
|---|---|---|
| 表现 | message 里出现调试结构 `LogicalArray { data: […], shape: […] }` | id 装了 message 的前半段，分隔符 `: ` 丢失 |
| 层 | 消息**构造**处（`{v:?}` 直接进格式串） | 消息→`MException` **物化**处（`exception_from_error`） |
| 触发 | 任何调用该转换的脚本 | 仅「无 identifier 的错误」被 `catch` 时 |
| 修法 | 改构造文案（人的可读性） | 给错误带 identifier 或改物化规则（API 契约） |
| 结论 | 同一条错误上可同时出现；**修一个不会带走另一个** | 同左 |

交叉引用结论：**不同源、不同修点、不可合并**；但二者共享同一个「根」——`runmat-value` 的转换错误用裸 `String`（`array/conversion.rs:94`）而不是带 identifier 的语义错误，所以修根（给 identifier）会**同时**改善两者，只是本单的验收判据必须是 id/msg 边界，而不是文案里有没有 `Debug`。

## 6. 未覆盖 / 未验证（不许当已解决）

1. `:36` **裸冒号（`:` 后无空格）分支未触发**：本次能构造的 identifier-less 消息都含 `data: `，最小命中是 `: `；声明 **UNVERIFIED**，不主张该分支行为。
2. 多行 message（含换行）未验：`rfind` 跨行仍成立属推断，未实测。
3. 只验了 `LogicalArray` / `Bool` 两种 `Debug` 形态；`CellArray` / `CharArray` 走的是有 identifier 路径（见阳性对照②），其它自定义类型未验。
4. 影响面 8,968 只是「错误肤色行上的字面量」，**不是**「会被切分的错误数」。
5. MATLAB 侧对照未做：本单是可观测性/契约缺陷，MATLAB 对同类错误的 identifier 取值需另单取真值。

## 7. 复现物

| 文件 | 作用 |
|---|---|
| `g2.m` / `g9.m` / `g20.m` | 被抓版本（打印 `ID=[…]` / `MSG=[…]`） |
| `g2-u.m` / `g9-u.m` / `g20-u.m` | 不抓版本（stderr 给 pristine 原串） |
| `b1.m` | 无 `: ` 回落对照（`true ~= true`） |
| `b4.m` / `c2.m` | 有 identifier 不切分对照 |
| `raw\g*.out.bin` / `raw\g*-u.err.bin` | 原始 stdout / stderr（UTF-8） |
| `raw\VERDICT-SPLIT.tsv` | 上表 §3（`pristineB / first / last / idB / msgB / gapB / eq_first / eq_last`） |
| `raw\EFFECT-SCAN.tsv` | §4 宽口径 |
| `raw\EFFECT-SCAN-ERRISH.tsv` | §4 收紧口径 |

顺带取的旁证（本单无需，但可复用）：一条**解析期**错误在 stderr 的原文是
`Error: Syntax error at position 8: Invalid token: ''' (found: ''')`
——解析期错误**只有 position、没有行号列号**（与 `runmat-parser\src\error.rs:9-24` 的 `Display` 一致），可作为 `TL-L3-CSTYLE-BRACKET-INDEX` 转变门判据的现实依据。

## 8. 被引用 `.rs` 的指纹（R15 / 判据⑬：补证，采于 2026-12-11 06:44:00.283）

路径 + sha256 即可打开逐字找到正文引用的行号。全部为 `ReadAllBytes().Length` 口径。

| 文件（相对 `F:\软件开发\TensorLab`） | bytes | LF | CR | sha256 | mtime |
|---|---|---|---|---|---|
| `third_party\runmat\runmat-runtime\src\runtime_error.rs` | 4,931 | 134 | 0 | `43c815eafd989ce8d492ecac7a1c00ce7962a5a98f9c60c2a5a06d904208ddb0` | 2006-07-24 09:21:28.000 |
| `third_party\runmat\runmat-vm\src\interpreter\dispatch\exceptions.rs` | 1,164 | 36 | 0 | `81fbb4a6157d010b3f697fd63ab06ccfb9f320755816e4cfa1209d9e8f659efb` | 2006-07-24 09:21:28.000 |
| `third_party\runmat\runmat-value\src\array\conversion.rs` | 4,130 | 164 | 0 | `44819c1ff9044c79c0ed57a32ab416cbd8ed42bbe45d786986ef3e29db26fc9f` | 2006-07-24 09:21:28.000 |
| `third_party\runmat\runmat-parser\src\error.rs` | 1,031 | 43 | 0 | `9706077f8cdd772c6ab3b97e3e3db81542186a3cd73cc45aee8b47d6031391e1` | 2006-07-24 09:21:28.000 |

说明：vendored `third_party\runmat` 的 mtime 被统一成 `2006-07-24 09:21:28`（打包时抹平），**mtime 不能当版本判据**，一律以 bytes + sha256 为准。
本单**未修改**以上任何文件；`runmat-parser\src\parser\expr.rs` 在 06:52 因另一单（`TL-L3-CSTYLE-BRACKET-INDEX`）被改，与本单无关，本报告不引用其改后状态。
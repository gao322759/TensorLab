# `store_member` 的 `StoreMember on non-object` 出口图（静态 + 实测）

归属 `TL-L5-FIELD-ASSIGN-AUTOCREATE-R2`（runtime-lead）。全部只读 + 只用冻结 exe 实跑，**未改任何 `.rs`、未跑 cargo、未碰 `target`**。

被测文件：`third_party\runmat\runmat-runtime\src\object\resolve.rs`（`store_member` = `:392-558`；`assign_cell_member` = `runmat-runtime\src\object\cell.rs:274-...`；`Value` 枚举 = `runmat-value\src\value.rs:4-66`，共 33 个变体）。
改前 exe：r12 冻结锚 `tensorlab-B68AA427.exe` **180,812,800 B / `b68aa42703101936808949e2143d5d64b30746312ed30d7edce4b5427c1ec08a` / mtime 2026-12-11 06:35:48.521**。

## §0 摘要（四条，第 4 条是本次新发现）

1. 目标英文串 `StoreMember on non-object` 在 `resolve.rs` 里有 **3 个发射点**：`:536`、`:542`、`:556`（全树另有只读断言 `runmat-vm\tests\plotting.rs:1156`，属测试，不改）。
2. `:536` 只在 `!is_possible_graphics_handle_value(&base)` 为真时可达；`:542` 只在守卫为假（即「疑似句柄」）且 `set` 失败文本命中 `is_invalid_graphics_handle_error` 时可达 ⇒ **两点的到达条件互补**，`Num(5)`/`Int(5)` 只能走 `:542`，`Num(-1)`/`NaN` 只能走 `:536`。
3. `:529` 的 `Value::Num(0.0) if allow_init` **只覆盖标量 0**；数组形态（`[]`、`zeros(0,3)`、`''`、`logical([])`）在 `Value` 层根本不是 `Num`，匹配不到，落到 `:556` ⇒ 空值规则必须改成**数组感知**的臂，否则改后第 3/4 格照旧报错。
4. **第 4 个语义分支（不在 3 出口里）：`Value::Cell` → `:555` → `assign_cell_member`，它今天根本不产生这条消息**。实测 `x={1}; x.a=1` 返回 `ok class=cell numel=1`（静默把元素变成 struct、外表仍是 cell），`x={}; x.a=1` 返回 `ok class=cell numel=0`（静默无操作）；而 MATLAB 真值分别是**报错**（`cell` 模板同串）与 **struct [1 1]**。⇒ 「三处共用 helper」若不含 `:555`，cell 这一族仍会静默成功/静默无操作。

## §1 静态出口表：33 个 `Value` 变体各落哪臂

`store_member` 的 match 臂序（`resolve.rs`）：`:404 Object` → `:474 ClassRef` → `:500 HandleObject` → `:521 Listener` → `:529 Num(0.0) if allow_init` → `:534 Num|Int` → `:548 Struct` → `:555 Cell` → `:556 _`。

| # | Value 变体 | 落点 | 结果 |
|---|---|---|---|
| 1 | `Int(IntValue)` | `:534` | 非负可转 u64 ⇒ `:538` → `:542`；负/溢出 ⇒ `:536` |
| 2 | `Num(f64)` | `:529` 或 `:534` | 恰为 `0.0` 且 `allow_init` ⇒ `:529` **建 struct**；否则 `:534` → 有限非负 ⇒ `:542`，负/NaN/±Inf ⇒ `:536` |
| 3 | `Complex(_,_)` | `:556` | 报错 |
| 4 | `Bool(_)` | `:556` | 报错（含 `false`） |
| 5 | `LogicalArray` | `:556` | 报错（含 `logical([])`，**改前错**，MATLAB 为 struct） |
| 6 | `String(_)` | `:556` | 报错（异族，另单） |
| 7 | `StringArray` | `:556` | 报错 |
| 8 | `CharArray` | `:556` | 报错（含 `''`，**改前错**，MATLAB 为 struct） |
| 9 | `Tensor` | `:556` | 报错（含 `zeros(0,0)`/`zeros(0,3)`，**改前错**；含 `[]`，见 §3 A1） |
| 10 | `SparseTensor` | `:556` | 报错 |
| 11 | `ComplexTensor` | `:556` | 报错 |
| 12 | `Symbolic(_)` | `:556` | 报错 |
| 13 | `SymbolicArray` | `:556` | 报错 |
| 14 | `Cell(CellArray)` | **`:555`** | **不产生该消息**：`assign_cell_member` 恒成功（逐元素转 struct）或返回 shape-mismatch 错误 |
| 15 | `Struct` | `:548` | 成功（唯一正常路径） |
| 16 | `GpuTensor` | `:556` | 报错 |
| 17 | `Object` | `:404` | 属性/动态属性/subsasgn 分支 |
| 18 | `ObjectArray` | `:556` | 报错 |
| 19 | `HandleObject` | `:500` | 转 `setfield` |
| 20 | `Listener` | `:521` | 转 `setfield` |
| 21 | `OutputList` | `:556` | 报错 |
| 22 | `FunctionHandle(_)` | `:556` | 报错 |
| 23 | `ExternalFunctionHandle(_)` | `:556` | 报错 |
| 24 | `MethodFunctionHandle(_)` | `:556` | 报错 |
| 25 | `BoundFunctionHandle{..}` | `:556` | 报错 |
| 26 | `Closure(_)` | `:556` | 报错 |
| 27 | `ClassRef(_)` | `:474` | 静态属性写 |
| 28 | `MException(_)` | `:556` | 报错 |
| 29 | `Future(_)` | `:556` | 报错 |
| 30 | `Task(_)` | `:556` | 报错 |
| 31 | `Pool(_)` | `:556` | 报错 |
| 32 | `Job(_)` | `:556` | 报错 |
| 33 | `Foreign(_)` | `:556` | 报错 |

合计发射目标串的入口 3 个（`:536`/`:542`/`:556`）+ 1 个**应当发射却今天不发射**的分支（`:555` cell）。

## §2 静态可达性证明（不含实测）

- `:536` 的前置：`base` 匹配 `Num|Int` 且 `!is_possible_graphics_handle_value(base)`。该函数（`:637-643`）对 `Num(v)` 要求 `v.is_finite() && v >= 0.0`，对 `Int(i)` 要求 `i.try_to_u64().is_some()`，其余变体恒 `false`（而其余变体已在 `:534` 之前/之后分流，到不了这里）。
- `:542` 的前置：守卫为假（`Num` 非负有限、或 `Int` 非负可转）⇒ 进 `:538 store_graphics_member` → `call_builtin_async("set", …)` → 返回 `Err` 且文本命中 `is_invalid_graphics_handle_error`（`:629-635`：`unsupported or invalid plotting handle` / `invalid plotting handle` / `invalid figure handle` / `invalid axes handle`）。
- `:556` 的前置：不匹配前 8 个臂 ⇒ 覆盖 20+ 变体，含全部数组形态与 char/closure/string/bool。
- 三点**互斥**：`:536` 与 `:542` 由同一守卫的两种取值决定，不可能同时到达；`:556` 要求不匹配 `Num|Int` ⇒ 与另两点互斥。
- **`:555` 的行为缺口是静态的**：`assign_cell_member`（`cell.rs:274-312+`）里没有任何 `mex("StoreMember", …)`，元素 `other => { *other = Value::Struct(st) }`（`:308-312`）是无条件成功路径 ⇒ 只要 base 是 `Cell`（非 shape 冲突），函数必返回 `Ok`。

## §3 实测 A：逐变体探针（r12 锚，静态字段名 `x.a=1`）

脚本 `F:\tl_tmp\fields\emap_tl.m`（2,539 B）。捕获 `raw\emap_r12_tl.out.bin` **1,026 B / `42aba41a8d7ebf9b6bc8a1387b167d1f42e008f507330e388ab3404d0503310b`**；`err` 15 B / `18cecbbf4344b1b50c26b111e85c5bdab97197ca544102d1142a16d06589d8f9`（仅 `[VM 2139.0 ms]`）；exit=0，20.6 s。

```
E1_Num5        id=[RunMat:StoreMember]  msg=[StoreMember on non-object]
E2_NumNeg      id=[RunMat:StoreMember]  msg=[StoreMember on non-object]
E3_NumNaN      id=[RunMat:StoreMember]  msg=[StoreMember on non-object]
E4_Int16_5     id=[RunMat:StoreMember]  msg=[StoreMember on non-object]
E5_Char        id=[RunMat:StoreMember]  msg=[StoreMember on non-object]
E6_Closure     id=[RunMat:StoreMember]  msg=[StoreMember on non-object]
E8_Tensor0x3   id=[RunMat:StoreMember]  msg=[StoreMember on non-object]
E9_Bool        id=[RunMat:StoreMember]  msg=[StoreMember on non-object]
E10_Cell1      ok  class=cell    numel=1        <-- 静默成功（MATLAB 报错）
E11_CellEmpty  ok  class=cell    numel=0        <-- 静默无操作（MATLAB 为 struct）
E12_Struct     ok  class=struct  numel=1
E14_Num0       ok  class=struct  numel=1        <-- 静默成功（MATLAB 报错）
```

**输出同串 ⇒ `:536`/`:542`/`:556` 在 stdout 上不可区分**，这是本单必须承认的观测极限：`E2_NumNeg`（静态必为 `:536`）与 `E1_Num5`（静态必为 `:542`）都打印同一句。故「哪个出口」只能靠 §2 静态推理；要实测须插桩，窗内不做。

## §4 实测 B：空值各形态（r12 锚，静态与动态各一组）＋ MATLAB 真值对照

脚本 `F:\tl_tmp\fields\emptass_tl.m`（1,638 B）。捕获 `raw\emptass_r12_tl.out.bin` **501 B / `e8f1d84f96d9e73458fa424bd7880eaad44c170370d538878f2f2b9ea75fd0e2`**；`err` 13 B / `9f4690b3091b39e3f5144fcdeb68fc5a00e9a834defc9a7c2c30e2b076fa88c0`（`[VM 70.0 ms]`）；exit=0。

| 格 | 表达式 | MATLAB 真值 | TL 改前（r12） | 判 |
|---|---|---|---|---|
| A1 | `x=[]; x.a=1` | struct（`sh2` P1） | **报错** `RunMat:StoreMember` | 改前错 |
| A6 | `x=[]; f='a'; x.(f)=1` | struct（`df1` D1） | **报错**（同串） | 改前错 |
| A5 | `x=zeros(0,3); x.a=1` | struct（`sh2` P3 / `df3` D3） | **报错**（同串） | 改前错 |
| A2 | `x=''; x.a=1` | struct（`sh2` P4） | **报错**（同串） | 改前错 |
| A4 | `x=logical([]); x.a=1` | struct（`lg1` L1：`class=struct [1 1] numel=1 isfield=1 fields=[a]`） | **报错**（同串） | 改前错 |
| A3 | `x={}; x.a=1` | struct（`sh2` P5） | `ok class=cell numel=0`（**静默无操作**） | 改前错 |
| A7 | `x={}; get='a'; x.(g)=1` 动态 | struct | `ok class=cell numel=0` | 改前错 |
| E14 | `x=0; x.a=1` | **报错**（`ta1` T1：`MATLAB:structAssToNonStruct`） | `ok class=struct numel=1` | 改前错（方向相反） |
| L2 | `x=false; x.a=1` | **报错**（`lg1` L2，`类型为 logical`，258 B 捕获 `5d5cb9d3…293ee0`） | 报错（同串，`E9`） | 一致 |

关键推论：**TL 的 `[]` 不是 `Value::Num(0.0)`**（否则 A1/A6 会命中 `:529` 而成功）；它在 `Value` 层是空数组形态，落 `:556`。因此 `:529` 今天**只**由标量 `0`/`0.0` 触发 —— 这正好解释了「`x=0` 静默成功」这条缺陷①，也说明换成数组感知谓词**不会**误伤 `[]`（`[]` 本来就不该走 `Num(0.0)`）。

## §5 `set` 探针：`:542` 的触发源确实存在（可观测）

同一次 `emap_tl.m` 里直接调 builtin：

```
S1_set5      id=[RunMat:set:InvalidArgument] msg=[set: invalid argument: set: unsupported or invalid plotting handle]
S2_setInt16  id=[RunMat:set:InvalidArgument] msg=[set: invalid argument: set: unsupported or invalid plotting handle]
S3_setNeg    id=[RunMat:set:InvalidArgument] msg=[set: invalid argument: set: unsupported or invalid plotting handle]
```

⇒ `set` 对 `5` / `int16(5)` / `-1` 都返回含 `unsupported or invalid plotting handle` 的错误，`is_invalid_graphics_handle_error` 必命中。这证明 `:538→:541→:542` 这条链的**输入侧确实会失败**（`:542` 不是不可达代码）。但注意 `S3_setNeg` 也报同一句：`-1` 实际走不到 `:538`（`S3` 是直接调 builtin，绕过了守卫），所以这条只作「触发源存在」的证据，**不构成 `:536`/`:542` 的区分证据**。

## §6 对 Step A 的直接影响（三条，含一条需要裁决）

1. **三出口共用 helper**（Leader 结论 1）成立且必要：`:536`、`:542`、`:556` 三点都改用同一个生成函数（class 名插值走 `class.rs:116 class_name_for_value`）。
2. **`:529` 必须数组感知**（Leader 结论 2）成立，且额外限定：谓词应为「`allow_init` 且 `numel()==0` 的**任意数组**（`Tensor`/`ComplexTensor`/`SparseTensor`/`CharArray`/`LogicalArray`/`StringArray`/`Cell`）」；**必须排除 `Value::Num(_)` 与 `Bool`**（MATLAB：`x=0`/`x=false` 报错）。`Cell` 的空形态若要纳入，此臂须排在 `:555` 之前。
3. **`:555` cell 分支需要你裁决（我不能自行扩范围）**：把非空 cell 从「静默转 struct」改成「报错同串」，并从「空 cell 静默无操作」改成「建 struct」，是本单 `:534-547` 之外的**行为变更**（成功→报错），且会改变 `Cell` 语义面。若本单不做，报告里必须写成「cell 族仍静默成功」的未修项，不能算作已对齐。

## §7 未覆盖 / 待插桩

- `:536` vs `:542` 的归属只有静态推理；实测需在 `:536`/`:542` 分别插桩（打标记到 stderr）——窗内不做，排 r14 之后单独立项。
- 未取真值的变体：`Complex`（`(1+2i).a=1`）、`SparseTensor`、`GpuTensor`、`ObjectArray`、`Symbolic`；本单只登记不实测。
- `runmat-vm\tests\plotting.rs:1144-1159`（`:1156` 断言 `contains("StoreMember on non-object")`，输入 `bad_axes_handle = 1049575`，走 `:542`）——改 message 必红，须用户批；`:1149` 的 `LoadMember on non-object` 属另一函数，**不在本单**。

# WIRING2-LOC-R5 — 6 个报错格的精确原串（EXPECT_N=6 / ACTUAL_N=6）

- 日期：2026-12-11
- 探针：`.tmp\wiring2\loc23.m`（六格 + 1 重复格 + 20×1 加长格）
- 执行：冻结锚 `docs\review\2026-12-08-imag-juxt-truth\exe-frozen\tensorlab-DC88B52C.exe`，`run ".tmp\wiring2\loc23.m" --timeout-ms 25000`
- 原始输出：`.tmp\wiring2\loc23.stdout.txt`
- 退出码 `exit=0`，尾行 `[VM 8395.0 ms]`（未触发超时）
- 前置预测：`.tmp\wiring2\loc20.prediction.txt`（**先落盘后运行**；其 P1–P6 在本 R5 中逐条对照，见 §6）

## §0 结论先行

1. **EXPECT_N = 6，ACTUAL_N = 6**，**没有第 7 个报错格**。分母不是凑出来的：`~=` 的 5 种操作数形态 + `==` 的 1×1 = 6，与 144 格矩阵的报错桶数字一致。
2. **5 + 1 成立**：`~=` 在 logical 基全部 5 种形态上报错；第 6 格是 `logical 1×1 == logical 1×1`。
3. **`==` 不是"正确"**：`logical 1×1 == logical 1×1` 报 `RunMat:error`。K89 标题「同基 `==` 正确」必须改为「`==` 在 4/5 形态正确，1×1 报 `RunMat:error`」。
4. **分类是 3 + 3，不是 2 + 1 + 3**：3 格 identifier 是 Rust Debug 串（逐字节相同），3 格是 `RunMat:error`。
5. **自我订正**：`WIRING2-LOC-R4.md` §3「其中 **2 处** … Rust Debug 串」不成立，实际 3 格；已在 R4 内按 R8 保留原句 + 追加订正行（见该文件 §3 末）。
6. **一条串被劈成两半、中间恒缺 2 字节 `: `**（实测）；切点为何落在该处、由哪一层代码造成，**本文件不判**，写「待定位到文件+行后由 Leader 裁定」。

## §1 六格原串（逐字节）

探针输出原文（`loc23.stdout.txt`）：

```
C1 id=[cannot convert LogicalArray(LogicalArray { data: [1, 0, 1, 0, 1, 0, 1, 0, 1], shape]
C1 msg=[[9, 1] }) to f64]
C2 id=[cannot convert LogicalArray(LogicalArray { data: [1, 0, 1, 0, 1, 0, 1, 0, 1], shape]
C2 msg=[[3, 3] }) to f64]
C3 id=[cannot convert LogicalArray(LogicalArray { data: [1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0], shape]
C3 msg=[[20, 1] }) to f64]
C4 id=[cannot convert LogicalArray(LogicalArray { data: [1, 0, 1, 0, 1, 0, 1, 0, 1], shape]
C4 msg=[[9, 1] }) to f64]
C5 id=[RunMat:error]
C5 msg=[cannot convert Bool(true) to f64]
C6 id=[RunMat:error]
C6 msg=[cannot convert Bool(true) to f64]
C7 id=[RunMat:error]
C7 msg=[cannot convert Bool(true) to f64]
C8 id=[cannot convert LogicalArray(LogicalArray { data: [1, 0, 1, 0, 1, 0, 1, 0, 1], shape]
C8 msg=[[9, 1] }) to f64]
```

汇总表（`id长`/`msg长` 为 ASCII 字节数，由 `loc23.stdout.txt` 逐行正则抽取后按字节计，探针外测量）：

| # | 基类 | 操作数形态 | 运算符 | identifier 原串 | id长 | message 原串 | msg长 |
|---|---|---|---|---|---|---|---|
| 1 | logical | 9×1 vs 9×1 | `~=` | `cannot convert LogicalArray(LogicalArray { data: [1, 0, 1, 0, 1, 0, 1, 0, 1], shape` | 83 | `[9, 1] }) to f64` | 16 |
| 2 | logical | 3×3 vs 3×3 | `~=` | 与 #1 **逐字节相同** | 83 | `[3, 3] }) to f64` | 16 |
| 3 | logical | 9×1 vs 1×1 | `~=` | 与 #1 **逐字节相同** | 83 | `[9, 1] }) to f64` | 16 |
| 4 | logical | 1×1 vs 9×1 | `~=` | `RunMat:error` | 12 | `cannot convert Bool(true) to f64` | 32 |
| 5 | logical | 1×1 vs 1×1 | `==` | `RunMat:error` | 12 | `cannot convert Bool(true) to f64` | 32 |
| 6 | logical | 1×1 vs 1×1 | `~=` | `RunMat:error` | 12 | `cannot convert Bool(true) to f64` | 32 |

（另：20×1 vs 20×1 `~=` 为 §3 的加长对照格，不在这 6 格内。）

### §1.0 两条口径声明（防止被后人当漏数或当口径不明）

1. **20×1 vs 20×1 `~=` 属「矩阵外探针」**：它不在 144 格矩阵的定义域内（矩阵的 5 种操作数形态不含 20×1），**不计入 6 格、不计入 EXPECT_N、不构成第 7 格**。它唯一用途是证明「identifier 的切点不是固定字节上限」（83 B vs 116 B）。
2. **长度口径 = ASCII 字节数（bytes），同时也就是字符数**：本次涉及的全部字符串**每个字节都 < 0x80**（纯 ASCII，无多字节字符），故 `len(bytes) == len(chars)`，不存在 UTF-8 多字节歧义。计数方法：从 `loc23.stdout.txt` 逐行正则抽取 `^C\d (id|msg)=\[(.*)\]$` 的第 2 组，按 `ASCII` 编码取字节数组求长度；sha256 用同一字节数组计算。
3. 表中 `id长` / `msg长` 两列**不含**我在探针里加的 `C1 id=[` / `]` 前后缀——前缀标签不计入长度。

### §1.1 字符串指纹（同源判据）

| 字符串 | 长度 | sha256 |
|---|---|---|
| #1/#2/#3 id（Debug 串前半） | 83 B | `6410190C81554F7719AFBE8A07B273F395988C9B9E2DEFC2757F46CEDF0B6DA0` |
| #1/#3 同 msg | 16 B | `3957A914C0F76EBAC3FCE5030A13268F73B9F2C69B734D691C70F28FAA71E3E6` |
| #2 msg | 16 B | `49E7331E82DA80184D9F6F6540C287AA9D5DCD15A417A884BD4E1C8A9C1C2535` |
| 20×1 格 id | 116 B | `7BD1FC4C5DB2643D572FB11E198EA859BC4FAF947CF676038F6015AFD82F71F2` |
| 20×1 格 msg | 17 B | `4E957D573AD168FC673325D2FC11E33DF415613CAEF95916D4F4934F601E1662` |
| #4/#5/#6 id | 12 B | `D1DC9C8DFE0BBBFBC875CF84FC336D6AC1A7DA368EB3606F3E3FF7355DA3C1B1` |
| #4/#5/#6 msg | 32 B | `C5127B3005E3B47CC596A5A7C6CB5148262B67EAA87852E6D7FED068A4C5D312` |

#1 与 #8 是同一格重复调用，id/msg 与 #1 完全一致 ⇒ 字符串**不随调用序累积状态**（至少在本探针内）。

## §2 `==` 不是"正确"——K89 标题须改

- `==` 在 `double` / `int16` / `logical` 三基上的 5 种形态：**4 种返回 `logical`（与 MATLAB 一致），`logical 1×1 vs 1×1` 报 `RunMat:error`**。
- 因此「同基 `==` 正确」这句话，在 `logical` 基的 1×1 形态上**为假**。正确表述：「`==` 在 4/5 形态正确，1×1 报错」。
- 这一格与 `~=` 的 1×1 格报**同一条 message**（`cannot convert Bool(true) to f64`）⇒ 两格落在同一条失败路径上，但**本文件不判这条路径属哪层**。

### §2.1 `1×1` 上 `==` 与 `~=` 共用同一失败路径（实测同串）

- #4（1×1 vs 9×1 `~=`）、#5（1×1 vs 1×1 `==`）、#6（1×1 vs 1×1 `~=`）三格的 identifier **都是 `RunMat:error`（12 B，sha `D1DC9C8D…5DA3C1B1`）**，message **逐字节相同**：`cannot convert Bool(true) to f64`（32 B，sha `C5127B30…A4C5D312`）。
- 两条不同的运算符、两种不同的操作数形态，产出的错误串**完全相同**；串的内容指向的是「把 `Bool(true)` 这个**逻辑标量**转成 f64」，与运算符本身无关。⇒ **`==` 与 `~=` 在 1×1 上共用同一失败路径（实测同串支持该表述）**。
- 边界：上述为**同串实测**。「这三格是否应算作同一个缺陷」「该路径属哪一层」——**由 Leader 裁定，本文件不判**。

## §3 截断 / 切分（实测 + 推断，严格分级）

### 3.1 实测（可复算）

1. identifier **止于 token `shape`**：三个含 Debug 串的格都以 `, shape` 结尾，且 `shape` 后无 `:`、无省略号。
2. **id 长度随 data 数组大小变化，不是固定字节上限**：`data` 为 9 元素时 id = **83 B**；为 20 元素时 id = **116 B**（20×1 对照格）。同一探针里我用的同一个 `%s` 打印，20 元素格能打出 116 B ⇒ **83 B 不是我这边截的**，是 identifier 字段自带。
3. **id 尾与 msg 首之间恒缺 2 字节 `: `**：9 元素 `83 + 2 + 16 = 101`；20 元素 `116 + 2 + 17 = 135`。两字段都不含这 2 字节 ⇒ **完整原串无法由两字段补全**，只能给下界（≥101 B / ≥135 B）。**不得写「总长 = X」**。
4. `RunMat:error` 三格的 message 是 `cannot convert Bool(true) to f64`，**其中不含 `: `**。

### 3.2 Leader 推断（未证，按推断记录，不升格为实测）

Leader 06:20 推断：identifier 由 message 按某个分隔符切分派生，切不出则回落 `RunMat:error`。

### 3.3 对「按**首个** `: ` 切」的证伪（本文件实测数据即可推翻）

06:20 的推断原文含一句：「`data: [1, 0, …]` 里只有 `", "`，不是 `": "`」——**这一句不成立**。实测串是
`cannot convert LogicalArray(LogicalArray { data: [1, 0, 1, 0, 1, 0, 1, 0, 1], shape`
其中 `data` 之后**明确存在** `": "`（`d a t a : 空格 [ `）。若按**首个** `: ` 切，id 应止于 `data`，实测止于 `shape` ⇒ **「首个 `: `」这一版被证伪**。

与实测相容的表述只有：「切点在 **`shape` 之后那个 `: `**」，即**最后一个** `: `（在 6 格样本里也就是第 2 个）。但样本点仅 2 个串（9 元素 / 20 元素），**不足以定论"按最后一个 `: ` 切"**，本文件只登记「与实测相容」，不作判据。

> **追加（06:31，判别实验已做，见 §3.5）**：上段的「不足以定论」已被 `loc24.m` 解除——3 个含 4–6 个 `: ` 的格子里，identifier 保留了**除最后一个之外的全部** `: `，止于最后一个关键字之后（`cols`），**不**止于 `shape`。⇒ 「按最后一个 `: ` 切」获实测支持；「在 `shape: ` 处切」被证伪。原句保留（R8）。

### 3.4 不判的部分

谁做的切分、为何漏 2 字节、在哪个 crate/文件/行 —— **不判**。统一写：「待定位到文件+行后由 Leader 裁定」。

### 3.5 判别实验（Leader 06:29 要求；已做，结论进 §3.3 追加段）

探针 `.tmp\wiring2\loc24.m`（预测先落盘 `.tmp\wiring2\loc24.prediction.txt`，mtime `06:30:36`，早于运行 `06:31`），冻结锚，`--timeout-ms 25000`，`exit=0`，`[VM 1103.0 ms]`，输出 `.tmp\wiring2\loc24.stdout.txt`。

设计：造含 **3 个以上 `: `** 的错误文案，看 id 止于哪个 `: ` 前。候选格与结果：

| 格 | 构造 | identifier 原串（实收） | id长 | id 内保留的 `: ` 数 | message |
|---|---|---|---|---|---|
| K4 | `C = {1, 2}; C ~= C` | `cannot convert Cell(CellArray { data: [Num(1.0), Num(2.0)], shape: [1, 2], rows: 1, cols` | 88 B | 3 | `2 }) to f64`（11 B） |
| K5 | `'ab' ~= 'ab'` | `cannot convert CharArray(CharArray { data: ['a', 'b'], shape: [1, 2], rows: 1, cols` | 83 B | 3 | `2 }) to f64`（11 B，与 K4 **同 sha**） |
| K6 | `Q = {struct('a',1)}; Q ~= Q` | `cannot convert Cell(CellArray { data: [Struct(StructValue { fields: {"a": Num(1.0)} })], shape: [1, 1], rows: 1, cols` | 117 B | 5 | `1 }) to f64`（11 B） |
| K7 | `P(9×1) ~= Q2(6×1)` | 与 #1 逐字节相同 | 83 B | 1 | `[9, 1] }) to f64`（16 B） |
| K8 | 对照 `L9 ~= L9` | 与 #1 逐字节相同 | 83 B | 1 | `[9, 1] }) to f64`（16 B） |

**判定**
1. **K4/K5/K6 三格的 id 都止于 `cols`，不是 `shape`**：完整 Debug 串里 `data: ` / `shape: ` / `rows: ` / `cols: ` 四个 `: `，id 保留前 3 个、**恰丢掉最后一个**（`cols` 后的 `: `）。K6 更极端（含 `fields: ` 与 `"a": `，共 6 个），同样只丢最后一个。⇒ **「按最后一个 `: ` 切」成立**；**「在 `shape: ` 处切」被证伪**。加上 §1 的 9 元素（1/2）与 20 元素（1/2）两格，**该规则共 5 格样本、无一反例**（保留数/全文总数：3/4、3/4、5/6、1/2、1/2）。
2. **切分只发生在"无显式 identifier"的错误族**：K1–K3（`S.a = 1` 之类字段赋值）报的是 `RunMat:UndefinedVariable` / `Undefined variable: S`——id 是正常 `RunMat:*`、message 里的 `: ` **原样保留、未被切**。⇒ 切分是「缺省 id 派生」路径的性质，不是所有错误文案的通性。
3. **K1–K3 顺带观测（不作缺陷判据）**：`S.a = 1`、`N.a.b = 1`、`A(1).a = 1` 在 `try` 内均报 `RunMat:UndefinedVariable`（`Undefined variable: S/N/A`），而 `struct('a',1)` 可用（K6 的 Debug 可见 `Struct(StructValue { fields: {...} })`）。
4. **K7 的预测错了，如实记**：我预测 9×1 与 6×1 尺寸不匹配会走另一族文案，实测**照旧走 convert-to-f64**，id/msg 与 K8 逐字节相同（sha 同）。⇒ 尺寸检查不在该转换之前发生。

## §4 id 不稳定：同缺陷不同 id（可见后果）

1. **同一 id 对应两种形态**：#1（9×1 vs 9×1）、#2（3×3 vs 3×3）、#3（9×1 vs 1×1）的 identifier **逐字节相同**（sha `6410190C…`），但三格是不同形态、msg 也不同（`[9, 1]` / `[3, 3]` / `[9, 1]`）。
2. **同一形态不同 data ⇒ 不同 id**：20×1 对照格与 9×1 格同为 `logical ~= logical`，只因 `data` 内容不同，id 长度 83 → 116、sha 由 `6410190C…` 变 `7BD1FC4C…`。
3. 由此产生的**用户可见后果**：`catch e; strcmp(e.identifier, '…')` 对**同一个缺陷**抓不住，抓不抓得住取决于用户数据。这一点对 K89 的影响是「可捕获性」层面的，不是「消息好不好看」层面。
4. 说明：以上是**后果**的实测，不含「这是 L5 出口层问题」之类的归属判断。

## §5 边界与未解释项（原样保留）

1. **未判层**：本文件所有条目不含「属 L2/L5/出口层」之类结论。
2. **未解释**：为什么三格的 identifier 都是同一串、而 `1×1` 两格回落到 `RunMat:error`；为什么恰好漏 2 字节。**保留未解释分支**。
3. **`loc21`/`loc20` 挂起**属工程记录（§6），不作产品结论。

## §6 探针工程记录（诚实登记，不作产品结论）

- `loc20.m`（7 格 + `class/numel` 长度测量 + 字符码 dump）在冻结锚上**外层工具 180 s 超时中止，无 stdout 留存**（本次运行未重定向到文件，这是我的操作失误：长探针必须先重定向）。
- 拆小后 `loc21.m`（E1 单格 + `id1 = e.identifier` 赋值 + `class()/numel()`）**10 s 内无任何输出、`exit=124`**。
- `loc22.m`（E1 单格，**纯 `%s` 打印、无赋值/无 `numel`**）**7.4 s 正常返回**，拿到 id 与 msg 全文。
- `loc23.m`（8 格，纯 `%s` 打印）**8.4 s 正常返回**。
- ⇒ 事实：**纯打印可跑；对 `e.identifier` 做赋值与 `class()/numel()` 的那批构造会挂**。挂点未定位（可能与 `loc12` 同族），**未复现、不下结论**。
- 早前 `loc14.m` 已证 TL 在长循环前会 flush stdout、`--timeout-ms` 对解释执行有效；本次 `loc23` 8.4 s 未触发 25 s 超时，一致。

### §6.1 前置预测对照（`loc20.prediction.txt`，先写后跑）

| 预测 | 结果 |
|---|---|
| P1 七格全部报错 | **成立** |
| P2 `class(e.identifier)` 打印 `char` | **未测**（该构造正是 `loc21` 挂起的那批，未拿到结果） |
| P3 `idlen(E1)=idlen(E2)=idlen(E3)=idlen(E4)`（固定上限） | **不成立**：`idlen` 9 元素 83 B、20 元素 116 B ⇒ 非固定上限，是**止于 token `shape`** |
| P4 Debug 串尾为 `shape`、无冒号、无省略号；9 元素 idlen ≈ 83 | **成立**（实测 83 B） |
| P5 `RunMat:error` 三格 idlen = 13 | **不成立**：实测 **12 B**（`RunMat:error` 12 个字符，我预测时手算成 13） |
| P6 msg 可能比 id 长 / 完整文本可能存活 | **成立且更好**：msg 是**同一条串的后半段**（含 `[n, m] }) to f64`），但中间缺 2 B |

## §7 七元

见同目录 `SEVEN-ELEMENTS-WIRING2-LOC5.txt`。

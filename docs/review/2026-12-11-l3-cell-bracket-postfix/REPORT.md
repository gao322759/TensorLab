# L3 取证单：cell 字面量内元素后紧跟 `[` 被 postfix 索引吞掉——定层报告

任务：`TL-L3-CELL-BRACKET-POSTFIX`（本轮硬边界：**只取证与定层**，不改任何源码、不申请构建窗口）
作者：runtime-lead ｜ 时间窗：2026-12-11 05:24–05:50 ｜ 证据目录：`docs\review\2026-12-11-l3-cell-bracket-postfix\`

---

## 0. 一句话结论

**已定层**：缺口在 L3 解析器 `parse_postfix_with_base` 的 `LBracket` 分支（`expr.rs:225-237`）——该分支**无条件**把 `[` 当 postfix 索引，缺少同函数内 `LBrace` 分支（`:238-242`）那样的「cell 字面量内、与前元素不相邻 ⇒ 开始新元素」保护。
**但取证同时发现根因比任务标题更宽**：`x[2]`（cell 外）同样是「MATLAB 解析期拒绝 / TL 静默接受」，见 §4.3。

---

## 1. 环境与口径（先说怎么量的）

| 项 | 值 |
|---|---|
| TL 新锚 r11 | `exe-frozen\tensorlab-DC88B52C.exe` · 180,822,528 B · `dc88b52c25492a4b836b6c63b6251340fb2956dc3f26292161a0c00eba443862` · mtime 05:04:48.775 |
| TL 旧锚 r10 | `2026-12-09-l2-elfun-inv-inf\exe-frozen\tensorlab-E223E4F4.exe` · 180,822,528 B · `e223e4f4154b69d2abde47d37308ca701d70166a78acfad5222f0c20b67e2396` · mtime 01:45:10.828 |
| MATLAB | `D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe`（`bin\matlab.exe` 亦存在，需提权、不用） |
| TL 调用 | `<exe> run "<case>.m" -TimeoutMs 90000`（默认 30,000 ms 会把成功路径误判 exit=124） |
| MATLAB 调用 | `MATLAB.exe -batch "run('<stage>\<case>.m')"`，源文件暂存到 ASCII 路径 `F:\tl_tmp\cellbr`（CJK 路径不能进 `-batch`） |
| 编码 | 两个工具的输出流均按 **UTF-8** 捕获、UTF-8 落盘（实测按 GBK(936) 解码会得到 `閿欒` 式 mojibake，本轮踩过一次并已改回，注释写在 `RUN-ML.ps1` 头部） |
| 计时行 | TL stderr 的 `[VM n ms]` 是耗时行，**不参与语义判读**；跨 exe 比较时先剥离再比 |

**探针统一形状**（13 组一致）：把语句包在 `try/catch` 里，`catch` 打印 `ERRID=<identifier>` 后再 `rethrow`。这样「错误到底发生在哪一期」变成可观测量：

- 打印了 `ERRID=` ⇒ 是**可捕获的运行期异常**；
- 未打印 `ERRID=` 但进程失败 ⇒ 错误在 `try` 之外抛出 ⇒ **解析期拒绝**（MATLAB 先整体编译再执行）。

---

## 2. 最小复现：13 组，能区分「被吞成索引」vs「正确报错」

### 2.1 三组「判别核心」（必须能分开两种可能）

| # | 源码（第 2 行） | MATLAB R2026a | TL r11 | 判别什么 |
|---|---|---|---|---|
| **b01** | `c = {1[2]};` | exit=1，stdout **0 B**，**无** `ERRID` ⇒ 解析期：`行: 2 列: 9` + `意外的 '['。调用函数或对变量进行索引时，请使用圆括号。` | exit=1，stdout 28 B `ERRID=RunMat:SliceNonTensor`，stderr `Error (line 6): Index exceeds the number of array elements. Index must not exceed 1.` | 两边都失败，但**失败期不同**：MATLAB 在解析期拒绝整个脚本；TL 已把 `1[2]` 编成「对标量索引」并在运行期越界 ⇒ 证明 `[2]` 被当索引吃掉 |
| **b08** | `c = {[1 2][2]};` | exit=1，解析期同上（`列: 11`） | **exit=0**，stdout 17 B = `     1       1` + `2` ⇒ `c` 是 1×1 cell，元素值 **2 = `[1 2]` 的第 2 个元素** | **值级证据**：`[2]` 不是被丢弃，而是被当**索引**求值 |
| **b02** | `c = {1 [2]};`（中间**有**空格） | **exit=0**，1×2 cell（stdout 36 B：`1 2` / `1` / `2`） | exit=1，`ERRID=RunMat:SliceNonTensor` | 空格救不回来 ⇒ `[` 分支**根本不看邻接**（对照 `{` 分支会看） |

### 2.2 全部 13 组与机检判定表

机检表由 `CHECK.ps1` 从 raw 捕获 + 运行器落的 exit 表**计算生成**（不手写）：`raw\VERDICT-r11.tsv`
748 B / LF 14 / CR 0 / `de37e7e92c311ba8a9cc59fa4d184ac4e5352dcb5249493a49f634320041678a`

| case | 源码 | ML exit / kind | TL exit / kind | 判定 |
|---|---|---|---|---|
| b01 | `{1[2]}` | 1 / PARSE | 1 / RUNTIME `RunMat:SliceNonTensor` | TL_RUNTIME_VS_ML_PARSE |
| b02 | `{1 [2]}` | 0 / OK | 1 / RUNTIME `RunMat:SliceNonTensor` | **TL_TOO_STRICT** |
| b03 | `{[1 2][3]}` | 1 / PARSE | 1 / RUNTIME `RunMat:IndexOutOfBounds` | TL_RUNTIME_VS_ML_PARSE |
| b04 | `{1, [2]}` | 0 / OK | 0 / OK | **AGREE_OK**（逗号分隔能隔开） |
| b05 | `{'a'[1]}` | 1 / PARSE | **0 / OK** | **TL_SILENT_ACCEPT** |
| b06 | `{1[2] 3}` | 1 / PARSE | 1 / RUNTIME `RunMat:SliceNonTensor` | TL_RUNTIME_VS_ML_PARSE |
| b07 | `{1[1]}` | 1 / PARSE | **0 / OK** | **TL_SILENT_ACCEPT** |
| b08 | `{[1 2][2]}` | 1 / PARSE | **0 / OK** | **TL_SILENT_ACCEPT** |
| b09 | `{1 {2}}`（对照：花括号间距） | 0 / OK | 0 / OK | **AGREE_OK** |
| b10 | `x=[1 2]; {x[2]}` | 1 / PARSE | **0 / OK** | **TL_SILENT_ACCEPT** |
| b11 | `x=5; {x[1]}` | 1 / PARSE | **0 / OK** | **TL_SILENT_ACCEPT** |
| b12 | `x=[1 2]; y=x[2];`（**cell 外**） | 1 / PARSE | **0 / OK**，stdout `2` | **TL_SILENT_ACCEPT** |
| b13 | `y=(x)[2];`（cell 外，括号基） | 1 / PARSE | **0 / OK**，stdout `2` | **TL_SILENT_ACCEPT** |

机检计数：`AGREE_OK=2`、`TL_RUNTIME_VS_ML_PARSE=3`、`TL_SILENT_ACCEPT=7`、`TL_TOO_STRICT=1`（合计 13）。

### 2.3 原始输出摘录（逐字，UTF-8）

`raw\b01_ml.err.bin`（300 B）：
```
{错误: 文件: F:\tl_tmp\cellbr\b01.m 行: 2 列: 9
 意外的 '['。调用函数或对变量进行索引时，请使用圆括号。否则，请检查不匹配的分隔符。
出错 run (第 100 行)
evalin('caller', strcat(scriptStem, ';'));
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
} 
```
`raw\b01_r11.out.bin`（28 B）/ `raw\b01_r11.err.bin`（98 B）：
```
ERRID=RunMat:SliceNonTensor
```
```
Error (line 6): Index exceeds the number of array elements. Index must not exceed 1.
[VM 29.0 ms]
```
`raw\b07_r11.out.bin`（22 B，静默形态）：
```
double
     1       1
```
`raw\b12_ml.err.bin`（258 B，cell 外同样被拒）：
```
{错误: 文件: F:\tl_tmp\cellbr\b12.m 行: 3 列: 8
 意外的 '['。调用函数或对变量进行索引时，请使用圆括号。
出错 run (第 100 行)
evalin('caller', strcat(scriptStem, ';'));
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
} 
```
`raw\b12_r11.out.bin`（2 B）：`2`

---

## 3. 定层：行号级依据

### 3.1 调用链（按源码顺序）

```
expr.rs:646  fn parse_cell()                 // '{' 在 parse_primary:545 命中后进入
expr.rs:658      row.push(self.parse_cell_expr()?)      // 每个元素
expr.rs:705  fn parse_cell_expr()
expr.rs:708-709  self.in_matrix_expr = true; self.in_cell_expr = true;   // 两个标志置位
expr.rs:710      let expr = self.parse_expr();
                 -> … -> expr.rs:338 parse_postfix
expr.rs:339          let expr = self.parse_primary()?;   // 吃掉字面量 / 标识符（如 `1`、`'a'`、`x`）
expr.rs:340          self.parse_postfix_with_base(expr)
```

### 3.2 判定走哪条分支

`parse_postfix_with_base` 的循环体第一个判断是 `LParen`（`:208`），第二个就是：

```rust
} else if self.consume(&Token::LBracket) {          // expr.rs:225  <-- 命中，无条件
    let start = expr.span().start;
    let mut indices = Vec::new();
    indices.push(self.parse_expr()?);               // :228 解析 `[` 内的索引
    while self.consume(&Token::Comma) { … }         // :229-231
    if !self.consume(&Token::RBracket) { … }        // :232-234
    expr = Expr::Index(Box::new(expr), indices, span);   // :237  <-- 变成「对前元素建索引」
}
```

即：`{1[2]}` 里 `parse_primary` 吃掉 `1` 之后，**`:225` 立即被 `[` 命中**，`2` 成为索引，`1[2]` 整体变成 `Expr::Index(1, [2])`；回到 `parse_cell` 的循环（`:659-691`）时下一个 token 已是 `}`，于是这个 cell 只有**一个**元素 —— 后一个 `[2]` 不复存在。

### 3.3 与相邻分支的不对称（这就是缺口本身）

同一个函数里，`LBrace`（`{`）分支**有**保护，`LBracket`（`[`）分支**没有**：

```rust
} else if self.peek_token() == Some(&Token::LBrace)
    && !(self.in_cell_expr                          // expr.rs:239
        && self.pos > 0
        && !self.tokens_adjacent(self.pos - 1, self.pos))   // :241  cell 内且与前元素不相邻 ⇒ 不当 postfix
{
```
```rust
} else if self.consume(&Token::LBracket) {          // expr.rs:225  无 in_cell_expr、无邻接判定
```

⇒ **判定**：缺的是「cell 字面量内、`[` 与前元素不相邻 ⇒ 应开始一个新元素」这一条保护，与 `{` 分支不对称。

实验佐证与代码一致：
- b02（`{1 [2]}`，有空格）仍被吞 ⇒ 邻接信息在 `[` 分支上**完全没被查**，不只是"查了但判错"；
- b09（`{1 {2}}`，花括号）正常 1×2 ⇒ `{` 分支的保护是**生效的**，可作为阳性对照；
- b04（`{1, [2]}`，逗号）正常 ⇒ 只在新元素已因逗号开始后才不触发 postfix。

### 3.4 明确「未定层」的部分（不猜）

1. **`:225` 是有意支持 C 风格索引，还是误实现？** 代码无注释、`docs\` 下无任何记载（`grep` 方括号索引/postfix 全 docs 命中 0 条），本轮**不裁**。
2. 该缺口在词法层有无份：`tokens_adjacent`（`cursor.rs:12-17`，`&self` 纯读）本身正常，`{` 分支用同一函数能生效 ⇒ 词法层排除，落点在语法层这一条分支。
3. 未做：`[` 后直接 `}`、多行 cell、嵌套 cell `{{1[2]}}` 的边界扩展（本轮只 13 格）。

---

## 4. 影响面

### 4.1 与刚修的 `expr.rs:118-133`（IMAG 并置）是否同源：**不同源**

- **token 不同**：那条守的是 `Token::Plus | Token::Minus`（`:119`）；本条是 `Token::LBracket`（`:225`）。
- **函数不同**：`parse_add_sub`（`:115`）vs `parse_postfix_with_base`（`:206`）。
- **形态不同**：那条**已有** guard（`:118-123` 五个条件，含 `tokens_adjacent`），本轮只是删掉多余前瞻；本条分支**根本没有任何 guard**。
- **实证**（`raw\CROSS-r10-r11.tsv`，776 B / `4b01b5e2bbc55712e6579792529ce55217f1d1fbed1eb45cb9b85ee8663097f1`）：13 格在 r10 与 r11 上 **stdout 逐字节相同（13/13 `out_byte_eq=True`）**，stderr 剥离 `[VM … ms]` 后 **13/13 相同** ⇒ IMAG 那次修正对这族行为**零影响**，本缺口是**既有缺口、非 r11 回归**。
- 附带口径：`err_eq_raw` 13/13 为 False，是毫秒数不同所致，**不得据 err 原始 sha 不等主张回归**（与本轮 `REPORT-R11.md` 同口径）。

### 4.2 与 K85（`[1 2 3]i`）的关系：同一层、同一族、**不宜合并修**

两者都是「L3 解析层把紧随其后的 token 吞进前一个元素」，但被吞的 token 不同类：K85 是虚数后缀 `i`/`2i`/`'i`，本条是 `[`（进而是整个索引表达式）。修法落点也不同（K85 在 `parse_matrix` 的元素切分；本条在 `parse_postfix_with_base` 的 postfix 判定）。建议**并列登记**。

### 4.3 影响面比「cell 内」更宽（本轮的新发现，必须写清）

- **b12** `x = [1 2]; y = x[2];` —— **cell 之外**：MATLAB 解析期拒绝（`行: 3 列: 8`，`意外的 '['`），TL **exit=0 输出 `2`**。
- **b13** `y = (x)[2];` —— 括号基同样：MATLAB 拒绝，TL 输出 `2`。
- **b10/b11** `{x[2]}` / `{x[1]}`（元素是**变量**，非字面量）：MATLAB 仍拒绝，TL 静默接受。

⇒ 定层结论不变（同一条 `:225` 分支），但**「cell 字面量」不是根因的边界**：TL 在**所有**位置接受 `expr[...]` 索引，MATLAB 在**所有**位置拒绝。cell 内只是它最容易被误读成「MATLAB 合法语法」的场合，也是危害最大（静默算错）的场合。

### 4.4 危害分级（按形态）

| 形态 | 例 | MATLAB | TL | 危害 |
|---|---|---|---|---|
| 静默接受 | b05/b07/b08/b10/b11/b12/b13（7 例） | 错误 | exit=0 给出**看似合理**的结果 | **最高**：不报错而算错，脚本带病继续 |
| 该严不严 | b01/b03/b06（3 例） | 解析期错误 | 运行期 `IndexOutOfBounds`/`SliceNonTensor` | 中：至少失败，但错误类别与位置都错（指向运行期而非源码） |
| 过严 | b02（1 例） | 合法 1×2 cell | 运行期错误 | 中高：**合法 MATLAB 脚本跑不了** |
| 一致 | b04/b09（2 例） | OK | OK | — |

---

## 5. 风险与阻塞（给后续修复单的输入，本轮不裁方案）

1. **不能简单写「cell 内 `[` 一律不作 postfix」**：`{x(1)}` 合法、`{x[1]}` 在 MATLAB 也非法，但 `{1 2}` 之后若出现 `x[1]`……真正需要先裁的是 **TL 到底保不保留 `[]` 索引扩展**。保留 ⇒ guard 只能针对「前元素是字面量/与前元素不相邻」；不保留 ⇒ 在 `:225` 直接按 MATLAB 拒绝，影响面会连带 b10–b13 一并改判，属**语言面决策**，不在 L3 单方权限内。
2. **修 guard 会引入新歧义**：`{[1] [2]}`（合法 1×2）与 `{[1][2]}`（MATLAB 非法）必须分开；参照 `{` 分支的 `tokens_adjacent` 判据可做到，但需覆盖「`[` 前是 `}`、`)`、`'`、数字、标识符」五类左邻。
3. **本条与 K85 修法若同期落地，须同批复测**：两者都在同一份 `expr.rs`，且都改变「元素边界」判定，交叉影响只能靠联合回归网（可用本轮 13 格 + IMAG 18 格 + guard 4 格拼一套）。
4. **未观测项**：`[` 后紧跟 `}`、多行 cell、嵌套 cell、`{a{1}[2]}` 组合；跨 exe 只验了 r10/r11 两锚。
5. **阻塞**：无。本轮零源码改动、零构建、未碰 `gaps.md` / K85 / 任何尺子。

---

## 6. 交付物与三元组

| 产物 | 说明 | bytes / LF / CR / sha256 |
|---|---|---|
| `REPORT.md` | 本报告 | 不在此处自记：自身 sha 由同目录 `REPORT-SHA.txt` 承载（活文件记自身 sha 是自指方程 `sha=f(含 sha 的内容)`，一般无解） |
| `RUN-ML.ps1` | MATLAB 跑批（UTF-8 捕获、ASCII 暂存、落 exit 表） | 1,725 / LF 32 / CR 0 / `6bd90cc1dc6e21138ed763997d46f8d4e31cbbab2636e49a7e3e3723a00d1e5f` |
| `RUN-TL.ps1` | TL 跑批（`run <file> -TimeoutMs 90000`、落 exit 表） | 1,496 / LF 27 / CR 0 / `017434426e0c0a71e3d36c8be19623acf6768a73fae33b1b0738c8a31db0a995` |
| `CHECK.ps1` | 判定表 + r10/r11 交叉表生成器（纯 ASCII，无 CJK 字面量） | 4,366 / LF 72 / CR 0 / `057264e4cf2201b048c699ca451a2e35638f32956a7279ddd125aab2ba5a8282` |
| `GEN-VERDICT.ps1` | 早期版本（已被 `CHECK.ps1` 取代，保留以示过程；其分类靠文本猜测、已被废弃） | 2,200 / `bb4ddf6ac879c565ea8b759bc37f06662f069b71b85aead03e725cbe2ca9d08b` |
| `cases\b01..b13.m` | 13 组探针（统一 `try/catch` + `ERRID`） | 100–129 B/件，逐件 sha 见 §6 附表 |
| `raw\` | 83 件捕获：`*_ml.out/err.bin`、`*_r10.*`、`*_r11.*`、`EXITS-ml.tsv`、`EXITS-r10.tsv`、`EXITS-r11.tsv`、`VERDICT-r11.tsv`、`CROSS-r10-r11.tsv` | 合计 6,267 B |
| `raw\VERDICT-r11.tsv` | 13 行判定（机检生成） | 748 B / LF 14 / CR 0 / `de37e7e92c311ba8a9cc59fa4d184ac4e5352dcb5249493a49f634320041678a` |
| `raw\CROSS-r10-r11.tsv` | r10 vs r11 逐件逐字节 + 剥离 `[VM]` 后 stderr 比对 | 776 B / LF 14 / CR 0 / `4b01b5e2bbc55712e6579792529ce55217f1d1fbed1eb45cb9b85ee8663097f1` |

探针逐件 sha256（`cases\`）：

```
b01 100 1be50663328ebf66f206e43d0a9211f4c9b5bb390b0e5165b00f6798cb2e0607
b02 129 8733046222eef10d12ed02a7931546eda1148b628a6daafb59e78b9c99e0d238
b03 104 7e634b278836a2163723598741f94973c13046e2c82ba0dcd4069d1d30c1fba1
b04 116 01d50161573b7a7a8f9a74211d2602c475ce712d1e6b7e8b99652b29dde73221
b05 102 d953712a933d40a65fd5fbe6daffeabbfd47620efece947fc9487606468f368c
b06 102 2b5d2f3e5cae6114c424bf930d4acc86ab93ebdaf818ebcd737718ffe95b34e6
b07 121 563fb8571ef86723ab2ff12a18db31d3da6363044d393d42931eb126712282fc
b08 118 d919eadc80aa61797fcd707e063cc98a1ea206aa5b1a54495ee93d177b96a4d4
b09 118 b8d6e88d0e487143b980da53c0636a04279e604396529d7324fc06c3a2cfd1e6
b10 127 dae696db5f5de728efd4fd4d2e23a403315a660c918e68c7c6a46cc4770f6139
b11 123 eb9b4e6ab436a53efeac59510442c3a439d8359539b7a2609858874f4d428420
b12 105 44cfef05fce3d35b6deb0b24aaabe43ea7fa72660333a63e1a74f90705596115
b13 107 e355b4b09f091eac3d875350ef69b01cdd00f4cc051da269ad00213c05ccbaa0
```

复跑方式（任一台机器）：
```
powershell -NoProfile -ExecutionPolicy Bypass -File RUN-ML.ps1 -CaseDir cases -RawDir raw -MatlabExe "<matlab win64 path>" -Stage F:\tl_tmp\cellbr
powershell -NoProfile -ExecutionPolicy Bypass -File RUN-TL.ps1 -CaseDir cases -RawDir raw -Exe "<r11 exe>" -Tag r11
powershell -NoProfile -ExecutionPolicy Bypass -File RUN-TL.ps1 -CaseDir cases -RawDir raw -Exe "<r10 exe>" -Tag r10
powershell -NoProfile -ExecutionPolicy Bypass -File CHECK.ps1 -RawDir raw -Tag r11 -BaseTag r10
```

---

## 7. 四段结论

### 交付物
- `docs\review\2026-12-11-l3-cell-bracket-postfix\REPORT.md`（本文件）+ 13 组探针 + 83 件原始捕获 + 两张**机检生成**的表（`VERDICT-r11.tsv` / `CROSS-r10-r11.tsv`）+ 三个跑批/校验脚本。
- 定层结论：`runmat-parser\src\parser\expr.rs:225-237`（`parse_postfix_with_base` 的 `LBracket` 分支）缺「cell 内不相邻 ⇒ 新元素」保护，与 `:238-242` 的 `LBrace` 分支不对称。

### 证据
- 13 格三方（MATLAB R2026a / r11 / r10）真跑：`AGREE_OK=2、TL_RUNTIME_VS_ML_PARSE=3、TL_SILENT_ACCEPT=7、TL_TOO_STRICT=1`。
- 判别性三例：b01（失败期不同：ML 解析期无 `ERRID` vs TL 运行期 `ERRID=RunMat:SliceNonTensor`）、b08（TL 输出 `2` = `[1 2]` 第 2 元素，值级证明是索引）、b02（有空格仍被吞 ⇒ 分支不看邻接）。
- 非回归 + 非同源：r10 vs r11 13/13 stdout 逐字节相同、stderr 剥离 `[VM]` 后 13/13 相同。
- 阳性对照：b09 `{1 {2}}` 正常 ⇒ `{` 分支保护生效，排除「整个 cell 解析坏了」。

### 风险与阻塞
- 根因**大于**任务标题：`x[2]`、`(x)[2]`（cell 外）同样「ML 拒绝 / TL 静默接受」，b10–b13 共 7 例静默。是否保留 `[]` 索引扩展属语言面决策，需 Leader/platform 裁，L3 不单方定。
- 修复必与 K85 联合复测（同文件、同「元素边界」类判定）；且需先解决 `{[1] [2]}` 与 `{[1][2]}` 的歧义。
- 未观察：`[` 后紧跟 `}`、多行/嵌套 cell、`{a{1}[2]}`。
- 无阻塞项：零改码、零构建、未碰 `gaps.md`/K85/尺子。

### 结论
**GO-WITH-RISK** — 取证与定层双达标（13 格三方证据齐、机检表可复算、缺口落在 `expr.rs:225-237` 且与 IMAG 修正非同源）；风险在于该缺口的真实边界不止 cell 内、其取舍（是否保留 `[]` 索引）超出 L3 权限，故不宜直接进入修复窗口，应先裁语言口径。

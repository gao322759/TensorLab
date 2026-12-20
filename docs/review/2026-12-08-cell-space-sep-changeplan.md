# TL-L3-CELL-SPACE-SEP · 改点清单（第一步交付：只定改点，未改代码、未起构建）

时间：2026-12-08 03:2x · 执行人：runtime-lead · 构建状态：**零构建**（K2 占用窗口，本单排队）
MATLAB 真值：`@MATLAB_VER 26.1.0.3203278 (R2026a)`，一次批处理 10 s、exit=0
预检材料：`docs\review\2026-12-08-cell-space-sep-precheck\`（`s1…s12.m` + `matlab_precheck_run.m` + `matlab_precheck.out.txt`/`.err.txt`）

## 1. 先补真值：12 格 MATLAB 实测（设计判据，不靠推断）

| 用例 | 输入 | MATLAB 实测 |
|---|---|---|
| s1 | `p = {1 2}` | `size=1 2 numel=2`，`e1=1 e2=2` |
| s2 | `p = {1 2 3}` | `size=1 3 numel=3` |
| s3 | `p = {1 2⏎3 4}` | `size=2 2 numel=4` |
| s4 | `p = {'a' 'b'}` | `size=1 2 numel=2`，`e1=a e2=b` |
| s5 | `p = {1 {2 3}}` | 外层 `size=1 2`，`inner_size=1 2` ⇒ **内层 `{2 3}` 是一个元素，不展平** |
| s6 | `p = {1 2, 3}` | `size=1 3` ⇒ 空格与逗号**等价** |
| s7 | `p = {1 2; 3}` | **报错** `要串联的数组的维度不一致。` `id=MATLAB:catenate:dimensionMismatch` |
| s8 | `p = {1 -2}` | `size=1 2`，`e1=1 e2=-2` ⇒ **`-2` 是新元素（一元负号），不是 `1-2`** |
| s9 | `p = {1 +2}` | `size=1 2` |
| s10 | `p = {1:3}` | `size=1 1 numel=1`，`e1_class=double e1_size=1 3` ⇒ **冒号在元素内结合，不能当新元素起点** |
| s11 | `p = {1, 2⏎3, 4}` | `size=2 2` |
| s12 | `p = {{1} {2}}` | `size=1 2` |

## 2. 现状代码（改动落点）

文件只有一个：`third_party\runmat\runmat-parser\src\parser\expr.rs`
（`crates\tl-parser` 里 `CellLit` 只有 AST 定义、**无构造点**，真实解析走 vendored runmat-parser，所以 L3 改动只此一处）

**`parse_cell`（:645-671）现状**：

```rust
loop {
    skip_newlines();
    if peek == RBrace { break }
    let mut row = Vec::new();
    row.push(self.parse_expr()?);              // :657
    while self.consume(&Token::Comma) {        // :658  ← 只认逗号
        row.push(self.parse_expr()?);          // :659
    }
    rows.push(row);                            // :661
    if consume(Semicolon) || consume(Newline) { skip_newlines(); continue } else { break }
}
```
失败链：`{1 2}` → `parse_expr` 吃掉 `1` → 逗号循环不进 → `rows=[[1]]` → 既非 `;` 也非换行 ⇒ `break` → 返回 `Cell` → 上层 consume `RBrace` 失败于 `2` ⇒ `expected '}' to close cell literal (found: '2')`（实测 @pos7）。

**可复用的现成机制**：`parse_matrix`（:583-635）已实现同一语义——元素之间靠 `match peek_token()` 的"可起元素"集合继续吃（:601-623），`-`/`+` 的"空格在前、紧贴在后 ⇒ 一元新元素"由 `parse_add_sub`（:118-143）里的 `in_matrix_expr` + `tokens_adjacent` 启发式处理。

## 3. 改点清单（2 个改点 + 1 个新增私有函数，都在同一文件）

### 改点 1（核心）：`expr.rs:656-661` 元素分隔循环
把"只认逗号"扩成"逗号 **或** 可并置元素起点"：

```rust
loop {
    if self.consume(&Token::Comma) { row.push(self.parse_cell_expr()?); continue }
    match self.peek_token() {
        Some(Token::Ident | Token::Integer | Token::RadixInteger | Token::Float | Token::Str
           | Token::LParen | Token::LBracket | Token::LBrace | Token::At
           | Token::Plus | Token::Minus | Token::True | Token::False) => {
            row.push(self.parse_cell_expr()?);
        }
        _ => break,
    }
}
```
- **不含 `Token::Colon`**：`{1:3}` 必须仍是 1×1（s10）。冒号会被 `parse_expr` 在元素内部吃掉。
- **含 `Token::LBrace`**：`{1 {2 3}}` 走 `parse_expr → parse_cell` 递归，得到**单个**元素（s5），不展平。

### 改点 2（必需配套）：新增 `parse_cell_expr()`，与 `parse_matrix_expr`（:637-643）同形
```rust
fn parse_cell_expr(&mut self) -> Result<Expr, SyntaxError> {
    let prior = self.in_matrix_expr;
    self.in_matrix_expr = true;
    let expr = self.parse_expr();
    self.in_matrix_expr = prior;
    expr
}
```
**为什么不能省**：`parse_cell` 现在不置 `in_matrix_expr`，所以 `{1 -2}` 里的 `-` 会被 `parse_add_sub` 当**二元**减法 ⇒ 得到 `1-2 = -1` 的**单元素** cell，与 s8（MATLAB 1×2、`e2=-2`）不符。置标志后，`parse_add_sub:118-143` 的既有启发式自动生效——**`parse_add_sub` 本身零改动**。

### 明确不改
- `tokens_adjacent` / `parse_add_sub` 的邻接启发式：**复用，不改一行**。
- 行不等长校验：`runmat-hir/src/lowering/ctx.rs:224-240` `validate_rectangular_aggregate("cell", rows)` 已存在（错误 `cell literal rows must have consistent column counts`，identifier `IDENT_AGGREGATE_SHAPE_MISMATCH`）⇒ `{1 2; 3}` **不会**因本次改动被放行。

## 4. 风险与判据

| # | 风险 | 判据/处置 |
|---|---|---|
| R1 | `{1 2; 3}` 行不等长被误放行 | **不走同一分支**：改点 1 只决定"同一行内还有几个元素"，行列形状校验在 HIR lowering（ctx.rs:224-240）。改后应仍报错，只是文本为 `cell literal rows must have consistent column counts`（MATLAB 是 `要串联的数组的维度不一致` / `MATLAB:catenate:dimensionMismatch`）⇒ **语义一致、文本不同，登记不改** |
| R2 | 把 `Colon` 放进起点集合，`{1:3}` 变 1×2 | 硬性排除 Colon；改后必须复测 s10 = `1 1` 且 `e1_size=1 3` |
| R3 | `+`/`-` 起点判断错误，`{1 -2}` 变单元素 | 靠 `in_matrix_expr`+`tokens_adjacent` 既有逻辑；改后复测 s8/s9 |
| R4 | 嵌套 `{1 {2 3}}` 被展平 | 由递归 + 元素粒度保证；复测 s5 外层 `1 2`、内层 `1 2` |
| R5 | 逗号/分号/换行/混用回归 | 强制重跑 27 格里的 13 例：`m01_nl_lf/crlf`、`m02_semi_lf/crlf`、`m03_mix_lf`、`m04_blank_lf`、`m05_multispace_lf`、`m06_tab_lf`、`k01/k02`、`n01/n02`、`i01_lf/crlf`、`c01_comma_lf/crlf`、`c03_str_lf/crlf`、`c05/c06`，逐格与 MATLAB 对比 |
| R6 | 空白信息粒度不足：`{1 - 2}`（两侧空格）MATLAB 行为**未测** | 已登记为**待证**，不猜。若实现依赖 `tokens_adjacent`，`{1 - 2}` 会按二元减法解析（-1）；改前先补这一格 MATLAB 真值再定 |

## 5. 影响面与构建

- 改动文件：**1 个**（`third_party\runmat\runmat-parser\src\parser\expr.rs`）；改点数：**2 处 + 1 个新私有函数**。不改 AST、不改 HIR/VM、不改 `tl-types` 载荷。
- 由于 `third_party\runmat` **不是 workspace 成员**，改后必须整仓重编（历史 24–30 min），**本单不自起构建**，等 numeric 的 K2 编完、Leader 发令。
- 构建时按令每 5–8 分钟报可核进度（CPU 增量 / `.rcgu.o` mtime），构建中不取 target 指纹。

## 6. 补测（Leader 裁决 1：R6 不得只测一格，补成 6+2 格）——**已测完**

材料：本目录 `t1/t3/t4/t5/t6/t7`（`matlab_addsub_run.m` → `matlab_addsub.out.txt`）、`t8/t9`（`matlab_imag_run.m` → `matlab_imag.out.txt`）；TL 侧 `u1_tl_mat_imag.m` / `u2_tl_cell_space.m` 用固化副本实跑。

| 格 | 输入 | MATLAB 实测 | 与 `tokens_adjacent` 启发式 |
|---|---|---|---|
| t1 | `{1-2}` | `size=1 1`，`e1 val=-1` | 二元减法 ✔ |
| t5 | `{a -b}`（a=1,b=2） | `size=1 2`，`e1=1` `e2=-2` | 空格在前、`-` 紧跟操作数 ⇒ 新元素 ✔ |
| t3 | `{1 - 2}`（**R6**） | **`size=1 1`，`val=-1`** ⇒ **两侧空格仍是二元减法** | 空格在两侧 ⇒ `tokens_adjacent(op,rhs)=false` ⇒ 不 break ⇒ 二元 ✔ |
| t4 | `{1 -2 3}` | `size=1 3`，`1 / -2 / 3` | 混合长度下 `-2` 仍是独立元素 ✔ |
| t6 | `{a - b}` | `size=1 1`，`val=-1` | 二元 ✔ |
| t7 | `{a-b}` | `size=1 1`，`val=-1` | 二元 ✔ |
| t8 | `{1 -2i}` | **`size=1 2`**，`e1=1` `e2=0-2i` | **✘ 与启发式相反**（见 R7） |
| t9 | `[1 -2i]`（矩阵侧对照） | **`mat_size=1 2`**，`m11=1` `m12=0-2i` | 同上 |

**R6 结论**：`{1 - 2}` 是 **1×1 `-1`**，不是 1×2。⇒ 判据不是"两侧空白都允许并置"，而是**"运算符前有空白、运算符与操作数紧贴 ⇒ 新元素"**。这条与 `parse_add_sub:118-122` 的 `!tokens_adjacent(pos-1,pos) && tokens_adjacent(pos,pos+1)` **逐字对应**，C 方案（新增 `parse_cell_expr()` 置 `in_matrix_expr`、复用既有启发式）**方向成立且被这 6 格实证**，不需要自己再写空白判定。

### 新增风险 R7（实测暴露，**先报不改**）
`-2i` 是例外：`parse_add_sub:124-142` 有 `rhs_is_imag_literal` 判断，命中时**故意不 break**（当二元减法），于是：
- TL 现状 `[1 -2i]` → `1×1`、`numel=1`（`u1_tl_mat_imag.m` 实跑：stdout `1 1` / `1`，exit=0）
- MATLAB `[1 -2i]` → `1×2`，`m12 = 0-2i`；`{1 -2i}` 同样是 `1×2`

⇒ 这是**矩阵侧早已存在**的偏差（不是本单引入）；若 cell 复用同一启发式，`{1 -2i}` 会继承为 1×1。**本单不修**（改它等于改矩阵行为，超 L3-cell 范围），登记为独立问题 `TL-L3-IMAG-JUXTAPOSITION` 备用；本单交付后 `{1 -2i}` 与 `[1 -2i]` 行为**一致**（都 1×1），一致性保留。

## 7. 待 Leader 裁的两点

1. **R7（新）**：`-2i` 并置要不要在本单顺手修？我建议**不修**、另立单——理由：修它必然改 `[1 -2i]` 的矩阵语义，属矩阵侧缺陷，本单验收标准里没有这一项。
2. **错误文本差异**：Leader 已裁 **不改**。登记依据（两侧原文）：
   - TL：`cell literal rows must have consistent column counts`（identifier `IDENT_AGGREGATE_SHAPE_MISMATCH`，`runmat-hir/src/lowering/ctx.rs:224-240`）
   - MATLAB：`要串联的数组的维度不一致。`，`id = MATLAB:catenate:dimensionMismatch`
   - 判定：**行为一致（都报错）、仅文案不同 ⇒ C 类，登记不修**。
3. `{1:3}` 判据补充（Leader 要求写进报告而非只写在代码里）：**起点集合不含 `Token::Colon`**，因为 MATLAB 实测 `{1:3}` = 1×1、内含 1×3 double，冒号必须在元素内部结合；若把 Colon 当起点会得到 1×2，属回归。

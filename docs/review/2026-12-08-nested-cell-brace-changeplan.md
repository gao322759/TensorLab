# TL-L3-NESTED-CELL-BRACE 改点清单 + 真值（源码已改，未编译）

时间：2026-12-08 05:47 · 执行人：runtime-lead · 状态：**等构建窗口（numeric 占着 cargo test）**

## 0. 执行缺口（如实登记）

上一单我采了 `expr.rs` 改前三元组，但这次没采 `mod.rs` 改前三元组 ⇒ `mod.rs` 只有改后值，改前无凭。**不拿"没有变化"当替代证据**，标为缺口。

## 1. `{a{1}}` 真值（决定判据的一格）

驱动 `matlab_nested_brace_truth_run.m`，`matlab_exit=0`，elapsed=8.1 s，`@MATLAB_VER 26.1.0.3203278 (R2026a)`。
每格独立 `.m` 文件、由驱动 `run()` 逐个调用——因为 **MATLAB 先整脚本解析，一格语法错会杀掉整批**（第一次尝试就整批失败，`m_improper_grouping`）。

| # | 格 | MATLAB R2026a 原文 | TL `3EFAC5A2…` 原文 | 关系 |
|---|---|---|---|---|
| n1 | `a=1; p={a{1}}`（无空格） | `@ERR 类型为 double 的变量不支持使用花括号进行索引。 \| id=MATLAB:cellRefFromNonCell` | `Error (line 3): Cell indexing on non-cell` | 行为一致、文案不同（C 类） |
| n1b | `a={7}; p={a{1}}`（无空格） | `size=1 1 numel=1`；`e1 class=double`；`e1 val=7` | 完全相同 | 一致 |
| n2 | `p={1, {2 3}}` | `size=1 2 numel=2`；`inner_size=1 2` | 完全相同 | 一致 |
| n3 | `p={1{2 3}}`（全无空格） | `@ERR 意外的 '{'。… id=MATLAB:m_improper_grouping` | `Syntax error at position 53: expected '}' (found: '3')` | 行为一致、文案不同 |
| n4 | `s={1 2}; s{1}` | `v=1` | `v=1` | 一致 |

### 判据（由 MATLAB 定，不由改法定）

**空白邻接，混合判据**：
- **紧贴**元素的 `{` ⇒ 一律按 **postfix brace-index** 处理（哪怕对象是 double 而运行期报错、哪怕是字面量而语法错）；
- **有空白**的 `{` ⇒ 一律**开新元素**。

**不是**"字面量内一律开新元素"。这条判据与 `tokens_adjacent`（`cursor.rs:12`，判 `a.end == b.position`）同族，与 `parse_add_sub` 的 `!adjacent(pos-1,pos)` 用法一致。

### 缺陷被精确化为什么

TL 在 cell 元素内**忽略空白、一律把 `{` 当索引**：
- `{1 {2 3}}` → 等价 `1{2 3}` → 报 `expected '}' (found: '3')`
- `{{1} {2}}` → 等价 `{1}{2}` → `Cell index out of bounds`
- 其余 5 格与 MATLAB 已经一致 ⇒ 只差"空白"这一个判据。

## 2. 改点（3 处；`parse_add_sub` 零改动、错误文本零改动）

1. `third_party\runmat\runmat-parser\src\parser\mod.rs`
   - `:20-31` `struct Parser` 增字段 `in_cell_expr: bool`（字段注释内钉上面 5 格真值）；
   - `:80` 一带 `Parser { … }` 初始化 `in_cell_expr: false`。
2. `third_party\runmat\runmat-parser\src\parser\expr.rs` postfix `LBrace` 分支（原 `:248`）
   - 由 `} else if self.consume(&Token::LBrace) {` 改为先 `peek` 再判闸：
     ```rust
     } else if self.peek_token() == Some(&Token::LBrace)
         && !(self.in_cell_expr
             && self.pos > 0
             && !self.tokens_adjacent(self.pos - 1, self.pos))
     {
         self.consume(&Token::LBrace);
     ```
   - 不满足闸 ⇒ 落到既有 `else { break; }`（`:336-338`）⇒ 返回元素表达式 ⇒ 元素循环（`:656-691`）按"并置新元素"接住。
3. 同一文件两个作用域函数：
   - `parse_cell_expr`：置 `in_cell_expr = true`，退出时恢复（同时保存/恢复 `in_matrix_expr`，行为不变）；
   - `parse_matrix_expr`：**置 `in_cell_expr = false`**，退出恢复。理由：矩阵有自己的元素分隔，且 MATLAB 不接受 `[1 {2}]`；不清这个标志会让新规则漏进"cell 里嵌套的矩阵"子解析。**矩阵行为一个字不动。**

## 3. 三元组

| 文件 | 改前 | 改后 |
|---|---|---|
| `runmat-parser\src\parser\expr.rs` | `986EEDBBE8FA9528DEE1FEB606403045210736DE312C2FA2D33F8C5A3F10FE7C` / 31,602 B / 779 行（0x0A+1） | **`A639DBB0CA50C54A11D970D80ABAF0A18038BA2CB83A85DCF25B7EA4162BBD6D` / 32,295 B / 793 行（0x0A+1）** |
| `runmat-parser\src\parser\mod.rs` | **未采（缺口）** | **`F924C932923317965B7CB821331579EDBC37BDC554BF471E60A30FED601DF650` / 5,205 B / 160 行（0x0A+1）** |

两文件 `cr_count=0`（纯 LF）；mtime `05:47:51` / `05:47:37`。
`edit_file` 回执：`expr.rs` 2 次 `1 replacement(s)`、`mod.rs` 2 次 `1 replacement(s)`（各自 old_string 唯一匹配）。

## 4. 编完要跑的（测例目录 `docs\review\2026-12-08-cell-nested-brace-precheck\`）

**正向（应为 MATLAB 真值）**
- `{1 {2 3}}` → 1×2，inner 1×2
- `{{1} {2}}` → 1×2
- `{a {1}}`（a=1）→ 1×2（e1 double / e2 cell）
- `{1, {2 3}}` → 1×2（**必须仍通过**）

**硬性反证（不得被改坏）**
- `{1}{2}`、`s={1 2}; s{1}`（合法 postfix 索引）
- `a=1; {a{1}}` → 仍报错；`a={7}; {a{1}}` → 仍 1×1 val=7
- `{1{2 3}}` → 仍语法错（文案不改）
- 上单 4 格：`[1 -2i]`、`[1 -2]`、`{1 -2}`、`{1 - 2}`

**回归**：沿用冻结尺子 `19EA6BAA…E9D20` 的 23 格，判据一格不放宽（`verify_after.ps1 -HeaderOnly` 亦须仍可跑通表头）。
**验收分母**：正向 4 + 反证 8 + 回归 23 = 35 格逐格给出 exit/stdout。

## 5. 未做

- 未起任何构建（`cargo build` / `cargo test` 均未跑，窗口属 numeric）。
- 未跑第二个 MATLAB 实例。
- 未改任何测试期望、未新增 `#[ignore]`。

# `expr.rs:124-142` 手术记录（删前瞻、留无条件 `break;`）

时间：2026-12-11 03:13:50.489（落盘）
授权：Leader 03:12:03「认 −18 行这个形状」，但要求**删前先证**（逐句副作用清单 / 快照 / 警告增量 = 0 / 只落这一段）。

---

## 1. 改前 / 改后（`third_party\runmat\runmat-parser\src\parser\expr.rs`）

| | bytes | LF | CR | sha256 | mtime |
|---|---|---|---|---|---|
| 改前 | 32,295 | 792 | 0 | `a639dbb0ca50c54a11d970d80abaf0a18038ba2cb83a85dcf25b7ea4162bbd6d` | 2026-12-08 05:47:51.632 |
| 改后 | 32,101 | 782 | 0 | `a5dc9c5986e755d225e1a525daf8b2d28c25ce41ba012569d8b036eeba569700` | 2026-12-11 03:13:50.489 |

净 **−194 B / −10 行**。

## 2. 只落这一段（可机检）

| 检验 | 值 |
|---|---|
| 旧块在全文的**唯一**匹配次数（`Regex.Escape` 全文匹配） | `OLD_BLOCK_HITS=1`（≠1 则脚本直接 abort、不写文件） |
| 首个差异行（1-based） | `FIRST_DIFF_LINE=124` |
| 尾部逐行相同行数 | `TAIL_IDENTICAL_LINES=651` |
| 旧段行数 → 新段行数 | 19 → 9 |
| 快照与改前源文件 sha 相等 | `SNAPSHOT_EQ_SRC=True` |

快照（判据⑰：删除先落快照，可按 sha 回取）：
`docs\review\2026-12-08-imag-juxt-truth\snapshots\expr.rs.a639dbb0.pre-r11.rs`
32,295 B / `a639dbb0ca50c54a11d970d80abaf0a18038ba2cb83a85dcf25b7ea4162bbd6d`。

## 3. `:124-139` 逐句副作用清单（**删前逐条核**）

| 行 | 语句 | 触碰对象 | 是否写 / 有副作用 |
|---|---|---|---|
| 124 | `let rhs_index = self.pos + 1;` | `self.pos`（读） | 否，纯算术 |
| 125-129 | `let rhs_is_imag_literal = self.tokens.get(rhs_index).map(|info| matches!(info.token, Integer\|Float)).unwrap_or(false)` | `self.tokens`（读，`slice::get`） | 否；`matches!` 是对枚举的纯模式匹配 |
| 130-132 | `&& self.tokens.get(rhs_index + 1)...` | `self.tokens`（读） | 否 |
| 133-137 | `.map(|info| matches!(info.token, Ident) && (info.lexeme.eq_ignore_ascii_case("i") \|\| "j") && self.tokens_adjacent(rhs_index, rhs_index + 1))` | `info.lexeme`（读）、`self`（`&self` 调只读方法） | 否；`eq_ignore_ascii_case` 是 `&str` 纯比较 |
| 138-139 | `.unwrap_or(false);` | — | 否 |

**唯一调用的方法 `tokens_adjacent`**：`third_party\runmat\runmat-parser\src\parser\cursor.rs:12-17`

```rust
pub(super) fn tokens_adjacent(&self, left: usize, right: usize) -> bool {
    match (self.tokens.get(left), self.tokens.get(right)) {
        (Some(a), Some(b)) => a.end == b.position,
        _ => false,
    }
}
```

`&self` + 两次 `slice::get` + 一次整数比较 ⇒ **无写、无缓存、无 `pos` 变更、无日志、无分配**。
⇒ `:124-139` 整段可按「已算未用的局部」删除，**不需要退回 C 案**。这一条是删前核的，不是删后补的。

## 4. 改动内容（新段 9 行，替换旧段 19 行）

```rust
                // MATLAB semantics inside [] / {}: the SPACING PATTERN alone decides
                // whether the sign is a binary operator or an element separator.
                // "space before, none after" (e.g. [1 -2]) is element separation --
                // and that is true whether or not the rhs looks like an imaginary
                // literal: [1 -2i] is 1x2 and [1 -2] is 1x2 alike.
                // The previous guard broke only when the rhs was NOT an imag literal,
                // which sent [1 -2i] / {1 -2i} / [1 -2i 3] down the binary-subtraction
                // path and yielded 1x1 / 1x1 / 1x2 instead of 1x2 / 1x2 / 1x3.
                break;
```

语义：间距模式（`-` 前有空白、后无空白）在矩阵/单元上下文里成立 ⇒ **无条件** `break`（走元素切分），不再看 rhs 是不是虚数字面量。

## 5. 警告增量 = 0（原文，命令 `C:\Users\admin\.cargo\bin\cargo.exe check -p runmat-parser --message-format short`）

改前（`raw\cargo-check-pre.txt`，527 B）：

```
cargo.exe :     Checking runmat-parser v0.6.2 (F:\软件开发\TensorLab\third_party\runmat\runmat-parser)
所在位置 行:5 字符: 8
+ $out = & $cargo check -p runmat-parser --message-format short 2>&1 |  ...
+        ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    + CategoryInfo          : NotSpecified: (    Checking ru...\runmat-parser):String) [], RemoteException
    + FullyQualifiedErrorId : NativeCommandError

    Finished `dev` profile [unoptimized + debuginfo] target(s) in 6.16s
```

改后（`raw\cargo-check-post.txt`，528 B）：

```
cargo.exe :     Checking runmat-parser v0.6.2 (F:\软件开发\TensorLab\third_party\runmat\runmat-parser)
所在位置 行:10 字符: 8
+ $out = & $cargo check -p runmat-parser --message-format short 2>&1 |  ...
+        ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    + CategoryInfo          : NotSpecified: (    Checking ru...\runmat-parser):String) [], RemoteException
    + FullyQualifiedErrorId : NativeCommandError

    Finished `dev` profile [unoptimized + debuginfo] target(s) in 3.72s
```

判读（**不要把 `NativeCommandError` 当警告**）：那是 PowerShell 把 cargo 的 **stderr 进度行**（`Checking …`）包成 ErrorRecord 的老毛病，两条里**逐字相同**；`^warning` / `^error` 匹配计数：**改前 0 / 0，改后 0 / 0**。退出码两条都是 `0`。

## 6. 未做 / 明确不做的

- 未改 `:118` 的 guard、`:144` 起的二元运算分支、以及文件其它任何一行（由 §2 的前缀/尾段校验背书）。
- 未动 `tests\`、未新增用例（Leader 02:56 条件⑤）。
- 未动 `Cargo.*` / `CARGO_PROFILE_*`。

# TL-L3-CSTYLE-BRACKET-INDEX — r13 改动清单（改完即冻结，报出后不再动）

## 唯一改动文件

| 相对路径 | 改前 bytes / sha256 | 改后 bytes / LF / CR / sha256 | 行号区间（改后） |
|---|---|---|---|
| `third_party\runmat\runmat-parser\src\parser\expr.rs` | 32,101 / `a5dc9c5986e755d225e1a525daf8b2d28c25ce41ba012569d8b036eeba569700` | 32,429 / 784 / 0 / `6ae379de441997a979ad10d4b3fceb5658306e2ebef3f2c09a33d24fd1c03657` | **225-239**（替换原 225-237，净 +2 行） |

归属：仅 `TL-L3-CSTYLE-BRACKET-INDEX`。`TL-L5-FIELD-ASSIGN-AUTOCREATE` **未改任何文件**。

## 改法（四步，已执行）

1. 写临时文件 `expr.rs.r13tmp`（`ReadAllLines` 切 1-224 / 238-end，中段替换为 15 行，`LF` 连接）；
2. 静态自检（见下）全通过；
3. `(Get-Item tmp).LastWriteTime = Now` 刷 mtime；
4. `Move-Item -Force` 原子覆盖 → 临时文件已消失（`tmp_gone=YES`）。

## 静态自检结果（不编译）

- `head_identical=True`（1-224 行逐字相同）、`tail_identical=True`（原 238-end 与改后 240-end 逐字相同）；
- 括号平衡量不变：`(` delta `-10 → -10`、`{` delta `-4 → -4`（改前改后同值，说明只换代码不动结构）；
- 原文里的无条件分支 `else if self.consume(&Token::LBracket)` 出现次数 `1 → 0`；
- 新块内非 ASCII `False`；双引号数 `79 → 77`（正好等于删掉 `"expected ']'"`、`"']'"` 两个字符串，无意外吞字符）。

## 行为自检脚本（窗内对新 exe 跑）

`probes\SELFTEST-CSTYLE-BEHAVIOR.ps1` 3,235 B / LF 52 / CR 0 / `753d01ddca04d031159f30a38c8b5781ca98a7b47a4c4d28686c7a38de281ea3`，4 格 + 阳性对照：

- c1 `{1[2]}` 必须解析期拒绝（exit!=0 且 stdout 无 `ERRID=`）
- c2 `{1 [2]}` 必须合法且 `numel=2`（**改前锚实测是错误的 `RunMat:SliceNonTensor`，属 TL_TOO_STRICT，本改动同时修掉**）
- c3 `x = [1 2]; y = x[2]` 必须解析期拒绝
- c4 阳性对照 `x(false)` 必须仍打印 `ERRID=`（证明探针活着）

**改前锚 `DC88B52C` 上实跑：3 FAIL / 1 PASS（`CTRL_HITS=1`，exit=1）** —— 门不是恒真式；新 exe 上必须 4 PASS。

## 未覆盖（写进最终报告）

多行/跨行 `...` 续行后的 `[`；`[` 紧跟 `}`；嵌套 `{a{1}[2]}`；换行分隔元素（`{1\n[2]}`，因 `tokens_adjacent` 只比 token 端点，换行 token 可能被判相邻而误拒，需实测确认）。

## 连带改动（从错变对，须单列）

`b02`（`{1 [2]}`）在改前锚 `DC88B52C` 上是**错的** `ERRID=RunMat:SliceNonTensor`（exit=1），而 R2026a 给 exit=0 / 1x2 cell（真值 `b02_ml.out.bin` 36 B / `5e990e0f…d3da69`）。本改动按判据把它变成合法 ⇒ **这是从错变对，属允许方向，但不是「顺带修好了 K85」那一类**：它正是判据覆盖的那个格子，必须在报告里单列，不得写成副作用或功劳。
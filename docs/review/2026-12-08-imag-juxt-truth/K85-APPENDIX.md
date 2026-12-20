# K85 附录（取样者补写，供 platform 按纯追加并入）

取样：2026-12-11 05:1x；两个冻结件同批同脚本；MATLAB R2026a `-batch` 单进程（`exit=0`、`err` 0 B）。
判据：TL `.err.bin` 的 `[VM n ms]` 是计时行，**不是结果**；结果只比 stdout。
**记账口径（05:1x 订正）**：凡说「r10 与 r11 相同」一律写「**`.out.bin` 逐字节相同；`.err.bin` 仅 `[VM n ms]` 计时行、不参与判等**」。`.err.bin` 的 sha 是否相等**取决于当次毫秒数**（`j6` 两件恰同 `948D19EF…`，`j4`/`j5`/`j7` 三件不同），因此 **err sha 不等不能作为「有回归」的主张**，那是假阳性。

---

## 1. 并置形态差异矩阵（补 K85 留白 ①）

| 格 | 源码 | TL r10 | TL r11 | MATLAB R2026a | 判定 |
|---|---|---|---|---|---|
| j3 | `v = [1 2 3]i;` | `1×3  1 2 3`，exit 0，**无错误** | 同左（`.out.bin` 逐字节相同；`.err.bin` 仅计时行不同） | **ERR `MATLAB:m_missing_operator`** | **静默接受，不可接受** |
| j4 | `v = [1 2 3]2i;` | `1×3  1 2 3`，exit 0，**无错误** | 同左 | **ERR 同上** | **静默接受，不可接受** |
| j5 | `v = i;` | `1×1  1i` | 同左 | `0.0000 + 1.0000i` 1×1 | 一致（无缺口） |
| j6 | `v = [1 2 3]'i;` | `3×1  1;2;3`，exit 0，**无错误** | 同左 | **ERR 同上** | **静默接受，不可接受** |
| j7 | `disp([1 2 3]i);` | **exit=1**，stderr 整行：`Error: Syntax error at position 29: expected ')' after indices (found: 'i') (expected: ))`（102 B，第 2 行为 `[VM n ms]`） | 同左（`.out.bin` 两件均 0 B；`.err.bin` 仅计时行不同） | **ERR `MATLAB:m_missing_operator`** | 两侧都拒绝，但 identifier/措辞不同 |

**形态结论（只就本 5 格成立）**：
- 缺口的**触发位置**是赋值/语句右侧：矩阵字面量（含转置形态）后紧贴 `i` 或 `2i` ⇒ TL **把尾部并置吞掉**并返回不带 `i` 的结果；
- 在**实参位置**（j7）TL 反而**报错**（`expected ')' after indices`），所以缺口不是「全位置都吞」，而是**位置相关**；
- `i` 单独作标识符（j5）两侧一致，**不是缺口**。

## 2. 期望行为措辞口径（补 K85 留白 ②）

建议写成两行，可否采纳由 platform 判：

1. **语义期望（人读）**：`[1 2 3]i`、`[1 2 3]2i`、`[1 2 3]'i` 在 R2026a 中均为**语法层拒绝**（`MATLAB:m_missing_operator`）。TL 不得以「更宽松、能跑」记作可接受差异，也不得记为 PASS。
2. **机检判据（脚本读，建议以此为准）**：**执行该语句必须 `exit ≠ 0`，且 stdout 不得出现 `1×3`/`3×1` 的数值结果**；`identifier` 是否逐字对齐 `MATLAB:m_missing_operator` 另列为**可选加强项**，因为 TL 现有解析错误文案体系与之不同（j7 已是 `expected ')' after indices`），强求逐字会变成改文案而不是改语义。

## 3. 证据七元（`docs\review\2026-12-08-imag-juxt-truth\cases-juxt\`）

| 文件 | bytes | LF | sha256(前16) |
|---|---|---|---|
| `j3.m` | 71 | 1 | `689dc6d16235df1c` |
| `j4.m` | 72 | 1 | `416d797bc8597e05` |
| `j5.m` | 64 | 1 | `3ac6194300fba956` |
| `j6.m` | 72 | 1 | `d58be03e90dc938b` |
| `j7.m` | 33 | 1 | `86b753c8daa6f6ac` |
| `j3_r10.out.bin` / `j3_r11.out.bin` | 53 | 4 | `1f9f5463c990d63e`（**两件同 sha，r10==r11 逐字节相同**） |
| `j4_r10/.r11.out.bin` | 53 | 4 | `2c56ba3ac21c9087`（同 sha） |
| `j5_r10/.r11.out.bin` | 33 | 4 | `7f4cc0530c94f2c8`（同 sha） |
| `j6_r10/.r11.out.bin` | 51 | 6 | `c0d14f9d87f749fc`（同 sha） |
| `j7_r10/.r11.out.bin` | 0 | 0 | `e3b0c44298fc1c14`（空 = 未产出结果） |
| `j7_r10.err.bin` / `j7_r11.err.bin` | 102 | 2 | `59018f83c18fd7b2` / `3fb8dc6ca0d02db2`（含 `[VM n ms]`，仅错文案+计时） |
| `ALL_matlab_juxt.out.bin` | 152 | 14 | `93452be7dbcd45ea`（j1–j3 真值） |
| `ALL_matlab_juxt2.out.bin` | 176 | 12 | `b8e0518ae09aedb4`（j4–j7 真值） |
| `ALL_matlab_juxt.err.bin` / `...2.err.bin` | 0 | 0 | `e3b0c44298fc1c14`（MATLAB 侧 stderr 空） |

## 4. 引用锚（供 `REPORT-R11.md` 作二级引用）

`docs\review\2026-12-08-imag-juxt-truth\REPORT-R11.md`：
- `L59` `## 5. 顺带测的三条并置形式（Leader 点名）`
- `L65` 表行 j3（该行末的 `?` 是一个被 GBK 终端吞掉的 `❌`，**不是乱码内容**）
- `L68` 「j3 是……既有分歧……登记为缺口候选待定号」

`Select-String -SimpleMatch 'j3'` 在本文件应有命中；platform 未命中可能是**用 `-SimpleMatch` 搭配了错误的文件编码/路径**（该文件 UTF-8 无 BOM）。若仍不命中，请以本节 L59/L65/L68 为准。

## 5. 未覆盖（与 K85 已写死的一致，不扩）

- 只测这 5 格形态；未穷举语法位置（注释、cell 内、多重转置、`i` 作函数实参等）。
- 未比 r9 及更早版本；未判定「吞掉」发生在词法、语法还是 AST 折叠层（本附录只给**行为**，不给根因）。

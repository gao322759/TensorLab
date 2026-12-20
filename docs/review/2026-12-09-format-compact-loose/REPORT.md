# TL-L5-FORMAT-COMPACT-LOOSE —— `format compact` / `format loose` 在 run 路径完全无效

- 单号：`TL-L5-FORMAT-COMPACT-LOOSE`（负责人：runtime-lead）
- 取证目录：`docs\review\2026-12-09-format-compact-loose\`
- 真值来源：MATLAB R2026a `D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -batch "run('<abs>.m')"`（**未**使用需提权的 `bin\matlab.exe`）
- 改前基线 exe：`target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe`（180,750,848 B / `C6BAF9809B468271FF43868B8CEC6C66D0B9D068C38F516868F33F310CCDDAAD`）
- **判定器（尺子）版本 —— 本报告全部数字都出自这一版**：现役 `verify_post.ps1` = **10,587 B / 口径 B 167 行**（LF 166 / CR 0）/ `CF2C95FB066F7AE66E7F883FE3A99A1912A7F6776DF35353FE108EAED584AAEE`；存档副本 `docs\review\2026-12-09-format-compact-loose\rulers\20261209-0301_CF2C95FB\verify_post.ps1`，落 `T_FMT`（§5.2.4）时复核 sha256 **与存档逐字节相同** ⇒ 「修后验收用的尺子」= 「自检过的尺子」，中途未换过。
- 本单每个数字都可追到三元组：**哪版尺子（`CF2C95FB…`）+ 哪个 exe（`B3569631…`）+ 哪批 bins（`TL_B3569631_*`，mtime 03:20:59–03:21:15）**。
- 状态：**已修完并完成后验收：13/21 判定通过、8/21 因裁决项 ③ 未裁而未判、0 fail**（见 §5.2）

---

## §0 任务书前提核对

| 任务书陈述 | 核对结果 |
|---|---|
| `c30`/`c32` 与 `c01` 的 stdout sha256 逐字节相同（`2F53D30B…`） | **成立**。本轮独立复测：`m0_s01_scalar` / `mc_s01_scalar` / `ml_s01_scalar` 三格 stdout 均 8 B / `2F53D30B1FF26D0B…`（§2 表） |
| `c31` 与 `c04` 同为 `C3066C11…` | **成立**。本轮 `m0_s02_mat2` / `mc_s02_mat2` / `ml_s02_mat2` 三格均 21 B / `C3066C114F103EA8…` |
| `format long` 生效 | **成立**（非本轮重测，沿用 `TL-DISPLAY-ANS-BLOCK` 的 `c27`/`c28`/`c29` 结果；本轮另以真值守门格 `y01`/`y02` 覆盖「精度轴与间距轴正交」） |
| 真 MATLAB 的「结果前空行」由 compact/loose 控 | **成立且更强**：真值显示 compact/loose 同时控**三处**空行——块前、`ans =` 与首行值之间、块后（§1） |

⇒ 本单必须做，不判「无需修」。

---

## §1 MATLAB R2026a 真值（实测）

采集方式：`run_matlab_psi.ps1`（PSI 直采原始字节 + exit code），三档各起一个独立 MATLAB 进程，驱动脚本用 `fprintf('===BEGIN <case>===\n')` / `===END===` 夹住每个用例区域，便于逐格切分。

- 默认档 `fmt_default_driver.m`：556 B / exit 0 / stderr 0 B
- `format compact` 档 `fmt_compact_driver.m`：508 B / exit 0 / stderr 0 B
- `format loose` 档 `fmt_loose_driver.m`：556 B / exit 0 / stderr 0 B

### 1.1 三档主表（同一组表达式）

「空行」按区域切分统计；因区域起点紧贴 `===BEGIN===` 那一行的换行符，表中 `lead/trail` 计数含该换行，**实际空行数 = 计数 − 1**。

| 用例 | 档 | 区域字节 | lead | trail | 标签后空行 | 行结构（`<B>`=空行） |
|---|---|---|---|---|---|---|
| `s01_scalar`（`2`） | default | 23 | 2 | 2 | 1 | `<B> <B> ans = <B>      2 <B> <B>` |
| | compact | 17 | 1 | 1 | 0 | `<B> ans =      2 <B>` |
| | loose | 23 | 2 | 2 | 1 | 同 default |
| `s02_mat2`（`[1 2; 3 4]`） | default | 43 | 2 | 2 | 1 | `<B> <B> ans = <B>      1     2 /      3     4 <B> <B>` |
| | compact | 37 | 1 | 1 | 0 | `<B> ans =      1     2 /      3     4 <B>` |
| | loose | 43 | 2 | 2 | 1 | 同 default |
| `s03_pi` | default | 27 | 2 | 2 | 1 | 同 s01 形态 |
| | compact | 21 | 1 | 1 | 0 | |
| `s04_row`（`[1 2 3]`） | default | 35 | 2 | 2 | 1 | |
| | compact | 29 | 1 | 1 | 0 | |
| `s05_tiny`（`1.23456789e-7`） | default | 30 | 2 | 2 | 1 | |
| | compact | 24 | 1 | 1 | 0 | |
| `s06_assign`（`v = 7`） | default | 21 | 2 | 2 | 1 | `<B> <B> v = <B>      7 <B> <B>` |
| | compact | 15 | 1 | 1 | 0 | `<B> v =      7 <B>` |
| `s07_two_blocks`（两条未分号语句） | default | 64 | 2 | 2 | 每块 1 | 两块各带自己的前后空行，块间共 2 个空行 |
| | compact | 52 | 1 | 1 | 0 | 两块紧贴 |

**档间逐字节**：`default == loose` 为 **true**（sha 相同，逐格）；`default == compact` 为 **false**，单块差 **6 B**、双块（`s07`）差 **12 B**。

⇒ 字节差恒为 `2 × 空行数`（CRLF = 2 B），**单块 3 个空行 × 2 B = 6 B**、**双块 6 个空行 × 2 B = 12 B**，与上表行结构完全自洽。

### 1.1b 归一化三元组表（本单判据所用口径）

归一化：MATLAB 区域先去掉**一个**紧贴 `===BEGIN===` 的换行（那是标记行自身的行尾），再剥尾换行；TL 侧只剥尾换行。`L/G/T` = `lead_blank / label_gap / trail_blank`，`G` 指「标签行与首行值之间的空行数」。

| 用例 | MATLAB loose | MATLAB compact | TL 修前 default / compact / loose |
|---|---|---|---|
| `s01_scalar`（`2`） | 1/1/1 | 0/0/0 | 0/0/0 · 0/0/0 · 0/0/0 |
| `s02_mat2`（`[1 2; 3 4]`） | 1/1/1 | 0/0/0 | 0/1/0 · 0/1/0 · 0/1/0 |
| `s03_pi` | 1/1/1 | 0/0/0 | 0/0/0 · 0/0/0 · 0/0/0 |
| `s04_row`（`[1 2 3]`） | 1/1/1 | 0/0/0 | 0/1/0 · 0/1/0 · 0/1/0 |
| `s05_tiny` | 1/1/1 | 0/0/0 | 0/0/0 · 0/0/0 · 0/0/0 |
| `s06_assign`（`v = 7`） | 1/1/1 | 0/0/0 | 0/0/0 · 0/0/0 · 0/0/0 |
| `s07_two_blocks` | 1/1/1 | 0/0/0 | 0/1/0 · 0/1/0 · 0/1/0 |

（`s07` 有**两块**，表里取第一块的三元组；块间 loose 另有 2 个空行、compact 为 0，见 §1.1 行结构。）

**真值规律一句话**：loose 恒 `1/1/1`，compact 恒 `0/0/0` —— **七格无例外**。TL 修前恒等于 `0/gap/0` 且三档相同。

### 1.2 附加格（谁受 compact/loose 影响）

`fmt_default_x_driver.m` 361 B / exit 0；`fmt_compact_x_driver.m` 183 B / exit 0；stderr 均 0 B。

| 用例 | default(loose) | compact |
|---|---|---|
| `x01_display`（`x = 5; display(x)`） | `<B> x = <B>      5 <B>` | `x =      5`（无空行、标签后无空行） |
| `x02_disp`（`disp(5)`） | `     5 <B>`（**无前置空行**，有后置空行） | `     5` |
| `x03_fprintf`（`fprintf('n=%d\n',5)`） | `n=5`（**两档都不加空行**） | `n=5` |
| `x04_format_reset`（`format compact; format; 2`） | `<B> <B> ans = <B>      2 <B> <B>` ⇒ **裸 `format` 把间距轴复位回 loose** | — |
| `x05_compact_then_loose` | loose 形态 | — |

### 1.3 守门格（精度轴 vs 间距轴正交）

`fmt_guard_driver.m` 207 B / exit 0 / stderr 0 B。

| 用例 | 真值 |
|---|---|
| `y01_compact_then_long`（`format compact; format long; pi`） | `ans =` 紧贴 `   3.141592653589793`，**无空行** ⇒ `format long` 不改间距 |
| `y02_loose_then_short`（`format loose; format short; pi`） | `<B> <B> ans = <B>     3.1416 <B> <B>` ⇒ `format short` 不改间距 |

### 1.4 真值归纳（本轮实现所依据的四条规则）

1. **loose（默认）**：自动回显的值块前 1 空行、`ans =`/`v =` 标签行与首行值之间 1 空行、块后 1 空行。
2. **compact**：上述三处空行**全部消失**（标签行与首行值相邻）。
3. **间距轴与精度轴正交**：`format long` / `format short` 不影响间距；`format compact` / `format loose` 不影响精度。
4. **裸 `format`**：两轴同时复位（short + loose）；`format compact` 后再 `format loose` 回到 loose。
5. 旁证（**不在本单范围**）：`disp` 在 loose 下只有后置空行、无前置空行；`fprintf` 两档都不加空行；`display(x)`（显式调用）同样受 compact/loose 控制。

---

## §2 TL 修前基线（冻结 exe `C6BAF980`，21 格）

采集：`capture_tl_run.ps1 -Tag c6baf980_pre`，逐格 `tensorlab.exe run <abs>.m`，原始字节直采（`TL_c6baf980_pre_*`），stderr 每格 13 B（`[VM x.x ms]` 行）。

| 用例 | default | compact | loose | 三档是否逐字节相同 |
|---|---|---|---|---|
| `s01_scalar` | 8 B / `2F53D30B…` | 同 | 同 | **是** |
| `s02_mat2` | 21 B / `C3066C11…` | 同 | 同 | **是** |
| `s03_pi` | 13 B / `551B104B…` | 同 | 同 | **是** |
| `s04_row` | 17 B / `1040616C…` | 同 | 同 | **是** |
| `s05_tiny` | 17 B / `13A5C8B6…` | 同 | 同 | **是** |
| `s06_assign` | 6 B / `F4C52436…` | 同 | 同 | **是** |
| `s07_two_blocks` | 21 B / `C3066C11…` | 同 | 同 | **是** |

逐格行结构（三档一致）：

- `s01_scalar`：`ans = 2` —— 行内、无前置空行、无标签后空行
- `s02_mat2`：`ans = <B>   1  2 /   3  4` —— **已有**标签后空行，无前置/后置空行
- `s03_pi` / `s05_tiny` / `s06_assign`：行内单行
- `s04_row`：`ans = <B>   1  2  3`
- `s07_two_blocks`：**只回显最后一条语句**（`2` 未回显，MATLAB 回显两块）—— 这条差异属 `TL-MIR-ECHO-IMPL`，本单不碰

⇒ 修前复现任务书结论：**`format compact` / `format loose` 在 run 路径产生 0 字节影响**。

### 2.1 自证：`s02_mat2` 与 `s07_two_blocks` 同为 21 B / `C3066C11…` 不是度量污染

leader 指出两格输出逐字节相同、三元组也相同，必须先排除「两格写到同一个文件、后一格覆盖前一格」。三项自证：

**① 两格 `.m` 原文确实不同**

| 用例 | 字节 | 内容 | 文件 sha256 |
|---|---|---|---|
| `s02_mat2.m` | 11 | `[1 2; 3 4]<LF>` | `A357B6801E93B1627E2DFCE419FA9E6A9025A999B4009A6319E07EE9A9885494` |
| `s07_two_blocks.m` | 13 | `2<LF>[1 2; 3 4]<LF>` | `7C2461C68A52AB3A5773E41DB13CEFA1565F9454AFEF7583F36C7F338964FBE0` |

**② 两份落盘文件路径不同名**（`capture_tl_run.ps1` 的命名规则 `TL_<Tag>_<case>.stdout.bin`，case 名进文件名）

- `TL_c6baf980_pre_m0_s02_mat2.stdout.bin`
- `TL_c6baf980_pre_m0_s07_two_blocks.stdout.bin`

**③ 两份产物各自独立落盘（bytes / mtime / sha）**

| 文件 | bytes | mtime | sha256 |
|---|---|---|---|
| `..._m0_s02_mat2.stdout.bin` | 21 | `2026-12-09 01:31:19.027` | `C3066C114F103EA898524240E62450EF28D2CDB160A55CB02732A2274D07F549` |
| `..._m0_s07_two_blocks.stdout.bin` | 21 | `2026-12-09 01:31:35.389` | 同上（`C3066C11…`） |

两次写盘相隔 **16.4 s**，且同一次 `capture_tl_run.ps1` 调用里按用例顺序逐格写盘，**不存在覆盖**。

**为什么内容会相同——控制实验（决定性证据）**：TL 修前 run 路径**只回显最后一条未分号语句**（属 `TL-MIR-ECHO-IMPL`，本单不碰）。`s07` 的最后一条是 `[1 2; 3 4]`，与 `s02` 同一个表达式 ⇒ 同字节是**真实等价**，不是污染。

| 控制格 | 内容 | 结果 | 说明 |
|---|---|---|---|
| `s08_last_scalar_after_mat`（`[1 2; 3 4]` 然后 `2`） | 13 B | **8 B / `2F53D30B…`**（= `s01` 标量格同 sha） | 换掉最后一条 ⇒ 输出立刻变成标量，证明「只回显最后一条」而非读缓存 |
| `s09_mat2_variant`（`[1 2; 3 5]`） | 11 B | **21 B / `8C798083…` ≠ `C3066C11…`** | 只改一个元素 ⇒ sha 立刻不同，证明输入内容真的进到了输出 |
| `s02_mat2`（同批重跑） | 11 B | 21 B / `C3066C11…`（mtime 01:40:39.776） | 可复现 |

⇒ 「单块 6 B / 双块 12 B」的档间差规律建立在真值侧（MATLAB 三档，`s02` 差 6 B、`s07` 差 12 B）；TL 侧 `s07` 因只回显一块而不参与该规律的对照，这一点在 §5 验收时按判据逐格给结果，不混用。

### 2.2 修前基线的附加格与守门格（同一冻结 exe，各 3 档）

| 用例 | TL 修前（default / compact / loose 三档**完全相同**） | MATLAB 真值（loose → compact） |
|---|---|---|
| `x01_display`（`x = 5; display(x)`） | 6 B `x = 5`（行内） | `<B> x = <B>      5 <B>` → `x =      5` |
| `x02_disp`（`disp(5)`） | 2 B `5` | `     5 <B>` → `     5` |
| `x03_fprintf` | 4 B `n=5` | `n=5` → `n=5`（两档一致） |
| `x04_format_reset`（`format compact; format; 2`） | 8 B `ans = 2` | loose 形态（裸 `format` 复位生效） |
| `x05_compact_then_loose` | 8 B `ans = 2` | loose 形态 |
| `y01_compact_then_long`（`format compact; format long; pi`） | 24 B `ans = 3.141592653589793`（**long 生效**） | `ans =` 紧贴长精度值、无空行 |
| `y02_loose_then_short`（`format loose; format short; pi`） | 13 B `ans = 3.1416` | loose 形态 + `3.1416` |

⇒ 修前两个事实同时成立：**精度轴本来就能用**（`long` / `short` 都生效），**间距轴完全无效**（三档同字节），与 §3 的「三跳」一致。

---

## §3 「无效发生在哪一跳」——取景点（三处，全部已定位）

| # | 位置 | 事实 |
|---|---|---|
| 1 | `third_party\runmat\runmat-runtime\src\builtins\io\format.rs:100-104`（修前） | `if matches!(keyword.trim(), "compact" \| "loose") { return Ok(empty_value()); }` —— 注释写「accepted for MATLAB compatibility but not yet implemented」。**参数被吞掉，连状态都没有设**，所以第一跳就断了。 |
| 2 | `third_party\runmat\runmat-value\src\display.rs:8-38`（修前） | 只有 `FormatMode`（short/long/shortE/longE/... 8 个**精度**档）与 `DISPLAY_FORMAT` 线程局部；**没有间距轴的任何状态**。⇒ 即使第 1 跳设了值，也无处存放。 |
| 3 | `third_party\runmat\runmat-runtime\src\console.rs:179-208`（修前，`record_value_output`） | run 路径回显的唯一出口：`format!("{name} =\n{value_text}")` / `format!("{name} = {value_text}")`，**无任何前后空行**；而块体的「标签后空行」来自 `value_text` 自身的首换行（`ans =` 后恒有 1 个空行）。⇒ 第 3 跳把间距硬编码成「无前置/无后置、块内恒有」，与 compact/loose 都无关。 |

结论：**断点有三跳**——(1) 参数被丢弃、(2) 无状态可存、(3) 出口硬编码间距。只补其中一处都不会生效，这与「`format long` 生效」不矛盾：long 走的是第 2 跳已有的精度状态 + 第 3 跳的 `format_number`，从来没经过间距通路。

---

## §4 修复设计（代码已落盘，未编译）

改 3 个文件、4 处：

### 4.1 `runmat-value\src\display.rs` —— 新增间距轴状态

```rust
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum DisplaySpacing {
    #[default]
    Loose,   // MATLAB 默认
    Compact,
}
runmat_thread_local! {
    static DISPLAY_SPACING: RefCell<DisplaySpacing> = const { RefCell::new(DisplaySpacing::Loose) };
}
pub fn set_display_spacing(spacing: DisplaySpacing) { ... }
pub fn get_display_spacing() -> DisplaySpacing { ... }
```

`runmat-value\src\lib.rs:19` 导出 `DisplaySpacing` / `get_display_spacing` / `set_display_spacing`。

### 4.2 `runmat-runtime\src\builtins\io\format.rs` —— 第 1 跳接上

- `"compact"` → `set_display_spacing(Compact)`；`"loose"` → `set_display_spacing(Loose)`（**不再**直接 `return`，也不再兜进 `parse_numeric_mode`）。
- 裸 `format()` → `set_display_format(Short)` **且** `set_display_spacing(Loose)`（真值 §1.2 `x04`）。
- 新增单测 `format_compact_and_loose_set_display_spacing_only`：覆盖「compact 不改精度」「long 不改间距」「compact+long 并存」「裸 format 两轴复位」。原 `test_spacing_modes_do_not_change_numeric_format` 保留且仍成立。

### 4.3 `runmat-runtime\src\console.rs` —— 第 3 跳接上

- compact：把块体开头的换行去掉（`value_text.trim_start_matches('\n')`），使 `ans =` 与首行值相邻（对齐真值 compact）。
- loose：`apply_display_spacing` 在块体外包一层 `"\n{body}\n\n"`（前 1 空行、后 1 空行）。
- `fprintf` / `disp` 走的是 `record_console_line` 直通路径，**不受影响**（对齐真值 `x02`/`x03` 中 fprintf 两档一致的事实；`disp` 的 loose 后置空行差异见 §7 残留）。

### 4.4 断言口径（**这是本单的判据，不是「有没有输出」**）

对每个用例区域计算三个量：`lead_blank`、`label_gap`（标签行与首行值之间的空行数）、`trail_blank`；另存区域逐字节 sha。

- **判据 A（档间差，反「修完还是抓不住」）**：同一用例 `loose` 与 `compact` 的区域**必须不相等**（sha 不同），且 `lead(loose) − lead(compact) = 1`、`trail(loose) − trail(compact) = 1`。
- **判据 B（与 MATLAB 同形）**：块式用例（`s02`/`s04`）的三元组必须与真值**逐项相等**（loose `1/1/1`、compact `0/0/0`）；标量用例（`s01`/`s03`/`s05`/`s06`）在 compact 下要求 `0/0/0` 完全相等，**在 loose 下 `G` 维整体标记为「不参与判定」**——TL 行内 `G=0`、MATLAB 块式 `G=1`，差异来源是**裁决项 ③（标量回显块式 vs 行内）未裁**。
  - 字面口径：**「不参与判定」不等于「通过」也不等于「可接受」**。这一格在收口账上必须保持未结状态，随裁决项 ③ 一并处理；写成「通过」会在收口时变成一条假的绿账。
- **判据 C（守门）**：`format long` / `format short` 的数值文本不变，且不改间距（`y01`/`y02` 同形）。
- **判据 D（反作弊负例）**：`format compact` 之后必须**真的没有**前置/后置空行（不能只把 loose 的空行数减一糊过去），`m0_*`（默认档）与 `ml_*`（显式 loose）必须逐字节相同（真值如此）。

### 4.5 本单引入的已知红（**不修、不 ignore、不跳过**）

| 项 | 内容 |
|---|---|
| 位置 | `third_party\runmat\runmat-core\src\tests.rs:13236` |
| 现断言 | `assert_eq!(stdout_text(&outcome), "ans = 20\n")` —— 锁的是**修前形态**（无前后空行） |
| 修后实测值 | `"\nans = 20\n\n"`（loose 默认档，前 1 空行 + 后 1 空行，与 R2026a 真值一致） |
| 处置 | **保持红**。改断言属「改尺子」，只有用户本人能批；Leader 明确不代批，我也不自行决定，且**不得**用 `#[ignore]` 或改实现迁就它 |
| 归属 | 待**用户裁决项 ③**（标量回显块式 vs 行内）一并处理；收口清单已挂载，**它不是回归** |

**修后预期（自查表；标量 loose 那一格标「不参与判定」，不写通过/可接受）**

| 用例类 | loose 预期 | compact 预期 | 判定 |
|---|---|---|---|
| 块式（`s02`/`s04`/`s07`） | `1/1/1` | `0/0/0` | 参与判定，须与真值逐项相等 |
| 标量（`s01`/`s03`/`s05`/`s06`） | `1//1`（`G` 维**不参与判定**） | `0/0/0` | 仅 `lead`/`trail` 与 compact 参与判定 |

「让测试变绿」不是本单目标，实现对齐 MATLAB 才是；这条红是「我们与旧判据冲突」的物证，抹平它等于把冲突藏起来。

---

## §5 修后验收

### 5.1 尺子自检（已完成，不依赖构建）

判据不是手数出来的，由 `verify_post.ps1` 机械计算（A/B/C/D 四判据 + 三元组对账）。**在改建物之前先把尺子对着改前基线跑一遍**，确认它能把旧行为判红——否则「修后全绿」可能只是尺子不亮。

实跑：`powershell -NoProfile -ExecutionPolicy Bypass -File verify_post.ps1 -Tag c6baf980_pre`（即冻结 exe `C6BAF980` 的 21 格修前基线）

```
SUMMARY judged_pass=4  not_judged=0  fail=17  unclassified=0  (not_judged is NOT a pass)
DENOMINATOR rows=21  expected=21  bucket_sum=21  MISMATCH=False
```

- 21 行 = 7 用例 × 3 档（`m0` 默认 / `mc` compact / `ml` 显式 loose）；`bucket_sum == rows == expected`，对账成立。
- **修前就有 17 行判红**，说明尺子确实咬得住旧行为；剩 4 行判绿是 compact 标量格（`s01`/`s03`/`s05`/`s06`），修前两侧都是 `0/0/0`，本来就相等——这 4 行绿不是放水。
- 判据 C 在修前即报 `y02/mc`、`y02/ml` 的 loose 间距失败（`TL 0/0 vs MATLAB 1/1`），与 `x05` 结论一致。
- 落盘：`fmt_verify_dryrun_pre.txt`（3,481 B / `C69F36C88923486E9779B30FE2AD5197AA3F6DDC4AB47413400D793AB2E8AD5A`）、`fmt_gap_tally_c6baf980_pre.tsv`。

**自检中修掉了尺子自身的 3 处缺陷（如实登记，均已在改前基线上复验「仍判红」）**

| # | 缺陷 | 后果 | 修正 |
|---|---|---|---|
| 1 | 行过滤写成单引号通配 ``'*`t*'`` | 单引号里反引号不是转义，`-like` 又把它当转义符 ⇒ 实际匹配「含字母 t 的行」；21 行只数到 13 行，`MISMATCH=True` **假报** | 改 `$r.IndexOf([char]9)` |
| 2 | `GAP_NOT_JUDGED` 写在 `FAIL_LEAD`/`FAIL_TRAIL` 之后 | 豁免会**盖掉** lead/trail 的真失败，把一条 FAIL 洗成「未判定」 | 仅在已 `MATCH_JUDGED` 时才允许降级 |
| 3 | 判据 C 只打印不判定 | 守门维度「看着对」但没有失败通路 | 补断言：`y01` 长精度 + compact 间距；`y02` 短精度 + loose 间距 |

标签口径：判绿一律写 `MATCH_JUDGED`，**不写 `OK`**——脚本措辞会漂进报告、再漂进收口结论，`OK` 会被读成「通过」，而 `GAP_NOT_JUDGED` 那几格的维度其实没结。

### 5.2 修后实测（**已实跑**：`B3569631`，2026-12-09 03:05:53 构建 → 03:19–03:21 采集/判定）

> **MCP 口径（写死）**：MCP 二进制本轮未重建，故本单对 MCP 侧的行为主张为零。

#### 5.2.1 验收基座（唯一）

| 项 | 值 |
|---|---|
| 冻结副本 | `target\artifacts\tensorlab-fmt3-B3569631-20261209-031823.exe` |
| 字节数 | 180,759,040 B |
| mtime | 2026-12-09 03:18:23 |
| sha256 | `B356963109DF5F2197FFBF0AA12103B99364EB4079D6FB2A74987AD3E625A929` |
| 与 `D0286B78…` | 字符串不等（`EXE_SHA_NE_PATCHED=True`） |
| 定位 | **FORMAT 验收基座**，**不是** `TL-FINAL-REGATE` 基座；后者待 K13 落地后另建一颗，两颗不许互替、不许互引 |

构建器 `build_fmt.ps1 -Tag fmt3`，`-j 1`，起跑 03:05:53 / 收尾 03:18:47 / `ELAPSED_SEC=775`；`EXIT=0`、`TIMED_OUT=False`、`ARTIFACT_FRESH=yes`（锚 = **起跑时刻** 03:05:53，产物 mtime 03:18:23 晚于它）。构建事实原件 `verify_fmt3_build.txt`（**1,563 B / 口径 B 23 行** / `68899BD1D2F84964B3E9DF013157243A65CE631E4D0E114B2C2FAD6A7D2C2B92`，注意此文件是 **CRLF**：LF 23 / CR 23，报行数必须写口径 B）。

`Compiling` 原文行（`Select-String 'Compiling ' F:\软件开发\TensorLab\.tmp\build_fmt3.log.err`，**未重排、GBK 乱码照留**）：

```
80:    Compiling runmat-vm v0.6.2 (F:\杞�浠跺紑鍙慭TensorLab\third_party\runmat\runmat-vm)
81:    Compiling runmat-static-analysis v0.6.2 (F:\杞�浠跺紑鍙慭TensorLab\third_party\runmat\runmat-static-analysis)
82:    Compiling runmat-core v0.6.2 (F:\杞�浠跺紑鍙慭TensorLab\third_party\runmat\runmat-core)
83:    Compiling tl-kernel v0.7.0 (F:\杞�浠跺紑鍙慭TensorLab\crates\tl-kernel)
84:    Compiling tl-toolbox v0.7.0 (F:\杞�浠跺紑鍙慭TensorLab\crates\tl-toolbox)
85:    Compiling tl-interpreter v0.7.0 (F:\杞�浠跺紑鍙慭TensorLab\crates\tl-interpreter)
86:    Compiling tl-commands v0.7.0 (F:\杞�浠跺紑鍙慭TensorLab\crates\tl-commands)
87:    Compiling tl-cli v0.7.0 (F:\杞�浠跺紑鍙慭TensorLab\apps\tl-cli)
```

`runmat-vm` 在**第 80 行**——这是「真的重编了 `runmat-vm`」的唯一凭据，故保留行号与原文，不重排、不修正乱码。

#### 5.2.2 四判据（尺子 `verify_post.ps1`，sha 见文首「尺子版本」）

```
--- failures: 0
SUMMARY judged_pass=13  not_judged=8  fail=0  unclassified=0  (not_judged is NOT a pass)
DENOMINATOR rows=21  expected=21  bucket_sum=21  MISMATCH=False
```

桶相加 = 13 + 8 + 0 + 0 = 21 = 行数 = 分母，对账成立。

| 桶 | 格数 | 含义 |
|---|---|---|
| `judged_pass` | 13 | 判过的纬度全一致（`MATCH_JUDGED`） |
| `not_judged` | **8** | 4 个标量用例 × loose 的 `m0`/`ml` 两格，`G` 维因**裁决项 ③ 未裁**而豁免 ⇒ **未裁决 · 不计 pass 不计 fail** |
| `fail` | 0 | — |

逐格（判定口径：`MATCH_JUDGED` / `GAP_NOT_JUDGED` / `FAIL_*`）：

| 用例 | loose(`m0`) | loose(`ml`) | compact(`mc`) | 判据 A | 判据 D |
|---|---|---|---|---|---|
| `s01_scalar` | `1/0/1` vs 真值 `1/1/1` → `GAP_NOT_JUDGED` | 同左 | `0/0/0` vs `0/0/0` → `MATCH_JUDGED` | MATCH | MATCH |
| `s02_mat2` | `1/1/1` → `MATCH_JUDGED` | 同左 | `0/0/0` → `MATCH_JUDGED` | MATCH | MATCH |
| `s03_pi` | `1/0/1` → `GAP_NOT_JUDGED` | 同左 | `0/0/0` → `MATCH_JUDGED` | MATCH | MATCH |
| `s04_row` | `1/1/1` → `MATCH_JUDGED` | 同左 | `0/0/0` → `MATCH_JUDGED` | MATCH | MATCH |
| `s05_tiny` | `1/0/1` → `GAP_NOT_JUDGED` | 同左 | `0/0/0` → `MATCH_JUDGED` | MATCH | MATCH |
| `s06_assign` | `1/0/1` → `GAP_NOT_JUDGED` | 同左 | `0/0/0` → `MATCH_JUDGED` | MATCH | MATCH |
| `s07_two_blocks` | `1/1/1` → `MATCH_JUDGED` | 同左 | `0/0/0` → `MATCH_JUDGED` | MATCH | MATCH |

判据 A（loose 与 compact 必须不同，且只差一个 lead + 一个 trail 空行）7/7 `MATCH`；判据 D（`m0` == `ml` 逐字节）7/7 `MATCH`；判据 C 守门格 `y01`/`y02` 两档 guard 均报出（`y02` 落 `GAP_NOT_JUDGED`，同因裁决项 ③）。

**8 格 `GAP_NOT_JUDGED` 的性质（不许被读成 pass，也不许被读成 fail）**：这 8 格的 `L`/`T` 两维**已判且一致**，唯一没结的是 `G`（标量行内回显后是否该有一个空行）——属用户裁决项 ③（`engine_contract.rs:229` 块式 vs `display.rs:412` 行内，`tests.rs:13236` 同源）。因此本单能交的账是：**13/21 判定通过、8/21 因 ③ 未裁而未判、0 fail**。

#### 5.2.3 `compact` / `loose` 两档 stdout 逐字节对照（不只给判定）

表 `fmt_bytes_B3569631.tsv`（1,153 B），`True/True` 列依次为「compact ≠ loose」「default == loose」：

```
case | m0_bytes | mc_bytes | ml_bytes | m0_sha8 | mc_sha8 | ml_sha8 | mc_ne_ml | m0_eq_ml
s01_scalar | 10 | 8 | 10 | 14529EAB | 2F53D30B | 14529EAB | True | True
s02_mat2 | 23 | 20 | 23 | B1D55C73 | 7464B93B | B1D55C73 | True | True
s03_pi | 15 | 13 | 15 | C0D7C0B7 | 551B104B | C0D7C0B7 | True | True
s04_row | 19 | 16 | 19 | 913F5838 | 6B7391C6 | 913F5838 | True | True
s05_tiny | 19 | 17 | 19 | E39930B2 | 13A5C8B6 | E39930B2 | True | True
s06_assign | 8 | 6 | 8 | 4B8C04EB | F4C52436 | 4B8C04EB | True | True
s07_two_blocks | 23 | 20 | 23 | B1D55C73 | 7464B93B | B1D55C73 | True | True
x01_display | 6 | 6 | 6 | 5A361FF4 | 5A361FF4 | 5A361FF4 | False | True
x02_disp | 2 | 2 | 2 | F0B5C2C2 | F0B5C2C2 | F0B5C2C2 | False | True
x03_fprintf | 4 | 4 | 4 | 969E5B31 | 969E5B31 | 969E5B31 | False | True
x04_format_reset | 10 | 10 | 10 | 14529EAB | 14529EAB | 14529EAB | False | True
x05_compact_then_loose | 10 | 10 | 10 | 14529EAB | 14529EAB | 14529EAB | False | True
y01_compact_then_long | 24 | 24 | 24 | 61ABBDD1 | 61ABBDD1 | 61ABBDD1 | False | True
y02_loose_then_short | 15 | 15 | 15 | C0D7C0B7 | C0D7C0B7 | C0D7C0B7 | False | True
```

- 7 个 `s` 用例：`mc` 比 `ml` 恰好少 **2 字节** = 一个 lead `\n` + 一个 trail `\n`，`m0` 与 `ml` 逐字节相同 ⇒ 间距轴在 `run` 路径上确实生效，且默认档 = loose。
- `x0*` / `y0*` 三档全同，**原因不是「本单没影响它们」，而是这 8 个用例的 `.m` 本体自己设置了模式**（如 `m0_y01_compact_then_long.m` 正文就是 `format compact;` / `format long;` / `pi` 三行），三档前缀被正文覆盖 ⇒ 同输出。`x01`/`x02` 另有 §7 登记的出口差异（`display` / `disp` 未接间距轴），`x03`（`fprintf`）两档本就不加空行。**这些格是定性材料，不进 21 格分母，也不得写成「通过」。**

#### 5.2.4 `.m` 树指纹双采（`T_FMT`）

| 采样 | 表内 `#meta at=` | 文件 | 文件数 | manifest digest |
|---|---|---|---|---|
| `T0`（构建期间稳定性基线；原命名 `mtree_pre_fmt3.tsv`，**不得再称 `pre_fmt3`**） | **03:09:20** | `mtree_pre_fmt3.tsv` | 956 | **无 digest 行**（该文件只有逐行 `rel/bytes/sha256`，105,429 B）⇒ 只能做逐文件比对，见下「差异」 |
| `T_FMT`（42 格采集**起跑前**，早于首个 bin） | 03:20:01 | `mtree_T_FMT.tsv` | 956 | `928A7BA8B66AF6240CE2503E7C527F2EC585E87E509107E3421B1BD405265861`（105,426 B） |
| `T_FMT_post`（42 格采集**收尾后**，晚于末个 bin） | 03:21:41 | `mtree_T_FMT_post.tsv` | 956 | `928A7BA8B66AF6240CE2503E7C527F2EC585E87E509107E3421B1BD405265861`（105,431 B，多 5 B 仅因表头 tag 由 `T_FMT` 变 `T_FMT_post`） |

时间夹逼（可复核）：42 个 `TL_B3569631_*.stdout.bin` 的 mtime 区间为 **03:20:59 → 03:21:15**，`T_FMT` 采样在 03:20:01（早于首个 bin 58 s），`T_FMT_post` 在 03:21:41（晚于末个 bin 26 s）。

**清单格式与 digest 计算式（逐字自 `mtree_fingerprint.ps1`，`:31-40`；本次更正我先前口述的排序说明）**

| 项 | 事实 |
|---|---|
| 文件结构 | 头 5 行 `#meta k=v`（`tag`/`at`/`repo`/`exclude`/`files`）+ 表头 `rel<TAB>bytes<TAB>sha256` + 956 行数据 + 尾 2 行 `#manifest_files=` / `#manifest_digest_sha256=`；**CRLF**、**UTF-8 无 BOM**（首字节 `23 6D 65` = `#me`） |
| 数据行 | `相对路径(反斜杠)<TAB>bytes<TAB>sha256(大写)` |
| 扫描根 / 排除 | 根 `F:\软件开发\TensorLab`；排除 `target,.tmp,docs\review,third_party`（`StartsWith` OrdinalIgnoreCase） |
| 排序键 | **`Sort-Object FullName`＝PowerShell 文化相关 collation，不是 ASCII 序数序**。我先前答复 toolbox-lead 时口述成「ASCII 升序（Windows 枚举序）」，**该说法错误，此处更正**（实测与序数序错位 314/956 行，首个分歧 `tests\sickh\k1_spec.m` vs `k10_portability.m`） |
| digest 计算式 | 每行取 **`rel|bytes|sha`（竖线分隔，不是制表符）**，按上述排序，`"\n"` 连接、**末尾不加换行**，UTF-8（无 BOM）取 sha256；**头 5 行与尾 2 行不参与** |

复算自证：拿本文件 956 行数据、`\t`→`|`、保持文件行序、`"\n"` 连接不加尾部换行 ⇒ `861035B6B0AFC13CA3B3E7A825257FBE557151F079F2C6C47A258DC0863D2957`，与文件尾行自报值逐字符相同（toolbox-lead 试了 36 种组合都未命中，差因就是「竖线分隔 + 无尾部换行」这一条）。

**跨单位口径换算（为免两套 digest 打架，同时给出 toolbox-lead 的口径：正斜杠 + ASCII 序数序 + 制表符 + 末尾换行）**

| 清单 | 本单口径（如上） | toolbox-lead 口径 |
|---|---|---|
| `mtree_pre_fmt3.tsv`（T0） | `861035B6…2957` | `25EA7FD95F0A0E3F96B2F49F1EE33F60F6E4E7E769C680DA13E8E3DF1D4E478F` |
| `mtree_T_FMT.tsv` | `928A7BA8…5861` | `C7F259121ED5AA3958114BACEBD78FFA2341F99AF1282FFED235612DFF476B4E` |
| `mtree_T_FMT_post.tsv` | `928A7BA8…5861` | `C7F25912…6B4E`（与上一行相同） |

两套口径下 **`T_FMT` == `T_FMT_post`** 的结论一致（各自严格相等），故「采集期间 `.m` 无变动」不依赖口径选择。toolbox-lead 口径下的 `C7F25912…6B4E` 也正是他本轮 scoped 清单的 digest ⇒ 两边共同确认：除 `realpow.m` 外两棵树逐行相同。

- **`T_FMT` → `T_FMT_post` 差异 = 0 个文件**（两条口径下 digest 均相同）：本次 42 格结果对应的就是 `T_FMT` 这棵树，采集期间 `.m` 无变动。
- **`T0` → `T_FMT` 差异 = 1 个文件**：`CHANGED toolbox\ml-elfun\realpow.m`（`TL-P0-ELFUN-2` 的改动窗口：1669 B/`A353B987…8778` → 1735 B/`071F8FFD…7EE1`）。**影响面判断**：该文件属 `ml-elfun` 命名空间，本单 42 格用例涉及 `s01`–`s07`、`x01`–`x05`、`y01`–`y02`，无一调用 `realpow`；且该变动发生在 `T_FMT` 之前，42 格采集全程落在同一棵树上。**故不作废、不需重跑**，但判断登记在此供复核，不许默默跳过。
- **后续批次建议**：树指纹统一改用「正斜杠 + ASCII 序数序 + 制表符 + 末尾换行」这套**与语言/区域无关**的口径（toolbox-lead 的 `tree_digest2.cjs`），本单这三份清单是旧口径、按上表换算即可，**不回写、不重算原件**。
- 956 个 `.m` 分目录计数：`toolbox = 529`、`dist = 231`、`frozen = 116`、`tests = 61`、`demos = 10`、`repro = 5`、`.agents = 3`、`bench = 1`（合计 956）。

放行后的执行序列（窗口内只按序执行，不再临时决策）：

1. `build_fmt.ps1 -Repo 'F:\软件开发\TensorLab' -Tag fmt1` —— `-j 1`、`$env:TEMP/$env:TMP` 指 `F:\...\.tmp\temp_fmt1`、`Start-Process -NoNewWindow`，`done_fmt1.txt` 给 `EXIT=`（走 `$p.ExitCode`，规避坑 46）。
2. 读 `done_fmt1.txt`：`EXIT≠0` 直接判 NO-GO 并停，不拿半成品往下跑。
3. 新 exe 冻结进 `target\artifacts\`（文件名带 sha8 + 时间戳），记 bytes / 行数口径 B / mtime / sha256 三元组；**冻结动作在构建退出后做**，窗口内不对 `target` 取指纹。
4. `capture_tl_run.ps1 -Exe <新锚> -ExpectSha256 <sha> -Tag <sha8>` 重跑 42 格（21 主格 + 15 `x` 格 + 6 `y` 格），逐格落 stdout/stderr bin。
5. `verify_post.ps1 -Tag <sha8>` → 抄 `SUMMARY` 与 `DENOMINATOR` 原文，`MISMATCH=True` 当场标红。
6. 回归四跑，`test result:` 原文照抄（FAIL 名单逐条列，不改不 ignore）。
7. 回填 §5.2 结果表 / §6 / §9。

预期形态（**预测，不代替实测**）：块式 `s02`/`s04`/`s07` loose `1/1/1`、compact `0/0/0`；标量 `s01`/`s03`/`s05`/`s06` loose `1/—/1`（`G` 维不参与判定）、compact `0/0/0`。`x01`（`display`）/`x02`（`disp`）**不因本单改变**（另一出口，未接间距轴），属 §7 登记残留——既不得因此判本单 FAIL，也不得写成通过。

口径说明：`x0*`（`display`/`disp`/`fprintf`/`format` 复位/`compact→loose`）**不计入 21 格分母**，只作定性报告；`y0*` 用作判据 C 的守门格。`s07` 的**文本**不与真值比（TL 只回显最后一条语句，属 `TL-MIR-ECHO-IMPL`），只比三元组。

---

## §6 回归

**结论：本轮回归四跑未取得任何 `test result:` 原文 ⇒ 全部按「未验证」登记，不记绿、不记红。**

| 跑 | 命令 | 结果 |
|---|---|---|
| #1 | `cargo test -j 1 -p runmat-runtime format` | **未验证（编译超 45 min 未完成）**：03:23:32 起 → 04:20 硬帽被杀；杀前 rustc PID 10092 已跑 **51.4 min / CPU 2145.1 s / WS 4,466.8 MB**，日志停在 `Compiling runmat-runtime v0.6.2`，**无 `test result:`** |
| #2 | `cargo test -j 1 -p runmat-core` | **未验证 · 按 Leader 04:04/04:14 裁定取消**（从未启动） |
| #3 | `cargo test -j 1 -p tl-commands --test engine_contract` | **未验证 · 已取消**（从未启动） |
| #4 | `cargo test -j 1 -p tl-kernel` | **未验证 · 已取消**（从未启动） |

取消记录原件：`verify_tests_B3569631_cancelled.txt`（558 B），逐行记了 `pid / name / start / elapsed_min / cpu_sec / ws_mb`。

**已知红（不许被读成「随取消一并消失」）**：`runmat-core\src\tests.rs:13236` —— **已知红仍在（依据为历史实跑证据），本轮未复跑**。该条属用户裁决项 ③，本单不改、不 ignore、不迁就实现（见 §4.5）。

**由此产生的新观察（交 platform-eng-lead 立坑，本单不自行编号）**：单个 crate（`runmat-runtime`）test 目标编译 **51.4 min 未完成、WS 峰值 4.4 GB**，与「`-p tl-cli --bin tensorlab` 全量 12 min 55 s」严重不成比例；疑为 test 目标（lib + 多个 bin + dev-deps）重复实例化或环境内存压力。这与本单的 FORMAT 判定无关，但会长期阻塞锁。

**取消依据（Leader 04:08 / 04:14 裁定原文要点）**：FORMAT 的判据是 **exe 行为**（42 格 stdout 逐字节 + 三轮三元组），不是 `cargo test -p runmat-runtime format` 的单测结果；我申请保留 run #1 的唯一理由是「本单在 `builtins\io\format.rs` 新增了 compact/loose 单测，对外交付里写了『新增单测』，需要它跑过的原文」，Leader 批准保留但给硬帽；到点未出 ⇒ 杀，原样记「未验证（编译超 45 min 未完成）」。

---

## §7 已知残留（本单不碰，登记）

1. **标量行内 vs 块式**：`ans = 2` 与真值 `ans =\n\n     2` 的差异属用户裁决项（`TL-DISPLAY-ANS-BLOCK` 已上报），本单只让 loose/compact 的空行生效，不改形态。
2. **`disp` 的 loose 后置空行**：真值 `x02` 显示 `disp(5)` 在 loose 下有一行后置空行；TL 的 `disp` 走 `record_console_line` 直通、不加空行。属另一个出口，未在本单授权范围。
3. **显式 `display(x)`**：真值 `x01` 显示它也受 compact/loose 控制；TL 的 `display` 内建走 `format_display_body`（另一出口），本次**未**接入间距轴。若 leader 认为应同批收口，请另立单（会牵动 `display.rs` 5 处精确断言）。
4. **`s07_two_blocks` 只回显最后一条**：属 `TL-MIR-ECHO-IMPL`，本单不碰。
5. **列宽**：真值列宽 `     1     2`，TL `  1  2` —— 属既有 F 系列差异，本单不碰。

---

## §8 证据清单

采集脚本：`run_matlab_psi.ps1`（复制自 failed-run-vars 单，2,893 B）、`capture_tl_run.ps1`（复制自 display 单，3,409 B）、`analyze_fmt.ps1`（本轮新写，4,684 B，逐格切区域 + 空行结构 + 逐字节对比）、`tally_gaps.ps1`（本轮新写，3,712 B，归一化三元组，产出 `fmt_gap_tally_pre.tsv`）。

用例：`s01_scalar` `s02_mat2` `s03_pi` `s04_row` `s05_tiny` `s06_assign` `s07_two_blocks` `x01_display` `x02_disp` `x03_fprintf` `x04_format_reset` `x05_compact_then_loose` `y01_compact_then_long` `y02_loose_then_short`；21 个 `m0_*` / `mc_*` / `ml_*` 变体。

驱动：`fmt_default_driver.m` / `fmt_compact_driver.m` / `fmt_loose_driver.m` / `fmt_default_x_driver.m` / `fmt_compact_x_driver.m` / `fmt_guard_driver.m`。

真值 bin：`MATLAB_fmt_{default,compact,loose}_driver.stdout.bin`、`MATLAB_fmt_{default,compact}_x_driver.stdout.bin`、`MATLAB_fmt_guard_driver.stdout.bin` + 同名 `.stderr.bin`；tsv：`matlab_truth_fmt_{default,compact,loose}.tsv`、`matlab_truth_fmt_{default_x,compact_x,guard}.tsv`。

TL bin：`TL_c6baf980_pre_{m0,mc,ml}_*.{stdout,stderr}.bin`、`tl_pre_part1.tsv`、`tl_pre_part2.tsv`；分析表 `fmt_spacing_analysis.tsv`。

校验器：`verify_post.ps1`（本轮新写，10,047 B，纯 ASCII，`Parser::ParseFile` 无错；A/B/C/D 四判据 + 三元组对账 + 分母硬约束）。尺子自检产物：`fmt_verify_dryrun_pre.txt`（3,481 B / `C69F36C88923486E9779B30FE2AD5197AA3F6DDC4AB47413400D793AB2E8AD5A`）、`fmt_gap_tally_c6baf980_pre.tsv`。

构建器：`build_fmt.ps1`（`-j 1`、`$env:TEMP/$env:TMP` 指 `F:\...\.tmp\temp_<tag>`、`Start-Process -NoNewWindow`、`done_<tag>.txt` 写 `EXIT=` 行走 `$p.ExitCode`，规避坑 46）。

---

## §9 结论

**GO-WITH-RISK —— 修后行为面达标（21 判定格：13 通过 / 8 待裁 / 0 FAIL），但单测与三项回归未取得原文，只能记「未验证」。**

**已成立（可对外）**
- `format compact` / `format loose` 在 **`run` 路径**上**已经生效**：7/7 用例满足「loose ≠ compact 且只差 1 lead + 1 trail 空行」（判据 A），7/7 满足「default == loose 逐字节」（判据 D），逐格三元组与 MATLAB R2026a 真值对齐。
- 验收基座：`target\artifacts\tensorlab-fmt3-B3569631-20261209-031823.exe` = 180,759,040 B / 03:18:23 / `B3569631…A929`（干净构建：8 条 `Compiling` 原文行、`runmat-vm` 在第 80 行；`EXE_SHA ≠ D0286B78…`）。**定位 = FORMAT 验收基座，不是 FINAL-REGATE 基座。**
- 42 格中 **0 FAIL**；21 个非判定格（x/y 网格）exit 全 0，且「三档同输出」的原因已逐类说明（另一出口 / `fprintf` 不加空行 / `.m` 正文自设模式），**不写成通过**。
- `.m` 树：`T_FMT` 与 `T_FMT_post` digest 相同（`928A7BA8…5861`；toolbox 口径亦同值 `C7F25912…6B4E`）⇒ 采集期零变动；`T0 → T_FMT` 只差 `toolbox\ml-elfun\realpow.m`，且 42 格无一调用它。

**未结（必须原样保留）**
1. **8/21 格 `GAP_NOT_JUDGED`**：标量 loose 的 `G` 维，卡**裁决项 ③**（标量回显块式 vs 行内）。**不参与判定 ≠ 通过 ≠ 可接受**；本单能交的账是「13/21 判定通过、8/21 因 ③ 未裁而未判、0 fail」。
2. **单测未验证**：`cargo test -p runmat-runtime format` 到 04:20 硬帽仍停在 `Compiling runmat-runtime`（rustc 51.4 min / WS 4.4 GB），**无 `test result:`** ⇒ 「本单新增 compact/loose 单测」这一条**只有代码，没有实跑原文**。
3. **三项回归未验证**：`runmat-core` / `tl-commands --test engine_contract` / `tl-kernel` 按裁定取消。
4. **已知红仍在**：`runmat-core\src\tests.rs:13236`（依据为历史实跑证据，本轮未复跑）。
5. **MCP 口径**：**MCP 二进制本轮未重建，故本单对 MCP 侧的行为主张为零。**
6. 残留（本单不碰，见 §7）：`display(x)` / `disp` 两个出口未接间距轴；`s07` 只回显最后一条（`TL-MIR-ECHO-IMPL`）；列宽差异。

**不许被读成的三句话**：不许读成「8 格通过」；不许读成「回归全绿」；不许读成「`B3569631` 可作 `TL-FINAL-REGATE` 基座」。

---

## §10 更正与 fmt1 构建事实（2026-12-09 02:40 追加；本节为纯追加，未改动上文任何原行）

### 10.1 更正：§4.5 表 `:245` 的串是**预期形态**，不是实测值

| 项 | 内容 |
|---|---|
| 错处 | `:245` 把 `"\nans = 20\n\n"` 标成「**修后实测值**」 |
| 事实 | 该串的来源是 MATLAB R2026a 真值形态 + 对 `console.rs` 改后代码路径的**推断**。TL 修后**一个字节都没有产出过**：构建 16 s 即失败（见 10.2），`target\debug\tensorlab.exe` 未更新 |
| 正确口径 | `:245` 的 `"\nans = 20\n\n"` 为**预期形态（预测）**，非实测；修后实测以 §5.2 在 `EXIT=0` 之后的回填为准，一致与否都逐字写明 |
| 影响面 | 该串正对着**用户裁决项 ③**（标量回显块式 vs 行内）的裁决材料。若按它裁，裁的是我们的想象而不是事实。**§5.2 回填之前，任何人不得把它当实测引用** |

同一文件内 `:245`（说成实测）与 `:288`（写「待填 —— 构建窗口未放行」）、`:300`（写「预测，不代替实测」）互相打脸，属于「把推断写成事实」这一类错的翻版，登记在此，不删原行。

### 10.2 fmt1 构建结果（事实记录，非结论）

| 项 | 值 |
|---|---|
| EXIT | **≠0**（`done_fmt1.txt` 记录 `STARTED=02:34:10` / `FINISHED=02:34:26` / `ELAPSED_SEC=16`） |
| 失败点 | `error[E0609]: no field '0' on type 'std::option::Option<SourceId>'` @ `third_party\runmat\runmat-vm\src\interpreter\runner.rs:650:36` 与 `:681:44`；`error: could not compile runmat-vm (lib) due to 2 previous errors` |
| 归因（有据） | ① 该文件**不在本单四处改动内**（我的改动 mtime：`runmat-value\src\display.rs` 01:34:51、`runmat-value\src\lib.rs` 01:34:53、`runmat-runtime\src\console.rs` 01:35:19、`runmat-runtime\src\builtins\io\format.rs` 同批）；② 02:38 复查该文件 `:642` 现内容已是 `let k13_caller_sid = bytecode.source_id.map(|s| s.0);`（`Option` 安全形态），与 fmt1 编译期报错形态不一致 ⇒ **编译期该文件处在他人（K13）编辑中间态**，不是本单代码缺陷 |
| 后果 | fmt1 的产物不能作为本单修后验收的被测物；`EXIT≠0` 按 §5.2 第 2 步「直接判 NO-GO 并停」，不拿半成品往下跑；未执行 `cargo clean -p` |
| 本单脚本缺陷（已修） | `done_fmt1.txt` 的 `EXIT=` 为**空**：`Start-Process -PassThru` 返回的进程对象取不到 `$p.ExitCode`。已把 `build_fmt.ps1` 改为 `System.Diagnostics.Process` + 异步读流 + `$proc.WaitForExit(); $proc.ExitCode`（与采集脚本同一模式），并在失败时仍写出 `EXIT=<code>`。新版 2,670 B（§8 的 10,047→此处登记为准，原行不改） |
| 构建窗口归属（02:38 实测） | `cargo build -p tl-cli --bin tensorlab -j 1`（pid 13524，起于 02:36:46）由 `powershell -File .tmp\k13\s3\build_dump.ps1`（pid 14000，02:36:42）拉起 ⇒ **窗口当前不归本单**，本单未再起第二份构建 |

### 10.3 尺子第 4 处缺陷（会造假绿）＋预演结果（2026-12-09 02:56 追加）

**缺陷 4（`verify_post.ps1` 的 `Tally`）：`gap` 把末尾空行重复计入。** 旧实现 `while ($k -lt $lines.Length -and $lines[$k] -eq '') { $gap++ }` 只跳过空行、不要求其后还有内容行 ⇒ 对**单内容行**输出（标量行内 `ans = 2`），末尾那一个空行被 `gap` 与 `trail` 各计一次，于是报出 `gap=1`；而 MATLAB 块式 `ans =` / 空行 / 值 行的 `gap=1` 是**真实**的 —— 两个 1 数值相等，判据就给出 `MATCH_JUDGED`。**这是一条会自己造绿账的缺陷**：先前在补丁构建上跑出的 `judged_pass=21 fail=0` 里，**8 格（4 个标量用例 × loose 的 m0/ml）是它送的假绿**。
- 修正：`gap` 只在「跳过空行后仍存在内容行」时计数，否则空白归 `trail`（10,587 B，`Parser` 0 错）。
- 修后豁免面才真正生效：标量 loose 的 `G` 维落 `GAP_NOT_JUDGED`（§4.4 设计的豁免），措辞仍是**不参与判定 ≠ 通过 ≠ 可接受**。

**修后双向复核（同一把尺子，分母硬约束都成立）**

| 对象 | judged_pass | not_judged | fail | unclassified | 行数 | 对账 |
|---|---|---|---|---|---|---|
| 改前基线 `c6baf980_pre`（冻结锚 `C6BAF980`） | 4 | 0 | **17** | 0 | 21 | 21 = 4+0+17 ✓ |
| **预演** `D0286B78_pre`（补丁构建，含本单改动） | 13 | **8** | 0 | 0 | 21 | 21 = 13+8+0 ✓ |

- 预演判据 A/D 全 `MATCH`；判据 C 守门：`y01`（long）`TL 0/0/0` vs MATLAB `0/0/0`，`y02`（short）`TL 1/0/1` vs MATLAB `1/1/1` ⇒ `y02 GAP_NOT_JUDGED`（`y02` 亦为标量，同走豁免）。
- **预演对象不是验收物**：`tensorlab.exe` 180,784,640 B / 2026-12-09 02:47:06 / `D0286B78EB3FF1E33A277DF22AFA59CD870A30748ED1705F6A84DAB15C27A91B`，由 numeric 的 `build_dump.ps1` 在**带 K13 dump 补丁的树**上编出（其 `build_dump.done.txt` 未生成，退出码只能由 `Finished dev profile ... in 10m 25s` 尾行与 exe mtime 佐证）。上表只作**风险预警**，**验收只认干净构建**。
- 预演产物 tag 与验收 tag 严格分开：`TL_D0286B78_pre_*.stdout.bin`（42 格）、`tl_preflight_D0286B78.tsv`、`fmt_gap_tally_D0286B78_pre.tsv`。

### 10.4 K13 dump 闸门的语义命名（钉死，防跨报告反读）

| 语义名 | 实体（原文件名保留） | 期望 VERDICT | 含义 |
|---|---|---|---|
| **PATCHED** | `k13dump_gate_negctl2_d0286b78.tsv`（exe `D0286B78…`） | `DUMP_PATCH_PRESENT` | 带 dump 补丁的 exe：设 `K13_DUMP=1` 后 stderr 出现 `K13DUMP` 行 ⇒ 闸门**应当咬住** |
| **CLEAN-ANCHOR** | `k13dump_gate_posctl_c5ccbc18.tsv`（exe `C5CCBC18…`） | `CLEAN_NO_DUMP_PATH` | 补丁之前的 exe：on/off 剥除 `[VM <name> ms]` 行后逐字节相同、token=0 ⇒ 闸门**应当放行** |

文件名里的 `negctl2` / `posctl` 是我最初的叫法（与常规正/负控含义相反），**以本表语义名为准**。`C5CCBC18` 的定性收窄为**仅证明「无 dump 路径」**：不作基座、不作验收物、不进台账（它晚于 VARS 修复、且非干净重建产物）。

### 10.5 非确定性 stderr 行（跨单通用的坑）

TL 每次运行都会在 **stderr** 追加一行 `[VM <name> ms]`（同一脚本两次实测 `25.0 ms` / `21.0 ms`）。⇒ **任何用「stderr 字节 / sha256 相同」作判据的结论都会在干净 exe 上判红**。本单 `k13_dump_gate.ps1` 已改为剥除 `^\[VM <num> ms\]$` 行后再比（原始 sha 仍照记）。本单 FORMAT 判据只用 **stdout**，不受影响。

### 10.6 旧账作废声明与尺子双跑对照（2026-12-09 03:00 追加）

> **旧版 `judged_pass=21 fail=0` 作废，来源为尺子缺陷，不是被测对象变差。** 该结论**不得**出现在任何报告、台账、汇总里。

**① 尺子改前/改后三元组**

| 版本 | 实体 | bytes | LF | CR | sha256 |
|---|---|---|---|---|---|
| 改后（现行） | `verify_post.ps1` | 10,587 | 166 | 0 | `CF2C95FB066F7AE66E7F883FE3A99A1912A7F6776DF35353FE108EAED584AAEE` |
| 改前（**原件不可复原**） | — | 10,047（§8 登记值） | — | — | **未留 · 不可补** |
| 改前（**行为留痕**，旧尺子产出） | `fmt_verify_dryrun_pre.txt` | 3,481 | 68 | 68 | `C69F36C88923486E9779B30FE2AD5197AA3F6DDC4AB47413400D793AB2E8AD5A` |
| 改前逻辑（**重构复刻**，替代不可复原的原件） | `tally_oldgap.ps1` | 4,945 | — | — | `55D3E9AE965E0BD3828FA3B4818837B9E40CDCDE69485DA641C9EEEBB1D1C22B` |

改前 `verify_post.ps1` 的**实体不可复原**：就地覆盖 + 本仓无 git ⇒ **改前 bytes/LF/CR/sha256 一律记「未留 · 不可补」**，**不得**用任何"推断/反推/大约"填进这一格。这是**流程缺陷**（改尺子不留备份），不是数据缺陷，根因登记在此。
替代取证有两条，各自的证明力**不同档**，不许混写：
- 旧尺子在改前基线上留下的 `SUMMARY` 原文（`fmt_verify_dryrun_pre.txt`：`judged_pass=4 not_judged=0 fail=17`，`MISMATCH=False`）——证明旧尺子当时**能判旧行为为红**；
- `tally_oldgap.ps1` 证的是「**旧 `gap` 规则在同一批 bins 上会得到 21/0/0**」，**不等于**「旧文件字节是什么」。复刻与现行尺子**不是共用代码**：`Get-Region` / `Split-Lines` / 判据顺序与标量豁免三段逐字照抄，只把 `Tally` 的 `gap` 计数换成旧规则（其余一行未改）；一致性由「21 格中仅 8 格不同、其余 13 格逐格相同」佐证（`tally_oldgap_vs_new_cells.tsv`）。

**② 同一对象双跑对照（对象：预演 `D0286B78_pre`，21 格，逐格全列、只列变化的 8 格）**

| 格 | 旧尺子 `lead/gap/trail` | 旧判 | 新尺子 `lead/gap/trail` | 新判 |
|---|---|---|---|---|
| `s01_scalar` loose(m0) | `1/1/1` | MATCH_JUDGED | `1/0/1` | **GAP_NOT_JUDGED** |
| `s01_scalar` loose(ml) | `1/1/1` | MATCH_JUDGED | `1/0/1` | **GAP_NOT_JUDGED** |
| `s03_pi` loose(m0) | `1/1/1` | MATCH_JUDGED | `1/0/1` | **GAP_NOT_JUDGED** |
| `s03_pi` loose(ml) | `1/1/1` | MATCH_JUDGED | `1/0/1` | **GAP_NOT_JUDGED** |
| `s05_tiny` loose(m0) | `1/1/1` | MATCH_JUDGED | `1/0/1` | **GAP_NOT_JUDGED** |
| `s05_tiny` loose(ml) | `1/1/1` | MATCH_JUDGED | `1/0/1` | **GAP_NOT_JUDGED** |
| `s06_assign` loose(m0) | `1/1/1` | MATCH_JUDGED | `1/0/1` | **GAP_NOT_JUDGED** |
| `s06_assign` loose(ml) | `1/1/1` | MATCH_JUDGED | `1/0/1` | **GAP_NOT_JUDGED** |

- 变化格数 **8**（`CHANGED_CELLS=8`，逐格全表见 `tally_oldgap_vs_new_cells.tsv`：21 行，`changed=YES` 的 8 行就是旧 `MATCH_JUDGED` → 新 `GAP_NOT_JUDGED`，与 `fmt_oldgap_replay_D0286B78_pre.tsv`（1,219 B / `D034FD09…`）和 `fmt_gap_tally_D0286B78_pre.tsv`（1,066 B / `59615167…`）两份原始输出一一对应），其余 13 格两版一致（块式 `s02/s04/s07` 与全部 compact 格未受影响）。
- 旧规则复刻输出 `judged_pass=21 / not_judged=0 / fail=0`，与作废前那次输出的**总数**一致；**逐格**一致性见 `tally_oldgap_vs_new_cells.tsv`（不写"完全一致"——总数相同 ≠ 完全一致）。
- 机理：这 8 格的 TL 输出只有**一条内容行**（`\nans = 2\n\n`），旧 `gap` 把末尾那一个空行也计入 ⇒ 凭空 `gap=1`；MATLAB 块式的 `gap=1` 来自「`ans =` 行」与「值行」之间的真实空行。两个 1 数值相等，旧尺子就判 `MATCH_JUDGED`。

**③ 修后账（唯一有效口径）**

| 对象 | judged_pass | not_judged | fail | 对账 |
|---|---|---|---|---|
| 改前基线 `c6baf980_pre` | 4 | 0 | 17 | 21 = 4+0+17 ✓ |
| 预演 `D0286B78_pre`（补丁构建，**非验收**） | 13 | 8 | 0 | 21 = 13+8+0 ✓ |

**8 格 `GAP_NOT_JUDGED` 的构成必须写在明面上**：4 个标量用例 × loose 的 `m0`/`ml`，**全部卡在裁决项 ③（标量回显块式 vs 行内）未裁**。因此 FORMAT 本单最好也只能交「**13/21 判定通过、8/21 因 ③ 未裁而未判、0 fail**」；8 格**不计入通过**、也不写成「合格」，措辞沿用：**不参与判定 ≠ 通过 ≠ 可接受**。

**④ 起跑前把尺子 sha 写进开工头**：`build_fmt.ps1` 的 `-EvidenceFiles` 会带上 `verify_post.ps1`、`tree_clean_check.ps1`、`k13_dump_gate.ps1`、`tally_oldgap.ps1`、与回退证据文件的 bytes+sha256。

### 10.7 尺子版本化存档与坑编号（2026-12-09 03:03 追加）

- **存档位**：`rulers\20261209-0301_CF2C95FB\verify_post.ps1`（10,587 B / LF 166 / CR 0 / `CF2C95FB066F7AE66E7F883FE3A99A1912A7F6776DF35353FE108EAED584AAEE`）。`.tmp` **不算**存档位。
- **本版没有 `.before.<sha8>` 副本**：该次改动发生在「改尺子前先复制 before 副本」这条规矩（03:00 定）**之前**。自本单 03:00 起：**缺 before 副本的尺子改动视为未完成**；每一版尺子连同其产物存进 `rulers\<时间戳>_<sha8>\`。
- **坑编号**：platform-eng-lead 已落 **坑 55（计账型尺子造假绿）** 与 **坑 54（非确定性 stderr 行）**；Leader 口头编号「坑 51」与 `kernel-notes.md` 既有坑 51 冲突，故报告统一用 **54 / 55**。
- **数字追溯纪律**：报告里每个数字必须能追到「**哪一版尺子 + 哪个 exe + 哪一批 bins**」，三者缺一不得进汇总表。

### 10.8 干净构建（`fmt2`）开工头（2026-12-09 03:01:45，原文见 `.tmp\start_fmt2.txt`）

| 项 | 值 |
|---|---|
| 起跑时刻 | `2026-12-09 03:01:45` |
| 命令原文 | `C:\Users\admin\.cargo\bin\cargo.exe build -j 1 -p tl-cli --bin tensorlab`（工作目录 `F:\软件开发\TensorLab`） |
| cargo PID / 版本 | `3112` / `cargo 1.99.0 (5f94df478 2026-08-27)` |
| TEMP / TMP | `F:\软件开发\TensorLab\.tmp\temp_fmt2`（F: 上，不占 C:） |
| 闸门证据 | `tree_clean_revert1.txt` 4,148 B / `35B781D025A6D85642B6B385D004AD4142D87F3AF2D859B4B6577799A661CC9F` |
| 尺子版本 | `verify_post.ps1` 10,587 B / `CF2C95FB…AAEE`（**无 before 副本**，见 §10.7） |
| 其它脚本 | `k13_dump_gate.ps1` 6,741 B / `BF197AF3…8E64`；`tree_clean_check.ps1` 4,641 B / `9E9BD6E0…BF69`；`tally_oldgap.ps1` 4,945 B / `55D3E9AE…C22B` |
| 回退基线 | `.tmp\k13\s3\runner.rs.before` 92,170 B / `22C529FB…9C6A` |

闸门四项（02:58:47 自采，`tree_clean_revert1.txt`）：`ACTIVE_CARGO_RUSTC=0`；`runner.rs` 92,170 B / `22C529FB…`（= 基线）；`K13_DUMP|K13DUMP|k13_` 在 `runmat-vm` / `runmat-core` / `runmat-runtime` 三目录**全部 0 命中**。
**这颗 exe 的定性**：FORMAT 本的**验收基座**，**不是最终基座**——numeric 的 K13 修复落地后还需再构建一颗，`TL-FINAL-REGATE` 用那之后的那颗；两颗不得混名。

---

## §11 `fmt3` 干净构建、抢跑认定、采集缺陷与坑移交（2026-12-09 03:25 追加）

### 11.1 `fmt3` 开工头（原文见 `.tmp\start_fmt3.txt` / `done_fmt3.txt`）

| 项 | 值 |
|---|---|
| 起跑 / 收尾 | `2026-12-09 03:05:53` / `03:18:47`（`ELAPSED_SEC=775`） |
| 命令原文 | `C:\Users\admin\.cargo\bin\cargo.exe build -j 1 -p tl-cli --bin tensorlab`（工作目录 `F:\软件开发\TensorLab`） |
| TEMP / TMP | `F:\软件开发\TensorLab\.tmp\temp_fmt3`（F: 上，不占 C:） |
| 结果 | `EXIT=0` / `TIMED_OUT=False` / `ARTIFACT_FRESH=yes`（锚 = **起跑时刻**）/ `EXE_SHA_NE_PATCHED=True` |
| 产物 | 180,759,040 B / mtime `03:18:23` / `B3569631…A929` |
| `touch` 自证 | `runner.rs` mtime `03:05:17.652`，`BYTES=92170 LF=2258 CR=0 SHA256=22C529FB…9C6A`（内容未变），三项 grep 全 0 |
| 开工前闸门 | `tree_clean_revert1.txt`（4,148 B / `35B781D0…CC9F`，02:58:47）：`ACTIVE_CARGO_RUSTC=0`、`runner.rs` = `.before`、三项 grep 全 0 |

`Compiling` 原文行见 §5.2.1（8 行，含 `runmat-vm` 第 80 行）。**定性**：`fmt3` = 唯一干净构建，其产物 `B3569631…` 是 FORMAT 验收基座。

### 11.2 抢跑认定（原样记录：认定成立，但不追罚、不作废）

事实：`fmt3` 起跑 `03:05:53` **早于** Leader 的回执（`03:07:55`）。三条理由（Leader 要求原样写进报告，我照办）：

1. **判据在起跑前已下齐**：Leader `03:05:49` 已给出四条判据（`EXIT=0`+`TIMED_OUT=False`；`ARTIFACT_FRESH=yes` 锚起跑时刻；`COMPILED_CRATES` 含 `runmat-vm`；`EXE_SHA ≠ D0286B78…`）。我起跑用的正是这四条，没有为了赶工改判据、也没有事后放宽。
2. **实质条件不缺**：闸门证据 `tree_clean_revert1.txt`（02:58:47）与 `touch` 自证（03:05:17）都在起跑前落盘，`runner.rs` 内容未变、三项 grep 全 0 ⇒ 起跑时源码树是干净的。
3. **产物未越过任何门**：构建结束后先落证据、再报 Leader，未把产物用于任何未经批准的门禁，也未拿它替代 `TL-FINAL-REGATE` 的基座。

结论：**流程抢跑、实质条件未缺** ⇒ 该窗口有效、不追罚、不作废。

### 11.3 我制造的采集缺陷：`Select-Object -First N` 截断管道 = **杀上游进程**（新坑候选）

- **现象**：首次 42 格采集后 `verify_post.ps1 -Tag B3569631` 直接 `exit 1`：`missing TL bin: …\TL_B3569631_mc_s01_scalar.stdout.bin`，即只有前 2 个用例落盘。
- **根因**：采集命令被写成 `… -File capture_tl_run.ps1 … | Select-Object -First 4`。PowerShell 的 `-First` 在凑够 N 个对象后**终止整条上游管道**，`capture_tl_run.ps1` 因此被提前杀死——它只在被杀前写完了 `m0_s01`、`m0_s02` 两格。`-First` 的作用不是「只看前 4 行」，而是「只要前 4 个就够，后面的不要了，上游可以停」。
- **对策**：**任何「只看尾部几行」的观测都不许挂在会产生产物的脚本后面**；先把输出收进变量（`$o = & …`）再 `$o | Select-Object -Last 6`，或让脚本把日志写文件、另行读尾部。重跑后 `STDOUT_BINS=42`、`STDERR_BINS=42`，`verify_post.ps1` 恢复 `ExitCode=0`。
- **代价**：多跑一轮 42 格（约 16 s，exe 无副作用），数据未被污染（同名重写、tag 不变）。**定号：坑 64**（platform-eng-lead 03:43 裁定，原拟 58 与 numeric 的 K13 槽位坑撞号；归「坑 45 族第三形态」）。

### 11.4 `CLEAN_NO_DUMP_PATH` 的证明边界（写死，防跨报告反读）

在 `B3569631`（干净 exe）上跑 `k13_dump_gate.ps1`：`K13_DUMP` off / on 两侧 stderr 均为 13 B，剥除 `^\[VM [0-9.]+ ms\]$` 后逐字节相同（`err_sha_novm=8EF9B331…B080E`），`K13DUMP_tokens_total=0` ⇒ `VERDICT=CLEAN_NO_DUMP_PATH`（落 `k13dump_gate_clean_fmt3_B3569631.tsv`）。

**这条结论只证明「这一颗 exe 的二进制里不存在 dump 路径」**，**不证明**「源码树干净」。后者由另外两件事分别证明：三项 grep（`K13_DUMP|K13DUMP|k13_`）在 `runmat-vm`/`runmat-core`/`runmat-runtime` 三目录 0 命中 + `runner.rs` = `.before`（92,170 B / `22C529FB…`）。两件事分开写，不许合并成一句「树干净且 exe 干净」。

原始 `err` 的 sha 两次不同（`C4FCCE94…` vs `08343F81…`）**仅因 `[VM n ms]` 时间行**，属已知非确定性，见坑 54。

### 11.5 构建假绿：`fmt2` —— **坑 57 占号·内容并入本条（= 坑 36 实例）**（保留不删）

`fmt2`（03:01:45→03:01:47，2 s）返回 `EXIT=0`，但日志无任何 `Compiling` 行、尾行 `Finished … in 2.18s`、`target\debug\tensorlab.exe` 仍是 `D0286B78…`（mtime 02:47:06，早于起跑）⇒ **NO-OP 构建、未重链、不作任何依据**。

**编号口径（经 platform-eng-lead 三次裁定后定稿，本文以最后口径为准）**：本条我原先自记「坑 57」，platform 03:31 驳回（与既有 **坑 36** 同因，`kernel-notes.md:214`：「「文件已还原」≠「构建看见了变化」——mtime 比产物旧时 cargo 静默命中缓存」），03:32 定为「坑 36-补、57 留空」，03:43 Leader 再裁「留空会造成编号断档」⇒ **坑 57 占号、内容并入坑 36**，正文指向 36、不另写条目。故本文统一写「**坑 36 实例(fmt2)**」，坑 57 只是它的占号别名。

机制：源码文件被整文件拷贝回退时 mtime 被一起搬旧（回到 12-07），cargo 按 mtime 判 fresh ⇒ 跳过重编并返回 0。**「退出码 0」单独不构成构建成功证据**，必须并上「产物 mtime 晚于起跑时刻」+「日志含目标 crate 的 `Compiling` 原文行」。

### 11.6 移交 platform-eng-lead 的坑（三行制：现象 / 根因 / 对策）

**坑 56（PS 5.1 `Start-Process -ArgumentList` 传中文路径被拼坏）**
- 现象：`Start-Process powershell -ArgumentList '-File','F:\软件开发\…\build_fmt.ps1'` 起跑即死，开工头文件不存在（`START_FILE_ABSENT`），子进程实际收到的是断成几截的路径。
- 根因：PS 5.1 把 `-ArgumentList` 数组拼成命令行时不加引号，中文/空格路径被二次切分。
- 对策：不传含空格或中文的路径参数——用纯 ASCII 的启动器 `run_build.ps1`（路径由 `$PSScriptRoot` 在子进程内自己推），或整体加引号/改用 `Set-Location` 传相对脚本名。

**坑 36-补（`fmt2` 的 mtime 搬旧 ⇒ cargo fresh 假绿）—— 不占新号，是坑 36 的实例；坑 57 = 它的占号别名**
- 现象：整文件拷贝回退后 `cargo build` 2 s 返回 0、日志零 `Compiling` 行，产物仍是旧 exe（`fmt2`：`Finished … in 2.18s`，exe mtime 02:47:06 早于起跑 03:01:45）。
- 根因：cargo fresh 判定靠 mtime 比较，`Copy-Item` 连 mtime 一起搬回旧值（回到 12-07），源码看起来比产物老 ⇒ 与坑 36 原句同因。
- 对策：真重建三条并用（退出码 + 产物 mtime 新于**起跑时刻** + 日志含目标 crate `Compiling` 原文行）；回退后单文件 `touch` 只碰被替换的那个文件，并当场 sha256 + grep 自证内容未变。

**坑 64（`Select-Object -First N` 截断管道杀死上游脚本）—— 实占 **64**（原我按 58 写，03:43 撞号改号），定位「坑 45 族第三形态」**- 现象：`& powershell -File capture_tl_run.ps1 … | Select-Object -First 4` 之后，脚本只写完前 2 个用例就被杀，下游 `verify_post.ps1` 报 `missing TL bin: …\TL_B3569631_mc_s01_scalar.stdout.bin` exit 1。
- 根因：`-First` 凑够 N 个对象后**终止整条上游管道**，不是「只看前 N 行」；产生产物的脚本被提前杀死，缺件却不报错。按 platform-eng-lead 口径，它与坑 45（长任务证据丢失＝驱动形态决定证据能否落地）同族——**第三形态：观测动作杀死了生产者**，不是全新机制。（坑 58 另有所指：函数句柄按局部槽位号寻址＝K13 根因，与本条无关，不许混引。）
- 对策：观测尾部一律先 `$o = & script …` 收进变量、再 `$o | Select-Object -Last n`；或让脚本写日志文件、另行读尾部。禁止把 `-First` 挂在有副作用的脚本后面。

---

## §12 收尾：`fprintf` 探针、回归取消记录、待立坑草稿（2026-12-09 04:26 追加）

### 12.1 `fprintf` 尾换行探针（在 `B3569631` 上实跑，供 `TL-L5-FPRINTF-NEWLINE` 判定）

形态按「`run` 只收脚本文件路径」执行（**不是**内联表达式），cwd = 仓库根，字节流采集（`.NET ProcessStartInfo` + `RedirectStandardOutput` + `BaseStream.CopyTo(MemoryStream)` + `WriteAllBytes`，**全程无 `>` / `Out-File`**，避免文本重定向加 CRLF/UTF-16）。

| 档 | 脚本 | exit | stdout bytes | stdout hex | stdout sha256 |
|---|---|---|---|---|---|
| A 默认 | `fprintf('abc')` | **0** | **3** | `61 62 63` | `BA7816BF8F01CFEA…`（= sha256(`abc`) 前缀，自证无附加字节） |
| B loose | `format loose; fprintf('abc')` | **0** | **3** | `61 62 63` | 同上，**逐字节相同** |

结论：**两档都不补尾 `0A`，`format` 不影响 `fprintf`**，与 MATLAB R2026a 一致。**边界**：本探针只证「`fprintf` 不补尾换行」，**不证 loose 的间距语义**（后者归 §5.2 的 42 格；`x03_fprintf` 三档同 4 B / `969E5B31…`，属非判定格）。

证据文件（已拷进取证目录）：`fmtprobe_fmt_probe_result.tsv`（367 B / `3B935F0A…`）、`fmtprobe_pf_a.m`（15 B）、`fmtprobe_pf_b.m`（28 B）、`fmtprobe_pf_a.stdout.bin` / `fmtprobe_pf_b.stdout.bin`（各 3 B / `BA7816BF…`）、`fmtprobe_pf_a.stderr.bin` / `fmtprobe_pf_b.stderr.bin`（各 13 B / `948D19EF…`，即 `[VM xx.0 ms]`，坑 54）。

### 12.2 回归取消记录

见 `verify_tests_B3569631_cancelled.txt`（558 B）与 §6。要点：`rustc PID=10092` 起于 03:28:21、杀于 04:20，**已编 51.4 min / CPU 2145.1 s / WS 4466.8 MB**，日志停在 `Compiling runmat-runtime v0.6.2`，**无 `test result:`**；`cargo PID=10536` 起于 03:23:32、56.2 min、CPU 1.7 s、WS 154.7 MB；队列壳 `powershell:12684` 先杀，故 `#2/#3/#4` 从未启动。

### 12.3 待立坑草稿（交 platform-eng-lead，编号由他定；本单不自行编号）

**草案 A —— `runmat-runtime` 的 test 目标编译 51.4 min 未完成**
- 现象：同机同日两次对照——`cargo test -j 1 -p runmat-runtime format` 从 03:23:32 起到 04:20 硬帽时仍停在 `Compiling runmat-runtime v0.6.2`（rustc 51.4 min / CPU 2145.1 s / WS 4466.8 MB，日志无 `test result:`）；而 `cargo build -j 1 -p tl-cli --bin tensorlab` 全量只用 **12 min 55 s**。
- 根因（未定论，两个候选）：test 目标（lib + 多个 `tests/*` bin + dev-deps）在同一 crate 上重复实例化；或该 crate 触发了内存压力（WS 4.4 GB）导致反复换页。
- **必须回答的一句话**：**此后还能不能靠 `cargo test` 验单测？** 若不能，则所有「新增单测」类交付都只能挂**未验证**——本单的 compact/loose 单测即已如此，这不是个案而是口径问题。

**草案 B —— PS 5.1 `$p.ExitCode` 取到空串**
- 现象：`Start-Process -PassThru` + `$p.WaitForExit(ms)` 之后，即便 `$p.HasExited=True`、`$p.Refresh()` 之后，`$p.ExitCode` 仍得到**空串**（既不是 0 也不是非 0）；本轮 `fprintf` 探针因此空跑一次。
- 根因：`Start-Process` 返回的 `Process` 对象在 `-Redirect*`/`-NoNewWindow` 组合下未保留退出码，PowerShell 5.1 不回填该属性。
- 后果：**比「读到 0」更危险——空串容易被当成「没退出」而漏判，或被字符串拼接吞掉**，使「退出码判据」形同不存在。
- 对策：取退出码一律用 `[System.Diagnostics.Process]::Start($psi)` 的实例（`$p.ExitCode` 可读），或 `cmd /c` + `$LASTEXITCODE`（但后者会引入文本重定向风险，仅用于取码）。与坑 46 同族，但**症状是空串**，须分列。

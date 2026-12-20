# K52：`sprintf`/`fprintf` 的 `%g` 尾点族 + `%e` 指数形态 + 复数 × 数值 conversion 抛错

- 任务：`TL-FIX-PRINTF-G`（A 项 `%g` 尾点 / A′ 项 `%e` 指数 / B 项 复数 × conversion）
- 日期：2026-12-07
- 归属：`third_party/runmat/runmat-runtime/src/builtins/common/format.rs`（vendor patch **P11**）
- 真值来源（MATLAB R2026a）：
  - `docs/testing/matlab-printf-format-baseline.md`（app-ide 10:00 采；§1 A 表 23 条 / §2 B 表 38 条 / §3 R 表 10 条 / §4 P 表 8 条）
  - `.tmp\kfixprintg\ml_extra.log`（本任务 14:33 补采：`%X`/`%b`/`%d` 向量 /`single`/非整数，因基线未覆盖 `%X` 与 `%b`）
- 现状现场（TL 侧，改动前）：`.tmp\kfixprintg\a.log`（A 项 34 行）、`.tmp\kfixprintg\b.log`（B 项 36 条）

> **三段必须分开看**：A（`%g` 形态）、A′（`%e` 指数）、B（复数取值）。三者根因不同：
> A 是**去尾零与定点/指数判据**错，A′ 是**指数没规范化**，B 是**取值层不认识 `Complex`**。
> 一次改完不等于一次能证明完，下面逐段取证。

---

## §1 现象（改动前，真二进制）

所用 exe：`target\artifacts\tensorlab-p7-fixed-20261207-133025.exe`
（`20C8F6614EF49DDD50E06783A4C128138061F7AB4048060451ACA69862BFB7DA`，181,099,008 B，13:28:13）

### §1.1 A 项：`%g` 家族（实测 8 类错，任务单只列了 2 类）

| 输入 | TL 实测 | MATLAB 原文 | 错法 |
|---|---|---|---|
| `%g` 5 / 0 / -3 / 1500 / 123456 | `5.` / `0.00000` / `-3.` / `1500.` / `123456.` | `5` / `0` / `-3` / `1500` / `123456` | **孤立尾点** |
| `%g` 1/3 | `0.33333` | `0.333333` | **有效位少一位**（定点用了 `p-1` 位小数，而非按指数推算） |
| `%g` 1e-5 / 1e6 / 1e-300 | `1.00000e-5` / `1.00000e6` / `1.00000e-300` | `1e-05` / `1e+06` / `1e-300` | 尾零未去 + **指数无符号/位数不足** |
| `%.17g` 0 | `0.0000000000000000` | `0` | 0 走了"补零"分支 |
| `%#g` 5 | `5.` | `5.00000` | `#` 语义被实现成"补一个点" |
| `%.3g` 1234 | `1.23e3` | `1.23e+03` | 指数形态 |
| `%G` 1e-5 | `1.00000E-5` | `1E-05` | 同上（大写 E） |
| `-0` | `-0.00000` | `-0` | 尾点 + 尾零 |
| `%.0g` 5 / `%.10g` pi / Inf / NaN | `5` / `3.141592654` / `Inf` / `NaN` | 同 | **本来就对**（回归基线） |

### §1.2 A′ 项：`%e`/`%E` 指数（任务单"目标 1 第三条"原文要求，实测确实是坏的）

| 输入 | TL 实测 | MATLAB 原文 |
|---|---|---|
| `%e` 5 | `5.000000e0` | `5.000000e+00` |
| `%e` 1e-5 | `1.000000e-5` | `1.000000e-05` |
| `%E` 5 | `5.000000E0` | `5.000000E+00` |

> 这条与 A 同文件、同根因（指数没做「符号 + ≥2 位」规范化），但**回归面完全不同**（`%e` 不经过 `%g` 的判据），
> 因此单列。

### §1.3 B 项：复数 × 数值 conversion —— **不是显示差异，是直接抛错**

36 条探针（`.tmp\kfixprintg\b\*.m`，逐条独立进程跑）结果：**30 条 rc=1，6 条 rc=0**。

**六条通过的，全部是 `0+0i`**（`%d`/`%i`/`%f`/`%e`/`%g`/`%u`/`%x` 各一条）：
TL 把 `0+0i` 折叠成 `Value::Num(0.0)`，**根本没走到 `Complex` 分支** ⇒ 属"已正确但原因不同"，
**不算本次修好的一格**（报告读者最容易被这里误导）。

**三条报错文本（分别来自三个取值函数的 `other => Err` 兜底）**：

| 报错文本 | 函数 | 行（改前） | 命中它的 conversion |
|---|---|---|---|
| `sprintf: expected numeric argument, got Complex(1.0, 2.0)` | `value_to_i128` | `:760-762` | `%d` `%i` |
| `sprintf: expected numeric value, got Complex(1.0, 2.0)` | `value_to_f64` | `:805-807` | `%f %F %e %E %g %G` |
| `sprintf: expected non-negative numeric value, got Complex(1.0, 2.0)` | `value_to_u128` | `:794-796` | `%u %x %X %o %b` |

---

## §2 最小复现

```matlab
% A
sprintf('%g', 5)        % TL: 5.        MATLAB: 5
sprintf('%.17g', 0)     % TL: 0.0000000000000000   MATLAB: 0
sprintf('%#g', 5)       % TL: 5.        MATLAB: 5.00000
% A′
sprintf('%e', 5)        % TL: 5.000000e0   MATLAB: 5.000000e+00
% B
sprintf('%d', 1+2i)     % TL: 报错 expected numeric argument   MATLAB: 1
```

对应文件：`.tmp\kfixprintg\probe_a.m`（A/A′/R 一次跑完）、`.tmp\kfixprintg\b\*.m`（B 逐条）。

---

## §3 真实输出原文

A/A′（`.tmp\kfixprintg\a.log`，节选）：

```text
A_g_id1 [5.]
A_g_id2 [0.00000]
A_g_id6 [0.33333]
A_g_id7 [1.00000e-5]
A_g_id8 [1.00000e6]
A_g_id16 [-0.00000]
A_g17_0 [0.0000000000000000]
A_hashg_5 [5.]
A_g3_1234 [1.23e3]
A_G_1em5 [1.00000E-5]
R_e_5 [5.000000e0]
R_e_1em5 [1.000000e-5]
R_d_2p5 [2]
```

B（`.tmp\kfixprintg\b.log`，节选）：

```text
B_d_0p0i	rc=0	OUT [0]
B_d_1p2i	rc=1	Error (line 1): sprintf: expected numeric argument, got Complex(1.0, 2.0)
B_f_1p2i	rc=1	Error (line 1): sprintf: expected numeric value, got Complex(1.0, 2.0)
B_u_1p2i	rc=1	Error (line 1): sprintf: expected non-negative numeric value, got Complex(1.0, 2.0)
```

---

## §4 定论

1. **A**：`format_float_general` 有三处独立错——① 定点形态固定用 `p-1` 位小数（应按指数推算，故 1/3 只给 5 位有效）；
   ② 去尾零函数 `trim_trailing_zeros` 的条件 `end > dot_idx + 1` 让**只剩余小数点时不去点**（`5.` 的直接成因）；
   ③ `alternate` 在 `format_float` 里被实现成"补一个点"，与 C/MATLAB 的"保留尾零"语义不符。
2. **A′**：`%e`/`%E` 直接用 Rust `{:e}`，其指数是 `e0`/`e-5` 形态（无符号、无补零），C/MATLAB 要求 `e+00`/`e-05`。
3. **B**：`apply_format_spec` 把 `Value` 原样交给 `value_to_i128`/`value_to_u128`/`value_to_f64`，三者都不认识
   `Value::Complex(f64, f64)`（`runmat-value/src/value.rs:8`）⇒ 各自 `other => Err` 报三句不同文案。
   **MATLAB 对七种数值 conversion 的统一行为是"丢虚部、按实部格式化，从不报错"**（基线 §2.1，38 条无一例外）。

**影响面**（任务要求声明的部分）：
- A 只影响 `%g` 的**形态**：`toolbox_compare.mjs` 用 `Number(...)` 解析，`"5."` → `5` ⇒ **数值对拍不受影响**；受影响的是逐字比对 fprintf 文本的用例与人眼输出。基线 §5.1 实测：3223 条用例中输出侧 `%g`/`%i`/`%e` 命中 **0**。
- B 影响的是**抛错**：基线 §5.1「复数与整数 conversion 同现」命中 **0** 条 ⇒ 修复不会让任何用例由 PASS 变 FAIL；§5.2 实测 `toolbox/**/*.m` 12 个文件用 `%d`/`%g`，**无一处传复数**。

---

## §5 处置（本次改动，P11）

### §5.1 A 段（改后 `format.rs:585-652`）

- `format_float_general(value, precision, uppercase, alternate)`：
  ① `p = precision.max(1)`（C 语义：`%.0g` 视作 1）；
  ② **先做科学计数法** `format!("{:.*e}", p-1, value)` ——舍入与指数一次拿到，
     再 `split_scientific`（`:655`）读出 `(mantissa, exponent)`；
     **不用 `value.abs().log10().floor()`**：`9.9999995` 这类"舍入进一位"的值会判错形态（同 K48 的判据教训——判据要用真实舍入结果）；
  ③ 形态选择：`exponent < -4 || exponent >= p` 走指数，否则定点；
  ④ 指数形态：`mantissa` 去尾零 + `format_exponent`（`e+06`/`e-05`/`e-300`）；
  ⑤ 定点形态：把 `p` 位有效数字**按指数位置插小数点**（因此有效位数恒定 = `p`，1/3 变成 `0.333333`）；
  ⑥ `alternate`（`#`）：不去尾零、且保证有小数点 ⇒ `%#g` 5 = `5.00000`；
  ⑦ `value == 0.0` 单列：`alternate` 给 `0.00000`，否则给 `0`（`%.17g` 的 0 也是 `0`）。
- 删除旧 `trim_trailing_zeros(text, keep_exponent)`，换成 `strip_trailing_zeros`（`:685`）：
  去尾零后**若最后一位是 `.` 就一并去掉**（旧判断 `end > dot_idx + 1` 是 `5.` 的根因）。
- `format_float`（`:573`）的 `alternate` 兜底收窄为 `matches!(conversion, 'f' | 'F')`（`%g` 的 `#` 已在下游处理）。

### §5.2 A′ 段（改后 `format.rs:556-559`）

- `'e' => normalize_exponent(&format!("{magnitude:.prec$e}"), false)`、`'E' => …(…, true)`；
- `normalize_exponent`（`:675`）复用 `split_scientific` + `format_exponent`，把 `5.000000e0` → `5.000000e+00`。

### §5.3 B 段（改后 `format.rs:757` 上方 + 7 个取值点）

- 新增 `numeric_real_part(value) -> Value`：`Value::Complex(re, _im) => Value::Num(re)`，其余原样；
- 在 **7 个数值 conversion 臂**的**取值阶段**统一调用：`:285`(`d/i`) `:300`(`u`) `:306`(`o`) `:320`(`x`) `:334`(`X`) `:348`(`b`) `:362`(`f/e/g`)；
- **三个 `value_to_*` 的 `other => Err` 兜底分支一字未改**（其它类型仍要拒）——
  因此"三条报错都收敛"是**结构性**结论：`Complex` 不再命中任一兜底，而不是"碰巧不报了"。
- `%s`/`%c` 不取值转换（`%s` 对复数仍走 `value_to_string` → `1.5-2i`，见既有 test `percent_s_numeric_and_complex_ignore_display_format`）。

---

## §6 三列对照：MATLAB 原文 ／ TL 修后 ／ 判定

> **口径变更说明（2026-12-07 18:5x）**：本节原先写成「**不模仿**」，现按 Leader 裁定改为**三分类**——`对齐` ／ `TL 扩展` ／ `known-diff（待裁决）`。
> 「不模仿」这个措辞被撤销：它把"我们决定不做"和"我们做不到"混在一起，无法验收。每格必须给出 **MATLAB 原文** 与 **TL 修后原文** 两列，再给判定。

| 现象 | MATLAB 原文（`-batch` 实测） | TL 修后 | 判定 |
|---|---|---|---|
| `%d` 配非整数 2.5 | `2.500000e+00` | `2.500000e+00` | **对齐**（修前 TL 给 `2`，是截断；现已退化为 `%e`） |
| `%d` 配 2^63 / 1e19 / 1e20 | `9.223372e+18` / `1.000000e+19` / `1.000000e+20` | 同左 | **对齐**（修前 TL 饱和成 `9223372036854775808`） |
| `%u`/`%x`/`%X`/`%o` 配负值（-3、int32(-5)） | `-3.000000e+00` / `-5.000000e+00` | 同左 | **对齐**（修前 `%u` 报非负错、`%x/%X` 无符号回绕、`%x -3` 直接 `<ERROR>`） |
| `%d` 配 `Inf`/`-Inf`/`NaN` | `Inf` / `-Inf` / `NaN` | 同左 | **对齐**（修前 `<ERROR>`） |
| `%d [1 2.5 3]`（向量逐元素） | `12.500000e+003` | 同左 | **对齐**；形态是「**逐元素各判后按序拼接、无分隔**」，不是第三种输出格式 |
| `%d` 配复数 `1+2i` | `1`（取实部） | `1` | **对齐**（修前报 `expected numeric argument, got Complex(1.0, 2.0)`） |
| `%-10.2d` 配 2.5 | `len=10`，`hex = …30 30 20 20`（**2 个尾空格**） | `"2.50e+00  "`（10 字符） | **对齐**；canary 曾期望 11 字符（**断言抄错 1 个空格**，已按用户裁决 A 改正并复验，见 §7.3） |
| `%-8.2d` 配 2.5 | `len=8`（**0 个尾空格**），`%-8.2d` 配 -2.5 `len=9` | 8 ／ 9 字符 | **对齐**（同上，该条期望也曾在 canary 里多抄 1 空格，已改正） |
| `%b` 配任意值（含复数） | **空串**（MATLAB R2026a 无 binary conversion） | `%b` 是 TL 扩展，按实部输出 | **TL 扩展，不对齐，也不得删**（删扩展属产品决策，非对齐修复） |
| `%s` 配复数 | `1+2i` | `1+2i` | **对齐**（本次未动） |

**判定总数**：上表 10 行中 **对齐 9 行 / TL 扩展 1 行 / known-diff 0 行**。
⇒ 本任务范围内**没有遗留 known-diff**；`%b` 是唯一不对齐项，且方向是"TL 比 MATLAB 多支持一种 conversion"，**不是缺陷**。

---

## §7 构建与实测

### §7.1 阶段一：构建 exe（2026-12-07 17:59:57–18:24:16）

| 项 | 值 |
|---|---|
| 命令（原样） | `cargo build -p tl-cli`（默认并行、**无任何 env**、未加 `-j`；前置 `cargo clean -p runmat-runtime`） |
| exit | **0**（真实整数）；脚本墙钟 1,458.7 s；cargo 自报 `Finished dev profile … in 24m 11s` |
| 重编覆盖 | 13 个 crate：`runmat-runtime` → `runmat-native-codegen` → `runmat-accelerate` → `runmat-native-executor` → `runmat-vm` → `runmat-jit` → `runmat-static-analysis` → `runmat-core` → `tl-kernel` → `tl-interpreter` → `tl-toolbox` → `tl-commands` → `tl-cli`；**第三方（hdf5/nalgebra）未重编**（`build\hdf5*` 构建前后均 30 个） |
| exe | `target\debug\tensorlab.exe` **180,701,184 B / 18:23:54 / `A9E30D4203BF496A8DA626E7C9A90F325AFE5EDD59C5D6B09F660E458D34D6EE`**；`deps\tensorlab.exe` 同 size/同 sha（同一文件两个路径） |
| PDB | `deps\tensorlab.pdb` **1,146,990,592 B = 1,093.9 MB** @18:23:57 |
| 同树判定 | 旧 exe `20C8F661…BFB7DA` / 181,099,008 B / 13:28:13 ⇒ **sha 全不同、size −397,824 B、mtime 晚于起编** ⇒ 真新产物（台账已标 `superseded`） |
| 源码零改动自证 | `format.rs` `5278034E…B1A00A4` / 49,053 B / 15:45:15；canary `A6FE88BD…F7C6C8C5` / 16,185 B / 15:45:40（构建窗口内无任何源码写入） |
| 冒烟 | `tensorlab --version` → stdout `TensorLab 0.7.0 (kernel: RunMat 0.6.2)`，stderr 0 字节，12 s 内自行退出（`Start-Process` 下 `ExitCode` 取空，**不猜为 0**） |

### §7.2 阶段二：`cargo test`（18:26:34–18:43:29）

命令：`cargo test -p tl-kernel --test printf_format_g --test roots_cubic --test k2_scalar_colon --test k44_arity --test no_fake_echo_semantics -j 1`（`-j 1` 必带，理由见 `docs/kernel-notes.md` 坑 37；零 env）

| target | 结果（原文） |
|---|---|
| `k2_scalar_colon` | `ok. 8 passed; 0 failed; 1 ignored`（23.33 s）；ignored = `scalar_read_forms_outside_colon_path_are_still_missing`（K2 残留，非本次引入） |
| `k44_arity` | `ok. 7 passed; 0 failed`（6.61 s） |
| `no_fake_echo_semantics` | `ok. 6 passed; 0 failed`（4.55 s） |
| `printf_format_g` | **`FAILED. 9 passed; 1 failed`**（13.82 s） |
| `roots_cubic` | **未运行**（cargo 遇首个红 target 即停）→ 18:53 单独补跑：`ok. 5 passed; 0 failed`，exit=0，1.49 s |

**合计**：`35 passed / 1 failed / 1 ignored`，`exit=101`、`elapsed=1015.2s`。（本次为**修前**一轮，保留作对照；修后复验见 §7.2.1）

### §7.2.1 复验（用户裁决 A 改正断言之后，19:27:17–19:33:18）

同一命令、`-j 1`、零 env：**`exit=0`，elapsed 361.3 s**，日志 `C:\Users\admin\AppData\Local\Temp\tl_build2\j1_{out,err,meta}.txt`。

| target | 原文 |
|---|---|
| `k2_scalar_colon` | `ok. 8 passed; 0 failed; 1 ignored`（9.07 s） |
| `k44_arity` | `ok. 7 passed; 0 failed`（4.16 s） |
| `no_fake_echo_semantics` | `ok. 6 passed; 0 failed`（2.42 s） |
| **`printf_format_g`** | **`ok. 10 passed; 0 failed`**（2.52 s） |
| `roots_cubic` | `ok. 5 passed; 0 failed`（3.17 s） |

**合计 `36 passed / 0 failed / 1 ignored`，5 个 target 全部跑完。** 判据四条全中（5 target 全跑完 / 36-0-1 / `printf_format_g` 10 passed ⇒ **13 条 case 全部执行** / 其余 4 个 5·8+1ign·7·6）。
构建侧 `Finished test profile … in 5m 35s`，只重编 test target + 重链 1 个 bin（`printf_format_g-9b598d523b5ccdf4.exe` 180,597,760 B @19:32:44）。**成本：预估 4–5 min，实测 6 min —— 一并记下。**


### §7.3 唯一的红，以及它为什么不是实现缺陷

失败原文：`printf_format_g.rs:174`，case `wl10_2d`，`left = "2.50e+00  "`（10 字符）vs `right = "2.50e+00   "`（11 字符）。

- **MATLAB 两次独立实跑**：14:47 哨兵法（`.tmp\kfixprintg\ml_boundary.log:36` → `len=10|[2.50e+00  ]`）与 18:46 `strlength`+十六进制（`.tmp\kfixprintg\ml_leftalign.log` → `hex=…30 30 20 20`）**均为 10 字符 / 2 个尾空格**。
- **实现路径**：`format.rs` `apply_width` L763 提前返回 / L770 `pad_len = width − total` / L771-778 左对齐补空格 ⇒ `%-10.2d` = 8 + 2 = 10，**与 MATLAB 逐字节一致**。
- **判定**：`:283/:284` 两条期望各多写 1 个尾空格（其余 11 条透传期望算术全对），属 **canary 自身抄错**，不是实现 bug、不是容差、不是 MATLAB 版本差异。详见 `docs/review/2026-12-07-printf-g-failure.md`（含 13 条 `want-len` 逐条核对、实现侧行号、成本估算）。
- **状态**：**已按用户 2026-12-07 裁决 A 改正并复验全绿**。两处字面量 `:283/:284` 由 11/9 字符改为 **10/8 字符**（hex 证据见 `docs/review/2026-12-07-printf-g-failure.md` §13.2）；`printf_format_g` 复验 **10 passed / 0 failed** ⇒ §7.3 这条红由"静态判定"转为"**动态证明**"。
- **文件三元组**：`printf_format_g.rs` `A6FE88BD…F7C6C8C5` / 16,185 B / 356 行 → **`E806FCB62A2422E2910676CC2683755757970E43C8D7183BFFF44062D8697FED` / 16,724 B / 363 行**（`ReadAllLines`；增量全部来自勘误注释）。
- **`format.rs` 未改动**（仍 `5278034E…B1A00A4` / 49,053 B / 1,456 行）；`tensorlab.exe` 未变（仍 `A9E30D42…D34D6EE` / 180,701,184 B / 18:23:54）。
- **裁决原话**：用户 **2026-12-07 裁决 A**（"批准改，跑 36/0/1"）。**改断言属敏感操作，已获用户单项批准；期望值与两份既有证据矛盾、实现侧未改动，故不属「改尺子让失败消失」。**
- **交叉引用**：两条诚实性说明（`9 passed` 不覆盖 `:283` 之后、9 条 case 无动态证据 → 已获动态证明）见 `2026-12-07-printf-g-failure.md` **§11**（该节写在"失败"语境里，故不搬入本报告）。

---

## §8 复现清单

| 用途 | 命令/文件 |
|---|---|
| A/A′/R 改动前现场 | `…p7-fixed-133025.exe run .tmp\kfixprintg\probe_a.m` → `.tmp\kfixprintg\a.log` |
| B 改动前现场（逐条独立进程） | `.tmp\kfixprintg\b\*.m` → `.tmp\kfixprintg\b.log` |
| MATLAB 补采真值 | `MATLAB.exe -batch "run('<tmp>/mlprobe/probe.m')"` → `.tmp\kfixprintg\ml_extra.log` |
| canary | `cargo test -p tl-kernel --test printf_format_g` |
| 互不干扰回归 | `cargo test -p tl-kernel --test roots_cubic --test k2_scalar_colon --test k44_arity --test no_fake_echo_semantics` |

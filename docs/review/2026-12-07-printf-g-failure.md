# `printf_format_g` 阶段二唯一红：`wl10_2d` 根因报告

- 任务：`TL-FIX-PRINTF-G`
- 日期：2026-12-07
- 结论：**实现正确，测试期望写错（两条，各差 1 个尾空格）。`format.rs` 不需要改。**

## 1 现象

阶段二 `cargo test -p tl-kernel --test printf_format_g --test roots_cubic --test k2_scalar_colon --test k44_arity --test no_fake_echo_semantics -j 1`：

- `exit=101`、`elapsed=1015.2s`、`end=2026-12-07 18:43:29`（`g1…h1_meta.txt`）
- 逐 target：`k2_scalar_colon` 8 passed / 1 ignored；`k44_arity` 7 passed；`no_fake_echo_semantics` 6 passed；`printf_format_g` **9 passed / 1 FAILED**；**`roots_cubic` 未运行**（cargo 遇首个红 target 即中止）。

失败原文（`h1_out.txt`）：

```
---- rule_degenerate_branch_passes_flags_width_and_precision_through stdout ----
thread '…' panicked at crates\tl-kernel\tests\printf_format_g.rs:174:9:
assertion `left == right` failed: case wl10_2d: got "2.50e+00  ", MATLAB says "2.50e+00   "
  left: "2.50e+00  "
 right: "2.50e+00   "
error: test failed, to rerun pass `-p tl-kernel --test printf_format_g`
```

## 2 最小复现

```
sprintf('%-10.2d', 2.5)
```

- TL（`left`）：`"2.50e+00  "` —— 8 + **2** = **10** 字符
- 测试期望（`right`）：`"2.50e+00   "` —— 8 + **3** = **11** 字符

## 3 真实输出原文

### 3.1 MATLAB R2026a 重采（本轮，2026-12-07 18:46，`exit=0`，14.2 s）

脚本 `.tmp\kfixprintg\ml_leftalign_probe.m`（`83EFD860…9FB3668`，405 B），日志 `.tmp\kfixprintg\ml_leftalign.log`（`655FE9E1…7687CFAB`，341 B），逐字符十六进制：

```
CASE|p2p5_l8  |len=8 |[2.50e+00]    |hex=32 2E 35 30 65 2B 30 30
CASE|p2p5_l10 |len=10|[2.50e+00  ]  |hex=32 2E 35 30 65 2B 30 30 20 20
CASE|m2p5_l8  |len=9 |[-2.50e+00]   |hex=2D 32 2E 35 30 65 2B 30 30
CASE|m2p5_l10 |len=10|[-2.50e+00 ]  |hex=2D 32 2E 35 30 65 2B 30 30 20
CASE|p2p5_l10e|len=10|[2.50e+00  ]  |hex=32 2E 35 30 65 2B 30 30 20 20
```

⇒ `%-10.2d` 2.5 = **10 字符、`20 20` 两个尾空格**；`%-8.2d` 2.5 = **8 字符、无尾空格**。

### 3.2 既有历史取证（14:47:13，同一结论）

`.tmp\kfixprintg\ml_boundary.log`（`9631AD53…6ED3BED15`，1,490 B）第 33–37 行：

```
# 哨兵坐实 %-8.2d（2026-12-07 14:47:13）
OK|p2p5_l8 |len=8 |[2.50e+00]
OK|p2p5_l8b|len=9 |[-2.50e+00]
OK|p2p5_l10|len=10|[2.50e+00  ]
```

⇒ **两次独立 MATLAB 实跑（14:47 与 18:46）、两种取值方式（哨兵 `[...]` 与 `strlength` + 十六进制），结论一致。**

## 4 期望值出处（可追）

| 环节 | 位置 | 内容 | 判定 |
|---|---|---|---|
| MATLAB 原始日志 | `.tmp\kfixprintg\ml_boundary.log:36` | `OK|p2p5_l10|len=10|[2.50e+00  ]` | **2 空格**（真值） |
| 证据汇总表 | `docs/review/2026-12-07-K52-printf-format-g-evidence/ml_integer_degeneracy.md:82`（`EFFC219D…CAE1B54`） | `| %-10.2d | 2.50e+00␣␣ | 左对齐 |` | **2 空格**（与真值一致） |
| 测试断言 | `crates/tl-kernel/tests/printf_format_g.rs:283`（`A6FE88BD…F7C6C8C5`） | `("wl10_2d", "2.50e+00   ", …)` → `hex = 32 2E 35 30 65 2B 30 30 20 20 20` | **3 空格（与上两行矛盾）** |
| 测试断言 | 同文件 `:284` | `("wl8_2d", "2.50e+00 ", …)` → `hex = … 20`（9 字符） | **1 空格（真值为 0，8 字符）** |

**期望值是手写进断言的，并且在落笔那一刻就与自己的两份证据（raw log 与汇总表）不一致 —— 不是"证据不足"，是"证据在场却被抄错"。**

逐条核对 13 条透传期望（`want-len` 与算术）：280→8 ✓、281→7 ✓、282→10 ✓、**283→11 ✗**、**284→9 ✗**、285→10 ✓、286→9 ✓、287→8 ✓、288→8 ✓、290→10 ✓、291→10 ✓、292→10 ✓、293→9 ✓。
⇒ **只有两条"正数左对齐"多抄了 1 个空格；两条负数左对齐（292/293）算术自洽、没有错。** 这也是为什么错得隐蔽：同一测试里正负两半，一半对一半错。

## 5 实现侧定位（只读，未改动）

`third_party/runmat/runmat-runtime/src/builtins/common/format.rs`（`5278034E…B1A00A4`）：

- `format_float`（L532）→ `apply_width(sign, String::new(), body, flags, width, zero_pad_allowed)`（L604），其中 `zero_pad_allowed = flags.zero_pad && !flags.left_align`（L603）。
- `apply_width`（L750–797）：
  - L760–761 `total_len = sign.len() + prefix.len() + digits.len()`、`target_width = width.unwrap_or(0).max(0)`
  - L763 `if target_width <= total_len` ⇒ **原样返回、不补空格**
  - L770 `pad_len = target_width - total_len`
  - L771–778 `if flags.left_align` ⇒ 内容 + `pad_len` 个空格
- 整数退化分支在 5 个臂（`d|i`/`u`/`o`/`x`/`X`）里调 `format_float(float_value, 'e', flags, width, precision, false)`，**没有另写填充逻辑**。

⇒ 对 `sprintf('%-10.2d', 2.5)`：`body = "2.50e+00"`（8）、`target_width = 10`、`pad_len = 2` ⇒ 输出 10 字符，**与 MATLAB `hex=…20 20` 逐字节一致**。
对 `sprintf('%-8.2d', 2.5)`：`8 <= 8` ⇒ L763 提前返回、0 空格 ⇒ 8 字符，**与 MATLAB `len=8` 一致**。

## 6 定论

**实现正确；两条断言（`printf_format_g.rs:283`、`:284`）各多写 1 个尾空格，属"断言单方写错"（transcription error），不是实现 bug、不是容差问题、不是 MATLAB 版本差异。**

三条独立证据同向：
1. MATLAB 本轮重采（`strlength` + 十六进制）：10 字符 / `20 20`；
2. MATLAB 历史取证（14:47 哨兵法）：`len=10|[2.50e+00  ]`；
3. 代码路径 `apply_width` L763/L770/L771-778 推出 10 字符。

## 7 修法草案（**待 Leader 批准，尚未执行**）

只改两处字面量（`format.rs` 一字不动）：

```rust
("wl10_2d", "2.50e+00  ",  "sprintf('%-10.2d', 2.5)"),   // 3 空格 → 2 空格
("wl8_2d",  "2.50e+00",    "sprintf('%-8.2d', 2.5)"),    // 1 空格 → 0 空格
```

同时把这两格的**真值来源**写进 case 注释（`ml_boundary.log:34/36` + `ml_leftalign.log`），避免下次再从记忆里抄。

### 为什么改完会通过（推理，不是断言）

- 13 条中 11 条已通过（本轮 `9 passed` 里包含它们中的多数，另 3 条在 283 之前已过：280/281/282），说明这条测试的其余格子与实现一致；
- `wl10_2d`/`wl8_2d` 是**唯一两处与两份证据同时矛盾**的期望值；
- 改后期望 = MATLAB 实跑原文 = 实现现输出 ⇒ 该用例逐字成立；
- `roots_cubic` 未跑，必须在下一轮**跑到**并给出 5 passed，才算 `36/0/1`。

## 8 成本（修正 Leader 的 45 min 估计，附依据）

改的是 `crates/tl-kernel/tests/printf_format_g.rs`：

- **不触碰 `runmat-runtime` / `format.rs`** ⇒ 无 26 min 的 runtime 重编、无 hdf5 牵连；
- `tl-kernel` lib（test profile）已在 18:27 建好、fingerprint 新鲜；
- 只有这一个 integration test crate 需要重编 + 重链（单 bin，`-j 1`，link WS 约 8 GB，约 2–3 min），随后 5 个 target 执行约 1 min。

⇒ **约 4–5 分钟可出结论，不需要占用 build3 窗口。** 但"是否改期望"必须 Leader 批准，且**不得把这条改动的理由写成"迁就实现"**——理由是"实现与两次 MATLAB 实跑逐字节一致"。

## 9 台账补记

- 阶段二：`exit=101 / 1015.2s / 18:43:29`；
- `k2_scalar_colon` 8 passed + 1 ignored（`scalar_read_forms_outside_colon_path_are_still_missing`，K2 残留，非本次引入）；
- `k44_arity` 7 passed；`no_fake_echo_semantics` 6 passed；`printf_format_g` 9 passed + 1 failed；
- **`roots_cubic` 未运行**（cargo 遇红中止）——**不得写成"未通过"或"通过"**。

## 10 补跑 `roots_cubic`（2026-12-07 18:53，Leader 裁定②，纯执行、不动文件）

`cargo test -p tl-kernel --test roots_cubic -j 1` ⇒ **exit=0**，总用时 **6.4 s**（`Finished test profile … in 4.56s`，测试执行 `finished in 1.49s`），未重编（复用 18:42:07 的 bin）。

```
running 5 tests
test complex_coefficient_cubic_still_returns_roots ... ok
test dispatch_branches_have_distinct_fingerprints ... ok
test cubic_roots_are_actual_roots ... ok
test other_degrees_unchanged ... ok
test triple_root_stays_exact ... ok

test result: ok. 5 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 1.49s
```

stderr 仅 4 组既有 `deprecated` 警告（`runmat-gc` / `runmat-execution-artifact` / `runmat-accelerate`），与本改无关。

**六项合计（全部已跑）**：`k2_scalar_colon` 8 + 1 ignored ／ `k44_arity` 7 ／ `no_fake_echo_semantics` 6 ／ `printf_format_g` 9 passed + **1 FAILED** ／ `roots_cubic` **5 passed** ⇒ **35 passed / 1 failed / 1 ignored**（修前；修后目标 36/0/1）。

## 11 两条诚实性说明（Leader 要求，不许与结论合并）

### 11.1 `9 passed` 不覆盖 `:283` 之后；且"只有 2 条错"目前只是静态结论

`rule_degenerate_branch_passes_flags_width_and_precision_through` 是**一个** test 函数、内含 **13 条 case**，按序断言。panic 发生在第 4 条：

| 状态 | 行号 | case |
|---|---|---|
| 已执行、通过 | 280 / 281 / 282 | `w_2p5` / `w5_1d` / `w10_2d` |
| **当场失败** | 283 | `wl10_2d` |
| **从未执行**（9 条） | 284 / 285 / 286 / 287 / 288 / 290 / 291 / 292 / 293 | `wl8_2d` / `w0_10_2d` / `plus_2d` / `hash_2d` / `hash0_2d` / `plusw_m2p5` / `w_m2p5` / `wl_m2p5` / `wl8_m2p5` |

（Leader 消息里写"10 条"，按文件逐条数为 **9 条**。）

**两个"9"含义不同、不可互相顶替**：输出里的 `9 passed` 是**另外 9 个 test 函数的通过数**（该文件共 10 个 test 函数），不是"13 条 case 里过了 9 条"。

⇒ 因此"只有 283/284 两条错"是**静态字符数核对**结论（§4 的 `want-len` 表）；284–293 那 9 条的正误**目前无任何动态证据**。改后必须由"**13 条全部执行且全绿**"做动态证明。**两件事分开写，不得合并成"已验证 13 条"。**

### 11.2 两个字面量的来历

`printf_format_g.rs:283/:284` 由 **numeric-core-lead 本人在 2026-12-07 15:45:40** 重写 canary 时手写（该文件 `A6FE88BD…F7C6C8C5`、16,185 B、mtime 15:45:40）。当时手边两份证据均为 2 空格／0 空格：`ml_boundary.log:36`（`len=10|[2.50e+00  ]`，采集于 14:47:13）与 `ml_integer_degeneracy.md:82`。
**不能证明它复制自哪一行**，也不做归因美化：**落笔时多打了一个空格；MATLAB 从未产出过 11 字符的这一格。**

一句话定性：**手抄尾空格 —— 非 MATLAB 口径差异、非容差、非版本差异。**

## 12 纪律状态（截至 18:53）

`printf_format_g.rs` 一字未改（sha 仍 `A6FE88BD…F7C6C8C5`）；`format.rs` 一字未改（`5278034E…B1A00A4`）；未加 `#[ignore]`、未调 tol、未跳过该 test。断言修改**等待用户门批准**。
> **本节的"一字未改"状态在 §13 之后失效**：19:2x 获用户批准后已改两处字面量，`format.rs` 仍一字未改。

## 13 修复执行与复验（用户裁决 A，2026-12-07 19:2x）

### 13.1 裁决

用户 **2026-12-07 裁决 = A**（点名"批准改，跑 36/0/1"），经 Leader 19:2x 转达放行。

**边界说明（原话照录）**：**改断言属敏感操作，已获用户单项批准；期望值与两份既有证据矛盾、实现侧未改动，故不属「改尺子让失败消失」。**

### 13.2 改动（两处字面量 + 一段勘误注释，其余一字未动）

| 位置 | 改前 | 改后 |
|---|---|---|
| `wl10_2d` want | 11 字符，`[2.50e+00   ]`，hex `32 2E 35 30 65 2B 30 30 20 20 20` | **10 字符**，`[2.50e+00  ]`，hex `… 20 20` |
| `wl8_2d` want | 9 字符，`[2.50e+00 ]`，hex `… 30 20` | **8 字符**，`[2.50e+00]`，hex `… 30 30` |

- 其余 11 条 `want-len` **逐条复核未变**：8 / 7 / 10 / 10 / 8 / 10 / 9 / 8 / 8 / 10 / 10 / 10 / 9（含两条负数左对齐）。
- `check_cases_exact`（原 `:156-176`）**一字未动**。
- 该 test 函数 doc 注释末尾新增勘误块（三处真值出处 + "15:45:40 手抄多打 1 个尾空格" + "用户裁决 A 批准改正、`format.rs` 未改动"），原有语义说明未改写。

**文件三元组**：`A6FE88BD7484A8FBF9B5DAF3D2E9A46817E871072266FF27189B0777D7F6C8C5` / 16,185 B / 356 行 → **`E806FCB62A2422E2910676CC2683755757970E43C8D7183BFFF44062D8697FED` / 16,724 B / 363 行**（`ReadAllLines` 口径；+539 B、+7 行全部来自勘误注释）。
`format.rs` 仍 **`5278034E29A94B6611CB19B0AA18B84640D71A1A26654BD9ECEC6DCF9B1A00A4`**（未改）。`tensorlab.exe` 仍 `A9E30D42…D34D6EE`（测试不改 exe）。

### 13.3 复验（同一条 5-target，`-j 1`，零 env）

`cargo test -p tl-kernel --test printf_format_g --test roots_cubic --test k2_scalar_colon --test k44_arity --test no_fake_echo_semantics -j 1`
**exit=0**，elapsed **361.3 s**（19:27:17 → 19:33:18）；日志 `C:\Users\admin\AppData\Local\Temp\tl_build2\j1_{out,err,meta}.txt`。
构建侧：`Compiling tl-kernel` → `Finished test profile … in 5m 35s`，只重编 test target + 重链 1 个 bin（`printf_format_g-9b598d523b5ccdf4.exe` 180,597,760 B @19:32:44）。**成本更正如实**：预估 4–5 min，实际 **6 min**。

| target | 原文 |
|---|---|
| `k2_scalar_colon` | `ok. 8 passed; 0 failed; 1 ignored`（9.07 s） |
| `k44_arity` | `ok. 7 passed; 0 failed`（4.16 s） |
| `no_fake_echo_semantics` | `ok. 6 passed; 0 failed`（2.42 s） |
| **`printf_format_g`** | **`ok. 10 passed; 0 failed`**（2.52 s）——`rule_degenerate_branch_passes_flags_width_and_precision_through ... ok` |
| `roots_cubic` | `ok. 5 passed; 0 failed`（3.17 s） |

**合计 `36 passed / 0 failed / 1 ignored`，5 个 target 全部跑完（exit=0）。**

### 13.4 四条判据逐条核

| # | 判据 | 实测 |
|---|---|---|
| ① | 5 个 target 全部跑完（不许遇红中止） | 5 条 `test result` + 5 条 `Running` + exit=0 ⇒ **满足** |
| ② | 合计 36 / 0 / 1 | **满足**（脚本对 5 条 `test result` 累加校验） |
| ③ | `printf_format_g` = 10 passed / 0 failed | **满足** ⇒ 13 条 case **全部执行**（§11.1 说的"静态结论"至此获得**动态证明**） |
| ④ | 其余 4 个 = 5 / 8+1ign / 7 / 6 | **满足** |

### 13.5 修正 §11.1 的措辞

§11.1 当时声明"284–293 那 9 条的正误**无动态证据**"。**复验后这 9 条已全部执行且全部通过**，故"只有 283/284 两条错"现在**有动态证据支撑**（`printf_format_g` 10 passed / 0 failed）。
两个"9"的区分仍然有效、必须保留：**`9 passed`（旧）＝ 9 个 test 函数**；**`10 passed`（新）＝ 10 个 test 函数**；13 条 case 始终在**同一个** test 函数内顺序断言。

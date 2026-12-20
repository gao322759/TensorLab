# 待批材料：`adversarial.rs` 三条标量入参断言（K2 P8 并入后已 stale）

- **状态：待用户裁决。本文件只是材料，不是决定；`crates\tl-commands\tests\adversarial.rs` 一个字未改。**
- 提出方：platform-eng-lead（测试体系归属方）。触发方：numeric-core-lead 2026-12-08 04:28 报告。
- 为什么需要用户批：**改测试 = 改尺子**。Leader 2026-12-08 04:35 明确"不批"，理由与推导质量无关——尺子变更必须用户本人授权，不能由"语义上应该这样"代替。
- **证据等级（必须与结论分开读）**：
  - **实测**：改前冻结 exe 的行为（numeric 的 CLI 侧跑，落盘 `.tmp\k2index\res_down_before\`），以及本组独立复算的 exe 三元组。
  - **静态推断（未跑）**：`Harness` 与 CLI 同内核路径、`indexing.rs` 新分支绕过报错路径、三个 `.m` 的 `x0(:)` 踩点 —— 这些**只到"静态"级**，不得写成"已确认必红"。
  - **未取得**：`cargo test` 侧的实测失败原文（等 Leader 给的 test 窗口），本文件以 `<PENDING-WINDOW>` 占位。

---

## 1 三条断言现状（行号取自本页撰写时的一面）

| # | 位置 | 测试函数 | 当前断言原文 | 现在期望什么 |
|---|---|---|---|---|
| 1 | `adversarial.rs:104-110` | `fmincon_rejects_scalar_and_handles_infeasible_constraints`（`:87`） | `assert_err(&h.run("x=fmincon(@(v) v^2,1);"), "fmincon scalar x0", "Slicing only supported on tensors")` | 报错且消息含 `Slicing only supported on tensors` |
| 2 | `adversarial.rs:144-149` | `lsqlin_handles_singular_and_infeasible_constraints`（`:114`） | `assert_err(&h.run("x=lsqlin(1,2);"), "lsqlin scalar", "Slicing only supported on tensors")` | 同上 |
| 3 | `adversarial.rs:561-565` | `stats_degenerate_cases`（`:447`，三条之一） | `assert_err(&h.run("p=mle(5);"), "mle scalar", "Slicing only supported on tensors")` | 同上 |

三处均**无 `#[ignore]`、无 `#[cfg]`**（全文 grep 零命中）⇒ 都是活断言。

## 2 改前冻结二进制的实测行为（不是推断）

被测 exe：`target\artifacts\tensorlab-printfg-614f2b43-20261207-211112.exe`
三元组：**180,756,480 B / 2026-12-07 21:11:12.646 / `614F2B43F23AB873029253778D60CF1874BBFB738297CCB714EFBD19CEFEA457`**（本组 2026-12-08 04:2x 独立复算，与 live `target\debug\tensorlab.exe` 全等）。

`.tmp\k2index\res_down_before\down_before_SUMMARY.txt` L10-12 原文：
```
cases5 | d01_fmincon_scalar_x0 | 0 | 0 | [VM 1112.0 ms]
cases5 | d02_lsqlin_scalar | 0 | 2 | [VM 306.0 ms]
cases5 | d03_mle_scalar | 0 | 5       0 | [VM 216.0 ms]
```
即三条**全部成功**（exit 0），无任何报错 ⇒ 与上表"期望报错"直接相反。

被测脚本原文（`.tmp\k2index\cases5\`，UTF-8 无 BOM、LF、末字节 `0A`）：
```
d01_fmincon_scalar_x0.m  34 B  3DA50A661FC7E0E8…   x = fmincon(@(v) v^2, 1);\ndisp(x)\n
d02_lsqlin_scalar.m      26 B  7EED5EF699E9E8F6…   x = lsqlin(1, 2);\ndisp(x)\n
d03_mle_scalar.m         20 B  6A9EC62DE4BA6A35…   p = mle(5);\ndisp(p)\n
```

## 3 为什么现在会"接受"：机制（静态，未跑）

1. `Harness::run`（`adversarial.rs:41-46`）= 写 `.m` → `tl_commands::run_file(...)`；文件头 `:10` 自述"与 CLI/demo 的真实执行路径一致" ⇒ **无旁路**，Rust 侧与 CLI 侧吃的是同一条执行链。
2. 报错串的出处在 `third_party\runmat\runmat-vm\src\interpreter\dispatch\indexing.rs`，而该文件 **L126-130** 已有 K2 标量分支：`// K2：标量是 1x1，(:)、(1,1)、(:,:)、(end)、([]) 全部合法。` + `if is_scalar_value(base) { return read_scalar_value_slice(base, dims, colon_mask, end_mask, numeric).await; }` ⇒ 报 `SliceNonTensor` 的老路径已被 early-return 绕过。
3. 三个被测函数正踩这条路：`toolbox\optim_fmincon\fmincon.m:29` `x = x0(:);`；`toolbox\optim_lsqlin\lsqlin.m:27` `d = d(:);`（`lsqlin(1,2)` 的 d 是标量）；`toolbox\stats_extra\mle\mle.m:22` `x = x(:);`。

## 4 语义依据：新期望从**定义**推出，与实现无关

| 用例 | 数学问题 | 闭式解 | 期望值 | 容差依据 |
|---|---|---|---|---|
| `fmincon(@(v) v^2, 1)` | min v²，起点 1 | v* = 0 | x ≈ 0 | 数值解有残差，且 `disp` 可能印科学计数 ⇒ `1e-6` |
| `lsqlin(1,2)` | min‖1·x − 2‖² | x* = 2 | x = 2 | 整数，可精确表示 ⇒ `1e-9` |
| `mle(5)` | 单观测正态 MLE | mu = 5；sigma = 0（n=1 无离差，sigma 退化） | p = [5, 0] | 整数 ⇒ `1e-9` |

**这条是本次改动的性质界定**：把尺子从「已作废的内核缺口（K2 未修时的标量切片限制）」改回「MATLAB 语义」，**不是**"实现跑成什么就把期望改成什么"。前者是校准，后者是作弊；两者动作长得一样，区别只在期望值能不能脱离实现独立推出——上表三行可以。

## 5 改动后断言草案（**未落地**，仅材料）

契约：脚本复用 `cases5` 原文（含末尾 `\n`），使 Rust 侧与 CLI 侧**输入逐字相同**，两半证据可交叉引用。

```rust
    // NAME-LEGACY: 名字里的 rejects 已过时——K2 P8（标量 x(:) 合法）后标量入参被接受；
    // 本用例断言的是「接受 + 值正确」，勿据名字恢复旧断言。
    let text = assert_ok(&h.run("x = fmincon(@(v) v^2, 1);\ndisp(x)\n"), "fmincon scalar x0");
    let xs = nums(&text);
    close(xs[0], 0.0, 1e-6, "fmincon scalar x0 value");
```
```rust
    let text = assert_ok(&h.run("x = lsqlin(1, 2);\ndisp(x)\n"), "lsqlin scalar");
    let xs = nums(&text);
    close(xs[0], 2.0, 1e-9, "lsqlin scalar value");
```
```rust
    let text = assert_ok(&h.run("p = mle(5);\ndisp(p)\n"), "mle scalar");
    let ps = nums(&text);
    close(ps[0], 5.0, 1e-9, "mle scalar mu");
    close(ps[1], 0.0, 1e-9, "mle scalar sigma");
```

三条硬约束（写进草案就是为了日后不被"优化"掉）：
- **必须保留 `assert_ok` 的返回值**并据其取值：`x = ...;` 分号结尾无输出，只写 `assert_ok(...)` 而丢弃返回值 = 把"必须成功"降级成"不报错"，属放宽尺子。
- **不得改用 `fprintf('%.17g')`** 来收紧公差：那会让 Rust 侧与 CLI 侧 stdout 不再可比，且值断言不该靠格式串兜。
- **函数名不改**（旧名唯一外部引用是 numeric 的 `docs\review\2026-12-08-K2-index-forms.md:189`），改用 `NAME-LEGACY:` 注释说明名不副实；该标记**只表示"名字与断言不一致、已核过、勿据名恢复"**，不表示"待改名"，也不做成门禁。

## 6 实测占位（等窗口）

| 项 | 状态 |
|---|---|
| `cargo test -p tl-commands --test adversarial --no-fail-fast` 实际输出 | `<PENDING-WINDOW>` |
| 三条失败消息原文（`assert_err` 打 `got {message:?}`，`report.error == None` 时经 `unwrap_or_default()` 为 `""`） | `<PENDING-WINDOW>`——静态可推 panic 文本为 `… expected error containing "Slicing only supported on tensors", got ""`，但**以实测为准** |

## 7 记账口径

三条一律标 `PRE-EXISTING-STALE-ASSERTION（K2 P8 并入后未同步）`：**不记 K2 回归，不记成 numeric 修好**。Leader 2026-12-08 04:35 已确认照此措辞，结单与看板保持同一口径。

## 8 请裁决事项（只此三项）

1. 是否批准把上面三条断言按 §5 草案改写（`assert_err` → `assert_ok` + 值断言 + 脚本加 `disp`）。
2. 若批准，是否同时接受"脚本改用 `cases5` 原文"（会使 Rust 侧与 CLI 侧输入逐字相同）。
3. 若不批准，是否接受"保持现状 + 登记为已知 stale"（此时该 target 会持续红，需在门槛统计里按 `PRE-EXISTING-STALE-ASSERTION` 单列）。

（未包含在请求内：扩用例 `lsqcurvefit`/`fminsearch`、改名、建立命名一致性门禁 —— 三项均已明确不做。）

---

## 9 附：草案字面量与 `cases5` 原文的字节核验（2026-12-08 04:3x，本组实跑）

§5 草案的字符串常量一旦落地，必须与 CLI 侧脚本**逐字节相同**，否则"两半可交叉引用"就是口头约定。本组按 `UTF8.GetBytes(字面量)` 对 `.m` 原始字节逐字节比对：

```
d01_fmincon_scalar_x0.m : literal_bytes=34 file_bytes=34 BYTE_IDENTICAL=True
d02_lsqlin_scalar.m     : literal_bytes=26 file_bytes=26 BYTE_IDENTICAL=True
d03_mle_scalar.m        : literal_bytes=20 file_bytes=20 BYTE_IDENTICAL=True
d03 FILE_HEX = 70 20 3D 20 6D 6C 65 28 35 29 3B 0A 64 69 73 70 28 70 29 0A
d03 LIT_HEX  = 70 20 3D 20 6D 6C 65 28 35 29 3B 0A 64 69 73 70 28 70 29 0A
```
⇒ 三个字面量（含末尾 `\n`）与 `.m` 文件字节全等；`CR=0`、无 BOM、末字节 `0A`。

**改前基准（供日后核"只改了这三处"）**：`crates\tl-commands\tests\adversarial.rs` 当前 = **30,650 B / 864 行（口径 B）/ CR=0 / `1A4BED117FF5BD4F5F7CAEF45AF59780C7911213F85FC227175F19D6D7402A72`**。本组本轮**未写该文件**（只读），此三元组即草案落地时的改前基准；注意本机无 git，故只能给基准值，不能给"未改动"的证明——若要证明，需改前的副本。

一处取证过程的自我更正（写清，不留暗坑）：首次核验 `d03` 时本组用 `-replace 'mle(5);\ndisp(x)'` 做替换，PowerShell 的 `-replace` 走正则 ⇒ 括号被当分组 ⇒ 替换未命中，得出 `BYTE_IDENTICAL=False`。改用显式字符串拼接重算后为 **True**（上面那行即重算结果）；前一次的 False 属本组脚本写错，不是文件差异。


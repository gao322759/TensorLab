# K48：`roots` 三次分支（Cardano）返回**非根值** —— 修数值正确性

- 日期：2026-12-07
- 作者：numeric-core-lead（L0–L2）
- 任务：`TL-L1-ROOTS-CUBIC`（A 部分：修数值正确性；B 部分 LAPACK 初评见 `2026-12-07-lapack-eig-feasibility.md`；A2 追加评估见 `2026-12-07-a2-pure-rust-schur-order.md` / `2026-12-07-a2-probe-results.md`）
- 缺口编号：`docs/gaps.md` **K48**（已登记，含"已修/修前实测/根因/修法/影响面/正交说明"）；内核笔记 `docs/kernel-notes.md` **坑 35**（已写，含两条判据陷阱）；vendor 补丁 `third_party/runmat/PATCHES.md` **P10**（已写，含边界声明与速查表行）

---

## §1 现象

`roots` 对三次多项式（实系数、且是"一实根 + 一对共轭复根"形态）返回的值**根本不是根**：
`polyval(p, roots(p))` 的量级是 **1**（不是 0），而**同一伴随矩阵交给 `eig` 求值是正确的**
（`eig([4 -6 4;1 0 0;0 1 0])` = `2, 1±1i` 正确）⇒ 错在 `roots` 的三次闭式分支，不在特征值求解器。

影响面：`roots` 是 `poly`、`residue`、`tf2zp`/`ss2zp`（`den → roots` 取极点）、`zpk` 等使用方的公共底座；
**三阶分母的 `tf2zp/ss2zp/zp2ss` 全部在错**。

## §2 最小复现（真实二进制，修前）

```powershell
# 冻结 exe（修前，含 P8/P9/P7/L8 超集，见 §7 归属声明）
target\artifacts\tensorlab-k44-e274fd2d-20261207-112909.exe run .tmp\k44\probe_polyval.m
```

`probe_polyval.m`：

```matlab
p=[1 -4 6 -4];
r=roots(p);
res=polyval(p,r);
fprintf('RESID %.17g\n', max(abs(res)));
```

## §3 真实输出原文（修前）

```text
RESID 1.2171612389003688
```

（另两条：`roots([1 -5 11 -15])` 同类；`roots([1 -4 6 -4])` 实测根为
`2.3660254038-0.2113248654i, 0.6339745962+0.7886751346i, 1.0000000000-0.5773502692i`，
真根应为 `2, 1±1i`。）

## §4 定论

**根因**：旧 `roots.rs` 的 `cubic_roots` 对 `-q/2 ± sqrt(Δ)` 一律用
`Complex64::powf(1.0/3.0)` 取**复立方根主值**。当 `Δ > 0` 时 `-q/2 - sqrt(Δ)` 是**负实数**，
其复立方根主值落在 `e^{iπ/3}` 方向，而正确做法是取**实数**立方根 `cbrt`（负实数的实数立方根仍为负实数）。
两个立方根取错分支 ⇒ `u·v ≠ -p/3` ⇒ 三个根全部偏离。

以 `[1 -4 6 -4]` 为例：`p = 2/3`、`q = -20/27`、`Δ = 108/729 > 0`，
`-q/2 + sqrtΔ = 0.75527`（正，`cbrt` 正常）、`-q/2 - sqrtΔ = -0.014537`（负，**主值取错**）。

**定论：这是数值缺陷（返回非根值），不是"顺序问题"，与极点顺序（`TL-ORDER-A-ROOTS`）正交。**

## §5 处置（本次改动）

`third_party/runmat/runmat-runtime/src/builtins/math/poly/roots.rs`：

1. **`solve_roots` 度 3 分派**（`:281-291`）：实系数（全 `im == 0`）→ `cubic_roots_real`；
   复系数 → **不再走判别式**，落到度 4+ 同一条「伴随矩阵 + Schur」路径（复系数下判别式分支不可靠）。
2. **新增 `real_cubic_coefficients`**（`:321-330`）：判定"四个系数全为实数且有限"，否则 `None`。
3. **新增 `cubic_roots_real(a,b,c,d: f64)`**（`:341-379`）替换旧 `cubic_roots`，按判别式三分支：
   - `Δ > 0`：实数 `cbrt` 得 `u,v`，一实根 `u+v` + 共轭对 `-(u+v)/2 ± i·√3/2·(u-v)`；
   - `Δ = 0`：`p=q=0` ⇒ **三重根闭式精确** `-shift`；否则 `y1 = 3q/p`、`y23 = -3q/(2p)`；
   - `Δ < 0`：三角式 `2√(-p/3)·cos(acos(arg)/3 - 2πk/3)`，全程实数。
4. 平移到无二次项：`shift = b/(3a)`，`x = y - shift`。

**刻意保留**：`Δ = 0` 的闭式分支（三重根保持**精确**、不打散）。这是与 MATLAB 的**故意不同**：
MATLAB 走 `eig(compan(p))` 给 `-0.99999671±5.6968e-6i`（偏移 6.6e-6），我们给精确 `-1,-1,-1`。
**红线：精度不得下降**，所以不允许"为了像 MATLAB"把度 3 也塞进实 Schur（见 §8 与度量陷阱文档）。

## §6 自检（编译前，独立于生产代码）

### §6.1 数学自检（`.probe/schur-order/src/bin/cubic.rs`，`cargo run --offline --bin cubic`）

11 条三次多项式（含三重根、零根、前导非 1、极端系数比、纯虚共轭对）**全部 `ratio ≤ 1e-12`**：

| 多项式 | `max|polyval|` | 尺度 | ratio | 判定 |
|---|---|---|---|---|
| `[1 -4 6 -4]` | 0.000e0 | 4.0e1 | 0.000e0 | OK |
| `[1 -5 11 -15]` | 5.024e-15 | 1.2e2 | 4.187e-17 | OK |
| `[1 3 3 1]`（三重根 -1） | 0.000e0 | 8.0e0 | 0.000e0 | OK |
| `[1 -3 3 -1]`（三重根 1） | 0.000e0 | 8.0e0 | 0.000e0 | OK |
| `[1 -6 11 -6]` | 0.000e0 | 1.2e2 | 0.000e0 | OK |
| `[1 3 2 0]`（含零根） | 2.220e-16 | 2.4e1 | 9.252e-18 | OK |
| `[7 -14 7 0]`（前导 7、重根） | 0.000e0 | 2.8e1 | 0.000e0 | OK |
| `[1 0 -1 0]` | 4.441e-16 | 2.0e0 | 2.220e-16 | OK |
| `[1 0 0 8]` | 1.986e-15 | 1.6e1 | 1.241e-16 | OK |
| `[1 -1000 1 -1]`（极端比） | 1.464e-7 | 2.0e9 | 7.318e-17 | OK |
| `[1 -2 5 0]` | 2.512e-15 | 3.236e1 | 7.763e-17 | OK |

三重根精确性：`[1 3 3 1]` → 最大偏差 **0.000e0（EXACT）**；`[1 -3 3 -1]` → **0.000e0（EXACT）**。

### §6.2 副本与真源码的机械比对（防"探针绿的是副本"）

`.probe/compare_copy.mjs` 从 `roots.rs` 与 `cubic.rs` 各自切出 `fn cubic_roots_real` 函数体（花括号配对），
仅做**别名归一**（`C::new(` → `Complex64::new(`、`Vec<C>` → `Vec<Complex64>`、行尾空白、缩进归一）后逐行比对：

```text
roots.rs  fn cubic_roots_real 行数 = 38
cubic.rs  fn cubic_roots_real 行数 = 38
RESULT: IDENTICAL (0 differing lines after alias normalization)
```

**必读声明**：**「`cubic.rs` 为 `roots.rs` 的机械副本，比对命令 `.probe/compare_copy.mjs` 与结果见本表；任何后续修改必须同步两边，否则该自检失效。」**

**为编成独立 bin 而做的全部改动（逐处列出，均不改变数值行为）**：

| # | 改动 | 为什么不影响数值 |
|---|---|---|
| 1 | `use num_complex::Complex64 as C;`（真源码用 crate 内 `Complex64`） | 类型别名，同一类型 |
| 2 | 函数体内 `Complex64::new(` 写为 `C::new(` | 同上，比对时已归一 |
| 3 | 返回类型写 `Vec<C>`（真源码 `Vec<Complex64>`） | 同上，比对时已归一 |
| 4 | 副本里没有 `real_cubic_coefficients` 与 `solve_roots` 的分派改动 | 副本只覆盖**数学函数体**；分派与实系数判定只能由真实构建 + canary 验证（见 §7） |

### §6.3 **自检覆盖边界（必读）**

> **本自检不能替代 `roots_cubic` 与真 exe 实跑。** 它证明的只是**公式（`cubic_roots_real` 函数体）**，不是**接线**：
> - **`real_cubic_coefficients`（实系数判定）无任何探针覆盖**；
> - **`solve_roots` 的度 3 分派（实系数 → `cubic_roots_real`；复系数 → 伴随矩阵 + Schur）无任何探针覆盖**。
>
> 这两处若要错，错法恰恰是"**静默**"的：例如本该落闭式的被塞进伴随矩阵，结果**仍然是根**（残差照样 ~1e-16），
> 探针与数学自检都不会叫，**只有 canary 的分派指纹断言与真 exe 实跑会叫**。
> ⇒ 因此 canary 里除"是根"外，必须有**分支指纹**断言（见 §7.1 第 5 个 test）。

## §7 构建、canary 与 exe 归属（已实测：2026-12-07 13:32–13:52）

- 构建窗口纪律：起 `cargo` 前 `Get-CimInstance` 核 `cargo/rustc` 为空；只 `cargo test -p tl-kernel --test roots_cubic`，
  **不建 bin、不 `cargo clean`**；跑完报"cargo 已退出"。
- canary：`crates/tl-kernel/tests/roots_cubic.rs`（**5 test**，见 §7.1 覆盖对照表）。

### §7.0 实测结果（本轮，原文）

#### §7.0.1 窗口与锚点

- 窗口核验：13:32:16 与 13:49:25 两次 `Get-CimInstance` 探测均 `cargo=0 rustc=0 link=0`。
- **锚点重算（重算时刻 13:32:16）**——与 13:16 那张表**逐项一致，无变化**：

| 文件 | SHA-256 | size | mtime | lines |
|---|---|---|---|---|
| `runmat-runtime/src/builtins/math/poly/roots.rs` | `E6218DB463C7926962AF3C6FC4ED8D5D09839A4234D91760A1C87921F9065DE6` | 26272 | 12:09:56 | 611 |
| `runmat-runtime/src/call/function_abi.rs` | `EBDF464CAB2DB14F5B2896244927161B7F8308842A8D70FC784DF0891FDE0B86` | 16426 | 07:29:32 | 424 |
| `runmat-vm/src/interpreter/dispatch/indexing.rs` | `7D3BB82B86A099067D208DB79F3E26F3F5CF701F3A809C11AEA7028093CAAA05` | 126536 | 01:10:39 | 3021 |
| `runmat-core/src/session/run.rs` | `E241508DCF025531B90EDE32538F1A13C89FE902343736CBF82CF34C9F742B9D` | 94099 | 12:21:14 | 2125 |
| `crates/tl-kernel/tests/roots_cubic.rs` | `6C69700AE3E02F559AACED5DB3C849B70E10B0E1A0D3EC02F1B8034D7ABE65D9` | 13974 | 13:15:33 | 297 |

  该 test 文件在首轮跑红后修正了字面量分隔符（见 §7.0.2），**修正后新锚**：
  `ED10F92C45FA0B508296043EDFA95A3EAE0553C4BBFBAB52C126E37C339767C1` / 14339 B / 13:45:25 / 303 行。

  即 §7.0.3 那个 **5/5 结果对应的文件字节**。此后只改了一处**文档注释**（`/// 10 条三次多项式` → `11 条`，
  数组里确实是 11 条），文件变为 `518307E3063B59A822BB2BECE19E0355E2828167A18CAD003A7637F58DA7ACF4` / 14339 B / 13:56:01 / 303 行
  ——**体量、行数不变，仅一个字符在注释里**（`let polys = [` 仍在 `:100`、`assert!(*resid <= 1e-12 * scale)` 仍在 `:116-117`）。
  若要**字节级复现**那次 5/5，用前一个 sha；语义上两者等价。

#### §7.0.2 首轮（13:37:30 → 13:41:51）：4 passed / 1 FAILED，exit=101

失败原文：

```text
thread 'cubic_roots_are_actual_roots' (11900) panicked at crates\tl-kernel\tests\roots_cubic.rs:76:5:
roots/polyval must not error: Some("Syntax error at position 26: expected '}' to close cell literal (found: '[') (expected: '}')")
test result: FAILED. 4 passed; 1 failed; 0 ignored; 0 measured; 0 filtered out
```

**根因不在实现、也不在断言**：`residual_report()` 生成 `.m` 脚本时按 MATLAB 习惯用**换行**作 cell 字面量的行分隔符，
而 **TensorLab 解析器只接受 `;`**。用现成 exe 只读探针钉死（未涉 cargo）：

| 探针 | 内容 | 真实输出 | exit |
|---|---|---|---|
| `.tmp\k48\cell_newline.m` | `polys = {\n  [1 -4 6 -4]\n  [1 3 3 1]\n};` | `Error: Syntax error at position 26: expected '}' to close cell literal (found: '[') (expected: '}')`（**与 Rust 侧报错逐字相同**） | 1 |
| `.tmp\k48\cell_semi.m` | `polys = {[1 -4 6 -4]; [1 3 3 1]};` | `2` / `8.8818e-16`（`numel` / `max|polyval|`） | 0 |

改法：只把生成脚本的分隔符换成 `;`（diff 全文见 `git`/任务交接；**断言与生产代码一字未动**），并在该函数上方写明
「TL 不吃换行当 cell 行分隔」+ 探针文件名，防后人重踩。
⇒ 这是 **L3 解析层的 MATLAB 兼容缺口**（已单独报给 runtime 侧登记），不是 P10 的缺陷。

#### §7.0.3 二轮（13:49:25 → 13:51:51）：5/5 全绿，exit=0

```text
running 5 tests
test complex_coefficient_cubic_still_returns_roots ... ok
test dispatch_branches_have_distinct_fingerprints ... ok
test cubic_roots_are_actual_roots ... ok
test other_degrees_unchanged ... ok
test triple_root_stays_exact ... ok

test result: ok. 5 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 1.64s
```

跑完 `cargo` 已退出（END 13:51:51）；**未 build bin、未 `cargo clean`**。

#### §7.0.4 exe 归属与同树判定（自己算，未采信转述）

- 本轮 canary **不产出 exe**；`target\debug\tensorlab.exe` 在测试前后**未变**：
  `SHA256=20C8F6614EF49DDD50E06783A4C128138061F7AB4048060451ACA69862BFB7DA`，size **181,099,008**，mtime **13:28:13**。
- 同树判定：**同树**。依据两条 ①五份锚的 mtime 全 ≤ `12:21:14` < 构建时刻 `13:28:13`；②`13:28:13` 之后全仓 `.rs`
  （排除 `target/`、`.probe/`）**零变动** ⇒ 该 exe 构建时的树 = 当前树 = 本 canary 所验的树。
- artifacts 里对应那颗：`target\artifacts\tensorlab-p7-fixed-20261207-133025.exe`（同 SHA-256、同 size、13:28:13）。

#### §7.0.5 真 exe 的行为证据（区分"代码改了"与"行为变了"）

| 项 | 修前 | 修后 |
|---|---|---|
| `max|polyval|(roots([1 -4 6 -4]))` | `1.2171612389003688`（`tensorlab-k44-e274fd2d-20261207-112909.exe`） | **`8.8817841970012523e-16`**（`tensorlab-p7-fixed-20261207-133025.exe`） |

即：不止单测绿，**真二进制上的残差从量级 1 掉到 1e-15**，1 ~ 15 个数量级的行为改变可复现。

预演 11 条三次（`.tmp\k48\residual_gen.m`，与 canary 生成脚本同构）全部满足 `max|polyval| ≤ 1e-12 × 尺度`，
最紧一条为 `RESID 10`（`[1 -1000 1 -1]`）：`1.2214117706133010e-7 / 1.9999960059980073e9 = 6.1e-17`。

### §7.1 canary 覆盖对照表（test 名 → 覆盖哪条分支 → 断言什么）

| # | test 名 | 覆盖分支 | 断言什么（失败即说明什么） |
|---|---|---|---|
| 1 | `cubic_roots_are_actual_roots` | **Δ>0 / Δ=0 / Δ<0 全三支（"是根"层）** | 11 条三次多项式 `max|polyval| ≤ 1e-12 × 尺度`（只证"是根"，**证不了分派**） |
| 2 | `triple_root_stays_exact` | **Δ=0（精度层）** | `roots([1 3 3 1])` 三个根 `|re+1| < 1e-12` 且 `|im| < 1e-12`（三重根不得被打散） |
| 3 | `complex_coefficient_cubic_still_returns_roots` | **复系数 → 伴随矩阵路径** | 3 个根 + `max|polyval| < 1e-9`（复系数不得报错、不得返回非根） |
| 4 | `other_degrees_unchanged` | **度 2 / 度 4（回归面）** | 二次 2 根、四次 4 根且残差 `< 1e-9`（本次改动不得波及其它次数） |
| 5 | `dispatch_branches_have_distinct_fingerprints` | **四条分支的分派指纹（本表的核心）** | ①`Δ>0`（`[1 -4 6 -4]`）：必须含实根 `2`，且共轭对 `|im|` 必须 ≈ `1`（旧缺陷给 `0.2113/0.5774`）②`Δ=0`（`[1 3 3 1]`）：三根必须**逐位** `-1 + 0i`（`re == -1.0 && im == 0.0`，Schur 路径必分裂 ⇒ 咬住"误走伴随矩阵"）③`Δ<0`（`[1 -6 11 -6]`）：三根 `im` **逐位 0** 且分别为 `1/2/3`（三角函数分支不得退化成复路径）④复系数（`[1, -2+1i, 3-1i, -1]`）：3 个根，且与"只取实部再求根"的结果差 `> 1e-3`（**咬住"复系数被当实数处理"**——这条是 `real_cubic_coefficients` 唯一的覆盖点） |
- **exe 归属声明（原话，硬口径）**：本批证据所用 exe 同时含 **P8（K2）/ P9（K44）/ P7（runtime 回显守卫）/ L8（exit code）**；
  **P7 于该版本仍为半成（残留无标签裸 `0`），L8 未验证**。所有"修前/修后"对照必须标明所用 exe 的**文件名 + SHA-256 + 构建时刻 + size**，不得只写哈希。

## §8 与极点顺序（`TL-ORDER-A-ROOTS`）的关系

- 本缺陷与顺序**正交**：修完之后 `roots` 仍可能与 MATLAB 顺序不同（那是 A/A2/C 的话题）。
- 探针证据（`2026-12-07-a2-probe-results.md`）：A2 候选（实 Schur，带/不带平衡）在 24 条真值表上只有 **16/24**，
  且其"变好"项**全部来自把度 3 的 Cardano 修好**，与实 Schur 无关 ⇒ **无论顺序走哪条路，Cardano 都必须修**。
- **精度红线**：走实 Schur 会把精确的三重根 `-1,-1,-1` 变成偏移 ~1e-5 的分裂对（MATLAB 自己是 6.6e-6）⇒
  本修补**保留 `Δ=0` 闭式**，不拿精度换"像 MATLAB"。判据见 `docs/testing/root-accuracy-metric-trap.md`。

## §9 复现清单

| 用途 | 命令/文件 |
|---|---|
| 修前复现 | `target\artifacts\tensorlab-k44-e274fd2d-20261207-112909.exe run .tmp\k44\probe_polyval.m` → `RESID 1.2171612389003688` |
| 修后对照（真 exe） | `target\artifacts\tensorlab-p7-fixed-20261207-133025.exe`（`20C8F661…BFB7DA`，13:28:13）→ `max|polyval| = 8.8818e-16`（§7.0.5） |
| cell 字面量解析差异探针 | `.tmp\k48\cell_newline.m`（换行分隔 → 语法错）/ `.tmp\k48\cell_semi.m`（`;` 分隔 → 正常），见 §7.0.2 |
| 11 条 RESID 预演（不涉 cargo） | `…exe run .tmp\k48\residual_gen.m` → 11 行 `RESID`，最紧 `6.1e-17` |
| 数学自检 | `cd .probe\schur-order; cargo run --offline --bin cubic --target-dir ..\target` → `.probe\cubic.log` |
| 副本一致性 | `node .probe\compare_copy.mjs` → `.probe\compare_copy.log`（`RESULT: IDENTICAL`） |
| canary | `cargo test -p tl-kernel --test roots_cubic` → 5 passed（§7.0.3） |
| 真值对照 | `docs/review/2026-12-07-pole-evidence/ml_pole_truth.log` |

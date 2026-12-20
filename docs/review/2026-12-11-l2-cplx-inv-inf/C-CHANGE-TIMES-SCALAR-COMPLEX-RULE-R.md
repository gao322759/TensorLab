# C 修法落地件 —— `times.rs` 标量×复数逐分量（G6 rule R，第一刀 `:724`）

**件性质**：源码改动落盘记录（用户裁决 ① = A + C；Leader 2026-12-20 08:54 放行 C，属 `TL-L2-CPLX-SCALAR-SCALE-R2`）。
**范围**：只改 `third_party\runmat\runmat-runtime\src\builtins\math\elementwise\times.rs` 的**标量×复数**路径（`scalar_times_value` 的 `ai != 0.0 || bi != 0.0` 分支，原 `:723-724`）+ 新增一个私有 helper `g6_prod`（f64）。
**未做**：未编译、未跑 `cargo`/`rustc`/`link`/`cl`；未取 `target\` 任何指纹；未动 `Cargo.toml`/`Cargo.lock`/依赖；未改测试/断言；未动 `resolve.rs`；未碰 `asin.rs`/`atanh.rs` 既有改动（A 的改后三元组不变）；未改 `docs\review\2026-12-11-l2-cplx-exact0-rule\` 下的尺子脚本。
**时间基准**：`TZ=China Standard Time (+08:00)`；改动时刻 2026-12-20 08:55。

---

## §1 逐件三元组（改前 / 改后；LF=0x0A 计，CR=0x0D 计，sha256 自算）

| 文件 | 态 | bytes | LF | CR | sha256 |
|---|---|---|---|---|---|
| `times.rs` | 改前 | 68,067 | 1,686 | 0 | `e05aad5fd578a058fea29827d46ec9f324e75f631424590837e0d10593d5f51a` |
| `times.rs` | **改后** | 68,846 | 1,705 | 0 | `c6c4711f3108b0ee4580f5c98fdf491d581874898a5176f36613cfcc029cef11` |

- 改前三元组与 `G6-ACCEPTANCE-TABLE.md` §1 的基线（`E05AAD5F…D5F51A` / 68,067 B / LF 1,686）逐位一致 ⇒ 基线自那以后未被动过。
- `mtime` 改后：2026-12-20 08:55:09.588（改前为 vendor 归一 `2006-07-24 09:21:28.000`）。
- 净增：bytes **+779**，LF **+19** = 标量 hunk 净增 **6** 行 + `g6_prod` 块 **13** 行（1 空行 + 5 注释行 + 7 代码行）。

---

## §2 改了什么（改后行号 + 关键行原文）

```
723|    if ai != 0.0 || bi != 0.0 {
724|        if (ar == 0.0 && ai == 0.0) || (br == 0.0 && bi == 0.0) {
725|            return Some(Value::Complex(ar * br - ai * bi, ar * bi + ai * br));
726|        }
727|        return Some(Value::Complex(
728|            g6_prod(ar, br) - g6_prod(ai, bi),
729|            g6_prod(ar, bi) + g6_prod(ai, br),
730|        ));
731|    }
732|    Some(Value::Num(ar * br))
733|}
...
740|fn g6_prod(x: f64, y: f64) -> f64 {
741|    if (x == 0.0 && y.is_infinite()) || (y == 0.0 && x.is_infinite()) {
742|        0.0
743|    } else {
744|        x * y
745|    }
746|}
```

- 改动区块 `:724-730` 的 7 行与已授权补丁 `patch\times-724-946-R-B.diff` 的第一个 hunk（`@@ -721,7 +721,13 @@`）的 7 个 `+` 行**逐字相同**（含缩进）。
- `g6_prod` 的注释与函数体取自同一补丁的 `+` 行；**位置与补丁不同**：补丁把它放在 `multiply_complex_f32` 之后（连同 `g6_prod_f32`），本件按「只改标量路径」把它紧跟 `scalar_times_value` 之后，且**只加 f64 版**（f32 版随张量 hunk 一起留待第二刀）。
- 闸门语义：`(ar, ai) == (0,0) || (br, bi) == (0,0)` 时闸门关闭，退回原四项式（保住 `N5 (NaN,0)*(0,0) → (NaN,0)`、`N8 (Inf,0)*(Inf,0) → (Inf,0)`、`P11 (0,0)*(0,0) → (0,0)` 等）；否则 `re = P(ar,br) − P(ai,bi)`、`im = P(ar,bi) + P(ai,br)`，`P(x,y)` 仅在「一侧精确 ±0、另一侧 ±∞」时取 `0.0`（正零），其余 `x*y`。

---

## §3 红线五条判据（改后实测输出，自采）

| # | 判据 | 实测 | 结论 |
|---|---|---|---|
| 1 | 按文本定位 | 文本 `    Some(Value::Num(ar * br))`；改前 grep 命中 **1** 处（`:726`）；改后 PowerShell 逐行比对命中 **1** 处（`:732`） | 命中且唯一 |
| 2 | 该行 bytes + sha256 改前改后 | 含 LF：**30 B** / `405de9e8c674bd86caddede3dfe6936127670c4a1131f116d49815b72de398eb`；与基线 `times_726_pre.txt`（30 B / 同 sha）逐字节比较 `BYTE_IDENTICAL_TO_PRE=True` | 相等 |
| 3 | 位移量 | `726 → 732`，delta **+6** | 等于标量 hunk 净插入行数 6 |
| 4 | 唯一性断言 | `EXPECT_N=1 / ACTUAL_N=1`（改前、改后各一次） | 通过 |
| 5 | 互证 | 位移 +6 == 补丁 hunk 净插入 6 行；插入 7 行与 hunk 的 7 个 `+` 行逐字相同（见 §2） | 通过 |

（判据 2 的三种行尾口径：不含行尾 29 B / `409dc3db…7d7fca71bf1b3f`；含 LF 30 B / `405de9e8…de398eb`；含 CRLF 31 B / `93dbc867…09b1b31`。本件实测的是含 LF 口径。）

**尺子提示（未改，待 Leader 定）**：`_times726_gate.ps1` 是**按行号**写的（`$lineNo = 726`，第 11 行），位移 +6 之后它会读到 `:726`（现为 `        }`）并拼出假结果。卡片要求「若是按行号写的，须改为按文本定位并重登记」，但 Leader 本轮明令「不动尺子」，故**未改该脚本**；§3 的 1/3/4/5 判据是另用只读 PowerShell 文本定位现算的，未落盘成新脚本。要改尺子请 Leader 一句话放行。

---

## §4 这一刀如何覆盖 `Inf*1i` / `-Inf*1i` / `NaN*1i` 的 `0·Inf` 构造

三个表达式在 TL 都走 `times_host:746 → scalar_times_value`（实标量 `Value::Num` × 复数 `Value::Complex`），落在改后的 `:724-730`：

| 表达式 | 操作数 `(ar,ai) × (br,bi)` | 闸门 | 四项式（改后） | 结果 | R2026a 已立真值 | 判 |
|---|---|---|---|---|---|---|
| `Inf*1i` | `(Inf,0) × (0,1)` | 开（两侧都不精确 `(0,0)`） | `re = P(Inf,0) − P(0,1) = 0 − 0 = +0`；`im = P(Inf,1) + P(0,0) = Inf + 0 = +Inf` | `(0, +Inf)`，`re` 精确 `+0` | `(0,+Inf)` | 预期对齐 |
| `-Inf*1i` | `(-Inf,0) × (0,1)` | 开 | `re = P(-Inf,0) − P(0,1) = 0 − 0 = +0`（`g6_prod` 返回正零）；`im = P(-Inf,1) + P(0,0) = -Inf + 0 = -Inf` | `(0, -Inf)`，`re` 精确 `+0` | `(0,-Inf)` | 预期对齐 |
| `NaN*1i` | `(NaN,0) × (0,1)` | 开 | `re = P(NaN,0) − 0 = NaN`；`im = P(NaN,1) + 0 = NaN` | `(NaN, NaN)`（**与改前相同**） | `(0, NaN)` | **仍不符** |

**如实登记**：`P(x,y)` 对 NaN 不吸收（rule R 的 E1），`NaN*0` 仍是 `NaN` ⇒ `NaN*1i` 的 `0·NaN` 这一格**不在本单覆盖内**，改前改后都是 `(NaN,NaN)`，与已立真值 `(0,NaN)` 仍差一格；要修得另立机制，本单不并入、不猜。

---

## §5 与已授权补丁（变体 B）的差异，请 Leader 知悉

- 变体 B 补丁有**三点**：`:724`（标量四项式）+ `multiply_complex_f64`（原 `:946`）+ `multiply_complex_f32`（原 `:950`，含 `g6_prod_f32`）。
- 本刀按 Leader「**只改这条标量×复数路径**、第一刀 `:724` 附近」**只落了第一点**（+ 它必需的 f64 `g6_prod`）。**`multiply_complex_f64` / `multiply_complex_f32` 两个张量/混合路径函数体未改**（仍原四项式）。
- 后果：`Value::Complex` 标量格（G6 的 34 值格 + 5 类型格全部是 1×1 标量）走 rule R；张量 / single(f32) 复数走原式，两侧规则暂不一致（补丁注释：「两处必须同规则，否则标量与张量行为分叉」）。补第二点只需按补丁的另两个 hunk 落，未做，等 Leader 指示。

---

## §6 未做 / 合规

- 未编译、未跑 `cargo`/`rustc`/`link`/`cl`、未开窗、未取 `target\` 任何指纹。
- 只改 `times.rs` 一个源码文件 + 新增本件一份。
- 本件自身的 bytes / LF / CR / sha256：见交付消息（写入后自算）。

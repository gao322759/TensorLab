# `zeros(-1)` 负尺寸取证（只读 + 冻结 exe 实跑，未碰 MATLAB）

> 单一职责：回答 Leader 三问——① 尺寸校验在哪（文件:行）；② 负尺寸走哪条路径（贴原文）；③ TL 侧三格行为原文与 exit code。**未采 MATLAB 真值**（按 Leader 边界不碰 M），故本件只给「TL 事实 + 代码判据」，**不给缺陷定级**。

## 0 口径

- 被测 exe：`F:\软件开发\TensorLab\target\debug\tensorlab.exe`，**180,847,104 B / mtime 2026-12-09 08:44:36 / sha256 `BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE`**（采集脚本先校验 sha，通过后才跑）。
- 采集：`capture_tl_run.ps1`（字节级 `.bin` + TSV），`-TimeoutMs 90000`（默认 30000 会把成功路径误判 exit=124）。
- 每格独立 `.m` 文件 ⇒ **exit code 可归因到单格**。

## 1 定位：尺寸校验在哪一层

| 环节 | 位置 |
|---|---|
| 入口 | `runmat-runtime\src\builtins\array\creation\zeros.rs:235` → `extract_constructor_dimensions(&arg, "zeros")` |
| 共享解析器 | `runmat-runtime\src\builtins\common\random_args.rs:79` `pub(crate) async fn extract_constructor_dimensions` |
| **判据落点（float）** | `random_args.rs:162-175` `fn parse_constructor_float_dimension` |
| **判据落点（整数）** | `random_args.rs:177-182` `fn parse_constructor_integer_dimension` |

⇒ 校验发生在 **`runmat-runtime` builtins 公共层**（不在 `runmat-value` / 更下层）。

## 2 判据原文（照抄，不概括）

```rust
// random_args.rs:75-77  —— 函数 docstring
/// Parse MATLAB array-constructor dimensions without passing exact integer
/// storage through the floating compatibility representation. Signed negative
/// sizes clamp to zero, as documented by the core array constructors.

// random_args.rs:162-175
fn parse_constructor_float_dimension(value: f64, label: &str) -> Result<usize, String> {
    if !value.is_finite() || value.fract() != 0.0 {
        return Err(format!("{label}: dimensions must be finite integer values"));
    }
    if value <= 0.0 {
        return Ok(0);
    }
    if value >= usize::MAX as f64 {
        return Err(format!(
            "{label}: dimension is outside the supported platform range"
        ));
    }
    Ok(value as usize)
}

// random_args.rs:177-182（整数形态）
    let parsed = match value {
        IntValue::I8(value) => usize::try_from((*value).max(0)),
        IntValue::I16(value) => usize::try_from((*value).max(0)),
        IntValue::I32(value) => usize::try_from((*value).max(0)),
        IntValue::I64(value) => usize::try_from((*value).max(0)),
```

**判定（三条，分别可核）**：
1. 负尺寸走的是 **`value <= 0.0 → Ok(0)`**（float）/ **`.max(0)`**（整数）——即 **clamp 到 0**；
2. **不是** `0..n` 截断（无 `take` / 无区间裁剪），**也**
   **不是「无校验」**（NaN / 非整数 / 超 `usize::MAX` 都显式报错）；
3. 注释自陈「as documented by the core array constructors」⇒ **代码实现与其自述语义一致**。因此**缺陷性质不是「实现走样」，而是「这个语义本身与 MATLAB 不同」**（若 MATLAB 确实报错——仍需真值确认）。

## 3 TL 侧三格原文（`BB986306…79DE`）

| case | exit | stdout 原文 | stdout bytes / sha256 | stderr |
|---|---|---|---|---|
| `zeros(-1)` | **0** | `NO_ERROR rows=0 cols=0 numel=0` | 31 B / `86287F10277864658DC13B3D1E8B4F2E05EF583CB3C27CA725A82BB2AFADF5BC` | 13 B / `AD7BF4B270AA4D518801553DB97F28F59A8AECF6A3A2CC5E48A55E154A5C03DC` |
| `zeros(-1,2)` | **0** | `NO_ERROR rows=0 cols=2 numel=0` | 31 B / `F6A7399839B7D2D392457F25FC10E85FEFFD87AA79A5590D9BAE5C9B04BC83A6` | 13 B / `E5A56166B0435CD1746FCAAF593B373AE9FE500A4E5A89FE68FA4C550ACF9007` |
| `zeros(2,-1)` | **0** | `NO_ERROR rows=2 cols=0 numel=0` | 31 B / `829DA25225A4B581A55290D056764886DA1F95BEB1A3E471D506FAEE8F8FC390` | 13 B / `E0A741D0820AD6EAB288A2ACBE890A46788E3BA3609EB77C6DB7CEF49163D74C` |

**stderr 那 13 B 是 VM 计时前缀 `[VM x.x ms]\n`（`zeros(-1)` 实测为 `[VM 44.0 ms]`），不是错误输出。** 三格均 `exit=0`、stdout 均 31 B、均以 `\n` 结尾（`.bin` 已落盘，可逐字节复核）。

- TSV：`docs\review\2026-12-09-debug-leak-siblings\tl_zeros_neg.tsv`
- 探针：`zl_zeros_neg1.m`（184 B）/ `zl_zeros_neg1_2.m`（137 B）/ `zl_zeros_neg2_1.m`（138 B）

## 4 影响面：不是 `zeros` 一家

`extract_constructor_dimensions` 的调用方（同目录实扫）：**6 个构造器**
`zeros` / `ones` / `inf` / `nan` / `rand` / `randn`（`runmat-runtime\src\builtins\array\creation\{zeros,ones,inf,nan,rand,randn}.rs`）。

⇒ 负尺寸在**这 6 个函数上全部静默变空**。
⇒ 更难查的一点：**`zeros(-1)` 与 `zeros(0)` 在 TL 上输出完全相同**（都 0×0），用户无法从结果分辨「被静默吞掉」还是「本来就是空」。

## 5 未采（不填）

- **MATLAB R2026a 三格真值未采**——按 Leader 边界「先不要碰 MATLAB」，M 窗口当时归 numeric 排队。
- 交叉格（`ones(-1)` / `rand(-1)` / `size(zeros(-1))` / `zeros(-1,'like',…)`）**未采**。
- `zeros(-1.5)`（负非整数）走 `value.fract() != 0.0` 报错分支 ⇒ 由代码可推，**但本轮未实跑，标「未实测」**。

## 6 结论（**首版结论，保留不删；已被 §7 真值翻转覆盖**）

**GO-WITH-RISK** —— 事实已坐实（三格字节级 + 代码原文 + 影响面），但：
1. **是否构成缺陷需 MATLAB 真值定性**；在此之前只能写「TL 语义与 MATLAB 不一致（**未验证**）」，不得写「缺陷已确认」；
2. **本件与 L8 的 `ans = ` 空回显不是同一件事**：那是「算出了空却打印成空」，本件是「把非法尺寸算成合法空」。**两条必须分开入库**，否则会被当成一个 bug 修。

---

## 7 真值到位后的定性翻转（2026-12-09 21:45，M 窗口单次 `-batch`）

### 7.1 真值原文（`ml_zeros_neg.out.bin` = **236 B** / `8909AA5EF8BA099B146A0D59949A607C2B52CC0CD276D909E622422D716B198B` / CRLF；`ml_zeros_neg.err.bin` = **0 B** / `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855`；`timed_out=False`，`wall_ms=29888`）

```
Z1 NO_ERROR rows=0 cols=0 numel=0 cls=double
Z2 NO_ERROR rows=0 cols=2 numel=0 cls=double
Z3 NO_ERROR rows=2 cols=0 numel=0 cls=double
O1 NO_ERROR rows=0 cols=0 numel=0 cls=double
R1 NO_ERROR rows=0 cols=0 numel=0 cls=double
DONE
```

### 7.2 逐格对照

| 格 | MATLAB R2026a | TensorLab `BB986306…79DE` | 一致？ |
|---|---|---|---|
| `zeros(-1)` | 0×0 / numel 0 / exit 0 | 0×0 / numel 0 / exit 0 | **一致** |
| `zeros(-1,2)` | 0×2 | 0×2 | **一致** |
| `zeros(2,-1)` | 2×0 | 2×0 | **一致** |
| `ones(-1)` | 0×0 | **未跑**（TL 侧只取 zeros 三格） | 未对照 |
| `rand(-1)` | 0×0 | **未跑** | 未对照 |

### 7.3 结论翻转（覆盖 §6，§6 原文保留）

1. **`zeros` 的负尺寸语义 = MATLAB 行为，不是偏差。** `random_args.rs:75-77` 那句 `Signed negative sizes clamp to zero, as documented by the core array constructors` **经真值验证成立**。§6 里「TL 语义与 MATLAB 不一致（未验证）」这句**作废**，改为「**已一致**」。
2. **`zeros(-1)` 与 `zeros(0)` 输出相同这一点，MATLAB 同样如此** ⇒ 「用户无法分辨被吞」不是 TL 独有，**不构成缺陷**。
3. **L8 那条观察需重新归因**：CLI `exit=0` 且无错误输出是**符合 MATLAB 的正确行为**；真正待查的只剩 MCP 返回 `ans = `（空回显），**属 L8 显示层**，不应挂在 `zeros` / 内核上。
4. **§4 的「6 个构造器共用」随之降级**：这 6 个函数共用的是**已对齐语义**，属对齐面，不是缺陷面。**切勿据此去「补负尺寸校验」——那会把 MATLAB 的正确行为改坏（负尺寸变报错 = 制造新差异）。**

### 7.4 我的红（如实记）

缺真值时我在汇报里把「clamp 到底」描述成「语义与 MATLAB 不同」，虽标了未验证，但**方向给错**，容易诱导后续去「补校验」。若真按那个方向动手，会把**正确的 MATLAB 行为改坏**。责任记 runtime-lead 账上。

### 7.5 仍未采

- TL 侧 `ones(-1)` / `rand(-1)` **未跑**（本轮 TL 只采 zeros 三格）；ML 侧两格已采到（均 0×0）。
- `zeros(-1.5)`（负非整数）两侧**都未采**；按代码它走 `value.fract() != 0.0` 报错分支，**未实测**。


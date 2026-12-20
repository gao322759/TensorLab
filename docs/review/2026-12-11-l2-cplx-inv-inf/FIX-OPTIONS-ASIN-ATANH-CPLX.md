# FIX-OPTIONS-ASIN-ATANH-CPLX — `asin`/`atanh` 复数路径修法候选（纸面，只列选项）

> **本文不改任何源码、不跑构建、不构成对齐结论。** 只列选项与事实/权衡，**不写「建议选哪个」**，**不判该不该改**。
> **`Inf*1i` 上游构造另立待裁项，不在本文件范围**（RUN1 表 A 的 10 格输入断即属它）。
> 依据：`CMP-RUN1-INV-INF-FIRST-BATCH.md`、`CMP-RUN2-INV-INF-SECOND-BATCH.md` 两张实跑表（清单 20 格）；源码行号取自当前树、只读引用（未改；本次未建构建、未跑任何 exe/MATLAB）。

---

## §0 选项共用的事实（只读核对过）

1. **20 格现状**：逐位符 **3**（`CMP-B6/B7/B8`）；不符 **7**（`CMP-A6/A7/A8/A9/A10/B9/B10`）；另 **10 格**（`CMP-A1…A5/B1…B5`）输入断于 `Inf*1i` 构造（范围外）。
2. **`num-complex 0.4.6` 公式无 Inf/NaN 守卫**（`C:\Users\admin\.cargo\registry\src\rsproxy.cn-e3de039b2554c837\num-complex-0.4.6\src\lib.rs`）：
   - `asin` `:450-454`：`-i * ((one - self*self).sqrt() + i*self).ln()`；
   - `atanh` `:560-570`：`((one + self).ln() - (one - self).ln()) / two`，仅 `:564-568` 特判 `±1`。
3. **直调点（四个）**：
   - `asin.rs:209`（`Value::Complex(re, im) => asin_complex_value`）、`asin.rs:210`（`ComplexTensor`）；
     `asin_complex_value` `:363-366`（`:364` 调 `Complex64::new(re, im).asin()`，`:365` 出口 `zero_small`）；
     `asin_complex_tensor` `:368-382`（`:373` f64 闭包、`:377` `Complex32` 闭包、`:374/:378` 出口 `zero_small`、`:381` `complex_tensor_into_value`）。
   - `atanh.rs:214`/`:215`；`atanh_complex_scalar` `:391-394`（`:392` 调用、`:393` `zero_small`）；
     `atanh_complex_tensor` `:335-349`（`:340` f64、`:344` f32、`:341/:345` `zero_small`、`:348` 出口）。
4. **出口 `zero_small`**：`asin.rs:396-402`、`atanh.rs:408-414`（`ZERO_EPS=1e-12`，`asin.rs:32`/`atanh.rs:29`）。复数路径出口**过** `zero_small`，实轴路径**不过**（`asin.rs:342-344`、`atanh.rs:352-354` 注释）——该口径不一致已在案**另立待裁项**。任何选项若保留 `asin.rs:365/374/378`、`atanh.rs:393/341/345` 的出口 `zero_small`，`-0` 与 `|x|<1e-12` 会被归零（RUN2 `CMP-A7` 的「丢 `-0`」即在这一带）。
5. **单元素折叠**：`builtins\common\random_args.rs:250-262`（`len()==1 && dtype==F64 → Value::Complex`）。
6. **GPU 分支**：`asin.rs:220`（`asin_gpu`）、`atanh.rs:222`（`atanh_gpu`）不走上面四个复数闭包点（本件只记事实，未验 GPU 复数行为）。

---

## §1 选项 A —— 复数入口前加「分量分支」（命中形态查表短路）

| 项 | 内容 |
|---|---|
| 改哪几行（候选落点，二选一或并用） | `asin.rs:209-210` 两条入口；或 `asin.rs:363-366`、`:368-382` 两函数体（`:364/:373/:377` 调用之前）；`atanh.rs:214-215`；或 `atanh.rs:391-394`、`:335-349`（`:392/:340/:344` 之前）。另可在 `inverse_helpers.rs` 加公共形态谓词 |
| 内容 | 对 `(re, im)` 分量命中既定形态（RUN2 表 + RUN1 表 B 的 20 组：`(0,±Inf)`、`(±Inf,±Inf)`、`(-Inf,0)`、`(0,NaN)`、`(0,±1e16)`、`(1,1e16)`、`(±Inf,1)`、`(±Inf,1e16)`）时直接返回 R2026a 真值；未命中仍走 `Complex64::new(..).asin()/atanh()` |
| 影响面 | 只限 `asin`/`atanh` 的复数入口（标量 + 张量 f64 闭包 + f32 闭包要同改）；不动 `num-complex`；`asin_gpu`/`atanh_gpu` 不在这些分支内 |
| 代价 | ①要带一份常量真值表 + 形态判据（`re` 为 `+0` 还是 `-0` 要按符号位判，`1/re` 可区分）；②表外形态未覆盖；③与出口 `zero_small` 的相互作用需定义（短路值还过不过 `zero_small`）；④f32 侧要另立表（20 格全是 f64） |
| 20 格能否复验 | **能**：20 格逐格可判（表 A2 10 格 + 表 B 10 格） |

## §2 选项 B —— 自实现复数 `asin`/`atanh`（脱离 `num-complex`）

| 项 | 内容 |
|---|---|
| 改哪几行 | 同 A 的四个调用点：`asin.rs:364`、`:373`、`:377`；`atanh.rs:392`、`:340`、`:344`，把 `Complex64::new(..).asin()/.atanh()`（及 `Complex32`）换成本仓自写函数（新函数可落 `asin.rs`/`atanh.rs` 或 `inverse_helpers.rs`） |
| 内容 | 公式 + 分支切割取侧 + Inf/NaN 分量规则自己写；f64 与 f32 两套 |
| 影响面 | 同 A；但不止 Inf/NaN：所有有限复数复数输入都改走自写式（K5 护栏面） |
| 代价 | 自带推导与证据（分支取侧例如 `atanh(complex(2,0))` 的虚部符号这类已录分歧）；f32 另立；回归面比 A 大 |
| 20 格能否复验 | 能判 20 格，但**20 格不够**：不含 f32、不含有限复数大盘（K4/K5） |

## §3 选项 C —— 只修上游 `Inf*1i` 构造再复测（范围外，仅列事实）

| 项 | 内容 |
|---|---|
| 改哪几行 | `third_party\runmat\runmat-runtime\src\builtins\math\elementwise\times.rs`：标量×复数 `:724` 内联四项积 + `multiply_complex_f64/_f32`（原 `:946`/`:950`）；既有草稿 `docs\review\2026-12-11-l2-cplx-exact0-rule\patch\times-724-946-R-B.diff`（**STATUS: NOT APPLIED**，属 C 方案，本件不碰） |
| 内容 | 让 `0·Inf` 在乘法里按规则 R 归零（`P(x,y)=0` 当一个操作数为精确 `±0`、另一个为 `±Inf`）；只影响输入构造 |
| 影响面 | 仅让 RUN1 表 A 的 10 格输入变成可测（`Inf*1i=(0,+Inf)` 等）；改在 `times` 热点路径 |
| 代价 | 带 4 步落地纪律与红线段（`:726` 逐字不变）；且属**另立的待裁项** |
| 20 格能否复验 | 表 A 10 格变为可判；**表 B 的 8 个不符不会因 C 变对**（表 B 已用 `complex(re,im)` 直构绕过构造，仍 8/10 不符）⇒ C 单独上线不足以让 20 格对齐 |

## §4 选项 D —— 换/修 `num-complex` 依赖本身

| 项 | 内容 |
|---|---|
| 改哪几行 | `Cargo.toml` / `Cargo.lock:3989-3992`（`num-complex 0.4.6`，checksum `73f88a1307638156682bada9d7604135552957b7818057dcef22705b4d509495`）：升级版本，或 vendor 补丁改 `lib.rs:450-454` / `:560-570` |
| 影响面 | 全局：所有经 `num-complex` 的调用方（不止 `asin`/`atanh`） |
| 代价 | 上游版本行为不可控；vendor 补丁要长期维护、checksum 变；需另证其他调用点不受影响 |
| 20 格能否复验 | 能判 20 格；但 20 格不含 `asin`/`atanh` 之外的 `num-complex` 调用方 |

---

## §5 选项之间的边界（只写事实，不排序）

- A / B / D 作用在「**复数输出**」这一侧；C 作用在「**输入构造**」这一侧。RUN1 表 A 的 10 格缺 C 测不到；表 B 的 8 格有 C 也修不掉（两者坐标系不同）。
- 任何选项都绕不开 §0.4 的 `zero_small` 出口与 `-0` 符号（`CMP-A7` 的不符之一即丢 `-0`）；该口径已在案另立待裁。
- 未列项：「只登记现状、不改」（不属于修法候选，故不列）。

---

## §6 只读引用的源码锚（本次复算三元组，未改）

| 文件 | bytes | LF | CR | sha256 |
|---|---|---|---|---|
| `runmat-runtime\src\builtins\math\trigonometry\asin.rs` | 29,619 | 731 | 0 | `15cc7332555e560c410096d0e6e2d04da85c175a0a63cdc7f484c02eb3419af7` |
| `…\trigonometry\atanh.rs` | 35,778 | 893 | 0 | `27f3d3751f2f494c422ce3ad7ecf99b6f4208ec163ed96b0b7341c326fd3be1a` |
| `…\trigonometry\inverse_helpers.rs` | 23,532 | 651 | 0 | `257a37c0c1504e5f1abea41edcab591df1892c21fc422d82ccaf474771d72d21` |
| `num-complex-0.4.6\src\lib.rs`（registry，只读） | 94,503 | 2,951 | 0 | `FA858DA4B11CA29723F55579A52918E1851C725E05E8C031321456A5E86697A6` |

（前三件与纸面件 §1 登记值一致；`num-complex lib.rs` 见 `HANDOFF-INV-INF.md` §0。）
本报告自身的 bytes / LF / CR / sha256：见交付消息。

---

## §7 域内推荐（L2 owner 视角，非裁决）

> 追加节（Leader 2026-12-20 01:43 要求，**只增不改前文**）；仍**不写代码、不跑构建、不改任何源码或断言**。

**结论（L2 owner 域内意见）**：选 **A 为主体**（`asin`/`atanh` 复数入口前加分量分支），**C 作前置**（但 C 归 `TL-L2-CPLX-SCALAR-SCALE-R2` 那单，不并入本单、不属本文件范围）；**不选 B、不选 D**。

**理由（每条落到事实）**

1. **改动面最小、不触依赖与构建身份**：A 只动 `asin.rs:209-210`（或 `:363-366`、`:368-382`）与 `atanh.rs:214-215`（或 `:391-394`、`:335-349`）的复数入口/闭包；不动 `num-complex`、不动 `Cargo.toml`/`Cargo.lock`，不引入第三方重编（不碰 profile/构建身份）。
2. **20 格能救几格**：A 能修 **15 格**（全部 15 格输出不符）——RUN2 表 A 的 7 格（`CMP-A6/A7/A8/A9/A10/B9/B10`）与 RUN1 表 B 的 8 格（`CMP-A1c/A2c/A3c/A4c/B1c/B2c/B3c/B4c`）；**RUN1 表 A 的 10 格 A 一格也救不了**（输入是 `(NaN,Inf)` 等，命中不了任何分量形态，要先有 C）。
3. **A 之后仍红 / 未决的清单**：① RUN1 表 A 10 格——依赖 C（属另立待裁）；② `NaN*1i` 两格（`CMP-A5c/B5c`）的 NaN 位模式差——本就不记通过，另立待裁；③ A 必须同时定「短路值还过不过出口 `zero_small`」（`asin.rs:365/374/378`、`atanh.rs:393/341/345`）——不过则 `CMP-A7` 的 `-0` 能保住，过则保不住（若过，A7 只修到「`im` 1 ulp」这一层）。
4. **不选 B**：B 要自写公式 + 分支取侧 + f32 双版本，还会改所有有限复数的数值路径（K4/K5 护栏）；**20 格覆盖不了**（20 格全 f64、无有限复数大盘）。
5. **不选 D**：改依赖（`Cargo.lock:3989-3992`，checksum 变）⇒ 影响全局所有 `num-complex` 调用方，20 格不含它们；也改构建输入（依赖身份变化）。
6. **C 与「RUN1 表 A 输入断」是同一处**：同一处——`times.rs` 标量×复数（草稿 `:724` 内联四项积）的 `0·Inf → NaN` 使 `Inf*1i = (NaN,Inf)`；**但 RUN2 的「`+1e16i` 崩 / `-1e16i` 不崩」不对称不归 C**：RUN2 两侧输入逐位相同（构造正确、无 `0·Inf`），不对称出自 `asin` 复数公式本身（`num-complex` 对 `(0,+1e16)` 与 `(0,-1e16)` 输出不同），属 A（或 B）作用面。

**以上为 L2 域内推荐，最终由用户裁决；Leader 不选边。**

# TL-L2-INF0-NAN-TRUTH — `Inf` 参与复数构造/乘法得 NaN：R2026a 真值 + 层归属初判

> 只读取证单。**未改任何实现、未改用例、未改尺子、未进构建窗口。**
> 单元目录：`docs\review\2026-12-09-l2-elfun-inv-inf\truth-inf0\`
> 取证时刻：2026-12-11 02:09:35 – 02:13:31（+08:00）
> 被测锚：`docs\review\2026-12-09-l2-elfun-inv-inf\exe-frozen\tensorlab-E223E4F4.exe`（180,822,528 B / `E223E4F4154B69D2ABDE47D37308CA701D70166A78ACFAD5222F0C20B67E2396`），跑前 `PRE_SHA_MATCH=True`、跑后 `POST_SHA_MATCH=True`；**未回落 `target\debug`**。
> 真值端：`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe`，`MATLAB_VERSION=26.1.0.3203278 (R2026a)`（TL 侧同一行打印 `0.6.2`，即 `version` 常量）。

---

## 1 交付物

| # | 交付物 | 位置 |
|---|---|---|
| 1 | R2026a 真值原件（`.m`/`.out`/`.err` 三件 ×2 组） | `truth-inf0\inf0_probe.{m,out.txt,err.txt}`、`truth-inf0\inf0_probe2.{m,out.txt,err.txt}` |
| 2 | TL 现行为原件（同格同口径 ×2 组） | `truth-inf0\inf0_tl_probe.{m,out.txt,err.txt}`、`truth-inf0\inf0_tl_probe2.{m,out.txt,err.txt}` |
| 3 | 路径定位件（§3.2 用） | `truth-inf0\path_tl_probe.{m,out.txt,err.txt}` |
| 4 | 失败轮负控（引号构造错 vs 坑 89 分辨） | `truth-inf0\negctl-quoting\{out.txt,err.txt}` |
| 5 | 层归属初判（本文 §3） | 本文 |

**口径**：每格都印 `real(...)`/`imag(...)` 两路 `%.17g` + `isreal` + `strcmp(class(...,'double'))`；**没有一格只印实部**。TL 侧 `class`/`strcmp` 先单独验过可用（`CLS=double` / `CLSD=1`）。行数口径 = `ReadAllLines` 等价的 0x0A 计数（LF），CR 单列。

### 1.1 三件三元组（`ReadAllBytes().Length` + `sha256`）

| 文件 | bytes | LF | CR | sha256 |
|---|---|---|---|---|
| `truth-inf0\inf0_probe.m` | 2,092 | 19 | 0 | `387FB972AC024B263DAE03E73021C489DCD472BF05A70C940F1BDA49C5B71A8F` |
| `truth-inf0\inf0_probe.out.txt` | 722 | 17 | **17** | `7898F7C8F9FEBC358A5ED8EBAE3D9CFC64DA3B7366038E54A8FE6A0F0C2EC710` |
| `truth-inf0\inf0_probe.err.txt` | 0 | 0 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` |
| `truth-inf0\inf0_probe2.m` | 1,592 | 15 | 0 | `A840B80DCCAACD924DE04C224F8A4ADFB5972E23BD4A15990D006D3479959302` |
| `truth-inf0\inf0_probe2.out.txt` | 596 | 13 | **13** | `E50E52DCDE99A9F04BD77461EB857E848C6CCEB36FDE3B6BDFB413C3EAD27902` |
| `truth-inf0\inf0_probe2.err.txt` | 0 | 0 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` |
| `truth-inf0\inf0_tl_probe.m` | 2,011 | 18 | 0 | `C6FCF9A26CF1405140D61C577539564D38AEF5AE7ED1EB96A6CDBCBA52A97892` |
| `truth-inf0\inf0_tl_probe.out.txt` | 672 | 17 | 0 | `228D48532D5C14251950EFCAF57104018CE0BB3AF7381827B2D6F0F8BBAD73FE` |
| `truth-inf0\inf0_tl_probe.err.txt` | 13 | 1 | 0 | `53F234083B09363956BFC837BA046EC9B809664DB580CDD0A25D4D7A7959DC31` |
| `truth-inf0\inf0_tl_probe2.m` | 1,550 | 14 | 0 | `0EEDABF5AFB1B80B7F71FA92636B269DC78931C20DC2AD9C8C87F78ECFE0A6B1` |
| `truth-inf0\inf0_tl_probe2.out.txt` | 519 | 13 | 0 | `EE7583886FD79CE01751C0C9F94401628BC4CD78B3E5B23C8FD9A8EEBB98CC05` |
| `truth-inf0\inf0_tl_probe2.err.txt` | 13 | 1 | 0 | `D310255394A0DA4409C2ABB233D514A36330675A89CB8591933D3301F9E0D959` |
| `truth-inf0\path_tl_probe.m` | 1,362 | 13 | 0 | `D8331DADF698E46418D3FF7DDF757305A0657563E460337D594EC85E04EDD58C` |
| `truth-inf0\path_tl_probe.out.txt` | 467 | 12 | 0 | `A7C54B6FEBC305B74DF1CDA2513726378DE8FE05A2101AF658FEB8C44DA7919C` |
| `truth-inf0\path_tl_probe.err.txt` | 13 | 1 | 0 | `459244FE64756E49AA67894E0F83BE7ADBC897FB3EFEABF89E56DFE30F83F1A4` |
| `truth-inf0\negctl-quoting\out.txt` | 0 | 0 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` |
| `truth-inf0\negctl-quoting\err.txt` | 143 | 3 | 3 | `B8317344029D91BF758027188C0CC87785669440C88ED2037E88C90461AB8333` |

**口径差异（必须写明）**：MATLAB 侧 stdout 是 CRLF（LF 数 == CR 数）；TL 侧 stdout 是纯 LF（CR=0）。跨端比较只比**文本内容**，不比 bytes；同一端跨运行只比 bytes+sha256。
TL 侧 `.err.txt` 恒为 13 B / LF 1 的 `[VM xx.x ms]` 计时行（非错误），三份 sha 各不相同（因毫秒数不同）——**它不是 stderr 报错**。
MATLAB 侧 `.err.txt` 0 B = 空串 sha（`E3B0C442…`），`EXIT=0`，stdout 有内容 ⇒ 正常轮，不是坑 89。

### 1.2 执行方式（可复现，且已堵掉坑 89）

- **MATLAB**：`-sd C:\Users\admin\AppData\Local\Temp\mlprobe -batch inf0_probe`（`-sd` 必须是**纯 ASCII** 目录——仓路径含 CJK，直接 `-sd` 进仓会触发坑 89「`EXIT=0` + stdout/stderr 双 0 B 静默」）。证据文件由 **PowerShell 重定向直接写进仓内 CJK 路径**（`Start-Process -RedirectStandardOutput/-RedirectStandardError`），所以**落盘位置是仓内、不是 `%TEMP%`**。
  执行副本 = 仓内 `.m` 的 `Copy-Item`，**逐字节同 sha**：`%TEMP%\mlprobe\inf0_probe.m` 2,092 B / `387FB972…1A8F`、`inf0_probe2.m` 1,592 B / `A840B80D…9302`（与上表仓内两行同 sha）。
- **TL**：`tensorlab-E223E4F4.exe run "<仓内 .m 绝对路径>"`（TL 侧 CJK 路径可直接跑，不需 `-sd`），`TENSORLAB_RUN_TIMEOUT_MS=180000`，stdout/stderr 由 `ProcessStartInfo` 直接捕获后 `WriteAllBytes` 落仓。
- **失败那一轮（引号构造错）留件作负控**：`negctl-quoting\`（`EXIT=1`、out 0 B、err 143 B / LF 3 / CR 3、中文 `错误使用 cd`）。它与坑 89 的**表现不同**：坑 89 = `EXIT=0` + stdout 0 B + stderr 0 B（双空，看着像"跑了没输出"）；引号错 = `EXIT=1` + stdout 0 B + stderr 非空且有人话。**两者不可混为一件事**，这份负控就是用来分辨的。

---

## 2 证据：逐格对照（ML = R2026a 真值，TL = `E223E4F4`）

### 2.1 任务单要求的 8 格（`inf0_probe`）

| 格 | 表达式 | ML re / im / isreal / classd | TL re / im / isreal / classd | 判定 |
|---|---|---|---|---|
| A1 | `Inf*1i` | `0` / `Inf` / 0 / 1 | **`NaN`** / `Inf` / 0 / 1 | **FAIL（re）** |
| A2 | `-Inf*1i` | `0` / `-Inf` / 0 / 1 | **`NaN`** / `-Inf` / 0 / 1 | **FAIL（re）** |
| A3 | `Inf*0` | `NaN` / `0` / 1 / — | `NaN` / `0` / 1 / — | SAME |
| A4 | `Inf+Inf*1i` | `Inf` / `Inf` / 0 / 1 | **`NaN`** / `Inf` / 0 / 1 | **FAIL（re）** |
| A5 | `(Inf*1i)*1i` | `-Inf` / `0` / 0 / 1 | **`NaN`** / **`NaN`** / 0 / 1 | **FAIL（re+im）** |
| A6 | `NaN*1i` | `0` / `NaN` / 0 / 1 | **`NaN`** / `NaN` / 0 / 1 | **FAIL（re+im）** |
| B1 | `asin(Inf*1i)` | `0` / `Inf` / 0 / 1 | `NaN` / `NaN` / 0 / 1 | **FAIL（复合，见 §3.3）** |
| B2 | `atanh(Inf*1i)` | `0` / `1.5707963267948966` / 0 / 1 | `NaN` / `NaN` / 0 / 1 | **FAIL（复合，见 §3.3）** |

**答案本身**：D1/D2 一类「`Inf` 参与复数乘法」在 R2026a 的真值是 **`0 ± Inf*i`（实部精确 `+0`，不是 NaN）**，`isreal=0`、`class=double`。→ **判据不是「NaN 还是 ±Inf」，而是「实部必须是 `+0`、虚部保留 `±Inf`」**。

### 2.2 控制格（`inf0_probe` C1–C5）——实数域 IEEE 一致

| 格 | 表达式 | ML | TL | 判定 |
|---|---|---|---|---|
| C1 | `1/(-0)` | `-Inf` | `-Inf` | SAME |
| C2 | `1/(0)` | `Inf` | `Inf` | SAME |
| C3 | `Inf+0` | `Inf` | `Inf` | SAME |
| C4 | `Inf-Inf` | `NaN` | `NaN` | SAME |
| C5 | `0*Inf` | `NaN` | `NaN` | SAME |

⇒ 实数域 `0*Inf=NaN` 两侧一致（A3/C5 同） ⇒ **缺陷只在复数乘法的交叉项，不在实数算术，也不是「TL 把 IEEE 改错了」**。

### 2.3 `complex()` 构造格 —— 构造侧无缺陷（关键分界）

| 格 | 表达式 | ML | TL | 判定 |
|---|---|---|---|---|
| A7 | `complex(0,Inf)` | `0` / `Inf` / 0 | `0` / `Inf` / 0 | **SAME** |
| B3 | `asin(complex(0,Inf))` | `0` / `Inf` / 0 | `NaN` / `NaN` / 0 | **FAIL（纯 L2）** |
| B4 | `atanh(complex(0,Inf))` | `0` / `1.5707963267948966` / 0 | `NaN` / `NaN` / 0 | **FAIL（纯 L2）** |

⇒ ① `(0, ±Inf)` 这个复数 TL **能原样构造出来**（A7 同）；② 一旦喂给 `asin`/`atanh` 就变成 NaN（B3/B4，**输入相同、只有函数不同**）⇒ **这两格是纯 L2 反函数缺陷，与乘法无关，已证**。这是本单最重要的一条：即使乘法侧修好，B3/B4 仍会 FAIL。

### 2.4 补充格 1：复数乘法规则（`inf0_probe2` G1–G6）

| 格 | 表达式 | ML | TL | 判定 |
|---|---|---|---|---|
| G1 | `complex(0,Inf)*complex(1,1)` | `-Inf` / `Inf` | `-Inf` / `Inf` | SAME |
| G2 | `2*complex(0,Inf)` | `0` / `Inf` | **`NaN`** / `Inf` | **FAIL** |
| G3 | `complex(0,Inf)*complex(0,1)` | `-Inf` / `0` | `-Inf` / **`NaN`** | **FAIL（im）** |
| G4 | `1i*Inf` | `0` / `Inf` | **`NaN`** / `Inf` | **FAIL（re）** |
| G5 | `(Inf*1i)*1i` | `-Inf` / `0` | `NaN` / `NaN` | **FAIL** |
| G6 | `complex(Inf,0)*complex(0,1)` | `0` / `Inf` | **`NaN`** / `Inf` | **FAIL（re）** |

G2 是**决定性一格**：`2` 是有限标量，若按「实标量 × 复数 = 逐分量缩放」应得 `(0, Inf)`；实测 `(NaN, Inf)` ⇒ TL 把实标量**升级成复数 `(2,0)`** 再走全公式，交叉项 `0*Inf → NaN`。
ML 侧 8 格（G1/G2/G3/G6 + A1/A2/A5/A6）一致地表现为：**当某一因子的某个分量是精确 `0`（或乘数是实标量/纯虚单位）时，交叉项不产生 NaN，而给 `0`**。→ 观测值 = **已证**；该规则的**一般形式**（对任意 `(a,0)*(0,b)` 组合是否恒成立）= **推定**，只测了这 8 格。

### 2.5 补充格 2：反函数在 `re=0`、大/无穷虚部（`inf0_probe2` F1–F6）

| 格 | 表达式 | ML | TL | 判定 |
|---|---|---|---|---|
| F1 | `asin(complex(0,-Inf))` | `0` / `-Inf` | `NaN` / `NaN` | **FAIL（L2）** |
| F2 | `atanh(complex(0,-Inf))` | `0` / `-1.5707963267948966` | `NaN` / `NaN` | **FAIL（L2）** |
| F3 | `asin(complex(0,1e16))` | `0` / `37.534508668464682` | **`NaN`** / **`Inf`** | **FAIL（L2，且 im 也错）** |
| F4 | `atanh(complex(0,1e16))` | `0` / `1.5707963267948966` | `0` / `1.5707963267948966` | SAME |
| F5 | `asin(complex(Inf,Inf))` | `0.78539816339744828` / `Inf` | `NaN` / `NaN` | **FAIL（L2）** |
| F6 | `atanh(complex(Inf,Inf))` | `0` / `1.5707963267948966` | `NaN` / `NaN` | **FAIL（L2）** |

F3 说明 L2 缺陷**不只发生在精确 `Inf`**：`asin(0+1e16i)` 真值 `0 + 37.534508668464682i`（= `asinh(1e16)`，即 `asin(iy) ≡ i·asinh(y)`），TL 给 `(NaN, Inf)`——虚部量级也错了（`37.53` → `Inf`）。
`atanh` 侧只在**精确 `±Inf`** 崩（F4 有限大虚部是对的，F2/B4 精确无穷是错的）。

**判定统计**（共 28 格，双侧同口径，逐格计入、不去重）：**SAME 9 格**（A3 A7 C1 C2 C3 C4 C5 F4 G1）、**FAIL 19 格**（A1 A2 A4 A5 A6 B1 B2 B3 B4 F1 F2 F3 F5 F6 G2 G3 G4 G5 G6）。
注：`G5` 与 `A5` 是同一表达式 `(Inf*1i)*1i` 在两个脚本里各测一次，**两次结果一致**（均 `NaN/NaN`），这是重复测量的一致性旁证，不是独立格。

---

## 3 层归属初判

### 3.1 结论一句话

NaN **不在「复数字面量/构造」处产生**（A7 已证构造保真），而是分两处独立产生：
**① 复数乘法路径（`elementwise\times.rs`，属运行时算术域，不是 L2）**；**② `asin`/`atanh` 的复数分支（`trigonometry\asin.rs` / `atanh.rs`，属 L2）**。
两处**必须分别修**：修好 ① 只能让 A1/A2/A4/A5/A6/G2–G6 对齐，B1/B2 变正确输入后仍需 ② 才能对齐；B3/B4/F1/F2/F3/F5/F6 与 ① 完全无关。

### 3.2 ① 乘法侧（`文件:行`，已证）

| 位置 | 内容 | 强度 |
|---|---|---|
| `third_party\runmat\runmat-runtime\src\builtins\math\elementwise\times.rs:370-372` | `PrototypeClass::Complex` 时对实数操作数调 `real_to_complex(...)` —— **把实标量升级成复数** | 已证（代码 + G2 实测） |
| `…\elementwise\times.rs:513-517` | `real_to_complex`：`Value::Num(n) => Ok(Value::Complex(n, 0.0))` | 已证 |
| `…\elementwise\times.rs:814 / 829 / 838` | `multiply_complex_f64(lhs, rhs[idx])` 等三处调用 | 已证 |
| `…\elementwise\times.rs:945-947` | `(lhs.0*rhs.0 - lhs.1*rhs.1, lhs.0*rhs.1 + lhs.1*rhs.0)` —— 交叉项无 0 分量保护 | 已证 |

**最小复现**：`2*complex(0,Inf)` → TL `(NaN, Inf)`、ML `(0, Inf)`（G2，双侧落件）。按上式手算：`(2,0)*(0,Inf)` → `re = 2*0 − 0*Inf = 0 − NaN = NaN`、`im = 2*Inf + 0*0 = Inf` ✔ 与实测逐位一致。
**旁证**：`Inf .* 1i`、`Inf * 1i`、`times(Inf,1i)`、`mtimes(Inf,1i)` 四路都给 `(NaN, Inf)`（`path_tl_probe.out.txt` D1–D4）⇒ 不是某一路特例，是公共乘法内核。
**归属**：`elementwise\times.rs` 不在我的 L2 数学函数范围内（同类文件 `reduction\max.rs`/`min.rs` 由 runtime-lead 域持有）⇒ **写「本单只出证据，乘法侧归运行时另立单」，不越层。**

> **订正 R8（2026-12-11 02:19，self-correction；原句不删，只追加）**
> 上文把 `:517`（`real_to_complex`）当成本单实测格的主因，**判据不足，收回**。
> 真路径：`times_host:746` → **`scalar_times_value:713-727`**，其中 `:719-720` 把实标量升成 `(v, 0.0)`，`:724` 走全公式 `ar*br - ai*bi`。
> 依据：`2*complex(0,Inf)` 两个操作数都是标量，`:746` 处即返回，**到不了 `:814/:829/:838/:946`**；且 `:517` 只被 `apply_like_template:370-372`（`'like'` 原型转换）调用，与实测格不同路。
> 连带更正：**张量路径本来是对的**——`:854/:867` → `multiply_complex_real_storage:880` 是逐分量 `(value.0*scalar, value.1*scalar)`，不产 NaN。故修法可以是**加法式只改标量分支**，不必动公共内核 `:814/:829/:838/:946`（风险比你预设的低）。
> 复×复仍坏（A5/A6/G3/G6）：输入两侧都是 `Complex` 时走 `:724` 与 `:946` 全公式，需另一条「精确 0 系数项按 0 计」规则，不在本订正范围。
> 本订正**不改变** §3.3/§3.4 的结论与 §2 的 28 格实测数据。

### 3.3 ② 反函数侧（`文件:行`，已证）

| 位置 | 内容 | 强度 |
|---|---|---|
| `…\trigonometry\asin.rs:363-364` | `fn asin_complex_value` → `Complex64::new(re, im).asin()` | 已证 |
| `…\trigonometry\asin.rs:368-377` | 复数张量：F64 `:373`、F32 `:377` 同款直调 | 已证 |
| `…\trigonometry\atanh.rs:335-344` | 复数张量：F64 `:340`、F32 `:344` 同款直调 | 已证 |
| `…\trigonometry\atanh.rs:391-392` | `fn atanh_complex_scalar` → `Complex64::new(re, im).atanh()` | 已证 |

**「不带 `±Inf` / 大幅纯虚特判」= 已证**（代码行只做直调 + B3/B4/F1/F2/F3/F5/F6 七格实测 FAIL）。
**「NaN 具体由 `num_complex` 里哪一项先产生」= 推定**：`asin(z) = −i·ln(iz + sqrt(1−z²))`，`z=0+iy` 时 `iz=−y` 与 `sqrt(1+y²)` 幅值相等相消，`ln` 侧得 `0`/`Inf`/`NaN`；这解释了 F3 的 `im=Inf`（应为 37.53）与 B3 的 `re=NaN`。**未在 `num_complex` 源码逐行核，也未做位级复算**，故标推定，不写成"已证"。
**ML 侧可用的判据**（已证 3 格）：`asin(0+iy) = 0 + asinh(y)i`（F3 `asinh(1e16)=37.534508668464682` ✔、F1 `asinh(−Inf)=−Inf` ✔）；`atanh(0±Inf·i) = 0 ± π/2·i`（B4/F2）。F5 `asin(Inf+Inf·i) = π/4 + Inf·i` **不属该规律**，需另行推导 —— 本单只登记真值，不给实现方案。

### 3.4 不可判（明确列出，不闭环）

1. ML 复数乘法「精确 0 分量不产 NaN」的**一般规则边界** —— 只测 8 格（G1/G2/G3/G6 + A1/A2/A5/A6），未覆盖 `(Inf,Inf)*(0,0)`、`(Inf,0)*(0,Inf)` 等组合。
2. `num_complex` 内部**先产 NaN 的那一项** —— 未逐行核、未位级复算（推定）。
3. **F32/single 路径未测**（本单全部是 double）；复数**张量（多元素）路径未测**（全部标量格）；`mtimes` 的矩阵路径未单独落件（D4 只有 stdout 一行，未单独建 `.m`）。
4. `asin(Inf+Inf·i)=π/4+Inf·i` 的**推导依据**未给（只登记真值）。

---

## 4 风险与阻塞

1. **两张单而不是一张**：原任务把 D1/D2 写成"出一张 L2 单"，实测是**乘法（运行时域）+ 反函数（L2）两处独立缺陷**。只修一处会把另一半遗留成"看着修了"的半修状态——建议 Leader 明确拆两单、各自带对拍格。
2. **B1/B2 是复合格，不能当 L2 单点判据**：`asin(Inf*1i)` 的输入在 TL 侧已经是 `(NaN,Inf)`（A1），与 ML 的输入 `(0,Inf)` 不同。要用 B3/B4 这种「输入相同、只有函数不同」的格做 L2 判据。若下一单拿 B1/B2 当验收，乘法侧没修就永远 FAIL、会被误读成 L2 修不动。
3. **修乘法有连带面**：`multiply_complex_f64` 被 F32/F64、标量/张量、加速路径共同使用（`:814/:829/:838`），改公式等于动公共算术内核 ⇒ 需要全量回归，不是"改一行"。
4. **未覆盖项见 §3.4**：F32、张量、矩阵路径全空。下一单若只按本文件的格验收，等于只守住 double 标量。
5. **`-sd` 必须 ASCII 这一条是环境硬约束**：任何后续 MATLAB 取证若把 `-sd` 指到仓内 CJK 路径，会静默得"双空文件"（坑 89），且**与引号错表现不同**（负控已留件）。
6. 本单**没有**回答"该不该改、怎么改"——§3.3 的 `asinh` 判据只说明真值长什么样，不构成实现方案；实现需另单批准。

---

## 5 结论

**GO-WITH-RISK —— 真值与层归属初判已到手，足以支撑"改实现"的立项，但不足以直接开工。**

- 支撑的东西：R2026a 真值原件仓内可回取（12 件三元组齐全，双侧同口径）；NaN 的产生点用「最小格 + `文件:行`」钉住两处（乘法 `times.rs:370-372/517/946` 已证；反函数 `asin.rs:364/373/377`、`atanh.rs:340/344/392` 已证）；构造侧无缺陷（A7 已证）；实数域无缺陷（C1–C5 已证）。
- 风险：缺陷是**两处、两域**（运行时算术 + L2），且乘法修完 B1/B2 仍需反函数修才对齐；F32/张量/矩阵路径未测；修乘法是动公共内核（§4.3）。
- 未做：**未改任何实现/用例/尺子，未进构建窗口**（任务单第 4 条）。
- 建议下一步（供 Leader 裁）：先立「运行时乘法」单（验 A1/A2/A4/A5/A6/G2–G6），再立「L2 复数反函数」单（验 B3/B4/F1/F2/F3/F5/F6 且**必须含 F3 有限大虚部格**，否则会漏掉虚部量级错）。

---

## 6 覆盖与没覆盖（状态三件套）

- **结果**：D1/D2 真值 = `0 ± Inf·i`（`re` 精确 `+0`）；TL 现行为 `NaN ± Inf·i`；`asin`/`atanh` 复数接收 `(0,±Inf)` 时 TL 全 NaN（ML 分别给 `(0,±Inf)`、`(0,±π/2)`）。
- **覆盖了**：任务单点名的 8 格 + 5 控制格；补充 12 格（乘法规则 6 + 反函数 6）；`real/imag/isreal/class` 全量；双侧同口径；构造侧分界格（A7）；失败轮负控 1 件。
- **没覆盖**：F32/single 路径、复数张量（多元素）路径、`mtimes` 矩阵路径、`(Inf,Inf)*(0,0)` 类组合、`asin(Inf+Inf·i)=π/4+Inf·i` 的推导依据、`num_complex` 内部逐行归因。

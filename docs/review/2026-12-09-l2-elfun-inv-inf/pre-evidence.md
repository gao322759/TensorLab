# `TL-L2-ELFUN-INV-INF-BRANCH` —— 改前取证（pre-evidence，双侧实测）

- 单据：`TL-L2-ELFUN-INV-INF-BRANCH`（author: numeric-core-lead；**本文件只取证，不含实现**）
- 被测二进制（同轮实测 sha256）：
  `tensorlab-v2final-C6BAF980-20261208-220605.exe` / **180,750,848 B** /
  `C6BAF9809B468271FF43868B8CEC6C66D0B9D068C38F516868F33F310CCDDAAD` / mtime 2026-12-08 22:06:05.311
  > **v2final 旧 exe = 本单改前基线**，不是 `B3569631…`（FORMAT 基座）。
- 采集：2026-12-09 04:18:52 – 04:20:11；MATLAB = `-batch "probe_inv2"`（冷启动、单实例）。
- 本文件不写自身 sha；自身三元组由消息给出。行号 1-based。

## 0. 一条方法纠正（先写，避免误导）

第一版探针 `probe_inv.m` 对**复数**用 `fprintf('%.17g', z)`，而 `%g` 对复数**只打印实部**（MATLAB/TL 同）。
若只看那一版会得出「`asin(2)` 两侧都是 1.5708，一致」的错误结论——**虚部根本没采**。
因此本文件只用**第二版** `probe_inv2.m`（每个复数格显式拆 `real()` / `imag()`）的结论；
第一版数据只保留作「方法失败留痕」，不作依据。

## 1. 逐格对照（`probe_inv2.m`，实部/虚部分列）

| # | 表达式 | MATLAB R2026a | TL C6BAF980 | 判定 |
|---|---|---|---|---|
| 1 | `real(asin(2))` | `1.5707963267948966` | `1.5707963267948966` | 一致 |
| 2 | `imag(asin(2))` | `-1.3169578969248166` | `-1.3169578969248166` | 一致 |
| 3 | `real(acos(2))` | `0` | `0` | 一致 |
| 4 | `imag(acos(2))` | **`+1.3169578969248166`** | **`-1.3169578969248166`** | **虚部符号相反（分支侧错）** |
| 5 | `real(atanh(2))` | `0.54930614433405489` | `0.54930614433405489` | 一致 |
| 6 | `imag(atanh(2))` | `1.5707963267948966` | `1.5707963267948966` | 一致 |
| 7 | `real(acosh(0.5))` | `0` | `0` | 一致 |
| 8 | `imag(acosh(0.5))` | `1.0471975511965979` | `1.0471975511965979` | 一致 |
| 9 | `asinh(Inf)` | `Inf` | `Inf` | 一致 |
| 10 | `acosh(Inf)` | `Inf` | `Inf` | 一致 |
| 11 | `atan(Inf)` | `1.5707963267948966` | `1.5707963267948966` | 一致 |
| 12 | `atan(-Inf)` | `-1.5707963267948966` | `-1.5707963267948966` | 一致 |
| 13 | `acos(-Inf)` | `3.1415926535897931` | `3.1415926535897931` | 一致 |
| 14 | `real(asin(1i*Inf))` | **`0`** | **`NaN`** | **越分支：∞ 处爆 NaN** |
| 15 | `imag(asin(1i*Inf))` | **`Inf`** | **`NaN`** | 同上 |
| 16 | `real(acos(1i*Inf))` | **`1.5707963267948966`** | **`NaN`** | 同上 |
| 17 | `imag(acos(1i*Inf))` | **`-Inf`** | **`NaN`** | 同上 |
| 18 | `real(atanh(1i))` | `0` | `0` | 一致 |
| 19 | `imag(atanh(1i))` | `0.78539816339744828` | `0.78539816339744828` | 一致 |
| 20 | `real(atanh(2i))` | `0` | `0` | 一致 |
| 21 | `imag(atanh(2i))` | `1.1071487177940904` | `1.1071487177940904` | 一致 |
| 22 | `atan2(Inf, Inf)` | `0.78539816339744828` | `0.78539816339744828` | 一致 |
| 23 | `atan2(-Inf, Inf)` | `-0.78539816339744828` | `-0.78539816339744828` | 一致 |
| 24 | `angle(-Inf)` | `3.1415926535897931` | `3.1415926535897931` | 一致 |
| 25 | `angle(1i*Inf)` | **`1.5707963267948966`** | **`NaN`** | **同族缺陷（∞ 丢相位）** |

## 2. 结论（三条，均双侧实测）

1. **`acos` 复数分支侧取反**：`imag(acos(2))` MATLAB `+1.3169…`、TL `−1.3169…`。
   注意 `asin(2)` 两侧虚部**同为负**且一致，说明不是「整体共轭错」，而是 `acos = π/2 − asin` 这条关系里**符号被丢了一次**。
2. **纯虚 ∞ 处爆 NaN（越分支）**：`asin(1i*Inf)` / `acos(1i*Inf)` MATLAB 给有限实部 + 无穷虚部
   （`0 + Inf·i` / `π/2 − Inf·i`），TL 给 **`NaN`（实部虚部都是 NaN）**。
3. **`angle(1i*Inf)` 同族**：MATLAB `π/2`，TL **`NaN`** ⇒ 相位函数对无穷输入也没有定义，与第 2 条同源（∞ 未进入分支判定）。

被采格中其余 19 格两侧**逐字一致**（含 `asinh/acosh/atan/atan2/acos(-Inf)`、`atanh` 两条虚轴格），
说明缺口集中在「复数分支符号」与「∞ 输入」两类，不是整族性偏移。

## 3. 证据三元组（`F:\软件开发\TensorLab\.tmp\k13\inv\`）

| 文件 | bytes | sha256 | mtime |
|---|---|---|---|
| `probe_inv.m`（**方法失败留痕，不作依据**） | 789 | `FA47AFF16F569CD89A9059D7FBF535808C53F48C78A85458B8D573088331393D` | 04:18:52.697 |
| `probe_inv_tl_stdout.txt` | 378 | `A88912AB25B0D066C33477D0530A3F54FB66143C0F42BAE25C271E2DEFE3E140` | 04:19:21.970 |
| `probe_inv_tl_stderr.txt` | 13 | `76B6DD172517C988637FD0FA604CC59A3F86DBF8D768CC2524AC9DEC7DD0A16A` | 04:19:21.978 |
| `ml_stdout.txt`（第一版） | 410 | `B9F7AB9FB03562D1F22CCAFB503EDF941A75839656F267ADEB0C16DD9618A1E1` | 04:19:29.190 |
| `probe_inv2.m`（**依据**） | 1303 | `6B917FB9FB1574FDCAEF518184D98E57A08130B2E55F35177D84AE184D6EA46F` | 04:19:42.696 |
| `run_ml2.bat` | 223 | `7C56C6ED48A22A42BCC2BC513DFD15F6E10E6CDF4FC6B001B3DF000FC562A2E7` | 04:19:43.168 |
| `probe_inv2_tl_stdout.txt` | 687 | `F5BF046A5D3EF58100C0EC3F412E327FA61419FA87F061B9E5D12C07AB2FE6BB` | 04:20:02.120 |
| `probe_inv2_tl_stderr.txt` | 13 | `13C88005A12E6235B8DC8CDF4611E5EC016A554BD5AC657E299BBCCAD63DDF10` | 04:20:02.125 |
| `ml2_stdout.txt`（**依据**） | 742 | `C179A35D70F89742436E23BE4ED3C03C9B47905882A01BF208847BE706C1FA3F` | 04:20:11.371 |
| `ml2_stderr.txt` | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 04:20:03.548 |
| `ml_stderr.txt` | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 04:19:22.767 |
| `run_ml.bat` | 220 | `85C23012CB1CC18847F2BBFDB5AA3295A64A9CEF88B609BA95104867795BE80B` | 04:18:57.974 |

退出码：TL `probe_inv` = **0**、TL `probe_inv2` = **0**；MATLAB 两个 bat 均 **0**。

## 4. 未取证 / 不写成结论

1. 未测 `acosh`/`atanh` 在 `1i*Inf` 的表现（只测了 `asin`/`acos`），不推断整族。
2. 未测负零与 `NaN` 输入（`asin(NaN)` 等）。
3. 「分支按哪条割线实现」的实现侧定位（哪个 `fn` 在算）**未做**——本单按 Leader 排期在 `FILENAME-FUNC-VISIBILITY` 之后开工，届时再定位。

---

## 5. Leader 04:24 要求：`angle(1i*Inf)` 的影响面表（复数值 × Inf 全家）

**根因先摆**：`real(Inf*1i)` MATLAB=`0`、TL=`NaN`。也就是说 **NaN 是在「复数乘法」这一步就注入的**——
`(0+1i)*(Inf+0i)` 的实部按通用公式算成 `0*Inf − 1*0 = NaN − 0 = NaN`，而 MATLAB 对「虚数单位 × 实数标量」走特例，实部精确为 `0`。
下游 `real/conj/sqrt/log(虚部)/angle/power` 的 NaN **全部继承自此**，不是各自算错。

| # | 表达式 | MATLAB R2026a | TL C6BAF980 | 判定 |
|---|---|---|---|---|
| 1 | `real(Inf*1i)` | **`0`** | **`NaN`** | **根因格（D4）** |
| 2 | `imag(Inf*1i)` | `Inf` | `Inf` | 一致 |
| 3 | `abs(1i*Inf)` | `Inf` | `Inf` | 一致 |
| 4 | `real(1i*Inf)` | **`0`** | **`NaN`** | 继承 |
| 5 | `imag(1i*Inf)` | `Inf` | `Inf` | 一致 |
| 6 | `real(conj(1i*Inf))` | **`0`** | **`NaN`** | 继承 |
| 7 | `imag(conj(1i*Inf))` | `-Inf` | `-Inf` | 一致 |
| 8 | `real(sqrt(1i*Inf))` | **`Inf`** | **`NaN`** | 继承 |
| 9 | `imag(sqrt(1i*Inf))` | **`Inf`** | **`NaN`** | 继承 |
| 10 | `real(log(1i*Inf))` | `Inf` | `Inf` | 一致 |
| 11 | `imag(log(1i*Inf))` | **`1.5707963267948966`** | **`NaN`** | 继承 |
| 12 | `real(exp(1i*Inf))` | `NaN` | `NaN` | 一致（两侧都 NaN） |
| 13 | `imag(exp(1i*Inf))` | `NaN` | `NaN` | 一致 |
| 14 | `angle(1i*Inf)` | **`1.5707963267948966`** | **`NaN`** | 继承（D7 家族） |
| 15 | `real((1i*Inf)^2)` | **`-Inf`** | **`NaN`** | 继承 |
| 16 | `imag((1i*Inf)^2)` | **`0`** | **`NaN`** | 继承 |
| 17 | `abs(Inf+1i)` | `Inf` | `Inf` | 一致 |
| 18 | `angle(Inf+1i)` | `0` | `0` | 一致 |
| 19 | `real(sqrt(Inf+1i))` | `Inf` | `Inf` | 一致 |
| 20 | `imag(sqrt(Inf+1i))` | **`0`** | **`NaN`** | **独立格（非继承）** |

### 5.1 影响面结论

1. **受影响 8 格**：`real`、`conj(实部)`、`sqrt`（实/虚）、`log(虚部)`、`angle`、`power(实/虚)` —— 但它们**同源于第 1 格**
   （`real(Inf*1i)` 被污染）。只要输入形如 `1i*Inf`，这些函数**都没机会算对**。
2. **第 20 格是独立缺陷**：输入换成 `Inf+1i`（实部为 Inf、不经过 0*Inf）后，`imag(sqrt())` MATLAB=`0`、TL=`NaN` ⇒
   `sqrt` 对「实部 ∞ + 有限虚部」仍算错，与乘法无关。
3. **两侧一致的格**（`imag`、`abs`、`log(实部)`、`exp` 两格、`conj(虚部)`）说明不是整族偏移，是**离散几个点**。
4. **影响面评估（用于 Leader 立单）**：这不是 `angle` 一个函数的缺陷，覆盖 `real/imag/sqrt/log/angle/power` 五族共 8 格，
   根因在**复数乘法的 `0*Inf` 处理**，第 20 格另属 `sqrt` 的 ∞ 语义。**建议另立单，不在 ELFUN-INV 里只修 `angle`/`asin`/`acos` 三个点。**

证据（`F:\软件开发\TensorLab\.tmp\k13\cmplx\`）：

| 文件 | bytes | sha256 | mtime |
|---|---|---|---|
| `probe_cmplx.m` | 898 | `4E4B5EBA251C98BF18B14FE3006122BA688309F51964E4CF23F13383951F7A90` | 04:25:40.571 |
| `run_ml.bat` | 222 | `0071D20ECED54BA8F276085F6D36B7D63BD26113FEBB734C23AB6602E3843DBD` | 04:26:02.678 |
| `probe_cmplx_tl_stdout.txt` | 273 | `BD3AAE0730B7A2FDE5E39FF9648E5D1D3B216D14F8EBF1BF7D44E1C09C0750B6` | 04:27:10.419 |
| `probe_cmplx_tl_stderr.txt` | 13 | `A8E81D2EBE8DE9B39E51C7EB35F63D08DD43E31FC752653999F3C93A104D82C4` | 04:27:10.423 |
| `ml_stdout.txt` | 316 | `7A104111F67F28C4F9C0C594D830861EB37EE71BD4F1289B4B0DD8450A5BDC8D` | 04:27:19.089 |
| `ml_stderr.txt` | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 04:27:11.158 |

TL 退出码 **0**，MATLAB bat 退出码 **0**。

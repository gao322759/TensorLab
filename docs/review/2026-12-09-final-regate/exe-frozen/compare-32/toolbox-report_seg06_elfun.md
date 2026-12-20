# TensorLab 自写 m 函数测试报告

- 日期：2026-12-09
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261209-201424/`；日志 `target/toolbox-tests/last-run-20261209-201424.log`；逐函数 exit/elapsed `run-trace-functions-20261209-201424.json`
- 预算：单用例 60s（`--timeout`），整函数 max(120s, 20s×用例数)（`--fn-timeout` 可覆盖）；两者都通过 `--timeout-ms` 显式传给 CLI
- MATLAB：R2026a
- 范围：`toolbox/` 下全部公开 m 函数（不含 RunMat 内置函数）
- 用例：每个函数 3 组正常值、2 组临界值、2 组越界/异常值
- 精度判据：`max_abs <= tol` 或 `max_rel <= tol`（各函数单独设置 tol）

复现方式：

```bash
node tests/toolbox_compare.mjs            # TensorLab + MATLAB 全量对比
node tests/toolbox_compare.mjs --category signal   # 只测某一分类
node tests/toolbox_compare.mjs --no-matlab         # 只跑 TensorLab
```

用例定义：`tests/toolbox_cases/<category>.json`（每个函数 3 正常 / 2 临界 / 2 异常）。

## 汇总

| 指标 | 数量 |
|---|---:|
| 函数 | 26 |
| 用例 | 200 |
| PASS | 200 |
| FAIL | 0 |
| WARN | 0 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 0 |
| SKIP | 0 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 200 + FAIL 0 + WARN 0 + KNOWN 0 + KNOWN-CASE 0 + SKIP 0 + TIMEOUT 0 + CRASH 0 = **200**；分母（本轮用例数）= **200** ⇒ 相等 ✅

> KNOWN-CASE **不计入 PASS**，也不等于「已验证通过」：它只说明该用例的差异已被用户裁定并登记在 `docs/gaps.md`，故单写「0 FAIL」不构成通过结论（须同时看 PASS 与 KNOWN-CASE 各是多少）。

> 三类不通过必须分开读：**FAIL = 算错了**（有结果但与 MATLAB 不符 / TensorLab 报错），**TIMEOUT = 跑不完**（单用例超出预算，CLI 以 124 退出），**CRASH = 真崩溃**（非零退出且不是 124，如 0xC0000005）。把后两者并进 FAIL 会把"读不完"记成"算错了"。

## 判定口径

| 判定 | 含义 |
|---|---|
| PASS | TensorLab 无错误，且与 MATLAB 数值差在 tol 内（或正常/临界用例与 MATLAB 一致） |
| FAIL | TensorLab 报错、结果数量/数值超出 tol（**算错了**） |
| TIMEOUT | 单用例超出预算、CLI 以 124 退出（**跑不完**，不作算法对错的判据；2026-12-07 前被记成 FAIL/CRASH） |
| CRASH | 非零退出且退出码不是 124（**真崩溃**，如 0xC0000005 访问违例） |
| WARN | 非缺陷性差异：MATLAB 与 TensorLab 均拒绝该输入、形状不同但数值一致、或越界输入被接受但未报错 |
| KNOWN | 机制级：RunMat 内核限制（K2 标量切片、K21 logical 张量运算），非本函数算法问题 |
| KNOWN-CASE | **用例级已知差异**：该用例已在 `docs/gaps.md` 登记且经用户裁定，数值差异照样计算并写进报告，只是不记 FAIL。**不等于 PASS**；引用非法（gap 不存在/已关闭/reason 空或模糊）时一律记 FAIL |
| SKIP | 无可对比的 MATLAB 实现（如 Global Optimization 未授权、API 子集差异） |

精度判据：对每个对比变量取 `max_abs` 与 `max_rel`，满足 `max_abs <= tol || max_rel <= tol` 即通过；`tol` 由各函数在用例文件中单独设置。

判定顺序（2026-12-07 度量修复后）：**known 声明非法（fail-closed，直接 FAIL）** → 超时/崩溃 → 无结果 → **RunMat 内核限制（K2/K21）优先判定** → 越界用例分支 → 双方报错 → 无 MATLAB 对照 → 数值比较（**此处才判 KNOWN-CASE**）。内核限制优先于用例类型：abnormal 用例若报错原因命中已登记内核限制，同样记 KNOWN（修复前这类被记成 PASS/WARN，掩盖了内核限制）。

序列化（两侧共用同一段生成代码，见 `emitBlock`）：`numel==1` 的标量直接打印 `real/imag`，其余用 `x(:)` 展平逐元素打印；临时变量为 `tl_d/tl_n/tl_v/tl_i/tl_j`，不与用例的 compare 变量同名。

## 分类汇总

| 分类 | 函数 | 用例 | PASS | FAIL | TIMEOUT | CRASH | WARN | KNOWN | KNOWN-CASE | SKIP |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| elfun | 26 | 200 | 200 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

## `acosd`

> R2026a 实测：acosd(x)=rad2deg(acos(x))，real \|x\|>1 走复分支。内核 acos 在 real x>1 的虚部符号与 MATLAB 相反，m 层用 conj 修正（RUN_REPORT §4）。用例都取 >=2 元素是为了绕开内核 K2（1x1 结果无法 y(:) 切片，会被判 KNOWN 而非真对比）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `acosd-normal-1` | normal | `y=acosd([0.5 0.25]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acosd-normal-2` | normal | `y=acosd(a);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acosd-normal-3` | normal | `y=acosd([0.5 0.25+0.5i; -0.5 1i]);` | ok | ok | **PASS** | max_abs=1.421e-14 max_rel=1.184e-16 |
| `acosd-boundary-4` | boundary | `y=acosd([1 -1 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acosd-boundary-5` | boundary | `y=acosd([2 3]);` | ok | ok | **PASS** | max_abs=1.421e-14 max_rel=1.407e-16 |
| `acosd-abnormal-6` | abnormal | `y=acosd('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `acosd-abnormal-7` | abnormal | `y=acosd(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `asind`

> R2026a 实测：asind(x)=rad2deg(asin(x))；real \|x\|>1 走复分支，内核 asin 与 MATLAB 一致。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `asind-normal-1` | normal | `y=asind([0.5 -0.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `asind-normal-2` | normal | `y=asind(a);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `asind-normal-3` | normal | `y=asind([0.5 1i; -0.5 1+1i]);` | ok | ok | **PASS** | max_abs=1.421e-14 max_rel=1.979e-16 |
| `asind-boundary-4` | boundary | `y=asind([1 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `asind-boundary-5` | boundary | `y=asind([-2 2]);` | ok | ok | **PASS** | max_abs=1.421e-14 max_rel=1.210e-16 |
| `asind-abnormal-6` | abnormal | `y=asind('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `asind-abnormal-7` | abnormal | `y=asind(true);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `acot`

> R2026a 实测：real x 上 acot(x)=atan(1/x)，值域 (-pi/2,pi/2]，acot(0)=pi/2（不是 [0,pi]）。纯虚 \|x\|<1 的内核 atan 分支偏差在 m 层按 sign(imag(x)) 补 ±pi。 【本批加尺子·±0】boundary 该条为本轮新增：改前该点符号丢失/给 NaN，改后与 R2026a 逐位一致（见 docs/review/2026-12-09-p0-elfun-1/REPORT.md §2.2/§7.1）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `acot-normal-1` | normal | `y=acot([0.5 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acot-normal-2` | normal | `y=acot(a);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acot-normal-3` | normal | `y=acot([1+1i 0.5i]);` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=3.336e-17 |
| `acot-boundary-4` | boundary | `y=acot([0 -0.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acot-boundary-5` | boundary | `y=acot([1e-8 -1e-8]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acot-boundary-6` | boundary | `y=[acot(0), acot(-1*0)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acot-abnormal-7` | abnormal | `y=acot('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `acot-abnormal-8` | abnormal | `y=acot(1,2);` | error: semantic function acot expected 1 inputs, got 2 | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function acot expected 1 inputs, got 2 |

## `acotd`

> R2026a 实测：acotd(x)=rad2deg(atan(1/x))，值域 (-90,90]，acotd(0)=90。 【本批加尺子·±0】boundary 该条为本轮新增：改前该点符号丢失/给 NaN，改后与 R2026a 逐位一致（见 docs/review/2026-12-09-p0-elfun-1/REPORT.md §2.2/§7.1）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `acotd-normal-1` | normal | `y=acotd([0.5 2]);` | ok | ok | **PASS** | max_abs=7.105e-15 max_rel=1.120e-16 |
| `acotd-normal-2` | normal | `y=acotd(a);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acotd-normal-3` | normal | `y=acotd([1+1i 0.5i]);` | ok | ok | **PASS** | max_abs=5.024e-15 max_rel=5.270e-17 |
| `acotd-boundary-4` | boundary | `y=acotd([0 -0.5]);` | ok | ok | **PASS** | max_abs=7.105e-15 max_rel=7.895e-17 |
| `acotd-boundary-5` | boundary | `y=acotd([1e-8 -1e-8]);` | ok | ok | **PASS** | max_abs=1.421e-14 max_rel=1.579e-16 |
| `acotd-boundary-6` | boundary | `y=[acotd(0), acotd(-1*0)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acotd-abnormal-7` | abnormal | `y=acotd('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `acotd-abnormal-8` | abnormal | `y=acotd(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `acoth`

> R2026a 实测：acoth(x)=atanh(1/x)；real x in (-1,0) 的内核 atanh 虚部符号相反，m 层用 conj 修正。 【本批加尺子·±0】boundary 该条为本轮新增：改前该点符号丢失/给 NaN，改后与 R2026a 逐位一致（见 docs/review/2026-12-09-p0-elfun-1/REPORT.md §2.2/§7.1）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `acoth-normal-1` | normal | `y=acoth([2 -2]);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=2.021e-16 |
| `acoth-normal-2` | normal | `y=acoth(a);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=2.021e-16 |
| `acoth-normal-3` | normal | `y=acoth([1+1i 2+3i]);` | ok | ok | **PASS** | max_abs=6.206e-17 max_rel=9.069e-17 |
| `acoth-boundary-4` | boundary | `y=acoth([0.5 -0.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acoth-boundary-5` | boundary | `y=acoth([1.5 -1.5]);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.380e-16 |
| `acoth-boundary-6` | boundary | `y=[imag(acoth(0)), imag(acoth(-1*0))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acoth-abnormal-7` | abnormal | `y=acoth('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `acoth-abnormal-8` | abnormal | `y=acoth(true);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `acsc`

> R2026a 实测：acsc(x)=asin(1/x)；acsc(0) 的极限是 pi/2 - Inf*i（R2026a 分支伪影，m 层按实测值实现）。 【本批加尺子·±0】boundary 该条为本轮新增：改前该点符号丢失/给 NaN，改后与 R2026a 逐位一致（见 docs/review/2026-12-09-p0-elfun-1/REPORT.md §2.2/§7.1）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `acsc-normal-1` | normal | `y=acsc([2 -2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acsc-normal-2` | normal | `y=acsc(a);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acsc-normal-3` | normal | `y=acsc([1+1i 2+3i]);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.592e-16 |
| `acsc-boundary-4` | boundary | `y=acsc([1 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acsc-boundary-5` | boundary | `y=acsc([0.5 -0.5]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.083e-16 |
| `acsc-boundary-6` | boundary | `y=[real(acsc(0)), real(acsc(-1*0)), sign(imag(acsc(0))), sign(imag(acsc(-1*0)))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acsc-abnormal-7` | abnormal | `y=acsc('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `acsc-abnormal-8` | abnormal | `y=acsc(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `acscd`

> R2026a 实测：acscd(x)=rad2deg(asin(1/x))；acscd(0) = 90 - Inf*i（实测值）。 【本批加尺子·±0】boundary 该条为本轮新增：改前该点符号丢失/给 NaN，改后与 R2026a 逐位一致（见 docs/review/2026-12-09-p0-elfun-1/REPORT.md §2.2/§7.1）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `acscd-normal-1` | normal | `y=acscd([2 -2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acscd-normal-2` | normal | `y=acscd(a);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acscd-normal-3` | normal | `y=acscd([1+1i 2+3i]);` | ok | ok | **PASS** | max_abs=7.944e-15 max_rel=1.989e-16 |
| `acscd-boundary-4` | boundary | `y=acscd([1 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acscd-boundary-5` | boundary | `y=acscd([0.5 -0.5]);` | ok | ok | **PASS** | max_abs=1.421e-14 max_rel=1.210e-16 |
| `acscd-boundary-6` | boundary | `y=[real(acscd(0)), real(acscd(-1*0)), sign(imag(acscd(0))), sign(imag(acscd(-1*0)))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acscd-abnormal-7` | abnormal | `y=acscd('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `acscd-abnormal-8` | abnormal | `y=acscd(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `acsch`

> R2026a 实测：acsch(x)=asinh(1/x)，acsch(0)=Inf。 【本批加尺子·±0】boundary 该条为本轮新增：改前该点符号丢失/给 NaN，改后与 R2026a 逐位一致（见 docs/review/2026-12-09-p0-elfun-1/REPORT.md §2.2/§7.1）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `acsch-normal-1` | normal | `y=acsch([2 -2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acsch-normal-2` | normal | `y=acsch(a);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acsch-normal-3` | normal | `y=acsch([1+1i 2+3i]);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.592e-16 |
| `acsch-boundary-4` | boundary | `y=acsch([1 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acsch-boundary-5` | boundary | `y=acsch([1e-8 -1e-8]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acsch-boundary-6` | boundary | `y=[sign(acsch(0)), sign(acsch(-1*0))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acsch-abnormal-7` | abnormal | `y=acsch('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `acsch-abnormal-8` | abnormal | `y=acsch(false);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `asec`

> R2026a 实测：asec(x)=acos(1/x)=pi/2-asin(1/x)（主值），值域 [0,pi]；m 层用 asin 形式以避开内核 acos 的实轴分支偏差。 【本批加尺子·±0】boundary 该条为本轮新增：改前该点符号丢失/给 NaN，改后与 R2026a 逐位一致（见 docs/review/2026-12-09-p0-elfun-1/REPORT.md §2.2/§7.1）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `asec-normal-1` | normal | `y=asec([2 -2]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.060e-16 |
| `asec-normal-2` | normal | `y=asec(a);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.060e-16 |
| `asec-normal-3` | normal | `y=asec([1+1i 2+3i]);` | ok | ok | **PASS** | max_abs=2.371e-16 max_rel=1.648e-16 |
| `asec-boundary-4` | boundary | `y=asec([1 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `asec-boundary-5` | boundary | `y=asec([0.5 -0.5]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=6.518e-17 |
| `asec-boundary-6` | boundary | `y=[real(asec(0)), real(asec(-1*0)), sign(imag(asec(0))), sign(imag(asec(-1*0)))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `asec-abnormal-7` | abnormal | `y=asec('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `asec-abnormal-8` | abnormal | `y=asec(1,2);` | error: semantic function asec expected 1 inputs, got 2 | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function asec expected 1 inputs, got 2 |

## `asecd`

> R2026a 实测：asecd(x)=rad2deg(acos(1/x))=90-rad2deg(asin(1/x))，值域 [0,180]。 【本批加尺子·±0】boundary 该条为本轮新增：改前该点符号丢失/给 NaN，改后与 R2026a 逐位一致（见 docs/review/2026-12-09-p0-elfun-1/REPORT.md §2.2/§7.1）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `asecd-normal-1` | normal | `y=asecd([2 -2]);` | ok | ok | **PASS** | max_abs=1.421e-14 max_rel=1.184e-16 |
| `asecd-normal-2` | normal | `y=asecd(a);` | ok | ok | **PASS** | max_abs=1.421e-14 max_rel=1.184e-16 |
| `asecd-normal-3` | normal | `y=asecd([1+1i 2+3i]);` | ok | ok | **PASS** | max_abs=1.518e-14 max_rel=1.841e-16 |
| `asecd-boundary-4` | boundary | `y=asecd([1 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `asecd-boundary-5` | boundary | `y=asecd([0.5 -0.5]);` | ok | ok | **PASS** | max_abs=1.421e-14 max_rel=7.281e-17 |
| `asecd-boundary-6` | boundary | `y=[real(asecd(0)), real(asecd(-1*0)), sign(imag(asecd(0))), sign(imag(asecd(-1*0)))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `asecd-abnormal-7` | abnormal | `y=asecd('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `asecd-abnormal-8` | abnormal | `y=asecd(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `asech`

> R2026a 实测：asech(x)=acosh(1/x)；asech(1)=0，asech(-1)=0+pi*i，asech(0)=Inf。 【本批加尺子·±0】boundary 该条为本轮新增：改前该点符号丢失/给 NaN，改后与 R2026a 逐位一致（见 docs/review/2026-12-09-p0-elfun-1/REPORT.md §2.2/§7.1）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `asech-normal-1` | normal | `y=asech([0.5 0.9]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `asech-normal-2` | normal | `y=asech(a);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `asech-normal-3` | normal | `y=asech([1+1i 2+3i]);` | ok | ok | **PASS** | max_abs=3.140e-16 max_rel=2.182e-16 |
| `asech-boundary-4` | boundary | `y=asech([1 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `asech-boundary-5` | boundary | `y=asech([0.5 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `asech-boundary-6` | boundary | `y=[sign(asech(0)), double(isnan(asech(-1*0)))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `asech-abnormal-7` | abnormal | `y=asech('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `asech-abnormal-8` | abnormal | `y=asech(true);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `atan2d`

> R2026a 实测：atan2d(y,x)=rad2deg(atan2(y,x))，四象限；atan2d(0,0)=0，atan2d(0,-1)=180，atan2d(1,0)=90。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `atan2d-normal-1` | normal | `y=atan2d([1 0.5],[1 -0.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `atan2d-normal-2` | normal | `y=atan2d(p,q);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `atan2d-normal-3` | normal | `y=atan2d([0.5 -0.5],[0.5 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `atan2d-boundary-4` | boundary | `y=atan2d([0 0],[0 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `atan2d-boundary-5` | boundary | `y=atan2d([1 -1],[-1 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `atan2d-boundary-6` | boundary | `y=atan2d([-1*0, -1*0], [0, -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `atan2d-abnormal-7` | abnormal | `y=atan2d('x',1);` | error: Invalid data type. Arguments must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Arguments must be double or single. |
| `atan2d-abnormal-8` | abnormal | `y=atan2d(1);` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `atand`

> atan(x)*180/pi elementwise; complex supported. 【elfun-2·判别力=实测级】改前 atand(±1i) 实部为 NaN（复数乘法遇 Inf 虚部产生 0*Inf），atand(±2i/±3i/±1.5i) 实部符号与 R2026a 相反（-90 给成 +90）；改后与 R2026a 一致。atand(1i) 的虚部是 Inf，进不了对比口径，boundary 新增条只断言 sign(real(atand(1i)))=0 这一有限投影。见 docs/review/2026-12-09-p0-elfun-2/REPORT.md §2/§7。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `atand-normal-1` | normal | `y=atand([0 1 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `atand-normal-2` | normal | `y=atand([0.5 2100]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `atand-normal-3` | normal | `y=atand([1+1i 2]);` | ok | ok | **PASS** | max_abs=7.105e-15 max_rel=1.120e-16 |
| `atand-boundary-4` | boundary | `y=atand([0 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `atand-boundary-5` | boundary | `y=atand([1e6 -1e6]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `atand-boundary-6` | boundary | `y=[sign(real(atand(1i))) real(atand(2i)) imag(atand(2i)) real(atand(-2i)) imag(atand(-2i))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `atand-abnormal-7` | abnormal | `y=atand('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `atand-abnormal-8` | abnormal | `y=atand(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `cot`

> cot(x)=1/tan(x); finite near pi/2 (1/tan)

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `cot-normal-1` | normal | `y=cot([0.5 12]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.213e-16 |
| `cot-normal-2` | normal | `y=cot([pi/4 pi/3]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.220e-16 |
| `cot-normal-3` | normal | `y=cot([1+1i 2]);` | ok | ok | **PASS** | max_abs=2.371e-16 max_rel=2.650e-16 |
| `cot-boundary-4` | boundary | `y=cot([pi/2 pi/4]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.220e-16 |
| `cot-boundary-5` | boundary | `y=cot([1e-8 1-1e-8]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cot-abnormal-6` | abnormal | `y=cot('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `cot-abnormal-7` | abnormal | `y=cot(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `cotd`

> degrees-domain cotangent via exact folding 180-x; the degree-domain subtraction 180-X is exact (Sterbenz) so near the singularity 179.999999 the folded value matches R2026a to ~1 ulp (both -57295779.65774). cotd(90)=0, cotd(0)=Inf, cotd(180)=-Inf preserved. 【elfun-2·判别力=实测级】极点符号 = (-1)^n ÷ sign(SIND 的零)，而 SIND 的零符号跟随输入符号（R2026a 的 SIND(-180)=-0）；内核 SIND 不保号、折叠又把输入符号丢了，故极点值在 cotd 内直接组装。改前 cotd(-180)/cotd(-1*0)/cotd(-360) 三个极点符号全错（-Inf/+Inf/-Inf 写成 +Inf/+Inf/+Inf）。boundary 新增条用 sign() 有限投影断言 4 个极点符号（Inf 不能进对比口径）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `cotd-normal-1` | normal | `y=cotd([45 90]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cotd-normal-2` | normal | `y=cotd([30 60]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cotd-normal-3` | normal | `y=cotd([45+45i 90]);` | ok | ok | **PASS** | max_abs=3.511e-16 max_rel=3.511e-16 |
| `cotd-boundary-4` | boundary | `y=cotd([0.001 179.999]);` | ok | ok | **PASS** | max_abs=7.276e-12 max_rel=1.270e-16 |
| `cotd-boundary-5` | boundary | `y=cotd([1e-6 179.999999]);` | ok | ok | **PASS** | max_abs=7.451e-9 max_rel=1.300e-16 |
| `cotd-boundary-6` | boundary | `y=[sign(cotd(-180)) sign(cotd(180)) sign(cotd(-1*0)) sign(cotd(-360))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cotd-abnormal-7` | abnormal | `y=cotd('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `cotd-abnormal-8` | abnormal | `y=cotd(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `coth`

> coth=1/tanh; saturates to 1 for large x. 【elfun-2·判别力=实测级】\|real(x)\|>~710 及 x=±Inf 时 COSH 与 SINH 同时溢出为 Inf，商为 NaN；改前 coth(1000)/coth(±Inf)/coth(1000+1i) 全返回 NaN，改后按 sign(real(x)) 恢复为 ±1（R2026a 实测 coth(1000)=1、coth(-1000)=-1、coth(1000+1i)=1+0i）。boundary 新增条为本轮加尺子。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `coth-normal-1` | normal | `y=coth([0.5 1 2]);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=2.052e-16 |
| `coth-normal-2` | normal | `y=coth([1 -1 0.5]);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=2.052e-16 |
| `coth-normal-3` | normal | `y=coth([1+1i 2]);` | ok | ok | **PASS** | max_abs=2.371e-16 max_rel=2.286e-16 |
| `coth-boundary-4` | boundary | `y=coth([1e-8 1+1e-8]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.220e-24 |
| `coth-boundary-5` | boundary | `y=coth([30 40]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `coth-boundary-6` | boundary | `y=[coth(1000) coth(-1000) coth(1e3+1i) sign(coth(Inf))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `coth-abnormal-7` | abnormal | `y=coth('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `coth-abnormal-8` | abnormal | `y=coth(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `csc`

> csc=1/sin

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `csc-normal-1` | normal | `y=csc([0.5 1 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `csc-normal-2` | normal | `y=csc([pi/6 pi/2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `csc-normal-3` | normal | `y=csc([1+1i 2]);` | ok | ok | **PASS** | max_abs=1.241e-16 max_rel=1.129e-16 |
| `csc-boundary-4` | boundary | `y=csc([1e-8 pi-1e-8]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `csc-boundary-5` | boundary | `y=csc([pi/2 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `csc-abnormal-6` | abnormal | `y=csc('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `csc-abnormal-7` | abnormal | `y=csc(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `cscd`

> degrees-domain cosecant via exact 180-x / 360-x folding. CSCD(180)=Inf and CSCD(0)=Inf are implemented, but a pole point cannot appear in a comparison case (Inf-Inf yields NaN), hence 150 is used in normal-2. 【elfun-2·判别力=实测级】极点符号：CSCD(n*180)=1/SIND(n*180)，符号跟随输入符号（R2026a 实测 CSCD(-180)=-Inf、CSCD(-360)=-Inf），改前一律给 +Inf；现由 cscd 按 sign(x) 直接组装极点值。boundary 新增条用 sign() 有限投影断言 4 个极点符号，未把采样点从极点挪开。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `cscd-normal-1` | normal | `y=cscd([30 90]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cscd-normal-2` | normal | `y=cscd([45 150]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cscd-normal-3` | normal | `y=cscd([45+45i 90]);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.110e-16 |
| `cscd-boundary-4` | boundary | `y=cscd([0.001 179.999]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cscd-boundary-5` | boundary | `y=cscd([1e-6 90]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cscd-boundary-6` | boundary | `y=[sign(cscd(-180)) sign(cscd(180)) sign(cscd(-360)) sign(cscd(360))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cscd-abnormal-7` | abnormal | `y=cscd('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `cscd-abnormal-8` | abnormal | `y=cscd(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `csch`

> csch=1/sinh; decays ~2e^-x

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `csch-normal-1` | normal | `y=csch([0.5 1 2]);` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=2.893e-17 |
| `csch-normal-2` | normal | `y=csch([1 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `csch-normal-3` | normal | `y=csch([1+1i 2]);` | ok | ok | **PASS** | max_abs=1.241e-16 max_rel=1.794e-16 |
| `csch-boundary-4` | boundary | `y=csch([1e-8 1+1e-8]);` | ok | ok | **PASS** | max_abs=1.490e-8 max_rel=1.490e-16 |
| `csch-boundary-5` | boundary | `y=csch([20 30]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `csch-abnormal-6` | abnormal | `y=csch('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `csch-abnormal-7` | abnormal | `y=csch(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `nthroot`

> real nth root; negative x requires odd integer n (NegXNotOddIntegerN)

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `nthroot-normal-1` | normal | `y=nthroot([8 27],3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nthroot-normal-2` | normal | `y=nthroot([32 -32],5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nthroot-normal-3` | normal | `y=nthroot([64 729],6);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nthroot-boundary-4` | boundary | `y=nthroot([2 -2],3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nthroot-boundary-5` | boundary | `y=nthroot([1024 59049],5);` | ok | ok | **PASS** | max_abs=1.776e-15 max_rel=1.974e-16 |
| `nthroot-abnormal-6` | abnormal | `y=nthroot([-4 4],2);` | error: X must be nonnegative when N is an even integer. | error: MATLAB:nthroot:NegXNotOddIntegerN 如果 X 为负数，那么 N 必须为奇数。 | **PASS** | TensorLab 按预期报错：X must be nonnegative when N is an even integer. |
| `nthroot-abnormal-7` | abnormal | `y=nthroot(8);` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `reallog`

> log for real x>=0; errors on negative/complex/non-float. 【elfun-2】错误 identifier 对齐 R2026a：复数入参 MATLAB:validators:mustBeReal（改前 reallog:complexInput）、负数入参 MATLAB:reallog:complexResult（改前 reallog:negativeInput），msg 为本项目自写。abnormal 新增条断言复数入参必须被拒——不绑 identifier（两侧都拒绝即通过，见 docs/review/2026-12-09-p0-elfun-2/REPORT.md §8 陷阱①）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `reallog-normal-1` | normal | `y=reallog([1 10]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `reallog-normal-2` | normal | `y=reallog([0.5 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `reallog-normal-3` | normal | `y=reallog([1e10 1e-10]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `reallog-boundary-4` | boundary | `y=reallog([1 eps]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `reallog-boundary-5` | boundary | `y=reallog([1e300 1e-300]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `reallog-abnormal-6` | abnormal | `y=reallog([1 -1]);` | error: Reallog produced a complex result. Use LOG for negative inputs. | error: MATLAB:reallog:complexResult Reallog 生成了复数结果。 | **PASS** | TensorLab 按预期报错：Reallog produced a complex result. Use LOG for negative inputs. |
| `reallog-abnormal-7` | abnormal | `y=reallog('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `reallog-abnormal-8` | abnormal | `y=reallog([1 2i]);  % 守门用例·非判别用例（改前改后同绿，仅防回归；不计入判别用例条数，identifier 差异只在探针级取证）` | error: Value must be real. Use LOG for complex inputs. | error: MATLAB:validators:mustBeReal 位置 1 处的参数无效。 值必须为实数。 | **PASS** | TensorLab 按预期报错：Value must be real. Use LOG for complex inputs. |

## `realpow`

> x.^p for real; negative base with non-integer p errors; sizes must match. 【elfun-2·判别力=实测级】改前 realpow(1i,2)/realpow(2,1i) 静默返回复数值（R2026a 报 mustBeReal），现补实数校验；负底非整数指数的 identifier 由 realpow:negativeBaseNonInteger 对齐为 MATLAB:realpow:complexResult。abnormal 新增条断言复数入参必须被拒（不绑 identifier）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `realpow-normal-1` | normal | `y=realpow([2 4],[1 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `realpow-normal-2` | normal | `y=realpow([1 1],[-1 0.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `realpow-normal-3` | normal | `y=realpow([0 9],[0.5 0.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `realpow-boundary-4` | boundary | `y=realpow([0 1],[1 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `realpow-boundary-5` | boundary | `y=realpow([2 -2],[0 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `realpow-abnormal-6` | abnormal | `y=realpow([-2 2],[0.5 1]);` | error: Realpow produced a complex result. Use POWER (.^) instead. | error: MATLAB:realpow:complexResult Realpow 生成了复数结果。 | **PASS** | TensorLab 按预期报错：Realpow produced a complex result. Use POWER (.^) instead. |
| `realpow-abnormal-7` | abnormal | `y=realpow([2 3],[1 2 3]);` | error: X and P must have compatible sizes. | error: MATLAB:sizeDimensionsMustMatch 对于此运算，数组的大小不兼容。 | **PASS** | TensorLab 按预期报错：X and P must have compatible sizes. |
| `realpow-abnormal-8` | abnormal | `y=realpow([1i 2],[1 2]);` | error: Value must be real. Use POWER (.^) for complex inputs. | error: MATLAB:validators:mustBeReal 位置 1 处的参数无效。 值必须为实数。 | **PASS** | TensorLab 按预期报错：Value must be real. Use POWER (.^) for complex inputs. |

## `sec`

> sec=1/cos; sec(pi/2)=1/cos(pi/2) large finite

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `sec-normal-1` | normal | `y=sec([0 1 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sec-normal-2` | normal | `y=sec([pi/3 pi/6]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sec-normal-3` | normal | `y=sec([1+1i 2]);` | ok | ok | **PASS** | max_abs=1.241e-16 max_rel=5.165e-17 |
| `sec-boundary-4` | boundary | `y=sec([0 1e-300]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sec-boundary-5` | boundary | `y=sec([pi/2 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sec-abnormal-6` | abnormal | `y=sec('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `sec-abnormal-7` | abnormal | `y=sec(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `secd`

> degrees-domain secant; avoids exact 90 (pole)

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `secd-normal-1` | normal | `y=secd([0 60]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `secd-normal-2` | normal | `y=secd([45 30]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.570e-16 |
| `secd-normal-3` | normal | `y=secd([45+45i 60]);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=2.220e-16 |
| `secd-boundary-4` | boundary | `y=secd([89.999 90.001]);` | ok | ok | **PASS** | max_abs=2.219e-7 max_rel=3.873e-12 |
| `secd-boundary-5` | boundary | `y=secd([180 360]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `secd-boundary-6` | boundary | `y=secd([1e6 1e9 1e15]);  % 判别用例(实测级)：改前 1e9 相对误差 6.5e-9、1e15 相对误差 4.8e-3，必红；改后逐位对齐` | ok | ok | **PASS** | max_abs=1.243e-14 max_rel=2.159e-15 |
| `secd-abnormal-7` | abnormal | `y=secd('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `secd-abnormal-8` | abnormal | `y=secd(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `sech`

> sech=1/cosh; decays

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `sech-normal-1` | normal | `y=sech([0 1 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sech-normal-2` | normal | `y=sech([0.5 -0.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sech-normal-3` | normal | `y=sech([1+1i 2]);` | ok | ok | **PASS** | max_abs=1.241e-16 max_rel=1.606e-16 |
| `sech-boundary-4` | boundary | `y=sech([0 1e-300]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sech-boundary-5` | boundary | `y=sech([40 50]);` | ok | ok | **PASS** | max_abs=1.541e-33 max_rel=1.813e-16 |
| `sech-boundary-6` | boundary | `y=sech([710+1i 715+1i 1000+1i]);  % 判别用例(实测级)：改前返回 [0 NaN+NaNi NaN+NaNi]，必红；改后 710+1i 逐位对齐 R2026a、其余为 0` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sech-abnormal-7` | abnormal | `y=sech('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `sech-abnormal-8` | abnormal | `y=sech(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `cplxpair`

> pairs sorted by real ascending, -imag before +imag, reals tail

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `cplxpair-normal-1` | normal | `y=cplxpair([1+1i 1-1i 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cplxpair-normal-2` | normal | `y=cplxpair([3 1+1i 1-1i]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cplxpair-normal-3` | normal | `y=cplxpair([0.5 1+1i 1-1i]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cplxpair-boundary-4` | boundary | `y=cplxpair([3+1i 3-1i 1+1i 1-1i]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cplxpair-boundary-5` | boundary | `y=cplxpair([1+1i 1-1i]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cplxpair-abnormal-6` | abnormal | `y=cplxpair([2+2i 1+1i]);` | error: Complex values must occur in complex conjugate pairs. | error: MATLAB:cplxpair:ComplexValuesPaired 不能为复数配对。 | **PASS** | TensorLab 按预期报错：Complex values must occur in complex conjugate pairs. |
| `cplxpair-abnormal-7` | abnormal | `y=cplxpair('x');` | error: Input must be double or single. | error: MATLAB:eps:invalidClassName 类名称必须为支持 EPS 的类，例如 "double" 或 "single"。 | **PASS** | TensorLab 按预期报错：Input must be double or single. |


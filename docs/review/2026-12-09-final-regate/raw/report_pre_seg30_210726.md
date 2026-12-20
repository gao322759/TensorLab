# TensorLab 自写 m 函数测试报告

- 日期：2026-12-09
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261209-210311/`；日志 `target/toolbox-tests/last-run-20261209-210311.log`；逐函数 exit/elapsed `run-trace-functions-20261209-210311.json`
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
| 用例 | 182 |
| PASS | 182 |
| FAIL | 0 |
| WARN | 0 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 0 |
| SKIP | 0 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 182 + FAIL 0 + WARN 0 + KNOWN 0 + KNOWN-CASE 0 + SKIP 0 + TIMEOUT 0 + CRASH 0 = **182**；分母（本轮用例数）= **182** ⇒ 相等 ✅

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
| specfun | 26 | 182 | 182 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

## `cart2pol`

> theta=atan2(y,x), rho=hypot(x,y); (0,-1)->theta=pi, rho=1. 多输出必须 code 内赋名再比对。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `cart2pol-normal-1` | normal | `[theta, rho] = cart2pol([1 -1],[1 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cart2pol-normal-2` | normal | `[theta, rho] = cart2pol([3 0],[4 5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cart2pol-normal-3` | normal | `[theta, rho] = cart2pol([1 2 -3],[1 -2 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cart2pol-boundary-4` | boundary | `[theta, rho] = cart2pol([0 0],[0 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cart2pol-boundary-5` | boundary | `[theta, rho] = cart2pol([-1 1],[-1 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cart2pol-abnormal-6` | abnormal | `y=cart2pol('x','x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `cart2pol-abnormal-7` | abnormal | `y=cart2pol({1},1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:validators:mustBeReal 位置 1 处的参数无效。 值必须为实数。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `cart2sph`

> az=atan2(y,x), el=atan2(z,hypot(x,y)), r=hypot(hypot(x,y),z); (0,0,±1)->el=±pi/2。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `cart2sph-normal-1` | normal | `[az, el, r] = cart2sph([1 -1],[1 1],[1 -1]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.282e-16 |
| `cart2sph-normal-2` | normal | `[az, el, r] = cart2sph([1 2],[0 3],[-4 5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cart2sph-normal-3` | normal | `[az, el, r] = cart2sph([1 0],[1 0],[1 2]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.110e-16 |
| `cart2sph-boundary-4` | boundary | `[az, el, r] = cart2sph([0 0],[0 0],[1 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cart2sph-boundary-5` | boundary | `[az, el, r] = cart2sph([1 -1],[0 0],[0 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cart2sph-abnormal-6` | abnormal | `y=cart2sph('x','x','x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `cart2sph-abnormal-7` | abnormal | `y=cart2sph({1},1,1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:validators:mustBeReal 位置 1 处的参数无效。 值必须为实数。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `beta`

> B(x,y)=Gamma(x)Gamma(y)/Gamma(x+y); beta(1,1)=1, beta(0.5,0.5)=pi, beta(1e-8,1)~1e8 有限。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `beta-normal-1` | normal | `y=beta([1 2],[2 3]);` | ok | ok | **PASS** | max_abs=1.388e-16 max_rel=2.776e-16 |
| `beta-normal-2` | normal | `y=beta([0.5 1.5],[1 2]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.110e-16 |
| `beta-normal-3` | normal | `y=beta([2 3],[0.5 0.5]);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=3.331e-16 |
| `beta-boundary-4` | boundary | `y=beta([1e-8 1],[1 1]);` | ok | ok | **PASS** | max_abs=2.235e-7 max_rel=2.235e-15 |
| `beta-boundary-5` | boundary | `y=beta([0.5 0.5],[0.5 0.5]);` | ok | ok | **PASS** | max_abs=3.553e-15 max_rel=1.131e-15 |
| `beta-abnormal-6` | abnormal | `y=beta('x',1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `beta-abnormal-7` | abnormal | `y=beta(1,2,3);` | error: semantic function beta expected 2 inputs, got 3 | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function beta expected 2 inputs, got 3 |

## `betaln`

> log B(x,y); betaln(1e-300,1)=690.77553 (实测), betaln(1000,1)=-log(1000)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `betaln-normal-1` | normal | `y=betaln([1 2],[2 3]);` | ok | ok | **PASS** | max_abs=2.665e-15 max_rel=1.072e-15 |
| `betaln-normal-2` | normal | `y=betaln([0.5 1],[1 0.5]);` | ok | ok | **PASS** | max_abs=1.554e-15 max_rel=2.242e-15 |
| `betaln-normal-3` | normal | `y=betaln([10 20],[20 10]);` | ok | ok | **PASS** | max_abs=2.132e-14 max_rel=1.115e-15 |
| `betaln-boundary-4` | boundary | `y=betaln([1e-300 1],[1 1]);` | ok | ok | **PASS** | max_abs=1.776e-15 max_rel=2.572e-18 |
| `betaln-boundary-5` | boundary | `y=betaln([1000 1],[1 1000]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `betaln-abnormal-6` | abnormal | `y=betaln({1},1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `betaln-abnormal-7` | abnormal | `y=betaln(1,2,3);` | error: semantic function betaln expected 2 inputs, got 3 | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function betaln expected 2 inputs, got 3 |

## `erfc`

> erfc(0)=1, erfc(-1)=1.5229; erfc(5)=1.54e-12 有限 (erfc(6)=0 不入用例避免比较口径歧义)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `erfc-normal-1` | normal | `y=erfc([0.5 1]);` | ok | ok | **PASS** | max_abs=2.776e-17 max_rel=5.788e-17 |
| `erfc-normal-2` | normal | `y=erfc([-1 0.25]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `erfc-normal-3` | normal | `y=erfc([2 -2]);` | ok | ok | **PASS** | max_abs=2.168e-17 max_rel=1.087e-17 |
| `erfc-boundary-4` | boundary | `y=erfc([0 1e-8]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `erfc-boundary-5` | boundary | `y=erfc([5 4]);` | ok | ok | **PASS** | max_abs=2.295e-17 max_rel=1.489e-9 |
| `erfc-abnormal-6` | abnormal | `y=erfc('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `erfc-abnormal-7` | abnormal | `y=erfc(1,2);` | error: semantic function erfc expected 1 inputs, got 2 | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function erfc expected 1 inputs, got 2 |

## `erfcx`

> erfcx(x)=exp(x^2)*erfc(x). x<3 uses the direct form; x>=3 uses the integral representation (2/sqrt(pi))*int_0^inf exp(-t^2-2xt)dt with Simpson quadrature, because 1-erf(x) cancellation at x=5 is amplified by exp(25) to ~1.7e-6 absolute. erfcx([4 5])=[0.137, 0.1107] measured; erfcx(-15)~1e98 finite.

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `erfcx-normal-1` | normal | `y=erfcx([0.5 1]);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.803e-16 |
| `erfcx-normal-2` | normal | `y=erfcx([-1 2]);` | ok | ok | **PASS** | max_abs=1.166e-15 max_rel=2.327e-16 |
| `erfcx-normal-3` | normal | `y=erfcx([3 3.5]);` | ok | ok | **PASS** | max_abs=1.248e-13 max_rel=6.973e-13 |
| `erfcx-boundary-4` | boundary | `y=erfcx([4 5]);` | ok | ok | **PASS** | max_abs=1.838e-13 max_rel=1.342e-12 |
| `erfcx-boundary-5` | boundary | `y=erfcx([-15 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `erfcx-abnormal-6` | abnormal | `y=erfcx(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `erfcx-abnormal-7` | abnormal | `y=erfcx(1,2);` | error: semantic function erfcx expected 1 inputs, got 2 | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function erfcx expected 1 inputs, got 2 |

## `erfinv`

> erfinv(0.9999)=±2.75106 实测; erfinv(0)=0。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `erfinv-normal-1` | normal | `y=erfinv([0.5 -0.5]);` | ok | ok | **PASS** | max_abs=1.554e-15 max_rel=3.259e-15 |
| `erfinv-normal-2` | normal | `y=erfinv([0.9 0.99]);` | ok | ok | **PASS** | max_abs=2.442e-15 max_rel=1.341e-15 |
| `erfinv-normal-3` | normal | `y=erfinv([0.25 0.75]);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.365e-16 |
| `erfinv-boundary-4` | boundary | `y=erfinv([0 1e-8]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `erfinv-boundary-5` | boundary | `y=erfinv([0.9999 -0.9999]);` | ok | ok | **PASS** | max_abs=4.752e-14 max_rel=1.727e-14 |
| `erfinv-abnormal-6` | abnormal | `y=erfinv('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `erfinv-abnormal-7` | abnormal | `y=erfinv(1,2);` | error: semantic function erfinv expected 1 inputs, got 2 | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function erfinv expected 1 inputs, got 2 |

## `betainc`

> 不完全贝塔比; betainc(x,1,1)=x; 负 b 触发 PositiveW (min(min(b)) 形式避开 K2)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `betainc-normal-1` | normal | `y=betainc([0.25 0.75],2,3);` | ok | ok | **PASS** | max_abs=6.661e-16 max_rel=7.018e-16 |
| `betainc-normal-2` | normal | `y=betainc([0.5 0.5],0.5,0.5);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=2.220e-16 |
| `betainc-normal-3` | normal | `y=betainc([0.1 0.9],1,1);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.467e-16 |
| `betainc-boundary-4` | boundary | `y=betainc([0 1],1,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `betainc-boundary-5` | boundary | `y=betainc([1e-8 1-1e-8],0.5,0.5);` | ok | ok | **PASS** | max_abs=1.220e-19 max_rel=1.220e-19 |
| `betainc-abnormal-6` | abnormal | `y=betainc('x',1,1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:betainc:inputType 输入必须为双精度或单精度的实数满矩阵。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `betainc-abnormal-7` | abnormal | `y=betainc(0.5,1,-1);` | error: A and B must be nonnegative. | error: MATLAB:betainc:PositiveW W 必须为非负实数。 | **PASS** | TensorLab 按预期报错：A and B must be nonnegative. |

## `betaincinv`

> betainc 反函数; betaincinv(0.25,0.5,0.5)=0.14645 实测; (x,1,1)=x 线性。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `betaincinv-normal-1` | normal | `y=betaincinv([0.25 0.75],2,3);` | ok | ok | **PASS** | max_abs=7.772e-16 max_rel=1.429e-15 |
| `betaincinv-normal-2` | normal | `y=betaincinv([0.5 0.5],1,1);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=1.776e-15 |
| `betaincinv-normal-3` | normal | `y=betaincinv([0.1 0.9],0.5,0.5);` | ok | ok | **PASS** | max_abs=3.123e-17 max_rel=3.201e-17 |
| `betaincinv-boundary-4` | boundary | `y=betaincinv([0 1],1,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `betaincinv-boundary-5` | boundary | `y=betaincinv([0.25 0.25],0.5,0.5);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.516e-15 |
| `betaincinv-abnormal-6` | abnormal | `y=betaincinv({1},1,1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:betaincinv:inputType 输入必须为双精度或单精度的实数满矩阵。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `betaincinv-abnormal-7` | abnormal | `y=betaincinv(0.5,-1,1);` | error: A and B must be nonnegative. | error: MATLAB:betaincinv:PositiveZ Z 必须为非负实数。 | **PASS** | TensorLab 按预期报错：A and B must be nonnegative. |

## `besselj`

> J0(0)=1, J1(0)=0; z<=10 避开高阶/大参数抵消区间。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `besselj-normal-1` | normal | `y=besselj(0,[1 2]);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.451e-16 |
| `besselj-normal-2` | normal | `y=besselj(1,[0.5 3]);` | ok | ok | **PASS** | max_abs=3.886e-16 max_rel=1.146e-15 |
| `besselj-normal-3` | normal | `y=besselj(2,[1 2]);` | ok | ok | **PASS** | max_abs=3.331e-16 max_rel=9.440e-16 |
| `besselj-boundary-4` | boundary | `y=besselj(0,[0 1e-8]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.220e-16 |
| `besselj-boundary-5` | boundary | `y=besselj(1,[1e-8 10]);` | ok | ok | **PASS** | max_abs=4.158e-14 max_rel=9.566e-13 |
| `besselj-abnormal-6` | abnormal | `y=besselj('x',1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `besselj-abnormal-7` | abnormal | `y=besselj(1,'x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `besseli`

> 级数支 \|z\|<30 内精确; I1(10)=2670.9883, I0(10)=2815.42 实测核验。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `besseli-normal-1` | normal | `y=besseli(0,[0.5 1]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.754e-16 |
| `besseli-normal-2` | normal | `y=besseli(1,[1 2]);` | ok | ok | **PASS** | max_abs=1.776e-15 max_rel=1.117e-15 |
| `besseli-normal-3` | normal | `y=besseli(0,[10 20]);` | ok | ok | **PASS** | max_abs=1.490e-8 max_rel=3.421e-16 |
| `besseli-boundary-4` | boundary | `y=besseli(1,[0 1e-8]);` | ok | ok | **PASS** | max_abs=5.790e-24 max_rel=1.158e-15 |
| `besseli-boundary-5` | boundary | `y=besseli(0,[1e-8 10]);` | ok | ok | **PASS** | max_abs=4.547e-13 max_rel=1.615e-16 |
| `besseli-abnormal-6` | abnormal | `y=besseli('x',1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `besseli-abnormal-7` | abnormal | `y=besseli(1,'x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `bessely`

> Y0(1e-8)=-11.8008 实测; Y0(1)=0.0883, Y1(10)=0.0557。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `bessely-normal-1` | normal | `y=bessely(0,[1 2]);` | ok | ok | **PASS** | max_abs=7.214e-12 max_rel=1.413e-11 |
| `bessely-normal-2` | normal | `y=bessely(1,[1 2]);` | ok | ok | **PASS** | max_abs=9.379e-12 max_rel=1.201e-11 |
| `bessely-normal-3` | normal | `y=bessely(0,[5 10]);` | ok | ok | **PASS** | max_abs=6.336e-11 max_rel=2.054e-10 |
| `bessely-boundary-4` | boundary | `y=bessely(0,[1e-8 1]);` | ok | ok | **PASS** | max_abs=2.858e-12 max_rel=2.422e-13 |
| `bessely-boundary-5` | boundary | `y=bessely(1,[0.1 10]);` | ok | ok | **PASS** | max_abs=1.888e-11 max_rel=2.923e-12 |
| `bessely-abnormal-6` | abnormal | `y=bessely('x',1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `bessely-abnormal-7` | abnormal | `y=bessely(1,'x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `besselk`

> 整数阶走 t-域 Simpson (K_n=int e^{-z cosh t} cosh(nt) dt); 小 z 极限修复后 K0(1e-6)=13.931442073626418, K1(1e-6)=999999.999992784 与 R2026a 一致。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `besselk-normal-1` | normal | `y=besselk(0,[0.5 1]);` | ok | ok | **PASS** | max_abs=3.497e-15 max_rel=3.783e-15 |
| `besselk-normal-2` | normal | `y=besselk(1,[1 2]);` | ok | ok | **PASS** | max_abs=7.105e-15 max_rel=1.180e-14 |
| `besselk-normal-3` | normal | `y=besselk(0,[3 10]);` | ok | ok | **PASS** | max_abs=1.249e-16 max_rel=3.595e-15 |
| `besselk-boundary-4` | boundary | `y=besselk(0,[1e-6 0.1]);` | ok | ok | **PASS** | max_abs=8.349e-14 max_rel=5.993e-15 |
| `besselk-boundary-5` | boundary | `y=besselk(1,[1e-6 1]);` | ok | ok | **PASS** | max_abs=1.281e-9 max_rel=1.281e-15 |
| `besselk-abnormal-6` | abnormal | `y=besselk('x',1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `besselk-abnormal-7` | abnormal | `y=besselk(1,'x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `besselh`

> H^(1)=J+iY, H^(2)=J-iY; 三参形式 (缺 MATLAB 的两参默认 k=1 形式, 记 RUN_REPORT gap)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `besselh-normal-1` | normal | `y=besselh(0,1,[1 2]);` | ok | ok | **PASS** | max_abs=7.214e-12 max_rel=9.365e-12 |
| `besselh-normal-2` | normal | `y=besselh(1,1,[0.5 1]);` | ok | ok | **PASS** | max_abs=5.714e-12 max_rel=3.832e-12 |
| `besselh-normal-3` | normal | `y=besselh(1,2,[1 3]);` | ok | ok | **PASS** | max_abs=1.267e-11 max_rel=1.413e-11 |
| `besselh-boundary-4` | boundary | `y=besselh(0,1,[1e-8 0.5]);` | ok | ok | **PASS** | max_abs=1.592e-12 max_rel=1.344e-13 |
| `besselh-boundary-5` | boundary | `y=besselh(1,1,[0.1 10]);` | ok | ok | **PASS** | max_abs=1.888e-11 max_rel=2.923e-12 |
| `besselh-abnormal-6` | abnormal | `y=besselh('x',1,1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `besselh-abnormal-7` | abnormal | `y=besselh(1,1,'x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `airy`

> R2026a 探针 (target/airy_probe.m): k=0/1 Ai/Ai', k=2/3 Bi/Bi' (0.104/0.854/3.298 与我方逐位一致); MATLAB k 须标量 (airy(0:3,x) 亦报错)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `airy-normal-1` | normal | `y=airy(0,[-1 0.5 2]);` | ok | ok | **PASS** | max_abs=5.343e-16 max_rel=9.976e-16 |
| `airy-normal-2` | normal | `y=airy(1,[-1 0.5 2]);` | ok | ok | **PASS** | max_abs=2.970e-15 max_rel=1.320e-14 |
| `airy-normal-3` | normal | `y=airy(2,[0.5 2]);` | ok | ok | **PASS** | max_abs=1.332e-15 max_rel=4.040e-16 |
| `airy-boundary-4` | boundary | `y=airy(0,[0 1e-8]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=6.254e-16 |
| `airy-boundary-5` | boundary | `y=airy(3,[-1 2]);` | ok | ok | **PASS** | max_abs=2.665e-15 max_rel=6.498e-16 |
| `airy-abnormal-6` | abnormal | `y=airy(4,1);` | error: K must be an integer from 0 through 3. | error: MATLAB:airy:InvalidOrder K 必须为 0、1、2 或 3。 | **PASS** | TensorLab 按预期报错：K must be an integer from 0 through 3. |
| `airy-abnormal-7` | abnormal | `y=airy(-1,1);` | error: K must be an integer from 0 through 3. | error: MATLAB:airy:InvalidOrder K 必须为 0、1、2 或 3。 | **PASS** | TensorLab 按预期报错：K must be an integer from 0 through 3. |

## `psi`

> psi(1)=-0.5772156649015329, psi(2)=0.4227843350984671; 递推到 z>=16 后 A&S 6.3.18 渐近级数, 负非整数走反射 psi(x)=psi(1-x)-pi/tan(pi*x)。复数输入不支持(记 RUN_REPORT gap)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `psi-normal-1` | normal | `y=psi([1 2]);` | ok | ok | **PASS** | max_abs=1.388e-15 max_rel=2.404e-15 |
| `psi-normal-2` | normal | `y=psi([0.5 3.5]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.131e-16 |
| `psi-normal-3` | normal | `y=psi([10 100]);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=9.654e-17 |
| `psi-boundary-4` | boundary | `y=psi([1e-8 0.25]);` | ok | ok | **PASS** | max_abs=2.980e-8 max_rel=2.980e-16 |
| `psi-boundary-5` | boundary | `y=psi([0.5 1.5]);` | ok | ok | **PASS** | max_abs=8.465e-16 max_rel=4.311e-16 |
| `psi-abnormal-6` | abnormal | `y=psi('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `psi-abnormal-7` | abnormal | `y=psi();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `gammainc`

> gammainc(X,A)=P(A,X) 正则化下不完全 gamma; X<A+1 用幂级数, 否则用 Lentz 连分式算 Q=1-P。仅 default 'lower' 形式(缺 upper/scaled flag, 记 RUN_REPORT gap)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `gammainc-normal-1` | normal | `y=gammainc([0.5 1],[2 3]);` | ok | ok | **PASS** | max_abs=6.939e-17 max_rel=7.692e-16 |
| `gammainc-normal-2` | normal | `y=gammainc([2 5],[1.5 4]);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.503e-16 |
| `gammainc-normal-3` | normal | `y=gammainc([0.1 0.9],[0.5 1]);` | ok | ok | **PASS** | max_abs=5.551e-16 max_rel=9.354e-16 |
| `gammainc-boundary-4` | boundary | `y=gammainc([0 1e-12],[2 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `gammainc-boundary-5` | boundary | `y=gammainc([50 100],[2 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `gammainc-abnormal-6` | abnormal | `y=gammainc('x',1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:gammainc:inputType 输入必须为双精度或单精度的实数满矩阵。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `gammainc-abnormal-7` | abnormal | `y=gammainc(1,0.5,2);` | error: semantic function gammainc expected 2 inputs, got 3 | error: MATLAB:gammainc:InvalidTailArg TAIL 必须为 'lower'、'upper'、'scaledlower' 或 'scaledupper'。 | **PASS** | TensorLab 按预期报错：semantic function gammainc expected 2 inputs, got 3 |

## `gammaincinv`

> 单调映射 P(A,X) 上的有界二分 (120 次), y<=0 返回 0, y>=1 返回 Inf。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `gammaincinv-normal-1` | normal | `y=gammaincinv([0.1 0.5],[2 3]);` | ok | ok | **PASS** | max_abs=2.220e-15 max_rel=8.304e-16 |
| `gammaincinv-normal-2` | normal | `y=gammaincinv([0.9 0.99],[1 5]);` | ok | ok | **PASS** | max_abs=1.776e-15 max_rel=1.531e-16 |
| `gammaincinv-normal-3` | normal | `y=gammaincinv([0.25 0.75],[0.5 4]);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=1.738e-16 |
| `gammaincinv-boundary-4` | boundary | `y=gammaincinv([1e-10 1-1e-10],[2 2]);` | ok | ok | **PASS** | max_abs=6.776e-21 max_rel=2.573e-22 |
| `gammaincinv-boundary-5` | boundary | `y=gammaincinv([0.5 0.5],[0.1 100]);` | ok | ok | **PASS** | max_abs=9.805e-13 max_rel=9.838e-15 |
| `gammaincinv-abnormal-6` | abnormal | `y=gammaincinv('x',1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:gammaincinv:inputType 输入必须为双精度或单精度的实数满矩阵。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `gammaincinv-abnormal-7` | abnormal | `y=gammaincinv(1,0.5,2);` | error: semantic function gammaincinv expected 2 inputs, got 3 | error: MATLAB:gammaincinv:InvalidTailArg TAIL 必须为 'lower' 或 'upper'。 | **PASS** | TensorLab 按预期报错：semantic function gammaincinv expected 2 inputs, got 3 |

## `legendre`

> 返回 (N+1) x NUMEL(X) 矩阵, 行 M+1 = P_N^M (含 Condon-Shortley 相位); A&S 8.5.1-8.5.3 三项递推。仅 default 归一化(缺 'norm'/'sch', 记 RUN_REPORT gap)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `legendre-normal-1` | normal | `y=legendre(2,[0.5 -0.5]);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.974e-16 |
| `legendre-normal-2` | normal | `y=legendre(3,[0 0.25]);` | ok | ok | **PASS** | max_abs=3.553e-15 max_rel=2.368e-16 |
| `legendre-normal-3` | normal | `y=legendre(1,[1 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `legendre-boundary-4` | boundary | `y=legendre(0,[0.5 0.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `legendre-boundary-5` | boundary | `y=legendre(5,[0.9 -0.9]);` | ok | ok | **PASS** | max_abs=7.105e-15 max_rel=2.314e-16 |
| `legendre-abnormal-6` | abnormal | `y=legendre([1 2],0.5);` | error: N must be a nonnegative integer scalar. | error: MATLAB:legendre:InvalidN N 必须为正标量整数。 | **PASS** | TensorLab 按预期报错：N must be a nonnegative integer scalar. |
| `legendre-abnormal-7` | abnormal | `y=legendre(-1,0.5);` | error: N must be a nonnegative integer scalar. | error: MATLAB:legendre:InvalidN N 必须为正标量整数。 | **PASS** | TensorLab 按预期报错：N must be a nonnegative integer scalar. |

## `ellipke`

> AGM (A&S 17.6): K=pi/(2a_inf), E=K(1-sum 2^(n-1) c_n^2); K(0.5)=1.8540746773013719, E(0.5)=1.3506438810476755 与 R2026a 一致。m=1 返回 K=Inf/E=1; m>1 (MATLAB 给复数) 不支持, 记 RUN_REPORT gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ellipke-normal-1` | normal | `[K,E]=ellipke([0 0.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ellipke-normal-2` | normal | `[K,E]=ellipke([0.25 0.75]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ellipke-normal-3` | normal | `[K,E]=ellipke([0.1 0.9]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ellipke-boundary-4` | boundary | `[K,E]=ellipke([1e-12 1-1e-6]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ellipke-boundary-5` | boundary | `[K,E]=ellipke([0.999 0.9999]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ellipke-abnormal-6` | abnormal | `y=ellipke('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:ellipke:MOutOfRange M 必须处于范围 0 <= M <= 1 内。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `ellipke-abnormal-7` | abnormal | `y=ellipke(-0.5);` | error: M must be nonnegative. | error: MATLAB:ellipke:MOutOfRange M 必须处于范围 0 <= M <= 1 内。 | **PASS** | TensorLab 按预期报错：M must be nonnegative. |

## `ellipj`

> 下降 Landen (A&S 16.4/17.6), 前向归约参数 + 后向递推恢复; m=0 退化为 sin/cos/1, m=1 为 tanh/sech/sech。m>1 (复数) 不支持, 记 RUN_REPORT gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ellipj-normal-1` | normal | `[sn,cn,dn]=ellipj([0.5 1],[0.5 0.5]);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.383e-16 |
| `ellipj-normal-2` | normal | `[sn,cn,dn]=ellipj([2 4],[0.9 0.9]);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=7.976e-16 |
| `ellipj-normal-3` | normal | `[sn,cn,dn]=ellipj([-1 0.25],[0.25 0.75]);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.145e-16 |
| `ellipj-boundary-4` | boundary | `[sn,cn,dn]=ellipj([1e-8 1e-4],[0.999 0.999]);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=4.066e-16 |
| `ellipj-boundary-5` | boundary | `[sn,cn,dn]=ellipj([10 100],[1e-8 1e-8]);` | ok | ok | **PASS** | max_abs=3.886e-15 max_rel=7.143e-15 |
| `ellipj-abnormal-6` | abnormal | `y=ellipj('x',0.5);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `ellipj-abnormal-7` | abnormal | `y=ellipj(1,[0.5],0.1);` | error: semantic function ellipj expected 2 inputs, got 3 | error: MATLAB:UndefinedFunction 函数或变量 'sn' 无法识别。 | **PASS** | TensorLab 按预期报错：semantic function ellipj expected 2 inputs, got 3 |

## `expint`

> E1(X): X<=1 用 A&S 5.1.11 级数, X>1 用 Legendre 连分式*exp(-X) (A&S 5.1.22); E1(0.5)=0.5597735947761608, E1(1)=0.2193839343955203 与 R2026a 一致; expint(0)=Inf。负输入(复数 E1)不支持, 记 RUN_REPORT gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `expint-normal-1` | normal | `y=expint([0.5 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `expint-normal-2` | normal | `y=expint([2 10]);` | ok | ok | **PASS** | max_abs=6.939e-17 max_rel=1.419e-15 |
| `expint-normal-3` | normal | `y=expint([0.1 3.5]);` | ok | ok | **PASS** | max_abs=3.469e-18 max_rel=1.903e-18 |
| `expint-boundary-4` | boundary | `y=expint([1e-8 1e-3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `expint-boundary-5` | boundary | `y=expint([20 50]);` | ok | ok | **PASS** | max_abs=3.102e-25 max_rel=3.154e-15 |
| `expint-abnormal-6` | abnormal | `y=expint();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `expint-abnormal-7` | abnormal | `y=expint(1,2);` | error: semantic function expint expected 1 inputs, got 2 | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function expint expected 1 inputs, got 2 |

## `rat`

> 连分式收敛子 H_k/K_k 三项递推, 默认容差 1e-6*sum(\|x\|) (MATLAB 为 1e-6*norm(X(:),1)); 仅单参形式(自定义 tol 不支持, 记 RUN_REPORT gap)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `rat-normal-1` | normal | `[N,D]=rat([0.5 0.25]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rat-normal-2` | normal | `[N,D]=rat([1/3 2/7]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rat-normal-3` | normal | `[N,D]=rat([-0.75 4]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rat-boundary-4` | boundary | `[N,D]=rat([0 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rat-boundary-5` | boundary | `[N,D]=rat([0.1 0.2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rat-abnormal-6` | abnormal | `y=rat('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:norm:inputType 第一个参数必须为单精度值或双精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `rat-abnormal-7` | abnormal | `y=rat(1,2);` | error: semantic function rat expected 1 inputs, got 2 | error: MATLAB:UndefinedFunction 函数或变量 'N' 无法识别。 | **PASS** | TensorLab 按预期报错：semantic function rat expected 1 inputs, got 2 |

## `matchpairs`

> 目标 = 匹配代价和 + costUnmatched*(未匹配行数+未匹配列数); 补 n+m 阶方阵后用 Hungarian/Kuhn-Munkres O(N^3) 求最小指派, 输出按行号升序。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `matchpairs-normal-1` | normal | `y=matchpairs([1 5; 4 2],4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `matchpairs-normal-2` | normal | `y=matchpairs([2 9 4; 7 5 3; 6 1 8],10);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `matchpairs-normal-3` | normal | `y=matchpairs([1 2 3; 10 5 6],10);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `matchpairs-boundary-4` | boundary | `y=matchpairs(5,10);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `matchpairs-boundary-5` | boundary | `y=matchpairs([5 6; 7 9],100);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `matchpairs-abnormal-6` | abnormal | `y=matchpairs('x',1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:matchpairs:InvalidCost Cost 必须为双精度或单精度数据类型的实矩阵。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `matchpairs-abnormal-7` | abnormal | `y=matchpairs(1,1,2);` | error: semantic function matchpairs expected 2 inputs, got 3 | error: MATLAB:matchpairs:InvalidOption 选项必须为 'min' 或 'max'。 | **PASS** | TensorLab 按预期报错：semantic function matchpairs expected 2 inputs, got 3 |

## `rats`

> 用 double(s) 转 ASCII 码逐位比较格式; R2026a 实测布局: 14 字符字段, 分子右对齐到第 7 列, 第 8 列为 '/', 分母从第 9 列起; 整数无斜杠、右对齐到第 8 列(超过 4 字符按溢出右移)。仅单参形式(自定义 len 不支持, 记 RUN_REPORT gap)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `rats-normal-1` | normal | `s=rats(0.5); y=double(s);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rats-normal-2` | normal | `s=rats([0.5 1/3]); y=double(s);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rats-normal-3` | normal | `s=rats([-0.75 2.5]); y=double(s);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rats-boundary-4` | boundary | `s=rats([1/128 22/7]); y=double(s);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rats-boundary-5` | boundary | `s=rats([5 0]); y=double(s);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rats-abnormal-6` | abnormal | `y=rats();` | error: Not enough input arguments. | error: MATLAB:minrhs 参数列表无效。 函数需要另外 1 个输入。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `rats-abnormal-7` | abnormal | `y=rats(1,2,3);` | error: semantic function rats expected 1 inputs, got 3 | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function rats expected 1 inputs, got 3 |

## `sph2cart`

> x=r*cos(el)*cos(az), y=r*cos(el)*sin(az), z=r*sin(el), 逐元素+隐式标量扩展。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `sph2cart-normal-1` | normal | `[x,y,z]=sph2cart([0 pi/2],[0 0],[1 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sph2cart-normal-2` | normal | `[x,y,z]=sph2cart([pi/4 -pi/2],[pi/6 pi/3],[2 3]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.480e-16 |
| `sph2cart-normal-3` | normal | `[x,y,z]=sph2cart([1 2],[0.5 -0.5],[1 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sph2cart-boundary-4` | boundary | `[x,y,z]=sph2cart([0 pi],[pi/2 -pi/2],[1 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sph2cart-boundary-5` | boundary | `[x,y,z]=sph2cart([1e-8 1e8],[0 0],[1e-8 1e8]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sph2cart-abnormal-6` | abnormal | `[x,y,z]=sph2cart('x',1,1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 数据类型无效。参量必须为双精度值或单精度值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `sph2cart-abnormal-7` | abnormal | `[x,y,z]=sph2cart(1,2);` | error: Not enough input arguments. | error: MATLAB:minrhs 参数列表无效。 函数需要另外 1 个输入。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |


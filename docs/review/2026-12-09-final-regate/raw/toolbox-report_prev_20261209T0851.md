# TensorLab 自写 m 函数测试报告

- 日期：2026-12-08
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`target/artifacts/tensorlab-v2final-C6BAF980-20261208-220605.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261209-041838/`；日志 `target/toolbox-tests/last-run-20261209-041838.log`；逐函数 exit/elapsed `run-trace-functions-20261209-041838.json`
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

> **本报告是子集运行**：`--only-fn` 限定了 6 个函数，不代表全量结果。

## 汇总

| 指标 | 数量 |
|---|---:|
| 函数 | 6 |
| 用例 | 42 |
| PASS | 42 |
| FAIL | 0 |
| WARN | 0 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 0 |
| SKIP | 0 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 42 + FAIL 0 + WARN 0 + KNOWN 0 + KNOWN-CASE 0 + SKIP 0 + TIMEOUT 0 + CRASH 0 = **42**；分母（本轮用例数）= **42** ⇒ 相等 ✅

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
| elfun | 6 | 42 | 42 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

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


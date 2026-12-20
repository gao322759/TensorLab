# TensorLab 自写 m 函数测试报告

- 日期：2026-12-09
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261209-204845/`；日志 `target/toolbox-tests/last-run-20261209-204845.log`；逐函数 exit/elapsed `run-trace-functions-20261209-204845.json`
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
| 函数 | 4 |
| 用例 | 28 |
| PASS | 28 |
| FAIL | 0 |
| WARN | 0 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 0 |
| SKIP | 0 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 28 + FAIL 0 + WARN 0 + KNOWN 0 + KNOWN-CASE 0 + SKIP 0 + TIMEOUT 0 + CRASH 0 = **28**；分母（本轮用例数）= **28** ⇒ 相等 ✅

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
| mathvalidator | 4 | 28 | 28 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

## `mustBeBetween`

> 成功后无返回（用例置哑元 y）；越界报错；边界含端点。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `mustBeBetween-normal-1` | normal | `mustBeBetween(5,0,10); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeBetween-normal-2` | normal | `mustBeBetween(2.5,0,5); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeBetween-normal-3` | normal | `mustBeBetween([1 5 9],0,10); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeBetween-boundary-4` | boundary | `mustBeBetween(0,0,10); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeBetween-boundary-5` | boundary | `mustBeBetween(10,0,10); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeBetween-abnormal-6` | abnormal | `mustBeBetween(-1,0,10); y=[1 1];` | error: Value must be between the specified bounds. | error: MATLAB:validators:mustBeBetweenScalarBounds 值必须在 0 和 10 指定的范围内。 | **PASS** | TensorLab 按预期报错：Value must be between the specified bounds. |
| `mustBeBetween-abnormal-7` | abnormal | `mustBeBetween(11,0,10); y=[1 1];` | error: Value must be between the specified bounds. | error: MATLAB:validators:mustBeBetweenScalarBounds 值必须在 0 和 10 指定的范围内。 | **PASS** | TensorLab 按预期报错：Value must be between the specified bounds. |

## `mustBeMatrix`

> 2-D 数组（含标量）通过；3-D 报错。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `mustBeMatrix-normal-1` | normal | `mustBeMatrix([1 2;3 4]); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeMatrix-normal-2` | normal | `mustBeMatrix(5); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeMatrix-normal-3` | normal | `mustBeMatrix([1 2 3]); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeMatrix-boundary-4` | boundary | `mustBeMatrix(zeros(2,2)); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeMatrix-boundary-5` | boundary | `mustBeMatrix(eye(3)); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeMatrix-abnormal-6` | abnormal | `mustBeMatrix(ones(2,2,2)); y=[1 1];` | error: Value must be a matrix. | error: MATLAB:validators:mustBeMatrix 值必须为矩阵。 | **PASS** | TensorLab 按预期报错：Value must be a matrix. |
| `mustBeMatrix-abnormal-7` | abnormal | `mustBeMatrix(); y=[1 1];` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `mustBeRow`

> 行向量/标量通过；列向量报错。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `mustBeRow-normal-1` | normal | `mustBeRow([1 2 3]); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeRow-normal-2` | normal | `mustBeRow(5); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeRow-normal-3` | normal | `mustBeRow([1 2]); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeRow-boundary-4` | boundary | `mustBeRow(7); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeRow-boundary-5` | boundary | `mustBeRow([1.5 2.5]); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeRow-abnormal-6` | abnormal | `mustBeRow([1;2;3]); y=[1 1];` | error: Value must be a row vector. | error: MATLAB:validators:mustBeRow 值必须为行向量。 | **PASS** | TensorLab 按预期报错：Value must be a row vector. |
| `mustBeRow-abnormal-7` | abnormal | `mustBeRow(); y=[1 1];` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `mustBeSorted`

> 非降序通过（相等允许）；乱序报错。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `mustBeSorted-normal-1` | normal | `mustBeSorted([1 2 3]); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeSorted-normal-2` | normal | `mustBeSorted([-5 0 5]); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeSorted-normal-3` | normal | `mustBeSorted([1 1 1]); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeSorted-boundary-4` | boundary | `mustBeSorted(5); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeSorted-boundary-5` | boundary | `mustBeSorted([2 2]); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeSorted-abnormal-6` | abnormal | `mustBeSorted([1 3 2]); y=[1 1];` | error: Value must be sorted. | error: MATLAB:validators:mustBeSorted 值必须已排序。 | **PASS** | TensorLab 按预期报错：Value must be sorted. |
| `mustBeSorted-abnormal-7` | abnormal | `mustBeSorted([3 2 1]); y=[1 1];` | error: Value must be sorted. | error: MATLAB:validators:mustBeSorted 值必须已排序。 | **PASS** | TensorLab 按预期报错：Value must be sorted. |


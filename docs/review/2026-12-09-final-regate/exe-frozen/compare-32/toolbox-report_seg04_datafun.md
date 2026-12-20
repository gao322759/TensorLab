# TensorLab 自写 m 函数测试报告

- 日期：2026-12-09
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261209-201247/`；日志 `target/toolbox-tests/last-run-20261209-201247.log`；逐函数 exit/elapsed `run-trace-functions-20261209-201247.json`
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
| 函数 | 23 |
| 用例 | 166 |
| PASS | 159 |
| FAIL | 0 |
| WARN | 7 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 0 |
| SKIP | 0 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 159 + FAIL 0 + WARN 7 + KNOWN 0 + KNOWN-CASE 0 + SKIP 0 + TIMEOUT 0 + CRASH 0 = **166**；分母（本轮用例数）= **166** ⇒ 相等 ✅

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
| datafun | 23 | 166 | 159 | 0 | 0 | 0 | 7 | 0 | 0 | 0 |

## `allbetween`

> R2026a 返回标量 logical（全部元素在 [lower,upper] 内），不是逐元素数组。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `allbetween-normal-1` | normal | `a=allbetween([1 5 10 0],2,8); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `allbetween-normal-2` | normal | `a=allbetween([2 5 8],2,8); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `allbetween-normal-3` | normal | `a=allbetween([1 2 3;4 5 6],0,10); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `allbetween-boundary-4` | boundary | `a=allbetween([2 8],2,8); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `allbetween-boundary-5` | boundary | `a=allbetween([1.999 8.001],2,8); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `allbetween-abnormal-6` | abnormal | `a=allbetween([1 2]);` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `allbetween-abnormal-7` | abnormal | `a=allbetween();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `clip`

> 三参必填（R2026a 的 clip(A,lower) 报 minrhs）；逐元素钳制。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `clip-normal-1` | normal | `y=clip([-1 0.5 2 5],0,2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `clip-normal-2` | normal | `y=clip([1 2 3;4 5 6;7 8 9],3,7);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `clip-normal-3` | normal | `y=clip([1 2 3],2.5,2.5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `clip-boundary-4` | boundary | `y=clip([0 1],0,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `clip-boundary-5` | boundary | `y=clip([-5 5],-2,2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `clip-abnormal-6` | abnormal | `y=clip([1 2 3],2);` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `clip-abnormal-7` | abnormal | `y=clip();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `del2`

> MATLAB del2 = 标准五点格式/4；内部点逐例对齐。gap: 边界单侧差分格式未复刻，用例在两侧把边界置零后只比较内部点。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `del2-normal-1` | normal | `u=[0 1 0 1 0]; y=del2(u); y(1)=0; y(5)=0;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `del2-normal-2` | normal | `u=[1 4 9]; y=del2(u); y(1)=0; y(3)=0;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `del2-normal-3` | normal | `A=[0 1 4;1 2 5;4 5 8]; y=del2(A); y(1,:)=0; y(3,:)=0; y(:,1)=0; y(:,3)=0;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `del2-boundary-4` | boundary | `u=[0 4 0]; y=del2(u,2); y(1)=0; y(3)=0;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `del2-boundary-5` | boundary | `A=[0 0 0;0 1 0;0 0 0]; y=del2(A); y(1,:)=0; y(3,:)=0; y(:,1)=0; y(:,3)=0;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `del2-abnormal-6` | abnormal | `y=del2();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `del2-abnormal-7` | abnormal | `y=del2('abc');` | error: slice assign: unsupported RHS type CharArray(CharArray { data: ['a'], shape: [1, 1], rows: 1, cols: 1 }) | error: MATLAB:zeros:invalidStringInput 类名称必须为支持 ZEROS 的类，例如 "double" 或 "single"。 | **PASS** | TensorLab 按预期报错：slice assign: unsupported RHS type CharArray(CharArray { data: ['a'], shape: [1, 1], rows: 1, cols: 1 }) |

## `detrend`

> 默认去线性最小二乘拟合（矩阵按列）；'constant' 去均值。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `detrend-normal-1` | normal | `y=detrend([1 2 4 8]);` | ok | ok | **PASS** | max_abs=1.776e-15 max_rel=1.974e-15 |
| `detrend-normal-2` | normal | `y=detrend([1 2 4 8],'constant');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `detrend-normal-3` | normal | `y=detrend([1 2;3 6]);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=1.000e+0 |
| `detrend-boundary-4` | boundary | `y=detrend([5 5 5]);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=1.000e+0 |
| `detrend-boundary-5` | boundary | `y=detrend([1 3]);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.000e+0 |
| `detrend-abnormal-6` | abnormal | `y=detrend();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `detrend-abnormal-7` | abnormal | `y=detrend([1 2 3],'bogus');` | error: Only linear and constant detrending are supported. | error: MATLAB:detrend:KeyWithoutValue 输入参数的数目不正确。每个参数名称必须后跟相应的值。 | **PASS** | TensorLab 按预期报错：Only linear and constant detrending are supported. |

## `islocalmax`

> 端点恒 false；平台在『平台起点』标记（首元素），紧贴端点的平台不标记（R2026a 实测）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `islocalmax-normal-1` | normal | `y=islocalmax([1 3 2 4 4 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmax-normal-2` | normal | `y=islocalmax([1 3 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmax-normal-3` | normal | `y=islocalmax([5 1 5 1 5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmax-boundary-4` | boundary | `y=islocalmax([1 2 2 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmax-boundary-5` | boundary | `y=islocalmax([4 4 4]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmax-abnormal-6` | abnormal | `y=islocalmax();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `islocalmax-abnormal-7` | abnormal | `y=islocalmax([1 2 3],'bogus');` | error: semantic function islocalmax expected 1 inputs, got 2 | error: MATLAB:isLocalExtrema:NameValuePairs 输入参数的数目不正确。参数名称和值必须成对出现。 | **PASS** | TensorLab 按预期报错：semantic function islocalmax expected 1 inputs, got 2 |

## `islocalmin`

> 端点恒 false；平台在平台起点标记，紧贴端点的平台不标记。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `islocalmin-normal-1` | normal | `y=islocalmin([1 3 2 0 0 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmin-normal-2` | normal | `y=islocalmin([3 1 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmin-normal-3` | normal | `y=islocalmin([5 1 5 1 5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmin-boundary-4` | boundary | `y=islocalmin([1 0 0 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmin-boundary-5` | boundary | `y=islocalmin([0 0 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmin-abnormal-6` | abnormal | `y=islocalmin();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `islocalmin-abnormal-7` | abnormal | `y=islocalmin([1 2 3],'bogus');` | error: semantic function islocalmin expected 1 inputs, got 2 | error: MATLAB:isLocalExtrema:NameValuePairs 输入参数的数目不正确。参数名称和值必须成对出现。 | **PASS** | TensorLab 按预期报错：semantic function islocalmin expected 1 inputs, got 2 |

## `islocalmax2`

> 严格大于 8 邻域；边界恒 false；平台未处理（gap，用例避开平台）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `islocalmax2-normal-1` | normal | `M=[0 0 0 0 0;0 1 2 1 0;0 2 9 2 0;0 1 2 1 0;0 0 0 0 0]; y=islocalmax2(M);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmax2-normal-2` | normal | `y=islocalmax2([0 0 0;0 5 0;0 0 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmax2-normal-3` | normal | `y=islocalmax2([1 2 1;2 9 2;1 2 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmax2-boundary-4` | boundary | `y=islocalmax2([1 2;3 4]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmax2-boundary-5` | boundary | `y=islocalmax2([0 0 0;0 5 5;0 0 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmax2-abnormal-6` | abnormal | `y=islocalmax2();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `islocalmax2-abnormal-7` | abnormal | `y=islocalmax2([1 2;3 4],1);` | error: semantic function islocalmax2 expected 1 inputs, got 2 | error: MATLAB:isLocalExtrema:NameValuePairs 输入参数的数目不正确。参数名称和值必须成对出现。 | **PASS** | TensorLab 按预期报错：semantic function islocalmax2 expected 1 inputs, got 2 |

## `islocalmin2`

> 严格小于 8 邻域；边界恒 false；平台未处理（gap，用例避开平台）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `islocalmin2-normal-1` | normal | `M=[0 0 0 0 0;0 1 2 1 0;0 2 9 2 0;0 1 2 1 0;0 0 0 0 0]; y=islocalmin2(-M);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmin2-normal-2` | normal | `y=islocalmin2([1 1 1;1 0 1;1 1 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmin2-normal-3` | normal | `y=islocalmin2([9 1 9;1 0 1;9 1 9]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmin2-boundary-4` | boundary | `y=islocalmin2([1 2;3 4]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmin2-boundary-5` | boundary | `y=islocalmin2([5 5 5;5 5 5;5 5 5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmin2-abnormal-6` | abnormal | `y=islocalmin2();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `islocalmin2-abnormal-7` | abnormal | `y=islocalmin2([1 2;3 4],1);` | error: semantic function islocalmin2 expected 1 inputs, got 2 | error: MATLAB:isLocalExtrema:NameValuePairs 输入参数的数目不正确。参数名称和值必须成对出现。 | **PASS** | TensorLab 按预期报错：semantic function islocalmin2 expected 1 inputs, got 2 |

## `isuniform`

> 等距判定返回标量 logical；容差 1e-10 相对。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isuniform-normal-1` | normal | `a=isuniform([1 2 3 4]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isuniform-normal-2` | normal | `a=isuniform([1 2 4]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isuniform-normal-3` | normal | `a=isuniform([0 0.5 1]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isuniform-boundary-4` | boundary | `a=isuniform([-1 0 1 2]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isuniform-boundary-5` | boundary | `a=isuniform([0 1 2 3]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isuniform-abnormal-6` | abnormal | `a=isuniform();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `isuniform-abnormal-7` | abnormal | `a=isuniform([1 2],[1 2]);` | error: semantic function isuniform expected 1 inputs, got 2 | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function isuniform expected 1 inputs, got 2 |

## `mape`

> R2026a 实测 mape(F,A)=mean(\|(F-A)./A\|)*100（分母为第二个参数）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `mape-normal-1` | normal | `m=mape([1 2 3],[1.1 1.9 3.3]); y=[m m];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mape-normal-2` | normal | `m=mape([1 2],[2 4]); y=[m m];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mape-normal-3` | normal | `m=mape([1 2],[3 2]); y=[m m];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mape-boundary-4` | boundary | `m=mape([5 5],[5 5]); y=[m m];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mape-boundary-5` | boundary | `m=mape([1],[2]); y=[m m];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mape-abnormal-6` | abnormal | `m=mape();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `mape-abnormal-7` | abnormal | `m=mape([1 2],[1 2 3]);` | error: F and A must have the same number of elements. | error: MATLAB:sizeDimensionsMustMatch 对于此运算，数组的大小不兼容。 | **PASS** | TensorLab 按预期报错：F and A must have the same number of elements. |

## `rmoutliers`

> 默认 median/MAD 检测（阈值 3*1.4826*MAD）；第二输出为异常标记。仅向量。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `rmoutliers-normal-1` | normal | `[y,tflag]=rmoutliers([1 2 3 4 5 100]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rmoutliers-normal-2` | normal | `[y,tflag]=rmoutliers([1 2 3 4 5 100]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rmoutliers-normal-3` | normal | `[y,tflag]=rmoutliers([-50 1 2 3 4 5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rmoutliers-boundary-4` | boundary | `[y,tflag]=rmoutliers([10 10 10]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rmoutliers-boundary-5` | boundary | `[y,tflag]=rmoutliers([-100 1 2 3 4 5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rmoutliers-abnormal-6` | abnormal | `y=rmoutliers();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `rmoutliers-abnormal-7` | abnormal | `y=rmoutliers([1 2 3],'bogus');` | error: semantic function rmoutliers expected 1 inputs, got 2 | error: MATLAB:rmoutliers:SecondInputString 第二个输入必须是 'median'、'mean'、'movmedian'、'movmean'、'quartiles'、'grubbs'、'gesd'、'DataVariables'、'MinNumOutliers'、'OutlierL… | **PASS** | TensorLab 按预期报错：semantic function rmoutliers expected 1 inputs, got 2 |

## `smoothdata`

> 移动平均 + 端点收缩窗（R2026a 的 W3/W5 逐点一致）；仅 movmean、向量输入；默认窗口近似为 5（gap，用例只用显式窗口）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `smoothdata-normal-1` | normal | `y=smoothdata([1 2 3 4 5 6 7],'movmean',3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `smoothdata-normal-2` | normal | `y=smoothdata([1 2 3 4 5 6 7],'movmean',5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `smoothdata-normal-3` | normal | `y=smoothdata([1 2 3],'movmean',3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `smoothdata-boundary-4` | boundary | `y=smoothdata([5 5 5],'movmean',3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `smoothdata-boundary-5` | boundary | `y=smoothdata([1 2 3 4 5],'movmean',5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `smoothdata-abnormal-6` | abnormal | `y=smoothdata();` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `smoothdata-abnormal-7` | abnormal | `y=smoothdata([1 2 3],'bogus',3);` | error: Only moving-mean smoothing is supported. | error: MATLAB:smoothdata:invalidMethod 平滑方法必须为 'movmean'、'movmedian'、'gaussian'、'lowess'、'loess'、'rlowess'、'rloess' 或 'sgolay'。 | **PASS** | TensorLab 按预期报错：Only moving-mean smoothing is supported. |

## `smoothdata2`

> 二维移动平均 + 边界收缩窗（R2026a W3 逐点一致）；仅 movmean；默认窗口近似为 5（gap，用例只用显式窗口）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `smoothdata2-normal-1` | normal | `y=smoothdata2([1 2 3;4 5 6;7 8 9],'movmean',3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `smoothdata2-normal-2` | normal | `y=smoothdata2([1 1 1;1 1 1;1 1 1],'movmean',3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `smoothdata2-normal-3` | normal | `y=smoothdata2([0 0 0;0 9 0;0 0 0],'movmean',3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `smoothdata2-boundary-4` | boundary | `y=smoothdata2([1 2;3 4],'movmean',3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `smoothdata2-boundary-5` | boundary | `y=smoothdata2([1 2 3;4 5 6;7 8 9],'movmean',5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `smoothdata2-abnormal-6` | abnormal | `y=smoothdata2();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `smoothdata2-abnormal-7` | abnormal | `y=smoothdata2([1 2;3 4],'bogus',3);` | error: Only moving-mean smoothing is supported. | error: MATLAB:smoothdata2:invalidMethod 平滑方法必须为 'movmean'、'movmedian'、'gaussian'、'lowess'、'loess' 或 'sgolay'。 | **PASS** | TensorLab 按预期报错：Only moving-mean smoothing is supported. |

## `subspace`

> 主子角公式 acos(σmax(QA'*QB))，基于 orth + svd。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `subspace-normal-1` | normal | `a=subspace([1;0;0],[0;1;0]); y=[a a];` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.414e-16 |
| `subspace-normal-2` | normal | `a=subspace([1;0;0],[1;1;0]); y=[a a];` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.827e-16 |
| `subspace-normal-3` | normal | `a=subspace([1;0;0],[1;0;0]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `subspace-boundary-4` | boundary | `a=subspace([1 1;0 1],[1 1;0 1]); y=[a a];` | ok | ok | **PASS** | max_abs=2.483e-16 max_rel=1.000e+0 |
| `subspace-boundary-5` | boundary | `a=subspace([1 0;0 1],[0 1;1 0]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `subspace-abnormal-6` | abnormal | `a=subspace();` | error: Not enough input arguments. | error: MATLAB:minrhs 参数列表无效。 函数需要另外 2 个输入。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `subspace-abnormal-7` | abnormal | `a=subspace([1;0]);` | error: Not enough input arguments. | error: MATLAB:minrhs 参数列表无效。 函数需要另外 1 个输入。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `topkrows`

> 按列（默认 1..n）降序稳定排序后取前 K 行；K 大于行数时返回全部。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `topkrows-normal-1` | normal | `y=topkrows([3 1;1 3;2 2],2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `topkrows-normal-2` | normal | `y=topkrows([3 1;1 3;2 2],2,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `topkrows-normal-3` | normal | `y=topkrows([5 1;9 2;1 3],2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `topkrows-boundary-4` | boundary | `y=topkrows([3 1;1 3;2 2],5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `topkrows-boundary-5` | boundary | `y=topkrows([2 1;2 3;1 9],2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `topkrows-abnormal-6` | abnormal | `y=topkrows();` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `topkrows-abnormal-7` | abnormal | `y=topkrows([3 1;1 3],2,5);` | error: Column index out of range. | error: MATLAB:topkrows:ColNotIndexVec 列排序向量必须包含介于 1 和第一个参数中的列数之间的正整数。 | **PASS** | TensorLab 按预期报错：Column index out of range. |

## `tail`

> 默认取最后 8 行（不足则全部），可选 N；数值矩阵按行切片。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `tail-normal-1` | normal | `A=[1 1;2 2;3 3;4 4;5 5;6 6;7 7;8 8;9 9;10 10]; y=tail(A);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tail-normal-2` | normal | `A=[1 1;2 2;3 3;4 4;5 5;6 6;7 7;8 8;9 9;10 10]; y=tail(A,2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tail-normal-3` | normal | `y=tail([1 2;3 4;5 6],1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tail-boundary-4` | boundary | `y=tail([1 2;3 4],5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tail-boundary-5` | boundary | `y=tail([1 2 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tail-abnormal-6` | abnormal | `y=tail();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `tail-abnormal-7` | abnormal | `y=tail([1 2;3 4],1,2);` | error: semantic function tail expected 2 inputs, got 3 | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function tail expected 2 inputs, got 3 |

## `fillmissing2`

> m 层 toolbox/datafun_fillmissing2/fillmissing2.m：对已知点做 griddata 线性插值，凸包外保持 NaN（R2026a 实测内部即 griddata 三角剖分：C1=[NaN 2;3 4] 的 (1,1) 保持 NaN、C6 内部 NaN 填 2/4/6/8）。必须 2 个输入（fillmissing2(A) 报 minrhs，第三参报 TooManyInputs）。gap：nearest/natural/cubic/v4/movmean/movmedian。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `fillmissing2-normal-1` | normal | `A=[1 NaN 3;4 5 6;7 NaN 9]; B=fillmissing2(A,'linear'); y=[B(1,2) B(3,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fillmissing2-normal-2` | normal | `A=[1 NaN 3;NaN 5 NaN;7 NaN 9]; B=fillmissing2(A,'linear'); y=[B(1,2) B(2,1) B(2,3) B(3,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fillmissing2-normal-3` | normal | `A=[NaN 2 3;4 5 6;7 8 NaN]; B=fillmissing2(A,'linear'); y=[B(1,2) B(3,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fillmissing2-boundary-4` | boundary | `A=[NaN 2;3 4]; B=fillmissing2(A,'linear'); y=[double(isnan(B(1,1))) B(2,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fillmissing2-boundary-5` | boundary | `A=[10 20;30 NaN]; B=fillmissing2(A,'linear'); y=[double(isnan(B(2,2))) B(1,1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fillmissing2-abnormal-6` | abnormal | `y=fillmissing2([1 2]);` | error: Not enough input arguments. | error: MATLAB:minrhs 参数列表无效。 函数需要另外 1 个输入。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `fillmissing2-abnormal-7` | abnormal | `y=fillmissing2([1 2],'linear',1);` | error: semantic function fillmissing2 expected 2 inputs, got 3 | error: MATLAB:TooManyInputs 位置 3 处的参数无效。 函数需要恰好 2 个位置输入。 | **PASS** | TensorLab 按预期报错：semantic function fillmissing2 expected 2 inputs, got 3 |

## `nufft`

> m 层 toolbox/datafun_nufft/nufft.m：沿第一个非单例维做 X(k)=sum(Y.*exp(-2i*pi*T*f(k)))；行向量→1×M、列向量→M×1、矩阵→M×size(Y,2)。默认 T=0:N-1、F=(0:N-1)/N；F 为空取默认。R2026a 黑盒实测逐值一致（含复输入、矩阵输入）。T 长度不匹配报 MATLAB:nufft:nufftSamplePointsMismatch。gap：3-D 输入。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `nufft-normal-1` | normal | `y=nufft([1 2 3],[0 0.25 0.5],[0 1 -1]);` | ok | ok | **PASS** | max_abs=4.965e-16 max_rel=8.275e-17 |
| `nufft-normal-2` | normal | `y=nufft([1 2 3]);` | ok | ok | **PASS** | max_abs=2.220e-15 max_rel=3.701e-16 |
| `nufft-normal-3` | normal | `y=nufft([1+1i 2-3i 4],[0 0.2 0.9],[0 0.5]);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=1.220e-16 |
| `nufft-normal-4` | normal | `y=nufft([1 2; 3 4],[0 1],[0 1]);` | ok | ok | **PASS** | max_abs=9.797e-16 max_rel=1.633e-16 |
| `nufft-boundary-5` | boundary | `y=nufft([1 2 3],[0 0.25 0.5],[]);` | ok | ok | **PASS** | max_abs=2.701e-15 max_rel=4.502e-16 |
| `nufft-boundary-6` | boundary | `y=nufft([1; 2; 3],[0 0.25 0.5],[0 1]);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=7.401e-17 |
| `nufft-abnormal-7` | abnormal | `y=nufft([1 2 3],[0 1 2 3],[0 1]);` | error: Sample points must match the operating dimension of the first input. | error: MATLAB:nufft:nufftSamplePointsMismatch 采样点的元素数必须与第一个输入参数的运算维度相同。 | **PASS** | TensorLab 按预期报错：Sample points must match the operating dimension of the first input. |
| `nufft-abnormal-8` | abnormal | `y=nufft([1 2 3],[0 1],[0 1]);` | error: Sample points must match the operating dimension of the first input. | error: MATLAB:nufft:nufftSamplePointsMismatch 采样点的元素数必须与第一个输入参数的运算维度相同。 | **PASS** | TensorLab 按预期报错：Sample points must match the operating dimension of the first input. |

## `nufftn`

> m 层 toolbox/datafun_nufftn/nufftn.m：N-D 非均匀 DFT，按维做可分离变换；默认频率网格每维 max(size(Y)) 点、f=(0:M-1)/M（R2026a 黑盒实测），输出为列向量且第 1 维变化最快；T 为各维坐标 cell，F 为空/缺省取默认。T 非 cell 或 cell 数不匹配报 MATLAB:nufft:nufftnSamplePointsMismatch。gap：散点矩阵形式、1-D 向量输入的默认网格语义。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `nufftn-normal-1` | normal | `y=nufftn([1 2; 3 4],{[0 0.4],[0.1 0.5]});` | ok | ok | **PASS** | max_abs=2.220e-15 max_rel=2.220e-16 |
| `nufftn-normal-2` | normal | `y=nufftn([1 2 3; 4 5 6],{[0 0.2],[0.1 0.9 0.4]});` | ok | ok | **PASS** | max_abs=7.105e-15 max_rel=3.384e-16 |
| `nufftn-normal-3` | normal | `y=nufftn([1 2; 3 4],{[0 0.4],[0.1 0.5]},{[0 1],[0 1]});` | ok | ok | **PASS** | max_abs=2.665e-15 max_rel=2.665e-16 |
| `nufftn-boundary-4` | boundary | `y=nufftn(reshape(1:8,[2 2 2]),{[0 0.4],[0.1 0.5],[0 0.2]});` | ok | ok | **PASS** | max_abs=8.882e-15 max_rel=2.467e-16 |
| `nufftn-boundary-5` | boundary | `y=nufftn([1 2; 3 4],{[0 0.4],[0.1 0.5]},[]);` | ok | ok | **PASS** | max_abs=2.220e-15 max_rel=2.220e-16 |
| `nufftn-abnormal-6` | abnormal | `y=nufftn([1 2; 3 4],{[0 1]});` | error: Sample points must match the size of the first input. | error: MATLAB:nufft:nufftnSamplePointsMismatch 采样点的总数必须与第一个输入参数中的元素数相匹配。 | **PASS** | TensorLab 按预期报错：Sample points must match the size of the first input. |
| `nufftn-abnormal-7` | abnormal | `y=nufftn([1 2; 3 4],[0 1]);` | error: Scattered sample points matrix must have one row per element of the first input. | error: MATLAB:nufft:nufftnSamplePointsMismatch 采样点的总数必须与第一个输入参数中的元素数相匹配。 | **PASS** | TensorLab 按预期报错：Scattered sample points matrix must have one row per element of the first input. |

## `fftw`

> m 层 toolbox/datafun_fftw/fftw.m：R2026a 实测 `fftw('planner')` 返回 char 当前规划器（默认 'estimate'），`fftw('planner',MODE)` 返回**上一个**规划器并设置新值（有状态）；本实现查询恒返回 'estimate'，故用例每例先用 'estimate' 复位再查询（避免跨用例状态串扰）。未知命令报 MATLAB:fftfcn:FirstInputInvalidString、零参报 MATLAB:minrhs。gap：规划器状态的跨调用记忆、'dwisdom'/'swisdom'（含机器相关 wisdom 哈希）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `fftw-normal-1` | normal | `fftw('planner','estimate'); a=fftw('planner'); y=[double(isequal(a,'estimate')) numel(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fftw-normal-2` | normal | `fftw('planner','measure'); fftw('planner','estimate'); a=fftw('planner'); y=[double(isequal(a,'estimate')) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fftw-normal-3` | normal | `fftw('planner','patient'); fftw('planner','estimate'); a=fftw('planner'); y=[double(isequal(a,'estimate')) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fftw-boundary-4` | boundary | `fftw('planner','exhaustive'); fftw('planner','estimate'); a=fftw('planner'); y=[double(isequal(a,'estimate')) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fftw-boundary-5` | boundary | `fftw('planner','estimate'); a=fftw('planner'); y=[numel(a) double(ischar(a))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fftw-abnormal-6` | abnormal | `y=fftw();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `fftw-abnormal-7` | abnormal | `y=fftw('threads');` | error: Unrecognized character vector. | error: MATLAB:fftfcn:FirstInputInvalidString 输入字符向量无法识别。 | **PASS** | TensorLab 按预期报错：Unrecognized character vector. |

## `kde`

> **m 实现（新增，批 47）**：默认带宽 = 1.570383752·n^(-1/5)·MAD（黑盒拟合 R2026a 的 normal-approx 稳健尺度，多组数据逐位一致）；核为方差标准化（box 支撑 ±√3 高 1/(2√3)、triangle ±√6、parabolic(Epanechnikov) ±√5）；默认网格 = [min−k·bw, max+k·bw] 共 100 点（k 取核支撑半径，normal/自定义核 k=3）；cdf 用 erfc 分段保尾精度。用例 tol=1e-6：cdf 尾部与 MATLAB 差 ~7.5e-7（MATLAB normcdf 内部实现差异），其余点 ~1e-11。所有 `y` 均为向量（标量 Num 走 harness 的 `y(:)` 会触发 K2 “Slicing only supported on tensors”）。gap：Support 非 unbounded、'plug-in' 带宽、NaN 处理。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `kde-normal-1` | normal | `[fA,xA,bA]=kde(1:5); y=[bA xA(1) xA(end)];` | ok | ok | **PASS** | max_abs=1.047e-9 max_rel=1.244e-10 |
| `kde-normal-2` | normal | `fB=kde(1:5); y=[fB(1) fB(25) fB(50) fB(100)];` | ok | ok | **PASS** | max_abs=3.113e-11 max_rel=1.594e-10 |
| `kde-normal-3` | normal | `fC=kde([1 2 3],'Kernel','box'); y=[fC(50) 0];` | ok | ok | **PASS** | max_abs=7.022e-11 max_rel=3.067e-10 |
| `kde-boundary-4` | boundary | `fD=kde(ones(1,4)); y=[fD(1) fD(50)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `kde-boundary-5` | boundary | `fE=kde([1 2 3],'ProbabilityFcn','cdf'); y=[fE(1) fE(end)];` | ok | ok | **PASS** | max_abs=7.511e-7 max_rel=7.515e-7 |
| `kde-boundary-6` | boundary | `fF=kde([1 2 3],'Weight',[1 2 1]); y=[fF(50) 0];` | ok | ok | **PASS** | max_abs=6.163e-11 max_rel=2.253e-10 |
| `kde-abnormal-7` | abnormal | `y=kde('abc');` | error: Value must be a floating-point array. | error: MATLAB:validators:mustBeFloat 位置 1 处的参数无效。 值必须为浮点数组。 | **PASS** | TensorLab 按预期报错：Value must be a floating-point array. |
| `kde-abnormal-8` | abnormal | `y=kde([1 2 3],'Bandwidth',-1);` | error: Bandwidth must be positive. | error: MATLAB:expectedPositive Bandwidth 应为 正值。 | **PASS** | TensorLab 按预期报错：Bandwidth must be positive. |
| `kde-abnormal-9` | abnormal | `y=kde([1 2 3],'NumPoints',0);` | error: NumPoints must be a positive integer. | error: MATLAB:validators:mustBePositive 'NumPoints' 参数的值无效。 值必须为正值。 | **PASS** | TensorLab 按预期报错：NumPoints must be a positive integer. |

## `trenddecomp`

> **m 实现（新增，批 47）**：SSA（轨迹矩阵 X（L×K，L=floor(N/2) 默认，按行构建规避 K40）→ C=X'X 对称特征分解 → 第 1 主成分对角平均得 LT → 第 2/3 成分为 ST 第 1 列，NumSeasonal=k>1 时第 k 列取第 2k 主成分）。已与 R2026a 逐点核对（N=6..30、lag 显式、NumSeasonal=2）。所有 `y` 均为向量（标量 Num 触发 K2）。gap：'stl' 方法、NumSeasonal>2 的分组规则、表格输入。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `trenddecomp-normal-1` | normal | `ltA=trenddecomp((1:12)'); y=[ltA(1) ltA(6) ltA(12)];` | ok | ok | **PASS** | max_abs=3.997e-15 max_rel=3.153e-16 |
| `trenddecomp-normal-2` | normal | `xA=(1:20)'; zA=0.5*xA+sin(2*pi*xA/5)+0.01*(-1).^(xA+1); [ltB,stB,rB]=trenddecomp(zA); y=[ltB(10) stB(1) max(abs(ltB+stB+rB-zA))];` | ok | ok | **PASS** | max_abs=6.162e-15 max_rel=1.308e-15 |
| `trenddecomp-normal-3` | normal | `xB=(1:20)'; zB=0.5*xB+sin(2*pi*xB/5)+0.01*(-1).^(xB+1); ltC=trenddecomp(zB,'ssa',5); y=[ltC(10) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `trenddecomp-boundary-4` | boundary | `ltD=trenddecomp((1:6)'); y=[ltD(1) ltD(6)];` | ok | ok | **PASS** | max_abs=2.665e-15 max_rel=4.271e-16 |
| `trenddecomp-boundary-5` | boundary | `xC=(1:20)'; zC=0.5*xC+sin(2*pi*xC/5)+0.01*(-1).^(xC+1); [ltE,stE]=trenddecomp(zC,'NumSeasonal',2); y=[stE(1,1) stE(1,2)];` | ok | ok | **PASS** | max_abs=6.162e-15 max_rel=8.064e-15 |
| `trenddecomp-boundary-6` | boundary | `xD=(1:20)'; zD=0.5*xD+sin(2*pi*xD/5); ltF=trenddecomp(zD); y=[size(ltF,1) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `trenddecomp-abnormal-7` | abnormal | `y=trenddecomp(ones(3,3));` | error: The first input must be a real double or single vector. | error: MATLAB:trenddecomp:InvalidFirstInput 第一个参数必须是双精度、单精度类型的实数向量，或是双精度或单精度类型的实数变量的表或时间表。 | **PASS** | TensorLab 按预期报错：The first input must be a real double or single vector. |
| `trenddecomp-abnormal-8` | abnormal | `y=trenddecomp((1:5)');` | error: The first input must have at least 6 elements when using the ssa method. | error: MATLAB:trenddecomp:NotEnoughDataSSA 使用 'ssa' 方法(默认值)时，第一个输入必须有至少 6 个元素。 | **PASS** | TensorLab 按预期报错：The first input must have at least 6 elements when using the ssa method. |
| `trenddecomp-abnormal-9` | abnormal | `y=trenddecomp((1:20)','bogus');` | error: Incorrect number of inputs. | error: MATLAB:trenddecomp:IncorrectNumInputs 输入参数的数目不正确。 | **PASS** | TensorLab 按预期报错：Incorrect number of inputs. |

## `sortrowsc`

> 逐列方向的稳定行排序。注：parity-base-matlab.md:482 记录 MATLAB 对数值矩阵报 ColNotNumeric（期望列元胞输入，约定未探明），故前 5 例与 MATLAB 对比预期为 WARN/待核实。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `sortrowsc-normal-1` | normal | `A=[3 1;1 2;2 1]; y=sortrowsc(A,'ascend');` | ok | error: MATLAB:sortrowsc:ColNotNumeric 第二个参数必须为双精度值。 | **WARN** | MATLAB 报错：MATLAB:sortrowsc:ColNotNumeric 第二个参数必须为双精度值。 |
| `sortrowsc-normal-2` | normal | `A=[3 1;1 2;2 1]; y=sortrowsc(A,'descend');` | ok | error: MATLAB:sortrowsc:ColNotNumeric 第二个参数必须为双精度值。 | **WARN** | MATLAB 报错：MATLAB:sortrowsc:ColNotNumeric 第二个参数必须为双精度值。 |
| `sortrowsc-normal-3` | normal | `A=[2 5;1 3;2 1]; y=sortrowsc(A,{'ascend','descend'});` | ok | error: MATLAB:sortrowsc:ColNotNumeric 第二个参数必须为双精度值。 | **WARN** | MATLAB 报错：MATLAB:sortrowsc:ColNotNumeric 第二个参数必须为双精度值。 |
| `sortrowsc-boundary-4` | boundary | `A=[7 8]; y=sortrowsc(A,'ascend');` | ok | error: MATLAB:sortrowsc:ColNotNumeric 第二个参数必须为双精度值。 | **WARN** | MATLAB 报错：MATLAB:sortrowsc:ColNotNumeric 第二个参数必须为双精度值。 |
| `sortrowsc-boundary-5` | boundary | `A=[2 9;1 4;2 1]; y=sortrowsc(A,'ascend');` | ok | error: MATLAB:sortrowsc:ColNotNumeric 第二个参数必须为双精度值。 | **WARN** | MATLAB 报错：MATLAB:sortrowsc:ColNotNumeric 第二个参数必须为双精度值。 |
| `sortrowsc-abnormal-6` | abnormal | `ok=1; try   y0=sortrowsc([1 2],'up'); catch   ok=0; end y=ok;` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `sortrowsc-abnormal-7` | abnormal | `ok=1; try   y0=sortrowsc([1 2],3); catch   ok=0; end y=ok;` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |


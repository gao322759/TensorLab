# TensorLab 自写 m 函数测试报告

- 日期：2026-12-09
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261209-205151/`；日志 `target/toolbox-tests/last-run-20261209-205151.log`；逐函数 exit/elapsed `run-trace-functions-20261209-205151.json`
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
| 函数 | 13 |
| 用例 | 91 |
| PASS | 85 |
| FAIL | 0 |
| WARN | 6 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 0 |
| SKIP | 0 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 85 + FAIL 0 + WARN 6 + KNOWN 0 + KNOWN-CASE 0 + SKIP 0 + TIMEOUT 0 + CRASH 0 = **91**；分母（本轮用例数）= **91** ⇒ 相等 ✅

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
| ops | 13 | 91 | 85 | 0 | 0 | 0 | 6 | 0 | 0 | 0 |

## `allunique`

> 两两比较 (\|a-b\|==0, 支持复数), 返回 1/0。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `allunique-normal-1` | normal | `y=[allunique([1 2 3]) allunique([1 1])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `allunique-normal-2` | normal | `y=[allunique([4 5]) allunique([2 2 2])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `allunique-normal-3` | normal | `y=[allunique([0 -1 2]) allunique([3 1 3])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `allunique-boundary-4` | boundary | `y=[allunique([1]) allunique([1e-9 1e-9])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `allunique-boundary-5` | boundary | `y=[allunique([1 2 3 4 5 6]) allunique([1 2 3 4 5 5])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `allunique-abnormal-6` | abnormal | `y=allunique();` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `allunique-abnormal-7` | abnormal | `y=allunique(1,2);` | error: semantic function allunique expected 1 inputs, got 2 | error: MATLAB:UNIQUE:OnlyRowsOption Unrecognized option. The only valid option is "rows". | **PASS** | TensorLab 按预期报错：semantic function allunique expected 1 inputs, got 2 |

## `numunique`

> 统计首次出现的不同值个数 O(n^2)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `numunique-normal-1` | normal | `y=[numunique([1 2 2 3]) numunique([5 5])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `numunique-normal-2` | normal | `y=[numunique([1 1 1]) numunique([1 2 3])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `numunique-normal-3` | normal | `y=[numunique([4 5 6 4]) numunique([0])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `numunique-boundary-4` | boundary | `y=[numunique([1]) numunique([2 2 2 2])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `numunique-boundary-5` | boundary | `y=[numunique([1 2 3 4 5]) numunique([1 1 2 2 3])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `numunique-abnormal-6` | abnormal | `y=numunique();` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `numunique-abnormal-7` | abnormal | `y=numunique(1,2);` | error: semantic function numunique expected 1 inputs, got 2 | error: MATLAB:UNIQUE:OnlyRowsOption Unrecognized option. The only valid option is "rows". | **PASS** | TensorLab 按预期报错：semantic function numunique expected 1 inputs, got 2 |

## `uminus`

> 一元负号的可调用形式 (0-A 实现, 避免再次分派到操作符)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `uminus-normal-1` | normal | `y=uminus([1 -2 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `uminus-normal-2` | normal | `y=uminus([0 5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `uminus-normal-3` | normal | `y=uminus([1+2i 3-4i]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `uminus-boundary-4` | boundary | `y=uminus([1e-8 -1e-8]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `uminus-boundary-5` | boundary | `y=uminus([2.5 -2.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `uminus-abnormal-6` | abnormal | `y=uminus();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `uminus-abnormal-7` | abnormal | `y=uminus(1,2);` | error: semantic function uminus expected 1 inputs, got 2 | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function uminus expected 1 inputs, got 2 |

## `uplus`

> 一元正号 = 恒等 (不转换数值类型)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `uplus-normal-1` | normal | `y=uplus([1 -2 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `uplus-normal-2` | normal | `y=uplus([0.5 2.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `uplus-normal-3` | normal | `y=uplus([1+2i 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `uplus-boundary-4` | boundary | `y=uplus([-1e-8 1e-8]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `uplus-boundary-5` | boundary | `y=uplus([7 -7]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `uplus-abnormal-6` | abnormal | `y=uplus();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `uplus-abnormal-7` | abnormal | `y=uplus(1,2);` | error: semantic function uplus expected 1 inputs, got 2 | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function uplus expected 1 inputs, got 2 |

## `uniquetol`

> 升序插入排序 + 相对容差分组 \|u-v\| <= tol*max(\|u\|,\|v\|); 返回列向量; 复数输入为 RUN_REPORT gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `uniquetol-normal-1` | normal | `y=uniquetol([1 2 2.0000001 3],1e-3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `uniquetol-normal-2` | normal | `y=uniquetol([3 1 1.05 2],0.1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `uniquetol-normal-3` | normal | `y=uniquetol([5 4 6],0);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `uniquetol-boundary-4` | boundary | `y=uniquetol([1 1.0001],1e-3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `uniquetol-boundary-5` | boundary | `y=uniquetol([-2 2 -2],0);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `uniquetol-abnormal-6` | abnormal | `y=uniquetol();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `uniquetol-abnormal-7` | abnormal | `y=uniquetol([1 2],-1);` | error: TOL must be a nonnegative real scalar. | error: MATLAB:uniquetol:UnsupportedTypeForTol 容差值必须为单精度或双精度类型的正实数满标量。 | **PASS** | TensorLab 按预期报错：TOL must be a nonnegative real scalar. |

## `isapprox`

> 相对容差 1e-6 (\|A-B\| <= 1e-6*max(\|A\|,\|B\|)); 容差级别 'verytight'/'tight'/'loose'/'veryloose' 因内核不能按入参个数分派, 记 RUN_REPORT gap; 用例只用无歧义的相等/相差 1 组合。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isapprox-normal-1` | normal | `y=isapprox([1 1],[1 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isapprox-normal-2` | normal | `y=isapprox([3 4],[3 5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isapprox-normal-3` | normal | `y=[isapprox(2,2) isapprox(2,3)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isapprox-boundary-4` | boundary | `y=isapprox([1e6 5],[1e6 5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isapprox-boundary-5` | boundary | `y=isapprox([0 0],[0 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isapprox-abnormal-6` | abnormal | `y=isapprox(1);` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `isapprox-abnormal-7` | abnormal | `y=isapprox([1 2],[1 2 3]);` | error: Inputs must have the same size. | error: MATLAB:sizeDimensionsMustMatch 对于此运算，数组的大小不兼容。 | **PASS** | TensorLab 按预期报错：Inputs must have the same size. |

## `pagectranspose`

> 2-D 页 = 共轭转置 (= X'); N-D 页与复数输入因内核无法在 m 层构造 N-D/求共轭, 为 RUN_REPORT gap (明确报错)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `pagectranspose-normal-1` | normal | `y=pagectranspose([1 2;3 4]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagectranspose-normal-2` | normal | `y=pagectranspose([1 2 3;4 5 6]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagectranspose-normal-3` | normal | `y=pagectranspose([-1 0;0 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagectranspose-boundary-4` | boundary | `y=pagectranspose([1 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagectranspose-boundary-5` | boundary | `y=pagectranspose([1 2 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagectranspose-abnormal-6` | abnormal | `y=pagectranspose(1,2);` | error: semantic function pagectranspose expected 1 inputs, got 2 | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function pagectranspose expected 1 inputs, got 2 |
| `pagectranspose-abnormal-7` | abnormal | `y=pagectranspose();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `pagemldivide`

> 2-D 页 = X\Y; N-D 页为 RUN_REPORT gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `pagemldivide-normal-1` | normal | `y=pagemldivide(2*eye(2),[1;2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagemldivide-normal-2` | normal | `y=pagemldivide([2 0;0 4],[2;8]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagemldivide-normal-3` | normal | `y=pagemldivide(eye(3),[1;2;3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagemldivide-boundary-4` | boundary | `y=pagemldivide(3*eye(2),[3 6;9 12]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagemldivide-boundary-5` | boundary | `y=pagemldivide([1e6 0;0 1e6],[1e6;2e6]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagemldivide-abnormal-6` | abnormal | `y=pagemldivide('x',[1;2]);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:pagemldivide:invalidArray Invalid data types. Input arrays must be double or single. | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `pagemldivide-abnormal-7` | abnormal | `y=pagemldivide(eye(2));` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `pagemrdivide`

> 2-D 页 = X/Y; N-D 页为 RUN_REPORT gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `pagemrdivide-normal-1` | normal | `y=pagemrdivide([1 2;3 4],2*eye(2));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagemrdivide-normal-2` | normal | `y=pagemrdivide([2 4;6 8],[2 0;0 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagemrdivide-normal-3` | normal | `y=pagemrdivide([1 0;0 1],eye(2));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagemrdivide-boundary-4` | boundary | `y=pagemrdivide([4 8],[2 0;0 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagemrdivide-boundary-5` | boundary | `y=pagemrdivide([1e6 0;0 1e6],eye(2)*1e6);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagemrdivide-abnormal-6` | abnormal | `y=pagemrdivide('x',eye(2));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:pagemrdivide:invalidArray Invalid data types. Input arrays must be double or single. | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `pagemrdivide-abnormal-7` | abnormal | `y=pagemrdivide(eye(2));` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `tensorprod`

> 四种 2-D 收缩 (2,1)/(1,1)/(2,2)/(1,2) 用矩阵乘+转置实现; 向量维度表与 N-D 为 RUN_REPORT gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `tensorprod-normal-1` | normal | `y=tensorprod([1 2;3 4],[5 6;7 8],2,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tensorprod-normal-2` | normal | `y=tensorprod([1 2;3 4],[5 6;7 8],1,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tensorprod-normal-3` | normal | `y=tensorprod([1 2;3 4],[5 6;7 8],2,2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tensorprod-boundary-4` | boundary | `y=tensorprod(ones(2,3),ones(4,3),2,2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tensorprod-boundary-5` | boundary | `y=tensorprod([1 2;3 4],[1 0;0 1],2,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tensorprod-abnormal-6` | abnormal | `y=tensorprod('x',[1 2;3 4],2,1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:tensorprod:InvalidDataType 数据类型无效。输入数组必须为双精度或单精度。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `tensorprod-abnormal-7` | abnormal | `y=tensorprod([1 2],[1 2],2,1);` | error: Contracted dimensions must have the same length. | error: MATLAB:tensorprod:InvalidDIMSize 输入数组的指定维度必须具有相同的大小。 | **PASS** | TensorLab 按预期报错：Contracted dimensions must have the same length. |

## `paren`

> paren 是括号算子的方法钩子，作为普通函数调用在 MATLAB 中必报错；本用例断言『调用不成功』(y=ok=0)，不比较错误文本。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `paren-normal-1` | normal | `ok=1; try   y0=paren(1); catch   ok=0; end y=ok;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `paren-normal-2` | normal | `ok=1; try   y0=paren([1 2 3]); catch   ok=0; end y=ok;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `paren-normal-3` | normal | `ok=1; try   y0=paren('x'); catch   ok=0; end y=ok;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `paren-boundary-4` | boundary | `ok=1; try   y0=paren(); catch   ok=0; end y=ok;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `paren-boundary-5` | boundary | `ok=1; try   y0=paren(1,2,3); catch   ok=0; end y=ok;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `paren-abnormal-6` | abnormal | `ok=1; try   y0=paren(struct()); catch   ok=0; end y=ok;` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `paren-abnormal-7` | abnormal | `ok=1; try   y0=paren({1,2}); catch   ok=0; end y=ok;` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `punct`

> punct 是标点算子的方法钩子，作为普通函数调用在 MATLAB 中必报错；断言『调用不成功』(y=ok=0)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `punct-normal-1` | normal | `ok=1; try   y0=punct(1); catch   ok=0; end y=ok;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `punct-normal-2` | normal | `ok=1; try   y0=punct([1 2 3]); catch   ok=0; end y=ok;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `punct-normal-3` | normal | `ok=1; try   y0=punct('x'); catch   ok=0; end y=ok;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `punct-boundary-4` | boundary | `ok=1; try   y0=punct(); catch   ok=0; end y=ok;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `punct-boundary-5` | boundary | `ok=1; try   y0=punct(1,2,3); catch   ok=0; end y=ok;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `punct-abnormal-6` | abnormal | `ok=1; try   y0=punct(struct()); catch   ok=0; end y=ok;` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `punct-abnormal-7` | abnormal | `ok=1; try   y0=punct({1,2}); catch   ok=0; end y=ok;` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `subsindex`

> subsindex 是下标转换算子钩子；对 double/char 输入在 MATLAB 中报错（本实现同）。断言『调用不成功』(y=ok=0)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `subsindex-normal-1` | normal | `ok=1; try   y0=subsindex(1); catch   ok=0; end y=ok;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `subsindex-normal-2` | normal | `ok=1; try   y0=subsindex([1 2 3]); catch   ok=0; end y=ok;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `subsindex-normal-3` | normal | `ok=1; try   y0=subsindex('x'); catch   ok=0; end y=ok;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `subsindex-boundary-4` | boundary | `ok=1; try   y0=subsindex(); catch   ok=0; end y=ok;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `subsindex-boundary-5` | boundary | `ok=1; try   y0=subsindex(1,2,3); catch   ok=0; end y=ok;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `subsindex-abnormal-6` | abnormal | `ok=1; try   y0=subsindex(struct()); catch   ok=0; end y=ok;` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `subsindex-abnormal-7` | abnormal | `ok=1; try   y0=subsindex({1,2}); catch   ok=0; end y=ok;` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |


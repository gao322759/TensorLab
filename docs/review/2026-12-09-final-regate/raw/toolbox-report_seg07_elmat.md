# TensorLab 自写 m 函数测试报告

- 日期：2026-12-09
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261209-201528/`；日志 `target/toolbox-tests/last-run-20261209-201528.log`；逐函数 exit/elapsed `run-trace-functions-20261209-201528.json`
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
| 函数 | 18 |
| 用例 | 126 |
| PASS | 121 |
| FAIL | 0 |
| WARN | 0 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 0 |
| SKIP | 5 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 121 + FAIL 0 + WARN 0 + KNOWN 0 + KNOWN-CASE 0 + SKIP 5 + TIMEOUT 0 + CRASH 0 = **126**；分母（本轮用例数）= **126** ⇒ 相等 ✅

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
| elmat | 18 | 126 | 121 | 0 | 0 | 0 | 0 | 0 | 0 | 5 |

## `anynan`

> 标量输出必须 [f() g()] 拼成 >=2 元素（1x1 会被 y(:) 切片判 KNOWN）。内部 reshape(x,1,numel(x)) 避开 K2。anynan('x') MATLAB 接受（探针），不可作异常。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `anynan-normal-1` | normal | `y=[anynan([1 NaN 3]) anynan([1 2 3])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `anynan-normal-2` | normal | `y=[anynan([1+2i 3]) anynan([1 Inf])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `anynan-normal-3` | normal | `y=[anynan([NaN NaN]) anynan(5)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `anynan-boundary-4` | boundary | `y=[anynan([1e-308 1e308]) anynan([0 -0])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `anynan-boundary-5` | boundary | `y=[anynan(NaN) anynan([1 2])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `anynan-abnormal-6` | abnormal | `y=anynan(1,2);` | error: semantic function anynan expected 1 inputs, got 2 | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function anynan expected 1 inputs, got 2 |
| `anynan-abnormal-7` | abnormal | `y=anynan({1});` | error: Invalid data type. Argument must be numeric, char, or logical. | error: MATLAB:math:mustBeNumericCharOrLogical 数据类型无效。参量必须为数值、字符或逻辑值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be numeric, char, or logical. |

## `isequalwithequalnans`

> NaN 视为相等（区别于 isequal）；标量输出 [f() g()] 拼接。探针证 (1,2,3) 变参被 MATLAB 接受，不可作异常。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isequalwithequalnans-normal-1` | normal | `y=[isequalwithequalnans([1 2],[1 2]) isequalwithequalnans([1 2],[1 3])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isequalwithequalnans-normal-2` | normal | `y=[isequalwithequalnans(NaN,NaN) isequalwithequalnans(1,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isequalwithequalnans-normal-3` | normal | `y=[isequalwithequalnans('ab','ab') isequalwithequalnans([NaN 1],[NaN 1])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isequalwithequalnans-boundary-4` | boundary | `y=[isequalwithequalnans([],[]) isequalwithequalnans([],1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isequalwithequalnans-boundary-5` | boundary | `y=[isequalwithequalnans([1+1i],[1+1i]) isequalwithequalnans([1 2],[2 1])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isequalwithequalnans-abnormal-6` | abnormal | `y=isequalwithequalnans();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `isequalwithequalnans-abnormal-7` | abnormal | `y=isequalwithequalnans(1);` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `maxNumCompThreads`

> matlab:false — R2026a 在本机返回 6（机器相关 maxNumCompThreads），我方固定 1，无法逐值对齐；对比降级为 SKIP/PASS。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `maxNumCompThreads-normal-1` | normal | `y=[maxNumCompThreads() maxNumCompThreads()];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `maxNumCompThreads-normal-2` | normal | `y=[maxNumCompThreads() 1];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `maxNumCompThreads-normal-3` | normal | `y=[maxNumCompThreads() 1];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `maxNumCompThreads-boundary-4` | boundary | `y=[maxNumCompThreads() 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `maxNumCompThreads-boundary-5` | boundary | `y=[maxNumCompThreads() 2];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `maxNumCompThreads-abnormal-6` | abnormal | `y=maxNumCompThreads(1,2);` | error: semantic function maxNumCompThreads expected 0 inputs, got 2 | N/A | **PASS** | TensorLab 按预期报错：semantic function maxNumCompThreads expected 0 inputs, got 2 |
| `maxNumCompThreads-abnormal-7` | abnormal | `y=maxNumCompThreads({1});` | error: semantic function maxNumCompThreads expected 0 inputs, got 1 | N/A | **PASS** | TensorLab 按预期报错：semantic function maxNumCompThreads expected 0 inputs, got 1 |

## `compan`

> 首一多项式的 companion 矩阵；p 长度 >=3 使结果 >=2x2（绕 K2）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `compan-normal-1` | normal | `y=compan([1 2 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `compan-normal-2` | normal | `y=compan([1 -2 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `compan-normal-3` | normal | `y=compan([1 0 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `compan-boundary-4` | boundary | `y=compan([1 1 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `compan-boundary-5` | boundary | `y=compan([1 0 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `compan-abnormal-6` | abnormal | `y=compan();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `compan-abnormal-7` | abnormal | `y=compan(1,2,3);` | error: semantic function compan expected 1 inputs, got 3 | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function compan expected 1 inputs, got 3 |

## `flipdim`

> 沿维翻转；dim=1 对行向量为恒等。dim 0/-1 双侧报错（探针）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `flipdim-normal-1` | normal | `y=flipdim([1 2 3],2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `flipdim-normal-2` | normal | `y=flipdim([1 2;3 4],1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `flipdim-normal-3` | normal | `y=flipdim([1 2 3;4 5 6],2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `flipdim-boundary-4` | boundary | `y=flipdim([1 2 3],1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `flipdim-boundary-5` | boundary | `y=flipdim([1;2;3],1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `flipdim-abnormal-6` | abnormal | `y=flipdim([1 2 3],0);` | error: Dimension must be a positive integer. | error: MATLAB:getdimarg:dimensionMustBePositiveInteger 维度参数必须是处于索引范围内的正整数标量。 | **PASS** | TensorLab 按预期报错：Dimension must be a positive integer. |
| `flipdim-abnormal-7` | abnormal | `y=flipdim([1 2 3],-1);` | error: Dimension must be a positive integer. | error: MATLAB:getdimarg:dimensionMustBePositiveInteger 维度参数必须是处于索引范围内的正整数标量。 | **PASS** | TensorLab 按预期报错：Dimension must be a positive integer. |

## `freqspace`

> 半带频率栅格 (floor(n/2)+1 个点, [0,1])；n<1 返回空，[freqspace(0) freqspace(4)] 拼接即 freqspace(4)。freqspace('x') 被 MATLAB 接受（'x'->120），不可作异常。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `freqspace-normal-1` | normal | `y=freqspace(4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `freqspace-normal-2` | normal | `y=freqspace(5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `freqspace-normal-3` | normal | `y=freqspace(8);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `freqspace-boundary-4` | boundary | `y=[freqspace(0) freqspace(4)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `freqspace-boundary-5` | boundary | `y=[freqspace(1) freqspace(2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `freqspace-abnormal-6` | abnormal | `y=freqspace(1,2);` | error: semantic function freqspace expected 1 inputs, got 2 | error: MATLAB:freqspace:Arg2NotStr 第二个参数必须为字符向量。 | **PASS** | TensorLab 按预期报错：semantic function freqspace expected 1 inputs, got 2 |
| `freqspace-abnormal-7` | abnormal | `y=freqspace(1,2,3);` | error: semantic function freqspace expected 1 inputs, got 3 | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function freqspace expected 1 inputs, got 3 |

## `gallery`

> 子集 moler/kahan（theta=1.2）。Moler 对角省略 pert*eps 扰动 (~1e-14 < tol)。kahan 只用 n=2/3；gallery('moler',3,4) 与 gallery(3,4) 被 MATLAB 接受，不可作异常。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `gallery-normal-1` | normal | `y=gallery('moler',3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `gallery-normal-2` | normal | `y=gallery('kahan',3);` | ok | ok | **PASS** | max_abs=6.661e-13 max_rel=6.661e-13 |
| `gallery-normal-3` | normal | `y=gallery('kahan',2);` | ok | ok | **PASS** | max_abs=4.441e-13 max_rel=4.441e-13 |
| `gallery-boundary-4` | boundary | `y=gallery('moler',2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `gallery-boundary-5` | boundary | `y=gallery('moler',6);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `gallery-abnormal-6` | abnormal | `y=gallery('moler');` | error: Not enough input arguments. | error: MATLAB:gallery:parametersRequired 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `gallery-abnormal-7` | abnormal | `y=gallery('foo',3);` | error: Invalid matrix name. | error: MATLAB:gallery:invalidMatName 矩阵名称无效。 | **PASS** | TensorLab 按预期报错：Invalid matrix name. |

## `hadamard`

> Sylvester 构造（2 的幂）。hadamard(1) 是 1x1 会踩 K2，用 [hadamard(1) hadamard(1)] 拼接。hadamard(12) 被 MATLAB 接受（Paley 构造），不可作异常。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `hadamard-normal-1` | normal | `y=hadamard(2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hadamard-normal-2` | normal | `y=hadamard(4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hadamard-normal-3` | normal | `y=hadamard(8);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hadamard-boundary-4` | boundary | `y=[hadamard(1) hadamard(1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hadamard-boundary-5` | boundary | `y=hadamard(16);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hadamard-abnormal-6` | abnormal | `y=hadamard(3);` | error: Only power-of-two orders are supported for N > 2. | error: MATLAB:hadamard:InvalidInput n 必须为整数，并且 n、n/12 或 n/20 必须为 2 的幂。 | **PASS** | TensorLab 按预期报错：Only power-of-two orders are supported for N > 2. |
| `hadamard-abnormal-7` | abnormal | `y=hadamard(3.5);` | error: Order N must be 1, 2, or a positive multiple of 4. | error: MATLAB:hadamard:InvalidInput n 必须为整数，并且 n、n/12 或 n/20 必须为 2 的幂。 | **PASS** | TensorLab 按预期报错：Order N must be 1, 2, or a positive multiple of 4. |

## `hankel`

> H(i,j)=c(i+j-1) 超出 c 长度后取 r；c(end) 必须等于 r(1)。两参形式（缺 MATLAB 的单参 c 默认形式，记 RUN_REPORT gap）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `hankel-normal-1` | normal | `y=hankel([1 2 3],[3 4 5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hankel-normal-2` | normal | `y=hankel([1 2],[2 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hankel-normal-3` | normal | `y=hankel([1 2 3],[3 0 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hankel-boundary-4` | boundary | `y=hankel([0 1],[1 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hankel-boundary-5` | boundary | `y=hankel([1 0],[0 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hankel-abnormal-6` | abnormal | `y=hankel();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `hankel-abnormal-7` | abnormal | `y=hankel(1,2,3);` | error: semantic function hankel expected 2 inputs, got 3 | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function hankel expected 2 inputs, got 3 |

## `hilb`

> H(i,j)=1/(i+j-1)，双方同式精确；hilb(1) 是 1x1 用拼接。n 非标量/双参均双侧报错（探针）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `hilb-normal-1` | normal | `y=hilb(2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hilb-normal-2` | normal | `y=hilb(3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hilb-normal-3` | normal | `y=hilb(4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hilb-boundary-4` | boundary | `y=[hilb(1) hilb(1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hilb-boundary-5` | boundary | `y=hilb(12);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hilb-abnormal-6` | abnormal | `y=hilb([1 2]);` | error: Colon operands must be real scalars. | error: MATLAB:colon:operandsNotRealScalar 冒号操作数必须为实数标量。 | **PASS** | TensorLab 按预期报错：Colon operands must be real scalars. |
| `hilb-abnormal-7` | abnormal | `y=hilb(1,2);` | error: semantic function hilb expected 1 inputs, got 2 | error: MATLAB:hilb:notSupportedClass 类名称必须为 "double" 或 "single"。 | **PASS** | TensorLab 按预期报错：semantic function hilb expected 1 inputs, got 2 |

## `invhilb`

> 整数精确逆（无理数按 double），数值随 n 增大条件变差故 tol=1e-9。invhilb 部分变体被 MATLAB 接受（探针否决清单），异常仅用 [1 2] 与 (2,3)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `invhilb-normal-1` | normal | `y=invhilb(2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `invhilb-normal-2` | normal | `y=invhilb(3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `invhilb-normal-3` | normal | `y=invhilb(4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `invhilb-boundary-4` | boundary | `y=[invhilb(1) invhilb(1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `invhilb-boundary-5` | boundary | `y=invhilb(5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `invhilb-abnormal-6` | abnormal | `y=invhilb([1 2]);` | error: Colon operands must be real scalars. | error: MATLAB:colon:operandsNotRealScalar 冒号操作数必须为实数标量。 | **PASS** | TensorLab 按预期报错：Colon operands must be real scalars. |
| `invhilb-abnormal-7` | abnormal | `y=invhilb(2,3);` | error: semantic function invhilb expected 1 inputs, got 2 | error: MATLAB:invhilb:notSupportedClass 类名称必须为 "double" 或 "single"。 | **PASS** | TensorLab 按预期报错：semantic function invhilb expected 1 inputs, got 2 |

## `paddata`

> 按第一维补零到至少 n（行向量补列）；n=0 恒等；不截断。n 负数/缺参双侧报错（探针）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `paddata-normal-1` | normal | `y=paddata([1 2],5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `paddata-normal-2` | normal | `y=paddata([1 2;3 4],4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `paddata-normal-3` | normal | `y=paddata([1 2 3],3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `paddata-boundary-4` | boundary | `y=paddata([1 2],2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `paddata-boundary-5` | boundary | `y=paddata([1 2],0);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `paddata-abnormal-6` | abnormal | `y=paddata([1 2],-1);` | error: Size arguments must be real integers. | error: MATLAB:resize:InvalidLength 第二个参量必须为有限非负整数标量或由非负整数组成的向量。 | **PASS** | TensorLab 按预期报错：Size arguments must be real integers. |
| `paddata-abnormal-7` | abnormal | `y=paddata([1 2]);` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `pascal`

> 对称 Pascal 矩阵 P(i,j)=C(i+j-2,i-1)，三角形递推；整数精确。两参形式 pascal(n,1)/pascal(n,2)（上三角分解）因内核不能按入参个数分派，记 RUN_REPORT gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `pascal-normal-1` | normal | `y=pascal(3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pascal-normal-2` | normal | `y=pascal(5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pascal-normal-3` | normal | `y=[pascal(1) pascal(1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pascal-boundary-4` | boundary | `y=pascal(2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pascal-boundary-5` | boundary | `y=pascal(9);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pascal-abnormal-6` | abnormal | `y=pascal('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:ones:invalidNumericInput 大小输入必须为数值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `pascal-abnormal-7` | abnormal | `y=pascal([1 2]);` | error: N must be a nonnegative integer scalar. | error: MATLAB:colon:operandsNotRealScalar 冒号操作数必须为实数标量。 | **PASS** | TensorLab 按预期报错：N must be a nonnegative integer scalar. |

## `vander`

> A(i,j)=v(i)^(n-j)，0^0=1；R2026a 实测 vander([1 2 3]) 第 1 列为 [1;4;9]。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `vander-normal-1` | normal | `y=vander([1 2 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `vander-normal-2` | normal | `y=vander([1 2 3 4]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `vander-normal-3` | normal | `y=vander([2 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `vander-boundary-4` | boundary | `y=vander([1 1 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `vander-boundary-5` | boundary | `y=vander([0 1 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `vander-abnormal-6` | abnormal | `y=vander('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:cumprod:wrongInput 数据类型无效。第一个输入参数必须为数值或逻辑值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `vander-abnormal-7` | abnormal | `y=vander([1 2],[3 4]);` | error: semantic function vander expected 1 inputs, got 2 | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function vander expected 1 inputs, got 2 |

## `wilkinson`

> 对角 \|i-(n+1)/2\|、次对角 1 的三对角测试矩阵；wilkinson(1) 为 1x1 用拼接避免 K2。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `wilkinson-normal-1` | normal | `y=wilkinson(4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `wilkinson-normal-2` | normal | `y=wilkinson(5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `wilkinson-normal-3` | normal | `y=wilkinson(8);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `wilkinson-boundary-4` | boundary | `y=[wilkinson(1) wilkinson(1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `wilkinson-boundary-5` | boundary | `y=wilkinson(2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `wilkinson-abnormal-6` | abnormal | `y=wilkinson(1.5);` | error: N must be a positive integer scalar. | error: MATLAB:NonIntegerInput Size 输入必须为整数。 | **PASS** | TensorLab 按预期报错：N must be a positive integer scalar. |
| `wilkinson-abnormal-7` | abnormal | `y=wilkinson([1 2]);` | error: N must be a positive integer scalar. | error: MATLAB:NonScalarInput Size 输入必须为标量。 | **PASS** | TensorLab 按预期报错：N must be a positive integer scalar. |

## `rosser`

> 经典 8x8 Rosser 矩阵（公开数值分析文献）；固定矩阵，逐元素精确。MATLAB 零参形式 rosser() 与 rosser 等价。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `rosser-normal-1` | normal | `y=rosser();` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rosser-normal-2` | normal | `y=rosser() + 1;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rosser-normal-3` | normal | `y=rosser() * 0.5;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rosser-boundary-4` | boundary | `y=rosser(); y=y(1:3,1:3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rosser-boundary-5` | boundary | `y=rosser(); y=diag(y).';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rosser-abnormal-6` | abnormal | `y=rosser(1);` | error: semantic function rosser expected 0 inputs, got 1 | error: MATLAB:cast:invalidSyntax 第二个参数必须为字符行向量或字符串标量。 | **PASS** | TensorLab 按预期报错：semantic function rosser expected 0 inputs, got 1 |
| `rosser-abnormal-7` | abnormal | `y=rosser(1,2);` | error: semantic function rosser expected 0 inputs, got 2 | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function rosser expected 0 inputs, got 2 |

## `trimdata`

> 按第一维裁剪到至多 n（行向量裁列），保留前导元素，从不补零；'Like'/'TrimSide' 选项因内核不能分派尾随参数，记 RUN_REPORT gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `trimdata-normal-1` | normal | `y=trimdata([1 2 3 4 5],3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `trimdata-normal-2` | normal | `y=trimdata([1 2 3;4 5 6;7 8 9],2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `trimdata-normal-3` | normal | `y=trimdata([1 2 3 4],2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `trimdata-boundary-4` | boundary | `y=trimdata([1 2 3],3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `trimdata-boundary-5` | boundary | `y=trimdata([1 2 3],5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `trimdata-abnormal-6` | abnormal | `y=trimdata([1 2],-1);` | error: Size arguments must be real integers. | error: MATLAB:resize:InvalidLength 第二个参量必须为有限非负整数标量或由非负整数组成的向量。 | **PASS** | TensorLab 按预期报错：Size arguments must be real integers. |
| `trimdata-abnormal-7` | abnormal | `y=trimdata([1 2]);` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `resize`

> 第一维重排：不足补零、超出裁尾；'Like'/'Pattern' 选项与多维 size 向量为 RUN_REPORT gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `resize-normal-1` | normal | `y=resize([1 2 3],5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `resize-normal-2` | normal | `y=resize([1 2 3 4 5],3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `resize-normal-3` | normal | `y=resize([1 2;3 4;5 6],5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `resize-boundary-4` | boundary | `y=resize([1 2 3],3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `resize-boundary-5` | boundary | `y=resize([1 2;3 4],1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `resize-abnormal-6` | abnormal | `y=resize([1 2],-1);` | error: Size arguments must be real integers. | error: MATLAB:resize:InvalidLength 第二个参量必须为有限非负整数标量或由非负整数组成的向量。 | **PASS** | TensorLab 按预期报错：Size arguments must be real integers. |
| `resize-abnormal-7` | abnormal | `y=resize([1 2]);` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |


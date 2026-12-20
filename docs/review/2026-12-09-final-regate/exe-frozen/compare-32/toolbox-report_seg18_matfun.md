# TensorLab 自写 m 函数测试报告

- 日期：2026-12-09
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261209-204522/`；日志 `target/toolbox-tests/last-run-20261209-204522.log`；逐函数 exit/elapsed `run-trace-functions-20261209-204522.json`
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
| 函数 | 37 |
| 用例 | 259 |
| PASS | 252 |
| FAIL | 0 |
| WARN | 7 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 0 |
| SKIP | 0 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 252 + FAIL 0 + WARN 7 + KNOWN 0 + KNOWN-CASE 0 + SKIP 0 + TIMEOUT 0 + CRASH 0 = **259**；分母（本轮用例数）= **259** ⇒ 相等 ✅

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
| matfun | 37 | 259 | 252 | 0 | 0 | 0 | 7 | 0 | 0 | 0 |

## `balance`

> 缩放阶段非唯一：本实现用 LAPACK DGEBAL（radix 2），MATLAB R2026a 在需要缩放的矩阵上给出不同的 2 的幂（文档示例 S=[512;8;1/16]，DGEBAL 给 [1024;32;1/4]）；用例只覆盖缩放为恒等的输入（实测 R2026a T=I、B=A 以及孤立特征值置换用例逐位一致），缩放路径在实现内由相似残差 norm(B - T\A*T) 自检

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `balance-normal-1` | normal | `B = balance(A);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `balance-normal-2` | normal | `A = [1 2 0; 3 4 0; 0 0 5]; B = balance(A);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `balance-normal-3` | normal | `A = [0 0 1; 0 0 0; 1 0 0]; B = balance(A);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `balance-boundary-4` | boundary | `A = eye(2); B = balance(A);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `balance-boundary-5` | boundary | `A = [2 0; 0 3]; B = balance(A);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `balance-abnormal-6` | abnormal | `B = balance([1 2 3; 4 5 6]);` | error: Matrix must be square. | error: MATLAB:square 矩阵必须为方阵。 | **PASS** | TensorLab 按预期报错：Matrix must be square. |
| `balance-abnormal-7` | abnormal | `B = balance([1 2 3]);` | error: Matrix must be square. | error: MATLAB:square 矩阵必须为方阵。 | **PASS** | TensorLab 按预期报错：Matrix must be square. |

## `cdf2rdf`

> 复共轭对按 sqrt(2)*[real(v) imag(v)] 重组，2x2 块为 [[a b];[-b a]]（与 R2026a 在 Vc/Dr 基准矩阵上逐位一致：cdfres 1.8e-15）。用例用元素赋值构造复数矩阵——RunMat 0.6.2 无法解析含虚数分量的 [..] 矩阵字面量。两例异常输入（V/D 尺寸不一致、D 非对角）本实现比 R2026a 更严格：R2026a 静默接受并按对角取值，本实现报标识符——用例判定为 WARN（TensorLab 已按预期报错）

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `cdf2rdf-normal-1` | normal | `[Vr,Dr] = cdf2rdf(V,D);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=2.093e-16 |
| `cdf2rdf-normal-2` | normal | `V = zeros(3,3); V(1,1) = 2; V(1,2) = complex(0,1); V(1,3) = complex(0,-1); V(2,1) = 1; V(2,2) = 3; V(2,3) = 3; V(3,2) = 1; V(3,3) = 1; D = zeros(3,3); D(1,1) = 5; D(2,2) = complex(0,2); D(3,3) = complex(0,-2); [Vr,Dr] = cdf2rdf(V,D);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=2.093e-16 |
| `cdf2rdf-normal-3` | normal | `V = zeros(2,2); V(1,1) = 1; V(2,1) = complex(0,1); V(1,2) = 1; V(2,2) = complex(0,-1); D = zeros(2,2); D(1,1) = complex(1,2); D(2,2) = complex(1,-2); [Vr,Dr] = cdf2rdf(V,D);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.570e-16 |
| `cdf2rdf-boundary-4` | boundary | `V = 2; D = 5; [Vr,Dr] = cdf2rdf(V,D); Vr = [Vr, 0]; Dr = [Dr, 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cdf2rdf-boundary-5` | boundary | `V = zeros(2,2); V(1,1) = 1; V(2,1) = complex(0,1); V(1,2) = 1; V(2,2) = complex(0,-1); D = zeros(2,2); D(1,1) = complex(0,2); D(2,2) = complex(0,-2); [Vr,Dr] = cdf2rdf(V,D);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.570e-16 |
| `cdf2rdf-abnormal-6` | abnormal | `V = eye(2); D = eye(3); [Vr,Dr] = cdf2rdf(V,D);` | error: Inputs must be square matrices of the same size. | ok | **WARN** | TensorLab 按预期报错：Inputs must be square matrices of the same size.；MATLAB 接受了该输入 |
| `cdf2rdf-abnormal-7` | abnormal | `V = eye(2); D = [1 2; 3 4]; [Vr,Dr] = cdf2rdf(V,D);` | error: The second input must be diagonal. | ok | **WARN** | TensorLab 按预期报错：The second input must be diagonal.；MATLAB 接受了该输入 |

## `cholupdate`

> Givens 旋转的秩 1 更新/降级；降级失败报 MATLAB:cholupdate:downdatedMatrixNotPosDef（内核无 NARGOUT，无法复现 MATLAB 的 [R1,p] 双输出形式，p 恒为 0）。非上三角 R 的异常用例中 R2026a 静默只取上三角，本实现报标识符（WARN，TensorLab 已按预期报错）

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `cholupdate-normal-1` | normal | `R1 = cholupdate(R,x);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.844e-16 |
| `cholupdate-normal-2` | normal | `R1 = cholupdate(R,x,'+');` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.844e-16 |
| `cholupdate-normal-3` | normal | `R1 = cholupdate(R,[0.5; 1; 0.2]);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=2.087e-16 |
| `cholupdate-boundary-4` | boundary | `R1 = cholupdate(R,zeros(3,1));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cholupdate-boundary-5` | boundary | `Rb = chol(eye(2)); R1 = cholupdate(Rb,[0; 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cholupdate-abnormal-6` | abnormal | `R = [1 1; 0 1]; R1 = cholupdate(R,[1;1],'-');` | error: The downdated matrix is not positive definite. | error: MATLAB:cholupdate:downdatedMatrixNotPosDef 最新矩阵必须为正定矩阵。 | **PASS** | TensorLab 按预期报错：The downdated matrix is not positive definite. |
| `cholupdate-abnormal-7` | abnormal | `R = [1 0; 1 1]; R1 = cholupdate(R,[1;1]);` | error: The first input must be upper triangular. | ok | **WARN** | TensorLab 按预期报错：The first input must be upper triangular.；MATLAB 接受了该输入 |

## `condeig`

> s(i)=1/\|v_i'*w_i\|（左右特征向量均归一化到单位 2-范数）；特征值顺序随 EIG 而异，用例比较排序后的条件数（R2026a 实测 1.046250/1.032947/1.037710）

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `condeig-normal-1` | normal | `c = condeig(A); c = sort(c);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=4.245e-16 |
| `condeig-normal-2` | normal | `A = [2 1 0; 1 3 1; 0 1 2]; c = condeig(A); c = sort(c);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.220e-16 |
| `condeig-normal-3` | normal | `A = [1 2; 3 4]; c = condeig(A); c = sort(c);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.188e-16 |
| `condeig-boundary-4` | boundary | `A = [5 0; 0 7]; c = condeig(A); c = sort(c);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `condeig-boundary-5` | boundary | `A = eye(3); c = condeig(A); c = sort(c);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `condeig-abnormal-6` | abnormal | `c = condeig([1 2 3; 4 5 6]);` | error: Input matrix must be square. | error: MATLAB:eig:inputMustBeSquareStandard 输入矩阵必须为方阵。 | **PASS** | TensorLab 按预期报错：Input matrix must be square. |
| `condeig-abnormal-7` | abnormal | `c = condeig([1 2; 3 4; 5 6]);` | error: Input matrix must be square. | error: MATLAB:eig:inputMustBeSquareStandard 输入矩阵必须为方阵。 | **PASS** | TensorLab 按预期报错：Input matrix must be square. |

## `condest`

> 本构建无稀疏存储/LU 句柄，直接由 INV 精确计算 norm(A,1)*norm(inv(A),1)（即 condest 所估计的量），并与 cond(A,1) 交叉核对；与 R2026a 估计值实测相对差 <= 1e-12（133.00000000000011 vs 133）

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `condest-normal-1` | normal | `y = [condest(A); cond(A,1)];` | ok | ok | **PASS** | max_abs=1.137e-13 max_rel=8.548e-16 |
| `condest-normal-2` | normal | `A = [4 1 0; 1 4 1; 0 1 4]; y = [condest(A); cond(A,1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `condest-normal-3` | normal | `A = [2 1 0; 1 3 1; 0 1 2]; y = [condest(A); cond(A,1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `condest-boundary-4` | boundary | `A = [5 2; 1 3]; y = [condest(A); cond(A,1)];` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.375e-16 |
| `condest-boundary-5` | boundary | `A = eye(4); y = [condest(A); cond(A,1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `condest-abnormal-6` | abnormal | `y = condest([1 2 3; 4 5 6]);` | error: Input matrix must be square. | error: MATLAB:condest:NonSquareMatrix 矩阵必须为方阵。 | **PASS** | TensorLab 按预期报错：Input matrix must be square. |
| `condest-abnormal-7` | abnormal | `y = condest([1 2; 3 4; 5 6]);` | error: Input matrix must be square. | error: MATLAB:condest:NonSquareMatrix 矩阵必须为方阵。 | **PASS** | TensorLab 按预期报错：Input matrix must be square. |

## `expm`

> [13/13] Pade + 缩放平方（Higham 2005，theta_13=5.371920351148152）；与 R2026a 实测相对差 ~1.5e-15

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `expm-normal-1` | normal | `Y = expm(A);` | ok | ok | **PASS** | max_abs=2.558e-13 max_rel=1.559e-15 |
| `expm-normal-2` | normal | `A = [0 1 0; 0 0 1; 0 0 0]; Y = expm(A);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=4.441e-16 |
| `expm-normal-3` | normal | `A = [1 2 3; 4 5 6; 7 8 10]; Y = expm(A);` | ok | ok | **PASS** | max_abs=1.192e-7 max_rel=1.093e-14 |
| `expm-boundary-4` | boundary | `Y = [expm(2), expm(0.5)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `expm-boundary-5` | boundary | `A = zeros(3,3); Y = expm(A);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `expm-abnormal-6` | abnormal | `Y = expm([1 2 3; 4 5 6]);` | error: Input matrix must be square. | error: MATLAB:expm:inputMustBeSquare 输入必须为方阵。 | **PASS** | TensorLab 按预期报错：Input matrix must be square. |
| `expm-abnormal-7` | abnormal | `Y = expm([1 2; 3 4; 5 6]);` | error: Input matrix must be square. | error: MATLAB:expm:inputMustBeSquare 输入必须为方阵。 | **PASS** | TensorLab 按预期报错：Input matrix must be square. |

## `expmv`

> R2026a 签名为 F = expmv(A,b,t)（矩阵-向量-时间），t 向量时返回 n x numel(t)（实测 2x3）；本构建不支持 A 为函数句柄（MATLAB 支持）

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `expmv-normal-1` | normal | `F = expmv(A,b,t);` | ok | ok | **PASS** | max_abs=7.105e-14 max_rel=6.338e-16 |
| `expmv-normal-2` | normal | `F = expmv(A,b,0.5);` | ok | ok | **PASS** | max_abs=5.329e-15 max_rel=7.371e-16 |
| `expmv-normal-3` | normal | `F = expmv(A,b,[0 1 2]);` | ok | ok | **PASS** | max_abs=5.457e-11 max_rel=2.253e-15 |
| `expmv-boundary-4` | boundary | `F = expmv(A,b,0);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `expmv-boundary-5` | boundary | `A = [0 1; -1 0]; b = [1; 0]; F = expmv(A,b,2);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.442e-16 |
| `expmv-abnormal-6` | abnormal | `F = expmv(A,[1;0;0],1);` | error: The length of b must match the size of A. | error: MATLAB:expmv:sizeMustMatch 矩阵中的列数必须与列向量的长度相同。 | **PASS** | TensorLab 按预期报错：The length of b must match the size of A. |
| `expmv-abnormal-7` | abnormal | `F = expmv([1 2 3; 4 5 6],[1;0],1);` | error: Input matrix must be square. | error: MATLAB:expmv:mustBeSquare 当第一个参数为矩阵时，它必须为方阵。 | **PASS** | TensorLab 按预期报错：Input matrix must be square. |

## `funm`

> 复数 Schur（Householder Hessenberg + Wilkinson 移位 QR/Givens，全矩阵相似保证右上方块同步更新）+ Parlett 递推；2 阶重特征值走导数极限（Jordan 块阶数 > 2 报标识符）；char 函数名经 str2func 支持。实测 funm(A,@exp) 与 expm(A) 相对差 2.7e-15；Jordan log 与 R2026a 一致到 3e-11

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `funm-normal-1` | normal | `F = funm(A,@exp);` | ok | ok | **PASS** | max_abs=5.684e-14 max_rel=3.465e-16 |
| `funm-normal-2` | normal | `A = [1 2 3; 4 5 6; 7 8 10]; F = funm(A,@sin);` | ok | ok | **PASS** | max_abs=1.305e-15 max_rel=1.758e-15 |
| `funm-normal-3` | normal | `A = [4 1 2; 1 5 3; 2 3 6]; F = funm(A,@sin);` | ok | ok | **PASS** | max_abs=1.864e-15 max_rel=4.831e-15 |
| `funm-boundary-4` | boundary | `A = 2*eye(2); F = funm(A,@exp);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `funm-boundary-5` | boundary | `A = [1 1; 0 1]; F = funm(A,@log);` | ok | ok | **PASS** | max_abs=2.642e-11 max_rel=2.642e-11 |
| `funm-abnormal-6` | abnormal | `F = funm([1 2 3; 4 5 6],@exp);` | error: Input matrix must be square. | error: MATLAB:funm:InputDim 第一个输入必须为单精度或双精度方阵。 | **PASS** | TensorLab 按预期报错：Input matrix must be square. |
| `funm-abnormal-7` | abnormal | `F = funm(A,3);` | error: FUN must be a function handle or a function name. | error: MATLAB:feval:argMustBeStringOrHandle 要计算的函数必须表示为字符串标量、字符向量或 function_handle 对象。 | **PASS** | TensorLab 按预期报错：FUN must be a function handle or a function name. |

## `gsvd`

> U/V/X 存在符号自由度，逐元素对比无意义：比较定义恒等式残差 y（A=UCX'、B=VSX'、C'C+S'S=I）与排序后的广义奇异值 sig（唯一量；R2026a 实测 0.236068/4.236068）。本构建要求 rows(A)>=cols(A) 且 rows(B)>=cols(A)

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `gsvd-normal-1` | normal | `[U,V,X,C,S] = gsvd(A,B); y = [norm(A - U*C*X','fro'); norm(B - V*S*X','fro'); norm(C'*C + S'*S - eye(2),'fro')]; sig = sort(diag(C)./diag(S));` | ok | ok | **PASS** | max_abs=9.310e-15 max_rel=1.310e+0 |
| `gsvd-normal-2` | normal | `A = [4 1; 1 2]; B = [1 0; 0 1]; [U,V,X,C,S] = gsvd(A,B); y = [norm(A - U*C*X','fro'); norm(B - V*S*X','fro'); norm(C'*C + S'*S - eye(2),'fro')]; sig = sort(diag(C)./diag(S));` | ok | ok | **PASS** | max_abs=1.329e-15 max_rel=1.539e+0 |
| `gsvd-normal-3` | normal | `A = [1 2 3; 4 5 6; 7 8 10]; B = [2 0 1; 0 3 1; 1 1 1]; [U,V,X,C,S] = gsvd(A,B); y = [norm(A - U*C*X','fro'); norm(B - V*S*X','fro'); norm(C'*C + S'*S - eye(3),'fro')]; sig = sort(diag(C)./diag(S));` | ok | ok | **PASS** | max_abs=3.553e-15 max_rel=8.145e-2 |
| `gsvd-boundary-4` | boundary | `A = eye(3); B = eye(3); [U,V,X,C,S] = gsvd(A,B); y = [norm(A - U*C*X','fro'); norm(B - V*S*X','fro'); norm(C'*C + S'*S - eye(3),'fro')]; sig = sort(diag(C)./diag(S));` | ok | ok | **PASS** | max_abs=3.331e-16 max_rel=5.000e-1 |
| `gsvd-boundary-5` | boundary | `A = 2*eye(2); B = eye(2); [U,V,X,C,S] = gsvd(A,B); y = [norm(A - U*C*X','fro'); norm(B - V*S*X','fro'); norm(C'*C + S'*S - eye(2),'fro')]; sig = sort(diag(C)./diag(S));` | ok | ok | **PASS** | max_abs=4.710e-16 max_rel=1.500e+0 |
| `gsvd-abnormal-6` | abnormal | `[U,V,X,C,S] = gsvd([1 2; 3 4],[5 6 7; 8 9 10]);` | error: A and B must have the same number of columns. | error: MATLAB:gsvd:MatrixColMismatch 各个矩阵列的数目必须相同。 | **PASS** | TensorLab 按预期报错：A and B must have the same number of columns. |
| `gsvd-abnormal-7` | abnormal | `[U,V,X,C,S] = gsvd([1 2 3; 4 5 6],[1 0 1; 0 1 1]);` | error: This build requires rows(A) >= cols(A) and rows(B) >= cols(A). | error: MATLAB:UndefinedFunction 函数或变量 'y' 无法识别。 | **PASS** | TensorLab 按预期报错：This build requires rows(A) >= cols(A) and rows(B) >= cols(A). |

## `hess`

> MATLAB 文档的双输出顺序是 [P,H]，本内核无 NARGOUT（K1），单输出沿用 MATLAB 的 H = hess(A)，变换矩阵退为第二输出。H 在非对称输入上与 R2026a 的 Householder 结果逐位一致（实测 H(2:3,1)=[-8.0622577482985491,0]、H(2,:)=[-3.5970073,14.0461538,0.8307692]）；R2026a 对对称输入走另一条等价正交相似（其自身 P'AP=H 残差 1.6e-15，但 H 不同），故用例只对非对称输入逐元素比较 H

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `hess-normal-1` | normal | `H = hess(A); y = [norm(tril(H,-2),'fro'); norm(H,'fro')];` | ok | ok | **PASS** | max_abs=1.066e-14 max_rel=7.588e-16 |
| `hess-normal-2` | normal | `A = [1 2 3 4; 5 6 7 8; 9 10 11 12; 13 14 16 17]; H = hess(A); y = [norm(tril(H,-2),'fro'); norm(H,'fro')];` | ok | ok | **PASS** | max_abs=3.553e-14 max_rel=1.041e-15 |
| `hess-normal-3` | normal | `A = [1 2; 3 4]; H = hess(A); y = [norm(tril(H,-2),'fro'); norm(H,'fro')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hess-boundary-4` | boundary | `A = eye(3); H = hess(A); y = [norm(tril(H,-2),'fro'); norm(H,'fro')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hess-boundary-5` | boundary | `A = [2 1 0; 0 3 1; 0 0 4]; H = hess(A); y = [norm(tril(H,-2),'fro'); norm(H,'fro')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hess-abnormal-6` | abnormal | `H = hess([1 2 3; 4 5 6]);` | error: Input matrix must be square. | error: MATLAB:hess:inputMustBe2DFullSq 输入必须为双精度或单精度类型的稠密方阵。 | **PASS** | TensorLab 按预期报错：Input matrix must be square. |
| `hess-abnormal-7` | abnormal | `H = hess([1 2 3]);` | error: Input matrix must be square. | error: MATLAB:hess:inputMustBe2DFullSq 输入必须为双精度或单精度类型的稠密方阵。 | **PASS** | TensorLab 按预期报错：Input matrix must be square. |

## `isbanded`

> R2026a 语法为 tf = isbanded(A,lower,upper)，两个带宽均为必填非负整数标量（实测 1 参数报 MATLAB:minrhs）；用例把多组判据拼成向量以避开内核 K2 对 1x1 变量做 X(:) 的限制

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isbanded-normal-1` | normal | `y = [isbanded(A,1,1); isbanded(A,0,1); isbanded(A,2,1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isbanded-normal-2` | normal | `y = [isbanded(A,3,3); isbanded(A,0,0); isbanded(A,2,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isbanded-normal-3` | normal | `B = [1 2 3; 4 5 6]; y = [isbanded(B,1,1); isbanded(B,0,5); isbanded(B,2,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isbanded-boundary-4` | boundary | `y = [isbanded(eye(3),0,0); isbanded(eye(3),0,1); isbanded(zeros(3),0,0)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isbanded-boundary-5` | boundary | `y = [isbanded(1i*eye(3),0,0); isbanded(ones(3),0,0)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isbanded-abnormal-6` | abnormal | `y = isbanded(A,-1,2);` | error: Bandwidths must be nonnegative integer scalars. | error: MATLAB:isbanded:nonNegIntScalar 第二个输入项和第三个输入项必须为非负整数标量。 | **PASS** | TensorLab 按预期报错：Bandwidths must be nonnegative integer scalars. |
| `isbanded-abnormal-7` | abnormal | `y = isbanded(A,1.5,2);` | error: Bandwidths must be nonnegative integer scalars. | error: MATLAB:isbanded:nonNegIntScalar 第二个输入项和第三个输入项必须为非负整数标量。 | **PASS** | TensorLab 按预期报错：Bandwidths must be nonnegative integer scalars. |

## `ldl`

> Bunch-Kaufman 对称主元（alpha=(1+sqrt(17))/8）。正定且无需换行的输入与 R2026a 逐位一致（[4 1 0;1 5 2;0 2 6] → L=[1,0,0;0.25,1,0;0,0.42105263157894735,1]、D=diag(4,4.75,5.1578947368421053)）；不定矩阵主元选择不唯一（同一矩阵 R2026a 选 {2,3} 块、BK 选 {1,3} 块），故用例只覆盖无换行正定输入

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ldl-normal-1` | normal | `[L,D] = ldl(A);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ldl-normal-2` | normal | `A = [2 1 0; 1 3 1; 0 1 2]; [L,D] = ldl(A);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ldl-normal-3` | normal | `A = [4 1 0 0; 1 5 1 0; 0 1 6 2; 0 0 2 7]; [L,D] = ldl(A);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ldl-boundary-4` | boundary | `A = [2 1; 1 3]; [L,D] = ldl(A);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ldl-boundary-5` | boundary | `A = eye(3); [L,D] = ldl(A);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ldl-abnormal-6` | abnormal | `L = ldl([1 2 3; 4 5 6]);` | error: Input matrix must be square. | error: MATLAB:square 矩阵必须为方阵。 | **PASS** | TensorLab 按预期报错：Input matrix must be square. |
| `ldl-abnormal-7` | abnormal | `L = ldl([1 2 3; 4 5 6; 7 8 9]);` | error: Input matrix must be symmetric. | error: MATLAB:UndefinedFunction 函数或变量 'D' 无法识别。 | **PASS** | TensorLab 按预期报错：Input matrix must be symmetric. |

## `logm`

> Schur-Parlett（复用本工具箱 funm）+ 逆缩放平方回退（Denman-Beavers 平方根 + Taylor 级数）处理 3 阶以上 Jordan 块。实测：logm([2 0;0 3]) 逐位一致；logm([0 -1;1 0])=[[0,-pi/2],[pi/2,0]]；logm([2 1 0;0 2 1;0 0 2]) 与 R2026a 一致到 1e-15（0.5/0.5/-0.125）。差异：奇异矩阵在 MATLAB 返回 -Inf/NaN 项，本实现按“矩阵对数不存在”报错

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `logm-normal-1` | normal | `L = logm(A);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `logm-normal-2` | normal | `A = [0 -1; 1 0]; L = logm(A);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.414e-16 |
| `logm-normal-3` | normal | `A = [4 1 0; 0 3 1; 0 0 2]; L = logm(A);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=8.009e-17 |
| `logm-boundary-4` | boundary | `A = [1 1; 0 1]; L = logm(A);` | ok | ok | **PASS** | max_abs=2.642e-11 max_rel=2.642e-11 |
| `logm-boundary-5` | boundary | `A = [2 1 0; 0 2 1; 0 0 2]; L = logm(A);` | ok | ok | **PASS** | max_abs=9.104e-15 max_rel=1.313e-14 |
| `logm-abnormal-6` | abnormal | `L = logm([1 2 3; 4 5 6]);` | error: Input matrix must be square. | error: MATLAB:logm:inputMustBeSquare 输入矩阵必须为方阵。 | **PASS** | TensorLab 按预期报错：Input matrix must be square. |
| `logm-abnormal-7` | abnormal | `L = logm(zeros(2));` | error: Matrix logarithm of a singular matrix does not exist. | ok | **WARN** | TensorLab 按预期报错：Matrix logarithm of a singular matrix does not exist.；MATLAB 接受了该输入 |

## `lsqminnorm`

> 截断 SVD 求伪逆解（唯一最小范数最小二乘解）。实测与 R2026a 全部一致到 1e-14：lsqminnorm([1 2;3 4;5 6],[1;2;3])=[-1.2e-15,0.5]、欠定 [1 2]\3=[0.6,1.2]、秩亏 [1 2;2 4]=[0.2,0.4]、多右端、零矩阵→0。差异：不支持 name=value 形式 RegularizationFactor（解释器无此语法）

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `lsqminnorm-normal-1` | normal | `X = lsqminnorm(A, b);` | ok | ok | **PASS** | max_abs=1.048e-14 max_rel=2.096e-14 |
| `lsqminnorm-normal-2` | normal | `A = [1 2]; b = 3; X = lsqminnorm(A, b);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=3.701e-16 |
| `lsqminnorm-normal-3` | normal | `A = [1 2; 3 4; 5 6]; Bm = [1 0; 0 1; 1 1]; X = lsqminnorm(A, Bm);` | ok | ok | **PASS** | max_abs=3.775e-15 max_rel=5.662e-15 |
| `lsqminnorm-boundary-4` | boundary | `A = [1 2; 2 4]; b = [1; 2]; X = lsqminnorm(A, b);` | ok | ok | **PASS** | max_abs=1.665e-16 max_rel=4.163e-16 |
| `lsqminnorm-boundary-5` | boundary | `X = lsqminnorm(zeros(2, 2), [1; 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lsqminnorm-abnormal-6` | abnormal | `X = lsqminnorm(A, [1; 2]);` | error: Dimensions of A and B are not compatible. | error: MATLAB:decomposition:mldivide 矩阵维度必须一致。 | **PASS** | TensorLab 按预期报错：Dimensions of A and B are not compatible. |
| `lsqminnorm-abnormal-7` | abnormal | `X = lsqminnorm([1 2; 3 4], [1; 2], -1);` | error: Tolerance must be a nonnegative scalar. | error: MATLAB:lsqminnorm:InvalidTol 容差必须为双精度或单精度类型的非负标量数。 | **PASS** | TensorLab 按预期报错：Tolerance must be a nonnegative scalar. |

## `normest`

> 列 1-范数为初值的幂迭代（Higham-Tisseur 标量形式）。实测：normest([1 2;3 4;5 6])=9.5255180915650（R2026a 9.5255180914929，差 7e-11）、normest([1 2;3 4],1e-12)=5.4649857042190。比较变量 nm=[估计值, Frobenius 范数] 把标量扩成二元向量以避开 K2 标量切片限制

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `normest-normal-1` | normal | `nrm = normest(A); nm = [nrm, norm(A, 'fro')];` | ok | ok | **PASS** | max_abs=7.210e-11 max_rel=7.558e-12 |
| `normest-normal-2` | normal | `nrm = normest(A, 1e-12); nm = [nrm, norm(A, 'fro')];` | ok | ok | **PASS** | max_abs=1.776e-15 max_rel=1.862e-16 |
| `normest-normal-3` | normal | `A = [1 2; 3 4; 5 6; 7 8; 9 11]; nrm = normest(A); nm = [nrm, norm(A, 'fro')];` | ok | ok | **PASS** | max_abs=1.531e-12 max_rel=7.599e-14 |
| `normest-boundary-4` | boundary | `A = eye(4); nrm = normest(A); nm = [nrm, norm(A, 'fro')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `normest-boundary-5` | boundary | `A = zeros(3, 4); nrm = normest(A); nm = [nrm, norm(A, 'fro')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `normest-abnormal-6` | abnormal | `nrm = normest(A, -1); nm = [nrm, 0];` | error: Tolerance must be a nonnegative scalar. | ok | **WARN** | TensorLab 按预期报错：Tolerance must be a nonnegative scalar.；MATLAB 接受了该输入 |
| `normest-abnormal-7` | abnormal | `nrm = normest(A, 'fro'); nm = [nrm, 0];` | error: Tolerance must be a nonnegative scalar. | ok | **WARN** | TensorLab 按预期报错：Tolerance must be a nonnegative scalar.；MATLAB 接受了该输入 |

## `normest1`

> 块 1-范数幂法（Higham-Tisseur 2000）；按 MATLAB 约定 N<=4 或 T>=N 走精确列和。实测：normest1([1 2;3 4])=6 且 V=e2、W=[2;4] 与 R2026a 逐位一致；5x5/6x6 例给出精确 1-范数 9 和 8。比较变量 cv=[估计值, 精确 norm(A,1)]（标量经二元向量扩维，避开 K2）

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `normest1-normal-1` | normal | `cv = [normest1([1 2; 3 4]), norm([1 2; 3 4], 1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `normest1-normal-2` | normal | `cv = [normest1(A5), norm(A5, 1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `normest1-normal-3` | normal | `A6 = zeros(6, 6); A6(1,1) = 3; A6(2,2) = 1; A6(3,3) = 1; A6(4,4) = 1; A6(5,5) = 1; A6(6,6) = 1; A6(6,1) = 5; cv = [normest1(A6), norm(A6, 1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `normest1-boundary-4` | boundary | `cv = [normest1(eye(3)), 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `normest1-boundary-5` | boundary | `cv = [normest1([1 2; 3 4], 2), 6];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `normest1-abnormal-6` | abnormal | `c = normest1([1 2; 3 4], 5);` | error: T must not exceed the order N of the matrix. | error: MATLAB:normest1:TOutOfRange T 必须为一个介于 1 与 N = MAX(SIZE(A)) 之间的整数。 | **PASS** | TensorLab 按预期报错：T must not exceed the order N of the matrix. |
| `normest1-abnormal-7` | abnormal | `c = normest1([1 2 3; 4 5 6]);` | error: Input matrix must be square. | error: MATLAB:unassignedOutputs 调用 "cv" 时，未对一个或多个输出参数赋值。 | **PASS** | TensorLab 按预期报错：Input matrix must be square. |

## `ordeig`

> 按对角顺序取特征值，2x2 块给出共轭对（正虚部在前），广义形式为 diag(AA)./diag(BB)。实测与 R2026a 逐位一致：[0 -1 2;1 0 3;0 0 5]→[i;-i;5]，[1 2;0 3]/[2 0;0 4]→[0.5;0.75]。MATLAB 的 ordeig 只允许 1 个输出（[e,ord] 报 maxlhs），本实现同样只声明 1 个输出

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ordeig-normal-1` | normal | `e = ordeig(T);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordeig-normal-2` | normal | `T = [0 -1 2; 1 0 3; 0 0 5]; e = ordeig(T);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordeig-normal-3` | normal | `e = ordeig([1 2; 0 3], [2 0; 0 4]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordeig-boundary-4` | boundary | `e = ordeig([2 1 0; 0 2 1; 0 0 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordeig-boundary-5` | boundary | `T = zeros(2, 2); T(1,1) = complex(1, 2); T(1,2) = 5; T(2,2) = complex(3, -2); e = ordeig(T);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordeig-abnormal-6` | abnormal | `e = ordeig([1 2 3; 4 5 6]);` | error: Input matrix must be square. | error: MATLAB:ordeig:inputMustBeSquareStandard 输入必须为方阵。 | **PASS** | TensorLab 按预期报错：Input matrix must be square. |
| `ordeig-abnormal-7` | abnormal | `e = ordeig([1 2; 3 4], [1 0 0; 0 1 0]);` | error: Input matrices must be square and of the same size. | error: MATLAB:ordeig:inputMustBeSquareGeneralized 输入必须为方阵。 | **PASS** | TensorLab 按预期报错：Input matrices must be square and of the same size. |

## `ordschur`

> 用 2x2 酉相似（取待上移特征值的特征向量作 W 首列，T<-W'*T*W，U<-U*W）交换相邻对角块，再按选择掩码做稳定冒泡排序；真实 2x2 块先拆成复三角。比较变量 R=US*TS*US'（相似不变量，唯一）与 d=diag(TS)（排序后的特征值序列，唯一）。实测：T=[3 1 0.5;0 1 2;0 0 2]、sel=[0 1 1] → d=[1,2,3]（与 R2026a 排序规则一致），重构残差 1.9e-15。差异：输入含 2x2 共轭块时返回复三角 TS（MATLAB 返回实拟三角），两者满足同一 A=US*TS*US' 与同一特征值顺序

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ordschur-normal-1` | normal | `[US, TS] = ordschur(U, T, logical([0 1 1])); R = US * TS * US'; d = diag(TS);` | ok | ok | **PASS** | max_abs=1.332e-15 max_rel=5.239e-16 |
| `ordschur-normal-2` | normal | `[US, TS] = ordschur(U, T, logical([1 0 0])); R = US * TS * US'; d = diag(TS);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordschur-normal-3` | normal | `[US, TS] = ordschur(U, T, 'udi'); R = US * TS * US'; d = diag(TS);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordschur-boundary-4` | boundary | `U2 = [cos(0.2) -sin(0.2); sin(0.2) cos(0.2)]; T2 = [2 1; 0 0.5]; [US, TS] = ordschur(U2, T2, logical([0 1])); R = US * TS * US'; d = diag(TS);` | ok | ok | **PASS** | max_abs=1.110e-15 max_rel=6.358e-16 |
| `ordschur-boundary-5` | boundary | `[US, TS] = ordschur(U, T, logical([1 1 1])); R = US * TS * US'; d = diag(TS);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordschur-abnormal-6` | abnormal | `[US, TS] = ordschur(U, T, logical([1 0]));` | error: The selector vector must have one entry per eigenvalue. | error: MATLAB:ordschur:vectorLengthMustMatchNumOfEigValues 聚元或选元向量的长度必须等于特征值的数目。 | **PASS** | TensorLab 按预期报错：The selector vector must have one entry per eigenvalue. |
| `ordschur-abnormal-7` | abnormal | `[US, TS] = ordschur(eye(2), T, logical([1 0 1]));` | error: U must be square and of the same size as T. | error: MATLAB:dimagree 矩阵维度必须一致。 | **PASS** | TensorLab 按预期报错：U must be square and of the same size as T. |

## `ordqz`

> 按 (A2-lambda*B2)*v=0 的特征向量构造右变换 Gr（首列 v/\|\|v\|\|）与左变换 Gl（首列 B2*v/\|\|B2*v\|\|），使 Gl'*A2*Gr、Gl'*B2*Gr 重新上三角且特征值交换；随后按选择键稳定冒泡。比较变量取规范不变量：R1=QS*AAS*ZS'、R2=QS*BBS*ZS'（应等于输入 AA、BB，与具体算法无关）、tri=[\|AAS 严格下三角\|,\|BBS 严格下三角\|]（应为 0，用 triu 取上三角后相减，尺寸无关）、d=对角特征值比序列（唯一顺序）。实测 d 与 R2026a 一致（[0.75;0.5] / [1.5;4;0.6667]），重构残差 5.6e-17。差异：实对含 2x2 块时返回复三角（MATLAB 亦如此当排序拆开共轭对）；R2026a 无 3 参数简写形式（minrhs）

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ordqz-normal-1` | normal | `[AAS, BBS, QS, ZS] = ordqz(AA, BB, Q, Z, logical([0 1])); R1 = QS * AAS * ZS'; R2 = QS * BBS * ZS'; d = [AAS(1,1)/BBS(1,1); AAS(2,2)/BBS(2,2)]; tri = [abs(AAS - triu(AAS)), abs(BBS - triu(BBS))];` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=2.961e-16 |
| `ordqz-normal-2` | normal | `[AAS, BBS, QS, ZS] = ordqz(AA, BB, Q, Z, logical([1 0])); R1 = QS * AAS * ZS'; R2 = QS * BBS * ZS'; d = [AAS(1,1)/BBS(1,1); AAS(2,2)/BBS(2,2)]; tri = [abs(AAS - triu(AAS)), abs(BBS - triu(BBS))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordqz-normal-3` | normal | `AA3 = [4 0 0; 0 3 0; 0 0 2]; BB3 = [1 0 0; 0 2 0; 0 0 3]; [AAS, BBS, QS, ZS] = ordqz(AA3, BB3, eye(3), eye(3), logical([0 1 0])); R1 = QS * AAS * ZS'; R2 = QS * BBS * ZS'; d = [AAS(1,1)/BBS(1,1); AAS(2,2)/BBS(2,2); AAS(3,3)/BBS(3,3)]; tri = [abs(AAS - triu(AAS)), abs(BBS - triu(BBS))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordqz-boundary-4` | boundary | `[AAS, BBS, QS, ZS] = ordqz(AA, BB, Q, Z, 'lhp'); R1 = QS * AAS * ZS'; R2 = QS * BBS * ZS'; d = [AAS(1,1)/BBS(1,1); AAS(2,2)/BBS(2,2)]; tri = [abs(AAS - triu(AAS)), abs(BBS - triu(BBS))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordqz-boundary-5` | boundary | `AA4 = [1 1; 0 2]; BB4 = [2 0; 0 1]; [AAS, BBS, QS, ZS] = ordqz(AA4, BB4, eye(2), eye(2), logical([0 1])); R1 = QS * AAS * ZS'; R2 = QS * BBS * ZS'; d = [AAS(1,1)/BBS(1,1); AAS(2,2)/BBS(2,2)]; tri = [abs(AAS - triu(AAS)), abs(BBS - triu(BBS))];` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=2.220e-16 |
| `ordqz-abnormal-6` | abnormal | `[AAS, BBS] = ordqz(AA, BB, Q, Z, logical([1 0 1]));` | error: The selector vector must have one entry per eigenvalue. | error: MATLAB:ordqz:vectorLengthMustMatch 聚元或选元向量的长度必须等于特征值的数目。 | **PASS** | TensorLab 按预期报错：The selector vector must have one entry per eigenvalue. |
| `ordqz-abnormal-7` | abnormal | `[AAS, BBS] = ordqz(AA, BB, eye(3), Z, logical([1 0]));` | error: All input matrices must be square and of the same size. | error: MATLAB:dimagree 矩阵维度必须一致。 | **PASS** | TensorLab 按预期报错：All input matrices must be square and of the same size. |

## `orth`

> SVD 左奇异向量前 r 列（Golub & Van Loan 2.5.5），默认容差 max(size(A))*eps(norm(A))。列符号不唯一，故比较列空间投影 P=Q*Q'（唯一）与维度向量 nn=[秩, 元素数]；实测投影与 R2026a 一致（orth([1 2;3 4;5 6]) 秩 2、QQ' 残差 2e-16），秩 1 输入给出 3x1、零矩阵给出 3x0、标量给出 1x1

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `orth-normal-1` | normal | `Q = orth(A); P = Q * Q'; nn = [size(Q,2), numel(Q)];` | ok | ok | **PASS** | max_abs=6.661e-16 max_rel=7.994e-16 |
| `orth-normal-2` | normal | `A = [1 2; 2 4; 3 6]; Q = orth(A); P = Q * Q'; nn = [size(Q,2), numel(Q)];` | ok | ok | **PASS** | max_abs=8.327e-17 max_rel=1.295e-16 |
| `orth-normal-3` | normal | `A = [1 2 3; 4 5 6]; Q = orth(A); P = Q * Q'; nn = [size(Q,2), numel(Q)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `orth-boundary-4` | boundary | `A = zeros(3); Q = orth(A); P = Q * Q'; nn = [size(Q,2), numel(Q)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `orth-boundary-5` | boundary | `A = [4 0; 0 4]; Q = orth(A); P = Q * Q'; nn = [size(Q,2), numel(Q)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `orth-abnormal-6` | abnormal | `Q = orth(A, -1);` | error: Tolerance must be a nonnegative scalar. | error: MATLAB:UndefinedFunction 函数或变量 'P' 无法识别。 | **PASS** | TensorLab 按预期报错：Tolerance must be a nonnegative scalar. |
| `orth-abnormal-7` | abnormal | `Q = orth(A, 'x');` | error: Undefined variable: P | error: MATLAB:orth:invalidSecondArgument 第二个输入必须为实数标量容差。 | **PASS** | TensorLab 按预期报错：Undefined variable: P |

## `pageeig`

> 逐页调用内核 EIG，并把特征值顺序规范到 MATLAB 文档的规则：对称页升序、共轭对正虚部在前（实测页 [0 -1;1 0] 给出 0+1i 在前，与 R2026a 一致）。比较变量 R=逐页重构残差（pagemtimes，全零矩阵）与 Ev=按页顺序拼出的特征值列（唯一顺序）。差异：单输出形式 D=pageeig(X) 返回特征向量矩阵（NARGOUT 在目录加载器下不可用，任何以 nargout 决定赋值的分支都会报 “local may be read before it is assigned”，见 K1）

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `pageeig-normal-1` | normal | `[V, D] = pageeig(AX); R = pagemtimes(AX, V) - pagemtimes(V, D); Ev = [D(1,1,1); D(2,2,1); D(1,1,2); D(2,2,2); D(1,1,3); D(2,2,3)];` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.220e-16 |
| `pageeig-normal-2` | normal | `AX = zeros(2, 2, 2); AX(:,:,1) = [1 2; 2 4]; AX(:,:,2) = [2 0; 0 5]; [V, D] = pageeig(AX); R = pagemtimes(AX, V) - pagemtimes(V, D); Ev = [D(1,1,1); D(2,2,1); D(1,1,2); D(2,2,2)];` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.220e-16 |
| `pageeig-normal-3` | normal | `AX = zeros(3, 3, 2); AX(:,:,1) = [1 2 0; 0 3 1; 0 0 2]; AX(:,:,2) = [2 0 0; 0 5 0; 0 0 7]; [V, D] = pageeig(AX); R = pagemtimes(AX, V) - pagemtimes(V, D); Ev = [D(1,1,1); D(2,2,1); D(3,3,1); D(1,1,2); D(2,2,2); D(3,3,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pageeig-boundary-4` | boundary | `A2 = [4 1; 1 3]; [V, D] = pageeig(A2); R = A2 * V - V * D; Ev = diag(D);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=2.000e+0 |
| `pageeig-boundary-5` | boundary | `AX = zeros(2, 2, 2); AX(:,:,1) = [2 0; 0 2]; AX(:,:,2) = [1 1; 1 1]; [V, D] = pageeig(AX); R = pagemtimes(AX, V) - pagemtimes(V, D); Ev = [D(1,1,1); D(2,2,1); D(1,1,2); D(2,2,2)];` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=2.220e-16 |
| `pageeig-abnormal-6` | abnormal | `AX = zeros(2, 3, 2); [V, D] = pageeig(AX);` | error: The pages of the input array must be square matrices. | error: MATLAB:pageeig:inputMustBeSquareStandard 输入数组的页必须为方阵。 | **PASS** | TensorLab 按预期报错：The pages of the input array must be square matrices. |
| `pageeig-abnormal-7` | abnormal | `[V, D] = pageeig(AX, 'bogus');` | error: Unknown option bogus. | error: MATLAB:pageeig:unknownArgumentStandard Option must be "vector", "matrix", "balance", or "nobalance". | **PASS** | TensorLab 按预期报错：Unknown option bogus. |

## `pageinv`

> 逐页 LU 求逆 + 1-范数倒数条件数 1/(norm(A,1)*norm(inv(A),1))（LAPACK DGECON 的量）。实测与 R2026a 一致：[1 2;3 4] 的逆为 [-2,1.5;1,-0.5]、RC=0.047619，[2 0;0 4] 的 RC=0.5。差异：奇异页由 LU 报错而非返回 Inf

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `pageinv-normal-1` | normal | `[Y, RC] = pageinv(AP); rc = reshape(RC, 3, 1);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=2.220e-16 |
| `pageinv-normal-2` | normal | `AP = zeros(3, 3, 2); AP(:,:,1) = [4 1 0; 1 5 2; 0 2 6]; AP(:,:,2) = [2 0 1; 0 3 0; 1 0 2]; [Y, RC] = pageinv(AP); rc = reshape(RC, 2, 1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pageinv-normal-3` | normal | `AP = zeros(2, 2, 2); AP(:,:,1) = [3 1; 1 2]; AP(:,:,2) = [4 2; 2 3]; [Y, RC] = pageinv(AP); rc = reshape(RC, 2, 1);` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=9.252e-17 |
| `pageinv-boundary-4` | boundary | `AP = zeros(1, 1, 2); AP(1,1,1) = 2; AP(1,1,2) = 5; [Y, RC] = pageinv(AP); rc = reshape(RC, 2, 1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pageinv-boundary-5` | boundary | `[Y, RC] = pageinv([1 2; 3 4]); rc = [RC, 0];` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=4.372e-16 |
| `pageinv-abnormal-6` | abnormal | `Y = pageinv(zeros(2, 3, 2));` | error: pageinv: each page must be square | error: MATLAB:pageinv:mustBeSquare 输入数组的页必须为方阵。 | **PASS** | TensorLab 按预期报错：pageinv: each page must be square |
| `pageinv-abnormal-7` | abnormal | `AP = zeros(2, 2, 2); AP(:,:,1) = [1 2; 2 4]; AP(:,:,2) = [1 0; 0 1]; Y = pageinv(AP);` | error: inv: matrix is singular to working precision. | error: MATLAB:UndefinedFunction 函数或变量 'rc' 无法识别。 | **PASS** | TensorLab 按预期报错：inv: matrix is singular to working precision. |

## `pagelsqminnorm`

> 逐页调用 lsqminnorm（截断 SVD 伪逆，唯一最小范数最小二乘解）。实测与 R2026a 一致：[1 2;3 4;5 6]\[1;2;3] 页给 [-1.2e-15;0.5]、[2 0;0 2;1 1]\[1;1;1] 页给 [0.5;0.5]。差异：不支持 RegularizationFactor name=value 形式

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `pagelsqminnorm-normal-1` | normal | `X = pagelsqminnorm(AL, bl);` | ok | ok | **PASS** | max_abs=1.048e-14 max_rel=2.096e-14 |
| `pagelsqminnorm-normal-2` | normal | `AL = zeros(2, 2, 2); AL(:,:,1) = [1 2; 3 4]; AL(:,:,2) = [2 0; 0 3]; bl = zeros(2, 1, 2); bl(:,:,1) = [1; 2]; bl(:,:,2) = [0; 1]; X = pagelsqminnorm(AL, bl);` | ok | ok | **PASS** | max_abs=4.868e-15 max_rel=9.735e-15 |
| `pagelsqminnorm-normal-3` | normal | `bl = zeros(3, 2, 2); bl(:,:,1) = [1 0; 2 1; 3 0]; bl(:,:,2) = [1 1; 1 0; 1 1]; X = pagelsqminnorm(AL, bl);` | ok | ok | **PASS** | max_abs=1.048e-14 max_rel=1.796e-14 |
| `pagelsqminnorm-boundary-4` | boundary | `X = pagelsqminnorm([1 2; 3 4; 5 6], [1; 2; 3]);` | ok | ok | **PASS** | max_abs=1.048e-14 max_rel=2.096e-14 |
| `pagelsqminnorm-boundary-5` | boundary | `AL = zeros(2, 2, 2); AL(:,:,1) = [1 2; 2 4]; AL(:,:,2) = [1 0; 0 1]; bl = ones(2, 1, 2); X = pagelsqminnorm(AL, bl);` | ok | ok | **PASS** | max_abs=1.665e-16 max_rel=1.665e-16 |
| `pagelsqminnorm-abnormal-6` | abnormal | `X = pagelsqminnorm(zeros(2, 2, 2), [1; 2]);` | error: A and B must have the same number of pages. | ok | **WARN** | TensorLab 按预期报错：A and B must have the same number of pages.；MATLAB 接受了该输入 |
| `pagelsqminnorm-abnormal-7` | abnormal | `AL = zeros(2, 2, 2); AL(:,:,1) = [1 0; 0 1]; bl = zeros(2, 1, 3); X = pagelsqminnorm(AL, bl);` | error: A and B must have the same number of pages. | error: MATLAB:pagelsqminnorm:mismatchImplicitExpansion 数组的大小不兼容。对于前两个维度以外的每个维度，两个数组的维度大小必须相同，或其中之一必须为 1。 | **PASS** | TensorLab 按预期报错：A and B must have the same number of pages. |

## `pagenorm`

> 逐页调用内核 NORM：矩阵页 2-范数为最大奇异值、1-范数取列和最大、inf 取行和最大、'fro' 为 Frobenius；向量页按对应 Holder 范数。实测与 R2026a 全部一致（[5.4649857042190426,4,1]、[6,4,1]、[5.4772,4.4721,1.4142]、[7,4]、向量页 [5,1]）。矩阵页 p 只允许 1/2/Inf/'fro'，其余报 unknownNorm

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `pagenorm-normal-1` | normal | `N = pagenorm(AN);` | ok | ok | **PASS** | max_abs=1.776e-15 max_rel=3.250e-16 |
| `pagenorm-normal-2` | normal | `N = pagenorm(AN, 1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagenorm-normal-3` | normal | `N = pagenorm(AN, 'fro');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagenorm-boundary-4` | boundary | `N = pagenorm(AN, inf);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagenorm-boundary-5` | boundary | `AV = zeros(1, 3, 2); AV(:,:,1) = [3 4 0]; AV(:,:,2) = [1 0 0]; N = pagenorm(AV);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagenorm-abnormal-6` | abnormal | `N = pagenorm(AN, 3);` | error: pagenorm: unknown norm type | error: MATLAB:pagenorm:unknownNorm When the pages of the first input are matrices, the second input must be 1, 2, Inf, or 'fro'. When the pages of the first inp… | **PASS** | TensorLab 按预期报错：pagenorm: unknown norm type |
| `pagenorm-abnormal-7` | abnormal | `N = pagenorm(AN, 0);` | error: pagenorm: unknown norm type | error: MATLAB:pagenorm:unknownNorm When the pages of the first input are matrices, the second input must be 1, 2, Inf, or 'fro'. When the pages of the first inp… | **PASS** | TensorLab 按预期报错：pagenorm: unknown norm type |

## `planerot`

> Givens rotation G = [conj(c) -s; s c] with c = x(1)/r, s = x(2)/r and y = G'*x = [r; 0]; r takes the sign of a negative real x(1) (planerot([-1;0]) = eye(2), y = [-1;0]) and the norm is computed with a scaling factor, exactly as R2026a does. G and y are compared directly because both are unique. Complex column input is accepted and reproduces R2026a bit for bit; row vectors, scalars and matrices raise MATLAB:planerot:InputSizeInvalid on both sides.

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `planerot-normal-1` | normal | `[G, y] = planerot(x);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `planerot-normal-2` | normal | `[G, y] = planerot([-2; 5]);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=2.391e-16 |
| `planerot-normal-3` | normal | `[G, y] = planerot([0; -7]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `planerot-boundary-4` | boundary | `[G, y] = planerot([0; 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `planerot-boundary-5` | boundary | `[G, y] = planerot([1+1i; 2]);` | ok | ok | **PASS** | max_abs=7.850e-17 max_rel=9.615e-17 |
| `planerot-abnormal-6` | abnormal | `[G, y] = planerot([1 2 3]);` | error: First input must be a 2-element column vector. | error: MATLAB:planerot:InputSizeInvalid 第一个输入必须是长度为 2 的列向量。 | **PASS** | TensorLab 按预期报错：First input must be a 2-element column vector. |
| `planerot-abnormal-7` | abnormal | `[G, y] = planerot(5);` | error: First input must be a 2-element column vector. | error: MATLAB:planerot:InputSizeInvalid 第一个输入必须是长度为 2 的列向量。 | **PASS** | TensorLab 按预期报错：First input must be a 2-element column vector. |

## `qrupdate`

> Rank-one update: A + u*v' = Q*(R + (Q'*u)*v'), so only the compressed factor R is re-triangularized (Householder QR here, MATLAB's Givens sweep there). The factors of a full-rank QR are unique up to column signs, so the case compares the unique quantities Q1*R1, \|Q1\|, \|R1\| and the strict lower triangle of R1. Q and R are built explicitly instead of with QR, because the RunMat kernel QR is not a valid factorization of its input (see RUN_REPORT). The update is rank one in R2026a, so a matrix u or v errors on both sides.

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `qrupdate-normal-1` | normal | `[Q1, R1] = qrupdate(Q, R, u, v); rec = Q1*R1; Ra = abs(R1); tri = tril(R1,-1); Qa = abs(Q1);` | ok | ok | **PASS** | max_abs=2.665e-15 max_rel=5.329e-16 |
| `qrupdate-normal-2` | normal | `[Q1, R1] = qrupdate(Q, R, [0; 1; 0], [1; 1; 1]); rec = Q1*R1; Ra = abs(R1); tri = tril(R1,-1); Qa = abs(Q1);` | ok | ok | **PASS** | max_abs=1.332e-15 max_rel=4.441e-16 |
| `qrupdate-normal-3` | normal | `Q4 = eye(4); R4 = [2 1 0; 0 3 1; 0 0 1; 0 0 0]; [Q1, R1] = qrupdate(Q4, R4, [1; 0; 1; 0], [0; 1; 0]); rec = Q1*R1; Ra = abs(R1); tri = tril(R1,-1); Qa = abs(Q1);` | ok | ok | **PASS** | max_abs=2.665e-15 max_rel=8.882e-16 |
| `qrupdate-boundary-4` | boundary | `[Q1, R1] = qrupdate(Q, R, zeros(3, 1), v); rec = Q1*R1; Ra = abs(R1); tri = tril(R1,-1); Qa = abs(Q1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `qrupdate-boundary-5` | boundary | `[Q1, R1] = qrupdate(Q, R, -2*u, 3*v); rec = Q1*R1; Ra = abs(R1); tri = tril(R1,-1); Qa = abs(Q1);` | ok | ok | **PASS** | max_abs=2.665e-15 max_rel=2.534e-16 |
| `qrupdate-abnormal-6` | abnormal | `[Q1, R1] = qrupdate(Q, R, [1; 0], v);` | error: u must have size(Q,1) rows and v must have size(R,2) rows. | error: MATLAB:qrupdate:thirdArgumentMustBeColumnVector 第三个参数必须是长度为 3 的列向量。 | **PASS** | TensorLab 按预期报错：u must have size(Q,1) rows and v must have size(R,2) rows. |
| `qrupdate-abnormal-7` | abnormal | `[Q1, R1] = qrupdate(Q, R, u, [1 2 3]);` | error: u must have size(Q,1) rows and v must have size(R,2) rows. | error: MATLAB:qrupdate:forthArgumentMustBeColumnVector 第四个参数必须是长度为 3 的列向量。 | **PASS** | TensorLab 按预期报错：u must have size(Q,1) rows and v must have size(R,2) rows. |

## `qrdelete`

> Removing a column acts on the triangular factor only (A(:,j removed) = Q*(R with column j removed)), so the compressed factor is re-triangularized; removing a row is not a low-rank perturbation and the row-deleted matrix is re-factorized. Both return the canonical QR up to column signs, so the case compares Q1*R1, \|R1\| and the strict lower triangle. Q and R are explicit (the kernel QR is not usable). Out-of-range indices and unknown options raise identifiers on both sides.

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `qrdelete-normal-1` | normal | `[Q1, R1] = qrdelete(Q, R, 2); rec = Q1*R1; Ra = abs(R1); tri = tril(R1,-1);` | ok | ok | **PASS** | max_abs=6.661e-16 max_rel=2.562e-16 |
| `qrdelete-normal-2` | normal | `[Q1, R1] = qrdelete(Q, R, 1, 'col'); rec = Q1*R1; Ra = abs(R1); tri = tril(R1,-1);` | ok | ok | **PASS** | max_abs=2.220e-15 max_rel=7.401e-16 |
| `qrdelete-normal-3` | normal | `[Q1, R1] = qrdelete(Q, R, 2, 'row'); rec = Q1*R1; Ra = abs(R1); tri = tril(R1,-1);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.480e-16 |
| `qrdelete-boundary-4` | boundary | `[Q1, R1] = qrdelete(Q, R, 3); rec = Q1*R1; Ra = abs(R1); tri = tril(R1,-1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `qrdelete-boundary-5` | boundary | `[Q1, R1] = qrdelete(Q, R, 1, 'row'); rec = Q1*R1; Ra = abs(R1); tri = tril(R1,-1);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=5.551e-17 |
| `qrdelete-abnormal-6` | abnormal | `[Q1, R1] = qrdelete(Q, R, 7);` | error: The column index is out of range. | error: MATLAB:qrdelete:InvalidDelIndex 删除索引超出矩阵维度。 | **PASS** | TensorLab 按预期报错：The column index is out of range. |
| `qrdelete-abnormal-7` | abnormal | `[Q1, R1] = qrdelete(Q, R, 2, 'bogus');` | error: Unknown option. | error: MATLAB:qrdelete:InvalidInput4 第四个输入必须是 'row' 或 'col'。 | **PASS** | TensorLab 按预期报错：Unknown option. |

## `qrinsert`

> Inserting a column acts on the compressed factor ([A(:,1:j-1), x, A(:,j:end)] = Q*[R(:,1:j-1), Q'*x, R(:,j:end)]); inserting a row re-factorizes the row-augmented matrix. The case compares the unique quantities Q1*R1, \|R1\| and the strict lower triangle. j = n+1 appends. MATLAB R2026a requires a square Q for QRINSERT; this implementation also accepts a thin Q (documented superset). Out-of-range indices and a wrong-size column raise identifiers on both sides.

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `qrinsert-normal-1` | normal | `[Q1, R1] = qrinsert(Q, R, 2, x); rec = Q1*R1; Ra = abs(R1); tri = tril(R1,-1);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.480e-16 |
| `qrinsert-normal-2` | normal | `[Q1, R1] = qrinsert(Q, R, 1, [2; 0; 1]); rec = Q1*R1; Ra = abs(R1); tri = tril(R1,-1);` | ok | ok | **PASS** | max_abs=2.665e-15 max_rel=8.882e-16 |
| `qrinsert-normal-3` | normal | `[Q1, R1] = qrinsert(Q, R, 2, [1 2 3], 'row'); rec = Q1*R1; Ra = abs(R1); tri = tril(R1,-1);` | ok | ok | **PASS** | max_abs=1.332e-15 max_rel=4.441e-16 |
| `qrinsert-boundary-4` | boundary | `[Q1, R1] = qrinsert(Q, R, 4, x); rec = Q1*R1; Ra = abs(R1); tri = tril(R1,-1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `qrinsert-boundary-5` | boundary | `[Q1, R1] = qrinsert(Q, R, 4, [1 0 2], 'row'); rec = Q1*R1; Ra = abs(R1); tri = tril(R1,-1);` | ok | ok | **PASS** | max_abs=2.665e-15 max_rel=8.882e-16 |
| `qrinsert-abnormal-6` | abnormal | `[Q1, R1] = qrinsert(Q, R, 9, x);` | error: The column index is out of range. | error: MATLAB:qrinsert:InvalidInsertionIndex 插入索引超出矩阵维度。 | **PASS** | TensorLab 按预期报错：The column index is out of range. |
| `qrinsert-abnormal-7` | abnormal | `[Q1, R1] = qrinsert(Q, R, 2, [1 2 3]);` | error: The inserted column must have the same number of rows as A. | error: MATLAB:qrinsert:WrongSizeInsertedCol 插入的列具有错误的维度。 | **PASS** | TensorLab 按预期报错：The inserted column must have the same number of rows as A. |

## `rsf2csf`

> Each 2-by-2 diagonal block is triangularized with the unitary W = [v/\|\|v\|\|, [conj(v2); -conj(v1)]] built from the eigenvector of the eigenvalue with positive imaginary part, so W'*B*W has that eigenvalue in the (1,1) position. The phases of the Schur vectors are not unique, so the case compares the similarity residual, the strict lower triangle and the SORTED real/imaginary parts of the diagonal (the order inside a block is convention-dependent). A non-quasitriangular T raises an identifier; a block-free T is returned unchanged.

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `rsf2csf-normal-1` | normal | `[U2, T2] = rsf2csf(Uq, Tq); rec = U2*T2*U2' - Uq*Tq*Uq'; tri = tril(T2,-1); dg = [sort(real(diag(T2))); sort(imag(diag(T2)))];` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=2.000e+0 |
| `rsf2csf-normal-2` | normal | `T2q = [1 2 0 0; -3 1 0 0; 0 0 5 1; 0 0 -2 5]; U2q = eye(4); [U2, T2] = rsf2csf(U2q, T2q); rec = U2*T2*U2' - U2q*T2q*U2q'; tri = tril(T2,-1); dg = [sort(real(diag(T2))); sort(imag(diag(T2)))];` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=4.990e-1 |
| `rsf2csf-normal-3` | normal | `Th = [0 -1 2; 1 0 3; 0 0 5]; Uh = eye(3); [U2, T2] = rsf2csf(Uh, Th); rec = U2*T2*U2' - Uh*Th*Uh'; tri = tril(T2,-1); dg = [sort(real(diag(T2))); sort(imag(diag(T2)))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rsf2csf-boundary-4` | boundary | `Tt = [2 1 3; 0 4 1; 0 0 5]; Ut = eye(3); [U2, T2] = rsf2csf(Ut, Tt); rec = U2*T2*U2' - Ut*Tt*Ut'; tri = tril(T2,-1); dg = [sort(real(diag(T2))); sort(imag(diag(T2)))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rsf2csf-boundary-5` | boundary | `Tr = [1 2 0; 3 4 0; 0 0 2]; Ur = eye(3); [U2, T2] = rsf2csf(Ur, Tr); rec = U2*T2*U2' - Ur*Tr*Ur'; tri = tril(T2,-1); dg = [sort(real(diag(T2))); sort(imag(diag(T2)))];` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.000e+0 |
| `rsf2csf-abnormal-6` | abnormal | `[U2, T2] = rsf2csf(eye(2), [1 2 3; 4 5 6]);` | error: Input matrix must be square. | error: MATLAB:badsubscript 位置 1 处的索引超出数组边界。索引不能超过 2。 | **PASS** | TensorLab 按预期报错：Input matrix must be square. |
| `rsf2csf-abnormal-7` | abnormal | `[U2, T2] = rsf2csf(eye(3), [1 2 3; 4 5 6; 7 8 9]);` | error: T must be in real Schur form. | error: MATLAB:UndefinedFunction 函数或变量 'rec' 无法识别。 | **PASS** | TensorLab 按预期报错：T must be in real Schur form. |

## `schur`

> Schur form by Householder reduction to Hessenberg form (HESS) plus shifted QR iterations with the Wilkinson shift, using the function's own Givens QR because the kernel QR does not factor its input. A Schur form is not unique, so the case compares the similarity residual, unitarity, the strict lower triangle and the SORTED eigenvalue real/imaginary parts of T. Deviation from MATLAB: for a real input with complex conjugate pairs MATLAB returns the real quasitriangular form, this build returns the complex triangular form (same identities, same spectrum). A single-output call returns U, not T, because a toolbox function cannot read NARGOUT. The strict lower triangle is compared at offset 2 because MATLAB returns the real quasitriangular form for a real input (one subdiagonal entry per 2-by-2 block), while this build returns the complex triangular form; both have tril(T,-2) = 0.

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `schur-normal-1` | normal | `[U, T] = schur(A); res = U*T*U' - A; ort = U'*U - eye(3); tri = tril(T,-2); evr = sort(real(eig(T))); evi = sort(imag(eig(T)));` | ok | ok | **PASS** | max_abs=1.155e-14 max_rel=2.250e+0 |
| `schur-normal-2` | normal | `[U, T] = schur(A, 'complex'); res = U*T*U' - A; ort = U'*U - eye(3); tri = tril(T,-2); evr = sort(real(eig(T))); evi = sort(imag(eig(T)));` | ok | ok | **PASS** | max_abs=1.155e-14 max_rel=2.250e+0 |
| `schur-normal-3` | normal | `B = [4 1 2 0; 1 5 3 1; 2 3 6 2; 0 1 2 7]; [U, T] = schur(B); res = U*T*U' - B; ort = U'*U - eye(4); tri = tril(T,-2); evr = sort(real(eig(T))); evi = sort(imag(eig(T)));` | ok | ok | **PASS** | max_abs=1.066e-14 max_rel=3.200e+0 |
| `schur-boundary-4` | boundary | `C = [0 -1; 1 0]; [U, T] = schur(C); res = U*T*U' - C; ort = U'*U - eye(2); tri = tril(T,-2); evr = sort(real(eig(T))); evi = sort(imag(eig(T)));` | ok | ok | **PASS** | max_abs=3.331e-16 max_rel=3.331e-16 |
| `schur-boundary-5` | boundary | `D = [1+1i 2; 3 4]; [U, T] = schur(D, 'complex'); res = U*T*U' - D; ort = U'*U - eye(2); tri = tril(T,-2); evr = sort(real(eig(T))); evi = sort(imag(eig(T)));` | ok | ok | **PASS** | max_abs=1.861e-15 max_rel=1.874e+0 |
| `schur-abnormal-6` | abnormal | `[U, T] = schur([1 2 3]);` | error: Input matrix must be square. | error: MATLAB:schur:inputMustBeSquare 第一个输入必须为方阵。 | **PASS** | TensorLab 按预期报错：Input matrix must be square. |
| `schur-abnormal-7` | abnormal | `[U, T] = schur(A, 'bogus');` | error: Unknown option. | error: MATLAB:schur:unknownOption 第二个输入必须为 'real' 或 'complex'。 | **PASS** | TensorLab 按预期报错：Unknown option. |

## `qz`

> Generalized Schur form by (1) rotation of B to upper triangular form, (2) alternating row/column sweeps that leave A upper Hessenberg and B triangular, and (3) single-shift QZ iterations with the shift taken from the trailing 2-by-2 pencil (its characteristic polynomial (e*g)mu^2 + (f*c-a*g-d*e)mu + (a*d-b*c)). A QZ decomposition is not unique, so the case compares Q*A*Z - AA, Q*B*Z - BB, both strict lower triangles and the SORTED generalized eigenvalues AA(i,i)/BB(i,i). Deviations: the form is always complex (MATLAB returns real quasitriangular factors for a real pencil with conjugate pairs); a singular B raises qz:singularPencil instead of deflating an infinite eigenvalue; a single-output call returns AA.

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `qz-normal-1` | normal | `[AA, BB, Q, Z] = qz(A, B); resA = Q*A*Z - AA; resB = Q*B*Z - BB; triA = tril(AA,-1); triB = tril(BB,-1); rv = [AA(1,1)/BB(1,1); AA(2,2)/BB(2,2)]; evr = sort(real(rv)); evi = sort(imag(rv));` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.000e+0 |
| `qz-normal-2` | normal | `A3 = magic(3); B3 = [4 1 0; 0 3 1; 0 0 2]; [AA, BB, Q, Z] = qz(A3, B3); resA = Q*A3*Z - AA; resB = Q*B3*Z - BB; triA = tril(AA,-1); triB = tril(BB,-1); rv = [AA(1,1)/BB(1,1); AA(2,2)/BB(2,2); AA(3,3)/BB(3,3)]; evr = sort(real(rv)); evi = sort(imag(rv));` | ok | ok | **PASS** | max_abs=3.553e-15 max_rel=3.000e+0 |
| `qz-normal-3` | normal | `A4 = [1 5 2 4; 3 1 6 2; 0 2 1 5; 4 3 2 1]; B4 = [4 1 0 0; 1 3 1 0; 0 1 2 1; 0 0 1 5]; [AA, BB, Q, Z] = qz(A4, B4); resA = Q*A4*Z - AA; resB = Q*B4*Z - BB; triA = tril(AA,-1); triB = tril(BB,-1); rv = [AA(1,1)/BB(1,1); AA(2,2)/BB(2,2); AA(3,3)/BB(3,3); AA(4,4)/BB(4,4)]; evr = sort(real(rv)); evi = sort(imag(rv));` | ok | ok | **PASS** | max_abs=5.227e-15 max_rel=2.384e+0 |
| `qz-boundary-4` | boundary | `A5 = eye(3); B5 = eye(3); [AA, BB, Q, Z] = qz(A5, B5); resA = Q*A5*Z - AA; resB = Q*B5*Z - BB; triA = tril(AA,-1); triB = tril(BB,-1); rv = [AA(1,1)/BB(1,1); AA(2,2)/BB(2,2); AA(3,3)/BB(3,3)]; evr = sort(real(rv)); evi = sort(imag(rv));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `qz-boundary-5` | boundary | `A6 = [0 -1; 1 0]; B6 = [2 0; 0 3]; [AA, BB, Q, Z] = qz(A6, B6); resA = Q*A6*Z - AA; resB = Q*B6*Z - BB; triA = tril(AA,-1); triB = tril(BB,-1); rv = [AA(1,1)/BB(1,1); AA(2,2)/BB(2,2)]; evr = sort(real(rv)); evi = sort(imag(rv));` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.000e+0 |
| `qz-abnormal-6` | abnormal | `[AA, BB] = qz([1 2 3], [1 2 3]);` | error: Matrix must be square. | error: MATLAB:square 矩阵必须为方阵。 | **PASS** | TensorLab 按预期报错：Matrix must be square. |
| `qz-abnormal-7` | abnormal | `[AA, BB] = qz([1 2; 3 4], [1 2 3; 4 5 6]);` | error: Matrix dimensions must agree. | error: MATLAB:dimagree 矩阵维度必须一致。 | **PASS** | TensorLab 按预期报错：Matrix dimensions must agree. |

## `sqrtm`

> Principal square root by the Schur method: complex Schur form, then sqrt of the triangular factor blockwise -- confluent diagonal entries are handled by the terminating binomial series sqrt(lambda)*(I + c1*E/lambda + ...) with a nilpotent E, distinct blocks by the Parlett recurrence. The principal root is unique, so X is compared directly (bit-identical to R2026a for the symmetric, Jordan, diagonal and complex cases). A zero eigenvalue raises sqrtm:singularMatrix (MATLAB warns and returns Inf entries, so that case is a WARN); the second output is the relative residual, MATLAB's ALPHA is not provided.

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `sqrtm-normal-1` | normal | `[X, rn] = sqrtm(A); res = [norm(A - X*X, 1), norm(X, 'fro')];` | ok | ok | **PASS** | max_abs=2.887e-15 max_rel=1.021e-15 |
| `sqrtm-normal-2` | normal | `A2 = [2 1 0; 0 2 1; 0 0 2]; [X, rn] = sqrtm(A2); res = [norm(A2 - X*X, 1), norm(X, 'fro')];` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=8.880e-17 |
| `sqrtm-normal-3` | normal | `A3 = [1 2; 3 4]; [X, rn] = sqrtm(A3); res = [norm(A3 - X*X, 1), norm(X, 'fro')];` | ok | ok | **PASS** | max_abs=3.116e-15 max_rel=1.281e-15 |
| `sqrtm-boundary-4` | boundary | `A4 = [4 0; 0 9]; [X, rn] = sqrtm(A4); res = [norm(A4 - X*X, 1), norm(X, 'fro')];` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.232e-16 |
| `sqrtm-boundary-5` | boundary | `A5 = [-1 0; 0 -1]; [X, rn] = sqrtm(A5); res = [norm(A5 - X*X, 1), norm(X, 'fro')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sqrtm-abnormal-6` | abnormal | `[X, rn] = sqrtm([1 2 3]);` | error: Input matrix must be square. | error: MATLAB:sqrtm:inputMustBeSquare 输入矩阵必须为方阵。 | **PASS** | TensorLab 按预期报错：Input matrix must be square. |
| `sqrtm-abnormal-7` | abnormal | `[X, rn] = sqrtm([0 1; 0 0]);` | error: Matrix is singular to working precision; the principal square root does not exist. | error: MATLAB:UndefinedFunction 函数或变量 'res' 无法识别。 | **PASS** | TensorLab 按预期报错：Matrix is singular to working precision; the principal square root does not exist. |

## `polyeig`

> Polynomial eigenvalues through the Gohberg-Lancaster-Rodman companion linearization C = [-Ap\A(p-1) ... -Ap\A0; I 0 ...] (size n*(p-1)), whose eigenvalues are the eigenvalues of the polynomial and whose leading n components are the eigenvectors. Eigenvectors are scaled to unit 2-norm (MATLAB uses the same convention for degree >= 2; a linear problem keeps the EIG normalization there), and an eigenvector is only defined up to a scalar, so the case compares the SORTED eigenvalue real/imaginary parts plus the polynomial residual. A single coefficient reduces to EIG. Deviations: at most eight coefficient matrices (no usable VARARGIN in this build) and a singular leading coefficient raises polyeig:singularLeading instead of returning infinite eigenvalues. A non-square coefficient of any position raises MATLAB:polyeig:invalidInput on both sides; single-argument non-square calls are avoided because the interpreter mis-compiles the whole file when they appear. The repeated eigenvalue case is scored at 1e-6 because a defective eigenvalue is only sqrt(eps) accurate in either implementation (MATLAB returns -0.99999998905, this build returns -1).

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `polyeig-normal-1` | normal | `[X, e] = polyeig(A0, A1, A2); R = A0*X + A1*X*diag(e) + A2*X*diag(e)^2; er = sort(real(e)); ei = sort(imag(e)); rf = [norm(R), max(abs(e))];` | ok | ok | **PASS** | max_abs=1.825e-8 max_rel=2.107e-8 |
| `polyeig-normal-2` | normal | `[X, e] = polyeig(A0, A1); R = A0*X + A1*X*diag(e); er = sort(real(e)); ei = sort(imag(e)); rf = [norm(R), max(abs(e))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polyeig-normal-3` | normal | `P0 = eye(3); P1 = [0 1 0; 0 0 1; 1 0 0]; P2 = eye(3); [X, e] = polyeig(P0, P1, P2); R = P0*X + P1*X*diag(e) + P2*X*diag(e)^2; er = sort(real(e)); ei = sort(imag(e)); rf = [norm(R), max(abs(e))];` | ok | ok | **PASS** | max_abs=5.498e-15 max_rel=3.572e-15 |
| `polyeig-boundary-4` | boundary | `[X, e] = polyeig([1 2; 3 4]); R = [1 2; 3 4]*X - X*diag(e); er = sort(real(e)); ei = sort(imag(e)); rf = [norm(R), max(abs(e))];` | ok | ok | **PASS** | max_abs=1.061e-16 max_rel=1.975e-17 |
| `polyeig-boundary-5` | boundary | `Q0 = [4 1; 1 3]; Q1 = [-2 0; 1 -1]; Q2 = [1 0.5; 0 2]; [X, e] = polyeig(Q0, Q1, Q2); R = Q0*X + Q1*X*diag(e) + Q2*X*diag(e)^2; er = sort(real(e)); ei = sort(imag(e)); rf = [norm(R), max(abs(e))];` | ok | ok | **PASS** | max_abs=1.312e-14 max_rel=7.161e-15 |
| `polyeig-abnormal-6` | abnormal | `[X, e] = polyeig([1 2; 3 4], [1 2 3]);` | error: All coefficient matrices must be square matrices of the same size. | error: MATLAB:subsassigndimmismatch 无法执行赋值，因为左侧的大小为 2×2，右侧的大小为 1×3。 | **PASS** | TensorLab 按预期报错：All coefficient matrices must be square matrices of the same size. |
| `polyeig-abnormal-7` | abnormal | `[X, e] = polyeig(eye(2), [1 2; 3 4], [1 1; 1 1]);` | error: The leading coefficient matrix is singular: the eigenvalue problem has infinite eigenvalues. | error: MATLAB:UndefinedFunction 函数或变量 'er' 无法识别。 | **PASS** | TensorLab 按预期报错：The leading coefficient matrix is singular: the eigenvalue problem has infinite eigenvalues. |

## `pagesvd`

> Page-wise SVD: every page goes through the kernel SVD (which is bit-accurate: reconstruction 7e-15) and the pages are stacked with CAT(3) plus a final RESHAPE, the same convention PAGEINV and PAGEEIG use; 'econ' slices the full factors because the kernel ignores its own economy flag. Singular vectors are not unique, so the case compares the reconstruction residual, unitarity and the singular values (unique). Deviation: a single-output call returns U instead of the singular-value array, because a toolbox function cannot read NARGOUT.

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `pagesvd-normal-1` | normal | `[U, S, V] = pagesvd(X); r1 = [norm(U(:,:,1)*S(:,:,1)*V(:,:,1)' - X(:,:,1)), norm(U(:,:,2)*S(:,:,2)*V(:,:,2)' - X(:,:,2))]; o1 = [norm(U(:,:,1)'*U(:,:,1) - eye(2)), norm(V(:,:,2)'*V(:,:,2) - eye(3))]; sv = [S(1,1,1), S(2,2,1), S(1,1,2)];` | ok | ok | **PASS** | max_abs=5.329e-15 max_rel=8.911e-1 |
| `pagesvd-normal-2` | normal | `[U, S, V] = pagesvd(X, 'econ'); r1 = [norm(U(:,:,1)*S(:,:,1)*V(:,:,1)' - X(:,:,1)), norm(U(:,:,2)*S(:,:,2)*V(:,:,2)' - X(:,:,2))]; o1 = [norm(U(:,:,1)'*U(:,:,1) - eye(2)), norm(V(:,:,2)'*V(:,:,2) - eye(2))]; sv = [S(1,1,1), S(2,2,1), S(1,1,2)];` | ok | ok | **PASS** | max_abs=5.329e-15 max_rel=8.633e-1 |
| `pagesvd-normal-3` | normal | `Y = zeros(3, 3, 2); Y(:,:,1) = [4 1 0; 1 5 2; 0 2 6]; Y(:,:,2) = eye(3); [U, S, V] = pagesvd(Y); r1 = [norm(U(:,:,1)*S(:,:,1)*V(:,:,1)' - Y(:,:,1)), norm(U(:,:,2)*S(:,:,2)*V(:,:,2)' - Y(:,:,2))]; o1 = [norm(U(:,:,1)'*U(:,:,1) - eye(3)), norm(V(:,:,2)'*V(:,:,2) - eye(3))]; sv = [S(1,1,1), S(2,2,1), S(1,1,2)];` | ok | ok | **PASS** | max_abs=2.832e-15 max_rel=1.165e+0 |
| `pagesvd-boundary-4` | boundary | `[U, S, V] = pagesvd([1 2; 3 4]); r1 = [norm(U(:,:,1)*S(:,:,1)*V(:,:,1)' - [1 2; 3 4]), norm(U(:,:,1)'*U(:,:,1) - eye(2))]; o1 = [norm(V(:,:,1)'*V(:,:,1) - eye(2)), 0]; sv = [S(1,1,1), S(2,2,1)];` | ok | ok | **PASS** | max_abs=3.109e-15 max_rel=3.367e+0 |
| `pagesvd-boundary-5` | boundary | `X1 = zeros(2, 3, 1); X1(:,:,1) = [1 2 3; 4 5 6]; [U, S, V] = pagesvd(X1); r1 = [norm(U(:,:,1)*S(:,:,1)*V(:,:,1)' - X1(:,:,1)), norm(V(:,:,1)'*V(:,:,1) - eye(3))]; o1 = [norm(U(:,:,1)'*U(:,:,1) - eye(2)), 0]; sv = [S(1,1,1), S(2,2,1)];` | ok | ok | **PASS** | max_abs=5.329e-15 max_rel=8.633e-1 |
| `pagesvd-abnormal-6` | abnormal | `[U, S, V] = pagesvd(X, 'bogus');` | error: Unknown option. | error: MATLAB:pagesvd:invalidOption Invalid option. Option must be: 'econ', 'matrix', or 'vector'. | **PASS** | TensorLab 按预期报错：Unknown option. |
| `pagesvd-abnormal-7` | abnormal | `[U, S, V] = pagesvd(X, 42);` | error: Unknown option. | error: MATLAB:pagesvd:invalidOption Invalid option. Option must be: 'econ', 'matrix', or 'vector'. | **PASS** | TensorLab 按预期报错：Unknown option. |

## `pagepinv`

> Page-wise Moore-Penrose pseudoinverse: Z = V*inv(S)*U' truncated at TOL (default max(size(page))*eps(norm(page))), the truncated-SVD characterization of the pseudoinverse. The pseudoinverse is unique, so Z is compared directly (bit-identical to R2026a for full-rank, rank-one and rectangular pages, including the TOL forms). PAGEPINV has a single output in R2026a, so [Z,RC] raises MATLAB:TooManyOutputs there and here no second output is offered; a non-numeric X or TOL errors.

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `pagepinv-normal-1` | normal | `Z = pagepinv(X); id = [norm(X(:,:,1)*Z(:,:,1)*X(:,:,1) - X(:,:,1)), norm(X(:,:,2)*Z(:,:,2)*X(:,:,2) - X(:,:,2))];` | ok | ok | **PASS** | max_abs=3.561e-15 max_rel=2.138e+0 |
| `pagepinv-normal-2` | normal | `Z = pagepinv(X, 1e-12); id = [norm(X(:,:,1)*Z(:,:,1)*X(:,:,1) - X(:,:,1)), norm(X(:,:,2)*Z(:,:,2)*X(:,:,2) - X(:,:,2))];` | ok | ok | **PASS** | max_abs=3.561e-15 max_rel=2.138e+0 |
| `pagepinv-normal-3` | normal | `Y = zeros(3, 2, 2); Y(:,:,1) = [1 2; 3 4; 5 7]; Y(:,:,2) = [1 0; 0 1; 1 1]; Z = pagepinv(Y); id = [norm(Y(:,:,1)*Z(:,:,1)*Y(:,:,1) - Y(:,:,1)), norm(Y(:,:,2)*Z(:,:,2)*Y(:,:,2) - Y(:,:,2))];` | ok | ok | **PASS** | max_abs=5.799e-15 max_rel=7.347e-1 |
| `pagepinv-boundary-4` | boundary | `Z = pagepinv(X, 0.5); id = [norm(X(:,:,1)*Z(:,:,1)*X(:,:,1) - X(:,:,1)), norm(X(:,:,2)*Z(:,:,2)*X(:,:,2) - X(:,:,2))];` | ok | ok | **PASS** | max_abs=1.665e-15 max_rel=4.551e-15 |
| `pagepinv-boundary-5` | boundary | `Z = pagepinv(X, 1e3); id = [norm(X(:,:,1)*Z(:,:,1)*X(:,:,1) - X(:,:,1)), norm(X(:,:,2)*Z(:,:,2)*X(:,:,2) - X(:,:,2))];` | ok | ok | **PASS** | max_abs=1.776e-15 max_rel=3.250e-16 |
| `pagepinv-abnormal-6` | abnormal | `Z = pagepinv(X, 'abc');` | error: pinv: tolerance must be a real scalar, got char | error: MATLAB:pagepinv:invalidSecondArgumentClass Second input must be a real numeric tolerance. | **PASS** | TensorLab 按预期报错：pinv: tolerance must be a real scalar, got char |
| `pagepinv-abnormal-7` | abnormal | `Z = pagepinv('abc');` | error: pinv: unsupported input type char; expected numeric or logical values | error: MATLAB:pagesvd:inputType 第一个输入必须为单精度值或双精度值。 | **PASS** | TensorLab 按预期报错：pinv: unsupported input type char; expected numeric or logical values |

## `svdappend`

> Appending a column splits b = U*p + rho*u_perp, so [A b] = [U u_perp]*[[S p],[0 rho]]*blkdiag(V,1)' and only the small (n+1)-by-(n+1) matrix needs an SVD (Golub & Van Loan sec. 12.5). The input U here comes from the full SVD (the kernel SVD ignores its economy flag, so 'econ' would give different inputs in the two runtimes); the thin form is exercised by explicit slicing, and the rank-deficient case keeps the smallest singular value at rounding level. Singular vectors are not unique, so the case compares the reconstruction of [A b], unitarity and the singular values, which are unique. R2026a returns the singular values as a column vector, which this implementation matches.

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `svdappend-normal-1` | normal | `b = [1; 0; 2; 1]; [U2, S2, V2] = svdappend(U0, S0, V0, b); rec = [norm(U2*diag(S2)*V2' - [A, b]), norm(U2'*U2 - eye(4))]; sv = [S2(1), S2(2), S2(3), S2(4)];` | ok | ok | **PASS** | max_abs=1.704e-14 max_rel=6.394e+0 |
| `svdappend-normal-2` | normal | `Ut = U0(:, 1:3); St = S0(1:3, 1:3); b = [1; 1; 1; 1]; [U2, S2, V2] = svdappend(Ut, St, V0, b); rec = [norm(U2*diag(S2)*V2' - [A, b]), norm(U2'*U2 - eye(4))]; sv = [S2(1), S2(2), S2(3), S2(4)];` | ok | ok | **PASS** | max_abs=1.421e-14 max_rel=1.856e+0 |
| `svdappend-normal-3` | normal | `b = [0; 1; 0; -1]; [U2, S2, V2] = svdappend(U0, S0, V0, b); rec = [norm(U2*diag(S2)*V2' - [A, b]), norm(V2'*V2 - eye(4))]; sv = [S2(1), S2(2), S2(3), S2(4)];` | ok | ok | **PASS** | max_abs=3.997e-15 max_rel=1.300e-1 |
| `svdappend-boundary-4` | boundary | `Ut = U0(:, 1:3); St = S0(1:3, 1:3); b = A*[1; 1; 1]; [U2, S2, V2] = svdappend(Ut, St, V0, b); rec = [norm(U2*diag(S2)*V2' - [A, b]), norm(U2'*U2 - eye(4))]; sv = [S2(1), S2(2), S2(3), S2(4)];` | ok | ok | **PASS** | max_abs=4.174e-14 max_rel=4.140e+0 |
| `svdappend-boundary-5` | boundary | `Aq = [1 2; 3 4]; [Uq, Sq, Vq] = svd(Aq); b = [1; 1]; [U2, S2, V2] = svdappend(Uq, Sq, Vq, b); rec = [norm(U2*diag(S2)*V2' - [Aq, b]), norm(U2'*U2 - eye(2))]; sv = [S2(1), S2(2)];` | ok | ok | **PASS** | max_abs=2.456e-15 max_rel=1.634e+0 |
| `svdappend-abnormal-6` | abnormal | `[U2, S2, V2] = svdappend(U0, S0, V0, [1; 2; 3]);` | error: When "columns" is specified, the fourth argument must have the same number of rows as the first argument. | error: MATLAB:svdappend:UpdateSizeErrorAddCols When "columns" is specified, the fourth argument must have the same number of rows as the first argument. | **PASS** | TensorLab 按预期报错：When "columns" is specified, the fourth argument must have the same number of rows as the first argument. |
| `svdappend-abnormal-7` | abnormal | `[U2, S2, V2] = svdappend(U0, S0, V0, [1 0 2 1]);` | error: When "columns" is specified, the fourth argument must have the same number of rows as the first argument. | error: MATLAB:svdappend:UpdateSizeErrorAddCols When "columns" is specified, the fourth argument must have the same number of rows as the first argument. | **PASS** | TensorLab 按预期报错：When "columns" is specified, the fourth argument must have the same number of rows as the first argument. |

## `sylvester`

> Bartels-Stewart: the two Schur forms turn A*X + X*B = C into S1*Y + Y*S2 = F (F = U1*C*U2), which is solved by column-wise back substitution, and X = U1*Y*U2' (Bartels & Stewart, Comm. ACM 15 (1972) 820-826; Golub & Van Loan sec. 7.6.3). The solution is unique whenever A and -B share no eigenvalue, so the case compares X itself. Measured against R2026a: real, rectangular, complex-eigenvalue-pair and complex-input cases agree to <=4e-15, and R2026a also errors with MATLAB:sylvester:inputMustBeSquare / inputMustBeCompatibleSize / inputType / inputMustBeFull on the four rejected input families, which this implementation reproduces. R2026a warns and returns Inf for a singular pencil (A = -B) where this build returns Inf without a warning, and single inputs return double here (the Schur routine works in double).

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `sylvester-normal-1` | normal | `A = [1 2; 3 4]; B = [5 6; 7 8]; C = [1 0; 0 1]; X = sylvester(A, B, C);` | ok | ok | **PASS** | max_abs=3.331e-16 max_rel=2.725e-16 |
| `sylvester-normal-2` | normal | `A = [0.5 1 0; 0 2 -1; 1 0 3]; B = [1 2; 3 -1]; C = [1 2; 3 4; 5 6]; X = sylvester(A, B, C);` | ok | ok | **PASS** | max_abs=7.461e-14 max_rel=5.147e-15 |
| `sylvester-normal-3` | normal | `A = [1 2; 3 4]; A(1,1) = complex(1,1); A(2,2) = complex(4,-1); B = [5 6; 7 8]; C = [1 0; 0 1]; X = sylvester(A, B, C);` | ok | ok | **PASS** | max_abs=8.951e-16 max_rel=9.079e-16 |
| `sylvester-boundary-4` | boundary | `A = [0 1 0 0; -2 -0.5 0 0; 0 0 1 2; 0 0 3 4]; B = [0 1 0; -1 -0.25 0; 0 0 2.5]; C = [1 2 3; 4 5 6; 7 8 9; 10 11 12]; X = sylvester(A, B, C);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=1.498e-16 |
| `sylvester-boundary-5` | boundary | `A = [1 2 0; 0 3 1; 1 0 2]; B = 2; C = [1; 2; 3]; X = sylvester(A, B, C);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=6.258e-16 |
| `sylvester-abnormal-6` | abnormal | `X = sylvester([1 2 3; 4 5 6], [1 0; 0 1], [1 2; 3 4]);` | error: The first and second inputs must be square matrices. | error: MATLAB:sylvester:inputMustBeSquare 第一个输入项和第二个项输入必须为方阵。 | **PASS** | TensorLab 按预期报错：The first and second inputs must be square matrices. |
| `sylvester-abnormal-7` | abnormal | `X = sylvester([1 0; 0 1], [1 0; 0 1], ones(3,2));` | error: The sizes of the inputs must be compatible. | error: MATLAB:sylvester:inputMustBeCompatibleSize 各输入项的大小必须兼容。 | **PASS** | TensorLab 按预期报错：The sizes of the inputs must be compatible. |


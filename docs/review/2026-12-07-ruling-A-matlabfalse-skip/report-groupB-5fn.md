# TensorLab 自写 m 函数测试报告

- 日期：2026-12-07
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261207-185057/`；日志 `target/toolbox-tests/last-run-20261207-185057.log`；逐函数 exit/elapsed `run-trace-functions-20261207-185057.json`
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

> **本报告是子集运行**：`--only-fn` 限定了 5 个函数，不代表全量结果。

## 汇总

| 指标 | 数量 |
|---|---:|
| 函数 | 5 |
| 用例 | 35 |
| PASS | 10 |
| FAIL | 0 |
| WARN | 0 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 0 |
| SKIP | 25 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 10 + FAIL 0 + WARN 0 + KNOWN 0 + KNOWN-CASE 0 + SKIP 25 + TIMEOUT 0 + CRASH 0 = **35**；分母（本轮用例数）= **35** ⇒ 相等 ✅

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
| matfun | 5 | 35 | 10 | 0 | 0 | 0 | 0 | 0 | 0 | 25 |

## `qz`

> Generalized Schur form by (1) rotation of B to upper triangular form, (2) alternating row/column sweeps that leave A upper Hessenberg and B triangular, and (3) single-shift QZ iterations with the shift taken from the trailing 2-by-2 pencil (its characteristic polynomial (e*g)mu^2 + (f*c-a*g-d*e)mu + (a*d-b*c)). A QZ decomposition is not unique, so the case compares Q*A*Z - AA, Q*B*Z - BB, both strict lower triangles and the SORTED generalized eigenvalues AA(i,i)/BB(i,i). Deviations: the form is always complex (MATLAB returns real quasitriangular factors for a real pencil with conjugate pairs); a singular B raises qz:singularPencil instead of deflating an infinite eigenvalue; a single-output call returns AA.

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `qz-normal-1` | normal | `[AA, BB, Q, Z] = qz(A, B); resA = Q*A*Z - AA; resB = Q*B*Z - BB; triA = tril(AA,-1); triB = tril(BB,-1); rv = [AA(1,1)/BB(1,1); AA(2,2)/BB(2,2)]; evr = sort(real(rv)); evi = sort(imag(rv));` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `qz-normal-2` | normal | `A3 = magic(3); B3 = [4 1 0; 0 3 1; 0 0 2]; [AA, BB, Q, Z] = qz(A3, B3); resA = Q*A3*Z - AA; resB = Q*B3*Z - BB; triA = tril(AA,-1); triB = tril(BB,-1); rv = [AA(1,1)/BB(1,1); AA(2,2)/BB(2,2); AA(3,3)/BB(3,3)]; evr = sort(real(rv)); evi = sort(imag(rv));` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `qz-normal-3` | normal | `A4 = [1 5 2 4; 3 1 6 2; 0 2 1 5; 4 3 2 1]; B4 = [4 1 0 0; 1 3 1 0; 0 1 2 1; 0 0 1 5]; [AA, BB, Q, Z] = qz(A4, B4); resA = Q*A4*Z - AA; resB = Q*B4*Z - BB; triA = tril(AA,-1); triB = tril(BB,-1); rv = [AA(1,1)/BB(1,1); AA(2,2)/BB(2,2); AA(3,3)/BB(3,3); AA(4,4)/BB(4,4)]; evr = sort(real(rv)); evi = sort(imag(rv));` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `qz-boundary-4` | boundary | `A5 = eye(3); B5 = eye(3); [AA, BB, Q, Z] = qz(A5, B5); resA = Q*A5*Z - AA; resB = Q*B5*Z - BB; triA = tril(AA,-1); triB = tril(BB,-1); rv = [AA(1,1)/BB(1,1); AA(2,2)/BB(2,2); AA(3,3)/BB(3,3)]; evr = sort(real(rv)); evi = sort(imag(rv));` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `qz-boundary-5` | boundary | `A6 = [0 -1; 1 0]; B6 = [2 0; 0 3]; [AA, BB, Q, Z] = qz(A6, B6); resA = Q*A6*Z - AA; resB = Q*B6*Z - BB; triA = tril(AA,-1); triB = tril(BB,-1); rv = [AA(1,1)/BB(1,1); AA(2,2)/BB(2,2)]; evr = sort(real(rv)); evi = sort(imag(rv));` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `qz-abnormal-6` | abnormal | `[AA, BB] = qz([1 2 3], [1 2 3]);` | error: Matrix must be square. | N/A | **PASS** | TensorLab 按预期报错：Matrix must be square. |
| `qz-abnormal-7` | abnormal | `[AA, BB] = qz([1 2; 3 4], [1 2 3; 4 5 6]);` | error: Matrix dimensions must agree. | N/A | **PASS** | TensorLab 按预期报错：Matrix dimensions must agree. |

## `polyeig`

> Polynomial eigenvalues through the Gohberg-Lancaster-Rodman companion linearization C = [-Ap\A(p-1) ... -Ap\A0; I 0 ...] (size n*(p-1)), whose eigenvalues are the eigenvalues of the polynomial and whose leading n components are the eigenvectors. Eigenvectors are scaled to unit 2-norm (MATLAB uses the same convention for degree >= 2; a linear problem keeps the EIG normalization there), and an eigenvector is only defined up to a scalar, so the case compares the SORTED eigenvalue real/imaginary parts plus the polynomial residual. A single coefficient reduces to EIG. Deviations: at most eight coefficient matrices (no usable VARARGIN in this build) and a singular leading coefficient raises polyeig:singularLeading instead of returning infinite eigenvalues. A non-square coefficient of any position raises MATLAB:polyeig:invalidInput on both sides; single-argument non-square calls are avoided because the interpreter mis-compiles the whole file when they appear. The repeated eigenvalue case is scored at 1e-6 because a defective eigenvalue is only sqrt(eps) accurate in either implementation (MATLAB returns -0.99999998905, this build returns -1).

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `polyeig-normal-1` | normal | `[X, e] = polyeig(A0, A1, A2); R = A0*X + A1*X*diag(e) + A2*X*diag(e)^2; er = sort(real(e)); ei = sort(imag(e)); rf = [norm(R), max(abs(e))];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `polyeig-normal-2` | normal | `[X, e] = polyeig(A0, A1); R = A0*X + A1*X*diag(e); er = sort(real(e)); ei = sort(imag(e)); rf = [norm(R), max(abs(e))];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `polyeig-normal-3` | normal | `P0 = eye(3); P1 = [0 1 0; 0 0 1; 1 0 0]; P2 = eye(3); [X, e] = polyeig(P0, P1, P2); R = P0*X + P1*X*diag(e) + P2*X*diag(e)^2; er = sort(real(e)); ei = sort(imag(e)); rf = [norm(R), max(abs(e))];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `polyeig-boundary-4` | boundary | `[X, e] = polyeig([1 2; 3 4]); R = [1 2; 3 4]*X - X*diag(e); er = sort(real(e)); ei = sort(imag(e)); rf = [norm(R), max(abs(e))];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `polyeig-boundary-5` | boundary | `Q0 = [4 1; 1 3]; Q1 = [-2 0; 1 -1]; Q2 = [1 0.5; 0 2]; [X, e] = polyeig(Q0, Q1, Q2); R = Q0*X + Q1*X*diag(e) + Q2*X*diag(e)^2; er = sort(real(e)); ei = sort(imag(e)); rf = [norm(R), max(abs(e))];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `polyeig-abnormal-6` | abnormal | `[X, e] = polyeig([1 2; 3 4], [1 2 3]);` | error: All coefficient matrices must be square matrices of the same size. | N/A | **PASS** | TensorLab 按预期报错：All coefficient matrices must be square matrices of the same size. |
| `polyeig-abnormal-7` | abnormal | `[X, e] = polyeig(eye(2), [1 2; 3 4], [1 1; 1 1]);` | error: The leading coefficient matrix is singular: the eigenvalue problem has infinite eigenvalues. | N/A | **PASS** | TensorLab 按预期报错：The leading coefficient matrix is singular: the eigenvalue problem has infinite eigenvalues. |

## `pagesvd`

> Page-wise SVD: every page goes through the kernel SVD (which is bit-accurate: reconstruction 7e-15) and the pages are stacked with CAT(3) plus a final RESHAPE, the same convention PAGEINV and PAGEEIG use; 'econ' slices the full factors because the kernel ignores its own economy flag. Singular vectors are not unique, so the case compares the reconstruction residual, unitarity and the singular values (unique). Deviation: a single-output call returns U instead of the singular-value array, because a toolbox function cannot read NARGOUT.

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `pagesvd-normal-1` | normal | `[U, S, V] = pagesvd(X); r1 = [norm(U(:,:,1)*S(:,:,1)*V(:,:,1)' - X(:,:,1)), norm(U(:,:,2)*S(:,:,2)*V(:,:,2)' - X(:,:,2))]; o1 = [norm(U(:,:,1)'*U(:,:,1) - eye(2)), norm(V(:,:,2)'*V(:,:,2) - eye(3))]; sv = [S(1,1,1), S(2,2,1), S(1,1,2)];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `pagesvd-normal-2` | normal | `[U, S, V] = pagesvd(X, 'econ'); r1 = [norm(U(:,:,1)*S(:,:,1)*V(:,:,1)' - X(:,:,1)), norm(U(:,:,2)*S(:,:,2)*V(:,:,2)' - X(:,:,2))]; o1 = [norm(U(:,:,1)'*U(:,:,1) - eye(2)), norm(V(:,:,2)'*V(:,:,2) - eye(2))]; sv = [S(1,1,1), S(2,2,1), S(1,1,2)];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `pagesvd-normal-3` | normal | `Y = zeros(3, 3, 2); Y(:,:,1) = [4 1 0; 1 5 2; 0 2 6]; Y(:,:,2) = eye(3); [U, S, V] = pagesvd(Y); r1 = [norm(U(:,:,1)*S(:,:,1)*V(:,:,1)' - Y(:,:,1)), norm(U(:,:,2)*S(:,:,2)*V(:,:,2)' - Y(:,:,2))]; o1 = [norm(U(:,:,1)'*U(:,:,1) - eye(3)), norm(V(:,:,2)'*V(:,:,2) - eye(3))]; sv = [S(1,1,1), S(2,2,1), S(1,1,2)];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `pagesvd-boundary-4` | boundary | `[U, S, V] = pagesvd([1 2; 3 4]); r1 = [norm(U(:,:,1)*S(:,:,1)*V(:,:,1)' - [1 2; 3 4]), norm(U(:,:,1)'*U(:,:,1) - eye(2))]; o1 = [norm(V(:,:,1)'*V(:,:,1) - eye(2)), 0]; sv = [S(1,1,1), S(2,2,1)];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `pagesvd-boundary-5` | boundary | `X1 = zeros(2, 3, 1); X1(:,:,1) = [1 2 3; 4 5 6]; [U, S, V] = pagesvd(X1); r1 = [norm(U(:,:,1)*S(:,:,1)*V(:,:,1)' - X1(:,:,1)), norm(V(:,:,1)'*V(:,:,1) - eye(3))]; o1 = [norm(U(:,:,1)'*U(:,:,1) - eye(2)), 0]; sv = [S(1,1,1), S(2,2,1)];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `pagesvd-abnormal-6` | abnormal | `[U, S, V] = pagesvd(X, 'bogus');` | error: Unknown option. | N/A | **PASS** | TensorLab 按预期报错：Unknown option. |
| `pagesvd-abnormal-7` | abnormal | `[U, S, V] = pagesvd(X, 42);` | error: Unknown option. | N/A | **PASS** | TensorLab 按预期报错：Unknown option. |

## `pagepinv`

> Page-wise Moore-Penrose pseudoinverse: Z = V*inv(S)*U' truncated at TOL (default max(size(page))*eps(norm(page))), the truncated-SVD characterization of the pseudoinverse. The pseudoinverse is unique, so Z is compared directly (bit-identical to R2026a for full-rank, rank-one and rectangular pages, including the TOL forms). PAGEPINV has a single output in R2026a, so [Z,RC] raises MATLAB:TooManyOutputs there and here no second output is offered; a non-numeric X or TOL errors.

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `pagepinv-normal-1` | normal | `Z = pagepinv(X); id = [norm(X(:,:,1)*Z(:,:,1)*X(:,:,1) - X(:,:,1)), norm(X(:,:,2)*Z(:,:,2)*X(:,:,2) - X(:,:,2))];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `pagepinv-normal-2` | normal | `Z = pagepinv(X, 1e-12); id = [norm(X(:,:,1)*Z(:,:,1)*X(:,:,1) - X(:,:,1)), norm(X(:,:,2)*Z(:,:,2)*X(:,:,2) - X(:,:,2))];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `pagepinv-normal-3` | normal | `Y = zeros(3, 2, 2); Y(:,:,1) = [1 2; 3 4; 5 7]; Y(:,:,2) = [1 0; 0 1; 1 1]; Z = pagepinv(Y); id = [norm(Y(:,:,1)*Z(:,:,1)*Y(:,:,1) - Y(:,:,1)), norm(Y(:,:,2)*Z(:,:,2)*Y(:,:,2) - Y(:,:,2))];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `pagepinv-boundary-4` | boundary | `Z = pagepinv(X, 0.5); id = [norm(X(:,:,1)*Z(:,:,1)*X(:,:,1) - X(:,:,1)), norm(X(:,:,2)*Z(:,:,2)*X(:,:,2) - X(:,:,2))];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `pagepinv-boundary-5` | boundary | `Z = pagepinv(X, 1e3); id = [norm(X(:,:,1)*Z(:,:,1)*X(:,:,1) - X(:,:,1)), norm(X(:,:,2)*Z(:,:,2)*X(:,:,2) - X(:,:,2))];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `pagepinv-abnormal-6` | abnormal | `Z = pagepinv(X, 'abc');` | error: pinv: tolerance must be a real scalar, got CharArray(CharArray { data: ['a', 'b', 'c'], shape: [1, 3], rows: 1, cols: 3 }) | N/A | **PASS** | TensorLab 按预期报错：pinv: tolerance must be a real scalar, got CharArray(CharArray { data: ['a', 'b', 'c'], shape: [1, 3], rows: 1, cols: 3 }) |
| `pagepinv-abnormal-7` | abnormal | `Z = pagepinv('abc');` | error: pinv: unsupported input type CharArray(CharArray { data: ['a', 'b', 'c'], shape: [1, 3], rows: 1, cols: 3 }); expected numeric or logical values | N/A | **PASS** | TensorLab 按预期报错：pinv: unsupported input type CharArray(CharArray { data: ['a', 'b', 'c'], shape: [1, 3], rows: 1, cols: 3 }); expected numeric or logical values |

## `svdappend`

> Appending a column splits b = U*p + rho*u_perp, so [A b] = [U u_perp]*[[S p],[0 rho]]*blkdiag(V,1)' and only the small (n+1)-by-(n+1) matrix needs an SVD (Golub & Van Loan sec. 12.5). The input U here comes from the full SVD (the kernel SVD ignores its economy flag, so 'econ' would give different inputs in the two runtimes); the thin form is exercised by explicit slicing, and the rank-deficient case keeps the smallest singular value at rounding level. Singular vectors are not unique, so the case compares the reconstruction of [A b], unitarity and the singular values, which are unique. R2026a returns the singular values as a column vector, which this implementation matches.

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `svdappend-normal-1` | normal | `b = [1; 0; 2; 1]; [U2, S2, V2] = svdappend(U0, S0, V0, b); rec = [norm(U2*diag(S2)*V2' - [A, b]), norm(U2'*U2 - eye(4))]; sv = [S2(1), S2(2), S2(3), S2(4)];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `svdappend-normal-2` | normal | `Ut = U0(:, 1:3); St = S0(1:3, 1:3); b = [1; 1; 1; 1]; [U2, S2, V2] = svdappend(Ut, St, V0, b); rec = [norm(U2*diag(S2)*V2' - [A, b]), norm(U2'*U2 - eye(4))]; sv = [S2(1), S2(2), S2(3), S2(4)];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `svdappend-normal-3` | normal | `b = [0; 1; 0; -1]; [U2, S2, V2] = svdappend(U0, S0, V0, b); rec = [norm(U2*diag(S2)*V2' - [A, b]), norm(V2'*V2 - eye(4))]; sv = [S2(1), S2(2), S2(3), S2(4)];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `svdappend-boundary-4` | boundary | `Ut = U0(:, 1:3); St = S0(1:3, 1:3); b = A*[1; 1; 1]; [U2, S2, V2] = svdappend(Ut, St, V0, b); rec = [norm(U2*diag(S2)*V2' - [A, b]), norm(U2'*U2 - eye(4))]; sv = [S2(1), S2(2), S2(3), S2(4)];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `svdappend-boundary-5` | boundary | `Aq = [1 2; 3 4]; [Uq, Sq, Vq] = svd(Aq); b = [1; 1]; [U2, S2, V2] = svdappend(Uq, Sq, Vq, b); rec = [norm(U2*diag(S2)*V2' - [Aq, b]), norm(U2'*U2 - eye(2))]; sv = [S2(1), S2(2)];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `svdappend-abnormal-6` | abnormal | `[U2, S2, V2] = svdappend(U0, S0, V0, [1; 2; 3]);` | error: When "columns" is specified, the fourth argument must have the same number of rows as the first argument. | N/A | **PASS** | TensorLab 按预期报错：When "columns" is specified, the fourth argument must have the same number of rows as the first argument. |
| `svdappend-abnormal-7` | abnormal | `[U2, S2, V2] = svdappend(U0, S0, V0, [1 0 2 1]);` | error: When "columns" is specified, the fourth argument must have the same number of rows as the first argument. | N/A | **PASS** | TensorLab 按预期报错：When "columns" is specified, the fourth argument must have the same number of rows as the first argument. |


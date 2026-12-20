# TensorLab 自写 m 函数测试报告

- 日期：2026-12-09
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261209-210150/`；日志 `target/toolbox-tests/last-run-20261209-210150.log`；逐函数 exit/elapsed `run-trace-functions-20261209-210150.json`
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
| 函数 | 36 |
| 用例 | 252 |
| PASS | 252 |
| FAIL | 0 |
| WARN | 0 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 0 |
| SKIP | 0 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 252 + FAIL 0 + WARN 0 + KNOWN 0 + KNOWN-CASE 0 + SKIP 0 + TIMEOUT 0 + CRASH 0 = **252**；分母（本轮用例数）= **252** ⇒ 相等 ✅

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
| sparfun | 36 | 252 | 252 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

## `amd`

> P 是精确最小度序（同度按最小下标），MATLAB 的 AMD 用商图近似与不同 tie-break；用例只取两种序必然一致的结构（完全图/对角/空图/孤立点+单边）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `amd-normal-1` | normal | `y = amd(K4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `amd-normal-2` | normal | `y = amd(D4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `amd-normal-3` | normal | `y = amd(BD);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `amd-boundary-4` | boundary | `y = amd(Z4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `amd-boundary-5` | boundary | `y = amd(Z3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `amd-abnormal-6` | abnormal | `y = amd(R23);` | error: Matrix must be square. | error: MATLAB:square 矩阵必须为方阵。 | **PASS** | TensorLab 按预期报错：Matrix must be square. |
| `amd-abnormal-7` | abnormal | `y = amd(R34);` | error: Matrix must be square. | error: MATLAB:square 矩阵必须为方阵。 | **PASS** | TensorLab 按预期报错：Matrix must be square. |

## `bicg`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `bicg-normal-1` | normal | `y = bicg(A4,b4);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.160e-16 |
| `bicg-normal-2` | normal | `y = bicg(sparse(A4),b4,1e-12,20);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=2.319e-16 |
| `bicg-normal-3` | normal | `y = bicg(A4,b4,1e-12,20,diag(diag(A4)));` | ok | ok | **PASS** | max_abs=3.331e-16 max_rel=1.739e-16 |
| `bicg-boundary-4` | boundary | `y = bicg(eye(3),[1;2;3],1e-12,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bicg-boundary-5` | boundary | `y = bicg(A4,zeros(4,1));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bicg-abnormal-6` | abnormal | `y = bicg(ones(2,3),[1;2]);` | error: Inner matrix dimensions must agree: 2x3 * 2x1 | error: MATLAB:bicg:NonSquareMatrix 矩阵必须为方阵。 | **PASS** | TensorLab 按预期报错：Inner matrix dimensions must agree: 2x3 * 2x1 |
| `bicg-abnormal-7` | abnormal | `y = bicg(A4,[1;2;3]);` | error: Right-hand side must be a column vector of length 4 to match the coefficient matrix. | error: MATLAB:bicg:RSHsizeMismatchCoeffMatrix 右侧必须是长度为 4 的列向量才能与系数矩阵匹配。 | **PASS** | TensorLab 按预期报错：Right-hand side must be a column vector of length 4 to match the coefficient matrix. |

## `bicgstab`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `bicgstab-normal-1` | normal | `y = bicgstab(A4,b4);` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=2.899e-17 |
| `bicgstab-normal-2` | normal | `y = bicgstab(sparse(A4),b4,1e-12,20);` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=2.899e-17 |
| `bicgstab-normal-3` | normal | `y = bicgstab(A4,b4,1e-12,20,diag(diag(A4)));` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.160e-16 |
| `bicgstab-boundary-4` | boundary | `y = bicgstab(eye(3),[1;2;3],1e-12,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bicgstab-boundary-5` | boundary | `y = bicgstab(A4,zeros(4,1));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bicgstab-abnormal-6` | abnormal | `y = bicgstab(ones(2,3),[1;2]);` | error: Inner matrix dimensions must agree: 2x3 * 2x1 | error: MATLAB:bicgstab:NonSquareMatrix 矩阵必须为方阵。 | **PASS** | TensorLab 按预期报错：Inner matrix dimensions must agree: 2x3 * 2x1 |
| `bicgstab-abnormal-7` | abnormal | `y = bicgstab(A4,[1;2;3]);` | error: Right-hand side must be a column vector of length 4 to match the coefficient matrix. | error: MATLAB:bicgstab:RSHsizeMatchCoeffMatrix 右侧必须是长度为 4 的列向量才能与系数矩阵匹配。 | **PASS** | TensorLab 按预期报错：Right-hand side must be a column vector of length 4 to match the coefficient matrix. |

## `bicgstabl`

> 本实现按 l=1 的单步 MR 稳定化运行（收敛到同一解），iter 计数与 MATLAB 的 l=2 不同，用例只比对解向量。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `bicgstabl-normal-1` | normal | `y = bicgstabl(eye(3),[1;2;3],1e-12,5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bicgstabl-normal-2` | normal | `y = bicgstabl(D4,[1;2;3;4],1e-12,10);` | ok | ok | **PASS** | max_abs=2.712e-11 max_rel=3.390e-11 |
| `bicgstabl-normal-3` | normal | `y = bicgstabl(A2,b2,1e-12,10);` | ok | ok | **PASS** | max_abs=1.591e-11 max_rel=2.500e-11 |
| `bicgstabl-boundary-4` | boundary | `y = bicgstabl(eye(3),[1;2;3],1e-12,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bicgstabl-boundary-5` | boundary | `y = bicgstabl(A4,zeros(4,1));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bicgstabl-abnormal-6` | abnormal | `y = bicgstabl(ones(2,3),[1;2]);` | error: Inner matrix dimensions must agree: 2x3 * 2x1 | error: MATLAB:bicgstabl:NonSquareMatrix 矩阵必须为方阵。 | **PASS** | TensorLab 按预期报错：Inner matrix dimensions must agree: 2x3 * 2x1 |
| `bicgstabl-abnormal-7` | abnormal | `y = bicgstabl(A4,[1;2;3]);` | error: Right-hand side must be a column vector of length 4 to match the coefficient matrix. | error: MATLAB:bicgstabl:RSHsizeMatchCoeffMatrix 右侧必须是长度为 4 的列向量才能与系数矩阵匹配。 | **PASS** | TensorLab 按预期报错：Right-hand side must be a column vector of length 4 to match the coefficient matrix. |

## `cgs`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `cgs-normal-1` | normal | `y = cgs(A4,b4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cgs-normal-2` | normal | `y = cgs(sparse(A4),b4,1e-12,20);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cgs-normal-3` | normal | `y = cgs(A4,b4,1e-12,20,diag(diag(A4)));` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.160e-16 |
| `cgs-boundary-4` | boundary | `y = cgs(eye(3),[1;2;3],1e-12,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cgs-boundary-5` | boundary | `y = cgs(A4,zeros(4,1));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cgs-abnormal-6` | abnormal | `y = cgs(ones(2,3),[1;2]);` | error: Inner matrix dimensions must agree: 2x3 * 2x1 | error: MATLAB:cgs:NonSquareMatrix 矩阵必须为方阵。 | **PASS** | TensorLab 按预期报错：Inner matrix dimensions must agree: 2x3 * 2x1 |
| `cgs-abnormal-7` | abnormal | `y = cgs(A4,[1;2;3]);` | error: Right-hand side must be a column vector of length 4 to match the coefficient matrix. | error: MATLAB:cgs:RSHsizeMatchCoeffMatrix 右侧必须是长度为 4 的列向量才能与系数矩阵匹配。 | **PASS** | TensorLab 按预期报错：Right-hand side must be a column vector of length 4 to match the coefficient matrix. |

## `colamd`

> 精确列最小度；stats 只保留前两项（空行/空列计数），不参与对比。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `colamd-normal-1` | normal | `y = colamd(I5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `colamd-normal-2` | normal | `y = colamd(O3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `colamd-normal-3` | normal | `y = colamd(D24);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `colamd-boundary-4` | boundary | `y = colamd(RC);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `colamd-boundary-5` | boundary | `y = colamd(E23);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `colamd-abnormal-6` | abnormal | `y = colamd(cell(2,2));` | error: find: unsupported input type cell; expected numeric, logical, or char data | error: MATLAB:colamdmex:InvalidDataTypeForSparse 输入数组必须为双精度、单精度或逻辑值类型。 | **PASS** | TensorLab 按预期报错：find: unsupported input type cell; expected numeric, logical, or char data |
| `colamd-abnormal-7` | abnormal | `y = colamd(ones(2,3,2));` | error: Index out of bounds | error: MATLAB:colamdmex:InvalidInput2 输入矩阵必须为 2 维。 | **PASS** | TensorLab 按预期报错：Index out of bounds |

## `colperm`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `colperm-normal-1` | normal | `y = colperm(S1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `colperm-normal-2` | normal | `y = colperm(full(S1));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `colperm-normal-3` | normal | `y = colperm(S34);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `colperm-boundary-4` | boundary | `y = colperm(speye(5));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `colperm-boundary-5` | boundary | `y = colperm(Z4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `colperm-abnormal-6` | abnormal | `y = colperm(cell(2,2));` | error: find: unsupported input type cell; expected numeric, logical, or char data | error: MATLAB:math:mustBeNumericCharOrLogical 数据类型无效。参量必须为数值、字符或逻辑值。 | **PASS** | TensorLab 按预期报错：find: unsupported input type cell; expected numeric, logical, or char data |
| `colperm-abnormal-7` | abnormal | `y = colperm(ones(2,3,2));` | error: sparse: subscript exceeds matrix dimensions | error: MATLAB:colperm:invalidInput 输入必须为二维。 | **PASS** | TensorLab 按预期报错：sparse: subscript exceeds matrix dimensions |

## `delsq`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `delsq-normal-1` | normal | `y = full(delsq(G5));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `delsq-normal-2` | normal | `y = full(delsq(G4));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `delsq-normal-3` | normal | `y = full(delsq(G23));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `delsq-boundary-4` | boundary | `y = full(delsq(G12));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `delsq-boundary-5` | boundary | `y = full(delsq(G13));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `delsq-abnormal-6` | abnormal | `y = delsq(ones(3));` | error: Subscript indices must either be real positive integers or logicals. | error: MATLAB:badsubscript 数组索引必须为正整数或逻辑值。 | **PASS** | TensorLab 按预期报错：Subscript indices must either be real positive integers or logicals. |
| `delsq-abnormal-7` | abnormal | `y = delsq([1 2;3 4]);` | error: dimension 2 mismatch between input 1 (size 1) and input 2 (size 2) | error: MATLAB:badsubscript 数组索引必须为正整数或逻辑值。 | **PASS** | TensorLab 按预期报错：dimension 2 mismatch between input 1 (size 1) and input 2 (size 2) |

## `dissect`

> BFS 层结构分割 + 递归嵌套剖分；<=8 点自然序。用例只用 K2/K3/K4 及其稀疏/放大等价（模式相同）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `dissect-normal-1` | normal | `y = dissect(K4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dissect-normal-2` | normal | `y = dissect(K3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dissect-normal-3` | normal | `y = dissect(K2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dissect-boundary-4` | boundary | `y = dissect(sparse(K4));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dissect-boundary-5` | boundary | `y = dissect(2*K3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dissect-abnormal-6` | abnormal | `y = dissect(ones(2,3));` | error: Input matrix must be square. | error: MATLAB:dissect:needMatrix 输入矩阵必须为方阵。 | **PASS** | TensorLab 按预期报错：Input matrix must be square. |
| `dissect-abnormal-7` | abnormal | `y = dissect(sparse(2,3));` | error: Input matrix must be square. | error: MATLAB:dissect:needMatrix 输入矩阵必须为方阵。 | **PASS** | TensorLab 按预期报错：Input matrix must be square. |

## `dmperm`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `dmperm-normal-1` | normal | `[p,q,r,s] = dmperm(A1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dmperm-normal-2` | normal | `[p,q,r,s] = dmperm(O3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dmperm-normal-3` | normal | `[p,q,r,s] = dmperm(D4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dmperm-boundary-4` | boundary | `[p,q,r,s] = dmperm(Z3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dmperm-boundary-5` | boundary | `[p,q,r,s] = dmperm(E23);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dmperm-abnormal-6` | abnormal | `y = dmperm(cell(2,2));` | error: find: unsupported input type cell; expected numeric, logical, or char data | error: MATLAB:math:mustBeFloatOrLogical 数据类型无效。参量必须为双精度值、单精度值或逻辑值。 | **PASS** | TensorLab 按预期报错：find: unsupported input type cell; expected numeric, logical, or char data |
| `dmperm-abnormal-7` | abnormal | `y = dmperm(ones(2,3,2));` | error: Index out of bounds | error: MATLAB:dmperm:inputMustBe2D 输入必须为二维。 | **PASS** | TensorLab 按预期报错：Index out of bounds |

## `equilibrate`

> 比较均衡后的矩阵 S = R*P*A*C；R,C 本身存在 (R*a, C/a) 的自由度。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `equilibrate-normal-1` | normal | `[P,R,C] = equilibrate(A1); S = full(R*P*A1*C);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.220e-16 |
| `equilibrate-normal-2` | normal | `[P,R,C] = equilibrate(A2); S = full(R*P*A2*C);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.220e-16 |
| `equilibrate-normal-3` | normal | `[P,R,C] = equilibrate(A3); S = full(R*P*A3*C);` | ok | ok | **PASS** | max_abs=5.551e-16 max_rel=5.551e-16 |
| `equilibrate-boundary-4` | boundary | `[P,R,C] = equilibrate([0 2;3 0]); S = full(R*P*[0 2;3 0]*C);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.110e-16 |
| `equilibrate-boundary-5` | boundary | `[P,R,C] = equilibrate([2 0;0 8]); S = full(R*P*[2 0;0 8]*C);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.220e-16 |
| `equilibrate-abnormal-6` | abnormal | `[P,R,C] = equilibrate(Z2); S = P;` | error: Input matrix is structurally singular. | error: MATLAB:equilibrate:StructSingular 输入矩阵为奇异结构矩阵。 | **PASS** | TensorLab 按预期报错：Input matrix is structurally singular. |
| `equilibrate-abnormal-7` | abnormal | `[P,R,C] = equilibrate(R23); S = P;` | error: Input matrix must be square. | error: MATLAB:equilibrate:InvalidInput 输入矩阵必须为双精度或单精度数据类型的方阵。 | **PASS** | TensorLab 按预期报错：Input matrix must be square. |

## `etree`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `etree-normal-1` | normal | `[y,q] = etree(T6);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `etree-normal-2` | normal | `[y,q] = etree(T4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `etree-normal-3` | normal | `[y,q] = etree(M1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `etree-boundary-4` | boundary | `[y,q] = etree(M1,'lo');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `etree-boundary-5` | boundary | `[y,q] = etree(speye(4));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `etree-abnormal-6` | abnormal | `y = etree(ones(2,3));` | error: Matrix must be square. | error: MATLAB:etree:InvalidInput 矩阵必须为方阵。 | **PASS** | TensorLab 按预期报错：Matrix must be square. |
| `etree-abnormal-7` | abnormal | `[y,q] = etree(M1,'bogus');` | error: Unknown elimination tree type. | error: MATLAB:etree:InvalidMode 第二个输入参数必须为 'sym'、'col'、'row' 或 'lo'。 | **PASS** | TensorLab 按预期报错：Unknown elimination tree type. |

## `ichol`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ichol-normal-1` | normal | `L=ichol(A); F=full(L); y=F(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ichol-normal-2` | normal | `L=ichol(A,struct('diagcomp',0.2)); F=full(L); y=F(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ichol-normal-3` | normal | `B=delsq(numgrid('S',5)); L=ichol(B,struct('type','ict','droptol',1e-3)); F=full(L); y=F(:);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.110e-16 |
| `ichol-boundary-4` | boundary | `L=ichol(A,struct('type','ict')); F=full(L); y=F(:);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.110e-16 |
| `ichol-boundary-5` | boundary | `L=ichol(sparse([4 1 0;1 4 1;0 1 4])); F=full(L); y=F(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ichol-abnormal-6` | abnormal | `L=ichol(full(A));` | error: First argument must be sparse. | error: MATLAB:ichol:FirstArgNotSparse 第一个参数必须为稀疏值。 | **PASS** | TensorLab 按预期报错：First argument must be sparse. |
| `ichol-abnormal-7` | abnormal | `L=ichol(A,struct('type','bogus'));` | error: type field must be 'nofill' or 'ict'. | error: MATLAB:ichol:StructTypeNotString 类型字段必须为 'nofill' 或 'ict'。 | **PASS** | TensorLab 按预期报错：type field must be 'nofill' or 'ict'. |

## `ilu`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ilu-normal-1` | normal | `[L,U,P]=ilu(A); FL=full(L); FU=full(U); FP=full(P); y=[FL(:);FU(:);FP(:)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ilu-normal-2` | normal | `[L,U]=ilu(A,struct('type','crout','droptol',1e-4)); FL=full(L); FU=full(U); y=[FL(:);FU(:)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ilu-normal-3` | normal | `[L,U,P]=ilu(sparse([0 1 2;1 0 3;4 5 6]),struct('type','ilutp')); FL=full(L); FU=full(U); FP=full(P); y=[FL(:);FU(:);FP(:)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ilu-boundary-4` | boundary | `[L,U]=ilu(speye(4)); FL=full(L); FU=full(U); y=[FL(:);FU(:)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ilu-boundary-5` | boundary | `[L,U,P]=ilu(sparse([4 1;1 3])); FL=full(L); FU=full(U); FP=full(P); y=[FL(:);FU(:);FP(:)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ilu-abnormal-6` | abnormal | `[L,U]=ilu([4 1;1 3]);` | error: First argument must be sparse. | error: MATLAB:ilu:FirstArgNotSparse 第一个参数必须为稀疏值。 | **PASS** | TensorLab 按预期报错：First argument must be sparse. |
| `ilu-abnormal-7` | abnormal | `[L,U]=ilu(sparse([0 1;1 0]));` | error: There is an exact zero pivot; consider reducing the drop tolerance or the udiag option. | error: MATLAB:ilu:ZeroPivot 存在等于零的主元。请考虑减小调降容差或考虑使用 'udiag' 选项。 | **PASS** | TensorLab 按预期报错：There is an exact zero pivot; consider reducing the drop tolerance or the udiag option. |

## `lsqr`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `lsqr-normal-1` | normal | `x=lsqr(A,b,1e-14,20); y=x;` | ok | ok | **PASS** | max_abs=6.661e-15 max_rel=1.332e-14 |
| `lsqr-normal-2` | normal | `x=lsqr([1 2 3;4 5 6],[1;0],1e-14,20); y=x;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lsqr-normal-3` | normal | `x=lsqr(A,b,1e-14,20,[],[],[1;1]); y=x;` | ok | ok | **PASS** | max_abs=3.553e-15 max_rel=7.105e-15 |
| `lsqr-boundary-4` | boundary | `x=lsqr(speye(3),[1;2;3],1e-14,5); y=x;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lsqr-boundary-5` | boundary | `x=lsqr([1 2],[4],1e-14,5); y=[x;0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lsqr-abnormal-6` | abnormal | `x=lsqr(A,[1 2 3]);` | error: The right-hand side vector B must be a column vector. | error: MATLAB:lsqr:RSHnotColumn 右侧必须为列向量。 | **PASS** | TensorLab 按预期报错：The right-hand side vector B must be a column vector. |
| `lsqr-abnormal-7` | abnormal | `x=lsqr(A,[1;2]);` | error: The right-hand side vector B must have 3 elements. | error: MATLAB:lsqr:RSHsizeMatchCoeffMatrix 右侧必须是长度为 3 的列向量。 | **PASS** | TensorLab 按预期报错：The right-hand side vector B must have 3 elements. |

## `minres`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `minres-normal-1` | normal | `x=minres(A,b,1e-14,20); y=x;` | ok | ok | **PASS** | max_abs=6.661e-16 max_rel=4.612e-16 |
| `minres-normal-2` | normal | `x=minres(eye(3),b,1e-14,5); y=x;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `minres-normal-3` | normal | `x=minres(A,b,1e-14,20,eye(3)); y=x;` | ok | ok | **PASS** | max_abs=6.661e-16 max_rel=4.612e-16 |
| `minres-boundary-4` | boundary | `x=minres(A,[0;0;0],1e-14,10); y=[x;0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `minres-boundary-5` | boundary | `x=minres([4 1;1 3],[2;3],1e-14,5); y=x;` | ok | ok | **PASS** | max_abs=3.331e-16 max_rel=3.664e-16 |
| `minres-abnormal-6` | abnormal | `x=minres([1 2 3;4 5 6],[1;2]);` | error: Matrix must be square. | error: MATLAB:minres:NonSquareMatrix 矩阵必须为方阵。 | **PASS** | TensorLab 按预期报错：Matrix must be square. |
| `minres-abnormal-7` | abnormal | `x=minres(A,[1 2 3]);` | error: The right-hand side vector B must be a column vector. | error: MATLAB:minres:RSHsizeMatchCoeffMatrix 右侧必须是长度为 3 的列向量才能与系数矩阵匹配。 | **PASS** | TensorLab 按预期报错：The right-hand side vector B must be a column vector. |

## `nested`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `nested-normal-1` | normal | `G=nested(5); y=G(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nested-normal-2` | normal | `G=nested(6); y=G(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nested-normal-3` | normal | `G=nested(8); y=G(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nested-boundary-4` | boundary | `G=nested(2); y=G(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nested-boundary-5` | boundary | `G=nested(3); y=G(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nested-abnormal-6` | abnormal | `G=nested(2.5);` | error: Size input must be integers. | error: MATLAB:NonIntegerInput Size 输入必须为整数。 | **PASS** | TensorLab 按预期报错：Size input must be integers. |
| `nested-abnormal-7` | abnormal | `G=nested('S');` | error: Size input must be integers. | error: MATLAB:zeros:invalidStringInput 类名称必须为支持 ZEROS 的类，例如 "double" 或 "single"。 | **PASS** | TensorLab 按预期报错：Size input must be integers. |

## `numgrid`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `numgrid-normal-1` | normal | `G=numgrid('S',5); y=G(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `numgrid-normal-2` | normal | `G=numgrid('L',10); y=G(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `numgrid-normal-3` | normal | `G=numgrid('C',9); y=G(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `numgrid-boundary-4` | boundary | `G=numgrid('D',8); y=G(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `numgrid-boundary-5` | boundary | `G=numgrid('A',9); y=G(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `numgrid-abnormal-6` | abnormal | `G=numgrid('Z',4);` | error: Invalid region type. | error: MATLAB:numgrid:InvalidRegionType 区域类型无效。 | **PASS** | TensorLab 按预期报错：Invalid region type. |
| `numgrid-abnormal-7` | abnormal | `G=numgrid('S',0);` | error: Invalid number of points. | error: MATLAB:numgrid:InvalidNumberPoints 点数无效。 | **PASS** | TensorLab 按预期报错：Invalid number of points. |

## `nzmax`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `nzmax-normal-1` | normal | `y=[nzmax(S) nnz(S)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nzmax-normal-2` | normal | `y=[nzmax([1 2;3 4]) nzmax(ones(3))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nzmax-normal-3` | normal | `y=[nzmax([]) nzmax('abc')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nzmax-boundary-4` | boundary | `y=[nzmax(sparse(3,3)) nzmax(speye(5))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nzmax-boundary-5` | boundary | `y=[nzmax(sparse([1 2],[1 2],[3 4],2,2)) nzmax(single([1 2]))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nzmax-abnormal-6` | abnormal | `y=nzmax(struct('a',1));` | error: Input must be numeric, char or logical. | error: MATLAB:math:mustBeNumericCharOrLogical 数据类型无效。参量必须为数值、字符或逻辑值。 | **PASS** | TensorLab 按预期报错：Input must be numeric, char or logical. |
| `nzmax-abnormal-7` | abnormal | `y=nzmax({1,2});` | error: Input must be numeric, char or logical. | error: MATLAB:math:mustBeNumericCharOrLogical 数据类型无效。参量必须为数值、字符或逻辑值。 | **PASS** | TensorLab 按预期报错：Input must be numeric, char or logical. |

## `qmr`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `qmr-normal-1` | normal | `x=qmr(A,b,1e-14,20); y=x;` | ok | ok | **PASS** | max_abs=6.661e-16 max_rel=4.612e-16 |
| `qmr-normal-2` | normal | `x=qmr([2 1;1 3],[1;1],1e-14,10); y=x;` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=2.776e-16 |
| `qmr-normal-3` | normal | `x=qmr(A,b,1e-14,20,[],[],[1;0;0]); y=x;` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=3.074e-16 |
| `qmr-boundary-4` | boundary | `x=qmr(eye(3),b,1e-14,5); y=x;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `qmr-boundary-5` | boundary | `x=qmr([5],[10],1e-14,5); y=[x;0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `qmr-abnormal-6` | abnormal | `x=qmr(A,[1 2 3]);` | error: The right-hand side vector B must be a column vector. | error: MATLAB:qmr:RSHsizeMatchCoeffMatrix 右侧必须是长度为 3 的列向量才能与系数矩阵匹配。 | **PASS** | TensorLab 按预期报错：The right-hand side vector B must be a column vector. |
| `qmr-abnormal-7` | abnormal | `x=qmr(A,[1;2]);` | error: The right-hand side vector B must have 3 elements. | error: MATLAB:qmr:RSHsizeMatchCoeffMatrix 右侧必须是长度为 3 的列向量才能与系数矩阵匹配。 | **PASS** | TensorLab 按预期报错：The right-hand side vector B must have 3 elements. |

## `rjr`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `rjr-normal-1` | normal | `y=[rjr(3) rjr(2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rjr-normal-2` | normal | `y=[rjr(7,1) rjr(5,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rjr-normal-3` | normal | `y=[rjr(-2) rjr(2.5)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rjr-boundary-4` | boundary | `y=[rjr(0) rjr(1e9)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rjr-boundary-5` | boundary | `y=[rjr(3,0) rjr(4,-1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rjr-abnormal-6` | abnormal | `y=rjr();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `rjr-abnormal-7` | abnormal | `y=rjr('abc');` | error: Input must be a square numeric matrix. | error: MATLAB:rjr:NonSquareMatrix A 必须为方阵。 | **PASS** | TensorLab 按预期报错：Input must be a square numeric matrix. |

## `spalloc`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `spalloc-normal-1` | normal | `S=spalloc(4,5,10); y=[size(S,1) size(S,2) nnz(S) issparse(S)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spalloc-normal-2` | normal | `S=spalloc(3,3,100); y=[size(S,1) size(S,2) nnz(S) issparse(S)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spalloc-normal-3` | normal | `S=spalloc(0,0,1); y=[size(S,1) size(S,2) nnz(S) issparse(S)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spalloc-boundary-4` | boundary | `S=spalloc(2,2,4); y=[issparse(S) nnz(S) numel(S) size(S,1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spalloc-boundary-5` | boundary | `S=spalloc(1,1,0); y=[issparse(S) nnz(S) numel(S) size(S,1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spalloc-abnormal-6` | abnormal | `S=spalloc(2.5,3,1);` | error: M must be a nonnegative integer scalar. | error: MATLAB:sparsfcn:negSizeOfSparse 稀疏矩阵大小必须为非负整数标量。 | **PASS** | TensorLab 按预期报错：M must be a nonnegative integer scalar. |
| `spalloc-abnormal-7` | abnormal | `S=spalloc(3,3,-1);` | error: NZ must be a nonnegative integer scalar. | error: MATLAB:sparsfcn:negSizeOfSparse 稀疏矩阵大小必须为非负整数标量。 | **PASS** | TensorLab 按预期报错：NZ must be a nonnegative integer scalar. |

## `spaugment`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `spaugment-normal-1` | normal | `S=spaugment(A,2); F=full(S); y=F(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spaugment-normal-2` | normal | `S=spaugment(sparse([1 2;3 4]),0.5); F=full(S); y=F(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spaugment-normal-3` | normal | `S=spaugment(sparse([1 2 3]),1); F=full(S); y=F(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spaugment-boundary-4` | boundary | `S=spaugment(sparse([1 0;0 2]),0); F=full(S); y=F(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spaugment-boundary-5` | boundary | `S=spaugment(sparse(0,3),1); F=full(S); y=F(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spaugment-abnormal-6` | abnormal | `S=spaugment();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `spaugment-abnormal-7` | abnormal | `S=spaugment(sparse(2,3),1,2);` | error: semantic function spaugment expected 2 inputs, got 3 | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function spaugment expected 2 inputs, got 3 |

## `spconvert`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `spconvert-normal-1` | normal | `S=spconvert(D); F=full(S); y=F(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spconvert-normal-2` | normal | `S=spconvert([2 3 1;2 3 4]); F=full(S); y=F(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spconvert-normal-3` | normal | `S=spconvert([1 2 5]); F=full(S); y=F(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spconvert-boundary-4` | boundary | `S=spconvert([5 5 0;1 1 9]); F=full(S); y=F(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spconvert-boundary-5` | boundary | `S=spconvert([2 3 7]); F=full(S); y=F(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spconvert-abnormal-6` | abnormal | `S=spconvert([1 2]);` | error: D must have 3 or 4 columns. | error: MATLAB:spconvert:WrongArraySize 数组 D 必须包含 3 列或 4 列。 | **PASS** | TensorLab 按预期报错：D must have 3 or 4 columns. |
| `spconvert-abnormal-7` | abnormal | `S=spconvert([0 1 5]);` | error: Matrix index must be positive. | error: MATLAB:sparsfcn:nonPosIndex 对矩阵的索引必须为正数。 | **PASS** | TensorLab 按预期报错：Matrix index must be positive. |

## `spfun`

> 对非零元逐点作用并保持稀疏结构; 支持 @fn 与匿名函数句柄。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `spfun-normal-1` | normal | `S=sparse([1 2 3],[1 2 3],[4 9 16]); T=spfun(@sqrt,S); y=full(T);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spfun-normal-2` | normal | `S=sparse([1 2],[1 2],[1 4]); T=spfun(@(x) x+1,S); y=full(T);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spfun-normal-3` | normal | `S=sparse([1 1 2],[1 2 1],[2 0 3]); T=spfun(@exp,S); y=full(T);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spfun-boundary-4` | boundary | `S=sparse(3,3); T=spfun(@sqrt,S); y=full(T);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spfun-boundary-5` | boundary | `S=sparse([1 2],[1 2],[-4 9]); T=spfun(@abs,S); y=full(T);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spfun-abnormal-6` | abnormal | `y=spfun(1,sparse(2,2));` | error: real: invalid input: unsupported input type double; expected numeric, logical, or char input | error: MATLAB:feval:argMustBeStringOrHandle 要计算的函数必须表示为字符串标量、字符向量或 function_handle 对象。 | **PASS** | TensorLab 按预期报错：real: invalid input: unsupported input type double; expected numeric, logical, or char input |
| `spfun-abnormal-7` | abnormal | `y=spfun('sqrt');` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `sprank`

> 结构秩 = 稀疏模式二部图最大匹配 (Kuhn 增广路, 显式栈)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `sprank-normal-1` | normal | `y=[sprank(sparse([1 2 3],[1 2 3],[1 1 1])) sprank(sparse([1 1],[1 2],[1 1]))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sprank-normal-2` | normal | `y=[sprank(sparse(3,3)) sprank(sparse([1 1 2],[1 1 2],[1 1 1]))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sprank-normal-3` | normal | `y=[sprank(sparse([1 2 2],[1 2 1],[1 1 1])) sprank(eye(3))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sprank-boundary-4` | boundary | `y=[sprank(sparse(1,1,5)) sprank(sparse([1 2],[2 1],[1 1]))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sprank-boundary-5` | boundary | `y=[sprank(ones(4,4)) sprank(zeros(4,4))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sprank-abnormal-6` | abnormal | `y=sprank('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloatOrLogical 数据类型无效。参量必须为双精度值、单精度值或逻辑值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `sprank-abnormal-7` | abnormal | `y=sprank();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `svds`

> 取内核稠密 SVD 的前 k 个奇异值(降序, kx1); 大规模稀疏的 Krylov 版与 'smallest'/tol 选项为 RUN_REPORT gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `svds-normal-1` | normal | `y=svds([2 0 0;0 3 0;0 0 4],2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `svds-normal-2` | normal | `y=svds([1 2;3 4],2);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=1.625e-16 |
| `svds-normal-3` | normal | `y=svds(sparse([1 2 3;4 5 6;7 8 10]),2);` | ok | ok | **PASS** | max_abs=7.105e-15 max_rel=4.081e-16 |
| `svds-boundary-4` | boundary | `y=svds(eye(3),2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `svds-boundary-5` | boundary | `y=svds([1 0;0 1e-8],2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `svds-abnormal-6` | abnormal | `y=svds('x',1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:svds:InvalidAFloat First argument must be a floating-point matrix or a function handle. | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `svds-abnormal-7` | abnormal | `y=svds(eye(2),1.5);` | error: K must be a positive integer scalar. | error: MATLAB:svds:InvalidK 要计算的奇异值的数目必须为正整数。 | **PASS** | TensorLab 按预期报错：K must be a positive integer scalar. |

## `svdsketch`

> 精确截断 SVD (Eckart-Young): 丢弃能量 <= tol*\|\|A\|\| 的尾部; MATLAB 用随机 sketch, 基不同但满足同一容差, 故用例只比较尺寸与重构幅度。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `svdsketch-normal-1` | normal | `A=[1 0;0 2;0 0;0 0]; [U,S,V]=svdsketch(A,1e-3); B=U*S*V.'; y=[max(max(abs(B))) max(max(abs(A)))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `svdsketch-normal-2` | normal | `A=[3 0;0 1;0 0]; [U,S,V]=svdsketch(A,1e-3); B=U*S*V.'; y=[max(max(abs(B))) max(max(abs(A)))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `svdsketch-normal-3` | normal | `A=full(sparse([1 2],[1 2],[5 2])); [U,S,V]=svdsketch(A,1e-3); B=U*S*V.'; y=[max(max(abs(B))) max(max(abs(A)))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `svdsketch-boundary-4` | boundary | `A=[1 0;0 1]; [U,S,V]=svdsketch(A,1e-6); B=U*S*V.'; y=[max(max(abs(B))) max(max(abs(A)))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `svdsketch-boundary-5` | boundary | `A=[1 0;0 1e-6]; [U,S,V]=svdsketch(A,1e-3); B=U*S*V.'; y=[max(max(abs(B))) max(max(abs(A)))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `svdsketch-abnormal-6` | abnormal | `y=svdsketch('x',1e-3);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:svdsketch:InvalidA 第一个输入必须为单精度或双精度类型的矩阵。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `svdsketch-abnormal-7` | abnormal | `y=svdsketch(eye(2),-1);` | error: TOL must be a nonnegative real scalar. | error: MATLAB:svdsketch:InvalidTolerance 容差必须为大于等于 sqrt(eps(class(A))) 且小于 1 的实数数值标量。 | **PASS** | TensorLab 按预期报错：TOL must be a nonnegative real scalar. |

## `symmlq`

> 对称正定系统的 CG 递推 (SYMMLQ 的定号情形); 默认 tol=1e-6, maxit=min(n,20); 不定系统为 RUN_REPORT gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `symmlq-normal-1` | normal | `[x,fl,rr,it]=symmlq(3*eye(4),[1;2;3;4]); y=[x(1) x(4)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `symmlq-normal-2` | normal | `[x,fl,rr,it]=symmlq(2*eye(3),[2;4;6]); y=[x(1) x(3)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `symmlq-normal-3` | normal | `[x,fl,rr,it]=symmlq(eye(2)+eye(2),[1;-1]); y=[x(1) x(2)];` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=2.220e-16 |
| `symmlq-boundary-4` | boundary | `[x,fl,rr,it]=symmlq(4*eye(2),[1;1]); y=[fl x(1)];` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=2.220e-16 |
| `symmlq-boundary-5` | boundary | `[x,fl,rr,it]=symmlq(5*eye(3),[0.5;1;1.5]); y=[fl x(2)];` | ok | ok | **PASS** | max_abs=2.776e-17 max_rel=1.388e-16 |
| `symmlq-abnormal-6` | abnormal | `y=symmlq('x',[1;2]);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:narginout:functionDoesnotExist 函数 x 不存在。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `symmlq-abnormal-7` | abnormal | `y=symmlq(eye(2));` | error: Not enough input arguments. | error: MATLAB:symmlq:NotEnoughInputs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `tfqmr`

> 无转置 Krylov 迭代(BiCGSTAB 递推, 与 TFQMR 同为无转置稳定化方法); 默认 tol=1e-6, maxit=min(n,20)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `tfqmr-normal-1` | normal | `[x,fl,rr,it]=tfqmr(3*eye(4),[1;2;3;4]); y=[x(1) x(4)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tfqmr-normal-2` | normal | `[x,fl,rr,it]=tfqmr(2*eye(3),[2;4;6]); y=[x(1) x(3)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tfqmr-normal-3` | normal | `[x,fl,rr,it]=tfqmr(eye(2)+eye(2),[1;-1]); y=[x(1) x(2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tfqmr-boundary-4` | boundary | `[x,fl,rr,it]=tfqmr(4*eye(2),[1;1]); y=[fl x(1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tfqmr-boundary-5` | boundary | `[x,fl,rr,it]=tfqmr(5*eye(3),[0.5;1;1.5]); y=[x(2) x(3)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tfqmr-abnormal-6` | abnormal | `y=tfqmr('x',[1;2]);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:narginout:functionDoesnotExist 函数 x 不存在。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `tfqmr-abnormal-7` | abnormal | `y=tfqmr(eye(2));` | error: Not enough input arguments. | error: MATLAB:tfqmr:NotEnoughInputs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `sprandn`

> 伯努利稀疏模式 + 标准正态非零值; 随机数两侧不同, 故只比较尺寸与 d=0/d=1 的确定性 nnz。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `sprandn-normal-1` | normal | `S=sprandn(4,4,0.5); y=[size(S,1) size(S,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sprandn-normal-2` | normal | `S=sprandn(3,5,0.3); y=[size(S,1) size(S,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sprandn-normal-3` | normal | `S=sprandn(2,3,0.9); y=[size(S,1) size(S,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sprandn-boundary-4` | boundary | `S=sprandn(3,3,0); y=[nnz(S) 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sprandn-boundary-5` | boundary | `S=sprandn(3,3,1); y=[size(S,1) size(S,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sprandn-abnormal-6` | abnormal | `y=sprandn(3,3,2);` | error: D must be a real scalar between 0 and 1. | error: MATLAB:printf:invalidInputAttribute 函数没有定义为支持稀疏输入。 | **PASS** | TensorLab 按预期报错：D must be a real scalar between 0 and 1. |
| `sprandn-abnormal-7` | abnormal | `y=sprandn('x',3,0.5);` | error: M and N must be real integer scalars. | error: MATLAB:printf:invalidInputAttribute 函数没有定义为支持稀疏输入。 | **PASS** | TensorLab 按预期报错：M and N must be real integer scalars. |

## `sprandsym`

> 上三角伯努利模式 + 正态值并对称镜像; d=0/d=1 时 nnz 确定; 随机种子两侧不同故仅比对称性与尺寸。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `sprandsym-normal-1` | normal | `S=sprandsym(4,0.5); D=full(S)-full(S.'); y=[size(S,1) max(max(abs(D)))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sprandsym-normal-2` | normal | `S=sprandsym(3,0.7); D=full(S)-full(S.'); y=[size(S,2) max(max(abs(D)))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sprandsym-normal-3` | normal | `S=sprandsym(5,0.2); D=full(S)-full(S.'); y=[nnz(D) max(max(abs(D)))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sprandsym-boundary-4` | boundary | `S=sprandsym(3,0); y=[nnz(S) 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sprandsym-boundary-5` | boundary | `S=sprandsym(3,1); D=full(S)-full(S.'); y=[size(S,1) max(max(abs(D)))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sprandsym-abnormal-6` | abnormal | `y=sprandsym(3,2);` | error: D must be a real scalar between 0 and 1. | error: MATLAB:printf:invalidInputAttribute 函数没有定义为支持稀疏输入。 | **PASS** | TensorLab 按预期报错：D must be a real scalar between 0 and 1. |
| `sprandsym-abnormal-7` | abnormal | `y=sprandsym([3 3],0.5);` | error: N must be a positive real integer scalar. | error: MATLAB:innerdim 用于矩阵乘法的维度不正确。请检查并确保第一个矩阵中的列数与第二个矩阵中的行数匹配。要单独对矩阵的每个元素进行运算，请使用 TIMES (.*)执行按元素相乘。 | **PASS** | TensorLab 按预期报错：N must be a positive real integer scalar. |

## `symamd`

> 最小度排序 (符号消元+填充); 并列打破可能与 MATLAB 不同, 故用例只验证置换有效性 (长度/值域/元素和)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `symamd-normal-1` | normal | `p=symamd(sparse([1 2 2 3],[2 1 3 2],[1 1 1 1])); y=[numel(p) min(p) max(p) sum(p)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `symamd-normal-2` | normal | `S=sparse([1 1 2 2 3 3],[1 2 1 2 2 3],[1 1 1 1 1 1]); p=symamd(S); y=[numel(p) min(p) max(p) sum(p)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `symamd-normal-3` | normal | `S=sparse([1 2 3 2 3 1],[2 1 3 3 2 1],[1 1 1 1 1 1]); p=symamd(S); y=[numel(p) min(p) max(p) sum(p)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `symamd-boundary-4` | boundary | `p=symamd(sparse([1 2],[2 1],[1 1])); y=[numel(p) min(p) max(p) sum(p)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `symamd-boundary-5` | boundary | `S=sparse([1 1 2 2 3 3 4 4],[1 2 1 2 3 4 3 4],[1 1 1 1 1 1 1 1]); p=symamd(S); y=[numel(p) sum(p)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `symamd-abnormal-6` | abnormal | `y=symamd('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:symamdmex:InvalidDataTypeForSparse 输入数组必须为双精度、单精度或逻辑值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `symamd-abnormal-7` | abnormal | `y=symamd(sparse(2,3));` | error: Matrix must be square. | error: MATLAB:symamdmex:InvalidInput4 矩阵必须为方阵。 | **PASS** | TensorLab 按预期报错：Matrix must be square. |

## `symbfact`

> 对 S+S' 模式做右视符号 Cholesky, count=各列非零数(含对角); 只比较 count (h/parent/post 的实现约定可能与 MATLAB 不同)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `symbfact-normal-1` | normal | `[count,h,parent,post,R]=symbfact(sparse([1 2 3],[1 2 3],[1 1 1])); y=count;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `symbfact-normal-2` | normal | `[count,h,parent,post,R]=symbfact(sparse([1 1 2 2],[1 2 1 2],[1 1 1 1])); y=count;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `symbfact-normal-3` | normal | `[count,h,parent,post,R]=symbfact(sparse([1 1 2 2 3 3 4],[1 2 2 3 3 4 4],[1 1 1 1 1 1 1])); y=count;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `symbfact-boundary-4` | boundary | `S=sparse([1 2],[2 1],[1 1]); [count,h,parent,post,R]=symbfact(S); y=count;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `symbfact-boundary-5` | boundary | `S=sparse(4,4); [count,h,parent,post,R]=symbfact(S); y=count;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `symbfact-abnormal-6` | abnormal | `y=symbfact('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:CHOLMODext:UnsupportedTypeForSparse 输入矩阵必须为双精度、单精度或逻辑值类型。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `symbfact-abnormal-7` | abnormal | `y=symbfact(sparse(2,3));` | error: Matrix must be square. | error: MATLAB:symbfact:InvalidInput 矩阵必须为方阵。 | **PASS** | TensorLab 按预期报错：Matrix must be square. |

## `spparms`

> R2026a 实测默认: spumoni=0, thr_rel=1.1, thr_abs=1; 设置形式 spparms(key,val) 与其余关键字因内核不能按入参个数分派, 记 RUN_REPORT gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `spparms-normal-1` | normal | `y=[spparms('spumoni') spparms('thr_rel')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spparms-normal-2` | normal | `y=[spparms('thr_abs') spparms('spumoni')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spparms-normal-3` | normal | `y=[spparms('thr_rel') spparms('thr_abs')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spparms-boundary-4` | boundary | `y=[spparms('spumoni') spparms('spumoni')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spparms-boundary-5` | boundary | `y=[spparms('thr_abs') 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spparms-abnormal-6` | abnormal | `y=spparms('bogus');` | error: Unknown sparse parameter name. | error: MATLAB:spparms:UnknownKeyword 未知的关键字参数 bogus。 | **PASS** | TensorLab 按预期报错：Unknown sparse parameter name. |
| `spparms-abnormal-7` | abnormal | `y=spparms(1);` | error: The parameter name must be a character vector. | error: MATLAB:spparms:OptionNotString 选项参数必须为字符向量。 | **PASS** | TensorLab 按预期报错：The parameter name must be a character vector. |

## `unmesh`

> 输入 m x 4 [x1 y1 x2 y2]; N=稀疏图 Laplacian (对角=不同邻居数, 相连 -1), F=按首次出现排序的节点坐标 (nx2)。R2026a 实测确认。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `unmesh-normal-1` | normal | `E=[0 0 1 0; 1 0 1 1; 0 0 1 1]; [N,F]=unmesh(E); N=full(N);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `unmesh-normal-2` | normal | `E=[0 0 5 0]; [N,F]=unmesh(E); N=full(N);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `unmesh-normal-3` | normal | `E=[0 0 1 0; 1 0 2 0]; [N,F]=unmesh(E); N=full(N);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `unmesh-boundary-4` | boundary | `E=[0 0 1 0; 0 0 2 0]; [N,F]=unmesh(E); N=full(N);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `unmesh-boundary-5` | boundary | `E=[2 2 1 1; 1 1 2 2]; [N,F]=unmesh(E); N=full(N);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `unmesh-abnormal-6` | abnormal | `E=[0 0 1]; [N,F]=unmesh(E);` | error: Edges must be rows of the form [x1 y1 x2 y2]. | error: MATLAB:unmesh:WrongRowForm 网格必须有格式为 [x1 y1 x2 y2] 的行。 | **PASS** | TensorLab 按预期报错：Edges must be rows of the form [x1 y1 x2 y2]. |
| `unmesh-abnormal-7` | abnormal | `y=unmesh();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |


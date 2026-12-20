# TensorLab 自写 m 函数测试报告

- 日期：2026-12-09
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261209-205108/`；日志 `target/toolbox-tests/last-run-20261209-205108.log`；逐函数 exit/elapsed `run-trace-functions-20261209-205108.json`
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
| 函数 | 3 |
| 用例 | 21 |
| PASS | 15 |
| FAIL | 0 |
| WARN | 1 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 0 |
| SKIP | 5 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 15 + FAIL 0 + WARN 1 + KNOWN 0 + KNOWN-CASE 0 + SKIP 5 + TIMEOUT 0 + CRASH 0 = **21**；分母（本轮用例数）= **21** ⇒ 相等 ✅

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
| numerics | 3 | 21 | 15 | 0 | 0 | 0 | 1 | 0 | 0 | 5 |

## `btri`

> btri 是 TensorLab 专属函数（MATLAB 无对应实现），按 toolbox-testing-guide §0.2 置 matlab:false → 正常/临界用例判定 SKIP；用例自带解析解断言（b=A*xe ⇒ 精确解 xe，解错即抛 error 计 FAIL）。临界覆盖 nb=1（单块稠密回代）与 nb=2（最少多块）；nb=N（q=1）不可用：RunMat 0.6.2 的标量不是张量（K2），inv/切片读在 1x1 块上退化为标量后无法参与块区间读取，属内核限制，生产路径 solve_species 的 nb=nz、q=nr>1 不受影响。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `btri-normal-1` | normal | `D=[4 -1;-1 4]; El=-eye(2); Fu=-eye(2); A2=zeros(6,6); A2(1:2,1:2)=D; A2(1:2,3:4)=Fu; A2(3:4,1:2)=El; A2(3:4,3:4)=D; A2(3:4,5:6)=Fu; A2(5:6,3:4)=El; A2(5:6,5:6)=D; xe=(1:6)'; b2=A2*xe; x=btri(A2,b2,3); err=sqrt(sum((reshape(x,6,1)-xe).^2)); if err>1e-10; error('tl:test','btri block solve mismatch'); end;` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `btri-normal-2` | normal | `D3=4*eye(3)-diag(ones(2,1),1)-diag(ones(2,1),-1); El=[1 0.5 0;0.5 1 0.5;0 0.5 1]; Fu=[-1 0.2 0;0.2 -1 0.2;0 0.2 -1]; A3=zeros(6,6); A3(1:3,1:3)=D3; A3(1:3,4:6)=Fu; A3(4:6,1:3)=El; A3(4:6,4:6)=D3; xe3=(2:2:12)'; b3=A3*xe3; x=btri(A3,b3,2); err=sqrt(sum((reshape(x,6,1)-xe3).^2)); if err>1e-10; error('tl:test','btri asymmetric block solve mismatch'); end;` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `btri-normal-3` | normal | `D3=4*eye(3)-diag(ones(2,1),1)-diag(ones(2,1),-1); El=[1 0.5 0;0.5 1 0.5;0 0.5 1]; Fu=[-1 0.2 0;0.2 -1 0.2;0 0.2 -1]; A9=zeros(9,9); A9(1:3,1:3)=D3; A9(1:3,4:6)=Fu; A9(4:6,1:3)=El; A9(4:6,4:6)=D3; A9(4:6,7:9)=Fu; A9(7:9,4:6)=El; A9(7:9,7:9)=D3; xe9=(1:9)'; b9=A9*xe9; x=btri(A9,b9,3); err=sqrt(sum((reshape(x,9,1)-xe9).^2)); if err>1e-10; error('tl:test','btri three-block solve mismatch'); end;` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `btri-boundary-4` | boundary | `A1=zeros(4,4); A1(1:2,1:2)=[4 -1;-1 4]; A1(1:2,3:4)=[0.5 0;0 0.5]; A1(3:4,1:2)=[0.5 0;0 0.5]; A1(3:4,3:4)=[3 1;1 3]; xe=(1:4)'; b1=A1*xe; x=btri(A1,b1,1); err=sqrt(sum((reshape(x,4,1)-xe).^2)); if err>1e-10; error('tl:test','btri single-block solve mismatch'); end;` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `btri-boundary-5` | boundary | `Ab=zeros(4,4); Ab(1:2,1:2)=[4 -1;-1 4]; Ab(1:2,3:4)=[0.5 0;0 -1]; Ab(3:4,1:2)=[1 0.25;0 1]; Ab(3:4,3:4)=[3 2;2 3]; xe=(4:-1:1)'; bb=Ab*xe; x=btri(Ab,bb,2); err=sqrt(sum((reshape(x,4,1)-xe).^2)); if err>1e-10; error('tl:test','btri two-block solve mismatch'); end;` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `btri-abnormal-6` | abnormal | `A=ones(2,3); b=[1;1]; x=btri(A,b,1);` | error: btri requires a square matrix | N/A | **PASS** | TensorLab 按预期报错：btri requires a square matrix |
| `btri-abnormal-7` | abnormal | `D=[4 -1;-1 4]; A=zeros(6,6); A(1:2,1:2)=D; A(3:4,3:4)=D; A(5:6,5:6)=D; b=ones(6,1); x=btri(A,b,4);` | error: btri: block count must divide N | N/A | **PASS** | TensorLab 按预期报错：btri: block count must divide N |

## `gmres`

> 参数序覆盖 gmres(A,b) / (A,b,restart) / (A,b,restart,tol) / (A,b,restart,tol,maxit) / (A,b,restart,tol,maxit,x0)；flag 与 relres 合成 fs=[flag,relres] 进入比对（实测 RunMat 0.6.2 对标量做 v=x(:) 报 K2「Slicing only supported on tensors」，标量不能单独当 compare 变量），iter（1x2）单独比对。停止规则与 MATLAB 对齐：周期内用 Hessenberg QR（Givens）的最小二乘残差估计 \|g(j+1)\| ≤ tol*\|\|b\|\| 立即切断当前周期，iter=[outer, 最后一个周期的内迭代数]；三条正常用例的 Krylov 维数为 3/6/4，双端在同一内迭代处停止（iter=[1 3] / [1 6] / [1 4]）。maxit=1 用例把 flag=1、relres≈8.8e-2、iter=[1 3] 钉死。第 6 位在本项目是 x0（MATLAB 同位是预条件子 M1，本版本未实现预条件子）→ MATLAB 侧预期报错，该例判定 WARN。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `gmres-normal-1` | normal | `[x,flag,relres,iter]=gmres(A5,b5); fs=[flag,relres];` | ok | ok | **PASS** | max_abs=2.674e-16 max_rel=1.000e+0 |
| `gmres-normal-2` | normal | `[x,flag,relres,iter]=gmres(A6,b6,6,1e-12); fs=[flag,relres];` | ok | ok | **PASS** | max_abs=7.105e-15 max_rel=1.000e+0 |
| `gmres-normal-3` | normal | `[x,flag,relres,iter]=gmres(A4,b4,4); fs=[flag,relres];` | ok | ok | **PASS** | max_abs=1.110e-15 max_rel=1.000e+0 |
| `gmres-boundary-4` | boundary | `[x,flag,relres,iter]=gmres(A6,b6,3,1e-10,1); fs=[flag,relres];` | ok | ok | **PASS** | max_abs=6.217e-15 max_rel=1.199e-15 |
| `gmres-boundary-5` | boundary | `[x,flag,relres,iter]=gmres(A5,b5,3,1e-12,20,x0); fs=[flag,relres];` | ok | error: MATLAB:gmres:PreConditioner1Size 预条件子必须是大小为 5 的方阵才能与问题大小匹配。 | **WARN** | MATLAB 报错：MATLAB:gmres:PreConditioner1Size 预条件子必须是大小为 5 的方阵才能与问题大小匹配。 |
| `gmres-abnormal-6` | abnormal | `[x,flag,relres,iter]=gmres([1 2 3;4 5 6],[1;2]);` | error: gmres requires a square matrix | error: MATLAB:gmres:SquareMatrix 矩阵必须为方阵。 | **PASS** | TensorLab 按预期报错：gmres requires a square matrix |
| `gmres-abnormal-7` | abnormal | `[x,flag,relres,iter]=gmres(A5,[1;2;3]);` | error: gmres: b must have N rows | error: MATLAB:gmres:VectorSize 右侧必须是长度为 5 的列向量才能与系数矩阵匹配。 | **PASS** | TensorLab 按预期报错：gmres: b must have N rows |

## `pcg`

> 签名覆盖 MATLAB 兼容的 (A,b) / (A,b,tol) / (A,b,tol,maxit)；本项目的 x0 在第 5 位（MATLAB 同位是预条件子 M1，未实现），不写进对比用例。flag/relres/iter 合成 fs=[flag,relres,iter] 进入比对（iter 是标量，K2 下不能单独走 v=x(:) 协议）。各用例的停止迭代数由残差历史唯一确定（A5+b=ones 的 Krylov 维数为 3、A6 为 6；maxit=2 用例在残差 3.9e-1 处被截断），故 x/relres/iter 可逐值比较；单位阵用例 CG 恰好 1 步精确收敛（x=b、relres=0、iter=1）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `pcg-normal-1` | normal | `[x,flag,relres,iter]=pcg(A5,b5); fs=[flag,relres,iter];` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=1.155e-16 |
| `pcg-normal-2` | normal | `[x,flag,relres,iter]=pcg(A6,b6,1e-12); fs=[flag,relres,iter];` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=1.686e-16 |
| `pcg-normal-3` | normal | `[x,flag,relres,iter]=pcg(A5,b5,1e-12,10); fs=[flag,relres,iter];` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=1.155e-16 |
| `pcg-boundary-4` | boundary | `[x,flag,relres,iter]=pcg(A6,b6,1e-12,2); fs=[flag,relres,iter];` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=1.645e-16 |
| `pcg-boundary-5` | boundary | `[x,flag,relres,iter]=pcg(eye(5),(1:5)'); fs=[flag,relres,iter];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pcg-abnormal-6` | abnormal | `[x,flag,relres,iter]=pcg([1 2 3;4 5 6],[1;2]);` | error: pcg requires a square matrix | error: MATLAB:pcg:NonSquareMatrix 矩阵必须为方阵。 | **PASS** | TensorLab 按预期报错：pcg requires a square matrix |
| `pcg-abnormal-7` | abnormal | `[x,flag,relres,iter]=pcg(A5,[1;2;3]);` | error: pcg: b must have N rows | error: MATLAB:pcg:RSHsizeMatchCoeffMatrix 右侧必须是长度为 5 的列向量才能与系数矩阵匹配。 | **PASS** | TensorLab 按预期报错：pcg: b must have N rows |


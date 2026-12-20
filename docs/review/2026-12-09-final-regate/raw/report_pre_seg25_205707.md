# TensorLab 自写 m 函数测试报告

- 日期：2026-12-09
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261209-205238/`；日志 `target/toolbox-tests/last-run-20261209-205238.log`；逐函数 exit/elapsed `run-trace-functions-20261209-205238.json`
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
| 函数 | 10 |
| 用例 | 74 |
| PASS | 43 |
| FAIL | 2 |
| WARN | 5 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 0 |
| SKIP | 24 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 43 + FAIL 2 + WARN 5 + KNOWN 0 + KNOWN-CASE 0 + SKIP 24 + TIMEOUT 0 + CRASH 0 = **74**；分母（本轮用例数）= **74** ⇒ 相等 ✅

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
| optimization | 10 | 74 | 43 | 2 | 0 | 0 | 5 | 0 | 0 | 24 |

## `optimget`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `optimget-normal-1` | normal | `v=optimget(opts,'MaxIter');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `optimget-normal-2` | normal | `v=optimget(opts,'TolX');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `optimget-normal-3` | normal | `v=optimget(opts,'MaxIter',42);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `optimget-boundary-4` | boundary | `v=optimget(opts,'TolX',0);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `optimget-boundary-5` | boundary | `v=optimget(opts,'TolX',[]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `optimget-boundary-6` | boundary | `v=optimget([],'MaxIter',7);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `optimget-abnormal-7` | abnormal | `v=optimget(opts,'Missing');` | error: option name not recognized; see optimset for the list of valid option names | error: MATLAB:optimget:InvalidPropName 选项名称 'Missing' 无法识别。有关可能值，请参阅 OPTIMSET。 | **PASS** | TensorLab 按预期报错：option name not recognized; see optimset for the list of valid option names |

## `fminsearch`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `fminsearch-normal-1` | normal | `fun=@(x) (x(1)-1)^2+(x(2)+2)^2; [x,fval]=fminsearch(fun,[0;0]);` | ok | ok | **PASS** | max_abs=4.620e-5 max_rel=1.000e+0 |
| `fminsearch-normal-2` | normal | `fun=@(x) 100*(x(2)-x(1)^2)^2+(1-x(1))^2; [x,fval]=fminsearch(fun,[-1.2;1]);` | ok | ok | **PASS** | max_abs=4.222e-5 max_rel=1.000e+0 |
| `fminsearch-normal-3` | normal | `fun=@(x) sum((x-[1;2;3]).^2); [x,fval]=fminsearch(fun,[0;0;0]);` | ok | ok | **PASS** | max_abs=4.318e-5 max_rel=1.000e+0 |
| `fminsearch-boundary-4` | boundary | `fun=@(x) (x(1)-1)^2+(x(2)+2)^2; [x,fval]=fminsearch(fun,[0;0]);` | ok | ok | **PASS** | max_abs=4.620e-5 max_rel=1.000e+0 |
| `fminsearch-boundary-5` | boundary | `fun=@(x) (x(1)-1)^2+(x(2)+2)^2; [x,fval]=fminsearch(fun,[-10;-10]);` | ok | ok | **PASS** | max_abs=2.198e-5 max_rel=1.000e+0 |
| `fminsearch-abnormal-6` | abnormal | `fun=@(x) x^2; [x,fval]=fminsearch(fun,0);` | error: x0 must have at least 2 elements (use fminbnd for 1-D) | ok | **WARN** | TensorLab 按预期报错：x0 must have at least 2 elements (use fminbnd for 1-D)；MATLAB 接受了该输入 |
| `fminsearch-abnormal-7` | abnormal | `fun=@(x) sum(x.^2); [x,fval]=fminsearch(fun,[]);` | error: x0 must have at least 2 elements (use fminbnd for 1-D) | ok | **WARN** | TensorLab 按预期报错：x0 must have at least 2 elements (use fminbnd for 1-D)；MATLAB 接受了该输入 |

## `lsqnonneg`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `lsqnonneg-normal-1` | normal | `C=[1 0;0 1;1 1]; d=[1;2;3]; x=lsqnonneg(C,d);` | ok | ok | **PASS** | max_abs=1.110e-15 max_rel=5.551e-16 |
| `lsqnonneg-normal-2` | normal | `C=[1 2;3 4;5 6]; d=[1;0;1]; x=lsqnonneg(C,d);` | ok | ok | **PASS** | max_abs=2.776e-17 max_rel=1.943e-16 |
| `lsqnonneg-normal-3` | normal | `C=[1 0 0;0 1 0;0 0 1]; d=[-1;2;-3]; x=lsqnonneg(C,d);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lsqnonneg-boundary-4` | boundary | `C=1; d=2; x=lsqnonneg(C,d);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lsqnonneg-boundary-5` | boundary | `C=ones(6,2); d=(1:6)'; x=lsqnonneg(C,d);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lsqnonneg-abnormal-6` | abnormal | `C=[]; d=[]; x=lsqnonneg(C,d);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `lsqnonneg-abnormal-7` | abnormal | `C=[1 2;3 4]; d=[1]; x=lsqnonneg(C,d);` | error: product of dimensions (2) must equal numel(A) (1) | error: MATLAB:dimagree 矩阵维度必须一致。 | **PASS** | TensorLab 按预期报错：product of dimensions (2) must equal numel(A) (1) |

## `fmincon`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `fmincon-normal-1` | normal | `fun=@(x) (x(1)-1)^2+(x(2)-2)^2; [x,fval,ef]=fmincon(fun,[0;0],[],[],[],[],[],[],[],[]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fmincon-normal-2` | normal | `fun=@(x) (x(1)-1)^2+(x(2)-2)^2; [x,fval,ef]=fmincon(fun,[0;0],[1 1],1,[],[],[],[],[],[]);` | ok | ok | **PASS** | max_abs=2.325e-6 max_rel=1.162e-6 |
| `fmincon-normal-3` | normal | `fun=@(x) (x(1)-5)^2+(x(2)+1)^2; [x,fval,ef]=fmincon(fun,[0;0],[],[],[],[],[0;0],[2;2],[],[]);` | ok | ok | **PASS** | max_abs=2.001e-7 max_rel=2.503e-8 |
| `fmincon-boundary-4` | boundary | `fun=@(x) (x-3)^2; [x,fval,ef]=fmincon(fun,0,[],[],[],[],0,10,[],[]);` | ok | ok | **PASS** | max_abs=1.283e-8 max_rel=1.000e+0 |
| `fmincon-boundary-5` | boundary | `fun=@(x) (x(1)-1)^2+(x(2)-2)^2; [x,fval,ef]=fmincon(fun,[0;0],[],[],[],[],[0;0],[1;1],[],[]);` | ok | ok | **FAIL** | x: abs=9.183e-4 rel=9.183e-4 |
| `fmincon-abnormal-6` | abnormal | `fun=@(x) sum(x.^2); [x,fval,ef]=fmincon(fun,[],[],[],[],[],[],[],[],[]);` | error: initial point x0 must not be empty | error: optimlib:fmincon:EmptyX 初始点必须非空。 | **PASS** | TensorLab 按预期报错：initial point x0 must not be empty |
| `fmincon-abnormal-7` | abnormal | `fun=@(x) sum(x.^2); [x,fval,ef]=fmincon(fun,[0;0],[],[],[],[],[2;2],[0;0],[],[]);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `lsqlin`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `lsqlin-normal-1` | normal | `C=[1 0;0 1;1 1]; d=[1;2;3]; [x,resnorm,r,ef]=lsqlin(C,d,[],[],[],[],[],[],[],[]);` | ok | ok | **PASS** | max_abs=1.110e-15 max_rel=6.385e+0 |
| `lsqlin-normal-2` | normal | `C=[1 2;3 4;5 6]; d=[1;0;1]; [x,resnorm,r,ef]=lsqlin(C,d,[],[],[],[],[0;0],[1;1],[],[]);` | ok | ok | **PASS** | max_abs=2.411e-8 max_rel=1.687e-7 |
| `lsqlin-normal-3` | normal | `C=[1 0;0 1]; d=[2;3]; [x,resnorm,r,ef]=lsqlin(C,d,[1 1],4,[],[],[],[],[],[]);` | ok | ok | **PASS** | max_abs=9.160e-9 max_rel=1.832e-8 |
| `lsqlin-boundary-4` | boundary | `C=1; d=2; [x,resnorm,r,ef]=lsqlin(C,d,[],[],[],[],[],[],[],[]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lsqlin-boundary-5` | boundary | `C=ones(6,2); d=(1:6)'; [x,resnorm,r,ef]=lsqlin(C,d,[],[],[],[],[],[],[],[]);` | ok | ok | **FAIL** | x: abs=1.750e+0 rel=5.000e-1 |
| `lsqlin-abnormal-6` | abnormal | `C=[]; d=[]; [x,resnorm,r,ef]=lsqlin(C,d,[],[],[],[],[],[],[],[]);` | error: the first two arguments must not be empty | error: optimlib:lsqlin:FirstTwoArgsEmpty LSQLIN 的前两个参数不能为空矩阵。 | **PASS** | TensorLab 按预期报错：the first two arguments must not be empty |
| `lsqlin-abnormal-7` | abnormal | `C=[1 0;0 1]; d=[1;2]; [x,resnorm,r,ef]=lsqlin(C,d,[],[],[],[],[2;2],[0;0],[],[]);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `intlinprog`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `intlinprog-normal-1` | normal | `f=[-1;-2]; intcon=[1;2]; [x,fval,ef,out]=intlinprog(f,intcon,[1 1],4,[],[],[0;0],[2;2],[]);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=2.220e-16 |
| `intlinprog-normal-2` | normal | `f=[1;2]; intcon=[1]; [x,fval,ef,out]=intlinprog(f,intcon,[1 1],3,[],[],[0;0],[3;3],[]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `intlinprog-normal-3` | normal | `f=[-3;-2;-1]; intcon=[1;2;3]; [x,fval,ef,out]=intlinprog(f,intcon,[1 1 1],5,[],[],[0;0;0],[3;3;3],[]);` | ok | ok | **PASS** | max_abs=2.220e-15 max_rel=7.401e-16 |
| `intlinprog-boundary-4` | boundary | `f=-1; intcon=1; [x,fval,ef,out]=intlinprog(f,intcon,[],[],[],[],0,3,[]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `intlinprog-boundary-5` | boundary | `f=[-1;-2]; intcon=[1;2]; [x,fval,ef,out]=intlinprog(f,intcon,[1 1],2,[],[],[0;0],[2;2],[]);` | ok | ok | **PASS** | max_abs=1.776e-15 max_rel=4.441e-16 |
| `intlinprog-abnormal-6` | abnormal | `f=[-1]; intcon=[0]; [x,fval,ef,out]=intlinprog(f,intcon,[],[],[],[],[],[]);` | error: Index out of bounds | error: optim:intlinprog:IntegerConstraint:NonPositiveIntegerInput 'Integer' 参数的值无效。 整数约束中的每个索引都必须为正整数。 | **PASS** | TensorLab 按预期报错：Index out of bounds |
| `intlinprog-abnormal-7` | abnormal | `f=[-1]; intcon=[2]; [x,fval,ef,out]=intlinprog(f,intcon,[],[],[],[],[],[]);` | error: Index out of bounds | error: optim:intlinprog:IntegerConstraint:IntegerIndexOutOfBounds 整数约束中的每个索引必须为范围 [1 numVars] ([1 1])内的整数。 | **PASS** | TensorLab 按预期报错：Index out of bounds |

## `ga`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ga-normal-1` | normal | `fun=@tl_testobj_quad2; [x,fval]=ga(fun,2,[],[],[],[],[],[],[],[]);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `ga-normal-2` | normal | `fun=@tl_testobj_quad2; [x,fval]=ga(fun,2,[],[],[],[],[-2;-2],[2;2],[],[]);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `ga-normal-3` | normal | `fun=@tl_testobj_quad3; [x,fval]=ga(fun,3,[],[],[],[],[],[],[],[]);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `ga-boundary-4` | boundary | `fun=@tl_testobj_scalar1; [x,fval]=ga(fun,1,[],[],[],[],[],[],[],[]);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `ga-boundary-5` | boundary | `fun=@tl_testobj_quad2; [x,fval]=ga(fun,2,[],[],[],[],[0;0],[1;1],[],[]);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `ga-boundary-6` | boundary | `fun=@tl_testobj_quad2; [x,fval]=ga(fun,2,[],[],[],[],[1;1],[1;1],[],[]);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `ga-abnormal-7` | abnormal | `fun=@(x) sum(x.^2); [x,fval]=ga(fun,0);` | error: Not enough input arguments. | N/A | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `ga-abnormal-8` | abnormal | `fun=@(x) sum(x.^2); [x,fval]=ga(fun,2,[],[],[],[],[2;2],[0;0]);` | error: lower bounds must not exceed upper bounds | N/A | **PASS** | TensorLab 按预期报错：lower bounds must not exceed upper bounds |

## `particleswarm`

> 随机源冻结（2026-12-07，用户裁决批次 TL-CASES-SEED-AND-MOVE）：boundary 首条（id particleswarm-boundary-4）改为用例内显式 rng(1)。实测同一脚本连跑 3 次 x/fval 逐位相同——TensorLab 1.0001473359653925 / 2.1707886698144191e-08；MATLAB R2026a（同样 rng(1)）0.99999324989575256 / 4.5563907351359126e-11，亦 3/3 相同。不加种子时 TensorLab 也确定（默认固定种子，连跑 3 次 2.0002307377320467 / 2.0000001597197028）——加种子是为了钉死随机流、不依赖默认种子，不是修不稳定。注意两点：① 两侧 rand 流不同（rng(42) 后首个 rand：TensorLab 0.6800231656097514 / MATLAB 0.37454011884736249）；② 本实现按 x=gbest'（列向量，见 toolbox/optim_batch/particleswarm.m:77）返回，MATLAB 按行向量返回，nvars>=2 时形状不一致（推断，未逐例实测）。故本组维持 matlab:false：判 SKIP＝未校验，不得当作「两侧一致」。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `particleswarm-normal-1` | normal | `fun=@(x) sum((x-[1;2]).^2); [x,fval]=particleswarm(fun,2);` | ok | N/A | **SKIP** | 未与 MATLAB 对比：本实现输出形状与 R2026a 不同（x=gbest' 列向量 vs 行向量）+ 算法实现不同（本实现为固定 12 粒子/50 代简化 PSO），本轮不纳入对拍（口径选择，非缺工具箱），登记 V2.0；MATLAB 侧 exist('particleswarm')=2、Global Optimization Toolbox 26.1 在位，详见 docs/gaps.md … |
| `particleswarm-normal-2` | normal | `fun=@(x) sum((x-[1;2]).^2); [x,fval]=particleswarm(fun,2,[-2;-2],[2;2]);` | ok | N/A | **SKIP** | 未与 MATLAB 对比：本实现输出形状与 R2026a 不同（x=gbest' 列向量 vs 行向量）+ 算法实现不同（本实现为固定 12 粒子/50 代简化 PSO），本轮不纳入对拍（口径选择，非缺工具箱），登记 V2.0；MATLAB 侧 exist('particleswarm')=2、Global Optimization Toolbox 26.1 在位，详见 docs/gaps.md … |
| `particleswarm-normal-3` | normal | `fun=@(x) sum((x-[1;2;3]).^2); [x,fval]=particleswarm(fun,3);` | ok | N/A | **SKIP** | 未与 MATLAB 对比：本实现输出形状与 R2026a 不同（x=gbest' 列向量 vs 行向量）+ 算法实现不同（本实现为固定 12 粒子/50 代简化 PSO），本轮不纳入对拍（口径选择，非缺工具箱），登记 V2.0；MATLAB 侧 exist('particleswarm')=2、Global Optimization Toolbox 26.1 在位，详见 docs/gaps.md … |
| `particleswarm-boundary-4` | boundary | `rng(1); fun=@(x) (x-1)^2; [x,fval]=particleswarm(fun,1);` | ok | N/A | **SKIP** | 未与 MATLAB 对比：本实现输出形状与 R2026a 不同（x=gbest' 列向量 vs 行向量）+ 算法实现不同（本实现为固定 12 粒子/50 代简化 PSO），本轮不纳入对拍（口径选择，非缺工具箱），登记 V2.0；MATLAB 侧 exist('particleswarm')=2、Global Optimization Toolbox 26.1 在位，详见 docs/gaps.md … |
| `particleswarm-boundary-5` | boundary | `fun=@(x) sum((x-[1;2]).^2); [x,fval]=particleswarm(fun,2,[0;0],[1;1]);` | ok | N/A | **SKIP** | 未与 MATLAB 对比：本实现输出形状与 R2026a 不同（x=gbest' 列向量 vs 行向量）+ 算法实现不同（本实现为固定 12 粒子/50 代简化 PSO），本轮不纳入对拍（口径选择，非缺工具箱），登记 V2.0；MATLAB 侧 exist('particleswarm')=2、Global Optimization Toolbox 26.1 在位，详见 docs/gaps.md … |
| `particleswarm-boundary-6` | boundary | `fun=@tl_testobj_quad2; [x,fval]=particleswarm(fun,2,[1;1],[1;1]);` | ok | N/A | **SKIP** | 未与 MATLAB 对比：本实现输出形状与 R2026a 不同（x=gbest' 列向量 vs 行向量）+ 算法实现不同（本实现为固定 12 粒子/50 代简化 PSO），本轮不纳入对拍（口径选择，非缺工具箱），登记 V2.0；MATLAB 侧 exist('particleswarm')=2、Global Optimization Toolbox 26.1 在位，详见 docs/gaps.md … |
| `particleswarm-abnormal-7` | abnormal | `fun=@(x) sum(x.^2); [x,fval]=particleswarm(fun,0);` | error: nvars must be a positive integer scalar | N/A | **PASS** | TensorLab 按预期报错：nvars must be a positive integer scalar |
| `particleswarm-abnormal-8` | abnormal | `fun=@(x) sum(x.^2); [x,fval]=particleswarm(fun,2,[2;2],[0;0]);` | error: lower bounds must not exceed upper bounds | N/A | **PASS** | TensorLab 按预期报错：lower bounds must not exceed upper bounds |

## `patternsearch`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `patternsearch-normal-1` | normal | `fun=@(x) sum((x-[1;2]).^2); [x,fval]=patternsearch(fun,[0;0]);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `patternsearch-normal-2` | normal | `fun=@(x) sum((x-[1;2]).^2); [x,fval]=patternsearch(fun,[0;0],[],[],[],[],[-2;-2],[2;2]);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `patternsearch-normal-3` | normal | `fun=@(x) sum((x-[1;2;3]).^2); [x,fval]=patternsearch(fun,[0;0;0]);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `patternsearch-boundary-4` | boundary | `fun=@(x) (x-1)^2; [x,fval]=patternsearch(fun,0);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `patternsearch-boundary-5` | boundary | `fun=@(x) sum((x-[1;2]).^2); [x,fval]=patternsearch(fun,[0;0],[],[],[],[],[0;0],[1;1]);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `patternsearch-boundary-6` | boundary | `fun=@tl_testobj_quad2; [x,fval]=patternsearch(fun,[0;0],[],[],[],[],[1;1],[1;1]);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `patternsearch-abnormal-7` | abnormal | `fun=@(x) sum(x.^2); [x,fval]=patternsearch(fun,[]);` | error: you must provide an initial point | N/A | **PASS** | TensorLab 按预期报错：you must provide an initial point |
| `patternsearch-abnormal-8` | abnormal | `fun=@(x) sum(x.^2); [x,fval]=patternsearch(fun,[0;0],[],[],[],[],[2;2],[0;0]);` | error: lower bounds must not exceed upper bounds | N/A | **PASS** | TensorLab 按预期报错：lower bounds must not exceed upper bounds |

## `simulannealbnd`

> 随机源冻结（2026-12-07，用户裁决批次 TL-CASES-SEED-AND-MOVE）：abnormal 首条（id simulannealbnd-abnormal-7，x0=[]）按批次要求加 rng(1)。⚠ 本条的判定与随机流无关，且 TensorLab 侧行为随上下文不稳定（2026-12-07 实测三态）：① 脚本首条即调用 → 报 Not enough input arguments.；② 前面有 clear; → 报 minus: array sizes are not compatible for broadcasting: non-singleton dimension mismatch (0 vs 2)，加 rng(1) 后同一错变成 (0 vs 3)（维度数随随机流变）；③ 先跑过 particleswarm 用例再调用 → 不报错，返回 x=[]、fval=0。MATLAB R2026a 稳定报 globaloptim:simulannealcommon:initialPoint「You must provide an initial point.」（3/3）。因此本条的 abnormal PASS 只是「按预期报错」的桶规则命中，不等于与 MATLAB 对齐，真实缺陷是空 x0 未按 MATLAB 语义校验。加种子只为口径统一（凡涉及随机流的用例一律钉死），不改变判定。（2026-12-07 15:0x 复核：e1.m/c11.m 同形态复跑逐条复现上述①②；另写一份 6 条 case 的矩阵脚本则全部返回正常值 ⇒ 结果由脚本形态/工作区状态决定，未能归因到单一语句，故按「不可稳定复现」登记，归因见 TL-TRIAGE-SIMULANNEAL，证据 docs/review/2026-12-07-globalopt-v20-evidence/）

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `simulannealbnd-normal-1` | normal | `fun=@tl_testobj_quad2; [x,fval]=simulannealbnd(fun,[0;0],[],[],[]);` | ok | N/A | **SKIP** | 未与 MATLAB 对比：本实现输出形状与 R2026a 不同（x=xb 列向量 vs 行向量）+ 算法实现不同（本实现为固定迭代步长几何降温的简化实现，无 MaxStallIterations/FunctionTolerance 停止准则），本轮不纳入对拍（口径选择，非缺工具箱），登记 V2.0；MATLAB 侧 exist('simulannealbnd')=2、Global Optimiza… |
| `simulannealbnd-normal-2` | normal | `fun=@tl_testobj_quad2; [x,fval]=simulannealbnd(fun,[0;0],[-2;-2],[2;2],[]);` | ok | N/A | **SKIP** | 未与 MATLAB 对比：本实现输出形状与 R2026a 不同（x=xb 列向量 vs 行向量）+ 算法实现不同（本实现为固定迭代步长几何降温的简化实现，无 MaxStallIterations/FunctionTolerance 停止准则），本轮不纳入对拍（口径选择，非缺工具箱），登记 V2.0；MATLAB 侧 exist('simulannealbnd')=2、Global Optimiza… |
| `simulannealbnd-normal-3` | normal | `fun=@tl_testobj_quad3; [x,fval]=simulannealbnd(fun,[0;0;0],[],[],[]);` | ok | N/A | **SKIP** | 未与 MATLAB 对比：本实现输出形状与 R2026a 不同（x=xb 列向量 vs 行向量）+ 算法实现不同（本实现为固定迭代步长几何降温的简化实现，无 MaxStallIterations/FunctionTolerance 停止准则），本轮不纳入对拍（口径选择，非缺工具箱），登记 V2.0；MATLAB 侧 exist('simulannealbnd')=2、Global Optimiza… |
| `simulannealbnd-boundary-4` | boundary | `fun=@(x) (x-1)^2; [x,fval]=simulannealbnd(fun,0);` | error: Not enough input arguments. | N/A | **SKIP** | TensorLab 报错，但本用例无 MATLAB 对照（matlab:false），报错不可判对错：Not enough input arguments.；未与 MATLAB 对比：本实现输出形状与 R2026a 不同（x=xb 列向量 vs 行向量）+ 算法实现不同（本实现为固定迭代步长几何降温的简化实现，无 MaxStallIterations/FunctionTolerance 停止准则）… |
| `simulannealbnd-boundary-5` | boundary | `fun=@tl_testobj_quad2; [x,fval]=simulannealbnd(fun,[0;0],[0;0],[1;1],[]);` | ok | N/A | **SKIP** | 未与 MATLAB 对比：本实现输出形状与 R2026a 不同（x=xb 列向量 vs 行向量）+ 算法实现不同（本实现为固定迭代步长几何降温的简化实现，无 MaxStallIterations/FunctionTolerance 停止准则），本轮不纳入对拍（口径选择，非缺工具箱），登记 V2.0；MATLAB 侧 exist('simulannealbnd')=2、Global Optimiza… |
| `simulannealbnd-boundary-6` | boundary | `fun=@tl_testobj_quad2; [x,fval]=simulannealbnd(fun,[0;0],[1;1],[1;1],[]);` | ok | N/A | **SKIP** | 未与 MATLAB 对比：本实现输出形状与 R2026a 不同（x=xb 列向量 vs 行向量）+ 算法实现不同（本实现为固定迭代步长几何降温的简化实现，无 MaxStallIterations/FunctionTolerance 停止准则），本轮不纳入对拍（口径选择，非缺工具箱），登记 V2.0；MATLAB 侧 exist('simulannealbnd')=2、Global Optimiza… |
| `simulannealbnd-abnormal-7` | abnormal | `rng(1); fun=@(x) sum(x.^2); [x,fval]=simulannealbnd(fun,[]);` | error: minus: array sizes are not compatible for broadcasting: broadcast: non-singleton dimension mismatch (dimension 1: 0 vs 2) | N/A | **PASS** | TensorLab 按预期报错：minus: array sizes are not compatible for broadcasting: broadcast: non-singleton dimension mismatch (dimension 1: 0 vs 2) |
| `simulannealbnd-abnormal-8` | abnormal | `fun=@(x) sum(x.^2); [x,fval]=simulannealbnd(fun,[0;0],[2;2],[0;0]);` | error: lower bounds must not exceed upper bounds | N/A | **PASS** | TensorLab 按预期报错：lower bounds must not exceed upper bounds |


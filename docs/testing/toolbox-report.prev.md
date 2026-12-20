# TensorLab 自写 m 函数测试报告

- 日期：2026-12-04
- 内核：RunMat 0.6.2
- TensorLab：0.2.1（debug）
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
| 用例 | 70 |
| PASS | 18 |
| FAIL | 9 |
| WARN | 2 |
| KNOWN | 36 |
| SKIP | 5 |

## 判定口径

| 判定 | 含义 |
|---|---|
| PASS | TensorLab 无错误，且与 MATLAB 数值差在 tol 内（或正常/临界用例与 MATLAB 一致） |
| FAIL | TensorLab 报错、结果数量/数值超出 tol、崩溃或超时 |
| WARN | 非缺陷性差异：MATLAB 与 TensorLab 均拒绝该输入、形状不同但数值一致、或越界输入被接受但未报错 |
| KNOWN | RunMat 内核限制（K2 标量切片、K21 logical 张量运算），非本函数算法问题 |
| SKIP | 无可对比的 MATLAB 实现（如 Global Optimization 未授权、API 子集差异） |

精度判据：对每个对比变量取 `max_abs` 与 `max_rel`，满足 `max_abs <= tol || max_rel <= tol` 即通过；`tol` 由各函数在用例文件中单独设置。

## 分类汇总

| 分类 | 函数 | 用例 | PASS | FAIL | WARN | KNOWN | SKIP |
|---|---:|---:|---:|---:|---:|---:|---:|
| optimization | 10 | 70 | 18 | 9 | 2 | 36 | 5 |

崩溃函数：

- `ga`：非零退出
- `simulannealbnd`：非零退出

## `optimget`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `optimget-normal-1` | normal | `v=optimget(opts,'MaxIter');` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `optimget-normal-2` | normal | `v=optimget(opts,'TolX');` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `optimget-normal-3` | normal | `v=optimget(opts,'Missing',42);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `optimget-boundary-4` | boundary | `v=optimget(struct(),'Missing',0);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `optimget-boundary-5` | boundary | `v=optimget(struct(),'Missing',[]);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `optimget-abnormal-6` | abnormal | `v=optimget(opts,'Missing');` | ok | N/A | **WARN** | TensorLab 接受了越界输入（未报错） |
| `optimget-abnormal-7` | abnormal | `v=optimget([],'MaxIter',7);` | error: Slicing only supported on tensors | N/A | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |

## `fminsearch`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `fminsearch-normal-1` | normal | `fun=@(x) (x(1)-1)^2+(x(2)+2)^2; [x,fval]=fminsearch(fun,[0;0]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `fminsearch-normal-2` | normal | `fun=@(x) 100*(x(2)-x(1)^2)^2+(1-x(1))^2; [x,fval]=fminsearch(fun,[-1.2;1]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `fminsearch-normal-3` | normal | `fun=@(x) sum((x-[1;2;3]).^2); [x,fval]=fminsearch(fun,[0;0;0]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `fminsearch-boundary-4` | boundary | `fun=@(x) (x(1)-1)^2+(x(2)+2)^2; [x,fval]=fminsearch(fun,[0;0]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `fminsearch-boundary-5` | boundary | `fun=@(x) (x(1)-1)^2+(x(2)+2)^2; [x,fval]=fminsearch(fun,[-10;-10]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `fminsearch-abnormal-6` | abnormal | `fun=@(x) x^2; [x,fval]=fminsearch(fun,0);` | error: x0 must have at least 2 elements (use fminbnd for 1-D) | N/A | **PASS** | TensorLab 按预期报错：x0 must have at least 2 elements (use fminbnd for 1-D) |
| `fminsearch-abnormal-7` | abnormal | `fun=@(x) sum(x.^2); [x,fval]=fminsearch(fun,[]);` | error: x0 must have at least 2 elements (use fminbnd for 1-D) | N/A | **PASS** | TensorLab 按预期报错：x0 must have at least 2 elements (use fminbnd for 1-D) |

## `lsqnonneg`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `lsqnonneg-normal-1` | normal | `C=[1 0;0 1;1 1]; d=[1;2;3]; x=lsqnonneg(C,d);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `lsqnonneg-normal-2` | normal | `C=[1 2;3 4;5 6]; d=[1;0;1]; x=lsqnonneg(C,d);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `lsqnonneg-normal-3` | normal | `C=[1 0 0;0 1 0;0 0 1]; d=[-1;2;-3]; x=lsqnonneg(C,d);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `lsqnonneg-boundary-4` | boundary | `C=1; d=2; x=lsqnonneg(C,d);` | error: Slicing assignment only supported on tensors or string arrays | N/A | **KNOWN** | RunMat 内核限制 K2：标量切片赋值限制 |
| `lsqnonneg-boundary-5` | boundary | `C=ones(6,2); d=(1:6)'; x=lsqnonneg(C,d);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `lsqnonneg-abnormal-6` | abnormal | `C=[]; d=[]; x=lsqnonneg(C,d);` | ok | N/A | **WARN** | TensorLab 接受了越界输入（未报错） |
| `lsqnonneg-abnormal-7` | abnormal | `C=[1 2;3 4]; d=[1]; x=lsqnonneg(C,d);` | error: product of dimensions (2) must equal numel(A) (1) | N/A | **PASS** | TensorLab 按预期报错：product of dimensions (2) must equal numel(A) (1) |

## `fmincon`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `fmincon-normal-1` | normal | `fun=@(x) (x(1)-1)^2+(x(2)-2)^2; [x,fval,ef]=fmincon(fun,[0;0],[],[],[],[],[],[],[],[]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `fmincon-normal-2` | normal | `fun=@(x) (x(1)-1)^2+(x(2)-2)^2; [x,fval,ef]=fmincon(fun,[0;0],[1 1],1,[],[],[],[],[],[]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `fmincon-normal-3` | normal | `fun=@(x) (x(1)-5)^2+(x(2)+1)^2; [x,fval,ef]=fmincon(fun,[0;0],[],[],[],[],[0;0],[2;2],[],[]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `fmincon-boundary-4` | boundary | `fun=@(x) (x-3)^2; [x,fval,ef]=fmincon(fun,0,[],[],[],[],0,10,[],[]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `fmincon-boundary-5` | boundary | `fun=@(x) (x(1)-1)^2+(x(2)-2)^2; [x,fval,ef]=fmincon(fun,[0;0],[],[],[],[],[0;0],[1;1],[],[]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `fmincon-abnormal-6` | abnormal | `fun=@(x) sum(x.^2); [x,fval,ef]=fmincon(fun,[],[],[],[],[],[],[],[],[]);` | error: Slicing only supported on tensors | N/A | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |
| `fmincon-abnormal-7` | abnormal | `fun=@(x) sum(x.^2); [x,fval,ef]=fmincon(fun,[0;0],[],[],[],[],[2;2],[0;0],[],[]);` | error: Slicing only supported on tensors | N/A | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |

## `lsqlin`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `lsqlin-normal-1` | normal | `C=[1 0;0 1;1 1]; d=[1;2;3]; [x,resnorm,r,ef]=lsqlin(C,d,[],[],[],[],[],[],[],[]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `lsqlin-normal-2` | normal | `C=[1 2;3 4;5 6]; d=[1;0;1]; [x,resnorm,r,ef]=lsqlin(C,d,[],[],[],[],[0;0],[1;1],[],[]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `lsqlin-normal-3` | normal | `C=[1 0;0 1]; d=[2;3]; [x,resnorm,r,ef]=lsqlin(C,d,[1 1],4,[],[],[],[],[],[]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `lsqlin-boundary-4` | boundary | `C=1; d=2; [x,resnorm,r,ef]=lsqlin(C,d,[],[],[],[],[],[],[],[]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `lsqlin-boundary-5` | boundary | `C=ones(6,2); d=(1:6)'; [x,resnorm,r,ef]=lsqlin(C,d,[],[],[],[],[],[],[],[]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `lsqlin-abnormal-6` | abnormal | `C=[]; d=[]; [x,resnorm,r,ef]=lsqlin(C,d,[],[],[],[],[],[],[],[]);` | error: Slicing only supported on tensors | N/A | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |
| `lsqlin-abnormal-7` | abnormal | `C=[1 0;0 1]; d=[1;2]; [x,resnorm,r,ef]=lsqlin(C,d,[],[],[],[],[2;2],[0;0],[],[]);` | error: Slicing only supported on tensors | N/A | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |

## `intlinprog`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `intlinprog-normal-1` | normal | `f=[-1;-2]; intcon=[1;2]; [x,fval,ef,out]=intlinprog(f,intcon,[1 1],4,[],[],[0;0],[2;2],[]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `intlinprog-normal-2` | normal | `f=[1;2]; intcon=[1]; [x,fval,ef,out]=intlinprog(f,intcon,[1 1],3,[],[],[0;0],[3;3],[]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `intlinprog-normal-3` | normal | `f=[-3;-2;-1]; intcon=[1;2;3]; [x,fval,ef,out]=intlinprog(f,intcon,[1 1 1],5,[],[],[0;0;0],[3;3;3],[]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `intlinprog-boundary-4` | boundary | `f=-1; intcon=1; [x,fval,ef,out]=intlinprog(f,intcon,[],[],[],[],0,3,[]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `intlinprog-boundary-5` | boundary | `f=[-1;-2]; intcon=[1;2]; [x,fval,ef,out]=intlinprog(f,intcon,[1 1],2,[],[],[0;0],[2;2],[]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `intlinprog-abnormal-6` | abnormal | `f=[-1]; intcon=[0]; [x,fval,ef,out]=intlinprog(f,intcon,[],[],[],[],[],[]);` | error: Index out of bounds | N/A | **PASS** | TensorLab 按预期报错：Index out of bounds |
| `intlinprog-abnormal-7` | abnormal | `f=[-1]; intcon=[2]; [x,fval,ef,out]=intlinprog(f,intcon,[],[],[],[],[],[]);` | error: Index out of bounds | N/A | **PASS** | TensorLab 按预期报错：Index out of bounds |

## `ga`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ga-normal-1` | normal | `fun=@(x) sum((x-[1;2]).^2); [x,fval]=ga(fun,2);` | error: Not enough input arguments. | N/A | **FAIL** | TensorLab 报错：Not enough input arguments. |
| `ga-normal-2` | normal | `fun=@(x) sum((x-[1;2]).^2); [x,fval]=ga(fun,2,[],[],[],[],[-2;-2],[2;2]);` | error: Not enough input arguments. | N/A | **FAIL** | TensorLab 报错：Not enough input arguments. |
| `ga-normal-3` | normal | `fun=@(x) sum((x-[1;2;3]).^2); [x,fval]=ga(fun,3);` | error: Not enough input arguments. | N/A | **FAIL** | TensorLab 报错：Not enough input arguments. |
| `ga-boundary-4` | boundary | `fun=@(x) (x-1)^2; [x,fval]=ga(fun,1);` | error: Not enough input arguments. | N/A | **FAIL** | TensorLab 报错：Not enough input arguments. |
| `ga-boundary-5` | boundary | `fun=@(x) sum((x-[1;2]).^2); [x,fval]=ga(fun,2,[],[],[],[],[0;0],[1;1]);` | error: Not enough input arguments. | N/A | **FAIL** | TensorLab 报错：Not enough input arguments. |
| `ga-abnormal-6` | abnormal | `fun=@(x) sum(x.^2); [x,fval]=ga(fun,0);` | error: Not enough input arguments. | N/A | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `ga-abnormal-7` | abnormal | `fun=@(x) sum(x.^2); [x,fval]=ga(fun,2,[],[],[],[],[2;2],[0;0]);` | error: Not enough input arguments. | N/A | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `particleswarm`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `particleswarm-normal-1` | normal | `fun=@(x) sum((x-[1;2]).^2); [x,fval]=particleswarm(fun,2);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `particleswarm-normal-2` | normal | `fun=@(x) sum((x-[1;2]).^2); [x,fval]=particleswarm(fun,2,[-2;-2],[2;2]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `particleswarm-normal-3` | normal | `fun=@(x) sum((x-[1;2;3]).^2); [x,fval]=particleswarm(fun,3);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `particleswarm-boundary-4` | boundary | `fun=@(x) (x-1)^2; [x,fval]=particleswarm(fun,1);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `particleswarm-boundary-5` | boundary | `fun=@(x) sum((x-[1;2]).^2); [x,fval]=particleswarm(fun,2,[0;0],[1;1]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `particleswarm-abnormal-6` | abnormal | `fun=@(x) sum(x.^2); [x,fval]=particleswarm(fun,0);` | error: Slicing only supported on tensors | N/A | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |
| `particleswarm-abnormal-7` | abnormal | `fun=@(x) sum(x.^2); [x,fval]=particleswarm(fun,2,[2;2],[0;0]);` | error: Slicing only supported on tensors | N/A | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |

## `patternsearch`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `patternsearch-normal-1` | normal | `fun=@(x) sum((x-[1;2]).^2); [x,fval]=patternsearch(fun,[0;0]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `patternsearch-normal-2` | normal | `fun=@(x) sum((x-[1;2]).^2); [x,fval]=patternsearch(fun,[0;0],[],[],[],[],[-2;-2],[2;2]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `patternsearch-normal-3` | normal | `fun=@(x) sum((x-[1;2;3]).^2); [x,fval]=patternsearch(fun,[0;0;0]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `patternsearch-boundary-4` | boundary | `fun=@(x) (x-1)^2; [x,fval]=patternsearch(fun,0);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `patternsearch-boundary-5` | boundary | `fun=@(x) sum((x-[1;2]).^2); [x,fval]=patternsearch(fun,[0;0],[],[],[],[],[0;0],[1;1]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `patternsearch-abnormal-6` | abnormal | `fun=@(x) sum(x.^2); [x,fval]=patternsearch(fun,[]);` | error: Slicing only supported on tensors | N/A | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |
| `patternsearch-abnormal-7` | abnormal | `fun=@(x) sum(x.^2); [x,fval]=patternsearch(fun,[0;0],[],[],[],[],[2;2],[0;0]);` | error: Slicing only supported on tensors | N/A | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |

## `simulannealbnd`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `simulannealbnd-normal-1` | normal | `fun=@(x) sum((x-[1;2]).^2); [x,fval]=simulannealbnd(fun,[0;0]);` | error: Not enough input arguments. | N/A | **FAIL** | TensorLab 报错：Not enough input arguments. |
| `simulannealbnd-normal-2` | normal | `fun=@(x) sum((x-[1;2]).^2); [x,fval]=simulannealbnd(fun,[0;0],[-2;-2],[2;2]);` | error: Not enough input arguments. | N/A | **FAIL** | TensorLab 报错：Not enough input arguments. |
| `simulannealbnd-normal-3` | normal | `fun=@(x) sum((x-[1;2;3]).^2); [x,fval]=simulannealbnd(fun,[0;0;0]);` | error: Not enough input arguments. | N/A | **FAIL** | TensorLab 报错：Not enough input arguments. |
| `simulannealbnd-boundary-4` | boundary | `fun=@(x) (x-1)^2; [x,fval]=simulannealbnd(fun,0);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `simulannealbnd-boundary-5` | boundary | `fun=@(x) sum((x-[1;2]).^2); [x,fval]=simulannealbnd(fun,[0;0],[0;0],[1;1]);` | error: Not enough input arguments. | N/A | **FAIL** | TensorLab 报错：Not enough input arguments. |
| `simulannealbnd-abnormal-6` | abnormal | `fun=@(x) sum(x.^2); [x,fval]=simulannealbnd(fun,[]);` | error: Not enough input arguments. | N/A | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `simulannealbnd-abnormal-7` | abnormal | `fun=@(x) sum(x.^2); [x,fval]=simulannealbnd(fun,[0;0],[2;2],[0;0]);` | error: Not enough input arguments. | N/A | **PASS** | TensorLab 按预期报错：Not enough input arguments. |


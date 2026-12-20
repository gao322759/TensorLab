# TensorLab 自写 m 函数测试报告

- 日期：2026-12-07
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261207-185415/`；日志 `target/toolbox-tests/last-run-20261207-185415.log`；逐函数 exit/elapsed `run-trace-functions-20261207-185415.json`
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

> **本报告是子集运行**：`--only-fn` 限定了 10 个函数，不代表全量结果。

## 汇总

| 指标 | 数量 |
|---|---:|
| 函数 | 10 |
| 用例 | 70 |
| PASS | 20 |
| FAIL | 0 |
| WARN | 0 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 0 |
| SKIP | 50 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 20 + FAIL 0 + WARN 0 + KNOWN 0 + KNOWN-CASE 0 + SKIP 50 + TIMEOUT 0 + CRASH 0 = **70**；分母（本轮用例数）= **70** ⇒ 相等 ✅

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
| funfun | 10 | 70 | 20 | 0 | 0 | 0 | 0 | 0 | 0 | 50 |

## `quadl`

> 复合 Simpson 细网格；tol 选项为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `quadl-normal-1` | normal | `q=quadl(@(x)x.^2,0,1); y=[q q];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `quadl-normal-2` | normal | `q=quadl(@sin,0,pi); y=[q q];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `quadl-normal-3` | normal | `q=quadl(@(x)exp(x),0,1); y=[q q];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `quadl-boundary-4` | boundary | `q=quadl(@(x)x,0,2); y=[q q];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `quadl-boundary-5` | boundary | `q=quadl(@(x)0*x+1,0,1); y=[q q];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `quadl-abnormal-6` | abnormal | `y=quadl(1,0,1);` | error: Index out of bounds | N/A | **PASS** | TensorLab 按预期报错：Index out of bounds |
| `quadl-abnormal-7` | abnormal | `y=quadl(@(x)x.^2);` | error: Not enough input arguments. | N/A | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `quadv`

> 复合 Simpson 细网格；tol 选项为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `quadv-normal-1` | normal | `q=quadv(@(x)x.^2,0,1); y=[q q];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `quadv-normal-2` | normal | `q=quadv(@sin,0,pi); y=[q q];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `quadv-normal-3` | normal | `q=quadv(@(x)exp(-x.^2),0,1); y=[q q];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `quadv-boundary-4` | boundary | `q=quadv(@(x)x,0,2); y=[q q];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `quadv-boundary-5` | boundary | `q=quadv(@(x)0*x+1,0,1); y=[q q];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `quadv-abnormal-6` | abnormal | `y=quadv(1,0,1);` | error: Index out of bounds | N/A | **PASS** | TensorLab 按预期报错：Index out of bounds |
| `quadv-abnormal-7` | abnormal | `y=quadv(@(x)x.^2);` | error: Not enough input arguments. | N/A | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `dblquad`

> legacy 二维积分；tol 为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `dblquad-normal-1` | normal | `q=dblquad(@(x,y)x.*y,0,1,0,1); y=[q 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `dblquad-normal-2` | normal | `q=dblquad(@(x,y)x.^2.*y,0,1,0,2); y=[q 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `dblquad-normal-3` | normal | `q=dblquad(@(x,y)exp(-x.^2-y.^2),0,1,0,1); y=[q 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `dblquad-boundary-4` | boundary | `q=dblquad(@(x,y)ones(size(x)),0,2,0,3); y=[q 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `dblquad-boundary-5` | boundary | `q=dblquad(@(x,y)x+y,0,1,0,2); y=[q 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `dblquad-abnormal-6` | abnormal | `y=dblquad(1,0,1,0,1);` | error: Index out of bounds | N/A | **PASS** | TensorLab 按预期报错：Index out of bounds |
| `dblquad-abnormal-7` | abnormal | `y=dblquad(@(x,y)x.*y,0,1);` | error: Not enough input arguments. | N/A | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `triplequad`

> Z 方向 Simpson 套 (X,Y) 向量化 Simpson；tol 为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `triplequad-normal-1` | normal | `q=triplequad(@(x,y,z)x.*y.*z,0,1,0,1,0,1); y=[q 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `triplequad-normal-2` | normal | `q=triplequad(@(x,y,z)x+y+z,0,1,0,1,0,1); y=[q 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `triplequad-normal-3` | normal | `q=triplequad(@(x,y,z)x.^2.*y.*z,0,1,0,1,0,2); y=[q 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `triplequad-boundary-4` | boundary | `q=triplequad(@(x,y,z)ones(size(x)),0,2,0,3,0,1); y=[q 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `triplequad-boundary-5` | boundary | `q=triplequad(@(x,y,z)x.*z,0,1,0,1,0,1); y=[q 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `triplequad-abnormal-6` | abnormal | `y=triplequad(1,0,1,0,1,0,1);` | error: Index out of bounds | N/A | **PASS** | TensorLab 按预期报错：Index out of bounds |
| `triplequad-abnormal-7` | abnormal | `y=triplequad(@(x,y,z)x.*y.*z,0,1,0,1);` | error: Not enough input arguments. | N/A | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `integral3`

> Z 方向 Simpson 套 (X,Y) 向量化 Simpson；tol/waypoint 选项为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `integral3-normal-1` | normal | `q=integral3(@(x,y,z)x.*y.*z,0,1,0,1,0,1); y=[q 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `integral3-normal-2` | normal | `q=integral3(@(x,y,z)x+y+z,0,1,0,1,0,1); y=[q 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `integral3-normal-3` | normal | `q=integral3(@(x,y,z)x.^2.*y.*z,0,1,0,1,0,2); y=[q 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `integral3-boundary-4` | boundary | `q=integral3(@(x,y,z)ones(size(x)),0,2,0,3,0,1); y=[q 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `integral3-boundary-5` | boundary | `q=integral3(@(x,y,z)x.*z,0,1,0,1,0,1); y=[q 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `integral3-abnormal-6` | abnormal | `y=integral3(1,0,1,0,1,0,1);` | error: Index out of bounds | N/A | **PASS** | TensorLab 按预期报错：Index out of bounds |
| `integral3-abnormal-7` | abnormal | `y=integral3(@(x,y,z)x.*y.*z,0,1,0,1);` | error: Not enough input arguments. | N/A | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `ode15i`

> **内核 builtin（新增）**：全隐式 f(t,y,yp)=0 的**隐式中点法**（2 阶、A 稳定）+ 步加倍 Richardson 误差（(细−粗)/3），隐式方程用带阻尼 Newton（对 y 的残差 Jacobian 由「扰动 y1 → 同时更新 yp=(y1−y0)/h 与中点」前向差分得到）。用例覆盖标量/2-D 线性/非自治、两点 tspan（稠密输出）与反向积分；RelTol=1e-6 下与 MATLAB 比较 tol=1e-4。gap：变阶 BDF、事件函数、'Jacobian'/'Mass' 选项、单输出 solution struct。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ode15i-normal-1` | normal | `[tt,yy]=ode15i(@(t,y,yp) yp+y,0:0.1:1,1,-1,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) tt(end)];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `ode15i-normal-2` | normal | `A=[-2 1;1 -2]; [tt,yy]=ode15i(@(t,y,yp) yp-A*y,0:0.25:2,[1;0],[-2;1],odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end,1) yy(end,2)];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `ode15i-normal-3` | normal | `[tt,yy]=ode15i(@(t,y,yp) yp-sin(t),0:0.2:2,0,0,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(3,1) yy(end,1)];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `ode15i-boundary-4` | boundary | `[tt,yy]=ode15i(@(t,y,yp) yp+y,[0 1],1,-1,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `ode15i-boundary-5` | boundary | `[tt,yy]=ode15i(@(t,y,yp) yp+y,[1 0.75 0.5 0.25 0],1,-exp(-1),odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) tt(end)];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `ode15i-abnormal-6` | abnormal | `y=ode15i(@(t,y,yp) yp+y,[0 1],1);` | error: expected at least 4 args, got 3 | N/A | **PASS** | TensorLab 按预期报错：expected at least 4 args, got 3 |
| `ode15i-abnormal-7` | abnormal | `y=ode15i(@(t,y,yp) yp+y,[0 1],1,-1,odeset('RelTol',1e-6),5);` | error: ode15i: invalid argument: too many input arguments | N/A | **PASS** | TensorLab 按预期报错：ode15i: invalid argument: too many input arguments |

## `deval`

> **内核 builtin（新增）**：对解结构（`bvp4c`/`bvp5c`/`dde23` 等，字段 x/y/yp，bvp5c 的导数存在 `idata.yp`）做三次 Hermite 插值；`[y,yp]=deval(...)` 双输出；第三参为分量索引（1×numel(xint) 行）。R2026a 实测：`deval(sol,0.5)` 返回 n×1、区间外报 `MATLAB:deval:SolOutsideInterval`、零参/单参报 minrhs。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `deval-normal-1` | normal | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); v=deval(sol,0.5); y=[v(1) v(2)];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `deval-normal-2` | normal | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); [v,vp]=deval(sol,[0 0.25 0.5]); y=[v(1,2) v(2,1) vp(1,3)];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `deval-normal-3` | normal | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); c=deval(sol,0.5,2); y=[c 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `deval-boundary-4` | boundary | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); v=deval(sol,[0 1]); y=[v(1,1) v(1,2)];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `deval-boundary-5` | boundary | `sol=dde23(@(t,y,Z)-Z,0.5,1,[0 2],ddeset('RelTol',1e-6,'AbsTol',1e-8)); v=deval(sol,2); y=[v 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `deval-abnormal-6` | abnormal | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); y=deval(sol);` | error: expected at least 2 args, got 1 | N/A | **PASS** | TensorLab 按预期报错：expected at least 2 args, got 1 |
| `deval-abnormal-7` | abnormal | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); y=deval(sol,5);` | error: deval: solution is defined only on the interval of the solution structure: query points must lie inside the solution interval | N/A | **PASS** | TensorLab 按预期报错：deval: solution is defined only on the interval of the solution structure: query points must lie inside the solution interval |

## `ode78`

> **内核 builtin（新增，批 46）**：RK4 子步 Richardson 外推（1,2,4,8 子步、3 级消去 → 7 阶），非 Verner 系数复刻（clean-room；nfevals 与 MATLAB 不同）。用例用 RelTol 1e-8 使两端收敛，再以 1e-6 对比末态（每次回调经 VM，成本高，故意压缩步数）。gap：Events/Mass/非标量 AbsTol/'Jacobian'。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ode78-normal-1` | normal | `[tt,yy]=ode78(@(t,v)-v,[0 1],1,odeset('RelTol',1e-8,'AbsTol',1e-10)); y=[yy(end) 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `ode78-normal-2` | normal | `[tt,yy]=ode78(@(t,v)[v(2);-v(1)],[0 3.141592653589793],[1;0],odeset('RelTol',1e-8,'AbsTol',1e-10)); y=[yy(end,1) yy(end,2)];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `ode78-normal-3` | normal | `[tt,yy]=ode78(@(t,v)-v,[0 0.5 1],1,odeset('RelTol',1e-8,'AbsTol',1e-10)); y=[numel(tt) yy(end)];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `ode78-boundary-4` | boundary | `[tt,yy]=ode78(@(t,v)-v,[0 1],1); y=[yy(end) 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `ode78-boundary-5` | boundary | `[tt,yy]=ode78(@(t,v)-v,[0 1e-6],3,odeset('RelTol',1e-8,'AbsTol',1e-10)); y=[yy(end) 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `ode78-abnormal-6` | abnormal | `y=ode78(@(t,v)-v,[0 1]);` | error: expected at least 3 args, got 2 | N/A | **PASS** | TensorLab 按预期报错：expected at least 3 args, got 2 |
| `ode78-abnormal-7` | abnormal | `y=ode78(@(t,v)-v,[0 1],1,'bad');` | error: ode78: options must be a struct, got CharArray(CharArray { data: ['b', 'a', 'd'], shape: [1, 3], rows: 1, cols: 3 }) | N/A | **PASS** | TensorLab 按预期报错：ode78: options must be a struct, got CharArray(CharArray { data: ['b', 'a', 'd'], shape: [1, 3], rows: 1, cols: 3 }) |

## `ode89`

> **内核 builtin（新增，批 46）**：同 ode78 的 Richardson 外推，4 级消去（1..16 子步）= 8 阶。用例策略同上（注意：ode89 单步 124 次回调，用例已压到最短）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ode89-normal-1` | normal | `[tt,yy]=ode89(@(t,v)-v,[0 1],1,odeset('RelTol',1e-8,'AbsTol',1e-10)); y=[yy(end) 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `ode89-normal-2` | normal | `[tt,yy]=ode89(@(t,v)[v(2);-v(1)],[0 3.141592653589793],[1;0],odeset('RelTol',1e-8,'AbsTol',1e-10)); y=[yy(end,1) yy(end,2)];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `ode89-normal-3` | normal | `[tt,yy]=ode89(@(t,v)-v,[0 0.5 1],1,odeset('RelTol',1e-8,'AbsTol',1e-10)); y=[numel(tt) yy(end)];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `ode89-boundary-4` | boundary | `[tt,yy]=ode89(@(t,v)-v,[0 1],1); y=[yy(end) 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `ode89-boundary-5` | boundary | `[tt,yy]=ode89(@(t,v)-v,[0 1e-6],3,odeset('RelTol',1e-8,'AbsTol',1e-10)); y=[yy(end) 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `ode89-abnormal-6` | abnormal | `y=ode89(@(t,v)-v,[0 1]);` | error: expected at least 3 args, got 2 | N/A | **PASS** | TensorLab 按预期报错：expected at least 3 args, got 2 |
| `ode89-abnormal-7` | abnormal | `y=ode89(@(t,v)-v,[0 1],1,'bad');` | error: ode89: options must be a struct, got CharArray(CharArray { data: ['b', 'a', 'd'], shape: [1, 3], rows: 1, cols: 3 }) | N/A | **PASS** | TensorLab 按预期报错：ode89: options must be a struct, got CharArray(CharArray { data: ['b', 'a', 'd'], shape: [1, 3], rows: 1, cols: 3 }) |

## `odextend`

> **内核 builtin（新增，批 46）**：按 `sol.solver` 复用求解器继续积分；`[]` odefun 复用 `sol.extdata.odefun`；`y0` 覆盖末点状态；tfinal 已在区间内返回原解（R2026a 警告行为）。**依赖单输出解结构**：本批为 ode45/ode23/ode113/ode15s/ode23s/ode23t/ode23tb/ode78/ode89 补了 `sol = odeXX(...)`（solver/extdata/x/y/stats/idata.yp）。**K32 限制**：`s2.x(end)` 这类「字段+end」复合读取会报 `getfield: invalid index element`，用例先 `xx=s2.x;`。gap：MATLAB 的 idata.f3d 稠密输出、extdata.varargin 透传。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `odextend-normal-1` | normal | `s=ode45(@(t,v)-v,[0 1],1,odeset('RelTol',1e-8,'AbsTol',1e-10)); s2=odextend(s,@(t,v)-v,2); xx=s2.x; yy=s2.y; y=[xx(end) yy(end)];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `odextend-normal-2` | normal | `s=ode45(@(t,v)-v,[0 1],1,odeset('RelTol',1e-8,'AbsTol',1e-10)); s2=odextend(s,[],2); yy=s2.y; y=[yy(end) 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `odextend-normal-3` | normal | `s=ode45(@(t,v)-v,[0 1],1,odeset('RelTol',1e-8,'AbsTol',1e-10)); s2=odextend(s,[],2,5); yy=s2.y; y=[yy(end) 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `odextend-boundary-4` | boundary | `s=ode45(@(t,v)-v,[0 1],1,odeset('RelTol',1e-8,'AbsTol',1e-10)); s2=odextend(s,@(t,v)-v,0.5); xx=s2.x; yy=s2.y; y=[xx(end) yy(end)];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `odextend-boundary-5` | boundary | `s=ode78(@(t,v)-v,[0 1],1,odeset('RelTol',1e-8,'AbsTol',1e-10)); s2=odextend(s,@(t,v)-v,2); xx=s2.x; yy=s2.y; y=[xx(end) yy(end)];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `odextend-abnormal-6` | abnormal | `y=odextend();` | error: expected at least 3 args, got 0 | N/A | **PASS** | TensorLab 按预期报错：expected at least 3 args, got 0 |
| `odextend-abnormal-7` | abnormal | `s=ode45(@(t,v)-v,[0 1],1); y=odextend(s,@(t,v)-v,-1);` | error: odextend: solution cannot be extended to the requested final time: solution on [0, 1] cannot be extended to -1 | N/A | **PASS** | TensorLab 按预期报错：odextend: solution cannot be extended to the requested final time: solution on [0, 1] cannot be extended to -1 |


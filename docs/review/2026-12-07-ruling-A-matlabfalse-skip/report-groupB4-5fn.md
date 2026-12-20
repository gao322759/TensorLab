# TensorLab 自写 m 函数测试报告

- 日期：2026-12-07
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261207-185357/`；日志 `target/toolbox-tests/last-run-20261207-185357.log`；逐函数 exit/elapsed `run-trace-functions-20261207-185357.json`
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
| PASS | 9 |
| FAIL | 0 |
| WARN | 1 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 0 |
| SKIP | 25 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 9 + FAIL 0 + WARN 1 + KNOWN 0 + KNOWN-CASE 0 + SKIP 25 + TIMEOUT 0 + CRASH 0 = **35**；分母（本轮用例数）= **35** ⇒ 相等 ✅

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
| funfun | 4 | 28 | 8 | 0 | 0 | 0 | 0 | 0 | 0 | 20 |
| stats | 1 | 7 | 1 | 0 | 0 | 0 | 1 | 0 | 0 | 5 |

## `quadgk`

> 复合 Simpson 细网格（光滑函数约 1e-12）；tol/waypoint/向量输出为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `quadgk-normal-1` | normal | `q=quadgk(@(x)x.^2,0,1); y=[q q];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `quadgk-normal-2` | normal | `q=quadgk(@sin,0,pi); y=[q q];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `quadgk-normal-3` | normal | `q=quadgk(@(x)exp(-x.^2),0,1); y=[q q];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `quadgk-boundary-4` | boundary | `q=quadgk(@(x)x,0,2); y=[q q];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `quadgk-boundary-5` | boundary | `q=quadgk(@(x)0*x+1,0,1); y=[q q];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `quadgk-abnormal-6` | abnormal | `y=quadgk(1,0,1);` | error: Index out of bounds | N/A | **PASS** | TensorLab 按预期报错：Index out of bounds |
| `quadgk-abnormal-7` | abnormal | `y=quadgk(@(x)x.^2);` | error: Not enough input arguments. | N/A | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `integral2`

> 固定细网格向量化 Simpson；签名 (xmin,xmax,ymin,ymax)；tol/ArrayValued 为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `integral2-normal-1` | normal | `q=integral2(@(x,y)x.*y,0,1,0,1); y=[q 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `integral2-normal-2` | normal | `q=integral2(@(x,y)x.^2.*y,0,1,0,2); y=[q 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `integral2-normal-3` | normal | `q=integral2(@(x,y)exp(-x.^2-y.^2),0,1,0,1); y=[q 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `integral2-boundary-4` | boundary | `q=integral2(@(x,y)ones(size(x)),0,2,0,3); y=[q 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `integral2-boundary-5` | boundary | `q=integral2(@(x,y)x+y,0,1,0,2); y=[q 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `integral2-abnormal-6` | abnormal | `y=integral2(1,0,1,0,1);` | error: Index out of bounds | N/A | **PASS** | TensorLab 按预期报错：Index out of bounds |
| `integral2-abnormal-7` | abnormal | `y=integral2(@(x,y)x.*y,0,1);` | error: Not enough input arguments. | N/A | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `quad2d`

> legacy 二维积分；函数型 y 上下限与 tol 为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `quad2d-normal-1` | normal | `q=quad2d(@(x,y)x.*y,0,1,0,1); y=[q 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `quad2d-normal-2` | normal | `q=quad2d(@(x,y)x.^2.*y,0,1,0,2); y=[q 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `quad2d-normal-3` | normal | `q=quad2d(@(x,y)exp(-x.^2-y.^2),0,1,0,1); y=[q 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `quad2d-boundary-4` | boundary | `q=quad2d(@(x,y)ones(size(x)),0,2,0,3); y=[q 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `quad2d-boundary-5` | boundary | `q=quad2d(@(x,y)x+y,0,1,0,2); y=[q 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `quad2d-abnormal-6` | abnormal | `y=quad2d(1,0,1,0,1);` | error: Index out of bounds | N/A | **PASS** | TensorLab 按预期报错：Index out of bounds |
| `quad2d-abnormal-7` | abnormal | `y=quad2d(@(x,y)x.*y,0,1);` | error: Not enough input arguments. | N/A | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `ode45`

> **内核 builtin**（parity 已记为内核命令）：Dormand-Prince 4(5) 自适应 RK，默认 RelTol=1e-3/AbsTol=1e-6，可由 odeset 结构覆盖（本批补白盒覆盖，未新增实现；已核实内核 builtin 优先于同名 toolbox m）。用例用紧容差（RelTol 1e-10）使两端都收敛到 ~1e-10，再以 1e-6 对比末态，避开步长序列差异。gap：tspan 向量（稠密输出）、事件函数、非标量 AbsTol。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ode45-normal-1` | normal | `[tt,yy]=ode45(@(t,v)-v,[0 1],1,odeset('RelTol',1e-10,'AbsTol',1e-12)); y=[yy(end) 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `ode45-normal-2` | normal | `[tt,yy]=ode45(@(t,v)[v(2);-v(1)],[0 6.283185307179586],[1;0],odeset('RelTol',1e-10,'AbsTol',1e-12)); y=[yy(end,1) yy(end,2)];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `ode45-normal-3` | normal | `[tt,yy]=ode45(@(t,v)-v+sin(t),[0 2],0.5,odeset('RelTol',1e-10,'AbsTol',1e-12)); y=[yy(end) 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `ode45-boundary-4` | boundary | `[tt,yy]=ode45(@(t,v)-v,[0 1e-6],3,odeset('RelTol',1e-10,'AbsTol',1e-12)); y=[yy(end) 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `ode45-boundary-5` | boundary | `[tt,yy]=ode45(@(t,v)-v,[0 1],1,odeset('RelTol',1e-10,'AbsTol',1e-12)); y=[size(yy,2) yy(end)];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `ode45-abnormal-6` | abnormal | `y=ode45(@(t,v)-v,[0 1]);` | error: expected at least 3 args, got 2 | N/A | **PASS** | TensorLab 按预期报错：expected at least 3 args, got 2 |
| `ode45-abnormal-7` | abnormal | `y=ode45(@(t,v)-v,[0 1],1,'bad');` | error: ode45: options must be a struct, got CharArray(CharArray { data: ['b', 'a', 'd'], shape: [1, 3], rows: 1, cols: 3 }) | N/A | **PASS** | TensorLab 按预期报错：ode45: options must be a struct, got CharArray(CharArray { data: ['b', 'a', 'd'], shape: [1, 3], rows: 1, cols: 3 }) |

## `nlinfit`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `nlinfit-normal-1` | normal | `beta=nlinfit(X,y,modelfun,beta0);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `nlinfit-normal-2` | normal | `beta=nlinfit(X,2*exp(0.5*X),modelfun,beta0);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `nlinfit-normal-3` | normal | `beta=nlinfit(X,3*exp(-0.2*X),modelfun,[1;0]);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `nlinfit-boundary-4` | boundary | `beta=nlinfit(X(1:3),y(1:3),modelfun,beta0);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `nlinfit-boundary-5` | boundary | `beta=nlinfit((0:9)',2*exp(0.3*(0:9)'),modelfun,beta0);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `nlinfit-abnormal-6` | abnormal | `beta=nlinfit(X,y,modelfun,[0;0]);` | ok | N/A | **WARN** | TensorLab 接受了越界输入（未报错） |
| `nlinfit-abnormal-7` | abnormal | `beta=nlinfit(X,y(1:3),modelfun,beta0);` | error: modelfun must return a vector the same size as y | N/A | **PASS** | TensorLab 按预期报错：modelfun must return a vector the same size as y |


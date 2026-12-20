# TensorLab 自写 m 函数测试报告

- 日期：2026-12-09
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261209-202639/`；日志 `target/toolbox-tests/last-run-20261209-202639.log`；逐函数 exit/elapsed `run-trace-functions-20261209-202639.json`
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
| 函数 | 35 |
| 用例 | 244 |
| PASS | 243 |
| FAIL | 0 |
| WARN | 1 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 0 |
| SKIP | 0 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 243 + FAIL 0 + WARN 1 + KNOWN 0 + KNOWN-CASE 0 + SKIP 0 + TIMEOUT 0 + CRASH 0 = **244**；分母（本轮用例数）= **244** ⇒ 相等 ✅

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
| funfun | 35 | 244 | 243 | 0 | 0 | 0 | 1 | 0 | 0 | 0 |

## `vectorize`

> 在 * / \ ^ 与转置前插入 '.'（已带点的不重复插入）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `vectorize-normal-1` | normal | `y=double(vectorize('x*y'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `vectorize-normal-2` | normal | `y=double(vectorize('a/b'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `vectorize-normal-3` | normal | `y=double(vectorize('x^2'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `vectorize-boundary-4` | boundary | `y=double(vectorize('x.^2'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `vectorize-boundary-5` | boundary | `y=double(vectorize('x*y+z'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `vectorize-abnormal-6` | abnormal | `y=vectorize();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `vectorize-abnormal-7` | abnormal | `y=vectorize(1,2);` | error: semantic function vectorize expected 1 inputs, got 2 | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function vectorize expected 1 inputs, got 2 |

## `quadgk`

> 复合 Simpson 细网格（光滑函数约 1e-12）；tol/waypoint/向量输出为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `quadgk-normal-1` | normal | `q=quadgk(@(x)x.^2,0,1); y=[q q];` | ok | ok | **PASS** | max_abs=1.665e-16 max_rel=4.996e-16 |
| `quadgk-normal-2` | normal | `q=quadgk(@sin,0,pi); y=[q q];` | ok | ok | **PASS** | max_abs=1.081e-12 max_rel=5.403e-13 |
| `quadgk-normal-3` | normal | `q=quadgk(@(x)exp(-x.^2),0,1); y=[q q];` | ok | ok | **PASS** | max_abs=8.993e-15 max_rel=1.204e-14 |
| `quadgk-boundary-4` | boundary | `q=quadgk(@(x)x,0,2); y=[q q];` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=4.441e-16 |
| `quadgk-boundary-5` | boundary | `q=quadgk(@(x)0*x+1,0,1); y=[q q];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `quadgk-abnormal-6` | abnormal | `y=quadgk(1,0,1);` | error: Index out of bounds | error: MATLAB:quadgk:funArgNotHandle 位置 1 处的参数无效。 第一个输入参数必须为函数句柄。 | **PASS** | TensorLab 按预期报错：Index out of bounds |
| `quadgk-abnormal-7` | abnormal | `y=quadgk(@(x)x.^2);` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `quadl`

> 复合 Simpson 细网格；tol 选项为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `quadl-normal-1` | normal | `q=quadl(@(x)x.^2,0,1); y=[q q];` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=3.331e-16 |
| `quadl-normal-2` | normal | `q=quadl(@sin,0,pi); y=[q q];` | ok | ok | **PASS** | max_abs=2.253e-8 max_rel=1.126e-8 |
| `quadl-normal-3` | normal | `q=quadl(@(x)exp(x),0,1); y=[q q];` | ok | ok | **PASS** | max_abs=1.275e-13 max_rel=7.418e-14 |
| `quadl-boundary-4` | boundary | `q=quadl(@(x)x,0,2); y=[q q];` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=2.220e-16 |
| `quadl-boundary-5` | boundary | `q=quadl(@(x)0*x+1,0,1); y=[q q];` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.110e-16 |
| `quadl-abnormal-6` | abnormal | `y=quadl(1,0,1);` | error: Index out of bounds | error: MATLAB:fcnchk:invalidFunctionSpecifier FUN 必须为函数、有效的字符向量表达式或内联函数对象。 | **PASS** | TensorLab 按预期报错：Index out of bounds |
| `quadl-abnormal-7` | abnormal | `y=quadl(@(x)x.^2);` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `quadv`

> 复合 Simpson 细网格；tol 选项为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `quadv-normal-1` | normal | `q=quadv(@(x)x.^2,0,1); y=[q q];` | ok | ok | **PASS** | max_abs=1.665e-16 max_rel=4.996e-16 |
| `quadv-normal-2` | normal | `q=quadv(@sin,0,pi); y=[q q];` | ok | ok | **PASS** | max_abs=3.603e-9 max_rel=1.801e-9 |
| `quadv-normal-3` | normal | `q=quadv(@(x)exp(-x.^2),0,1); y=[q q];` | ok | ok | **PASS** | max_abs=4.791e-8 max_rel=6.416e-8 |
| `quadv-boundary-4` | boundary | `q=quadv(@(x)x,0,2); y=[q q];` | ok | ok | **PASS** | max_abs=6.661e-16 max_rel=3.331e-16 |
| `quadv-boundary-5` | boundary | `q=quadv(@(x)0*x+1,0,1); y=[q q];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `quadv-abnormal-6` | abnormal | `y=quadv(1,0,1);` | error: Index out of bounds | error: MATLAB:fcnchk:invalidFunctionSpecifier FUN 必须为函数、有效的字符向量表达式或内联函数对象。 | **PASS** | TensorLab 按预期报错：Index out of bounds |
| `quadv-abnormal-7` | abnormal | `y=quadv(@(x)x.^2);` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `odeget`

> 读取选项字段；缺省返回 [] 或第三参默认值；未知名报错。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `odeget-normal-1` | normal | `o=odeset('RelTol',1e-6); q=odeget(o,'RelTol'); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `odeget-normal-2` | normal | `q=odeget(struct('RelTol',1e-4),'RelTol'); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `odeget-normal-3` | normal | `q=odeget(struct(),'AbsTol',1e-9); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `odeget-boundary-4` | boundary | `q=odeget(struct(),'AbsTol',0.5); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `odeget-boundary-5` | boundary | `q=odeget(struct('MaxStep',0.2),'MaxStep'); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `odeget-abnormal-6` | abnormal | `y=odeget(struct(),'Bogus');` | error: Unrecognized option name. | error: MATLAB:odeget:InvalidPropName 属性名称 'Bogus' 无法识别。请参阅 ODESET 以了解合法的属性名称。 | **PASS** | TensorLab 按预期报错：Unrecognized option name. |
| `odeget-abnormal-7` | abnormal | `y=odeget();` | error: Not enough input arguments. | error: MATLAB:minrhs 参数列表无效。 函数需要另外 2 个输入。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `odeset`

> 构造名字/值对选项结构；未知名或奇数参数报错。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `odeset-normal-1` | normal | `o=odeset('RelTol',1e-6); y=[o.RelTol 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `odeset-normal-2` | normal | `o=odeset('MaxStep',0.5); y=[o.MaxStep 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `odeset-normal-3` | normal | `o=odeset('RelTol',1e-3,'MaxStep',0.1); y=[o.RelTol o.MaxStep];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `odeset-boundary-4` | boundary | `o=odeset('Refine',4); y=[o.Refine 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `odeset-boundary-5` | boundary | `o=odeset('NormControl','on'); y=[numel(o.NormControl) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `odeset-abnormal-6` | abnormal | `y=odeset('Bogus',1);` | error: Unrecognized option name. | error: MATLAB:odeset:InvalidPropName 属性名称 'Bogus' 无法识别。 | **PASS** | TensorLab 按预期报错：Unrecognized option name. |
| `odeset-abnormal-7` | abnormal | `y=odeset('RelTol');` | error: Options must be specified as name/value pairs. | error: MATLAB:odeset:ArgNameValueMismatch 参数必须以名称-值对组的形式出现。 | **PASS** | TensorLab 按预期报错：Options must be specified as name/value pairs. |

## `bvpget`

> BVP 选项读取；缺省返回 []/默认值；未知名报错。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `bvpget-normal-1` | normal | `b=bvpset('RelTol',1e-4); q=bvpget(b,'RelTol'); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpget-normal-2` | normal | `q=bvpget(struct('Nmax',200),'Nmax'); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpget-normal-3` | normal | `q=bvpget(struct(),'RelTol',0.7); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpget-boundary-4` | boundary | `q=bvpget(struct(),'AbsTol',1e-8); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpget-boundary-5` | boundary | `b=bvpset('Nmax',50); q=bvpget(b,'Nmax'); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpget-abnormal-6` | abnormal | `y=bvpget(struct(),'Bogus');` | error: Unrecognized option name. | error: MATLAB:bvpget:InvalidPropName 属性名称 'Bogus' 无法识别。有关可能值，请参阅 BVPSET。 | **PASS** | TensorLab 按预期报错：Unrecognized option name. |
| `bvpget-abnormal-7` | abnormal | `y=bvpget();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `bvpset`

> BVP 选项构造；未知名/奇数参数报错。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `bvpset-normal-1` | normal | `b=bvpset('RelTol',1e-5); y=[b.RelTol 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpset-normal-2` | normal | `b=bvpset('Nmax',150); y=[b.Nmax 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpset-normal-3` | normal | `b=bvpset('RelTol',1e-3,'Nmax',80); y=[b.RelTol b.Nmax];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpset-boundary-4` | boundary | `b=bvpset('Vectorized','on'); y=[numel(b.Vectorized) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpset-boundary-5` | boundary | `b=bvpset('Stats','off'); y=[numel(b.Stats) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpset-abnormal-6` | abnormal | `y=bvpset('Bogus',1);` | error: Unrecognized option name. | error: MATLAB:bvpset:InvalidPropName 属性名称 'Bogus' 无法识别。 | **PASS** | TensorLab 按预期报错：Unrecognized option name. |
| `bvpset-abnormal-7` | abnormal | `y=bvpset('RelTol');` | error: Options must be specified as name/value pairs. | error: MATLAB:bvpset:ArgNameValueMismatch 参数必须以名称-值对组的形式出现。 | **PASS** | TensorLab 按预期报错：Options must be specified as name/value pairs. |

## `ddeget`

> DDE 选项读取；缺省返回 []/默认值；未知名报错。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ddeget-normal-1` | normal | `d=ddeset('RelTol',1e-2); q=ddeget(d,'RelTol'); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ddeget-normal-2` | normal | `q=ddeget(struct('MaxStep',0.3),'MaxStep'); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ddeget-normal-3` | normal | `q=ddeget(struct(),'AbsTol',1e-7); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ddeget-boundary-4` | boundary | `q=ddeget(struct(),'RelTol',0.9); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ddeget-boundary-5` | boundary | `q=ddeget(struct('Refine',2),'Refine'); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ddeget-abnormal-6` | abnormal | `y=ddeget(struct(),'Bogus');` | error: Unrecognized option name. | error: MATLAB:ddeget:InvalidPropName 属性名称 'Bogus' 无法识别。有关可能值，请参阅 DDESET。 | **PASS** | TensorLab 按预期报错：Unrecognized option name. |
| `ddeget-abnormal-7` | abnormal | `y=ddeget();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `ddeset`

> DDE 选项构造；未知名/奇数参数报错。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ddeset-normal-1` | normal | `d=ddeset('RelTol',1e-2); y=[d.RelTol 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ddeset-normal-2` | normal | `d=ddeset('MaxStep',0.05); y=[d.MaxStep 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ddeset-normal-3` | normal | `d=ddeset('RelTol',1e-3,'MaxStep',0.2); y=[d.RelTol d.MaxStep];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ddeset-boundary-4` | boundary | `d=ddeset('Refine',2); y=[d.Refine 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ddeset-boundary-5` | boundary | `d=ddeset('Stats','off'); y=[numel(d.Stats) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ddeset-abnormal-6` | abnormal | `y=ddeset('Bogus',1);` | error: Unrecognized option name. | error: MATLAB:ddeset:InvalidPropName 属性名称 'Bogus' 无法识别。 | **PASS** | TensorLab 按预期报错：Unrecognized option name. |
| `ddeset-abnormal-7` | abnormal | `y=ddeset('RelTol');` | error: Options must be specified as name/value pairs. | error: MATLAB:ddeset:ArgNameValueMismatch 参数必须以名称-值对组的形式出现。 | **PASS** | TensorLab 按预期报错：Options must be specified as name/value pairs. |

## `integral2`

> 固定细网格向量化 Simpson；签名 (xmin,xmax,ymin,ymax)；tol/ArrayValued 为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `integral2-normal-1` | normal | `q=integral2(@(x,y)x.*y,0,1,0,1); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `integral2-normal-2` | normal | `q=integral2(@(x,y)x.^2.*y,0,1,0,2); y=[q 0];` | ok | ok | **PASS** | max_abs=1.087e-13 max_rel=1.630e-13 |
| `integral2-normal-3` | normal | `q=integral2(@(x,y)exp(-x.^2-y.^2),0,1,0,1); y=[q 0];` | ok | ok | **PASS** | max_abs=6.786e-12 max_rel=1.217e-11 |
| `integral2-boundary-4` | boundary | `q=integral2(@(x,y)ones(size(x)),0,2,0,3); y=[q 0];` | ok | ok | **PASS** | max_abs=1.865e-14 max_rel=3.109e-15 |
| `integral2-boundary-5` | boundary | `q=integral2(@(x,y)x+y,0,1,0,2); y=[q 0];` | ok | ok | **PASS** | max_abs=1.776e-15 max_rel=5.921e-16 |
| `integral2-abnormal-6` | abnormal | `y=integral2(1,0,1,0,1);` | error: Index out of bounds | error: MATLAB:integral2:invalidIntegrand 第一个输入参数必须为函数句柄。 | **PASS** | TensorLab 按预期报错：Index out of bounds |
| `integral2-abnormal-7` | abnormal | `y=integral2(@(x,y)x.*y,0,1);` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `quad2d`

> legacy 二维积分；函数型 y 上下限与 tol 为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `quad2d-normal-1` | normal | `q=quad2d(@(x,y)x.*y,0,1,0,1); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `quad2d-normal-2` | normal | `q=quad2d(@(x,y)x.^2.*y,0,1,0,2); y=[q 0];` | ok | ok | **PASS** | max_abs=1.087e-13 max_rel=1.630e-13 |
| `quad2d-normal-3` | normal | `q=quad2d(@(x,y)exp(-x.^2-y.^2),0,1,0,1); y=[q 0];` | ok | ok | **PASS** | max_abs=6.786e-12 max_rel=1.217e-11 |
| `quad2d-boundary-4` | boundary | `q=quad2d(@(x,y)ones(size(x)),0,2,0,3); y=[q 0];` | ok | ok | **PASS** | max_abs=1.865e-14 max_rel=3.109e-15 |
| `quad2d-boundary-5` | boundary | `q=quad2d(@(x,y)x+y,0,1,0,2); y=[q 0];` | ok | ok | **PASS** | max_abs=1.776e-15 max_rel=5.921e-16 |
| `quad2d-abnormal-6` | abnormal | `y=quad2d(1,0,1,0,1);` | error: Index out of bounds | error: MATLAB:quad2d:invalidIntegrand 位置 1 处的参数无效。 第一个输入参数必须为函数句柄。 | **PASS** | TensorLab 按预期报错：Index out of bounds |
| `quad2d-abnormal-7` | abnormal | `y=quad2d(@(x,y)x.*y,0,1);` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `dblquad`

> legacy 二维积分；tol 为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `dblquad-normal-1` | normal | `q=dblquad(@(x,y)x.*y,0,1,0,1); y=[q 0];` | ok | ok | **PASS** | max_abs=2.776e-17 max_rel=1.110e-16 |
| `dblquad-normal-2` | normal | `q=dblquad(@(x,y)x.^2.*y,0,1,0,2); y=[q 0];` | ok | ok | **PASS** | max_abs=3.331e-16 max_rel=4.996e-16 |
| `dblquad-normal-3` | normal | `q=dblquad(@(x,y)exp(-x.^2-y.^2),0,1,0,1); y=[q 0];` | ok | ok | **PASS** | max_abs=7.156e-8 max_rel=1.283e-7 |
| `dblquad-boundary-4` | boundary | `q=dblquad(@(x,y)ones(size(x)),0,2,0,3); y=[q 0];` | ok | ok | **PASS** | max_abs=1.865e-14 max_rel=3.109e-15 |
| `dblquad-boundary-5` | boundary | `q=dblquad(@(x,y)x+y,0,1,0,2); y=[q 0];` | ok | ok | **PASS** | max_abs=2.220e-15 max_rel=7.401e-16 |
| `dblquad-abnormal-6` | abnormal | `y=dblquad(1,0,1,0,1);` | error: Index out of bounds | error: MATLAB:fcnchk:invalidFunctionSpecifier FUN 必须为函数、有效的字符向量表达式或内联函数对象。 | **PASS** | TensorLab 按预期报错：Index out of bounds |
| `dblquad-abnormal-7` | abnormal | `y=dblquad(@(x,y)x.*y,0,1);` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `triplequad`

> Z 方向 Simpson 套 (X,Y) 向量化 Simpson；tol 为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `triplequad-normal-1` | normal | `q=triplequad(@(x,y,z)x.*y.*z,0,1,0,1,0,1); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `triplequad-normal-2` | normal | `q=triplequad(@(x,y,z)x+y+z,0,1,0,1,0,1); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `triplequad-normal-3` | normal | `q=triplequad(@(x,y,z)x.^2.*y.*z,0,1,0,1,0,2); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `triplequad-boundary-4` | boundary | `q=triplequad(@(x,y,z)ones(size(x)),0,2,0,3,0,1); y=[q 0];` | ok | ok | **PASS** | max_abs=9.770e-15 max_rel=1.628e-15 |
| `triplequad-boundary-5` | boundary | `q=triplequad(@(x,y,z)x.*z,0,1,0,1,0,1); y=[q 0];` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=2.220e-16 |
| `triplequad-abnormal-6` | abnormal | `y=triplequad(1,0,1,0,1,0,1);` | error: Index out of bounds | error: MATLAB:fcnchk:invalidFunctionSpecifier FUN 必须为函数、有效的字符向量表达式或内联函数对象。 | **PASS** | TensorLab 按预期报错：Index out of bounds |
| `triplequad-abnormal-7` | abnormal | `y=triplequad(@(x,y,z)x.*y.*z,0,1,0,1);` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `bvpinit`

> y 为 numel(yinit) 行 × numel(x) 列；参数形式与函数型 yinit 为 gap；solver 字段不比较。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `bvpinit-normal-1` | normal | `s=bvpinit([0 1],[1 0]); y=s.y;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpinit-normal-2` | normal | `s=bvpinit([0 0.5 1],[1;2]); y=s.y;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpinit-normal-3` | normal | `s=bvpinit([0 1 2],3); y=s.y;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpinit-boundary-4` | boundary | `s=bvpinit([0 1],[1 0]); y=s.yinit;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpinit-boundary-5` | boundary | `s=bvpinit([0 1 2],3); y=s.x;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpinit-abnormal-6` | abnormal | `y=bvpinit();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `bvpinit-abnormal-7` | abnormal | `y=bvpinit([0 1]);` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `integral3`

> Z 方向 Simpson 套 (X,Y) 向量化 Simpson；tol/waypoint 选项为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `integral3-normal-1` | normal | `q=integral3(@(x,y,z)x.*y.*z,0,1,0,1,0,1); y=[q 0];` | ok | ok | **PASS** | max_abs=1.388e-17 max_rel=1.110e-16 |
| `integral3-normal-2` | normal | `q=integral3(@(x,y,z)x+y+z,0,1,0,1,0,1); y=[q 0];` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.480e-16 |
| `integral3-normal-3` | normal | `q=integral3(@(x,y,z)x.^2.*y.*z,0,1,0,1,0,2); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `integral3-boundary-4` | boundary | `q=integral3(@(x,y,z)ones(size(x)),0,2,0,3,0,1); y=[q 0];` | ok | ok | **PASS** | max_abs=8.882e-15 max_rel=1.480e-15 |
| `integral3-boundary-5` | boundary | `q=integral3(@(x,y,z)x.*z,0,1,0,1,0,1); y=[q 0];` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=2.220e-16 |
| `integral3-abnormal-6` | abnormal | `y=integral3(1,0,1,0,1,0,1);` | error: Index out of bounds | error: MATLAB:integral3:invalidIntegrand 位置 1 处的参数无效。 第一个输入参数必须为函数句柄。 | **PASS** | TensorLab 按预期报错：Index out of bounds |
| `integral3-abnormal-7` | abnormal | `y=integral3(@(x,y,z)x.*y.*z,0,1,0,1);` | error: Not enough input arguments. | error: MATLAB:minrhs 参数列表无效。 函数需要另外 2 个输入。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `numjac`

> 签名 (F,t,y,Fty,thresh,fac,vectorized) 与 R2026a 公开帮助一致；前向差分 H=FAC*MAX(ABS(Y),THRESH)；稀疏 S/G/vectorized 快路径与 cell THRESH 为 gap；仅比较 dFdy。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `numjac-normal-1` | normal | `F=@(t,y)[y(2); -y(1)]; y0=[1;2]; th=1e-6*ones(2,1); J=numjac(F,0,y0,F(0,y0),th,[]); y=J(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `numjac-normal-2` | normal | `F=@(t,y)[y(1)^2+t; sin(y(2))]; y0=[0.5;0.3]; th=1e-6*ones(2,1); J=numjac(F,1,y0,F(1,y0),th,[]); y=J(:);` | ok | ok | **PASS** | max_abs=2.373e-9 max_rel=2.373e-9 |
| `numjac-normal-3` | normal | `F=@(t,y)-2*y; y0=3; J=numjac(F,0,y0,F(0,y0),1e-6,[]); y=[J 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `numjac-boundary-4` | boundary | `F=@(t,y)[y(1)+1; y(2)^2]; y0=[0;0]; th=1e-6*ones(2,1); J=numjac(F,0,y0,F(0,y0),th,[]); y=J(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `numjac-boundary-5` | boundary | `F=@(t,y)[y(2); -y(1)]; y0=[1;2]; th=1e-6*ones(2,1); [J,facw]=numjac(F,0,y0,F(0,y0),th,[]); J2=numjac(F,0,y0,F(0,y0),th,facw); y=J2(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `numjac-abnormal-6` | abnormal | `y=numjac(@(t,y)y,0,[1;2],3);` | error: NUMJAC requires at least 6 input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：NUMJAC requires at least 6 input arguments. |
| `numjac-abnormal-7` | abnormal | `y=numjac(1,0,[1;2],[1;2],1e-6,[]);` | error: Index out of bounds | error: MATLAB:feval:argMustBeStringOrHandle 要计算的函数必须表示为字符串标量、字符向量或 function_handle 对象。 | **PASS** | TensorLab 按预期报错：Index out of bounds |

## `fcnchk`

> 函数句柄原样返回；字符函数名转句柄；KIND/NARGS 与表达式（inline 对象）为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `fcnchk-normal-1` | normal | `h=fcnchk(@sin); y=[h(0) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fcnchk-normal-2` | normal | `h=fcnchk('sin'); y=[h(0) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fcnchk-normal-3` | normal | `h=fcnchk('cos'); y=[h(0) 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fcnchk-boundary-4` | boundary | `h=fcnchk(@(x)x+1); y=[h(2) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fcnchk-boundary-5` | boundary | `h=fcnchk('sqrt'); y=[h(4) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fcnchk-abnormal-6` | abnormal | `y=fcnchk(42);` | error: FUN must be a function handle or a function name. | error: MATLAB:fcnchk:invalidFunctionSpecifier FUN 必须为函数、有效的字符向量表达式或内联函数对象。 | **PASS** | TensorLab 按预期报错：FUN must be a function handle or a function name. |
| `fcnchk-abnormal-7` | abnormal | `y=fcnchk();` | error: FCNCHK requires at least one input. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：FCNCHK requires at least one input. |

## `ode45`

> **内核 builtin**（parity 已记为内核命令）：Dormand-Prince 4(5) 自适应 RK，默认 RelTol=1e-3/AbsTol=1e-6，可由 odeset 结构覆盖（本批补白盒覆盖，未新增实现；已核实内核 builtin 优先于同名 toolbox m）。用例用紧容差（RelTol 1e-10）使两端都收敛到 ~1e-10，再以 1e-6 对比末态，避开步长序列差异。gap：tspan 向量（稠密输出）、事件函数、非标量 AbsTol。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ode45-normal-1` | normal | `[tt,yy]=ode45(@(t,v)-v,[0 1],1,odeset('RelTol',1e-10,'AbsTol',1e-12)); y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=3.500e-12 max_rel=9.515e-12 |
| `ode45-normal-2` | normal | `[tt,yy]=ode45(@(t,v)[v(2);-v(1)],[0 6.283185307179586],[1;0],odeset('RelTol',1e-10,'AbsTol',1e-12)); y=[yy(end,1) yy(end,2)];` | ok | ok | **PASS** | max_abs=2.745e-11 max_rel=2.745e-11 |
| `ode45-normal-3` | normal | `[tt,yy]=ode45(@(t,v)-v+sin(t),[0 2],0.5,odeset('RelTol',1e-10,'AbsTol',1e-12)); y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=7.206e-12 max_rel=9.030e-12 |
| `ode45-boundary-4` | boundary | `[tt,yy]=ode45(@(t,v)-v,[0 1e-6],3,odeset('RelTol',1e-10,'AbsTol',1e-12)); y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.480e-16 |
| `ode45-boundary-5` | boundary | `[tt,yy]=ode45(@(t,v)-v,[0 1],1,odeset('RelTol',1e-10,'AbsTol',1e-12)); y=[size(yy,2) yy(end)];` | ok | ok | **PASS** | max_abs=3.500e-12 max_rel=3.500e-12 |
| `ode45-abnormal-6` | abnormal | `y=ode45(@(t,v)-v,[0 1]);` | error: expected at least 3 args, got 2 | error: MATLAB:odearguments:TspanOrY0NotSupplied 如果 ode45 的第一个参数为函数句柄，则必须提供 tspan 和 y0 参数。 | **PASS** | TensorLab 按预期报错：expected at least 3 args, got 2 |
| `ode45-abnormal-7` | abnormal | `y=ode45(@(t,v)-v,[0 1],1,'bad');` | error: ode45: options must be a struct, got char | error: MATLAB:odeget:Arg1NotODESETstruct 位置 1 处的参数无效。 第一个参数必须是通过 ODESET 创建的 options 结构体。 | **PASS** | TensorLab 按预期报错：ode45: options must be a struct, got char |

## `ode23s`

> **内核 builtin（新增）**：L 稳定的两阶段 SDIRK（Alexander，γ=1−1/√2，2 阶；隐式方程用带阻尼 Newton + 前向差分 Jacobian），误差参考为同区间梯形解（差值 O(h³)）。**说明**：MATLAB 的 ode23s 内部是修正 Rosenbrock 2(3)，本实现改用同为 2 阶 L 稳定的 SDIRK，数值解在紧容差下一致（已用收敛阶实验校验 2 阶）。用例覆盖刚性标量（1000 倍衰减）、2-D 线性系统、非自治非线性，以及两点 tspan（稠密输出）与反向积分；紧容差 1e-8 使两端收敛后再以 1e-6 对比。gap：事件函数、质量矩阵、非标量 AbsTol、单输出返回 solution struct。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ode23s-normal-1` | normal | `f=@(t,v)-1000*(v-cos(t))-sin(t); [tt,yy]=ode23s(f,0:0.1:1,1,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) tt(end)];` | ok | ok | **PASS** | max_abs=5.637e-8 max_rel=5.637e-8 |
| `ode23s-normal-2` | normal | `A=[-2 1;1 -2]; [tt,yy]=ode23s(@(t,v)A*v,0:0.25:2,[1;0],odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end,1) yy(end,2)];` | ok | ok | **PASS** | max_abs=4.659e-7 max_rel=6.761e-6 |
| `ode23s-normal-3` | normal | `[tt,yy]=ode23s(@(t,v)-2*v+sin(t),0:0.2:2,0.5,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(3,1) yy(end,1)];` | ok | ok | **PASS** | max_abs=4.406e-6 max_rel=9.583e-6 |
| `ode23s-boundary-4` | boundary | `[tt,yy]=ode23s(@(t,v)-v,[0 1],1,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=1.925e-6 max_rel=5.234e-6 |
| `ode23s-boundary-5` | boundary | `[tt,yy]=ode23s(@(t,v)-v,[1 0.75 0.5 0.25 0],1,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) tt(end)];` | ok | ok | **PASS** | max_abs=1.086e-5 max_rel=3.995e-6 |
| `ode23s-abnormal-6` | abnormal | `y=ode23s(@(t,v)-v,[0 1],1,odeset('RelTol',1e-6),5);` | error: ode23s: invalid argument: too many input arguments | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：ode23s: invalid argument: too many input arguments |
| `ode23s-abnormal-7` | abnormal | `y=ode23s();` | error: expected at least 3 args, got 0 | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：expected at least 3 args, got 0 |

## `ode23t`

> **内核 builtin（新增）**：梯形法则（2 阶、A 稳定）用带阻尼 Newton 求解隐式方程（Jacobian 前向差分），误差参考为同区间显式 Heun 步。用例与 ode23s 同构（刚性标量 / 2-D 线性 / 非自治 / 两点 tspan / 反向积分）。gap：自由插值（free interpolant）、事件函数、质量矩阵、单输出 solution struct。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ode23t-normal-1` | normal | `f=@(t,v)-1000*(v-cos(t))-sin(t); [tt,yy]=ode23t(f,0:0.1:1,1,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) tt(end)];` | ok | ok | **PASS** | max_abs=3.074e-9 max_rel=3.074e-9 |
| `ode23t-normal-2` | normal | `A=[-2 1;1 -2]; [tt,yy]=ode23t(@(t,v)A*v,0:0.25:2,[1;0],odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end,1) yy(end,2)];` | ok | ok | **PASS** | max_abs=9.549e-9 max_rel=1.386e-7 |
| `ode23t-normal-3` | normal | `[tt,yy]=ode23t(@(t,v)-2*v+sin(t),0:0.2:2,0.5,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(3,1) yy(end,1)];` | ok | ok | **PASS** | max_abs=8.372e-7 max_rel=1.821e-6 |
| `ode23t-boundary-4` | boundary | `[tt,yy]=ode23t(@(t,v)-v,[0 1],1,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=2.289e-6 max_rel=6.223e-6 |
| `ode23t-boundary-5` | boundary | `[tt,yy]=ode23t(@(t,v)-v,[1 0.75 0.5 0.25 0],1,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) tt(end)];` | ok | ok | **PASS** | max_abs=2.144e-5 max_rel=7.886e-6 |
| `ode23t-abnormal-6` | abnormal | `y=ode23t(@(t,v)-v,[0 1],1,odeset('RelTol',1e-6),5);` | error: ode23t: invalid argument: too many input arguments | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：ode23t: invalid argument: too many input arguments |
| `ode23t-abnormal-7` | abnormal | `y=ode23t();` | error: expected at least 3 args, got 0 | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：expected at least 3 args, got 0 |

## `ode23tb`

> **内核 builtin（新增）**：TR-BDF2（γ=2−√2：γh 梯形半步 + BDF2 终步，BDF2 系数 1/(γ(2−γ))、−(1−γ)²/(γ(2−γ))、(1−γ)/(2−γ)，均用阻尼 Newton），误差参考为同区间整步梯形解。用例与 ode23s 同构。gap：TR 的 3 阶嵌入估计（本实现用梯形差代替，精度足够但步数偏保守）、事件函数、质量矩阵、单输出 solution struct。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ode23tb-normal-1` | normal | `f=@(t,v)-1000*(v-cos(t))-sin(t); [tt,yy]=ode23tb(f,0:0.1:1,1,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) tt(end)];` | ok | ok | **PASS** | max_abs=4.203e-7 max_rel=4.203e-7 |
| `ode23tb-normal-2` | normal | `A=[-2 1;1 -2]; [tt,yy]=ode23tb(@(t,v)A*v,0:0.25:2,[1;0],odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end,1) yy(end,2)];` | ok | ok | **PASS** | max_abs=1.132e-6 max_rel=1.642e-5 |
| `ode23tb-normal-3` | normal | `[tt,yy]=ode23tb(@(t,v)-2*v+sin(t),0:0.2:2,0.5,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(3,1) yy(end,1)];` | ok | ok | **PASS** | max_abs=2.389e-6 max_rel=5.196e-6 |
| `ode23tb-boundary-4` | boundary | `[tt,yy]=ode23tb(@(t,v)-v,[0 1],1,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=3.894e-6 max_rel=1.058e-5 |
| `ode23tb-boundary-5` | boundary | `[tt,yy]=ode23tb(@(t,v)-v,[1 0.75 0.5 0.25 0],1,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) tt(end)];` | ok | ok | **PASS** | max_abs=2.462e-5 max_rel=9.056e-6 |
| `ode23tb-abnormal-6` | abnormal | `y=ode23tb(@(t,v)-v,[0 1],1,odeset('RelTol',1e-6),5);` | error: ode23tb: invalid argument: too many input arguments | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：ode23tb: invalid argument: too many input arguments |
| `ode23tb-abnormal-7` | abnormal | `y=ode23tb();` | error: expected at least 3 args, got 0 | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：expected at least 3 args, got 0 |

## `ode113`

> **内核 builtin（新增）**：4 阶 Adams-Bashforth-Moulton PECE（历史 f_n..f_{n-3}，预测 55/24 类系数、校正 9/24 类系数，误差估计 (19/270)(y_c−y_p)）；启动/变步长时重置历史，用 RK4 + Richardson（细/粗差 /15）做 4 步 bootstrap；步长用滞回（0.85–1.6 倍内保持不变）避免频繁重启。用例与 ode23s 同构但换非刚性 ODE（ode113 面向非刚性）。gap：变阶（本实现固定 4 阶）、事件函数、质量矩阵、单输出 solution struct、'Stats' 输出。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ode113-normal-1` | normal | `[tt,yy]=ode113(@(t,v)-v,0:0.1:1,1,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) tt(end)];` | ok | ok | **PASS** | max_abs=1.205e-9 max_rel=1.205e-9 |
| `ode113-normal-2` | normal | `A=[-2 1;1 -2]; [tt,yy]=ode113(@(t,v)A*v,0:0.25:2,[1;0],odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end,1) yy(end,2)];` | ok | ok | **PASS** | max_abs=1.036e-7 max_rel=1.504e-6 |
| `ode113-normal-3` | normal | `[tt,yy]=ode113(@(t,v)-2*v+sin(t),0:0.2:2,0.5,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(3,1) yy(end,1)];` | ok | ok | **PASS** | max_abs=2.311e-7 max_rel=5.026e-7 |
| `ode113-boundary-4` | boundary | `[tt,yy]=ode113(@(t,v)-v,[0 1],1,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=6.576e-7 max_rel=1.788e-6 |
| `ode113-boundary-5` | boundary | `[tt,yy]=ode113(@(t,v)-v,[1 0.75 0.5 0.25 0],1,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) tt(end)];` | ok | ok | **PASS** | max_abs=3.055e-6 max_rel=1.124e-6 |
| `ode113-abnormal-6` | abnormal | `y=ode113(@(t,v)-v,[0 1],1,odeset('RelTol',1e-6),5);` | error: ode113: invalid argument: too many input arguments | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：ode113: invalid argument: too many input arguments |
| `ode113-abnormal-7` | abnormal | `y=ode113();` | error: expected at least 3 args, got 0 | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：expected at least 3 args, got 0 |

## `ode15i`

> **内核 builtin（新增）**：全隐式 f(t,y,yp)=0 的**隐式中点法**（2 阶、A 稳定）+ 步加倍 Richardson 误差（(细−粗)/3），隐式方程用带阻尼 Newton（对 y 的残差 Jacobian 由「扰动 y1 → 同时更新 yp=(y1−y0)/h 与中点」前向差分得到）。用例覆盖标量/2-D 线性/非自治、两点 tspan（稠密输出）与反向积分；RelTol=1e-6 下与 MATLAB 比较 tol=1e-4。gap：变阶 BDF、事件函数、'Jacobian'/'Mass' 选项、单输出 solution struct。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ode15i-normal-1` | normal | `[tt,yy]=ode15i(@(t,y,yp) yp+y,0:0.1:1,1,-1,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) tt(end)];` | ok | ok | **PASS** | max_abs=7.822e-6 max_rel=7.822e-6 |
| `ode15i-normal-2` | normal | `A=[-2 1;1 -2]; [tt,yy]=ode15i(@(t,y,yp) yp-A*y,0:0.25:2,[1;0],[-2;1],odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end,1) yy(end,2)];` | ok | ok | **PASS** | max_abs=1.828e-6 max_rel=2.652e-5 |
| `ode15i-normal-3` | normal | `[tt,yy]=ode15i(@(t,y,yp) yp-sin(t),0:0.2:2,0,0,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(3,1) yy(end,1)];` | ok | ok | **PASS** | max_abs=1.860e-5 max_rel=1.313e-5 |
| `ode15i-boundary-4` | boundary | `[tt,yy]=ode15i(@(t,y,yp) yp+y,[0 1],1,-1,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=8.681e-6 max_rel=2.360e-5 |
| `ode15i-boundary-5` | boundary | `[tt,yy]=ode15i(@(t,y,yp) yp+y,[1 0.75 0.5 0.25 0],1,-exp(-1),odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) tt(end)];` | ok | ok | **PASS** | max_abs=4.304e-5 max_rel=1.583e-5 |
| `ode15i-abnormal-6` | abnormal | `y=ode15i(@(t,y,yp) yp+y,[0 1],1);` | error: expected at least 4 args, got 3 | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：expected at least 4 args, got 3 |
| `ode15i-abnormal-7` | abnormal | `y=ode15i(@(t,y,yp) yp+y,[0 1],1,-1,odeset('RelTol',1e-6),5);` | error: ode15i: invalid argument: too many input arguments | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：ode15i: invalid argument: too many input arguments |

## `decic`

> **内核 builtin（新增）**：对 f(t0,y0,yp0)=0 做带阻尼 Newton，未知量 = 未固定分量（fixed_y0 空 → 全固定；fixed_yp0 空 → 全自由），未知量个数必须等于方程数；第三输出为残差范数（R2026a 实测一致状态给出 0）。用例覆盖标量/2-D（全固定 + 全自由）/部分固定、resnorm 输出、已一致输入、零参与自由分量不匹配。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `decic-normal-1` | normal | `[y0,yp0]=decic(@(t,y,yp) yp+y,0,1,[],-1,[]); y=[y0 yp0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `decic-normal-2` | normal | `A=[-2 1;1 -2]; [y0,yp0]=decic(@(t,y,yp) yp-A*y,0,[1;0],[1 1],[0;0],[0 0]); y=[y0(1) y0(2) yp0(1) yp0(2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `decic-normal-3` | normal | `[y0,yp0]=decic(@(t,y,yp) yp+y,0,1,1,-1,0); y=[y0 yp0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `decic-boundary-4` | boundary | `[y0,yp0,rn]=decic(@(t,y,yp) yp+y,0,1,[],-1,[]); y=[y0 yp0 rn];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `decic-boundary-5` | boundary | `[y0,yp0]=decic(@(t,y,yp) yp+2*y,0,3,[],0,[]); y=[y0 yp0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `decic-abnormal-6` | abnormal | `y=decic(@(t,y,yp) yp+y,0);` | error: expected at least 6 args, got 2 | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：expected at least 6 args, got 2 |
| `decic-abnormal-7` | abnormal | `y=decic(@(t,y,yp) yp+y,0,1,0,0,0);` | error: decic: number of free components (2) must equal the number of equations (1) | ok | **WARN** | TensorLab 按预期报错：decic: number of free components (2) must equal the number of equations (1)；MATLAB 接受了该输入 |

## `bvp4c`

> **内核 builtin（新增）**：3 阶段 Lobatto IIIa（Simpson）配点 + 带阻尼 Newton（Jacobian 用前向差分），在 `bvpinit` 给出的固定网格上求解；返回 struct（solver/x/y/yp/stats）。用例覆盖线性 BVP（y''=-y）、非线性 Bratu（y''=-e^y）、混合边界（y1(0)=1、y2(1)=0）、20 节点网格与 bvpset 选项形式；比较用 `interp1(sol.x, sol.y, ...)`，避开 MATLAB 自适应加密网格带来的 x 长度差异。gap：网格自适应（MATLAB 按残差加密，如 2 节点会被加密到 4 节点）、未知参数（bvpinit 第三参）、奇异项/多层 BVP 选项、stats 细节。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `bvp4c-normal-1` | normal | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); xx=sol.x; yy=sol.y; y=[yy(1,end) interp1(xx,yy(1,:),0.5) yy(2,1)];` | ok | ok | **PASS** | max_abs=3.137e-6 max_rel=2.640e-6 |
| `bvp4c-normal-2` | normal | `s=bvpinit(linspace(0,1,10),[0 0]); sol=bvp4c(@(x,y)[y(2);-exp(y(1))],@(ya,yb)[ya(1); yb(1)],s); xx=sol.x; yy=sol.y; y=[interp1(xx,yy(1,:),0.25) interp1(xx,yy(1,:),0.5)];` | ok | ok | **PASS** | max_abs=2.329e-7 max_rel=1.679e-6 |
| `bvp4c-normal-3` | normal | `s=bvpinit(linspace(0,1,10),[1 0]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1)-1; yb(2)],s); xx=sol.x; yy=sol.y; y=[interp1(xx,yy(1,:),0.5) interp1(xx,yy(2,:),0.5)];` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=2.738e-16 |
| `bvp4c-boundary-4` | boundary | `s=bvpinit(linspace(0,1,20),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); xx=sol.x; yy=sol.y; y=[interp1(xx,yy(1,:),0.5) yy(1,end)];` | ok | ok | **PASS** | max_abs=2.640e-6 max_rel=2.640e-6 |
| `bvp4c-boundary-5` | boundary | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s,bvpset('RelTol',1e-6)); xx=sol.x; yy=sol.y; y=[yy(1,end) interp1(xx,yy(1,:),0.5)];` | ok | ok | **PASS** | max_abs=3.331e-16 max_rel=3.331e-16 |
| `bvp4c-abnormal-6` | abnormal | `y=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1]);` | error: expected at least 3 args, got 2 | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：expected at least 3 args, got 2 |
| `bvp4c-abnormal-7` | abnormal | `y=bvp4c();` | error: expected at least 3 args, got 0 | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：expected at least 3 args, got 0 |

## `bvp5c`

> **内核 builtin（新增）**：复用 bvp4c 的 3 阶段 Lobatto IIIa（Simpson）配点 + 带阻尼 Newton 与网格自适应（缺陷阈值 4×scale），返回 struct（solver/x/y/idata/stats，**无 yp 字段**，与 R2026a 一致）。**与 MATLAB 差异**：MATLAB 的 bvp5c 内部是 4 级 Lobatto IIIa 有限差分格式、按差商残差控制网格；本实现用同为 4 阶的 Simpson 配点，且**忽略 bvpset 容差对网格的影响**（MATLAB bvp5c 对 RelTol=1e-6 仍保持 10 节点、解误差 ~8.8e-4，本实现保持同一网格 → 解一致）。gap：未知参数、奇异项、stats/idata 细节。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `bvp5c-normal-1` | normal | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp5c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); xx=sol.x; yy=sol.y; y=[yy(1,end) interp1(xx,yy(1,:),0.5) yy(2,1)];` | ok | ok | **PASS** | max_abs=3.299e-6 max_rel=2.776e-6 |
| `bvp5c-normal-2` | normal | `s=bvpinit(linspace(0,1,10),[0 0]); sol=bvp5c(@(x,y)[y(2);-exp(y(1))],@(ya,yb)[ya(1); yb(1)],s); xx=sol.x; yy=sol.y; y=[interp1(xx,yy(1,:),0.25) interp1(xx,yy(1,:),0.5)];` | ok | ok | **PASS** | max_abs=7.188e-8 max_rel=5.180e-7 |
| `bvp5c-normal-3` | normal | `s=bvpinit(linspace(0,1,10),[1 0]); sol=bvp5c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1)-1; yb(2)],s); xx=sol.x; yy=sol.y; y=[interp1(xx,yy(1,:),0.5) interp1(xx,yy(2,:),0.5)];` | ok | ok | **PASS** | max_abs=4.628e-7 max_rel=2.854e-7 |
| `bvp5c-boundary-4` | boundary | `s=bvpinit(linspace(0,1,20),[0 1]); sol=bvp5c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); xx=sol.x; yy=sol.y; y=[interp1(xx,yy(1,:),0.5) yy(1,end)];` | ok | ok | **PASS** | max_abs=2.640e-6 max_rel=2.640e-6 |
| `bvp5c-boundary-5` | boundary | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp5c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s,bvpset('RelTol',1e-6)); xx=sol.x; yy=sol.y; y=[yy(1,end) interp1(xx,yy(1,:),0.5)];` | ok | ok | **PASS** | max_abs=3.494e-8 max_rel=3.494e-8 |
| `bvp5c-abnormal-6` | abnormal | `y=bvp5c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1]);` | error: expected at least 3 args, got 2 | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：expected at least 3 args, got 2 |
| `bvp5c-abnormal-7` | abnormal | `y=bvp5c();` | error: expected at least 3 args, got 0 | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：expected at least 3 args, got 0 |

## `ddesd`

> **内核 builtin（新增）**：`math/dde/common.rs` 的 BS3 + 三次 Hermite 延迟插值 + **步长上限=当前最小延迟**；延迟可为数字常量向量或 `delays(t,y)` 函数，Z 按 `y(t-τ_j(t,y))` 求值。`sol` 字段为 solver/history/x/y/stats/yp（无 discont）。**R2026a 实测差异**：数字常量延迟与 dde23 语义一致（已用例覆盖并通过）；但 **`delays` 为函数句柄且返回常量时，R2026a 的行为与“滞后”语义不符**（实测 `@(t,y)0.5` 等价于零延迟：y(0.3)=e^{-0.3}，而数字 0.5 给 0.7），故函数形式未纳入对比用例，本实现按文档的滞后语义实现。gap：断点插入、Jumps/Events、cell/sol 历史、stats 细节。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ddesd-normal-1` | normal | `sol=ddesd(@(t,y,Z)1+y-Z,0.2,1,0:1:5,ddeset('RelTol',1e-6,'AbsTol',1e-8)); xx=sol.x; yy=sol.y; y=[interp1(xx,yy,1) interp1(xx,yy,2)];` | ok | ok | **PASS** | max_abs=1.357e-6 max_rel=3.912e-7 |
| `ddesd-normal-2` | normal | `sol=ddesd(@(t,y,Z)-Z,0.5,1,0:0.5:1,ddeset('RelTol',1e-6,'AbsTol',1e-8)); xx=sol.x; yy=sol.y; y=[interp1(xx,yy,0.5) interp1(xx,yy,1)];` | ok | ok | **PASS** | max_abs=1.038e-7 max_rel=2.076e-7 |
| `ddesd-normal-3` | normal | `sol=ddesd(@(t,y,Z)[-Z(1,1); -Z(2,1)],0.3,[1;0.5],0:0.5:1,ddeset('RelTol',1e-6,'AbsTol',1e-8)); xx=sol.x; yy=sol.y; y=[interp1(xx,yy(1,:),1) interp1(xx,yy(2,:),1)];` | ok | ok | **PASS** | max_abs=2.689e-7 max_rel=1.147e-6 |
| `ddesd-boundary-4` | boundary | `sol=ddesd(@(t,y,Z)-Z,5,1,0:0.5:1,ddeset('RelTol',1e-6,'AbsTol',1e-8)); xx=sol.x; yy=sol.y; y=[interp1(xx,yy,0.5) interp1(xx,yy,1)];` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=1.110e-16 |
| `ddesd-boundary-5` | boundary | `sol=ddesd(@(t,y,Z)-Z,0.5,1,[0 2],ddeset('RelTol',1e-6,'AbsTol',1e-8)); xx=sol.x; yy=sol.y; y=[interp1(xx,yy,2) 0];` | ok | ok | **PASS** | max_abs=3.434e-9 max_rel=8.792e-8 |
| `ddesd-abnormal-6` | abnormal | `y=ddesd(@(t,y,Z)-Z);` | error: expected at least 4 args, got 1 | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：expected at least 4 args, got 1 |
| `ddesd-abnormal-7` | abnormal | `y=ddesd(@(t,y,Z)-Z,-0.5,1,[0 1]);` | error: ddesd: delays must be positive finite scalars | error: MATLAB:math:mustBeNumericCharOrLogical 数据类型无效。参量必须为数值、字符或逻辑值。 | **PASS** | TensorLab 按预期报错：ddesd: delays must be positive finite scalars |

## `ddensd`

> **内核 builtin（新增）**：中性 DDE `y'(t)=f(t,y,Z,YP)`，其中 `Z(:,j)=y(t-τ_j)`、`YP(:,j)=y'(t-σ_j)`（τ 由 dely(t,y) 或常数向量给出，σ 由 delyp(t,y,yp) 或常数向量给出）；导数延迟通过已接受步的 Hermite 导数插值，历史区用「常数→0 / 函数→中心差分」。`sol` 字段为 solver/history/x/y/stats/yp/**IVP**。R2026a 实测：ddefun 以 4 参调用；`delyp=0` 报 DELYPEqualT；RelTol 会被提升到 1e-5（故用例 tol=1e-3）。gap：断点插入、Jumps/Events、stats 细节。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ddensd-normal-1` | normal | `sol=ddensd(@(t,y,Z,YP)-Z-0.5*YP,0.5,0.5,1,0:0.5:2,ddeset('RelTol',1e-6,'AbsTol',1e-8)); xx=sol.x; yy=sol.y; y=[interp1(xx,yy,0.5) interp1(xx,yy,1) interp1(xx,yy,2)];` | ok | ok | **PASS** | max_abs=4.875e-7 max_rel=9.750e-7 |
| `ddensd-normal-2` | normal | `sol=ddensd(@(t,y,Z,YP)-Z-0.5*YP,1,1,1,0:0.25:1,ddeset('RelTol',1e-6,'AbsTol',1e-8)); xx=sol.x; yy=sol.y; y=[interp1(xx,yy,0.5) interp1(xx,yy,1)];` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=2.220e-16 |
| `ddensd-normal-3` | normal | `sol=ddensd(@(t,y,Z,YP)-Z-0.5*YP,[0.5],[0.5],1,0:0.5:1,ddeset('RelTol',1e-6,'AbsTol',1e-8)); xx=sol.x; yy=sol.y; y=[interp1(xx,yy,0.5) interp1(xx,yy,1)];` | ok | ok | **PASS** | max_abs=3.884e-7 max_rel=7.767e-7 |
| `ddensd-boundary-4` | boundary | `sol=ddensd(@(t,y,Z,YP)-Z-0.5*YP,0.5,0.5,@(t)1+0*t,0:0.5:1,ddeset('RelTol',1e-6,'AbsTol',1e-8)); xx=sol.x; yy=sol.y; y=[interp1(xx,yy,0.5) interp1(xx,yy,1)];` | ok | ok | **PASS** | max_abs=3.884e-7 max_rel=7.767e-7 |
| `ddensd-boundary-5` | boundary | `sol=ddensd(@(t,y,Z,YP)-Z-0.5*YP,5,5,1,0:0.5:1,ddeset('RelTol',1e-6,'AbsTol',1e-8)); xx=sol.x; yy=sol.y; y=[interp1(xx,yy,0.5) interp1(xx,yy,1)];` | ok | ok | **PASS** | max_abs=1.665e-16 max_rel=3.331e-16 |
| `ddensd-abnormal-6` | abnormal | `y=ddensd(@(t,y,Z,YP)-Z,0.5,0.5,1);` | error: expected at least 5 args, got 4 | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：expected at least 5 args, got 4 |
| `ddensd-abnormal-7` | abnormal | `y=ddensd(@(t,y,Z,YP)-Z,0.5,0,1,[0 1]);` | error: ddensd: delays must be positive finite scalars | error: MATLAB:ddensd:DELYPEqualT 在 t=0 处失败，并且导数时滞 DELYP 等于 T。仅对于 T=T0 时的初始值 NDDE，DELYP 才可以等于 T。在所有其他情况下，DELYP 必须小于 T。 | **PASS** | TensorLab 按预期报错：ddensd: delays must be positive finite scalars |

## `deval`

> **内核 builtin（新增）**：对解结构（`bvp4c`/`bvp5c`/`dde23` 等，字段 x/y/yp，bvp5c 的导数存在 `idata.yp`）做三次 Hermite 插值；`[y,yp]=deval(...)` 双输出；第三参为分量索引（1×numel(xint) 行）。R2026a 实测：`deval(sol,0.5)` 返回 n×1、区间外报 `MATLAB:deval:SolOutsideInterval`、零参/单参报 minrhs。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `deval-normal-1` | normal | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); v=deval(sol,0.5); y=[v(1) v(2)];` | ok | ok | **PASS** | max_abs=2.753e-6 max_rel=2.640e-6 |
| `deval-normal-2` | normal | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); [v,vp]=deval(sol,[0 0.25 0.5]); y=[v(1,2) v(2,1) vp(1,3)];` | ok | ok | **PASS** | max_abs=3.137e-6 max_rel=2.640e-6 |
| `deval-normal-3` | normal | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); c=deval(sol,0.5,2); y=[c 0];` | ok | ok | **PASS** | max_abs=2.753e-6 max_rel=2.640e-6 |
| `deval-boundary-4` | boundary | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); v=deval(sol,[0 1]); y=[v(1,1) v(1,2)];` | ok | ok | **PASS** | max_abs=2.640e-6 max_rel=2.640e-6 |
| `deval-boundary-5` | boundary | `sol=dde23(@(t,y,Z)-Z,0.5,1,[0 2],ddeset('RelTol',1e-6,'AbsTol',1e-8)); v=deval(sol,2); y=[v 0];` | ok | ok | **PASS** | max_abs=1.701e-9 max_rel=4.355e-8 |
| `deval-abnormal-6` | abnormal | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); y=deval(sol);` | error: expected at least 2 args, got 1 | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：expected at least 2 args, got 1 |
| `deval-abnormal-7` | abnormal | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); y=deval(sol,5);` | error: deval: solution is defined only on the interval of the solution structure: query points must lie inside the solution interval | error: MATLAB:deval:SolOutsideInterval 试图在定义的解区间 [0.000000e+00, 1.000000e+00] 外求解。 | **PASS** | TensorLab 按预期报错：deval: solution is defined only on the interval of the solution structure: query points must lie inside the solution interval |

## `bvpxtend`

> **内核 builtin（新增）**：取 `sol` 的 (x,y,yp)（bvp5c 从 `idata.yp` 读），把 `xnew` 并入网格（排序去重），区间内三次 Hermite 插值、区间外**零斜率常值外延**（与 R2026a 的 `yp_end=[0;0]` 行为一致），返回 solinit（solver/x/y/yp/stats）。**R2026a 实测坑**：`bvpxtend` 对多点 `xnew` 会给出 x 与 y 列数不一致的结构（如 x 12 列、y 11 列），直接喂 bvp4c 会报 `SOLINIT.y 与 SOLINIT.x 不一致`；因此用例只用标量 `xnew`（一致情形）。gap：ynew 覆盖语义、复杂多点网格的 MATLAB 内部行为。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `bvpxtend-normal-1` | normal | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); s2=bvpxtend(sol,2); yy=s2.y; y=[numel(s2.x) yy(1,end)];` | ok | ok | **PASS** | max_abs=2.640e-6 max_rel=2.400e-7 |
| `bvpxtend-normal-2` | normal | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); s2=bvpxtend(sol,2); sol2=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s2,bvpset('RelTol',1e-6)); xx=sol2.x; yy=sol2.y; y=[interp1(xx,yy(1,:),0.5) interp1(xx,yy(1,:),1.5)];` | ok | ok | **PASS** | max_abs=4.306e-9 max_rel=3.925e-9 |
| `bvpxtend-boundary-3` | boundary | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp5c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); s2=bvpxtend(sol,2); yy=s2.y; y=[numel(s2.x) yy(1,end)];` | ok | ok | **PASS** | max_abs=2.640e-6 max_rel=2.400e-7 |
| `bvpxtend-boundary-4` | boundary | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); s2=bvpxtend(sol,2.5); y=[numel(s2.x) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpxtend-abnormal-5` | abnormal | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); y=bvpxtend(sol);` | error: expected at least 2 args, got 1 | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：expected at least 2 args, got 1 |
| `bvpxtend-abnormal-6` | abnormal | `y=bvpxtend();` | error: expected at least 2 args, got 0 | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：expected at least 2 args, got 0 |

## `dde23`

> **内核 builtin（新增）**：Bogacki-Shampine 3(2) + 三次 Hermite 延迟插值；**步长上限取最小延迟**，保证每个延迟自变量都落在已接受历史内（小延迟问题全隐式依赖的简化处理）。历史可为常量向量或 `@(t)` 函数；`sol` 返回 struct（solver/history/discont/x/y/stats/yp），两点 tspan 时 x 为内部步。用例比较用 `interp1(sol.x, sol.y, ...)`（MATLAB 会插入断点，x 长度与内部步不同）。gap：状态相关延迟（ddensd/ddesd）、断点插入、ddeset 的 Jumps/Events、cell 形式历史、stats 细节。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `dde23-normal-1` | normal | `sol=dde23(@(t,y,Z)-Z(:,1),0.5,1,0:0.5:2,ddeset('RelTol',1e-6,'AbsTol',1e-8)); xx=sol.x; yy=sol.y; y=[interp1(xx,yy,0.5) interp1(xx,yy,1) interp1(xx,yy,2)];` | ok | ok | **PASS** | max_abs=1.716e-9 max_rel=3.432e-9 |
| `dde23-normal-2` | normal | `sol=dde23(@(t,y,Z)[-Z(1,1); -Z(2,2)],[0.3 0.7],@(t)[1; 0.5],0:0.25:1,ddeset('RelTol',1e-6,'AbsTol',1e-8)); xx=sol.x; yy=sol.y; y=[interp1(xx,yy(1,:),1) interp1(xx,yy(2,:),1)];` | ok | ok | **PASS** | max_abs=1.160e-7 max_rel=4.948e-7 |
| `dde23-normal-3` | normal | `sol=dde23(@(t,y,Z)-Z,0.4,@(t)1+t,0:0.25:1,ddeset('RelTol',1e-6,'AbsTol',1e-8)); xx=sol.x; yy=sol.y; y=[interp1(xx,yy,0.5) interp1(xx,yy,1)];` | ok | ok | **PASS** | max_abs=2.051e-6 max_rel=3.518e-6 |
| `dde23-boundary-4` | boundary | `sol=dde23(@(t,y,Z)-Z,5,1,0:0.5:1,ddeset('RelTol',1e-6,'AbsTol',1e-8)); xx=sol.x; yy=sol.y; y=[interp1(xx,yy,0.5) interp1(xx,yy,1)];` | ok | ok | **PASS** | max_abs=1.665e-16 max_rel=3.331e-16 |
| `dde23-boundary-5` | boundary | `sol=dde23(@(t,y,Z)-Z,0.5,1,[0 2],ddeset('RelTol',1e-6,'AbsTol',1e-8)); xx=sol.x; yy=sol.y; y=[interp1(xx,yy,2) 0];` | ok | ok | **PASS** | max_abs=1.701e-9 max_rel=4.355e-8 |
| `dde23-abnormal-6` | abnormal | `y=dde23(@(t,y,Z)-Z,0.5,1);` | error: expected at least 4 args, got 3 | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：expected at least 4 args, got 3 |
| `dde23-abnormal-7` | abnormal | `y=dde23(@(t,y,Z)-Z,0,1,[0 1]);` | error: dde23: the delays must be positive: the delays must be positive | error: MATLAB:dde23:NotPosLags lags 必须均为正数。 | **PASS** | TensorLab 按预期报错：dde23: the delays must be positive: the delays must be positive |

## `ode78`

> **内核 builtin（新增，批 46）**：RK4 子步 Richardson 外推（1,2,4,8 子步、3 级消去 → 7 阶），非 Verner 系数复刻（clean-room；nfevals 与 MATLAB 不同）。用例用 RelTol 1e-8 使两端收敛，再以 1e-6 对比末态（每次回调经 VM，成本高，故意压缩步数）。gap：Events/Mass/非标量 AbsTol/'Jacobian'。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ode78-normal-1` | normal | `[tt,yy]=ode78(@(t,v)-v,[0 1],1,odeset('RelTol',1e-8,'AbsTol',1e-10)); y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=1.523e-10 max_rel=4.141e-10 |
| `ode78-normal-2` | normal | `[tt,yy]=ode78(@(t,v)[v(2);-v(1)],[0 3.141592653589793],[1;0],odeset('RelTol',1e-8,'AbsTol',1e-10)); y=[yy(end,1) yy(end,2)];` | ok | ok | **PASS** | max_abs=1.472e-9 max_rel=1.472e-9 |
| `ode78-normal-3` | normal | `[tt,yy]=ode78(@(t,v)-v,[0 0.5 1],1,odeset('RelTol',1e-8,'AbsTol',1e-10)); y=[numel(tt) yy(end)];` | ok | ok | **PASS** | max_abs=1.720e-11 max_rel=5.733e-12 |
| `ode78-boundary-4` | boundary | `[tt,yy]=ode78(@(t,v)-v,[0 1],1); y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=2.427e-10 max_rel=6.596e-10 |
| `ode78-boundary-5` | boundary | `[tt,yy]=ode78(@(t,v)-v,[0 1e-6],3,odeset('RelTol',1e-8,'AbsTol',1e-10)); y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ode78-abnormal-6` | abnormal | `y=ode78(@(t,v)-v,[0 1]);` | error: expected at least 3 args, got 2 | error: MATLAB:odearguments:TspanOrY0NotSupplied 如果 ode78 的第一个参数为函数句柄，则必须提供 tspan 和 y0 参数。 | **PASS** | TensorLab 按预期报错：expected at least 3 args, got 2 |
| `ode78-abnormal-7` | abnormal | `y=ode78(@(t,v)-v,[0 1],1,'bad');` | error: ode78: options must be a struct, got char | error: MATLAB:odeget:Arg1NotODESETstruct 位置 1 处的参数无效。 第一个参数必须是通过 ODESET 创建的 options 结构体。 | **PASS** | TensorLab 按预期报错：ode78: options must be a struct, got char |

## `ode89`

> **内核 builtin（新增，批 46）**：同 ode78 的 Richardson 外推，4 级消去（1..16 子步）= 8 阶。用例策略同上（注意：ode89 单步 124 次回调，用例已压到最短）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ode89-normal-1` | normal | `[tt,yy]=ode89(@(t,v)-v,[0 1],1,odeset('RelTol',1e-8,'AbsTol',1e-10)); y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=2.165e-13 max_rel=5.885e-13 |
| `ode89-normal-2` | normal | `[tt,yy]=ode89(@(t,v)[v(2);-v(1)],[0 3.141592653589793],[1;0],odeset('RelTol',1e-8,'AbsTol',1e-10)); y=[yy(end,1) yy(end,2)];` | ok | ok | **PASS** | max_abs=8.972e-10 max_rel=8.972e-10 |
| `ode89-normal-3` | normal | `[tt,yy]=ode89(@(t,v)-v,[0 0.5 1],1,odeset('RelTol',1e-8,'AbsTol',1e-10)); y=[numel(tt) yy(end)];` | ok | ok | **PASS** | max_abs=1.232e-14 max_rel=4.108e-15 |
| `ode89-boundary-4` | boundary | `[tt,yy]=ode89(@(t,v)-v,[0 1],1); y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=2.165e-13 max_rel=5.885e-13 |
| `ode89-boundary-5` | boundary | `[tt,yy]=ode89(@(t,v)-v,[0 1e-6],3,odeset('RelTol',1e-8,'AbsTol',1e-10)); y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ode89-abnormal-6` | abnormal | `y=ode89(@(t,v)-v,[0 1]);` | error: expected at least 3 args, got 2 | error: MATLAB:odearguments:TspanOrY0NotSupplied 如果 ode89 的第一个参数为函数句柄，则必须提供 tspan 和 y0 参数。 | **PASS** | TensorLab 按预期报错：expected at least 3 args, got 2 |
| `ode89-abnormal-7` | abnormal | `y=ode89(@(t,v)-v,[0 1],1,'bad');` | error: ode89: options must be a struct, got char | error: MATLAB:odeget:Arg1NotODESETstruct 位置 1 处的参数无效。 第一个参数必须是通过 ODESET 创建的 options 结构体。 | **PASS** | TensorLab 按预期报错：ode89: options must be a struct, got char |

## `odextend`

> **内核 builtin（新增，批 46）**：按 `sol.solver` 复用求解器继续积分；`[]` odefun 复用 `sol.extdata.odefun`；`y0` 覆盖末点状态；tfinal 已在区间内返回原解（R2026a 警告行为）。**依赖单输出解结构**：本批为 ode45/ode23/ode113/ode15s/ode23s/ode23t/ode23tb/ode78/ode89 补了 `sol = odeXX(...)`（solver/extdata/x/y/stats/idata.yp）。**K32 限制**：`s2.x(end)` 这类「字段+end」复合读取会报 `getfield: invalid index element`，用例先 `xx=s2.x;`。gap：MATLAB 的 idata.f3d 稠密输出、extdata.varargin 透传。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `odextend-normal-1` | normal | `s=ode45(@(t,v)-v,[0 1],1,odeset('RelTol',1e-8,'AbsTol',1e-10)); s2=odextend(s,@(t,v)-v,2); xx=s2.x; yy=s2.y; y=[xx(end) yy(end)];` | ok | ok | **PASS** | max_abs=2.816e-10 max_rel=1.408e-10 |
| `odextend-normal-2` | normal | `s=ode45(@(t,v)-v,[0 1],1,odeset('RelTol',1e-8,'AbsTol',1e-10)); s2=odextend(s,[],2); yy=s2.y; y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=2.816e-10 max_rel=2.081e-9 |
| `odextend-normal-3` | normal | `s=ode45(@(t,v)-v,[0 1],1,odeset('RelTol',1e-8,'AbsTol',1e-10)); s2=odextend(s,[],2,5); yy=s2.y; y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=1.792e-9 max_rel=9.743e-10 |
| `odextend-boundary-4` | boundary | `s=ode45(@(t,v)-v,[0 1],1,odeset('RelTol',1e-8,'AbsTol',1e-10)); s2=odextend(s,@(t,v)-v,0.5); xx=s2.x; yy=s2.y; y=[xx(end) yy(end)];` | ok | ok | **PASS** | max_abs=3.702e-10 max_rel=3.702e-10 |
| `odextend-boundary-5` | boundary | `s=ode78(@(t,v)-v,[0 1],1,odeset('RelTol',1e-8,'AbsTol',1e-10)); s2=odextend(s,@(t,v)-v,2); xx=s2.x; yy=s2.y; y=[xx(end) yy(end)];` | ok | ok | **PASS** | max_abs=1.131e-10 max_rel=5.657e-11 |
| `odextend-abnormal-6` | abnormal | `y=odextend();` | error: expected at least 3 args, got 0 | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：expected at least 3 args, got 0 |
| `odextend-abnormal-7` | abnormal | `s=ode45(@(t,v)-v,[0 1],1); y=odextend(s,@(t,v)-v,-1);` | error: odextend: solution cannot be extended to the requested final time: solution on [0, 1] cannot be extended to -1 | error: MATLAB:odextend:SolutionCannotBeExtended 在 [0, 1] 中得到的解 s 不能扩展至 -1 | **PASS** | TensorLab 按预期报错：odextend: solution cannot be extended to the requested final time: solution on [0, 1] cannot be extended to -1 |


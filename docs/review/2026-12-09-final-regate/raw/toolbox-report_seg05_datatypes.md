# TensorLab 自写 m 函数测试报告

- 日期：2026-12-09
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261209-201358/`；日志 `target/toolbox-tests/last-run-20261209-201358.log`；逐函数 exit/elapsed `run-trace-functions-20261209-201358.json`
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
| 函数 | 11 |
| 用例 | 77 |
| PASS | 77 |
| FAIL | 0 |
| WARN | 0 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 0 |
| SKIP | 0 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 77 + FAIL 0 + WARN 0 + KNOWN 0 + KNOWN-CASE 0 + SKIP 0 + TIMEOUT 0 + CRASH 0 = **77**；分母（本轮用例数）= **77** ⇒ 相等 ✅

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
| datatypes | 11 | 77 | 77 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

## `cast`

> 按目标类构造（四舍五入、整型饱和）；用例把结果 double 化后比较数值。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `cast-normal-1` | normal | `y=double(cast([3.7 2.2],'int8'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cast-normal-2` | normal | `y=double(cast([3.1 4.9],'uint8'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cast-normal-3` | normal | `y=double(cast([1 0],'logical'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cast-boundary-4` | boundary | `y=double(cast([300 100],'uint8'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cast-boundary-5` | boundary | `y=double(cast([65 66],'char'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cast-abnormal-6` | abnormal | `y=cast([1 2]);` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `cast-abnormal-7` | abnormal | `y=cast([1 2],'bogus');` | error: Unsupported class name. | error: MATLAB:cast:UnsupportedClass 不支持从 'double' 到 'bogus' 的数据转换。 | **PASS** | TensorLab 按预期报错：Unsupported class name. |

## `isfloat`

> double/single 为 float；其余（含 char、整型）为 false。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isfloat-normal-1` | normal | `a=isfloat(1); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isfloat-normal-2` | normal | `a=isfloat(single(1)); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isfloat-normal-3` | normal | `a=isfloat(int8(1)); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isfloat-boundary-4` | boundary | `a=isfloat('x'); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isfloat-boundary-5` | boundary | `a=isfloat([1 2]); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isfloat-abnormal-6` | abnormal | `y=isfloat();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `isfloat-abnormal-7` | abnormal | `y=isfloat(1,2);` | error: semantic function isfloat expected 1 inputs, got 2 | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function isfloat expected 1 inputs, got 2 |

## `isinteger`

> 八种整型类为 true；double/single/char 为 false。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isinteger-normal-1` | normal | `a=isinteger(int8(1)); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isinteger-normal-2` | normal | `a=isinteger(uint16(5)); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isinteger-normal-3` | normal | `a=isinteger(1); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isinteger-boundary-4` | boundary | `a=isinteger(single(1)); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isinteger-boundary-5` | boundary | `a=isinteger('x'); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isinteger-abnormal-6` | abnormal | `y=isinteger();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `isinteger-abnormal-7` | abnormal | `y=isinteger(1,2);` | error: semantic function isinteger expected 1 inputs, got 2 | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function isinteger expected 1 inputs, got 2 |

## `isstruct`

> 仅 struct 为 true；cell/数值/char 为 false。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isstruct-normal-1` | normal | `a=isstruct(struct('a',1)); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isstruct-normal-2` | normal | `a=isstruct(struct('a',1,'b',2)); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isstruct-normal-3` | normal | `a=isstruct(1); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isstruct-boundary-4` | boundary | `a=isstruct({1}); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isstruct-boundary-5` | boundary | `a=isstruct('x'); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isstruct-abnormal-6` | abnormal | `y=isstruct();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `isstruct-abnormal-7` | abnormal | `y=isstruct(1,2);` | error: semantic function isstruct expected 1 inputs, got 2 | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function isstruct expected 1 inputs, got 2 |

## `isenum`

> 内核无枚举类，任何输入均为 false（已记 gap）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isenum-normal-1` | normal | `a=isenum(1); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isenum-normal-2` | normal | `a=isenum('x'); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isenum-normal-3` | normal | `a=isenum([1 2]); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isenum-boundary-4` | boundary | `a=isenum(struct('a',1)); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isenum-boundary-5` | boundary | `a=isenum(single(1)); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isenum-abnormal-6` | abnormal | `y=isenum();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `isenum-abnormal-7` | abnormal | `y=isenum(1,2);` | error: semantic function isenum expected 1 inputs, got 2 | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function isenum expected 1 inputs, got 2 |

## `superiorfloat`

> 含 single 结果为 'single'，否则 'double'；仅接受 float 输入。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `superiorfloat-normal-1` | normal | `s=superiorfloat(1,2); y=double(s);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `superiorfloat-normal-2` | normal | `s=superiorfloat(single(1),single(2)); y=double(s);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `superiorfloat-normal-3` | normal | `s=superiorfloat(single(1),2); y=double(s);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `superiorfloat-boundary-4` | boundary | `s=superiorfloat(1); y=double(s);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `superiorfloat-boundary-5` | boundary | `s=superiorfloat(1.5,single(2.5)); y=double(s);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `superiorfloat-abnormal-6` | abnormal | `y=superiorfloat(int8(1),1);` | error: Inputs must be single or double. | error: MATLAB:datatypes:superiorfloat 输入必须为单精度或双精度浮点数。 | **PASS** | TensorLab 按预期报错：Inputs must be single or double. |
| `superiorfloat-abnormal-7` | abnormal | `y=superiorfloat();` | error: Not enough input arguments. | error: MATLAB:datatypes:superiorfloat 输入必须为单精度或双精度浮点数。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `struct2cell`

> 返回按字段顺序的列 cell；用例经 cell2mat 比较数值。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `struct2cell-normal-1` | normal | `c=struct2cell(struct('a',1,'b',2)); y=cell2mat(c);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `struct2cell-normal-2` | normal | `c=struct2cell(struct('p',10,'q',20,'r',30)); y=cell2mat(c);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `struct2cell-normal-3` | normal | `c=struct2cell(struct('u',[1 2],'v',[3 4])); y=cell2mat(c);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `struct2cell-boundary-4` | boundary | `c=struct2cell(struct('a',[5 6])); y=cell2mat(c);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `struct2cell-boundary-5` | boundary | `c=struct2cell(struct('m',[1 2 3],'n',[4 5 6])); y=cell2mat(c);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `struct2cell-abnormal-6` | abnormal | `y=struct2cell(1);` | error: Input must be a structure. | error: MATLAB:UndefinedFunction 未定义与 'double' 类型的输入参数相对应的函数 'struct2cell'。 | **PASS** | TensorLab 按预期报错：Input must be a structure. |
| `struct2cell-abnormal-7` | abnormal | `y=struct2cell({1,2});` | error: Input must be a structure. | error: MATLAB:UndefinedFunction 未定义与 'cell' 类型的输入参数相对应的函数 'struct2cell'。 | **PASS** | TensorLab 按预期报错：Input must be a structure. |

## `isjava`

> 本平台无 Java，恒返回 false（R2026a 对数值/char/struct 亦为 false）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isjava-normal-1` | normal | `a=isjava(1); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isjava-normal-2` | normal | `a=isjava('x'); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isjava-normal-3` | normal | `a=isjava([1 2]); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isjava-boundary-4` | boundary | `a=isjava(true); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isjava-boundary-5` | boundary | `a=isjava(@sin); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isjava-abnormal-6` | abnormal | `y=isjava();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `isjava-abnormal-7` | abnormal | `y=isjava(1,2);` | error: semantic function isjava expected 1 inputs, got 2 | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function isjava expected 1 inputs, got 2 |

## `iscom`

> 本平台无 COM，恒返回 false（R2026a 实测非 COM 输入 false）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `iscom-normal-1` | normal | `a=iscom(1); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `iscom-normal-2` | normal | `a=iscom('x'); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `iscom-normal-3` | normal | `a=iscom([1 2]); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `iscom-boundary-4` | boundary | `a=iscom(struct('a',1)); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `iscom-boundary-5` | boundary | `a=iscom(@sin); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `iscom-abnormal-6` | abnormal | `y=iscom();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `iscom-abnormal-7` | abnormal | `y=iscom(1,2);` | error: semantic function iscom expected 1 inputs, got 2 | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function iscom expected 1 inputs, got 2 |

## `isinterface`

> 本平台无 COM 接口，恒返回 false（R2026a 实测 struct/数值均 false）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isinterface-normal-1` | normal | `a=isinterface(1); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isinterface-normal-2` | normal | `a=isinterface('x'); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isinterface-normal-3` | normal | `a=isinterface(struct('a',1)); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isinterface-boundary-4` | boundary | `a=isinterface(@sin); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isinterface-boundary-5` | boundary | `a=isinterface([1 2]); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isinterface-abnormal-6` | abnormal | `y=isinterface();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `isinterface-abnormal-7` | abnormal | `y=isinterface(1,2);` | error: semantic function isinterface expected 1 inputs, got 2 | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function isinterface expected 1 inputs, got 2 |

## `istabular`

> TensorLab 无 table/timetable 类型，任何输入返回 false（R2026a 实测数值/char/struct 均为 false，零参报 minrhs）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `istabular-normal-1` | normal | `a=istabular(1); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `istabular-normal-2` | normal | `a=istabular('x'); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `istabular-normal-3` | normal | `a=istabular(struct('a',1)); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `istabular-boundary-4` | boundary | `a=istabular(true); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `istabular-boundary-5` | boundary | `a=istabular([1 2]); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `istabular-abnormal-6` | abnormal | `y=istabular();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `istabular-abnormal-7` | abnormal | `y=istabular(1,2);` | error: semantic function istabular expected 1 inputs, got 2 | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function istabular expected 1 inputs, got 2 |


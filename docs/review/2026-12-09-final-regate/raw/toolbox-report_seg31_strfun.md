# TensorLab 自写 m 函数测试报告

- 日期：2026-12-09
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261209-210835/`；日志 `target/toolbox-tests/last-run-20261209-210835.log`；逐函数 exit/elapsed `run-trace-functions-20261209-210835.json`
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
| 函数 | 14 |
| 用例 | 98 |
| PASS | 98 |
| FAIL | 0 |
| WARN | 0 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 0 |
| SKIP | 0 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 98 + FAIL 0 + WARN 0 + KNOWN 0 + KNOWN-CASE 0 + SKIP 0 + TIMEOUT 0 + CRASH 0 = **98**；分母（本轮用例数）= **98** ⇒ 相等 ✅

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
| strfun | 14 | 98 | 98 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

## `base2dec`

> 位置进制解析（0-9/A-Z，大小写均可），返回 double；跳过空格。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `base2dec-normal-1` | normal | `s=base2dec('101',2); y=[s s];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `base2dec-normal-2` | normal | `s=base2dec('ff',16); y=[s s];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `base2dec-normal-3` | normal | `s=base2dec('123',10); y=[s s];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `base2dec-boundary-4` | boundary | `s=base2dec('0',2); y=[s s];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `base2dec-boundary-5` | boundary | `s=base2dec('7',8); y=[s s];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `base2dec-abnormal-6` | abnormal | `s=base2dec();` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `base2dec-abnormal-7` | abnormal | `s=base2dec('101',1);` | error: Base must be between 2 and 36. | error: MATLAB:base2dec:InvalidBase 基数必须为介于 2 与 36 之间的整数值。 | **PASS** | TensorLab 按预期报错：Base must be between 2 and 36. |

## `dec2base`

> 非负整数转大写字符；0 -> '0'。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `dec2base-normal-1` | normal | `y=double(dec2base(255,16));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dec2base-normal-2` | normal | `y=double(dec2base(5,2));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dec2base-normal-3` | normal | `y=double(dec2base(8,8));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dec2base-boundary-4` | boundary | `s=dec2base(0,2); y=[double(s) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dec2base-boundary-5` | boundary | `s=dec2base(35,36); y=[double(s) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dec2base-abnormal-6` | abnormal | `s=dec2base();` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `dec2base-abnormal-7` | abnormal | `s=dec2base(-1,2);` | error: D must be nonnegative. | error: MATLAB:dec2base:FirstArg 第一个参数必须为整数数组，0 <= D <= flintmax。 | **PASS** | TensorLab 按预期报错：D must be nonnegative. |

## `count`

> 非重叠计数；仅 char 输入（string 数组与 pattern 对象为 gap）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `count-normal-1` | normal | `n=count('abcbcd','bc'); y=[n n];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `count-normal-2` | normal | `n=count('aaa','a'); y=[n n];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `count-normal-3` | normal | `n=count('abc','z'); y=[n n];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `count-boundary-4` | boundary | `n=count('aaa','aa'); y=[n n];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `count-boundary-5` | boundary | `n=count('x','x'); y=[n n];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `count-abnormal-6` | abnormal | `n=count();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `count-abnormal-7` | abnormal | `n=count('abc');` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `findstr`

> 短串在长串中的起点（含重叠），位置相对长串。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `findstr-normal-1` | normal | `y=findstr('abcbcd','bc');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `findstr-normal-2` | normal | `y=findstr('abcabc','abc');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `findstr-normal-3` | normal | `y=findstr('aaa','aa');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `findstr-boundary-4` | boundary | `y=findstr('bc','abcbcd');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `findstr-boundary-5` | boundary | `k=findstr('xabcx','abc'); y=[k 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `findstr-abnormal-6` | abnormal | `y=findstr();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `findstr-abnormal-7` | abnormal | `y=findstr('a');` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `hex2num`

> IEEE754 binary64 布局解析（符号1/指数11/尾数52）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `hex2num-normal-1` | normal | `v=hex2num('4008000000000000'); y=[v v];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hex2num-normal-2` | normal | `v=hex2num('3FE0000000000000'); y=[v v];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hex2num-normal-3` | normal | `v=hex2num('C002000000000000'); y=[v v];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hex2num-boundary-4` | boundary | `v=hex2num('0000000000000000'); y=[v v];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hex2num-boundary-5` | boundary | `v=hex2num('BFF0000000000000'); y=[v v];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hex2num-abnormal-6` | abnormal | `v=hex2num();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `hex2num-abnormal-7` | abnormal | `v=hex2num('xyz');` | error: Input must contain 16 hexadecimal digits. | error: MATLAB:hex2num:OutOfRange hex2num 的输入应仅包含 0-9、a-f 或 A-F。 | **PASS** | TensorLab 按预期报错：Input must contain 16 hexadecimal digits. |

## `num2hex`

> IEEE754 binary64 布局生成 16 位大写十六进制；次正规数为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `num2hex-normal-1` | normal | `y=double(num2hex(3));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `num2hex-normal-2` | normal | `y=double(num2hex(0.5));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `num2hex-normal-3` | normal | `y=double(num2hex(-2.25));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `num2hex-boundary-4` | boundary | `y=double(num2hex(1));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `num2hex-boundary-5` | boundary | `y=double(num2hex(0));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `num2hex-abnormal-6` | abnormal | `s=num2hex();` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `num2hex-abnormal-7` | abnormal | `s=num2hex('a');` | error: Input must be double or single. | error: MATLAB:num2hex:floatpointInput 输入必须为浮点值，并且不属于类 char。 | **PASS** | TensorLab 按预期报错：Input must be double or single. |

## `isstr`

> legacy 判断字符数组（标量 logical）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isstr-normal-1` | normal | `a=isstr('abc'); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isstr-normal-2` | normal | `a=isstr(5); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isstr-normal-3` | normal | `a=isstr([1 2 3]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isstr-boundary-4` | boundary | `a=isstr(''); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isstr-boundary-5` | boundary | `a=isstr({}); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isstr-abnormal-6` | abnormal | `a=isstr();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `isstr-abnormal-7` | abnormal | `a=isstr('a','b');` | error: semantic function isstr expected 1 inputs, got 2 | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function isstr expected 1 inputs, got 2 |

## `setstr`

> 数值码转字符（等价 char）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `setstr-normal-1` | normal | `y=double(setstr([72 105]));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `setstr-normal-2` | normal | `s=setstr(65); y=[double(s) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `setstr-normal-3` | normal | `y=double(setstr([97 98 99]));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `setstr-boundary-4` | boundary | `s=setstr(32); y=[double(s) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `setstr-boundary-5` | boundary | `y=double(setstr([48 57]));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `setstr-abnormal-6` | abnormal | `s=setstr();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `setstr-abnormal-7` | abnormal | `s=setstr('a','b');` | error: semantic function setstr expected 1 inputs, got 2 | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function setstr expected 1 inputs, got 2 |

## `regexptranslate`

> escape 加反斜杠；wildcard 将 * -> .*、? -> .。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `regexptranslate-normal-1` | normal | `y=double(regexptranslate('escape','a.b*c'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `regexptranslate-normal-2` | normal | `y=double(regexptranslate('wildcard','a*b?c'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `regexptranslate-normal-3` | normal | `y=double(regexptranslate('escape','abc'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `regexptranslate-boundary-4` | boundary | `y=double(regexptranslate('wildcard','*'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `regexptranslate-boundary-5` | boundary | `y=double(regexptranslate('wildcard','a?'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `regexptranslate-abnormal-6` | abnormal | `s=regexptranslate();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `regexptranslate-abnormal-7` | abnormal | `s=regexptranslate('bogus','a');` | error: Option must be 'escape' or 'wildcard'. | error: MATLAB:REGEXP:invalidOptions regexptranslate 的选项无效: bogus。 | **PASS** | TensorLab 按预期报错：Option must be 'escape' or 'wildcard'. |

## `strmatch`

> 默认前缀（区分大小写），'exact' 精确匹配；单结果返回标量。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `strmatch-normal-1` | normal | `k=strmatch('ab',{'abc';'ab';'xab'},'exact'); y=[k k];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strmatch-normal-2` | normal | `y=strmatch('ab',{'abc';'ab';'xab'});` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strmatch-normal-3` | normal | `y=strmatch('x',{'x';'xy'});` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strmatch-boundary-4` | boundary | `k=strmatch('a',{'a';'b'}); y=[k k];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strmatch-boundary-5` | boundary | `y=strmatch('AB',{'abc';'abd'});` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strmatch-abnormal-6` | abnormal | `k=strmatch();` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `strmatch-abnormal-7` | abnormal | `k=strmatch('a',5);` | error: STRS must be a cell array of character vectors. | error: MATLAB:UndefinedFunction 函数或变量 'y' 无法识别。 | **PASS** | TensorLab 按预期报错：STRS must be a cell array of character vectors. |

## `str2mat`

> 两字符串垂直拼接，空格补齐；空串行为为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `str2mat-normal-1` | normal | `y=double(str2mat('ab','cde'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `str2mat-normal-2` | normal | `y=double(str2mat('a','b'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `str2mat-normal-3` | normal | `y=double(str2mat('abc','de'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `str2mat-boundary-4` | boundary | `y=double(str2mat('x','xyz'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `str2mat-boundary-5` | boundary | `y=double(str2mat('12','3'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `str2mat-abnormal-6` | abnormal | `s=str2mat();` | error: Not enough input arguments. | error: MATLAB:UndefinedFunction 函数或变量 'y' 无法识别。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `str2mat-abnormal-7` | abnormal | `s=str2mat('ab',{});` | error: double: invalid input: conversion to double from cell is not possible | error: MATLAB:character:InvalidInput 输入必须为字符数组。 | **PASS** | TensorLab 按预期报错：double: invalid input: conversion to double from cell is not possible |

## `strvcat`

> 同 str2mat；空串行为为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `strvcat-normal-1` | normal | `y=double(strvcat('ab','cde'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strvcat-normal-2` | normal | `y=double(strvcat('a','b'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strvcat-normal-3` | normal | `y=double(strvcat('abc','de'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strvcat-boundary-4` | boundary | `y=double(strvcat('x','xyz'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strvcat-boundary-5` | boundary | `y=double(strvcat('12','3'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strvcat-abnormal-6` | abnormal | `s=strvcat();` | error: Not enough input arguments. | error: MATLAB:UndefinedFunction 函数或变量 'y' 无法识别。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `strvcat-abnormal-7` | abnormal | `s=strvcat('ab',{});` | error: double: invalid input: conversion to double from cell is not possible | error: MATLAB:UndefinedFunction 函数或变量 'y' 无法识别。 | **PASS** | TensorLab 按预期报错：double: invalid input: conversion to double from cell is not possible |

## `strread`

> m 层 `toolbox/strfun_strread/strread.m`：与 textread 同一解析器，输入为 char（内存）；**按 token 流每 nspec 个字段组一行**（换行等同空白），`'delimiter'` 可指定分隔符；**输出个数必须等于格式项个数**（R2026a 实测：`y=strread('1 2','%f %f')` 报「输出数目必须与未跳过的输入字段的数目匹配」）。gap：FORMAT 内字面量、`%c`、width、whitespace/expchars 选项。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `strread-normal-1` | normal | `[a,b]=strread('1 2 3 4','%f %f'); y=[a(1) a(2) b(1) b(2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strread-normal-2` | normal | `[a,b]=strread(sprintf('1 2\n3 4\n'),'%f %f'); y=[a(1) a(2) b(1) b(2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strread-normal-3` | normal | `[names,vals]=strread('alpha 10 beta 20','%s %d'); y=[numel(names) double(isequal(char(names{2}),'beta')) vals(2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strread-boundary-4` | boundary | `c=strread('1,2,3,4','%f','delimiter',','); y=c';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strread-boundary-5` | boundary | `c=strread('5 6 7','%f'); y=c';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strread-abnormal-6` | abnormal | `y=strread('1 2','%f','bogus','x');` | error: Unknown parameter name. | error: MATLAB:textio:dataread:UnknownOption 未知选项 'bogus'。 | **PASS** | TensorLab 按预期报错：Unknown parameter name. |
| `strread-abnormal-7` | abnormal | `y=strread('1 2','%f %f');` | error: The number of outputs must match the number of input fields. | error: MATLAB:textio:dataread:IncorrectNumberOfOutputs 输出数目必须与未跳过的输入字段的数目匹配。 | **PASS** | TensorLab 按预期报错：The number of outputs must match the number of input fields. |

## `extract`

> m 层 toolbox/strfun_extract/extract.m：PAT 按**字面文本**（regexptranslate escape）取非重叠匹配；char 输入返回 N×1 cell（无匹配 0×1），cell 输入返回同尺寸 cell（每个元素 1 个匹配；匹配数不等报错）。R2026a 实测：'ab12cd12'→2×1、'a.b.c'/'.'→2 个、'aaaa'/'aa'→2 个、cell 多匹配时为 [size(txt) n] 三维 cell。gap：pattern 对象、cell 输入每元素多匹配、string 输入。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `extract-normal-1` | normal | `r=extract('ab12cd12','12'); y=[numel(r) double(isequal(char(r{1}),'12')) double(isequal(char(r{2}),'12'))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `extract-normal-2` | normal | `r=extract('ab12cd','12'); y=[numel(r) double(isequal(char(r{1}),'12'))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `extract-normal-3` | normal | `r=extract({'a1b','c1d'},'1'); y=[numel(r) double(isequal(char(r{1}),'1')) double(isequal(char(r{2}),'1'))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `extract-boundary-4` | boundary | `r=extract('a.b.c','.'); y=[numel(r) double(isequal(char(r{1}),'.'))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `extract-boundary-5` | boundary | `r=extract('abc','z'); y=[numel(r) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `extract-abnormal-6` | abnormal | `y=extract(123,'1');` | error: First input must be text. | error: MATLAB:string:MustBeCharCellArrayOrString 第一个参数 必须为文本。 | **PASS** | TensorLab 按预期报错：First input must be text. |
| `extract-abnormal-7` | abnormal | `y=extract({'a1','b'},'1');` | error: All elements must contain the same number of matches. | error: MATLAB:string:MustHaveSameNumberOf 文本 的第 2 个元素包含 0 个 匹配，而前面的元素具有 1 个。所有元素都必须包含相同数目的 匹配。 | **PASS** | TensorLab 按预期报错：All elements must contain the same number of matches. |


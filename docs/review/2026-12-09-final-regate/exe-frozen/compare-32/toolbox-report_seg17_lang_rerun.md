# TensorLab 自写 m 函数测试报告

- 日期：2026-12-09
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261209-204443/`；日志 `target/toolbox-tests/last-run-20261209-204443.log`；逐函数 exit/elapsed `run-trace-functions-20261209-204443.json`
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
| 函数 | 7 |
| 用例 | 49 |
| PASS | 49 |
| FAIL | 0 |
| WARN | 0 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 0 |
| SKIP | 0 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 49 + FAIL 0 + WARN 0 + KNOWN 0 + KNOWN-CASE 0 + SKIP 0 + TIMEOUT 0 + CRASH 0 = **49**；分母（本轮用例数）= **49** ⇒ 相等 ✅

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
| lang | 7 | 49 | 49 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

## `nargchk`

> LOW<=N<=HIGH 时 R2026a 返回空 double []（不是空 char），否则返回字符向量（英文文案本地化，用例只比较 isempty/class）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `nargchk-normal-1` | normal | `y=[isempty(nargchk(1,3,2)) isempty(nargchk(2,3,1)) isempty(nargchk(1,3,4))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nargchk-normal-2` | normal | `y=[isempty(nargchk(0,2,1)) isempty(nargchk(0,2,2)) isempty(nargchk(3,5,2))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nargchk-normal-3` | normal | `y=[isempty(nargchk(2,4,4)) strcmp(class(nargchk(2,4,4)),'double') strcmp(class(nargchk(2,3,1)),'char')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nargchk-boundary-4` | boundary | `y=[isempty(nargchk(3,3,2)) isempty(nargchk(3,3,3)) isempty(nargchk(3,3,4))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nargchk-boundary-5` | boundary | `y=[isempty(nargchk(0,0,0)) isempty(nargchk(-3,-3,-3)) isempty(nargchk(-3,3,0))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nargchk-abnormal-6` | abnormal | `y=nargchk();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `nargchk-abnormal-7` | abnormal | `y=nargchk(1,2);` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `validatestring`

> 精确(忽略大小写)优先; 多前缀匹配时 R2026a 只接受『最短匹配是其余匹配的前缀』的情形(如 {fo,foo} 中 f -> fo); 否则 ambiguousStringChoice。返回匹配项原始大小写。只支持两参形式且 validStrings 为 cell。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `validatestring-normal-1` | normal | `y=double(validatestring('foo',{'foo','bar','baz'}));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `validatestring-normal-2` | normal | `y=double(validatestring('fo',{'foo','bar'}));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `validatestring-normal-3` | normal | `y=double(validatestring('FOO',{'foo'}));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `validatestring-boundary-4` | boundary | `y=double(validatestring('f',{'foo','food'}));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `validatestring-boundary-5` | boundary | `y=double(validatestring('foo',{'FOO','bar'}));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `validatestring-abnormal-6` | abnormal | `y=double(validatestring('zzz',{'foo'}));` | error: Input does not match any valid string. | error: MATLAB:unrecognizedStringChoice 输入 应与以下值之一匹配: 'foo' 输入 'zzz' 与任何有效值均不匹配。 | **PASS** | TensorLab 按预期报错：Input does not match any valid string. |
| `validatestring-abnormal-7` | abnormal | `y=double(validatestring('ba',{'bar','baz'}));` | error: Input matches more than one valid string. | error: MATLAB:ambiguousStringChoice 输入 应与以下值之一匹配: 'bar', 'baz' 输入 'ba' 与多个有效值匹配。 | **PASS** | TensorLab 按预期报错：Input matches more than one valid string. |

## `validateattributes`

> 校验通过时无输出, 用例用 y 哨兵确认未报错。支持 class 名/'numeric'/'float'/'integer' 与 2d/3d/scalar/vector/row/column/nonempty/nonnan/finite/real/positive/negative/nonpositive/nonnegative/nonzero/integer/size 及比较对。classes/attributes 必须是 cell; 参数名/序号形式为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `validateattributes-normal-1` | normal | `validateattributes([1 2 3],{'numeric'},{'vector'}); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `validateattributes-normal-2` | normal | `validateattributes('abc',{'char'},{'row'}); y=[2 2];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `validateattributes-normal-3` | normal | `validateattributes([1 2;3 4],{'double'},{'size',[2 2]}); y=[3 3];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `validateattributes-boundary-4` | boundary | `validateattributes([1 2 3],{'numeric'},{'>',0}); y=[4 4];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `validateattributes-boundary-5` | boundary | `validateattributes(5,{'numeric'},{'scalar','nonempty','integer'}); y=[5 5];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `validateattributes-abnormal-6` | abnormal | `validateattributes([],{'numeric'},{'nonempty'}); y=6;` | error: Input must be nonempty. | error: MATLAB:expectedNonempty 输入 应为 非空。 | **PASS** | TensorLab 按预期报错：Input must be nonempty. |
| `validateattributes-abnormal-7` | abnormal | `validateattributes([1 2 3],{'char'},{'vector'}); y=7;` | error: Input must have one of the required classes. | error: MATLAB:invalidType 输入 应为以下类型之一: char 但其类型为 double。 | **PASS** | TensorLab 按预期报错：Input must have one of the required classes. |

## `isprop`

> struct 的字段不算属性 -> 恒 false; 对象通过动态属性访问探测。gap: R2026a 本机 isprop(1,'a') 触发 Access Violation, 非对象输入未纳入对比(本实现返回 false); MATLAB 接受多余输入但本实现报错(未纳入用例)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isprop-normal-1` | normal | `y=[isprop(struct('a',1),'a') isprop(struct('a',1),'b')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isprop-normal-2` | normal | `y=[isprop(tf(1,[1 2]),'Numerator') isprop(tf(1,[1 2]),'Variable')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isprop-normal-3` | normal | `y=[isprop(tf(1,[1 2]),'Numerator') isprop(ss([-1],[1],[1],[0]),'A')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isprop-boundary-4` | boundary | `y=[isprop(tf(1,[1 2]),'Bogus') isprop(struct('a',1),'zz')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isprop-boundary-5` | boundary | `y=[isprop(ss([-1],[1],[1],[0]),'A') isprop(ss([-1],[1],[1],[0]),'D')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isprop-abnormal-6` | abnormal | `y=isprop();` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `isprop-abnormal-7` | abnormal | `[y,z]=isprop(struct('a',1),'a');` | error: semantic function isprop expected 1 outputs, got 2 | error: MATLAB:TooManyOutputs 输出参数太多。 | **PASS** | TensorLab 按预期报错：semantic function isprop expected 1 outputs, got 2 |

## `lasterr`

> R2026a 实测: lasterr('') 可清空; 本实现在用例先清空后返回空态。gap: 不能记录真实错误状态(内核无错误状态钩子)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `lasterr-normal-1` | normal | `lasterr(''); y=[numel(lasterr()) isempty(lasterr())];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lasterr-normal-2` | normal | `lasterr(''); [m,id]=lasterr(); y=[numel(m) numel(id)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lasterr-normal-3` | normal | `lasterr(''); o=lasterr(''); y=[numel(o) strcmp(class(o),'char')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lasterr-boundary-4` | boundary | `try; error('x:id','x'); catch; end; lasterr(''); y=[numel(lasterr()) isempty(lasterr())];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lasterr-boundary-5` | boundary | `lasterr(''); [m,id]=lasterr(); y=[isempty(m) isempty(id)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lasterr-abnormal-6` | abnormal | `[m,id,j]=lasterr();` | error: semantic function lasterr expected 2 outputs, got 3 | error: MATLAB:maxlhs 输出参数太多。 | **PASS** | TensorLab 按预期报错：semantic function lasterr expected 2 outputs, got 3 |
| `lasterr-abnormal-7` | abnormal | `y=lasterr('a','b');` | error: semantic function lasterr expected 1 inputs, got 2 | error: MATLAB:lasterr:badMessageIdentifier 'b' 不是有效的消息标识符。 | **PASS** | TensorLab 按预期报错：semantic function lasterr expected 1 inputs, got 2 |

## `lastwarn`

> R2026a 实测: lastwarn('') 可清空; 本实现在用例先清空后返回空态。gap: 不能记录真实警告状态(内核无警告状态钩子)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `lastwarn-normal-1` | normal | `lastwarn(''); y=[numel(lastwarn()) isempty(lastwarn())];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lastwarn-normal-2` | normal | `lastwarn(''); [m,id]=lastwarn(); y=[numel(m) numel(id)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lastwarn-normal-3` | normal | `lastwarn(''); o=lastwarn(''); y=[numel(o) strcmp(class(o),'char')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lastwarn-boundary-4` | boundary | `warning('x:probe','x'); lastwarn(''); y=[numel(lastwarn()) isempty(lastwarn())];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lastwarn-boundary-5` | boundary | `lastwarn(''); [m,id]=lastwarn(); y=[isempty(m) isempty(id)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lastwarn-abnormal-6` | abnormal | `[m,id,j]=lastwarn();` | error: semantic function lastwarn expected 2 outputs, got 3 | error: MATLAB:maxlhs 输出参数太多。 | **PASS** | TensorLab 按预期报错：semantic function lastwarn expected 2 outputs, got 3 |
| `lastwarn-abnormal-7` | abnormal | `y=lastwarn('a','b','c');` | error: semantic function lastwarn expected 1 inputs, got 3 | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function lastwarn expected 1 inputs, got 3 |

## `lasterror`

> 空态 struct 含 message/identifier/stack 三字段; R2026a 实测 lasterror('reset') 可复位。gap: stack 用空 double 占位(内核无法构造 0×0 struct 数组), 故只比较 numel; 也不能记录真实错误状态与调用栈。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `lasterror-normal-1` | normal | `lasterror('reset'); s=lasterror(); y=[numel(s.message) numel(s.identifier) numel(s.stack)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lasterror-normal-2` | normal | `lasterror('reset'); s=lasterror(); y=[isfield(s,'message') isfield(s,'identifier') isfield(s,'stack')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lasterror-normal-3` | normal | `lasterror('reset'); s=lasterror(); y=[isempty(s.message) isempty(s.identifier)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lasterror-boundary-4` | boundary | `try; error('x:id','x'); catch; end; lasterror('reset'); s=lasterror(); y=[numel(s.message) numel(s.stack)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lasterror-boundary-5` | boundary | `lasterror('reset'); s=lasterror(); y=[isfield(s,'stack') numel(s.stack)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lasterror-abnormal-6` | abnormal | `[s,t]=lasterror();` | error: semantic function lasterror expected 1 outputs, got 2 | error: MATLAB:maxlhs 输出参数太多。 | **PASS** | TensorLab 按预期报错：semantic function lasterror expected 1 outputs, got 2 |
| `lasterror-abnormal-7` | abnormal | `y=lasterror('a','b');` | error: semantic function lasterror expected 1 inputs, got 2 | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function lasterror expected 1 inputs, got 2 |


# TensorLab 自写 m 函数测试报告

- 日期：2026-12-09
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261209-204414/`；日志 `target/toolbox-tests/last-run-20261209-204414.log`；逐函数 exit/elapsed `run-trace-functions-20261209-204414.json`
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
| 函数 | 5 |
| 用例 | 35 |
| PASS | 35 |
| FAIL | 0 |
| WARN | 0 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 0 |
| SKIP | 0 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 35 + FAIL 0 + WARN 0 + KNOWN 0 + KNOWN-CASE 0 + SKIP 0 + TIMEOUT 0 + CRASH 0 = **35**；分母（本轮用例数）= **35** ⇒ 相等 ✅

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
| iofun | 5 | 35 | 35 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

## `filemarker`

> 文件/局部函数分隔符 '>'（ASCII 62）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `filemarker-normal-1` | normal | `f=filemarker(); y=[double(f) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `filemarker-normal-2` | normal | `f=filemarker(); y=[numel(f) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `filemarker-normal-3` | normal | `y=[double(filemarker()) double(filemarker())];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `filemarker-boundary-4` | boundary | `y=[double(filemarker()) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `filemarker-boundary-5` | boundary | `y=[numel(filemarker()) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `filemarker-abnormal-6` | abnormal | `y=filemarker(1);` | error: semantic function filemarker expected 0 inputs, got 1 | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function filemarker expected 0 inputs, got 1 |
| `filemarker-abnormal-7` | abnormal | `y=filemarker('x');` | error: semantic function filemarker expected 0 inputs, got 1 | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function filemarker expected 0 inputs, got 1 |

## `matfinfo`

> MATLAB R2026a 实测：合法 MAT 头（前 19 字节 'MATLAB 5.0 MAT-file' + 版本 0x0100 + 端序 'IM'/'MI'）返回 **char 'MAT-file'（8 字符）**；纯文本/空文件/不存在路径/目录/数值输入/**零参**一律返回**空 char**（不报错）；仅参数过多报 narginchk。v7.3 的 HDF5 userblock 头版本为 0x0200，一并接受。**内核限制**：CharArray 不支持 `t(1)` 索引 → 用例用 `isequal(t,'MAT-file')`/`isempty(t)` 判定。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `matfinfo-normal-1` | normal | `txt='MATLAB 5.0 MAT-file, Platform: PCWIN64, Created on: Sat Nov 25 10:00:00 2026'; n=numel(txt); h=zeros(1,128); h(1:n)=double(txt); h(126)=1; h(127)=double('I'); h(128)=double('M'); f=[tempname() '.mat']; fid=fopen(f,'w'); fwrite(fid,uint8(h),'uint8'); fwrite(fid,uint8([1 2 3]),'uint8'); fclose(fid); t=matfinfo(f); y=[double(isequal(t,'MAT-file')) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `matfinfo-normal-2` | normal | `txt='MATLAB 5.0 MAT-file, Platform: PCWIN64, Created on: Sat Nov 25 10:00:00 2026'; n=numel(txt); h=zeros(1,128); h(1:n)=double(txt); h(125)=1; h(127)=double('M'); h(128)=double('I'); f=[tempname() '.mat']; fid=fopen(f,'w'); fwrite(fid,uint8(h),'uint8'); fclose(fid); t=matfinfo(f); y=[double(isequal(t,'MAT-file')) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `matfinfo-normal-3` | normal | `f=[tempname() '.txt']; fid=fopen(f,'w'); fprintf(fid,'hello'); fclose(fid); t=matfinfo(f); y=[numel(t) double(isempty(t))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `matfinfo-boundary-4` | boundary | `f=[tempname() '.mat']; fid=fopen(f,'w'); fclose(fid); t=matfinfo(f); y=[numel(t) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `matfinfo-boundary-5` | boundary | `t=matfinfo(tempname()); y=[numel(t) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `matfinfo-abnormal-6` | abnormal | `y=matfinfo(1,2);` | error: semantic function matfinfo expected 1 inputs, got 2 | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function matfinfo expected 1 inputs, got 2 |
| `matfinfo-abnormal-7` | abnormal | `y=matfinfo('a','b');` | error: semantic function matfinfo expected 1 inputs, got 2 | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function matfinfo expected 1 inputs, got 2 |

## `prefdir`

> m 层 `toolbox/iofun_prefdir/prefdir.m`：返回 `fullfile(tempdir,'TensorLabPrefs')`（必要时创建）。R2026a 实测：返回 char 且 `isdir` 为 true；`prefdir(1)` 同样有效；`prefdir('m')` 报「输入必须为数值或逻辑标量」。**gap**：具体路径与 MATLAB 的版本化偏好目录不同（用例只断言 isdir/ischar/非空）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `prefdir-normal-1` | normal | `d=prefdir(); y=[double(isdir(d)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `prefdir-normal-2` | normal | `d=prefdir(); y=[double(numel(d)>0) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `prefdir-normal-3` | normal | `d=prefdir(); y=[double(ischar(d)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `prefdir-boundary-4` | boundary | `d=prefdir(1); y=[double(isdir(d)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `prefdir-boundary-5` | boundary | `d=prefdir(); y=[double(isdir(d)) double(ischar(d))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `prefdir-abnormal-6` | abnormal | `y=prefdir(1,2);` | error: Too many input arguments. | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：Too many input arguments. |
| `prefdir-abnormal-7` | abnormal | `y=prefdir('m');` | error: PREFDIR input must be a numeric or logical scalar. | error: MATLAB:prefs:BadInput PREFDIR 输入必须为数值或逻辑标量。 | **PASS** | TensorLab 按预期报错：PREFDIR input must be a numeric or logical scalar. |

## `isfilePathInclusive`

> m 层 toolbox/iofun_isfilePathInclusive/isfilePathInclusive.m：单参，等价 isfile（文件→1，目录/缺失/通配符→0）；R2026a 实测两参报 MATLAB:maxrhs、数值输入报 MATLAB:string:MustBeCharCellArrayOrString（本实现走内核 isfile 报错，标识符不同但同为报错）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isfilePathInclusive-normal-1` | normal | `f=strcat(tempname(),'.txt'); fid=fopen(f,'w'); fprintf(fid,'x'); fclose(fid); a=isfilePathInclusive(f); b=isfilePathInclusive(strcat(f,'zz')); y=[double(a) double(b)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isfilePathInclusive-normal-2` | normal | `d=tempname(); mkdir(d); a=isfilePathInclusive(d); b=isfilePathInclusive('C:\definitely_missing_zz'); y=[double(a) double(b)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isfilePathInclusive-normal-3` | normal | `a=isfilePathInclusive('C:\Windows\notepad.exe'); b=isfilePathInclusive('C:\Windows'); y=[double(a) double(b)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isfilePathInclusive-boundary-4` | boundary | `f=strcat(tempname(),'.txt'); fid=fopen(f,'w'); fprintf(fid,'x'); fclose(fid); a=isfilePathInclusive(strcat(f,'*')); y=[double(a) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isfilePathInclusive-boundary-5` | boundary | `a=isfilePathInclusive(upper('C:\Windows\notepad.exe')); y=[double(a) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isfilePathInclusive-abnormal-6` | abnormal | `y=isfilePathInclusive();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `isfilePathInclusive-abnormal-7` | abnormal | `y=isfilePathInclusive(123);` | error: path must be a string scalar or character vector | error: MATLAB:string:MustBeCharCellArrayOrString 输入路径 必须为文本。 | **PASS** | TensorLab 按预期报错：path must be a string scalar or character vector |

## `home`

> 内核 builtin（io/repl_fs/host.rs，sink + suppress_auto_output）：清屏 no-op（本机 R2026a home 在 -batch 下无输出正常返回）；带参数报 MATLAB:maxrhs。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `home-normal-1` | normal | `a=[1 2]; home; y=a;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `home-normal-2` | normal | `a=[3 4]; home(); y=a;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `home-normal-3` | normal | `home; a=[5 6]; y=a;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `home-boundary-4` | boundary | `a=[7 8]; home; home; y=a;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `home-boundary-5` | boundary | `a=[9 10]; home(); home; y=a;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `home-abnormal-6` | abnormal | `y=home(1);` | error: Too many input arguments. | error: MATLAB:maxlhs 输出参数太多。 | **PASS** | TensorLab 按预期报错：Too many input arguments. |
| `home-abnormal-7` | abnormal | `home('x');` | error: Too many input arguments. | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：Too many input arguments. |


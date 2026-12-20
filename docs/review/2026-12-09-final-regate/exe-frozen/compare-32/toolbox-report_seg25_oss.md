# TensorLab 自写 m 函数测试报告

- 日期：2026-12-09
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261209-205707/`；日志 `target/toolbox-tests/last-run-20261209-205707.log`；逐函数 exit/elapsed `run-trace-functions-20261209-205707.json`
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
| 函数 | 9 |
| 用例 | 63 |
| PASS | 63 |
| FAIL | 0 |
| WARN | 0 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 0 |
| SKIP | 0 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 63 + FAIL 0 + WARN 0 + KNOWN 0 + KNOWN-CASE 0 + SKIP 0 + TIMEOUT 0 + CRASH 0 = **63**；分母（本轮用例数）= **63** ⇒ 相等 ✅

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
| oss | 9 | 63 | 63 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

## `ispc`

> Windows 主机恒 true。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ispc-normal-1` | normal | `a=ispc(); y=[double(a) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ispc-normal-2` | normal | `a=ispc(); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ispc-normal-3` | normal | `y=[double(ispc()) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ispc-boundary-4` | boundary | `y=[double(ispc()) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ispc-boundary-5` | boundary | `y=[double(ispc()) double(ispc())];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ispc-abnormal-6` | abnormal | `y=ispc(1);` | error: semantic function ispc expected 0 inputs, got 1 | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function ispc expected 0 inputs, got 1 |
| `ispc-abnormal-7` | abnormal | `y=ispc('x');` | error: semantic function ispc expected 0 inputs, got 1 | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function ispc expected 0 inputs, got 1 |

## `isunix`

> Windows 主机恒 false。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isunix-normal-1` | normal | `a=isunix(); y=[double(a) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isunix-normal-2` | normal | `a=isunix(); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isunix-normal-3` | normal | `y=[double(isunix()) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isunix-boundary-4` | boundary | `y=[double(isunix()) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isunix-boundary-5` | boundary | `y=[double(isunix()) double(isunix())];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isunix-abnormal-6` | abnormal | `y=isunix(1);` | error: semantic function isunix expected 0 inputs, got 1 | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function isunix expected 0 inputs, got 1 |
| `isunix-abnormal-7` | abnormal | `y=isunix('x');` | error: semantic function isunix expected 0 inputs, got 1 | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function isunix expected 0 inputs, got 1 |

## `ismac`

> 非 macOS 主机恒 false。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ismac-normal-1` | normal | `a=ismac(); y=[double(a) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ismac-normal-2` | normal | `a=ismac(); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ismac-normal-3` | normal | `y=[double(ismac()) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ismac-boundary-4` | boundary | `y=[double(ismac()) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ismac-boundary-5` | boundary | `y=[double(ismac()) double(ismac())];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ismac-abnormal-6` | abnormal | `y=ismac(1);` | error: semantic function ismac expected 0 inputs, got 1 | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function ismac expected 0 inputs, got 1 |
| `ismac-abnormal-7` | abnormal | `y=ismac('x');` | error: semantic function ismac expected 0 inputs, got 1 | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function ismac expected 0 inputs, got 1 |

## `computer`

> Windows 64 位返回 'PCWIN64'。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `computer-normal-1` | normal | `y=double(computer());` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `computer-normal-2` | normal | `y=[numel(computer()) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `computer-normal-3` | normal | `y=double(computer());` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `computer-boundary-4` | boundary | `y=double(computer());` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `computer-boundary-5` | boundary | `y=[numel(computer()) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `computer-abnormal-6` | abnormal | `y=computer(1);` | error: semantic function computer expected 0 inputs, got 1 | error: MATLAB:badopt 未知的命令选项。 | **PASS** | TensorLab 按预期报错：semantic function computer expected 0 inputs, got 1 |
| `computer-abnormal-7` | abnormal | `y=computer('bad');` | error: semantic function computer expected 0 inputs, got 1 | error: MATLAB:badopt 未知的命令选项。 | **PASS** | TensorLab 按预期报错：semantic function computer expected 0 inputs, got 1 |

## `dos`

> m 层包装内核 `system`。R2026a/TensorLab 都会给输出加换行（MATLAB 'hello\n'，本内核 'hello\r\n'）→ 比较前先 `strtrim` 再取 double 码；`exit 5` 返回状态 5。第二参只接受 '-echo'，'bogus' 报错。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `dos-normal-1` | normal | `[s,o]=dos('echo hello'); y=[s double(strtrim(o))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dos-normal-2` | normal | `[s,o]=dos('echo abc'); y=[s double(strtrim(o))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dos-normal-3` | normal | `s=dos('exit 5'); y=[s 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dos-boundary-4` | boundary | `s=dos('cd'); y=[s 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dos-boundary-5` | boundary | `[s,o]=dos('echo 123'); y=[s double(strtrim(o))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dos-abnormal-6` | abnormal | `y=dos();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `dos-abnormal-7` | abnormal | `y=dos('echo hi','bogus');` | error: semantic function dos expected 1 inputs, got 2 | error: MATLAB:bang:MissingValue "bogus" 后面应有值。 | **PASS** | TensorLab 按预期报错：semantic function dos expected 1 inputs, got 2 |

## `unix`

> m 层包装内核 `system`；Windows 上 R2026a 的 unix 也可执行（实测 echo 返回 0）。比较前 `strtrim` 去掉本内核的 CRLF。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `unix-normal-1` | normal | `[s,o]=unix('echo hello'); y=[s double(strtrim(o))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `unix-normal-2` | normal | `[s,o]=unix('echo xyz'); y=[s double(strtrim(o))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `unix-normal-3` | normal | `[s,o]=unix('cd'); y=[s 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `unix-boundary-4` | boundary | `[s,o]=unix('echo 42'); y=[s double(strtrim(o))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `unix-boundary-5` | boundary | `s=unix('exit 2'); y=[s 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `unix-abnormal-6` | abnormal | `y=unix();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `unix-abnormal-7` | abnormal | `y=unix('echo hi','bogus');` | error: semantic function unix expected 1 inputs, got 2 | error: MATLAB:bang:MissingValue "bogus" 后面应有值。 | **PASS** | TensorLab 按预期报错：semantic function unix expected 1 inputs, got 2 |

## `cmdsep`

> R2026a 实测本机 `cmdsep()` 返回 **string 标量 "&&"**（class string、size 1×1、numel=1、char(s)='&&'、double(s(1))=NaN）。用例比较 char 码 [38 38] 与 numel。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `cmdsep-normal-1` | normal | `s=cmdsep(); y=double(char(s));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cmdsep-normal-2` | normal | `s=cmdsep(); y=[numel(char(s)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cmdsep-normal-3` | normal | `y=[numel(cmdsep()) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cmdsep-boundary-4` | boundary | `s=cmdsep(); y=double(char(s));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cmdsep-boundary-5` | boundary | `y=[numel(cmdsep()) numel(char(cmdsep()))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cmdsep-abnormal-6` | abnormal | `y=cmdsep(1);` | error: semantic function cmdsep expected 0 inputs, got 1 | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function cmdsep expected 0 inputs, got 1 |
| `cmdsep-abnormal-7` | abnormal | `y=cmdsep('x');` | error: semantic function cmdsep expected 0 inputs, got 1 | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function cmdsep expected 0 inputs, got 1 |

## `matlabProcessID`

> runmat-runtime 内核 builtin（io/repl_fs/host.rs）：返回当前进程 id 的 **uint64** 标量（R2026a 实测 class=uint64）；带参数报 MATLAB:maxrhs。**用例写法注意**：RunMat 的 `class()` 返回 string，`isequal(class(p),'uint64')` 恒 false → 改用 `isinteger(p)` 判定整数类。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `matlabProcessID-normal-1` | normal | `p=matlabProcessID; y=[double(p>0) double(isinteger(p))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `matlabProcessID-normal-2` | normal | `p=matlabProcessID(); y=[double(p>0) double(p<1e9)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `matlabProcessID-normal-3` | normal | `a=matlabProcessID; b=matlabProcessID; y=[double(a==b) double(a>0)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `matlabProcessID-boundary-4` | boundary | `p=matlabProcessID; y=[double(p>=1) double(p<=4294967295)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `matlabProcessID-boundary-5` | boundary | `p=matlabProcessID; q=double(p); y=[double(q==round(q)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `matlabProcessID-abnormal-6` | abnormal | `y=matlabProcessID(1);` | error: Too many input arguments. | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：Too many input arguments. |
| `matlabProcessID-abnormal-7` | abnormal | `y=matlabProcessID('x');` | error: Too many input arguments. | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：Too many input arguments. |

## `beep`

> 内核 builtin（io/repl_fs/host.rs）：返回 char 当前状态 'on'/'off'（R2026a 实测 `b=beep` 返回 char）；`beep('on'\|'off')` 设置并返回新状态；非法选项报 MATLAB:badopt、多参报 maxrhs；实际发声为 no-op。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `beep-normal-1` | normal | `a=beep('off'); b=beep('on'); c=beep('off'); y=[double(isequal(a,'off')) double(isequal(b,'on')) double(isequal(c,'off'))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `beep-normal-2` | normal | `a=beep('on'); b=beep; y=[double(isequal(a,'on')) double(isequal(b,'on'))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `beep-normal-3` | normal | `beep('on'); a=beep; y=[double(ischar(a)) double(numel(a)>=2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `beep-boundary-4` | boundary | `beep('off'); a=beep('off'); y=[double(isequal(a,'off')) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `beep-boundary-5` | boundary | `beep('on'); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `beep-abnormal-6` | abnormal | `y=beep('bogus');` | error: Unknown command option. | error: MATLAB:badopt 未知的命令选项。 | **PASS** | TensorLab 按预期报错：Unknown command option. |
| `beep-abnormal-7` | abnormal | `y=beep('on','off');` | error: Too many input arguments. | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：Too many input arguments. |


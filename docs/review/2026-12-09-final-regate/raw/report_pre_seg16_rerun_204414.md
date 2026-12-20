# TensorLab 自写 m 函数测试报告

- 日期：2026-12-09
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261209-204312/`；日志 `target/toolbox-tests/last-run-20261209-204312.log`；逐函数 exit/elapsed `run-trace-functions-20261209-204312.json`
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
| 函数 | 13 |
| 用例 | 91 |
| PASS | 91 |
| FAIL | 0 |
| WARN | 0 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 0 |
| SKIP | 0 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 91 + FAIL 0 + WARN 0 + KNOWN 0 + KNOWN-CASE 0 + SKIP 0 + TIMEOUT 0 + CRASH 0 = **91**；分母（本轮用例数）= **91** ⇒ 相等 ✅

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
| io | 13 | 91 | 91 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

## `filesep`

> Windows 文件分隔符 '\'（ASCII 92），1×1 char。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `filesep-normal-1` | normal | `f=filesep(); y=[double(f) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `filesep-normal-2` | normal | `f=filesep(); y=[numel(f) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `filesep-normal-3` | normal | `y=[double(filesep()) double(filesep())];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `filesep-boundary-4` | boundary | `y=[double(filesep()) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `filesep-boundary-5` | boundary | `f=filesep(); y=[double(f) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `filesep-abnormal-6` | abnormal | `y=filesep(1);` | error: semantic function filesep expected 0 inputs, got 1 | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function filesep expected 0 inputs, got 1 |
| `filesep-abnormal-7` | abnormal | `y=filesep(1,2);` | error: semantic function filesep expected 0 inputs, got 2 | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function filesep expected 0 inputs, got 2 |

## `ftell`

> R2026a 实测：初始 0、读 1 字节后 1、fseek 后同步；fseek(0,'eof') 后为文件长度 3；**标准流 ftell(1) 返回 -1**；无效 fid 报 badfid_mx。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ftell-normal-1` | normal | `f=[tempname() '.bin']; fid=fopen(f,'w'); fwrite(fid,uint8([10 20 30]),'uint8'); fclose(fid); fid=fopen(f,'r'); y=[ftell(fid) 0]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ftell-normal-2` | normal | `f=[tempname() '.bin']; fid=fopen(f,'w'); fwrite(fid,uint8([10 20 30]),'uint8'); fclose(fid); fid=fopen(f,'r'); a=fread(fid,1,'uint8'); y=[ftell(fid) a]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ftell-normal-3` | normal | `f=[tempname() '.bin']; fid=fopen(f,'w'); fwrite(fid,uint8([10 20 30]),'uint8'); fclose(fid); fid=fopen(f,'r'); fseek(fid,2,'bof'); y=[ftell(fid) 0]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ftell-boundary-4` | boundary | `f=[tempname() '.bin']; fid=fopen(f,'w'); fwrite(fid,uint8([10 20 30]),'uint8'); fclose(fid); fid=fopen(f,'r'); fseek(fid,0,'eof'); y=[ftell(fid) 0]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ftell-boundary-5` | boundary | `y=[ftell(1) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ftell-abnormal-6` | abnormal | `y=ftell(9999);` | error: ftell: invalid file identifier. Use fopen to generate a valid file ID. | error: MATLAB:badfid_mx 文件标识符无效。使用 fopen 生成有效的文件标识符。 | **PASS** | TensorLab 按预期报错：ftell: invalid file identifier. Use fopen to generate a valid file ID. |
| `ftell-abnormal-7` | abnormal | `y=ftell('x');` | error: ftell: file identifier must be a numeric scalar | error: MATLAB:FileIO:InvalidFid 文件标识符无效。使用 fopen 生成有效的文件标识符。 | **PASS** | TensorLab 按预期报错：ftell: file identifier must be a numeric scalar |

## `fseek`

> R2026a 实测：成功返回 0；目标越界（cof 超出 EOF）返回 -1 **且位置保持不变**；位置可停在 EOF（== 长度）；非法 origin 报 badorigin_mx、无效 fid 报 badfid_mx。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `fseek-normal-1` | normal | `f=[tempname() '.bin']; fid=fopen(f,'w'); fwrite(fid,uint8([10 20 30]),'uint8'); fclose(fid); fid=fopen(f,'r'); s=fseek(fid,1,'bof'); a=fread(fid,1,'uint8'); y=[s a]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fseek-normal-2` | normal | `f=[tempname() '.bin']; fid=fopen(f,'w'); fwrite(fid,uint8([10 20 30]),'uint8'); fclose(fid); fid=fopen(f,'r'); s=fseek(fid,0,'eof'); y=[s ftell(fid)]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fseek-normal-3` | normal | `f=[tempname() '.bin']; fid=fopen(f,'w'); fwrite(fid,uint8([10 20 30]),'uint8'); fclose(fid); fid=fopen(f,'r'); s=fseek(fid,-1,'eof'); a=fread(fid,1,'uint8'); y=[s a]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fseek-boundary-4` | boundary | `f=[tempname() '.bin']; fid=fopen(f,'w'); fwrite(fid,uint8([10 20 30]),'uint8'); fclose(fid); fid=fopen(f,'r'); s=fseek(fid,10,'cof'); y=[s ftell(fid)]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fseek-boundary-5` | boundary | `f=[tempname() '.bin']; fid=fopen(f,'w'); fwrite(fid,uint8([10 20 30]),'uint8'); fclose(fid); fid=fopen(f,'r'); fseek(fid,2,'bof'); s=fseek(fid,1,'cof'); y=[s ftell(fid)]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fseek-abnormal-6` | abnormal | `f=[tempname() '.bin']; fid=fopen(f,'w'); fwrite(fid,uint8([1 2]),'uint8'); fclose(fid); fid=fopen(f,'r'); y=fseek(fid,0,'bad');` | error: fseek: origin must be 'bof', 'cof', or 'eof' | error: MATLAB:badorigin_mx 原点无效。 | **PASS** | TensorLab 按预期报错：fseek: origin must be 'bof', 'cof', or 'eof' |
| `fseek-abnormal-7` | abnormal | `y=fseek(9999,0,'bof');` | error: fseek: invalid file identifier. Use fopen to generate a valid file ID. | error: MATLAB:badfid_mx 文件标识符无效。使用 fopen 生成有效的文件标识符。 | **PASS** | TensorLab 按预期报错：fseek: invalid file identifier. Use fopen to generate a valid file ID. |

## `ferror`

> 正常/标准流均返回空 char 与 0（R2026a 实测 `[] 0`）；单输出为消息 char；**读到 EOF 后 errnum=-4**（R2026a 实测，消息文本本地化不比较）；无效 fid 报 badfid_mx。内核把 I/O 失败抛为运行时错误，消息文本不复刻。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ferror-normal-1` | normal | `f=[tempname() '.bin']; fid=fopen(f,'w'); fwrite(fid,uint8([10 20 30]),'uint8'); fclose(fid); fid=fopen(f,'r'); [m,e]=ferror(fid); y=[numel(m) e]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ferror-normal-2` | normal | `f=[tempname() '.bin']; fid=fopen(f,'w'); fwrite(fid,uint8([10 20 30]),'uint8'); fclose(fid); fid=fopen(f,'r'); a=fread(fid,10,'uint8'); [m,e]=ferror(fid); y=[e 0]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ferror-normal-3` | normal | `f=[tempname() '.bin']; fid=fopen(f,'w'); fwrite(fid,uint8([10 20 30]),'uint8'); fclose(fid); fid=fopen(f,'r'); fseek(fid,1,'bof'); [msg,err]=ferror(fid); y=[numel(msg) err]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ferror-boundary-4` | boundary | `[m,e]=ferror(1); y=[numel(m) e];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ferror-boundary-5` | boundary | `f=[tempname() '.bin']; fid=fopen(f,'w'); fwrite(fid,uint8([1]),'uint8'); fclose(fid); fid=fopen(f,'r'); m=ferror(fid); y=[numel(m) 0]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ferror-abnormal-6` | abnormal | `y=ferror(9999);` | error: ferror: invalid file identifier. Use fopen to generate a valid file ID. | error: MATLAB:badfid_mx 文件标识符无效。使用 fopen 生成有效的文件标识符。 | **PASS** | TensorLab 按预期报错：ferror: invalid file identifier. Use fopen to generate a valid file ID. |
| `ferror-abnormal-7` | abnormal | `y=ferror();` | error: expected 1 args, got 0 | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：expected 1 args, got 0 |

## `isdir`

> m 层包装内核 `isfolder`。R2026a 实测：目录→1、不存在→0、普通文件→0、空串→0、数值输入报 string:MustBeCharCellArrayOrString。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isdir-normal-1` | normal | `y=[double(isdir(pwd)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdir-normal-2` | normal | `y=[double(isdir(tempname())) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdir-normal-3` | normal | `f=[tempname() '.txt']; fid=fopen(f,'w'); fprintf(fid,'x'); fclose(fid); y=[double(isdir(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdir-boundary-4` | boundary | `y=[double(isdir('')) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdir-boundary-5` | boundary | `y=[double(isdir(filesep())) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdir-abnormal-6` | abnormal | `y=isdir(123);` | error: path must be a string scalar or character vector | error: MATLAB:string:MustBeCharCellArrayOrString 输入路径 必须为文本。 | **PASS** | TensorLab 按预期报错：path must be a string scalar or character vector |
| `isdir-abnormal-7` | abnormal | `y=isdir();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `zip`

> 内核 builtin（`io/archive/zipwrite.rs`，复用 zip crate 与 unzip）：输入可为 char 或 cell；绝对路径按**基名**入档（R2026a 实测解压到 outdir/基名）；缺失输入报 fileDoesNotExist；整包解压后读回字节比较。gap：rootfolder 第三参、加密、ZIP64-only。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `zip-normal-1` | normal | `d=[tempname() '.txt']; fid=fopen(d,'w'); fprintf(fid,'hello'); fclose(fid); zf=[tempname() '.zip']; zip(zf,d); od=[tempname() '_z']; unzip(zf,od); [p,n,e]=fileparts(d); fid=fopen(fullfile(od,strcat(n,e)),'r'); c=fread(fid,100,'uint8'); fclose(fid); y=c';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `zip-normal-2` | normal | `d=[tempname() '.bin']; fid=fopen(d,'w'); fwrite(fid,uint8([1 2 3 255]),'uint8'); fclose(fid); zf=[tempname() '.zip']; zip(zf,d); od=[tempname() '_z']; unzip(zf,od); [p,n,e]=fileparts(d); fid=fopen(fullfile(od,strcat(n,e)),'r'); c=fread(fid,100,'uint8'); fclose(fid); y=c';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `zip-normal-3` | normal | `d1=[tempname() '.txt']; fid=fopen(d1,'w'); fprintf(fid,'ab'); fclose(fid); d2=[tempname() '.txt']; fid=fopen(d2,'w'); fprintf(fid,'cde'); fclose(fid); zf=[tempname() '.zip']; zip(zf,{d1,d2}); od=[tempname() '_z']; unzip(zf,od); [p,n1,e]=fileparts(d1); fid=fopen(fullfile(od,strcat(n1,e)),'r'); c1=fread(fid,100,'uint8'); fclose(fid); [p,n2,e]=fileparts(d2); fid=fopen(fullfile(od,strcat(n2,e)),'r'); c2=fread(fid,100,'uint8'); fclose(fid); y=[c1(1) c1(2) c2(1) c2(2) c2(3)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `zip-boundary-4` | boundary | `d=[tempname() '.txt']; fid=fopen(d,'w'); fclose(fid); zf=[tempname() '.zip']; zip(zf,d); od=[tempname() '_z']; unzip(zf,od); [p,n,e]=fileparts(d); fid=fopen(fullfile(od,strcat(n,e)),'r'); c=fread(fid,100,'uint8'); fclose(fid); y=[numel(c) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `zip-boundary-5` | boundary | `d=[tempname() '.bin']; fid=fopen(d,'w'); fwrite(fid,uint8(7),'uint8'); fclose(fid); zf=[tempname() '.zip']; zip(zf,d); od=[tempname() '_z']; unzip(zf,od); [p,n,e]=fileparts(d); fid=fopen(fullfile(od,strcat(n,e)),'r'); c=fread(fid,100,'uint8'); fclose(fid); y=[c(1) numel(c)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `zip-abnormal-6` | abnormal | `y=zip([tempname() '.zip'], tempname());` | error: zip: file "f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b194ce631071f1c0000250c0000000000000011" does not exist | error: MATLAB:zip:fileDoesNotExist 文件 "F:\软件开发\UAVWallOBSTCLsMonitor\.tmp_user\tp76634f31_509e_440d_b246_ab64960a69fd" 不存在。 | **PASS** | TensorLab 按预期报错：zip: file "f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b194ce631071f1c0000250c0000000000000011" does not exist |
| `zip-abnormal-7` | abnormal | `y=zip();` | error: expected 2 args, got 0 | error: MATLAB:minrhs 参数列表无效。 函数需要另外 2 个输入。 | **PASS** | TensorLab 按预期报错：expected 2 args, got 0 |

## `tar`

> 内核 builtin（`io/archive/tarwrite.rs`，tar crate GNU 头）：输入可为 char 或 cell；文件夹递归且条目带**目录名前缀**（R2026a 实测 `pkg/x.txt`）；绝对路径按基名入档；`untar` 两参返回解压全路径、单参返回条目名（R2026a 实测）；缺失输入报 tar:fileDoesNotExist。gap：gzip 压缩流、verbose 参数。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `tar-normal-1` | normal | `d=[tempname() '.txt']; fid=fopen(d,'w'); fprintf(fid,'hello'); fclose(fid); tf=[tempname() '.tar']; tar(tf,d); od=[tempname() '_t']; untar(tf,od); [p,n,e]=fileparts(d); fid=fopen(fullfile(od,strcat(n,e)),'r'); c=fread(fid,100,'uint8'); fclose(fid); y=c';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tar-normal-2` | normal | `d=[tempname() '.bin']; fid=fopen(d,'w'); fwrite(fid,uint8([1 2 3 255]),'uint8'); fclose(fid); tf=[tempname() '.tar']; tar(tf,d); od=[tempname() '_t']; untar(tf,od); [p,n,e]=fileparts(d); fid=fopen(fullfile(od,strcat(n,e)),'r'); c=fread(fid,100,'uint8'); fclose(fid); y=c';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tar-normal-3` | normal | `d1=[tempname() '.txt']; fid=fopen(d1,'w'); fprintf(fid,'ab'); fclose(fid); d2=[tempname() '.txt']; fid=fopen(d2,'w'); fprintf(fid,'cde'); fclose(fid); tf=[tempname() '.tar']; tar(tf,{d1,d2}); od=[tempname() '_t']; untar(tf,od); [p,n1,e]=fileparts(d1); fid=fopen(fullfile(od,strcat(n1,e)),'r'); c1=fread(fid,100,'uint8'); fclose(fid); [p,n2,e]=fileparts(d2); fid=fopen(fullfile(od,strcat(n2,e)),'r'); c2=fread(fid,100,'uint8'); fclose(fid); y=[c1(1) c1(2) c2(1) c2(2) c2(3)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tar-boundary-4` | boundary | `d=[tempname() '.txt']; fid=fopen(d,'w'); fclose(fid); tf=[tempname() '.tar']; tar(tf,d); od=[tempname() '_t']; untar(tf,od); [p,n,e]=fileparts(d); fid=fopen(fullfile(od,strcat(n,e)),'r'); c=fread(fid,100,'uint8'); fclose(fid); y=[numel(c) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tar-boundary-5` | boundary | `d=[tempname() '.bin']; fid=fopen(d,'w'); fwrite(fid,uint8(7),'uint8'); fclose(fid); tf=[tempname() '.tar']; tar(tf,d); od=[tempname() '_t']; untar(tf,od); [p,n,e]=fileparts(d); fid=fopen(fullfile(od,strcat(n,e)),'r'); c=fread(fid,100,'uint8'); fclose(fid); y=[c(1) numel(c)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tar-abnormal-6` | abnormal | `y=tar([tempname() '.tar'], tempname());` | error: tar: file "f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b194ce727592e60000010f00000000000000011" does not exist | error: MATLAB:tar:fileDoesNotExist 文件 "F:\软件开发\UAVWallOBSTCLsMonitor\.tmp_user\tpc1d997bd_d4c6_4133_9128_dd708647b554" 不存在。 | **PASS** | TensorLab 按预期报错：tar: file "f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b194ce727592e60000010f00000000000000011" does not exist |
| `tar-abnormal-7` | abnormal | `y=tar();` | error: expected 2 args, got 0 | error: MATLAB:narginchk:notEnoughInputs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：expected 2 args, got 0 |

## `fscanf`

> 内核 builtin（`io/filetext/scan.rs`）：`%d/%i/%u`、`%f/%e/%g`、`%s`、`%c`（宽度）与格式串字面量；sizeA 支持标量元素数 / `[m n]` / `[m Inf]`（列主序填充）。R2026a 实测：`%d` 返回 **n×1 double 列向量**，第二输出为**已转换元素数**；`%s` 返回**拼接后的 char 行向量**（不含分隔空格，`alpha beta gamma` → 14 字符）；`[2 2]` 为列主序 `[1 3;2 4]`；无效 fid 报 badfid_mx。gap：`%i` 的十六/八进制前缀、数值字段宽度、`%[` 扫描集、数值与字符混用。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `fscanf-normal-1` | normal | `f=[tempname() '.txt']; fid=fopen(f,'w'); fprintf(fid,'1 2 3 4 5'); fclose(fid); fid=fopen(f,'r'); a=fscanf(fid,'%d'); fclose(fid); y=a';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fscanf-normal-2` | normal | `f=[tempname() '.txt']; fid=fopen(f,'w'); fprintf(fid,'1 2 3 4 5'); fclose(fid); fid=fopen(f,'r'); [a,c]=fscanf(fid,'%d'); fclose(fid); y=[a(1) a(5) c];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fscanf-normal-3` | normal | `f=[tempname() '.txt']; fid=fopen(f,'w'); fprintf(fid,'alpha beta gamma'); fclose(fid); fid=fopen(f,'r'); s=fscanf(fid,'%s'); fclose(fid); y=[numel(s) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fscanf-boundary-4` | boundary | `f=[tempname() '.txt']; fid=fopen(f,'w'); fprintf(fid,'1 2 3 4 5'); fclose(fid); fid=fopen(f,'r'); a=fscanf(fid,'%d',3); fclose(fid); y=a';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fscanf-boundary-5` | boundary | `f=[tempname() '.txt']; fid=fopen(f,'w'); fprintf(fid,'1 2 3 4 5 6 7 8 9 10'); fclose(fid); fid=fopen(f,'r'); a=fscanf(fid,'%d',[2 Inf]); fclose(fid); y=[size(a,1) size(a,2) a(2,5)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fscanf-abnormal-6` | abnormal | `y=fscanf(9999,'%d');` | error: fscanf: invalid file identifier. Use fopen to generate a valid file ID. | error: MATLAB:badfid_mx 文件标识符无效。使用 fopen 生成有效的文件标识符。 | **PASS** | TensorLab 按预期报错：fscanf: invalid file identifier. Use fopen to generate a valid file ID. |
| `fscanf-abnormal-7` | abnormal | `y=fscanf();` | error: fscanf: not enough input arguments | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：fscanf: not enough input arguments |

## `textread`

> m 层 `toolbox/io_textread/textread.m`（legacy 接口）：空白分隔或 `'delimiter'` 指定分隔符；`'headerlines'` 跳过首行；FORMAT 之后可跟数值 N 限制行数；`%s` 返回 cell、数值返回列向量。R2026a 实测：3 行 `%f %f` → 两列 [1 3 5]/[2 4 6]；N=2 截断；`,` 分隔可用；`%s %d` 返回 cell + double；缺文件报 `MATLAB:textread:FileNotFound`。**内核坑**：`regexp(...,'split')` 与 `strsplit` 返回的 cell 元素是 **string**（不是 char），且对 string 再 strsplit 会得到 string 数组无法 `{}` 索引 → 必须 `char(...)` 归一。gap：FORMAT 中的字面量文本、`%c`、宽度、`whitespace`/`emptyvalue`/`commentstyle` 参数。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `textread-normal-1` | normal | `f=[tempname() '.txt']; fid=fopen(f,'w'); fprintf(fid,'1 2\n3 4\n5 6\n'); fclose(fid); [a,b]=textread(f,'%f %f'); y=[a(1) a(2) a(3) b(1) b(2) b(3)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `textread-normal-2` | normal | `f=[tempname() '.txt']; fid=fopen(f,'w'); fprintf(fid,'1 2\n3 4\n5 6\n'); fclose(fid); [a,b]=textread(f,'%f %f',2); y=[a(1) a(2) b(1) b(2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `textread-normal-3` | normal | `f=[tempname() '.txt']; fid=fopen(f,'w'); fprintf(fid,'alpha 10\nbeta 20\n'); fclose(fid); [names,vals]=textread(f,'%s %d'); y=[numel(names) double(isequal(char(names{1}),'alpha')) vals(1) vals(2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `textread-boundary-4` | boundary | `f=[tempname() '.csv']; fid=fopen(f,'w'); fprintf(fid,'1,2\n3,4\n'); fclose(fid); [a,b]=textread(f,'%f %f','delimiter',','); y=[a(1) a(2) b(1) b(2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `textread-boundary-5` | boundary | `f=[tempname() '.txt']; fid=fopen(f,'w'); fprintf(fid,'# header\n7 8\n'); fclose(fid); [a,b]=textread(f,'%f %f','headerlines',1); y=[a(1) b(1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `textread-abnormal-6` | abnormal | `y=textread([tempname() '.txt'],'%f');` | error: The file was not found. | error: MATLAB:textread:FileNotFound 未找到文件。 | **PASS** | TensorLab 按预期报错：The file was not found. |
| `textread-abnormal-7` | abnormal | `y=textread();` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `openedFiles`

> 内核 builtin（`io/filetext/opened.rs`）：返回当前 `fopen` 打开文件的 **fid 行向量**（升序，排除 stdin/stdout/stderr）。R2026a 实测：打开 2 个文件 → `[3 4]`；关掉第 1 个 → `[4]`；全部关闭 → **0×0 double**；带参数调用报 `MATLAB:maxrhs`。**用例只断言「刚打开的 fid 在列表里 / 已关闭的不在」**，因为 MATLAB 侧同一进程会累积前面用例遗留的句柄、fid 绝对值和总数都不可移植。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `openedFiles-normal-1` | normal | `f=[tempname() '.txt']; fid=fopen(f,'w'); s=openedFiles(); y=[double(any(s==fid)) double(numel(s)>=1)]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `openedFiles-normal-2` | normal | `f1=[tempname() '.txt']; fid1=fopen(f1,'w'); f2=[tempname() '.txt']; fid2=fopen(f2,'w'); s=openedFiles(); y=[double(any(s==fid1)) double(any(s==fid2))]; fclose(fid1); fclose(fid2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `openedFiles-normal-3` | normal | `f=[tempname() '.txt']; fid=fopen(f,'w'); s=openedFiles(); y=[double(sum(s==fid)) double(numel(s)>=1)]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `openedFiles-boundary-4` | boundary | `f1=[tempname() '.txt']; fid1=fopen(f1,'w'); f2=[tempname() '.txt']; fid2=fopen(f2,'w'); fclose(fid1); s=openedFiles(); y=[double(any(s==fid1)) double(any(s==fid2))]; fclose(fid2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `openedFiles-boundary-5` | boundary | `f=[tempname() '.txt']; fid=fopen(f,'w'); s=openedFiles(); y=[double(all(s>=3)) 0]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `openedFiles-abnormal-6` | abnormal | `y=openedFiles(1);` | error: openedFiles: too many input arguments | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：openedFiles: too many input arguments |
| `openedFiles-abnormal-7` | abnormal | `y=openedFiles(1,2);` | error: openedFiles: too many input arguments | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：openedFiles: too many input arguments |

## `writestruct`

> m 层 toolbox/io_writestruct/writestruct.m：XML 输出与 R2026a 逐字节一致（UTF-8 头、4 空格缩进、字段按创建顺序、向量逐元素重复、空数值字段省略、空 char 输出 <e></e>、char 仅转义 & < >、logical 为 true/false、数值按 num2str 的 5 位有效数字）。gap：'FileType' JSON、struct 数组、矩阵字段（MATLAB 本身报错）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `writestruct-normal-1` | normal | `S=struct('z',2,'a',1); f=strcat(tempname(),'.xml'); writestruct(S,f); y=double(fileread(f));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `writestruct-normal-2` | normal | `T=struct('x',[1.234567890123456 2],'y','a&b<c>','l',true,'m',pi); f=strcat(tempname(),'.xml'); writestruct(T,f); y=double(fileread(f));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `writestruct-normal-3` | normal | `U=struct('c',struct('d',4.5),'e','','n',[]); f=strcat(tempname(),'.xml'); writestruct(U,f); y=double(fileread(f));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `writestruct-boundary-4` | boundary | `S=struct(); f=strcat(tempname(),'.xml'); writestruct(S,f); y=double(fileread(f));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `writestruct-boundary-5` | boundary | `V=struct('s','it''s','q',1.5e-8,'r',1000000000); f=strcat(tempname(),'.xml'); writestruct(V,f); y=double(fileread(f));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `writestruct-abnormal-6` | abnormal | `y=writestruct(struct('a',1));` | error: Not enough input arguments. | error: MATLAB:TooManyOutputs 输出参数太多。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `writestruct-abnormal-7` | abnormal | `y=writestruct(5,strcat(tempname(),'.xml'));` | error: Unsupported input type. | error: MATLAB:TooManyOutputs 输出参数太多。 | **PASS** | TensorLab 按预期报错：Unsupported input type. |

## `readvars`

> m 层 toolbox/io_readvars/readvars.m：按逗号/空白自动分隔，跳过开头非数值表头；数值列→double 列向量，文本列→cell 列；单输出只取第一列。R2026a 实测：带表头 CSV 跳过表头、空白 3 列逐列返回、混列时文本列为 cell。gap：'VariableNames'/'OutputType' 等选项、变长行、文件不存在报错标识符不同（本实现统一 MATLAB:textio:textio:FileNotFound）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `readvars-normal-1` | normal | `f=strcat(tempname(),'.csv'); fid=fopen(f,'w'); fprintf(fid,'a,b\n1,2\n3,4\n'); fclose(fid); [a,b]=readvars(f); y=[a(1) a(2) b(1) b(2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `readvars-normal-2` | normal | `f=strcat(tempname(),'.txt'); fid=fopen(f,'w'); fprintf(fid,'1 2 3\n4 5 6\n7 8 9\n'); fclose(fid); [p,q,r]=readvars(f); y=[p(1) p(3) q(2) r(1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `readvars-normal-3` | normal | `f=strcat(tempname(),'.csv'); fid=fopen(f,'w'); fprintf(fid,'1,2\n3,4\n'); fclose(fid); X=readvars(f); y=[X(1) X(2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `readvars-boundary-4` | boundary | `f=strcat(tempname(),'.csv'); fid=fopen(f,'w'); fprintf(fid,'x,y\n1,hello\n3,world\n'); fclose(fid); [m,n]=readvars(f); y=[m(1) m(2) numel(n) double(isequal(char(n{1}),'hello'))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `readvars-boundary-5` | boundary | `f=strcat(tempname(),'.txt'); fid=fopen(f,'w'); fprintf(fid,'5\n6\n7\n'); fclose(fid); a=readvars(f); y=[a(1) a(3)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `readvars-abnormal-6` | abnormal | `y=readvars(strcat(tempname(),'.csv'));` | error: Unable to open file. | error: MATLAB:textio:textio:FileNotFound 找不到或无法打开 'F:\软件开发\UAVWallOBSTCLsMonitor\.tmp_user\tp07f430ff_d89b_40e2_898f_bf5ed6554481.csv'。请检查路径和文件名或文件权限。 | **PASS** | TensorLab 按预期报错：Unable to open file. |
| `readvars-abnormal-7` | abnormal | `y=readvars();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `isSymbolicLink`

> 内核 builtin（io/repl_fs/host.rs）：vfs::symlink_metadata_async + is_symlink；普通文件/目录/缺失/通配符→false（R2026a 实测）；数值输入报 MATLAB:string:MustBeCharCellArrayOrString、零参报错。gap：真实符号链接用例（Windows 需开发者模式，未纳入）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isSymbolicLink-normal-1` | normal | `f=strcat(tempname(),'.txt'); fid=fopen(f,'w'); fprintf(fid,'x'); fclose(fid); a=isSymbolicLink(f); d=tempname(); mkdir(d); b=isSymbolicLink(d); y=[double(a) double(b)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isSymbolicLink-normal-2` | normal | `a=isSymbolicLink('C:\Windows\notepad.exe'); b=isSymbolicLink('C:\definitely_missing_zz'); y=[double(a) double(b)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isSymbolicLink-normal-3` | normal | `d=tempname(); mkdir(d); a=isSymbolicLink(d); y=[double(a) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isSymbolicLink-boundary-4` | boundary | `f=strcat(tempname(),'.txt'); fid=fopen(f,'w'); fprintf(fid,'x'); fclose(fid); a=isSymbolicLink(upper(f)); y=[double(a) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isSymbolicLink-boundary-5` | boundary | `a=isSymbolicLink(strcat(tempname(),'*')); y=[double(a) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isSymbolicLink-abnormal-6` | abnormal | `y=isSymbolicLink(123);` | error: Input path must be text. | error: MATLAB:string:MustBeCharCellArrayOrString 输入路径 必须为文本。 | **PASS** | TensorLab 按预期报错：Input path must be text. |
| `isSymbolicLink-abnormal-7` | abnormal | `y=isSymbolicLink();` | error: expected exactly one input argument | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：expected exactly one input argument |


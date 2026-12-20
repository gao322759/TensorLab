# TensorLab 自写 m 函数测试报告

- 日期：2026-12-09
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261209-205016/`；日志 `target/toolbox-tests/last-run-20261209-205016.log`；逐函数 exit/elapsed `run-trace-functions-20261209-205016.json`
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
| 函数 | 12 |
| 用例 | 79 |
| PASS | 79 |
| FAIL | 0 |
| WARN | 0 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 0 |
| SKIP | 0 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 79 + FAIL 0 + WARN 0 + KNOWN 0 + KNOWN-CASE 0 + SKIP 0 + TIMEOUT 0 + CRASH 0 = **79**；分母（本轮用例数）= **79** ⇒ 相等 ✅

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
| matlab_sci | 12 | 79 | 79 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

## `h5create`

> m 层用 H5WRITE 物化零/填充数组创建数据集；Datatype 数值类与 FillValue 已支持；chunk/压缩/TextEncoding/string 数据集与「已存在」检查为 gap。用例用 tempname() 规避 MATLAB run() 改变当前目录。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `h5create-normal-1` | normal | `f=tempname(); h5create(f,'/d',[2 3]); v=h5read(f,'/d'); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `h5create-normal-2` | normal | `f=tempname(); h5create(f,'/u',[2 2],'Datatype','uint8'); v=h5read(f,'/u'); y=double(v(:));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `h5create-normal-3` | normal | `f=tempname(); h5create(f,'/v',[1 5],'Datatype','single'); v=h5read(f,'/v'); y=double(v);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `h5create-boundary-4` | boundary | `f=tempname(); h5create(f,'/s',[1 1]); v=h5read(f,'/s'); y=[v 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `h5create-boundary-5` | boundary | `f=tempname(); h5create(f,'/g',[2 2],'FillValue',7); v=h5read(f,'/g'); y=double(v(:));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `h5create-abnormal-6` | abnormal | `y=h5create(tempname(),'/x');` | error: H5CREATE requires FILENAME, DATASET and SIZE. | error: MATLAB:TooManyOutputs 输出参数太多。 | **PASS** | TensorLab 按预期报错：H5CREATE requires FILENAME, DATASET and SIZE. |
| `h5create-abnormal-7` | abnormal | `y=h5create(tempname(),'/x',[2 2],'Datatype','nosuch');` | error: Unsupported DATATYPE. | error: MATLAB:TooManyOutputs 输出参数太多。 | **PASS** | TensorLab 按预期报错：Unsupported DATATYPE. |

## `h5readatt`

> 内核内置：数值属性按 f64、字符串属性按变长 Unicode 读取；整型属性未覆盖。注意 MATLAB 的 h5writeatt 要求文件已存在（先 h5create），本内核会自动建文件（超集，用例不依赖该差异）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `h5readatt-normal-1` | normal | `f=tempname(); h5create(f,'/d',[1 1]); h5writeatt(f,'/','v',7); y=[h5readatt(f,'/','v') 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `h5readatt-normal-2` | normal | `f=tempname(); h5create(f,'/d',[1 1]); h5writeatt(f,'/','a',[1 2 3]); v=h5readatt(f,'/','a'); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `h5readatt-normal-3` | normal | `f=tempname(); h5create(f,'/d',[1 1]); h5writeatt(f,'/','t','abc'); ch=h5readatt(f,'/','t'); y=double([ch ' ']);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `h5readatt-boundary-4` | boundary | `f=tempname(); h5create(f,'/d',[2 2]); h5writeatt(f,'/d','u',5); y=[h5readatt(f,'/d','u') 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `h5readatt-boundary-5` | boundary | `f=tempname(); h5create(f,'/d',[1 1]); h5writeatt(f,'/','k',1); h5writeatt(f,'/','k',2); y=[h5readatt(f,'/','k') 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `h5readatt-abnormal-6` | abnormal | `f=tempname(); h5create(f,'/d',[1 1]); h5writeatt(f,'/','k',1); y=h5readatt(f,'/','nosuch');` | error: h5readatt: unable to read attribute nosuch | error: MATLAB:imagesci:hdf5lib:libraryError HDF5 库遇到错误并生成了以下栈跟踪信息: H5O__attr_open_by_name can't locate attribute: 'nosuch' | **PASS** | TensorLab 按预期报错：h5readatt: unable to read attribute nosuch |
| `h5readatt-abnormal-7` | abnormal | `y=h5readatt(tempname(),'/','a');` | error: h5readatt: unable to open f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b194e8a235b255c000036c00000000000000006 | error: MATLAB:imagesci:hdf5io:resourceNotFound 无法打开 'F:\软件开发\UAVWallOBSTCLsMonitor\.tmp_user\tp83809f27_886b_4eff_81c3_575af01864b2'。文件或文件夹未找到。 | **PASS** | TensorLab 按预期报错：h5readatt: unable to open f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b194e8a235b255c000036c00000000000000006 |

## `nccreate`

> 内核内置：纯 Rust CDF-1/CDF-2 写入器（读-改-写整文件，O(文件大小)）。未指定 Datatype 时按 double 建零填充变量；NetCDF-4 写入、unlimited 维为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `nccreate-normal-1` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2,'y',3},'Format','classic'); v=ncread(f,'v'); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nccreate-normal-2` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2,'y',2},'Datatype','single','Format','classic'); v=ncread(f,'v'); y=double(v(:));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nccreate-normal-3` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'n',4},'Format','64bit'); v=ncread(f,'v'); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nccreate-boundary-4` | boundary | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',1,'y',1},'Format','classic'); v=ncread(f,'v'); y=[v 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nccreate-boundary-5` | boundary | `f=[tempname() '.nc']; nccreate(f,'a','Dimensions',{'x',2},'Format','classic'); nccreate(f,'b','Dimensions',{'x',2},'Format','classic'); v=ncread(f,'b'); y=[numel(v) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nccreate-abnormal-6` | abnormal | `y=nccreate([tempname() '.nc'],'v');` | error: real: invalid input: unsupported input type output_list; expected numeric, logical, or char input | error: MATLAB:TooManyOutputs 输出参数太多。 | **PASS** | TensorLab 按预期报错：real: invalid input: unsupported input type output_list; expected numeric, logical, or char input |
| `nccreate-abnormal-7` | abnormal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); y=nccreate(f,'v','Dimensions',{'x',2},'Format','classic');` | error: nccreate: variable 'v' already exists | error: MATLAB:TooManyOutputs 输出参数太多。 | **PASS** | TensorLab 按预期报错：nccreate: variable 'v' already exists |

## `ncwrite`

> 写入已有变量；数据必须放得下（或配合 start）。文件整体重写，record 变量与 NetCDF-4 写入为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ncwrite-normal-1` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2,'y',3},'Format','classic'); ncwrite(f,'v',[1 2 3;4 5 6]); v=ncread(f,'v'); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncwrite-normal-2` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',3},'Format','classic'); ncwrite(f,'v',[7;8;9]); v=ncread(f,'v'); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncwrite-normal-3` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2,'y',2},'Format','classic'); ncwrite(f,'v',[1.5 2.5;3.5 4.5]); v=ncread(f,'v'); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncwrite-boundary-4` | boundary | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2,'y',3},'Format','classic'); ncwrite(f,'v',[9 9 9],[2 1]); v=ncread(f,'v'); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncwrite-boundary-5` | boundary | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',1,'y',1},'Format','classic'); ncwrite(f,'v',5); v=ncread(f,'v'); y=[v 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncwrite-abnormal-6` | abnormal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); y=ncwrite(f,'nosuch',[1 2]);` | error: ncwrite: variable 'nosuch' not found | error: MATLAB:TooManyOutputs 输出参数太多。 | **PASS** | TensorLab 按预期报错：ncwrite: variable 'nosuch' not found |
| `ncwrite-abnormal-7` | abnormal | `y=ncwrite([tempname() '.nc'],'v',[1 2]);` | error: ncwrite: unable to read 'f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b194e8b3989fbc800002fc80000000000000006.nc': 系统找不到指定的文件。 (os error 2) | error: MATLAB:TooManyOutputs 输出参数太多。 | **PASS** | TensorLab 按预期报错：ncwrite: unable to read 'f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b194e8b3989fbc800002fc80000000000000006.nc': 系统找不到指定的文件。 (os error 2) |

## `ncread`

> 内核内置：CDF-1/2 直读 + NetCDF-4（HDF5）读；一维变量按列向量返回（MATLAB 语义）；start/count/stride 为一基。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ncread-normal-1` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2,'y',3},'Format','classic'); ncwrite(f,'v',[1 2 3;4 5 6]); v=ncread(f,'v'); y=[size(v,1) size(v,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncread-normal-2` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',3},'Format','classic'); ncwrite(f,'v',[1;2;3]); v=ncread(f,'v'); y=[size(v,1) size(v,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncread-normal-3` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2,'y',3},'Format','classic'); ncwrite(f,'v',[1 2 3;4 5 6]); v=ncread(f,'v'); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncread-boundary-4` | boundary | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',4,'y',3},'Format','classic'); ncwrite(f,'v',[1 2 3;4 5 6;7 8 9;10 11 12]); v=ncread(f,'v',[2 1],[2 2],[1 1]); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncread-boundary-5` | boundary | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2,'y',3},'Format','classic'); ncwrite(f,'v',[1 2 3;4 5 6]); v=ncread(f,'v',[1 2],[2 2]); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncread-abnormal-6` | abnormal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); y=ncread(f,'nosuch');` | error: ncread: variable 'nosuch' not found | error: MATLAB:imagesci:netcdf:unknownLocation 在文件中找不到变量或组 "nosuch"。 | **PASS** | TensorLab 按预期报错：ncread: variable 'nosuch' not found |
| `ncread-abnormal-7` | abnormal | `y=ncread([tempname() '.nc'],'v');` | error: ncread: unable to read 'f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b194e8c25335cdc00003be80000000000000006.nc': 系统找不到指定的文件。 (os error 2) | error: MATLAB:imagesci:netcdf:unableToOpenFileforRead 无法打开文件 "F:\软件开发\UAVWallOBSTCLsMonitor\.tmp_user\tp22c97ede_17c1_4e54_9e35_9f4d4f895cf6.nc"。 | **PASS** | TensorLab 按预期报错：ncread: unable to read 'f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b194e8c25335cdc00003be80000000000000006.nc': 系统找不到指定的文件。 (os error 2) |

## `ncreadatt`

> 全局（'/'）与变量属性均支持；char 属性返回字符数组，数值属性返回行向量。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ncreadatt-normal-1` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); ncwriteatt(f,'/','title','demo'); y=double(ncreadatt(f,'/','title'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncreadatt-normal-2` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); ncwriteatt(f,'v','units','K'); ch=ncreadatt(f,'v','units'); y=double([ch ' ']);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncreadatt-normal-3` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); ncwriteatt(f,'/','version',3); y=[ncreadatt(f,'/','version') 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncreadatt-boundary-4` | boundary | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); ncwriteatt(f,'/','scale',[1.5 2.5]); y=ncreadatt(f,'/','scale');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncreadatt-boundary-5` | boundary | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); ncwriteatt(f,'v','flag',0); y=[ncreadatt(f,'v','flag') 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncreadatt-abnormal-6` | abnormal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); y=ncreadatt(f,'/','nosuch');` | error: ncreadatt: attribute 'nosuch' not found | error: MATLAB:imagesci:netcdf:libraryFailure NetCDF 库在执行 "inqAtt" 函数期间遇到错误: "Attribute not found (NC_ENOTATT)"。 | **PASS** | TensorLab 按预期报错：ncreadatt: attribute 'nosuch' not found |
| `ncreadatt-abnormal-7` | abnormal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); y=ncreadatt(f,'nosuch','a');` | error: ncreadatt: variable 'nosuch' not found | error: MATLAB:imagesci:netcdf:unknownLocation 在文件中找不到变量或组 "nosuch"。 | **PASS** | TensorLab 按预期报错：ncreadatt: variable 'nosuch' not found |

## `ncwriteatt`

> 同名属性覆盖写；文件整体重写。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ncwriteatt-normal-1` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); ncwriteatt(f,'/','institution','TensorLab'); y=double(ncreadatt(f,'/','institution'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncwriteatt-normal-2` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); ncwriteatt(f,'v','units','m/s'); y=double(ncreadatt(f,'v','units'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncwriteatt-normal-3` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); ncwriteatt(f,'/','id',42); y=[ncreadatt(f,'/','id') 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncwriteatt-boundary-4` | boundary | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); ncwriteatt(f,'/','a','x'); ncwriteatt(f,'/','a','yy'); y=double(ncreadatt(f,'/','a'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncwriteatt-boundary-5` | boundary | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); ncwriteatt(f,'/','empty',''); ch=ncreadatt(f,'/','empty'); y=[numel(ch) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncwriteatt-abnormal-6` | abnormal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); y=ncwriteatt(f,'nosuch','a',1);` | error: ncwriteatt: variable 'nosuch' not found | error: MATLAB:TooManyOutputs 输出参数太多。 | **PASS** | TensorLab 按预期报错：ncwriteatt: variable 'nosuch' not found |
| `ncwriteatt-abnormal-7` | abnormal | `y=ncwriteatt([tempname() '.nc'],'v','a',1);` | error: ncwriteatt: unable to read 'f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b194e8d389ef04c000046140000000000000006.nc': 系统找不到指定的文件。 (os error 2) | error: MATLAB:TooManyOutputs 输出参数太多。 | **PASS** | TensorLab 按预期报错：ncwriteatt: unable to read 'f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b194e8d389ef04c000046140000000000000006.nc': 系统找不到指定的文件。 (os error 2) |

## `ncinfo`

> Dimensions/Variables/Attributes 以 cell-of-struct 返回（内核无 struct array 值类型，与 dir/h5info 同约定）；只比较数量与 Size。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ncinfo-normal-1` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2,'y',3},'Format','classic'); i=ncinfo(f); y=[numel(i.Variables) numel(i.Dimensions) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncinfo-normal-2` | normal | `f=[tempname() '.nc']; nccreate(f,'a','Dimensions',{'x',2},'Format','classic'); nccreate(f,'b','Dimensions',{'y',4},'Format','classic'); i=ncinfo(f); y=[numel(i.Variables) numel(i.Dimensions) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncinfo-normal-3` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2,'y',3},'Format','classic'); i=ncinfo(f,'v'); y=[numel(i.Size) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncinfo-boundary-4` | boundary | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',1},'Format','classic'); i=ncinfo(f); y=[numel(i.Variables) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncinfo-boundary-5` | boundary | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2,'y',3},'Format','classic'); i=ncinfo(f,'v'); sz=i.Size; y=sz(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncinfo-abnormal-6` | abnormal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); y=ncinfo(f,'nosuch');` | error: ncinfo: variable 'nosuch' not found | error: MATLAB:imagesci:netcdf:unknownLocation 在文件中找不到变量或组 "nosuch"。 | **PASS** | TensorLab 按预期报错：ncinfo: variable 'nosuch' not found |
| `ncinfo-abnormal-7` | abnormal | `y=ncinfo([tempname() '.nc']);` | error: ncinfo: unable to read 'f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b194e8e22974a4c000038680000000000000006.nc': 系统找不到指定的文件。 (os error 2) | error: MATLAB:imagesci:netcdf:unableToOpenFileforRead 无法打开文件 "F:\软件开发\UAVWallOBSTCLsMonitor\.tmp_user\tp6bbcf376_4f04_43fc_b724_617625d860f2.nc"。 | **PASS** | TensorLab 按预期报错：ncinfo: unable to read 'f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b194e8e22974a4c000038680000000000000006.nc': 系统找不到指定的文件。 (os error 2) |

## `ncwriteschema`

> 按 ncinfo schema 重建维度与变量（不复制数据）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ncwriteschema-normal-1` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2,'y',3},'Format','classic'); i=ncinfo(f); g=[tempname() '.nc']; ncwriteschema(g,i); v=ncread(g,'v'); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncwriteschema-normal-2` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',4},'Format','classic'); i=ncinfo(f); g=[tempname() '.nc']; ncwriteschema(g,i); i2=ncinfo(g); y=[numel(i2.Variables) numel(i2.Dimensions) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncwriteschema-boundary-3` | boundary | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',1},'Format','classic'); i=ncinfo(f); g=[tempname() '.nc']; ncwriteschema(g,i); v=ncread(g,'v'); y=[v 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncwriteschema-abnormal-4` | abnormal | `y=ncwriteschema([tempname() '.nc'],42);` | error: ncwriteschema: schema must be a structure returned by ncinfo | error: MATLAB:TooManyOutputs 输出参数太多。 | **PASS** | TensorLab 按预期报错：ncwriteschema: schema must be a structure returned by ncinfo |

## `fitswrite`

> 内核内置：FITS 主 HDU（2880 字节头块 + 大端图像数据，BITPIX=-64）；表/扩展 HDU 与 WCS 为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `fitswrite-normal-1` | normal | `f=[tempname() '.fits']; fitswrite([1 2 3;4 5 6],f); y=fitsread(f); y=y(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fitswrite-normal-2` | normal | `f=[tempname() '.fits']; fitswrite([1 2 3 4],f); v=fitsread(f); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fitswrite-normal-3` | normal | `f=[tempname() '.fits']; fitswrite([1.5 2.5;3.5 4.5;5.5 6.5],f); v=fitsread(f); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fitswrite-boundary-4` | boundary | `f=[tempname() '.fits']; fitswrite([7;8;9],f); v=fitsread(f); y=[size(v,1) size(v,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fitswrite-boundary-5` | boundary | `f=[tempname() '.fits']; fitswrite(42,f); v=fitsread(f); y=[v 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fitswrite-abnormal-6` | abnormal | `y=fitswrite('abc',[tempname() '.fits']);` | error: fitswrite: image data must be numeric | error: MATLAB:TooManyOutputs 输出参数太多。 | **PASS** | TensorLab 按预期报错：fitswrite: image data must be numeric |
| `fitswrite-abnormal-7` | abnormal | `y=fitsread([tempname() '.fits']);` | error: fitsread: unable to read 'f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b194e8f262d8fa400003aa40000000000000006.fits': 系统找不到指定的文件。 (os error 2) | error: MATLAB:imagesci:fits:fileOpenError 无法打开文件。文件可能已损坏，或者文件名可能包含不支持的字符。 | **PASS** | TensorLab 按预期报错：fitsread: unable to read 'f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b194e8f262d8fa400003aa40000000000000006.fits': 系统找不到指定的文件。 (os error 2) |

## `fitsread`

> 读主 HDU 图像；非 Primary 扩展名报不支持。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `fitsread-normal-1` | normal | `f=[tempname() '.fits']; fitswrite([1 2 3;4 5 6],f); v=fitsread(f); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fitsread-normal-2` | normal | `f=[tempname() '.fits']; fitswrite([1 2;3 4;5 6],f); v=fitsread(f); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fitsread-normal-3` | normal | `f=[tempname() '.fits']; fitswrite([0 1;2 3],f); v=fitsread(f); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fitsread-boundary-4` | boundary | `f=[tempname() '.fits']; fitswrite(5,f); v=fitsread(f); y=[v 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fitsread-boundary-5` | boundary | `f=[tempname() '.fits']; fitswrite([1 2 3;4 5 6],f); v=fitsread(f,'Primary'); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fitsread-abnormal-6` | abnormal | `y=fitsread([tempname() '.fits']);` | error: fitsread: unable to read 'f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b194e900e2f1bac00002e6c0000000000000005.fits': 系统找不到指定的文件。 (os error 2) | error: MATLAB:imagesci:fits:fileOpenError 无法打开文件。文件可能已损坏，或者文件名可能包含不支持的字符。 | **PASS** | TensorLab 按预期报错：fitsread: unable to read 'f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b194e900e2f1bac00002e6c0000000000000005.fits': 系统找不到指定的文件。 (os error 2) |
| `fitsread-abnormal-7` | abnormal | `y=fitsread(42);` | error: fitsread: expected filename as a string scalar or character vector | error: MATLAB:openDiskFile:invalidType FILENAME 应为以下类型之一: char, string 但其类型为 double。 | **PASS** | TensorLab 按预期报错：fitsread: expected filename as a string scalar or character vector |

## `fitsinfo`

> 只比较 PrimaryData.Size（头部卡片数量取决于写入方，不做对比）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `fitsinfo-normal-1` | normal | `f=[tempname() '.fits']; fitswrite([1 2 3;4 5 6],f); i=fitsinfo(f); pd=i.PrimaryData; sz=pd.Size; y=sz(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fitsinfo-normal-2` | normal | `f=[tempname() '.fits']; fitswrite([1 2 3 4],f); i=fitsinfo(f); pd=i.PrimaryData; sz=pd.Size; y=sz(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fitsinfo-normal-3` | normal | `f=[tempname() '.fits']; fitswrite([1;2;3],f); i=fitsinfo(f); pd=i.PrimaryData; y=[size(pd.Size,1) size(pd.Size,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fitsinfo-boundary-4` | boundary | `f=[tempname() '.fits']; fitswrite([0 0;0 0],f); i=fitsinfo(f); pd=i.PrimaryData; sz=pd.Size; y=sz(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fitsinfo-abnormal-5` | abnormal | `y=fitsinfo([tempname() '.fits']);` | error: fitsinfo: unable to read 'f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b194e902dcd12c000003d640000000000000004.fits': 系统找不到指定的文件。 (os error 2) | error: MATLAB:imagesci:fits:fileOpenError 无法打开文件。文件可能已损坏，或者文件名可能包含不支持的字符。 | **PASS** | TensorLab 按预期报错：fitsinfo: unable to read 'f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b194e902dcd12c000003d640000000000000004.fits': 系统找不到指定的文件。 (os error 2) |


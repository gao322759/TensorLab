# TensorLab 自写 m 函数测试报告

- 日期：2026-12-09
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261209-203138/`；日志 `target/toolbox-tests/last-run-20261209-203138.log`；逐函数 exit/elapsed `run-trace-functions-20261209-203138.json`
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
| 函数 | 8 |
| 用例 | 58 |
| PASS | 58 |
| FAIL | 0 |
| WARN | 0 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 0 |
| SKIP | 0 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 58 + FAIL 0 + WARN 0 + KNOWN 0 + KNOWN-CASE 0 + SKIP 0 + TIMEOUT 0 + CRASH 0 = **58**；分母（本轮用例数）= **58** ⇒ 相等 ✅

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
| images | 8 | 58 | 58 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

## `getrangefromclass`

> R2026a 实测映射：double/single/logical→[0 1]、uint8→[0 255]、int8→[-128 127]、uint16→[0 65535]、int16→[-32768 32767]、uint32→[0 4294967295]、int32→[-2147483648 2147483647]；输出 1×2 double。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `getrangefromclass-normal-1` | normal | `y=getrangefromclass(uint8(5));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `getrangefromclass-normal-2` | normal | `y=getrangefromclass(int16(5));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `getrangefromclass-normal-3` | normal | `y=getrangefromclass(single(5));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `getrangefromclass-boundary-4` | boundary | `y=getrangefromclass(true);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `getrangefromclass-boundary-5` | boundary | `y=getrangefromclass(1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `getrangefromclass-abnormal-6` | abnormal | `y=getrangefromclass('x');` | error: getrangefromclass: input must be numeric or logical | error: MATLAB:getrangefromclass:invalidType 第 1 个输入, I, 应为以下类型之一: double, single, uint8, uint16, uint32, uint64, int8, int16, int32, int64, logical, int64, uint… | **PASS** | TensorLab 按预期报错：getrangefromclass: input must be numeric or logical |
| `getrangefromclass-abnormal-7` | abnormal | `y=getrangefromclass();` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `cmap2gray`

> R2026a 实测：亮度权重 [0.298936021293775, 0.587043074451121, 0.114020904255103]，输出 m×3（三列相同）double；输入必须是 double（single 报 invalidType）；非 m×3 报 invalidSizeForColormap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `cmap2gray-normal-1` | normal | `y=cmap2gray([1 0 0;0 1 0;0 0 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cmap2gray-normal-2` | normal | `y=cmap2gray([0.5 0.5 0.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cmap2gray-normal-3` | normal | `y=cmap2gray([0.1 0.2 0.3;0.4 0.5 0.6]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cmap2gray-boundary-4` | boundary | `y=cmap2gray([1 1 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cmap2gray-boundary-5` | boundary | `y=cmap2gray(zeros(2,3));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cmap2gray-abnormal-6` | abnormal | `y=cmap2gray(single([1 0 0]));` | error: cmap2gray: colormap must be double precision | error: MATLAB:cmap2gray:invalidType 位置 1 处的参数无效。 MAP 应为以下类型之一: double 但其类型为 single。 | **PASS** | TensorLab 按预期报错：cmap2gray: colormap must be double precision |
| `cmap2gray-abnormal-7` | abnormal | `y=cmap2gray([1 0;0 1]);` | error: cmap2gray: colormap must be an m-by-3 matrix | error: MATLAB:images:cmap2gray:invalidSizeForColormap 位置 1 处的参数无效。 MAP 必须为 m x 3 的数组。 | **PASS** | TensorLab 按预期报错：cmap2gray: colormap must be an m-by-3 matrix |

## `isdicom`

> DICOM = 128 字节前导 + 偏移 128 处的 'DICM'。R2026a 实测：132 个 0 → false；129..132 为 DICM → true；'DICM' 出现在偏移 0 → false；文件不足 132 字节 → false；文件不存在 → 报 fileOpen。返回 logical。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isdicom-normal-1` | normal | `b=zeros(1,132); b(129:132)=[68 73 67 77]; f=tempname(); fid=fopen(f,'w'); fwrite(fid,uint8(b),'uint8'); fclose(fid); y=[double(isdicom(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdicom-normal-2` | normal | `b=zeros(1,132); f=tempname(); fid=fopen(f,'w'); fwrite(fid,uint8(b),'uint8'); fclose(fid); y=[double(isdicom(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdicom-normal-3` | normal | `f=tempname(); fid=fopen(f,'w'); fwrite(fid,uint8('hello world'),'uint8'); fclose(fid); y=[double(isdicom(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdicom-boundary-4` | boundary | `b=zeros(1,131); f=tempname(); fid=fopen(f,'w'); fwrite(fid,uint8(b),'uint8'); fclose(fid); y=[double(isdicom(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdicom-boundary-5` | boundary | `b=zeros(1,200); b(1:4)=[68 73 67 77]; f=tempname(); fid=fopen(f,'w'); fwrite(fid,uint8(b),'uint8'); fclose(fid); y=[double(isdicom(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdicom-abnormal-6` | abnormal | `y=isdicom(tempname());` | error: isdicom: cannot open file | error: images:isdicom:fileOpen 无法打开要读取的文件。 | **PASS** | TensorLab 按预期报错：isdicom: cannot open file |
| `isdicom-abnormal-7` | abnormal | `y=isdicom();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `isdpx`

> DPX 魔数：大端 'SDPX'(83 68 80 88) 或小端 'XPDS'(88 80 68 83)。R2026a 实测两者均 true；文本/不足 4 字节 → false；文件不存在 → 报 fileOpen。返回 logical。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isdpx-normal-1` | normal | `f=tempname(); fid=fopen(f,'w'); fwrite(fid,uint8([83 68 80 88 0 0 0 0]),'uint8'); fclose(fid); y=[double(isdpx(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdpx-normal-2` | normal | `f=tempname(); fid=fopen(f,'w'); fwrite(fid,uint8([88 80 68 83 0 0 0 0]),'uint8'); fclose(fid); y=[double(isdpx(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdpx-normal-3` | normal | `f=tempname(); fid=fopen(f,'w'); fwrite(fid,uint8('hello'),'uint8'); fclose(fid); y=[double(isdpx(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdpx-boundary-4` | boundary | `f=tempname(); fid=fopen(f,'w'); fwrite(fid,uint8([65 66 67 68]),'uint8'); fclose(fid); y=[double(isdpx(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdpx-boundary-5` | boundary | `f=tempname(); fid=fopen(f,'w'); fwrite(fid,uint8([0 0 0 0]),'uint8'); fclose(fid); y=[double(isdpx(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdpx-abnormal-6` | abnormal | `y=isdpx(tempname());` | error: isdpx: cannot open file | error: MATLAB:images:isnitf:fileOpen 无法打开文件 "F:\软件开发\UAVWallOBSTCLsMonitor\.tmp_user\tp90d0a8a8_a0bd_44a2_b74e_386d5e914237": 没有这样的文件或目录。 | **PASS** | TensorLab 按预期报错：isdpx: cannot open file |
| `isdpx-abnormal-7` | abnormal | `y=isdpx();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `im2gray`

> R2026a 实测：2-D 输入原样返回（保持 class）；3-D 且第 3 维=3 → rgb2gray（double→double、uint8→uint8、single→single）；3-D 但第 3 维≠3 报 invalidThirdDimSize。实现对 2-D 直通、其余调用内核 rgb2gray。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `im2gray-normal-1` | normal | `R=zeros(2,2,3); R(:,:,1)=[0.2 0.4;0.6 0.8]; R(:,:,2)=[0.1 0.3;0.5 0.7]; R(:,:,3)=[0.05 0.25;0.45 0.65]; y=im2gray(R);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=1.226e-15 |
| `im2gray-normal-2` | normal | `R=zeros(2,2,3); R(:,:,1)=[0.2 0.4;0.6 0.8]; R(:,:,2)=[0.1 0.3;0.5 0.7]; R(:,:,3)=[0.05 0.25;0.45 0.65]; y=im2gray(uint8(round(255*R)));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `im2gray-normal-3` | normal | `y=im2gray([0.2 0.5;0.8 0.1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `im2gray-boundary-4` | boundary | `y=im2gray(single([0.2 0.5]));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `im2gray-boundary-5` | boundary | `R=zeros(2,1,3); R(:,1,1)=[0.2;0.6]; R(:,1,2)=[0.1;0.5]; R(:,1,3)=[0.05;0.45]; y=im2gray(R);` | ok | ok | **PASS** | max_abs=5.551e-16 max_rel=1.059e-15 |
| `im2gray-abnormal-6` | abnormal | `R=zeros(2,2,2); R(:,:,1)=[0.2 0.5;0.8 0.1]; R(:,:,2)=[0.3 0.6;0.9 0.2]; y=im2gray(R);` | error: im2gray: truecolor image must be M-by-N-by-3 | error: MATLAB:images:im2gray:invalidThirdDimSize 位置 1 处的参数无效。 对于 RGB 输入，I 必须为 m×n×3 的数组。 | **PASS** | TensorLab 按预期报错：im2gray: truecolor image must be M-by-N-by-3 |
| `im2gray-abnormal-7` | abnormal | `y=im2gray();` | error: Not enough input arguments. | error: MATLAB:minrhs 参数列表无效。 函数需要另外 1 个输入。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `isnitf`

> R2026a 实测（黑盒构造）：需文件 ≥ 354 字节且前 9 字节为 `NITF` + 两位数字 + '.' + 两位数字；**200 字节的合法魔数文件仍返回 false**（头部长度不足），400/1000 字节返回 true；普通文本/全零文件 false；缺文件报 `images:isnitf:fileOpen`。实现用 fseek/ftell 取长度后只读前 9 字节。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isnitf-normal-1` | normal | `h=zeros(1,1000); h(1:9)=double('NITF02.10'); f=[tempname() '.nitf']; fid=fopen(f,'w'); fwrite(fid,uint8(h),'uint8'); fclose(fid); y=[double(isnitf(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isnitf-normal-2` | normal | `h=zeros(1,400); h(1:9)=double('NITF01.10'); f=[tempname() '.nitf']; fid=fopen(f,'w'); fwrite(fid,uint8(h),'uint8'); fclose(fid); y=[double(isnitf(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isnitf-normal-3` | normal | `h=zeros(1,1000); f=[tempname() '.bin']; fid=fopen(f,'w'); fwrite(fid,uint8(h),'uint8'); fclose(fid); y=[double(isnitf(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isnitf-boundary-4` | boundary | `h=zeros(1,200); h(1:9)=double('NITF02.10'); f=[tempname() '.nitf']; fid=fopen(f,'w'); fwrite(fid,uint8(h),'uint8'); fclose(fid); y=[double(isnitf(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isnitf-boundary-5` | boundary | `f=[tempname() '.txt']; fid=fopen(f,'w'); fprintf(fid,'hello'); fclose(fid); y=[double(isnitf(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isnitf-abnormal-6` | abnormal | `y=isnitf(tempname());` | error: Unable to open the file. | error: images:isnitf:fileOpen 无法打开文件 "F:\软件开发\UAVWallOBSTCLsMonitor\.tmp_user\tp698ab8a9_9059_47cf_937b_4b8ec1bca6a7": 没有这样的文件或目录。 | **PASS** | TensorLab 按预期报错：Unable to open the file. |
| `isnitf-abnormal-7` | abnormal | `y=isnitf();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `imtile`

> m 层 toolbox/images_imtile/imtile.m：2-D 同尺寸同类图像拼接；默认网格 rows=round(sqrt(n))、cols=ceil(n/rows)（R2026a 实测 n=5/6→2×3、n=7→3×3）；支持 'GridSize'/'BorderSize'，背景填 0、超出网格的图像丢弃。gap：异尺寸自动 imresize、混类归一化、'BackgroundColor'/'ThumbnailSize'/'Frames'、RGB 3-D。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `imtile-normal-1` | normal | `y=imtile({uint8([1 2;3 4]),uint8([5 6;7 8])});` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imtile-normal-2` | normal | `y=imtile({uint8([1 2;3 4]),uint8([5 6;7 8]),uint8([9 10;11 12])});` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imtile-normal-3` | normal | `y=imtile({[1 2;3 4],[5 6;7 8]});` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imtile-normal-4` | normal | `y=imtile({uint8([1 2;3 4]),uint8([5 6;7 8]),uint8([9 10;11 12]),uint8([1 2;3 4]),uint8([5 6;7 8]),uint8([9 10;11 12]),uint8([1 2;3 4]),uint8([5 6;7 8]),uint8([9 10;11 12])});` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imtile-boundary-5` | boundary | `y=imtile({uint8([1 2;3 4]),uint8([5 6;7 8]),uint8([9 10;11 12])},'GridSize',[2 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imtile-boundary-6` | boundary | `y=imtile({uint8([1 2;3 4]),uint8([5 6;7 8])},'BorderSize',1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imtile-boundary-7` | boundary | `y=imtile(uint8([1 2;3 4]));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imtile-abnormal-8` | abnormal | `y=imtile({uint8([1 2;3 4]),uint8([5 6;7 8])},'Bogus',1);` | error: Invalid parameter name. | error: MATLAB:imtile:unrecognizedStringChoice 第 2 个输入, PARAM, 应与以下值之一匹配: 'GridSize', 'Frames', 'ThumbnailSize', 'ThumbnailInterpolation', 'BorderSize', 'Backgro… | **PASS** | TensorLab 按预期报错：Invalid parameter name. |
| `imtile-abnormal-9` | abnormal | `y=imtile();` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `checkOneDriveFileAvailability`

> m 层 toolbox/images_checkOneDriveFileAvailability/checkOneDriveFileAvailability.m：R2026a 黑盒实测语义等价 isfile（存在文件→1，目录/缺失/通配符→0），非文本输入返回 logical 0（cell 输入实测也是 0）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `checkOneDriveFileAvailability-normal-1` | normal | `f=strcat(tempname(),'.txt'); fid=fopen(f,'w'); fprintf(fid,'x'); fclose(fid); a=checkOneDriveFileAvailability(f); b=checkOneDriveFileAvailability(strcat(f,'x')); y=[double(a) double(b)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `checkOneDriveFileAvailability-normal-2` | normal | `d=tempname(); mkdir(d); a=checkOneDriveFileAvailability(d); b=checkOneDriveFileAvailability('C:\definitely_missing_zz'); y=[double(a) double(b)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `checkOneDriveFileAvailability-normal-3` | normal | `f=strcat(tempname(),'.txt'); fid=fopen(f,'w'); fprintf(fid,'x'); fclose(fid); a=checkOneDriveFileAvailability(f); b=checkOneDriveFileAvailability('C:\Windows\notepad.exe'); y=[double(a) double(b)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `checkOneDriveFileAvailability-boundary-4` | boundary | `a=checkOneDriveFileAvailability(strcat(tempname(),'*.txt')); y=[double(a) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `checkOneDriveFileAvailability-boundary-5` | boundary | `a=checkOneDriveFileAvailability({tempname()}); y=[double(a) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `checkOneDriveFileAvailability-abnormal-6` | abnormal | `y=checkOneDriveFileAvailability();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `checkOneDriveFileAvailability-abnormal-7` | abnormal | `y=checkOneDriveFileAvailability('a','b');` | error: semantic function checkOneDriveFileAvailability expected 1 inputs, got 2 | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function checkOneDriveFileAvailability expected 1 inputs, got 2 |


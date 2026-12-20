# TensorLab 自写 m 函数测试报告

- 日期：2026-12-09
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261209-085841/`；日志 `target/toolbox-tests/last-run-20261209-085841.log`；逐函数 exit/elapsed `run-trace-functions-20261209-085841.json`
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
| 用例 | 54 |
| PASS | 53 |
| FAIL | 0 |
| WARN | 1 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 0 |
| SKIP | 0 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 53 + FAIL 0 + WARN 1 + KNOWN 0 + KNOWN-CASE 0 + SKIP 0 + TIMEOUT 0 + CRASH 0 = **54**；分母（本轮用例数）= **54** ⇒ 相等 ✅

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
| audiovideo | 8 | 54 | 53 | 0 | 0 | 0 | 1 | 0 | 0 | 0 |

## `audiowrite`

> 内核内置：纯 Rust 写 8/16/24/32-bit PCM WAV（RIFF/fmt/data），配合 audioread 做写-读回比较。用例只用二进制可精确表示的采样值（0、±0.25、±0.5、0.125），避免 MATLAB 量化舍入细节（×32767 vs ×32768）造成假差异。Title/Comment/Artist INFO 块、FLAC/MP3/OGG 写入为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `audiowrite-normal-1` | normal | `f=[tempname() '.wav']; audiowrite(f,[0;0.25;-0.25;0.5],8000); [v,s]=audioread(f); y=v(:); fs=[s 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `audiowrite-normal-2` | normal | `f=[tempname() '.wav']; audiowrite(f,[0 0.5;0.25 -0.25],16000); [v,s]=audioread(f); y=v(:); fs=[s 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `audiowrite-normal-3` | normal | `f=[tempname() '.wav']; audiowrite(f,[0.25;-0.5],44100,'BitsPerSample',24); [v,s]=audioread(f); y=v(:); fs=[s 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `audiowrite-boundary-4` | boundary | `f=[tempname() '.wav']; audiowrite(f,[0.125;0.25],8000); [v,s]=audioread(f); y=v(:); fs=[s 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `audiowrite-boundary-5` | boundary | `f=[tempname() '.wav']; audiowrite(f,zeros(3,1),8000); [v,s]=audioread(f); y=v(:); fs=[s 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `audiowrite-abnormal-6` | abnormal | `f=[tempname() '.wav']; audiowrite(f,0.5,0); y=[0 0]; fs=[0 0];` | error: audiowrite: Fs must be a positive finite scalar | error: MATLAB:expectedPositive 'Fs' 的值无效。输入 应为 正值。 | **PASS** | TensorLab 按预期报错：audiowrite: Fs must be a positive finite scalar |
| `audiowrite-abnormal-7` | abnormal | `f=[tempname() '.wav']; audiowrite(f,0.5,8000,'BitsPerSample',7); y=[0 0]; fs=[0 0];` | error: audiowrite: BitsPerSample must be 8, 16, 24, or 32 | error: MATLAB:audiovideo:audiowrite:invalidBitsPerSample BitsPerSample 7 无效。有效值为: 8,16,24,32,64 | **PASS** | TensorLab 按预期报错：audiowrite: BitsPerSample must be 8, 16, 24, or 32 |

## `mu2lin`

> ITU-T G.711 mu-law 解码：~mu 后取符号/指数/尾数，幅值 ((mant<<3)+132)<<exp 再 -132，除以 32768（满量程 32124/32768≈0.9803）。MATLAB R2026a 实测：输入须为 double（uint8 报 mixedClasses、cell 报 mustBeNumericCharOrLogical）；本实现接受任意数值数组（含 uint8，超集），要求 0..255 整数值。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `mu2lin-normal-1` | normal | `y=mu2lin([0 1 127 128 255]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mu2lin-normal-2` | normal | `y=mu2lin([32 64 96 160 192 224]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mu2lin-normal-3` | normal | `y=mu2lin([8 24 40 56 72 88 104 120]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mu2lin-boundary-4` | boundary | `y=mu2lin([0 255]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mu2lin-boundary-5` | boundary | `v=mu2lin(64); y=[v 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mu2lin-abnormal-6` | abnormal | `y=mu2lin({1});` | error: mu2lin: input must be a numeric array | error: MATLAB:math:mustBeNumericCharOrLogical 数据类型无效。参量必须为数值、字符或逻辑值。 | **PASS** | TensorLab 按预期报错：mu2lin: input must be a numeric array |
| `mu2lin-abnormal-7` | abnormal | `y=mu2lin([1 2],3);` | error: expected 1 args, got 2 | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：expected 1 args, got 2 |

## `lin2mu`

> G.711 mu-law 编码：y 钳制到 [-1,1]、乘 32768 取整、限幅 32635、加偏置 132 后按指数/尾数取反码。MATLAB R2026a 实测 lin2mu 返回 double（-1→0、-0.5→15、0→255、0.25→159、0.5→143、0.9→131、1→128，与实现逐值一致）；uint8 输入报 mixedClasses、cell 报 mustBeNumericCharOrLogical。用例取量化台阶中部，使 ×32767/×32768 差 1 不影响码字。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `lin2mu-normal-1` | normal | `y=double(lin2mu([0 0.25 -0.25 0.5]));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lin2mu-normal-2` | normal | `y=double(lin2mu([-1 1]));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lin2mu-normal-3` | normal | `y=double(lin2mu([0.001 -0.001 0.9 -0.9]));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lin2mu-boundary-4` | boundary | `v=double(lin2mu(0)); y=[v 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lin2mu-boundary-5` | boundary | `v=double(lin2mu(-0.5)); y=[v 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lin2mu-abnormal-6` | abnormal | `y=lin2mu({1});` | error: lin2mu: input must be a numeric array | error: MATLAB:math:mustBeNumericCharOrLogical 数据类型无效。参量必须为数值、字符或逻辑值。 | **PASS** | TensorLab 按预期报错：lin2mu: input must be a numeric array |
| `lin2mu-abnormal-7` | abnormal | `y=double(lin2mu([0.5],[0.5]));` | error: expected 1 args, got 2 | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：expected 1 args, got 2 |

## `mmfileinfo`

> MATLAB R2026a 实测：返回 struct 字段 Filename(仅文件名)/Path/Duration/Audio/Video；WAV 的 Audio 只有 Format(='PCM') 与 NumberOfChannels 两个字段（没有 TotalSamples/SampleRate）；Video 有 Format/Height/Width。**MATLAB 的 Duration 只保留约 6 位有效数字**（3/22050 → 0.0001361，非全精度 0.000136054…），因此用例比较 `round(Duration*1e6)`（微秒整数）与声道数，避免其内部截断造成假差异。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `mmfileinfo-normal-1` | normal | `f=[tempname() '.wav']; audiowrite(f,[0.25 -0.5;0 0.5],8000); i=mmfileinfo(f); a=i.Audio; y=[round(i.Duration*1e6) a.NumberOfChannels];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mmfileinfo-normal-2` | normal | `f=[tempname() '.wav']; audiowrite(f,(1:8)',8000); i=mmfileinfo(f); a=i.Audio; y=[round(i.Duration*1e6) a.NumberOfChannels];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mmfileinfo-normal-3` | normal | `f=[tempname() '.wav']; audiowrite(f,zeros(4,2),16000); i=mmfileinfo(f); a=i.Audio; y=[round(i.Duration*1e6) a.NumberOfChannels];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mmfileinfo-boundary-4` | boundary | `f=[tempname() '.wav']; audiowrite(f,0.125,8000); i=mmfileinfo(f); a=i.Audio; y=[round(i.Duration*1e6) a.NumberOfChannels];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mmfileinfo-boundary-5` | boundary | `f=[tempname() '.wav']; audiowrite(f,ones(3,2),22050); i=mmfileinfo(f); a=i.Audio; y=[round(i.Duration*1e6) a.NumberOfChannels];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mmfileinfo-abnormal-6` | abnormal | `y=mmfileinfo(tempname());` | error: mmfileinfo: unable to read "f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b18a7c620aabc280000250c0000000000000005" (系统找不到指定的文件。 (os error 2)) | error: MATLAB:audiovideo:VideoReader:FileNotFound MATLAB 路径中未找到指定的文件名。 | **PASS** | TensorLab 按预期报错：mmfileinfo: unable to read "f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b18a7c620aabc280000250c0000000000000005" (系统找不到指定的文件。 (os error 2)) |
| `mmfileinfo-abnormal-7` | abnormal | `y=mmfileinfo();` | error: expected 1 args, got 0 | error: MATLAB:narginchk:notEnoughInputs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：expected 1 args, got 0 |

## `sound`

> m 层 toolbox/audiovideo_sound/sound.m：无输出、播放为 no-op（R2026a 在本机无声卡环境下 sound 静默返回）；请求输出时报 TooManyOutputs、零参报 minrhs。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `sound-normal-1` | normal | `a=[1 2]; z=sin(2*pi*440*(0:100)/8000); sound(z,8000); y=a;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sound-normal-2` | normal | `a=[3 4]; z=sin(2*pi*220*(0:50)/8000); sound(z); y=a;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sound-boundary-3` | boundary | `a=[5 6]; sound(zeros(1,10),44100); y=a;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sound-boundary-4` | boundary | `a=[7 8]; sound([-1 -0.5 0 0.5 1],8000); y=a;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sound-abnormal-5` | abnormal | `y=sound([1 2]);` | error: semantic function sound expected 0 outputs, got 1 | error: MATLAB:TooManyOutputs 输出参数太多。 | **PASS** | TensorLab 按预期报错：semantic function sound expected 0 outputs, got 1 |
| `sound-abnormal-6` | abnormal | `sound();` | error: Not enough input arguments. | error: MATLAB:audiovideo:playsnd:invalidInputs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `soundsc`

> m 层 toolbox/audiovideo_soundsc/soundsc.m：无输出、no-op；R2026a 本机 soundsc 静默返回（含标量输入）；请求输出报 TooManyOutputs、零参报 minrhs。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `soundsc-normal-1` | normal | `a=[1 2]; z=sin(2*pi*440*(0:100)/8000); soundsc(z,8000); y=a;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `soundsc-normal-2` | normal | `a=[3 4]; soundsc([0.5 -0.5]); y=a;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `soundsc-boundary-3` | boundary | `a=[5 6]; soundsc(1); y=a;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `soundsc-boundary-4` | boundary | `a=[7 8]; soundsc(zeros(1,10),44100); y=a;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `soundsc-abnormal-5` | abnormal | `y=soundsc([1 2]);` | error: semantic function soundsc expected 0 outputs, got 1 | error: MATLAB:TooManyOutputs 输出参数太多。 | **PASS** | TensorLab 按预期报错：semantic function soundsc expected 0 outputs, got 1 |
| `soundsc-abnormal-6` | abnormal | `soundsc();` | error: Not enough input arguments. | error: MATLAB:audiovideo:soundsc:invalidInputs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `aviinfo`

> 内核 builtin（`runmat-runtime/io/avi.rs`）：解析 RIFF/AVI 的 avih + 视频 strh/strf，返回 11 字段 struct（Filename/FileSize/FileModDate/NumFrames/FramesPerSecond/Width/Height/ImageType/VideoCompression/Quality/NumColormapEntries）。夹具 `tests/fixtures/*.avi` 由 R2026a VideoWriter 生成（3 帧 48×32 truecolor、2 帧 14×10 索引 AVI、2 帧 24×16 MJPEG）。MATLAB 侧 `run()` 的 cwd 是脚本目录，故用例带 `../../tests/fixtures` 回退。FileModDate 为本地化日期字符串，不参与比较。gap：OpenDML 扩展索引、音频流元数据。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `aviinfo-normal-1` | normal | `f='tests/fixtures/sample_truecolor.avi'; if ~isfile(f); f='../../tests/fixtures/sample_truecolor.avi'; end; i=aviinfo(f); y=[i.FileSize i.NumFrames i.FramesPerSecond i.Width i.Height i.Quality i.NumColormapEntries double(strcmp(i.ImageType,'truecolor')) double(strcmp(i.VideoCompression,'none'))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `aviinfo-normal-2` | normal | `f='tests/fixtures/sample_gray.avi'; if ~isfile(f); f='../../tests/fixtures/sample_gray.avi'; end; i=aviinfo(f); y=[i.NumFrames i.FramesPerSecond i.Width i.Height i.NumColormapEntries double(strcmp(i.ImageType,'indexed')) double(strcmp(i.VideoCompression,'none'))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `aviinfo-normal-3` | normal | `f='tests/fixtures/sample_mjpeg.avi'; if ~isfile(f); f='../../tests/fixtures/sample_mjpeg.avi'; end; i=aviinfo(f); y=[i.NumFrames i.FramesPerSecond i.Width i.Height double(strcmp(i.ImageType,'truecolor')) double(strcmp(i.VideoCompression,'MJPG'))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `aviinfo-boundary-4` | boundary | `f='tests/fixtures/sample_truecolor.avi'; if ~isfile(f); f='../../tests/fixtures/sample_truecolor.avi'; end; i=aviinfo(string(f)); y=[i.NumFrames i.Width i.Height];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `aviinfo-boundary-5` | boundary | `f='tests/fixtures/sample_gray.avi'; if ~isfile(f); f='../../tests/fixtures/sample_gray.avi'; end; i=aviinfo(f); y=[i.FileSize 66248];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `aviinfo-abnormal-6` | abnormal | `y=aviinfo('tests/fixtures/missing_avi.avi');` | error: aviinfo: unable to open the file to read, tests/fixtures/missing_avi.avi (系统找不到指定的文件。 (os error 2)) | error: MATLAB:audiovideo:aviinfo:unableToOpenFile 无法打开要读取的 tests/fixtures/missing_avi.avi。 | **PASS** | TensorLab 按预期报错：aviinfo: unable to open the file to read, tests/fixtures/missing_avi.avi (系统找不到指定的文件。 (os error 2)) |
| `aviinfo-abnormal-7` | abnormal | `y=aviinfo();` | error: expected at least 1 args, got 0 | error: MATLAB:narginchk:notEnoughInputs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：expected at least 1 args, got 0 |

## `avifinfo`

> 内核 builtin（与 aviinfo 同文件）：R2026a 对任何 AVI 文件返回 char 1×8 的 'AVI-File'（[65 86 73 45 70 105 108 101]）；非 AVI 文件返回诊断 char（MATLAB 返回本地化的 `'RIFF' 未按预期显示。`，故用例只比较「返回非空」，不比较文本）；>1 输入报 MATLAB:TooManyInputs。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `avifinfo-normal-1` | normal | `f='tests/fixtures/sample_truecolor.avi'; if ~isfile(f); f='../../tests/fixtures/sample_truecolor.avi'; end; c=avifinfo(f); y=[double(c) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `avifinfo-normal-2` | normal | `f='tests/fixtures/sample_gray.avi'; if ~isfile(f); f='../../tests/fixtures/sample_gray.avi'; end; c=avifinfo(f); y=[double(c) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `avifinfo-normal-3` | normal | `f='tests/fixtures/sample_mjpeg.avi'; if ~isfile(f); f='../../tests/fixtures/sample_mjpeg.avi'; end; c=avifinfo(string(f)); y=[double(c) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `avifinfo-boundary-4` | boundary | `f='tests/fixtures/sample_truecolor.avi'; if ~isfile(f); f='../../tests/fixtures/sample_truecolor.avi'; end; c=avifinfo(f); y=[size(c,1) size(c,2) numel(c)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `avifinfo-boundary-5` | boundary | `tf=[tempname() '.txt']; fid=fopen(tf,'w'); fprintf(fid,'hello'); fclose(fid); c=avifinfo(tf); y=[double(numel(c)>0) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `avifinfo-abnormal-6` | abnormal | `y=avifinfo();` | error: expected at least 1 args, got 0 | ok | **WARN** | TensorLab 按预期报错：expected at least 1 args, got 0；MATLAB 接受了该输入 |
| `avifinfo-abnormal-7` | abnormal | `f='tests/fixtures/sample_truecolor.avi'; if ~isfile(f); f='../../tests/fixtures/sample_truecolor.avi'; end; y=avifinfo(f,2);` | error: Too many input arguments. | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：Too many input arguments. |


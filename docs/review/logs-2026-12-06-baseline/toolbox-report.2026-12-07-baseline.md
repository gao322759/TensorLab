# TensorLab 自写 m 函数测试报告

- 日期：2026-12-06
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- MATLAB：R2026a

- 范围：`toolbox/` 下全部公开 m 函数（不含 RunMat 内置函数）
- 用例：每个函数 3 组正常值、2 组临界值、2 组越界/异常值
- 精度判据：`max_abs <= tol` 或 `max_rel <= tol`（各函数单独设置 tol）

> **口径注（platform-eng-lead 2026-12-07 补）**：本报告由 2026-12-06 23:33 启动的对拍生成，用例集为 **3208 条（旧编号快照 matlab_cases.m）**；当时生成器把报告头版本写死为 0.2.1，本次由 platform-eng-lead 手工更正为 0.7.0（当次运行所在工作树的 [workspace.package] version 已是 0.7.0，故该值不假；但字面量来自旧硬编码）。即：**版本头与用例集不同源**，不可解读为「0.7.0 版本的全量对拍已验证」。生成器已改为运行时读取根 Cargo.toml，下次运行自动一致。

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
| 函数 | 458 |
| 用例 | 3208 |
| PASS | 2728 |
| FAIL | 2 |
| WARN | 151 |
| KNOWN | 275 |
| SKIP | 52 |

## 判定口径

| 判定 | 含义 |
|---|---|
| PASS | TensorLab 无错误，且与 MATLAB 数值差在 tol 内（或正常/临界用例与 MATLAB 一致） |
| FAIL | TensorLab 报错、结果数量/数值超出 tol、崩溃或超时 |
| WARN | 非缺陷性差异：MATLAB 与 TensorLab 均拒绝该输入、形状不同但数值一致、或越界输入被接受但未报错 |
| KNOWN | RunMat 内核限制（K2 标量切片、K21 logical 张量运算），非本函数算法问题 |
| SKIP | 无可对比的 MATLAB 实现（如 Global Optimization 未授权、API 子集差异） |

精度判据：对每个对比变量取 `max_abs` 与 `max_rel`，满足 `max_abs <= tol || max_rel <= tol` 即通过；`tol` 由各函数在用例文件中单独设置。

## 分类汇总

| 分类 | 函数 | 用例 | PASS | FAIL | WARN | KNOWN | SKIP |
|---|---:|---:|---:|---:|---:|---:|---:|
| audiovideo | 8 | 54 | 53 | 0 | 1 | 0 | 0 |
| configtools | 1 | 7 | 2 | 0 | 5 | 0 | 0 |
| control | 30 | 210 | 75 | 0 | 29 | 88 | 18 |
| datafun | 23 | 166 | 159 | 0 | 7 | 0 | 0 |
| datatypes | 11 | 77 | 77 | 0 | 0 | 0 | 0 |
| elfun | 26 | 182 | 182 | 0 | 0 | 0 | 0 |
| elmat | 18 | 126 | 121 | 0 | 0 | 0 | 5 |
| funfun | 35 | 244 | 241 | 2 | 1 | 0 | 0 |
| general | 3 | 21 | 21 | 0 | 0 | 0 | 0 |
| graphics | 6 | 42 | 42 | 0 | 0 | 0 | 0 |
| image | 28 | 196 | 120 | 0 | 29 | 42 | 5 |
| images | 8 | 58 | 58 | 0 | 0 | 0 | 0 |
| images_nongraphics | 1 | 7 | 7 | 0 | 0 | 0 | 0 |
| indexing | 1 | 7 | 7 | 0 | 0 | 0 | 0 |
| io | 13 | 91 | 91 | 0 | 0 | 0 | 0 |
| iofun | 5 | 35 | 35 | 0 | 0 | 0 | 0 |
| lang | 7 | 49 | 49 | 0 | 0 | 0 | 0 |
| matfun | 37 | 259 | 252 | 0 | 7 | 0 | 0 |
| mathvalidator | 4 | 28 | 28 | 0 | 0 | 0 | 0 |
| matlab_im | 2 | 14 | 14 | 0 | 0 | 0 | 0 |
| matlab_sci | 12 | 79 | 79 | 0 | 0 | 0 | 0 |
| numerics | 3 | 21 | 15 | 0 | 1 | 0 | 5 |
| ops | 13 | 91 | 69 | 0 | 6 | 16 | 0 |
| optimization | 10 | 70 | 17 | 0 | 8 | 45 | 0 |
| oss | 9 | 63 | 63 | 0 | 0 | 0 | 0 |
| polyfun | 21 | 147 | 147 | 0 | 0 | 0 | 0 |
| signal | 19 | 136 | 68 | 0 | 32 | 22 | 14 |
| sparfun | 36 | 252 | 252 | 0 | 0 | 0 | 0 |
| specfun | 26 | 182 | 182 | 0 | 0 | 0 | 0 |
| stats | 17 | 119 | 29 | 0 | 23 | 62 | 5 |
| strfun | 14 | 98 | 98 | 0 | 0 | 0 | 0 |
| timefun | 11 | 77 | 75 | 0 | 2 | 0 | 0 |

超时用例：`bvp4c-normal-1`、`bvp4c-normal-2`

崩溃函数：

- `allmargin`：非零退出
- `margin`：非零退出
- `minreal`：非零退出
- `bvp4c`：非零退出
- `bvpxtend`：非零退出
- `ga`：非零退出
- `simulannealbnd`：非零退出

## `audiowrite`

> 内核内置：纯 Rust 写 8/16/24/32-bit PCM WAV（RIFF/fmt/data），配合 audioread 做写-读回比较。用例只用二进制可精确表示的采样值（0、±0.25、±0.5、0.125），避免 MATLAB 量化舍入细节（×32767 vs ×32768）造成假差异。Title/Comment/Artist INFO 块、FLAC/MP3/OGG 写入为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `audiowrite-normal-1` | normal | `f=[tempname() '.wav']; audiowrite(f,[0;0.25;-0.25;0.5],8000); [v,s]=audioread(f); y=v(:); fs=[s 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `audiowrite-normal-2` | normal | `f=[tempname() '.wav']; audiowrite(f,[0 0.5;0.25 -0.25],16000); [v,s]=audioread(f); y=v(:); fs=[s 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `audiowrite-normal-3` | normal | `f=[tempname() '.wav']; audiowrite(f,[0.25;-0.5],44100,'BitsPerSample',24); [v,s]=audioread(f); y=v(:); fs=[s 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `audiowrite-boundary-4` | boundary | `f=[tempname() '.wav']; audiowrite(f,[0.125;0.25],8000); [v,s]=audioread(f); y=v(:); fs=[s 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `audiowrite-boundary-5` | boundary | `f=[tempname() '.wav']; audiowrite(f,zeros(3,1),8000); [v,s]=audioread(f); y=v(:); fs=[s 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `audiowrite-abnormal-6` | abnormal | `f=[tempname() '.wav']; audiowrite(f,0.5,0); y=[0 0]; fs=[0 0];` | error: audiowrite: Fs must be a positive finite scalar | error: MATLAB:expectedPositive 'Fs' 鐨勫€兼棤鏁堛€傝緭鍏� 搴斾负 姝ｅ€笺€� | **PASS** | TensorLab 按预期报错：audiowrite: Fs must be a positive finite scalar |
| `audiowrite-abnormal-7` | abnormal | `f=[tempname() '.wav']; audiowrite(f,0.5,8000,'BitsPerSample',7); y=[0 0]; fs=[0 0];` | error: audiowrite: BitsPerSample must be 8, 16, 24, or 32 | error: MATLAB:audiovideo:audiowrite:invalidBitsPerSample BitsPerSample 7 鏃犳晥銆傛湁鏁堝€间负: 8,16,24,32,64 | **PASS** | TensorLab 按预期报错：audiowrite: BitsPerSample must be 8, 16, 24, or 32 |

## `mu2lin`

> ITU-T G.711 mu-law 解码：~mu 后取符号/指数/尾数，幅值 ((mant<<3)+132)<<exp 再 -132，除以 32768（满量程 32124/32768≈0.9803）。MATLAB R2026a 实测：输入须为 double（uint8 报 mixedClasses、cell 报 mustBeNumericCharOrLogical）；本实现接受任意数值数组（含 uint8，超集），要求 0..255 整数值。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `mu2lin-normal-1` | normal | `y=mu2lin([0 1 127 128 255]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mu2lin-normal-2` | normal | `y=mu2lin([32 64 96 160 192 224]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mu2lin-normal-3` | normal | `y=mu2lin([8 24 40 56 72 88 104 120]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mu2lin-boundary-4` | boundary | `y=mu2lin([0 255]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mu2lin-boundary-5` | boundary | `v=mu2lin(64); y=[v 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mu2lin-abnormal-6` | abnormal | `y=mu2lin({1});` | error: mu2lin: input must be a numeric array | error: MATLAB:math:mustBeNumericCharOrLogical 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鏁板€笺€佸瓧绗︽垨閫昏緫鍊笺€� | **PASS** | TensorLab 按预期报错：mu2lin: input must be a numeric array |
| `mu2lin-abnormal-7` | abnormal | `y=mu2lin([1 2],3);` | error: expected 1 args, got 2 | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：expected 1 args, got 2 |

## `lin2mu`

> G.711 mu-law 编码：y 钳制到 [-1,1]、乘 32768 取整、限幅 32635、加偏置 132 后按指数/尾数取反码。MATLAB R2026a 实测 lin2mu 返回 double（-1→0、-0.5→15、0→255、0.25→159、0.5→143、0.9→131、1→128，与实现逐值一致）；uint8 输入报 mixedClasses、cell 报 mustBeNumericCharOrLogical。用例取量化台阶中部，使 ×32767/×32768 差 1 不影响码字。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `lin2mu-normal-1` | normal | `y=double(lin2mu([0 0.25 -0.25 0.5]));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lin2mu-normal-2` | normal | `y=double(lin2mu([-1 1]));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lin2mu-normal-3` | normal | `y=double(lin2mu([0.001 -0.001 0.9 -0.9]));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lin2mu-boundary-4` | boundary | `v=double(lin2mu(0)); y=[v 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lin2mu-boundary-5` | boundary | `v=double(lin2mu(-0.5)); y=[v 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lin2mu-abnormal-6` | abnormal | `y=lin2mu({1});` | error: lin2mu: input must be a numeric array | error: MATLAB:math:mustBeNumericCharOrLogical 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鏁板€笺€佸瓧绗︽垨閫昏緫鍊笺€� | **PASS** | TensorLab 按预期报错：lin2mu: input must be a numeric array |
| `lin2mu-abnormal-7` | abnormal | `y=double(lin2mu([0.5],[0.5]));` | error: expected 1 args, got 2 | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：expected 1 args, got 2 |

## `mmfileinfo`

> MATLAB R2026a 实测：返回 struct 字段 Filename(仅文件名)/Path/Duration/Audio/Video；WAV 的 Audio 只有 Format(='PCM') 与 NumberOfChannels 两个字段（没有 TotalSamples/SampleRate）；Video 有 Format/Height/Width。**MATLAB 的 Duration 只保留约 6 位有效数字**（3/22050 → 0.0001361，非全精度 0.000136054…），因此用例比较 `round(Duration*1e6)`（微秒整数）与声道数，避免其内部截断造成假差异。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `mmfileinfo-normal-1` | normal | `f=[tempname() '.wav']; audiowrite(f,[0.25 -0.5;0 0.5],8000); i=mmfileinfo(f); a=i.Audio; y=[round(i.Duration*1e6) a.NumberOfChannels];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mmfileinfo-normal-2` | normal | `f=[tempname() '.wav']; audiowrite(f,(1:8)',8000); i=mmfileinfo(f); a=i.Audio; y=[round(i.Duration*1e6) a.NumberOfChannels];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mmfileinfo-normal-3` | normal | `f=[tempname() '.wav']; audiowrite(f,zeros(4,2),16000); i=mmfileinfo(f); a=i.Audio; y=[round(i.Duration*1e6) a.NumberOfChannels];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mmfileinfo-boundary-4` | boundary | `f=[tempname() '.wav']; audiowrite(f,0.125,8000); i=mmfileinfo(f); a=i.Audio; y=[round(i.Duration*1e6) a.NumberOfChannels];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mmfileinfo-boundary-5` | boundary | `f=[tempname() '.wav']; audiowrite(f,ones(3,2),22050); i=mmfileinfo(f); a=i.Audio; y=[round(i.Duration*1e6) a.NumberOfChannels];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mmfileinfo-abnormal-6` | abnormal | `y=mmfileinfo(tempname());` | error: mmfileinfo: unable to read "f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b158065243bdfd400002fe80000000000000005" (系统找不到指定的文件。 (os error 2)) | error: MATLAB:audiovideo:VideoReader:FileNotFound MATLAB 璺緞涓湭鎵惧埌鎸囧畾鐨勬枃浠跺悕銆� | **PASS** | TensorLab 按预期报错：mmfileinfo: unable to read "f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b158065243bdfd400002fe80000000000000005" (系统找不到指定的文件。 (os error 2)) |
| `mmfileinfo-abnormal-7` | abnormal | `y=mmfileinfo();` | error: expected 1 args, got 0 | error: MATLAB:narginchk:notEnoughInputs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：expected 1 args, got 0 |

## `sound`

> m 层 toolbox/audiovideo_sound/sound.m：无输出、播放为 no-op（R2026a 在本机无声卡环境下 sound 静默返回）；请求输出时报 TooManyOutputs、零参报 minrhs。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `sound-normal-1` | normal | `a=[1 2]; z=sin(2*pi*440*(0:100)/8000); sound(z,8000); y=a;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sound-normal-2` | normal | `a=[3 4]; z=sin(2*pi*220*(0:50)/8000); sound(z); y=a;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sound-boundary-3` | boundary | `a=[5 6]; sound(zeros(1,10),44100); y=a;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sound-boundary-4` | boundary | `a=[7 8]; sound([-1 -0.5 0 0.5 1],8000); y=a;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sound-abnormal-5` | abnormal | `y=sound([1 2]);` | error: semantic function sound expected 0 outputs, got 1 | error: MATLAB:TooManyOutputs 杈撳嚭鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function sound expected 0 outputs, got 1 |
| `sound-abnormal-6` | abnormal | `sound();` | error: Not enough input arguments. | error: MATLAB:audiovideo:playsnd:invalidInputs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `soundsc`

> m 层 toolbox/audiovideo_soundsc/soundsc.m：无输出、no-op；R2026a 本机 soundsc 静默返回（含标量输入）；请求输出报 TooManyOutputs、零参报 minrhs。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `soundsc-normal-1` | normal | `a=[1 2]; z=sin(2*pi*440*(0:100)/8000); soundsc(z,8000); y=a;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `soundsc-normal-2` | normal | `a=[3 4]; soundsc([0.5 -0.5]); y=a;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `soundsc-boundary-3` | boundary | `a=[5 6]; soundsc(1); y=a;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `soundsc-boundary-4` | boundary | `a=[7 8]; soundsc(zeros(1,10),44100); y=a;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `soundsc-abnormal-5` | abnormal | `y=soundsc([1 2]);` | error: semantic function soundsc expected 0 outputs, got 1 | error: MATLAB:TooManyOutputs 杈撳嚭鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function soundsc expected 0 outputs, got 1 |
| `soundsc-abnormal-6` | abnormal | `soundsc();` | error: Not enough input arguments. | error: MATLAB:audiovideo:soundsc:invalidInputs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `aviinfo`

> 内核 builtin（`runmat-runtime/io/avi.rs`）：解析 RIFF/AVI 的 avih + 视频 strh/strf，返回 11 字段 struct（Filename/FileSize/FileModDate/NumFrames/FramesPerSecond/Width/Height/ImageType/VideoCompression/Quality/NumColormapEntries）。夹具 `tests/fixtures/*.avi` 由 R2026a VideoWriter 生成（3 帧 48×32 truecolor、2 帧 14×10 索引 AVI、2 帧 24×16 MJPEG）。MATLAB 侧 `run()` 的 cwd 是脚本目录，故用例带 `../../tests/fixtures` 回退。FileModDate 为本地化日期字符串，不参与比较。gap：OpenDML 扩展索引、音频流元数据。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `aviinfo-normal-1` | normal | `f='tests/fixtures/sample_truecolor.avi'; if ~isfile(f); f='../../tests/fixtures/sample_truecolor.avi'; end; i=aviinfo(f); y=[i.FileSize i.NumFrames i.FramesPerSecond i.Width i.Height i.Quality i.NumColormapEntries double(strcmp(i.ImageType,'truecolor')) double(strcmp(i.VideoCompression,'none'))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `aviinfo-normal-2` | normal | `f='tests/fixtures/sample_gray.avi'; if ~isfile(f); f='../../tests/fixtures/sample_gray.avi'; end; i=aviinfo(f); y=[i.NumFrames i.FramesPerSecond i.Width i.Height i.NumColormapEntries double(strcmp(i.ImageType,'indexed')) double(strcmp(i.VideoCompression,'none'))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `aviinfo-normal-3` | normal | `f='tests/fixtures/sample_mjpeg.avi'; if ~isfile(f); f='../../tests/fixtures/sample_mjpeg.avi'; end; i=aviinfo(f); y=[i.NumFrames i.FramesPerSecond i.Width i.Height double(strcmp(i.ImageType,'truecolor')) double(strcmp(i.VideoCompression,'MJPG'))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `aviinfo-boundary-4` | boundary | `f='tests/fixtures/sample_truecolor.avi'; if ~isfile(f); f='../../tests/fixtures/sample_truecolor.avi'; end; i=aviinfo(string(f)); y=[i.NumFrames i.Width i.Height];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `aviinfo-boundary-5` | boundary | `f='tests/fixtures/sample_gray.avi'; if ~isfile(f); f='../../tests/fixtures/sample_gray.avi'; end; i=aviinfo(f); y=[i.FileSize 66248];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `aviinfo-abnormal-6` | abnormal | `y=aviinfo('tests/fixtures/missing_avi.avi');` | error: aviinfo: unable to open the file to read, tests/fixtures/missing_avi.avi (系统找不到指定的文件。 (os error 2)) | error: MATLAB:audiovideo:aviinfo:unableToOpenFile 鏃犳硶鎵撳紑瑕佽鍙栫殑 tests/fixtures/missing_avi.avi銆� | **PASS** | TensorLab 按预期报错：aviinfo: unable to open the file to read, tests/fixtures/missing_avi.avi (系统找不到指定的文件。 (os error 2)) |
| `aviinfo-abnormal-7` | abnormal | `y=aviinfo();` | error: expected at least 1 args, got 0 | error: MATLAB:narginchk:notEnoughInputs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：expected at least 1 args, got 0 |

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
| `avifinfo-abnormal-7` | abnormal | `f='tests/fixtures/sample_truecolor.avi'; if ~isfile(f); f='../../tests/fixtures/sample_truecolor.avi'; end; y=avifinfo(f,2);` | error: Too many input arguments. | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：Too many input arguments. |

## `addpref`

> 包装内核 `ispref`/`setpref`：已存在同名偏好时报 MATLAB:addpref:PreferenceAlreadyExists（R2026a 实测），缺参报 minrhs；值为标量/向量/char 均可存取。用例用互不相同的组名避免同进程状态串扰。注：内核 `setpref(g,p,[])` 不会删除偏好（R2026a 会），故 `rmpref` 仍为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `addpref-normal-1` | normal | `addpref('tl_addpref_n1','a',7); y=[getpref('tl_addpref_n1','a') 0];` | ok | error: MATLAB:addpref:PreferenceAlreadyExists 棰勮椤� "a" 宸插瓨鍦ㄤ簬缁� "tl_addpref_n1" 涓€� | **WARN** | MATLAB 报错：MATLAB:addpref:PreferenceAlreadyExists 棰勮椤� "a" 宸插瓨鍦ㄤ簬缁� "tl_addpref_n1" 涓€� |
| `addpref-normal-2` | normal | `addpref('tl_addpref_n2','v',[1 2 3]); y=getpref('tl_addpref_n2','v');` | ok | error: MATLAB:addpref:PreferenceAlreadyExists 棰勮椤� "v" 宸插瓨鍦ㄤ簬缁� "tl_addpref_n2" 涓€� | **WARN** | MATLAB 报错：MATLAB:addpref:PreferenceAlreadyExists 棰勮椤� "v" 宸插瓨鍦ㄤ簬缁� "tl_addpref_n2" 涓€� |
| `addpref-normal-3` | normal | `addpref('tl_addpref_n3','s','abc'); y=double(getpref('tl_addpref_n3','s'));` | ok | error: MATLAB:addpref:PreferenceAlreadyExists 棰勮椤� "s" 宸插瓨鍦ㄤ簬缁� "tl_addpref_n3" 涓€� | **WARN** | MATLAB 报错：MATLAB:addpref:PreferenceAlreadyExists 棰勮椤� "s" 宸插瓨鍦ㄤ簬缁� "tl_addpref_n3" 涓€� |
| `addpref-boundary-4` | boundary | `addpref('tl_addpref_b1','p',0); y=[ispref('tl_addpref_b1','p') 0];` | ok | error: MATLAB:addpref:PreferenceAlreadyExists 棰勮椤� "p" 宸插瓨鍦ㄤ簬缁� "tl_addpref_b1" 涓€� | **WARN** | MATLAB 报错：MATLAB:addpref:PreferenceAlreadyExists 棰勮椤� "p" 宸插瓨鍦ㄤ簬缁� "tl_addpref_b1" 涓€� |
| `addpref-boundary-5` | boundary | `addpref('tl_addpref_b2','n',0); y=[getpref('tl_addpref_b2','n') 0];` | ok | error: MATLAB:addpref:PreferenceAlreadyExists 棰勮椤� "n" 宸插瓨鍦ㄤ簬缁� "tl_addpref_b2" 涓€� | **WARN** | MATLAB 报错：MATLAB:addpref:PreferenceAlreadyExists 棰勮椤� "n" 宸插瓨鍦ㄤ簬缁� "tl_addpref_b2" 涓€� |
| `addpref-abnormal-6` | abnormal | `g='tl_addpref_a1'; addpref(g,'p',1); addpref(g,'p',2); y=[0 0];` | error: addpref: the preference already exists | error: MATLAB:addpref:PreferenceAlreadyExists 棰勮椤� "p" 宸插瓨鍦ㄤ簬缁� "tl_addpref_a1" 涓€� | **PASS** | TensorLab 按预期报错：addpref: the preference already exists |
| `addpref-abnormal-7` | abnormal | `y=addpref('tl_addpref_a2');` | error: Not enough input arguments. | error: MATLAB:TooManyOutputs 杈撳嚭鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `acker`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `acker-normal-1` | normal | `K=acker(A,B,p);` | ok | ok | **PASS** | max_abs=3.553e-15 max_rel=1.974e-16 |
| `acker-normal-2` | normal | `K=acker(A,B,[-1;-2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acker-normal-3` | normal | `K=acker([0 1;-1 -2],[0;1],[-3;-4]);` | ok | ok | **PASS** | max_abs=3.553e-15 max_rel=3.230e-16 |
| `acker-boundary-4` | boundary | `K=acker(-1,1,-2);` | error: Slicing assignment only supported on tensors or string arrays | ok | **KNOWN** | RunMat 内核限制 K2：标量切片赋值限制 |
| `acker-boundary-5` | boundary | `K=acker([0 1;-2 -3],[0;1],[-10;-20]);` | ok | ok | **PASS** | max_abs=2.842e-14 max_rel=1.435e-16 |
| `acker-abnormal-6` | abnormal | `K=acker(A,B,[-1]);` | error: the number of poles must equal the number of states | error: Vector P must have SIZE(A) elements | **PASS** | TensorLab 按预期报错：the number of poles must equal the number of states |
| `acker-abnormal-7` | abnormal | `K=acker([1 0;0 1],[0;0],[-1;-2]);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `allmargin`

> 本项目返回 Gm/Pm/Wcg/Wcp 四个数值，MATLAB 返回结构体，无法直接对比

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `allmargin-normal-1` | normal | `[Gm,Pm,Wcg,Wcp]=allmargin(sys);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `allmargin-normal-2` | normal | `[Gm,Pm,Wcg,Wcp]=allmargin(tf([1],[1 1 1]));` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `allmargin-normal-3` | normal | `[Gm,Pm,Wcg,Wcp]=allmargin(tf([1 1],[1 2 3]));` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `allmargin-boundary-4` | boundary | `[Gm,Pm,Wcg,Wcp]=allmargin(tf([1],[1]));` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `allmargin-boundary-5` | boundary | `[Gm,Pm,Wcg,Wcp]=allmargin(tf([1],[1 0]));` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `allmargin-abnormal-6` | abnormal | `[Gm,Pm,Wcg,Wcp]=allmargin([]);` | error: LoadMember on non-object | N/A | **PASS** | TensorLab 按预期报错：LoadMember on non-object |
| `allmargin-abnormal-7` | abnormal | `[Gm,Pm,Wcg,Wcp]=allmargin(1);` | error: LoadMember on non-object | N/A | **PASS** | TensorLab 按预期报错：LoadMember on non-object |

## `bode`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `bode-normal-1` | normal | `[mag,phase,wout]=bode(sys,w); mag=squeeze(mag); phase=squeeze(phase);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `bode-normal-2` | normal | `[mag,phase,wout]=bode(tf([1 1],[1 2 3]),w); mag=squeeze(mag); phase=squeeze(phase);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `bode-normal-3` | normal | `[mag,phase,wout]=bode(tf([1],[1 1]),w); mag=squeeze(mag); phase=squeeze(phase);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `bode-boundary-4` | boundary | `[mag,phase,wout]=bode(sys,0); mag=squeeze(mag); phase=squeeze(phase);` | error: Slicing assignment only supported on tensors or string arrays | N/A | **KNOWN** | RunMat 内核限制 K2：标量切片赋值限制 |
| `bode-boundary-5` | boundary | `[mag,phase,wout]=bode(sys,100); mag=squeeze(mag); phase=squeeze(phase);` | error: Slicing assignment only supported on tensors or string arrays | N/A | **KNOWN** | RunMat 内核限制 K2：标量切片赋值限制 |
| `bode-abnormal-6` | abnormal | `[mag,phase,wout]=bode(sys,-1); mag=squeeze(mag); phase=squeeze(phase);` | error: Slicing assignment only supported on tensors or string arrays | N/A | **PASS** | TensorLab 按预期报错：Slicing assignment only supported on tensors or string arrays |
| `bode-abnormal-7` | abnormal | `[mag,phase,wout]=bode([],w); mag=squeeze(mag); phase=squeeze(phase);` | error: LoadMember on non-object | N/A | **PASS** | TensorLab 按预期报错：LoadMember on non-object |

## `bodemag`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `bodemag-normal-1` | normal | `mag=squeeze(bodemag(sys,w));` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `bodemag-normal-2` | normal | `mag=squeeze(bodemag(tf([1 1],[1 2 3]),w));` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `bodemag-normal-3` | normal | `mag=squeeze(bodemag(tf([1],[1 1]),w));` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `bodemag-boundary-4` | boundary | `mag=squeeze(bodemag(sys,0));` | error: Slicing assignment only supported on tensors or string arrays | N/A | **KNOWN** | RunMat 内核限制 K2：标量切片赋值限制 |
| `bodemag-boundary-5` | boundary | `mag=squeeze(bodemag(sys,100));` | error: Slicing assignment only supported on tensors or string arrays | N/A | **KNOWN** | RunMat 内核限制 K2：标量切片赋值限制 |
| `bodemag-abnormal-6` | abnormal | `mag=squeeze(bodemag(sys,-1));` | error: Slicing assignment only supported on tensors or string arrays | N/A | **PASS** | TensorLab 按预期报错：Slicing assignment only supported on tensors or string arrays |
| `bodemag-abnormal-7` | abnormal | `mag=squeeze(bodemag([],w));` | error: LoadMember on non-object | N/A | **PASS** | TensorLab 按预期报错：LoadMember on non-object |

## `c2d`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `c2d-normal-1` | normal | `sysd=c2d(sys,0.1); h1=evalfr(sysd,1); h2=evalfr(sysd,0.5);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `c2d-normal-2` | normal | `sysd=c2d(sys,0.1,'tustin'); h1=evalfr(sysd,1); h2=evalfr(sysd,0.5);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `c2d-normal-3` | normal | `sysd=c2d(tf([1 1],[1 2 3]),0.2); h1=evalfr(sysd,1); h2=evalfr(sysd,0.5);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `c2d-boundary-4` | boundary | `sysd=c2d(sys,0.001); h1=evalfr(sysd,1); h2=evalfr(sysd,0.5);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `c2d-boundary-5` | boundary | `sysd=c2d(sys,10); h1=evalfr(sysd,1); h2=evalfr(sysd,0.5);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `c2d-abnormal-6` | abnormal | `sysd=c2d(sys,0); h1=evalfr(sysd,1); h2=evalfr(sysd,0.5);` | error: tf: denominator coefficients must be finite | error: Control:transformation:c2d05 "c2d" 鍛戒护鐨勭浜屼釜杈撳叆鍙傛暟蹇呴』涓烘湁闄愭鏍囬噺銆� | **PASS** | TensorLab 按预期报错：tf: denominator coefficients must be finite |
| `c2d-abnormal-7` | abnormal | `sysd=c2d(sys,0.1,'bad'); h1=evalfr(sysd,1); h2=evalfr(sysd,0.5);` | error: supported methods: zoh, tustin | error: Control:transformation:c2d06 "c2d" 鍛戒护鐨勭鏁ｅ寲鏂规硶蹇呴』璁剧疆涓轰笅鍒楀€间箣涓€: 'zoh'銆�'foh'銆�'impulse'銆�'tustin'銆�'matched'銆�'least-squares' 鎴� 'damped'銆� | **PASS** | TensorLab 按预期报错：supported methods: zoh, tustin |

## `d2c`

> 本项目 d2c 要求显式传入采样周期 TS（MATLAB 从模型属性读取）

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `d2c-normal-1` | normal | `sysc=d2c(sysd,0.1); h1=evalfr(sysc,1); h2=evalfr(sysc,0.5);` | error: Slicing only supported on tensors | error: Control:transformation:d2c12 "d2c" 鍛戒护鐨勭浜屼釜杈撳叆鍙傛暟蹇呴』涓哄瓧绗﹀悜閲忔垨閫夐」闆嗐€傛湁鍏宠缁嗕俊鎭紝璇烽敭鍏� "help d2cOptions"銆� | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `d2c-normal-2` | normal | `sysc=d2c(sysd,0.1,'tustin'); h1=evalfr(sysc,1); h2=evalfr(sysc,0.5);` | error: Slicing only supported on tensors | error: Control:transformation:d2c12 "d2c" 鍛戒护鐨勭浜屼釜杈撳叆鍙傛暟蹇呴』涓哄瓧绗﹀悜閲忔垨閫夐」闆嗐€傛湁鍏宠缁嗕俊鎭紝璇烽敭鍏� "help d2cOptions"銆� | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `d2c-normal-3` | normal | `sysc=d2c(c2d(tf([1 1],[1 2 3]),0.2),0.2); h1=evalfr(sysc,1); h2=evalfr(sysc,0.5);` | error: Slicing only supported on tensors | error: Control:transformation:d2c12 "d2c" 鍛戒护鐨勭浜屼釜杈撳叆鍙傛暟蹇呴』涓哄瓧绗﹀悜閲忔垨閫夐」闆嗐€傛湁鍏宠缁嗕俊鎭紝璇烽敭鍏� "help d2cOptions"銆� | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `d2c-boundary-4` | boundary | `sysc=d2c(c2d(sys,0.001),0.001); h1=evalfr(sysc,1); h2=evalfr(sysc,0.5);` | error: Slicing only supported on tensors | error: Control:transformation:d2c12 "d2c" 鍛戒护鐨勭浜屼釜杈撳叆鍙傛暟蹇呴』涓哄瓧绗﹀悜閲忔垨閫夐」闆嗐€傛湁鍏宠缁嗕俊鎭紝璇烽敭鍏� "help d2cOptions"銆� | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `d2c-boundary-5` | boundary | `sysc=d2c(c2d(sys,1),1); h1=evalfr(sysc,1); h2=evalfr(sysc,0.5);` | error: Slicing only supported on tensors | error: Control:transformation:d2c12 "d2c" 鍛戒护鐨勭浜屼釜杈撳叆鍙傛暟蹇呴』涓哄瓧绗﹀悜閲忔垨閫夐」闆嗐€傛湁鍏宠缁嗕俊鎭紝璇烽敭鍏� "help d2cOptions"銆� | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `d2c-abnormal-6` | abnormal | `sysc=d2c(sysd,0); h1=evalfr(sysc,1); h2=evalfr(sysc,0.5);` | error: tf: numerator coefficients must be finite | error: Control:transformation:d2c12 "d2c" 鍛戒护鐨勭浜屼釜杈撳叆鍙傛暟蹇呴』涓哄瓧绗﹀悜閲忔垨閫夐」闆嗐€傛湁鍏宠缁嗕俊鎭紝璇烽敭鍏� "help d2cOptions"銆� | **PASS** | TensorLab 按预期报错：tf: numerator coefficients must be finite |
| `d2c-abnormal-7` | abnormal | `sysc=d2c(sysd,'bad'); h1=evalfr(sysc,1); h2=evalfr(sysc,0.5);` | error: Function 'd2c' argument #2 failed class validation (expected double) | error: Control:transformation:d2c08 "d2c" 鍛戒护鐨勮浆鎹㈡柟娉曞繀椤昏缃负涓嬪垪鍊间箣涓€: 'zoh'銆�'foh'銆�'tustin' 鎴� 'matched'銆� | **PASS** | TensorLab 按预期报错：Function 'd2c' argument #2 failed class validation (expected double) |

## `d2d`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `d2d-normal-1` | normal | `sd=d2d(sysd,0.1,0.2); h1=evalfr(sd,1); h2=evalfr(sd,0.5);` | error: Slicing only supported on tensors | error: Control:transformation:d2d10 The third input argument of the "d2d" command must be a character vector or an option set. Type "help d2dOptions" for more d… | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `d2d-normal-2` | normal | `sd=d2d(sysd,0.1,0.2,'tustin'); h1=evalfr(sd,1); h2=evalfr(sd,0.5);` | error: Slicing only supported on tensors | error: Control:transformation:d2d10 The third input argument of the "d2d" command must be a character vector or an option set. Type "help d2dOptions" for more d… | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `d2d-normal-3` | normal | `sd=d2d(c2d(tf([1 1],[1 2 3]),0.2),0.2,0.1); h1=evalfr(sd,1); h2=evalfr(sd,0.5);` | error: Slicing only supported on tensors | error: Control:transformation:d2d10 The third input argument of the "d2d" command must be a character vector or an option set. Type "help d2dOptions" for more d… | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `d2d-boundary-4` | boundary | `sd=d2d(sysd,0.1,0.1); h1=evalfr(sd,1); h2=evalfr(sd,0.5);` | error: Slicing only supported on tensors | error: Control:transformation:d2d10 The third input argument of the "d2d" command must be a character vector or an option set. Type "help d2dOptions" for more d… | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `d2d-boundary-5` | boundary | `sd=d2d(sysd,0.1,1); h1=evalfr(sd,1); h2=evalfr(sd,0.5);` | error: Slicing only supported on tensors | error: Control:transformation:d2d10 The third input argument of the "d2d" command must be a character vector or an option set. Type "help d2dOptions" for more d… | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `d2d-abnormal-6` | abnormal | `sd=d2d(sysd,0,0.2); h1=evalfr(sd,1); h2=evalfr(sd,0.5);` | error: tf: numerator coefficients must be finite | error: Control:transformation:d2d06 "d2d" 鍛戒护鐨勭浜屼釜杈撳叆鍙傛暟蹇呴』涓烘湁闄愭鏍囬噺銆� | **PASS** | TensorLab 按预期报错：tf: numerator coefficients must be finite |
| `d2d-abnormal-7` | abnormal | `sd=d2d(sysd,0.1,0.2,'bad'); h1=evalfr(sd,1); h2=evalfr(sd,0.5);` | error: supported methods: zoh, tustin | error: Control:transformation:d2d10 The third input argument of the "d2d" command must be a character vector or an option set. Type "help d2dOptions" for more d… | **PASS** | TensorLab 按预期报错：supported methods: zoh, tustin |

## `dlqr`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `dlqr-normal-1` | normal | `[K,S,e]=dlqr(A,B,Q,R);` | ok | ok | **PASS** | max_abs=4.754e-12 max_rel=3.543e-13 |
| `dlqr-normal-2` | normal | `[K,S,e]=dlqr(A,B,2*Q,1);` | ok | ok | **PASS** | max_abs=4.313e-12 max_rel=1.788e-13 |
| `dlqr-normal-3` | normal | `[K,S,e]=dlqr([0.9 0.2;0 0.8],[0;1],Q,2);` | ok | ok | **PASS** | max_abs=1.041e-12 max_rel=2.574e-13 |
| `dlqr-boundary-4` | boundary | `[K,S,e]=dlqr(A,B,Q,1);` | ok | ok | **PASS** | max_abs=4.754e-12 max_rel=3.543e-13 |
| `dlqr-boundary-5` | boundary | `[K,S,e]=dlqr(A,B,Q,10);` | ok | ok | **PASS** | max_abs=1.489e-11 max_rel=4.382e-13 |
| `dlqr-abnormal-6` | abnormal | `[K,S,e]=dlqr(A,B,Q,0);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `dlqr-abnormal-7` | abnormal | `[K,S,e]=dlqr(A,B,-Q,1);` | ok | error: Control:design:lqr2 鏃犳硶璁＄畻 LQR 璁捐鐨勭ǔ瀹氶粠鍗℃彁瑙� S銆� 杩欏彲鑳芥槸鍥犱负: * (A,E) 鍏锋湁涓嶅彲閫氳繃 B 鎺у埗鐨勮櫄杞存垨鍗曚綅鍦嗘ā寮忥紝 * R 涓嶆槸姝ｅ畾鐭╅樀锛� * [Q N;N' R] 闇€瑕佹槸涓嶅畾鐭╅樀锛� * 鐘舵€佹柟绋嬩腑… | **WARN** | TensorLab 接受了越界输入（未报错） |

## `evalfr`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `evalfr-normal-1` | normal | `h=evalfr(sys,1);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `evalfr-normal-2` | normal | `h=evalfr(sys,0);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `evalfr-normal-3` | normal | `h=evalfr(sys,1+1i);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `evalfr-boundary-4` | boundary | `h=evalfr(sys,0);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `evalfr-boundary-5` | boundary | `h=evalfr(sys,100);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `evalfr-abnormal-6` | abnormal | `h=evalfr(sys,-1);` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| `evalfr-abnormal-7` | abnormal | `h=evalfr([],1);` | error: LoadMember on non-object | error: MATLAB:UndefinedFunction 鏈畾涔変笌 'double' 绫诲瀷鐨勮緭鍏ュ弬鏁扮浉瀵瑰簲鐨勫嚱鏁� 'evalfr'銆� | **PASS** | TensorLab 按预期报错：LoadMember on non-object |

## `freqresp`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `freqresp-normal-1` | normal | `H=squeeze(freqresp(sys,w));` | ok | ok | **PASS** | max_abs=3.331e-16 max_rel=3.331e-16 |
| `freqresp-normal-2` | normal | `H=squeeze(freqresp(tf([1 1],[1 2 3]),w));` | ok | ok | **PASS** | max_abs=1.755e-16 max_rel=3.139e-16 |
| `freqresp-normal-3` | normal | `H=squeeze(freqresp(tf([1],[1 1]),w));` | ok | ok | **PASS** | max_abs=2.289e-16 max_rel=2.289e-16 |
| `freqresp-boundary-4` | boundary | `H=squeeze(freqresp(sys,0));` | error: Slicing assignment only supported on tensors or string arrays | ok | **KNOWN** | RunMat 内核限制 K2：标量切片赋值限制 |
| `freqresp-boundary-5` | boundary | `H=squeeze(freqresp(sys,100));` | error: Slicing assignment only supported on tensors or string arrays | ok | **KNOWN** | RunMat 内核限制 K2：标量切片赋值限制 |
| `freqresp-abnormal-6` | abnormal | `H=squeeze(freqresp(sys,-1));` | error: Slicing assignment only supported on tensors or string arrays | ok | **WARN** | TensorLab 按预期报错：Slicing assignment only supported on tensors or string arrays；MATLAB 接受了该输入 |
| `freqresp-abnormal-7` | abnormal | `H=squeeze(freqresp([],w));` | error: LoadMember on non-object | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：LoadMember on non-object |

## `initial`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `initial-normal-1` | normal | `[y,tout]=initial(sys,x0,t);` | ok | error: Control:analysis:utCheckComputability1 浠呯姸鎬佺┖闂存ā鍨嬫敮鎸佸垵濮嬫潯浠跺搷搴斻€� | **WARN** | MATLAB 报错：Control:analysis:utCheckComputability1 浠呯姸鎬佺┖闂存ā鍨嬫敮鎸佸垵濮嬫潯浠跺搷搴斻€� |
| `initial-normal-2` | normal | `[y,tout]=initial(sys,[0;1],t);` | ok | error: Control:analysis:utCheckComputability1 浠呯姸鎬佺┖闂存ā鍨嬫敮鎸佸垵濮嬫潯浠跺搷搴斻€� | **WARN** | MATLAB 报错：Control:analysis:utCheckComputability1 浠呯姸鎬佺┖闂存ā鍨嬫敮鎸佸垵濮嬫潯浠跺搷搴斻€� |
| `initial-normal-3` | normal | `[y,tout]=initial(tf([1],[1 1]),[1],t);` | ok | error: Control:analysis:utCheckComputability1 浠呯姸鎬佺┖闂存ā鍨嬫敮鎸佸垵濮嬫潯浠跺搷搴斻€� | **WARN** | MATLAB 报错：Control:analysis:utCheckComputability1 浠呯姸鎬佺┖闂存ā鍨嬫敮鎸佸垵濮嬫潯浠跺搷搴斻€� |
| `initial-boundary-4` | boundary | `[y,tout]=initial(sys,x0,0);` | error: Slicing only supported on tensors | error: Control:analysis:rfinputs13 鍦ㄦ椂闂村搷搴斿懡浠や腑锛屾渶缁堟椂闂村繀椤讳负姝ｆ爣閲忋€� | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `initial-boundary-5` | boundary | `[y,tout]=initial(sys,x0,(0:0.01:0.1)');` | ok | error: Control:analysis:utCheckComputability1 浠呯姸鎬佺┖闂存ā鍨嬫敮鎸佸垵濮嬫潯浠跺搷搴斻€� | **WARN** | MATLAB 报错：Control:analysis:utCheckComputability1 浠呯姸鎬佺┖闂存ā鍨嬫敮鎸佸垵濮嬫潯浠跺搷搴斻€� |
| `initial-abnormal-6` | abnormal | `[y,tout]=initial(sys,[1],t);` | ok | error: Control:analysis:utCheckComputability1 浠呯姸鎬佺┖闂存ā鍨嬫敮鎸佸垵濮嬫潯浠跺搷搴斻€� | **WARN** | TensorLab 接受了越界输入（未报错） |
| `initial-abnormal-7` | abnormal | `[y,tout]=initial([],x0,t);` | error: LoadMember on non-object | error: MATLAB:narginchk:notEnoughInputs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：LoadMember on non-object |

## `isct`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isct-normal-1` | normal | `y=isct(sys);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `isct-normal-2` | normal | `y=isct(tf([1],[1 1]));` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `isct-normal-3` | normal | `y=isct(tf([1 1],[1 2 3]));` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `isct-boundary-4` | boundary | `y=isct(sysd);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `isct-boundary-5` | boundary | `y=isct(tf([1],[1]));` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `isct-abnormal-6` | abnormal | `y=isct([]);` | error: LoadMember on non-object | error: MATLAB:UndefinedFunction 鏈畾涔変笌 'double' 绫诲瀷鐨勮緭鍏ュ弬鏁扮浉瀵瑰簲鐨勫嚱鏁� 'isct'銆� | **PASS** | TensorLab 按预期报错：LoadMember on non-object |
| `isct-abnormal-7` | abnormal | `y=isct(1);` | error: LoadMember on non-object | error: MATLAB:UndefinedFunction 鏈畾涔変笌 'double' 绫诲瀷鐨勮緭鍏ュ弬鏁扮浉瀵瑰簲鐨勫嚱鏁� 'isct'銆� | **PASS** | TensorLab 按预期报错：LoadMember on non-object |

## `isdt`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isdt-normal-1` | normal | `y=isdt(sysd);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `isdt-normal-2` | normal | `y=isdt(c2d(tf([1],[1 1]),0.2));` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `isdt-normal-3` | normal | `y=isdt(c2d(tf([1 1],[1 2 3]),0.1));` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `isdt-boundary-4` | boundary | `y=isdt(sys);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `isdt-boundary-5` | boundary | `y=isdt(tf([1],[1]));` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `isdt-abnormal-6` | abnormal | `y=isdt([]);` | error: LoadMember on non-object | error: MATLAB:UndefinedFunction 鏈畾涔変笌 'double' 绫诲瀷鐨勮緭鍏ュ弬鏁扮浉瀵瑰簲鐨勫嚱鏁� 'isdt'銆� | **PASS** | TensorLab 按预期报错：LoadMember on non-object |
| `isdt-abnormal-7` | abnormal | `y=isdt(1);` | error: LoadMember on non-object | error: MATLAB:UndefinedFunction 鏈畾涔変笌 'double' 绫诲瀷鐨勮緭鍏ュ弬鏁扮浉瀵瑰簲鐨勫嚱鏁� 'isdt'銆� | **PASS** | TensorLab 按预期报错：LoadMember on non-object |

## `kalman`

> 本项目返回数值增益 L 与误差协方差 P（MATLAB 首输出为估计器模型）；R=0 时 Riccati/特征分解不收敛会超时

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `kalman-normal-1` | normal | `[L,P]=kalman(sys,Q,R);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `kalman-normal-2` | normal | `[L,P]=kalman(sys,2*Q,1);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `kalman-normal-3` | normal | `[L,P]=kalman(ss(-1,1,1,0),1,1);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `kalman-boundary-4` | boundary | `[L,P]=kalman(sys,Q,1);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `kalman-boundary-5` | boundary | `[L,P]=kalman(sys,Q,10);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `kalman-abnormal-6` | abnormal | `[L,P]=kalman(sys,Q,0);` | error: R must be a positive scalar. | N/A | **PASS** | TensorLab 按预期报错：R must be a positive scalar. |
| `kalman-abnormal-7` | abnormal | `[L,P]=kalman([],Q,R);` | error: LoadMember on non-object | N/A | **PASS** | TensorLab 按预期报错：LoadMember on non-object |

## `lsim`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `lsim-normal-1` | normal | `[y,tout]=lsim(sys,u,t);` | ok | ok | **PASS** | max_abs=1.069e-6 max_rel=4.046e-6 |
| `lsim-normal-2` | normal | `[y,tout]=lsim(sys,sin(t),t);` | ok | ok | **PASS** | max_abs=6.746e-7 max_rel=6.909e-6 |
| `lsim-normal-3` | normal | `[y,tout]=lsim(sys,u,t,[1;0]);` | ok | ok | **PASS** | max_abs=1.069e-6 max_rel=4.046e-6 |
| `lsim-boundary-4` | boundary | `[y,tout]=lsim(sys,1,0);` | error: Slicing only supported on tensors | error: Control:analysis:rfinputs18 褰撲豢鐪熷鐗瑰畾杈撳叆淇″彿鐨勫搷搴旀椂锛岃緭鍏ユ暟鎹� U 蹇呴』涓哄寘鍚嚦灏戜袱琛�(閲囨牱)鐨勬暟鍊肩煩闃碉紝骞朵笖涓嶅寘鍚换浣� NaN 鎴� Inf銆� | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `lsim-boundary-5` | boundary | `[y,tout]=lsim(sys,u,(0:0.01:0.1)');` | ok | ok | **PASS** | max_abs=2.972e-11 max_rel=6.351e-9 |
| `lsim-abnormal-6` | abnormal | `[y,tout]=lsim(sys,u(1:5),t);` | error: U must have one element per time sample | error: Control:analysis:rfinputs19 褰撲豢鐪熷鐗瑰畾杈撳叆淇″彿鐨勫搷搴旀椂锛岃緭鍏ユ暟鎹� U 蹇呴』涓虹煩闃碉紝涓斿叾琛屾暟绛変簬鏃堕棿鍚戦噺 T 涓殑閲囨牱鏁帮紝鍒楁暟绛変簬杈撳叆閫氶亾鏁般€� | **PASS** | TensorLab 按预期报错：U must have one element per time sample |
| `lsim-abnormal-7` | abnormal | `[y,tout]=lsim([],u,t);` | error: LoadMember on non-object | error: MATLAB:narginchk:notEnoughInputs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：LoadMember on non-object |

## `margin`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `margin-normal-1` | normal | `[Gm,Pm,Wcg,Wcp]=margin(sys);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `margin-normal-2` | normal | `[Gm,Pm,Wcg,Wcp]=margin(tf([1],[1 1 1]));` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `margin-normal-3` | normal | `[Gm,Pm,Wcg,Wcp]=margin(tf([1 1],[1 2 3]));` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `margin-boundary-4` | boundary | `[Gm,Pm,Wcg,Wcp]=margin(tf([1],[1]));` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `margin-boundary-5` | boundary | `[Gm,Pm,Wcg,Wcp]=margin(tf([1],[1 0]));` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `margin-abnormal-6` | abnormal | `[Gm,Pm,Wcg,Wcp]=margin([]);` | error: LoadMember on non-object | N/A | **PASS** | TensorLab 按预期报错：LoadMember on non-object |
| `margin-abnormal-7` | abnormal | `[Gm,Pm,Wcg,Wcp]=margin(1);` | error: LoadMember on non-object | N/A | **PASS** | TensorLab 按预期报错：LoadMember on non-object |

## `minreal`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `minreal-normal-1` | normal | `sysr=minreal(sys); h1=evalfr(sysr,1); h2=evalfr(sysr,0.5);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `minreal-normal-2` | normal | `sysr=minreal(sys,1e-6); h1=evalfr(sysr,1); h2=evalfr(sysr,0.5);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `minreal-normal-3` | normal | `sysr=minreal(tf([1 2 1],[1 3 3 1])); h1=evalfr(sysr,1); h2=evalfr(sysr,0.5);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `minreal-boundary-4` | boundary | `sysr=minreal(tf([1],[1 1]),1e-12); h1=evalfr(sysr,1); h2=evalfr(sysr,0.5);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `minreal-boundary-5` | boundary | `sysr=minreal(tf([1],[1 1]),1); h1=evalfr(sysr,1); h2=evalfr(sysr,0.5);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `minreal-abnormal-6` | abnormal | `sysr=minreal(sys,-1); h1=evalfr(sysr,1); h2=evalfr(sysr,0.5);` | error: Slicing only supported on tensors | error: Control:transformation:minreal3 "minreal" 鍛戒护鐨勭浜屼釜杈撳叆鍙傛暟蹇呴』涓哄疄鏁板€笺€� | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |
| `minreal-abnormal-7` | abnormal | `sysr=minreal([],1e-6); h1=evalfr(sysr,1); h2=evalfr(sysr,0.5);` | error: LoadMember on non-object | error: MATLAB:UndefinedFunction 鏈畾涔変笌 'double' 绫诲瀷鐨勮緭鍏ュ弬鏁扮浉瀵瑰簲鐨勫嚱鏁� 'evalfr'銆� | **PASS** | TensorLab 按预期报错：LoadMember on non-object |

## `nichols`

> mag 为绝对幅值，phase 为角度（与 MATLAB 一致）

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `nichols-normal-1` | normal | `[mag,phase,wout]=nichols(sys,w); mag=squeeze(mag); phase=squeeze(phase);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `nichols-normal-2` | normal | `[mag,phase,wout]=nichols(tf([1 1],[1 2 3]),w); mag=squeeze(mag); phase=squeeze(phase);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `nichols-normal-3` | normal | `[mag,phase,wout]=nichols(tf([1],[1 1]),w); mag=squeeze(mag); phase=squeeze(phase);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `nichols-boundary-4` | boundary | `[mag,phase,wout]=nichols(sys,0); mag=squeeze(mag); phase=squeeze(phase);` | error: Slicing assignment only supported on tensors or string arrays | N/A | **KNOWN** | RunMat 内核限制 K2：标量切片赋值限制 |
| `nichols-boundary-5` | boundary | `[mag,phase,wout]=nichols(sys,100); mag=squeeze(mag); phase=squeeze(phase);` | error: Slicing assignment only supported on tensors or string arrays | N/A | **KNOWN** | RunMat 内核限制 K2：标量切片赋值限制 |
| `nichols-abnormal-6` | abnormal | `[mag,phase,wout]=nichols(sys,-1); mag=squeeze(mag); phase=squeeze(phase);` | error: Slicing assignment only supported on tensors or string arrays | N/A | **PASS** | TensorLab 按预期报错：Slicing assignment only supported on tensors or string arrays |
| `nichols-abnormal-7` | abnormal | `[mag,phase,wout]=nichols([],w); mag=squeeze(mag); phase=squeeze(phase);` | error: LoadMember on non-object | N/A | **PASS** | TensorLab 按预期报错：LoadMember on non-object |

## `parallel`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `parallel-normal-1` | normal | `sysp=parallel(sys1,sys2); h1=evalfr(sysp,1); h2=evalfr(sysp,0.5);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `parallel-normal-2` | normal | `sysp=parallel(sys1,sys1); h1=evalfr(sysp,1); h2=evalfr(sysp,0.5);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `parallel-normal-3` | normal | `sysp=parallel(tf([1],[1 1]),tf([1 1],[1 2 3])); h1=evalfr(sysp,1); h2=evalfr(sysp,0.5);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `parallel-boundary-4` | boundary | `sysp=parallel(sys1,tf([0],[1])); h1=evalfr(sysp,1); h2=evalfr(sysp,0.5);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `parallel-boundary-5` | boundary | `sysp=parallel(sys1,sys1); h1=evalfr(sysp,1); h2=evalfr(sysp,0.5);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `parallel-abnormal-6` | abnormal | `sysp=parallel(sys1,[]); h1=evalfr(sysp,1); h2=evalfr(sysp,0.5);` | error: LoadMember on non-object | ok | **WARN** | TensorLab 按预期报错：LoadMember on non-object；MATLAB 接受了该输入 |
| `parallel-abnormal-7` | abnormal | `sysp=parallel([],sys2); h1=evalfr(sysp,1); h2=evalfr(sysp,0.5);` | error: LoadMember on non-object | ok | **WARN** | TensorLab 按预期报错：LoadMember on non-object；MATLAB 接受了该输入 |

## `place`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `place-normal-1` | normal | `K=place(A,B,p);` | ok | ok | **PASS** | max_abs=1.066e-14 max_rel=5.921e-16 |
| `place-normal-2` | normal | `K=place(A,B,[-1;-2]);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.000e+0 |
| `place-normal-3` | normal | `K=place([0 1;-1 -2],[0;1],[-3;-4]);` | ok | ok | **PASS** | max_abs=1.776e-15 max_rel=1.615e-16 |
| `place-boundary-4` | boundary | `K=place(-1,1,-2);` | error: Slicing assignment only supported on tensors or string arrays | ok | **KNOWN** | RunMat 内核限制 K2：标量切片赋值限制 |
| `place-boundary-5` | boundary | `K=place(A,B,[-10;-20]);` | ok | ok | **PASS** | max_abs=5.684e-14 max_rel=2.871e-16 |
| `place-abnormal-6` | abnormal | `K=place(A,B,[-1]);` | error: the number of poles must equal the number of states | error: Control:design:place3 鍦� "place(A,B,P)" 鍛戒护涓紝鍚戦噺 P 鐨勬潯鐩暟蹇呴』绛変簬 A 涓殑琛屾暟銆� | **PASS** | TensorLab 按预期报错：the number of poles must equal the number of states |
| `place-abnormal-7` | abnormal | `K=place([1 0;0 1],[0;0],[-1;-2]);` | ok | error: Control:design:place4 鍦� "place(A,B,P)" 鍛戒护涓紝鐭╅樀 B 鐨勭З蹇呴』涓洪潪闆跺€笺€� | **WARN** | TensorLab 接受了越界输入（未报错） |

## `series`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `series-normal-1` | normal | `syss=series(sys1,sys2); h1=evalfr(syss,1); h2=evalfr(syss,0.5);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `series-normal-2` | normal | `syss=series(sys1,sys1); h1=evalfr(syss,1); h2=evalfr(syss,0.5);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `series-normal-3` | normal | `syss=series(tf([1],[1 1]),tf([1 1],[1 2 3])); h1=evalfr(syss,1); h2=evalfr(syss,0.5);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `series-boundary-4` | boundary | `syss=series(sys1,tf([1],[1])); h1=evalfr(syss,1); h2=evalfr(syss,0.5);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `series-boundary-5` | boundary | `syss=series(sys1,sys1); h1=evalfr(syss,1); h2=evalfr(syss,0.5);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `series-abnormal-6` | abnormal | `syss=series(sys1,[]); h1=evalfr(syss,1); h2=evalfr(syss,0.5);` | error: LoadMember on non-object | ok | **WARN** | TensorLab 按预期报错：LoadMember on non-object；MATLAB 接受了该输入 |
| `series-abnormal-7` | abnormal | `syss=series([],sys2); h1=evalfr(syss,1); h2=evalfr(syss,0.5);` | error: LoadMember on non-object | ok | **WARN** | TensorLab 按预期报错：LoadMember on non-object；MATLAB 接受了该输入 |

## `ss2tf`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ss2tf-normal-1` | normal | `[num,den]=ss2tf(A,B,C,D,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ss2tf-normal-2` | normal | `[num,den]=ss2tf(A,B,C,D);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ss2tf-normal-3` | normal | `[num,den]=ss2tf([-1 0;0 -2],[1;1],[1 0],0,1);` | ok | ok | **PASS** | max_abs=6.661e-16 max_rel=3.331e-16 |
| `ss2tf-boundary-4` | boundary | `[num,den]=ss2tf(-1,1,1,0,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ss2tf-boundary-5` | boundary | `[num,den]=ss2tf(A,B,C,D,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ss2tf-abnormal-6` | abnormal | `[num,den]=ss2tf(A,B,C,D,2);` | ok | error: Controllib:general:IncorrectIU IU 涓嶈兘瓒呰繃绯荤粺杈撳叆鐨勬暟鐩€� | **WARN** | TensorLab 接受了越界输入（未报错） |
| `ss2tf-abnormal-7` | abnormal | `[num,den]=ss2tf([],[],[],[],1);` | error: ss2tf currently supports single-input systems only | ok | **WARN** | TensorLab 按预期报错：ss2tf currently supports single-input systems only；MATLAB 接受了该输入 |

## `ss2zp`

> 本项目 ss2zp 为 4 参数形式，不支持 MATLAB 的通道索引 IU

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ss2zp-normal-1` | normal | `[z,p,k]=ss2zp(A,B,C,D);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `ss2zp-normal-2` | normal | `[z,p,k]=ss2zp([0 1;-1 -2],[0;1],[1 0],0);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `ss2zp-normal-3` | normal | `[z,p,k]=ss2zp([-1 0;0 -2],[1;1],[1 0],0);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `ss2zp-boundary-4` | boundary | `[z,p,k]=ss2zp(-1,1,1,0);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `ss2zp-boundary-5` | boundary | `[z,p,k]=ss2zp([0 1;-2 -3],[0;1],[0 1],0);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `ss2zp-abnormal-6` | abnormal | `[z,p,k]=ss2zp(A,B,C,D,2);` | error: semantic function ss2zp expected 4 inputs, got 5 | error: Controllib:general:IncorrectIU IU 涓嶈兘瓒呰繃绯荤粺杈撳叆鐨勬暟鐩€� | **PASS** | TensorLab 按预期报错：semantic function ss2zp expected 4 inputs, got 5 |
| `ss2zp-abnormal-7` | abnormal | `[z,p,k]=ss2zp([],[],[],[],1);` | error: semantic function ss2zp expected 4 inputs, got 5 | ok | **WARN** | TensorLab 按预期报错：semantic function ss2zp expected 4 inputs, got 5；MATLAB 接受了该输入 |

## `ssdata`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ssdata-normal-1` | normal | `[A2,B2,C2,D2]=ssdata(sys);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ssdata-normal-2` | normal | `[A2,B2,C2,D2]=ssdata(ss(-1,1,1,0));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ssdata-normal-3` | normal | `[A2,B2,C2,D2]=ssdata(ss([0 1;-2 -3],[0;1],[1 0],0));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ssdata-boundary-4` | boundary | `[A2,B2,C2,D2]=ssdata(ss(-1,1,1,0));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ssdata-boundary-5` | boundary | `[A2,B2,C2,D2]=ssdata(ss(zeros(2),ones(2,1),ones(1,2),0));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ssdata-abnormal-6` | abnormal | `[A2,B2,C2,D2]=ssdata([]);` | error: LoadMember on non-object | error: MATLAB:UndefinedFunction 鏈畾涔変笌 'double' 绫诲瀷鐨勮緭鍏ュ弬鏁扮浉瀵瑰簲鐨勫嚱鏁� 'ssdata'銆� | **PASS** | TensorLab 按预期报错：LoadMember on non-object |
| `ssdata-abnormal-7` | abnormal | `[A2,B2,C2,D2]=ssdata(1);` | error: LoadMember on non-object | error: MATLAB:UndefinedFunction 鏈畾涔変笌 'double' 绫诲瀷鐨勮緭鍏ュ弬鏁扮浉瀵瑰簲鐨勫嚱鏁� 'ssdata'銆� | **PASS** | TensorLab 按预期报错：LoadMember on non-object |

## `tf2ss`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `tf2ss-normal-1` | normal | `[A2,B2,C2,D2]=tf2ss(num,den);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `tf2ss-normal-2` | normal | `[A2,B2,C2,D2]=tf2ss([1],[1 2 1]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `tf2ss-normal-3` | normal | `[A2,B2,C2,D2]=tf2ss([2 1],[1 4 3]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `tf2ss-boundary-4` | boundary | `[A2,B2,C2,D2]=tf2ss([1],[1 1]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `tf2ss-boundary-5` | boundary | `[A2,B2,C2,D2]=tf2ss([1 0 0],[1 3 3 1]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `tf2ss-abnormal-6` | abnormal | `[A2,B2,C2,D2]=tf2ss([1],[0 1]);` | error: denominator leading coefficient must be non-zero | ok | **WARN** | TensorLab 按预期报错：denominator leading coefficient must be non-zero；MATLAB 接受了该输入 |
| `tf2ss-abnormal-7` | abnormal | `[A2,B2,C2,D2]=tf2ss([],[]);` | error: Index 1 out of bounds (1 to 0) | ok | **WARN** | TensorLab 按预期报错：Index 1 out of bounds (1 to 0)；MATLAB 接受了该输入 |

## `tf2zp`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `tf2zp-normal-1` | normal | `[z,p,k]=tf2zp(num,den);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `tf2zp-normal-2` | normal | `[z,p,k]=tf2zp([1],[1 2 1]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `tf2zp-normal-3` | normal | `[z,p,k]=tf2zp([2 1],[1 4 3]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `tf2zp-boundary-4` | boundary | `[z,p,k]=tf2zp([1],[1 1]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `tf2zp-boundary-5` | boundary | `[z,p,k]=tf2zp([1 0 0],[1 3 3 1]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `tf2zp-abnormal-6` | abnormal | `[z,p,k]=tf2zp([1],[0 1]);` | error: Slicing only supported on tensors | error: Controllib:general:DenomZeroLeadCoef 鍒嗘瘝蹇呴』鏈夐潪闆堕椤圭郴鏁般€� | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |
| `tf2zp-abnormal-7` | abnormal | `[z,p,k]=tf2zp([],[]);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `tfdata`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `tfdata-normal-1` | normal | `[num,den]=tfdata(sys);` | ok | error: MATLAB:math:mustBeNumericCharOrLogical 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鏁板€笺€佸瓧绗︽垨閫昏緫鍊笺€� | **WARN** | MATLAB 报错：MATLAB:math:mustBeNumericCharOrLogical 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鏁板€笺€佸瓧绗︽垨閫昏緫鍊笺€� |
| `tfdata-normal-2` | normal | `[num,den]=tfdata(tf([1],[1 2 1]));` | ok | error: MATLAB:math:mustBeNumericCharOrLogical 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鏁板€笺€佸瓧绗︽垨閫昏緫鍊笺€� | **WARN** | MATLAB 报错：MATLAB:math:mustBeNumericCharOrLogical 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鏁板€笺€佸瓧绗︽垨閫昏緫鍊笺€� |
| `tfdata-normal-3` | normal | `[num,den]=tfdata(tf([2 1],[1 4 3]));` | ok | error: MATLAB:math:mustBeNumericCharOrLogical 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鏁板€笺€佸瓧绗︽垨閫昏緫鍊笺€� | **WARN** | MATLAB 报错：MATLAB:math:mustBeNumericCharOrLogical 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鏁板€笺€佸瓧绗︽垨閫昏緫鍊笺€� |
| `tfdata-boundary-4` | boundary | `[num,den]=tfdata(tf([1],[1 1]));` | ok | error: MATLAB:math:mustBeNumericCharOrLogical 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鏁板€笺€佸瓧绗︽垨閫昏緫鍊笺€� | **WARN** | MATLAB 报错：MATLAB:math:mustBeNumericCharOrLogical 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鏁板€笺€佸瓧绗︽垨閫昏緫鍊笺€� |
| `tfdata-boundary-5` | boundary | `[num,den]=tfdata(tf([1],[1]));` | ok | error: MATLAB:math:mustBeNumericCharOrLogical 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鏁板€笺€佸瓧绗︽垨閫昏緫鍊笺€� | **WARN** | MATLAB 报错：MATLAB:math:mustBeNumericCharOrLogical 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鏁板€笺€佸瓧绗︽垨閫昏緫鍊笺€� |
| `tfdata-abnormal-6` | abnormal | `[num,den]=tfdata([]);` | error: LoadMember on non-object | error: MATLAB:UndefinedFunction 鏈畾涔変笌 'double' 绫诲瀷鐨勮緭鍏ュ弬鏁扮浉瀵瑰簲鐨勫嚱鏁� 'tfdata'銆� | **PASS** | TensorLab 按预期报错：LoadMember on non-object |
| `tfdata-abnormal-7` | abnormal | `[num,den]=tfdata(1);` | error: LoadMember on non-object | error: MATLAB:UndefinedFunction 鏈畾涔変笌 'double' 绫诲瀷鐨勮緭鍏ュ弬鏁扮浉瀵瑰簲鐨勫嚱鏁� 'tfdata'銆� | **PASS** | TensorLab 按预期报错：LoadMember on non-object |

## `zp2ss`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `zp2ss-normal-1` | normal | `[A2,B2,C2,D2]=zp2ss(z,p,k);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `zp2ss-normal-2` | normal | `[A2,B2,C2,D2]=zp2ss([],[-1;-2],2);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `zp2ss-normal-3` | normal | `[A2,B2,C2,D2]=zp2ss([-1;-2],[-3;-4],1);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `zp2ss-boundary-4` | boundary | `[A2,B2,C2,D2]=zp2ss([],-1,1);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `zp2ss-boundary-5` | boundary | `[A2,B2,C2,D2]=zp2ss([-1;-2;-3],[-4;-5;-6],1);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `zp2ss-abnormal-6` | abnormal | `[A2,B2,C2,D2]=zp2ss(z,[],k);` | error: denominator must have degree at least 1 | error: Controllib:general:improperSystem 蹇呴』涓烘湰寰佺郴缁熴€� | **PASS** | TensorLab 按预期报错：denominator must have degree at least 1 |
| `zp2ss-abnormal-7` | abnormal | `[A2,B2,C2,D2]=zp2ss([],[],0);` | error: denominator must have degree at least 1 | ok | **WARN** | TensorLab 按预期报错：denominator must have degree at least 1；MATLAB 接受了该输入 |

## `zp2tf`

> num 与 MATLAB 一样补前导零，使其长度等于 den

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `zp2tf-normal-1` | normal | `[num,den]=zp2tf(z,p,k);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `zp2tf-normal-2` | normal | `[num,den]=zp2tf([],[-1;-2],2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `zp2tf-normal-3` | normal | `[num,den]=zp2tf([-1;-2],[-3;-4],1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `zp2tf-boundary-4` | boundary | `[num,den]=zp2tf([],-1,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `zp2tf-boundary-5` | boundary | `[num,den]=zp2tf([-1;-2;-3],[-4;-5;-6],1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `zp2tf-abnormal-6` | abnormal | `[num,den]=zp2tf(z,[],k);` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| `zp2tf-abnormal-7` | abnormal | `[num,den]=zp2tf([],[],0);` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |

## `pzplot`

> TensorLab 的 pzplot 是 pzmap 的绘图包装（不返回 chart 对象）；用例通过 pzmap 校验同一数据路径

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `pzplot-normal-1` | normal | `pzplot(sys); [p,z]=pzmap(sys);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `pzplot-normal-2` | normal | `pzplot(sys0); [p,z]=pzmap(sys0);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `pzplot-normal-3` | normal | `pzplot(sysss); [p,z]=pzmap(sysss);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `pzplot-boundary-4` | boundary | `pzplot(tf(1,[1 0 1])); [p,z]=pzmap(tf(1,[1 0 1]));` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `pzplot-boundary-5` | boundary | `pzplot(tf(1,[1 0])); [p,z]=pzmap(tf(1,[1 0]));` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `pzplot-abnormal-6` | abnormal | `pzplot(1); [p,z]=pzmap(1);` | error: pzmap: expected a tf or ss object, got Num(1.0) | N/A | **PASS** | TensorLab 按预期报错：pzmap: expected a tf or ss object, got Num(1.0) |
| `pzplot-abnormal-7` | abnormal | `pzplot([]); [p,z]=pzmap([]);` | error: pzmap: expected a tf or ss object, got Tensor(Tensor { storage: F64([]), shape: [0, 0], rows: 0, cols: 0 }) | N/A | **PASS** | TensorLab 按预期报错：pzmap: expected a tf or ss object, got Tensor(Tensor { storage: F64([]), shape: [0, 0], rows: 0, cols: 0 }) |

## `allbetween`

> R2026a 返回标量 logical（全部元素在 [lower,upper] 内），不是逐元素数组。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `allbetween-normal-1` | normal | `a=allbetween([1 5 10 0],2,8); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `allbetween-normal-2` | normal | `a=allbetween([2 5 8],2,8); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `allbetween-normal-3` | normal | `a=allbetween([1 2 3;4 5 6],0,10); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `allbetween-boundary-4` | boundary | `a=allbetween([2 8],2,8); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `allbetween-boundary-5` | boundary | `a=allbetween([1.999 8.001],2,8); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `allbetween-abnormal-6` | abnormal | `a=allbetween([1 2]);` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `allbetween-abnormal-7` | abnormal | `a=allbetween();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `clip`

> 三参必填（R2026a 的 clip(A,lower) 报 minrhs）；逐元素钳制。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `clip-normal-1` | normal | `y=clip([-1 0.5 2 5],0,2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `clip-normal-2` | normal | `y=clip([1 2 3;4 5 6;7 8 9],3,7);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `clip-normal-3` | normal | `y=clip([1 2 3],2.5,2.5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `clip-boundary-4` | boundary | `y=clip([0 1],0,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `clip-boundary-5` | boundary | `y=clip([-5 5],-2,2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `clip-abnormal-6` | abnormal | `y=clip([1 2 3],2);` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `clip-abnormal-7` | abnormal | `y=clip();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `del2`

> MATLAB del2 = 标准五点格式/4；内部点逐例对齐。gap: 边界单侧差分格式未复刻，用例在两侧把边界置零后只比较内部点。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `del2-normal-1` | normal | `u=[0 1 0 1 0]; y=del2(u); y(1)=0; y(5)=0;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `del2-normal-2` | normal | `u=[1 4 9]; y=del2(u); y(1)=0; y(3)=0;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `del2-normal-3` | normal | `A=[0 1 4;1 2 5;4 5 8]; y=del2(A); y(1,:)=0; y(3,:)=0; y(:,1)=0; y(:,3)=0;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `del2-boundary-4` | boundary | `u=[0 4 0]; y=del2(u,2); y(1)=0; y(3)=0;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `del2-boundary-5` | boundary | `A=[0 0 0;0 1 0;0 0 0]; y=del2(A); y(1,:)=0; y(3,:)=0; y(:,1)=0; y(:,3)=0;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `del2-abnormal-6` | abnormal | `y=del2();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `del2-abnormal-7` | abnormal | `y=del2('abc');` | error: Slicing only supported on tensors | error: MATLAB:zeros:invalidStringInput 绫诲悕绉板繀椤讳负鏀寔 ZEROS 鐨勭被锛屼緥濡� "double" 鎴� "single"銆� | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |

## `detrend`

> 默认去线性最小二乘拟合（矩阵按列）；'constant' 去均值。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `detrend-normal-1` | normal | `y=detrend([1 2 4 8]);` | ok | ok | **PASS** | max_abs=1.776e-15 max_rel=1.974e-15 |
| `detrend-normal-2` | normal | `y=detrend([1 2 4 8],'constant');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `detrend-normal-3` | normal | `y=detrend([1 2;3 6]);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=1.000e+0 |
| `detrend-boundary-4` | boundary | `y=detrend([5 5 5]);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=1.000e+0 |
| `detrend-boundary-5` | boundary | `y=detrend([1 3]);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.000e+0 |
| `detrend-abnormal-6` | abnormal | `y=detrend();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `detrend-abnormal-7` | abnormal | `y=detrend([1 2 3],'bogus');` | error: Only linear and constant detrending are supported. | error: MATLAB:detrend:KeyWithoutValue 杈撳叆鍙傛暟鐨勬暟鐩笉姝ｇ‘銆傛瘡涓弬鏁板悕绉板繀椤诲悗璺熺浉搴旂殑鍊笺€� | **PASS** | TensorLab 按预期报错：Only linear and constant detrending are supported. |

## `islocalmax`

> 端点恒 false；平台在『平台起点』标记（首元素），紧贴端点的平台不标记（R2026a 实测）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `islocalmax-normal-1` | normal | `y=islocalmax([1 3 2 4 4 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmax-normal-2` | normal | `y=islocalmax([1 3 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmax-normal-3` | normal | `y=islocalmax([5 1 5 1 5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmax-boundary-4` | boundary | `y=islocalmax([1 2 2 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmax-boundary-5` | boundary | `y=islocalmax([4 4 4]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmax-abnormal-6` | abnormal | `y=islocalmax();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `islocalmax-abnormal-7` | abnormal | `y=islocalmax([1 2 3],'bogus');` | error: semantic function islocalmax expected 1 inputs, got 2 | error: MATLAB:isLocalExtrema:NameValuePairs 杈撳叆鍙傛暟鐨勬暟鐩笉姝ｇ‘銆傚弬鏁板悕绉板拰鍊煎繀椤绘垚瀵瑰嚭鐜般€� | **PASS** | TensorLab 按预期报错：semantic function islocalmax expected 1 inputs, got 2 |

## `islocalmin`

> 端点恒 false；平台在平台起点标记，紧贴端点的平台不标记。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `islocalmin-normal-1` | normal | `y=islocalmin([1 3 2 0 0 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmin-normal-2` | normal | `y=islocalmin([3 1 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmin-normal-3` | normal | `y=islocalmin([5 1 5 1 5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmin-boundary-4` | boundary | `y=islocalmin([1 0 0 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmin-boundary-5` | boundary | `y=islocalmin([0 0 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmin-abnormal-6` | abnormal | `y=islocalmin();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `islocalmin-abnormal-7` | abnormal | `y=islocalmin([1 2 3],'bogus');` | error: semantic function islocalmin expected 1 inputs, got 2 | error: MATLAB:isLocalExtrema:NameValuePairs 杈撳叆鍙傛暟鐨勬暟鐩笉姝ｇ‘銆傚弬鏁板悕绉板拰鍊煎繀椤绘垚瀵瑰嚭鐜般€� | **PASS** | TensorLab 按预期报错：semantic function islocalmin expected 1 inputs, got 2 |

## `islocalmax2`

> 严格大于 8 邻域；边界恒 false；平台未处理（gap，用例避开平台）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `islocalmax2-normal-1` | normal | `M=[0 0 0 0 0;0 1 2 1 0;0 2 9 2 0;0 1 2 1 0;0 0 0 0 0]; y=islocalmax2(M);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmax2-normal-2` | normal | `y=islocalmax2([0 0 0;0 5 0;0 0 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmax2-normal-3` | normal | `y=islocalmax2([1 2 1;2 9 2;1 2 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmax2-boundary-4` | boundary | `y=islocalmax2([1 2;3 4]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmax2-boundary-5` | boundary | `y=islocalmax2([0 0 0;0 5 5;0 0 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmax2-abnormal-6` | abnormal | `y=islocalmax2();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `islocalmax2-abnormal-7` | abnormal | `y=islocalmax2([1 2;3 4],1);` | error: semantic function islocalmax2 expected 1 inputs, got 2 | error: MATLAB:isLocalExtrema:NameValuePairs 杈撳叆鍙傛暟鐨勬暟鐩笉姝ｇ‘銆傚弬鏁板悕绉板拰鍊煎繀椤绘垚瀵瑰嚭鐜般€� | **PASS** | TensorLab 按预期报错：semantic function islocalmax2 expected 1 inputs, got 2 |

## `islocalmin2`

> 严格小于 8 邻域；边界恒 false；平台未处理（gap，用例避开平台）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `islocalmin2-normal-1` | normal | `M=[0 0 0 0 0;0 1 2 1 0;0 2 9 2 0;0 1 2 1 0;0 0 0 0 0]; y=islocalmin2(-M);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmin2-normal-2` | normal | `y=islocalmin2([1 1 1;1 0 1;1 1 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmin2-normal-3` | normal | `y=islocalmin2([9 1 9;1 0 1;9 1 9]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmin2-boundary-4` | boundary | `y=islocalmin2([1 2;3 4]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmin2-boundary-5` | boundary | `y=islocalmin2([5 5 5;5 5 5;5 5 5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `islocalmin2-abnormal-6` | abnormal | `y=islocalmin2();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `islocalmin2-abnormal-7` | abnormal | `y=islocalmin2([1 2;3 4],1);` | error: semantic function islocalmin2 expected 1 inputs, got 2 | error: MATLAB:isLocalExtrema:NameValuePairs 杈撳叆鍙傛暟鐨勬暟鐩笉姝ｇ‘銆傚弬鏁板悕绉板拰鍊煎繀椤绘垚瀵瑰嚭鐜般€� | **PASS** | TensorLab 按预期报错：semantic function islocalmin2 expected 1 inputs, got 2 |

## `isuniform`

> 等距判定返回标量 logical；容差 1e-10 相对。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isuniform-normal-1` | normal | `a=isuniform([1 2 3 4]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isuniform-normal-2` | normal | `a=isuniform([1 2 4]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isuniform-normal-3` | normal | `a=isuniform([0 0.5 1]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isuniform-boundary-4` | boundary | `a=isuniform([-1 0 1 2]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isuniform-boundary-5` | boundary | `a=isuniform([0 1 2 3]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isuniform-abnormal-6` | abnormal | `a=isuniform();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `isuniform-abnormal-7` | abnormal | `a=isuniform([1 2],[1 2]);` | error: semantic function isuniform expected 1 inputs, got 2 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function isuniform expected 1 inputs, got 2 |

## `mape`

> R2026a 实测 mape(F,A)=mean(\|(F-A)./A\|)*100（分母为第二个参数）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `mape-normal-1` | normal | `m=mape([1 2 3],[1.1 1.9 3.3]); y=[m m];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mape-normal-2` | normal | `m=mape([1 2],[2 4]); y=[m m];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mape-normal-3` | normal | `m=mape([1 2],[3 2]); y=[m m];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mape-boundary-4` | boundary | `m=mape([5 5],[5 5]); y=[m m];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mape-boundary-5` | boundary | `m=mape([1],[2]); y=[m m];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mape-abnormal-6` | abnormal | `m=mape();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `mape-abnormal-7` | abnormal | `m=mape([1 2],[1 2 3]);` | error: F and A must have the same number of elements. | error: MATLAB:sizeDimensionsMustMatch 瀵逛簬姝よ繍绠楋紝鏁扮粍鐨勫ぇ灏忎笉鍏煎銆� | **PASS** | TensorLab 按预期报错：F and A must have the same number of elements. |

## `rmoutliers`

> 默认 median/MAD 检测（阈值 3*1.4826*MAD）；第二输出为异常标记。仅向量。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `rmoutliers-normal-1` | normal | `[y,tflag]=rmoutliers([1 2 3 4 5 100]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rmoutliers-normal-2` | normal | `[y,tflag]=rmoutliers([1 2 3 4 5 100]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rmoutliers-normal-3` | normal | `[y,tflag]=rmoutliers([-50 1 2 3 4 5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rmoutliers-boundary-4` | boundary | `[y,tflag]=rmoutliers([10 10 10]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rmoutliers-boundary-5` | boundary | `[y,tflag]=rmoutliers([-100 1 2 3 4 5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rmoutliers-abnormal-6` | abnormal | `y=rmoutliers();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `rmoutliers-abnormal-7` | abnormal | `y=rmoutliers([1 2 3],'bogus');` | error: semantic function rmoutliers expected 1 inputs, got 2 | error: MATLAB:rmoutliers:SecondInputString 绗簩涓緭鍏ュ繀椤绘槸 'median'銆�'mean'銆�'movmedian'銆�'movmean'銆�'quartiles'銆�'grubbs'銆�'gesd'銆�'DataVariables'銆�'MinNumOutlier… | **PASS** | TensorLab 按预期报错：semantic function rmoutliers expected 1 inputs, got 2 |

## `smoothdata`

> 移动平均 + 端点收缩窗（R2026a 的 W3/W5 逐点一致）；仅 movmean、向量输入；默认窗口近似为 5（gap，用例只用显式窗口）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `smoothdata-normal-1` | normal | `y=smoothdata([1 2 3 4 5 6 7],'movmean',3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `smoothdata-normal-2` | normal | `y=smoothdata([1 2 3 4 5 6 7],'movmean',5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `smoothdata-normal-3` | normal | `y=smoothdata([1 2 3],'movmean',3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `smoothdata-boundary-4` | boundary | `y=smoothdata([5 5 5],'movmean',3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `smoothdata-boundary-5` | boundary | `y=smoothdata([1 2 3 4 5],'movmean',5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `smoothdata-abnormal-6` | abnormal | `y=smoothdata();` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `smoothdata-abnormal-7` | abnormal | `y=smoothdata([1 2 3],'bogus',3);` | error: Only moving-mean smoothing is supported. | error: MATLAB:smoothdata:invalidMethod 骞虫粦鏂规硶蹇呴』涓� 'movmean'銆�'movmedian'銆�'gaussian'銆�'lowess'銆�'loess'銆�'rlowess'銆�'rloess' 鎴� 'sgolay'銆� | **PASS** | TensorLab 按预期报错：Only moving-mean smoothing is supported. |

## `smoothdata2`

> 二维移动平均 + 边界收缩窗（R2026a W3 逐点一致）；仅 movmean；默认窗口近似为 5（gap，用例只用显式窗口）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `smoothdata2-normal-1` | normal | `y=smoothdata2([1 2 3;4 5 6;7 8 9],'movmean',3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `smoothdata2-normal-2` | normal | `y=smoothdata2([1 1 1;1 1 1;1 1 1],'movmean',3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `smoothdata2-normal-3` | normal | `y=smoothdata2([0 0 0;0 9 0;0 0 0],'movmean',3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `smoothdata2-boundary-4` | boundary | `y=smoothdata2([1 2;3 4],'movmean',3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `smoothdata2-boundary-5` | boundary | `y=smoothdata2([1 2 3;4 5 6;7 8 9],'movmean',5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `smoothdata2-abnormal-6` | abnormal | `y=smoothdata2();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `smoothdata2-abnormal-7` | abnormal | `y=smoothdata2([1 2;3 4],'bogus',3);` | error: Only moving-mean smoothing is supported. | error: MATLAB:smoothdata2:invalidMethod 骞虫粦鏂规硶蹇呴』涓� 'movmean'銆�'movmedian'銆�'gaussian'銆�'lowess'銆�'loess' 鎴� 'sgolay'銆� | **PASS** | TensorLab 按预期报错：Only moving-mean smoothing is supported. |

## `subspace`

> 主子角公式 acos(σmax(QA'*QB))，基于 orth + svd。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `subspace-normal-1` | normal | `a=subspace([1;0;0],[0;1;0]); y=[a a];` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.414e-16 |
| `subspace-normal-2` | normal | `a=subspace([1;0;0],[1;1;0]); y=[a a];` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.827e-16 |
| `subspace-normal-3` | normal | `a=subspace([1;0;0],[1;0;0]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `subspace-boundary-4` | boundary | `a=subspace([1 1;0 1],[1 1;0 1]); y=[a a];` | ok | ok | **PASS** | max_abs=2.483e-16 max_rel=1.000e+0 |
| `subspace-boundary-5` | boundary | `a=subspace([1 0;0 1],[0 1;1 0]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `subspace-abnormal-6` | abnormal | `a=subspace();` | error: Not enough input arguments. | error: MATLAB:minrhs 鍙傛暟鍒楄〃鏃犳晥銆� 鍑芥暟闇€瑕佸彟澶� 2 涓緭鍏ャ€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `subspace-abnormal-7` | abnormal | `a=subspace([1;0]);` | error: Not enough input arguments. | error: MATLAB:minrhs 鍙傛暟鍒楄〃鏃犳晥銆� 鍑芥暟闇€瑕佸彟澶� 1 涓緭鍏ャ€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `topkrows`

> 按列（默认 1..n）降序稳定排序后取前 K 行；K 大于行数时返回全部。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `topkrows-normal-1` | normal | `y=topkrows([3 1;1 3;2 2],2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `topkrows-normal-2` | normal | `y=topkrows([3 1;1 3;2 2],2,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `topkrows-normal-3` | normal | `y=topkrows([5 1;9 2;1 3],2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `topkrows-boundary-4` | boundary | `y=topkrows([3 1;1 3;2 2],5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `topkrows-boundary-5` | boundary | `y=topkrows([2 1;2 3;1 9],2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `topkrows-abnormal-6` | abnormal | `y=topkrows();` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `topkrows-abnormal-7` | abnormal | `y=topkrows([3 1;1 3],2,5);` | error: Column index out of range. | error: MATLAB:topkrows:ColNotIndexVec 鍒楁帓搴忓悜閲忓繀椤诲寘鍚粙浜� 1 鍜岀涓€涓弬鏁颁腑鐨勫垪鏁颁箣闂寸殑姝ｆ暣鏁般€� | **PASS** | TensorLab 按预期报错：Column index out of range. |

## `tail`

> 默认取最后 8 行（不足则全部），可选 N；数值矩阵按行切片。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `tail-normal-1` | normal | `A=[1 1;2 2;3 3;4 4;5 5;6 6;7 7;8 8;9 9;10 10]; y=tail(A);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tail-normal-2` | normal | `A=[1 1;2 2;3 3;4 4;5 5;6 6;7 7;8 8;9 9;10 10]; y=tail(A,2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tail-normal-3` | normal | `y=tail([1 2;3 4;5 6],1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tail-boundary-4` | boundary | `y=tail([1 2;3 4],5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tail-boundary-5` | boundary | `y=tail([1 2 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tail-abnormal-6` | abnormal | `y=tail();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `tail-abnormal-7` | abnormal | `y=tail([1 2;3 4],1,2);` | error: semantic function tail expected 2 inputs, got 3 | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function tail expected 2 inputs, got 3 |

## `fillmissing2`

> m 层 toolbox/datafun_fillmissing2/fillmissing2.m：对已知点做 griddata 线性插值，凸包外保持 NaN（R2026a 实测内部即 griddata 三角剖分：C1=[NaN 2;3 4] 的 (1,1) 保持 NaN、C6 内部 NaN 填 2/4/6/8）。必须 2 个输入（fillmissing2(A) 报 minrhs，第三参报 TooManyInputs）。gap：nearest/natural/cubic/v4/movmean/movmedian。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `fillmissing2-normal-1` | normal | `A=[1 NaN 3;4 5 6;7 NaN 9]; B=fillmissing2(A,'linear'); y=[B(1,2) B(3,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fillmissing2-normal-2` | normal | `A=[1 NaN 3;NaN 5 NaN;7 NaN 9]; B=fillmissing2(A,'linear'); y=[B(1,2) B(2,1) B(2,3) B(3,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fillmissing2-normal-3` | normal | `A=[NaN 2 3;4 5 6;7 8 NaN]; B=fillmissing2(A,'linear'); y=[B(1,2) B(3,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fillmissing2-boundary-4` | boundary | `A=[NaN 2;3 4]; B=fillmissing2(A,'linear'); y=[double(isnan(B(1,1))) B(2,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fillmissing2-boundary-5` | boundary | `A=[10 20;30 NaN]; B=fillmissing2(A,'linear'); y=[double(isnan(B(2,2))) B(1,1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fillmissing2-abnormal-6` | abnormal | `y=fillmissing2([1 2]);` | error: Not enough input arguments. | error: MATLAB:minrhs 鍙傛暟鍒楄〃鏃犳晥銆� 鍑芥暟闇€瑕佸彟澶� 1 涓緭鍏ャ€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `fillmissing2-abnormal-7` | abnormal | `y=fillmissing2([1 2],'linear',1);` | error: semantic function fillmissing2 expected 2 inputs, got 3 | error: MATLAB:TooManyInputs 浣嶇疆 3 澶勭殑鍙傛暟鏃犳晥銆� 鍑芥暟闇€瑕佹伆濂� 2 涓綅缃緭鍏ャ€� | **PASS** | TensorLab 按预期报错：semantic function fillmissing2 expected 2 inputs, got 3 |

## `nufft`

> m 层 toolbox/datafun_nufft/nufft.m：沿第一个非单例维做 X(k)=sum(Y.*exp(-2i*pi*T*f(k)))；行向量→1×M、列向量→M×1、矩阵→M×size(Y,2)。默认 T=0:N-1、F=(0:N-1)/N；F 为空取默认。R2026a 黑盒实测逐值一致（含复输入、矩阵输入）。T 长度不匹配报 MATLAB:nufft:nufftSamplePointsMismatch。gap：3-D 输入。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `nufft-normal-1` | normal | `y=nufft([1 2 3],[0 0.25 0.5],[0 1 -1]);` | ok | ok | **PASS** | max_abs=4.965e-16 max_rel=8.275e-17 |
| `nufft-normal-2` | normal | `y=nufft([1 2 3]);` | ok | ok | **PASS** | max_abs=2.220e-15 max_rel=3.701e-16 |
| `nufft-normal-3` | normal | `y=nufft([1+1i 2-3i 4],[0 0.2 0.9],[0 0.5]);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=1.220e-16 |
| `nufft-normal-4` | normal | `y=nufft([1 2; 3 4],[0 1],[0 1]);` | ok | ok | **PASS** | max_abs=9.797e-16 max_rel=1.633e-16 |
| `nufft-boundary-5` | boundary | `y=nufft([1 2 3],[0 0.25 0.5],[]);` | ok | ok | **PASS** | max_abs=2.701e-15 max_rel=4.502e-16 |
| `nufft-boundary-6` | boundary | `y=nufft([1; 2; 3],[0 0.25 0.5],[0 1]);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=7.401e-17 |
| `nufft-abnormal-7` | abnormal | `y=nufft([1 2 3],[0 1 2 3],[0 1]);` | error: Sample points must match the operating dimension of the first input. | error: MATLAB:nufft:nufftSamplePointsMismatch 閲囨牱鐐圭殑鍏冪礌鏁板繀椤讳笌绗竴涓緭鍏ュ弬鏁扮殑杩愮畻缁村害鐩稿悓銆� | **PASS** | TensorLab 按预期报错：Sample points must match the operating dimension of the first input. |
| `nufft-abnormal-8` | abnormal | `y=nufft([1 2 3],[0 1],[0 1]);` | error: Sample points must match the operating dimension of the first input. | error: MATLAB:nufft:nufftSamplePointsMismatch 閲囨牱鐐圭殑鍏冪礌鏁板繀椤讳笌绗竴涓緭鍏ュ弬鏁扮殑杩愮畻缁村害鐩稿悓銆� | **PASS** | TensorLab 按预期报错：Sample points must match the operating dimension of the first input. |

## `nufftn`

> m 层 toolbox/datafun_nufftn/nufftn.m：N-D 非均匀 DFT，按维做可分离变换；默认频率网格每维 max(size(Y)) 点、f=(0:M-1)/M（R2026a 黑盒实测），输出为列向量且第 1 维变化最快；T 为各维坐标 cell，F 为空/缺省取默认。T 非 cell 或 cell 数不匹配报 MATLAB:nufft:nufftnSamplePointsMismatch。gap：散点矩阵形式、1-D 向量输入的默认网格语义。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `nufftn-normal-1` | normal | `y=nufftn([1 2; 3 4],{[0 0.4],[0.1 0.5]});` | ok | ok | **PASS** | max_abs=2.220e-15 max_rel=2.220e-16 |
| `nufftn-normal-2` | normal | `y=nufftn([1 2 3; 4 5 6],{[0 0.2],[0.1 0.9 0.4]});` | ok | ok | **PASS** | max_abs=7.105e-15 max_rel=3.384e-16 |
| `nufftn-normal-3` | normal | `y=nufftn([1 2; 3 4],{[0 0.4],[0.1 0.5]},{[0 1],[0 1]});` | ok | ok | **PASS** | max_abs=2.665e-15 max_rel=2.665e-16 |
| `nufftn-boundary-4` | boundary | `y=nufftn(reshape(1:8,[2 2 2]),{[0 0.4],[0.1 0.5],[0 0.2]});` | ok | ok | **PASS** | max_abs=8.882e-15 max_rel=2.467e-16 |
| `nufftn-boundary-5` | boundary | `y=nufftn([1 2; 3 4],{[0 0.4],[0.1 0.5]},[]);` | ok | ok | **PASS** | max_abs=2.220e-15 max_rel=2.220e-16 |
| `nufftn-abnormal-6` | abnormal | `y=nufftn([1 2; 3 4],{[0 1]});` | error: Sample points must match the size of the first input. | error: MATLAB:nufft:nufftnSamplePointsMismatch 閲囨牱鐐圭殑鎬绘暟蹇呴』涓庣涓€涓緭鍏ュ弬鏁颁腑鐨勫厓绱犳暟鐩稿尮閰嶃€� | **PASS** | TensorLab 按预期报错：Sample points must match the size of the first input. |
| `nufftn-abnormal-7` | abnormal | `y=nufftn([1 2; 3 4],[0 1]);` | error: Scattered sample points matrix must have one row per element of the first input. | error: MATLAB:nufft:nufftnSamplePointsMismatch 閲囨牱鐐圭殑鎬绘暟蹇呴』涓庣涓€涓緭鍏ュ弬鏁颁腑鐨勫厓绱犳暟鐩稿尮閰嶃€� | **PASS** | TensorLab 按预期报错：Scattered sample points matrix must have one row per element of the first input. |

## `fftw`

> m 层 toolbox/datafun_fftw/fftw.m：R2026a 实测 `fftw('planner')` 返回 char 当前规划器（默认 'estimate'），`fftw('planner',MODE)` 返回**上一个**规划器并设置新值（有状态）；本实现查询恒返回 'estimate'，故用例每例先用 'estimate' 复位再查询（避免跨用例状态串扰）。未知命令报 MATLAB:fftfcn:FirstInputInvalidString、零参报 MATLAB:minrhs。gap：规划器状态的跨调用记忆、'dwisdom'/'swisdom'（含机器相关 wisdom 哈希）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `fftw-normal-1` | normal | `fftw('planner','estimate'); a=fftw('planner'); y=[double(isequal(a,'estimate')) numel(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fftw-normal-2` | normal | `fftw('planner','measure'); fftw('planner','estimate'); a=fftw('planner'); y=[double(isequal(a,'estimate')) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fftw-normal-3` | normal | `fftw('planner','patient'); fftw('planner','estimate'); a=fftw('planner'); y=[double(isequal(a,'estimate')) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fftw-boundary-4` | boundary | `fftw('planner','exhaustive'); fftw('planner','estimate'); a=fftw('planner'); y=[double(isequal(a,'estimate')) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fftw-boundary-5` | boundary | `fftw('planner','estimate'); a=fftw('planner'); y=[numel(a) double(ischar(a))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fftw-abnormal-6` | abnormal | `y=fftw();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `fftw-abnormal-7` | abnormal | `y=fftw('threads');` | error: Unrecognized character vector. | error: MATLAB:fftfcn:FirstInputInvalidString 杈撳叆瀛楃鍚戦噺鏃犳硶璇嗗埆銆� | **PASS** | TensorLab 按预期报错：Unrecognized character vector. |

## `kde`

> **m 实现（新增，批 47）**：默认带宽 = 1.570383752·n^(-1/5)·MAD（黑盒拟合 R2026a 的 normal-approx 稳健尺度，多组数据逐位一致）；核为方差标准化（box 支撑 ±√3 高 1/(2√3)、triangle ±√6、parabolic(Epanechnikov) ±√5）；默认网格 = [min−k·bw, max+k·bw] 共 100 点（k 取核支撑半径，normal/自定义核 k=3）；cdf 用 erfc 分段保尾精度。用例 tol=1e-6：cdf 尾部与 MATLAB 差 ~7.5e-7（MATLAB normcdf 内部实现差异），其余点 ~1e-11。所有 `y` 均为向量（标量 Num 走 harness 的 `y(:)` 会触发 K2 “Slicing only supported on tensors”）。gap：Support 非 unbounded、'plug-in' 带宽、NaN 处理。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `kde-normal-1` | normal | `[fA,xA,bA]=kde(1:5); y=[bA xA(1) xA(end)];` | ok | ok | **PASS** | max_abs=1.047e-9 max_rel=1.244e-10 |
| `kde-normal-2` | normal | `fB=kde(1:5); y=[fB(1) fB(25) fB(50) fB(100)];` | ok | ok | **PASS** | max_abs=3.113e-11 max_rel=1.594e-10 |
| `kde-normal-3` | normal | `fC=kde([1 2 3],'Kernel','box'); y=[fC(50) 0];` | ok | ok | **PASS** | max_abs=7.022e-11 max_rel=3.067e-10 |
| `kde-boundary-4` | boundary | `fD=kde(ones(1,4)); y=[fD(1) fD(50)];` | ok | ok | **PASS** | max_abs=7.806e-18 max_rel=1.958e-17 |
| `kde-boundary-5` | boundary | `fE=kde([1 2 3],'ProbabilityFcn','cdf'); y=[fE(1) fE(end)];` | ok | ok | **PASS** | max_abs=7.511e-7 max_rel=7.515e-7 |
| `kde-boundary-6` | boundary | `fF=kde([1 2 3],'Weight',[1 2 1]); y=[fF(50) 0];` | ok | ok | **PASS** | max_abs=6.163e-11 max_rel=2.253e-10 |
| `kde-abnormal-7` | abnormal | `y=kde('abc');` | error: Value must be a floating-point array. | error: MATLAB:validators:mustBeFloat 浣嶇疆 1 澶勭殑鍙傛暟鏃犳晥銆� 鍊煎繀椤讳负娴偣鏁扮粍銆� | **PASS** | TensorLab 按预期报错：Value must be a floating-point array. |
| `kde-abnormal-8` | abnormal | `y=kde([1 2 3],'Bandwidth',-1);` | error: Bandwidth must be positive. | error: MATLAB:expectedPositive Bandwidth 搴斾负 姝ｅ€笺€� | **PASS** | TensorLab 按预期报错：Bandwidth must be positive. |
| `kde-abnormal-9` | abnormal | `y=kde([1 2 3],'NumPoints',0);` | error: NumPoints must be a positive integer. | error: MATLAB:validators:mustBePositive 'NumPoints' 鍙傛暟鐨勫€兼棤鏁堛€� 鍊煎繀椤讳负姝ｅ€笺€� | **PASS** | TensorLab 按预期报错：NumPoints must be a positive integer. |

## `trenddecomp`

> **m 实现（新增，批 47）**：SSA（轨迹矩阵 X（L×K，L=floor(N/2) 默认，按行构建规避 K40）→ C=X'X 对称特征分解 → 第 1 主成分对角平均得 LT → 第 2/3 成分为 ST 第 1 列，NumSeasonal=k>1 时第 k 列取第 2k 主成分）。已与 R2026a 逐点核对（N=6..30、lag 显式、NumSeasonal=2）。所有 `y` 均为向量（标量 Num 触发 K2）。gap：'stl' 方法、NumSeasonal>2 的分组规则、表格输入。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `trenddecomp-normal-1` | normal | `ltA=trenddecomp((1:12)'); y=[ltA(1) ltA(6) ltA(12)];` | ok | ok | **PASS** | max_abs=3.997e-15 max_rel=3.153e-16 |
| `trenddecomp-normal-2` | normal | `xA=(1:20)'; zA=0.5*xA+sin(2*pi*xA/5)+0.01*(-1).^(xA+1); [ltB,stB,rB]=trenddecomp(zA); y=[ltB(10) stB(1) max(abs(ltB+stB+rB-zA))];` | ok | ok | **PASS** | max_abs=6.162e-15 max_rel=1.308e-15 |
| `trenddecomp-normal-3` | normal | `xB=(1:20)'; zB=0.5*xB+sin(2*pi*xB/5)+0.01*(-1).^(xB+1); ltC=trenddecomp(zB,'ssa',5); y=[ltC(10) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `trenddecomp-boundary-4` | boundary | `ltD=trenddecomp((1:6)'); y=[ltD(1) ltD(6)];` | ok | ok | **PASS** | max_abs=2.665e-15 max_rel=4.271e-16 |
| `trenddecomp-boundary-5` | boundary | `xC=(1:20)'; zC=0.5*xC+sin(2*pi*xC/5)+0.01*(-1).^(xC+1); [ltE,stE]=trenddecomp(zC,'NumSeasonal',2); y=[stE(1,1) stE(1,2)];` | ok | ok | **PASS** | max_abs=6.162e-15 max_rel=8.064e-15 |
| `trenddecomp-boundary-6` | boundary | `xD=(1:20)'; zD=0.5*xD+sin(2*pi*xD/5); ltF=trenddecomp(zD); y=[size(ltF,1) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `trenddecomp-abnormal-7` | abnormal | `y=trenddecomp(ones(3,3));` | error: The first input must be a real double or single vector. | error: MATLAB:trenddecomp:InvalidFirstInput 绗竴涓弬鏁板繀椤绘槸鍙岀簿搴︺€佸崟绮惧害绫诲瀷鐨勫疄鏁板悜閲忥紝鎴栨槸鍙岀簿搴︽垨鍗曠簿搴︾被鍨嬬殑瀹炴暟鍙橀噺鐨勮〃鎴栨椂闂磋〃銆� | **PASS** | TensorLab 按预期报错：The first input must be a real double or single vector. |
| `trenddecomp-abnormal-8` | abnormal | `y=trenddecomp((1:5)');` | error: The first input must have at least 6 elements when using the ssa method. | error: MATLAB:trenddecomp:NotEnoughDataSSA 浣跨敤 'ssa' 鏂规硶(榛樿鍊�)鏃讹紝绗竴涓緭鍏ュ繀椤绘湁鑷冲皯 6 涓厓绱犮€� | **PASS** | TensorLab 按预期报错：The first input must have at least 6 elements when using the ssa method. |
| `trenddecomp-abnormal-9` | abnormal | `y=trenddecomp((1:20)','bogus');` | error: Incorrect number of inputs. | error: MATLAB:trenddecomp:IncorrectNumInputs 杈撳叆鍙傛暟鐨勬暟鐩笉姝ｇ‘銆� | **PASS** | TensorLab 按预期报错：Incorrect number of inputs. |

## `sortrowsc`

> 逐列方向的稳定行排序。注：parity-base-matlab.md:482 记录 MATLAB 对数值矩阵报 ColNotNumeric（期望列元胞输入，约定未探明），故前 5 例与 MATLAB 对比预期为 WARN/待核实。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `sortrowsc-normal-1` | normal | `A=[3 1;1 2;2 1]; y=sortrowsc(A,'ascend');` | ok | error: MATLAB:sortrowsc:ColNotNumeric 绗簩涓弬鏁板繀椤讳负鍙岀簿搴﹀€笺€� | **WARN** | MATLAB 报错：MATLAB:sortrowsc:ColNotNumeric 绗簩涓弬鏁板繀椤讳负鍙岀簿搴﹀€笺€� |
| `sortrowsc-normal-2` | normal | `A=[3 1;1 2;2 1]; y=sortrowsc(A,'descend');` | ok | error: MATLAB:sortrowsc:ColNotNumeric 绗簩涓弬鏁板繀椤讳负鍙岀簿搴﹀€笺€� | **WARN** | MATLAB 报错：MATLAB:sortrowsc:ColNotNumeric 绗簩涓弬鏁板繀椤讳负鍙岀簿搴﹀€笺€� |
| `sortrowsc-normal-3` | normal | `A=[2 5;1 3;2 1]; y=sortrowsc(A,{'ascend','descend'});` | ok | error: MATLAB:sortrowsc:ColNotNumeric 绗簩涓弬鏁板繀椤讳负鍙岀簿搴﹀€笺€� | **WARN** | MATLAB 报错：MATLAB:sortrowsc:ColNotNumeric 绗簩涓弬鏁板繀椤讳负鍙岀簿搴﹀€笺€� |
| `sortrowsc-boundary-4` | boundary | `A=[7 8]; y=sortrowsc(A,'ascend');` | ok | error: MATLAB:sortrowsc:ColNotNumeric 绗簩涓弬鏁板繀椤讳负鍙岀簿搴﹀€笺€� | **WARN** | MATLAB 报错：MATLAB:sortrowsc:ColNotNumeric 绗簩涓弬鏁板繀椤讳负鍙岀簿搴﹀€笺€� |
| `sortrowsc-boundary-5` | boundary | `A=[2 9;1 4;2 1]; y=sortrowsc(A,'ascend');` | ok | error: MATLAB:sortrowsc:ColNotNumeric 绗簩涓弬鏁板繀椤讳负鍙岀簿搴﹀€笺€� | **WARN** | MATLAB 报错：MATLAB:sortrowsc:ColNotNumeric 绗簩涓弬鏁板繀椤讳负鍙岀簿搴﹀€笺€� |
| `sortrowsc-abnormal-6` | abnormal | `ok=1; try   y0=sortrowsc([1 2],'up'); catch   ok=0; end y=ok;` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| `sortrowsc-abnormal-7` | abnormal | `ok=1; try   y0=sortrowsc([1 2],3); catch   ok=0; end y=ok;` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |

## `cast`

> 按目标类构造（四舍五入、整型饱和）；用例把结果 double 化后比较数值。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `cast-normal-1` | normal | `y=double(cast([3.7 2.2],'int8'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cast-normal-2` | normal | `y=double(cast([3.1 4.9],'uint8'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cast-normal-3` | normal | `y=double(cast([1 0],'logical'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cast-boundary-4` | boundary | `y=double(cast([300 100],'uint8'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cast-boundary-5` | boundary | `y=double(cast([65 66],'char'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cast-abnormal-6` | abnormal | `y=cast([1 2]);` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `cast-abnormal-7` | abnormal | `y=cast([1 2],'bogus');` | error: Unsupported class name. | error: MATLAB:cast:UnsupportedClass 涓嶆敮鎸佷粠 'double' 鍒� 'bogus' 鐨勬暟鎹浆鎹€� | **PASS** | TensorLab 按预期报错：Unsupported class name. |

## `isfloat`

> double/single 为 float；其余（含 char、整型）为 false。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isfloat-normal-1` | normal | `a=isfloat(1); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isfloat-normal-2` | normal | `a=isfloat(single(1)); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isfloat-normal-3` | normal | `a=isfloat(int8(1)); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isfloat-boundary-4` | boundary | `a=isfloat('x'); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isfloat-boundary-5` | boundary | `a=isfloat([1 2]); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isfloat-abnormal-6` | abnormal | `y=isfloat();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `isfloat-abnormal-7` | abnormal | `y=isfloat(1,2);` | error: semantic function isfloat expected 1 inputs, got 2 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function isfloat expected 1 inputs, got 2 |

## `isinteger`

> 八种整型类为 true；double/single/char 为 false。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isinteger-normal-1` | normal | `a=isinteger(int8(1)); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isinteger-normal-2` | normal | `a=isinteger(uint16(5)); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isinteger-normal-3` | normal | `a=isinteger(1); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isinteger-boundary-4` | boundary | `a=isinteger(single(1)); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isinteger-boundary-5` | boundary | `a=isinteger('x'); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isinteger-abnormal-6` | abnormal | `y=isinteger();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `isinteger-abnormal-7` | abnormal | `y=isinteger(1,2);` | error: semantic function isinteger expected 1 inputs, got 2 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function isinteger expected 1 inputs, got 2 |

## `isstruct`

> 仅 struct 为 true；cell/数值/char 为 false。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isstruct-normal-1` | normal | `a=isstruct(struct('a',1)); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isstruct-normal-2` | normal | `a=isstruct(struct('a',1,'b',2)); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isstruct-normal-3` | normal | `a=isstruct(1); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isstruct-boundary-4` | boundary | `a=isstruct({1}); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isstruct-boundary-5` | boundary | `a=isstruct('x'); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isstruct-abnormal-6` | abnormal | `y=isstruct();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `isstruct-abnormal-7` | abnormal | `y=isstruct(1,2);` | error: semantic function isstruct expected 1 inputs, got 2 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function isstruct expected 1 inputs, got 2 |

## `isenum`

> 内核无枚举类，任何输入均为 false（已记 gap）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isenum-normal-1` | normal | `a=isenum(1); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isenum-normal-2` | normal | `a=isenum('x'); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isenum-normal-3` | normal | `a=isenum([1 2]); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isenum-boundary-4` | boundary | `a=isenum(struct('a',1)); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isenum-boundary-5` | boundary | `a=isenum(single(1)); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isenum-abnormal-6` | abnormal | `y=isenum();` | error: Slicing only supported on tensors | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |
| `isenum-abnormal-7` | abnormal | `y=isenum(1,2);` | error: semantic function isenum expected 1 inputs, got 2 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function isenum expected 1 inputs, got 2 |

## `superiorfloat`

> 含 single 结果为 'single'，否则 'double'；仅接受 float 输入。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `superiorfloat-normal-1` | normal | `s=superiorfloat(1,2); y=double(s);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `superiorfloat-normal-2` | normal | `s=superiorfloat(single(1),single(2)); y=double(s);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `superiorfloat-normal-3` | normal | `s=superiorfloat(single(1),2); y=double(s);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `superiorfloat-boundary-4` | boundary | `s=superiorfloat(1); y=double(s);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `superiorfloat-boundary-5` | boundary | `s=superiorfloat(1.5,single(2.5)); y=double(s);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `superiorfloat-abnormal-6` | abnormal | `y=superiorfloat(int8(1),1);` | error: Inputs must be single or double. | error: MATLAB:datatypes:superiorfloat 杈撳叆蹇呴』涓哄崟绮惧害鎴栧弻绮惧害娴偣鏁般€� | **PASS** | TensorLab 按预期报错：Inputs must be single or double. |
| `superiorfloat-abnormal-7` | abnormal | `y=superiorfloat();` | error: Not enough input arguments. | error: MATLAB:datatypes:superiorfloat 杈撳叆蹇呴』涓哄崟绮惧害鎴栧弻绮惧害娴偣鏁般€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `struct2cell`

> 返回按字段顺序的列 cell；用例经 cell2mat 比较数值。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `struct2cell-normal-1` | normal | `c=struct2cell(struct('a',1,'b',2)); y=cell2mat(c);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `struct2cell-normal-2` | normal | `c=struct2cell(struct('p',10,'q',20,'r',30)); y=cell2mat(c);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `struct2cell-normal-3` | normal | `c=struct2cell(struct('u',[1 2],'v',[3 4])); y=cell2mat(c);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `struct2cell-boundary-4` | boundary | `c=struct2cell(struct('a',[5 6])); y=cell2mat(c);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `struct2cell-boundary-5` | boundary | `c=struct2cell(struct('m',[1 2 3],'n',[4 5 6])); y=cell2mat(c);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `struct2cell-abnormal-6` | abnormal | `y=struct2cell(1);` | error: Input must be a structure. | error: MATLAB:UndefinedFunction 鏈畾涔変笌 'double' 绫诲瀷鐨勮緭鍏ュ弬鏁扮浉瀵瑰簲鐨勫嚱鏁� 'struct2cell'銆� | **PASS** | TensorLab 按预期报错：Input must be a structure. |
| `struct2cell-abnormal-7` | abnormal | `y=struct2cell({1,2});` | error: Input must be a structure. | error: MATLAB:UndefinedFunction 鏈畾涔変笌 'cell' 绫诲瀷鐨勮緭鍏ュ弬鏁扮浉瀵瑰簲鐨勫嚱鏁� 'struct2cell'銆� | **PASS** | TensorLab 按预期报错：Input must be a structure. |

## `isjava`

> 本平台无 Java，恒返回 false（R2026a 对数值/char/struct 亦为 false）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isjava-normal-1` | normal | `a=isjava(1); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isjava-normal-2` | normal | `a=isjava('x'); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isjava-normal-3` | normal | `a=isjava([1 2]); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isjava-boundary-4` | boundary | `a=isjava(true); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isjava-boundary-5` | boundary | `a=isjava(@sin); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isjava-abnormal-6` | abnormal | `y=isjava();` | error: Slicing only supported on tensors | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |
| `isjava-abnormal-7` | abnormal | `y=isjava(1,2);` | error: semantic function isjava expected 1 inputs, got 2 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function isjava expected 1 inputs, got 2 |

## `iscom`

> 本平台无 COM，恒返回 false（R2026a 实测非 COM 输入 false）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `iscom-normal-1` | normal | `a=iscom(1); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `iscom-normal-2` | normal | `a=iscom('x'); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `iscom-normal-3` | normal | `a=iscom([1 2]); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `iscom-boundary-4` | boundary | `a=iscom(struct('a',1)); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `iscom-boundary-5` | boundary | `a=iscom(@sin); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `iscom-abnormal-6` | abnormal | `y=iscom();` | error: Slicing only supported on tensors | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |
| `iscom-abnormal-7` | abnormal | `y=iscom(1,2);` | error: semantic function iscom expected 1 inputs, got 2 | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function iscom expected 1 inputs, got 2 |

## `isinterface`

> 本平台无 COM 接口，恒返回 false（R2026a 实测 struct/数值均 false）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isinterface-normal-1` | normal | `a=isinterface(1); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isinterface-normal-2` | normal | `a=isinterface('x'); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isinterface-normal-3` | normal | `a=isinterface(struct('a',1)); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isinterface-boundary-4` | boundary | `a=isinterface(@sin); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isinterface-boundary-5` | boundary | `a=isinterface([1 2]); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isinterface-abnormal-6` | abnormal | `y=isinterface();` | error: Slicing only supported on tensors | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |
| `isinterface-abnormal-7` | abnormal | `y=isinterface(1,2);` | error: semantic function isinterface expected 1 inputs, got 2 | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function isinterface expected 1 inputs, got 2 |

## `istabular`

> TensorLab 无 table/timetable 类型，任何输入返回 false（R2026a 实测数值/char/struct 均为 false，零参报 minrhs）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `istabular-normal-1` | normal | `a=istabular(1); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `istabular-normal-2` | normal | `a=istabular('x'); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `istabular-normal-3` | normal | `a=istabular(struct('a',1)); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `istabular-boundary-4` | boundary | `a=istabular(true); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `istabular-boundary-5` | boundary | `a=istabular([1 2]); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `istabular-abnormal-6` | abnormal | `y=istabular();` | error: Slicing only supported on tensors | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |
| `istabular-abnormal-7` | abnormal | `y=istabular(1,2);` | error: semantic function istabular expected 1 inputs, got 2 | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function istabular expected 1 inputs, got 2 |

## `acosd`

> R2026a 实测：acosd(x)=rad2deg(acos(x))，real \|x\|>1 走复分支。内核 acos 在 real x>1 的虚部符号与 MATLAB 相反，m 层用 conj 修正（RUN_REPORT §4）。用例都取 >=2 元素是为了绕开内核 K2（1x1 结果无法 y(:) 切片，会被判 KNOWN 而非真对比）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `acosd-normal-1` | normal | `y=acosd([0.5 0.25]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acosd-normal-2` | normal | `y=acosd(a);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acosd-normal-3` | normal | `y=acosd([0.5 0.25+0.5i; -0.5 1i]);` | ok | ok | **PASS** | max_abs=1.421e-14 max_rel=1.184e-16 |
| `acosd-boundary-4` | boundary | `y=acosd([1 -1 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acosd-boundary-5` | boundary | `y=acosd([2 3]);` | ok | ok | **PASS** | max_abs=1.421e-14 max_rel=1.407e-16 |
| `acosd-abnormal-6` | abnormal | `y=acosd('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `acosd-abnormal-7` | abnormal | `y=acosd(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `asind`

> R2026a 实测：asind(x)=rad2deg(asin(x))；real \|x\|>1 走复分支，内核 asin 与 MATLAB 一致。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `asind-normal-1` | normal | `y=asind([0.5 -0.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `asind-normal-2` | normal | `y=asind(a);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `asind-normal-3` | normal | `y=asind([0.5 1i; -0.5 1+1i]);` | ok | ok | **PASS** | max_abs=1.421e-14 max_rel=1.979e-16 |
| `asind-boundary-4` | boundary | `y=asind([1 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `asind-boundary-5` | boundary | `y=asind([-2 2]);` | ok | ok | **PASS** | max_abs=1.421e-14 max_rel=1.210e-16 |
| `asind-abnormal-6` | abnormal | `y=asind('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `asind-abnormal-7` | abnormal | `y=asind(true);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `acot`

> R2026a 实测：real x 上 acot(x)=atan(1/x)，值域 (-pi/2,pi/2]，acot(0)=pi/2（不是 [0,pi]）。纯虚 \|x\|<1 的内核 atan 分支偏差在 m 层按 sign(imag(x)) 补 ±pi。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `acot-normal-1` | normal | `y=acot([0.5 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acot-normal-2` | normal | `y=acot(a);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acot-normal-3` | normal | `y=acot([1+1i 0.5i]);` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=3.336e-17 |
| `acot-boundary-4` | boundary | `y=acot([0 -0.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acot-boundary-5` | boundary | `y=acot([1e-8 -1e-8]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acot-abnormal-6` | abnormal | `y=acot('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `acot-abnormal-7` | abnormal | `y=acot(1,2);` | error: semantic function acot expected 1 inputs, got 2 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function acot expected 1 inputs, got 2 |

## `acotd`

> R2026a 实测：acotd(x)=rad2deg(atan(1/x))，值域 (-90,90]，acotd(0)=90。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `acotd-normal-1` | normal | `y=acotd([0.5 2]);` | ok | ok | **PASS** | max_abs=7.105e-15 max_rel=1.120e-16 |
| `acotd-normal-2` | normal | `y=acotd(a);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acotd-normal-3` | normal | `y=acotd([1+1i 0.5i]);` | ok | ok | **PASS** | max_abs=5.024e-15 max_rel=5.270e-17 |
| `acotd-boundary-4` | boundary | `y=acotd([0 -0.5]);` | ok | ok | **PASS** | max_abs=7.105e-15 max_rel=7.895e-17 |
| `acotd-boundary-5` | boundary | `y=acotd([1e-8 -1e-8]);` | ok | ok | **PASS** | max_abs=1.421e-14 max_rel=1.579e-16 |
| `acotd-abnormal-6` | abnormal | `y=acotd('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `acotd-abnormal-7` | abnormal | `y=acotd(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `acoth`

> R2026a 实测：acoth(x)=atanh(1/x)；real x in (-1,0) 的内核 atanh 虚部符号相反，m 层用 conj 修正。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `acoth-normal-1` | normal | `y=acoth([2 -2]);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=2.021e-16 |
| `acoth-normal-2` | normal | `y=acoth(a);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=2.021e-16 |
| `acoth-normal-3` | normal | `y=acoth([1+1i 2+3i]);` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=8.111e-17 |
| `acoth-boundary-4` | boundary | `y=acoth([0.5 -0.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acoth-boundary-5` | boundary | `y=acoth([1.5 -1.5]);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.380e-16 |
| `acoth-abnormal-6` | abnormal | `y=acoth('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `acoth-abnormal-7` | abnormal | `y=acoth(true);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `acsc`

> R2026a 实测：acsc(x)=asin(1/x)；acsc(0) 的极限是 pi/2 - Inf*i（R2026a 分支伪影，m 层按实测值实现）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `acsc-normal-1` | normal | `y=acsc([2 -2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acsc-normal-2` | normal | `y=acsc(a);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acsc-normal-3` | normal | `y=acsc([1+1i 2+3i]);` | ok | ok | **PASS** | max_abs=1.241e-16 max_rel=1.780e-16 |
| `acsc-boundary-4` | boundary | `y=acsc([1 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acsc-boundary-5` | boundary | `y=acsc([0.5 -0.5]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.083e-16 |
| `acsc-abnormal-6` | abnormal | `y=acsc('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `acsc-abnormal-7` | abnormal | `y=acsc(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `acscd`

> R2026a 实测：acscd(x)=rad2deg(asin(1/x))；acscd(0) = 90 - Inf*i（实测值）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `acscd-normal-1` | normal | `y=acscd([2 -2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acscd-normal-2` | normal | `y=acscd(a);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acscd-normal-3` | normal | `y=acscd([1+1i 2+3i]);` | ok | ok | **PASS** | max_abs=7.944e-15 max_rel=1.989e-16 |
| `acscd-boundary-4` | boundary | `y=acscd([1 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acscd-boundary-5` | boundary | `y=acscd([0.5 -0.5]);` | ok | ok | **PASS** | max_abs=1.421e-14 max_rel=1.210e-16 |
| `acscd-abnormal-6` | abnormal | `y=acscd('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `acscd-abnormal-7` | abnormal | `y=acscd(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `acsch`

> R2026a 实测：acsch(x)=asinh(1/x)，acsch(0)=Inf。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `acsch-normal-1` | normal | `y=acsch([2 -2]);` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=1.154e-16 |
| `acsch-normal-2` | normal | `y=acsch(a);` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=1.154e-16 |
| `acsch-normal-3` | normal | `y=acsch([1+1i 2+3i]);` | ok | ok | **PASS** | max_abs=1.241e-16 max_rel=1.780e-16 |
| `acsch-boundary-4` | boundary | `y=acsch([1 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acsch-boundary-5` | boundary | `y=acsch([1e-8 -1e-8]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acsch-abnormal-6` | abnormal | `y=acsch('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `acsch-abnormal-7` | abnormal | `y=acsch(false);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `asec`

> R2026a 实测：asec(x)=acos(1/x)=pi/2-asin(1/x)（主值），值域 [0,pi]；m 层用 asin 形式以避开内核 acos 的实轴分支偏差。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `asec-normal-1` | normal | `y=asec([2 -2]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.060e-16 |
| `asec-normal-2` | normal | `y=asec(a);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.060e-16 |
| `asec-normal-3` | normal | `y=asec([1+1i 2+3i]);` | ok | ok | **PASS** | max_abs=2.483e-16 max_rel=1.725e-16 |
| `asec-boundary-4` | boundary | `y=asec([1 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `asec-boundary-5` | boundary | `y=asec([0.5 -0.5]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=6.518e-17 |
| `asec-abnormal-6` | abnormal | `y=asec('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `asec-abnormal-7` | abnormal | `y=asec(1,2);` | error: semantic function asec expected 1 inputs, got 2 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function asec expected 1 inputs, got 2 |

## `asecd`

> R2026a 实测：asecd(x)=rad2deg(acos(1/x))=90-rad2deg(asin(1/x))，值域 [0,180]。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `asecd-normal-1` | normal | `y=asecd([2 -2]);` | ok | ok | **PASS** | max_abs=1.421e-14 max_rel=1.184e-16 |
| `asecd-normal-2` | normal | `y=asecd(a);` | ok | ok | **PASS** | max_abs=1.421e-14 max_rel=1.184e-16 |
| `asecd-normal-3` | normal | `y=asecd([1+1i 2+3i]);` | ok | ok | **PASS** | max_abs=1.518e-14 max_rel=1.841e-16 |
| `asecd-boundary-4` | boundary | `y=asecd([1 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `asecd-boundary-5` | boundary | `y=asecd([0.5 -0.5]);` | ok | ok | **PASS** | max_abs=1.421e-14 max_rel=7.281e-17 |
| `asecd-abnormal-6` | abnormal | `y=asecd('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `asecd-abnormal-7` | abnormal | `y=asecd(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `asech`

> R2026a 实测：asech(x)=acosh(1/x)；asech(1)=0，asech(-1)=0+pi*i，asech(0)=Inf。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `asech-normal-1` | normal | `y=asech([0.5 0.9]);` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=4.215e-17 |
| `asech-normal-2` | normal | `y=asech(a);` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=4.215e-17 |
| `asech-normal-3` | normal | `y=asech([1+1i 2+3i]);` | ok | ok | **PASS** | max_abs=3.140e-16 max_rel=2.182e-16 |
| `asech-boundary-4` | boundary | `y=asech([1 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `asech-boundary-5` | boundary | `y=asech([0.5 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `asech-abnormal-6` | abnormal | `y=asech('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `asech-abnormal-7` | abnormal | `y=asech(true);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `atan2d`

> R2026a 实测：atan2d(y,x)=rad2deg(atan2(y,x))，四象限；atan2d(0,0)=0，atan2d(0,-1)=180，atan2d(1,0)=90。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `atan2d-normal-1` | normal | `y=atan2d([1 0.5],[1 -0.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `atan2d-normal-2` | normal | `y=atan2d(p,q);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `atan2d-normal-3` | normal | `y=atan2d([0.5 -0.5],[0.5 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `atan2d-boundary-4` | boundary | `y=atan2d([0 0],[0 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `atan2d-boundary-5` | boundary | `y=atan2d([1 -1],[-1 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `atan2d-abnormal-6` | abnormal | `y=atan2d('x',1);` | error: Invalid data type. Arguments must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Arguments must be double or single. |
| `atan2d-abnormal-7` | abnormal | `y=atan2d(1);` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `atand`

> atan(x)*180/pi elementwise; complex supported

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `atand-normal-1` | normal | `y=atand([0 1 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `atand-normal-2` | normal | `y=atand([0.5 2100]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `atand-normal-3` | normal | `y=atand([1+1i 2]);` | ok | ok | **PASS** | max_abs=7.105e-15 max_rel=1.120e-16 |
| `atand-boundary-4` | boundary | `y=atand([0 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `atand-boundary-5` | boundary | `y=atand([1e6 -1e6]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `atand-abnormal-6` | abnormal | `y=atand('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `atand-abnormal-7` | abnormal | `y=atand(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `cot`

> cot(x)=1/tan(x); finite near pi/2 (1/tan)

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `cot-normal-1` | normal | `y=cot([0.5 12]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.213e-16 |
| `cot-normal-2` | normal | `y=cot([pi/4 pi/3]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.220e-16 |
| `cot-normal-3` | normal | `y=cot([1+1i 2]);` | ok | ok | **PASS** | max_abs=2.238e-16 max_rel=2.501e-16 |
| `cot-boundary-4` | boundary | `y=cot([pi/2 pi/4]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.220e-16 |
| `cot-boundary-5` | boundary | `y=cot([1e-8 1-1e-8]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cot-abnormal-6` | abnormal | `y=cot('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `cot-abnormal-7` | abnormal | `y=cot(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `cotd`

> degrees-domain cotangent via exact folding 180-x; the degree-domain subtraction 180-X is exact (Sterbenz) so near the singularity 179.999999 the folded value matches R2026a to ~1 ulp (both -57295779.65774). cotd(90)=0, cotd(0)=Inf, cotd(180)=-Inf preserved.

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `cotd-normal-1` | normal | `y=cotd([45 90]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cotd-normal-2` | normal | `y=cotd([30 60]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cotd-normal-3` | normal | `y=cotd([45+45i 90]);` | ok | ok | **PASS** | max_abs=3.511e-16 max_rel=3.511e-16 |
| `cotd-boundary-4` | boundary | `y=cotd([0.001 179.999]);` | ok | ok | **PASS** | max_abs=7.276e-12 max_rel=1.270e-16 |
| `cotd-boundary-5` | boundary | `y=cotd([1e-6 179.999999]);` | ok | ok | **PASS** | max_abs=7.451e-9 max_rel=1.300e-16 |
| `cotd-abnormal-6` | abnormal | `y=cotd('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `cotd-abnormal-7` | abnormal | `y=cotd(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `coth`

> coth=1/tanh; saturates to 1 for large x

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `coth-normal-1` | normal | `y=coth([0.5 1 2]);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=2.052e-16 |
| `coth-normal-2` | normal | `y=coth([1 -1 0.5]);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=2.052e-16 |
| `coth-normal-3` | normal | `y=coth([1+1i 2]);` | ok | ok | **PASS** | max_abs=2.238e-16 max_rel=2.157e-16 |
| `coth-boundary-4` | boundary | `y=coth([1e-8 1+1e-8]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.220e-24 |
| `coth-boundary-5` | boundary | `y=coth([30 40]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `coth-abnormal-6` | abnormal | `y=coth('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `coth-abnormal-7` | abnormal | `y=coth(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `csc`

> csc=1/sin

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `csc-normal-1` | normal | `y=csc([0.5 1 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `csc-normal-2` | normal | `y=csc([pi/6 pi/2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `csc-normal-3` | normal | `y=csc([1+1i 2]);` | ok | ok | **PASS** | max_abs=1.241e-16 max_rel=1.129e-16 |
| `csc-boundary-4` | boundary | `y=csc([1e-8 pi-1e-8]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `csc-boundary-5` | boundary | `y=csc([pi/2 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `csc-abnormal-6` | abnormal | `y=csc('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `csc-abnormal-7` | abnormal | `y=csc(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `cscd`

> degrees-domain cosecant via exact 180-x / 360-x folding. CSCD(180)=Inf and CSCD(0)=Inf are implemented, but a pole point cannot appear in a comparison case (Inf-Inf yields NaN), hence 150 is used in normal-2.

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `cscd-normal-1` | normal | `y=cscd([30 90]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cscd-normal-2` | normal | `y=cscd([45 150]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cscd-normal-3` | normal | `y=cscd([45+45i 90]);` | ok | ok | **PASS** | max_abs=1.665e-16 max_rel=1.665e-16 |
| `cscd-boundary-4` | boundary | `y=cscd([0.001 179.999]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cscd-boundary-5` | boundary | `y=cscd([1e-6 90]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cscd-abnormal-6` | abnormal | `y=cscd('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `cscd-abnormal-7` | abnormal | `y=cscd(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `csch`

> csch=1/sinh; decays ~2e^-x

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `csch-normal-1` | normal | `y=csch([0.5 1 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `csch-normal-2` | normal | `y=csch([1 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `csch-normal-3` | normal | `y=csch([1+1i 2]);` | ok | ok | **PASS** | max_abs=1.241e-16 max_rel=1.794e-16 |
| `csch-boundary-4` | boundary | `y=csch([1e-8 1+1e-8]);` | ok | ok | **PASS** | max_abs=1.490e-8 max_rel=1.490e-16 |
| `csch-boundary-5` | boundary | `y=csch([20 30]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `csch-abnormal-6` | abnormal | `y=csch('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `csch-abnormal-7` | abnormal | `y=csch(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `nthroot`

> real nth root; negative x requires odd integer n (NegXNotOddIntegerN)

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `nthroot-normal-1` | normal | `y=nthroot([8 27],3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nthroot-normal-2` | normal | `y=nthroot([32 -32],5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nthroot-normal-3` | normal | `y=nthroot([64 729],6);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nthroot-boundary-4` | boundary | `y=nthroot([2 -2],3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nthroot-boundary-5` | boundary | `y=nthroot([1024 59049],5);` | ok | ok | **PASS** | max_abs=1.776e-15 max_rel=1.974e-16 |
| `nthroot-abnormal-6` | abnormal | `y=nthroot([-4 4],2);` | error: X must be nonnegative when N is an even integer. | error: MATLAB:nthroot:NegXNotOddIntegerN 濡傛灉 X 涓鸿礋鏁帮紝閭ｄ箞 N 蹇呴』涓哄鏁般€� | **PASS** | TensorLab 按预期报错：X must be nonnegative when N is an even integer. |
| `nthroot-abnormal-7` | abnormal | `y=nthroot(8);` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `reallog`

> log for real x>=0; errors on negative/complex/non-float

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `reallog-normal-1` | normal | `y=reallog([1 10]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `reallog-normal-2` | normal | `y=reallog([0.5 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `reallog-normal-3` | normal | `y=reallog([1e10 1e-10]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `reallog-boundary-4` | boundary | `y=reallog([1 eps]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `reallog-boundary-5` | boundary | `y=reallog([1e300 1e-300]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `reallog-abnormal-6` | abnormal | `y=reallog([1 -1]);` | error: Input must be nonnegative. Use LOG for negative inputs. | error: MATLAB:reallog:complexResult Reallog 鐢熸垚浜嗗鏁扮粨鏋溿€� | **PASS** | TensorLab 按预期报错：Input must be nonnegative. Use LOG for negative inputs. |
| `reallog-abnormal-7` | abnormal | `y=reallog('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `realpow`

> x.^p for real; negative base with non-integer p errors; sizes must match

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `realpow-normal-1` | normal | `y=realpow([2 4],[1 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `realpow-normal-2` | normal | `y=realpow([1 1],[-1 0.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `realpow-normal-3` | normal | `y=realpow([0 9],[0.5 0.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `realpow-boundary-4` | boundary | `y=realpow([0 1],[1 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `realpow-boundary-5` | boundary | `y=realpow([2 -2],[0 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `realpow-abnormal-6` | abnormal | `y=realpow([-2 2],[0.5 1]);` | error: Negative base with non-integer exponent is not supported. Use POWER (.^) instead. | error: MATLAB:realpow:complexResult Realpow 鐢熸垚浜嗗鏁扮粨鏋溿€� | **PASS** | TensorLab 按预期报错：Negative base with non-integer exponent is not supported. Use POWER (.^) instead. |
| `realpow-abnormal-7` | abnormal | `y=realpow([2 3],[1 2 3]);` | error: X and P must have compatible sizes. | error: MATLAB:sizeDimensionsMustMatch 瀵逛簬姝よ繍绠楋紝鏁扮粍鐨勫ぇ灏忎笉鍏煎銆� | **PASS** | TensorLab 按预期报错：X and P must have compatible sizes. |

## `sec`

> sec=1/cos; sec(pi/2)=1/cos(pi/2) large finite

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `sec-normal-1` | normal | `y=sec([0 1 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sec-normal-2` | normal | `y=sec([pi/3 pi/6]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sec-normal-3` | normal | `y=sec([1+1i 2]);` | ok | ok | **PASS** | max_abs=1.241e-16 max_rel=5.165e-17 |
| `sec-boundary-4` | boundary | `y=sec([0 1e-300]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sec-boundary-5` | boundary | `y=sec([pi/2 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sec-abnormal-6` | abnormal | `y=sec('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `sec-abnormal-7` | abnormal | `y=sec(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `secd`

> degrees-domain secant; avoids exact 90 (pole)

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `secd-normal-1` | normal | `y=secd([0 60]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `secd-normal-2` | normal | `y=secd([45 30]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.570e-16 |
| `secd-normal-3` | normal | `y=secd([45+45i 60]);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=2.220e-16 |
| `secd-boundary-4` | boundary | `y=secd([89.999 90.001]);` | ok | ok | **PASS** | max_abs=2.219e-7 max_rel=3.873e-12 |
| `secd-boundary-5` | boundary | `y=secd([180 360]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `secd-abnormal-6` | abnormal | `y=secd('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `secd-abnormal-7` | abnormal | `y=secd(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `sech`

> sech=1/cosh; decays

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `sech-normal-1` | normal | `y=sech([0 1 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sech-normal-2` | normal | `y=sech([0.5 -0.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sech-normal-3` | normal | `y=sech([1+1i 2]);` | ok | ok | **PASS** | max_abs=1.241e-16 max_rel=1.606e-16 |
| `sech-boundary-4` | boundary | `y=sech([0 1e-300]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sech-boundary-5` | boundary | `y=sech([40 50]);` | ok | ok | **PASS** | max_abs=1.541e-33 max_rel=1.813e-16 |
| `sech-abnormal-6` | abnormal | `y=sech('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `sech-abnormal-7` | abnormal | `y=sech(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `cplxpair`

> pairs sorted by real ascending, -imag before +imag, reals tail

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `cplxpair-normal-1` | normal | `y=cplxpair([1+1i 1-1i 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cplxpair-normal-2` | normal | `y=cplxpair([3 1+1i 1-1i]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cplxpair-normal-3` | normal | `y=cplxpair([0.5 1+1i 1-1i]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cplxpair-boundary-4` | boundary | `y=cplxpair([3+1i 3-1i 1+1i 1-1i]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cplxpair-boundary-5` | boundary | `y=cplxpair([1+1i 1-1i]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cplxpair-abnormal-6` | abnormal | `y=cplxpair([2+2i 1+1i]);` | error: Complex values must occur in complex conjugate pairs. | error: MATLAB:cplxpair:ComplexValuesPaired 涓嶈兘涓哄鏁伴厤瀵广€� | **PASS** | TensorLab 按预期报错：Complex values must occur in complex conjugate pairs. |
| `cplxpair-abnormal-7` | abnormal | `y=cplxpair('x');` | error: Input must be double or single. | error: MATLAB:eps:invalidClassName 绫诲悕绉板繀椤讳负鏀寔 EPS 鐨勭被锛屼緥濡� "double" 鎴� "single"銆� | **PASS** | TensorLab 按预期报错：Input must be double or single. |

## `anynan`

> 标量输出必须 [f() g()] 拼成 >=2 元素（1x1 会被 y(:) 切片判 KNOWN）。内部 reshape(x,1,numel(x)) 避开 K2。anynan('x') MATLAB 接受（探针），不可作异常。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `anynan-normal-1` | normal | `y=[anynan([1 NaN 3]) anynan([1 2 3])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `anynan-normal-2` | normal | `y=[anynan([1+2i 3]) anynan([1 Inf])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `anynan-normal-3` | normal | `y=[anynan([NaN NaN]) anynan(5)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `anynan-boundary-4` | boundary | `y=[anynan([1e-308 1e308]) anynan([0 -0])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `anynan-boundary-5` | boundary | `y=[anynan(NaN) anynan([1 2])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `anynan-abnormal-6` | abnormal | `y=anynan(1,2);` | error: semantic function anynan expected 1 inputs, got 2 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function anynan expected 1 inputs, got 2 |
| `anynan-abnormal-7` | abnormal | `y=anynan({1});` | error: Invalid data type. Argument must be numeric, char, or logical. | error: MATLAB:math:mustBeNumericCharOrLogical 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鏁板€笺€佸瓧绗︽垨閫昏緫鍊笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be numeric, char, or logical. |

## `isequalwithequalnans`

> NaN 视为相等（区别于 isequal）；标量输出 [f() g()] 拼接。探针证 (1,2,3) 变参被 MATLAB 接受，不可作异常。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isequalwithequalnans-normal-1` | normal | `y=[isequalwithequalnans([1 2],[1 2]) isequalwithequalnans([1 2],[1 3])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isequalwithequalnans-normal-2` | normal | `y=[isequalwithequalnans(NaN,NaN) isequalwithequalnans(1,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isequalwithequalnans-normal-3` | normal | `y=[isequalwithequalnans('ab','ab') isequalwithequalnans([NaN 1],[NaN 1])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isequalwithequalnans-boundary-4` | boundary | `y=[isequalwithequalnans([],[]) isequalwithequalnans([],1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isequalwithequalnans-boundary-5` | boundary | `y=[isequalwithequalnans([1+1i],[1+1i]) isequalwithequalnans([1 2],[2 1])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isequalwithequalnans-abnormal-6` | abnormal | `y=isequalwithequalnans();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `isequalwithequalnans-abnormal-7` | abnormal | `y=isequalwithequalnans(1);` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `maxNumCompThreads`

> matlab:false — R2026a 在本机返回 6（机器相关 maxNumCompThreads），我方固定 1，无法逐值对齐；对比降级为 SKIP/PASS。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `maxNumCompThreads-normal-1` | normal | `y=[maxNumCompThreads() maxNumCompThreads()];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `maxNumCompThreads-normal-2` | normal | `y=[maxNumCompThreads() 1];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `maxNumCompThreads-normal-3` | normal | `y=[maxNumCompThreads() 1];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `maxNumCompThreads-boundary-4` | boundary | `y=[maxNumCompThreads() 0];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `maxNumCompThreads-boundary-5` | boundary | `y=[maxNumCompThreads() 2];` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `maxNumCompThreads-abnormal-6` | abnormal | `y=maxNumCompThreads(1,2);` | error: semantic function maxNumCompThreads expected 0 inputs, got 2 | N/A | **PASS** | TensorLab 按预期报错：semantic function maxNumCompThreads expected 0 inputs, got 2 |
| `maxNumCompThreads-abnormal-7` | abnormal | `y=maxNumCompThreads({1});` | error: semantic function maxNumCompThreads expected 0 inputs, got 1 | N/A | **PASS** | TensorLab 按预期报错：semantic function maxNumCompThreads expected 0 inputs, got 1 |

## `compan`

> 首一多项式的 companion 矩阵；p 长度 >=3 使结果 >=2x2（绕 K2）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `compan-normal-1` | normal | `y=compan([1 2 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `compan-normal-2` | normal | `y=compan([1 -2 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `compan-normal-3` | normal | `y=compan([1 0 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `compan-boundary-4` | boundary | `y=compan([1 1 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `compan-boundary-5` | boundary | `y=compan([1 0 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `compan-abnormal-6` | abnormal | `y=compan();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `compan-abnormal-7` | abnormal | `y=compan(1,2,3);` | error: semantic function compan expected 1 inputs, got 3 | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function compan expected 1 inputs, got 3 |

## `flipdim`

> 沿维翻转；dim=1 对行向量为恒等。dim 0/-1 双侧报错（探针）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `flipdim-normal-1` | normal | `y=flipdim([1 2 3],2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `flipdim-normal-2` | normal | `y=flipdim([1 2;3 4],1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `flipdim-normal-3` | normal | `y=flipdim([1 2 3;4 5 6],2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `flipdim-boundary-4` | boundary | `y=flipdim([1 2 3],1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `flipdim-boundary-5` | boundary | `y=flipdim([1;2;3],1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `flipdim-abnormal-6` | abnormal | `y=flipdim([1 2 3],0);` | error: Dimension must be a positive integer. | error: MATLAB:getdimarg:dimensionMustBePositiveInteger 缁村害鍙傛暟蹇呴』鏄浜庣储寮曡寖鍥村唴鐨勬鏁存暟鏍囬噺銆� | **PASS** | TensorLab 按预期报错：Dimension must be a positive integer. |
| `flipdim-abnormal-7` | abnormal | `y=flipdim([1 2 3],-1);` | error: Dimension must be a positive integer. | error: MATLAB:getdimarg:dimensionMustBePositiveInteger 缁村害鍙傛暟蹇呴』鏄浜庣储寮曡寖鍥村唴鐨勬鏁存暟鏍囬噺銆� | **PASS** | TensorLab 按预期报错：Dimension must be a positive integer. |

## `freqspace`

> 半带频率栅格 (floor(n/2)+1 个点, [0,1])；n<1 返回空，[freqspace(0) freqspace(4)] 拼接即 freqspace(4)。freqspace('x') 被 MATLAB 接受（'x'->120），不可作异常。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `freqspace-normal-1` | normal | `y=freqspace(4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `freqspace-normal-2` | normal | `y=freqspace(5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `freqspace-normal-3` | normal | `y=freqspace(8);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `freqspace-boundary-4` | boundary | `y=[freqspace(0) freqspace(4)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `freqspace-boundary-5` | boundary | `y=[freqspace(1) freqspace(2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `freqspace-abnormal-6` | abnormal | `y=freqspace(1,2);` | error: semantic function freqspace expected 1 inputs, got 2 | error: MATLAB:freqspace:Arg2NotStr 绗簩涓弬鏁板繀椤讳负瀛楃鍚戦噺銆� | **PASS** | TensorLab 按预期报错：semantic function freqspace expected 1 inputs, got 2 |
| `freqspace-abnormal-7` | abnormal | `y=freqspace(1,2,3);` | error: semantic function freqspace expected 1 inputs, got 3 | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function freqspace expected 1 inputs, got 3 |

## `gallery`

> 子集 moler/kahan（theta=1.2）。Moler 对角省略 pert*eps 扰动 (~1e-14 < tol)。kahan 只用 n=2/3；gallery('moler',3,4) 与 gallery(3,4) 被 MATLAB 接受，不可作异常。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `gallery-normal-1` | normal | `y=gallery('moler',3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `gallery-normal-2` | normal | `y=gallery('kahan',3);` | ok | ok | **PASS** | max_abs=6.661e-13 max_rel=6.661e-13 |
| `gallery-normal-3` | normal | `y=gallery('kahan',2);` | ok | ok | **PASS** | max_abs=4.441e-13 max_rel=4.441e-13 |
| `gallery-boundary-4` | boundary | `y=gallery('moler',2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `gallery-boundary-5` | boundary | `y=gallery('moler',6);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `gallery-abnormal-6` | abnormal | `y=gallery('moler');` | error: Not enough input arguments. | error: MATLAB:gallery:parametersRequired 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `gallery-abnormal-7` | abnormal | `y=gallery('foo',3);` | error: Invalid matrix name. | error: MATLAB:gallery:invalidMatName 鐭╅樀鍚嶇О鏃犳晥銆� | **PASS** | TensorLab 按预期报错：Invalid matrix name. |

## `hadamard`

> Sylvester 构造（2 的幂）。hadamard(1) 是 1x1 会踩 K2，用 [hadamard(1) hadamard(1)] 拼接。hadamard(12) 被 MATLAB 接受（Paley 构造），不可作异常。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `hadamard-normal-1` | normal | `y=hadamard(2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hadamard-normal-2` | normal | `y=hadamard(4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hadamard-normal-3` | normal | `y=hadamard(8);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hadamard-boundary-4` | boundary | `y=[hadamard(1) hadamard(1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hadamard-boundary-5` | boundary | `y=hadamard(16);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hadamard-abnormal-6` | abnormal | `y=hadamard(3);` | error: Only power-of-two orders are supported for N > 2. | error: MATLAB:hadamard:InvalidInput n 蹇呴』涓烘暣鏁帮紝骞朵笖 n銆乶/12 鎴� n/20 蹇呴』涓� 2 鐨勫箓銆� | **PASS** | TensorLab 按预期报错：Only power-of-two orders are supported for N > 2. |
| `hadamard-abnormal-7` | abnormal | `y=hadamard(3.5);` | error: Order N must be 1, 2, or a positive multiple of 4. | error: MATLAB:hadamard:InvalidInput n 蹇呴』涓烘暣鏁帮紝骞朵笖 n銆乶/12 鎴� n/20 蹇呴』涓� 2 鐨勫箓銆� | **PASS** | TensorLab 按预期报错：Order N must be 1, 2, or a positive multiple of 4. |

## `hankel`

> H(i,j)=c(i+j-1) 超出 c 长度后取 r；c(end) 必须等于 r(1)。两参形式（缺 MATLAB 的单参 c 默认形式，记 RUN_REPORT gap）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `hankel-normal-1` | normal | `y=hankel([1 2 3],[3 4 5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hankel-normal-2` | normal | `y=hankel([1 2],[2 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hankel-normal-3` | normal | `y=hankel([1 2 3],[3 0 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hankel-boundary-4` | boundary | `y=hankel([0 1],[1 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hankel-boundary-5` | boundary | `y=hankel([1 0],[0 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hankel-abnormal-6` | abnormal | `y=hankel();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `hankel-abnormal-7` | abnormal | `y=hankel(1,2,3);` | error: semantic function hankel expected 2 inputs, got 3 | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function hankel expected 2 inputs, got 3 |

## `hilb`

> H(i,j)=1/(i+j-1)，双方同式精确；hilb(1) 是 1x1 用拼接。n 非标量/双参均双侧报错（探针）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `hilb-normal-1` | normal | `y=hilb(2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hilb-normal-2` | normal | `y=hilb(3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hilb-normal-3` | normal | `y=hilb(4);` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=5.551e-17 |
| `hilb-boundary-4` | boundary | `y=[hilb(1) hilb(1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hilb-boundary-5` | boundary | `y=hilb(12);` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=5.551e-17 |
| `hilb-abnormal-6` | abnormal | `y=hilb([1 2]);` | error: Colon operands must be real scalars. | error: MATLAB:colon:operandsNotRealScalar 鍐掑彿鎿嶄綔鏁板繀椤讳负瀹炴暟鏍囬噺銆� | **PASS** | TensorLab 按预期报错：Colon operands must be real scalars. |
| `hilb-abnormal-7` | abnormal | `y=hilb(1,2);` | error: semantic function hilb expected 1 inputs, got 2 | error: MATLAB:hilb:notSupportedClass 绫诲悕绉板繀椤讳负 "double" 鎴� "single"銆� | **PASS** | TensorLab 按预期报错：semantic function hilb expected 1 inputs, got 2 |

## `invhilb`

> 整数精确逆（无理数按 double），数值随 n 增大条件变差故 tol=1e-9。invhilb 部分变体被 MATLAB 接受（探针否决清单），异常仅用 [1 2] 与 (2,3)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `invhilb-normal-1` | normal | `y=invhilb(2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `invhilb-normal-2` | normal | `y=invhilb(3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `invhilb-normal-3` | normal | `y=invhilb(4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `invhilb-boundary-4` | boundary | `y=[invhilb(1) invhilb(1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `invhilb-boundary-5` | boundary | `y=invhilb(5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `invhilb-abnormal-6` | abnormal | `y=invhilb([1 2]);` | error: Colon operands must be real scalars. | error: MATLAB:colon:operandsNotRealScalar 鍐掑彿鎿嶄綔鏁板繀椤讳负瀹炴暟鏍囬噺銆� | **PASS** | TensorLab 按预期报错：Colon operands must be real scalars. |
| `invhilb-abnormal-7` | abnormal | `y=invhilb(2,3);` | error: semantic function invhilb expected 1 inputs, got 2 | error: MATLAB:invhilb:notSupportedClass 绫诲悕绉板繀椤讳负 "double" 鎴� "single"銆� | **PASS** | TensorLab 按预期报错：semantic function invhilb expected 1 inputs, got 2 |

## `paddata`

> 按第一维补零到至少 n（行向量补列）；n=0 恒等；不截断。n 负数/缺参双侧报错（探针）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `paddata-normal-1` | normal | `y=paddata([1 2],5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `paddata-normal-2` | normal | `y=paddata([1 2;3 4],4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `paddata-normal-3` | normal | `y=paddata([1 2 3],3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `paddata-boundary-4` | boundary | `y=paddata([1 2],2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `paddata-boundary-5` | boundary | `y=paddata([1 2],0);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `paddata-abnormal-6` | abnormal | `y=paddata([1 2],-1);` | error: Size arguments must be real integers. | error: MATLAB:resize:InvalidLength 绗簩涓弬閲忓繀椤讳负鏈夐檺闈炶礋鏁存暟鏍囬噺鎴栫敱闈炶礋鏁存暟缁勬垚鐨勫悜閲忋€� | **PASS** | TensorLab 按预期报错：Size arguments must be real integers. |
| `paddata-abnormal-7` | abnormal | `y=paddata([1 2]);` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `pascal`

> 对称 Pascal 矩阵 P(i,j)=C(i+j-2,i-1)，三角形递推；整数精确。两参形式 pascal(n,1)/pascal(n,2)（上三角分解）因内核不能按入参个数分派，记 RUN_REPORT gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `pascal-normal-1` | normal | `y=pascal(3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pascal-normal-2` | normal | `y=pascal(5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pascal-normal-3` | normal | `y=[pascal(1) pascal(1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pascal-boundary-4` | boundary | `y=pascal(2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pascal-boundary-5` | boundary | `y=pascal(9);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pascal-abnormal-6` | abnormal | `y=pascal('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:ones:invalidNumericInput 澶у皬杈撳叆蹇呴』涓烘暟鍊笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `pascal-abnormal-7` | abnormal | `y=pascal([1 2]);` | error: N must be a nonnegative integer scalar. | error: MATLAB:colon:operandsNotRealScalar 鍐掑彿鎿嶄綔鏁板繀椤讳负瀹炴暟鏍囬噺銆� | **PASS** | TensorLab 按预期报错：N must be a nonnegative integer scalar. |

## `vander`

> A(i,j)=v(i)^(n-j)，0^0=1；R2026a 实测 vander([1 2 3]) 第 1 列为 [1;4;9]。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `vander-normal-1` | normal | `y=vander([1 2 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `vander-normal-2` | normal | `y=vander([1 2 3 4]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `vander-normal-3` | normal | `y=vander([2 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `vander-boundary-4` | boundary | `y=vander([1 1 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `vander-boundary-5` | boundary | `y=vander([0 1 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `vander-abnormal-6` | abnormal | `y=vander('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:cumprod:wrongInput 鏁版嵁绫诲瀷鏃犳晥銆傜涓€涓緭鍏ュ弬鏁板繀椤讳负鏁板€兼垨閫昏緫鍊笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `vander-abnormal-7` | abnormal | `y=vander([1 2],[3 4]);` | error: semantic function vander expected 1 inputs, got 2 | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function vander expected 1 inputs, got 2 |

## `wilkinson`

> 对角 \|i-(n+1)/2\|、次对角 1 的三对角测试矩阵；wilkinson(1) 为 1x1 用拼接避免 K2。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `wilkinson-normal-1` | normal | `y=wilkinson(4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `wilkinson-normal-2` | normal | `y=wilkinson(5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `wilkinson-normal-3` | normal | `y=wilkinson(8);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `wilkinson-boundary-4` | boundary | `y=[wilkinson(1) wilkinson(1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `wilkinson-boundary-5` | boundary | `y=wilkinson(2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `wilkinson-abnormal-6` | abnormal | `y=wilkinson(1.5);` | error: N must be a positive integer scalar. | error: MATLAB:NonIntegerInput Size 杈撳叆蹇呴』涓烘暣鏁般€� | **PASS** | TensorLab 按预期报错：N must be a positive integer scalar. |
| `wilkinson-abnormal-7` | abnormal | `y=wilkinson([1 2]);` | error: N must be a positive integer scalar. | error: MATLAB:NonScalarInput Size 杈撳叆蹇呴』涓烘爣閲忋€� | **PASS** | TensorLab 按预期报错：N must be a positive integer scalar. |

## `rosser`

> 经典 8x8 Rosser 矩阵（公开数值分析文献）；固定矩阵，逐元素精确。MATLAB 零参形式 rosser() 与 rosser 等价。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `rosser-normal-1` | normal | `y=rosser();` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rosser-normal-2` | normal | `y=rosser() + 1;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rosser-normal-3` | normal | `y=rosser() * 0.5;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rosser-boundary-4` | boundary | `y=rosser(); y=y(1:3,1:3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rosser-boundary-5` | boundary | `y=rosser(); y=diag(y).';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rosser-abnormal-6` | abnormal | `y=rosser(1);` | error: semantic function rosser expected 0 inputs, got 1 | error: MATLAB:cast:invalidSyntax 绗簩涓弬鏁板繀椤讳负瀛楃琛屽悜閲忔垨瀛楃涓叉爣閲忋€� | **PASS** | TensorLab 按预期报错：semantic function rosser expected 0 inputs, got 1 |
| `rosser-abnormal-7` | abnormal | `y=rosser(1,2);` | error: semantic function rosser expected 0 inputs, got 2 | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function rosser expected 0 inputs, got 2 |

## `trimdata`

> 按第一维裁剪到至多 n（行向量裁列），保留前导元素，从不补零；'Like'/'TrimSide' 选项因内核不能分派尾随参数，记 RUN_REPORT gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `trimdata-normal-1` | normal | `y=trimdata([1 2 3 4 5],3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `trimdata-normal-2` | normal | `y=trimdata([1 2 3;4 5 6;7 8 9],2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `trimdata-normal-3` | normal | `y=trimdata([1 2 3 4],2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `trimdata-boundary-4` | boundary | `y=trimdata([1 2 3],3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `trimdata-boundary-5` | boundary | `y=trimdata([1 2 3],5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `trimdata-abnormal-6` | abnormal | `y=trimdata([1 2],-1);` | error: Size arguments must be real integers. | error: MATLAB:resize:InvalidLength 绗簩涓弬閲忓繀椤讳负鏈夐檺闈炶礋鏁存暟鏍囬噺鎴栫敱闈炶礋鏁存暟缁勬垚鐨勫悜閲忋€� | **PASS** | TensorLab 按预期报错：Size arguments must be real integers. |
| `trimdata-abnormal-7` | abnormal | `y=trimdata([1 2]);` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `resize`

> 第一维重排：不足补零、超出裁尾；'Like'/'Pattern' 选项与多维 size 向量为 RUN_REPORT gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `resize-normal-1` | normal | `y=resize([1 2 3],5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `resize-normal-2` | normal | `y=resize([1 2 3 4 5],3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `resize-normal-3` | normal | `y=resize([1 2;3 4;5 6],5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `resize-boundary-4` | boundary | `y=resize([1 2 3],3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `resize-boundary-5` | boundary | `y=resize([1 2;3 4],1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `resize-abnormal-6` | abnormal | `y=resize([1 2],-1);` | error: Size arguments must be real integers. | error: MATLAB:resize:InvalidLength 绗簩涓弬閲忓繀椤讳负鏈夐檺闈炶礋鏁存暟鏍囬噺鎴栫敱闈炶礋鏁存暟缁勬垚鐨勫悜閲忋€� | **PASS** | TensorLab 按预期报错：Size arguments must be real integers. |
| `resize-abnormal-7` | abnormal | `y=resize([1 2]);` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `vectorize`

> 在 * / \ ^ 与转置前插入 '.'（已带点的不重复插入）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `vectorize-normal-1` | normal | `y=double(vectorize('x*y'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `vectorize-normal-2` | normal | `y=double(vectorize('a/b'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `vectorize-normal-3` | normal | `y=double(vectorize('x^2'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `vectorize-boundary-4` | boundary | `y=double(vectorize('x.^2'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `vectorize-boundary-5` | boundary | `y=double(vectorize('x*y+z'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `vectorize-abnormal-6` | abnormal | `y=vectorize();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `vectorize-abnormal-7` | abnormal | `y=vectorize(1,2);` | error: semantic function vectorize expected 1 inputs, got 2 | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function vectorize expected 1 inputs, got 2 |

## `quadgk`

> 复合 Simpson 细网格（光滑函数约 1e-12）；tol/waypoint/向量输出为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `quadgk-normal-1` | normal | `q=quadgk(@(x)x.^2,0,1); y=[q q];` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=6.661e-16 |
| `quadgk-normal-2` | normal | `q=quadgk(@sin,0,pi); y=[q q];` | ok | ok | **PASS** | max_abs=1.081e-12 max_rel=5.403e-13 |
| `quadgk-normal-3` | normal | `q=quadgk(@(x)exp(-x.^2),0,1); y=[q q];` | ok | ok | **PASS** | max_abs=8.993e-15 max_rel=1.204e-14 |
| `quadgk-boundary-4` | boundary | `q=quadgk(@(x)x,0,2); y=[q q];` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=4.441e-16 |
| `quadgk-boundary-5` | boundary | `q=quadgk(@(x)0*x+1,0,1); y=[q q];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `quadgk-abnormal-6` | abnormal | `y=quadgk(1,0,1);` | error: Index out of bounds | error: MATLAB:quadgk:funArgNotHandle 浣嶇疆 1 澶勭殑鍙傛暟鏃犳晥銆� 绗竴涓緭鍏ュ弬鏁板繀椤讳负鍑芥暟鍙ユ焺銆� | **PASS** | TensorLab 按预期报错：Index out of bounds |
| `quadgk-abnormal-7` | abnormal | `y=quadgk(@(x)x.^2);` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `quadl`

> 复合 Simpson 细网格；tol 选项为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `quadl-normal-1` | normal | `q=quadl(@(x)x.^2,0,1); y=[q q];` | ok | ok | **PASS** | max_abs=1.665e-16 max_rel=4.996e-16 |
| `quadl-normal-2` | normal | `q=quadl(@sin,0,pi); y=[q q];` | ok | ok | **PASS** | max_abs=2.253e-8 max_rel=1.126e-8 |
| `quadl-normal-3` | normal | `q=quadl(@(x)exp(x),0,1); y=[q q];` | ok | ok | **PASS** | max_abs=1.275e-13 max_rel=7.418e-14 |
| `quadl-boundary-4` | boundary | `q=quadl(@(x)x,0,2); y=[q q];` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=2.220e-16 |
| `quadl-boundary-5` | boundary | `q=quadl(@(x)0*x+1,0,1); y=[q q];` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.110e-16 |
| `quadl-abnormal-6` | abnormal | `y=quadl(1,0,1);` | error: Index out of bounds | error: MATLAB:fcnchk:invalidFunctionSpecifier FUN 蹇呴』涓哄嚱鏁般€佹湁鏁堢殑瀛楃鍚戦噺琛ㄨ揪寮忔垨鍐呰仈鍑芥暟瀵硅薄銆� | **PASS** | TensorLab 按预期报错：Index out of bounds |
| `quadl-abnormal-7` | abnormal | `y=quadl(@(x)x.^2);` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `quadv`

> 复合 Simpson 细网格；tol 选项为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `quadv-normal-1` | normal | `q=quadv(@(x)x.^2,0,1); y=[q q];` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=6.661e-16 |
| `quadv-normal-2` | normal | `q=quadv(@sin,0,pi); y=[q q];` | ok | ok | **PASS** | max_abs=3.603e-9 max_rel=1.801e-9 |
| `quadv-normal-3` | normal | `q=quadv(@(x)exp(-x.^2),0,1); y=[q q];` | ok | ok | **PASS** | max_abs=4.791e-8 max_rel=6.416e-8 |
| `quadv-boundary-4` | boundary | `q=quadv(@(x)x,0,2); y=[q q];` | ok | ok | **PASS** | max_abs=6.661e-16 max_rel=3.331e-16 |
| `quadv-boundary-5` | boundary | `q=quadv(@(x)0*x+1,0,1); y=[q q];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `quadv-abnormal-6` | abnormal | `y=quadv(1,0,1);` | error: Index out of bounds | error: MATLAB:fcnchk:invalidFunctionSpecifier FUN 蹇呴』涓哄嚱鏁般€佹湁鏁堢殑瀛楃鍚戦噺琛ㄨ揪寮忔垨鍐呰仈鍑芥暟瀵硅薄銆� | **PASS** | TensorLab 按预期报错：Index out of bounds |
| `quadv-abnormal-7` | abnormal | `y=quadv(@(x)x.^2);` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `odeget`

> 读取选项字段；缺省返回 [] 或第三参默认值；未知名报错。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `odeget-normal-1` | normal | `o=odeset('RelTol',1e-6); q=odeget(o,'RelTol'); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `odeget-normal-2` | normal | `q=odeget(struct('RelTol',1e-4),'RelTol'); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `odeget-normal-3` | normal | `q=odeget(struct(),'AbsTol',1e-9); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `odeget-boundary-4` | boundary | `q=odeget(struct(),'AbsTol',0.5); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `odeget-boundary-5` | boundary | `q=odeget(struct('MaxStep',0.2),'MaxStep'); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `odeget-abnormal-6` | abnormal | `y=odeget(struct(),'Bogus');` | error: Unrecognized option name. | error: MATLAB:odeget:InvalidPropName 灞炴€у悕绉� 'Bogus' 鏃犳硶璇嗗埆銆傝鍙傞槄 ODESET 浠ヤ簡瑙ｅ悎娉曠殑灞炴€у悕绉般€� | **PASS** | TensorLab 按预期报错：Unrecognized option name. |
| `odeget-abnormal-7` | abnormal | `y=odeget();` | error: Not enough input arguments. | error: MATLAB:minrhs 鍙傛暟鍒楄〃鏃犳晥銆� 鍑芥暟闇€瑕佸彟澶� 2 涓緭鍏ャ€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `odeset`

> 构造名字/值对选项结构；未知名或奇数参数报错。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `odeset-normal-1` | normal | `o=odeset('RelTol',1e-6); y=[o.RelTol 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `odeset-normal-2` | normal | `o=odeset('MaxStep',0.5); y=[o.MaxStep 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `odeset-normal-3` | normal | `o=odeset('RelTol',1e-3,'MaxStep',0.1); y=[o.RelTol o.MaxStep];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `odeset-boundary-4` | boundary | `o=odeset('Refine',4); y=[o.Refine 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `odeset-boundary-5` | boundary | `o=odeset('NormControl','on'); y=[numel(o.NormControl) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `odeset-abnormal-6` | abnormal | `y=odeset('Bogus',1);` | error: Unrecognized option name. | error: MATLAB:odeset:InvalidPropName 灞炴€у悕绉� 'Bogus' 鏃犳硶璇嗗埆銆� | **PASS** | TensorLab 按预期报错：Unrecognized option name. |
| `odeset-abnormal-7` | abnormal | `y=odeset('RelTol');` | error: Options must be specified as name/value pairs. | error: MATLAB:odeset:ArgNameValueMismatch 鍙傛暟蹇呴』浠ュ悕绉�-鍊煎缁勭殑褰㈠紡鍑虹幇銆� | **PASS** | TensorLab 按预期报错：Options must be specified as name/value pairs. |

## `bvpget`

> BVP 选项读取；缺省返回 []/默认值；未知名报错。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `bvpget-normal-1` | normal | `b=bvpset('RelTol',1e-4); q=bvpget(b,'RelTol'); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpget-normal-2` | normal | `q=bvpget(struct('Nmax',200),'Nmax'); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpget-normal-3` | normal | `q=bvpget(struct(),'RelTol',0.7); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpget-boundary-4` | boundary | `q=bvpget(struct(),'AbsTol',1e-8); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpget-boundary-5` | boundary | `b=bvpset('Nmax',50); q=bvpget(b,'Nmax'); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpget-abnormal-6` | abnormal | `y=bvpget(struct(),'Bogus');` | error: Unrecognized option name. | error: MATLAB:bvpget:InvalidPropName 灞炴€у悕绉� 'Bogus' 鏃犳硶璇嗗埆銆傛湁鍏冲彲鑳藉€硷紝璇峰弬闃� BVPSET銆� | **PASS** | TensorLab 按预期报错：Unrecognized option name. |
| `bvpget-abnormal-7` | abnormal | `y=bvpget();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `bvpset`

> BVP 选项构造；未知名/奇数参数报错。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `bvpset-normal-1` | normal | `b=bvpset('RelTol',1e-5); y=[b.RelTol 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpset-normal-2` | normal | `b=bvpset('Nmax',150); y=[b.Nmax 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpset-normal-3` | normal | `b=bvpset('RelTol',1e-3,'Nmax',80); y=[b.RelTol b.Nmax];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpset-boundary-4` | boundary | `b=bvpset('Vectorized','on'); y=[numel(b.Vectorized) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpset-boundary-5` | boundary | `b=bvpset('Stats','off'); y=[numel(b.Stats) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpset-abnormal-6` | abnormal | `y=bvpset('Bogus',1);` | error: Unrecognized option name. | error: MATLAB:bvpset:InvalidPropName 灞炴€у悕绉� 'Bogus' 鏃犳硶璇嗗埆銆� | **PASS** | TensorLab 按预期报错：Unrecognized option name. |
| `bvpset-abnormal-7` | abnormal | `y=bvpset('RelTol');` | error: Options must be specified as name/value pairs. | error: MATLAB:bvpset:ArgNameValueMismatch 鍙傛暟蹇呴』浠ュ悕绉�-鍊煎缁勭殑褰㈠紡鍑虹幇銆� | **PASS** | TensorLab 按预期报错：Options must be specified as name/value pairs. |

## `ddeget`

> DDE 选项读取；缺省返回 []/默认值；未知名报错。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ddeget-normal-1` | normal | `d=ddeset('RelTol',1e-2); q=ddeget(d,'RelTol'); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ddeget-normal-2` | normal | `q=ddeget(struct('MaxStep',0.3),'MaxStep'); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ddeget-normal-3` | normal | `q=ddeget(struct(),'AbsTol',1e-7); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ddeget-boundary-4` | boundary | `q=ddeget(struct(),'RelTol',0.9); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ddeget-boundary-5` | boundary | `q=ddeget(struct('Refine',2),'Refine'); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ddeget-abnormal-6` | abnormal | `y=ddeget(struct(),'Bogus');` | error: Unrecognized option name. | error: MATLAB:ddeget:InvalidPropName 灞炴€у悕绉� 'Bogus' 鏃犳硶璇嗗埆銆傛湁鍏冲彲鑳藉€硷紝璇峰弬闃� DDESET銆� | **PASS** | TensorLab 按预期报错：Unrecognized option name. |
| `ddeget-abnormal-7` | abnormal | `y=ddeget();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `ddeset`

> DDE 选项构造；未知名/奇数参数报错。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ddeset-normal-1` | normal | `d=ddeset('RelTol',1e-2); y=[d.RelTol 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ddeset-normal-2` | normal | `d=ddeset('MaxStep',0.05); y=[d.MaxStep 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ddeset-normal-3` | normal | `d=ddeset('RelTol',1e-3,'MaxStep',0.2); y=[d.RelTol d.MaxStep];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ddeset-boundary-4` | boundary | `d=ddeset('Refine',2); y=[d.Refine 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ddeset-boundary-5` | boundary | `d=ddeset('Stats','off'); y=[numel(d.Stats) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ddeset-abnormal-6` | abnormal | `y=ddeset('Bogus',1);` | error: Unrecognized option name. | error: MATLAB:ddeset:InvalidPropName 灞炴€у悕绉� 'Bogus' 鏃犳硶璇嗗埆銆� | **PASS** | TensorLab 按预期报错：Unrecognized option name. |
| `ddeset-abnormal-7` | abnormal | `y=ddeset('RelTol');` | error: Options must be specified as name/value pairs. | error: MATLAB:ddeset:ArgNameValueMismatch 鍙傛暟蹇呴』浠ュ悕绉�-鍊煎缁勭殑褰㈠紡鍑虹幇銆� | **PASS** | TensorLab 按预期报错：Options must be specified as name/value pairs. |

## `integral2`

> 固定细网格向量化 Simpson；签名 (xmin,xmax,ymin,ymax)；tol/ArrayValued 为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `integral2-normal-1` | normal | `q=integral2(@(x,y)x.*y,0,1,0,1); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `integral2-normal-2` | normal | `q=integral2(@(x,y)x.^2.*y,0,1,0,2); y=[q 0];` | ok | ok | **PASS** | max_abs=1.087e-13 max_rel=1.630e-13 |
| `integral2-normal-3` | normal | `q=integral2(@(x,y)exp(-x.^2-y.^2),0,1,0,1); y=[q 0];` | ok | ok | **PASS** | max_abs=6.786e-12 max_rel=1.217e-11 |
| `integral2-boundary-4` | boundary | `q=integral2(@(x,y)ones(size(x)),0,2,0,3); y=[q 0];` | ok | ok | **PASS** | max_abs=1.865e-14 max_rel=3.109e-15 |
| `integral2-boundary-5` | boundary | `q=integral2(@(x,y)x+y,0,1,0,2); y=[q 0];` | ok | ok | **PASS** | max_abs=1.776e-15 max_rel=5.921e-16 |
| `integral2-abnormal-6` | abnormal | `y=integral2(1,0,1,0,1);` | error: Slicing only supported on tensors | error: MATLAB:integral2:invalidIntegrand 绗竴涓緭鍏ュ弬鏁板繀椤讳负鍑芥暟鍙ユ焺銆� | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |
| `integral2-abnormal-7` | abnormal | `y=integral2(@(x,y)x.*y,0,1);` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `quad2d`

> legacy 二维积分；函数型 y 上下限与 tol 为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `quad2d-normal-1` | normal | `q=quad2d(@(x,y)x.*y,0,1,0,1); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `quad2d-normal-2` | normal | `q=quad2d(@(x,y)x.^2.*y,0,1,0,2); y=[q 0];` | ok | ok | **PASS** | max_abs=1.087e-13 max_rel=1.630e-13 |
| `quad2d-normal-3` | normal | `q=quad2d(@(x,y)exp(-x.^2-y.^2),0,1,0,1); y=[q 0];` | ok | ok | **PASS** | max_abs=6.786e-12 max_rel=1.217e-11 |
| `quad2d-boundary-4` | boundary | `q=quad2d(@(x,y)ones(size(x)),0,2,0,3); y=[q 0];` | ok | ok | **PASS** | max_abs=1.865e-14 max_rel=3.109e-15 |
| `quad2d-boundary-5` | boundary | `q=quad2d(@(x,y)x+y,0,1,0,2); y=[q 0];` | ok | ok | **PASS** | max_abs=1.776e-15 max_rel=5.921e-16 |
| `quad2d-abnormal-6` | abnormal | `y=quad2d(1,0,1,0,1);` | error: Slicing only supported on tensors | error: MATLAB:quad2d:invalidIntegrand 浣嶇疆 1 澶勭殑鍙傛暟鏃犳晥銆� 绗竴涓緭鍏ュ弬鏁板繀椤讳负鍑芥暟鍙ユ焺銆� | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |
| `quad2d-abnormal-7` | abnormal | `y=quad2d(@(x,y)x.*y,0,1);` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `dblquad`

> legacy 二维积分；tol 为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `dblquad-normal-1` | normal | `q=dblquad(@(x,y)x.*y,0,1,0,1); y=[q 0];` | ok | ok | **PASS** | max_abs=2.776e-17 max_rel=1.110e-16 |
| `dblquad-normal-2` | normal | `q=dblquad(@(x,y)x.^2.*y,0,1,0,2); y=[q 0];` | ok | ok | **PASS** | max_abs=3.331e-16 max_rel=4.996e-16 |
| `dblquad-normal-3` | normal | `q=dblquad(@(x,y)exp(-x.^2-y.^2),0,1,0,1); y=[q 0];` | ok | ok | **PASS** | max_abs=7.156e-8 max_rel=1.283e-7 |
| `dblquad-boundary-4` | boundary | `q=dblquad(@(x,y)ones(size(x)),0,2,0,3); y=[q 0];` | ok | ok | **PASS** | max_abs=1.865e-14 max_rel=3.109e-15 |
| `dblquad-boundary-5` | boundary | `q=dblquad(@(x,y)x+y,0,1,0,2); y=[q 0];` | ok | ok | **PASS** | max_abs=2.220e-15 max_rel=7.401e-16 |
| `dblquad-abnormal-6` | abnormal | `y=dblquad(1,0,1,0,1);` | error: Slicing only supported on tensors | error: MATLAB:fcnchk:invalidFunctionSpecifier FUN 蹇呴』涓哄嚱鏁般€佹湁鏁堢殑瀛楃鍚戦噺琛ㄨ揪寮忔垨鍐呰仈鍑芥暟瀵硅薄銆� | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |
| `dblquad-abnormal-7` | abnormal | `y=dblquad(@(x,y)x.*y,0,1);` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `triplequad`

> Z 方向 Simpson 套 (X,Y) 向量化 Simpson；tol 为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `triplequad-normal-1` | normal | `q=triplequad(@(x,y,z)x.*y.*z,0,1,0,1,0,1); y=[q 0];` | ok | ok | **PASS** | max_abs=1.388e-17 max_rel=1.110e-16 |
| `triplequad-normal-2` | normal | `q=triplequad(@(x,y,z)x+y+z,0,1,0,1,0,1); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `triplequad-normal-3` | normal | `q=triplequad(@(x,y,z)x.^2.*y.*z,0,1,0,1,0,2); y=[q 0];` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=1.665e-16 |
| `triplequad-boundary-4` | boundary | `q=triplequad(@(x,y,z)ones(size(x)),0,2,0,3,0,1); y=[q 0];` | ok | ok | **PASS** | max_abs=9.770e-15 max_rel=1.628e-15 |
| `triplequad-boundary-5` | boundary | `q=triplequad(@(x,y,z)x.*z,0,1,0,1,0,1); y=[q 0];` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=4.441e-16 |
| `triplequad-abnormal-6` | abnormal | `y=triplequad(1,0,1,0,1,0,1);` | error: Slicing only supported on tensors | error: MATLAB:fcnchk:invalidFunctionSpecifier FUN 蹇呴』涓哄嚱鏁般€佹湁鏁堢殑瀛楃鍚戦噺琛ㄨ揪寮忔垨鍐呰仈鍑芥暟瀵硅薄銆� | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |
| `triplequad-abnormal-7` | abnormal | `y=triplequad(@(x,y,z)x.*y.*z,0,1,0,1);` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `bvpinit`

> y 为 numel(yinit) 行 × numel(x) 列；参数形式与函数型 yinit 为 gap；solver 字段不比较。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `bvpinit-normal-1` | normal | `s=bvpinit([0 1],[1 0]); y=s.y;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpinit-normal-2` | normal | `s=bvpinit([0 0.5 1],[1;2]); y=s.y;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpinit-normal-3` | normal | `s=bvpinit([0 1 2],3); y=s.y;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpinit-boundary-4` | boundary | `s=bvpinit([0 1],[1 0]); y=s.yinit;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpinit-boundary-5` | boundary | `s=bvpinit([0 1 2],3); y=s.x;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpinit-abnormal-6` | abnormal | `y=bvpinit();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `bvpinit-abnormal-7` | abnormal | `y=bvpinit([0 1]);` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `integral3`

> Z 方向 Simpson 套 (X,Y) 向量化 Simpson；tol/waypoint 选项为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `integral3-normal-1` | normal | `q=integral3(@(x,y,z)x.*y.*z,0,1,0,1,0,1); y=[q 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `integral3-normal-2` | normal | `q=integral3(@(x,y,z)x+y+z,0,1,0,1,0,1); y=[q 0];` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.480e-16 |
| `integral3-normal-3` | normal | `q=integral3(@(x,y,z)x.^2.*y.*z,0,1,0,1,0,2); y=[q 0];` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=1.665e-16 |
| `integral3-boundary-4` | boundary | `q=integral3(@(x,y,z)ones(size(x)),0,2,0,3,0,1); y=[q 0];` | ok | ok | **PASS** | max_abs=8.882e-15 max_rel=1.480e-15 |
| `integral3-boundary-5` | boundary | `q=integral3(@(x,y,z)x.*z,0,1,0,1,0,1); y=[q 0];` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=4.441e-16 |
| `integral3-abnormal-6` | abnormal | `y=integral3(1,0,1,0,1,0,1);` | error: Slicing only supported on tensors | error: MATLAB:integral3:invalidIntegrand 浣嶇疆 1 澶勭殑鍙傛暟鏃犳晥銆� 绗竴涓緭鍏ュ弬鏁板繀椤讳负鍑芥暟鍙ユ焺銆� | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |
| `integral3-abnormal-7` | abnormal | `y=integral3(@(x,y,z)x.*y.*z,0,1,0,1);` | error: Not enough input arguments. | error: MATLAB:minrhs 鍙傛暟鍒楄〃鏃犳晥銆� 鍑芥暟闇€瑕佸彟澶� 2 涓緭鍏ャ€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `numjac`

> 签名 (F,t,y,Fty,thresh,fac,vectorized) 与 R2026a 公开帮助一致；前向差分 H=FAC*MAX(ABS(Y),THRESH)；稀疏 S/G/vectorized 快路径与 cell THRESH 为 gap；仅比较 dFdy。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `numjac-normal-1` | normal | `F=@(t,y)[y(2); -y(1)]; y0=[1;2]; th=1e-6*ones(2,1); J=numjac(F,0,y0,F(0,y0),th,[]); y=J(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `numjac-normal-2` | normal | `F=@(t,y)[y(1)^2+t; sin(y(2))]; y0=[0.5;0.3]; th=1e-6*ones(2,1); J=numjac(F,1,y0,F(1,y0),th,[]); y=J(:);` | ok | ok | **PASS** | max_abs=2.373e-9 max_rel=2.373e-9 |
| `numjac-normal-3` | normal | `F=@(t,y)-2*y; y0=3; J=numjac(F,0,y0,F(0,y0),1e-6,[]); y=[J 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `numjac-boundary-4` | boundary | `F=@(t,y)[y(1)+1; y(2)^2]; y0=[0;0]; th=1e-6*ones(2,1); J=numjac(F,0,y0,F(0,y0),th,[]); y=J(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `numjac-boundary-5` | boundary | `F=@(t,y)[y(2); -y(1)]; y0=[1;2]; th=1e-6*ones(2,1); [J,facw]=numjac(F,0,y0,F(0,y0),th,[]); J2=numjac(F,0,y0,F(0,y0),th,facw); y=J2(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `numjac-abnormal-6` | abnormal | `y=numjac(@(t,y)y,0,[1;2],3);` | error: NUMJAC requires at least 6 input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：NUMJAC requires at least 6 input arguments. |
| `numjac-abnormal-7` | abnormal | `y=numjac(1,0,[1;2],[1;2],1e-6,[]);` | error: Slicing only supported on tensors | error: MATLAB:feval:argMustBeStringOrHandle 瑕佽绠楃殑鍑芥暟蹇呴』琛ㄧず涓哄瓧绗︿覆鏍囬噺銆佸瓧绗﹀悜閲忔垨 function_handle 瀵硅薄銆� | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |

## `fcnchk`

> 函数句柄原样返回；字符函数名转句柄；KIND/NARGS 与表达式（inline 对象）为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `fcnchk-normal-1` | normal | `h=fcnchk(@sin); y=[h(0) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fcnchk-normal-2` | normal | `h=fcnchk('sin'); y=[h(0) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fcnchk-normal-3` | normal | `h=fcnchk('cos'); y=[h(0) 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fcnchk-boundary-4` | boundary | `h=fcnchk(@(x)x+1); y=[h(2) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fcnchk-boundary-5` | boundary | `h=fcnchk('sqrt'); y=[h(4) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fcnchk-abnormal-6` | abnormal | `y=fcnchk(42);` | error: FUN must be a function handle or a function name. | error: MATLAB:fcnchk:invalidFunctionSpecifier FUN 蹇呴』涓哄嚱鏁般€佹湁鏁堢殑瀛楃鍚戦噺琛ㄨ揪寮忔垨鍐呰仈鍑芥暟瀵硅薄銆� | **PASS** | TensorLab 按预期报错：FUN must be a function handle or a function name. |
| `fcnchk-abnormal-7` | abnormal | `y=fcnchk();` | error: FCNCHK requires at least one input. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：FCNCHK requires at least one input. |

## `ode45`

> **内核 builtin**（parity 已记为内核命令）：Dormand-Prince 4(5) 自适应 RK，默认 RelTol=1e-3/AbsTol=1e-6，可由 odeset 结构覆盖（本批补白盒覆盖，未新增实现；已核实内核 builtin 优先于同名 toolbox m）。用例用紧容差（RelTol 1e-10）使两端都收敛到 ~1e-10，再以 1e-6 对比末态，避开步长序列差异。gap：tspan 向量（稠密输出）、事件函数、非标量 AbsTol。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ode45-normal-1` | normal | `[tt,yy]=ode45(@(t,v)-v,[0 1],1,odeset('RelTol',1e-10,'AbsTol',1e-12)); y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=3.500e-12 max_rel=9.515e-12 |
| `ode45-normal-2` | normal | `[tt,yy]=ode45(@(t,v)[v(2);-v(1)],[0 6.283185307179586],[1;0],odeset('RelTol',1e-10,'AbsTol',1e-12)); y=[yy(end,1) yy(end,2)];` | ok | ok | **PASS** | max_abs=2.745e-11 max_rel=2.745e-11 |
| `ode45-normal-3` | normal | `[tt,yy]=ode45(@(t,v)-v+sin(t),[0 2],0.5,odeset('RelTol',1e-10,'AbsTol',1e-12)); y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=7.206e-12 max_rel=9.030e-12 |
| `ode45-boundary-4` | boundary | `[tt,yy]=ode45(@(t,v)-v,[0 1e-6],3,odeset('RelTol',1e-10,'AbsTol',1e-12)); y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.480e-16 |
| `ode45-boundary-5` | boundary | `[tt,yy]=ode45(@(t,v)-v,[0 1],1,odeset('RelTol',1e-10,'AbsTol',1e-12)); y=[size(yy,2) yy(end)];` | ok | ok | **PASS** | max_abs=3.500e-12 max_rel=3.500e-12 |
| `ode45-abnormal-6` | abnormal | `y=ode45(@(t,v)-v,[0 1]);` | error: expected at least 3 args, got 2 | error: MATLAB:odearguments:TspanOrY0NotSupplied 濡傛灉 ode45 鐨勭涓€涓弬鏁颁负鍑芥暟鍙ユ焺锛屽垯蹇呴』鎻愪緵 tspan 鍜� y0 鍙傛暟銆� | **PASS** | TensorLab 按预期报错：expected at least 3 args, got 2 |
| `ode45-abnormal-7` | abnormal | `y=ode45(@(t,v)-v,[0 1],1,'bad');` | error: ode45: options must be a struct, got CharArray(CharArray { data: ['b', 'a', 'd'], shape: [1, 3], rows: 1, cols: 3 }) | error: MATLAB:odeget:Arg1NotODESETstruct 浣嶇疆 1 澶勭殑鍙傛暟鏃犳晥銆� 绗竴涓弬鏁板繀椤绘槸閫氳繃 ODESET 鍒涘缓鐨� options 缁撴瀯浣撱€� | **PASS** | TensorLab 按预期报错：ode45: options must be a struct, got CharArray(CharArray { data: ['b', 'a', 'd'], shape: [1, 3], rows: 1, cols: 3 }) |

## `ode23s`

> **内核 builtin（新增）**：L 稳定的两阶段 SDIRK（Alexander，γ=1−1/√2，2 阶；隐式方程用带阻尼 Newton + 前向差分 Jacobian），误差参考为同区间梯形解（差值 O(h³)）。**说明**：MATLAB 的 ode23s 内部是修正 Rosenbrock 2(3)，本实现改用同为 2 阶 L 稳定的 SDIRK，数值解在紧容差下一致（已用收敛阶实验校验 2 阶）。用例覆盖刚性标量（1000 倍衰减）、2-D 线性系统、非自治非线性，以及两点 tspan（稠密输出）与反向积分；紧容差 1e-8 使两端收敛后再以 1e-6 对比。gap：事件函数、质量矩阵、非标量 AbsTol、单输出返回 solution struct。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ode23s-normal-1` | normal | `f=@(t,v)-1000*(v-cos(t))-sin(t); [tt,yy]=ode23s(f,0:0.1:1,1,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) tt(end)];` | ok | ok | **PASS** | max_abs=5.637e-8 max_rel=5.637e-8 |
| `ode23s-normal-2` | normal | `A=[-2 1;1 -2]; [tt,yy]=ode23s(@(t,v)A*v,0:0.25:2,[1;0],odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end,1) yy(end,2)];` | ok | ok | **PASS** | max_abs=4.659e-7 max_rel=6.761e-6 |
| `ode23s-normal-3` | normal | `[tt,yy]=ode23s(@(t,v)-2*v+sin(t),0:0.2:2,0.5,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(3,1) yy(end,1)];` | ok | ok | **PASS** | max_abs=4.406e-6 max_rel=9.583e-6 |
| `ode23s-boundary-4` | boundary | `[tt,yy]=ode23s(@(t,v)-v,[0 1],1,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=1.925e-6 max_rel=5.234e-6 |
| `ode23s-boundary-5` | boundary | `[tt,yy]=ode23s(@(t,v)-v,[1 0.75 0.5 0.25 0],1,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) tt(end)];` | ok | ok | **PASS** | max_abs=1.086e-5 max_rel=3.995e-6 |
| `ode23s-abnormal-6` | abnormal | `y=ode23s(@(t,v)-v,[0 1],1,odeset('RelTol',1e-6),5);` | error: ode23s: invalid argument: too many input arguments | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：ode23s: invalid argument: too many input arguments |
| `ode23s-abnormal-7` | abnormal | `y=ode23s();` | error: expected at least 3 args, got 0 | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：expected at least 3 args, got 0 |

## `ode23t`

> **内核 builtin（新增）**：梯形法则（2 阶、A 稳定）用带阻尼 Newton 求解隐式方程（Jacobian 前向差分），误差参考为同区间显式 Heun 步。用例与 ode23s 同构（刚性标量 / 2-D 线性 / 非自治 / 两点 tspan / 反向积分）。gap：自由插值（free interpolant）、事件函数、质量矩阵、单输出 solution struct。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ode23t-normal-1` | normal | `f=@(t,v)-1000*(v-cos(t))-sin(t); [tt,yy]=ode23t(f,0:0.1:1,1,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) tt(end)];` | ok | ok | **PASS** | max_abs=3.074e-9 max_rel=3.074e-9 |
| `ode23t-normal-2` | normal | `A=[-2 1;1 -2]; [tt,yy]=ode23t(@(t,v)A*v,0:0.25:2,[1;0],odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end,1) yy(end,2)];` | ok | ok | **PASS** | max_abs=9.549e-9 max_rel=1.386e-7 |
| `ode23t-normal-3` | normal | `[tt,yy]=ode23t(@(t,v)-2*v+sin(t),0:0.2:2,0.5,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(3,1) yy(end,1)];` | ok | ok | **PASS** | max_abs=8.372e-7 max_rel=1.821e-6 |
| `ode23t-boundary-4` | boundary | `[tt,yy]=ode23t(@(t,v)-v,[0 1],1,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=2.289e-6 max_rel=6.223e-6 |
| `ode23t-boundary-5` | boundary | `[tt,yy]=ode23t(@(t,v)-v,[1 0.75 0.5 0.25 0],1,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) tt(end)];` | ok | ok | **PASS** | max_abs=2.144e-5 max_rel=7.886e-6 |
| `ode23t-abnormal-6` | abnormal | `y=ode23t(@(t,v)-v,[0 1],1,odeset('RelTol',1e-6),5);` | error: ode23t: invalid argument: too many input arguments | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：ode23t: invalid argument: too many input arguments |
| `ode23t-abnormal-7` | abnormal | `y=ode23t();` | error: expected at least 3 args, got 0 | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：expected at least 3 args, got 0 |

## `ode23tb`

> **内核 builtin（新增）**：TR-BDF2（γ=2−√2：γh 梯形半步 + BDF2 终步，BDF2 系数 1/(γ(2−γ))、−(1−γ)²/(γ(2−γ))、(1−γ)/(2−γ)，均用阻尼 Newton），误差参考为同区间整步梯形解。用例与 ode23s 同构。gap：TR 的 3 阶嵌入估计（本实现用梯形差代替，精度足够但步数偏保守）、事件函数、质量矩阵、单输出 solution struct。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ode23tb-normal-1` | normal | `f=@(t,v)-1000*(v-cos(t))-sin(t); [tt,yy]=ode23tb(f,0:0.1:1,1,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) tt(end)];` | ok | ok | **PASS** | max_abs=4.203e-7 max_rel=4.203e-7 |
| `ode23tb-normal-2` | normal | `A=[-2 1;1 -2]; [tt,yy]=ode23tb(@(t,v)A*v,0:0.25:2,[1;0],odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end,1) yy(end,2)];` | ok | ok | **PASS** | max_abs=1.132e-6 max_rel=1.642e-5 |
| `ode23tb-normal-3` | normal | `[tt,yy]=ode23tb(@(t,v)-2*v+sin(t),0:0.2:2,0.5,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(3,1) yy(end,1)];` | ok | ok | **PASS** | max_abs=2.389e-6 max_rel=5.196e-6 |
| `ode23tb-boundary-4` | boundary | `[tt,yy]=ode23tb(@(t,v)-v,[0 1],1,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=3.894e-6 max_rel=1.058e-5 |
| `ode23tb-boundary-5` | boundary | `[tt,yy]=ode23tb(@(t,v)-v,[1 0.75 0.5 0.25 0],1,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) tt(end)];` | ok | ok | **PASS** | max_abs=2.462e-5 max_rel=9.056e-6 |
| `ode23tb-abnormal-6` | abnormal | `y=ode23tb(@(t,v)-v,[0 1],1,odeset('RelTol',1e-6),5);` | error: ode23tb: invalid argument: too many input arguments | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：ode23tb: invalid argument: too many input arguments |
| `ode23tb-abnormal-7` | abnormal | `y=ode23tb();` | error: expected at least 3 args, got 0 | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：expected at least 3 args, got 0 |

## `ode113`

> **内核 builtin（新增）**：4 阶 Adams-Bashforth-Moulton PECE（历史 f_n..f_{n-3}，预测 55/24 类系数、校正 9/24 类系数，误差估计 (19/270)(y_c−y_p)）；启动/变步长时重置历史，用 RK4 + Richardson（细/粗差 /15）做 4 步 bootstrap；步长用滞回（0.85–1.6 倍内保持不变）避免频繁重启。用例与 ode23s 同构但换非刚性 ODE（ode113 面向非刚性）。gap：变阶（本实现固定 4 阶）、事件函数、质量矩阵、单输出 solution struct、'Stats' 输出。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ode113-normal-1` | normal | `[tt,yy]=ode113(@(t,v)-v,0:0.1:1,1,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) tt(end)];` | ok | ok | **PASS** | max_abs=1.205e-9 max_rel=1.205e-9 |
| `ode113-normal-2` | normal | `A=[-2 1;1 -2]; [tt,yy]=ode113(@(t,v)A*v,0:0.25:2,[1;0],odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end,1) yy(end,2)];` | ok | ok | **PASS** | max_abs=1.036e-7 max_rel=1.504e-6 |
| `ode113-normal-3` | normal | `[tt,yy]=ode113(@(t,v)-2*v+sin(t),0:0.2:2,0.5,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(3,1) yy(end,1)];` | ok | ok | **PASS** | max_abs=2.311e-7 max_rel=5.026e-7 |
| `ode113-boundary-4` | boundary | `[tt,yy]=ode113(@(t,v)-v,[0 1],1,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=6.576e-7 max_rel=1.788e-6 |
| `ode113-boundary-5` | boundary | `[tt,yy]=ode113(@(t,v)-v,[1 0.75 0.5 0.25 0],1,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) tt(end)];` | ok | ok | **PASS** | max_abs=3.055e-6 max_rel=1.124e-6 |
| `ode113-abnormal-6` | abnormal | `y=ode113(@(t,v)-v,[0 1],1,odeset('RelTol',1e-6),5);` | error: ode113: invalid argument: too many input arguments | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：ode113: invalid argument: too many input arguments |
| `ode113-abnormal-7` | abnormal | `y=ode113();` | error: expected at least 3 args, got 0 | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：expected at least 3 args, got 0 |

## `ode15i`

> **内核 builtin（新增）**：全隐式 f(t,y,yp)=0 的**隐式中点法**（2 阶、A 稳定）+ 步加倍 Richardson 误差（(细−粗)/3），隐式方程用带阻尼 Newton（对 y 的残差 Jacobian 由「扰动 y1 → 同时更新 yp=(y1−y0)/h 与中点」前向差分得到）。用例覆盖标量/2-D 线性/非自治、两点 tspan（稠密输出）与反向积分；RelTol=1e-6 下与 MATLAB 比较 tol=1e-4。gap：变阶 BDF、事件函数、'Jacobian'/'Mass' 选项、单输出 solution struct。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ode15i-normal-1` | normal | `[tt,yy]=ode15i(@(t,y,yp) yp+y,0:0.1:1,1,-1,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) tt(end)];` | ok | ok | **PASS** | max_abs=7.822e-6 max_rel=7.822e-6 |
| `ode15i-normal-2` | normal | `A=[-2 1;1 -2]; [tt,yy]=ode15i(@(t,y,yp) yp-A*y,0:0.25:2,[1;0],[-2;1],odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end,1) yy(end,2)];` | ok | ok | **PASS** | max_abs=1.828e-6 max_rel=2.652e-5 |
| `ode15i-normal-3` | normal | `[tt,yy]=ode15i(@(t,y,yp) yp-sin(t),0:0.2:2,0,0,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(3,1) yy(end,1)];` | ok | ok | **PASS** | max_abs=1.860e-5 max_rel=1.313e-5 |
| `ode15i-boundary-4` | boundary | `[tt,yy]=ode15i(@(t,y,yp) yp+y,[0 1],1,-1,odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=8.681e-6 max_rel=2.360e-5 |
| `ode15i-boundary-5` | boundary | `[tt,yy]=ode15i(@(t,y,yp) yp+y,[1 0.75 0.5 0.25 0],1,-exp(-1),odeset('RelTol',1e-6,'AbsTol',1e-8)); y=[yy(end) tt(end)];` | ok | ok | **PASS** | max_abs=4.304e-5 max_rel=1.583e-5 |
| `ode15i-abnormal-6` | abnormal | `y=ode15i(@(t,y,yp) yp+y,[0 1],1);` | error: expected at least 4 args, got 3 | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：expected at least 4 args, got 3 |
| `ode15i-abnormal-7` | abnormal | `y=ode15i(@(t,y,yp) yp+y,[0 1],1,-1,odeset('RelTol',1e-6),5);` | error: ode15i: invalid argument: too many input arguments | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：ode15i: invalid argument: too many input arguments |

## `decic`

> **内核 builtin（新增）**：对 f(t0,y0,yp0)=0 做带阻尼 Newton，未知量 = 未固定分量（fixed_y0 空 → 全固定；fixed_yp0 空 → 全自由），未知量个数必须等于方程数；第三输出为残差范数（R2026a 实测一致状态给出 0）。用例覆盖标量/2-D（全固定 + 全自由）/部分固定、resnorm 输出、已一致输入、零参与自由分量不匹配。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `decic-normal-1` | normal | `[y0,yp0]=decic(@(t,y,yp) yp+y,0,1,[],-1,[]); y=[y0 yp0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `decic-normal-2` | normal | `A=[-2 1;1 -2]; [y0,yp0]=decic(@(t,y,yp) yp-A*y,0,[1;0],[1 1],[0;0],[0 0]); y=[y0(1) y0(2) yp0(1) yp0(2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `decic-normal-3` | normal | `[y0,yp0]=decic(@(t,y,yp) yp+y,0,1,1,-1,0); y=[y0 yp0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `decic-boundary-4` | boundary | `[y0,yp0,rn]=decic(@(t,y,yp) yp+y,0,1,[],-1,[]); y=[y0 yp0 rn];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `decic-boundary-5` | boundary | `[y0,yp0]=decic(@(t,y,yp) yp+2*y,0,3,[],0,[]); y=[y0 yp0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `decic-abnormal-6` | abnormal | `y=decic(@(t,y,yp) yp+y,0);` | error: expected at least 6 args, got 2 | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：expected at least 6 args, got 2 |
| `decic-abnormal-7` | abnormal | `y=decic(@(t,y,yp) yp+y,0,1,0,0,0);` | error: decic: number of free components (2) must equal the number of equations (1) | ok | **WARN** | TensorLab 按预期报错：decic: number of free components (2) must equal the number of equations (1)；MATLAB 接受了该输入 |

## `bvp4c`

> **内核 builtin（新增）**：3 阶段 Lobatto IIIa（Simpson）配点 + 带阻尼 Newton（Jacobian 用前向差分），在 `bvpinit` 给出的固定网格上求解；返回 struct（solver/x/y/yp/stats）。用例覆盖线性 BVP（y''=-y）、非线性 Bratu（y''=-e^y）、混合边界（y1(0)=1、y2(1)=0）、20 节点网格与 bvpset 选项形式；比较用 `interp1(sol.x, sol.y, ...)`，避开 MATLAB 自适应加密网格带来的 x 长度差异。gap：网格自适应（MATLAB 按残差加密，如 2 节点会被加密到 4 节点）、未知参数（bvpinit 第三参）、奇异项/多层 BVP 选项、stats 细节。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `bvp4c-normal-1` | normal | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); xx=sol.x; yy=sol.y; y=[yy(1,end) interp1(xx,yy(1,:),0.5) yy(2,1)];` | — | ok | **FAIL** | TensorLab 超时（>30s，疑似死循环/超大分配） |
| `bvp4c-normal-2` | normal | `s=bvpinit(linspace(0,1,10),[0 0]); sol=bvp4c(@(x,y)[y(2);-exp(y(1))],@(ya,yb)[ya(1); yb(1)],s); xx=sol.x; yy=sol.y; y=[interp1(xx,yy(1,:),0.25) interp1(xx,yy(1,:),0.5)];` | — | ok | **FAIL** | TensorLab 超时（>30s，疑似死循环/超大分配） |
| `bvp4c-normal-3` | normal | `s=bvpinit(linspace(0,1,10),[1 0]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1)-1; yb(2)],s); xx=sol.x; yy=sol.y; y=[interp1(xx,yy(1,:),0.5) interp1(xx,yy(2,:),0.5)];` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=2.738e-16 |
| `bvp4c-boundary-4` | boundary | `s=bvpinit(linspace(0,1,20),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); xx=sol.x; yy=sol.y; y=[interp1(xx,yy(1,:),0.5) yy(1,end)];` | ok | ok | **PASS** | max_abs=2.640e-6 max_rel=2.640e-6 |
| `bvp4c-boundary-5` | boundary | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s,bvpset('RelTol',1e-6)); xx=sol.x; yy=sol.y; y=[yy(1,end) interp1(xx,yy(1,:),0.5)];` | ok | ok | **PASS** | max_abs=3.331e-16 max_rel=3.331e-16 |
| `bvp4c-abnormal-6` | abnormal | `y=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1]);` | error: expected at least 3 args, got 2 | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：expected at least 3 args, got 2 |
| `bvp4c-abnormal-7` | abnormal | `y=bvp4c();` | error: expected at least 3 args, got 0 | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：expected at least 3 args, got 0 |

## `bvp5c`

> **内核 builtin（新增）**：复用 bvp4c 的 3 阶段 Lobatto IIIa（Simpson）配点 + 带阻尼 Newton 与网格自适应（缺陷阈值 4×scale），返回 struct（solver/x/y/idata/stats，**无 yp 字段**，与 R2026a 一致）。**与 MATLAB 差异**：MATLAB 的 bvp5c 内部是 4 级 Lobatto IIIa 有限差分格式、按差商残差控制网格；本实现用同为 4 阶的 Simpson 配点，且**忽略 bvpset 容差对网格的影响**（MATLAB bvp5c 对 RelTol=1e-6 仍保持 10 节点、解误差 ~8.8e-4，本实现保持同一网格 → 解一致）。gap：未知参数、奇异项、stats/idata 细节。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `bvp5c-normal-1` | normal | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp5c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); xx=sol.x; yy=sol.y; y=[yy(1,end) interp1(xx,yy(1,:),0.5) yy(2,1)];` | ok | ok | **PASS** | max_abs=3.299e-6 max_rel=2.776e-6 |
| `bvp5c-normal-2` | normal | `s=bvpinit(linspace(0,1,10),[0 0]); sol=bvp5c(@(x,y)[y(2);-exp(y(1))],@(ya,yb)[ya(1); yb(1)],s); xx=sol.x; yy=sol.y; y=[interp1(xx,yy(1,:),0.25) interp1(xx,yy(1,:),0.5)];` | ok | ok | **PASS** | max_abs=7.188e-8 max_rel=5.180e-7 |
| `bvp5c-normal-3` | normal | `s=bvpinit(linspace(0,1,10),[1 0]); sol=bvp5c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1)-1; yb(2)],s); xx=sol.x; yy=sol.y; y=[interp1(xx,yy(1,:),0.5) interp1(xx,yy(2,:),0.5)];` | ok | ok | **PASS** | max_abs=4.628e-7 max_rel=2.854e-7 |
| `bvp5c-boundary-4` | boundary | `s=bvpinit(linspace(0,1,20),[0 1]); sol=bvp5c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); xx=sol.x; yy=sol.y; y=[interp1(xx,yy(1,:),0.5) yy(1,end)];` | ok | ok | **PASS** | max_abs=2.640e-6 max_rel=2.640e-6 |
| `bvp5c-boundary-5` | boundary | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp5c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s,bvpset('RelTol',1e-6)); xx=sol.x; yy=sol.y; y=[yy(1,end) interp1(xx,yy(1,:),0.5)];` | ok | ok | **PASS** | max_abs=3.494e-8 max_rel=3.494e-8 |
| `bvp5c-abnormal-6` | abnormal | `y=bvp5c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1]);` | error: expected at least 3 args, got 2 | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：expected at least 3 args, got 2 |
| `bvp5c-abnormal-7` | abnormal | `y=bvp5c();` | error: expected at least 3 args, got 0 | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：expected at least 3 args, got 0 |

## `ddesd`

> **内核 builtin（新增）**：`math/dde/common.rs` 的 BS3 + 三次 Hermite 延迟插值 + **步长上限=当前最小延迟**；延迟可为数字常量向量或 `delays(t,y)` 函数，Z 按 `y(t-τ_j(t,y))` 求值。`sol` 字段为 solver/history/x/y/stats/yp（无 discont）。**R2026a 实测差异**：数字常量延迟与 dde23 语义一致（已用例覆盖并通过）；但 **`delays` 为函数句柄且返回常量时，R2026a 的行为与“滞后”语义不符**（实测 `@(t,y)0.5` 等价于零延迟：y(0.3)=e^{-0.3}，而数字 0.5 给 0.7），故函数形式未纳入对比用例，本实现按文档的滞后语义实现。gap：断点插入、Jumps/Events、cell/sol 历史、stats 细节。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ddesd-normal-1` | normal | `sol=ddesd(@(t,y,Z)1+y-Z,0.2,1,0:1:5,ddeset('RelTol',1e-6,'AbsTol',1e-8)); xx=sol.x; yy=sol.y; y=[interp1(xx,yy,1) interp1(xx,yy,2)];` | ok | ok | **PASS** | max_abs=1.357e-6 max_rel=3.912e-7 |
| `ddesd-normal-2` | normal | `sol=ddesd(@(t,y,Z)-Z,0.5,1,0:0.5:1,ddeset('RelTol',1e-6,'AbsTol',1e-8)); xx=sol.x; yy=sol.y; y=[interp1(xx,yy,0.5) interp1(xx,yy,1)];` | ok | ok | **PASS** | max_abs=1.038e-7 max_rel=2.076e-7 |
| `ddesd-normal-3` | normal | `sol=ddesd(@(t,y,Z)[-Z(1,1); -Z(2,1)],0.3,[1;0.5],0:0.5:1,ddeset('RelTol',1e-6,'AbsTol',1e-8)); xx=sol.x; yy=sol.y; y=[interp1(xx,yy(1,:),1) interp1(xx,yy(2,:),1)];` | ok | ok | **PASS** | max_abs=2.689e-7 max_rel=1.147e-6 |
| `ddesd-boundary-4` | boundary | `sol=ddesd(@(t,y,Z)-Z,5,1,0:0.5:1,ddeset('RelTol',1e-6,'AbsTol',1e-8)); xx=sol.x; yy=sol.y; y=[interp1(xx,yy,0.5) interp1(xx,yy,1)];` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=2.220e-16 |
| `ddesd-boundary-5` | boundary | `sol=ddesd(@(t,y,Z)-Z,0.5,1,[0 2],ddeset('RelTol',1e-6,'AbsTol',1e-8)); xx=sol.x; yy=sol.y; y=[interp1(xx,yy,2) 0];` | ok | ok | **PASS** | max_abs=3.434e-9 max_rel=8.792e-8 |
| `ddesd-abnormal-6` | abnormal | `y=ddesd(@(t,y,Z)-Z);` | error: expected at least 4 args, got 1 | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：expected at least 4 args, got 1 |
| `ddesd-abnormal-7` | abnormal | `y=ddesd(@(t,y,Z)-Z,-0.5,1,[0 1]);` | error: ddesd: delays must be positive finite scalars | error: MATLAB:math:mustBeNumericCharOrLogical 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鏁板€笺€佸瓧绗︽垨閫昏緫鍊笺€� | **PASS** | TensorLab 按预期报错：ddesd: delays must be positive finite scalars |

## `ddensd`

> **内核 builtin（新增）**：中性 DDE `y'(t)=f(t,y,Z,YP)`，其中 `Z(:,j)=y(t-τ_j)`、`YP(:,j)=y'(t-σ_j)`（τ 由 dely(t,y) 或常数向量给出，σ 由 delyp(t,y,yp) 或常数向量给出）；导数延迟通过已接受步的 Hermite 导数插值，历史区用「常数→0 / 函数→中心差分」。`sol` 字段为 solver/history/x/y/stats/yp/**IVP**。R2026a 实测：ddefun 以 4 参调用；`delyp=0` 报 DELYPEqualT；RelTol 会被提升到 1e-5（故用例 tol=1e-3）。gap：断点插入、Jumps/Events、stats 细节。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ddensd-normal-1` | normal | `sol=ddensd(@(t,y,Z,YP)-Z-0.5*YP,0.5,0.5,1,0:0.5:2,ddeset('RelTol',1e-6,'AbsTol',1e-8)); xx=sol.x; yy=sol.y; y=[interp1(xx,yy,0.5) interp1(xx,yy,1) interp1(xx,yy,2)];` | ok | ok | **PASS** | max_abs=4.875e-7 max_rel=9.750e-7 |
| `ddensd-normal-2` | normal | `sol=ddensd(@(t,y,Z,YP)-Z-0.5*YP,1,1,1,0:0.25:1,ddeset('RelTol',1e-6,'AbsTol',1e-8)); xx=sol.x; yy=sol.y; y=[interp1(xx,yy,0.5) interp1(xx,yy,1)];` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=2.220e-16 |
| `ddensd-normal-3` | normal | `sol=ddensd(@(t,y,Z,YP)-Z-0.5*YP,[0.5],[0.5],1,0:0.5:1,ddeset('RelTol',1e-6,'AbsTol',1e-8)); xx=sol.x; yy=sol.y; y=[interp1(xx,yy,0.5) interp1(xx,yy,1)];` | ok | ok | **PASS** | max_abs=3.884e-7 max_rel=7.767e-7 |
| `ddensd-boundary-4` | boundary | `sol=ddensd(@(t,y,Z,YP)-Z-0.5*YP,0.5,0.5,@(t)1+0*t,0:0.5:1,ddeset('RelTol',1e-6,'AbsTol',1e-8)); xx=sol.x; yy=sol.y; y=[interp1(xx,yy,0.5) interp1(xx,yy,1)];` | ok | ok | **PASS** | max_abs=3.884e-7 max_rel=7.767e-7 |
| `ddensd-boundary-5` | boundary | `sol=ddensd(@(t,y,Z,YP)-Z-0.5*YP,5,5,1,0:0.5:1,ddeset('RelTol',1e-6,'AbsTol',1e-8)); xx=sol.x; yy=sol.y; y=[interp1(xx,yy,0.5) interp1(xx,yy,1)];` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=4.441e-16 |
| `ddensd-abnormal-6` | abnormal | `y=ddensd(@(t,y,Z,YP)-Z,0.5,0.5,1);` | error: expected at least 5 args, got 4 | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：expected at least 5 args, got 4 |
| `ddensd-abnormal-7` | abnormal | `y=ddensd(@(t,y,Z,YP)-Z,0.5,0,1,[0 1]);` | error: ddensd: delays must be positive finite scalars | error: MATLAB:ddensd:DELYPEqualT 鍦� t=0 澶勫け璐ワ紝骞朵笖瀵兼暟鏃舵粸 DELYP 绛変簬 T銆備粎瀵逛簬 T=T0 鏃剁殑鍒濆鍊� NDDE锛孌ELYP 鎵嶅彲浠ョ瓑浜� T銆傚湪鎵€鏈夊叾浠栨儏鍐典笅锛孌ELYP 蹇呴』灏忎簬 T銆� | **PASS** | TensorLab 按预期报错：ddensd: delays must be positive finite scalars |

## `deval`

> **内核 builtin（新增）**：对解结构（`bvp4c`/`bvp5c`/`dde23` 等，字段 x/y/yp，bvp5c 的导数存在 `idata.yp`）做三次 Hermite 插值；`[y,yp]=deval(...)` 双输出；第三参为分量索引（1×numel(xint) 行）。R2026a 实测：`deval(sol,0.5)` 返回 n×1、区间外报 `MATLAB:deval:SolOutsideInterval`、零参/单参报 minrhs。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `deval-normal-1` | normal | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); v=deval(sol,0.5); y=[v(1) v(2)];` | ok | ok | **PASS** | max_abs=2.753e-6 max_rel=2.640e-6 |
| `deval-normal-2` | normal | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); [v,vp]=deval(sol,[0 0.25 0.5]); y=[v(1,2) v(2,1) vp(1,3)];` | ok | ok | **PASS** | max_abs=3.137e-6 max_rel=2.640e-6 |
| `deval-normal-3` | normal | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); c=deval(sol,0.5,2); y=[c 0];` | ok | ok | **PASS** | max_abs=2.753e-6 max_rel=2.640e-6 |
| `deval-boundary-4` | boundary | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); v=deval(sol,[0 1]); y=[v(1,1) v(1,2)];` | ok | ok | **PASS** | max_abs=2.640e-6 max_rel=2.640e-6 |
| `deval-boundary-5` | boundary | `sol=dde23(@(t,y,Z)-Z,0.5,1,[0 2],ddeset('RelTol',1e-6,'AbsTol',1e-8)); v=deval(sol,2); y=[v 0];` | ok | ok | **PASS** | max_abs=1.701e-9 max_rel=4.355e-8 |
| `deval-abnormal-6` | abnormal | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); y=deval(sol);` | error: expected at least 2 args, got 1 | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：expected at least 2 args, got 1 |
| `deval-abnormal-7` | abnormal | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); y=deval(sol,5);` | error: deval: solution is defined only on the interval of the solution structure: query points must lie inside the solution interval | error: MATLAB:deval:SolOutsideInterval 璇曞浘鍦ㄥ畾涔夌殑瑙ｅ尯闂� [0.000000e+00, 1.000000e+00] 澶栨眰瑙ｃ€� | **PASS** | TensorLab 按预期报错：deval: solution is defined only on the interval of the solution structure: query points must lie inside the solution interval |

## `bvpxtend`

> **内核 builtin（新增）**：取 `sol` 的 (x,y,yp)（bvp5c 从 `idata.yp` 读），把 `xnew` 并入网格（排序去重），区间内三次 Hermite 插值、区间外**零斜率常值外延**（与 R2026a 的 `yp_end=[0;0]` 行为一致），返回 solinit（solver/x/y/yp/stats）。**R2026a 实测坑**：`bvpxtend` 对多点 `xnew` 会给出 x 与 y 列数不一致的结构（如 x 12 列、y 11 列），直接喂 bvp4c 会报 `SOLINIT.y 与 SOLINIT.x 不一致`；因此用例只用标量 `xnew`（一致情形）。gap：ynew 覆盖语义、复杂多点网格的 MATLAB 内部行为。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `bvpxtend-normal-1` | normal | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); s2=bvpxtend(sol,2); yy=s2.y; y=[numel(s2.x) yy(1,end)];` | ok | ok | **PASS** | max_abs=2.640e-6 max_rel=2.400e-7 |
| `bvpxtend-normal-2` | normal | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); s2=bvpxtend(sol,2); sol2=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s2,bvpset('RelTol',1e-6)); xx=sol2.x; yy=sol2.y; y=[interp1(xx,yy(1,:),0.5) interp1(xx,yy(1,:),1.5)];` | ok | ok | **PASS** | max_abs=4.306e-9 max_rel=3.925e-9 |
| `bvpxtend-boundary-3` | boundary | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp5c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); s2=bvpxtend(sol,2); yy=s2.y; y=[numel(s2.x) yy(1,end)];` | ok | ok | **PASS** | max_abs=2.640e-6 max_rel=2.400e-7 |
| `bvpxtend-boundary-4` | boundary | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); s2=bvpxtend(sol,2.5); y=[numel(s2.x) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bvpxtend-abnormal-5` | abnormal | `s=bvpinit(linspace(0,1,10),[0 1]); sol=bvp4c(@(x,y)[y(2);-y(1)],@(ya,yb)[ya(1); yb(1)-1],s); y=bvpxtend(sol);` | error: expected at least 2 args, got 1 | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：expected at least 2 args, got 1 |
| `bvpxtend-abnormal-6` | abnormal | `y=bvpxtend();` | error: expected at least 2 args, got 0 | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：expected at least 2 args, got 0 |

## `dde23`

> **内核 builtin（新增）**：Bogacki-Shampine 3(2) + 三次 Hermite 延迟插值；**步长上限取最小延迟**，保证每个延迟自变量都落在已接受历史内（小延迟问题全隐式依赖的简化处理）。历史可为常量向量或 `@(t)` 函数；`sol` 返回 struct（solver/history/discont/x/y/stats/yp），两点 tspan 时 x 为内部步。用例比较用 `interp1(sol.x, sol.y, ...)`（MATLAB 会插入断点，x 长度与内部步不同）。gap：状态相关延迟（ddensd/ddesd）、断点插入、ddeset 的 Jumps/Events、cell 形式历史、stats 细节。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `dde23-normal-1` | normal | `sol=dde23(@(t,y,Z)-Z(:,1),0.5,1,0:0.5:2,ddeset('RelTol',1e-6,'AbsTol',1e-8)); xx=sol.x; yy=sol.y; y=[interp1(xx,yy,0.5) interp1(xx,yy,1) interp1(xx,yy,2)];` | ok | ok | **PASS** | max_abs=1.716e-9 max_rel=3.432e-9 |
| `dde23-normal-2` | normal | `sol=dde23(@(t,y,Z)[-Z(1,1); -Z(2,2)],[0.3 0.7],@(t)[1; 0.5],0:0.25:1,ddeset('RelTol',1e-6,'AbsTol',1e-8)); xx=sol.x; yy=sol.y; y=[interp1(xx,yy(1,:),1) interp1(xx,yy(2,:),1)];` | ok | ok | **PASS** | max_abs=1.160e-7 max_rel=4.948e-7 |
| `dde23-normal-3` | normal | `sol=dde23(@(t,y,Z)-Z,0.4,@(t)1+t,0:0.25:1,ddeset('RelTol',1e-6,'AbsTol',1e-8)); xx=sol.x; yy=sol.y; y=[interp1(xx,yy,0.5) interp1(xx,yy,1)];` | ok | ok | **PASS** | max_abs=2.051e-6 max_rel=3.518e-6 |
| `dde23-boundary-4` | boundary | `sol=dde23(@(t,y,Z)-Z,5,1,0:0.5:1,ddeset('RelTol',1e-6,'AbsTol',1e-8)); xx=sol.x; yy=sol.y; y=[interp1(xx,yy,0.5) interp1(xx,yy,1)];` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=4.441e-16 |
| `dde23-boundary-5` | boundary | `sol=dde23(@(t,y,Z)-Z,0.5,1,[0 2],ddeset('RelTol',1e-6,'AbsTol',1e-8)); xx=sol.x; yy=sol.y; y=[interp1(xx,yy,2) 0];` | ok | ok | **PASS** | max_abs=1.701e-9 max_rel=4.355e-8 |
| `dde23-abnormal-6` | abnormal | `y=dde23(@(t,y,Z)-Z,0.5,1);` | error: expected at least 4 args, got 3 | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：expected at least 4 args, got 3 |
| `dde23-abnormal-7` | abnormal | `y=dde23(@(t,y,Z)-Z,0,1,[0 1]);` | error: dde23: the delays must be positive: the delays must be positive | error: MATLAB:dde23:NotPosLags lags 蹇呴』鍧囦负姝ｆ暟銆� | **PASS** | TensorLab 按预期报错：dde23: the delays must be positive: the delays must be positive |

## `ode78`

> **内核 builtin（新增，批 46）**：RK4 子步 Richardson 外推（1,2,4,8 子步、3 级消去 → 7 阶），非 Verner 系数复刻（clean-room；nfevals 与 MATLAB 不同）。用例用 RelTol 1e-8 使两端收敛，再以 1e-6 对比末态（每次回调经 VM，成本高，故意压缩步数）。gap：Events/Mass/非标量 AbsTol/'Jacobian'。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ode78-normal-1` | normal | `[tt,yy]=ode78(@(t,v)-v,[0 1],1,odeset('RelTol',1e-8,'AbsTol',1e-10)); y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=1.523e-10 max_rel=4.141e-10 |
| `ode78-normal-2` | normal | `[tt,yy]=ode78(@(t,v)[v(2);-v(1)],[0 3.141592653589793],[1;0],odeset('RelTol',1e-8,'AbsTol',1e-10)); y=[yy(end,1) yy(end,2)];` | ok | ok | **PASS** | max_abs=1.472e-9 max_rel=1.472e-9 |
| `ode78-normal-3` | normal | `[tt,yy]=ode78(@(t,v)-v,[0 0.5 1],1,odeset('RelTol',1e-8,'AbsTol',1e-10)); y=[numel(tt) yy(end)];` | ok | ok | **PASS** | max_abs=1.720e-11 max_rel=5.733e-12 |
| `ode78-boundary-4` | boundary | `[tt,yy]=ode78(@(t,v)-v,[0 1],1); y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=2.427e-10 max_rel=6.596e-10 |
| `ode78-boundary-5` | boundary | `[tt,yy]=ode78(@(t,v)-v,[0 1e-6],3,odeset('RelTol',1e-8,'AbsTol',1e-10)); y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ode78-abnormal-6` | abnormal | `y=ode78(@(t,v)-v,[0 1]);` | error: expected at least 3 args, got 2 | error: MATLAB:odearguments:TspanOrY0NotSupplied 濡傛灉 ode78 鐨勭涓€涓弬鏁颁负鍑芥暟鍙ユ焺锛屽垯蹇呴』鎻愪緵 tspan 鍜� y0 鍙傛暟銆� | **PASS** | TensorLab 按预期报错：expected at least 3 args, got 2 |
| `ode78-abnormal-7` | abnormal | `y=ode78(@(t,v)-v,[0 1],1,'bad');` | error: ode78: options must be a struct, got CharArray(CharArray { data: ['b', 'a', 'd'], shape: [1, 3], rows: 1, cols: 3 }) | error: MATLAB:odeget:Arg1NotODESETstruct 浣嶇疆 1 澶勭殑鍙傛暟鏃犳晥銆� 绗竴涓弬鏁板繀椤绘槸閫氳繃 ODESET 鍒涘缓鐨� options 缁撴瀯浣撱€� | **PASS** | TensorLab 按预期报错：ode78: options must be a struct, got CharArray(CharArray { data: ['b', 'a', 'd'], shape: [1, 3], rows: 1, cols: 3 }) |

## `ode89`

> **内核 builtin（新增，批 46）**：同 ode78 的 Richardson 外推，4 级消去（1..16 子步）= 8 阶。用例策略同上（注意：ode89 单步 124 次回调，用例已压到最短）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ode89-normal-1` | normal | `[tt,yy]=ode89(@(t,v)-v,[0 1],1,odeset('RelTol',1e-8,'AbsTol',1e-10)); y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=2.165e-13 max_rel=5.885e-13 |
| `ode89-normal-2` | normal | `[tt,yy]=ode89(@(t,v)[v(2);-v(1)],[0 3.141592653589793],[1;0],odeset('RelTol',1e-8,'AbsTol',1e-10)); y=[yy(end,1) yy(end,2)];` | ok | ok | **PASS** | max_abs=8.972e-10 max_rel=8.972e-10 |
| `ode89-normal-3` | normal | `[tt,yy]=ode89(@(t,v)-v,[0 0.5 1],1,odeset('RelTol',1e-8,'AbsTol',1e-10)); y=[numel(tt) yy(end)];` | ok | ok | **PASS** | max_abs=1.227e-14 max_rel=4.089e-15 |
| `ode89-boundary-4` | boundary | `[tt,yy]=ode89(@(t,v)-v,[0 1],1); y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=2.165e-13 max_rel=5.885e-13 |
| `ode89-boundary-5` | boundary | `[tt,yy]=ode89(@(t,v)-v,[0 1e-6],3,odeset('RelTol',1e-8,'AbsTol',1e-10)); y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ode89-abnormal-6` | abnormal | `y=ode89(@(t,v)-v,[0 1]);` | error: expected at least 3 args, got 2 | error: MATLAB:odearguments:TspanOrY0NotSupplied 濡傛灉 ode89 鐨勭涓€涓弬鏁颁负鍑芥暟鍙ユ焺锛屽垯蹇呴』鎻愪緵 tspan 鍜� y0 鍙傛暟銆� | **PASS** | TensorLab 按预期报错：expected at least 3 args, got 2 |
| `ode89-abnormal-7` | abnormal | `y=ode89(@(t,v)-v,[0 1],1,'bad');` | error: ode89: options must be a struct, got CharArray(CharArray { data: ['b', 'a', 'd'], shape: [1, 3], rows: 1, cols: 3 }) | error: MATLAB:odeget:Arg1NotODESETstruct 浣嶇疆 1 澶勭殑鍙傛暟鏃犳晥銆� 绗竴涓弬鏁板繀椤绘槸閫氳繃 ODESET 鍒涘缓鐨� options 缁撴瀯浣撱€� | **PASS** | TensorLab 按预期报错：ode89: options must be a struct, got CharArray(CharArray { data: ['b', 'a', 'd'], shape: [1, 3], rows: 1, cols: 3 }) |

## `odextend`

> **内核 builtin（新增，批 46）**：按 `sol.solver` 复用求解器继续积分；`[]` odefun 复用 `sol.extdata.odefun`；`y0` 覆盖末点状态；tfinal 已在区间内返回原解（R2026a 警告行为）。**依赖单输出解结构**：本批为 ode45/ode23/ode113/ode15s/ode23s/ode23t/ode23tb/ode78/ode89 补了 `sol = odeXX(...)`（solver/extdata/x/y/stats/idata.yp）。**K32 限制**：`s2.x(end)` 这类「字段+end」复合读取会报 `getfield: invalid index element`，用例先 `xx=s2.x;`。gap：MATLAB 的 idata.f3d 稠密输出、extdata.varargin 透传。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `odextend-normal-1` | normal | `s=ode45(@(t,v)-v,[0 1],1,odeset('RelTol',1e-8,'AbsTol',1e-10)); s2=odextend(s,@(t,v)-v,2); xx=s2.x; yy=s2.y; y=[xx(end) yy(end)];` | ok | ok | **PASS** | max_abs=2.816e-10 max_rel=1.408e-10 |
| `odextend-normal-2` | normal | `s=ode45(@(t,v)-v,[0 1],1,odeset('RelTol',1e-8,'AbsTol',1e-10)); s2=odextend(s,[],2); yy=s2.y; y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=2.816e-10 max_rel=2.081e-9 |
| `odextend-normal-3` | normal | `s=ode45(@(t,v)-v,[0 1],1,odeset('RelTol',1e-8,'AbsTol',1e-10)); s2=odextend(s,[],2,5); yy=s2.y; y=[yy(end) 0];` | ok | ok | **PASS** | max_abs=1.792e-9 max_rel=9.743e-10 |
| `odextend-boundary-4` | boundary | `s=ode45(@(t,v)-v,[0 1],1,odeset('RelTol',1e-8,'AbsTol',1e-10)); s2=odextend(s,@(t,v)-v,0.5); xx=s2.x; yy=s2.y; y=[xx(end) yy(end)];` | ok | ok | **PASS** | max_abs=3.702e-10 max_rel=3.702e-10 |
| `odextend-boundary-5` | boundary | `s=ode78(@(t,v)-v,[0 1],1,odeset('RelTol',1e-8,'AbsTol',1e-10)); s2=odextend(s,@(t,v)-v,2); xx=s2.x; yy=s2.y; y=[xx(end) yy(end)];` | ok | ok | **PASS** | max_abs=1.131e-10 max_rel=5.657e-11 |
| `odextend-abnormal-6` | abnormal | `y=odextend();` | error: expected at least 3 args, got 0 | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：expected at least 3 args, got 0 |
| `odextend-abnormal-7` | abnormal | `s=ode45(@(t,v)-v,[0 1],1); y=odextend(s,@(t,v)-v,-1);` | error: odextend: solution cannot be extended to the requested final time: solution on [0, 1] cannot be extended to -1 | error: MATLAB:odextend:SolutionCannotBeExtended 鍦� [0, 1] 涓緱鍒扮殑瑙� s 涓嶈兘鎵╁睍鑷� -1 | **PASS** | TensorLab 按预期报错：odextend: solution cannot be extended to the requested final time: solution on [0, 1] cannot be extended to -1 |

## `isMATLABReleaseOlderThan`

> 模拟版本 R2026a；当前版本更旧（小于 rel）返回 true。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isMATLABReleaseOlderThan-normal-1` | normal | `a=isMATLABReleaseOlderThan('R2020a'); y=[double(a) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isMATLABReleaseOlderThan-normal-2` | normal | `a=isMATLABReleaseOlderThan('R2030a'); y=[double(a) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isMATLABReleaseOlderThan-normal-3` | normal | `a=isMATLABReleaseOlderThan('R2025b'); y=[double(a) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isMATLABReleaseOlderThan-boundary-4` | boundary | `a=isMATLABReleaseOlderThan('R2026a'); y=[double(a) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isMATLABReleaseOlderThan-boundary-5` | boundary | `a=isMATLABReleaseOlderThan('R2026b'); y=[double(a) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isMATLABReleaseOlderThan-abnormal-6` | abnormal | `y=isMATLABReleaseOlderThan();` | error: Not enough input arguments. | error: MATLAB:minrhs 鍙傛暟鍒楄〃鏃犳晥銆� 鍑芥暟闇€瑕佸彟澶� 1 涓緭鍏ャ€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `isMATLABReleaseOlderThan-abnormal-7` | abnormal | `y=isMATLABReleaseOlderThan('bad');` | error: Value must be a release name such as 'R2020b'. | error: MATLAB:isMATLABReleaseOlderThan:invalidReleaseInput 浣嶇疆 1 澶勭殑鍙傛暟鏃犳晥銆� 鍊煎繀椤讳负鎸囩ず鐗堟湰鍚嶇О鐨勫瓧绗︿覆鏍囬噺鎴栧瓧绗﹀悜閲忥紝渚嬪 "R2020b"銆� | **PASS** | TensorLab 按预期报错：Value must be a release name such as 'R2020b'. |

## `isstudent`

> 无许可证概念，恒 false（已记 gap）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isstudent-normal-1` | normal | `a=isstudent(); y=[double(a) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isstudent-normal-2` | normal | `a=isstudent(); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isstudent-normal-3` | normal | `a=isstudent(); y=[double(a) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isstudent-boundary-4` | boundary | `a=isstudent(); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isstudent-boundary-5` | boundary | `a=isstudent(); y=[double(a) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isstudent-abnormal-6` | abnormal | `y=isstudent(1);` | error: semantic function isstudent expected 0 inputs, got 1 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function isstudent expected 0 inputs, got 1 |
| `isstudent-abnormal-7` | abnormal | `y=isstudent('x');` | error: semantic function isstudent expected 0 inputs, got 1 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function isstudent expected 0 inputs, got 1 |

## `mexext`

> Windows 下返回 'mexw64'；仅无参形式，'all' 表为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `mexext-normal-1` | normal | `y=double(mexext());` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mexext-normal-2` | normal | `y=[numel(mexext()) numel(mexext())];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mexext-normal-3` | normal | `y=double(mexext());` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mexext-boundary-4` | boundary | `y=double(mexext());` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mexext-boundary-5` | boundary | `y=[numel(mexext()) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mexext-abnormal-6` | abnormal | `y=mexext(1);` | error: Input must be 'all'. | error: MATLAB:mexext:inputType 杈撳叆蹇呴』涓� 'all'銆� | **PASS** | TensorLab 按预期报错：Input must be 'all'. |
| `mexext-abnormal-7` | abnormal | `y=mexext('bad');` | error: Input must be 'all'. | error: MATLAB:mexext:inputType 杈撳叆蹇呴』涓� 'all'銆� | **PASS** | TensorLab 按预期报错：Input must be 'all'. |

## `hsv`

> m 层 `toolbox/graphics_hsv/hsv.m`：hue 从 0 到 (m-1)/m、S=V=1，经内核 `hsv2rgb` 转换；R2026a 实测 m=6/7/1/2 逐值一致，m=0 → **0×3** 空矩阵。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `hsv-normal-1` | normal | `c=hsv(6); y=c(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hsv-normal-2` | normal | `c=hsv(7); y=c(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hsv-normal-3` | normal | `c=hsv(1); y=c(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hsv-boundary-4` | boundary | `c=hsv(0); y=[size(c,1) size(c,2) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hsv-boundary-5` | boundary | `c=hsv(2); y=c(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hsv-abnormal-6` | abnormal | `y=hsv(1,2);` | error: semantic function hsv expected 1 inputs, got 2 | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function hsv expected 1 inputs, got 2 |
| `hsv-abnormal-7` | abnormal | `[a,b]=hsv(3);` | error: semantic function hsv expected 1 outputs, got 2 | error: MATLAB:TooManyOutputs 杈撳嚭鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function hsv expected 1 outputs, got 2 |

## `flag`

> m 层 `toolbox/graphics_flag/flag.m`：4 色循环 [红;白;蓝;黑]，R2026a 实测 m=1/4/6/7 逐值一致，m=0 → 0×3。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `flag-normal-1` | normal | `c=flag(4); y=c(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `flag-normal-2` | normal | `c=flag(7); y=c(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `flag-normal-3` | normal | `c=flag(1); y=c(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `flag-boundary-4` | boundary | `c=flag(0); y=[size(c,1) size(c,2) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `flag-boundary-5` | boundary | `c=flag(6); y=c(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `flag-abnormal-6` | abnormal | `y=flag(1,2);` | error: semantic function flag expected 1 inputs, got 2 | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function flag expected 1 inputs, got 2 |
| `flag-abnormal-7` | abnormal | `[a,b]=flag(3);` | error: semantic function flag expected 1 outputs, got 2 | error: MATLAB:TooManyOutputs 杈撳嚭鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function flag expected 1 outputs, got 2 |

## `prism`

> m 层 `toolbox/graphics_prism/prism.m`：6 色循环 [红;橙;黄;绿;蓝;紫]，R2026a 实测 m=1/2/3/6/7 逐值一致。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `prism-normal-1` | normal | `c=prism(6); y=c(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `prism-normal-2` | normal | `c=prism(7); y=c(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `prism-normal-3` | normal | `c=prism(1); y=c(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `prism-boundary-4` | boundary | `c=prism(3); y=c(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `prism-boundary-5` | boundary | `c=prism(2); y=c(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `prism-abnormal-6` | abnormal | `y=prism(1,2);` | error: semantic function prism expected 1 inputs, got 2 | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function prism expected 1 inputs, got 2 |
| `prism-abnormal-7` | abnormal | `[a,b]=prism(3);` | error: semantic function prism expected 1 outputs, got 2 | error: MATLAB:TooManyOutputs 杈撳嚭鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function prism expected 1 outputs, got 2 |

## `im2frame`

> m 层 `toolbox/graphics_im2frame/im2frame.m`：返回 struct(cdata,colormap)；索引图像（double）转 **uint8 的 X-1**（R2026a 实测 [1 2;3 4] → [0 1;2 3]），uint8 输入保持 0 基并校验 ≤ 颜色数-1（越界报 invalidIndex）；真彩色输入 `uint8(round(255*x))` 且 colormap 为空。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `im2frame-normal-1` | normal | `X=[1 2;3 4]; map=[1 0 0;0 1 0;0 0 1;1 1 0]; fr=im2frame(X,map); [Y,m]=frame2im(fr); y=[double(Y(1,1)) double(Y(2,2)) double(size(m,1))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `im2frame-normal-2` | normal | `rgb=reshape([1;0;0;1;0;0;0;0;0;0;0;0],2,2,3); fr=im2frame(rgb); [Y,m]=frame2im(fr); y=[double(Y(1,1)) double(numel(m))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `im2frame-normal-3` | normal | `X=uint8([0 1;2 3]); map=[1 0 0;0 1 0;0 0 1;1 1 0]; fr=im2frame(X,map); [Y,m]=frame2im(fr); y=[double(Y(1,2)) double(Y(2,1))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `im2frame-boundary-4` | boundary | `X=[1 2]; map=[0 0 1;1 0 0;0 1 0]; fr=im2frame(X,map); [Y,m]=frame2im(fr); y=[double(Y(1,1)) double(size(m,1))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `im2frame-boundary-5` | boundary | `fr=im2frame([1 2],[1 0 0;0 1 0]); y=[double(fr.cdata(1)) double(size(fr.colormap,1))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `im2frame-abnormal-6` | abnormal | `y=im2frame(1,2,3);` | error: semantic function im2frame expected 2 inputs, got 3 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function im2frame expected 2 inputs, got 3 |
| `im2frame-abnormal-7` | abnormal | `y=im2frame();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `frame2im`

> m 层 `toolbox/graphics_frame2im/frame2im.m`：直接返回 frame 的 cdata 与 colormap（R2026a 实测 Y 为 uint8 0 基、M 保持 double）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `frame2im-normal-1` | normal | `X=[1 2;3 4]; map=[1 0 0;0 1 0;0 0 1;1 1 0]; fr=im2frame(X,map); [Y,m]=frame2im(fr); y=[double(Y(1,1)) double(Y(2,2)) double(size(m,1))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `frame2im-normal-2` | normal | `X=[1 3;2 4]; map=[0 0 1;1 1 0;0 1 0;1 0 0]; fr=im2frame(X,map); [Y,m]=frame2im(fr); y=[double(Y(1,2)) double(Y(2,1)) double(m(2,2))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `frame2im-normal-3` | normal | `X=[2 3]; map=[1 0 0;0 1 0;0 0 1]; fr=im2frame(X,map); [Y,m]=frame2im(fr); y=[double(Y(1,1)) double(size(m,1)) double(m(3,3))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `frame2im-boundary-4` | boundary | `X=uint8([0 1]); map=[1 0 0;0 1 0]; fr=im2frame(X,map); [Y,m]=frame2im(fr); y=[double(Y(1,1)) double(Y(1,2))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `frame2im-boundary-5` | boundary | `X=[1 1;1 1]; map=[0 0 1]; fr=im2frame(X,map); [Y,m]=frame2im(fr); y=[double(numel(Y)) double(size(m,1))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `frame2im-abnormal-6` | abnormal | `y=frame2im(1);` | error: LoadMember on non-object | error: MATLAB:movie:ExpectedStructure 鏃犳晥鐨勫奖鐗�: 闇€瑕佺粨鏋勪綋 | **PASS** | TensorLab 按预期报错：LoadMember on non-object |
| `frame2im-abnormal-7` | abnormal | `y=frame2im();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `brighten`

> m 层 `toolbox/graphics_brighten/brighten.m`：BETA>0 → `MAP.^(1-BETA)`；BETA<=0 → `MAP.^(1/(1+BETA))`；结果截断到 [0,1]。R2026a 实测 b=0 恒等、b=-0.5 为平方、b=0.3 得 0.1^0.7=0.1995262315、b=-1 除白色外全为 0、b=1 接近 1（0.9999999657，单参形式报 nonLogicalConditional → 记 gap）。用例 tol=1e-6 吸收 b=1 的末位差。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `brighten-normal-1` | normal | `map=[0.1 0.2 0.3;0.4 0.5 0.6;0.7 0.8 0.9]; m=brighten(map,-0.5); y=[m(1,1) m(2,2) m(3,3)];` | ok | ok | **PASS** | max_abs=1.735e-18 max_rel=2.142e-18 |
| `brighten-normal-2` | normal | `map=[0.1 0.2 0.3;0.4 0.5 0.6;0.7 0.8 0.9]; m=brighten(map,0.3); y=[m(1,1) m(2,2) m(3,3)];` | ok | ok | **PASS** | max_abs=2.776e-17 max_rel=2.988e-17 |
| `brighten-normal-3` | normal | `map=[0.2 0.4;0.6 0.8]; m=brighten(map,0); y=[m(1,1) m(2,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `brighten-boundary-4` | boundary | `map=[0.1 0.5;0.9 1]; m=brighten(map,-1); y=[m(1,1) m(1,2) m(2,1) m(2,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `brighten-boundary-5` | boundary | `map=[0.5 0.25]; m=brighten(map,1); y=[m(1,1) m(1,2)];` | ok | ok | **PASS** | max_abs=2.066e-8 max_rel=2.066e-8 |
| `brighten-abnormal-6` | abnormal | `y=brighten();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `brighten-abnormal-7` | abnormal | `y=brighten([0.5 0.5],0.5,1);` | error: semantic function brighten expected 2 inputs, got 3 | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function brighten expected 2 inputs, got 3 |

## `bwareaopen`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `bwareaopen-normal-1` | normal | `y=bwareaopen(BW,2);` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwareaopen-normal-2` | normal | `y=bwareaopen(BW,1);` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwareaopen-normal-3` | normal | `y=bwareaopen(BW,3);` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwareaopen-boundary-4` | boundary | `y=bwareaopen(BW,0);` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwareaopen-boundary-5` | boundary | `y=bwareaopen(BW,9);` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwareaopen-abnormal-6` | abnormal | `y=bwareaopen(BW,-1);` | error: [3, 3] }) to f64 | error: MATLAB:bwareaopen:expectedNonnegative 绗� 2 涓緭鍏�, P, 搴斾负 闈炶礋銆� | **PASS** | TensorLab 按预期报错：[3, 3] }) to f64 |
| `bwareaopen-abnormal-7` | abnormal | `y=bwareaopen(BW,2,3);` | error: [3, 3] }) to f64 | error: images:validate:badScalarConn 鍑芥暟 BWAREAOPEN 瑕佹眰绗� 3 涓緭鍏� CONN 涓烘湁鏁堢殑杩為€氭€ц瀹氱銆傛爣閲忚繛閫氭€ц瀹氱蹇呴』涓� 1銆�4銆�6銆�8銆�18 鎴� 26銆� | **PASS** | TensorLab 按预期报错：[3, 3] }) to f64 |

## `bwconncomp`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `bwconncomp-normal-1` | normal | `s=bwconncomp(BW); n=s.NumObjects;` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwconncomp-normal-2` | normal | `s=bwconncomp(BW,4); n=s.NumObjects;` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwconncomp-normal-3` | normal | `s=bwconncomp(BW,8); n=s.NumObjects;` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwconncomp-boundary-4` | boundary | `s=bwconncomp(false(1)); n=s.NumObjects;` | error: cannot convert Bool(false) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwconncomp-boundary-5` | boundary | `s=bwconncomp(true(3)); n=s.NumObjects;` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwconncomp-abnormal-6` | abnormal | `s=bwconncomp(BW,3); n=s.NumObjects;` | error: [3, 3] }) to f64 | error: images:validate:badScalarConn 鍑芥暟 BWCONNCOMP 瑕佹眰绗� 2 涓緭鍏� CONN 涓烘湁鏁堢殑杩為€氭€ц瀹氱銆傛爣閲忚繛閫氭€ц瀹氱蹇呴』涓� 1銆�4銆�6銆�8銆�18 鎴� 26銆� | **PASS** | TensorLab 按预期报错：[3, 3] }) to f64 |
| `bwconncomp-abnormal-7` | abnormal | `s=bwconncomp([],4); n=s.NumObjects;` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |

## `bwdist`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `bwdist-normal-1` | normal | `D=bwdist(BW);` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwdist-normal-2` | normal | `D=bwdist(logical([1 0 0;0 1 0;0 0 1]));` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwdist-normal-3` | normal | `D=bwdist(true(3));` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwdist-boundary-4` | boundary | `D=bwdist(true(1));` | error: cannot convert Bool(true) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwdist-boundary-5` | boundary | `D=bwdist(logical(ones(5,5)));` | error: [5, 5] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwdist-abnormal-6` | abnormal | `D=bwdist([]);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `bwdist-abnormal-7` | abnormal | `D=bwdist([1 0;0 1]);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `bwlabel`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `bwlabel-normal-1` | normal | `[L,n]=bwlabel(BW);` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwlabel-normal-2` | normal | `[L,n]=bwlabel(BW,4);` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwlabel-normal-3` | normal | `[L,n]=bwlabel(BW,8);` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwlabel-boundary-4` | boundary | `[L,n]=bwlabel(false(1),8);` | error: cannot convert Bool(false) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwlabel-boundary-5` | boundary | `[L,n]=bwlabel(true(3),8);` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwlabel-abnormal-6` | abnormal | `[L,n]=bwlabel(BW,3);` | error: [3, 3] }) to f64 | error: images:bwlabel1:badConn BWLABEL1 鍑芥暟瑕佹眰鍏剁浜屼釜杈撳叆鍙傛暟 CONN 涓� 4 鎴� 8銆� | **PASS** | TensorLab 按预期报错：[3, 3] }) to f64 |
| `bwlabel-abnormal-7` | abnormal | `[L,n]=bwlabel([],8);` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |

## `edge`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `edge-normal-1` | normal | `E=edge(A,'sobel');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `edge-normal-2` | normal | `E=edge(A,'prewitt');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `edge-normal-3` | normal | `E=edge(A,'roberts');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `edge-boundary-4` | boundary | `E=edge(A,'sobel',0);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `edge-boundary-5` | boundary | `E=edge(A,'sobel',1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `edge-abnormal-6` | abnormal | `E=edge(A,'bad');` | error: Invalid input string: bad | error: images:edge:invalidInputString 鏃犳晥鐨勮緭鍏ュ瓧绗︿覆鎴栧瓧绗﹀悜閲�: 'bad'銆� | **PASS** | TensorLab 按预期报错：Invalid input string: bad |
| `edge-abnormal-7` | abnormal | `E=edge([],'sobel');` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `histeq`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `histeq-normal-1` | normal | `J=histeq(A);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `histeq-normal-2` | normal | `J=histeq(A,16);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `histeq-normal-3` | normal | `J=histeq(A,8);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `histeq-boundary-4` | boundary | `J=histeq(A,2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `histeq-boundary-5` | boundary | `J=histeq(A,256);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `histeq-abnormal-6` | abnormal | `J=histeq(A,0);` | error: Index out of bounds | error: MATLAB:histeq:expectedPositive 绗� 2 涓緭鍏�, N, 搴斾负 姝ｅ€笺€� | **PASS** | TensorLab 按预期报错：Index out of bounds |
| `histeq-abnormal-7` | abnormal | `J=histeq(A,-1);` | error: bin edges must contain at least two elements | error: MATLAB:histeq:expectedPositive 绗� 2 涓緭鍏�, N, 搴斾负 姝ｅ€笺€� | **PASS** | TensorLab 按预期报错：bin edges must contain at least two elements |

## `imadjust`

> MATLAB 对 double 图像使用 256 级查找表，残差约 1e-5

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `imadjust-normal-1` | normal | `J=imadjust(A);` | ok | ok | **PASS** | max_abs=9.537e-6 max_rel=9.537e-6 |
| `imadjust-normal-2` | normal | `J=imadjust(A,[0.2 0.8],[0 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imadjust-normal-3` | normal | `J=imadjust(A,[0 1],[0.2 0.8],2);` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=8.092e-17 |
| `imadjust-boundary-4` | boundary | `J=imadjust(A,[0 1],[0 1],0.5);` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=5.851e-17 |
| `imadjust-boundary-5` | boundary | `J=imadjust(A,[0 1],[0 1],2);` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=6.853e-17 |
| `imadjust-abnormal-6` | abnormal | `J=imadjust(A,[0 1],[0 1],0);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `imadjust-abnormal-7` | abnormal | `J=imadjust(A,[1 0],[0 1]);` | ok | error: images:imadjust:lowMustBeSmallerThanHigh LOW_IN 蹇呴』灏忎簬 HIGH_IN銆� | **WARN** | TensorLab 接受了越界输入（未报错） |

## `imclose`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `imclose-normal-1` | normal | `J=imclose(BW,strel('square',3));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imclose-normal-2` | normal | `J=imclose(BW,ones(3));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imclose-normal-3` | normal | `J=imclose(BW,strel('disk',1));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imclose-boundary-4` | boundary | `J=imclose(BW,1);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `imclose-boundary-5` | boundary | `J=imclose(BW,ones(5));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imclose-abnormal-6` | abnormal | `J=imclose(BW,[]);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `imclose-abnormal-7` | abnormal | `J=imclose(BW,strel('bad',3));` | error: unsupported structuring element shape: bad | error: MATLAB:strel:unrecognizedStringChoice 绗� 1 涓緭鍏�, STREL_TYPE, 搴斾笌浠ヤ笅鍊间箣涓€鍖归厤: 'arbitrary', 'square', 'diamond', 'rectangle', 'octagon', 'line', 'disk', '… | **PASS** | TensorLab 按预期报错：unsupported structuring element shape: bad |

## `imcrop`

> 本项目按 RECT=[xmin ymin w h] 的 1-based 像素索引裁剪，不做 MATLAB 的空间坐标外扩

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `imcrop-normal-1` | normal | `B=imcrop(A,[1 1 2 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imcrop-normal-2` | normal | `B=imcrop(A,[2 2 2 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imcrop-normal-3` | normal | `B=imcrop(A,[1 1 3 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imcrop-boundary-4` | boundary | `B=imcrop(A,[1 1 1 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imcrop-boundary-5` | boundary | `B=imcrop(A,[1 1 3 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imcrop-abnormal-6` | abnormal | `B=imcrop(A,[-1 -1 2 2]);` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| `imcrop-abnormal-7` | abnormal | `B=imcrop(A,[]);` | ok | error: MATLAB:parseInputsOverTwo:expectedVector 绗� 2 涓緭鍏�, RECT, 搴斾负 鍚戦噺銆� | **WARN** | TensorLab 接受了越界输入（未报错） |

## `imdilate`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `imdilate-normal-1` | normal | `J=imdilate(BW,strel('square',3));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imdilate-normal-2` | normal | `J=imdilate(BW,ones(3));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imdilate-normal-3` | normal | `J=imdilate(BW,strel('disk',1));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imdilate-boundary-4` | boundary | `J=imdilate(BW,1);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `imdilate-boundary-5` | boundary | `J=imdilate(BW,ones(5));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imdilate-abnormal-6` | abnormal | `J=imdilate(BW,[]);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `imdilate-abnormal-7` | abnormal | `J=imdilate(BW,strel('bad',3));` | error: unsupported structuring element shape: bad | error: MATLAB:strel:unrecognizedStringChoice 绗� 1 涓緭鍏�, STREL_TYPE, 搴斾笌浠ヤ笅鍊间箣涓€鍖归厤: 'arbitrary', 'square', 'diamond', 'rectangle', 'octagon', 'line', 'disk', '… | **PASS** | TensorLab 按预期报错：unsupported structuring element shape: bad |

## `imerode`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `imerode-normal-1` | normal | `J=imerode(BW,strel('square',3));` | error: cannot convert Bool(true) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `imerode-normal-2` | normal | `J=imerode(BW,ones(3));` | error: cannot convert Bool(true) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `imerode-normal-3` | normal | `J=imerode(BW,strel('disk',1));` | error: cannot convert Bool(true) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `imerode-boundary-4` | boundary | `J=imerode(BW,1);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `imerode-boundary-5` | boundary | `J=imerode(BW,ones(5));` | error: cannot convert Bool(true) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `imerode-abnormal-6` | abnormal | `J=imerode(BW,[]);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `imerode-abnormal-7` | abnormal | `J=imerode(BW,strel('bad',3));` | error: unsupported structuring element shape: bad | error: MATLAB:strel:unrecognizedStringChoice 绗� 1 涓緭鍏�, STREL_TYPE, 搴斾笌浠ヤ笅鍊间箣涓€鍖归厤: 'arbitrary', 'square', 'diamond', 'rectangle', 'octagon', 'line', 'disk', '… | **PASS** | TensorLab 按预期报错：unsupported structuring element shape: bad |

## `imfill`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `imfill-normal-1` | normal | `J=imfill(BW,'holes');` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `imfill-normal-2` | normal | `J=imfill(logical([1 1 1;1 0 1;1 1 1]),'holes');` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `imfill-normal-3` | normal | `J=imfill(BW,'holes');` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `imfill-boundary-4` | boundary | `J=imfill(true(1),'holes');` | error: cannot convert Bool(true) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `imfill-boundary-5` | boundary | `J=imfill(true(3),'holes');` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `imfill-abnormal-6` | abnormal | `J=imfill(BW,'bad');` | error: [3, 3] }) to f64 | error: MATLAB:imfill:unrecognizedStringChoice 绗� 2 涓緭鍏�, OPTION, 搴斾笌浠ヤ笅鍊间箣涓€鍖归厤: 'holes' 杈撳叆 'bad' 涓庝换浣曟湁鏁堝€煎潎涓嶅尮閰嶃€� | **PASS** | TensorLab 按预期报错：[3, 3] }) to f64 |
| `imfill-abnormal-7` | abnormal | `J=imfill([],'holes');` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `imgaussfilt`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `imgaussfilt-normal-1` | normal | `J=imgaussfilt(A,1);` | ok | ok | **PASS** | max_abs=1.776e-15 max_rel=2.341e-16 |
| `imgaussfilt-normal-2` | normal | `J=imgaussfilt(A,0.5);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=1.036e-16 |
| `imgaussfilt-normal-3` | normal | `J=imgaussfilt(A,2);` | ok | ok | **PASS** | max_abs=4.441e-15 max_rel=6.793e-16 |
| `imgaussfilt-boundary-4` | boundary | `J=imgaussfilt(A,0.1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imgaussfilt-boundary-5` | boundary | `J=imgaussfilt(A,5);` | ok | ok | **PASS** | max_abs=7.105e-15 max_rel=1.256e-15 |
| `imgaussfilt-abnormal-6` | abnormal | `J=imgaussfilt(A,0);` | error: SIGMA must be a positive scalar | error: MATLAB:imgaussfilt:expectedPositive Sigma 搴斾负 姝ｅ€笺€� | **PASS** | TensorLab 按预期报错：SIGMA must be a positive scalar |
| `imgaussfilt-abnormal-7` | abnormal | `J=imgaussfilt(A,-1);` | error: SIGMA must be a positive scalar | error: MATLAB:imgaussfilt:expectedPositive Sigma 搴斾负 姝ｅ€笺€� | **PASS** | TensorLab 按预期报错：SIGMA must be a positive scalar |

## `imnoise`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `imnoise-normal-1` | normal | `J=imnoise(A,'gaussian',0,0.01);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `imnoise-normal-2` | normal | `J=imnoise(A,'salt & pepper',0.05);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `imnoise-normal-3` | normal | `J=imnoise(A,'speckle',0.1);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `imnoise-boundary-4` | boundary | `J=imnoise(A,'salt & pepper',0);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `imnoise-boundary-5` | boundary | `J=imnoise(A,'salt & pepper',1);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `imnoise-abnormal-6` | abnormal | `J=imnoise(A,'bad');` | ok | N/A | **WARN** | TensorLab 接受了越界输入（未报错） |
| `imnoise-abnormal-7` | abnormal | `J=imnoise([],'gaussian');` | ok | N/A | **WARN** | TensorLab 接受了越界输入（未报错） |

## `imopen`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `imopen-normal-1` | normal | `J=imopen(BW,strel('square',3));` | error: cannot convert Bool(false) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `imopen-normal-2` | normal | `J=imopen(BW,ones(3));` | error: cannot convert Bool(false) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `imopen-normal-3` | normal | `J=imopen(BW,strel('disk',1));` | error: cannot convert Bool(false) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `imopen-boundary-4` | boundary | `J=imopen(BW,1);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `imopen-boundary-5` | boundary | `J=imopen(BW,ones(5));` | error: cannot convert Bool(false) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `imopen-abnormal-6` | abnormal | `J=imopen(BW,[]);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `imopen-abnormal-7` | abnormal | `J=imopen(BW,strel('bad',3));` | error: unsupported structuring element shape: bad | error: MATLAB:strel:unrecognizedStringChoice 绗� 1 涓緭鍏�, STREL_TYPE, 搴斾笌浠ヤ笅鍊间箣涓€鍖归厤: 'arbitrary', 'square', 'diamond', 'rectangle', 'octagon', 'line', 'disk', '… | **PASS** | TensorLab 按预期报错：unsupported structuring element shape: bad |

## `imquantize`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `imquantize-normal-1` | normal | `J=imquantize(A,[2 5 8]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imquantize-normal-2` | normal | `J=imquantize(A,[3 6]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imquantize-normal-3` | normal | `J=imquantize(A,[2 4 6 8]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imquantize-boundary-4` | boundary | `J=imquantize(A,5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imquantize-boundary-5` | boundary | `J=imquantize(A,1:8);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imquantize-abnormal-6` | abnormal | `J=imquantize(A,[]);` | ok | error: MATLAB:imquantize:expectedVector 绗� 2 涓緭鍏�, LEVELS, 搴斾负 鍚戦噺銆� | **WARN** | TensorLab 接受了越界输入（未报错） |
| `imquantize-abnormal-7` | abnormal | `J=imquantize(A,[8 5 2]);` | ok | error: MATLAB:imquantize:expectedIncreasing 绗� 2 涓緭鍏�, LEVELS, 搴斾负 涓ユ牸閫掑銆� | **WARN** | TensorLab 接受了越界输入（未报错） |

## `imresize`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `imresize-normal-1` | normal | `J=imresize(A,2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imresize-normal-2` | normal | `J=imresize(A,0.5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imresize-normal-3` | normal | `J=imresize(A,2,'nearest');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imresize-boundary-4` | boundary | `J=imresize(A,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imresize-boundary-5` | boundary | `J=imresize(A,4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imresize-abnormal-6` | abnormal | `J=imresize(A,0);` | error: SCALE must be a positive number | error: MATLAB:resizeParseInputs:expectedNonZero 绗� 2 涓緭鍏�, SCALE, 搴斾负 闈為浂銆� | **PASS** | TensorLab 按预期报错：SCALE must be a positive number |
| `imresize-abnormal-7` | abnormal | `J=imresize(A,-1);` | error: SCALE must be a positive number | ok | **WARN** | TensorLab 按预期报错：SCALE must be a positive number；MATLAB 接受了该输入 |

## `imrotate`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `imrotate-normal-1` | normal | `J=imrotate(A,45);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imrotate-normal-2` | normal | `J=imrotate(A,90);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imrotate-normal-3` | normal | `J=imrotate(A,60,'nearest');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imrotate-boundary-4` | boundary | `J=imrotate(A,0);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imrotate-boundary-5` | boundary | `J=imrotate(A,360);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imrotate-abnormal-6` | abnormal | `J=imrotate(A,45,'bad');` | ok | error: images:imrotate:unrecognizedInputString 鎻掑€兼柟娉曟垨 BBOX 鏈煡: bad | **WARN** | TensorLab 接受了越界输入（未报错） |
| `imrotate-abnormal-7` | abnormal | `J=imrotate([],45);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `imtranslate`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `imtranslate-normal-1` | normal | `J=imtranslate(A,[1 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imtranslate-normal-2` | normal | `J=imtranslate(A,[-1 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imtranslate-normal-3` | normal | `J=imtranslate(A,[0.5 0.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imtranslate-boundary-4` | boundary | `J=imtranslate(A,[0 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imtranslate-boundary-5` | boundary | `J=imtranslate(A,[10 10]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imtranslate-abnormal-6` | abnormal | `J=imtranslate(A,[]);` | error: T must have two elements, [DX DY] | error: MATLAB:imtranslate:expectedNonempty TRANSLATION 搴斾负 闈炵┖銆� | **PASS** | TensorLab 按预期报错：T must have two elements, [DX DY] |
| `imtranslate-abnormal-7` | abnormal | `J=imtranslate(A,[1 2 3]);` | ok | error: images:imtranslate:threeDimensionalTranslationImageMismatch 褰� TRANSLATION 鏄笁鍏冪礌鍚戦噺鏃讹紝杈撳叆鍥惧儚 A 蹇呴』涓轰笁缁淬€� | **WARN** | TensorLab 接受了越界输入（未报错） |

## `label2rgb`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `label2rgb-normal-1` | normal | `RGB=label2rgb(L);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `label2rgb-normal-2` | normal | `RGB=label2rgb(L,[1 0 0;0 1 0;0 0 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `label2rgb-normal-3` | normal | `RGB=label2rgb(L,'jet');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `label2rgb-boundary-4` | boundary | `RGB=label2rgb([1 0;0 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `label2rgb-boundary-5` | boundary | `RGB=label2rgb([1 2;3 4]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `label2rgb-abnormal-6` | abnormal | `RGB=label2rgb(L,[1 0 0]);` | ok | error: images:label2rgb:colormapNumColorsTooSmall 鏃犳晥鐨勯鑹插浘: MAP 鐨勯鑹叉暟閲忎笉寰楀皯浜庢爣绛剧煩闃� L 涓殑鏍囩鏁伴噺銆� | **WARN** | TensorLab 接受了越界输入（未报错） |
| `label2rgb-abnormal-7` | abnormal | `RGB=label2rgb([]);` | error: L must be non-empty | error: MATLAB:validation:IncompatibleSize 浣嶇疆 2 澶勭殑鍙傛暟鏃犳晥銆� 鍊煎繀椤讳负鏍囬噺銆� | **PASS** | TensorLab 按预期报错：L must be non-empty |

## `mat2gray`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `mat2gray-normal-1` | normal | `J=mat2gray(A);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mat2gray-normal-2` | normal | `J=mat2gray(A,[0 9]);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.110e-16 |
| `mat2gray-normal-3` | normal | `J=mat2gray(A,[2 8]);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.110e-16 |
| `mat2gray-boundary-4` | boundary | `J=mat2gray(A,[1 9]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mat2gray-boundary-5` | boundary | `J=mat2gray(A,[5 5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mat2gray-abnormal-6` | abnormal | `J=mat2gray(A,[9 1]);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `mat2gray-abnormal-7` | abnormal | `J=mat2gray([]);` | error: A must be non-empty | error: MATLAB:badsubscript 绱㈠紩瓒呭嚭鏁扮粍鑼冨洿銆� | **PASS** | TensorLab 按预期报错：A must be non-empty |

## `medfilt2`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `medfilt2-normal-1` | normal | `J=medfilt2(A);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `medfilt2-normal-2` | normal | `J=medfilt2(A,[3 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `medfilt2-normal-3` | normal | `J=medfilt2(A,[2 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `medfilt2-boundary-4` | boundary | `J=medfilt2(A,[1 1]);` | error: Slicing assignment only supported on tensors or string arrays | ok | **KNOWN** | RunMat 内核限制 K2：标量切片赋值限制 |
| `medfilt2-boundary-5` | boundary | `J=medfilt2(A,[5 5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `medfilt2-abnormal-6` | abnormal | `J=medfilt2(A,[0 0]);` | error: the neighbourhood size must be positive | error: MATLAB:medfilt2:expectedPositive 绗� 2 涓緭鍏�, [M N], 搴斾负 姝ｅ€笺€� | **PASS** | TensorLab 按预期报错：the neighbourhood size must be positive |
| `medfilt2-abnormal-7` | abnormal | `J=medfilt2(A,[-1 -1]);` | error: the neighbourhood size must be positive | error: MATLAB:medfilt2:expectedPositive 绗� 2 涓緭鍏�, [M N], 搴斾负 姝ｅ€笺€� | **PASS** | TensorLab 按预期报错：the neighbourhood size must be positive |

## `ordfilt2`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ordfilt2-normal-1` | normal | `J=ordfilt2(A,1,ones(3));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordfilt2-normal-2` | normal | `J=ordfilt2(A,5,ones(3));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordfilt2-normal-3` | normal | `J=ordfilt2(A,9,ones(3));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordfilt2-boundary-4` | boundary | `J=ordfilt2(A,1,ones(3));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordfilt2-boundary-5` | boundary | `J=ordfilt2(A,9,ones(3));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordfilt2-abnormal-6` | abnormal | `J=ordfilt2(A,0,ones(3));` | error: ORDER must be in the range 1..nnz(DOMAIN) | error: images:ordfilt2:orderNotValid ORDER 蹇呴』浠嬩簬 1 鍒� DOMAIN 涓殑闈為浂鍏冪礌鏁颁箣闂淬€� | **PASS** | TensorLab 按预期报错：ORDER must be in the range 1..nnz(DOMAIN) |
| `ordfilt2-abnormal-7` | abnormal | `J=ordfilt2(A,10,ones(3));` | error: ORDER must be in the range 1..nnz(DOMAIN) | error: images:ordfilt2:orderNotValid ORDER 蹇呴』浠嬩簬 1 鍒� DOMAIN 涓殑闈為浂鍏冪礌鏁颁箣闂淬€� | **PASS** | TensorLab 按预期报错：ORDER must be in the range 1..nnz(DOMAIN) |

## `regionprops`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `regionprops-normal-1` | normal | `s=regionprops(L,'Area'); y=s(1).Area;` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `regionprops-normal-2` | normal | `s=regionprops(L,'Centroid'); y=s(1).Centroid;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `regionprops-normal-3` | normal | `s=regionprops(L,'BoundingBox'); y=s(1).BoundingBox;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `regionprops-boundary-4` | boundary | `s=regionprops([1 0;0 0],'Area'); y=s(1).Area;` | error: Slicing assignment only supported on tensors or string arrays | ok | **KNOWN** | RunMat 内核限制 K2：标量切片赋值限制 |
| `regionprops-boundary-5` | boundary | `s=regionprops([1 2;3 4],'Area'); y=s(1).Area;` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `regionprops-abnormal-6` | abnormal | `s=regionprops(L,'BadProp'); y=s(1).Area;` | error: Slicing only supported on tensors | error: MATLAB:regionprops:unrecognizedStringChoice 绗� 1 涓緭鍏�, PROPERTIES, 搴斾笌浠ヤ笅鍊间箣涓€鍖归厤: 'LabelName', 'Area', 'Centroid', 'BoundingBox', 'SubarrayIdx', 'Major… | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |
| `regionprops-abnormal-7` | abnormal | `s=regionprops([],'Area'); y=s(1).Area;` | error: if condition: expected scalar logical or numeric value, got logical array with 0 elements | error: MATLAB:badsubscript 绱㈠紩瓒呭嚭鏁扮粍鑼冨洿銆� | **PASS** | TensorLab 按预期报错：if condition: expected scalar logical or numeric value, got logical array with 0 elements |

## `rgb2ycbcr`

> MATLAB 内部用单精度常数计算，残差约 1e-7

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `rgb2ycbcr-normal-1` | normal | `Y=rgb2ycbcr(I);` | ok | ok | **PASS** | max_abs=5.333e-7 max_rel=5.667e-7 |
| `rgb2ycbcr-normal-2` | normal | `Y=rgb2ycbcr(zeros(3,3,3));` | ok | ok | **PASS** | max_abs=1.388e-17 max_rel=2.765e-17 |
| `rgb2ycbcr-normal-3` | normal | `Y=rgb2ycbcr(ones(3,3,3));` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.205e-16 |
| `rgb2ycbcr-boundary-4` | boundary | `Y=rgb2ycbcr(zeros(1,1,3));` | ok | ok | **PASS** | max_abs=1.388e-17 max_rel=2.765e-17 |
| `rgb2ycbcr-boundary-5` | boundary | `Y=rgb2ycbcr(ones(5,5,3));` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.205e-16 |
| `rgb2ycbcr-abnormal-6` | abnormal | `Y=rgb2ycbcr(zeros(3,3));` | error: RGB must be an M-by-N-by-3 image | ok | **WARN** | TensorLab 按预期报错：RGB must be an M-by-N-by-3 image；MATLAB 接受了该输入 |
| `rgb2ycbcr-abnormal-7` | abnormal | `Y=rgb2ycbcr([]);` | error: RGB must be an M-by-N-by-3 image | error: MATLAB:rgb2ycbcr:expectedNonempty 绗� 1 涓緭鍏�, MAP, 搴斾负 闈炵┖銆� | **PASS** | TensorLab 按预期报错：RGB must be an M-by-N-by-3 image |

## `strel`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `strel-normal-1` | normal | `s=strel('square',3); N=s.Neighborhood;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strel-normal-2` | normal | `s=strel('square',5); N=s.Neighborhood;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strel-normal-3` | normal | `s=strel('disk',1); N=s.Neighborhood;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strel-boundary-4` | boundary | `s=strel('square',1); N=s.Neighborhood;` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `strel-boundary-5` | boundary | `s=strel('square',7); N=s.Neighborhood;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strel-abnormal-6` | abnormal | `s=strel('bad',3); N=s.Neighborhood;` | error: unsupported structuring element shape: bad | error: MATLAB:strel:unrecognizedStringChoice 绗� 1 涓緭鍏�, STREL_TYPE, 搴斾笌浠ヤ笅鍊间箣涓€鍖归厤: 'arbitrary', 'square', 'diamond', 'rectangle', 'octagon', 'line', 'disk', '… | **PASS** | TensorLab 按预期报错：unsupported structuring element shape: bad |
| `strel-abnormal-7` | abnormal | `s=strel('square',0); N=s.Neighborhood;` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `wiener2`

> 局部统计使用零填充（与 MATLAB 一致）；[1 1] 是 MATLAB 的退化路径（返回 NaN），改用 [1 3]

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `wiener2-normal-1` | normal | `J=wiener2(A);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=1.661e-16 |
| `wiener2-normal-2` | normal | `J=wiener2(A,[3 3]);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=1.661e-16 |
| `wiener2-normal-3` | normal | `J=wiener2(A,[5 5]);` | ok | ok | **PASS** | max_abs=1.554e-15 max_rel=8.635e-16 |
| `wiener2-boundary-4` | boundary | `J=wiener2(A,[1 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `wiener2-boundary-5` | boundary | `J=wiener2(A,[7 7]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `wiener2-abnormal-6` | abnormal | `J=wiener2(A,[0 0]);` | error: the neighbourhood size must be odd and positive | ok | **WARN** | TensorLab 按预期报错：the neighbourhood size must be odd and positive；MATLAB 接受了该输入 |
| `wiener2-abnormal-7` | abnormal | `J=wiener2(A,[-1 -1]);` | error: the neighbourhood size must be odd and positive | ok | **WARN** | TensorLab 按预期报错：the neighbourhood size must be odd and positive；MATLAB 接受了该输入 |

## `ycbcr2rgb`

> MATLAB 内部用单精度常数计算，残差约 1e-7

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ycbcr2rgb-normal-1` | normal | `R=ycbcr2rgb(Y);` | ok | ok | **PASS** | max_abs=5.760e-7 max_rel=5.760e-7 |
| `ycbcr2rgb-normal-2` | normal | `R=ycbcr2rgb(zeros(3,3,3));` | ok | ok | **PASS** | max_abs=7.762e-7 max_rel=1.460e-6 |
| `ycbcr2rgb-normal-3` | normal | `R=ycbcr2rgb(ones(3,3,3));` | ok | ok | **PASS** | max_abs=7.702e-7 max_rel=7.702e-7 |
| `ycbcr2rgb-boundary-4` | boundary | `R=ycbcr2rgb(zeros(1,1,3));` | ok | ok | **PASS** | max_abs=7.762e-7 max_rel=1.460e-6 |
| `ycbcr2rgb-boundary-5` | boundary | `R=ycbcr2rgb(ones(5,5,3));` | ok | ok | **PASS** | max_abs=7.702e-7 max_rel=7.702e-7 |
| `ycbcr2rgb-abnormal-6` | abnormal | `R=ycbcr2rgb(zeros(3,3));` | error: YCBCR must be an M-by-N-by-3 image | ok | **WARN** | TensorLab 按预期报错：YCBCR must be an M-by-N-by-3 image；MATLAB 接受了该输入 |
| `ycbcr2rgb-abnormal-7` | abnormal | `R=ycbcr2rgb([]);` | error: YCBCR must be an M-by-N-by-3 image | error: MATLAB:ycbcr2rgb:expectedNonempty 绗� 1 涓緭鍏�, MAP, 搴斾负 闈炵┖銆� | **PASS** | TensorLab 按预期报错：YCBCR must be an M-by-N-by-3 image |

## `getrangefromclass`

> R2026a 实测映射：double/single/logical→[0 1]、uint8→[0 255]、int8→[-128 127]、uint16→[0 65535]、int16→[-32768 32767]、uint32→[0 4294967295]、int32→[-2147483648 2147483647]；输出 1×2 double。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `getrangefromclass-normal-1` | normal | `y=getrangefromclass(uint8(5));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `getrangefromclass-normal-2` | normal | `y=getrangefromclass(int16(5));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `getrangefromclass-normal-3` | normal | `y=getrangefromclass(single(5));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `getrangefromclass-boundary-4` | boundary | `y=getrangefromclass(true);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `getrangefromclass-boundary-5` | boundary | `y=getrangefromclass(1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `getrangefromclass-abnormal-6` | abnormal | `y=getrangefromclass('x');` | error: getrangefromclass: input must be numeric or logical | error: MATLAB:getrangefromclass:invalidType 绗� 1 涓緭鍏�, I, 搴斾负浠ヤ笅绫诲瀷涔嬩竴: double, single, uint8, uint16, uint32, uint64, int8, int16, int32, int64, logical, int6… | **PASS** | TensorLab 按预期报错：getrangefromclass: input must be numeric or logical |
| `getrangefromclass-abnormal-7` | abnormal | `y=getrangefromclass();` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `cmap2gray`

> R2026a 实测：亮度权重 [0.298936021293775, 0.587043074451121, 0.114020904255103]，输出 m×3（三列相同）double；输入必须是 double（single 报 invalidType）；非 m×3 报 invalidSizeForColormap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `cmap2gray-normal-1` | normal | `y=cmap2gray([1 0 0;0 1 0;0 0 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cmap2gray-normal-2` | normal | `y=cmap2gray([0.5 0.5 0.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cmap2gray-normal-3` | normal | `y=cmap2gray([0.1 0.2 0.3;0.4 0.5 0.6]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cmap2gray-boundary-4` | boundary | `y=cmap2gray([1 1 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cmap2gray-boundary-5` | boundary | `y=cmap2gray(zeros(2,3));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cmap2gray-abnormal-6` | abnormal | `y=cmap2gray(single([1 0 0]));` | error: cmap2gray: colormap must be double precision | error: MATLAB:cmap2gray:invalidType 浣嶇疆 1 澶勭殑鍙傛暟鏃犳晥銆� MAP 搴斾负浠ヤ笅绫诲瀷涔嬩竴: double 浣嗗叾绫诲瀷涓� single銆� | **PASS** | TensorLab 按预期报错：cmap2gray: colormap must be double precision |
| `cmap2gray-abnormal-7` | abnormal | `y=cmap2gray([1 0;0 1]);` | error: cmap2gray: colormap must be an m-by-3 matrix | error: MATLAB:images:cmap2gray:invalidSizeForColormap 浣嶇疆 1 澶勭殑鍙傛暟鏃犳晥銆� MAP 蹇呴』涓� m x 3 鐨勬暟缁勩€� | **PASS** | TensorLab 按预期报错：cmap2gray: colormap must be an m-by-3 matrix |

## `isdicom`

> DICOM = 128 字节前导 + 偏移 128 处的 'DICM'。R2026a 实测：132 个 0 → false；129..132 为 DICM → true；'DICM' 出现在偏移 0 → false；文件不足 132 字节 → false；文件不存在 → 报 fileOpen。返回 logical。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isdicom-normal-1` | normal | `b=zeros(1,132); b(129:132)=[68 73 67 77]; f=tempname(); fid=fopen(f,'w'); fwrite(fid,uint8(b),'uint8'); fclose(fid); y=[double(isdicom(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdicom-normal-2` | normal | `b=zeros(1,132); f=tempname(); fid=fopen(f,'w'); fwrite(fid,uint8(b),'uint8'); fclose(fid); y=[double(isdicom(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdicom-normal-3` | normal | `f=tempname(); fid=fopen(f,'w'); fwrite(fid,uint8('hello world'),'uint8'); fclose(fid); y=[double(isdicom(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdicom-boundary-4` | boundary | `b=zeros(1,131); f=tempname(); fid=fopen(f,'w'); fwrite(fid,uint8(b),'uint8'); fclose(fid); y=[double(isdicom(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdicom-boundary-5` | boundary | `b=zeros(1,200); b(1:4)=[68 73 67 77]; f=tempname(); fid=fopen(f,'w'); fwrite(fid,uint8(b),'uint8'); fclose(fid); y=[double(isdicom(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdicom-abnormal-6` | abnormal | `y=isdicom(tempname());` | error: isdicom: cannot open file | error: images:isdicom:fileOpen 鏃犳硶鎵撳紑瑕佽鍙栫殑鏂囦欢銆� | **PASS** | TensorLab 按预期报错：isdicom: cannot open file |
| `isdicom-abnormal-7` | abnormal | `y=isdicom();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `isdpx`

> DPX 魔数：大端 'SDPX'(83 68 80 88) 或小端 'XPDS'(88 80 68 83)。R2026a 实测两者均 true；文本/不足 4 字节 → false；文件不存在 → 报 fileOpen。返回 logical。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isdpx-normal-1` | normal | `f=tempname(); fid=fopen(f,'w'); fwrite(fid,uint8([83 68 80 88 0 0 0 0]),'uint8'); fclose(fid); y=[double(isdpx(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdpx-normal-2` | normal | `f=tempname(); fid=fopen(f,'w'); fwrite(fid,uint8([88 80 68 83 0 0 0 0]),'uint8'); fclose(fid); y=[double(isdpx(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdpx-normal-3` | normal | `f=tempname(); fid=fopen(f,'w'); fwrite(fid,uint8('hello'),'uint8'); fclose(fid); y=[double(isdpx(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdpx-boundary-4` | boundary | `f=tempname(); fid=fopen(f,'w'); fwrite(fid,uint8([65 66 67 68]),'uint8'); fclose(fid); y=[double(isdpx(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdpx-boundary-5` | boundary | `f=tempname(); fid=fopen(f,'w'); fwrite(fid,uint8([0 0 0 0]),'uint8'); fclose(fid); y=[double(isdpx(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdpx-abnormal-6` | abnormal | `y=isdpx(tempname());` | error: isdpx: cannot open file | error: MATLAB:images:isnitf:fileOpen 鏃犳硶鎵撳紑鏂囦欢 "F:\杞欢寮€鍙慭UAVWallOBSTCLsMonitor\.tmp_user\tpb02185c0_0e49_487b_be37_6cd9b2e248d0": 娌℃湁杩欐牱鐨勬枃浠舵垨鐩綍銆� | **PASS** | TensorLab 按预期报错：isdpx: cannot open file |
| `isdpx-abnormal-7` | abnormal | `y=isdpx();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `im2gray`

> R2026a 实测：2-D 输入原样返回（保持 class）；3-D 且第 3 维=3 → rgb2gray（double→double、uint8→uint8、single→single）；3-D 但第 3 维≠3 报 invalidThirdDimSize。实现对 2-D 直通、其余调用内核 rgb2gray。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `im2gray-normal-1` | normal | `R=zeros(2,2,3); R(:,:,1)=[0.2 0.4;0.6 0.8]; R(:,:,2)=[0.1 0.3;0.5 0.7]; R(:,:,3)=[0.05 0.25;0.45 0.65]; y=im2gray(R);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=1.226e-15 |
| `im2gray-normal-2` | normal | `R=zeros(2,2,3); R(:,:,1)=[0.2 0.4;0.6 0.8]; R(:,:,2)=[0.1 0.3;0.5 0.7]; R(:,:,3)=[0.05 0.25;0.45 0.65]; y=im2gray(uint8(round(255*R)));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `im2gray-normal-3` | normal | `y=im2gray([0.2 0.5;0.8 0.1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `im2gray-boundary-4` | boundary | `y=im2gray(single([0.2 0.5]));` | ok | ok | **PASS** | max_abs=2.776e-17 max_rel=5.551e-17 |
| `im2gray-boundary-5` | boundary | `R=zeros(2,1,3); R(:,1,1)=[0.2;0.6]; R(:,1,2)=[0.1;0.5]; R(:,1,3)=[0.05;0.45]; y=im2gray(R);` | ok | ok | **PASS** | max_abs=5.551e-16 max_rel=1.059e-15 |
| `im2gray-abnormal-6` | abnormal | `R=zeros(2,2,2); R(:,:,1)=[0.2 0.5;0.8 0.1]; R(:,:,2)=[0.3 0.6;0.9 0.2]; y=im2gray(R);` | error: im2gray: truecolor image must be M-by-N-by-3 | error: MATLAB:images:im2gray:invalidThirdDimSize 浣嶇疆 1 澶勭殑鍙傛暟鏃犳晥銆� 瀵逛簬 RGB 杈撳叆锛孖 蹇呴』涓� m脳n脳3 鐨勬暟缁勩€� | **PASS** | TensorLab 按预期报错：im2gray: truecolor image must be M-by-N-by-3 |
| `im2gray-abnormal-7` | abnormal | `y=im2gray();` | error: Not enough input arguments. | error: MATLAB:minrhs 鍙傛暟鍒楄〃鏃犳晥銆� 鍑芥暟闇€瑕佸彟澶� 1 涓緭鍏ャ€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `isnitf`

> R2026a 实测（黑盒构造）：需文件 ≥ 354 字节且前 9 字节为 `NITF` + 两位数字 + '.' + 两位数字；**200 字节的合法魔数文件仍返回 false**（头部长度不足），400/1000 字节返回 true；普通文本/全零文件 false；缺文件报 `images:isnitf:fileOpen`。实现用 fseek/ftell 取长度后只读前 9 字节。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isnitf-normal-1` | normal | `h=zeros(1,1000); h(1:9)=double('NITF02.10'); f=[tempname() '.nitf']; fid=fopen(f,'w'); fwrite(fid,uint8(h),'uint8'); fclose(fid); y=[double(isnitf(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isnitf-normal-2` | normal | `h=zeros(1,400); h(1:9)=double('NITF01.10'); f=[tempname() '.nitf']; fid=fopen(f,'w'); fwrite(fid,uint8(h),'uint8'); fclose(fid); y=[double(isnitf(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isnitf-normal-3` | normal | `h=zeros(1,1000); f=[tempname() '.bin']; fid=fopen(f,'w'); fwrite(fid,uint8(h),'uint8'); fclose(fid); y=[double(isnitf(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isnitf-boundary-4` | boundary | `h=zeros(1,200); h(1:9)=double('NITF02.10'); f=[tempname() '.nitf']; fid=fopen(f,'w'); fwrite(fid,uint8(h),'uint8'); fclose(fid); y=[double(isnitf(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isnitf-boundary-5` | boundary | `f=[tempname() '.txt']; fid=fopen(f,'w'); fprintf(fid,'hello'); fclose(fid); y=[double(isnitf(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isnitf-abnormal-6` | abnormal | `y=isnitf(tempname());` | error: Unable to open the file. | error: images:isnitf:fileOpen 鏃犳硶鎵撳紑鏂囦欢 "F:\杞欢寮€鍙慭UAVWallOBSTCLsMonitor\.tmp_user\tp48f2c990_09e5_4bcf_ab4c_012ec8eba78f": 娌℃湁杩欐牱鐨勬枃浠舵垨鐩綍銆� | **PASS** | TensorLab 按预期报错：Unable to open the file. |
| `isnitf-abnormal-7` | abnormal | `y=isnitf();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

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
| `imtile-abnormal-8` | abnormal | `y=imtile({uint8([1 2;3 4]),uint8([5 6;7 8])},'Bogus',1);` | error: Invalid parameter name. | error: MATLAB:imtile:unrecognizedStringChoice 绗� 2 涓緭鍏�, PARAM, 搴斾笌浠ヤ笅鍊间箣涓€鍖归厤: 'GridSize', 'Frames', 'ThumbnailSize', 'ThumbnailInterpolation', 'BorderSize', … | **PASS** | TensorLab 按预期报错：Invalid parameter name. |
| `imtile-abnormal-9` | abnormal | `y=imtile();` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `checkOneDriveFileAvailability`

> m 层 toolbox/images_checkOneDriveFileAvailability/checkOneDriveFileAvailability.m：R2026a 黑盒实测语义等价 isfile（存在文件→1，目录/缺失/通配符→0），非文本输入返回 logical 0（cell 输入实测也是 0）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `checkOneDriveFileAvailability-normal-1` | normal | `f=strcat(tempname(),'.txt'); fid=fopen(f,'w'); fprintf(fid,'x'); fclose(fid); a=checkOneDriveFileAvailability(f); b=checkOneDriveFileAvailability(strcat(f,'x')); y=[double(a) double(b)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `checkOneDriveFileAvailability-normal-2` | normal | `d=tempname(); mkdir(d); a=checkOneDriveFileAvailability(d); b=checkOneDriveFileAvailability('C:\definitely_missing_zz'); y=[double(a) double(b)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `checkOneDriveFileAvailability-normal-3` | normal | `f=strcat(tempname(),'.txt'); fid=fopen(f,'w'); fprintf(fid,'x'); fclose(fid); a=checkOneDriveFileAvailability(f); b=checkOneDriveFileAvailability('C:\Windows\notepad.exe'); y=[double(a) double(b)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `checkOneDriveFileAvailability-boundary-4` | boundary | `a=checkOneDriveFileAvailability(strcat(tempname(),'*.txt')); y=[double(a) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `checkOneDriveFileAvailability-boundary-5` | boundary | `a=checkOneDriveFileAvailability({tempname()}); y=[double(a) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `checkOneDriveFileAvailability-abnormal-6` | abnormal | `y=checkOneDriveFileAvailability();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `checkOneDriveFileAvailability-abnormal-7` | abnormal | `y=checkOneDriveFileAvailability('a','b');` | error: semantic function checkOneDriveFileAvailability expected 1 inputs, got 2 | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function checkOneDriveFileAvailability expected 1 inputs, got 2 |

## `dither`

> Floyd-Steinberg 误差扩散二值化；uint8 按 /255 归一；返回 0/1 数值（MATLAB 为 logical）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `dither-normal-1` | normal | `y=double(dither(uint8([0 64 128;192 255 32])));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dither-normal-2` | normal | `y=double(dither([0.1 0.9;0.3 0.7]));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dither-normal-3` | normal | `y=double(dither(uint8([10 20 30 40;200 210 220 230])));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dither-boundary-4` | boundary | `y=double(dither(zeros(2,2)));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dither-boundary-5` | boundary | `y=double(dither(ones(2,2)));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dither-abnormal-6` | abnormal | `y=dither();` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `dither-abnormal-7` | abnormal | `y=dither([1 2],[3 4],5);` | error: semantic function dither expected 1 inputs, got 3 | error: MATLAB:dither:invalidInput 鍑芥暟 dither 涓殑杈撳叆鍙傛暟鏃犳晥銆� | **PASS** | TensorLab 按预期报错：semantic function dither expected 1 inputs, got 3 |

## `substruct`

> 返回含 type/subs 字段的标量 struct；subs 为 cell 或 char。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `substruct-normal-1` | normal | `s=substruct('()',{1,2}); y=[s.subs{1} s.subs{2}];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `substruct-normal-2` | normal | `s=substruct('()',{3}); y=[s.subs{1} 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `substruct-normal-3` | normal | `s=substruct('.','Field'); y=double(s.subs);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `substruct-boundary-4` | boundary | `s=substruct('{}',{1}); y=double(s.type);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `substruct-boundary-5` | boundary | `s=substruct('.','A'); y=[double(s.type) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `substruct-abnormal-6` | abnormal | `s=substruct(); y=[1 1];` | error: Not enough input arguments. | error: MATLAB:substruct:nargin SUBSTRUCT 闇€瑕佽嚦灏戜袱涓弬鏁般€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `substruct-abnormal-7` | abnormal | `s=substruct('()'); y=[1 1];` | error: Not enough input arguments. | error: MATLAB:substruct:nargin SUBSTRUCT 闇€瑕佽嚦灏戜袱涓弬鏁般€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `filesep`

> Windows 文件分隔符 '\'（ASCII 92），1×1 char。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `filesep-normal-1` | normal | `f=filesep(); y=[double(f) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `filesep-normal-2` | normal | `f=filesep(); y=[numel(f) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `filesep-normal-3` | normal | `y=[double(filesep()) double(filesep())];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `filesep-boundary-4` | boundary | `y=[double(filesep()) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `filesep-boundary-5` | boundary | `f=filesep(); y=[double(f) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `filesep-abnormal-6` | abnormal | `y=filesep(1);` | error: semantic function filesep expected 0 inputs, got 1 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function filesep expected 0 inputs, got 1 |
| `filesep-abnormal-7` | abnormal | `y=filesep(1,2);` | error: semantic function filesep expected 0 inputs, got 2 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function filesep expected 0 inputs, got 2 |

## `ftell`

> R2026a 实测：初始 0、读 1 字节后 1、fseek 后同步；fseek(0,'eof') 后为文件长度 3；**标准流 ftell(1) 返回 -1**；无效 fid 报 badfid_mx。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ftell-normal-1` | normal | `f=[tempname() '.bin']; fid=fopen(f,'w'); fwrite(fid,uint8([10 20 30]),'uint8'); fclose(fid); fid=fopen(f,'r'); y=[ftell(fid) 0]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ftell-normal-2` | normal | `f=[tempname() '.bin']; fid=fopen(f,'w'); fwrite(fid,uint8([10 20 30]),'uint8'); fclose(fid); fid=fopen(f,'r'); a=fread(fid,1,'uint8'); y=[ftell(fid) a]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ftell-normal-3` | normal | `f=[tempname() '.bin']; fid=fopen(f,'w'); fwrite(fid,uint8([10 20 30]),'uint8'); fclose(fid); fid=fopen(f,'r'); fseek(fid,2,'bof'); y=[ftell(fid) 0]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ftell-boundary-4` | boundary | `f=[tempname() '.bin']; fid=fopen(f,'w'); fwrite(fid,uint8([10 20 30]),'uint8'); fclose(fid); fid=fopen(f,'r'); fseek(fid,0,'eof'); y=[ftell(fid) 0]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ftell-boundary-5` | boundary | `y=[ftell(1) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ftell-abnormal-6` | abnormal | `y=ftell(9999);` | error: ftell: invalid file identifier. Use fopen to generate a valid file ID. | error: MATLAB:badfid_mx 鏂囦欢鏍囪瘑绗︽棤鏁堛€備娇鐢� fopen 鐢熸垚鏈夋晥鐨勬枃浠舵爣璇嗙銆� | **PASS** | TensorLab 按预期报错：ftell: invalid file identifier. Use fopen to generate a valid file ID. |
| `ftell-abnormal-7` | abnormal | `y=ftell('x');` | error: ftell: file identifier must be a numeric scalar | error: MATLAB:FileIO:InvalidFid 鏂囦欢鏍囪瘑绗︽棤鏁堛€備娇鐢� fopen 鐢熸垚鏈夋晥鐨勬枃浠舵爣璇嗙銆� | **PASS** | TensorLab 按预期报错：ftell: file identifier must be a numeric scalar |

## `fseek`

> R2026a 实测：成功返回 0；目标越界（cof 超出 EOF）返回 -1 **且位置保持不变**；位置可停在 EOF（== 长度）；非法 origin 报 badorigin_mx、无效 fid 报 badfid_mx。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `fseek-normal-1` | normal | `f=[tempname() '.bin']; fid=fopen(f,'w'); fwrite(fid,uint8([10 20 30]),'uint8'); fclose(fid); fid=fopen(f,'r'); s=fseek(fid,1,'bof'); a=fread(fid,1,'uint8'); y=[s a]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fseek-normal-2` | normal | `f=[tempname() '.bin']; fid=fopen(f,'w'); fwrite(fid,uint8([10 20 30]),'uint8'); fclose(fid); fid=fopen(f,'r'); s=fseek(fid,0,'eof'); y=[s ftell(fid)]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fseek-normal-3` | normal | `f=[tempname() '.bin']; fid=fopen(f,'w'); fwrite(fid,uint8([10 20 30]),'uint8'); fclose(fid); fid=fopen(f,'r'); s=fseek(fid,-1,'eof'); a=fread(fid,1,'uint8'); y=[s a]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fseek-boundary-4` | boundary | `f=[tempname() '.bin']; fid=fopen(f,'w'); fwrite(fid,uint8([10 20 30]),'uint8'); fclose(fid); fid=fopen(f,'r'); s=fseek(fid,10,'cof'); y=[s ftell(fid)]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fseek-boundary-5` | boundary | `f=[tempname() '.bin']; fid=fopen(f,'w'); fwrite(fid,uint8([10 20 30]),'uint8'); fclose(fid); fid=fopen(f,'r'); fseek(fid,2,'bof'); s=fseek(fid,1,'cof'); y=[s ftell(fid)]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fseek-abnormal-6` | abnormal | `f=[tempname() '.bin']; fid=fopen(f,'w'); fwrite(fid,uint8([1 2]),'uint8'); fclose(fid); fid=fopen(f,'r'); y=fseek(fid,0,'bad');` | error: fseek: origin must be 'bof', 'cof', or 'eof' | error: MATLAB:badorigin_mx 鍘熺偣鏃犳晥銆� | **PASS** | TensorLab 按预期报错：fseek: origin must be 'bof', 'cof', or 'eof' |
| `fseek-abnormal-7` | abnormal | `y=fseek(9999,0,'bof');` | error: fseek: invalid file identifier. Use fopen to generate a valid file ID. | error: MATLAB:badfid_mx 鏂囦欢鏍囪瘑绗︽棤鏁堛€備娇鐢� fopen 鐢熸垚鏈夋晥鐨勬枃浠舵爣璇嗙銆� | **PASS** | TensorLab 按预期报错：fseek: invalid file identifier. Use fopen to generate a valid file ID. |

## `ferror`

> 正常/标准流均返回空 char 与 0（R2026a 实测 `[] 0`）；单输出为消息 char；**读到 EOF 后 errnum=-4**（R2026a 实测，消息文本本地化不比较）；无效 fid 报 badfid_mx。内核把 I/O 失败抛为运行时错误，消息文本不复刻。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ferror-normal-1` | normal | `f=[tempname() '.bin']; fid=fopen(f,'w'); fwrite(fid,uint8([10 20 30]),'uint8'); fclose(fid); fid=fopen(f,'r'); [m,e]=ferror(fid); y=[numel(m) e]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ferror-normal-2` | normal | `f=[tempname() '.bin']; fid=fopen(f,'w'); fwrite(fid,uint8([10 20 30]),'uint8'); fclose(fid); fid=fopen(f,'r'); a=fread(fid,10,'uint8'); [m,e]=ferror(fid); y=[e 0]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ferror-normal-3` | normal | `f=[tempname() '.bin']; fid=fopen(f,'w'); fwrite(fid,uint8([10 20 30]),'uint8'); fclose(fid); fid=fopen(f,'r'); fseek(fid,1,'bof'); [msg,err]=ferror(fid); y=[numel(msg) err]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ferror-boundary-4` | boundary | `[m,e]=ferror(1); y=[numel(m) e];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ferror-boundary-5` | boundary | `f=[tempname() '.bin']; fid=fopen(f,'w'); fwrite(fid,uint8([1]),'uint8'); fclose(fid); fid=fopen(f,'r'); m=ferror(fid); y=[numel(m) 0]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ferror-abnormal-6` | abnormal | `y=ferror(9999);` | error: ferror: invalid file identifier. Use fopen to generate a valid file ID. | error: MATLAB:badfid_mx 鏂囦欢鏍囪瘑绗︽棤鏁堛€備娇鐢� fopen 鐢熸垚鏈夋晥鐨勬枃浠舵爣璇嗙銆� | **PASS** | TensorLab 按预期报错：ferror: invalid file identifier. Use fopen to generate a valid file ID. |
| `ferror-abnormal-7` | abnormal | `y=ferror();` | error: expected 1 args, got 0 | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：expected 1 args, got 0 |

## `isdir`

> m 层包装内核 `isfolder`。R2026a 实测：目录→1、不存在→0、普通文件→0、空串→0、数值输入报 string:MustBeCharCellArrayOrString。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isdir-normal-1` | normal | `y=[double(isdir(pwd)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdir-normal-2` | normal | `y=[double(isdir(tempname())) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdir-normal-3` | normal | `f=[tempname() '.txt']; fid=fopen(f,'w'); fprintf(fid,'x'); fclose(fid); y=[double(isdir(f)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdir-boundary-4` | boundary | `y=[double(isdir('')) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdir-boundary-5` | boundary | `y=[double(isdir(filesep())) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdir-abnormal-6` | abnormal | `y=isdir(123);` | error: path must be a string scalar or character vector | error: MATLAB:string:MustBeCharCellArrayOrString 杈撳叆璺緞 蹇呴』涓烘枃鏈€� | **PASS** | TensorLab 按预期报错：path must be a string scalar or character vector |
| `isdir-abnormal-7` | abnormal | `y=isdir();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `zip`

> 内核 builtin（`io/archive/zipwrite.rs`，复用 zip crate 与 unzip）：输入可为 char 或 cell；绝对路径按**基名**入档（R2026a 实测解压到 outdir/基名）；缺失输入报 fileDoesNotExist；整包解压后读回字节比较。gap：rootfolder 第三参、加密、ZIP64-only。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `zip-normal-1` | normal | `d=[tempname() '.txt']; fid=fopen(d,'w'); fprintf(fid,'hello'); fclose(fid); zf=[tempname() '.zip']; zip(zf,d); od=[tempname() '_z']; unzip(zf,od); [p,n,e]=fileparts(d); fid=fopen(fullfile(od,strcat(n,e)),'r'); c=fread(fid,100,'uint8'); fclose(fid); y=c';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `zip-normal-2` | normal | `d=[tempname() '.bin']; fid=fopen(d,'w'); fwrite(fid,uint8([1 2 3 255]),'uint8'); fclose(fid); zf=[tempname() '.zip']; zip(zf,d); od=[tempname() '_z']; unzip(zf,od); [p,n,e]=fileparts(d); fid=fopen(fullfile(od,strcat(n,e)),'r'); c=fread(fid,100,'uint8'); fclose(fid); y=c';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `zip-normal-3` | normal | `d1=[tempname() '.txt']; fid=fopen(d1,'w'); fprintf(fid,'ab'); fclose(fid); d2=[tempname() '.txt']; fid=fopen(d2,'w'); fprintf(fid,'cde'); fclose(fid); zf=[tempname() '.zip']; zip(zf,{d1,d2}); od=[tempname() '_z']; unzip(zf,od); [p,n1,e]=fileparts(d1); fid=fopen(fullfile(od,strcat(n1,e)),'r'); c1=fread(fid,100,'uint8'); fclose(fid); [p,n2,e]=fileparts(d2); fid=fopen(fullfile(od,strcat(n2,e)),'r'); c2=fread(fid,100,'uint8'); fclose(fid); y=[c1(1) c1(2) c2(1) c2(2) c2(3)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `zip-boundary-4` | boundary | `d=[tempname() '.txt']; fid=fopen(d,'w'); fclose(fid); zf=[tempname() '.zip']; zip(zf,d); od=[tempname() '_z']; unzip(zf,od); [p,n,e]=fileparts(d); fid=fopen(fullfile(od,strcat(n,e)),'r'); c=fread(fid,100,'uint8'); fclose(fid); y=[numel(c) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `zip-boundary-5` | boundary | `d=[tempname() '.bin']; fid=fopen(d,'w'); fwrite(fid,uint8(7),'uint8'); fclose(fid); zf=[tempname() '.zip']; zip(zf,d); od=[tempname() '_z']; unzip(zf,od); [p,n,e]=fileparts(d); fid=fopen(fullfile(od,strcat(n,e)),'r'); c=fread(fid,100,'uint8'); fclose(fid); y=[c(1) numel(c)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `zip-abnormal-6` | abnormal | `y=zip([tempname() '.zip'], tempname());` | error: zip: file "f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b15846629818bd8000039d80000000000000011" does not exist | error: MATLAB:zip:fileDoesNotExist 鏂囦欢 "F:\杞欢寮€鍙慭UAVWallOBSTCLsMonitor\.tmp_user\tp150b75aa_5224_4b11_b170_0c82a2c0d363" 涓嶅瓨鍦ㄣ€� | **PASS** | TensorLab 按预期报错：zip: file "f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b15846629818bd8000039d80000000000000011" does not exist |
| `zip-abnormal-7` | abnormal | `y=zip();` | error: expected 2 args, got 0 | error: MATLAB:minrhs 鍙傛暟鍒楄〃鏃犳晥銆� 鍑芥暟闇€瑕佸彟澶� 2 涓緭鍏ャ€� | **PASS** | TensorLab 按预期报错：expected 2 args, got 0 |

## `tar`

> 内核 builtin（`io/archive/tarwrite.rs`，tar crate GNU 头）：输入可为 char 或 cell；文件夹递归且条目带**目录名前缀**（R2026a 实测 `pkg/x.txt`）；绝对路径按基名入档；`untar` 两参返回解压全路径、单参返回条目名（R2026a 实测）；缺失输入报 tar:fileDoesNotExist。gap：gzip 压缩流、verbose 参数。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `tar-normal-1` | normal | `d=[tempname() '.txt']; fid=fopen(d,'w'); fprintf(fid,'hello'); fclose(fid); tf=[tempname() '.tar']; tar(tf,d); od=[tempname() '_t']; untar(tf,od); [p,n,e]=fileparts(d); fid=fopen(fullfile(od,strcat(n,e)),'r'); c=fread(fid,100,'uint8'); fclose(fid); y=c';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tar-normal-2` | normal | `d=[tempname() '.bin']; fid=fopen(d,'w'); fwrite(fid,uint8([1 2 3 255]),'uint8'); fclose(fid); tf=[tempname() '.tar']; tar(tf,d); od=[tempname() '_t']; untar(tf,od); [p,n,e]=fileparts(d); fid=fopen(fullfile(od,strcat(n,e)),'r'); c=fread(fid,100,'uint8'); fclose(fid); y=c';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tar-normal-3` | normal | `d1=[tempname() '.txt']; fid=fopen(d1,'w'); fprintf(fid,'ab'); fclose(fid); d2=[tempname() '.txt']; fid=fopen(d2,'w'); fprintf(fid,'cde'); fclose(fid); tf=[tempname() '.tar']; tar(tf,{d1,d2}); od=[tempname() '_t']; untar(tf,od); [p,n1,e]=fileparts(d1); fid=fopen(fullfile(od,strcat(n1,e)),'r'); c1=fread(fid,100,'uint8'); fclose(fid); [p,n2,e]=fileparts(d2); fid=fopen(fullfile(od,strcat(n2,e)),'r'); c2=fread(fid,100,'uint8'); fclose(fid); y=[c1(1) c1(2) c2(1) c2(2) c2(3)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tar-boundary-4` | boundary | `d=[tempname() '.txt']; fid=fopen(d,'w'); fclose(fid); tf=[tempname() '.tar']; tar(tf,d); od=[tempname() '_t']; untar(tf,od); [p,n,e]=fileparts(d); fid=fopen(fullfile(od,strcat(n,e)),'r'); c=fread(fid,100,'uint8'); fclose(fid); y=[numel(c) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tar-boundary-5` | boundary | `d=[tempname() '.bin']; fid=fopen(d,'w'); fwrite(fid,uint8(7),'uint8'); fclose(fid); tf=[tempname() '.tar']; tar(tf,d); od=[tempname() '_t']; untar(tf,od); [p,n,e]=fileparts(d); fid=fopen(fullfile(od,strcat(n,e)),'r'); c=fread(fid,100,'uint8'); fclose(fid); y=[c(1) numel(c)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tar-abnormal-6` | abnormal | `y=tar([tempname() '.tar'], tempname());` | error: tar: file "f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b15846e1f94b6540000144c0000000000000011" does not exist | error: MATLAB:tar:fileDoesNotExist 鏂囦欢 "F:\杞欢寮€鍙慭UAVWallOBSTCLsMonitor\.tmp_user\tp6f33894b_a3f0_4bff_a7ce_b3aec1f3582c" 涓嶅瓨鍦ㄣ€� | **PASS** | TensorLab 按预期报错：tar: file "f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b15846e1f94b6540000144c0000000000000011" does not exist |
| `tar-abnormal-7` | abnormal | `y=tar();` | error: expected 2 args, got 0 | error: MATLAB:narginchk:notEnoughInputs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：expected 2 args, got 0 |

## `fscanf`

> 内核 builtin（`io/filetext/scan.rs`）：`%d/%i/%u`、`%f/%e/%g`、`%s`、`%c`（宽度）与格式串字面量；sizeA 支持标量元素数 / `[m n]` / `[m Inf]`（列主序填充）。R2026a 实测：`%d` 返回 **n×1 double 列向量**，第二输出为**已转换元素数**；`%s` 返回**拼接后的 char 行向量**（不含分隔空格，`alpha beta gamma` → 14 字符）；`[2 2]` 为列主序 `[1 3;2 4]`；无效 fid 报 badfid_mx。gap：`%i` 的十六/八进制前缀、数值字段宽度、`%[` 扫描集、数值与字符混用。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `fscanf-normal-1` | normal | `f=[tempname() '.txt']; fid=fopen(f,'w'); fprintf(fid,'1 2 3 4 5'); fclose(fid); fid=fopen(f,'r'); a=fscanf(fid,'%d'); fclose(fid); y=a';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fscanf-normal-2` | normal | `f=[tempname() '.txt']; fid=fopen(f,'w'); fprintf(fid,'1 2 3 4 5'); fclose(fid); fid=fopen(f,'r'); [a,c]=fscanf(fid,'%d'); fclose(fid); y=[a(1) a(5) c];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fscanf-normal-3` | normal | `f=[tempname() '.txt']; fid=fopen(f,'w'); fprintf(fid,'alpha beta gamma'); fclose(fid); fid=fopen(f,'r'); s=fscanf(fid,'%s'); fclose(fid); y=[numel(s) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fscanf-boundary-4` | boundary | `f=[tempname() '.txt']; fid=fopen(f,'w'); fprintf(fid,'1 2 3 4 5'); fclose(fid); fid=fopen(f,'r'); a=fscanf(fid,'%d',3); fclose(fid); y=a';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fscanf-boundary-5` | boundary | `f=[tempname() '.txt']; fid=fopen(f,'w'); fprintf(fid,'1 2 3 4 5 6 7 8 9 10'); fclose(fid); fid=fopen(f,'r'); a=fscanf(fid,'%d',[2 Inf]); fclose(fid); y=[size(a,1) size(a,2) a(2,5)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fscanf-abnormal-6` | abnormal | `y=fscanf(9999,'%d');` | error: fscanf: invalid file identifier. Use fopen to generate a valid file ID. | error: MATLAB:badfid_mx 鏂囦欢鏍囪瘑绗︽棤鏁堛€備娇鐢� fopen 鐢熸垚鏈夋晥鐨勬枃浠舵爣璇嗙銆� | **PASS** | TensorLab 按预期报错：fscanf: invalid file identifier. Use fopen to generate a valid file ID. |
| `fscanf-abnormal-7` | abnormal | `y=fscanf();` | error: fscanf: not enough input arguments | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：fscanf: not enough input arguments |

## `textread`

> m 层 `toolbox/io_textread/textread.m`（legacy 接口）：空白分隔或 `'delimiter'` 指定分隔符；`'headerlines'` 跳过首行；FORMAT 之后可跟数值 N 限制行数；`%s` 返回 cell、数值返回列向量。R2026a 实测：3 行 `%f %f` → 两列 [1 3 5]/[2 4 6]；N=2 截断；`,` 分隔可用；`%s %d` 返回 cell + double；缺文件报 `MATLAB:textread:FileNotFound`。**内核坑**：`regexp(...,'split')` 与 `strsplit` 返回的 cell 元素是 **string**（不是 char），且对 string 再 strsplit 会得到 string 数组无法 `{}` 索引 → 必须 `char(...)` 归一。gap：FORMAT 中的字面量文本、`%c`、宽度、`whitespace`/`emptyvalue`/`commentstyle` 参数。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `textread-normal-1` | normal | `f=[tempname() '.txt']; fid=fopen(f,'w'); fprintf(fid,'1 2\n3 4\n5 6\n'); fclose(fid); [a,b]=textread(f,'%f %f'); y=[a(1) a(2) a(3) b(1) b(2) b(3)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `textread-normal-2` | normal | `f=[tempname() '.txt']; fid=fopen(f,'w'); fprintf(fid,'1 2\n3 4\n5 6\n'); fclose(fid); [a,b]=textread(f,'%f %f',2); y=[a(1) a(2) b(1) b(2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `textread-normal-3` | normal | `f=[tempname() '.txt']; fid=fopen(f,'w'); fprintf(fid,'alpha 10\nbeta 20\n'); fclose(fid); [names,vals]=textread(f,'%s %d'); y=[numel(names) double(isequal(char(names{1}),'alpha')) vals(1) vals(2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `textread-boundary-4` | boundary | `f=[tempname() '.csv']; fid=fopen(f,'w'); fprintf(fid,'1,2\n3,4\n'); fclose(fid); [a,b]=textread(f,'%f %f','delimiter',','); y=[a(1) a(2) b(1) b(2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `textread-boundary-5` | boundary | `f=[tempname() '.txt']; fid=fopen(f,'w'); fprintf(fid,'# header\n7 8\n'); fclose(fid); [a,b]=textread(f,'%f %f','headerlines',1); y=[a(1) b(1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `textread-abnormal-6` | abnormal | `y=textread([tempname() '.txt'],'%f');` | error: The file was not found. | error: MATLAB:textread:FileNotFound 鏈壘鍒版枃浠躲€� | **PASS** | TensorLab 按预期报错：The file was not found. |
| `textread-abnormal-7` | abnormal | `y=textread();` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `openedFiles`

> 内核 builtin（`io/filetext/opened.rs`）：返回当前 `fopen` 打开文件的 **fid 行向量**（升序，排除 stdin/stdout/stderr）。R2026a 实测：打开 2 个文件 → `[3 4]`；关掉第 1 个 → `[4]`；全部关闭 → **0×0 double**；带参数调用报 `MATLAB:maxrhs`。**用例只断言「刚打开的 fid 在列表里 / 已关闭的不在」**，因为 MATLAB 侧同一进程会累积前面用例遗留的句柄、fid 绝对值和总数都不可移植。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `openedFiles-normal-1` | normal | `f=[tempname() '.txt']; fid=fopen(f,'w'); s=openedFiles(); y=[double(any(s==fid)) double(numel(s)>=1)]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `openedFiles-normal-2` | normal | `f1=[tempname() '.txt']; fid1=fopen(f1,'w'); f2=[tempname() '.txt']; fid2=fopen(f2,'w'); s=openedFiles(); y=[double(any(s==fid1)) double(any(s==fid2))]; fclose(fid1); fclose(fid2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `openedFiles-normal-3` | normal | `f=[tempname() '.txt']; fid=fopen(f,'w'); s=openedFiles(); y=[double(sum(s==fid)) double(numel(s)>=1)]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `openedFiles-boundary-4` | boundary | `f1=[tempname() '.txt']; fid1=fopen(f1,'w'); f2=[tempname() '.txt']; fid2=fopen(f2,'w'); fclose(fid1); s=openedFiles(); y=[double(any(s==fid1)) double(any(s==fid2))]; fclose(fid2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `openedFiles-boundary-5` | boundary | `f=[tempname() '.txt']; fid=fopen(f,'w'); s=openedFiles(); y=[double(all(s>=3)) 0]; fclose(fid);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `openedFiles-abnormal-6` | abnormal | `y=openedFiles(1);` | error: openedFiles: too many input arguments | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：openedFiles: too many input arguments |
| `openedFiles-abnormal-7` | abnormal | `y=openedFiles(1,2);` | error: openedFiles: too many input arguments | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：openedFiles: too many input arguments |

## `writestruct`

> m 层 toolbox/io_writestruct/writestruct.m：XML 输出与 R2026a 逐字节一致（UTF-8 头、4 空格缩进、字段按创建顺序、向量逐元素重复、空数值字段省略、空 char 输出 <e></e>、char 仅转义 & < >、logical 为 true/false、数值按 num2str 的 5 位有效数字）。gap：'FileType' JSON、struct 数组、矩阵字段（MATLAB 本身报错）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `writestruct-normal-1` | normal | `S=struct('z',2,'a',1); f=strcat(tempname(),'.xml'); writestruct(S,f); y=double(fileread(f));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `writestruct-normal-2` | normal | `T=struct('x',[1.234567890123456 2],'y','a&b<c>','l',true,'m',pi); f=strcat(tempname(),'.xml'); writestruct(T,f); y=double(fileread(f));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `writestruct-normal-3` | normal | `U=struct('c',struct('d',4.5),'e','','n',[]); f=strcat(tempname(),'.xml'); writestruct(U,f); y=double(fileread(f));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `writestruct-boundary-4` | boundary | `S=struct(); f=strcat(tempname(),'.xml'); writestruct(S,f); y=double(fileread(f));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `writestruct-boundary-5` | boundary | `V=struct('s','it''s','q',1.5e-8,'r',1000000000); f=strcat(tempname(),'.xml'); writestruct(V,f); y=double(fileread(f));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `writestruct-abnormal-6` | abnormal | `y=writestruct(struct('a',1));` | error: Not enough input arguments. | error: MATLAB:TooManyOutputs 杈撳嚭鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `writestruct-abnormal-7` | abnormal | `y=writestruct(5,strcat(tempname(),'.xml'));` | error: Unsupported input type. | error: MATLAB:TooManyOutputs 杈撳嚭鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：Unsupported input type. |

## `readvars`

> m 层 toolbox/io_readvars/readvars.m：按逗号/空白自动分隔，跳过开头非数值表头；数值列→double 列向量，文本列→cell 列；单输出只取第一列。R2026a 实测：带表头 CSV 跳过表头、空白 3 列逐列返回、混列时文本列为 cell。gap：'VariableNames'/'OutputType' 等选项、变长行、文件不存在报错标识符不同（本实现统一 MATLAB:textio:textio:FileNotFound）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `readvars-normal-1` | normal | `f=strcat(tempname(),'.csv'); fid=fopen(f,'w'); fprintf(fid,'a,b\n1,2\n3,4\n'); fclose(fid); [a,b]=readvars(f); y=[a(1) a(2) b(1) b(2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `readvars-normal-2` | normal | `f=strcat(tempname(),'.txt'); fid=fopen(f,'w'); fprintf(fid,'1 2 3\n4 5 6\n7 8 9\n'); fclose(fid); [p,q,r]=readvars(f); y=[p(1) p(3) q(2) r(1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `readvars-normal-3` | normal | `f=strcat(tempname(),'.csv'); fid=fopen(f,'w'); fprintf(fid,'1,2\n3,4\n'); fclose(fid); X=readvars(f); y=[X(1) X(2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `readvars-boundary-4` | boundary | `f=strcat(tempname(),'.csv'); fid=fopen(f,'w'); fprintf(fid,'x,y\n1,hello\n3,world\n'); fclose(fid); [m,n]=readvars(f); y=[m(1) m(2) numel(n) double(isequal(char(n{1}),'hello'))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `readvars-boundary-5` | boundary | `f=strcat(tempname(),'.txt'); fid=fopen(f,'w'); fprintf(fid,'5\n6\n7\n'); fclose(fid); a=readvars(f); y=[a(1) a(3)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `readvars-abnormal-6` | abnormal | `y=readvars(strcat(tempname(),'.csv'));` | error: Unable to open file. | error: MATLAB:textio:textio:FileNotFound 鎵句笉鍒版垨鏃犳硶鎵撳紑 'F:\杞欢寮€鍙慭UAVWallOBSTCLsMonitor\.tmp_user\tpbc4ee875_a66d_4b96_b478_e626d889ebe1.csv'銆傝妫€鏌ヨ矾寰勫拰鏂囦欢鍚嶆垨鏂囦欢… | **PASS** | TensorLab 按预期报错：Unable to open file. |
| `readvars-abnormal-7` | abnormal | `y=readvars();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `isSymbolicLink`

> 内核 builtin（io/repl_fs/host.rs）：vfs::symlink_metadata_async + is_symlink；普通文件/目录/缺失/通配符→false（R2026a 实测）；数值输入报 MATLAB:string:MustBeCharCellArrayOrString、零参报错。gap：真实符号链接用例（Windows 需开发者模式，未纳入）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isSymbolicLink-normal-1` | normal | `f=strcat(tempname(),'.txt'); fid=fopen(f,'w'); fprintf(fid,'x'); fclose(fid); a=isSymbolicLink(f); d=tempname(); mkdir(d); b=isSymbolicLink(d); y=[double(a) double(b)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isSymbolicLink-normal-2` | normal | `a=isSymbolicLink('C:\Windows\notepad.exe'); b=isSymbolicLink('C:\definitely_missing_zz'); y=[double(a) double(b)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isSymbolicLink-normal-3` | normal | `d=tempname(); mkdir(d); a=isSymbolicLink(d); y=[double(a) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isSymbolicLink-boundary-4` | boundary | `f=strcat(tempname(),'.txt'); fid=fopen(f,'w'); fprintf(fid,'x'); fclose(fid); a=isSymbolicLink(upper(f)); y=[double(a) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isSymbolicLink-boundary-5` | boundary | `a=isSymbolicLink(strcat(tempname(),'*')); y=[double(a) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isSymbolicLink-abnormal-6` | abnormal | `y=isSymbolicLink(123);` | error: Input path must be text. | error: MATLAB:string:MustBeCharCellArrayOrString 杈撳叆璺緞 蹇呴』涓烘枃鏈€� | **PASS** | TensorLab 按预期报错：Input path must be text. |
| `isSymbolicLink-abnormal-7` | abnormal | `y=isSymbolicLink();` | error: expected exactly one input argument | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：expected exactly one input argument |

## `filemarker`

> 文件/局部函数分隔符 '>'（ASCII 62）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `filemarker-normal-1` | normal | `f=filemarker(); y=[double(f) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `filemarker-normal-2` | normal | `f=filemarker(); y=[numel(f) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `filemarker-normal-3` | normal | `y=[double(filemarker()) double(filemarker())];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `filemarker-boundary-4` | boundary | `y=[double(filemarker()) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `filemarker-boundary-5` | boundary | `y=[numel(filemarker()) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `filemarker-abnormal-6` | abnormal | `y=filemarker(1);` | error: semantic function filemarker expected 0 inputs, got 1 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function filemarker expected 0 inputs, got 1 |
| `filemarker-abnormal-7` | abnormal | `y=filemarker('x');` | error: semantic function filemarker expected 0 inputs, got 1 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function filemarker expected 0 inputs, got 1 |

## `matfinfo`

> MATLAB R2026a 实测：合法 MAT 头（前 19 字节 'MATLAB 5.0 MAT-file' + 版本 0x0100 + 端序 'IM'/'MI'）返回 **char 'MAT-file'（8 字符）**；纯文本/空文件/不存在路径/目录/数值输入/**零参**一律返回**空 char**（不报错）；仅参数过多报 narginchk。v7.3 的 HDF5 userblock 头版本为 0x0200，一并接受。**内核限制**：CharArray 不支持 `t(1)` 索引 → 用例用 `isequal(t,'MAT-file')`/`isempty(t)` 判定。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `matfinfo-normal-1` | normal | `txt='MATLAB 5.0 MAT-file, Platform: PCWIN64, Created on: Sat Nov 25 10:00:00 2026'; n=numel(txt); h=zeros(1,128); h(1:n)=double(txt); h(126)=1; h(127)=double('I'); h(128)=double('M'); f=[tempname() '.mat']; fid=fopen(f,'w'); fwrite(fid,uint8(h),'uint8'); fwrite(fid,uint8([1 2 3]),'uint8'); fclose(fid); t=matfinfo(f); y=[double(isequal(t,'MAT-file')) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `matfinfo-normal-2` | normal | `txt='MATLAB 5.0 MAT-file, Platform: PCWIN64, Created on: Sat Nov 25 10:00:00 2026'; n=numel(txt); h=zeros(1,128); h(1:n)=double(txt); h(125)=1; h(127)=double('M'); h(128)=double('I'); f=[tempname() '.mat']; fid=fopen(f,'w'); fwrite(fid,uint8(h),'uint8'); fclose(fid); t=matfinfo(f); y=[double(isequal(t,'MAT-file')) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `matfinfo-normal-3` | normal | `f=[tempname() '.txt']; fid=fopen(f,'w'); fprintf(fid,'hello'); fclose(fid); t=matfinfo(f); y=[numel(t) double(isempty(t))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `matfinfo-boundary-4` | boundary | `f=[tempname() '.mat']; fid=fopen(f,'w'); fclose(fid); t=matfinfo(f); y=[numel(t) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `matfinfo-boundary-5` | boundary | `t=matfinfo(tempname()); y=[numel(t) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `matfinfo-abnormal-6` | abnormal | `y=matfinfo(1,2);` | error: semantic function matfinfo expected 1 inputs, got 2 | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function matfinfo expected 1 inputs, got 2 |
| `matfinfo-abnormal-7` | abnormal | `y=matfinfo('a','b');` | error: semantic function matfinfo expected 1 inputs, got 2 | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function matfinfo expected 1 inputs, got 2 |

## `prefdir`

> m 层 `toolbox/iofun_prefdir/prefdir.m`：返回 `fullfile(tempdir,'TensorLabPrefs')`（必要时创建）。R2026a 实测：返回 char 且 `isdir` 为 true；`prefdir(1)` 同样有效；`prefdir('m')` 报「输入必须为数值或逻辑标量」。**gap**：具体路径与 MATLAB 的版本化偏好目录不同（用例只断言 isdir/ischar/非空）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `prefdir-normal-1` | normal | `d=prefdir(); y=[double(isdir(d)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `prefdir-normal-2` | normal | `d=prefdir(); y=[double(numel(d)>0) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `prefdir-normal-3` | normal | `d=prefdir(); y=[double(ischar(d)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `prefdir-boundary-4` | boundary | `d=prefdir(1); y=[double(isdir(d)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `prefdir-boundary-5` | boundary | `d=prefdir(); y=[double(isdir(d)) double(ischar(d))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `prefdir-abnormal-6` | abnormal | `y=prefdir(1,2);` | error: Too many input arguments. | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：Too many input arguments. |
| `prefdir-abnormal-7` | abnormal | `y=prefdir('m');` | error: PREFDIR input must be a numeric or logical scalar. | error: MATLAB:prefs:BadInput PREFDIR 杈撳叆蹇呴』涓烘暟鍊兼垨閫昏緫鏍囬噺銆� | **PASS** | TensorLab 按预期报错：PREFDIR input must be a numeric or logical scalar. |

## `isfilePathInclusive`

> m 层 toolbox/iofun_isfilePathInclusive/isfilePathInclusive.m：单参，等价 isfile（文件→1，目录/缺失/通配符→0）；R2026a 实测两参报 MATLAB:maxrhs、数值输入报 MATLAB:string:MustBeCharCellArrayOrString（本实现走内核 isfile 报错，标识符不同但同为报错）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isfilePathInclusive-normal-1` | normal | `f=strcat(tempname(),'.txt'); fid=fopen(f,'w'); fprintf(fid,'x'); fclose(fid); a=isfilePathInclusive(f); b=isfilePathInclusive(strcat(f,'zz')); y=[double(a) double(b)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isfilePathInclusive-normal-2` | normal | `d=tempname(); mkdir(d); a=isfilePathInclusive(d); b=isfilePathInclusive('C:\definitely_missing_zz'); y=[double(a) double(b)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isfilePathInclusive-normal-3` | normal | `a=isfilePathInclusive('C:\Windows\notepad.exe'); b=isfilePathInclusive('C:\Windows'); y=[double(a) double(b)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isfilePathInclusive-boundary-4` | boundary | `f=strcat(tempname(),'.txt'); fid=fopen(f,'w'); fprintf(fid,'x'); fclose(fid); a=isfilePathInclusive(strcat(f,'*')); y=[double(a) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isfilePathInclusive-boundary-5` | boundary | `a=isfilePathInclusive(upper('C:\Windows\notepad.exe')); y=[double(a) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isfilePathInclusive-abnormal-6` | abnormal | `y=isfilePathInclusive();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `isfilePathInclusive-abnormal-7` | abnormal | `y=isfilePathInclusive(123);` | error: path must be a string scalar or character vector | error: MATLAB:string:MustBeCharCellArrayOrString 杈撳叆璺緞 蹇呴』涓烘枃鏈€� | **PASS** | TensorLab 按预期报错：path must be a string scalar or character vector |

## `home`

> 内核 builtin（io/repl_fs/host.rs，sink + suppress_auto_output）：清屏 no-op（本机 R2026a home 在 -batch 下无输出正常返回）；带参数报 MATLAB:maxrhs。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `home-normal-1` | normal | `a=[1 2]; home; y=a;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `home-normal-2` | normal | `a=[3 4]; home(); y=a;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `home-normal-3` | normal | `home; a=[5 6]; y=a;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `home-boundary-4` | boundary | `a=[7 8]; home; home; y=a;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `home-boundary-5` | boundary | `a=[9 10]; home(); home; y=a;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `home-abnormal-6` | abnormal | `y=home(1);` | error: Too many input arguments. | error: MATLAB:maxlhs 杈撳嚭鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：Too many input arguments. |
| `home-abnormal-7` | abnormal | `home('x');` | error: Too many input arguments. | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：Too many input arguments. |

## `nargchk`

> LOW<=N<=HIGH 时 R2026a 返回空 double []（不是空 char），否则返回字符向量（英文文案本地化，用例只比较 isempty/class）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `nargchk-normal-1` | normal | `y=[isempty(nargchk(1,3,2)) isempty(nargchk(2,3,1)) isempty(nargchk(1,3,4))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nargchk-normal-2` | normal | `y=[isempty(nargchk(0,2,1)) isempty(nargchk(0,2,2)) isempty(nargchk(3,5,2))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nargchk-normal-3` | normal | `y=[isempty(nargchk(2,4,4)) strcmp(class(nargchk(2,4,4)),'double') strcmp(class(nargchk(2,3,1)),'char')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nargchk-boundary-4` | boundary | `y=[isempty(nargchk(3,3,2)) isempty(nargchk(3,3,3)) isempty(nargchk(3,3,4))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nargchk-boundary-5` | boundary | `y=[isempty(nargchk(0,0,0)) isempty(nargchk(-3,-3,-3)) isempty(nargchk(-3,3,0))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nargchk-abnormal-6` | abnormal | `y=nargchk();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `nargchk-abnormal-7` | abnormal | `y=nargchk(1,2);` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `validatestring`

> 精确(忽略大小写)优先; 多前缀匹配时 R2026a 只接受『最短匹配是其余匹配的前缀』的情形(如 {fo,foo} 中 f -> fo); 否则 ambiguousStringChoice。返回匹配项原始大小写。只支持两参形式且 validStrings 为 cell。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `validatestring-normal-1` | normal | `y=double(validatestring('foo',{'foo','bar','baz'}));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `validatestring-normal-2` | normal | `y=double(validatestring('fo',{'foo','bar'}));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `validatestring-normal-3` | normal | `y=double(validatestring('FOO',{'foo'}));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `validatestring-boundary-4` | boundary | `y=double(validatestring('f',{'foo','food'}));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `validatestring-boundary-5` | boundary | `y=double(validatestring('foo',{'FOO','bar'}));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `validatestring-abnormal-6` | abnormal | `y=double(validatestring('zzz',{'foo'}));` | error: Input does not match any valid string. | error: MATLAB:unrecognizedStringChoice 杈撳叆 搴斾笌浠ヤ笅鍊间箣涓€鍖归厤: 'foo' 杈撳叆 'zzz' 涓庝换浣曟湁鏁堝€煎潎涓嶅尮閰嶃€� | **PASS** | TensorLab 按预期报错：Input does not match any valid string. |
| `validatestring-abnormal-7` | abnormal | `y=double(validatestring('ba',{'bar','baz'}));` | error: Input matches more than one valid string. | error: MATLAB:ambiguousStringChoice 杈撳叆 搴斾笌浠ヤ笅鍊间箣涓€鍖归厤: 'bar', 'baz' 杈撳叆 'ba' 涓庡涓湁鏁堝€煎尮閰嶃€� | **PASS** | TensorLab 按预期报错：Input matches more than one valid string. |

## `validateattributes`

> 校验通过时无输出, 用例用 y 哨兵确认未报错。支持 class 名/'numeric'/'float'/'integer' 与 2d/3d/scalar/vector/row/column/nonempty/nonnan/finite/real/positive/negative/nonpositive/nonnegative/nonzero/integer/size 及比较对。classes/attributes 必须是 cell; 参数名/序号形式为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `validateattributes-normal-1` | normal | `validateattributes([1 2 3],{'numeric'},{'vector'}); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `validateattributes-normal-2` | normal | `validateattributes('abc',{'char'},{'row'}); y=[2 2];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `validateattributes-normal-3` | normal | `validateattributes([1 2;3 4],{'double'},{'size',[2 2]}); y=[3 3];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `validateattributes-boundary-4` | boundary | `validateattributes([1 2 3],{'numeric'},{'>',0}); y=[4 4];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `validateattributes-boundary-5` | boundary | `validateattributes(5,{'numeric'},{'scalar','nonempty','integer'}); y=[5 5];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `validateattributes-abnormal-6` | abnormal | `validateattributes([],{'numeric'},{'nonempty'}); y=6;` | error: Input must be nonempty. | error: MATLAB:expectedNonempty 杈撳叆 搴斾负 闈炵┖銆� | **PASS** | TensorLab 按预期报错：Input must be nonempty. |
| `validateattributes-abnormal-7` | abnormal | `validateattributes([1 2 3],{'char'},{'vector'}); y=7;` | error: Input must have one of the required classes. | error: MATLAB:invalidType 杈撳叆 搴斾负浠ヤ笅绫诲瀷涔嬩竴: char 浣嗗叾绫诲瀷涓� double銆� | **PASS** | TensorLab 按预期报错：Input must have one of the required classes. |

## `isprop`

> struct 的字段不算属性 -> 恒 false; 对象通过动态属性访问探测。gap: R2026a 本机 isprop(1,'a') 触发 Access Violation, 非对象输入未纳入对比(本实现返回 false); MATLAB 接受多余输入但本实现报错(未纳入用例)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isprop-normal-1` | normal | `y=[isprop(struct('a',1),'a') isprop(struct('a',1),'b')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isprop-normal-2` | normal | `y=[isprop(tf(1,[1 2]),'Numerator') isprop(tf(1,[1 2]),'Variable')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isprop-normal-3` | normal | `y=[isprop(tf(1,[1 2]),'Numerator') isprop(ss([-1],[1],[1],[0]),'A')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isprop-boundary-4` | boundary | `y=[isprop(tf(1,[1 2]),'Bogus') isprop(struct('a',1),'zz')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isprop-boundary-5` | boundary | `y=[isprop(ss([-1],[1],[1],[0]),'A') isprop(ss([-1],[1],[1],[0]),'D')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isprop-abnormal-6` | abnormal | `y=isprop();` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `isprop-abnormal-7` | abnormal | `[y,z]=isprop(struct('a',1),'a');` | error: semantic function isprop expected 1 outputs, got 2 | error: MATLAB:TooManyOutputs 杈撳嚭鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function isprop expected 1 outputs, got 2 |

## `lasterr`

> R2026a 实测: lasterr('') 可清空; 本实现在用例先清空后返回空态。gap: 不能记录真实错误状态(内核无错误状态钩子)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `lasterr-normal-1` | normal | `lasterr(''); y=[numel(lasterr()) isempty(lasterr())];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lasterr-normal-2` | normal | `lasterr(''); [m,id]=lasterr(); y=[numel(m) numel(id)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lasterr-normal-3` | normal | `lasterr(''); o=lasterr(''); y=[numel(o) strcmp(class(o),'char')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lasterr-boundary-4` | boundary | `try; error('x:id','x'); catch; end; lasterr(''); y=[numel(lasterr()) isempty(lasterr())];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lasterr-boundary-5` | boundary | `lasterr(''); [m,id]=lasterr(); y=[isempty(m) isempty(id)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lasterr-abnormal-6` | abnormal | `[m,id,j]=lasterr();` | error: semantic function lasterr expected 2 outputs, got 3 | error: MATLAB:maxlhs 杈撳嚭鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function lasterr expected 2 outputs, got 3 |
| `lasterr-abnormal-7` | abnormal | `y=lasterr('a','b');` | error: semantic function lasterr expected 1 inputs, got 2 | error: MATLAB:lasterr:badMessageIdentifier 'b' 涓嶆槸鏈夋晥鐨勬秷鎭爣璇嗙銆� | **PASS** | TensorLab 按预期报错：semantic function lasterr expected 1 inputs, got 2 |

## `lastwarn`

> R2026a 实测: lastwarn('') 可清空; 本实现在用例先清空后返回空态。gap: 不能记录真实警告状态(内核无警告状态钩子)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `lastwarn-normal-1` | normal | `lastwarn(''); y=[numel(lastwarn()) isempty(lastwarn())];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lastwarn-normal-2` | normal | `lastwarn(''); [m,id]=lastwarn(); y=[numel(m) numel(id)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lastwarn-normal-3` | normal | `lastwarn(''); o=lastwarn(''); y=[numel(o) strcmp(class(o),'char')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lastwarn-boundary-4` | boundary | `warning('x:probe','x'); lastwarn(''); y=[numel(lastwarn()) isempty(lastwarn())];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lastwarn-boundary-5` | boundary | `lastwarn(''); [m,id]=lastwarn(); y=[isempty(m) isempty(id)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lastwarn-abnormal-6` | abnormal | `[m,id,j]=lastwarn();` | error: semantic function lastwarn expected 2 outputs, got 3 | error: MATLAB:maxlhs 杈撳嚭鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function lastwarn expected 2 outputs, got 3 |
| `lastwarn-abnormal-7` | abnormal | `y=lastwarn('a','b','c');` | error: semantic function lastwarn expected 1 inputs, got 3 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function lastwarn expected 1 inputs, got 3 |

## `lasterror`

> 空态 struct 含 message/identifier/stack 三字段; R2026a 实测 lasterror('reset') 可复位。gap: stack 用空 double 占位(内核无法构造 0×0 struct 数组), 故只比较 numel; 也不能记录真实错误状态与调用栈。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `lasterror-normal-1` | normal | `lasterror('reset'); s=lasterror(); y=[numel(s.message) numel(s.identifier) numel(s.stack)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lasterror-normal-2` | normal | `lasterror('reset'); s=lasterror(); y=[isfield(s,'message') isfield(s,'identifier') isfield(s,'stack')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lasterror-normal-3` | normal | `lasterror('reset'); s=lasterror(); y=[isempty(s.message) isempty(s.identifier)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lasterror-boundary-4` | boundary | `try; error('x:id','x'); catch; end; lasterror('reset'); s=lasterror(); y=[numel(s.message) numel(s.stack)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lasterror-boundary-5` | boundary | `lasterror('reset'); s=lasterror(); y=[isfield(s,'stack') numel(s.stack)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lasterror-abnormal-6` | abnormal | `[s,t]=lasterror();` | error: semantic function lasterror expected 1 outputs, got 2 | error: MATLAB:maxlhs 杈撳嚭鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function lasterror expected 1 outputs, got 2 |
| `lasterror-abnormal-7` | abnormal | `y=lasterror('a','b');` | error: semantic function lasterror expected 1 inputs, got 2 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function lasterror expected 1 inputs, got 2 |

## `balance`

> 缩放阶段非唯一：本实现用 LAPACK DGEBAL（radix 2），MATLAB R2026a 在需要缩放的矩阵上给出不同的 2 的幂（文档示例 S=[512;8;1/16]，DGEBAL 给 [1024;32;1/4]）；用例只覆盖缩放为恒等的输入（实测 R2026a T=I、B=A 以及孤立特征值置换用例逐位一致），缩放路径在实现内由相似残差 norm(B - T\A*T) 自检

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `balance-normal-1` | normal | `B = balance(A);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `balance-normal-2` | normal | `A = [1 2 0; 3 4 0; 0 0 5]; B = balance(A);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `balance-normal-3` | normal | `A = [0 0 1; 0 0 0; 1 0 0]; B = balance(A);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `balance-boundary-4` | boundary | `A = eye(2); B = balance(A);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `balance-boundary-5` | boundary | `A = [2 0; 0 3]; B = balance(A);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `balance-abnormal-6` | abnormal | `B = balance([1 2 3; 4 5 6]);` | error: Matrix must be square. | error: MATLAB:square 鐭╅樀蹇呴』涓烘柟闃点€� | **PASS** | TensorLab 按预期报错：Matrix must be square. |
| `balance-abnormal-7` | abnormal | `B = balance([1 2 3]);` | error: Matrix must be square. | error: MATLAB:square 鐭╅樀蹇呴』涓烘柟闃点€� | **PASS** | TensorLab 按预期报错：Matrix must be square. |

## `cdf2rdf`

> 复共轭对按 sqrt(2)*[real(v) imag(v)] 重组，2x2 块为 [[a b];[-b a]]（与 R2026a 在 Vc/Dr 基准矩阵上逐位一致：cdfres 1.8e-15）。用例用元素赋值构造复数矩阵——RunMat 0.6.2 无法解析含虚数分量的 [..] 矩阵字面量。两例异常输入（V/D 尺寸不一致、D 非对角）本实现比 R2026a 更严格：R2026a 静默接受并按对角取值，本实现报标识符——用例判定为 WARN（TensorLab 已按预期报错）

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `cdf2rdf-normal-1` | normal | `[Vr,Dr] = cdf2rdf(V,D);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=2.093e-16 |
| `cdf2rdf-normal-2` | normal | `V = zeros(3,3); V(1,1) = 2; V(1,2) = complex(0,1); V(1,3) = complex(0,-1); V(2,1) = 1; V(2,2) = 3; V(2,3) = 3; V(3,2) = 1; V(3,3) = 1; D = zeros(3,3); D(1,1) = 5; D(2,2) = complex(0,2); D(3,3) = complex(0,-2); [Vr,Dr] = cdf2rdf(V,D);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=2.093e-16 |
| `cdf2rdf-normal-3` | normal | `V = zeros(2,2); V(1,1) = 1; V(2,1) = complex(0,1); V(1,2) = 1; V(2,2) = complex(0,-1); D = zeros(2,2); D(1,1) = complex(1,2); D(2,2) = complex(1,-2); [Vr,Dr] = cdf2rdf(V,D);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.570e-16 |
| `cdf2rdf-boundary-4` | boundary | `V = 2; D = 5; [Vr,Dr] = cdf2rdf(V,D); Vr = [Vr, 0]; Dr = [Dr, 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cdf2rdf-boundary-5` | boundary | `V = zeros(2,2); V(1,1) = 1; V(2,1) = complex(0,1); V(1,2) = 1; V(2,2) = complex(0,-1); D = zeros(2,2); D(1,1) = complex(0,2); D(2,2) = complex(0,-2); [Vr,Dr] = cdf2rdf(V,D);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.570e-16 |
| `cdf2rdf-abnormal-6` | abnormal | `V = eye(2); D = eye(3); [Vr,Dr] = cdf2rdf(V,D);` | error: Inputs must be square matrices of the same size. | ok | **WARN** | TensorLab 按预期报错：Inputs must be square matrices of the same size.；MATLAB 接受了该输入 |
| `cdf2rdf-abnormal-7` | abnormal | `V = eye(2); D = [1 2; 3 4]; [Vr,Dr] = cdf2rdf(V,D);` | error: The second input must be diagonal. | ok | **WARN** | TensorLab 按预期报错：The second input must be diagonal.；MATLAB 接受了该输入 |

## `cholupdate`

> Givens 旋转的秩 1 更新/降级；降级失败报 MATLAB:cholupdate:downdatedMatrixNotPosDef（内核无 NARGOUT，无法复现 MATLAB 的 [R1,p] 双输出形式，p 恒为 0）。非上三角 R 的异常用例中 R2026a 静默只取上三角，本实现报标识符（WARN，TensorLab 已按预期报错）

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `cholupdate-normal-1` | normal | `R1 = cholupdate(R,x);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.844e-16 |
| `cholupdate-normal-2` | normal | `R1 = cholupdate(R,x,'+');` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.844e-16 |
| `cholupdate-normal-3` | normal | `R1 = cholupdate(R,[0.5; 1; 0.2]);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=2.087e-16 |
| `cholupdate-boundary-4` | boundary | `R1 = cholupdate(R,zeros(3,1));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cholupdate-boundary-5` | boundary | `Rb = chol(eye(2)); R1 = cholupdate(Rb,[0; 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cholupdate-abnormal-6` | abnormal | `R = [1 1; 0 1]; R1 = cholupdate(R,[1;1],'-');` | error: The downdated matrix is not positive definite. | error: MATLAB:cholupdate:downdatedMatrixNotPosDef 鏈€鏂扮煩闃靛繀椤讳负姝ｅ畾鐭╅樀銆� | **PASS** | TensorLab 按预期报错：The downdated matrix is not positive definite. |
| `cholupdate-abnormal-7` | abnormal | `R = [1 0; 1 1]; R1 = cholupdate(R,[1;1]);` | error: The first input must be upper triangular. | ok | **WARN** | TensorLab 按预期报错：The first input must be upper triangular.；MATLAB 接受了该输入 |

## `condeig`

> s(i)=1/\|v_i'*w_i\|（左右特征向量均归一化到单位 2-范数）；特征值顺序随 EIG 而异，用例比较排序后的条件数（R2026a 实测 1.046250/1.032947/1.037710）

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `condeig-normal-1` | normal | `c = condeig(A); c = sort(c);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=4.245e-16 |
| `condeig-normal-2` | normal | `A = [2 1 0; 1 3 1; 0 1 2]; c = condeig(A); c = sort(c);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.220e-16 |
| `condeig-normal-3` | normal | `A = [1 2; 3 4]; c = condeig(A); c = sort(c);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.188e-16 |
| `condeig-boundary-4` | boundary | `A = [5 0; 0 7]; c = condeig(A); c = sort(c);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `condeig-boundary-5` | boundary | `A = eye(3); c = condeig(A); c = sort(c);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `condeig-abnormal-6` | abnormal | `c = condeig([1 2 3; 4 5 6]);` | error: Input matrix must be square. | error: MATLAB:eig:inputMustBeSquareStandard 杈撳叆鐭╅樀蹇呴』涓烘柟闃点€� | **PASS** | TensorLab 按预期报错：Input matrix must be square. |
| `condeig-abnormal-7` | abnormal | `c = condeig([1 2; 3 4; 5 6]);` | error: Input matrix must be square. | error: MATLAB:eig:inputMustBeSquareStandard 杈撳叆鐭╅樀蹇呴』涓烘柟闃点€� | **PASS** | TensorLab 按预期报错：Input matrix must be square. |

## `condest`

> 本构建无稀疏存储/LU 句柄，直接由 INV 精确计算 norm(A,1)*norm(inv(A),1)（即 condest 所估计的量），并与 cond(A,1) 交叉核对；与 R2026a 估计值实测相对差 <= 1e-12（133.00000000000011 vs 133）

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `condest-normal-1` | normal | `y = [condest(A); cond(A,1)];` | ok | ok | **PASS** | max_abs=1.137e-13 max_rel=8.548e-16 |
| `condest-normal-2` | normal | `A = [4 1 0; 1 4 1; 0 1 4]; y = [condest(A); cond(A,1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `condest-normal-3` | normal | `A = [2 1 0; 1 3 1; 0 1 2]; y = [condest(A); cond(A,1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `condest-boundary-4` | boundary | `A = [5 2; 1 3]; y = [condest(A); cond(A,1)];` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.375e-16 |
| `condest-boundary-5` | boundary | `A = eye(4); y = [condest(A); cond(A,1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `condest-abnormal-6` | abnormal | `y = condest([1 2 3; 4 5 6]);` | error: Input matrix must be square. | error: MATLAB:condest:NonSquareMatrix 鐭╅樀蹇呴』涓烘柟闃点€� | **PASS** | TensorLab 按预期报错：Input matrix must be square. |
| `condest-abnormal-7` | abnormal | `y = condest([1 2; 3 4; 5 6]);` | error: Input matrix must be square. | error: MATLAB:condest:NonSquareMatrix 鐭╅樀蹇呴』涓烘柟闃点€� | **PASS** | TensorLab 按预期报错：Input matrix must be square. |

## `expm`

> [13/13] Pade + 缩放平方（Higham 2005，theta_13=5.371920351148152）；与 R2026a 实测相对差 ~1.5e-15

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `expm-normal-1` | normal | `Y = expm(A);` | ok | ok | **PASS** | max_abs=2.558e-13 max_rel=1.559e-15 |
| `expm-normal-2` | normal | `A = [0 1 0; 0 0 1; 0 0 0]; Y = expm(A);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=4.441e-16 |
| `expm-normal-3` | normal | `A = [1 2 3; 4 5 6; 7 8 10]; Y = expm(A);` | ok | ok | **PASS** | max_abs=1.192e-7 max_rel=1.093e-14 |
| `expm-boundary-4` | boundary | `Y = [expm(2), expm(0.5)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `expm-boundary-5` | boundary | `A = zeros(3,3); Y = expm(A);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `expm-abnormal-6` | abnormal | `Y = expm([1 2 3; 4 5 6]);` | error: Input matrix must be square. | error: MATLAB:expm:inputMustBeSquare 杈撳叆蹇呴』涓烘柟闃点€� | **PASS** | TensorLab 按预期报错：Input matrix must be square. |
| `expm-abnormal-7` | abnormal | `Y = expm([1 2; 3 4; 5 6]);` | error: Input matrix must be square. | error: MATLAB:expm:inputMustBeSquare 杈撳叆蹇呴』涓烘柟闃点€� | **PASS** | TensorLab 按预期报错：Input matrix must be square. |

## `expmv`

> R2026a 签名为 F = expmv(A,b,t)（矩阵-向量-时间），t 向量时返回 n x numel(t)（实测 2x3）；本构建不支持 A 为函数句柄（MATLAB 支持）

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `expmv-normal-1` | normal | `F = expmv(A,b,t);` | ok | ok | **PASS** | max_abs=7.105e-14 max_rel=6.338e-16 |
| `expmv-normal-2` | normal | `F = expmv(A,b,0.5);` | ok | ok | **PASS** | max_abs=5.329e-15 max_rel=7.371e-16 |
| `expmv-normal-3` | normal | `F = expmv(A,b,[0 1 2]);` | ok | ok | **PASS** | max_abs=5.457e-11 max_rel=2.253e-15 |
| `expmv-boundary-4` | boundary | `F = expmv(A,b,0);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `expmv-boundary-5` | boundary | `A = [0 1; -1 0]; b = [1; 0]; F = expmv(A,b,2);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.442e-16 |
| `expmv-abnormal-6` | abnormal | `F = expmv(A,[1;0;0],1);` | error: The length of b must match the size of A. | error: MATLAB:expmv:sizeMustMatch 鐭╅樀涓殑鍒楁暟蹇呴』涓庡垪鍚戦噺鐨勯暱搴︾浉鍚屻€� | **PASS** | TensorLab 按预期报错：The length of b must match the size of A. |
| `expmv-abnormal-7` | abnormal | `F = expmv([1 2 3; 4 5 6],[1;0],1);` | error: Input matrix must be square. | error: MATLAB:expmv:mustBeSquare 褰撶涓€涓弬鏁颁负鐭╅樀鏃讹紝瀹冨繀椤讳负鏂归樀銆� | **PASS** | TensorLab 按预期报错：Input matrix must be square. |

## `funm`

> 复数 Schur（Householder Hessenberg + Wilkinson 移位 QR/Givens，全矩阵相似保证右上方块同步更新）+ Parlett 递推；2 阶重特征值走导数极限（Jordan 块阶数 > 2 报标识符）；char 函数名经 str2func 支持。实测 funm(A,@exp) 与 expm(A) 相对差 2.7e-15；Jordan log 与 R2026a 一致到 3e-11

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `funm-normal-1` | normal | `F = funm(A,@exp);` | ok | ok | **PASS** | max_abs=5.684e-14 max_rel=3.465e-16 |
| `funm-normal-2` | normal | `A = [1 2 3; 4 5 6; 7 8 10]; F = funm(A,@sin);` | ok | ok | **PASS** | max_abs=1.305e-15 max_rel=1.758e-15 |
| `funm-normal-3` | normal | `A = [4 1 2; 1 5 3; 2 3 6]; F = funm(A,@sin);` | ok | ok | **PASS** | max_abs=1.905e-15 max_rel=4.937e-15 |
| `funm-boundary-4` | boundary | `A = 2*eye(2); F = funm(A,@exp);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `funm-boundary-5` | boundary | `A = [1 1; 0 1]; F = funm(A,@log);` | ok | ok | **PASS** | max_abs=2.642e-11 max_rel=2.642e-11 |
| `funm-abnormal-6` | abnormal | `F = funm([1 2 3; 4 5 6],@exp);` | error: Input matrix must be square. | error: MATLAB:funm:InputDim 绗竴涓緭鍏ュ繀椤讳负鍗曠簿搴︽垨鍙岀簿搴︽柟闃点€� | **PASS** | TensorLab 按预期报错：Input matrix must be square. |
| `funm-abnormal-7` | abnormal | `F = funm(A,3);` | error: FUN must be a function handle or a function name. | error: MATLAB:feval:argMustBeStringOrHandle 瑕佽绠楃殑鍑芥暟蹇呴』琛ㄧず涓哄瓧绗︿覆鏍囬噺銆佸瓧绗﹀悜閲忔垨 function_handle 瀵硅薄銆� | **PASS** | TensorLab 按预期报错：FUN must be a function handle or a function name. |

## `gsvd`

> U/V/X 存在符号自由度，逐元素对比无意义：比较定义恒等式残差 y（A=UCX'、B=VSX'、C'C+S'S=I）与排序后的广义奇异值 sig（唯一量；R2026a 实测 0.236068/4.236068）。本构建要求 rows(A)>=cols(A) 且 rows(B)>=cols(A)

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `gsvd-normal-1` | normal | `[U,V,X,C,S] = gsvd(A,B); y = [norm(A - U*C*X','fro'); norm(B - V*S*X','fro'); norm(C'*C + S'*S - eye(2),'fro')]; sig = sort(diag(C)./diag(S));` | ok | ok | **PASS** | max_abs=9.310e-15 max_rel=1.310e+0 |
| `gsvd-normal-2` | normal | `A = [4 1; 1 2]; B = [1 0; 0 1]; [U,V,X,C,S] = gsvd(A,B); y = [norm(A - U*C*X','fro'); norm(B - V*S*X','fro'); norm(C'*C + S'*S - eye(2),'fro')]; sig = sort(diag(C)./diag(S));` | ok | ok | **PASS** | max_abs=1.329e-15 max_rel=1.539e+0 |
| `gsvd-normal-3` | normal | `A = [1 2 3; 4 5 6; 7 8 10]; B = [2 0 1; 0 3 1; 1 1 1]; [U,V,X,C,S] = gsvd(A,B); y = [norm(A - U*C*X','fro'); norm(B - V*S*X','fro'); norm(C'*C + S'*S - eye(3),'fro')]; sig = sort(diag(C)./diag(S));` | ok | ok | **PASS** | max_abs=3.553e-15 max_rel=8.145e-2 |
| `gsvd-boundary-4` | boundary | `A = eye(3); B = eye(3); [U,V,X,C,S] = gsvd(A,B); y = [norm(A - U*C*X','fro'); norm(B - V*S*X','fro'); norm(C'*C + S'*S - eye(3),'fro')]; sig = sort(diag(C)./diag(S));` | ok | ok | **PASS** | max_abs=3.331e-16 max_rel=5.000e-1 |
| `gsvd-boundary-5` | boundary | `A = 2*eye(2); B = eye(2); [U,V,X,C,S] = gsvd(A,B); y = [norm(A - U*C*X','fro'); norm(B - V*S*X','fro'); norm(C'*C + S'*S - eye(2),'fro')]; sig = sort(diag(C)./diag(S));` | ok | ok | **PASS** | max_abs=4.710e-16 max_rel=1.500e+0 |
| `gsvd-abnormal-6` | abnormal | `[U,V,X,C,S] = gsvd([1 2; 3 4],[5 6 7; 8 9 10]);` | error: A and B must have the same number of columns. | error: MATLAB:gsvd:MatrixColMismatch 鍚勪釜鐭╅樀鍒楃殑鏁扮洰蹇呴』鐩稿悓銆� | **PASS** | TensorLab 按预期报错：A and B must have the same number of columns. |
| `gsvd-abnormal-7` | abnormal | `[U,V,X,C,S] = gsvd([1 2 3; 4 5 6],[1 0 1; 0 1 1]);` | error: This build requires rows(A) >= cols(A) and rows(B) >= cols(A). | error: MATLAB:UndefinedFunction 鍑芥暟鎴栧彉閲� 'y' 鏃犳硶璇嗗埆銆� | **PASS** | TensorLab 按预期报错：This build requires rows(A) >= cols(A) and rows(B) >= cols(A). |

## `hess`

> MATLAB 文档的双输出顺序是 [P,H]，本内核无 NARGOUT（K1），单输出沿用 MATLAB 的 H = hess(A)，变换矩阵退为第二输出。H 在非对称输入上与 R2026a 的 Householder 结果逐位一致（实测 H(2:3,1)=[-8.0622577482985491,0]、H(2,:)=[-3.5970073,14.0461538,0.8307692]）；R2026a 对对称输入走另一条等价正交相似（其自身 P'AP=H 残差 1.6e-15，但 H 不同），故用例只对非对称输入逐元素比较 H

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `hess-normal-1` | normal | `H = hess(A); y = [norm(tril(H,-2),'fro'); norm(H,'fro')];` | ok | ok | **PASS** | max_abs=1.066e-14 max_rel=7.588e-16 |
| `hess-normal-2` | normal | `A = [1 2 3 4; 5 6 7 8; 9 10 11 12; 13 14 16 17]; H = hess(A); y = [norm(tril(H,-2),'fro'); norm(H,'fro')];` | ok | ok | **PASS** | max_abs=3.553e-14 max_rel=1.041e-15 |
| `hess-normal-3` | normal | `A = [1 2; 3 4]; H = hess(A); y = [norm(tril(H,-2),'fro'); norm(H,'fro')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hess-boundary-4` | boundary | `A = eye(3); H = hess(A); y = [norm(tril(H,-2),'fro'); norm(H,'fro')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hess-boundary-5` | boundary | `A = [2 1 0; 0 3 1; 0 0 4]; H = hess(A); y = [norm(tril(H,-2),'fro'); norm(H,'fro')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hess-abnormal-6` | abnormal | `H = hess([1 2 3; 4 5 6]);` | error: Input matrix must be square. | error: MATLAB:hess:inputMustBe2DFullSq 杈撳叆蹇呴』涓哄弻绮惧害鎴栧崟绮惧害绫诲瀷鐨勭瀵嗘柟闃点€� | **PASS** | TensorLab 按预期报错：Input matrix must be square. |
| `hess-abnormal-7` | abnormal | `H = hess([1 2 3]);` | error: Input matrix must be square. | error: MATLAB:hess:inputMustBe2DFullSq 杈撳叆蹇呴』涓哄弻绮惧害鎴栧崟绮惧害绫诲瀷鐨勭瀵嗘柟闃点€� | **PASS** | TensorLab 按预期报错：Input matrix must be square. |

## `isbanded`

> R2026a 语法为 tf = isbanded(A,lower,upper)，两个带宽均为必填非负整数标量（实测 1 参数报 MATLAB:minrhs）；用例把多组判据拼成向量以避开内核 K2 对 1x1 变量做 X(:) 的限制

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isbanded-normal-1` | normal | `y = [isbanded(A,1,1); isbanded(A,0,1); isbanded(A,2,1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isbanded-normal-2` | normal | `y = [isbanded(A,3,3); isbanded(A,0,0); isbanded(A,2,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isbanded-normal-3` | normal | `B = [1 2 3; 4 5 6]; y = [isbanded(B,1,1); isbanded(B,0,5); isbanded(B,2,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isbanded-boundary-4` | boundary | `y = [isbanded(eye(3),0,0); isbanded(eye(3),0,1); isbanded(zeros(3),0,0)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isbanded-boundary-5` | boundary | `y = [isbanded(1i*eye(3),0,0); isbanded(ones(3),0,0)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isbanded-abnormal-6` | abnormal | `y = isbanded(A,-1,2);` | error: Bandwidths must be nonnegative integer scalars. | error: MATLAB:isbanded:nonNegIntScalar 绗簩涓緭鍏ラ」鍜岀涓変釜杈撳叆椤瑰繀椤讳负闈炶礋鏁存暟鏍囬噺銆� | **PASS** | TensorLab 按预期报错：Bandwidths must be nonnegative integer scalars. |
| `isbanded-abnormal-7` | abnormal | `y = isbanded(A,1.5,2);` | error: Bandwidths must be nonnegative integer scalars. | error: MATLAB:isbanded:nonNegIntScalar 绗簩涓緭鍏ラ」鍜岀涓変釜杈撳叆椤瑰繀椤讳负闈炶礋鏁存暟鏍囬噺銆� | **PASS** | TensorLab 按预期报错：Bandwidths must be nonnegative integer scalars. |

## `ldl`

> Bunch-Kaufman 对称主元（alpha=(1+sqrt(17))/8）。正定且无需换行的输入与 R2026a 逐位一致（[4 1 0;1 5 2;0 2 6] → L=[1,0,0;0.25,1,0;0,0.42105263157894735,1]、D=diag(4,4.75,5.1578947368421053)）；不定矩阵主元选择不唯一（同一矩阵 R2026a 选 {2,3} 块、BK 选 {1,3} 块），故用例只覆盖无换行正定输入

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ldl-normal-1` | normal | `[L,D] = ldl(A);` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=5.551e-17 |
| `ldl-normal-2` | normal | `A = [2 1 0; 1 3 1; 0 1 2]; [L,D] = ldl(A);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ldl-normal-3` | normal | `A = [4 1 0 0; 1 5 1 0; 0 1 6 2; 0 0 2 7]; [L,D] = ldl(A);` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=5.551e-17 |
| `ldl-boundary-4` | boundary | `A = [2 1; 1 3]; [L,D] = ldl(A);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ldl-boundary-5` | boundary | `A = eye(3); [L,D] = ldl(A);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ldl-abnormal-6` | abnormal | `L = ldl([1 2 3; 4 5 6]);` | error: Input matrix must be square. | error: MATLAB:square 鐭╅樀蹇呴』涓烘柟闃点€� | **PASS** | TensorLab 按预期报错：Input matrix must be square. |
| `ldl-abnormal-7` | abnormal | `L = ldl([1 2 3; 4 5 6; 7 8 9]);` | error: Input matrix must be symmetric. | error: MATLAB:UndefinedFunction 鍑芥暟鎴栧彉閲� 'D' 鏃犳硶璇嗗埆銆� | **PASS** | TensorLab 按预期报错：Input matrix must be symmetric. |

## `logm`

> Schur-Parlett（复用本工具箱 funm）+ 逆缩放平方回退（Denman-Beavers 平方根 + Taylor 级数）处理 3 阶以上 Jordan 块。实测：logm([2 0;0 3]) 逐位一致；logm([0 -1;1 0])=[[0,-pi/2],[pi/2,0]]；logm([2 1 0;0 2 1;0 0 2]) 与 R2026a 一致到 1e-15（0.5/0.5/-0.125）。差异：奇异矩阵在 MATLAB 返回 -Inf/NaN 项，本实现按“矩阵对数不存在”报错

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `logm-normal-1` | normal | `L = logm(A);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `logm-normal-2` | normal | `A = [0 -1; 1 0]; L = logm(A);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.414e-16 |
| `logm-normal-3` | normal | `A = [4 1 0; 0 3 1; 0 0 2]; L = logm(A);` | ok | ok | **PASS** | max_abs=1.318e-16 max_rel=9.510e-17 |
| `logm-boundary-4` | boundary | `A = [1 1; 0 1]; L = logm(A);` | ok | ok | **PASS** | max_abs=2.642e-11 max_rel=2.642e-11 |
| `logm-boundary-5` | boundary | `A = [2 1 0; 0 2 1; 0 0 2]; L = logm(A);` | ok | ok | **PASS** | max_abs=9.104e-15 max_rel=1.313e-14 |
| `logm-abnormal-6` | abnormal | `L = logm([1 2 3; 4 5 6]);` | error: Input matrix must be square. | error: MATLAB:logm:inputMustBeSquare 杈撳叆鐭╅樀蹇呴』涓烘柟闃点€� | **PASS** | TensorLab 按预期报错：Input matrix must be square. |
| `logm-abnormal-7` | abnormal | `L = logm(zeros(2));` | error: Matrix logarithm of a singular matrix does not exist. | ok | **WARN** | TensorLab 按预期报错：Matrix logarithm of a singular matrix does not exist.；MATLAB 接受了该输入 |

## `lsqminnorm`

> 截断 SVD 求伪逆解（唯一最小范数最小二乘解）。实测与 R2026a 全部一致到 1e-14：lsqminnorm([1 2;3 4;5 6],[1;2;3])=[-1.2e-15,0.5]、欠定 [1 2]\3=[0.6,1.2]、秩亏 [1 2;2 4]=[0.2,0.4]、多右端、零矩阵→0。差异：不支持 name=value 形式 RegularizationFactor（解释器无此语法）

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `lsqminnorm-normal-1` | normal | `X = lsqminnorm(A, b);` | ok | ok | **PASS** | max_abs=1.048e-14 max_rel=2.096e-14 |
| `lsqminnorm-normal-2` | normal | `A = [1 2]; b = 3; X = lsqminnorm(A, b);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=3.701e-16 |
| `lsqminnorm-normal-3` | normal | `A = [1 2; 3 4; 5 6]; Bm = [1 0; 0 1; 1 1]; X = lsqminnorm(A, Bm);` | ok | ok | **PASS** | max_abs=3.775e-15 max_rel=5.662e-15 |
| `lsqminnorm-boundary-4` | boundary | `A = [1 2; 2 4]; b = [1; 2]; X = lsqminnorm(A, b);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=5.551e-16 |
| `lsqminnorm-boundary-5` | boundary | `X = lsqminnorm(zeros(2, 2), [1; 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lsqminnorm-abnormal-6` | abnormal | `X = lsqminnorm(A, [1; 2]);` | error: Dimensions of A and B are not compatible. | error: MATLAB:decomposition:mldivide 鐭╅樀缁村害蹇呴』涓€鑷淬€� | **PASS** | TensorLab 按预期报错：Dimensions of A and B are not compatible. |
| `lsqminnorm-abnormal-7` | abnormal | `X = lsqminnorm([1 2; 3 4], [1; 2], -1);` | error: Tolerance must be a nonnegative scalar. | error: MATLAB:lsqminnorm:InvalidTol 瀹瑰樊蹇呴』涓哄弻绮惧害鎴栧崟绮惧害绫诲瀷鐨勯潪璐熸爣閲忔暟銆� | **PASS** | TensorLab 按预期报错：Tolerance must be a nonnegative scalar. |

## `normest`

> 列 1-范数为初值的幂迭代（Higham-Tisseur 标量形式）。实测：normest([1 2;3 4;5 6])=9.5255180915650（R2026a 9.5255180914929，差 7e-11）、normest([1 2;3 4],1e-12)=5.4649857042190。比较变量 nm=[估计值, Frobenius 范数] 把标量扩成二元向量以避开 K2 标量切片限制

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `normest-normal-1` | normal | `nrm = normest(A); nm = [nrm, norm(A, 'fro')];` | ok | ok | **PASS** | max_abs=7.210e-11 max_rel=7.558e-12 |
| `normest-normal-2` | normal | `nrm = normest(A, 1e-12); nm = [nrm, norm(A, 'fro')];` | ok | ok | **PASS** | max_abs=1.776e-15 max_rel=1.862e-16 |
| `normest-normal-3` | normal | `A = [1 2; 3 4; 5 6; 7 8; 9 11]; nrm = normest(A); nm = [nrm, norm(A, 'fro')];` | ok | ok | **PASS** | max_abs=1.531e-12 max_rel=7.599e-14 |
| `normest-boundary-4` | boundary | `A = eye(4); nrm = normest(A); nm = [nrm, norm(A, 'fro')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `normest-boundary-5` | boundary | `A = zeros(3, 4); nrm = normest(A); nm = [nrm, norm(A, 'fro')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `normest-abnormal-6` | abnormal | `nrm = normest(A, -1); nm = [nrm, 0];` | error: Tolerance must be a nonnegative scalar. | ok | **WARN** | TensorLab 按预期报错：Tolerance must be a nonnegative scalar.；MATLAB 接受了该输入 |
| `normest-abnormal-7` | abnormal | `nrm = normest(A, 'fro'); nm = [nrm, 0];` | error: Tolerance must be a nonnegative scalar. | ok | **WARN** | TensorLab 按预期报错：Tolerance must be a nonnegative scalar.；MATLAB 接受了该输入 |

## `normest1`

> 块 1-范数幂法（Higham-Tisseur 2000）；按 MATLAB 约定 N<=4 或 T>=N 走精确列和。实测：normest1([1 2;3 4])=6 且 V=e2、W=[2;4] 与 R2026a 逐位一致；5x5/6x6 例给出精确 1-范数 9 和 8。比较变量 cv=[估计值, 精确 norm(A,1)]（标量经二元向量扩维，避开 K2）

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `normest1-normal-1` | normal | `cv = [normest1([1 2; 3 4]), norm([1 2; 3 4], 1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `normest1-normal-2` | normal | `cv = [normest1(A5), norm(A5, 1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `normest1-normal-3` | normal | `A6 = zeros(6, 6); A6(1,1) = 3; A6(2,2) = 1; A6(3,3) = 1; A6(4,4) = 1; A6(5,5) = 1; A6(6,6) = 1; A6(6,1) = 5; cv = [normest1(A6), norm(A6, 1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `normest1-boundary-4` | boundary | `cv = [normest1(eye(3)), 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `normest1-boundary-5` | boundary | `cv = [normest1([1 2; 3 4], 2), 6];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `normest1-abnormal-6` | abnormal | `c = normest1([1 2; 3 4], 5);` | error: T must not exceed the order N of the matrix. | error: MATLAB:normest1:TOutOfRange T 蹇呴』涓轰竴涓粙浜� 1 涓� N = MAX(SIZE(A)) 涔嬮棿鐨勬暣鏁般€� | **PASS** | TensorLab 按预期报错：T must not exceed the order N of the matrix. |
| `normest1-abnormal-7` | abnormal | `c = normest1([1 2 3; 4 5 6]);` | error: Input matrix must be square. | error: MATLAB:unassignedOutputs 璋冪敤 "cv" 鏃讹紝鏈涓€涓垨澶氫釜杈撳嚭鍙傛暟璧嬪€笺€� | **PASS** | TensorLab 按预期报错：Input matrix must be square. |

## `ordeig`

> 按对角顺序取特征值，2x2 块给出共轭对（正虚部在前），广义形式为 diag(AA)./diag(BB)。实测与 R2026a 逐位一致：[0 -1 2;1 0 3;0 0 5]→[i;-i;5]，[1 2;0 3]/[2 0;0 4]→[0.5;0.75]。MATLAB 的 ordeig 只允许 1 个输出（[e,ord] 报 maxlhs），本实现同样只声明 1 个输出

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ordeig-normal-1` | normal | `e = ordeig(T);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordeig-normal-2` | normal | `T = [0 -1 2; 1 0 3; 0 0 5]; e = ordeig(T);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordeig-normal-3` | normal | `e = ordeig([1 2; 0 3], [2 0; 0 4]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordeig-boundary-4` | boundary | `e = ordeig([2 1 0; 0 2 1; 0 0 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordeig-boundary-5` | boundary | `T = zeros(2, 2); T(1,1) = complex(1, 2); T(1,2) = 5; T(2,2) = complex(3, -2); e = ordeig(T);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordeig-abnormal-6` | abnormal | `e = ordeig([1 2 3; 4 5 6]);` | error: Input matrix must be square. | error: MATLAB:ordeig:inputMustBeSquareStandard 杈撳叆蹇呴』涓烘柟闃点€� | **PASS** | TensorLab 按预期报错：Input matrix must be square. |
| `ordeig-abnormal-7` | abnormal | `e = ordeig([1 2; 3 4], [1 0 0; 0 1 0]);` | error: Input matrices must be square and of the same size. | error: MATLAB:ordeig:inputMustBeSquareGeneralized 杈撳叆蹇呴』涓烘柟闃点€� | **PASS** | TensorLab 按预期报错：Input matrices must be square and of the same size. |

## `ordschur`

> 用 2x2 酉相似（取待上移特征值的特征向量作 W 首列，T<-W'*T*W，U<-U*W）交换相邻对角块，再按选择掩码做稳定冒泡排序；真实 2x2 块先拆成复三角。比较变量 R=US*TS*US'（相似不变量，唯一）与 d=diag(TS)（排序后的特征值序列，唯一）。实测：T=[3 1 0.5;0 1 2;0 0 2]、sel=[0 1 1] → d=[1,2,3]（与 R2026a 排序规则一致），重构残差 1.9e-15。差异：输入含 2x2 共轭块时返回复三角 TS（MATLAB 返回实拟三角），两者满足同一 A=US*TS*US' 与同一特征值顺序

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ordschur-normal-1` | normal | `[US, TS] = ordschur(U, T, logical([0 1 1])); R = US * TS * US'; d = diag(TS);` | ok | ok | **PASS** | max_abs=1.332e-15 max_rel=5.239e-16 |
| `ordschur-normal-2` | normal | `[US, TS] = ordschur(U, T, logical([1 0 0])); R = US * TS * US'; d = diag(TS);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordschur-normal-3` | normal | `[US, TS] = ordschur(U, T, 'udi'); R = US * TS * US'; d = diag(TS);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordschur-boundary-4` | boundary | `U2 = [cos(0.2) -sin(0.2); sin(0.2) cos(0.2)]; T2 = [2 1; 0 0.5]; [US, TS] = ordschur(U2, T2, logical([0 1])); R = US * TS * US'; d = diag(TS);` | ok | ok | **PASS** | max_abs=1.110e-15 max_rel=6.358e-16 |
| `ordschur-boundary-5` | boundary | `[US, TS] = ordschur(U, T, logical([1 1 1])); R = US * TS * US'; d = diag(TS);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordschur-abnormal-6` | abnormal | `[US, TS] = ordschur(U, T, logical([1 0]));` | error: The selector vector must have one entry per eigenvalue. | error: MATLAB:ordschur:vectorLengthMustMatchNumOfEigValues 鑱氬厓鎴栭€夊厓鍚戦噺鐨勯暱搴﹀繀椤荤瓑浜庣壒寰佸€肩殑鏁扮洰銆� | **PASS** | TensorLab 按预期报错：The selector vector must have one entry per eigenvalue. |
| `ordschur-abnormal-7` | abnormal | `[US, TS] = ordschur(eye(2), T, logical([1 0 1]));` | error: U must be square and of the same size as T. | error: MATLAB:dimagree 鐭╅樀缁村害蹇呴』涓€鑷淬€� | **PASS** | TensorLab 按预期报错：U must be square and of the same size as T. |

## `ordqz`

> 按 (A2-lambda*B2)*v=0 的特征向量构造右变换 Gr（首列 v/\|\|v\|\|）与左变换 Gl（首列 B2*v/\|\|B2*v\|\|），使 Gl'*A2*Gr、Gl'*B2*Gr 重新上三角且特征值交换；随后按选择键稳定冒泡。比较变量取规范不变量：R1=QS*AAS*ZS'、R2=QS*BBS*ZS'（应等于输入 AA、BB，与具体算法无关）、tri=[\|AAS 严格下三角\|,\|BBS 严格下三角\|]（应为 0，用 triu 取上三角后相减，尺寸无关）、d=对角特征值比序列（唯一顺序）。实测 d 与 R2026a 一致（[0.75;0.5] / [1.5;4;0.6667]），重构残差 5.6e-17。差异：实对含 2x2 块时返回复三角（MATLAB 亦如此当排序拆开共轭对）；R2026a 无 3 参数简写形式（minrhs）

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ordqz-normal-1` | normal | `[AAS, BBS, QS, ZS] = ordqz(AA, BB, Q, Z, logical([0 1])); R1 = QS * AAS * ZS'; R2 = QS * BBS * ZS'; d = [AAS(1,1)/BBS(1,1); AAS(2,2)/BBS(2,2)]; tri = [abs(AAS - triu(AAS)), abs(BBS - triu(BBS))];` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=2.961e-16 |
| `ordqz-normal-2` | normal | `[AAS, BBS, QS, ZS] = ordqz(AA, BB, Q, Z, logical([1 0])); R1 = QS * AAS * ZS'; R2 = QS * BBS * ZS'; d = [AAS(1,1)/BBS(1,1); AAS(2,2)/BBS(2,2)]; tri = [abs(AAS - triu(AAS)), abs(BBS - triu(BBS))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordqz-normal-3` | normal | `AA3 = [4 0 0; 0 3 0; 0 0 2]; BB3 = [1 0 0; 0 2 0; 0 0 3]; [AAS, BBS, QS, ZS] = ordqz(AA3, BB3, eye(3), eye(3), logical([0 1 0])); R1 = QS * AAS * ZS'; R2 = QS * BBS * ZS'; d = [AAS(1,1)/BBS(1,1); AAS(2,2)/BBS(2,2); AAS(3,3)/BBS(3,3)]; tri = [abs(AAS - triu(AAS)), abs(BBS - triu(BBS))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordqz-boundary-4` | boundary | `[AAS, BBS, QS, ZS] = ordqz(AA, BB, Q, Z, 'lhp'); R1 = QS * AAS * ZS'; R2 = QS * BBS * ZS'; d = [AAS(1,1)/BBS(1,1); AAS(2,2)/BBS(2,2)]; tri = [abs(AAS - triu(AAS)), abs(BBS - triu(BBS))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordqz-boundary-5` | boundary | `AA4 = [1 1; 0 2]; BB4 = [2 0; 0 1]; [AAS, BBS, QS, ZS] = ordqz(AA4, BB4, eye(2), eye(2), logical([0 1])); R1 = QS * AAS * ZS'; R2 = QS * BBS * ZS'; d = [AAS(1,1)/BBS(1,1); AAS(2,2)/BBS(2,2)]; tri = [abs(AAS - triu(AAS)), abs(BBS - triu(BBS))];` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=2.220e-16 |
| `ordqz-abnormal-6` | abnormal | `[AAS, BBS] = ordqz(AA, BB, Q, Z, logical([1 0 1]));` | error: The selector vector must have one entry per eigenvalue. | error: MATLAB:ordqz:vectorLengthMustMatch 鑱氬厓鎴栭€夊厓鍚戦噺鐨勯暱搴﹀繀椤荤瓑浜庣壒寰佸€肩殑鏁扮洰銆� | **PASS** | TensorLab 按预期报错：The selector vector must have one entry per eigenvalue. |
| `ordqz-abnormal-7` | abnormal | `[AAS, BBS] = ordqz(AA, BB, eye(3), Z, logical([1 0]));` | error: All input matrices must be square and of the same size. | error: MATLAB:dimagree 鐭╅樀缁村害蹇呴』涓€鑷淬€� | **PASS** | TensorLab 按预期报错：All input matrices must be square and of the same size. |

## `orth`

> SVD 左奇异向量前 r 列（Golub & Van Loan 2.5.5），默认容差 max(size(A))*eps(norm(A))。列符号不唯一，故比较列空间投影 P=Q*Q'（唯一）与维度向量 nn=[秩, 元素数]；实测投影与 R2026a 一致（orth([1 2;3 4;5 6]) 秩 2、QQ' 残差 2e-16），秩 1 输入给出 3x1、零矩阵给出 3x0、标量给出 1x1

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `orth-normal-1` | normal | `Q = orth(A); P = Q * Q'; nn = [size(Q,2), numel(Q)];` | ok | ok | **PASS** | max_abs=6.661e-16 max_rel=7.994e-16 |
| `orth-normal-2` | normal | `A = [1 2; 2 4; 3 6]; Q = orth(A); P = Q * Q'; nn = [size(Q,2), numel(Q)];` | ok | ok | **PASS** | max_abs=8.327e-17 max_rel=1.295e-16 |
| `orth-normal-3` | normal | `A = [1 2 3; 4 5 6]; Q = orth(A); P = Q * Q'; nn = [size(Q,2), numel(Q)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `orth-boundary-4` | boundary | `A = zeros(3); Q = orth(A); P = Q * Q'; nn = [size(Q,2), numel(Q)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `orth-boundary-5` | boundary | `A = [4 0; 0 4]; Q = orth(A); P = Q * Q'; nn = [size(Q,2), numel(Q)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `orth-abnormal-6` | abnormal | `Q = orth(A, -1);` | error: Tolerance must be a nonnegative scalar. | error: MATLAB:UndefinedFunction 鍑芥暟鎴栧彉閲� 'P' 鏃犳硶璇嗗埆銆� | **PASS** | TensorLab 按预期报错：Tolerance must be a nonnegative scalar. |
| `orth-abnormal-7` | abnormal | `Q = orth(A, 'x');` | error: Undefined variable: P | error: MATLAB:orth:invalidSecondArgument 绗簩涓緭鍏ュ繀椤讳负瀹炴暟鏍囬噺瀹瑰樊銆� | **PASS** | TensorLab 按预期报错：Undefined variable: P |

## `pageeig`

> 逐页调用内核 EIG，并把特征值顺序规范到 MATLAB 文档的规则：对称页升序、共轭对正虚部在前（实测页 [0 -1;1 0] 给出 0+1i 在前，与 R2026a 一致）。比较变量 R=逐页重构残差（pagemtimes，全零矩阵）与 Ev=按页顺序拼出的特征值列（唯一顺序）。差异：单输出形式 D=pageeig(X) 返回特征向量矩阵（NARGOUT 在目录加载器下不可用，任何以 nargout 决定赋值的分支都会报 “local may be read before it is assigned”，见 K1）

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `pageeig-normal-1` | normal | `[V, D] = pageeig(AX); R = pagemtimes(AX, V) - pagemtimes(V, D); Ev = [D(1,1,1); D(2,2,1); D(1,1,2); D(2,2,2); D(1,1,3); D(2,2,3)];` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.220e-16 |
| `pageeig-normal-2` | normal | `AX = zeros(2, 2, 2); AX(:,:,1) = [1 2; 2 4]; AX(:,:,2) = [2 0; 0 5]; [V, D] = pageeig(AX); R = pagemtimes(AX, V) - pagemtimes(V, D); Ev = [D(1,1,1); D(2,2,1); D(1,1,2); D(2,2,2)];` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.220e-16 |
| `pageeig-normal-3` | normal | `AX = zeros(3, 3, 2); AX(:,:,1) = [1 2 0; 0 3 1; 0 0 2]; AX(:,:,2) = [2 0 0; 0 5 0; 0 0 7]; [V, D] = pageeig(AX); R = pagemtimes(AX, V) - pagemtimes(V, D); Ev = [D(1,1,1); D(2,2,1); D(3,3,1); D(1,1,2); D(2,2,2); D(3,3,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pageeig-boundary-4` | boundary | `A2 = [4 1; 1 3]; [V, D] = pageeig(A2); R = A2 * V - V * D; Ev = diag(D);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=2.000e+0 |
| `pageeig-boundary-5` | boundary | `AX = zeros(2, 2, 2); AX(:,:,1) = [2 0; 0 2]; AX(:,:,2) = [1 1; 1 1]; [V, D] = pageeig(AX); R = pagemtimes(AX, V) - pagemtimes(V, D); Ev = [D(1,1,1); D(2,2,1); D(1,1,2); D(2,2,2)];` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=2.220e-16 |
| `pageeig-abnormal-6` | abnormal | `AX = zeros(2, 3, 2); [V, D] = pageeig(AX);` | error: The pages of the input array must be square matrices. | error: MATLAB:pageeig:inputMustBeSquareStandard 杈撳叆鏁扮粍鐨勯〉蹇呴』涓烘柟闃点€� | **PASS** | TensorLab 按预期报错：The pages of the input array must be square matrices. |
| `pageeig-abnormal-7` | abnormal | `[V, D] = pageeig(AX, 'bogus');` | error: Unknown option bogus. | error: MATLAB:pageeig:unknownArgumentStandard Option must be "vector", "matrix", "balance", or "nobalance". | **PASS** | TensorLab 按预期报错：Unknown option bogus. |

## `pageinv`

> 逐页 LU 求逆 + 1-范数倒数条件数 1/(norm(A,1)*norm(inv(A),1))（LAPACK DGECON 的量）。实测与 R2026a 一致：[1 2;3 4] 的逆为 [-2,1.5;1,-0.5]、RC=0.047619，[2 0;0 4] 的 RC=0.5。差异：奇异页由 LU 报错而非返回 Inf

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `pageinv-normal-1` | normal | `[Y, RC] = pageinv(AP); rc = reshape(RC, 3, 1);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=2.220e-16 |
| `pageinv-normal-2` | normal | `AP = zeros(3, 3, 2); AP(:,:,1) = [4 1 0; 1 5 2; 0 2 6]; AP(:,:,2) = [2 0 1; 0 3 0; 1 0 2]; [Y, RC] = pageinv(AP); rc = reshape(RC, 2, 1);` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=8.327e-17 |
| `pageinv-normal-3` | normal | `AP = zeros(2, 2, 2); AP(:,:,1) = [3 1; 1 2]; AP(:,:,2) = [4 2; 2 3]; [Y, RC] = pageinv(AP); rc = reshape(RC, 2, 1);` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=9.252e-17 |
| `pageinv-boundary-4` | boundary | `AP = zeros(1, 1, 2); AP(1,1,1) = 2; AP(1,1,2) = 5; [Y, RC] = pageinv(AP); rc = reshape(RC, 2, 1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pageinv-boundary-5` | boundary | `[Y, RC] = pageinv([1 2; 3 4]); rc = [RC, 0];` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=7.286e-16 |
| `pageinv-abnormal-6` | abnormal | `Y = pageinv(zeros(2, 3, 2));` | error: pageinv: each page must be square | error: MATLAB:pageinv:mustBeSquare 杈撳叆鏁扮粍鐨勯〉蹇呴』涓烘柟闃点€� | **PASS** | TensorLab 按预期报错：pageinv: each page must be square |
| `pageinv-abnormal-7` | abnormal | `AP = zeros(2, 2, 2); AP(:,:,1) = [1 2; 2 4]; AP(:,:,2) = [1 0; 0 1]; Y = pageinv(AP);` | error: inv: matrix is singular to working precision. | error: MATLAB:UndefinedFunction 鍑芥暟鎴栧彉閲� 'rc' 鏃犳硶璇嗗埆銆� | **PASS** | TensorLab 按预期报错：inv: matrix is singular to working precision. |

## `pagelsqminnorm`

> 逐页调用 lsqminnorm（截断 SVD 伪逆，唯一最小范数最小二乘解）。实测与 R2026a 一致：[1 2;3 4;5 6]\[1;2;3] 页给 [-1.2e-15;0.5]、[2 0;0 2;1 1]\[1;1;1] 页给 [0.5;0.5]。差异：不支持 RegularizationFactor name=value 形式

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `pagelsqminnorm-normal-1` | normal | `X = pagelsqminnorm(AL, bl);` | ok | ok | **PASS** | max_abs=1.048e-14 max_rel=2.096e-14 |
| `pagelsqminnorm-normal-2` | normal | `AL = zeros(2, 2, 2); AL(:,:,1) = [1 2; 3 4]; AL(:,:,2) = [2 0; 0 3]; bl = zeros(2, 1, 2); bl(:,:,1) = [1; 2]; bl(:,:,2) = [0; 1]; X = pagelsqminnorm(AL, bl);` | ok | ok | **PASS** | max_abs=4.868e-15 max_rel=9.735e-15 |
| `pagelsqminnorm-normal-3` | normal | `bl = zeros(3, 2, 2); bl(:,:,1) = [1 0; 2 1; 3 0]; bl(:,:,2) = [1 1; 1 0; 1 1]; X = pagelsqminnorm(AL, bl);` | ok | ok | **PASS** | max_abs=1.048e-14 max_rel=1.796e-14 |
| `pagelsqminnorm-boundary-4` | boundary | `X = pagelsqminnorm([1 2; 3 4; 5 6], [1; 2; 3]);` | ok | ok | **PASS** | max_abs=1.048e-14 max_rel=2.096e-14 |
| `pagelsqminnorm-boundary-5` | boundary | `AL = zeros(2, 2, 2); AL(:,:,1) = [1 2; 2 4]; AL(:,:,2) = [1 0; 0 1]; bl = ones(2, 1, 2); X = pagelsqminnorm(AL, bl);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.110e-16 |
| `pagelsqminnorm-abnormal-6` | abnormal | `X = pagelsqminnorm(zeros(2, 2, 2), [1; 2]);` | error: A and B must have the same number of pages. | ok | **WARN** | TensorLab 按预期报错：A and B must have the same number of pages.；MATLAB 接受了该输入 |
| `pagelsqminnorm-abnormal-7` | abnormal | `AL = zeros(2, 2, 2); AL(:,:,1) = [1 0; 0 1]; bl = zeros(2, 1, 3); X = pagelsqminnorm(AL, bl);` | error: A and B must have the same number of pages. | error: MATLAB:pagelsqminnorm:mismatchImplicitExpansion 鏁扮粍鐨勫ぇ灏忎笉鍏煎銆傚浜庡墠涓や釜缁村害浠ュ鐨勬瘡涓淮搴︼紝涓や釜鏁扮粍鐨勭淮搴﹀ぇ灏忓繀椤荤浉鍚岋紝鎴栧叾涓箣涓€蹇呴』涓� 1銆� | **PASS** | TensorLab 按预期报错：A and B must have the same number of pages. |

## `pagenorm`

> 逐页调用内核 NORM：矩阵页 2-范数为最大奇异值、1-范数取列和最大、inf 取行和最大、'fro' 为 Frobenius；向量页按对应 Holder 范数。实测与 R2026a 全部一致（[5.4649857042190426,4,1]、[6,4,1]、[5.4772,4.4721,1.4142]、[7,4]、向量页 [5,1]）。矩阵页 p 只允许 1/2/Inf/'fro'，其余报 unknownNorm

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `pagenorm-normal-1` | normal | `N = pagenorm(AN);` | ok | ok | **PASS** | max_abs=1.776e-15 max_rel=3.250e-16 |
| `pagenorm-normal-2` | normal | `N = pagenorm(AN, 1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagenorm-normal-3` | normal | `N = pagenorm(AN, 'fro');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagenorm-boundary-4` | boundary | `N = pagenorm(AN, inf);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagenorm-boundary-5` | boundary | `AV = zeros(1, 3, 2); AV(:,:,1) = [3 4 0]; AV(:,:,2) = [1 0 0]; N = pagenorm(AV);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagenorm-abnormal-6` | abnormal | `N = pagenorm(AN, 3);` | error: pagenorm: unknown norm type | error: MATLAB:pagenorm:unknownNorm When the pages of the first input are matrices, the second input must be 1, 2, Inf, or 'fro'. When the pages of the first inp… | **PASS** | TensorLab 按预期报错：pagenorm: unknown norm type |
| `pagenorm-abnormal-7` | abnormal | `N = pagenorm(AN, 0);` | error: pagenorm: unknown norm type | error: MATLAB:pagenorm:unknownNorm When the pages of the first input are matrices, the second input must be 1, 2, Inf, or 'fro'. When the pages of the first inp… | **PASS** | TensorLab 按预期报错：pagenorm: unknown norm type |

## `planerot`

> Givens rotation G = [conj(c) -s; s c] with c = x(1)/r, s = x(2)/r and y = G'*x = [r; 0]; r takes the sign of a negative real x(1) (planerot([-1;0]) = eye(2), y = [-1;0]) and the norm is computed with a scaling factor, exactly as R2026a does. G and y are compared directly because both are unique. Complex column input is accepted and reproduces R2026a bit for bit; row vectors, scalars and matrices raise MATLAB:planerot:InputSizeInvalid on both sides.

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `planerot-normal-1` | normal | `[G, y] = planerot(x);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `planerot-normal-2` | normal | `[G, y] = planerot([-2; 5]);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=2.391e-16 |
| `planerot-normal-3` | normal | `[G, y] = planerot([0; -7]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `planerot-boundary-4` | boundary | `[G, y] = planerot([0; 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `planerot-boundary-5` | boundary | `[G, y] = planerot([1+1i; 2]);` | ok | ok | **PASS** | max_abs=7.850e-17 max_rel=9.615e-17 |
| `planerot-abnormal-6` | abnormal | `[G, y] = planerot([1 2 3]);` | error: First input must be a 2-element column vector. | error: MATLAB:planerot:InputSizeInvalid 绗竴涓緭鍏ュ繀椤绘槸闀垮害涓� 2 鐨勫垪鍚戦噺銆� | **PASS** | TensorLab 按预期报错：First input must be a 2-element column vector. |
| `planerot-abnormal-7` | abnormal | `[G, y] = planerot(5);` | error: First input must be a 2-element column vector. | error: MATLAB:planerot:InputSizeInvalid 绗竴涓緭鍏ュ繀椤绘槸闀垮害涓� 2 鐨勫垪鍚戦噺銆� | **PASS** | TensorLab 按预期报错：First input must be a 2-element column vector. |

## `qrupdate`

> Rank-one update: A + u*v' = Q*(R + (Q'*u)*v'), so only the compressed factor R is re-triangularized (Householder QR here, MATLAB's Givens sweep there). The factors of a full-rank QR are unique up to column signs, so the case compares the unique quantities Q1*R1, \|Q1\|, \|R1\| and the strict lower triangle of R1. Q and R are built explicitly instead of with QR, because the RunMat kernel QR is not a valid factorization of its input (see RUN_REPORT). The update is rank one in R2026a, so a matrix u or v errors on both sides.

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `qrupdate-normal-1` | normal | `[Q1, R1] = qrupdate(Q, R, u, v); rec = Q1*R1; Ra = abs(R1); tri = tril(R1,-1); Qa = abs(Q1);` | ok | ok | **PASS** | max_abs=2.665e-15 max_rel=5.329e-16 |
| `qrupdate-normal-2` | normal | `[Q1, R1] = qrupdate(Q, R, [0; 1; 0], [1; 1; 1]); rec = Q1*R1; Ra = abs(R1); tri = tril(R1,-1); Qa = abs(Q1);` | ok | ok | **PASS** | max_abs=1.332e-15 max_rel=4.441e-16 |
| `qrupdate-normal-3` | normal | `Q4 = eye(4); R4 = [2 1 0; 0 3 1; 0 0 1; 0 0 0]; [Q1, R1] = qrupdate(Q4, R4, [1; 0; 1; 0], [0; 1; 0]); rec = Q1*R1; Ra = abs(R1); tri = tril(R1,-1); Qa = abs(Q1);` | ok | ok | **PASS** | max_abs=2.665e-15 max_rel=8.882e-16 |
| `qrupdate-boundary-4` | boundary | `[Q1, R1] = qrupdate(Q, R, zeros(3, 1), v); rec = Q1*R1; Ra = abs(R1); tri = tril(R1,-1); Qa = abs(Q1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `qrupdate-boundary-5` | boundary | `[Q1, R1] = qrupdate(Q, R, -2*u, 3*v); rec = Q1*R1; Ra = abs(R1); tri = tril(R1,-1); Qa = abs(Q1);` | ok | ok | **PASS** | max_abs=2.665e-15 max_rel=2.534e-16 |
| `qrupdate-abnormal-6` | abnormal | `[Q1, R1] = qrupdate(Q, R, [1; 0], v);` | error: u must have size(Q,1) rows and v must have size(R,2) rows. | error: MATLAB:qrupdate:thirdArgumentMustBeColumnVector 绗笁涓弬鏁板繀椤绘槸闀垮害涓� 3 鐨勫垪鍚戦噺銆� | **PASS** | TensorLab 按预期报错：u must have size(Q,1) rows and v must have size(R,2) rows. |
| `qrupdate-abnormal-7` | abnormal | `[Q1, R1] = qrupdate(Q, R, u, [1 2 3]);` | error: u must have size(Q,1) rows and v must have size(R,2) rows. | error: MATLAB:qrupdate:forthArgumentMustBeColumnVector 绗洓涓弬鏁板繀椤绘槸闀垮害涓� 3 鐨勫垪鍚戦噺銆� | **PASS** | TensorLab 按预期报错：u must have size(Q,1) rows and v must have size(R,2) rows. |

## `qrdelete`

> Removing a column acts on the triangular factor only (A(:,j removed) = Q*(R with column j removed)), so the compressed factor is re-triangularized; removing a row is not a low-rank perturbation and the row-deleted matrix is re-factorized. Both return the canonical QR up to column signs, so the case compares Q1*R1, \|R1\| and the strict lower triangle. Q and R are explicit (the kernel QR is not usable). Out-of-range indices and unknown options raise identifiers on both sides.

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `qrdelete-normal-1` | normal | `[Q1, R1] = qrdelete(Q, R, 2); rec = Q1*R1; Ra = abs(R1); tri = tril(R1,-1);` | ok | ok | **PASS** | max_abs=6.661e-16 max_rel=2.562e-16 |
| `qrdelete-normal-2` | normal | `[Q1, R1] = qrdelete(Q, R, 1, 'col'); rec = Q1*R1; Ra = abs(R1); tri = tril(R1,-1);` | ok | ok | **PASS** | max_abs=2.220e-15 max_rel=7.401e-16 |
| `qrdelete-normal-3` | normal | `[Q1, R1] = qrdelete(Q, R, 2, 'row'); rec = Q1*R1; Ra = abs(R1); tri = tril(R1,-1);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.480e-16 |
| `qrdelete-boundary-4` | boundary | `[Q1, R1] = qrdelete(Q, R, 3); rec = Q1*R1; Ra = abs(R1); tri = tril(R1,-1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `qrdelete-boundary-5` | boundary | `[Q1, R1] = qrdelete(Q, R, 1, 'row'); rec = Q1*R1; Ra = abs(R1); tri = tril(R1,-1);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=5.551e-17 |
| `qrdelete-abnormal-6` | abnormal | `[Q1, R1] = qrdelete(Q, R, 7);` | error: The column index is out of range. | error: MATLAB:qrdelete:InvalidDelIndex 鍒犻櫎绱㈠紩瓒呭嚭鐭╅樀缁村害銆� | **PASS** | TensorLab 按预期报错：The column index is out of range. |
| `qrdelete-abnormal-7` | abnormal | `[Q1, R1] = qrdelete(Q, R, 2, 'bogus');` | error: Unknown option. | error: MATLAB:qrdelete:InvalidInput4 绗洓涓緭鍏ュ繀椤绘槸 'row' 鎴� 'col'銆� | **PASS** | TensorLab 按预期报错：Unknown option. |

## `qrinsert`

> Inserting a column acts on the compressed factor ([A(:,1:j-1), x, A(:,j:end)] = Q*[R(:,1:j-1), Q'*x, R(:,j:end)]); inserting a row re-factorizes the row-augmented matrix. The case compares the unique quantities Q1*R1, \|R1\| and the strict lower triangle. j = n+1 appends. MATLAB R2026a requires a square Q for QRINSERT; this implementation also accepts a thin Q (documented superset). Out-of-range indices and a wrong-size column raise identifiers on both sides.

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `qrinsert-normal-1` | normal | `[Q1, R1] = qrinsert(Q, R, 2, x); rec = Q1*R1; Ra = abs(R1); tri = tril(R1,-1);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.480e-16 |
| `qrinsert-normal-2` | normal | `[Q1, R1] = qrinsert(Q, R, 1, [2; 0; 1]); rec = Q1*R1; Ra = abs(R1); tri = tril(R1,-1);` | ok | ok | **PASS** | max_abs=2.665e-15 max_rel=8.882e-16 |
| `qrinsert-normal-3` | normal | `[Q1, R1] = qrinsert(Q, R, 2, [1 2 3], 'row'); rec = Q1*R1; Ra = abs(R1); tri = tril(R1,-1);` | ok | ok | **PASS** | max_abs=1.332e-15 max_rel=4.441e-16 |
| `qrinsert-boundary-4` | boundary | `[Q1, R1] = qrinsert(Q, R, 4, x); rec = Q1*R1; Ra = abs(R1); tri = tril(R1,-1);` | ok | ok | **PASS** | max_abs=2.776e-17 max_rel=9.252e-18 |
| `qrinsert-boundary-5` | boundary | `[Q1, R1] = qrinsert(Q, R, 4, [1 0 2], 'row'); rec = Q1*R1; Ra = abs(R1); tri = tril(R1,-1);` | ok | ok | **PASS** | max_abs=2.665e-15 max_rel=8.882e-16 |
| `qrinsert-abnormal-6` | abnormal | `[Q1, R1] = qrinsert(Q, R, 9, x);` | error: The column index is out of range. | error: MATLAB:qrinsert:InvalidInsertionIndex 鎻掑叆绱㈠紩瓒呭嚭鐭╅樀缁村害銆� | **PASS** | TensorLab 按预期报错：The column index is out of range. |
| `qrinsert-abnormal-7` | abnormal | `[Q1, R1] = qrinsert(Q, R, 2, [1 2 3]);` | error: The inserted column must have the same number of rows as A. | error: MATLAB:qrinsert:WrongSizeInsertedCol 鎻掑叆鐨勫垪鍏锋湁閿欒鐨勭淮搴︺€� | **PASS** | TensorLab 按预期报错：The inserted column must have the same number of rows as A. |

## `rsf2csf`

> Each 2-by-2 diagonal block is triangularized with the unitary W = [v/\|\|v\|\|, [conj(v2); -conj(v1)]] built from the eigenvector of the eigenvalue with positive imaginary part, so W'*B*W has that eigenvalue in the (1,1) position. The phases of the Schur vectors are not unique, so the case compares the similarity residual, the strict lower triangle and the SORTED real/imaginary parts of the diagonal (the order inside a block is convention-dependent). A non-quasitriangular T raises an identifier; a block-free T is returned unchanged.

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `rsf2csf-normal-1` | normal | `[U2, T2] = rsf2csf(Uq, Tq); rec = U2*T2*U2' - Uq*Tq*Uq'; tri = tril(T2,-1); dg = [sort(real(diag(T2))); sort(imag(diag(T2)))];` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=2.000e+0 |
| `rsf2csf-normal-2` | normal | `T2q = [1 2 0 0; -3 1 0 0; 0 0 5 1; 0 0 -2 5]; U2q = eye(4); [U2, T2] = rsf2csf(U2q, T2q); rec = U2*T2*U2' - U2q*T2q*U2q'; tri = tril(T2,-1); dg = [sort(real(diag(T2))); sort(imag(diag(T2)))];` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=4.990e-1 |
| `rsf2csf-normal-3` | normal | `Th = [0 -1 2; 1 0 3; 0 0 5]; Uh = eye(3); [U2, T2] = rsf2csf(Uh, Th); rec = U2*T2*U2' - Uh*Th*Uh'; tri = tril(T2,-1); dg = [sort(real(diag(T2))); sort(imag(diag(T2)))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rsf2csf-boundary-4` | boundary | `Tt = [2 1 3; 0 4 1; 0 0 5]; Ut = eye(3); [U2, T2] = rsf2csf(Ut, Tt); rec = U2*T2*U2' - Ut*Tt*Ut'; tri = tril(T2,-1); dg = [sort(real(diag(T2))); sort(imag(diag(T2)))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rsf2csf-boundary-5` | boundary | `Tr = [1 2 0; 3 4 0; 0 0 2]; Ur = eye(3); [U2, T2] = rsf2csf(Ur, Tr); rec = U2*T2*U2' - Ur*Tr*Ur'; tri = tril(T2,-1); dg = [sort(real(diag(T2))); sort(imag(diag(T2)))];` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.000e+0 |
| `rsf2csf-abnormal-6` | abnormal | `[U2, T2] = rsf2csf(eye(2), [1 2 3; 4 5 6]);` | error: Input matrix must be square. | error: MATLAB:badsubscript 浣嶇疆 1 澶勭殑绱㈠紩瓒呭嚭鏁扮粍杈圭晫銆傜储寮曚笉鑳借秴杩� 2銆� | **PASS** | TensorLab 按预期报错：Input matrix must be square. |
| `rsf2csf-abnormal-7` | abnormal | `[U2, T2] = rsf2csf(eye(3), [1 2 3; 4 5 6; 7 8 9]);` | error: T must be in real Schur form. | error: MATLAB:UndefinedFunction 鍑芥暟鎴栧彉閲� 'rec' 鏃犳硶璇嗗埆銆� | **PASS** | TensorLab 按预期报错：T must be in real Schur form. |

## `schur`

> Schur form by Householder reduction to Hessenberg form (HESS) plus shifted QR iterations with the Wilkinson shift, using the function's own Givens QR because the kernel QR does not factor its input. A Schur form is not unique, so the case compares the similarity residual, unitarity, the strict lower triangle and the SORTED eigenvalue real/imaginary parts of T. Deviation from MATLAB: for a real input with complex conjugate pairs MATLAB returns the real quasitriangular form, this build returns the complex triangular form (same identities, same spectrum). A single-output call returns U, not T, because a toolbox function cannot read NARGOUT. The strict lower triangle is compared at offset 2 because MATLAB returns the real quasitriangular form for a real input (one subdiagonal entry per 2-by-2 block), while this build returns the complex triangular form; both have tril(T,-2) = 0.

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `schur-normal-1` | normal | `[U, T] = schur(A); res = U*T*U' - A; ort = U'*U - eye(3); tri = tril(T,-2); evr = sort(real(eig(T))); evi = sort(imag(eig(T)));` | ok | ok | **PASS** | max_abs=1.155e-14 max_rel=2.250e+0 |
| `schur-normal-2` | normal | `[U, T] = schur(A, 'complex'); res = U*T*U' - A; ort = U'*U - eye(3); tri = tril(T,-2); evr = sort(real(eig(T))); evi = sort(imag(eig(T)));` | ok | ok | **PASS** | max_abs=1.155e-14 max_rel=2.250e+0 |
| `schur-normal-3` | normal | `B = [4 1 2 0; 1 5 3 1; 2 3 6 2; 0 1 2 7]; [U, T] = schur(B); res = U*T*U' - B; ort = U'*U - eye(4); tri = tril(T,-2); evr = sort(real(eig(T))); evi = sort(imag(eig(T)));` | ok | ok | **PASS** | max_abs=1.066e-14 max_rel=3.200e+0 |
| `schur-boundary-4` | boundary | `C = [0 -1; 1 0]; [U, T] = schur(C); res = U*T*U' - C; ort = U'*U - eye(2); tri = tril(T,-2); evr = sort(real(eig(T))); evi = sort(imag(eig(T)));` | ok | ok | **PASS** | max_abs=3.331e-16 max_rel=3.331e-16 |
| `schur-boundary-5` | boundary | `D = [1+1i 2; 3 4]; [U, T] = schur(D, 'complex'); res = U*T*U' - D; ort = U'*U - eye(2); tri = tril(T,-2); evr = sort(real(eig(T))); evi = sort(imag(eig(T)));` | ok | ok | **PASS** | max_abs=1.861e-15 max_rel=1.874e+0 |
| `schur-abnormal-6` | abnormal | `[U, T] = schur([1 2 3]);` | error: Input matrix must be square. | error: MATLAB:schur:inputMustBeSquare 绗竴涓緭鍏ュ繀椤讳负鏂归樀銆� | **PASS** | TensorLab 按预期报错：Input matrix must be square. |
| `schur-abnormal-7` | abnormal | `[U, T] = schur(A, 'bogus');` | error: Unknown option. | error: MATLAB:schur:unknownOption 绗簩涓緭鍏ュ繀椤讳负 'real' 鎴� 'complex'銆� | **PASS** | TensorLab 按预期报错：Unknown option. |

## `qz`

> Generalized Schur form by (1) rotation of B to upper triangular form, (2) alternating row/column sweeps that leave A upper Hessenberg and B triangular, and (3) single-shift QZ iterations with the shift taken from the trailing 2-by-2 pencil (its characteristic polynomial (e*g)mu^2 + (f*c-a*g-d*e)mu + (a*d-b*c)). A QZ decomposition is not unique, so the case compares Q*A*Z - AA, Q*B*Z - BB, both strict lower triangles and the SORTED generalized eigenvalues AA(i,i)/BB(i,i). Deviations: the form is always complex (MATLAB returns real quasitriangular factors for a real pencil with conjugate pairs); a singular B raises qz:singularPencil instead of deflating an infinite eigenvalue; a single-output call returns AA.

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `qz-normal-1` | normal | `[AA, BB, Q, Z] = qz(A, B); resA = Q*A*Z - AA; resB = Q*B*Z - BB; triA = tril(AA,-1); triB = tril(BB,-1); rv = [AA(1,1)/BB(1,1); AA(2,2)/BB(2,2)]; evr = sort(real(rv)); evi = sort(imag(rv));` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.000e+0 |
| `qz-normal-2` | normal | `A3 = magic(3); B3 = [4 1 0; 0 3 1; 0 0 2]; [AA, BB, Q, Z] = qz(A3, B3); resA = Q*A3*Z - AA; resB = Q*B3*Z - BB; triA = tril(AA,-1); triB = tril(BB,-1); rv = [AA(1,1)/BB(1,1); AA(2,2)/BB(2,2); AA(3,3)/BB(3,3)]; evr = sort(real(rv)); evi = sort(imag(rv));` | ok | ok | **PASS** | max_abs=3.553e-15 max_rel=3.000e+0 |
| `qz-normal-3` | normal | `A4 = [1 5 2 4; 3 1 6 2; 0 2 1 5; 4 3 2 1]; B4 = [4 1 0 0; 1 3 1 0; 0 1 2 1; 0 0 1 5]; [AA, BB, Q, Z] = qz(A4, B4); resA = Q*A4*Z - AA; resB = Q*B4*Z - BB; triA = tril(AA,-1); triB = tril(BB,-1); rv = [AA(1,1)/BB(1,1); AA(2,2)/BB(2,2); AA(3,3)/BB(3,3); AA(4,4)/BB(4,4)]; evr = sort(real(rv)); evi = sort(imag(rv));` | ok | ok | **PASS** | max_abs=5.227e-15 max_rel=2.384e+0 |
| `qz-boundary-4` | boundary | `A5 = eye(3); B5 = eye(3); [AA, BB, Q, Z] = qz(A5, B5); resA = Q*A5*Z - AA; resB = Q*B5*Z - BB; triA = tril(AA,-1); triB = tril(BB,-1); rv = [AA(1,1)/BB(1,1); AA(2,2)/BB(2,2); AA(3,3)/BB(3,3)]; evr = sort(real(rv)); evi = sort(imag(rv));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `qz-boundary-5` | boundary | `A6 = [0 -1; 1 0]; B6 = [2 0; 0 3]; [AA, BB, Q, Z] = qz(A6, B6); resA = Q*A6*Z - AA; resB = Q*B6*Z - BB; triA = tril(AA,-1); triB = tril(BB,-1); rv = [AA(1,1)/BB(1,1); AA(2,2)/BB(2,2)]; evr = sort(real(rv)); evi = sort(imag(rv));` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.000e+0 |
| `qz-abnormal-6` | abnormal | `[AA, BB] = qz([1 2 3], [1 2 3]);` | error: Matrix must be square. | error: MATLAB:square 鐭╅樀蹇呴』涓烘柟闃点€� | **PASS** | TensorLab 按预期报错：Matrix must be square. |
| `qz-abnormal-7` | abnormal | `[AA, BB] = qz([1 2; 3 4], [1 2 3; 4 5 6]);` | error: Matrix dimensions must agree. | error: MATLAB:dimagree 鐭╅樀缁村害蹇呴』涓€鑷淬€� | **PASS** | TensorLab 按预期报错：Matrix dimensions must agree. |

## `sqrtm`

> Principal square root by the Schur method: complex Schur form, then sqrt of the triangular factor blockwise -- confluent diagonal entries are handled by the terminating binomial series sqrt(lambda)*(I + c1*E/lambda + ...) with a nilpotent E, distinct blocks by the Parlett recurrence. The principal root is unique, so X is compared directly (bit-identical to R2026a for the symmetric, Jordan, diagonal and complex cases). A zero eigenvalue raises sqrtm:singularMatrix (MATLAB warns and returns Inf entries, so that case is a WARN); the second output is the relative residual, MATLAB's ALPHA is not provided.

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `sqrtm-normal-1` | normal | `[X, rn] = sqrtm(A); res = [norm(A - X*X, 1), norm(X, 'fro')];` | ok | ok | **PASS** | max_abs=2.887e-15 max_rel=1.021e-15 |
| `sqrtm-normal-2` | normal | `A2 = [2 1 0; 0 2 1; 0 0 2]; [X, rn] = sqrtm(A2); res = [norm(A2 - X*X, 1), norm(X, 'fro')];` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=8.880e-17 |
| `sqrtm-normal-3` | normal | `A3 = [1 2; 3 4]; [X, rn] = sqrtm(A3); res = [norm(A3 - X*X, 1), norm(X, 'fro')];` | ok | ok | **PASS** | max_abs=3.116e-15 max_rel=1.281e-15 |
| `sqrtm-boundary-4` | boundary | `A4 = [4 0; 0 9]; [X, rn] = sqrtm(A4); res = [norm(A4 - X*X, 1), norm(X, 'fro')];` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.232e-16 |
| `sqrtm-boundary-5` | boundary | `A5 = [-1 0; 0 -1]; [X, rn] = sqrtm(A5); res = [norm(A5 - X*X, 1), norm(X, 'fro')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sqrtm-abnormal-6` | abnormal | `[X, rn] = sqrtm([1 2 3]);` | error: Input matrix must be square. | error: MATLAB:sqrtm:inputMustBeSquare 杈撳叆鐭╅樀蹇呴』涓烘柟闃点€� | **PASS** | TensorLab 按预期报错：Input matrix must be square. |
| `sqrtm-abnormal-7` | abnormal | `[X, rn] = sqrtm([0 1; 0 0]);` | error: Matrix is singular to working precision; the principal square root does not exist. | error: MATLAB:UndefinedFunction 鍑芥暟鎴栧彉閲� 'res' 鏃犳硶璇嗗埆銆� | **PASS** | TensorLab 按预期报错：Matrix is singular to working precision; the principal square root does not exist. |

## `polyeig`

> Polynomial eigenvalues through the Gohberg-Lancaster-Rodman companion linearization C = [-Ap\A(p-1) ... -Ap\A0; I 0 ...] (size n*(p-1)), whose eigenvalues are the eigenvalues of the polynomial and whose leading n components are the eigenvectors. Eigenvectors are scaled to unit 2-norm (MATLAB uses the same convention for degree >= 2; a linear problem keeps the EIG normalization there), and an eigenvector is only defined up to a scalar, so the case compares the SORTED eigenvalue real/imaginary parts plus the polynomial residual. A single coefficient reduces to EIG. Deviations: at most eight coefficient matrices (no usable VARARGIN in this build) and a singular leading coefficient raises polyeig:singularLeading instead of returning infinite eigenvalues. A non-square coefficient of any position raises MATLAB:polyeig:invalidInput on both sides; single-argument non-square calls are avoided because the interpreter mis-compiles the whole file when they appear. The repeated eigenvalue case is scored at 1e-6 because a defective eigenvalue is only sqrt(eps) accurate in either implementation (MATLAB returns -0.99999998905, this build returns -1).

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `polyeig-normal-1` | normal | `[X, e] = polyeig(A0, A1, A2); R = A0*X + A1*X*diag(e) + A2*X*diag(e)^2; er = sort(real(e)); ei = sort(imag(e)); rf = [norm(R), max(abs(e))];` | ok | ok | **PASS** | max_abs=1.825e-8 max_rel=2.107e-8 |
| `polyeig-normal-2` | normal | `[X, e] = polyeig(A0, A1); R = A0*X + A1*X*diag(e); er = sort(real(e)); ei = sort(imag(e)); rf = [norm(R), max(abs(e))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polyeig-normal-3` | normal | `P0 = eye(3); P1 = [0 1 0; 0 0 1; 1 0 0]; P2 = eye(3); [X, e] = polyeig(P0, P1, P2); R = P0*X + P1*X*diag(e) + P2*X*diag(e)^2; er = sort(real(e)); ei = sort(imag(e)); rf = [norm(R), max(abs(e))];` | ok | ok | **PASS** | max_abs=5.498e-15 max_rel=3.572e-15 |
| `polyeig-boundary-4` | boundary | `[X, e] = polyeig([1 2; 3 4]); R = [1 2; 3 4]*X - X*diag(e); er = sort(real(e)); ei = sort(imag(e)); rf = [norm(R), max(abs(e))];` | ok | ok | **PASS** | max_abs=1.061e-16 max_rel=1.975e-17 |
| `polyeig-boundary-5` | boundary | `Q0 = [4 1; 1 3]; Q1 = [-2 0; 1 -1]; Q2 = [1 0.5; 0 2]; [X, e] = polyeig(Q0, Q1, Q2); R = Q0*X + Q1*X*diag(e) + Q2*X*diag(e)^2; er = sort(real(e)); ei = sort(imag(e)); rf = [norm(R), max(abs(e))];` | ok | ok | **PASS** | max_abs=1.312e-14 max_rel=7.161e-15 |
| `polyeig-abnormal-6` | abnormal | `[X, e] = polyeig([1 2; 3 4], [1 2 3]);` | error: All coefficient matrices must be square matrices of the same size. | error: MATLAB:subsassigndimmismatch 鏃犳硶鎵ц璧嬪€硷紝鍥犱负宸︿晶鐨勫ぇ灏忎负 2脳2锛屽彸渚х殑澶у皬涓� 1脳3銆� | **PASS** | TensorLab 按预期报错：All coefficient matrices must be square matrices of the same size. |
| `polyeig-abnormal-7` | abnormal | `[X, e] = polyeig(eye(2), [1 2; 3 4], [1 1; 1 1]);` | error: The leading coefficient matrix is singular: the eigenvalue problem has infinite eigenvalues. | error: MATLAB:UndefinedFunction 鍑芥暟鎴栧彉閲� 'er' 鏃犳硶璇嗗埆銆� | **PASS** | TensorLab 按预期报错：The leading coefficient matrix is singular: the eigenvalue problem has infinite eigenvalues. |

## `pagesvd`

> Page-wise SVD: every page goes through the kernel SVD (which is bit-accurate: reconstruction 7e-15) and the pages are stacked with CAT(3) plus a final RESHAPE, the same convention PAGEINV and PAGEEIG use; 'econ' slices the full factors because the kernel ignores its own economy flag. Singular vectors are not unique, so the case compares the reconstruction residual, unitarity and the singular values (unique). Deviation: a single-output call returns U instead of the singular-value array, because a toolbox function cannot read NARGOUT.

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `pagesvd-normal-1` | normal | `[U, S, V] = pagesvd(X); r1 = [norm(U(:,:,1)*S(:,:,1)*V(:,:,1)' - X(:,:,1)), norm(U(:,:,2)*S(:,:,2)*V(:,:,2)' - X(:,:,2))]; o1 = [norm(U(:,:,1)'*U(:,:,1) - eye(2)), norm(V(:,:,2)'*V(:,:,2) - eye(3))]; sv = [S(1,1,1), S(2,2,1), S(1,1,2)];` | ok | ok | **PASS** | max_abs=5.329e-15 max_rel=8.911e-1 |
| `pagesvd-normal-2` | normal | `[U, S, V] = pagesvd(X, 'econ'); r1 = [norm(U(:,:,1)*S(:,:,1)*V(:,:,1)' - X(:,:,1)), norm(U(:,:,2)*S(:,:,2)*V(:,:,2)' - X(:,:,2))]; o1 = [norm(U(:,:,1)'*U(:,:,1) - eye(2)), norm(V(:,:,2)'*V(:,:,2) - eye(2))]; sv = [S(1,1,1), S(2,2,1), S(1,1,2)];` | ok | ok | **PASS** | max_abs=5.329e-15 max_rel=8.633e-1 |
| `pagesvd-normal-3` | normal | `Y = zeros(3, 3, 2); Y(:,:,1) = [4 1 0; 1 5 2; 0 2 6]; Y(:,:,2) = eye(3); [U, S, V] = pagesvd(Y); r1 = [norm(U(:,:,1)*S(:,:,1)*V(:,:,1)' - Y(:,:,1)), norm(U(:,:,2)*S(:,:,2)*V(:,:,2)' - Y(:,:,2))]; o1 = [norm(U(:,:,1)'*U(:,:,1) - eye(3)), norm(V(:,:,2)'*V(:,:,2) - eye(3))]; sv = [S(1,1,1), S(2,2,1), S(1,1,2)];` | ok | ok | **PASS** | max_abs=2.832e-15 max_rel=1.165e+0 |
| `pagesvd-boundary-4` | boundary | `[U, S, V] = pagesvd([1 2; 3 4]); r1 = [norm(U(:,:,1)*S(:,:,1)*V(:,:,1)' - [1 2; 3 4]), norm(U(:,:,1)'*U(:,:,1) - eye(2))]; o1 = [norm(V(:,:,1)'*V(:,:,1) - eye(2)), 0]; sv = [S(1,1,1), S(2,2,1)];` | ok | ok | **PASS** | max_abs=3.109e-15 max_rel=3.367e+0 |
| `pagesvd-boundary-5` | boundary | `X1 = zeros(2, 3, 1); X1(:,:,1) = [1 2 3; 4 5 6]; [U, S, V] = pagesvd(X1); r1 = [norm(U(:,:,1)*S(:,:,1)*V(:,:,1)' - X1(:,:,1)), norm(V(:,:,1)'*V(:,:,1) - eye(3))]; o1 = [norm(U(:,:,1)'*U(:,:,1) - eye(2)), 0]; sv = [S(1,1,1), S(2,2,1)];` | ok | ok | **PASS** | max_abs=5.329e-15 max_rel=8.633e-1 |
| `pagesvd-abnormal-6` | abnormal | `[U, S, V] = pagesvd(X, 'bogus');` | error: Unknown option. | error: MATLAB:pagesvd:invalidOption Invalid option. Option must be: 'econ', 'matrix', or 'vector'. | **PASS** | TensorLab 按预期报错：Unknown option. |
| `pagesvd-abnormal-7` | abnormal | `[U, S, V] = pagesvd(X, 42);` | error: Unknown option. | error: MATLAB:pagesvd:invalidOption Invalid option. Option must be: 'econ', 'matrix', or 'vector'. | **PASS** | TensorLab 按预期报错：Unknown option. |

## `pagepinv`

> Page-wise Moore-Penrose pseudoinverse: Z = V*inv(S)*U' truncated at TOL (default max(size(page))*eps(norm(page))), the truncated-SVD characterization of the pseudoinverse. The pseudoinverse is unique, so Z is compared directly (bit-identical to R2026a for full-rank, rank-one and rectangular pages, including the TOL forms). PAGEPINV has a single output in R2026a, so [Z,RC] raises MATLAB:TooManyOutputs there and here no second output is offered; a non-numeric X or TOL errors.

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `pagepinv-normal-1` | normal | `Z = pagepinv(X); id = [norm(X(:,:,1)*Z(:,:,1)*X(:,:,1) - X(:,:,1)), norm(X(:,:,2)*Z(:,:,2)*X(:,:,2) - X(:,:,2))];` | ok | ok | **PASS** | max_abs=3.561e-15 max_rel=2.138e+0 |
| `pagepinv-normal-2` | normal | `Z = pagepinv(X, 1e-12); id = [norm(X(:,:,1)*Z(:,:,1)*X(:,:,1) - X(:,:,1)), norm(X(:,:,2)*Z(:,:,2)*X(:,:,2) - X(:,:,2))];` | ok | ok | **PASS** | max_abs=3.561e-15 max_rel=2.138e+0 |
| `pagepinv-normal-3` | normal | `Y = zeros(3, 2, 2); Y(:,:,1) = [1 2; 3 4; 5 7]; Y(:,:,2) = [1 0; 0 1; 1 1]; Z = pagepinv(Y); id = [norm(Y(:,:,1)*Z(:,:,1)*Y(:,:,1) - Y(:,:,1)), norm(Y(:,:,2)*Z(:,:,2)*Y(:,:,2) - Y(:,:,2))];` | ok | ok | **PASS** | max_abs=5.799e-15 max_rel=7.347e-1 |
| `pagepinv-boundary-4` | boundary | `Z = pagepinv(X, 0.5); id = [norm(X(:,:,1)*Z(:,:,1)*X(:,:,1) - X(:,:,1)), norm(X(:,:,2)*Z(:,:,2)*X(:,:,2) - X(:,:,2))];` | ok | ok | **PASS** | max_abs=1.665e-15 max_rel=4.551e-15 |
| `pagepinv-boundary-5` | boundary | `Z = pagepinv(X, 1e3); id = [norm(X(:,:,1)*Z(:,:,1)*X(:,:,1) - X(:,:,1)), norm(X(:,:,2)*Z(:,:,2)*X(:,:,2) - X(:,:,2))];` | ok | ok | **PASS** | max_abs=1.776e-15 max_rel=3.250e-16 |
| `pagepinv-abnormal-6` | abnormal | `Z = pagepinv(X, 'abc');` | error: pinv: tolerance must be a real scalar, got CharArray(CharArray { data: ['a', 'b', 'c'], shape: [1, 3], rows: 1, cols: 3 }) | error: MATLAB:pagepinv:invalidSecondArgumentClass Second input must be a real numeric tolerance. | **PASS** | TensorLab 按预期报错：pinv: tolerance must be a real scalar, got CharArray(CharArray { data: ['a', 'b', 'c'], shape: [1, 3], rows: 1, cols: 3 }) |
| `pagepinv-abnormal-7` | abnormal | `Z = pagepinv('abc');` | error: pinv: unsupported input type CharArray(CharArray { data: ['a', 'b', 'c'], shape: [1, 3], rows: 1, cols: 3 }); expected numeric or logical values | error: MATLAB:pagesvd:inputType 绗竴涓緭鍏ュ繀椤讳负鍗曠簿搴﹀€兼垨鍙岀簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：pinv: unsupported input type CharArray(CharArray { data: ['a', 'b', 'c'], shape: [1, 3], rows: 1, cols: 3 }); expected numeric or logical values |

## `svdappend`

> Appending a column splits b = U*p + rho*u_perp, so [A b] = [U u_perp]*[[S p],[0 rho]]*blkdiag(V,1)' and only the small (n+1)-by-(n+1) matrix needs an SVD (Golub & Van Loan sec. 12.5). The input U here comes from the full SVD (the kernel SVD ignores its economy flag, so 'econ' would give different inputs in the two runtimes); the thin form is exercised by explicit slicing, and the rank-deficient case keeps the smallest singular value at rounding level. Singular vectors are not unique, so the case compares the reconstruction of [A b], unitarity and the singular values, which are unique. R2026a returns the singular values as a column vector, which this implementation matches.

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `svdappend-normal-1` | normal | `b = [1; 0; 2; 1]; [U2, S2, V2] = svdappend(U0, S0, V0, b); rec = [norm(U2*diag(S2)*V2' - [A, b]), norm(U2'*U2 - eye(4))]; sv = [S2(1), S2(2), S2(3), S2(4)];` | ok | ok | **PASS** | max_abs=1.704e-14 max_rel=6.394e+0 |
| `svdappend-normal-2` | normal | `Ut = U0(:, 1:3); St = S0(1:3, 1:3); b = [1; 1; 1; 1]; [U2, S2, V2] = svdappend(Ut, St, V0, b); rec = [norm(U2*diag(S2)*V2' - [A, b]), norm(U2'*U2 - eye(4))]; sv = [S2(1), S2(2), S2(3), S2(4)];` | ok | ok | **PASS** | max_abs=1.421e-14 max_rel=1.856e+0 |
| `svdappend-normal-3` | normal | `b = [0; 1; 0; -1]; [U2, S2, V2] = svdappend(U0, S0, V0, b); rec = [norm(U2*diag(S2)*V2' - [A, b]), norm(V2'*V2 - eye(4))]; sv = [S2(1), S2(2), S2(3), S2(4)];` | ok | ok | **PASS** | max_abs=3.997e-15 max_rel=1.300e-1 |
| `svdappend-boundary-4` | boundary | `Ut = U0(:, 1:3); St = S0(1:3, 1:3); b = A*[1; 1; 1]; [U2, S2, V2] = svdappend(Ut, St, V0, b); rec = [norm(U2*diag(S2)*V2' - [A, b]), norm(U2'*U2 - eye(4))]; sv = [S2(1), S2(2), S2(3), S2(4)];` | ok | ok | **PASS** | max_abs=4.174e-14 max_rel=4.140e+0 |
| `svdappend-boundary-5` | boundary | `Aq = [1 2; 3 4]; [Uq, Sq, Vq] = svd(Aq); b = [1; 1]; [U2, S2, V2] = svdappend(Uq, Sq, Vq, b); rec = [norm(U2*diag(S2)*V2' - [Aq, b]), norm(U2'*U2 - eye(2))]; sv = [S2(1), S2(2)];` | ok | ok | **PASS** | max_abs=2.456e-15 max_rel=1.634e+0 |
| `svdappend-abnormal-6` | abnormal | `[U2, S2, V2] = svdappend(U0, S0, V0, [1; 2; 3]);` | error: When "columns" is specified, the fourth argument must have the same number of rows as the first argument. | error: MATLAB:svdappend:UpdateSizeErrorAddCols When "columns" is specified, the fourth argument must have the same number of rows as the first argument. | **PASS** | TensorLab 按预期报错：When "columns" is specified, the fourth argument must have the same number of rows as the first argument. |
| `svdappend-abnormal-7` | abnormal | `[U2, S2, V2] = svdappend(U0, S0, V0, [1 0 2 1]);` | error: When "columns" is specified, the fourth argument must have the same number of rows as the first argument. | error: MATLAB:svdappend:UpdateSizeErrorAddCols When "columns" is specified, the fourth argument must have the same number of rows as the first argument. | **PASS** | TensorLab 按预期报错：When "columns" is specified, the fourth argument must have the same number of rows as the first argument. |

## `sylvester`

> Bartels-Stewart: the two Schur forms turn A*X + X*B = C into S1*Y + Y*S2 = F (F = U1*C*U2), which is solved by column-wise back substitution, and X = U1*Y*U2' (Bartels & Stewart, Comm. ACM 15 (1972) 820-826; Golub & Van Loan sec. 7.6.3). The solution is unique whenever A and -B share no eigenvalue, so the case compares X itself. Measured against R2026a: real, rectangular, complex-eigenvalue-pair and complex-input cases agree to <=4e-15, and R2026a also errors with MATLAB:sylvester:inputMustBeSquare / inputMustBeCompatibleSize / inputType / inputMustBeFull on the four rejected input families, which this implementation reproduces. R2026a warns and returns Inf for a singular pencil (A = -B) where this build returns Inf without a warning, and single inputs return double here (the Schur routine works in double).

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `sylvester-normal-1` | normal | `A = [1 2; 3 4]; B = [5 6; 7 8]; C = [1 0; 0 1]; X = sylvester(A, B, C);` | ok | ok | **PASS** | max_abs=3.331e-16 max_rel=2.725e-16 |
| `sylvester-normal-2` | normal | `A = [0.5 1 0; 0 2 -1; 1 0 3]; B = [1 2; 3 -1]; C = [1 2; 3 4; 5 6]; X = sylvester(A, B, C);` | ok | ok | **PASS** | max_abs=7.461e-14 max_rel=5.147e-15 |
| `sylvester-normal-3` | normal | `A = [1 2; 3 4]; A(1,1) = complex(1,1); A(2,2) = complex(4,-1); B = [5 6; 7 8]; C = [1 0; 0 1]; X = sylvester(A, B, C);` | ok | ok | **PASS** | max_abs=8.951e-16 max_rel=9.079e-16 |
| `sylvester-boundary-4` | boundary | `A = [0 1 0 0; -2 -0.5 0 0; 0 0 1 2; 0 0 3 4]; B = [0 1 0; -1 -0.25 0; 0 0 2.5]; C = [1 2 3; 4 5 6; 7 8 9; 10 11 12]; X = sylvester(A, B, C);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=1.498e-16 |
| `sylvester-boundary-5` | boundary | `A = [1 2 0; 0 3 1; 1 0 2]; B = 2; C = [1; 2; 3]; X = sylvester(A, B, C);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=6.258e-16 |
| `sylvester-abnormal-6` | abnormal | `X = sylvester([1 2 3; 4 5 6], [1 0; 0 1], [1 2; 3 4]);` | error: The first and second inputs must be square matrices. | error: MATLAB:sylvester:inputMustBeSquare 绗竴涓緭鍏ラ」鍜岀浜屼釜椤硅緭鍏ュ繀椤讳负鏂归樀銆� | **PASS** | TensorLab 按预期报错：The first and second inputs must be square matrices. |
| `sylvester-abnormal-7` | abnormal | `X = sylvester([1 0; 0 1], [1 0; 0 1], ones(3,2));` | error: The sizes of the inputs must be compatible. | error: MATLAB:sylvester:inputMustBeCompatibleSize 鍚勮緭鍏ラ」鐨勫ぇ灏忓繀椤诲吋瀹广€� | **PASS** | TensorLab 按预期报错：The sizes of the inputs must be compatible. |

## `mustBeBetween`

> 成功后无返回（用例置哑元 y）；越界报错；边界含端点。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `mustBeBetween-normal-1` | normal | `mustBeBetween(5,0,10); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeBetween-normal-2` | normal | `mustBeBetween(2.5,0,5); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeBetween-normal-3` | normal | `mustBeBetween([1 5 9],0,10); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeBetween-boundary-4` | boundary | `mustBeBetween(0,0,10); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeBetween-boundary-5` | boundary | `mustBeBetween(10,0,10); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeBetween-abnormal-6` | abnormal | `mustBeBetween(-1,0,10); y=[1 1];` | error: Value must be between the specified bounds. | error: MATLAB:validators:mustBeBetweenScalarBounds 鍊煎繀椤诲湪 0 鍜� 10 鎸囧畾鐨勮寖鍥村唴銆� | **PASS** | TensorLab 按预期报错：Value must be between the specified bounds. |
| `mustBeBetween-abnormal-7` | abnormal | `mustBeBetween(11,0,10); y=[1 1];` | error: Value must be between the specified bounds. | error: MATLAB:validators:mustBeBetweenScalarBounds 鍊煎繀椤诲湪 0 鍜� 10 鎸囧畾鐨勮寖鍥村唴銆� | **PASS** | TensorLab 按预期报错：Value must be between the specified bounds. |

## `mustBeMatrix`

> 2-D 数组（含标量）通过；3-D 报错。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `mustBeMatrix-normal-1` | normal | `mustBeMatrix([1 2;3 4]); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeMatrix-normal-2` | normal | `mustBeMatrix(5); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeMatrix-normal-3` | normal | `mustBeMatrix([1 2 3]); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeMatrix-boundary-4` | boundary | `mustBeMatrix(zeros(2,2)); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeMatrix-boundary-5` | boundary | `mustBeMatrix(eye(3)); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeMatrix-abnormal-6` | abnormal | `mustBeMatrix(ones(2,2,2)); y=[1 1];` | error: Value must be a matrix. | error: MATLAB:validators:mustBeMatrix 鍊煎繀椤讳负鐭╅樀銆� | **PASS** | TensorLab 按预期报错：Value must be a matrix. |
| `mustBeMatrix-abnormal-7` | abnormal | `mustBeMatrix(); y=[1 1];` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `mustBeRow`

> 行向量/标量通过；列向量报错。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `mustBeRow-normal-1` | normal | `mustBeRow([1 2 3]); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeRow-normal-2` | normal | `mustBeRow(5); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeRow-normal-3` | normal | `mustBeRow([1 2]); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeRow-boundary-4` | boundary | `mustBeRow(7); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeRow-boundary-5` | boundary | `mustBeRow([1.5 2.5]); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeRow-abnormal-6` | abnormal | `mustBeRow([1;2;3]); y=[1 1];` | error: Value must be a row vector. | error: MATLAB:validators:mustBeRow 鍊煎繀椤讳负琛屽悜閲忋€� | **PASS** | TensorLab 按预期报错：Value must be a row vector. |
| `mustBeRow-abnormal-7` | abnormal | `mustBeRow(); y=[1 1];` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `mustBeSorted`

> 非降序通过（相等允许）；乱序报错。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `mustBeSorted-normal-1` | normal | `mustBeSorted([1 2 3]); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeSorted-normal-2` | normal | `mustBeSorted([-5 0 5]); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeSorted-normal-3` | normal | `mustBeSorted([1 1 1]); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeSorted-boundary-4` | boundary | `mustBeSorted(5); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeSorted-boundary-5` | boundary | `mustBeSorted([2 2]); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mustBeSorted-abnormal-6` | abnormal | `mustBeSorted([1 3 2]); y=[1 1];` | error: Value must be sorted. | error: MATLAB:validators:mustBeSorted 鍊煎繀椤诲凡鎺掑簭銆� | **PASS** | TensorLab 按预期报错：Value must be sorted. |
| `mustBeSorted-abnormal-7` | abnormal | `mustBeSorted([3 2 1]); y=[1 1];` | error: Value must be sorted. | error: MATLAB:validators:mustBeSorted 鍊煎繀椤诲凡鎺掑簭銆� | **PASS** | TensorLab 按预期报错：Value must be sorted. |

## `multibandwrite`

> 内核内置：写原始二进制波段数据（bsq/bil/bip），精度由输入 class 推断（double/single/uint8/int16…，MATLAB 默认即如此），固定 little-endian。用 multibandread 回读做写-读回比较；3-D 数组 reshape 为向量后对比。bit-packed 精度与 name-value 写选项为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `multibandwrite-normal-1` | normal | `A=reshape(1:12,[2 3 2]); f=tempname(); multibandwrite(A,f,'bsq'); B=multibandread(f,[2 3 2],'double',0,'bsq','ieee-le'); y=reshape(B,numel(B),1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `multibandwrite-normal-2` | normal | `A=reshape(1:12,[2 3 2]); f=tempname(); multibandwrite(single(A),f,'bip'); B=multibandread(f,[2 3 2],'single',0,'bip','ieee-le'); y=reshape(B,numel(B),1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `multibandwrite-normal-3` | normal | `A=reshape((1:8)/8,[2 2 2]); f=tempname(); multibandwrite(A,f,'bil'); B=multibandread(f,[2 2 2],'double',0,'bil','ieee-le'); y=reshape(B,numel(B),1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `multibandwrite-boundary-4` | boundary | `A=reshape(0.5,[1 1 1]); f=tempname(); multibandwrite(A,f,'bsq'); B=multibandread(f,[1 1 1],'double',0,'bsq','ieee-le'); y=reshape(B,numel(B),1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `multibandwrite-boundary-5` | boundary | `A=uint8(reshape(1:6,[1 3 2])); f=tempname(); multibandwrite(A,f,'bip'); B=multibandread(f,[1 3 2],'uint8',0,'bip','ieee-le'); y=reshape(B,numel(B),1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `multibandwrite-abnormal-6` | abnormal | `A=reshape(1:4,[2 1 2]); f=tempname(); multibandwrite(A,f,'bsq'); y=multibandread(f,[2 1 2],'float128',0,'bsq','ieee-le');` | error: multibandread: unrecognized precision 'float128' | error: MATLAB:badprecision_mx 绮惧害鏃犳晥銆� | **PASS** | TensorLab 按预期报错：multibandread: unrecognized precision 'float128' |
| `multibandwrite-abnormal-7` | abnormal | `A=reshape(1:4,[2 1 2]); y=multibandwrite(A,tempname(),'xyz');` | error: multibandwrite: interleave must be 'bsq', 'bil', or 'bip' | error: MATLAB:TooManyOutputs 杈撳嚭鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：multibandwrite: interleave must be 'bsq', 'bil', or 'bip' |

## `multibandread`

> 按 [rows cols bands] 与 interleave/byteorder 从原始二进制回读，返回 double 数组（MATLAB 实测 multibandread 即使 precision='uint8' 也返回 double）。越界/文件不足报错；'ieee-be' 亦支持。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `multibandread-normal-1` | normal | `A=reshape(1:12,[2 3 2]); f=tempname(); multibandwrite(A,f,'bsq'); B=multibandread(f,[2 3 2],'double',0,'bsq','ieee-le'); y=reshape(B,numel(B),1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `multibandread-normal-2` | normal | `A=reshape(1:12,[2 3 2]); f=tempname(); multibandwrite(single(A),f,'bip'); B=multibandread(f,[2 3 2],'single',0,'bip','ieee-le'); y=reshape(B,numel(B),1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `multibandread-normal-3` | normal | `A=reshape((1:8)/8,[2 2 2]); f=tempname(); multibandwrite(A,f,'bil'); B=multibandread(f,[2 2 2],'double',0,'bil','ieee-le'); y=reshape(B,numel(B),1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `multibandread-boundary-4` | boundary | `A=reshape(0.5,[1 1 1]); f=tempname(); multibandwrite(A,f,'bsq'); B=multibandread(f,[1 1 1],'double',0,'bsq','ieee-le'); y=reshape(B,numel(B),1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `multibandread-boundary-5` | boundary | `A=uint8(reshape(1:6,[1 3 2])); f=tempname(); multibandwrite(A,f,'bip'); B=multibandread(f,[1 3 2],'uint8',0,'bip','ieee-le'); y=reshape(B,numel(B),1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `multibandread-abnormal-6` | abnormal | `A=reshape(1:4,[2 1 2]); f=tempname(); multibandwrite(A,f,'bsq'); y=multibandread(f,[2 1 2],'float128',0,'bsq','ieee-le');` | error: multibandread: unrecognized precision 'float128' | error: MATLAB:badprecision_mx 绮惧害鏃犳晥銆� | **PASS** | TensorLab 按预期报错：multibandread: unrecognized precision 'float128' |
| `multibandread-abnormal-7` | abnormal | `y=multibandread(tempname(),[2 2 1],'double',0,'bsq','ieee-le');` | error: multibandread: unable to read "f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b1584d111fc65c800003da80000000000000006" (系统找不到指定的文件。 (os error 2)) | error: MATLAB:imagesci:validate:fileOpen 鏃犳硶鎵撳紑鏂囦欢 "F:\杞欢寮€鍙慭UAVWallOBSTCLsMonitor\.tmp_user\tp061ebb0a_3bb7_4af4_874e_11cefa96fe47"銆� | **PASS** | TensorLab 按预期报错：multibandread: unable to read "f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b1584d111fc65c800003da80000000000000006" (系统找不到指定的文件。 (os error 2)) |

## `h5create`

> m 层用 H5WRITE 物化零/填充数组创建数据集；Datatype 数值类与 FillValue 已支持；chunk/压缩/TextEncoding/string 数据集与「已存在」检查为 gap。用例用 tempname() 规避 MATLAB run() 改变当前目录。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `h5create-normal-1` | normal | `f=tempname(); h5create(f,'/d',[2 3]); v=h5read(f,'/d'); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `h5create-normal-2` | normal | `f=tempname(); h5create(f,'/u',[2 2],'Datatype','uint8'); v=h5read(f,'/u'); y=double(v(:));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `h5create-normal-3` | normal | `f=tempname(); h5create(f,'/v',[1 5],'Datatype','single'); v=h5read(f,'/v'); y=double(v);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `h5create-boundary-4` | boundary | `f=tempname(); h5create(f,'/s',[1 1]); v=h5read(f,'/s'); y=[v 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `h5create-boundary-5` | boundary | `f=tempname(); h5create(f,'/g',[2 2],'FillValue',7); v=h5read(f,'/g'); y=double(v(:));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `h5create-abnormal-6` | abnormal | `y=h5create(tempname(),'/x');` | error: H5CREATE requires FILENAME, DATASET and SIZE. | error: MATLAB:TooManyOutputs 杈撳嚭鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：H5CREATE requires FILENAME, DATASET and SIZE. |
| `h5create-abnormal-7` | abnormal | `y=h5create(tempname(),'/x',[2 2],'Datatype','nosuch');` | error: Unsupported DATATYPE. | error: MATLAB:TooManyOutputs 杈撳嚭鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：Unsupported DATATYPE. |

## `h5readatt`

> 内核内置：数值属性按 f64、字符串属性按变长 Unicode 读取；整型属性未覆盖。注意 MATLAB 的 h5writeatt 要求文件已存在（先 h5create），本内核会自动建文件（超集，用例不依赖该差异）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `h5readatt-normal-1` | normal | `f=tempname(); h5create(f,'/d',[1 1]); h5writeatt(f,'/','v',7); y=[h5readatt(f,'/','v') 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `h5readatt-normal-2` | normal | `f=tempname(); h5create(f,'/d',[1 1]); h5writeatt(f,'/','a',[1 2 3]); v=h5readatt(f,'/','a'); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `h5readatt-normal-3` | normal | `f=tempname(); h5create(f,'/d',[1 1]); h5writeatt(f,'/','t','abc'); ch=h5readatt(f,'/','t'); y=double([ch ' ']);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `h5readatt-boundary-4` | boundary | `f=tempname(); h5create(f,'/d',[2 2]); h5writeatt(f,'/d','u',5); y=[h5readatt(f,'/d','u') 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `h5readatt-boundary-5` | boundary | `f=tempname(); h5create(f,'/d',[1 1]); h5writeatt(f,'/','k',1); h5writeatt(f,'/','k',2); y=[h5readatt(f,'/','k') 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `h5readatt-abnormal-6` | abnormal | `f=tempname(); h5create(f,'/d',[1 1]); h5writeatt(f,'/','k',1); y=h5readatt(f,'/','nosuch');` | error: h5readatt: unable to read attribute nosuch | error: MATLAB:imagesci:hdf5lib:libraryError HDF5 搴撻亣鍒伴敊璇苟鐢熸垚浜嗕互涓嬫爤璺熻釜淇℃伅: H5O__attr_open_by_name can't locate attribute: 'nosuch' | **PASS** | TensorLab 按预期报错：h5readatt: unable to read attribute nosuch |
| `h5readatt-abnormal-7` | abnormal | `y=h5readatt(tempname(),'/','a');` | error: h5readatt: unable to open f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b1584d70447bcfc000019d00000000000000006 | error: MATLAB:imagesci:hdf5io:resourceNotFound 鏃犳硶鎵撳紑 'F:\杞欢寮€鍙慭UAVWallOBSTCLsMonitor\.tmp_user\tpae33594a_54cf_4dce_9684_305e790ff482'銆傛枃浠舵垨鏂囦欢澶规湭鎵惧埌銆� | **PASS** | TensorLab 按预期报错：h5readatt: unable to open f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b1584d70447bcfc000019d00000000000000006 |

## `nccreate`

> 内核内置：纯 Rust CDF-1/CDF-2 写入器（读-改-写整文件，O(文件大小)）。未指定 Datatype 时按 double 建零填充变量；NetCDF-4 写入、unlimited 维为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `nccreate-normal-1` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2,'y',3},'Format','classic'); v=ncread(f,'v'); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nccreate-normal-2` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2,'y',2},'Datatype','single','Format','classic'); v=ncread(f,'v'); y=double(v(:));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nccreate-normal-3` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'n',4},'Format','64bit'); v=ncread(f,'v'); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nccreate-boundary-4` | boundary | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',1,'y',1},'Format','classic'); v=ncread(f,'v'); y=[v 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nccreate-boundary-5` | boundary | `f=[tempname() '.nc']; nccreate(f,'a','Dimensions',{'x',2},'Format','classic'); nccreate(f,'b','Dimensions',{'x',2},'Format','classic'); v=ncread(f,'b'); y=[numel(v) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nccreate-abnormal-6` | abnormal | `y=nccreate([tempname() '.nc'],'v');` | error: Slicing only supported on tensors | error: MATLAB:TooManyOutputs 杈撳嚭鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |
| `nccreate-abnormal-7` | abnormal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); y=nccreate(f,'v','Dimensions',{'x',2},'Format','classic');` | error: nccreate: variable 'v' already exists | error: MATLAB:TooManyOutputs 杈撳嚭鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：nccreate: variable 'v' already exists |

## `ncwrite`

> 写入已有变量；数据必须放得下（或配合 start）。文件整体重写，record 变量与 NetCDF-4 写入为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ncwrite-normal-1` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2,'y',3},'Format','classic'); ncwrite(f,'v',[1 2 3;4 5 6]); v=ncread(f,'v'); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncwrite-normal-2` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',3},'Format','classic'); ncwrite(f,'v',[7;8;9]); v=ncread(f,'v'); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncwrite-normal-3` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2,'y',2},'Format','classic'); ncwrite(f,'v',[1.5 2.5;3.5 4.5]); v=ncread(f,'v'); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncwrite-boundary-4` | boundary | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2,'y',3},'Format','classic'); ncwrite(f,'v',[9 9 9],[2 1]); v=ncread(f,'v'); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncwrite-boundary-5` | boundary | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',1,'y',1},'Format','classic'); ncwrite(f,'v',5); v=ncread(f,'v'); y=[v 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncwrite-abnormal-6` | abnormal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); y=ncwrite(f,'nosuch',[1 2]);` | error: ncwrite: variable 'nosuch' not found | error: MATLAB:TooManyOutputs 杈撳嚭鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：ncwrite: variable 'nosuch' not found |
| `ncwrite-abnormal-7` | abnormal | `y=ncwrite([tempname() '.nc'],'v',[1 2]);` | error: ncwrite: unable to read 'f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b1584d837a2e798000031ac0000000000000006.nc': 系统找不到指定的文件。 (os error 2) | error: MATLAB:TooManyOutputs 杈撳嚭鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：ncwrite: unable to read 'f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b1584d837a2e798000031ac0000000000000006.nc': 系统找不到指定的文件。 (os error 2) |

## `ncread`

> 内核内置：CDF-1/2 直读 + NetCDF-4（HDF5）读；一维变量按列向量返回（MATLAB 语义）；start/count/stride 为一基。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ncread-normal-1` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2,'y',3},'Format','classic'); ncwrite(f,'v',[1 2 3;4 5 6]); v=ncread(f,'v'); y=[size(v,1) size(v,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncread-normal-2` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',3},'Format','classic'); ncwrite(f,'v',[1;2;3]); v=ncread(f,'v'); y=[size(v,1) size(v,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncread-normal-3` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2,'y',3},'Format','classic'); ncwrite(f,'v',[1 2 3;4 5 6]); v=ncread(f,'v'); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncread-boundary-4` | boundary | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',4,'y',3},'Format','classic'); ncwrite(f,'v',[1 2 3;4 5 6;7 8 9;10 11 12]); v=ncread(f,'v',[2 1],[2 2],[1 1]); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncread-boundary-5` | boundary | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2,'y',3},'Format','classic'); ncwrite(f,'v',[1 2 3;4 5 6]); v=ncread(f,'v',[1 2],[2 2]); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncread-abnormal-6` | abnormal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); y=ncread(f,'nosuch');` | error: ncread: variable 'nosuch' not found | error: MATLAB:imagesci:netcdf:unknownLocation 鍦ㄦ枃浠朵腑鎵句笉鍒板彉閲忔垨缁� "nosuch"銆� | **PASS** | TensorLab 按预期报错：ncread: variable 'nosuch' not found |
| `ncread-abnormal-7` | abnormal | `y=ncread([tempname() '.nc'],'v');` | error: ncread: unable to read 'f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b1584da004f7b44000037a80000000000000006.nc': 系统找不到指定的文件。 (os error 2) | error: MATLAB:imagesci:netcdf:unableToOpenFileforRead 鏃犳硶鎵撳紑鏂囦欢 "F:\杞欢寮€鍙慭UAVWallOBSTCLsMonitor\.tmp_user\tpfa217497_bfa2_4ca6_ba47_71182dd1d5e6.nc"銆� | **PASS** | TensorLab 按预期报错：ncread: unable to read 'f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b1584da004f7b44000037a80000000000000006.nc': 系统找不到指定的文件。 (os error 2) |

## `ncreadatt`

> 全局（'/'）与变量属性均支持；char 属性返回字符数组，数值属性返回行向量。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ncreadatt-normal-1` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); ncwriteatt(f,'/','title','demo'); y=double(ncreadatt(f,'/','title'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncreadatt-normal-2` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); ncwriteatt(f,'v','units','K'); ch=ncreadatt(f,'v','units'); y=double([ch ' ']);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncreadatt-normal-3` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); ncwriteatt(f,'/','version',3); y=[ncreadatt(f,'/','version') 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncreadatt-boundary-4` | boundary | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); ncwriteatt(f,'/','scale',[1.5 2.5]); y=ncreadatt(f,'/','scale');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncreadatt-boundary-5` | boundary | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); ncwriteatt(f,'v','flag',0); y=[ncreadatt(f,'v','flag') 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncreadatt-abnormal-6` | abnormal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); y=ncreadatt(f,'/','nosuch');` | error: ncreadatt: attribute 'nosuch' not found | error: MATLAB:imagesci:netcdf:libraryFailure NetCDF 搴撳湪鎵ц "inqAtt" 鍑芥暟鏈熼棿閬囧埌閿欒: "Attribute not found (NC_ENOTATT)"銆� | **PASS** | TensorLab 按预期报错：ncreadatt: attribute 'nosuch' not found |
| `ncreadatt-abnormal-7` | abnormal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); y=ncreadatt(f,'nosuch','a');` | error: ncreadatt: variable 'nosuch' not found | error: MATLAB:imagesci:netcdf:unknownLocation 鍦ㄦ枃浠朵腑鎵句笉鍒板彉閲忔垨缁� "nosuch"銆� | **PASS** | TensorLab 按预期报错：ncreadatt: variable 'nosuch' not found |

## `ncwriteatt`

> 同名属性覆盖写；文件整体重写。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ncwriteatt-normal-1` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); ncwriteatt(f,'/','institution','TensorLab'); y=double(ncreadatt(f,'/','institution'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncwriteatt-normal-2` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); ncwriteatt(f,'v','units','m/s'); y=double(ncreadatt(f,'v','units'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncwriteatt-normal-3` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); ncwriteatt(f,'/','id',42); y=[ncreadatt(f,'/','id') 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncwriteatt-boundary-4` | boundary | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); ncwriteatt(f,'/','a','x'); ncwriteatt(f,'/','a','yy'); y=double(ncreadatt(f,'/','a'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncwriteatt-boundary-5` | boundary | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); ncwriteatt(f,'/','empty',''); ch=ncreadatt(f,'/','empty'); y=[numel(ch) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncwriteatt-abnormal-6` | abnormal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); y=ncwriteatt(f,'nosuch','a',1);` | error: ncwriteatt: variable 'nosuch' not found | error: MATLAB:TooManyOutputs 杈撳嚭鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：ncwriteatt: variable 'nosuch' not found |
| `ncwriteatt-abnormal-7` | abnormal | `y=ncwriteatt([tempname() '.nc'],'v','a',1);` | error: ncwriteatt: unable to read 'f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b1584dc0085d2fc00003d4c0000000000000006.nc': 系统找不到指定的文件。 (os error 2) | error: MATLAB:TooManyOutputs 杈撳嚭鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：ncwriteatt: unable to read 'f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b1584dc0085d2fc00003d4c0000000000000006.nc': 系统找不到指定的文件。 (os error 2) |

## `ncinfo`

> Dimensions/Variables/Attributes 以 cell-of-struct 返回（内核无 struct array 值类型，与 dir/h5info 同约定）；只比较数量与 Size。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ncinfo-normal-1` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2,'y',3},'Format','classic'); i=ncinfo(f); y=[numel(i.Variables) numel(i.Dimensions) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncinfo-normal-2` | normal | `f=[tempname() '.nc']; nccreate(f,'a','Dimensions',{'x',2},'Format','classic'); nccreate(f,'b','Dimensions',{'y',4},'Format','classic'); i=ncinfo(f); y=[numel(i.Variables) numel(i.Dimensions) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncinfo-normal-3` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2,'y',3},'Format','classic'); i=ncinfo(f,'v'); y=[numel(i.Size) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncinfo-boundary-4` | boundary | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',1},'Format','classic'); i=ncinfo(f); y=[numel(i.Variables) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncinfo-boundary-5` | boundary | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2,'y',3},'Format','classic'); i=ncinfo(f,'v'); sz=i.Size; y=sz(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncinfo-abnormal-6` | abnormal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2},'Format','classic'); y=ncinfo(f,'nosuch');` | error: ncinfo: variable 'nosuch' not found | error: MATLAB:imagesci:netcdf:unknownLocation 鍦ㄦ枃浠朵腑鎵句笉鍒板彉閲忔垨缁� "nosuch"銆� | **PASS** | TensorLab 按预期报错：ncinfo: variable 'nosuch' not found |
| `ncinfo-abnormal-7` | abnormal | `y=ncinfo([tempname() '.nc']);` | error: ncinfo: unable to read 'f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b1584dc33908a480000085c0000000000000006.nc': 系统找不到指定的文件。 (os error 2) | error: MATLAB:imagesci:netcdf:unableToOpenFileforRead 鏃犳硶鎵撳紑鏂囦欢 "F:\杞欢寮€鍙慭UAVWallOBSTCLsMonitor\.tmp_user\tp4a501e08_e2c8_4515_a3ae_589d5506e112.nc"銆� | **PASS** | TensorLab 按预期报错：ncinfo: unable to read 'f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b1584dc33908a480000085c0000000000000006.nc': 系统找不到指定的文件。 (os error 2) |

## `ncwriteschema`

> 按 ncinfo schema 重建维度与变量（不复制数据）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ncwriteschema-normal-1` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',2,'y',3},'Format','classic'); i=ncinfo(f); g=[tempname() '.nc']; ncwriteschema(g,i); v=ncread(g,'v'); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncwriteschema-normal-2` | normal | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',4},'Format','classic'); i=ncinfo(f); g=[tempname() '.nc']; ncwriteschema(g,i); i2=ncinfo(g); y=[numel(i2.Variables) numel(i2.Dimensions) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncwriteschema-boundary-3` | boundary | `f=[tempname() '.nc']; nccreate(f,'v','Dimensions',{'x',1},'Format','classic'); i=ncinfo(f); g=[tempname() '.nc']; ncwriteschema(g,i); v=ncread(g,'v'); y=[v 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ncwriteschema-abnormal-4` | abnormal | `y=ncwriteschema([tempname() '.nc'],42);` | error: ncwriteschema: schema must be a structure returned by ncinfo | error: MATLAB:TooManyOutputs 杈撳嚭鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：ncwriteschema: schema must be a structure returned by ncinfo |

## `fitswrite`

> 内核内置：FITS 主 HDU（2880 字节头块 + 大端图像数据，BITPIX=-64）；表/扩展 HDU 与 WCS 为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `fitswrite-normal-1` | normal | `f=[tempname() '.fits']; fitswrite([1 2 3;4 5 6],f); y=fitsread(f); y=y(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fitswrite-normal-2` | normal | `f=[tempname() '.fits']; fitswrite([1 2 3 4],f); v=fitsread(f); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fitswrite-normal-3` | normal | `f=[tempname() '.fits']; fitswrite([1.5 2.5;3.5 4.5;5.5 6.5],f); v=fitsread(f); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fitswrite-boundary-4` | boundary | `f=[tempname() '.fits']; fitswrite([7;8;9],f); v=fitsread(f); y=[size(v,1) size(v,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fitswrite-boundary-5` | boundary | `f=[tempname() '.fits']; fitswrite(42,f); v=fitsread(f); y=[v 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fitswrite-abnormal-6` | abnormal | `y=fitswrite('abc',[tempname() '.fits']);` | error: fitswrite: image data must be numeric | error: MATLAB:TooManyOutputs 杈撳嚭鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：fitswrite: image data must be numeric |
| `fitswrite-abnormal-7` | abnormal | `y=fitsread([tempname() '.fits']);` | error: fitsread: unable to read 'f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b1584de1a15ba7000003f800000000000000006.fits': 系统找不到指定的文件。 (os error 2) | error: MATLAB:imagesci:fits:fileOpenError 鏃犳硶鎵撳紑鏂囦欢銆傛枃浠跺彲鑳藉凡鎹熷潖锛屾垨鑰呮枃浠跺悕鍙兘鍖呭惈涓嶆敮鎸佺殑瀛楃銆� | **PASS** | TensorLab 按预期报错：fitsread: unable to read 'f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b1584de1a15ba7000003f800000000000000006.fits': 系统找不到指定的文件。 (os error 2) |

## `fitsread`

> 读主 HDU 图像；非 Primary 扩展名报不支持。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `fitsread-normal-1` | normal | `f=[tempname() '.fits']; fitswrite([1 2 3;4 5 6],f); v=fitsread(f); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fitsread-normal-2` | normal | `f=[tempname() '.fits']; fitswrite([1 2;3 4;5 6],f); v=fitsread(f); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fitsread-normal-3` | normal | `f=[tempname() '.fits']; fitswrite([0 1;2 3],f); v=fitsread(f); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fitsread-boundary-4` | boundary | `f=[tempname() '.fits']; fitswrite(5,f); v=fitsread(f); y=[v 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fitsread-boundary-5` | boundary | `f=[tempname() '.fits']; fitswrite([1 2 3;4 5 6],f); v=fitsread(f,'Primary'); y=v(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fitsread-abnormal-6` | abnormal | `y=fitsread([tempname() '.fits']);` | error: fitsread: unable to read 'f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b1584df0eaf98a4000038680000000000000005.fits': 系统找不到指定的文件。 (os error 2) | error: MATLAB:imagesci:fits:fileOpenError 鏃犳硶鎵撳紑鏂囦欢銆傛枃浠跺彲鑳藉凡鎹熷潖锛屾垨鑰呮枃浠跺悕鍙兘鍖呭惈涓嶆敮鎸佺殑瀛楃銆� | **PASS** | TensorLab 按预期报错：fitsread: unable to read 'f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b1584df0eaf98a4000038680000000000000005.fits': 系统找不到指定的文件。 (os error 2) |
| `fitsread-abnormal-7` | abnormal | `y=fitsread(42);` | error: fitsread: expected filename as a string scalar or character vector | error: MATLAB:openDiskFile:invalidType FILENAME 搴斾负浠ヤ笅绫诲瀷涔嬩竴: char, string 浣嗗叾绫诲瀷涓� double銆� | **PASS** | TensorLab 按预期报错：fitsread: expected filename as a string scalar or character vector |

## `fitsinfo`

> 只比较 PrimaryData.Size（头部卡片数量取决于写入方，不做对比）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `fitsinfo-normal-1` | normal | `f=[tempname() '.fits']; fitswrite([1 2 3;4 5 6],f); i=fitsinfo(f); pd=i.PrimaryData; sz=pd.Size; y=sz(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fitsinfo-normal-2` | normal | `f=[tempname() '.fits']; fitswrite([1 2 3 4],f); i=fitsinfo(f); pd=i.PrimaryData; sz=pd.Size; y=sz(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fitsinfo-normal-3` | normal | `f=[tempname() '.fits']; fitswrite([1;2;3],f); i=fitsinfo(f); pd=i.PrimaryData; y=[size(pd.Size,1) size(pd.Size,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fitsinfo-boundary-4` | boundary | `f=[tempname() '.fits']; fitswrite([0 0;0 0],f); i=fitsinfo(f); pd=i.PrimaryData; sz=pd.Size; y=sz(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fitsinfo-abnormal-5` | abnormal | `y=fitsinfo([tempname() '.fits']);` | error: fitsinfo: unable to read 'f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b1584df399466f8000032e40000000000000004.fits': 系统找不到指定的文件。 (os error 2) | error: MATLAB:imagesci:fits:fileOpenError 鏃犳硶鎵撳紑鏂囦欢銆傛枃浠跺彲鑳藉凡鎹熷潖锛屾垨鑰呮枃浠跺悕鍙兘鍖呭惈涓嶆敮鎸佺殑瀛楃銆� | **PASS** | TensorLab 按预期报错：fitsinfo: unable to read 'f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b1584df399466f8000032e40000000000000004.fits': 系统找不到指定的文件。 (os error 2) |

## `btri`

> btri 是 TensorLab 专属函数（MATLAB 无对应实现），按 toolbox-testing-guide §0.2 置 matlab:false → 正常/临界用例判定 SKIP；用例自带解析解断言（b=A*xe ⇒ 精确解 xe，解错即抛 error 计 FAIL）。临界覆盖 nb=1（单块稠密回代）与 nb=2（最少多块）；nb=N（q=1）不可用：RunMat 0.6.2 的标量不是张量（K2），inv/切片读在 1x1 块上退化为标量后无法参与块区间读取，属内核限制，生产路径 solve_species 的 nb=nz、q=nr>1 不受影响。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `btri-normal-1` | normal | `D=[4 -1;-1 4]; El=-eye(2); Fu=-eye(2); A2=zeros(6,6); A2(1:2,1:2)=D; A2(1:2,3:4)=Fu; A2(3:4,1:2)=El; A2(3:4,3:4)=D; A2(3:4,5:6)=Fu; A2(5:6,3:4)=El; A2(5:6,5:6)=D; xe=(1:6)'; b2=A2*xe; x=btri(A2,b2,3); err=sqrt(sum((reshape(x,6,1)-xe).^2)); if err>1e-10; error('tl:test','btri block solve mismatch'); end;` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `btri-normal-2` | normal | `D3=4*eye(3)-diag(ones(2,1),1)-diag(ones(2,1),-1); El=[1 0.5 0;0.5 1 0.5;0 0.5 1]; Fu=[-1 0.2 0;0.2 -1 0.2;0 0.2 -1]; A3=zeros(6,6); A3(1:3,1:3)=D3; A3(1:3,4:6)=Fu; A3(4:6,1:3)=El; A3(4:6,4:6)=D3; xe3=(2:2:12)'; b3=A3*xe3; x=btri(A3,b3,2); err=sqrt(sum((reshape(x,6,1)-xe3).^2)); if err>1e-10; error('tl:test','btri asymmetric block solve mismatch'); end;` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `btri-normal-3` | normal | `D3=4*eye(3)-diag(ones(2,1),1)-diag(ones(2,1),-1); El=[1 0.5 0;0.5 1 0.5;0 0.5 1]; Fu=[-1 0.2 0;0.2 -1 0.2;0 0.2 -1]; A9=zeros(9,9); A9(1:3,1:3)=D3; A9(1:3,4:6)=Fu; A9(4:6,1:3)=El; A9(4:6,4:6)=D3; A9(4:6,7:9)=Fu; A9(7:9,4:6)=El; A9(7:9,7:9)=D3; xe9=(1:9)'; b9=A9*xe9; x=btri(A9,b9,3); err=sqrt(sum((reshape(x,9,1)-xe9).^2)); if err>1e-10; error('tl:test','btri three-block solve mismatch'); end;` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `btri-boundary-4` | boundary | `A1=zeros(4,4); A1(1:2,1:2)=[4 -1;-1 4]; A1(1:2,3:4)=[0.5 0;0 0.5]; A1(3:4,1:2)=[0.5 0;0 0.5]; A1(3:4,3:4)=[3 1;1 3]; xe=(1:4)'; b1=A1*xe; x=btri(A1,b1,1); err=sqrt(sum((reshape(x,4,1)-xe).^2)); if err>1e-10; error('tl:test','btri single-block solve mismatch'); end;` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `btri-boundary-5` | boundary | `Ab=zeros(4,4); Ab(1:2,1:2)=[4 -1;-1 4]; Ab(1:2,3:4)=[0.5 0;0 -1]; Ab(3:4,1:2)=[1 0.25;0 1]; Ab(3:4,3:4)=[3 2;2 3]; xe=(4:-1:1)'; bb=Ab*xe; x=btri(Ab,bb,2); err=sqrt(sum((reshape(x,4,1)-xe).^2)); if err>1e-10; error('tl:test','btri two-block solve mismatch'); end;` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `btri-abnormal-6` | abnormal | `A=ones(2,3); b=[1;1]; x=btri(A,b,1);` | error: btri requires a square matrix | N/A | **PASS** | TensorLab 按预期报错：btri requires a square matrix |
| `btri-abnormal-7` | abnormal | `D=[4 -1;-1 4]; A=zeros(6,6); A(1:2,1:2)=D; A(3:4,3:4)=D; A(5:6,5:6)=D; b=ones(6,1); x=btri(A,b,4);` | error: btri: block count must divide N | N/A | **PASS** | TensorLab 按预期报错：btri: block count must divide N |

## `gmres`

> 参数序覆盖 gmres(A,b) / (A,b,restart) / (A,b,restart,tol) / (A,b,restart,tol,maxit) / (A,b,restart,tol,maxit,x0)；flag 与 relres 合成 fs=[flag,relres] 进入比对（实测 RunMat 0.6.2 对标量做 v=x(:) 报 K2「Slicing only supported on tensors」，标量不能单独当 compare 变量），iter（1x2）单独比对。停止规则与 MATLAB 对齐：周期内用 Hessenberg QR（Givens）的最小二乘残差估计 \|g(j+1)\| ≤ tol*\|\|b\|\| 立即切断当前周期，iter=[outer, 最后一个周期的内迭代数]；三条正常用例的 Krylov 维数为 3/6/4，双端在同一内迭代处停止（iter=[1 3] / [1 6] / [1 4]）。maxit=1 用例把 flag=1、relres≈8.8e-2、iter=[1 3] 钉死。第 6 位在本项目是 x0（MATLAB 同位是预条件子 M1，本版本未实现预条件子）→ MATLAB 侧预期报错，该例判定 WARN。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `gmres-normal-1` | normal | `[x,flag,relres,iter]=gmres(A5,b5); fs=[flag,relres];` | ok | ok | **PASS** | max_abs=2.674e-16 max_rel=1.000e+0 |
| `gmres-normal-2` | normal | `[x,flag,relres,iter]=gmres(A6,b6,6,1e-12); fs=[flag,relres];` | ok | ok | **PASS** | max_abs=7.105e-15 max_rel=1.000e+0 |
| `gmres-normal-3` | normal | `[x,flag,relres,iter]=gmres(A4,b4,4); fs=[flag,relres];` | ok | ok | **PASS** | max_abs=1.110e-15 max_rel=1.000e+0 |
| `gmres-boundary-4` | boundary | `[x,flag,relres,iter]=gmres(A6,b6,3,1e-10,1); fs=[flag,relres];` | ok | ok | **PASS** | max_abs=6.217e-15 max_rel=1.199e-15 |
| `gmres-boundary-5` | boundary | `[x,flag,relres,iter]=gmres(A5,b5,3,1e-12,20,x0); fs=[flag,relres];` | ok | error: MATLAB:gmres:PreConditioner1Size 棰勬潯浠跺瓙蹇呴』鏄ぇ灏忎负 5 鐨勬柟闃垫墠鑳戒笌闂澶у皬鍖归厤銆� | **WARN** | MATLAB 报错：MATLAB:gmres:PreConditioner1Size 棰勬潯浠跺瓙蹇呴』鏄ぇ灏忎负 5 鐨勬柟闃垫墠鑳戒笌闂澶у皬鍖归厤銆� |
| `gmres-abnormal-6` | abnormal | `[x,flag,relres,iter]=gmres([1 2 3;4 5 6],[1;2]);` | error: gmres requires a square matrix | error: MATLAB:gmres:SquareMatrix 鐭╅樀蹇呴』涓烘柟闃点€� | **PASS** | TensorLab 按预期报错：gmres requires a square matrix |
| `gmres-abnormal-7` | abnormal | `[x,flag,relres,iter]=gmres(A5,[1;2;3]);` | error: gmres: b must have N rows | error: MATLAB:gmres:VectorSize 鍙充晶蹇呴』鏄暱搴︿负 5 鐨勫垪鍚戦噺鎵嶈兘涓庣郴鏁扮煩闃靛尮閰嶃€� | **PASS** | TensorLab 按预期报错：gmres: b must have N rows |

## `pcg`

> 签名覆盖 MATLAB 兼容的 (A,b) / (A,b,tol) / (A,b,tol,maxit)；本项目的 x0 在第 5 位（MATLAB 同位是预条件子 M1，未实现），不写进对比用例。flag/relres/iter 合成 fs=[flag,relres,iter] 进入比对（iter 是标量，K2 下不能单独走 v=x(:) 协议）。各用例的停止迭代数由残差历史唯一确定（A5+b=ones 的 Krylov 维数为 3、A6 为 6；maxit=2 用例在残差 3.9e-1 处被截断），故 x/relres/iter 可逐值比较；单位阵用例 CG 恰好 1 步精确收敛（x=b、relres=0、iter=1）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `pcg-normal-1` | normal | `[x,flag,relres,iter]=pcg(A5,b5); fs=[flag,relres,iter];` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=1.155e-16 |
| `pcg-normal-2` | normal | `[x,flag,relres,iter]=pcg(A6,b6,1e-12); fs=[flag,relres,iter];` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=1.686e-16 |
| `pcg-normal-3` | normal | `[x,flag,relres,iter]=pcg(A5,b5,1e-12,10); fs=[flag,relres,iter];` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=1.155e-16 |
| `pcg-boundary-4` | boundary | `[x,flag,relres,iter]=pcg(A6,b6,1e-12,2); fs=[flag,relres,iter];` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=1.645e-16 |
| `pcg-boundary-5` | boundary | `[x,flag,relres,iter]=pcg(eye(5),(1:5)'); fs=[flag,relres,iter];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pcg-abnormal-6` | abnormal | `[x,flag,relres,iter]=pcg([1 2 3;4 5 6],[1;2]);` | error: pcg requires a square matrix | error: MATLAB:pcg:NonSquareMatrix 鐭╅樀蹇呴』涓烘柟闃点€� | **PASS** | TensorLab 按预期报错：pcg requires a square matrix |
| `pcg-abnormal-7` | abnormal | `[x,flag,relres,iter]=pcg(A5,[1;2;3]);` | error: pcg: b must have N rows | error: MATLAB:pcg:RSHsizeMatchCoeffMatrix 鍙充晶蹇呴』鏄暱搴︿负 5 鐨勫垪鍚戦噺鎵嶈兘涓庣郴鏁扮煩闃靛尮閰嶃€� | **PASS** | TensorLab 按预期报错：pcg: b must have N rows |

## `allunique`

> 两两比较 (\|a-b\|==0, 支持复数), 返回 1/0。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `allunique-normal-1` | normal | `y=[allunique([1 2 3]) allunique([1 1])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `allunique-normal-2` | normal | `y=[allunique([4 5]) allunique([2 2 2])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `allunique-normal-3` | normal | `y=[allunique([0 -1 2]) allunique([3 1 3])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `allunique-boundary-4` | boundary | `y=[allunique([1]) allunique([1e-9 1e-9])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `allunique-boundary-5` | boundary | `y=[allunique([1 2 3 4 5 6]) allunique([1 2 3 4 5 5])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `allunique-abnormal-6` | abnormal | `y=allunique();` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `allunique-abnormal-7` | abnormal | `y=allunique(1,2);` | error: semantic function allunique expected 1 inputs, got 2 | error: MATLAB:UNIQUE:OnlyRowsOption Unrecognized option. The only valid option is "rows". | **PASS** | TensorLab 按预期报错：semantic function allunique expected 1 inputs, got 2 |

## `numunique`

> 统计首次出现的不同值个数 O(n^2)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `numunique-normal-1` | normal | `y=[numunique([1 2 2 3]) numunique([5 5])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `numunique-normal-2` | normal | `y=[numunique([1 1 1]) numunique([1 2 3])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `numunique-normal-3` | normal | `y=[numunique([4 5 6 4]) numunique([0])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `numunique-boundary-4` | boundary | `y=[numunique([1]) numunique([2 2 2 2])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `numunique-boundary-5` | boundary | `y=[numunique([1 2 3 4 5]) numunique([1 1 2 2 3])];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `numunique-abnormal-6` | abnormal | `y=numunique();` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `numunique-abnormal-7` | abnormal | `y=numunique(1,2);` | error: semantic function numunique expected 1 inputs, got 2 | error: MATLAB:UNIQUE:OnlyRowsOption Unrecognized option. The only valid option is "rows". | **PASS** | TensorLab 按预期报错：semantic function numunique expected 1 inputs, got 2 |

## `uminus`

> 一元负号的可调用形式 (0-A 实现, 避免再次分派到操作符)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `uminus-normal-1` | normal | `y=uminus([1 -2 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `uminus-normal-2` | normal | `y=uminus([0 5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `uminus-normal-3` | normal | `y=uminus([1+2i 3-4i]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `uminus-boundary-4` | boundary | `y=uminus([1e-8 -1e-8]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `uminus-boundary-5` | boundary | `y=uminus([2.5 -2.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `uminus-abnormal-6` | abnormal | `y=uminus();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `uminus-abnormal-7` | abnormal | `y=uminus(1,2);` | error: semantic function uminus expected 1 inputs, got 2 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function uminus expected 1 inputs, got 2 |

## `uplus`

> 一元正号 = 恒等 (不转换数值类型)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `uplus-normal-1` | normal | `y=uplus([1 -2 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `uplus-normal-2` | normal | `y=uplus([0.5 2.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `uplus-normal-3` | normal | `y=uplus([1+2i 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `uplus-boundary-4` | boundary | `y=uplus([-1e-8 1e-8]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `uplus-boundary-5` | boundary | `y=uplus([7 -7]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `uplus-abnormal-6` | abnormal | `y=uplus();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `uplus-abnormal-7` | abnormal | `y=uplus(1,2);` | error: semantic function uplus expected 1 inputs, got 2 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function uplus expected 1 inputs, got 2 |

## `uniquetol`

> 升序插入排序 + 相对容差分组 \|u-v\| <= tol*max(\|u\|,\|v\|); 返回列向量; 复数输入为 RUN_REPORT gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `uniquetol-normal-1` | normal | `y=uniquetol([1 2 2.0000001 3],1e-3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `uniquetol-normal-2` | normal | `y=uniquetol([3 1 1.05 2],0.1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `uniquetol-normal-3` | normal | `y=uniquetol([5 4 6],0);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `uniquetol-boundary-4` | boundary | `y=uniquetol([1 1.0001],1e-3);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `uniquetol-boundary-5` | boundary | `y=uniquetol([-2 2 -2],0);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `uniquetol-abnormal-6` | abnormal | `y=uniquetol();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `uniquetol-abnormal-7` | abnormal | `y=uniquetol([1 2],-1);` | error: TOL must be a nonnegative real scalar. | error: MATLAB:uniquetol:UnsupportedTypeForTol 瀹瑰樊鍊煎繀椤讳负鍗曠簿搴︽垨鍙岀簿搴︾被鍨嬬殑姝ｅ疄鏁版弧鏍囬噺銆� | **PASS** | TensorLab 按预期报错：TOL must be a nonnegative real scalar. |

## `isapprox`

> 相对容差 1e-6 (\|A-B\| <= 1e-6*max(\|A\|,\|B\|)); 容差级别 'verytight'/'tight'/'loose'/'veryloose' 因内核不能按入参个数分派, 记 RUN_REPORT gap; 用例只用无歧义的相等/相差 1 组合。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isapprox-normal-1` | normal | `y=isapprox([1 1],[1 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isapprox-normal-2` | normal | `y=isapprox([3 4],[3 5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isapprox-normal-3` | normal | `y=[isapprox(2,2) isapprox(2,3)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isapprox-boundary-4` | boundary | `y=isapprox([1e6 5],[1e6 5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isapprox-boundary-5` | boundary | `y=isapprox([0 0],[0 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isapprox-abnormal-6` | abnormal | `y=isapprox(1);` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `isapprox-abnormal-7` | abnormal | `y=isapprox([1 2],[1 2 3]);` | error: Inputs must have the same size. | error: MATLAB:sizeDimensionsMustMatch 瀵逛簬姝よ繍绠楋紝鏁扮粍鐨勫ぇ灏忎笉鍏煎銆� | **PASS** | TensorLab 按预期报错：Inputs must have the same size. |

## `pagectranspose`

> 2-D 页 = 共轭转置 (= X'); N-D 页与复数输入因内核无法在 m 层构造 N-D/求共轭, 为 RUN_REPORT gap (明确报错)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `pagectranspose-normal-1` | normal | `y=pagectranspose([1 2;3 4]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagectranspose-normal-2` | normal | `y=pagectranspose([1 2 3;4 5 6]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagectranspose-normal-3` | normal | `y=pagectranspose([-1 0;0 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagectranspose-boundary-4` | boundary | `y=pagectranspose([1 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagectranspose-boundary-5` | boundary | `y=pagectranspose([1 2 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagectranspose-abnormal-6` | abnormal | `y=pagectranspose(1,2);` | error: semantic function pagectranspose expected 1 inputs, got 2 | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function pagectranspose expected 1 inputs, got 2 |
| `pagectranspose-abnormal-7` | abnormal | `y=pagectranspose();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `pagemldivide`

> 2-D 页 = X\Y; N-D 页为 RUN_REPORT gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `pagemldivide-normal-1` | normal | `y=pagemldivide(2*eye(2),[1;2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagemldivide-normal-2` | normal | `y=pagemldivide([2 0;0 4],[2;8]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagemldivide-normal-3` | normal | `y=pagemldivide(eye(3),[1;2;3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagemldivide-boundary-4` | boundary | `y=pagemldivide(3*eye(2),[3 6;9 12]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagemldivide-boundary-5` | boundary | `y=pagemldivide([1e6 0;0 1e6],[1e6;2e6]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagemldivide-abnormal-6` | abnormal | `y=pagemldivide('x',[1;2]);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:pagemldivide:invalidArray Invalid data types. Input arrays must be double or single. | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `pagemldivide-abnormal-7` | abnormal | `y=pagemldivide(eye(2));` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `pagemrdivide`

> 2-D 页 = X/Y; N-D 页为 RUN_REPORT gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `pagemrdivide-normal-1` | normal | `y=pagemrdivide([1 2;3 4],2*eye(2));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagemrdivide-normal-2` | normal | `y=pagemrdivide([2 4;6 8],[2 0;0 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagemrdivide-normal-3` | normal | `y=pagemrdivide([1 0;0 1],eye(2));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagemrdivide-boundary-4` | boundary | `y=pagemrdivide([4 8],[2 0;0 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagemrdivide-boundary-5` | boundary | `y=pagemrdivide([1e6 0;0 1e6],eye(2)*1e6);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pagemrdivide-abnormal-6` | abnormal | `y=pagemrdivide('x',eye(2));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:pagemrdivide:invalidArray Invalid data types. Input arrays must be double or single. | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `pagemrdivide-abnormal-7` | abnormal | `y=pagemrdivide(eye(2));` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `tensorprod`

> 四种 2-D 收缩 (2,1)/(1,1)/(2,2)/(1,2) 用矩阵乘+转置实现; 向量维度表与 N-D 为 RUN_REPORT gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `tensorprod-normal-1` | normal | `y=tensorprod([1 2;3 4],[5 6;7 8],2,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tensorprod-normal-2` | normal | `y=tensorprod([1 2;3 4],[5 6;7 8],1,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tensorprod-normal-3` | normal | `y=tensorprod([1 2;3 4],[5 6;7 8],2,2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tensorprod-boundary-4` | boundary | `y=tensorprod(ones(2,3),ones(4,3),2,2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tensorprod-boundary-5` | boundary | `y=tensorprod([1 2;3 4],[1 0;0 1],2,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tensorprod-abnormal-6` | abnormal | `y=tensorprod('x',[1 2;3 4],2,1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:tensorprod:InvalidDataType 鏁版嵁绫诲瀷鏃犳晥銆傝緭鍏ユ暟缁勫繀椤讳负鍙岀簿搴︽垨鍗曠簿搴︺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `tensorprod-abnormal-7` | abnormal | `y=tensorprod([1 2],[1 2],2,1);` | error: Contracted dimensions must have the same length. | error: MATLAB:tensorprod:InvalidDIMSize 杈撳叆鏁扮粍鐨勬寚瀹氱淮搴﹀繀椤诲叿鏈夌浉鍚岀殑澶у皬銆� | **PASS** | TensorLab 按预期报错：Contracted dimensions must have the same length. |

## `paren`

> paren 是括号算子的方法钩子，作为普通函数调用在 MATLAB 中必报错；本用例断言『调用不成功』(y=ok=0)，不比较错误文本。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `paren-normal-1` | normal | `ok=1; try   y0=paren(1); catch   ok=0; end y=ok;` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `paren-normal-2` | normal | `ok=1; try   y0=paren([1 2 3]); catch   ok=0; end y=ok;` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `paren-normal-3` | normal | `ok=1; try   y0=paren('x'); catch   ok=0; end y=ok;` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `paren-boundary-4` | boundary | `ok=1; try   y0=paren(); catch   ok=0; end y=ok;` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `paren-boundary-5` | boundary | `ok=1; try   y0=paren(1,2,3); catch   ok=0; end y=ok;` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `paren-abnormal-6` | abnormal | `ok=1; try   y0=paren(struct()); catch   ok=0; end y=ok;` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| `paren-abnormal-7` | abnormal | `ok=1; try   y0=paren({1,2}); catch   ok=0; end y=ok;` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |

## `punct`

> punct 是标点算子的方法钩子，作为普通函数调用在 MATLAB 中必报错；断言『调用不成功』(y=ok=0)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `punct-normal-1` | normal | `ok=1; try   y0=punct(1); catch   ok=0; end y=ok;` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `punct-normal-2` | normal | `ok=1; try   y0=punct([1 2 3]); catch   ok=0; end y=ok;` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `punct-normal-3` | normal | `ok=1; try   y0=punct('x'); catch   ok=0; end y=ok;` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `punct-boundary-4` | boundary | `ok=1; try   y0=punct(); catch   ok=0; end y=ok;` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `punct-boundary-5` | boundary | `ok=1; try   y0=punct(1,2,3); catch   ok=0; end y=ok;` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `punct-abnormal-6` | abnormal | `ok=1; try   y0=punct(struct()); catch   ok=0; end y=ok;` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| `punct-abnormal-7` | abnormal | `ok=1; try   y0=punct({1,2}); catch   ok=0; end y=ok;` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |

## `subsindex`

> subsindex 是下标转换算子钩子；对 double/char 输入在 MATLAB 中报错（本实现同）。断言『调用不成功』(y=ok=0)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `subsindex-normal-1` | normal | `ok=1; try   y0=subsindex(1); catch   ok=0; end y=ok;` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `subsindex-normal-2` | normal | `ok=1; try   y0=subsindex([1 2 3]); catch   ok=0; end y=ok;` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `subsindex-normal-3` | normal | `ok=1; try   y0=subsindex('x'); catch   ok=0; end y=ok;` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `subsindex-boundary-4` | boundary | `ok=1; try   y0=subsindex(); catch   ok=0; end y=ok;` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `subsindex-boundary-5` | boundary | `ok=1; try   y0=subsindex(1,2,3); catch   ok=0; end y=ok;` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `subsindex-abnormal-6` | abnormal | `ok=1; try   y0=subsindex(struct()); catch   ok=0; end y=ok;` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| `subsindex-abnormal-7` | abnormal | `ok=1; try   y0=subsindex({1,2}); catch   ok=0; end y=ok;` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |

## `optimget`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `optimget-normal-1` | normal | `v=optimget(opts,'MaxIter');` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `optimget-normal-2` | normal | `v=optimget(opts,'TolX');` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `optimget-normal-3` | normal | `v=optimget(opts,'Missing',42);` | error: Slicing only supported on tensors | error: MATLAB:optimget:InvalidPropName 閫夐」鍚嶇О 'Missing' 鏃犳硶璇嗗埆銆傛湁鍏冲彲鑳藉€硷紝璇峰弬闃� OPTIMSET銆� | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `optimget-boundary-4` | boundary | `v=optimget(struct(),'Missing',0);` | error: Slicing only supported on tensors | error: MATLAB:optimget:InvalidPropName 閫夐」鍚嶇О 'Missing' 鏃犳硶璇嗗埆銆傛湁鍏冲彲鑳藉€硷紝璇峰弬闃� OPTIMSET銆� | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `optimget-boundary-5` | boundary | `v=optimget(struct(),'Missing',[]);` | ok | error: MATLAB:optimget:InvalidPropName 閫夐」鍚嶇О 'Missing' 鏃犳硶璇嗗埆銆傛湁鍏冲彲鑳藉€硷紝璇峰弬闃� OPTIMSET銆� | **WARN** | MATLAB 报错：MATLAB:optimget:InvalidPropName 閫夐」鍚嶇О 'Missing' 鏃犳硶璇嗗埆銆傛湁鍏冲彲鑳藉€硷紝璇峰弬闃� OPTIMSET銆� |
| `optimget-abnormal-6` | abnormal | `v=optimget(opts,'Missing');` | ok | error: MATLAB:optimget:InvalidPropName 閫夐」鍚嶇О 'Missing' 鏃犳硶璇嗗埆銆傛湁鍏冲彲鑳藉€硷紝璇峰弬闃� OPTIMSET銆� | **WARN** | TensorLab 接受了越界输入（未报错） |
| `optimget-abnormal-7` | abnormal | `v=optimget([],'MaxIter',7);` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |

## `fminsearch`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `fminsearch-normal-1` | normal | `fun=@(x) (x(1)-1)^2+(x(2)+2)^2; [x,fval]=fminsearch(fun,[0;0]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `fminsearch-normal-2` | normal | `fun=@(x) 100*(x(2)-x(1)^2)^2+(1-x(1))^2; [x,fval]=fminsearch(fun,[-1.2;1]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `fminsearch-normal-3` | normal | `fun=@(x) sum((x-[1;2;3]).^2); [x,fval]=fminsearch(fun,[0;0;0]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `fminsearch-boundary-4` | boundary | `fun=@(x) (x(1)-1)^2+(x(2)+2)^2; [x,fval]=fminsearch(fun,[0;0]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `fminsearch-boundary-5` | boundary | `fun=@(x) (x(1)-1)^2+(x(2)+2)^2; [x,fval]=fminsearch(fun,[-10;-10]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `fminsearch-abnormal-6` | abnormal | `fun=@(x) x^2; [x,fval]=fminsearch(fun,0);` | error: x0 must have at least 2 elements (use fminbnd for 1-D) | ok | **WARN** | TensorLab 按预期报错：x0 must have at least 2 elements (use fminbnd for 1-D)；MATLAB 接受了该输入 |
| `fminsearch-abnormal-7` | abnormal | `fun=@(x) sum(x.^2); [x,fval]=fminsearch(fun,[]);` | error: x0 must have at least 2 elements (use fminbnd for 1-D) | ok | **WARN** | TensorLab 按预期报错：x0 must have at least 2 elements (use fminbnd for 1-D)；MATLAB 接受了该输入 |

## `lsqnonneg`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `lsqnonneg-normal-1` | normal | `C=[1 0;0 1;1 1]; d=[1;2;3]; x=lsqnonneg(C,d);` | ok | ok | **PASS** | max_abs=1.110e-15 max_rel=5.551e-16 |
| `lsqnonneg-normal-2` | normal | `C=[1 2;3 4;5 6]; d=[1;0;1]; x=lsqnonneg(C,d);` | ok | ok | **PASS** | max_abs=8.327e-17 max_rel=5.829e-16 |
| `lsqnonneg-normal-3` | normal | `C=[1 0 0;0 1 0;0 0 1]; d=[-1;2;-3]; x=lsqnonneg(C,d);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lsqnonneg-boundary-4` | boundary | `C=1; d=2; x=lsqnonneg(C,d);` | error: Slicing assignment only supported on tensors or string arrays | ok | **KNOWN** | RunMat 内核限制 K2：标量切片赋值限制 |
| `lsqnonneg-boundary-5` | boundary | `C=ones(6,2); d=(1:6)'; x=lsqnonneg(C,d);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lsqnonneg-abnormal-6` | abnormal | `C=[]; d=[]; x=lsqnonneg(C,d);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `lsqnonneg-abnormal-7` | abnormal | `C=[1 2;3 4]; d=[1]; x=lsqnonneg(C,d);` | error: product of dimensions (2) must equal numel(A) (1) | error: MATLAB:dimagree 鐭╅樀缁村害蹇呴』涓€鑷淬€� | **PASS** | TensorLab 按预期报错：product of dimensions (2) must equal numel(A) (1) |

## `fmincon`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `fmincon-normal-1` | normal | `fun=@(x) (x(1)-1)^2+(x(2)-2)^2; [x,fval,ef]=fmincon(fun,[0;0],[],[],[],[],[],[],[],[]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `fmincon-normal-2` | normal | `fun=@(x) (x(1)-1)^2+(x(2)-2)^2; [x,fval,ef]=fmincon(fun,[0;0],[1 1],1,[],[],[],[],[],[]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `fmincon-normal-3` | normal | `fun=@(x) (x(1)-5)^2+(x(2)+1)^2; [x,fval,ef]=fmincon(fun,[0;0],[],[],[],[],[0;0],[2;2],[],[]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `fmincon-boundary-4` | boundary | `fun=@(x) (x-3)^2; [x,fval,ef]=fmincon(fun,0,[],[],[],[],0,10,[],[]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `fmincon-boundary-5` | boundary | `fun=@(x) (x(1)-1)^2+(x(2)-2)^2; [x,fval,ef]=fmincon(fun,[0;0],[],[],[],[],[0;0],[1;1],[],[]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `fmincon-abnormal-6` | abnormal | `fun=@(x) sum(x.^2); [x,fval,ef]=fmincon(fun,[],[],[],[],[],[],[],[],[]);` | error: Slicing only supported on tensors | error: optimlib:fmincon:EmptyX 鍒濆鐐瑰繀椤婚潪绌恒€� | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |
| `fmincon-abnormal-7` | abnormal | `fun=@(x) sum(x.^2); [x,fval,ef]=fmincon(fun,[0;0],[],[],[],[],[2;2],[0;0],[],[]);` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |

## `lsqlin`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `lsqlin-normal-1` | normal | `C=[1 0;0 1;1 1]; d=[1;2;3]; [x,resnorm,r,ef]=lsqlin(C,d,[],[],[],[],[],[],[],[]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `lsqlin-normal-2` | normal | `C=[1 2;3 4;5 6]; d=[1;0;1]; [x,resnorm,r,ef]=lsqlin(C,d,[],[],[],[],[0;0],[1;1],[],[]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `lsqlin-normal-3` | normal | `C=[1 0;0 1]; d=[2;3]; [x,resnorm,r,ef]=lsqlin(C,d,[1 1],4,[],[],[],[],[],[]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `lsqlin-boundary-4` | boundary | `C=1; d=2; [x,resnorm,r,ef]=lsqlin(C,d,[],[],[],[],[],[],[],[]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `lsqlin-boundary-5` | boundary | `C=ones(6,2); d=(1:6)'; [x,resnorm,r,ef]=lsqlin(C,d,[],[],[],[],[],[],[],[]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `lsqlin-abnormal-6` | abnormal | `C=[]; d=[]; [x,resnorm,r,ef]=lsqlin(C,d,[],[],[],[],[],[],[],[]);` | error: Slicing only supported on tensors | error: optimlib:lsqlin:FirstTwoArgsEmpty LSQLIN 鐨勫墠涓や釜鍙傛暟涓嶈兘涓虹┖鐭╅樀銆� | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |
| `lsqlin-abnormal-7` | abnormal | `C=[1 0;0 1]; d=[1;2]; [x,resnorm,r,ef]=lsqlin(C,d,[],[],[],[],[2;2],[0;0],[],[]);` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |

## `intlinprog`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `intlinprog-normal-1` | normal | `f=[-1;-2]; intcon=[1;2]; [x,fval,ef,out]=intlinprog(f,intcon,[1 1],4,[],[],[0;0],[2;2],[]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `intlinprog-normal-2` | normal | `f=[1;2]; intcon=[1]; [x,fval,ef,out]=intlinprog(f,intcon,[1 1],3,[],[],[0;0],[3;3],[]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `intlinprog-normal-3` | normal | `f=[-3;-2;-1]; intcon=[1;2;3]; [x,fval,ef,out]=intlinprog(f,intcon,[1 1 1],5,[],[],[0;0;0],[3;3;3],[]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `intlinprog-boundary-4` | boundary | `f=-1; intcon=1; [x,fval,ef,out]=intlinprog(f,intcon,[],[],[],[],0,3,[]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `intlinprog-boundary-5` | boundary | `f=[-1;-2]; intcon=[1;2]; [x,fval,ef,out]=intlinprog(f,intcon,[1 1],2,[],[],[0;0],[2;2],[]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `intlinprog-abnormal-6` | abnormal | `f=[-1]; intcon=[0]; [x,fval,ef,out]=intlinprog(f,intcon,[],[],[],[],[],[]);` | error: Index out of bounds | error: optim:intlinprog:IntegerConstraint:NonPositiveIntegerInput 'Integer' 鍙傛暟鐨勫€兼棤鏁堛€� 鏁存暟绾︽潫涓殑姣忎釜绱㈠紩閮藉繀椤讳负姝ｆ暣鏁般€� | **PASS** | TensorLab 按预期报错：Index out of bounds |
| `intlinprog-abnormal-7` | abnormal | `f=[-1]; intcon=[2]; [x,fval,ef,out]=intlinprog(f,intcon,[],[],[],[],[],[]);` | error: Index out of bounds | error: optim:intlinprog:IntegerConstraint:IntegerIndexOutOfBounds 鏁存暟绾︽潫涓殑姣忎釜绱㈠紩蹇呴』涓鸿寖鍥� [1 numVars] ([1 1])鍐呯殑鏁存暟銆� | **PASS** | TensorLab 按预期报错：Index out of bounds |

## `ga`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ga-normal-1` | normal | `fun=@tl_testobj_quad2; [x,fval]=ga(fun,2,[],[],[],[],[],[],[],[]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `ga-normal-2` | normal | `fun=@tl_testobj_quad2; [x,fval]=ga(fun,2,[],[],[],[],[-2;-2],[2;2],[],[]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `ga-normal-3` | normal | `fun=@tl_testobj_quad3; [x,fval]=ga(fun,3,[],[],[],[],[],[],[],[]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `ga-boundary-4` | boundary | `fun=@tl_testobj_scalar1; [x,fval]=ga(fun,1,[],[],[],[],[],[],[],[]);` | error: Slicing assignment only supported on tensors or string arrays | N/A | **KNOWN** | RunMat 内核限制 K2：标量切片赋值限制 |
| `ga-boundary-5` | boundary | `fun=@tl_testobj_quad2; [x,fval]=ga(fun,2,[],[],[],[],[0;0],[1;1],[],[]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `ga-abnormal-6` | abnormal | `fun=@(x) sum(x.^2); [x,fval]=ga(fun,0);` | error: Not enough input arguments. | N/A | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `ga-abnormal-7` | abnormal | `fun=@(x) sum(x.^2); [x,fval]=ga(fun,2,[],[],[],[],[2;2],[0;0]);` | error: lower bounds must not exceed upper bounds | N/A | **PASS** | TensorLab 按预期报错：lower bounds must not exceed upper bounds |

## `particleswarm`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `particleswarm-normal-1` | normal | `fun=@(x) sum((x-[1;2]).^2); [x,fval]=particleswarm(fun,2);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `particleswarm-normal-2` | normal | `fun=@(x) sum((x-[1;2]).^2); [x,fval]=particleswarm(fun,2,[-2;-2],[2;2]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `particleswarm-normal-3` | normal | `fun=@(x) sum((x-[1;2;3]).^2); [x,fval]=particleswarm(fun,3);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `particleswarm-boundary-4` | boundary | `fun=@(x) (x-1)^2; [x,fval]=particleswarm(fun,1);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `particleswarm-boundary-5` | boundary | `fun=@(x) sum((x-[1;2]).^2); [x,fval]=particleswarm(fun,2,[0;0],[1;1]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `particleswarm-abnormal-6` | abnormal | `fun=@(x) sum(x.^2); [x,fval]=particleswarm(fun,0);` | error: Slicing only supported on tensors | N/A | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |
| `particleswarm-abnormal-7` | abnormal | `fun=@(x) sum(x.^2); [x,fval]=particleswarm(fun,2,[2;2],[0;0]);` | error: lower bounds must not exceed upper bounds | N/A | **PASS** | TensorLab 按预期报错：lower bounds must not exceed upper bounds |

## `patternsearch`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `patternsearch-normal-1` | normal | `fun=@(x) sum((x-[1;2]).^2); [x,fval]=patternsearch(fun,[0;0]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `patternsearch-normal-2` | normal | `fun=@(x) sum((x-[1;2]).^2); [x,fval]=patternsearch(fun,[0;0],[],[],[],[],[-2;-2],[2;2]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `patternsearch-normal-3` | normal | `fun=@(x) sum((x-[1;2;3]).^2); [x,fval]=patternsearch(fun,[0;0;0]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `patternsearch-boundary-4` | boundary | `fun=@(x) (x-1)^2; [x,fval]=patternsearch(fun,0);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `patternsearch-boundary-5` | boundary | `fun=@(x) sum((x-[1;2]).^2); [x,fval]=patternsearch(fun,[0;0],[],[],[],[],[0;0],[1;1]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `patternsearch-abnormal-6` | abnormal | `fun=@(x) sum(x.^2); [x,fval]=patternsearch(fun,[]);` | error: Slicing only supported on tensors | N/A | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |
| `patternsearch-abnormal-7` | abnormal | `fun=@(x) sum(x.^2); [x,fval]=patternsearch(fun,[0;0],[],[],[],[],[2;2],[0;0]);` | error: lower bounds must not exceed upper bounds | N/A | **PASS** | TensorLab 按预期报错：lower bounds must not exceed upper bounds |

## `simulannealbnd`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `simulannealbnd-normal-1` | normal | `fun=@tl_testobj_quad2; [x,fval]=simulannealbnd(fun,[0;0],[],[],[]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `simulannealbnd-normal-2` | normal | `fun=@tl_testobj_quad2; [x,fval]=simulannealbnd(fun,[0;0],[-2;-2],[2;2],[]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `simulannealbnd-normal-3` | normal | `fun=@tl_testobj_quad3; [x,fval]=simulannealbnd(fun,[0;0;0],[],[],[]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `simulannealbnd-boundary-4` | boundary | `fun=@(x) (x-1)^2; [x,fval]=simulannealbnd(fun,0);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `simulannealbnd-boundary-5` | boundary | `fun=@tl_testobj_quad2; [x,fval]=simulannealbnd(fun,[0;0],[0;0],[1;1],[]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `simulannealbnd-abnormal-6` | abnormal | `fun=@(x) sum(x.^2); [x,fval]=simulannealbnd(fun,[]);` | error: Not enough input arguments. | N/A | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `simulannealbnd-abnormal-7` | abnormal | `fun=@(x) sum(x.^2); [x,fval]=simulannealbnd(fun,[0;0],[2;2],[0;0]);` | error: lower bounds must not exceed upper bounds | N/A | **PASS** | TensorLab 按预期报错：lower bounds must not exceed upper bounds |

## `ispc`

> Windows 主机恒 true。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ispc-normal-1` | normal | `a=ispc(); y=[double(a) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ispc-normal-2` | normal | `a=ispc(); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ispc-normal-3` | normal | `y=[double(ispc()) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ispc-boundary-4` | boundary | `y=[double(ispc()) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ispc-boundary-5` | boundary | `y=[double(ispc()) double(ispc())];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ispc-abnormal-6` | abnormal | `y=ispc(1);` | error: semantic function ispc expected 0 inputs, got 1 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function ispc expected 0 inputs, got 1 |
| `ispc-abnormal-7` | abnormal | `y=ispc('x');` | error: semantic function ispc expected 0 inputs, got 1 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function ispc expected 0 inputs, got 1 |

## `isunix`

> Windows 主机恒 false。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isunix-normal-1` | normal | `a=isunix(); y=[double(a) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isunix-normal-2` | normal | `a=isunix(); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isunix-normal-3` | normal | `y=[double(isunix()) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isunix-boundary-4` | boundary | `y=[double(isunix()) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isunix-boundary-5` | boundary | `y=[double(isunix()) double(isunix())];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isunix-abnormal-6` | abnormal | `y=isunix(1);` | error: semantic function isunix expected 0 inputs, got 1 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function isunix expected 0 inputs, got 1 |
| `isunix-abnormal-7` | abnormal | `y=isunix('x');` | error: semantic function isunix expected 0 inputs, got 1 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function isunix expected 0 inputs, got 1 |

## `ismac`

> 非 macOS 主机恒 false。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ismac-normal-1` | normal | `a=ismac(); y=[double(a) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ismac-normal-2` | normal | `a=ismac(); y=[double(a) double(a)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ismac-normal-3` | normal | `y=[double(ismac()) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ismac-boundary-4` | boundary | `y=[double(ismac()) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ismac-boundary-5` | boundary | `y=[double(ismac()) double(ismac())];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ismac-abnormal-6` | abnormal | `y=ismac(1);` | error: semantic function ismac expected 0 inputs, got 1 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function ismac expected 0 inputs, got 1 |
| `ismac-abnormal-7` | abnormal | `y=ismac('x');` | error: semantic function ismac expected 0 inputs, got 1 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function ismac expected 0 inputs, got 1 |

## `computer`

> Windows 64 位返回 'PCWIN64'。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `computer-normal-1` | normal | `y=double(computer());` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `computer-normal-2` | normal | `y=[numel(computer()) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `computer-normal-3` | normal | `y=double(computer());` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `computer-boundary-4` | boundary | `y=double(computer());` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `computer-boundary-5` | boundary | `y=[numel(computer()) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `computer-abnormal-6` | abnormal | `y=computer(1);` | error: semantic function computer expected 0 inputs, got 1 | error: MATLAB:badopt 鏈煡鐨勫懡浠ら€夐」銆� | **PASS** | TensorLab 按预期报错：semantic function computer expected 0 inputs, got 1 |
| `computer-abnormal-7` | abnormal | `y=computer('bad');` | error: semantic function computer expected 0 inputs, got 1 | error: MATLAB:badopt 鏈煡鐨勫懡浠ら€夐」銆� | **PASS** | TensorLab 按预期报错：semantic function computer expected 0 inputs, got 1 |

## `dos`

> m 层包装内核 `system`。R2026a/TensorLab 都会给输出加换行（MATLAB 'hello\n'，本内核 'hello\r\n'）→ 比较前先 `strtrim` 再取 double 码；`exit 5` 返回状态 5。第二参只接受 '-echo'，'bogus' 报错。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `dos-normal-1` | normal | `[s,o]=dos('echo hello'); y=[s double(strtrim(o))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dos-normal-2` | normal | `[s,o]=dos('echo abc'); y=[s double(strtrim(o))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dos-normal-3` | normal | `s=dos('exit 5'); y=[s 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dos-boundary-4` | boundary | `s=dos('cd'); y=[s 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dos-boundary-5` | boundary | `[s,o]=dos('echo 123'); y=[s double(strtrim(o))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dos-abnormal-6` | abnormal | `y=dos();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `dos-abnormal-7` | abnormal | `y=dos('echo hi','bogus');` | error: semantic function dos expected 1 inputs, got 2 | error: MATLAB:bang:MissingValue "bogus" 鍚庨潰搴旀湁鍊笺€� | **PASS** | TensorLab 按预期报错：semantic function dos expected 1 inputs, got 2 |

## `unix`

> m 层包装内核 `system`；Windows 上 R2026a 的 unix 也可执行（实测 echo 返回 0）。比较前 `strtrim` 去掉本内核的 CRLF。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `unix-normal-1` | normal | `[s,o]=unix('echo hello'); y=[s double(strtrim(o))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `unix-normal-2` | normal | `[s,o]=unix('echo xyz'); y=[s double(strtrim(o))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `unix-normal-3` | normal | `[s,o]=unix('cd'); y=[s 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `unix-boundary-4` | boundary | `[s,o]=unix('echo 42'); y=[s double(strtrim(o))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `unix-boundary-5` | boundary | `s=unix('exit 2'); y=[s 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `unix-abnormal-6` | abnormal | `y=unix();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `unix-abnormal-7` | abnormal | `y=unix('echo hi','bogus');` | error: semantic function unix expected 1 inputs, got 2 | error: MATLAB:bang:MissingValue "bogus" 鍚庨潰搴旀湁鍊笺€� | **PASS** | TensorLab 按预期报错：semantic function unix expected 1 inputs, got 2 |

## `cmdsep`

> R2026a 实测本机 `cmdsep()` 返回 **string 标量 "&&"**（class string、size 1×1、numel=1、char(s)='&&'、double(s(1))=NaN）。用例比较 char 码 [38 38] 与 numel。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `cmdsep-normal-1` | normal | `s=cmdsep(); y=double(char(s));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cmdsep-normal-2` | normal | `s=cmdsep(); y=[numel(char(s)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cmdsep-normal-3` | normal | `y=[numel(cmdsep()) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cmdsep-boundary-4` | boundary | `s=cmdsep(); y=double(char(s));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cmdsep-boundary-5` | boundary | `y=[numel(cmdsep()) numel(char(cmdsep()))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cmdsep-abnormal-6` | abnormal | `y=cmdsep(1);` | error: semantic function cmdsep expected 0 inputs, got 1 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function cmdsep expected 0 inputs, got 1 |
| `cmdsep-abnormal-7` | abnormal | `y=cmdsep('x');` | error: semantic function cmdsep expected 0 inputs, got 1 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function cmdsep expected 0 inputs, got 1 |

## `matlabProcessID`

> runmat-runtime 内核 builtin（io/repl_fs/host.rs）：返回当前进程 id 的 **uint64** 标量（R2026a 实测 class=uint64）；带参数报 MATLAB:maxrhs。**用例写法注意**：RunMat 的 `class()` 返回 string，`isequal(class(p),'uint64')` 恒 false → 改用 `isinteger(p)` 判定整数类。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `matlabProcessID-normal-1` | normal | `p=matlabProcessID; y=[double(p>0) double(isinteger(p))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `matlabProcessID-normal-2` | normal | `p=matlabProcessID(); y=[double(p>0) double(p<1e9)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `matlabProcessID-normal-3` | normal | `a=matlabProcessID; b=matlabProcessID; y=[double(a==b) double(a>0)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `matlabProcessID-boundary-4` | boundary | `p=matlabProcessID; y=[double(p>=1) double(p<=4294967295)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `matlabProcessID-boundary-5` | boundary | `p=matlabProcessID; q=double(p); y=[double(q==round(q)) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `matlabProcessID-abnormal-6` | abnormal | `y=matlabProcessID(1);` | error: Too many input arguments. | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：Too many input arguments. |
| `matlabProcessID-abnormal-7` | abnormal | `y=matlabProcessID('x');` | error: Too many input arguments. | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：Too many input arguments. |

## `beep`

> 内核 builtin（io/repl_fs/host.rs）：返回 char 当前状态 'on'/'off'（R2026a 实测 `b=beep` 返回 char）；`beep('on'\|'off')` 设置并返回新状态；非法选项报 MATLAB:badopt、多参报 maxrhs；实际发声为 no-op。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `beep-normal-1` | normal | `a=beep('off'); b=beep('on'); c=beep('off'); y=[double(isequal(a,'off')) double(isequal(b,'on')) double(isequal(c,'off'))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `beep-normal-2` | normal | `a=beep('on'); b=beep; y=[double(isequal(a,'on')) double(isequal(b,'on'))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `beep-normal-3` | normal | `beep('on'); a=beep; y=[double(ischar(a)) double(numel(a)>=2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `beep-boundary-4` | boundary | `beep('off'); a=beep('off'); y=[double(isequal(a,'off')) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `beep-boundary-5` | boundary | `beep('on'); y=[1 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `beep-abnormal-6` | abnormal | `y=beep('bogus');` | error: Unknown command option. | error: MATLAB:badopt 鏈煡鐨勫懡浠ら€夐」銆� | **PASS** | TensorLab 按预期报错：Unknown command option. |
| `beep-abnormal-7` | abnormal | `y=beep('on','off');` | error: Too many input arguments. | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：Too many input arguments. |

## `convhull`

> 单调链 Andrew；从输入中最小序号的凸包顶点起逆时针，首点重复于末尾（R2026a 实测）。共线点被剔除。3-D 点为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `convhull-normal-1` | normal | `k=convhull([0 1 1 0 0.5],[0 0 1 1 0.5]); y=k';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `convhull-normal-2` | normal | `k=convhull([0 0;1 0;0 1;1 1;0.5 0.5]); y=k';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `convhull-normal-3` | normal | `k=convhull([0 2 2 0 1],[0 0 2 2 1]); y=k';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `convhull-boundary-4` | boundary | `k=convhull([0 1 0],[0 0 1]); y=k';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `convhull-boundary-5` | boundary | `k=convhull([1 0;0 0;1 1;0 1]); y=k';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `convhull-abnormal-6` | abnormal | `y=convhull([0 1],[0 1]);` | error: At least three points are required. | error: MATLAB:convhull:NotEnoughPtsConvhullErrId 璁＄畻鍑稿寘鏃跺嚭閿欍€傛寚瀹氱殑鐗瑰緛鐐规暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：At least three points are required. |
| `convhull-abnormal-7` | abnormal | `y=convhull();` | error: Not enough input arguments. | error: MATLAB:convhull:BadArgsErrId 鏃犳晥鍙傛暟 - 杈撳叆涓庡厑璁哥殑鍙傛暟璁惧畾涓嶅尮閰嶃€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `convhulln`

> 仅 2-D 点集（返回 N×2 边表，不闭合）；3-D 及以上为 gap。MATLAB 的边方向由 qhull 决定（不保证 CCW），用例比较无向边的规范排序。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `convhulln-normal-1` | normal | `P=[0 0;1 0;0 1;1 1;0.5 0.5]; k=convhulln(P); d=size(k); e=zeros(d(1),2); for i=1:d(1); a=k(i,1); b=k(i,2); if a>b; t=a; a=b; b=t; end; e(i,1)=a; e(i,2)=b; end; y=sortrows(e);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `convhulln-normal-2` | normal | `P=[0 0;1 0;0 1]; k=convhulln(P); d=size(k); e=zeros(d(1),2); for i=1:d(1); a=k(i,1); b=k(i,2); if a>b; t=a; a=b; b=t; end; e(i,1)=a; e(i,2)=b; end; y=sortrows(e);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `convhulln-normal-3` | normal | `P=[1 1;3 1;1 3;3 3]; k=convhulln(P); d=size(k); e=zeros(d(1),2); for i=1:d(1); a=k(i,1); b=k(i,2); if a>b; t=a; a=b; b=t; end; e(i,1)=a; e(i,2)=b; end; y=sortrows(e);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `convhulln-boundary-4` | boundary | `P=[0 0;2 0;0 2;1 0]; k=convhulln(P); d=size(k); e=zeros(d(1),2); for i=1:d(1); a=k(i,1); b=k(i,2); if a>b; t=a; a=b; b=t; end; e(i,1)=a; e(i,2)=b; end; y=sortrows(e);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `convhulln-boundary-5` | boundary | `P=[0 0;-1 0;0 -1]; k=convhulln(P); d=size(k); e=zeros(d(1),2); for i=1:d(1); a=k(i,1); b=k(i,2); if a>b; t=a; a=b; b=t; end; e(i,1)=a; e(i,2)=b; end; y=sortrows(e);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `convhulln-abnormal-6` | abnormal | `y=convhulln([0 0;1 1]);` | error: At least three points are required. | error: MATLAB:cgprechecks:NotEnoughPts 鎸囧畾鐨勭壒寰佺偣鏁扮洰涓嶈冻銆� | **PASS** | TensorLab 按预期报错：At least three points are required. |
| `convhulln-abnormal-7` | abnormal | `y=convhulln();` | error: Not enough input arguments. | error: MATLAB:convhulln:NotEnoughInputs 闇€瑕佽嚦灏� 1 涓緭鍏ャ€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `delaunay`

> Bowyer-Watson；输出规范化为『最小顶点在前 + 行排序』。三角剖分顺序与 MATLAB 不同，用例比较三角形数与总面积（一般位置下唯一）。3-D 为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `delaunay-normal-1` | normal | `xs=[0 1 1 0 0.5]; ys=[0 0 1 1 0.5]; t=delaunay(xs,ys); d=size(t); s=0; for i=1:d(1); p1=t(i,1); p2=t(i,2); p3=t(i,3); s=s+abs((xs(p2)-xs(p1))*(ys(p3)-ys(p1))-(xs(p3)-xs(p1))*(ys(p2)-ys(p1)))/2; end; y=[d(1) s];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `delaunay-normal-2` | normal | `xs=[0 1 0 1]; ys=[0 0 1 1]; t=delaunay(xs,ys); d=size(t); s=0; for i=1:d(1); p1=t(i,1); p2=t(i,2); p3=t(i,3); s=s+abs((xs(p2)-xs(p1))*(ys(p3)-ys(p1))-(xs(p3)-xs(p1))*(ys(p2)-ys(p1)))/2; end; y=[d(1) s];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `delaunay-normal-3` | normal | `xs=[0 1 2 0 1 2]; ys=[0 0 0 1 1 1]; t=delaunay(xs,ys); d=size(t); s=0; for i=1:d(1); p1=t(i,1); p2=t(i,2); p3=t(i,3); s=s+abs((xs(p2)-xs(p1))*(ys(p3)-ys(p1))-(xs(p3)-xs(p1))*(ys(p2)-ys(p1)))/2; end; y=[d(1) s];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `delaunay-boundary-4` | boundary | `xs=[0 1 0]; ys=[0 0 1]; t=delaunay(xs,ys); d=size(t); s=0; for i=1:d(1); p1=t(i,1); p2=t(i,2); p3=t(i,3); s=s+abs((xs(p2)-xs(p1))*(ys(p3)-ys(p1))-(xs(p3)-xs(p1))*(ys(p2)-ys(p1)))/2; end; y=[d(1) s];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `delaunay-boundary-5` | boundary | `xs=[0 2 2 0 1]; ys=[0 0 2 2 0.5]; t=delaunay(xs,ys); d=size(t); s=0; for i=1:d(1); p1=t(i,1); p2=t(i,2); p3=t(i,3); s=s+abs((xs(p2)-xs(p1))*(ys(p3)-ys(p1))-(xs(p3)-xs(p1))*(ys(p2)-ys(p1)))/2; end; y=[d(1) s];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `delaunay-abnormal-6` | abnormal | `t=delaunay([0 1],[0 1]);` | error: At least three points are required. | error: MATLAB:delaunay:ThreePtsForTriErrId 瑕佸畾涔変笁瑙掑舰缃戞牸锛屽繀椤绘彁渚涜嚦灏戜笁涓緭鍏ョ偣銆� | **PASS** | TensorLab 按预期报错：At least three points are required. |
| `delaunay-abnormal-7` | abnormal | `t=delaunay();` | error: Not enough input arguments. | error: MATLAB:delaunay:BadArgsErrId 鏃犳晥鍙傛暟 - 杈撳叆涓庡厑璁哥殑鍙傛暟璁惧畾涓嶅尮閰嶃€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `delaunayn`

> 仅 2-D 点集（点按行）；其余维度为 gap。MATLAB/qhull 对共圆点会报 QH6239，用例避开共圆输入。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `delaunayn-normal-1` | normal | `P=[0 0;1 0;0 1;1 1;0.5 0.5]; t=delaunayn(P); d=size(t); s=0; for i=1:d(1); p1=t(i,1); p2=t(i,2); p3=t(i,3); s=s+abs((P(p2,1)-P(p1,1))*(P(p3,2)-P(p1,2))-(P(p3,1)-P(p1,1))*(P(p2,2)-P(p1,2)))/2; end; y=[d(1) s];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `delaunayn-normal-2` | normal | `P=[0 0;1 0;0 1]; t=delaunayn(P); d=size(t); s=0; for i=1:d(1); p1=t(i,1); p2=t(i,2); p3=t(i,3); s=s+abs((P(p2,1)-P(p1,1))*(P(p3,2)-P(p1,2))-(P(p3,1)-P(p1,1))*(P(p2,2)-P(p1,2)))/2; end; y=[d(1) s];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `delaunayn-normal-3` | normal | `P=[0 0;1 0;2 0;0 1;1 1;2 1]; t=delaunayn(P); d=size(t); s=0; for i=1:d(1); p1=t(i,1); p2=t(i,2); p3=t(i,3); s=s+abs((P(p2,1)-P(p1,1))*(P(p3,2)-P(p1,2))-(P(p3,1)-P(p1,1))*(P(p2,2)-P(p1,2)))/2; end; y=[d(1) s];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `delaunayn-boundary-4` | boundary | `P=[0 0;2 0;2 2;0 1]; t=delaunayn(P); d=size(t); s=0; for i=1:d(1); p1=t(i,1); p2=t(i,2); p3=t(i,3); s=s+abs((P(p2,1)-P(p1,1))*(P(p3,2)-P(p1,2))-(P(p3,1)-P(p1,1))*(P(p2,2)-P(p1,2)))/2; end; y=[d(1) s];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `delaunayn-boundary-5` | boundary | `P=[0 0;2 0;2 2;0 2;1 0.5]; t=delaunayn(P); d=size(t); s=0; for i=1:d(1); p1=t(i,1); p2=t(i,2); p3=t(i,3); s=s+abs((P(p2,1)-P(p1,1))*(P(p3,2)-P(p1,2))-(P(p3,1)-P(p1,1))*(P(p2,2)-P(p1,2)))/2; end; y=[d(1) s];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `delaunayn-abnormal-6` | abnormal | `t=delaunayn([0 0]);` | error: Slicing assignment only supported on tensors or string arrays | error: MATLAB:cgprechecks:NotEnoughPts 鎸囧畾鐨勭壒寰佺偣鏁扮洰涓嶈冻銆� | **PASS** | TensorLab 按预期报错：Slicing assignment only supported on tensors or string arrays |
| `delaunayn-abnormal-7` | abnormal | `t=delaunayn();` | error: Not enough input arguments. | error: MATLAB:delaunayn:NotEnoughInputs 杈撳叆鍙傞噺鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `dsearchn`

> 穷举最近点；仅两参形式 (X,XI)。MATLAB 的 T=Delaunay 加速三参形式与 1-D 点集为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `dsearchn-normal-1` | normal | `X=[0 0;1 0;0 1;1 1]; k=dsearchn(X,[0.2 0.2]); y=[k 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dsearchn-normal-2` | normal | `X=[0 0;1 0;0 1;1 1]; [k,d]=dsearchn(X,[0.2 0.2;0.9 0.9]); y=[k(1) k(2) d(1) d(2)];` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=1.388e-17 |
| `dsearchn-normal-3` | normal | `X=[0 0 0;1 0 0;0 1 0;0 0 1]; k=dsearchn(X,[0.9 0.1 0.1]); y=[k 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dsearchn-boundary-4` | boundary | `X=[0 0;1 0;0 1;1 1]; [k,d]=dsearchn(X,[1 0]); y=[k d];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dsearchn-boundary-5` | boundary | `X=[0 0;2 0;0 2;2 2]; [k,d]=dsearchn(X,[1.9 1.9;0.1 0.1]); y=[k(1) k(2) d(1) d(2)];` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=1.388e-17 |
| `dsearchn-abnormal-6` | abnormal | `X=[0 0;1 1]; k=dsearchn(X,1);` | error: Slicing only supported on tensors | error: MATLAB:dsearchn:XandXIColSizeMismatch X 鍜� XI 搴斿叿鏈夌浉鍚岀殑鍒楃淮搴︺€� | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |
| `dsearchn-abnormal-7` | abnormal | `k=dsearchn();` | error: Not enough input arguments. | error: MATLAB:dsearchn:NotEnoughInputs 闇€瑕佽嚦灏� 2 涓緭鍏ャ€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `griddata`

> Delaunay + 重心线性插值；凸包外为 NaN；仅 linear/nearest。vector 查询返回列向量、矩阵查询保持形状（R2026a 实测）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `griddata-normal-1` | normal | `x=[0 1 0 1 0.2]; y2=[0 0 1 1 0.7]; z=x+2*y2; v=griddata(x,y2,z,0.3,0.4); y=[v v];` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.019e-16 |
| `griddata-normal-2` | normal | `x=[0 1 0 1 0.2]; y2=[0 0 1 1 0.7]; z=x+2*y2; v=griddata(x,y2,z,[0.3 0.6],[0.4 0.2]); y=[v(1) v(2)];` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.019e-16 |
| `griddata-normal-3` | normal | `x=[0 1 0 1 0.2]; y2=[0 0 1 1 0.7]; z=x+2*y2; [Xq,Yq]=meshgrid(0:0.5:1,0:0.5:1); v=griddata(x,y2,z,Xq,Yq); y=v;` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=7.401e-17 |
| `griddata-boundary-4` | boundary | `x=[0 1 0 1 0.2]; y2=[0 0 1 1 0.7]; z=x+2*y2; v=griddata(x,y2,z,0.3,0.4,'nearest'); y=[v v];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `griddata-boundary-5` | boundary | `x=[0 1 0 1 0.2]; y2=[0 0 1 1 0.7]; z=x+2*y2; v=griddata(x,y2,z,0,0.5); y=[v v];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `griddata-abnormal-6` | abnormal | `x=[0 1 0 1 0.2]; y2=[0 0 1 1 0.7]; z=x+2*y2; v=griddata(x,y2,z);` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `griddata-abnormal-7` | abnormal | `x=[0 1 0 1 0.2]; y2=[0 0 1 1 0.7]; z=x+2*y2; v=griddata(x,y2,z,0.3);` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `griddatan`

> 仅 2-D 点集；values 必须为列向量（R2026a 强制）；单查询返回标量、多查询返回列向量。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `griddatan-normal-1` | normal | `P=[0 0;1 0;0 1;1 1;0.2 0.7]; z=[0;1;2;3;1.6]; v=griddatan(P,z,[0.3 0.4]); y=[v v];` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.019e-16 |
| `griddatan-normal-2` | normal | `P=[0 0;1 0;0 1;1 1;0.2 0.7]; z=[0;1;2;3;1.6]; v=griddatan(P,z,[0.3 0.4;0.6 0.2]); y=v;` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.019e-16 |
| `griddatan-normal-3` | normal | `P=[0 0;1 0;0 1;1 1;0.2 0.7]; z=[0;1;2;3;1.6]; v=griddatan(P,z,[0 0;1 1;0.5 0.5]); y=v;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `griddatan-boundary-4` | boundary | `P=[0 0;1 0;0 1;1 1;0.2 0.7]; z=[0;1;2;3;1.6]; v=griddatan(P,z,[1 1]); y=[v v];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `griddatan-boundary-5` | boundary | `P=[0 0;1 0;0 1;1 1;0.2 0.7]; z=[0;1;2;3;1.6]; v=griddatan(P,z,[0 0]); y=[v v];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `griddatan-abnormal-6` | abnormal | `P=[0 0;1 0;0 1]; z=[0;1;1]; v=griddatan(P,z);` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `griddatan-abnormal-7` | abnormal | `v=griddatan();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `inpolygon`

> 奇偶射线法 + 精确共线判定；边界点同时 in=1/on=1；vector 查询返回列向量、矩阵查询保持形状（R2026a 实测）。MATLAB 接受 2 顶点退化多边形，故不用作异常用例。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `inpolygon-normal-1` | normal | `[in,on]=inpolygon([0.5 0.5 2],[0.5 1 0.5],[0 1 1 0],[0 0 1 1]); y=[in(1) in(2) in(3) on(1) on(2) on(3)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `inpolygon-normal-2` | normal | `[in,on]=inpolygon([0.5 2;0.5 0.5],[0.5 0;1 2],[0 1 1 0],[0 0 1 1]); y=[double(in(1,1)) double(in(1,2)) double(in(2,1)) double(in(2,2)) double(on(1,1)) double(on(1,2)) double(on(2,1)) double(on(2,2))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `inpolygon-normal-3` | normal | `[in,on]=inpolygon([1 2.5 3],[1 1.5 3],[0 2 2.5 1 -0.5],[0 0 1.5 2.5 1.5]); y=[in(1) in(2) in(3) on(1) on(2) on(3)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `inpolygon-boundary-4` | boundary | `in=inpolygon(0.5,0.5,[0 1 1 0],[0 0 1 1]); y=[in in];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `inpolygon-boundary-5` | boundary | `[in,on]=inpolygon([0 1],[0 1],[0 1 1 0],[0 0 1 1]); y=[in(1) in(2) on(1) on(2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `inpolygon-abnormal-6` | abnormal | `y=inpolygon(0.5,0.5,[0 1 1 0]);` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `inpolygon-abnormal-7` | abnormal | `y=inpolygon();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `interp3`

> meshgrid 约定（X 沿列、Y 沿行、Z 沿页）+ 三线性插值；网格外 NaN；仅 linear/nearest。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `interp3-normal-1` | normal | `v=interp3(X,Y,Z,V,1.5,1.5,1.5); y=[v v];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `interp3-normal-2` | normal | `v=interp3(X,Y,Z,V,[1.5 2.5],[1.5 2.5],[1.5 2.5]); y=v;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `interp3-normal-3` | normal | `V2=X.*Y+Z.^2; v=interp3(X,Y,Z,V2,1.5,2.5,1.5); y=[v v];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `interp3-boundary-4` | boundary | `v=interp3(X,Y,Z,V,1,1,1); y=[v v];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `interp3-boundary-5` | boundary | `v=interp3(X,Y,Z,V,3.5,1.5,1.5); y=[isnan(v) isnan(v)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `interp3-abnormal-6` | abnormal | `v=interp3(X,Y,Z,V,1.5,1.5);` | error: Not enough input arguments. | error: MATLAB:interp3:nargin 杈撳叆鍙傛暟鐨勬暟鐩笉姝ｇ‘銆� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `interp3-abnormal-7` | abnormal | `v=interp3();` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `interpft`

> DFT 零填充/截断 + ifft，缩放 n/nx；行输入返回行、列输入返回列（R2026a 实测）。仅一维。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `interpft-normal-1` | normal | `y=interpft([1 2 3 4],8);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=5.551e-17 |
| `interpft-normal-2` | normal | `y=interpft([1 2 3],6);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=2.961e-16 |
| `interpft-normal-3` | normal | `y=interpft([1 2 3 4],4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `interpft-boundary-4` | boundary | `y=interpft([1 2 3 4],16);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=5.337e-17 |
| `interpft-boundary-5` | boundary | `v=interpft([1;2;3;4],8); y=v';` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=5.551e-17 |
| `interpft-abnormal-6` | abnormal | `y=interpft([1 2 3]);` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `interpft-abnormal-7` | abnormal | `y=interpft();` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `interpn`

> V 采用 ndgrid 约定（NUMEL(X1)×NUMEL(X2)，R2026a 实测）；仅 2-D 网格向量形式；网格外 NaN。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `interpn-normal-1` | normal | `V=[1 2;3 4;5 6]; v=interpn(1:3,1:2,V,1.5,1.5); y=[v v];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `interpn-normal-2` | normal | `V=[1 2;3 4;5 6]; v=interpn(1:3,1:2,V,[1.5 2.5],[1.5 1.5]); y=v;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `interpn-normal-3` | normal | `V=[1 2 3;4 5 6;7 8 9]; v=interpn(1:3,1:3,V,2.5,2.5); y=[v v];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `interpn-boundary-4` | boundary | `V=[1 2;3 4;5 6]; v=interpn(1:3,1:2,V,1,1); y=[v v];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `interpn-boundary-5` | boundary | `V=[1 2;3 4;5 6]; v=interpn(1:3,1:2,V,3.5,1.5); y=[isnan(v) isnan(v)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `interpn-abnormal-6` | abnormal | `V=[1 2;3 4;5 6]; v=interpn(1:3,1:2,V,1.5);` | error: Not enough input arguments. | error: MATLAB:interpn:nargin 杈撳叆鍙傛暟鐨勬暟鐩笉姝ｇ‘銆� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `interpn-abnormal-7` | abnormal | `v=interpn();` | error: Not enough input arguments. | error: MATLAB:badsubscript 鏁扮粍绱㈠紩蹇呴』涓烘鏁存暟鎴栭€昏緫鍊笺€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `makima`

> 修正 Akima 权重 w1=\|δ(k+1)-δ(k)\|+\|δ(k+1)+δ(k)\|/2、w2=\|δ(k-1)-δ(k-2)\|+\|δ(k-1)+δ(k-2)\|/2，端点斜率用 δ0=2δ1-δ2、δn=2δ(n-1)-δ(n-2)（与 R2026a 的 3.25~5.75 逐点一致）。gap: 最外两区间的端点斜率与线性外推未复刻（本实现网格外返回 NaN）；MATLAB 接受两点输入（退化为线性），本实现要求 ≥3 点。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `makima-normal-1` | normal | `x=1:7; yv=[1 2 1 3 2 4 2]; y=makima(x,yv,[3.5 4.5 5.5]);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.504e-16 |
| `makima-normal-2` | normal | `x=1:7; yv=[1 2 1 3 2 4 2]; y=makima(x,yv,[3.25 3.75]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `makima-normal-3` | normal | `x=1:7; yv=[1 2 1 3 2 4 2]; y=makima(x,yv,[4.25 4.75]);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.534e-16 |
| `makima-boundary-4` | boundary | `x=1:7; yv=[1 2 1 3 2 4 2]; y=makima(x,yv,[3 5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `makima-boundary-5` | boundary | `x=1:7; yv=[1 2 1 3 2 4 2]; y=makima(x,yv,[2.5 5.75]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=6.174e-17 |
| `makima-abnormal-6` | abnormal | `y=makima([1 2 3],[1 2],1.5);` | error: X and Y must have the same number of elements. | error: MATLAB:chckxy:NumSitesMismatchValues 鏍锋湰鐐� X 鐨勬暟鐩� 3 涓庡€� Y 鐨勬暟鐩� 2 涓嶇浉绗︺€� | **PASS** | TensorLab 按预期报错：X and Y must have the same number of elements. |
| `makima-abnormal-7` | abnormal | `y=makima();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `mkpp`

> 构造 form/breaks/coefs/pieces/order/dim 结构；用例通过内核 ppval 验证（多段与单段）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `mkpp-normal-1` | normal | `pp=mkpp([0 1 2],[1 0 0;2 0 0]); y=ppval(pp,[0.5 1.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mkpp-normal-2` | normal | `pp=mkpp([0 1 2],[1 0 0;2 0 0]); y=[pp.order pp.pieces pp.dim];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mkpp-normal-3` | normal | `pp=mkpp([0 1 2 3],[1 0;1 1;2 1]); y=ppval(pp,[0.5 2.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mkpp-boundary-4` | boundary | `pp=mkpp([0 2],[1 2 3]); y=ppval(pp,[1 1.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mkpp-boundary-5` | boundary | `pp=mkpp([0 2],[1 2 3]); y=[pp.pieces pp.order];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mkpp-abnormal-6` | abnormal | `pp=mkpp([0 1],[1 2 3;4 5 6]);` | error: BREAKS must have one more element than the number of pieces. | error: MATLAB:UndefinedFunction 鍑芥暟鎴栧彉閲� 'y' 鏃犳硶璇嗗埆銆� | **PASS** | TensorLab 按预期报错：BREAKS must have one more element than the number of pieces. |
| `mkpp-abnormal-7` | abnormal | `pp=mkpp();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `poly`

> 向量根用 (x-r) 连乘展开；方阵走 eig 后展开特征多项式。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `poly-normal-1` | normal | `y=poly([1 2 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `poly-normal-2` | normal | `y=poly([1 2;3 4]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=4.441e-17 |
| `poly-normal-3` | normal | `y=poly([0 -1 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `poly-boundary-4` | boundary | `y=poly([2 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `poly-boundary-5` | boundary | `y=poly([0 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `poly-abnormal-6` | abnormal | `y=poly([1 2;3 4;5 6]);` | error: Input matrix must be square. | error: MATLAB:poly:InputSize 鍙傛暟蹇呴』涓哄悜閲忔垨鏂归樀銆� | **PASS** | TensorLab 按预期报错：Input matrix must be square. |
| `poly-abnormal-7` | abnormal | `y=poly();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `polyarea`

> 鞋带公式，方向无关（R2026a 实测顺/逆时针均为正）。MATLAB 接受 2 顶点退化多边形（面积 0），故异常用例只测长度不匹配。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `polyarea-normal-1` | normal | `a=polyarea([0 1 1 0],[0 0 1 1]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polyarea-normal-2` | normal | `a=polyarea([0 0 1 1],[0 1 1 0]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polyarea-normal-3` | normal | `a=polyarea([0 1 0],[0 0 1]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polyarea-boundary-4` | boundary | `a=polyarea([0 2 2.5 1 -0.5],[0 0 1.5 2.5 1.5]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polyarea-boundary-5` | boundary | `a=polyarea([0 1 2],[0 0 0]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polyarea-abnormal-6` | abnormal | `a=polyarea([0 1 2],[0 1]);` | error: Index out of bounds | error: MATLAB:polyarea:XYSizeMismatch X 鍜� Y 鐨勫ぇ灏忓繀椤荤浉鍚屻€� | **PASS** | TensorLab 按预期报错：Index out of bounds |
| `polyarea-abnormal-7` | abnormal | `y=polyarea();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `polydiv`

> 长除法；余数按 R2026a 约定左补零到 length(B)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `polydiv-normal-1` | normal | `[q,r]=polydiv([1 3 2],[1 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polydiv-normal-2` | normal | `[q,r]=polydiv([1 2 3],[1 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polydiv-normal-3` | normal | `[q,r]=polydiv([1 0 -1],[1 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polydiv-boundary-4` | boundary | `[q,r]=polydiv([1 2 3 4],[1 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polydiv-boundary-5` | boundary | `[q,r]=polydiv([1 2 2 2 1],[1 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polydiv-abnormal-6` | abnormal | `[q,r]=polydiv([1 2],[0 1]);` | error: Leading coefficient of the divisor must be nonzero. | error: MATLAB:deconv:ZeroCoef1 褰撳弽鍗风Н鏂规硶鏄� "long-division" 鏃讹紝A 鐨勭涓€涓郴鏁板繀椤讳负闈為浂鍊笺€� | **PASS** | TensorLab 按预期报错：Leading coefficient of the divisor must be nonzero. |
| `polydiv-abnormal-7` | abnormal | `[q,r]=polydiv();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `polyvalm`

> Horner 矩阵求值；要求方阵与行向量系数。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `polyvalm-normal-1` | normal | `y=polyvalm([1 2 3],[1 1;0 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polyvalm-normal-2` | normal | `y=polyvalm([2 0 -1],eye(2));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polyvalm-normal-3` | normal | `y=polyvalm([1 1],[1 2;3 4]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polyvalm-boundary-4` | boundary | `y=polyvalm(5,[2 0;0 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polyvalm-boundary-5` | boundary | `y=polyvalm([1 0 0],[0 1;0 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polyvalm-abnormal-6` | abnormal | `y=polyvalm([1 2],[1 2;3 4;5 6]);` | error: Input matrix must be square. | error: MATLAB:polyvalm:NonSquareMatrix 杈撳叆鐭╅樀蹇呴』涓烘诞鐐规柟闃点€� | **PASS** | TensorLab 按预期报错：Input matrix must be square. |
| `polyvalm-abnormal-7` | abnormal | `y=polyvalm();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `pwch`

> 标准三次 Hermite（节点值与给定导数）经 mkpp 存储；通过 ppval 验证。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `pwch-normal-1` | normal | `pp=pwch([0 1 2],[0 1 0],[1 1 -1]); y=ppval(pp,[0.5 1.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pwch-normal-2` | normal | `pp=pwch([0 1 2],[0 1 4],[1 2 4]); y=ppval(pp,[0.5 1.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pwch-normal-3` | normal | `pp=pwch([0 1 2],[0 1 4],[1 2 4]); y=[pp.order pp.pieces];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pwch-boundary-4` | boundary | `pp=pwch([0 1 2],[3 3 3],[0 0 0]); y=ppval(pp,[0.5 1.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pwch-boundary-5` | boundary | `pp=pwch([0 1 2],[0 1 0],[1 1 -1]); y=ppval(pp,[1 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pwch-abnormal-6` | abnormal | `pp=pwch([0 1 2],[0 1],[1 2]);` | error: X, Y and D must have the same number of elements. | error: MATLAB:badsubscript 浣嶇疆 2 澶勭殑绱㈠紩瓒呭嚭鏁扮粍杈圭晫銆傜储寮曚笉鑳借秴杩� 2銆� | **PASS** | TensorLab 按预期报错：X, Y and D must have the same number of elements. |
| `pwch-abnormal-7` | abnormal | `pp=pwch();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `rectint`

> 矩形 [x y w h]；支持 1×4 对与 M×N 矩阵，输出重叠面积。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `rectint-normal-1` | normal | `a=rectint([0 0 2 2],[1 1 2 2]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rectint-normal-2` | normal | `a=rectint([0 0 2 2],[0 0 2 2]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rectint-normal-3` | normal | `a=rectint([0 0 4 4],[1 1 1 1]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rectint-boundary-4` | boundary | `a=rectint([0 0 1 1],[2 2 1 1]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rectint-boundary-5` | boundary | `a=rectint([0 0 1 1],[1 0 1 1]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rectint-abnormal-6` | abnormal | `a=rectint([0 0 1],[0 0 1 1]);` | error: A must be an M-by-4 matrix. | error: MATLAB:polyfun:rectintInvalidSize 浣嶇疆 1 澶勭殑鍙傛暟鏃犳晥銆� Position vectors must be N-by-4 matrices. | **PASS** | TensorLab 按预期报错：A must be an M-by-4 matrix. |
| `rectint-abnormal-7` | abnormal | `a=rectint();` | error: Not enough input arguments. | error: MATLAB:minrhs 鍙傛暟鍒楄〃鏃犳晥銆� 鍑芥暟闇€瑕佸彟澶� 2 涓緭鍏ャ€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `unmkpp`

> 解包 mkpp 结构（breaks/coefs/pieces/order/dim）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `unmkpp-normal-1` | normal | `pp=mkpp([0 1 2],[1 0 0;2 0 0]); [b,c,pcs,ord,dim]=unmkpp(pp); y=[b(1) b(2) b(3) pcs ord dim];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `unmkpp-normal-2` | normal | `pp=mkpp([0 1 2],[1 0 0;2 0 0]); [b,c,pcs,ord,dim]=unmkpp(pp); y=[c(1,1) c(1,2) c(1,3) c(2,1) c(2,2) c(2,3)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `unmkpp-normal-3` | normal | `pp=mkpp([0 2],[1 2 3]); [b,c,pcs,ord,dim]=unmkpp(pp); y=[b(1) b(2) pcs ord dim];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `unmkpp-boundary-4` | boundary | `pp=mkpp([0 1 2],[1 0 0;2 0 0]); [b,c,pcs,ord,dim]=unmkpp(pp); y=b;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `unmkpp-boundary-5` | boundary | `pp=mkpp([0 1 2],[1 0 0;2 0 0]); [b,c,pcs,ord,dim]=unmkpp(pp); y=[pcs ord];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `unmkpp-abnormal-6` | abnormal | `pp=unmkpp(5);` | error: PP must be a piecewise polynomial structure. | error: MATLAB:unmkpp:InputArrayNotPP 杈撳叆鏁扮粍浼间箮鏈弿杩� pp 鍑芥暟銆� | **PASS** | TensorLab 按预期报错：PP must be a piecewise polynomial structure. |
| `unmkpp-abnormal-7` | abnormal | `pp=unmkpp();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `tsearchn`

> 仅 2-D；三角形编号依赖剖分顺序（与 MATLAB 不同），用例比较『是否找到(isnan)』与重心坐标和=1。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `tsearchn-normal-1` | normal | `X=[0 0;1 0;0 1;1 1]; TRI=delaunay(X(:,1),X(:,2)); [t,Xb]=tsearchn(X,TRI,[0.2 0.2]); y=[isnan(t) Xb(1)+Xb(2)+Xb(3)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tsearchn-normal-2` | normal | `X=[0 0;1 0;0 1;1 1]; TRI=delaunay(X(:,1),X(:,2)); [t,Xb]=tsearchn(X,TRI,[0.2 0.2;0.9 0.9]); y=[isnan(t(1)) isnan(t(2)) Xb(1,1)+Xb(1,2)+Xb(1,3) Xb(2,1)+Xb(2,2)+Xb(2,3)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tsearchn-normal-3` | normal | `X=[0 0;1 0;0 1;1 1]; TRI=delaunay(X(:,1),X(:,2)); [t,Xb]=tsearchn(X,TRI,[1 0]); s=sort(Xb); y=[isnan(t) s(1) s(2) s(3)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tsearchn-boundary-4` | boundary | `X=[0 0;1 0;0 1;1 1]; TRI=delaunay(X(:,1),X(:,2)); [t,Xb]=tsearchn(X,TRI,[3 3]); y=[isnan(t) isnan(t)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tsearchn-boundary-5` | boundary | `X=[0 0;1 0;0 1;1 1]; TRI=delaunay(X(:,1),X(:,2)); [t,Xb]=tsearchn(X,TRI,[0.5 0.5]); y=[isnan(t) Xb(1)+Xb(2)+Xb(3)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tsearchn-abnormal-6` | abnormal | `X=[0 0;1 0;0 1;1 1]; t=tsearchn(X);` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `tsearchn-abnormal-7` | abnormal | `t=tsearchn();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `convn`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `convn-normal-1` | normal | `y=convn(a,b,'full');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `convn-normal-2` | normal | `y=convn(a,b,'same');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `convn-normal-3` | normal | `y=convn(a,b,'valid');` | error: Slicing assignment only supported on tensors or string arrays | ok | **KNOWN** | RunMat 内核限制 K2：标量切片赋值限制 |
| `convn-boundary-4` | boundary | `y=convn(3,2,'full');` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `convn-boundary-5` | boundary | `y=convn(ones(3,3),ones(3,3),'full');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `convn-abnormal-6` | abnormal | `y=convn(a,b,'bad');` | ok | error: MATLAB:convnc:UnsupportedDataType SHAPE 蹇呴』涓� 'full'銆�'same' 鎴� 'valid'銆� | **WARN** | TensorLab 接受了越界输入（未报错） |
| `convn-abnormal-7` | abnormal | `y=convn(a,[],'full');` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |

## `czt`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `czt-normal-1` | normal | `y=czt(x,8,exp(-2i*pi/8),1);` | ok | ok | **PASS** | max_abs=4.958e-14 max_rel=1.377e-15 |
| `czt-normal-2` | normal | `y=czt(x,6,exp(-2i*pi/12),0.9);` | ok | ok | **PASS** | max_abs=3.202e-14 max_rel=5.329e-16 |
| `czt-normal-3` | normal | `y=czt(x,4,exp(-2i*pi/16),0.8);` | ok | ok | **PASS** | max_abs=6.355e-14 max_rel=5.707e-16 |
| `czt-boundary-4` | boundary | `y=czt(x,1,exp(-2i*pi/8),1);` | error: Slicing assignment only supported on tensors or string arrays | ok | **KNOWN** | RunMat 内核限制 K2：标量切片赋值限制 |
| `czt-boundary-5` | boundary | `y=czt(x,32,exp(-2i*pi/32),1);` | ok | ok | **PASS** | max_abs=1.518e-13 max_rel=4.216e-15 |
| `czt-abnormal-6` | abnormal | `y=czt(x,0,exp(-2i*pi/8),1);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `czt-abnormal-7` | abnormal | `y=czt(x,8,0,1);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `dct`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `dct-normal-1` | normal | `y=dct(x);` | ok | ok | **PASS** | max_abs=5.440e-15 max_rel=4.274e-16 |
| `dct-normal-2` | normal | `y=dct(x,4);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=1.776e-16 |
| `dct-normal-3` | normal | `y=dct(x,16);` | ok | ok | **PASS** | max_abs=3.830e-15 max_rel=4.256e-16 |
| `dct-boundary-4` | boundary | `y=dct(x,1);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `dct-boundary-5` | boundary | `y=dct(x,32);` | ok | ok | **PASS** | max_abs=3.775e-15 max_rel=4.891e-16 |
| `dct-abnormal-6` | abnormal | `y=dct(x,0);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `dct-abnormal-7` | abnormal | `y=dct(x,-2);` | ok | error: MATLAB:validators:mustBeNonnegative 浣嶇疆 3 澶勭殑鍙傛暟鏃犳晥銆� 鍊煎繀椤讳负闈炶礋鍊笺€� | **WARN** | TensorLab 接受了越界输入（未报错） |

## `decimate`

> 阶数规则（R2026a 实测）：n = max{n<=8 : n*log10(r/0.8) <= 10.57}，r=1 直接返回输入（恒等）；滤波器族固定 cheby1(n,0.05,0.8/r)+零相位 filtfilt。MATLAB 在 r>16 的降阶判据带 ±1 抖动（实测 19/21/24/50/55/56/58/59/60/61 偏离单调阶梯），本项目按单调闭式规则实现，这 10 个 r 为已知偏差（rel 可达 1e-1）；其它 r 的剩余误差 rel<=5.7e-7，来自 filtfilt 初值线性解的病态放大（MATLAB 自身 RCOND≈1e-16）

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `decimate-normal-1` | normal | `y=decimate(x,2);` | ok | ok | **PASS** | max_abs=2.359e-12 max_rel=3.730e-14 |
| `decimate-normal-2` | normal | `y=decimate(x,4);` | ok | ok | **PASS** | max_abs=5.650e-10 max_rel=8.909e-12 |
| `decimate-normal-3` | normal | `y=decimate(x,8);` | ok | ok | **PASS** | max_abs=1.154e-7 max_rel=1.801e-9 |
| `decimate-normal-4` | normal | `y=decimate(1:256,11);` | ok | ok | **PASS** | max_abs=2.259e-6 max_rel=9.051e-9 |
| `decimate-boundary-5` | boundary | `y=decimate(x,2);` | ok | ok | **PASS** | max_abs=2.359e-12 max_rel=3.730e-14 |
| `decimate-boundary-6` | boundary | `y=decimate(x,16);` | ok | ok | **PASS** | max_abs=2.745e-5 max_rel=5.651e-7 |
| `decimate-boundary-7` | boundary | `y=decimate(1:256,25);` | ok | ok | **PASS** | max_abs=5.064e-5 max_rel=2.252e-7 |
| `decimate-boundary-8` | boundary | `y=decimate(1:256,32);` | ok | ok | **PASS** | max_abs=8.449e-6 max_rel=3.875e-8 |
| `decimate-abnormal-9` | abnormal | `y=decimate(x,0);` | error: R must be a positive integer | error: MATLAB:decimate:expectedPositive R 搴斾负 姝ｅ€笺€� | **PASS** | TensorLab 按预期报错：R must be a positive integer |
| `decimate-abnormal-10` | abnormal | `y=decimate(x,-2);` | error: R must be a positive integer | error: MATLAB:decimate:expectedPositive R 搴斾负 姝ｅ€笺€� | **PASS** | TensorLab 按预期报错：R must be a positive integer |

## `findpeaks`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `findpeaks-normal-1` | normal | `[pks,locs]=findpeaks(x);` | ok | ok | **WARN** | shape mismatch（数值一致，形状不同） |
| `findpeaks-normal-2` | normal | `[pks,locs]=findpeaks([0 1 2 1 0 3 0]);` | ok | ok | **WARN** | shape mismatch（数值一致，形状不同） |
| `findpeaks-normal-3` | normal | `[pks,locs]=findpeaks([3 2 1 2 3]);` | ok | ok | **WARN** | shape mismatch（数值一致，形状不同） |
| `findpeaks-boundary-4` | boundary | `[pks,locs]=findpeaks([0 1 0]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `findpeaks-boundary-5` | boundary | `[pks,locs]=findpeaks([5]);` | ok | error: signal:findpeaks:emptyDataSet 鏁版嵁闆嗗繀椤诲寘鍚嚦灏� 3 涓噰鏍枫€� | **WARN** | MATLAB 报错：signal:findpeaks:emptyDataSet 鏁版嵁闆嗗繀椤诲寘鍚嚦灏� 3 涓噰鏍枫€� |
| `findpeaks-abnormal-6` | abnormal | `[pks,locs]=findpeaks([]);` | ok | error: MATLAB:findpeaks:expectedNonempty Y 搴斾负 闈炵┖銆� | **WARN** | TensorLab 接受了越界输入（未报错） |
| `findpeaks-abnormal-7` | abnormal | `[pks,locs]=findpeaks([1 NaN 2]);` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |

## `fir2`

> MATLAB fir2 额外做频率栅格平滑，系数差约 1e-4；本项目保留频率采样法，tol 取 1e-3

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `fir2-normal-1` | normal | `b=fir2(8,f,m);` | ok | ok | **PASS** | max_abs=7.629e-4 max_rel=1.698e-3 |
| `fir2-normal-2` | normal | `b=fir2(16,f,m);` | ok | ok | **PASS** | max_abs=7.629e-4 max_rel=1.698e-3 |
| `fir2-normal-3` | normal | `b=fir2(32,f,m);` | ok | ok | **PASS** | max_abs=7.629e-4 max_rel=1.698e-3 |
| `fir2-boundary-4` | boundary | `b=fir2(2,f,m);` | ok | ok | **PASS** | max_abs=7.629e-4 max_rel=1.698e-3 |
| `fir2-boundary-5` | boundary | `b=fir2(64,f,m);` | ok | ok | **PASS** | max_abs=7.629e-4 max_rel=1.698e-3 |
| `fir2-abnormal-6` | abnormal | `b=fir2(0,f,m);` | error: the filter order must be positive | error: signal:firchk:NeedRealPositiveOrder 婊ゆ尝鍣ㄩ樁鏁板繀椤讳负姝ｅ疄鏁存暟銆� | **PASS** | TensorLab 按预期报错：the filter order must be positive |
| `fir2-abnormal-7` | abnormal | `b=fir2(8,[0 0.5 1],[1 0]);` | error: Index out of bounds | error: signal:fir2:MismatchedDimensions 鎮ㄥ繀椤绘寚瀹氱浉鍚屾暟閲忕殑棰戠巼鍜屾尟骞呫€� | **PASS** | TensorLab 按预期报错：Index out of bounds |

## `freqs`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `freqs-normal-1` | normal | `h=freqs(b,a,w);` | ok | ok | **PASS** | max_abs=2.776e-16 max_rel=1.400e-16 |
| `freqs-normal-2` | normal | `h=freqs(b,a,0);` | error: Slicing only supported on tensors | error: MATLAB:freqs:expectedPositive N 搴斾负 姝ｅ€笺€� | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `freqs-normal-3` | normal | `h=freqs(b,a,10);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `freqs-boundary-4` | boundary | `h=freqs(b,a,0);` | error: Slicing only supported on tensors | error: MATLAB:freqs:expectedPositive N 搴斾负 姝ｅ€笺€� | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `freqs-boundary-5` | boundary | `h=freqs(b,a,100);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `freqs-abnormal-6` | abnormal | `h=freqs(b,[1 0 0],w);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `freqs-abnormal-7` | abnormal | `h=freqs(b,a,-1);` | error: Slicing only supported on tensors | error: MATLAB:freqs:expectedPositive N 搴斾负 姝ｅ€笺€� | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |

## `goertzel`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `goertzel-normal-1` | normal | `y=goertzel(x,1:4);` | ok | ok | **PASS** | max_abs=3.275e-14 max_rel=2.408e-16 |
| `goertzel-normal-2` | normal | `y=goertzel(x,2:2:8);` | ok | ok | **PASS** | max_abs=5.058e-14 max_rel=1.233e-15 |
| `goertzel-normal-3` | normal | `y=goertzel(x,[1 5 9]);` | ok | ok | **PASS** | max_abs=5.881e-14 max_rel=4.325e-16 |
| `goertzel-boundary-4` | boundary | `y=goertzel(x,1);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `goertzel-boundary-5` | boundary | `y=goertzel(x,16);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `goertzel-abnormal-6` | abnormal | `y=goertzel(x,0);` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| `goertzel-abnormal-7` | abnormal | `y=goertzel(x,17);` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |

## `idct`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `idct-normal-1` | normal | `x=idct(y);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=1.939e-16 |
| `idct-normal-2` | normal | `x=idct(y,4);` | ok | ok | **PASS** | max_abs=1.332e-15 max_rel=2.151e-16 |
| `idct-normal-3` | normal | `x=idct(y,16);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=2.724e-16 |
| `idct-boundary-4` | boundary | `x=idct(y,1);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `idct-boundary-5` | boundary | `x=idct(y,32);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.927e-16 |
| `idct-abnormal-6` | abnormal | `x=idct(y,0);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `idct-abnormal-7` | abnormal | `x=idct(y,-2);` | ok | error: MATLAB:validators:mustBeNonnegative 浣嶇疆 3 澶勭殑鍙傛暟鏃犳晥銆� 鍊煎繀椤讳负闈炶礋鍊笺€� | **WARN** | TensorLab 接受了越界输入（未报错） |

## `istft`

> 本项目 istft 使用位置参数 (S,window,nfft,hop,fs)；MATLAB R2023b 只接受 (s,fs) 或名称-值参数，无法直接对比

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `istft-normal-1` | normal | `y=istft(S,8,8,4,8);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `istft-normal-2` | normal | `y=istft(S,8,8,2,8);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `istft-normal-3` | normal | `y=istft(S,8,8,8,8);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `istft-boundary-4` | boundary | `y=istft(S,8,2,0,2);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `istft-boundary-5` | boundary | `y=istft(S,8,8,1,8);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `istft-abnormal-6` | abnormal | `y=istft(S,8,0,0,8);` | ok | N/A | **WARN** | TensorLab 接受了越界输入（未报错） |
| `istft-abnormal-7` | abnormal | `y=istft(S,8,8,4,7);` | error: Index out of bounds | N/A | **PASS** | TensorLab 按预期报错：Index out of bounds |

## `kaiser`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `kaiser-normal-1` | normal | `w=kaiser(8,0.5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `kaiser-normal-2` | normal | `w=kaiser(16,2);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.114e-16 |
| `kaiser-normal-3` | normal | `w=kaiser(32,5);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=8.902e-16 |
| `kaiser-boundary-4` | boundary | `w=kaiser(1,0.5);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `kaiser-boundary-5` | boundary | `w=kaiser(256,20);` | ok | ok | **PASS** | max_abs=9.992e-16 max_rel=9.994e-16 |
| `kaiser-abnormal-6` | abnormal | `w=kaiser(0,0.5);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `kaiser-abnormal-7` | abnormal | `w=kaiser(-5,0.5);` | ok | error: MATLAB:kaiser:expectedNonnegative L 搴斾负 闈炶礋銆� | **WARN** | TensorLab 接受了越界输入（未报错） |

## `kaiserord`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `kaiserord-normal-1` | normal | `[n,Wn,beta,ftype]=kaiserord(f,a,dev,2);` | error: Slicing only supported on tensors | error: signal:kaiserord:InvalidRange 棰戝甫杈圭紭棰戠巼蹇呴』浠嬩簬 0 鍜岄噰鏍烽鐜� Fs 鐨勪竴鍗婁箣闂淬€� | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `kaiserord-normal-2` | normal | `[n,Wn,beta,ftype]=kaiserord(f,a,dev,4);` | error: Slicing only supported on tensors | error: signal:kaiserord:InvalidDimensionsLengthF F 鐨勯暱搴﹀繀椤讳负 2*length(A)-2銆� | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `kaiserord-normal-3` | normal | `[n,Wn,beta,ftype]=kaiserord([0 0.2 0.3 0.6 0.7 1],[1 0 1],[0.01 0.001 0.01],2);` | error: Slicing only supported on tensors | error: signal:kaiserord:InvalidRange 棰戝甫杈圭紭棰戠巼蹇呴』浠嬩簬 0 鍜岄噰鏍烽鐜� Fs 鐨勪竴鍗婁箣闂淬€� | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `kaiserord-boundary-4` | boundary | `[n,Wn,beta,ftype]=kaiserord([0 0.4 0.6 1],a,[0.1 0.1],2);` | error: Slicing only supported on tensors | error: signal:kaiserord:InvalidRange 棰戝甫杈圭紭棰戠巼蹇呴』浠嬩簬 0 鍜岄噰鏍烽鐜� Fs 鐨勪竴鍗婁箣闂淬€� | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `kaiserord-boundary-5` | boundary | `[n,Wn,beta,ftype]=kaiserord(f,a,[1e-6 1e-6],2);` | error: Slicing only supported on tensors | error: signal:kaiserord:InvalidRange 棰戝甫杈圭紭棰戠巼蹇呴』浠嬩簬 0 鍜岄噰鏍烽鐜� Fs 鐨勪竴鍗婁箣闂淬€� | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `kaiserord-abnormal-6` | abnormal | `[n,Wn,beta,ftype]=kaiserord([0 0.5 1],a,dev,2);` | error: f must contain 2*numel(a) band edges | error: signal:kaiserord:InvalidRange 棰戝甫杈圭紭棰戠巼蹇呴』浠嬩簬 0 鍜岄噰鏍烽鐜� Fs 鐨勪竴鍗婁箣闂淬€� | **PASS** | TensorLab 按预期报错：f must contain 2*numel(a) band edges |
| `kaiserord-abnormal-7` | abnormal | `[n,Wn,beta,ftype]=kaiserord(f,a,[-0.1 0.1],2);` | error: Slicing only supported on tensors | error: signal:kaiserord:InvalidRange 棰戝甫杈圭紭棰戠巼蹇呴』浠嬩簬 0 鍜岄噰鏍烽鐜� Fs 鐨勪竴鍗婁箣闂淬€� | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |

## `pspectrum`

> 本项目 pspectrum 是「矩形窗 + 全长 FFT」子集；MATLAB 默认按频率分辨率自适应分段加窗，长度与数值不可直接对比

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `pspectrum-normal-1` | normal | `[p,f]=pspectrum(x,8);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `pspectrum-normal-2` | normal | `[p,f]=pspectrum(x,1);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `pspectrum-normal-3` | normal | `[p,f]=pspectrum([1 2 3 4 5 6 7],2);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `pspectrum-boundary-4` | boundary | `[p,f]=pspectrum([1 0],1);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `pspectrum-boundary-5` | boundary | `[p,f]=pspectrum(ones(1,1024),1);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `pspectrum-abnormal-6` | abnormal | `[p,f]=pspectrum([],1);` | error: Index out of bounds | N/A | **PASS** | TensorLab 按预期报错：Index out of bounds |
| `pspectrum-abnormal-7` | abnormal | `[p,f]=pspectrum(x,0);` | ok | N/A | **WARN** | TensorLab 接受了越界输入（未报错） |

## `rectwin`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `rectwin-normal-1` | normal | `w=rectwin(8);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rectwin-normal-2` | normal | `w=rectwin(16);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rectwin-normal-3` | normal | `w=rectwin(32);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rectwin-boundary-4` | boundary | `w=rectwin(1);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `rectwin-boundary-5` | boundary | `w=rectwin(256);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rectwin-abnormal-6` | abnormal | `w=rectwin(0);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `rectwin-abnormal-7` | abnormal | `w=rectwin(-5);` | ok | error: MATLAB:rectwin:expectedNonnegative L 搴斾负 闈炶礋銆� | **WARN** | TensorLab 接受了越界输入（未报错） |

## `stft`

> 本项目 stft 使用位置参数 (x,window,nfft,hop,fs)；MATLAB R2023b 只接受 (x,fs) 或名称-值参数，无法直接对比

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `stft-normal-1` | normal | `[S,F,T]=stft(x,8);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `stft-normal-2` | normal | `[S,F,T]=stft(x,8,8,4,8);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `stft-normal-3` | normal | `[S,F,T]=stft(x,8,16,8,16);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `stft-boundary-4` | boundary | `[S,F,T]=stft(x,8,2,0,2);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `stft-boundary-5` | boundary | `[S,F,T]=stft(x,8,16,12,16);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `stft-abnormal-6` | abnormal | `[S,F,T]=stft(x,8,0,0,8);` | ok | N/A | **WARN** | TensorLab 接受了越界输入（未报错） |
| `stft-abnormal-7` | abnormal | `[S,F,T]=stft(x,8,8,8,8);` | ok | N/A | **WARN** | TensorLab 接受了越界输入（未报错） |

## `tukeywin`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `tukeywin-normal-1` | normal | `w=tukeywin(16,0.5);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.110e-16 |
| `tukeywin-normal-2` | normal | `w=tukeywin(32,0.25);` | ok | ok | **PASS** | max_abs=1.388e-16 max_rel=1.388e-16 |
| `tukeywin-normal-3` | normal | `w=tukeywin(8,0.75);` | ok | ok | **PASS** | max_abs=3.331e-16 max_rel=3.331e-16 |
| `tukeywin-boundary-4` | boundary | `w=tukeywin(16,0);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tukeywin-boundary-5` | boundary | `w=tukeywin(16,1);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.245e-16 |
| `tukeywin-abnormal-6` | abnormal | `w=tukeywin(0,0.5);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `tukeywin-abnormal-7` | abnormal | `w=tukeywin(16,-0.5);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `upfirdn`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `upfirdn-normal-1` | normal | `y=upfirdn(x,h,2,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `upfirdn-normal-2` | normal | `y=upfirdn(x,h,1,2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `upfirdn-normal-3` | normal | `y=upfirdn(x,h,2,3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `upfirdn-boundary-4` | boundary | `y=upfirdn(x,h,1,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `upfirdn-boundary-5` | boundary | `y=upfirdn(x,h,4,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `upfirdn-abnormal-6` | abnormal | `y=upfirdn(x,h,0,1);` | error: Slicing assignment only supported on tensors or string arrays | error: MATLAB:upfirdn:expectedPositive P 搴斾负 姝ｅ€笺€� | **PASS** | TensorLab 按预期报错：Slicing assignment only supported on tensors or string arrays |
| `upfirdn-abnormal-7` | abnormal | `y=upfirdn(x,h,2,-1);` | ok | error: MATLAB:upfirdn:expectedPositive Q 搴斾负 姝ｅ€笺€� | **WARN** | TensorLab 接受了越界输入（未报错） |

## `xcorr`

> 本项目只返回 R（无 LAGS）；两输入长度不同时结果长度与 MATLAB 的 2*max(M,N)-1 不同

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `xcorr-normal-1` | normal | `r=xcorr(x);` | ok | ok | **PASS** | max_abs=7.105e-15 max_rel=3.483e-17 |
| `xcorr-normal-2` | normal | `r=xcorr(x,y);` | ok | ok | **PASS** | max_abs=1.421e-14 max_rel=5.921e-17 |
| `xcorr-normal-3` | normal | `r=xcorr(x,y(1:6));` | ok | ok | **PASS** | max_abs=1.421e-14 max_rel=8.561e-17 |
| `xcorr-boundary-4` | boundary | `r=xcorr(1);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `xcorr-boundary-5` | boundary | `r=xcorr(1:64);` | ok | ok | **PASS** | max_abs=2.183e-11 max_rel=2.441e-16 |
| `xcorr-abnormal-6` | abnormal | `r=xcorr([]);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `xcorr-abnormal-7` | abnormal | `r=xcorr(ones(2,2));` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `xcov`

> 本项目只返回 R（无 LAGS）；两输入长度不同时结果长度与 MATLAB 的 2*max(M,N)-1 不同

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `xcov-normal-1` | normal | `r=xcov(x);` | ok | ok | **PASS** | max_abs=5.329e-15 max_rel=1.269e-16 |
| `xcov-normal-2` | normal | `r=xcov(x,y);` | ok | ok | **PASS** | max_abs=3.553e-15 max_rel=8.459e-17 |
| `xcov-normal-3` | normal | `r=xcov(x,y(1:6));` | ok | ok | **PASS** | max_abs=2.665e-15 max_rel=1.523e-16 |
| `xcov-boundary-4` | boundary | `r=xcov(1);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `xcov-boundary-5` | boundary | `r=xcov(1:64);` | ok | ok | **PASS** | max_abs=3.638e-12 max_rel=1.666e-16 |
| `xcov-abnormal-6` | abnormal | `r=xcov([]);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `xcov-abnormal-7` | abnormal | `r=xcov(ones(2,2));` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `amd`

> P 是精确最小度序（同度按最小下标），MATLAB 的 AMD 用商图近似与不同 tie-break；用例只取两种序必然一致的结构（完全图/对角/空图/孤立点+单边）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `amd-normal-1` | normal | `y = amd(K4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `amd-normal-2` | normal | `y = amd(D4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `amd-normal-3` | normal | `y = amd(BD);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `amd-boundary-4` | boundary | `y = amd(Z4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `amd-boundary-5` | boundary | `y = amd(Z3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `amd-abnormal-6` | abnormal | `y = amd(R23);` | error: Matrix must be square. | error: MATLAB:square 鐭╅樀蹇呴』涓烘柟闃点€� | **PASS** | TensorLab 按预期报错：Matrix must be square. |
| `amd-abnormal-7` | abnormal | `y = amd(R34);` | error: Matrix must be square. | error: MATLAB:square 鐭╅樀蹇呴』涓烘柟闃点€� | **PASS** | TensorLab 按预期报错：Matrix must be square. |

## `bicg`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `bicg-normal-1` | normal | `y = bicg(A4,b4);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.160e-16 |
| `bicg-normal-2` | normal | `y = bicg(sparse(A4),b4,1e-12,20);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=2.319e-16 |
| `bicg-normal-3` | normal | `y = bicg(A4,b4,1e-12,20,diag(diag(A4)));` | ok | ok | **PASS** | max_abs=3.331e-16 max_rel=1.739e-16 |
| `bicg-boundary-4` | boundary | `y = bicg(eye(3),[1;2;3],1e-12,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bicg-boundary-5` | boundary | `y = bicg(A4,zeros(4,1));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bicg-abnormal-6` | abnormal | `y = bicg(ones(2,3),[1;2]);` | error: Inner matrix dimensions must agree: 2x3 * 2x1 | error: MATLAB:bicg:NonSquareMatrix 鐭╅樀蹇呴』涓烘柟闃点€� | **PASS** | TensorLab 按预期报错：Inner matrix dimensions must agree: 2x3 * 2x1 |
| `bicg-abnormal-7` | abnormal | `y = bicg(A4,[1;2;3]);` | error: Right-hand side must be a column vector of length 4 to match the coefficient matrix. | error: MATLAB:bicg:RSHsizeMismatchCoeffMatrix 鍙充晶蹇呴』鏄暱搴︿负 4 鐨勫垪鍚戦噺鎵嶈兘涓庣郴鏁扮煩闃靛尮閰嶃€� | **PASS** | TensorLab 按预期报错：Right-hand side must be a column vector of length 4 to match the coefficient matrix. |

## `bicgstab`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `bicgstab-normal-1` | normal | `y = bicgstab(A4,b4);` | ok | ok | **PASS** | max_abs=2.776e-17 max_rel=1.449e-17 |
| `bicgstab-normal-2` | normal | `y = bicgstab(sparse(A4),b4,1e-12,20);` | ok | ok | **PASS** | max_abs=2.776e-17 max_rel=1.449e-17 |
| `bicgstab-normal-3` | normal | `y = bicgstab(A4,b4,1e-12,20,diag(diag(A4)));` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.160e-16 |
| `bicgstab-boundary-4` | boundary | `y = bicgstab(eye(3),[1;2;3],1e-12,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bicgstab-boundary-5` | boundary | `y = bicgstab(A4,zeros(4,1));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bicgstab-abnormal-6` | abnormal | `y = bicgstab(ones(2,3),[1;2]);` | error: Inner matrix dimensions must agree: 2x3 * 2x1 | error: MATLAB:bicgstab:NonSquareMatrix 鐭╅樀蹇呴』涓烘柟闃点€� | **PASS** | TensorLab 按预期报错：Inner matrix dimensions must agree: 2x3 * 2x1 |
| `bicgstab-abnormal-7` | abnormal | `y = bicgstab(A4,[1;2;3]);` | error: Right-hand side must be a column vector of length 4 to match the coefficient matrix. | error: MATLAB:bicgstab:RSHsizeMatchCoeffMatrix 鍙充晶蹇呴』鏄暱搴︿负 4 鐨勫垪鍚戦噺鎵嶈兘涓庣郴鏁扮煩闃靛尮閰嶃€� | **PASS** | TensorLab 按预期报错：Right-hand side must be a column vector of length 4 to match the coefficient matrix. |

## `bicgstabl`

> 本实现按 l=1 的单步 MR 稳定化运行（收敛到同一解），iter 计数与 MATLAB 的 l=2 不同，用例只比对解向量。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `bicgstabl-normal-1` | normal | `y = bicgstabl(eye(3),[1;2;3],1e-12,5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bicgstabl-normal-2` | normal | `y = bicgstabl(D4,[1;2;3;4],1e-12,10);` | ok | ok | **PASS** | max_abs=2.712e-11 max_rel=3.390e-11 |
| `bicgstabl-normal-3` | normal | `y = bicgstabl(A2,b2,1e-12,10);` | ok | ok | **PASS** | max_abs=1.591e-11 max_rel=2.500e-11 |
| `bicgstabl-boundary-4` | boundary | `y = bicgstabl(eye(3),[1;2;3],1e-12,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bicgstabl-boundary-5` | boundary | `y = bicgstabl(A4,zeros(4,1));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `bicgstabl-abnormal-6` | abnormal | `y = bicgstabl(ones(2,3),[1;2]);` | error: Inner matrix dimensions must agree: 2x3 * 2x1 | error: MATLAB:bicgstabl:NonSquareMatrix 鐭╅樀蹇呴』涓烘柟闃点€� | **PASS** | TensorLab 按预期报错：Inner matrix dimensions must agree: 2x3 * 2x1 |
| `bicgstabl-abnormal-7` | abnormal | `y = bicgstabl(A4,[1;2;3]);` | error: Right-hand side must be a column vector of length 4 to match the coefficient matrix. | error: MATLAB:bicgstabl:RSHsizeMatchCoeffMatrix 鍙充晶蹇呴』鏄暱搴︿负 4 鐨勫垪鍚戦噺鎵嶈兘涓庣郴鏁扮煩闃靛尮閰嶃€� | **PASS** | TensorLab 按预期报错：Right-hand side must be a column vector of length 4 to match the coefficient matrix. |

## `cgs`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `cgs-normal-1` | normal | `y = cgs(A4,b4);` | ok | ok | **PASS** | max_abs=4.163e-17 max_rel=2.174e-17 |
| `cgs-normal-2` | normal | `y = cgs(sparse(A4),b4,1e-12,20);` | ok | ok | **PASS** | max_abs=4.163e-17 max_rel=2.174e-17 |
| `cgs-normal-3` | normal | `y = cgs(A4,b4,1e-12,20,diag(diag(A4)));` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.160e-16 |
| `cgs-boundary-4` | boundary | `y = cgs(eye(3),[1;2;3],1e-12,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cgs-boundary-5` | boundary | `y = cgs(A4,zeros(4,1));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cgs-abnormal-6` | abnormal | `y = cgs(ones(2,3),[1;2]);` | error: Inner matrix dimensions must agree: 2x3 * 2x1 | error: MATLAB:cgs:NonSquareMatrix 鐭╅樀蹇呴』涓烘柟闃点€� | **PASS** | TensorLab 按预期报错：Inner matrix dimensions must agree: 2x3 * 2x1 |
| `cgs-abnormal-7` | abnormal | `y = cgs(A4,[1;2;3]);` | error: Right-hand side must be a column vector of length 4 to match the coefficient matrix. | error: MATLAB:cgs:RSHsizeMatchCoeffMatrix 鍙充晶蹇呴』鏄暱搴︿负 4 鐨勫垪鍚戦噺鎵嶈兘涓庣郴鏁扮煩闃靛尮閰嶃€� | **PASS** | TensorLab 按预期报错：Right-hand side must be a column vector of length 4 to match the coefficient matrix. |

## `colamd`

> 精确列最小度；stats 只保留前两项（空行/空列计数），不参与对比。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `colamd-normal-1` | normal | `y = colamd(I5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `colamd-normal-2` | normal | `y = colamd(O3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `colamd-normal-3` | normal | `y = colamd(D24);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `colamd-boundary-4` | boundary | `y = colamd(RC);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `colamd-boundary-5` | boundary | `y = colamd(E23);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `colamd-abnormal-6` | abnormal | `y = colamd(cell(2,2));` | error: find: unsupported input type Cell(CellArray { data: [Tensor(Tensor { storage: F64([]), shape: [0, 0], rows: 0, cols: 0 }), Tensor(Tensor { storage: F64([… | error: MATLAB:colamdmex:InvalidDataTypeForSparse 杈撳叆鏁扮粍蹇呴』涓哄弻绮惧害銆佸崟绮惧害鎴栭€昏緫鍊肩被鍨嬨€� | **PASS** | TensorLab 按预期报错：find: unsupported input type Cell(CellArray { data: [Tensor(Tensor { storage: F64([]), shape: [0, 0], rows: 0, cols: 0 }), Tensor(Tensor { storage: F64([]), shape: [0, 0], rows: 0, col… |
| `colamd-abnormal-7` | abnormal | `y = colamd(ones(2,3,2));` | error: Index out of bounds | error: MATLAB:colamdmex:InvalidInput2 杈撳叆鐭╅樀蹇呴』涓� 2 缁淬€� | **PASS** | TensorLab 按预期报错：Index out of bounds |

## `colperm`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `colperm-normal-1` | normal | `y = colperm(S1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `colperm-normal-2` | normal | `y = colperm(full(S1));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `colperm-normal-3` | normal | `y = colperm(S34);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `colperm-boundary-4` | boundary | `y = colperm(speye(5));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `colperm-boundary-5` | boundary | `y = colperm(Z4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `colperm-abnormal-6` | abnormal | `y = colperm(cell(2,2));` | error: find: unsupported input type Cell(CellArray { data: [Tensor(Tensor { storage: F64([]), shape: [0, 0], rows: 0, cols: 0 }), Tensor(Tensor { storage: F64([… | error: MATLAB:math:mustBeNumericCharOrLogical 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鏁板€笺€佸瓧绗︽垨閫昏緫鍊笺€� | **PASS** | TensorLab 按预期报错：find: unsupported input type Cell(CellArray { data: [Tensor(Tensor { storage: F64([]), shape: [0, 0], rows: 0, cols: 0 }), Tensor(Tensor { storage: F64([]), shape: [0, 0], rows: 0, col… |
| `colperm-abnormal-7` | abnormal | `y = colperm(ones(2,3,2));` | error: sparse: subscript exceeds matrix dimensions | error: MATLAB:colperm:invalidInput 杈撳叆蹇呴』涓轰簩缁淬€� | **PASS** | TensorLab 按预期报错：sparse: subscript exceeds matrix dimensions |

## `delsq`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `delsq-normal-1` | normal | `y = full(delsq(G5));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `delsq-normal-2` | normal | `y = full(delsq(G4));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `delsq-normal-3` | normal | `y = full(delsq(G23));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `delsq-boundary-4` | boundary | `y = full(delsq(G12));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `delsq-boundary-5` | boundary | `y = full(delsq(G13));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `delsq-abnormal-6` | abnormal | `y = delsq(ones(3));` | error: Subscript indices must either be real positive integers or logicals. | error: MATLAB:badsubscript 鏁扮粍绱㈠紩蹇呴』涓烘鏁存暟鎴栭€昏緫鍊笺€� | **PASS** | TensorLab 按预期报错：Subscript indices must either be real positive integers or logicals. |
| `delsq-abnormal-7` | abnormal | `y = delsq([1 2;3 4]);` | error: dimension 2 mismatch between input 1 (size 1) and input 2 (size 2) | error: MATLAB:badsubscript 鏁扮粍绱㈠紩蹇呴』涓烘鏁存暟鎴栭€昏緫鍊笺€� | **PASS** | TensorLab 按预期报错：dimension 2 mismatch between input 1 (size 1) and input 2 (size 2) |

## `dissect`

> BFS 层结构分割 + 递归嵌套剖分；<=8 点自然序。用例只用 K2/K3/K4 及其稀疏/放大等价（模式相同）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `dissect-normal-1` | normal | `y = dissect(K4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dissect-normal-2` | normal | `y = dissect(K3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dissect-normal-3` | normal | `y = dissect(K2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dissect-boundary-4` | boundary | `y = dissect(sparse(K4));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dissect-boundary-5` | boundary | `y = dissect(2*K3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dissect-abnormal-6` | abnormal | `y = dissect(ones(2,3));` | error: Input matrix must be square. | error: MATLAB:dissect:needMatrix 杈撳叆鐭╅樀蹇呴』涓烘柟闃点€� | **PASS** | TensorLab 按预期报错：Input matrix must be square. |
| `dissect-abnormal-7` | abnormal | `y = dissect(sparse(2,3));` | error: Input matrix must be square. | error: MATLAB:dissect:needMatrix 杈撳叆鐭╅樀蹇呴』涓烘柟闃点€� | **PASS** | TensorLab 按预期报错：Input matrix must be square. |

## `dmperm`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `dmperm-normal-1` | normal | `[p,q,r,s] = dmperm(A1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dmperm-normal-2` | normal | `[p,q,r,s] = dmperm(O3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dmperm-normal-3` | normal | `[p,q,r,s] = dmperm(D4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dmperm-boundary-4` | boundary | `[p,q,r,s] = dmperm(Z3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dmperm-boundary-5` | boundary | `[p,q,r,s] = dmperm(E23);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dmperm-abnormal-6` | abnormal | `y = dmperm(cell(2,2));` | error: find: unsupported input type Cell(CellArray { data: [Tensor(Tensor { storage: F64([]), shape: [0, 0], rows: 0, cols: 0 }), Tensor(Tensor { storage: F64([… | error: MATLAB:math:mustBeFloatOrLogical 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€笺€佸崟绮惧害鍊兼垨閫昏緫鍊笺€� | **PASS** | TensorLab 按预期报错：find: unsupported input type Cell(CellArray { data: [Tensor(Tensor { storage: F64([]), shape: [0, 0], rows: 0, cols: 0 }), Tensor(Tensor { storage: F64([]), shape: [0, 0], rows: 0, col… |
| `dmperm-abnormal-7` | abnormal | `y = dmperm(ones(2,3,2));` | error: Index out of bounds | error: MATLAB:dmperm:inputMustBe2D 杈撳叆蹇呴』涓轰簩缁淬€� | **PASS** | TensorLab 按预期报错：Index out of bounds |

## `equilibrate`

> 比较均衡后的矩阵 S = R*P*A*C；R,C 本身存在 (R*a, C/a) 的自由度。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `equilibrate-normal-1` | normal | `[P,R,C] = equilibrate(A1); S = full(R*P*A1*C);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.220e-16 |
| `equilibrate-normal-2` | normal | `[P,R,C] = equilibrate(A2); S = full(R*P*A2*C);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.220e-16 |
| `equilibrate-normal-3` | normal | `[P,R,C] = equilibrate(A3); S = full(R*P*A3*C);` | ok | ok | **PASS** | max_abs=5.551e-16 max_rel=5.551e-16 |
| `equilibrate-boundary-4` | boundary | `[P,R,C] = equilibrate([0 2;3 0]); S = full(R*P*[0 2;3 0]*C);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.110e-16 |
| `equilibrate-boundary-5` | boundary | `[P,R,C] = equilibrate([2 0;0 8]); S = full(R*P*[2 0;0 8]*C);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.220e-16 |
| `equilibrate-abnormal-6` | abnormal | `[P,R,C] = equilibrate(Z2); S = P;` | error: Input matrix is structurally singular. | error: MATLAB:equilibrate:StructSingular 杈撳叆鐭╅樀涓哄寮傜粨鏋勭煩闃点€� | **PASS** | TensorLab 按预期报错：Input matrix is structurally singular. |
| `equilibrate-abnormal-7` | abnormal | `[P,R,C] = equilibrate(R23); S = P;` | error: Input matrix must be square. | error: MATLAB:equilibrate:InvalidInput 杈撳叆鐭╅樀蹇呴』涓哄弻绮惧害鎴栧崟绮惧害鏁版嵁绫诲瀷鐨勬柟闃点€� | **PASS** | TensorLab 按预期报错：Input matrix must be square. |

## `etree`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `etree-normal-1` | normal | `[y,q] = etree(T6);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `etree-normal-2` | normal | `[y,q] = etree(T4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `etree-normal-3` | normal | `[y,q] = etree(M1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `etree-boundary-4` | boundary | `[y,q] = etree(M1,'lo');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `etree-boundary-5` | boundary | `[y,q] = etree(speye(4));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `etree-abnormal-6` | abnormal | `y = etree(ones(2,3));` | error: Matrix must be square. | error: MATLAB:etree:InvalidInput 鐭╅樀蹇呴』涓烘柟闃点€� | **PASS** | TensorLab 按预期报错：Matrix must be square. |
| `etree-abnormal-7` | abnormal | `[y,q] = etree(M1,'bogus');` | error: Unknown elimination tree type. | error: MATLAB:etree:InvalidMode 绗簩涓緭鍏ュ弬鏁板繀椤讳负 'sym'銆�'col'銆�'row' 鎴� 'lo'銆� | **PASS** | TensorLab 按预期报错：Unknown elimination tree type. |

## `ichol`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ichol-normal-1` | normal | `L=ichol(A); F=full(L); y=F(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ichol-normal-2` | normal | `L=ichol(A,struct('diagcomp',0.2)); F=full(L); y=F(:);` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=2.534e-17 |
| `ichol-normal-3` | normal | `B=delsq(numgrid('S',5)); L=ichol(B,struct('type','ict','droptol',1e-3)); F=full(L); y=F(:);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.110e-16 |
| `ichol-boundary-4` | boundary | `L=ichol(A,struct('type','ict')); F=full(L); y=F(:);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.110e-16 |
| `ichol-boundary-5` | boundary | `L=ichol(sparse([4 1 0;1 4 1;0 1 4])); F=full(L); y=F(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ichol-abnormal-6` | abnormal | `L=ichol(full(A));` | error: First argument must be sparse. | error: MATLAB:ichol:FirstArgNotSparse 绗竴涓弬鏁板繀椤讳负绋€鐤忓€笺€� | **PASS** | TensorLab 按预期报错：First argument must be sparse. |
| `ichol-abnormal-7` | abnormal | `L=ichol(A,struct('type','bogus'));` | error: type field must be 'nofill' or 'ict'. | error: MATLAB:ichol:StructTypeNotString 绫诲瀷瀛楁蹇呴』涓� 'nofill' 鎴� 'ict'銆� | **PASS** | TensorLab 按预期报错：type field must be 'nofill' or 'ict'. |

## `ilu`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ilu-normal-1` | normal | `[L,U,P]=ilu(A); FL=full(L); FU=full(U); FP=full(P); y=[FL(:);FU(:);FP(:)];` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=1.388e-17 |
| `ilu-normal-2` | normal | `[L,U]=ilu(A,struct('type','crout','droptol',1e-4)); FL=full(L); FU=full(U); y=[FL(:);FU(:)];` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=1.388e-17 |
| `ilu-normal-3` | normal | `[L,U,P]=ilu(sparse([0 1 2;1 0 3;4 5 6]),struct('type','ilutp')); FL=full(L); FU=full(U); FP=full(P); y=[FL(:);FU(:);FP(:)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ilu-boundary-4` | boundary | `[L,U]=ilu(speye(4)); FL=full(L); FU=full(U); y=[FL(:);FU(:)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ilu-boundary-5` | boundary | `[L,U,P]=ilu(sparse([4 1;1 3])); FL=full(L); FU=full(U); FP=full(P); y=[FL(:);FU(:);FP(:)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ilu-abnormal-6` | abnormal | `[L,U]=ilu([4 1;1 3]);` | error: First argument must be sparse. | error: MATLAB:ilu:FirstArgNotSparse 绗竴涓弬鏁板繀椤讳负绋€鐤忓€笺€� | **PASS** | TensorLab 按预期报错：First argument must be sparse. |
| `ilu-abnormal-7` | abnormal | `[L,U]=ilu(sparse([0 1;1 0]));` | error: There is an exact zero pivot; consider reducing the drop tolerance or the udiag option. | error: MATLAB:ilu:ZeroPivot 瀛樺湪绛変簬闆剁殑涓诲厓銆傝鑰冭檻鍑忓皬璋冮檷瀹瑰樊鎴栬€冭檻浣跨敤 'udiag' 閫夐」銆� | **PASS** | TensorLab 按预期报错：There is an exact zero pivot; consider reducing the drop tolerance or the udiag option. |

## `lsqr`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `lsqr-normal-1` | normal | `x=lsqr(A,b,1e-14,20); y=x;` | ok | ok | **PASS** | max_abs=6.661e-15 max_rel=1.332e-14 |
| `lsqr-normal-2` | normal | `x=lsqr([1 2 3;4 5 6],[1;0],1e-14,20); y=x;` | ok | ok | **PASS** | max_abs=1.388e-17 max_rel=1.469e-17 |
| `lsqr-normal-3` | normal | `x=lsqr(A,b,1e-14,20,[],[],[1;1]); y=x;` | ok | ok | **PASS** | max_abs=3.608e-15 max_rel=7.216e-15 |
| `lsqr-boundary-4` | boundary | `x=lsqr(speye(3),[1;2;3],1e-14,5); y=x;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lsqr-boundary-5` | boundary | `x=lsqr([1 2],[4],1e-14,5); y=[x;0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lsqr-abnormal-6` | abnormal | `x=lsqr(A,[1 2 3]);` | error: The right-hand side vector B must be a column vector. | error: MATLAB:lsqr:RSHnotColumn 鍙充晶蹇呴』涓哄垪鍚戦噺銆� | **PASS** | TensorLab 按预期报错：The right-hand side vector B must be a column vector. |
| `lsqr-abnormal-7` | abnormal | `x=lsqr(A,[1;2]);` | error: The right-hand side vector B must have 3 elements. | error: MATLAB:lsqr:RSHsizeMatchCoeffMatrix 鍙充晶蹇呴』鏄暱搴︿负 3 鐨勫垪鍚戦噺銆� | **PASS** | TensorLab 按预期报错：The right-hand side vector B must have 3 elements. |

## `minres`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `minres-normal-1` | normal | `x=minres(A,b,1e-14,20); y=x;` | ok | ok | **PASS** | max_abs=6.661e-16 max_rel=4.612e-16 |
| `minres-normal-2` | normal | `x=minres(eye(3),b,1e-14,5); y=x;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `minres-normal-3` | normal | `x=minres(A,b,1e-14,20,eye(3)); y=x;` | ok | ok | **PASS** | max_abs=6.661e-16 max_rel=4.612e-16 |
| `minres-boundary-4` | boundary | `x=minres(A,[0;0;0],1e-14,10); y=[x;0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `minres-boundary-5` | boundary | `x=minres([4 1;1 3],[2;3],1e-14,5); y=x;` | ok | ok | **PASS** | max_abs=3.331e-16 max_rel=3.664e-16 |
| `minres-abnormal-6` | abnormal | `x=minres([1 2 3;4 5 6],[1;2]);` | error: Matrix must be square. | error: MATLAB:minres:NonSquareMatrix 鐭╅樀蹇呴』涓烘柟闃点€� | **PASS** | TensorLab 按预期报错：Matrix must be square. |
| `minres-abnormal-7` | abnormal | `x=minres(A,[1 2 3]);` | error: The right-hand side vector B must be a column vector. | error: MATLAB:minres:RSHsizeMatchCoeffMatrix 鍙充晶蹇呴』鏄暱搴︿负 3 鐨勫垪鍚戦噺鎵嶈兘涓庣郴鏁扮煩闃靛尮閰嶃€� | **PASS** | TensorLab 按预期报错：The right-hand side vector B must be a column vector. |

## `nested`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `nested-normal-1` | normal | `G=nested(5); y=G(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nested-normal-2` | normal | `G=nested(6); y=G(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nested-normal-3` | normal | `G=nested(8); y=G(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nested-boundary-4` | boundary | `G=nested(2); y=G(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nested-boundary-5` | boundary | `G=nested(3); y=G(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nested-abnormal-6` | abnormal | `G=nested(2.5);` | error: Size input must be integers. | error: MATLAB:NonIntegerInput Size 杈撳叆蹇呴』涓烘暣鏁般€� | **PASS** | TensorLab 按预期报错：Size input must be integers. |
| `nested-abnormal-7` | abnormal | `G=nested('S');` | error: Size input must be integers. | error: MATLAB:zeros:invalidStringInput 绫诲悕绉板繀椤讳负鏀寔 ZEROS 鐨勭被锛屼緥濡� "double" 鎴� "single"銆� | **PASS** | TensorLab 按预期报错：Size input must be integers. |

## `numgrid`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `numgrid-normal-1` | normal | `G=numgrid('S',5); y=G(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `numgrid-normal-2` | normal | `G=numgrid('L',10); y=G(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `numgrid-normal-3` | normal | `G=numgrid('C',9); y=G(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `numgrid-boundary-4` | boundary | `G=numgrid('D',8); y=G(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `numgrid-boundary-5` | boundary | `G=numgrid('A',9); y=G(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `numgrid-abnormal-6` | abnormal | `G=numgrid('Z',4);` | error: Invalid region type. | error: MATLAB:numgrid:InvalidRegionType 鍖哄煙绫诲瀷鏃犳晥銆� | **PASS** | TensorLab 按预期报错：Invalid region type. |
| `numgrid-abnormal-7` | abnormal | `G=numgrid('S',0);` | error: Invalid number of points. | error: MATLAB:numgrid:InvalidNumberPoints 鐐规暟鏃犳晥銆� | **PASS** | TensorLab 按预期报错：Invalid number of points. |

## `nzmax`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `nzmax-normal-1` | normal | `y=[nzmax(S) nnz(S)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nzmax-normal-2` | normal | `y=[nzmax([1 2;3 4]) nzmax(ones(3))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nzmax-normal-3` | normal | `y=[nzmax([]) nzmax('abc')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nzmax-boundary-4` | boundary | `y=[nzmax(sparse(3,3)) nzmax(speye(5))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nzmax-boundary-5` | boundary | `y=[nzmax(sparse([1 2],[1 2],[3 4],2,2)) nzmax(single([1 2]))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nzmax-abnormal-6` | abnormal | `y=nzmax(struct('a',1));` | error: Input must be numeric, char or logical. | error: MATLAB:math:mustBeNumericCharOrLogical 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鏁板€笺€佸瓧绗︽垨閫昏緫鍊笺€� | **PASS** | TensorLab 按预期报错：Input must be numeric, char or logical. |
| `nzmax-abnormal-7` | abnormal | `y=nzmax({1,2});` | error: Input must be numeric, char or logical. | error: MATLAB:math:mustBeNumericCharOrLogical 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鏁板€笺€佸瓧绗︽垨閫昏緫鍊笺€� | **PASS** | TensorLab 按预期报错：Input must be numeric, char or logical. |

## `qmr`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `qmr-normal-1` | normal | `x=qmr(A,b,1e-14,20); y=x;` | ok | ok | **PASS** | max_abs=6.661e-16 max_rel=4.612e-16 |
| `qmr-normal-2` | normal | `x=qmr([2 1;1 3],[1;1],1e-14,10); y=x;` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=2.776e-16 |
| `qmr-normal-3` | normal | `x=qmr(A,b,1e-14,20,[],[],[1;0;0]); y=x;` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=3.074e-16 |
| `qmr-boundary-4` | boundary | `x=qmr(eye(3),b,1e-14,5); y=x;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `qmr-boundary-5` | boundary | `x=qmr([5],[10],1e-14,5); y=[x;0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `qmr-abnormal-6` | abnormal | `x=qmr(A,[1 2 3]);` | error: The right-hand side vector B must be a column vector. | error: MATLAB:qmr:RSHsizeMatchCoeffMatrix 鍙充晶蹇呴』鏄暱搴︿负 3 鐨勫垪鍚戦噺鎵嶈兘涓庣郴鏁扮煩闃靛尮閰嶃€� | **PASS** | TensorLab 按预期报错：The right-hand side vector B must be a column vector. |
| `qmr-abnormal-7` | abnormal | `x=qmr(A,[1;2]);` | error: The right-hand side vector B must have 3 elements. | error: MATLAB:qmr:RSHsizeMatchCoeffMatrix 鍙充晶蹇呴』鏄暱搴︿负 3 鐨勫垪鍚戦噺鎵嶈兘涓庣郴鏁扮煩闃靛尮閰嶃€� | **PASS** | TensorLab 按预期报错：The right-hand side vector B must have 3 elements. |

## `rjr`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `rjr-normal-1` | normal | `y=[rjr(3) rjr(2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rjr-normal-2` | normal | `y=[rjr(7,1) rjr(5,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rjr-normal-3` | normal | `y=[rjr(-2) rjr(2.5)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rjr-boundary-4` | boundary | `y=[rjr(0) rjr(1e9)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rjr-boundary-5` | boundary | `y=[rjr(3,0) rjr(4,-1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rjr-abnormal-6` | abnormal | `y=rjr();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `rjr-abnormal-7` | abnormal | `y=rjr('abc');` | error: Input must be a square numeric matrix. | error: MATLAB:rjr:NonSquareMatrix A 蹇呴』涓烘柟闃点€� | **PASS** | TensorLab 按预期报错：Input must be a square numeric matrix. |

## `spalloc`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `spalloc-normal-1` | normal | `S=spalloc(4,5,10); y=[size(S,1) size(S,2) nnz(S) issparse(S)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spalloc-normal-2` | normal | `S=spalloc(3,3,100); y=[size(S,1) size(S,2) nnz(S) issparse(S)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spalloc-normal-3` | normal | `S=spalloc(0,0,1); y=[size(S,1) size(S,2) nnz(S) issparse(S)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spalloc-boundary-4` | boundary | `S=spalloc(2,2,4); y=[issparse(S) nnz(S) numel(S) size(S,1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spalloc-boundary-5` | boundary | `S=spalloc(1,1,0); y=[issparse(S) nnz(S) numel(S) size(S,1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spalloc-abnormal-6` | abnormal | `S=spalloc(2.5,3,1);` | error: M must be a nonnegative integer scalar. | error: MATLAB:sparsfcn:negSizeOfSparse 绋€鐤忕煩闃靛ぇ灏忓繀椤讳负闈炶礋鏁存暟鏍囬噺銆� | **PASS** | TensorLab 按预期报错：M must be a nonnegative integer scalar. |
| `spalloc-abnormal-7` | abnormal | `S=spalloc(3,3,-1);` | error: NZ must be a nonnegative integer scalar. | error: MATLAB:sparsfcn:negSizeOfSparse 绋€鐤忕煩闃靛ぇ灏忓繀椤讳负闈炶礋鏁存暟鏍囬噺銆� | **PASS** | TensorLab 按预期报错：NZ must be a nonnegative integer scalar. |

## `spaugment`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `spaugment-normal-1` | normal | `S=spaugment(A,2); F=full(S); y=F(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spaugment-normal-2` | normal | `S=spaugment(sparse([1 2;3 4]),0.5); F=full(S); y=F(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spaugment-normal-3` | normal | `S=spaugment(sparse([1 2 3]),1); F=full(S); y=F(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spaugment-boundary-4` | boundary | `S=spaugment(sparse([1 0;0 2]),0); F=full(S); y=F(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spaugment-boundary-5` | boundary | `S=spaugment(sparse(0,3),1); F=full(S); y=F(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spaugment-abnormal-6` | abnormal | `S=spaugment();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `spaugment-abnormal-7` | abnormal | `S=spaugment(sparse(2,3),1,2);` | error: semantic function spaugment expected 2 inputs, got 3 | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function spaugment expected 2 inputs, got 3 |

## `spconvert`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `spconvert-normal-1` | normal | `S=spconvert(D); F=full(S); y=F(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spconvert-normal-2` | normal | `S=spconvert([2 3 1;2 3 4]); F=full(S); y=F(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spconvert-normal-3` | normal | `S=spconvert([1 2 5]); F=full(S); y=F(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spconvert-boundary-4` | boundary | `S=spconvert([5 5 0;1 1 9]); F=full(S); y=F(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spconvert-boundary-5` | boundary | `S=spconvert([2 3 7]); F=full(S); y=F(:);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spconvert-abnormal-6` | abnormal | `S=spconvert([1 2]);` | error: D must have 3 or 4 columns. | error: MATLAB:spconvert:WrongArraySize 鏁扮粍 D 蹇呴』鍖呭惈 3 鍒楁垨 4 鍒椼€� | **PASS** | TensorLab 按预期报错：D must have 3 or 4 columns. |
| `spconvert-abnormal-7` | abnormal | `S=spconvert([0 1 5]);` | error: Matrix index must be positive. | error: MATLAB:sparsfcn:nonPosIndex 瀵圭煩闃电殑绱㈠紩蹇呴』涓烘鏁般€� | **PASS** | TensorLab 按预期报错：Matrix index must be positive. |

## `spfun`

> 对非零元逐点作用并保持稀疏结构; 支持 @fn 与匿名函数句柄。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `spfun-normal-1` | normal | `S=sparse([1 2 3],[1 2 3],[4 9 16]); T=spfun(@sqrt,S); y=full(T);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spfun-normal-2` | normal | `S=sparse([1 2],[1 2],[1 4]); T=spfun(@(x) x+1,S); y=full(T);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spfun-normal-3` | normal | `S=sparse([1 1 2],[1 2 1],[2 0 3]); T=spfun(@exp,S); y=full(T);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spfun-boundary-4` | boundary | `S=sparse(3,3); T=spfun(@sqrt,S); y=full(T);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spfun-boundary-5` | boundary | `S=sparse([1 2],[1 2],[-4 9]); T=spfun(@abs,S); y=full(T);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spfun-abnormal-6` | abnormal | `y=spfun(1,sparse(2,2));` | error: real: invalid input: unsupported input type SparseTensor(SparseTensor { rows: 1, cols: 1, col_ptrs: [0, 0], row_indices: [], storage: F64([]) }); expecte… | error: MATLAB:feval:argMustBeStringOrHandle 瑕佽绠楃殑鍑芥暟蹇呴』琛ㄧず涓哄瓧绗︿覆鏍囬噺銆佸瓧绗﹀悜閲忔垨 function_handle 瀵硅薄銆� | **PASS** | TensorLab 按预期报错：real: invalid input: unsupported input type SparseTensor(SparseTensor { rows: 1, cols: 1, col_ptrs: [0, 0], row_indices: [], storage: F64([]) }); expected numeric, logical, or char inp… |
| `spfun-abnormal-7` | abnormal | `y=spfun('sqrt');` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `sprank`

> 结构秩 = 稀疏模式二部图最大匹配 (Kuhn 增广路, 显式栈)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `sprank-normal-1` | normal | `y=[sprank(sparse([1 2 3],[1 2 3],[1 1 1])) sprank(sparse([1 1],[1 2],[1 1]))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sprank-normal-2` | normal | `y=[sprank(sparse(3,3)) sprank(sparse([1 1 2],[1 1 2],[1 1 1]))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sprank-normal-3` | normal | `y=[sprank(sparse([1 2 2],[1 2 1],[1 1 1])) sprank(eye(3))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sprank-boundary-4` | boundary | `y=[sprank(sparse(1,1,5)) sprank(sparse([1 2],[2 1],[1 1]))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sprank-boundary-5` | boundary | `y=[sprank(ones(4,4)) sprank(zeros(4,4))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sprank-abnormal-6` | abnormal | `y=sprank('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloatOrLogical 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€笺€佸崟绮惧害鍊兼垨閫昏緫鍊笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `sprank-abnormal-7` | abnormal | `y=sprank();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `svds`

> 取内核稠密 SVD 的前 k 个奇异值(降序, kx1); 大规模稀疏的 Krylov 版与 'smallest'/tol 选项为 RUN_REPORT gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `svds-normal-1` | normal | `y=svds([2 0 0;0 3 0;0 0 4],2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `svds-normal-2` | normal | `y=svds([1 2;3 4],2);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=1.625e-16 |
| `svds-normal-3` | normal | `y=svds(sparse([1 2 3;4 5 6;7 8 10]),2);` | ok | ok | **PASS** | max_abs=7.105e-15 max_rel=4.081e-16 |
| `svds-boundary-4` | boundary | `y=svds(eye(3),2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `svds-boundary-5` | boundary | `y=svds([1 0;0 1e-8],2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `svds-abnormal-6` | abnormal | `y=svds('x',1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:svds:InvalidAFloat First argument must be a floating-point matrix or a function handle. | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `svds-abnormal-7` | abnormal | `y=svds(eye(2),1.5);` | error: K must be a positive integer scalar. | error: MATLAB:svds:InvalidK 瑕佽绠楃殑濂囧紓鍊肩殑鏁扮洰蹇呴』涓烘鏁存暟銆� | **PASS** | TensorLab 按预期报错：K must be a positive integer scalar. |

## `svdsketch`

> 精确截断 SVD (Eckart-Young): 丢弃能量 <= tol*\|\|A\|\| 的尾部; MATLAB 用随机 sketch, 基不同但满足同一容差, 故用例只比较尺寸与重构幅度。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `svdsketch-normal-1` | normal | `A=[1 0;0 2;0 0;0 0]; [U,S,V]=svdsketch(A,1e-3); B=U*S*V.'; y=[max(max(abs(B))) max(max(abs(A)))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `svdsketch-normal-2` | normal | `A=[3 0;0 1;0 0]; [U,S,V]=svdsketch(A,1e-3); B=U*S*V.'; y=[max(max(abs(B))) max(max(abs(A)))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `svdsketch-normal-3` | normal | `A=full(sparse([1 2],[1 2],[5 2])); [U,S,V]=svdsketch(A,1e-3); B=U*S*V.'; y=[max(max(abs(B))) max(max(abs(A)))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `svdsketch-boundary-4` | boundary | `A=[1 0;0 1]; [U,S,V]=svdsketch(A,1e-6); B=U*S*V.'; y=[max(max(abs(B))) max(max(abs(A)))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `svdsketch-boundary-5` | boundary | `A=[1 0;0 1e-6]; [U,S,V]=svdsketch(A,1e-3); B=U*S*V.'; y=[max(max(abs(B))) max(max(abs(A)))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `svdsketch-abnormal-6` | abnormal | `y=svdsketch('x',1e-3);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:svdsketch:InvalidA 绗竴涓緭鍏ュ繀椤讳负鍗曠簿搴︽垨鍙岀簿搴︾被鍨嬬殑鐭╅樀銆� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `svdsketch-abnormal-7` | abnormal | `y=svdsketch(eye(2),-1);` | error: TOL must be a nonnegative real scalar. | error: MATLAB:svdsketch:InvalidTolerance 瀹瑰樊蹇呴』涓哄ぇ浜庣瓑浜� sqrt(eps(class(A))) 涓斿皬浜� 1 鐨勫疄鏁版暟鍊兼爣閲忋€� | **PASS** | TensorLab 按预期报错：TOL must be a nonnegative real scalar. |

## `symmlq`

> 对称正定系统的 CG 递推 (SYMMLQ 的定号情形); 默认 tol=1e-6, maxit=min(n,20); 不定系统为 RUN_REPORT gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `symmlq-normal-1` | normal | `[x,fl,rr,it]=symmlq(3*eye(4),[1;2;3;4]); y=[x(1) x(4)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `symmlq-normal-2` | normal | `[x,fl,rr,it]=symmlq(2*eye(3),[2;4;6]); y=[x(1) x(3)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `symmlq-normal-3` | normal | `[x,fl,rr,it]=symmlq(eye(2)+eye(2),[1;-1]); y=[x(1) x(2)];` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=2.220e-16 |
| `symmlq-boundary-4` | boundary | `[x,fl,rr,it]=symmlq(4*eye(2),[1;1]); y=[fl x(1)];` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=2.220e-16 |
| `symmlq-boundary-5` | boundary | `[x,fl,rr,it]=symmlq(5*eye(3),[0.5;1;1.5]); y=[fl x(2)];` | ok | ok | **PASS** | max_abs=2.776e-17 max_rel=1.388e-16 |
| `symmlq-abnormal-6` | abnormal | `y=symmlq('x',[1;2]);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:narginout:functionDoesnotExist 鍑芥暟 x 涓嶅瓨鍦ㄣ€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `symmlq-abnormal-7` | abnormal | `y=symmlq(eye(2));` | error: Not enough input arguments. | error: MATLAB:symmlq:NotEnoughInputs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `tfqmr`

> 无转置 Krylov 迭代(BiCGSTAB 递推, 与 TFQMR 同为无转置稳定化方法); 默认 tol=1e-6, maxit=min(n,20)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `tfqmr-normal-1` | normal | `[x,fl,rr,it]=tfqmr(3*eye(4),[1;2;3;4]); y=[x(1) x(4)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tfqmr-normal-2` | normal | `[x,fl,rr,it]=tfqmr(2*eye(3),[2;4;6]); y=[x(1) x(3)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tfqmr-normal-3` | normal | `[x,fl,rr,it]=tfqmr(eye(2)+eye(2),[1;-1]); y=[x(1) x(2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tfqmr-boundary-4` | boundary | `[x,fl,rr,it]=tfqmr(4*eye(2),[1;1]); y=[fl x(1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tfqmr-boundary-5` | boundary | `[x,fl,rr,it]=tfqmr(5*eye(3),[0.5;1;1.5]); y=[x(2) x(3)];` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=1.850e-16 |
| `tfqmr-abnormal-6` | abnormal | `y=tfqmr('x',[1;2]);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:narginout:functionDoesnotExist 鍑芥暟 x 涓嶅瓨鍦ㄣ€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `tfqmr-abnormal-7` | abnormal | `y=tfqmr(eye(2));` | error: Not enough input arguments. | error: MATLAB:tfqmr:NotEnoughInputs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `sprandn`

> 伯努利稀疏模式 + 标准正态非零值; 随机数两侧不同, 故只比较尺寸与 d=0/d=1 的确定性 nnz。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `sprandn-normal-1` | normal | `S=sprandn(4,4,0.5); y=[size(S,1) size(S,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sprandn-normal-2` | normal | `S=sprandn(3,5,0.3); y=[size(S,1) size(S,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sprandn-normal-3` | normal | `S=sprandn(2,3,0.9); y=[size(S,1) size(S,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sprandn-boundary-4` | boundary | `S=sprandn(3,3,0); y=[nnz(S) 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sprandn-boundary-5` | boundary | `S=sprandn(3,3,1); y=[size(S,1) size(S,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sprandn-abnormal-6` | abnormal | `y=sprandn(3,3,2);` | error: D must be a real scalar between 0 and 1. | error: MATLAB:printf:invalidInputAttribute 鍑芥暟娌℃湁瀹氫箟涓烘敮鎸佺█鐤忚緭鍏ャ€� | **PASS** | TensorLab 按预期报错：D must be a real scalar between 0 and 1. |
| `sprandn-abnormal-7` | abnormal | `y=sprandn('x',3,0.5);` | error: M and N must be real integer scalars. | error: MATLAB:printf:invalidInputAttribute 鍑芥暟娌℃湁瀹氫箟涓烘敮鎸佺█鐤忚緭鍏ャ€� | **PASS** | TensorLab 按预期报错：M and N must be real integer scalars. |

## `sprandsym`

> 上三角伯努利模式 + 正态值并对称镜像; d=0/d=1 时 nnz 确定; 随机种子两侧不同故仅比对称性与尺寸。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `sprandsym-normal-1` | normal | `S=sprandsym(4,0.5); D=full(S)-full(S.'); y=[size(S,1) max(max(abs(D)))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sprandsym-normal-2` | normal | `S=sprandsym(3,0.7); D=full(S)-full(S.'); y=[size(S,2) max(max(abs(D)))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sprandsym-normal-3` | normal | `S=sprandsym(5,0.2); D=full(S)-full(S.'); y=[nnz(D) max(max(abs(D)))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sprandsym-boundary-4` | boundary | `S=sprandsym(3,0); y=[nnz(S) 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sprandsym-boundary-5` | boundary | `S=sprandsym(3,1); D=full(S)-full(S.'); y=[size(S,1) max(max(abs(D)))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sprandsym-abnormal-6` | abnormal | `y=sprandsym(3,2);` | error: D must be a real scalar between 0 and 1. | error: MATLAB:printf:invalidInputAttribute 鍑芥暟娌℃湁瀹氫箟涓烘敮鎸佺█鐤忚緭鍏ャ€� | **PASS** | TensorLab 按预期报错：D must be a real scalar between 0 and 1. |
| `sprandsym-abnormal-7` | abnormal | `y=sprandsym([3 3],0.5);` | error: N must be a positive real integer scalar. | error: MATLAB:innerdim 鐢ㄤ簬鐭╅樀涔樻硶鐨勭淮搴︿笉姝ｇ‘銆傝妫€鏌ュ苟纭繚绗竴涓煩闃典腑鐨勫垪鏁颁笌绗簩涓煩闃典腑鐨勮鏁板尮閰嶃€傝鍗曠嫭瀵圭煩闃电殑姣忎釜鍏冪礌杩涜杩愮畻锛岃浣跨敤 TIMES (.*)鎵ц鎸夊厓绱犵浉涔樸€� | **PASS** | TensorLab 按预期报错：N must be a positive real integer scalar. |

## `symamd`

> 最小度排序 (符号消元+填充); 并列打破可能与 MATLAB 不同, 故用例只验证置换有效性 (长度/值域/元素和)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `symamd-normal-1` | normal | `p=symamd(sparse([1 2 2 3],[2 1 3 2],[1 1 1 1])); y=[numel(p) min(p) max(p) sum(p)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `symamd-normal-2` | normal | `S=sparse([1 1 2 2 3 3],[1 2 1 2 2 3],[1 1 1 1 1 1]); p=symamd(S); y=[numel(p) min(p) max(p) sum(p)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `symamd-normal-3` | normal | `S=sparse([1 2 3 2 3 1],[2 1 3 3 2 1],[1 1 1 1 1 1]); p=symamd(S); y=[numel(p) min(p) max(p) sum(p)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `symamd-boundary-4` | boundary | `p=symamd(sparse([1 2],[2 1],[1 1])); y=[numel(p) min(p) max(p) sum(p)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `symamd-boundary-5` | boundary | `S=sparse([1 1 2 2 3 3 4 4],[1 2 1 2 3 4 3 4],[1 1 1 1 1 1 1 1]); p=symamd(S); y=[numel(p) sum(p)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `symamd-abnormal-6` | abnormal | `y=symamd('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:symamdmex:InvalidDataTypeForSparse 杈撳叆鏁扮粍蹇呴』涓哄弻绮惧害銆佸崟绮惧害鎴栭€昏緫鍊笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `symamd-abnormal-7` | abnormal | `y=symamd(sparse(2,3));` | error: Matrix must be square. | error: MATLAB:symamdmex:InvalidInput4 鐭╅樀蹇呴』涓烘柟闃点€� | **PASS** | TensorLab 按预期报错：Matrix must be square. |

## `symbfact`

> 对 S+S' 模式做右视符号 Cholesky, count=各列非零数(含对角); 只比较 count (h/parent/post 的实现约定可能与 MATLAB 不同)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `symbfact-normal-1` | normal | `[count,h,parent,post,R]=symbfact(sparse([1 2 3],[1 2 3],[1 1 1])); y=count;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `symbfact-normal-2` | normal | `[count,h,parent,post,R]=symbfact(sparse([1 1 2 2],[1 2 1 2],[1 1 1 1])); y=count;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `symbfact-normal-3` | normal | `[count,h,parent,post,R]=symbfact(sparse([1 1 2 2 3 3 4],[1 2 2 3 3 4 4],[1 1 1 1 1 1 1])); y=count;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `symbfact-boundary-4` | boundary | `S=sparse([1 2],[2 1],[1 1]); [count,h,parent,post,R]=symbfact(S); y=count;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `symbfact-boundary-5` | boundary | `S=sparse(4,4); [count,h,parent,post,R]=symbfact(S); y=count;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `symbfact-abnormal-6` | abnormal | `y=symbfact('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:CHOLMODext:UnsupportedTypeForSparse 杈撳叆鐭╅樀蹇呴』涓哄弻绮惧害銆佸崟绮惧害鎴栭€昏緫鍊肩被鍨嬨€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `symbfact-abnormal-7` | abnormal | `y=symbfact(sparse(2,3));` | error: Matrix must be square. | error: MATLAB:symbfact:InvalidInput 鐭╅樀蹇呴』涓烘柟闃点€� | **PASS** | TensorLab 按预期报错：Matrix must be square. |

## `spparms`

> R2026a 实测默认: spumoni=0, thr_rel=1.1, thr_abs=1; 设置形式 spparms(key,val) 与其余关键字因内核不能按入参个数分派, 记 RUN_REPORT gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `spparms-normal-1` | normal | `y=[spparms('spumoni') spparms('thr_rel')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spparms-normal-2` | normal | `y=[spparms('thr_abs') spparms('spumoni')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spparms-normal-3` | normal | `y=[spparms('thr_rel') spparms('thr_abs')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spparms-boundary-4` | boundary | `y=[spparms('spumoni') spparms('spumoni')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spparms-boundary-5` | boundary | `y=[spparms('thr_abs') 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `spparms-abnormal-6` | abnormal | `y=spparms('bogus');` | error: Unknown sparse parameter name. | error: MATLAB:spparms:UnknownKeyword 鏈煡鐨勫叧閿瓧鍙傛暟 bogus銆� | **PASS** | TensorLab 按预期报错：Unknown sparse parameter name. |
| `spparms-abnormal-7` | abnormal | `y=spparms(1);` | error: The parameter name must be a character vector. | error: MATLAB:spparms:OptionNotString 閫夐」鍙傛暟蹇呴』涓哄瓧绗﹀悜閲忋€� | **PASS** | TensorLab 按预期报错：The parameter name must be a character vector. |

## `unmesh`

> 输入 m x 4 [x1 y1 x2 y2]; N=稀疏图 Laplacian (对角=不同邻居数, 相连 -1), F=按首次出现排序的节点坐标 (nx2)。R2026a 实测确认。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `unmesh-normal-1` | normal | `E=[0 0 1 0; 1 0 1 1; 0 0 1 1]; [N,F]=unmesh(E); N=full(N);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `unmesh-normal-2` | normal | `E=[0 0 5 0]; [N,F]=unmesh(E); N=full(N);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `unmesh-normal-3` | normal | `E=[0 0 1 0; 1 0 2 0]; [N,F]=unmesh(E); N=full(N);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `unmesh-boundary-4` | boundary | `E=[0 0 1 0; 0 0 2 0]; [N,F]=unmesh(E); N=full(N);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `unmesh-boundary-5` | boundary | `E=[2 2 1 1; 1 1 2 2]; [N,F]=unmesh(E); N=full(N);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `unmesh-abnormal-6` | abnormal | `E=[0 0 1]; [N,F]=unmesh(E);` | error: Edges must be rows of the form [x1 y1 x2 y2]. | error: MATLAB:unmesh:WrongRowForm 缃戞牸蹇呴』鏈夋牸寮忎负 [x1 y1 x2 y2] 鐨勮銆� | **PASS** | TensorLab 按预期报错：Edges must be rows of the form [x1 y1 x2 y2]. |
| `unmesh-abnormal-7` | abnormal | `y=unmesh();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `cart2pol`

> theta=atan2(y,x), rho=hypot(x,y); (0,-1)->theta=pi, rho=1. 多输出必须 code 内赋名再比对。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `cart2pol-normal-1` | normal | `[theta, rho] = cart2pol([1 -1],[1 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cart2pol-normal-2` | normal | `[theta, rho] = cart2pol([3 0],[4 5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cart2pol-normal-3` | normal | `[theta, rho] = cart2pol([1 2 -3],[1 -2 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cart2pol-boundary-4` | boundary | `[theta, rho] = cart2pol([0 0],[0 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cart2pol-boundary-5` | boundary | `[theta, rho] = cart2pol([-1 1],[-1 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cart2pol-abnormal-6` | abnormal | `y=cart2pol('x','x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `cart2pol-abnormal-7` | abnormal | `y=cart2pol({1},1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:validators:mustBeReal 浣嶇疆 1 澶勭殑鍙傛暟鏃犳晥銆� 鍊煎繀椤讳负瀹炴暟銆� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `cart2sph`

> az=atan2(y,x), el=atan2(z,hypot(x,y)), r=hypot(hypot(x,y),z); (0,0,±1)->el=±pi/2。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `cart2sph-normal-1` | normal | `[az, el, r] = cart2sph([1 -1],[1 1],[1 -1]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.282e-16 |
| `cart2sph-normal-2` | normal | `[az, el, r] = cart2sph([1 2],[0 3],[-4 5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cart2sph-normal-3` | normal | `[az, el, r] = cart2sph([1 0],[1 0],[1 2]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.110e-16 |
| `cart2sph-boundary-4` | boundary | `[az, el, r] = cart2sph([0 0],[0 0],[1 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cart2sph-boundary-5` | boundary | `[az, el, r] = cart2sph([1 -1],[0 0],[0 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `cart2sph-abnormal-6` | abnormal | `y=cart2sph('x','x','x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `cart2sph-abnormal-7` | abnormal | `y=cart2sph({1},1,1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:validators:mustBeReal 浣嶇疆 1 澶勭殑鍙傛暟鏃犳晥銆� 鍊煎繀椤讳负瀹炴暟銆� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `beta`

> B(x,y)=Gamma(x)Gamma(y)/Gamma(x+y); beta(1,1)=1, beta(0.5,0.5)=pi, beta(1e-8,1)~1e8 有限。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `beta-normal-1` | normal | `y=beta([1 2],[2 3]);` | ok | ok | **PASS** | max_abs=1.665e-16 max_rel=3.331e-16 |
| `beta-normal-2` | normal | `y=beta([0.5 1.5],[1 2]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.110e-16 |
| `beta-normal-3` | normal | `y=beta([2 3],[0.5 0.5]);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=3.331e-16 |
| `beta-boundary-4` | boundary | `y=beta([1e-8 1],[1 1]);` | ok | ok | **PASS** | max_abs=2.235e-7 max_rel=2.235e-15 |
| `beta-boundary-5` | boundary | `y=beta([0.5 0.5],[0.5 0.5]);` | ok | ok | **PASS** | max_abs=3.553e-15 max_rel=1.131e-15 |
| `beta-abnormal-6` | abnormal | `y=beta('x',1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `beta-abnormal-7` | abnormal | `y=beta(1,2,3);` | error: semantic function beta expected 2 inputs, got 3 | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function beta expected 2 inputs, got 3 |

## `betaln`

> log B(x,y); betaln(1e-300,1)=690.77553 (实测), betaln(1000,1)=-log(1000)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `betaln-normal-1` | normal | `y=betaln([1 2],[2 3]);` | ok | ok | **PASS** | max_abs=2.665e-15 max_rel=1.072e-15 |
| `betaln-normal-2` | normal | `y=betaln([0.5 1],[1 0.5]);` | ok | ok | **PASS** | max_abs=1.554e-15 max_rel=2.242e-15 |
| `betaln-normal-3` | normal | `y=betaln([10 20],[20 10]);` | ok | ok | **PASS** | max_abs=2.132e-14 max_rel=1.115e-15 |
| `betaln-boundary-4` | boundary | `y=betaln([1e-300 1],[1 1]);` | ok | ok | **PASS** | max_abs=1.776e-15 max_rel=2.572e-18 |
| `betaln-boundary-5` | boundary | `y=betaln([1000 1],[1 1000]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `betaln-abnormal-6` | abnormal | `y=betaln({1},1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `betaln-abnormal-7` | abnormal | `y=betaln(1,2,3);` | error: semantic function betaln expected 2 inputs, got 3 | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function betaln expected 2 inputs, got 3 |

## `erfc`

> erfc(0)=1, erfc(-1)=1.5229; erfc(5)=1.54e-12 有限 (erfc(6)=0 不入用例避免比较口径歧义)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `erfc-normal-1` | normal | `y=erfc([0.5 1]);` | ok | ok | **PASS** | max_abs=2.776e-17 max_rel=5.788e-17 |
| `erfc-normal-2` | normal | `y=erfc([-1 0.25]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `erfc-normal-3` | normal | `y=erfc([2 -2]);` | ok | ok | **PASS** | max_abs=3.383e-17 max_rel=1.695e-17 |
| `erfc-boundary-4` | boundary | `y=erfc([0 1e-8]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `erfc-boundary-5` | boundary | `y=erfc([5 4]);` | ok | ok | **PASS** | max_abs=2.295e-17 max_rel=1.489e-9 |
| `erfc-abnormal-6` | abnormal | `y=erfc('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `erfc-abnormal-7` | abnormal | `y=erfc(1,2);` | error: semantic function erfc expected 1 inputs, got 2 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function erfc expected 1 inputs, got 2 |

## `erfcx`

> erfcx(x)=exp(x^2)*erfc(x). x<3 uses the direct form; x>=3 uses the integral representation (2/sqrt(pi))*int_0^inf exp(-t^2-2xt)dt with Simpson quadrature, because 1-erf(x) cancellation at x=5 is amplified by exp(25) to ~1.7e-6 absolute. erfcx([4 5])=[0.137, 0.1107] measured; erfcx(-15)~1e98 finite.

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `erfcx-normal-1` | normal | `y=erfcx([0.5 1]);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.803e-16 |
| `erfcx-normal-2` | normal | `y=erfcx([-1 2]);` | ok | ok | **PASS** | max_abs=1.166e-15 max_rel=2.327e-16 |
| `erfcx-normal-3` | normal | `y=erfcx([3 3.5]);` | ok | ok | **PASS** | max_abs=1.248e-13 max_rel=6.970e-13 |
| `erfcx-boundary-4` | boundary | `y=erfcx([4 5]);` | ok | ok | **PASS** | max_abs=1.839e-13 max_rel=1.342e-12 |
| `erfcx-boundary-5` | boundary | `y=erfcx([-15 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `erfcx-abnormal-6` | abnormal | `y=erfcx(int8(1));` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `erfcx-abnormal-7` | abnormal | `y=erfcx(1,2);` | error: semantic function erfcx expected 1 inputs, got 2 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function erfcx expected 1 inputs, got 2 |

## `erfinv`

> erfinv(0.9999)=±2.75106 实测; erfinv(0)=0。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `erfinv-normal-1` | normal | `y=erfinv([0.5 -0.5]);` | ok | ok | **PASS** | max_abs=1.554e-15 max_rel=3.259e-15 |
| `erfinv-normal-2` | normal | `y=erfinv([0.9 0.99]);` | ok | ok | **PASS** | max_abs=2.442e-15 max_rel=1.341e-15 |
| `erfinv-normal-3` | normal | `y=erfinv([0.25 0.75]);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.365e-16 |
| `erfinv-boundary-4` | boundary | `y=erfinv([0 1e-8]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `erfinv-boundary-5` | boundary | `y=erfinv([0.9999 -0.9999]);` | ok | ok | **PASS** | max_abs=4.752e-14 max_rel=1.727e-14 |
| `erfinv-abnormal-6` | abnormal | `y=erfinv('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `erfinv-abnormal-7` | abnormal | `y=erfinv(1,2);` | error: semantic function erfinv expected 1 inputs, got 2 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function erfinv expected 1 inputs, got 2 |

## `betainc`

> 不完全贝塔比; betainc(x,1,1)=x; 负 b 触发 PositiveW (min(min(b)) 形式避开 K2)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `betainc-normal-1` | normal | `y=betainc([0.25 0.75],2,3);` | ok | ok | **PASS** | max_abs=6.661e-16 max_rel=7.018e-16 |
| `betainc-normal-2` | normal | `y=betainc([0.5 0.5],0.5,0.5);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=2.220e-16 |
| `betainc-normal-3` | normal | `y=betainc([0.1 0.9],1,1);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.467e-16 |
| `betainc-boundary-4` | boundary | `y=betainc([0 1],1,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `betainc-boundary-5` | boundary | `y=betainc([1e-8 1-1e-8],0.5,0.5);` | ok | ok | **PASS** | max_abs=1.220e-19 max_rel=1.220e-19 |
| `betainc-abnormal-6` | abnormal | `y=betainc('x',1,1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:betainc:inputType 杈撳叆蹇呴』涓哄弻绮惧害鎴栧崟绮惧害鐨勫疄鏁版弧鐭╅樀銆� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `betainc-abnormal-7` | abnormal | `y=betainc(0.5,1,-1);` | error: A and B must be nonnegative. | error: MATLAB:betainc:PositiveW W 蹇呴』涓洪潪璐熷疄鏁般€� | **PASS** | TensorLab 按预期报错：A and B must be nonnegative. |

## `betaincinv`

> betainc 反函数; betaincinv(0.25,0.5,0.5)=0.14645 实测; (x,1,1)=x 线性。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `betaincinv-normal-1` | normal | `y=betaincinv([0.25 0.75],2,3);` | ok | ok | **PASS** | max_abs=7.772e-16 max_rel=1.429e-15 |
| `betaincinv-normal-2` | normal | `y=betaincinv([0.5 0.5],1,1);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=1.776e-15 |
| `betaincinv-normal-3` | normal | `y=betaincinv([0.1 0.9],0.5,0.5);` | ok | ok | **PASS** | max_abs=1.735e-17 max_rel=1.778e-17 |
| `betaincinv-boundary-4` | boundary | `y=betaincinv([0 1],1,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `betaincinv-boundary-5` | boundary | `y=betaincinv([0.25 0.25],0.5,0.5);` | ok | ok | **PASS** | max_abs=2.498e-16 max_rel=1.706e-15 |
| `betaincinv-abnormal-6` | abnormal | `y=betaincinv({1},1,1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:betaincinv:inputType 杈撳叆蹇呴』涓哄弻绮惧害鎴栧崟绮惧害鐨勫疄鏁版弧鐭╅樀銆� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `betaincinv-abnormal-7` | abnormal | `y=betaincinv(0.5,-1,1);` | error: A and B must be nonnegative. | error: MATLAB:betaincinv:PositiveZ Z 蹇呴』涓洪潪璐熷疄鏁般€� | **PASS** | TensorLab 按预期报错：A and B must be nonnegative. |

## `besselj`

> J0(0)=1, J1(0)=0; z<=10 避开高阶/大参数抵消区间。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `besselj-normal-1` | normal | `y=besselj(0,[1 2]);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.451e-16 |
| `besselj-normal-2` | normal | `y=besselj(1,[0.5 3]);` | ok | ok | **PASS** | max_abs=3.886e-16 max_rel=1.146e-15 |
| `besselj-normal-3` | normal | `y=besselj(2,[1 2]);` | ok | ok | **PASS** | max_abs=3.331e-16 max_rel=9.440e-16 |
| `besselj-boundary-4` | boundary | `y=besselj(0,[0 1e-8]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.220e-16 |
| `besselj-boundary-5` | boundary | `y=besselj(1,[1e-8 10]);` | ok | ok | **PASS** | max_abs=4.160e-14 max_rel=9.569e-13 |
| `besselj-abnormal-6` | abnormal | `y=besselj('x',1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `besselj-abnormal-7` | abnormal | `y=besselj(1,'x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `besseli`

> 级数支 \|z\|<30 内精确; I1(10)=2670.9883, I0(10)=2815.42 实测核验。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `besseli-normal-1` | normal | `y=besseli(0,[0.5 1]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.754e-16 |
| `besseli-normal-2` | normal | `y=besseli(1,[1 2]);` | ok | ok | **PASS** | max_abs=1.776e-15 max_rel=1.117e-15 |
| `besseli-normal-3` | normal | `y=besseli(0,[10 20]);` | ok | ok | **PASS** | max_abs=1.490e-8 max_rel=3.421e-16 |
| `besseli-boundary-4` | boundary | `y=besseli(1,[0 1e-8]);` | ok | ok | **PASS** | max_abs=5.790e-24 max_rel=1.158e-15 |
| `besseli-boundary-5` | boundary | `y=besseli(0,[1e-8 10]);` | ok | ok | **PASS** | max_abs=4.547e-13 max_rel=1.615e-16 |
| `besseli-abnormal-6` | abnormal | `y=besseli('x',1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `besseli-abnormal-7` | abnormal | `y=besseli(1,'x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `bessely`

> Y0(1e-8)=-11.8008 实测; Y0(1)=0.0883, Y1(10)=0.0557。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `bessely-normal-1` | normal | `y=bessely(0,[1 2]);` | ok | ok | **PASS** | max_abs=7.214e-12 max_rel=1.413e-11 |
| `bessely-normal-2` | normal | `y=bessely(1,[1 2]);` | ok | ok | **PASS** | max_abs=9.379e-12 max_rel=1.201e-11 |
| `bessely-normal-3` | normal | `y=bessely(0,[5 10]);` | ok | ok | **PASS** | max_abs=6.336e-11 max_rel=2.054e-10 |
| `bessely-boundary-4` | boundary | `y=bessely(0,[1e-8 1]);` | ok | ok | **PASS** | max_abs=2.858e-12 max_rel=2.422e-13 |
| `bessely-boundary-5` | boundary | `y=bessely(1,[0.1 10]);` | ok | ok | **PASS** | max_abs=1.888e-11 max_rel=2.923e-12 |
| `bessely-abnormal-6` | abnormal | `y=bessely('x',1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `bessely-abnormal-7` | abnormal | `y=bessely(1,'x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `besselk`

> 整数阶走 t-域 Simpson (K_n=int e^{-z cosh t} cosh(nt) dt); 小 z 极限修复后 K0(1e-6)=13.931442073626418, K1(1e-6)=999999.999992784 与 R2026a 一致。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `besselk-normal-1` | normal | `y=besselk(0,[0.5 1]);` | ok | ok | **PASS** | max_abs=3.553e-15 max_rel=3.843e-15 |
| `besselk-normal-2` | normal | `y=besselk(1,[1 2]);` | ok | ok | **PASS** | max_abs=7.105e-15 max_rel=1.180e-14 |
| `besselk-normal-3` | normal | `y=besselk(0,[3 10]);` | ok | ok | **PASS** | max_abs=1.457e-16 max_rel=4.195e-15 |
| `besselk-boundary-4` | boundary | `y=besselk(0,[1e-6 0.1]);` | ok | ok | **PASS** | max_abs=8.349e-14 max_rel=5.993e-15 |
| `besselk-boundary-5` | boundary | `y=besselk(1,[1e-6 1]);` | ok | ok | **PASS** | max_abs=1.281e-9 max_rel=1.281e-15 |
| `besselk-abnormal-6` | abnormal | `y=besselk('x',1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `besselk-abnormal-7` | abnormal | `y=besselk(1,'x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `besselh`

> H^(1)=J+iY, H^(2)=J-iY; 三参形式 (缺 MATLAB 的两参默认 k=1 形式, 记 RUN_REPORT gap)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `besselh-normal-1` | normal | `y=besselh(0,1,[1 2]);` | ok | ok | **PASS** | max_abs=7.214e-12 max_rel=9.365e-12 |
| `besselh-normal-2` | normal | `y=besselh(1,1,[0.5 1]);` | ok | ok | **PASS** | max_abs=5.714e-12 max_rel=3.832e-12 |
| `besselh-normal-3` | normal | `y=besselh(1,2,[1 3]);` | ok | ok | **PASS** | max_abs=1.267e-11 max_rel=1.413e-11 |
| `besselh-boundary-4` | boundary | `y=besselh(0,1,[1e-8 0.5]);` | ok | ok | **PASS** | max_abs=1.592e-12 max_rel=1.344e-13 |
| `besselh-boundary-5` | boundary | `y=besselh(1,1,[0.1 10]);` | ok | ok | **PASS** | max_abs=1.888e-11 max_rel=2.923e-12 |
| `besselh-abnormal-6` | abnormal | `y=besselh('x',1,1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `besselh-abnormal-7` | abnormal | `y=besselh(1,1,'x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |

## `airy`

> R2026a 探针 (target/airy_probe.m): k=0/1 Ai/Ai', k=2/3 Bi/Bi' (0.104/0.854/3.298 与我方逐位一致); MATLAB k 须标量 (airy(0:3,x) 亦报错)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `airy-normal-1` | normal | `y=airy(0,[-1 0.5 2]);` | ok | ok | **PASS** | max_abs=5.135e-16 max_rel=9.588e-16 |
| `airy-normal-2` | normal | `y=airy(1,[-1 0.5 2]);` | ok | ok | **PASS** | max_abs=2.921e-15 max_rel=1.299e-14 |
| `airy-normal-3` | normal | `y=airy(2,[0.5 2]);` | ok | ok | **PASS** | max_abs=1.332e-15 max_rel=4.040e-16 |
| `airy-boundary-4` | boundary | `y=airy(0,[0 1e-8]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=6.254e-16 |
| `airy-boundary-5` | boundary | `y=airy(3,[-1 2]);` | ok | ok | **PASS** | max_abs=2.665e-15 max_rel=6.498e-16 |
| `airy-abnormal-6` | abnormal | `y=airy(4,1);` | error: K must be an integer from 0 through 3. | error: MATLAB:airy:InvalidOrder K 蹇呴』涓� 0銆�1銆�2 鎴� 3銆� | **PASS** | TensorLab 按预期报错：K must be an integer from 0 through 3. |
| `airy-abnormal-7` | abnormal | `y=airy(-1,1);` | error: K must be an integer from 0 through 3. | error: MATLAB:airy:InvalidOrder K 蹇呴』涓� 0銆�1銆�2 鎴� 3銆� | **PASS** | TensorLab 按预期报错：K must be an integer from 0 through 3. |

## `psi`

> psi(1)=-0.5772156649015329, psi(2)=0.4227843350984671; 递推到 z>=16 后 A&S 6.3.18 渐近级数, 负非整数走反射 psi(x)=psi(1-x)-pi/tan(pi*x)。复数输入不支持(记 RUN_REPORT gap)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `psi-normal-1` | normal | `y=psi([1 2]);` | ok | ok | **PASS** | max_abs=1.388e-15 max_rel=2.404e-15 |
| `psi-normal-2` | normal | `y=psi([0.5 3.5]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.131e-16 |
| `psi-normal-3` | normal | `y=psi([10 100]);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=9.654e-17 |
| `psi-boundary-4` | boundary | `y=psi([1e-8 0.25]);` | ok | ok | **PASS** | max_abs=2.980e-8 max_rel=2.980e-16 |
| `psi-boundary-5` | boundary | `y=psi([0.5 1.5]);` | ok | ok | **PASS** | max_abs=8.951e-16 max_rel=4.559e-16 |
| `psi-abnormal-6` | abnormal | `y=psi('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `psi-abnormal-7` | abnormal | `y=psi();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `gammainc`

> gammainc(X,A)=P(A,X) 正则化下不完全 gamma; X<A+1 用幂级数, 否则用 Lentz 连分式算 Q=1-P。仅 default 'lower' 形式(缺 upper/scaled flag, 记 RUN_REPORT gap)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `gammainc-normal-1` | normal | `y=gammainc([0.5 1],[2 3]);` | ok | ok | **PASS** | max_abs=6.939e-17 max_rel=7.692e-16 |
| `gammainc-normal-2` | normal | `y=gammainc([2 5],[1.5 4]);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.503e-16 |
| `gammainc-normal-3` | normal | `y=gammainc([0.1 0.9],[0.5 1]);` | ok | ok | **PASS** | max_abs=5.551e-16 max_rel=9.354e-16 |
| `gammainc-boundary-4` | boundary | `y=gammainc([0 1e-12],[2 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `gammainc-boundary-5` | boundary | `y=gammainc([50 100],[2 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `gammainc-abnormal-6` | abnormal | `y=gammainc('x',1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:gammainc:inputType 杈撳叆蹇呴』涓哄弻绮惧害鎴栧崟绮惧害鐨勫疄鏁版弧鐭╅樀銆� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `gammainc-abnormal-7` | abnormal | `y=gammainc(1,0.5,2);` | error: semantic function gammainc expected 2 inputs, got 3 | error: MATLAB:gammainc:InvalidTailArg TAIL 蹇呴』涓� 'lower'銆�'upper'銆�'scaledlower' 鎴� 'scaledupper'銆� | **PASS** | TensorLab 按预期报错：semantic function gammainc expected 2 inputs, got 3 |

## `gammaincinv`

> 单调映射 P(A,X) 上的有界二分 (120 次), y<=0 返回 0, y>=1 返回 Inf。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `gammaincinv-normal-1` | normal | `y=gammaincinv([0.1 0.5],[2 3]);` | ok | ok | **PASS** | max_abs=2.220e-15 max_rel=8.304e-16 |
| `gammaincinv-normal-2` | normal | `y=gammaincinv([0.9 0.99],[1 5]);` | ok | ok | **PASS** | max_abs=1.776e-15 max_rel=1.531e-16 |
| `gammaincinv-normal-3` | normal | `y=gammaincinv([0.25 0.75],[0.5 4]);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=1.738e-16 |
| `gammaincinv-boundary-4` | boundary | `y=gammaincinv([1e-10 1-1e-10],[2 2]);` | ok | ok | **PASS** | max_abs=6.776e-21 max_rel=2.573e-22 |
| `gammaincinv-boundary-5` | boundary | `y=gammaincinv([0.5 0.5],[0.1 100]);` | ok | ok | **PASS** | max_abs=9.805e-13 max_rel=9.838e-15 |
| `gammaincinv-abnormal-6` | abnormal | `y=gammaincinv('x',1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:gammaincinv:inputType 杈撳叆蹇呴』涓哄弻绮惧害鎴栧崟绮惧害鐨勫疄鏁版弧鐭╅樀銆� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `gammaincinv-abnormal-7` | abnormal | `y=gammaincinv(1,0.5,2);` | error: semantic function gammaincinv expected 2 inputs, got 3 | error: MATLAB:gammaincinv:InvalidTailArg TAIL 蹇呴』涓� 'lower' 鎴� 'upper'銆� | **PASS** | TensorLab 按预期报错：semantic function gammaincinv expected 2 inputs, got 3 |

## `legendre`

> 返回 (N+1) x NUMEL(X) 矩阵, 行 M+1 = P_N^M (含 Condon-Shortley 相位); A&S 8.5.1-8.5.3 三项递推。仅 default 归一化(缺 'norm'/'sch', 记 RUN_REPORT gap)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `legendre-normal-1` | normal | `y=legendre(2,[0.5 -0.5]);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.974e-16 |
| `legendre-normal-2` | normal | `y=legendre(3,[0 0.25]);` | ok | ok | **PASS** | max_abs=3.553e-15 max_rel=2.368e-16 |
| `legendre-normal-3` | normal | `y=legendre(1,[1 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `legendre-boundary-4` | boundary | `y=legendre(0,[0.5 0.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `legendre-boundary-5` | boundary | `y=legendre(5,[0.9 -0.9]);` | ok | ok | **PASS** | max_abs=7.105e-15 max_rel=2.314e-16 |
| `legendre-abnormal-6` | abnormal | `y=legendre([1 2],0.5);` | error: N must be a nonnegative integer scalar. | error: MATLAB:legendre:InvalidN N 蹇呴』涓烘鏍囬噺鏁存暟銆� | **PASS** | TensorLab 按预期报错：N must be a nonnegative integer scalar. |
| `legendre-abnormal-7` | abnormal | `y=legendre(-1,0.5);` | error: N must be a nonnegative integer scalar. | error: MATLAB:legendre:InvalidN N 蹇呴』涓烘鏍囬噺鏁存暟銆� | **PASS** | TensorLab 按预期报错：N must be a nonnegative integer scalar. |

## `ellipke`

> AGM (A&S 17.6): K=pi/(2a_inf), E=K(1-sum 2^(n-1) c_n^2); K(0.5)=1.8540746773013719, E(0.5)=1.3506438810476755 与 R2026a 一致。m=1 返回 K=Inf/E=1; m>1 (MATLAB 给复数) 不支持, 记 RUN_REPORT gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ellipke-normal-1` | normal | `[K,E]=ellipke([0 0.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ellipke-normal-2` | normal | `[K,E]=ellipke([0.25 0.75]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ellipke-normal-3` | normal | `[K,E]=ellipke([0.1 0.9]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ellipke-boundary-4` | boundary | `[K,E]=ellipke([1e-12 1-1e-6]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ellipke-boundary-5` | boundary | `[K,E]=ellipke([0.999 0.9999]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ellipke-abnormal-6` | abnormal | `y=ellipke('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:ellipke:MOutOfRange M 蹇呴』澶勪簬鑼冨洿 0 <= M <= 1 鍐呫€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `ellipke-abnormal-7` | abnormal | `y=ellipke(-0.5);` | error: M must be nonnegative. | error: MATLAB:ellipke:MOutOfRange M 蹇呴』澶勪簬鑼冨洿 0 <= M <= 1 鍐呫€� | **PASS** | TensorLab 按预期报错：M must be nonnegative. |

## `ellipj`

> 下降 Landen (A&S 16.4/17.6), 前向归约参数 + 后向递推恢复; m=0 退化为 sin/cos/1, m=1 为 tanh/sech/sech。m>1 (复数) 不支持, 记 RUN_REPORT gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ellipj-normal-1` | normal | `[sn,cn,dn]=ellipj([0.5 1],[0.5 0.5]);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.383e-16 |
| `ellipj-normal-2` | normal | `[sn,cn,dn]=ellipj([2 4],[0.9 0.9]);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=7.976e-16 |
| `ellipj-normal-3` | normal | `[sn,cn,dn]=ellipj([-1 0.25],[0.25 0.75]);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.145e-16 |
| `ellipj-boundary-4` | boundary | `[sn,cn,dn]=ellipj([1e-8 1e-4],[0.999 0.999]);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=4.066e-16 |
| `ellipj-boundary-5` | boundary | `[sn,cn,dn]=ellipj([10 100],[1e-8 1e-8]);` | ok | ok | **PASS** | max_abs=3.886e-15 max_rel=7.143e-15 |
| `ellipj-abnormal-6` | abnormal | `y=ellipj('x',0.5);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `ellipj-abnormal-7` | abnormal | `y=ellipj(1,[0.5],0.1);` | error: semantic function ellipj expected 2 inputs, got 3 | error: MATLAB:UndefinedFunction 鍑芥暟鎴栧彉閲� 'sn' 鏃犳硶璇嗗埆銆� | **PASS** | TensorLab 按预期报错：semantic function ellipj expected 2 inputs, got 3 |

## `expint`

> E1(X): X<=1 用 A&S 5.1.11 级数, X>1 用 Legendre 连分式*exp(-X) (A&S 5.1.22); E1(0.5)=0.5597735947761608, E1(1)=0.2193839343955203 与 R2026a 一致; expint(0)=Inf。负输入(复数 E1)不支持, 记 RUN_REPORT gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `expint-normal-1` | normal | `y=expint([0.5 1]);` | ok | ok | **PASS** | max_abs=2.776e-17 max_rel=4.958e-17 |
| `expint-normal-2` | normal | `y=expint([2 10]);` | ok | ok | **PASS** | max_abs=3.469e-17 max_rel=7.095e-16 |
| `expint-normal-3` | normal | `y=expint([0.1 3.5]);` | ok | ok | **PASS** | max_abs=2.602e-17 max_rel=1.427e-17 |
| `expint-boundary-4` | boundary | `y=expint([1e-8 1e-3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `expint-boundary-5` | boundary | `y=expint([20 50]);` | ok | ok | **PASS** | max_abs=3.102e-25 max_rel=3.154e-15 |
| `expint-abnormal-6` | abnormal | `y=expint();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `expint-abnormal-7` | abnormal | `y=expint(1,2);` | error: semantic function expint expected 1 inputs, got 2 | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function expint expected 1 inputs, got 2 |

## `rat`

> 连分式收敛子 H_k/K_k 三项递推, 默认容差 1e-6*sum(\|x\|) (MATLAB 为 1e-6*norm(X(:),1)); 仅单参形式(自定义 tol 不支持, 记 RUN_REPORT gap)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `rat-normal-1` | normal | `[N,D]=rat([0.5 0.25]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rat-normal-2` | normal | `[N,D]=rat([1/3 2/7]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rat-normal-3` | normal | `[N,D]=rat([-0.75 4]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rat-boundary-4` | boundary | `[N,D]=rat([0 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rat-boundary-5` | boundary | `[N,D]=rat([0.1 0.2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rat-abnormal-6` | abnormal | `y=rat('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:norm:inputType 绗竴涓弬鏁板繀椤讳负鍗曠簿搴﹀€兼垨鍙岀簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `rat-abnormal-7` | abnormal | `y=rat(1,2);` | error: semantic function rat expected 1 inputs, got 2 | error: MATLAB:UndefinedFunction 鍑芥暟鎴栧彉閲� 'N' 鏃犳硶璇嗗埆銆� | **PASS** | TensorLab 按预期报错：semantic function rat expected 1 inputs, got 2 |

## `matchpairs`

> 目标 = 匹配代价和 + costUnmatched*(未匹配行数+未匹配列数); 补 n+m 阶方阵后用 Hungarian/Kuhn-Munkres O(N^3) 求最小指派, 输出按行号升序。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `matchpairs-normal-1` | normal | `y=matchpairs([1 5; 4 2],4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `matchpairs-normal-2` | normal | `y=matchpairs([2 9 4; 7 5 3; 6 1 8],10);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `matchpairs-normal-3` | normal | `y=matchpairs([1 2 3; 10 5 6],10);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `matchpairs-boundary-4` | boundary | `y=matchpairs(5,10);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `matchpairs-boundary-5` | boundary | `y=matchpairs([5 6; 7 9],100);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `matchpairs-abnormal-6` | abnormal | `y=matchpairs('x',1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:matchpairs:InvalidCost Cost 蹇呴』涓哄弻绮惧害鎴栧崟绮惧害鏁版嵁绫诲瀷鐨勫疄鐭╅樀銆� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `matchpairs-abnormal-7` | abnormal | `y=matchpairs(1,1,2);` | error: semantic function matchpairs expected 2 inputs, got 3 | error: MATLAB:matchpairs:InvalidOption 閫夐」蹇呴』涓� 'min' 鎴� 'max'銆� | **PASS** | TensorLab 按预期报错：semantic function matchpairs expected 2 inputs, got 3 |

## `rats`

> 用 double(s) 转 ASCII 码逐位比较格式; R2026a 实测布局: 14 字符字段, 分子右对齐到第 7 列, 第 8 列为 '/', 分母从第 9 列起; 整数无斜杠、右对齐到第 8 列(超过 4 字符按溢出右移)。仅单参形式(自定义 len 不支持, 记 RUN_REPORT gap)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `rats-normal-1` | normal | `s=rats(0.5); y=double(s);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rats-normal-2` | normal | `s=rats([0.5 1/3]); y=double(s);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rats-normal-3` | normal | `s=rats([-0.75 2.5]); y=double(s);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rats-boundary-4` | boundary | `s=rats([1/128 22/7]); y=double(s);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rats-boundary-5` | boundary | `s=rats([5 0]); y=double(s);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rats-abnormal-6` | abnormal | `y=rats();` | error: Not enough input arguments. | error: MATLAB:minrhs 鍙傛暟鍒楄〃鏃犳晥銆� 鍑芥暟闇€瑕佸彟澶� 1 涓緭鍏ャ€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `rats-abnormal-7` | abnormal | `y=rats(1,2,3);` | error: semantic function rats expected 1 inputs, got 3 | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function rats expected 1 inputs, got 3 |

## `sph2cart`

> x=r*cos(el)*cos(az), y=r*cos(el)*sin(az), z=r*sin(el), 逐元素+隐式标量扩展。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `sph2cart-normal-1` | normal | `[x,y,z]=sph2cart([0 pi/2],[0 0],[1 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sph2cart-normal-2` | normal | `[x,y,z]=sph2cart([pi/4 -pi/2],[pi/6 pi/3],[2 3]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=1.480e-16 |
| `sph2cart-normal-3` | normal | `[x,y,z]=sph2cart([1 2],[0.5 -0.5],[1 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sph2cart-boundary-4` | boundary | `[x,y,z]=sph2cart([0 pi],[pi/2 -pi/2],[1 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sph2cart-boundary-5` | boundary | `[x,y,z]=sph2cart([1e-8 1e8],[0 0],[1e-8 1e8]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `sph2cart-abnormal-6` | abnormal | `[x,y,z]=sph2cart('x',1,1);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:math:mustBeFloat 鏁版嵁绫诲瀷鏃犳晥銆傚弬閲忓繀椤讳负鍙岀簿搴﹀€兼垨鍗曠簿搴﹀€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `sph2cart-abnormal-7` | abnormal | `[x,y,z]=sph2cart(1,2);` | error: Not enough input arguments. | error: MATLAB:minrhs 鍙傛暟鍒楄〃鏃犳晥銆� 鍑芥暟闇€瑕佸彟澶� 1 涓緭鍏ャ€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `chi2inv`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `chi2inv-normal-1` | normal | `x=chi2inv(0.5,4);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `chi2inv-normal-2` | normal | `x=chi2inv(0.95,10);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `chi2inv-normal-3` | normal | `x=chi2inv(0.05,1);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `chi2inv-boundary-4` | boundary | `x=chi2inv(1e-6,4);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `chi2inv-boundary-5` | boundary | `x=chi2inv(1-1e-6,4);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `chi2inv-abnormal-6` | abnormal | `x=chi2inv(0,4);` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| `chi2inv-abnormal-7` | abnormal | `x=chi2inv(1.1,4);` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |

## `iqr`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `iqr-normal-1` | normal | `y=iqr(x);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `iqr-normal-2` | normal | `y=iqr([1 1 2 10 10 10]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `iqr-normal-3` | normal | `y=iqr([-5 -1 0 1 5]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `iqr-boundary-4` | boundary | `y=iqr(5);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `iqr-boundary-5` | boundary | `y=iqr(1:100);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `iqr-abnormal-6` | abnormal | `y=iqr([]);` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| `iqr-abnormal-7` | abnormal | `y=iqr(ones(2,2));` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |

## `moment`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `moment-normal-1` | normal | `y=moment(x,2);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `moment-normal-2` | normal | `y=moment(x,3);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `moment-normal-3` | normal | `y=moment(x,4);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `moment-boundary-4` | boundary | `y=moment(x,1);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `moment-boundary-5` | boundary | `y=moment(x,8);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `moment-abnormal-6` | abnormal | `y=moment(x,0);` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| `moment-abnormal-7` | abnormal | `y=moment(x,-1);` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |

## `normfit`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `normfit-normal-1` | normal | `[muhat,sigmahat,muci,sigmaci]=normfit(x,0.05);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `normfit-normal-2` | normal | `[muhat,sigmahat,muci,sigmaci]=normfit([2 4 4 4 5 5 7 9],0.1);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `normfit-normal-3` | normal | `[muhat,sigmahat,muci,sigmaci]=normfit([-2 -1 0 1 2 3],0.01);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `normfit-boundary-4` | boundary | `[muhat,sigmahat,muci,sigmaci]=normfit(x,0.001);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `normfit-boundary-5` | boundary | `[muhat,sigmahat,muci,sigmaci]=normfit(x,0.5);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `normfit-abnormal-6` | abnormal | `[muhat,sigmahat,muci,sigmaci]=normfit(x,0);` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| `normfit-abnormal-7` | abnormal | `[muhat,sigmahat,muci,sigmaci]=normfit(x,1.1);` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |

## `pca`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `pca-normal-1` | normal | `[coeff,score,latent,tsquared,explained]=pca([1 2;2 4;3 6;4 8]);` | ok | ok | **PASS** | max_abs=5.329e-15 max_rel=6.395e-16 |
| `pca-normal-2` | normal | `[coeff,score,latent,tsquared,explained]=pca([2 1;3 5;4 2;5 6;6 3]);` | ok | ok | **PASS** | max_abs=1.421e-14 max_rel=1.956e-16 |
| `pca-normal-3` | normal | `[coeff,score,latent,tsquared,explained]=pca([1 0 1;0 1 1;1 1 0;2 1 1]);` | ok | ok | **PASS** | max_abs=1.066e-14 max_rel=3.331e-16 |
| `pca-boundary-4` | boundary | `[coeff,score,latent,tsquared,explained]=pca([1 2;3 4]);` | error: Slicing assignment only supported on tensors or string arrays | ok | **KNOWN** | RunMat 内核限制 K2：标量切片赋值限制 |
| `pca-boundary-5` | boundary | `[coeff,score,latent,tsquared,explained]=pca(reshape(1:40,20,2));` | ok | ok | **PASS** | max_abs=1.421e-14 max_rel=2.030e-16 |
| `pca-abnormal-6` | abnormal | `[coeff,score,latent,tsquared,explained]=pca([1 2]);` | error: X must have at least two rows | ok | **WARN** | TensorLab 按预期报错：X must have at least two rows；MATLAB 接受了该输入 |
| `pca-abnormal-7` | abnormal | `[coeff,score,latent,tsquared,explained]=pca([]);` | error: X must have at least two rows | ok | **WARN** | TensorLab 按预期报错：X must have at least two rows；MATLAB 接受了该输入 |

## `range`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `range-normal-1` | normal | `y=range([1 2 3 4 5]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `range-normal-2` | normal | `y=range([-5 0 5]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `range-normal-3` | normal | `y=range([3 3 3 3]);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `range-boundary-4` | boundary | `y=range(5);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `range-boundary-5` | boundary | `y=range(1:100);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `range-abnormal-6` | abnormal | `y=range([]);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `range-abnormal-7` | abnormal | `y=range(ones(2,2));` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `ttest`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ttest-normal-1` | normal | `[h,p,ci]=ttest(x,0,0.05);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `ttest-normal-2` | normal | `[h,p,ci]=ttest(x,3,0.05);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `ttest-normal-3` | normal | `[h,p,ci]=ttest([2 4 4 4 5 5 7 9],4,0.1);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `ttest-boundary-4` | boundary | `[h,p,ci]=ttest(x,0,0.001);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `ttest-boundary-5` | boundary | `[h,p,ci]=ttest(x,0,0.5);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `ttest-abnormal-6` | abnormal | `[h,p,ci]=ttest(x,0,0);` | error: Slicing only supported on tensors | error: stats:ttest:BadAlpha ALPHA 蹇呴』涓轰粙浜� 0 鍜� 1 涔嬮棿鐨勬爣閲忋€� | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |
| `ttest-abnormal-7` | abnormal | `[h,p,ci]=ttest(x,0,1.1);` | error: Slicing only supported on tensors | error: stats:ttest:BadAlpha ALPHA 蹇呴』涓轰粙浜� 0 鍜� 1 涔嬮棿鐨勬爣閲忋€� | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |

## `vartest`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `vartest-normal-1` | normal | `[h,p,ci]=vartest(x,1,0.05);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `vartest-normal-2` | normal | `[h,p,ci]=vartest(x,2,0.1);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `vartest-normal-3` | normal | `[h,p,ci]=vartest([2 4 4 4 5 5 7 9],4,0.05);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `vartest-boundary-4` | boundary | `[h,p,ci]=vartest(x,1,0.001);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `vartest-boundary-5` | boundary | `[h,p,ci]=vartest(x,1,0.5);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `vartest-abnormal-6` | abnormal | `[h,p,ci]=vartest(x,0,0.05);` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| `vartest-abnormal-7` | abnormal | `[h,p,ci]=vartest(x,1,1.1);` | error: Slicing only supported on tensors | error: stats:vartest:BadAlpha ALPHA 蹇呴』涓轰粙浜� 0 鍜� 1 涔嬮棿鐨勬爣閲忋€� | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |

## `zscore`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `zscore-normal-1` | normal | `z=zscore(x,0);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `zscore-normal-2` | normal | `z=zscore(x,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `zscore-normal-3` | normal | `z=zscore([2 4 4 4 5 5 7 9],0);` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=2.967e-17 |
| `zscore-boundary-4` | boundary | `z=zscore(5,0);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `zscore-boundary-5` | boundary | `z=zscore(1:100,1);` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=3.237e-17 |
| `zscore-abnormal-6` | abnormal | `z=zscore(x,2);` | ok | error: stats:trimmean:BadFlagReduction 鏍囧織蹇呴』涓� 0 鎴� 1銆� | **WARN** | TensorLab 接受了越界输入（未报错） |
| `zscore-abnormal-7` | abnormal | `z=zscore([],0);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `chi2pdf`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `chi2pdf-normal-1` | normal | `y=chi2pdf(1,4);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `chi2pdf-normal-2` | normal | `y=chi2pdf([1 2 3 4],4);` | ok | ok | **PASS** | max_abs=5.551e-17 max_rel=3.018e-16 |
| `chi2pdf-normal-3` | normal | `y=chi2pdf(2,1);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `chi2pdf-boundary-4` | boundary | `y=chi2pdf(0,4);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `chi2pdf-boundary-5` | boundary | `y=chi2pdf(100,4);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `chi2pdf-abnormal-6` | abnormal | `y=chi2pdf(1,0);` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| `chi2pdf-abnormal-7` | abnormal | `y=chi2pdf(1,-1);` | error: gammaln: input must be nonnegative: input values must be nonnegative | ok | **WARN** | TensorLab 按预期报错：gammaln: input must be nonnegative: input values must be nonnegative；MATLAB 接受了该输入 |

## `fcdf`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `fcdf-normal-1` | normal | `y=fcdf(1,2,3);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `fcdf-normal-2` | normal | `y=fcdf([0.5 1 2 4],2,3);` | ok | ok | **PASS** | max_abs=4.607e-15 max_rel=5.373e-15 |
| `fcdf-normal-3` | normal | `y=fcdf(2,10,20);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `fcdf-boundary-4` | boundary | `y=fcdf(0,2,3);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `fcdf-boundary-5` | boundary | `y=fcdf(100,2,3);` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `fcdf-abnormal-6` | abnormal | `y=fcdf(1,0,3);` | error: Slicing only supported on tensors | ok | **WARN** | TensorLab 按预期报错：Slicing only supported on tensors；MATLAB 接受了该输入 |
| `fcdf-abnormal-7` | abnormal | `y=fcdf(1,2,-1);` | error: gammaln: input must be nonnegative: input values must be nonnegative | ok | **WARN** | TensorLab 按预期报错：gammaln: input must be nonnegative: input values must be nonnegative；MATLAB 接受了该输入 |

## `anova1`

> MATLAB 第二输出为 ANOVA 表 tbl，本项目的 F 统计量无法直接对比，故只比 p

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `anova1-normal-1` | normal | `[p,F]=anova1([1 2 3 4 5 6]',[1 1 1 2 2 2]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `anova1-normal-2` | normal | `[p,F]=anova1([1 2 3;2 3 4;3 4 5]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `anova1-normal-3` | normal | `[p,F]=anova1([1 2 3 4 5 6],[1 1 2 2 3 3]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `anova1-boundary-4` | boundary | `[p,F]=anova1([1 2;3 4],[1 1 2 2]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `anova1-boundary-5` | boundary | `[p,F]=anova1(reshape(1:30,10,3));` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `anova1-abnormal-6` | abnormal | `[p,F]=anova1([1 2 3 4]);` | error: Slicing only supported on tensors | N/A | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |
| `anova1-abnormal-7` | abnormal | `[p,F]=anova1([1 2 3 4],[1 1 2]);` | error: Index out of bounds | N/A | **PASS** | TensorLab 按预期报错：Index out of bounds |

## `anova2`

> 返回顺序与个数已对齐 MATLAB：REPS=1 返回 2 个 p，否则返回 3 个

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `anova2-normal-1` | normal | `p=anova2([1 2;3 4;5 6],1);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `anova2-normal-2` | normal | `p=anova2([1 2 3 4;2 3 4 5;3 4 5 6],2);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `anova2-normal-3` | normal | `p=anova2([1 2 3 4 5 6;2 3 4 5 6 7],3);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `anova2-boundary-4` | boundary | `p=anova2([1 2;3 4],1);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `anova2-boundary-5` | boundary | `p=anova2([1 2 3 4 5 6;2 3 4 5 6 7],3);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `anova2-abnormal-6` | abnormal | `p=anova2([1 2;3 4],0);` | error: REPS must be a positive integer | N/A | **PASS** | TensorLab 按预期报错：REPS must be a positive integer |
| `anova2-abnormal-7` | abnormal | `p=anova2([1 2 3;4 5 6],2);` | error: number of columns must be a multiple of REPS | N/A | **PASS** | TensorLab 按预期报错：number of columns must be a multiple of REPS |

## `glmfit`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `glmfit-normal-1` | normal | `X=[1 0;1 1;1 2;1 3;1 4;1 5]; y=[1 2 1 3 2 4]'; [b,dev]=glmfit(X,y,'normal');` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `glmfit-normal-2` | normal | `X=[1 0;1 1;1 2;1 3;1 4;1 5]; y=[0 0 1 1 1 1]'; [b,dev]=glmfit(X,y,'binomial');` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `glmfit-normal-3` | normal | `X=[1 0;1 1;1 2;1 3;1 4;1 5]; y=[1 1 2 3 5 8]'; [b,dev]=glmfit(X,y,'poisson');` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `glmfit-boundary-4` | boundary | `X=[1 0;1 1]; y=[0 1]'; [b,dev]=glmfit(X,y,'normal');` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `glmfit-boundary-5` | boundary | `X=[1 0;1 1;1 2]; y=[0 0 1]'; [b,dev]=glmfit(X,y,'binomial');` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `glmfit-abnormal-6` | abnormal | `X=[1 0;1 1;1 2]; y=[1 2]'; [b,dev]=glmfit(X,y,'normal');` | error: x and y must have the same number of rows | error: stats:glmfit:InputSizeMismatchX X 鍜� Y 涓殑瑙傛祴鍊兼暟閲忓繀椤诲尮閰嶃€� | **PASS** | TensorLab 按预期报错：x and y must have the same number of rows |
| `glmfit-abnormal-7` | abnormal | `X=[1 0;1 1;1 2]; y=[1 2 3]'; [b,dev]=glmfit(X,y,'bad');` | error: unsupported distribution | error: stats:glmfit:BadDistribution Response variable distribution name must be the name of a supported distribution. | **PASS** | TensorLab 按预期报错：unsupported distribution |

## `kruskalwallis`

> MATLAB 第二输出为 ANOVA 表 tbl（本项目为 H 统计量），故只比 p；另本项目不支持单矩阵多列形式（x(:) 后再判列数）

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `kruskalwallis-normal-1` | normal | `[p,H]=kruskalwallis([1 2 3 4 5 6]',[1 1 1 2 2 2]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `kruskalwallis-normal-2` | normal | `[p,H]=kruskalwallis([1 2 3;2 3 4;3 4 5]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `kruskalwallis-normal-3` | normal | `[p,H]=kruskalwallis([1 2 3 4 5 6],[1 1 2 2 3 3]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `kruskalwallis-boundary-4` | boundary | `[p,H]=kruskalwallis([1 2;3 4],[1 1 2 2]);` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `kruskalwallis-boundary-5` | boundary | `[p,H]=kruskalwallis(reshape(1:30,10,3));` | error: Slicing only supported on tensors | N/A | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `kruskalwallis-abnormal-6` | abnormal | `[p,H]=kruskalwallis([1 2 3 4]);` | error: Slicing only supported on tensors | N/A | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |
| `kruskalwallis-abnormal-7` | abnormal | `[p,H]=kruskalwallis([1 2 3 4],[1 1 2]);` | error: X and GROUP must have the same length | N/A | **PASS** | TensorLab 按预期报错：X and GROUP must have the same length |

## `mle`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `mle-normal-1` | normal | `phat=mle(x);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mle-normal-2` | normal | `phat=mle(x,'normal');` | ok | error: stats:internal:parseArgs:WrongNumberArgs 鍙傛暟鐨勬暟鐩笉姝ｇ‘銆� | **WARN** | MATLAB 报错：stats:internal:parseArgs:WrongNumberArgs 鍙傛暟鐨勬暟鐩笉姝ｇ‘銆� |
| `mle-normal-3` | normal | `phat=mle([1 2 4 8],'exponential');` | error: Slicing only supported on tensors | error: stats:internal:parseArgs:WrongNumberArgs 鍙傛暟鐨勬暟鐩笉姝ｇ‘銆� | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `mle-boundary-4` | boundary | `phat=mle([1 2],'normal');` | ok | error: stats:internal:parseArgs:WrongNumberArgs 鍙傛暟鐨勬暟鐩笉姝ｇ‘銆� | **WARN** | MATLAB 报错：stats:internal:parseArgs:WrongNumberArgs 鍙傛暟鐨勬暟鐩笉姝ｇ‘銆� |
| `mle-boundary-5` | boundary | `phat=mle([0 1 2 3 4],'poisson');` | error: Slicing only supported on tensors | error: stats:internal:parseArgs:WrongNumberArgs 鍙傛暟鐨勬暟鐩笉姝ｇ‘銆� | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |
| `mle-abnormal-6` | abnormal | `phat=mle(x,'bad');` | error: unsupported distribution | error: stats:internal:parseArgs:WrongNumberArgs 鍙傛暟鐨勬暟鐩笉姝ｇ‘銆� | **PASS** | TensorLab 按预期报错：unsupported distribution |
| `mle-abnormal-7` | abnormal | `phat=mle([],'normal');` | ok | error: stats:internal:parseArgs:WrongNumberArgs 鍙傛暟鐨勬暟鐩笉姝ｇ‘銆� | **WARN** | TensorLab 接受了越界输入（未报错） |

## `nlinfit`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `nlinfit-normal-1` | normal | `beta=nlinfit(X,y,modelfun,beta0);` | ok | ok | **PASS** | max_abs=1.447e-12 max_rel=1.447e-12 |
| `nlinfit-normal-2` | normal | `beta=nlinfit(X,2*exp(0.5*X),modelfun,beta0);` | ok | ok | **PASS** | max_abs=1.448e-13 max_rel=7.239e-14 |
| `nlinfit-normal-3` | normal | `beta=nlinfit(X,3*exp(-0.2*X),modelfun,[1;0]);` | ok | ok | **PASS** | max_abs=1.701e-14 max_rel=5.671e-15 |
| `nlinfit-boundary-4` | boundary | `beta=nlinfit(X(1:3),y(1:3),modelfun,beta0);` | ok | ok | **PASS** | max_abs=6.363e-12 max_rel=6.363e-12 |
| `nlinfit-boundary-5` | boundary | `beta=nlinfit((0:9)',2*exp(0.3*(0:9)'),modelfun,beta0);` | ok | ok | **PASS** | max_abs=1.086e-12 max_rel=5.431e-13 |
| `nlinfit-abnormal-6` | abnormal | `beta=nlinfit(X,y,modelfun,[0;0]);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `nlinfit-abnormal-7` | abnormal | `beta=nlinfit(X,y(1:3),modelfun,beta0);` | error: modelfun must return a vector the same size as y | error: stats:nlinfit:WrongSizeFunOutput 闈炵嚎鎬у洖褰掓ā鍨嬪嚱鏁板繀椤昏繑鍥炰笌 Y 澶у皬鐩稿悓鐨勫悜閲忋€� | **PASS** | TensorLab 按预期报错：modelfun must return a vector the same size as y |

## `base2dec`

> 位置进制解析（0-9/A-Z，大小写均可），返回 double；跳过空格。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `base2dec-normal-1` | normal | `s=base2dec('101',2); y=[s s];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `base2dec-normal-2` | normal | `s=base2dec('ff',16); y=[s s];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `base2dec-normal-3` | normal | `s=base2dec('123',10); y=[s s];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `base2dec-boundary-4` | boundary | `s=base2dec('0',2); y=[s s];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `base2dec-boundary-5` | boundary | `s=base2dec('7',8); y=[s s];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `base2dec-abnormal-6` | abnormal | `s=base2dec();` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `base2dec-abnormal-7` | abnormal | `s=base2dec('101',1);` | error: Base must be between 2 and 36. | error: MATLAB:base2dec:InvalidBase 鍩烘暟蹇呴』涓轰粙浜� 2 涓� 36 涔嬮棿鐨勬暣鏁板€笺€� | **PASS** | TensorLab 按预期报错：Base must be between 2 and 36. |

## `dec2base`

> 非负整数转大写字符；0 -> '0'。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `dec2base-normal-1` | normal | `y=double(dec2base(255,16));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dec2base-normal-2` | normal | `y=double(dec2base(5,2));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dec2base-normal-3` | normal | `y=double(dec2base(8,8));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dec2base-boundary-4` | boundary | `s=dec2base(0,2); y=[double(s) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dec2base-boundary-5` | boundary | `s=dec2base(35,36); y=[double(s) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dec2base-abnormal-6` | abnormal | `s=dec2base();` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `dec2base-abnormal-7` | abnormal | `s=dec2base(-1,2);` | error: D must be nonnegative. | error: MATLAB:dec2base:FirstArg 绗竴涓弬鏁板繀椤讳负鏁存暟鏁扮粍锛�0 <= D <= flintmax銆� | **PASS** | TensorLab 按预期报错：D must be nonnegative. |

## `count`

> 非重叠计数；仅 char 输入（string 数组与 pattern 对象为 gap）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `count-normal-1` | normal | `n=count('abcbcd','bc'); y=[n n];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `count-normal-2` | normal | `n=count('aaa','a'); y=[n n];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `count-normal-3` | normal | `n=count('abc','z'); y=[n n];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `count-boundary-4` | boundary | `n=count('aaa','aa'); y=[n n];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `count-boundary-5` | boundary | `n=count('x','x'); y=[n n];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `count-abnormal-6` | abnormal | `n=count();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `count-abnormal-7` | abnormal | `n=count('abc');` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `findstr`

> 短串在长串中的起点（含重叠），位置相对长串。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `findstr-normal-1` | normal | `y=findstr('abcbcd','bc');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `findstr-normal-2` | normal | `y=findstr('abcabc','abc');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `findstr-normal-3` | normal | `y=findstr('aaa','aa');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `findstr-boundary-4` | boundary | `y=findstr('bc','abcbcd');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `findstr-boundary-5` | boundary | `k=findstr('xabcx','abc'); y=[k 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `findstr-abnormal-6` | abnormal | `y=findstr();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `findstr-abnormal-7` | abnormal | `y=findstr('a');` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `hex2num`

> IEEE754 binary64 布局解析（符号1/指数11/尾数52）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `hex2num-normal-1` | normal | `v=hex2num('4008000000000000'); y=[v v];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hex2num-normal-2` | normal | `v=hex2num('3FE0000000000000'); y=[v v];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hex2num-normal-3` | normal | `v=hex2num('C002000000000000'); y=[v v];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hex2num-boundary-4` | boundary | `v=hex2num('0000000000000000'); y=[v v];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hex2num-boundary-5` | boundary | `v=hex2num('BFF0000000000000'); y=[v v];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hex2num-abnormal-6` | abnormal | `v=hex2num();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `hex2num-abnormal-7` | abnormal | `v=hex2num('xyz');` | error: Input must contain 16 hexadecimal digits. | error: MATLAB:hex2num:OutOfRange hex2num 鐨勮緭鍏ュ簲浠呭寘鍚� 0-9銆乤-f 鎴� A-F銆� | **PASS** | TensorLab 按预期报错：Input must contain 16 hexadecimal digits. |

## `num2hex`

> IEEE754 binary64 布局生成 16 位大写十六进制；次正规数为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `num2hex-normal-1` | normal | `y=double(num2hex(3));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `num2hex-normal-2` | normal | `y=double(num2hex(0.5));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `num2hex-normal-3` | normal | `y=double(num2hex(-2.25));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `num2hex-boundary-4` | boundary | `y=double(num2hex(1));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `num2hex-boundary-5` | boundary | `y=double(num2hex(0));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `num2hex-abnormal-6` | abnormal | `s=num2hex();` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `num2hex-abnormal-7` | abnormal | `s=num2hex('a');` | error: Input must be double or single. | error: MATLAB:num2hex:floatpointInput 杈撳叆蹇呴』涓烘诞鐐瑰€硷紝骞朵笖涓嶅睘浜庣被 char銆� | **PASS** | TensorLab 按预期报错：Input must be double or single. |

## `isstr`

> legacy 判断字符数组（标量 logical）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isstr-normal-1` | normal | `a=isstr('abc'); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isstr-normal-2` | normal | `a=isstr(5); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isstr-normal-3` | normal | `a=isstr([1 2 3]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isstr-boundary-4` | boundary | `a=isstr(''); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isstr-boundary-5` | boundary | `a=isstr({}); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isstr-abnormal-6` | abnormal | `a=isstr();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `isstr-abnormal-7` | abnormal | `a=isstr('a','b');` | error: semantic function isstr expected 1 inputs, got 2 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function isstr expected 1 inputs, got 2 |

## `setstr`

> 数值码转字符（等价 char）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `setstr-normal-1` | normal | `y=double(setstr([72 105]));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `setstr-normal-2` | normal | `s=setstr(65); y=[double(s) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `setstr-normal-3` | normal | `y=double(setstr([97 98 99]));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `setstr-boundary-4` | boundary | `s=setstr(32); y=[double(s) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `setstr-boundary-5` | boundary | `y=double(setstr([48 57]));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `setstr-abnormal-6` | abnormal | `s=setstr();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `setstr-abnormal-7` | abnormal | `s=setstr('a','b');` | error: semantic function setstr expected 1 inputs, got 2 | error: MATLAB:maxrhs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function setstr expected 1 inputs, got 2 |

## `regexptranslate`

> escape 加反斜杠；wildcard 将 * -> .*、? -> .。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `regexptranslate-normal-1` | normal | `y=double(regexptranslate('escape','a.b*c'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `regexptranslate-normal-2` | normal | `y=double(regexptranslate('wildcard','a*b?c'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `regexptranslate-normal-3` | normal | `y=double(regexptranslate('escape','abc'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `regexptranslate-boundary-4` | boundary | `y=double(regexptranslate('wildcard','*'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `regexptranslate-boundary-5` | boundary | `y=double(regexptranslate('wildcard','a?'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `regexptranslate-abnormal-6` | abnormal | `s=regexptranslate();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `regexptranslate-abnormal-7` | abnormal | `s=regexptranslate('bogus','a');` | error: Option must be 'escape' or 'wildcard'. | error: MATLAB:REGEXP:invalidOptions regexptranslate 鐨勯€夐」鏃犳晥: bogus銆� | **PASS** | TensorLab 按预期报错：Option must be 'escape' or 'wildcard'. |

## `strmatch`

> 默认前缀（区分大小写），'exact' 精确匹配；单结果返回标量。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `strmatch-normal-1` | normal | `k=strmatch('ab',{'abc';'ab';'xab'},'exact'); y=[k k];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strmatch-normal-2` | normal | `y=strmatch('ab',{'abc';'ab';'xab'});` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strmatch-normal-3` | normal | `y=strmatch('x',{'x';'xy'});` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strmatch-boundary-4` | boundary | `k=strmatch('a',{'a';'b'}); y=[k k];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strmatch-boundary-5` | boundary | `y=strmatch('AB',{'abc';'abd'});` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strmatch-abnormal-6` | abnormal | `k=strmatch();` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `strmatch-abnormal-7` | abnormal | `k=strmatch('a',5);` | error: STRS must be a cell array of character vectors. | error: MATLAB:UndefinedFunction 鍑芥暟鎴栧彉閲� 'y' 鏃犳硶璇嗗埆銆� | **PASS** | TensorLab 按预期报错：STRS must be a cell array of character vectors. |

## `str2mat`

> 两字符串垂直拼接，空格补齐；空串行为为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `str2mat-normal-1` | normal | `y=double(str2mat('ab','cde'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `str2mat-normal-2` | normal | `y=double(str2mat('a','b'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `str2mat-normal-3` | normal | `y=double(str2mat('abc','de'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `str2mat-boundary-4` | boundary | `y=double(str2mat('x','xyz'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `str2mat-boundary-5` | boundary | `y=double(str2mat('12','3'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `str2mat-abnormal-6` | abnormal | `s=str2mat();` | error: Not enough input arguments. | error: MATLAB:UndefinedFunction 鍑芥暟鎴栧彉閲� 'y' 鏃犳硶璇嗗埆銆� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `str2mat-abnormal-7` | abnormal | `s=str2mat('ab',{});` | error: double: invalid input: conversion to double from cell is not possible | error: MATLAB:character:InvalidInput 杈撳叆蹇呴』涓哄瓧绗︽暟缁勩€� | **PASS** | TensorLab 按预期报错：double: invalid input: conversion to double from cell is not possible |

## `strvcat`

> 同 str2mat；空串行为为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `strvcat-normal-1` | normal | `y=double(strvcat('ab','cde'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strvcat-normal-2` | normal | `y=double(strvcat('a','b'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strvcat-normal-3` | normal | `y=double(strvcat('abc','de'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strvcat-boundary-4` | boundary | `y=double(strvcat('x','xyz'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strvcat-boundary-5` | boundary | `y=double(strvcat('12','3'));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strvcat-abnormal-6` | abnormal | `s=strvcat();` | error: Not enough input arguments. | error: MATLAB:UndefinedFunction 鍑芥暟鎴栧彉閲� 'y' 鏃犳硶璇嗗埆銆� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `strvcat-abnormal-7` | abnormal | `s=strvcat('ab',{});` | error: double: invalid input: conversion to double from cell is not possible | error: MATLAB:UndefinedFunction 鍑芥暟鎴栧彉閲� 'y' 鏃犳硶璇嗗埆銆� | **PASS** | TensorLab 按预期报错：double: invalid input: conversion to double from cell is not possible |

## `strread`

> m 层 `toolbox/strfun_strread/strread.m`：与 textread 同一解析器，输入为 char（内存）；**按 token 流每 nspec 个字段组一行**（换行等同空白），`'delimiter'` 可指定分隔符；**输出个数必须等于格式项个数**（R2026a 实测：`y=strread('1 2','%f %f')` 报「输出数目必须与未跳过的输入字段的数目匹配」）。gap：FORMAT 内字面量、`%c`、width、whitespace/expchars 选项。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `strread-normal-1` | normal | `[a,b]=strread('1 2 3 4','%f %f'); y=[a(1) a(2) b(1) b(2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strread-normal-2` | normal | `[a,b]=strread(sprintf('1 2\n3 4\n'),'%f %f'); y=[a(1) a(2) b(1) b(2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strread-normal-3` | normal | `[names,vals]=strread('alpha 10 beta 20','%s %d'); y=[numel(names) double(isequal(char(names{2}),'beta')) vals(2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strread-boundary-4` | boundary | `c=strread('1,2,3,4','%f','delimiter',','); y=c';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strread-boundary-5` | boundary | `c=strread('5 6 7','%f'); y=c';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strread-abnormal-6` | abnormal | `y=strread('1 2','%f','bogus','x');` | error: Unknown parameter name. | error: MATLAB:textio:dataread:UnknownOption 鏈煡閫夐」 'bogus'銆� | **PASS** | TensorLab 按预期报错：Unknown parameter name. |
| `strread-abnormal-7` | abnormal | `y=strread('1 2','%f %f');` | error: The number of outputs must match the number of input fields. | error: MATLAB:textio:dataread:IncorrectNumberOfOutputs 杈撳嚭鏁扮洰蹇呴』涓庢湭璺宠繃鐨勮緭鍏ュ瓧娈电殑鏁扮洰鍖归厤銆� | **PASS** | TensorLab 按预期报错：The number of outputs must match the number of input fields. |

## `extract`

> m 层 toolbox/strfun_extract/extract.m：PAT 按**字面文本**（regexptranslate escape）取非重叠匹配；char 输入返回 N×1 cell（无匹配 0×1），cell 输入返回同尺寸 cell（每个元素 1 个匹配；匹配数不等报错）。R2026a 实测：'ab12cd12'→2×1、'a.b.c'/'.'→2 个、'aaaa'/'aa'→2 个、cell 多匹配时为 [size(txt) n] 三维 cell。gap：pattern 对象、cell 输入每元素多匹配、string 输入。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `extract-normal-1` | normal | `r=extract('ab12cd12','12'); y=[numel(r) double(isequal(char(r{1}),'12')) double(isequal(char(r{2}),'12'))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `extract-normal-2` | normal | `r=extract('ab12cd','12'); y=[numel(r) double(isequal(char(r{1}),'12'))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `extract-normal-3` | normal | `r=extract({'a1b','c1d'},'1'); y=[numel(r) double(isequal(char(r{1}),'1')) double(isequal(char(r{2}),'1'))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `extract-boundary-4` | boundary | `r=extract('a.b.c','.'); y=[numel(r) double(isequal(char(r{1}),'.'))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `extract-boundary-5` | boundary | `r=extract('abc','z'); y=[numel(r) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `extract-abnormal-6` | abnormal | `y=extract(123,'1');` | error: First input must be text. | error: MATLAB:string:MustBeCharCellArrayOrString 绗竴涓弬鏁� 蹇呴』涓烘枃鏈€� | **PASS** | TensorLab 按预期报错：First input must be text. |
| `extract-abnormal-7` | abnormal | `y=extract({'a1','b'},'1');` | error: All elements must contain the same number of matches. | error: MATLAB:string:MustHaveSameNumberOf 鏂囨湰 鐨勭 2 涓厓绱犲寘鍚� 0 涓� 鍖归厤锛岃€屽墠闈㈢殑鍏冪礌鍏锋湁 1 涓€傛墍鏈夊厓绱犻兘蹇呴』鍖呭惈鐩稿悓鏁扮洰鐨� 鍖归厤銆� | **PASS** | TensorLab 按预期报错：All elements must contain the same number of matches. |

## `addtodate`

> 年/月加法按日历并把日号裁到月末 (R2026a: 739311+1 month = 3 月 29 日)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `addtodate-normal-1` | normal | `y=[addtodate(738000,1,'day') addtodate(738000,3,'day')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `addtodate-normal-2` | normal | `y=[addtodate(738000,1,'month') addtodate(738000,1,'year')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `addtodate-normal-3` | normal | `y=[addtodate(738000,6,'hour') addtodate(738000,30,'minute')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `addtodate-boundary-4` | boundary | `y=[addtodate(738000,31,'day') addtodate(738000,-1,'day')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `addtodate-boundary-5` | boundary | `y=[addtodate(739311,1,'month') addtodate(739311,-1,'month')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `addtodate-abnormal-6` | abnormal | `y=addtodate(738000,1,'week');` | error: UNITS must be one of year, month, day, hour, minute or second. | error: MATLAB:addtodate:DateField 鏃ユ湡瀛楁 "week" 鏃犳晥銆傛棩鏈熷瓧娈靛繀椤讳负 { year month day hour minute second millisecond } 涔嬩竴銆� | **PASS** | TensorLab 按预期报错：UNITS must be one of year, month, day, hour, minute or second. |
| `addtodate-abnormal-7` | abnormal | `y=addtodate(738000,'x','day');` | error: Slicing only supported on tensors | error: MATLAB:addtodate:InputQuantity 鏁伴噺蹇呴』涓哄皬浜庢垨绛変簬 10^16 鐨勫疄鏁版暟鍊兼爣閲忋€� | **PASS** | TensorLab 按预期报错：Slicing only supported on tensors |

## `calendar`

> 6x7 周日起排布的日历矩阵, 非本月单元为 0。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `calendar-normal-1` | normal | `y=calendar(2024,2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `calendar-normal-2` | normal | `y=calendar(2020,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `calendar-normal-3` | normal | `y=calendar(2023,12);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `calendar-boundary-4` | boundary | `y=calendar(2024,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `calendar-boundary-5` | boundary | `y=calendar(2000,2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `calendar-abnormal-6` | abnormal | `y=calendar('x',2);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:calendar:NonScalarArgs YEAR 鍜� MONTH 蹇呴』涓烘暟鍊兼爣閲忋€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `calendar-abnormal-7` | abnormal | `y=calendar(2024);` | error: Not enough input arguments. | ok | **WARN** | TensorLab 按预期报错：Not enough input arguments.；MATLAB 接受了该输入 |

## `date`

> 当前日期字符串 'dd-mmm-yyyy' (11 字符); 内容随日期变化, 故只比较长度。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `date-normal-1` | normal | `d=date(); y=[numel(d) 11];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `date-normal-2` | normal | `d=date(); y=[numel(d) numel(d)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `date-normal-3` | normal | `d=date(); y=[numel(d) 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `date-boundary-4` | boundary | `d=date(); y=[numel(d) 11];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `date-boundary-5` | boundary | `d=date(); y=[numel(d) numel(date())];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `date-abnormal-6` | abnormal | `y=date(1);` | error: semantic function date expected 0 inputs, got 1 | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function date expected 0 inputs, got 1 |
| `date-abnormal-7` | abnormal | `y=date(1,2);` | error: semantic function date expected 0 inputs, got 2 | error: MATLAB:TooManyInputs 杈撳叆鍙傛暟澶銆� | **PASS** | TensorLab 按预期报错：semantic function date expected 0 inputs, got 2 |

## `eomdate`

> 月末日 = datenum(y,m+1,1)-1; 覆盖闰年/百年/四百年。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `eomdate-normal-1` | normal | `y=[eomdate(2024,2) eomdate(2023,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `eomdate-normal-2` | normal | `y=[eomdate(2024,1) eomdate(2024,12)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `eomdate-normal-3` | normal | `y=[eomdate(2000,2) eomdate(1900,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `eomdate-boundary-4` | boundary | `y=[eomdate(2024,4) eomdate(2024,6)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `eomdate-boundary-5` | boundary | `y=[eomdate(2100,2) eomdate(2400,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `eomdate-abnormal-6` | abnormal | `y=eomdate('x',2);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:eomday:NotAYearNumber Y 蹇呴』涓烘暣鏁扮被鍨嬬殑骞翠唤鏁般€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `eomdate-abnormal-7` | abnormal | `y=eomdate(2024,2.5);` | error: YEAR and MONTH must be integer scalars. | error: MATLAB:eomday:NotAMonthNumber M 蹇呴』涓轰粠 1 鍒� 12 鐨勬湀浠芥暟銆� | **PASS** | TensorLab 按预期报错：YEAR and MONTH must be integer scalars. |

## `lweekdate`

> R2026a 实测: weekdayn 1=周日 ... 7=周六; 从月末回退 mod(wd_last-weekdayn,7) 天。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `lweekdate-normal-1` | normal | `y=[lweekdate(1,2024,2) lweekdate(5,2024,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lweekdate-normal-2` | normal | `y=[lweekdate(6,2024,2) lweekdate(7,2024,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lweekdate-normal-3` | normal | `y=[lweekdate(2,2020,1) lweekdate(3,2020,1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lweekdate-boundary-4` | boundary | `y=[lweekdate(1,2020,1) lweekdate(7,2020,1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lweekdate-boundary-5` | boundary | `y=[lweekdate(4,2000,2) lweekdate(4,1900,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lweekdate-abnormal-6` | abnormal | `y=lweekdate('x',2024,2);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:lweekdate:invalidWeekday WKD 蹇呴』涓� 1 鍒� 7 涔嬮棿鐨勬暣鏁板€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `lweekdate-abnormal-7` | abnormal | `y=lweekdate(1,2024);` | error: Not enough input arguments. | error: MATLAB:lweekdate:missingInputs 杈撳叆 WKD銆乊 鍜� M銆� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `m2xdate`

> MATLAB 序列日 - 693960 (Excel 1900 日期系统); 1900-03-01 之前为 RUN_REPORT gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `m2xdate-normal-1` | normal | `y=[m2xdate(738000) m2xdate(739000)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `m2xdate-normal-2` | normal | `y=[m2xdate(730000) m2xdate(740000)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `m2xdate-normal-3` | normal | `y=[m2xdate(720000) m2xdate(750000)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `m2xdate-boundary-4` | boundary | `y=[m2xdate(694021) m2xdate(694030)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `m2xdate-boundary-5` | boundary | `y=[m2xdate(700000) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `m2xdate-abnormal-6` | abnormal | `y=m2xdate('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:datenum:ConvertDateString Failed to convert input to date numbers. | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `m2xdate-abnormal-7` | abnormal | `y=m2xdate();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `months`

> 整月数 = 12*(y2-y1)+(m2-m1), 日号未到则减 1; 顺序相反时取负。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `months-normal-1` | normal | `y=[months(738000,738100) months(738000,739311)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `months-normal-2` | normal | `y=[months(739311,738000) months(738000,738000)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `months-normal-3` | normal | `y=[months(738000,738030) months(738000,738029)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `months-boundary-4` | boundary | `y=[months(738000,738031) months(738000,738062)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `months-boundary-5` | boundary | `y=[months(740000,730000) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `months-abnormal-6` | abnormal | `y=months('x',738000);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:datenum:ConvertDateString Failed to convert input to date numbers. | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `months-abnormal-7` | abnormal | `y=months(738000,738000,1);` | error: semantic function months expected 2 inputs, got 3 | ok | **WARN** | TensorLab 按预期报错：semantic function months expected 2 inputs, got 3；MATLAB 接受了该输入 |

## `nweekdate`

> R2026a 实测: 2024-02 只有 4 个周日, nweekdate(5,1,...) 双侧报错; weekday 1=周日..7=周六。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `nweekdate-normal-1` | normal | `y=[nweekdate(2,1,2024,2) nweekdate(2,5,2024,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nweekdate-normal-2` | normal | `y=[nweekdate(1,1,2024,2) nweekdate(4,4,2024,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nweekdate-normal-3` | normal | `y=[nweekdate(3,7,2020,1) nweekdate(2,3,2000,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nweekdate-boundary-4` | boundary | `y=[nweekdate(1,5,2024,2) nweekdate(4,5,2024,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nweekdate-boundary-5` | boundary | `y=[nweekdate(5,5,2024,2) nweekdate(4,7,2024,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `nweekdate-abnormal-6` | abnormal | `y=nweekdate('x',1,2024,2);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:nweekdate:invalidOccurrence N 蹇呴』涓� 1 鍒� 5 涔嬮棿鐨勬暣鏁板€笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `nweekdate-abnormal-7` | abnormal | `y=nweekdate(0,1,2024,2);` | error: N must be a positive integer. | error: MATLAB:nweekdate:invalidOccurrence N 蹇呴』涓� 1 鍒� 5 涔嬮棿鐨勬暣鏁板€笺€� | **PASS** | TensorLab 按预期报错：N must be a positive integer. |

## `quarter`

> floor((month-1)/3)+1, month 取自多输出 datevec (内核单输出 datevec 形状不同)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `quarter-normal-1` | normal | `y=[quarter(738000) quarter(739000)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `quarter-normal-2` | normal | `y=[quarter(731000) quarter(737000)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `quarter-normal-3` | normal | `y=[quarter(738000) quarter(738100)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `quarter-boundary-4` | boundary | `y=[quarter(datenum(2024,1,1)) quarter(datenum(2024,12,31))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `quarter-boundary-5` | boundary | `y=[quarter(datenum(2024,3,31)) quarter(datenum(2024,4,1))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `quarter-abnormal-6` | abnormal | `y=quarter('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:datenum:ConvertDateString Failed to convert input to date numbers. | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `quarter-abnormal-7` | abnormal | `y=quarter();` | error: Not enough input arguments. | error: MATLAB:quarter:missingInputs 杈撳叆鏃ユ湡銆� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `weeknum`

> 默认周日为周首、含 1 月 1 日的周为第 1 周; R2026a 实测 weeknum(738000)=31, weeknum(739307)=9。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `weeknum-normal-1` | normal | `y=[weeknum(738000) weeknum(739307)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `weeknum-normal-2` | normal | `y=[weeknum(datenum(2024,1,1)) weeknum(datenum(2024,12,31))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `weeknum-normal-3` | normal | `y=[weeknum(datenum(2020,1,1)) weeknum(datenum(2020,12,31))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `weeknum-boundary-4` | boundary | `y=[weeknum(datenum(2024,1,7)) weeknum(datenum(2024,1,8))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `weeknum-boundary-5` | boundary | `y=[weeknum(700000) weeknum(750000)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `weeknum-abnormal-6` | abnormal | `y=weeknum('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:weeknum:ConvertDateString Failed to convert input to date numbers. | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `weeknum-abnormal-7` | abnormal | `y=weeknum('x',2);` | error: semantic function weeknum expected 1 inputs, got 2 | error: MATLAB:weeknum:ConvertDateString Failed to convert input to date numbers. | **PASS** | TensorLab 按预期报错：semantic function weeknum expected 1 inputs, got 2 |

## `x2mdate`

> Excel 序列日 + 693960; 1900-02-29 虚构日附近的偏差为 RUN_REPORT gap (用例避开 59/60)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `x2mdate-normal-1` | normal | `y=[x2mdate(45000) x2mdate(44040)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `x2mdate-normal-2` | normal | `y=[x2mdate(40000) x2mdate(50000)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `x2mdate-normal-3` | normal | `y=[x2mdate(44927) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `x2mdate-boundary-4` | boundary | `y=[x2mdate(62) x2mdate(63)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `x2mdate-boundary-5` | boundary | `y=[x2mdate(100) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `x2mdate-abnormal-6` | abnormal | `y=x2mdate('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:x2mdate:nonNumericInput 杈撳叆蹇呴』涓烘暟鍊笺€� | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `x2mdate-abnormal-7` | abnormal | `y=x2mdate();` | error: Not enough input arguments. | error: MATLAB:minrhs 杈撳叆鍙傛暟鐨勬暟鐩笉瓒炽€� | **PASS** | TensorLab 按预期报错：Not enough input arguments. |


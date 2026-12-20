# TensorLab 自写 m 函数测试报告

- 日期：2026-12-09
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261209-205924/`；日志 `target/toolbox-tests/last-run-20261209-205924.log`；逐函数 exit/elapsed `run-trace-functions-20261209-205924.json`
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
| 函数 | 19 |
| 用例 | 137 |
| PASS | 91 |
| FAIL | 0 |
| WARN | 31 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 0 |
| SKIP | 15 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 91 + FAIL 0 + WARN 31 + KNOWN 0 + KNOWN-CASE 0 + SKIP 15 + TIMEOUT 0 + CRASH 0 = **137**；分母（本轮用例数）= **137** ⇒ 相等 ✅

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
| signal | 19 | 137 | 91 | 0 | 0 | 0 | 31 | 0 | 0 | 15 |

## `convn`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `convn-normal-1` | normal | `y=convn(a,b,'full');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `convn-normal-2` | normal | `y=convn(a,b,'same');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `convn-normal-3` | normal | `y=convn(a,b,'valid');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `convn-boundary-4` | boundary | `y=convn(3,2,'full');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `convn-boundary-5` | boundary | `y=convn(ones(3,3),ones(3,3),'full');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `convn-abnormal-6` | abnormal | `y=convn(a,b,'bad');` | error: SHAPE 必须为 'full'、'same' 或 'valid'。 | error: MATLAB:convnc:UnsupportedDataType SHAPE 必须为 'full'、'same' 或 'valid'。 | **PASS** | TensorLab 按预期报错：SHAPE 必须为 'full'、'same' 或 'valid'。 |
| `convn-abnormal-7` | abnormal | `y=convn(a,[],'full');` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `czt`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `czt-normal-1` | normal | `y=czt(x,8,exp(-2i*pi/8),1);` | ok | ok | **PASS** | max_abs=4.958e-14 max_rel=1.377e-15 |
| `czt-normal-2` | normal | `y=czt(x,6,exp(-2i*pi/12),0.9);` | ok | ok | **PASS** | max_abs=3.202e-14 max_rel=5.329e-16 |
| `czt-normal-3` | normal | `y=czt(x,4,exp(-2i*pi/16),0.8);` | ok | ok | **PASS** | max_abs=6.355e-14 max_rel=5.707e-16 |
| `czt-boundary-4` | boundary | `y=czt(x,1,exp(-2i*pi/8),1);` | ok | ok | **PASS** | max_abs=7.229e-15 max_rel=2.008e-16 |
| `czt-boundary-5` | boundary | `y=czt(x,32,exp(-2i*pi/32),1);` | ok | ok | **PASS** | max_abs=1.518e-13 max_rel=4.216e-15 |
| `czt-abnormal-6` | abnormal | `y=czt(x,0,exp(-2i*pi/8),1);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `czt-abnormal-7` | abnormal | `y=czt(x,8,0,1);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `dct`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `dct-normal-1` | normal | `y=dct(x);` | ok | ok | **PASS** | max_abs=5.468e-15 max_rel=4.296e-16 |
| `dct-normal-2` | normal | `y=dct(x,4);` | ok | ok | **PASS** | max_abs=9.159e-16 max_rel=1.832e-16 |
| `dct-normal-3` | normal | `y=dct(x,16);` | ok | ok | **PASS** | max_abs=3.858e-15 max_rel=4.287e-16 |
| `dct-boundary-4` | boundary | `y=dct(x,1);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.220e-16 |
| `dct-boundary-5` | boundary | `y=dct(x,32);` | ok | ok | **PASS** | max_abs=3.775e-15 max_rel=4.891e-16 |
| `dct-abnormal-6` | abnormal | `y=dct(x,0);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `dct-abnormal-7` | abnormal | `y=dct(x,-2);` | ok | error: MATLAB:validators:mustBeNonnegative 位置 3 处的参数无效。 值必须为非负值。 | **WARN** | TensorLab 接受了越界输入（未报错） |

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
| `decimate-abnormal-9` | abnormal | `y=decimate(x,0);` | error: R must be a positive integer | error: MATLAB:decimate:expectedPositive R 应为 正值。 | **PASS** | TensorLab 按预期报错：R must be a positive integer |
| `decimate-abnormal-10` | abnormal | `y=decimate(x,-2);` | error: R must be a positive integer | error: MATLAB:decimate:expectedPositive R 应为 正值。 | **PASS** | TensorLab 按预期报错：R must be a positive integer |

## `findpeaks`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `findpeaks-normal-1` | normal | `[pks,locs]=findpeaks(x);` | ok | ok | **WARN** | shape mismatch（数值一致，形状不同） |
| `findpeaks-normal-2` | normal | `[pks,locs]=findpeaks([0 1 2 1 0 3 0]);` | ok | ok | **WARN** | shape mismatch（数值一致，形状不同） |
| `findpeaks-normal-3` | normal | `[pks,locs]=findpeaks([3 2 1 2 3]);` | ok | ok | **WARN** | shape mismatch（数值一致，形状不同） |
| `findpeaks-boundary-4` | boundary | `[pks,locs]=findpeaks([0 1 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `findpeaks-boundary-5` | boundary | `[pks,locs]=findpeaks([5]);` | ok | error: signal:findpeaks:emptyDataSet 数据集必须包含至少 3 个采样。 | **WARN** | MATLAB 报错：signal:findpeaks:emptyDataSet 数据集必须包含至少 3 个采样。 |
| `findpeaks-abnormal-6` | abnormal | `[pks,locs]=findpeaks([]);` | ok | error: MATLAB:findpeaks:expectedNonempty Y 应为 非空。 | **WARN** | TensorLab 接受了越界输入（未报错） |
| `findpeaks-abnormal-7` | abnormal | `[pks,locs]=findpeaks([1 NaN 2]);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `fir2`

> MATLAB fir2 额外做频率栅格平滑，系数差约 1e-4；本项目保留频率采样法，tol 取 1e-3

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `fir2-normal-1` | normal | `b=fir2(8,f,m);` | ok | ok | **PASS** | max_abs=7.629e-4 max_rel=1.698e-3 |
| `fir2-normal-2` | normal | `b=fir2(16,f,m);` | ok | ok | **PASS** | max_abs=7.629e-4 max_rel=1.698e-3 |
| `fir2-normal-3` | normal | `b=fir2(32,f,m);` | ok | ok | **PASS** | max_abs=7.629e-4 max_rel=1.698e-3 |
| `fir2-boundary-4` | boundary | `b=fir2(2,f,m);` | ok | ok | **PASS** | max_abs=7.629e-4 max_rel=1.698e-3 |
| `fir2-boundary-5` | boundary | `b=fir2(64,f,m);` | ok | ok | **PASS** | max_abs=7.629e-4 max_rel=1.698e-3 |
| `fir2-abnormal-6` | abnormal | `b=fir2(0,f,m);` | error: the filter order must be positive | error: signal:firchk:NeedRealPositiveOrder 滤波器阶数必须为正实整数。 | **PASS** | TensorLab 按预期报错：the filter order must be positive |
| `fir2-abnormal-7` | abnormal | `b=fir2(8,[0 0.5 1],[1 0]);` | error: Index out of bounds | error: signal:fir2:MismatchedDimensions 您必须指定相同数量的频率和振幅。 | **PASS** | TensorLab 按预期报错：Index out of bounds |

## `freqs`

> 移位登记（2026-12-07，用户裁决批次 TL-CASES-SEED-AND-MOVE）：原 abnormal 首条 h=freqs(b,[1 0 0],w) 已移入 boundary 末位，现 id 为 freqs-boundary-6；原 freqs-abnormal-6 不复存在。理由＝该输入 MATLAB R2026a 不报错且两侧数值一致（8 点复数，逐元素复算最大相对差 5.3e-16，tol=1e-10），属合法调用而非越界输入，留在 abnormal 只会被 runner 判成「TL 接受了越界输入」的 WARN 假象；归 boundary 而非 normal 的理由＝分母 [1 0 0] 即 s^2（原点二重极点、a 的中间系数为 0）是系统层面的退化/边界形态，且这样不移动既有的 freqs-boundary-4/5 与 freqs-abnormal-7 的 id（seq 跨 kind 连算：3 normal + 3 boundary + 1 abnormal = 7）。abnormal 仅保留 h=freqs(b,a,-1)：MATLAB 报 MATLAB:freqs:expectedPositive（N 应为 正值），TensorLab 报 number of points must be a positive scalar，双侧报错属设计。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `freqs-normal-1` | normal | `h=freqs(b,a,w);` | ok | ok | **PASS** | max_abs=2.618e-16 max_rel=1.321e-16 |
| `freqs-normal-2` | normal | `h=freqs(b,a,5);` | ok | ok | **PASS** | max_abs=2.548e-16 max_rel=1.274e-16 |
| `freqs-normal-3` | normal | `h=freqs(b,a,10);` | ok | ok | **PASS** | max_abs=4.965e-16 max_rel=2.483e-16 |
| `freqs-boundary-4` | boundary | `h=freqs(b,a,1);` | ok | ok | **PASS** | max_abs=1.274e-18 max_rel=1.262e-17 |
| `freqs-boundary-5` | boundary | `h=freqs(b,a,100);` | ok | ok | **PASS** | max_abs=8.083e-16 max_rel=4.042e-16 |
| `freqs-boundary-6` | boundary | `h=freqs(b,[1 0 0],w);` | ok | ok | **PASS** | max_abs=2.848e-14 max_rel=1.422e-16 |
| `freqs-abnormal-7` | abnormal | `h=freqs(b,a,-1);` | error: number of points must be a positive scalar | error: MATLAB:freqs:expectedPositive N 应为 正值。 | **PASS** | TensorLab 按预期报错：number of points must be a positive scalar |

## `goertzel`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `goertzel-normal-1` | normal | `y=goertzel(x,1:4);` | ok | ok | **PASS** | max_abs=3.275e-14 max_rel=2.408e-16 |
| `goertzel-normal-2` | normal | `y=goertzel(x,2:2:8);` | ok | ok | **PASS** | max_abs=5.058e-14 max_rel=1.233e-15 |
| `goertzel-normal-3` | normal | `y=goertzel(x,[1 5 9]);` | ok | ok | **PASS** | max_abs=5.881e-14 max_rel=4.325e-16 |
| `goertzel-boundary-4` | boundary | `y=goertzel(x,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `goertzel-boundary-5` | boundary | `y=goertzel(x,16);` | ok | ok | **PASS** | max_abs=2.698e-13 max_rel=6.580e-15 |
| `goertzel-abnormal-6` | abnormal | `y=goertzel(x,0);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `goertzel-abnormal-7` | abnormal | `y=goertzel(x,17);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `idct`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `idct-normal-1` | normal | `x=idct(y);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=1.939e-16 |
| `idct-normal-2` | normal | `x=idct(y,4);` | ok | ok | **PASS** | max_abs=1.332e-15 max_rel=2.151e-16 |
| `idct-normal-3` | normal | `x=idct(y,16);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=2.724e-16 |
| `idct-boundary-4` | boundary | `x=idct(y,1);` | ok | ok | **PASS** | max_abs=1.776e-15 max_rel=1.776e-16 |
| `idct-boundary-5` | boundary | `x=idct(y,32);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.927e-16 |
| `idct-abnormal-6` | abnormal | `x=idct(y,0);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `idct-abnormal-7` | abnormal | `x=idct(y,-2);` | ok | error: MATLAB:validators:mustBeNonnegative 位置 3 处的参数无效。 值必须为非负值。 | **WARN** | TensorLab 接受了越界输入（未报错） |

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
| `kaiser-boundary-4` | boundary | `w=kaiser(1,0.5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `kaiser-boundary-5` | boundary | `w=kaiser(256,20);` | ok | ok | **PASS** | max_abs=9.992e-16 max_rel=9.994e-16 |
| `kaiser-abnormal-6` | abnormal | `w=kaiser(0,0.5);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `kaiser-abnormal-7` | abnormal | `w=kaiser(-5,0.5);` | ok | error: MATLAB:kaiser:expectedNonnegative L 应为 非负。 | **WARN** | TensorLab 接受了越界输入（未报错） |

## `kaiserord`

> R2026a 口径：F 是过渡带边界，numel(F) 必须等于 2*numel(A)-2（不是 2*numel(A)）；Wn 是各过渡带中心，阶数 n 由 Kaiser 经验式取最窄过渡带，且 Nyquist 处为通带时向上取偶。旧用例的 F 是本项目早期的「频带边界」写法（2*numel(A) 个），R2026a 对那种长度直接报 signal:kaiserord:InvalidDimensionsLengthF，无法与真值比对，故按同一频带结构迁移为过渡带边界：原 [0 .4 .5 1] + A=[1 0] → 新 [0.4 0.5]；原 [0 .2 .3 .6 .7 1] + A=[1 0 1] → 新 [0.2 0.3 0.6 0.7]；原 [0 .4 .6 1] → 新 [0.4 0.6]。频带结构与 dev 未动。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `kaiserord-normal-1` | normal | `[n,Wn,beta,ftype]=kaiserord(f,a,dev,2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `kaiserord-normal-2` | normal | `[n,Wn,beta,ftype]=kaiserord(f,a,dev,4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `kaiserord-normal-3` | normal | `[n,Wn,beta,ftype]=kaiserord([0.2 0.3 0.6 0.7],[1 0 1],[0.01 0.001 0.01],2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `kaiserord-boundary-4` | boundary | `[n,Wn,beta,ftype]=kaiserord([0.4 0.6],a,[0.1 0.1],2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `kaiserord-boundary-5` | boundary | `[n,Wn,beta,ftype]=kaiserord(f,a,[1e-6 1e-6],2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `kaiserord-abnormal-6` | abnormal | `[n,Wn,beta,ftype]=kaiserord([0 0.5 1],a,dev,2);` | error: band edges must lie between 0 and fs/2 | error: signal:kaiserord:InvalidRange 频带边缘频率必须介于 0 和采样频率 Fs 的一半之间。 | **PASS** | TensorLab 按预期报错：band edges must lie between 0 and fs/2 |
| `kaiserord-abnormal-7` | abnormal | `[n,Wn,beta,ftype]=kaiserord(f,a,[-0.1 0.1],2);` | error: band deviations must be positive | error: shared_signalwavelet:util:integer:ArgumentMustBeIntegerValued 参数必须为整数值。 | **PASS** | TensorLab 按预期报错：band deviations must be positive |
| `kaiserord-abnormal-8` | abnormal | `[n,Wn,beta,ftype]=kaiserord([0 0.4 0.5 0.9],a,dev,2);` | error: f must have 2*numel(a)-2 band edges | error: signal:kaiserord:InvalidDimensionsLengthF F 的长度必须为 2*length(A)-2。 | **PASS** | TensorLab 按预期报错：f must have 2*numel(a)-2 band edges |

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
| `rectwin-boundary-4` | boundary | `w=rectwin(1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rectwin-boundary-5` | boundary | `w=rectwin(256);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rectwin-abnormal-6` | abnormal | `w=rectwin(0);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `rectwin-abnormal-7` | abnormal | `w=rectwin(-5);` | ok | error: MATLAB:rectwin:expectedNonnegative L 应为 非负。 | **WARN** | TensorLab 接受了越界输入（未报错） |

## `stft`

> 本项目 stft 使用位置参数 (x,window,nfft,hop,fs)；MATLAB R2023b 只接受 (x,fs) 或名称-值参数，无法直接对比

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `stft-normal-1` | normal | `[S,F,T]=stft(x,8);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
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
| `tukeywin-normal-2` | normal | `w=tukeywin(32,0.25);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.110e-16 |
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
| `upfirdn-abnormal-6` | abnormal | `y=upfirdn(x,h,0,1);` | ok | error: MATLAB:upfirdn:expectedPositive P 应为 正值。 | **WARN** | TensorLab 接受了越界输入（未报错） |
| `upfirdn-abnormal-7` | abnormal | `y=upfirdn(x,h,2,-1);` | ok | error: MATLAB:upfirdn:expectedPositive Q 应为 正值。 | **WARN** | TensorLab 接受了越界输入（未报错） |

## `xcorr`

> 本项目只返回 R（无 LAGS）；两输入长度不同时结果长度与 MATLAB 的 2*max(M,N)-1 不同

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `xcorr-normal-1` | normal | `r=xcorr(x);` | ok | ok | **PASS** | max_abs=7.105e-15 max_rel=3.483e-17 |
| `xcorr-normal-2` | normal | `r=xcorr(x,y);` | ok | ok | **PASS** | max_abs=1.421e-14 max_rel=5.921e-17 |
| `xcorr-normal-3` | normal | `r=xcorr(x,y(1:6));` | ok | ok | **PASS** | max_abs=1.421e-14 max_rel=8.561e-17 |
| `xcorr-boundary-4` | boundary | `r=xcorr(1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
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
| `xcov-boundary-4` | boundary | `r=xcov(1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `xcov-boundary-5` | boundary | `r=xcov(1:64);` | ok | ok | **PASS** | max_abs=3.638e-12 max_rel=1.666e-16 |
| `xcov-abnormal-6` | abnormal | `r=xcov([]);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `xcov-abnormal-7` | abnormal | `r=xcov(ones(2,2));` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |


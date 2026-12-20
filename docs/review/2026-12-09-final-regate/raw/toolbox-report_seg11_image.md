# TensorLab 自写 m 函数测试报告

- 日期：2026-12-09
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261209-203233/`；日志 `target/toolbox-tests/last-run-20261209-203233.log`；逐函数 exit/elapsed `run-trace-functions-20261209-203233.json`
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
| 函数 | 28 |
| 用例 | 196 |
| PASS | 122 |
| FAIL | 0 |
| WARN | 29 |
| KNOWN（机制级内核限制） | 40 |
| KNOWN-CASE（用例级已裁定差异） | 0 |
| SKIP | 5 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 122 + FAIL 0 + WARN 29 + KNOWN 40 + KNOWN-CASE 0 + SKIP 5 + TIMEOUT 0 + CRASH 0 = **196**；分母（本轮用例数）= **196** ⇒ 相等 ✅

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
| image | 28 | 196 | 122 | 0 | 0 | 0 | 29 | 40 | 0 | 5 |

## `bwareaopen`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `bwareaopen-normal-1` | normal | `y=bwareaopen(BW,2);` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwareaopen-normal-2` | normal | `y=bwareaopen(BW,1);` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwareaopen-normal-3` | normal | `y=bwareaopen(BW,3);` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwareaopen-boundary-4` | boundary | `y=bwareaopen(BW,0);` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwareaopen-boundary-5` | boundary | `y=bwareaopen(BW,9);` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwareaopen-abnormal-6` | abnormal | `y=bwareaopen(BW,-1);` | error: [3, 3] }) to f64 | error: MATLAB:bwareaopen:expectedNonnegative 第 2 个输入, P, 应为 非负。 | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwareaopen-abnormal-7` | abnormal | `y=bwareaopen(BW,2,3);` | error: [3, 3] }) to f64 | error: images:validate:badScalarConn 函数 BWAREAOPEN 要求第 3 个输入 CONN 为有效的连通性设定符。标量连通性设定符必须为 1、4、6、8、18 或 26。 | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |

## `bwconncomp`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `bwconncomp-normal-1` | normal | `s=bwconncomp(BW); n=s.NumObjects;` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwconncomp-normal-2` | normal | `s=bwconncomp(BW,4); n=s.NumObjects;` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwconncomp-normal-3` | normal | `s=bwconncomp(BW,8); n=s.NumObjects;` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwconncomp-boundary-4` | boundary | `s=bwconncomp(false(1)); n=s.NumObjects;` | error: cannot convert Bool(false) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwconncomp-boundary-5` | boundary | `s=bwconncomp(true(3)); n=s.NumObjects;` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwconncomp-abnormal-6` | abnormal | `s=bwconncomp(BW,3); n=s.NumObjects;` | error: [3, 3] }) to f64 | error: images:validate:badScalarConn 函数 BWCONNCOMP 要求第 2 个输入 CONN 为有效的连通性设定符。标量连通性设定符必须为 1、4、6、8、18 或 26。 | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwconncomp-abnormal-7` | abnormal | `s=bwconncomp([],4); n=s.NumObjects;` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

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
| `bwlabel-abnormal-6` | abnormal | `[L,n]=bwlabel(BW,3);` | error: [3, 3] }) to f64 | error: images:bwlabel1:badConn BWLABEL1 函数要求其第二个输入参数 CONN 为 4 或 8。 | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `bwlabel-abnormal-7` | abnormal | `[L,n]=bwlabel([],8);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `edge`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `edge-normal-1` | normal | `E=edge(A,'sobel');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `edge-normal-2` | normal | `E=edge(A,'prewitt');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `edge-normal-3` | normal | `E=edge(A,'roberts');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `edge-boundary-4` | boundary | `E=edge(A,'sobel',0);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `edge-boundary-5` | boundary | `E=edge(A,'sobel',1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `edge-abnormal-6` | abnormal | `E=edge(A,'bad');` | error: Invalid input string: bad | error: images:edge:invalidInputString 无效的输入字符串或字符向量: 'bad'。 | **PASS** | TensorLab 按预期报错：Invalid input string: bad |
| `edge-abnormal-7` | abnormal | `E=edge([],'sobel');` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `histeq`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `histeq-normal-1` | normal | `J=histeq(A);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `histeq-normal-2` | normal | `J=histeq(A,16);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `histeq-normal-3` | normal | `J=histeq(A,8);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `histeq-boundary-4` | boundary | `J=histeq(A,2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `histeq-boundary-5` | boundary | `J=histeq(A,256);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `histeq-abnormal-6` | abnormal | `J=histeq(A,0);` | error: Index out of bounds | error: MATLAB:histeq:expectedPositive 第 2 个输入, N, 应为 正值。 | **PASS** | TensorLab 按预期报错：Index out of bounds |
| `histeq-abnormal-7` | abnormal | `J=histeq(A,-1);` | error: bin edges must contain at least two elements | error: MATLAB:histeq:expectedPositive 第 2 个输入, N, 应为 正值。 | **PASS** | TensorLab 按预期报错：bin edges must contain at least two elements |

## `imadjust`

> MATLAB 对 double 图像使用 256 级查找表，残差约 1e-5

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `imadjust-normal-1` | normal | `J=imadjust(A);` | ok | ok | **PASS** | max_abs=9.537e-6 max_rel=9.537e-6 |
| `imadjust-normal-2` | normal | `J=imadjust(A,[0.2 0.8],[0 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imadjust-normal-3` | normal | `J=imadjust(A,[0 1],[0.2 0.8],2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imadjust-boundary-4` | boundary | `J=imadjust(A,[0 1],[0 1],0.5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imadjust-boundary-5` | boundary | `J=imadjust(A,[0 1],[0 1],2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imadjust-abnormal-6` | abnormal | `J=imadjust(A,[0 1],[0 1],0);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `imadjust-abnormal-7` | abnormal | `J=imadjust(A,[1 0],[0 1]);` | ok | error: images:imadjust:lowMustBeSmallerThanHigh LOW_IN 必须小于 HIGH_IN。 | **WARN** | TensorLab 接受了越界输入（未报错） |

## `imclose`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `imclose-normal-1` | normal | `J=imclose(BW,strel('square',3));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imclose-normal-2` | normal | `J=imclose(BW,ones(3));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imclose-normal-3` | normal | `J=imclose(BW,strel('disk',1));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imclose-boundary-4` | boundary | `J=imclose(BW,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imclose-boundary-5` | boundary | `J=imclose(BW,ones(5));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imclose-abnormal-6` | abnormal | `J=imclose(BW,[]);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `imclose-abnormal-7` | abnormal | `J=imclose(BW,strel('bad',3));` | error: unsupported structuring element shape: bad | error: MATLAB:strel:unrecognizedStringChoice 第 1 个输入, STREL_TYPE, 应与以下值之一匹配: 'arbitrary', 'square', 'diamond', 'rectangle', 'octagon', 'line', 'disk', 'sphere',… | **PASS** | TensorLab 按预期报错：unsupported structuring element shape: bad |

## `imcrop`

> 本项目按 RECT=[xmin ymin w h] 的 1-based 像素索引裁剪，不做 MATLAB 的空间坐标外扩

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `imcrop-normal-1` | normal | `B=imcrop(A,[1 1 2 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imcrop-normal-2` | normal | `B=imcrop(A,[2 2 2 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imcrop-normal-3` | normal | `B=imcrop(A,[1 1 3 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imcrop-boundary-4` | boundary | `B=imcrop(A,[1 1 1 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imcrop-boundary-5` | boundary | `B=imcrop(A,[1 1 3 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imcrop-abnormal-6` | abnormal | `B=imcrop(A,[-1 -1 2 2]);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `imcrop-abnormal-7` | abnormal | `B=imcrop(A,[]);` | ok | error: MATLAB:parseInputsOverTwo:expectedVector 第 2 个输入, RECT, 应为 向量。 | **WARN** | TensorLab 接受了越界输入（未报错） |

## `imdilate`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `imdilate-normal-1` | normal | `J=imdilate(BW,strel('square',3));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imdilate-normal-2` | normal | `J=imdilate(BW,ones(3));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imdilate-normal-3` | normal | `J=imdilate(BW,strel('disk',1));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imdilate-boundary-4` | boundary | `J=imdilate(BW,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imdilate-boundary-5` | boundary | `J=imdilate(BW,ones(5));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imdilate-abnormal-6` | abnormal | `J=imdilate(BW,[]);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `imdilate-abnormal-7` | abnormal | `J=imdilate(BW,strel('bad',3));` | error: unsupported structuring element shape: bad | error: MATLAB:strel:unrecognizedStringChoice 第 1 个输入, STREL_TYPE, 应与以下值之一匹配: 'arbitrary', 'square', 'diamond', 'rectangle', 'octagon', 'line', 'disk', 'sphere',… | **PASS** | TensorLab 按预期报错：unsupported structuring element shape: bad |

## `imerode`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `imerode-normal-1` | normal | `J=imerode(BW,strel('square',3));` | error: cannot convert Bool(true) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `imerode-normal-2` | normal | `J=imerode(BW,ones(3));` | error: cannot convert Bool(true) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `imerode-normal-3` | normal | `J=imerode(BW,strel('disk',1));` | error: cannot convert Bool(true) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `imerode-boundary-4` | boundary | `J=imerode(BW,1);` | error: cannot convert Bool(true) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `imerode-boundary-5` | boundary | `J=imerode(BW,ones(5));` | error: cannot convert Bool(true) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `imerode-abnormal-6` | abnormal | `J=imerode(BW,[]);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `imerode-abnormal-7` | abnormal | `J=imerode(BW,strel('bad',3));` | error: unsupported structuring element shape: bad | error: MATLAB:strel:unrecognizedStringChoice 第 1 个输入, STREL_TYPE, 应与以下值之一匹配: 'arbitrary', 'square', 'diamond', 'rectangle', 'octagon', 'line', 'disk', 'sphere',… | **PASS** | TensorLab 按预期报错：unsupported structuring element shape: bad |

## `imfill`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `imfill-normal-1` | normal | `J=imfill(BW,'holes');` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `imfill-normal-2` | normal | `J=imfill(logical([1 1 1;1 0 1;1 1 1]),'holes');` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `imfill-normal-3` | normal | `J=imfill(BW,'holes');` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `imfill-boundary-4` | boundary | `J=imfill(true(1),'holes');` | error: cannot convert Bool(true) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `imfill-boundary-5` | boundary | `J=imfill(true(3),'holes');` | error: [3, 3] }) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `imfill-abnormal-6` | abnormal | `J=imfill(BW,'bad');` | error: [3, 3] }) to f64 | error: MATLAB:imfill:unrecognizedStringChoice 第 2 个输入, OPTION, 应与以下值之一匹配: 'holes' 输入 'bad' 与任何有效值均不匹配。 | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `imfill-abnormal-7` | abnormal | `J=imfill([],'holes');` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `imgaussfilt`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `imgaussfilt-normal-1` | normal | `J=imgaussfilt(A,1);` | ok | ok | **PASS** | max_abs=1.776e-15 max_rel=2.341e-16 |
| `imgaussfilt-normal-2` | normal | `J=imgaussfilt(A,0.5);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=1.036e-16 |
| `imgaussfilt-normal-3` | normal | `J=imgaussfilt(A,2);` | ok | ok | **PASS** | max_abs=4.441e-15 max_rel=6.793e-16 |
| `imgaussfilt-boundary-4` | boundary | `J=imgaussfilt(A,0.1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imgaussfilt-boundary-5` | boundary | `J=imgaussfilt(A,5);` | ok | ok | **PASS** | max_abs=7.105e-15 max_rel=1.256e-15 |
| `imgaussfilt-abnormal-6` | abnormal | `J=imgaussfilt(A,0);` | error: SIGMA must be a positive scalar | error: MATLAB:imgaussfilt:expectedPositive Sigma 应为 正值。 | **PASS** | TensorLab 按预期报错：SIGMA must be a positive scalar |
| `imgaussfilt-abnormal-7` | abnormal | `J=imgaussfilt(A,-1);` | error: SIGMA must be a positive scalar | error: MATLAB:imgaussfilt:expectedPositive Sigma 应为 正值。 | **PASS** | TensorLab 按预期报错：SIGMA must be a positive scalar |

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
| `imopen-boundary-4` | boundary | `J=imopen(BW,1);` | error: cannot convert Bool(false) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `imopen-boundary-5` | boundary | `J=imopen(BW,ones(5));` | error: cannot convert Bool(false) to f64 | ok | **KNOWN** | RunMat 内核限制 K21：logical 张量参与数值运算时类型转换失败 |
| `imopen-abnormal-6` | abnormal | `J=imopen(BW,[]);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `imopen-abnormal-7` | abnormal | `J=imopen(BW,strel('bad',3));` | error: unsupported structuring element shape: bad | error: MATLAB:strel:unrecognizedStringChoice 第 1 个输入, STREL_TYPE, 应与以下值之一匹配: 'arbitrary', 'square', 'diamond', 'rectangle', 'octagon', 'line', 'disk', 'sphere',… | **PASS** | TensorLab 按预期报错：unsupported structuring element shape: bad |

## `imquantize`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `imquantize-normal-1` | normal | `J=imquantize(A,[2 5 8]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imquantize-normal-2` | normal | `J=imquantize(A,[3 6]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imquantize-normal-3` | normal | `J=imquantize(A,[2 4 6 8]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imquantize-boundary-4` | boundary | `J=imquantize(A,5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imquantize-boundary-5` | boundary | `J=imquantize(A,1:8);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imquantize-abnormal-6` | abnormal | `J=imquantize(A,[]);` | ok | error: MATLAB:imquantize:expectedVector 第 2 个输入, LEVELS, 应为 向量。 | **WARN** | TensorLab 接受了越界输入（未报错） |
| `imquantize-abnormal-7` | abnormal | `J=imquantize(A,[8 5 2]);` | ok | error: MATLAB:imquantize:expectedIncreasing 第 2 个输入, LEVELS, 应为 严格递增。 | **WARN** | TensorLab 接受了越界输入（未报错） |

## `imresize`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `imresize-normal-1` | normal | `J=imresize(A,2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imresize-normal-2` | normal | `J=imresize(A,0.5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imresize-normal-3` | normal | `J=imresize(A,2,'nearest');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imresize-boundary-4` | boundary | `J=imresize(A,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imresize-boundary-5` | boundary | `J=imresize(A,4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imresize-abnormal-6` | abnormal | `J=imresize(A,0);` | error: SCALE must be a positive number | error: MATLAB:resizeParseInputs:expectedNonZero 第 2 个输入, SCALE, 应为 非零。 | **PASS** | TensorLab 按预期报错：SCALE must be a positive number |
| `imresize-abnormal-7` | abnormal | `J=imresize(A,-1);` | error: SCALE must be a positive number | ok | **WARN** | TensorLab 按预期报错：SCALE must be a positive number；MATLAB 接受了该输入 |

## `imrotate`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `imrotate-normal-1` | normal | `J=imrotate(A,45);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imrotate-normal-2` | normal | `J=imrotate(A,90);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imrotate-normal-3` | normal | `J=imrotate(A,60,'nearest');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imrotate-boundary-4` | boundary | `J=imrotate(A,0);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imrotate-boundary-5` | boundary | `J=imrotate(A,360);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imrotate-abnormal-6` | abnormal | `J=imrotate(A,45,'bad');` | ok | error: images:imrotate:unrecognizedInputString 插值方法或 BBOX 未知: bad | **WARN** | TensorLab 接受了越界输入（未报错） |
| `imrotate-abnormal-7` | abnormal | `J=imrotate([],45);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `imtranslate`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `imtranslate-normal-1` | normal | `J=imtranslate(A,[1 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imtranslate-normal-2` | normal | `J=imtranslate(A,[-1 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imtranslate-normal-3` | normal | `J=imtranslate(A,[0.5 0.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imtranslate-boundary-4` | boundary | `J=imtranslate(A,[0 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imtranslate-boundary-5` | boundary | `J=imtranslate(A,[10 10]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `imtranslate-abnormal-6` | abnormal | `J=imtranslate(A,[]);` | error: T must have two elements, [DX DY] | error: MATLAB:imtranslate:expectedNonempty TRANSLATION 应为 非空。 | **PASS** | TensorLab 按预期报错：T must have two elements, [DX DY] |
| `imtranslate-abnormal-7` | abnormal | `J=imtranslate(A,[1 2 3]);` | ok | error: images:imtranslate:threeDimensionalTranslationImageMismatch 当 TRANSLATION 是三元素向量时，输入图像 A 必须为三维。 | **WARN** | TensorLab 接受了越界输入（未报错） |

## `label2rgb`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `label2rgb-normal-1` | normal | `RGB=label2rgb(L);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `label2rgb-normal-2` | normal | `RGB=label2rgb(L,[1 0 0;0 1 0;0 0 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `label2rgb-normal-3` | normal | `RGB=label2rgb(L,'jet');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `label2rgb-boundary-4` | boundary | `RGB=label2rgb([1 0;0 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `label2rgb-boundary-5` | boundary | `RGB=label2rgb([1 2;3 4]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `label2rgb-abnormal-6` | abnormal | `RGB=label2rgb(L,[1 0 0]);` | ok | error: images:label2rgb:colormapNumColorsTooSmall 无效的颜色图: MAP 的颜色数量不得少于标签矩阵 L 中的标签数量。 | **WARN** | TensorLab 接受了越界输入（未报错） |
| `label2rgb-abnormal-7` | abnormal | `RGB=label2rgb([]);` | error: L must be non-empty | error: MATLAB:validation:IncompatibleSize 位置 2 处的参数无效。 值必须为标量。 | **PASS** | TensorLab 按预期报错：L must be non-empty |

## `mat2gray`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `mat2gray-normal-1` | normal | `J=mat2gray(A);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mat2gray-normal-2` | normal | `J=mat2gray(A,[0 9]);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.110e-16 |
| `mat2gray-normal-3` | normal | `J=mat2gray(A,[2 8]);` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.110e-16 |
| `mat2gray-boundary-4` | boundary | `J=mat2gray(A,[1 9]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mat2gray-boundary-5` | boundary | `J=mat2gray(A,[5 5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mat2gray-abnormal-6` | abnormal | `J=mat2gray(A,[9 1]);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `mat2gray-abnormal-7` | abnormal | `J=mat2gray([]);` | error: A must be non-empty | error: MATLAB:badsubscript 索引超出数组范围。 | **PASS** | TensorLab 按预期报错：A must be non-empty |

## `medfilt2`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `medfilt2-normal-1` | normal | `J=medfilt2(A);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `medfilt2-normal-2` | normal | `J=medfilt2(A,[3 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `medfilt2-normal-3` | normal | `J=medfilt2(A,[2 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `medfilt2-boundary-4` | boundary | `J=medfilt2(A,[1 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `medfilt2-boundary-5` | boundary | `J=medfilt2(A,[5 5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `medfilt2-abnormal-6` | abnormal | `J=medfilt2(A,[0 0]);` | error: the neighbourhood size must be positive | error: MATLAB:medfilt2:expectedPositive 第 2 个输入, [M N], 应为 正值。 | **PASS** | TensorLab 按预期报错：the neighbourhood size must be positive |
| `medfilt2-abnormal-7` | abnormal | `J=medfilt2(A,[-1 -1]);` | error: the neighbourhood size must be positive | error: MATLAB:medfilt2:expectedPositive 第 2 个输入, [M N], 应为 正值。 | **PASS** | TensorLab 按预期报错：the neighbourhood size must be positive |

## `ordfilt2`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ordfilt2-normal-1` | normal | `J=ordfilt2(A,1,ones(3));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordfilt2-normal-2` | normal | `J=ordfilt2(A,5,ones(3));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordfilt2-normal-3` | normal | `J=ordfilt2(A,9,ones(3));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordfilt2-boundary-4` | boundary | `J=ordfilt2(A,1,ones(3));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordfilt2-boundary-5` | boundary | `J=ordfilt2(A,9,ones(3));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ordfilt2-abnormal-6` | abnormal | `J=ordfilt2(A,0,ones(3));` | error: ORDER must be in the range 1..nnz(DOMAIN) | error: images:ordfilt2:orderNotValid ORDER 必须介于 1 到 DOMAIN 中的非零元素数之间。 | **PASS** | TensorLab 按预期报错：ORDER must be in the range 1..nnz(DOMAIN) |
| `ordfilt2-abnormal-7` | abnormal | `J=ordfilt2(A,10,ones(3));` | error: ORDER must be in the range 1..nnz(DOMAIN) | error: images:ordfilt2:orderNotValid ORDER 必须介于 1 到 DOMAIN 中的非零元素数之间。 | **PASS** | TensorLab 按预期报错：ORDER must be in the range 1..nnz(DOMAIN) |

## `regionprops`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `regionprops-normal-1` | normal | `s=regionprops(L,'Area'); y=s(1).Area;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `regionprops-normal-2` | normal | `s=regionprops(L,'Centroid'); y=s(1).Centroid;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `regionprops-normal-3` | normal | `s=regionprops(L,'BoundingBox'); y=s(1).BoundingBox;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `regionprops-boundary-4` | boundary | `s=regionprops([1 0;0 0],'Area'); y=s(1).Area;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `regionprops-boundary-5` | boundary | `s=regionprops([1 2;3 4],'Area'); y=s(1).Area;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `regionprops-abnormal-6` | abnormal | `s=regionprops(L,'BadProp'); y=s(1).Area;` | error: properties must match one of the documented property names | error: MATLAB:regionprops:unrecognizedStringChoice 第 1 个输入, PROPERTIES, 应与以下值之一匹配: 'LabelName', 'Area', 'Centroid', 'BoundingBox', 'SubarrayIdx', 'MajorAxisLeng… | **PASS** | TensorLab 按预期报错：properties must match one of the documented property names |
| `regionprops-abnormal-7` | abnormal | `s=regionprops([],'Area'); y=s(1).Area;` | error: if condition: expected scalar logical or numeric value, got logical array with 0 elements | error: MATLAB:badsubscript 索引超出数组范围。 | **PASS** | TensorLab 按预期报错：if condition: expected scalar logical or numeric value, got logical array with 0 elements |

## `rgb2ycbcr`

> MATLAB 内部用单精度常数计算，残差约 1e-7

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `rgb2ycbcr-normal-1` | normal | `Y=rgb2ycbcr(I);` | ok | ok | **PASS** | max_abs=5.333e-7 max_rel=5.667e-7 |
| `rgb2ycbcr-normal-2` | normal | `Y=rgb2ycbcr(zeros(3,3,3));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rgb2ycbcr-normal-3` | normal | `Y=rgb2ycbcr(ones(3,3,3));` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.205e-16 |
| `rgb2ycbcr-boundary-4` | boundary | `Y=rgb2ycbcr(zeros(1,1,3));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rgb2ycbcr-boundary-5` | boundary | `Y=rgb2ycbcr(ones(5,5,3));` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=1.205e-16 |
| `rgb2ycbcr-abnormal-6` | abnormal | `Y=rgb2ycbcr(zeros(3,3));` | error: RGB must be an M-by-N-by-3 image | ok | **WARN** | TensorLab 按预期报错：RGB must be an M-by-N-by-3 image；MATLAB 接受了该输入 |
| `rgb2ycbcr-abnormal-7` | abnormal | `Y=rgb2ycbcr([]);` | error: RGB must be an M-by-N-by-3 image | error: MATLAB:rgb2ycbcr:expectedNonempty 第 1 个输入, MAP, 应为 非空。 | **PASS** | TensorLab 按预期报错：RGB must be an M-by-N-by-3 image |

## `strel`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `strel-normal-1` | normal | `s=strel('square',3); N=s.Neighborhood;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strel-normal-2` | normal | `s=strel('square',5); N=s.Neighborhood;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strel-normal-3` | normal | `s=strel('disk',1); N=s.Neighborhood;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strel-boundary-4` | boundary | `s=strel('square',1); N=s.Neighborhood;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strel-boundary-5` | boundary | `s=strel('square',7); N=s.Neighborhood;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `strel-abnormal-6` | abnormal | `s=strel('bad',3); N=s.Neighborhood;` | error: unsupported structuring element shape: bad | error: MATLAB:strel:unrecognizedStringChoice 第 1 个输入, STREL_TYPE, 应与以下值之一匹配: 'arbitrary', 'square', 'diamond', 'rectangle', 'octagon', 'line', 'disk', 'sphere',… | **PASS** | TensorLab 按预期报错：unsupported structuring element shape: bad |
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
| `ycbcr2rgb-abnormal-7` | abnormal | `R=ycbcr2rgb([]);` | error: YCBCR must be an M-by-N-by-3 image | error: MATLAB:ycbcr2rgb:expectedNonempty 第 1 个输入, MAP, 应为 非空。 | **PASS** | TensorLab 按预期报错：YCBCR must be an M-by-N-by-3 image |


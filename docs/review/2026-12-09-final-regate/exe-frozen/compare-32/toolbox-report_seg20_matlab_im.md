# TensorLab 自写 m 函数测试报告

- 日期：2026-12-09
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261209-204918/`；日志 `target/toolbox-tests/last-run-20261209-204918.log`；逐函数 exit/elapsed `run-trace-functions-20261209-204918.json`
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
| 函数 | 2 |
| 用例 | 14 |
| PASS | 14 |
| FAIL | 0 |
| WARN | 0 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 0 |
| SKIP | 0 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 14 + FAIL 0 + WARN 0 + KNOWN 0 + KNOWN-CASE 0 + SKIP 0 + TIMEOUT 0 + CRASH 0 = **14**；分母（本轮用例数）= **14** ⇒ 相等 ✅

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
| matlab_im | 2 | 14 | 14 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

## `multibandwrite`

> 内核内置：写原始二进制波段数据（bsq/bil/bip），精度由输入 class 推断（double/single/uint8/int16…，MATLAB 默认即如此），固定 little-endian。用 multibandread 回读做写-读回比较；3-D 数组 reshape 为向量后对比。bit-packed 精度与 name-value 写选项为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `multibandwrite-normal-1` | normal | `A=reshape(1:12,[2 3 2]); f=tempname(); multibandwrite(A,f,'bsq'); B=multibandread(f,[2 3 2],'double',0,'bsq','ieee-le'); y=reshape(B,numel(B),1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `multibandwrite-normal-2` | normal | `A=reshape(1:12,[2 3 2]); f=tempname(); multibandwrite(single(A),f,'bip'); B=multibandread(f,[2 3 2],'single',0,'bip','ieee-le'); y=reshape(B,numel(B),1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `multibandwrite-normal-3` | normal | `A=reshape((1:8)/8,[2 2 2]); f=tempname(); multibandwrite(A,f,'bil'); B=multibandread(f,[2 2 2],'double',0,'bil','ieee-le'); y=reshape(B,numel(B),1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `multibandwrite-boundary-4` | boundary | `A=reshape(0.5,[1 1 1]); f=tempname(); multibandwrite(A,f,'bsq'); B=multibandread(f,[1 1 1],'double',0,'bsq','ieee-le'); y=reshape(B,numel(B),1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `multibandwrite-boundary-5` | boundary | `A=uint8(reshape(1:6,[1 3 2])); f=tempname(); multibandwrite(A,f,'bip'); B=multibandread(f,[1 3 2],'uint8',0,'bip','ieee-le'); y=reshape(B,numel(B),1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `multibandwrite-abnormal-6` | abnormal | `A=reshape(1:4,[2 1 2]); f=tempname(); multibandwrite(A,f,'bsq'); y=multibandread(f,[2 1 2],'float128',0,'bsq','ieee-le');` | error: multibandread: unrecognized precision 'float128' | error: MATLAB:badprecision_mx 精度无效。 | **PASS** | TensorLab 按预期报错：multibandread: unrecognized precision 'float128' |
| `multibandwrite-abnormal-7` | abnormal | `A=reshape(1:4,[2 1 2]); y=multibandwrite(A,tempname(),'xyz');` | error: multibandwrite: interleave must be 'bsq', 'bil', or 'bip' | error: MATLAB:TooManyOutputs 输出参数太多。 | **PASS** | TensorLab 按预期报错：multibandwrite: interleave must be 'bsq', 'bil', or 'bip' |

## `multibandread`

> 按 [rows cols bands] 与 interleave/byteorder 从原始二进制回读，返回 double 数组（MATLAB 实测 multibandread 即使 precision='uint8' 也返回 double）。越界/文件不足报错；'ieee-be' 亦支持。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `multibandread-normal-1` | normal | `A=reshape(1:12,[2 3 2]); f=tempname(); multibandwrite(A,f,'bsq'); B=multibandread(f,[2 3 2],'double',0,'bsq','ieee-le'); y=reshape(B,numel(B),1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `multibandread-normal-2` | normal | `A=reshape(1:12,[2 3 2]); f=tempname(); multibandwrite(single(A),f,'bip'); B=multibandread(f,[2 3 2],'single',0,'bip','ieee-le'); y=reshape(B,numel(B),1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `multibandread-normal-3` | normal | `A=reshape((1:8)/8,[2 2 2]); f=tempname(); multibandwrite(A,f,'bil'); B=multibandread(f,[2 2 2],'double',0,'bil','ieee-le'); y=reshape(B,numel(B),1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `multibandread-boundary-4` | boundary | `A=reshape(0.5,[1 1 1]); f=tempname(); multibandwrite(A,f,'bsq'); B=multibandread(f,[1 1 1],'double',0,'bsq','ieee-le'); y=reshape(B,numel(B),1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `multibandread-boundary-5` | boundary | `A=uint8(reshape(1:6,[1 3 2])); f=tempname(); multibandwrite(A,f,'bip'); B=multibandread(f,[1 3 2],'uint8',0,'bip','ieee-le'); y=reshape(B,numel(B),1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `multibandread-abnormal-6` | abnormal | `A=reshape(1:4,[2 1 2]); f=tempname(); multibandwrite(A,f,'bsq'); y=multibandread(f,[2 1 2],'float128',0,'bsq','ieee-le');` | error: multibandread: unrecognized precision 'float128' | error: MATLAB:badprecision_mx 精度无效。 | **PASS** | TensorLab 按预期报错：multibandread: unrecognized precision 'float128' |
| `multibandread-abnormal-7` | abnormal | `y=multibandread(tempname(),[2 2 1],'double',0,'bsq','ieee-le');` | error: multibandread: unable to read "f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b194e500dc33568000038540000000000000006" (系统找不到指定的文件。 (os error 2)) | error: MATLAB:imagesci:validate:fileOpen 无法打开文件 "F:\软件开发\UAVWallOBSTCLsMonitor\.tmp_user\tpfef2d040_857a_43d3_9930_da371f837b46"。 | **PASS** | TensorLab 按预期报错：multibandread: unable to read "f:\软件开发\UAVWAL~1\TMP_US~1\tp000000006b194e500dc33568000038540000000000000006" (系统找不到指定的文件。 (os error 2)) |


# TensorLab 自写 m 函数测试报告

- 日期：2026-12-09
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261209-210726/`；日志 `target/toolbox-tests/last-run-20261209-210726.log`；逐函数 exit/elapsed `run-trace-functions-20261209-210726.json`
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
| 函数 | 17 |
| 用例 | 119 |
| PASS | 77 |
| FAIL | 4 |
| WARN | 23 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 0 |
| SKIP | 15 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 77 + FAIL 4 + WARN 23 + KNOWN 0 + KNOWN-CASE 0 + SKIP 15 + TIMEOUT 0 + CRASH 0 = **119**；分母（本轮用例数）= **119** ⇒ 相等 ✅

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
| stats | 17 | 119 | 77 | 4 | 0 | 0 | 23 | 0 | 0 | 15 |

## `chi2inv`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `chi2inv-normal-1` | normal | `x=chi2inv(0.5,4);` | ok | ok | **PASS** | max_abs=2.220e-15 max_rel=6.615e-16 |
| `chi2inv-normal-2` | normal | `x=chi2inv(0.95,10);` | ok | ok | **PASS** | max_abs=1.066e-14 max_rel=5.822e-16 |
| `chi2inv-normal-3` | normal | `x=chi2inv(0.05,1);` | ok | ok | **PASS** | max_abs=6.072e-18 max_rel=1.544e-15 |
| `chi2inv-boundary-4` | boundary | `x=chi2inv(1e-6,4);` | ok | ok | **PASS** | max_abs=8.674e-19 max_rel=3.065e-16 |
| `chi2inv-boundary-5` | boundary | `x=chi2inv(1-1e-6,4);` | ok | ok | **PASS** | max_abs=1.177e-10 max_rel=3.526e-12 |
| `chi2inv-abnormal-6` | abnormal | `x=chi2inv(0,4);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `chi2inv-abnormal-7` | abnormal | `x=chi2inv(1.1,4);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `iqr`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `iqr-normal-1` | normal | `y=iqr(x);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `iqr-normal-2` | normal | `y=iqr([1 1 2 10 10 10]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `iqr-normal-3` | normal | `y=iqr([-5 -1 0 1 5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `iqr-boundary-4` | boundary | `y=iqr(5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `iqr-boundary-5` | boundary | `y=iqr(1:100);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `iqr-abnormal-6` | abnormal | `y=iqr([]);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `iqr-abnormal-7` | abnormal | `y=iqr(ones(2,2));` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `moment`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `moment-normal-1` | normal | `y=moment(x,2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `moment-normal-2` | normal | `y=moment(x,3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `moment-normal-3` | normal | `y=moment(x,4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `moment-boundary-4` | boundary | `y=moment(x,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `moment-boundary-5` | boundary | `y=moment(x,8);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `moment-abnormal-6` | abnormal | `y=moment(x,0);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `moment-abnormal-7` | abnormal | `y=moment(x,-1);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `normfit`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `normfit-normal-1` | normal | `[muhat,sigmahat,muci,sigmaci]=normfit(x,0.05);` | ok | ok | **PASS** | max_abs=1.776e-15 max_rel=3.579e-16 |
| `normfit-normal-2` | normal | `[muhat,sigmahat,muci,sigmaci]=normfit([2 4 4 4 5 5 7 9],0.1);` | ok | ok | **PASS** | max_abs=3.109e-15 max_rel=6.934e-16 |
| `normfit-normal-3` | normal | `[muhat,sigmahat,muci,sigmaci]=normfit([-2 -1 0 1 2 3],0.01);` | ok | ok | **PASS** | max_abs=4.885e-15 max_rel=1.365e-15 |
| `normfit-boundary-4` | boundary | `[muhat,sigmahat,muci,sigmaci]=normfit(x,0.001);` | ok | ok | **PASS** | max_abs=1.839e-13 max_rel=2.023e-14 |
| `normfit-boundary-5` | boundary | `[muhat,sigmahat,muci,sigmaci]=normfit(x,0.5);` | ok | ok | **PASS** | max_abs=3.553e-15 max_rel=1.558e-15 |
| `normfit-abnormal-6` | abnormal | `[muhat,sigmahat,muci,sigmaci]=normfit(x,0);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `normfit-abnormal-7` | abnormal | `[muhat,sigmahat,muci,sigmaci]=normfit(x,1.1);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `pca`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `pca-normal-1` | normal | `[coeff,score,latent,tsquared,explained]=pca([1 2;2 4;3 6;4 8]);` | ok | ok | **PASS** | max_abs=5.329e-15 max_rel=6.395e-16 |
| `pca-normal-2` | normal | `[coeff,score,latent,tsquared,explained]=pca([2 1;3 5;4 2;5 6;6 3]);` | ok | ok | **PASS** | max_abs=1.421e-14 max_rel=1.956e-16 |
| `pca-normal-3` | normal | `[coeff,score,latent,tsquared,explained]=pca([1 0 1;0 1 1;1 1 0;2 1 1]);` | ok | ok | **PASS** | max_abs=1.066e-14 max_rel=3.331e-16 |
| `pca-boundary-4` | boundary | `[coeff,score,latent,tsquared,explained]=pca([1 2;3 4]);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=2.220e-16 |
| `pca-boundary-5` | boundary | `[coeff,score,latent,tsquared,explained]=pca(reshape(1:40,20,2));` | ok | ok | **PASS** | max_abs=1.421e-14 max_rel=2.030e-16 |
| `pca-abnormal-6` | abnormal | `[coeff,score,latent,tsquared,explained]=pca([1 2]);` | error: X must have at least two rows | ok | **WARN** | TensorLab 按预期报错：X must have at least two rows；MATLAB 接受了该输入 |
| `pca-abnormal-7` | abnormal | `[coeff,score,latent,tsquared,explained]=pca([]);` | error: X must have at least two rows | ok | **WARN** | TensorLab 按预期报错：X must have at least two rows；MATLAB 接受了该输入 |

## `range`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `range-normal-1` | normal | `y=range([1 2 3 4 5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `range-normal-2` | normal | `y=range([-5 0 5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `range-normal-3` | normal | `y=range([3 3 3 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `range-boundary-4` | boundary | `y=range(5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `range-boundary-5` | boundary | `y=range(1:100);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `range-abnormal-6` | abnormal | `y=range([]);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `range-abnormal-7` | abnormal | `y=range(ones(2,2));` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `ttest`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ttest-normal-1` | normal | `[h,p,ci]=ttest(x,0,0.05);` | ok | ok | **PASS** | max_abs=1.776e-15 max_rel=8.781e-15 |
| `ttest-normal-2` | normal | `[h,p,ci]=ttest(x,3,0.05);` | ok | ok | **PASS** | max_abs=1.776e-15 max_rel=3.579e-16 |
| `ttest-normal-3` | normal | `[h,p,ci]=ttest([2 4 4 4 5 5 7 9],4,0.1);` | ok | ok | **PASS** | max_abs=1.776e-15 max_rel=1.464e-15 |
| `ttest-boundary-4` | boundary | `[h,p,ci]=ttest(x,0,0.001);` | ok | ok | **PASS** | max_abs=3.553e-15 max_rel=8.781e-15 |
| `ttest-boundary-5` | boundary | `[h,p,ci]=ttest(x,0,0.5);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=8.781e-15 |
| `ttest-abnormal-6` | abnormal | `[h,p,ci]=ttest(x,0,0);` | error: alpha must be a scalar strictly between 0 and 1 | error: stats:ttest:BadAlpha ALPHA 必须为介于 0 和 1 之间的标量。 | **PASS** | TensorLab 按预期报错：alpha must be a scalar strictly between 0 and 1 |
| `ttest-abnormal-7` | abnormal | `[h,p,ci]=ttest(x,0,1.1);` | error: alpha must be a scalar strictly between 0 and 1 | error: stats:ttest:BadAlpha ALPHA 必须为介于 0 和 1 之间的标量。 | **PASS** | TensorLab 按预期报错：alpha must be a scalar strictly between 0 and 1 |

## `vartest`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `vartest-normal-1` | normal | `[h,p,ci]=vartest(x,1,0.05);` | ok | ok | **PASS** | max_abs=7.105e-15 max_rel=2.746e-15 |
| `vartest-normal-2` | normal | `[h,p,ci]=vartest(x,2,0.1);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=1.546e-15 |
| `vartest-normal-3` | normal | `[h,p,ci]=vartest([2 4 4 4 5 5 7 9],4,0.05);` | ok | ok | **PASS** | max_abs=1.421e-14 max_rel=9.013e-15 |
| `vartest-boundary-4` | boundary | `[h,p,ci]=vartest(x,1,0.001);` | ok | ok | **PASS** | max_abs=1.705e-13 max_rel=2.746e-15 |
| `vartest-boundary-5` | boundary | `[h,p,ci]=vartest(x,1,0.5);` | ok | ok | **PASS** | max_abs=9.326e-15 max_rel=2.746e-15 |
| `vartest-abnormal-6` | abnormal | `[h,p,ci]=vartest(x,0,0.05);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `vartest-abnormal-7` | abnormal | `[h,p,ci]=vartest(x,1,1.1);` | error: alpha must be a scalar strictly between 0 and 1 | error: stats:vartest:BadAlpha ALPHA 必须为介于 0 和 1 之间的标量。 | **PASS** | TensorLab 按预期报错：alpha must be a scalar strictly between 0 and 1 |

## `zscore`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `zscore-normal-1` | normal | `z=zscore(x,0);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `zscore-normal-2` | normal | `z=zscore(x,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `zscore-normal-3` | normal | `z=zscore([2 4 4 4 5 5 7 9],0);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `zscore-boundary-4` | boundary | `z=zscore(5,0);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `zscore-boundary-5` | boundary | `z=zscore(1:100,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `zscore-abnormal-6` | abnormal | `z=zscore(x,2);` | ok | error: stats:trimmean:BadFlagReduction 标志必须为 0 或 1。 | **WARN** | TensorLab 接受了越界输入（未报错） |
| `zscore-abnormal-7` | abnormal | `z=zscore([],0);` | error: if condition: expected scalar logical or numeric value, got numeric array with 0 elements | ok | **WARN** | TensorLab 按预期报错：if condition: expected scalar logical or numeric value, got numeric array with 0 elements；MATLAB 接受了该输入 |

## `chi2pdf`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `chi2pdf-normal-1` | normal | `y=chi2pdf(1,4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `chi2pdf-normal-2` | normal | `y=chi2pdf([1 2 3 4],4);` | ok | ok | **PASS** | max_abs=2.776e-17 max_rel=1.509e-16 |
| `chi2pdf-normal-3` | normal | `y=chi2pdf(2,1);` | ok | ok | **PASS** | max_abs=2.776e-17 max_rel=2.675e-16 |
| `chi2pdf-boundary-4` | boundary | `y=chi2pdf(0,4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `chi2pdf-boundary-5` | boundary | `y=chi2pdf(100,4);` | ok | ok | **PASS** | max_abs=2.483e-35 max_rel=5.149e-15 |
| `chi2pdf-abnormal-6` | abnormal | `y=chi2pdf(1,0);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `chi2pdf-abnormal-7` | abnormal | `y=chi2pdf(1,-1);` | error: gammaln: input must be nonnegative: input values must be nonnegative | ok | **WARN** | TensorLab 按预期报错：gammaln: input must be nonnegative: input values must be nonnegative；MATLAB 接受了该输入 |

## `fcdf`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `fcdf-normal-1` | normal | `y=fcdf(1,2,3);` | ok | ok | **PASS** | max_abs=2.554e-15 max_rel=4.771e-15 |
| `fcdf-normal-2` | normal | `y=fcdf([0.5 1 2 4],2,3);` | ok | ok | **PASS** | max_abs=4.607e-15 max_rel=5.373e-15 |
| `fcdf-normal-3` | normal | `y=fcdf(2,10,20);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.439e-16 |
| `fcdf-boundary-4` | boundary | `y=fcdf(0,2,3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fcdf-boundary-5` | boundary | `y=fcdf(100,2,3);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `fcdf-abnormal-6` | abnormal | `y=fcdf(1,0,3);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `fcdf-abnormal-7` | abnormal | `y=fcdf(1,2,-1);` | error: gammaln: input must be nonnegative: input values must be nonnegative | ok | **WARN** | TensorLab 按预期报错：gammaln: input must be nonnegative: input values must be nonnegative；MATLAB 接受了该输入 |

## `anova1`

> MATLAB 第二输出为 ANOVA 表 tbl，本项目的 F 统计量无法直接对比，故只比 p

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `anova1-normal-1` | normal | `[p,F]=anova1([1 2 3 4 5 6]',[1 1 1 2 2 2]);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `anova1-normal-2` | normal | `[p,F]=anova1([1 2 3;2 3 4;3 4 5]);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `anova1-normal-3` | normal | `[p,F]=anova1([1 2 3 4 5 6],[1 1 2 2 3 3]);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `anova1-boundary-4` | boundary | `[p,F]=anova1([1 2;3 4],[1 1 2 2]);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `anova1-boundary-5` | boundary | `[p,F]=anova1(reshape(1:30,10,3));` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `anova1-abnormal-6` | abnormal | `[p,F]=anova1([1 2 3 4]);` | ok | N/A | **WARN** | TensorLab 接受了越界输入（未报错） |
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
| `glmfit-normal-1` | normal | `X=[1 0;1 1;1 2;1 3;1 4;1 5]; y=[1 2 1 3 2 4]'; [b,dev]=glmfit(X,y,'normal');` | ok | ok | **FAIL** | b: abs=4.762e-1 rel=5.000e-1 |
| `glmfit-normal-2` | normal | `X=[1 0;1 1;1 2;1 3;1 4;1 5]; y=[0 0 1 1 1 1]'; [b,dev]=glmfit(X,y,'binomial');` | ok | ok | **FAIL** | b: abs=8.611e+1 rel=5.639e-1 |
| `glmfit-normal-3` | normal | `X=[1 0;1 1;1 2;1 3;1 4;1 5]; y=[1 1 2 3 5 8]'; [b,dev]=glmfit(X,y,'poisson');` | ok | ok | **FAIL** | b: abs=1.244e-1 rel=2.685e-1 |
| `glmfit-boundary-4` | boundary | `X=[1 0;1 1]; y=[0 1]'; [b,dev]=glmfit(X,y,'normal');` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=4.441e-16 |
| `glmfit-boundary-5` | boundary | `X=[1 0;1 1;1 2]; y=[0 0 1]'; [b,dev]=glmfit(X,y,'binomial');` | ok | ok | **FAIL** | b: abs=1.043e+2 rel=5.406e-1 |
| `glmfit-abnormal-6` | abnormal | `X=[1 0;1 1;1 2]; y=[1 2]'; [b,dev]=glmfit(X,y,'normal');` | error: x and y must have the same number of rows | error: stats:glmfit:InputSizeMismatchX X 和 Y 中的观测值数量必须匹配。 | **PASS** | TensorLab 按预期报错：x and y must have the same number of rows |
| `glmfit-abnormal-7` | abnormal | `X=[1 0;1 1;1 2]; y=[1 2 3]'; [b,dev]=glmfit(X,y,'bad');` | error: unsupported distribution | error: stats:glmfit:BadDistribution Response variable distribution name must be the name of a supported distribution. | **PASS** | TensorLab 按预期报错：unsupported distribution |

## `kruskalwallis`

> MATLAB 第二输出为 ANOVA 表 tbl（本项目为 H 统计量），故只比 p；另本项目不支持单矩阵多列形式（x(:) 后再判列数）

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `kruskalwallis-normal-1` | normal | `[p,H]=kruskalwallis([1 2 3 4 5 6]',[1 1 1 2 2 2]);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `kruskalwallis-normal-2` | normal | `[p,H]=kruskalwallis([1 2 3;2 3 4;3 4 5]);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `kruskalwallis-normal-3` | normal | `[p,H]=kruskalwallis([1 2 3 4 5 6],[1 1 2 2 3 3]);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `kruskalwallis-boundary-4` | boundary | `[p,H]=kruskalwallis([1 2;3 4],[1 1 2 2]);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `kruskalwallis-boundary-5` | boundary | `[p,H]=kruskalwallis(reshape(1:30,10,3));` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `kruskalwallis-abnormal-6` | abnormal | `[p,H]=kruskalwallis([1 2 3 4]);` | ok | N/A | **WARN** | TensorLab 接受了越界输入（未报错） |
| `kruskalwallis-abnormal-7` | abnormal | `[p,H]=kruskalwallis([1 2 3 4],[1 1 2]);` | error: X and GROUP must have the same length | N/A | **PASS** | TensorLab 按预期报错：X and GROUP must have the same length |

## `mle`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `mle-normal-1` | normal | `phat=mle(x);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mle-normal-2` | normal | `phat=mle(x,'Distribution','normal');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mle-normal-3` | normal | `phat=mle([1 2 4 8],'Distribution','exponential');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mle-boundary-4` | boundary | `phat=mle([1 2],'Distribution','normal');` | ok | ok | **PASS** | max_abs=1.110e-16 max_rel=7.401e-17 |
| `mle-boundary-5` | boundary | `phat=mle([0 1 2 3 4],'Distribution','poisson');` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mle-abnormal-6` | abnormal | `phat=mle(x,'bad');` | error: unsupported distribution | error: stats:internal:parseArgs:WrongNumberArgs 参数的数目不正确。 | **PASS** | TensorLab 按预期报错：unsupported distribution |
| `mle-abnormal-7` | abnormal | `phat=mle([],'normal');` | ok | error: stats:internal:parseArgs:WrongNumberArgs 参数的数目不正确。 | **WARN** | TensorLab 接受了越界输入（未报错） |

## `nlinfit`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `nlinfit-normal-1` | normal | `beta=nlinfit(X,y,modelfun,beta0);` | ok | ok | **PASS** | max_abs=1.447e-12 max_rel=1.447e-12 |
| `nlinfit-normal-2` | normal | `beta=nlinfit(X,2*exp(0.5*X),modelfun,beta0);` | ok | ok | **PASS** | max_abs=1.448e-13 max_rel=7.239e-14 |
| `nlinfit-normal-3` | normal | `beta=nlinfit(X,3*exp(-0.2*X),modelfun,[1;0]);` | ok | ok | **PASS** | max_abs=1.699e-14 max_rel=5.662e-15 |
| `nlinfit-boundary-4` | boundary | `beta=nlinfit(X(1:3),y(1:3),modelfun,beta0);` | ok | ok | **PASS** | max_abs=6.363e-12 max_rel=6.363e-12 |
| `nlinfit-boundary-5` | boundary | `beta=nlinfit((0:9)',2*exp(0.3*(0:9)'),modelfun,beta0);` | ok | ok | **PASS** | max_abs=1.086e-12 max_rel=5.431e-13 |
| `nlinfit-abnormal-6` | abnormal | `beta=nlinfit(X,y,modelfun,[0;0]);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `nlinfit-abnormal-7` | abnormal | `beta=nlinfit(X,y(1:3),modelfun,beta0);` | error: modelfun must return a vector the same size as y | error: stats:nlinfit:WrongSizeFunOutput 非线性回归模型函数必须返回与 Y 大小相同的向量。 | **PASS** | TensorLab 按预期报错：modelfun must return a vector the same size as y |


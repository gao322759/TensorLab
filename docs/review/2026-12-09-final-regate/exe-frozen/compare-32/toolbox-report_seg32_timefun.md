# TensorLab 自写 m 函数测试报告

- 日期：2026-12-09
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261209-210929/`；日志 `target/toolbox-tests/last-run-20261209-210929.log`；逐函数 exit/elapsed `run-trace-functions-20261209-210929.json`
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
| 函数 | 11 |
| 用例 | 77 |
| PASS | 74 |
| FAIL | 0 |
| WARN | 3 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 0 |
| SKIP | 0 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 74 + FAIL 0 + WARN 3 + KNOWN 0 + KNOWN-CASE 0 + SKIP 0 + TIMEOUT 0 + CRASH 0 = **77**；分母（本轮用例数）= **77** ⇒ 相等 ✅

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
| timefun | 11 | 77 | 74 | 0 | 0 | 0 | 3 | 0 | 0 | 0 |

## `addtodate`

> 年/月加法按日历并把日号裁到月末 (R2026a: 739311+1 month = 3 月 29 日)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `addtodate-normal-1` | normal | `y=[addtodate(738000,1,'day') addtodate(738000,3,'day')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `addtodate-normal-2` | normal | `y=[addtodate(738000,1,'month') addtodate(738000,1,'year')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `addtodate-normal-3` | normal | `y=[addtodate(738000,6,'hour') addtodate(738000,30,'minute')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `addtodate-boundary-4` | boundary | `y=[addtodate(738000,31,'day') addtodate(738000,-1,'day')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `addtodate-boundary-5` | boundary | `y=[addtodate(739311,1,'month') addtodate(739311,-1,'month')];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `addtodate-abnormal-6` | abnormal | `y=addtodate(738000,1,'week');` | error: UNITS must be one of year, month, day, hour, minute or second. | error: MATLAB:addtodate:DateField 日期字段 "week" 无效。日期字段必须为 { year month day hour minute second millisecond } 之一。 | **PASS** | TensorLab 按预期报错：UNITS must be one of year, month, day, hour, minute or second. |
| `addtodate-abnormal-7` | abnormal | `y=addtodate(738000,'x','day');` | ok | error: MATLAB:addtodate:InputQuantity 数量必须为小于或等于 10^16 的实数数值标量。 | **WARN** | TensorLab 接受了越界输入（未报错） |

## `calendar`

> 6x7 周日起排布的日历矩阵, 非本月单元为 0。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `calendar-normal-1` | normal | `y=calendar(2024,2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `calendar-normal-2` | normal | `y=calendar(2020,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `calendar-normal-3` | normal | `y=calendar(2023,12);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `calendar-boundary-4` | boundary | `y=calendar(2024,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `calendar-boundary-5` | boundary | `y=calendar(2000,2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `calendar-abnormal-6` | abnormal | `y=calendar('x',2);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:calendar:NonScalarArgs YEAR 和 MONTH 必须为数值标量。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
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
| `date-abnormal-6` | abnormal | `y=date(1);` | error: semantic function date expected 0 inputs, got 1 | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function date expected 0 inputs, got 1 |
| `date-abnormal-7` | abnormal | `y=date(1,2);` | error: semantic function date expected 0 inputs, got 2 | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function date expected 0 inputs, got 2 |

## `eomdate`

> 月末日 = datenum(y,m+1,1)-1; 覆盖闰年/百年/四百年。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `eomdate-normal-1` | normal | `y=[eomdate(2024,2) eomdate(2023,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `eomdate-normal-2` | normal | `y=[eomdate(2024,1) eomdate(2024,12)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `eomdate-normal-3` | normal | `y=[eomdate(2000,2) eomdate(1900,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `eomdate-boundary-4` | boundary | `y=[eomdate(2024,4) eomdate(2024,6)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `eomdate-boundary-5` | boundary | `y=[eomdate(2100,2) eomdate(2400,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `eomdate-abnormal-6` | abnormal | `y=eomdate('x',2);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:eomday:NotAYearNumber Y 必须为整数类型的年份数。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `eomdate-abnormal-7` | abnormal | `y=eomdate(2024,2.5);` | error: YEAR and MONTH must be integer scalars. | error: MATLAB:eomday:NotAMonthNumber M 必须为从 1 到 12 的月份数。 | **PASS** | TensorLab 按预期报错：YEAR and MONTH must be integer scalars. |

## `lweekdate`

> R2026a 实测: weekdayn 1=周日 ... 7=周六; 从月末回退 mod(wd_last-weekdayn,7) 天。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `lweekdate-normal-1` | normal | `y=[lweekdate(1,2024,2) lweekdate(5,2024,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lweekdate-normal-2` | normal | `y=[lweekdate(6,2024,2) lweekdate(7,2024,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lweekdate-normal-3` | normal | `y=[lweekdate(2,2020,1) lweekdate(3,2020,1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lweekdate-boundary-4` | boundary | `y=[lweekdate(1,2020,1) lweekdate(7,2020,1)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lweekdate-boundary-5` | boundary | `y=[lweekdate(4,2000,2) lweekdate(4,1900,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `lweekdate-abnormal-6` | abnormal | `y=lweekdate('x',2024,2);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:lweekdate:invalidWeekday WKD 必须为 1 到 7 之间的整数值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `lweekdate-abnormal-7` | abnormal | `y=lweekdate(1,2024);` | error: Not enough input arguments. | error: MATLAB:lweekdate:missingInputs 输入 WKD、Y 和 M。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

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
| `m2xdate-abnormal-7` | abnormal | `y=m2xdate();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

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
| `nweekdate-abnormal-6` | abnormal | `y=nweekdate('x',1,2024,2);` | error: Invalid data type. Argument must be double or single. | error: MATLAB:nweekdate:invalidOccurrence N 必须为 1 到 5 之间的整数值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `nweekdate-abnormal-7` | abnormal | `y=nweekdate(0,1,2024,2);` | error: N must be a positive integer. | error: MATLAB:nweekdate:invalidOccurrence N 必须为 1 到 5 之间的整数值。 | **PASS** | TensorLab 按预期报错：N must be a positive integer. |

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
| `quarter-abnormal-7` | abnormal | `y=quarter();` | error: Not enough input arguments. | error: MATLAB:quarter:missingInputs 输入日期。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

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
| `x2mdate-abnormal-6` | abnormal | `y=x2mdate('x');` | error: Invalid data type. Argument must be double or single. | error: MATLAB:x2mdate:nonNumericInput 输入必须为数值。 | **PASS** | TensorLab 按预期报错：Invalid data type. Argument must be double or single. |
| `x2mdate-abnormal-7` | abnormal | `y=x2mdate();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |


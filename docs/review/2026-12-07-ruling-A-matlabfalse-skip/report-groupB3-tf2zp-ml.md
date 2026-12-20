# TensorLab 自写 m 函数测试报告

- 日期：2026-12-07
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261207-185330/`；日志 `target/toolbox-tests/last-run-20261207-185330.log`；逐函数 exit/elapsed `run-trace-functions-20261207-185330.json`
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

> **本报告是子集运行**：`--only-fn` 限定了 1 个函数，不代表全量结果。

## 汇总

| 指标 | 数量 |
|---|---:|
| 函数 | 1 |
| 用例 | 7 |
| PASS | 3 |
| FAIL | 0 |
| WARN | 1 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 3 |
| SKIP | 0 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 3 + FAIL 0 + WARN 1 + KNOWN 0 + KNOWN-CASE 3 + SKIP 0 + TIMEOUT 0 + CRASH 0 = **7**；分母（本轮用例数）= **7** ⇒ 相等 ✅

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
| control | 1 | 7 | 3 | 0 | 0 | 0 | 1 | 0 | 3 | 0 |

## KNOWN-CASE 登记表

| 用例 | gaps 编号 | 引用状态 | 登记理由 |
|---|---|---|---|
| `tf2zp-normal-1` | K53 | 合法（gaps.md 存在且未关闭） | 极点集合相同、仅顺序不同（ML [-2,-1] / TL [-1,-2]，排序后逐元素差 0）；用户 2026-12-07 裁决 C＝不可对齐 |
| `tf2zp-normal-3` | K53 | 合法（gaps.md 存在且未关闭） | 极点集合相同、仅顺序不同（ML [-3,-1] / TL [-1,-3]，排序后逐元素差 0）；用户 2026-12-07 裁决 C＝不可对齐 |
| `tf2zp-boundary-5` | K54 | 合法（gaps.md 存在且未关闭） | 三重根 (s+1)^3：ML 自身舍入给 -0.99999671±5.697e-6i + -1.00000658（最大偏差 6.578e-6≈1.09×eps^(1/3)），TL 精确 -1,-1,-1；属重根必然扰动尺度，单列不与 K53 合并 |

## `tf2zp`

> known-difference（用户 2026-12-07 裁决 C＝不可对齐），两组分开记：①tf2zp-normal-1 / tf2zp-normal-3 属顺序类（ML [-2,-1]/[-3,-1] vs TL [-1,-2]/[-1,-3]，排序后差 0）＝gaps.md K53；②tf2zp-boundary-5 属三重根类（ML 给 -0.99999671±5.697e-6i + -1.00000658，最大偏差 6.578e-6≈1.09×eps^(1/3)，TL 精确 -1,-1,-1；即使顺序全对齐仍会差）＝K54，单列不合并。⚠ 【2026-12-07 15:2x 落地】用户已裁「选项 2」：runner 增加用例级 known，这 4 条现归 **KNOWN-CASE（≠PASS，也≠FAIL）**，数值差异照样写进报告；机制见 gaps.md 的 K-RUNNER-KNOWN 与 docs/testing/toolbox-testing-guide.md「KNOWN-CASE 的含义与边界」。见 docs/testing/artifact-freeze.md §6.5

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `tf2zp-normal-1` | normal | `[z,p,k]=tf2zp(num,den);` | ok | ok | **KNOWN-CASE** | known-case K53：极点集合相同、仅顺序不同（ML [-2,-1] / TL [-1,-2]，排序后逐元素差 0）；用户 2026-12-07 裁决 C＝不可对齐；实测差异 p: abs=1.000e+0 rel=5.000e-1（超出 tol，按已裁定差异归类） |
| `tf2zp-normal-2` | normal | `[z,p,k]=tf2zp([1],[1 2 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tf2zp-normal-3` | normal | `[z,p,k]=tf2zp([2 1],[1 4 3]);` | ok | ok | **KNOWN-CASE** | known-case K53：极点集合相同、仅顺序不同（ML [-3,-1] / TL [-1,-3]，排序后逐元素差 0）；用户 2026-12-07 裁决 C＝不可对齐；实测差异 p: abs=2.000e+0 rel=6.667e-1（超出 tol，按已裁定差异归类） |
| `tf2zp-boundary-4` | boundary | `[z,p,k]=tf2zp([1],[1 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tf2zp-boundary-5` | boundary | `[z,p,k]=tf2zp([1 0 0],[1 3 3 1]);` | ok | ok | **KNOWN-CASE** | known-case K54：三重根 (s+1)^3：ML 自身舍入给 -0.99999671±5.697e-6i + -1.00000658（最大偏差 6.578e-6≈1.09×eps^(1/3)），TL 精确 -1,-1,-1；属重根必然扰动尺度，单列不与 K53 合并；实测差异 p: abs=6.578e-6 rel=6.578e-6（超出 tol，按已裁定差异归类） |
| `tf2zp-abnormal-6` | abnormal | `[z,p,k]=tf2zp([1],[0 1]);` | error: the denominator must have a nonzero leading coefficient | error: Controllib:general:DenomZeroLeadCoef 分母必须有非零首项系数。 | **PASS** | TensorLab 按预期报错：the denominator must have a nonzero leading coefficient |
| `tf2zp-abnormal-7` | abnormal | `[z,p,k]=tf2zp([],[]);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |


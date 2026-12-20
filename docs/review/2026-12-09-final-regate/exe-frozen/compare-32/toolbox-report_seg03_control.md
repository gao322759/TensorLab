# TensorLab 自写 m 函数测试报告

- 日期：2026-12-09
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261209-090021/`；日志 `target/toolbox-tests/last-run-20261209-090021.log`；逐函数 exit/elapsed `run-trace-functions-20261209-090021.json`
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
| 函数 | 30 |
| 用例 | 220 |
| PASS | 143 |
| FAIL | 4 |
| WARN | 34 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 4 |
| SKIP | 35 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 143 + FAIL 4 + WARN 34 + KNOWN 0 + KNOWN-CASE 4 + SKIP 35 + TIMEOUT 0 + CRASH 0 = **220**；分母（本轮用例数）= **220** ⇒ 相等 ✅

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
| control | 30 | 220 | 143 | 4 | 0 | 0 | 34 | 0 | 4 | 35 |

## KNOWN-CASE 登记表

| 用例 | gaps 编号 | 引用状态 | 登记理由 |
|---|---|---|---|
| `ss2zp-normal-3` | K53 | 合法（gaps.md 存在且未关闭） | 极点集合相同、仅顺序不同（ML [-2,-1] / TL [-1,-2]，排序后逐元素差 0）；顺序由内核 roots() 决定，用户 2026-12-07 裁决 C＝不可对齐 |
| `tf2zp-normal-1` | K53 | 合法（gaps.md 存在且未关闭） | 极点集合相同、仅顺序不同（ML [-2,-1] / TL [-1,-2]，排序后逐元素差 0）；用户 2026-12-07 裁决 C＝不可对齐 |
| `tf2zp-normal-3` | K53 | 合法（gaps.md 存在且未关闭） | 极点集合相同、仅顺序不同（ML [-3,-1] / TL [-1,-3]，排序后逐元素差 0）；用户 2026-12-07 裁决 C＝不可对齐 |
| `tf2zp-boundary-5` | K54 | 合法（gaps.md 存在且未关闭） | 三重根 (s+1)^3：ML 自身舍入给 -0.99999671±5.697e-6i + -1.00000658（最大偏差 6.578e-6≈1.09×eps^(1/3)），TL 精确 -1,-1,-1；属重根必然扰动尺度，单列不与 K53 合并 |

## `acker`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `acker-normal-1` | normal | `K=acker(A,B,p);` | ok | ok | **PASS** | max_abs=3.553e-15 max_rel=1.974e-16 |
| `acker-normal-2` | normal | `K=acker(A,B,[-1;-2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acker-normal-3` | normal | `K=acker([0 1;-1 -2],[0;1],[-3;-4]);` | ok | ok | **PASS** | max_abs=3.553e-15 max_rel=3.230e-16 |
| `acker-boundary-4` | boundary | `K=acker(-1,1,-2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `acker-boundary-5` | boundary | `K=acker([0 1;-2 -3],[0;1],[-10;-20]);` | ok | ok | **PASS** | max_abs=2.842e-14 max_rel=1.435e-16 |
| `acker-abnormal-6` | abnormal | `K=acker(A,B,[-1]);` | error: the number of poles must equal the number of states | error: Vector P must have SIZE(A) elements | **PASS** | TensorLab 按预期报错：the number of poles must equal the number of states |
| `acker-abnormal-7` | abnormal | `K=acker([1 0;0 1],[0;0],[-1;-2]);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `allmargin`

> 本项目返回 Gm/Pm/Wcg/Wcp 四个数值，MATLAB 返回结构体，无法直接对比

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `allmargin-normal-1` | normal | `[Gm,Pm,Wcg,Wcp]=allmargin(sys);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `allmargin-normal-2` | normal | `[Gm,Pm,Wcg,Wcp]=allmargin(tf([1],[1 1 1]));` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `allmargin-normal-3` | normal | `[Gm,Pm,Wcg,Wcp]=allmargin(tf([1 1],[1 2 3]));` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `allmargin-boundary-4` | boundary | `[Gm,Pm,Wcg,Wcp]=allmargin(tf([1],[1]));` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `allmargin-boundary-5` | boundary | `[Gm,Pm,Wcg,Wcp]=allmargin(tf([1],[1 0]));` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `allmargin-abnormal-6` | abnormal | `[Gm,Pm,Wcg,Wcp]=allmargin([]);` | error: LoadMember on non-object | N/A | **PASS** | TensorLab 按预期报错：LoadMember on non-object |
| `allmargin-abnormal-7` | abnormal | `[Gm,Pm,Wcg,Wcp]=allmargin(1);` | error: LoadMember on non-object | N/A | **PASS** | TensorLab 按预期报错：LoadMember on non-object |

## `bode`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `bode-normal-1` | normal | `[mag,phase,wout]=bode(sys,w); mag=squeeze(mag); phase=squeeze(phase);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `bode-normal-2` | normal | `[mag,phase,wout]=bode(tf([1 1],[1 2 3]),w); mag=squeeze(mag); phase=squeeze(phase);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `bode-normal-3` | normal | `[mag,phase,wout]=bode(tf([1],[1 1]),w); mag=squeeze(mag); phase=squeeze(phase);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `bode-boundary-4` | boundary | `[mag,phase,wout]=bode(sys,0); mag=squeeze(mag); phase=squeeze(phase);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `bode-boundary-5` | boundary | `[mag,phase,wout]=bode(sys,100); mag=squeeze(mag); phase=squeeze(phase);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `bode-abnormal-6` | abnormal | `[mag,phase,wout]=bode(sys,-1); mag=squeeze(mag); phase=squeeze(phase);` | ok | N/A | **WARN** | TensorLab 接受了越界输入（未报错） |
| `bode-abnormal-7` | abnormal | `[mag,phase,wout]=bode([],w); mag=squeeze(mag); phase=squeeze(phase);` | error: LoadMember on non-object | N/A | **PASS** | TensorLab 按预期报错：LoadMember on non-object |

## `bodemag`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `bodemag-normal-1` | normal | `mag=squeeze(bodemag(sys,w));` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `bodemag-normal-2` | normal | `mag=squeeze(bodemag(tf([1 1],[1 2 3]),w));` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `bodemag-normal-3` | normal | `mag=squeeze(bodemag(tf([1],[1 1]),w));` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `bodemag-boundary-4` | boundary | `mag=squeeze(bodemag(sys,0));` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `bodemag-boundary-5` | boundary | `mag=squeeze(bodemag(sys,100));` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `bodemag-abnormal-6` | abnormal | `mag=squeeze(bodemag(sys,-1));` | ok | N/A | **WARN** | TensorLab 接受了越界输入（未报错） |
| `bodemag-abnormal-7` | abnormal | `mag=squeeze(bodemag([],w));` | error: LoadMember on non-object | N/A | **PASS** | TensorLab 按预期报错：LoadMember on non-object |

## `c2d`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `c2d-normal-1` | normal | `sysd=c2d(sys,0.1); h1=evalfr(sysd,1); h2=evalfr(sysd,0.5);` | ok | ok | **PASS** | max_abs=3.553e-15 max_rel=1.355e-14 |
| `c2d-normal-2` | normal | `sysd=c2d(sys,0.1,'tustin'); h1=evalfr(sysd,1); h2=evalfr(sysd,0.5);` | ok | ok | **PASS** | max_abs=1.232e-14 max_rel=1.232e-14 |
| `c2d-normal-3` | normal | `sysd=c2d(tf([1 1],[1 2 3]),0.2); h1=evalfr(sysd,1); h2=evalfr(sysd,0.5);` | ok | ok | **PASS** | max_abs=4.996e-16 max_rel=1.499e-15 |
| `c2d-boundary-4` | boundary | `sysd=c2d(sys,0.001); h1=evalfr(sysd,1); h2=evalfr(sysd,0.5);` | ok | ok | **PASS** | max_abs=1.109e-10 max_rel=1.109e-10 |
| `c2d-boundary-5` | boundary | `sysd=c2d(sys,10); h1=evalfr(sysd,1); h2=evalfr(sysd,0.5);` | ok | ok | **PASS** | max_abs=8.882e-15 max_rel=4.439e-15 |
| `c2d-abnormal-6` | abnormal | `sysd=c2d(sys,0); h1=evalfr(sysd,1); h2=evalfr(sysd,0.5);` | error: sample time must be positive | error: Control:transformation:c2d05 "c2d" 命令的第二个输入参数必须为有限正标量。 | **PASS** | TensorLab 按预期报错：sample time must be positive |
| `c2d-abnormal-7` | abnormal | `sysd=c2d(sys,0.1,'bad'); h1=evalfr(sysd,1); h2=evalfr(sysd,0.5);` | error: supported methods: zoh, tustin, bilinear, foh | error: Control:transformation:c2d06 "c2d" 命令的离散化方法必须设置为下列值之一: 'zoh'、'foh'、'impulse'、'tustin'、'matched'、'least-squares' 或 'damped'。 | **PASS** | TensorLab 按预期报错：supported methods: zoh, tustin, bilinear, foh |

## `d2c`

> R2026a 从模型读 TS（d2c(sys) / d2c(sys,'method')）；显式 TS 形态是 TensorLab 遗留，R2026a 会报 Control:transformation:d2c12。前 3 条是**缺省方法（zoh）**路径，后 3 条显式 tustin。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `d2c-normal-1` | normal | `sysc=d2c(sysd); h1=evalfr(sysc,1); h2=evalfr(sysc,0.5);` | ok | ok | **PASS** | max_abs=7.163e-12 max_rel=2.865e-11 |
| `d2c-normal-2` | normal | `sysc=d2c(c2d(tf([1 1],[1 2 3]),0.2)); h1=evalfr(sysc,1); h2=evalfr(sysc,0.5);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.332e-15 |
| `d2c-normal-3` | normal | `sysc=d2c(tf([1 0.5],[1 -1.5 0.56],0.1)); h1=evalfr(sysc,1); h2=evalfr(sysc,0.5);` | ok | ok | **PASS** | max_abs=1.421e-14 max_rel=7.886e-16 |
| `d2c-normal-4` | normal | `sysc=d2c(sysd,'tustin'); h1=evalfr(sysc,1); h2=evalfr(sysc,0.5);` | ok | ok | **PASS** | max_abs=4.718e-15 max_rel=1.089e-14 |
| `d2c-normal-5` | normal | `sysc=d2c(c2d(tf([2],[1 3 2]),0.05),'tustin'); h1=evalfr(sysc,1); h2=evalfr(sysc,0.5);` | ok | ok | **PASS** | max_abs=1.099e-14 max_rel=2.100e-14 |
| `d2c-normal-6` | normal | `sysc=d2c(c2d(tf([1 1],[1 2 3]),0.2),'tustin'); h1=evalfr(sysc,1); h2=evalfr(sysc,0.5);` | ok | ok | **PASS** | max_abs=3.886e-16 max_rel=1.162e-15 |
| `d2c-boundary-7` | boundary | `sysc=d2c(c2d(sys,0.001)); h1=evalfr(sysc,1); h2=evalfr(sysc,0.5);` | ok | ok | **PASS** | max_abs=2.818e-11 max_rel=6.340e-11 |
| `d2c-boundary-8` | boundary | `sysc=d2c(c2d(sys,1)); h1=evalfr(sysc,1); h2=evalfr(sysc,0.5);` | ok | ok | **PASS** | max_abs=1.335e-10 max_rel=5.340e-10 |
| `d2c-boundary-9` | boundary | `sysc=d2c(c2d(sys,0.001),'tustin'); h1=evalfr(sysc,1); h2=evalfr(sysc,0.5);` | ok | ok | **PASS** | max_abs=1.226e-11 max_rel=2.759e-11 |
| `d2c-boundary-10` | boundary | `sysc=d2c(c2d(sys,1),'tustin'); h1=evalfr(sysc,1); h2=evalfr(sysc,0.5);` | ok | ok | **PASS** | max_abs=3.331e-16 max_rel=1.036e-15 |
| `d2c-abnormal-11` | abnormal | `sysc=d2c(sysd,0); h1=evalfr(sysc,1); h2=evalfr(sysc,0.5);` | error: tf: numerator coefficients must be finite | error: Control:transformation:d2c12 "d2c" 命令的第二个输入参数必须为字符向量或选项集。有关详细信息，请键入 "help d2cOptions"。 | **PASS** | TensorLab 按预期报错：tf: numerator coefficients must be finite |
| `d2c-abnormal-12` | abnormal | `sysc=d2c(sysd,'bad'); h1=evalfr(sysc,1); h2=evalfr(sysc,0.5);` | error: supported methods: zoh, tustin | error: Control:transformation:d2c08 "d2c" 命令的转换方法必须设置为下列值之一: 'zoh'、'foh'、'tustin' 或 'matched'。 | **PASS** | TensorLab 按预期报错：supported methods: zoh, tustin |

## `d2d`

> R2026a 形态为 d2d(sys,TSNEW,'method')（旧采样时间从模型读）；前 3 条是**缺省方法（zoh）**路径，后 3 条显式 tustin。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `d2d-normal-1` | normal | `sd=d2d(sysd,0.2); h1=evalfr(sd,1); h2=evalfr(sd,0.5);` | ok | ok | **PASS** | max_abs=2.309e-11 max_rel=9.733e-11 |
| `d2d-normal-2` | normal | `sd=d2d(c2d(tf([1 1],[1 2 3]),0.2),0.1); h1=evalfr(sd,1); h2=evalfr(sd,0.5);` | ok | ok | **PASS** | max_abs=1.665e-15 max_rel=5.502e-15 |
| `d2d-normal-3` | normal | `sd=d2d(c2d(tf([2],[1 3 2]),0.05),0.15); h1=evalfr(sd,1); h2=evalfr(sd,0.5);` | ok | ok | **PASS** | max_abs=8.615e-14 max_rel=8.615e-14 |
| `d2d-normal-4` | normal | `sd=d2d(sysd,0.2,'tustin'); h1=evalfr(sd,1); h2=evalfr(sd,0.5);` | ok | ok | **PASS** | max_abs=1.688e-14 max_rel=1.688e-14 |
| `d2d-normal-5` | normal | `sd=d2d(sysd,0.15,'tustin'); h1=evalfr(sd,1); h2=evalfr(sd,0.5);` | ok | ok | **PASS** | max_abs=2.665e-14 max_rel=2.665e-14 |
| `d2d-normal-6` | normal | `sd=d2d(c2d(tf([1 1],[1 2 3]),0.2),0.1,'tustin'); h1=evalfr(sd,1); h2=evalfr(sd,0.5);` | ok | ok | **PASS** | max_abs=2.720e-15 max_rel=8.160e-15 |
| `d2d-boundary-7` | boundary | `sd=d2d(sysd,0.1); h1=evalfr(sd,1); h2=evalfr(sd,0.5);` | ok | ok | **PASS** | max_abs=7.907e-12 max_rel=1.930e-10 |
| `d2d-boundary-8` | boundary | `sd=d2d(sysd,1); h1=evalfr(sd,1); h2=evalfr(sd,0.5);` | ok | ok | **PASS** | max_abs=3.091e-10 max_rel=2.017e-11 |
| `d2d-boundary-9` | boundary | `sd=d2d(sysd,0.1,'tustin'); h1=evalfr(sd,1); h2=evalfr(sd,0.5);` | ok | ok | **PASS** | max_abs=3.775e-15 max_rel=1.321e-14 |
| `d2d-boundary-10` | boundary | `sd=d2d(sysd,1,'tustin'); h1=evalfr(sd,1); h2=evalfr(sd,0.5);` | ok | ok | **PASS** | max_abs=2.043e-12 max_rel=2.192e-13 |
| `d2d-abnormal-11` | abnormal | `sd=d2d(sysd,0,0.2); h1=evalfr(sd,1); h2=evalfr(sd,0.5);` | error: tf: numerator coefficients must be finite | error: Control:transformation:d2d06 "d2d" 命令的第二个输入参数必须为有限正标量。 | **PASS** | TensorLab 按预期报错：tf: numerator coefficients must be finite |
| `d2d-abnormal-12` | abnormal | `sd=d2d(sysd,0.1,0.2,'bad'); h1=evalfr(sd,1); h2=evalfr(sd,0.5);` | error: supported methods: zoh, tustin | error: Control:transformation:d2d10 The third input argument of the "d2d" command must be a character vector or an option set. Type "help d2dOptions" for more d… | **PASS** | TensorLab 按预期报错：supported methods: zoh, tustin |

## `dlqr`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `dlqr-normal-1` | normal | `[K,S,e]=dlqr(A,B,Q,R);` | ok | ok | **PASS** | max_abs=4.754e-12 max_rel=3.543e-13 |
| `dlqr-normal-2` | normal | `[K,S,e]=dlqr(A,B,2*Q,1);` | ok | ok | **PASS** | max_abs=4.313e-12 max_rel=1.788e-13 |
| `dlqr-normal-3` | normal | `[K,S,e]=dlqr([0.9 0.2;0 0.8],[0;1],Q,2);` | ok | ok | **PASS** | max_abs=1.041e-12 max_rel=2.574e-13 |
| `dlqr-boundary-4` | boundary | `[K,S,e]=dlqr(A,B,Q,1);` | ok | ok | **PASS** | max_abs=4.754e-12 max_rel=3.543e-13 |
| `dlqr-boundary-5` | boundary | `[K,S,e]=dlqr(A,B,Q,10);` | ok | ok | **PASS** | max_abs=1.489e-11 max_rel=4.380e-13 |
| `dlqr-abnormal-6` | abnormal | `[K,S,e]=dlqr(A,B,Q,0);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `dlqr-abnormal-7` | abnormal | `[K,S,e]=dlqr(A,B,-Q,1);` | ok | error: Control:design:lqr2 无法计算 LQR 设计的稳定黎卡提解 S。 这可能是因为: * (A,E) 具有不可通过 B 控制的虚轴或单位圆模式， * R 不是正定矩阵， * [Q N;N' R] 需要是不定矩阵， * 状态方程中的 E 矩阵是奇异矩阵。 | **WARN** | TensorLab 接受了越界输入（未报错） |

## `evalfr`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `evalfr-normal-1` | normal | `h=evalfr(sys,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `evalfr-normal-2` | normal | `h=evalfr(sys,0);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `evalfr-normal-3` | normal | `h=evalfr(sys,1+1i);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `evalfr-boundary-4` | boundary | `h=evalfr(sys,0);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `evalfr-boundary-5` | boundary | `h=evalfr(sys,100);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `evalfr-abnormal-6` | abnormal | `h=evalfr(sys,-1);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `evalfr-abnormal-7` | abnormal | `h=evalfr([],1);` | error: LoadMember on non-object | error: MATLAB:UndefinedFunction 未定义与 'double' 类型的输入参数相对应的函数 'evalfr'。 | **PASS** | TensorLab 按预期报错：LoadMember on non-object |

## `freqresp`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `freqresp-normal-1` | normal | `H=squeeze(freqresp(sys,w));` | ok | ok | **PASS** | max_abs=3.331e-16 max_rel=3.331e-16 |
| `freqresp-normal-2` | normal | `H=squeeze(freqresp(tf([1 1],[1 2 3]),w));` | ok | ok | **PASS** | max_abs=1.804e-16 max_rel=3.226e-16 |
| `freqresp-normal-3` | normal | `H=squeeze(freqresp(tf([1],[1 1]),w));` | ok | ok | **PASS** | max_abs=2.289e-16 max_rel=2.289e-16 |
| `freqresp-boundary-4` | boundary | `H=squeeze(freqresp(sys,0));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `freqresp-boundary-5` | boundary | `H=squeeze(freqresp(sys,100));` | ok | ok | **PASS** | max_abs=1.355e-20 max_rel=1.355e-16 |
| `freqresp-abnormal-6` | abnormal | `H=squeeze(freqresp(sys,-1));` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `freqresp-abnormal-7` | abnormal | `H=squeeze(freqresp([],w));` | error: LoadMember on non-object | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：LoadMember on non-object |

## `initial`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `initial-normal-1` | normal | `[y,tout]=initial(sys,x0,t);` | ok | error: Control:analysis:utCheckComputability1 仅状态空间模型支持初始条件响应。 | **WARN** | MATLAB 报错：Control:analysis:utCheckComputability1 仅状态空间模型支持初始条件响应。 |
| `initial-normal-2` | normal | `[y,tout]=initial(sys,[0;1],t);` | ok | error: Control:analysis:utCheckComputability1 仅状态空间模型支持初始条件响应。 | **WARN** | MATLAB 报错：Control:analysis:utCheckComputability1 仅状态空间模型支持初始条件响应。 |
| `initial-normal-3` | normal | `[y,tout]=initial(tf([1],[1 1]),[1],t);` | ok | error: Control:analysis:utCheckComputability1 仅状态空间模型支持初始条件响应。 | **WARN** | MATLAB 报错：Control:analysis:utCheckComputability1 仅状态空间模型支持初始条件响应。 |
| `initial-boundary-4` | boundary | `[y,tout]=initial(sys,x0,0);` | ok | error: Control:analysis:rfinputs13 在时间响应命令中，最终时间必须为正标量。 | **WARN** | MATLAB 报错：Control:analysis:rfinputs13 在时间响应命令中，最终时间必须为正标量。 |
| `initial-boundary-5` | boundary | `[y,tout]=initial(sys,x0,(0:0.01:0.1)');` | ok | error: Control:analysis:utCheckComputability1 仅状态空间模型支持初始条件响应。 | **WARN** | MATLAB 报错：Control:analysis:utCheckComputability1 仅状态空间模型支持初始条件响应。 |
| `initial-abnormal-6` | abnormal | `[y,tout]=initial(sys,[1],t);` | ok | error: Control:analysis:utCheckComputability1 仅状态空间模型支持初始条件响应。 | **WARN** | TensorLab 接受了越界输入（未报错） |
| `initial-abnormal-7` | abnormal | `[y,tout]=initial([],x0,t);` | error: LoadMember on non-object | error: MATLAB:narginchk:notEnoughInputs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：LoadMember on non-object |

## `isct`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isct-normal-1` | normal | `y=isct(sys);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isct-normal-2` | normal | `y=isct(tf([1],[1 1]));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isct-normal-3` | normal | `y=isct(tf([1 1],[1 2 3]));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isct-boundary-4` | boundary | `y=isct(sysd);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isct-boundary-5` | boundary | `y=isct(tf([1],[1]));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isct-abnormal-6` | abnormal | `y=isct([]);` | error: LoadMember on non-object | error: MATLAB:UndefinedFunction 未定义与 'double' 类型的输入参数相对应的函数 'isct'。 | **PASS** | TensorLab 按预期报错：LoadMember on non-object |
| `isct-abnormal-7` | abnormal | `y=isct(1);` | error: LoadMember on non-object | error: MATLAB:UndefinedFunction 未定义与 'double' 类型的输入参数相对应的函数 'isct'。 | **PASS** | TensorLab 按预期报错：LoadMember on non-object |

## `isdt`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `isdt-normal-1` | normal | `y=isdt(sysd);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdt-normal-2` | normal | `y=isdt(c2d(tf([1],[1 1]),0.2));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdt-normal-3` | normal | `y=isdt(c2d(tf([1 1],[1 2 3]),0.1));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdt-boundary-4` | boundary | `y=isdt(sys);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdt-boundary-5` | boundary | `y=isdt(tf([1],[1]));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `isdt-abnormal-6` | abnormal | `y=isdt([]);` | error: LoadMember on non-object | error: MATLAB:UndefinedFunction 未定义与 'double' 类型的输入参数相对应的函数 'isdt'。 | **PASS** | TensorLab 按预期报错：LoadMember on non-object |
| `isdt-abnormal-7` | abnormal | `y=isdt(1);` | error: LoadMember on non-object | error: MATLAB:UndefinedFunction 未定义与 'double' 类型的输入参数相对应的函数 'isdt'。 | **PASS** | TensorLab 按预期报错：LoadMember on non-object |

## `kalman`

> 本项目返回数值增益 L 与误差协方差 P（MATLAB 首输出为估计器模型，故 matlab:false）。模型为 nw=2（2 路噪声输入，B=[1 0;0 1]、D=[0 0]），使 MATLAB 的 QN=eye(2) 合法（旧 setup nw=1 时 MATLAB 报 Control:design:kalman2，属用例集错误，2026-12-07 用户批准修正）。⚠ matlab:false ⇒ runner :627-629 判 SKIP，含义是「未与 MATLAB 对比」= 未校验，不代表通过；本组 L 尚有已知缺陷 K51（连续系统误用离散增益公式、且忽略噪声输入矩阵 B），V2.0 顺序：先修 K51 → 对齐 [kest,L,P] → 再开 matlab:true → 再重采参照。R=0 时 Riccati/特征分解不收敛会超时

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `kalman-normal-1` | normal | `[L,P]=kalman(sys,Q,R);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `kalman-normal-2` | normal | `[L,P]=kalman(sys,2*Q,1);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `kalman-normal-3` | normal | `[L,P]=kalman(ss(-1,1,1,0),1,1);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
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
| `lsim-boundary-4` | boundary | `[y,tout]=lsim(sys,1,0);` | ok | error: Control:analysis:rfinputs18 当仿真对特定输入信号的响应时，输入数据 U 必须为包含至少两行(采样)的数值矩阵，并且不包含任何 NaN 或 Inf。 | **WARN** | MATLAB 报错：Control:analysis:rfinputs18 当仿真对特定输入信号的响应时，输入数据 U 必须为包含至少两行(采样)的数值矩阵，并且不包含任何 NaN 或 Inf。 |
| `lsim-boundary-5` | boundary | `[y,tout]=lsim(sys,u,(0:0.01:0.1)');` | ok | ok | **PASS** | max_abs=2.972e-11 max_rel=6.351e-9 |
| `lsim-abnormal-6` | abnormal | `[y,tout]=lsim(sys,u(1:5),t);` | error: U must have one element per time sample | error: Control:analysis:rfinputs19 当仿真对特定输入信号的响应时，输入数据 U 必须为矩阵，且其行数等于时间向量 T 中的采样数，列数等于输入通道数。 | **PASS** | TensorLab 按预期报错：U must have one element per time sample |
| `lsim-abnormal-7` | abnormal | `[y,tout]=lsim([],u,t);` | error: LoadMember on non-object | error: MATLAB:narginchk:notEnoughInputs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：LoadMember on non-object |

## `margin`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `margin-normal-1` | normal | `[Gm,Pm,Wcg,Wcp]=margin(sys);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `margin-normal-2` | normal | `[Gm,Pm,Wcg,Wcp]=margin(tf([1],[1 1 1]));` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `margin-normal-3` | normal | `[Gm,Pm,Wcg,Wcp]=margin(tf([1 1],[1 2 3]));` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `margin-boundary-4` | boundary | `[Gm,Pm,Wcg,Wcp]=margin(tf([1],[1]));` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `margin-boundary-5` | boundary | `[Gm,Pm,Wcg,Wcp]=margin(tf([1],[1 0]));` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `margin-abnormal-6` | abnormal | `[Gm,Pm,Wcg,Wcp]=margin([]);` | error: LoadMember on non-object | N/A | **PASS** | TensorLab 按预期报错：LoadMember on non-object |
| `margin-abnormal-7` | abnormal | `[Gm,Pm,Wcg,Wcp]=margin(1);` | error: LoadMember on non-object | N/A | **PASS** | TensorLab 按预期报错：LoadMember on non-object |

## `minreal`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `minreal-normal-1` | normal | `sysr=minreal(sys); h1=evalfr(sysr,1); h2=evalfr(sysr,0.5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `minreal-normal-2` | normal | `sysr=minreal(sys,1e-6); h1=evalfr(sysr,1); h2=evalfr(sysr,0.5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `minreal-normal-3` | normal | `sysr=minreal(tf([1 2 1],[1 3 3 1])); h1=evalfr(sysr,1); h2=evalfr(sysr,0.5);` | ok | ok | **PASS** | max_abs=1.776e-15 max_rel=2.665e-15 |
| `minreal-boundary-4` | boundary | `sysr=minreal(tf([1],[1 1]),1e-12); h1=evalfr(sysr,1); h2=evalfr(sysr,0.5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `minreal-boundary-5` | boundary | `sysr=minreal(tf([1],[1 1]),1); h1=evalfr(sysr,1); h2=evalfr(sysr,0.5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `minreal-abnormal-6` | abnormal | `sysr=minreal(sys,-1); h1=evalfr(sysr,1); h2=evalfr(sysr,0.5);` | error: tol must be a real nonnegative scalar | error: Control:transformation:minreal3 "minreal" 命令的第二个输入参数必须为实数值。 | **PASS** | TensorLab 按预期报错：tol must be a real nonnegative scalar |
| `minreal-abnormal-7` | abnormal | `sysr=minreal([],1e-6); h1=evalfr(sysr,1); h2=evalfr(sysr,0.5);` | error: LoadMember on non-object | error: MATLAB:UndefinedFunction 未定义与 'double' 类型的输入参数相对应的函数 'evalfr'。 | **PASS** | TensorLab 按预期报错：LoadMember on non-object |

## `nichols`

> mag 为绝对幅值，phase 为角度（与 MATLAB 一致）

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `nichols-normal-1` | normal | `[mag,phase,wout]=nichols(sys,w); mag=squeeze(mag); phase=squeeze(phase);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `nichols-normal-2` | normal | `[mag,phase,wout]=nichols(tf([1 1],[1 2 3]),w); mag=squeeze(mag); phase=squeeze(phase);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `nichols-normal-3` | normal | `[mag,phase,wout]=nichols(tf([1],[1 1]),w); mag=squeeze(mag); phase=squeeze(phase);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `nichols-boundary-4` | boundary | `[mag,phase,wout]=nichols(sys,0); mag=squeeze(mag); phase=squeeze(phase);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `nichols-boundary-5` | boundary | `[mag,phase,wout]=nichols(sys,100); mag=squeeze(mag); phase=squeeze(phase);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `nichols-abnormal-6` | abnormal | `[mag,phase,wout]=nichols(sys,-1); mag=squeeze(mag); phase=squeeze(phase);` | ok | N/A | **WARN** | TensorLab 接受了越界输入（未报错） |
| `nichols-abnormal-7` | abnormal | `[mag,phase,wout]=nichols([],w); mag=squeeze(mag); phase=squeeze(phase);` | error: LoadMember on non-object | N/A | **PASS** | TensorLab 按预期报错：LoadMember on non-object |

## `parallel`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `parallel-normal-1` | normal | `sysp=parallel(sys1,sys2); h1=evalfr(sysp,1); h2=evalfr(sysp,0.5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `parallel-normal-2` | normal | `sysp=parallel(sys1,sys1); h1=evalfr(sysp,1); h2=evalfr(sysp,0.5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `parallel-normal-3` | normal | `sysp=parallel(tf([1],[1 1]),tf([1 1],[1 2 3])); h1=evalfr(sysp,1); h2=evalfr(sysp,0.5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `parallel-boundary-4` | boundary | `sysp=parallel(sys1,tf([0],[1])); h1=evalfr(sysp,1); h2=evalfr(sysp,0.5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `parallel-boundary-5` | boundary | `sysp=parallel(sys1,sys1); h1=evalfr(sysp,1); h2=evalfr(sysp,0.5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `parallel-abnormal-6` | abnormal | `sysp=parallel(sys1,[]); h1=evalfr(sysp,1); h2=evalfr(sysp,0.5);` | error: LoadMember on non-object | ok | **WARN** | TensorLab 按预期报错：LoadMember on non-object；MATLAB 接受了该输入 |
| `parallel-abnormal-7` | abnormal | `sysp=parallel([],sys2); h1=evalfr(sysp,1); h2=evalfr(sysp,0.5);` | error: LoadMember on non-object | ok | **WARN** | TensorLab 按预期报错：LoadMember on non-object；MATLAB 接受了该输入 |

## `place`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `place-normal-1` | normal | `K=place(A,B,p);` | ok | ok | **PASS** | max_abs=1.066e-14 max_rel=5.921e-16 |
| `place-normal-2` | normal | `K=place(A,B,[-1;-2]);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.000e+0 |
| `place-normal-3` | normal | `K=place([0 1;-1 -2],[0;1],[-3;-4]);` | ok | ok | **PASS** | max_abs=1.776e-15 max_rel=1.615e-16 |
| `place-boundary-4` | boundary | `K=place(-1,1,-2);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `place-boundary-5` | boundary | `K=place(A,B,[-10;-20]);` | ok | ok | **PASS** | max_abs=5.684e-14 max_rel=2.871e-16 |
| `place-abnormal-6` | abnormal | `K=place(A,B,[-1]);` | error: the number of poles must equal the number of states | error: Control:design:place3 在 "place(A,B,P)" 命令中，向量 P 的条目数必须等于 A 中的行数。 | **PASS** | TensorLab 按预期报错：the number of poles must equal the number of states |
| `place-abnormal-7` | abnormal | `K=place([1 0;0 1],[0;0],[-1;-2]);` | ok | error: Control:design:place4 在 "place(A,B,P)" 命令中，矩阵 B 的秩必须为非零值。 | **WARN** | TensorLab 接受了越界输入（未报错） |

## `series`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `series-normal-1` | normal | `syss=series(sys1,sys2); h1=evalfr(syss,1); h2=evalfr(syss,0.5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `series-normal-2` | normal | `syss=series(sys1,sys1); h1=evalfr(syss,1); h2=evalfr(syss,0.5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `series-normal-3` | normal | `syss=series(tf([1],[1 1]),tf([1 1],[1 2 3])); h1=evalfr(syss,1); h2=evalfr(syss,0.5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `series-boundary-4` | boundary | `syss=series(sys1,tf([1],[1])); h1=evalfr(syss,1); h2=evalfr(syss,0.5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `series-boundary-5` | boundary | `syss=series(sys1,sys1); h1=evalfr(syss,1); h2=evalfr(syss,0.5);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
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
| `ss2tf-abnormal-6` | abnormal | `[num,den]=ss2tf(A,B,C,D,2);` | ok | error: Controllib:general:IncorrectIU IU 不能超过系统输入的数目。 | **WARN** | TensorLab 接受了越界输入（未报错） |
| `ss2tf-abnormal-7` | abnormal | `[num,den]=ss2tf([],[],[],[],1);` | error: ss2tf currently supports single-input systems only | ok | **WARN** | TensorLab 按预期报错：ss2tf currently supports single-input systems only；MATLAB 接受了该输入 |

## `ss2zp`

> 本项目 ss2zp 为 4 参数形式，不支持 MATLAB 的通道索引 IU。known-difference（用户 2026-12-07 裁决 C＝不可对齐）：ss2zp-normal-3 的极点集合与 MATLAB 相同、仅顺序不同（ML [-2,-1] / TL [-1,-2]，排序后逐元素差 0）；顺序由内核 roots() 决定，已登记不可对齐。⚠ 【2026-12-07 15:2x 落地】用户已裁「选项 2」：runner 增加用例级 known，本组这条现归 **KNOWN-CASE（≠PASS，也≠FAIL）**，数值差异照样写进报告；机制见 gaps.md 的 K-RUNNER-KNOWN 与 docs/testing/toolbox-testing-guide.md「KNOWN-CASE 的含义与边界」。见 gaps.md K53 与 docs/testing/artifact-freeze.md §6.5

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ss2zp-normal-1` | normal | `[z,p,k]=ss2zp(A,B,C,D);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ss2zp-normal-2` | normal | `[z,p,k]=ss2zp([0 1;-1 -2],[0;1],[1 0],0);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ss2zp-normal-3` | normal | `[z,p,k]=ss2zp([-1 0;0 -2],[1;1],[1 0],0);` | ok | ok | **KNOWN-CASE** | known-case K53：极点集合相同、仅顺序不同（ML [-2,-1] / TL [-1,-2]，排序后逐元素差 0）；顺序由内核 roots() 决定，用户 2026-12-07 裁决 C＝不可对齐；实测差异 p: abs=1.000e+0 rel=5.000e-1（超出 tol，按已裁定差异归类） |
| `ss2zp-boundary-4` | boundary | `[z,p,k]=ss2zp(-1,1,1,0);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ss2zp-boundary-5` | boundary | `[z,p,k]=ss2zp([0 1;-2 -3],[0;1],[0 1],0);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ss2zp-abnormal-6` | abnormal | `[z,p,k]=ss2zp(A,B,C,D,2);` | error: semantic function ss2zp expected 4 inputs, got 5 | error: Controllib:general:IncorrectIU IU 不能超过系统输入的数目。 | **PASS** | TensorLab 按预期报错：semantic function ss2zp expected 4 inputs, got 5 |
| `ss2zp-abnormal-7` | abnormal | `[z,p,k]=ss2zp([],[],[],[],1);` | error: semantic function ss2zp expected 4 inputs, got 5 | ok | **WARN** | TensorLab 按预期报错：semantic function ss2zp expected 4 inputs, got 5；MATLAB 接受了该输入 |

## `ssdata`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `ssdata-normal-1` | normal | `[A2,B2,C2,D2]=ssdata(sys);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ssdata-normal-2` | normal | `[A2,B2,C2,D2]=ssdata(ss(-1,1,1,0));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ssdata-normal-3` | normal | `[A2,B2,C2,D2]=ssdata(ss([0 1;-2 -3],[0;1],[1 0],0));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ssdata-boundary-4` | boundary | `[A2,B2,C2,D2]=ssdata(ss(-1,1,1,0));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ssdata-boundary-5` | boundary | `[A2,B2,C2,D2]=ssdata(ss(zeros(2),ones(2,1),ones(1,2),0));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ssdata-abnormal-6` | abnormal | `[A2,B2,C2,D2]=ssdata([]);` | error: LoadMember on non-object | error: MATLAB:UndefinedFunction 未定义与 'double' 类型的输入参数相对应的函数 'ssdata'。 | **PASS** | TensorLab 按预期报错：LoadMember on non-object |
| `ssdata-abnormal-7` | abnormal | `[A2,B2,C2,D2]=ssdata(1);` | error: LoadMember on non-object | error: MATLAB:UndefinedFunction 未定义与 'double' 类型的输入参数相对应的函数 'ssdata'。 | **PASS** | TensorLab 按预期报错：LoadMember on non-object |

## `tf2ss`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `tf2ss-normal-1` | normal | `[A2,B2,C2,D2]=tf2ss(num,den);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tf2ss-normal-2` | normal | `[A2,B2,C2,D2]=tf2ss([1],[1 2 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tf2ss-normal-3` | normal | `[A2,B2,C2,D2]=tf2ss([2 1],[1 4 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tf2ss-boundary-4` | boundary | `[A2,B2,C2,D2]=tf2ss([1],[1 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tf2ss-boundary-5` | boundary | `[A2,B2,C2,D2]=tf2ss([1 0 0],[1 3 3 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tf2ss-abnormal-6` | abnormal | `[A2,B2,C2,D2]=tf2ss([1],[0 1]);` | error: denominator leading coefficient must be non-zero | ok | **WARN** | TensorLab 按预期报错：denominator leading coefficient must be non-zero；MATLAB 接受了该输入 |
| `tf2ss-abnormal-7` | abnormal | `[A2,B2,C2,D2]=tf2ss([],[]);` | error: Index 1 out of bounds (1 to 0) | ok | **WARN** | TensorLab 按预期报错：Index 1 out of bounds (1 to 0)；MATLAB 接受了该输入 |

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

## `tfdata`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `tfdata-normal-1` | normal | `[num,den]=tfdata(sys);` | ok | error: MATLAB:math:mustBeNumericCharOrLogical 数据类型无效。参量必须为数值、字符或逻辑值。 | **WARN** | MATLAB 报错：MATLAB:math:mustBeNumericCharOrLogical 数据类型无效。参量必须为数值、字符或逻辑值。 |
| `tfdata-normal-2` | normal | `[num,den]=tfdata(tf([1],[1 2 1]));` | ok | error: MATLAB:math:mustBeNumericCharOrLogical 数据类型无效。参量必须为数值、字符或逻辑值。 | **WARN** | MATLAB 报错：MATLAB:math:mustBeNumericCharOrLogical 数据类型无效。参量必须为数值、字符或逻辑值。 |
| `tfdata-normal-3` | normal | `[num,den]=tfdata(tf([2 1],[1 4 3]));` | ok | error: MATLAB:math:mustBeNumericCharOrLogical 数据类型无效。参量必须为数值、字符或逻辑值。 | **WARN** | MATLAB 报错：MATLAB:math:mustBeNumericCharOrLogical 数据类型无效。参量必须为数值、字符或逻辑值。 |
| `tfdata-boundary-4` | boundary | `[num,den]=tfdata(tf([1],[1 1]));` | ok | error: MATLAB:math:mustBeNumericCharOrLogical 数据类型无效。参量必须为数值、字符或逻辑值。 | **WARN** | MATLAB 报错：MATLAB:math:mustBeNumericCharOrLogical 数据类型无效。参量必须为数值、字符或逻辑值。 |
| `tfdata-boundary-5` | boundary | `[num,den]=tfdata(tf([1],[1]));` | ok | error: MATLAB:math:mustBeNumericCharOrLogical 数据类型无效。参量必须为数值、字符或逻辑值。 | **WARN** | MATLAB 报错：MATLAB:math:mustBeNumericCharOrLogical 数据类型无效。参量必须为数值、字符或逻辑值。 |
| `tfdata-abnormal-6` | abnormal | `[num,den]=tfdata([]);` | error: LoadMember on non-object | error: MATLAB:UndefinedFunction 未定义与 'double' 类型的输入参数相对应的函数 'tfdata'。 | **PASS** | TensorLab 按预期报错：LoadMember on non-object |
| `tfdata-abnormal-7` | abnormal | `[num,den]=tfdata(1);` | error: LoadMember on non-object | error: MATLAB:UndefinedFunction 未定义与 'double' 类型的输入参数相对应的函数 'tfdata'。 | **PASS** | TensorLab 按预期报错：LoadMember on non-object |

## `zp2ss`

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `zp2ss-normal-1` | normal | `[A2,B2,C2,D2]=zp2ss(z,p,k);` | ok | ok | **FAIL** | A2: abs=3.551e+0 rel=7.101e-1; C2: abs=5.918e-1 rel=5.918e-1 |
| `zp2ss-normal-2` | normal | `[A2,B2,C2,D2]=zp2ss([],[-1;-2],2);` | ok | ok | **FAIL** | A2: abs=5.858e-1 rel=1.953e-1; C2: abs=5.858e-1 rel=4.142e-1 |
| `zp2ss-normal-3` | normal | `[A2,B2,C2,D2]=zp2ss([-1;-2],[-3;-4],1);` | ok | ok | **FAIL** | A2: abs=8.536e+0 rel=1.219e+0; C2: abs=7.113e+0 rel=1.778e+0 |
| `zp2ss-boundary-4` | boundary | `[A2,B2,C2,D2]=zp2ss([],-1,1);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `zp2ss-boundary-5` | boundary | `[A2,B2,C2,D2]=zp2ss([-1;-2;-3],[-4;-5;-6],1);` | ok | ok | **FAIL** | A2: abs=1.200e+2 rel=1.091e+1; B2: abs=1.000e+0 rel=1.000e+0; C2: abs=1.096e+2 rel=1.827e+1 |
| `zp2ss-abnormal-6` | abnormal | `[A2,B2,C2,D2]=zp2ss(z,[],k);` | error: denominator must have degree at least 1 | error: Controllib:general:improperSystem 必须为本征系统。 | **PASS** | TensorLab 按预期报错：denominator must have degree at least 1 |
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
| `zp2tf-abnormal-6` | abnormal | `[num,den]=zp2tf(z,[],k);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |
| `zp2tf-abnormal-7` | abnormal | `[num,den]=zp2tf([],[],0);` | ok | ok | **WARN** | TensorLab 接受了越界输入（未报错） |

## `pzplot`

> TensorLab 的 pzplot 是 pzmap 的绘图包装（不返回 chart 对象）；用例通过 pzmap 校验同一数据路径

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `pzplot-normal-1` | normal | `pzplot(sys); [p,z]=pzmap(sys);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `pzplot-normal-2` | normal | `pzplot(sys0); [p,z]=pzmap(sys0);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `pzplot-normal-3` | normal | `pzplot(sysss); [p,z]=pzmap(sysss);` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `pzplot-boundary-4` | boundary | `pzplot(tf(1,[1 0 1])); [p,z]=pzmap(tf(1,[1 0 1]));` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `pzplot-boundary-5` | boundary | `pzplot(tf(1,[1 0])); [p,z]=pzmap(tf(1,[1 0]));` | ok | N/A | **SKIP** | 未与 MATLAB 对比（无对应函数/工具箱） |
| `pzplot-abnormal-6` | abnormal | `pzplot(1); [p,z]=pzmap(1);` | error: pzmap: expected a tf or ss object, got double | N/A | **PASS** | TensorLab 按预期报错：pzmap: expected a tf or ss object, got double |
| `pzplot-abnormal-7` | abnormal | `pzplot([]); [p,z]=pzmap([]);` | error: pzmap: expected a tf or ss object, got double | N/A | **PASS** | TensorLab 按预期报错：pzmap: expected a tf or ss object, got double |


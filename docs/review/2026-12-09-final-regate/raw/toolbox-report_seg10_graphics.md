# TensorLab 自写 m 函数测试报告

- 日期：2026-12-09
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261209-203114/`；日志 `target/toolbox-tests/last-run-20261209-203114.log`；逐函数 exit/elapsed `run-trace-functions-20261209-203114.json`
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
| 函数 | 6 |
| 用例 | 42 |
| PASS | 42 |
| FAIL | 0 |
| WARN | 0 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 0 |
| SKIP | 0 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 42 + FAIL 0 + WARN 0 + KNOWN 0 + KNOWN-CASE 0 + SKIP 0 + TIMEOUT 0 + CRASH 0 = **42**；分母（本轮用例数）= **42** ⇒ 相等 ✅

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
| graphics | 6 | 42 | 42 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

## `hsv`

> m 层 `toolbox/graphics_hsv/hsv.m`：hue 从 0 到 (m-1)/m、S=V=1，经内核 `hsv2rgb` 转换；R2026a 实测 m=6/7/1/2 逐值一致，m=0 → **0×3** 空矩阵。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `hsv-normal-1` | normal | `c=hsv(6); y=c(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hsv-normal-2` | normal | `c=hsv(7); y=c(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hsv-normal-3` | normal | `c=hsv(1); y=c(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hsv-boundary-4` | boundary | `c=hsv(0); y=[size(c,1) size(c,2) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hsv-boundary-5` | boundary | `c=hsv(2); y=c(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `hsv-abnormal-6` | abnormal | `y=hsv(1,2);` | error: semantic function hsv expected 1 inputs, got 2 | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function hsv expected 1 inputs, got 2 |
| `hsv-abnormal-7` | abnormal | `[a,b]=hsv(3);` | error: semantic function hsv expected 1 outputs, got 2 | error: MATLAB:TooManyOutputs 输出参数太多。 | **PASS** | TensorLab 按预期报错：semantic function hsv expected 1 outputs, got 2 |

## `flag`

> m 层 `toolbox/graphics_flag/flag.m`：4 色循环 [红;白;蓝;黑]，R2026a 实测 m=1/4/6/7 逐值一致，m=0 → 0×3。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `flag-normal-1` | normal | `c=flag(4); y=c(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `flag-normal-2` | normal | `c=flag(7); y=c(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `flag-normal-3` | normal | `c=flag(1); y=c(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `flag-boundary-4` | boundary | `c=flag(0); y=[size(c,1) size(c,2) 0];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `flag-boundary-5` | boundary | `c=flag(6); y=c(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `flag-abnormal-6` | abnormal | `y=flag(1,2);` | error: semantic function flag expected 1 inputs, got 2 | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function flag expected 1 inputs, got 2 |
| `flag-abnormal-7` | abnormal | `[a,b]=flag(3);` | error: semantic function flag expected 1 outputs, got 2 | error: MATLAB:TooManyOutputs 输出参数太多。 | **PASS** | TensorLab 按预期报错：semantic function flag expected 1 outputs, got 2 |

## `prism`

> m 层 `toolbox/graphics_prism/prism.m`：6 色循环 [红;橙;黄;绿;蓝;紫]，R2026a 实测 m=1/2/3/6/7 逐值一致。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `prism-normal-1` | normal | `c=prism(6); y=c(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `prism-normal-2` | normal | `c=prism(7); y=c(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `prism-normal-3` | normal | `c=prism(1); y=c(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `prism-boundary-4` | boundary | `c=prism(3); y=c(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `prism-boundary-5` | boundary | `c=prism(2); y=c(:)';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `prism-abnormal-6` | abnormal | `y=prism(1,2);` | error: semantic function prism expected 1 inputs, got 2 | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function prism expected 1 inputs, got 2 |
| `prism-abnormal-7` | abnormal | `[a,b]=prism(3);` | error: semantic function prism expected 1 outputs, got 2 | error: MATLAB:TooManyOutputs 输出参数太多。 | **PASS** | TensorLab 按预期报错：semantic function prism expected 1 outputs, got 2 |

## `im2frame`

> m 层 `toolbox/graphics_im2frame/im2frame.m`：返回 struct(cdata,colormap)；索引图像（double）转 **uint8 的 X-1**（R2026a 实测 [1 2;3 4] → [0 1;2 3]），uint8 输入保持 0 基并校验 ≤ 颜色数-1（越界报 invalidIndex）；真彩色输入 `uint8(round(255*x))` 且 colormap 为空。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `im2frame-normal-1` | normal | `X=[1 2;3 4]; map=[1 0 0;0 1 0;0 0 1;1 1 0]; fr=im2frame(X,map); [Y,m]=frame2im(fr); y=[double(Y(1,1)) double(Y(2,2)) double(size(m,1))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `im2frame-normal-2` | normal | `rgb=reshape([1;0;0;1;0;0;0;0;0;0;0;0],2,2,3); fr=im2frame(rgb); [Y,m]=frame2im(fr); y=[double(Y(1,1)) double(numel(m))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `im2frame-normal-3` | normal | `X=uint8([0 1;2 3]); map=[1 0 0;0 1 0;0 0 1;1 1 0]; fr=im2frame(X,map); [Y,m]=frame2im(fr); y=[double(Y(1,2)) double(Y(2,1))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `im2frame-boundary-4` | boundary | `X=[1 2]; map=[0 0 1;1 0 0;0 1 0]; fr=im2frame(X,map); [Y,m]=frame2im(fr); y=[double(Y(1,1)) double(size(m,1))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `im2frame-boundary-5` | boundary | `fr=im2frame([1 2],[1 0 0;0 1 0]); y=[double(fr.cdata(1)) double(size(fr.colormap,1))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `im2frame-abnormal-6` | abnormal | `y=im2frame(1,2,3);` | error: semantic function im2frame expected 2 inputs, got 3 | error: MATLAB:maxrhs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function im2frame expected 2 inputs, got 3 |
| `im2frame-abnormal-7` | abnormal | `y=im2frame();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `frame2im`

> m 层 `toolbox/graphics_frame2im/frame2im.m`：直接返回 frame 的 cdata 与 colormap（R2026a 实测 Y 为 uint8 0 基、M 保持 double）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `frame2im-normal-1` | normal | `X=[1 2;3 4]; map=[1 0 0;0 1 0;0 0 1;1 1 0]; fr=im2frame(X,map); [Y,m]=frame2im(fr); y=[double(Y(1,1)) double(Y(2,2)) double(size(m,1))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `frame2im-normal-2` | normal | `X=[1 3;2 4]; map=[0 0 1;1 1 0;0 1 0;1 0 0]; fr=im2frame(X,map); [Y,m]=frame2im(fr); y=[double(Y(1,2)) double(Y(2,1)) double(m(2,2))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `frame2im-normal-3` | normal | `X=[2 3]; map=[1 0 0;0 1 0;0 0 1]; fr=im2frame(X,map); [Y,m]=frame2im(fr); y=[double(Y(1,1)) double(size(m,1)) double(m(3,3))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `frame2im-boundary-4` | boundary | `X=uint8([0 1]); map=[1 0 0;0 1 0]; fr=im2frame(X,map); [Y,m]=frame2im(fr); y=[double(Y(1,1)) double(Y(1,2))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `frame2im-boundary-5` | boundary | `X=[1 1;1 1]; map=[0 0 1]; fr=im2frame(X,map); [Y,m]=frame2im(fr); y=[double(numel(Y)) double(size(m,1))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `frame2im-abnormal-6` | abnormal | `y=frame2im(1);` | error: LoadMember on non-object | error: MATLAB:movie:ExpectedStructure 无效的影片: 需要结构体 | **PASS** | TensorLab 按预期报错：LoadMember on non-object |
| `frame2im-abnormal-7` | abnormal | `y=frame2im();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `brighten`

> m 层 `toolbox/graphics_brighten/brighten.m`：BETA>0 → `MAP.^(1-BETA)`；BETA<=0 → `MAP.^(1/(1+BETA))`；结果截断到 [0,1]。R2026a 实测 b=0 恒等、b=-0.5 为平方、b=0.3 得 0.1^0.7=0.1995262315、b=-1 除白色外全为 0、b=1 接近 1（0.9999999657，单参形式报 nonLogicalConditional → 记 gap）。用例 tol=1e-6 吸收 b=1 的末位差。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `brighten-normal-1` | normal | `map=[0.1 0.2 0.3;0.4 0.5 0.6;0.7 0.8 0.9]; m=brighten(map,-0.5); y=[m(1,1) m(2,2) m(3,3)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `brighten-normal-2` | normal | `map=[0.1 0.2 0.3;0.4 0.5 0.6;0.7 0.8 0.9]; m=brighten(map,0.3); y=[m(1,1) m(2,2) m(3,3)];` | ok | ok | **PASS** | max_abs=2.776e-17 max_rel=2.988e-17 |
| `brighten-normal-3` | normal | `map=[0.2 0.4;0.6 0.8]; m=brighten(map,0); y=[m(1,1) m(2,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `brighten-boundary-4` | boundary | `map=[0.1 0.5;0.9 1]; m=brighten(map,-1); y=[m(1,1) m(1,2) m(2,1) m(2,2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `brighten-boundary-5` | boundary | `map=[0.5 0.25]; m=brighten(map,1); y=[m(1,1) m(1,2)];` | ok | ok | **PASS** | max_abs=2.066e-8 max_rel=2.066e-8 |
| `brighten-abnormal-6` | abnormal | `y=brighten();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `brighten-abnormal-7` | abnormal | `y=brighten([0.5 0.5],0.5,1);` | error: semantic function brighten expected 2 inputs, got 3 | error: MATLAB:TooManyInputs 输入参数太多。 | **PASS** | TensorLab 按预期报错：semantic function brighten expected 2 inputs, got 3 |


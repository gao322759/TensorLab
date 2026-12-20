# TensorLab 自写 m 函数测试报告

- 日期：2026-12-09
- 内核：RunMat 0.6.2
- TensorLab：0.7.0（debug）
- 被测二进制：`F:/软件开发/TensorLab/target/debug/tensorlab.exe`
- 本轮归档：脚本 `target/toolbox-tests/tl-20261209-205802/`；日志 `target/toolbox-tests/last-run-20261209-205802.log`；逐函数 exit/elapsed `run-trace-functions-20261209-205802.json`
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
| 函数 | 21 |
| 用例 | 147 |
| PASS | 147 |
| FAIL | 0 |
| WARN | 0 |
| KNOWN（机制级内核限制） | 0 |
| KNOWN-CASE（用例级已裁定差异） | 0 |
| SKIP | 0 |
| TIMEOUT | 0 |
| CRASH | 0 |

**桶核算式（八桶）：** PASS 147 + FAIL 0 + WARN 0 + KNOWN 0 + KNOWN-CASE 0 + SKIP 0 + TIMEOUT 0 + CRASH 0 = **147**；分母（本轮用例数）= **147** ⇒ 相等 ✅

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
| polyfun | 21 | 147 | 147 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

## `convhull`

> 单调链 Andrew；从输入中最小序号的凸包顶点起逆时针，首点重复于末尾（R2026a 实测）。共线点被剔除。3-D 点为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `convhull-normal-1` | normal | `k=convhull([0 1 1 0 0.5],[0 0 1 1 0.5]); y=k';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `convhull-normal-2` | normal | `k=convhull([0 0;1 0;0 1;1 1;0.5 0.5]); y=k';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `convhull-normal-3` | normal | `k=convhull([0 2 2 0 1],[0 0 2 2 1]); y=k';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `convhull-boundary-4` | boundary | `k=convhull([0 1 0],[0 0 1]); y=k';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `convhull-boundary-5` | boundary | `k=convhull([1 0;0 0;1 1;0 1]); y=k';` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `convhull-abnormal-6` | abnormal | `y=convhull([0 1],[0 1]);` | error: At least three points are required. | error: MATLAB:convhull:NotEnoughPtsConvhullErrId 计算凸包时出错。指定的特征点数目不足。 | **PASS** | TensorLab 按预期报错：At least three points are required. |
| `convhull-abnormal-7` | abnormal | `y=convhull();` | error: Not enough input arguments. | error: MATLAB:convhull:BadArgsErrId 无效参数 - 输入与允许的参数设定不匹配。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `convhulln`

> 仅 2-D 点集（返回 N×2 边表，不闭合）；3-D 及以上为 gap。MATLAB 的边方向由 qhull 决定（不保证 CCW），用例比较无向边的规范排序。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `convhulln-normal-1` | normal | `P=[0 0;1 0;0 1;1 1;0.5 0.5]; k=convhulln(P); d=size(k); e=zeros(d(1),2); for i=1:d(1); a=k(i,1); b=k(i,2); if a>b; t=a; a=b; b=t; end; e(i,1)=a; e(i,2)=b; end; y=sortrows(e);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `convhulln-normal-2` | normal | `P=[0 0;1 0;0 1]; k=convhulln(P); d=size(k); e=zeros(d(1),2); for i=1:d(1); a=k(i,1); b=k(i,2); if a>b; t=a; a=b; b=t; end; e(i,1)=a; e(i,2)=b; end; y=sortrows(e);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `convhulln-normal-3` | normal | `P=[1 1;3 1;1 3;3 3]; k=convhulln(P); d=size(k); e=zeros(d(1),2); for i=1:d(1); a=k(i,1); b=k(i,2); if a>b; t=a; a=b; b=t; end; e(i,1)=a; e(i,2)=b; end; y=sortrows(e);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `convhulln-boundary-4` | boundary | `P=[0 0;2 0;0 2;1 0]; k=convhulln(P); d=size(k); e=zeros(d(1),2); for i=1:d(1); a=k(i,1); b=k(i,2); if a>b; t=a; a=b; b=t; end; e(i,1)=a; e(i,2)=b; end; y=sortrows(e);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `convhulln-boundary-5` | boundary | `P=[0 0;-1 0;0 -1]; k=convhulln(P); d=size(k); e=zeros(d(1),2); for i=1:d(1); a=k(i,1); b=k(i,2); if a>b; t=a; a=b; b=t; end; e(i,1)=a; e(i,2)=b; end; y=sortrows(e);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `convhulln-abnormal-6` | abnormal | `y=convhulln([0 0;1 1]);` | error: At least three points are required. | error: MATLAB:cgprechecks:NotEnoughPts 指定的特征点数目不足。 | **PASS** | TensorLab 按预期报错：At least three points are required. |
| `convhulln-abnormal-7` | abnormal | `y=convhulln();` | error: Not enough input arguments. | error: MATLAB:convhulln:NotEnoughInputs 需要至少 1 个输入。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `delaunay`

> Bowyer-Watson；输出规范化为『最小顶点在前 + 行排序』。三角剖分顺序与 MATLAB 不同，用例比较三角形数与总面积（一般位置下唯一）。3-D 为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `delaunay-normal-1` | normal | `xs=[0 1 1 0 0.5]; ys=[0 0 1 1 0.5]; t=delaunay(xs,ys); d=size(t); s=0; for i=1:d(1); p1=t(i,1); p2=t(i,2); p3=t(i,3); s=s+abs((xs(p2)-xs(p1))*(ys(p3)-ys(p1))-(xs(p3)-xs(p1))*(ys(p2)-ys(p1)))/2; end; y=[d(1) s];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `delaunay-normal-2` | normal | `xs=[0 1 0 1]; ys=[0 0 1 1]; t=delaunay(xs,ys); d=size(t); s=0; for i=1:d(1); p1=t(i,1); p2=t(i,2); p3=t(i,3); s=s+abs((xs(p2)-xs(p1))*(ys(p3)-ys(p1))-(xs(p3)-xs(p1))*(ys(p2)-ys(p1)))/2; end; y=[d(1) s];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `delaunay-normal-3` | normal | `xs=[0 1 2 0 1 2]; ys=[0 0 0 1 1 1]; t=delaunay(xs,ys); d=size(t); s=0; for i=1:d(1); p1=t(i,1); p2=t(i,2); p3=t(i,3); s=s+abs((xs(p2)-xs(p1))*(ys(p3)-ys(p1))-(xs(p3)-xs(p1))*(ys(p2)-ys(p1)))/2; end; y=[d(1) s];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `delaunay-boundary-4` | boundary | `xs=[0 1 0]; ys=[0 0 1]; t=delaunay(xs,ys); d=size(t); s=0; for i=1:d(1); p1=t(i,1); p2=t(i,2); p3=t(i,3); s=s+abs((xs(p2)-xs(p1))*(ys(p3)-ys(p1))-(xs(p3)-xs(p1))*(ys(p2)-ys(p1)))/2; end; y=[d(1) s];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `delaunay-boundary-5` | boundary | `xs=[0 2 2 0 1]; ys=[0 0 2 2 0.5]; t=delaunay(xs,ys); d=size(t); s=0; for i=1:d(1); p1=t(i,1); p2=t(i,2); p3=t(i,3); s=s+abs((xs(p2)-xs(p1))*(ys(p3)-ys(p1))-(xs(p3)-xs(p1))*(ys(p2)-ys(p1)))/2; end; y=[d(1) s];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `delaunay-abnormal-6` | abnormal | `t=delaunay([0 1],[0 1]);` | error: At least three points are required. | error: MATLAB:delaunay:ThreePtsForTriErrId 要定义三角形网格，必须提供至少三个输入点。 | **PASS** | TensorLab 按预期报错：At least three points are required. |
| `delaunay-abnormal-7` | abnormal | `t=delaunay();` | error: Not enough input arguments. | error: MATLAB:delaunay:BadArgsErrId 无效参数 - 输入与允许的参数设定不匹配。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `delaunayn`

> 仅 2-D 点集（点按行）；其余维度为 gap。MATLAB/qhull 对共圆点会报 QH6239，用例避开共圆输入。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `delaunayn-normal-1` | normal | `P=[0 0;1 0;0 1;1 1;0.5 0.5]; t=delaunayn(P); d=size(t); s=0; for i=1:d(1); p1=t(i,1); p2=t(i,2); p3=t(i,3); s=s+abs((P(p2,1)-P(p1,1))*(P(p3,2)-P(p1,2))-(P(p3,1)-P(p1,1))*(P(p2,2)-P(p1,2)))/2; end; y=[d(1) s];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `delaunayn-normal-2` | normal | `P=[0 0;1 0;0 1]; t=delaunayn(P); d=size(t); s=0; for i=1:d(1); p1=t(i,1); p2=t(i,2); p3=t(i,3); s=s+abs((P(p2,1)-P(p1,1))*(P(p3,2)-P(p1,2))-(P(p3,1)-P(p1,1))*(P(p2,2)-P(p1,2)))/2; end; y=[d(1) s];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `delaunayn-normal-3` | normal | `P=[0 0;1 0;2 0;0 1;1 1;2 1]; t=delaunayn(P); d=size(t); s=0; for i=1:d(1); p1=t(i,1); p2=t(i,2); p3=t(i,3); s=s+abs((P(p2,1)-P(p1,1))*(P(p3,2)-P(p1,2))-(P(p3,1)-P(p1,1))*(P(p2,2)-P(p1,2)))/2; end; y=[d(1) s];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `delaunayn-boundary-4` | boundary | `P=[0 0;2 0;2 2;0 1]; t=delaunayn(P); d=size(t); s=0; for i=1:d(1); p1=t(i,1); p2=t(i,2); p3=t(i,3); s=s+abs((P(p2,1)-P(p1,1))*(P(p3,2)-P(p1,2))-(P(p3,1)-P(p1,1))*(P(p2,2)-P(p1,2)))/2; end; y=[d(1) s];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `delaunayn-boundary-5` | boundary | `P=[0 0;2 0;2 2;0 2;1 0.5]; t=delaunayn(P); d=size(t); s=0; for i=1:d(1); p1=t(i,1); p2=t(i,2); p3=t(i,3); s=s+abs((P(p2,1)-P(p1,1))*(P(p3,2)-P(p1,2))-(P(p3,1)-P(p1,1))*(P(p2,2)-P(p1,2)))/2; end; y=[d(1) s];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `delaunayn-abnormal-6` | abnormal | `t=delaunayn([0 0]);` | error: At least three points are required. | error: MATLAB:cgprechecks:NotEnoughPts 指定的特征点数目不足。 | **PASS** | TensorLab 按预期报错：At least three points are required. |
| `delaunayn-abnormal-7` | abnormal | `t=delaunayn();` | error: Not enough input arguments. | error: MATLAB:delaunayn:NotEnoughInputs 输入参量的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `dsearchn`

> 穷举最近点；仅两参形式 (X,XI)。MATLAB 的 T=Delaunay 加速三参形式与 1-D 点集为 gap。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `dsearchn-normal-1` | normal | `X=[0 0;1 0;0 1;1 1]; k=dsearchn(X,[0.2 0.2]); y=[k 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dsearchn-normal-2` | normal | `X=[0 0;1 0;0 1;1 1]; [k,d]=dsearchn(X,[0.2 0.2;0.9 0.9]); y=[k(1) k(2) d(1) d(2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dsearchn-normal-3` | normal | `X=[0 0 0;1 0 0;0 1 0;0 0 1]; k=dsearchn(X,[0.9 0.1 0.1]); y=[k 1];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dsearchn-boundary-4` | boundary | `X=[0 0;1 0;0 1;1 1]; [k,d]=dsearchn(X,[1 0]); y=[k d];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dsearchn-boundary-5` | boundary | `X=[0 0;2 0;0 2;2 2]; [k,d]=dsearchn(X,[1.9 1.9;0.1 0.1]); y=[k(1) k(2) d(1) d(2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `dsearchn-abnormal-6` | abnormal | `X=[0 0;1 1]; k=dsearchn(X,1);` | error: Index out of bounds | error: MATLAB:dsearchn:XandXIColSizeMismatch X 和 XI 应具有相同的列维度。 | **PASS** | TensorLab 按预期报错：Index out of bounds |
| `dsearchn-abnormal-7` | abnormal | `k=dsearchn();` | error: Not enough input arguments. | error: MATLAB:dsearchn:NotEnoughInputs 需要至少 2 个输入。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `griddata`

> Delaunay + 重心线性插值；凸包外为 NaN；仅 linear/nearest。vector 查询返回列向量、矩阵查询保持形状（R2026a 实测）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `griddata-normal-1` | normal | `x=[0 1 0 1 0.2]; y2=[0 0 1 1 0.7]; z=x+2*y2; v=griddata(x,y2,z,0.3,0.4); y=[v v];` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.019e-16 |
| `griddata-normal-2` | normal | `x=[0 1 0 1 0.2]; y2=[0 0 1 1 0.7]; z=x+2*y2; v=griddata(x,y2,z,[0.3 0.6],[0.4 0.2]); y=[v(1) v(2)];` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.019e-16 |
| `griddata-normal-3` | normal | `x=[0 1 0 1 0.2]; y2=[0 0 1 1 0.7]; z=x+2*y2; [Xq,Yq]=meshgrid(0:0.5:1,0:0.5:1); v=griddata(x,y2,z,Xq,Yq); y=v;` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=7.401e-17 |
| `griddata-boundary-4` | boundary | `x=[0 1 0 1 0.2]; y2=[0 0 1 1 0.7]; z=x+2*y2; v=griddata(x,y2,z,0.3,0.4,'nearest'); y=[v v];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `griddata-boundary-5` | boundary | `x=[0 1 0 1 0.2]; y2=[0 0 1 1 0.7]; z=x+2*y2; v=griddata(x,y2,z,0,0.5); y=[v v];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `griddata-abnormal-6` | abnormal | `x=[0 1 0 1 0.2]; y2=[0 0 1 1 0.7]; z=x+2*y2; v=griddata(x,y2,z);` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `griddata-abnormal-7` | abnormal | `x=[0 1 0 1 0.2]; y2=[0 0 1 1 0.7]; z=x+2*y2; v=griddata(x,y2,z,0.3);` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `griddatan`

> 仅 2-D 点集；values 必须为列向量（R2026a 强制）；单查询返回标量、多查询返回列向量。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `griddatan-normal-1` | normal | `P=[0 0;1 0;0 1;1 1;0.2 0.7]; z=[0;1;2;3;1.6]; v=griddatan(P,z,[0.3 0.4]); y=[v v];` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.019e-16 |
| `griddatan-normal-2` | normal | `P=[0 0;1 0;0 1;1 1;0.2 0.7]; z=[0;1;2;3;1.6]; v=griddatan(P,z,[0.3 0.4;0.6 0.2]); y=v;` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=2.019e-16 |
| `griddatan-normal-3` | normal | `P=[0 0;1 0;0 1;1 1;0.2 0.7]; z=[0;1;2;3;1.6]; v=griddatan(P,z,[0 0;1 1;0.5 0.5]); y=v;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `griddatan-boundary-4` | boundary | `P=[0 0;1 0;0 1;1 1;0.2 0.7]; z=[0;1;2;3;1.6]; v=griddatan(P,z,[1 1]); y=[v v];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `griddatan-boundary-5` | boundary | `P=[0 0;1 0;0 1;1 1;0.2 0.7]; z=[0;1;2;3;1.6]; v=griddatan(P,z,[0 0]); y=[v v];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `griddatan-abnormal-6` | abnormal | `P=[0 0;1 0;0 1]; z=[0;1;1]; v=griddatan(P,z);` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `griddatan-abnormal-7` | abnormal | `v=griddatan();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `inpolygon`

> 奇偶射线法 + 精确共线判定；边界点同时 in=1/on=1；vector 查询返回列向量、矩阵查询保持形状（R2026a 实测）。MATLAB 接受 2 顶点退化多边形，故不用作异常用例。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `inpolygon-normal-1` | normal | `[in,on]=inpolygon([0.5 0.5 2],[0.5 1 0.5],[0 1 1 0],[0 0 1 1]); y=[in(1) in(2) in(3) on(1) on(2) on(3)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `inpolygon-normal-2` | normal | `[in,on]=inpolygon([0.5 2;0.5 0.5],[0.5 0;1 2],[0 1 1 0],[0 0 1 1]); y=[double(in(1,1)) double(in(1,2)) double(in(2,1)) double(in(2,2)) double(on(1,1)) double(on(1,2)) double(on(2,1)) double(on(2,2))];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `inpolygon-normal-3` | normal | `[in,on]=inpolygon([1 2.5 3],[1 1.5 3],[0 2 2.5 1 -0.5],[0 0 1.5 2.5 1.5]); y=[in(1) in(2) in(3) on(1) on(2) on(3)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `inpolygon-boundary-4` | boundary | `in=inpolygon(0.5,0.5,[0 1 1 0],[0 0 1 1]); y=[in in];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `inpolygon-boundary-5` | boundary | `[in,on]=inpolygon([0 1],[0 1],[0 1 1 0],[0 0 1 1]); y=[in(1) in(2) on(1) on(2)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `inpolygon-abnormal-6` | abnormal | `y=inpolygon(0.5,0.5,[0 1 1 0]);` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `inpolygon-abnormal-7` | abnormal | `y=inpolygon();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `interp3`

> meshgrid 约定（X 沿列、Y 沿行、Z 沿页）+ 三线性插值；网格外 NaN；仅 linear/nearest。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `interp3-normal-1` | normal | `v=interp3(X,Y,Z,V,1.5,1.5,1.5); y=[v v];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `interp3-normal-2` | normal | `v=interp3(X,Y,Z,V,[1.5 2.5],[1.5 2.5],[1.5 2.5]); y=v;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `interp3-normal-3` | normal | `V2=X.*Y+Z.^2; v=interp3(X,Y,Z,V2,1.5,2.5,1.5); y=[v v];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `interp3-boundary-4` | boundary | `v=interp3(X,Y,Z,V,1,1,1); y=[v v];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `interp3-boundary-5` | boundary | `v=interp3(X,Y,Z,V,3.5,1.5,1.5); y=[isnan(v) isnan(v)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `interp3-abnormal-6` | abnormal | `v=interp3(X,Y,Z,V,1.5,1.5);` | error: Not enough input arguments. | error: MATLAB:interp3:nargin 输入参数的数目不正确。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `interp3-abnormal-7` | abnormal | `v=interp3();` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `interpft`

> DFT 零填充/截断 + ifft，缩放 n/nx；行输入返回行、列输入返回列（R2026a 实测）。仅一维。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `interpft-normal-1` | normal | `y=interpft([1 2 3 4],8);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=5.551e-17 |
| `interpft-normal-2` | normal | `y=interpft([1 2 3],6);` | ok | ok | **PASS** | max_abs=8.882e-16 max_rel=2.961e-16 |
| `interpft-normal-3` | normal | `y=interpft([1 2 3 4],4);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `interpft-boundary-4` | boundary | `y=interpft([1 2 3 4],16);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=5.337e-17 |
| `interpft-boundary-5` | boundary | `v=interpft([1;2;3;4],8); y=v';` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=5.551e-17 |
| `interpft-abnormal-6` | abnormal | `y=interpft([1 2 3]);` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `interpft-abnormal-7` | abnormal | `y=interpft();` | error: Not enough input arguments. | error: MATLAB:narginchk:notEnoughInputs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `interpn`

> V 采用 ndgrid 约定（NUMEL(X1)×NUMEL(X2)，R2026a 实测）；仅 2-D 网格向量形式；网格外 NaN。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `interpn-normal-1` | normal | `V=[1 2;3 4;5 6]; v=interpn(1:3,1:2,V,1.5,1.5); y=[v v];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `interpn-normal-2` | normal | `V=[1 2;3 4;5 6]; v=interpn(1:3,1:2,V,[1.5 2.5],[1.5 1.5]); y=v;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `interpn-normal-3` | normal | `V=[1 2 3;4 5 6;7 8 9]; v=interpn(1:3,1:3,V,2.5,2.5); y=[v v];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `interpn-boundary-4` | boundary | `V=[1 2;3 4;5 6]; v=interpn(1:3,1:2,V,1,1); y=[v v];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `interpn-boundary-5` | boundary | `V=[1 2;3 4;5 6]; v=interpn(1:3,1:2,V,3.5,1.5); y=[isnan(v) isnan(v)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `interpn-abnormal-6` | abnormal | `V=[1 2;3 4;5 6]; v=interpn(1:3,1:2,V,1.5);` | error: Not enough input arguments. | error: MATLAB:interpn:nargin 输入参数的数目不正确。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `interpn-abnormal-7` | abnormal | `v=interpn();` | error: Not enough input arguments. | error: MATLAB:badsubscript 数组索引必须为正整数或逻辑值。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `makima`

> 修正 Akima 权重 w1=\|δ(k+1)-δ(k)\|+\|δ(k+1)+δ(k)\|/2、w2=\|δ(k-1)-δ(k-2)\|+\|δ(k-1)+δ(k-2)\|/2，端点斜率用 δ0=2δ1-δ2、δn=2δ(n-1)-δ(n-2)（与 R2026a 的 3.25~5.75 逐点一致）。gap: 最外两区间的端点斜率与线性外推未复刻（本实现网格外返回 NaN）；MATLAB 接受两点输入（退化为线性），本实现要求 ≥3 点。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `makima-normal-1` | normal | `x=1:7; yv=[1 2 1 3 2 4 2]; y=makima(x,yv,[3.5 4.5 5.5]);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.504e-16 |
| `makima-normal-2` | normal | `x=1:7; yv=[1 2 1 3 2 4 2]; y=makima(x,yv,[3.25 3.75]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `makima-normal-3` | normal | `x=1:7; yv=[1 2 1 3 2 4 2]; y=makima(x,yv,[4.25 4.75]);` | ok | ok | **PASS** | max_abs=4.441e-16 max_rel=1.534e-16 |
| `makima-boundary-4` | boundary | `x=1:7; yv=[1 2 1 3 2 4 2]; y=makima(x,yv,[3 5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `makima-boundary-5` | boundary | `x=1:7; yv=[1 2 1 3 2 4 2]; y=makima(x,yv,[2.5 5.75]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=6.174e-17 |
| `makima-abnormal-6` | abnormal | `y=makima([1 2 3],[1 2],1.5);` | error: X and Y must have the same number of elements. | error: MATLAB:chckxy:NumSitesMismatchValues 样本点 X 的数目 3 与值 Y 的数目 2 不相符。 | **PASS** | TensorLab 按预期报错：X and Y must have the same number of elements. |
| `makima-abnormal-7` | abnormal | `y=makima();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `mkpp`

> 构造 form/breaks/coefs/pieces/order/dim 结构；用例通过内核 ppval 验证（多段与单段）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `mkpp-normal-1` | normal | `pp=mkpp([0 1 2],[1 0 0;2 0 0]); y=ppval(pp,[0.5 1.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mkpp-normal-2` | normal | `pp=mkpp([0 1 2],[1 0 0;2 0 0]); y=[pp.order pp.pieces pp.dim];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mkpp-normal-3` | normal | `pp=mkpp([0 1 2 3],[1 0;1 1;2 1]); y=ppval(pp,[0.5 2.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mkpp-boundary-4` | boundary | `pp=mkpp([0 2],[1 2 3]); y=ppval(pp,[1 1.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mkpp-boundary-5` | boundary | `pp=mkpp([0 2],[1 2 3]); y=[pp.pieces pp.order];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `mkpp-abnormal-6` | abnormal | `pp=mkpp([0 1],[1 2 3;4 5 6]);` | error: BREAKS must have one more element than the number of pieces. | error: MATLAB:UndefinedFunction 函数或变量 'y' 无法识别。 | **PASS** | TensorLab 按预期报错：BREAKS must have one more element than the number of pieces. |
| `mkpp-abnormal-7` | abnormal | `pp=mkpp();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `poly`

> 向量根用 (x-r) 连乘展开；方阵走 eig 后展开特征多项式。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `poly-normal-1` | normal | `y=poly([1 2 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `poly-normal-2` | normal | `y=poly([1 2;3 4]);` | ok | ok | **PASS** | max_abs=2.220e-16 max_rel=4.441e-17 |
| `poly-normal-3` | normal | `y=poly([0 -1 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `poly-boundary-4` | boundary | `y=poly([2 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `poly-boundary-5` | boundary | `y=poly([0 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `poly-abnormal-6` | abnormal | `y=poly([1 2;3 4;5 6]);` | error: Input matrix must be square. | error: MATLAB:poly:InputSize 参数必须为向量或方阵。 | **PASS** | TensorLab 按预期报错：Input matrix must be square. |
| `poly-abnormal-7` | abnormal | `y=poly();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `polyarea`

> 鞋带公式，方向无关（R2026a 实测顺/逆时针均为正）。MATLAB 接受 2 顶点退化多边形（面积 0），故异常用例只测长度不匹配。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `polyarea-normal-1` | normal | `a=polyarea([0 1 1 0],[0 0 1 1]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polyarea-normal-2` | normal | `a=polyarea([0 0 1 1],[0 1 1 0]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polyarea-normal-3` | normal | `a=polyarea([0 1 0],[0 0 1]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polyarea-boundary-4` | boundary | `a=polyarea([0 2 2.5 1 -0.5],[0 0 1.5 2.5 1.5]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polyarea-boundary-5` | boundary | `a=polyarea([0 1 2],[0 0 0]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polyarea-abnormal-6` | abnormal | `a=polyarea([0 1 2],[0 1]);` | error: Index out of bounds | error: MATLAB:polyarea:XYSizeMismatch X 和 Y 的大小必须相同。 | **PASS** | TensorLab 按预期报错：Index out of bounds |
| `polyarea-abnormal-7` | abnormal | `y=polyarea();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `polydiv`

> 长除法；余数按 R2026a 约定左补零到 length(B)。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `polydiv-normal-1` | normal | `[q,r]=polydiv([1 3 2],[1 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polydiv-normal-2` | normal | `[q,r]=polydiv([1 2 3],[1 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polydiv-normal-3` | normal | `[q,r]=polydiv([1 0 -1],[1 -1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polydiv-boundary-4` | boundary | `[q,r]=polydiv([1 2 3 4],[1 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polydiv-boundary-5` | boundary | `[q,r]=polydiv([1 2 2 2 1],[1 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polydiv-abnormal-6` | abnormal | `[q,r]=polydiv([1 2],[0 1]);` | error: Leading coefficient of the divisor must be nonzero. | error: MATLAB:deconv:ZeroCoef1 当反卷积方法是 "long-division" 时，A 的第一个系数必须为非零值。 | **PASS** | TensorLab 按预期报错：Leading coefficient of the divisor must be nonzero. |
| `polydiv-abnormal-7` | abnormal | `[q,r]=polydiv();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `polyvalm`

> Horner 矩阵求值；要求方阵与行向量系数。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `polyvalm-normal-1` | normal | `y=polyvalm([1 2 3],[1 1;0 1]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polyvalm-normal-2` | normal | `y=polyvalm([2 0 -1],eye(2));` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polyvalm-normal-3` | normal | `y=polyvalm([1 1],[1 2;3 4]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polyvalm-boundary-4` | boundary | `y=polyvalm(5,[2 0;0 3]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polyvalm-boundary-5` | boundary | `y=polyvalm([1 0 0],[0 1;0 0]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `polyvalm-abnormal-6` | abnormal | `y=polyvalm([1 2],[1 2;3 4;5 6]);` | error: Input matrix must be square. | error: MATLAB:polyvalm:NonSquareMatrix 输入矩阵必须为浮点方阵。 | **PASS** | TensorLab 按预期报错：Input matrix must be square. |
| `polyvalm-abnormal-7` | abnormal | `y=polyvalm();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `pwch`

> 标准三次 Hermite（节点值与给定导数）经 mkpp 存储；通过 ppval 验证。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `pwch-normal-1` | normal | `pp=pwch([0 1 2],[0 1 0],[1 1 -1]); y=ppval(pp,[0.5 1.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pwch-normal-2` | normal | `pp=pwch([0 1 2],[0 1 4],[1 2 4]); y=ppval(pp,[0.5 1.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pwch-normal-3` | normal | `pp=pwch([0 1 2],[0 1 4],[1 2 4]); y=[pp.order pp.pieces];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pwch-boundary-4` | boundary | `pp=pwch([0 1 2],[3 3 3],[0 0 0]); y=ppval(pp,[0.5 1.5]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pwch-boundary-5` | boundary | `pp=pwch([0 1 2],[0 1 0],[1 1 -1]); y=ppval(pp,[1 2]);` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `pwch-abnormal-6` | abnormal | `pp=pwch([0 1 2],[0 1],[1 2]);` | error: X, Y and D must have the same number of elements. | error: MATLAB:badsubscript 位置 2 处的索引超出数组边界。索引不能超过 2。 | **PASS** | TensorLab 按预期报错：X, Y and D must have the same number of elements. |
| `pwch-abnormal-7` | abnormal | `pp=pwch();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `rectint`

> 矩形 [x y w h]；支持 1×4 对与 M×N 矩阵，输出重叠面积。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `rectint-normal-1` | normal | `a=rectint([0 0 2 2],[1 1 2 2]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rectint-normal-2` | normal | `a=rectint([0 0 2 2],[0 0 2 2]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rectint-normal-3` | normal | `a=rectint([0 0 4 4],[1 1 1 1]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rectint-boundary-4` | boundary | `a=rectint([0 0 1 1],[2 2 1 1]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rectint-boundary-5` | boundary | `a=rectint([0 0 1 1],[1 0 1 1]); y=[a a];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `rectint-abnormal-6` | abnormal | `a=rectint([0 0 1],[0 0 1 1]);` | error: A must be an M-by-4 matrix. | error: MATLAB:polyfun:rectintInvalidSize 位置 1 处的参数无效。 Position vectors must be N-by-4 matrices. | **PASS** | TensorLab 按预期报错：A must be an M-by-4 matrix. |
| `rectint-abnormal-7` | abnormal | `a=rectint();` | error: Not enough input arguments. | error: MATLAB:minrhs 参数列表无效。 函数需要另外 2 个输入。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `unmkpp`

> 解包 mkpp 结构（breaks/coefs/pieces/order/dim）。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `unmkpp-normal-1` | normal | `pp=mkpp([0 1 2],[1 0 0;2 0 0]); [b,c,pcs,ord,dim]=unmkpp(pp); y=[b(1) b(2) b(3) pcs ord dim];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `unmkpp-normal-2` | normal | `pp=mkpp([0 1 2],[1 0 0;2 0 0]); [b,c,pcs,ord,dim]=unmkpp(pp); y=[c(1,1) c(1,2) c(1,3) c(2,1) c(2,2) c(2,3)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `unmkpp-normal-3` | normal | `pp=mkpp([0 2],[1 2 3]); [b,c,pcs,ord,dim]=unmkpp(pp); y=[b(1) b(2) pcs ord dim];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `unmkpp-boundary-4` | boundary | `pp=mkpp([0 1 2],[1 0 0;2 0 0]); [b,c,pcs,ord,dim]=unmkpp(pp); y=b;` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `unmkpp-boundary-5` | boundary | `pp=mkpp([0 1 2],[1 0 0;2 0 0]); [b,c,pcs,ord,dim]=unmkpp(pp); y=[pcs ord];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `unmkpp-abnormal-6` | abnormal | `pp=unmkpp(5);` | error: PP must be a piecewise polynomial structure. | error: MATLAB:unmkpp:InputArrayNotPP 输入数组似乎未描述 pp 函数。 | **PASS** | TensorLab 按预期报错：PP must be a piecewise polynomial structure. |
| `unmkpp-abnormal-7` | abnormal | `pp=unmkpp();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |

## `tsearchn`

> 仅 2-D；三角形编号依赖剖分顺序（与 MATLAB 不同），用例比较『是否找到(isnan)』与重心坐标和=1。

| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |
|---|---|---|---|---|---|---|
| `tsearchn-normal-1` | normal | `X=[0 0;1 0;0 1;1 1]; TRI=delaunay(X(:,1),X(:,2)); [t,Xb]=tsearchn(X,TRI,[0.2 0.2]); y=[isnan(t) Xb(1)+Xb(2)+Xb(3)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tsearchn-normal-2` | normal | `X=[0 0;1 0;0 1;1 1]; TRI=delaunay(X(:,1),X(:,2)); [t,Xb]=tsearchn(X,TRI,[0.2 0.2;0.9 0.9]); y=[isnan(t(1)) isnan(t(2)) Xb(1,1)+Xb(1,2)+Xb(1,3) Xb(2,1)+Xb(2,2)+Xb(2,3)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tsearchn-normal-3` | normal | `X=[0 0;1 0;0 1;1 1]; TRI=delaunay(X(:,1),X(:,2)); [t,Xb]=tsearchn(X,TRI,[1 0]); s=sort(Xb); y=[isnan(t) s(1) s(2) s(3)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tsearchn-boundary-4` | boundary | `X=[0 0;1 0;0 1;1 1]; TRI=delaunay(X(:,1),X(:,2)); [t,Xb]=tsearchn(X,TRI,[3 3]); y=[isnan(t) isnan(t)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tsearchn-boundary-5` | boundary | `X=[0 0;1 0;0 1;1 1]; TRI=delaunay(X(:,1),X(:,2)); [t,Xb]=tsearchn(X,TRI,[0.5 0.5]); y=[isnan(t) Xb(1)+Xb(2)+Xb(3)];` | ok | ok | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tsearchn-abnormal-6` | abnormal | `X=[0 0;1 0;0 1;1 1]; t=tsearchn(X);` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |
| `tsearchn-abnormal-7` | abnormal | `t=tsearchn();` | error: Not enough input arguments. | error: MATLAB:minrhs 输入参数的数目不足。 | **PASS** | TensorLab 按预期报错：Not enough input arguments. |


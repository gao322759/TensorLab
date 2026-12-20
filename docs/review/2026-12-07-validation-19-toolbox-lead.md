# TL-L7-FIX-VALIDATION-19 落地报告（19 条全覆盖）

- 作者：toolbox-lead（L7 工具箱层，只改 `toolbox/**/*.m`）
- 日期：2026-12-07（03:26–03:56）
- 任务：`TL-L7-FIX-VALIDATION-19` — 19 条"abnormal 用例在 TensorLab 下假通过"的落地
- 取证输入：`docs/review/2026-12-07-validation-19-evidence-app-ide.md`（A=10 / C=3 / B=0，真跑）

## 0. 口径声明（先读这段，否则数字会读错）

| 项 | 值 |
|---|---|
| 本轮复跑被测二进制 | `target/debug/tensorlab.exe`，SHA-256 `598A62A1DC9F92EEB951013206DF711993DE36E960D4EE8108C68A82EF921B0E`，构建时间 **2026-12-07 03:47:40** |
| 本轮是否本组构建 | **否**。该 exe 在我改 `.m` 期间被其他成员（K2 侧）重建；冻结副本仍是 `target/artifacts/tensorlab-ac7ff940-20261207-003901.exe`（SHA `AC7FF940…`） |
| 因此 | 本报告所有"修后"数字的二进制口径是 **598A62A1 + 当前工作树 `.m`**；与 ac7ff940 基线（26FAIL / app-ide 取证表所用的二进制）**不可逐字节混读**。凡跨二进制比较的地方本报告都注明 |
| MATLAB | `D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -batch`（R2026a） |
| 复跑命令 | `node tests/toolbox_compare.mjs --only-fn ttest,vartest,minreal,tf2zp,fmincon,lsqlin,particleswarm,patternsearch,regionprops,kaiserord --timeout 90`（trace `run-trace-20261207-035101` 与 `-035427`，两次判定一致）<br>`node tests/toolbox_compare.mjs --only-fn isenum,isjava,iscom,isinterface,istabular --timeout 90`（trace `run-trace-20261207-035311`） |
| 稳定报告快照 | `target/tmp-classify/v19-final/report.md`（因 `docs/testing/toolbox-report.md` 每次跑都覆盖，故另存） |

**分层声明（Leader 要求分开写，别让后来人误读）**

1. **L7 侧 `nargin` 守卫是合法正确的做法**：`nargin` 在文件函数中实测可用，5 条零参用例 35/35 PASS 是真比对出来的，不是弱断言、不是放水。
2. **但它没有修根因**：其他不写守卫的 `toolbox/**/*.m` 仍会在"少传参数"时静默执行 → 那部分由内核侧 `TL-FIX-ARITY-K44` 修。
3. **复验条件**：K44 修完后必须复验"去掉 `nargin` 守卫仍 PASS"，否则无法证明内核真修好了。本条已写入 K44 验收标准第 2 条（Leader 03:42）。
4. 证据全文（含 canary 建议名）：`docs/review/2026-12-07-arity-probe-evidence-toolbox.md`。

---

## 1. 结论摘要

| 分组 | 条数 | 处置 | 当前判定 |
|---|---:|---|---|
| 零参调用 `isenum/isjava/iscom/isinterface/istabular` | 5 | `arguments` + 手写 `nargin` 守卫 | **35/35 PASS**（0 WARN，新二进制复验同结果） |
| `freqs-abnormal-7` | 1 | 已随 26FAIL 的 `freqs` 标量 N 分支修好 | PASS（未复跑，见 §5） |
| **A 类（MATLAB 拒绝 / TL 静默接受）** | **10** | **逐条补输入校验** | **10/10 PASS** |
| C 类（用例不成立） | 3 | 2 条不动 + `kaiserord` 按 `dev` 非负补校验 | PASS / 保持不动 |

**19 条全覆盖**。本轮只改 `toolbox/**/*.m`，未改用例、未改 runner、未改 CLI、未改内核、未动 `docs/gaps.md` K 表。

---

## 2. A 类 10 条逐条落地

> 修前列取自 app-ide 取证表（二进制 `ac7ff940`）与本组 26FAIL 修复后快照 `target/tmp-classify/after{1,2,3}/results.json`（同为 `ac7ff940`）；修后列为 `598A62A1` 实跑。判定列来自 trace `run-trace-20261207-035101`。

| # | 用例 | 非法形态 | MATLAB R2026a 原文（identifier + message） | TL 修前 | TL 修后（判定） |
|---:|---|---|---|---|---|
| 1 | `ttest-abnormal-6` | `alpha = 0` | `stats:ttest:BadAlpha` — ALPHA 必须为介于 0 和 1 之间的标量。 | 静默接受，`h=0 p=0.01324 ci=[-Inf …]` | `error: alpha must be a scalar strictly between 0 and 1` → **PASS** |
| 2 | `ttest-abnormal-7` | `alpha = 1.1` | 同上 | 静默接受，`h=1 p=0.01324 ci=[3.09463 …]` | 同上 → **PASS** |
| 3 | `vartest-abnormal-7` | `alpha = 1.1` | `stats:vartest:BadAlpha` — ALPHA 必须为介于 0 和 1 之间的标量。 | 静默接受，`h=1 p=0.08086 ci=[3.28197 …]` | `error: alpha must be a scalar strictly between 0 and 1` → **PASS** |
| 4 | `fmincon-abnormal-6` | `x0 = []` | `optimlib:fmincon:EmptyX` — 初始点必须非空。 | 静默接受，`x` 为 `0×1` 空解、`fval=0` | `error: initial point x0 must not be empty` → **PASS** |
| 5 | `lsqlin-abnormal-6` | `C=[]; d=[]` | `optimlib:lsqlin:FirstTwoArgsEmpty` — LSQLIN 的前两个参数不能为空矩阵。 | 静默接受，`x` 为 `0×1`、`resnorm=0` | `error: the first two arguments must not be empty` → **PASS** |
| 6 | `particleswarm-abnormal-7` | `nvars = 0` | `MATLAB:particleswarm:expectedPositive` — nvars 应为正值。 | 静默接受，`x` 为 `0×1`、`fval=0` | `error: nvars must be a positive integer scalar` → **PASS**（无 MATLAB 对照，见 §2.1） |
| 7 | `patternsearch-abnormal-7` | `x0 = []` | `globaloptim:patternsearch:initialPoint` — You must provide an initial point. | 静默接受，`x` 为 `0×1`、`fval=0` | `error: you must provide an initial point` → **PASS**（无 MATLAB 对照，见 §2.1） |
| 8 | `minreal-abnormal-6` | `tol = -1` | `Control:transformation:minreal3` — "minreal" 命令的第二个输入参数必须为实数值。 | 静默接受（负容差被忽略，`MINREAL` 实际退化为不动），`h1=0.5 h2=0.66667` | `error: tol must be a real nonnegative scalar` → **PASS** |
| 9 | `regionprops-abnormal-6` | `props = 'BadProp'` | `MATLAB:regionprops:unrecognizedStringChoice` — 第 1 个输入 PROPERTIES，应与以下值之一匹配：'LabelName','Area',…（33 个） | 静默接受，忽略非法属性名返回 `y=2` | `error: properties must match one of the documented property names` → **PASS** |
| 10 | `tf2zp-abnormal-6` | `den = [0 1]`（分母首项 0） | `Controllib:general:DenomZeroLeadCoef` — 分母必须有非零首项系数。 | 静默接受，`z` 空、`p` 空、`k=1` | `error: the denominator must have a nonzero leading coefficient` → **PASS** |

### 2.1 两条 PASS 的"没有 MATLAB 对照"必须标出来

- `particleswarm` / `patternsearch` 在 `tests/toolbox_cases/optimization.json` 里是 **`matlab:false`**，它们的 abnormal 用例在官方对拍里**没有 MATLAB 侧**，runner 判 PASS 的依据只是"TL 按预期报错"。
- 它们之所以算 A 类，是 app-ide 额外实跑 MATLAB 拿到的证据（`MATLAB:particleswarm:expectedPositive` / `globaloptim:patternsearch:initialPoint`）。**我没有改 harness**（改 `matlab:false` 属度量/排期决定，不在本任务范围）。
- 换句话说：这两条的"正确性"目前靠人工取证支撑，不靠自动对拍。若要长期守住，需要把这两个函数的 `matlab` 打开——建议进 WARN-31 之后的度量任务。

### 2.2 修法要点（为什么这样写）

| 用例 | 位置 | 修法 | 为什么不用别的写法 |
|---|---|---|---|
| `ttest` / `vartest` | 函数体首行 | `if numel(alpha) ~= 1 \|\| ~(alpha > 0) \|\| ~(alpha < 1)` → `error('fn:BadAlpha', …)` | `~(...)` 形式同时挡住 `NaN`；只查 alpha，**不查 V**（R2026a 接受 `V=0`，见 §6 C 类） |
| `fmincon` / `patternsearch` | `n = numel(x0)` 之前 | `isempty(x0)` → error | 放在 `numel/lb/ub` 展开之前，避免空解一路算到 `fval=0` 再"成功返回" |
| `lsqlin` | `n = size(C,2)` 之前 | `isempty(C) \|\| isempty(d)` → error | 只需查前两参；`A/Aeq/lb/ub` 为空是合法缺省 |
| `particleswarm` | `lo = -10*ones(nvars,1)` 之前 | `numel(nvars) ~= 1 \|\| ~(nvars > 0)` → error | 同时挡非标量与负值；不用 `floor/round`（避免依赖未验证的内置函数） |
| `minreal` | 属性读取之前 | `numel(tol) ~= 1 \|\| ~(tol >= 0)` → error | `~(tol>=0)` 同时挡负值与 `NaN` |
| `tf2zp` | 首项剥离之前 | `if numel(den) > 0 && den(1) == 0` → error（实际写成嵌套 if，见下） | **只查 `den`**：`num` 前导零是合法的（严格真分式），`den` 前导零非法。**`numel(den) > 0` 是必要条件**——`tf2zp([],[])` 在 R2026a 下是**接受**的（`z 0×0 / p 0×1 / k 0×1`），加无条件 `den(1)==0` 会把一条"双方接受"的用例（`tf2zp-abnormal-7`）错改成 TL 拒绝 |
| `regionprops` | 分类前 | 白名单（见 §2.3） | 见下 |

### 2.3 `regionprops` 白名单为什么用"MATLAB 的 33 个名字"而不是"本实现支持的 8 个"

本实现只实现了 8 个属性，但 R2026a 合法属性有 33 个。若按"本实现支持的 8 个"做白名单，`regionprops(L,'Eccentricity')` 这类**MATLAB 合法**的调用会从"返回占位结构"变成"报错"，等于把一个 shape 级差异升级成 error 级差异——方向反了。

因此白名单直接取 app-ide 抓到的 R2026a 报错原文里的 33 个名字（`target/tmp-evidence-19/raw_gbk.txt` 第 20 行逐字），加 `basic` / `all`，**大小写不敏感**（`lower()` + `contains()`，两者已在 `598A62A1` 上实测可用）：

```
|labelname|area|centroid|boundingbox|subarrayidx|majoraxislength|minoraxislength|
eccentricity|orientation|convexhull|conveximage|convexarea|circularity|image|
filledimage|filledarea|eulernumber|extrema|equivdiameter|solidity|extent|
pixelidxlist|pixellist|perimeter|perimeterold|maxferetproperties|
minferetproperties|boundarycoordinates|pixelvalues|weightedcentroid|
meanintensity|minintensity|maxintensity|basic|all|
```

只有**不在这 33+2 个名字里**才报错；合法但未实现的属性名仍旧走原来的"超集结构"路径（文档已声明的偏差），行为不变。

---

## 3. 五条零参调用（`isenum`/`isjava`/`iscom`/`isinterface`/`istabular`）

| 调用 | MATLAB R2026a | TL 修前 | TL 修后 |
|---|---|---|---|
| `isenum()` / `isjava()` / `iscom()` / `isinterface()` / `istabular()` | `MATLAB:minrhs`「输入参数的数目不足。」 | `ACCEPTED -> 0`（假通过） | `REJECTED -> not enough input arguments` |
| `isenum(42)` / `isjava(42)` / `istabular(42)` | 接受 → `false` | `0` | `0`（1 参行为不变） |

- 修法：`arguments` 块 + 手写 `if nargin < 1; error('<fn>:minrhs','not enough input arguments'); end`。
- **重要**：只加 `arguments` 块**不管用**（实测仍 30P/5W）→ 缺参不被 `arguments` 拦截，这是内核缺陷 K44 的表征，不是 `arguments` 用错。
- 复跑（`598A62A1`）：**35 passed / 0 failed / 0 warn / 0 timeout / 0 crash**；逐函数 elapsed 853–973 ms（trace `run-trace-20261207-035311`）。
- 同组数字（`ac7ff940`，03:29）：30P/5W → 35P/0W；三版对照日志 `target/tmp-classify/probe_v19a{, _2, _3}.log`。

---

## 4. `freqs-abnormal-7`

随 26FAIL 的 `freqs` 标量 N 分支修复一并解决（本报告未复跑，依据 `docs/review/2026-12-07-l7-fix-26fail-toolbox-lead.md` §3，该次复跑 35 例中 `freqs` 2 条 FAIL 转 PASS）。

---

## 5. C 类 3 条处置

| 用例 | 取证结论 | 本轮处置 | 理由 |
|---|---|---|---|
| `anova1-abnormal-6`（单组 `anova1([1 2 3 4])`） | MATLAB 接受 → `p=NaN`；TL 接受 → `p=0` | **不动** | 双方都接受，不是"缺校验"。数值差异（`NaN` vs `0`）属**数值口径**差异，需单独登记，不能用 `error` 掩盖 |
| `kruskalwallis-abnormal-6`（同上） | MATLAB 接受 → `p=1`；TL 接受 → `p=0.39163` | **不动** | 同上 |
| `kaiserord-abnormal-7`（`dev=[-0.1 0.1]`） | MATLAB 拒绝（`signal:kaiserord:InvalidRange`）；TL 侧两处证据不一致：app-ide 实跑报内核 K2 `Slicing only supported on tensors`（**没走到校验**），本组全量快照记的是"接受越界输入、算出了结果"（见 §6.3 注） | **按 `dev` 非负补校验**（`if ~(dev(kd) > 0) → error('kaiserord:dev','band deviations must be positive')`，逐元素 for 循环，不用 `any()`/logical 归约） | 无论哪个表现是"当前真相"，都不是在按 `dev` 合法范围校验。若不补：**K2 修好后会变成静默接受负 dev**（`A = -20*log10(min(dev))` 走复数/NaN），自动转 A 类。现在校验在 `f(:)'` 之前执行，与 K2 是否修好无关 |

`kaiserord-abnormal-7` 修后：TL `error: band deviations must be positive`，MATLAB 同样报错 → **PASS**（trace `035101`）。

---

## 6. 复跑证据

### 6.1 汇总（72 例，`598A62A1`；稳定快照 `target/tmp-classify/v19-final/report.md`）

本轮同一命令跑了两次（`run-trace-20261207-035101` 与 `035427`），**两次逐例判定完全一致**（44/5/11/12），下表 elapsed 取后者；报告文件按 `docs/testing/toolbox-report.md` 的每次覆盖特性，另存了一份稳定快照 `target/tmp-classify/v19-final/report.md`。

| 函数 | 用例 | PASS | FAIL | WARN | SKIP | TL exit | elapsed |
|---|---:|---:|---:|---:|---:|---:|---:|
| minreal | 7 | **7** | 0 | 0 | 0 | 0 | 2,460 ms |
| tf2zp | 7 | 1 | 3 | 3 | 0 | 0 | 1,794 ms |
| regionprops | 7 | **7** | 0 | 0 | 0 | 0 | 2,165 ms |
| fmincon | 7 | 5 | 1 | 1 | 0 | 0 | 18,945 ms |
| lsqlin | 7 | 5 | 1 | 1 | 0 | 0 | 3,375 ms |
| particleswarm | 8 | 2 | 0 | 0 | 6 | 0 | 21,921 ms |
| patternsearch | 8 | 2 | 0 | 0 | 6 | 0 | 3,642 ms |
| kaiserord | 7 | **2** | 0 | 5 | 0 | 0 | 1,977 ms |
| ttest | 7 | **7** | 0 | 0 | 0 | 0 | 1,869 ms |
| vartest | 7 | **6** | 0 | 1 | 0 | 0 | 2,389 ms |
| **合计** | **72** | **44** | **5** | **11** | **12** | **全部 exit 0**，0 timeout / 0 crash | — |

44 + 5 + 11 + 12 = 72。**5 FAIL 与 11 WARN 逐条性质见 §6.2 / §7，没有一条来自本轮改动**：
- 5 FAIL = `tf2zp-normal-1`、`tf2zp-normal-3`、`tf2zp-boundary-5`（极点顺序/病态容差）+ `fmincon-boundary-5` + `lsqlin-boundary-5`，全部是 26FAIL 已定案的 B 类既有 FAIL。
- 11 WARN = `tf2zp` 3（`normal-2`/`boundary-4` 空零点 `0×0` vs `0×1` 形状退化、`abnormal-7` 空输入双方都接受）+ `kaiserord` 5（用例把 `f=1` 当合法带边，MATLAB 报 `InvalidRange`）+ `fmincon-abnormal-7` / `lsqlin-abnormal-7`（`lb>ub` 双方都接受）+ `vartest-abnormal-6`（`V=0` 双方都接受）。
- 12 SKIP = `particleswarm`/`patternsearch` 各 6 条正常/临界用例（函数级 `matlab:false`）。

### 6.2 与旧快照的对照：5 条 FAIL **不是本轮回归**

同一批用例在**修前的 `ac7ff940` 快照**（26FAIL 修复后、本次 10 条校验之前）里就是 FAIL，且差值逐位相同：

| 用例 | 旧快照判定与差值 | 本轮（`598A62A1`） | 性质 |
|---|---|---|---|
| `tf2zp-normal-1` | FAIL `p: abs=1.000e+0 rel=5.000e-1` | 同 | 极点**顺序**（TL 升序 / MATLAB 降序）——B 类既有，不属本任务 |
| `tf2zp-normal-3` | FAIL `p: abs=2.000e+0 rel=6.667e-1` | 同 | 同上 |
| `tf2zp-boundary-5` | FAIL `p: abs=6.578e-6 rel=6.578e-6` | 同 | 病态重极点容差——B 类既有 |
| `fmincon-boundary-5` | FAIL `x: abs=9.183e-4 rel=9.183e-4` | 同 | 以 MATLAB 未收敛值为真值——B 类既有 |
| `lsqlin-boundary-5` | FAIL `x: abs=1.750e+0 rel=5.000e-1` | 同 | 秩亏问题——B 类既有 |

证据：`target/tmp-classify/after1/results.json`、`after2/results.json`（`ac7ff940`）。**本轮的 10 处改动全部只在非法输入路径上生效（`error(...)` 分支），正常/临界路径一行未动**——这一点由 `minreal`/`regionprops`/`ttest`/`vartest` 的正常+临界用例 100% 保持 PASS 反证。

### 6.3 修前 → 修后的逐条迁移（10 条 A 类 + `kaiserord`）

| 用例 | 修前（`ac7ff940`） | 修后（`598A62A1`） |
|---|---|---|
| `ttest-abnormal-6/7` | WARN（TL 接受越界输入） | PASS（双方报错） |
| `vartest-abnormal-7` | WARN | PASS |
| `fmincon-abnormal-6` | WARN | PASS |
| `lsqlin-abnormal-6` | WARN | PASS |
| `particleswarm-abnormal-7` | WARN（TL 接受） | PASS（TL 报错，无 MATLAB 对照） |
| `patternsearch-abnormal-7` | WARN（TL 接受） | PASS（同上） |
| `minreal-abnormal-6` | WARN | PASS |
| `regionprops-abnormal-6` | WARN | PASS |
| `tf2zp-abnormal-6` | WARN | PASS |
| `kaiserord-abnormal-7` | WARN（detail：TL 接受越界输入；注见下） | PASS（TL 按 `dev` 非负拒绝） |

> **注（证据不一致，如实登记）**：`kaiserord-abnormal-7` 的"修前 TL 行为"两处证据不同——本组 2,129 例全量快照 `target/tmp-classify/after/chunk-signal--convn.json` 记的是 `verdict=WARN`、detail「TensorLab 接受了越界输入（未报错）」，即**算出了结果**；app-ide 用冻结副本 `ac7ff940` 单独实跑时 TL 报的是内核 K2 的 `Slicing only supported on tensors`。两者都说明**没有任何一方是真的在按 `dev` 合法范围做校验**，具体走哪条路径取决于运行上下文/二进制版本，本轮未追。新增的 `dev > 0` 校验放在 `f(:)'`/`dev(:)'` 之前，与走不走 K2 无关，因此这两种表现都被覆盖。

---

## 7. 顺带发现（**未处理**，交 Leader 路由）

1. **`kaiserord` 的 5 条 normal/boundary 用例本身设计错了**：`kaiserord-normal-1/2/3`、`boundary-4/5` 在 MATLAB 下**全部报错**（`signal:kaiserord:InvalidRange`，F 打到 Nyquist `Fs/2=1`；`normal-2` 另报 `InvalidDimensionsLengthF`），TL 反而算出了结果 → 5 条 WARN。这不是 TL 缺陷（TL 的宽松本身可讨论），是**用例把 f=1 当成合法带边**。建议并入 WARN-31 的"用例本身错"清单。
2. **`vartest-abnormal-6`（`V=0`）无区分力**：双方都接受，TL `ci=[0.8974 …]` vs MATLAB `p=0, ci=[0.897401 …]` → WARN。按 Leader 03:41 定论属 C，建议改用例（如改成 `V=-1`，R2026a 对该输入的行为需再取证）。
3. **`fmincon-abnormal-7` / `lsqlin-abnormal-7`（lb > ub）双方都接受**（MATLAB 警告后返回点，TL 项目到边界）→ WARN。属"越界输入被接受"，与 §2 的 10 条不同性质（MATLAB 不拒绝），暂不动。
4. **`regionprops-abnormal-7`（`regionprops([],'Area')`）** TL 报的是内核文案 `if condition: expected scalar logical or numeric value, got logical array with 0 elements`，MATLAB 报 `MATLAB:badsubscript`——双方都拒绝（PASS），但 TL 这条报错来自内核的 `if` 条件求值，不是本函数的 `n = max([])`。属内核侧小缺口，登记备查。
5. **二进制在任务进行中被重建**（03:47:40，SHA 由 `AC7FF940` 变 `598A62A1`）。本轮所有结论仍成立（修后判定都在新二进制上复验过），但**跨二进制混读有风险**：若后续有人拿 26FAIL 报告的数字与本报告对比，会看到"同一用例差值不同"。全量冻结重跑那次务必重新 copy 副本并统一口径。

---

## 8. 改动清单（10 个文件，SHA-256）

| 文件 | SHA-256 | 大小 |
|---|---|---:|
| `toolbox/stats/ttest.m` | `5B80285FCA6F44DBDE73F442CAC1BA72235CF8F5DDF6049F48658A335F665BC0` | 1,045 B |
| `toolbox/stats/vartest.m` | `B7EFE85AB9855FCBE5E4BF748169452746A389E192BE0242DE8F0B7BF906C482` | 1,164 B |
| `toolbox/optim_fmincon/fmincon.m` | `9DB228F5EDBABBA32B3BC0D1C3C3619CC958277400CCCDD6F66BACBDD9A65185` | 7,700 B |
| `toolbox/optim_lsqlin/lsqlin.m` | `6D39AAD1486E8557019347F0A5D3830AE62FB3D3C8ABE8C8020FB269A7EF79F5` | 4,577 B |
| `toolbox/optim_batch/particleswarm.m` | `65AD51658659DF8EE86A4AAF6A002048C9A210DB0A8F22C6DD6B3934DBE9ADB9` | 2,433 B |
| `toolbox/optim_batch/patternsearch.m` | `EE400A551D4C5D85A62416D1D897803D876A7B9C927A08573EDE9DDBA1DA7268` | 3,099 B |
| `toolbox/control/minreal.m` | `6D5E3A05A7780827CD39A46E3A3BC87B141A09B03D6532E5B1DAF8FEC88DF81F` | 1,617 B |
| `toolbox/control/tf2zp.m` | `2147EA3CD93B2C03D5F1B58ED995171243F14BA4436166910D2E834F426426D6` | 1,234 B |
| `toolbox/image/regionprops.m` | `1081F6D57EE01EE5119328680096479A5D3157141D323FF03E36FC9C7ECAACE6` | 6,127 B |
| `toolbox/signal/kaiserord.m` | `4F938FECEA2C119C2F09BBB8F2836DCF63351518001EE34E3FE77FBF106A2979` | 2,221 B |

（另有 §3 的 5 个 `is*` 文件，SHA 见 `docs/review/2026-12-07-arity-probe-evidence-toolbox.md` 与本组 03:29 记录。）

**错误消息规范**：一律 `error('fn:reason', 'msg')`，`msg` 全小写、无句号（如 `'initial point x0 must not be empty'`），与 `docs/gaps.md` 约定一致。

---

## 9. 未做（明确交出去）

| 项 | 归属 |
|---|---|
| 26FAIL §5 的 10 条 B 类用例错（含 `tf2zp` 极点顺序 3 条 FAIL） | `TL-L7-FIX-WARN-31` |
| shape 10 条（`tf2zp`/`ss2zp` 空数组 `0×0`→`0×1`、`normfit` 行列 `,`→`;`） | `TL-L7-FIX-WARN-31`（app-ide 已出表 `docs/review/2026-12-07-warn-shape-10-evidence-app-ide.md`） |
| `ss2zp` 缺可选参数 `iu`、`zp2ss` k=0、`normfit-abnormal-6` alpha=0 数值口径 | 后续批次（三条 B 类/数值口径，Leader 已明确不在本轮） |
| `anova1`/`kruskalwallis` 单组 `p=NaN` vs `0` | 数值口径，需单独登记（非 `error` 可解） |
| K1 更正 + K44 新增 | `TL-FIX-ARITY-K44`（numeric-core-lead） |
| `particleswarm`/`patternsearch` 的 `matlab:false` → 是否打开 | 度量/排期决定 |

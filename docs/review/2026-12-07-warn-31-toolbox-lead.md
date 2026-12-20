# TL-L7-FIX-WARN-31 — A 类 10 条 shape 修复 + B 类用例纠正

> 任务：`TL-L7-FIX-WARN-31`（A 类 3 处 shape 缺陷修 `.m`；B 类 21 条"用例本身错"改用例参数）
> 被测二进制：`target\artifacts\tensorlab-598a62a1-20261207-034740.exe`
> sha256 = `598A62A1DC9F92EEB951013206DF711993DE36E960D4EE8108C68A82EF921B0E`，mtime = 2026-12-07 03:47:40
> 二进制口径：**本次判定基于 `598A62A1`**。按 Leader 03:57 裁决，若期间 numeric 产出新的最终 exe，A 类 10 条须在最终 exe 上抽验，结论以最终 exe 为准 —— 本报告交付时尚未见到更新的 exe，**该抽验仍欠**。
> 对拍器：`tests/toolbox_compare.mjs`（本轮未改动），`--tensorlab` 指向上述冻结副本；`--timeout 90`。
> **exe 来源与稳定性**：按 `docs/testing/artifact-freeze.md` 三步固化 —— ①`target\artifacts\` 查重无同 `<sha8>-<stamp>` 副本；②源 `target\debug\tensorlab.exe` 源 mtime 两次采样（跨 ≥10 s）均为 03:47:40 且独占打开成功，判定未在写入；③算 sha 后复制为上述副本（复制后副本内容 sha 与源一致）。
> **跑前/跑中各轮均使用该副本**（副本只读使用，不会被 cargo 重建），每轮开跑前复核副本 sha256 仍为 `598A62A1…1B0E`；除 §3.3 新增 `d2c.m`/`d2d.m` 方法名校验那一轮（`run-trace-20261207-040721`）外，其余各轮 `.m` 与用例 json 在跑前跑后均未变动。
> **与修前快照的对照口径**：修前基线（`target/tmp-classify/w31/report-before.md`、`report-b-before.md`）与修后各轮**同在这一个副本上跑**，属同一二进制的前后对照；与 `ac7ff940` 冻结快照的差值逐位相同属"跨二进制、同口径复跑"，本报告不把它当同一二进制的 before/after。
> MATLAB：`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -batch`（R2026a）。
> 结果：**A 类 10 条 WARN → PASS，B 类 16/21 条 WARN → PASS，5 条 kaiserord 未落地（见 §4）**；FAIL 数量未变（4 条，全部为已裁定的极点顺序问题）。

---

## 1. 总览

| 集合 | 修前（同 exe） | 修后（同 exe） | 说明 |
|---|---|---|---|
| A 类 3 函数（normfit/ss2zp/tf2zp，21 例） | 3 PASS / 4 FAIL / **14 WARN** | 13 PASS / 4 FAIL / **4 WARN** | 10 条 shape WARN 全部转 PASS，原有 3 条 PASS 一条未掉 |
| B 类 6 函数（42 例，修前） | 14 PASS / 0 FAIL / **28 WARN** | — | 28 条 WARN 中属于本批 WARN-31 的是 21 条，另 7 条为更早的既有 WARN |
| 9 函数合并终态（63 例） | — | **46 PASS / 4 FAIL / 13 WARN / 0 TIMEOUT / 0 CRASH** | 13 WARN = kaiserord 5（未落地）+ 既存 8（见 §6） |

9 函数合并终态的 13 条 WARN 构成：`kaiserord-normal-1/2/3`、`kaiserord-boundary-4/5`（本批未落地，§4）；`ss2zp-abnormal-7`、`tf2zp-abnormal-7`、`normfit-abnormal-6`、`normfit-abnormal-7`、`freqs-abnormal-6`、`mle-abnormal-7`、`optimget-abnormal-6`、`optimget-abnormal-7`（**不属于 WARN-31 的 31 条**，见 §6）。

---

## 2. A 类：10 条 shape WARN 修复（3 处 `.m`，10 条全部转 PASS，无掉队）

### 2.1 修法

| 文件 | 位置 | 改前 | 改后 | 依据（MATLAB R2026a 实测） |
|---|---|---|---|---|
| `toolbox/stats/normfit.m` | L17、L20 | `muci = [a, b]`、`sigmaci = [c, d]`（1×2 行） | `[a; b]`、`[c; d]`（2×1 列） | `normfit` 返回的 `muci`/`sigmaci` 是 **2×1 列**，不是行 |
| `toolbox/control/tf2zp.m` | 空零点分支 | `z = []`（0×0） | `numel(num)==1` → `zeros(0,1)`；`numel(num)==0` → `zeros(0,0)` | `tf2zp([1],[1 2 1])` → z **0×1**；`tf2zp([],[])` → z **0×0**（MATLAB 自身两种情况不一致） |
| `toolbox/control/ss2zp.m` | — | 无需改 | 经 `ss2tf` → `tf2zp`，随 `tf2zp` 修复自动对齐 | 3 条 ss2zp WARN 与 tf2zp 同源 |

### 2.2 前后逐例（同 exe `598A62A1`）

| 用例 | 修前 | 修后 | 修后度量 |
|---|---|---|---|
| `ss2zp-normal-1` | WARN（shape） | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ss2zp-normal-2` | WARN（shape） | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `ss2zp-boundary-4` | WARN（shape） | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tf2zp-normal-2` | WARN（shape） | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `tf2zp-boundary-4` | WARN（shape） | **PASS** | max_abs=0.000e+0 max_rel=0.000e+0 |
| `normfit-normal-1` | WARN（shape） | **PASS** | abs=1.776e-15 rel=3.579e-16 |
| `normfit-normal-2` | WARN（shape） | **PASS** | abs=3.109e-15 rel=6.934e-16 |
| `normfit-normal-3` | WARN（shape） | **PASS** | abs=4.885e-15 rel=1.365e-15 |
| `normfit-boundary-4` | WARN（shape） | **PASS** | abs=1.839e-13 rel=2.023e-14 |
| `normfit-boundary-5` | WARN（shape） | **PASS** | abs=3.553e-15 rel=1.558e-15 |

### 2.3 同函数全用例"修前 PASS a / 修后 PASS b，新增失败 n"

Leader 要求的自查（`--only-fn normfit,ss2zp,tf2zp`，修前修后各一次、**同一 exe**）：

| 函数 | 用例数 | 修前 PASS | 修后 PASS | 新增失败 |
|---|---|---|---|---|
| `normfit` | 7 | 0 | **5** | 0（`abnormal-6/7` 仍 WARN，性质未变） |
| `ss2zp` | 7 | 2（`boundary-5`、`abnormal-6`） | **5** | 0（`normal-3` 仍 FAIL、`abnormal-7` 仍 WARN） |
| `tf2zp` | 7 | 1（`abnormal-6`） | **3** | 0（`normal-1/3`、`boundary-5` 仍 FAIL、`abnormal-7` 仍 WARN） |
| 合计 | 21 | 3 | **13** | **0** |

**没有一条既有 PASS 掉队，也没有新增失败**，因此不需要"停下上报"的分支。

### 2.4 未顺手改的部分（遵守红线）

- `tf2zp`/`ss2zp` 的**极点排序保持原样**：`tf2zp-normal-1`（`p abs=1.000e+0 rel=5.000e-1`）、`tf2zp-normal-3`（`abs=2.000e+0 rel=6.667e-1`）、`tf2zp-boundary-5`（`abs=6.578e-6`）、`ss2zp-normal-3`（`abs=1.000e+0 rel=5.000e-1`）**仍为 4 条 FAIL**，与修前逐位一致（非回归）。要动须 Leader 单开任务。
- `normfit-abnormal-6`（alpha=0）、`normfit-abnormal-7`（alpha=1.1）未碰：实测 R2026a 对 `alpha=1.1` **也接受**（双方都接受 → WARN），属数值/口径问题，不是 shape。
- `tf2zp([],[])` 的 p/k 仍 0×0（MATLAB 为 0×1）：属 `tf2zp-abnormal-7`（不在 31 条内），本轮不动，避免扩大改动面。

---

## 3. B 类：16 条"用例本身错"已改用例并转 PASS

### 3.1 先说清"21 条"到底是哪 21 条

从 `KNOWN → WARN` 转移矩阵（`target/tmp-classify/list_trans.mjs`）取的精确 id：

`d2c-normal-1/2/3、d2c-boundary-4/5`（5）；`d2d-normal-1/2/3、d2d-boundary-4/5`（5）；`mle-normal-3、mle-boundary-5`（2）；`freqs-normal-2、freqs-boundary-4`（2）；`kaiserord-normal-1/2/3、kaiserord-boundary-4/5`（5）；`optimget-normal-3、optimget-boundary-4`（2）= **21** ✓（与 §11 报告的 5/5/5/2/2/2 完全一致）。

**注意分母**：这 6 个函数当前共 28 条 WARN，但只有上列 21 条属于 WARN-31；其余 7 条（`freqs-abnormal-6`、`mle-abnormal-7`、`optimget-boundary-5`、`optimget-abnormal-6`、`optimget-abnormal-7` 以及因用例改写才出现在本轮视图里的 `mle-normal-2`/`mle-boundary-4`）是更早批次就存在的 WARN，**不计入 31 条分母**。

### 3.2 逐条：MATLAB 拒绝原文 → 修正参数 → 重跑结果

#### d2c（5 条，`Control:transformation:d2c12`）

MATLAB 原文：`"d2c" 命令的第二个输入参数必须为字符向量或选项集。有关详细信息，请键入 "help d2cOptions"。`
根因：用例按 TensorLab 遗留签名 `d2c(sys,Ts)` 传采样周期；**R2026a 的签名是 `d2c(sys)` / `d2c(sys,method)`，Ts 从模型属性读**。

| 用例 | 修正后参数 | 重跑结果 |
|---|---|---|
| `d2c-normal-1` | `d2c(sysd,'tustin')` | **PASS**（0 误差） |
| `d2c-normal-2` | `d2c(c2d(tf([2],[1 3 2]),0.05),'tustin')` | **PASS**（0 误差） |
| `d2c-normal-3` | `d2c(c2d(tf([1 1],[1 2 3]),0.2),'tustin')` | **PASS**（0 误差） |
| `d2c-boundary-4` | `d2c(c2d(sys,0.001),'tustin')` | **PASS**（0 误差） |
| `d2c-boundary-5` | `d2c(c2d(sys,1),'tustin')` | **PASS**（0 误差） |

方法一律显式写 `'tustin'`：**本实现只做双线性映射，`'zoh'` 未实现**（MATLAB 默认是 `'zoh'`）。若不显式指定，两侧算的是不同变换，会把"函数缺能力"伪装成数值差。

#### d2d（5 条，`Control:transformation:d2d10`）

MATLAB 原文：`The third input argument of the "d2d" command must be a character vector or an option set. Type "help d2dOptions" for more details.`
根因：用例写成 `d2d(sysd,0.1,0.2)`（旧 Ts + 新 Ts），而 **R2026a 是 `d2d(sys,TSNEW,method)`**，第三个参数必须是方法/选项集。

| 用例 | 修正后参数 | 重跑结果 |
|---|---|---|
| `d2d-normal-1` | `d2d(sysd,0.2,'tustin')` | **PASS**（0 误差） |
| `d2d-normal-2` | `d2d(sysd,0.15,'tustin')` | **PASS**（0 误差） |
| `d2d-normal-3` | `d2d(c2d(tf([1 1],[1 2 3]),0.2),0.1,'tustin')` | **PASS**（0 误差） |
| `d2d-boundary-4` | `d2d(sysd,0.1,'tustin')` | **PASS**（0 误差） |
| `d2d-boundary-5` | `d2d(sysd,1,'tustin')` | **PASS**（0 误差） |

#### mle（2 条，`stats:internal:parseArgs:WrongNumberArgs`）

MATLAB 原文：`参数的数目不正确。`
根因：用例用位置参数 `mle(x,'normal')`；**R2026a 只接受 name-value `mle(x,'Distribution',dist)`**。

| 用例 | 修正后参数 | 重跑结果 |
|---|---|---|
| `mle-normal-3` | `mle([1 2 4 8],'Distribution','exponential')` | **PASS**（0 误差） |
| `mle-boundary-5` | `mle([0 1 2 3 4],'Distribution','poisson')` | **PASS**（0 误差） |

#### freqs（2 条，`MATLAB:freqs:expectedPositive`）

MATLAB 原文：`N 应为正值。`
根因：`freqs(b,a,0)` 里的标量第二参数被解释为**点数 N**（不是频率 0），N=0 非法。

| 用例 | 修正后参数 | 重跑结果 |
|---|---|---|
| `freqs-normal-2` | `h=freqs(b,a,5);` | **PASS**（abs≤8.1e-16） |
| `freqs-boundary-4` | `h=freqs(b,a,1);` | **PASS**（N=1，MATLAB 取 `logspace(-2,1,1)`=10 rad/s 单点，与本实现一致） |

#### optimget（2 条，`MATLAB:optimget:InvalidPropName`）

MATLAB 原文：`选项名称 'Missing' 无法识别。有关可能值，请参阅 OPTIMSET。`
根因：用例把一个**不存在的选项名** `'Missing'` 当合法属性名用。补充实测：R2026a 的 `optimget` 对**不存在的字段直接报错**（`MATLAB:nonExistentField`），**不会**回退到默认值（`optimget(struct(),'MaxFunEvals',0)` 报错）；默认值只在"名字合法但当前为空"时生效。

| 用例 | 修正后参数 | 重跑结果 |
|---|---|---|
| `optimget-normal-3` | `v=optimget(opts,'MaxIter',42);`（字段存在 → 返回 100，默认值被忽略） | **PASS**（0 误差） |
| `optimget-boundary-4` | `v=optimget(opts,'TolX',0);`（返回 1e-6） | **PASS**（0 误差） |

### 3.3 函数侧改动（B 类原定"只改用例"，实际触发 4 个 `.m`）

按 Leader 定下的验收第 2 条——"若改正后仍 FAIL，说明函数有真缺陷，归入上一类重新审视"——改用例后暴露的是**签名不符合 R2026a**，因此必须动函数：

| 文件 | 改动 | 性质 |
|---|---|---|
| `toolbox/control/d2c.m` | 支持 `d2c(sys)` / `d2c(sys,method)`，**Ts 缺省时从 `sys.Ts` 读取**；保留显式 Ts 遗留形态；新增方法名校验（非 `'tustin'` 报 `supported methods: tustin`） | 对齐 R2026a 签名 |
| `toolbox/control/d2d.m` | 支持 `d2d(sys,TSNEW)` / `d2d(sys,TSNEW,method)`（旧 Ts 从模型读），保留 `d2d(sys,TSOLD,TSNEW[,method])` | 同上 |
| `toolbox/stats_extra/mle/mle.m` | 支持 `mle(x,'Distribution',dist)`；保留位置参数形态（R2026a 不接受，但不出错即可兼容旧用例） | 同上 |
| `toolbox/control/ss2zp.m` | 未改（经 `ss2zp.m` → `tf2zp` 继承修复） | — |

**方法名校验的副作用（正效应）**：加校验后 `d2c-abnormal-7`（`d2c(sysd,'bad')`）从"TL 静默接受"恢复为"TL 报错"，重新回到 PASS——即修签名时**没有**把异常用例的防线放松。`d2d-abnormal-7` 同理。

### 3.4 声明：两处超出 21 条的同根因顺带修正

- `mle-normal-2`（`mle(x,'normal')` → `mle(x,'Distribution','normal')`）
- `mle-boundary-4`（`mle([1 2],'normal')` → `mle([1 2],'Distribution','normal')`）
- 另：`optimget-boundary-5`（`optimget(struct(),'Missing',[])` → `optimget(opts,'TolX',[])`）

三条**都不在 31 条分母内**（它们本来就是 WARN，不是 KNOWN→WARN），同根因一并修掉；分母仍为 31，未扩范围。
`mle-abnormal-7`（`mle([],'normal')`）与 `optimget-abnormal-6/7`、`freqs-abnormal-6` **未动**——它们是 abnormal 用例，性质是"TL 校验缺失"，属 L7 健壮性缺口，不属本批"用例喂错输入"。

---

## 4. B 类未落地 5 条：kaiserord（**准确说：不是"改个参数"就能修**）

MATLAB 拒绝原文（R2026a）：
- `signal:kaiserord:InvalidRange` — `频带边缘频率必须介于 0 和采样频率 Fs 的一半之间。`
- `signal:kaiserord:InvalidDimensionsLengthF` — **`F 的长度必须为 2*length(A)-2。`**

关键发现（本轮探针，`target/tmp-classify/w31/ml_b31b.log`）：

| 调用 | MATLAB 结果 |
|---|---|
| `kaiserord([0 0.4],[1 0],[0.01 0.001],2)` | OK → `n=19` |
| `kaiserord([0.2 0.4],[1 0],[0.01 0.001],2)` | OK → `n=37` |
| `kaiserord([0 0.4 0.5 0.9],[1 0 1],[0.01 0.001 0.01],2)` | OK → `n=20` |
| `kaiserord([0 0.4 0.5],[1 0],...)` | **ERR** `InvalidDimensionsLengthF` |
| `kaiserord([0 0.4 0.5 0.9],[1 0 1 0],...)` | **ERR** `InvalidDimensionsLengthF` |
| `kaiserord([0 0.4],[1 0],0.01,2)`（dev 标量） | **ERR** `InvalidDimensionsADEV`（A 与 DEV 长度必须相同） |

**结论**：R2026a 的频带边约定是 `numel(F) == 2*numel(A)-2`（首尾边界隐含），而 `toolbox/signal/kaiserord.m` 实现的是 `numel(F) == 2*numel(A)`，并且 `dw` 取 `f(2k+1)-f(2k)`。这不是"用例参数写错"，而是**实现的频带约定与 R2026a 不同**：改用例必须同时重写分带 → `dw` → `n`/`Wn`/`ftype` 的算法，且 `n` 的换算尚未收敛：

- `F=[0 .4]`、dev 比 10（A=20 dB）、fs=2 → `n=19`，反解 `dw ≈ 0.088–0.093`（rad/sample），与 `f(2)-f(1)=0.4` 或 `/fs=0.2` 都不成比例；
- `F=[.2 .4]` 同 dev/fs → `n=37`，反解 `dw ≈ 0.142`。两者比值与带宽比（0.4:0.2）不匹配，说明 R2026a 的 `dw` 不是简单的"相邻边界差"。

按"**规则不明就不动手**"的既定纪律（与 zp2ss 同一处理原则），本轮**不猜公式、不迁就现有用例改函数**：5 条保持 WARN，建议单开任务（先做 n=2..5 的采样反推，规则明确后再改 `.m` 与用例）。

**旁证（避免误判为"改参数即可"）**：即便把 F 改成 R2026a 合法形态（如 `[0 0.4]`），当前实现会直接 `error('kaiserord:bands','f must contain 2*numel(a) band edges')` —— 函数侧会立刻报错，属于"真缺口"而非"用例错"。

---

## 5. 改动清单与 SHA-256

| 文件 | SHA-256 | 体量 |
|---|---|---|
| `toolbox/stats/normfit.m` | `5C63D008BB270FA5A80D356D410BEBB0DE170C92997571E03F2276CD3FBC9AD9` | 961 B / 23 行 |
| `toolbox/control/tf2zp.m` | `F2BE08A2E9C53FCFA8D82BDC15E1AEC2F4325BE99EDA180A0B9B439AA70510CE` | 1,639 B / 54 行 |
| `toolbox/control/ss2zp.m` | `2D54C680152FF375926674D023588A4454407B5CEA82366568F4B131A9DEBCBD`（未改，登记备查） | 335 B / 13 行 |
| `toolbox/control/d2c.m` | `F9F3B2D142ADFC6FE6F704E605116BD1DF5B05B625FE8AE01553323002508FC8` | 1,929 B / 65 行 |
| `toolbox/control/d2d.m` | `1FD015D3EA4DB05D1F0DE372CF416D1CB714BD5185D4BF9C1C4F747C9E6A9043` | 1,460 B / 54 行 |
| `toolbox/stats_extra/mle/mle.m` | `EE3D38A9839DA4AE81C2654B6203925D565C04D640BD25B54B533B47BC183FE0` | 1,397 B / 53 行 |
| `tests/toolbox_cases/control.json` | `DF9C4F32B556628EE55B599EE0184687634730EB89673E938E1EE8203AFB3117` | 19,142 B / 613 行 |
| `tests/toolbox_cases/signal.json` | `36859EC9FED2FF0F9B5C77DCCF2A0978B7113E20B32BAF382339BD5051F1CA23` | 10,408 B / 439 行 |
| `tests/toolbox_cases/stats.json` | `F81A5F2136AFC4C4D9C11447B9F0AEBC5EAA266520D0F0BEF9B2C69CA57C2AF1` | 9,068 B / 339 行 |
| `tests/toolbox_cases/optimization.json` | `EF90E3ED56761999537F71B5CFA99755EB206E255D801C728964349B6D0464CB` | 7,614 B / 200 行 |

未改动：`tests/toolbox_compare.mjs`、CLI、内核、`docs/parity-base-matlab.md`（WARN-31 首次改动用例 json，仅 `normal/boundary` 字符串）。

---

## 6. 口径与"没动的 WARN"说明

本轮 9 函数合并终态 13 条 WARN 里，8 条**不属于** WARN-31 的 31 条分母，逐条性质：

| 用例 | 性质 | 为什么不动 |
|---|---|---|
| `ss2zp-abnormal-7` | TL 报"参数过多"，MATLAB 接受 5 参数 | 参数个数缺陷，归 `TL-FIX-ARITY-K44`（已派 numeric） |
| `tf2zp-abnormal-7` | `tf2zp([],[])`：z 已对齐，p/k 仍 0×0 vs 0×1 | 与 shape 相关但不在 10 条清单内，避免扩大改动面 |
| `normfit-abnormal-6` | `alpha=0` 双方接受，数值口径差异 | Leader 已裁定单独登记，不入 WARN-31 |
| `normfit-abnormal-7` | `alpha=1.1` **双方都接受**（实测 R2026a 不校验） | 同上 |
| `freqs-abnormal-6` | 分母首项 0，双方都接受 | TL 校验缺失，属 L7 健壮性缺口 |
| `mle-abnormal-7` | `mle([])` 位置形态：MATLAB 报 WrongNumberArgs、TL 接受 | 同 `mle` 位置参数问题，abnormal 侧不属本批 |
| `optimget-abnormal-6/7` | 非法选项名 / 非法 opts 被 TL 接受 | TL `optimget` 无属性名校验，属 L7 健壮性缺口 |

---

## 7. 遗留与建议

1. **A 类 10 条须在 numeric 最终 exe 上抽验**（Leader 03:59 要求）：本报告基于 `598A62A1`（K2 中间态）。最终 exe 出来后跑一次 `--only-fn normfit,ss2zp,tf2zp`（21 例，成本极低），结论以最终 exe 为准；两轮不一致时以最终 exe 为准并说明差异。
2. **`d2c`/`d2d` 缺 `'zoh'`**：R2026a 默认方法就是 `'zoh'`，本实现只有 Tustin。本轮用例全部显式写 `'tustin'` 是为了让两侧算同一个变换，**并没有解决 zoh 缺口**。建议登记为控制类真缺口（影响 `c2d`/`d2d`/`d2c` 的默认行为），单开任务。
3. **`kaiserord` 频带约定差异**（§4）：建议单开任务，先采样反推 `numel(F)==2*numel(A)-2` 下的 `dw`/`n` 规则，规则明确后再动 `.m` 与 5 条用例；在此之前 5 条保持 WARN，不计入"已修"。
4. **`optimget` 字段缺失语义**：R2026a 对不存在字段报 `MATLAB:nonExistentField`，本实现用 `try/catch` 回退默认值——语义不同。本轮只改了用例使其合法；实现差异建议随 L7 健壮性批次评估。
5. **`mle` 位置参数形态**保留（R2026a 不接受），仅为兼容旧用例；若后续要求严格对齐，应删除位置形态并同步清理用例。

---

## 8. 结论

**GO-WITH-RISK**。

- A 类 10 条 shape WARN → PASS，且现有 PASS 一条未掉、无新增失败（3 → 13 PASS，FAIL 仍 4 条同一批）；
- B 类 **16/21** 转 PASS（d2c 5、d2d 5、mle 2、freqs 2、optimget 2），每条都有 MATLAB 拒绝原文与修正后参数；
- **5/21 未落地**（kaiserord）：根因已定性为"R2026a 频带边约定 `2*numel(A)-2` 与本实现 `2*numel(A)` 不同 + `n` 换算未收敛"，按既定纪律不猜公式，保持 WARN 并建议单开任务；
- 风险：本轮判定基于 K2 中间态二进制 `598A62A1`，最终 exe 抽验仍欠；`d2c/d2d` 的 `'zoh'` 缺口被本轮"显式 tustin"用例掩盖，需单独立项。

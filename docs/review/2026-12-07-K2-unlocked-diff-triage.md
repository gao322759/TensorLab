# K2 解锁后首暴差异分诊（`TL-K2-UNLOCKED-DIFF-TRIAGE` 初版）

> **本文件是 numeric-core-lead 产出的初版**。复核与归档归 app-ide-lead：
> **桶 6（6a 用例引用不存在的函数 / 6b 工具箱未装或未授权）与 MATLAB 错误原文核验必须在 UTF-8 采集下补做**
> （原因见 §4 的硬限制：本机 MATLAB 错误文本写入时即损坏，numeric 侧无法读原文）。

**输入数据**（全部可复核，均在 `.tmp/k2probe/`）：

| 文件 | 内容 |
|---|---|
| `tl_after.json` | after 二进制（sha `4D49D626…0600`）跑 438 例的原始输出，415,744 B @04:06 |
| `cmp_after.json` | 与 MATLAB 参考值（`C:\Users\Public\k2ml\ml_out.log`）逐例对比结论 |
| `triage.tsv` | **逐条明细**：id / status / TL dims&值 / MATLAB dims&值 / maxAbs / maxRel / MATLAB 错误文本 |
| `merge2.json` | 迁移 × 对拍交叉表 |

after 侧 438 例分布：**OK 360 / FUNC 78 / SERIALIZE 0**。本表只分诊 **OK 360 条**。

---

## 1. 六桶总账（相加 = 360）

| 桶 | 条数 | 含义 |
|---|---|---|
| ① 已知裁定（MATCH） | **240** | dims 与数值均在 1e-9 内一致 |
| ② 性质待定（原判"容差/收敛差异"） | **12** | 见 §2：**"TL 更接近解析解"是判断、不是事实**，缺高精度/解析解参照 |
| ③ 归 K44 族（TL 该报错却出值） | **46** | 输入校验缺失 44 + 该给空却给值 2（§4） |
| ④ 归 `%g`/格式化族 | **0** | 见 §6「为什么是 0」 |
| ⑤ 新真差异（TL 与 MATLAB 解/形状不同） | **32** | 见 §3（VALUE_DIFF 20 + SHAPE_DIFF 12） |
| ⑥a 用例引用了 MATLAB 没有的东西 / 契约不符 | **30** | `tl_testobj_*` 13、`sortrowsc` 5、`stft` 7、**`allmargin` 5（旧多输出契约）**（§4.2/§5） |
| ⑥b 工具箱未装或未授权 | **0** | 74 条原文里**没有一条**是 license/toolbox 缺失文案 |
| 合计 | **360** | 240+12+46+0+32+30+0 = 360 √ |

> **`allmargin` 5 条为何从「桶③ 输出侧」改判 6a（2026-12-07 05:41 leader r2 撤换）**：
> platform 探针实测 R2026a —— `nargout('allmargin') = 1`，单输出是 **struct**
> （`GainMargin`/`GMFrequency`/`PhaseMargin`/`PMFrequency`/`DelayMargin`/`DMFrequency`/`Stable`），
> 任何多输出写法一律 `MATLAB:TooManyOutputs`。故这 5 条是**用例沿用旧多输出契约**（6a），
> 不是「TL 该拦没拦」。`allmargin` 属 Control System Toolbox，按用户 05:32 裁决归 V2.0，**只登记 gaps、不修**。
> **输出侧 nargout 缺口仍然真实存在**，但本批 74 条里已无证据——改由与被测函数无关的独立探针证明：
> `function [a,b] = f2(); a=1; b=2; end` 调 `[x,y,z] = f2()`，MATLAB 报 `输出参数太多。`（`MATLAB:TooManyOutputs`），TL 静默返回。

**原文已可读（但非无损，见 §1.1）**：本批 MATLAB 错误文本的乱码发生在**采集链路**（PowerShell 重定向按代码页 936 处理 UTF-8 字节），
**源头是 UTF-8**；用 `UTF8.GetString(GetEncoding(936).GetBytes(mojibake))` 可还原出**可读**文本，
落盘 `.tmp/k2probe/ml_errs_fixed.txt`（示例：`输出参数太多。`、`频带边缘频率必须介于 0 和采样频率 Fs 的一半之间。`、`QN 矩阵最多只能有 1 行。`）。
**因此桶 6 的划分来自 MATLAB 原文语义，不是推断**；但该文本**不是逐字节真值**（丢 109 处尾字节），
**只可用于定性分桶，不可用于文案逐字节对拍**（K2 报告 §12.1 有完整机理与数字）。
仅「① 与 ② 的边界」仍需高精度参考值复核。

### 1.1 分母口径（**不可互换**，2026-12-07 新增）

| 分母 | 值 | 含义与用途 |
|---|---|---|
| **A. `ML_ERR_ONLY` 全集** | **74** | 「MATLAB 报错、TL 返回了值」的全部条目。**拆「用例侧契约不符 vs 实现侧该报错未报错」必须用这个分母**。本报告拆法：用例侧 **30**（6a）+ 实现侧 **44**（桶③ 输入侧）= 74 |
| **B. 可对拍全集** | **360** | 六桶分诊的分母（240 MATCH + 12 + 46 + 0 + 32 + 30 + 0） |
| C. 真正可对拍（剔除 6a/6b） | **330** | `360 − 30 − 0`；若对外报"对拍覆盖率/通过率"，用 C 更诚实 |

⚠ **A 与 B 不可混用**：`74` 是「ML 报错」的子集，`360` 是「TL 跑出值」的集合；
把 `44/74` 当成 `44/360` 会把"实现侧修复率"算错约 5 倍。



---

## 2. ② 容差/收敛差异 12 条（不是缺陷，逐条给依据）

| 用例 | TL | MATLAB | 判定依据 |
|---|---|---|---|
| fminsearch-normal-1 | `1.000000000333` / `-1.99999999986` | `1.000023336` / `-1.99995380` | 同一极小点 (1,-2)；MATLAB 差 2e-5 = 默认 `TolX=1e-4` 未收紧 |
| fminsearch-normal-2 | `0.99999999987` / `0.99999999976` | `1.00002202` / `1.00004222` | 同上（极小点 (1,1)） |
| fminsearch-normal-3 | `0.99999999992` / `1.99999999955` | `0.99998772` / `1.99996548` | 同上 |
| fminsearch-boundary-4 | 同 normal-1 形状 | 同 | 同上 |
| fminsearch-boundary-5 | 同 normal-1 形状 | 同 | 同上 |
| fmincon-normal-2 | `-7.45e-9` / `1.0000000075` | `-5.86e-7` / `0.99999942` | 同一解 (0,1)，两侧均未到 1e-9；TL 更近 |
| fmincon-normal-3 | `2.0` / `0.0` | `1.99999998` / `5.0e-8` | 同一解 (2,0) |
| fmincon-boundary-4 | `3.0` / `0.0` | `2.999999987` / `1.6e-16` | 同一解 (3,0) |
| fmincon-boundary-5 | `1.0`/`1.0` | `0.99908166`/`0.99999980` | 同一解 (1,1)，MATLAB 更差（9e-4） |
| lsqlin-normal-2 | `3.05e-16` / `0.14285714` | `2.41e-8` / `0.14285712` | 同一解 |
| lsqlin-normal-3 | `1.5` / `2.5` | `1.49999999` / `2.49999999` | 同一解 |
| particleswarm-boundary-4 | `0.99999383` / `3.8e-11` | `1.00000046` / `2.1e-13` | 随机算法，两侧均收敛到 (1,0)；差 6.6e-6 |

**结论：这 12 条一律判「性质待定」，不判「收敛差异」、也不判「TL 更接近解析解」。**
上表能确认的只有一件事：**两侧返回的点落在同一个极小点邻域**（差值 1e-9~1e-4）。
但「哪个更接近真解」是**判断，不是事实**——两个求解器都可能在未收敛点停住，
上表里 TL 更近的 8 条与 MATLAB 更近的 4 条都**缺一个独立的高精度/解析解参照**（fminsearch 的
Rosenbrock 族有解析极小点可查；`fmincon`/`lsqlin`/`particleswarm` 的约束问题需构造已知解）。
**在拿到该参照之前，这 12 条不得计为 PASS，也不得计为 TL 缺陷。**
处置权归 `TL-K2-UNLOCKED-DIFF-TRIAGE`（已交 app-ide-lead）：需补解析解/高精度参照后逐条重判。
**「在用例里收紧 MATLAB 的 TolX」不作为处置建议提出**——那是把判定标准往被测方偏，属改尺子。

---

## 3. ⑤ 新真差异 32 条

### 3.1 VALUE_DIFF 中判定为真差异的 20 条

| 用例 | TL | MATLAB | 差异性质 |
|---|---|---|---|
| glmfit-normal-1/2/3、boundary-5 | 系数 `0.476/‑66.6/‑0.124/‑88.58`（两列相同） | `0` / `‑192.8` / `‑152.7` / `0` | **解完全不同**：TL 的两列系数相等，疑似设计矩阵/权重处理错 |
| kruskalwallis-normal-2 / abnormal-6 | `0.1529` / `0.3916` | `0.1385` / `1` | p 值不同（秩和检验的近似公式差异） |
| lsqlin-boundary-5 | `1.75` / `1.75` | `3.5` / `0` | 解不同（约束/初值处理） |
| margin-normal-1/2、boundary-4/5 | `1.0` / `NaN` / `90.0005` / `90` | `Inf` / `180` / `90` / `90` | **`Inf` vs 有限值**：`allmargin` 用 Inf 表达「180° 不穿越」，TL 用 1.0；语义表达差异 |
| ss2zp-normal-3 | `[-2, -1]` | `[-2, -2]` | 零点集合不同（重根/排序） |
| tf2zp-normal-1 / normal-3 / boundary-5 | `[-2,-1]` / `[-0.5,-1]` / 第 3 元素 | `[-2,-2]` / `[-0.5,-3]` / 差 6.6e-6 | 零点集合不同 |
| zp2ss-normal-1/2/3、boundary-5 | A 阵 `-5/-3/-7/-15` | `-5/-3/-7/-4`… | `zp2ss` 的 A/B 构造与 MATLAB 不同（伴随阵排列/缩放） |
| normfit-abnormal-6 | 与 ML 首 2 元素相同 | 同 | 差异在后续元素（ci 边界），需逐元素核 |

### 3.2 SHAPE_DIFF 12 条（含 leader 点名的 5 条 abnormal-7）

| 用例 | TL dims / 值数 | MATLAB dims / 值数 | 判断 |
|---|---|---|---|
| **fmincon-abnormal-7** | `[2,2,1,2,1,1]` / 3 | `[2,2,1,2,0,0]` / 2 | **ML 第 2 个输出为空（0x0）**，TL 给了完整值 → **TL 该返回空/该报错却出值，归 K44 类** |
| **lsqlin-abnormal-7** | `[2,2,1,2,1,1]` / 3 | `[2,2,1,2,0,0]` / 2 | 同上，归 K44 类 |
| **convn-abnormal-7** | `[2,1,1]` / 1 | `[2,2,2]` / 4 | TL 输出尺寸少一维（`full`/`same` 语义），**真 shape 缺陷**（L7 convn） |
| **iqr-abnormal-7** | `[2,1,1]` / 1 | `[2,1,2]` / 2 | TL 对 2 列矩阵只给 1 个值，**按列归约缺失**（L7 iqr） |
| **findpeaks-abnormal-7** | `[2,0,0,…]` | `[2,1,0,…]` | 0x0 vs 1x0：**空数组形状约定**（返回值该是 1x0），非算法错 |
| findpeaks-normal-1/2/3 | `[2,3,1…]` / `[2,2,1…]` / `[2,0,1…]` | `[2,1,3…]` / `[2,1,2…]` / `[2,1,0…]` | **行列约定相反**（TL 返回列、MATLAB 返回行）——before 就存在，非本轮新增 |
| range-abnormal-6 | `[2,1,0]` | `[2,0,0]` | 空形状 1x0 vs 0x0（同 findpeaks-abnormal-7 一族） |
| tf2zp-abnormal-7 | `[2,0,0,2,0,0,2,0,0]` | `[2,0,0,2,0,1,2,0,1]` | 空形状 0x0 vs 0x1 |
| xcorr-abnormal-6 / xcov-abnormal-6 | `[2,0,1]` | `[2,0,0]` | 空形状 0x1 vs 0x0 |
| xcorr-abnormal-7 / xcov-abnormal-7 | `[2,7,1]` / 7 | `[2,3,4]` / 12 | **输出尺寸真差异**（`xcorr` 矩阵形状），L7 |

**leader 问「5 条 abnormal-7 是不是 K44 类」的答复**：**是 2/5**——
`fmincon-abnormal-7`、`lsqlin-abnormal-7` 确属「ML 该给空、TL 给值」（K44 族）；
`convn-abnormal-7`、`iqr-abnormal-7` 是**真 shape 缺陷**（L7 侧），`findpeaks-abnormal-7` 是**空形状约定**（0x0 vs 1x0）。
**不急着修**，等 leader 派活。

---

## 4. ③ 归 K44 族 51 条（原文已读，不再靠推断）

**原文来源**：`.tmp/k2probe/ml_errs_fixed.txt`（74 条全部可读，还原方法见 §1）。

### 4.1 输入校验缺失 44 条

| 函数 | 条数 | MATLAB 原文（节选） |
|---|---|---|
| d2c | 5 | `"d2c" 命令的第二个输入参数必须为字符向量或选项集。` |
| d2d | 5 | `The third input argument of the "d2d" command must be a character vector or an option set.` |
| kalman | 5 | `QN 矩阵最多只能有 1 行。` / `使用两个或多个下标选择或删除所有元素…` |
| kaiserord | 5 | `频带边缘频率必须介于 0 和采样频率 Fs 的一半之间。` / `F 的长度必须为 2*length(A)-2。` |
| mle | 5 | `参数的数目不正确。` |
| optimget | 4 | `选项名称 'Missing' 无法识别。`（已有任务 `TL-L7-OPTIMGET-FIELD`） |
| particleswarm | 4 | `目标函数必须返回标量值。` |
| anova1 / kruskalwallis | 2 | `X 与 GROUP 的长度必须相同。` |
| findpeaks | 2 | `Y 应为 非空。` / `数据集必须包含至少 3 个采样点。` |
| dct / idct | 2 | `位置 3 处的参数无效。值必须为非负值。` |
| kaiser / rectwin | 2 | `L 应为 非负。` |
| convn / imcrop / zscore | 3 | `SHAPE 必须为 'full'、'same' 或 'valid'。` / `第 2 个输入 RECT, 应为 向量。` / `标志必须为 0 或 1。` |

### 4.2 输出侧缺口：本批**无证据**（原 `allmargin` 5 条已改判 6a）

本批 74 条里曾有一条被读作「输出参数太多。」的 `allmargin` 5 条，原判为「输出侧 `nargout` 不拦」。
**2026-12-07 05:41 leader r2 撤换该证据**：platform 探针实测 R2026a `nargout('allmargin') = 1`，
单输出是 struct，多输出一律 `MATLAB:TooManyOutputs` ⇒ 那 5 条是**用例沿用旧多输出契约**（6a），不是 TL 缺陷；
`allmargin` 属 Control System Toolbox，按用户 05:32 裁决归 V2.0，只登记、不修。

**但缺口本身是真实的**，证据改用与被测函数无关的独立探针（不受工具箱归属干扰）：

```matlab
function [a, b] = f2()
a = 1;
b = 2;
end
```
`[x, y, z] = f2()` → MATLAB 报 `输出参数太多。`（`MATLAB:TooManyOutputs`），TL 当前静默返回。
**这是 K44 的 B 节验收项，但本批 74 条数据里 0 条**——所以它不进 §1 的六桶计数（避免把"探针证明的缺陷"
和"用例集里的观测"混算）。

### 4.3 该给空却给值 2 条

`fmincon-abnormal-7`、`lsqlin-abnormal-7`：MATLAB 第 2 个输出为 `0x0`（错误退出），TL 给了完整值。

### 4.4 处置建议

**先做 K44（输入侧 44 条优先，输出侧按独立探针走 B 节），再按函数逐个领**，不要一次性打包
（`optimget`/`d2c`/`d2d` 已有在跑的任务）。

### 4.5 输入侧 44 条 → 仓库归属（决定「本轮可修」还是「V2.0 只登记」）

实测（`.tmp\k2probe\ownership_map.mjs`，按 `toolbox/**` 实际文件路径，44 条求和 = 44）：

| 函数 | 条数 | 仓库路径 | MATLAB 产品线 | 归属 |
|---|---|---|---|---|
| d2c / d2d / kalman | 5 / 5 / 5 | `toolbox/control/*.m` | Control System | **V2.0** |
| kaiserord / findpeaks / dct / idct / kaiser / rectwin | 5 / 2 / 1 / 1 / 1 / 1 | `toolbox/signal/*.m` | Signal Processing | **V2.0** |
| convn | 1 | `toolbox/signal/convn.m` | **基础 MATLAB**（仓库放在 signal 下，与产品线不一致，见下） | 待裁 |
| mle / anova1 / kruskalwallis | 5 / 1 / 1 | `toolbox/stats_extra/*` | Statistics and ML | **V2.0** |
| zscore | 1 | `toolbox/stats/zscore.m` | Statistics and ML | **V2.0** |
| imcrop | 1 | `toolbox/image/imcrop.m` | Image Processing | **V2.0** |
| optimget | 4 | `toolbox/optim_extra/optimget.m` | Optimization | **V2.0** |
| particleswarm | 4 | `toolbox/optim_batch/particleswarm.m` | Global Optimization | **V2.0** |
| **合计** | **44** | | | **本轮可修 N = 0（convn 1 条待裁外）／V2.0 域 M = 43~44** |

**结论（必须让 leader 知道）**：44 条**没有一条**落在基础 MATLAB 目录（`ml-*` / `datafun` / `sparfun` /
`matfun` / `polyfun` / `strfun` / `ops` / `lang` 等）。
⇒ **K44 的本轮验收不能靠这 44 条**，必须靠与被测函数无关的独立探针
（`f2` → `[x,y,z]=f2()` 触发 `MATLAB:TooManyOutputs`）；这 44 条只作"缺陷存在性的旁证"，修复与验收归 V2.0。

**一处需要裁的归属矛盾**：`convn` 在 MATLAB 属**基础产品**，本仓库却放在 `toolbox/signal/convn.m`。
若按"仓库目录"判 → V2.0；若按"MATLAB 产品线"判 → 本轮可修。**两种判法结论相反，请 leader 定一条规则**，
我按规则出最终 N/M 数。


---

## 5. ⑥a 用例问题 30 条（不是 TL 缺陷）

| 类别 | 条数 | 原文依据 |
|---|---|---|
| 用例把 TensorLab 自有测试对象传给 MATLAB | **13** | `未定义与 'double' 类型的输入参数相对应的函数 'tl_testobj_quad2'。`（ga 6、particleswarm-boundary-6、patternsearch-boundary-6、simulannealbnd 5） |
| `sortrowsc` 是 MATLAB **内部私有函数**（非公开契约） | **5** | `第二个参数必须为双精度值。`（TL 实现的签名与之不同，不构成缺陷） |
| `stft` 用例沿用旧位置参数契约（R2026a 已不接受） | **7** | `仅包含值的输入太多。可选输入可以是包含采样率或采样持续时间形式的时间信息的值。` |
| `allmargin` 用例沿用旧多输出契约（R2026a 只支持 1 输出、返回 struct） | **5** | `输出参数太多。`；`nargout('allmargin') = 1`（platform 探针） |

→ 归 `TL-FIX-RUNNER-METRICS` 的**用例生成规则**：abnormal 用例要么双方都报错、要么不生成；
**不要把 TensorLab 自有 testobj 传给 MATLAB**（MATLAB 侧必然"函数未定义"）。
**⑥b（工具箱未装/未授权）= 0**：74 条原文里没有一条 license/toolbox 缺失文案，`stft`/`sortrowsc` 都能被 MATLAB 找到并给出参数级错误。


---

## 6. ④ 为什么「归 `%g`」是 0 条

`compare.mjs` 把 `V` 行按 `Number()` 解析，`%g` 尾点产出的 `5.` 会被解析成 `5`，
`%.17g` 产出的 `0.0000000000000000` 也解析为 0 —— **格式化缺陷不污染数值比对**（platform 已独立确认）。
所以**本轮 360 条里没有一条能归到 `%g`**；`%g` 的验收只能靠 `TL-FIX-PRINTF-G` 的专项断言。
`%d` 对复数报错（§10.4）同理不进比对：序列化脚本用的是 `%g`/`%.17g`，不走 `%d`。

---

## 7. 复核方式

```powershell
node .tmp\k2probe\triage.mjs   .tmp\k2probe\tl_after.json .tmp\k2probe\cmp_after.json "C:\Users\Public\k2ml\ml_out.log" .tmp\k2probe\triage.tsv
node .tmp\k2probe\merge.mjs    .tmp\k2probe\tl_before_dims.json .tmp\k2probe\tl_after.json .tmp\k2probe\cmp_after.json .tmp\k2probe\merge2.json
node .tmp\k2probe\diffs.mjs    .tmp\k2probe\tl_before_dims.json .tmp\k2probe\tl_after.json .tmp\k2probe\cmp_after.json
```

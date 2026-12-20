# 2026-12-07 「16 条非 arity 输入校验缺口」清单（含归属裁决，可直接排期）

任务来源：Leader 12:31 指派（承接 `TL-FIX-ARITY-K44` 报告 §4 遗留第 1 项）；12:39 Leader 复核后要求**补「归属（本轮/V2.0）」列并按归属重排**，另加 `kalman` 假 PASS 两方案对比。本版为 **v2**。

性质：**只读清单 + 真实双跑证据**。本轮**未改任何 `.m`/用例/tol/runner/`third_party`**。

---

## 0. 结论（先看归属，再看缺陷）

1. **归属裁决（v2 新增，最要紧）：16 条里只有 1 条属本轮，其余 15 条属 V2.0。**
   - **本轮（`matlabroot\toolbox\matlab\**`）：1 条** = `convn-abnormal-6`（`which -all` 首条 `…\toolbox\matlab\datafun\convn.m`，把记忆里"待复核"的那条坐实了）。
   - **V2.0（`signal` / `stats` / `images` / `control`）：11 个函数 / 15 条。**
   - ⇒ **「先修 G1 非负参数 4 条」整体属 V2.0 批次，不能拿它去请用户批本轮排期。** 本轮可立即排期的只有 `convn` 1 条（§7）。
2. **缺陷性质不变**：16 条**全部**是「MATLAB R2026a 报错、TensorLab 静默跑完（rc=0 且 `__CASE_END__` 打印）」= **TL 更宽松 = 真缺陷 16/16**；**TL 更严格（对拍噪声）0 条**。
3. **`kalman-normal-1/2` 的假 PASS 与归属无关，必须单独处理**：性质不是"代码缺校验"，而是**用例集在说谎**（normal 用例写的调用 MATLAB 直接拒绝）。**用例错的就得改，不随 V2.0 延后**——两方案对比见 §8，**等用户批，本层先不动**。
4. 成本（按归属拆开后）：**本轮 A 档 1 条**；**V2.0 A 档 14 条 + C 档 1 条（`mle`）**。B 档（统一校验层）是 V2.0 里 G1 那 4 条的建议实现方式，不单独计数。
5. `convn` 的 identifier/message 自相矛盾，口径已由 Leader 定：**照抄 MATLAB 原文**，并在 `docs/gaps.md` 登记防"好心修红"（已落，见 §9）。

---

## 1. 口径与证据

| 项 | 值 |
|---|---|
| 16 条从哪来 | `TL-FIX-ARITY-K44` 报告 §3.2 表第 1 行（`before 无错 / after 无错` 的 16 条 = 原 21 条 − 4 条 particleswarm 真 arity − 1 条 id 已不存在） |
| 与 K44 的关系 | **不是 K44 的分母**。K44 已按双探针 + 7 canary 验收完毕、命中 0 条 |
| **归属判据** | **MATLAB `which -all` 实测首条路径**：落在 `matlabroot\toolbox\matlab\**` ⇒ 本轮；落在 `toolbox\<工具箱>\**` ⇒ V2.0。原始输出 `ml_which_nonarity.log`（1,957 B） |
| TL 被测二进制 | `target\artifacts\tensorlab-k44-e274fd2d-20261207-112909.exe`（181,098,496 B，SHA-256 `E274FD2D280F46E29DA3DE479EA747945B21A3DD56C3CC4B919DB8391EF54C12`，本机复核一致） |
| MATLAB | `D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -batch`（免提权），UTF-8 原始字节采集 |
| 用例原文 | `tests/toolbox_cases/*.json`，id 按 `toolbox_compare.mjs` 的 **seq 跨 kind 累加**规则还原 |
| 探针 | MATLAB：`na_truth.m`（`evalc('run(file))` + `try/catch` 打 `err.identifier`/`err.message`，`fopen(...,'UTF-8')` 落盘）；TL：`tl_c??.m`（setup+code+`'__CASE_END__'`），`ProcessStartInfo` + UTF-8 原始字节 |
| 证据目录 | `docs/review/2026-12-07-nonarity-16-evidence/`（37 文件，v2 新增 `ml_which_nonarity.log`、`which_nonarity.m`） |

**TL 侧 16/16 的原文形态**（同为一条，§2 各行只写"静默"）：

```
rc=0，输出中不含任何 error 行，且 `__CASE_END__` 正常打印 ⇒ 语句真的跑过去了
```

> `__CASE_END__` 判据的必要性与可复制片段见 `docs/testing/probe-traps.md`（v2 新增，§10）。

---

## 2. 主表（**按归属重排**：先本轮，再 V2.0）

> 「输入原文」可直接复制复核（`setup;` + 调用两段都要粘）。

### 2.1 本轮（`toolbox/matlab`）——1 条

| # | 归属（which -all 首条） | 用例 id | 函数 | 输入原文（可复制） | MATLAB R2026a 原文（identifier / message） | TL 当前行为 | 差异性质 | 修复位置 |
|---|---|---|---|---|---|---|---|---|
| 1 | **本轮**<br>`…\toolbox\matlab\datafun\convn.m` | `convn-abnormal-6` | `convn` | `a=[1 2;3 4]; b=[1 0;0 1];` + `y=convn(a,b,'bad');` | `MATLAB:convnc:UnsupportedDataType` / `SHAPE 必须为 'full'、'same' 或 'valid'。` | 静默、rc=0、到末尾 | TL 更宽松（缺 shape 白名单） | `toolbox\signal\convn.m`（66 行，`error(`×2）<br>**注**：我们的实现落在 `signal/`，但 MATLAB 归属是基础 `datafun`，故计本轮 |

### 2.2 V2.0（`signal` / `stats` / `images` / `control`）——15 条

| # | 归属（which -all 首条） | 用例 id | 函数 | 输入原文（可复制） | MATLAB R2026a 原文（identifier / message） | TL 当前行为 | 差异性质 | 修复位置（L7 文件 / 现状） |
|---|---|---|---|---|---|---|---|---|
| 2 | V2.0 signal<br>`…\toolbox\signal\signal\findpeaks.m` | `findpeaks-abnormal-6` | `findpeaks` | `x=[0 1 0 2 0 3 0];` + `[pks,locs]=findpeaks([]);` | `MATLAB:findpeaks:expectedNonempty` / `Y 应为 非空。` | 静默、rc=0、到末尾 | TL 更宽松 | `toolbox\signal\findpeaks.m`（21 行，`error(`×0） |
| 3 | V2.0 signal<br>同上 | `findpeaks-boundary-5` | `findpeaks` | 同上 setup + `[pks,locs]=findpeaks([5]);` | `signal:findpeaks:emptyDataSet` / `数据集必须包含至少 3 个采样。` | 静默、rc=0、到末尾 | TL 更宽松 | 同上 |
| 4 | V2.0 signal<br>`…\toolbox\signal\signal\kaiser.m` | `kaiser-abnormal-7` | `kaiser` | `w=kaiser(-5,0.5);` | `MATLAB:kaiser:expectedNonnegative` / `L 应为 非负。` | 静默、rc=0、到末尾 | TL 更宽松 | `toolbox\signal\kaiser.m`（36 行，`error(`×0） |
| 5 | V2.0 signal<br>`…\toolbox\signal\signal\rectwin.m` | `rectwin-abnormal-7` | `rectwin` | `w=rectwin(-5);` | `MATLAB:rectwin:expectedNonnegative` / `L 应为 非负。` | 静默、rc=0、到末尾 | TL 更宽松 | `toolbox\signal\rectwin.m`（9 行，`error(`×0） |
| 6 | V2.0 images（首条 private）<br>`…\toolbox\images\images\private\dct.m`<br>次条 `…\toolbox\signal\signal\dct.m` | `dct-abnormal-7` | `dct` | `x=[1 2 3 4 5 6 7 8];` + `y=dct(x,-2);` | `MATLAB:validators:mustBeNonnegative` / `位置 3 处的参数无效。 值必须为非负值。` | 静默、rc=0、到末尾 | TL 更宽松 | `toolbox\signal\dct.m`（37 行，`error(`×0） |
| 7 | V2.0 images（首条 private）<br>`…\toolbox\images\images\private\idct.m`<br>次条 `…\toolbox\signal\signal\idct.m` | `idct-abnormal-7` | `idct` | `y=[10 -2 0 1 0 0 0 0];` + `x=idct(y,-2);` | `MATLAB:validators:mustBeNonnegative` / `位置 3 处的参数无效。 值必须为非负值。` | 静默、rc=0、到末尾 | TL 更宽松 | `toolbox\signal\idct.m`（34 行，`error(`×0） |
| 8 | V2.0 images<br>`…\toolbox\images\images\imcrop.m` | `imcrop-abnormal-7` | `imcrop` | `A=[1 2 3;4 5 6;7 8 9];` + `B=imcrop(A,[]);` | `MATLAB:parseInputsOverTwo:expectedVector` / `第 2 个输入, RECT, 应为 向量。` | 静默、rc=0、到末尾 | TL 更宽松 | `toolbox\image\imcrop.m`（43 行，`error(`×1） |
| 9 | V2.0 stats<br>`…\toolbox\stats\stats\anova1.m` | `anova1-boundary-4` | `anova1` | `[p,F]=anova1([1 2;3 4],[1 1 2 2]);` | `stats:anova1:InputSizeMismatch` / `X 和 GROUP 的长度必须相同。` | 静默、rc=0、到末尾 | TL 更宽松 | `toolbox\stats_extra\anova1\anova1.m`（92 行，`error(`×1） |
| 10 | V2.0 stats<br>`…\toolbox\stats\stats\kruskalwallis.m` | `kruskalwallis-boundary-4` | `kruskalwallis` | `[p,H]=kruskalwallis([1 2;3 4],[1 1 2 2]);` | `stats:anova1:InputSizeMismatch` / `X 和 GROUP 的长度必须相同。` | 静默、rc=0、到末尾 | TL 更宽松 | `toolbox\stats_extra\kruskalwallis\kruskalwallis.m`（76 行，`error(`×2） |
| 11 | V2.0 stats<br>`…\toolbox\stats\stats\mle.m` | `mle-abnormal-7` | `mle` | `x=[1 2 3 4 5];` + `phat=mle([],'normal');` | `stats:internal:parseArgs:WrongNumberArgs` / `参数的数目不正确。` | 静默、rc=0、到末尾 | TL 更宽松（**MATLAB 口径是"参数数目"而非"数据为空"**，见 §5 C 档） | `toolbox\stats_extra\mle\mle.m`（54 行，`error(`×1） |
| 12 | V2.0 stats<br>`…\toolbox\stats\stats\zscore.m` | `zscore-abnormal-6` | `zscore` | `x=[1 2 3 4 5];` + `z=zscore(x,2);` | `stats:trimmean:BadFlagReduction` / `标志必须为 0 或 1。` | 静默、rc=0、到末尾 | TL 更宽松 | `toolbox\stats\zscore.m`（25 行，`error(`×0） |
| 13 | V2.0 control<br>`…\toolbox\control\ctrldesign\@ss\kalman.m` | `kalman-boundary-4` | `kalman` | `sys=ss([-1 0;0 -2],[1;1],[1 0],0); Q=eye(2); R=1;` + `[L,P]=kalman(sys,Q,1);` | `Control:design:kalman2` / `QN 矩阵最多只能有 1 行。` | 静默、rc=0、到末尾 | TL 更宽松 | `toolbox\control\kalman.m`（86 行，`error(`×3，无 QN 维度校验） |
| 14 | V2.0 control<br>同上 | `kalman-boundary-5` | `kalman` | 同上 setup + `[L,P]=kalman(sys,Q,10);` | 同上（`Control:design:kalman2` / `QN 矩阵最多只能有 1 行。`） | 静默、rc=0、到末尾 | TL 更宽松 | 同上 |
| 15 | V2.0 control<br>同上 | **`kalman-normal-1`** | `kalman` | 同上 setup + `[L,P]=kalman(sys,Q,R);` | 同上 | 静默、rc=0、到末尾 | **TL 更宽松 + 用例本身错（假 PASS）** | 同上 + **用例需改**（§8） |
| 16 | V2.0 control<br>同上 | **`kalman-normal-2`** | `kalman` | 同上 setup + `[L,P]=kalman(sys,2*Q,1);` | 同上 | 静默、rc=0、到末尾 | **TL 更宽松 + 用例本身错（假 PASS）** | 同上 + **用例需改**（§8） |

**为什么 `dct`/`idct` 的归属要单独说明**：`which dct -all` 的**首条**是 `…\toolbox\images\images\private\dct.m`，次条才是 `…\toolbox\signal\signal\dct.m`。两条都**不是** `toolbox/matlab`，故归属结论不变（V2.0）；但它说明**对拍时 MATLAB 侧实际解析到的是 images 的 private 版本**——将来若要做 `signal` 版 `dct` 对齐，参照要留意这层遮蔽。原始输出见 `ml_which_nonarity.log`。

---

## 3. 归属汇总（桶相加 = 分母）

| 归属 | 函数数 | 条数 | 用例 id |
|---|---:|---:|---|
| **本轮**（`toolbox\matlab`） | 1 | **1** | `convn-abnormal-6` |
| V2.0 `signal` | 3 | 4 | findpeaks×2、kaiser、rectwin |
| V2.0 `images` | 3 | 3 | dct、idct、imcrop（dct/idct 按 `which -all` **首条** `images\images\private` 计入 images，次条才是 `signal`） |
| V2.0 `stats` | 4 | 4 | anova1、kruskalwallis、mle、zscore |
| V2.0 `control` | 1 | 4 | kalman-boundary-4/5、kalman-normal-1/2 |
| **合计** | **12** | **16** | — |

> 桶相加：条数 本轮 1 + V2.0（4+3+4+4=15）= **16** ✔；函数数 1 + 3 + 3 + 4 + 1 = **12** ✔

---

## 4. 三类分清（与归属无关，仍然成立）

| 类别 | 条数 | 明细 | 决策含义 |
|---|---:|---|---|
| **TL 更严格**（MATLAB 接受、TL 报错） | **0** | 无 | 对拍噪声，只需改用例期望。本清单**不含** |
| **TL 更宽松**（MATLAB 报错、TL 静默跑完） | **16** | 全部 | 真缺陷，必须补实现 |
| └ abnormal | 9 | #1 convn、#6 dct、#2 findpeaks-abn、#7 idct、#8 imcrop、#4 kaiser、#11 mle、#5 rectwin、#12 zscore | 静默会让对拍判 FAIL/WARN，报表可见 |
| └ boundary | 5 | #9 anova1、#3 findpeaks-bnd、#13 kalman-4、#14 kalman-5、#10 kruskalwallis | 同上 |
| └ **normal（假 PASS）** | **2** | #15 `kalman-normal-1`、#16 `kalman-normal-2` | **最危险**：正常路径静默通过、参照是错的。修实现会打成 FAIL ⇒ 必须同时改用例（§8） |

> 桶相加：9 + 5 + 2 = 16 ✔

---

## 5. 修复成本分档（按归属拆开）

| 档 | 含义 | 本轮 | V2.0 |
|---|---|---:|---:|
| **A** 单点校验（函数内加 `if … error(…)`，不碰算法） | — | **1**（convn） | **14** |
| **C** 需先定语义 | — | 0 | **1**（`mle`：MATLAB 报"参数数目不正确"而非"数据为空"） |
| 小计 | | **1** | **15** |
| *B（建议引入统一校验层；是 A 的子集，不单独计数）* | *G1 四条建议走统一 validator* | *0* | *4（含在上述 14 内）* |

> 桶相加：本轮 1 + V2.0（A 14 + C 1 = 15）= 16 ✔

**额外成本（与档位无关）**：`kalman` #15/#16 是 **normal 用例**，补校验后必转 FAIL，**必须同步改用例**（§8），属需用户批准的变更。

---

## 6. 同根因分组（跨归属看：每组内部都是同一归属）

| 组 | 条数 | 用例 | 归属 | 根因证据 | 一次修法 |
|---|---:|---|---|---|---|
| **G1 非负参数** | 4 | dct、idct、kaiser、rectwin | **全 V2.0** | `dct`/`idct` 同一 identifier + 同一句 message；`kaiser`/`rectwin` 同族 identifier + 同一句 message | 一个 `mustBeNonnegativeScalar` 助手覆盖 4 条 |
| **G2 X/GROUP 长度** | 2 | anova1、kruskalwallis | **全 V2.0** | identifier `stats:anova1:InputSizeMismatch` 与 message **逐字相同**（*推断* MATLAB 复用同一校验，**保持推断标注**） | 同一断言两处各加一行 |
| **G3 kalman QN 维度** | 4 | kalman-bnd-4/5、kalman-nor-1/2 | **全 V2.0** | setup 相同、`Q=eye(2)`、nw=1 ⇒ QN 必须 ≤1 行；identifier/message 全同 | `kalman.m` 一处尺寸校验 + **用例改写（§8）** |
| **G4 findpeaks 数据量** | 2 | findpeaks-abn-6、findpeaks-bnd-5 | **全 V2.0** | 同一函数紧邻两个入口校验（非空 / ≥3 采样） | 开头两行 |
| **单点独立** | 4 | convn（**本轮**）、imcrop、zscore、mle | 本轮 1 + V2.0 3 | 各自不同规则 | 各自单点 |

> 合计 4+2+4+2+4 = 16 ✔

**⚠ 分组结论的关键含义**：**没有一组是"跨归属可一次修多条"的** —— G1–G4 各自内部同归属，唯一的本轮项 `convn` 是独立单点。**"一次修多条"的复利只能落在 V2.0 批次里，本轮没有复利。**

---

## 7. 本轮可立即排期的只有 `convn` 1 条

- 输入：`a=[1 2;3 4]; b=[1 0;0 1]; y=convn(a,b,'bad');`
- MATLAB：`MATLAB:convnc:UnsupportedDataType` / `SHAPE 必须为 'full'、'same' 或 'valid'。`（**identifier 与 message 自相矛盾，照抄**，见 §9）
- TL：静默跑完（rc=0、`__CASE_END__`）
- 修法（A 档，L7 `toolbox\signal\convn.m`）：入口对 `shape` 做 `'full'|'same'|'valid'` 白名单校验；不在白名单 ⇒ `error('MATLAB:convnc:UnsupportedDataType', 'SHAPE 必须为 ''full''、''same'' 或 ''valid''。')`
- 需一并确认：修完后 `convn-abnormal-6` 从"静默"转为"按预期报错"，属**判定翻转**；按 Leader 要求，**判定分布影响仍在"未评估"状态**（§11），不得当作可事后补的账。

---

## 8. `kalman-normal-1/2` 假 PASS：两方案对比（**等用户批，本层不动**）

**为什么与归属无关**：性质不是"代码缺校验"，而是**用例集在说谎**——`normal` 用例（本该绿）写了一个 MATLAB 直接拒绝的调用（`Q=eye(2)` 但模型 nw=1 ⇒ QN 必须 ≤1 行）。参照本身是错的，任何"修实现"都不能把假绿变成真绿。

### 方案 A：`Q` 改标量（`Q=eye(2)` → `Q=1` / `Q=2`）

| 维度 | 内容 |
|---|---|
| ① 改后这条用例还在测什么 | 仍测**「Q 缩放（1→2）× R 变化（1 / 10）」对 `L`、`P` 的影响**——这正是本组原意（`control.json` note：项目返回数值增益 `L` 与误差协方差 `P`）。丢掉的只是"Q 为 2×2 矩阵"这一**形态**，语义测试点保留 |
| ② 会不会把 kalman 的能力从"已覆盖"变"未覆盖" | **不会**。该形态在本 setup 下 MATLAB **本身非法**（nw=1），不是我们缺能力；且 1 状态标量 Q 已由 `kalman-normal-3`（`kalman(ss(-1,1,1,0),1,1)`）覆盖 |
| ③ 参照重采要求 | **4 条**（normal-1/2、boundary-4/5）的 `L`、`P` 参照需在真 MATLAB 重采；**id 不变、断言项不变、判定口径不变** |

### 方案 B：模型加 2 路噪声（`B=[1 0;0 1]`、`D=[0 0]`，nw=2，`Q=eye(2)` 合法）

| 维度 | 内容 |
|---|---|
| ① 改后这条用例还在测什么 | 测**「2×2 Q 作为真实 2 路过程噪声协方差」的完整语义** + R 变化；更贴近 `kalman` 实际用法（多噪声通道），顺带覆盖多输入模型 |
| ② 会不会把 kalman 的能力从"已覆盖"变"未覆盖" | 形态更丰富，但**改动面大**：`setup` 被本组 5 条共用（normal-1/2、boundary-4/5、abnormal-6/7），改 setup 会同时改变 `abnormal-6`（`R=0`）的语义；且**我们 `kalman.m` 是否支持 nw=2 未验证**——若不支持会暴露新的能力缺口（未验证，不主张） |
| ③ 参照重采要求 | 上述 4 条 `L`/`P` 参照重采 **＋** `abnormal-6`（`R=0`）在新模型下是否仍报错需重验；`abnormal-7`（`kalman([],Q,R)`）不受影响 |

### 建议（**建议，不是决定**）

**A 更小更稳**：一行 setup 改动、参照重采 4 条、不触碰任何 abnormal 语义、不引入"nw=2 是否支持"的未验证面。B 的价值（多噪声通道）值得做，但宜作为**新增用例**，而不是**改写现有 normal 用例**——那样既不丢形态，也不破坏既有参照。

---

## 9. `convn` identifier/message 自相矛盾：口径与登记

- **口径（Leader 定）**：`identifier` 是 `try/catch` 匹配的 API 表面，**照抄 MATLAB 原文**；`message` 同样照抄。「名字说得通」不是目标，「行为对齐」才是。本实现**不 deviate**。
- **已登记**：`docs/gaps.md` 新增一条（MATLAB R2026a `convn` 的 identifier `UnsupportedDataType` 与 message（SHAPE 白名单）自相矛盾；本实现为对齐而照抄，非本实现笔误），防半年后有人"好心修好"导致对拍转红。

---

## 10. 探针陷阱：`__CASE_END__` 判据已单独成文

本轮是第二次出现"把没输出当成通过"的病（第一次是 `tl run <函数文件>.m` 只定义不执行 ⇒ exit 0）。判据已单独写进 `docs/testing/probe-traps.md`：两次事故经过、可复制片段、判据清单。

---

## 11. 边界与未验证

- **归属的时效性**：`which -all` 只反映本机 R2026a 的解析顺序。`dct`/`idct` 首条落在 `images\private`（次条才是 `signal`）；将来 path 顺序变了，**归属结论（都是 V2.0）不变，但"MATLAB 实际跑的是哪个实现"会变**，做 signal 对齐时须重测。
- **G2 的"MATLAB 复用同一校验"仍是推断**（identifier + message 逐字相同只是强证据；我们在 identifier 上已吃过一次亏——48 条对照里 identifier 逐字相同却指向不同非法点）。**保持标注，不升级为事实。**
- **判定分布影响：未评估，且要求保留**（Leader 明示）。补校验会让一批现在静默通过的用例转 FAIL；这个翻转必须在动手前被用户看到，属排期决策的一部分，不是事后补的账。
- **本清单不是"TL 输入校验缺口"全集**：来源仅是 K44 那 21 条的余项；用例集之外、没写 abnormal 用例的函数完全不在分母里。
- 未验证：①未读 MATLAB 源码；②未查 `hann/bartlett/blackman` 等是否同族缺非负校验；③`mle([])` 与 `mle([],'normal')` 的差别未单独取证；④`kalman` 在 nw=2 下的实现行为未验证（方案 B 的前提）。
- **归属声明**：TL 结果只能归因于 `k44-e274fd2d` 这一个二进制（P8 K2 + P9 K44 + P7 runtime + L8 app-ide 同树），**不得**写成"K44 修好后的问题"。

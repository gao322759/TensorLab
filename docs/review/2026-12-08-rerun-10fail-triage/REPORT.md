# TL-RERUN-10FAIL-TRIAGE：权威复跑 10 条 FAIL 分诊 + 分桶独立复算

> 本单两部分：**A** 从 `target\toolbox-tests\results.json` 独立复算六桶（不看 Leader 的转述数）+ 判 `WARN 153` 里 `addpref` 五条的口径性质；**B** 对 10 条 FAIL 逐条给独立结论（不许合并带过）。
> 全程只调用**冻结副本** `tensorlab-v2final-C6BAF980-…exe` 与本机 `MATLAB R2026a`；**未改 runner、未改用例、未改 tol**。

---

## 0. 范围与边界

| 项 | 值 |
|---|---|
| 本单做什么 | ① 六桶独立复算；② `addpref` WARN 口径判定；③ 10 条 FAIL 逐条定性（实现缺陷 / 用例口径 / 不可判） |
| 本单不做什么 | 不改 runner / 用例 / tol；不改任何实现；不重跑全量对拍（那是 `TL-FULL-FROZEN-RERUN`）；不替 L3 起草方案；不判"空可行域那条"（另一格，A/B 待用户裁决） |
| 判定用语 | **真实现缺陷** = 两侧输入相同、语义应唯一、TL 算错；**用例/口径缺陷** = 数学上解不唯一或断言选错对象（assertion 无效，而非结果错）；**不可判** = 缺可比量 |
| 复核独立性 | 我不复用 runner 的任何中间表；A 部分直接读 `results.json` 原始数组；B 部分另写独立探针（`probes\p*.m`）在冻结副本与真 MATLAB 上**各自重算**，只用 `%0.17g` 文本比对 |

---

## 1. 受测物与工具（可自证）

| 角色 | 身份 |
|---|---|
| TL 受测 exe（唯一） | `target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe` = **180,750,848 B** / mtime **2026-12-08 14:06:05Z（22:06:05 +08:00）** / sha256 **`C6BAF9809B468271FF43868B8CEC6C66D0B9D068C38F516868F33F310CCDDAAD`** |
| 真值侧 | `D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe`（`-batch` 方式） |
| 采集器 | `tools\analysis\capture_bytes.cjs`（`spawnSync` + `encoding:null`，原样落 `.out.bin/.err.bin`，自检 C1/C2/C3，命中即拒绝写入） |
| 被复核的对拍产物 | `target\toolbox-tests\results.json` = **6,298,855 B** / mtime **2026-12-08 23:31:06.232（UTC 15:31:06.232Z）** / sha256 **`583BA4D0C5EC2A3538C7B2D70BE626990360962395C8341C6C007AC04B7128E2`** |

**边界声明**：本报告的每一条 TL 侧结论只对上面这颗 `C6BAF980…` 成立。`2A1078CE…` / `016B163E…` / `3EFAC5A2…` 三颗是**别的轮次**的受测物，本报告不引其数字，也不许把它们与本报告的数值混用。

---

## 2. A 部分：六桶独立复算（自己数，不看转述）

**方法**：`node tools\analysis\rerun_10fail_summarize.cjs`，直接对 `results.json` 的 3,223 条记录做 `verdict` **字面值分组**（不预设桶名、不归并），再做六桶归并视图；脚本同时打印文件 bytes/sha256 以便对身份。

### 2.1 verdict 字面分组（原样）

| verdict 字面值 | 条数 |
|---|---:|
| PASS | 2,912 |
| WARN | 153 |
| SKIP | 104 |
| KNOWN | 40 |
| FAIL | 10 |
| KNOWN-CASE | 4 |
| **合计** | **3,223** |

`合计 3,223 == records 3,223` ✓，且**未归入六桶的 verdict 字面值 = 0 条**（不存在第七种拼写、大小写变体或 `undefined`）。

### 2.2 六桶归并视图

| 桶 | 条数 |
|---|---:|
| PASS | 2,912 |
| WARN | 153 |
| SKIP | 104 |
| KNOWN | 40 |
| KNOWN-CASE | 4 |
| FAIL | 10 |
| **合计** | **3,223** |

**分母核算：3,223 = 分母，桶相加 = 3,223，无缺口。** 分母取 `records` 长度（不是函数数、不是用例数×2）。

### 2.3 函数分母

| 口径 | 值 |
|---|---:|
| distinct `category/name` | **458** |
| distinct `name`（不分类） | 458 |

两种口径同为 458 ⇒ 不存在"同名不同 category"导致的重复计数，`458 函数` 这个分母成立。

### 2.4 与 Leader 对账

| 桶 | Leader 数 | 我独立数 | 是否一致 |
|---|---:|---:|---|
| PASS | 2,912 | 2,912 | ✓ |
| WARN | 153 | 153 | ✓ |
| SKIP | 104 | 104 | ✓ |
| KNOWN | 40 | 40 | ✓ |
| KNOWN-CASE | 4 | 4 | ✓ |
| FAIL | 10 | 10 | ✓ |
| 合计 | 3,223 | 3,223 | ✓ |

**结论：逐桶一致，无冲突。**（若不一致我会照实报冲突，不做"往对方凑"的动作。）

### 2.5 FAIL 分布（与 `results.json` 自洽）

| 函数 | FAIL 条数 | 用例 |
|---|---:|---|
| `control/zp2ss` | 4 | normal-1 / normal-2 / normal-3 / boundary-5 |
| `stats/glmfit` | 4 | normal-1 / normal-2 / normal-3 / boundary-5 |
| `optimization/fmincon` | 1 | boundary-5 |
| `optimization/lsqlin` | 1 | boundary-5 |
| **合计** | **10** | —— |

---

## 3. A 部分附加：`WARN 153` 的口径判定（`addpref` 五条）

### 3.1 WARN 桶内部分型（机器统计）

| 型 | 条数 | 判据 |
|---|---:|---|
| **MATLAB 侧报错**型（`detail` 以 `MATLAB 报错：` 开头） | **23** | ML 侧根本没算出值，无对照量 |
| 数值差型（双方都算出，差异在容差外但未判 FAIL） | **130** | 真·已知差异 |
| 合计 | 153 | —— |

23 条的分布：`configtools/addpref` **5**、`control/initial` 5、`control/tfdata` 5、`datafun/sortrowsc` 5、`control/lsim` 1、`numerics/gmres` 1、`signal/findpeaks` 1。

### 3.2 `addpref` 五条（normal-1/2/3 + boundary-4/5）根因取证

三条独立探针（同 group 名 `tl_diag_addpref_2334`）在两侧各跑：

| 步骤 | TL（`C6BAF980…`） | MATLAB R2026a | 证据 |
|---|---|---|---|
| P5A：新进程首次 `addpref(g,'k',42)` | exit **0**，`ADD v=42 ispref=1`（18 B / `7FC7388B…F6203E`） | exit **0**，`ADD v=42 ispref=1`（19 B / `1FFCEE30…828C4`） | `raw\P5A_ADD1.{TL,ML}.*` |
| P5B：**再起一个新进程**，同名再 `addpref` | exit **0**，仍 `ADD v=42 ispref=1` | **exit 1**，stderr 294 B / `859A1E95E67BF1B17E9F171D41120AC76E4E16CAA346ACD0A5E4ABB8BC785FC9`，identifier **`MATLAB:addpref:PreferenceAlreadyExists`**（ASCII 已核；中文正文经控制台编码不可直接引用） | `raw\P5B_ADD2.{TL,ML}.*` |
| P6：第三个进程只 `ispref(g,'k')` | `PEEK ispref=0`（14 B / `19109729…AC6CE0`） | `PEEK ispref=1`（15 B / `65E04DBC…20AFCEE`） | `raw\P6_PEEK.{TL,ML}.*` |

**由此得到两条各自独立的事实：**

1. **MATLAB 的偏好项跨进程落盘持久化**：第一次成功、第二次（新进程）必报 `PreferenceAlreadyExists`、第三进程仍能 `ispref=1`。
   ⇒ 这五条用例用的是**固定 group/key 名且无前置清理**，**用例本身不可重跑**：从第二次复跑起，MATLAB 侧必错。这不是 TL 实现问题，是**用例状态污染**。
2. **TL 的 `addpref` 不跨进程持久化**（P6 `ispref=0`）。这是与 MATLAB 的**真实行为差异**，但它是"TL 少了一项持久化能力"，且**当前没有任何用例断言它**（用例只在同一进程内 `addpref`+`getpref`）⇒ 这是**未覆盖的行为差异**，属"缺口登记"候选，不是本批 FAIL/WARN 的成因。

### 3.3 是"真差异"还是"runner 判定顺序缺陷"？——两者都不是

runner 原文（`tests\toolbox_compare.mjs:762-764`）：

```js
} else if (!ml.ok) {
    verdict = "WARN";
    detail = `MATLAB 报错：${ml.error}`;
```

- **不是判定顺序缺陷**：分支顺序没有错，ML 出错就该在"比数值"之前拦下。
- **是分桶语义缺陷**：`WARN` 的语义应为"双方都算出了、差异已知且可接受"；而"ML 侧根本没算出值"是**不可判**。把不可判塞进 WARN，后果有三：
  1. 把"用例不可重跑"伪装成"已知小差异"，**掩盖状态污染**；
  2. WARN 计数**随运行次数漂移**（每复跑一次，`addpref` 这 5 条继续 WARN，永远不自愈）；
  3. 同桶混放两类不可比的东西（23 条 ML-报错 vs 130 条数值差），让"WARN 153"这个数失去口径意义。

**建议（需 Leader/用户裁决，我不动 runner）**：把"ML 侧报错"独立成桶（如 `ML-ERROR` / `INVALID`），"用例不可重跑"另立标记；`addpref` 五条改用**每次运行唯一 group 名**或加 `rmpref` 清理。**注意**：这条建议会改 WARN/新桶的计数口径，**属口径变更，必须裁决后才能动**。

---

## 4. B 部分：10 条 FAIL 逐条分诊

> 通则：每条先给"`results.json` 记的 TL/ML 值"，再给"我独立复跑的值"，再定性。所有数值均为 `%0.17g` 输出。
> 复跑脚本 = `docs\review\2026-12-08-rerun-10fail-triage\probes\p*.m`；原始字节见 `raw\`；清单见 `raw\probe-manifest-15records.tsv`。

### 4.1 `zp2ss-normal-1` — 判：**用例口径缺陷（realization 逐元素比）**

- 用例：`z=[-1]; p=[-2;-3]; k=1; [A2,B2,C2,D2]=zp2ss(z,p,k)`；`compare=[A2,B2,C2,D2]`；`tol=1e-8`
- `results.json`：`A2 abs=3.551e+0 rel=7.101e-1; C2 abs=5.918e-1 rel=5.918e-1`
- **A 矩阵（列主序读数）**：TL `[-5,-6; 1,0]`（伴随型）；ML `[-5,-2.4494897427831783; 2.4494897427831779,0]`（带 `sqrt(|p1·p2|)=sqrt(6)` 的缩放型）
- **C**：TL `[1,1]`；ML `[1,0.40824829046386307]`。B、D 相同。
- **不变量复跑**（传递函数在 `s0=0.7 / s1=2.3` 的取值，相似变换下不变）：

| 量 | TL | MATLAB | 解析式 `k(s-z)/∏(s-p)` | TL−解析 |
|---|---|---|---|---|
| H(0.7) | 0.17017017017017011 | 0.17017017017017017 | 0.17017017017017014 | −2.8e-17 |
| H(2.3) | 0.14480035103115407 | 0.14480035103115402 | 0.14480035103115402 | +5.6e-17 |

**TL 与 MATLAB 之差**：H(0.7) **6.0e-17**、H(2.3) **5.6e-17**（相对量级 ~3e-16）。

- **结论**：两侧 `A,B,C` 逐元素不同，但**传递函数一致到 1e-16 量级**（TL 自己相对解析式的 `dH` 也是 ≤5.6e-17）。状态空间实现只在**相似变换意义下唯一**，逐元素断言 `A/B/C` 是**无效判据**。⇒ 不是数值缺陷（更不是转置/错位），是**断言选错对象**。
- **附带的客观差异（需裁决）**：TL 输出伴随型、MATLAB 输出缩放型。若兼容性要求"逐元素复刻 MATLAB 的 realization 形态"，那是**实现侧要求**；若只要求"同一系统的等价实现"，则本用例应改用不变量。**这条属兼容性口径决定，我不改断言、不判"应改实现"。**

### 4.2 `zp2ss-normal-2` — 判：**用例口径缺陷（realization 逐元素比）**

- 用例：`[A2,B2,C2,D2]=zp2ss([],[-1;-2],2)`；`tol=1e-8`
- `results.json`：`A2 abs=5.858e-1 rel=1.953e-1; C2 abs=5.858e-1 rel=4.142e-1`
- TL `A=[-3,-2; 1,0]`、`C=[0,2]`；ML `A=[-3,-1.4142135623730949; 1.4142135623730951,0]`、`C=[0,1.4142135623730949]`，`B=[1;0]`、`D=0` 相同
- 不变量：H(0.7) TL `0.43572984749455324` / ML `0.43572984749455335`（解析 `0.4357298474945534`）；H(2.3) TL `0.1409443269908387` / ML `0.14094432699083864`
- **结论**：同 4.1，`dH ≤1.7e-16`，等价实现。

### 4.3 `zp2ss-normal-3` — 判：**用例口径缺陷（realization 逐元素比）**

- 用例：`[A2,B2,C2,D2]=zp2ss([-1;-2],[-3;-4],1)`；`tol=1e-8`
- `results.json`：`A2 abs=8.536e+0 rel=1.219e+0; C2 abs=7.113e+0 rel=1.778e+0`
- TL `A=[-7,-12; 1,0]`、`C=[-4,-10]`；ML `A=[-7,-3.4641016151377553; 3.4641016151377539,0]`、`C=[-4,-2.8867513459481291]`；`B=[1;0]`、`D=1` 相同
- 不变量：H(0.7) TL `0.263944795859689` / ML `0.26394479585968955`（解析 `0.26394479585968944`）；H(2.3) 两侧同为 `0.42497753818508532/543`
- **结论**：同 4.1。

### 4.4 `zp2ss-boundary-5` — 判：**用例口径缺陷（realization 逐元素比）**

- 用例：`[A2,B2,C2,D2]=zp2ss([-1;-2;-3],[-4;-5;-6],1)`；`tol=1e-8`
- `results.json`：`A2 abs=1.200e+2 rel=1.091e+1; B2 abs=1.000e+0 rel=1.000e+0; C2 abs=1.096e+2 rel=1.827e+1`
- TL：`A=[-15,-74,-120; 1,0,0; 0,1,0]`、`B=[1;0;0]`、`C=[-9,-63,-114]`、`D=1`
- ML：`A=[-4,0,0; -3,-11,-5.4772255750516603; 0,5.4772255750516612,0]`、`B=[1;1;0]`、`C=[-3,-6,-4.3817804600413286]`、`D=1`
- 不变量：H(0.7) TL `0.094616503150540709` / ML `0.094616503150540598`（解析 `0.094616503150540682`）；H(2.3) TL `0.1970229253609348` / ML `0.19702292536093502`
- **结论**：`absErr` 高达 120 完全是**形态差**（一个伴随型 vs 一个 1 阶块+2 阶块），传递函数 **TL 与 ML 差 1.1e-16**（TL 相对解析式 ≤1.4e-16）。**不是精度问题、不是矩阵错位**，是断言对象错。

### 4.5 `glmfit-normal-1` — 判：**用例口径缺陷（设计矩阵秩亏，系数不唯一）**

- 用例：`X=[1 0;1 1;1 2;1 3;1 4;1 5]; y=[1 2 1 3 2 4]'; [b,dev]=glmfit(X,y,'normal')`；`tol=1e-6`
- **结构性事实**：`X` 的**第一列全为 1**，而 `glmfit` 默认再补一列截距 ⇒ 设计矩阵有两列**逐元素相同** ⇒ 秩 2 而非 3 ⇒ `b` 有无穷多解。
- `results.json`：TL `b=[0.47619047619047683, 0.47619047619047705, 0.48571428571428565]`、`dev=2.7047619047619049`；ML `b=[0, 0.95238095238095311, 0.48571428571428554]`、`dev=2.704761904761904`
- **可搬运性证明**：TL 的 `b(1)+b(2)=0.95238095238095388` = ML 的 `b(2)=0.95238095238095311`（差 7.7e-16）；`b(3)` 两侧相同 ⇒ 两侧是**同一个拟合**，只是截距在两列之间换了个分配方式。
- **预测值（唯一可比量）**：`eta=[1 X]b` —— TL `0.95238095238095388, 1.4380952380952396, 1.9238095238095252, 2.4095238095238107, 2.8952380952380965, 3.3809523809523823`；ML `0.95238095238095311, 1.4380952380952388, 1.9238095238095241, 2.4095238095238098, 2.8952380952380952, 3.3809523809523809` ⇒ **逐点一致到 ≤8e-16**。`dev` 差 9e-16。
- **MATLAB 自己承认这一点**：warning identifier = **`stats:glmfit:IllConditioned`**（ASCII，已复核；其中文警告正文因控制台编码不可直接引用，本报告不转述原文）。
- **结论**：不是实现缺陷；是**用例给了一个系数不可识别的模型**，却断言 `b` 逐元素。可比量 `eta`/`dev` 两侧一致。

### 4.6 `glmfit-normal-2` — 判：**用例口径缺陷（完全分离，系数无界）**

- 用例：`X` 同上（6×2，首列全 1）；`y=[0 0 1 1 1 1]'`；`'binomial'`；`tol=1e-6`
- `results.json`：`b abs=8.611e+1 rel=5.639e-1`；TL `b=[-66.60878871547969,-66.608788715479648,83.565149392440233]`、`dev=0`；ML `b=[0,-152.72007660408784,97.133644030141269]`、`dev=2.6645352591003757e-15`
- **MATLAB 自己判为完全分离**：warning identifier = **`stats:glmfit:PerfectSeparation`**（ASCII，已复核）。MATLAB 同时打印分离阈值（ASCII 部分可直接引用）：`XB<-7.01961: P=0` / `XB>-7.01961: P=1`。**注**：MATLAB 的中文警告正文经控制台编码后不可直接引用，本报告**不转述其原文**，只引 identifier 与阈值。
- **结论**：完美分离下 MLE **不存在**，`b` 可随停止规则取到任意大小（两侧取到的是分离射线上两个不同点）；`dev=0` 两侧一致（差别 2.7e-15）。断言 `b` 在本用例上**没有可比性** ⇒ 用例口径缺陷。

### 4.7 `glmfit-normal-3` — 判：**用例口径缺陷（设计矩阵秩亏，系数不唯一）**

- 用例：`X` 同上；`y=[1 1 2 3 5 8]'`；`'poisson'`；`tol=1e-6`
- `results.json`：`b abs=1.244e-1 rel=2.685e-1`；TL `b=[-0.12437263956767605,-0.12437263956767679,0.46328225857430272]`、`dev=0.11374314188366159`；ML `b=[0,-0.24874527913523906,0.46328225857427524]`、`dev=0.11374314188365948`
- 可搬运性：TL `b(1)+b(2)=-0.24874527913535283` ≈ ML `b(2)=-0.24874527913523906`（差 1.1e-13）；`b(3)` 相同；`eta` 逐点一致到 ≤1.1e-13；`dev` 差 2.1e-15
- MATLAB warning id = `stats:glmfit:IllConditioned`
- **结论**：同 4.5（截距在两列间重新分配），不是实现缺陷。

### 4.8 `glmfit-boundary-5` — 判：**用例口径缺陷（完全分离，系数无界）**

- 用例：`X=[1 0;1 1;1 2]; y=[0 0 1]'; [b,dev]=glmfit(X,y,'binomial')`；`tol=1e-6`
- `results.json`：`b abs=1.043e+2 rel=5.406e-1`；TL `b=[-88.58466673151473,-88.584666731514815,126.16198789528742]`、`dev=0`；ML `b=[0,-192.84299733591038,135.78411638995613]`、`dev=1.3322676295501878e-15`
- MATLAB warning id = `stats:glmfit:PerfectSeparation`（分离阈值 `XB<10.8332: P=0 / >10.8332: P=1`）
- **结论**：同 4.6。`dev≈0` 双方一致；`b` 无界不可比。

### 4.9 `fmincon-boundary-5` — 判：**用例口径缺陷（零梯度方向 + 停止容差），且 TL 精度优于 MATLAB**

- 用例：`fun=@(x)(x(1)-1)^2+(x(2)-2)^2; [x,fval,ef]=fmincon(fun,[0;0],[],[],[],[],[0;0],[1;1],[],[])`；`tol=1e-4`；`compare=[x,fval]`
- `results.json`：`x: abs=9.183e-4 rel=9.183e-4`（`fval` 未列 ⇒ 已在容差内）；TL `x=[1,1]`、`fval=1`；ML `x=[0.99908165967521478, 0.99999979999879629]`、`fval=1.0000012433513994`
- **先取真 MATLAB 真值**（本机 R2026a，独立复跑）：`x=0.99908165967521478, 0.99999979999879629`、`fval=1.0000012433513994`、`ef=1`、**梯度 `[-0.0018366806495704324, -2.0000004000024072]`**。MATLAB 另打印了停止说明，但其中文正文经控制台编码后不可直接引用 ⇒ 本报告**只用 `ef=1` 与上述数值**，不转述该说明。
- **解析事实**：真最小点在 `(1,1)`（`x2` 上界有效，梯度 -2；`x1` 上界恰好落在**无约束极小点**上，该分量梯度 **0**）。TL 复跑：`x=[1,1]`、`fval=1`、`ef=1`、梯度 `[0,-2]` —— **精确解**。
- 差异分解：`x` 的 9.183e-4 全部落在 **`x1`（零梯度方向）**；`x2` 只差 `2.0e-7`。把 `x1` 移动 `dx=9.1834e-4` 只让 `f` 增加 `dx² = 8.43e-7`（复跑实测 `f_at_1m9e-4 = 1.0000008433500978`）⇒ `fval` 差 1.24e-6 **远小于 tol 1e-4**，所以 `fval` 判 PASS 是对的。
- **结论**：① TL 不是算错——它比 MATLAB 更接近精确解；② MATLAB 停在 `OptimalityTolerance` 上，`x1` 方向因梯度为零而**不受约束**，逐元素比 `x` 在 tol=1e-4 下对**零梯度分量**没有判别力；③ 本格**只取证**，不改实现，也不涉及"空可行域那条"（另一格）。
- **建议（裁决用）**：`x` 的判据若限定在"有非零梯度的分量"或改比 `fval`+可行性，本格即不再 FAIL；**是否这样改属判据变更，需裁决，我不改 tol/用例。**

### 4.10 `lsqlin-boundary-5` — 判：**用例口径缺陷（设计矩阵秩 1，解不唯一）**；"边界退化"的假设不成立

- 用例：`C=ones(6,2); d=(1:6)'; [x,resnorm,r,ef]=lsqlin(C,d,[],[],[],[],[],[],[],[])`；`tol=1e-6`
- `results.json`：`x: abs=1.750e+0 rel=5.000e-1`；TL `x=[1.7499999999999993, 1.7500000000000007]`、`resnorm=17.5`；ML `x=[3.5000000000000013, 0]`、`resnorm=17.5`
- **秩的直证（复跑，两侧各自算）**：`C` 两列逐元素相等 ⇒ `col_equal=1`、`colmaxabs_diff=0`、`rank=1`；MATLAB warning identifier = **`MATLAB:rankDeficientMatrix`**（ASCII 已核；中文正文不可直接引用）。
- **解集**：法方程奇异 ⇒ 最优解集是整条直线 `x1+x2=3.5`。复跑用两条候选解验证：`[1.75;1.75]` 与 `[3.5;0]` 的 `resnorm` **都是 17.5**（TL 与 ML 各算一遍，结果相同）⇒ 两侧各自的 `x` 都是**合法最优解**，只是取点不同（MATLAB 取 basic 解、TL 取 min-norm 解）。
- **Leader 点名要查的"边界约束下解是否退化"——不成立**：本用例上下界传的是 `[]`（**无边界约束**），退化来源是**设计矩阵秩 1**，与边界约束无关。
- **结论**：`x` 在本用例**不唯一**，唯一可比量是 `resnorm`（两侧 17.5，逐位相同）。⇒ 用例口径缺陷，不是实现缺陷。若兼容性要求"多解时与 MATLAB 取同一点（basic 解）"，那是**解选择策略**要求，属另议，不在本单判。

---

## 5. 汇总表（10 条，一句一条，不合并）

| # | 用例 | 类别 | 一句话结论 | 关键证据 |
|---|---|---|---|---|
| 1 | `zp2ss-normal-1` | 用例口径 | A/B/C 逐元素不同但传递函数一致（TL−ML 6.0e-17），断言对象错 | `raw\P1_ZP2SS.*` |
| 2 | `zp2ss-normal-2` | 用例口径 | 同上（TL−ML 1.1e-16） | 同上 |
| 3 | `zp2ss-normal-3` | 用例口径 | 同上（TL−ML 5.5e-16） | 同上 |
| 4 | `zp2ss-boundary-5` | 用例口径 | absErr 120 是"伴随型 vs 分块缩放型"的形态差，传递函数 TL−ML 1.1e-16 | 同上 |
| 5 | `glmfit-normal-1` | 用例口径 | 设计矩阵两列同为 1（秩亏），`b` 不唯一；`eta`/`dev` 两侧一致到 8e-16；MATLAB 自警 `stats:glmfit:IllConditioned` | `raw\P2_GLMFIT.*`、`P7_MLWARNID` |
| 6 | `glmfit-normal-2` | 用例口径 | 完全分离（MATLAB 自警 `PerfectSeparation`），MLE 不存在、`b` 无界；`dev≈0` 一致 | 同上 |
| 7 | `glmfit-normal-3` | 用例口径 | 同 #5（秩亏，`eta` 一致到 1.1e-13） | 同上 |
| 8 | `glmfit-boundary-5` | 用例口径 | 同 #6（完全分离，`dev≈0` 一致） | 同上 |
| 9 | `fmincon-boundary-5` | 用例口径 | 差异全在**零梯度分量**；TL 给精确解 `fval=1`，MATLAB 停在容差上 `fval=1.00000124`；`fval` 差 1.24e-6 < tol 故 fval 已 PASS | `raw\P3_FMINCON.*` |
| 10 | `lsqlin-boundary-5` | 用例口径 | `C` 秩 1（两列相同），解集 `x1+x2=3.5`；`resnorm=17.5` 两侧相同，"边界退化"假设不成立（本例无边界） | `raw\P4_LSQLIN.*` |

**计数口径（必须与分母一起读）：10 条 FAIL 中**
- **真实现缺陷：0 条**
- **用例/口径缺陷：10 条**（其中 4 条 zp2ss 附带"输出形态与 MATLAB 不同"的兼容性议题；1 条 lsqlin 附带"多解取点策略"议题；1 条 fmincon 附带"TL 精度反而优于 MATLAB"的事实）
- **不可判：0 条**

---

## 6. 风险与阻塞

| # | 风险 | 影响 | 建议（不自行执行） |
|---|---|---|---|
| R1 | 10 条都是"断言选错对象"，若按报告的判据改动，**FAIL 计数会从 10 变 0** | 会改变本轮门禁口径与历史可比性 | **改判据必须用户/Leader 裁决**；本单只给取证，未改 tol/用例 |
| R2 | `addpref` 五条**每跑必 WARN**（MATLAB 偏好落盘 + 固定 group 名） | WARN 数随运行次数漂移，"WARN 153"不可跨轮比较 | 用例改唯一 group 名或加 `rmpref` 清理；**属用例改动，待裁决** |
| R3 | `WARN` 桶混放 23 条"ML 侧报错"（不可判）与 130 条"数值差"（真差异） | WARN 失去口径意义；本次只分诊了 `addpref` 5 条 | 建议新增 `ML-ERROR` 桶并重算口径；另 18 条（`control/initial` 5、`control/tfdata` 5、`datafun/sortrowsc` 5、`lsim`/`gmres`/`findpeaks` 各 1）**未分诊**，其中"TL 接受而 MATLAB 拒绝"方向可能相反（TL 过宽），**建议另立单** |
| R4 | TL `addpref` 不跨进程持久化（P6 `ispref=0`） | 与 MATLAB 语义不同且**无用例覆盖** | 登记为功能缺口候选；是否补实现属裁决 |
| R5 | zp2ss 输出形态与 MATLAB 不同（伴随型 vs 缩放型） | 依赖 `A/B/C` 具体元素的下游代码会不同 | 兼容性口径问题，**需裁决**"等价即可"还是"逐元素复刻" |
| R6 | 本报告不构成门禁口径变更 | 若被当成"已修好"使用会误判 | 引用时请连"10 条 = 0 实现缺陷 + 10 用例口径（待裁决）"一起引，不可只引"0 缺陷" |

---

## 7. 复现（命令原文，可重跑）

```bat
cd /d F:\软件开发\TensorLab

rem ---- A 部分：六桶独立复算（读 results.json，不碰 runner） ----
node tools\analysis\rerun_10fail_summarize.cjs

rem ---- B 部分：TL 侧（冻结副本；probe 见 probes\p*.m） ----
target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe run docs\review\2026-12-08-rerun-10fail-triage\probes\p1_zp2ss_invariant.m  --timeout-ms 120000
target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe run docs\review\2026-12-08-rerun-10fail-triage\probes\p2_glmfit_rankdef.m  --timeout-ms 120000
target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe run docs\review\2026-12-08-rerun-10fail-triage\probes\p3_fmincon_flatdir.m  --timeout-ms 120000
target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe run docs\review\2026-12-08-rerun-10fail-triage\probes\p4_lsqlin_rankdef.m  --timeout-ms 120000
target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe run docs\review\2026-12-08-rerun-10fail-triage\probes\p5_addpref_state.m  --timeout-ms 60000
target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe run docs\review\2026-12-08-rerun-10fail-triage\probes\p6_addpref_peek.m   --timeout-ms 60000

rem ---- B 部分：MATLAB 侧（同一批 probe，真值） ----
"D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" -batch "run('docs/review/2026-12-08-rerun-10fail-triage/probes/p1_zp2ss_invariant.m')"
"D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" -batch "run('docs/review/2026-12-08-rerun-10fail-triage/probes/p2_glmfit_rankdef.m')"
"D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" -batch "run('docs/review/2026-12-08-rerun-10fail-triage/probes/p3_fmincon_flatdir.m')"
"D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" -batch "run('docs/review/2026-12-08-rerun-10fail-triage/probes/p4_lsqlin_rankdef.m')"
"D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" -batch "run('docs/review/2026-12-08-rerun-10fail-triage/probes/p7_ml_warnids.m')"

rem ---- 原始字节采集（复现本报告 raw\ 的做法，示例一条） ----
node tools\analysis\capture_bytes.cjs --id P1_ZP2SS --side TL --label v2final-C6BAF980 ^
  --bin "target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe" --cwd "F:\软件开发\TensorLab" ^
  --outdir "docs\review\2026-12-08-rerun-10fail-triage\raw" --timeout 300 ^
  -- run "docs\review\2026-12-08-rerun-10fail-triage\probes\p1_zp2ss_invariant.m" --timeout-ms 120000

rem ---- 本报告三元组 ----
node tools\analysis\triplet.cjs docs\review\2026-12-08-rerun-10fail-triage\REPORT.md
```

**证据清单**：`raw\probe-manifest-15records.tsv`（15 条记录：`id / side / exit / out_bytes / out_sha256 / err_bytes / err_sha256`），原始字节 15 组 `.out.bin/.err.bin/.json`。
**探针清单**：`probes\p1_zp2ss_invariant.m`、`p2_glmfit_rankdef.m`、`p3_fmincon_flatdir.m`、`p4_lsqlin_rankdef.m`、`p5_addpref_state.m`、`p6_addpref_peek.m`、`p7_ml_warnids.m`、`h_hello.m`（`%0.17g` 通路冒烟）。

---

## 8. 结论

### 8.1 事实（measured）
1. `results.json`（6,298,855 B / `583BA4D0…B7128E2`）六桶 = 2,912 / 153 / 104 / 40 / 4 / 10，**合计 3,223 = 记录数**，函数分母 **458**；与 Leader 数字**逐桶一致**。
2. 10 条 FAIL 分布：`zp2ss` 4、`glmfit` 4、`fmincon` 1、`lsqlin` 1。
3. 4 条 `zp2ss`：传递函数在两侧一致到 **≤5.5e-16**（相对解析式 ≤4.4e-16）。
4. 4 条 `glmfit`：2 条秩亏（`stats:glmfit:IllConditioned`）、2 条完全分离（`stats:glmfit:PerfectSeparation`）；秩亏两条的 `eta` 一致到 ≤1.1e-13、`dev` 一致到 ≤2.1e-15；分离两条 `dev≈0` 双方一致（差 2.7e-15 / 1.3e-15）。
5. `fmincon`：TL `x=[1,1] fval=1`；MATLAB `x=[0.99908166,0.9999998] fval=1.00000124`；差异全在零梯度分量 `x1`，`fval` 差 1.24e-6（< tol 1e-4）。
6. `lsqlin`：`C` 秩 1（两列相同，MATLAB 自警 `MATLAB:rankDeficientMatrix`），`resnorm=17.5` 两侧相同，`x` 解集 `x1+x2=3.5`。
7. WARN 153 = **23 条 ML-报错型** + **130 条数值差型**；`addpref` 5 条属前者，根因是 MATLAB 偏好**跨进程落盘持久化** + 用例固定 group 名（复跑 P5A/P5B/P6 三格证据）。
8. TL `addpref` **不跨进程持久化**（`PEEK ispref=0`），MATLAB `ispref=1`。

### 8.2 推断（inferred，标出推理链）
1. 由 3/4/5（不变量一致、MATLAB 自警、TL 更优）推断：**这 10 条 FAIL 没有一条是"TL 算错"**；它们的共同点是"断言选了一个在数学上不唯一的量"（realization / 秩亏系数 / 分离系数 / 零梯度分量 / 多解 `x`）。
2. 由 7/8 推断：`addpref` 五条 WARN 的成因是**用例不可重跑**，而 runner 把"ML 侧报错"归 WARN 只是**掩盖**了这个事实（不是成因）。

### 8.3 不可判
1. `zp2ss` 是否必须**逐元素复刻** MATLAB 的 realization 形态——这是**兼容性口径**，无技术真值可判，须裁决。
2. `lsqlin` 多解时应取 basic 解还是 min-norm 解——**解选择策略**，须裁决。
3. `fmincon` 的 `x` 判据要不要排除零梯度分量——**判据设计**，须裁决。
4. 另外 18 条"ML 报错型 WARN"（`control/initial`、`tfdata`、`sortrowsc` 等）**未分诊**，本报告不给结论。

### 8.4 结论

**GO-WITH-RISK** —— A 部分已独立复算并与 Leader 逐桶对齐（无冲突），B 部分 10 条逐条给出结论：**0 条真实现缺陷 / 10 条用例与口径缺陷（含 3 个待裁决的口径议题）/ 0 条不可判**。风险在于：这 10 条的"修法"全部落在**判据/用例/兼容性口径**上，须由 Leader 与用户裁决后才能动，本单未改任何 runner / 用例 / tol / 实现。

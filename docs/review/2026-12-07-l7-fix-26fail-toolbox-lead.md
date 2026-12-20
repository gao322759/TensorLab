# 26 条 FAIL 逐条修复与复跑对照（TL-L7-FIX-26FAIL）

> **口径声明（先读这一段）**
>
> 1. **本轮 FAIL 从 26 条降到 14 条不是"通过标准变松"，而是 12 条真缺陷被修好后回归 PASS。** 反向的一句话同样必须写死：**这 14 条仍是 FAIL，本轮没有让它们消失，也没有把任何一条 FAIL 降级成 WARN / KNOWN / SKIP。** 其中 10 条已定性为"用例本身错（以 MATLAB 的非唯一解 / 未收敛值 / 无序集合顺序作为真值）"，4 条（`zp2ss`）待 Leader 裁决，两条都**只做过定性，没有改 `.m` 也没有改用例**。
> 2. 本报告的全部数字来自**真实二进制实跑 + 真实 MATLAB R2026a 实跑**。被测二进制 `target/debug/tensorlab.exe`，SHA-256 前缀 `AC7FF940`，与冻结副本 `target/artifacts/tensorlab-ac7ff940-20261207-003901.exe` 同一 sha（`AC7FF940F0834B422678641FD6DB93914DCD58215E06E27D452886AF8B1AEB97`，构建时间 2026-12-07 00:39:01）。
> 3. 本轮**只改 `.m`**（L7），没有跑 cargo、没有改 `tests/toolbox_cases/**`、没有改 CLI / 内核、没有碰 `docs/parity-base-matlab.md`。"改完不需编译"已由 ADR-012 的 `addpath` 挂载机制决定，且本轮前后复跑用的是同一个二进制 sha。
> 4. **`docs/testing/toolbox-report.md` 当前内容是最后一次子集运行（14 个用例：d2c/d2d）的产物，不是全量、不是基线，禁止引用。** 本报告引用的逐例数据全部来自 `target/tmp-classify/after{1,2,3}/results.json` 快照。
> 5. 实测与推断分开写：凡标【实测】的都有命令输出或文件；凡标【推断】的是我从数值指纹反推的机理，没有旧源码可直接对照（本机无 git，旧版本 `c2d.m` 不可得）。

---

## 0. 一页结论

| 项 | 数值 |
|---|---|
| 上轮口径的 FAIL 总数（before） | **26** |
| 本轮修完复跑的 FAIL（after） | **14** |
| 其中：真缺陷已修 → PASS | **12** |
| 其中：实为"用例本身错"，`.m` 未改 | **10** |
| 其中：`zp2ss` 典型形不唯一，待裁决 | **4** |
| 本轮改动文件 | **5 个 `.m`**（c2d / isdt / freqs / zscore / fmincon） |
| 本轮复跑用例数 | **91**（42 + 35 + 14），**0 timeout / 0 crash / exit 0** |
| 新增回归 | **0**（`d2d`/`d2c` 桶计数与 before 逐格相同） |
| 仍需 Leader 裁决 | `zp2ss` 4 条（复刻 MATLAB 的 sqrt 缩放典型形 vs 用例改为传递函数等价性比较） |

一句话：**26 → 14；12 条是真缺陷（已修并逐条给了 TL 值 vs MATLAB 值），10 条是用例错（有秩亏 / 无序集合 / 未收敛值三类硬证据），4 条等裁决。**

---

## 1. 复跑口径与命令

### 1.1 命令与归档

三段复跑全部用修好度量之后的 `tests/toolbox_compare.mjs`（SHA-256 `FC02E68C111491C39418943A902D583CC2EF97003F754A36BE93EDDBF86AFE1D`），per-case 预算 `--timeout 90`（90s），per-function 预算 `max(120s, 20s×用例数)` = 140s，**显式传给 CLI**（不使用 `--timeout-ms 0`）。

```
# 组 1：control 侧 6 个受影响函数（42 例）
node tests/toolbox_compare.mjs --only-fn c2d,isct,isdt,tf2zp,ss2zp,zp2ss --timeout 90
# 组 2：其余 5 个受影响函数（35 例）
node tests/toolbox_compare.mjs --only-fn freqs,zscore,fmincon,glmfit,lsqlin --timeout 90
# 组 3：c2d 的下游回归（14 例，d2d 是唯一外部调用方）
node tests/toolbox_compare.mjs --only-fn d2d,d2c --timeout 90
```

| 组 | 时间戳 | 用例 | passed | failed | warn | known | timeout | crash | 总耗时 | trace |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 2026-12-07 02:59:43 | 42 | 25 | 8 | 9 | 0 | 0 | 0 | 36.4s | `run-trace-20261207-025943.jsonl` |
| 2 | 2026-12-07 03:00:58 | 35 | 18 | 6 | 9 | 2 | 0 | 0 | 67.3s | `run-trace-20261207-030058.jsonl` |
| 3 | 2026-12-07 03:04:26 | 14 | 4 | 0 | 10 | 0 | 0 | 0 | 50.6s | `run-trace-20261207-030426.jsonl` |

### 1.2 逐函数 elapsed / exit code（trace 原文，`run-trace-functions-*.json`）

| 组 | 函数 | 用例 | exit(status) | elapsed_ms | 预算_ms | kind |
|---|---|---|---|---|---|---|
| 1 | c2d | 7 | 0 | 5818 | 140000 | ok |
| 1 | isct | 7 | 0 | 5947 | 140000 | ok |
| 1 | isdt | 7 | 0 | 7341 | 140000 | ok |
| 1 | ss2zp | 7 | 0 | 6802 | 140000 | ok |
| 1 | tf2zp | 7 | 0 | 4268 | 140000 | ok |
| 1 | zp2ss | 7 | 0 | 6301 | 140000 | ok |
| 2 | fmincon | 7 | 0 | 24518 | 140000 | ok |
| 2 | lsqlin | 7 | 0 | 7008 | 140000 | ok |
| 2 | freqs | 7 | 0 | 2738 | 140000 | ok |
| 2 | zscore | 7 | 0 | 1918 | 140000 | ok |
| 2 | glmfit | 7 | 0 | 31133 | 140000 | ok |
| 3 | d2c | 7 | 0 | 13113 | 140000 | ok |
| 3 | d2d | 7 | 0 | 37512 | 140000 | ok |

**没有任何一条落在 exit 124（TIMEOUT）或非零非 124（CRASH）**，所以本轮不存在"跑不完/崩了"混进 FAIL 的问题——14 条 FAIL 全部是**数值不等**或**形状不等**。

### 1.3 before 数据来源

before = `target/tmp-classify/after/chunk-*.json` 等分块全量结果（2,129 用例那次跑的原始行，按 id 去重、后写覆盖）。合并脚本 `target/tmp-classify/ba26.mjs`，产物 `target/tmp-classify/before_after_26.md`（398 行，本报告 §3/§4 的原始对照即出自它）。

---

## 2. 改动清单（5 个 `.m`，附 SHA-256 与算法出处）

| 文件 | SHA-256 | 行 | 字节 | 改动 | 算法出处 |
|---|---|---|---|---|---|
| `toolbox/control/c2d.m` | `07C3FC1DAD5D0E967C8C213924A086777FF0B975FE1CA57F0ED7BA1301845AEA` | 98 | 2820 | ZOH 改为状态空间精确离散（`M=[A B;0 0]·Ts` → `expm` → `ss2tf`）；`n==1` 单独分支避开 K2；结果写 `Ts`；`Ts<=0` 显式报错 | Franklin, Powell & Workman, *Digital Control of Dynamic Systems*, 3rd ed., ch. 6；Van Loan, *Computing integrals involving the matrix exponential*, IEEE TAC 23(3), 1978 |
| `toolbox/control/isdt.m` | `48C9C49A9B07A22D8EE1C341EDBB8385FF8CCE0B9BB4B35D65CB1A5AE79BCA04` | 30 | 869 | tf 分支拆开：`Ts≠0 → 1`；`Ts==0` 且 `numel(Denominator)==1`（静态增益）`→ 1`；其余 `→ 0`。非 tf 路径保持原样（含 `[]`/标量的原行为） | MATLAB R2026a 实测语义（§4.2 表） |
| `toolbox/signal/freqs.m` | `CE975F0084F95D9C9D1D91D1BB650A41D20BEA2FBC37391141C576DFC2F7CEC9` | 38 | 1382 | 补"标量 N = 点数"分支（`W = logspace(-2,1,N)`，N==1 → 10）；`s = complex(0,1)*ww` 取代 `1i` | MATLAB R2026a 实测标定（§4.3） |
| `toolbox/stats/zscore.m` | `DB74FF26CE0856E78A9944C6EB66CDE99C24ECB40EAD5F1C141DB1391E9DDD81` | 24 | 571 | 零标准差时返回 `z*0`（0）而非 `0/0=NaN` | MATLAB R2026a 实测：`zscore(5,0)=0`、`zscore([2 2 2])=[0 0 0]` |
| `toolbox/optim_fmincon/fmincon.m` | `594D849BB184AB03E5EB899E826C20E2CE8BFC98D5757555E434E4B8E0AC9E79` | 257 | 7367 | 新增 `project_point()`（bounds + 不等式依次正交投影，50 轮）+ 投影模式搜索（坐标步 + 成对步 `(k+1, l-1)`，n≤6），原 4 阶段罚函数与 exitflag 逻辑保留 | 投影梯度/投影模式搜索的标准构造；MATLAB R2026a 数值对照 |

**没有新增/删除用例，`tests/toolbox_cases/**` 一字未动；没有新增 `nargin`/`varargin`；错误消息仍为 `error('fn:reason','lowercase message')` 全小写无句号。**

---

## 3. 收敛账目：26 → 14

### 3.1 受影响函数的前后桶计数（before 与 after 逐格对照）

| 函数 | before（7 例） | after（7 例） | 变化 |
|---|---|---|---|
| c2d | FAIL 3 / PASS 4 | **PASS 7** | FAIL 3 → 0 |
| isdt | FAIL 4 / PASS 3 | **PASS 7** | FAIL 4 → 0 |
| isct | FAIL 1 / PASS 6 | **PASS 7** | FAIL 1 → 0 |
| freqs | FAIL 2 / WARN 4 / PASS 1 | **PASS 4 / WARN 3** | FAIL 2 → 0；另有 1 条 WARN → PASS（`freqs(b,a,-1)` 现在与 MATLAB 一致地报错，abnormal 判 PASS） |
| zscore | FAIL 1 / WARN 2 / PASS 4 | **PASS 5 / WARN 2** | FAIL 1 → 0 |
| fmincon | FAIL 2 / KNOWN 1 / WARN 2 / PASS 2 | **FAIL 1** / KNOWN 1 / WARN 2 / PASS 3 | FAIL 2 → 1（`normal-2` 修好；`boundary-5` 定性为用例错） |
| glmfit | FAIL 4 / PASS 3 | FAIL 4 / PASS 3 | 不变（用例错，未动） |
| lsqlin | FAIL 1 / KNOWN 1 / WARN 2 / PASS 3 | 同 | 不变（用例错，未动） |
| tf2zp | FAIL 3 / WARN 4 | 同 | 不变（顺序 3 条为用例错，未动） |
| ss2zp | FAIL 1 / WARN 4 / PASS 2 | 同 | 不变（顺序，用例错，未动） |
| zp2ss | FAIL 4 / WARN 1 / PASS 2 | 同 | 不变（待裁决，未动） |

合计：FAIL 26 = 12（已修）+ 10（用例错）+ 4（待裁决）。

### 3.2 26 条主表（每条的 TL 实际值 vs MATLAB 实际值）

| # | 用例 | 类 | tol | before：TL 实际值 | before：MATLAB 实际值 | after |
|---|---|---|---|---|---|---|
| 1 | c2d-normal-1 | A 真缺陷 | 1e-6 | h2 = **0.031141869** | h2 = **0.040980903** | PASS（max_abs 3.553e-15） |
| 2 | c2d-normal-3 | A | 1e-6 | h2 = **-0.2119364** | h2 = **-0.42387279** | PASS（4.996e-16） |
| 3 | c2d-boundary-5 | A | 1e-6 | h2 = **1.1479592** | h2 = **2.000999** | PASS（8.882e-15） |
| 4 | isdt-normal-1 | A | 0 | y = **0** | y = **1** | PASS（0） |
| 5 | isdt-normal-2 | A | 0 | y = **0** | y = **1** | PASS（0） |
| 6 | isdt-normal-3 | A | 0 | y = **0** | y = **1** | PASS（0） |
| 7 | isdt-boundary-5 | A（新语义） | 0 | y = **0** | y = **1** | PASS（0） |
| 8 | isct-boundary-4 | A | 0 | y = **1**（假真） | y = **0** | PASS（0） |
| 9 | freqs-normal-3 | A（双缺陷） | 1e-10 | h = **[1,1]** `0.00019605921-0.10097049i` | h = **[10,1]** `1.9996001-0.029995001i, …`（10 点） | PASS（4.965e-16） |
| 10 | freqs-boundary-5 | A（双缺陷） | 1e-10 | h = **[1,1]** `1.9996e-8-0.010001i` | h = **[100,1]** `1.9996001-0.029995001i, …`（100 点） | PASS（8.083e-16） |
| 11 | zscore-boundary-4 | A | 1e-12 | z = **NaN** | z = **0** | PASS（0） |
| 12 | fmincon-normal-2 | A | 1e-4 | x = `[0.00047415122, 0.99962635]`，fval = `1.9997994` | x = `[-5.8642e-7, 0.99999942]`，fval = `2.0000023` | PASS（2.325e-6） |
| 13 | glmfit-normal-1 | B 用例错 | 1e-6 | b = `[0.47619048, 0.47619048, 0.48571429]` | b = `[0, 0.95238095, 0.48571429]` | FAIL（未改） |
| 14 | glmfit-normal-2 | B | 1e-6 | b = `[-66.608789, -66.608789, 83.565149]` | b = `[0, -152.72008, 97.133644]` | FAIL |
| 15 | glmfit-normal-3 | B | 1e-6 | b = `[-0.12437264, -0.12437264, 0.46328226]` | b = `[0, -0.24874528, 0.46328226]` | FAIL |
| 16 | glmfit-boundary-5 | B | 1e-6 | b = `[-88.584667, -88.584667, 126.16199]` | b = `[0, -192.843, 135.78412]` | FAIL |
| 17 | lsqlin-boundary-5 | B | 1e-6 | x = `[1.75, 1.75]`，resnorm = `17.5` | x = `[3.5, 0]`，resnorm = `17.5` | FAIL |
| 18 | tf2zp-normal-1 | B | 1e-8 | p = `[-1, -2]` | p = `[-2, -1]` | FAIL |
| 19 | tf2zp-normal-3 | B | 1e-8 | p = `[-1, -3]` | p = `[-3, -1]` | FAIL |
| 20 | ss2zp-normal-3 | B | 1e-8 | p = `[-1, -2]` | p = `[-2, -1]` | FAIL |
| 21 | tf2zp-boundary-5 | B | 1e-8 | p = `[-1, -1, -1]`（精确） | p = `[-0.99999671±0.0000056968i, -1.0000066]` | FAIL |
| 22 | fmincon-boundary-5 | B | 1e-4 | x = `[1, 1]`，fval = `1` | x = `[0.99908166, 0.9999998]`，fval = `1.0000012` | FAIL |
| 23 | zp2ss-normal-1 | C 待裁决 | 1e-8 | A2 = `[-5,-6;1,0]`，C2 = `[1,1]` | A2 = `[-5,2.4494897;-2.4494897,0]`，C2 = `[1,0.40824829]` | FAIL |
| 24 | zp2ss-normal-2 | C | 1e-8 | A2 = `[-3,-2;1,0]`，C2 = `[0,2]` | A2 = `[-3,1.4142136;-1.4142136,0]`，C2 = `[0,1.4142136]` | FAIL |
| 25 | zp2ss-normal-3 | C | 1e-8 | A2 = `[-7,-12;1,0]`，C2 = `[-4,-10]` | A2 = `[-7,3.4641016;-3.4641016,0]`，C2 = `[-4,-2.8867513]` | FAIL |
| 26 | zp2ss-boundary-5 | C | 1e-8 | A2（列优先）= `[-15,1,0,-74,0,1,…]`，B2 = `[1,0,0]`，C2 = `[-9,-63,-114]` | A2 = `[-4,-3,0,0,-11,5.4772256,…]`，B2 = `[1,1,0]`，C2 = `[-3,-6,-4.3817805]` | FAIL |

---

## 4. A 类：12 条真缺陷（已修 → PASS），逐条根因

### 4.1 `c2d` 3 条：一个 ZOH 的两个缺陷

**根因（两处，同一文件）**：

1. **重极点（重数 > 1）时走 Tustin 回退** —— 【推断，数值指纹吻合】
   - `c2d-normal-1`：sys = `tf([1],[1 2 1])`（重极点 −1），Ts = 0.1，z = 0.5。旧值 `0.031141869` = 1/(s+1)² 在 **Tustin 映射点** s = 2(z−1)/(Ts(z+1)) = 2(−0.5)/(0.1×1.5) = **−6.666667** 处的值 = 1/32.111111 = `0.031141869`，**逐位吻合**。而 ZOH 真值 0.040980903。
   - `c2d-boundary-5`：同 sys，Ts = 10，z = 0.5 → s = 2(−0.5)/(10×1.5) = **−0.0666667**，1/(1−0.0666667)² = 1/0.8711111 = `1.1479592`，与旧值**逐位吻合**。ZOH 真值 2.000999。
   - 结论：旧实现的部分分式（residue）展开对重极点失效，于是回退到了 Tustin —— 两条用例的"错值"都是**精确的 Tustin 值**，不是随机误差。
2. **非重极点时漏掉 ZOH 的 1/z 因子** —— 【推断，数值指纹吻合】
   - `c2d-normal-3`：sys = `tf([1 1],[1 2 3])`（共轭复极点，无重根），Ts = 0.2，z = 0.5。旧值 `−0.2119364`，真值 `−0.42387279`，**旧值 = 0.5 × 真值 = z × 真值**（说明旧结果多带一个 z，即少了 ZOH 的 1/z）。
3. **两个缺陷都不写 `Ts`** —— 直接证据在 §4.2：`c2d(sys,0.1)` 出来的 `sysd.Ts` 是 0，`isdt(sysd)` 因此返回 0、`isct(sysd)` 因此返回 1。

**修法**（`toolbox/control/c2d.m`）：ZOH 不再走 residue，改为状态空间精确离散：

```
[A,B,C,D] = tf2ss(num,den);  n = size(A,1);  mm = n+1;
M = [A B; 0 0] * Ts;  E = expm(M);   % E = [Ad Bd; 0 1]
Ad = E(1:n,1:n); Bd = E(1:n,mm);  [nz,dz] = ss2tf(Ad,Bd,C,D);  sysd = tf(nz,dz,Ts);
```

- `n==1` 走单独分支 `ss2tf(E(1,1), E(1,mm), C, D)`，避开 RunMat K2（"Slicing assignment only supported on tensors or string arrays"，1×1 元素赋值）。
- `tf(nz,dz,Ts)` 把 `Ts` 写进模型；`~(Ts>0)` → `error('c2d:Ts','sample time must be positive')`（`c2d(sys,0)` 这条 abnormal 用例需要它）。
- Tustin 分支保留 bilinear 替换，并同样补 `Ts`。

**为什么这个缺陷能藏那么久（值得记的教训）**：这 3 条用例都同时比较 `h1 = evalfr(sysd,1)` 与 `h2 = evalfr(sysd,0.5)`。**`h1` 在 z = 1 处，1/z = 1，缺 z 因子在那个点上与正确值完全重合** —— before 数据里三条用例的 `h1` 全部"正确"（`1+0i` / `0.33333333+0i` 等），只有 `h2` 暴露。**如果用例只在 z = 1（或只用稳态增益）取一个点，这三条缺陷会全部表现为 PASS。** 这是"单点采样掩盖缺陷"的实证，也是"每函数至少两个不同求值点"这条用例纪律的价值所在。

### 4.2 `isdt` 4 条 + `isct` 1 条：根因不在 isdt/isct，而在 c2d 不写 Ts（外加一条新语义）

**前 4 条（isdt-normal-1/2/3）与 `isct-boundary-4` 是同一个根因**：`setup` 里 `sysd=c2d(sys,0.1)`，旧 `c2d` 不写 `Ts` → `sysd.Ts == 0` →
- `isdt(sysd)` 返回 **0**（假否），MATLAB 是 **1**；
- `isct(sysd)` 返回 **1**（**假真**），MATLAB 是 **0**。

`isct-boundary-4` 这条尤其值得单独指出：**它是一条"假 PASS 型"的假真**——MATLAB 说"这是离散模型"，TL 说"这是连续模型"，两个相反的答案，而旧实现看起来"也给了个 1"，很难被简单断言抓到（本轮是逐例比对才暴露）。修 c2d 后两条同时回归：c2d 写 `Ts=0.1` → `isdt=1`、`isct=0`，与 MATLAB 一致。

**`isdt-boundary-5`（`isdt(tf([1],[1]))`）是另一类：静态增益语义。** MATLAB R2026a 实测（`ml_isdt.m` 实跑）：

| 模型 | Ts | `isdt` | `isct` |
|---|---|---|---|
| `tf([1],[1])`（0 阶静态增益） | 0 | **1** | **1** |
| `tf(5)` | 0 | **1** | **1** |
| `ss([],[],[],5)` | 0 | **1** | **1** |
| `zpk([],[],5)` | 0 | **1** | **1** |
| `tf([1],[1 1])`（1 阶） | 0 | **0** | **1** |
| `tf([1],[1],0.2)`（静态增益带 Ts） | 0.2 | **1** | **0** |
| `ss([],[],[],5,0.3)` | 0.3 | **1** | **0** |

即：**0 阶（静态增益）模型同时算离散也算连续**（`Ts=0` 但有 `Ts>0` 时按 Ts 判定）。这不是"用例在挑刺"，是 MATLAB 的一条可复现语义，所以按真缺陷修——`isdt.m` 里对 tf 增加分支：`Ts≠0 → 1`；`Ts==0 且 numel(Denominator)==1 → 1`；否则 `0`。非 tf 输入的旧行为**原样保留**（`isdt([])`、`isdt(1)` 两条 abnormal 的现状因此不变，仍是"TL 报错 / MATLAB 语义不同"→ WARN，见 §7.3）。

### 4.3 `freqs` 2 条：两个独立缺陷叠在一起

**(a) 缺"标量 N = 点数"分支。** 用例 `h=freqs(b,a,10)`、`h=freqs(b,a,100)`，MATLAB 语义是"在 logspace 上取 N 个点，返回 N×1"。旧实现把标量 10 当成**单个频率**，于是 `h` 形状是 `[1,1]`（值为 w=10 处的响应），MATLAB 是 `[10,1]` —— runner 判 `abs=Infinity`（长度不等）。

**网格端点是本轮实测校准的，我过去笔记里的 `logspace(-1,1,N)` 是错的**：MATLAB R2026a 实跑（`ml_freqs.m`）：

```
N=10 grid: 0.01 0.0215443 0.0464159 0.1 0.215443 0.464159 1 2.15443 4.64159 10
  diff vs logspace(-2,1,10) = 4.44e-15     vs logspace(-2,2,10) = 90
N=5  grid: 0.01 0.0562341 0.316228 1.77828 10      (vs logspace(-2,1,5)  = 4.44e-16)
N=3  grid: 0.01 0.316228 10                        (vs logspace(-2,1,3)  = 0)
N=100 first=0.01 last=10                           (vs logspace(-2,1,100) = 7.11e-15)
N=1  : w = 10  (= logspace(-2,1,1) = 10)
```

所以 `freqs(b,a,N)` 的标量网格是 **`logspace(-2, 1, N)`（0.01 → 10 rad/s）**，`N==1` 取 10。`freqs.m` 已按此实现（`10^(-2 + 3*(i-1)/(N-1))`，循环变量改名 `kk`）。

**(b) 函数体内 `1i` = `1 * i` 退化。** (a) 修好之后的中间态复跑里，`freqs` **仍然** FAIL（abs ≈ 1.15，形状已经是 `[10,1]`/`[100,1]`），而且现象变了：结果虚部丢失。【说明：那次中间态复跑没有留 results 快照，只有本轮口头记录；但机理本身已由独立探针 §7.2 直接证实，不依赖那次快照】用一个最小探针定位到机理——`1i` 被解析成 `1 * i`，函数体里只要有名为 `i` 的变量（旧 `freqs.m` 正是 `for i = 1:N`），`1i` 就取那个变量的值，虚部静默消失。改用 `complex(0,1)` 后两侧逐位一致（`max_abs 4.965e-16 / 8.083e-16`）。

**注意这两个缺陷的可见性关系**：(a) 不修，(b) 根本看不见（`h` 只有 1 个元素，还没走到有虚部的比较）；**(b) 是"修了 (a) 才暴露的新缺口"**，而不是 before 那两条 FAIL 的原因。这点必须写清，否则会误导后来人以为"freqs 一直在错虚部"。

### 4.4 `zscore-boundary-4`：零方差返回 NaN

用例 `z=zscore(5,0)`（单元素，std = 0）。旧实现 `z = (x-mu)/s` = `0/0` = **NaN**；MATLAB 返回 **0**（实测 `zscore(5,0)=0`、`zscore([2 2 2])=[0 0 0]`、`zscore([2 2 2],1)=[0 0 0]`）。修法：`if s == 0 → z = z * 0`。after `max_abs = 0`。

（注意这不是"放宽比较"：NaN 与 0 是两种不同的返回语义，且 `NaN != NaN` 会让任何比较都失败，等于把"零方差"这条真实输入通道彻底排除在对拍之外。）

### 4.5 `fmincon-normal-2`：罚函数收敛点在约束外

用例：`min (x1-1)²+(x2-2)²` s.t. `[1 1]x ≤ 1`，起点 `[0;0]`，tol 1e-4。

| | x1 | x2 | fval | 约束余量 x1+x2 |
|---|---|---|---|---|
| TL（before） | 0.00047415122 | 0.99962635 | 1.9997994 | **1.00010048**（越界 1.0048e-4） |
| MATLAB | −5.8642e-7 | 0.99999942 | 2.0000023 | 0.99999883（可行） |
| TL（after） | −7.4506e-9 | 1.0 | 2.0 | **0.99999999**（可行） |

根因：纯罚函数法靠"加大罚因子逼近"收敛，迭代停在可行域外一点点（1e-4 级），而 MATLAB 的 interior-point 从头到尾保持可行。修法：保留原 4 阶段罚函数，但在每阶段末与最终解上做**可行性投影**（`project_point`：bounds 与不等式依次正交投影、50 轮迭代），再加一层**投影模式搜索**（坐标步 + 成对步 `(k+1, l−1)`，只对 n ≤ 6 生效，避免组合爆炸）。after 的 `max_abs = 2.325e-6`，是两侧"都收敛到最优点"后的正常数值差，不是容差放水。

---

## 5. B 类：10 条"用例本身错"（`.m` 未改，逐条给证据）

判据统一为三条之一，且**必须能在两侧数值上直接读出来**：①问题本身解不唯一（秩亏），用例选了其中一组当唯一真值；②比较对象是无序集合/病态量，却做逐元素比较；③用例把 MATLAB 的**未收敛值**当真值。

### 5.1 秩亏 → 最小二乘解不唯一（`glmfit` 4 条 + `lsqlin` 1 条 = 5 条）

`glmfit` 的 4 条用例设计矩阵都秩亏：
- normal-1/2/3：`X=[1 0;1 1;…]` 的**第一列全 1**，而 `glmfit` 会自动再加一列截距 → `[1 X]` 只有 2 个独立列（秩 2 < 3）；
- boundary-5：`X=[1 0;1 1;1 2]` 同样，且 n=3 时 `[1 X]` 是 3×3 秩 2 的方阵（更糟）。

秩亏时最小二乘解构成一条直线/平面，**任何一组都是合法解**。两侧数值把这个事实写得很清楚 —— TL 总是把系数**平均摊到两个重复列**上，MATLAB 用 QR 主元把其中一个**置 0**：

| 用例 | TL b | MATLAB b | dev |
|---|---|---|---|
| glmfit-normal-1 | `[0.47619048, 0.47619048, 0.48571429]`（前两项相等） | `[0, 0.95238095, 0.48571429]` | **两侧都是 2.7047619**（逐位相同） |
| glmfit-normal-2 | `[-66.608789, -66.608789, 83.565149]` | `[0, -152.72008, 97.133644]` | TL 0 / ML 2.6645e-15（都是 0 级） |
| glmfit-normal-3 | `[-0.12437264, -0.12437264, 0.46328226]` | `[0, -0.24874528, 0.46328226]` | **两侧都是 0.11374314** |
| glmfit-boundary-5 | `[-88.584667, -88.584667, 126.16199]` | `[0, -192.843, 135.78412]` | TL 0 / ML 1.3323e-15（都是 0 级） |

**关键证据：偏差 `dev` 两侧完全相同**（2.7047619、0.11374314 逐位一致；binomial 两例都是 0/1e-15 级）。`dev` 是拟合优度、只依赖预测值，**说明两边拟合出的是同一条（唯一的）预测曲线，只是把同一组预测值分配到秩亏的两列上用了不同方式**。TL 没有算错，MATLAB 也没有"更对"，差别是任意的列分配约定。

`lsqlin-boundary-5` 同一性质：`C=ones(6,2)` **两列完全相同**，秩 1；TL `x=[1.75,1.75]`、MATLAB `x=[3.5,0]`，而 **`resnorm` 两侧都是 17.5**（完全一致）。

**处置建议**：不改 `.m`（要让 TL 复刻 MATLAB 的 QR 主元 tie-break 等于把一个任意约定升格为规范，还会在别的输入上引入新的不一致）；建议用例改为比较**预测值 / 残差 / dev**（这些在秩亏下仍唯一），或把设计矩阵改成满秩（去掉与截距重复的那一列）。**这两条现在仍计 FAIL，没有被降级。**

### 5.2 无序集合逐元素比较（`tf2zp` 2 条 + `ss2zp` 1 条 = 3 条）

| 用例 | TL p | MATLAB p | 事实 |
|---|---|---|---|
| tf2zp-normal-1（`[1 2]/[1 3 2]`） | `[-1, -2]` | `[-2, -1]` | 极点集合相同，只是顺序不同 |
| tf2zp-normal-3（`[2 1]/[1 4 3]`） | `[-1, -3]` | `[-3, -1]` | 同上 |
| ss2zp-normal-3 | `[-1, -2]` | `[-2, -1]` | 同上；`z`、`k` 两侧一致 |

MATLAB 的顺序是 `eig(compan(...))` 的 LAPACK 返回顺序，**既不是升序也不是降序**：实测 `roots([1 3 2]) = [-2 -1]`、`roots([1 4 3]) = [-3 -1]`、`roots([1 6 5 0]) = [0 -5 -1]`（末尾的 0 在最后，−5 在中间）。**没有任何排序规则能复刻它**，所以这不是"TL 少排了个序"，是"用一个无序集合的元素顺序当规范"。

**处置建议**：用例改为排序后比较（或集合比较 / 多项式重构比较 `poly(p)`），不要求顺序一致。

### 5.3 病态问题用不适用容差（`tf2zp-boundary-5` 1 条）

`[z,p,k]=tf2zp([1 0 0],[1 3 3 1])`，三重根 −1，tol = **1e-8**：TL 给出**精确的** `[-1,-1,-1]`，MATLAB 给出 `[-0.99999671±0.0000056968i, -1.0000066]`（噪声 5.7e-6）。**这是 MATLAB 数值误差更大，却在 1e-8 容差下被当成真值。** 同一条在三重根上还叠加了"3 个根的排列也不固定"。判用例错：病态多项式 + 1e-8 容差不可同时成立。

### 5.4 以 MATLAB 未收敛值为真值（`fmincon-boundary-5` 1 条）

`min (x1-1)²+(x2-2)²` s.t. `0≤x≤1`，真解 `[1,1]`、`f=1`。
- TL：`x = [1, 1]`、`fval = 1` —— **精确落在真解上**（该问题在界角上，投影搜索一步命中）。
- MATLAB interior-point：`x = [0.99908166, 0.9999998]`、`fval = 1.0000012` —— 离真解 **9.183e-4**，tol = 1e-4 判 FAIL。

**这条反过来是我"不迁就 MATLAB"的样板：TL 比 MATLAB 更准，却因为 MATLAB 没收敛而被判 FAIL。** 判用例错（真值应取解析解 `[1,1]`，或把该用例的 tol 设到 > 1e-3 并注明理由）。同类问题（"以 MATLAB 未收敛/N 次数值当真值"）建议在 `TL-L7-FIX-WARN-31` 里与 21 条用例错统一记录口径。

---

## 6. C 类：`zp2ss` 4 条 —— 典型形不唯一，待 Leader 裁决

**事实**：TL 的 `zp2ss` 走 `zp2tf → tf2ss`，得到**可控标准形**（companion，`A(1,j)=-a(j+1)`、`A(i,i-1)=1`）；MATLAB 用**sqrt 缩放的典型形**：
- n=2：`A = [[-a1, -g], [g, 0]]`，`g = sqrt(a2)`；
- n=3：1×1 块 + 2×2 块（`A = [[-4,0,0],[-3,-11,-5.4772],[0,5.4772,0]]`，`5.4772=sqrt(30)`）。

| 用例 | TL A2 | MATLAB A2 | TL C2 | MATLAB C2 |
|---|---|---|---|---|
| normal-1（零 −1，极点 −2,−3） | `[-5,-6;1,0]` | `[-5,2.4494897;-2.4494897,0]` | `[1,1]` | `[1,0.40824829]` |
| normal-2（无零，极点 −1,−2，k=2） | `[-3,-2;1,0]` | `[-3,1.4142136;-1.4142136,0]` | `[0,2]` | `[0,1.4142136]` |
| normal-3（零 −1,−2，极点 −3,−4） | `[-7,-12;1,0]` | `[-7,3.4641016;-3.4641016,0]` | `[-4,-10]` | `[-4,-2.8867513]` |
| boundary-5（3 阶） | `A(1,:)=[-15,-74,…]`，`B2=[1,0,0]` | 1×1+2×2 块，`B2=[1,1,0]` | `[-9,-63,-114]` | `[-3,-6,-4.3817805]` |

**已实测 TL 的往返正确性**：`zp2ss → ss2tf` 回来得到 `num=[0 0 2], den=[1 3 2]` 与 `num=[1 3 2], den=[1 7 12]`，与输入传递函数一致。**所以这不是算错，是"状态空间实现的相似变换不唯一"这一数学事实落在逐元素比较上。**

**两条路，请 Leader 裁决**：
- **(A) 复刻 MATLAB**：`zp2ss.m` 在 `tf2ss` 之后做相似变换到 sqrt 缩放块对角形（需 `sqrt` 块构造 + n 阶一般化，n≥4 的 MATLAB 分块规则我还没有实测样本）；
- **(B) 改用例**：把 4 条用例改为"传递函数等价性"比较（`zp2ss` 后 `ss2tf`，与 `zp2tf(z,p,k)` 比 num/den），这样既不迁就某个任意实现，也真正验证了转换的正确性。

我倾向 (B)（更符合"验证语义而非实现"的用例原则），但**没有 Leader 的裁决我不动**——这 4 条现在仍是 FAIL。

---

## 7. 本轮新发现的缺口（不属于 26 条，但必须登记）

### 7.1 `freqs` 的两个缺陷是叠加的（已在 §4.3 详述）

一句话给后来人：**"freqs FAIL"在 before 与在中间态是两个不同的原因**（before = 缺标量 N 分支；中间态 = `1i` 退化）。只看最终结果会误判根因。

### 7.2 `1i` = `1 * i`：精确机理与影响面（内核/parser 缺陷，上报 runtime-lead）

我用最小探针把机理钉死了（`target/tmp-classify/probe_1i2.m` 实跑，日志 `probe_1i2.log`）：

| 函数体内容 | 期望 | **实测** | 说明 |
|---|---|---|---|
| A：`y = 1i*3;`（作用域内无 `i`） | 3i | **3i** ✓ | 无遮蔽时正常 |
| B：`for i=1:5; z=i; end; y = 1i*3;` | 3i | **18** | `1i` = `1*i`，循环结束后 `i=6` → 6×3=18 |
| C：`i = 7; y = 1i*3;` | 3i | **21** | 同上，`i=7` → 21 |
| D：`for i=1:4; y = y + 1i; end` | 4i | **10**（实数） | 累加 1+2+3+4 |
| E：`for kk=1:4; y = y + 1i; end`（循环变量不叫 `i`） | 4i | **4i** ✓ | 换名即正确 |

**结论：`1i` 被解析为字面量 `1` 与标识符 `i` 的隐式乘法；函数作用域内只要出现名为 `i` 的变量（最常见的是 `for i = …`），`1i` 就取该变量的当前值，虚部静默丢失。** 这是 parser 层缺陷（`1i` / `2i` 这类带后缀的虚数单位字面量没有作为单一 token 处理），不是 L7 的错，也不是"`1i` 一律为 0"（我此前的表述不够精确，这里更正）。

**影响面（全仓 `toolbox/**/*.m` 代码级使用 `1i` 的文件，已 grep）**：

| 文件:行 | 是否同作用域有 `i` 变量 | 风险 |
|---|---|---|
| `toolbox/ml_sparfun_spconvert/spconvert.m:49`（`re + 1i*im`） | **是**（L30 `i = D(:,1)`，是向量） | **确定错**：`1i*im` 变成 `D(:,1).*im`，形状语义都不对 |
| `toolbox/signal/decimate.m:68`（`-sh*sin(th) + 1i*ch*cos(th)`） | **是**（L79/88/99/121/138/141/144/154 共 8 处 `for i`） | **高风险**：L68 在循环之前，`i` 是否已被绑定取决于解析器实现，行为不可依赖 |
| `toolbox/signal/czt.m:37`、`goertzel.m:15,24` | 否 | 低（当前无遮蔽，但一旦有人加 `for i` 就会静默错） |
| `toolbox/ml-specfun/besselh.m:15,17` | 否 | 低 |
| `toolbox/ml-elfun/acsc.m:22,27`、`acscd.m:22,27`、`asec.m:22,27`、`asecd.m:21,26` | 否（索引用 `i0`） | 低 |
| `toolbox/+sicem/eddy_axisym.m:214` | 否 | 低 |
| `toolbox/signal/freqs.m` | 已改为 `complex(0,1)` | 已规避 |

**建议**：①把 `1i`/`2i` 字面量的 token 化作为 parser 缺陷单独立项（runtime-lead）；②在缺陷修复前，把 `spconvert.m` / `decimate.m` 两处的 `1i` 换成 `complex(0,1)`（这是 L7 可自洽规避的，但属**另一批改动**，本轮没有动，以避免污染 26 FAIL 的收敛账目）。

### 7.3 非法输入下的"接受 vs 拒绝"清单（交给 `TL-L7-FIX-VALIDATION-19`）

本轮 11 个函数的 abnormal 用例里，行为性质不一致的共 **11 条**，分两个方向（都属 `TL-L7-FIX-VALIDATION-19` 的取证范围）：

**方向一：TL 接受、MATLAB 拒绝（TL 缺校验，8 条）**

| 用例 | 输入 | TL | MATLAB |
|---|---|---|---|
| `tf2zp-abnormal-6` | `tf2zp([1],[0 1])`（分母首项为 0） | 未报错 | 报错 |
| `tf2zp-abnormal-7` | `tf2zp([],[])`（全空） | 未报错 | 报错 |
| `freqs-abnormal-6` | `freqs(b,[1 0 0],w)`（分母首项为 0） | 未报错 | 报错 |
| `zscore-abnormal-6` | `zscore(x,2)`（flag 非 0/1） | 未报错 | 报错 |
| `fmincon-abnormal-6` | 空 x0 | 未报错 | 报错 |
| `fmincon-abnormal-7` | `lb>ub` | 未报错 | 报错 |
| `lsqlin-abnormal-6` | 同类越界 | 未报错 | 报错 |
| `lsqlin-abnormal-7` | 同类越界 | 未报错 | 报错 |

**方向二：TL 拒绝、MATLAB 接受（3 条，其中 2 条是真实 API 缺口，不是"多拒绝"）**

| 用例 | 输入 | TL | MATLAB | 性质 |
|---|---|---|---|---|
| `ss2zp-abnormal-7` | `ss2zp(A,B,C,D,1)` | 报错 `expected 4 inputs, got 5` | 接受 | **`ss2zp` 签名缺可选参数 `iu`**（`ss2zp.m` 只声明 A/B/C/D；MATLAB 第 5 个位置是输入通道号）。真实缺口 |
| `zp2ss-abnormal-7` | `zp2ss([],[],0)`（k=0） | 报错 `denominator must have degree at least 1` | 接受（返回静态 0 模型） | **`zp2ss` 对 k=0（零增益）未处理**。真实缺口 |
| `zscore-abnormal-7` | `zscore([],0)` | 报错 | 接受 | TL 多拒绝；需按 MATLAB 语义对齐（空输入返回空） |

按 Leader 的口径，这些要证明的是"**行为性质是否一致（拒绝 vs 静默算出结果）**"，不是"补个 error 让它报错"。方向二正好是反例——`ss2zp` / `zp2ss` 是**功能缺口**（少参数、少分支），硬补 `error` 只会把方向修反。

### 7.4 仍然存在的 K2 受限（不是缺陷，登记备查）

`fmincon-boundary-4`、`lsqlin-boundary-4` 仍是 KNOWN：RunMat 内核限制（标量/张量切片赋值，K2）。这两条与 `TL-FIX-K2` 相关，不在 L7 可修范围。

---

## 8. 回归影响面（c2d 的下游）

全仓 grep：`c2d` 的调用方**只有** `toolbox/control/d2d.m`（L4、L14 两处）；`c2d` 自己调用 `isdt`（L13）。因此本轮 c2d 改写的最大风险面是 `d2d`/`d2c`。

```
node tests/toolbox_compare.mjs --only-fn d2d,d2c --timeout 90
→ 4 passed, 0 failed, 0 timeout, 0 crash, 10 warn   (14 例)
```

10 条 WARN 与 before 完全一致（`d2c` 5 条 + `d2d` 5 条：MATLAB 拒绝用例传入的 method 参数 → "MATLAB 报错"类 WARN），就是 `TL-L7-FIX-WARN-31` 里那 10 条用例本身错，**没有因为 c2d 改动而新增任何 FAIL/WARN**。

`freqs` / `zscore` 全仓无调用方（grep 零命中）；`isdt` 的调用方只有 `c2d`（L13），语义只增补了"静态增益 → 1"这一分支。

---

## 9. 未做的事（避免误解为已完成）

1. **`zp2ss` 4 条`未动`** —— Leader 已于 2026-12-07 03:25 裁定：本轮登记为已知差异 `K-ZP2SS-BASIS`（`docs/gaps.md` B12 附），**但 runner 不改、4 条仍计 FAIL**；下一批按 A 路线先采样 n=2..6 再实现。详见附录 C。
2. **B 类 10 条用例未改** —— 用例文件属 `tests/toolbox_cases/**`，改了会让 verdict 变化、污染收敛账目；按 Leader 的分工，统一放进 `TL-L7-FIX-WARN-31` 处理（那里已有 21 条用例错，本轮新增的 10 条可并入同一批）。**这 10 条现在仍是 FAIL。**
3. **没有跑 cargo** —— 本轮只改 `.m`，按 ADR-012 运行时从磁盘读取即生效（前后复跑同一二进制 sha 可证）。
4. **没有做全量重跑** —— `TL-FULL-FROZEN-RERUN` 仍 blocked（等 `TL-GATE-BASELINE-REST` + `TL-FIX-K2` + 本任务）。本轮只跑受影响的 11 个函数 + 2 个下游函数共 91 例，**不能外推成全量结论**。
5. **`docs/parity-checklist.md` / `docs/toolboxes/*.md` 状态未更新** —— 建议随全量冻结重跑一次性更新，避免"子集口径"与"全量口径"两套数字并存（`docs/testing/toolbox-report.md` 已经被子集运行反复覆盖，就是活教材）。
6. **`1i` 内核缺陷未修**（非 L7 域）；`spconvert.m` / `decimate.m` 的规避改动未做（见 §7.2）。

---

## 附录 A：证据文件索引

| 文件 | 内容 | 大小/行数 |
|---|---|---|
| `target/tmp-classify/before_after_26.md` | 26 条 before/after 逐条原始对照（本报告 §3.2/§4/§5/§6 的原始数据） | 398 行 |
| `target/tmp-classify/ba26.mjs` | 生成上表脚本（合并 before 分块结果 + after 快照） | 3.8 KB |
| `target/tmp-classify/after1/results.json` + `report.md` | 组 1（control 6 函数，42 例）快照 | — |
| `target/tmp-classify/after2/results.json` + `report.md` | 组 2（freqs/zscore/fmincon/glmfit/lsqlin，35 例）快照 | — |
| `target/tmp-classify/after3/results.json` + `report.md` | 组 3（d2d/d2c 回归，14 例）快照 | — |
| `target/toolbox-tests/run-trace-20261207-025943/030058/030426.*` | 三组的逐例/逐函数 trace（exit code、elapsed、预算） | — |
| `C:\Users\admin\AppData\Local\Temp\tl-probe\ml_freqs.m` | MATLAB 实跑：`freqs` 标量 N 网格标定 | 758 B |
| `C:\Users\admin\AppData\Local\Temp\tl-probe\ml_isdt.m` | MATLAB 实跑：静态增益 `isdt`/`isct` 语义表 + `freqs` N=1/2 | 1.2 KB |
| `target/tmp-classify/probe_1i.m` / `probe_1i2.m`（+ `.log`） | TensorLab 实跑：`1i` 退化机理五例 | — |
| `target/tmp-classify/probe_isdt2.m` | TensorLab 实跑：`isdt` 静态增益修复前后 | 263 B |

## 附录 B：MATLAB 侧关键实测输出（可复现）

```
% ml_isdt.m（MATLAB R2026a 实跑）
A tf([1],[1]):        Ts=0 isdt=1 isct=1
B tf([1],[1 1]):      Ts=0 isdt=0 isct=1
C c2d(...,0.1):       Ts=0.1 isdt=1 isct=0
D tf([1],[1],0.2):    Ts=0.2 isdt=1 isct=0
E tf(5):              Ts=0 isdt=1 isct=1
F ss([],[],[],5):     Ts=0 isdt=1 isct=1
G ss([],[],[],5,0.3): Ts=0.3 isdt=1 isct=0
H zpk([],[],5):       Ts=0 isdt=1 isct=1
freqs N=1: w=10 h=0.0001960592099-0.1009704931i
freqs N=2: w=0.01 10

% ml_freqs.m（MATLAB R2026a 实跑）
N=10 grid: 0.01 0.0215443 0.0464159 0.1 0.215443 0.464159 1 2.15443 4.64159 10
  diff vs logspace(-2,1,10)=4.44e-15  vs logspace(-2,2,10)=90
N=3  grid: 0.01 0.316228 10        (diff vs logspace(-2,1,3)=0)
N=100 first=0.01 last=10           (diff vs logspace(-2,1,100)=7.11e-15)
```

```
% probe_1i2.m（TensorLab 实跑，target/debug/tensorlab.exe，exit 0）
A 无 i 变量: f_a() = 0+3i
B 先 for i=1:5 再 1i*3: f_b() = 18+0i
C 先 i=7 再 1i*3: f_c() = 21+0i
D 循环内 1i: f_d() = 10+0i
E 用 kk 作循环变量 + 1i: f_e() = 0+4i
```

---

## 附录 C：`zp2ss` 4 条的处置裁定（2026-12-07 03:25，Leader 裁决后补记）

**裁定：本轮"登记为已知差异"，但 4 条在 runner 里仍计 FAIL，不做任何降级。**

为什么不能移进 KNOWN（实读 `tests/toolbox_compare.mjs:547-600`）：KNOWN 桶**唯一入口**是

```
} else if (!tl.ok && kernelLimit(tl.error)) {   // kernelLimit 只认 K2 / K21 的报错指纹
```

即"TL 报错 + 报错文本命中已登记内核限制"。`zp2ss` 这 4 条**正常返回**（只是基底不同），根本不满足入口条件；要让它进 KNOWN 就必须新开一条"按用例 id 的降级登记表"——Leader 明确否掉了这条路：**这条口子一旦存在于代码里，后来的人就会把它扩展成万能降级通道，而"严禁把 FAIL 降级成 WARN/KNOWN"是本轮的硬线**。补充理由（Leader 原话）：KNOWN 桶天生带"已被消化"的暗示，读者容易以为"已裁定、无需处理"；留在 FAIL 里才看得见它仍待办。

**因此：runner 未改一字，4 条 `zp2ss` 仍计 FAIL，14 这个数字保持不变。** 全量重跑汇报时应写成"14 FAIL（其中 4 条为 `K-ZP2SS-BASIS` 基底差异，已登记 `docs/gaps.md` B12 附）"，而不是"10 FAIL"。

**下一批（A 路线）执行口径**：用 MATLAB R2026a 先采样 n=2..6 的 `A` 矩阵，反推 sqrt 缩放形（已知 n=2 为 `[[-a1,-g],[g,0]]`, `g=sqrt(a2)`；n=3 为 1×1 + 2×2 块，`g=sqrt(30)=5.4772`）的**分块规则**；**规则明确才实现，n≥4 规则不明确就退回 B 路线（用例改为传递函数等价性比较）并在 gaps.md 继续登记，不逐阶猜。** 已实测的「`zp2ss→ss2tf` 往返传递函数完全正确」保留作为等价性证据（见 §6）。

# TL-L7-D2C-ZOH — d2c/d2d 缺省方法对齐 R2026a（'zoh'）并补齐 'zoh' 实现

> 任务：`TL-L7-D2C-ZOH`（WARN-31 报告 §7 遗留项 ②：d2c/d2d 缺 `'zoh'`，本轮用例显式写 `'tustin'` 属掩盖）
> 被测二进制：`target\artifacts\tensorlab-598a62a1-20261207-034740.exe`
> sha256 = `598A62A1DC9F92EEB951013206DF711993DE36E960D4EE8108C68A82EF921B0E`，mtime = 2026-12-07 03:47:40（按 `docs/testing/artifact-freeze.md` 三步固化的冻结副本，跑前跑后均复核 sha 未变）
> MATLAB：`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -batch`（R2026a）
> 结论：**'zoh' 已实现并与 R2026a 逐系统 8 位一致；缺省方法已改为 'zoh'；新增 10 条"不传 method"用例；原有 10 条显式 'tustin' 用例一条未掉。**

---

## 1. 缺陷定性（为什么这不只是"少覆盖"）

WARN-31 的 10 条 d2c/d2d 用例是**显式传 `'tustin'`** 才通过的。R2026a 的缺省方法是 `'zoh'`，而本实现的缺省是 `'tustin'`，且 `'zoh'` **根本没有实现**（旧 `d2c.m` 里只有 `inv_bilinear`，方法名校验直接拒绝 `zoh`）。后果：

- `d2c(sys)`、`d2c(c2d(sys,Ts))`、`d2d(sysd,TsNew)` 这类**不写方法**的常用调用，两侧算的是两个完全不同的变换（差 Tustin 频率畸变），而对拍一条都没覆盖；
- 由于缺省错、`'zoh'` 又缺，这批调用**不是"未测"，是"测不到"**——用例一旦写缺省就会 FAIL，所以此前被写成显式 `'tustin'` 绕过去了。

MATLAB 实测（`target/tmp-classify/w31/ml_zoh.log`）：同一个离散系统，缺省与显式 tustin 的取值差别是一阶量级，例如 `s1=c2d(1/(s+1)^2,0.1)`：`d2c(s1)` → h(1)=0.25，`d2c(s1,'tustin')` → h(1)=0.23769761，相对差 4.9%。

---

## 2. 实现（`toolbox/control/d2c.m`、`toolbox/control/d2d.m`）

### 2.1 'zoh' 逆变换

对 SISO 传递函数取可控标准型，再走 ZOH 的精确逆：

```
[Ad,Bd,Cd,Dd] = tf2ss(num, den)          % 离散系统
Ac = logm(Ad) / Ts                        % poles: z_i -> log(z_i)/Ts
Bc = (Ad - I) \ (Ac * Bd)                 % 输入矩阵的回推
Cc = Cd;  Dc = Dd
[numc,denc] = ss2tf(Ac,Bc,Cc,Dc);  tf(numc,denc)
```

出处：Franklin, Powell & Workman, *Digital Control of Dynamic Systems*, 3rd ed., ch. 6；Van Loan, *IEEE TAC* 23(3), 1978（增广矩阵指数）；矩阵对数用本仓库 `toolbox/ml_matfun_logm/logm.m`（Schur-Parlett + 逆缩放平方，Higham《Functions of Matrices》ch. 11）。线性方程组用 `d2c.m` 内的 `solve_lin`（Gauss-Jordan + 部分主元），**不依赖内核反斜杠**。

**关于采样零点（本轮最容易做错的地方）**：ZOH 离散化会给相对阶 ≥2 的系统引入离散零点，它们在连续域**没有对应物**。所以 `d2c` 的逆不是"零极点逐个映射回去"，而是状态空间回推——回推结果的自然零点可能与离散零点个数不同。R2026a 行为完全一致，实测：

| 输入 | 离散 num/den | `d2c` 输出 | 是否复原原连续系统 |
|---|---|---|---|
| `s1 = c2d(1/(s+1)^2, 0.1)` | num=[0 0.0046788402 0.0043770768], den=[1 -1.8096748 0.81873075]（零点 z=-0.9355） | num=[0 0 1], den=[1 2 1]（**无有限零点**） | 是 |
| `c2 = c2d(1/(s³+s²+s+1), 0.1)` | num=[0 0.00016250002 0.00063375663 0.00015457641] | num=[0 0 0 1], den=[1 1 1 1] | 是 |
| `ds = tf([1 0.5],[1 -1.5 0.56],0.1)`（非 c2d 产物） | 零点 z=-0.5 | num=[0 2.3733308 198.97428], den=[1 5.798185 7.9589714]（零点 s=-83.83757） | —（MATLAB 的答案就是这条） |

其中 `ds` 这一例我做了**手算核对**：由 `Ad=[[1.5,-0.56],[1,0]]`、`Bd=[1;0]'`、`Cd=[1,0.5]` 出发，`Ac=logm(Ad)/0.1`（特征值 log(0.8)/0.1=-2.2314355、log(0.7)/0.1=-3.5667494）、`Bc=(Ad-I)\(Ac*Bd)`，再取 `C(sI-A)^{-1}B` 得 `num = 2.3733s + 198.966`、`den = s² + 5.798185s + 7.9589714`，与 MATLAB 的 `[0 2.3733308 198.97428]`/`[1 5.798185 7.9589714`] 一致（差异在 5 位有效数字后，属手算舍入）。**这条手算证明 R2026a 用的就是这套教科书逆，而不是零极点匹配。**

同一系统的 TF 输入与 SS 输入结果完全一致（`d2c(tf ds)` 与 `d2c(ss ds)` 均为上述 num/den），说明逆是 realization-invariant 的，不存在"换实现就对不上"的隐患。

### 2.2 缺省方法与签名

| 项 | 改前 | 改后 | R2026a |
|---|---|---|---|
| `d2c` 缺省方法 | `'tustin'` | **`'zoh'`** | `'zoh'` |
| `d2d` 缺省方法 | `'tustin'` | **`'zoh'`** | `'zoh'` |
| `d2c` 支持方法 | `tustin` 只有 | `zoh` / `tustin`（`bilinear` 作别名） | `zoh`/`foh`/`tustin`/`matched` |
| 未知方法 | `supported methods: tustin` | `supported methods: zoh, tustin` | `Control:transformation:d2c08`（列 4 种） |
| `d2c(sys)` 的 Ts | 已支持（读 `sys.Ts`） | 不变 | 读 `sys.Ts` ✓ |
| `d2d(sys,TSNEW)` 的旧 Ts | 已支持（读 `sys.Ts`） | 不变 | 读 `sys.Ts` ✓ |
| `d2c(sys,TS)` 显式 Ts | 支持（遗留） | 保留 | **不支持**（报 `d2c12`） |

**未实现必须报错、不降级**：`'foh'`、`'matched'` 本轮未实现，走 `error('d2c:method','supported methods: zoh, tustin')`，不会被静默当成 Tustin。

---

## 3. MATLAB 真值 vs TL 实测（8 位有效数字逐系统）

真值来源：`target/tmp-classify/w31/ml_zoh.log`（MATLAB 脚本 `C:\Users\admin\AppData\Local\Temp\tl-probe\ml_zoh.m`，exit=0）。TL 侧：`target/tmp-classify/w31/probe_tl_zoh.m` → `tl_zoh.log`（同一冻结 exe，exit=0，VM 46.7 s）。

### 3.1 `d2c` 不传 method（缺省 zoh）

| 系统 | MATLAB num / den | TL num / den | MATLAB h(1), h(0.5) | TL h(1), h(0.5) |
|---|---|---|---|---|
| `d2c(s1)`，s1=c2d(1/(s+1)²,0.1) | [0 0 1] / [1 2 1] | [-2.86e-11 1] / [1 2 1] | 0.25, 0.44444444 | 0.25, 0.44444444 |
| `d2c(c2d((s+1)/(s²+2s+3),0.2))` | [0 1 1] / [1 2 3] | [1 1] / [1 2 3] | 0.33333333, 0.35294118 | 0.33333333, 0.35294118 |
| `d2c(c2d(2/(s²+3s+2),0.05))` | [0 0 2] / [1 3 2] | [2] / [1 3 2] | 0.33333333, 0.53333333 | 0.33333333, 0.53333333 |
| `d2c(tf([1 0.5],[1 -1.5 0.56],0.1))` | [0 2.3733308 198.97428] / [1 5.798185 7.9589714] | [2.3733308 198.97428] / [1 5.798185 7.9589714] | 13.644066, 18.019427 | 13.644066, 18.019427 |

`d2c(s1)` 的 `[-2.86e-11, 1]` 是 `logm/funm` 的数值残差（相当于零点在 s≈3.5e10），取 8 位后与 MATLAB 的 `[0 0 1]` 无法区分；`h` 值与 MATLAB 逐位相同。

### 3.2 `d2c` 显式 tustin（回归对照，必须不变）

| 系统 | MATLAB h(1), h(0.5) | TL h(1), h(0.5) |
|---|---|---|
| `d2c(s1,'tustin')` | 0.23769761, 0.43345352 | 0.23769761, 0.43345352 |

### 3.3 `d2d` 不传 method（缺省 zoh）

| 调用 | MATLAB num / den | TL num / den | MATLAB h(1), h(0.5) | TL h(1), h(0.5) |
|---|---|---|---|---|
| `d2d(s1,0.2)` | [0 0.017523096 0.015335444] / [1 -1.6374615 0.67032005] | [0.017523096 0.015335444] / [1 -1.6374615 0.67032005] | 1, 0.23720011 | 1, 0.23720011 |
| `d2d(s2,0.1)` | [0 0.094853582 -0.085812741] / [1 -1.7916082 0.81873075] | [0.094853582 -0.085812741] / [1 -1.7916082 0.81873075] | 0.33333333, -0.22197823 | 0.33333333, -0.22197823 |
| `d2d(s3,0.15)` | [0 0.019402268 0.016699687] / [1 -1.6015262 0.63762815] | [0.019402268 0.016699687] / [1 -1.6015262 0.63762815] | 1, 0.30392914 | 1, 0.30392914 |
| `d2d(s1,0.2,'tustin')`（回归） | — | — | 1, 0.21258925 | 1, 0.21258925 |

**唯一差异是 num 的前导零表示**：R2026a 把 num 补零到与 den 同长（`[0 0 1]`），本实现保留有效长度（`[1]`）。两者是**同一个传递函数**（`h` 逐位相同），但若将来要逐项比系数，必须先对齐补零规则——已在 §6 登记，不在本任务范围。

---

## 4. 新增用例（"不传 method" 防线）

`tests/toolbox_cases/control.json` 每个函数新增 5 条缺省方法用例（d2c 3 normal + 2 boundary，d2d 3 normal + 2 boundary），**共 10 条**，超过验收要求的 6 条。用例只写调用式，期望值由 runner 现场跑 MATLAB 取真值比对，**不写死任何数值**。

| 新用例 id | 内容 | 结果 |
|---|---|---|
| `d2c-normal-1` | `d2c(sysd)` | PASS |
| `d2c-normal-2` | `d2c(c2d(tf([1 1],[1 2 3]),0.2))` | PASS |
| `d2c-normal-3` | `d2c(tf([1 0.5],[1 -1.5 0.56],0.1))`（非 c2d 产物的离散系统） | PASS |
| `d2c-boundary-7` | `d2c(c2d(sys,0.001))`（极小 Ts） | PASS |
| `d2c-boundary-8` | `d2c(c2d(sys,1))`（Ts=1） | PASS |
| `d2d-normal-1` | `d2d(sysd,0.2)` | PASS |
| `d2d-normal-2` | `d2d(c2d(tf([1 1],[1 2 3]),0.2),0.1)` | PASS |
| `d2d-normal-3` | `d2d(c2d(tf([2],[1 3 2]),0.05),0.15)` | PASS |
| `d2d-boundary-7` | `d2d(sysd,0.1)`（Ts 不变） | PASS |
| `d2d-boundary-8` | `d2d(sysd,1)` | PASS |

### 4.1 用例 id 位移说明（必须写清，否则会被误读成新失败）

用例 seq 是**跨 normal/boundary/abnormal 的全局序号**。新用例插在前面，原有 10 条显式 `'tustin'` 用例的 id 整体后移：

| 改前 id | 改后 id | 内容 |
|---|---|---|
| `d2c-normal-1` | `d2c-normal-4` | `d2c(sysd,'tustin')` |
| `d2c-normal-2` | `d2c-normal-5` | `d2c(c2d(tf([2],[1 3 2]),0.05),'tustin')` |
| `d2c-normal-3` | `d2c-normal-6` | `d2c(c2d(tf([1 1],[1 2 3]),0.2),'tustin')` |
| `d2c-boundary-4/5` | `d2c-boundary-9/10` | `d2c(c2d(sys,0.001/1),'tustin')` |
| `d2c-abnormal-6/7` | `d2c-abnormal-11/12` | `d2c(sysd,0)`、`d2c(sysd,'bad')` |
| `d2d-normal-1/2/3` | `d2d-normal-4/5/6` | 显式 tustin 三条 |
| `d2d-boundary-4/5` | `d2d-boundary-9/10` | 显式 tustin 两条 |
| `d2d-abnormal-6/7` | `d2d-abnormal-11/12` | `d2d(sysd,0,0.2)`、`d2d(sysd,0.1,0.2,'bad')` |

---

## 5. 全函数前后对比（同一 exe，逐例）

**改前**（`target/tmp-classify/w31/report-d2c-d2d.md`，trace `20261207-040721`）：d2c+d2d **14 例 → 14 PASS / 0 FAIL / 0 WARN**。
**改后**（`target/tmp-classify/w31/report-zoh-after.md`，trace `20261207-043200`）：d2c+d2d **24 例 → 24 PASS / 0 FAIL / 0 WARN / 0 TIMEOUT / 0 CRASH**。

| 组 | 改前 | 改后 | 结论 |
|---|---|---|---|
| 原有显式 `'tustin'` 10 条 | 10 PASS | **10 PASS** | 一条未掉（id 见 §4.1） |
| 原 abnormal 4 条 | 4 PASS | **4 PASS** | `d2c(sysd,0)` 仍双方报错；`'bad'` 现在报 `supported methods: zoh, tustin`，MATLAB 报 `d2c08`，双方都报错 → PASS |
| 新增缺省方法 10 条 | —（不存在） | **10 PASS** | 补上原缺口 |

`d2c(sysd,0)`（Ts=0）在 zoh 路径下是 `logm(Ad)/0` → Inf/NaN → `tf` 抛 `numerator coefficients must be finite`，仍与 MATLAB 的 `d2c12` 同向（双方报错），性质未变；**这是"分工不同、结论一致"，不是新增校验**。

### 5.1 control 类全量回归（排除连带影响）

- `--category control` 同 exe 复跑（trace `20261207-043458`）：**143 PASS / 8 FAIL / 34 WARN / 35 SKIP / 0 TIMEOUT / 0 CRASH**。
- 8 条 FAIL 全部是既有已裁定项，与 d2c/d2d 无关：极点顺序 4 条（`ss2zp-normal-3`、`tf2zp-normal-1/3`、`tf2zp-boundary-5`）+ `zp2ss` 基底 4 条（`zp2ss-normal-1/2/3`、`zp2ss-boundary-5`，`K-ZP2SS-BASIS`）。
- 连带面核查：`grep` 全 `toolbox/` 只有 `d2d.m` 调用 `d2c`（且显式传方法），无其他函数调用 `d2c/d2d`；`tests/toolbox_cases/` 里除 control.json 外无 `d2c(`/`d2d(` 调用。因此缺省方法变更的影响面被限制在这两个函数。

---

## 6. 遗留（如实登记，不在本任务内解决）

1. **`'foh'` / `'matched'` 未实现**：R2026a 支持四种方法，本实现只有 `zoh`/`tustin`（`bilinear` 作别名）。显式调用会报 `supported methods: zoh, tustin`，不静默降级。建议按需单开任务。
2. **num 前导零表示不一致**：R2026a 补零到 `numel(den)`，本实现保留有效长度（同一传递函数）。要做逐项系数对拍需先统一补零规则。
3. **`d2c(sys,TS)` 遗留显式 Ts 形态保留**：R2026a 报 `d2c12`，本实现继续接受（兼容旧用例）。若后续要求严格对齐，需清理该形态与相关用例。
4. **`logm` 数值残差**：`d2c(s1)` 的 num 出现 `-2.86e-11` 量级前导项（零点在 ~3.5e10）。当前 tol=1e-4 下无影响；若将来对 `num` 做逐项比较，建议先做极小系数清零（阈值需要 MATLAB 侧行为作依据，届时再定）。
5. **`d2c`/`d2d` 的 `'zoh'` 只用 SISO TF 验证**：`ss2tf`/`tf2ss` 目前只支持单输入单输出，MIMO 仍未覆盖（与既有实现边界一致）。

---

## 7. 改动文件

| 文件 | SHA-256 | 体量 |
|---|---|---|
| `toolbox/control/d2c.m` | `CFFEA5DF932856FF4FA12E020CDE0945BAEB8F84658B6543E0F11B58EFB25837` | 4,464 B / 149 行 |
| `toolbox/control/d2d.m` | `7DCC6D13CFB6A1DD4D9AF70DE16AD3E5D66D469F70BD8069670C9FE3F8F8ECE7` | 1,552 B / 56 行 |
| `tests/toolbox_cases/control.json` | `6D0476CE2210E1ABB955C5BF54910B5FD2ACE17EA4506321C00A712A48F167B7` | 19,886 B / 623 行 |

未改动：`c2d.m`（已支持 zoh）、`tf2ss.m`、`ss2tf.m`、`logm.m`、runner、CLI、内核。

---

## 8. 结论

**GO**。

- `'zoh'` 已实现（tf2ss → `logm(Ad)/Ts` → `(Ad-I)\(A*Bd)` → ss2tf），四个系统（含非 c2d 产物的任意离散系统）与 R2026a **8 位一致**，其中 `ds` 一例用**手算**核对了 num/den，确认 R2026a 用的就是这套教科书逆；
- 缺省方法已对齐 R2026a（`'zoh'`），`'foh'/'matched'` 显式报错、不降级；
- 新增 10 条"不传 method"用例（要求 ≥6），全部 PASS，期望值来自 MATLAB 现场真值；
- 全函数前后对比：改前 14/14 PASS → 改后 24/24 PASS，**原有 10 条显式 'tustin' 一条未掉**；
- control 类全量 143 PASS / 8 FAIL，8 FAIL 全为既有已裁定项（极点顺序 4 + zp2ss 基底 4）。

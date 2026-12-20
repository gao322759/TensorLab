# 2026-12-07 `kalman-normal` 假绿修正（用户裁方案 B：模型加 2 路噪声）

任务：`TL-KALMAN-CASE-NW2`（用户 2026-12-07 裁决：`kalman-normal-1/2` 假绿采用**方案 B**，模型加 2 路噪声）。
性质：**用例侧改动 + 真实双跑取证**。本轮**未改任何 `.m` 实现、未改 tol、未改断言口径、未改 runner**。

---

## 0. 结论（三句话 + 一条必须先决策的事）

1. **前置条件通过**：TL **支持 `nw=2`**（`ss` 收 `B` 2×2 / `D` 1×2，`kalman` 收 `Q=eye(2)` 返回 `L` 2×1、`P` 2×2，rc=0、哨兵打印）。**不需要把方案退回 A。**
2. **用例已按 B 改完**（`control.json` 的 `kalman.setup` 一处，5 条用例共用），JSON 解析通过，只改 setup + note。
3. **⚠ 但"参照重采"这一项无法按字面交付，因为 `kalman` 组 `matlab:false`——根本没有旧参照**。实测它的报告状态是 **SKIP**（"未与 MATLAB 对比"），不是 PASS。所以：
   - 我上一份报告里用的"**假 PASS**"一词**不准确，更正为「假 SKIP」**：`tests/toolbox_compare.mjs:627-629` 对 `matlab:false` 的 normal/boundary 用例直接判 `SKIP`。
   - 能让这组真正受检的唯一办法是**把输出契约改成 MATLAB 形态 + 打开 `matlab:true`**，那属于改断言口径/改接口 ⇒ **需用户批，本单未做**。
4. **⚠ 改完就暴露出第三条真缺陷（必须先决策再谈"绿不绿"）**：`toolbox/control/kalman.m:84` 用**离散**增益公式 `L = P*C'/(R + C*P*C')`，而本 `sys` 是**连续**系统，MATLAB 用 `L = P*C'/R`。实测差值与 `P` 无关地系统性偏小（0.2929 vs 0.4142 等），**`P` 两侧完全一致**。详见 §4。**这意味着：一旦按方案 B 之后"顺手"打开 MATLAB 比对，这 4 条会从 SKIP 直接变 FAIL** —— 这正是 Leader 警告的"顺手做成绿"的反面：不是凑绿，而是**凑不了绿**。**Leader 13:27 裁决：本轮不动实现、不开 `matlab:true`，K51 登记 + 加"SKIP 不代表通过"标注，V2.0 顺序见 §7。**

---

## 1. 前置条件验证：TL 是否支持 `nw=2`

| 探针 | 内容 | 结果 |
|---|---|---|
| `p1_ss_nw2.m` | `sys=ss([-1 0;0 -2],[1 0;0 1],[1 0],[0 0]); size(sys.B) / size(sys.D)` | `size(B)=2 2`、`size(D)=1 2`、rc=0、哨兵 ✔ ⇒ `ss` 接受 2 路噪声 |
| `p2_kalman_nw2.m` | 上句 + `[L,P]=kalman(sys,eye(2),1)` | `size(L)=2 1`、`size(P)=2 2`、rc=0、哨兵 ✔ |
| `p3_kalman_nw1_q2x2.m` | **旧 setup**（`B=[1;1]`，nw=1）+ `Q=eye(2)` | rc=0、**数值与 p2 逐位相同** ⇒ 证明 TL 的 `kalman` **完全不用 `B`**（见 §4(b)） |

> 前置条件判据（Leader 要求）：**若"不支持"就必须停**。实测支持，故继续；`ss`/`kalman` 的噪声通道能力**不缺**。

---

## 2. 用例改动（逐条 diff，`tests/toolbox_cases/control.json`）

**依据：用户 2026-12-07 裁决「方案 B」+ 本单 `TL-KALMAN-CASE-NW2`。**

```diff
       "name": "kalman",
-      "setup": "sys=ss([-1 0;0 -2],[1;1],[1 0],0); Q=eye(2); R=1;",
+      "setup": "sys=ss([-1 0;0 -2],[1 0;0 1],[1 0],[0 0]); Q=eye(2); R=1;",
       "compare": ["L", "P"],
       "matlab": false,
-      "note": "本项目返回数值增益 L 与误差协方差 P（MATLAB 首输出为估计器模型）；R=0 时 Riccati/特征分解不收敛会超时",
+      "note": "本项目返回数值增益 L 与误差协方差 P（MATLAB 首输出为估计器模型，故 matlab:false）。模型为 nw=2（2 路噪声输入，B=[1 0;0 1]、D=[0 0]），使 MATLAB 的 QN=eye(2) 合法（旧 setup nw=1 时 MATLAB 报 Control:design:kalman2，属用例集错误，2026-12-07 用户批准修正）。R=0 时 Riccati/特征分解不收敛会超时",
```

- **只有 2 行变**：`setup` 1 行 + `note` 1 行。`compare` / `tol` / `matlab` / 7 条用例代码**一字未动**。
- 文件：`tests/toolbox_cases/control.json`（20,122 B，SHA-256 `DB9A2E172AE18CB1D47EF1E55F30A2C9B39302027E2B0906804486BABDA2CD48`，JSON 解析通过，30 个函数）。
- 影响的用例（共用 setup）：`kalman-normal-1/2`、`kalman-boundary-4/5`、`kalman-abnormal-6/7`；`kalman-normal-3` 自带内联 `ss(-1,1,1,0)`，**不受影响**。

**为什么 `D=[0 0]`**：`D` 是 `ny×nw = 1×2`。写成标量 `0` 与 `B` 的 2 列不自洽（MATLAB 侧 `ss` 会拒绝或猜维度，实测 `[0 0]` 被接受且 `size(D)=[1 2]`）。

---

## 3. 参照：**旧参照不存在**（这是本单最需要 Leader 知道的口径事实）

| 口径 | 事实 | 证据 |
|---|---|---|
| `kalman` 组是否与 MATLAB 比数值 | **否**。`control.json` 该函数 `"matlab": false` | 文件原文；`toolbox_compare.mjs:218` `matlab: fn.matlab !== false` |
| 最近一轮全量对拍的报告状态 | **`SKIP`，detail="未与 MATLAB 对比（无对应函数/工具箱）"** | `docs/review/logs-2026-12-06-baseline/toolbox-report.2026-12-07-baseline.md:387,388,390,391` |
| 因此"旧参照 vs 新参照 diff" | **无法按字面交（旧参照不存在）**；能交的是「旧 TL 值 vs 新 TL 值 vs MATLAB 真值」 | 见下表 |
| `matlab:false` 的根本原因 | MATLAB `[L,P]=kalman(...)` 的**首输出是 `ss` 估计器**，不是增益；本实现首输出是 `L` ⇒ 同一条代码两侧语义不同 | `ml_nw2_conv.txt`：`2-output: class(L)=ss size(L)=[3 1] \| class(P)=double size(P)=[2 1]`；`3-output: class(kest)=ss size(L3)=[2 1] size(P3)=[2 2]` |

### 3.1 三列对照（同一调用，新模型 nw=2）

| 用例 | 调用 | **旧 TL 值**（nw=1 setup） | **新 TL 值**（nw=2 setup） | **MATLAB 真值**（`[kest,L,P]=`） |
|---|---|---|---|---|
| `kalman-normal-1` | `Q=eye(2), R=1` | L=[0.29289321881345; −6.682e−17]<br>P=[0.4142135623731, −9.450e−17; ·, 0.25] | **与左列逐位相同** | L=[**0.414213562373095**; 2.385e−16]<br>P=[**0.414213562373095**, 8.489e−18; ·, **0.25**] |
| `kalman-normal-2` | `2*Q, R=1` | （旧调用 MATLAB 直接拒绝，故无旧 TL 对照意义） | L=[0.42264973081037; 2.299e−17]<br>P=[0.73205080756888, ·; ·, 0.5] | L=[**0.732050807568877**; 1.885e−16]<br>P=[**0.732050807568878**, ·; ·, **0.5**] |
| `kalman-boundary-4` | `Q, R=1` | 同 normal-1 | 同 normal-1 | 同 normal-1 |
| `kalman-boundary-5` | `Q, R=10` | 同 normal-1 形态 | L=[0.04653741075441; −6.011e−18]<br>P=[0.48808848170152, ·; ·, 0.25] | L=[**0.0488088481701515**; 1.770e−17]<br>P=[**0.488088481701515**, ·; ·, **0.25**] |

**读法（关键）**：
- **`P` 三列全部一致**（0.4142135623731 / 0.25 / 0.73205080756888 / 0.5 / 0.48808848170152）⇒ Riccati 解是对的。
- **`L` 系统性偏小** ⇒ 公式错（§4(a)）。
- **旧 TL 值 = 新 TL 值（逐位）** ⇒ 改 setup **对 TL 数值毫无影响**，因为 TL 根本不看 `B`（§4(b)）。所以"方案 B 改了模型"这个动作，**修掉的是"用例调用在 MATLAB 里非法"这一层谎，不修任何数值**。

---

## 4. 改 setup 后暴露的两条新缺陷（**本层未修，只取证**）

### (a) 连续时间用离散增益公式 —— `toolbox/control/kalman.m:84`

```matlab
L = P * C' / (R + C * P * C');        % ← 离散形式（S = R + C P C'）
```
连续时间应为 `L = P * C' / R`（等价 `P C' R^{-1}`）。MATLAB 实测自证：`ml_nw2_result.txt` 的 `P*C'/R = [0.414213562373095; 8.489e-18]` 与 3 输出的 `L` **逐位相同**。TL 给 0.29289321881345 = `P11/(1+P11)`，正是离散式。

- 影响面：**所有连续系统**（本组全部用例）+ 单状态分支（`kalman.m:41` 的 `L = P*c/(R + c*P*c)` 同病）。
- 为什么以前没被发现：`matlab:false` ⇒ 数值从未被比过（§3）。
- **未修**：属实现改动，需单独立单（见 §7 建议）。

### (b) 完全忽略噪声输入矩阵 `G`（即 `sys.B`）

`kalman.m:19` `B = sys.B;` **赋值后全文再无使用**（`grep '\bB\b' kalman.m` 仅命中第 4 行注释与第 19 行赋值）；`H` 的耦合块直接用 `Q(i,j)`（`kalman.m:60-64`）。

- 后果：对一般 `G≠I`，状态噪声强度应为 `G*QN*G'`，本实现当成 `QN`。`B=[1 0;0 1]` 时 `G*QN*G' = QN` **恰好等价**，所以本单选 `B=I` 在数学上是"可对齐"的；换成 `B=[1 0;0 0.5]` 就会错。
- 实证：`p3`（nw=1，`B=[1;1]`）与 `p2`（nw=2，`B=I`）**数值逐位相同**。

---

### 4.1 最小复现（Leader 要求：「忽略 B」必须有代码点位支撑，不能靠结果反推）

**模型**（nw=2、**非单位**噪声矩阵，`B=[1 0;0 0.5]`、`C=[1 0]`、`D=[0 0]`、`QN=eye(2)`、`R=1`）：

```
A=[-1 0;0 -2]  B=[1 0;0 0.5]  C=[1 0]  D=[0 0]  QN=eye(2)  R=1
理论：状态噪声强度 = G*QN*G' = [1 0;0 0.25]   ⇒  P22 应为 0.25/4 = 0.0625
```

| 量 | MATLAB R2026a（`[kest,L,P]=kalman`） | TensorLab（`tensorlab-k44-e274fd2d`） | 判读 |
|---|---|---|---|
| `P11` | 0.414213562373095 | 0.4142135623731 | 一致 |
| `P22` | **0.0625** | **0.25** | **差 4 倍** ⇒ `G*QN*G'` 未生效，实现直接用 `QN` |
| `L1` | 0.414213562373095（= `P*C'/R`） | 0.29289321881345（= `P11/(1+P11)`） | **差 1.44 倍** ⇒ 离散式 |

**代码点位（两处独立）**：
- (a) `toolbox/control/kalman.m:84` `L = P * C' / (R + C * P * C');`（离散式 `S=R+CPC'`）；单状态分支 `:41` `L = P * c / (R + c * P * c);` 同病。
- (b) `toolbox/control/kalman.m:19` `B = sys.B;` —— **全文再无任何使用**（`grep -n '\bB\b' kalman.m` 仅命中第 4 行注释与第 19 行赋值）；状态噪声直接取 `Q(i,j)`（`:60-64`），故 `G` 不参与。**这是代码级证据，不是从数值差异反推。**

证据：`docs/review/2026-12-07-kalman-nw2-evidence/tl_p6_kalman_nonidentity_G.log`、`ml_refs_kalman_nw2.txt` 的 `R1` 段。

---

## 5. `kalman-abnormal-6`（`R=0`）重验：**语义确实被 setup 改变了**


| 项 | 旧 setup（nw=1） | 新 setup（nw=2） |
|---|---|---|
| MATLAB 原文 | `Control:design:kalman2` / `QN 矩阵最多只能有 1 行。` —— **报的是 QN 尺寸，与 R=0 无关** | `Control:design:kalman4` / `无法计算卡尔曼滤波器的稳定黎卡提解 P。这可能是因为: * RN 不是正定矩阵, * [QN NN;NN' RN] 是不定矩阵, * 状态方程中的 E 矩阵是奇异矩阵。` —— **才是真的 R=0 语义** |
| TL 原文 | `R must be a positive scalar.`（rc=1） | **同一句**（`kalman.m:15-17` 先校验 R） |
| 两侧是否都报错 | 是 | **是** |
| runner 判定（`tests/toolbox_compare.mjs:608-618`，`abnormal` + `tl` 报错） | **PASS**（"TensorLab 按预期报错"） | **仍 PASS** |

- **结论**：`abnormal-6` 的判定不变（PASS），但**它过去"通过"的理由是错的**（旧 setup 下 MATLAB 是因 QN 尺寸报错，不是因为 R=0；而 `matlab:false` 又从不核对 message，所以两边"都在报错"是巧合对上）。改成 nw=2 后，这条才真正在测"`R=0` ⇒ 黎卡提无解"。
- 这是"**必须重验而非假定不变**"的直接证据 —— Leader 的这条要求抓到了真问题。

---

## 6. 原意是否保留 / 丢掉了什么

| 项 | 结论 |
|---|---|
| 原意（`control.json` note + 5 条用例结构） | 测「**Q 缩放（1→2）× R 变化（1/10）对 `L`、`P` 的影响**」+ 1 状态最小模型 + 两个非法输入 |
| 改后还在测同一语义吗 | **是**：normal-2 仍是 `2*Q` vs `Q`（Q 缩放），boundary-4/5 仍是 `R=1` vs `R=10`，normal-1 是基准；normal-3/abnormal-6/7 未动 |
| 丢掉了什么 | 丢掉"`Q` 为 2×2 但系统只有 1 路噪声"这一**非法形态**——它不是能力覆盖，而是**用例本身写错**（MATLAB `Control:design:kalman2`）；1 状态标量 Q 仍由 `kalman-normal-3` 覆盖 |
| 新增了什么覆盖 | **`nw=2` 多噪声通道 + 多列 `B`/`D` 的 `ss` 构造**（此前整个用例集无 nw>1 的 control 模型）——这是方案 B 相对 A 的真实增量，也是用户选 B 的价值所在 |

---

## 7. 判定影响与待决策（**未自行处置**）

1. **判定桶不变**：这 4 条改后仍是 `SKIP`（`matlab:false`），`abnormal-6/7` 仍是 `PASS`。**没有一个用例从 PASS 变 FAIL**——但**这恰恰说明它们仍未被真正校验**。
2. **要让方案 B 产生实际校验价值，需要动接口，本层无权**：
   - 把 `kalman` 改成 MATLAB 契约 `[kest,L,P]`（或再加一个 `kalmanK`），并把用例改成 3 输出 + `matlab:true`，用 `L`、`P` 两项比对；
   - 前置必须先修 §4(a) 的连续增益公式，否则一开比对立刻 4 条 FAIL。
3. **Leader 2026-12-07 13:27 裁决（已执行）**：
   - ①修连续增益 + `G*QN*G'`、②输出契约对齐 `[kest,L,P]`、③`matlab:false → true` —— **全部本轮不做**，K51 登记保持，**不开单**；
   - 但必须**加标注**（已落两处）：`control.json` 的 `kalman.note`、`gaps.md` K51 行，均写明 **「SKIP 不代表通过」（SKIP 的真实含义是"未与 MATLAB 对比"＝未校验）** 与 **V2.0 处理顺序：先修 K51 → 对齐 `[kest,L,P]` → 再 `matlab:true` → 再重采参照**。
   - 理由（记下来防误读）：现在打开比对**必红 4 条而无人能修**（K51 在 V2.0），等于往冻结口径里塞红；**先让"未校验"三个字可见**，再连同那批 V2.0 用例一起处置。
4. **参照已真采并存档（供 V2.0 直接用）**：`docs/review/2026-12-07-kalman-nw2-evidence/ml_refs_kalman_nw2.txt` —— 7 条用例逐条给「原样 2 输出在 MATLAB 里得到什么」+「3 输出的数值真值」（含 `nor-3` 1×1、`abn-6` `kalman4`、`abn-7` `MATLAB:UndefinedFunction`）。**这批参照今天不参与任何判定**，只作为 V2.0 的物料。

---

## 7.1 本组在冻结口径里的位置（一句话，供最终报告引用）

> **`kalman` 的 4 条 normal/boundary 是 `SKIP`（`matlab:false`，无参照）——`SKIP` 不代表通过，它代表"未校验"；`abnormal-6/7` 是 `PASS`，但 PASS 的依据是"TL 按预期报错"，同样未经 MATLAB 核对。**

**附带发现（不在本单范围，未处置）**：`kalman-abnormal-7`（`kalman([],Q,R)`）MATLAB 报 `MATLAB:UndefinedFunction`（"未定义与 'double' 类型的输入参数相对应的函数 'kalman'"），TL 报 **`LoadMember on non-object`** —— 后者是**内部错误泄漏**（非 MATLAB 风格 message），与 `TL-L5-DEBUG-STRING-LEAK` 同族，已由 runtime 侧处理，不在此重复开单。

---

## 8. 边界与未验证

- **未跑 `toolbox_compare`**：runner 不可并发、`results.json` 是共享写点，需窗口（Leader 口径）。本单用**真二进制逐条探针**取证，未产生新对拍结果；§3 的 SKIP 状态引自 06:33 全量基线。
- **未验证**：①`B` 非单位（如 `[1 0;0 0.5]`）时 TL 的 `P` 是否还错（按 §4(b) 应错，未实测）；②离散系统 `ss(...,ts)` 下 `kalman.m:84` 是否反而正确（离散式在离散系统下才是对的，未实测）；③MATLAB `kalman` 的 `NN`（交叉协方差）本实现完全不支持（未在本轮取证）。
- **不改的东西**：tol（1e-6）、`compare`、`matlab` 标志、7 条用例代码、runner、实现 `.m`。
- **证据归属**：TL 侧全部来自 `tensorlab-k44-e274fd2d-20261207-112909.exe`（P8 K2 + P9 K44 + P7 + L8 同树），**只能归因于该二进制**。

---

## 9. 证据清单（`docs/review/2026-12-07-kalman-nw2-evidence/`，18 文件）

| 文件 | 用途 |
|---|---|
| `p1_ss_nw2.m` / `tl_p1_ss_nw2.log` | `ss` 是否收 nw=2（rc=0，`size(B)=2 2`、`size(D)=1 2`） |
| `p2_kalman_nw2.m` / `tl_p2_kalman_nw2_R1.log` | `kalman` 在 nw=2 + `Q=eye(2)` 下返回 L/P 尺寸与数值 |
| `p3_kalman_nw1_q2x2.m` / `tl_p3_kalman_nw1_Q2x2_oldsetup.log` | 旧 setup 下的 TL 值（证明 `B` 被忽略：与 p2 逐位相同） |
| `p4_kalman_nw2_variants.m` / `tl_p4_kalman_nw2_2Q_R10.log` | `2*Q` 与 `R=10` 的 TL 值 |
| `p5_kalman_nw2_R0.m` / `tl_p5_kalman_nw2_R0.log` | `R=0`（rc=1，`R must be a positive scalar.`，无哨兵 = 真的报错） |
| `ml_nw2.m` / `ml_nw2_result.txt` | MATLAB 真值 A–G 七段（nw=2 合法、2Q、R=10、R=0→`kalman4`、旧调用→`kalman2`、nw=1 标量 Q 对照） |
| `ml_nw2_conv.m` / `ml_nw2_conv.txt` | MATLAB 输出契约：2 输出得 `ss` 估计器、3 输出得数值 `L`/`P`；`P*C'/R` 与 `L` 逐位相同 |
| `p6_kalman_nonidentity_G.m` / `tl_p6_kalman_nonidentity_G.log` | **K51 最小复现**（非单位 `B=[1 0;0 0.5]`）：TL `P22=0.25` vs MATLAB `0.0625`、`L1=0.2929` vs `0.4142` |
| `ml_refs.m` / `ml_refs_kalman_nw2.txt` | **7 条用例的 MATLAB 参照存档**（原样 2 输出 + 3 输出真值），供 V2.0 直接使用；含 `abn-6` 的 `kalman4` 与 `abn-7` 的 `MATLAB:UndefinedFunction` |

> 目录现有 **18 个文件**（14 原始 + p6 两个 + ml_refs 两个）。

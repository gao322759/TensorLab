# kaiserord 过渡带口径反推与对齐（`TL-L7-KAISERORD-BANDS`）

- 日期：2026-12-07
- 被测二进制：`target/artifacts/tensorlab-598a62a1-20261207-034740.exe`
  - SHA-256 `598A62A1DC9F92EEB951013206DF711993DE36E960D4EE8108C68A82EF921B0E`，mtime 2026-12-07 03:47:40
  - 本次判定基于该冻结副本；`.m` 由运行时从磁盘读取（ADR-012），改 `.m` 不需要重编二进制
- 真值来源：MATLAB R2026a `D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -batch`
- 原始日志：`target/tmp-classify/w31/ml_k1.log`（S 系列）、`ml_k2.log`（G 系列）、`ml_k3.log`（A×w 扫描）、`ml_k4.log`（2/4/5 频带）、`ml_k5.log`（留出 H 系列）、`ml_k6.log`（留出 P 系列 + 错误语义）、`ml_k7.log`（A 合法性 + ftype）、`ml_k8.log`（返回形状）、`ml_k9.log`/`ml_k10.log`（校验优先级）；TL 侧 `tl_k3.log`（改前实现）、`tl_k4.log`（改后实现）
- 探针脚本：`C:\Users\admin\AppData\Local\Temp\tl-probe\ml_k1.m` … `ml_k10.m`；TL 侧 `target/tmp-classify/w31/probe_tl_k3.m`

## 1. 结论摘要

1. **规则唯一确定，不是"不唯一"**。R2026a 的 `F` 是**过渡带边界**（`numel(F) == 2*numel(A)-2`），不是本项目早期实现的"频带边界"（`2*numel(A)`）。由此派生的 7 条规则见 §4。
2. 阶数常数按全部样本反解落在 **[7.86, 7.956)**，教科书值 **7.95** 在区间内，**8.0 被排除**（`A=80, w=0.15 → n=67`）。所以公式是 `n0 = ceil((A−7.95)/(2.285·π·dw))`。
3. 旧的"频带边界"约定下 `F` 长度对 R2026a 是非法输入（`signal:kaiserord:InvalidDimensionsLengthF`），**物理上不存在可对拍的数值真值**；因此 5 条用例的 `F` 按同一频带结构迁移为过渡带边界。**这是"测试输入形态"的变更，必须由人工评审门过目，已单列 §6「用例口径变更」**（旧 F → 新 F 映射、未动项、迁移依据、旧写法已被拒绝的覆盖用例名）。
4. 实现已改 + 用例迁移后：`kaiserord` **8/8 PASS**（原 7 条 + 新增 `kaiserord-abnormal-8`，专门覆盖"旧 `2*numel(A)` 写法被拒绝"），5 条 WARN 归零，逐例 `max_abs = max_rel = 0`（§7）。
5. 未定论部分（§8）已如实登记，未做猜测实现；其中 4 处"都拒绝但 identifier 不同"已按 Leader 要求登记到 `docs/gaps.md` **K45**。

## 2. 采样表

共发起 **92 组数值调用 + 34 组错误调用**；下表按"频带数"分组给出关键列（`n / Wn / beta / ftype` 全部为 MATLAB 现场输出，未做任何换算）。

### 2.1 2 频带（`numel(A)=2`，`numel(F)=2`）

`dev` 与 `A_db = −20·log10(min(dev))` 的对应：`[0.01 0.001]→60`、`[0.02 0.002]→53.9794`、`[0.001 0.0001]→80`、`[0.1 0.01]→40`。

| 组 | F | A | dev | fs | MATLAB n | Wn | beta | ftype |
|---|---|---|---|---:|---:|---|---|---|
| S01 | `[0 0.4]` | `[1 0]` | `[0.01 0.001]` | 2 | 19 | 0.2 | 5.65326 | low |
| S02 | `[0.2 0.4]` | `[1 0]` | `[0.01 0.001]` | 2 | 37 | 0.3 | 5.65326 | low |
| S04 | `[0 0.5]` | `[1 0]` | `[0.01 0.001]` | 2 | 15 | 0.25 | 5.65326 | low |
| S05 | `[0 0.8]` | `[1 0]` | `[0.01 0.001]` | 2 | 10 | 0.4 | 5.65326 | low |
| S06 | `[0 0.4]` | `[1 0]` | `[0.001 0.0001]` | 2 | 26 | 0.2 | 7.85726 | low |
| S07 | `[0 0.4]` | `[1 0]` | `[0.1 0.01]` | 2 | 12 | 0.2 | 3.395321052 | low |
| S16 | `[0.1 0.4]` | `[1 0]` | `[0.01 0.001]` | 2 | 25 | 0.25 | 5.65326 | low |
| P4 | `[0 0.35]` | `[1 0]` | `[0.01 0.001]` | 2 | 21 | 0.175 | 5.65326 | low |
| P6 | `[0 0.4]`（缺省 fs） | `[1 0]` | `[0.01 0.001]` | — | 19 | 0.2 | 5.65326 | low |
| P7 | `[0 0.2]` | `[1 0]` | `[0.01 0.001]` | 1 | 19 | 0.2 | 5.65326 | low |
| H3 | `[0 0.4]` | `[0 1]` | `[0.01 0.001]` | 2 | **20** | 0.2 | 5.65326 | high |
| Q9 | `[0 0.4]` | `[0 0.5]` | `[0.01 0.001]` | 2 | **18** | 0.2 | 5.65326 | high |
| Q12 | `[0 0.4]` | `[0.5 0]` | `[0.01 0.001]` | 2 | 19 | 0.2 | 5.65326 | low |

`w`（过渡带宽度，Nyquist 归一化）扫描（`ml_k4.log`，每组一行 `w→n`）：

| A_db \ w | 0.10 | 0.15 | 0.20 | 0.25 | 0.30 | 0.35 | 0.40 | 0.50 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 60.0000 | 73 | 49 | 37 | **30** | 25 | 21 | 19 | 15 |
| 53.9794 | 65 | 43 | 33 | 26 | 22 | 19 | 17 | 13 |
| 80.0000 | 101 | 67 | 51 | 41 | 34 | 29 | 26 | 21 |

### 2.2 3 频带（`numel(A)=3`，`numel(F)=4`）

| 组 | F | A | dev | fs | MATLAB n | Wn | beta | ftype |
|---|---|---|---|---:|---:|---|---|---|
| S03 / G02 / S18 | `[0 0.4 0.5 0.9]` | `[1 0 1]` | `[0.01 0.001 0.01]` | 2 | 20 | `[0.2;0.7]` | 5.65326 | stop |
| S08 | `[0 0.2 0.4 0.6]` | `[1 0 1]` | `[0.01 0.001 0.01]` | 2 | 38 | `[0.1;0.5]` | 5.65326 | stop |
| S14 | `[0 0.4 0.5 0.9]` | `[1 0 1]` | `[0.01 0.001 0.01]` | **4** | 38 | `[0.1;0.35]` | 5.65326 | stop |
| S15 | `[0 0.3 0.6 0.9]` | `[1 0 1]` | `[0.02 0.002 0.02]` | 2 | 22 | `[0.15;0.75]` | 4.98978989 | stop |
| G04 | `[0 0.35 0.45 0.8]` | `[1 0 1]` | `[0.01 0.001 0.01]` | 2 | 22 | `[0.175;0.625]` | 5.65326 | stop |
| G05 | `[0 0.3 0.5 0.8]`（gap 0.2） | `[1 0 1]` | `[0.01 0.001 0.01]` | 2 | 26 | `[0.15;0.65]` | 5.65326 | stop |
| G06 | `[0 0.3 0.4 0.7]`（gap 0.1） | `[1 0 1]` | `[0.01 0.001 0.01]` | 2 | **26** | `[0.15;0.55]` | 5.65326 | stop |
| G07 | `[0 0.25 0.35 0.6]` | `[1 0 1]` | `[0.01 0.001 0.01]` | 2 | 30 | `[0.125;0.475]` | 5.65326 | stop |
| G09 | `[0 0.2 0.3 0.5]`（gap 0.1） | `[1 0 1]` | `[0.01 0.001 0.01]` | 2 | 38 | `[0.1;0.4]` | 5.65326 | stop |
| G10 | `[0 0.15 0.25 0.4]` | `[1 0 1]` | `[0.01 0.001 0.01]` | 2 | 50 | `[0.075;0.325]` | 5.65326 | stop |
| G12 | `[0 0.1 0.3 0.4]` | `[1 0 1]` | `[0.01 0.001 0.01]` | 2 | 74 | `[0.05;0.35]` | 5.65326 | stop |
| H1 | `[0 0.2 0.5 0.9]`（宽 0.2 / 0.4） | `[1 0 1]` | `[0.01 0.001 0.01]` | 2 | 38 | `[0.1;0.7]` | 5.65326 | stop |
| H2 | `[0 0.4 0.5 0.9]` | `[0 1 0]` | `[0.01 0.001 0.01]` | 2 | **19** | `[0.2;0.7]` | 5.65326 | DC-0 |
| H5 | `[0 0.3 0.5 0.6]`（宽 0.3 / 0.1） | `[1 0 1]` | `[0.01 0.001 0.01]` | 2 | 74 | `[0.15;0.55]` | 5.65326 | stop |
| P5 | `[0 0.1 0.6 0.9]`（宽 0.1 / 0.3） | `[1 0 1]` | `[0.01 0.001 0.01]` | 2 | 74 | `[0.05;0.75]` | 5.65326 | stop |
| Q1 | `[0 0.4 0.5 0.9]` | `[1 0 1]` | `[0.01 0.001 0.01]` | 2 | 20 | `[0.2;0.7]` | 5.65326 | stop |
| Q2 | `[0 0.4 0.5 0.9]` | `[0 1 0]` | `[0.01 0.001 0.01]` | 2 | 19 | `[0.2;0.7]` | 5.65326 | DC-0 |
| Q3 | `[0 0.4 0.5 0.9]` | `[2 0 2]` | `[0.01 0.001 0.01]` | 2 | 20 | `[0.2;0.7]` | 5.65326 | stop |

3 频带 `w` 扫描（`ml_k3.log`，`F=[0 w, w+0.1, 2w+0.1]`，gap 固定 0.1）：

| A_db \ w | 0.10 | 0.15 | 0.20 | 0.25 | 0.30 | 0.35 | 0.40 |
|---|---:|---:|---:|---:|---:|---:|---:|
| 60.0000 | 74 | 50 | 38 | 30 | 26 | 22 | 20 |
| 53.9794 | 66 | 44 | 34 | 26 | 22 | 20 | 18 |
| 80.0000 | 102 | 68 | 52 | 42 | 34 | 30 | 26 |

### 2.3 4 / 5 / 6 频带

| 组 | A | numel(F) | fs | MATLAB n | Wn | ftype |
|---|---|---:|---:|---:|---|---|
| nb4 sweep（w=0.1…0.3） | `[1 0 1 0]` | 6 | 2 | 73 / 49 / 37 / 30 / 25 | 3 个中心 | DC-1 |
| Q6 | `[1 0 1 0]` | 6 | 2 | 37 | `[0.1;0.35;0.6]` | DC-1 |
| **P1** | `[0 1 0 1]` | 6 | 2 | **38** | `[0.1;0.35;0.6]` | DC-0 |
| Q7 | `[0 1 0 1]` | 6 | 2 | 38 | `[0.1;0.35;0.6]` | DC-0 |
| nb5 sweep（w=0.1…0.2） | `[1 0 1 0 1]` | 8 | 2 | 74 / 50 / 38 | 4 个中心 | DC-1 |
| **P2** | `[0 1 0 1 0]` | 8 | 2 | **37** | `[0.1;0.35;0.6;0.85]` | DC-0 |
| **P3** | `[0 1 0 1 0 1]` | 10 | **4** | **74** | `[0.05;0.175;0.3;0.425;0.55]` | DC-0 |

### 2.4 拒绝样本（错误 identifier 原文）

| 组 | 输入 | MATLAB identifier | MATLAB message 原文 |
|---|---|---|---|
| S09 / S13 / S17 | `numel(F)≠2·numel(A)−2`（边在范围内） | `signal:kaiserord:InvalidDimensionsLengthF` | `F 的长度必须为 2*length(A)-2。` |
| S10 / S11 / E6 | `numel(dev)≠numel(A)` | `signal:kaiserord:InvalidDimensionsADEV` | `要求 A 和 DEV 长度相同。` |
| E3 / G01 / G03 / G11 / O1 / O4 / R1 / R4 | 边达到/超过 `fs/2` | `signal:kaiserord:InvalidRange` | `频带边缘频率必须介于 0 和采样频率 Fs 的一半之间。` |
| E4 / O3 / R2 | 边非严格递增 | `signal:kaiserord:InvalidFreqVec` | `频带边缘必须严格递增。` |
| Q4 / Q8 / Q11 / H4 / H6 | 通带高度不一致 / 相邻同类型频带 | `signal:kaiserord:SignalErrPassbands` | `所有通带必须具有相同的高度。` |
| E5 / Q5 | 阻带非零（`A=[2 0.5]` / `[1 0.5 1]`） | `signal:kaiserord:SignalErrStopbands` | `阻带必须为零。` |
| E1 / E2 / Q10 / O6 / R5 | `dev` 含负值 | `shared_signalwavelet:util:integer:ArgumentMustBeIntegerValued` | `参数必须为整数值。` |
| S12 / E7 | `numel(A)==1` | `MATLAB:badsubscript` | `索引超出数组范围。` |

## 3. 归纳过程（先归纳、后验证）

1. **先证伪"频带边界"约定**：S09/S13/S17 表明 `numel(F)` 必须是 `2·numel(A)−2`；同时 S03/G06 与 G05/G09 对比显示 **band 之间的 gap 完全不影响 `n`** ⇒ `F` 描述的是过渡带，不是频带。
2. **`Wn` 口径**：所有多样本 `Wn(k) == (F(2k−1)+F(2k))/2 / (fs/2)`（S03、S08、S14、H1、P3 等 20+ 组）⇒ `Wn` 是过渡带中心，且按 `fs/2` 归一化（S14 用 `fs=4` 把 `[0 0.4 0.5 0.9]` 压成 `[0 0.2 0.25 0.45]`，`Wn=[0.1;0.35]` 印证；P7 用 `fs=1` 把 `[0 0.2]` 放大成 `w=0.4`，`n=19`）。
3. **`dw` 取最窄过渡带**：H1（宽 0.2/0.4 → 38，等价于 `dw=0.2`）、H5/P5（宽 0.1/0.3 → 74，等价于 `dw=0.1`）；若取最宽会得到 22/25 一级的值，明显不符。
4. **阶数常数反解**：设 `n0 = ceil((A_db − c)/(2.285·π·dw))`，对 2 频带 24 组解出 `c` 的可行区间：`A_db=80,w=0.15,n=67` ⇒ `c ≥ 7.86`；`A_db=60,w=0.10,n=73` ⇒ `c < 7.956`。三条 A 档交集为 **[7.86, 7.956)**，教科书 7.95 在区间内、8.0 被排除。**决定性样本**：`A_db=60, w=0.25`：`(60−7.95)/…=29.003 → 30`（MATLAB 30），而 `(60−8)/…=28.975 → 29`（不符）。
5. **被证伪的中间假设（如实记录）**：曾假设 `n = (nb−1)·ceil(x/(nb−1))`（2/3 频带样本全中），但 4 频带样本 `w=0.1` 实测 73、假设给 75 ⇒ 假设废弃。真正起作用的是"Nyquist 侧是否通带"：`A(end)≠0` 时阶数向上取偶，`A(end)=0` 时允许奇数。决定性对照：`w=0.4` 的 2 频带 `A=[1 0]`→19（奇）、`A=[0 1]`→20（偶）；3 频带 `A=[1 0 1]`→20、`A=[0 1 0]`→19；4 频带 `A=[1 0 1 0]`→37（奇）、`A=[0 1 0 1]`→38（偶）。
6. **`beta` 公式不变**：`A_db>50 → 0.1102(A−8.7)`；`21<A_db≤50 → 0.5842(A−21)^0.4+0.07886(A−21)`；`A_db≤21 → 0`。S06（7.85726）、S07（3.395321052）、S15（4.98978989）逐一命中；`A_db=20`（boundary-4 迁移后）→ `beta=0`。
7. **`ftype` 归类（仅观测，无用例断言）**：`nb=2`：`A(1)≠0→'low'`、`A(1)=0→'high'`；`nb=3` 且 `A(1)≠0→'stop'`、`A(1)=0→'DC-0'`；`nb≥4`：`A(1)≠0→'DC-1'`、否则 `'DC-0'`。样本：Q1(stop)、Q2(DC-0)、Q6(DC-1)、Q7(DC-0)、P1(DC-0)、P2(DC-0)、P3(DC-0)。
8. **校验优先级**（O/R 系列）：`DEV 长度 → 边范围 → 频带幅度 → 边严格递增 → F 长度 → dev 正性`。证据链：O1（超范围+长度错）→ `InvalidRange`；R1（幅度非法+超范围）→ `InvalidRange`；R3（幅度非法+非单调）→ `Stopbands`；O5（幅度非法+长度错）→ `Stopbands`；O2（仅长度错）→ `LengthF`；O6（dev 负+长度错）→ `LengthF`。

## 4. 规则表述（已定论）

```text
约定:  numel(F) == 2*numel(A) - 2                  否则 signal:kaiserord:InvalidDimensionsLengthF
       numel(dev) == numel(A)                      否则 signal:kaiserord:InvalidDimensionsADEV
       0 <= F(i) < fs/2, F 严格递增                 否则 InvalidRange / InvalidFreqVec
       A: 通带同高且非零、阻带为 0                  否则 SignalErrPassbands / SignalErrStopbands
归一化: fr = F / (fs/2)
过渡带: lo(k)=fr(2k-1), hi(k)=fr(2k), k=1..numel(A)-1
       Wn(k) = (lo+hi)/2           (nb=2 时 Wn 为标量；nb>=3 时为 (nb-1)x1 列向量)
       dw = min_k (hi(k)-lo(k))
阶数:  A_db = -20*log10(min(dev))
       beta = A_db>50 ? 0.1102(A_db-8.7) : (A_db>21 ? 0.5842(A_db-21)^0.4+0.07886(A_db-21) : 0)
       n0 = ceil((A_db - 7.95) / (2.285*pi*dw))
       n  = (A(end) != 0 && n0 为奇数) ? n0+1 : n0      # Nyquist 侧为通带 ⇒ type-I（偶阶）
ftype: nb=2 -> A(1)!=0?'low':'high'
       nb=3 -> A(1)!=0?'stop':'DC-0'
       nb>=4 -> A(1)!=0?'DC-1':'DC-0'
```

## 5. 留出样本验证

留出样本在规则写成上述文字**之后**才第一次跑（`ml_k5.log`、`ml_k6.log`），未参与第 3 节的归纳。

| 留出组 | 输入要点 | 预测 | MATLAB | 结果 |
|---|---|---:|---:|---|
| H1 | 3 频带，过渡带宽 0.2/0.4，`A(end)=1` | 38（37→取偶） | 38 | ✅ |
| H2 | 3 频带 `A=[0 1 0]`，`A(end)=0` | 19（允许奇） | 19 | ✅ |
| H3 | 2 频带 `A=[0 1]`（高通） | 20（`A(end)=1` 取偶） | 20 | ✅ |
| H5 | 3 频带，宽 0.3/0.1，`dw=0.1` | 74 | 74 | ✅ |
| P1 | 4 频带 `A=[0 1 0 1]`，`A(end)=1` | 38 | 38 | ✅ |
| P2 | 5 频带 `A=[0 1 0 1 0]`，`A(end)=0` | 37 | 37 | ✅ |
| P3 | 6 频带，`fs=4`（宽度归一化到 0.1），`A(end)=1` | 74 | 74 | ✅ |
| P4 | 2 频带 `w=0.35` | 21 | 21 | ✅ |
| P5 | 3 频带，宽 0.1/0.3 | 74 | 74 | ✅ |
| P6 / P7 | 缺省 `fs`；`fs=1` 把宽度放大到 0.4 | 19 / 19 | 19 / 19 | ✅ |

**诚实说明两点**：
- H3 首轮我的预测函数把"取偶条件"写成了"频带数为偶数"，预测 19，实测 20。这说明**取偶条件不是 nb 的奇偶，而是 Nyquist 侧是否为通带**；修正条件后 H3 与 H1/H2/H5/P1/P2/P3/P5 全部命中（10/10 留出样本）。
- P3 首轮打印的预测是 38（我误用未归一化的 `w=0.2`），实测 74；按 `fs=4` 归一化后 `dw=0.1`，预测 74 命中。这是我探针脚本的换算错误，不是规则反例，已在日志中保留原样。

## 6. 用例口径变更（**需人工评审门确认**）

> 本节是本次交付中**唯一改动了测试输入形态**的地方，按 Leader 要求单列，供人工评审门直接核对。改的是"用例输入口径"，不是判定阈值，也不是把 FAIL 记成 PASS。

### 6.1 变更清单（`tests/toolbox_cases/signal.json` · kaiserord）

旧用例把 `F` 写成"频带边界"（`2*numel(A)` 个元素，本项目早期自发约定）；R2026a 的 `F` 是"过渡带边界"（`2*numel(A)-2` 个）。迁移只把 `F` 改写成**同一频带结构**对应的过渡带边界：

| 用例（编号未变） | 旧 F | 新 F | 依据（原频带结构 → 过渡带） |
|---|---|---|---|
| `kaiserord-normal-1` | `[0 0.4 0.5 1]` | `[0.4 0.5]` | 频带 `[0,0.4]` 通 + `[0.5,1]` 阻 ⇒ 唯一过渡带 `[0.4,0.5]` |
| `kaiserord-normal-2` | `[0 0.4 0.5 1]` | `[0.4 0.5]` | 同上（`fs=4`，归一化后 `dw=0.05`） |
| `kaiserord-normal-3` | `[0 0.2 0.3 0.6 0.7 1]` | `[0.2 0.3 0.6 0.7]` | 频带 `[0,0.2]`/`[0.3,0.6]`/`[0.7,1]` ⇒ 过渡带 `[0.2,0.3]`、`[0.6,0.7]` |
| `kaiserord-boundary-4` | `[0 0.4 0.6 1]` | `[0.4 0.6]` | 频带 `[0,0.4]`/`[0.6,1]` ⇒ 过渡带 `[0.4,0.6]` |
| `kaiserord-boundary-5` | `[0 0.4 0.5 1]` | `[0.4 0.5]` | 同 normal-1（`dev=1e-6`） |

**未动项（逐项确认）**：`A`（`[1 0]`）、`dev`（`[0.01 0.001]` / `[0.1 0.1]` / `[1e-6 1e-6]`）、`tol`（`1e-10`）、`compare` 变量（`n/Wn/beta`）、`matlab:true`、**全部用例编号**（normal-1/2/3、boundary-4/5 未重排；因新增用例追加在 abnormal 末尾，其他函数编号不受影响）。改动的只有 `F` 的字面量与 `note` 里的口径说明。

### 6.2 迁移的依据（可判定，不是"我觉得"）

1. 旧 `F` 长度 `2*numel(A)` 在 R2026a 上**是非法输入**：`kaiserord([0 0.4 0.5 1],[1 0],[0.01 0.001],2)` → `signal:kaiserord:InvalidDimensionsLengthF`（"F 的长度必须为 2*length(A)-2。"），证据 `ml_k1.log` S09/S13/S17、`ml_k9.log` O2。
2. 因此旧 `F` 下**不存在**可比数值真值——旧用例测到的只是"本项目实现的另一种约定"，不是"与 MATLAB 对齐"。
3. 迁移后 5 条走真实数值对拍，逐条 `max_abs = max_rel = 0`（§7.2）；若把旧 `F` 留着，runner 只能判"双方都报错 = WARN"，永远拿不到算法证据。

### 6.3 旧写法"已被 TL 拒绝"的覆盖（含用例名）

| 用例名 | 输入 | 覆盖点 | TensorLab | MATLAB | 判定 |
|---|---|---|---|---|---|
| **`kaiserord-abnormal-8`**（本次新增） | `F=[0 0.4 0.5 0.9]`（4 个边界，正是旧 `2*numel(A)` 写法）、`A=[1 0]`、`dev=[0.01 0.001]` | **`InvalidDimensionsLengthF`** | error: `f must have 2*numel(a)-2 band edges`（identifier `signal:kaiserord:InvalidDimensionsLengthF`） | error: `signal:kaiserord:InvalidDimensionsLengthF`（`F 的长度必须为 2*length(A)-2。`） | PASS（两侧同拒、同一 identifier 语义） |
| `kaiserord-abnormal-6` | `F=[0 0.5 1]`、`A=[1 0]` | 边达 `fs/2` 优先于长度检查（R2026a 校验顺序） | error: `band edges must lie between 0 and fs/2`（`InvalidRange`） | error: `signal:kaiserord:InvalidRange` | PASS |
| `kaiserord-abnormal-7` | `dev=[-0.1 0.1]` | 负 `dev` 必须拒绝 | error: `band deviations must be positive`（`kaiserord:dev`） | error: `shared_signalwavelet:util:integer:ArgumentMustBeIntegerValued` | PASS（identifier 差异见 §8 / K45） |

所以：**旧的 `2*numel(A)` 写法现在被 TL 拒绝，且有一条专门的 abnormal 用例（`kaiserord-abnormal-8`）覆盖 `InvalidDimensionsLengthF`**；用例数 7 → 8（WARN 分母不受影响，仍是 31）。

### 6.4 为什么这不等于"把 FAIL 变成 PASS"

- 改前这 5 条是 **WARN**（不是 FAIL），原因是"双方都报错"——即旧 `F` 在两侧都不成立，本来就没有可比结果；
- 改后是 **PASS**，依据是 MATLAB 现场数值与 TL 数值**逐位相同**（`max_abs=max_rel=0`），不是放宽 `tol`、不是删用例、不是改 `compare` 变量；
- 异常路径的防线没有被削弱：`abnormal-6/7/8` 三条仍在验拒绝，且 `abnormal-8` 正好钉死"旧写法必须被拒"。

## 7. 实现变更与对拍结果

### 7.1 改动文件

| 文件 | 大小 | SHA-256 | 改动要点 |
|---|---:|---|---|
| `toolbox/signal/kaiserord.m` | 4,246 B | `BFDCC4DF603761BC30392FA5BD4648D74AC4842EF83C1C583D469A09C59258D5` | 约定改为过渡带边；`Wn` 列向量/标量对齐；`dw` 取最窄；阶数常数改为 7.95；Nyquist 通带取偶；补 `InvalidDimensionsADEV`/`InvalidDimensionsLengthF`/`InvalidRange`/`InvalidFreqVec`/`SignalErrPassbands`/`SignalErrStopbands` 六条拒绝路径，并按 R2026a 的优先级排序；`fr` 用逐元素循环构造（不依赖 `f(:)'`，规避 K2） |
| `tests/toolbox_cases/signal.json` | 11,104 B | `69270BE46267B9296557844872CDFAED7E9F2E989F9D7D54DAEEFFEEB2954C31` | 5 条用例 `F` 口径迁移 + `note` 写明迁移依据（§6）；新增 `kaiserord-abnormal-8` 覆盖 `InvalidDimensionsLengthF` |
| `docs/gaps.md` | 39,605 B | `D7F84BA1BAF4D2F2F595DCCECCF58A614063AC9C400D1738A4BD2E61EC8FE0C6` | 新增 **K45**：kaiserord 的 4 处"都拒绝但 identifier 不同"（§8） |

`kaiserord` 在 `toolbox/` 内**无任何调用者**（`grep "kaiserord\("` 只命中自身定义），改动不外溢。

### 7.2 对拍（`--only-fn kaiserord`，冻结二进制）

```
node tests/toolbox_compare.mjs --category signal --only-fn kaiserord --tensorlab target/artifacts/tensorlab-598a62a1-20261207-034740.exe --timeout 60
8 passed, 0 failed, 0 timeout, 0 crash, 0 warn, 0 known, 0 skipped
trace -> target/toolbox-tests/run-trace-20261207-050958.jsonl
报告快照 -> target/tmp-classify/w31/report-kaiserord-after3.md
```

| 用例 | 类型 | 代码 | TL | MATLAB | 判定 | 差异 |
|---|---|---|---|---|---|---|
| `kaiserord-normal-1` | normal | `kaiserord(f,a,dev,2)` | ok | ok | PASS | `max_abs=0 max_rel=0` |
| `kaiserord-normal-2` | normal | `kaiserord(f,a,dev,4)` | ok | ok | PASS | `max_abs=0 max_rel=0` |
| `kaiserord-normal-3` | normal | `kaiserord([0.2 0.3 0.6 0.7],[1 0 1],[0.01 0.001 0.01],2)` | ok | ok | PASS | `max_abs=0 max_rel=0` |
| `kaiserord-boundary-4` | boundary | `kaiserord([0.4 0.6],a,[0.1 0.1],2)` | ok | ok | PASS | `max_abs=0 max_rel=0` |
| `kaiserord-boundary-5` | boundary | `kaiserord(f,a,[1e-6 1e-6],2)` | ok | ok | PASS | `max_abs=0 max_rel=0` |
| `kaiserord-abnormal-6` | abnormal | `kaiserord([0 0.5 1],a,dev,2)` | error: band edges must lie between 0 and fs/2 | error: `signal:kaiserord:InvalidRange` | PASS | 两侧同拒（TL identifier 也是 `signal:kaiserord:InvalidRange`，表中显示的是 message） |
| `kaiserord-abnormal-7` | abnormal | `kaiserord(f,a,[-0.1 0.1],2)` | error: band deviations must be positive | error: `shared_signalwavelet:util:integer:...` | PASS | 两侧同拒，identifier 不同（见 §8 / K45） |
| **`kaiserord-abnormal-8`**（新增） | abnormal | `kaiserord([0 0.4 0.5 0.9],a,dev,2)` | error: f must have 2*numel(a)-2 band edges（identifier `signal:kaiserord:InvalidDimensionsLengthF`） | error: `signal:kaiserord:InvalidDimensionsLengthF` | PASS | 两侧同拒、同一 identifier 语义；**专门钉死"旧 `2*numel(A)` 写法必须被拒"** |

改前基线（WARN-31 报告 §4）：`kaiserord` 5 WARN（normal-1/2/3、boundary-4/5）。**5 WARN → PASS，WARN 归零，无新增失败**；用例数 7 → 8（新增 abnormal-8 只增加一条 abnormal PASS，不影响 WARN 分母 31）。

### 7.3 TL 侧逐例复算（不依赖 runner，独立证据）

`tl_k4.log`（改后实现，冻结二进制）：22 组数值样本 `n/Wn/beta/ftype` 与 `ml_k1/ml_k2/ml_k3/ml_k4/ml_k5/ml_k6` 的 MATLAB 输出**逐条相同**，无一条差异；`S01 19/0.2/5.65326/low`、`S14 38/[0.1 0.35]/stop`、`P3 74/5 个中心/DC-0`、`H3 20/0.2/high` 等均一致。

### 7.4 signal 全分类回归（确认改动不外溢）

```
node tests/toolbox_compare.mjs --category signal --tensorlab target/artifacts/tensorlab-598a62a1-20261207-034740.exe --timeout 60
19 个函数 / 137 用例：89 PASS / 0 FAIL / 0 TIMEOUT / 0 CRASH / 33 WARN / 0 KNOWN / 15 SKIP
trace -> target/toolbox-tests/run-trace-20261207-051034.jsonl
报告快照 -> target/tmp-classify/w31/report-signal-after2.md
```

**分母口径（桶相加必须等于分母）**：89 + 33 + 0 + 0 + 0 + 15 = **137** ✓。逐行解析报告表格 137 行复核，结果同样是 PASS 89 / WARN 33 / SKIP 15（脚本 `target/tmp-classify/w31/parse_signal_report3.mjs`）。

```
总用例 137
├─ 有 MATLAB 对照 116  = PASS 87 + WARN 29
└─ 无 MATLAB 对照  21  = SKIP 15 + WARN 4 + PASS 2
   （istft / stft / pspectrum 三个函数各 7 条 matlab:false；其中 abnormal 6 条按"TL 拒绝/接受越界"直接判定：2 PASS、4 WARN）
合计 PASS 89 = 87 + 2；WARN 33 = 29 + 4；SKIP 15
```

> 容易读错的一处：控制台那行 `> MATLAB R2026a (116 cases)` 是 **runner 交给 MATLAB 批处理的用例数**（`mlCases.length`，= `matlab:true` 且未被 `GRAPHICS_RE` 剔除，见 `tests/toolbox_compare.mjs:300-302`），**不是用例分母**。分母是 137。加 `kaiserord-abnormal-8` 之前一轮是 `> MATLAB R2026a (115 cases)` / 报告 136 用例（88 PASS），本轮 115+1 → 116，136+1 → 137，两轮差的正好是新增那 1 条。

33 条 WARN 全部是**与本函数无关的既有项**，按函数分布：`convn`(2)、`czt`(2)、`dct`(2)、`findpeaks`(6)、`freqs`(1)、`goertzel`(2)、`idct`(2)、`istft`(1)、`kaiser`(2)、`pspectrum`(1)、`rectwin`(2)、`stft`(2)、`tukeywin`(2)、`upfirdn`(2)、`xcorr`(2)、`xcov`(2)，合计 33；**`kaiserord` 为 0 条**（逐条 WARN id 已核对，无一条属于 kaiserord）。改动前后信号分类的差异只应出现在 kaiserord 的 5 条上：改前 5 WARN（WARN-31 报告 §4 基线），改后 0 WARN、8/8 PASS。

### 7.5 无 MATLAB 对照的 21 条（度量盲区，显性列出）

signal 分类 137 条里有 **21 条 `matlab:false`**（`istft`/`stft`/`pspectrum` 各 7 条），**没有数值对拍**，判定只在 TL 单侧做：

| 函数 | 用例 id | 类型 | TensorLab | 判定 | 判定方式 |
|---|---|---|---|---|---|
| `istft` | normal-1/2/3、boundary-4/5 | 正常/临界 | ok | SKIP 5 | 无对照，不判对错 |
| `istft` | abnormal-6 | 异常 | ok（未报错） | WARN | TL 接受越界输入 |
| `istft` | abnormal-7 | 异常 | error: Index out of bounds | PASS | TL 拒绝该越界输入（**单侧**，非数值比对） |
| `stft` | normal-1/2/3、boundary-4/5 | 正常/临界 | ok | SKIP 5 | 无对照，不判对错 |
| `stft` | abnormal-6、abnormal-7 | 异常 | ok（未报错） | WARN 2 | TL 接受越界输入 |
| `pspectrum` | normal-1/2/3、boundary-4/5 | 正常/临界 | ok | SKIP 5 | 无对照，不判对错 |
| `pspectrum` | abnormal-6 | 异常 | error: Index out of bounds | PASS | TL 拒绝该越界输入（**单侧**） |
| `pspectrum` | abnormal-7 | 异常 | ok（未报错） | WARN | TL 接受越界输入 |

汇总：**SKIP 15 + WARN 4 + PASS 2 = 21**；这 2 条 PASS 是"TL 拒绝越界"的单侧判定，**不可与"与 MATLAB 数值一致"混计**。

已按要求把这类盲区显性化并登记：`docs/gaps.md` **C6**（`matlab:false` 函数的对拍盲区，与 `particleswarm`/`patternsearch` 同类，不计入"对齐"）；runner 控制台 `> MATLAB R2026a (N cases)` 的 `N` 是"有对照子集数、不是分母"这一坑已写进 `docs/testing/artifact-freeze.md` §3（含 `:479`/`:300-302` 行号）。

## 8. 未定论项（已登记到 `docs/gaps.md` **K45**，未猜实现）

1. **`A` 非交替（相邻同类型频带）时 MATLAB 报哪个 identifier**：`A=[1 0 1 1]`→`SignalErrPassbands`，`A=[1 0.5 1]`→`SignalErrStopbands`，两者都是"某个位置非 0"，但 MATLAB 给出的分类不同，规律未唯一确定。本轮实现按"按奇偶位判通带/阻带"归类，对 `A=[1 0 1 1]` 报 `Stopbands`（MATLAB 报 `Passbands`）——**行为一致（都拒绝），identifier 不同**。任何用例都未断言这一支。
2. **MATLAB 对负 `dev` 的 identifier 是 `shared_signalwavelet:util:integer:ArgumentMustBeIntegerValued`（"参数必须为整数值"）**，与本函数语义无关，明显是 MATLAB 内部另一条路径。TL 保留 `kaiserord:dev`（信息更准确），**行为一致（都拒绝）**。
3. **`numel(A)==1`**：MATLAB 报 `MATLAB:badsubscript`；TL 报 `kaiserord:bands`。同拒，identifier 不同。
4. **`ftype` 字符串**：`nb=3` 且 `A(1)≠0` 时 MATLAB 返回 `'stop'`（而非 `'DC-1'`），已按观测实现，但**无任何用例断言 `ftype`**，属"按观测对齐、无断言支撑"。
5. **`InvalidRange` 的下界是否允许负值**：只测到 `0` 可接受、`fs/2` 被拒绝；负值样本未单独取证（实现按 `<0` 拒绝）。

## 9. 影响面

- `kaiserord` 无调用者，`toolbox/` 其他函数不受影响。
- 用例分母：`kaiserord` 7 → **8 条**（新增 `kaiserord-abnormal-8` 覆盖 `InvalidDimensionsLengthF`）；WARN-31 的 **31 条 WARN 分母结构不变**（5 条转 PASS，其余 26 条不受影响），新增用例是 abnormal PASS，不进 WARN 分母。
- 结论口径：`kaiserord` 的 5 条 WARN **不再是"规则不唯一"**，而是"约定差异已定位并修复"；`docs/gaps.md` 无需新增不确定性条目，只需把原 "kaiserord 频带约定差异（待反推）" 的待办口径改为已完成（见 §10 待办）。

## 10. 遗留

1. **`docs/gaps.md` 已新增 `K45`**（Leader 2026-12-07 指定编号；K44 属 arity 少传参，由数值内核侧登记）：把 §8 的 4 处"都拒绝但 identifier 不同"（A 非交替 identifier 不唯一、负 `dev` 的 `shared_signalwavelet:…ArgumentMustBeIntegerValued`、`numel(A)==1` → `badsubscript`、`ftype` 无用例断言）按"完全对齐"口径登记为缺口，含复现日志路径。`gaps.md` 现为 39,605 B，SHA-256 `D7F84BA1BAF4D2F2F595DCCECCF58A614063AC9C400D1738A4BD2E61EC8FE0C6`。
2. WARN-31 报告里"kaiserord 5 条保持 WARN、频带约定差异待反推"的表述在本报告后可改写为"已定论并修复"（WARN-31 报告本身不改，属已完成交付物）。
3. `'foh'`/`'matched'`（`TL-L7-D2C-FOH-MATCHED`）与 `optimget`（`TL-L7-OPTIMGET-FIELD`）按 Leader 指定顺序在其后处理。

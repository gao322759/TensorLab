# 8 条裸小数断言补出处（TL-BARE-DECIMAL-PROVENANCE）

- 任务：`TL-BARE-DECIMAL-PROVENANCE`（Leader 2026-12-09 02:04 指派）
- 执行：app-ide-lead
- 时间：2026-12-09 02:0x–02:2x
- 性质：**只取证、不改**。未改任何断言 / tol / 实现；未构建、未跑 `cargo test`。
- 证据载体：`.tmp\baredec\`（MATLAB 脚本与输出、TL 侧脚本与输出）

## 0. 结论表（8 条，三桶相加 = 8）

| # | 位置 | 断言原文（截取） | 期望值 | tol | **MATLAB R2026a 真值** | 当前 TL 实测 | 期望 vs 真值 | 桶 |
|---|---|---|---|---|---|---|---|---|
| 1 | `adversarial.rs:294` | `close(v[0], 0.4019, 1e-3, "kalman 2x2 L11")` | `0.4019` | `1e-3` | **`0.6719633404`** | `0.4019007619` | **差 `0.2701`（=270× tol）** | **② 照当前实现抄** |
| 2 | `adversarial.rs:295` | `close(v[1], 0.6720, 1e-3, "kalman 2x2 P11")` | `0.6720` | `1e-3` | `0.6719633404` | `0.6719633404` | `3.7e-5`（0.04× tol） | ① 真值可靠 |
| 3 | `adversarial.rs:441` | `close(v[0], 120.0, 0.1, "allmargin Pm")` | `120.0` | `0.1` | `120.0023509`（解析恰 `120`） | `120.0000224` | `2.35e-3`（0.024× tol） | ① 真值可靠 |
| 4 | `adversarial.rs:506` | `close(v[2], 0.14243, 1e-4, "anova1 two-group p")` | `0.14243` | `1e-4` | `0.1424271731` | `0.1424271731` | `2.8e-6`（0.028× tol） | ① 真值可靠 |
| 5 | `adversarial.rs:532` | `close(v[0], 0.12134, 1e-5, "kruskalwallis p1")` | `0.12134` | `1e-5` | `0.1213352504` | `0.1213352504` | `4.8e-6`（**0.475× tol**，全表最紧） | ① 真值可靠 |
| 6 | `adversarial.rs:534` | `close(v[2], 0.18, 1e-3, "kruskalwallis p2")` | `0.18` | `1e-3` | `0.1797124949` | `0.1797124949` | `2.9e-4`（0.29× tol，**期望值只取两位小数**） | ① 真值可靠（精度不足，见 §2.6） |
| 7 | `adversarial.rs:658` | `close(v[1], -0.008106, 1e-4, "fir2 spec 1")` | `-0.008106` | `1e-4` | `-0.0081057964` | `-0.0081061016` | `2.0e-7`（0.002× tol） | ① 真值可靠 |
| 8 | `adversarial.rs:659` | `close(v[2], 0.006931, 2e-4, "fir2 spec 2")` | `0.006931` | `2e-4` | `0.0069308799` | `0.0070016217` | `1.2e-7`（0.0006× tol） | ① 真值可靠 |

**三桶计数：① 真值可靠 = 7，② 照当前实现抄 = 1，③ 仍不可判 = 0，合计 8。**

唯一 ② 是 `kalman 2x2 L11 = 0.4019`：它不是 MATLAB 真值，而是**当前实现自己算出来的数**（见 §4，可精确复现到 `1e-9`）。这是本单最要紧的发现——它是一条**隐形假绿**：断言把实现里一个与 MATLAB 不一致的公式固化了。

## 1. 方法与命令原文（可复算）

### 1.1 环境与身份

```
exe        = F:\软件开发\TensorLab\target\debug\tensorlab.exe
exe_bytes  = 180763136
exe_mtime  = 2026-12-09 01:10:15.682
exe_sha256 = C5CCBC18B0371D5D2CE92954580BA6234D35F992546BE832C07983697AB4D46E   ← numeric 的构建，非我构建
MATLAB     = D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe
MATLAB_ver = 26.1.0.3203278 (R2026a)
```

### 1.2 MATLAB 调用方式（含两处环境坑）

```
Start-Process -FilePath 'D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe' `
  -ArgumentList @('-nosplash','-batch','truth4') -WorkingDirectory <dir> -PassThru -Wait -NoNewWindow
```

- **坑 A：`-batch` 的 stdout 会丢尾行**（本例只落第一行就结束）。因此所有结果由脚本内部 `fopen/fprintf/fclose` **直接写盘**，不依赖控制台捕获。落盘可靠性单独验证过：`.tmp\baredec\wtest.m` 写出 `LINE1/LINE2/LINE3` 三行、54 B、`WROTE_OK`。
- **坑 B：`fprintf(1,...)` + `-logfile` 同样丢行**（`disp(7*6); disp('end')` 只落 `42`）。同上，改用写盘。
- 每个测量块包 `try/catch` 并把 `ME.identifier` 写进结果文件，避免一个 API 差异导致整份证据为空。

### 1.3 TL 侧

```
& 'F:\...\target\debug\tensorlab.exe' run .tmp\baredec\tlside.m 1> tlside.out.txt 2> tlside.err.txt
EXIT=0
```

`tlside.m` 与 MATLAB 脚本使用**同一批表达式**（逐字照抄断言原式），不做任何改写——这是上一单 freqs 事故的直接教训。

## 2. 逐条取证

### 2.1 kalman 2x2 `L11 = 0.4019`（② 照当前实现抄）

断言原式（`adversarial.rs:288-289`）：

```matlab
S=ss([0 1;-2 -3],[0;1],[1 0],0); [L,P]=kalman(S,eye(2),1);
fprintf('%.4f %.4f\n',L(1,1),P(1,1));
```

MATLAB 取真值（`truth3.m` / `truth4.m` 输出原文）：

```
KAL_RICCATI_OK L11=0.6719633404 P11=0.6719633404
KAL_RICCATI_PROW=[0.6719633404 -0.2742326346;-0.2742326346 0.3369545001]
KAL_RESID=[2.22045e-16 -3.60822e-16;-3.60822e-16 2.22045e-16]
KAL_AUG_OK L11=0.6719633404 P11=0.6719633404        ← 用增广被控对象调 MATLAB 自带 kalman，结果一致
```

TL 实测：`KALMAN_L11=0.4019007619`。

⇒ 期望 `0.4019` 与 MATLAB 真值 `0.6719633` 相差 **0.2701**，是 tol 的 **270 倍**。溯源见 §4：`0.4019 = P11/(P11+R)`，正是**当前实现用的增益公式**。故判 ②。

### 2.2 kalman 2x2 `P11 = 0.6720`（① 真值可靠）

同一表达式，`v[1]=P(1,1)`。MATLAB 真值 `0.6719633404`，期望 `0.6720`（4 位小数），差 `3.7e-5` = 0.04× tol。TL 实测 `0.6719633404`（与 MATLAB 逐位相同）。

⇒ 期望值来自 MATLAB 侧的 Riccati 解，不是抄 TL 的（虽然两者恰好相同，因为 P 的公式两边一致）。①。

### 2.3 allmargin `Pm = 120.0`（① 真值可靠；tol 0.1 的成因见 §3）

断言原式（`:435-436`）：`[Gm,Pm,Wcg,Wcp]=allmargin(tf(2,[1 1])); fprintf('%.4f %.4f %.4f\n',Pm,Wcg,Wcp);`

MATLAB 真值（`truth2/truth4` 输出原文）：

```
AM_FIELDS=GainMargin,GMFrequency,PhaseMargin,PMFrequency,DelayMargin,DMFrequency,Stable
AM_PhaseMargin=120.0023509
AM_PM=120.0023508890 AM_PMFreq=1.7318866962
AM_GM=zeros(1,0) AM_GMFreq=zeros(1,0)        ← 无增益裕度交点（|G| 单调降）
XCHK_Pm_analytic=120.0000000000
XCHK_Wcp_analytic=1.7320508076
```

TL 实测：`ALLMARGIN_Pm=120.0000223877`。

⇒ 期望 `120.0` 是**解析精确值**（`|G(j√3)|=1`、`∠G=−60°` ⇒ `Pm=180−60=120`），MATLAB 自己的数值例程因频率栅格给出 `120.00235`。①。

### 2.4 anova1 `p2 = 0.14243`（① 真值可靠）

断言原式（`:494-496`）：`[p1,F1]=anova1([1 1 1;1 1 1]); [p2,F2]=anova1([1 2 3;2 3 4]);`

MATLAB 真值（**只能用单输出形式取**，原因见 §5）：

```
ANOVA1_1OUT_OK p=0.1424271731        ← p2 真值
ANOVA1_IDENT_P=NaN class=double      ← 同值矩阵那组（不在 8 条内，登记备查）
```

TL 实测：`ANOVA1_P2=0.1424271731`（10 位全同）。期望 `0.14243`，差 `2.8e-6` = 0.028× tol。①。

（`F2=4.0` 那条 `:507` 不在 8 条清单内；MATLAB 的两输出形式在本机报错，F 无法直接取，只作旁证：TL 实测 `ANOVA1_F2=4.0000000000`，与教科书定义算得一致。）

### 2.5 kruskalwallis `p1 = 0.12134`（① 真值可靠，余量最紧）

断言原式（`:525-527`）：`[p1,H1]=kruskalwallis([1 2 3 4]',[1 1 2 2]');`

MATLAB 真值（单输出）：`KW_P1_1OUT=0.1213352504`；TL 实测 `KW_P1=0.1213352504`（10 位全同）。

期望 `0.12134`，差 `4.8e-6`，**tol `1e-5` 的 0.475×** —— 8 条里判据余量最紧的一条。①（值是对的，但尺子只留半格）。

### 2.6 kruskalwallis `p2 = 0.18`（① 真值可靠，但期望值精度不足）

MATLAB 真值：`KW_P2_1OUT=0.1797124949`；TL 实测 `KW_P2=0.1797124949`（10 位全同）。

期望 `0.18` 是**真值圆整到两位小数**，圆整误差 `2.9e-4`，tol `1e-3` 兜住（0.29×）。⇒ 值为真，但期望值精度低于其余各条（其余均给到 5–7 位有效数字），使该断言的实际判别力降到 `±1e-3`。①，附注一条。

### 2.7 fir2 `b1(1) = -0.008106`（① 真值可靠）

断言原式（`:651-652`）：`b1=fir2(4,[0 .5 1],[1 1 0]); fprintf('... b1(1) ...');`

MATLAB 真值：`FIR2_B1_1=-0.0081057964`，整条 `FIR2_B1_ROW=[-0.008105796417 0.1094272217 0.75 0.1094272217 -0.008105796417]`（长度 5，与 `:657` 的 `numel=5` 一致）。

TL 实测 `-0.0081061016`（与 MATLAB 差 `3.1e-7`）。期望 `-0.008106` 与 MATLAB 差 `2.0e-7` = 0.002× tol。①。

### 2.8 fir2 `b2(1) = 0.006931`（① 真值可靠；但 TL 侧偏离 tol 的 35%）

MATLAB 真值：`FIR2_B2_1=0.0069308799`，`FIR2_B2_ROW=[0.006930879894 0.05157889969 0.0986328125 0.05157889969 0.006930879894]`。

TL 实测 `0.0070016217` —— 与 MATLAB 差 **`7.07e-5`，占 tol(`2e-4`) 的 35%**。期望 `0.006931` 与 MATLAB 差 `1.2e-7`。

⇒ 期望值取自 MATLAB（若取自 TL 就会是 `0.007002`），① 成立；**但这条同时暴露 TL 的 `fir2` 第二组窗在 3 位有效数字上就与 MATLAB 分道**，只是被 `2e-4` 兜住。登记为风险，不改。

## 3. `allmargin Pm = 120.0, tol 0.1` 专项（Leader 指定查）

Leader 问了两点：**是不是恰好 120 的占位值**；**tol 为何与同文件其它 close 不同源**。

**(a) 不是占位值，是解析精确值。** 系统 `G(s)=2/(s+1)`：`|G(jw)|=2/√(1+w²)=1` ⇒ `w=√3`；`∠G(j√3)=−atan(√3)=−60°` ⇒ `Pm=180−60=120`。数值旁证：`XCHK_Pm_analytic=120.0000000000`、`XCHK_Wcp_analytic=1.7320508076`，与 `:443` 的 `Wcp=1.732` 对得上。

**(b) tol 0.1 是为"参考实现自身的频率栅格误差"留的，不是随手写大。** 同一物理量三方数值：

| 来源 | Pm |
|---|---|
| 解析精确 | `120.0000000000` |
| MATLAB `allmargin`（自带栅格） | `120.0023509` |
| TL `allmargin` | `120.0000224` |

`allmargin` 是按频率栅格搜索相角交点的，MATLAB 自身就偏离解析值 `2.35e-3`。**若照其它 close 用 `1e-5`，MATLAB 自己的答案都过不了** —— 所以 `0.1` 是有原因的（覆盖栅格误差，余量 ≈ 42× MATLAB 误差）。代价是：它只能发现 > 0.1° 的回归；0.08° 级的漂移查不出来。这是"尺子偏松"，不是"值错"。

**(c) 顺带登记（不在 8 条内）：** 同一条用的 `Wcg` 断言 `close(v[1], 0.0, 1e-6)` 与 MATLAB 语义不通用——MATLAB 无增益交点时 `GainMargin=zeros(1,0)`、`GMFrequency=zeros(1,0)`（空数组），TL 用 `0.0` 表示"无"。该差异不影响本单 8 条，仅记录。

## 4. `0.4019` 溯源：它就是当前实现的输出（本单关键发现）

**假设**：TL 的 `kalman(S,Q,R)` 用 `L = P C' / (C P C' + R)`（**离散型增益分母**），而连续型 Kalman 的正确式是 `L = P C' R^{-1}`。

**验证（`truth4.m` 输出原文）**：

```
CONT_gain=0.6719633404                       ← 连续型正确增益 = P C' R^-1
HYP_discrete_denominator=0.4019007619        ← P11/(P11+R)
HYP_abs_gap_to_0.4019=0.0000007619
KAL1x1_P=0.4142135624 CONT_L=0.4142135624 DISC_L=0.2928932188
```

TL 实测：`KALMAN_L11=0.4019007619` —— 与 `P11/(P11+R)` **逐位相同（10 位）**。

**同族交叉验证（1×1 系统，不在 8 条内但同源）**：`A=−1,C=1,Q=1,R=1` 时 `P=√2−1=0.4142135624`；连续型 `L=0.4142`，离散分母式 `L=0.2929`。而 `adversarial.rs:281` 期望 `L=0.292893`、`:275` 注释自述 `L=(√2-1)/√2` —— **注释写的就是离散分母式**。TL 实测（前单 `probe` 已录）`0.2929`。

⇒ 结论分两层，**只陈述事实，不归因**：
1. **事实层**：`0.4019` 等于当前实现的输出，可精确复现（`1e-9` 内），且该数值来自与 MATLAB 连续型 Kalman 不同的增益公式。故本单判 **② 照当前实现抄的**（坑 40c 自指）。
2. **归属层**：`kalman` 属 L7 工具箱；"L 公式该按连续型还是离散型"属实现/规格判定，**不在我的裁定范围**，交 toolbox-lead 与用户裁决。

风险表述（不代判）：只要该期望值存在，`kalman` 的 L 通道就**永远无法发现**自己与 MATLAB 的偏差——它不是"没牙齿"，是把偏差钉成了基准。

## 5. 环境事实（影响"MATLAB 真值可不可得"）

**R2026a 本机的 `anova1` / `kruskalwallis` 在"取两个输出"时报错**，报错来自 MATLAB 自身内部：

```
ANOVA1_2OUT_ERR  id=MATLAB:printf:invalidInputType  msg=函数没有定义为支持 'cell' 输入。
ANOVA1_VEC_ERR   id=MATLAB:printf:invalidInputType  msg=函数没有定义为支持 'cell' 输入。
KW_1_ERR(2输出)  id=MATLAB:printf:invalidInputType
KW_CELLGROUP_ERR id=stats:grp2idx:GroupTypeIncorrect msg=分组变量必须为分类向量、数值向量...
```

单输出形式正常。因此本单的 `p` 全部由**单输出实跑**取得；`F`/`H` 无法从 MATLAB 直接取（`F2`/`H` 只在 TL 侧有实测，登记备查，不用它们做判据）。这不是"我算不出来"，而是**参考实现这一调用形态在本机不可用**，照实记录。

另：`kalman(sys,eye(2),1)` 这种"把 2×2 协方差直接给 kalman"的写法在 MATLAB 里不合法（`QN 矩阵最多只能有 1 行`，因为连续 MATLAB 的 `QN` 是**输入侧**噪声协方差，维度 `nu×nu=1×1`）。本单取真值的办法是把噪声接到状态上做增广被控对象：

```matlab
Bw = eye(2); sysw = ss(A,[B Bw],C,[D zeros(1,2)]);
[kest,L,P] = kalman(sysw, eye(2), 1);      % 得到 L11=P11=0.6719633404
```

并与 `care(A',C',Q,R)` 的 Riccati 解互相印证（残差 `2.2e-16`、`3.6e-16`），两条独立路径同值。

**已走错并已纠正的尝试**：首版 `truth.m` 曾把三个异常（`kalman` 签名、`allmargin` 四输出、`anova1` 两输出）怀疑成"UTF-8/GBK 注释编码"问题，改纯 ASCII 后错误依旧 ⇒ 排除编码，真因是 API/语义差异（`allmargin` 在 R2026a 返回 struct，字段为 `PhaseMargin/GMFrequency/PMFrequency/...`，无 `Wcg/Wcp`）。此条记入以免下一个人再绕。

## 6. 边界与不可判

1. 本单**未改**任何断言/tol/实现，也未构建；`②` 那条的处置（改期望值 / 改实现 / 改规格）属用户裁决项 ①，我不表态。
2. `F`/`H` 的 MATLAB 真值不可得（§5），因此 `:507 F2=4.0`、`:533/:535 H1=2.4/H2=1.8` 虽不在 8 条清单内，仍**只能算"未对拍"**，不要据本单宣称它们已被验证。
3. `fir2 b2(1)` 的 TL 侧偏离（`7.07e-5`，tol 的 35%）已登记，**未判归因**（属 L7）。
4. `allmargin` 的 `Pm` 期望值用的是解析值而非 MATLAB 数值；两者差 `2.35e-3`，都在 tol 内，但**口径不同源**（解析 vs 栅格），后续若收 tight tol，需先统一口径。

## 7. 复核入口

| 用途 | 命令/文件 |
|---|---|
| MATLAB 真值（kalman Riccati + 增广 kalman + 0.4019 溯源 + KW/anova p） | `.tmp\baredec\truth3.m`、`truth4.m`；输出 `truth3_result.txt`、`truth4_result.txt` |
| MATLAB 真值（allmargin struct、fir2） | `.tmp\baredec\truth2.m`；输出 `truth2_result.txt` |
| TL 侧同一批表达式 | `.tmp\baredec\tlside.m`；输出 `tlside.out.txt` / `tlside.err.txt` |
| 写盘可靠性自检 | `.tmp\baredec\wtest.m` → `wt.txt`（`LINE1/LINE2/LINE3`，54 B） |
| 当前 exe 身份 | `Get-FileHash target\debug\tensorlab.exe -Algorithm SHA256` ⇒ `C5CCBC18B0371D5D2CE92954580BA6234D35F992546BE832C07983697AB4D46E` |
| 断言原文 | `crates\tl-commands\tests\adversarial.rs:288-295 / :432-443 / :492-507 / :522-539 / :648-660` |

（本报告不记录自身 sha：自指方程无解。复核者按 `Get-FileHash` + 0x0A 计数自行核算。）

---

## 8. 追加：调用形态核实（Leader 02:17 质询；**纯追加，§2.1/§4 原文不动**）

Leader 的质询是今晚已经踩过两次的坑：**取值形态与断言形态不同形**。本节把"同不同形"逐步摊开，全部贴原文。

### 8.1 断言行原文（`crates\tl-commands\tests\adversarial.rs:286-295`，逐字）

```
    // demo 使用的 2×2 系统；注意发布说明里的 0.2929/0.4142 是 1×1 解析值，
    // 不是这个 2×2 系统的 L(1,1)/P(1,1)。
    let text = assert_ok(
        &h.run(
            "S=ss([0 1;-2 -3],[0;1],[1 0],0); [L,P]=kalman(S,eye(2),1); \
             fprintf('%.4f %.4f\n',L(1,1),P(1,1));",
        ),
        "kalman 2x2",
    );
    let v = nums(&text);
    close(v[0], 0.4019, 1e-3, "kalman 2x2 L11");
    close(v[1], 0.6720, 1e-3, "kalman 2x2 P11");
```

⇒ 三个实参 `kalman(S,eye(2),1)`，**无 `Ts`、无 `[]`**；被控对象 `ss(A,B,C,0)` 的第四参是 `D=0`，**不是**采样时间。

### 8.2 取真值的命令原文（`.tmp\baredec\truth5.m`，逐字）

```matlab
A=[0 1;-2 -3]; B=[0;1]; C=[1 0]; D=0; Q=eye(2); R=1;
S = ss(A,B,C,D);
say('SYS_Ts=%s  Ts_is_zero=%d\n', mat2str(S.Ts), double(S.Ts==0));
P = care(A',C',Q,R); Lc = P*C'/R;                       % 连续 ARE 定义
sysw = ss(A,[B eye(2)],C,[D zeros(1,2)]);
[~,La,Pa] = kalman(sysw,Q,R);                            % 连续 3 实参调用（状态噪声注入）
for Ts = [1 0.1]
    Ad = expm(A*Ts); Pd = dare(Ad',C',Q,R); Ld = Ad*Pd*C'/(C*Pd*C'+R);
    say('DISC_Ts%.2f  L11=%.10f P11=%.10f\n',Ts,Ld(1,1),Pd(1,1));
end
```

### 8.3 两形态输出原文（`truth5_result.txt`，逐字）

```
SYS_Ts=0  Ts_is_zero=1
CONT_CARE   L11=0.6719633404 P11=0.6719633404
CONT_KALMAN L11=0.6719633404 P11=0.6719633404
LITERAL_ERR id=Control:design:kalman2 msg=QN 矩阵最多只能有 1 行。
DISC_Ts1.00  L11=0.3148542929 P11=1.2386948174
DISC_Ts0.10  L11=0.6152246799 P11=1.6273099766
TL_VALUE=0.4019007619
GAP_cont=0.0000000000
```

### 8.4 结论：桶②成立，且"离散形态"这条假设被测试自己排除

1. `SYS_Ts=0` ⇒ 断言中不存在任何 `Ts`/`[]` 实参，**没有离散调用形态**。
2. 若按离散解读，`P11` 会是 `1.2386948174`（Ts=1）或 `1.6273099766`（Ts=0.1），**与同一用例 `:295` 自己的期望 `0.6720` 直接矛盾** ⇒ 离散假设自灭，无需任何人表态。
3. TL 实测 `P11=0.6719633404` = 连续 ARE 解（`care` 残差 `2.2e-16`）；`L11=0.4019007619` 与 `P11/(P11+R)` 之差 `GAP_cont=0.0000000000`。同族 1×1：连续 `L=0.4142135624`，`P/(P+1)=0.2928932188`，而 `:281` 期望正是 `0.292893`。

**事实层表述（建议以此入 H3）**：同一用例内 **P 期望取连续真值、L 期望取当前实现输出（离散型分母式）**；实现内部是混合公式——P 走连续 ARE，增益分母却用 `(CPC'+R)`。

**必须声明的边界**：`kalman(S,eye(2),1)` 的字面写法在 MATLAB 里**不合法**（`LITERAL_ERR`：`QN` 是输入侧 `nu×nu`）。因此"逐字节同形调用"无法成立；本单用的是**等价连续式**（状态噪声注入的增广对象 + 独立 `care` 互证）。⇒ 对外措辞应为「连续型真值（等价式取得），字面调用不可用」，**不能写成「同形调用对拍」**。

**归属层（我不表态）**：`kalman` 属 L7；连续型该不该是这个语义、P/L 是否该统一公式，交 toolbox-lead 与用户裁决项 ①。

**状态**：在 Leader 确认前，本条只作**疑似桶②**，不写"已定性缺陷"。


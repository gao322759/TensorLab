# TL-L7-C2D-SS-BRANCH —— `c2d` 补 ss 分支（逐值对齐 R2026a）

生成时间：2026-12-09（Asia/Shanghai）。执行者：toolbox-lead（L7 工具箱与对标）。
受测二进制（唯一）：`target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe`。
真值来源：`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -batch`（本机真跑，非引用）。

---

## §0 结论

`c2d` 现在对 **ss 输入**在 `zoh` / `tustin`（含 `bilinear`）/ `foh` 三种方法下都能算，并且与 MATLAB R2026a **逐元素一致**：3 个 ss 系统 × 3 方法 + 1 个 2×2 MIMO × 3 方法 + 空 ss + tf 的 `foh`，合计 **199 个可比格位，199 MATCH / 0 DIFF**（判据见 §2.4）。
改前同一二进制上该 canary 用大写 `Undefined property 'Numerator' for class ss` 失败，改后 3 passed。

**证据分级**（本单全部为 measured，唯一标注为 inferred 的在 §2.4）：
- measured：MATLAB 现场输出、TL 现场输出、两颗测试二进制的现场 stdout/stderr、文件字节与 sha256。
- inferred：仅 §2.4 里「残差全部来自 `expm` 数值零的舍入」这一解释。
- 不可判：无。（未做的事见 §4，不写成结论。）

---

## §1 缺陷与修复

### §1.1 缺陷事实（改前）

`toolbox\control\c2d.m`（改前 2,820 B / LF 98 / CRLF 0 / sha256 `07C3FC1DAD5D0E967C8C213924A086777FF0B975FE1CA57F0ED7BA1301845AEA`）第 24-25 行：

```matlab
    num = sys.Numerator;
    den = sys.Denominator;
```

这两行**无条件**执行，不看输入类型。`ss` 对象没有 `Numerator` / `Denominator` 属性（MATLAB 侧同样没有），于是 `c2d(ss,Ts)` 在真正算数之前就抛错。改前现场证据（同一测试二进制，见 §1.3 的 BEFORE 行）：

```
K13/control case 'c2d zoh scalar' must run without kernel error, got Some("Undefined property 'Numerator' for class ss")
```

### §1.2 修法

`toolbox\control\c2d.m` 新增一个子函数 `c2d_ss`，并在主函数里先按输入类型分派：

1. **类型分派**：`strcmp(class(sys),'ss')` 成立时全部转给 `c2d_ss`，不再触碰 `.Numerator`。tf 路径保持原样（`bilinear_sub` 与可控标准形 + 增广 `expm` 的两条老路一行未改）。
2. **`c2d_ss` 三种方法**（`A/B/C/D` 取 `sys.A~.D`，`n=size(A,1)`、`m=size(B,2)`，任意 n/m/p）：
   - `zoh`：`M=[A B;0 0]*Ts`，`expm(M)` 取 `[Ad Bd;0 I]`（与原 tf 路径同一个构造，只是不再经 `tf2ss`）。
   - `tustin`/`bilinear`：`a=Ts/2`、`P=I-a*A`；`Ad=P\(I+a*A)`、`Bd=P\(B*Ts)`、`Cd=C/P`、`Dd=D+a*(C/P*B)`。
   - `foh`：三块指数 `M=[A B 0;0 0 I;0 0 0]*Ts`，`F=expm(M)`、`G2=F13/Ts`；`Ad=F11`、`Bd=F12+(Ad-I)*G2`、`Cd=C`、`Dd=D+C*G2`。
     该构造式**先反推、后逐系统复核**：`ml_foh_formula.m` 排除掉 `F12`、`F12±F13`、`Phi*F13` 等候选（最大偏差 2.3e-4 ~ 8.6e-2），只有上式在 4 个不同系统（n=1/2/2(MIMO)/3）上与 MATLAB 吻合（`ml_foh_verify.m`：`max|dA|=0 max|dB|≤1.39e-17 max|dC|=0 max|dD|≤2.17e-19`）。
3. **tf 的 `foh`**：走同一实现（`tf2ss → c2d_ss → ss2tf → tf`），避免为 tf 单写一套公式、也避免"tf 说支持 zoh/tustin、ss 支持三种"的口径分裂。
4. **输入本身离散**：新增 `sys.Ts > 0` 拒绝（MATLAB 也拒绝，见 §3.3）。
5. **非法 method 文案**：`supported methods: zoh, tustin, bilinear, foh`（原为 `zoh, tustin`）。

算法出处：Franklin, Powell & Workman, *Digital Control of Dynamic Systems*, 3rd ed., ch. 6（ZOH/FOH 的增广矩阵指数）；Van Loan, *IEEE Trans. Auto. Control* 23(3), 1978（块矩阵指数求 `Γ`）；Tustin 用双线性替换 `s = 2(z-1)/(Ts(z+1))`。

### §1.3 同一二进制前后对照（不是"跨版本复跑"）

同一颗测试二进制 `target\debug\deps\k13_toolbox_control_canary-990d3efcc78d9b1b.exe`（180,656,128 B / sha256 `86122C4E937599567FB6BBABFF0878341AB6F2005E78D95C3C54AF9D4EA1FBD3`，mtime 2026-12-09 00:49），只换盘上的 `.m`：

| 运行 | `c2d.m` 状态 | 结果 | raw |
|---|---|---|---|
| BEFORE | 2,820 B / `07C3FC1D…845AEA` | **2 passed; 1 failed**（`c2d zoh scalar`：`Undefined property 'Numerator' for class ss`） | `raw\K13_CONTROL_CANARY_BEFORE.out.txt`（737 B / `47DEDD06…73527C`） |
| AFTER | 5,743 B / `966E5E8A…EB4AE4` | **3 passed; 0 failed** | `raw\K13_CONTROL_CANARY_AFTER.out.txt`（311 B / `24B7E1B6…4F71F8`） |

改前版本不是凭记忆写的：`.tmp\revert_c2d.cjs` 把改后文件逆向还原，重建结果 **2,820 B / sha256 `07C3FC1D…845AEA`，`equalBEFORE=true`**，与开盘记录逐字节相同，才用它做 BEFORE 对照；对照完再按备份恢复改后文件（复核 sha 仍为 `966E5E8A…EB4AE4`）。
这条前后对照成立的前提与上一单相同：**同一二进制 + 同一输入 + 同一脚本**，差异只来自盘上 `.m`（`mount_toolbox()` 是逐目录 `addpath`，不内嵌 `.m` 内容）。

### §1.4 tf 路径没有被改坏（同一二进制前后对照）

`adversarial-a7ac79e749dc3174.exe` 的 `c2d_d2c_d2d_degenerate_cases`，改前/改后跑同一条用例：

```
c2d den2: expected -1.80952 卤 0.0001, got -1.809675      （两次完全相同，PID 与耗时以外逐字节一致）
```

归一化后 `normalized_identical=true`。这条断言失败是**既有**的"用例期望错"（期望值是 tustin 值 -1.80952，而 `'zoh'` 的精确 ZOH 值是 -1.809675，MATLAB 同值），不是本单引入，也不由本单修复——它属用户裁决项 ①，本单不碰断言。

---

## §2 真值表（MATLAB 现场值；TL 同格逐元素对照）

命令原文：
```
"D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" -batch "cd('F:\软件开发\TensorLab\docs\review\2026-12-09-l7-c2d-ss-branch\probes'); ml_c2d_ss_truth_v2"
"target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe" run "docs\review\2026-12-09-l7-c2d-ss-branch\probes\tl_c2d_ss_truth_v2.m" --timeout-ms 90000
```
两侧取 12 位有效数字打印（`mat2str(...,12)`），Ts=0.1。

### §2.1 三个 ss 系统 × 三种方法

`S1 = ss(-1,1,1,0)`（n=1）、`S2 = ss([0 1;-2 -3],[0;1],[1 0],0)`（n=2）、`S3 = ss([-0.5 1 0;0 -1 2;0 0 -3],[1;0;1],[2 -1 0.5],0.25)`（n=3，D≠0）。

S1（1×1，全部四矩阵逐元素）：

| 方法 | Ad | Bd | Cd | Dd |
|---|---|---|---|---|
| zoh | 0.904837418036 | 0.095162581964 | 1 | 0 |
| tustin | 0.904761904762 | 0.0952380952381 | 0.952380952381 | 0.047619047619 |
| foh | 0.904837418036 | 0.0905591700606 | 1 | 0.0483741803596 |

S2（2 状态单入单出）：

| 方法 | Ad | Bd | Cd | Dd |
|---|---|---|---|---|
| zoh | `[0.990944082994 0.086106664958; -0.172213329916 0.73262408812]` | `[0.00452795850303; 0.086106664958]` | `[1 0]` | 0 |
| tustin | `[0.991341991342 0.0865800865801; -0.17316017316 0.731601731602]` | `[0.004329004329; 0.0865800865801]` | `[0.995670995671 0.04329004329]` | 0.0021645021645 |
| foh | `[0.990944082994 0.086106664958; -0.172213329916 0.73262408812]` | `[0.00841282036144; 0.0737335293378]` | `[1 0]` | 0.00154729766464 |

S3（3 状态、D=0.25）：

| 方法 | Ad | Bd | Cd | Dd |
|---|---|---|---|---|
| zoh | `[0.951229424501 0.0927840129295 0.00861953140191; 0 0.904837418036 0.164019197354; 0 0 0.740818220682]` | `[0.097839399244; 0.00876865552461; 0.0863939264394]` | `[2 -1 0.5]` | 0.25 |
| tustin | `[0.951219512195 0.0929152148664 0.00807958390143; 0 0.904761904762 0.165631469979; 0 0 0.739130434783]` | `[0.0979649548048; 0.00828157349896; 0.0869565217391]` | `[1.9512195122 -0.859465737515 0.360046457607]` | 0.36556329849 |
| foh | `[0.951229424501 0.0927840129295 0.00861953140191; 0 0.904837418036 0.164019197354; 0 0 0.740818220682]` | `[0.0961084815725; 0.0159200648044; 0.0746391052562]` | `[2 -1 0.5]` | 0.368162624982 |

`zoh` 与 `foh` 的 `Ad` 逐位相同（同一 `expm(A*Ts)`），差别只在 `Bd`/`Dd`——这与 §1.2 的构造式一致，是**结构上应有的关系**，不是笔误。

### §2.2 MIMO（`SM = ss([-1 0;0 -2],[1 0;0 1],[1 0;0 1],0)`，2 入 2 出）

| 方法 | Ad | Bd | Cd | Dd |
|---|---|---|---|---|
| zoh | `[0.904837418036 0; 0 0.818730753078]` | `[0.095162581964 0; 0 0.090634623461]` | `[1 0;0 1]` | `[0 0;0 0]` |
| tustin | `[0.904761904762 0; 0 0.818181818182]` | `[0.0952380952381 0; 0 0.0909090909091]` | `[0.952380952381 0; 0 0.909090909091]` | `[0.047619047619 0; 0 0.0454545454545]` |
| foh | `[0.904837418036 0; 0 0.818730753078]` | `[0.0905591700606 0; 0 0.0821463496992]` | `[1 0;0 1]` | `[0.0483741803596 0; 0 0.046826882695]` |

### §2.3 tf 输入的 `foh`（走同一实现）

| 用例 | num | den | Ts |
|---|---|---|---|
| `c2d(tf(1,[1 2 1]),0.1,'foh')` | `[0.00158577875515 0.00603526629652 0.00143487195439]` | `[1 -1.80967483607 0.818730753078]` | 0.1 |
| `c2d(tf([1 0],[1 3 2]),0.1,'foh')` | `[0.0452795850303 -0.00430892222174 -0.0409706628086]` | `[1 -1.72356817111 0.740818220682]` | 0.1 |

### §2.4 逐格判定与残差

判据：元素级 `|a-b| <= max(1e-10, 1e-9*|a|)` 记 MATCH。结果（`raw\C2D_SS_COMPARE.tsv`，200 行含表头）：

```
cells=199 matched=199 diffs=0
DIFF cells: (空)
```

非零偏差只出现在**结构零元**（MATLAB 打印精确 `0`，TL 打印 `expm` 的舍入残差），最大 3.33e-16：

| 块 | 格位 | MATLAB | TL |
|---|---|---|---|
| S3_ZOH | 下三角 3 格 A(2,1)=A[4]、A(3,1)=A[7]、A(3,2)=A[8] | 0 | −1.94e-16 / −9.71e-17 / 8.33e-17 |
| S3_TUSTIN | 同上 3 格 | 0 | −3.33e-16 / −1.11e-16 / 1.39e-16 |
| S3_FOH | 同上 3 格 | 0 | 1.39e-16 / 2.08e-17 / 2.29e-16 |
| SM_ZOH | A(1,2)、A(2,1)、B(1,2)、B(2,1) | 0 | −1.96e-17 / −1.23e-32 / −1.03e-18 / −1.21e-16 |
| SM_FOH | A(1,2)、A(2,1)、B(1,2)、B(2,1)、D(1,2)、D(2,1) | 0 | 4.93e-18 / −5.92e-31 / 1.16e-19 / 2.02e-17 / −7.05e-21 / 5.69e-16 |

这些格位在数学上是**精确零**（块对角/上三角结构的非对角块，TL 侧由 `expm` 的矩阵乘法残差给出）。**"残差全部来自 `expm` 数值零"是推断（inferred）**：我没有逐位分析 `expm` 的加减顺序；能确证的是偏差量级 ≤3.33e-16 且都在结构零元上，非零元的偏差为 0（12 位有效数字内逐位相同）。因此**不声称与 MATLAB 位级相同**，只声称 12 位有效数字内逐元素相同。

---

## §3 边界与非法输入

### §3.1 空 ss（0 状态）

```
两侧一致：EMPTY_SS created sizeA=[0 0]
两侧一致：EMPTY_SS_ZOH sizeA=[0 0] sizeB=[0 0] sizeC=[0 0] sizeD=[0 0] A=[] B=[] C=[] D=[]
```
`n==0` 时 `c2d_ss` 直接返回 `ss(A,B,C,D,Ts)`（静态增益，只有采样时间改变），与 MATLAB 同形同值。

### §3.2 MIMO

见 §2.2：2 入 2 出在三种方法下 `sizeA/B/C/D` 均 `[2 2]`，逐元素 MATCH。`c2d_ss` 不假设 `m==1`、不假设 `p==1`（`Bd` / `Dd` 都是矩阵运算，没有按列展开）。

### §3.3 非法输入（4 例，两侧都拒绝；错误文案不同，见下）

| 用例 | MATLAB R2026a 原文 | TL 原文 |
|---|---|---|
| `c2d(S1)`（缺 Ts） | `"c2d" 命令的语法无效。有关详细信息，请键入 "help DynamicSystem/c2d"。` | `Not enough input arguments.` |
| `c2d(S1,-0.1)`（负 Ts） | `"c2d" 命令的第二个输入参数必须为有限正标量。` | `sample time must be positive` |
| `c2d(S1,0)`（零 Ts） | 同上（MATLAB 与负值同一句） | `sample time must be positive` |
| `c2d(c2d(S1,0.1),0.1)`（离散输入） | `"c2d" 命令不能用于离散模型。请使用 "d2d" 命令对模型重采样。` | `first input must be a continuous-time model, use d2d to resample` |

**口径声明**：本单只要求"拒绝行为对齐 + 给出 MATLAB 原文"，**没有**要求文案逐字一致；TL 侧沿用项目规范（`error('c2d:xxx', 全小写无句号)`），因此英文文案与 MATLAB 中文文案不同，这是**有意的差异**，不是遗漏。`missing Ts` 一例的 TL 文案来自 `arguments` 块的运行时检查，不是 `c2d` 自己的 `error`。

---

## §4 本次未覆盖的离散化方法与其他未覆盖面

**离散化方法**：MATLAB R2026a 的 `c2d` 支持 `'zoh' | 'foh' | 'impulse' | 'tustin' | 'bilinear' | 'matched'`。本单实现并对齐了 `zoh` / `tustin` / `bilinear` / `foh`；**`impulse` 与 `matched` 仍未实现**，调用时按 `c2d:method` 报错（`supported methods: zoh, tustin, bilinear, foh`），属**明确的未支持**而不是静默错值。

其他未覆盖（不写成结论）：
- **带输入/输出延迟的 ss**（`sys.InputDelay` 等）：TL 的 ss 无此字段，未测。
- **MIMO 的 tf 输入**：TL 的 `tf` 只有 SISO 形态（`Numerator` 是行向量），未测也不在本单范围。
- **非标量 / 复数 Ts**：只测了负值与零，未测复数与 `Inf/NaN`。
- **`c2d` 对 `'zoh'` 且 `A` 有特征值 0 的边界**：未单独构造（S1/S2/S3 的极点均非 0）。
- **`d2c` / `d2d` 的 ss 面**：只登记不修，见 §5.1。

---

## §5 登记项（本单不改，供 Leader 另立单）

### §5.1 `d2c` / `d2d` 同样缺 ss 分支（登记，不修）

实测（`raw\TL_D2C_D2D_SS.out.txt` / `raw\ML_D2C_D2D_SS.out.txt`）：

| 用例 | TL | MATLAB R2026a |
|---|---|---|
| `d2c(Sd,0.1)`（`Sd=c2d(ss(-1,1,1,0),0.1)`） | `Undefined property 'Numerator' for class ss` | `"d2c" 命令的第二个输入参数必须为字符向量或选项集。`（两参数数值写法在 MATLAB 本身非法，已在本轮树红报告 §2.1 记录） |
| `d2d(Sd,0.2)` | `Undefined property 'Numerator' for class ss` | **成功**：`A=0.818730753078 B=0.181269246922 C=1 D=0`（= e^{-0.2} 的 ZOH 重采样） |
| `d2c(S,0.1)`（S 连续） | `Undefined property 'Numerator' for class ss` | `"d2c" 命令的第一个输入参数必须为离散时间模型。` |

根因与改前 `c2d` 同形：`toolbox\control\d2c.m:48-49` 无条件读 `sys.Numerator/Denominator`；`d2d.m:54` 是先 `d2c` 再 `c2d`，因此**继承**同一缺陷。`d2d` 对 ss 的正解是"从 `sys.Ts` 取旧采样时间 + 用矩阵公式直接重采样"，`d2c(Sd,0.1)` 的两参数形态本身也要单独定（MATLAB 不允许）。

`d2c.m` 现值：4,464 B / LF 153 / CRLF 0 / sha256 `CFFEA5DF932856FF4FA12E020CDE0945BAEB8F84658B6543E0F11B58EFB25837`；
`d2d.m` 现值：1,552 B / LF 56 / CRLF 0 / sha256 `7DCC6D13CFB6A1DD4D9AF70DE16AD3E5D66D469F70BD8069670C9FE3F8F8ECE7`（**本单未改动这两个文件**）。

### §5.2 同族"只认 tf"函数清单（登记，未评估）

`toolbox\control\` 下无条件读 `.Numerator/.Denominator` 的文件（`grep` 实测）：
`d2c.m:48-49`、`evalfr.m:8-9`、`freqresp.m:9-10`、`minreal.m:16-17`、`parallel.m:7-10`、`series.m:7-10`、`tfdata.m:8-9`；另 `isdt.m:18` 用 `numel(sys.Denominator)` 做判断。
它们是否都需要 ss 分支、以及 MATLAB 侧各自对 ss 的行为如何，**本轮未评估**，不给结论。

### §5.3 运行时限制（写 `.m` 时撞到，属 L3/L4 面，登记不修）

1. **多行张量字面量里混用逗号与函数调用会被拆错行**：`M = [A, B, zeros(n,m); zeros(m,n+m), eye(m); zeros(m,n+2*m)]` 报 `tensor literal rows must have consistent column counts`（`raw\TL_RUNTIME_CAPS.out.txt`），而把三行分开构造再 `[r1; r2; r3]` 就正常（`raw\TL_SS_OBJECT_MODEL` 之后的 q1/q2 探针：`[A,B; B,A]`、`[A B; B A]`、`horzcat/vertcat` 全部正常）。本单的规避手法是把每一行单独拼好再纵向拼接，注释已写进 `c2d.m`。
2. **`methods` 是保留字**：用它做变量名报 `unexpected token: Methods`（`raw\TL_C2D_SS_TRUTH_run2.out.txt`）。
3. **`format long g` 不被接受**：`'format' command syntax accepts only one argument`（`raw\TL_C2D_SS_TRUTH_run1.out.txt`），只能用 `format long`。

---

## §6 三元组

口径：bytes = 磁盘字节；行数口径 A = `(Get-Content).Count`；**口径 B = LF(0x0A) 计数 + (末字节≠0x0A 则 +1)**；另附 CRLF 计数。跨版本只比 bytes + sha256。

| 对象 | bytes | LF | CRLF | 行数(口径B) | sha256 |
|---|---|---|---|---|---|
| `toolbox\control\c2d.m` **改前** | 2,820 | 98 | 0 | 98 | `07C3FC1DAD5D0E967C8C213924A086777FF0B975FE1CA57F0ED7BA1301845AEA` |
| `toolbox\control\c2d.m` **改后** | 5,743 | 181 | 0 | 181 | `966E5E8A653DE31C0FDA69783A2270D0190310C35C965D4FC07D0EF759EB4AE4` |
| `raw\MANIFEST.tsv` | 2,075 | 21 | 0 | 21 | `106B1A07D6C0540B13BC7FE61F1263B8C1EF127E00F17FA42E00BF44DE37E069` |

- 改前值不是抄来的：由 `.tmp\revert_c2d.cjs` 反推重建后核对 `equalBEFORE=true`（重建件留档 `.tmp\c2d_original_rebuilt.m`，2,820 B / 同 sha）。
- 改后文件 `endsWithLF=true`，口径 A（`Get-Content` 计数）与口径 B 同为 181。
- `raw\MANIFEST.tsv` 是 `probes\manifest_c2d_ss.cjs` 对 `raw\` 下 20 个证据文件的逐文件 bytes/LF/CRLF/口径B/sha256 清单（本表不含 `MANIFEST.tsv` 自身，自身值见上）。

---

## §7 风险与阻塞

1. **残差不位级为零**（低-中）：结构零元上 TL 残留 ≤3.33e-16。任何**以"精确 0"做等值断言**的用例在 ss+MIMO 组合上可能假红。建议后续 ss 相关断言一律用容差（≥1e-12）。
2. **`foh` 的构造式是"反推 + 多系统复核"得来的**（中）：没有 MATLAB 文档逐字对齐（本机文档不可读），可靠性来自 4 个系统的 12 位有效数字吻合 + 3 个 ss × 1 方法的独立真值表。若后续发现偏差点，优先怀疑该构造式，而不是 `expm`。
3. **`d2c`/`d2d` 的 ss 面仍是缺口**（中）：`d2d(ss)` 在 MATLAB 可用而在 TL 报错，属真实可用性缺口；`d2c` 还多一条"不校验输入是否离散"。本单按要求只登记。
4. **改前/改后对照依赖"盘上 `.m` 即时生效"**（低）：`Engine::mount_toolbox()` 逐目录 `addpath`、不内嵌 `.m`，所以同一测试二进制能反映 `.m` 改动。若将来改成内嵌，本条前后对照方法失效。
5. **未做的事已在 §4 列明**，不当作已完成项。

---

## §8 结论

**GO-WITH-RISK** —— ss 分支已补齐且三种方法与 R2026a 在 199 个可比格位上逐元素一致（12 位有效数字），边界与 4 例非法输入行为对齐，同一二进制 canary 由 1 failed 转 3 passed，tf 路径经同二进制前后对照证明未被改动；风险在于结构零元不位级相等（≤3.33e-16）、`foh` 构造式系反推所得，以及 `d2c`/`d2d` 的 ss 缺口尚未修复（本单只登记）。

---

## §9 记账补记（不属本单实现，仅补台账）

2026-12-09 01:28:44 我对 `docs\review\2026-12-08-rerun-10fail-mutation\REPORT.md` 做过一轮修改（响应 Leader 01:27 的四条要求：提前提、薄弱点进正文、gaps 段落改可核事实句）。该轮的三件套只落在 `.tmp\patch2.cjs` / `.tmp\verify_reconstruct.cjs` / `.tmp\add1.md` / `.tmp\sec11.md` 的输出与素材里，**没有**写进那一单的 `summary` / `note`，构成记账缺口；`.tmp\` 不属受保护产物，随时可能被清，**原始证据以这四个文件为准**。

**口径更正（这是那次对账误判的引信）**：note 所记 `28,867` 为 **01:27 改动前状态**；01:27 三次改动后为 `31,583 B / LF 357 / EAF3CD95…`，**即当前态**。把 28,867 读成"结单值"会得出"多了 2,716 B 就是被篡改"的错误结论。

完整三件套：

| 项 | 值 |
|---|---|
| 改动前状态（`verify_reconstruct.cjs` 现场复现 `equal=true`） | 28,867 B / `F3865BA36129F0775EFC203652430B8BDA71C90965AAC88607C289800114CA9D` |
| (a) 中段插入 | 字节偏移 **27,556**，段 **938 B**，段 sha `9D3B1D1533C60270FCE96577FAB72A4E47EA958A85DF611C16A2CB61863F08F3`（素材 `.tmp\add1.md`，去首空白） |
| (b) 中段替换 | 删 **397 B**（`24D2720E…E23ACE`）→ 新 **493 B**（`155CD6AA…03C4B2`），净 **+96 B** |
| (c) 文末追加 | **1,682 B**（`\n---\n\n` 6 B + 自 `## §11` 起 1,676 B / 13 LF），素材 sha `2A374393AB2AEDD6F12629B927740A450714265A2D22A1240FDEC6567CDF4466`（`.tmp\sec11.md`） |
| 撤回 (a)(b)(c) 后重建 | **28,867 B / `F3865BA3…14CA9D`**，`equal=true`（现场可复跑） |
| 改动后状态 = 当前态 | **31,583 B / LF 357 / CRLF 0 / 口径B 357 / `EAF3CD958F6BF0D4011164F4519937F47310706FBE74E0AE1807514B287FCDF9`** |

字节闭合：`938 + 96 + 6 + 1,676 = 2,716`；行数闭合：`9 + 3 + 13 = 25`；`28,867 + 2,716 = 31,583`、`LF 332 + 25 = 357`。

本条只补台账，不改变那一单的任何结论；也未再改动 `docs\review\2026-12-08-rerun-10fail-mutation\REPORT.md` 的任何一个字节。

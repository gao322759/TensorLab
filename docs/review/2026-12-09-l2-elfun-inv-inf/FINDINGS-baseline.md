# L2 反三角/相位函数边界：改前取证与根因定位（TL-L2-ELFUN-INV-INF-BRANCH）

取证时间：2026-12-11 00:18　负责人：numeric-core-lead
证据源：真二进制实跑 + MATLAB R2026a 实跑，同一份探针 21 行；**未改一行内核、未开构建窗口**。

## 1. raw 文件（不同名覆盖，两份分开存档）

| 文件 | bytes | LF | CR | sha256 |
|---|---|---|---|---|
| `raw-inv-baseline\inv_inf_probe.stdout.bin`（TL r8 `88602334` 实跑，`EXIT=0`） | 822 | 21 | 0 | `44F76E684A26F86348AA1DE700B128FEFDE2A273EDF3C6CB5BB40D8CC9A96A12` |
| `raw-inv-ml.stdout.bin`（R2026a `-batch`，`EXIT=0`） | 993 | 21 | 21 | `24AC0AFA848AA66E4E7BA89466402D0159C9CB588BEA556A0637E7A63E7AB187` |

探针源：`F:\软件开发\TensorLab\.tmp\stage\inv\inv_inf_probe.m`（2,245 B）。复数一律拆 `real()/imag()` 打印，避免 `fprintf` 只印实部而把虚部藏掉（这条是本单第一处坑：`shim_probe.m` 的 `fprintf('%.17g', v)` 对复数只印实部，所以旧表里 R4 的 ML 值显示成 `-90`，掩盖了虚部）。

## 2. 逐格对照（TL(r8) → R2026a）

| 格 | 输入 | TL(r8) | R2026a | 判定 |
|---|---|---|---|---|
| D1a | `asin(Inf)` | `NaN` / `NaN` | `1.5707963267948966` / `-Inf` | FAIL |
| D1b | `asin(-Inf)` | `NaN` / `NaN` | `-1.5707963267948966` / `+Inf` | FAIL |
| D1c | `asin(1e16)` | `1.5707963267948966` / `-37.534508668464674` | 同 / `-37.534508668464682` | OK（≤1 ulp） |
| D1d | `asin(-1e16)` | **`NaN`** / `+Inf` | `-1.5707963267948966` / `+37.534508668464682` | FAIL（实部 NaN） |
| D2a | `atan(2i)` | **`+1.5707963267948966`** / `0.54930614433405489` | **`-1.5707963267948966`** / 同 | FAIL（实部符号反） |
| D2b | `atan(-2i)` | **`-1.5707963267948966`** / `-0.54930614433405489` | **`+1.5707963267948966`** / 同 | FAIL（实部符号反） |
| D2c | `atan(1i)` | `0` / `Inf` | `0` / `Inf` | OK |
| D2d | `atan(0.5i)` | `0` / `0.54930614433405478` | 同 | OK |
| D3a | `atanh(Inf)` | `NaN` / `NaN` | `0` / `1.5707963267948966` | FAIL |
| D3b | `atanh(-Inf)` | `NaN` / `NaN` | **`-0`** / `-1.5707963267948966` | FAIL（含 −0） |
| D4a | `Inf*1i` | **`NaN`** / `Inf` | `0` / `Inf` | FAIL（实部被污染） |
| D4b | `1i*Inf` | **`NaN`** / `Inf` | `0` / `Inf` | FAIL（同上） |
| D7a | `angle(-0)` | **`3.1415926535897931`** | **`0`** | FAIL |
| D7b | `angle(0)` | `0` | `0` | OK |
| R5a | `asind(1e-16)` | **`0`** | `5.7295779513082318e-15` | FAIL（小值被清零） |
| R4a | `asind(1e16)` | `90` / `-2150.568932800229` | `90` / `-2150.5689328002295` | OK（≤1 ulp） |
| R4b | `asind(-1e16)` | `NaN` / `NaN` | `-90` / `+2150.5689328002295` | FAIL |
| S1a | `acscd(1e16)` | **`0`** | `5.7295779513082318e-15` | FAIL |
| S2a | `acscd(-1e16)` | **`0`** | `-5.7295779513082318e-15` | FAIL（连符号一起丢） |
| X1a | `atanh(1)` | `Inf` / `0` | `Inf` / `0` | OK |
| X2a | `atan(Inf)` | `1.5707963267948966` / `0` | 同 | OK |

## 3. 根因（文件:行，均为读源码所得，尚未修改）

1. **同一病根**：`third_party\runmat\runmat-runtime\src\builtins\math\trigonometry\{asin.rs:325,336,345 ; atanh.rs:340,358,375 ; atan.rs:356}` 全部直接委托 `num_complex::{asin,atanh,atan}`。该库在 **`Inf` 输入** 与 **虚轴 `|Im|>1` 的越分支**上取值与 MATLAB 约定不同 ⇒ 覆盖 D1/D2/D3 三类（含 `asin(-1e16)` 的实部 NaN）。
2. **R5/S1/S2 不是 Inf 分支，是「小值被清零」**：`asin.rs:32 const ZERO_EPS: f64 = 1e-12` 与 `zero_small()`（`asin.rs:368 / 376`）把 **`1e-16` 这种合法结果抹成 `0`**；`asind`/`acscd` 乘 `180/π` 后仍是 `0`，与 R2026a 差 rel=1。**同款常量同款写法**还出现在 `acos.rs:31`、`acosh.rs:29`、`atanh.rs:29`（均 `1e-12`）⇒ 修法必须一起看，不能只改 asin。
3. **D7** 落在 `builtins\math\elementwise\angle.rs`，是**另一个 builtin**（不是 `trigonometry\*`）。尚未读到判定该文件的具体分支，**此处不写猜测结论**。

## 4. 层归属初判（按验收第 4 条，交 team-leader 裁）

- **D4 `Inf*1i` / `1i*Inf`**：这是**标量复数乘法**里 `Inf*0 → NaN` 的传播（`1i` 的实部是 `+0`，`Inf*+0 = NaN`），不在 `trigonometry\*` 的 builtin 内。**建议判出 L2、另立单**，本单不碰值层/解释器代码。
- **D7 `angle(-0)`**：在 L2 的 `angle` builtin 内，**可以在本单修**；但若 team-leader 认为应与 D5/D6 一起走别的单，我按裁定退出。
- 两条都等一句裁定，不自行扩范围。

## 5. 窗口计划（等批准再开）

- bat：`F:\软件开发\TensorLab\.tmp\stage\build-r9.bat`（内容同 r8，日志名改 `cargo-build-r9.log`）
- 计划任务：`TL_BUILD_R9`（`Register-ScheduledTask` + `cmd.exe /c`，`-AllowStartIfOnBatteries -DontStopIfGoingOnBatteries`，`-ExecutionTimeLimit 0`，不加 `-Trigger`）
- 预计 **50–65 min**（只动 `runmat-runtime` 与其下游 relink；r8 全量构建 58m37s）
- 内存预估同 r8（link 工作集峰 6.4 GB、FreePhysical 谷底 79 MB）⇒ 窗口内每 60 s 采样，**跌破 1,000 MB 立刻停、改 `-j 1` 重起**
- 装树：`xxx.new` + 自检 + `Move-Item -Force`；**按坑 87 先刷 mtime 再 rename**；窗口内不对 `target` 取指纹、不开第二窗口

## 6. 自查：旧探针的「复数只印实部」是否污染了既有结论（team-leader 00:20 第 ③ 条）

**触发**：本单探针发现 `fprintf(''%.17g'', 复数)` 在 MATLAB / TL 两边都**只印实部**，虚部被静默丢弃。必须回头查已交付的 48 格与极点 26 格。

**逐批核查结果**（按函数值域判断，不是猜）：

| 批次 | 涉及函数 | 输入 | 是否可能产生复数 | 结论 |
|---|---|---|---|---|
| 48 格 probe（Q1–Q16 × secd/cscd/cotd） | `secd 1./cosd`、`cscd 1./sind`、`cotd cosd./sind` | 实标量 | **不会**（三者对实输入恒返回实数，含 `±Inf` / `±0`） | **不受影响**，可作实部与符号证据 |
| 48 格 probe 的 R1–R6（atand/acotd/asind） | `asind` 等 | 实标量 | **R4/R6 会**（`|x|>1` 时复数），其余不会 | **R4 行的 ML 值不完整**：旧表显示 `-90`，实际 `-1e16` 的完整值是 `-90 + 2150.5689328002295i`；**该行不得作为虚部证据**。判定（FAIL）本身不受影响，因为 FAIL 是「TL 的实部 NaN vs ML 的 -90」 |
| 48 格 probe 的 S1–S5（acscd/asecd） | 同上 | 实标量 | `S1/S2` 的输入是 `±1e16`，但 `acscd(x)=asind(1./x)` 的 `1/x = ±1e-16` **落在 [-1,1] 内**，结果实数 | **不受影响** |
| 极点 26 格（K01–K26） | `secd/cscd/cotd` | 实标量（含 `-0`、`1e16`） | **不会** | **不受影响** |

**处置**：不复用旧表作为虚部证据；本单探针（`inv_inf_probe.m`）**所有复数一律拆 `real()/imag()` 打印**，`asin(±1e16)`、`asind(±1e16)` 的虚部在本单已重新取全（见第 2 节 D1c/D1d/R4a/R4b）。48 格的结论（48/48、Q4 翻正）与极点 26 格（REGRESSION=0）不因此改变，因为它们全部落在上表「不会产生复数」的行。

## 7. 扩格改前取证：35 格探针（21 格基线 + 14 格补测），为「改前/改后逐格对比」立基线

探针 `F:\软件开发\TensorLab\.tmp\stage\inv\inv_after_probe.m`（2,954 B / LF 37 / `CDA3C44CF1A12776315D2AE55F70F15FAF15306F25AB6272351770911F37E24E`）；实跑 TL r8 `88602334…311BDF`（180,770,304 B），`EXIT=0`。
raw：`raw-inv-baseline2\inv_after_probe.stdout.bin`（**1,403 B / LF 35 / CR 0 / `6C2CDA68FF5B750A70FCE4845C9ECDE42548B3CD46C8604DD7BE9E8F8D268ECF`**），stderr 15 B（非空，另存 `inv_after_probe.stderr.bin`）。
ML 侧真值：`%TEMP%\mlprobe\branch.out.txt`（1,056 B / `5A4D8E726F78DFA7E6141481B45E21820FECBBC3D210A2701443B826B189B13A`）+ `angle.out.txt`（242 B / `64ED35CC84AA1A7E1FD4A991797B76FAFAD5609DC2B9DAEB05E8698A02E7453A`）。

**改前 35 格中与 R2026a 不一致的 17 条**（其余 18 条一致；1 ulp 级另算 tol）：

| 格 | 输入 | TL(r8) re / im | R2026a re / im | 类 |
|---|---|---|---|---|
| A1 | `asin(Inf)` | `NaN` / `NaN` | `1.5707963267948966` / `-Inf` | A |
| A2 | `asin(-Inf)` | `NaN` / `NaN` | `-1.5707963267948966` / `Inf` | A |
| A4 | `asin(-1e16)` | `NaN` / `Inf` | `-1.5707963267948966` / `37.534508668464682` | C |
| B1 | `atan(2i)` | `+1.5707963267948966` / `0.54930614433405489` | `-1.5707963267948966` / 同 | B |
| B2 | `atan(-2i)` | `-1.5707963267948966` / `-0.54930614433405489` | `+1.5707963267948966` / 同 | B |
| C1 | `atanh(Inf)` | `NaN` / `NaN` | `0` / `1.5707963267948966` | A |
| C2 | `atanh(-Inf)` | `NaN` / `NaN` | `-0` / `-1.5707963267948966` | A |
| **C4** | **`atanh(-2)`** | `-0.54930614433405489` / **`+1.5707963267948966`** | `-0.54930614433405489` / **`-1.5707963267948966`** | **新增，见 §7.1** |
| D1 | `Inf*1i` | `NaN` / `Inf` | `0` / `Inf` | E（出 L2） |
| D2 | `1i*Inf` | `NaN` / `Inf` | `0` / `Inf` | E（出 L2） |
| E2 | `angle(-0)` | `3.1415926535897931` | `0` | F |
| **E3** | **`angle(-0-0i)`** | `3.1415926535897931` | **`0`** | **F（新增格）** |
| F1 | `asind(1e-16)` | `0` | `5.7295779513082318e-15` | D |
| F2 | `asind(-1e-16)` | `0` | `-5.7295779513082318e-15` | D |
| F4 | `asind(-1e16)` | `NaN` / `NaN` | `-90` / `2150.5689328002295` | C |
| F5 | `acscd(1e16)` | `0` | `5.7295779513082318e-15` | D |
| F6 | `acscd(-1e16)` | `0` | `-5.7295779513082318e-15` | D |

tol 级（不计 FAIL）：`A3 asin(1e16)` im 差 8e-15、`A6 asin(-2)` im 差 2e-16、`F3 asind(1e16)` im 差 6e-13（相对 3e-16）。

### 7.1 `atanh(-2)` 的虚部符号：`atanh.rs:408` 的注释与 R2026a 相反（新证据）

原注释断言「for real x with |x| > 1 … imaginary part **always +π/2, regardless of the sign of x**」。实测两侧：

- TL r8：`atanh(-2)` = `(-0.54930614433405489, +1.5707963267948966)`
- R2026a：`atanh(-2)` = `(-0.54930614433405489, **-1.5707963267948966**)`，而 `atanh(2)` = `(+0.5493…, +1.5708…)`

⇒ 实部公式 `0.5*ln((x+1)/(x-1))` 是对的，**虚部必须随 `sign(x)` 取号**（`atanh` 在越界分支上仍是奇函数）。这也是 `atanh(-Inf)` 必须给 `-π/2` 的原因：只修 `Inf` 而不修有限 `x<-1`，会造出 `atanh(-Inf)=-π/2` 但 `atanh(-2)=+π/2` 的自相矛盾。**该修正需 team-leader 单独批一行（`FRAC_PI_2.copysign(x)`）。**

### 7.2 `angle` 判据由真值锁定

`angle(0)=0`、`angle(-0)=0`、`angle(-0-0i)=0`、`angle(-1e-320)=3.1415926535897931`、`angle(1e-320)=0`；**且 R2026a 自己 `atan2(0,-0)=0`**（不是 IEEE 的 `+π`）⇒ 判据只能是「`re` 与 `im` **同时**为（任意符号的）零 ⇒ 返回 `+0`」，不能用「`re` 是 `-0`」或「`re<0`」。

## 8. MATLAB 原件落仓（team-leader 00:30/00:31 要求）+ 控制组 + 11→14 口径订正

### 8.1 原件路径与三元组（仓内可回取，`%TEMP%` 不再是证据载体）

| 文件 | bytes | LF | CR | sha256 |
|---|---|---|---|---|
| `docs\review\2026-12-09-l2-elfun-inv-inf\truth\truth_probe2.m` | 2,241 | 32 | 0 | `FB7855B03F3220A8F9450C587991FC3D7F212511D73D5727B55B4049A8FB9A7D` |
| `docs\review\2026-12-09-l2-elfun-inv-inf\truth\truth_probe2.out.txt`（R2026a `-batch`，`EXIT=0`） | **1,263** | 28 | 28 | **`207B93FA6A21FFCF57EB299E2A454C6645CB9FFCA65D995CA907223FCA0A8B9B`** |
| `docs\review\2026-12-09-l2-elfun-inv-inf\truth\truth_probe2.err.txt` | 0 | 0 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855`（空串 sha） |

### 8.2 「`-0` 到底有没有到达函数」——控制组（team-leader 要求的决定性一条）

同一次 `-batch` 运行内：

```
C1  ctrl 1/(-0 literal)  re=-Inf
C2  ctrl 1/(-0 variable) re=-Inf
C3  ctrl 1/(0)           re=Inf
C4  ctrl angle(-0 var)   re=0
C5  ctrl atan2(0,-0 var) re=0
```

⇒ `-0` **确实保号到达了函数**（`1/(-0)=-Inf`，字面量与变量两条都一样），而 `angle(-0)=0`、`atan2(0,-0)=0`。所以「MATLAB 的 `atan2` 与 IEEE 不同」成立，「探针把 `-0` 折成 `+0`」这一解释被排除。

**TL 侧的旁证（更强）**：同一批格在 TL r8 上跑（`raw-inv-baseline2\newcells_tl_probe.stdout.bin`，644 B / LF 13 / CR 0 / `CA81ED8764725A2E918A9F5299518C6AC860CF122C173FB3431D111ADAB99A8F`，EXIT=0，stderr 13 B）：

```
C1 1/(-0) = -Inf        C6 atan2(0,-0) = 0      C4 angle(-0) = 3.1415926535897931
```

即 **TL 自己的 `atan2` builtin 已经按 MATLAB 语义把 `atan2(0,-0)` 判成 `0`，只有 `angle` 直接裸调 `im.atan2(re)` 才给出 π**——这是 TL 内部同类函数之间的不一致，不是「MATLAB 特例」。

### 8.3 `atanh` 四格真值（防过修：不只 ±2）

| 格 | 输入 | R2026a re / im | TL r8 re / im | 判定 |
|---|---|---|---|---|
| M1 | `atanh(2)` | `0.54930614433405489` / `+1.5707963267948966` | 同 | OK |
| M2 | `atanh(-2)` | `-0.54930614433405489` / **`-1.5707963267948966`** | `-0.54930614433405489` / **`+1.5707963267948966`** | **FAIL（im 符号）** |
| M3 | `atanh(1.5)` | `0.80471895621705014` / `+1.5707963267948966` | 同 | OK |
| M4 | `atanh(-1.5)` | `-0.80471895621705014` / **`-1.5707963267948966`** | `-0.80471895621705014` / **`+1.5707963267948966`** | **FAIL（im 符号）** |
| M5 | `atanh(Inf)` | `0` / `+1.5707963267948966` | `NaN` / `NaN` | FAIL |
| M6 | `atanh(-Inf)` | **`-0`** / `-1.5707963267948966` | `NaN` / `NaN` | FAIL |
| M7 | `atanh(1)` | `Inf` / `0` | 同 | OK |
| M8 | `atanh(-1)` | `-Inf` / `0` | 同 | OK |

⇒ `x<-1` 的两个独立点（-2、-1.5）都是 `im = -π/2`，`x>1` 的两点都是 `+π/2`：虚部随 `sign(x)`，**不是「恒 +π/2」**。

### 8.4 `asin(NaN)` 的虚部（回应 diff 意见 2）

- R2026a：`asin(NaN)` = `(NaN, 0)`，且 `isreal(asin(NaN))=1`（**结果是实数，不是复数**）
- TL r8：`asin(NaN)` = `(NaN, **NaN**)`，因为 `zero_small(NaN)` 不改 NaN、虚部 NaN≠0 被判为复数
⇒ 补丁里 `value.is_nan()` → `(value.asin(), 0.0)` 是**照真值**，不是「NaN 就随便给 0」；并且它把输出类从 complex 改回 real，与 `isreal=1` 一致。

### 8.5 「11 格」口径错在哪（逐格列名）

**正确的是 14 格**，21 格中 OK 7、FAIL 14。逐格列名：
`D1a D1b D1d D2a D2b D3a D3b D4a D4b D7a R5a R4b S1a S2a`。

**早前为什么错**：00:1x 那句枚举写的是「D1a/D1b/D1d、D2a/D2b、D3a/D3b、D4a/D4b、D7a、R4b、S1a/S2a 中的 11 项」——
(a) 这串枚举本身相加是 `3+2+2+2+1+1+2 = 13`，与同一句里的「11」自相矛盾，我写「11」时**没有把枚举项加一遍**；
(b) 我在 `R5a/R4b/S1a/S2a` 这一组上把「R 批的 asind 小值（R5a）」与「R 批的 asind 越界（R4b）」当成同一类混数，导致漏计；
(c) 由此派生的「11 格」被 leader 引用进任务描述，属我把错数传上去，**订正为 14，且以本节逐格列名为准**。

### 8.6 为什么之前 `%TEMP%` 输出会「空」

根因不在 `%TEMP%`，而在 **`-batch` 的命令行参数里含 CJK**：`-batch "cd(''F:\软件开发\...''); xxx"` 或 `-sd <CJK 路径>` 都会让 MATLAB 起不到目标函数，表现为 **`EXIT=0` + stdout 0 B + stderr 0 B**（正是 leader 看到的那两个空文件）。
本轮的可行做法：探针 `.m` 与输出全放**纯 ASCII 路径**（`%TEMP%\mlprobe`，不含 CJK）跑，再用 PowerShell（本身能正确处理 CJK 路径）把 `.m`/`.out.txt`/`.err.txt` **复制进仓内 `truth\`**，复制后**重新采三元组**（上表即复制后实测）。⇒ 证据载体是仓内文件，`%TEMP%` 只作为中转。

## 9. 装树条件 1 的前置真值：`zero_small` 相关 6 格 + `isreal` 控制格（00:3x）

原件：`truth\truth_probe3.out.txt`（334 B / LF 8 / CR 8 / `BCA4C8E0B3A188701D3F996B57721BD76B872D6B9347CF425D18AC4B6ECC39D6`）、`truth\truth_probe3.m`（757 B / LF 9 / CR 0 / `3CDFF7B057C6270A81A9492A55C00782F6C3B322A893793D829505AD62434EED`）、`truth\truth_probe3.err.txt`（0 B / `E3B0C442…5B7852B855`）。
TL r8 对照：`raw-inv-baseline2\zerocells_tl_probe.stdout.bin`（204 B / LF 7 / CR 0 / `BD2B89E9F983852361B3CD757C3B32A22F2261DBC58045613A9611F565ACDA9C`，EXIT=0，stderr 13 B）。

| 格 | 输入 | R2026a re / im | TL r8 re / im | 判定 |
|---|---|---|---|---|
| N1 | `asin(1e-16)` | `9.9999999999999998e-17` / `0` | `0` / `0` | FAIL（被抹零） |
| N2 | `asin(-1e-16)` | `-9.9999999999999998e-17` / `0` | `0` / `0` | FAIL（符号一起丢） |
| N3 | `atanh(1e-16)` | `9.9999999999999998e-17` / `0` | `0` / `0` | FAIL |
| N4 | `atanh(-1e-16)` | `-9.9999999999999998e-17` / `0` | `0` / `0` | FAIL |
| N5 | `asin(1e-13)` | `1e-13` / `0` | `0` / `0` | **FAIL（新暴露的受害格）** |
| N6 | `asin(1e-10)` | `1e-10` / `0` | `1e-10` / `0` | OK（阈值外） |
| N7 | `isreal(asin(NaN))` | `1` | `0` | FAIL（类判定错：应为实） |

⇒ `ZERO_EPS=1e-12` 的杀伤面不止 1e-16：**1e-13 也被抹**（N5），1e-10 才幸免（N6）。这就是「伪造精度」的量化证据。
⇒ N7 给出 ML/TL **两侧**的 `isreal` 格：改后 TL 必须由 `0` 变 `1`（与 `asin(NaN)=(NaN,0)` 的 real 化一致）。

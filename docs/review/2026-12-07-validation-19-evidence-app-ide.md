# TL-L7-FIX-VALIDATION-19 取证表（13 条实测）

- 作者：app-ide-lead（取证角色，**未改任何 `.m` / 用例 json**）
- 日期：2026-12-07 03:2x
- 范围：Leader 03:25 更新后的 **13 条**（19 − `freqs-abnormal-7` 已随 26FAIL 的 `freqs` 修好 − 5 条 `is*` 零参由 toolbox 依据 MATLAB 文档判定）
- 逐条数据源：**真实二进制实跑**，两侧同一份用例代码
  - TensorLab：`target\artifacts\tensorlab-ac7ff940-20261207-003901.exe`
    （SHA-256 `AC7FF940F0834B422678641FD6DB93914DCD58215E06E27D452886AF8B1AEB97`，2026-12-07 00:39:01）
  - MATLAB：`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -batch`（R2026a）
  - 复现脚本与原始输出：`target/tmp-evidence-19/`（`evidence.mjs`、`table.json`、`runs.json`、`console.txt`）
  - 用例代码取自 `tests/toolbox_cases/*.json` 的 `abnormal` 段，未改动

## 判定口径（与 Leader 约定一致）

- **A**：MATLAB 拒绝、TensorLab 静默接受 → **TL 缺输入校验**
- **B**：MATLAB 接受、TensorLab 拒绝 → **TL 功能缺口**（方向相反，**绝不能"补个 error 让它报错"**）
- **C**：用例本身不成立（MATLAB 也接受，或双方都拒绝）→ **改用例，不补校验**

---

## 一、13 条逐条对照

| # | 用例名 | 函数 | 非法输入形态 | MATLAB 行为（原文 标识符 + 消息） | TensorLab 当前行为 | 分类 |
|---:|---|---|---|---|---|---|
| 1 | `ttest-abnormal-6` | `ttest` | alpha = **0**（`ttest(x,0,0)`，setup `x=[1 2 3 4 5]`） | `stats:ttest:BadAlpha` — ALPHA 必须为介于 0 和 1 之间的标量。 | **静默接受**，返回 `h=0`、`p=0.01324`、`ci=[-Inf …]` | **A** |
| 2 | `ttest-abnormal-7` | `ttest` | alpha = **1.1**（`ttest(x,0,1.1)`） | 同上 `stats:ttest:BadAlpha` | **静默接受**，返回 `h=1`、`p=0.01324`、`ci=[3.09463 …]` | **A** |
| 3 | `vartest-abnormal-7` | `vartest` | alpha = **1.1**（`vartest(x,1,1.1)`） | `stats:vartest:BadAlpha` — ALPHA 必须为介于 0 和 1 之间的标量。 | **静默接受**，返回 `h=1`、`p=0.08086`、`ci=[3.28197 …]` | **A** |
| 4 | `fmincon-abnormal-6` | `fmincon` | 初始点 **`x0=[]`**（第 2 参传空） | `optimlib:fmincon:EmptyX` — 初始点必须非空。 | **静默接受**，返回 `x` 为 `0x1`（空解）、`fval=0` | **A** |
| 5 | `lsqlin-abnormal-6` | `lsqlin` | `C=[]; d=[]`（前两参空矩阵） | `optimlib:lsqlin:FirstTwoArgsEmpty` — LSQLIN 的前两个参数不能为空矩阵。 | **静默接受**，返回 `x` 为 `0x1`、`resnorm=0` | **A** |
| 6 | `particleswarm-abnormal-7` | `particleswarm` | `nvars = 0`（`particleswarm(fun,0)`） | `MATLAB:particleswarm:expectedPositive` — nvars 应为 正值。 | **静默接受**，返回 `x` 为 `0x1`、`fval=0` | **A** |
| 7 | `patternsearch-abnormal-7` | `patternsearch` | `x0 = []`（`patternsearch(fun,[])`） | `globaloptim:patternsearch:initialPoint` — You must provide an initial point. | **静默接受**，返回 `x` 为 `0x1`、`fval=0` | **A** |
| 8 | `minreal-abnormal-6` | `minreal` | 容差 **`-1`**（`minreal(sys,-1)`，setup `sys=tf([1 2],[1 3 2])`） | `Control:transformation:minreal3` — "minreal" 命令的第二个输入参数必须为实数值。 | **静默接受**（负容差被忽略），返回 `h1=0.5`、`h2=0.66667` | **A** |
| 9 | `kaiserord-abnormal-7` | `kaiserord` | 通带/阻带偏差 **`dev=[-0.1 0.1]`**（setup `f=[0 0.4 0.5 1]; a=[1 0]`） | `signal:kaiserord:InvalidRange` — 频带边缘频率必须介于 0 和采样频率 Fs 的一半之间。 | **报错**：`Slicing only supported on tensors`（内核 K2 限制，**不是输入校验**） | **C（带风险）** |
| 10 | `regionprops-abnormal-6` | `regionprops` | 属性名 **`'BadProp'`**（setup `L=[1 1 0;0 2 2;0 0 3]`） | `MATLAB:regionprops:unrecognizedStringChoice` — 第 1 个输入 PROPERTIES 应与以下值之一匹配：…（随后列出 33 个合法属性名） | **静默接受**，返回 `y=2`（直接忽略非法属性名） | **A** |
| 11 | `tf2zp-abnormal-6` | `tf2zp` | 分母**首项为 0**：`tf2zp([1],[0 1])` | `Controllib:general:DenomZeroLeadCoef` — 分母必须有非零首项系数。 | **静默接受**，返回 `z` 空、`p` 空、`k=1` | **A** |
| 12 | `anova1-abnormal-6` | `anova1` | **单组**数据 `anova1([1 2 3 4])` | **接受**，返回 `p = NaN` | **接受**，返回 `p = 0` | **C** |
| 13 | `kruskalwallis-abnormal-6` | `kruskalwallis` | **单组**数据 `kruskalwallis([1 2 3 4])` | **接受**，返回 `p = 1` | **接受**，返回 `p = 0.39163` | **C** |

**汇总：A = 10 条，C = 3 条，B = 0 条。**

---

## 二、Leader 特别点名的两条判定（结论与预期相反，务必看）

1. **`tf2zp-abnormal-6` 是 A 类，不是 C 类**。MATLAB R2026a **不做**首项归一化，直接以 `Controllib:general:DenomZeroLeadCoef` 拒绝；TensorLab 反而静默返回 `z`/`p` 空、`k=1`。→ 应补"分母首项非零"校验。
2. **`kaiserord-abnormal-7` 不是"缺校验"，也不是"TL 过宽"**。MATLAB 以 `signal:kaiserord:InvalidRange` 拒绝；TensorLab 也报错，但报的是内核 K2 的 `Slicing only supported on tensors`——即 **TL 还没走到校验就撞了内核限制**。
   - 归 **C（双方均拒绝，用例本身可保留）**，但**必须记住**：一旦 K2 修好，TL 很可能会变成"静默接受 `dev` 为负"，届时自动转为 **A**。建议 toolbox 补校验时**不依赖该报错**，直接按 `dev` 非负写判定，这样 K2 修好后不会再冒出一次 WARN。
3. **`vartest` 分组有一处偏差**：任务给的"alpha 越界 3 条 = ttest×2 + vartest"里，`vartest-abnormal-6` 实际是 **`m0=0`（原假设方差为 0）**，不是 alpha 越界；该用例**双方都接受**（MATLAB `h=1,p=0,ci=[0.897401…]`；TL `h=1,p=0,ci=[0.8974…]`，数值一致）→ 属 **C**（无区分力，建议改用例）。真正的 alpha 越界是 `vartest-abnormal-7`（上表第 3 行）。

---

## 三、两条"静默假解"要特别注意（A 类里最危险）

| 用例 | TensorLab 返回值 | 问题 |
|---|---|---|
| `fmincon-abnormal-6` | `x` 为 `0x1`（**空解**）、`fval=0` | 空初始点被当成"最优解是空"，`fval=0` 会被误读为"优化成功且目标为 0" |
| `lsqlin-abnormal-6` | `x` 为 `0x1`、`resnorm=0` | 同上，空问题被算成"残差 0 的完美解" |
| `particleswarm-abnormal-7` / `patternsearch-abnormal-7` | `x` 为 `0x1`、`fval=0` | 同上 |

这四条不是"返回了错误数值"，而是**把非法问题包装成成功解**，比返回 NaN 更容易骗过下游脚本。

---

## 四、一条度量侧提醒（不属本次修复范围）

`particleswarm` 与 `patternsearch` 在 `tests/toolbox_cases/optimization.json` 中是 **`matlab:false`**（函数级声明），因此官方对拍里它们的 abnormal 用例**没有 MATLAB 对照**。本次我实测补上了 MATLAB 行为（两者都有明确校验错误），建议 toolbox 后续评估是否把这两个函数的 `matlab` 打开，否则这类"TL 缺校验"将长期无法被度量发现。

---

## 五、未纳入本次范围（避免重复劳动）

- `freqs-abnormal-7`：Leader 已确认随 26FAIL 的 `freqs` 标量 N 分支修好（现为 PASS），未复跑。
- `isenum` / `isjava` / `iscom` / `isinterface` / `istabular` 零参调用 5 条：toolbox 依据 MATLAB 文档判定 A 类并动手，未实跑。
- `ss2zp`（缺可选参数 `iu`）、`zp2ss`（k=0 未处理）两条 B 类：Leader 明确"在别的任务里"，本次**未取证、未改动**。

---

## 六、被测函数口径确认

| 函数 | 是否进 MATLAB 批处理 | 备注 |
|---|---|---|
| `ttest` / `vartest` / `anova1` / `kruskalwallis` / `minreal` / `tf2zp` / `regionprops` / `kaiserord` / `fmincon` / `lsqlin` | 是 | 与官方 harness 一致 |
| `particleswarm` / `patternsearch` | **否**（`matlab:false`） | 本次**额外**实跑 MATLAB 取得参考行为，仅作证据，不改 harness |
| `anova1` / `kruskalwallis` | 是（但官方 harness 会按绘图正则剔除） | 本次以 `set(0,'DefaultFigureVisible','off')` 单独成组实跑，MATLAB 进程 exit=0，**未崩溃** |

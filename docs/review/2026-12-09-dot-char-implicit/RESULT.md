# dot('a','b')：char 隐式数值转换 —— 定层与受影响清单（只读部分）

- 任务：`TL-L5-DOT-CHAR-IMPLICIT-CONV`
- 归属：toolbox-lead（L7）
- 时点：2026-12-09（采集 20:11–20:12 +08:00）
- **状态：只读部分已交付；修复未做（构建冻结）**。Leader 20:14 指令：compare 结果绑在 `bb986306…79de`，本轮只做 ①受影响清单 ②定层。
- **时序如实声明**：两次采集跑在 Leader 该指令（20:14:02）**之前**（run3 计时 MS=11091 与 MS=447，日志见 `raw/`）。收到指令后**已停止一切 MATLAB/TL 复跑**，未再开窗口。

## 1 被测 exe 三元组

| 项 | 值 |
|---|---|
| 路径（冻结副本，本次实际执行体） | `target\artifacts\tensorlab-filename-v2-BB986306-20261209-084436.exe` |
| bytes | 180,847,104 |
| sha256 | `BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE` |
| mtime（副本 / `target\debug\tensorlab.exe`） | 2026-12-09 08:46:12.072 / 08:44:36.129 |
| 两者是否逐字节相同 | **True**（同 sha256、同 bytes） |

## 2 MATLAB R2026a 真值矩阵（原文）

命令形态：`"D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" -batch "run('…\ML_dotchar.m')"`；`EXIT=0`、stderr 0 B。
**中文字符一律用 `char([码点])` 构造**，避免脚本编码与终端编码干扰真值。

```
CASE|A1|dot(a,b)
OK|9506|class=double|size=1x1
CASE|A2|dot(ab,cd)
OK|19403|class=double|size=1x1
CASE|A3|dot(abc,def)
OK|29696|class=double|size=1x1
CASE|A4|dot(a b,c d) space
OK|20427|class=double|size=1x1
CASE|A5|dot(cjk2,cjk2)
INPUT|codes=[20013 25991]|[23383 31526]
OK|1287356245|class=double|size=1x1
CASE|A6|dot(abc,[1 2 3]) char x double
OK|590|class=double|size=1x1
CASE|A7|dot(abc,def,1) with dim
（**该格输出被格式串污染，见 §6，未采到可用值**）
CASE|A8|dot(a,bc) length mismatch
ERR|MATLAB:dot:InputSizeMismatch|A 和 B 的大小必须相同。
CASE|A9|dot(,,) empty
OK|0|class=double|size=1x1
CASE|A10|dot(single char + numeric scalar)
OK|9506|class=double|size=1x1
CASE|A11|dot(b,c,2) digits via char
OK|7952|class=double
CASE|A12|cross(a,b) size2 char
ERR|MATLAB:cross:InvalidDimAorBForCrossProd|在获取交叉乘积的维度中，A 和 B 的长度必须为 3。
CASE|A13|cross(abc,def) size3 char
OK|[-3 6 -3]|class=double
CASE|A14|cross([1 2],[3 4]) numeric size2
ERR|MATLAB:cross:InvalidDimAorBForCrossProd|在获取交叉乘积的维度中，A 和 B 的长度必须为 3。
CASE|A15|cross([1 2 3],[4 5 6]) numeric size3
OK|[-3 6 -3]|class=double
CASE|A16|abs(char) / plus(char,char) / double(char) baseline
SUBCASE|abs=97
SUBCASE|plus=195
SUBCASE|double=97
DONE
```

> 说明：`A16` 的 `plus`/`abs`/`double` 三格用来证明「char→数值」在 MATLAB 是**全局隐式转换**，不是某个函数的特例。

## 3 TL 侧同序列（原文，冻结 exe 上实跑）

`EXIT=0`，stdout 2,468 B，stderr 13 B（`[VM 95.0 ms]`）。

```
CASE|A1|dot(a,b)
ERR|RunMat:dot:InvalidInput|dot: unsupported input type char; expected numeric or logical values
CASE|A2|dot(ab,cd)        ERR|RunMat:dot:InvalidInput|同文案
CASE|A3|dot(abc,def)      ERR|RunMat:dot:InvalidInput|同文案
CASE|A4|dot(a b,c d)      ERR|RunMat:dot:InvalidInput|同文案
CASE|A5|dot(cjk2,cjk2)    ERR|RunMat:dot:InvalidInput|同文案
CASE|A6|dot(abc,[1 2 3])  ERR|RunMat:dot:InvalidInput|同文案
CASE|A7|dot(abc,def,1)    ERR|RunMat:dot:InvalidInput|同文案
CASE|A8|dot(a,bc)         ERR|RunMat:dot:InvalidInput|同文案（注意：MATLAB 此处报的是 InputSizeMismatch）
CASE|A9|dot empty         ERR|RunMat:dot:InvalidInput|同文案
CASE|A10|dot(a,98)        ERR|RunMat:dot:InvalidInput|同文案
CASE|A11|dot(digits char) ERR|RunMat:dot:InvalidInput|同文案
CASE|A12|cross(a,b)       ERR|RunMat:cross:InvalidInput|cross: unsupported input type char; expected numeric or logical values
CASE|A13|cross(abc,def)   ERR|RunMat:cross:InvalidInput|同文案
CASE|A14|cross([1 2],[3 4])   ERR|RunMat:cross:InvalidInput|cross: inputs must have a dimension of length 3
CASE|A15|cross([1 2 3],[4 5 6])   OK|vals=-3 6 -3
CASE|A16|abs/plus/double char baseline
ERR|abs|RunMat:compatibility:AbsCharacterInputExtension|abs: abs with character input is a RunMat extension; enable runmat compatibility mode to use it
SUBCASE|plus=195
SUBCASE|double=97
CASE|A17|sum/prod/mtimes char
ERR|sum|RunMat:sum:InvalidInput|sum: invalid input: sum: unsupported input type char; expected numeric or logical values
ERR|prod|RunMat:prod:InvalidInput|prod: invalid input: unsupported input value CharArray(CharArray { data: ['a', 'b', 'c'], shape: [1, 3], rows: 1, cols: 3 })
ERR|mtimes|RunMat:mtimes:InvalidInput|mtimes: unsupported operand types
DONE
```

## 4 逐格对照（MATLAB vs TL）

| 格 | 输入 | MATLAB | TL | 判 |
|---|---|---|---|---|
| A1 | `dot('a','b')` | OK 9506 | ERR char | **反** |
| A2 | `dot('ab','cd')` | OK 19403 | ERR char | 反 |
| A3 | `dot('abc','def')` | OK 29696 | ERR char | 反 |
| A4 | `dot('a b','c d')`（含空格） | OK 20427 | ERR char | 反 |
| A5 | 中文 2 字（码点 20013/25991 × 23383/31526） | OK 1287356245 | ERR char | 反 |
| A6 | `dot('abc',[1 2 3])` 混合 | OK 590 | ERR char | 反 |
| A7 | `dot('abc','def',1)` | **未采到**（§6） | ERR char | 不可判 |
| A8 | `dot('a','bc')` 长度不匹配 | ERR `dot:InputSizeMismatch` | ERR char（**先类型后尺寸**） | 反（错误优先级也不同） |
| A9 | `dot('','')` | OK 0 | ERR char | 反 |
| A10 | `dot('a',98)` | OK 9506 | ERR char | 反 |
| A11 | 数字字符 `'123'·'456'` | OK 7952 | ERR char | 反 |
| A12 | `cross('a','b')` | ERR **长度**（InvalidDimAorBForCrossProd） | ERR **类型** | 反（顺序反） |
| A13 | `cross('abc','def')` | OK `[-3 6 -3]` | ERR char | 反 |
| A14 | `cross([1 2],[3 4])` | ERR 长度 | ERR 长度 | 同（数值路径本来就对） |
| A15 | `cross([1 2 3],[4 5 6])` | OK `[-3 6 -3]` | OK `-3 6 -3` | 同 |
| A16 | `abs('a')` / `'a'+'b'` / `double('a')` | 97 / 195 / 97 | ERR(扩展门) / 195 / 97 | 部分反 |
| A17 | `sum('abc')` / `prod('abc')` / `'ab'*'cd'` | 见 §2（MATLAB 该三格本轮未采） | 全 ERR char | 待补 |

**数值独立核算**（不用两边输出互证）：97×98=9506 ✓；97×99+98×100=19403 ✓；97×100+98×101+99×102=29696 ✓；97×99+32×32+98×100=20427 ✓；20013×23383+25991×31526=1287356245 ✓；97×1+98×2+99×3=590 ✓；49×52+50×53+51×54=7952 ✓；cross([97 98 99],[100 101 102])=[9996−9999, 9900−9894, 9797−9800]=[−3 6 −3] ✓。

## 5 定层结论（核心）

**这是「char 隐式数值转换」面（共享入口缺分支），不是「dot 的签名校验」面。责任层 = L2 内核（runmat-runtime 值转换），不在 L7。**

主证据（源码级，一处共享入口）：

- `third_party\runmat\runmat-runtime\src\builtins\common\tensor.rs:251-265` `value_into_tensor_impl` 只处理
  `Value::Tensor / LogicalArray / Num / Int / Bool`，其余一律走
  `other => Err("{name}: unsupported input type {class}; expected numeric or logical values")`
  —— **没有 `Value::CharArray` 分支**。
- `math\linalg\ops\dot.rs:341-344` 用的正是 `tensor::value_into_tensor_for(DOT_NAME, …)`；
  `math\linalg\ops\cross.rs:430-433` 用的是同一入口。⇒ **两函数的 char 拒绝来自同一行代码，不是各自校验**。

旁证（行为级）：

1. `'a'+'b'=195`、`double('a')=97` 在 TL 上**通过** ⇒ 「char→数值」的能力在算子/转换层**存在**，只是没接进这个共享入口。
2. `cross('abc','def')`（长度合法）MATLAB 得 `[-3 6 -3]`，TL 仍报类型错 ⇒ 不是「cross 有更严校验」，而是入口先拒。
3. `sum`/`prod` 同病，且 `prod` 连错误文案都泄漏 Rust Debug 串（`CharArray { data: ['a','b','c'] … }`）——同族问题，另一单。

**A12 的顺序错位是同一根因的派生**：MATLAB 先把 char 转成 double，再判长度，所以 `cross('a','b')` 报长度；TL 在入口就拒绝类型，永远走不到长度判定。修好入口后 A12 的顺序问题**大概率自动消失**，但 A12 单要求由真值确认，不能据此推。

## 6 未采到 / 缺陷登记

- **A7 格不可用**：`fprintf('OK|%.17g|class=%s|size=%dx%d\n', v, class(v), …)` 在 `v` 为 1×3 时被 MATLAB 的「格式串按首参元素循环」机制错配，输出被污染（实测可见 `size=100x111`、`class=ble` 之类碎片）。已写补采脚本 `ML_dotchar_a7.m`（改用 `mat2str`），**因 MATLAB 窗口不归我而未执行**。该格一律标「不可判」，不猜值。
- **A17 的 MATLAB 侧三格（sum/prod/mtimes）本轮未采**，只在 TL 侧有结果；不得作为对照结论使用。
- 受影响清单是**源码入口枚举**，除 A1–A17 抽样外**未逐函数实测**；未实测者一律标「按源码推断同病」，不得写成「已确认」。

## 7 受影响函数清单（枚举，不要求全修）

**共享入口族：191 个文件调用 `value_into_tensor_for / value_into_tensor / value_to_tensor`**（`third_party\runmat\runmat-runtime\src\builtins` 下，按目录计）：

| 目录 | 文件数 | 目录 | 文件数 |
|---|---:|---|---:|
| array（creation/indexing/shape/sorting_sets） | 29 | math/elementwise | 24 |
| math/linalg（ops/solve/structure） | 19 | math/reduction | 17 |
| math/trigonometry | 20 | math/rounding | 6 |
| math/signal | 11 | math/interpolation + fft | 4 |
| stats（hist/ml/random/summary） | 34 | plotting（core/ops） | 9 |
| image（color/filters） | 4 | io/tabular | 3 |
| logical/bit | 1 | cells + control + datetime + duration + finance + deep_learning | 9 |
| acceleration/gpu | 1 | common（tensor.rs 本体） | 1 |

**接受两个数值实参、且经该入口的典型 builtin**（同一根因，全部对 char 报同一句）：`dot`、`cross`、`sum`、`prod`、`mean`、`median`、`std`、`var`、`cumsum`、`cumprod`、`cummax`、`cummin`、`diff`、`trapz`、`cumtrapz`、`mod`、`rem`、`hypot`、`atan2`、`kron`、`intersect`、`ismember`、`setdiff`、`union`、`setxor`、`mldivide`、`mrdivide`、`det`、`inv`、`rank`、`norm`、`vecnorm`、`bandwidth`、`ishermitian`、`issymmetric`、`symrcm` …（完整文件清单见 §7 表；逐个实测未做）。

**另一族（不同根因，别混）**：32 个 builtin 已有 `*CharacterInputExtension` 兼容门（`abs`/`log`/`sin` 族/`hypot`/`gamma` 等）——它们**已实现** char 支持，只是被 compatibility 门关掉（`abs('a')` 实测报 `RunMat:compatibility:AbsCharacterInputExtension`）。这两族修法不同：前者要补转换，后者是门策略问题。

## 8 缺口与下一步（等解冻）

1. **修复动作未做**：构建冻结，任何 `cargo build` 会让已跑完的 compare 段作废；且按分层，改动落在 L2（`common/tensor.rs` 共享入口），**本层无持笔权**，应由 numeric-core-lead 实施 + 全量门禁复跑。
2. 修复方向（只给方向，不代改）：在 `value_into_tensor_impl` 增加 `Value::CharArray` → `Tensor`（码点即值，`rows×cols` 保形）分支；是否同时受 `RunMatOnly` 扩展门约束，需 Leader 裁定（现网 32 个 builtin 的既定做法是「受门控」，直接开会让这批门行为改变）。
3. 修复后须在**新 exe** 上复跑 A1–A17 并报新三元组，做修复前后逐格对照。
4. **归因须非当事人复核**：本文件为当事人出证，复核建议由 platform-eng-lead 或 numeric-core-lead 做。

## 9 附件三元组（口径 B = 数 0x0A）

| 文件 | bytes | LF | sha256 |
|---|---:|---:|---|
| `raw\ML_dotchar.m` | 3,807 | 53 | `AE3EBC2E7CE6E861B8578A453FAE3F01C7F337F9E191BEFF6B41BC6FA075C1A5` |
| `raw\ML_dotchar.stdout.txt` | 1,328 | 37 | `6ED26F57262CD4C0343D2D3D97796DD6FFA37ED4ADC365C9650347878009A08A` |
| `raw\ML_dotchar.stderr.txt` | 0 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` |
| `raw\ML_dotchar.exit.txt` | 2 | 1 | `9A271F2A916B0B6EE6CECB2426F0B3206EF074578BE55D9BC94F6F3FE3AB86AA` |
| `raw\TL_dotchar.m` | 3,649 | 163 | `EE1A6C1058EBD1171E4318FE30CF3DAB31E56C086E80E28DCDD085E541D3C49A` |
| `raw\TL_dotchar.stdout.txt` | 2,468 | 39 | `B785404D66780486B21E5AD5184CA85B9CB9F7446D1D9B5835751AFC72298535` |
| `raw\TL_dotchar.stderr.txt` | 13 | 1 | `40705F1E278297CA7763303FDB8ABD17579F153ACBD7CEAB206FC6A9FE36F492` |
| `raw\TL_dotchar.exit.txt` | 2 | 1 | `9A271F2A916B0B6EE6CECB2426F0B3206EF074578BE55D9BC94F6F3FE3AB86AA` |

> 本文件自身三元组不写在文件内（度量信息不得写在被度量对象内部）。

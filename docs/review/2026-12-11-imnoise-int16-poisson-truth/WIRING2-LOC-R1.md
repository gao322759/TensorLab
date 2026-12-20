# TL `RunMat:IndexOutOfBounds` 定位（WIRING-2 附带任务，限时）

- 时刻：2026-12-11T05:31–05:37（本地）
- 授权：Leader 05:30「限时 20 分钟、**只定位**」
- 边界（自查）：未改 `toolbox\`、`tests\`、未开 build 窗口、未写 `gaps.md`、**未改** `predict_int16_poisson.m`
- 一句话结论：**是 TL 的 logical 索引缺陷（比较表达式产出的掩码 + 单元素/单元素源），不是 predictor 不兼容，也不是形状/朝向问题**；`numeric-core-lead` 05:31 给的「n×n 广播」假说已被实测推翻（§3）。

## §1 最小复现（loc7.m）

```matlab
v = (1:9)';
a = v == 7;
w = v(a);          % line 5
```
命令与 stdout/stderr 原文：

```
Set-Location "F:\软件开发\TensorLab"
& ".\target\debug\tensorlab.exe" run ".tmp\wiring2\loc7.m" --timeout-ms 120000
```
```
tensorlab.exe : Error (line 5): Index out of bounds
[VM 48.0 ms]
```
`exit=1`。MATLAB R2026a 语义：`a` 为 9×1 logical 且恰 1 个 true ⇒ `w` = 7（1×1 double），**不报错**。完整落盘 `.tmp\wiring2\loc7.stdout.txt`（406 B / `869C6E8E…F622D0`）。

## §2 触发 / 不触发矩阵（全部 TL 实跑，`loc2/loc4/loc5/loc6`）

**触发 `RunMat:IndexOutOfBounds`**
| 用例 | 表达式（源 / 掩码） | 出处 |
|---|---|---|
| 9×1 源，比较表达式掩码**恰 1 个 true** | `a=v==7; v(a)` | G2 |
| 同上，内联写法 | `v(v==7)` | G5 |
| 同上，另一来源 | `v((numvec)==1)` | G8 |
| true 在末位 / 首位 | `v(v==9)` / `v(v==1)` | F9 / F10 |
| 行向量同款 | `r=(1:9); r(r==7)` | F11 |
| 3×3 矩阵同款 | `M(M==5)` | F13x |
| **1×1 源 + 比较表达式 false 掩码** | `x=7; x(x<3)` | T2 / R4 |
| 同款，1×1 由索引得到 | `q=v(5); q(q<0)` | G11 |
| 同款，1×1 由算术得到 | `zeros(1,1)+7` | R6 |
| 同款，1×1 由 reshape 得到 | `reshape(7,1,1)` | R7 |
| 预测器循环内的真实形态 | `idx2=7; t(7)=0.1; g(7)=0.3; idx2(t(idx2)>g(idx2))` | T9 |

**不触发（正常）**
| 用例 | 表达式 | 出处 |
|---|---|---|
| 多元素掩码 0 个 true | `v(v>20)`；`x=[7 8]`；`x=[7;8]`；2×2 `x(x<0)` | G4/F3、G16、G17、R10 |
| 多元素掩码 ≥2 个 true | `v(v>6)`（3 个）、`v(find(a))` | G3/G6、F5 |
| **logical 字面量**（1 个 true / 全 true） | `v([true false … false])`、`v(true(9,1))` | G7、F8 |
| **1×1 字面量 + false 掩码** | `x=[7]; x(x<3)` | T4 / R5 |
| 1×1 源 + **true** 标量掩码 | `q(q<100)`、`x(x>3)` | G10、G15 |
| **等价数值下标** | `v([5])`、`v(5:5)`、`v(find(a))` | F6、F7、F5 |
| logical 变量作 1×1 源的 false 掩码 | `x=7; m=false; x(m)` ⇒ 空 | G14 |

**另发现两个同族差异（单列，不当同一缺陷合并）**
- `x = 7; y = x(false)` / `x(true)` ⇒ **`RunMat:UnsupportedIndexType`**（MATLAB 合法）— G12/G13，与上表缺陷**错误标识不同**。
- `e.message` 实测为 `Index out of bounds`（M0），错标识固定为 `RunMat:IndexOutOfBounds`。

**归纳（实测口径）**：崩与「源朝向 / 元素总数 / true 的位置」都无关，而与**掩码是否为比较表达式产出**且**选择结果或源为单元素**有关：
- 选择结果恰 1 个元素 ⇒ 崩（字面量掩码除外）；
- 源为 1×1 且选择结果为空 ⇒ 崩（掩码为比较表达式时；字面量掩码与 `m=false` 变量不崩）；
- 多元素结果（0 个或 ≥2 个 true）⇒ 正常。

## §3 推翻「n×n 广播 / 朝向丢失」假说（loc3 实测）

`numeric-core-lead` 05:31 推测：`rand(size(idx2))` 在 TL 丢朝向 ⇒ `t(idx2)>g(idx2)` 广播成 9×9 ⇒ 越界。实测（int16 3×3、seed 无关）：

| 探针 | 结果 |
|---|---|
| P0 `a=a(:)` | 9×1（ndims=2, d1=9, d2=1） |
| P2 `g=exp(-a(idx1))` | 9×1 |
| P3/P4 `em` / `t = ones(size(g))` | 9×1 |
| P5 `idx2=(1:9)'` | 9×1 |
| **P6 `rand(size(idx2))`** | **9×1**（numel=9） |
| P7 `rand(9,1)` | 9×1 |
| P9/P10 `t(idx2)` / `g(idx2)` | 9×1 |
| P11 `mask = t(idx2)>g(idx2)` | **9×1**，ntrue=3（**不是 9×9**） |
| P12 `idx2(mask)` | OK，3×1 |

⇒ 朝向/广播假说**不成立**；`rand(size(...))` 在 TL 保持列朝向。崩因在掩码的**元素个数**语义，不在形状。

## §4 判定域与层归属

- **判定：TL 缺陷，不属 predictor 不兼容。** 依据：同一脚本在 MATLAB 语义下合法；TL 对**等价数值下标**（`v(find(a))`）正确；而字面量 logical 掩码正确、比较表达式产出的掩码在单元素情形崩 ⇒ 同一语义的两条实现路径分叉。
- **层归属（供 Leader 派单参考）**：MATLAB 索引语义属 **L3 解释器/原生执行边界**（`runtime-lead` 域）。静态线索（只读、未改）：
  - `third_party\runmat\runmat-native-executor\src\execute\indexing.rs`：`materialize_selectors` / `materialize_selector_expression` / `NativeIndexExpressionKind`，`IndexOutOfBounds` 抛点见 `:188`、`:588`、`:617`、`:629`；
  - `third_party\runmat\runmat-runtime\src\builtins\common\indexing.rs`（多处 `RunMat:IndexOutOfBounds`，含 `:69/:94/:100/:126`）。
  - 假说（**未证**）：**「verified Native IR」selector 路径**处理比较表达式产出掩码时有缺陷，字面量掩码与解释器回退路径正确。
- **仍未判定、缺哪个观测**：①native 与 interp 实际各走哪条——需一次「同脚本绕开/禁用原生路径」的对照实跑；当前无 build 窗口，TL 是否暴露运行时开关**未验证**，故此条只给静态指向，**不当结论**。②`loc1` 记「8×8 未崩」与本缺陷的相容性**未复核**——缺一次 8×8 逐轮 `numel(idx2)`/掩码规模跟踪。

## §5 与 `predict_int16_poisson` 崩溃点的对应

`loc1` 已定位崩在 Knuth 循环 `idx2 = idx2(t(idx2) > g(idx2));`、iter3。此时 `idx2` 已缩为 **1 元** ⇒ 掩码是比较表达式产出的 1×1 ⇒ 命中 §2「1×1 源 + 比较表达式 false 掩码」族（与 G11/T9 同形）。**该行在 MATLAB 侧完全合法**，故不改 predictor 语义。

## §6 「改用 golden 比对」能否保住 oracle 传递效力（Leader 第四问，判定）

**结论：能保住，但有三条前提必须钉住。**

理由：golden 若取自 **MATLAB R2026a 真值**（即 t6 已 PASS 的 MATLAB 链：`imnoise(int16,'poisson')` 输出，或 MATLAB 侧 `predict_int16_poisson` 的输出），它冻结的是 **MATLAB 行为**，不是 TL 缺陷；TL 缺陷只会表现为 `mismatch≠0`，不会把错值固化成「预期」。

前提：
1. **golden 生成器必须是 MATLAB 侧**，禁止用 TL 输出生成 golden（否则把 TL 缺陷冻结成预期）。
2. golden 文件须带七元 + 生成脚本 + 44 格/seed 清单；若将来 `rand` 修好导致 MATLAB 侧数值无需变（MATLAB 侧不变，故 golden 稳定），如发生变化必须重生成并留 `SUPERSEDED-BY` 记录。
3. `v_wiring2_tl.m` 的 **44 格与判据（mismatch=0 / err=0）一字不改**，只把「TL 侧现算 predictor」替换为「读 golden」。

**代价（须 Leader 知情）**：golden 比对**失去**「在 TL 内自己算一遍」的诊断力——TL 缺陷会静默变成 `mismatch≠0`，定位变难。建议把「现算 predictor」保留为可选开关（golden 作主判据），两者并存。

**低成本备选（不覆盖 R1）**：把 predictor 掩码行改成 `idx2 = idx2(find(t(idx2) > g(idx2)));`——`F5` 已证等价的数值下标路径在 TL 正常。语义等价，但构成 **predictor R2**：须重新预注册（sha+mtime 先写后跑）、并在 MATLAB 侧重跑 t6 确认 44 格 `mismatch=0` 不变；**R1 不得覆盖、不得删除**。

## §7 未做（诚实登记）

- 未改任何被测文件（`toolbox\`、`tests\` 零改动）；未跑 MATLAB（本轮不需要）。
- 未定位到具体 Rust 代码行：无 build 窗口 ⇒ 不能加打印/插桩；无运行时开关验证 ⇒ 不能分叉 native/interp。
- 未复跑 8×8 逐轮跟踪（§4 观测缺口）。

## §8 七元（本批产物）

| 文件 | bytes | sha256 | LF | CR | BARE_LF | BOM | mtime |
|---|---|---|---|---|---|---|---|
| `.tmp\wiring2\loc2.m` | 1,808 | `68FA55FD09561652F62FD5BA6723520D68D454A22D6DD89D9C22417851732C9A` | 23 | 0 | 23 | NO | 05:31:26.2581990 |
| `.tmp\wiring2\loc3.m` | 2,477 | `8EE306ACC4E2A2B148FD482733DFD5D51CF7D9EC01DF120C8CA8324A34AA68BF` | 61 | 0 | 61 | NO | 05:32:03.2112841 |
| `.tmp\wiring2\loc4.m` | 3,456 | `B9A3147279918DABD58FF0FD96EC7BF98B7E704C28CB5D6D9F138FFDD51A4923` | 72 | 0 | 72 | NO | 05:32:29.6453788 |
| `.tmp\wiring2\loc5.m` | 3,113 | `C17E5902E4E000B81B1A36822D54B43BA15DFAA97B40AB46A39B0ADED9D9CB62` | 31 | 0 | 31 | NO | 05:32:52.8463780 |
| `.tmp\wiring2\loc6.m` | 2,624 | `82F5F39827D7789582DB1536CFC4DE6CC5D0B9A43F344FAD70C95404D2326856` | 24 | 0 | 24 | NO | 05:33:13.9555506 |
| `.tmp\wiring2\loc7.m` | 211 | `0EBFFF4384202A7CD58AB9F859B8574D4BA9A235CE945B9B2536EEC8D4991344` | 6 | 0 | 6 | NO | 05:33:52.4656671 |
| `.tmp\wiring2\loc2.stdout.txt` | 663 | `B7A1839EBCE2672A5D22EC4C5DD9F0E6E23AB98A15169A39B8182C804DFDC926` | 20 | 20 | 0 | NO | 05:34:01.5868185 |
| `.tmp\wiring2\loc4.stdout.txt` | 882 | `6DFC29D13C8B023858BA9AB48EB89527FC8167F9146DC3D8D36287F5DC7F63C2` | 24 | 24 | 0 | NO | 05:34:02.5958175 |
| `.tmp\wiring2\loc5.stdout.txt` | 1,012 | `D22764F3BE89AAC160151308DB40EBCEA76F867E32AF26E88DD16F6C5ACF87F7` | 27 | 27 | 0 | NO | 05:34:03.3506040 |
| `.tmp\wiring2\loc6.stdout.txt` | 897 | `11BB7CD2032CF797EBF63EE525F7F1A92E41E38017386EAA0A9EBFF958226439` | 25 | 25 | 0 | NO | 05:34:03.8732198 |
| `.tmp\wiring2\loc7.stdout.txt` | 406 | `869C6E8E89037B2AE3259E0FCAA6CCB6B47139C8B3FF256EACA73CE3FEB622D0` | 9 | 9 | 0 | NO | 05:34:04.7453155 |
| `.tmp\wiring2\loc1.m`（上轮已存在） | 1,865 | `1A91313546042E6A0F10B6FFF4AE59B7C4A9B233B7407707029B140A4BB35601` | 36 | 0 | 36 | NO | 05:31:05.1991316 |
| `.tmp\wiring2\loc1.stdout.txt`（上轮） | 842 | `3B9E5E4078F886289E8588B15D00DE1D56E684A69D1819F124ABB257400851D3` | 35 | 35 | 0 | NO | 05:31:11.7641596 |

- `LONE_CR = CR − (LF − BARE_LF)`：`.m` 均为 `0 − (n − n) = 0`；`.stdout.txt` 均为 `n − (n − 0) = 0` ⇒ 全 0，断言通过。
- `*.stdout.txt` 是 PowerShell `Set-Content -Encoding ASCII` 产出，故为 CRLF（`BARE_LF=0`），非手工件，如实登记。

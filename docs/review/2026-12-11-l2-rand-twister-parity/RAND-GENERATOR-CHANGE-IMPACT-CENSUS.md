# 换生成器影响面普查（TL-L2-RAND-TWISTER-PARITY · 动手前必读）

对象：把 TL 的 `RunMatLcg`（`(state>>11)*2^-53`，单字/值）换成 MT19937-32（双字/值）这件事，
**会让全库哪些带数值断言的用例变红**。
本文件是**只读普查**，窗内完成，未触碰 `target`、未编译、未跑 exe。
普查时间：2026-12-11 06:20–06:38（构建窗 05:46:10 仍在进行中）。

分类口径（Leader 05:59 定义）：
- **A 类**：断言的是「TL 当前 LCG 的某个具体值」⇒ 换生成器后必红，属「断言了错误行为」，改断言需用户批；
- **B 类**：只断言形状/范围/单调性/结构/可复现性 ⇒ 不受影响；
- **C 类**：本身用 MATLAB 真值或解析值 ⇒ 换生成器后应由错变对或压根不受影响，是收益。

---

## 0. 普查范围与命中（集合级）

| 范围 | 文件数 | 含 `rng(`/`rand(` 的文件 | 说明 |
|---|---|---|---|
| `toolbox\**\*.m` | **530** | **0** | 全部 530 个 `.m` 里**没有任何一个调用 `rng(`** ⇒ 工具箱侧无种子依赖 |
| `tests\` 全部文件 | **101** | **1**（`toolbox_cases\optimization.json`） | 其余 100 个文件 `rng(`/`rand(` 均为 0 |
| `crates\**\*.rs` | — | **1**（`tl-commands\tests\adversarial.rs`） | 只有这一个 |
| `third_party\runmat\**\*.rs` | **3,273** | **29** | 已排除 `target\` |

**命中文件合计 = 29 + 1 + 1 + 0 = 31**；下面分类表必须逐条覆盖这 31 个，一条不许漏。
（集合级断言：分类表行数 == 31，见 §5。）

---

## 1. A 类清单：**空集（0 条）**

**没有任何一处用例断言「TL 当前 LCG 输出的具体数值」。**

敢说"空"的依据不是一个一个看运气，而是两条互补的机械扫描：

1. **高精度断言扫描**：对全部 31 个命中文件扫「`assert` + ≥6 位有效数字的字面量 / `1_234_567` 分隔形式 / `e-N` 科学计数」，命中 **22 处**，逐处看过后全部是：
   - **解析值/数学常数**：`-1.732_050_808` = −√3、`0.133_974_596` = (2−√3)/2、`0.814723686393179` 类；
   - **容差本身**：`1.0e-12`、`1.0e-6`、`5.0e-5`；
   - **解析解**：`lscov` 的 `-0.3972055888223553` / `5.191616766467066`（加权最小二乘闭式解，与随机无关）；
   - **分布函数值**：`binocdf/chi2cdf` 的 `0.864_373_487_963_083` / `0.135_626_512_036_917` / `0.300_014_164_121_372`（确定性 CDF，不吃随机流）。
2. **`rng(` 邻近断言扫描**：对每个 `rng(` 调用点向后 40 行内的浮点断言逐处核，全部落到「区间包含」「形状」「结构」「可复现性」这几类（见 §2）。

⇒ **无需改任何测试断言，也不需要用户为"改断言"批任何东西。**
（若将来有人要断言具体随机值，请先看 §7 的两条硬约束，否则断言的一定是错的东西。）

---

## 2. B 类（不受影响）：30 个文件，逐条给依据

`third_party\runmat\` 下：

| 文件 | rng 点数 | 断言性质（依据） |
|---|---|---|
| `runmat-runtime\...\array\creation\rand.rs` | 3 | `assert!((0.0..1.0).contains(&v))` 区间 ×2（:873/:1254） |
| `...\array\creation\randi.rs` | 7 | `(1.0..=6.0)` / `(1.0..=4.0)` 区间 ×3（:1253/:1790/:1821） |
| `...\array\creation\randn.rs` | 2 | 无浮点断言（形状/类别） |
| `...\array\creation\randperm.rs` | 3 | 唯一浮点断言不在 rng 上下文内；断言为排列性质 |
| `...\common\random.rs` | — | 实现文件；单测断言状态/快照往返，不锁数值 |
| `...\common\test_support.rs` | 1 | `floats_match(...)` 容差辅助函数自测（:456-463），与随机无关 |
| `...\stats\random\rng.rs` | 22 | 全部为「可复现 / 往返 / 类型 / 拒绝非法种子」类断言（:754-1017），**不锁数值** |
| `...\stats\random\distribution_random.rs` | 1 | `all(value >= 0.0)`（:1284） |
| `...\stats\random\exprnd.rs` | 3 | `v > 0.0` / `all(v > 0.0)`（:660/:676） |
| `...\stats\random\lhsdesign.rs` | 7 | `(scaled.fract() - 0.5).abs() < 1e-12` ×3（:678/:698/:721）= 分层结构性质，与具体值无关 |
| `...\stats\random\mvnrnd.rs` | 11 | 形状断言为主，无浮点近邻断言 |
| `...\stats\random\normrnd.rs` | 1 | 无浮点断言 |
| `...\stats\random\sampling.rs` | 19 | `assert_eq!(t[0], 1.0)`（:2934）是**上界=1 强制值**；`vec![10.0;4]`/`vec![1.0;12]`/`vec![42.0;3]`（:3378/:3386/:3461）是**常数数组抽样**，输入即输出 |
| `...\stats\random\stochastic_evolution.rs` | 2 | 无浮点断言（8 处 assert 全为结构/存在性） |
| `...\stats\random\trnd.rs` | 1 | 无 rng 邻近浮点断言 |
| `...\stats\random\unifrnd.rs` | 1 | `(2.0..5.0).contains(&v)`（:438） |
| `...\stats\ml\kmeans.rs` | 6 | 关键：`kmeans_clusters_numeric_matrix_with_outputs`（:1557）显式传 **`'Start',[0 10;0 10]`** ⇒ 起点固定、**不吃随机流**；断言 `0.1/9.9/0.05/10.0` 是数据中点 |
| `...\stats\ml\tsne.rs` | 6 | 无浮点断言（形状/尺寸） |
| `runmat-vm\tests\basics.rs` | 1 | `rng(123); a=rand; b=rand(2,3); c=randn; rand=7; d=rand;` 后断言 `0<a<1`（:148）、`6.0/1.0/7.0`（:149-151）＝**numel 与"rand 被赋值为 7"**，不是随机值 |
| `runmat-vm\tests\integer_random_and_waveform_generation_semantics.rs` | 4 | 断言 `rng` 拒绝域外种子（`RunMat:compatibility:RngWideSeedExtension`）与 `randi` 两次同种子**自一致**（`isequal(a,a2)`） |
| `runmat-vm\tests\integer_statistical_semantics.rs` | 2 | 断言 `isa/size` 与 `knnsearch` 的**整数结果 `[1;3]`**（离散最近邻，与随机无关） |
| `runmat-vm\tests\integer_builtin_compatibility_discretize_to_dlmwrite.rs` | 1 | `rng('default')` 仅为 `dividerand`；断言为 `numel` 合计与 `dot` |
| `runmat-vm\tests\integer_builtin_compatibility_ctranspose_to_cvpartition.rs` | 1 | `rng(1); datasample(...,'Replace',false)` 后断言元素属于源集合（结构） |
| `runmat-vm\tests\fusion_gpu.rs` | 6 | `rng(0); rand('single')` 后**GPU vs CPU 相互比**（`(a-b).abs() < 1e-9`）⇒ 同种子两侧同流，属相对断言 |
| `runmat-accelerate\tests\fusion_patterns.rs` | 3 | 同上，`rng(0)` + 单精度融合模式，断言为相对/结构 |
| `runmat-parser\tests\integration.rs` | 1 | `rng(seed)` 仅为让 `gpuArray(rand(...))` 可解析，断言在解析层 |
| `runmat-accelerate\src\simple_provider.rs` | — | 实现文件 |
| `runmat-accelerate\...\linalg\stats.rs` | — | 实现文件 |

`crates\` 下：

| 文件 | rng 点数 | 断言性质 |
|---|---|---|
| `tl-commands\tests\adversarial.rs` | 2 | 见 §3「边际风险 1」——**不是 A 类**，但也不是纯结构 |

合计数：**30 个 B + 1 个边际风险（也在 B 里但单列）= 31**。

---

## 3. 边际风险：3 处「换生成器后可能变、但理论上不该变」

这三处**不是 A 类**（没断言 LCG 值），但换生成器后会走不同随机路径，必须实跑复核：

1. **`crates\tl-commands\tests\adversarial.rs:242` `batch_optimizers_track_a_second_target`**
   `rng(11)` / `rng(12)` 后跑 ga / simulannealbnd / particleswarm / patternsearch，断言各自收敛到 `(3.0, -1.0)`，**容差 0.05**（:263-264）。
   ⇒ 目标函数有唯一最优且箱约束，理论上任何随机路径都应落进 0.05；**但 0.05 对随机迭代的末步是紧的**，换流后要实跑确认。
   注意：此文件顶部已登记该测试受 **K13**（`optim_batch` 目录级错绑）影响，历史上曾确定性 FAIL，复核时别把 K13 的红当成换生成器的红。
2. **`...\stats\ml\kmeans.rs`** 中未显式给 `'Start'` 的用例（若将来新增）会吃随机流。现存用例已显式给起点，安全。
3. **`tests\toolbox_cases\optimization.json`**：`particleswarm-boundary-4` 与 `simulannealbnd-abnormal-7` 都**写了 `rng(1)`**，但两组都是 **`"matlab": false` ⇒ 判 SKIP＝未核验**，所以换生成器**不会让它们变红**；
   **但它们的 `note` 里内嵌了旧实测值**（`x=1.0001473359653925 / fval=2.1707886698144191e-08`；以及 `rng(42)` 首个 rand TL `0.6800231656097514` vs MATLAB `0.37454011884736249`）。
   ⇒ **换完生成器后这些数字全部过期**，必须连同 note 一起更新，否则会变成"用旧值当证据"的过期证据。这是**文档义务，不是测试失败**。

---

## 4. C 类（真值断言但与随机抽取无关）

- `runmat-vm\tests\stats_ml.rs`（10 个 rng 点、125 处浮点断言）：
  `rng('default')` 出现在 `tsne/bootstrp/dividerand/lhsdesign/distribution_compatibility/mvnrnd/crossvalind` 等脚本里，**但被断言的数字是**：
  形状（`has_tensor_shape`）、`numel`、参数回显（`1e-8`/`1e-6`/`200.0`/`42.0`）、
  `binocdf/chi2cdf` 的解析 CDF 值、`lscov` 闭式解。
  ⇒ 换生成器后**这些断言结果不变**（随机抽取的那几个变量 `gr/br/wr/R/S/T/U` 从未被断言具体值）。
  标注为 **C0：真值断言但非随机依赖**。

---

## 5. 集合级断言（EXPECT_N / ACTUAL_N）

| 检查项 | EXPECT_N（脚本派生） | ACTUAL_N | 判定 |
|---|---|---|---|
| `toolbox` `.m` 文件总数 | 530 | 530 | ✓ |
| `toolbox` `.m` 含 `rng(` | 0 | 0 | ✓ |
| `tests\` 文件数 | 101 | 101 | ✓ |
| `tests\` 含 `rng(` | — | 1 | 已核 |
| `crates\` `.rs` 含 `rng(`/`rand(` | — | 1 | 已核 |
| `third_party\runmat` `.rs` 总数 | 3,273 | 3,273 | ✓ |
| `third_party\runmat` `.rs` 含 `rng(` | — | 29 | 已核 |
| **命中文件合计** | **31** | **31** | ✓ |
| **分类表覆盖**

 | **31** | **31** | ✓ |
| **A 类条数** | —— | **0** | 无需改断言 |
| 高精度断言命中处数 | — | 22 | 逐处核，全为解析值/容差 |

---

## 6. 未逐行核的部分（诚实标注）

1. 断言位置距 `rng(` **超过 40 行**、且不在同一测试函数内的，未逐行核。这类断言与种子无数据流关系（Rust 单测里种子是每个 `#[test]` 内局部的），但**未 100% 逐行确认**。
2. `.m` 用例（`tests\toolbox_cases\*.json` 内 33 个 json）只核了含 `rng(` 的那一个；其余不含 `rng(` 的用例按「无种子依赖」处理——若它们**依赖默认固定种子**（TL 目前默认种子固定），换生成器后默认流会变，**这类"没写 rng 但实际依赖默认流"的用例本普查未覆盖**，属已知盲区。
3. `dist\`、`bench\`、`demos\`、`repro\` 目录未纳入本轮普查。

---

## 7. 结论与交接

1. **A 类 = 0** ⇒ **换生成器不需要用户批任何断言改动**。这是本普查最重要的结论，也最容易出错，故给了两条机械扫描 + 集合级计数。
2. **B 类 30 / C0 类 1**，其中 3 处边际风险（§3）需换完后实跑复核：
   - `adversarial.rs::batch_optimizers_track_a_second_target`（容差 0.05，先排除 K13 干扰）；
   - `optimization.json` 两个 SKIP 用例的 `note` 内嵌旧值需更新（文档义务）；
   - kmeans 现状安全（显式 Start），新增用例须同样显式。
3. **已知盲区**：不写 `rng(` 但依赖默认固定种子的用例（§6.2）——这类换生成器后**会静默换流**，是本单唯一可能"没被发现就变了"的部分。若 Leader 认为需要，我可以再跑一轮"全库 `.m`/`.json` 里出现随机函数但无 `rng` 的清单"，成本约一轮扫描。
4. **`randn`/`randi` 未对齐，且换生成器后它们也会跟着变**——但**变完是否对齐 R2026a 仍未验证**（`randn` 走另一种耗字方式、与 `rand` 不同流；`randi` 另有拒绝采样）。换完 `rand` 不等于 `randn`/`randi` 自动对齐，**不得**据此宣布"随机数全对齐"。

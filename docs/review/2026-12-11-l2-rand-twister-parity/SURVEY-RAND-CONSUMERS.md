# RAND-TWISTER 影响面普查（只读取证 · A/B/C 三类断言分桶）

**对应单**：`TL-L2-RAND-TWISTER-PARITY` 的**硬前置**——「找出用 `rand`/`rng` 且带硬编码数值断言的全部位置，逐条分 A/B/C 三类，给 `EXPECT_N`/`ACTUAL_N`，A 类清单单列上交用户」。
**性质**：纯只读取证。**未跑 exe、未跑 MATLAB、未跑 cargo、未改任何 `.rs`/`.m`/`.json`、未认领任务**（该单仍需构建窗，本件只是前置审计）。
**时间基准**：`TZ=China Standard Time (+08:00)`。

---

## §0 结论摘要

| 分类 | 命中 | 含义 |
|---|---|---|
| **A 类**（断言了 TL 当前 LCG 的具体值 ⇒ 换生成器后必红，改断言需用户批准） | **0 处** | 本仓**没有**任何断言把 LCG 的具体输出写死；⇒ **不存在「改断言需批准」项**（这是本件最有价值的负结论） |
| **B 类**（只断言形状/范围/收敛点 ⇒ 按定义不受影响） | **1 处**：`crates\tl-commands\tests\adversarial.rs:241-266` | 断言 4 个随机优化器收敛到 `(3, -1)` ±0.05，不依赖具体随机值 |
| **C 类**（用 MATLAB 真值 ⇒ 换后由错变对，属收益） | **0 处**（在本次范围内） | 两个涉及随机流的对拍组（particleswarm / simulannealbnd）当前 `matlab:false` ⇒ 判 SKIP、不比对，故不构成 C |
| **消费方（实现内部用 rand/randn，无断言）** | **13 处 / 4 文件** | `imnoise` / `poissrnd` / `sprandn` / `sprandsym`；换流后输出数值全变，须重采真值 |
| **文档失效项（不是断言，但换流后会变成假陈述）** | **1 组**（`optimization.json` 的 2 条 `note`） | 见 §3.2 |

**三条要点**：
1. A 类 = 0 ⇒ 换生成器**不会**因为「测试写死了错值」而大面积翻红，红点风险集中在 §4 的**收敛容差**与 §3.2 的**文档过期**。
2. **B 类不等于安全**：`batch_optimizers` 断的是「收敛到目标点 ±0.05」，换流后轨迹变，容差是否仍命中**未验证**（需窗内实跑）——这类必须单列，不能写成「不受影响」。
3. 换流只对齐 `rand`；`randn` 另有耗字方式（未对齐）⇒ 13 个消费点里有 **7 处走 `randn`**，换后仍是「半对齐」态，不得写成「随机族已对齐」。

---

## §1 方法（可复核）

**搜索谓词**（三条，互不替代）：

| 用途 | 正则 |
|---|---|
| 找出随机源调用点 | `\brng\s*\(\|\brand\s*\(\|\brandn\s*\(\|\brandi\s*\(` |
| 找断言形态（`.m` 自检） | `assert\s*\(\|assertEqual\|assert_allclose` |

**目录范围**（严格按任务单规定的三处，不扩）：

| 范围 | glob |
|---|---|
| `crates\` | `*.rs` |
| `tests\toolbox_cases\` | `*.json` |
| `toolbox\` | `*.m` |

**阳性样本（证明「谓词有效、0 命中 ≠ 不存在」）**：
- 随机源谓词在本次范围内**命中 5 个文件**（§2–§4），例如 `adversarial.rs:247` 的 `rng(11);` 与 `toolbox\image\imnoise.m:75` 的 `rand(sz)` ⇒ 谓词工作正常。
- 断言谓词在 `toolbox\**.m` **命中 0**；但**同一谓词在 `crates\tl-commands\tests\adversarial.rs` 命中 93 处**（`assert(` / `close(`）⇒ 证明「0 命中」是**真阴性**，不是正则写坏。
  （口诀：0 命中 ≠ 不存在；此处已给阳性对照。）

---

## §2 `crates\**.rs` 命中表（ACTUAL_N=1）

| # | 位置 | 现状原文（节选） | 断言形态 | 类 |
|---|---|---|---|---|
| R1 | `crates\tl-commands\tests\adversarial.rs:241-266`，测试名 `batch_optimizers_track_a_second_target` | `:247`\|`"rng(11); \` … `:250`\|`rng(12); \` … `:253`\|`fprintf('%.4f %.4f %.4f %.4f %.4f %.4f %.4f %.4f\n', \` | `:263`\|`close(v[2 * idx], 3.0, 0.05, &format!("{label} x1"));`、`:264`\|`close(v[2 * idx + 1], -1.0, 0.05, &format!("{label} x2"));` | **B** |

**判 B 的理由**：断言的是「优化器收敛到目标点 `(3, -1)`，容差 0.05」，**不是**「`rand` 的第 k 个值等于某个数」。故按 A/B/C 定义属 B 类。

**残余风险（必须随 B 类一起读，不得略）**：四个优化器 `ga` / `simulannealbnd` / `particleswarm` / `patternsearch` × 2 个分量共 8 个断言，容差 0.05；换生成器后**轨迹改变**，8 个断言是否仍全部命中**未验证**（本件未跑 cargo、未跑 exe）。⇒ 分类为 B（断言对象不依赖具体值），但**不能据此断言「换流后必绿」**。

---

## §3 `tests\toolbox_cases\**.json`（ACTUAL_N=1 / 文件）

### 3.1 命中与分类

| # | 位置 | 内容 | 是否产生断言 | 类 |
|---|---|---|---|---|
| J1 | `tests\toolbox_cases\optimization.json:141-156`（`particleswarm` 组） | `:142`\|`"matlab": false,`；`:152`\|`"rng(1); fun=@(x) (x-1)^2; [x,fval]=particleswarm(fun,1);"` 等 5 条用例 | **否**（`matlab:false` ⇒ 判 SKIP，不做数值比对） | 不产生红点 |
| J2 | `tests\toolbox_cases\optimization.json:183-201`（`simulannealbnd` 组） | `:184`\|`"matlab": false,`；`:199`\|`"rng(1); fun=@(x) sum(x.^2); [x,fval]=simulannealbnd(fun,[]);"` 等 5 条用例 | **否**（同上） | 不产生红点 |

⇒ 换生成器**不会**让这两组翻红（它们本来就不比对）。**但也不构成 C 类收益**——因为它们没在用 MATLAB 真值做判据。

### 3.2 文档失效项（换流后必成假陈述，须随实现一并更新）

`optimization.json:145`（particleswarm 组的 `note`）原文含：

- `两侧 rand 流不同（rng(42) 后首个 rand：TensorLab 0.6800231656097514 / MATLAB 0.37454011884736249）`

`optimization.json:187`（simulannealbnd 组的 `note`）原文含：

- `加 rng(1) 后同一错变成 (0 vs 3)（维度数随随机流变）`

**为什么算失效项**：
1. 前者一旦换流对齐，`TensorLab 0.6800231656097514` 与「两侧 rand 流不同」同时变成**假陈述**；
2. 后者把「维度数随随机流变」的观测钉在换流前的 LCG 上，换流后该观测不可复现。

⇒ 这两条**不是断言**（不会让门变红），但按「文档不得留假陈述」必须改。**处理建议**：实现落地同批改 note，写法保留原观测并加「（换流前 LCG 观测，2026-12-11；换流后 `rng(42)` 首个 rand 已对齐，见 …）」——保留原句 + 紧跟订正，不改写历史。

---

## §4 `toolbox\**.m`（ACTUAL_N=4 文件 / 13 个消费点，断言 0）

| # | 文件:行 | 原文 | 方式 | 备注 |
|---|---|---|---|---|
| M1 | `toolbox\image\imnoise.m:75` | `J = Icalc + Icalc .* (sqrt(3 * v) * (2 * rand(sz) - 1));` | `rand` | speckle 分支 |
| M2 | `toolbox\image\imnoise.m:91` | `J = Icalc + sqrt(a) .* randn(sz);` | **`randn`** | localvar 分支（换流后仍不对齐） |
| M3 | `toolbox\image\imnoise.m:93` | `J = Icalc + a + sqrt(b) * randn(sz);` | **`randn`** | gaussian 分支（同上） |
| M4 | `toolbox\image\imnoise.m:110` | `r = rand();` | `rand` | salt & pepper 分支 |
| M5 | `toolbox\stats_extra\poissrnd.m:95` | `r = round(lam + sqrt(lam) * randn(sz));` | **`randn`** | `lam >= LAM_SWITCH` 快路 |
| M6 | `toolbox\stats_extra\poissrnd.m:113` | `u = rand(n, 1);` | `rand` | 拒绝采样主路 |
| M7 | `toolbox\stats_extra\poissrnd.m:132` | `out = round(lam + sqrt(lam) .* randn(n, 1));` | **`randn`** | 逐元素快路 |
| M8 | `toolbox\stats_extra\poissrnd.m:143` | `out(k) = round(lk + sqrt(lk) * randn());` | **`randn`** | 逐元素慢路 |
| M9 | `toolbox\stats_extra\poissrnd.m:157` | `u = rand();` | `rand` | 逐元素拒绝采样 |
| M10 | `toolbox\ml_sparfun_sprandn\sprandn.m:28` | `if d == 1 \|\| rand() < d` | `rand` | 稀疏结构 |
| M11 | `toolbox\ml_sparfun_sprandn\sprandn.m:29` | `A(i, j) = randn();` | **`randn`** | 元素值 |
| M12 | `toolbox\ml_sparfun_sprandsym\sprandsym.m:25` | `if d == 1 \|\| rand() < d` | `rand` | 对称结构 |
| M13 | `toolbox\ml_sparfun_sprandsym\sprandsym.m:26` | `A(i, j) = randn();` | **`randn`** | 元素值 |

**统计**：`rand` 6 处（M1/M4/M6/M9/M10/M12）；`randn` 7 处（M2/M3/M5/M7/M8/M11/M13）。
**断言**：`assert(` / `assertEqual` / `assert_allclose` 在 `toolbox\**.m` 命中 **0**（阳性对照见 §1）⇒ 这 13 处全是**消费方实现**，不是自检断言。

**换流后的直接后果**：这 4 个函数的输出数值全变（`imnoise` 四个分支、`poissrnd` 两条路、`sprandn`/`sprandsym` 全文）。任何以固定种子记录过它们输出的历史证据/用例，都需重采。

---

## §5 分桶计数与断言（`EXPECT_N` / `ACTUAL_N`）

| 桶 | 期望 | 实测 | 判 |
|---|---|---|---|
| `crates\**.rs` 含随机源调用 | `EXPECT_N=1` | `ACTUAL_N=1`（`adversarial.rs`） | 同 |
| `tests\toolbox_cases\**.json` 含随机源 | `EXPECT_N=1` | `ACTUAL_N=1`（`optimization.json`） | 同 |
| `toolbox\**.m` 含随机源 | `EXPECT_N=4` | `ACTUAL_N=4` | 同 |
| `toolbox\**.m` 含断言 | `EXPECT_N=0` | `ACTUAL_N=0`（阳性对照 93 处，见 §1） | 同 |
| **A 类（LCG 具体值断言）** | `EXPECT_N=0` | `ACTUAL_N=0` | **同 ⇒ 无「改断言需用户批准」项** |
| B 类 | — | `ACTUAL_N=1` | — |
| C 类 | — | `ACTUAL_N=0` | — |

---

## §6 未验证 / 未覆盖（fail-closed，不得读成已对齐）

| # | 项 | 后果 |
|---|---|---|
| U1 | **未跑任何构建/运行**：`batch_optimizers` 的 8 个 0.05 容差断言换流后是否仍命中 | B 类「不受影响」只到「断言对象不依赖具体值」这一层；**收敛是否仍达标未知** |
| U2 | 未普查 `third_party\runmat\**` 自带单测 | 若 RunMat 侧 `#[test]` 断言了 LCG 具体值，换流后会在第三方树里翻红；本件范围外，**未核查**（`rng.rs:761/840/954` 三处自陈单测已由任务单点名「单列、现在不改」） |
| U3 | 未普查 `demos\` / `bench\` / `repro\` / `apps\` | 若 demo 脚本断言随机数具体值，同样会翻红；**未核查** |
| U4 | `randn` / `randi` 的耗字方式未对齐 | 13 个消费点中 7 处走 `randn` ⇒ 换流后 `imnoise`/`poissrnd`/`sprandn`/`sprandsym` 仍是**半对齐**；`randi` 另有拒绝采样，未评估 |
| U5 | 未评估 `toolbox_compare` 语料是否已有针对这 4 个函数的冻结期待值 | 只核了 `tests\toolbox_cases\*.json` 一层；若 runner 另有冻结基线，需另查 |

---

## §7 一句话交接口径

> 换生成器的红点风险**不是**「测试写死了 LCG 值」（A 类 = 0），而是两条：①`batch_optimizers` 的 0.05 收敛容差是否仍命中（未验证）；②`optimization.json` 两条 `note` 会变成假陈述（必须随实现同批改）。消费方 13 处输出全变，7 处走 `randn` 故仍是半对齐。

---

## §8 落盘三元组

- 路径：`F:\软件开发\TensorLab\docs\review\2026-12-11-l2-rand-twister-parity\SURVEY-RAND-CONSUMERS.md`（**新建**）
- bytes / LF / CR / sha256 / mtime：见交付消息（写入后实测，本件不自报未测值）
- 时间基准：`TZ=China Standard Time (+08:00)`

# 隐式随机依赖清单 + 两臂对拍方案（LCG 臂 vs MT19937 臂）

> 任务：`TL-L2-RAND-TWISTER-PARITY` 的前置普查（用户 2026-12-21 指派）。
> 口径：**只做分析**。本轮**不改引擎、不改断言、不改用例、不改 runner**；本文件是决策输入，不是放行单。
> 扫描时间 2026-12-21；树内 `third_party/runmat` 基线见 `PATCHES.md` §1。
> 配套：`MT19937-PATCH-PLAN.md`（根因 + 引擎 patch 草案 DRAFT）、`docs/gaps.md:932`（K57/K80 关联）。

## 0. 一页结论

| 问题 | 答案 |
|---|---|
| 仓库里吃默认随机流的**产品代码**有多少 | `toolbox/` 415 个 `.m` 中 **7 个**，**0 个**显式调用 `rng` |
| 用例层有多少条 case 行与随机流相关 | 32 个 case 文件 / 3248 条 case 行中 **51 条**（直接调随机函数 27 条 + 间接调随机实现 24 条） |
| 其中**逐值绑定**随机输出的断言（换流必红） | **0 条**（`P0 = 0`）——现有断言全部是形状/对称/nnz/「不报错」；**但**有 1 条容差型收敛断言**可能**翻红（`adversarial.rs` 的 `tol=0.05`，列为 P1） |
| 会变值但门禁只锁形状或收敛 | **15 处**（sprandn 7 + sprandsym 7 + Rust 测试 1） |
| 会变值且完全无门禁（SKIP / 只验不报错 / 仅打印） | **31 处**：imnoise **5** 行（另有 8 行是「值不变/不消耗/报错」的对照组）+ ga/pswarm/sa 24 行 + demo 2 处；另有 `poissrnd` 1 个产品函数**零用例** |
| 必须 MATLAB 重采参照 | **2 类**：① `optimization.json` 两条 note 内嵌的旧 TL 数字；② 若要把 imnoise/poissrnd/三优化器从 `matlab:false` 提升为 `true`（**改尺子，须用户批**） |
| 最需要防的坑 | **会话级联**：runner 是「一个函数一进程」，函数内首条随机用例的消耗字数一变，其后所有用例的流位都平移 ⇒ 归因必须逐例隔离（§5.2） |

## 1. 扫描口径（可复算）

```
# 1) 消费者（含裸 rand / randn，不限有括号调用）
grep -rnE "\b(rand|randn|randi|randperm|randsample|randg|unifrnd|normrnd|exprnd|gamrnd|binornd|poissrnd|trnd|chi2rnd|frnd|unidrnd|mnrnd|wblrnd|lognrnd|raylrnd|evrnd|nbinrnd|geornd|hygernd|mvnrnd|wishrnd|datasample|bootstrp|dividerand|crossvalind|lhsdesign|tsne|kmeans|sprandn|sprandsym|imnoise)\b" --include=*.m toolbox
# 2) 显式种子
grep -rn "\brng\s*(" --include=*.m --include=*.rs toolbox tests crates apps demos
# 3) 用例层（schema：{category, functions:[{name,setup,compare,matlab,tol,normal/boundary/abnormal}]}）
python3 - <<'PY'
import json, glob, re
rand = re.compile(r"\b(rand|randn|randi|randperm|randsample|unifrnd|normrnd|exprnd|gamrnd|binornd|poissrnd|sprandn|sprandsym|imnoise)\s*\(")
rng  = re.compile(r"\brng\s*\(")
tot = hit = 0
for f in sorted(glob.glob('tests/toolbox_cases/*.json')):
    d = json.load(open(f))
    for fn in d.get('functions', []):
        for bucket in ('normal', 'boundary', 'abnormal'):
            for code in fn.get(bucket, []) or []:
                tot += 1
                if rand.search(code):
                    hit += 1
                    print(d['category'], fn['name'], bucket, 'rng=', bool(rng.search(code)),
                          'matlab=', fn.get('matlab'), 'compare=', fn.get('compare'), '|', code[:60])
print('total case lines =', tot, 'random-touching =', hit)
PY
```

范围：`toolbox/`、`tests/toolbox_cases/`、`crates/`、`apps/`；**另列** `demos/`、`bench/`（被 `crates/tl-commands` 的 demo 验收测试间接覆盖）与引擎层 `third_party/runmat`（同源但不在本次指派范围）。

## 2. 消费者清单

### 2.1 `toolbox/`：7 个文件吃默认流，**0 个显式 `rng`**

| # | 文件 | 随机点位（行） | 抽样形态 | 显式种子 | 门禁用例 |
|---|---|---|---|---|---|
| T1 | `toolbox/image/imnoise.m` | 75 `rand(sz)`、91 `randn(sz)`、93 `randn(sz)`、110 `rand()` | **逐像素双重循环**（salt & pepper）：消耗 = `numel(I)` 次 | 无 | `image.json` imnoise 13 行，`compare=[]`、`matlab:false` |
| T2 | `toolbox/ml_sparfun_sprandn/sprandn.m` | 28 `rand()<d`、29 `randn()` | **条件抽样**：先掩码后取值，`randn` 次数随掩码变 | 无 | `sparfun.json` 7 行，`compare=['y']`（只 size/nnz） |
| T3 | `toolbox/ml_sparfun_sprandsym/sprandsym.m` | 25 `rand()<d`、26 `randn()` | 同上 | 无 | `sparfun.json` 7 行（只 size/nnz/对称性） |
| T4 | `toolbox/stats_extra/poissrnd.m` | 95 `randn(sz)`、113 `rand(n,1)`、132 `randn`、143 `randn()`、157 `rand()` | 双分支（大 λ 正态近似 / Knuth 循环） | 无 | **无任何 case** |
| T5 | `toolbox/optim_batch/ga.m` | 47、93、94、99、100、108、110（`rand`）、111（`randn`） | 初始化 + 锦标赛 + 交叉 + 变异 | 无 | `optimization.json` 8 行，`matlab:false`；另有 Rust 测试 `adversarial.rs:242` |
| T6 | `toolbox/optim_batch/particleswarm.m` | 40 `rand`、41 `randn`、56、57 `rand` | 初始化 + 速度更新 | 无 | 8 行 `matlab:false`；`adversarial.rs`（`rng(12)` 段） |
| T7 | `toolbox/optim_batch/simulannealbnd.m` | 41 `randn`、51 `rand` | Metropolis 接受 | 无 | 8 行 `matlab:false`；`adversarial.rs`（`rng(11)` 段） |
| — | `toolbox/optim_batch/patternsearch.m` | **0 处** | 纯确定性模式搜索 | 无 | 8 行 `matlab:false`（与随机流无关） |

其余 408 个 `.m` 不含随机调用。

### 2.2 `tests/toolbox_cases/`：3248 条 case 行，51 条与流相关

| 分类/函数 | 行数 | 直接/间接 | `matlab` | `compare` | 断言性质 | 变值? |
|---|---|---|---|---|---|---|
| `image` / `imnoise` | 13（normal 5 / boundary 4 / abnormal 4） | 直接 | **false** | `[]` | 仅「可运行不报错」 | **5 行变值**（normal[0..2]、boundary[1..2]）；2 行消耗流但值不变（boundary[0] `d=0`、boundary[3] `v=0`）；1 行空输入抽样 0 次（abnormal[1]）；**5 行前置校验即报错**（normal[3..4] `'poisson'` 本仓未实现、abnormal[0]/[2]/[3]） |
| `sparfun` / `sprandn` | 7 | 直接 | **true** | `['y']` = `size`/`nnz` | 形状 | 值变、**比较量不变** |
| `sparfun` / `sprandsym` | 7 | 直接 | **true** | `['y']` = `size` / `nnz(D)` / `max|D|` | 形状 + 对称性 | 值变、比较量不变 |
| `optimization` / `ga` | 8 | 间接（`ga.m`） | **false** | `['x','fval']` | 无数值门禁（SKIP） | 是 |
| `optimization` / `particleswarm` | 8（含 `rng(1)` 1 条） | 间接 | **false** | `['x','fval']` | 无数值门禁（SKIP） | 是 |
| `optimization` / `simulannealbnd` | 8（含 `rng(1)` 1 条） | 间接 | **false** | `['x','fval']` | 无数值门禁（SKIP） | 是 |
| `optimization` / `patternsearch` | 8 | **无** | false | `['x','fval']` | 无关 | 否 |
| 其余 31 个函数条目 / 3197 行 | 3197 | 无 | — | — | — | **否** |

`matlab:false` 的判定见 `tests/toolbox_compare.mjs:753`（`noMatlab || !c.matlab ⇒ SKIP`）与 `:741-743`（无对照时报错也不判 FAIL）⇒ **SKIP ≠ 通过**，这些行既不会因换流翻红，也抓不到回归。

### 2.3 `crates/`：只有 1 处门禁测试吃随机路径

| 位置 | 内容 | 断言 | 等级 |
|---|---|---|---|
| `crates/tl-commands/tests/adversarial.rs:242-265` | `rng(11)` → `ga`、`simulannealbnd`；`rng(12)` → `particleswarm`；`patternsearch` 同段但确定性 | `close(x, 3.0, 0.05)` / `close(x, -1.0, 0.05)`，**锁落点**而非只锁 fval | **P1** |
| `crates/tl-commands/src/lib.rs:468-539` | `run_all_demos()` 跑 10 个 demo（含 `fft_demo` 的 `randn`、`optim_demo` 的 `rng(5/6/7)`） | 零错误 + 含 `demo OK` + 图窗载荷 | P2（值不参与判定） |
| `crates/tl-parser/src/lib.rs:83-84` | `"rand"`/`"randn"` 关键字表 | 不执行 | P3 |

### 2.4 `apps/`：2 处，值不变

| 位置 | 代码 | 说明 | 等级 |
|---|---|---|---|
| `apps/tl-cli/src/main.rs:307` | `n = 5000 + (rand() > 2); ...` | `rand ∈ [0,1)` ⇒ 条件恒假 ⇒ `n≡5000`；只是**消耗 1 次抽样**防止常量折叠 | P3（值不变） |
| `apps/tl-cli/src/main.rs:311` | `m = 50 + (rand() > 2); ...` | 同上 | P3 |

### 2.5 范围外但同源（`demos/`、`bench/`、引擎）

| 位置 | 形态 | 影响 |
|---|---|---|
| `demos/fft_demo.m:5` | `noisy = signal + 0.2*randn(...)`（隐式默认流） | 打印的 `peak_val` 会变；验收只看零错误 + `demo OK`（`tl-commands/src/lib.rs:479-486`）⇒ P2 |
| `demos/optim_demo.m:22,26,30` | `rng(5)`/`rng(6)`/`rng(7)` 后跑 ga/sa/pswarm | 打印 x 会变；同上 P2 |
| `bench/matlab_bench.m` | 性能基准，含随机矩阵 | 仅计时，无值断言 |
| `third_party/runmat/runmat-runtime/src/builtins/**` | `rand`/`randn`/`randi`/`randperm`/`exprnd`/`normrnd`/`gamrnd`/`binornd`/`kmeans`/`crossvalind`/`lhsdesign`/`datasample`/`bootstrp`/`sprand` 等全部经 `random::generate_uniform` / `next_normal_pair` | 引擎层「全部消费者」随流变；本轮不逐个展开（不在指派目录），但两臂对拍的第 3 层必须覆盖它们 |

## 3. 逐行判定：会变值 vs 对照组（必须不变）

**会变值白名单**（两臂 diff 只允许这些行不同）：

| id 规则（文件:函数:bucket[index]） | 期望 |
|---|---|
| `image:imnoise:normal[0]` gaussian(0,0.01) | 变值 |
| `image:imnoise:normal[1]` salt & pepper(0.05) | 变值 |
| `image:imnoise:normal[2]` speckle(0.1) | 变值 |
| `image:imnoise:boundary[1]` salt & pepper(1) | 变值（逐像素阈值判 `r<0.5`/`r>0.5`） |
| `image:imnoise:boundary[2]` gaussian() 默认方差 | 变值 |
| `sparfun:sprandn:normal[0..2]` | 值变（比较量 `size` 不变） |
| `sparfun:sprandn:boundary[1]` `d=1` | 值变（比较量 `size` 不变） |
| `sparfun:sprandsym:normal[0..2]`、`boundary[1]` | 值变（比较量不变） |
| `optimization:ga:*`、`particleswarm:*`、`simulannealbnd:*` 共 24 行 | `x/fval` 变（无门禁） |
| `demos:fft_demo`、`demos:optim_demo`（打印值） | 变（无门禁） |

**对照组：必须逐字不变**（若变了 = 归因错误或存在未识别依赖，**立即停手**）：

| id | 为什么必须不变 |
|---|---|
| `image:imnoise:normal[3..4]`（`'poisson'`）、`abnormal[0]`（`'bad'`）、`abnormal[2]`（`poisson`,1）、`abnormal[3]`（SP,-0.1） | `imnoise.m:33-43` 的类型白名单**不含 `poisson`**，四条都在抽样前报 `unknownNoiseType`/校验错 |
| `image:imnoise:abnormal[1]`（`imnoise([],'gaussian')`） | 空输入 ⇒ `randn(0×0)` 抽样 0 次，输出 `[]`，与流无关 |
| `image:imnoise:boundary[0]` salt & pepper(0) | `d=0` ⇒ 两条件恒假，输出 = 输入 |
| `image:imnoise:boundary[3]` speckle(0) | 乘子 `sqrt(3*0)=0` ⇒ 噪声恒 0 |
| `sparfun:sprandn:boundary[0]`（`d=0`，`nnz=0`）、`abnormal[0..1]`、`sprandsym:boundary[0]`、`abnormal[0..1]` | 断言量分别是 `nnz=0` / 报错 / 对称性，与流无关 |
| `optimization:patternsearch:*`（8 行） | 实现无随机调用 |
| 其余 **3197** 条 case 行 | 不触随机路径 |

> 依据：`imnoise.m:29-42` 白名单不含 `poisson`；`sprandn.m:28` `d==1 || rand()<d`；case 定义见 `tests/toolbox_cases/{image,sparfun,optimization}.json`。

## 4. 会变值汇总 / 必须 MATLAB 重采的项目

| # | 项目 | 现状 | 换流后 | 处置 |
|---|---|---|---|---|
| R1 | `optimization.json:145` `particleswarm-boundary-4` 的 note 内嵌 `1.0001473359653925` / `2.1707886698144191e-08` | 旧 LCG 实测 | 失效 | **必须重跑并更新 note**，或显式标注「换流前实测（R12 前）」；`matlab:false` ⇒ 不涉门禁 |
| R2 | `optimization.json:187` `simulannealbnd-abnormal-7` note | 同上 | 判定与流无关（K57），但 note 里的 TL 侧描述需复核 | 文本义务 |
| R3 | `docs/gaps.md:157`（K57 行）记录的「`rng(42)` 首值 TL `0.6800231656097514`」 | 已过时 | 换流后应变成 MATLAB 的 `0.37454011884736249` | 全仓 grep 该数字并更新（`docs/gaps.md:157`、`tests/toolbox_cases/optimization.json:145`） |
| R4 | `image.json` imnoise 的 `compare=[]` + `matlab:false` | 只验不报错 | 数值全变但门禁无感 | **不建议顺手转 true**：转 true = 改尺子，须用户批；且 `imnoise` 的 poisson 分支在本仓不存在（`docs/gaps.md:932` 的 int16 依赖仍未解） |
| R5 | `toolbox/stats_extra/poissrnd.m` | 无 case | 值变 | 若新增用例须**先**在 R2026a 采样 |
| R6 | `adversarial.rs` 的 `tol=0.05` | 绿/红未知 | 可能翻红 | **不得放宽容差**；先单跑，翻红先排 K13（目录级错绑），再按 A/B 方案报用户（见 §5.6 C5） |
| R7 | 4×624 状态锚与 `rand` 首值锚（`tests/fixtures/rand_r2026a/`） | 已由 R2026a 采 | **无需重采**（引擎无关） | 直接复用；换流后 canary 的 `#[ignore]` 应转常开 |

## 5. 两臂对拍方案

### 5.1 两臂定义与指纹

| 臂 | 定义 | 构建 |
|---|---|---|
| **A 臂（LCG）** | 当前 `HEAD`（`RngAlgorithm::RunMatLcg`） | `cargo build -p tl-cli --release` |
| **B 臂（MT19937）** | 同一 `HEAD` + 引擎 patch（`MT19937-PATCH-PLAN.md` §2/§3），**唯一差异是随机引擎** | 同上 |

两臂都必须记录并写进报告：`sha256(target/release/tl-cli)`、`mtime`、`git rev-parse HEAD`、`git status --porcelain`（B 臂额外记 patch sha256）、`cargo metadata` 中的 `runmat-runtime` 版本。

**硬约束**：A/B 两臂的**用例集、runner、环境变量、工作目录、locale**必须完全相同；`RUNMAT_RNG_SHUFFLE_SEED` 必须 unset；路径用纯 ASCII（规避坑 89 的 CJK 路径问题）。

### 5.2 隔离口径（本方案的关键）

现状：`tests/toolbox_compare.mjs:536` 是**一个函数一个进程**（该函数所有 case 共享一个会话）。因此 `sprandn` 的首条随机 case 一旦改变抽样次数，后续 case 的流位整体平移 ⇒ 会把「本不该变的行」也变掉，污染归因。

**对拍必须逐例独立进程**（等价于 runner 在超时后用的 `single/<id>.m` 路径，`:558-560`）：
- 每个 case 生成一个独立 `.m`（含 `setup`），一次 `tl-cli run` 只跑它；
- 这样两臂的每个 case 都从 `GlobalRng::new()` 的同一初始状态出发，差异只能来自引擎；
- **禁止**用「整函数批量会话」的输出做归因（只可用于事后确认级联效应）。

### 5.3 三层执行矩阵

| 层 | 对象 | 方法 | 通过口径 |
|---|---|---|---|
| **L1 用例层** | 3248 条 case 行（逐例独立进程） | 每例打印 `id + 维度 + 逐元素 %.17g`；A/B 各跑 2 遍 | 见 §5.5 白名单规则 |
| **L2 测试层** | `adversarial.rs::batch_optimizers_track_a_second_target`、`demo_reports_have_expected_shape`、以及全量 `cargo test` | 两臂各跑 | 全绿；随机测试连续 3 次绿 |
| **L3 分布层** | `rand/randn/randi/randperm/exprnd/normrnd/gamrnd/binornd/poissrnd`，`rng(s)`，s ∈ {0,1,42,20261211} | 专项脚本，输出 24 个锚 + `rng` 状态 625 字 | `rand` 与 `rand(1,n)` 必须与 MATLAB 位级一致；其余分布只要求「不 panic + 落在支撑集 + A/B 可复现」 |

L3 的 `rand` 锚直接用 `tests/fixtures/rand_r2026a/`（4 seed × 624 字 + 20 个 double），不再新采。

### 5.4 归一化与 diff 规则

1. 只比**解析后的数值**（维度 + 值），不比原始 stdout（去掉计时、路径、handle、警告顺序）。
2. 浮点一律 `%.17g`；`NaN/Inf` 用字面量比较（`NaN==NaN` 视为相等）。
3. 报错行只比 `identifier`（不比消息全文的行号/路径）。
4. 先做**臂内自比**（A vs A′、B vs B′）：必须 0 差异，否则说明用例本身非确定（先修测量，不进入 A/B 比较）。
5. 再做**跨臂比**（A vs B）：产出 `changed / unchanged / flipped(OK↔ERR)` 三类。

### 5.5 判定规则（机械可核）

设 `D_obs` = 跨臂发生变化（值或维度或报错）的 case id 集合，`D_allow` = §3 白名单，`D_ctrl` = §3 对照组：

- **C1** `D_obs ⊆ D_allow`（0 例外）；
- **C2** `D_obs ∩ D_ctrl = ∅`（对照组必须逐字不变）；
- **C3** 不存在 `OK↔ERR` 翻转（除 B 臂引擎自身错误）；
- **C4** `sparfun:sprandn|sprandsym` 的 `y`（size/nnz/对称性）在两臂**完全相同**——值可变、比较量不可变；
- **C5** L2 全绿，且 `adversarial` 连跑 3 次绿；
- **C6** L3：`rand` 4 seed × 624 字 + 20 个 double 位级一致，`rng` 状态 625 字 round-trip（MATLAB→TL→MATLAB）一致。

任一条不满足 ⇒ **停手，不切默认流**，把差异原文报 Leader（不得靠放宽容差/改断言过关）。

### 5.6 默认流切换判据（全部满足才可切）

1. C1–C6 全绿；
2. §4 的 R1/R2/R3 文本义务完成（旧数字要么删除，要么标注「R12 前」）；
3. `docs/gaps.md` / `docs/kernel-notes.md` / `PATCHES.md` 三处登记完成（K 号/坑号由 platform-eng 定号）；
4. 回滚开关存在且**只用于过渡**：默认常数一行可回退到 LCG；过渡期后删除，不留永久 feature flag；
5. GPU 侧状态同步的诚实声明：`sync_provider_state(u64)` 与 MT 不同流时必须在文档与测试输出中显式标注「GPU 抽样 ≠ CPU MT」，不得静默；
6. `rand('state',s)` 遗留路径单独验证（`random.rs:174-196` 的 token 机制在换引擎后是否仍能往返）；
7. 用户对「换默认流 = 改尺子」这件事明确批准（K51 四步顺序：先修实现 → 再对契约 → 再改标志 → 再重采参照）。

## 6. 风险与已知坑（写进对拍手册，避免二次踩）

| # | 坑 | 后果 | 对策 |
|---|---|---|---|
| G1 | **会话级联**（一函数一进程） | 首个随机 case 改变抽样次数后，同函数后续 case 全部平移 | 逐例独立进程（§5.2） |
| G2 | **条件抽样**（`sprandn` 先掩码后取值） | 两臂 `randn` 调用**次数**不同 ⇒ 流位差不可用「固定偏移」估计 | 不做偏移换算，只做逐例独立比对 |
| G3 | **MATLAB 侧是批量会话**（`:601` `matlab_cases_<label>.m`） | 与 TL 的逐例口径不一致，数值不可直接对齐 | 若要和 MATLAB 比，必须在每例前插 `rng(<固定 seed>)`，并在报告里写明 |
| G4 | **SKIP 被误读为通过** | `matlab:false` 的 24 + 13 行永久不进判定 | 报告中「SKIP 数」单列，禁止计入 PASS |
| G5 | **`rand() > 2` 式用法**（apps bench） | 看似随机实际恒定，容易被误判为「随机依赖」 | 列入对照组 P3，diff 必须不变 |
| G6 | **`imnoise` 未实现 poisson** | `matlab:false` + 报错被豁免掩盖了功能缺口 | 与 K80 / `gaps.md:932` 单独立项，不混入换流验收 |
| G7 | **GPU provider 只吃 u64** | 换引擎后 GPU 与 CPU 不同流 | 文档显式声明 + L3 只验 CPU |

## 7. 本轮未做（明确边界）

- 未改任何 `.m` / `.rs` / `.json` / runner；
- 未采任何新 MATLAB 数据（沙箱无 MATLAB）；
- 未给出 `D_obs` 实测集合（需 A/B 两臂二进制，沙箱缺 `cc`，见 `MT19937-PATCH-PLAN.md` §5）；
- 未定 K 号/坑号（归 platform-eng）。

# `TL-CASES-SEED-AND-MOVE`：`freqs` 用例移位 + 2 条随机用例固定种子

- 日期：2026-12-07（14:2x–14:5x）
- 执行：toolbox-lead
- 批准来源：用户 2026-12-07 13:16 四张单之 `TL-CASES-SEED-AND-MOVE`
- 边界（Leader 2026-12-07 13:52 复述）：**用例侧可做；若要改 runner 的随机源注入＝改度量代码，须先报**。本次**未动 runner 一行**，也未改任何 `tol` / `compare` / `matlab` 标志。
- 冻结登记：`docs/testing/artifact-freeze.md` **§6.7**
- 承载二进制：`target/artifacts/tensorlab-k44-e274fd2d-20261207-112909.exe`（SHA-256 `E274FD2D280F46E29DA3DE479EA747945B21A3DD56C3CC4B919DB8391EF54C12`，181,098,496 B；P8 K2 + P9 K44 + P7 + L8 同树）

---

## 0. 结论

1. **`freqs` 移位完成并已验证**：`h=freqs(b,[1 0 0],w);` 从 `abnormal` 整条移入 `boundary` 末位（id `freqs-abnormal-6` → `freqs-boundary-6`）。移位后 `freqs` **7/7 PASS**，该条实测 `max_abs=2.848e-14`、`max_rel=1.422e-16`（tol `1e-10`）。`abnormal` 只剩 `h=freqs(b,a,-1);`（id `freqs-abnormal-7` 未变），双侧报错，PASS 属设计。
2. **种子固定完成**：两条目标用例在用例内显式 `rng(1)`；**同一形态连跑 3 次逐位相同**。同时查清并写进 `note`：**TensorLab 的 `rand` 本来就是确定性的**（默认固定种子），加种子是"钉死随机流、不依赖默认种子"，**不是修不稳定**。
3. **`matlab:false` 未动**（改它属改判定口径，须用户批）。⚠ 但本次查实：**`matlab:false` 的理由不是"MATLAB 没有对应实现"**——本机 MATLAB R2026a 装有 Global Optimization Toolbox 26.1（§5.2）。
4. 本轮子集实跑**同时暴露 1 条与本变更无关的 FAIL**：`simulannealbnd-boundary-4`（`simulannealbnd(fun,0)`）。该 FAIL **随上下文变化**，已给出最小复现矩阵与代码点位假设（§5.1），**未在本单修复**。
5. 三跑（三次独立进程）判定计数完全一致：`11 passed / 1 failed / 0 timeout / 0 crash / 0 warn / 0 known / 11 skipped`。

---

## 1. 变更清单

| 文件 | 旧 | 新 | 性质 |
|---|---|---|---|
| `tests/toolbox_cases/signal.json` | 11,104 B，SHA `69270BE46267B9296557844872CDFAED7E9F2E989F9D7D54DAEEFFEEB2954C31` | **12,068 B**，SHA `C6CE042ADAE3AA2EB0EB41E1B325A7CAC158F8EB41138D0B6EF96682D91342F9` | `freqs` 移位 + 1 条 `note` |
| `tests/toolbox_cases/optimization.json` | 7,614 B，SHA `E5F98B1695EEC711940DE88D4F8C51CEBD4618701A4AAD83223FAC28B0E03FB2` | **9,627 B**，SHA `1AA63E252476171F518F9B615088129562EB064E50639BCAD545A614A8FEB364` | 2 条用例加 `rng(1); ` + 2 条 `note` |
| `docs/testing/artifact-freeze.md` | 38,270 B（本单开工前） | **46,xxx B**（见 §7 末次 SHA） | 新增 §6.7 + §6.1 坏字符修复记录 |

**没动的东西（逐项声明）**：`tol`（`freqs` 1e-10、`particleswarm`/`simulannealbnd` 1e-2）、`compare`、`matlab` 标志、用例条数与顺序、setup、其它 27 个函数、`tests/toolbox_compare.mjs`、`target/` 之外的内核与 `toolbox/**/*.m` 源码。

---

## 2. `freqs` 移位

### 2.1 为什么必须移：abnormal 桶有一条"永远到不了 FAIL 的天花板"

runner 判定顺序（`tests/toolbox_compare.mjs:579-660`）：`hungCases` → `crashCases` → `!tl` → **`kernelLimit(tl.error)` ⇒ KNOWN（`:604-607`，KNOWN 唯一路径）** → **`c.kind === "abnormal"`（`:608-618`）** → …

abnormal 分支是：

```js
} else if (c.kind === "abnormal") {
    if (tl.ok) { verdict = "WARN"; detail = "TensorLab 接受了越界输入（未报错）"; }
```

**该分支不看 MATLAB 侧**。所以"MATLAB 拒绝 + TensorLab 静默接受"在 abnormal 桶**最高只到 WARN**，永远不会红。baseline 实证（`docs/review/logs-2026-12-06-baseline/toolbox-report.2026-12-07-baseline.md:4762`）：

```
| freqs-abnormal-6 | abnormal | h=freqs(b,[1 0 0],w); | ok | ok | WARN | TensorLab 接受了越界输入（未报错） |
```

注意 baseline 那一行 **MATLAB 也是 ok** ——即当时它就不是"越界输入"，只是被桶规则记成 WARN，等于把一个合法用例永久钉在"疑似问题"栏里。

### 2.2 双侧逐条实测（MATLAB R2026a 与本实现，各自独立进程）

MATLAB（`ml_freqs_cur.m`，逐条 `eval` + `try/catch`，原始输出 `ml_freqs_cur.txt`）：

| 用例 | MATLAB 结果 |
|---|---|
| normal-1 `freqs(b,a,w)` | ok，`class=double size=[1 8]` |
| normal-2 `freqs(b,a,5)` | ok，**`size=[5 1]`**（标量实参＝点数 N） |
| normal-3 `freqs(b,a,10)` | ok，`size=[10 1]` |
| boundary-4 `freqs(b,a,1)` | ok，`size=[1 1]` |
| boundary-5 `freqs(b,a,100)` | ok，`size=[100 1]` |
| **abnormal-6 `freqs(b,[1 0 0],w)`** | **ok**，`size=[1 8]`，复数（`re=-200…-0.02`、`im=-10…-0.1`） |
| **abnormal-7 `freqs(b,a,-1)`** | **ERR** `MATLAB:freqs:expectedPositive`，`N 应为 正值。` |

TensorLab（`tl_freqs_cur.m` + `tl_freqs_cur.txt`）：前 5 条 ok；`abnormal-6` ok（`re/im` 与 MATLAB 逐点一致）；`abnormal-7` ERR `number of points must be a positive scalar`。

**两条结论**：
- `h=freqs(b,[1 0 0],w)` 是**合法调用**：`w` 是向量（与 normal-1 同形态），根本没走到"标量＝点数 N"的语义，MATLAB 不报错、数值与本实现一致（`max_rel≈5.3e-16`）。
- `h=freqs(b,a,-1)` 是**真异常**：标量实参被 MATLAB 解释为点数 N，`-1` 非正 ⇒ 报错。**这才该留在 abnormal。**

### 2.3 为什么落 `boundary` 而不是 `normal`

1. **语义**：变的是**分母多项式退化**——`a=[1 0 0]` 即 `s²`，原点二重极点、`a` 的中间系数为 0，属"系统层面的边界/退化形态"；而 `normal` 桶在本套件里表示"常规系统 + 常规参数"。`boundary` 现有两条（`N=1`、`N=100`）正是"参数域边界"，加一条"系统域边界"与桶名不冲突。
2. **不扰动既有 id**：`seq` 跨 kind 连续累加（`toolbox_compare.mjs:198-209`）。放 `boundary` 末位 ⇒ 只有被移动的那条换 id（`abnormal-6 → boundary-6`），`boundary-4/5`、`abnormal-7` 全部不变；放 `normal` 则 3 normal 变 4 normal，`boundary-4/5` 会被整体挤成 `boundary-5/6`，凭空制造两条 id 位移（`artifact-freeze.md` §6.4 已记过 id 位移的记账成本）。
3. **不改变覆盖**：用例文本一字未改，只是换了桶标签，覆盖内容不变。

### 2.4 移位后实跑（当前冻结 exe，`--only-fn freqs,particleswarm,simulannealbnd`）

```
freqs-normal-1     | PASS | max_abs=2.776e-16 max_rel=1.400e-16
freqs-normal-2     | PASS | max_abs=2.483e-16 max_rel=1.241e-16
freqs-normal-3     | PASS | max_abs=4.965e-16 max_rel=2.483e-16
freqs-boundary-4   | PASS | max_abs=4.410e-17 max_rel=4.368e-16
freqs-boundary-5   | PASS | max_abs=8.083e-16 max_rel=4.042e-16
freqs-boundary-6   | PASS | max_abs=2.848e-14 max_rel=1.422e-16   ← 移位来的那条
freqs-abnormal-7   | PASS | TensorLab 按预期报错：number of points must be a positive scalar
```

`freqs` 桶计数：**before**（移位前）normal 3 / boundary 2 / abnormal 2，其中 abnormal-6 判 WARN（§2.1 实证）；**after** normal 3 / boundary 3 / abnormal 1，**7/7 PASS、0 WARN**。

> 口径提醒（与 `toolbox-testing-guide.md` §1 铁律一致）：**这里 WARN 消失是因为用例挪出了 abnormal 桶，不是因为改了判定规则**。abnormal 桶那条天花板仍在，属 V2.0 待办（`docs/gaps.md` C8），本单未动。

### 2.5 id 位移记账

- 消失：`freqs-abnormal-6`（= `h=freqs(b,[1 0 0],w);`）
- 新增：`freqs-boundary-6`（同一条文本）
- 不变：`freqs-normal-1/2/3`、`freqs-boundary-4/5`、`freqs-abnormal-7`

---

## 3. 随机源：可控性实测与种子固定

### 3.1 TensorLab 侧（`exist('rng')=5`，可用）

| 脚本 | run1 | run2 | run3 |
|---|---|---|---|
| 不设种子 `rand` / `randn` | `0.0972510955251636` / `0.2554030778698089` | 同左 | 同左 |
| `rng(42); rand` / `randn` | `0.6800231656097514` / `0.5050002014593722` | 同左 | 同左 |
| `rng(7); rand` / `randn` | `0.6261919989236058` / `-0.140693111716988` | 同左 | 同左 |

**结论：TensorLab 的随机源是可控的，且默认即确定（固定默认种子，跨进程不变）**。`rng(k)` 真正改变流并可复现（不同 k 不同流）。

⇒ 因此**不需要改 runner 注入机制**（Leader 的边界条件未被触及），用例内一行 `rng(1)` 即可。

### 3.2 MATLAB 侧（同样是确定的，但流不同）

`rng(42); rand` = `0.37454011884736249`，`randn` = `0.86723215762957329`。
TensorLab `rng(42)` 首个 `rand` = `0.6800231656097514`。

**两侧随机流不同**（生成器/算法不同）⇒ 即便两侧都设同一 seed，逐步过程也不可比，只能比"收敛到的解"。

### 3.3 两条目标用例

**A. `particleswarm-boundary-4`**（`fun=@(x) (x-1)^2; [x,fval]=particleswarm(fun,1);` → 前置 `rng(1); `）

| 侧 | 3 次结果 | 自洽性 `fval = (x-1)^2` |
|---|---|---|
| TensorLab（加种子） | `x=1.0001473359653925`、`fval=2.1707886698144191e-08`（ad-hoc 3 次 + runner 3 次，共 6 次逐位相同） | ✓ `(1.0001473…-1)^2 = 2.1708e-08` |
| MATLAB R2026a（`rng(1)`） | `x=0.99999324989575256`、`fval=4.5563907351359126e-11`（3/3 相同） | ✓ |
| TensorLab（**不**加种子，对照） | `x=2.0002307377320467`、`fval=2.0000001597197028`（3/3 相同） | ✗ 见 §5.3 |

**B. `simulannealbnd-abnormal-7`**（`fun=@(x) sum(x.^2); [x,fval]=simulannealbnd(fun,[]);` → 前置 `rng(1); `）

MATLAB 稳定报 `globaloptim:simulannealcommon:initialPoint`：`You must provide an initial point.`（3/3）。TensorLab 侧行为**随上下文不稳定**（§5.1），本 runner 上下文下报 `minus: array sizes are not compatible for broadcasting … (dimension 1: 0 vs 2)` ⇒ abnormal 桶判 PASS（"按预期报错"）。**在 `note` 里写明了：这条 PASS 只是桶规则命中，不等于与 MATLAB 对齐。**

### 3.4 为什么仍维持 `matlab:false`

1. **输出形状不同**：本实现 `x = gbest'`（`toolbox/optim_batch/particleswarm.m:77`）返回**列向量**，MATLAB 返回**行向量**，`nvars>=2` 时形状不符（推断，未逐例实测形状，但代码点位明确）。
2. **算法不同**：本实现是固定 12 粒子 / 50 代的简化 PSO，MATLAB 是完整实现（含 `MaxStallIterations`/`FunctionTolerance` 停止准则，本次实跑日志可见其停止原因）。开 `matlab:true` 会把"算法差异"变成红。
3. 改 `matlab` 标志＝改判定口径，须用户批；本单不动。

---

## 4. 三跑对照（稳定性证据）

`node tests/toolbox_compare.mjs --only-fn freqs,particleswarm,simulannealbnd --tensorlab <冻结 exe>`，三次独立进程、跑前 `node.exe` 计数 0：

| run | 结果 |
|---|---|
| 1（14:34:27） | `11 passed, 1 failed, 0 timeout, 0 crash, 0 warn, 0 known, 11 skipped` |
| 2 | 同上 |
| 3 | 同上 |

关键用例 `verdict`/`detail`/`tl.vars` 在 run2 与 run3 之间**逐位相同**（脚本比对 `R2==R3`），run1 已人工核对同值。23 条 = `freqs` 7 + `particleswarm` 8 + `simulannealbnd` 8，`11+1+11=23` 自洽。

---

## 5. 本轮新发现（**均未在本单修复**，需 Leader/用户决定是否开单）

### 5.1 `simulannealbnd` 的行为依赖工作区上下文（两条后果）

> **⚠ 本节结论已被 2026-12-07 15:0x 复核部分更正（`TL-GAP-REG-GLOBALOPT`，本人自纠）**：本节原先给出的「最小复现」口径（「`clear;` 之后第一条语句必错／同形态换成 `particleswarm` 正常／中间插一句 `rng(1);` 即恢复」）**只在特定脚本形态下成立，不能推广**。15:0x 实测：同一调用放进一份 6-case 矩阵脚本，**6/6 全部返回正常值**；反过来 `particleswarm(fun,1)` 放进另外两种形态，**各 3/3 都报 `Not enough input arguments.`**。**正确口径 = 「结果由脚本形态/工作区状态决定，未能归因到单一语句」**；runner 内 3/3 FAIL 是可复现观测，但不可据以推断触发条件。**本节其余内容（含 (a)(b) 的原始观测记录）保留原样不改，作历史取证；现行结论以 `docs/gaps.md` K55/K56、`docs/review/2026-12-07-globalopt-v20-register.md` §5、`docs/testing/artifact-freeze.md` §6.7 的「复核更正」段为准。**

**(a) `simulannealbnd-boundary-4` 在 runner 里 FAIL**（`fun=@(x) (x-1)^2; [x,fval]=simulannealbnd(fun,0);`）：

```
ERR simulannealbnd-boundary-4 Not enough input arguments.      （last-run-20261207-143427.log:138）
```

**(b) 同一条调用换个上下文就能过**——说明这不是"函数算错"，而是**调用前置状态敏感**。最小复现矩阵（每条独立脚本，`try/catch` 包裹，`c10.m`/`c11.m`/`e1.m`）：

| 形态 | 结果 |
|---|---|
| `clear; fun=@(x) (x-1)^2; [x,fval]=simulannealbnd(fun,0);` | **ERR `Not enough input arguments.`** ← 与 runner 一致 |
| `fun=@(x) (x-1)^2; [x,fval]=simulannealbnd(fun,0);`（无 `clear`） | **OK** `x=1.4997650899698978 fval=0.5000001103654445` |
| `clear; rng(1); fun=…; [x,fval]=simulannealbnd(fun,0);`（`clear` 与 `fun=` 之间插一句） | **OK** `x=1.9995970767544489` |
| `clear; fun=@(x) (x-1)^2; [x,fval]=particleswarm(fun,1);` | **OK** `x=1.5004772860575495`（同形态换函数就正常） |
| `simulannealbnd(fun,[])`，脚本首条 | **ERR `Not enough input arguments.`** |
| `clear; simulannealbnd(fun,[])` | **ERR `minus: … (dimension 1: 0 vs 2)`** |
| `clear; rng(1); simulannealbnd(fun,[])` | **ERR `minus: … (dimension 1: 0 vs 3)`** ← 错误文本里的维度**随随机流变化** |
| 先跑过两个 `particleswarm` 用例，再 `simulannealbnd(fun,[])`（无 `clear`） | **不报错**，返回 `x=[]`、`fval=0` |

**代码点位假设（未验证到底，交 runtime 侧确认）**：`toolbox/optim_batch/simulannealbnd.m:15` `x = x0(:);` —— 对"标量/空"值做冒号索引，正是 K2「标量切片」的主题域；`particleswarm` 没有对入参做 `(:)`（只在 `lb/ub` 非空时才 `(:)`），所以同形态不炸。**这条属 L5/K2 内核域，不是 L7 能修的**。

**影响判定的话**：这类 PASS/FAIL 由工作区状态决定，**不能当作与 MATLAB 对齐的证据**。

### 5.2 `matlab:false` 的理由需要重新论证

```
MATLAB R2026a（26.1.0.3203278）+ Global Optimization Toolbox 26.1
exist('particleswarm') = 2
exist('simulannealbnd') = 2
```

runner 的 SKIP detail 写的是「未与 MATLAB 对比（**无对应函数/工具箱**）」——**对这两个函数这不成立**。真实原因是算法差异 + 输出形状差异（§3.4）。建议：把这句 detail 的口径问题登记（它会把"我们选择不对比"说成"没有可比对象"），是否改 `matlab:true` 请用户裁决。

### 5.3 未定性：未设种子时 `particleswarm` 的 `x` 与 `fval` 不自洽

同一用例文本、只去掉 `rng(1);`，连跑 3 次稳定复现：

```
x    = 2.0002307377320467
fval = 2.0000001597197028
(x-1)^2 = 1.0004615287039944     ← 与 fval 差 1.0，量级远大于任何数值误差
```

加 `rng(1)` 后自洽（`(1.0001473…-1)^2 = 2.1708e-08 = fval`）。**未定性**：可能是 PSO 内部 `gbest/gbestf` 在默认随机流下错配，也可能是打印/取值路径问题（本机 ad-hoc 脚本里"调用后紧跟取值的语句"偶发 `Not enough input arguments.`，见 §5.1，两者可能是同一族问题）。**不影响本单判定**（该组 `matlab:false` ⇒ SKIP），但若日后开 `matlab:true`，这条会直接变成红。

---

## 6. 未做 / 残留风险

1. **未跑全量**：只跑 `--only-fn freqs,particleswarm,simulannealbnd`（23 条）。因此 `target/toolbox-tests/results.json` 现在是**这 23 条的子集**，不是全量；跑前的旧文件已备份为 `target/toolbox-tests/results.pre-seedmove.bak.json`（SHA `09A60770EB577D73D42143FF847BB4E2847E341C44AA597D869DE2068AAC8B70`）。**任何引用 A10 冻结计数（13 PASS / 4 FAIL / 4 WARN / 4 TIMEOUT）的人不要拿这份 results.json 去当全量。**
2. **`freqs` 之外的 signal 用例未重跑**，本次只动 `freqs` 一个函数块。
3. **未开 `matlab:true`、未改形状、未改 runner**（均为口径变更，须批）。
4. **§5.1 / §5.3 只做到"现象 + 最小复现 + 代码点位假设"**，未定位到根因（属 runtime/内核域）。
5. `simulannealbnd` 空 `x0` 的 `note` 里已如实写明"abnormal PASS ≠ 对齐"，不做任何美化。

---

## 7. 相关文件

| 文件 | 说明 |
|---|---|
| `tests/toolbox_cases/signal.json` | 12,068 B，SHA `C6CE042A…D91342F9` |
| `tests/toolbox_cases/optimization.json` | 9,627 B，SHA `1AA63E25…A8FEB364` |
| `docs/testing/artifact-freeze.md` | 变更登记 §6.7；另含 §6.1 坏字符（`U+FFFD`）修复记录；当前 SHA 见文件末次编辑记录 |
| `target/toolbox-tests/results.json` | 本轮 23 条子集 |
| `target/toolbox-tests/last-run-20261207-143427.log` | 第 1 跑原始输出（`:137-138` 为 boundary-4 的 `ERR`） |
| `target/toolbox-tests/run-trace-20261207-143427.jsonl` | 逐函数 exit/elapsed |
| `C:\Users\admin\AppData\Local\Temp\tl-probe\seed\` | 探针：`ml_freqs_cur.m/.txt`、`tl_freqs_cur.m/.txt`、`ml_freqs_a6.m/.txt`、`ml_rng.m/.txt`、`ml_opt_seed.m/.txt`、`tl_seed_test.m`、`c10.m`、`c11.m`、`e1.m`、`results_run2.json`、`results_run3.json` |

### 附：`artifact-freeze.md` §6.1 的坏字符修复（本单顺手完成，Leader 2026-12-07 13:52 指定）

- 现象：§6.1 的「逐条 diff」那段含 **1 个 `U+FFFD`**，位于**乱码样例内部**：`SHAPE 蹇呴』涓? 'full'`（旧例文本的坏字节处）。
- 处理：**原字符不可知、无法还原**，按该段其余乱码样例的写法补为 ASCII `?`，并在该段末尾留下 `> 字符修复记录（2026-12-07）` 一段说明"是补写不是还原"。修完该文件 `U+FFFD` 计数 = 0。
- 顺带更正：第一次替换时**误把正文里的 `→` 拼接改动**（`蹇呴』涓?` 一度被写成 `蹇呴』。⇒`），已在同一次收尾中还原为 `蹇呴』涓?`，并核对了 §6.1–§6.7、§7.1–§7.4 章节标题与行数未丢。

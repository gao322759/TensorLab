# K13 定位记录：`batch_optimizers_track_a_second_target` 的 FAIL 不是广播语义问题

- 日期：2026-12-07 02:0x
- 执行人：platform-eng-lead
- 触发来源：本轮全量 `cargo test --workspace` 中 `crates/tl-commands/tests/adversarial.rs` 唯一真 FAIL
- 结论一句话：**这是已登记的内核缺陷 K13（目录级函数解析污染 / 错绑），不是 `minus` 广播规则与 MATLAB 语义的差异，也不是 L7 优化器算法缺陷，更不是并发或 flaky。**

---

## 1. 复跑统计（leader 问题 1）

被测脚本（与 `adversarial.rs:204` 完全同序）：

```matlab
rng(11);
[x1,f1]=ga(@(v)(v(1)-3)^2+(v(2)+1)^2,2,[],[],[],[],[-5;-5],[5;5]);
x2=simulannealbnd(@(v)(v(1)-3)^2+(v(2)+1)^2,[0.5;0.5],[-5;-5],[5;5]);
rng(12);
x3=particleswarm(@(v)(v(1)-3)^2+(v(2)+1)^2,2,[-5;-5],[5;5]);
x4=patternsearch(@(v)(v(1)-3)^2+(v(2)+1)^2,[0.5;0.5],[],[],[],[],[-5;-5],[5;5]);
disp([x1(1) x1(2) x2(1) x2(2) x3(1) x3(2) x4(1) x4(2)]);
```

`target\debug\tensorlab.exe`（sha256 `AC7FF940F0834B422678641FD6DB93914DCD58215E06E27D452886AF8B1AEB97`，mtime 2026-12-07T00:39:01）直接跑：

| 批次 | 次数 | 失败 | 报错文本 |
|---|---|---|---|
| 第一批 | 10 | 10 | `minus: array sizes are not compatible for broadcasting: broadcast: non-singleton dimension mismatch (dimension 1: 2 vs 3)` |
| 第二批 | 3 | 3 | 同上 |
| 第三批 | 1 | 1 | `Matrix must be square for matrix power: 2x1` |
| **合计** | **14** | **14** | 失败 100%，**但报错文本会变** |

**判定**：失败本身 100% 复现（不是并发相关）；**变化的只是错绑目标**——这正是 K13 的特征（`gaps.md` K13 原文：症状取决于错绑目标，可能是 `Not enough input arguments`、`shape mismatch`、或**静默错值**）。所以「7 次中 1 次」不是随机波动，也不是「偶尔错」，而是**入口布局不同 → 错绑目标不同 → 症状不同**。

## 2. 定位到具体调用（leader 问题 2）

同一 exe、同一脚本目录下，逐个最小化：

| 探针 | 内容 | 结果 |
|---|---|---|
| `s_ga.m` | `ga(@(v)(v(1)-3)^2+(v(2)+1)^2,2,[],[],[],[],[-5;-5],[5;5])` 单跑 | ❌ `Not enough input arguments.`（5/5 稳定） |
| `s_ga10.m` | 同上但补齐 10 个实参（`nonlcon=[]`,`options=[]`） | ❌ `Not enough input arguments.`（3/3） |
| `s_ga_simple.m` | `ga(@(v)sum(v.^2), 2)` 只给 2 个实参 | ❌ `Not enough input arguments.`（同样） |
| `s_sa.m` / `s_ps.m` / `s_pat.m` | 其余三个求解器各自单跑 | ❌ 全部 `Not enough input arguments.` |
| `p_dir.m` | 同目录的 `tl_testobj_quad2([1;2])` / `tl_testobj_scalar1(2)` | ✅ `quad2=0.00000`、`scalar1=1` |

关键否定证据（证明不是广播规则、不是标量索引、不是 `arguments` 块不支持）：

| 探针 | 结果 | 说明 |
|---|---|---|
| `[] - []` | `EMPTY_MINUS_OK size=0` | 空矩阵减法正常 |
| `isempty([])` / `isempty(zeros(0,0))` | `1` / `1` | 正常 |
| `v=[1;2]; for k=1:30, a=v(1); size(a)` | `bad=0 of 30` | **2x1 标量索引稳定返回标量**（不是 K2 标量切片） |
| `w=[1;2;3]` 同上 | `bad=0 of 30` | 同上 |
| 自定义 `argsprobe(a, b=7)` 传 1 个实参 | `ARGS1 8`、`ARGS2 3` | **`arguments` 块默认值引擎支持** |
| 匿名函数 `f=@(v)(v(1)-3)^2+(v(2)+1)^2; f([0.5;0.5])` | `ANON y=8.5` | 目标函数表达式本身正常 |

隔离对照（决定性）：

| 探针 | 结果 |
|---|---|
| 把 `toolbox\optim_batch\ga.m` **原样复制**到脚本同目录 | ✅ `GA_SAMEDIR OK 3.60952e-6 -9.24721e-5` |
| `ga.m` 复制后仅改函数名为 `ga2`，放在探测目录 | ✅ `GA2 OK 3.60952e-6 -9.24721e-5` |

→ **m 代码本身完全正确**：同一份字节，放独立目录就正常，从 `toolbox/optim_batch/` 走路径解析就错绑。这就是 K13。

`which('ga')` 返回 `...\toolbox\optim_batch\ga.m`（路径解析「看起来」正确），但**执行期绑定到了别的兄弟函数**，因此报错落在调用行上、且报错文本随错绑对象变化。

## 3. 归属判定（leader 问题 3）

| 层 | 是否病灶 | 依据 |
|---|---|---|
| L0–L2 内核 `minus` 广播严格性 | ❌ 不是 | `[]-[]`、标量索引、匿名函数均正常；`2 vs 3` 的两个操作数根本不是「MATLAB 允许 `2x1` 与 `1x3` 隐式扩展」那条语义分支 |
| L3–L5 运行时（解析/绑定） | ✅ **主归口** | K13 即「目录级函数解析表错绑」，RunMat 0.6.2 已知缺陷，登记于 `docs/gaps.md` K13 / `docs/kernel-notes.md` §25，canary `crates/tl-kernel/tests/k13_isolation_canary.rs`（6/6 pass，缺陷仍在） |
| L7 工具箱算法 | ❌ 不是 | `ga.m` 复制到隔离目录跑出正确解 `(3.6e-6, -9.2e-5)`；`simulannealbnd` 等四个同理只是被错绑 |
| L7 目录布局（暴露面） | ⚠️ 可缓解 | `toolbox/optim_batch/` 现放 5 个单定义求解器 + 3 个 testobj，达到 K13 的目录布局条件；按 K13 既有缓解路径（同 `optim_quadprog` 惯例）应拆到独立包目录 |

**归口结论**：
- 修复责任：**numeric-core-lead（L0–L2，K13 内核缺陷）**；
- 缓解责任：**toolbox-lead（L7，拆目录即可让四个求解器立刻可用，零内核改动）**；
- 门禁口径：在 K13 修复或目录拆分落地前，`batch_optimizers_track_a_second_target` 应登记为 **KNOWN-K13**，不计入「未定性 FAIL」。

补充：`adversarial.rs:199-202` 的注释其实**早就写明了**这一点——「它们都在 `toolbox/optim_batch/`（5 个函数）；单独调用会触发 K13（function handle 错位，`Not enough input arguments`）」。该测试是按「四个求解器连续调用正常」这一假设写的，本轮实测证明**连续调用也不再正常**（错绑目标变了），所以是「已知缺陷的新症状」，而不是新缺陷。

## 4. 登记（leader 问题 4：先不修）

- 本文即登记件，路径 `docs/review/2026-12-07-K13-batch-optim-fail-定位.md`。
- 建议在 `docs/gaps.md` K13 行追加一条 2026-12-07 观测：`optim_batch`（5 定义）下四个求解器**单独调用与连续调用均错绑**，错误文本在 `minus ... dimension 1: 2 vs 3` / `Matrix must be square for matrix power: 2x1` / `Not enough input arguments` 之间漂移；`ga.m` 原样复制到独立目录即恢复正常解。
- 未做任何修复、未改 `toolbox/optim_batch/` 布局、未改内核。

### 4.1 「缓解 ≠ 修复」判定口径（2026-12-07 leader 裁决，写死）

- 已批准 toolbox-lead 按 `optim_quadprog` 惯例把 `toolbox/optim_batch/` 的求解器拆到独立包目录。这**只是 L7 侧规避**，零内核改动即可让用户与测试立即可用，值得做。
- **K13 不许因此标记为已解决。** `docs/gaps.md` K13 / `docs/kernel-notes.md` §25 的状态必须表述为「**已缓解（L7 侧规避），内核缺陷仍在**」，`crates/tl-kernel/tests/k13_isolation_canary.rs` 保留不动。
- **反证判据**：拆完之后若再出现「某目录下多函数错绑」的新案例（任何其它工具箱目录），即证明缓解只盖住了这一个面、K13 本体未动。
- `crates/tl-commands/tests/adversarial.rs:199` 的注释已按裁决更新：原「连续调用四个求解器则正常」的假设标注为**已失效（2026-12-07 K13 新症状）**，并注明该测试在 K13 修复/拆目录落地前应登记为 KNOWN-K13、不要当偶发红点排查。

### 4.2 测量口径影响声明

本次为定位在 `crates/tl-commands/tests/adversarial.rs` 追加了**注释**（无代码/断言变更）。该改动发生在全量 `cargo test --workspace --no-fail-fast` 已编译完成测试二进制之后，**不改变该轮测试的行为与结果**；但它会使工作树指纹在测量期间再次漂移，报告中已按「树在测量中持续变化」如实记录。

## 5. 复现命令

```powershell
$exe = (Resolve-Path "target\debug\tensorlab.exe").Path
# 连续四个求解器（复现 FAIL）
& $exe run "target\toolbox-tests\probe\batch_opt.m"
# 单独 ga（错绑 -> arity 症状）
& $exe run "target\toolbox-tests\probe\s_ga.m"
# 隔离对照（正常，返回 ~(0,0) 最优解）
& $exe run "target\toolbox-tests\probe2\t.m"
```

探针脚本位于 `target\toolbox-tests\probe\`（`batch_opt.m`、`s_ga.m`、`s_ga10.m`、`s_sa.m`、`s_ps.m`、`s_pat.m`、`p_scalar.m`、`p_args.m`、`p_dir.m`）与 `target\toolbox-tests\probe2\`（`ga.m` + `t.m` 隔离对照）。

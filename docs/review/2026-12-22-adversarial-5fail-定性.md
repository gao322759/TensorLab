# adversarial 5 失败逐条定性（2026-12-22，toolbox-lead）

- 触发：`cargo test -p tl-commands --test adversarial -- --test-threads=1` 报 5 个 FAIL：
  `anti_cheat_two_inputs_change_outputs`、`batch_optimizers_track_a_second_target`、
  `c2d_d2c_d2d_degenerate_cases`、`fmincon_rejects_scalar_and_handles_infeasible_constraints`、
  `signal_degenerate_and_anti_cheat_cases`。
- **本次证据等级：本地实跑（非静态推断）**。云端沙箱原本没有 C 工具链，本轮用 Debian 包解包出
  `gcc-14 / binutils / libc6-dev` 到 `/tmp/sysroot` 并加一个 `cc` 包装器，成功编译
  `target/debug/deps/adversarial-*` 后**真实执行**；所有"实测"字样都对应下面的原始 stdout。
  唯一没有的仍然是 **MATLAB R2026a**（见第 5 节，需用户侧一条命令）。
- 产物：`crates/tl-commands/tests/adversarial.rs`、`toolbox/signal/freqs.m`、
  `tests/toolbox_cases/signal.json`、`docs/toolboxes/control.md`、`docs/gaps.md`（K13 追加 + 新增 K61）。

---

## 0 结论表

| # | 测试 | 定性 | 本轮处置 | 结果 |
|---|---|---|---|---|
| 1 | `c2d_d2c_d2d_degenerate_cases` | **陈旧断言（陈旧于 c2d 改精确 ZOH）**，且该测试**内部还有 2 条同类陈旧断言**（d2c 默认方法、c2d 的两个"反例"） | 改断言：ZOH/Tustin 两组各钉解析值 + 3 条正向 canary | ✅ PASS |
| 2 | `signal_degenerate_and_anti_cheat_cases` | `freqs` 标量第三参 = 点数 N（**产品与 R2026a 一致**，是断言错）；该测试**还藏一条陈旧断言**（kaiserord 频带口径） | 改用向量 `w` + 加 N=1 canary + 迁移 kaiserord 到过渡带口径 | ✅ PASS |
| 3 | `anti_cheat_two_inputs_change_outputs` | 与 #2 同源（同一 `freqs` 口径），差值 0.0966 恰好落在 0.1 阈值下 | 改用向量 `w`，**阈值不动**，另加两条数值断言 | ✅ PASS |
| 4 | `batch_optimizers_track_a_second_target` | **内核 K13（目录级函数解析/句柄错绑，L2）**，不是求解器形状错、也不是测试输入形状错 | **不改布局、不放宽断言**；补测证据入注释与 `gaps.md` K13 | ❌ 仍 FAIL（BLOCKED on L2） |
| 5 | `fmincon_rejects_scalar_and_handles_infeasible_constraints` | 旧期望 `x1=-0.5` **无出处**；产品行为本身是另一个真缺口（不可行时返回不可行点且 `fval=0`） | 判定为 **MATLAB-REF-PENDING**：改成可脱离实现推导的不变式，数值断言等参考值 | ✅ PASS（不变式版） |

实跑终态（连跑 3 次一致）：**10 passed / 1 failed**，唯一失败是 #4。

---

## 1 `c2d_d2c_d2d_degenerate_cases`

### 1.1 实测原文（改前）

```
thread 'c2d_d2c_d2d_degenerate_cases' panicked at crates/tl-commands/tests/adversarial.rs:78:5:
c2d den2: expected -1.80952 ± 0.0001, got -1.809675
```

### 1.2 定性

`1/(s+1)^2`、`Ts=0.1` 的**精确 ZOH** 分母是 `z^2 - 2e^{-0.1} z + e^{-0.2}`：

| 项 | 解析值 | 来源 |
|---|---|---|
| den2 | `-2*exp(-0.1) = -1.809674836` | 离散化极点 `e^{-Ts}`（二重） |
| den3 | `exp(-0.2) = 0.818730753` | 同上 |

旧断言 `-1.80952 / 0.818594` 恰是 **Tustin** 的解：`(21z-19)^2/441 = z^2 - (38/21)z + 361/441`。
即旧断言写在 `'zoh'` 用例里，却期待 Tustin 值——随 `c2d.m:71-99` 改为增广矩阵 `expm` 精确 ZOH 后过期
（`PRE-EXISTING-STALE-ASSERTION`）。

### 1.3 改法（拆 ZOH / Tustin 两组，容差收紧到 1e-6）

```rust
close(zoh[1], -1.809674836, 1e-6, "c2d zoh den2 = -2*exp(-0.1)");
close(zoh[2],  0.818730753, 1e-6, "c2d zoh den3 = exp(-0.2)");
close(tus[1], -1.809523810, 1e-6, "c2d tustin den2 = -38/21");
close(tus[2],  0.818594104, 1e-6, "c2d tustin den3 = 361/441");
assert!((zoh[1] - tus[1]).abs() > 1e-4, "c2d 'zoh' must not fall back to Tustin ...");
```

### 1.4 修掉首条后暴露的两条同类陈旧断言（同一测试内，原本被首条挡住）

| 断言 | 改前期望 | 实测 | 定性 |
|---|---|---|---|
| `d2c(Gz,0.1)` 往返 = `[1 2 1]` | den2 = 2.0 | **2.001669** | `d2c` 默认方法是 `'zoh'`（R2026a 语义），对 Tustin 离散模型反解**本就不是恒等**；要与 `'tustin'` 配平必须显式给 method |
| `c2d(tf([1 2],[1 1]),'zoh')` 必须报 `strictly proper` | 报错 | **不报错**，返回 `(z-0.8096748)/(z-0.9048374)` | 精确 ZOH 的直通项 `D` 由 `expm` 自然携带，双正则/零极点已成为合法输入 |
| `c2d(tf(1,[1 0]),'zoh')` 必须报错 | 报错 | **不报错**，返回 `0.1/(z-1)` | 同上（原点极点） |

处置：`d2c` 显式给 `'tustin'`（断言值不变），并加 ZOH 往返恒等 canary；两条"反例"改成正向解析断言
（比"只要报错"更强）：

```
c2d((s+2)/(s+1),0.1,'zoh') = 1 + (1-e^{-0.1})/(z-e^{-0.1}) = (z-0.8096748)/(z-0.9048374)
c2d(1/s,0.1,'zoh')         = 0.1/(z-1)
```

同步：[control.md](toolboxes/control.md) §三 第 3 条"zoh 要求极点互异且非零、否则回退 Tustin"**已过期**，
已按实况改写（精确 ZOH + `d2c` 默认 zoh 的口径）。

---

## 2 `signal_degenerate_and_anti_cheat_cases` + 3 `anti_cheat_two_inputs_change_outputs`

### 2.1 实测原文（改前）

```
signal...: freqs second system: expected 0.89443 ± 0.00001, got 0.19612
anti_cheat...: freqs must depend on the system
```

### 2.2 定性：产品对，断言错（且这条产品行为有 MATLAB 对拍台账）

`freqs([2],[1 2],1)` 里第三个实参是**标量 ⇒ 点数 N = 1**，`wc(1)=10`，故 `|2/(2+10j)| = 0.196116`
（不是 `w=1` 的 `0.894427`）。

这条语义**不是我们自说自话**，仓内已有 R2026a 实跑对拍台账
（`docs/testing/toolbox-report.md:4826`）：

```
| freqs-boundary-4 | boundary | h=freqs(b,a,1); | ok | ok | PASS | max_abs=1.274e-18 max_rel=1.262e-17 |
| freqs-abnormal-7 | abnormal | h=freqs(b,a,-1); | error: number of points must be a positive scalar |
                                                     | error: MATLAB:freqs:expectedPositive N 应为 正值。 |
```

`N=1` 与 `N=-1` 两格同时对上 ⇒ MATLAB 也把标量当 N。**所以修断言，不动实现。**

`anti_cheat` 的失败是同一个根因的副产物：`freqs([1],[1 1],1)=0.0995`、`freqs([2],[1 2],1)=0.19612`，
差值 `0.0966 < 0.1`，`assert!(diff > 0.1)` 误报"不依赖系统"。

### 2.3 改法

- 两组都改用**向量 `w`**：`freqs([1],[1 1],[0 1])` / `freqs([2],[1 2],[0 1])`，取 `w=1` 元素。
- `anti_cheat` **阈值 0.1 一字未动**，另加 `0.70711` / `0.89443` 两条数值断言（更强）。
- 新增 canary 钉住口径：`h=freqs([2],[1 2],1)` ⇒ `abs(h)=0.1961161` 且 `numel(h)=1`。
- 口径三处统一：`toolbox/signal/freqs.m` 头注释（加"标量永远是 N，不是频率"段）、
  `tests/toolbox_cases/signal.json` 的 `freqs.note`（追加 2026-12-22 口径补充）、Rust 断言。

### 2.4 修掉 `freqs` 后暴露的陈旧断言：`kaiserord`

```
kaiserord: unexpected error: Some("band edges must lie between 0 and fs/2")
```

测试用的是**旧"频带边界"写法** `kaiserord([0 .2 .3 1],[1 0],[.01 .01])`（`2*numel(A)` 个边界）；
R2026a 口径（2026-12-07 已迁移，见 `toolbox/signal/kaiserord.m:6-10` 与
`signal.json` 的 `kaiserord.note`）要求 `F` 是**过渡带边界**，`numel(F)=2*numel(A)-2`。
改成 `[.2 .3]` / `[.2 .5]` 后期望值不变（中心 0.25/0.35、最窄带宽 0.1/0.3 ⇒ n=45/15），
反例同步改为 `[.3 .2]`（仍期望 `strictly increasing`）。

> 口径提示：`kaiserord` 的这一迁移是团队 2026-12-07 的裁决（用户批过的语料迁移），本次只是让 Rust 侧跟上，
> 未新增口径。

---

## 3 `batch_optimizers_track_a_second_target` —— K13，不是形状错误

### 3.1 实测原文（与本轮一致）

```
batch optimizers: unexpected error: Some("minus: array sizes are not compatible for broadcasting:
broadcast: non-singleton dimension mismatch (dimension 1: 2 vs 3)")
```

### 3.2 逐求解器隔离（本轮实跑，脚本目录只放该 `.m`，四个都单跑）

| 探针 | 内容 | 结果 |
|---|---|---|
| `s_ga.m` | `rng(11); [x1,f1]=ga(@(v)(v(1)-3)^2+(v(2)+1)^2,2,[],[],[],[],[-5;-5],[5;5]);` | ❌ `RunMat:NotEnoughInputs` |
| `s_sa.m` | `x2=simulannealbnd(@(...),[0.5;0.5],[-5;-5],[5;5]);` | ❌ `RunMat:NotEnoughInputs` |
| `s_ps.m` | `rng(12); x3=particleswarm(@(...),2,[-5;-5],[5;5]);` | ❌ `RunMat:NotEnoughInputs` |
| `s_pat.m` | `x4=patternsearch(@(...),[0.5;0.5],[],[],[],[],[-5;-5],[5;5]);` | ❌ `RunMat:NotEnoughInputs` |
| `all.m` | 四条连写（= 本测试脚本） | ❌ `minus ... 2 vs 3` |
| `t1.m` | 四条连写 + 每条前加 `fprintf` 进度标记 | ❌ **只有 `A` 打出，随后第一条 `ga` 就报 `2 vs 3`** |

**关键推论**：`2 vs 3` 不是某个求解器的形状错误——在脚本里插一条 `fprintf('A')` 就会把失败点搬到
**第一条 `ga` 调用**上，而报错文本不变。失败点跟着**入口单元的句柄槽位**走，这是 K13 的签名。

### 3.3 错绑目标与目录布局实验（本轮实跑，`TL_TOOLBOX_DIR` 指向 toolbox 副本）

| toolbox 布局 | `all.m` | 四个单跑 |
|---|---|---|
| `tbx_a` = 现状（`optim_batch` 5 求解器 + 3 个 `tl_testobj_*`） | ❌ `2 vs 3` | ❌ `NotEnoughInputs` |
| `tbx_b` = 移走 3 个 `tl_testobj_*` | ✅ `3.0170 -1.0000 3.0269 -1.0134 2.9997 -1.0009 3.0000 -1.0000` | ❌ `NotEnoughInputs` |
| `tbx_c` = 四个求解器各拆独立目录（`optim_ga`/`optim_sa`/`optim_ps`/`optim_pat`） | ✅ 同上 | ❌ `NotEnoughInputs` |
| `tbx_d` = 3 个 `tl_testobj_*` 挪进 `toolbox/optim_testobj/` | ✅ 同上 | ❌ `NotEnoughInputs` |
| `tbx_e` = `ga.m` 内把 `fun(z)` 改成 `feval(fun,z)` | — | ❌ `NotEnoughInputs`（`feval` 走同一条按槽取值路径，救不了） |

`2 vs 3` 的错绑目标与 `toolbox/optim_batch/tl_testobj_quad3.m` 的算式**逐字吻合**：

```matlab
function y = tl_testobj_quad3(x)
    y = sum((x-[1;2;3]).^2);   % x 为 2x1 时 ⇒ minus: dimension 1: 2 vs 3
end
```

### 3.4 处置与为什么不"修"

- **单调用在每一种布局下都坏** ⇒ 没有任何 L7 目录布局能修它；按 2026-12-08/09 的 K13 机制定位
  （句柄只存 `{name, FunctionId}`，跨编译单元按槽索引，无名字兜底），责任层是 **L2（RunMat 嵌入面）**。
- `tbx_b/c/d` 能让本测试转绿，但那是**槽位巧合**；2026-12-09 裁决明确"L7 拆分既不修此缺陷、
  也不得被引用为已修"。若就此转绿，会同时**掩盖"四个求解器单独调用全坏"这一更严重事实**，属反作弊红线。
- 因此本轮：**不改 `toolbox/optim_batch/` 布局、不放宽断言、不加 `#[ignore]`**；把上述证据写进
  测试注释（`adversarial.rs` §`batch_optimizers_track_a_second_target` 的 2026-12-22 段）与
  `docs/gaps.md` K13 追加段。

### 3.5 需要 Leader / 用户裁决的一件事（二选一，不自行调解）

1. **等 L2 修 K13**，本测试保持红（建议按 `KNOWN-K13` 计入门槛统计，不计"未定性 FAIL"）；
2. 批 `toolbox/optim_batch/` 拆目录 / 移测试桩（能让本测试与 demo 立刻可用），但必须在台账里按
   "已缓解、内核缺陷仍在、单调用仍坏"登记，且**不得**宣称修好。

> 附带卫生问题（未动）：`toolbox/optim_batch/` 里还有两个非 `.m` 调试残留 `zz-e.txt` / `zz-o.txt`。

---

## 4 `fmincon_rejects_scalar_and_handles_infeasible_constraints`

### 4.1 实测原文（改前）

```
fmincon infeasible x1: expected -0.5 ± 0.01, got 0
```

### 4.2 定性：旧期望无出处；产品行为另有一个真缺口（登记 K61）

问题 `min x1^2  s.t.  x1 <= -1, x1 >= 0` 的可行集**为空**，所以：
`exitflag=-2` 是唯一有文档依据的结论（R2026a：No feasible point found），而 `x` 的数值**没有**可推导的
"正确答案"——`-0.5` 既不是文档值，也没有实测出处。

本轮实测产品行为（4 种脚本形态 + `x0 ∈ {[0;0],[2;2],[-3;-3],[-0.5;0]}` 全部一致）：

```
infeas x=0 0 f=0 ef=-2          (x0=[0;0])
x0=2    x=0 2  f=0 ef=-2
x0=-3   x=0 -3 f=0 ef=-2
x0=-.5  x=0 0  f=0 ef=-2
```

即 `x(1)=0` 恒为 0、`x(2)` 原样保留、`fval=0`、`exitflag=-2`。`x=[0;0]` 是**不可行点**
（`max(A*x-b)=1`），`fval=0` 是不可行点的目标值——`fmincon.m:107` 的可行性投影在两个互斥半空间之间
交替 50 轮后停在 `0`（结果与 `x0` 无关，但与扫描轮数奇偶有关）。这是**产品级可改进点**，已按
`docs/gaps.md` **K61** 登记（未定，MATLAB-REF-PENDING）。

### 4.3 改法（本轮不改 `fmincon.m`，只把断言换成可推导的不变式）

```rust
assert_eq!(v[0], -2.0, "fmincon infeasible exitflag");           // 文档依据
assert!(v[1].is_finite() && v[2].is_finite() && v[3].is_finite()); // 不许 NaN/Inf
assert!(v[4] > 1e-8, "... cannot return a feasible point ...");   // 可行集为空 ⇒ 返回点必然不可行
close(v[3], v[1] * v[1], 1e-3, "fmincon infeasible fval == fun(x)");
```

这不是"放宽容差"：旧的 `x1=-0.5` 是**无出处猜测**，新的四条全部可脱离实现推导；`exitflag` 与
"必然不可行"两条比原来更严（原来根本没查可行性）。

### 4.4 取参考值的最小 MATLAB 命令（请在 R2026a 上跑，一次即可）

```matlab
opts = optimoptions('fmincon','Display','none');
[x,f,ef,out] = fmincon(@(v) v(1)^2,[0;0],[1 0;-1 0],[-1;0],[],[],[],[],opts);
fprintf('x=[%.17g %.17g] f=%.17g ef=%d iters=%d msg=%s\n', x(1),x(2),f,ef,out.iterations,out.message);
```

拿到输出后二选一：
- 若 R2026a 也返回 `x(1)=0`（或任一确定值）⇒ 在产品侧把该值作为**回归**基准，测试补 `close(...)` 数值断言；
- 若 R2026a 返回别的（例如停在某个平衡点）⇒ 按"产品行为不符"开 L7 缺陷单，改 `fmincon.m` 的
  不可行收尾策略（不要用测试迁就实现）。

---

## 5 复跑命令（Windows 权威树）

```powershell
cd F:\软件开发\TensorLab
cargo test -p tl-commands --test adversarial -- --test-threads=1
cargo test -p tl-commands --test adversarial -- --test-threads=1
cargo test -p tl-commands --test adversarial -- --test-threads=1   # 连跑 3 次，确认非 flaky
```

本轮云端同形命令（Linux + 解包出的 gcc 工具链）3 次结果完全一致：

```
10 passed; 1 failed; 0 ignored; 0 measured; 0 filtered out; finished in ~71s
唯一失败：batch_optimizers_track_a_second_target（K13）
```

m 侧未改行为，故 `node tests/toolbox_compare.mjs --category signal` / `--category control` 的期望不变
（`freqs.m` 只改了头注释、`signal.json` 只改了 `freqs.note`，用例与 tol 未动）。

---

## 6 风险与回滚

| 项 | 风险 | 回滚 |
|---|---|---|
| #1/#2/#3 断言改写 | 断言强度总体上升（新增 8 条数值/canary 断言），但 `c2d` 的 ZOH 组容差从 `1e-4` 收到 `1e-6`；若内核 `expm`/`ss2tf` 精度回退会先红 | 单文件回滚 `git checkout -- crates/tl-commands/tests/adversarial.rs` |
| kaiserord 口径迁移 | 与 `signal.json` 同一口径，无新增裁决；若 R2026a 实际接受旧频带写法，则本测试与 JSON 一起要再迁 | 同上 |
| #4 不变式版 | **去掉了 `x1` 的数值断言**，等于少一条数值守护（换成 4 条不变式）；在拿到 MATLAB 参考前，`x` 的取值不被守护 | 同上；K61 已登记，参考值到达后必须补回数值断言 |
| #4 未改 `fmincon.m` | 产品仍会返回"不可行点 + fval=0"，若上层（桌面/CLI）把 `fval` 展示成优化结果会误导用户 | 无代码回滚需求（未改实现）；建议 UI 侧遇 `exitflag<0` 时显式提示 |
| #3 未改布局 | 测试保持红，门槛统计里需要按 `KNOWN-K13` 单列，否则会被读成"新红点" | 无（未改） |

---

## 7 本轮未做（避免越权）

- 未改任何内核 crate（`tl-types`/`tl-linalg`/`tl-kernel`/`third_party/runmat`）。
- 未改 `fmincon.m`、`ga.m`、`simulannealbnd.m`、`particleswarm.m`、`patternsearch.m` 的实现。
- 未改 `toolbox/optim_batch/` 的目录布局（K13 缓解需裁决，见 3.5）。
- 未动任何容差以求绿（`anti_cheat` 的 `0.1`、`kaiserord` 的 `1e-9`、`d2d` 的 `1e-4` 全部原样）。

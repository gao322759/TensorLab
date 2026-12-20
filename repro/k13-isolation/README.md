# K13 隔离交付实验：`quadprog` 能不能放进独立顶级目录？

> 结论先行：**能**。目录级污染的计数是**按目录**的，跨目录不累加。把 `quadprog` 交付到
> 独立顶级目录 `toolbox/optim_quadprog/`（与 `toolbox/optim_fmincon/`、`toolbox/optim_lsqlin/`
> 同级平铺）后，`toolbox/optimization/`（`fminsearch` + `lsqnonneg` = 2 个定义）与新目录
> （`quadprog` + 同文件局部 helper = 2 个定义）互不影响：`fminsearch` 正常收敛，
> `quadprog` 正常调用。**禁止**把 `quadprog.m` 放回 `toolbox/optimization/`（4 个定义 → 立即失败）。
>
> 本目录**不是** `quadprog` 交付物：`optim_quadprog/quadprog.m` 只是形态夹具（公开函数 +
> 同文件局部函数 = 2 个定义）。任务只做调查与最小复现，实现留给下一波。

## 一、目录内容

```text
repro/k13-isolation/
  repro.sh                    # 实验矩阵：默认跑 Rust canary；--cli 用已构建 CLI 跑等价矩阵
  optim_quadprog/quadprog.m   # 模拟"独立顶级包目录"的夹具（2 个语义定义，数值只用无约束步）
```

真正的断言在 Rust 侧：`crates/tl-kernel/tests/k13_isolation_canary.rs`（每个用例独立
`RunMatSession`，不挂 toolbox，只改变"同一目录里有几个语义函数定义"这一个变量）。
缺陷存在性的老看门狗仍是 `crates/tl-kernel/tests/kernel_canaries.rs::k13_*`。

## 二、怎么跑

```bash
# 1) Rust canary（权威层，6 个测试：对照 / 阈值 / 收窄 / 静默错值 / 跨目录隔离 / 交付布局）
cargo test -p tl-kernel --test k13_isolation_canary -- --nocapture

# 2) 连续 3 次逐行对比（验收用，结果须一致）
bash repro/k13-isolation/repro.sh --repeat 3

# 3) 不编译 Rust 侧：用已构建的 CLI 跑同一批布局
bash repro/k13-isolation/repro.sh --cli --repeat 3     # EXE=path/to/tensorlab.exe 可覆盖
```

## 三、实测矩阵（2026-11-14，RunMat 0.6.2 / `CompatMode::Matlab`；`--cli` 连续 3 次逐行一致）

调用统一为：`[x, f] = fminsearch(@(v) v(1)^2 + v(2)^2, [1 2])` → 期望 `f = 5`。

| 用例 | 同目录语义定义 | 结果 |
|---|---|---|
| 受害者单独 | 1 | ✅ `f = 5` |
| 受害者 + 单函数文件 | 2 | ✅ `f = 5` |
| 受害者 + 无局部 helper 的 `quadprog` | 2 | ✅ `f = 5` |
| 受害者 + 3 个单函数文件 | 3 | ❌ `Not enough input arguments` |
| 受害者 + `quadprog`（公开 + 局部） | 3 | ❌ `Not enough input arguments` |
| 受害者 + 带 `arguments` 块的污染者 | 3 | ❌ 同上（污染者形态无关） |
| `arguments` 版受害者 + `quadprog` | 3 | ❌ 同上（受害者形态无关） |
| 受害者 + 局部 helper 从未被调用 | 3 | ❌ 同上（调用关系无关） |
| 受害者 + 改名为 `zzz.m` / `aaa.m` | 3 | ❌ 同上（文件名无关） |
| 受害者 + `tri.m`（单文件 3 定义） | 4 | ⚠️ **静默错值**：无报错，`f = 3` |
| 受害者目录 + 2 个污染者目录（含 3 定义目录） | 1 / 2 / 3 | ✅ `f = 5`（计数不跨目录） |
| **真实 `toolbox/optimization`（2）+ 独立 `optim_quadprog/`（2）** | 2 / 2 | ✅ `fminsearch` 解 (1,2)、`quadprog` = (1.5, 2.5) |
| 坏布局：`quadprog.m` 塞回 `optimization/` | 4 | ❌ `fminsearch` 报 `Not enough input arguments` |

## 四、触发条件（收窄后的结论）

1. **触发量**：同一目录下**语义函数定义数 ≥ 3**。2 个正常；3/4 个必错（不是"恰好 3 个"）。
   计的是**定义数**而不是文件数（3 个单函数文件同样触发）。
2. **无关因素**：文件名、文件个数、是否写 `arguments` 块、公开函数是否调用同文件局部函数。
3. **受影响的操作**：文件函数内的**函数句柄调用**（`fun(x)`，含 `fminsearch`/`fmincon`
   这类回调型 API）。直接按名字调用同目录函数不受影响。
4. **症状**：错绑到 2 参数兄弟 → `Not enough input arguments`；错绑到含切片赋值的函数 →
   `shape mismatch for slice assign`；错绑到 1 参数兄弟 → **静默返回错误数值**（最危险）。
5. **作用域**：计数**按目录**，跨目录不累加 —— 这是隔离交付可行的根因。

## 五、给交付的建议

- ✅ **目标目录**：`toolbox/optim_quadprog/quadprog.m`（一个文件 + 至多一个同文件局部 helper）。
  `Engine::mount_toolbox` 会递归枚举 `toolbox/*` 并逐目录 `addpath`，新增顶级目录**零代码改动**。
- ⚠️ **目录预算**：该目录必须长期保持 **≤ 2 个语义函数定义**。多个新函数请各自独立成目录
  （沿用 `optim_*` 平铺惯例），不要往同一目录堆。
- ❌ **禁止**：合回 `toolbox/optimization/`（2 + 2 = 4 定义 → `fminsearch` 立即失败，v0.2 正是
  因此撤回 `quadprog`）。
- 🔁 **回归**：交付后跑 `cargo test -p tl-kernel --test k13_isolation_canary` 与
  `kernel_canaries` 的 K13 用例，并复测 `fminsearch` 的 demo 用法。
- ⬆️ **上游**：一旦 RunMat 修好目录级解析，本目录的隔离就不再需要——canary 会主动失败提醒，
  届时删除 `repro/k13-isolation/`、把 `quadprog.m` 合回 `toolbox/optimization/`、把断言从
  "缺陷仍在"改为"正常返回"。issue 草稿见 `repro/README.md`（待提交）。

# 数值迭代求解支撑包（Numerics）

> 对标 **MATLAB R2026a — base MATLAB 的迭代线性求解器**（`gmres`/`pcg` 属 base MATLAB，不在任何带许可证的工具箱内），
> 外加 1 个 TensorLab 专属函数 `btri`（MATLAB 无对应实现）。
> `category` = `"numerics"`。**定位：`+sicpvt` 的线性求解后端支撑包**，不是独立的 MATLAB 产品对标。
> 由 [plan.md](../../plan.md) 2.2（稀疏线性求解）的 **M 侧通道**交付：宿主 `Command` 注册 API 受 K12 阻塞，
> 算法先以纯 m-script 落地，内核侧 Rust 稀疏核心另批跟进。

## 一、范围与目标

涵盖：**稠密**矩阵上的 Krylov 迭代求解（重启 GMRES、共轭梯度 CG）与结构化**块三对角直接解**（块 Thomas，`btri`）。

- **生产用途**：`+sicpvt` 传质/热求解后端开关 `p.transport.linear_solver = 'direct' | 'btri' | 'gmres'`
  （`toolbox/+sicpvt/+thermo/params.m`）。`btri` 走 `solve_species` 的 5 点 FVM 块三对角直解
  （`nb = nz`、每块 `q = nr`，列主序未知量排序），定位为 xlarge 档（36×48）稠密分解 `O(N³)` 不可扩展时的精确解；
  `gmres` 走 Picard 外层热启动（`solve_transport` → `opts.x0` → `gmres` 第 6 形参）。
- **稠密装配阻塞项**：`sparse` 存储 / `sparse()`/`full()`/`nnz()` / 稀疏 `mldivide` 特化 / 预条件子是内核项
  （[plan.md](../../plan.md) 2.2：RunMat 0.6.2 无脚本层稀疏构造路径，且宿主内置注册受 [gaps.md](../gaps.md) K12 阻塞）。
  因此本包所有求解器**只接受稠密全集矩阵**，实用规模为「几千未知量」量级（基向量存储 `O(N·restart)`、
  matvec `O(N²)`）；当前最大实测工况 36×48 = 1728 未知量的单 species 解。
- **不做**（➖）：预条件子（ILU(0)/AMG/用户传入 `M`）、矩阵自由形式的 `A(x)` 回调、复数系统特化、GPU 路径、
  `gmres`/`pcg` 的 MATLAB 预条件子形参位。缺口见 §三。

## 二、函数清单

状态图例同 [README.md](README.md) §四：✅ 已实现且有测试 · 🟡 部分实现 · ⬜ 计划中 · ➖ 明确不做。

### 直接解（结构化）

| 函数 | 签名 | 语义要点 | R2026a 对标状态 |
|------|------|----------|----------------|
| `btri` | `x = btri(A,b,nb)` | 块三对角直接解（块 Thomas）：`A` 为 `N×N`、分 `nb` 个 `q = N/nb` 维对角块，前向消元 `S_i = C_i − E_i S_{i−1}⁻¹ F_{i−1}` + 回代；**无收敛参数**（算术顺序与稠密 `\` 不同，结果一致） | ➖ **TensorLab 专属**（MATLAB 无对应实现，白盒判 SKIP）；✅ v0.4 已交付 `toolbox/numerics_btri/btri.m` |

### 迭代解（Krylov）

| 函数 | 签名 | 语义要点 | R2026a 对标状态 |
|------|------|----------|----------------|
| `gmres` | `[x,flag,relres,iter] = gmres(A,b[,restart[,tol[,maxit[,x0]]]])` | 重启 GMRES：修正 Gram–Schmidt 正交化 + 逐周期 Hessenberg 最小二乘，无预条件 | 🟡 数值 / `flag` / `iter` 与 R2026a 逐例一致；**第 6 形参是 `x0`（热启动），MATLAB 同位是预条件子 `M1`** → 该例判 WARN；无预条件子 |
| `pcg` | `[x,flag,relres,iter] = pcg(A,b[,tol[,maxit[,x0]]])` | 共轭梯度（要求 SPD；`p'Ap ≤ 0` → `flag=2`），无预条件 | 🟡 数值 / `flag` / `iter` 与 R2026a 逐例一致；**第 5 形参是 `x0`（热启动），MATLAB 同位是 `M`**；无预条件子 |

参数默认值与输出语义（与源码一致，未实现的选项不列出）：

| 项 | `gmres` | `pcg` |
|----|---------|-------|
| `restart` | 默认 `N`，夹取到 `[1,N]` | — |
| `tol` | 默认 `1e-6` | 默认 `1e-6` |
| `maxit` | 默认 `ceil(N/restart)`（**周期数**，非内迭代数） | 默认 `N`（迭代数） |
| `x0` | 默认零向量，`reshape(x0,N,1)` | 同左 |
| `flag` | `0` 收敛 / `1` 周期数用尽 / `2` breakdown（不变子空间但未达 `tol`） | `0` 收敛 / `1` `maxit` 用尽 / `2` `p'Ap ≤ 0` 或残差塌缩 |
| `relres` | `‖b − A x‖₂ / ‖b‖₂`（最终） | 同左 |
| `iter` | `[周期数, 内迭代总数]`（跨周期累加；单周期时与 MATLAB 的「末周期内迭代数」一致） | 迭代计数（标量） |
| `b = 0` | 直接 `x = 0`、`flag = 0`、`relres = 0` | 同左 |
| 错误（`tl:numerics`） | 非方阵 / `numel(b) ≠ N` | 同左 |

> `x0` 的形参位是**有意的语义差异**（MATLAB 在该位放预条件子）。`+sicpvt` 依赖这一位做 Picard 热启动；
> 白盒用例把「6 形参」场景单列为 WARN 并记录原因，而不是伪造一个不存在的预条件子接口。

## 三、实现清单（缺口）

v0.4 已交付（2026-11-04，K12 阻塞下的 M 侧通道）：

1. `toolbox/numerics_gmres/gmres.m` — 重启 GMRES，MATLAB 兼容签名 + `x0` 热启动；
2. `toolbox/numerics_pcg/pcg.m` — 共轭梯度（SPD）；
3. `toolbox/numerics_btri/btri.m` — 块三对角直解，`+sicpvt` 传质/热后端可直接路由；
4. `+sicpvt` 接入：`transport.linear_solver` 三档后端 + `gmres_tol`/`gmres_restart` 参数 + xlarge 网格档。

仍缺（诚实清单）：

1. **稀疏存储与稀疏 `mldivide`**：`sparse`/`nnz`/`full` 与 CSR 特化路径、稀疏 `gmres`/`pcg` 注册 → [plan.md](../../plan.md) 2.2（K12 未解除）。
   当前稠密装配是规模上限的唯一原因。
2. **预条件子**：ILU(0)/AMG 与 MATLAB `M1`/`M2` 形参位未实现；形参位让给 `x0`（生产热启动收益更高）。
3. **`btri` 的退化块**：`nb = N`（`q = 1`）不可用——RunMat 0.6.2 标量不是张量（K2），1×1 块经 `inv`/切片读后
   退化为标量，无法参与块区间读写。生产路径 `nb = nz`、`q = nr > 1` 不受影响。
4. **不做**（➖）：矩阵自由 `A(x)`、复数系统特化、GPU、`gmres` 的 `restart` 自动重启策略（固定周期）。

## 四、实现笔记（clean-room 出处）

| 算法 | 参考出处 |
|------|----------|
| 块三对角消元（块 Thomas） | Golub & Van Loan, *Matrix Computations*, 4th ed., §4.5（块三对角分解/消元）；L. H. Thomas, *Watson Scientific Computing Laboratory*, 1949（三对角算法原始文献） |
| 重启 GMRES | Saad & Schultz, *SIAM J. Sci. Stat. Comput.* 7(3), 856–869, 1986 |
| GMRES 逐周期最小二乘（Hessenberg） | Saad, *Iterative Methods for Sparse Linear Systems*, 2nd ed., ch. 6 |
| 修正 Gram–Schmidt 正交化 | Saad ch. 6；Golub & Van Loan §5.2 |
| 共轭梯度 | Hestenes & Stiefel, *J. Research NBS* 49, 409–436, 1952；Saad ch. 9 |
| 相对残差停止准则 `‖r_k‖/‖b‖ ≤ tol` | Saad ch. 3 |

### RunMat 0.6.2 内核约束（K20–K27）的规避手法

本包全部代码运行在文件函数上下文（[gaps.md](../gaps.md) K20–K27），实现只使用**已验证安全的语法子集**：

| 内核限制 | 规避写法（本包实际代码） |
|----------|--------------------------|
| **K26** 转置结果的二维索引读取越界（`V = v1'; V(idx,:)`） | 用 `reshape(v, 1, n)` 物化代替 `v'`；Krylov 基与 Hessenberg 行全部以行主序存 |
| **K27** 列向量 1-D 区间读取归一化为行 / 竖 concat 后读取报 `cannot convert Tensor to f64` | Krylov 基用**一个长行向量 + 横向 concat**（`Vc = [Vc, wr]`）；每次 matvec 前 `reshape(vj, n, 1)` 物化；`btri` 的右端块同样 reshape 成列再左乘 |
| **K24** 文件函数内循环花括号生长被编译期拒绝 | 用**行块堆叠矩阵**代替 cell：`Hrows = [Hrows; hrow]`、`IS = [IS; Ti]`、`G = [G; gi']` |
| **K22** 循环内 struct 字段值的索引存储失败 | 本包不累积 struct；基/残差/块逆全为数值矩阵 |
| **K20** 文件函数内 `max(向量, 标量)` 被降维解释 | 不使用 `max(x,c)`；`restart` 夹取用比较 + `if`（`restart < 1` / `restart > n`） |
| **K21** 布尔/字符与字面量比较强转 `f64` 失败 | 不做 bool/char 比较，只用数值比较 |
| **K2** 标量不是张量（对标脚本的 `v = x(:)` 协议） | 用例内把 `flag`/`relres`（`pcg` 另含 `iter`）合成为 `fs = [flag,relres]` 再比对；`btri` 不支持 `q = 1` 退化块 |
| K23 / K25 / K32 字段+区间切片、包调用返回值降级 | 本包无 struct 字段切片、无包调用（纯函数文件） |

**数值陷阱**：

- `btri` 返回 **`1×N` 行向量**（K27 约束下的行主序回代），调用侧必须 `reshape` 成列
  （`+sicpvt/+transport/solve_species.m` 用 `reshape(xs, nr, nz)`）。`nb` 不整除 `N` 时报错；块内矩阵奇异由 `inv` 报错，无最小二乘回退。
- `gmres` 的周期子问题解为正规方程 `y = (Hrows·Hrows') \ (Hrows·βe₁)`（K26 约束下避免 Givens 索引存储）。
  该式把条件数平方：白盒 `1e-12` 用例仍 PASS，但 `tol` 不建议低于 `1e-12` 量级（Givens QR 形式在极端病态下更稳）。
- `gmres` happy breakdown 判据为 `‖w‖ ≤ 1e-14·(1+β)`：命中且未达 `tol` 时 `flag = 2`（不变子空间，非发散）。
- `gmres` 的 `iter` 第二项是**跨周期内迭代总数**（源码 `inner_used` 累加不重置），与 MATLAB「末周期内迭代数」仅在单周期时相同；
  gmres 的全部白盒用例（含 `restart = 3`、`maxit = 20` 的热启动例）都在单周期内收敛（`iter = [1,k]`），故逐值可比。
- `pcg` 要求 SPD；`p'Ap ≤ 0` 置 `flag = 2` 且**不抛错**；停滞保护只在 `rho ≤ 0` 时生效，其余停滞由 `maxit` 兜底。

## 五、验收

- **白盒（MATLAB R2026a 逐例对比）**：`node tests/toolbox_compare.mjs --category numerics`
  ——用例文件名 [`tests/toolbox_cases/numerics.json`](../../tests/toolbox_cases/numerics.json)，
  每函数 3 正常 + 2 临界 + 2 异常（共 21 例）。2026-11-15 实测：**15 PASS / 0 FAIL / 1 WARN / 5 SKIP**
  （btri 因 MATLAB 无对应实现按 guide §0.2 判 SKIP，用例自带解析解断言 `b = A·xe ⇒ x = xe`；
  WARN 为 `gmres` 第 6 形参 `x0` 对 MATLAB `M1`，预期差异）。
- **端到端（真实负载）**：`tensorlab run tests/sicpvt/stage17_sparse.m`（2026-11-15 实测 STAGE17 PASS）：
  SPD 系统 `gmres` relres 0 / `pcg` relerr 2.5e-11、`btri` 对稠密 `\` 差 1.24e-13、
  sicpvt standard 网格 `btri` 后端漂移 `Vg 1.3e-7 / S 2.1e-8`、xlarge 36×48 单 species `btri` 解收敛。
- **内核约束回归**：`cargo test -p tl-kernel --test kernel_canaries`（2026-11-15 实测 13 passed / 0 failed；
  其中 K20–K27 8 条为本包的关键约束，其余为 K13–K17 目录污染与闭包/切片回归）。

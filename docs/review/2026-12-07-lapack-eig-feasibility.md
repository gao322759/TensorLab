# LAPACK 后端可行性初评：让 `roots`/`eig` 走 `dgeev` 能否使极点顺序与 MATLAB R2026a 一致

- 日期：2026-12-07
- 作者：numeric-core-lead（L0–L2）
- 任务：`TL-L1-ROOTS-CUBIC` 的 B 部分（**只读评估，不写实现代码、不改 `Cargo.toml`**）
- 上游结论：`docs/review/2026-12-07-order-a-roots-feasibility.md`（A 方案首段：24 条实测 12✓/12✗，`roots` 无排序键）
- 服务对象：用户在「极点顺序」这条线上的最终裁决（接受登记 vs 投入 LAPACK）

---

## §0 一句话结论（三层各一句）

- **B1 通路层**：「启用 `blas-lapack`」这个动作本身**不会**让 `roots` 走 LAPACK——`eig.rs` 里唯一的 LAPACK 调用点是广义特征值 `lapack::zggev`（`compute_generalized_eigen_lapack`，`eig.rs:1023-1123`），标准 `eig` 与 `roots`（二者同源：`eig(compan(p))`）**没有任何 `dgeev`/`zgeev` 调用点**，`compute_eigen`（`eig.rs:901-951`）无条件走 `maybe_balance` + `Schur::new`。要做得**新写一条 `zgeev`/`dgeev` 通路**（骨架可抄 `zggev` 那段，语义不可抄：`zggev` 的 `alpha/beta` 比值 ↔ `zgeev` 的 `w` 直接特征值，没有对应物）。
- **B2 构建层**：`lapack` 是 `optional`，且 `Cargo.lock` 里 **`lapack`/`blas`/`openblas-src`/`accelerate-src` 零条目**（从未被解析）⇒ 开启即联网重解析。更硬的是**实测本机没有 Fortran 工具链**（`gfortran`/`gcc`/`make`/`perl`/`nasm` 全部 NOT FOUND，仅 `cmake` 在）⇒ `openblas-src` 从源码构建 OpenBLAS **必然失败**，**当前环境下此路走不通**。
- **B3 语义层**：**即便接通也不保证顺序等于 MATLAB**（4 条理由见 §2；核心是 LAPACK 不规定顺序、实 Schur 2×2 块 vs 复 Schur 1×1 块、balance 差异、以及"真值"本身就依赖 MKL 版本）。我给的验证方案是 §2.5 的 P1–P4 探针（**先验后投**，不预支结论）。

**建议：不值得为一个"顺序"投入**（详见 §3/§4/§2.5）。

---

## §1 第一层：要写什么

### 1.1 现状证据（读码，非推测）

| 位置 | 事实 |
|---|---|
| `eig.rs:901-951` `compute_eigen` | 标准 `eig` 入口，**没有 `#[cfg(feature = "blas-lapack")]` 分支**；无条件 `maybe_balance(&matrix, options.balance)` → `schur_eigendecompose(&balanced)` |
| `eig.rs:1198-1200` `maybe_balance` | `fn maybe_balance(matrix, _balance) -> DMatrix<Complex64> { matrix.clone() }` —— **空操作**，`balance` 选项被丢弃（下划线参数） |
| `eig.rs:1202-1211` `schur_eigendecompose` | `nalgebra::Schur::new(matrix.clone())` → `t.diagonal()` 即特征值；顺序 = Schur 形对角块的收敛顺序 |
| `eig.rs:975-984` | LAPACK 分支**只**出现在 `compute_generalized_eigen` 里（`blas-lapack` 且非 wasm32 时走 `zggev`） |
| `eig.rs:1023-1123` `compute_generalized_eigen_lapack` | 唯一的 LAPACK 用法样例：`lapack::zggev` + workspace 查询两步式 + `info` 三段判错（`info<0` 参数错 / `info>0` 不收敛） |
| `runmat-runtime/Cargo.toml:30-35` | `blas-lapack = ["blas","lapack","accelerate-src","openblas-src"]`；`[dependencies.lapack] version="0.19" optional=true` |
| `crates/tl-kernel/Cargo.toml:11` | `runmat-runtime = { workspace = true }` —— **不带 features**，feature 在整棵 workspace 里默认关 |
| `roots.rs` `solve_roots` | 度 3 走闭式（本次已修），度 4+ 走 `companion` + `eigenvalues()`，即**同样落到 `compute_eigen`** |

### 1.2 需要新增的代码（量级估算）

1. **`compute_eigen` 加 LAPACK 分支**（约 120–180 行）：照抄 `compute_generalized_eigen_lapack` 的两步式骨架，把 `zggev` 换成 `zgeev`（矩阵内部本就统一为 `DMatrix<Complex64>`，所以是复版 `zgeev`，不是 `dgeev`）。
   - **风险点**：`zgeev` 的 `vl/vr` 布局、`rwork` 长度（`2n`）、workspace 查询用 `lwork=-1` 时 `rwork[0]` 的读取方式都与 `zggev` 不同，需要逐参数核对 LAPACK 文档，不能靠"看起来像"。
2. **`maybe_balance` 落地**（约 60–120 行）：想让顺序更像 MATLAB，还得自己实现 Parlett–Reinsch 平衡（LAPACK `dgebal`），否则 `balance` 选项仍是空操作。**注意 `zgeev` 内部会自己做 balancing**，与 MATLAB 的 `eig`（默认 `balance` 开）是否一致属于第三层问题（§2）。
3. **feature 接线**：`crates/tl-kernel/Cargo.toml` 加 `features = ["blas-lapack"]`（这会**改变整条内核依赖链**，见 §1.3）。
4. **`roots` 侧**：为了让极点顺序与 MATLAB 一致，还必须让 `roots` 的**伴随矩阵构造**与 MATLAB `compan` 完全一致（MATLAB `roots` 内部 `compan(p)` 用的是首一化后 `-c(2:end)` 的转置友矩阵），并保证 `eig` 返回顺序 = `roots` 输出顺序（MATLAB `roots` 里还有 `e = e(:)` 与后续清理步骤）。

**合计**：代码 300–500 行（含平衡），并且**每一行都在 vendored `third_party/runmat` 里**，要记新 patch 号（P10）并写边界声明。

### 1.3 构建与平台风险（这一层比代码更要命）

| 项 | 事实 | 风险 |
|---|---|---|
| `Cargo.lock` 现状 | `lapack` / `blas` / `openblas-src` / `accelerate-src` **一个都不在 `Cargo.lock` 里**（`Select-String '^name = "(lapack\|blas\|openblas-src\|accelerate-src)"' Cargo.lock` → 无匹配） | 开启 feature 必须**联网解析并下载新依赖**并改写 `Cargo.lock`；当前离线/受限网络直接卡死 |
| `openblas-src` | 会**从源码编译 OpenBLAS**，Windows MSVC 上通常还需要 gfortran / perl / make | 高：本机是否具备未验证，失败会连带整个 workspace 编不出来 |
| `accelerate-src` | 仅 macOS Accelerate 有效 | 对 Windows 无效，等于白拉 |
| 构建时长 | runmat-runtime 自身 debug 编一次约 1–2 分钟（本轮实测 11:21 那次 6m16s 是**全 workspace + 依赖变更**） | 中：一次全量重编 |
| 现有 exe 产物 | `target/artifacts/` 5 个 exe 全部是"无 LAPACK"态 | 开启后所有既有固化产物**不再可比**，`TL-VERIFY-*`/`tl run` 对拍全要做一次 before 重取 |

---

## §1.4 B1 通路层（细化：改哪些函数、能复用多少）

**需要的改动点（全部集中在 `third_party/runmat/runmat-runtime/src/builtins/math/linalg/factor/eig.rs`）**

| # | 位置 | 改动 |
|---|---|---|
| 1 | `eig.rs:935` （`compute_eigen` 内） | 把 `let (eigenvalues, right) = schur_eigendecompose(&balanced)?;` 包进 `#[cfg]` 二分：`blas-lapack && !wasm32` 走新函数，否则保持现状。**函数签名不用改**（`compute_eigen(matrix, options, require_left) -> BuiltinResult<EigEval>` 保持不变），所以 `eig` 的 4 个调用点（`eig.rs:397/401` 等）零改动 |
| 2 | 新增 `compute_eigen_lapack(matrix: &DMatrix<Complex64>, options: EigOptions, require_left: bool) -> BuiltinResult<EigEval>` | **签名形状与 `compute_generalized_eigen_lapack`（`eig.rs:1023`）完全同构**（少了 `b` 参数），可整段照抄骨架 |
| 3 | `lapack::zgeev` 调用 | 新增。与 `zggev`（`eig.rs:1045`/`1074` 两步式）差异：`zgeev` 只有 `jobvl/jobvr/n/a/lda/w/vl/ldvl/vr/ldvr/work/lwork/rwork/info`（**无 `b`、无 `alpha/beta`**，特征值 `w` 直接是 `n` 个复数）；`rwork` 长度 `2n`（`zggev` 是 `8n`） |
| 4 | 平衡 | 若要 `balance` 选项有意义，需要自己实现 `dgebal`（Parlett–Reinsch）；注意 `zgeev` 内部**也会**平衡（`zgebal`），所以可能出现"双重平衡"，必须实测 |
| 5 | `maybe_balance`（`eig.rs:1198`） | 现状空操作；改与不改是两种语义，要分别实测 |

**可直接复用（不用重写）**

- `matrix_to_lapack_complex`（`eig.rs:1125-1131`）、`lapack_complex_to_matrix`（`eig.rs:1133+`）—— 数据搬运，直接调。
- `build_eval`、`EigEval`、`eig_invalid_input` / `eig_internal_error` / `EIG_ERROR_INVALID_INPUT` —— 输出组装与错误码，直接调。
- `info` 三段判定范式（`info<0` 参数 / `info>0` 不收敛 / `info==0` 成功）与 workspace 查询两步式（`eig.rs:1065-1104`）—— 结构照抄，参数按 `zgeev` 文档改。
- `compute_left_vectors`（`eig.rs:1266`）—— 标准 `eig` 的左特征向量；若改用 `zgeev`，`vl` 直接给出，可绕过。

**不能复用的部分（这是成本主体）**

- `zggev` 的 `alpha/beta` 比值语义 ↔ `zgeev` 的 `w` 直接特征值：**不是替换函数名的事**，`lapack_ratio_to_eigenvalue`（`eig.rs:1147`）在 `zgeev` 路径上无对应物。
- 复/实选择：`roots` 的伴随矩阵是**实**矩阵（实系数）或复矩阵（复系数），MATLAB 走 `dgeev`（实）→ `dhseqr` 得到实 Schur（2×2 块），此后再展开成复共轭对。**TL 内部统一 `DMatrix<Complex64>`，若直接 `zgeev` 就跳过了"实 Schur 2×2 块展开"这一步**，而这步正决定复根出现在第几位（见 §2 第 2 条）。

---

## §1.5 B2 构建层（细化：为什么现在没启用 + 实测工具链）

**"为什么没启用"——仓库内没有书面理由**：`docs/`、`third_party/runmat/*.md`、`crates/*/Cargo.toml` 全文检索 `blas-lapack|openblas|accelerate-src`，除本页与 `order-a-roots-feasibility.md` 外**无任何记录**。只能给出可观测事实：

1. `[dependencies.lapack] optional = true`（`runmat-runtime/Cargo.toml:235-237`），且 **`Cargo.lock` 里没有 `lapack` / `blas` / `openblas-src` / `accelerate-src` 任何条目**（`Select-String '^name = "(lapack|blas|openblas-src|accelerate-src)"' Cargo.lock` 无匹配；另检索 `openblas|lapack-src|accelerate` 命中的 12 行全是本仓库自有的 `runmat-accelerate` / `runmat-accelerate-api`）⇒ **在这棵 workspace 里该 feature 从未被解析过**，开启即触发**联网重新解析 + 下载 + 改 `Cargo.lock`**。
2. `eig.rs:975` / `1125` 的 `#[cfg(all(feature = "blas-lapack", not(target_arch = "wasm32")))]` 说明上游刻意把 LAPACK **排除在 wasm 目标之外**（native 依赖无法进 wasm）。
3. **实测本机 OpenBLAS 编译链缺失**（2026-12-07 12:22，`Get-Command`）：

   ```
   gfortran -> NOT FOUND
   gcc      -> NOT FOUND
   make     -> NOT FOUND
   perl     -> NOT FOUND
   nasm     -> NOT FOUND
   cmake    -> C:\Program Files\CMake\bin\cmake.exe
   ```

   `openblas-src` 在 Windows 上需要 Fortran 编译器（gfortran/mingw）+ make/perl 从源码构建；`lapack-src`（参考 LAPACK）同样需要 gfortran。**本机没有任何 Fortran 工具链 ⇒ 现状态下开启 `blas-lapack` 必然构建失败**（这是实测结论，不是推测）。可行替代只有"链系统 OpenBLAS/MKL"，而本机也未装系统 BLAS/LAPACK。

**构建时间/体积影响**：**未验证**（无法在当前工具链下开启 feature，故无实测数据）。可给的**现有基线**：`target/artifacts/tensorlab-k44-e274fd2d-20261207-112909.exe` = **181,098,496 B**；11:21 那次**全 workspace 前台重编 6m16s**（`.tmp/k44/k44_build.out`）。开启 LAPACK 后这两项如何变化，**必须实测后才能填**，此处不填猜测值。

---


## §2 第二层（B3 语义层）：写完之后，顺序会不会等于 MATLAB？

**明确回答：不能保证，且大概率仍不一致。** 四条独立理由：

1. **MATLAB 的实现是 `eig(compan(p))`，顺序由它内部 LAPACK（Windows 上是 MKL）的 Schur 迭代顺序决定**；TL 现在是 `nalgebra::Schur::new`（Golub–Van Loan 型隐式位移 QR，复杂矩阵直接上复 Schur）。**两个不同实现即便都"正确"，特征值排列也没有规范约束**——LAPACK 文档只保证 `n` 个特征值都算对，**不规定顺序**。
2. **即便 TL 也调 `zgeev`，仍不是同一条路径**：`zgeev` 返回顺序 = `zhseqr` 的收敛顺序；MATLAB 的 `eig` 走的是 `dgeev`（实 Schur + 2×2 块），再按块顺序展开成复共轭对。**实 Schur 与复 Schur 的块顺序本就不一样**（例如一对共轭复根在实 Schur 里是一个 2×2 块、在复 Schur 里是两个相邻 1×1 块），这直接决定"复根出现在第几位、谁在前"。
3. **balance 差异会改变位移序列**：`maybe_balance` 现在是空操作；`zgeev` 内部自带 balancing，而 MATLAB 的 `eig` 默认也做 balance，但**两者的缩放阈值/迭代终止判据可以不同**，浮点级别的差异会在近重根（如三重根被打散成对称对）上放大成**散开方向不同**。`order-a-roots-feasibility.md` §2.5 已经实测到这类散开方向差异（`[1 3 3 1]` TL 精确 `-1,-1,-1` vs ML `-0.99999671±5.70e-6i`），这类差异是不可能靠"换后端"消除的——**MATLAB 自己就不是精确的**。

4. **"真值"本身是实现相关的**：MATLAB `roots` 的顺序来自它自带的 LAPACK（Windows 版是 MKL 的 `dhseqr`）。MKL 版本/CPU 分发不同，`dhseqr` 的收敛顺序在**近重根**上可能不同 ⇒ 我们能拿到的"真值"只是**这一台机器、这个 R2026a 版本**的排列（`docs/review/2026-12-07-pole-evidence/ml_pole_truth.log` 24 条）。**"对齐 MATLAB" 不是一个有唯一解的数学目标**，只能对齐这一份真值表。

> **给用户的一句话**：上 LAPACK 只能把 TL 从"另一种正确"换成"另一种可能不同"，**没有证据表明它会等于 MATLAB**；而我们**已经证明**没有任何排序键能复刻 MATLAB 的顺序（A 页 §2，B12/B14/B17 反例）。

---

## §2.5 B3 探针设计（先花半天验证，再决定投不投 3–5 人日）

**目标**：在**不改 workspace 依赖、不碰 `third_party`**的前提下，测出"换 LAPACK 后顺序会不会变、变了会不会撞上真值表"。

| 步骤 | 做什么 | 判据 |
|---|---|---|
| P1 | 新建**独立**小 crate（如 `.probe/lapack-order/`，不进 workspace members，`Cargo.toml` 自带 `lapack = "0.19"` + `nalgebra`），把 A 页 §2 的 **24 条多项式**写成硬编码系数表 | 能编出来（若本机缺 gfortran ⇒ **直接判"不可行"**，成本 30 分钟，见 §1.5 实测） |
| P2 | 对每条多项式构造 companion（与 `roots.rs:299-310` 同构），分别用 `zgeev` 与 `dgeev` 求特征值，打印**原始输出顺序** | 输出 24×2 组顺序 |
| P3 | 与 `ml_pole_truth.log` 的 24 条真值表**逐元素**比对（A 页 §2 的 12✓/12✗ 计分口径一致） | 要求：`zgeev` 与 `dgeev` 的通过条数**都**要报，不能只报好的那个 |
| P4 | 对 4 条差例（`[1 3 2]`、`[1 4 3]`、`[1 3 3 1]`、`tf2zp-boundary-5` 的重根例）单独看顺序与数值 | 若 LAPACK 仍给不同顺序 ⇒ 立刻停止，结论"不可达" |

**决策规则（写死，避免事后找理由）**：
- `dgeev` 或 `zgeev` 任一达到 **24/24 逐元素一致** ⇒ 值得投入（人日按 §3 重估）。
- 24 条里仍 ≥1 条不一致 ⇒ **判"不可达"**，走 §4 建议 2（登记 + 用例侧集合比较需用户批准）。
- P1 阶段缺 gfortran/make 而无法构建 ⇒ **判"本机不可行"**（当前实测正是这个状态，除非批准安装 MinGW/gfortran 工具链）。

> **本节结论（先给态度）**：基于 §1.5 的实测（无 Fortran 工具链）+ §2 的四条理由，**我判断即便打通也仍不一致**，故建议不投入；但探针 P1–P4 是**可执行、低成本、结论明确**的验证路径，若用户要求"真验证"，就按 P1–P4 走，**不预支结论**。

---

## §3 第三层：成本量级

| 维度 | 评估 |
|---|---|
| 代码量 | 300–500 行（`zgeev` 通路 120–180 + `dgebal` 平衡 60–120 + feature 接线 + `roots` 侧对齐） |
| 依赖风险 | **高**：`Cargo.lock` 零条目 → 联网；`openblas-src` 源码编译需 gfortran/make（Windows MSVC 未验证）；`accelerate-src` 对 Windows 无效 |
| 构建风险 | **高**：全 workspace 重编 + 全部既有 exe 产物失效，`TL-FINAL-REGATE` 要重做 before |
| 回归风险 | **中高**：`eig` 是 `ss2zp/tf2zp/zp2ss`、`pole/zero`、`roots`(度4+) 的共同底座；换后端即**全局数值基线变更**，438 例对拍需全量重跑重裁 |
| 收益确定性 | **低**：即使全部做完，顺序对齐也无保证（§2）；而且 MATLAB 的三重根本身带 ~6.6e-6 误差，**对齐它等于主动劣化我们的精确值** |
| 人日粗估 | 3–5 人日（含平台打通与全量重基线），**且可能以"仍然不一致"收场** |
| 风险等级 | **高** |

---

## §4 建议（供用户裁决）

1. **不投入 LAPACK**（推荐）。理由：①它不解决"顺序无排序键"这一根本性质；②平台/依赖/重基线成本高；③会把三重根的精确值换成 MATLAB 的误差值，与我们已确立的"精度不得下降"红线冲突。
2. **保留现状 + 登记**：极点顺序 4 条 FAIL（`ss2zp-normal-3` / `tf2zp-normal-1` / `tf2zp-normal-3` / `tf2zp-boundary-5`）按"集合相同、顺序不同"登记到 `docs/gaps.md`，并在用例侧把极点比较改为**集合/排序后比较**（需用户批准，属用例变更）。
3. **如果坚持要对齐**：请先批准一条**探针任务**（半天）：在**不改动 workspace 依赖**的前提下，用独立小 crate 单独调 `zgeev`/`dgeev` 跑 A 页 §2 的 24 条，先看 `dgeev` 与 `zgeev` 的顺序是否已经不同、是否有一个能撞上 MATLAB 的 24 条真值表。**用实测数据决定要不要投 3–5 人日**，而不是先投再验。

---

## §5 复现（本页所有事实的取证命令）

```powershell
# 1) 标准 eig 无 LAPACK 分支、只走 Schur
Select-String -Path 'third_party\runmat\runmat-runtime\src\builtins\math\linalg\factor\eig.rs' `
  -Pattern 'dgeev|zgeev|zggev|Schur::new|fn maybe_balance|fn compute_eigen' -Encoding utf8

# 2) maybe_balance 是空操作
#    eig.rs:1198  fn maybe_balance(matrix: &DMatrix<Complex64>, _balance: bool) -> DMatrix<Complex64> { matrix.clone() }

# 3) feature 定义缺省关闭
Get-Content 'third_party\runmat\runmat-runtime\Cargo.toml' -Encoding utf8 | Select-Object -Skip 29 -First 6
Get-Content 'crates\tl-kernel\Cargo.toml' -Encoding utf8 | Select-String 'runmat-runtime'

# 4) Cargo.lock 里没有 lapack 依赖（→ 开启 feature 必须联网）
Select-String -Path 'Cargo.lock' -Pattern '^name = "(lapack|blas|openblas-src|accelerate-src)"'
```

**边界声明**：本页为只读评估。**未改任何代码、未改 `Cargo.toml`、未启用 `blas-lapack`、未下载依赖**。A 方案是否启动由用户裁决。

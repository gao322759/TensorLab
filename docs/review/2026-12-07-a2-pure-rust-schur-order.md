# A2 路径成本粗评：纯 Rust 自研「dgeev 等价链」以复刻 MATLAB 极点顺序

- 日期：2026-12-07
- 作者：numeric-core-lead（L0–L2）
- 任务：`TL-L1-ROOTS-CUBIC` 追加件 / `TL-ORDER-A-ROOTS` 的 A2 选项（**纯读码写作，未改任何代码**）
- 前置：`docs/review/2026-12-07-lapack-eig-feasibility.md`（B 页：本机无 Fortran 工具链，LAPACK 路走不通）
- 服务对象：用户在 A（真对齐）/ A′ / C 之间的最终裁决

---

## §0 结论（先给数）

A2 = **不引入 LAPACK，用纯 Rust 复刻「平衡 + Hessenberg + Francis 双步位移 QR + 实 2×2 块展开」这条链**。它分两档，成本差一个量级：

| 档次 | 覆盖范围 | 代码量 | 人日 | 依赖/工具链风险 | 落地位置 |
|---|---|---|---|---|---|
| **A2-lite** | **只让 `roots` 的特征值顺序**对上（这是 4 条 FAIL 的唯一诉求） | **150–250 行**（其中真正要写的 ≈60–120 行，其余是接线与判据） | **0.5–1** | **零**：不加依赖、不改 `Cargo.lock`、不要 Fortran | `third_party/runmat/runmat-runtime/.../poly/roots.rs`（vendor patch 新号 P10） |
| **A2-full** | 连 `eig` 的 `V`/`D` 输出、复系数矩阵、`balance` 选项一起覆盖，语义向 `dgeev` 看齐 | **800–1500 行** | **3–5** | 中（仍需自研实 Schur 特征向量回代与 2×2 块处理） | `runmat-runtime/.../linalg/factor/eig.rs` + 新模块（同样 vendor patch） |

**关键发现（这一条决定了 A2-lite 便宜）**：复刻顺序所需的四块料，**nalgebra 0.32.6 里已经有三块**，而且我核对到函数级：

1. **实 Schur（真实 2×2 块）+ 双步位移 QR**：`nalgebra-0.32.6/src/linalg/schur.rs:61` `Schur::new`；`:131` 注释即「Implicit double-shift QR method」；`:116` `Hessenberg::new_with_workspace`（先 Hessenberg 化）；`:340` `delimit_subproblem`（**从右下往上**收敛 ⇒ 顺序天然是"从最后一位往前定"）。
2. **2×2 块 → 共轭对展开**：`:406` / `:560` `complex_eigenvalues()`（`do_complex_eigenvalues`），`:418` `decompose_2x2` —— **这段正是 MATLAB/LAPACK 路径里决定"共轭对排第几"的那一步，已经现成**。
3. **平衡（≈ `dgebal`）**：`src/linalg/balancing.rs:14` `balance_parlett_reinsch` —— 现成的 Parlett–Reinsch。

**第四块（缺的）**是"实 Schur 的右/左特征向量回代"（`eig` 的 `V`、`V,D` 输出要用），但 **`roots` 不需要向量**——这正是 A2-lite 与 A2-full 的成本分界。

> ⚠️ **当前 TL 为什么顺序不同，一句话**：`roots.rs` 把所有系数升成 `Complex64` → `companion.eigenvalues()` → `compute_eigen` → `Schur::<Complex64>`（**复** Schur，1×1 块，无 2×2 展开、无平衡、无 `camax` 之外的缩放）。MATLAB 走的是**实** `dgeev`：`dgebal` → `dgehrd` → `dhseqr`（实 Schur，2×2 块）→ 块展开。**算法族不同，不是"实现精度不同"。**

---

## §1 规模（落地到文件）

**A2-lite（推荐先做的那档）**

| 改动 | 文件 | 行数 |
|---|---|---|
| 新增「实系数 → 实伴随矩阵 → 平衡 → 实 Schur → `complex_eigenvalues()`」求值函数 | `third_party/runmat/runmat-runtime/src/builtins/math/poly/roots.rs`（度 ≥2 的实系数分支；度 3 与度 4+ 共用同一条，故**顺手统一**了现在"度3闭式 / 度4+ Schur"的双轨） | 60–120 |
| 三角/边界处理（复系数 → 保留现有复 Schur 路径；全零/前导零已在 `solve_roots` 里处理） | 同上 | 20–40 |
| canary（24 条真值表逐元素 + 4 条差例 + 三重根精度不回退） | `crates/tl-kernel/tests/roots_order_24.rs`（新） | 80–120 |

**A2-full（只有在 A2-lite 24/24 或用户坚持 `eig` 也对齐时才做）**

| 改动 | 文件 | 行数 |
|---|---|---|
| 实 Schur 特征向量回代（2×2 块解耦，`dhseqr` 之后 `dtrevc` 等价物） | `.../linalg/factor/eig.rs` + 新模块 `eig/real_schur.rs` | 300–500 |
| `compute_eigen` 分流（实矩阵走实路径、复矩阵保留复路径）+ `balance` 选项真正生效 | `eig.rs:901-951`、`eig.rs:1198-1200` | 100–200 |
| 广义 `eig(A,B)` 不受影响（仍走 `zggev` 或 LU 变体）——**不动** | — | 0 |
| canary | `crates/tl-kernel/tests/eig_real_schur.rs` | 150–250 |

---

## §2 现成料 vs 缺什么（按 `nalgebra-0.32.6` 源码核对，路径见 §0）

| 环节 | LAPACK 对应 | nalgebra 0.32.6 有没有 | 说明 |
|---|---|---|---|
| 平衡 | `dgebal` | **有**：`linalg/balancing.rs:14 balance_parlett_reinsch` | **差异**：nalgebra 用 radix=2 + **2-范数**（源码注释写明 "with 2-norm"），LAPACK `dgebal` 用 **1-范数**（列/行绝对值之和）。⇒ 缩放因子 `f` 可能与 MATLAB 不同 ⇒ **近重根的散开方向仍可能不同**（风险见 §3） |
| Hessenberg 化 | `dgehrd` | **有**：`linalg/hessenberg.rs`（`Schur::do_decompose` 内 `:116` 直接调） | 相似变换用 Householder 反射，和 `dgehrd` 同族 |
| 实 Schur（双步位移 QR） | `dhseqr` | **有**：`Schur::<f64>::new`（`:61`，`:131` 注释 "Implicit double-shift QR"；`:340` 自底向上 deflation） | **差异**：eps 用 `T::RealField::default_epsilon()`（`:62`），`dhseqr` 用 `ulp*|h|` 的局部相对判据；`nalgebra` 还先做 `camax` 归一化（`:113-114`），LAPACK 不做 ⇒ **收敛判据不同 ⇒ 收敛顺序可能不同**（风险见 §3） |
| 2×2 块展开 | `dhseqr` 输出约定 + `dgeev` 里展开 | **有**：`Schur::complex_eigenvalues()`（`:406`/`:560`）、`decompose_2x2`（`:418`） | 这一块**白拿**，正是决定共轭对占位的核心 |
| 特征向量回代 | `dtrevc` / `dhgeqz` | **没有** | 只有 `roots` 不需要它；`eig` 要 `V` 就得自己写（A2-full 的主体） |
| 复数矩阵路径 | `zgeev` | 现有 `Schur::<Complex64>` 就是（当前 TL 用的） | A2-lite 保留它给复系数输入 |

---

## §4 最小实验（**先验后投**，不需要 Fortran、不需要改 workspace）

**探针**：新建独立 crate `.probe/schur-order/`（**不进 workspace members**，自带 `nalgebra = "0.32.6"`，注册表里已有缓存 ⇒ `cargo --offline` 可解析），把 `docs/review/2026-12-07-pole-order-4fail-evidence.md` §7.2 的 **24 条多项式**硬编码进去，对每一条跑三个变体：

| 变体 | 做法 | 期望 |
|---|---|---|
| V0（基线） | 复 Schur（现 TL 行为） | 应复现 A 页的 **12✓/12✗** |
| V1 | 实 Schur：`Schur::<f64>::new(compan)` → `complex_eigenvalues()` | 若顺序因此改善 ⇒ A2 有戏 |
| V2 | 实 Schur + `balance_parlett_reinsch` | 若 V2 仍不对 ⇒ **A2 也可判死**（说明瓶颈在 `dhseqr` 细节，非平衡） |

**判据（写死，防事后解释）**：
- **24/24 逐元素一致**（含 B12/B16/B17 重根被打散的**散开方向**、B13/B14 零根位置、B20 的 `2.359e-16` 实部噪声位）⇒ A2-lite 值得投，人日按 §0 表执行。
- **≥1 条不一致** ⇒ A2 判"不可达（纯 Rust 亦不可）"，与 B 页 §4 建议 2（登记 + 需用户批的用例侧集合比较）合并呈报。
- 附带**必查**：三重根精度不得回退（`roots([1 3 3 1])` 若走实 Schur 会变成 `-0.99999…±εi` 的对称对，**这正是 MATLAB 的行为、也是我们红线禁止的劣化**）⇒ 若 A2-lite 走全实 Schur 通路，**度 3 的 `Δ=0` 分支必须保留闭式精确解**（我这次已实现，`cubic_roots_real` 的 `Δ=0` 分支），即：**实 Schur 只接管"非退化"情形**。这一点是 A2-lite 与"像 MATLAB"之间的**根本冲突**，必须在裁决时明确取舍。

**成本**：探针本身 **~150 行 + 一次小 crate 编译（不碰 workspace target，除非共用 `target/`）**；半小时到 2 小时可出结果。

---

## §5 风险（A2 也可能 24/24 拿不到）

1. **收敛判据不同**：`nalgebra` 用统一 `default_epsilon()` + `camax` 预归一化，LAPACK `dhseqr` 用局部相对判据 ⇒ **deflation 时刻不同 ⇒ 顺序不同**。这是 A2 与 MATLAB 不一致的**首要来源**，且**无法通过调参保证一致**（调参只能碰运气）。
2. **平衡范数不同**：2-范数（nalgebra）vs 1-范数（`dgebal`）⇒ 缩放因子不同 ⇒ 近重根散开方向可能不同。
3. **MATLAB 的真值本身实现相关**：Windows 版 MATLAB 链的是 MKL，`dhseqr` 版本/CPU 分发不同可能给出不同排列（B 页 §2 第 4 条）。所谓"对齐"只能对齐 `ml_pole_truth.log` 这一份 24 条。
4. **红线冲突（最重要）**：走实 Schur 会让**三重根从精确 `-1,-1,-1` 变成 `-1±εi` 对称对**（MATLAB 也不精确，误差 ~6.6e-6）。**"像 MATLAB"与"精度不下降"在这条路径上不可同时满足**，必须二选一。

---

## §6 建议

1. **先跑 §4 探针（V0/V1/V2）**——成本 0.5–2 小时、零依赖风险、结论明确。**不要先投 A2-lite 的接线**。
2. 若 V2 达成 24/24 ⇒ 投 A2-lite（0.5–1 人日），并**保留度 3 判别式分支**以守住三重根精度（此时 24 条里 B5 那条会"不一致"，需用户明确"允许 B5 保持精确"——因为 MATLAB 那条本身就是错的）。
3. 若 V2 不到 24/24 ⇒ A、A2 两条纯代码路**同时判死**，呈报 C（登记 + 用例侧集合比较，需用户批用例变更）。
4. **不建议投 A2-full**：3–5 人日只换来 `eig` 的 `V` 也对齐，而 4 条 FAIL 全是 `roots` 极点的顺序问题，与 `V` 无关。

**一句话结论**：**A2 比 A 便宜一个数量级（0.5–1 人日 vs 3–5 人日 + 一条 Fortran 工具链），且零平台风险**；但它**同样不保证 24/24**，所以正确动作是**先花 0.5–2 小时跑探针再决定**，而不是直接投产。我不建议现在投 A2-lite 的接线。

---

## §7 复现（本页事实的取证命令）

```powershell
# 1) nalgebra 版本（已缓存，可 offline）
Select-String -Path 'Cargo.lock' -Pattern '^name = "nalgebra"' -Context 0,2

# 2) 实 Schur / 双步位移 QR / 2x2 展开 / 平衡 全部现成
$n='C:\Users\admin\.cargo\registry\src\rsproxy.cn-e3de039b2554c837\nalgebra-0.32.6\src'
Select-String -Path (Join-Path $n 'linalg\schur.rs') -Pattern 'pub fn new|Implicit double-shift|fn delimit_subproblem|pub fn complex_eigenvalues|fn decompose_2x2'
Select-String -Path (Join-Path $n 'linalg\balancing.rs') -Pattern 'pub fn balance_parlett_reinsch|2-norm'

# 3) TL 现在走的是复 Schur（无 2x2 块、无平衡）
Select-String -Path 'third_party\runmat\runmat-runtime\src\builtins\math\linalg\factor\eig.rs' -Pattern 'Schur::new|fn maybe_balance'
Select-String -Path 'third_party\runmat\runmat-runtime\src\builtins\math\poly\roots.rs' -Pattern 'eigenvalues\(\)'
```

**边界声明**：本页为只读评估。**未改任何代码、未改 `Cargo.toml`、未新增 crate、未启用任何 feature**。A2 是否启动由用户裁决；若启动，探针 `§4` 先行。

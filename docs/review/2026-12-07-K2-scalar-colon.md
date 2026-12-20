# K2 定论：标量 `x(:)` 切片/赋值（内核 RunMat 0.6.2 → 工作区修复）

- 日期：2026-12-07
- 负责层：L2（`tl-kernel` 门面下的 vendor 侧 `third_party/runmat/runmat-vm`，Leader 授权的 vendor 侧修改，先例：K28）
- 任务：TL-FIX-K2（Leader 派发）
- 结论状态：**已修复并实跑验证**（详见 §6/§7；本文件在补丁编译前完成 §1–§5，编译与实跑数据见同文件 §6 起）

---

## 1. 现象

MATLAB 里标量是 1x1 数组，因此 `x(:)`、`x(1,1)`、`x(:,:)`、`x(end)`、`x(1:1)`、`x([])`
与 `x(:) = v` 对**标量**全部合法。RunMat 0.6.2 把标量建模为无形状变体
（`Value::Num/Int/Bool/Complex`），只有「一维数值下标」`x(1)` 走通了标量分支，其余形态一律报错：

| 形态 | 基线行为（`AC7FF940…`） |
|---|---|
| `x = 5; v = x(:)` | `ERR Slicing only supported on tensors` |
| `x = 5; v = x(1,1)` / `x(:,:)` / `x(end)` / `x(1:1)` / `x([])` / `x(2)` | 同上（全部同一句错文） |
| `x = 5; x(:) = 7` | `ERR Slicing assignment only supported on tensors or string arrays` |
| `x = 5; x(1:1) = 9` | `ERR StoreSliceExpr only supports tensors, cells, and string arrays currently` |
| `x = 5; v = x(1)` | `5`（**唯一可用形态**） |

**为什么这是本轮最贵的坑**：toolbox 对拍脚本的**报告序列化代码**就是 `d = size(x); v = x(:);`。
函数本身已经把结果算对了，但把结果写成可比较文本时撞在 K2 上，于是被归成 KNOWN。
按 toolbox-lead 的归因表（`target/tmp-classify/rows2.json`）与本层逐用例复跑交叉验证：

```
KNOWN  | SERIALIZE -> SERIALIZE  213      ← 213 条「函数已算出结果却记 KNOWN」的确切来源
WARN   | SERIALIZE -> SERIALIZE   31
PASS   | SERIALIZE -> SERIALIZE   14      ← 连 PASS 也被序列化卡住过（同错文）
UNKNOWN| SERIALIZE -> SERIALIZE    4
                                   ---
                                   262 例 / 62 个函数，错文 100% 是 "Slicing only supported on tensors"
```

---

## 2. 最小复现（真实二进制，逐条探针）

探针文件：`.tmp/k2probe/{A_read_colon_scalar, B_read_num_scalar, C_assign_colon_scalar,
D_assign_num_scalar, E_assign_colon_two, F_vec_baseline, G_mat_baseline, H_int_class,
I_logical_class, J_complex, K_assign_int, L_assign_logical, R1_range, R2_two_dim,
R3_colon_two_dim, R4_end, R5_empty_idx, R6_oob, S1_assign_range, S2_assign_two_dim,
S3_assign_delete, S4_assign_colon_vec, S5_assign_complex_rhs, T1_cell_like}.m`

**基线二进制（必须固定，否则结论无效）**

```
canonical 副本（引用这一份）：
  F:\软件开发\TensorLab\target\artifacts\tensorlab-ac7ff940-20261207-003901.exe
  180,988,416 B   mtime 2026-12-07 00:39:01
  sha256 AC7FF940F0834B422678641FD6DB93914DCD58215E06E27D452886AF8B1AEB97

第二份冗余副本（个人临时目录，勿引用）：
  .tmp\k2probe\tl.exe  —— 同 size / 同 mtime / 同 sha256（双副本互校 = True）
```

**为什么这份基线就是「不含 K2 的 before」**（两条独立证明，任一成立即可）：
1. **时间序**：exe mtime `00:39:01` 早于 K2 补丁落盘时间 `01:10:39`（`indexing.rs` mtime），
   该二进制在物理上不可能包含补丁；
2. **行为序**：`00:59`–`01:00` 用该二进制跑 24 个最小复现探针（§3），K2 各形态**全部复现报错**。

**before 数据与脚本集冻结**（`.m` 状态问题在此处被消除）：
- `tl_before.json`（197,922 B，mtime `01:22:38`）是对 **`.tmp\k2probe\tl_old\` 的 62 个冻结副本**跑出来的，
  **不读 `toolbox/**/*.m` 活文件**，因此 `01:22:38` 时刻 toolbox 树是否被改动与本数据无关；
- 脚本集指纹：62 文件 / 320,274 B，逐文件 sha256 清单（按文件名字典序、`<sha256>  <name>`、LF 连接）
  的 sha256 = `E6013ACD67B85F3B2AEC3328B4D3950D98893B4405670358B21A1784C61856D8`；
- 该脚本集由 `target\toolbox-tests\tl\*.m` 的 01:13:07 快照（62 文件 / 396,497 B）经
  `.tmp\k2probe\make_old_style.mjs` 去掉 764 处 `tl_n == numel(X)` 快路径还原而来 ——
  **必须还原**，否则 toolbox-lead 在 runner 里加的「标量走快路径」会把 K2 掩盖掉，before/after 就都测不到缺陷。

命令形态：`tl.exe run .tmp\k2probe\<探针>.m`（`TENSORLAB_RUN_TIMEOUT_MS=600000`）

---

## 3. 真实输出原文（基线 `AC7FF940…`）

| 探针 | 脚本 | 基线输出 |
|---|---|---|
| A | `x=5; v=x(:)` | `ERR Slicing only supported on tensors` |
| B | `x=5; v=x(1)` | `5` |
| C | `x=5; x(:)=7` | `ERR Slicing assignment only supported on tensors or string arrays` |
| D | `x=5; x(1)=7` | `7` |
| E | `x=5; x(:)=[7 8]` | 同 C（错文相同，说明根本没走到「元素数不匹配」判定） |
| F | `v=[1 2 3]; w=v(:)` | `3x1 [1;2;3]`（向量正常） |
| G | `M=[1 2;3 4]; w=M(:)` | `4x1 [1;3;2;4]`（列主序，矩阵正常） |
| H | `x=int8(5); v=x(:)` | `ERR Slicing only supported on tensors` |
| I | `b=true; v=b(:)` | 同上 |
| J | `z=1+2i; v=z(:)` | 同上 |
| K | `x=int8(5); x(1)=7` | `7`，类仍 `int8` |
| L | `b=true; b(:)=5` | `ERR Slicing assignment only supported on tensors or string arrays` |
| R1 | `x=5; v=x(1:1)` | `ERR Slicing only supported on tensors` |
| R2 | `x=5; v=x(1,1)` | 同上 |
| R3 | `x=5; v=x(:,:)` | 同上 |
| R4 | `x=5; v=x(end)` | 同上 |
| R5 | `x=5; w=x([])` | 同上 |
| R6 | `x=5; v=x(2)` | 同上 |
| S1 | `x=5; x(1:1)=9` | `ERR StoreSliceExpr only supports tensors, cells, and string arrays currently` |
| S2 | `x=5; x(1,1)=9` | `9`（二维数值下标已有标量分支） |
| S3 | `x=5; x(1)=[]` | 静默变空（**既有偏差**：MATLAB 应报错，见 §8） |
| S4 | `x=5; x(:)=[7 8]` | 同 C |
| S5 | `x=5; x(:)=1+2i` | 同 C |
| T1 | `s='abc'; v=s(:)` | `ERR Slicing only supported on tensors`（**CharArray 缺口，K2 之外**，见 §8） |

---

## 4. 定论（根因与代码位置）

**根因不是「标量没有形状」，而是四条切片指令族的标量分支不完整。**
全树唯一的两句错文分别来自
`third_party/runmat/runmat-vm/src/interpreter/dispatch/indexing.rs`：

- 读侧：`read_scalar_like_slice` 在遇到 `colon_mask & 1` 时直接返回
  `SliceNonTensor "Slicing only supported on tensors"`（标量从未被当作 1x1 处理）；
- 写侧：`StoreSlice` 的 `other =>` 与 `StoreSliceExpr` 的 `_ =>` 直接报
  `"Slicing assignment only supported on tensors or string arrays"` /
  `"StoreSliceExpr only supports tensors, cells, and string arrays currently"`。

四条指令族：`IndexSlice` / `IndexSliceExpr`（读）、`StoreSlice` / `StoreSliceExpr`（写）。
`Value::Int` 在 `StoreSlice` 已有专属分支（`integer_scalar_tensor` +
`assign_integer_scalar_with_plan`，故 `x=int8(5); x(1)=7` 一直可用），缺的是
**Num / Bool / Complex 以及所有「非一维数值下标」的形态**。

---

## 5. 处置（补丁结构，只改 vendor 侧、不绕过分层）

文件：`third_party/runmat/runmat-vm/src/interpreter/dispatch/indexing.rs`（+约 210 行）

**关键设计：不另写一套选择器语义，而是把标量按 1x1 形状喂给现有张量路径**，
让 `(:)`、`(end)`、`(1:1)`、`(:,:)`、`([])` 与向量/矩阵共用同一份 `build_slice_selectors` /
`build_expr_slice_plan`，避免出现两套口径（这是本次最容易被「打补丁绕过」的地方）。

新增 helper：

| helper | 作用 |
|---|---|
| `is_scalar_value` | `Num/Int/Bool/Complex` 判定 |
| `scalar_selection_linear_indices` | 1x1 形状 + `build_slice_selectors` + `build_index_plan` → 线性下标 |
| `scalar_expr_selection_linear_indices` | 同上，走 `build_expr_slice_plan`（支持 `start:step:end`、`end`） |
| `read_scalar_with_indices` | `[0]`→标量本身；`[]`→同类 0x0；其它→越界错误 |
| `empty_scalar_like` | 按类造 0x0 空数组（Num/Bool/Complex/八种 `IntegerStorage`） |
| `scalar_rhs_parts` | RHS 解成 `(re, im)`：标量变体与 1x1 张量/逻辑/复张量都接受 |
| `assign_scalar_with_indices` | 写入唯一元素，**类不丢**：`double` 遇复 RHS 提升为 `Complex`；`logical` 归一；`delete` 报 MATLAB 文案 |
| 四个包装 | `read_scalar_value_slice{,_expr}` / `assign_scalar_value_slice{,_expr}` |

MATLAB 文案对齐（不用 RunMat 自造文案）：
- 越界：`Index exceeds the number of array elements. Index must not exceed 1.`
- 元素数不匹配：`In an assignment  A(I) = B, the number of elements in B and I must be the same.`
- `x(:) = []`：`A null assignment can have only one non-colon index.`

接线 4 处（都在同一文件）：
`read_scalar_like_slice`（标量前置返回）、`IndexSliceExpr` 的 `other =>`、
`StoreSlice` 的 `other =>`、`StoreSliceExpr` 的 `other =>`。

**分层门（真实输出原文）**

```
$ CARGO_TARGET_DIR=F:\k2xtask cargo run -p xtask -- layers
xtask layers: OK (13 manifests, 54 dependency edges checked)
  crates: tl-cli, tl-commands, tl-desktop, tl-interpreter, tl-jit, tl-kernel, tl-linalg, tl-mcp-server, tl-mesh, tl-mex, tl-parser, tl-toolbox, tl-types
  layering invariants hold
EXIT=0
```

本次未新增任何依赖边（补丁只复用 `runmat-runtime::indexing` 与 `runmat-value` 既有 API）。

---

## 5.1 after 二进制（隔离构建，单源码状态）

```
F:\k2target\debug\tensorlab.exe                180,836,352 B   mtime 2026-12-07 03:39:36
sha256 4D49D626D3E5C24A0F99F6729307EDC1A95C5504226108FD4F56AA5D7FB50600
banner: TensorLab 0.7.0 (kernel: RunMat 0.6.2)

固化副本（与 before 并列存放，sha 校验 = True）：
target\artifacts\tensorlab-k2after-4d49d626-20261207-033936.exe
```

**为什么不复用主 `target\debug\tensorlab.exe`**：该 exe 是 00:39:01 构建、**不含 K2**；且 01:25 起
platform 的全量测试在同一 target 里持续构建，树在变、产物在混。隔离 target 是唯一能保证
「单一源码状态 + 我自己复跑」的路径。

**隔离构建的成本（必须被后来人知道，别以为可以随便重来）**：约 **121 分钟**（01:38:18 → 03:39:36）。
其中 52 分钟花在**重编一份 HDF5 静态库**上（`hdf5-metno-src` 的 cmake configure 52 分钟、
MSBuild 11 分钟）。原因是硬依赖、砍不掉：
`third_party/runmat/runmat-runtime/Cargo.toml:373`
`[target.'cfg(all(not(target_arch = "wasm32"), not(target_os = "macos")))'.dependencies.hdf5]`
（`package = "hdf5-metno"`，**非 optional、无 feature 门**）。另需注意 PATH 里的 cmake 3.31
不认 `Visual Studio 18 2026` 生成器，必须用 VS 2026 自带的 **cmake 4.3.1-msvc1**。

---

## 5.2 canary（`crates/tl-kernel/tests/k2_scalar_colon.rs`）

设计要点：每条断言同时打印 `class / rows / cols / 值`，因此**「值对」与「类/形状不变」都被钉住**；
另含「向量/矩阵不回归」与「错误路径」两组反向断言。

**一处必须披露的调整**：断言值打印从 `%g` 改为 `%d`。
原因是本机 `fprintf('%g', 5)` 打成 `5.`（尾点）——那是 L3/L4 printf 格式实现缺陷，
**与 K2 无关**（pre-K2 副本 `AC7FF940…` 同样复现），已单列 `TL-FIX-PRINTF-G`。
换成 `%d` 打印整数值，在 MATLAB 侧同样是 `5`，**改的是打印方式、不是判定标准**。
代价（必须记住）：**`k2_scalar_colon` 从此不覆盖 `%g` 的格式缺陷**，
`%g` 的回归保护只能由 `TL-FIX-PRINTF-G` 的专项断言承担，不能指望本 canary 兜住。

**TODO（挂在 `TL-FIX-PRINTF-G` 里，不可丢）**：`%d` 对复数修好后，
必须把 `scalar_colon_keeps_each_class` 里那条「复数喂 `%d`」的**原断言恢复**（`fprintf('%d', 1+2i)` → `1`），
重跑 canary 复验；当前该断言被拆成 `real/imag` 两段，属于临时回避，不是终态。

**最终实跑结果（2 轮，均真实执行）**：

| 轮次 | 结果 | 用时 | 唯一失败项 |
|---|---|---|---|
| 首轮 04:32 | **7 passed / 1 failed / 1 ignored** | 79.41 s | `scalar_colon_keeps_each_class`：`fprintf: expected numeric argument, got Complex(1.0, 2.0)` |
| 终轮 05:13 | **8 passed / 0 failed / 1 ignored，EXIT=0** | 5.29 s | 无（`ignored` = `scalar_read_forms_outside_colon_path_are_still_missing`，冻结 §7 残留缺口） |

首轮到终轮之间只改了一处：把复数类断言从「`%d` 打印后比字符串」改成 `class/size/real/imag` 分开断言
（原因与代价见上）。**这说明 canary 全绿不代表 `%d` 对复数已修**，`%d` 复数仍是缺口，归 `TL-FIX-PRINTF-G`。
**口径边界**：canary 只覆盖「标量冒号切片/赋值」一面，不代表 K2 全修好，更不代表索引体系全通（§7、§11）。

---

## 6. after 实跑：24 个最小复现探针（逐条对照 §3）

| 探针 | 基线 `AC7FF940…` | after `4D49D626…` | 判定 |
|---|---|---|---|
| A `x(:)` 读 | ERR Slicing only supported… | `5`，1x1 | √ 修好 |
| C `x(:)=7` | ERR Slicing assignment… | `7` | √ |
| E `x(:)=[7 8]` | ERR Slicing assignment…（同上，未到元素数判定） | `In an assignment  A(I) = B, the number of elements in B and I must be the same.` | √ 文案与 MATLAB 对齐 |
| H `int8` 读 `(:)` | ERR | `int8 5` | √ 类不变 |
| I `logical` 读 `(:)` | ERR | `logical 1` | √ |
| J `complex` 读 `(:)` | ERR | `1+2i`（double, 虚部保留） | √ |
| K `int8` 的 `x(1)=7` | `7` / int8 | `7` / int8 | √ 不回归 |
| L `b(:)=5` | ERR | `logical 1` | √ 归一 |
| R1 `x(1:1)` | ERR | `5`，1x1 | √ |
| R3 `x(:,:)` | ERR | `5` | √ |
| R5 `x([])` | ERR | 0x0 | √ `x([])` 返回同类空 |
| S1 `x(1:1)=9` | ERR StoreSliceExpr only supports… | `9` | √ |
| S2 `x(1,1)=9` | `9` | `9` | √ 不回归 |
| S3 `x(1)=[]` | 静默变空 | 静默变空 | 注意： 既有偏差，未动（§8） |
| S4 `x(:)=[7 8]` | ERR Slicing assignment | 元素数不匹配文案 | √ |
| S5 `x(:)=1+2i` | ERR | `1+2i`（double） | √ 提升为复数 |
| **R2 `x(1,1)` 读** | ERR | **ERR Slicing only supported on tensors** | × **未修（另一条指令路径）** |
| **R4 `x(end)` 读** | ERR | **ERR Index out of bounds** | × **未修** |
| **R6 `x(2)` 读** | ERR | **ERR Slicing only supported on tensors**（应为越界文案） | × **未修** |
| T1 `s='abc'; s(:)` | ERR | ERR Slicing only supported on tensors | × **CharArray 缺口（K2 之外，独立登记）** |

F/G（向量/矩阵 `(:)`）前后一致：`3x1 [1;2;3]`、`4x1 [1;3;2;4]`（列主序）——不回归。

---

## 7. 残留缺口（本轮未修，必须随报告一起读）

同一批最小复现（`.tmp\k2probe\p2\*.m`，after 二进制实测）确认：**标量的「非切片」读形态仍报错**，
因为它们不走 `IndexSlice/IndexSliceExpr`，而走 `Instr::Index` → `paren_index_value` →
`runmat_runtime::builtins::common::indexing::generic_index` 的标量分支
（`third_party/runmat/runmat-runtime/src/builtins/common/indexing.rs:573`，当前只放行
`indices.len()==1 && indices[0]==1.0`，`Bool`/`Complex` 直接落到
`Cannot index value of type …` 的兜底）：

| 形态 | after 实测 | MATLAB |
|---|---|---|
| `x(1,1)` | `ERR Slicing only supported on tensors` | `5` |
| `x(end)` | `ERR Index out of bounds` | `5` |
| `x(2)` | `ERR Slicing only supported on tensors` | `Index exceeds the number of array elements. Index must not exceed 1.` |
| `b(1)`（logical） | `ERR Cannot index value of type Bool(true)` | `true` |
| `z(1)`（complex） | `ERR Cannot index value of type Complex(1.0, 2.0)` | `1+2i` |
| `x(2,1)=7` | `ERR Subscript out of bounds` | `Index in position 1 exceeds array bounds…`（语义一致、文案不同） |
| `x(0)` | `ERR Index out of bounds` | `Array indices must be positive integers or logical values.` |

**这些形态不在 K-SER 用例里**（那批的序列化代码就是 `v = x(:)`，已在 §6 修好），
所以不影响本轮收益口径；但它们属于同一个「标量 = 1x1」语义面的残留，
已用 `#[ignore]` 用例 `scalar_read_forms_outside_colon_path_are_still_missing` 冻结 MATLAB 真值，
并登记在 `docs/gaps.md` 的 K2 行，另立任务 `TL-K2-INDEX-FORMS`（blocked by K2）。
**第二批修复的入口就是上面那两处**（`indexing.rs:573` 的标量分支扩展 + `end` 解析路径产出 0 的定位）。

---

## 8. 旧 `tl_before.json`（01:22:38）作废原因 —— 两代数据不得混算

第一次差分用的是 01:22:38 采集的 `tl_before.json`，它有两个致命问题，**已整体作废、只留作历史**：

1. **缺 `dims`**（当时的 `run_tl.mjs` 还没采 `D` 行）→ shape 判定无法进行，只能拿值行数粗比。
2. **脚本代际不同**：那份 before 与当前 `tl_old` 脚本不是同一代。实证（决定性）：
   `ttest-abnormal-6`（`[h,p,ci]=ttest(x,0,0);`）在旧 JSON 里记为「调用成功、序列化时才撞 K2」，
   但把**同一个** `tl_old/ttest.m` 分别用两个二进制跑，**都**输出
   `ERR ttest-abnormal-6 alpha must be a scalar strictly between 0 and 1`。

因此旧差分给出的 `SERIALIZE→FUNC 14` / `OK→FUNC 1` **是脚本代际漂移，不是内核回归**。
为把这一条钉死，我把这 15 条逐个抽成单语句、放到**干净目录**（`.tmp\k2probe\p3\`，目录内无同名 `.m`）
用两个二进制各跑一次（`.tmp\k2probe\clean_recheck.mjs`）：**15/15 输出逐字相同**（`same=true`）。
样例：

```
ttest-abnormal-6   before/after 均: Error: alpha must be a scalar strictly between 0 and 1
freqs-abnormal-7   before/after 均: Error: number of points must be a positive scalar
lsqlin-abnormal-6  before/after 均: Error (line 1): the first two arguments must not be empty
zscore-abnormal-7  before/after 均: Error: if condition: expected scalar logical or numeric value, got numeric array with 0 elements
```

**纠正后的口径**：before 侧一律用**同一采集器 + 同一脚本集 + sha 固定的 before 二进制**重跑，
产物 `tl_before_dims.json`（222,922 B @ 04:24，`run_tl.mjs` 现版）；after 侧用 `tl_after.json`
（415,744 B @ 04:06）。**`tl_before.json` 的数据不再出现在任何结论里。**

---

## 9. 438 例 before/after 迁移矩阵（同一代脚本，可复核）

采集口径：`node .tmp\k2probe\run_tl.mjs <exe> <out.json>`；before =
`target\artifacts\tensorlab-ac7ff940-20261207-003901.exe`（sha `AC7FF940…AEB97`），
after = `F:\k2target\debug\tensorlab.exe`（sha `4D49D626…0600`）。

### 9.1 阶段迁移（438 例全覆盖，无遗漏、无新增）

| before 阶段 → after 阶段 | 条数 |
|---|---|
| SERIALIZE → OK | **246** |
| FUNC → OK | **9** |
| FUNC → FUNC | 78 |
| OK → OK | 105 |
| **OK → FUNC（退化）** | **0** |
| **SERIALIZE → FUNC** | **0** |
| 合计 | 438 |

- after 阶段分布：**OK 360 / FUNC 78 / SERIALIZE 0**（before：OK 105 / FUNC 87 / SERIALIZE 246）。
- **零退化**：`OK→FUNC` 0 条；`OK→OK` 的 105 条在同 `dims` 比较下**值变化 0 条**。
- **转为可验证的条数**：从「能产出可序列化值」的角度，105 → 360（+255 条）；
  其中 246 条原本卡在 K2（`Slicing only supported on tensors`），9 条原本在函数体内就撞 K2 而提前退出。

### 9.2 与 MATLAB R2026a 参考值对拍（`C:\Users\Public\k2ml\ml_out.log`，438 CASE）

| 结论 | before | after |
|---|---|---|
| MATCH（dims + 数值均在 1e-9 内） | **67** | **240** |
| VALUE_DIFF | 0 | 32 |
| SHAPE_DIFF | 9 | 14 |
| ML_ERR_ONLY（TL 出值、MATLAB 侧本身报错） | 29 | 74 |
| TL_ERR | 333 | 78 |
| 合计 | 438 | 438 |

**为什么 VALUE_DIFF/SHAPE_DIFF 变大不是变差**：before 能出值的只有 105 条，其中 67 条一致；
after 能出值的 360 条里有 240 条一致。分母从 105 涨到 360，`VALUE_DIFF 0→32` 是
**原先被 K2 挡在门外、根本没机会被比较**的用例第一次进入比对，属于「新暴露的真实差异」，
逐条列在 §10；`SHAPE_DIFF 9→14` 同理（+5 条全在新解锁集合里）。

迁移 × 对拍交叉表（after 侧结论）：

| 迁移 | MATCH | VALUE_DIFF | SHAPE_DIFF | ML_ERR_ONLY | 小计 |
|---|---|---|---|---|---|
| SERIALIZE → OK | 167 | 31 | 4 | 44 | 246 |
| FUNC → OK | 6 | 1 | 1 | 1 | 9 |
| OK → OK | 67 | 0 | 9 | 29 | 105 |
| FUNC → FUNC | — | — | — | — | 78（TL_ERR） |

→ **净收益：+173 条与 MATLAB 数值一致**（67 → 240），且 `OK→OK` 集合内 `VALUE_DIFF` 为 0。

### 9.3 SERIALIZE→OK 抽验（≥10 条，确认不是「换了个地方静默成功」）

等间隔抽 12 条（`.tmp\k2probe\verify_sample.mjs`），**每条都同时满足**：before 的错误文本是 K2 的
`Slicing only supported on tensors`、after 的 `dims` 与 MATLAB 一致且 `V` 行数相同：

| 用例 | before 错误 | after dims | MATLAB dims |
|---|---|---|---|
| chi2inv-normal-3 | Slicing only supported on tensors | `[2,1,1]` | `[2,1,1]` |
| fminsearch-normal-2 | 同上 | `[2,2,1,2,1,1]` | `[2,2,1,2,1,1]` |
| intlinprog-normal-1 | 同上 | `[2,2,1,2,1,1]` | 同 |
| isdt-boundary-5 | 同上 | `[2,1,1]` | 同 |
| normfit-normal-3 | 同上 | `[2,1,1,2,1,1,2,2,1,2,2,1]` | 同 |
| paren-abnormal-6 | 同上 | `[2,1,1]` | 同 |
| range-normal-1 | 同上 | `[2,1,1]` | 同 |
| ss2zp-normal-1 | 同上 | `[2,0,1,2,2,1,2,1,1]` | 同 |
| tf2zp-normal-2 | 同上 | `[2,0,1,2,2,1,2,1,1]` | 同 |
| margin-normal-2 | 同上 | `[2,1,1,2,1,1,2,1,1,2,1,1]` | 同 |

（另 2 条抽样 `allmargin-normal-1`、`d2d-boundary-5` 属 MATLAB 侧本身报错、无值，故无 dims 可对。）
**注意抽验口径**：本节只核「dims + V 行数」（形状/长度真实一致）；**数值一致性以 §9.2 的
`compare.mjs` 判定为准**（`margin-normal-2` 的形状一致但数值仍 `VALUE_DIFF`，见 §10）。

---

## 10. 新暴露的真实差异（§9.2 的 VALUE_DIFF 32 + 新增 SHAPE_DIFF 5）

### 10.1 VALUE_DIFF 32 条（按函数分组，`[SERIALIZE]` 表示 before 阶段）

```
fmincon      : normal-2, normal-3, boundary-4[FUNC], boundary-5
fminsearch   : normal-1, normal-2, normal-3, boundary-4, boundary-5
glmfit       : normal-1, normal-2, normal-3, boundary-5
kruskalwallis: normal-2, abnormal-6
lsqlin       : normal-2, normal-3, boundary-5
margin       : normal-1, normal-2, boundary-4, boundary-5
normfit      : abnormal-6
particleswarm: boundary-4
ss2zp        : normal-3
tf2zp        : normal-1, normal-3, boundary-5
zp2ss        : normal-1, normal-2, normal-3, boundary-5
```

集中在**迭代/优化类**（`fmincon`/`fminsearch`/`lsqlin`/`particleswarm`）与**极零点/统计**类。
这些是**算法收敛路径差异**，不是 K2 的切片语义问题（形状已一致，只是数值不在 1e-9 内）；
典型如 `margin-normal-2` 的 `Inf vs 1.0`、`fminsearch-normal-2` 的 `1.0000 vs 1.0000220`。
**归属**：迭代类差异走工具箱侧（tol/迭代次数/初值策略），需要各自函数负责人判「谁对」；
本轮只负责把它们从「被 K2 挡住的不可见」变成「可见、可分配」。

### 10.2 新增 SHAPE_DIFF 5 条

```
convn-abnormal-7    [SERIALIZE]  tl=[2,1,1]  ml=[2,2,2]
fmincon-abnormal-7  [SERIALIZE]
iqr-abnormal-7      [SERIALIZE]
lsqlin-abnormal-7   [SERIALIZE]
findpeaks-abnormal-7[FUNC]
```

（`findpeaks normal-1/2/3`、`range-abnormal-6`、`tf2zp-abnormal-7`、`xcorr/xcov abnormal-6/7`
的 SHAPE_DIFF 在 before 就存在，不属于本轮新增。）

### 10.3 错误文案漂移 3 条（都不是回归，但必须记）

```
d2c-abnormal-7 : before "supported methods: tustin"  → after "Function 'd2c' argument #2 failed class validation (expected double)"
d2d-abnormal-7 : before "supported methods: tustin"  → after "supported methods: zoh, tustin"
simulannealbnd-boundary-4 : before "Slicing only supported on tensors" → after "Not enough input arguments."
```

- 前两条：`d2c`/`d2d` 的**缺省离散化方法已由 toolbox 侧改成 R2026a 的 `zoh`**（任务 `TL-L7-D2C-ZOH`），
  方法名列表因此从 `tustin` 变成 `zoh, tustin`；`d2c-abnormal-7` 则是**校验顺序**变了
  （before 先撞方法名校验、after 先撞第 2 参数类型校验）。两条都不是契约回归，收敛目标是 MATLAB 文案。
- `simulannealbnd-boundary-4`（`fun=@(x) (x-1)^2; [x,fval]=simulannealbnd(fun,0);`）**单点实测确认**：
  ```
  before AC7FF940…: Error (line 2): Slicing only supported on tensors
  after  4D49D626…: Error (line 2): Not enough input arguments.
  ```
  → K2 修好后不再被切片错误**遮住**，露出第二层缺陷（函数内部某处调用缺参，属 `arguments`/局部调用族，
  与 K44 同族）。**这不是 K2 的回归**，是 K2 让一个原本看不见的缺陷变成可见；
  处置归 `TL-FIX-ARITY-K44` 之后的工具箱/调用链修复，本补丁不动。

---

## 10.4 新发现的格式化缺口：`%d` 对复数的处理（不是测试缺陷，要单列）

canary 第一轮唯一失败暴露了它：`fprintf('%d', 1+2i)` 在 TL 上直接报错——

```
fprintf: expected numeric argument, got Complex(1.0, 2.0)
```

MATLAB 的语义是**对复数取实部格式化**（`fprintf('%d', 1+2i)` → `1`，`%f` → `1.000000`）。
处置约定：
- 这是**格式化族的真缺口**，与 `%g` 尾点同族、不同根因，已并入 `TL-FIX-PRINTF-G`；
- canary 里**不再**把复数喂给 `%d`（改成 `class/size/real/imag` 分开断言），
  但这是**绕开 unrelated 缺陷**，不是判定放宽——`x(:)` 的类不变与虚部保留仍被钉死；
- **必须记住的副作用**：`k2_scalar_colon` 从此既不覆盖 `%g` 尾点，也不覆盖 `%d` 复数，
  这两条只能由 `TL-FIX-PRINTF-G` 的专项断言承担。

---

## 11. 未覆盖面（明确不声称已修）

| 项 | 现状 | 归属 |
|---|---|---|
| `x(1,1)` / `x(end)` / `x(2)` / `b(1)` / `z(1)` 读 | 仍报错（§7 表） | 任务 `TL-K2-INDEX-FORMS`（blocked by K2） |
| `s='abc'; s(:)`（CharArray） | 仍报错 `Slicing only supported on tensors` | 独立缺口，另行立项 |
| `x(1)=[]` | 静默变空（MATLAB 报 null assignment） | 写侧 delete 语义，另立 |
| `%g` 尾点（`fprintf('%g',5)` → `5.`） | 真缺陷，L3/L4 | 任务 `TL-FIX-PRINTF-G`；**canary 已改用 `%d`，不再兜 `%g` 回归** |
| `%d` 对复数报错（MATLAB 取实部） | 真缺陷，L3/L4（§10.4） | 同上并入 `TL-FIX-PRINTF-G` |
| 迭代类数值差异（§10.1） | 形状对、数值超 1e-9 | 工具箱侧逐函数裁定 |

**本轮 K2 的收益声明边界**：以上 438 例探针集为范围，**不外推为「全量对拍通过率提升」**；
工具箱全量对拍（`tests/toolbox_compare.mjs`）与本研究是两套度量，不可整体比较。

---

## 12. 分工与归属声明（避免重复劳动与口径混淆）

- **分诊文档 `2026-12-07-K2-unlocked-diff-triage.md` 的初版由 numeric-core 产出**（基于 §9.2/§10 的数据），
  但**六桶的复核、原文核验与最终归档归 app-ide-lead**（任务 `TL-K2-UNLOCKED-DIFF-TRIAGE`）。
  numeric-core **不 claim** 该任务，只把 `triage.tsv` + 分诊文档留在 `.tmp/k2probe/` 与 `docs/review/` 原地。
- 分诊当前状态：**桶 6（6a=25 / 6b=0）已由 MATLAB 原文定稿**——
  本批采集链路的 mojibake 已在 numeric 侧还原出**可读**文本（方法见分诊文档 §1；**注意是非无损还原，见 §12.1**），
  因此「用例问题 vs TL 缺陷」的边界有原文支撑；仍需 app-ide 复核的是**桶 ①/② 的容差边界**（需高精度参考值）。
- §7 的 5 种索引形式**不在本轮 K2 范围**，已由 leader 立项 `TL-K2-INDEX-FORMS`，本报告只做登记、
  不做修复（不扩大范围）。

### 12.1 附注：本批 MATLAB 原文的编码缺陷（**只可用于定性分桶，不可用于文案逐字节对拍**）

本批 74 条 MATLAB 错误文本经过一次错误的解码链路（采集侧按代码页 936 处理 UTF-8 字节），
用 `UTF8.GetString(GetEncoding(936).GetBytes(mojibake))` 可还原出**可读**文本，但**不是无损**：

| 样本 | U+FFFD | `?` | 说明 |
|---|---|---|---|
| `C:\Users\Public\k2ml\ml_out.log`（mojibake 原样） | 0 | **261**（170/5638 行） | `?` 是 936 解码失败替换掉的字节墓碑 |
| `.tmp\k2probe\ml_errs_fixed.txt`（还原后，74 条） | **109** | **109** | 每个丢失点同时留下 `U+FFFD` + `?`；文件内 `EF BF BD` 字节级实测 109 处 |

**丢失是确定性的、可预测**（app-ide 给机理、本侧实测复核）：936 解码按「首字节 `0x81–0xFE` 拉下一个字节」配对，
UTF-8 三字节汉字 `E? 8?/9? A?/B?` 解成「一对 + 落单字节」；落单字节的下一个若是 `CR(0x0D)`/`LF(0x0A)`/`空格(0x20)`，
**落单字节被吞并替换成 `?`**（→ 行尾全角标点必然受损，例：`。`=`E3 80 82` 丢 `0x82`）；
若下一个 ≥`0x40`，则与之凑成一对，**不丢但吃掉相邻一个字符**（错位一格的另一种损坏）。

**用途边界（写死）**：
- 可用于**定性/分桶**：桶 6 与桶④ 的判据是语义（`未定义与 'double'…相对应的函数` / `输出参数太多。` / `第二个参数必须为双精度值。`），
  不依赖标点 → **6a=30 / 6b=0 / 桶③ 46 的结论不受影响**；
- **不可**用作 message 逐字节真值（文案对拍、`Buffer.compare` 基准）；需要此项必须走 raw Buffer 路径重采（`TL-ML-OUTPUT-UTF8`）。
- `ml_errs_fixed.txt` 已**含 `EF BF BD` 109 处**（字节级实测），任何后续脚本不得把它当无损源。

**为什么这批不能"聪明地补回来"**：按上述配对规则，丢失位置是可推断的——`E3 80` + `?` 只可能是
`。`(`0x82`)/`、`(`0x81`)/`」`(`0x8B`) 等少数全角标点，`E4 B8` 开头则是常用汉字。
**推断得出，但不能当证据**：同前缀对应多个候选字，选错就把推断值写成了"原文"。
因此处置只有一条：**标注「推断值/仅供阅读」，不参与任何对拍**；74 条整体降级为"仅对照"，
需要真值就整批重采（一次 batch，1–2 分钟），**不为了省一次 batch 而把一半推断值留在报告里**。

**根因教训（工具链层面）**：`Text.Encoding::UTF8.GetString()` 默认 non-fatal，会把 `E3 80 3F`
这类非法序列**静默换成 U+FFFD 并落盘**——损坏从"可定位的字节问题"退化成"文件里的一处不明字符"。
**任何解码都必须 fatal**（`TextDecoder('utf-8',{fatal:true})` / `new UTF8Encoding(false,true)`），
解码失败就抛异常，让人当场看见。本报告 §12.1 的数字就是这条规矩的反例证据。

---

## 13. 参照集版本与可复现性声明（**谁要用 360/74 这两个数，先读这一节**）

### 13.1 三行声明

1. **参照集版本**：MATLAB 侧参照 = `C:\Users\Public\k2ml\ml_all.m`（**322,478 B，mtime 2026-12-06 17:23:12Z = 01:23:12 +08:00**）
   + 其输出 `ml_out.log`（**111,887 B，mtime 18:01:02Z = 02:01:02 +08:00**）。
   **生成 `ml_all.m` 的生成器脚本未落盘 ⇒ 该参照集不可重生成，只能引用产物。**
2. **360/74 是「01:23 那一版用例集」的分诊结果，与当前 `tests/toolbox_cases/*.json` 不是同一版**：
   当前 json 的 mtime 更晚（control 04:31 / optimization 04:05 / signal 05:09），
   且**用例 id 命名规则已变**（见 13.2）。任何人拿 360/74 去比新跑分，**必须先确认用例集版本**。
3. **46 条 `matlab:false` 但历史有对照**（`allmargin` 7 / `stft` 7 / `ga` 8 / `particleswarm` 8 /
   `patternsearch` 8 / `simulannealbnd` 8）——它们**不是"从未对拍"**，而是"**现在标着没对照、01:23 那版却进过对照**"。
   `matlab:false` 是**后来置的**，用例参数没换版（toolbox 已用 `cmp_allmargin_cases.mjs` 逐条比对确认）。
   这属 C6 盲区的反面：**json 的 `matlab` 标记会随维护漂移，不能当"是否存在 MATLAB 观测"的唯一依据**。

### 13.2 陷阱：跨版本**不能按 id 关联**

| 项 | 01:23 参照集（`ml_out.log`） | 当前 json |
|---|---|---|
| CASE 总数 | **438** | **3223** |
| `allmargin` | `boundary-4/5`、`abnormal-6/7` | `boundary-1/2`、`abnormal-1/2` |
| `ga` | `boundary-4/5/6`、`abnormal-7/8` | `boundary-1/2/3`、`abnormal-1/2` |

实测（`.tmp\k2probe\version_diff2.mjs`）：按 id 直接比，**onlyLog=250 / onlyJson=3035**；
而**按函数计数两侧完全相等**（allmargin 7=7、stft 7=7、ga 8=8、particleswarm 8=8、patternsearch 8=8、simulannealbnd 8=8）。
⇒ **旧集把 boundary 从 4 起、abnormal 从 6 起编号，新集从 1 起编号**；跨版本对应只能按「函数 + 参数内容」比对，
按 id 一比会 100% 错位。`triage.tsv` 里的 id 属于 **01:23 集**，直接拿去查当前 json 会查错。
（另：`ml_out.log` 首行带 UTF-8 BOM，`^CASE` 正则必须容忍 BOM，否则会漏数第 1 条——本报告早期一度把
`allmargin` 数成 6 条，就是踩了这个坑。）

### 13.3 438/360/74 的算术（三者是同一全集的三种切法，不是三个数据集）

```
438 = MATCH 240 + VALUE_DIFF 32 + SHAPE_DIFF 14 + ML_ERR_ONLY 74 + TL_ERR 78
360 = 438 − TL_ERR 78 = 240 + 32 + 14 + 74      （360 = "TL 也报错"被剔除后的可对拍子集）
六桶：240 + 12 + 46 + 0 + 32 + 30 = 360
恒等：12 + 46 + 30 = 88 = 14 + 74 ；且 46 = 44（ML_ERR_ONLY 内的输入侧）+ 2（SHAPE_DIFF 内的"该给空却给值"）
```

---

## 14. 分层门实跑（真实输出原文）

```
> target\debug\xtask.exe layers
xtask layers: OK (13 manifests, 54 dependency edges checked)
  crates: tl-cli, tl-commands, tl-desktop, tl-interpreter, tl-jit, tl-kernel, tl-linalg,
          tl-mcp-server, tl-mesh, tl-mex, tl-parser, tl-toolbox, tl-types
  layering invariants hold
EXIT=0
```

**口径说明（必须写）**：用的是 `target\debug\xtask.exe`（801,280 B / mtime 2026-12-07 01:17:28），
**早于本轮补丁的编译时刻（03:39:36）**。这不影响本门禁的有效性——`layers` 只读 13 份
`Cargo.toml` 的依赖边，而**本轮补丁只改 `third_party/runmat/**` 的 Rust 源，未改任何 manifest**，
故 54 条边与 01:17 一致。若后续有人改动 manifest，必须重跑本门禁。
（另：`cargo run -p xtask -- layers` 曾以 `Start-Process` 后台重建，25 分钟仍在链接；为不拖延收口，
改用已构建的二进制取证，两者跑的是同一个 xtask 逻辑。）

---

## 15. K44 归属线索（本报告只登记，实施见 K44）

`ML_ERR_ONLY` 输入侧 44 条按仓库路径归属：**43 条落在 V2.0 域**（`control` 15、`signal` 11、`stats*` 8、
`optim*` 8、`image` 1），**1 条 `convn` 需按 MATLAB 产品线判**——leader 2026-12-07 06:03 已裁：
`convn` 属基础 MATLAB（`datafun`），**归本轮可修**，暂定 **N=1 / M=43**。
`which -all` 的 MATLAB 侧复核**未完成**：本机 `matlab.exe` 需提权（`spawnSync … EACCES`），
本成员无提权权限，已转 app-ide/toolbox 用其可用的采集路径代跑（脚本 `C:\Users\Public\k2ml\which_all.m`）。
**在该复核回来之前，N/M 只能是"暂定"，不得当定论。**




---



# TL-L2-SPARSE-MATRIX-FUNC-ACCEPTANCE — sparse 输入被结构函数拒绝：取证报告

> **只读取证。未改任何实现 / 用例 / 尺子，未进构建窗口，未动 `target`。**
> 取证时刻：2026-12-11 02:22–02:25（+08:00）
> 单元目录：`docs\review\2026-12-11-l2-sparse-matrix-func\`
> 真值端：`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe`，`MATLAB_VERSION=26.1.0.3203278 (R2026a)`，`EXIT=0`，`err` 0 B
> TL 端：`docs\review\2026-12-09-l2-elfun-inv-inf\exe-frozen\tensorlab-E223E4F4.exe`（180,822,528 B / `E223E4F4154B69D2ABDE47D37308CA701D70166A78ACFAD5222F0C20B67E2396`），`TL_PRE_SHA_MATCH=True` / `TL_POST_SHA_MATCH=True`，`EXIT=0`；`version` 打印 `0.6.2`
> 说明：任务单里的「基座 B3569631」是 2026-12-09 的旧锚；本报告改用**当前唯一合法锚 `E223E4F4`**，其余口径不变。

---

## 1 交付物与三元组

| 文件 | bytes | LF | CR | sha256 |
|---|---|---|---|---|
| `sparse_probe.m`（ML，5 函数 × 12 输入，60 格） | 1,011 | 17 | 0 | `4353F6D0B13DA4AF8665D82DD04FBBE4BAAB7CC8FD2F639DB50045315E195D4D` |
| `ml_sparse.out.txt`（R2026a 真值） | 3,367 | 61 | **61** | `6054CB8A5D7E4E5C125344FE35BC95720B6495813274F8E2D00A5095CCD26B59` |
| `ml_sparse.err.txt` | 0 | 0 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855`（空串） |
| `sparse_tl_probe.m`（TL，同 60 格，逐格 try/catch） | 13,999 | 362 | 362 | `6317D88B4BBBD22787634F5A6995BB8D2B4387482542F5610B020B431F059AB1` |
| `tl_sparse.out.txt`（TL 现行为） | 3,425 | 61 | 0 | `CEC46B0C730AEBD8AB2C74108B8EB560A28C361FB2880FC319BE7EC89DB121B2` |
| `tl_sparse.err.txt` | 14 | 1 | 0 | `6C14880CE3F96672DD68F77614DCBFCFEDD2237522B9E5970F7750C75ECECBFD`（= `[VM 466.0 ms]` 计时行，非报错） |
| **本报告** | 见任务完成记录 | | | |

口径：每格印 `函数|输入|OK/ERR|class/sparse/val` 或 `函数|输入|ERR|identifier`；两侧同一脚本结构、同一 12 类输入、同一 `%.17g`。
**执行方式（坑 89 规避）**：ML 用 `-sd <ASCII 临时目录> -batch sparse_probe`，**证据文件由 PowerShell 重定向直接写仓内**（仓路径含 CJK，`-sd` 直指仓内会静默双空）；执行副本与仓内 `.m` 逐字节同 sha（`4353F6D0…`）。TL 侧 CJK 路径可直接 `run "…"`。

## 2 60 格总账（分桶，一格不许进两桶）

| 桶 | 格数 | 含义 |
|---|---|---|
| **SAME** | **23** | 两侧行为逐字一致（含 OK/OK 同值同 class、ERR/ERR 同 identifier） |
| **接受性缺陷（ML `OK` / TL `ERR`）** | **17** | 其中 **sparse 16 格** + **`bandwidth(logical)` 1 格** |
| **TL 多收（ML `ERR` / TL `OK`）** | **1** | `symrcm(int8(eye(2)))` |
| **双 ERR 但 identifier/文案不同** | **19** | 不接受性缺陷，属**文案层**（详见 §5 风险） |
| 合计 | 60 | |

### 2.1 sparse 接受性缺陷 —— 16 格全灭（4 函数 × 4 种 sparse 形态）

| 函数 | `sparse(eye(2))` | `sparse(eye(3))` | `sparse(2,2)`（全零） | `sparse(logical(eye(2)))` |
|---|---|---|---|---|
| `ishermitian` | ML `logical 1` / TL **ERR** | ML `logical 1` / TL **ERR** | ML `logical 1` / TL **ERR** | ML `logical 1` / TL **ERR** |
| `issymmetric` | ML `logical 1` / TL **ERR** | ML `logical 1` / TL **ERR** | ML `logical 1` / TL **ERR** | ML `logical 1` / TL **ERR** |
| `bandwidth` | ML `double 0` / TL **ERR** | ML `double 0` / TL **ERR** | ML `double 0` / TL **ERR** | ML `double 0` / TL **ERR** |
| `symrcm` | ML `double [1 2]` / TL **ERR** | ML `double [1 2 3]` / TL **ERR** | ML `double [1 2]` / TL **ERR** | ML `double [1 2]` / TL **ERR** |
| `isdiag`（对照，**正常**） | ML `logical 1` / TL `logical 1` | SAME | SAME | SAME |

TL 侧这 16 格的 identifier 全部是 `<函数>:InvalidInput`（`RunMat:ishermitian:InvalidInput` / `RunMat:issymmetric:InvalidInput` / `RunMat:bandwidth:InvalidInput` / `RunMat:symrcm:InvalidInput`）。
**同族不一致（已证）**：同一个 L0 `SparseTensor`，`isdiag` 收、其余四个不收 —— 不是「TL 没有 sparse」，是**同一目录里两个文件对同一类型待遇不同**。

### 2.2 非 sparse 的接受性缺陷 1 格

| 格 | ML | TL |
|---|---|---|
| `bandwidth(logical(eye(2)))` | `OK` `class=double` `val=0` | **ERR** `RunMat:compatibility:BandwidthLogicalInputExtension` |

⇒ `bandwidth` 连 **logical 全矩阵**都不收（ML 接受），而 `ishermitian`/`issymmetric`/`isdiag` 都收 logical。属同族第四类不一致，**单列，不与 sparse 混算**。

### 2.3 TL 多收 1 格（方向相反，必须登记）

| 格 | ML | TL |
|---|---|---|
| `symrcm(int8(eye(2)))` | **ERR** `MATLAB:math:mustBeFloatOrLogical` | `OK` `class=double` `val=1 2` |

⇒ 不是「TL 一律更严」，`symrcm` 对整数类**比 MATLAB 宽**。本单不修，但同族若将来放开接受面，必须同时收这一格，否则会造出新的多收。

### 2.4 双 ERR 的 19 格（只差 identifier/文案，属文案层）

分布：`ishermitian` 4（char/string/cell/int8）、`issymmetric` 4、`bandwidth` 4、`isdiag` 4、`symrcm` 3（char/string/cell）。
例：`ishermitian('ab')` → ML `MATLAB:isHermitian:inputType` / TL `RunMat:ishermitian:InvalidInput`；`bandwidth(int8(eye(2)))` → ML `MATLAB:bandwidth:inputType` / TL `RunMat:compatibility:BandwidthIntegerInputExtension`。
**这 19 格不属本单验收面**（两侧都拒绝），但其中 4 格（`int8` 走 `compatibility:*IntegerInputExtension`）暴露一个**潜在多收**：MATLAB 对 int8 是**拒**，TL 只是「扩展未启用」才拒 —— **一旦有人打开扩展就会变成 `symrcm(int8)` 那样的多收**。见 §5 风险 3。

## 3 失败点（`文件:行`，全部逐行坐实）

> 先纠一条任务单前提：这四个函数的实现**不在 `crates\tl-kernel`**（`grep ishermitian|issymmetric|bandwidth|symrcm` 在 `crates\tl-kernel` 下 0 命中），而在 vendored `third_party\runmat\runmat-runtime\src\builtins\math\linalg\structure\`。**归层仍是 L2（数值内核域）**，但物理位置是 vendored 代码 —— 修它等于动 `third_party\runmat`，与上一单同性质。

| 函数 | 拒绝点 | 机制 |
|---|---|---|
| `ishermitian` | `…\structure\ishermitian.rs:363-390`（`MatrixInput::from_value`），**else 臂 `:380-386`** | 只 match `Tensor`/`LogicalArray`/`ComplexTensor`/`Complex`/`Num`/`Int`/`Bool`；`Value::SparseTensor` 落 else → `ISHERMITIAN_ERROR_INVALID_INPUT`，文案 `"unsupported input type …; expected numeric or logical matrix"` |
| `issymmetric` | `…\structure\issymmetric.rs:363-390` 同构，**else 臂 `:380-386`** | 同上（`ISSYMMETRIC_ERROR_INVALID_INPUT`） |
| `bandwidth` | `…\structure\bandwidth.rs:326-344`（`value_into_tensor_for`），**else 臂 `:336-342`** | 同上（`BANDWIDTH_ERROR_INVALID_INPUT`）；logical 走 `:329` `logical_to_tensor`，但 logical 全矩阵在更早的 extension gate 被挡（§2.2） |
| `symrcm` | `…\structure\symrcm.rs:188-206`（`value_into_tensor_for`），**else 臂 `:198-204`** | 同上（`SYMRCM_ERROR_INVALID_INPUT`） |
| `isdiag`（**正面对照**） | `…\structure\diagonal_triangular.rs:483` `Value::SparseTensor(sparse) => Ok(MatrixInput::Sparse(sparse))`；扫描在 `:689-695` `sparse_satisfies`（**不 densify**） | **这就是正确做法**：sparse 走专门分支、按 CSC 扫描，文案 `"expected numeric, logical, sparse, complex, or gpuArray matrix"` |

**结论（已证）**：四个函数的拒绝是**同一个模式**——`from_value` / `value_into_tensor_for` 的 match **缺 `Value::SparseTensor` 臂**。`isdiag` 的 `diagonal_triangular.rs:483` 证明这条路在本仓库里**已有现成范式**（且明确不 densify），修法不需要新设计。

## 4 与既有缺口是否同源

| 候选 | 结论 | 依据 |
|---|---|---|
| `docs\gaps.md:774-846`（`spfun(1,sparse(2,2))` 静默成功、类型标签与底层脱钩） | **不同源** | 那组是「返回值 class 自称 double 而底层非数值」（标签/表示脱钩）；本组是「结构函数对着一个合法的 `SparseTensor` 值直接拒绝」——**一个是标错，一个是拒收**，修法无交集 |
| `docs\gaps.md:512`（`cplxpair` 两侧都不收 char、只差 identifier） | **不同源** | 那组两侧都拒绝；本组 ML **接受**、TL 拒绝，是行为差不是文案差 |
| `docs\gaps.md` 中 `ishermitian/issymmetric/bandwidth/symrcm` 关键词 | **零命中** ⇒ **新缺口，此前未登记** | `grep` 全文 |

⇒ 本单应作为**新缺口**登记；**不与 `TL-L2-SPARSE-*` 既有条目并单**（无同源证据）。

## 5 风险与阻塞

1. **改的是 vendored 代码**：四文件都在 `third_party\runmat\runmat-runtime\…`，`xtask layers` 的 `OK (13 manifests, 54 edges)` **对它们零覆盖**（只 walk `crates\`+`apps\`，`tools\xtask\src\main.rs:71-73`）。修完不能用分层门当合规证据（这条与上一单同坑）。
2. **修法面比 4 行大**：加 `Value::SparseTensor` 臂只是入口；每个函数还要真能**按 CSC 扫描**（`ishermitian` 要取共轭对称性、`bandwidth` 要算上下带宽、`symrcm` 要建图）。`diagonal_triangular.rs:689` 只解决了「布尔谓词扫描」，`symrcm` 需要一个稀疏图构建路径 —— **工作量不对称，`symrcm` 最重**。
3. **潜在多收（已证存在，未修）**：`int8` 在四个函数上 TL 报的是 `RunMat:compatibility:*IntegerInputExtension`（扩展开关），而 MATLAB 对 int8 一律**拒**。**任何人打开这些扩展就会立刻造出 `symrcm(int8)` 那样的多收**。本单只登记，**不主张改**，但必须写进缺口，否则将来"开个扩展让它通过"会静默造成反向偏差。
4. **`bandwidth(logical)` 是第五个不一致点**，与 sparse 同族不同因（extension gate vs match 缺臂），若只修 sparse 会留下它。
5. **门禁不覆盖**：本组函数是否在 `tests\toolbox_cases\*.json` 里有 sparse 用例**未核**（本单未查），故"修完门禁会绿"这句话本单**不支持**。
6. **未测面**：complex sparse（`sparse(complex(eye(2)))`）、GPU + sparse、单精度 sparse、非方阵 sparse、超大 sparse 全部**未覆盖**。

## 6 结论

**GO-WITH-RISK —— 取证面（三类必答）已闭环，修法面尚需另单获批，本单不修。**

- 必答 1（完整接受矩阵）：✅ 60 格双侧并排，`sparse_probe.m` / `sparse_tl.out` 可复现；分桶 23 SAME / 17 接受性短 / 1 多收 / 19 文案差。
- 必答 2（具体失败点）：✅ 五个 `文件:行` 全给，且**反对照**（`isdiag` 的 `:483/:689` 已正确接受）证明修法范式在仓库里现成。
- 必答 3（同源判定）：✅ **不同源**，`gaps.md` 关键词 **零命中** ⇒ 新缺口。
- 风险：vendored + 分层门零覆盖；`symrcm` 工作量最重；`int8` 潜在多收随扩展开关引爆；`bandwidth(logical)` 第五点；complex/GPU sparse 未测。
- **本单未改任何实现/用例/尺子**；"修"需另单 + 构建窗口，且要先冻结 `third_party\runmat` 全树 `*.rs` sha 清单，否则改动面不可证。

## 7 追加（Leader 2026-12-11 02:27 指令，纯追加，不改上文任何旧句）

1. **修复不在本单**：本单只做取证，`ishermitian` / `issymmetric` / `bandwidth` / `symrcm` 四件的 sparse 接受性修复**不在本单范围**。立项须**新单**，且新单开工前 Leader 应先看本报告 §3（失败点与正面对照）与 §5（风险 1/2/3）的连带面——因为四件共享同一 `match` 缺臂模式，改一件会牵动其余三件的错误文案与 `compatibility:*` 开关面。
2. **`symrcm` 成本必须单列**：四件**不可混计**。`ishermitian` / `issymmetric` / `bandwidth` 的形态是"加一条 `match` 臂 + 复用 `diagonal_triangular.rs:689-695` 的 CSC 扫描（不 densify）"，与 `isdiag` 现成范式同构，属**小改动**；`symrcm` 需要对 sparse 输入构建**稀疏邻接图**并跑 reverse Cuthill–McKee 排序，属**独立实现工作**，成本与前三件**差一个量级**，不得与"加一条 match 臂"合并计价。
3. **门禁是否含 sparse 用例 = 未核（保留原话）**：本单**没有查** `tests\toolbox_cases\*.json` 里是否已存在这四个函数的 sparse 用例，因此本单**不支持**"修完门禁会绿"这句话——该句本轮不写、后续也不得由本报告补出。

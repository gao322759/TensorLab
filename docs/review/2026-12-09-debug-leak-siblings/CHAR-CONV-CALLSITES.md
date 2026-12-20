# `value_into_tensor` 调用面盘点（只读静态扫描；未构建、未改码）

> 目的：回答 `TL-L2-CHAR-IMPLICIT-CONV-FIX` 第一段 / Leader 20:22 指令的四个问题——① 全部调用文件 + 函数；② 与 toolbox 191 清单的差集；③ 每个调用函数「MATLAB 里 char 是否参与数值运算」；④「只改共享入口是否够」。**凡未采到真值一律留空，不推。**
> 执行时间 2026-12-09 20:26–20:38。未起 cargo、未碰 `target\`、未改任何 `.rs`。

## 0 结论摘要（三段式）

| 命题 | 判定 | 依据 |
|---|---|---|
| 「char 进 `dot`/`cross` 只有共享入口一条路」 | **不成立** | `dot.rs:342/344` 走共享入口，但 `dot.rs:467` 另有私有 `value_into_complex_tensor`（无 `CharArray` 分支，`dot.rs:492-495` 报同一文案）；`cross.rs:493-523` 同形。 |
| 「改动点唯一（只修 `common\tensor.rs` 就够）」 | **不成立** | 192 个相关文件中：**187** 个经共享入口；**4 个完全不走共享入口**（`bandwidth` / `ishermitian` / `issymmetric` / `symrcm`，各自 `fn value_into_tensor_for` 私有副本）；**11 个两者都有**（混合，改共享入口只修一半路径）。 |
| 「toolbox 的 191 文件清单可作为全集」 | **不成立（是下界）** | 差集：`theirs ⊂ mine`，`theirs_only=0`、`mine_only=1`（`runmat-vm/src/accel/idioms/stochastic_evolution.rs`，在其「只扫 builtins」范围外）。另其 17 个「本地转换函数」清单里 **`cov.rs` 属误判**（见 §4）。 |

## 1 口径与产出物

扫描范围：`third_party\runmat` 全树 `*.rs`（**含** `runmat-vm` / `runmat-accelerate` / `runmat-value`，不止 builtins），共 **3,272** 个 `.rs`（扫描器自报 `scanned_rs_files=3272`）。

三个入口名（同一 impl 的三张门面，均在 `builtins\common\tensor.rs`）：

| 位置 | 名字 | 说明 |
|---|---|---|
| `tensor.rs:251` | `value_into_tensor_impl` | 真正的 match，只有 `Tensor/LogicalArray/Num/Int/Bool`，**无 `CharArray`**，其余 `other => Err("…unsupported input type…")` |
| `tensor.rs:268` | `value_into_tensor` | 公开门面，名字默认 `"sum"` |
| `tensor.rs:273` | `value_into_tensor_for` | 公开门面，可传名字 |
| `tensor.rs:278` | `value_to_tensor` | 公开门面，`&Value` → clone 后转 |

**v1 → v2 的口径修正（重要，直接影响「谁在调共享入口」）**：v1 只按**名字**匹配（`value_into_tensor_for(` / `value_into_tensor(`），把「调用**本文件自己定义的**同名函数」也算成了「调共享入口」。v2 改为逐调用点分类：

- `SHARED` = 源码里带 `tensor::` 前缀；
- `LOCAL_DEF` = 无前缀，且**本文件定义了同名 fn** ⇒ 实际调的是本地副本；
- `UNKNOWN` = 其余（本仓实测 7 处 / 4 文件，全部是 `use ... {tensor as tensor_utils}` 别名导入，人工核对后**归 SHARED**，见 §3.3）。

**产出物**

| 文件 | bytes | 行数 | sha256 |
|---|---:|---:|---|
| `char_convsites_v2.tsv`（分类明细，含 DEF 行） | 56,487 | 533 | `CE9CAF66F337A20A01BF52DC4E1EC9466068F624DEFF6FDF6DBA19531506D6A5` |
| `char_convsites.tsv`（v1，名字口径，**已被 v2 取代，仅留档**） | 36,678 | 444 | `639C5B221E2C7BA16E6B51EA1C6E8B0FFA1D94F7A8E4028E1BCC4295F9CCE711` |
| `scan_char_convsites_v2.ps1`（扫描器，纯 ASCII，`$PSScriptRoot` 定位） | 5,527 | 115 | `7BE2DD2B5896D1E81D9C9F0889FF9BE6880858D09D8AEABB9666AE0F1126248B` |
| `scan_char_convsites.ps1`（v1 扫描器，留档） | 3,752 | 87 | `49529C11B76FA84C3E3FFD338578218E13737AA87DD8AF1FEBA4472079CF8E56` |

## 2 三层结构与总量

```
value_into_tensor_impl (tensor.rs:251)  ← 唯一实现，缺 CharArray
├── value_into_tensor      (tensor.rs:268)  ← sum.rs 等
├── value_into_tensor_for  (tensor.rs:273)  ← 绝大多数 builtin
└── value_to_tensor        (tensor.rs:278)  ← 少数 builtin

绕过共享入口的「本地副本」（15 个文件各抄一份，全部同样缺 CharArray）
```

| 量 | 数值 | 口径 |
|---|---:|---|
| 相关文件（三种名字任一出现） | **192** | 去重文件 |
| 经共享入口的文件 | **187** | 183（`tensor::` 显式）+ 4（`tensor_utils::` 别名） |
| 完全不走共享入口的文件 | **4** | `bandwidth` `ishermitian` `issymmetric` `symrcm` + （`tensor.rs` 为定义侧，不计） |
| 同时有共享与本地副本的文件 | **11** | 见 §3.2 |
| 本地副本定义 | **15** 处 / 15 文件 | 另有 3 处是 `tensor.rs` 的真门面定义 |
| 共享入口调用点 | **418** + 7 别名 = **425** | 逐调用点 |
| 本地副本调用点 | **76** | 逐调用点 |
| 共享入口的 `file::fn` 去重 | **310**（v1 口径，含本地调用，已被 v2 细分） | — |

## 3 分组明细（Leader 指定的「分组算，不取交集」）

### 3.1 完全走本地副本（改共享入口**不会**触及这 4 个）

| 文件 | 本地定义 | 备注 |
|---|---|---|
| `math/linalg/structure/bandwidth.rs` | `:326 fn value_into_tensor_for` | 调用点 `:373`；文案 `:339` |
| `math/linalg/structure/ishermitian.rs` | `:542 fn value_into_tensor_for` | 同形 |
| `math/linalg/structure/issymmetric.rs` | `:542 fn value_into_tensor_for` | 同形 |
| `math/linalg/structure/symrcm.rs` | `:188 fn value_into_tensor_for` | 同形 |

> 旁注（**事实**，不作解读）：这 4 个文件正是 `TL-L5-DEBUG-LEAK-SIBLINGS` 里打过 `{:?}`→`{}` 补丁的 sparse 函数；`bandwidth.rs:574` 起 `#[cfg(test)]` 另有本地单测。

### 3.2 共享入口 + 本地副本混用（改共享入口只修一半）

| 文件 | SHARED 调用点 | LOCAL 调用点 |
|---|---:|---:|
| `stats/summary/distributions.rs` | 4 | 21 |
| `stats/summary/fitdist.rs` | 3 | 21 |
| `stats/random/distribution_random.rs` | 3 | 7 |
| `stats/summary/qqplot.rs` | 1 | 6 |
| `stats/ml/ridge.rs` | 1 | 3 |
| `stats/random/mvnrnd.rs` | 1 | 3 |
| `stats/summary/corr.rs` | 1 | 3 |
| `stats/summary/descriptive.rs` | 5 | 2 |
| `stats/summary/order_stats.rs` | 2 | 2 |
| `stats/summary/outliers.rs` | 2 | 2 |
| `stats/ml/linkage.rs` | 1 | 1 |

### 3.3 别名导入（`UNKNOWN` 7 处的最终归属）

`pagefun.rs:753/948`、`plotting/ops/hist.rs:533/1820`、`plotting/ops/image.rs:443/491`、`plotting/ops/common/surface_inputs.rs:84` —— 这些文件写 `use crate::builtins::common::{gpu_helpers, tensor as tensor_utils};`，调用形如 `tensor_utils::value_into_tensor_for(...)`，**实际就是共享入口**。已人工逐文件核对 `use` 行后归 `SHARED`。

## 4 与 toolbox 两份清单的差集（Leader 要求：差集呈现，不取交集）

| 对比项 | 我（v2） | toolbox | 差集 |
|---|---:|---:|---|
| 调用面文件 | 192 | 191 | `theirs_only = 0`；`mine_only = 1`：`runmat-vm/src/accel/idioms/stochastic_evolution.rs` |
| 本地转换函数文件 | 16（含 `tensor.rs` 定义侧） | 17（含 `tensor.rs`） | `theirs_only = 1`：`stats/summary/cov.rs`；`mine_only = 0` |

**`cov.rs` 定性订正（只登记事实，不改谁的结论）**：`cov.rs` 确有本地函数 `:854 async fn value_to_tensor_gather`，但它**不是副本**——`:860` 与 `:870` 都把 `other` 交给 `tensor::value_into_tensor_for("cov", other)`。⇒ 对 `cov.rs`，「根本不走 `common\tensor.rs`」不成立；它是**薄别名**，改共享入口会覆盖它。

**另一条对其措辞的订正**：其「这 16 个文件各自复制了一份私有转换函数，根本不走 `common\tensor.rs`」对其中 **11 个** 也不成立——§3.2 那 11 个文件除本地副本外**还有**共享入口调用点。真正「完全不走」的只有 §3.1 的 4 个。

**范围**：toolbox 自报只扫 `builtins\**`，故其 191 是**下界**；我多出的 1 个在 `runmat-vm`，属其范围外，不是它漏扫，是范围声明差异。

## 5 每个调用函数「MATLAB 里 char 是否参与数值运算」

**只填已实测，其余留空**（未采真值不推）。全量 310 个 `file::fn` 的分组见 `char_convsites_v2.tsv`；下表只列已采真值的函数。

| 函数 | 入口 | MATLAB R2026a 实测 | TL（`BB986306…`） | 证据 |
|---|---|---|---|---|
| `cross` | `value_into_tensor_for`（`ops/cross.rs:430-433`） | `cross('abc','def')` = **`-3 6 -3`（成功）**；`cross([1 2 3],'abc')` = `-96 192 -96` | `RunMat:cross:InvalidInput` / `unsupported input type char` | §A2.2 的 C2 / C7 |
| `dot` | `value_into_tensor_for`（`ops/dot.rs:342/344`） | `dot('a','b')` = **9506**（toolbox 20:11 采，我未复算） | `RunMat:dot:InvalidInput`（G1 单已登记） | `TL-L5-DOT-CHAR-IMPLICIT-CONV` |
| `sum` | `value_into_tensor`（`reduction/sum.rs`，名字默认 `"sum"`） | `sum('abc')` = **294** | `RunMat:sum:InvalidInput` 同文案 | 本单 §A2.5 P4 |
| 其余 307 个 `file::fn` | — | **（留空：未采）** | **（未测）** | — |

### 5.1 函数族级实例（Leader 要求单列，不只写一句）

同一次 TL 运行内（`.tmp\ml_cross_conv.m` / `g2_charconv.m`，同一 exe）：

| 探针 | MATLAB | TL | 判读 |
|---|---|---|---|
| `'abc' + 0` | `double [1 3]` = `97 98 99` | `cls=[double]` = `97 98 99` | char 转换能力**存在**（运算符层走的是各 builtin 私有 `char_array_to_tensor`） |
| `'a' * 2` | `194` | `194` | 同上 |
| `double('abc')` | `97 98 99` | `97 98 99` | 显式转换正常 |
| `sum('abc')` | **294** | `RunMat:sum:InvalidInput` | **共享入口缺分支** |
| `cross('abc','def')` | `-3 6 -3` | `RunMat:cross:InvalidInput` | 同一缺口的另一个函数 |

⇒ 缺口性质：**不是「char 不能参与数值运算」，而是「共享转换入口没有被接入 char」**；有本地 helper 的函数（`plus`/`minus`/`ldivide`/`diag`/`kron`/`issorted`/`gpuarray`…见 §6 的 90 文件内联清单）幸免，没复制的（`sum`/`dot`/`cross`/`stats` 族…）全中。

## 6 第三组证据：内联 `unsupported input type` 文案的文件（90 个 / 126 处）

与 §2 的 192 不重叠统计：`runmat-runtime\src\builtins\**` 内共 **90** 个文件、**126** 处内联了 `unsupported input type` 字样（每条对应一个私有转换器或分支），其中 42 个文件同时也在 192 名单里。⇒ **补共享入口不会覆盖这 90 个文件里的私有分支**；这是「改动点不唯一」的第二种来源。

## 7 边界（如实登记）

- **静态扫描的固有限制**：PS 逐行正则 + 向上找最近 `fn` 的归属法，遇到宏展开（`runtime_builtin`）时归属到宏生成函数名不准；已用「`file::fn` 只作参考、文件级数字为准」的办法降低误读。
- 未做「MATLAB 是否对所有 307 个函数都接受 char」的判定：**未采真值 ⇒ 留空**，不得据此认为「其他函数无缺陷」。
- 未验证 `CharArray` 是否应参与 **complex** 路径（`dot('abc', 1+1i)` 这类组合未采真值）⇒ §0 第一条只给「改动点不唯一」的结构事实，不给行为判定。
- 本盘点**不含** `runmat-value` / `runmat-parser` 层的 char 语义（不在入口调用面内）。

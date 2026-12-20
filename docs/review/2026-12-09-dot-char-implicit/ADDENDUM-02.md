# ADDENDUM-02 —— 转换器清单第二次订正：B 组 11 个是「薄别名」，不是复制品

- 被订正件：`ADDENDUM-01.md`（6,400 B / `695C1A882436AA2BA4DEC55C6608F7AA497380428997DF24275DE03731283BBB` / LF 72）中的「B 组｜11 个混用」表述。
- 订正来源：numeric-core-lead 20:39 指出 B 组 11 个也是 gather-then-delegate；我**逐文件读函数体**独立复核成立（未转引其结论）。
- 口径：bytes + sha256 + LF（0x0A）；**本次起若含 CR 会显式标 CR**。

---

## 订正 1｜「16 个复制品」→ 实为 **4 个真旁路 + 12 个薄别名**

判据换成**函数体级**（不再用「有没有同名定义」）：截取本地 def 的完整花括号体，看体内是否出现 `tensor::value_into_tensor_for(...)`，以及体内是否自带 5 个 `Value::` 分支。

| 类 | 数量 | 文件 | 函数体特征 |
|---|---:|---|---|
| **真旁路（必须各自补或改调共享入口）** | **4** | `math\linalg\structure\bandwidth.rs:326`、`ishermitian.rs:542`、`issymmetric.rs:542`、`symrcm.rs:188` | 体长 19 行、**5 个 `Value::` 分支**、**0 处 `tensor::` 共享调用**、无 `CharArray` |
| **薄别名（改共享入口即自动生效，不许再补分支）** | **12** | `stats\ml\linkage.rs:280`、`ridge.rs:291`、`stats\random\distribution_random.rs:191`、`mvnrnd.rs:415`、`stats\summary\corr.rs:379`、`cov.rs:854`、`descriptive.rs:633`、`distributions.rs:742`、`fitdist.rs:1346`、`order_stats.rs:341`、`outliers.rs:802`、`qqplot.rs:371` | 体长 6–14 行、`has_shared_call=true`、`own_5branch=false`（体内只有 `GpuTensor`/`LogicalArray` 等自身前置分支，其余落 `other => tensor::value_into_tensor_for(...)`） |

⇒ `12 = 11（B 组）+ 1（cov.rs）`，与 `ADDENDUM-01` 的 `15 = 4 + 11` 经本轮复核后应改写为 **`16 = 4 旁路 + 12 薄别名`**（16 个文件里，真正要动转换逻辑的只有 4 个）。

## 订正 2｜施工含义（这条最要紧）

**给 11 个 B 组文件补 `CharArray` 分支是错方向**：它们最终的 `other` 分支已经落到共享入口，补本地分支会造成「入口一套、本地一套」分叉——正是我剔除 `cov.rs` 时反对的重复。正确做法：只改 `common\tensor.rs`（共享入口）+ 只改 4 个旁路文件。

## 订正 3｜`descriptive.rs` 的 CharArray 用法不是缺口（接受，已复核）

`descriptive.rs:1472` 与 `:1516`（`tabulate_value`）的 `Value::CharArray(chars) if chars.rows == 1` 是**把 char 当标签/标志字符串**（`'all'` / `'omitnan'` / `'Weights'` 一族 name-value 参数），与 MATLAB `tabulate` 同义，**不是 char→数值隐式转换缺口**。这两行不得列进缺陷面。

## 订正 4｜我自己的文件编码问题（如实交代）

`raw\local_coercers_v2.tsv` 是 **CRLF**（793 B / CR=17 / LF=17 / `4EA72FA6AC54402B4594F2A1AAFE5BDEC18CFD481DD85593FB50573C61EFF143`）——我 20:34 消息里写的「LF 17」是 **0x0A 计数口径**，未声明 CRLF，属披露不足。自本订正起：含 CR 的文件必须同时报 CR。

新版清单 `raw\local_coercers_v3.tsv`（**纯 LF，CR=0**）新增两列 `delegates_to_shared` / `own_5branch`，见 §附件。

---

## 附件三元组

| 文件 | bytes | sha256 | LF | CR |
|---|---|---|---|---|
| `raw\local_coercers_v2.tsv`（旧，CRLF） | 793 | `4EA72FA6AC54402B4594F2A1AAFE5BDEC18CFD481DD85593FB50573C61EFF143` | 17 | **17** |
| `raw\local_coercers_v3.tsv`（新，带两列，纯 LF） | 1,344 | `392B5FD4AB08BDD4CBAFD5EE5A47E75DFF7593562548F84448E1478291F0BF20` | 17 | 0 |
| `raw\verify_bgroup_delegation.cjs`（函数体级判定脚本） | 见旁挂 | 见旁挂 | — | — |

> 本文件自身三元组落旁挂 `raw\ADDENDUM-02.triple.txt`。

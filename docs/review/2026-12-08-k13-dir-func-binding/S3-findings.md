# S3 instrumented dump：K13 机制取证结论（2026-12-09 02:47 构建 / 02:56–02:57 采数）

> exe：`.tmp\k13\s3\dump\tensorlab-k13dump.exe`（= `target\debug\tensorlab.exe` 副本）
> **`180,784,640 B / mtime 2026-12-09 02:47:06.349 / sha256 D0286B78EB3FF1E33A277DF22AFA59CD870A30748ED1705F6A84DAB15C27A91B`**
> **标注：含 K13 诊断补丁，不作基线、不作验收物、不入台账、不进 `target\artifacts\`。**
> 原始数据：`calibration_dump.tsv`（13 格）、`slot_table_dump.tsv`（去重后的全量槽位表 + 调用表，157 行）、`out_dump\*.stderr.bin`（原始 stderr）。

## 1. 结论（机制层面，已从「假设」升为「实测」）

**K13 的错绑是「跨单元 `FunctionId` 被当作全局槽号复用」**，与名字、与文件数、与 `.m` 个数都无关：

- 句柄在**项目单元（unit=1）**创建，携带 `FunctionId(k)`；在该单元里 slot `k` 是**目标函数**（如 `fnA`）。
- 调用发生在**工具箱单元（unit=0）**执行期间；`function_registry` 换成了 unit=0 的表，slot `k` 被解释成 unit=0 的**另一个函数**。
- `local=true`（该 id 在 unit=0 的表里**存在**）⇒ 走本地解析，**不触发名字兜底**；`CallableFallbackPolicy::None` ⇒ 也**不报错** ⇒ **静默错调**。

`min` 格逐行实证（`slot_table_dump.tsv`）：

```
unit=0 slot=2 func=intlinprog src=0        <- 调用方单元, slot 2 = intlinprog
unit=1 slot=2 func=fnA        src=2        <- 句柄创建单元, slot 2 = fnA
CALL  unit=0 id=2 local=true callee=intlinprog   <- 同一个 id=2, 在 unit=0 里解析成 intlinprog
```
`min` 的产物症状 = `NotEnoughInputs`（84 B）—— 拿 `intlinprog` 当目标函数调用，正是这个症状。

**单元编号口径（避免误记）**：`unit=0` = **工具箱单元**（8 个函数：`simulannealbnd/ga/intlinprog/particleswarm/patternsearch/tl_testobj_quad2/tl_testobj_quad3/tl_testobj_scalar1`，全部 `src=0`）；`unit=1` = **项目单元**（`fnA/zam_sa/zaw1/ztry` 等）。句柄在 **unit=1** 创建、在 **unit=0** 执行期被解释。**不要把两者写反**（03:00 曾出现一次口头对调，以本文件与 `slot_table_dump.tsv` 原始行为准）。

`full` 格（94 B = **正确解**）：句柄 `id=5` 在 unit=0 里恰好就是目标函数 `tl_testobj_quad2`，slot 撞对了 ⇒ **同一机制、结果正确**。这解释了「为什么有的格对、有的格错，而错的方式各不相同」：**错到哪个函数只由槽号算术决定**。

**因此判别式最终定稿**：`执行期单元的函数表内容` × `句柄携带的槽号` 共同决定绑定；**槽号是因果变量**（顺序反转实验已证），**"本地存在"不是正确性判据**（`local=true` 在 13 格里 100% 成立，却只有 2 格结果正确）。

## 2. 13 格对账（`compare_dump.tsv` / `calibration_dump.tsv`）

| cell | outB | stdout shaMatch | units | 去重表行 | 句柄 id | local | 实际落到 | 结果 |
|---|---|---|---|---|---|---|---|---|
| min | 84 | YES | 2 | 9 | 2 | true | intlinprog | 错 |
| k1 | 84 | YES | 2 | 10 | 3 | true | particleswarm | 错 |
| k2 | 84 | YES | 2 | 11 | 4 | true | patternsearch | 错 |
| ksa | 84 | YES | 2 | 10 | 3 | true | particleswarm | 错 |
| kw1 | 84 | YES | 2 | 10 | 3 | true | particleswarm | 错 |
| trace2 | 84 | YES | 2 | 10 | 3 | true | particleswarm | 错 |
| idshift3 | 84 | YES | 2 | 10 | 4 | true | patternsearch | 错 |
| k3 | 94 | YES | 2 | 12 | 5 | true | tl_testobj_quad2 | **对** |
| full | 94 | YES | 2 | 12 | 5 | true | tl_testobj_quad2 | **对** |
| k4 | 181 | YES | 2 | 13 | 6 | true | tl_testobj_quad3 | 错 |
| trace1 | 181 | YES | 2 | 13 | 6 | true | tl_testobj_quad3 | 错 |
| idshift | 181 | YES | 2 | 11 | 6 | true | tl_testobj_quad3 | 错 |
| ord4z | 76 | YES | 2 | 12 | 7 | true | tl_testobj_scalar1 | 错 |

- **非干涉闸门通过**：13/13 `shaMatch=YES` ⇒ dump 只写 stderr，stdout 与冻结四态基线**逐字节相同**（`GATE all_stdout_sha_match_baseline=True cells_compared=13`）。
- **on/off 对照**（同 exe，不设 `K13_DUMP`，`calibration_dumpoff.tsv`）：`min/k4/ord4z` 三格 `dumpTable=0 dumpCall=0`、`shaMatch=YES` ⇒ dump 受 env 门控。
- 每格 `distinctCall=1`（k3/full 原始 CALL 行 2,001 条但去重后 1 条 —— 迭代中反复调同一目标函数）。

## 3. 「全量槽位表」的可核对账（Leader 改 2）

`full` 格 unit=1 表（项目单元，合并了 4 个含声明文件）：

```
unit=1 slot=5 func=fnA   src=3
unit=1 slot=6 func=zam_sa src=4
unit=1 slot=7 func=zaw1  src=5
unit=1 slot=8 func=ztry  src=2
```
4 个声明函数 `fnA / zam_sa / zaw1 / ztry` **全部在表内**，且 unit=0 的 8 个函数也逐行打印（含**未被调用**的 `simulannealbnd`、`ga`）⇒ 是**整表遍历**，不是只打被调函数。**无需第二 dump 点。**

## 4. 一条被证伪的旧口径

`predicted_fns.tsv` 里「按含 `function` 声明的文件数排序推 `fnA` 的序号」**全部对不上**（`idEqOrd=NO` 13/13）。真值来自 dump：`fnA` 的真实 `FunctionId` 是 `min→2`、`idshift3→?`、`ord4z→7` 等**合并注册表里的绝对槽号**，不是文件声明序。**该预测表作废**，槽位一律以 `slot_table_dump.tsv` 为准。

## 5. 修法含义（对应 REPORT §12 的 B/D 两路线）

### 5.0 一条必须先说死的结论

**「把 `CallableFallbackPolicy` 改成 `None` 就能拦住错绑」是错的。** 本机制里 `local` 恒为 `true`（13/13），名字兜底与 vm 名字兜底**从头到尾都没有被触发的机会**；`CallableFallbackPolicy::None` 的表达是「不许用名字兜底」，对「id 在本地表里存在、但属于另一个单元」这种情形**在语义上根本不可见**。所以：

- 修复**不能只动** `CallableFallbackPolicy`（`runmat-types\src\identity\callable.rs` 的 `_ => false` 分支也改不动这件事，因为 `BoundFunction` 的路由前提是「能拿到名字」，而现在拿到的是**一个不携带单元信息的整数**）；
- 需要的改动是**让 `FunctionId` 携带单元限定**（或在句柄里额外存创建单元），使「同一 id 在不同单元指向不同函数」在类型层面就不可能——即路线 D；
- 若走路线 B（名字兜底+一致性校验），拦截条件必须精确到「**该 id 在本地表里存在，但其 `source_id` 与句柄创建单元不一致**」；按 `local=false` 判**会全部漏掉**。

- 路线 **D（句柄带创建单元标签）** 能直接消掉本机制：`FunctionId` 只在创建单元内解释，跨单元必须显式换名/换单元，`local=true` 但单元不匹配时**拒绝静默调用**。
- 路线 **B（名字兜底 + 一致性校验）** 的止血点要精确到「**`local=true` 且单元不同**」，不能只按 `local=false` 判（本机制里 `local` 恒为 `true`，按 `local` 判会全部漏掉）。
- 这两条都要 runtime-lead 做非当事人复核 + 全量脚本；触 `instr.rs`（MIR 可见）先报 Leader。

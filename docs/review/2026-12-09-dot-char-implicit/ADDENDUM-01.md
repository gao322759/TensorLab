# ADDENDUM-01 —— 对 `RESULT.md` 两处口径的订正

- 被订正件：`docs\review\2026-12-09-dot-char-implicit\RESULT.md`（12,563 B / `E1DF7957DC0E4D1F57614C312FFAEBDA62306F4E56B65BD8D8C9501724A6D63C` / LF 187）
- **该文件本体一个字节未动**（其三元组已被对外引用）；本文件是追加订正，不取代它。
- 订正缘起：runtime-lead 20:31 的全树扫描（`docs\review\2026-12-09-debug-leak-siblings\CHAR-CONV-CALLSITES.md` 11,084 B / `CE57B74D…94BFBC4`；明细 `char_convsites_v2.tsv` 56,487 B / `CE9CAF66…06D6A5`）——两者均为**转引**，我未复算其 sha。
- 我自算部分：`.tmp\scan_local_coercers_v2.cjs`（2,682 B / `2CCB951173280D679A9FC7E73FBEE0FE8DEDB06C0A4E03FFD34D88C4F2247905` / LF 59）逐文件统计 SHARED / LOCAL 调用点 ⇒ `raw\local_coercers_v2.tsv`（793 B / `4EA72FA6AC54402B4594F2A1AAFE5BDEC18CFD481DD85593FB50573C61EFF143` / LF 17）。
- 口径：bytes + sha256 + **LF（数 0x0A）**。

---

## 订正 1｜撤句：「191 个文件共用同一行共享入口」

| | 内容 |
|---|---|
| **原口径（RESULT.md）** | `charconv-callface-191-files.txt` 191 文件 / 同正则命中 517 处，读作「191 个文件共用 `common\tensor.rs` 这一个入口」，并据此推出「修的是一行共享入口」。 |
| **订正为** | 191 是**builtins 域内命中共享入口相关字样的文件数（下界）**，**不是**「都真的走那一个入口」。实际分成三类：**4 个完全不调共享入口**（`bandwidth` / `ishermitian` / `issymmetric` / `symrcm`，各自定义 `fn value_into_tensor_for`，同样 5 分支、同样缺 `CharArray`）；**11 个混用**（既有共享调用点、也有本地副本调用点）；其余经共享入口。**另有 90 文件 / 126 处内联了同一句 `unsupported input type` 的私有转换器**（与调用面文件部分重叠 42 个），这 90 个既不在 191 也不在「16」里。 |
| **依据** | runtime 全树扫描（转引，见文件头三元组）+ **我的独立复算**（`raw\local_coercers_v2.tsv`）：`LOCAL_ONLY=4`（bandwidth / ishermitian / issymmetric / symrcm，`shared_calls=0`）、`MIXED=11`、`SHARED_ONLY(thin-alias)=1`（cov.rs）。两路分类**逐文件一致**。 |
| **影响** | **定层结论不变**（dot/cross 拒 char 的根因仍是 `common\tensor.rs:251-265` 无 `CharArray` 分支，责任层 L2）。**但「改一处就够」的暗示必须撤**：只改共享入口不覆盖 4 个全绕开文件、不覆盖 11 个混用文件的本地分支、不覆盖 90 文件的私有内联。 |

## 订正 2｜「16 个自建私有转换器」其中 1 个是误判

| | 内容 |
|---|---|
| **原口径（RESULT.md §7 + 我给 runtime / numeric-core 的清单）** | `charconv-local-coercer-17-files.txt` 17 文件（含 `common\tensor.rs` 自身）⇒ 「16 个文件各自复制了同款私有转换函数，不走 `common\tensor.rs`」。 |
| **订正为** | **`stats\summary\cov.rs` 是薄别名，不是复制品**：`:854 async fn value_to_tensor_gather(value: Value)` 只有 `GpuTensor` / `LogicalArray` 两个自身分支，`:860` 与 `:870` 都是 `other => tensor::value_into_tensor_for("cov", other)` ⇒ **它走共享入口**。真正的复制品是 **15 个**：4 个 `LOCAL_ONLY` + 11 个 `MIXED`。 |
| **依据** | 我直读 `cov.rs:854-871`（原文见下）；我的扫描 `raw\local_coercers_v2.tsv` 中该行为 `local_defs=0 / shared_calls=2 / local_calls=0 / class=SHARED_ONLY(thin-alias)`。 |
| **影响** | 15 = 4 + 11 与上一条完全自洽（算术校验通过）。**给 numeric-core-lead 的 16 处清单需按「4 全绕开 / 11 部分绕开」重述**，不是「16 个都不走共享入口」。 |

`cov.rs:854-862` 原文（读取时文件未改动）：

```rust
async fn value_to_tensor_gather(value: Value) -> BuiltinResult<Tensor> {
    match value {
        Value::GpuTensor(handle) => gpu_helpers::gather_tensor_async(&handle).await,
        Value::LogicalArray(logical) => {
            tensor::logical_to_tensor(&logical).map_err(cov_internal_error)
        }
        other => tensor::value_into_tensor_for("cov", other).map_err(cov_internal_error),
    }
}
```

## 订正 3｜误判的机制（方法学，供后续扫描复用）

v1 生成器（`.tmp\scan_charconv_face.cjs`）用**名字子串**判「本地副本」，因此：

1. `cov.rs` 的 `value_to_tensor_gather` 含子串 `value_to_tensor` ⇒ 被误记为 LOCAL_DEF（实为薄别名）；
2. 反向也错：11 个混用文件里既有 `tensor::value_into_tensor_for(...)` 又有无前缀的同名本地调用，v1 只看「本文件有没有同名定义」⇒ 把它们整体记成「不走共享入口」。

⇒ 正确判据必须是**逐调用点**分 `tensor::` / `tensor_utils::` 前缀（SHARED）与裸名（LOCAL），本订正的 `raw\local_coercers_v2.tsv` 即按此重算。
这与 K13「同名不同体」同族：**名字相同不等于实现相同，也不等于调用同一个实现。**

---

## 未订正（仍然成立的部分）

- 责任层 **L2**；根因 `third_party\runmat\runmat-runtime\src\builtins\common\tensor.rs:251-265` 无 `Value::CharArray` 分支；`dot.rs:341-344` / `cross.rs:430-433` 均调 `tensor::value_into_tensor_for`。
- 32 个 builtin 的 `*CharacterInputExtension` 兼容门是**另一族**（char 已实现、被 compatibility 门关掉），与本次转换缺口不同根因。
- 191 是**下界**（仅扫 `builtins\**\*.rs`，未含 `runmat-vm` / `runmat-accelerate` / `runmat-value`）；runtime 全树多出的 1 个文件 `runmat-vm\src\accel\idioms\stochastic_evolution.rs` 属范围差，非漏扫。
- 转引（未复算）：`cross('abc','def') = [-3 6 -3]`、`sum('abc') = 294`，引自 runtime-lead 20:31 消息（其 exe `BB986306…` + R2026a `-batch`）。

---

## 附件三元组（本追加段）

| 文件 | bytes | sha256 | LF |
|---|---|---|---|
| `ADDENDUM-01.md`（本文件） | 见 `raw\ADDENDUM-01.triple.txt` | 同左 | 同左 |
| `raw\local_coercers_v2.tsv` | 793 | `4EA72FA6AC54402B4594F2A1AAFE5BDEC18CFD481DD85593FB50573C61EFF143` | 17 |
| `.tmp\scan_local_coercers_v2.cjs`（生成器） | 2,682 | `2CCB951173280D679A9FC7E73FBEE0FE8DEDB06C0A4E03FFD34D88C4F2247905` | 59 |

> 本文件自身的三元组不写进本文件（**度量信息不得写在被度量对象内部**），落在旁挂 `raw\ADDENDUM-01.triple.txt`。

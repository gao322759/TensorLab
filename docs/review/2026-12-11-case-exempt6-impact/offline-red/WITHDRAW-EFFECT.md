# 撤豁免（6 名大小写豁免）离线红清单

- 出具：platform-eng-lead，2026-12-11T05:0x
- 触发：team-leader 2026-12-11 04:51:48 —— **不走「先改断言」，实现与断言同批提交**；先交「撤豁免后会红哪些条目」作为 numeric 的验收清单
- 产物：`exempt6_redlist_v2.ps1`（脚本）/ `redlist.out.txt`（输出）。**每个数字脚本派生**，无手写常量

---

## 0 结论

| 项 | 值 |
|---|---|
| `catalog\tests.rs` 中 `builtin_catalog_entry_by_name("…")` 调用点 | **11** |
| 撤豁免（精确匹配）后会 miss 的调用点 | **1** |
| 会变红的 `#[test]` 条目 | **1**：`migrated_registry_is_valid_and_case_insensitive` |
| 红的位置 | `catalog\tests.rs:117` 的 `builtin_catalog_entry_by_name("FULL")`（`:113-124` 函数的第 5 行） |
| 其余 10 个调用点 | 全为**规范小写**字面量（`zeros`/`full`/`abs`/`gather`/`struct`/`feval`），精确匹配下**照旧命中** |

⇒ **numeric 的验收清单只有 1 条断言。** `:113-124` 与「6 名不再大小写不敏感」的实现**同批提交**即闭合；此后任何红都是真红。

---

## 1 为什么撤豁免只可能红这一条（机制）

1. 6 个 catalog entry 的 `identity.name` **全部是小写**（脚本从 `catalog\definitions\*.rs` 派生，EXPECT=6 / ACTUAL=6）：

   | entry | 来源文件 |
   |---|---|
   | `abs` | `catalog\definitions\math.rs` |
   | `feval` | `catalog\definitions\introspection.rs` |
   | `full` | `catalog\definitions\array.rs` |
   | `gather` | `catalog\definitions\acceleration.rs` |
   | `struct` | `catalog\definitions\aggregate.rs` |
   | `zeros` | `catalog\definitions\array.rs` |

2. 大小写豁免的**唯一实现点**：`catalog\registry.rs:26` `entry.identity.name.eq_ignore_ascii_case(name)`（该文件内 `eq_ignore_ascii_case` 出现次数 = **1**）。
   ⇒ 撤豁免 = 把 `:26` 改成 `==`。**没有第二个地方能改变这个 lookup 的命中。**
3. 因此「哪些调用点会 miss」是**纯确定性**问题：只看每个调用点的字面量与 entry 名是否逐字节相等。11 个调用点里只有 `:117` 传的是 `"FULL"`（大写），其余全小写。

---

## 2 全部 11 个调用点（脚本原样输出）

```
  :117   literal="FULL"    hit_exact=False hit_icase=True   test_fn=migrated_registry_is_valid_and_case_insensitive
  :144   literal="zeros"   hit_exact=True  hit_icase=True   test_fn=zeros_contract_uses_literal_dimensions_class_and_like_residency
  :175   literal="zeros"   hit_exact=True  hit_icase=True   test_fn=zeros_contract_uses_literal_dimensions_class_and_like_residency
  :205   literal="full"    hit_exact=True  hit_icase=True   test_fn=full_contract_densifies_sparse_facts_without_losing_class_shape_or_residency
  :238   literal="abs"     hit_exact=True  hit_icase=True   test_fn=abs_contract_preserves_class_shape_storage_and_residency_but_makes_complex_real
  :273   literal="gather"  hit_exact=True  hit_icase=True   test_fn=gather_contract_maps_corresponding_outputs_to_host_and_checks_output_count
  :290   literal="gather"  hit_exact=True  hit_icase=True   test_fn=gather_contract_maps_corresponding_outputs_to_host_and_checks_output_count
  :316   literal="struct"  hit_exact=True  hit_icase=True   test_fn=struct_contract_tracks_literal_field_names_and_value_facts
  :352   literal="feval"   hit_exact=True  hit_icase=True   test_fn=feval_contract_preserves_known_callable_outputs_and_dynamic_effects
  :375   literal="feval"   hit_exact=True  hit_icase=True   test_fn=feval_contract_preserves_known_callable_outputs_and_dynamic_effects
  :389   literal="feval"   hit_exact=True  hit_icase=True   test_fn=feval_contract_preserves_known_callable_outputs_and_dynamic_effects
```

**R17 自检**：`EXPECT_CALLS`（裸调用 `builtin_catalog_entry_by_name(` 计数）= 11，`ACTUAL_CALLS`（带字面量参数计数）= 11，`EQUAL=True`；分母 > 0 先断言通过。

**in-tree 只读件七元（脚本采）**：`catalog\registry.rs` 741 B / `E50733328D50CEDF3F17BFE6EE0ED77A5217A0474FA23CFF20D63772F48BC639` / LF 27 / CR 0；`catalog\tests.rs` 14,622 B / `2489CE93584FA1FBF1A901C9224F1FD398FD0E75F9CF87E9385A24058E6E2819` / LF 400 / CR 0。

---

## 3 我没做、也不该假装做了的

1. **没编译、没跑 `cargo test`**。构建窗在占（`tl-commands` 正在编），不为一份证明去抢 `target` 锁；且真跑需要在树内改 `registry.rs` 或做临时 crate 复制，前者违反「in-tree 一个字节不动」。
   ⇒ 本清单是「**精确匹配谓词 + 全量调用点枚举**」的静态归约，**结论对「哪些断言会 miss」是确定性的**（不依赖运行）。
   ⇒ 要真跑：`cargo test -p runmat-builtins catalog::tests`（窗口内，约 1 次编译），跑前把 `:26` 改成 `==`，跑完还原并用上面的七元校验 `EQUALS_PRE`。
2. **不覆盖 L2 语言层**：`builtins\src\lib.rs` 的小写键 HashMap、`builtin_name_is_known`、`runmat-hir` 的 `is_builtin` 对 `.m` 脚本 `ZEROS(2)` 这类大写调用的行为，属**另一批**（`TL-L5`/L2 实现侧）。
3. 全仓（`third_party\runmat`）扫这 6 名的非小写字面量，除 `:117` 外只命中**显示标签**（`Value::Struct(_) => "Struct"`、`zplane.rs:542` 的图例 `"Zeros"`），**不是 lookup，不会红**。

---

## 4 给 numeric 的验收口径（一句话）

> 改 `registry.rs:26` 为精确匹配 **＋** 同一批把 `catalog\tests.rs:117` 的 `"FULL"` 改成 `"full"`（或改成显式断言「大写不再命中」）—— 两条同时进，`cargo test -p runmat-builtins` 除这两处外**不应有任何新增红**；若有，那是实现引起的真回归。

> **固化三元组（2026-12-07 18:1x 落盘，本文件即复跑口径的 canonical 定义）**：
> 路径 `docs/testing/shared16-rerun-scope.md` ／ 字节 `10528` ／ 行数 `116`（`ReadAllLines` 口径，含本块 4 行） ／ sha256 `A334CF0F49557E69E5EBF97292B47E5E978DB1E0B6D4311AC119BE9E3192588C` ／ mtime `2026-12-07 18:17:47 +08:00` ／ 行尾 LF、无 BOM。
> **sha256 校验范围（字节级，不依赖任何脚本）**：**第 4 个 `0x0A` 之后至文件末字节**（本机实测：该 `0x0A` 的 0-based 偏移 `1077`，body 起始偏移 `1078`，body 字节数 `9450`）——即 `body_sha256`。自引用不可能收敛，故把唯一含 sha 的本块（前 4 行）排除在校验范围外；复核可用 `Get-FileHash`/`certutil` 对切出的这段字节求值，或跑 `tools/analysis/bytecheck_scope_doc.cjs`（按字节切片，不重建字符串）。
> 整文件 sha256（含本块）**仅供参考、不作为校验口径**（任何编辑都会改变它，且本块内含 body sha 时它不收敛）；mtime 只记录、不用来推断内容。
# `TL-FULL-FROZEN-RERUN` 复跑范围：shared 16 函数 / 112 条用例（权威清单 + 复现路径）

> **本名单为按 `458 报告` 统计规则重建所得，不是既有书面名单**。
> `docs/` 里关于「shared 16」只有**计数**的三处书面出处，没有任何一处枚举出函数名：
> `docs/review/2026-12-07-458fn-which-all.md:9-13`（controllib 14 + optimlib 2 + 其他 1）、同文 `:94`/`:97`（「其他」经 which -all 复核后为 0 ⇒ shared 合计 16）、
> `docs/review/2026-12-07-final-regate-prep.md:218`（「458 用例函数里只有 controllib 14 + optimlib 2 落在 `toolbox\shared`，已在分母内」）。
> 本文件按该报告**自己写下的规则**重建：**重建结果 14+2=16、用例 112 条，与报告计数逐项吻合**（见 §4 断言，全部 PASS）。
> 若后续有人拿到真正的书面名单且与本表不符，**以书面名单为准并在本文件追加勘误，不要静默改表**。

**位置说明**：本文件是复跑口径的 canonical 定义，故落在 `docs/testing/` 而不是 `target/`（`target/` 会被 `cargo clean` 清空）。生成器落在 `tools/analysis/`——`tools/` 根目录是门禁脚本区（`gates.ps1`/`run-gates.ps1`/`check_facade_bypass.py`/`xtask/`），约定「`tools/*.ps1|py` 即门禁」，本脚本是只读分析器、不参与门禁判定，混入根目录会破坏该约定。

## 1. 口径裁定（team-leader 2026-12-07 18:06，三条理由）

**采用口径①：16 函数 / 112 条**。

1. **分母必须等于既有冻结分母**：458 报告的 `16` 与 `final-regate-prep.md:218` 的复述是既有分母；复跑目的是**在不动分母的前提下重测**。口径②（去掉 5 个 @类方法命中、加回 `resize`）虽然更像「严格规则」，但它把 112 变成 84 = **换分母**，新旧数字不可比，故否。
2. **`resize` 不能加**：它的 shared 命中是 `toolbox\shared\sigbldr\private\resize.p`——private、加密 `.p`，且不是我们实现的那一层，加进来等于塞一个永远无法对拍的函数。
3. **口径③（宽松「任一命中含 `\shared\`」= 28 个）直接否**：含无关产品的同名方法，会把分母掺水。

## 2. shared 16 函数 → 用例条数对照表（合计必须能自己加一遍 = 112）

| # | 函数 | 用例 json | normal | boundary | abnormal | 合计 | matlab:true |
|---:|---|---|---:|---:|---:|---:|---|
| 1 | `bodemag` | `control.json` | 3 | 2 | 2 | 7 | 是 |
| 2 | `evalfr` † | `control.json` | 3 | 2 | 2 | 7 | 是 |
| 3 | `fmincon` | `optimization.json` | 3 | 2 | 2 | 7 | 是 |
| 4 | `isct` † | `control.json` | 3 | 2 | 2 | 7 | 是 |
| 5 | `isdt` † | `control.json` | 3 | 2 | 2 | 7 | 是 |
| 6 | `lsqlin` | `optimization.json` | 3 | 2 | 2 | 7 | 是 |
| 7 | `parallel` | `control.json` | 3 | 2 | 2 | 7 | 是 |
| 8 | `pzplot` | `control.json` | 3 | 2 | 2 | 7 | 是 |
| 9 | `ss2tf` | `control.json` | 3 | 2 | 2 | 7 | 是 |
| 10 | `ss2zp` | `control.json` | 3 | 2 | 2 | 7 | 是 |
| 11 | `ssdata` † | `control.json` | 3 | 2 | 2 | 7 | 是 |
| 12 | `tf2ss` | `control.json` | 3 | 2 | 2 | 7 | 是 |
| 13 | `tf2zp` | `control.json` | 3 | 2 | 2 | 7 | 是 |
| 14 | `tfdata` † | `control.json` | 3 | 2 | 2 | 7 | 是 |
| 15 | `zp2ss` | `control.json` | 3 | 2 | 2 | 7 | 是 |
| 16 | `zp2tf` | `control.json` | 3 | 2 | 2 | 7 | 是 |
| — | **合计（16 个函数）** | — | **48** | **32** | **32** | **112** | 16/16 是 |

分布：`control.json` 14 个函数（98 条）+ `optimization.json` 2 个函数（14 条）= 112 条；每个函数都是 3 normal + 2 boundary + 2 abnormal = 7 条。

### 2.1 脚注：哪 5 个是「@类方法命中」（不影响范围，只影响解读）

† 标记的 5 个函数，其 `which -all` 首条真实命中落在 **`toolbox\shared\controllib\engine\@DynamicSystem\`**——即 MATLAB 侧是 **tf/ss 对象的方法**，不是自由函数：

`evalfr`、`isct`、`isdt`、`ssdata`、`tfdata`（各 7 条，共 35 条）

⇒ **复跑报告必须对这 5 个单独点一句**：若用例实际走的是 TF/SS 类方法，其 PASS 只能读作「类方法路径通过」，**不得读成「同名自由函数实现通过」**。本注只为解读留痕，**不是改范围**（范围仍是 16 / 112）。

## 3. 两条铁律（复跑报告写作约束，正文级）

1. **112 是 3051 的严格子集，禁止在报告里把两者相加**。`112 ⊂ 3051`（16 个函数全部 `matlab:true`）。桶相加必须等于分母：报告里 112 只能作为 3051 的**子段**出现，八桶（PASS/FAIL/WARN/KNOWN/KNOWN-CASE/SKIP/TIMEOUT/CRASH）对 112 求和必须 = 112，对 3051 求和必须 = 3051，**任何 3051+112 的写法都是错的**。
2. **非 matlab 的 172 条在复跑里是 `SKIP`，不是「通过」**。`SKIP ＝ 未校验`。`0 FAIL` 不构成通过结论：任一段的通过条件仍是 **`PASS ≥ 1 且 SKIP = 0 且 INC = 0`**；若 shared 段（或任何段）实际全是 SKIP，该段**等于没测**，报告必须原话写明「该段未测」，不得以「无 FAIL」代替。

## 4. 复现路径（一键复算 16 与 112）

生成器脚本：`tools/analysis/shared16_repro.cjs`（**只读**：读 1 个 tsv + 32 个用例 json，不执行二进制、不跑用例）

```
cd F:/软件开发/TensorLab
node tools/analysis/shared16_repro.cjs --print   # 打印统计与断言，不写文件
node tools/analysis/shared16_repro.cjs           # 同上，并重写本文件（docs/testing/shared16-rerun-scope.md）
```

输入与校验值（复算时先核下面三个 sha，对不上就不要相信本表）：

| 输入 | 大小 | sha256 |
|---|---:|---|
| `.tmp/k2probe/refetch/which_all.tsv` | 103915 B | `EE75EFFD30512005E1B107C2178D4925A7593B232ADD90BAFFFBDCBF265FA74A` |
| `tests/toolbox_cases/control.json` | 22744 B | `49B44547738288BD5A0E4120960E89CFAEEABA0ABC1AC6FA5CBC9C868D4D7CB9` |
| `tests/toolbox_cases/optimization.json` | 10755 B | `1564B5601B9796A73AEBD9460349EFA4F1A12EC0E7D573C616C72DBB57ACC2B6` |

判定规则（脚本 §1 注释同步）：`which -all` 按 ` ;; ` 分段 → **跳过 `built-in (...)` 行** → 取第一条 → 含 `\shared\` 且不含 `\private\` ⇒ 计入。**不跳过** `\@Class\` 类方法命中。

断言（脚本内硬断言，任一失败打印 FAIL；生成时全部 PASS）：

| 断言 | 结果（生成时） |
|---|---|
| shared 函数数 == 16 | PASS |
| shared 用例合计 == 112 | PASS |
| controllib 命中 == 14 | PASS |
| optimlib 命中 == 2 | PASS |
| 16 个全部能在现役用例集找到 | PASS |
| 16 个全部 matlab:true | PASS |
| 112 是 matlab:true 用例的子集(<=3051) | PASS |
| 表内 normal+boundary+abnormal 三列各自求和 == 48/32/32 | PASS |

**本文件的校验口径**：用文件头第 3 行的**字节级定义**——第 4 个 `0x0A` 之后至文件末字节即 `body_sha256` 的范围（本机实测偏移与 body 字节数已登记在头块里）；复核脚本 `tools/analysis/bytecheck_scope_doc.cjs` 直接按字节切片求 sha，不重建字符串、不依赖生成器内部状态。**整文件 sha256 仅供参考、不作为校验口径**。

## 5. 附：被否掉的两个口径（仅供解读，**不入复跑范围**）

| 口径 | 判定规则 | 函数数 | 用例数 | 与口径①的差异 | 裁定 |
|---|---|---:|---:|---|---|
| ① 采用 | 首条真实命中含 `\shared\`（允许 @类方法、排除 private） | 16 | 112 | — | **采用** |
| ② 严格 | 同上但**跳过** `\@Class\` 命中，且把 private 命中（`resize`）算回 shared | 12 | 84 | 少 evalfr/isct/isdt/ssdata/tfdata 5 个、多 `resize` 1 个 | 否（换分母） |
| ③ 宽松 | 任一命中含 `\shared\`（含无关产品同名方法） | 28 | — | 掺入 12 个无关命中（`margin`/`fscanf`/`range`/`extract` 等） | 否（掺水） |

## 6. 本次统计的环境事实（只统计，未跑用例）

- 现役用例集：`tests/toolbox_cases/` 32 个 json / **458 条函数** / **3223 条用例**
- `matlab:true`：**434 个函数 / 3051 条用例**；`matlab` 非 true：**172 条**（复跑中为 SKIP）
- 本表 shared 段：**16 个函数 / 112 条**，全部落在上面 3051 条之内
- 统计口径：TL 侧只读统计，未启动 `tensorlab` 二进制、未启动 MATLAB。

## 7. 沿革

- 2026-12-07 18:07 首版落在 `target/k55/shared16_rerun_scope.md`（7,257 B / 100 行 / sha256 `E6E9853FA9F4794274366D0565FA0058EBD8CADDD640190D0CE88ABE279E0318`），Leader 复核通过但指出「`target/` 会被 `cargo clean` 清掉，尺子不能放那里」。
- 2026-12-07 18:1x 搬迁至本路径，生成器从 `target/k55/shared16_repro.cjs` 移到 `tools/analysis/shared16_repro.cjs`；文内所有指针已由生成器按新路径重排（非手工替换）。
- 2026-12-07 18:17 按 Leader 裁定第 2 次修订：把校验范围从「去掉开头 4 行」改成**字节级定义**（第 4 个 `0x0A` 之后至文件末字节，头块内实测登记偏移与 body 字节数），使不读脚本也能独立复现；并标注整文件 sha256 **仅供参考、不作为校验口径**。上一版为 9,345 B / 113 行 / body sha256 `EEF8C15B7CCA146280215DC17D837E36210027BCF4A88EFB35EB8906BD4294BE`，本版数值见文件头（不在此硬编码，避免自引用）。
- `target/k55/shared16_rerun_scope.md` **保留作为当时产物**，已在其首行标注 `superseded by docs/testing/shared16-rerun-scope.md`，后人勿引用。

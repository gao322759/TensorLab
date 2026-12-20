# FINAL REPORT —— 2026-12-09-final-regate（修复后收口）

> 本文件按 `raw\FINAL-REPORT-SKELETON.md`（7,022 B / `7e432716…09c04`）逐节填写，**不增删章节、不改字段名**。
> 度量信息不写在被度量对象内部（R2）：**本文件自身的 bytes / 行数 / sha256 不入本文件**，只由末尾「旁挂锚点」给出。
> 引用纪律：活对象（`ERRATA.md`）只引条目 `E-00X`，不引整体 sha；exe 观测一律带 `(中间产物)` / `(最终·已冻结)` 标签。
> **未采集项一律写「本轮未采集」并说明谁该采，不写「通过」，不用侧路产物替代**（§8 自检项 1）。

---

## §0 运行前提与等待边界

| 字段 | 内容（本轮实际） |
|---|---|
| 谁在等 | platform-eng-lead（看板 `TL-FINAL-REGATE` → 21:31 被取消 → 由 `TL-FINAL-FILL-AND-METRIC` 承接） |
| 等到什么 (a) | **已满足**：numeric 报最终 exe 三元组 `target\debug\tensorlab.exe` = **180,847,104 B / 08:44:36.129 / `bb986306a5732a154d307afdee85ad4931a30773b3aad7c7f3ca8d8330cd79de`**，标签 **(最终·已冻结)** |
| 等到什么 (b) | **部分满足**：runtime P5 行为级通过已在同一 exe 上给出；其函数覆盖数 / 格数 / 残留 `{:?}` 站点数按 runtime 消息原文照录，**本报告不转述** |
| 两条缺一 | 未触发（两条均到） |
| 自设上限 | **无** |
| 在场方式 | 待命方式在场；未被判定停滞 |

**exe 绑定贯穿性**：32 段对拍全部挂同一 sha，中途未变；**冻结未破**。

---

## §1 覆盖表（角色 / 状态 / 结论 / 关键证据）

> **本表只填 platform-eng-lead 一行**。其余角色的状态与结论须由**该角色自评后**填入，本报告**不代写、不推断**（骨架 §1 注释：行数 = 名册角色数，收口时逐行补）。
> 状态列取值范围：`GO` / `GO-WITH-RISK` / `NO-GO` / `BLOCKED`（四段式原词）。

| 角色 | 状态 | 结论 | 关键证据（定位） |
|---|---|---|---|
| team-leader | 待该角色自评 | — | — |
| numeric-core-lead | 待该角色自评 | — | — |
| runtime-lead | 待该角色自评 | — | — |
| toolbox-lead | 待该角色自评 | — | — |
| viz-lead | 待该角色自评 | — | — |
| app-ide-lead | 待该角色自评 | — | — |
| **platform-eng-lead** | **GO-WITH-RISK** | 对拍 32 段口径已闭合、恒等式 32/32 成立、失败面 10 条已分诊；**但「绿」的含义比看起来窄**（四处门禁盲区 + 756 条 PASS 未比对身份 + 覆盖不完整），故不判 GO | §2.2 原文；§4 锚点表；`raw\SEG-TABLE-FULL-32.md`、`raw\PASS-BOTH-ERROR-NO-ID-COMPARE.md`、`raw\WARN-58-COMPOSITION.md`、`raw\WARN-ACCEPTED-INVALID-01.tsv` |

---

## §2 门禁原文栏

### §2.1 分层门（`cargo xtask layers`）

- 命令原文：**本轮未采集**（本单范围 = 对拍口径收口 + FINAL 填表，未由 platform-eng 起 layers 进程）。
- 结论：**不得引用任何历史 layers 结果代替本轮**。
- **必须随附的限定语（Leader 2026-12-09 21:28 定，一字不简化）**：
  > 「分层门通过」仅指 `tl-*` 13 crate / 54 条边之间的越层；`third_party\runmat` 不在扫描范围，L1–L8 指向 `runmat-*` 的依赖方向**无任何规则校验**。「tl-kernel 之外禁止 `use runmat_core`」目前唯一机械证据是 B3 的 grep 结果，**layers 门不校验它**。两个证据来源覆盖不同面，**不得互相背书**。
- 该盲区已登记 **K67**（`docs\gaps.md`），证据 `docs\review\2026-12-09-debug-leak-siblings\LAYERS-COVERAGE-B.md`（4,979 B，**runtime-lead 自报级**）。

### §2.2 对拍（`tests\toolbox_compare.mjs` + `check_case_count.ps1`）

- 命令原文（每段一进程，逐段替换 `<SEG>` / `<CAT>`）：
  ```bat
  cmd /c "node tests\toolbox_compare.mjs --category <CAT> > docs\review\2026-12-09-final-regate\raw\COMPARE_<SEG>_<CAT>.log 2>&1"
  powershell -NoProfile -ExecutionPolicy Bypass -File docs\review\2026-12-09-final-regate\check_case_count.ps1 -Log <该段 log> [-ExpectedPassed N -ExpectedCases M]
  ```
  （`>` 必须经 `cmd /c` 重定向；PowerShell 原生 `>` 写 UTF-16LE）
- 起止时刻：**32 段，逐段独立进程**，起止时刻逐段记在对应 `COMPARE_seg*.log` 与 `SEG-LOG-LINE-ANCHOR.md`。**未合并多段到同一进程**（Leader 20:38 立规后已整改，seg15/16/17 的合批旧份已改名归档并单进程重跑，新旧 summary 完全一致）。
- EXIT：逐段记于 log 末尾；**10 条 FAIL 所在段 exit 1，其余 0**。
- 输出原文：32 份 `raw\COMPARE_seg*.log` + 32 份 `raw\toolbox-report_seg*.md`（**每份只含本段用例**，实测：seg01 54 行＝54 例、seg03 224 行、seg28 252 行、seg32 77 行）。
- `check_case_count.ps1` 逐项 PASS/FAIL：守卫本体 `6,161 B / 138 行 / `4407f1f03e55ec9b774d46faf6cdcba170580050f726471659a366e49c4855e9``（**未修改**）；每段执行留痕见各 `COMPARE_*.log` 尾部 `CASECOUNT_VERDICT=` 行。
- 跑前跑后树三态：exe 三元组 32 段不变（`bb986306…79de` / 180,847,104 B / 08:44:36.129）。
- 采集人：platform-eng-lead。
- **主门禁状态栏（必填）**：**已跑** —— 32 段全量，原文见上列 32 份 log 与 32 份段报告。

**八桶实测（32 段合计，恒等式 32/32 MATCH，`MISMATCH=0`）**

| 总例 | decl | passed | failed | warn | known | known_case | skipped | MF_PASS | MF_WARN |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 3,241 | 3,097 | 2,930 | 10 | 153 | 40 | 4 | 104 | 29 | 11 |

**核算恒等式（唯一判据，Leader 2026-12-09 21:00 裁定，替代已作废的减法判据）**

```
passed = decl − failed − warn − known − known_case + MF_WARN + MF_PASS
校验：3,241 = 3,097 + 144，  144 = 29 + 11 + 104
```

**`passed 2930` 的构成（Leader 21:18 批拆两行，固定写法）**

> `passed 2930 = 数值比对通过 2174 + 双方均报错但 message/identifier 未比对 756`

- **2174 由减法得出**（2930 − 756），**不是独立逐条计数**，不得表述成独立实测。
- **756 不是「通过」、也不是「失败」**：它是「**双方都失败、身份未比对**」。八桶里仍记 PASS，八桶和仍为 3,241。逐段数见 `raw\PASS-BOTH-ERROR-NO-ID-COMPARE.md`（2,436 B / `4cc530ce…6123b1`，**机器生成，非手抄**）。
- **`2930` 这个词单独出现即误导，两行必须同时出现。**

**`failed = 10`（存量，非本轮回归）**：seg03 `zp2ss-normal-1/2/3` + `zp2ss-boundary-5`；seg24 `fmincon-boundary-5`、`lsqlin-boundary-5`；seg30 `glmfit-normal-1/2/3` + `glmfit-boundary-5`。全部为 `tl=ok / ml=ok` 的数值差异，已与 `TL-RERUN-10FAIL-TRIAGE` 逐条对上。清单见 `raw\FAILED-CASES-ALL.md`（2,244 B / `dc940cbf…f2dae`）。

**`warn = 153` 的构成（必须分列，只报总数等于黑箱）**

| 子类 | 条数 | 定性 |
|---|---:|---|
| `accepted_invalid` | 95 | TL 接受越界输入；三态：期望写错 63 / 不可判 10 / TL真缺陷 21 / 待双侧原文 1 |
| `tl_strict` | 32 | TL 报错、MATLAB 接受 ⇒ 「TL 可能过严」的候选面 |
| `ml_err` | 23 | MATLAB 报错、TL 成功 ⇒ 多为用例期望写错或 MATLAB 侧状态残留 |
| `both_err` | 0 | **尺子的假零**：该类在 `toolbox_compare.mjs:718` 就被判掉，真实条数 756（见上） |
| `other` | 3 | `findpeaks-normal-1/2/3` 数值一致但形状不同 |

明细见 `raw\WARN-58-COMPOSITION.md`（7,112 B / `4b66617c…240d`，**机器生成**）与 `raw\WARN-ACCEPTED-INVALID-01.tsv`（**23,839 B / 97 行 = 1 注释 + 1 表头 + 95 数据** / `924c023b…928a`）。

**四处门禁盲区（本轮收口，一并列出）**

| # | 位置 | 后果 | 条数 |
|---|---|---|---:|
| 1 | `toolbox_compare.mjs:718-721` `if (tl.ok) verdict="WARN"` | TL 接受越界即记 WARN，**不看 MATLAB 侧** | 95 |
| 2 | `:745-752` 双方均报错只拼 detail、不比对 message/identifier | 因 `:718` 先拦截，**该分支在 WARN 桶内实际为 0**；真正生效的是下一行 `else` 默认给 PASS | 756 |
| 3 | `c.matlab=false` 时 `else` **不给 verdict 赋值** ⇒ 默认 PASS | 无 MATLAB 对照却记 PASS | 29（MF_PASS） |
| 4 | `xtask layers` 对 L1–L8 的 `runmat-*` 外部依赖 `continue` **零校验** | 「0 违规」在 runmat 方向无含义 | 5 条边（K67） |

> **一句话概括**：`toolbox_compare.mjs:718-728` **该分支自始至终不读 MATLAB 的 message / identifier**，且**不区分「有没有 MATLAB 对照」**——这正是 756（有对照）与 29（无对照）同源的原因。**该分支共产出 127 条 WARN + 785 条 PASS（合计 912）。**

### §2.3 测试（`cargo test`）

- 命令原文：**本轮未采集**（同上，超出本单范围）。
- **已知限制（必须随附）**：42 个 test target **仅 13 个有执行证据**，标 **`COVERAGE_INCOMPLETE`**。**任何「测试全过」的表述在本轮不成立。**

### §2.4 格式（`cargo fmt --all --check`）

- 命令原文：**本轮未采集**。
- **禁止**写「FORMAT 通过」（§3 禁用措辞）。

### §2.5 树状态与树标签（本轮新增机制）

**事实（2026-12-09 22:05:28 采）**

| 对象 | 状态 | 三元组 |
|---|---|---|
| exe | **未变** | `target\debug\tensorlab.exe` / 180,847,104 B / 08:44:36.129 / `bb986306a5732a154d307afdee85ad4931a30773b3aad7c7f3ca8d8330cd79de` **(最终·已冻结)** |
| **m 树** | **已变** | `toolbox\ml_sparfun_spfun\spfun.m` 21:45 由 889 B / `0A6F868E…396C7A` → **1,732 B / `91D509B8EAE55B81435EAAEFA34118BC1C400C2993FE4E2A9FA36E94DDEAEC65`** |

> ⇒ **32/32 段对拍描述的是「exe + 变更前 m 树」，不是当前树。** 凡引用 32 段结论处，必须同时说明它基于哪棵树。**「exe 没变」不等于「树没变」。**

**TREE_LABEL 机制（Leader 21:55 批，本轮落地）**

- **v1 脚本**（3,875 B / 86 / 0 / `71ede21ba37aa03e0d7edae389a54d52fd6bf3b804099c64fa8c3810a6bcb58e`，22:04:45）—— **已被 v2（11,086 B / `01c7999a…2b550`）取代，仅留作演进记录；v1 与它的两份读数一律作废。** 演进原因见下「v2 修正」表。
- v1 的一份实测旁挂件 `raw\TREE-LABEL-20261209-220528-after-spfun-seg28b.txt`（718 B / `b92161aa…c3cb`）同时作废，**不得再引其指纹值**。
- 指纹定义：`fp = sha256(join(CRLF, sorted "relpath<TAB>bytes<TAB>sha256"))`，**Ordinal 排序**（避开本地化）；`m_tree` 扫 `toolbox\**\*.m`，`runmat_tree` 扫 `third_party\runmat\**\*.rs`。
- 首次输出（旁挂件 `raw\TREE-LABEL-20261209-220528-after-spfun-seg28b.txt` = 718 B / 8 / 8 / `b92161aa0736fce53fdeb234a5d3064d44b3912a55a6de211ad688f6f477c3cb`）：

```
TREE_LABEL exe=bb986306a5732a154d307afdee85ad4931a30773b3aad7c7f3ca8d8330cd79de exe_bytes=180847104
           m_tree=085a48346800937efff7aea0c41dccdcf7f8ff7db20089150a131aef7bf0a5e6
           runmat_tree=21b0244ec7d5ee224de6d4c40353b007f3f3adcf2ad3c2351807bc52a81a73d2
           ts=20261209-220528 tag=after-spfun-seg28b
```

- **规矩：没有 TREE_LABEL 的 compare 结果一律不采信**；例外须显式说明并指明基于哪棵树。
- **实现踩坑（已记入方法段）**：PS 5.1 按 ANSI（本机 GBK）读 **BOM-less `.ps1`**，脚本内中文路径字面量被写成乱码 ⇒ 首版直接报 `exe missing`。修法：脚本 **ASCII-only**，Root 从 `$PSScriptRoot` 上溯三级推导。

**TREE_LABEL v2（2026-12-09 22:13 Leader 复核后修正，v1 覆盖不足作废）**

Leader 指出 v1 两个硬缺陷，均已修：

| 缺陷 | v1 | v2 |
|---|---|---|
| **覆盖范围窄** | `toolbox` 只哈希 `*.m`；`third_party\runmat` 只哈希 `*.rs` ⇒ **改 `Cargo.toml` / `build.rs` / `Cargo.lock` 指纹不动** | **两棵树都走「除 `target/`、`.git/`、`node_modules/` 外全部文件」**；实际文件数 **toolbox 537 / runmat 3,623** |
| **灵敏度未证** | 两次读数相同 ⇒ 既可解释成「树没变」，也可解释成「脚本返回常数」，**输出上无法区分** | 新增 `-SelfTest` **变异自检**：复制真实树 → 改 1 字节 → 要求指纹变 |

**变异自检实测（2026-12-09 22:15:05，`raw\TREE-LABEL-MUTATION-PROBE-20261209-221505.txt` = 1,076 B）**

| 树 | 文件数 | 变异 | fp 前 | fp 后 | 变了 |
|---|---:|---|---|---|---|
| m_tree | 537 | `solve.m` 追加 0x20（+1 B） | `1f873289bf5a6121842c4f04cc9156ed180c73214a894b7d3afe2320a12f0ec2` | `36cb6e10b934e5c76c321b0df97ad59c50e8eba25d396df40f8c448eadaaca4e` | **True** |
| runmat_tree | 40（真实 `*.rs` 子集） | `mod.rs` 追加 0x20（+1 B） | `d52db34f64581756949420079cbd6e08864f11f938b20884f11c317a1db2dc51` | `89167b2a69eb71d6a3f18137409eb36ffaf19649978bc3e1b983f9183993a7a4` | **True** |

`MUTATION_PROBE_VERDICT both_changed=True` —— **指纹对 1 字节改动敏感，不是常数。**

**v2 正式读数（2026-12-09 22:16:43，`raw\TREE-LABEL-20261209-221643-v2-allfiles.txt` = 1,088 B）**

```
TREE_LABEL exe=bb986306…79de exe_bytes=180847104
           m_tree=6a1a55f21045512ef72a963fdcf27da23aef517819548b0ac19a30ecc0e13fd5 m_tree_files=537
           runmat_tree=385170818d91625498ea3fe5567f9ec879e8df024910efed696ee94f59787b81 runmat_tree_files=3623
           ts=20261209-221643 tag=v2-allfiles
```

> v1（`085a4834…5e6` / `21b0244e…3d2`，22:05 / 22:08 两份）**因覆盖范围不足作废**，不得再引。

**m_tree 指纹走盘上文件，不走 git —— 这一条同时是救命的和打脸的**

- **救命**：`toolbox` 盘上 **529 个 `.m`**，git 只跟踪 **107 个** ⇒ **422 个不在版本控制里**。指纹走 `Get-ChildItem`（盘上真值），所以这 422 个只要被改，指纹**照样会动**。若指纹改成走 git 索引，这 422 个的改动将完全不可见。
- **打脸**：反过来，**「被跟踪」也不能当作「内容可取回」的证明**。422 个的构成（本轮实测，`git ls-files` 三口径求和 = 529）：

| 口径 | 数 | 含义 | git 能否取回内容 |
|---|---:|---|---|
| tracked | **107** | 已入库 | 能（`git show HEAD:<path>`） |
| untracked，未被忽略 | **307** | 从未 `add`；`check-ignore spfun.m` 退出码 1 ⇒ **不是被忽略** | **不能** |
| untracked，被 `.gitignore` 忽略 | **115** | 连 `add` 都进不去 | **不能**（永久） |
| **合计** | **529** | ✓ 与盘上 `.m` 数一致 | **可回取 107 / 529 = 20.2%** |

> ⇒ **「m 树可回取性：107 / 529（20.2%）」**，逐文件用 `git ls-files --error-unmatch <path>` 判定，**禁止按目录推定**（`imnoise.m` tracked、`spfun.m` untracked，同一目录内两种都有）。
> **⇒ 这直接推翻「改动前有 sha 清单就够了」的说法，并给方法段第 10 条补上量级：不是个别漏，是 79.8% 的 m 文件 git 救不回。**

**同 size ≠ 内容一致（本轮实证）**：3 份 rerun 段报告与原件 **bytes 完全相同、sha256 全不同**（非确定源：归档戳 `tl-<8位>-<6位>`，35/35 份各含 1 处；`tempname()` 具名，含 tempname 的段 6 个）⇒ **段报告的 bytes/sha 只能当时点快照，不能当「内容没变」的证据**。

### §2.5b 硬禁则与「可验收物 ≠ 可从版本库重建的物」

**硬禁则（2026-12-09 22:17 Leader 立，platform 确认遵守并转达）**

> **不得对 `third_party\runmat` 下任何文件执行 `git checkout --` / `git restore` / `git stash`（含 `-p` 与目录级批量）。**

理由不是推测，是逐字 diff：`runmat-runtime\src\builtins\common\tensor.rs` 的**未提交改动就是 debug-leak 修复本体**（`:10` 引入 `class_name_for_value`；`:260-262`、`:578-580` 把 `{:?}` 换成 `{}` + 类名），工作树版 42,554 B / `93BACC8BB21824747FD84585C1408C27907015560441B7ECED7B4BA4693C685C`。**回退它 = 静默撤销一单已验收的修复，且没有任何人会收到报错。** `runmat-core\src\session\compile.rs` 的 B1/v2 同样只在工作树（`HEAD` 命中 0）。
**需要「干净基线」时：用快照副本 + 独立临时检出，不要在共享工作树上做任何 restore 类操作。**

**本轮实测的三层不可回取（同一病根，三个面）**

| 层 | 事实 | 可回取率 |
|---|---|---|
| m 树（`toolbox`） | 盘上 **529** 个 `.m` = tracked **107** + untracked 未忽略 **307** + 被 `.gitignore` 忽略 **115** | **107 / 529 = 20.2%** |
| runmat 树 | `HEAD=64ac33b3f17c0303f08e7453eaf1ce3f78e83131`；debug-leak 修复本体**只在工作树** | 该修复**不在任何版本库中** |
| 单个实例 | `spfun.m` 修前 889 B / `0A6F868E…396C7A`：`git ls-files --error-unmatch` → `pathspec did not match`；`git ls-files -- toolbox/ml_sparfun_spfun` = **0**（盘上 1 个） | **修前内容已永久丢失，只剩 sha 清单** |

> **K73 = m 树可回取性 107 / 529（20.2%）**，逐文件 `git ls-files --error-unmatch <path>` 判定，**禁止按目录推定**（`toolbox/image/imnoise.m` tracked、`toolbox/ml_sparfun_spfun/spfun.m` untracked，同属 toolbox）。

**⇒ 结论句（Leader 2026-12-09 22:17 指定写入）**

> **可验收物 ≠ 可从版本库重建的物。**
> 冻结 exe `BB986306…79DE`（180,847,104 B / 08:44:36.129）**无法由 `HEAD=64ac33b` 重建**：`tensor.rs` mtime **2026-12-07 19:55:39**，早于构建 1 天多，其未提交改动**极可能已编进 exe**（**推断，未实测**）。
> ⇒ 本轮所有「通过」绑定的都是**盘上那一份物**，不是仓库那一份。能证明「这一份是什么」的只有**冻结三元组 + 树指纹快照**。

### §2.6 本轮 seg28b 与编号增量

**seg28b（唯一在变更后 m 树上跑过的段落）**

| 字段 | 值 |
|---|---|
| log | `raw\COMPARE_seg28_sparfun_rerun2.log` = 2,261 B / 43 行 / LF 43 / CR 0 / `2b2b05206d5469b96266a8988e9caea124762986d36f059e9a39f9b76402fcd1` |
| 六数 | `passed/failed/warn/known/known_case/skipped` = **252 / 0 / 0 / 0 / 0 / 0**，decl 252，timeout 0 / crash 0 |
| 关键行号 | summary 在 **第 41 行**；`MATLAB R2026a (252 cases)` 在 **第 37 行** |
| 守卫 | `check_case_count.ps1` **9/9 PASS，exit 0** |
| 段报告 | `raw\toolbox-report_seg28_sparfun_rerun2.md` = 55,800 B / **535 文件行 / 252 用例行** / `6ee83fe65cc3208aefb62a99de173d13969355cfd9400a519aa8879c111afd7c`，归档戳 `20261209-215056` |
| 主报告 | 先备份为 `raw\toolbox-report_prev_seg32_2147.md`（20,062 B / `6f9f9894…`），**未覆盖原件** |

> **seg28b 的 FAIL=0 不能证明 `spfun` 修好了** —— `spfun-abnormal-7` 的 detail 修前修后**逐字相同**（`Not enough input arguments.`），因为改的是 identifier 而报告不记 identifier。详见 §2.5 引出的决策单页 `raw\SPFUN-ABNORMAL7-IDENTITY-BLIND.md`。

**编号增量（K68–K72，正文见 `docs\gaps.md`）**

| 编号 | 一句话 | 状态位 |
|---|---|---|
| K68 | `CharArray` 用 Rust `char` 标量存储 ⇒ 代理区 D800–DFFF 在编码上不可表示（另含 `RunMat CharArray scalar-value storage` 漏网格登记） | `[已确认]` |
| K69 | 6 构造器负尺寸截断 —— **MATLAB 同样截断到 0，全对齐** | **`[已排除]`** |
| K70 | `narginchk` identifier 不一致（`RunMat:NotEnoughInputs` vs `MATLAB:narginchk:notEnoughInputs`） | `[待验证]`（MATLAB 侧待一手采） |
| K71 | `map_err(|_|)` 吞原始错误，**模式级 3 处**（`fitdist.rs:1350-1351` / `classification_linear.rs:754` / `:1526`），**单条立项不拆三** | `[已确认·自报级]` |
| K72 | `toolbox\` 内部 **17 处**跨文件同名主函数（K13 同族，单独定号） | `[已确认·自报级]` |
| **K73** | **m 树可回取性 107 / 529（20.2%）**；回取依赖**人工重建**，不依赖版本库 | `[已确认]` |
| **K74** | 行数度量被解码器污染：裸 `Get-Content` 吞 `0x0A`，**109 个文件系统性偏小** | `[已确认]` |
| **K75** | 错误信息**同名前缀连写两次**（`〈函数名〉: 〈函数名〉: …` 形态），`histcounts` 反向缺外层前缀 —— **单独立单，不混 CHAR 批** | `[已确认]` |
| **K76 ★本轮最重★** | `toolbox_compare.mjs:328-368` 一个 `try/catch` 合并「被测函数失败」与「harness 序列化失败」⇒ **4 条 abnormal PASS 是假 PASS** | `[已确认]` |
| **K77** | `class(y)`=`double` 而 `real(y)` 报「不支持 double」—— **自相矛盾** | `[已确认]` |
| **K78 ★假 PASS★** | **4 条 `passed` 的判定由 harness 自己的失败冒充**（`spfun-abnormal-6` / `nccreate-abnormal-6` / `str2mat-abnormal-7` / `strvcat-abnormal-7`） | `[已确认]` |
| （推算，**未生效**） | **若把 K78 四条改判为 FAIL 后的推算值：`passed` 2,926 / `failed` 14** —— **需用户批准改判据才生效；不得与 `2930/10` 并列成「两种结果」** | `[推算·未生效]` |

---

## §3 口径栏

- **bytes**：`[System.IO.File]::ReadAllBytes($p).Length`。
- **行数口径 B**：`ReadAllLines` 行数（本报告全部行数按此）；**LF 与 CR 必须并列报出**。
- **口径 A**：`(Get-Content).Count` —— **本报告不采用**；与他人数字对齐时注明「对方为口径 A」。
- **跨版本比较**：只比 `bytes + sha256`，不比行数、不比时间戳。
- **三元组定义**：路径 / bytes / sha256（小写十六进制全文，不截断）。
- **标签纪律**：exe 观测带 `(中间产物)` / `(最终·已冻结)`。
- **援引等级**：`自报级（未复核）` / `platform 复核`（须附自行复跑命令原文）。**他人 sha 抄一遍不算采过。**
- **数字优先级（本单惯例，Leader 2026-12-09 21:24 立）**：**消息正文里手打数字与文件冲突时，一律以文件为准**；能被复算的锚必须**全 64 位**，缩写只可用于指路。
- **行数口径（2026-12-09 22:19 Leader 立，本轮实扫 109 个文件证实）**：
  1. 行数**必须同时报 LF 计数** —— LF 与编码无关，是唯一不随解码器变的真值。
  2. 三数一致性：`A(UTF8) == B(ReadAllLines)`；**无尾换行 `LF = B − 1`，有尾换行 `LF = B`**；不满足即自检失败。
  3. **只给一个数 = 没有数**。未注明 `-Encoding UTF8` 的单值行数，一律复算或标「口径不明·不采信」。
  4. 口径 A 完整写法固定为 `(Get-Content -Encoding UTF8).Count`。
  5. **根因**：PS 5.1 `Get-Content` 按 ANSI/GBK 解码 UTF-8，CJK 尾字节落在 GBK 前导区（0x81–0xFE）时吞掉紧跟的 `0x0A` ⇒ 行数**系统性偏小**，偏差与 CJK 密度成正比。实测：`kernel-notes.md` 裸 437 / 真 **1,136**（−699）；`FINAL-REPORT.md` 裸 283 / 真 363（−80）；`gaps.STEP1-2131.md` 裸 559 / 真 560（**连 1 行都会被吞**）。全表见 `raw\METRIC-DEFECTS-TREE-FP-AND-LINE-COUNT.md`。
  6. **元规矩已移出本报告**（2026-12-09 22:38 team-leader 口令：元规矩不进 FINAL、不进 `gaps.md`、不进施工单）：原第 6/7/8 条（**R1 引用证据可逐字定位** / **R2 件数须带真实读数时刻、T 与 N 同源** / **R3 时刻与读数不同源**）连同其后的 R4–R12 全部收在 **`docs\review\2026-12-09-final-regate\META-RULES.md`**（**R1–R12，编号为该文件内唯一索引**）。**本表不记录该文件的三元组** —— 它仍会增长，任何写死在此的指纹都会立即过期；**需要核验时直接对 `META-RULES.md` 取三元组，不要引用本行**。理由：**引用不变量（R 编号），不引用变量（字节数）**；与 R9 同源，见 **R12：会变的被指向物的指纹，不得写进静止的指向者**。。本节只保留**度量口径**（第 1–5 条），不再重复纪律条文 —— 纪律条文里「出现即作废」的数字不在这里再写一遍。
- **禁用措辞清单**：最终树指纹 / 树已冻结 / 无越层变更 / 源码无漂移 / TL 宽于 MATLAB / FORMAT 通过 / 段 A 通过。

---

## §4 证据附录（锚点表）

> 复算命令统一为：
> ```powershell
> $p='<路径>'
> $b=[IO.File]::ReadAllBytes($p)
> "$($b.Length)  $((Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToLower())"
> [IO.File]::ReadAllLines($p).Count
> ```

| 路径 | bytes | 行数口径 B（LF / CR） | sha256 | 采集时刻 | 备注 |
|---|---:|---|---|---|---|
| `target\debug\tensorlab.exe` | 180,847,104 | 二进制，不适用 | `bb986306a5732a154d307afdee85ad4931a30773b3aad7c7f3ca8d8330cd79de` | 08:44:36.129 | **(最终·已冻结)**，32 段全程未变 |
| `docs\gaps.md` | **196,586** | **854 / 854** | `a004338b3f96ae7923626ca48cf382abd7ba533ce4cb606dbcbad20c4c738d81` | 22:41 | 含 **K62–K78 + K65 补记**，**17 个状态位**；K69=`[已排除]`；**K73 已订正「永久丢失」→「回取依赖人工重建」**；**K78 = 假 PASS 独立立项**（4 条 case_id 点名；`2926/14` 已标 `[推算·未生效]`）；`PREFIX_IDENTICAL=True`（对 `gaps.PRE-2238`） |
| `…\raw\METRIC-DEFECTS-TREE-FP-AND-LINE-COUNT.md` | 8,474 | 134 / 0 | `6578fb1484b401f2fe3f79f6cab790846cbf31136d627390ffe30863bd071486` | 22:23 | 树指纹自检 + 行数 sweep 全表（含复算命令） |
| `…\check_tree_label.ps1` **v2** | 11,086 | 230 / 0 | `01c7999aa42ffe400e5ac6b996f794c20612f908ff998fd7a1e838d21202b550` | 22:14 | 全文件覆盖 + `-SelfTest` 变异自检；**v1 3,634 B 作废** |
| `…\raw\TREE-LABEL-MUTATION-PROBE-20261209-221505.txt` | 1,076 | 20 / 20 | `14acfd26e9025ade87ab114fba00c8a7c725a945a9e231a8e4eed1ab91a9dd69` | 22:15:05 | **灵敏度证明** `both_changed=True` |
| `…\raw\TREE-LABEL-20261209-221643-v2-allfiles.txt` | 1,088 | 10 / 10 | `0bda511830bd68dcd40d8c731c2d7cd6a30ca1b28b906c4b6a32005c54f3607c` | 22:16:43 | **v2 正式读数**（m 537 / runmat 3,623 文件） |
| `…\raw\gaps.PRE-2224.md` | 176,451 | 695 / 695 | `46e16648612187b56340b3f2d812519224fe6aafdee800c02f496b9a67fdac83` | 22:24 | K73/K74 追加前快照 |
| `docs\review\2026-12-09-final-regate\raw\SEG-TABLE-FULL-32.md` | 10,158 | 76 / 76（§5 改写后） | `fb5154517cb67af9bb55bdf5b0e0c826a2d352205a2696ba06516e1439d584f0` | 21:34 | 32 段汇总表 |
| `…\raw\FAILED-CASES-ALL.md` | 2,244 | 22 / 22 | `dc940cbf6070dca5bebf883d1f5eded898f816ae72aa90f059bbce4b208f2dae` | 21:11 | 10 条 FAIL 清单 |
| `…\raw\WARN-ACCEPTED-INVALID-01.tsv` | 23,839 | 97 / 97 | `924c023b6b75c66c2fe9cb3c697f02437049fac828194c4236f1d8678c28928a` | 21:34 | 1 注释 + 1 表头 + 95 数据 |
| `…\raw\PASS-BOTH-ERROR-NO-ID-COMPARE.md` | 2,436 | 67 / 67 | `4cc530ce7a65a9ee2440d8be59fd1d91d2904ac80ba6bf92a0383243216123b1` | 21:18 | 756 条逐段数 |
| `…\raw\WARN-58-COMPOSITION.md` | 7,112 | 101 / 101 | `4b66617c4500eff03f0987e30e7c86c652f207539486058ad58cc86d7d49240d` | 21:37 | 58 条构成 |
| `…\raw\SEG-LOG-LINE-ANCHOR.md` | 5,861 | 40 / 40 | `b15390605f91657fa45df48f55be2031ab3f7251ba21c59c159787752a3526bb` | 21:14 | 32 段 log 行号锚点 |
| `…\raw\gaps.PRE-2128.md` | 153,562 | 559 / 559 | `0582cea0f0d8764904ec5a22fac2f0e5a7f25b14cbe121d7bea1fe6fef218667` | 21:28 | **gaps.md 追加前快照**（第三方据此可复核 PREFIX_IDENTICAL） |
| `…\raw\gaps.STEP1-2131.md` | 154,588 | 560 / 560 | `ab272b784c8ddb74177330c995a24c83cee1fb569d06cb4d63bb0a59e83c1c0b` | 21:31 | 三步替换后的中间快照 |
| `…\raw\FINAL-REPORT-SKELETON.md` | 7,022 | — | `7e432716bb786fd2268ce8d43bb1d54afb99994d190f630c35977fa246f09c04` | 07:29:28 | 本报告依据的骨架 |
| `docs\review\2026-12-09-final-regate\check_case_count.ps1` | 6,161 | 138 / 0 | `4407f1f03e55ec9b774d46faf6cdcba170580050f726471659a366e49c4855e9` | 04:39:12 | **守卫，未修改** |
| `tests\toolbox_compare.mjs` | 52,060 | 969 / 0 | `4cccd0eab7c4b4f4d7b8c79f1ce84908c1ccf2f3a1e725ab68b93b015d8b8f35` | 19:33 | **尺子，未修改** |
| `tests\toolbox_cases\*.json`（32 个） | 384,579（合计） | — | 逐文件未在此列 | 21:28 | 用例集，未修改 |
| `docs\review\2026-12-09-debug-leak-siblings\WHITELIST-19.md` **v2** | 24,622 | 237 / 0 | `24aaa7a63311a86292a2b27de4106f3b2843bda7bd3d12ca428bd41ce4f0b465` | 21:28 | **platform 复采一致**；v1 `F09CC877…DEB8B3` 作废 |
| `docs\review\2026-12-09-debug-leak-siblings\LAYERS-COVERAGE-B.md` | 4,979（自报） | 未采集 | 未采集 | — | **runtime-lead 自报级** |
| `…\raw\SPFUN-ABNORMAL7-IDENTITY-BLIND.md` | 5,360 | 78 / 0 | `b4d6d2f32263314bdf8e790bfe5d0d8bd45428823beaf8c5699bb11a7fb21d85` | 22:03 | **决策单页**，原文呈用户裁「是否改尺子」 |
| `…\raw\gaps.PRE-2147.md` | 164,826 | 622 / 622 | `e1908c026b2292f94894d36fe00e7e0831701ad82cfb4db459c5b5089890fd2d` | 21:45:54 | gaps 追加前快照 |
| `…\raw\gaps.PRE-2159.md` | 169,466 | 651 / 651 | `bc972ec541a446cf9d8bd85b06965599cd39ff3a90b7333226e768b63933e021` | **21:47:25** | **状态位回补前快照**（文件名按计划时刻取，实际落盘 21:47:25） |
| `…\raw\gaps.PRE-2200.md` | 169,669 | 651 / 651 | `b35998741a79fc8ab55bae5ad1157b0b6e92fe07e19657e0ff9834ee9f9d59c1` | 21:59:28 | **K69 翻转 + K70/K71/K72 追加前快照** |
| `…\raw\`（目录整体） | **在 2026-12-09 22:34:38.409 有 155 件 / 3,948,065 B（非递归）**；**在 2026-12-09 22:34:38.417 有 156 件 / 3,960,380 B（递归 `-Recurse`）** | — | 目录不适用 | 22:34:38 | **件数是移动目标**：两口径差 **1 件 / 12,315 B** = `raw\cmdorig\CMDOORIG-STATUS.md`（12,315 B / mtime 04:15:38.885）。**必须写成「在 T 时刻有 N 件」，T 为真实读数时刻（毫秒级）、不许估不许取整**；只给件数不给 T 等同没有数（§3 第 7 条）。**本行前一版报「22:36:31 / 154 件」已作废** —— 那个时刻是编的，件数取自更早的约 22:31（`gaps.PRE-2240.md` 落盘于 22:32:33.944 之前），**时刻与件数不同源** |

**未入表的载体**：`ADDENDUM-02-NS-ARITY.md`、`ADDENDUM-02-VERSIONS.md`、`EVIDENCE.md`、`K64-K65-K66-REG-v2-gaps.md`、`char-datflow-r3-*.md` 等 —— 按 Leader 2026-12-09 21:28 定的**全队标准**（度量不得写在被度量对象内部），**sha 由各载体自报，platform 不代签**；`docs\gaps.md` 正文已同步撤除代签的 `9D0B70B8…E0B`。

---

## §5 未验证项栏

| 项 | 当前定性 | 为何未验证（缺什么） | 升级为「已验证」所需的最小证据 |
|---|---|---|---|
| 覆盖完整性 | **未验证** | 42 个 test target 仅 13 个有执行证据（`COVERAGE_INCOMPLETE`） | 对 42 个 target 逐个 `--list` 并各跑一次，留 exit + 输出原文 |
| `cargo xtask layers`（本轮） | **未验证** | 本单未起 layers 进程 | 在 `bb986306…79de` 树上跑一次并粘贴原文 |
| `cargo test` / `cargo fmt`（本轮） | **未验证** | 同上 | 同上 |
| `runmat-*` 层的分层归属 | **未验证** | `third_party\runmat` 不在 layers 扫描范围（K67） | 给 `runmat-*` 定义层号并纳入扫描，或明确声明「不参与分层」 |
| 「tl-kernel 之外禁止 `use runmat_core`」 | **部分验证** | 唯一机械证据是 B3 的 grep（runtime 自报 0 处越层），layers 门不校验 | 引入专门的 grep 门禁并留 exit code；或把该铁律写进 layers 规则 |
| 桌面 UI 显示 `err.identifier` | **部分验证（读码推断）** | 未实跑：现存 exe 为 2026-12-07 构建、`frontendDist` 构建期打包、二进制非明文 | 在桌面端实跑一例错误并截图/抓 DOM，留 `err.identifier` 实际渲染文本 |
| CLI / MCP 不显示 identifier | **已验证** | 实测 4 格 + `apps\tl-cli\src\main.rs:496`、`tl-mcp-server\src\main.rs:183` 只打 `err.message` | —（已足） |
| `double(char(65535))` MATLAB 侧 | **未验证** | numeric 尚未采（不得写「未知」） | 一行 MATLAB 真值输出 |
| `imnoise` 四格 M 脚本 | **未验证** | `ML_sp4.m` 1,496 B / `34C96FE7…B207` **未跑**（等 M 窗） | 一次 `-batch` 运行 + stdout/stderr/exit 三元组 |
| `zeros(-1)` 尺寸校验（K69） | **已排除**（真值已取，不再是缺口） | — 已不成立：**MATLAB R2026a 同样把负尺寸截断到 0**（`ml_zeros_neg.out.bin` 236 B / `8909AA5E…198B`），`zeros(-1)` / `zeros(-1,2)` / `zeros(2,-1)` / `ones(-1)` / `rand(-1)` **五格全 NO_ERROR 且与 TL 同形** | 已足（**numeric 自报级，platform 未复算**；如需一手复核须持 M 窗） |
| **K70 `narginchk` identifier 的 MATLAB 侧** | **部分验证** | TL 侧有 toolbox 一手原文（`spfun_p3_caps.stdout.txt` 258 B / `D6528C90…9090` 第 2–3 行）；MATLAB 侧只是**引自 numeric 的 ARGC 22 格**，toolbox 与 platform 都没复算 | 一格 `-batch`（约 20 s）：`arity_probe(1)` 的 `err.identifier` 原文 + stdout/stderr/exit 三元组 |
| **U1a / U1b / U1c / U3 四格的 identifier 修前修后原文** | **未验证** | 段报告 detail 列**只记 message、不记 identifier**，这四格在报告里结构上不可见；须 toolbox 行级探针补 | 四格 × 两版（修前/修后）共 8 条 `id=` 原文 + 文件三元组 |
| **32 段结果的树标签** | **部分验证** | 仅 seg28b 之后有 TREE_LABEL；前 32 段是**变更前 m 树**，无标签（当时机制未立） | 不补跑（会破坏「exe 绑定」前提），改为**在每条引用处显式注明「基于变更前 m 树」** |
| **`result_fingerprint` 列** | **未验证** | Leader 已批定义 `sha256(case_id<TAB>bucket 按 case_id 排序拼接)`，**TSV 尚未增该列** | 在 `WARN-ACCEPTED-INVALID-01.tsv` 与后续段总表各增一列并复算 |
| 10 条 FAIL 的修复后状态 | **未验证** | 本轮只分诊未修；改写后需重跑同段 | 修完后同段重跑，`zp2ss`/`glmfit`/`fmincon`/`lsqlin` 全部转绿并留 log |

---

## §6 分歧原样保留栏

| 分歧点 | 甲方原措辞 | 乙方原措辞 | 各自证据定位 | 是否已由实测推翻 | 待裁决 |
|---|---|---|---|---|---|
| `toolbox_compare.mjs:718-721` 是否改尺子 | platform-eng：该分支 `tl.ok ⇒ WARN` 吞掉「MATLAB 报错、TL 静默」的 21 条；**改尺子须用户批** | Leader：材料原文呈交用户，**不代批** | `toolbox_compare.mjs:718-728`；`raw\WARN-ACCEPTED-INVALID-01.tsv` 三态列 | 未推翻 | **待用户** |
| `passed 2930` 是否拆两行 | platform-eng：建议拆「数值比对 2174 + 双方报错 756」 | Leader：**批拆**，写法固定、2174 标「由减法得出」 | `raw\PASS-BOTH-ERROR-NO-ID-COMPARE.md` | **已裁（Leader 21:18）** | 已结 |
| 段报告副本是否为「累计报告」 | Leader 21:18：是累计报告 | platform-eng 21:33 实测：**只含本段**（seg01 54 行 / seg03 224 行 / seg28 252 行 / seg32 77 行） | `raw\toolbox-report_seg*.md` 逐份行数 | **已由实测推翻（platform，总表 §5）**，Leader 21:35 认责 | 已结 |
| `K63` 是否含类型层 | numeric：类型层「无归一动作、设计如此」 | Leader 21:18：正文**只写**「`Saturate` 缺少适用边界的显式声明」，类型层剔出 | `docs\gaps.md` K63 正文 | **已裁（Leader 21:18）** | 已结 |
| **`spfun-abnormal-6` 修前到底是「报错」还是「静默成功」** | **compare 报告侧**：原件 `raw\toolbox-report_seg28_sparfun.md` 记 TL 报错 `real: invalid input: unsupported input type double; expected numeric, logical, or char input` | **toolbox 侧**：按 `tests\toolbox_cases\sparfun.json:556`（即 `y=spfun(1,sparse(2,2));`，套内编号 abnormal-6）直测修前，得 **NOERR、静默成功、无 message** | 报告侧：`toolbox_compare.mjs:364` + `:387` 证 detail = m 内 `err.message` 原文，且 platform 用当前树复跑两格与 seg28b **逐字一致**（`raw\SPFUN-ABNORMAL7-IDENTITY-BLIND.md`）；toolbox 侧：**无文件三元组** | **已由实测裁定（platform 22:27，K76）**：**双方都对，矛盾不在同一层** —— 修前 `spfun` 确实**静默成功**（驱动 A：`NOERR n=4`）；报告里那条 message 也确实**逐字为真**，但它是 **harness 序列化语句 `real(y)`** 报的（驱动 B 逐字复现）。**修前内容也未丢失**，在 `.tmp\spfun_before\spfun.m`（889 B / `0A6F868E…`） | **已结**：结论 = **K76（序列化失败与被测失败不可区分）**，**不是任何一方的表述错误**；`gaps.md` K73 的「永久丢失」已订正 |

---

## §6b K76 受影响面量化：detail 可信度到底被污染了多少（本轮最重发现的量化结论）

**问题**：`toolbox_compare.mjs:328-368` 把一个 `try/catch` 同时罩住「被测函数调用」与「harness 注入的序列化语句」（`size/numel/real/imag`），两处失败都写成同一个 `tl.error`。**于是"报告 detail 里写着 X"这件事，不能推出"被测函数报了 X"。** 量化它到底污染了多少条。

**方法**：扫 `raw\toolbox-report_seg*.md` 全部 **36** 份段报告（32 段 + 3 份 rerun + seg28b rerun2），按 `case_id + verdict` 去重，取 detail 中被嵌入的 TL message 首段，判它是否属**序列化器名义**（`real:` / `imag:` / `double:` / `single:` / `string:` / `char:` / `class:` / `size:` / `numel:` / `cell:` / `struct:` / `logical:` 等）。

| 桶 | 总数 | detail 由**序列化器**产出 | detail 为**被测函数**报错 | 无 message（固定文案） |
|---|---:|---:|---:|---:|
| **abnormal PASS** | **785** | **4**（0.5%） | 781 | 0 |
| **WARN** | **153** | **0** | 32 | 121 |

四条序列化器 detail（**这就是 95 条 detail 的可信度边界的全部实例**）：

| verdict | case_id | detail 原文（首段） |
|---|---|---|
| PASS | `nccreate-abnormal-6` | `real: invalid input: unsupported input type output_list; expected numeric, logical, or char input` |
| PASS | `spfun-abnormal-6` | `real: invalid input: unsupported input type double; expected numeric, logical, or char input` |
| PASS | `str2mat-abnormal-7` | `double: invalid input: conversion to double from cell is not possible` |
| PASS | `strvcat-abnormal-7` | `double: invalid input: conversion to double from cell is not possible` |


> **⚠ 这 4 条已单独立项为 K78（假 PASS）**：K76 只是「尺子可能误判」的机制描述，**K78 才是「已经误判了」的既成事实** —— 机制与事实不混一条，否则将来修好 K76 机制会被人以为那 4 条也跟着修好了。**修 K76 不会修好它们：修完之后它们会掉成 FAIL。** 四条 case_id 与判据后果见 `docs\gaps.md` K78。
**结论：数量上是浅伤，性质上是重伤。**

- **浅伤**（4 / 785 = 0.5%，95 条 WARN 里 0 条）：绝大多数 detail 描述的被测函数错，确实是被测函数报的。
- **重伤**：这 4 条是**假 PASS** —— 被测函数**根本没有报错**，只是返回值**不可序列化**。`spfun` 修前实测 `NOERR n=4`，报告却写「TensorLab 按预期报错：real: …」。**「按预期报错」这句判词在这 4 个用例上描述的是 harness 自己的失败。**
- **交叉印证**：785 条 abnormal PASS 与「四处门禁盲区」② 记的 **785 条 PASS** 完全一致。
- **不动尺子**：`328-368` 本轮**一行未改**（改尺子必须用户批）。缓解口径为「detail 首段若为序列化器名义，该条 PASS 不采信为『函数按预期报错』」。

**边界表述（team-leader 2026-12-09 22:29 指定原话）**：

> detail 确实是 m 内 `e.message` 原文，harness 不伪造文案；**但这个 `e` 可能来自 harness 自己注入的序列化语句**。这就是 95 条 detail 的可信度边界。

**判定方法（可被第三方复跑）**：`get-content raw\toolbox-report_seg*.md`，取每行第 1/3/7/8 列（id / kind / verdict / detail），对 detail 匹配 `按预期报错：(.+)$` 取捕获组，去重后看首段是否落在序列化器名义集合内。

---
## §7 Leader 自评段

- 标题位：（留白，由 Leader 本人填写）
- 正文位：（留白）
- 交付来源（Leader 哪条消息）：（留白）
- 贴入时刻：（留白）

> 本节**只留位**。执行人不得代写、不得补写、不得改写或摘要。

---

## §附 方法论节（十一条：1–4 由 Leader 2026-12-09 21:33 指定并入，5–11 为后续实跑中新增）

1. **「绿的含义比看起来窄」** —— 三条同族：
   - `cargo test` 通过 ≠ 所有 target 都跑过（42 个 target 仅 13 个有执行证据）；
   - `cargo xtask layers` OK ≠ runmat 无越层（`third_party\runmat` 从不进入 `discovered`，K67）；
   - `toolbox_compare` FAIL=0 ≠ 行为一致（756 条 PASS 从未比对 message/identifier，95 条 WARN 是「TL 接受越界」）。
   **同一个命令的 OK，可能只覆盖它实际扫描的那部分。**

2. **产物的存在 ≠ 产物覆盖的范围** —— `docs\testing\toolbox-report.md` 是**覆盖写产物**，现版 20,062 B / 77 行**只等于 seg32 一段**，看起来却像全量。**「看那个报告文件长什么样」从来不能判定全量状态**；能证明全量的只有「32 份段副本都在 + 总表对得上」。

3. **目录污染陷阱** —— 同一 `addpath` 目录内混放多个 `.m` 变体时，只要其中一个不被支持，**整次执行失败且 stdout 0 B**，四格全灭看起来像「四个变体都不支持」。
   **判据：全变体同时失败 + stdout 0 B ⇒ 先怀疑目录污染，不要先怀疑语言特性。**（与 K13 目录扫描同族）

4. **「全绿段最可疑」是可判定条款，不是口号** —— `warn=0 且 failed=0` 的段，**必须给出该段 `PASSED_BOTH_ERROR_NO_ID_COMPARE` 的数**；该数缺位的段，「全绿」判 **`UNVERIFIED`，不得默认成立**。
   实例：seg28 全绿 252 例，其中 **72 例（28.6%）** 是「双方都失败、判 PASS」。**`warn=0` 不是没有问题，是问题全被 PASS 吃掉了。**

5. **一个纯 identifier 修复，在现有门禁下结构上不可见**（本轮最硬的一条，Leader 要求原文呈用户）—— `spfun-abnormal-7` 改的正是 identifier（`RunMat:NotEnoughInputs` → `MATLAB:minrhs`），而**报告 detail 列只记 message**，两侧 message 本来就都是 `Not enough input arguments.` ⇒ **修前修后 detail 逐字相同、verdict 都是 PASS**。不是「可能漏掉」，是**没有任何字段能承载这个变化**。⇒ K62 / K64 / K65 / K70 的落地**在现有报告下无法验收**；决策单页见 `raw\SPFUN-ABNORMAL7-IDENTITY-BLIND.md`。

6. **退出码既不能证明运行，也不能证明未运行** —— `exit=0` 在「正常跑完」「跑 0 例」「静默吞掉」「压根没起进程」四种情况下**完全相同**。举证义务在产物侧：必须给「跑了多少例 + 落在哪一行」，不能给一个 0 就完事。

7. **同 size ≠ 内容一致** —— 3 份 rerun 段报告与原件 **bytes 完全相同、sha256 全不同**。非确定源是归档戳与 `tempname()`，两处都等长 ⇒ **大小必然相同**。⇒ 段报告的 bytes/sha 只能当时点快照；能证明内容一致的是**内容指纹**（`result_fingerprint`），不是文件指纹。

8. **段报告里内嵌的路径，不能跨轮引用** —— 段报告写的是**当次**归档目录里的副本路径，下一轮那份目录可能已轮换；引用它等于引用一个已不存在的位置。**要么当轮就取内容，要么引主报告备份件。**

9. **「我没找到」≠「不存在」** —— 本轮我两次差点把「我 grep 没命中」写成「没有」。规矩：**查过要说清查了什么命令、范围是什么、有没有被排除项**；查不到只能说「以我这条命令没命中」，不能升级成「不存在」。Leader 亦明示：**我的说法同样需要核，不许因为是我说的就免检。**

10. **改动前必须能取回内容，sha 清单做不到这件事** —— sha 清单只能证明「变了」，**不能证明「变回什么」**。toolbox 改 `spfun.m` 前只留了 sha 清单，若非 git HEAD 里有原件，**修前状态本可永久丢失**。规矩：任何改动前，**除 sha 清单外必须能取回内容** —— git 可取回即可，否则必须落内容副本。（同族：`gaps.md` 被我的 `Write-Output` 事故写坏后，正是靠 `raw\gaps.PRE-2128.md` 逐字节恢复。）

11. **脚本必须 ASCII-only 或带 BOM** —— PS 5.1 用 ANSI（本机 GBK）读 **BOM-less `.ps1`**，脚本内的中文路径字面量被写成乱码，`Test-Path` 直接判不存在。本轮 `check_tree_label.ps1` 首版就此报 `exe missing`，改为 **ASCII-only + `$PSScriptRoot` 推导路径**后一次通过。

---

## §8 收口自检

- [x] §2.2 主门禁状态栏已明写「**已跑** + 上列原文」（32 段全量）。
- [x] 所有数值均可由 §4 锚点表按路径复算出同一 sha（§4 附统一复算命令）。
- [x] 所有「通过」均标明基线自校验 / 追加后校验；无法标的一律写「本轮未采集」。
- [x] §5 未验证项未被计入 §1 结论列（§1 只填 platform-eng 一行且标 `GO-WITH-RISK`）。
- [x] §6 分歧未经和解、未经平均、原文未被改写（已裁项标「已结」并给出裁决来源）。
- [x] §7 正文来源为 Leader 本人消息，**未填一字**。
- [x] 全文未出现 §3 禁用措辞清单中的任何词**作为结论**。实测计数（`FORMAT 通过`=3 / `树已冻结`=2 / `段 A 通过`=2 / 其余各 1）**全部落在两处**：§3 禁用清单本身、§2.4「禁止写…」的禁止句。**无一处用作判断。**

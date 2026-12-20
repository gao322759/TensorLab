# exe 台账（每一颗曾用于证据/门禁的二进制，都必须能自证"对应哪棵树"）

> 建立：2026-12-07 12:5x ｜ 维护：platform-eng-lead ｜ 性质：**只追加、不覆盖**（同 `artifact-freeze.md`）
>
> **为什么需要这张表**：同一轮内已经出现过 **3 种树状态的 exe**（11:29 的超集、12:42 的 `cargo test` 产物、以及即将到来的 runtime 构建）。
> **光靠 SHA-256 已经无法自证"这颗二进制里到底有哪些补丁、哪些没验证"** —— SHA 只能证明"是同一颗"，不能证明"是什么"。
> 所以规则是：**任何拿来做证据的 exe，必须在本表里能查到「产出方 + 产出命令 + 树状态（含未验证补丁）」三元组；缺一即不可作为证据的承载物。**

## 列定义（机器可解析，`tools/gates.ps1 -Stage asserts` 会按第 1 列匹配 SHA）

| 列 | 含义 | 缺失时的处理 |
|---|---|---|
| SHA-256 | 完整 64 位十六进制 | 无法匹配 ⇒ 门禁判 INCONCLUSIVE |
| 字节 | `Length` | 仅作辅助核对；**判别一律用 SHA，不用字节** |
| mtime | 本机时间，带 `+08:00` | 用于对齐"哪一次构建" |
| 产出方 | 谁构建的（numeric / app-ide / runtime / 未知） | 缺 ⇒ 不可作为证据 |
| 产出命令 | 具体命令（`cargo build` / `cargo test -p tl-cli` / …） | 缺 ⇒ 不可作为证据 |
| 树状态（含未验证补丁） | **这一颗里包含哪些补丁，哪些是"未验证"** | 写「未登记」⇒ 门禁判 INCONCLUSIVE |
| 固化副本 | `target\artifacts\` 下的路径；未固化写「待固化」 | 未固化 ⇒ 随时可能被覆盖/清掉，不可依赖 |

## 台账

| SHA-256 | 字节 | mtime（+08:00） | 产出方 | 产出命令 | 树状态（含未验证补丁） | 固化副本 |
|---|---:|---|---|---|---|---|
| `AC7FF940F0834B422678641FD6DB93914DCD58215E06E27D452886AF8B1AEB97` | 180,988,416 | 2026-12-07 00:39:01 | **未登记** | 未登记 | **未登记**（台账 12:5x 才建立，早于此的产物树状态**已不可考**） | `target\artifacts\tensorlab-ac7ff940-20261207-003901.exe` |
| `4D49D626D3E5C24A0F99F6729307EDC1A95C5504226108FD4F56AA5D7FB50600` | 180,836,352 | 2026-12-07 03:39:36 | **未登记** | 未登记（文件名含 `k2after`，**推测**与 K2 阶段有关，未复核） | **未登记** | `target\artifacts\tensorlab-k2after-4d49d626-20261207-033936.exe` |
| `598A62A1DC9F92EEB951013206DF711993DE36E960D4EE8108C68A82EF921B0E` | 181,056,000 | 2026-12-07 03:47:40 | **未登记** | 未登记 | **未登记** | `target\artifacts\tensorlab-598a62a1-20261207-034740.exe` |
| `CFC6235DE701EA83B367BB61EC1C57525BF8A6E0425107142E7D1040ADFA06A2` | 181,056,000 | 2026-12-07 06:38:19 | **未登记** | 未登记 | **未登记**（但 `optimget` / `kaiserord` 的 before/after 跑分绑定此颗，其 UTC mtime 为 `2026-12-06 22:38:19Z`） | `target\artifacts\tensorlab-k2done-cfc6235d-20261207-063819.exe` |
| `E274FD2D280F46E29DA3DE479EA747945B21A3DD56C3CC4B919DB8391EF54C12` | 181,098,496 | 2026-12-07 11:29:09 | numeric（构建方，Leader 12:02 实核） | 未逐字登记（推测 `cargo build`，未复核） | **超集**：含 **P8（K2）** + **P9（K44）**；**P7（runtime `run.rs`）未验证**；**L8（app-ide）未验证**；`TL-FIX-PRINTF-G` 实测**未生效**（`fprintf('%d',1+2i)` 仍报错） | `target\artifacts\tensorlab-k44-e274fd2d-20261207-112909.exe` |
| `0E5302F842DCEA7C4FFFD98C01DCDA2322CA33C9B9D4C40E5068C37DC5BD8C20` | 180,815,360 | 2026-12-07 12:42:36 | app-ide | `cargo test -p tl-cli` 产物 | **含 P7（未验证）+ L8**（Leader 2026-12-07 12:53 判定） | `target\artifacts\tensorlab-l8-0e5302f8-20261207-124236-superset-p7-unverified.exe`（app-ide 已固化，命名带 `superset-p7-unverified`） |
| `20C8F6614EF49DDD50E06783A4C128138061F7AB4048060451ACA69862BFB7DA` | 181,099,008 | 2026-12-07 13:28:13 | **UNKNOWN·未声明**（13:28:13 的构建者未公开声明；文件名含 `p7-fixed`，**不据文件名推断归属**） | **UNKNOWN·未登记**（未复核；不作任何结论依据） | **按探针实测填（2026-12-07 14:0x，platform 本人在固化副本上跑，原文 `.tmp/runbook/`）**：<br>**实测含**：① P9/K44 arity —— `polyval(1)` ⇒ `Error (line 1): expected at least 2 args, got 1`、rc=1；② P10/K48 Cardano —— `roots([1 -4 6 -4])` 残差 `8.8817841970012523e-16`（与 `K48-roots-cubic-cardano.md` §7.0.5「修后」值逐字一致）；③ L8 exit 传播 —— 脚本报错 ⇒ 进程 rc=1（非 0）。<br>**实测不含**：④ `TL-FIX-PRINTF-G` A 项 —— `%g`⇒`5.`、`%.17g`(0)⇒`0.0000000000000000`、`%#g`(5)⇒`5.`、`%g`(1e-5)⇒`1.00000e-5`；⑤ 同任务 B 项 —— `fprintf('%d',1+2i)` ⇒ `expected numeric argument, got Complex(1.0, 2.0)`、rc=1。<br>**UNKNOWN·未验证**：⑥ P7（`no_fake_echo_semantics` 6 例）—— 只有 `cargo test` 能判，本轮禁构建；CLI 侧仅观测到「错误路径无裸 `0`」与「`1+1` 在 `run` 脚本模式下不回显 `ans`（MATLAB 会回显）」两点，**成因未定，不作结论**；⑦ K2 标量 `x(:)` —— 未做探针。<br>**使用限制**：本颗**不得**用于任何 PRINTF-G 相关结论；P7/K2 相关结论亦不可引用本颗。 | `target\artifacts\tensorlab-p7-fixed-20261207-133025.exe`（同 SHA/同 size，实核） |
| `A9E30D4203BF496A8DA626E7C9A90F325AFE5EDD59C5D6B09F660E458D34D6EE` | 180,701,184 | 2026-12-07 18:23:54 | numeric（构建方自补，Leader 18:24 实核三元组） | `cargo build -p tl-cli`（默认并行、无 env、未加 `-j`；**前置 `cargo clean -p runmat-runtime`**），`Finished dev profile … in 24m 11s`，exit=0 | **含 build2 树全部补丁**：`format.rs` = `5278034E29A94B6611CB19B0AA18B84640D71A1A26654BD9ECEC6DCF9B1A00A4` / 49,053 B / 15:45:15，即 **A（`%g` 尾点）+ A′（`%e` 指数）+ B（复数取实部）+ 整数退化规则**；canary `printf_format_g.rs` = `A6FE88BD…F7C6C8C5` / 16,185 B / 15:45:40。**行为证据（阶段二 `cargo test -p tl-kernel` 5 target）**：`k2_scalar_colon` 8+1ign ／ `k44_arity` 7 ／ `no_fake_echo_semantics` 6 ／ `roots_cubic` 5 ／ `printf_format_g` **9 passed + 1 FAILED**（`wl10_2d` 断言多 1 尾空格，**实现与 MATLAB 逐字节一致，见 `docs/review/2026-12-07-printf-g-failure.md`**）⇒ 合计 35/1/1 | `target\artifacts\tensorlab-printfg-a9e30d42-20261207-182354.exe`（构建方 19:0x 复制并复核 SHA 一致） |
| `614F2B43F23AB873029253778D60CF1874BBFB738297CCB714EFBD19CEFEA457` | 180,756,480 | 2026-12-07 21:11:12 | numeric（构建方自补；platform 2026-12-07 21:1x 独立复算逐项一致） | `cargo build -p tl-cli`（默认并行、**零 env**、未加 `-j`、**未 clean**、未改 profile；日志 `k1_*`），`Finished "dev" profile [unoptimized + debuginfo] target (s) in 30m 24s`，exit=0（`k1_exitcode.txt` 原始字节 `30 20 20 0D 0A` ⇒ 文本 `0` + 2 个尾空格）；start_build 20:41:03 / end 21:11:29；派生 elapsed 30m26.9s（**派生值，非脚本记录**）；`deps\tensorlab.pdb` 1,147,015,168 B / 21:11:17；`target\debug\tensorlab.exe` 与 `deps\tensorlab.exe` 为同一文件（platform 以 `fsutil` 判定硬链接） | **build3**：= build2 全部补丁（`format.rs` 仍 `5278034E…B1A00A4` / 49,053 B，本轮未改；canary `E806FCB6…697FED` / 16,724 B）+ runtime 四条改动的 **8 个文件**（19:55:38–20:18:16，清单见 `docs/review/2026-12-07-exe-accept-printfg/P3-manifest-numeric.txt`）；构建期 .rs 零改动（scan since 20:41:03 = 0）。**取代 `A9E30D42…`**（见 E-8） | `target\artifacts\tensorlab-printfg-614f2b43-20261207-211112.exe`（构建方复制并复核 sha/size/mtime 与活体一致） |

> **解析约定**：SHA 必须写成**连续 64 位十六进制**（不要为了排版插入空格或 `<br>`，否则 `gates.ps1` 取不到第 1 列）。
> 需要修订某行时**追加一行"修订"并在树状态列写明取代关系**，不要覆盖原行 —— 本表与 `artifact-freeze.md` 一样只追加。

## 使用规则（与 `artifact-freeze.md` §7 同源）

1. **判别 exe 一律用 SHA-256**，不得用字节数、不得用文件名里的短 SHA（目录里已有 `598a62a1` 与 `k2done-cfc6235d` 同为 181,056,000 B 而异 SHA 的先例）。
2. **同一轮出现多颗 exe 时**：每颗都必须有「产出方 + 产出命令 + 树状态（含未验证补丁）」三元组，缺一即不可作为任何证据的承载物。
3. **谁的构建谁固化**：门禁方不得代替构建方往 `target\artifacts\` 复制二进制（否则"哪颗对应哪棵树"的账就乱了）。
4. **台账查不到 ⇒ 门禁判 INCONCLUSIVE（rc=3）**，不许静默当作合法输入。

## 勘误与更正登记（**只追加**，不改原行；每条写明"被更正的是哪一行/哪一格"）

> 规矩：原行一律保留（覆盖旧行 = 毁证据）。更正只写在这里，引用时以本节为准。

### E-1（2026-12-07 14:4x）第 31 行「树状态」格内关于 `ans` 回显的表述**不精确，按本更正读**

- 原文（保留不改）：`…CLI 侧仅观测到「错误路径无裸 `0`」与「`1+1` 在 `run` 脚本模式下不回显 `ans`（MATLAB 会回显）」两点，成因未定，不作结论…`
- 更正：`1+1` **单条**在 `run` 模式下**会**回显 `ans = 2`。实测（14:40 后，`p_echo_single.m` 全文仅 `1+1`）：`20C8F661` 与 `0E5302F8` 两颗均输出 `ans = 2`、rc=0。
- 真正现象：**「非末条」未抑制表达式不回显** —— 我的探针 `p_echo.m` 全文为 `1+1` / `1+1;` / `fprintf('ECHO-END\n');`，其中 `1+1` 是**第 1 条**（非末条），故不回显。该现象已由 runtime 复现并开 `TL-RUN-EXPR-ECHO` 修复（改 `runmat-vm/src/compiler/core.rs` 的 `Discard` 通路）。
- 结论变更：该项与 **P7（`no_fake_echo` 回显守卫）无关** —— pre≡post 逐字相同即排除 P7 过界。故本行「P7 回显」不再记 `UNKNOWN·未验证`，改记「runtime 实测 pre≡post 排除过界（非本颗独立复跑）」。
- 保留项：K2 标量 `x(:)` 仍为 `UNKNOWN·未验证` ⇒ **该 SHA 在门禁里仍判 `INCONCLUSIVE`**（见 E-2）。

### E-2（2026-12-07 14:4x）第 31 行的 `asserts` 判定由 `FAIL`(rc=1) 变 `INCONCLUSIVE`(rc=3)，**是门禁变对了**

- 原因：`tools/gates.ps1` 的「树状态是否已知」判定原为 fail-open（`-notmatch '未登记|未知'`），认不出 `UNKNOWN`/`未验证` 等英文/变体写法 ⇒ 本行树状态含 `UNKNOWN·未验证` 却被当成「已知」，门禁据此给出了 `FAIL` 这种**有结论**的判定。
- 现已改为**显式枚举 + fail-closed**（`unknown`/`unverified`/`未验证`/`未登记`/`未知`/`tbd`/`?` 任一命中 ⇒ 未知 ⇒ `INCONCLUSIVE`）。
- 口径（凡引用必须用这句）：**`FAIL → INCONCLUSIVE` 不是"变绿"，而是门禁终于把"这颗 exe 的树状态含未验证项 ⇒ 不配作证据"如实说出来。** `INCONCLUSIVE` 永远不是通过。
- 细节与负对照：`docs/review/2026-12-07-gate-unknown-failclosed.md`、`docs/testing/gates-semantics.md` §10.5。

### E-3（2026-12-07 14:4x）台账写作新约束（fail-closed 直接派生的硬要求）

1. **「树状态」列禁止写含标记词的否定句**：✗ `无未验证项`（命中 `未验证`）、✗ `不含 unknown`；✓ `七项全部实测`。
2. **禁止在「树状态」列使用问号**（`?` 是标记），任何疑问句都会被判未知。
3. **确实不清楚就直说**：写 `UNKNOWN`／`未验证` 是**正确做法**——门禁会如实判 `INCONCLUSIVE`，比含糊措辞被判「已知」安全。
4. 「树状态」列**必须**能回答"含哪些补丁"；不要只写「已测」「正常」这类无法区分补丁集的话。

### E-4（2026-12-07 14:4x）产物归属更正（不属于本表数据，但影响本表解读）

`crates/tl-commands/tests/engine_contract.rs` 属 **tl-commands（L8 门面）→ app-ide-lead 域**，不是 runtime 域。凡"某测试文件受谁影响"按 **crate 归属**报，不按"出错现象像谁"报。
### E-5（2026-12-07 15:1x）树产物接受度：**只接受 build2 之后**（Leader 15:14 裁定）

1. **事实**：`TL-FIX-PRINTF-G` 的**整数退化规则**（`%d` 遇超 `i64` 值退化为 `%e`；`%u` 走精确整数）**只在 build2 树里**，build1 树的 `format.rs` 不含该规则。
2. **对本表的直接影响**：**build1 树的 exe 不得作为 `TL-EXE-ACCEPT-PRINTFG` 的受验对象**。若拿到 build1 产物，`asserts`／探针无论跑成什么样，**结论一律 `INCONCLUSIVE`（rc=3）**，不得判 `PASS`。
3. **判定依据（必须写的两列）**：① 该行构建时刻是否晚于 build2 的 `format.rs` 落地时刻；② 指纹实测——`sprintf('%d', 2^63)` 不报错且退化为指数形式、`sprintf('%u', 2^63)` = 精确整数 `9223372036854775808`。
4. **反例警戒**：若台账**声称** build2 但指纹呈 build1 行为 ⇒ 判 `FAIL` 并记**台账失真**；台账失真比"补丁未修"更严重，因为它让后续所有引用都错。
5. **本条的权威来源**：Leader 2026-12-07 15:14 实核；规则所在源码位置属 numeric 域，本表**不代其作证**。
6. 执行清单：`docs/review/2026-12-07-exe-accept-printfg-checklist.md`（九项探针 + §0 build2 门）。
### E-6（2026-12-07 15:2x）落点更正：**`Discard` 通路不是正确修复点**（Leader 15:21 复核）

1. **原文（L51，保留不改）**：`…该现象已由 runtime 复现并开 TL-RUN-EXPR-ECHO 修复（改 runmat-vm/src/compiler/core.rs 的 Discard 通路）。`
2. **更正**：正确落点是 **`core.rs:1137-1142` 的 `MirStmtKind::Expr` 臂**——该臂末尾 `self.emit(Instr::Pop);` 把表达式值弹掉，所以**非末条**表达式不回显。
3. **为什么不能改 `Discard`**：`Discard` 只由 `MultiAssign` 的 `~` 占位产生；改它会让 `[~, idx] = max(a)` 这类**本该被丢弃的输出假回显**。⇒ 那是**引入新缺陷**，不是修回显。
4. **我的复核（只读实核，不代 runtime 作证）**：`core.rs` 共 4,520 行（`ReadAllLines`）；`L1137-1142` 实为 `MirStmtKind::Expr(value) => { … compile_mir_rvalue(value)?; emit(Instr::Pop); Ok(()) }`；全文 `Discard` 仅出现在 `L1279`（`MirOutputTarget::Discard`）。「`Discard` 只由 `MultiAssign` 的 `~` 占位产生」这句取自 Leader 复核，**我未逐个调用点穷举**。
5. **生效范围**：`TL-RUN-EXPR-ECHO` 收口为**设计交付**；实施移交 `TL-MIR-ECHO-IMPL`（Leader 建，依赖 `TL-FULL-FROZEN-RERUN`）。
6. 本表 L51 文字错误但**不改旧行**（只增不改）；引用该行时以本条为准。

### E-7（2026-12-07 19:0x）第 31 行那颗 `20C8F661…BFB7DA` **已被取代（superseded）**

1. **被取代的是哪一行**：L31，`20C8F6614EF49DDD50E06783A4C128138061F7AB4048060451ACA69862BFB7DA` / 181,099,008 B / 2026-12-07 13:28:13。
2. **取代者**：`A9E30D4203BF496A8DA626E7C9A90F325AFE5EDD59C5D6B09F660E458D34D6EE` / 180,701,184 B / 2026-12-07 18:23:54（见本表末行）。
3. **取代依据（可复核）**：① SHA 全不同；② 尺寸差 `−397,824 B`；③ 新 exe mtime `18:23:54` **晚于**那次构建的起编时刻 `17:59:57`；④ 新 exe 来自 `cargo build -p tl-cli` 且 `Finished … in 24m 11s`、exit=0。
4. **适用范围**：此后一切 `TL-EXE-ACCEPT-PRINTFG` 相关探针、`gates.ps1 -Stage asserts -Exe` 指定的受验对象，**必须指向 `A9E30D42…`**，不得再引用 `20C8F661…`。
5. **旧行保留不改**（只增不改）：L31 的"实测不含 PRINTF-G"记录仍是对**那一颗**的正确描述，只是那一颗**不再是当前树**。
6. **不代 platform 作证**：本条只陈述"哪颗取代哪颗 + 复核路径"，`asserts` 门禁的最终判定仍由 platform 执行并落 raw。

### E-8（2026-12-07 21:1x）`A9E30D42…` 已被 build3 `614F2B43…` 取代（superseded）

1. **被取代的是哪一行**：L32，`A9E30D4203BF496A8DA626E7C9A90F325AFE5EDD59C5D6B09F660E458D34D6EE` / 180,701,184 B / 2026-12-07 18:23:54。
2. **取代者**：`614F2B43F23AB873029253778D60CF1874BBFB738297CCB714EFBD19CEFEA457` / 180,756,480 B / 2026-12-07 21:11:12（见本表末行）。
3. **取代依据（可复核）**：① SHA 全不同；② 尺寸 **+55,296 B**；③ 新 exe mtime `21:11:12` 晚于起编时刻 `20:41:03`；④ `cargo build -p tl-cli` 自报 `Finished ... in 30m 24s`、`exit=0`（hex `30 20 20 0D 0A`）；⑤ platform 2026-12-07 21:1x 独立复算 sha/bytes 逐项一致。
4. **适用范围**：此后 `TL-EXE-ACCEPT-PRINTFG` 的九项探针（P1–P9）与 `gates.ps1 -Stage asserts -Exe` 的受验对象，**必须指向 `614F2B43…`**，不得再引用 `A9E30D42…`。
5. **旧行保留不改**（只增不改）：L32 的"阶段二 35/1/1"记录仍是对**那一颗**的正确描述，只是那一颗**不再是当前树**。
6. **不代 platform 作证**：本条只陈述"哪颗取代哪颗 + 复核路径"，门禁最终判定仍由 platform 执行并落 raw。

### E-9（2026-12-07 21:5x）`614F2B43…` 的九项门：**P2 由人工裁决判 PASS ⇒ `TL-EXE-ACCEPT-PRINTFG` 放行**

1. **本条做的事**：把 build3 这一颗（L33：`614F2B43…FEA457` / 180,756,480 B / `2026-12-07 21:11:12`）的**验收状态由「待裁决」更新为「P2 人工裁决 PASS」**。
2. **为什么走"追加"而不是"就地改字段"**：本表七列（SHA / 字节 / mtime / 产出方 / 产出命令 / 树状态 / 固化副本）**没有"验收状态"列**；就地改状态字段须**新增列＝改表结构**，故按 E-x 惯例追加本条备注，**L33 原文一字未改**（沿用"只追加、不覆盖"）。
3. **三段式事实（缺一不可；Leader 2026-12-07 21:55 定）**：
   - **3.1 裁决已下**：用户 **2026-12-07 21:4x 裁决① = A（人工评审后裁 PASS）**；依据 `docs/review/2026-12-07-exe-accept-printfg/ruling-A-p2-human-pass.md` = **8,957 B / 95 行（口径 B）/ `5828AD71EA62B1EC4DCEF40E5275535318343B85028825721B68843719B83E18` / mtime `2026-12-07 21:52:36`**（本组 2026-12-07 21:55 独立复算，三项与 Leader 报值一致）。
   - **3.2 看板状态**：`TL-EXE-ACCEPT-PRINTFG` **仍为 `pending`**；`claim_task` 与 `complete` 两条路都被状态机拒——numeric 名下 active 槽位被 19:45 的 stale `TL-K2-INDEX-FORMS`（in_progress）占着 ⇒ **结单动作待 2026-12-08 补**（今晚不动 K2：改派会误唤醒成员去开工）。**即：裁决意义上已放行，看板意义上未结单。**
   - **3.3 影响面（两个口径都要写，不许只写其一）**：`TL-FULL-FROZEN-RERUN` 的该 blocker **在裁决意义上已消除**、**在看板意义上待明日结单**。只写"已解除"会与看板 `pending` 矛盾，看的人只能猜哪边是真的——**把矛盾本身写清，比抹平它有用**。
4. **口径（必须与本条一起引用）**：`l1_VERDICT.txt` 仍记 **`VERDICT = INCONCLUSIVE (rc=3)` / `P2 = INC`（82 行）**；本次 PASS 来自**人工裁决**，**不是**把 `INC` 改判成 PASS，**也不是** P2 判据变有效。P2 的**判据缺陷**登记在 `docs/gaps.md` **K59**；机制与适用范围见 `docs/testing/gates-semantics.md` **§13**（人工裁决可覆盖结构性失效判据，**不自动适用于后续构建**）。
5. **支持性取证**：`docs/review/2026-12-07-exe-accept-printfg/P2-forensics.md`（16,410 B / 110 行 口径 B）——`242 = 138 + 65 + 7 + 32`；本项目 7 条全为英文单词 `invariant`；`fake` 40 条全部良性（HDF5 38 + GPU/驱动枚举串 1 + 第三方断言 1）；值级造假标记 **0**。
6. **适用范围**：本条放行**只对 `614F2B43…` 这一颗生效**；下一颗 exe 的 P2 仍按原判据跑，要覆盖必须**再次登记裁决**。

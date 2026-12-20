# optimset V2 验收报告（终版口径）

> 文件性质：**骨架 + 待填实测**。本文件在闸一未开、终版 exe 未落盘之前只写「口径、限定、判据、待填槽」，
> 所有 `实测` 列在终版 exe 落盘并真跑之前**一律留 `未取证`**，不得预填、不得由第一版结果推填。
>
> 作者：numeric-core-lead　　状态：闸一关闭中（2026-12-08 21:36 Leader 裁定）
> 锚定规则：终版新 exe 三元组一旦落盘，前一颗 `C8D4F622…CE81FE` / `FADF71C4…EC957B` 上的任何结果
> **只作对照批，不作交付证据**。

---

## 1. 必须写进正文的一句原话（逐字，不改写）

> 「源码 21:15:10 那次改动（B1 单前缀）目前没有任何 exe 包含它 —— 所以现在 `target\debug\tensorlab.exe`(`C8D4F622`) 不是终版。」

## 2. exe ↔ 源码对照表（团队唯一权威版本）

| exe | 路径 | 三元组 | 内含 `optimset.rs` | 定性 |
|---|---|---|---|---|
| 基线（V2 之前） | `target\artifacts\tensorlab-index-overrun-2a1078ce-20261208-195823.exe` | `2A1078CE…E9B61F` / 180,771,328 B / 19:58:23 | 改前 17,795 B / `917653C7…12FD3E` | 改前基线，**不得用作 V2 终版依据** |
| **V2 第一版** | `target\debug\tensorlab.exe` | `C8D4F6229EA61DAD0E474D89977B4C2E01226215C7214A59D20FCFB323CE81FE` / 180,750,848 B / 21:04:35 | 24,739 B / 20:09:37 / `7BFADEE2…FC494B`（**记录可核·版本不可复现**，见 §3.6） | **V2 第一版，B1 缺陷仍在**（消息前缀重复）。其结论只能写成「V2 第一版，B1 缺陷仍在」，**不得继承为终版结论** |
| V2 终版 | 待重建产出 | 待填 | **必须是 24,747 B / `2F5F8C0C…4AF95D`** | 唯一可作交付证据的一颗 |

**继承禁令（Leader 21:32 裁定，接受）**：`C8D4F622` 上已取得的 R1–R9 / 55 字段 / `acc_solvers.m` 240 B /
`optimoptions` 254 B 那批结论，**不能靠「只改了文案、逻辑没动」继承到终版**。理由：那次改动落在
`optimset.rs` 同文件同函数内，只凭「看起来只动字符串」不能免检。终版必须全部重跑并逐字节比对。

## 3. 「只差 V2 三文件」——由 Leader 的闭合论证支撑（**引用必须写全，不得压缩成"已核实"**）

本报告的立场分两层，两层都在这里写清，不许互相冒充：

### 3.1 我自己的部分：只有清单，没有结论

- 我做的只是**采集**：`docs\review\2026-12-08-optimset-v2-mtime-scan.md`（分母 3,272 个 `.rs`，
  主窗口命中 2 个、扩窗对照 1 个，含限制句与可复现命令）。
- 我按 Leader 21:39 裁定**不下结论**（跑 mtime 的人不同时出结论）。
- 本机**无 git 客户端**（PATH 与 Program Files 均无 `git.exe`，尽管仓库根有 `GIT_DIR`），
  `third_party/runmat` 为 vendored 目录、无 `.git` ⇒ 无提交级证据，只有文件系统 mtime 与内容哈希。

### 3.2 Leader 的独立复算（第三方旁证，**完整引用，禁止压缩**）

Leader 于 **2026-12-08 21:43**（CWD=`F:\软件开发\TensorLab`）独立扫描，**未以我的清单为前提**，原始输出：

```
COUNT_RS=3272
WIN_HIT | ...\math\optim\common.rs  | 2026-12-08 20:16:49 | 31086
WIN_HIT | ...\math\optim\fminunc.rs | 2026-12-08 20:10:47 | 62555
---POST_BUILD (mtime > 21:04:35)---
POST | ...\math\optim\optimset.rs | 2026-12-08 21:15:10 | 24747
```

论证原文（Leader 提供）：任何一个在 `(19:58:23, 21:04:35]` 内被改过的 `.rs`，此后只有两种命运 ——
① 之后没再改 ⇒ 其**现存** mtime 必落在窗口内 ⇒ 必出现在 `WIN_HIT`（实测只有 2 个）；
② 之后又改过 ⇒ 其现存 mtime 必 > 21:04:35 ⇒ 必出现在 `POST_BUILD`（实测只有 1 个，就是 `optimset.rs`）。
⇒ **窗口内被改过的文件集合 ⊆ {`common.rs`, `fminunc.rs`, `optimset.rs`}，恰好三文件。**

### 3.3 该论证的两条前提（必须与结论同处出现）

1. **mtime 可被工具刻意保留/重置**（复制保留时间戳、手工 `touch`），无 git 无法排除
   ⇒ 论证成立的前提是「**期间没人刻意伪造 mtime**」。
2. `POST_BUILD` 只覆盖到 **21:42:57** 这一刻，此后若有文件被改，**需重跑**。

### 3.4 引用纪律（对所有引用方生效，含本报告后续章节）

禁止把上述内容压缩成「经 Leader 核实只有三文件」。任何引用都必须同时写出：**扫描时间、分母 3,272、
`WIN_HIT` 与 `POST_BUILD` 两个集合的原文、以及 3.3 的两条限制**。压缩成「已核实」等于把
「有前提的论证」偷换成「绝对结论」，比不写更糟。

### 3.5 交叉核对（不作主证据）

我那份「扩窗 (19:58:23, 21:25:00] = 3 个」的数据**保留但只作交叉核对**，主证据是 3.2 的闭合论证——
后者已覆盖「被再次修改」的情形，不需要靠扩窗去捞 `optimset.rs`。

### 3.6 关于 `24,739 B / 20:09:37 / 7BFADEE2…FC494B` 这一版（两层，不是"自述"，也不是"已核实"）

1. **同期文档记录可核**：`2026-12-08-optimset-v2-build-receipt.md` §3（该文件 mtime 21:15:35，早于任何后续改动）
   第 29 行记的就是 `24,739 / 20:09:37 / 659(B) / 7BFADEE27C003E3CDC9C62A205B4FA480A05C1CDC62177B32C944DE261FC494B`，
   与我今日说法一致 —— 这一段可核。
2. **源文件已不存在 ⇒ 版本不可复现，逐行 diff 不可做**：该 24,739 B 内容已被 21:15:10 的 24,747 B 版本覆盖，
   磁盘上无副本，因此无法对其做任何重算或逐行比对。
   「记录可核」**不等于**「版本可复现」，两者不可混写。

## 4. 冻结树三元组（**已核**，非自述）

Leader 于 21:36 独立复算，四项逐字符相符，故下列四项定性为「已核」：

| 文件 | bytes | 行数(口径B) | mtime | sha256 |
|---|---|---|---|---|
| `math\optim\optimset.rs` | 24,747 | 659 | 2026-12-08 21:15:10 | `2F5F8C0CDC18BB7D5FB59539E947E90B7DE0C53804BFB5CB3774B9098B4AF95D` |
| `math\optim\common.rs` | 31,086 | 885 | 2026-12-08 20:16:49 | `3701185FBFA3469EC3A33F52517EED7AC8DE46D628A9E42577A39A0367022C05` |
| `math\optim\fminunc.rs` | 62,555 | 1,708 | 2026-12-08 20:10:47 | `A2AF3C0C94F1AB6F75894DD2B54A32E6CB45889158327A873B6090D9438F78EF` |
| `builtins\common\indexing.rs`（交界，只读未动） | 44,971 | 1,135 | 2026-12-08 19:31:20 | `CCC9580365333ECEB4E91174274AA51B30FDC75F176C796575877B44C2520FCE` |

### 4.1 口径说明（防止套错公式）

本次四个文件 **行数(B) = LF(`0x0A`) 字节数 = `ReadAllLines().Count`**，实测：

| 文件 | LF 计数 | ReadAllLines | 末字节 | 结论 |
|---|---|---|---|---|
| `optimset.rs` | 659 | 659 | `0x0A` | 相等 |
| `common.rs` | 885 | 885 | `0x0A` | 相等 |
| `fminunc.rs` | 1,708 | 1,708 | `0x0A` | 相等 |
| `indexing.rs` | 1,135 | 1,135 | `0x0A` | 相等 |

即：四文件均以 `0x0A` 结尾，**不存在** 之前那种「LF = 行数 − 1 再 +1」的修正情形。
本报告一律写口径B，不使用 `(Get-Content).Count`（UTF-8 无 BOM 下会吞行，坑 38）。

## 5. 闸状态（写死，用于解释为什么本报告还没有实测列）

- **闸一：关闭**。原对象 `cargo test -p tl-interpreter --lib` **PID 3080 已不在**，exit code 无人采集 ⇒
  该轮结论只能写「**结局未采集（进程消失，无 exit 记录）**」，**不得写成通过**。
- **PID 3176（cargo，start 21:32:07）+ rustc 6388/14208/10316** 为**匿名活跃增量构建**，
  不在任何报备窗口内，归属未明 ⇒ 我不起任何 cargo（含自己的单测）。
- 若 3176 被强杀：按坑 41，该轮增量缓存不可信，我的重建前**必须先 `cargo clean -p` 相关 crate**。
- **闸二：未触发**。触发条件是「闸一四项交齐 + Leader 发话」；四项未齐，故冻结树回执虽已备好也不起构建。
- 构建窗口内自我约束：不改任何源码、不对 target 产物取指纹（只看存在性/mtime/大小）、
  不加不改任何 `CARGO_PROFILE_*`；内存紧则 `-j 1`。

## 6. 25 项逐条验收表（终版 exe 落盘后逐行填，未填即 `未取证`）

| # | 项 | 判据（不合格即不通过） | 实测（原文/三元组） | 结论 |
|---|---|---|---|---|
| A1 | `target\debug\tensorlab.exe` 三元组 | bytes / mtime / sha256 齐 | 未取证 | ☐ |
| A2 | `target\debug\tl-mcp-server.exe` 三元组 | 同上 | 未取证 | ☐ |
| A3 | `optimset.rs` 三元组 + 行数(B) | 必须 = 24,747 B / 659(B) / 21:15:10 / `2F5F8C0C…4AF95D` | 未取证 | ☐ |
| A4 | `common.rs` / `fminunc.rs` 三元组 | 应仍为 20:16:49 / 20:10:47 那两条 | 未取证 | ☐ |
| A5 | `indexing.rs` 三元组 | 应仍 `CCC95803…C2520FCE` / 44,971 B / 19:31:20 | 未取证 | ☐ |
| A6 | 构建回执 | `Finished` 原文 + `error[` 计数 + `^error` 计数；EXIT 未返回则明写「未取证」 | 未取证 | ☐ |
| B1 | `c1_gradobj` | 1 输出目标 + GradObj on ⇒ 报梯度文案（期望 2 输出请求失败） | 未取证 | ☐ |
| B2 | `c2_sog` | `MATLAB:optimset:InvalidParamNameWithLink` | 未取证 | ☐ |
| B3 | `c3_none`（**闸 2**） | 与改前**逐字相同**；不同即停手报 Leader | 未取证 | ☐ |
| B4 | `c3b_noopts` | 与改前逐字相同 | 未取证 | ☐ |
| B5 | `c4_conflict` | 同一 identifier | 未取证 | ☐ |
| B6 | `c5a/c5b_wronggrad` | 数值与改前一致 | 未取证 | ☐ |
| B7 | `c1b_struct_gradobj` | `struct('GradObj','on')` 仍走解析梯度 | 未取证 | ☐ |
| B8 | `c2b_struct_sog` | `struct('SpecifyObjectiveGradient',true)` 仍走解析梯度 | 未取证 | ☐ |
| C1 | `acc_reverse.m` | 反向 4 条：`isempty(optimset)`=0 / `isempty(optimget(…,'TolFun'))`=1 / `42` / `MATLAB:optimget:InvalidPropName` | 未取证 | ☐ |
| C2 | `acc_solvers.m` | fminunc/fmincon/lsqnonlin 各 ≥1 条喂 55 字段全 `[]`；与 `m_beforeA` **逐字节相同** | 未取证 | ☐ |
| C3 | `acc_truth9.m` | R1–R9；与改前**逐字节相同** | 未取证 | ☐ |
| C4 | `acc_optimoptions.m` | O1–O3；与改前**逐字节相同** | 未取证 | ☐ |
| C5 | `tl_opt_set.m` | ①55 ②逐字同序 M1/M2/M3、N1/N3/N4、B1、B2、R1–R4 | 未取证 | ☐ |
| C6 | `tl_opt_set2.m` | U1–U7 | 未取证 | ☐ |
| D1 | **B1 文案** | 原文中 `optimset:` 前缀**只出现一次** | 未取证 | ☐ |
| D2 | B1 identifier | `MATLAB:optimset:InvalidParamNameWithLink` | 未取证 | ☐ |
| E1 | `cargo test -p runmat-runtime optimset` | 三数（通过/失败/忽略）+ 分母 | 未取证 | ☐ |
| F1 | 回执追加 | 在 `2026-12-08-optimset-v2-build-receipt.md` 追加「重建后」章节，不覆盖首轮 | 未取证 | ☐ |
| F2 | 原始输出归档 | `.tmp\optimset\{res_after2, m_after2}\` | 未取证 | ☐ |

合计 25 项：A 6 + B 8 + C 6 + D 2 + E 1 + F 2。

## 7. B1 实跑原文（待贴，只允许一次前缀）

```
（终版 exe 上执行 optimset('Bogus') 的 stdout/stderr 原文贴此处）
```

判据：`optimset:` 前缀只允许出现一次。第一版 `C8D4F622` 的已知缺陷形态为
`optimset: unrecognized option name: unrecognized option name 'Bogus'. …`（**双前缀，不合格**），
该形态仅作对照批登记，不得作为终版结论。

## 8. R1–R9 逐字节比对（待填）

| 项 | 改前（`m_beforeA`，`2A1078CE`） | 终版 | 逐字节 |
|---|---|---|---|
| R1–R9 文件 | 390 B | 未取证 | ☐ |
| `acc_solvers.m` | 240 B | 未取证 | ☐ |
| `acc_optimoptions.m` | 254 B | 未取证 | ☐ |

## 9. 遗留 / 已声明的诚实缺口

1. **diff 增删行拆分：未取证**。无 git 客户端 + `third_party` 未受版本控制 ⇒ 只能给净变化
   （口径B 459 → 659）与逐 hunk 描述，不能给「新增 X 行 / 删除 Y 行」。
2. `k2_scalar_colon.rs:184` 的 `contains("exceed")` 属**弱断言，无区分力**，本批不动、不据此结案（已登记）。
3. 「两 exe 之间只差 V2 三文件」= 自述·未独立核实（见 §3）。
4. 第一版缺陷（B1 双前缀）已在源码修复但**尚无 exe 包含**；本报告 §7 的双前缀形态只作对照。
5. 本文件不覆盖任何既有报告；首轮回执仍在 `2026-12-08-optimset-v2-build-receipt.md`。
6. **不属于本单、且本重建不会解决的 4 条 adversarial 红**（**引用 platform-eng-lead 的实测，credited 给它；非本报告作者实测**）：
   platform 定性 —— `2A1078CE` ↔ `C8D4F622` 四格 `outSHA` **全同**，且三个 `.m` 的 mtime（12-07 02:47–03:50）**晚于**
   12-07 00:22–01:24 那次全绿跑 ⇒ **翻转点在 12-07 凌晨的 `.m` 重写，不在今日、不在 V2**。
   因此本报告**不得**把这 4 条写成「已随重建解决」；也**不得**为让其变绿而改 optim 代码
   （属 app-ide / toolbox 侧断言与实现分歧，已单独走单）。本条只作引用登记，作者未复跑该 4 格。

## 10. 一次「非纯追加」编辑的自我登记（含自曝未先留副件）

Leader 2026-12-08 22:03 新增规则：**纯追加可证 ⇒ 旧版=前缀、可复现、不必留副件；非纯追加（改了前文任意一个字节）⇒ 必须留副件 + 说明改了哪几行**。

本条登记本报告在 22:02–22:03 之间发生的**唯一一次非纯追加编辑**，并如实写出流程瑕疵：

- **改动位置**：§9 第 6 条（4 条 adversarial 红）唯一一处，**行数不变（5 行 → 5 行）**，
  内容由「platform 已定性，Leader 22:00 转达」改为「**引用 platform-eng-lead 的实测，credited 给它；非本报告作者实测**」，
  末尾加「本条只作引用登记，作者未复跑该 4 格」。
- **改前**：12,768 B / LF 180 / `5747A5B99FC7AC3A0BE8C3171527E3FA637B39F4AC9A93C13819D41966AEE2BB`（= Leader 21:44 独立核过的那一版）。
- **改后**：12,893 B / LF 180 / `C31CF26AAA99F5227FEFD8C5E1199755BA481DEABE5D89DCCA95F00913A169C5`。
- **副件**：`.tmp\optimset\superseded\acceptance-report.preedit-section9item6.md`
  = 12,768 B / LF 180 / `5747A5B99FC7AC3A0BE8C3171527E3FA637B39F4AC9A93C13819D41966AEE2BB`。
- **流程瑕疵（不掩饰）**：我**没有先复制副件再改**，是先改了前文才发现违反新规。副件是在改后用
  「复制当前版 + 按本条记录的唯一替换块做反向替换」重建的，其 sha256 **与 Leader 21:44 核过的 12,768 B 版逐字符相同**
  ⇒ 该副件真实（不是我编的"差不多"版本），且**反向可比证明两版之间只差 §9 第 6 条这一块**。
- 下一次非纯追加：**改之前**先落副件，再改，再报哈希。
## 11. 副件迁移回执 + 团队级留档规则登记

### 11.1 副件已迁出 `.tmp`（Leader 22:05 要求）

`.tmp` 是临时区（清理脚本/任何人一次 `Remove-Item` 即失），而该副件是本报告"旧版"的唯一实体，故迁移：

- 新位置：`docs\review\2026-12-08-optimset-v2-acceptance\superseded\acceptance-report.preedit-section9item6.md`
  实测 **12,768 B / LF 180 / mtime 22:03:52 / `5747A5B99FC7AC3A0BE8C3171527E3FA637B39F4AC9A93C13819D41966AEE2BB`**
  ⇒ 对副件本体取哈希，仍等于 Leader 22:01 独立核过的旧版，**未在复制中变形**。
- 原 `.tmp\optimset\superseded\` 那份**保留不删**（互为冗余，哈希同上）。

### 11.2 团队级规则（Leader 22:05 定，本报告后续遵守）

1. 报告/回执类文件**默认纯追加**（新内容开新小节）；
2. 必须改前文时：**改前先落副件到 `docs\` 下（不是 `.tmp`）**，改后在报告里写明**改了哪一块 + 副件的 bytes/LF/sha256**；
3. 改完对"改前长度"做一次**前缀校验**并把结果贴出（自证方式：反向替换后哈希命中旧版哈希）。

### 11.3 前缀校验（对本文件现行版本）

现行：14,588 B / LF 198 / `3F8237D71891DB96E73992B098CD59A210F330081476F0F09A63D9C83164D9B9`；
取其 **12,893 B 前缀**实测 sha256 = `C31CF26AAA99F5227FEFD8C5E1199755BA481DEABE5D89DCCA95F00913A169C5`
（= §10 登记的那一版）⇒ §10 之后的内容均为纯追加。
## 12. 重建后实测（V2 终版 `C6BAF980…`）

### 12.1 构建回执复核（Build #3，驱动 `.tmp\optimset\build_v2c.cmd`）

- `build_v2c.done.txt` **112 B / 22:06:15**，内容三行：`START=2026/12/08 周二 21:57:08.16` / `CMD=cargo build -p tl-cli -p tl-mcp-server` / `END=2026/12/08 周二 22:06:15.48`。
  **无 `EXIT=` 行 ⇒ EXIT 码「未取证」**（本报告任何位置不得写成 exit=0）。
- `build_v2c.err.log` **4,339 B / 85 行(口径B) / 22:06:14**：`error[`=**0**、`^error`=**0**、`Finished`=**1**；
  Finished 原文：`    Finished ` + "`dev`" + ` profile [unoptimized + debuginfo] target(s) in 9m 05s`。`out.log` **0 B**。
  warning 行 10 条，全部落在 `runmat-gc` / `runmat-execution-artifact` / `runmat-accelerate`（与本单三文件无关）。
- **「本次 exe 由当前树编出」的证据**（不是自我声明）：
  1. `err.log` L80–L84：`Compiling tl-interpreter v0.7.0` / `Compiling tl-toolbox v0.7.0` / `Compiling tl-commands v0.7.0` /
     `Compiling tl-cli v0.7.0` / `Compiling tl-mcp-server v0.7.0`；
  2. crate 级时间序：`target\debug\deps\librunmat_runtime-e185bad2ea192022.rlib` mtime **21:30:03**（`.rmeta` 21:24:34），
     **晚于** `optimset.rs` 的 21:15:10 ⇒ 该 rlib 只可能由 24,747 B 版本编出；本轮的 `libtl_interpreter` 21:57:51、
     `libtl_toolbox` 21:57:55、`libtl_commands` 21:57:59、`tensorlab.d`/`tl_mcp_server.d` 21:58:12，exe 链接于 22:06:05/22:06:07。

### 12.2 新 exe 三元组（本报告作者复取，与 Leader 22:09 独立取值一致）

| exe | bytes | mtime | sha256 |
|---|---:|---|---|
| `target\debug\tensorlab.exe` | 180,750,848 | 2026-12-08 22:06:05 | `C6BAF9809B468271FF43868B8CEC6C66D0B9D068C38F516868F33F310CCDDAAD` |
| `target\debug\tl-mcp-server.exe` | 180,544,000 | 2026-12-08 22:06:07 | `EEB97CF958C5CA8C029B1DD644BE18F2DFC2FD3F43C6A84019609AD7F7D187BE` |

**必须自己说清的限定**：bytes 与 V2 第一版（`C8D4F622`：180,750,848 / 180,544,000）**完全相同**，只有 sha 变了。
因此"sha 变了"只证"产物变了"，**不证**内含 `optimset.rs` 24,747 B；内含版本由 §12.1 的时间序 + §12.4 的 B1 实跑共同坐实。

### 12.3 B1（本次重建的唯一目的）—— 实跑原文，单一前缀

`tl_opt_set.m` `[T5]` 行（新 exe，stdout 第 74 行）：

```
[B1] optimset(f,'Bogus',1): ERROR id=MATLAB:optimset:InvalidParamNameWithLink msg=optimset: unrecognized option name 'Bogus'. See the options table in the documentation for a list of acceptable option parameters. Note that some parameters are only supported by OPTIMOPTIONS.
```

- `optimset:` 前缀**只出现一次**（`unrecognized option name` 也只出现一次）。
- identifier = `MATLAB:optimset:InvalidParamNameWithLink`（与真 MATLAB 逐字相同，见 `2026-12-08-optimset-v2-evidence\ml_sog3.result.txt`）。
- **与 V2 第一版的逐行 diff 只有 L74 这一行**：旧版为
  `msg=optimset: unrecognized option name: unrecognized option name 'Bogus'. …`（双前缀）。
  ⇒ 这次重建对该探针输出的全部影响就是 B1 前缀；全文其余 73 行零变化。

### 12.4 R1–R9 逐字节（与改前 `m_beforeA` / `2A1078CE` 对比）

| 探针 | after2 大小 / sha 前 16 | beforeA 大小 / sha 前 16 | 逐字节 |
|---|---|---|---|
| `acc_truth9.m` (R1–R9) | 390 B / `83E39E27C9E39257` | 390 B / `83E39E27C9E39257` | **相同** |
| `acc_solvers.m` | 240 B / `B5A5A638CEEB870E` | 240 B / `B5A5A638CEEB870E` | **相同** |
| `acc_optimoptions.m` | 254 B / `210A2E52684C4A40` | 254 B / `210A2E52684C4A40` | **相同** |
| `acc_reverse.m` | 551 B / `BEE1E3458DF9B711` | 609 B / `0CECFA765E4AF9DA` | 不同（**预期内**：V4 未知名改为报 `MATLAB:optimget:InvalidPropName`，见 §13 登记） |
| `tl_opt_set.m` | 2,367 B | 1,381 B | 不同（**预期内**：改前无 55 字段/无 B1 报错路径） |
| `tl_opt_set2.m` | 1,194 B | 585 B | 不同（**预期内**：U2 未知名丢弃 + U4 报错等） |

`acc_truth9.m` 关键行（原文）：
```
R1 | OK | 100      R2 | OK | 1e-6     R3 | OK | 100     R4 | OK | 1e-6     R5 | OK | 1e-6
R6 | ERR | MATLAB:optimget:InvalidPropName | option name not recognized; see optimset for the list of valid option names
R7 | OK | 7        R8 | ERR | MATLAB:nonExistentField | unrecognized field name in the options structure
R9 | ERR | MATLAB:nonExistentField | unrecognized field name in the options structure
```

### 12.5 九格 C（改前 `2A1078CE` / V2 第一版 `C8D4F622` / V2 终版 `C6BAF980`）

| 格 | 改前 | V2 第一版 | V2 终版 | 判定 |
|---|---|---|---|---|
| c1_gradobj | `Error (line 4): semantic function anonymous#2 expected 1 outputs, got 2` | 同 | 同 | 三版一致：解析梯度路径被走到 |
| c2_sog | `1 outputs, got 2`（旧别名生效） | `optimset: unrecognized option name: unrecognized option name 'SpecifyObjectiveGradient'…`（双前缀） | `optimset: unrecognized option name 'SpecifyObjectiveGradient'…`（**单前缀**） | 改后与 MATLAB 对齐；终版前缀已修 |
| c3_none（**闸 2**） | `CELL c3 x1=0 x2=-1.49012e-08 fval=2.22045e-16` | 同（逐字节） | 同（逐字节） | **通过** |
| c3b_noopts | `CELL c3b x1=0 x2=-1.49012e-08 fval=2.22045e-16` | 同 | 同 | 通过 |
| c4_conflict | 收敛（旧行为） | 报 `…InvalidParamNameWithLink`（双前缀） | 同（**单前缀**） | 改后与 MATLAB 对齐 |
| c5a_wronggrad | `CELL c5a x1=1.42109e-14 x2=2.4869e-14 fval=8.20415e-28` | 同 | 同 | 通过 |
| c5b_wronggrad_plain | `CELL c5b x1=0 x2=-1.49012e-08 fval=2.22045e-16` | 同 | 同 | 通过 |
| c1b_struct_gradobj | 无此格 | 无此格 | `1 outputs, got 2` | **struct('GradObj','on') 仍走解析梯度** |
| c2b_struct_sog | 无此格 | 无此格 | `1 outputs, got 2` | **struct('SpecifyObjectiveGradient',true) 仍走解析梯度** |

注：stderr 每个错误都会出现"同一文本两次、中间夹 `[VM n ms]`"，那是**另一张单**（`TL-L5-ERR-STDERR-DOUBLE-WRITE`）的现象，
本报告只登记、不据此结案；上表的"单前缀/双前缀"判断取自**首次出现**的那一句，两次出现内容相同。
## 13. 结单口径 + 25 项逐项验收表（E 项：不可执行，已定性）

### 13.1 结单口径（Leader 2026-12-08 22:48:44 裁决，原样执行）

1. 前三项（A 锚 / B 九格 + C 六脚本 / D B1 文案）为**实证项**，逐项见 §13.4。
2. 第四项 E **定性为「不可执行，已定性」**：`runmat-runtime` 的 lib **test** target 在当前树不可编。
3. 全文**不给出任何测试成功结论**，也不存在"该范围已过"这类结论——本次 `cargo test -p runmat-runtime optimset` **没有产生任何 `test result:` 行**：既没有通过数，也没有失败数、忽略数。缺的不是"数字不好看"，是"没有数字"。
4. **该 crate 的 test target 当前不可编，测试证据缺口由 `TL-RUNTIME-TEST-TARGET-COMPILE` 承接。**
5. 命令范围只有 `cargo test -p runmat-runtime optimset`。即使将来这个范围能跑，也**不能外推**为 `tl-interpreter` 或全仓结论；本次连该范围都未产生结果，更谈不上范围外。

### 13.2 E1：命令 / 驱动 / 退出码 / 必须分开写的两件事

| 项 | 实测 |
|---|---|
| 命令（原样） | `cargo test -p runmat-runtime optimset` |
| 驱动 | `.tmp\optimset\unittest_v3.cmd`，WMI 分离启动，**2026-12-08 22:30:12**（cargo PID 3684 / rustc PID 9272） |
| **退出码** | **未取证，不追认**。`unittest_v3.cmd` 用的是缺陷模板（坑 46），`unittest_v3.done.txt` 只有 **78 B / 22:30:12.383** 两行（`START=` / `CMD=`），**没有 EXIT 行**。失败事实由下面 `error[` / `test result:` 两条独立支撑，**不靠退出码**。 |
| 日志 | `.tmp\optimset\unittest_v3.err.log`（`out.log` 0 B，cargo 进度走 stderr） |
| 读取方式 | 该文件被 cargo 独占写锁：`ReadAllText` 直接抛"正由另一进程使用"。用 `FileStream(Open, Read, FileShare::ReadWrite)` 读取，`FileInfo.Refresh()` 取真实大小 |

**日志仍在增长，所以任何一次计数都是快照**——这点必须写在数字旁边：

| 快照时刻 | bytes | mtime | LF | `error[` | `^error` | `test result:` |
|---|---:|---|---:|---:|---:|---:|
| 22:42:09.941 | 176,762 | 22:42:09.941 | 3,386 行 | 318 | 322 | **0** |
| 22:51:54.949 | 177,948 | 22:48:45.409 | 3,407 | 320 | 325 | **0** |

两次快照之间 `error[` 从 318 涨到 320 ⇒ **计数是阶段值**；结论不依赖具体计数，只依赖"`error[` 远大于 0 且 `test result:` 计数 = 0"。

错误码分布（22:51:54 快照，合计 320 = `error[` 计数）：

| 错误码 | 条数 |
|---|---:|
| E0433 | 176 |
| E0195 | 101 |
| E0432 | 35 |
| E0599 | 4 |
| E0277 | 3 |
| E0308 | 1 |

rustc 自己的收尾行（原文）：

```
error: could not compile `runmat-runtime` (lib test) due to 324 previous errors; 7 warnings emitted
```

（324 是 rustc 统计的 error 诊断数，与上面"带 `error[EXXXX]` 码的 320 条"不是同一个口径，两个数都照抄，不做换算。）

#### ① 失败站点分布（事实）

- 出错位置文件数：**84 个不同文件**；`math\optim` 路径命中数 = **0**（`NO_OPTIM_PATH_IN_ERROR_SITES`：在整份日志里匹配 `math[\\/]optim`，命中 0 次）。
- 头部集中点（按 `-->` 位置统计）：`builtins\io\data\mod.rs` 52、`builtins\io\mat\save.rs` 18、`lib.rs` 17、`builtins\io\filetext\fclose.rs` 16、`builtins\io\repl_fs\uiputfile.rs` 15、`uigetfile.rs` 15、`uigetdir.rs` 15、`builtins\plotting\core\context.rs` 14。
- 两类根因（各有代表行）：
  - `E0433` ×176：`cannot find module or crate \`runmat_accelerate\``，代表点 `builtins\strings\text_analytics\encode.rs:953`，位于 `#[cfg(test)] mod tests`（该模块起于 605–606 行）——即**只在 test target 里编译**的代码引用了并不存在的 `runmat_accelerate`（本 crate 依赖的是 `runmat-accelerate-api`）。
  - `E0432` ×35：`unresolved import \`tempfile\``，其中同一行内直接含 `tempfile` 字样的 28 条；而 `runmat-runtime\Cargo.toml` **没有 `[dev-dependencies]` 段**。

#### ② 引入时间：**不可判**

- 本机**无 git 客户端**，`third_party\runmat` 不在版本控制下（无 `.git`）⇒ 没有历史可比对、也没有逐行 diff 可做。
- 因此"这些测试模块是哪一天变成编不过的"**给不出时间证据**，只能写**不可判**。
- **重点（Leader 22:48:44 的限定，照录）**：「错误站点不在 `math\optim` 下」这一条**只能支撑①的失败点分布，不支撑"不是本次改动引入的"**。分布与引入时间是两件事，本报告不写后者，任何"所以不是我们改坏的"式推论都不成立。

### 13.3 v4 已取消；改做 3 秒模板自证

- **v4 取消**（Leader 22:48:44 裁决）：v4 唯一的增量是"这条命令在当前树返回 101"，而 101 是 cargo 失败的标准码，**不改变任何结论**——`error[`=318/320、无 `test result:` 已经定性，再花十几分钟重编去拿一个早就知道的数字没有信息量。v4 的自动串联任务已被终止，**v4 从未启动**，不存在 v4 的日志可引。
- **模板自证（与第 3 次构建、与 v3 都无关，只证模板写法）**：`exittest2.cmd` 内 `cmd /c exit 3`，按修正写法 `>>"%DONE%" echo EXIT=%ERRORLEVEL%` 落盘，实测：

  | 项 | 实测 |
  |---|---|
  | 产物 | `.tmp\optimset\exittest2.txt` |
  | bytes / mtime | **76 B** / 2026-12-08 22:51:12.483 |
  | sha256 | `A3E052B9914E5258F1501DE1C593291CAE31BA80AEF69A98BC2ED0070FB9543B` |
  | 内容（3 行） | `START=2026/12/08 周二 22:51:12.41` / `EXIT=3` / `END=2026/12/08 周二 22:51:12.48` |
  | 驱动自身退出码 | 0（最后一条命令是 `echo`）——`EXIT=3` 才是被捕获的那个值；模板证的是"捕获行能落盘且值正确" |

  对照反例 `exittest.cmd`：`echo A1=%ERRORLEVEL%>>"file"` 那一行**彻底不落盘**（产物仅 13 B），A2/A3 保留 ⇒ 缺陷在书写形式（`%ERRORLEVEL%` 紧邻 `>>` 被解析成句柄 0 重定向），不在 `%ERRORLEVEL%` 本身。Leader 已独立复现同一现象（`exittest_leader.txt` 13 B）。
- v3 的 `unittest_v3.done.txt`（78 B）**保持原样不动**，它就是"模板缺陷"的物证。

### 13.4 25 项逐项验收表

勾选规则：**逐条给证据锚点**，不接受"以上都重跑了"。锚点一律指向本报告章节或 `.tmp\optimset\` 下的原始输出。

| # | 项 | 结果 | 证据锚点 |
|---|---|---|---|
| A1 | `tensorlab.exe` 三元组 | **✓** 180,750,848 B / 22:06:05 / `C6BAF980…CCDDAAD` | §12.2 |
| A2 | `tl-mcp-server.exe` 三元组 | **✓** 180,544,000 B / 22:06:07 / `EEB97CF9…D187BE` | §12.2 |
| A3 | `optimset.rs` 三元组 + 行数(B) | **✓** 24,747 B / 659 / 21:15:10 / `2F5F8C0C…B4AF95D` | §4、§12.1 |
| A4 | `common.rs` / `fminunc.rs` 三元组 | **✓** 31,086 B / 885 / 20:16:49 / `3701185F…022C05`；62,555 B / 1,708 / 20:10:47 / `A2AF3C0C…8F78EF`（与首轮一致，未动） | §4 |
| A5 | `indexing.rs`（交界文件） | **✓** 44,971 B / 1,135 / 19:31:20 / `CCC95803…C2520FCE`；22:46 复取仍相同，全程只读未改 | §4、§12.1 |
| A6 | 构建回执 | **✓（EXIT 未取证）** `Finished … in 9m 05s`、`error[`=0、`^error`=0、`Finished`=1；EXIT 明写未取证 | §12.1、构建回执 §6.2 |
| B1 | `c1_gradobj` | **✓** 三版逐字节同：`semantic function anonymous#2 expected 1 outputs, got 2` | §12.5 |
| B2 | `c2_sog` | **✓** 终版报 `MATLAB:optimset:InvalidParamNameWithLink`，**单前缀** | §12.5 |
| B3 | `c3_none`（**闸 2**） | **✓** `CELL c3 x1=0 x2=-1.49012e-08 fval=2.22045e-16`，三版逐字节相同 | §12.5 |
| B4 | `c3b_noopts`（归因对照） | **✓** 与改前逐字节相同 | §12.5 |
| B5 | `c4_conflict` | **✓** 报同一 identifier，终版单前缀 | §12.5 |
| B6 | `c5a` / `c5b` | **✓** c5a `x1=1.42109e-14 x2=2.4869e-14 fval=8.20415e-28`；c5b `x1=0 x2=-1.49012e-08 fval=2.22045e-16` | §12.5 |
| B7 | `c1b_struct_gradobj` | **✓** `1 outputs, got 2` ⇒ `struct('GradObj','on')` 仍走解析梯度 | §12.5 |
| B8 | `c2b_struct_sog` | **✓** `1 outputs, got 2` ⇒ `struct('SpecifyObjectiveGradient',true)` 仍走解析梯度 | §12.5 |
| C1 | `acc_reverse.m` 反向 4 条 | **✓** 4 条全符（`isempty(optimset)`=0 / `isempty(optimget(…,'TolFun'))`=1 / `42` / `Bogus` 报 `MATLAB:optimget:InvalidPropName`）；文件 551 B（改前 609 B，差值**预期内**） | §12.4 |
| C2 | `acc_solvers.m` | **✓** 与改前 `m_beforeA` **逐字节相同**（240 B / `B5A5A638…`） | §12.4 |
| C3 | `acc_truth9.m` R1–R9 | **✓** 逐字节相同（390 B / `83E39E27…`） | §12.4 |
| C4 | `acc_optimoptions.m` O1–O3 | **✓** 逐字节相同（254 B / `210A2E52…`）⇒ 未回归 | §12.4 |
| C5 | `tl_opt_set.m` | **✓** 2,367 B：①55 ②逐字同序 ③M1/M2/M3 ④N1/N3/N4 ⑤B1 ⑥B2 ⑦R1–R4 | §12.3、§12.4 |
| C6 | `tl_opt_set2.m` | **✓** 1,194 B：U1 `GradObj` 保名 / U2 `Bogus` 丢弃 / U3 / U4 单字符串 / U5 合并 / U6 默认 9 / U7 class | §12.4 |
| D1 | `[B1]` message 单一前缀 | **✓** `msg=optimset: unrecognized option name 'Bogus'. See the options table …` | §12.3 |
| D2 | B1 identifier | **✓** `MATLAB:optimset:InvalidParamNameWithLink`（与真 MATLAB 逐字同，见 `2026-12-08-optimset-v2-evidence\ml_sog3.result.txt`） | §12.3 |
| E1 | `cargo test -p runmat-runtime optimset` | **不可执行，已定性**（编译失败）：`error[`=320（22:51:54 快照）、`test result:`=**0**、EXIT **未取证**；失败站点 84 文件、`math\optim` 命中 0；引入时间**不可判** | §13.2 |
| F1 | 构建回执追加"重建后"章节 | **✓ 已纯追加**：4,567 B → **9,979 B** / LF 58 → 136 / 22:52:47 / `71BB1C753A3B17A3951565D81CF993932EFC8C09EE76477808A95CF860E47BA8`；追加后 `prefix[0,4567)` 的 sha256 = `6568C2729862D472931B7F8BF9C2FC63487A657F2F578D7EB14AB24CA9003C22`，与追加前**逐字节相同**（比对结果 True） | 构建回执 §6 |
| F2 | 原始输出归档 | **✓** `res_after2\` 19 文件 / 4,097 B；`m_after2\` 13 文件 / 5,584 B（含各自 `after2_SUMMARY.txt`） | `.tmp\optimset\` |

合计：25 项，**24 项实证 ✓，1 项（E1）不可执行已定性**。没有任何一项以"应该/大概"落笔，也没有任何一项用"以上都重跑了"代替。

### 13.5 证据缺口与承接

| 缺口 | 状态 | 承接 |
|---|---|---|
| `cargo test -p runmat-runtime optimset` 的任何测试结果 | **不存在**（`test result:` 计数 = 0，非"失败若干"） | `TL-RUNTIME-TEST-TARGET-COMPILE` |
| 第 3 次构建的 EXIT 码 | **未取证**（驱动模板缺陷） | 不追认；由 `Finished` + rlib 时间序 + 链接时刻替代（§12.1） |
| `optimset.rs` 新增/删除逐行拆分 | **未取证**（无 git 客户端、`third_party` 未纳管） | 只给净变化口径B 459→659 与逐处替换块清单（构建回执 §3） |
| 首轮 24,739 B 版本（`7BFADEE2…FC494B`） | **不可复现**：已不在盘上 | 只作历史登记，不参与任何逐行比对 |
| 四格对抗红（platform 的发现） | **不在本单范围**，本单也**未**修复 | platform 的 `TL-ADVERSARIAL-4REGRESSION-TRIAGE` |

### 13.6 读锁文件 / 写回执的方法论（本轮两条硬规则）

1. **读另一个进程正在写的文件，先 `FileInfo.Refresh()`**。`Get-ChildItem` 的 `.Length` 与 `ReadAllBytes` 会在写锁下**静默**返回 0 B / 空内容；"读到 0 字节"不等于"文件是 0 字节"。要内容用 `Get-Content -Tail`，或 `FileStream(Open, Read, FileShare::ReadWrite)`。
2. **追加式改文档：默认纯追加；纯追加必须自证**。追加前记三项（bytes / LF / mtime / sha256），追加后取 `prefix[0, 原bytes)` 的 sha256 与追加前比对，相符才算"纯追加"。本轮 F1 的比对结果见 §13.4 F1 行（True）。若需要非纯追加（改正文），必须先把原文件复制到 `docs\review\` 下保留，再写清改了哪几行——`superseded\acceptance-report.preedit-section9item6.md`（12,768 B / LF 180 / `5747A5B9…66AEE2BB`）即此规则的产物。

### 13.7 两项补记（纯追加，22:54 落笔）

1. **v4 从未启动的物证**：`.tmp\optimset\` 下 `unittest_v4*` 只有 `unittest_v4.cmd`（437 B / 22:35:03），**没有** `unittest_v4.done.txt`，也没有 `.out.log` / `.err.log`。串在 v3 之后的自动启动条件（v3 写出 `END=`）从未满足，22:49 左右又把该串联等待进程终止 ⇒ v4 一次都没跑，不存在可引的 v4 结果（与其"拿 101"的判断无关，纯粹是没跑）。
2. **v3 的日志状态**（截至 22:53:59）：`unittest_v3.err.log` 177,948 B / mtime **22:48:45.409** 已 5 分钟无增长，末行为 `warning: build failed, waiting for other jobs to finish...`；但 **cargo PID 3684 / rustc PID 9272 仍在运行**（22:30:12 / 22:30:14 起），所以 §13.2 的计数**仍然是快照，不是终值**。`unittest_v3.done.txt` 仍是 **78 B / 22:30:12.383** 两行（无 `EXIT=`、无 `END=`）——**这是 v3 自身进程尚未收尾造成的，我没有对这两个文件做过任何写入**。
3. 由此顺带一条运行态事实：该 cargo 进程仍在**持有 `target\` 目录锁**。任何人此后再起 cargo（含其它成员的构建窗口）都会排队等它，直到它自己退出或被收掉——这条只登记，处置权不在本单。

### 13.8 v3 终止记录 + 坑 46 的数据相关性（纯追加，23:0x 落笔）

#### 13.8.1 终止事实（口径按 Leader 22:58:39 指令）

> **v3 由 Leader 22:58 指令终止；终止前已取得 `error[`、`^error`、零 `test result`；终止不改变任何结论。**

- 终止时刻 `2026-12-08 22:59:15.090`；方式 = 只杀目标 PID：先 `Stop-Process -Id 3684 -Force`（cargo），0.8 s 后 `Stop-Process -Id 9272 -Force`（rustc）。**未用** `taskkill /T` 等树杀、**未**碰驱动 cmd shell（坑 45②）。终止后 `Get-Process cargo,rustc` = **NONE**。
- 终止前 CPU：rustc PID 9272 = **5,334 s**（Leader 侧读到 5,073 s，同一趋势）。
- 终止时日志（结论依赖的数字）：`unittest_v3.err.log` **177,948 B** / mtime **22:48:45.409**（终止时已 10 分钟零增长）/ LF 3,407 / `error[`=**320** / `^error`=**325** / `test result:`=**0**；终止后 sha256 = `C56EA40C01E18A82255AD2A52FA5917EC964439AF2A0F7E45636F2F1DC6F6746`；`unittest_v3.out.log` = 0 B。
- 计数口径：22:42:09.941 快照为 318 / 322，22:51:54 与终止时为 320 / 325。**318 不是终值**；两个数都是同一份仍在增长的日志的快照，§13.2 的"计数是快照"限定因此成立。
- 事实记录另落 `.tmp\optimset\unittest_v3.TERMINATED.md`（含终止指令来源、PID、方式、两版快照、坑 41 预警）。

#### 13.8.2 `done.txt` 后两行不是本报告作者写的

| 时刻 | bytes | 内容 |
|---|---:|---|
| 22:30:12.383（终止前） | **78** | `START=` / `CMD=` 两行 |
| 22:59:13.076（终止后） | **120** | 追加 `EXIT=-1` / `END=2026/12/08 周二 22:59:13.07` |

两行由**驱动 cmd shell 自己在 cargo 结束后写出**，本报告作者未对该文件做任何写入、未伪造 `END=`。
`EXIT=-1` 是 `Stop-Process -Force`（TerminateProcess，退出码 -1）留下的**终止痕迹**，**不是** cargo 的编译失败码，**不得**被引用为"cargo 返回 -1"或"测试失败码"。

#### 13.8.3 坑 46 精化：缺陷是**数据相关**的，不是"永远丢行"

`unittest_v3.cmd` 第 9 行 = 缺陷写法 `echo EXIT=%ERRORLEVEL%>> "%DIR%unittest_v3.done.txt"`。它历史上丢过行（22:33 的 `exittest` 实验，值为 `0` 时整行消失），本轮却写出了 `EXIT=-1`。两次都不假，规则如下：

- `%ERRORLEVEL%` 展开成**纯非负数字**（`0`、`101`…）⇒ 紧邻 `>>` 的那串数字被解析成**句柄号**，整行被重定向吃掉，文件里没有这一行；
- 展开成**带符号值**（`-1`）⇒ 紧邻 `>>` 的不是纯数字句柄，`>>` 按普通输出重定向处理，整行正常落盘。

⇒ 缺陷恰好吞掉"退出码非负"这个**最常见、也最需要记录**的情形（编译失败通常是 `101`、成功是 `0`），所以模板**必须**写成 `>>"%DONE%" echo EXIT=%ERRORLEVEL%`。构建回执 §6.5 的模板结论不变，此处只是把"为什么"补全；同一段补记另见回执 §6.8。

#### 13.8.4 坑 41 预警（随终止生效）

外部终止可能让增量缓存残损：后续任何一次编译若出现"莫名 link / 编译错误"，**先怀疑缓存**、先确诊再 `cargo clean -p`，不要改代码去绕。

### 13.9 坑 46 的 2×2 实测矩阵（把"数据相关"从推断变成实测，23:0x 落笔）

按 Leader 23:02:56 要求：`坏写法 / 好写法 × cmd /c exit 0 / cmd /c exit 3` 四格，逐格贴 bytes + 内容原文 + 是否出现 EXIT 行。
四个最小驱动都放在 `.tmp\optimset\`，每个都先写 `START=`、中间 `cmd /c exit N`、最后写 `END=`，只有 EXIT 行的写法不同：

| 格 | 驱动 | EXIT 行写法 | 产物 bytes | 内容原文（CR/LF 转义后） | EXIT 行 |
|---|---|---|---|---|---|
| 坏 × exit 0 | `m1_bad_exit0.cmd` | `echo EXIT=%ERRORLEVEL%>> "…"` | **36** | `START=23:03:19.83` / `END=23:03:19.93` | **无** |
| 坏 × exit 3 | `m2_bad_exit3.cmd` | 同上 | **36** | `START=23:03:21.93` / `END=23:03:21.95` | **无** |
| 好 × exit 0 | `m3_good_exit0.cmd` | `>>"…" echo EXIT=%ERRORLEVEL%` | **44** | `START=23:03:22.96` / `EXIT=0` / `END=23:03:23.05` | **有** |
| 好 × exit 3 | `m4_good_exit3.cmd` | 同上 | **44** | `START=23:03:23.99` / `EXIT=3` / `END=23:03:24.04` | **有** |

产物三元组：

| 产物 | bytes | LF | mtime | sha256 |
|---|---:|---:|---|---|
| `m1_bad_exit0.txt` | 36 | 2 | 23:03:19.940 | `D140DB06A41DC1BACE5B92C9D2501381DFB3BF7C57A508059BAB3C9155040F9F` |
| `m2_bad_exit3.txt` | 36 | 2 | 23:03:21.953 | `794B368DA8D5B8F41037BC9C7385B32D35D1F444659DCE0444A3E816AD33472A` |
| `m3_good_exit0.txt` | 44 | 3 | 23:03:23.057 | `0B381692BC9A2B30FCA270745BC05D6032880F0FDA6B25E1CEAFE0FBE1A6AD53` |
| `m4_good_exit3.txt` | 44 | 3 | 23:03:24.041 | `7A82F4DC7892925C65C51FDF72DFF038338D446ABF61F7C54D93114ADAEADD3E` |

结论（实测，非推断）：

1. **坏写法在 `0` 与 `3` 两种退出码下都丢行**（36 B 只有 START/END 两行），说明丢失与"具体是哪个非负码"无关——只要是**纯非负数字**就丢。
2. **好写法两种退出码都正常落盘**，且值正确（`EXIT=0` / `EXIT=3`）。
3. 坏写法还有副作用：该行被解析成句柄重定向后，**原路径文本被当普通文本打到控制台**（四个驱动运行时的控制台都出现了 `EXIT=` 残片），即"文件里没写、屏幕上多写"。
4. `-1`（终止痕迹）之所以能写出来，是因为它带符号、不是纯数字句柄号——这正是 §13.8.3 的数据相关性；但**它恰好是异常形态**，所以"看到有 EXIT 行"不代表模板正确，反而更危险。

⇒ 模板一律用 `>>"%DONE%" echo EXIT=%ERRORLEVEL%`。

### 13.10 计数口径对齐（E0433/E0195/E0432 的分母）

本报告的分母与分项都取自**行首锚定**的正则 `(?m)^error\[(E\d{4})\]`，实测与"全文任意位置匹配"结果**完全相同**（锚定=任意位置）：

`E0433`=176、`E0195`=101、`E0432`=35、`E0599`=4、`E0277`=3、`E0308`=1，合计 **320 = `error[` 计数**，是自洽的分区。

Leader 23:02:56 的独立读数给出的分项是 `E0433`=177 / `E0195`=103 / `E0432`=36（合计 316，≠ 320），说明那一版把代码串在 `note:` / `help:` 等非诊断首行的提及也计入了。**总计数 320 / `^error` 325 / `test result:` 0 / 177,948 B / LF 3,407 两侧完全一致，分歧只在分项口径**。本报告采信"行首锚定且分区自洽"这一版；Leader 那版作为另一口径并列登记，不做合并、不取平均。

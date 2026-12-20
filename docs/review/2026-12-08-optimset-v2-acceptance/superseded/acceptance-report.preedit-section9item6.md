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
6. **不属于本单、且本重建不会解决的 4 条 adversarial 红**（platform 已定性，Leader 22:00 转达）：`2A1078CE` ↔ `C8D4F622`
   四格 `outSHA` **全同**，且三个 `.m` 的 mtime（12-07 02:47–03:50）**晚于** 12-07 00:22–01:24 那次全绿跑
   ⇒ **翻转点在 12-07 凌晨的 `.m` 重写，不在今日、不在 V2**。因此本报告**不得**把这 4 条写成「已随重建解决」；
   也**不得**为让其变绿而改 optim 代码（属 app-ide / toolbox 侧断言与实现分歧，已单独走单）。

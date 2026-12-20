# 用户裁决 A 落档：P2 由人工评审门裁 PASS（`TL-EXE-ACCEPT-PRINTFG` 放行依据）

> 性质：**裁决落档页**，不是新的机器判定。本页不重跑任何探针、不改任何判据、不改既有证据。
> 一句话：`P1–P9` 的**机器结论仍是 `INCONCLUSIVE`**；`P2` 这一项由**用户人工评审门**裁为 `PASS`，本单据此放行。二者并存，互不改写。

## 0 文件头（七项）

| 项 | 值 |
|---|---|
| 本文件 sha256 | `D44A5EAFFC94504FF2C805D655D9539DF30B42C24E937F84BA83B37DAE058F0F`（**口径**：把本字段 64 位十六进制替换为 64 个 `0` 后，对整个文件计算 SHA-256；替换等长，故下方 bytes/行数即最终文件值。不写"替换后"的自身 sha，避免自指猜测） |
| bytes | 8957（`(Get-Item).Length`） |
| 行数 | 95（`[System.IO.File]::ReadAllLines().Count`，口径 B） |
| mtime | 2026-12-07 21:52:36（本机 `+08:00`） |
| 生成脚本 | `F:\软件开发\TensorLab\.tmp\kfixprintg\accept_printfg\Write-RulingA.ps1`（绝对路径；所有三元组由脚本现读磁盘得出，不手抄） |
| 生成方式 | 脚本 `[System.IO.File]::WriteAllText` **直写**，不经 `edit_file` ⇒ **无 §8.1 回执行，属机制必然、非遗漏**（同类产物以"脚本路径 + 终态三元组 + Leader 独立复算"为证据） |
| 方法/来源 | 裁决原文取自 Leader 2026-12-07 21:50 转达；证据三元组现读磁盘；242 条归属重算自 `l1_P2-split.txt` + `l1_P2-split-refine.txt` 并在脚本内断言合计 = 242 |

## 1 用户裁决原文与时点

**裁决时点**：人工评审门 2026-12-07 **21:3x**；Leader 转达落地 **2026-12-07 21:50:28**（`+08:00`）。

**裁决原文（Leader 转达，逐字照录）**：

> 裁决① P2 = A（人工评审后裁 PASS）→ `TL-EXE-ACCEPT-PRINTFG` 放行。
> 裁决② = ① 收尾 → 今晚**不启动** 88 条转桶复跑、**不启动** `m1` 回归、**不开第二窗口**。`TL-K2-INDEX-FORMS` 明天整段开。

**边界声明（硬线）**：本页**未经手用户原始消息文本**，上引为 Leader 转达原话；**用户内部审阅到什么深度，本页不作推断、不替用户背书**，也不声明"用户已完成 242 条逐条审阅"。本页只记录两件事：① 裁决结果 = A；② 评审依据 = 下列文件。

## 2 评审依据文件清单（各带 sha256 + bytes + 行数口径 B + 路径）

| 文件 | sha256 | bytes | 行数（口径B） | mtime | 路径 | 说明 |
|---|---|---:|---:|---|---|---|
| `P2-forensics.md` | `4B10B555C2BFD52295AB048E5B682377587AFEB949C745461A8D0DB3BF64E043` | 16410 | 110 | 2026-12-07 21:32:58 | `F:\软件开发\TensorLab\docs\review\2026-12-07-exe-accept-printfg\P2-forensics.md` | 主证据：三段取证 + 方法天花板 + 两句分写 |
| `l1_P2-classification.txt` | `92656536102859FE2B075211B8CC9E06E63284799030BFA5CB58804EC6E1B1DC` | 49689 | 271 | 2026-12-07 21:26:00 | `F:\软件开发\TensorLab\.tmp\kfixprintg\accept_printfg\l1_P2-classification.txt` | 242 个匹配位逐条（offset｜pattern｜段｜内嵌源路径｜±28B 上下文） |
| `l1_P2-lines.txt` | `C5F7614743C37B5D936E057E870657BFF90D2E1EA53710740D8D97C9F7E6A0CF` | 13418 | 117 | 2026-12-07 21:27:25 | `F:\软件开发\TensorLab\.tmp\kfixprintg\accept_printfg\l1_P2-lines.txt` | 82 个 Select-String 行逐行性质 |
| `l1_VERDICT.txt` | `A930BBE848CC736709BCF21D703ABA3A74CFE84FFAE6334437F705E2BECDFE94` | 950 | 17 | 2026-12-07 21:21:18 | `F:\软件开发\TensorLab\.tmp\kfixprintg\accept_printfg\l1_VERDICT.txt` | P1–P9 机器结论原件（**仍为 INCONCLUSIVE，未改动**） |

补充取证（同一批扫描的中间产物，供追溯，未改动）：

| 文件 | sha256 | bytes | 行数（口径B） | mtime | 路径 | 说明 |
|---|---|---:|---:|---|---|---|
| `l1_P2-split.txt` | `79B1D2069D31C32128FDF7162D4567DB326AAC3233753C16E09F77E0B954BE79` | 17111 | 113 | 2026-12-07 21:29:35 | `F:\软件开发\TensorLab\.tmp\kfixprintg\accept_printfg\l1_P2-split.txt` | 三类切分 + 类3 七条 + fake 40 单表 |
| `l1_P2-split-refine.txt` | `87C34C68A33C4BA1AF4758E44C500CF64386FDDED5C46D3C2707363D6F68FB1C` | 6414 | 41 | 2026-12-07 21:30:11 | `F:\软件开发\TensorLab\.tmp\kfixprintg\accept_printfg\l1_P2-split-refine.txt` | 32 条未溯源的 ±30000 B 复核（含距离） |

## 3 242 条归属摘要与算术自核

| 类 | 条数 |
|---|---:|
| 1 rustc / stdlib | **138** |
| 2 第三方 registry | **65** |
| 3 **本项目路径** | **7** |
| 0 未溯源（最近 token 仅裸文件名，无前缀） | **32** |
| **合计** | **242** |

**算术自核**：`138 + 65 + 7 + 32 = 242`；类1 与类2 中分别有 6 / 3 条为 **2.4–10.8 KB 远距弱归属**（距离逐条见 `l1_P2-split-refine.txt`）；本页**不称"242 条全部溯源完毕"**。

> 口径提醒：242 是"匹配位"数；`Select-String` 的 82 是"行"数（exe 里一行 = 换行分隔的二进制 blob，一个 blob 可含 1–N 个位）。两种口径**不可互换**。

## 4 定性摘要

- **本项目 7 条全部是英文单词 `invariant`**（`variant` 作为其子串被匹配），位于本项目 runmat 的 panic / 错误消息字面量：`runmat-vm\src\compiler\core.rs` 5 条、`runmat-runtime\src\builtins\control\pole.rs` 1 条、`runmat-runtime\src\builtins\strings\text_analytics\encoding.rs` 1 条。
- **`fake` 40 条全部为 HDF5 文件名 / API 与枚举串**：HDF5 38 条（`H5Ffake.c` 10 / `H5T.c` 4 / `H5S.c` 4 / `H5private.h` 20，如 `can't allocate fake file struct`）+ GPU 后端枚举串 1 条（`...swiftshaderllvmpipeFake map`）+ 第三方断言消息 1 条（`assertion failed: fake_iter.next().is_none()`）。
- **与 `no_fake_echo` 走查 / 测试名相关 0 处；`FAKE` / `fake_return` 类值级造假标记 0 处。**
- 方法天花板：约 40 条落在"错误路径会被打印"的诊断模板上，"会输出给用户"成立，但"**是否真被打印**"串检**判不了**；`.text` 命中 0 属正常（字符串本在 `.rdata`/`.data`），**不据此推断无标记**。

## 5 PASS 的效力来源（显式声明）

**本次 `PASS` 的效力来源 = 用户人工裁决（A · 人工评审后裁 PASS），不是 P2 判据自动通过。**
P2 的原判据（"0 命中 ⇒ PASS，有命中 ⇒ 旁证类 INC"）在 PE 二进制上**结构性无区分力**：字符串扫描无法区分"英文单词 / 第三方诊断串"与"真正的调试或造假标记"。这是**判据缺陷**，不是本单缺陷，也不是被测 exe 的缺陷。

## 6 机器原文 `INCONCLUSIVE` 与人工裁 `PASS` 并存（防误读）

- `l1_VERDICT.txt` = **950 B / 17 行（口径 B）/ `A930BBE848CC736709BCF21D703ABA3A74CFE84FFAE6334437F705E2BECDFE94` / 2026-12-07 21:21:18**，**一字节未改**。其内容仍是：
  - `P2  class=S  INC  P2 INC (82 hit line(s): cannot separate benign symbol names from real markers)`
  - `VERDICT = INCONCLUSIVE  (rc=3)` / `reason  = no FAIL, but undecided: P2`
- **关系**：机器结论说的是"**有 1 项未判定**（P2 无区分力）"；人工裁决说的是"**这 1 项由人工评审门裁为 PASS**"。两者**并存、互不改写**：`PASS` 是人的判断，不是脚本的输出。
- **引用纪律**：任何引用必须**同时**给出"机器 `INCONCLUSIVE`（8 PASS / P2 INC）"与"P2 由用户人工裁 PASS"两件事；**不得只引其一**，更不得把本页读成"机器判过 PASS"。

## 7 限制句（必须随本页一起引用）

1. **后续任何构建不得依据 P2 自动放行**：需**重新走人工门**，或等 **P2 判据修复**（使其在二进制上具备区分力）后再自动判定。
2. 本页与 `P2-forensics.md` **不构成对 P2 判据本身的认可**；判据缺陷仍登记为待修项（`docs/gaps.md` 的 `P2-CRITERION-UNDECIDABLE` 行）。
3. 本页不替用户背书审阅深度；`P1–P9` 的 `P4`（mtime 只记录不比对）、`P2`（旁证类 INC）两项的性质不因本裁决改变。

## 8 本单其它既有证据（本页未改动，仅登记三元组）

| 文件 | sha256 | bytes | 行数（口径B） | mtime | 路径 |
|---|---|---:|---:|---|---|
| `P3-manifest-numeric.txt` | `D3C0E35BAB712C07FC2DF6D94D769F6E737E51272199FA4B805A4E7123A5F010` | 5094 | 35 | 2026-12-07 21:24:46 | `F:\软件开发\TensorLab\docs\review\2026-12-07-exe-accept-printfg\P3-manifest-numeric.txt` |  |
| `triple-compare.build3.md` | `7E01BA63FBE3F8C04CB233D9F4ECE5C1A52216D64F86723415938BC9E883BE58` | 5478 | 67 | 2026-12-07 21:20:13 | `F:\软件开发\TensorLab\docs\review\2026-12-07-exe-accept-printfg\triple-compare.build3.md` |  |
| `exe-ledger.md` | `A67CF72740C41BFF4AA05F37F29573BC87EBD3744E35764A6F1730E55FDA30E9` | 17086 | 107 | 2026-12-07 21:19:14 | `F:\软件开发\TensorLab\docs\testing\exe-ledger.md` |  |

---

落档：numeric-core-lead（构建方 / 本单归属）；本页为**收尾文档动作**，本轮零 cargo、零 runner、零 MATLAB，未重跑 P1–P9，未改判据。

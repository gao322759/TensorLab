# 六项待裁事项 · 一页式裁决单（2026-12-09）

> **来源声明（本单默认模板，已固化）**：凡从 Leader 嘴里来的数字，一律按「**Leader 转述，未经我复核，开工前逐条取原件核对，任一不符先报再动**」处理；本单内凡未取到原件的，一律标「未核」并注明是谁的口头值。
>
> **本单不做**：不推荐、不排序、不选边、不取平均；不改任何断言 / 实现 / 文档原件；不评"综合利弊"。选是用户的，本单只把事实与选项摆平。
>
> **报数口径（本单全文适用）**：`bytes` = 文件字节数（`[System.IO.File]::ReadAllBytes().Length`）；行数一律用**口径B** = `[System.IO.File]::ReadAllLines($p, UTF8NoBOM).Count`，并同时给 `LF(0x0A)` / `CR(0x0D)` 计数；当 `LF` 与口径B 不等时，说明该文件末字节不是 `0x0A`（口径B = LF+1）。跨版本只比 `bytes + sha256`。

---

## 0. 30 秒回答区

| 编号 | 一句话：要你定什么 | 选项（原样保留，未排序） | 不裁阻塞到哪 | 一行字怎么回 |
|---|---|---|---|---|
| ① | freqs 两处断言（`:673` 期望、`:866-869` 阈值）怎么处置 | A 收窄阈值 / B 换用例 / C 结构性判据 | `cargo test -p tl-commands` 两条用例持续红 | `① A`（或 B / C） |
| ② | fmincon 不可行约束的返回点：对齐 MATLAB，还是登记缺口不修 | A 对齐实现 / B 登记缺口 | 同一条 `cargo test` 用例红；L7 优化段收不了口 | `② A`（或 B） |
| ③ | 标量 `ans =` 回显：块式还是行内 | A 改块式 / B 保持红 / C 反向统一行内 | `TL-L5-FORMAT-COMPACT-LOOSE` 收不了口；`tests.rs:13236` 红 | `③ A`（或 B / C） |
| ④ | 要不要恢复 `runmat-runtime` 单元测试能力 | A 联网+永久加 workspace 成员 / B 只靠 exe 行为取证 | L3–L5 那 320 条错误的证据形式定不下来 | `④ A`（或 B） |
| ⑤ | 10 条 FAIL 的**判据（尺子）**改不改 | A 全采纳候选判据 / B 不改 / C 部分改 | `toolbox_compare.mjs` 的 FAIL=10 无法收口 | `⑤ A`（或 B / C） |
| ⑥ | 报数口径要不要写死 | A 写死为正式口径 / B 维持临时规则 / C 改成 bytes 唯一权威 | `TL-FINAL-REGATE` 的报数口径；跨报告行数不可比 | `⑥ A`（或 B / C） |

回一行字的最小形式（占位，本行不预填任何字母）：`① __；② __；③ __；④ __；⑤ __；⑥ __`。**本表不表达任何偏好，选项顺序按任务书给的顺序排列。**

---

## ① freqs 两处断言

### ①.1 要你定什么

`crates\tl-commands\tests\adversarial.rs` 里两处 freqs 断言怎么处置：
- `:673` `close(v[2], 0.89443, 1e-5, "freqs second system")` —— 用例期望值错（`freqs` 第三实参 `numel==1` 时是点数 N，不是频率）；
- `:866-869` `assert!((a-b).abs() > 0.1, "freqs must depend on the system")` —— 阈值 `0.1` 使"实现正确"时判红、"实现错误"时判绿。

### ①.2 已核实的事实

**原件与指纹**

| 项 | 值 |
|---|---|
| `crates\tl-commands\tests\adversarial.rs` | 33,837 B / LF 896 / CR 0 / 口径B 896 / sha256 `0D5BF70F49383C3D3A55D4BC3585A874DBA83F87D8DBC74A9918CC89409CFFD1` |

**断言原文（逐字取源文件）**

- `:671` `close(v[0], 1.0, 1e-9, "freqs DC")`；`:672` `close(v[1], 0.70711, 1e-5, "freqs w=1")`；`:673` `close(v[2], 0.89443, 1e-5, "freqs second system")`
- `:858` `h.run("h=freqs([1],[1 1],1); fprintf('%.5f\n',abs(h));")`、`:862` 同形（`freqs([2],[1 2],1)`）—— **两次独立 `h.run`，各取单值**；`:866-869` `assert!((nums(&a)[0] - nums(&b)[0]).abs() > 0.1, "freqs must depend on the system")`

**实跑与对照（引原件，非本单实跑）**

| 事实 | 值 | 出处（路径 / bytes / sha256） |
|---|---|---|
| TL 实测（`freqs` 三值） | `1.00000 0.70711 0.19612` | `docs\review\2026-12-09-tree-red-triage\raw\adv-C9_V2FINAL.out.bin` / 24 B / LF 1 / `9C44110D6020280E93676CB3DC36243A6ABE125F6E367DCBFDFB533F62C19844` |
| MATLAB R2026a 同值 | `ML_FREQS_COMBINED 1.00000 0.70711 0.19612` | `…\raw\ML_CHECK_v3.out.txt` / 372 B / LF 7 / CR 7 / `9156486EB96977A4FA7A27376FCCD74649CADD32EE07215947B89F1DC8E6ABBA` |
| 反作弊 a 值 | `0.09950` | `…\raw\adv-C10_V2FINAL.out.bin` / 8 B / LF 1 / `E099AAB0FE86D466DD5D5D74B1965AF12B18F4D0026074090E6FB5EC20CD3EAB` |
| 反作弊 b 值 | `0.19612` | `…\raw\adv-C11_V2FINAL.out.bin` / 8 B / LF 1 / `7593108ADC03DF563D3C5414DAED46269F124463AED3AB6A0710BC9F113C97C9` |
| 判红实跑原文 | `panicked at crates\tl-commands\tests\adversarial.rs:866:5: freqs must depend on the system`；同文件含 `test result: FAILED. 0 passed; 1 failed` | `…\raw\ADV_ANTICHEAT_858_869.out.txt` / 457 B / LF 15 / CR 0 / `81A094E9085B25164C60DAC8B238BDB3A937ADBC916207AA689EC3C2E1C18F78` |

**可复算的精确值**

- 正确实现（第三实参=点数 N=1 ⇒ 唯一频点 ω=10）：`a=0.0995037190`、`b=0.1961161351` ⇒ 差 `0.0966124`，**`< 0.1`** ⇒ `:866` 判红。
- 若按"第三实参=频率 ω=1"（错误语义，解析式，非实跑）：`a=|1/(1+1j)|=0.7071068`、`b=|2/(2+1j)|=0.8944272` ⇒ 差 `0.1873204`，**`> 0.1`** ⇒ `:866` 判绿。
- ⇒ 精确表述：**「通过 ⇔ 实现错误」**；判别力绑定在 freqs 的**标量解释**上，不是"是否依赖系统"。
- `:672`/`:673` 的期望 `0.70711` / `0.89443` 正是上面那对"频率语义"的值 ⇒ `:673` 期望值取错（真值 `0.1961161351`）。

**归属与既有性**（引 `docs\review\2026-12-09-tree-red-triage\REPORT.md`，26,761 B / LF 276 / `A7895E6350ACF86CBC75911A435F34F2701AF4EBC7961E8567879C1B05F9F7E1`，§2.4 / §2.5）

- 判定：**用例期望错，实现侧无缺陷证据**（TL 与 MATLAB 逐位一致）。
- `toolbox\signal\freqs.m` 1,382 B / sha `CE975F0084F95D9C9D1D91D1BB650A41D20BEA2FBC37391141C576DFC2F7CEC9` / mtime `2026-12-07 02:52:01`（我实测）；三颗 exe 输出逐字节相同 ⇒ 既有问题，非本批引入。

### ①.3 选项

**A｜收窄阈值**：把 `:867` 的 `0.1` 改到 `0.0966124` 以下。
- 改什么：`adversarial.rs` 一行常量。
- 不改什么：`:673` 期望值（`0.89443`）仍错，若不同时处理，`cargo test` 仍有一条红。
- 影响面：只影响这一条断言的判别力；判别力依旧绑在 freqs 标量语义上 —— 语义再变一次就会再失真一次。

**B｜换用例**：`:673` 期望改真值（`0.89443` → `0.1961161351`），`:866-869` 改成"第三实参给 ≥2 个频点"的调用（如 `[0 1]`）。
- 改什么：用例期望值 + 被测表达式。
- 不改什么：阈值 `0.1`、实现。
- 影响面：反作弊用例不再覆盖"`numel==1` ⇒ 点数 N"这条语义，需要有别的用例兜住它（本单未设计）。

**C｜结构性判据**：不看差值绝对值，改看"两个系统在同一频点上是否给出不同值"（固定 w 向量后比对两个元素）。
- 改什么：断言形式。
- 不改什么：实现、CLI。
- 影响面：需先定义"依赖系统"的可判形式（本单未设计）；新断言形式必须重做双向验证（防橡皮图章），否则等于换了个更松的尺子。

### ①.4 不裁会阻塞什么

- `cargo test -p tl-commands`：用例 `signal_degenerate_and_anti_cheat_cases`（`:673`）与 `anti_cheat_two_inputs_change_outputs`（`:866`）**持续红**。
- `TL-FINAL-REGATE`：全量门禁拿不到"绿"的账（这两条红没有归属，无法写进例外清单）。

### ①.5 仍缺什么

1. 阈值 `0.1` 的**原始设计出处**：翻遍相关报告都没有"为什么是 0.1"的记录（未找到 ≠ 不存在，但本单给不出出处）。
2. 若选 C，需要"依赖系统"的可判定义 —— 未设计。
3. 若选 A，需要你给下限："要多接近 `0.0966124` 才安全"是取舍，不是算术。

---

## ② fmincon 不可行约束（返回点）

### ②.1 要你定什么

`adversarial.rs:87-116` 的 `fmincon_rejects_scalar_and_handles_infeasible_constraints` 里，不可行约束那段的**返回点**：让 TL 对齐 MATLAB 的 `x=(-0.5, 0)`，还是登记成缺口、不修实现。

### ②.2 已核实的事实

**断言原文（源文件逐字）**

- `:94` `fmincon(@(v) v(1)^2,[0;0],[1 0;-1 0],[-1;0],[],[],[],[])`（约束 `x1 ≤ -1` 且 `x1 ≥ 0`，空可行域）
- `:100` `close(v[0], -0.5, 1e-2, "fmincon infeasible x1")`、`:101` `close(v[1], 0.0, 1e-2, …)`、`:102` `assert_eq!(v[2], -2.0, "fmincon infeasible exitflag")`
- panic 落点 `:78` 是 `close()` 辅助函数里的 `assert!`（不是用例本体）

**实跑与对照（引原件，非本单实跑）**

| 事实 | 值 | 出处 |
|---|---|---|
| TL 实测 | `infeas 0.0000 0.0000 -2` | `docs\review\2026-12-09-tree-red-triage\raw\adv-C5_V2FINAL.out.bin` / 24 B / LF 1 / `8CB3AB12784DBCAF902718095EAE8E873EC8D33F4B15F35C41FBFD80E45CE28F` |
| MATLAB R2026a | `ML_FMINCON_INFEAS -0.5000 0.0000 -2` | `…\raw\ML_CHECK_v2.out.txt` / 711 B / LF 20 / CR 20 / `28DBACB99F45ACB78153E0C2C86A12631883883474F57ADEED29268E05CC2176` |

- `exitflag=-2` **两侧一致**；差异只在返回点：MATLAB `(-0.5, 0)`、TL `(0, 0)`（即初值 `x0`，在 `1e-2` 容差下等价于"没动"）。
- 归属：L7 `toolbox\optim_fmincon\fmincon.m`，7,700 B / sha `9DB228F5EDBABBA32B3BC0D1C3C3619CC958277400CCCDD6F66BACBDD9A65185` / mtime `2026-12-07 03:50:33`（我实测，与 `tree-red-triage\REPORT.md` §2.1 记录一致）。
- 判定（引 `tree-red-triage\REPORT.md` §2.1）：**"真实现偏差，不是用例错"**；既有性依据是同报告 §3.1 —— 三颗 exe（12-07 21:11 / BUILD4 / V2FINAL）stdout 逐字节相同。

### ②.3 选项

**A｜对齐实现**：给 `fmincon.m` 补不可行早退的返回点语义，使其给出 `(-0.5, 0)` 这类"最近边界点"而非原样返回 `x0`。
- 改什么：L7 `toolbox\optim_fmincon\fmincon.m` 一个文件。
- 不改什么：用例与容差。
- 影响面：属 L7 实现改动，需 toolbox 侧排期 + optimization 段对拍重跑（**格数本单未统计，未核**）。

**B｜登记缺口不修**：在 `docs\gaps.md` 按三件套（现象 + 最小复现 + 回归测试）记一条，断言按"已知接口差异"处理。
- 改什么：`gaps.md` 追加一条；若要让 CI 绿，还得改断言（属"改尺子"，需你另批）。
- 不改什么：实现。
- 影响面：不修则 `cargo test` 持续红（除非你批改断言）；缺口登记若无判据支撑则无法关闭。

### ②.4 不裁会阻塞什么

- `cargo test -p tl-commands`：用例 `fmincon_rejects_scalar_and_handles_infeasible_constraints` 持续红（panic 原文 `fmincon infeasible x1: expected -0.5 ± 0.01, got 0`）。
- L7（optimization 段）收口；`TL-FINAL-REGATE`。

### ②.5 仍缺什么

1. MATLAB 侧"收敛于不可行点时返回哪一点"是否算**契约** —— 我只取到 R2026a 一次实测 `-0.5`，没取到官方文档定义（那一行是数值，不是规范）。
2. 若选 B，缺口登记里的"回归测试"写什么 —— 没有判据的缺口无法关闭，本单给不出。

---

## ③ 标量 `ans =` 回显形态

### ③.1 要你定什么

标量结果的 `ans =` 回显到底以哪一形态为准：**行内**（`ans = 20`）还是**块式**（`ans =` + 空行 + 值行）。这一条同时决定两处断开言的处置。

### ③.2 已核实的事实

| 项 | 事实 | 出处 / 指纹 |
|---|---|---|
| 锁行内（上游） | `third_party\runmat\runmat-core\src\tests.rs:13236` `assert_eq!(stdout_text(&outcome), "ans = 20\n")` | 引 `docs\review\2026-12-09-format-compact-loose\REPORT.md:243-244`；该报告 25,251 B / LF 345 / CR 0 / `E9E26464D685BC69AA6DAFE54E1E3CCC194DD2652B3E491B6B033946AE3367AC`；被引文件 511,979 B / LF 15,385 / CR 0 / 口径B 15,385 / `EF66964F9EE2B161880B3AFF8A4D7881B3B8FAFC40B1C0496668F9072597172E`（我实测） |
| 锁行内（本项目） | `crates\tl-commands\tests\engine_contract.rs:229` `assert_eq!(lines(…), vec!["ans = 2"])` | 引 `docs\review\2026-12-08-display-ans-block\REPORT.md:183`；该报告 28,568 B / LF 256 / `05207B2EBAFD4793862B638162A5C388788D11C3EEC2D165D1F0FF265A3FEBB2`；`engine_contract.rs` 19,201 B / LF 539 / `EFA8B6E25BE9659042944B335E3EE674128CA34F370F68FFA55183AB00DD93D8`（我实测） |
| 锁块式（上游另一处） | `third_party\runmat\runmat-value\src\display.rs:412` 逐字断言 `"ans =\n     1       2\n     3       4\n"` | 引同上报告 `:112` / `:184`；`display.rs` 18,044 B / LF 542 / `16C06CF68861E3C57FEEA1719277416053B704ABF9527CD86CA8C565A321EC2D`（我实测） |
| 上游自相矛盾 | `display-ans-block\REPORT.md:194` 原话：`tests.rs:13236` 与 `display.rs:412`「一个锁行内、一个锁块式——**上游内部已经自相矛盾**」 | 同上报告 |
| 会因改形态而红的点 | 该报告 `:194`：只有 2 个点（`engine_contract.rs:229`、`runmat-core\src\tests.rs:13236`） | 同上报告 |
| 当前红格归属 | `runmat-core\src\tests.rs:13236` 是 `TL-L5-FORMAT-COMPACT-LOOSE` 引入的**已知红**，处置写"保持红、不改、不 ignore、不迁就实现" | `format-compact-loose\REPORT.md:239-247`、`:344` |

**我发现的一处报告内部口径不一致（如实列出，不替任何人圆）**：`format-compact-loose\REPORT.md:245` 把 `"\nans = 20\n\n"` 标为"**修后实测值**"，但同报告 `:288` 的 §5.2 标题是「修后实测（**待填 —— 构建窗口未放行**）」，`:300` 只给「预期形态（**预测，不代替实测**）」。⇒ 该串**没有 TL 实测支撑**，本单按「推断：预期形态」处理，不称实测值。

### ③.3 选项

**A｜改块式**：把 `runmat-core\src\tests.rs:13236` 的期望改成块式形态。
- 改什么：该断言期望值（属"改尺子"，只有你能批）。
- 不改什么：实现。
- 影响面：`engine_contract.rs:229`（锁行内）会红，而它已被 Leader 点名**不许碰** ⇒ 要么同时解禁 `:229`，要么接受一条新红。

**B｜保持红**：两处断言都不动，把这条红当"我们与旧判据冲突"的物证挂在账上。
- 改什么：什么都不改。
- 不改什么：不改。
- 影响面：`cargo test` 长期带一条红；`TL-FINAL-REGATE` 的绿账必须带这条例外。

**C｜反向统一行内**：认定行内为准，改 `display.rs:412` 的块式断言，并回退 `TL-L5-FORMAT-COMPACT-LOOSE` 的间距轴实现。
- 改什么：`third_party` 一处断言 + 该单已落盘的实现（`runmat-value\src\display.rs` / `runmat-runtime\src\builtins\io\format.rs` / `runmat-runtime\src\console.rs`，该报告 §4.1-4.3）。
- 不改什么：`engine_contract.rs:229`、`tests.rs:13236`。
- 影响面：`TL-L5-FORMAT-COMPACT-LOOSE` 的判据 B（与 MATLAB 同形）整体作废，`format compact` 那批改动全部白做。

### ③.4 不裁会阻塞什么

- `TL-L5-FORMAT-COMPACT-LOOSE` 收不了口：该单 §4.4 判据 B 已把"标量 loose 的 `G` 维"标成「不参与判定」，并在该报告 `:235` 明写"「不参与判定」不等于「通过」也不等于「可接受」……写成「通过」会在收口时变成一条假的绿账"。
- `cargo test` 的 `runmat-core\src\tests.rs:13236` 红格无法定性（回归 / 已知冲突）。
- `TL-FINAL-REGATE`。

### ③.5 仍缺什么

1. 修后 TL 实测（构建窗口未放行，该单 §5.2 待填）。
2. `engine_contract.rs:229` 是否解禁 —— Leader 已说"不许碰"，但那是过程约束，最终处置仍需你定。
3. 若选 C，回退范围要 toolbox/runtime 侧确认（本单不评估实现代价）。

---

## ④ `runmat-runtime` 单元测试能力路

### ④.1 要你定什么

要不要恢复 `runmat-runtime` 的单元测试能力：**联网一次 + 把它永久写进 workspace 成员**，还是接受"该 crate 的 320 条错误只能靠 exe 行为取证"。

### ④.2 已核实的事实

| 项 | 事实 | 出处 / 指纹 |
|---|---|---|
| 错误计数口径 | 行首 `(?m)^error\[(E\d{4})\]` = **320** / `^error` = **325** / `test result:` = **0** | `docs\review\2026-12-08-runtime-test-target-compile-s1a.md:5`；该文件 23,958 B / LF 306 / CR 0 / **口径B 307**（末字节非 `0x0A`） / `F6FA37E81F54670B4D792616D23EDE2BBBF0AD98C77D3F8156720664163337B2` |
| 离线闸门 | `cargo metadata --offline` **失败** ⇒ 硬阻塞，未联网硬拉 | 同上 `:186-206` |
| 非成员拒绝 | `error: package 'runmat-runtime' cannot be tested because it requires dev-dependencies and is not a member of the workspace` | 同上 `:222` |
| 加成员实验 | 根 `Cargo.toml` 4,533 B → 4,574 B（+1 行）；`cargo test -p runmat-runtime optimset -j 1 --offline` **EXIT=101 / 0.51 s / 未进入编译**，err 851 B，关键原文 `error: no matching package named 'blas' found` | 同上 `:246-265` |
| 机理 | `blas` / `lapack` / `openblas-src` 均为 optional 依赖，`Cargo.lock` 中 `blas` 命中 0 次；本地离线索引 `.cache` 下三项目录 `EXISTS=False` | 同上 `:270-272` |
| 回退已验 | 根 `Cargo.toml` 4,533 B / `B195886594E374A04A39A36DB21AFDACECD9845FCA527883237D135DDC77BE49`；`Cargo.lock` 214,525 B / `B192AD2A49336F91329DFB6999BA7C66DF7C18E2AFB3B029C883B14868EB4348`；目标 manifest 8,804 B / `2E9CCCA9F6003F7CC95649AEBA8A4B96AA7CDF630D3DBBEDF8DED2F8C2431EA5`；`bvpxtend.rs` 14,051 B / `6CD668C1200B9C3A9C7D105A09FB1AE902EDABD5959F8CCFE686B388B167289F`，四项 MATCH=True | 同上 `:291-301` |
| 结构性后果（报告原话） | 该 crate test target 不可编 ⇒ 那 320 条错误「**永远无法靠单元测试证明已修，只能靠 exe 行为取证**」 | 同上 `:286` |
| 结单口径 | 落 (C)「结构性不可编」；`S1b` **未执行**（前提已不成立） | 同上 `:307` |
| 前置单 | `docs\review\2026-12-08-runtime-test-target-compile-s0.md` 9,576 B / LF 87 / 口径B 87 / `43363187F73D6D7B395FBC7B7EDC194AC2B6C1E646A423E60390BF85547C9F34`（本单未从中取数，只作存在性登记） |

### ④.3 选项

**A｜联网一次 + 永久加 workspace 成员**
- 改什么：根 `Cargo.toml` 加 1 行（4,533 → 4,574 B 已实测）；需要一次 `cargo fetch` 让 `blas` / `lapack` / `openblas-src` 进索引。原则上会让 320 条错误进入"可被单测覆盖"的状态。
- 不改什么：不改 `runmat-runtime` 源码。
- 影响面：`Cargo.lock` 可能新增条目 —— **加成员方案的 lock 变动本单未实测，未核**（该报告 `:240` 讨论的"第二份 lock / 版本漂移"是另一方案 (B：独立 workspace) 的风险，不是本选项）。

**B｜只靠 exe 行为取证**
- 改什么：什么都不改（改动已按 Leader 裁决全额回退）。
- 不改什么：不改。
- 影响面：320 条错误永远只有黑盒证据；`S1b` 永不执行；`TL-FINAL-REGATE` 里"cargo test"作为全树门禁，对这一个 crate 只能标"未覆盖"。

### ④.4 不裁会阻塞什么

- L3–L5（runtime 侧）未来任何"这 320 条已修"的说法都缺证据形式 —— 该报告 `:286` 已把这条写成结构性代价。
- `S1b`（加 `runmat-accelerate` dev-dep）永久停在未执行状态。
- `TL-FINAL-REGATE` 的"测试"门口径（全树 / 排除该 crate）。

### ④.5 仍缺什么

1. **谁批联网**：报告只记录"已被 Leader 明确否掉"，没记录那是"当次否"还是"永久否"。
2. 若选 A，lock 变动后的"同树"证据纪律怎么定 —— 该报告把它列为决策项，未给方案。

---

## ⑤ 10 条 FAIL 的判据（尺子）改不改

### ⑤.1 要你定什么

对拍侧 10 条 FAIL 的**判据**要不要换成候选判据（zp2ss 改比 6 点传递函数、glmfit 比 `eta+dev`、lsqlin 比 `resnorm`、fmincon 比 `fval`），还是维持现在的逐元素比 `A2/C2`、比 `x`。

### ⑤.2 已核实的事实

| 项 | 事实 | 出处 / 指纹 |
|---|---|---|
| 现状分桶 | `KNOWN` 40 条（全部命中内核限制 `K21`） / `KNOWN-CASE` 4 条（4/4 在白名单） / `FAIL` 10 条，且 10 条与白名单**交集 = 0** | `docs\review\2026-12-08-rerun-10fail-mutation\REPORT.md:159-165`；该报告 31,583 B / LF 357 / CR 0 / 口径B 357 / `EAF3CD958F6BF0D4011164F4519937F47310706FBE74E0AE1807514B287FCDF9` |
| 白名单容量 | `KNOWN_CASE_WHITELIST`（`:250-254`）硬编码，**容量恰 4 条** | 同上 `:152` |
| FAIL 分布 | `zp2ss` 4 / `glmfit` 4 / `fmincon` 1 / `lsqlin` 1 | `docs\review\2026-12-08-rerun-10fail-triage\REPORT.md:325`；该报告 28,538 B / LF 345 / `6FEE106F99D89BC09F1FFBC5C87722A48814FD37A41C2FF5BCF9D15A476892B6` |
| 分诊侧定性 | 「用例/口径缺陷：10 条」（其中 4 条 zp2ss 附"输出形态与 MATLAB 不同"兼容性议题、1 条 lsqlin 附"多解取点策略"、1 条 fmincon 附"TL 精度反而优于 MATLAB"） | 同上 `:265` |
| 候选判据原理 | zp2ss：3 阶严格真分式只有 6 个自由度，6 个互异非极点实点取值相等 ⇒ 有理函数恒等（Vandermonde 非奇异） | mutation `:45` |
| 双向验证-应 PASS | 合法 realization：矩阵逐元素差 `0.5～120`，6 点 `H` 差 `≤1.97e-13` ⇒ 判 PASS | 同上 `:89` / `:277` |
| 双向验证-应 FAIL | 注入真偏差必须 FAIL，抓得住 **≥1e-7** 相对偏差 | 同上 `:293` |
| 预登记失败（已披露） | 原要求"每档都 FAIL"，实测有 **31 档**没 FAIL | 同上 `:109` / `:114` |
| 薄弱点 A | `lsqlin` resnorm 在 tol=1e-8 下对"`x1+x2=3.5001`（偏 1e-4）"放行（abs 6.0e-8 / rel 3.4e-9）；要偏到 1e-3 才 FAIL（rel 3.4e-7） | 同上 `:349-350` |
| 薄弱点 B | `glmfit` 完全分离用例（G2/G5）只比 `dev`；两份 `b` 相差 `1.838e-1` / `1.061e-1`（相对 18% / 11%）仍 PASS | 同上 `:352-353` |
| 第三处未覆盖 | `kernelLimit()` 靠**错误文本匹配**定 KNOWN；"抛 K21 同形文本但算错"的对抗实验**未做**（需改用例，越权） | 同上 `:355` |
| 逃生通道结论 | `KNOWN` / `KNOWN-CASE` 不能吸收本单这 10 格：10 个 case id 都不在白名单内，且 TL 侧是**算出错值**而非报错 | 同上 `:163-165` |
| 尺子宿主文件 | `tests\toolbox_compare.mjs` 52,060 B / LF 969 / CR 0 / 口径B 969 / `4CCCD0EAB7C4B4F4D7B8C79F1CE84908C1CCF2F3A1E725AB68B93B015D8B8F35`（我实测） | — |

**边界声明**：本项讨论的是**对拍侧**（`toolbox_compare.mjs`，10 条 FAIL，归 toolbox-lead）；与 ①② 的 `cargo test` 红是两批东西，不要混账。

### ⑤.3 选项

**A｜全采纳候选判据**
- 改什么：`tests\toolbox_compare.mjs` + 对应用例期望（具体行本单未列，属实现细目）。
- 不改什么：不改 `toolbox\**` 实现。
- 影响面：报告 `:293` 的结论是"改判据能让 FAIL 10→0"；代价是必须同时接受薄弱点 A（1e-4 漂移放行）、薄弱点 B（分离用例 `b` 无牙），并补第三处对抗实验。

**B｜不改判据**
- 改什么：不改。
- 不改什么：不改。
- 影响面：FAIL=10 长期挂在收口账上；"10 条 FAIL 是用例错"这条结论永远停留在候选态（当前只有分诊定性支撑）。

**C｜部分改**
- 改什么：只改双向已验证且无薄弱点的族（zp2ss 6 点、fmincon `fval`），`lsqlin` / `glmfit` 分离用例维持旧判据。
- 不改什么：薄弱点 A/B 涉及的两族不动。
- 影响面：FAIL 不会归零，账上留已知分辨率不足的例外格 —— 属"诚实但不干净"的账。

### ⑤.4 不裁会阻塞什么

- `toolbox_compare.mjs` 的 FAIL 计数（10）无法收口，L7 的 `FAIL=0` 目标无法评估。
- `TL-FINAL-REGATE` 的"对拍"一门。
- 分诊报告 `:340` 列的第 3 条待裁（fmincon 的 `x` 判据要不要排除零梯度分量）与本项同源，会一起悬空。

### ⑤.5 仍缺什么

1. 你要的分辨率下限：1e-4 量级漂移算不算错（报告只给了实测边界，没给标准）。
2. 是否授权补做第三处对抗实验（需改用例，报告已声明越权未做）。
3. 分离用例 `b` 的正确性用什么替代判据 —— 未找到。

---

## ⑥ 报数口径写不写死

### ⑥.1 要你定什么

两条口径要不要**写成正式定义**：口径A 是否必须显式 `-Encoding UTF8`；口径B 是否就定义为 `ReadAllLines`（而不是"`0x0A` 数 + 1"）。

### ⑥.2 已核实的事实

| 项 | 事实 | 出处 / 指纹 |
|---|---|---|
| 口径B 两实现 | ① `[System.IO.File]::ReadAllLines(...).Count`；② "`0x0A` 计数 + 1"。文件以 `0x0A` 结尾时**恒差 1** | `docs\review\2026-12-09-board-artifact-reconcile\FOLLOWUP.md:210-211`；该文件 31,088 B / LF 348 / CR 0 / `AE88E79A39547F081A5C3CECBD634FEBCB78A4F83C77047F0D5EF01FD16C938C` |
| A 类 4 例（全是"声明 = 实测+1"） | `gap-mcp-warning-prefix-register.md` 59/58（5,301 B / LF 58）；`l8-output-exit-matrix\MATRIX.md` 86/85（10,837 B / LF 85）；`l8-double-write-fix\REPORT.md` 306/305（19,689 B / LF 305）；`apps\tl-cli\src\main.rs` 544/543（20,911 B / LF 543）—— 四文件末字节均 `0x0A` | 同上 `:216-221` |
| 口径A 现场复现（Δ350） | `2026-12-08-pit47-48\REPORT.md` 口径A 224/233 vs 口径B 579/623；报告 `:27` 自注"属坑 38 现场复现" | 同上 `:258`；该报告 8,414 B / LF 92 / CR 0 / `37A4D729A7BEAF30349D37EA1787455201388F30D4861436A26C13D8835BB4AC`（我实测） |
| 口径A 现场复现（Δ9） | `2026-12-08-run-path-stale-slot\REPORT.md:149` 口径A 少 9 行 | 同上 `:259`；该报告 15,384 B / LF 233 / CR 0 / `A256B8CDABBE2CE4F058A5063CD3BB6D0E4D964C266DE69009B985EC9C2763D4`（我实测） |
| 全库扫描 | `docs\` 下 84 个 `.md`、命中 23 处，**真正声明 A≠B 的只有 2 处**（上两行），只列不改 | `FOLLOWUP.md:242-243`；机读结果 `.tmp\reconcile\caliberA_scan.tsv` 6,482 B / LF 24 / `8F19254C73243DF79657A08284213C3AE4462D532F7D0C0DE6C48246EE1B5EE8`（我实测） |
| CRLF 反例 | `docs\gaps.md` 122,564 B / LF 350 / **CR 350** / 口径B 350 —— 三数相等，CRLF 下被吞的是 `0x0D`，行数不变 | 我实测（sha `97C99ED0DA851BFD1C2BF8ADA8E3E1F9246DEEC8BB6C10789F4AB931C1D300B8`） |
| 现规则性质 | 现有 4 条是 **Leader 01:55 给的临时规则**，不是用户口径（原文"口径本身不裁"） | `FOLLOWUP.md:223` |

**临时规则原文（4 条，`FOLLOWUP.md:223-228`）**：1) 报行数必须写 `ReadAllLines=N`；2) 末字节 `0x0A` 时并列注明"按 `0x0A`+1 记账为 `N+1`"；3) 自称"口径A"必须显式 `-Encoding UTF8`；4) 历史数字不追溯改，只加标注。

### ⑥.3 选项

**A｜写死为正式口径**：口径A 必带 `-Encoding UTF8`；口径B = `ReadAllLines`（"`0x0A`+1"只在注释里作为等价说明）。
- 改什么：在 `docs\kernel-notes.md`（102,966 B / LF 739 / CR 0 / `73D4631F732371BB7CD1BF067B3E8724A1A240796C200B2A632A55595DCA2355`，我实测）或 `docs\development.md` 落一条正式定义，后续所有报数按其执行。
- 不改什么：不改历史数字（第 4 条继续有效）。
- 影响面：跨报告行数从此可比；代价是 A 类那 4 例的历史声明永远以 `N+1` 面值存在，读时必须知道它用了另一实现。

**B｜维持临时规则**
- 改什么：不改。
- 不改什么：不改。
- 影响面：下一份报告 / 下一个成员仍可能用另一实现，A 类偏差会再出现（本轮已 4 例 + Δ350 + Δ9 现场）。

**C｜改成 bytes 唯一权威**：行数降为辅助指标，报数一律以 `bytes + sha256` 为准，行数必须同时给 `LF` 数。
- 改什么：定义本身（这是你的原始定义，改它必须你点头）。
- 不改什么：不改历史。
- 影响面：两实现的分歧从根上消失；代价是所有验收清单要改成以 bytes 为主，"行数"不再是验收指标。

### ⑥.4 不裁会阻塞什么

- `TL-FINAL-REGATE` 的报数口径（该单要报 **3,223 例 / 458 函数** —— **Leader 口头值，本单未核**）。
- 20+ 份历史报告的行数可比性；`TL-BOARD-ARTIFACT-RECONCILE` 那类对账每次都要重新裁决 A 类。
- 未来任何"行数不变"型结论（如"仅字节变化、行数不变"）的可信度。

### ⑥.5 仍缺什么

1. 你本人对口径B 的**原始措辞** —— 我手上只有 Leader 转述的"两种实现"说法，没有你的原话。
2. 历史数字是否要被动追溯标注（现规则只加标注，谁加、加在哪些文件，未定）。

---

## §7 本单引用的全部原件清单（路径 / bytes / sha256）

> 口径：bytes = 文件字节数；行数给 `LF(0x0A)` / `CR(0x0D)` / 口径B(`ReadAllLines`)。`LF≠口径B` 者已注明。

| # | 路径（相对项目根 `F:\软件开发\TensorLab`） | bytes | LF | CR | 口径B | sha256 |
|---|---|---|---|---|---|---|
| 1 | `crates\tl-commands\tests\adversarial.rs` | 33,837 | 896 | 0 | 896 | `0D5BF70F49383C3D3A55D4BC3585A874DBA83F87D8DBC74A9918CC89409CFFD1` |
| 2 | `crates\tl-commands\tests\engine_contract.rs` | 19,201 | 539 | 0 | 539 | `EFA8B6E25BE9659042944B335E3EE674128CA34F370F68FFA55183AB00DD93D8` |
| 3 | `third_party\runmat\runmat-core\src\tests.rs` | 511,979 | 15,385 | 0 | 15,385 | `EF66964F9EE2B161880B3AFF8A4D7881B3B8FAFC40B1C0496668F9072597172E` |
| 4 | `third_party\runmat\runmat-value\src\display.rs` | 18,044 | 542 | 0 | 542 | `16C06CF68861E3C57FEEA1719277416053B704ABF9527CD86CA8C565A321EC2D` |
| 5 | `tests\toolbox_compare.mjs` | 52,060 | 969 | 0 | 969 | `4CCCD0EAB7C4B4F4D7B8C79F1CE84908C1CCF2F3A1E725AB68B93B015D8B8F35` |
| 6 | `toolbox\optim_fmincon\fmincon.m` | 7,700 | — | — | — | `9DB228F5EDBABBA32B3BC0D1C3C3619CC958277400CCCDD6F66BACBDD9A65185` |
| 7 | `toolbox\signal\freqs.m` | 1,382 | — | — | — | `CE975F0084F95D9C9D1D91D1BB650A41D20BEA2FBC37391141C576DFC2F7CEC9` |
| 8 | `docs\review\2026-12-09-tree-red-triage\REPORT.md` | 26,761 | 276 | 0 | 276 | `A7895E6350ACF86CBC75911A435F34F2701AF4EBC7961E8567879C1B05F9F7E1` |
| 9 | `…\2026-12-09-tree-red-triage\raw\adv-C5_V2FINAL.out.bin` | 24 | 1 | 0 | 1 | `8CB3AB12784DBCAF902718095EAE8E873EC8D33F4B15F35C41FBFD80E45CE28F` |
| 10 | `…\2026-12-09-tree-red-triage\raw\adv-C9_V2FINAL.out.bin` | 24 | 1 | 0 | 1 | `9C44110D6020280E93676CB3DC36243A6ABE125F6E367DCBFDFB533F62C19844` |
| 11 | `…\2026-12-09-tree-red-triage\raw\adv-C10_V2FINAL.out.bin` | 8 | 1 | 0 | 1 | `E099AAB0FE86D466DD5D5D74B1965AF12B18F4D0026074090E6FB5EC20CD3EAB` |
| 12 | `…\2026-12-09-tree-red-triage\raw\adv-C11_V2FINAL.out.bin` | 8 | 1 | 0 | 1 | `7593108ADC03DF563D3C5414DAED46269F124463AED3AB6A0710BC9F113C97C9` |
| 13 | `…\2026-12-09-tree-red-triage\raw\ADV_ANTICHEAT_858_869.out.txt` | 457 | 15 | 0 | 15 | `81A094E9085B25164C60DAC8B238BDB3A937ADBC916207AA689EC3C2E1C18F78` |
| 14 | `…\2026-12-09-tree-red-triage\raw\ML_CHECK_v2.out.txt` | 711 | 20 | 20 | 20 | `28DBACB99F45ACB78153E0C2C86A12631883883474F57ADEED29268E05CC2176` |
| 15 | `…\2026-12-09-tree-red-triage\raw\ML_CHECK_v3.out.txt` | 372 | 7 | 7 | 7 | `9156486EB96977A4FA7A27376FCCD74649CADD32EE07215947B89F1DC8E6ABBA` |
| 16 | `docs\review\2026-12-09-format-compact-loose\REPORT.md` | 25,251 | 345 | 0 | 345 | `E9E26464D685BC69AA6DAFE54E1E3CCC194DD2652B3E491B6B033946AE3367AC` |
| 17 | `docs\review\2026-12-08-display-ans-block\REPORT.md` | 28,568 | 256 | 0 | 256 | `05207B2EBAFD4793862B638162A5C388788D11C3EEC2D165D1F0FF265A3FEBB2` |
| 18 | `docs\review\2026-12-08-runtime-test-target-compile-s1a.md` | 23,958 | 306 | 0 | **307** | `F6FA37E81F54670B4D792616D23EDE2BBBF0AD98C77D3F8156720664163337B2` |
| 19 | `docs\review\2026-12-08-runtime-test-target-compile-s0.md` | 9,576 | 87 | 0 | 87 | `43363187F73D6D7B395FBC7B7EDC194AC2B6C1E646A423E60390BF85547C9F34` |
| 20 | `docs\review\2026-12-08-rerun-10fail-mutation\REPORT.md` | 31,583 | 357 | 0 | 357 | `EAF3CD958F6BF0D4011164F4519937F47310706FBE74E0AE1807514B287FCDF9` |
| 21 | `docs\review\2026-12-08-rerun-10fail-triage\REPORT.md` | 28,538 | 345 | 0 | 345 | `6FEE106F99D89BC09F1FFBC5C87722A48814FD37A41C2FF5BCF9D15A476892B6` |
| 22 | `docs\review\2026-12-09-board-artifact-reconcile\FOLLOWUP.md` | 31,088 | 348 | 0 | 348 | `AE88E79A39547F081A5C3CECBD634FEBCB78A4F83C77047F0D5EF01FD16C938C` |
| 23 | `docs\review\2026-12-08-pit47-48\REPORT.md` | 8,414 | 92 | 0 | 92 | `37A4D729A7BEAF30349D37EA1787455201388F30D4861436A26C13D8835BB4AC` |
| 24 | `docs\review\2026-12-08-run-path-stale-slot\REPORT.md` | 15,384 | 233 | 0 | 233 | `A256B8CDABBE2CE4F058A5063CD3BB6D0E4D964C266DE69009B985EC9C2763D4` |
| 25 | `docs\gaps.md` | 122,564 | 350 | **350** | 350 | `97C99ED0DA851BFD1C2BF8ADA8E3E1F9246DEEC8BB6C10789F4AB931C1D300B8` |
| 26 | `docs\kernel-notes.md` | 102,966 | 739 | 0 | 739 | `73D4631F732371BB7CD1BF067B3E8724A1A240796C200B2A632A55595DCA2355` |
| 27 | `.tmp\reconcile\caliberA_scan.tsv` | 6,482 | 24 | 0 | 24 | `8F19254C73243DF79657A08284213C3AE4462D532F7D0C0DE6C48246EE1B5EE8` |

（`.m` 两个文件只报 bytes + sha256，不报行数：它们的行数未参与本单任何判断，不报可避免口径噪声。）

---

## §8 自曝（过程瑕疵独立成节，不美化）

1. **`docs\review\2026-12-09-wrong-baseline-sweep\REPORT.md` 现盘与我记忆不一致**：我记忆里该单结单时是 22,394 B，现盘实测 **27,583 B / LF 322 / CR 0 / 口径B 322 / `4F2F5FD1882A3634194391B73AA95F1331C87C92403124996B07839D4DF66C7B`** —— 说明该文件在我结单后被他人追加过。本单**按现盘取值**，`22,394` 只作历史记忆保留、不作本单事实。这条我本可以不说（本单没引用该文件），但它是我唯一发现的"记忆与现盘不符"项，按纪律必须摆在明处。
2. **`format-compact-loose\REPORT.md` 内部 §4.5 与 §5.2 口径冲突**（`:245` 称"修后实测值" vs `:288` 称"待填，构建窗口未放行"）。我已在 ③.2 标出并按"推断"处理 —— 这是我核出来的，不是别人转告的。
3. **本单没有实跑任何 cargo / MATLAB**：全部是"取文件指纹 + 引他人原件"。因此表内所有"实跑值"（`infeas 0 0 -2`、`0.09950`、`0.19612` 等）都是**引原件**，不是我这轮跑出来的；我也未用 `target` 产物取指纹（构建窗口纪律）。
4. **我没有复核的两处 Leader 口头值**，已在正文标"未核"：`TL-FINAL-REGATE` 的 `3,223 例 / 458 函数`（⑥.4）、`fmincon` 在对拍集里的格数（②.3 影响面）。
5. 本单**只数事实、不表态**：六项全部只给选项与影响面，没有一处写"建议""更优""倾向"。

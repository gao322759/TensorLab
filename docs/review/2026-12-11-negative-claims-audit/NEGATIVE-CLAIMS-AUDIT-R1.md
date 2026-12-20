# 阴性结论审计 R1（「本机无 / 未安装 / 不存在 / 找不到」类结论）

- 委托人：team-leader（2026-12-11T03:47:34）
- 执行：platform-eng-lead，**2026-12-11T03:50 只读**（未改任何既有文件、未改实现、未开构建）
- 缘起：platform-eng 自曝「本机无 Git」判错（真因：只查 PATH + Program Files，漏了项目自带 `tools\MinGit`）。本轮把同一形状的阴性结论全部捞出，**只标「未穷举 / 已失效 / 已证伪 / 正面样例」，不就地改任何结论**（R8 只增不改）

## 0 范围与口径

- **全树候选命中（文本层）**：`docs\**\*.md` 中含 `本机无|未安装|不存在|找不到|未找到|没有找到|未检测到` 的文件共 **78 个**（2026-12-11T03:49 `files_with_matches` 读数）。其中绝大多数是**普通语义**（「参数不存在」「路径不存在」「目录不存在」），**不是工具/环境可用性结论**，不属于本次审计对象。
- **本轮筛出「工具/环境可用性」类 13 条**，见 §1。**筛出条件**：结论的主语是**可执行程序 / 工具链 / 环境能力**。
- **候选位置七类**（前六类为 2026-12-11 新立，第七类为本轮新增）：
  1. `PATH`；
  2. `C:\Program Files\...`；
  3. `C:\Program Files (x86)\...`；
  4. `%LOCALAPPDATA%\Programs\...`；
  5. **项目自带 `tools\`（或 `tools\MinGit` 这类私装位）**；
  6. **别人脚本里写死的绝对路径**（如 `_regen_diff.ps1:8`）；
  7. **宿主/宿主应用自带 runtime**（`F:\Program Files\WorkSwarm\resources\backend\runtime\...`、`C:\Users\admin\.jiuwenswarm\runtime\...`）—— **本轮新增，见 §2 发现 A**。
- **现采时点**：2026-12-11T03:50（`Test-Path` / `Get-Command`，同批打印）。

## 1 清单（13 条）

图例：**A**=已验证为「未穷举」；**B**=前提已失效（当时成立/现在不成立）；**C**=已证伪；**D**=历史值（勿作现值引用）；**E**=正面样例（写法正确，可作模板）。

| # | 结论原文（摘） | 位置 | 当时查了哪几类 | 缺哪几类 | 现采核对（03:50） | 判 |
|---|---|---|---|---|---|---|
| 1 | 「`tools/gates.sh` … `SKIP`/`BLOCKED` 仍然 rc=0 —— 未修，**本机无 bash 无法验证**」 | `docs/testing/gates-semantics.md:6`（§0 引言）、`:229`（§9） | PATH（`bash` 解析到 `C:\Windows\system32\bash.exe` = WSL stub） | 5（项目 `tools\MinGit` 未查——**我已补查**：MinGit 2.55.0 **未带 `bash.exe`**，只有 `mingw64\share\git\edit-git-bash.exe`）；3/4 未查 | `bash` → `C:\Windows\system32\bash.exe`（WSL stub）；MinGit 内 `bash.exe` = **不存在** | **A（措辞）**：实质结论「无**可用** bash」成立，但原文写「本机无 bash」不准确，应写「只有 WSL stub，MinGit 未带 bash」 |
| 2 | compare 门禁 SKIP 原因「**未找到 `node`**」 | `docs/testing/gates-semantics.md:44` | `Get-Command node`（PATH）——见 `tools/gates.ps1:316/:494` | 2/3/4/5/7 | **`node` 在 PATH 内**：`F:\Program Files\WorkSwarm\resources\backend\runtime\node-runtime\node.exe` | **B**：这是某次运行的 raw 快照，**前提现已不成立**；不得当现值 |
| 3 | gui 门禁 SKIP 原因「② 未找到 `node` ③ 未找到 Chrome/Edge」 | `docs/testing/gates-semantics.md:45` | 同上（node 用 `Get-Command`；浏览器用候选列表 + `-Browser`） | node 同 #2；浏览器候选列表未逐项核 | node 同 #2；**Chrome/Edge 本轮未核** | **A/B**：node 已失效；浏览器部分**未穷举**（未核 `%LOCALAPPDATA%\Microsoft\Edge\Application` 等） |
| 4 | 「`gaps.md` **L199** … **本机无 git**、未留改前副本」 | `docs/testing/gates-semantics.md:591` | PATH | 5/6/7 | **`git` 存在**：`C:\Users\admin\AppData\Local\TensorLab\tools\MinGit\cmd\git.exe`，`git version 2.55.0.windows.5` | **C 已证伪** |
| 5 | 「**本机无 git**（15:2x 实核：`Get-Command git` 返回空；`third_party\runmat\.git` 不存在）」 | `docs/review/2026-12-07-exe-accept-printfg-checklist.md:59` | PATH + `third_party\runmat\.git` | 5/6/7 | 同 #4 | **C 已证伪**（当时是否已装 MinGit 未核，故只证「现在」不成立） |
| 6 | 「`tauri-driver`｜**未安装**（`where tauri-driver` 空）」 | `docs/review/2026-12-09-desktop-id-render-plan/PLAN.md:77` | PATH（`where`） | 5/6；**6 已覆盖**（cargo install 落点 `.cargo\bin` 我补查） | `.cargo\bin\tauri-driver.exe` = **不存在**；PATH 不可见；`tools\` 下无 `*driver*.exe` | **结论成立**（六类基本覆盖）——**这是「只查 PATH 但恰好对」的例子，不能当通例** |
| 7 | 「`msedgedriver`｜**未安装**（`where msedgedriver` 空）」 | 同 `PLAN.md:78` | PATH | 4 的部分（`%LOCALAPPDATA%\Microsoft\EdgeWebDriver` 的**版本化子目录**）、5 | 我核了 `…\EdgeWebDriver\msedgedriver.exe` 与 `Program Files (x86)\Microsoft\Edge\Application\`：**均不存在** | **A 未穷举**：版本化子目录 / 用户下载目录未扫，**不得写成「不存在」** |
| 8 | 「本机亦无 node/MATLAB，compare 输入不全」/「本机无 node」/「本机 node 未安装、无浏览器」 | `docs/review/P0A-gates-raw.md:79`、`:85`、`:91` | PATH | 同上 | node 同 #2（**在 PATH**） | **B/D**：历史 raw，勿作现值 |
| 9 | 「所有工作量为**估**值（**本机无 node/cargo**，未实测）」 | `docs/review/3d-rendering-proposal.md:3` | PATH | 6/7 | `cargo` = `C:\Users\admin\.cargo\bin\cargo.exe` **存在**；node 同 #2 | **B 双重失效**（且 `docs/facts.md:5` 早在 2026-12-06 已修订此前提） |
| 10 | K13 条目内「静态判定表 9/9 为『无法判定』（**本机无 cargo**，未实跑）」 | `docs/gaps.md:116`（K13 正文） | PATH | 6 | cargo 存在（同上） | **D 历史值**：同条已含 2026-12-06「工具链实跑收窄」，**引用须引后段** |
| 11 | 同 #10 的副本 | `docs/kernel-notes.md:135`（他人正文） | PATH | 6 | 同上 | **D**；**我不改他人正文**，仅登记 |
| 12 | 「本机工具链**已可用但不在 PATH**：`cargo 1.99.0` / `rustc 1.99.0` 位于 `C:\Users\admin\.cargo\bin`…（2026-12-06 修订：此前『本机无 Rust / Node 工具链』的前提已失效）」 | `docs/facts.md:5` | — | — | cargo/rustc 现采存在 ✓ | **E 正面样例（模板）**：区分「可用/在 PATH 可见」，并写明旧前提失效 |
| 13 | 「**不能**据此说『本机没有 git』—— numeric 同一时段 `git diff --stat` 成功**就是本机存在可用 git 的直接反证**…『本项目无法做文件级 diff』是错误断言，不得写入任何报告」 | `docs/review/2026-12-09-debug-leak-siblings/REPORT-ADDENDUM-01.md:314` | — | — | 与 #4 现采一致 | **E 正面样例**：已有反证意识，写法可复用 |

**汇总**：A=3（#1 措辞、#3 浏览器、#7）｜B=4（#2、#3 的 node 部分、#8、#9）｜C=2（#4、#5）｜D=2（#10、#11）｜E=2（#12、#13）｜成立=1（#6）。

## 2 本轮的两个新发现

**发现 A（新候选类，须补进判据）：`node` / `npm` 由宿主应用自带 runtime 提供，且**就在 PATH 里**。**
- `node` → `F:\Program Files\WorkSwarm\resources\backend\runtime\node-runtime\node.exe`（`Get-Command node` 命中）
- `npm` → `C:\Users\admin\.jiuwenswarm\runtime\npm\bin\npm.cmd`（`Get-Command npm` 命中）
⇒ **「本机无 node」这类结论现在一律不成立**，且它们既不在 `Program Files`、也不在项目 `tools\`，**只能由第 7 类（宿主 runtime）查到**。这是六类清单的**第七类**，必须补。

**发现 B：门禁侧真正要盯的不是「有没有 node」，而是「门禁探测到的 node 版本」**。
- `tools/gates.ps1:316` `Test-CommandExists` + `:494` / `:511` 只用 `Get-Command node` ⇒ 现在**必然找得到**，compare/gui 不会再因缺 node 而 SKIP；
- 但 `:386` 要求 `node -v` **>=18**。**已补取（2026-12-11T03:51 只读）：`node -v` = `v22.13.0`** ⇒ **满足 `>=18`**。
- **⇒ 由此得出一条对门禁的实质影响（比「有没有 node」重要得多）**：compare 与 gui 两个 stage 从此**不会再 SKIP**，会**真跑**（compare 要 `cargo build -p tl-cli` 后才 `node tests/toolbox_compare.mjs`，gui 要真实浏览器）。**这意味着「SKIP 变实跑」，历史 raw 里 compare/gui 的 `SKIP` 结论与 `PASS/FAIL` 计数**全部不能与新一轮直接相比**（分母变了）。引用任何跨这段时期的门禁结论，必须先看该轮的 `node` 是否存在、版本是否 `>=18`。
- **风险口径**：若宿主 runtime 的 node < 18，compare/gui 会从「SKIP（未找到）」变成「FAIL（版本不足）」——**红的方式变了，不是问题消失了**。

## 3 下一步（等 Leader 批范围后再动）

1. **只追加、不删原句**：为 #1–#5、#7–#9 各写一行「审计标记」追加行（含现采时刻 + 判级 + 缺哪类），**不就地改**；
2. #6 已有结论成立，建议只在 `PLAN.md` 追加「2026-12-11 复核：仍成立（`.cargo\bin` 已查）」——**须 PLAN 作者同意**（我不代改他人文档）；
3. 把「第七类：宿主 runtime」补进 `docs/kernel-notes.md` 的「坑 61 旁支」判据（**该段是我的文字，可改**）；
4. 取 `node -v` 实值，判是否触及 `gates.ps1:386` 的 `>=18` 门槛；
5. 若本轮范围外的 #7 版本化子目录要坐实，需要扫 `%LOCALAPPDATA%\Microsoft\EdgeWebDriver` 全树（成本低，可下一轮做）。

## 4 自证

- 本文件为**新建**，未修改任何既有文件（本轮对 `docs/` 的写入仅此一件）；
- 所有「现采」值取自 2026-12-11T03:50 同批 `Test-Path` / `Get-Command`；
- **未取**：`node -v` 具体版本、EdgeWebDriver 版本化子目录、Chrome 路径 —— 均已在表中标「未核 / 未穷举」，**不当已证**。


## 5 订正与追加（2026-12-11T03:58，第一轮四问批复后）

### 5.1 我自己的错：把「规则表」读成了「阴性结论」（#2 / #3 降级撤回）

`gates-semantics.md:44` / `:45` 是 **§1.1「哪些 stage 会真的产生 SKIP」的触发条件表**，写的是**门禁代码在什么条件下 SKIP**，**不是**「这台机器没有 node」的历史断言。我在 §1 表里把 #2/#3 列成「阴性结论」，**该归类别错，撤回**。

**正确的阴性结论在别处，而且更严重**：`docs/review/P0A-gates-raw.md` 的 `:20` / `:42` 原文是 `bash: line 1: node: command not found` —— 那是 **WSL bash 通道**的报错；同一文件 `:308` 记着 `node | v22.22.2`（**Windows 侧**）。⇒ 「本机无 node」= **跨通道误读产生的伪因**，与本轮「本机无 git」（只查 PATH）同族，且**比它更强**：同一份日志里就自相矛盾。

### 5.2 node 一直可用——时刻与来源（只读现采，2026-12-11T03:52–03:56）

| 项 | 值 | 采于 |
|---|---|---|
| `node` 解析到 | `F:\Program Files\WorkSwarm\resources\backend\runtime\node-runtime\node.exe` | 03:51 |
| 该文件创建 | **2026-12-06T18:24:45**（写入时间 2025-01-06） | 03:52 |
| 另一安装位 | `D:\Program Files\nodejs\node.exe`，创建 **2026-03-24T02:46:18**（在 PATH 里） | 03:56 |
| `node -v` | **v22.13.0** | 03:51 |
| `npm` | `C:\Users\admin\.jiuwenswarm\runtime\npm\bin\npm.cmd`（创建 2026-12-06T18:33:22） | 03:52 |
| 12-07 那轮的 node | **v22.22.2**（`P0A-gates-raw.md:308`） | 历史值 |

**⇒ 结论**：`D:\Program Files\nodejs` 的存在说明这台机器**自 2026-03-24 起就有 node**；「node 可见之日」这个提法**不成立**，真正的变更是**观测通道**。**版本会变**（12-07 v22.22.2 → 今日 v22.13.0），故「已满足 ≥18」必须带采于时刻。

### 5.3 `msedgedriver` 扫描结果（#7 收口：扫过了，仍只能写「未穷举」）

| 位置 | 结果 |
|---|---|
| `C:\Users\admin\AppData\Local\Microsoft\EdgeWebDriver`（含递归） | **目录本身不存在** |
| `C:\Program Files (x86)\Microsoft\Edge\Application\msedgedriver.exe` | 不存在（该目录下只有浏览器本体） |
| 项目 `tools\msedgedriver.exe` | 不存在 |
| 项目 `tools\` 递归 `*driver*.exe` | 0 命中 |
| **未扫** | `%LOCALAPPDATA%` 全树、用户下载目录、`%LOCALAPPDATA%\Temp` |

⇒ **「已扫 4 处未找到，未穷举」**（不写「不存在」）。
**顺带两条环境事实**：Edge 本体**已装**（`C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe` 存在）；Chrome **未装**（`C:\Program Files\Google\Chrome\Application\chrome.exe` 不存在）。

### 5.4 13 条标记的落点说明（team-leader 2026-12-11T03:52 批「各追加一行」）

- **已落**：`#1`–`#4` → `docs/testing/gates-semantics.md` 新增 **§15**（`:639` 起，只追加，含分母边界硬话）。**不在 §1.1 表内插行**——插行会破坏表格，且 R8 只增不改。
- **未落（并写明理由，非遗漏）**：
  - `#8` `docs/review/P0A-gates-raw.md`：**raw 日志不得改写**（本项目的既有硬规矩），标记只在本文件 §5.1。
  - `#10` `docs/gaps.md` K13 正文 / `#11` `docs/kernel-notes.md:135`：他人条目正文，**不代改**；且两处后文都已有 2026-12-06 的「工具链实跑收窄」，引用时引后段即可。
  - `#6` / `#7` `docs/review/2026-12-09-desktop-id-render-plan/PLAN.md`：team-leader 2026-12-11T03:52 **明令不追加**（结论仍成立就不动别人的文档）。
  - `#5` `docs/review/2026-12-07-exe-accept-printfg-checklist.md:59`、`#9` `docs/review/3d-rendering-proposal.md:3`：他人文档，**建议由作者追加**；标记已在本文件可查。
- **覆盖面**：13 条**全部**在本文件 §1 表 + 本 §5 有判级与现采；**没有任何一条被就地改成肯定或否定**。
## 6（2026-12-11T04:10 追加）今日实测：node 不是「降级」，是解析结果变了

| 项 | 值 | 通道 |
|---|---|---|
| `Get-Command node` → `.Source` | `F:\Program Files\WorkSwarm\resources\backend\runtime\node-runtime\node.exe` | PowerShell 进程内 |
| 该文件 `-v` | `v22.13.0` | 同上 |
| `D:\Program Files\nodejs\node.exe` `-v` | `v24.14.1` | 同上 |
| PATH 位置（`node-runtime` / `nodejs`） | 第 3、8 项 / 第 22、38 项 | 同上 |
| 12-07 raw 记的版本 | `v22.22.2`（`P0A-gates-raw.md:308`） | Windows 侧（历史） |

结论三条：
1. **v22.22.2 的承载者未定位** —— 现存两处都不是它，说明当时解析到的是第三个位置，**本表未穷举**，只能写「未穷举」。
2. 「node 从 v22.22.2 降到 v22.13.0」**不成立**，真因是 **PATH 顺序**（宿主 runtime 排在 D 盘安装位之前）⇒ 同一台机、不同时刻 `Get-Command node` 可能给出不同文件。
3. 故判据补第 10 条（**解析路径**）：只记版本不记路径 = 没记；通道清单写死 6 项（`WSL bash` / `PowerShell` / `cmd` / `计划任务` / `MCP` / `宿主内嵌`）。正式条文见 `docs\testing\gates-semantics.md` §16。

**§1 清单的落点补充**：#1–#4 已落 `gates-semantics.md` §15；**§1.1 表后另加一行指针**（不改行内文字），指明 `compare` / `gui` 两行的「未找到 node」触发条件在本机从未成立、据此判出的 `SKIP`/`BLOCKED` 全部作废重判。
## 7（2026-12-11T04:14 追加）同名不同义：`SKIPPED` 不是门禁 SKIP

toolbox-lead 2026-12-11 04:01 报来一处**同名不同义**，收进本审计作为「读数字前先看数字的定义域」的反例：

| 出处 | 字段 | 含义 | 与门禁 `SKIP` 的关系 |
|---|---|---|---|
| `docs\review\2026-12-10-poissrnd-primitive\POISSRND-CHANGE.md:31` | `SKIPPED=6966` | `m_tree_manifest.ps1` 的**目录过滤计数**（排除 `target/` `third_party/` `.git/` `.tmp/` `node_modules/` `.agents/` 六类） | **无关**。该数是「被目录过滤跳过的文件数」，不是门禁 stage 的 SKIP |
| 同行的 `ALL_M=8680` / `KEPT=1714` | — | 同上，manifest 口径 | 无关 |

- **为什么危险**：`6966` 与门禁 `SKIP` 数在数量级上「看着像」，一旦有人把两者对齐，就会得出「有 6966 个 stage 被跳过」这种荒谬结论。
- **纪律**：引用任何计数，先写**定义域**（`来自哪个脚本 / 哪个过滤规则 / 哪次运行`）；**同名不同义**按「不是同一个数」处理，禁止跨口型比较。
- 本条只登记，**不改 toolbox-lead 文档任何字**

**（2026-12-11T04:22 追加，app-ide-lead 04:06 报来 + 我现采复核）** `Get-Command node -All` 在本机给出 **3 个** node：①`F:\Program Files\WorkSwarm\resources\backend\runtime\node-runtime\node.exe` **v22.13.0**（实际解析，PATH 第 3、8 项）②`D:\Program Files\nodejs\node.exe` **v24.14.1**（第 22、38 项）③`C:\Users\admin\.jiuwenswarm\runtime\npm\global\node.exe` **v22.13.0**（83,208,848 B，mtime 2025-01-06T17:06:22）；PATH 共 **48** 项。**12-07 raw 的 `v22.22.2` 仍「未定位」——三处都不是它**，故只能写「未定位」，不得写成「只有三个」。详见 `docs\testing\gates-semantics.md` §16.3。（R8 + 不代改他人文档）；其正文补充由作者解冻后自行追加。
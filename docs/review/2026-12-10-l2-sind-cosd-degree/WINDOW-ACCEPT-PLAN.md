# 窗口内验收清单（C 落地 + 撤 shim）—— 按 team-leader 20:07 / 20:20 两次裁决整理

窗口未放，本文件只是**照单执行用的清单**，不是结果。所有条目都写「要交什么证据 + 什么情况我不许报过」。

## 0. 铁律（先写，防自己走偏）

- 窗口内**不 `Move-Item`**，等 team-leader 一句话。
- 改源码一律「临时文件 + 自检 + `Move-Item -Force` 原子替换」，**禁 `File::Copy` 直接覆盖**，禁 `git checkout/restore/stash`。
- 构建期间**不对 target 产物取指纹**。
- 不改既有用例 / 期望值 / 容差 / 判据；不挪点、不放宽 tol。
- **只报「84/84 全绿」不受理**（team-leader 20:20 原话：那是判据⑥，绿的含义比看起来窄）。

## 1. 第一步：改三 `.rs` → 构建 → 84 格（这一步单独记功）

| 项 | 要交的证据 | 不许报过的情形 |
|---|---|---|
| 三 `.rs` 落盘 | 落盘前后各一份 `trigonometry` 目录逐文件清单（`git-status-pre-moveitem.txt` 已存改前）；改后 22 个不变、3 个变，**逐行给差** | 只说「改好了」，不给 22 个未变文件的逐行核对 |
| 语法门 | **双证**：正证 `.new` 解析 `exit=0`；负证故意坏样本 `exit=1` 且报 `expected expression, found ;` | 只交正证（单证等于没门） |
| 构建 | 构建命令原文 + 退出码 + 产物路径/mtime；**不取产物 sha** | 报「编译通过」当证据 |
| 84 格 | 新 exe 跑**同一份** `fx\deg_grid.m`（42 点）+ **`accept-1e16\deg_1e16.m`**（`p43`，20:44 预检订正：本节初版误写成 `fx\deg_1e16.m`，该路径**不存在**，见 §5），落盘 raw；与 `raw\ml-deg_grid.stdout.bin` 比，**rel 优先口径**（与已交付 `compare-tl-vs-ml.md` 同一把尺） | 只报总数不报逐格；或用 abs-or-rel 口径顶替 rel 口径 |
| **改前/改后对照** | 同样 42 点，**改前 = `raw\tl-base-deg_grid.stdout.bin`（FAIL 29）** vs **改后（应 0）**；`p36`/`p37`/`p41` 三格**逐格列改前值/改后值/真值/判定**，至少一格 `FAIL → OK` | 只给改后一列（那是判据⑥，不能证明内核走上了新代码） |
| 既有单测 | `cosd_exact_values_*` / `sind_*` 全过，**期望值一个不改**；给出测试名与通过数 | 改了期望值让它过 |

## 2. 第二步：撤三 `.m` → 整树判等 → 48 格

| 项 | 要交的证据 | 不许报过的情形 |
|---|---|---|
| 撤改内容 | `secd.m` → `1 ./ cosd(x)`；`cscd.m` → `1 ./ sind(x)`；`cotd.m` → `cosd(x) ./ sind(x)`；**同时删掉文件头「临时绕行·非根治」那几句注释** | 只删代码不删注释（留下与事实相反的注释比没有更坏） |
| 整树判等 | 用**同一份** `M-BASELINE-20261210.txt`（1,708 个 `.m`），跑 `scripts\m_tree_diff.ps1 -ExpectChanged <三个 .m>`，输出 `VERDICT=OK`；结论写**唯一 CHANGED 清单 = 那 3 个**、`ADDED=0 / REMOVED=0` | 写「其他没变」这种笼统话；或用另一份基线 |
| 48 格 | `fx\shim_probe.m` 重跑，与 `raw\ml-shim_probe.stdout.bin` 比；目标 **48/48**，且 `cotd(270) = -0` 这一格单独点名 | 只报 48/48 不点名 `-0` 格 |
| 分层门 | `cargo run -p xtask -- layers` 原文 + 违规边数（应 0） | 「应该没影响」 |

## 3. `.rs` 改动面的证明（**git 可用，但窗口内禁跑**）

**订正（20:24）**：本节初版写「git 本机跑不了 / 没有 git 可执行文件」——**错了**。
现采：`C:\Users\admin\AppData\Local\TensorLab\tools\MinGit\cmd\git.exe` 存在（`git version 2.55.0.windows.5`，
43,352 B / `78211C7E…F30F`），只是**不在 PATH**（`where git` 命中 0 行）。runmat 不是独立仓库、也不是 submodule
（`third_party\runmat\.git=False`、`.gitmodules=False`），由主仓库跟踪 ⇒ **路径限定即可，不用进子仓**。
详见 `git-status-pre-moveitem.txt` §0.1。

命令（`--no-optional-locks` 必带，否则 git 回写 `.git\index`，把锚自己踩掉）：

```bat
"%GIT%" -C "F:\软件开发\TensorLab" --no-optional-locks status --porcelain -- third_party/runmat
"%GIT%" -C "F:\软件开发\TensorLab" --no-optional-locks diff --stat -- third_party/runmat
```

**时序约束**：`git status` 遍历整个工作树 = **重 I/O**，窗口内禁跑（窗口内只认 `git-status-pre-moveitem.txt` §2
那 25 个 `.rs` 逐文件 sha，轻）。`git diff --stat` 同属重 I/O，同禁。

- 已采**改前（轻口径）**：`git-status-pre-moveitem.txt`（HEAD `64ac33b3…3131` + 25 个 `.rs` 逐文件 sha + `.git\index` 锚）；
- 落盘后采**改后**同格式清单，逐行给差：**应只有 `sind.rs` / `cosd.rs` / `degree_helpers.rs` 三行变**；
- **边界（现在仍然成立，不许提前删）**：这份清单只覆盖 `trigonometry` 一个目录，**不能**证明 `runmat` 其它目录没被别人碰过。
  **处置（leader 20:23 已定）**：这条缺口**由窗口关闭后的 git 整仓口径一次覆盖**，不必再补 `src` 范围清单。
  **但 git 那两次采集还没跑**，所以在采到并逐行给差之前，上面的边界句照旧成立，一个字不删。
  **不许**把「没证明」写成「没发生」，也不许把「计划覆盖」写成「已覆盖」。

### 3.1 时序裁决：**leader 20:27 裁 A，B/C 否**（B 的理由是循环论证：拿「已知 = ` M tensor.rs`」去证它自己）

**时序写死，①没做完不许进②**：

| 步 | 动作 | 判据 |
|---|---|---|
| ① | **采改前**（窗口交接给我那一刻，我是 owner，重 I/O 允许） | `SNAPSHOT_VERDICT=OK`，否则**停手报 leader，不许 Move-Item** |
| ② | `Move-Item` 三件 `.new` → `.rs` | 只此一步动源码 |
| ③ | 构建 | 退出码 + 产物 mtime（**不取产物 sha**） |
| ④ | **采改后**（同命令 / 同格式 / 同 workdir） | 落盘 `git-snapshot-post.txt` |
| ⑤ | **逐行给差** | `DIFF_VERDICT=OK`：`added=3`（且全部是那 3 个目标 `.rs`）、`removed=0`、`INDEX_IDENTICAL=True` |

**A 的三条硬化（leader 20:27：缺一条这次采集作废）**

1. **改前快照必须是原文不是计数**：`status --porcelain` 完整输出**逐行留**（脚本用 `--8<-- raw begin/end --8<--` 包住原文），配 `rev-parse HEAD` 与**精确到秒**的采集时刻。改后同格式。给差时**逐行**给，不许只给「3 变 22 不变」的汇总。
2. **基线阳性对照**：改前快照里**必须出现且只出现一条 ` M …tensor.rs`**（debug-leak 那个受保护文件）。缺失 ⇒ 基线已被别人动过 ⇒ **停手报 leader，不许 Move-Item**。这是让「整树干净」可证伪的唯一办法。（`??`/` D`/`M `/`MM` 一律判 FAIL——`M `/`MM` 意味着索引也动了。）
3. **index 不变作旁证**：`--no-optional-locks` 保证不写 `.git\index`，所以改前/改后各采一次 `.git\index` 的 bytes+sha256，**必须相同**；不同 ⇒ 有第三方动过索引，报 leader。

**工具**：`scripts\git_snapshot.ps1`（ASCII-only，路径全由 `$PSScriptRoot` 推导，PS 5.1 兼容）

```bat
powershell -ExecutionPolicy Bypass -File scripts\git_snapshot.ps1 -Mode snapshot -Tag pre
powershell -ExecutionPolicy Bypass -File scripts\git_snapshot.ps1 -Mode snapshot -Tag post
powershell -ExecutionPolicy Bypass -File scripts\git_snapshot.ps1 -Mode diff -Pre <pre 文件> -Post <post 文件>
```

退出码 `0=OK / 1=工具失败 / 2=STOP`。除硬化 1/2/3 外，脚本另加一条**自保护**：改前快照会把三个目标 `.rs` 的现采 sha 与记录基线比，不一致即 STOP（防止交接前有人碰过我的三个文件）。

**脚本自证（不跑 git，静默令内可跑）**：

- 语法门**双证**：正证 `PSParser::Tokenize` `PARSE_ERRORS=0`；负证坏样本（把 `'Stop'` 换成 `)`）报 **2 条**解析错（`必须在“=”运算符后面提供一个值表达式` / `表达式或语句中包含意外的标记“)”`）。
- **selftest 13 例 `fails=0` / exit=0**：6 例正控判定（含 `??` / ` D` / 双 tensor 条目 / tensor+无关条目）+ 7 例目标行判定。
  其中 **selftest 当场抓出我两个真缺陷**，已修：①行尾空格导致 `-match` 失配（改为先 `TrimEnd()`）；②`\S*sind\.rs` 会把 `runmat-core/src/sind.rs` 这种同名文件也算成目标（改为锚定 `third_party/runmat/runmat-runtime/src/builtins/math/trigonometry/`）。
  这就是「门不是空过」——负例真的能把门关掉。
- 路径推导自检：`$PSScriptRoot\..\..\..\..` = `F:\软件开发\TensorLab`（`True`），`third_party\runmat` 存在（`True`）。
- **未验证项（如实写）**：`-Mode snapshot` / `-Mode diff` 的 git 路径**一次都没跑过**（`git status` 是重 I/O，窗口内禁跑）。所以「脚本能跑通」这句话现在**不成立**，只能说「脚本语法/判定逻辑已验证，git 采集路径待窗口交接时首次实跑」。首次实跑若报错，按 `1=工具失败` 处理并当场修，不拿它当证据。

## 4. 结果里必须留痕的三件事（team-leader 20:20）

1. 验收格 `cosd(1e16)` 的**逐位比较**结论（`BitConverter::DoubleToInt64Bits` 相等），以及它是**在内核实测**上得出的 —— 离线复算只证明算法，不证明内核。
2. 语法门**双证**（正 exit=0 / 负 exit=1）。
3. 尺子对齐正控：改前基座在同脚本下 **FAIL 29 = sind 16 + cosd 13**，与已交付 `compare-tl-vs-ml.md` 逐行一致 —— 用来证明「改后 0」不是放宽容差换来的。

## 5. 窗口前置预检（20:44 实跑，只读、不碰源码）

目的：窗口一开就干活，不在窗口里才发现「东西不在」。全部为轻量读取，不违反静默令。

| 检查 | 结果 |
|---|---|
| `patch\sind.rs.new` | 18,496 B / LF 465 / `811C2C51…D52F` **MATCH=True** |
| `patch\cosd.rs.new` | 24,011 B / LF 607 / `F51F7DBA…7F3E` **MATCH=True** |
| `patch\degree_helpers.rs.new` | 3,515 B / LF 94 / `D761EBC9…2B75` **MATCH=True** |
| 冻结 exe 锚 | 180,847,104 B / mtime `2026-12-09 08:44:36`（存在，改前对照就靠它） |
| 判据输入 | `grid.tsv` 384 B / `fx\deg_grid.m` 4,874 B / `fx\shim_probe.m` 726 B / `raw\{tl-base,ml}-deg_grid`、`raw\{tl-base,ml}-shim_probe` 四份基座 raw 全在 |
| 整树判等件 | `M-BASELINE-20261210.txt` 261,065 B / `scripts\m_tree_diff.ps1` 2,455 B |
| **`fx\deg_1e16.m`** | **不存在** —— 清单 §1 初版路径写错。真实文件是 **`accept-1e16\deg_1e16.m`**（290 B），已就地订正 |
| `accept-1e16\deg_1e16.m` | 290 B（存在） |

**这条预检的价值就是抓到了一个路径错**：若等窗口开了才发 42+1 格，会卡在「找不到 `fx\deg_1e16.m`」。错因是我在 §1 里凭记忆写了 `fx\` 前缀，而那份探针实际落在 `accept-1e16\` 下。**已订正，原路径不留悬空引用。**

## 3.2 窗口交接规则（team-leader 21:52 裁：**有条件自触发**，不必等 22:10）

**三条同时满足才可 `Move-Item`，缺一条不许动**

| 条件 | 判据 | 实测方式 |
|---|---|---|
| **(a) 进程全空** | `cargo`/`rustc`/`link` **一个都没有**，且**间隔 60 秒的两次采样都为空**（防「刚好在换进程」的假空） | `Get-Process -Name cargo,rustc,link` 两次 |
| **(b) 构建真结束** | `cargo-build-r7.log` 里出现 **`EXIT=`** 行（证明结束，不是我们猜） | 读该文件尾部 |
| **(c) 留痕** | 在 `build-window-r6.log` 追加一行 `WINDOW-TAKEOVER-BY-numeric <时刻> evidence=<a/b/c 三项实测>` | 追加写 |

**日志实测位置（21:55 定位，此前我 glob 错了目录）**
- `cargo-build-r7.log` = `F:\软件开发\TensorLab\.tmp\stage\cargo-build-r7.log`（同目录另有 r6 的 `.log`/`.err.log`/`.out.log`）
- `build-window-r6.log` = `F:\软件开发\TensorLab\.tmp\stage\build-window-r6.log`（2,022 B / mtime 21:30:58）

**硬约束（leader 明令）**：若 `(b)` 读到的是 **`EXIT≠0`**，**不许开跑**，先报 leader ——
那说明这轮构建失败，`Move-Item` 之后面对的是一棵已知坏的树，84 格的失败就分不清是 C 的错还是构建的错。

**Leader 对我的一处纠正（我认）**：我 21:50 说「CPU 满核不能证明推进 ⇒ 我不知道是快好了还是卡住」—— 前半句对，**后半句错**。
CPU 满核确实不能证明推进（死循环也 100%），但**产物 mtime 前进 / 存在性**一直是允许的判据，窗口内被禁的只有**取指纹（sha）**。
所以「不知道」这个状态我自己就能消掉，不该拿去问 leader。**我把判据用错了对象。**

**当前实测（21:55:16，条件未满足）**：(a) `S1_COUNT=3`（`cargo/6996` CPU 1.5、`rustc/332` 1.2、`rustc/17596` 4.0）；
(b) r7 末行为 `Compiling tl-kernel v0.7.0`，**无 `EXIT=`**。⇒ 继续等，不动手。

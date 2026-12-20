# TL-L2-FILENAME-FUNC-VISIBILITY 结题报告（阶段版：v1/v2 已证，v3 待裁）

- 单据：`TL-L2-FILENAME-FUNC-VISIBILITY`（author: numeric-core-lead）
- 覆盖范围：`third_party\runmat\runmat-core\src\session\{run.rs, compile.rs, mod.rs}`
- 本报告为**阶段版**，含 v1 失败留痕、v2 失败留痕，未完成项集中在 §9，不写成结论。
- 行号一律 1-based；bytes = `[IO.File]::ReadAllBytes().Length`；sha256 = 同一次读出的字节算 SHA256（`[Security.Cryptography.SHA256]::ComputeHash`）。

---

## 1. 结论摘要（先给判）

| 版本 | exe | 12 格判定 | 一句话 |
|---|---|---|---|
| 改前基线 | `tensorlab-v2final-C6BAF980-20261208-220605.exe`（180,750,848 B） | — | 偏离 A（声明名全可见）+ 偏离 B（文件名≠首函数名即拒执行） |
| v1 | `tensorlab-filename-6E7C12E0-20261209-061629.exe`（180,772,864 B） | 4 类 **0/4** | 只修了「干净布局 `zb_dup` 直调」，其余未动；`feval` 反而退化 |
| v2 | `tensorlab-filename-v2-BB986306-20261209-084436.exe`（180,847,104 B） | 6 过 / 5 败 / 1 待真值 | 闭合 H1（`feval` → 503）；**过宽与污染一格未动** |
| v3（未落地） | — | — | 需动单元级裁剪，**半径未闭合 + 语义级**，等裁定 |

**根因（未变）**：MATLAB 的 m-file 可调用身份是**文件名**；TL 把**声明名**当身份，且把兄弟文件声明并进调用者编译单元。

---

## 2. 判据与真值来源

- 判据：`TL-L2-FILENAME-FUNC-VISIBILITY` 四类（干净入口 / 污染入口 / 声明名不可见 / 正常文件不回归），以 MATLAB R2026a 同值为唯一裁决。
- 真值：`docs\review\2026-12-09-filename-func-visibility\k13-matlab-truth-matrix.md`（双侧实测，MATLAB 侧每样本一次冷启动 `-batch`）。
- 期望值前置：`.tmp\k13\v2b-expectations.md`（2,476 B / LF 33 / `43D56B83C6964CA8EEB7CE035F3BFAC634AC9575BC1541898F12681F58D7B21A`，08:50:57.907）——**先落盘再起跑**。
- 08:46:49 起跑、08:48 才落盘期望的那次运行，按 M8 **作废重跑**（本报告只采信 08:53:15 那次）。

---

## 3. 逐格表（改前 / v1 / v2 / 目标）

| # | 格 | 改前 C6BAF980 | v1 6E7C12E0 | v2 BB986306 | 目标（MATLAB） |
|---|---|---|---|---|---|
| a1 | 干净 `zb_dup(3)` 直调 | `FunctionNameMismatch` | **503** | **503** | 503 ✅ |
| a2 | 干净 `feval('zb_dup',3)` | `FunctionNameMismatch` | **`FunctionNameMismatch`** | **503** | 503 ✅ |
| a3 | 污染 `zb_dup(3)` 直调 | **903** | **903** | **903** | 503 ❌ |
| b1 | 干净 `fnB(3)` | 503 | 503 | **503** | 报错 ❌ |
| b2 | 干净 `fnA(3)` | 503 | 503 | **503** | 报错 ❌ |
| c1 | `zzw(3)` | `FunctionNameMismatch` | **803** | **803** | 803 ✅ |
| c2 | `fnR2(3)` | 803 | 803 | **803** | 报错 ❌ |
| c3 | `fnS2(3)` | 804 | 804 | **804** | 报错 ❌ |
| d1 | `nrm(3)`（V7 不回归） | 4 | 4 | **4** | 4 ✅ |
| d2 | `which('nrm')` / `exist`（V9） | `\\?\…\nrm.m` / 2 | 同 | 同 | 路径 / 2 ✅ |
| d3a | `loc(3)`（V10，新尺子） | 未采集 | 未采集 | **7** | **待真值（不判）** |
| d3b | `fnP(3)` / `fnQ(3)` | 未采集 | 未采集 | **7 / 6** | **待真值（不判）** |

v2 探针实测原文见 `.tmp\k13\fname-before\{clean,polluted,v10}\*_v2b_stdout.txt`；五个探针 `EXITCODE=0`，耗时 20.2 / 20.2 / 8.1 / 25.3 / 7.1 s（`[VM …]` 见各自 stderr）。

---

## 4. H1 / H2a / H2b 的证实与证伪

- **H1（v1 缺陷：缓存不携带入口信息）——证实并已修**：v1 时「先直调成功、紧接着 `feval` 报 Mismatch」，唯一变量是缓存条目已建；`mod.rs:162 DynamicFunctionCacheEntry` 只有 `source_text / project_revision / registry`。v2 加 `entry_function_name` + `primary_function_names` 后 a2 由 Mismatch → **503**。证据：a2 两版对照。
- **H2a（v1 猜"走 frozen 分支"）——证伪**：该路径实为 loose；v1 的 903 真因是**调用者单元内已并入 `other.m` 的 `zb_dup` 声明**，在单元 registry 里按名直接命中，根本没走到文件入口。证据：v2 加了会话名表门控后 a3 仍 **903**（若真因在会话名表，门控必然改变它）。
- **H2b（判据不能靠名字字符串）——部分成立、但落在错误的层**：v2 把兄弟文件的会话持久化改由 `source_id` 判定（`compile.rs:1205` 预扫、`:1245` `persist_function`、`:1260-1266` 名字表插入），编译通过、行为符合"不再把兄弟声明持久化到会话名表"；但**它管不到单元内可见性**，因此 b1/b2/c2/c3/a3 不变。**结论：正确的层是单元级裁剪（§7 v3 方向）。**

---

## 5. 代码改动台账（逐文件 bytes / LF / sha256）

### 5.1 v2 落地（3 文件 / 9 处）

| 文件 | 改前 | 改后 |
|---|---|---|
| `session\run.rs` | 98,838 B / LF 2325 / `7F09B19F95BC79B3822B46144AD4B7D8DDCF891C6E73115B2098138E50A8E471` | **100,419 B / LF 2351 / `1C25C8AAD7979F18A17196E2B43F947FEEF731D0B87A9B614775658C7E1D64B5`** |
| `session\compile.rs` | 69,633 B / LF 1808 / `5C49A529484889E517F57E1ED128EBC17D8A1AE06F849B325B02BBF1ACF17C04` | **71,532 B / LF 1834 / `27DA42032D11C19D1733CA51D75F7D17E4A3ABD8F35DECDFA884881D15DD074D`** |
| `session\mod.rs` | 9,007 B / LF 239 / `FFA333DABA14B46C12055A763C4DA6D104FDE1AEE01DF815AF59C87E548FFB1B`（v1 未动，上游原文） | **9,494 B / LF 245 / `E5109FAFB4EB35CEC2C309760DFD5229DA196B5F44E5BDBD79F5373EF0F65FAF`** |

- 改前快照：`.tmp\k13\v2-before\{run.rs,compile.rs,mod.rs}.before`（同 sha）。
- 编辑点：`mod.rs` ×1（缓存结构体两字段）；`run.rs` ×4（声明 / hit 恢复 / miss 采集（**合并 companion 之前**）/ 写缓存带字段）+ 解析链替换；`compile.rs` ×4（`primary_source_id` 判据、预扫过滤、`persist_function`、`remap_primary_sources` + 名字表门控）。
- 解析链（`run.rs:296-317`）：`declared_here(name)` → `declared_here(leaf)` → 本文件首声明 → `ok_or_else(FunctionNameMismatch)`。`declared_here` 的 `else { None }` **只做成员判定**，`None` 一路落到报错，**中间无 `unwrap_or_default` / 空 `if let`**。
- `compile.rs` 侧唯一"缺省"：`remap_primary_sources.get(&new_id).copied().is_some_and(|p| p)`；缺键 ⇒ **不插入会话名表（过严方向）**。该分支在本轮 fixture 上**未被走到**（每次 `name_remaps` 的 id 都建过映射）⇒ 按"防御性"记，**不按死分支处理也不当已证**。

### 5.2 与 v1 的关系
`git diff --stat`（对 HEAD）为 **v1+v2 合并值**：3 files changed, 211 insertions(+), 22 deletions(-)。**无法分离 v1/v2，不能用于校验 v2 的 +58 行增量**（LF 增量：run.rs +26、compile.rs +26、mod.rs +6）。
`git` 二进制：`C:\Users\admin\AppData\Local\TensorLab\tools\MinGit\cmd\git.exe`（绝对路径调用，不经 PATH）。

---

## 6. 构建与环境事故（三起同源 + 一起产物污染）

| # | 时刻 | 现象 | 归因 | 处置 |
|---|---|---|---|---|
| 1 | 07:02:56 → 07:07:56 | 我的包装器被杀，`build-v2-times.txt` 只有 START | **我的工具调用 300 s 上限** | 改 WMI `Win32_Process.Create` 脱离启动 |
| 2 | 07:10:05 → 07:49:21 | `EXIT=101`、`LNK1120` **1189 条未解析符号**（全在 `librunmat_runtime-*.rlib` 内，`error[E…]` 0 条） | **两次中途杀进程导致 incremental/CGU 产物新旧混合**（推断） | `cargo clean -p runmat-runtime`（`Removed 3858 files, 20.5GiB total`，收据 `.tmp\k13\build-v2-clean-receipt.md`） |
| 3 | 07:52:30 → 08:44:41 | `EXIT=0`、`Finished dev profile [unoptimized + debuginfo] target(s) in 52m 09s`，两条 `Compiling`（`runmat-runtime`、`runmat-core`）齐 | 从零重建 | 产出 `BB986306` |

**纪律沉淀（本轮三起）**：凡预计 >300 s 的构建 ⇒ ①脱离式启动（父进程与工具调用解耦）；②声明自设上限（无则明写"无"）；③起跑 60 s 内验证**产物增长**，判据按 crate 配置选：`-C incremental` 看 `target\debug\incremental\**\*.pre-lto.bc` 最新 mtime，非 incremental 才看 `deps\*.rcgu.o`（**用错判据会得出"未真起跑"的假结论**，本轮 `06:57:20.467` 的 `.rcgu.o` 就是上一轮遗留）。④**"文件存在"≠"本轮产生"**：只比 mtime 与起跑时刻的先后。

**证据灭失声明（按灭失口径）**
- `target\debug\deps\librunmat_runtime-e185bad2ea192022.rlib`（Leader 07:41:57 采样 1,374,797,222 B / mtime 07:38:45.777）**已随 07:51:57 的 clean 删除，盘上无实物**。
- 07:10 轮的 `EXIT=101` 与 `END=07:49:21.867` 原始记录被 v3 启动器覆盖（`build-v2-run.out` / `build-v2-times.txt`）⇒ 这两个数**只是转述级**；`build-v2-fail-link.log`（863,263 B / `9e63f1b6…369955`）为**原件级**。
- 已改为「每轮启动前先做带轮次后缀的只读快照」：`.tmp\k13\build-v2*.v3-snapshot-0806`、`.tmp\k13\build-v2*.v3-final-20261209-084554`。

---

## 7. v3 方向与半径（未落地，等裁）

- 方向：把隐藏集合从**会话名表**前移到**编译单元**——在 `apply_function_precedence`（`compile.rs:366-423`，唯一调用点 `:959`）的 `keep` 判据里并入 `loose_hidden_names`；并让该集合收录兄弟文件**全部裸声明名**（现在只收"非（首声明 && leaf==stem）"，因此 `other.m` 的 `zb_dup` 仍留在单元内 ⇒ a3 依旧 903）。
- 半径（`.tmp\k13\v3-radius.md`）：会由"能过"变"报错"的 = b1/b2/c2/c3 + V10 `fnP/fnQ`；污染 903→503；**未闭合风险** = 全仓 `.m` 里「用裸名调用兄弟文件声明函数」的调用点尚未扫描。
- 既有测试覆盖：`CompanionSourceDiscovery|apply_function_precedence|loose_hidden_names` 在 runmat 全树仅命中 3 个 src 文件，`tests\` **0 命中**；`runmat-core\tests` 对 `companion|loose|sibling` 仅 3 处且均无关 ⇒ **无自动化兜底**。

---

## 8. R2：`source_id` 归属依赖 `display_name` 键（**双向措辞，必须被探针证伪**）

- 构造：`compile.rs:340-341` `insert`（后者覆盖）→ `:970-983` 转 `source_id`；键 = 顶层声明名 + 类方法名（`:299-328`）。
- **同名冲突下归因错误**：两兄弟同名时键唯一、`get` 返回**幸存者**的 id ⇒ 被判"非 primary"⇒ **过严**（方向由"谁幸存"决定）。
- **真过宽**：名字**不在**表里的条目（兄弟文件函数体内的 **local/nested** 不建键）⇒ `.or(Some(primary))` ⇒ 当 primary 放行。
- 两者**均在四格之外 ⇒ 四格无鉴别力**；「v2 未新增也未关闭该行为」**同样是推断**，须以**改前 `6E7C12E0` 与 v2/v3 最终 exe 双 exe 探针对照**证实（(a) 过宽探针：兄弟文件内 local/nested 是否能从会话顶层按名直调；(b) 过严探针：两兄弟同名时幸存者可调性）。归 `TL-K13-G1-SAMENAME-DIFFBODY`，**未做**。
- 本轮**未改** `:299-328` / `:1062-1065`（范围控制），R2 不闭环。

---

## 9. 未取证 / 未完成（不写成结论）

1. **a3 / b1 / b2 / c2 / c3 未修**（v2 已证），v3 未落地。
2. **d3（V10）真值未取**：`loc(3)`=7、`fnP(3)`=7、`fnQ(3)`=6 是 TL 实测；MATLAB 真值待 compare 窗口关闭后补。期望值 7/报错/报错为**推断**（依据 §2 已实测规则 + 算术）。
3. **R2 双 exe 探针未做**。
4. **全仓 `.m` 裸名跨文件调用扫描未做**（v3 半径缺口）。
5. **V10 之外的"首函数 vs 文件名"样本未扩**（现有 4 个：`zb_dup.m` / `zzw.m` / `nrm.m` / `loc.m`）。
6. `runmat-core` / `tl-kernel` / `tl-interpreter` 的既有测试**本单未跑**（构建窗口紧张），v3 落地前建议补跑。
7. `which` 恒带 `\\?\` 前缀（展示层差异）**只登记不修**。
8. **验收 exe ≠ 最终交付 exe**：P5 / compare 绑定 `BB986306`；v3 若落地，最终 exe 变化后 P5 与 compare 结论必须在新 exe 上重跑（由 runtime / platform 承接）。「不影响 FILENAME 判据」只能标**推断**。

---

## 10. 运行形态与命令原文

- TL 侧：每探针**独立进程**
  `Start-Process -FilePath <exe> -ArgumentList @('run','<probe>.m') -WorkingDirectory <dir> -NoNewWindow -Wait -PassThru -RedirectStandardOutput <probe>_v2b_stdout.txt -RedirectStandardError <probe>_v2b_stderr.txt`；退出码取 `$pr.ExitCode`。
- 环境：`TEMP`=`TMP`=`F:\软件开发\TensorLab\.tmp\tmp`（`C:` 仅 3.2 GB，全程不往 C: 写大文件；`F:` 541 GB）。
- 构建：WMI 脱离启动 `cmd.exe /c .tmp\k13\build_v2_run.bat`；日志 `cmd` 重定向（cargo 原始字节，非 PowerShell `Out-File`，避免 UTF-16）；起止/EXIT 另写 `.tmp\k13\build-v2-times.txt`（UTF-8 带 BOM）。
- 只读校验目录判据（本轮实测过的坑，供他人复现）：
  `Get-ChildItem 'F:\软件开发\TensorLab\target\debug\incremental' -Recurse -Filter '*.pre-lto.bc' | Sort-Object LastWriteTime -Descending | Select-Object -First 3`
  实测三档 mtime：07:15:58.503 / 07:16:00.910 / **07:16:04.112**（2,661,996 B）。

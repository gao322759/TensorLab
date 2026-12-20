# `TL-FULL-FROZEN-RERUN` 复跑执行剧本（build3 落地后可直接执行，零 deliberation）

> **性质声明（先读这三行，不读就别用本文件）**：
> 1. 本文件是**剧本**，**不是结果**。截至落盘时刻（2026-12-07 18:3x）**本轮复跑一次都没跑**，因此本文件内**不含任何结论性数字**（无 FAIL 数、无 PASS 数、无通过率）。
> 2. 凡涉及 build3 exe 的 sha256 / 字节 / mtime，一律留占位符 **`<B3_SHA256 待填>` / `<B3_BYTES 待填>` / `<B3_MTIME 待填>`**，由执行人在 §1 第 1 项现场填。**剧本里出现的任何真实 SHA 都属历史基线，不是本轮的**。
> 3. 权威分工（冲突时按此优先级）：**范围口径** → `docs/testing/shared16-rerun-scope.md`（`body_sha256 = A334CF0F49557E69E5EBF97292B47E5E978DB1E0B6D4311AC119BE9E3192588C`）；**分桶定义** → `tests/toolbox_compare.mjs:781-843`（runner 自己生成的报告头）；**exe 身份** → `docs/testing/exe-ledger.md` + `docs/testing/artifact-freeze.md §7`；**门禁语义** → `docs/testing/gates-semantics.md`。本文件**不新增任何一种口径**，只做编排。

**路径选择理由**：`docs/testing/` 是「尺子」区（`shared16-rerun-scope.md`、`artifact-freeze.md`、`exe-ledger.md` 都在这），且**不会被 `cargo clean` 清空**——剧本若放 `target/` 会随清理消失（`shared16-rerun-scope.md §7` 已有先例：首版落 `target/k55/` 被 Leader 指出后搬迁）。

---

## 1. 前置检查清单（逐项可验；任一项不过 ⇒ **STOP，不许开跑**）

开跑前把本节全部命令的输出**原样粘贴**进当轮 `run-manifest-<stamp>.md`（落 `target/toolbox-tests/`），检查人签字。**只贴"OK"不算证据**。

| # | 检查项 | 命令（PowerShell，工作目录 = 项目根） | 通过判据 | 不过时 |
|---:|---|---|---|---|
| 1 | **build3 exe 路径与三元组** | `$p='<B3_EXE_PATH 待填>'; $i=Get-Item -LiteralPath $p; $i.Length; $i.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'); (Get-FileHash -Algorithm SHA256 -Path $p).Hash` | 路径存在；sha 为**连续 64 位**；**`exe-ledger.md` 里有该 sha 的行**，且该行「产出方 / 产出命令 / 树状态」三格都不是 `未登记`／`UNKNOWN`／`未验证`（`E-3` 口径） | **STOP**：台账无行 ⇒ 判 `INCONCLUSIVE`，不许"先跑再说"（`exe-ledger.md` 使用规则 4） |
| 2 | **必须是 build3，不是 build2 / build1** | 核对 §1 第 1 项的 mtime、字节，与构建方在台账登记的 build3 值逐格比对；再看构建日志里 `Compiling` 行与起编/完工时刻 | ① mtime **晚于** build3 起编时刻；② 构建耗时达正常量级（**< 60 s 可疑**，可能吃旧缓存）；③ 台账行明确写 build3 树状态 | **STOP**：**退出码 0 不是判据**（坑 36/39 已两次证明"日志正常、跑的不是这份内容"） |
| 3 | **用例集 sha（32 个 json 逐个）** | `Get-ChildItem tests\toolbox_cases\*.json \| ForEach-Object { $h=(Get-FileHash $_.FullName -Algorithm SHA256).Hash; "{0} {1} {2}" -f $_.Length,$h,$_.Name }` | 32 个文件全部落表；其中 `control.json = 49B44547738288BD5A0E4120960E89CFAEEABA0ABC1AC6FA5CBC9C868D4D7CB9`、`optimization.json = 1564B5601B9796A73AEBD9460349EFA4F1A12EC0E7D573C616C72DBB57ACC2B6`（与 `shared16-rerun-scope.md §4` 登记一致） | 不一致 ⇒ 说明用例集被改过，**先定"这轮代表哪个版本"**再跑，否则口径歧义（`artifact-freeze.md §3`） |
| 4 | **MATLAB 可执行路径** | `Test-Path -LiteralPath 'D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe'` | `True`；且 `--matlab` **显式传该路径**（runner 默认值就是它，但剧本要求写死，避免环境差异） | 退到 `bin\matlab.exe` **不接受**（非管理员上下文 `EACCES`／需提权，见 `toolbox_compare.mjs:57-62`）⇒ STOP |
| 5 | **磁盘余量** | `Get-PSDrive F \| Select-Object Used,Free` | Free **≥ 5 GB**（**经验阈值，非实测结论**：单轮会新增 `tl-<stamp>/` 脚本 + `last-run-<stamp>.log` 原始输出 + `run-trace-*`，且 `results.json` 每轮覆盖一次） | 不足 ⇒ 先清**旧轮**归档（保留最近 2 轮），**不许**删当轮要引用的任何文件 |
| 6 | **无并发构建/测试/MATLAB** | `Get-Process cargo,rustc,link,tensorlab,MATLAB,node -ErrorAction SilentlyContinue \| Select-Object Id,ProcessName,StartTime` | **空**（尤其确认阶段二的 `cargo test -p tl-kernel` 已结束） | 有残留 ⇒ **等它自己结束，不杀**（坑 41：强杀 ⇒ 增量缓存残损 ⇒ link 期成批 `anon.*.llvm.*` 未解析） |
| 7 | **`toolbox/**/*.m` 已冻结、跑期间不改** | `Get-ChildItem toolbox -Recurse -Filter *.m \| Measure-Object -Property Length -Sum`（只记录，不改） | 本轮开跑前记录一次；**跑期间任何人不得改 `.m`** | `.m` 是**热挂载**、改了立即生效 ⇒ 同一次运行内部前后不一致，该轮结果作废（`artifact-freeze.md §3`） |
| 8 | **node 可用** | `node -v` | ≥ 18 | 缺 node ⇒ 对拍**不可能**执行，写 `SKIP` 并写明原因，不得写"通过" |
| 9 | **旧报告已可控** | `Test-Path -LiteralPath 'docs/testing/toolbox-report.md'`；`Test-Path -LiteralPath 'target/toolbox-tests/toolbox-report.prev.md'` | 开跑前**手工**把现存 `toolbox-report.md` 另存一份 `toolbox-report.<YYYYMMDD-HHmmss>.md` | runner 只会把旧报告移成**一份** `toolbox-report.prev.md`（`toolbox_compare.mjs:102-103`），连跑两轮会覆盖上一份 |
| 10 | **runner 已含 `matlab:false` 短路**（用户裁决 A 的前置条件） | `Select-String -Path tests\toolbox_compare.mjs -Pattern '!tl\.ok\|!c\.matlab' \| Select-Object LineNumber,Line` | **`matlab:false`⇒SKIP 那段的行号必须小于只写 `!tl\.ok` 的那段行号**（先判"不参与对拍"，再判 TL 报错）。**截至 exe `614F2B43F23AB873029253778D60CF1874BBFB738297CCB714EFBD19CEFEA457`（180,756,480 B / mtime `2026-12-07 21:11:12`，build3 产物，2026-12-07 21:17 本组独立复算确认）/ runner `97640FDA208B8F3C4CB9941DB77EBD8498D37121F74D87E9B3943BC594ED41B1` 的实测结论（2026-12-07 18:5x 实测，本组只读复核）：结构判据 `:736`（`!tl.ok && !c.matlab` ⇒ `:737 SKIP`）< `!tl.ok` `:740` 成立**；另：原 SKIP 分支 `:732`→`:748`、abnormal 桶 `:713` 未动。runner 现行为 **`97640FDA208B8F3C4CB9941DB77EBD8498D37121F74D87E9B3943BC594ED41B1`（51,451 B / 964 行 口径 B）**，登记见 `artifact-freeze.md §6.8` | **判据不成立 ⇒ STOP**（runner 若再被改、短路被挪到 `!tl.ok` 之后，本项立刻失效并须重测）；**不要**把行号写死到别处，一律按相对顺序判。**现测读法（不写死行号）**：`Select-String -Path tests\toolbox_compare.mjs -Pattern '!tl\.ok\|!c\.matlab'` 按文件顺序返回命中行，从中认**两段**——① `matlab:false`⇒SKIP 段（形如 `!tl.ok && !c.matlab`，其后紧跟 `SKIP`）；② 只写 `!tl.ok`（不含 `matlab` 条件）的 FAIL 段。取两者 `LineNumber` 比大小：① < ② ⇒ 成立；① > ② ⇒ STOP。**判的是两个 `LineNumber` 的先后，不是记住过的数字。**（2026-12-07 19:2x 现测：`:736` = `} else if (!tl.ok && !c.matlab) {`、`:740` = `} else if (!tl.ok) {`，另 `:748` = `noMatlab \|\| !c.matlab`。）**runner sha 变更即失效；exe sha 变更即失效**（换 exe = 换受验对象，第 10 项"已满足"必须在新 exe 上重测，不得沿用本轮结论）；每次开跑前必须现测相对顺序（判的是顺序，不是"某次测过"）。** |

> **§1 的一条元规则**：本清单**十项全过才算"可以开跑"**。任何一项"我确认没问题"但没贴命令输出，**按未检查处理**（团队规矩：推断 ≠ 证据）。第 10 项是**硬闸**：`matlab:false` 短路落地前 build3 就位也**不得**开跑（否则复跑会再产一批"把未校验记成失败"的 FAIL，报告直接作废）；**该短路已于 2026-12-07 18:4x 落地并实测满足（`:736 < :740`）**，但**每次开跑前仍要现测一次**——本项判的是"相对顺序"，不是"某次测过"。

---

## 2. 执行命令（单轮只跑一次；**不要用 `gates.ps1 -Stage compare`**）

### 2.1 为什么不能用 `-Stage compare`（先看这条，能省一轮作废）

`tools/gates.ps1` 的 compare 阶段在跑 runner **之前**先 `cargo build -p tl-cli`（`gates.ps1:499` / `:502`）。对冻结复跑而言这是**销毁性动作**：
- 它会**重建/覆盖** `target\debug\tensorlab.exe` ⇒ 与 §1 第 1 项绑定的冻结 exe **不再是同一个文件**；
- 若当时树与 build3 不一致，重编产物会**冒充**冻结对象，等于让"绑定具体 sha"这件事白做（`artifact-freeze.md §7.1`：判别一律用 SHA）。

⇒ **冻结复跑一律直接调 runner 并显式 `--tensorlab` 指向冻结副本**；`-Stage compare` 只用于"允许重建"的日常门禁。

### 2.2 全量命令（本轮主命令，**只跑一次**）

工作目录 = `F:\软件开发\TensorLab`（下列命令均在该目录执行）：

```powershell
node tests/toolbox_compare.mjs `
  --tensorlab "target\artifacts\<B3_EXE_FILE 待填>" `
  --matlab "D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" `
  --timeout 60 --ml-chunk 200
```

- **不加 `--category`、不加 `--only-fn`**：全量运行要求 known 白名单被**完整声明**（`toolbox_compare.mjs:303` 闸 3），加筛选等于改口径。
- `--timeout 60`：单用例预算秒（`toolbox_compare.mjs:43`）；整函数预算 = `max(120s, 20s × 用例数)`（`:45`），不要用 `--fn-timeout 0` 表达"永不超时"——真死循环会挂死整轮（`:42`）。
- `--ml-chunk 200`：MATLAB 批大小（默认 200，`:598`），批崩溃会二分重跑该批（`:618-628`）。

### 2.3 子段命令（shared 16 / 112 条，见 §4）

```powershell
node tests/toolbox_compare.mjs `
  --tensorlab "target\artifacts\<B3_EXE_FILE 待填>" `
  --matlab "D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" `
  --timeout 60 `
  --only-fn bodemag,evalfr,fmincon,isct,isdt,lsqlin,parallel,pzplot,ss2tf,ss2zp,ssdata,tf2ss,tf2zp,tfdata,zp2ss,zp2tf
```

> `--only-fn` 是**子集运行**：runner 会在报告头写"本报告是子集运行，不代表全量结果"（`toolbox_compare.mjs:819`）。引用时**必须连这句一起引**。

### 2.4 归档路径与命名（每轮同一 `stamp` 派生，别手工改名）

| 产物 | 路径 | 备注 |
|---|---|---|
| 逐函数脚本 | `target/toolbox-tests/tl-<stamp>/`（同时同步一份到 `tl/`） | `:82-85` |
| 子进程原始输出 | `target/toolbox-tests/last-run-<stamp>.log` | **追加写**，失败也留得住（`:86`） |
| 逐函数留痕 | `target/toolbox-tests/run-trace-<stamp>.jsonl`；`run-trace-functions-<stamp>.json` | `:87`、`:585` |
| 结构化结果 | `target/toolbox-tests/results.json` | **每轮覆盖**（`:920`）⇒ 跑完**立刻**复制成 `results-<stamp>.json` |
| 人读报告 | `docs/testing/toolbox-report.md` | 每轮覆盖；旧的一份被移到 `toolbox-report.prev.md`（`:102-103`） |
| 失败标记 | `target/toolbox-tests/FAILED.md` + `run-status.json` | 失败时写；**不许删了重跑装作没发生** |

### 2.5 单轮只跑一次的纪律

- **一轮 = 一次全量调用**。跑完无论 rc 是 0/1/3，都**先归档、先记录、再谈重跑**；
- 禁止用 `--no-matlab` 出一份"看着更干净"的结果替代本轮（无 MATLAB 对照 ⇒ 大量 SKIP，不是通过）；
- 禁止删 `FAILED.md` / `run-status.json` / `last-run-<stamp>.log` 后原地重跑；
- 确需重跑：**新 stamp**，旧轮全部文件前缀 `superseded-`（见 §6.4），并在新 `run-manifest` 里写"重跑原因 + 上一轮 rc 与关键桶数"。

---

## 3. 收件口径与分桶声明（引用任何数字前先读本节）

### 3.1 八桶定义（权威：`toolbox_compare.mjs:781-843`）

| 桶 | 含义（原文口径） | 是否可计入"通过" |
|---|---|---|
| **PASS** | TL 无错误，且与 MATLAB 数值差在 `tol` 内 | ✅ 唯一可计为通过的桶 |
| **FAIL** | TL 报错、或结果数量/数值超出 `tol`（**算错了**） | ❌ |
| **WARN** | 非缺陷性差异：两侧均拒绝该输入、形状不同但数值一致、越界输入被接受但未报错 | ❌（不计 PASS） |
| **KNOWN** | 机制级：RunMat 内核限制（K2 标量切片、K21 logical 张量运算） | ❌（**不计 PASS**） |
| **KNOWN-CASE** | 用例级已裁定差异：已在 `docs/gaps.md` 登记且经用户裁定 | ❌（**不计 PASS**，见 3.2） |
| **SKIP** | 无可对比的 MATLAB 实现（未授权 / API 子集差异 / 非 `matlab:true`） | ❌（**= 未校验**） |
| **TIMEOUT** | 单用例超预算、CLI 以 **124** 退出（**跑不完**，不作算法对错判据） | ❌ |
| **CRASH** | 非零退出且**不是** 124（**真崩溃**，如 `0xC0000005`） | ❌ |

**桶核算式（硬约束）**：`PASS + FAIL + WARN + KNOWN + KNOWN-CASE + SKIP + TIMEOUT + CRASH = 本轮用例数（分母）`，runner 自己会在报告里打"相等 ✅ / 不相等 ⇒ 判定链有漏桶 ❌"（`:826-828`）。**引用数字前先确认"相等"**。

### 3.2 「0 FAIL」成立为通过的**严格**条件

> **`0 FAIL` 本身不是通过结论。** 任一分段的通过条件为：**`PASS ≥ 1` 且 `SKIP = 0` 且 `INC = 0`**。

- **`SKIP = 未校验`**：`SKIP` 只能写"未测/无法对比"，**不得**写成"通过""无差异"；若某段实际全是 `SKIP`，该段**等于没测**，报告必须原话写"该段未测"。
- **`KNOWN-CASE ≠ PASS`**：它只说明差异已被裁定并登记，**不等于已验证通过**；单写"0 FAIL"却不说 `KNOWN-CASE` 有多少，属于口径缺失。
- **`INC` 的映射（本剧本的显式声明，不新增桶）**：runner 的八桶里**没有**名为 `INC` 的桶；本剧本把 `INC = 0` 落实为下面两条**均不成立**：
  1. runner 退出码 **`rc = 3`**（known 声明非法 ⇒ 本轮结论"不可判定"，`toolbox_compare.mjs:943-947`）；
  2. 该段的 `TIMEOUT + CRASH > 0`（跑不完 / 真崩溃 ⇒ **该段不可判定**，既不是 PASS 也不是 FAIL）。
  ⇒ 换句话说：**任何"不可判定"的痕迹出现，`0 FAIL` 就不再是"通过"的同义词**。
- **`rc = 0` 也不代表通过**：runner 末尾是 `process.exit(counts.FAIL > 0 || counts.CRASH > 0 ? 1 : 0)`（`:948`）——**只看 FAIL/CRASH**，于是"全员 `SKIP`""全员 `TIMEOUT`""全员 `WARN`"都能拿到 `rc = 0`。**结论必须从桶读，不从退出码读。**
- **`EXIT = 124`** 只允许写成"**未跑完**（超出预算）"，**不得**写成"通过"，也不得直接改判 FAIL（它是"读不完"，不是"算错了"）。

### 3.3 报告写作三条禁止

1. 禁止把 `TIMEOUT`/`CRASH` 并进 `FAIL` 报一个"总失败数"（会掩盖"读不完"与"算错了"的区别）；
2. 禁止用旧轮 `toolbox-report.md` 当本轮结果（本轮报告被覆盖过几次就走 §6.4 的 superseded 流程）；
3. 禁止在**未确认桶核算式相等**时引用汇总表任何格子。

---

## 4. 范围声明（3051 全量 + shared 16 / 112 子段；**禁止相加**）

### 4.1 主范围

- **主范围 = `matlab:true` 的 434 个函数 / 3051 条用例**（口径依据 `docs/testing/shared16-rerun-scope.md §6`：现役用例集 `tests/toolbox_cases/` 32 个 json / 458 个函数 / 3223 条用例；`matlab` 非 true 的 **172 条**在复跑里是 `SKIP`）。
- 权威文件：`docs/testing/shared16-rerun-scope.md`，`body_sha256 = A334CF0F49557E69E5EBF97292B47E5E978DB1E0B6D4311AC119BE9E3192588C`（字节级范围 = 第 4 个 `0x0A` 之后至文件末；复核脚本 `tools/analysis/bytecheck_scope_doc.cjs`）。**引用 3051/112 前先核这个 body sha。**

### 4.2 子段：shared 16 函数 / 112 条

- 16 个函数：`bodemag`、`evalfr`、`fmincon`、`isct`、`isdt`、`lsqlin`、`parallel`、`pzplot`、`ss2tf`、`ss2zp`、`ssdata`、`tf2ss`、`tf2zp`、`tfdata`、`zp2ss`、`zp2tf`（`control.json` 14 个 / 98 条 + `optimization.json` 2 个 / 14 条）。
- 分布：每个函数 3 normal + 2 boundary + 2 abnormal = 7 条 ⇒ **16 × 7 = 112**（48 / 32 / 32）。

### 4.3 三条铁律

1. **`112 ⊂ 3051`，禁止相加**。报告里 112 只能作为 3051 的**子段**出现；出现 `3051 + 112` 或 `3163` 一律判**口径错误**。
2. **八桶分别对 112 与 3051 求和**：`Σ8(112) = 112`、`Σ8(3051) = 3051`，两次都要写，且都要"相等 ✅"。
3. **`matlab:false` 的用例在复跑里是 `SKIP`（= 未校验），不是通过**；`0 FAIL` 不构成通过结论（见 §3.2）。

---

## 5. 已裁类单列（**口径已裁 = A：修复后该类应不存在**）

**口径已于 2026-12-07 18:37 由用户裁定为 A**：`matlab:false` **应豁免** TL 报错判定（以用例 note 的口径为准）。裁决记录与后果见 **`docs/testing/gates-semantics.md §11.4`「用户裁决（2026-12-07 18:37）= A」块**；修复单 **`TL-RUNNER-MATLABFALSE-SKIP`（toolbox-lead）**。

⇒ 本节性质已变：**不再是"单列待裁"，而是"回归报警位"**。两张表仍要写，但含义不同：5.1 是**报警位**（正常应为空），5.2 是**永久解读保留项**（与裁决无关）。

### 5.1 `matlab:false` 且 TensorLab 报错的 `FAIL` —— **出现即报警，不再单列**

- **应然**：修复落地后，该类由 `FAIL` 转 `SKIP`——涉及 12 个 `matlab:false` 函数的 **64 条 normal + boundary**（normal 36 + boundary 28）；abnormal 的 24 条不走这条路径。
- **复跑若仍看到这类 FAIL**：一律按 **「`TL-RUNNER-MATLABFALSE-SKIP` 修复未生效 / 回归」报警**并 **STOP**，报告里必须写：函数名、用例 id、TL 报错原文、该函数 `matlab:false` 在哪个 json 的哪一行，以及 **§1 第 10 项的核对输出**（短路行号 vs `!tl.ok` 行号）。
- **禁止三条**：① 仍按"待裁定、不计入真缺陷"给它开豁免（**裁决已出，豁免期结束**）；② 把这些条数从 `FAIL` 里**手工扣掉**再报"修正后 FAIL=0"；③ 因为"预料它会出现"就提前把该函数排除出分母。
- **修后语义（引用时必须连这句）**：改判 `SKIP` **不是变绿**——`SKIP` = 未校验，**相关分段仍不得写「通过」**；`0 FAIL` 的成立条件**不变**：`PASS ≥ 1` 且 `SKIP = 0` 且 `INC = 0`。
- **范围提醒**：`matlab:false` 用例本就在"非 `matlab:true` 的 **172 条**"内（`shared16-rerun-scope.md §6`），**不在 3051 主范围**；故修后主范围分母不变，而**全量 3223 的 `SKIP` 数不会降到 0**（`SKIP = 0` 只对 3051 主范围谈）。

### 5.2 解读保留项：`@` 类方法命中的 5 个函数（35 条）—— 与裁决无关，永久保留

- 5 个函数：**`evalfr`、`isct`、`isdt`、`ssdata`、`tfdata`**（各 7 条，共 **35 条**）。它们在 MATLAB 侧首条真实命中落在 `toolbox\shared\controllib\engine\@DynamicSystem\`——是 **tf/ss 对象的方法**，不是自由函数（`shared16-rerun-scope.md §2.1`）。
- **报告必须原话点一句**：若用例实际走 TF/SS 类方法，其 `PASS` 只能读作「**类方法路径通过**」，**不得**读成「同名自由函数实现通过」。
- 本注**只为解读留痕，不改范围**（范围仍是 16 / 112）。

---

## 6. 异常处置（超时 / 崩溃 / 中断 / 重跑绑定）

### 6.1 超时（`TIMEOUT`，CLI `rc=124`）

- 记录：函数名 + 用例 id + `elapsed_ms`（取 `run-trace-<stamp>.jsonl`）+ 该用例的预算值；
- 判定：**只写"未跑完"**，不写通过、不改判 FAIL；
- 复测：允许对单例用同一 exe、新 stamp 重跑取证，但**不得**用它顶替本轮结果（旧条目保留并标 `superseded-by-<新stamp>`）。

### 6.2 崩溃（`CRASH`，非 124 的非零退出）

- 记录：函数名 + 用例 id + **退出码原值**（如 `-1073741819` / `0xC0000005`）；
- MATLAB 批崩溃：runner 会二分该批重跑（`toolbox_compare.mjs:618-628`），崩溃用例标记为"不可对比"——**这是同轮内的机制，不是新一轮**，stamp 不变；
- 禁止：把崩溃用例从分母里删掉再算"桶相等"。

### 6.3 中途中断（进程被杀 / 断电 / 误关终端）

- 先看 `run-status.json` 与 `FAILED.md` 是否已写（`:104-105`）；
- **半份 `results.json` 一律不得引用**：本轮标 `ABORTED`，`last-run-<stamp>.log` **保留**（它就是唯一的时间线），`tl-<stamp>/` 里的 `.m` 可能带 `.in-progress` 标记（`:106`），照实写明；
- 重跑按 §2.5：新 stamp，旧轮全部加 `superseded-` 前缀。

### 6.4 重跑必须绑定新 exe sha；旧结果一律 `superseded`

1. **每次重跑前**重做 §1 第 1–2 项，把新 exe 的三元组写进新 `run-manifest`；
2. **旧结果文件改名加前缀**：`superseded-<原文件名>`（或移入 `superseded-<旧stamp>/`），**不删除**——删旧结果 = 毁证据；
3. 新报告头必须写：本轮 exe sha、上一轮 exe sha、**两者不同的原因**（例如 build3 落地 / 修码后重编）；
4. 引用面：**同一份报告内禁止混用两个 exe 的桶数**；跨 exe 对比必须并列两张表，各带自己的 sha。

### 6.5 收件人（谁确认"这轮可以引用"）

- 报告"可引用"的判据是**四件齐**：① §1 九项检查记录；② 桶核算式相等（3051 与 112 各一次）；③ exe 三元组（含台账行）；④ §5 两张待裁定小表。
- 四件缺一 ⇒ 该轮只能写"参考级"，**不得**用于 GO 判定（`artifact-freeze.md §3` 的"参考级 / 基线级"之分照此执行）。

## 7. 待办与「压后项」（本轮未执行，含压后理由；2026-12-07 21:2x 登记）

> 本节只登记**为什么现在不跑**，防止后来人把"没跑"读成"忘了跑"。解除条件写在各条里。

- **`TL-EXE-ACCEPT-PRINTFG`：裁决已下、看板未结单（三段式，缺一不可；2026-12-07 21:5x 更新）**
  - **① 裁决已下**：用户 **2026-12-07 21:4x 裁决① = A（人工评审后裁 PASS）**，依据 `docs/review/2026-12-07-exe-accept-printfg/ruling-A-p2-human-pass.md` = **8,957 B / 95 行（口径 B）/ `5828AD71EA62B1EC4DCEF40E5275535318343B85028825721B68843719B83E18` / mtime `2026-12-07 21:52:36`**。**口径不变**：`l1_VERDICT.txt` 仍是 `VERDICT = INCONCLUSIVE (rc=3)` / `P2 = INC`（82 行），PASS 来自人工裁决、**不是**判据变有效（判据缺陷见 `gaps.md` K59，机制见 `testing/gates-semantics.md` §13，**不自动适用于后续构建**）；两项验收测量未采集见 `gaps.md` **K60**（`not-captured`）。
  - **② 看板状态**：`TL-EXE-ACCEPT-PRINTFG` **仍为 `pending`**，`claim_task` / `complete` 均被状态机拒（numeric 名下 active 槽位被 19:45 的 stale `TL-K2-INDEX-FORMS`(in_progress) 占用）⇒ **结单动作待 2026-12-08 补**。
  - **③ 影响面（两个口径都写）**：`TL-FULL-FROZEN-RERUN` 的该 blocker **在裁决意义上已消除**、**在看板意义上待明日结单**。**只写其一即错**——文档写"已解除"而看板仍是 `pending` 时，看的人会猜哪边是真的；把矛盾写清比抹平它有用。
  - **仍然禁止**：任何人不得为让 `VERDICT` 变 PASS 去调 P2 判据。
- **88 条转桶复跑：压后**。理由：等 P2 定论期间若同时起跑，**抢 CPU 核会导致 TIMEOUT 被判出来**——`TIMEOUT` 属异常桶、会被算进判定 ⇒ **等于自己造一批假数据**。解除条件：P2 裁决完成 **且** 无构建/无 runner 在跑。**压后 ≠ 取消**。**解除条件是客观的（P2 裁决完成 + 无构建 + 无 runner 在跑），不是"我觉得可以了"**——凭感觉解锁一律不放行。
- **`m1` 回归复跑：压后**。理由同上（**抢核 ⇒ 假 `TIMEOUT`**），且与本条同批解锁。解除条件同上。
- **不在压后范围内的**：文档登记、静态核对、只读取证——这些不占核，随时可做。

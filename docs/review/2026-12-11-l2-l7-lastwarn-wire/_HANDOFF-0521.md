# 交接：05:21 令执行报告（lastwarn 落盘 + 可归因验证集 + G6 判定表与变体 B）

时间基准 2026-12-11 05:2x–05:4x。本文件 LF；不记自身 sha（自指无解）。

## 1 lastwarn 三件已落盘（**未构建**）

四步法：临时文件 → 自检（bytes+sha 全等 stage）→ 刷 mtime → rename；任一守卫失败即 ABORT 且不碰目标。
脚本 `_land_stage.ps1` 6,006 B / LF 110 / UTF-8 带 BOM / `4B225176B48DA6E6E6EB07473A939C35BAEF2EF4C31409AC6DB9BF4ACEA0A25B`；
输出 `_land_stage.out.txt` 2,752 B / LF 28 / CR 28 / `D1EA5B893C20A6FD13C52F098ACB8F530C49B3E0EF5DCBEA877A817898E1E0F2`（原 UTF-16LE 5,500 B / `F4ACE5F6710BD45C2971DD231A0E7EB1C34D5241536A7F859C6BCDC1A749489C`，已转换，未隐瞒）。

| 文件 | 改前 | 改后 |
|---|---|---|
| `diagnostics/warning.rs` | 58,181 B / LF 1592 / CR 0 / `79FE7DBA28AA9A07495B8798A622253667DE96BFAB07BC063A423D00C46D0AD0` | 58,968 B / LF 1609 / CR 0 / `839135C528AE84AE6ECFBD968B086A10A609707996050221A3480B5E240A27C3` |
| `diagnostics/mod.rs` | 194 B / LF 8 / `29F394AF3EED77B151DADFD0AD458C4A04009D7B1EF1F3BDF802EFB6837FF234` | 212 B / LF 9 / `5E2F0C1665E6694FE06F7910E252B799BD11ECC9F282CB03EA4CA6F36DA6B45C` |
| `diagnostics/lastwarn.rs` | ABSENT | 7,670 B / LF 209 / `1ACA293652D15F2E92AA1BEAB7C6F814EE99B349E6619C1375FF5BC34F27FB23` |

- mtime：05:24:51.533 / 05:24:52.141 / 05:24:52.506（晚于 r11 锚 exe 05:04:48.775，cargo 会重编）。
- `git status --porcelain .../diagnostics` = **3 行**（`M mod.rs`、`M warning.rs`、`?? lastwarn.rs`），无 `.g6tmp`。
- 语义增量（与改前逐行 diff）：`HUNKS=2 / ADDED=18 / REMOVED=1`——记录条件 `Display | AsError` → `Display | Suppress`（+3 行注释）+ 新增 `last_warning_snapshot` / `replace_last_warning` 两个 `pub(crate)` 函数。
- **`warning_store::push` 未跟着挪**：仍在 `Display` 与 `AsError` 两臂，逐字未变（`:496→:513`、`:500→:517`，仅因上文 +17 行偏移）；`Suppress` 臂改前后都不 push。`record_last` 调点 `:487→:504` 同一行未改。

## 2 可归因验证集 `L05-ATTRIBUTION-SET.md`

9,982 B / LF 125 / CR 0 / `F126AFB79425FBD4D82472C5EA253D35D3590B181AD3465B5CBC25829E324C3E`。四块各自说清"量什么 / 量不到什么"：

1. **L05 7 格逐格预期**（`L05-expected.tsv` 3,741 B / `58707F4F…`）：`[0 1]`/`[0 0]`/`[0 1]`/`[0 1]`/`[1 1]`/`THROW`/`THROW`。
   判别力 **0/7**——每格先 `lastwarn('')` 自清，记录条件从未被激励 ⇒「7/7 通过」不能证明条件改对。
2. **`report-warnings` 基线 127 B / `221EF58B5545DE38681C9B1F98C6E32D5D0730BC93444CF076C9CCEBB1ADCA41` 必须逐字节不变**，
   附静态理由（push 只在 Display/AsError 臂，未动）与「sha 一变即停手」的处置。
3. **`lastwarn('')` 清空语义**（`lastwarn.rs:153-159 / :191 / :196`，返回 `mem::replace` 的改前值）+ **跨 run 串状态：未修，明写**：
   `runmat-core/src/session/run.rs:516` 每次 execute 只 `warning_store::reset()`；`last_warning` 在
   `warning.rs:339` 的进程级 `static MANAGER` 里，全仓无任何执行入口重置它；`WarningManager::reset`（`:1066`，`:1072` 置 None）
   只被 `:576`（`warning('on'/'off')` 全清）与单测 `:1240` 调用。后果：同进程第二次 execute 继承上次 `last_warning` 与
   `warning('off'/'error')` 规则；跨进程无差异。**建议单开一张卡**（只清 `last_warning` 会与 MATLAB「同 session 规则保留」打架，
   连规则一起清是另一处行为变更，都超出本单范围）。
4. **集合级断言**：`CHANGED_VALUE_CELLS = ∅`；MSGLINE 只允许 `{A1, A2}` 变且须逐字报 PRE/POST；`report-warnings` sha 相等；
   **真正判别器 P1（抑制态必须记录）与 P7（提升为 error 必须不记录）**，ML 真值取自 `ml_lastwarn_states3.out.txt`
   （S7 `msg=[suppressed msg] id=[MyPkg:s1]`、S4 throw 后 `msg=[] id=[]`）。STOP 规则五条。

## 3 `patch\diagnostics.diff` 重生成

10,407 B / LF 263 / CR 0 / `5F68F4F498D7D9E04FA2045DAEFEC38E56A57ECCDE3B81DC074BA426C755F638`
= `mod.rs`（1 hunk / 460 B）+ `warning.rs`（2 hunks / 1,781 B）+ `lastwarn.rs`（new file，209 行，手工段无伪造 blob 哈希）。
`git apply --check` 在「从 HEAD 重建的临时仓」上 = OK。旧份 2,340 B 已存 `patch\diagnostics.superseded-0330.diff`
（`A83711B6A92E6E9F3609FBF65563C6082C6BC58CCD464F0474B8F1AA84D018C4`），`patch\README.txt` 权威表已改。
脚本 `_regen_diff_v2.ps1` 5,451 B / `DAEE290A…`，输出 `.out.txt` 971 B / `6D1FC3A6…`。

## 4 G6 判定表：P7 = **D1（走 `:724`）**，变体 A 对 P7 是空操作

`G6-PATH-DECISION.md` 5,340 B / LF 66 / `B6E824B6E0CF43FBFED50E6700966200123439A932EB6D627D6132A352131A77`。

关键一环（此前只到 `:550` 就断了）：`builtins/common/random_args.rs:250-262 fn complex_tensor_into_value`
——**1×1 且 F64** 的 ComplexTensor 会被折叠回 `Value::Complex(re, im)`，否则才留 `Value::ComplexTensor`。
因此 `complex(Inf,0)` / `complex(0,1)`（`complex.rs:186 → :329 → :356-358 → :510 → :515 → :518-553 → :550 → :552`）
返回的都是**标量 `Value::Complex`** ⇒ `times.rs:714-718` 不早退 ⇒ `:723` `bi=1.0` 成立 ⇒ **`:724` 内联四项式返回**，
`multiply_complex_f64:946` 不可达。何时才走 `:946`：任一操作数为 single(F32) 1×1 或 ≥2 元素张量。

## 5 变体 B（`:724` + `:946` 双点）

`patch\times-724-946-R-B.diff` 5,068 B / LF 104 / CR 0 / `1191C443029321CC07E896A3775D4F4B837290BD04713D086FB9F56AA0D3D758`，
`HUNKS=2 / ADDED=41 / REMOVED=3`，`git apply --check = OK`，**NOT APPLIED**。
生成与自证 `_make_patch_b.ps1` 12,809 B / `E2AF685E…`（输出 `_make_patch_b.out.txt` 630 B / `19D059F8…`）：
- 改后副本里 `:726` 那行（30 B / `405DE9E8C674BD86CADDEDE3DFE6936127670C4A1131F116D49815B72DE398EB`）**仍恰好出现 1 次**（位置移到 732）；
- 旧 `:724` 行（75 B / `B0A2EDC5…`）在改后副本出现 **0 次** ⇒ B 确实不是空操作。
- `times.rs` 本体仍 68,067 B / LF 1,686 / CR 0 / `E05AAD5F…D5F51A`，未动。
`patch\STATUS.txt` 记录 A/B 并存状态与红线收窄理由。

## 6 `:726` 单行门

`times_726_pre.txt` 30 B / LF 1 / `405DE9E8C674BD86CADDEDE3DFE6936127670C4A1131F116D49815B72DE398EB`（文本 `    Some(Value::Num(ar * br))`）。
`_times726_gate.ps1` 3,447 B / `4CA5135C…`（`-Capture -Phase pre` 采基线；默认比对），pre 实跑输出 `BYTE_IDENTICAL_TO_PRE=True`、
`GATE_VERDICT=OK`（`.out.txt` 379 B / `6003241D…`）。

## 7 坑 98（登记，不立新号）

Windows PowerShell 5.1 执行**无 BOM** 的 `.ps1` 时按 ANSI/GBK 解码：脚本里的 CJK 路径 `F:\软件开发\...` 被解成
`F:\杞浠跺紑鍙慭...`，`Test-Path` 全 False、`ReadAllBytes` 抛 `DirectoryNotFoundException`，**脚本静默跑错**。
修法：`.ps1` 写 **UTF-8 带 BOM**。与坑 97（反引号生成 CR）、`.bat` 须 ANSI/GBK 同族：
**Windows 侧脚本编码按宿主解码器选，不统一 UTF-8**。另：`Tee-Object -FilePath` 默认写 UTF-16LE，留证时应显式写 UTF-8。

## 8 待 Leader / 用户决定

1. lastwarn 验收是否需要开窗（编译 + 4 组探针 + A/B 证据），我按 `L05-ATTRIBUTION-SET.md` §5 的 STOP 规则执行。
2. 跨 run 串状态是否单开一张卡（本单不修，已在文档明写）。
3. 红线收窄裁决下来后 apply **A 还是 B**：B 才覆盖 P7，A 只覆盖张量 / single 路径；两者都不许同时进同一窗口。

## 9 Leader 05:36 三项裁决的回填（05:40 更新）

1. **开窗：批。** 窗名 `TL_BUILD_LASTWARN`；纪律照旧——一次只开一个窗口、用 `F:\tl_tmp\` 下新建的计划任务 + GBK bat + 日志落盘、
   **窗内不得对 `target` 取指纹**、关窗后再现采 bytes/sha。开窗前已补两件（下面 2、3）。
2. **P1/P7 的 R2026a 原始值已落盘给值**（此前只有结论，等于没锚）：见 `L05-ATTRIBUTION-SET.md` §4.3。
   证据文件 `ml_lastwarn_states3.out.txt` 553 B / LF 13 / CR 13 / `8FEC8AE1AE6E4702EE62D133759DEC1AAC826DF367A1B8963FC7FE4E5F02B648`，
   stderr `ml_lastwarn_states3.err.txt` **0 B** / `E3B0C442…B855`；产生脚本 `ml_lastwarn_states3.m` 2,410 B / LF 83 / `C3E2E113…500B`。
   - P1 ← S7：`OUT|S7|msg_len=14|msg=[suppressed msg]|id_len=8|id=[MyPkg:s1]`（`.m:64-68`，先 `lastwarn('')` 再触发）
   - P7 ← S4：`OUT|S4|THROW|id=MyPkg:e1` + `OUT|S4|msg_len=0|msg=[]|id_len=0|id=[]`（`.m:39-48`，先 `lastwarn('')` 再触发）
   两格都先清空，所以 S4 的空记录是「确实没记」，不是残留。
3. **判别力声明已写死**（`L05-ATTRIBUTION-SET.md` 头部）：「本轮验收的判别力来自 P1/P7 判别器，**不来自** L05 那 7 格（0/7）」。
4. **跨 run 串状态：Leader 已裁单开卡、本单不修**，本文件 §2 与 `L05-ATTRIBUTION-SET.md` §3.2 保留「未修，跨 run 仍串」原句，不改写。
5. **G6：Leader 采 D1 判定、裁 B**（读码结论 + `(NaN,Inf)` 行为逐位吻合两条同时成立）。A 是空操作，不采用。
   B 的 apply 仍等**用户对红线收窄的裁决**；裁决未下前 `NOT APPLIED` 不变，`times.rs` 保持 68,067 B / `E05AAD5F…`。
6. **两臂原文**（Leader 要「按文本搜得到」而不是行号）已补进 `L05-ATTRIBUTION-SET.md` §0 代码块：
   `Suppress` 臂内无 `warning_store::push`，`Display`/`AsError` 两臂各恰好一条、参数都是 `(&identifier, &message)`。
7. **坑 98 与 `Tee-Object` 已交 platform 入坑表**（含最小复现 + 检测法：乱码后 `Test-Path` 返回 False 不抛异常，
   须靠输出里是否出现 `锛/鍙/杞` 之类码位自查）。


# R13 窗记录（R13-a 撞锁中止 / R13-b 待起跑）

只记工程事实，不含推断。所有数值均为本次会话内实测。

---

## 1 R13-a（中止）

| 时刻 | 事件 | 原文/数值 |
|---|---|---|
| 06:44:22.826 | 平台门禁链起跑：`rustup.exe` PID 20428，`CMD="C:\Users\admin\.cargo\bin\cargo.exe" test`，PARENT 3068 = `powershell -NoProfile -ExecutionPolicy Bypass -File .\docs\review\2026-12-11-case-exempt6-impact\offline-red\r12_gates.ps1`（该父链由 toolbox-lead 只读查得，我未动该进程） | — |
| 06:44:22.856 | 其子 `cargo.exe` PID 16108 `test` | — |
| 06:44:03.589 | 我落盘 `diagnostics\lastwarn.rs`（9,209 B / `7AE8F862…DB5400`）⇒ 该 `cargo test` 覆盖的源码集**包含**本次修改 | — |
| 06:52:00.220 | runtime 落盘 `parser\expr.rs`（32,429 B / `6AE379DE…1C03657`） | — |
| 06:56 / 06:59 | 平台链持续编 `runmat-plot` / `runmat-hir` / `tl-types` / `runmat-macros` / `runmat-mir`（rustc 14580 / 9612 / 1872 / 19376 / 16096） | — |
| 06:59:13.235 | 我写 `build-r13.bat`（660 B / LF 17 / CR 17 / `A89E54E5…6E3E54`，GBK） | — |
| 06:59:14 | 计划任务 `TL_BUILD_R13` 「上次运行时间」 | `2026/12/11 6:59:14` |
| 06:59:14.64 | 日志首行 START | `==== START 2026/12/11 周五 6:59:14.64 ====` |
| 06:59:17.485 | 我的 `cargo.exe` PID 14780 创建（`build -p tl-cli --bin tensorlab`，父 rustup 10948） | — |
| 06:59:18.265 | 日志落 `Blocking waiting for file lock on build directory`（**14780 未编译任何 target**） | 见 `build-r13-aborted.log` |
| 07:01:18 | Leader 裁定采「甲」：立即 End、保留证据、等 `TEST_DONE` 后干净重跑 | — |
| 07:01:5x | `schtasks /End` 成功；`MY_WINDOW_PROCS_LEFT=0` | — |

**中止日志（保留，不许删/覆盖）**：`F:\tl_tmp\r13\build-r13-aborted.log`
**176 B / `76E722CBCD5D071EAE32002B8129B7DB6F28D842B6C22856B014D52EEFFFD9DC`**
```
==== START 2026/12/11 周五  6:59:14.64 ====
CARGO_ABS=C:\Users\admin\.cargo\bin\cargo.exe
CWD=F:\软件开发\TensorLab
    Blocking waiting for file lock on build directory
```

**为什么不选「乙」**（Leader 原话）：`Blocking…` 会让真正开编时刻未知，源码树又在编辑中，事后无法回答「这个 exe 由哪棵树、从哪个时刻起编出来」；宁可多等一轮，不要一个说不清出处的窗。

### 1.1 R13-a 墙钟时长（**不作为任何判据**，仅存档）

本文档**不写**「46 分钟」这类时长结论（我也从未给过这个数）。按可核对的两个时刻：
build 起 `06:59:17.485`（我实测的 cargo PID 创建时刻）→ PID 14780 已消失的取样 `07:04:37.1715500`（toolbox-lead 精采），
**可证下界 ≈ 2 min 28 s，上界 ≤ 5 min 19 s**。该区间只说明"它等了很久"不成立，与窗口归属无关。


---

## 2 门槛 3（保留 PASS）

扫 `third_party\runmat\runmat-runtime\src`、`third_party\runmat\runmat-parser\src`、`crates\**`，cut = `2026-12-11 06:36:00`：

- `EXPECT_N=2 / ACTUAL_N=2 / MATCH=1`
- `third_party\runmat\runmat-parser\src\parser\expr.rs` — 32,429 B / LF 784 / CR 0 / `6AE379DE441997A979AD10D4B3FCEB5658306E2EBEF3F2C09A33D24FD1C03657` / mtime 06:52:00.220
- `third_party\runmat\runmat-runtime\src\builtins\diagnostics\lastwarn.rs` — 9,209 B / LF 237 / CR 0 / `7AE8F862B716016F4D2FBEF107311A2B66A2378AC42BCE0F68FDC28202DB5400` / mtime 06:44:03.589
- 无第三个文件；两份 sha 与两人清单逐项相等。

---

## 3 R13-b（就绪，等 `TEST_DONE`）

- bat：`F:\tl_tmp\r13\build-r13b.bat` — **661 B / LF 17 / CR 17 / `8518FFB4BC58787A5234B390333CC41BACB3BE6F6D035BAEBD1088B55414D3FB`**（GBK；CJK 路径解码自查 True）
- log：`F:\tl_tmp\r13\build-r13b.log`（新文件名，不覆盖 R13-a 证据）
- 窗号仍 `TL_BUILD_R13`，本次记为 **R13-b**

### 3.1 起跑闸门（Leader 07:01 追加第 4 条，已并入）

1. `Get-Process tensorlab` 为空；
2. **`Get-Process` 中不存在属于本窗的 `cargo` / `rustup`**；更精确表述：全库不得有**除平台 `TL-R12-REGRESSION` 链以外**的 `cargo` 进程持有 build 目录锁（平台链 PID 20428/16108 明令不许动）；
3. `CARGO_TARGET_DIR` 为空、无 `CARGO_PROFILE_*`（本次实测：`CARGO_TARGET_DIR=[]`，无 `CARGO_PROFILE*`）；
4. 起跑后同批报：计划任务「上次运行时间」＋本窗 `cargo` PID 创建时刻＋日志首行 START 时刻。

### 3.2 起跑时现状（07:02:54 实测）

- `cargo/rustc/rustup/tensorlab` 合计 **5** 个进程，全属平台链（此时其 rustc 已从 7 个降到 2 个左右仍在收尾）；
- `MY_LEFT=0`；`LOCK_HOLDERS(cargo)=1`（= 平台链的 16108）。

---

## 4 关窗判据（沿用，顺序不可反）

1. 三行齐：`Finished \`dev\` profile …` + `EXIT=0` + `==== END …`；
2. 关窗后等 3–5 s 再采一次 `target\debug\tensorlab.exe` 的 bytes + sha256 + mtime；
3. 关窗时复扫窗后改动 `.rs` 数，**须仍为 2**（本次是改完再编，不是上次的 0）；
4. 窗内禁对 `target` 取指纹（只许存在性/mtime/大小）；一次只开一个窗。

---

## 5 放行机制（Leader 07:06 定，照此执行）

- **不掐** platform 那轮 `cargo test`（PID 16108 / 20428 禁动）。三条理由（Leader 原话要点）：
  ①坑 41——外部强杀会致增量缓存残损，事后要 `cargo clean -p`，常换来「首次构建失败 + 一个说不清出处的窗」；
  ②它与 r13 共用 `target\`，掐掉省不下多少；③`cargo test` 分桶是四门禁之一，掐了就是门禁缺口。
- **硬截止 07:35**：该进程累计 >50 min 即由 platform 掐，并把门禁记「中止·未完成」。
- **我的起跑条件**：收到 Leader 的 `TEST_DONE`，**或** 07:35 后 Leader 告知「已掐」——两者任一才起跑。
- **07:35 若仍未收到放行，我主动问 Leader 一次**，不自行判断起跑。

## 6 本窗自身的一处错误（登记，不立新号）

我第一版结束脚本写成 `foreach($pid in @(14780,10948))`，与 PowerShell 只读变量 `$PID` 撞名，
报 `无法覆盖变量 PID` ⇒ **kill 那两句实际没执行**；终止效果是由 `schtasks /End` 结束整棵任务树达成的
（事后 `MY_WINDOW_PROCS_LEFT=0` 证明目标状态成立）。
归属已登记族 **R23 附注**「PS 变量名大小写不敏感，单字母/单词变量禁用，改用语义化名」，不占新号；
教训写作：**「效果达成」不能替「代码执行了」**——这次是 `/End` 替它干的活，下次可能没人替。

---

## 7 `TL-L2-LASTWARN-CROSS-RUN-STATE` 证据位的边界（toolbox-lead 两次补充，原样记）

toolbox-lead 在 r12 冻结锚（`B68AA427…`）上实测：同一进程内嵌套 `run()` 两次，`lastwarn` **未被清零**，每次都更新为内层脚本刚发出的那条；MATLAB R2026a 同向（保持、不清零）。

**这条证据必须带的三条边界（不得被读强）**：
1. 只覆盖**同进程嵌套 `run`**；CLI 每次调用是新进程，**跨进程未覆盖**；
2. 两次 `run` 之间**夹了 `warning` 状态读取**，不是「只 run 不读」的极简对照；
3. 两次 `run` 之间还**夹了 `warning('on','all')` 恢复语句**（`tl_r12.m` 的 E 段之前），所以严格说也不是「连续两次裸 run」——**极简对照（只 run、不读状态、不恢复）未做**。



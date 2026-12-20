# S3 执行流水（append-only）

> 本文件只追加，不改写既有条目。每条含：时间（+08:00）、动作、实测证据、判定。
> 关联：`S3-dump-plan.md`（方案与前置自检）、`REPORT.md`（结论与修法路线）。

## 0. 判定口径（Leader 2026-12-09 01:23 修正后）

- **风险按「卷」判，不按时间窗判**：落在 `F:\软件开发\TensorLab\…` 下的产物（报告、探针输出、脚本产物）**没有截断风险**，不因「落在 23:53–01:19」作废；只有**经过 C: 落盘**的东西（`%TEMP%` 中间件、`.jiuwenswarm` 会话/DB、「先写 C: temp 再复制进项目」的两步操作）才是可疑对象。
- 据此：`.tmp\k13\s3\calibration_plain2.tsv` / `calibration_rev2b.tsv` 两轮**不作废**，降级为「第二次独立复现」；不再跑第三轮。
- 磁盘瘫痪窗口内的文件级度量（`REPORT.md` / `gaps.md` / `kernel-notes.md` 三元组）本身是在 F: 上量的，**有效**。

## 1. 构建前状态（2026-12-09 01:35 实测）

| 项 | 值 |
|---|---|
| `cargo`/`rustc` 进程 | 0 |
| C: 空闲 / F: 空闲 | 7.32 GB / 541.07 GB |
| `$env:TEMP` / `$env:TMP`（原值） | `f:\软件开发\UAVWAL~1\TMP_US~1`（已在 F:） |
| `third_party\runmat\runmat-vm\src\interpreter\runner.rs` | `92,170 B / 2,258 LF / 0 CR / 22C529FBBDF8B614EAE429E97196881DB5C4BE32035406890EAB07F213119C6A` |
| `.tmp\k13\s3\runner_patched.rs` | `93,650 B / 2,288 LF / 0 CR / 503C8A8E7AFBED4E9650F73C7985B7EF912E5620FC05CEB50CFAAA6661C18694` |
| `.tmp\k13\s3\runner.rs.before` | 与 `runner.rs` 同值（`22C529FB…`） |
| **`target\debug\tensorlab.exe`（构建前，时间线起点）** | **180,763,136 B / `C5CCBC18B0371D5D2CE92954580BA6234D35F992546BE832C07983697AB4D46E` / mtime 2026-12-09 01:10:15.682** |

`C5CCBC18…` = Leader 所指「失败路径修复」产物。**标注：本颗仅作时间线起点，回退重建后不得再被引用为 `C5CCBC18`（重建 ≠ 恢复字节）。**

## 2. 补丁入树（01:36:5x）

- `runner_patched.rs` → `runner.rs`，实测 `INSTALLED_BYTES=93650 INSTALLED_LF=2288 INSTALLED_SHA=503C8A8E7AFBED4E9650F73C7985B7EF912E5620FC05CEB50CFAAA6661C18694`（与 §14 预登记一致）。

## 3. 构建启动器：三次启动，前两次为**启动器故障**（零编译产物）

启动器 `.tmp\k13\s3\build_dump.ps1`（纯 ASCII，`LAUNCHER_NONASCII=0`），日志三分：`build_dump.log`（首行=环境自证）/ `build_dump.out.log` / `build_dump.err.log`，完成标记 `build_dump.done.txt`。

| 次 | 时间 | 现象（实测） | 确诊 | 处置 |
|---|---|---|---|---|
| 起 1 | 01:29:12 | `build_dump.log` 只有首行（210 B / 1 行）；`done.txt` 未生成；`cargo/rustc`=0；启动器 PID 已消失 | WMI detached 进程**不继承交互 PATH**，`Get-Command cargo` 返回空 → `$ErrorActionPreference='Stop'` 在取路径那行终止 | 改为显式 `%USERPROFILE%\.cargo\bin\cargo.exe` + 该目录前置进 `PATH`（rustc 可达） |
| 起 2 | 01:37:32 | cargo 起到 `Compiling runmat-value`（01:37:34），随即 `LAUNCHER_ERROR System.Management.Automation.RemoteException`、`EXIT=-1` | PS 5.1 把**原生 stderr 经 `*>&1` 重定向**成 `ErrorRecord`，遇 `Stop` 直接终止 run | 弃用管道重定向，改 `Start-Process -RedirectStandardOutput/-RedirectStandardError`（真 OS 句柄） |
| 起 3 | 01:40:30 | `cargo`+`rustc` 双进程存活，`build_dump.err.log` 被写锁（`ERR_LOCKED`） | 正常编译中 | 等待 |

**副作用核对**：起 1、起 2 均未写 `target\debug\tensorlab.exe`（04:xx 实测 mtime 仍为 `01:10:15.682`、大小 `180,763,136 B`）。未执行 `cargo clean`（Leader 改 3：先确诊再决定）。

环境自证（`build_dump.log` 首行原文）：

```
K13_S3_BUILD start=2026-12-09 01:37:32 TEMP=F:\软件开发\TensorLab\.tmp\tmp_build TMP=F:\软件开发\TensorLab\.tmp\tmp_build CWD=F:\软件开发\TensorLab PKG=tl-cli BIN=tensorlab PROFILE=debug JOBS=1 CARGO=C:\Users\admin\.cargo\bin\cargo.exe RUSTC_EXE=True
```

（起 3 同格式，`start=01:40:30` 前后。）

## 4. 协议修订（按 Leader 01:24 三项改动 + 一项补充）

1. **回退验证改为行为证据**（原方案只验源码 sha，属必要不充分）：回退重建后，同一格在 `K13_DUMP=1` 与不设两种条件下，stderr 中 `K13DUMP` 行数必须为 **0**、stderr 字节与 sha 两侧相同，且 stdout 仍等于四态基线。
   报告原句：「**源码 sha 回得去只是必要条件，不能证明 dump 已消失；回退生效由 on/off 行为闸门证明。**」
2. **全量槽位表**：D1 打的是 `function_registry.functions` 全量遍历（按 `FunctionId.0` 排序），不是只打被调函数；判「是否真全量」用可核对账（`full` 格 4 个含声明文件是否都在表内），缺项则补第二 dump 点，不靠推断。
3. **构建失败先确诊再决定是否 clean**：链接期 OOM / 盘写入错分开判；不先 `cargo clean -p`（坑 41）。
4. **`ss` / `Numerator`**：只顺带记录原文，不为它加实验，不碰 `TL-TREE-RED-TRIAGE`。
5. dump 开关判断不得依赖会影响执行的全局/时序状态（不在持锁/持借用期间打印后改变其生命周期）。

## 5. 进行中

- 起 3 构建进行中（`runmat_runtime` 单 crate 编译，`rustc` 单核推进，WS ≈ 4.3 GB）。构建完成后：采 `target\debug\tensorlab.exe` 三元组（诊断构建点）→ 拷到 `.tmp\k13\s3\dump\`（不进 `artifacts\`、不进台账）→ `-Tag dump -Dump` 13 格闸门 → `compare_dump.ps1` → 回退 → 回退重建 → 行为闸门。

## 6. 起 3 构建失败（2026-12-09 02:33:46，EXIT=101）——补丁类型错误，非环境

| 项 | 实测 |
|---|---|
| 完成标记 | `build_dump.done.txt` = `EXIT=101`；`build_dump.log` 尾行 `K13_S3_BUILD end=2026-12-09 02:33:46 EXIT=101` |
| 标准输出/错误 | `build_dump.out.log` = **0 B**（cargo 进度全走 stderr）；`build_dump.err.log` = 6,113 B |
| 失败原文 | `error[E0609]: no field '0' on type 'std::option::Option<SourceId>'` → `runner.rs:650:36` 与 `:681:44`；`error: could not compile 'runmat-vm' (lib) due to 2 previous errors` |
| 阶段 | 已过 `runmat-value / builtins / gc / plot / macros / hir / runtime / mir / accelerate / native-codegen / native-executor`，停在 `runmat-vm`（最后一个 runmat 侧 crate），**链接未开始** |
| 排除 | 无 OOM 迹象（无 Killed/分配失败）、无盘写入错（无 `No space`/`os error 112`）、C: 空闲 6.42 GB、`runmat_runtime` 已正常产出（其 `.rcgu.o` 231 只） |
| 处置 | **未执行 `cargo clean`**（坑 41 走法：先确诊，缓存未见残损） |

**根因**：`bytecode.source_id` 是 `Option<SourceId>`，补丁按 `SourceId` 写了 `k13_caller_sid.0`。

**二次插入险情（自查发现）**：重生成时 `$Src` 指向**已被改过**的 `runner.rs`，`ANCHOR1_OCC=1` 依旧成立，于是插入了第二份块 —— `DST_TABLE_MARKERS=2` 暴露了它。处置：先 `runner.rs.before` 回退（实测回位 `92,170 B / 2,258 LF / 22C529FB…`），再从干净源生成。

**修正后自检（全绿）**：`ANCHOR1_OCC=1 ANCHOR2_OCC=1 ROUNDTRIP_EQUAL_TO_SRC=True GLUE_BAD=0 DST_NONASCII=0 DST_TABLE_MARKERS=1 DST_CALL_MARKERS=1 DST_ENVCHECK=3 DELTA_BYTES=+1,605 DELTA_LF=+30`。

**修正后副本/入树三元组**：`93,775 B / 2,288 LF / 0 CR / BAFFD176CCE7BEAE8349DF1449EB4A1222429A967010054902DBFB03A0153BC5`（旧副本 `503C8A8E…` 作废，**不得再引用**）。

`target\debug\tensorlab.exe` 在失败构建前后未变：`180,763,136 B / C5CCBC18B0371D5D2CE92954580BA6234D35F992546BE832C07983697AB4D46E / mtime 01:10:15.682`。

## 7. 起 4 构建（修正补丁，2026-12-09 02:36:46 → 02:47）成功

| 项 | 实测 |
|---|---|
| 启动 | `WMI_RETURN=0 PID=14000`，`start=2026-12-09 02:36:46`（环境自证首行含 `TEMP/TMP=F:\软件开发\TensorLab\.tmp\tmp_build`） |
| 构建序列 | `runmat-value → builtins → gc → plot → macros → hir → runtime → mir → execute-artifact → accelerate → native-codegen → native-executor → **runmat-vm** → runmat-core → runmat-hir/… → tl-kernel → tl-toolbox → tl-interpreter → tl-commands → tl-cli` |
| 完成证据 | stderr 尾行 `Finished \`dev\` profile [unoptimized + debuginfo] target(s) in 10m 25s` |
| exe | `180,784,640 B / mtime 2026-12-09 02:47:06.349 / D0286B78EB3FF1E33A277DF22AFA59CD870A30748ED1705F6A84DAB15C27A91B` |
| **缺口** | **`EXIT=` 未取证**：`Start-Process -Wait` 在 cargo 退出后**挂住不返回**（launcher pid 14000 `02:56` 实测仍在、cpu 7 s），我手工 `Stop-Process` 并把该事实写入 `build_dump.done.txt`。**退出码只能由 `Finished` 行 + exe mtime 间接支撑，不能声称 EXIT=0。** |

## 8. dump 对账（02:56–02:57）

| 项 | 结果 |
|---|---|
| exe | `.tmp\k13\s3\dump\tensorlab-k13dump.exe`，`180,784,640 B / 02:47:06.349 / D0286B78…27A91B`（dump 专用，**不作基线/验收/证据/台账**） |
| 13 格 `-Tag dump -Dump` | 13/13 `exit=0`、`shaMatch=YES`，`GATE all_stdout_sha_match_baseline=True cells_compared=13` ⇒ **非干涉闸门通过**（dump 只写 stderr） |
| on/off 对照（同 exe 不设 `K13_DUMP`） | `min/k4/ord4z` → `dumpTable=0 dumpCall=0`、`shaMatch=YES` ⇒ **env 门控生效** |
| 去重后 `distinctCall` | 每格 1 条；k3/full 原始 CALL 2,001 行（迭代中反复调同一目标函数） |
| 产物 | `calibration_dump.tsv`、`calibration_dumpoff.tsv`、`out_dump\*\*.{stdout,stderr}.bin`、`compare_dump.tsv`、`slot_table_dump.tsv`（157 行 = 去重全量槽位表 + 调用表） |

**机制定稿见 `S3-findings.md`**：`min` 格 `unit=0 slot=2 intlinprog` × `unit=1 slot=2 fnA` × `CALL unit=0 id=2 local=true callee=intlinprog` ⇒ 跨单元 `FunctionId` 槽号复用、`local=true` 恒真 ⇒ 名字兜底与 `CallableFallbackPolicy::None` 都不介入 ⇒ 静默错调。`full` 因 `id=5` 在 unit=0 恰为目标函数而结果正确。

**旧口径证伪**：`predicted_fns.tsv` 的「按声明文件序推 `fnA` 序号」13/13 `idEqOrd=NO`，**作废**；槽位以 `slot_table_dump.tsv` 为准。

## 9. 回退（02:57:51，原子替换）与窗口移交

`revert_cert.txt`（1,093 B / LF 13 / CR 13 / `AFD601EEEA86BD8CDC52A372D68D5101A68C631CB34C89B6DAF3456D4D8370A9`）：

| 项 | 值 |
|---|---|
| 回退前 `runner.rs` | `93,775 B / 2,288 LF / 0 CR / BAFFD176…3BC5` |
| 临时件 `runner.rs.new`（rename 前） | `92,170 B / 2,258 LF / 0 CR / 22C529FB…3119C6A` |
| rename 后 `runner.rs` | `92,170 B / 2,258 LF / 0 CR / 22C529FB…3119C6A` |
| 与 `runner.rs.before` | **逐字节相同** |
| grep `K13_DUMP\|K13DUMP`（`third_party\runmat` 递归） | **HITS=0** |
| grep `k13_` | **HITS=0** |
| cargo/rustc | `CARGO_RUSTC_COUNT=0` @ `02:57:58.014` |

**移交**：回退后**未再构建**（Leader 裁决：同一源码不编两遍，干净基座归 runtime 的 FORMAT 构建）。`target\debug\tensorlab.exe` 此刻仍是**诊断构建产物** `D0286B78…`（含补丁），**不得引用为干净基座**；干净 exe 以 runtime 后续构建为准。

**行为级证据（`K13DUMP` 行为行数=0）** 只能在 runtime 的干净 exe 上测，届时报告须写明该 exe 的 bytes/sha256/mtime。**源码级四项与行为级是两条独立证据，不互相替代。**

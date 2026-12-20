# K13 / G5 —— 「文件名 vs 函数名」可见性：TL ↔ MATLAB R2026a 双侧真值矩阵

- 单据：`TL-L2-FILENAME-FUNC-VISIBILITY`（author: numeric-core-lead）
- 基线二进制（TL 侧全部数据均来自它）：
  `target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe`
  （180,750,848 B，mtime 2026-12-08 22:06:05.311）
- MATLAB：`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe`（**不是** `bin\matlab.exe`）
- 采集窗口：2026-12-09 04:01:37 – 04:06:52（各文件 mtime，见 §5）
- 口径：bytes = `[IO.File]::ReadAllBytes().Length`；sha256 = `Get-FileHash -Algorithm SHA256`；
  行号一律 **1-based**，工具依据见 §6。
- 说明：本文件**不写自身 sha**（写入即变，见 `REPORT.md` §15.12.3）；自身三元组由消息/台账给出。

---

## 1. 为什么要重做矩阵

Leader 03:58 给的第三把尺子是「`foo.m` = 首函数 `bar` + 次函数 `foo`，验 `foo` 不可见、`bar` 按文件名 `foo` 调用可用」。
**这把尺子在 MATLAB 里根本构造不出来**：R2026a 对该文件直接解析报错（§2.3）。因此本轮用两个**合法**样本重建矩阵，
并把「首函数 vs 文件名」这一格的结论从推断升级为双侧实测。

## 2. 四个最小样本（都在 `.tmp\k13\` 下，每目录一例，互不污染）

| 目录 | `.m` 文件 | 内容（逐字） |
|---|---|---|
| `g5e` | `zb_dup.m` 74 B | `function y = fnB(x)` → 调 `fnA(x)`；其后 local `function y = fnA(x)`，`y = x + 500` |
| `g5f` | `zzq.m` 37 B | 首函数 `function y = fnR(x)`，`y = x + 700`（文件名 ≠ 函数名，单函数） |
| `g5g` | `foo.m` 75 B | 首函数 `bar`（`x+700`），次函数 `foo`（`x+701`）——**MATLAB 判非法** |
| `g5h` | `zzw.m` 77 B | 首函数 `fnR2`（`x+800`），local `fnS2`（`x+801`）（文件名 ≠ 首函数名） |

### 2.1 g5e（`zb_dup.m`，文件名 ≠ 首函数名 `fnB`，内含 local `fnA`）

| 表达式 | MATLAB R2026a | TL C6BAF980 |
|---|---|---|
| `zb_dup(3)` | **503** | **`RunMat:FunctionNameMismatch`**：`Function source 'F:\…\g5e\zb_dup.m' does not define 'zb_dup'.` |
| `which('zb_dup')` | `F:\…\g5e\zb_dup.m` | `\\?\F:\…\g5e\zb_dup.m` |
| `exist('zb_dup')` | **2** | **2** |
| `fnB(3)` | `MATLAB:UndefinedFunction` | **503** |
| `fnA(3)` | `MATLAB:UndefinedFunction` | **503** |
| `which('fnB')` | 空 | `'fnB' not found.` |

### 2.2 g5h（`zzw.m`，首函数 `fnR2` + local `fnS2`）

| 表达式 | MATLAB R2026a | TL C6BAF980 |
|---|---|---|
| `zzw(3)` | **803**（按文件名跑首函数 `fnR2`） | **`RunMat:FunctionNameMismatch`**：`… 'zzw.m' does not define 'zzw'.` |
| `fnR2(3)` | `MATLAB:UndefinedFunction` | **803**（可见——应不可见） |
| `fnS2(3)` | `MATLAB:UndefinedFunction` | **804**（可见——应不可见） |

> 这一格是 Leader 要的「首函数」判据的执行版本：**首函数 `fnR2` 在 MATLAB 里同样不可见**。
> 也就是说 MATLAB 只有一道门——**文件名**；「首函数」不是可见性的来源，只是「按文件名调用时被执行的那个函数」。

### 2.3 g5g（`foo.m` = 首函数 `bar` + 次函数 `foo`）——MATLAB 判非法

MATLAB 侧（`ml_stdout.txt`）：
```
G_BEGIN
G_ERR_FOO MATLAB:mir_error_duplicate_function_name :: 错误: 文件: F:\…\g5g\foo.m 行: 5 列: 1
函数 'foo' 已在此作用域内声明。
G_CALL_BAR 0.0001220703125
G_WHICH_FOO F:\…\g5g\foo.m
G_WHICH_BAR D:\Program Files\MATLAB\R2026a\toolbox\matlab\graphics\graphics\specgraph\bar.m
G_EXIST_FOO 2
G_END
```
- `foo(3)` 在 MATLAB 里**无法得到值**：文件解析即报 `mir_error_duplicate_function_name`（行 5 列 1）——
  「次函数与文件名同名」在 MATLAB 是**语法级错误**，不是可见性差异。
- `bar(3)` 那行 `0.0001220703125` 不是我们的函数：`which('bar')` 命中 MATLAB 自带
  `graphics\specgraph\bar.m`（绘图函数），说明 `bar` 作为名字本身选得不好（撞内建）。
  ⇒ 该样本**作废，不作为任何结论的依据**。

TL 侧同一目录（`q_g_stdout.txt`）：
```
G_BEGIN
G_CALL_FOO 704
G_CALL_BAR 703
G_END
```
- `foo(3)` = **704** = `x+701` ⇒ **次函数 `foo` 抢占了文件条目**；
- `bar(3)` = **703** = `x+700` ⇒ 首函数按声明名也可见；
- 且 TL **接受了 MATLAB 判为非法的文件** ⇒ 这本身是一条独立的解析宽松差异（登记，不在本单修）。

## 3. 矩阵结论（三条，均为双侧实测）

1. **MATLAB 只认文件名**：`zb_dup(3)`=503、`zzw(3)`=803 都按文件名跑**首函数**；而声明名（首函数 `fnB`/`fnR2`、
   local `fnA`/`fnS2`）一律 `UndefinedFunction`。
2. **TL 有两处偏离，方向相反**：
   - **偏离 A（过宽）**：声明名对全部函数开放——首函数与 local 都成了外部可调用名（`fnB`/`fnA`→503、`fnR2`→803、`fnS2`→804）。
   - **偏离 B（过严）**：文件入口按名字硬校验——文件名 ≠ 首函数名时**拒绝执行**（`RunMat:FunctionNameMismatch`），
     而 MATLAB 允许并执行首函数。**这是本单此前没识别出的第二条缺陷**。
3. **Leader 预设的验收判据「修后 `zb_dup(3)==503` 原样保持」在 TL 基线上不成立**：基线此刻给的是
   `FunctionNameMismatch`。这条判据得改成「修后 `zb_dup(3)` 必须从**报错**变为 **503**」（对齐 MATLAB），
   即本单必须**同时**处理偏离 B，只治偏离 A 会留下 `zb_dup(3)` 仍不可用。

## 4. 与 Leader 03:58 三条附条件的逐条对照

| Leader 要求 | 本轮结论 |
|---|---|
| ① 判据是「且」不是「或」：首函数 **且** 文件名==函数名 才进 `names` | **两条件都不适用**：MATLAB 侧实测首函数声明名 **也不可见**（§2.2）。正确门只有「名字==文件名」。此点与我上一轮设计（首函数 AND 文件名同名）**冲突**，按团队规则原样上报，不自行和解。 |
| ② 先 dump `names` 里 `zb_dup` 与 `fnB` 的 `FunctionId`，确认两个不同 id；同 id 则改「只删键不删 id」 | **该前提不成立**：`names` 里**没有 `zb_dup` 键**。静态面：全树 `FunctionRegistry::names` 写点只有 4 处（§5.2），全部以 `display_name` 或 qualified 别名为键，**无任何代码把文件 stem 写成键**；而 `zb_dup` 不是任何函数的 `display_name`。行为面：`zb_dup(3)` 报的是**文件加载器**的错误（`run.rs:264-275`），不是 `names` 命中。⇒「同 id 两键」情形不存在，无需 id dump。 |
| ③ 加尺子：`foo.m`=首函数 `bar`+次函数 `foo`，验 `foo` 不可见、`bar` 按文件名可用 | **尺子作废**：MATLAB 对 `foo.m` 直接报 `mir_error_duplicate_function_name`（§2.3）。替代尺子 = g5h（§2.2），且它证明的比原尺子更强：首函数声明名也不可见。 |

## 5. 证据清单

### 5.1 原始输出（`bytes | sha256 | mtime`，均在 `F:\软件开发\TensorLab\.tmp\k13\` 下）

| 文件 | bytes | sha256 | mtime |
|---|---|---|---|
| `g5e\q_e_stdout.txt` | 205 | `CEE34E2A06DB53CF5F863CE0DE426A4738FF53852A28E5B45FC8925A93CDEFB3` | 04:01:37.155 |
| `g5e\q_e_stderr.txt` | 15 | `AFCE1E5E9CE770BFE5345EE931B2A2B2ED1B3094D5A6E371B5450B969DF39DD0` | 04:01:37.217 |
| `g5e\ml_qe_stdout.txt` | 88 | `1965878E4D377217CE5D784572E9929FF6AC8B27780D03E19AE25097395CBE65` | 04:06:43.218 |
| `g5e\ml_qe_stderr.txt` | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 04:06:35.398 |
| `g5e\q_e2_tl_stdout.txt` | 64 | `8C1BA7CBEABD0CDDB94405ABC51CF3C30BEF39220F841A5F5A69C6BBD1E4374B` | 04:03:25.359 |
| `g5e\q_e2_tl_stderr.txt` | 15 | `7564BA175F65E0515D2D55D06BB4DF58720BA4BBFC8BAF2AE8B5219F1738534E` | 04:03:25.405 |
| `g5e\ml_qe2_stdout.txt` | 251 | `6622882715D871AFB6ECEF6F0C67B47FAADF200BF473A7D2B62664CFB13306D5` | 04:06:52.086 |
| `g5e\ml_qe2_stderr.txt` | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 04:06:44.944 |
| `g5f\q_f_stdout.txt` | 156 | `E6095686D432E81C4A9E784D94325546F26755E46B946EE795BE13B795343933` | 04:01:38.939 |
| `g5f\q_f_stderr.txt` | 13 | `76BCB20334AF8DDF1768B56D15B5217DED420B1C313971C09893D9BA6B42DD6E` | 04:01:38.947 |
| `g5g\q_g_stdout.txt` | 44 | `A68B11298BB21F14E4BA6F527EFE0F32BEF156841D0E22969D3839E27EA6FC5B` | 04:01:39.900 |
| `g5g\q_g_stderr.txt` | 13 | `E5A56166B0435CD1746FCAAF593B373AE9FE500A4E5A89FE68FA4C550ACF9007` | 04:01:39.910 |
| `g5g\ml_stdout.txt` | 385 | `A71F7A6A650DFD5BC9389582476F1DCFBB113BD17C1C0D7471902194ED5B68D2` | 04:02:40.905 |
| `g5g\ml_stderr.txt` | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 04:02:28.155 |
| `g5h\q_h_tl_stdout.txt` | 173 | `DCFC679226757D3291FF64117D6915D49F127F15144A05EEE37C2C267E1C9019` | 04:03:27.496 |
| `g5h\q_h_tl_stderr.txt` | 13 | `948A2A2ABD558DFEEBAFC46CD45CF6E585C3A520A604E739C8CA66485BC0D692` | 04:03:27.502 |
| `g5h\ml_stdout.txt` | 256 | `90BE3262A62B878ADF3D01BD167B2F827C566186E4F49D63E50426A9AB52A0CE` | 04:03:36.394 |
| `g5h\ml_stderr.txt` | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 04:03:28.223 |
| `g5c\zz_call_fnb_stderr.txt` | 229 | `422F6E4A558A0C6F89227EA87813D0BCD318937293EF64FF76ABA50299133D55` | 04:01:41.012 |

TL 侧退出码（`Start-Process -PassThru` 的 `.ExitCode`，非 `%ERRORLEVEL%`）：
`g5e/q_e=0`、`g5e/q_e2=0`、`g5f/q_f=0`、`g5g/q_g=0`、`g5h/q_h=0`、`g5c/zz_call_fnb=**1**`。
MATLAB 侧 bat 退出码：`g5g=0`、`g5h=0`、`g5e=0`。

> `g5c/zz_call_fnb` 退出码 1 + stdout 0 B + stderr 229 B（`does not define 'zb_dup'`）——
> 即 `zb_dup(3)` 在**只有 `zb_dup.m` + `zz_vis_probe.m`** 的干净目录里也一样被拒（`g5c` 目录清单见 `k13-census.md` 同批记录）。

### 5.2 `FunctionRegistry::names` 的全部生产态写点（`grep` 结果，1-based）

| 位置 | 写入的键 | 是否可能产生 `zb_dup` 这样的文件名键 |
|---|---|---|
| `runmat-vm\src\bytecode\program.rs:145` | `function.display_name` | 否（`display_name` 来自源码声明） |
| `runmat-vm\src\bytecode\program.rs:181`（`insert_replacing_name`） | `function.display_name` | 否 |
| `runmat-core\src\session\run.rs:243` | 调用方传入的 `name`（qualified）→ 该文件 leaf 函数的 id | 否（仅当 `name` 能在该文件内解析出 leaf 时才插） |
| `runmat-core\src\session\compile.rs:1209` / `:1211` | `name_remaps` 里的键（源自上面的 `display_name`/qualified） | 否 |

⇒ 结论：**没有任何代码把「文件 stem」写进 `names`**；`zb_dup` 从未成为 `names` 的键。
`zb_dup(3)` 的解析路径是「文件名 → 找文件 → 编译该文件 → 在该文件的 registry 里按名字找函数」，
最后一步失败即报 `FunctionNameMismatch`（`runmat-core\src\session\run.rs:264-275`，identifier 在 `:273`）。

## 6. 行号口径与工具依据

- 本文所有 `file:line` 为 **1-based 绝对行号**，工具 = `read_file`（返回带绝对行号）与 `Select-String`
  （`.LineNumber`）。本轮实测对照：`Select-String` 命中 `kernel-notes.md` 的 `### 坑 62` 在 **905**，
  `### 坑 63` 在 **912**，与 `read_file` 绝对行号一致。
- 因此**撤回**我上一轮「`grep` 工具是 0-based、需要 +1」的假设；platform-eng-lead 04:00 的勘误
  （`grep -n` 与 `read_file` 同为 1-based）成立，我此前报的 897/898 差异来自两次读取之间文件已被他人
  在上方插入 8 行，不是工具基准差。

## 7. 未取证 / 待验（不写成结论）

1. `names` 内 `zb_dup`/`fnB` 的**字面 `FunctionId` 数值**仍未 dump —— 需要 instrumentation 构建（构建窗口未开）。
   但 §4-② 已证明该 dump 对本单判据**不是必要证据**（`zb_dup` 根本不在 `names` 里）；若 Leader 仍要数值，
   放到窗口内一并做。
2. 同一目录里 sibling `.m` 互相并入时，**同名函数去重**（`compile.rs:360 apply_function_precedence`）与
   §2.3 的 704/703 先后顺序之间的确切关系，只做了行为观察，未做单点溯源。
3. 文件入口「回落首函数」的候选实现点已定位（`run.rs:264-275`），但**未编译验证**，见 `k13-patch-plan.md`。

---

## 8. 运行形态与命令原文（platform-eng-lead 要求「核不动就不收」的那一层）

### 8.1 TL 侧（全部数据同一个 exe，同一次会话内采集）

- 程序：`F:\软件开发\TensorLab\target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe`
  `[IO.File]::ReadAllBytes().Length` = **180,750,848**（本轮脚本内实测打印 `EXE_BYTES=180750848`）
- 启动方式（每个探针**独立进程**，非同一进程串跑）：
  `Start-Process -FilePath <exe> -ArgumentList @('run','<probe>.m') -WorkingDirectory <该目录> -NoNewWindow -Wait -PassThru
   -RedirectStandardOutput <probe>_tl_stdout.txt -RedirectStandardError <probe>_tl_stderr.txt`
- 退出码来源：`$pr.ExitCode`（`Start-Process -PassThru` 的进程对象），**不是** `%ERRORLEVEL%`，未写进任何文件。
- 环境：`TEMP`=`TMP`=`F:\软件开发\TensorLab\.tmp\tmp`（脚本内打印实际值 `TEMP=F:\软件开发\TensorLab\.tmp\tmp`）；日志全部落 F:。
- 目录布局：**每个样本独占一个目录**，目录内只有「被测 `.m` + 探针脚本」（干净布局），互相不污染。
- 唯一例外并已标注：`g5d\` 是早期一次**混合布局**试验（多探针同目录），
  其中 `p_val` 的 `zb_dup` 报未定义是当时 `zb_dup.m` **尚未拷入该目录**造成（操作失误，已核），
  `g5d` 数据**不作为任何结论依据**，结论一律取 `g5e/g5f/g5g/g5h/g5i` 的干净布局。

### 8.2 MATLAB 侧（**每个样本一次冷启动**，`-batch`，单实例串行）

统一 bat 模板（逐字，路径用 `%~dp0` 避免 CJK 解析问题）：
```
@echo off
cd /d "%~dp0"
if not exist "%~dp0tmp" mkdir "%~dp0tmp"
set TMP=%~dp0tmp
set TEMP=%~dp0tmp
"D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" -batch "<脚本名>" > "%~dp0ml_stdout.txt" 2> "%~dp0ml_stderr.txt"
```
- 解释器：`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe`（**未使用** `bin\matlab.exe` 提权 stub）。
- 启动形态：`-batch "<script>"`（无 `-nodesktop`/`-nodisplay`/`-r` 组合），**每次一个新进程**（冷启动），
  同一目录若跑两个脚本则 bat 内是**两条独立命令行**（两个进程，互不共享 workspace）。
- 工作目录：`cd /d "%~dp0"`（= 该样本目录本身），脚本以**名字**调用（`-batch "q_e3"`），由 cwd 解析。
- `TMP`/`TEMP` 指向 `%~dp0tmp`（F: 卷），输出重定向到 `%~dp0ml_stdout.txt` / `ml_stderr.txt`。
- 调用外层：`Start-Process -FilePath 'cmd.exe' -ArgumentList @('/c', <bat 绝对路径>) -NoNewWindow -Wait -PassThru`，取 `.ExitCode`。
- bat 三元组（bytes / sha256）：
  `g5e\run_ml.bat` 343 B / `ACF4556D443EDF47ED8BB1864A0F877A9C4C2A21036FDAFFBB03A88361DE375E`；
  `g5g\run_ml.bat` 219 B / `C7F039B87BAF6C871B4EF34DDEB6C358E0850B097647E52A8F7B97B9CF6F5ADA`；
  `g5h\run_ml.bat` 214 B / `1E82CABFB101E030F59AC02BF40851DC830BCDE7FA946E7ED6A39E06B95D9E43`；
  `g5e\run_ml3.bat` 223 B / `2578CF5F47C315B457632F1526ED891181388A9C58480A86D9CF4F509647BCDF`；
  `g5h\run_ml3.bat` 223 B / `DE5FA59C83E2E0A3FD2125C8C4B8B677FB69621DA7B2876EB83806B8341099E0`；
  `g5i\run_ml.bat` 214 B / `7811862BB8B6F3A5B2C4A180A8E7054EEBD314464DBDDD32324D92B277522BC6`。

### 8.3 §9 / §10 新增原始输出三元组

| 文件 | bytes | sha256 | mtime |
|---|---|---|---|
| `g5e\q_e3.m` | 731 | `4BB4BA837884A15579AADA0CBA15CCA14419481CED5328C6D014DC65F0D8526B` | 04:13:15.238 |
| `g5e\q_e3_tl_stdout.txt` | 331 | `B74694A327F3D23557AF8620B7C76358ED83CB5D23FAE2D907606FBA1BE33F73` | 04:14:51.570 |
| `g5e\q_e3_tl_stderr.txt` | 16 | `B9266BCE52A6562998E634C90379CEDC0ACD84B79D7F4B7C18A464B793F310C8` | 04:14:51.575 |
| `g5e\ml_qe3_stdout.txt` | 381 | `A8B01A779B8F94A024EB13EE797909235CEC343BB3887A1911DD19793CC05BB8` | 04:15:37.566 |
| `g5e\ml_qe3_stderr.txt` | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 04:15:29.777 |
| `g5h\q_h3.m` | 728 | `734AA2D77202C8429476F72A438D2DF5ECFFE1F9FA95A9B3FFFACA5502AD6CBA` | 04:13:15.810 |
| `g5h\q_h3_tl_stdout.txt` | 324 | `15A65FFD306F46CCB6672AE3FF7C2B33E102D02BB2D5ECFCBD752077894EBBA2` | 04:15:15.822 |
| `g5h\q_h3_tl_stderr.txt` | 16 | `07FE01904C6B94BCF0C4355FD0EDD4E8EE47954763BCB46C89116B7908023D43` | 04:15:15.826 |
| `g5h\ml_qh3_stdout.txt` | 380 | `A7B797FAEF85BC2E3AA2C5F1DDDB0B74283916F625713F845BFD9C20A7B00EBD` | 04:15:47.444 |
| `g5h\ml_qh3_stderr.txt` | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 04:15:39.859 |
| `g5i\other.m` | 40 | `A6BD56407422EF34A6C97598A5D8190D2F0B66F6CBE914E788C2A38CD6A6C664` | 04:12:18.517 |
| `g5i\q_i.m` | 309 | `EEA476576C6191F8CEA4E3C96D8561AF4D1569F9FA2D8CED2D42CD3774469BC9` | 04:12:19.024 |
| `g5i\zb_dup.m` | 74 | `6ABFC881A9D6E5AFFF367A2D5E6D802D611C21DFC191D262D93A18281845A344` | 03:35:12.391（复用 g5c 原件） |
| `g5i\q_i_tl_stdout.txt` | 115 | `0A83F6019383DBEF98A0B4CDBCF71A3B0F1FCF55FE8CAA8F387D1D78103BCB49` | 04:15:29.343 |
| `g5i\q_i_tl_stderr.txt` | 16 | `BB0E663D7043581BF9D3193BCE50F6B6F2B0EA8C4BE861BFAAE470F081DD594E` | 04:15:29.347 |
| `g5i\ml_stdout.txt` | 117 | `1C3B9153C9533DA349C465FA3E9B736CFD7C4DDF85E82819C1EC4010019F0BBF` | 04:15:57.818 |
| `g5i\ml_stderr.txt` | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 04:15:49.928 |

TL 侧退出码：`g5e/q_e3=0`、`g5h/q_h3=0`、`g5i/q_i=0`；MATLAB bat 退出码：三目录均 `0`。

## 9. 六入口 × 四列矩阵（**改前**，干净布局，Leader 04:10 要求的表）

| 入口 | 侧 | `which` | `exist` | `feval` | 直调 |
|---|---|---|---|---|---|
| `zb_dup`（g5e） | MATLAB | `F:\…\g5e\zb_dup.m` | 2 | **503** | **503** |
| `zb_dup`（g5e） | TL | `\\?\F:\…\g5e\zb_dup.m` | 2 | **`RunMat:FunctionNameMismatch`** | **`RunMat:FunctionNameMismatch`** |
| `fnB`（g5e 内声明） | MATLAB | 空 | 0 | `MATLAB:UndefinedFunction` | `MATLAB:UndefinedFunction` |
| `fnB`（g5e 内声明） | TL | `'fnB' not found.` | **0** | **503** | **503** |
| `fnA`（g5e 内 local） | MATLAB | 空 | 0 | `MATLAB:UndefinedFunction` | `MATLAB:UndefinedFunction` |
| `fnA`（g5e 内 local） | TL | `'fnA' not found.` | **0** | **503** | **503** |
| `zzw`（g5h） | MATLAB | `F:\…\g5h\zzw.m` | 2 | **803** | **803** |
| `zzw`（g5h） | TL | `\\?\F:\…\g5h\zzw.m` | 2 | **`RunMat:FunctionNameMismatch`** | **`RunMat:FunctionNameMismatch`** |
| `fnR2`（g5h 首函数） | MATLAB | 空 | 0 | `MATLAB:UndefinedFunction` | `MATLAB:UndefinedFunction` |
| `fnR2`（g5h 首函数） | TL | `'fnR2' not found.` | **0** | **803** | **803** |
| `fnS2`（g5h local） | MATLAB | 空 | 0 | `MATLAB:UndefinedFunction` | `MATLAB:UndefinedFunction` |
| `fnS2`（g5h local） | TL | `'fnS2' not found.` | **0** | **804** | **804** |

读表要点（三条，都可复核）：
1. **TL 同进程两套真相**：`exist('fnB')`=**0** 且 `which('fnB')`=not found，同一进程里 `feval('fnB')` 却**返回 503**。
   即「名字是否存在」走文件/目录目录，而「能不能调」走另一张表（`FunctionRegistry::names`）。这一条独立成立，与本单修法无关。
2. **`which` 的路径形态**：TL 恒带 `\\?\` 前缀（`\\?\F:\…`），MATLAB 不带。属展示层差异，本单不动，只登记。
3. 首函数与 local 在本矩阵里**没有任何区别**（`fnR2` 与 `fnS2` 同为 803/804，`fnB` 与 `fnA` 同为 503）——
   这是「首函数条件不存在」的最直接证据（Leader 04:10 已据此撤回该并列项）。

## 10. B1 掩盖 B2 的实证（`g5i`）——**方向与 Leader 原推断不同，需更正**

布局：`g5i\` = `zb_dup.m`（同 g5e，首函数 `fnB` + local `fnA`）+ `other.m`（`function y = zb_dup(x); y = x + 900;`）+ `q_i.m`。

| 侧 | `zb_dup(3)` | `which('zb_dup')` | `exist('zb_dup')` |
|---|---|---|---|
| MATLAB R2026a | **503**（按文件名执行 `fnB`→`fnA`=x+500） | `F:\…\g5i\zb_dup.m` | 2 |
| TL C6BAF980 | **903**（执行了 `other.m` 里同名声明 `zb_dup`=x+900） | `\\?\F:\…\g5i\zb_dup.m` | 2 |

结论：**B1 确实能掩盖 B2，但机制是「names 里的同名键把文件入口整个顶掉」**——
`which`/`exist` 都指向 `zb_dup.m`，实际执行的是**另一个文件的函数**（903 vs MATLAB 的 503）。
即：只要有任意同目录 `.m` 声明了与文件名同名的函数，B2 的 `FunctionNameMismatch` 就永远不会出现，
而且**会静默执行错函数**。这比「碰巧命中 fnB」更严重：不是碰巧对上，是**错绑**。

**对 Leader 04:10 推断的更正（必须写清）**：Leader 说「`g5b` 布局下 `zb_dup(3)` 得 503，是因为同目录 `.m` 把 `fnB` 写进了 `names`」——
`g5b` 的 503 是 **MATLAB** 给的（`mlb_stdout.txt` 的 `RB_VALUE 503`）；**TL 侧从未在 `zb_dup(3)` 上给出 503**，
TL 在 `g5b` 那次运行直接失败（`Error: undefined variable 'lastwarn'`，退出码 1，stdout 0 B）。
TL 侧出现 503 的是 `feval('fnA')`/`fnA(3)`/`fnB(3)`（声明名路径），不是文件入口。
所以「B1 掩盖 B2」的实证要换成 `g5i` 这张表（同一 exe、同一次会话、双侧同目录）。

**验收含义（与 Leader 04:10 一致）**：必须**干净布局**做判决格；
且「修后 `zb_dup(3)`=503」这一格在 `g5i` 这类污染布局下会变成 903 而不是 503——
修后应两者都对齐：干净布局 503、污染布局也 503（因为 MATLAB 在污染布局下仍给 503）。

---

## 11. **高危清单（Leader 04:21 指定：单独列，不埋进 B1/B2）** —— 静默错绑：`which`/`exist` 说 A，实际执行 B

### 11.1 三者不一致的原文（同一进程、同一目录、同一 exe）

`g5i` 目录 = `zb_dup.m`（74 B，首函数 `fnB`→`fnA`=x+500）+ `other.m`（40 B，`function y = zb_dup(x); y = x + 900;`）+ `q_i.m`。

TL C6BAF980 的 `q_i_tl_stdout.txt`（115 B）原文：
```
I_BEGIN
I_CALL_ZBDUP 903
I_W_ZBDUP \\?\F:\软件开发\TensorLab\.tmp\k13\g5i\zb_dup.m
I_X_ZBDUP 2
I_X_FNB 0
I_END
```
MATLAB R2026a 的 `ml_stdout.txt`（117 B）原文：
```
I_BEGIN
I_CALL_ZBDUP 503
I_W_ZBDUP F:\软件开发\TensorLab\.tmp\k13\g5i\zb_dup.m
I_X_ZBDUP 2
I_X_FNB 0
I_END
```
把三列并排：

| 观察面 | 指向 | MATLAB | TL |
|---|---|---|---|
| `which('zb_dup')` | `zb_dup.m` | `zb_dup.m` | `zb_dup.m`（带 `\\?\` 前缀，展示层差异） |
| `exist('zb_dup')` | 存在（2） | `2` | `2` |
| **实际执行体** | ? | `zb_dup.m` 的 `fnB`⇒`fnA`=**503** | **`other.m` 的 `zb_dup`=903** |

### 11.2 为什么这是最高危一类

- 它**不报错、不 warning**，返回值形态完全合法（`903` 是个正常数字）；
- `which`/`exist` 两个自省接口**都指向正确文件**，用户自查得到的结论是「我做对了」；
- 只有在**同时掌握 MATLAB 真值**时才能发现差异 ⇒ 从 TL 外部不可自证。
- 与「显式报错」（如 B2 的 `FunctionNameMismatch`）相比，显式报错至少不产生错答案。
⇒ 结论：**静默错误 > 显式报错**，本格必须进最终报告高危清单，修后须以 `g5i` 判决（=503，且修后若变 Mismatch 亦判失败）。

### 11.3 附：同进程「两套真相」（Leader 要求加粗单列）

**TL 在 `g5e` 布局下：`exist('fnB')` = `0`（说「不存在」），而同一进程 `feval('fnB',3)` = `503`（能调到）。**
原文（`q_e3_tl_stdout.txt`）：
```
M_FNB_FEVAL 503
M_W_FNB 'fnB' not found.
M_X_FNB 0
```
即：**名字存在性判据（`which`/`exist`，走文件目录）与可调用性判据（`feval`/直调，走 `FunctionRegistry::names`）互不一致。**
这正是本单判据要收的唯一一处门（「文件名」），也是「两级判据」最直接的书面证据。

# 全量 `cargo test -p tl-commands` 实测裁定（2026-12-09 05:0x）

- 产出人：platform-eng-lead（门禁/验收角色，非当事人）
- 性质：**实测级（D6）**。所有数字均来自本轮真实命令输出，无一处推断补全。
- 触发：team-leader 04:34 指令「全量跑完即报，并判断是否另有 kalman 红」。

---

## §1 命令与三元组

| 项 | 值 |
|---|---|
| 命令原文 | `cargo test -p tl-commands -j 2 --no-fail-fast` |
| 发起时刻 | `2026-12-09 04:34:05.246` |
| CWD | `F:\软件开发\TensorLab` |
| cargo | `C:\Users\admin\.cargo\bin\cargo.exe`（不在 PATH） |
| 结束 | `2026-12-09 05:02:36.291` |
| `EXIT` | **101** |
| `ELAPSED_SEC` | **1710.7**（28 min 30.7 s） |
| 日志 | `raw\PEL_CARGO_FULL_TLCOMMANDS.out.txt` |
| 日志 bytes | **12,642** |
| 日志 LF / CR / 口径B | **276 / 276 / 276**，末字节 `0x0A` |
| 日志 sha256 | `38B8EC44263F56DDCCF847B0DA307761552332CF6FB68C659982AF682639036F` |
| meta | `raw\PEL_CARGO_FULL_TLCOMMANDS.meta.txt` 309 B / `9A8C9D96C3CBB29101C7EFDA59E4B5B7DB3181A1B2D56AC1DC21CACEFBD91525` |

`--no-fail-fast` 为本次显式新增（meta 内 `NOTE=` 已记理由：默认 fail-fast 会在第一个失败 test bin 处停，无法回答「是否另有红」）。

**build 窗口状态**：取证时 `Get-Process cargo,rustc` 返回空（进程数 0）⇒ 窗口已关闭，取 sha 合纪律。

**树稳定性旁证（无并发改源污染）**：`crates\tl-commands\src\lib.rs` mtime `2026-12-03 22:03:11.687`、`tests\adversarial.rs` `2026-12-08 20:29:28.926`、`tests\engine_contract.rs` `2026-12-03 22:03:11.754` —— **全部早于 04:34:05 起跑**。即本次结果对应一颗稳定树。

---

## §2 逐 target 结果（7 个 test bin 全部产出 `test result:`，无一缺失）

| # | target（日志行号） | passed | failed | result | 耗时 |
|---|---|---|---|---|---|
| 1 | `--lib` `Running unittests src\lib.rs`（:96） | 10 | **1** | **FAILED** | 105.93 s |
| 2 | `--test adversarial`（:133） | 6 | **5** | **FAILED** | 146.28 s |
| 3 | `--test engine_contract`（:196） | 19 | **1** | **FAILED** | 65.79 s |
| 4 | `--test jit_tiering`（:239） | 2 | 0 | ok | 6.51 s |
| 5 | `--test sicpvt`（:247） | 1 | 0 | ok | 18.84 s |
| 6 | `--test timeout_stop`（:254） | 3 | 0 | ok | 0.58 s |
| 7 | `Doc-tests tl_commands`（:263） | 0 | 0 | ok | 0.00 s |
| | **合计** | **41** | **7** | 3 targets failed | — |

`error: 3 targets failed:` / `-p tl-commands --lib` / `-p tl-commands --test adversarial` / `-p tl-commands --test engine_contract`。

**结论①：没有 kalman 红。** 7 条失败里 kalman 相关 **0 条**。

---

## §3 adversarial 的 5 红：**全部是老红，零新增零修复**

| 测试 | 位置 | panic 原文 |
|---|---|---|
| `batch_optimizers_track_a_second_target` | `adversarial.rs:50:5` | `batch optimizers: unexpected error: Some("minus: array sizes are not compatible for broadcasting: broadcast: non-singleton dimension mismatch (dimension 1: 2 vs 3)")` |
| `anti_cheat_two_inputs_change_outputs` | `adversarial.rs:866:5` | `freqs must depend on the system` |
| `fmincon_rejects_scalar_and_handles_infeasible_constraints` | `adversarial.rs:78:5` | `fmincon infeasible x1: expected -0.5 卤 0.01, got 0` |
| `c2d_d2c_d2d_degenerate_cases` | `adversarial.rs:78:5` | `c2d den2: expected -1.80952 卤 0.0001, got -1.809675` |
| `signal_degenerate_and_anti_cheat_cases` | `adversarial.rs:78:5` | `freqs second system: expected 0.89443 卤 0.00001, got 0.19612` |

> 注：上面 3 处 `卤` 是日志被 PowerShell 控制台以 GBK 落盘时对 `±`（U+00B1）的替换结果，**原文即如此**，不是我改的。引用时以日志为准。

**与 12-08 记录逐条比对**：`docs\review\2026-12-08-failed-run-vars-binding\REPORT.md:299` 列的正是同 5 条，且期望值/实得值**逐字相同**（`-1.80952 ± 0.0001, got -1.809675`、`-0.5 ± 0.01, got 0`、`0.89443 ± 1e-5, got 0.19612`、`minus … 2 vs 3`、`freqs must depend on the system`）。
⇒ **12-08 → 12-09 这一夜：0 修复、0 新增。**

**可并项**：`anti_cheat_two_inputs_change_outputs`(`:866` `freqs must depend on the system`) 与 `signal_degenerate_and_anti_cheat_cases`(`:78` `freqs second system: … got 0.19612`) **同源**——都是 `freqs` 不随输入系统变化，可并为一条 `freqs` 缺陷，不必记两条。

---

## §4 另外 2 红是同一根因，且是一条**此前无任何台账登记**的「树本身红」

### §4.1 两条 panic 文本逐字相同

- `--lib`：`tests::demo_reports_have_expected_shape` panicked at `crates\tl-commands\src\lib.rs:474:13`
  → `demo signal_toolbox failed: Some("band edges must lie between 0 and fs/2")`
- `engine_contract`：`all_demos_run_without_errors` panicked at `crates\tl-commands\tests\engine_contract.rs:433:17`
  → `demo \`signal_toolbox\` failed: Some("band edges must lie between 0 and fs/2")`
  （伴随 `:491:10 demo sweep panicked: Any { .. }`）

### §4.2 实测级复现（不是从测试日志推断）

拿 FINAL-REGATE **基座冻结副本** `target\artifacts\tensorlab-fmt3-B3569631-20261209-031823.exe` 直接跑：

```
CMD_EXE   = target\artifacts\tensorlab-fmt3-B3569631-20261209-031823.exe
CMD_ARGS  = run "demos\signal_toolbox.m"
CWD       = F:\软件开发\TensorLab
EXIT_CODE = 1
STDOUT    = 8 行，全部正常
            xcorr peak = 44.0
            dct/idct roundtrip err = 8.88e-16
            convn 3x3 sum = 20.0
            freqs |H(1j)| = 0.0995
            upfirdn = 1.0 3.0 5.0 3.0
            pspectrum peak f = 5.0 p = 0.5000
            czt(4) |y1| = 0.0000
            goertzel bin 6 |Y| = 16.0000
STDERR    = Error: band edges must lie between 0 and fs/2
            [VM 3369.0 ms]
```

证据：`raw\PEL_DEMO_SIGNAL_TOOLBOX.out.txt` **591 B** / `A67F841CF987CF5FE4717BD3BB2974ABDB04755DBCF6D4E8100C44C02D09CCDE`。
⇒ demo 在 `:50` 处**确定性失败**，`exit 1`；前 8 个函数全部正常。这是可重复的实测红，非偶发。

### §4.3 根因（源码级，可指行）

- 失败语句：`demos\signal_toolbox.m:50`
  `[nk, Wn, beta, ftype] = kaiserord([0 0.2 0.3 1], [1 0], [0.01 0.001], 2);`
  —— **旧版 band-edge 写法：4 条频带边（含 `0` 与 Nyquist 端点 `1`），对应 2 个频带。**
- 校验实现：`toolbox\signal\kaiserord.m`
  - `:35` `fr(kp) = f(kp) / (fs / 2);` ⇒ `fs=2` 时 `fr = [0 0.2 0.3 1]`
  - `:38` `if fr(kp) < 0 || ~(fr(kp) < 1)` ⇒ 末项 `fr=1` 时 `~(1<1)=true` ⇒ `:39` 抛 `signal:kaiserord:InvalidRange`
- 文件 mtime：`demos\signal_toolbox.m` = **2026-10-17 14:07:37**（1,489 B / `AF0FB5C7E6B968B33671056C732F74614FD0500E2C24398EC83031C2C5BC0700`，本轮全程未动）；`toolbox\signal\kaiserord.m` = **2026-12-07 05:02:27**。

### §4.4 当时已实测过「旧写法会红」，但 demo 没跟着迁

- `docs\review\2026-12-07-case-set-approved-edits.md:45`：
  > （对照）旧写法 `kaiserord([0 0.4 0.5 1],a,dev,2)` → **报错** `signal:kaiserord:InvalidRange`（含 0 端点非法）
- 同文件 `:42`：`kaiserord([0 0.5 1],a,dev,2)` → 报错 `InvalidRange`
- 同文件 `:165` 早已写下反向风险提示：
  > `kaiserord` 8/8 PASS 是"当前实现已达"的状态…若该 `.m` 被回退，8/8 会掉回去

**即：12-07 迁的是 `kaiserord.m` 的入参约定（band edges → transition edges + 严格范围校验），`demos\signal_toolbox.m` 的调用**没有同步**。demo 断言从此持续红，直到 12-09 05:02 这次全量测试第一次把它照出来。**

### §4.5 归属判定

- **不是 FORMAT 改动引入**：`demos\signal_toolbox.m` 自 10-17 未动，`kaiserord.m` 自 12-07 未动，均早于本轮任何工作。
- **不是本轮任何成员引入**：相关源码 mtime 全部早于 04:34:05 起跑。
- **是「约定迁移未同步调用方」的漂移**，属 L7 toolbox 层（`kaiserord.m` 与 `demos/` 均在 toolbox 管辖），修法有二：
  1. 改 demo 输入为新约定（过渡带 2 边，如 `kaiserord([0.2 0.3],[1 0],[0.01 0.001],2)`）；
  2. 放宽 `kaiserord.m:38` 的 `~(fr<1)` 为允许 `fr == 1`（Nyquist 端点合法）。
  **两条都要动实现/规格，须由 toolbox 层或 Leader 裁决，platform 不选边、不改实现。**

---

## §5 对 FINAL-REGATE 的影响

1. **FORMAT 42 格 0 fail 与这条红并存不矛盾** —— 42 格不覆盖 demo 断言，两者不是同一把尺子。
2. **但「demo 全绿」这句话现在不成立**，且它从来就不成立（自 12-07）。今后凡引用 demo 相关结论，必须挂限定：
   > `signal_toolbox` demo 当前红，`run` 退出码 1，根因为 `kaiserord` 约定迁移未同步 demo（12-07 起）。
3. **建议登记入册**（平台侧不自行占号，请 Leader 定号或允许我按「当前最大 + 1」立号）：
   一条 = 「12-07 `kaiserord` 入参约定迁移未同步 `demos\signal_toolbox.m`，导致 `demo_reports_have_expected_shape` 与 `all_demos_run_without_errors` 双双红，且自 12-07 起无台账登记」。
4. **段 A 可启动**：build 锁已释放，无 cargo/rustc 进程。

---

## §6 证据清单（本轮新增落盘）

| 文件 | bytes | sha256 |
|---|---|---|
| `raw\PEL_CARGO_FULL_TLCOMMANDS.out.txt` | 12,642 | `38B8EC44263F56DDCCF847B0DA307761552332CF6FB68C659982AF682639036F` |
| `raw\PEL_CARGO_FULL_TLCOMMANDS.meta.txt` | 309 | `9A8C9D96C3CBB29101C7EFDA59E4B5B7DB3181A1B2D56AC1DC21CACEFBD91525` |
| `raw\PEL_DEMO_SIGNAL_TOOLBOX.out.txt` | 591 | `A67F841CF987CF5FE4717BD3BB2974ABDB04755DBCF6D4E8100C44C02D09CCDE` |
| `raw\PEL_CARGO_ANTICHEAT_KALMAN_2.out.txt`（前一轮定向 2） | 5,155 | 见该文件 meta |

---

## §7 `kaiserord` 争端：MATLAB R2026a 实测裁定（**D6 实测级**，2026-12-09 05:14）

> 背景：§4 给出两条修法（改 demo / 放宽 `kaiserord.m:38`）。Leader 05:08 指出**两者都缺同一前提**——
> `kaiserord([0 0.2 0.3 1], …)` 在 MATLAB R2026a 下到底报不报错。本节即该前提的实测答案。

### §7.1 环境与三元组

| 项 | 值 |
|---|---|
| MATLAB | `D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe` |
| 版本原文 | `26.1.0.3203278 (R2026a)` |
| 调用形态 | `-batch "<脚本名>"`，`WorkingDirectory` = `raw\` |
| 探针 1 | `raw\probe_kaiserord_demo_input.m`，1,523 B |
| 探针 1 输出 | `raw\PEL_MATLAB_KAISERORD_DEMO_INPUT.out.txt` **1,297 B** / `34B944EBC82D1F80489A2CC65A7BD6981B0AD6B132019FF5981BF929E617A216` / `EXIT_CODE=0` / 10.25 s |
| 探针 2 | `raw\probe_kaiserord_endpoints.m`，1,011 B |
| 探针 2 输出 | `raw\PEL_MATLAB_KAISERORD_ENDPOINTS.out.txt` **1,217 B** / `C19ADDEDEA368B20966DFE6F6CEF543B5CE9B2CDFEF3FD84927D1EF87E9479E5` / `EXIT_CODE=0` |

MATLAB 进程本身 `EXIT_CODE=0`（探针内部用 `try/catch` 捕获，不靠进程退出码判红绿——避免与坑 67 同型错误）。

### §7.2 探针 1：demo 现行输入 + 两种对照输入

| 用例 | 输入 | MATLAB 结果 |
|---|---|---|
| **A = `demos\signal_toolbox.m:50` 现行写法** | `f=[0 0.2 0.3 1], a=[1 0], dev=[0.01 0.001], fs=2` | **`STATUS=ERROR`**，`IDENTIFIER=signal:kaiserord:InvalidRange`，`MESSAGE=频带边缘频率必须介于 0 和采样频率 Fs 的一半之间。` |
| B = 2 边过渡带写法 | `f=[0.2 0.3], a=[1 0], dev=[0.01 0.001], fs=2` | `STATUS=OK`；`n=73`、`Wn=0.25`、`beta=5.65326`、`ftype=low` |
| C = 12-07 台账对照写法 | `f=[0 0.4 0.5 1], …` | `STATUS=ERROR`，同 identifier、同 message |

> B 的 `n=73 / beta=5.65326` 与 `docs\review\2026-12-07-case-set-approved-edits.md:37`（`f=[0.4 0.5]` → `n=73`、`beta=5.6532600000000004`）**一致**（同为过渡带宽度 0.1 的同类解），互为旁证。

### §7.3 探针 2：0 端点 vs Nyquist 端点，分离判据

全部使用 **2 条边**（长度合法，排除 `InvalidDimensionsLengthF` 干扰，只暴露范围判据）：

| 用例 | 输入 | MATLAB 结果 |
|---|---|---|
| D | `f=[0 0.5]` | **`STATUS=OK`**，`n=15`、`Wn=0.25`、`beta=5.65326` |
| E | `f=[0.5 1]` | **`STATUS=ERROR`**（InvalidRange） |
| F | `f=[0.2 1]` | **`STATUS=ERROR`**（InvalidRange） |
| G | `f=[0 1]` | **`STATUS=ERROR`**（InvalidRange） |
| H | `f=[0.2 0.5]` | `STATUS=OK`，`n=25`、`Wn=0.35` |

**⇒ MATLAB 的边界规律（实测）：`f == 0` 合法；`f == fs/2`（Nyquist）非法。**

### §7.4 裁定

1. **MATLAB 也报错 ⇒ demo 是错的，不是 TL 偏差。** 修法**唯一**指向「改 demo」，`kaiserord.m:38` **不得改**（改了反而偏离 MATLAB）。
2. **TL 实现无偏差，且边界行为与 MATLAB 逐点吻合**：
   - `kaiserord.m:38` `if fr(kp) < 0 || ~(fr(kp) < 1)`
     - `fr=0` ⇒ `0<0` 假、`~(0<1)` 假 ⇒ **放行**（= MATLAB D 合法）✔
     - `fr=1` ⇒ `~(1<1)` 真 ⇒ **拒绝**（= MATLAB E/F/G 非法）✔
     - `fr<0` ⇒ 拒绝（MATLAB 亦拒绝负值，见 `2026-12-07-case-set-approved-edits.md:45` 同族记录）
   - identifier `signal:kaiserord:InvalidRange` 与 MATLAB **逐字相同**；message 语义相同（TL 英文、MATLAB 本地化中文）。
3. **12-07 台账「含 0 端点非法」的措辞与本次实测不符**：MATLAB 对 `f=[0 0.5]` 是 **OK**。那次对照用例是 `[0 0.4 0.5 1]`（**同时含 0 与 Nyquist，且 4 边**），当时把红归因到「0 端点」是**未分离变量的推断**。本次用 2 边逐端点分离后，真因是 **Nyquist 端点**（及/或边数）。

### §7.5 修法建议（仅陈述方向，不代改）

`demos\signal_toolbox.m:50` 改为 **2 边过渡带**写法即可，例如：

```matlab
% 原：kaiserord([0 0.2 0.3 1], [1 0], [0.01 0.001], 2)
[nk, Wn, beta, ftype] = kaiserord([0.2 0.3], [1 0], [0.01 0.001], 2);
```

并同步修改 `:51` 的打印（`nk` 由 4 边解的语义变为 2 边解，值会变：MATLAB 侧该输入 `n=73`）。**具体改成什么由 toolbox 层定，platform 不改 demo。**

---

## §8 追问一：这 2 红为什么此前台账里没有（**门禁覆盖缺口，已定位到证据**）

**答案：不是判据错，是覆盖没到——这两个 target 在 12-08 那轮从未被执行。**

### §8.1 实测证据（逐个 log 的 target 覆盖对账）

| log | 实际执行的 target | 含 `unittests src\lib.rs`（`tl-commands --lib`）？ | 含 `Running tests\engine_contract.rs`？ |
|---|---|---|---|
| `2026-12-08-failed-run-vars-binding\test_adversarial.log` | 只有 `Running tests\adversarial.rs` | **否** | **否** |
| `2026-12-08-failed-run-vars-binding\test_adversarial_fix4.log` | 只有 `Running tests\adversarial.rs` | **否** | **否** |
| `2026-12-08-failed-run-vars-binding\test_tl_kernel.log` | `& $CargoExe test -j 1 -p tl-kernel` ⇒ 只跑 **另一个 crate**（`tl_kernel-*.exe` + 5 个 tl-kernel test bin） | **否**（该 log 里的 `unittests src\lib.rs` 是 `tl_kernel-9feaf9ed783b48a9.exe`，不是 `tl_commands-*`） | **否** |

### §8.2 缺口本质

- 12-08 那轮跑的是 `cargo test -p tl-commands --test adversarial <单测名>` 形态（**定向单 target**），以及 `-p tl-kernel`（**另一个 crate**）。
- 两红所在的 target（`tl-commands --lib`、`tl-commands --test engine_contract`）**从未进入执行范围**。
- 因此台账如实记录了「已跑 target 的红」，却**必然漏掉「未跑 target 的红」**——台账没有说谎，是**覆盖面本身不完整**。
- `tl-commands` 全 target 的第一次执行 = 本轮 04:34:05（7 个 test bin 全跑）。
- 更外层：`cargo test -p tl-commands` 仍只是**一个 crate**；**全仓 `--workspace` 从未跑过**，同类盲区可能更大（本轮不展开，登记为缺口）。

### §8.3 应加的门禁判据（针对「怎么漏的」，不是针对这条 test）

1. **target 清单对账**：每次门禁必须同时登记「框架声明的 target 全量清单（本次 7 个）」与「实际执行到的 target 清单」，两者不等即判 **`COVERAGE_INCOMPLETE`**，**不得**把「跑过的都绿」写成「全绿」。
2. **禁止用定向单测结论代表 target 结论**：`--test adversarial <名字>` 的绿只覆盖该名字，不得上推为 `--test adversarial` 绿，更不得上推为 `cargo test -p tl-commands` 绿。
3. **crate 级与 workspace 级分开记**：`-p X` 的结论不得写成「全仓绿」。
4. 与 §0.5b `check_case_count.ps1` 同族（那条管「跑了但可能空跑」，本条管「压根没跑」）。**建议把本条也做成可执行判定件**：解析 log 的 `Running ...` 行集合，与 `cargo test --no-run --message-format=json` 声明的 target 集合求差集，非空即 FAIL。

---

## §9 追问二：还有几个 demo 处于「约定已迁、调用方未迁」（**全量实测**）

**做法**：用基座冻结副本 `B3569631…` 对 `demos\*.m` **全部**逐个 `run "<文件>"`，逐个记 `EXIT_CODE` / `HAS_EXITED` / `ELAPSED_SEC` / 字节数 / mtime / sha256。

**结果：10 个 demo 中 9 个 `EXIT_CODE=0`，只有 `signal_toolbox.m` = `1`。**

| demo | EXIT_CODE | elapsed | stdout B | stderr B | mtime |
|---|---|---|---|---|---|
| `control_demo.m` | 0 | 18.13 s | 331 | 16 | 2026-10-17 14:05:38 |
| `fft_demo.m` | 0 | 0.35 s | 31 | 13 | 2026-10-15 20:08:03 |
| `hello_world.m` | 0 | 0.34 s | 77 | 13 | 2026-10-23 16:05:47 |
| `image_toolbox.m` | 0 | 15.51 s | 257 | 16 | 2026-10-17 20:34:53 |
| `matrix_ops.m` | 0 | 0.36 s | 602 | 13 | 2026-10-16 00:05:28 |
| `optim_demo.m` | 0 | 29.89 s | 322 | 16 | 2026-10-17 14:02:45 |
| `plot_demo.m` | 0 | 0.33 s | 19 | 13 | 2026-10-15 20:08:03 |
| **`signal_toolbox.m`** | **1** | 3.56 s | 206 | **61** | 2026-10-17 14:07:37 |
| `solve_demo.m` | 0 | 0.32 s | 168 | 13 | 2026-10-15 20:08:03 |
| `stats_toolbox.m` | 0 | 1.27 s | 247 | 14 | 2026-10-17 14:02:35 |

- 证据：`docs\review\2026-12-09-final-regate\raw\PEL_ALL_DEMOS_RUN.txt` **1,981 B** / `8190F9691F333DD7610318B2D9326E001B2257BDC3ADBD2B3E1C182AB78A19AF`
- 采样时刻 `2026-12-09 05:09:10.056`，基座 `B356963109DF5F2197FFBF0AA12103B99364EB4079D6FB2A74987AD3E625A929` / 180,759,040 B
- 所有 demo 的 stderr 都含 `[VM <name> ms]`（坑 54，非确定性），**只有 `signal_toolbox` 的 stderr 多出一行真错误**。
- **结论**：demo 侧的「约定已迁、调用方未迁」**当前只此 1 例**。`signal_toolbox.m` 是 10 个 demo 里**唯一**晚于 `kaiserord.m`（12-07）之前就没再动过的那个—— 它恰好是唯一调用 `kaiserord` 的 demo，故成为唯一受害者。

---

## §10 修法锁定后的**双向对拍**（Leader 05:15 要求的验收前置，**已实测**）

> Leader 原话：「只改 demo 不比 `n`，等于没验收。」本节即该对拍。

**输入（拟采用的 2 边过渡带写法）**：`kaiserord([0.2 0.3], [1 0], [0.01 0.001], 2)`

| 输出量 | **TL**（基座 `B3569631…`） | **MATLAB R2026a** | 结论 |
|---|---|---|---|
| `n` | **73** | **73** | **相同** |
| `Wn` | **0.25** | **0.25** | **相同** |
| `beta` | **5.6532600000000004** | **5.6532600000000004** | **逐位相同（17 位有效数字全同）** |
| `ftype` | **low** | **low** | **相同** |

- TL 侧命令：`<基座 exe> run "docs\review\2026-12-09-kalman-disambig\raw\probe_kaiserord_crosscheck.m"`，`EXIT_CODE=0`，stdout 5 行，stderr 仅 `[VM 437.0 ms]`（坑 54）；证据 `raw\PEL_TL_KAISERORD_CROSSCHECK.out.txt` **394 B** / `27FF94E426D5B28BAAF458693DE32146B5D6B873C116CCF05413AA55D0261425`
- MATLAB 侧：`-batch "probe_kaiserord_crosscheck_ml"`，`EXIT_CODE=0`，stderr 0 B；证据 `raw\PEL_MATLAB_KAISERORD_CROSSCHECK.out.txt` **429 B** / `FDEE30BF55FB01EF8A1A1C2597882463BDF3DA795FB7512742BE37AD161E7C3C`
- 两侧均用 `%.17g` 打印（`:math` 全精度），**不是 5 位 `%g`**，避免"看起来一样但不同"。

**⇒ 改 demo 到该输入后，TL 与 MATLAB 在 `n`/`Wn`/`beta`/`ftype` 四项上逐位一致，具备验收条件。`kaiserord.m` 一个字不用改。**

---

## §11 12-07 台账扩大复核：还有没有别的结论依赖「含 0 端点非法」？

**方法**：扫描 `docs\review\` 下全部 `2026-12-07-*.md`（**77 个文件**），检索 `0 端点` / `含 0` / `端点非法`。

**命中仅 2 处**：

| 位置 | 原文 | 是否依赖该错误前提 |
|---|---|---|
| `2026-12-07-case-set-approved-edits.md:45` | 「（对照）旧写法 `kaiserord([0 0.4 0.5 1],a,dev,2)` → 报错 `signal:kaiserord:InvalidRange`（含 0 端点非法）」 | **是**——但这是被推翻的那句本身，已在 §7.4 更正 |
| `2026-12-07-case-set-drift.md:74` | 「`f` 由 `[0 0.4 0.5 1]`（**含 0 与 1 端点**，长度 = `2*numel(A)`）改为 `[0.4 0.5]`（过渡带边界，长度要求变为 `2*length(A)-2`）」 | **否**——这是对**输入形态**的中性描述（陈述"该向量含哪两个端点"），不是"端点非法"的因果结论；且其结论（长度要求 `2*length(A)-2`）经本次实测**成立**（B/D/H 三例 2 边输入均 OK） |

**⇒ 经查无其他依赖。** 另核 `docs\gaps.md:144`（K45）：该条只登记 4 处「都拒绝但 identifier 不同」，**不含任何端点合法性主张**，不受影响。

**唯一残留**：`case-set-approved-edits.md:45` 的括号注已被推翻，但**按纯追加纪律我不回写原句**——该文件非我独占持笔，建议由其作者追加一行勘误，或由 Leader 指派。本报告即该结论的权威更正出处。

---

## §12 `COVERAGE_INCOMPLETE`：全仓 target 盲区量化（**已出数字，未跑全量**）

### §12.1 声明全集（`cargo metadata --no-deps --format-version 1`，**1.57 s，不编译**）

| 项 | 数 |
|---|---|
| workspace members（本地包） | **14** |
| target 总数 | **43** |
| 其中 `test = true`（可被 `cargo test` 执行） | **42** |
| 其余 1 个 | `tl-desktop / tl_desktop_lib`（`staticlib+cdylib+rlib`，`test=false`） |

按包：`tl-kernel` 19、`tl-commands` 6、`tl-desktop` 3、`tl-cli` 2、`tl-mcp-server` 2、`xtask` 2、其余 8 个包各 1。

证据：`docs\review\2026-12-09-final-regate\raw\CARGO_METADATA_TARGETS.json` **32,238 B** / `6C787B469FFE635F77ABECD5E4D7BD73A631B0CB6A6CEE0871883231BEDAD2D0`。

> **为什么不按 Leader 原提的 `cargo test --workspace --no-run --message-format=json`**：`--no-run` **仍然会编译**（它只跳过运行、不跳过构建）。参照坑 66 实测：单个 `-p runmat-runtime` 的 test 目标 **51.4 min 未完成**。全 workspace `--no-run` 会长时间独占 build 目录锁，直接把段 A 堵死。`cargo metadata` 给出的是**同一份 target 声明清单**（来自 manifest），零编译、1.57 s，足以完成"先出差集数字"这一步。**若 Leader 仍要与编译器实际产物核对，那一步须单开窗口，不与段 A 并行。**

### §12.2 差集（对 `docs\` 下 430 个 `*.log/*.txt/*.jsonl` 做 `Running …` 行扫描，其中 18 个含 `Running`）

| 项 | 数 |
|---|---|
| 声明 `test=true` 的 target | **42** |
| **有留存执行证据** | **13** |
| **无留存执行证据** | **29** |

**13 个有证据的**：`tl-commands` 全部 6 个（lib + 5 个 test）｜`tl-kernel` 5 个（`tl_kernel` lib、`cancel_single_statement_loop`、`classdef_path`、`k13_isolation_canary`、`k13_toolbox_control_canary`、`p1_6_interrupt_handle`——共 6 项计数见下）｜`tl-cli` 的 `cli` test。

**29 个无留存执行证据的（盲区清单）**：

- `tl-kernel` 的 **14 个 test**：`kernel_canaries`、`k2_scalar_colon`、`k13_toolbox_image_canary`、`k13_toolbox_signal_canary`、`k28_continue_semantics`、`k36_classdef_canary`、`k41_anonymous_multioutput`、`k44_arity`、`mex_probe`、`no_fake_echo_semantics`、`printf_format_g`、`roots_cubic`、`workspace_persistence`（+ 上列缺项）
- **10 个库的 unit test**：`tl-types`、`tl-parser`、`tl-interpreter`、`tl-jit`、`tl-linalg`、`tl-mesh`、`tl-mex`、`tl-toolbox`、`tl-desktop`(lib)、以及 `tl-kernel` 之外各 crate 的 `--lib`
- **3 个集成 test**：`tl-desktop/gui_smoke`、`tl-mcp-server/mcp_stdio`、`xtask/layers`
- **3 个 bin 的 unit test**：`tl-cli/tensorlab`、`tl-desktop/tensorlab-desktop`、`tl-mcp-server/tl-mcp-server`、`xtask/xtask`

### §12.3 必须写死的限定语

> **「无留存执行证据」≠「从未被执行」。** 日志可能已被清理、或跑在未留痕的终端里。本节的准确表述是：
> **在 `docs\` 现存 430 个日志文件中找不到这 29 个 target 的执行痕迹。**
> 若要断言「从未执行」，须另有完整的历史执行台账——现行仓库不提供，故**不得**写成「29 个从未跑过」。

### §12.4 判据（可执行，建议与 §8.3 合并落地）

`COVERAGE_INCOMPLETE` 判定件应做三件事：
1. `cargo metadata --no-deps` 取声明集（1.57 s）；
2. 扫本次门禁日志的 `Running …` 行，取实跑集；
3. **声明集 − 实跑集 ≠ ∅ ⇒ `COVERAGE_INCOMPLETE`（exit 1）**，并列出缺失 target。

**这条不依赖历史日志**——它只判「本次门禁是否覆盖了本次声明的全部 target」，是可重复、可自动化、无歧义的。

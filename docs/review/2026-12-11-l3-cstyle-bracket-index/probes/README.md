# 复跑集（`TL-L3-CSTYLE-BRACKET-INDEX`）——只落盘，未编译、未跑任何 exe

> 状态：**待窗号**。本目录下列文件均由本回合纯写盘产生，未起 `rustc`、未执行任何 `tensorlab*.exe` 或 `MATLAB.exe`、未写 `target\`、未改源码、未碰 `tests\` 与任何尺子。
> 既有捕获（13 格 ML / r11）是从上一单目录 **复制**过来的，不是重跑。

## 1. 文件

| 文件 | 作用 | bytes / LF / CR / sha256 |
|---|---|---|
| `cases\b01..b13.m` | 主集 13 格（与 `2026-12-11-l3-cell-bracket-postfix\cases\` 逐字节相同） | 100–129 B，逐件 sha 见上一单 `REPORT.md` §6 |
| `cases\c01.m` | `{[1] [2]}` —— 期望**合法 1×2** | 131 / `750eb8e8b6ef543ef5b3ec47587a298cd0c6671a472c84ec066313382f35249f` |
| `cases\c02.m` | `{[1][2]}` —— 期望**解析期拒绝** | 102 / `45c188e75817d2f3a3c05a1d43a64bb50e4bdf08d8ead3194f2519ca74eb1601` |
| `cases\c03.m` | `{1 [2]}` —— 期望**合法 1×2**（与 b02 逐字节同 `87330462…f368c`） | 129 / `8733046222eef10d12ed02a7931546eda1148b628a6daafb59e78b9c99e0d238` |
| `cases\p01.m` | **仪器自检（CONTROL）**：`y = x(false);` 包在 `try/catch` 内 —— 运行期错误，期望 `catch` **捕获并打印** `ERRID=` | 115 / `6bd7bcb70f0c44540f2faabb51325a37a161b993ed30be6737398af534473ead` |
| `cases\p02.m` | **转变证明（TRANSITION）**：`y = {1}[2];` —— 改前打印 `ERRID=`（运行期），改后必须**不打印**且 `EXIT != 0`（解析期） | 94 / `0981622e5646f06af48ebe47f0e313547779505a519039eca187242cf9c7e0c8` |
| `RUN-ML.ps1` | MATLAB 跑批（UTF-8 捕获、ASCII 暂存 `F:\tl_tmp\cellbr`、落 `EXITS-ml.tsv`） | 1,725 / `6bd90cc1…d1e5f` |
| `RUN-TL.ps1` | TL 跑批（`run <file> -TimeoutMs 90000`、落 `EXITS-<tag>.tsv`） | 1,496 / `017434426…db0a995` |
| `GEN-EXPECT.ps1` | 从 MATLAB 捕获**推导**期望表（`LEGAL` / `PARSE_REJECT`），不手写 | 1,389 / LF 24 / CR 0 / `6e73a4f8b934e3c4e17ddc60ac0a3fa12a988fb6d72314a4fad63c7ac4df4592` |
| `CHECK-CSTYLE.ps1` | 机器判定 + `EXPECT_N`/`ACTUAL_N` + 阳性对照门 + 转变门（`-PreTag`）+ **崩溃排除门** | 9,396 / LF 176 / CR 0 / `5556db84168b896d83dd33c92545bbedfbc9c4579a7971d0187a4e42c762bc5a` |
| `SELFTEST-CHECK.ps1` | **机检门自检**：10 个合成场景，逐条断言 `CHECK-CSTYLE.ps1` 会在该拒绝时拒绝（不跑 exe、不编译、不写 `target\`） | 4,120 / LF 72 / CR 0 / `d8fa6c3fdade266cf1c9bfa091e2a8ca4931c0fcfb2993a835fcb388e32966b4` |
| `EXPECT-ACTUAL.md` | 开工前两列快照（一格一行，人读用；验收以 `raw\CHECK-<tag>.tsv` 为准） | 1,861 / LF 24 / CR 0 / `0c21266f6d36445e22d012f1c2300f19e51ddc21a3552572893a5f913dbc218a` |
| `raw\` | 54 件既有捕获（13 格 × ml/r11 的 out+err，加两张 EXITS 表），**复制自上一单** | — |

## 2. 判据（机器可判，不靠人读）

```
PARSE_REJECT : ERRID_PRINTED = 0  AND  EXIT != 0  AND  stdout 中不含 'ERRID='
LEGAL        : EXIT == 0  AND  ERRID_PRINTED = 0  AND  数值序列 == MATLAB 的数值序列
CONTROL (p01): ERRID_PRINTED = 1                     <-- 证明 try/catch 探针本身还活着
TRANSITION(p02): PRE(PreTag) ERRID_PRINTED = 1  AND  POST(Tag) ERRID_PRINTED = 0
             AND POST EXIT != 0  AND  POST EXIT == PRE EXIT   <-- 变化发生了
NOT-CRASH (p02 POST): POST EXIT not in crash set  AND  stderr 定位到 '['
             （行 2 列 10，或 position 13/14 —— 由 cases\p02.m 派生）
             AND stderr 含 parse|syntax|unexpected 标记        <-- 变化是解析期，不是崩溃
```
每行输出 `case / set / expect / exit / errid_printed / actual / verdict` 七列，写 `raw\CHECK-<tag>.tsv`；
末尾输出 `EXPECT_N(main) / ACTUAL_N(main) / EXPECT_N(extra) / ACTUAL_N(extra) / CONTROL_PASS=n/n / TRANSITION_PASS=n/n / PROBE_BROKEN / TRANSITION_FAILED / RESULT`。

**fail-closed 三处**：
1. 缺 `EXITS-*.tsv` 或某格 `.out.bin` ⇒ `ERROR` + exit 2，**不 SKIP**；
2. 缺 `EXPECT-CSTYLE.tsv` ⇒ `ERROR`（必须先生成），不猜期望；
3. **阳性对照未打印 `ERRID` ⇒ `PROBE_BROKEN=1` + exit 1**，整个批次判不通过——因为「没打印」既可能是「解析期拒绝成立」，也可能是「catch 已死」，两者必须靠 p01 分开；
4. **缺 p02 的 PRE 捕获（`raw\p02_<PreTag>.out.bin` / `EXITS-<PreTag>.tsv`）⇒ `ERROR` + exit 2**，不许用「改前反正会打 ERRID」的常识替代捕获；
5. **p02 没完成转变 ⇒ `TRANSITION_FAILED=1` + exit 1**，整个批次判不通过——此时「十格不打印」可能只是「本来就不打印」，与本次改动无关；
6. **p02 POST 命中崩溃码 ⇒ `CRASH_NOT_PARSE=1` + exit 1**。`101` / `3221225477`(0xC0000005) / `3221226505`(0xC0000409) / `3221225725`(栈溢出) / `3221221571` / `-1073741819` / `-1073741571` / `-1073740791` 全部视为**崩溃而非解析期拒绝**——「无 `ERRID` + exit≠0」段错误同样满足，绝不能记成改对了；
7. **p02 POST 的 stderr 没把 `[` 钉住（既无行/列也无 position 偏移、或偏移不等于派生值、或缺 parse 标记）⇒ `PARSE_TEXT_UNVERIFIED=1` + exit 1**，且**不自动放宽判据**，只报原文给 Leader 校准。

## 3. 阳性对照为什么这样写（p01 = 仪器，p02 = 变化）

`p01.m` 用 `x = [1 2]; y = x(false);`——这是**运行期**错误，必定落在 `catch` 里、必定打印 `ERRID=`。
判据只要求 `ERRID_PRINTED=1`，**不绑定具体 id**：首跑后若 id 与我预期不同（例如不是 `RunMat:UnsupportedIndexType`），只更新注释与真值记录，**不改判据**。
这样「改后 TL 十格不打印 `ERRID`」才是有效证据，而不是探针坏掉的假象。

**p02 为什么不能照 Leader 举的例子写**（实测反驳，非偏好）：
Leader 06:05 举例 `x = [1 2]; y = x[2]` 作为「改前打印 `ERRID`」的转变格。但 r11 实跑捕获证明它**不打印**：

```
raw\b12_r11.out.bin  2 B   stdout = "2"          （b12.m 正文与范例逐字相同）
raw\b12_r11.err.bin 13 B   仅 "[VM 28.0 ms]" 一行
EXITS-r11.tsv: b12  0
```

原因：`[1 2]` 被 TL 正确解析成 1×2 向量，`x[2]` 命中真实元素 ⇒ **静默算出 2、exit 0**，连运行期错误都不是。用这格做转变证明会得到 `PRE ERRID_PRINTED=0`，`TRANSITION_FAILED` 恒真，判据失效。

真正「改前打 `ERRID`」的形态是 b01/b03/b06 那类（cell 内 `[` 被吞成后缀索引 ⇒ 落到索引越界/非张量切片）：
- `b01_r11`：stdout 28 B `ERRID=RunMat:SliceNonTensor`，exit 1；
- `b03_r11`：stdout 30 B `ERRID=RunMat:IndexOutOfBounds`，exit 1；
- `b06_r11`：stdout 28 B `ERRID=RunMat:SliceNonTensor`，exit 1。

故 `p02.m` 取 `y = {1}[2];`：改前命中 `RunMat:SliceNonTensor`（有 `ERRID`），改后应为解析期拒绝（无 `ERRID`、`EXIT != 0`）。
**PRE 一份必须真跑 r11 锚 `tensorlab-DC88B52C.exe` 取得**，不许用 b01 的捕获冒充（文件名不同即不同事实来源）；`b12` 的静默结论只作「为什么不能选它」的说明，不进判据。

## 4. 跑法（窗关后，按 Leader 给的窗号）

```
powershell -NoProfile -ExecutionPolicy Bypass -File RUN-ML.ps1  -CaseDir cases -RawDir raw -MatlabExe "<matlab win64 path>" -Stage F:\tl_tmp\cellbr
powershell -NoProfile -ExecutionPolicy Bypass -File RUN-TL.ps1  -CaseDir cases -RawDir raw -Exe "<r10 E223E4F4>"  -Tag r10
powershell -NoProfile -ExecutionPolicy Bypass -File RUN-TL.ps1  -CaseDir cases -RawDir raw -Exe "<r11 DC88B52C>"  -Tag r11
powershell -NoProfile -ExecutionPolicy Bypass -File RUN-TL.ps1  -CaseDir cases -RawDir raw -Exe "<new exe>"        -Tag new
powershell -NoProfile -ExecutionPolicy Bypass -File GEN-EXPECT.ps1 -RawDir raw
powershell -NoProfile -ExecutionPolicy Bypass -File CHECK-CSTYLE.ps1 -RawDir raw -Tag new -PreTag r11
```

期望值（卡 r1）：`AGREE_OK=3`（b02/b04/b09）+ 解析期拒绝 10（其余十格）；`c01/c03` 合法、`c02` 拒绝；`p01` 必须 `ERRID_PRINTED=1`；`p02` 必须 `PRE=1 / POST=0 / POST EXIT!=0`。
回归门另跑 K85 的 18 格 IMAG + guard 4 格，三方对照，**逐格零变化**。

## 3.1 第三条（Leader 06:10）：崩溃不能冒充解析期

`POST ERRID=0 AND POST EXIT!=0` 单独成立时，**段错误也满足**。补三条后，p02 的 POST 必须同时把 `[` 钉住：

| 子条件 | 派生方式 | 违反时 |
|---|---|---|
| `POST EXIT == PRE EXIT`（同为 1） | 两次捕获的 `EXITS-*.tsv` | `TRANSITION_FAILED=1` |
| `POST EXIT` 不在崩溃码集合（101 / 3221225477 / 3221226505 / 3221225725 / 3221221571 / -1073741819 / -1073741571 / -1073740791） | 硬编码表 + 逐条枚举 | `CRASH_NOT_PARSE=1` |
| stderr 定位 `[`（`line 2 column 10` 或 `position 13/14`）+ 含 parse 标记 | **从 `cases\p02.m` 现算**（行 2 / 列 10 / 偏移 13–14） | `PARSE_TEXT_UNVERIFIED=1` |

**可判性事实（已实测，不是推测）**：TL 的解析期错误在 stderr 上**只有 position、没有行列号**，实测原文
`Error: Syntax error at position 8: Invalid token: ''' (found: ''')`
与 `runmat-parser\src\error.rs:9-24` 的 `Display`（`Syntax error at position {}: {}`）一致。所以本门接受 `position` 偏移形式作为等价证据；若某条错误由 `From<String>` 构造（`error.rs:28-37` 把 `position` 设 0），会被判 `PARSE_TEXT_UNVERIFIED`（阻塞，**不是**放行）。

## 3.2 机检门自身的自检

`SELFTEST-CHECK.ps1` 用合成捕获跑 10 个场景，验证门**在该拒时拒**：偏移 / 行列表述 / 1 基偏移 → `PASS`；崩溃 101、访问违例 → `CRASH_NOT_PARSE`；无定位、偏移不等 → `PARSE_TEXT_UNVERIFIED`；改后仍打 `ERRID`、exit 不一致 → `TRANSITION_FAILED`；对照死掉 → `PROBE_BROKEN`。
实跑：`SELFTEST=PASS  scenarios=10  failures=0`（exit 0）。不跑 exe、不编译、不写 `target\`。
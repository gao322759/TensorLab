# `TL-L2-BASE-API-LASTWARN-NARGIN` —— 改前取证（pre-evidence，双侧实测）

- 单据：`TL-L2-BASE-API-LASTWARN-NARGIN`（author: numeric-core-lead；**本文件只是取证，不含实现**）
- 采集时间：2026-12-09 04:17:07 – 04:18:16（各文件 mtime，见 §4）
- 本文件**不写自身 sha**；自身三元组由消息/台账给出。
- 口径：bytes = `[IO.File]::ReadAllBytes().Length`；sha256 = `Get-FileHash -Algorithm SHA256`；行号 1-based。

## 1. 被测二进制的构建同一性（本轮**实测**，非引用登记）

```
EXE_PATH=F:\软件开发\TensorLab\target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe
EXE_BYTES=180750848
EXE_SHA256=C6BAF9809B468271FF43868B8CEC6C66D0B9D068C38F516868F33F310CCDDAAD
EXE_MTIME=2026-12-08 22:06:05.311
```
命令行原文（在 `run_nargin2.ps1` 内执行）：
`(Get-Item -LiteralPath $exe).Length` / `(Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash`
/ `(Get-Item -LiteralPath $exe).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss.fff')`

> sha 与 Leader 已登记的 `C6BAF980…9DDAAD` 前缀一致；**本次为当轮实测**（不是引用既有登记）。

## 2. `lastwarn`：TL 完全未实现（MATLAB 双侧对照）

**MATLAB R2026a**（`ml_stdout.txt`，256 B）：
```
L_BEGIN
L_LW_DEFAULT [] []
[警告: hello]
[> 位置：probe_ln (第 9 行)]
L_WARNING_OK
L_LW_AFTER [hello] [myid:foo]
L_NARGIN_SIN 1
L_NARGIN_PLUS 2
L_NARGIN_NX_ERR MATLAB:narginout:notValidMfile :: 不是有效的 MATLAB 文件。
L_END
```
- 缺省：`[msg,id]=lastwarn` → **`[]` / `[]`**（空串、空串，不是报错）。
- `warning('myid:foo','hello')` 后：`lastwarn` → msg=`hello`、id=`myid:foo`（**警告事件与 lastwarn 联动**）。

**TL C6BAF980**（`probe_ln_tl_stdout.txt` 0 B / `probe_ln_tl_stderr.txt` 86 B）：
```
Error: undefined variable 'lastwarn'
[VM 1.5 ms]
Error: undefined variable 'lastwarn'
```
- 退出码 **1**，stdout **0 B** ⇒ 第 1 条语句就中断，后续语句一条都没执行。
- 结论：`lastwarn` 在 TL 里**不是内建、不是变量、不存在**（连空实现都没有）。

## 3. `nargin('<name>')`：TL 不接受任何实参，且无法区分「存在/不存在」

**MATLAB R2026a**（`ml_nargin_stdout.txt`，117 B）：
```
NN_BEGIN
NN_SIN 1
NN_PLUS 2
NN_NX_ERR MATLAB:narginout:notValidMfile :: 不是有效的 MATLAB 文件。
NN_END
```
**TL C6BAF980**（`probe_nargin_tl_stdout.txt`，196 B / 退出码 0）：
```
NN_BEGIN
NN_SIN_ERR RunMat:TooManyInputs :: nargin takes 0 arguments
NN_PLUS_ERR RunMat:TooManyInputs :: nargin takes 0 arguments
NN_NX_ERR RunMat:TooManyInputs :: nargin takes 0 arguments
NN_END
```
对照要点（三条都可复核）：
1. TL 的 `nargin` **只接受 0 个实参**；传任何名字都统一报 `RunMat:TooManyInputs`，identifier 与内置函数族同名不同义。
2. 因此 TL **无法区分**「内建 `sin`」「二元内建 `plus`」「根本不存在的名字」三者——MATLAB 侧分别是 `1`、`2`、`notValidMfile`。
3. 这不是「值不同」，而是**接口形状不同**（0 元 vs 1 元），修法属新增接口，不是改数值。

## 4. 证据文件三元组（`F:\软件开发\TensorLab\.tmp\k13\ln\`）

| 文件 | bytes | sha256 | mtime |
|---|---|---|---|
| `probe_ln.m` | 967 | `BFC78BDECE8765EC9C6D69EBE28AFCA525CF99778A930A83CAF3C15129DE275B` | 04:17:07.337 |
| `run_ml.bat` | 219 | `0B39452A806BE0DCAC0E9178EF10CCE593800F155759FD028988C1DA67B90A24` | 04:17:07.757 |
| `probe_ln_tl_stdout.txt` | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 04:17:22.568 |
| `probe_ln_tl_stderr.txt` | 86 | `BE2BF6D250DE351EB33E3F4BBB376E9ED1BA3E9AE99B48292E97F0058697C466` | 04:17:22.812 |
| `ml_stdout.txt` | 256 | `CE35DBB166C36BE903E1A588D7B93F8E9E271B1CF9376603A6755C39D720B931` | 04:17:31.319 |
| `ml_stderr.txt` | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 04:17:24.260 |
| `probe_nargin.m` | 454 | `7814AD21339287C89310F2E54D8E2491B35D155852D7B739B2116A86473F406F` | 04:17:39.250 |
| `run_ml_nargin.bat` | 237 | `6564EF48054E103D7CDCD97E254A2990140897C7F1229124DFEB1A2EF7C576C4` | 04:17:43.516 |
| `probe_nargin_tl_stdout.txt` | 196 | `129254D1E1C25D5D060A1686527139957CB2CDD48CE66ABEC33E0DA68282043B` | 04:18:09.202 |
| `probe_nargin_tl_stderr.txt` | 13 | `A431A6DD5642430BEA26CDA6EE9B5CE3D586869F1DC5FAC5CCAB00F5E3554896` | 04:18:09.206 |
| `ml_nargin_stdout.txt` | 117 | `045138605D6CFB843111CB48F0A3B9772CF60B5E84B33CCC950A6B19568BB4AA` | 04:18:16.418 |
| `ml_nargin_stderr.txt` | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 04:18:09.903 |

退出码：TL `probe_ln`=**1**、TL `probe_nargin`=**0**；MATLAB 两个 bat 均 **0**。

## 5. 运行形态（与 matrix 同口径）

- TL：`Start-Process -FilePath <exe> -ArgumentList @('run','<probe>.m') -WorkingDirectory <目录> -NoNewWindow -Wait -PassThru
  -RedirectStandardOutput … -RedirectStandardError …`，退出码取 `.ExitCode`；`TEMP`=`TMP`=`F:\软件开发\TensorLab\.tmp\tmp`。
- MATLAB：bat 逐字 `cd /d "%~dp0"` + `TMP`/`TEMP`=`%~dp0tmp` +
  `"D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" -batch "<脚本名>" > … 2> …`；**每个脚本一次冷启动、单实例串行**。
- 目录布局：`.tmp\k13\ln\` 内只有探针脚本（无其它 `.m` 干扰），与 matrix 的「干净布局」同口径。

## 6. 未取证 / 不写成结论

1. `nargin` 的**变体**（`nargin(fh)` 函数句柄入参、`nargin` 无参调用在当前函数返回实参个数）**未测**，不写结论。
2. `lastwarn` 与 `warning` 事件的**联动**只测了 MATLAB 侧（`L_LW_AFTER`）；TL 侧因 `lastwarn` 不存在而无法构成对照，属「待实现后再测」。
3. 两张单的实现方案**未动笔**（Leader 明确：本单在 `TL-L2-FILENAME-FUNC-VISIBILITY` 之后按窗口串行）。

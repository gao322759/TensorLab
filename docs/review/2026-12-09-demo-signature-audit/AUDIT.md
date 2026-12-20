# Demo × MATLAB R2026a 签名静态审计（L7）

- 时点：2026-12-09 05:40（+08:00）
- 归属：toolbox-lead（L7）
- 触发：`demos\signal_toolbox.m:50` 修好之后，`:56` 的错才露出来 ⇒ **「10/10 EXIT=0」只证明每行都执行完，不证明每行语义与 MATLAB 一致**
- 覆盖：`demos\` 下全部 10 个 `.m`，**对 toolbox 函数的全部调用点**
- 性质：**纯静态 + MATLAB `help`/`nargin` 实取**（不执行 demo），另对 3 个边界站点做定点实测

## 1. 方法

1. 抽取调用点：正则在每个 demo 行内找 `name(`，再按括号配平截出实参原文；`name` 只在 **toolbox 函数名集合**（`toolbox\**\*.m` 文件名，511 个）内才计入；
2. MATLAB 侧取签名：一个批（`ML_SIG.m`）对 52 个唯一函数逐个取 `exist/nargin/nargout` + `help` 头 6 行；
3. 判据（写在前面，避免事后解释）：
   - 实参数（顶层逗号计数）**> help 中可数「位置式」形态上限** ⇒ **可疑**；
   - 若 `nargin(fn) ≥ 0` 且实参数 > `nargin` ⇒ **可疑**；
   - help 只有 `___` / `Name,Value` 续形式、无法计数 ⇒ **需人工**；
4. 对 3 个被标可疑/需人工的站点再做**定点实测**（`ML_SIGPROBE.m`），防止静态规则把合法写法判死。

## 2. 结果（56 个调用点 / 52 个唯一函数）

| 判定 | 数量 | 站点 |
|---|---:|---|
| **实测确证不匹配** | **1** | `signal_toolbox.m:56` `stft(sig, 32, 8, 4, 8)` → `signal:stft:TooManyValueOnlyInputs` |
| **同形推断（未实测）** | **1** | `signal_toolbox.m:57` `istft(S, 32, 8, 4, 8)` —— `:56` 先死没跑到，**推断级** |
| 静态误报·实测纠正 | 1 | `image_toolbox.m:19` `imresize(J, 0.5, 'bilinear')` → **实测 OK**（`size=[4 4]`） |
| 静态误报·非调用 | 2 | `stats_toolbox.m:21` 的 `beta(1)` / `beta(2)`，是匿名函数形参索引 |
| 静态未见不匹配 | 51 | 其余全部站点 |

**MATLAB 对 stft/istft 的位置式上限**（`help` 实取）：`s = stft(x)` / `stft(x,fs)` / `stft(x,ts)` / `stft(___,Name=Value)` ⇒ **位置式 ≤ 2**；`istft` 同形。demo 传 5 个位置实参 ⇒ 形态不合法。

**尚未查清（推断级，写清以防被当结论）**：MATLAB `stft` 的确切 Name-Value 参数名。我试的 `Window=32, OverlapLength=8, FFTLength=4, SampleRate=8` 报 `MATLAB:InputParser:UnmatchedParameter` ⇒ **说明我猜的名字至少有一个不对**，不在本审计结论内。修 demo 前必须查官方文档，**不得凭猜**。

## 3. 结论

1. **`EXIT=0` 与「语义对齐」是两件事**：本审计只覆盖**签名形态**，不覆盖数值语义（数值靠逐例对拍）；且只覆盖 demo 对 toolbox 的调用，不覆盖 demo 内部算法。
2. **确证不匹配只有 1 处**（`stft:56`），另 1 处同形推断（`istft:57`）。审查范围内**没有第二类**系统性问题。
3. 按 Leader 裁定：**立单登记、不修、不进本轮验收**（本轮口径是"除硬件驱动外函数对齐"，一条 demo 写法问题不该拖住批次）。
4. **不判谁错**：MATLAB 拒 5 位置式是事实，但 TL 的 `stft` 签名是否本就如此、以及 demo 是否抄错，**均未查**。登记待裁。

## 4. 局限（务必连结论一起读）

1. 只比对**位置式参数个数**，不比对参数**类型/语义**（例：`pspectrum(sig, 32)` 的 32 被当作 fs 还是别的，本审计不判）；
2. help 文本为中文，部分形态按行文推断，凡推断均已标注；
3. 未执行 demo（除 3 个定点站点），因此**不能**由本审计推出"demo 语义正确"；
4. `istft:57` 未实测，属推断；要确证只需把 `:56` 改成合法写法后再跑一次。

## 5. 附件与三元组

| 文件 | bytes | LF | sha256 |
|---|---:|---:|---|
| `ML_SIG.m` | 1298 | 24 | `D026FDE67969BE71832D37A1019CF36FEB7E501F04AB410AAFA6147B5C789FF0` |
| `ML_SIGPROBE.m` | 1301 | 44 | `022389A510283ED2F237AD516996BB2A1BD007E3D49C890455FBB059B305D892` |
| `ML_SIG.stdout.txt` | 14253 | 365 | `DFE4482A57B10686A9797C55B5F5FFA1943D1CBCFF6347FF2C7328A0852960CE` |
| `ML_SIG.stderr.txt` | 0 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` |
| `ML_SIG.exit.txt` | 2 | 1 | `9A271F2A916B0B6EE6CECB2426F0B3206EF074578BE55D9BC94F6F3FE3AB86AA` |
| `ML_SIGPROBE.stdout.txt` | 188 | 5 | `21EA23A4646A77CC49C933AA1FBF606E8EF437E795795689383009822BE85990` |
| `ML_SIGPROBE.stderr.txt` | 0 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` |
| `ML_SIGPROBE.exit.txt` | 2 | 1 | `9A271F2A916B0B6EE6CECB2426F0B3206EF074578BE55D9BC94F6F3FE3AB86AA` |
| `DEMO_CALLS.json` | 9234 | 450 | `E5157B68A85EE51417CBE13AA723E48DB7A4BC1B73B1C9497162550447B1C7FE` |
| `AUDIT_ROWS.tsv` | 6481 | 57 | `0DB61A20CBEDF10314900B95E6158DB35E7D0AED889E3BEFAD989508398915FD` |

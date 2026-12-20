# `TL-L5-NAME-SENSITIVE-RESULT` 分轴收口（r1：文件名轴结、具名/目录轴不可判）

> 任务 r1 要求：「拆轴：文件名轴（6/6 同值）可结；具名/目录轴阻塞于零实参、等 solver 单后再评。避免整单被『不可判』糊住。」
> 本轮**只做复核与收口**：未重跑、未改代码、未改任何用例/期望值。所有数字取自 `docs\review\2026-12-08-premise-audit\raw\` 的原始字节文件（L1 原件在位，可复算）。

## 0 被测物三元组（两轴同源）

| 项 | 值 |
|---|---|
| exe | `target\artifacts\tensorlab-index-overrun-2a1078ce-20261208-195823.exe` |
| bytes | 180,771,328 |
| sha256 | `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` |
| 采集工具 | 每格 `run <probe> --timeout-ms 120000`，`cwd = docs\review\2026-12-08-premise-audit\probes`，原始流落 `.out.bin` / `.err.bin`，另有 `.json` 元数据（`selfcheck=passed(C1/C2/C3)`） |

> 该 exe 是 `2A1078CE…`，**不是**当前 `target\debug` 的 `BB986306…`。本节结论**只对该 exe 成立**，不外推到 `BB986306…`（同 body 两 exe 未做对照）。

## 1 轴 A：脚本文件名轴 → **结：无可复现差异**

**控制变量**：同一 body、同一 exe、同一 cwd、同一 `--timeout-ms`，**唯一差异是文件名**（`pa_n2_a.m` vs `pa_n2_b.m`），各跑 3 次。

**两份探针文件本身逐字节相同**（所以「文件名不同」是唯一变量）：

| 文件 | bytes | sha256 |
|---|---:|---|
| `probes\pa_n2_a.m` | 85 | `405955B5CB797E43CA1E0F0C1462397369B0E7A71F98A55CE952ABBC9AB3B27C` |
| `probes\pa_n2_b.m` | 85 | `405955B5CB797E43CA1E0F0C1462397369B0E7A71F98A55CE952ABBC9AB3B27C` |

**6 格证据（格号 + `raw\*.out.bin` 字节数与 sha256）**

| 格号 | 文件名 | exit | `raw\<格号>.out.bin` bytes | sha256 | 文本 |
|---|---|---:|---:|---|---|
| `PA_N2A1` | a，第 1 次 | 0 | 25 | `CF5B372FE2C276E18BCA6AC885876D616D448C2C6E12188123C2AA82E9853EDA` | `NA2_Y 1.9995672769228576` |
| `PA_N2A2` | a，第 2 次 | 0 | 25 | `CF5B372FE2C276E18BCA6AC885876D616D448C2C6E12188123C2AA82E9853EDA` | 同上 |
| `PA_N2A3` | a，第 3 次 | 0 | 25 | `CF5B372FE2C276E18BCA6AC885876D616D448C2C6E12188123C2AA82E9853EDA` | 同上 |
| `PA_N2B1` | b，第 1 次 | 0 | 25 | `CF5B372FE2C276E18BCA6AC885876D616D448C2C6E12188123C2AA82E9853EDA` | 同上 |
| `PA_N2B2` | b，第 2 次 | 0 | 25 | `CF5B372FE2C276E18BCA6AC885876D616D448C2C6E12188123C2AA82E9853EDA` | 同上 |
| `PA_N2B3` | b，第 3 次 | 0 | 25 | `CF5B372FE2C276E18BCA6AC885876D616D448C2C6E12188123C2AA82E9853EDA` | 同上 |

⇒ **6/6 exit=0、6/6 stdout 25 B、6/6 sha256 同值，且跨文件名同值。** 该轴上「仅函数文件名不同 ⇒ 数值结果不同」**无可复现差异**。

**必须同写的两句话**：
1. 每格 `.err.bin` **不同**（16 B，`[VM <n> ms]` 时间戳，如 `PA_N2A1` = `8B75A0FB…B23E3`、`PA_N2B3` = `1E5DBDE1…592EE`）。这是**测量开销**，不是结果；比对只看 stdout，不得把 stderr 时间戳差异当成「结果不同」。
2. 6 次同值**同时说明**该求解器在本 exe 上对该探针是**确定性的**；但本节**只据此外推「该轴上无差异」**，**不**外推「随机算法数值必然可复现」（未做跨种子/跨参数实验，无该结论的证据）。

## 2 轴 B：具名句柄 / 目录轴 → **不可判（BLOCKED）**

**8 格（具名句柄经求解器）全部 exit=1，stdout 0 B，stderr 三行 `Error: Not enough input arguments.`**

| 格号 | exit | `.out.bin` bytes | `.err.bin` bytes | `.err.bin` sha256 |
|---|---:|---:|---:|---|
| `PA_NA1` | 1 | 0 | 84 | `026C400C501D12C234F9C88E69FE6DF1639FFC45935F268EF4BE5B4DB65A8EC0` |
| `PA_NA2` | 1 | 0 | 84 | `73835B94C2C35C23110D1D0E90EF49A877BDF079EA6BDAAC0A22186F44191B71B` |
| `PA_NA3` | 1 | 0 | 84 | `5374159405DE1FDB5DAC32D11D3D69064FDD6FD7368A62F7DB472DB5E4581A75` |
| `PA_NB1` | 1 | 0 | 84 | `E4C870535A54A662BA762886C44B7E071BBCA28B5788A4D33ADA611E209E1774` |
| `PA_NB2` | 1 | 0 | 84 | `7616544033B2BE5D116C1A937FC4B53C73D0496919170C7E1F54D9416178BC9D` |
| `PA_NB3` | 1 | 0 | 84 | `6B1BFBB65F9C47B3671F4880465350829A1111D7BDC3AA88A7DC3E998766FC3C` |
| `PA_TRY1` | 1 | 0 | 85 | `1A27582E6A55A6631C985D070A086180198DC9CBC651C9041EF56E7CF7953C21` |
| `PA_TRY4` | 1 | 0 | 84 | `926FE4138370BA2891B3DFDD876610C50318EE15070BF243C5BD329296FFCE30` |

目录轴同病（`PA_DIRA1` / `PA_DIRA2` exit=1，同文案；`PA_DIRB1` / `PA_DIRB2` 同）。

**判定：不可判。** 依据：8/8 格在**取到数值之前**就失败，stdout 恒为空 ⇒ **没有可比的数值**，不是「结果不稳定」，也不是「结果稳定」。

**还缺什么（写清，不许含糊）**：
1. `Not enough input arguments` 的**根因未定**（承接单 `TL-L5-SOLVER-ZEROARG-CALL-PATH`，blocked）；
2. 在同句柄**直调**可成功（`PA_TRY2` / `PA_TRY3`）而**经求解器**必败的对照下，唯一未解释的差别是「中间隔了求解器」；
3. 只有该根因定了、能构造出「同一 body、仅句柄命名/所在目录不同」且**都能跑到输出**的两组，才谈得上判这条轴。

⇒ 本条**禁止**写成「已修复」「无问题」「大概稳定」。

## 3 边界与残留

- 只覆盖 `simulannealbnd` 一个入口取到数值；`ga` 入口（`PA_TRY4`）同样 exit=1 ⇒ **随机算法族只测了一个入口**。
- 轴 A 的结论绑 `2A1078CE…`；当前 `BB986306…` 未做同组对照（若需外推须重跑 6 格，属另一次取证）。
- `.json` 元数据文件为 UTF-8，本机按 ANSI 直读会出现乱码（本轮踩到 `ConvertFrom-Json` 报错）；**数值一律取自 `.out.bin` / `.err.bin` 原始字节**，不依赖 json 文本。
- 本节不含任何对「随机算法是否应确定性」的规范判断，只登记该 exe 上的实测。

# AUDIT 增补 1：`stft`/`istft` 结论修正 + 覆盖口径补正（双源 + 一处转引）

- 时点：2026-12-09 05:54（+08:00）
- 归属：toolbox-lead（L7）
- 关系：**`AUDIT.md` 保持冻结不改**（已带三元组发出），本文件只做增补、更正、登记；两份**一起读**
- 来源级别：§2/§3 含**双源**（我自采 + platform 独立复核）；**§5 的 TL 侧事实为「转引」**（platform 自采，我未复跑），已逐处标注

## 0. 本增补件的版本（旧稿一律作废，不并存）

| 版本 | 时点 | bytes | LF | sha256 | 状态 | 可核性 |
|---|---|---:|---:|---|---|---|
| 草稿 1 / 2 | 05:42 / 05:46 | — | — | — | **作废**（未发出；草稿 1 的「TL 宽于 MATLAB」定性已被 Leader 05:50 推翻） | 无记录 |
| R1 | 05:54 | 7,912 | 105 | `D320C0328E34441BB29FAA70B4B814BF9F22E81EB894CF3BF6B49879BAF7F477` | **作废**（未含 stft 签名合并语义） | **不可复算**（内容被覆盖、无留档） |
| R2 | 05:58 | 8,644 | 109 | `DF5BF061067E9725DA377D84F8CC9A0CB627BDF1498B8E93B7AF78F825E06C69` | **作废**（未含版本表） | **不可复算**（内容被覆盖、无留档） |
| R2.1 | 06:00 | 9,420 | 120 | `30584CB41DC61731DCA036F12D1B3F86CEE0AA6AFBFE5D9942DFA34AD307CCE5` | **作废**（未含推导链与本表修订） | **不可复算**（内容被覆盖、无留档） |
| 现行 | — | — | — | `见 AUDIT-ADDENDUM-1.md.sha256`（`status:"CURRENT"`） | **现行** | 可核（按旁挂复算） |

跨版本只比 `bytes + sha256`，不比行数。**「不可复算」的标注比删掉好**：留着能证明"有过但不可核"，删掉会让人以为从未有过。

## 1. 增补缘由

`AUDIT.md` 有三处要更新：§2 把 `:56` 记为「实测确证不匹配」（易被读成 demo 写法错）；§2 末写「MATLAB 确切 Name-Value 参数名尚未查清（推断级）」；§1 第 1 步的**覆盖口径**须补限制（§7）。platform-eng-lead 05:37 / 05:44 复核后，前两条方向要改。

## 2. MATLAB 侧：Name-Value 面已查清（双源，消掉一条局限）

**权威合并表述（Leader 05:54 指定，语义 + 计数两条合并）**：

> MATLAB `stft` 的签名 = `stft(x)` / `stft(x,fs)` / `stft(x,fs,Name,Value,…)`；**第 2 位置参是采样率 `fs`，不是窗长**；**位置式最多 1 个值型实参**，且**可与 name-value 叠加**。

我自采 `ML_NV.m` / `ML_NV2.m`（§9 三元组），`EXIT=0`、stderr 0 B，与 platform 逐格对上：

| 事实 | 我方实测 |
|---|---|
| `Window` / `OverlapLength` / `FFTLength` / `FrequencyRange` **是**合法 name-value 名 | 探名法 `stft(x, name, [])` 用**错误 ID** 说话：`Window` → `MATLAB:stft:expectedNonempty`（名存在，空值不容）；另三个无 `UnmatchedParameter` |
| **`SampleRate` 在 R2026a 不存在** | `SampleRate` → `MATLAB:InputParser:UnmatchedParameter` |
| 采样率**只能位置式第 2 参**，且**可与 name-value 叠加** | `stft(s256, 8)` OK `[128 5]`；`stft(s256, 8, Window=hann(32), OverlapLength=8, FFTLength=32)` OK `[32 10]` |
| `FFTLength` 值约束 `>= WindowLength` | `FFTLength=16` + `Window=hann(32)` → `MATLAB:stft:notGreaterEqual` |
| 我上次两点错法均被复现确认 | `Window=32`（数值而非窗向量）→ `MATLAB:stft:notGreater`；加 `SampleRate=8` → `UnmatchedParameter` |

⇒ **`AUDIT.md` §2 末「Name-Value 参数名尚未查清（推断级）」→ 已解决**。精确表述：**`Window`/`OverlapLength`/`FFTLength` 三个名正确（另 `FrequencyRange` 亦有效）；`SampleRate` 不存在于 R2026a；采样率仅位置式第 2 参**。

**一处双源不一致，如实登记、不判谁对**：同一 name-value 形态，platform 报 `sizeS=[32 2]`，我报 `size=[32 1]`。**形态合法**双源一致；尺寸差异取决于输入采样点数与 `FFTLength`（双方脚本不同即不同）。**不据此推断任何一方错误，不作结论。**

## 3. MATLAB 侧：位置式容量上限（双源）

用 **256 点信号**排除长度干扰（我自采，与 platform 同）：

| 调用 | 结果 |
|---|---|
| `stft(sig256, 32)` | **OK** `[128 5]` |
| `stft(sig256, 32, 8)` | **ERR** `signal:stft:TooManyValueOnlyInputs` |
| `stft(sig256, 32, 8, 4)` | **ERR** 同上 |
| `stft(sig256, 32, 8, 4, 8)` | **ERR** 同上 |

⇒ 位置式**最多 1 个值型实参**，且**该值就是 `fs`**（不是窗长）。platform 的「容量 = `x` + 1 个值」是**计数**、本条的「那个值就是 `fs` 且可与 name-value 叠加」是**语义**：两者不矛盾，合起来才完整。**合并后不但覆盖 `AUDIT.md` 原「5 位置式特有」，还能解释两处现象**：① `stft(sig256,32)` 得 `[128 5]` 而非 `[32 ×]`（32 当 `fs`，窗长取默认 128）；② 64 点信号报 `InvalidWindowLength`（同一原因，信号 64 < 默认窗长 128）——**§8 那条陷阱因此被签名语义解释，不再孤立**。

## 4. 对 `AUDIT.md` 的两处更正

| 原表述 | 更正后 |
|---|---|
| 「5 位置式特有」 | **超容量**：MATLAB 只收 `x` + 1 个位置值，3/4/5 个值型实参**一律**被拒 |
| 「demo 实测确证不匹配」若读作 *demo 写法错的第二例* | **不是 demo 写法错**。两侧 **API 面错位**：TL 位置式**更宽**（收 5 参）；MATLAB 有 name-value 而 **TL 一个都不支持** ⇒ **两面各有对方没有的形态，不是单向超集**。责任不在 L7 的 demo |

## 5. TL 侧事实（**转引** · platform 自采，我未复跑）

raw：`docs\review\2026-12-09-final-regate\raw\PEL_TL_STFT_NAMEVALUE.out.txt`（最终基座 `B3569631…`）：

| 调用 | TL |
|---|---|
| `stft(sig,32,8,4,8)`（demo 现用法） | **OK** `sizeS=[5 15]` |
| `stft(sig, Window=hann(32), OverlapLength=8, FFTLength=32)` | **ERR `RunMat:TooManyInputs`** |
| `stft(sig,'Window',hann(32),'OverlapLength',8,'FFTLength',32)` | **ERR `RunMat:TooManyInputs`** |
| `stft(sig,32)` | **OK** `sizeS=[65 1]` |

**来源级别 = 转引**，只作方向参考，不充「双源」。Leader 05:50 已裁：TL 侧浅层取证属**新单**、先记别查 —— **我未自行扩采 TL 侧**；若裁定后需双源，我按同一探针复跑。

## 6. `:56 stft` 与 `:57 istft` 并列登记

| 行 | 代码 | 性质 | 证据级别 |
|---|---|---|---|
| `:56` | `[S,F,T] = stft(sig, 32, 8, 4, 8);` | 位置式**超容量**（MATLAB 拒） | **实测确证**（MATLAB 侧双源） |
| `:57` | `sig2 = istft(S, 32, 8, 4, 8);` | **同形推断**：同为位置式超容量 | **未实测** |

`:57` 未实测原因必须并列写明：**因 `:56` 先死，该行在 MATLAB 侧从未执行**（`DEMO_ML_SIG.*` 跑到 `kaiserord n = 73 beta = 5.653` 后即于 `:56` 中断，`EXIT=1`）。这是「跑通会掩盖问题」的第二次现身——第一次是 `:50` 的 `kaiserord` 早死掩盖了 `:56`。

`:57` **不得**被引作「已实测不匹配」；也不得写成「TL 抄了超容量用法」——只能写：**两侧各有一套对方没有的形态**（TL 收位置式、MATLAB 有 name-value 且容量更严），**谁对未裁**。

**demo 状态**：`:56`–`:57` 按 Leader 05:50 裁定**保留 5 参零改动**，文件冻结在 1,485 B / `C96169A7…41E0`。报告须配刹车句（已登记 `docs\ERRATA.md` **E-002**）。

## 7. 覆盖口径补正（`AUDIT.md` §1 第 1 步的限制）

`AUDIT.md` 抽样规则是「实参名 ∈ toolbox 文件名词表（511 个 `.m` 文件名）」⇒ 抽的是**实参名与 toolbox 文件名匹配的调用点**：

- **覆盖的**：demo 里**对 toolbox 函数的调用点**（56 个 / 52 个函数）；
- **未覆盖的**：对**非 toolbox 函数**（内置、语言关键字、运算符、用户局部函数）的调用点；以及**参数类型与语义**（只比个数，不比类型）；
- ⇒ **不得**读作「demo 全部调用已审」，也**不得**读作「demo 语义已对齐」。**未抽到的调用点不算覆盖。**

## 8. 新增局限：值约束报错不能推语法结论

我探 `stft` 时踩过、platform 也踩过一次，定性差点反过来：**64 点信号**跑 `stft(sig64,32)` → `signal:stft:InvalidWindowLength`（信号长度须 `>=` 窗长 128），**长得像"语法不接受值参数"，实为值约束**；换 256 点信号才得到真结论（`x` + 1 值 OK、2 值起被拒）。

⇒ 凡按错误**文案**下定性（尤其涉及长度/维度），一律先看 **error identifier**，并用**满足值域的第二组输入**复跑一次。本审计及后续任何人复用这份判据，均适用。

## 9. 附件三元组（口径 B = 数 0x0A）

| 文件 | bytes | LF | sha256 |
|---|---:|---:|---|
| `ML_NV.m` | 1,311 | 42 | `276EDFB470B55EE66E8BC4C6D6D9B9D27D7EEF9A61B3D1437E7EAAB5487D463A` |
| `ML_NV.stdout.txt` | 226 | 6 | `79F0CDFAF72065E37A1F95B3174A4541633D09713408FC4C3758D72E00B0F320` |
| `ML_NV.stderr.txt` | 0 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` |
| `ML_NV.exit.txt` | 2 | 1 | `9A271F2A916B0B6EE6CECB2426F0B3206EF074578BE55D9BC94F6F3FE3AB86AA` |
| `ML_NV2.m` | 2,481 | 77 | `7640179E8AD7900EB15474DCA3B4EC7772F25480A239ACF0101F47C37DBC0399` |
| `ML_NV2.stdout.txt` | 614 | 15 | `F0B07BFA54EFD4E304F3A24C214879A2FD6AF49AF9F5342B485EEA0135B41027` |
| `ML_NV2.stderr.txt` | 0 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` |
| `ML_NV2.exit.txt` | 2 | 1 | `9A271F2A916B0B6EE6CECB2426F0B3206EF074578BE55D9BC94F6F3FE3AB86AA` |

## 10. 未做与不做

- **不改 demo**（冻结于 1,485 B / `C96169A7…41E0`；`:56`/`:57` 保留 5 参）
- **不查 TL 侧 `stft`/`istft` 签名原文**、**不查解释器是否支持 `inputParser`**（Leader 05:50：属新单、先记别查；本文件只转引 platform 实测）
- **不占号**（Leader 05:32：四格进 `SEG-A-RESULT.md` §A5「已取证·待裁」）

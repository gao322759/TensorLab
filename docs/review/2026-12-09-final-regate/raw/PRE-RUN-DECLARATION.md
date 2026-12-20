# PRE-RUN 口径与判据声明（`toolbox_compare`，起跑前写死）

> 本文件在**起跑前**写死（M8 口径前置）。起跑后**不得修改**；若必须改，只能新增 `-ADDENDUM-N.md` 并写明原条款作废理由。
> 本文件**不含**任何「预计通过率 / 期望值 / 乐观估计」。

## 一、报数口径

- **bytes** = `[IO.File]::ReadAllBytes($p).Length`（按字节）。
- **行数口径 B** = `ReadAllLines` 行数，或数 `0x0A` 后 `+ (末字节≠0x0A ? 1 : 0)`；**LF / CR 必须并列报出**。
- **口径 A** = `(Get-Content).Count` —— 本报告不采用，仅在需要与他人数字对齐时注明「对方为口径 A」。
- **跨版本只比 `bytes + sha256`**，不比行数、不比 mtime。
- 三元组 = 路径 / bytes / sha256（小写全量，不截断）。

## 二、用例规模真实口径 —— **`32 json ≠ 32 例`**

| 口径 | 值 | 来源（可复算） |
|---|---|---|
| json 文件数 | **32** | `Get-ChildItem tests\toolbox_cases -Filter *.json -File` |
| 函数数 | **458** | 逐文件解析 `functions[]` 长度求和 |
| 用例数（全量） | **3,241**（normal **1,379** / boundary **945** / abnormal **917**） | 逐函数解析 `normal`+`boundary`+`abnormal` 数组长度求和 |
| MATLAB 侧函数数 | **446** | 排除 `matlab:false` |
| MATLAB 侧用例数（= runner 声明行 `> MATLAB R2026a (<N> cases)` 的 N） | **3,153** | 3,241 − 88 |

- **json 文件数既不是用例数、也不是函数数，三者不可互替。** 任何「32 例」「32 个用例」的表述均属错误。
- `matlab:false` 共 **12** 个函数 / **88** 例，runner 计为 `skipped`：`allmargin, kalman, maxNumCompThreads, imnoise, btri, ga, particleswarm, patternsearch, simulannealbnd, istft, pspectrum, stft`。
- **解析失败条数 = 0**（本项必报）。反面实例：首轮脚本按 `cases` 键取值 ⇒ **32/32 全部解析失败**（真实结构为 `{category, functions:[{name, setup, compare, matlab, tol, normal, boundary, abnormal}]}`）；照真实结构重解析后 0 失败。**「0 命中」与「0 条数据」若都不报失败条数，外观完全相同 —— 此即本项存在的理由。**

## 三、判据（跑前写死；**建议稿，待 Leader 一句确认**）

1. `check_case_count.ps1` 必须 **全 PASS**；任一 FAIL ⇒ **该次运行作废**，不得解释为「只是少跑了一点」。
2. `FAIL = 0` 且 `CRASH = 0`；**crash 不得并入 skip**。
3. `TIMEOUT` 若 ≠ 0：**不判作废**，但必须逐条列出函数名与当时预算值；**不得以「超时 = 跳过」结案**。
4. `SKIP` 只允许两个来源：`matlab:false`（12 函数 / 88 例）与显式 `-NoMatlab`；其他任何 skip 必须逐条说明。
5. 出现「按结果重新解释判据」⇒ 该次运行作废（M8）。

## 四、结论句式白名单

- 只允许两句：「**本轮 `toolbox_compare` 已跑，原文如下**」「**本轮 `toolbox_compare` 未跑**」。
- 禁用措辞：通过 / 达标 / 全绿 / 已修复 / 无问题 —— 除非**直接引用脚本原文行**并标明行号。
- **`SKIP ≠ 通过`。`0 failed` 只有在 `check_case_count` 全 PASS 时才具备判据意义。**

## 五、本次运行会写的文件（跑前须先归档旧版）

- `docs/testing/toolbox-report.md` —— runner 以覆盖方式写入。**起跑前必须先做副本** `raw\toolbox-report_prev_<timestamp>.md`，否则「改后」没有「改前」可对，等于制造一个不可复核的覆盖点。
- 该报告写入 `docs\` 下，**不写入 `target\`**。

## 六、时长口径

- 机制上限（由 runner 预算公式 `max(120s, 20s × n)` 求和）：**64,880 s ≈ 18.02 h**（极端上限，不是预期值）。
- 实际耗时**未知，本文件不填预计值**；起跑后按 category 分段报起止时刻，以便中途判断是否卡死（判「在算 vs 卡死」用状态量，不用时长阈值）。

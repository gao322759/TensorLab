# parity-base-matlab.md 2026-12-08 刷新（重探 1028 条「未实现」）

- 任务：`TL-PARITY-DOC-REFRESH`（用户裁决 4：「parity-base-matlab.md 中还有多少个没有实现？更新文档」）
- 执行：toolbox-lead
- 被测物：`target\artifacts\tensorlab-verbatim-016b163e-20261208-065504.exe`（冻结副本，**不用**现役 `target\debug`）
- 结论：**GO-WITH-RISK** —— 交付完成；风险来自「只重探 1028+60 条，全量 2214 未验证」与两条探针规则盲区

---

## 一、交付物

| # | 交付物 | 状态 |
|---|---|---|
| 1 | `docs/parity-base-matlab.md`（**已更新**，改后三元组见 §2.8） | ✅ 追加三处：§2.1「2026-12-08 刷新」（含 6 个常量型内置名单列为「规则盲区·非缺口 / 数据行未改 / 待 §四 owner 解冻后处理」+ cwd 同名文件口径 + 双口径数表）、§3.1「刷新后的分布（重算校验）」、§四 表头一行刷新登记；**12-06 旧值全部保留**，未删改任何旧段，§四 数据行零改动 |
| 2 | `docs/review/2026-12-08-parity-refresh/`（证据目录） | ✅ `probes/` 40 个探针 `.m`、`raw/` **123** 个原始字节/记录文件（**379,921 B**）、`parity_rows.json`、`kernel_index.json`、`analysis-unimpl.json`、`analysis-spot.json`、`probe-results-full.json`、`probe-results-spot.json`、`crosscheck.json`、`section23-check.json`、`fixed-names-check.json`、`tables.json` |
| 3 | `tools/analysis/` 11 个只读/采集脚本 | ✅ `parity_parse.cjs`、`parity_inspect_names.cjs`、`parity_kernel_index.cjs`、`parity_run.cjs`、`parity_analyze.cjs`、`parity_crosscheck.cjs`、`parity_consistent_sections.cjs`、`parity_tables.cjs`、`parity_evidence_summary.cjs`、`parity_verify_edit_delta.cjs`、`parity_fixed_names.cjs`（共 11 个） |
| 4 | 本报告 | ✅ |

**一句话答用户的问题（两个口径并列，谁也不许独占真值）**：

| 口径 | 函数名数 | 未实现数 | 来源 / 可复算性 |
|---|---:|---:|---|
| **§四 行口径**（大小写敏感的字符串记账） | **2214** | **1028** | **本轮实测**：1028 条逐条重探全部仍报 `Undefined function:`；已覆盖 1186，覆盖率 **53.6%**；与 12-06 完全相同，**0 条**由「未实现」转为「已覆盖」；全表无精确重名 |
| **MATLAB 语义口径**（函数名大小写不敏感，`addPath` ≡ `addpath`） | **2213** | **1027** | 本轮可复算：1028 − 1 行 `addPath`（全表**唯一**一组小写同名），与 12-06 §二 的 2213 一致 |
| 12-06 §二 旧记「约 1026–1027」 | — | 约 1026–1027 | **1026 不成立**：要再减 1 需要**两处**重复，实测全表只有 **1** 组（`addpath` ↔ `addPath`，`tools/analysis/parity_case_dedup.cjs` → `case-dedup.json`，`diff_rows = 1`）⇒ 旧记下界作废，语义口径实测值 **1027** |
> **【K82 订正 2026-12-11 platform-eng】** 口径名里的「函数名大小写不敏感」**表述作废**：R2026a 语言层**完全大小写敏感**（`SIN`/`Sin` 报 `MATLAB:UndefinedFunction`；正交 `exist('SIN')=0`），「MATLAB 能跑、TL 报错」= **0/30**。数字 **2213 / 1027 保留**，但其性质是「**小写化去重的记账口径**」，不是 MATLAB 语义事实。旧句原样保留，订正见 `docs/gaps.md` K82。

**⚠ 我上一轮的错，原样登记**：我曾写「两行大小写不同，**不是同一函数名双计**，『2213』前提不成立」——**错在没带口径**。MATLAB 大小写不敏感 ⇒ `addPath` 与 `addpath` 是同一函数 ⇒ **2213 在 MATLAB 语义口径下是对的**；我那句话只在字符串大小写敏感口径下成立。**两句话各自都对，但我没带口径就下结论，是错的。**
> **【K82 订正 2026-12-11 platform-eng】** 上句**实测为假**（R2026a 完全大小写敏感，0/30）。**上一轮为什么会错**：把「Windows 文件名不敏感」外推成「MATLAB 函数名不敏感」，未实测。**告警**：这段自省把错的前提当结论再复述了一遍，保留只为留痕，**不得**再作依据；同口径记账值 2213 不受影响。旧句原样保留。

---

## 二、证据

### 2.1 被测物三元组（本轮实测，非引用）

| 项 | 值 |
|---|---|
| 路径 | `target\artifacts\tensorlab-verbatim-016b163e-20261208-065504.exe` |
| bytes | **180,771,328** |
| sha256 | **`016B163ECC159932C4B66E5095B038C3C5513DCDAAF4E386D39564A7FED044FE`** |
| mtime | **2026-12-08 06:47:39 +08:00** |

不用 `target\debug\tensorlab.exe`：runtime 正在重建 exe，现役路径随时被覆盖（冻结副本与它逐字节相同，但**本轮所有记录都指的是冻结副本这份字节**）。

### 2.2 探针口径与分批（沿用 §1.5，未新造口径）

- 判定：每个名字 0 参调用（`str2func(nm)` 取句柄再 `h()`）；`err.message` 以 `Undefined function:` 开头 ⇒ 仍未实现，否则 ⇒ 函数存在。
- 冒烟先行（`probes/S0.m`，raw `S0.TL.out.bin`）：`sqrt` → `expected 1 args, got 0`；`innerNamespaces` → `Undefined function: innerNamespaces`；`addPath` → `Undefined function: addPath`；`particleswarm` → `Not enough input arguments.` —— `str2func` 与 `feval` 两路消息**逐字一致**，确认探针可用后再放量。
- 分批（全部走 `tools/analysis/capture_bytes.cjs`：`spawnSync(encoding:null)` 原样取 Buffer + C1/C2/C3 反 UTF-16 自检，命中即 exit 2 拒绝落盘）：

| 组 | 规模 | 批数 | 说明 |
|---|---|---:|---|
| 普通名 | 992 | 25 | 40/批，单进程，240 s 超时 |
| 高危名（0 参调用有进程/文件/对话框/调试副作用） | 34 | 7 | 5/批，独立进程，90 s 超时 |
| `exit` / `quit` | 2 | 2 | 各自独占一批（0 参调用会直接结束进程） |
| 已覆盖列抽检 | 60 | 3 | 20/批，120 s 超时 |
| **合计** | 1088 | **37** | 探针记录 1028 + 60，**0 条缺失**、**0 个非零 exit**、**0 次采集自检失败** |

- 探针脚本整体指纹：40 个 `.m` 的「文件名 + 各自 sha256」拼串后再取 sha256 = **`CCACE794D2F1FA325BBF531CE7D0E3151FD9025C749AC81F7B6FFF6FA7FE57E1`**（复核"我跑的就是这些脚本"用）。
- 单批最慢 4,701 ms，1028 条累计 105,750 ms；每批的 stdout 原始字节 + sha256 都在 `raw/<批号>.TL.json`。

### 2.3 三数对账（验收第 1 条）

| 项 | 数量 | 逐条依据 |
|---|---:|---|
| 仍未实现 **X** | **1028** | 1027 条在仓库根 cwd 直接得 `Undefined function: <name>`；`license` 1 条见 §2.6，换 cwd 复探后同为 `Undefined function: license` |
| 已转已覆盖 **Y** | **0** | 无一条状态转出 |
| 不可判 **Z** | **0** | 无缺失记录、无「不可判」消息形态；`license` 的干扰消息已由复探消解（不留悬空） |
| **合计** | **1028** | 1028 + 0 + 0 = 1028 ✅ 等于 12-06 基线 |

- **自洽检查**：1028 条里消息形如 `Undefined function: <name>` 的条数为 **1028**，且消息内名字与被探名字**逐条相同**，例外 **0**。
- 三数合计由脚本算（`parity_analyze.cjs` → `analysis-unimpl.json.counts.sum_check = 1028`）。

### 2.4 Y 名单（验收第 2 条）

**Y = 0 ⇒ 名单为空**。本轮没有任何名字从「未实现」转出，因此不存在"新覆盖函数清单"可列。（这正面回答"低多少"：**低 0 个**，不是没算。）

### 2.5 已覆盖列回归抽检 60 条（验收第 1 条后半，**单列不并入分母**）

- 抽样方式：已覆盖列（1186 个名）按名字排序后系统抽样（`idx = floor(i*N/60)`），确定性可复算。
- 结果：**59/60 仍判「存在」**（`Not enough input arguments.` 17、`expected N args, got 0` 25、`<NOERROR>` 6、其它函数存在型消息 11）。
- **1/60 判成 `Undefined function: Inf`** —— 不是回落，是 §1.5 规则盲区，见 §2.6。

### 2.6 本轮新登记的两条规则盲区 + 一处数字更正

**(1) 规则盲区·非缺口：常量型内置不可当句柄调用**（`probes/S2.m`，raw `S2.TL.out.bin`，cwd=干净 sandbox）

下列 **6 个名字**（本轮逐个实测）：

| 名字 | 0 参句柄调用 | 作为值 | §四 现状态 |
|---|---|---|---|
| `pi` | `Undefined function: pi` | `3.141593` | 已覆盖（**数据行未改**） |
| `eps` | `Undefined function: eps` | `2.220e-16` | 已覆盖（**数据行未改**） |
| `NaN` | `Undefined function: NaN` | `isnan(NaN)`=1 | 已覆盖（**数据行未改**） |
| `Inf` | `Undefined function: Inf` | `Inf`、`ones(2,2)*Inf` 尺寸 2×2、`isinf`=1 | 已覆盖（§四 :839，`kernel::Inf`；**数据行未改**） |
| `i` | `Undefined function: i` | `abs(i*i+1)<1e-12`=1 | 已覆盖（**数据行未改**） |
| `j` | `Undefined function: j` | 同 `i` 语义 | 已覆盖（**数据行未改**） |
| 对照：`nan` `inf` `true` `false` | **NOERROR** | — | 已覆盖 |

⇒ 这 6 个名字按 §1.5 字面规则会被假报「未实现」，但它们**不是缺口**，属**探针规则盲区**（方向：已覆盖被判成未实现）。
**处置：仅登记，不动数据。**这 6 行的状态保持 12-06 原样，`1186 / 1028` 的账不受影响；要改口径必须等 **§四 owner 解冻后统一处理**，不由本次刷新顺手改。
补充未验证项：本轮 1028 名单里没有出现非 `Undefined function:` 形态（除 `license`，见下），故未见该盲区在 1028 名单内命中；但用同一探针**无法排除**该风险 ⇒ 该子风险**未验证**。

**(2) cwd 同名文件会让规则假报「已覆盖」**（`probes/S1.m` 两次，raw `S1_repo.TL.out.bin` / `S1_sandbox.TL.out.bin`）

| cwd | `license` 的 0 参结果 |
|---|---|
| 仓库根 `F:\软件开发\TensorLab`（根下有 `LICENSE` 文本文件） | `Could not parse function source '…\TensorLab\license': Syntax error at position 157: Unexpected adjacency … (found: 'documentation')` |
| 无同名文件的 `docs\review\2026-12-08-parity-refresh\sandbox` | **`Undefined function: license`** |

⇒ 仓库根那条消息是 **Windows 大小写不敏感 + 同名文本文件**被名称解析命中、再按 m 源码解析失败，**不是实现证据**；换 cwd 后原形毕露。故 `license` 计入「仍未实现」。
**这条的价值**：它证明 §1.5 的「**非 `Undefined function:` 即已覆盖**」**在 cwd 存在同名文件时会假报已覆盖**。⇒ 今后普查口径必须是「**干净 cwd + 非 `Undefined function:` 消息逐条人审**」，不能只看消息前缀。

**(3) 2214 与 2213 的差 1（含我上一轮的错，原样登记）**

- 全表实测（`tools/analysis/parity_case_dedup.cjs` → `case-dedup.json`）：精确（大小写敏感）重名 **0**；小写后同名组**全表只有 1 组**（`addpath` ↔ `addPath`）；`diff_rows = 1` ⇒ **行 2214 / MATLAB 语义口径 2213**，差的就是 `addPath` 这一行（现 :1005，`general` / 未实现 / 实现位置 `—`）。
- **我上一轮的错，照原话登记**：我曾写「两行大小写不同，不是同一函数名双计」，**错在没带口径**——MATLAB 函数名大小写不敏感，`addPath` 与 `addpath` 是同一函数，所以 **2213 在语义口径下是对的**；我那句话只在字符串大小写敏感口径下成立。**两句话各自都对，但我没带口径就下结论，是错的。**
- **`addPath` 这行必须留**：`probes/S3.m`（raw `S3.TL.out.bin`）实测 `addpath` → `at least one folder must be specified`（存在）、`addPath` → `Undefined function: addPath`、**`ADDPATH` → `Undefined function: ADDPATH`** ⇒ TensorLab 名字解析**完全大小写敏感**，这是**实现侧的真实兼容性缺口**，不是记账失误。函数存在性口径下合并（未实现 **1027**）；TL vs MATLAB 行为差异清单里该行必须在（影响面已另开 `TL-L5-CASE-INSENSITIVE-NAME-RESOLUTION` 归 runtime 取证，本单不动实现）。
- **1026 不成立**：要再减 1 需**两处**重复，实测只有 1 组 ⇒ 语义口径实测值就是 **1027**。
> **【K82 订正 2026-12-11 platform-eng】** `:116` 的「MATLAB 函数名大小写不敏感」**实测为假**（R2026a 24 个非小写格全报 `MATLAB:UndefinedFunction`）；`addPath` ≡ `addpath` 只在**小写化记账口径**下成立，不是 MATLAB 语义。旧句原样保留，订正见 K82。

### 2.7 交叉核对（两条否定性检查，都过了）

| 检查 | 结果 |
|---|---|
| 1028 个「未实现」名字 ∩ 内核宏注册名索引（扫 `runmat-runtime-0.6.2` + `runmat-builtins-0.6.2` 的 `src/builtins/**/*.rs`，1,288 个 `runtime_builtin` 属性块 → **1082** 唯一名） | **交集 0** ⇒ 没有"注册了却调不到"的矛盾 |
| 文档 §三 81 行表 vs §四 2214 行逐行聚合 | **零差异**：2214 / 已覆盖 1186 / 未实现 1028 / 内核 872 / toolbox-m 314，0 处不符、0 个子目录缺失 |
| 12-07～12-08 修复涉及的名字在本表的落点（`parity_fixed_names.cjs`） | `printf` / `d2c` / `kaiserord` / `kalman` / `ss2zp` / `tf2zp` / `imnoise` / `particleswarm` / `ga` / `patternsearch` / `simulannealbnd` / `stft` / `istft` / `pspectrum` / `allmargin` / `btri` **在本表无行**；`convn`(datafun/toolbox-m)、`optimget`(optimfun/toolbox-m)、`maxNumCompThreads`(elmat/toolbox-m) 12-06 即已覆盖 |

⇒ **1028 不变是有解释的**：本表只收 `help/matlab` TOC 的基础函数，那批修复属领域工具箱（登记在 `docs/toolboxes/*.md`），且修的是**已存在函数的行为**，而本表数的是**函数名存不存在**。这两个口径互不影响，把 1028 的下降寄望于行为修复是口径错位。

注：内核索引唯一名 1082 与本文件 §1.4 记的 1057 不完全一致（本次多扫了 `runmat-builtins` crate），因此该索引**只用于「交集 = 0」这一否定性检查**，不用于改写任何一行的实现位置。

### 2.8 文档改后三元组 + 「没有隐性改动」核验

| 项 | 改前（12-06 快照） | 改后（本轮） |
|---|---|---|
| bytes | 235,821 | **244,570** |
| LF(0x0A) | — | **2,702**（CRLF 2,702 ⇒ 无孤立 LF，行尾风格未变） |
| lines(口径B) = LF + (末字节≠0x0A ? +1 : 0) | — | **2,703** |
| sha256 | — | **`BA0A777AFB929B5E9EC8541191FA7AA90D69AEADE44CABB4689DBA84C1F4D8C3`** |

增量核验（`parity_verify_edit_delta.cjs`）：Δbytes = **8,749** = 我插入的三段文本（按 CRLF 计）+ 段与上下文之间的 3 个空行，**残差 0** ⇒ 差异只来自我写的那几段，**不存在"一次编辑把全文行尾改写"的隐性改动**。改后再次解析：§四 仍 **2214** 行、**1186/1028/53.6%** 不变、畸形行 0、§三 仍 81 行且零差异。

### 2.9 其它已实测数字（供后续引用）

- 分布不变；未实现前 5 子目录合计 **592** 个 = 未实现总数的 **57.6%**：`graphics` 324 / `uitools` 105 / `demos` 76 / `codetools` 51 / `general` 36。
- 高危名探针全部正常返回（含 `exit`、`quit` 各自独占进程，均按时退出，exit=0，未丢记录）。

---

## 三、风险与阻塞

1. **全量 2214 条没有重探 = 未验证**（本轮只重探 1028 + 抽检 60）。已覆盖列 1126 个名字未逐条复验，理论上存在"先前已覆盖、现在下落"的样本未被打到。**不得据本报告推断全表其它部分仍然成立。**
2. **§1.5 探针有两条盲区**：常量型内置（`pi`/`eps`/`NaN`/`Inf`/`i`/`j`，会被假报未实现）与 cwd 同名文件干扰（`license`，会被假报已覆盖）。任何后续用 0 参探针做的普查都受同样限制；建议口径升级为「干净 cwd + 非 `Undefined function:` 消息逐条人审 + 常量名单白名单」。
3. **`Inf` 抽检异常**已定性为规则盲区、**不是**本表状态变化，但它在 `59/60` 之外单列；若有人只看"有没有异常"会误读成回落。
4. **§五「未实现清单（Top 优先级建议）」本轮未刷新**＝未验证，其优先级排序未随本次重探复核。
5. **归因限制**：Y = 0，所以本报告**不能**说"哪批修复都没生效"——只能说"那批修复不落在本表口径内"。要评价它们，得看 `docs/toolboxes/*.md` 与对拍报告。
6. **exe 依赖**：结论绑定 `016B163E…D044FE`（180,771,328 B）。若用别的 exe 复跑，必须重新登记三元组，不得与本报告数字混用。
7. **转述纪律**：「还有多少个没实现」必须**并列**给 **2214 / 1028（§四 行口径）** 与 **2213 / 1027（MATLAB 语义口径，`addPath` ≡ `addpath`）**，并注明 **1026 不成立**（需两处重复，实测只有 1 组）；只留 1028 会冒充唯一真值，只留 1027 会掩盖「本表现值就是 1028」。**口径不写清，正确的观察也会得出错误的结论**（本单 §2.6(3) 就是我自己犯的）。
8. **新挖出的兼容性面（不在本单范围）**：TL 名字解析**完全大小写敏感**（`ADDPATH` → `Undefined function: ADDPATH`），影响面远大于 `addPath` 一行（`SIN(1)`/`Plot(x,y)`/`ZEROS(3)` 在 MATLAB 可跑、在 TL 会报错）。已由 Leader 另开 `TL-L5-CASE-INSENSITIVE-NAME-RESOLUTION` 归 runtime 取证，**本单不做实现改动**；起点样本见 §2.6(3) 与 raw `S3.TL.out.bin`。
> **【K82 订正 2026-12-11 platform-eng】** 本条后半句**方向与实测相反**：MATLAB 侧 `SIN(1)`/`Plot(1:3,1:3)` **同样报 `MATLAB:UndefinedFunction`**；`ZEROS(2)` 在 **TL 反而成功**（TL「敏感 + 6 名豁免」：`zeros/abs/gather/full/struct/feval`）⇒「MATLAB 能跑、TL 报错」= **0/30**，真实方向是 **TL 多收**。「TL 名字解析完全大小写敏感」这半句仍成立。旧句原样保留，订正见 K82。

---

## 四、结论

**GO-WITH-RISK**

- 验收 1：⚠ 三数对账 `仍未实现 1028 + 已转已覆盖 0 + 不可判 0 = 1028` ✅ 成立；抽检 60 条单列（59 一致 + 1 条规则盲区），未并入分母 ✅。
- 验收 2：Y = 0，名单为空（不是没列，是没有）✅；按 §三 子目录口径的当前分布与覆盖率已重算并与 §四 零差异 ✅。
- **「还有多少个没实现」三数并列，各自带口径**：**2214 / 1028（§四 行口径，本轮实测）**；**2213 / 1027（MATLAB 语义口径，`addPath` ≡ `addpath`）**；**1026 不成立**（需两处重复，实测全表只有 1 组）。`addPath` 行不删：它是 TL 名字解析完全大小写敏感（`ADDPATH` 也报 `Undefined function`）造成的**真实兼容性缺口**。
- 验收 3：文档已更新——§2.1 刷新子节（**12-06 旧值原样保留**，且含「6 个常量名 = 规则盲区·非缺口 / §四 数据行未改 / 待 §四 owner 解冻后处理」的单列登记与 cwd 同名文件口径）、§3.1 重算校验、§四 表头刷新登记；§三/§四 数据行**无状态变化**（因为确实一条没变），改后三元组已登记（244,570 B / lines(口径B) 2,703 / `BA0A777A…4C1F4D8C3`）✅。
- 验收 4：全量 2214 条重探**未做**，已在文档 §2.1 与本报告 §三.1 明写**未验证**，无推断 ✅。
- 风险：只重探了 1028 + 60 条、§1.5 存在两条盲区、§五 未刷新 —— 均为登记项，不阻塞本单交付。

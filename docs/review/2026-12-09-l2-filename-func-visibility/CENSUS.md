# FILENAME 单 · 前置普查三清单（只读取证，源码零改动）

生成：2026-12-09 21:46–21:52 · numeric-core-lead
任务：`TL-L2-FILENAME-FUNC-VISIBILITY` 前置普查（Leader 21:37 裁 A，并**加硬要求**：必须含「修后由能跑变报错的 `.m` 清单 + 每个文件当前调用形态」）
性质：**文本级普查**（不是数据流、不是实跑）。本件**不构成修复授权**，只提供裁决依据。

---

## 0 结论摘要（先给裁决点）

| 问题 | 答案 | 依据 |
|---|---|---|
| 「文件名 ≠ 文件内第一个函数名」的 `.m` 有多少 | **12 个** | 清单 A |
| 它们在哪 | **全部在 `docs/review/**/probes/` 下的取证探针**，**产品代码 0 个** | 清单 A 的根分布 |
| 现有「跳文件调 local function」的调用点有多少 | **18 处，落在 3 个文件** | 清单 C / D |
| 它们在哪 | **全部在 `docs/review/2026-12-07-emptyarg-singleout-cells/` 与 `docs/review/2026-12-08-solver-zeroarg/`** | 清单 D |
| **产品代码（toolbox / tests / demos / dist / frozen / bench / repro）会不会因修可见性而由能跑变报错** | **不会。A = 0，C = 0** | 清单 A/C 的根分布 |
| 因此该单的「破坏性变更」风险等级 | **从「可能需用户批的契约类变更」降为「仅需清理/保留 15 个 docs 探针文件」** | 见 §6 |

**一句话**：可见性规则对齐 MATLAB 之后，**产品代码零回归**；会被打断的只有 `docs/review` 下 12 个探针文件里的 15 处内部调用形态（其中 3 个文件共 18 个调用点）。裁决「修 / 只登记」时，代价面就是这 15 个**证据工件**，不是产品功能。

---

## 1 方法与扫描面

### 1.1 扫描面（显式排除，避免被当成全库穷尽）

- 扫描根：`bench`、`demos`、`dist`、`docs`、`frozen`、`repro`、`tests`、`toolbox` + 仓根 `.m`
- **排除**：`.tmp`、`target`、`third_party`、`.agents`、`.trae-html-share-packages`、`.probe`、`.screenshots`、`.cargo`、`.github`
- `.m` 文件总数 **1,697**；其中**含函数声明 899**、**纯脚本 798**
- 排除 `.tmp`（1,484 个 `.m`）的理由：那是本轮取证工件目录，不是产品树；**若日后要把它纳入，须重跑，本件的 0 结论不覆盖它**

### 1.2 解析规则（可复算）

1. 函数声明：`^\s*function\s+(?:(?:\[[^\]]*\]|[A-Za-z_]\w*)\s*=\s*)?([A-Za-z_]\w*)`
   —— 同时覆盖 `function f(x)`、`function y = f(x)`、`function [a,b] = f(x)`、`function f`。
2. **首个**声明 = 主函数；其后声明 = local。
3. 「可调用」判据（MATLAB 语义）：存在某文件，其**主函数名 == 文件名 stem**。
4. 调用点识别：`(?<![A-Za-z0-9_.])([A-Za-z][A-Za-z0-9_]*)\s*\(`，并：跳过整行以 `%` 开头的行、跳过 `function` 声明行、按首个 `%` 粗切行尾注释。
5. 判「跳文件调 local」：调用名 **不是** 任何文件的「可调用主函数名」，且 **是** 某**别的**文件的 local。

### 1.3 精度边界（必须随数字一起读）

- 这是**文本级**普查：注释/字符串里出现的 `name(` 已按 `%` 粗切过滤，但 **`%` 出现在字符串字面量内**时会被误切（可能**漏**调用点，不会因此**多**报调用点）。
- 不做**路径解析**：同一名字在多个目录各有一份 `N.m` 时，本件只关心「可调用性」，不判「实际加载哪一份」（那是 `TL-K13-DIR-FUNC-BINDING` 的范围）。
- ⇒ 清单 A/C 的每一行都带**原文行**，供人工逐行复核；本件标「**未逐行人工复核**」的项不得单独作为结论引用。

---

## 2 清单 A：文件名 ≠ 首函数名的 `.m`（**12 个，全在 docs 探针**）

| # | 文件 | stem | 声明的首函数 | 行 |
|---|---|---|---|---|
| 1 | `docs/review/2026-12-07-emptyarg-singleout-cells/cell_myprobe.m` | `cell_myprobe` | `myprobe` | 1 |
| 2 | `docs/review/2026-12-08-failed-run-vars-binding/mlv_driver.m` | `mlv_driver` | `mlv_fmt` | 42 |
| 3 | `docs/review/2026-12-08-failed-run-vars-binding/mlv2_driver.m` | `mlv2_driver` | `mlv_fmt` | 40 |
| 4 | `docs/review/2026-12-08-failed-run-vars-binding/mlv3_driver.m` | `mlv3_driver` | `mlv_fmt` | 40 |
| 5 | `docs/review/2026-12-08-failed-run-vars-binding/mlv4_driver.m` | `mlv4_driver` | `mlv_fmt` | 41 |
| 6 | `docs/review/2026-12-08-premise-audit/probes/pa_fnA.m` | `pa_fnA` | `fnA` | 1 |
| 7 | `docs/review/2026-12-08-premise-audit/probes/pa_fnB.m` | `pa_fnB` | `fnB` | 1 |
| 8 | `docs/review/2026-12-09-argc-identifier-family/probes/argc_localfn.m` | `argc_localfn` | `f_plain` | 28 |
| 9 | `docs/review/2026-12-09-argc-identifier-family/probes/argc_ns_extra.m` | `argc_ns_extra` | `g_nin` | 34 |
| 10 | `docs/review/2026-12-09-argc-identifier-family/probes/argc_ns_extra2.m` | `argc_ns_extra2` | `g_nin` | 18 |
| 11 | `docs/review/2026-12-09-format-compact-loose/k13_probe_calls_user_fn.m` | `k13_probe_calls_user_fn` | `k13_probe_inner` | 1 |
| 12 | `docs/review/2026-12-08-solver-zeroarg/zaw2.m` | `zaw2` | `ztry` | 1 |

**根分布：`docs` = 12；`toolbox` / `demos` / `tests` / `dist` / `frozen` / `bench` / `repro` = 0。**

**注意**：其中多数是**故意**做成「stem≠首函数名」的探针（就是要测这种布局）。它们本来就不该被外部按函数名调用；问题是**谁在调它们** → 见清单 C/D。

---

## 3 清单 B：local 函数声明（95 处 / 71 个唯一名）

根分布：`toolbox` 60、`dist` 22、`frozen` 4、`repro` 3、`docs` 3、`bench` 2、`tests` 1。
**这些 local 没有一个被别的文件调用**（清单 C 在 `toolbox`/`tests`/`dist`/`frozen`/`bench`/`repro` 上 **0 命中**）。
⇒ 产品树里的 local 函数都是**文件内自用**，这与 MATLAB 语义一致，**修可见性不会打断它们**。

---

## 4 清单 C：跨文件调用 local / 调用「错名主函数」的调用点（**18 处 / 3 个文件，全在 docs**）

### 4.1 `docs/review/2026-12-07-emptyarg-singleout-cells/cell_m9.m`
- `L4: myprobe(` → `CALLS_MISNAMED_PRIMARY`，声明于 `…/cell_myprobe.m`（stem `cell_myprobe`，首函数 `myprobe`）

### 4.2 `docs/review/2026-12-08-solver-zeroarg/za12_body_bisect.m`（13 处）
- `L5–L17: ztry(` → `CALLS_MISNAMED_PRIMARY`，声明于 `…/zaw2.m`（stem `zaw2`，首函数 `ztry`）

### 4.3 `docs/review/2026-12-08-solver-zeroarg/za14_stack_which.m`（4 处）
- `L2–L5: ztry(` → 同上

**形态说明（Leader 加的那条硬要求）**：这 3 个文件全部是**「调用方与被调用方同名不同 stem」的探针**——它们**依赖**当前宽松行为：调用方文件里根本没有 `ztry`/`myprobe` 的定义，靠 TL 按名字全局解析命中 `zaw2.m`/`cell_myprobe.m` 里的函数。
⇒ 修可见性后，这 18 处会**由「能跑」变「报错」**（`MATLAB:UndefinedFunction` 或等价）。这正是 Leader 要的量化答案。

---

## 5 清单 D：修后由「能跑」变「报错」的文件清单（**3 个**）

| 调用方文件 | 命中数 | 调用形态 |
|---|---|---|
| `docs/review/2026-12-07-emptyarg-singleout-cells/cell_m9.m` | 1 | `L4:myprobe(CALLS_MISNAMED_PRIMARY)<-cell_myprobe.m` |
| `docs/review/2026-12-08-solver-zeroarg/za12_body_bisect.m` | 13 | `L5–L17:ztry(CALLS_MISNAMED_PRIMARY)<-zaw2.m` |
| `docs/review/2026-12-08-solver-zeroarg/za14_stack_which.m` | 4 | `L2–L5:ztry(CALLS_MISNAMED_PRIMARY)<-zaw2.m` |

**外加**：若修复同时强制「主函数名必须等于文件名」，则 §2 的 12 个文件**自身**也不再能被按声明名调用——但它们本来就只能被上面 3 个文件调用，**不额外扩大破坏面**。

---

## 6 影响面结论与建议（供 Leader 裁，不代替裁）

1. **产品代码零回归**：`toolbox`(529) / `tests`(61) / `demos`(10) / `dist`(231) / `frozen`(116) / `bench`(1) / `repro`(5) 上，A=0、C=0。
2. **破坏面 = 15 个 docs 探针文件**（12 个错名 + 3 个调用方；调用点 18 处），全部是**历史取证工件**，不是被测产品。
3. ⇒ 该单 §4 原先担心的「破坏性变更 / 需用户批的契约类改动」**在本仓现状下不成立**；代价从「用户裁决」降到「**处置 15 个证据文件的调用形态**」。
4. 处置选项（我不选，交你裁）：**(a)** 这 3 个调用方探针改为「同 stem 直接定义」后保留（保持可跑）；**(b)** 标为「修复后预期报错」并保留原样作为**该修复的反向证据**；**(c)** 归档到 `frozen/` 不再跑。
5. **附带发现（不属可见性，但同族，单独登记，不并单）**：跨文件**同名主函数**共 **358 处**（`dist`↔`frozen` 101、`dist`↔`toolbox` 107、`dist` 内部 103、`docs`↔`toolbox` 17、`toolbox` 内部 17、`docs` 内部 7、`dist`↔`docs` 2、`dist`↔`repro` 3、`repro` 内部 1）。其中 **`toolbox` 内部 17 处**是最值得注意的（同目录树内同名两份 ⇒ 加载靠路径顺序），属 **K13 目录级绑定**同族，**本单不处理**。

---

## 7 证据（三元组；raw 在 `.tmp\k13\census\`）

| 文件 | BYTES | LF | CR | sha256 |
|---|---|---|---|---|
| `charvis-A-misnamed-20261209-2155.realtab.tsv` | 1,332 | 13 | 0 | `EA51F2722BE6B7F2D15EAA44BBDF5FF424E52DC25190B094CE7E2EDC6B4FC847` |
| `charvis-B-locals-20261209-2155.realtab.tsv` | 9,012 | 96 | 0 | `2B21DB798A3EB9E4D8E085DAFEFCEA8FCC9432D1058826790934A7A34A1215D4` |
| `charvis-C-crossfile-20261209-2155.realtab.tsv` | 3,268 | 19 | 0 | `C71F05B416678592E3F3F7093805DF093D72DB4612209A1715F07A1612B5ED46` |
| `charvis-D-break-20261209-2155.realtab.tsv` | 1,675 | 4 | 0 | `3FDC779BF704CD89F0286CDFD5DA3FD5CEAD41A7F6854CC2C5347511E2F7E07D` |
| `charvis-E-dup-primary-20261209-2155.realtab.tsv` | 37,533 | 359 | 0 | `7E97FED6763B043F3EDC853F5D410BF9356FB38A644D64CE11A3A29499CA8CBF` |
| `charvis-census-20261209-2155.summary.txt` | 659 | 24 | 0 | `42228820AF7099DF194D8761AD00ED935804C78A4F002C62F85168678691A308` |
| `charvis-retab-20261209-2155.log.txt` | 1,276 | 15 | 0 | `69CA6F29419CC02DDA7807DC68CA9A66FF528B3D521445767EFF1204A554DF89` |

脚本：`.tmp\k13\census_fname_visibility.ps1`（v1，仅 toolbox/demos/tests）、`census_fname_visibility2.ps1`（v2，全库排除表）、`census_retab.ps1`（伪 TSV → 真 TAB）。

字段自检（retab 日志原文）：五份均 `ROWS_WITH_WRONG_FIELD_COUNT=0`；A/B 各 5 字段、C 6 字段、D/E 各 3 字段，与表头一致。

---

## 8 自认账（本轮第二次犯同一个坑）

**我又写出了伪 TSV**：五个 `-f` 格式串用了**单引号**，PowerShell 里单引号内的 `` `t `` 是**字面反引号+t**，不是 TAB。这与本单早前已登记过的「伪 TSV」是**同一个坑，我第二次踩**。
处置：原件保留（不删、不改），另出 `.realtab.tsv` 真 TAB 版本并做字段数自检；两份并存，报告只引 `.realtab.tsv`。
教训（写进方法节）：**格式串一律双引号，或干脆用 `[char]9` 拼接**——不要相信「我记得单引号里也能转义」。

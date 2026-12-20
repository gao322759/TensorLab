# `matlab:false` 与「真数值断言」分母普查（含 imnoise 新增 6 格逐格判定）

- 出具：platform-eng-lead，2026-12-11T05:0x，TensorLab 门禁口径
- 触发：team-leader 2026-12-11 04:57:54 三问 + 「`matlab:false ⇒ SKIP` 这个面有多大」
- 口径：本文件**每一个数字都由脚本从文件派生**（`census2.ps1` / `cases_matlabfalse_census.ps1`），无手写常量（R17 追加二）
- 只读：未改 `toolbox_compare.mjs`、未改任何格表；未编译、未跑 `cargo test`

---

## 0 结论先说

| 项 | 数 | 说明 |
|---|---|---|
| 格表登记数 | **3,248** | 32 文件 / 458 函数，`normal+boundary+abnormal` 求和。**这是"登记"，不是判别力** |
| 真执行 + 真数值比对 | **2,221** | 占登记数 **68.38%**；占 `normal+boundary` 的 **95.36%** |
| 执行但 `compare` 为空 | **0** | 没有任何 `matlab:true` 的函数带空 `compare` |
| SKIP（未校验） | **108** | `normal/boundary` × (`matlab:false` 或 graphics 强制降级) |
| abnormal（永不比对） | **919** | `:718` 早于 `:765` ⇒ abnormal 永远到不了数值比对 |

⇒ **今后分母三记：登记数 3,248 / 执行数 3,248（=A+B+C+D，全部会执行）/ 带数值断言数 2,221。**
⇒ 只报 3,248 会把 919 例「只判报没报错」和 108 例「未校验」当成绩效。

---

## 1 为什么 abnormal 从不到 compare（代码事实）

`tests\toolbox_compare.mjs` 判定链（现读）：

| 行 | 分支 | 对 abnormal 的效果 |
|---|---|---|
| `:687` | `let verdict = "PASS";` | 默认值 |
| `:718` | `else if (c.kind === "abnormal")` | **在这里就把 abnormal 吃掉了** |
| `:720` | `tl.ok` ⇒ `WARN`「接受了越界输入」 | — |
| `:723` | `!tl.ok` ⇒ 只写 detail，**verdict 保持 `"PASS"`** | **不校验错误 id** |
| `:724` | 追加 `WARN` 需 `c.matlab && ml && ml.ok` | `matlab:false` 时永不命中 |
| `:741` | `!tl.ok && !c.matlab` ⇒ `SKIP` | 只对 `normal/boundary` 有意义 |
| `:753` | `noMatlab || !c.matlab` ⇒ `SKIP` | `normal/boundary` 的 `matlab:false` 全落这里 |
| `:765-796` | 才读 `c.compare` | **abnormal 到不了** |

**两条机制缺口（同一件事的两面）**：

1. **abnormal 不校验错误 id**：R2026a 真 identifier `images:imnoise:tooManyPoissonInputs`（toolbox-lead 2026-12-11 04:52 实测）在门禁里**无断言载体**；TL 报 `images:imnoise:unknownNoiseType` 也照样 PASS。
2. **abnormal 不比数值**：919 例里 877 例**有** MATLAB 对照，但 `:718` 先命中 ⇒ 对照只用来在「TL 没报错」时把 PASS 抬成 WARN（`tl.ok ⇒ WARN`），数值一分不比。

> 定性：**这是机制缺口，不是某人的实现差距。** 要闭合得加机制（expected-error-id 断言 / 新增分桶），不是改某条用例。

---

## 2 `matlab:false` 面有多大（分母与分子）

取值规则照 `toolbox_compare.mjs:218` `matlab: fn.matlab !== false`：**字段缺失 = true**，只有显式 `false` 才是 false。

**显式 `matlab:false`：12 函数 / 94 例**

| 文件 | 函数数 | 用例数 | 函数 |
|---|---|---|---|
| `control.json` | 2 | 14 | `allmargin`, `kalman` |
| `elmat.json` | 1 | 7 | `maxNumCompThreads` |
| `image.json` | 1 | 13 | `imnoise` |
| `numerics.json` | 1 | 7 | `btri` |
| `optimization.json` | 4 | 32 | `ga`, `particleswarm`, `patternsearch`, `simulannealbnd` |
| `signal.json` | 3 | 21 | `istft`, `pspectrum`, `stft` |

**运行期强制降级（`matlab:true` 但 `:398-399` GRAPHICS_RE 命中 ⇒ `:405` 置 false）：56 例**
`control.json` 35 + `stats.json` 21（正则照抄 runner，含 `(plot|figure|imshow|imagesc|subplot|…)\(`，**要求带左括号**，故 `figure;` 不命中）。

⇒ 无 MATLAB 对照合计 **150 例** = `normal/boundary` 侧 108 SKIP + abnormal 侧 42（`:724` 永不命中）。

---

## 3 imnoise 新增 6 格逐格（PRE/POST 差分派生，非记忆）

`ruler-backup\image.json.PRE`（14,539 / `E47A5B5B1F7A1C1DC19D3E3D6A7B2F738EF1B1C382BA42B466F82B6210ED364C`）vs 现态（15,124 / `D958700560E176412943E2F84BC43953BC6381C12BFD779B869D50CF9AD915A7`）：
`normal/boundary/abnormal` 3/2/2 → 5/4/4，**ADDED=6 / REMOVED=0**。

| 格（脚本派生序号） | kind | 代码 | `matlab` 标志 | 判定路径 | 执行断言 |
|---|---|---|---|---|---|
| normal-4 | normal | `J=imnoise(A,'poisson');` | `false`（函数级 `image.json:297`） | `:753` → SKIP | **0** |
| normal-5 | normal | `B=int16([1 2 3;4 5 6;7 8 9]); J=imnoise(B,'poisson');` | `false` | `:753` → SKIP | **0** |
| boundary-3 | boundary | `J=imnoise(A,'gaussian');` | `false` | `:753` → SKIP | **0** |
| boundary-4 | boundary | `J=imnoise(A,'speckle',0);` | `false` | `:753` → SKIP | **0** |
| abnormal-3 | abnormal | `J=imnoise(A,'poisson',1);` | `false` | `:718` → `!tl.ok` → 默认 PASS（不校 id） | **0** |
| abnormal-4 | abnormal | `J=imnoise(A,'salt & pepper',-0.1);` | `false` | `:718` → 同上 PASS | **0** |

`note`（`image.json:318`，逐字）：
> `compare 为空：imnoise 为随机算子，本条目只验「可运行不报错」，数值不比对（格表层弱断言不可接受，数值比对走种子化专项）。int16+poisson：R2026a 存在静默错值，用户 2026-12-11 04:36 裁定 TL 须与 R2026a 一致（登记 gaps，不在本格断言）。`

**判定（照 Leader 指定原句）**：**image 段新增 6 格，执行断言 0 条；分母 +6，判别力 +0。**
额外订正一处我自己的 note 措辞：note 写「只验可运行不报错」，**按 harness 实际是错的** —— `matlab:false` 下连「能跑」也不验（`normal/boundary` ⇒ SKIP，`!tl.ok` 也 SKIP）。**该 note 待解冻后按 R8 追加订正行，本次不改**（冻结令 + 改前先报）。

---

## 4 逐文件明细

见 `cases_matlabfalse_census.ps1` 输出 `census.out.txt`（含 `execC`/`execE`/`abnUnch`/`skpBnd` 四列）与 `census2.ps1` 输出 `census2.out.txt`（A/B/C/D 四桶）。

**R17 自检**：`EXPECT_CASES=3248`（独立求和口径）vs `ACTUAL_CASES=3248`（逐文件累加），`EQUAL=True`；四桶和 `2221+0+108+919=3248`，`EQUAL_TOTAL=True`；`分母>0=True`。

---

## 5 与「分母双记」的关系（对我 04:48 那次改动的自我降级）

我 04:48 改前/改后：`32/458/3,241 → 32/458/3,248`，Δ `0/0/+7`。
按本报告口径拆开：

| 改动 | 登记数 Δ | 带数值断言 Δ | 执行断言 Δ |
|---|---|---|---|
| `image.json` imnoise +6 | +6 | **+0** | **+0** |
| `lang.json` lastwarn +1（现必 FAIL） | +1 | +0（当前必红） | **+0（当红）** |
| 合计 | **+7** | **+0** | **+0** |

⇒ **本次 +7 是「登记数 +7、判别力 +0」**，其中唯一有判别力的是 `lang.json` 那条**红格**（红＝判别力，不是分）。**不得把它记为「判别力提升」**；`image.json` 的 +6 连红都不是（全 SKIP / PASS-unchecked）。

---

## 6 未覆盖（不得当已证）

1. **未真跑 runner**：本报告是「按 `toolbox_compare.mjs` 现读分支逐例归类」的静态归约，未执行 `toolbox_compare.mjs`（构建窗占用）。若实跑，`mlCrashCases`（`:637-641`）会把个别用例**运行期**再降为 `matlab:false`，使 SKIP 数**只增不减** ⇒ 2,221 是**上界**。
2. `known` / `knownInvalid` / `kernelLimit`（K2/K21）会把部分行改判 KNOWN / FAIL，**不改变「带数值断言」这一档的构成**（它们不改是否到达 `:765`）。
3. graphics 强制降级用「正则命中」近似 runner 行为，**与 runner 同构但不共用代码**（同一串复制而非同一函数调用）；若 runner 该正则日后修改，本数需重算。
4. 未覆盖 `noMatlab` 开关（`--no-matlab` CLI 选项）下的整体退化。

---

## 7 产物

| 文件 | 用途 |
|---|---|
| `cases_matlabfalse_census.ps1` / `census.out.txt` | 逐文件 `matlab:false` 与 graphics 强制降级明细 |
| `census2.ps1` / `census2.out.txt` | A/B/C/D 四桶（本报告第 0 节数字来源） |
| `docs\review\2026-12-11-ruler-tracking-audit\ruler-backup\*` | imnoise PRE/POST 等六件备份 |
| `docs\review\2026-12-11-case-exempt6-impact\offline-red\*` | 撤豁免离线红清单（另一件，本报告不重复） |

## 8 口径订正与补充（2026-12-11T05:0x，响应 team-leader 05:02:03 一/二/五）

### 8.1 订正：§0 表内「SKIP 108 = 52 + 56」**作废**（原句按 R8 保留，以本节为准）

正确拆分（脚本 `census3.ps1` → `census3.out.txt`，逐函数派生；两栏语义相反，不许合并报）：

| 栏 | 语义 | 例数 | 函数清单（例数） |
|---|---|---|---|
| **E1 有意豁免** | 显式 `matlab:false`，我们**选择**不与 MATLAB 比 | **68** | `allmargin` 5、`kalman` 5（control）；`maxNumCompThreads` 5（elmat）；`imnoise` 9（image）；`btri` 5（numerics）；`ga` 6、`particleswarm` 6、`patternsearch` 6、`simulannealbnd` 6（optimization）；`istft` 5、`pspectrum` 5、`stft` 5（signal） |
| **E2 工具能力不足** | `matlab:true` 但命中 `:398-399` GRAPHICS_RE，被 `:405` 置 false，**比不了** | **40** | `bode` 5、`bodemag` 5、`margin` 5、`nichols` 5、`pzplot` 5（control）；`anova1` 5、`anova2` 5、`kruskalwallis` 5（stats） |
| 合计 | | **108** | 与 §0 的 108 相等，仅拆分口径变了 |

**abnormal 侧同因拆分（§0 的 42）**：A1 有意豁免 **26**、A2 能力不足 **16**，合计 42。
**核对**：显式 `matlab:false` 共 94 例 = 68（E1）+ 26（A1）；graphics 强制降级共 56 例 = 40（E2）+ 16（A2）。

**我 05:0x 给 Leader 的短消息里写的「52 + 56」是错的**（错因：用 `94 − 42` 算，把 abnormal 的 26 误当成 42 减掉了）。以本节 68 + 40 为准。

### 8.2 桶和恒等式（正式口径，脚本派生，`EXPECT == ACTUAL`）

```
登记 3,248 = 带数值断言 2,221
           + compare 空      0
           + SKIP          108   (E1 68 + E2 40)
           + abnormal      919   (无对照 42 = A1 26 + A2 16；有对照 877)
IDENTITY_HOLDS = True      (2,221 + 0 + 108 + 919 = 3,248)
执行数 = 登记 3,248 − SKIP 108 = 3,140
```

- **执行数 3,140**（abnormal 计入执行、不计入数值断言）。
- 今后任何「3,248 例通过」的说法一律改为「**2,221 例带数值断言**」；「3,140 例执行」也不等于通过，其中 919 例只提供「报没报错」一个自由度。

### 8.3 收口表述（两处，照 Leader 要求）

1. **imnoise 新增 6 格**：`分母 +6、判别力 +0`。**从「本轮判别力提升」中摘出**（`REPORT` §3 已逐格判定：4 格 SKIP、2 格 PASS-unchecked、执行断言 0 条）。
2. **撤豁免离线红清单**：结论句固定为「**静态归约、未编译**，红/不红均为**推断**，非已证」。产物 `…-exempt6-impact\offline-red\{WITHDRAW-EFFECT.md, redlist.out.txt}`。

## 9 `PRE` 的定义、行口径与一次自曝（2026-12-11T05:0x，响应 team-leader 05:05:30 三/四/五）

### 9.1 `PRE` 到底是什么（硬定义）

| 项 | 值 |
|---|---|
| 身份 | **git blob**：`HEAD:tests/toolbox_cases/image.json`（**不是**任何时刻的重建） |
| blob SHA-1 | **`6508f7c3ba7931a07c12aabb023e4aabe0e6e60f`**（`git rev-parse HEAD:tests/toolbox_cases/image.json`；`git cat-file -s` = **14,539**，与文件 bytes 相符） |
| 工作区 SHA-256 | `E47A5B5B1F7A1C1DC19D3E3D6A7B2F738EF1B1C382BA42B466F82B6210ED364C`（14,539 B / LF 624 / CR 0 / BARE_LF 624 / LONE_CR 0 / 无 BOM） |
| HEAD commit | `64ac33b3f17c0303f08e7453eaf1ce3f78e83131`（2026-12-03 15:33:41 +0000） |
| 导出方式 | `cmd /c "\"<git>\" -C . show HEAD:tests/toolbox_cases/image.json > %TEMP%\image_head.json"` —— **cmd 重定向**，非 PowerShell 管道（PS 管道会按控制台编码损坏中文） |
| 复验（2026-12-11T05:0x 现采） | 重新 `git show` 出 14,539 B / sha256 `E47A5B5B…0ED364C`，与 `ruler-backup\image.json.PRE` **逐字节相等**（`SequenceEqual=True`） |

**R19-b 声明**：blob **SHA-1** `6508f7c3…` 与工作区 **SHA-256** `E47A5B5B…` 是**两个档位，不可换算、不可互相校验**；本节并列只为标明「同一份内容的两把尺」。

### 9.2 「工作区当时是否还有别的未提交改动」——能否用 PRE 做差分，论证如下

1. 我的编辑是**纯插入**：脚本读出树文件字节 → 在锚点后插入 6 条用例串 + 1 行 `note` → 写回。除插入外**未做任何替换**。
2. 因此「编辑后树文件」= 「编辑前树文件」+ 这 7 行。
3. `POST − PRE` 的实际差集**只有**这 7 行（见 9.3），删除数为 0。
4. 由 2 + 3：**编辑前树文件 == PRE**；又由 9.1「PRE 与 HEAD blob 逐字节相等」⇒ **编辑前树文件 == HEAD**。
   ⇒ **`ADDED=6` 不是巧合**，`PRE/POST 差分派生` 这句话成立。
5. 该文件此后未再被改动：`ruler-backup\image.json.POST`（05:0x 采）与现态 sha256 同为 `D9587005…9AD915A7`。
6. 现状 `git status --porcelain -- tests/toolbox_cases/image.json tests/toolbox_cases/lang.json` = ` M tests/toolbox_cases/image.json` / `?? tests/toolbox_cases/lang.json`（**未提交**，可被 `git checkout --` 静默抹掉）。

### 9.3 行口径（把 `+7` 与 `+6` 的差说清）

`PRE_LINES = 624` / `POST_LINES = 631` / `DELTA = +7`。

- **`+7 行 = 6 条新用例格 + 1 行新增 `note``**。`note` 在 PRE 里**根本不存在**，故它占的那 1 行不是"格"。
- 三条「看似删除」的行全是**数组末位加逗号**导致的形态变化（`speckle,0.1`、`salt & pepper,1`、`imnoise([],'gaussian')` 从末位被挤走）⇒ **内容删除数 `REMOVED=0`**。
- 口径提醒：**「行数 +7」不等于「格数 +6」**，两者混用会让后来人以为多了一格、或以为 `note` 是改写而来。

### 9.4 自曝：一次 `BARE_LF=7` 的先坏后修（坑 99 正例）

`gaps.md` K80 订正行**第一版**插入时，我只把锚点与插入块之间接成 `\r\n`，**插入块内部仍是 LF** ⇒ 后态 `LF 1,044 / CR 1,037 / BARE_LF 7`。
- 我**没有**用 `LF − CR` 反推（那会得到 7 并"看起来对"，但坑 99 说该捷径只漏不误），而是**独立计数 `BARE_LF` 抓到 7**。
- 处置：从 `gaps.md.PRE` 整件还原 → 插入块先规范化成 CRLF → 重做；后态 `LF 1,044 / CR 1,044 / BARE_LF 0 / LONE_CR 0`，`EQUALS_PRE=True`。
- 沉淀：**插入式改动必须在脚本内做 EOL 规范化**，且后态必须核对 `BARE_LF` 与 `LONE_CR` 两个值，不能只看 `LF/CR` 相等。

### 9.5 与坑 96 的关系（`52 + 56` 那次错）

`52 + 56 = 108` 也成立 ⇒ **总数一直对、拆分一直错**。错因是在**两个不相交集合**（显式 `matlab:false` 的 94 与 graphics 的 56）上做减法（`94 − 42`），把 abnormal 侧的 26 按 42 扣掉。这与「坑 96 族」同形：**用总数相等掩盖集合错位**。凡拆分数，必须给**逐集合加总**（68 = 5+5+5+9+5+6+6+6+6+5+5+5），不许给差。

## 10 跟踪状态订正 · `PRE` 三档权威性 · `image.json` vs `images.json`（2026-12-11T05:0x，响应 team-leader 05:07:35 二/三/四）

### 10.1 订正 §9.2 第 6 条（原句保留，以本条为准）

- **原句（§9.2-6）**：`git status --porcelain` = ` M image.json` / `?? lang.json`（**未提交**，可被 `git checkout --` 静默抹掉）。
- **订正**：`lang.json` 是 **`??` 未跟踪**，`git checkout --` **抹不掉它**；上句把两种威胁混成一种。正确形态：
  - `image.json` — **已跟踪**（` M`），威胁 = `git checkout -- <path>` / `git reset --hard`（**会**静默抹掉改动）。
  - `lang.json` — **未跟踪**（`??`），威胁 = `git clean -fd` / 手工误删（`checkout --` 无效）。
  - `tools\analysis\parity_case_dedup.cjs` — **未跟踪**（`??`），威胁同 `lang.json`。
- **现采（2026-12-11T05:0x）**：`git status --porcelain -- tests/toolbox_cases/image.json tests/toolbox_cases/lang.json` 输出 ` M tests/toolbox_cases/image.json` 与 `?? tests/toolbox_cases/lang.json`；工作区还有 ` M control/image/optimization/signal/stats.json` 5 个跟踪件与 26 个其它未跟踪 json。

### 10.2 `PRE` 三档权威性（R19-b 第三档：未跟踪件**没有** blob 权威基）

| 备份件 | bytes | sha256 | mtime（拷贝保留源 mtime） | **权威基** |
|---|---|---|---|---|
| `image.json.PRE` | 14,539 | `E47A5B5B…10ED364C` | 2026-12-11T04:48:23.721（= git 导出时刻） | **有**：git blob `HEAD:tests/toolbox_cases/image.json`，**SHA-1 `6508f7c3ba7931a07c12aabb023e4aabe0e6e60f`**，`HEAD=64ac33b3…` |
| `lang.json.PRE` | 6,314 | `E7CD03D5…302CCEFE` | 2026-11-22T16:16:56.529 | **无**（源文件未跟踪）⇒ 只能算**自留副本** |
| `parity_case_dedup.cjs.PRE` | 2,464 | `BC50D240…1C110A6B` | 2026-12-08T19:44:30.448 | **无**（同上）⇒ 自留副本 |

**自留副本的来源（现采）**：源 = `%TEMP%\tensorlab-pre-20261211\`（本机解析为 8.3 短名 `f:\软件开发\UAVWAL~1\TMP_US~1\tensorlab-pre-20261211`），`lang.json.orig` 6,314 B / `E7CD03D5…302CCEFE`、`parity_case_dedup.cjs.orig` 2,464 B / `BC50D240…1C110A6B` —— 与两份 `.PRE` **同名同比同 sha**（复制不改变内容）。`ruler-backup\` 的 `.PRE` 是在 05:0x 由上述 `.orig` 再拷而来；`Copy-Item` **保留源 mtime**，故表内 mtime 是**源文件最后写入时刻**，不是拷贝时刻。

**「拷贝发生在编辑之前」的证据（不靠 mtime，靠可逆性）**：

| 件 | 差分口径（`git diff --no-index --numstat`，现采） | 语义 |
|---|---|---|
| `lang.json` | `4 增 / 2 删` | 4 条新增行 = 1 条新用例串 + `note_追加_2026-12-11T04:50` 键（跨 3 行）；2 条「删除」实为**原末位行补逗号**后位置变化（`lastwarn('')…` 用例行、原 `note` 键）⇒ 内容删除 **0** |
| `parity_case_dedup.cjs` | `1 增 / 0 删` | 纯插入 1 行注释订正 ⇒ 内容删除 **0** |
| `image.json` | `11 增 / 4 删` | 6 条新用例串 + `note` 4 行 + 3 处末位补逗号 ⇒ 内容删除 **0** |

⇒ **三件的 `PRE` 都能由「现值删掉我的插入」逐字节还原**（04:5x 已各做过一次 `EQUALS_PRE=True`），**这**才是自留副本的效力来源；mtime 只作旁证。⇒ 未跟踪件的结论句固定为：「**自留副本，无 blob 权威基；效力来自删除法可逆证明**」。

### 10.3 `image.json` vs `images.json`（名字只差一个 `s`，显式声明）

- **两文件不同**：`image.json`（**已跟踪**，**28** 个函数，`imnoise` 命中 **15** 次）与 `images.json`（**未跟踪**，**8** 个函数，`imnoise` 命中 **0** 次）并存。
- **`imnoise` 仅出现在 `image.json`**；`images.json` 无 `imnoise`。⇒ 本报告的 imnoise 全部结论、6 格清单、9 格 SKIP 计数**只对应 `image.json`**。
- 当前**无重复计数**；但凡按名字模糊匹配（`image*`）做统计，会同时吃进这两个文件 ⇒ 纪律：统计须用**精确文件名**，不得用通配。

### 10.4 32 个格表文件的跟踪状态（现采 `git ls-files --error-unmatch`）

**5 跟踪**：`control.json`、`image.json`、`optimization.json`、`signal.json`、`stats.json`。
**27 未跟踪**：`audiovideo`、`configtools`、`datafun`、`datatypes`、`elfun`、`elmat`、`funfun`、`general`、`graphics`、`images`、`images_nongraphics`、`indexing`、`io`、`iofun`、`lang`、`matfun`、`mathvalidator`、`matlab_im`、`matlab_sci`、`numerics`、`ops`、`oss`、`polyfun`、`sparfun`、`specfun`、`strfun`、`timefun`（均 `.json`）。

⇒ 分母 `32 = 5 + 27`；「仅 5 个入库」必须以 **32** 为分母写，不得以 33 为分母（见 `gates-semantics.md` §17）。


## 11. 收口追加（2026-12-11T05:2x–05:3x platform-eng；按 team-leader 05:17、05:30 两封指令）

### 11.1 【自曝】曾把「唯一留档」放在 `%TEMP%`

- **事实**：`lang.json.orig` / `parity_case_dedup.cjs.orig` 这两份是 `lang.json`、`parity_case_dedup.cjs`（均为**未跟踪件**、无 blob 权威基）PRE 状态的**唯一留档**，此前存放在 `%TEMP%\tensorlab-pre-20261211\`。**未跟踪件没有 git 基，`%TEMP%` 一清就再无第三方可核来源** —— 这是本批最危险的一处存放位置，违反「证据不得放 `%TEMP%`」。
- **触发**：team-leader 2026-12-11 05:17 提出「我正要按目录年龄清 `%TEMP%`」；若再晚一步清理，本节 §9 的 PRE 权威性就只剩我这边的转述。
- **已修**：搬到仓内 `docs\review\2026-12-11-ruler-tracking-audit\ruler-backup\provenance\`，**保留 mtime**，搬后逐件核 sha 相等**之后**才删除 `%TEMP%` 原件。三元组见 11.2。
- **纪律**：证据件一落地就必须在**仓内**；`%TEMP%` 只允许放可重取的中间文件。凡「未跟踪件 PRE」这种不可再生证据，**不得**只存一份在 `%TEMP%`。

### 11.2 搬移三元组（现采，脚本 `move_provenance.ps1`）

| 件 | bytes | sha256 | mtime（UTC 保留） | `%TEMP%` 原件 |
|---|---|---|---|---|
| `lang.json.orig` | 6,314 | `E7CD03D5…302CCEFE` | `2026-11-22T08:16:56.5298564Z` | 已删（先核 sha 相等） |
| `parity_case_dedup.cjs.orig` | 2,464 | `BC50D240…1C110A6B` | `2026-12-08T11:44:30.4480957Z` | 已删（先核 sha 相等） |

搬后 `%TEMP%\tensorlab-pre-20261211\` **仍在但 0 文件**（`TEMP_FILES_LEFT=0`），`ALL_EQUAL=True`。两件与 §3 报的 PRE 逐位相同 ⇒ 内容未变，只挪了位置。

**顺带实测（team-leader 05:17 给出，本文记录）**：`%TEMP%` 现 **113,835 个文件 / 19,281,222,396 B（≈17.96 GiB）**，比此前口径 6.07 GB 大两倍 ⇒ 清理范围须重新核，不能沿用旧数。

### 11.3 `docs\gaps.md` K80：三段压成一张沿革表

- **指令**：team-leader 2026-12-11 05:17「把 §K80 的三块（原句 / 订正 / 再订正）压成一张沿革表，三列＝版本、值、缺陷，再在末尾给一次现采。**别继续往同一段追加**」。
- **做法**：`gaps.md` 原 **L899–931（含第 932 空行）** 共 **34 行** → 替换为 **35 行**（标题 + 沿革表 5 行 + 机制链 4 环 + 现行结论 3 句 + 复现/处置/纪律/未覆盖）。`DELTA_BYTES=-688`。
- **原文保全（非删除）**：旧 34 行逐字抽到 `ruler-backup\provenance\gaps-K80-three-blocks-PRE.md`（**7,517 B / LF 42 / CR 42 / BARE_LF 0 / 无 BOM / `109C3275…0C2CE995`**）；改写前整件快照 `provenance\gaps.md.K80PRE`（**245,769 B / LF 1,092 / `48E2A91F…595B0781`**，与改写前 PRE 逐位相同）。
- **可逆性证明**：脚本在写盘**之前**先验证 `prefix + 旧34行 + suffix` 重建后与 PRE **逐字节相等**（`REVERSE_EXACT=True`，长度 245,769，首差字节不存在），验证通过才写。⇒ 该压缩**双向可逆**，不是覆盖式删除。
- **沿革表新增一行「机制」**（原三块里没有，来自 toolbox-lead 05:21/05:30）：见 11.4。
- **现采（`docs\gaps.md`，此后一次）**：**245,865 B / LF 1,094 / CR 1,094 / BARE_LF 0 / LONE_CR 0 / 无 BOM / `AF3C3ABA…D218751B`**。（按 R9，此数**只写在本文件**，不写回 `gaps.md` 自身。）

### 11.4 int16+poisson 机制：四环（platform-eng 现采 R2026a 源码复核）

| 环 | 源码位置（R2026a 安装目录，只读） | 事实 |
|---|---|---|
| 1 | `toolbox\matlab\images\im2double.m:65` | `d = (double(img) + 32768) / 65535` ⇒ **λ 就是这个数** |
| 2 | `toolbox\images\images\imnoise.m:29/:31-33/:67-69` | `classIn=class(a)` 在 `:29`；`:32` 已把 a 转 double；`:67` 的 `isa(a,'int16')` 守卫因此**恒假 = 死代码** |
| 3 | `+images\+internal\algimnoise.m:31` `switch classIn` | 只有 `uint8/uint16/single/double` 四支，**无 int16 支** ⇒ 不做 `round(a*65535)` 重标定，`[0,1]` 的 a 直接当 λ 进 Poisson 采样（`:49-70`；`a<50` 恒真 ⇒ 走 `:51-60` 拒绝法） |
| 4 | 同文件 `:86-96` 截断 + `:102-103` `changeClass('int16',b)` → `im2int16` | 截断 `switch classIn` 同样**无 int16 支**；末步 `grayto16`+`uint16toint16` ⇒ `K=0 → -32768`、`K≥1 → 65535(饱和) → 32767` |

**交叉验算**：x=1000 ⇒ `λ=33768/65535=0.51535` ⇒ `1−e^(−λ)=0.4025`；记录 `k/N=1612/4096=0.39355`，差 0.009 ≈ 1.2σ（N=4096 时 p 的 sd≈0.0077）⇒ 机制与观测**相容**。⇒ K80 原「成因未定 / 两种候选模型都复现不出」一句**作废**，改为「机制四环，可复核」。
**边界（不得当已证）**：platform-eng **只核了源码链与一行算术，未复跑 toybox 的 t6**（44 个 (格,seed) `mismatch=0` 按其文件与七元引用）；`single`（×1e6）与 `uint8`（×255）两档未测。

### 11.5 「位级跟」不可达（新依赖声明）

- `toolbox\image\imnoise.m` 现采 **5,627 B / `0BF2557D…BCE36FE`**；`.tmp\wiring2\step0_rand_compare.txt` 现采 **2,018 B / `0118C55E…BF85A561`** ⇒ TL 与 R2026a 的 `rand` **不同流**。
- ⇒ 依赖：**`imnoise` int16 位级跟 ⟸ `rand` 同流**（新单 `TL-L2-RAND-TWISTER-PARITY`）。**不得**把 int16 支实现成「正确 poisson」或「同分布近似」后声称已对齐；`toolbox\image\imnoise.m` **零改动**，已写入 `gaps.md` K80。
- 文本备件：`docs\review\2026-12-11-imnoise-int16-poisson-truth\WIRING2-CLOSE-R1.md` §2（现采 **3,289 B / `8BE0C923…AB5E30`**）。

### 11.6 `META-RULES.md` 新增 R20 / R21（本批唯一写者 = platform-eng）

- **R20**：写「某记录数值不自洽」前**必须先读产生该数值的脚本**（输入形状 / 种子 / 同流前置三件，缺一只能写「记录缺字段」）。
- **R21**：随机量「可复现」= **形状 + 种子 + 同流内前置调用位置**，三者缺一不可（`rng` 是**流**不是函数）。
- 两条均含「原句（team-leader 05:17 逐字）+ 触发实例（K80 ② / t4）+ 反例」。
- 现采：**69,738 B / LF 620 / CR 620 / BARE_LF 0 / 无 BOM / `A34237B8…043BDF96`**；PRE `3F0F0D3F…9AE056AD`（65,572 B）。追加后**前 65,572 字节与 PRE 逐字节相等**（独立复核 `FIRST_DIFF=-1`）。

### 11.7 本轮三处口径订正（均为我方记账错误或表述不严）

1. **`j7` stderr 引用不全**：现采整行为 `Error: Syntax error at position 29: expected ')' after indices (found: 'i') (expected: ))` —— 含 `found:` 冒号与尾部 `(expected: ))`；转述版（`found 'i'`）不得作 R8-a 定位串。
2. **「r10 == r11 逐字节相同」只对 `.out.bin` 成立**：`.err.bin` 因 `[VM n ms]` 计时行**必然不同**（`j4_r10.err=EC7825CE…` vs `j4_r11.err=FEBBFF16…`；`j7_r10.err=59018F83…` vs `j7_r11.err=3FB8DC6C…`）。记账句固定为「out 逐字节相同；err 仅计时行不同」，否则会被误读成 r11 回归。
3. **【自曝】脚本断言失效**：`append_meta_r20_r21.ps1` 第一版把 `EQUALS_PRE` 写成 `$same = ($trim.Length - $pre.Length)`（**减号**而非 `-eq`）⇒ `$same=0` ⇒ `if ($same)` 跳过比较 ⇒ 打印 `EQUALS_PRE=0`，是一次**空断言**（与 R17「左侧数字必须由脚本派生」同族：断言必须真的比过）。已改用独立的 `Same()` 函数逐字节比较，并用**独立重算**复核（前 65,572 B 与快照 sha 相同、`FIRST_DIFF=-1`）确认追加等价于纯追加。

### 11.8 编辑账：`gaps.md` 本轮**两处**编辑的逐处交代（2026-12-11T05:3x，team-leader 05:35 要求补）

**此前漏报**：05:33 给 Leader 的信里只把「K80 段 34→35 行、`DELTA_BYTES=-688`」当成整笔账，而整体是 **245,769 → 245,865 = +96 B、LF 1,092 → 1,094 = +2 行**。**第二处编辑（+784 B、+1 行）没交代**。补如下，三笔相加须严格闭合。

| # | 编辑 | 位置 | 行变化 | 字节变化 | 该步后态（现采记录） |
|---|---|---|---|---|---|
| 0 | **基线**（= `gaps.md.K80PRE`） | — | LF 1,092 | 245,769 B | `48E2A91F…595B0781` |
| 1 | K80 三段 → 沿革表 | 原 L899–932 → 新 L899–933 | **−34 +35 = +1 行** | **−688 B** | 245,081 B / LF 1,093 / `76843C93…DB2E63EC` |
| 2 | 插入「位级跟不可达」一条 | 新 L931（纪律行）之后 → 占用 L932 | **+1 行** | **+784 B** | 245,865 B / LF 1,094 / `AF3C3ABA…D218751B` |
| — | **合计** | — | **+2 行** | **+96 B** | 245,865 B / LF 1,094 |

**闭合校验（脚本派生）**：`-688 + 784 = +96` ✓；`+1 + 1 = +2` ✓；`245,769 + 96 = 245,865` ✓；`1,092 + 2 = 1,094` ✓。
**两处编辑各自的独立证据**：编辑 1 有 `REVERSE_EXACT=True`（prefix + 旧34行 + suffix == PRE 逐字节）；编辑 2 有 `EXPECT_MATCHES=1 / ACTUAL_MATCHES=1`（锚点唯一）+ `EQUALS_PRE=True`（`Same()` 逐字节）；中间态 245,081 B 的 sha `76843C93…DB2E63EC` 是编辑 1 现场的独立读数，不是由差值反推。
**教训**：报「本段 ±B/±行」不等于报「整件 ±B/±行」。凡一次会话里动同一文件多次，**每处都要单列一行并给该步后态**，最后给合计闭合校验——否则像上次 `_derive_counts.ps1` 的 +28 B 一样被漏掉。

### 11.9 `%TEMP%` 目录口径订正：**目录仍在、0 文件**

- 05:33 报的是 `TEMP_FILES_LEFT=0 / TEMP_DIR_EXISTS=True`，两件事**可以同时成立**（空目录），但只引用前半句会被读成「已搬空」。
- 现采口径（**以后一律这样写**）：`f:\软件开发\UAVWAL~1\TMP_US~1\tensorlab-pre-20261211` = **目录存在、0 个文件、0 字节**；两件 PRE 原件已移入 `docs\review\2026-12-11-ruler-tracking-audit\ruler-backup\provenance\`。
- **为什么不删空目录**：删除目录属不可逆操作且与本批无关；空目录的害处只是**会进「按目录年龄清理」的候选日志**——所以在此显式登记，避免下次清理时凭空多出一条待解释记录。
- **待办**：若 Leader 要清 `%TEMP%`，该空目录可随批删除；删除时请连带核 `provenance\` 下两件仍在（`E7CD03D5…302CCEFE` / `BC50D240…1C110A6B`）。

### 11.10 §11.4 订正：σ 的由来必须写出来（只增不改，§11.4 原文保留）

- §11.4 只写了「差 0.009 ≈ 1.2σ（N=4096 时 p 的 sd≈0.0077）」——**没给 σ 怎么算的，第三个人复核不了**。补全：
  - `λ = (1000 + 32768) / 65535 = 33768 / 65535 = 0.51534706…`（**注意：不是 0.5152**；x=1000 是 `int16`，`im2double` 走 `(x+32768)/65535`，见 `im2double.m:65`）。
  - `P(K ≥ 1) = 1 − e^{−λ} = 1 − e^{−0.51534706} = 0.40254972…` ⇒ 记为 **0.4025**。
  - 二项标准差：`σ = √(p(1−p)/N)`，取 `p = 0.4025`、**N = 4096** ⇒ `σ = √(0.4025 × 0.5975 / 4096) = √(5.87144e−5) = 0.0076625` ⇒ 记为 **0.00765**。
  - 观测 `p̂ = k/N = 1612 / 4096 = 0.39355468…`；`|0.40254972 − 0.39355468| / 0.0076625 = 0.00899504 / 0.0076625 = **1.174**` ⇒ **≈ 1.2σ**（不是 0.009/0.0077 这种只剩两有效位的粗算）。
  - 结论方向不变：**相容**，不构成对机制的否证；但这是「一次抽样落在 1.17σ」，**不是**「已验证机制」——机制的正脸证据是四环源码链，σ 只用于排除「观测与机制矛盾」。
- **口径纪律（本报告内）**：凡写「差 x σ」，必须同时给出 `p`、`N`、`σ` 公式与代入值，缺任一件不得写 σ。

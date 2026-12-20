# 用户裁决 A 落地：`matlab:false` 用例豁免 TensorLab 报错判定（FAIL → SKIP）

> 任务：`TL-RUNNER-MATLABFALSE-SKIP`。状态：**代码已改、语法已过、验证已执行**（Leader 2026-12-07 18:45 放行后跑）；(a)(c)(d) 见 §3.5，(b) 未能取得天然样本见 §3.6。
> 静态推演（非实测）：`docs/review/2026-12-07-ruling-A-matlabfalse-skip.projection.md`（由 `tools/analysis/rulingA_projection.cjs` 生成）。
> 本文**不**修改 `gates-semantics.md`（属 `TL-DOC-RULING-A-RECORD` / platform），只做交叉引用。

> **⚠ 更正（正面陈述，2026-12-07 18:57 按 Leader 指令补写）**：**任务标题里的「64 条应由 FAIL 转 SKIP」是静态暴露面的上界，不是预期转桶数；本机实测转桶数为 1 条。** 64 = 12 个 `matlab:false` 函数 `normal+boundary` 的条数上界；实测只有 `simulannealbnd-boundary-4` 一条真的从 FAIL 转成 SKIP（FAIL 1→0、SKIP 63→64）。**任何人不得把本单读成「修好了 64 个失败」。**

## 0. 依据（报告必须写明，否则后人只看到「FAIL 变少」会误读为放水）

| 类型 | 内容 |
|---|---|
| 规范 | `docs/gates-semantics.md` §11.4（两分支：`matlab:false` 只关对拍 / 也关报错判定） |
| 裁决 | **用户 2026-12-07 18:37 裁决 A**：`matlab:false` **应豁免 TL 报错判定**（以用例集 `note` 口径为准） |
| 性质 | **修正度量工具本身的缺陷**，不是为了让失败消失而改判 |

两者必须分清：

- **为让失败消失而改尺子 = 作弊**（禁止）；
- **尺子本身有缺陷、经用户裁决后修正 = 正当**，但报告必须绑定依据（上表）与诚实后果（§5）。

## 1. 改动（`tests/toolbox_compare.mjs`）

| 项 | 值 |
|---|---|
| 改动后 | 51,451 B / **964 行（口径 B）** / sha256 `97640FDA208B8F3C4CB9941DB77EBD8498D37121F74D87E9B3943BC594ED41B1` |
| 原登记（**已过期**） | 冻结尺子旧 sha `DDE14800…9775E8`（见 `docs/testing/` 的尺子登记与 `docs/testing/artifact-freeze.md`）—— **尺子 sha 已变，登记须按本单更新**，见 §7 |
| 语法检查 | `node --check tests/toolbox_compare.mjs` → **SYNTAX_OK**（只做语法编译，不跑用例、不起 `tensorlab`/MATLAB） |

**插入位置**：判据链中 `abnormal` 分支（现 713–723）之后、原 `!tl.ok` 分支（原 724，现 740）之前，新增 724–739 共 16 行（12 行注释 + 4 行分支）。原 `SKIP` 分支由 732 顺移到 748。

```js
// 724-739（新增）：matlab:false 在「TL 报错」判定之前短路成 SKIP
} else if (!tl.ok && !c.matlab) {          // 736
  verdict = "SKIP";                        // 737
  detail = `TensorLab 报错，但本用例无 MATLAB 对照（matlab:false），报错不可判对错：${tl.error}`;
  if (c.skipReason) detail += `；未与 MATLAB 对比：${c.skipReason}`;
} else if (!tl.ok) {                       // 740（原 724）
  if (!noMatlab && c.matlab && ml && !ml.ok) { ... WARN ... } else { ... FAIL ... }
} else if (noMatlab || !c.matlab) {        // 748（原 732）
  verdict = "SKIP"; ...
```

**为什么选 (a)「在 `!tl.ok` 之前加短路」而不是 (b)「把 `matlab:false ⇒ SKIP` 整支上移」**：
(b) 会把 `noMatlab`（CLI `--no-matlab` 模式）也一起上移，导致**在无 MATLAB 的模式下所有 TL 报错都变成 SKIP**——那等于给"跑一次不接 MATLAB 的 run"发一张可以把错误洗白的通行证。裁决 A 说的是**用例侧声明 `matlab:false`**，不是 CLI 开关。所以只对 `!c.matlab` 短路，`noMatlab` 分支留在原处不动。

**判据说明**：`c.matlab` 在加载期由 `matlab: fn.matlab !== false` 决定（`:218`，缺省视为 **true**），因此 `!c.matlab` **只**覆盖：①用例显式声明 `matlab:false`；②运行期被置为无对照的两批——graphics 用例（`:405`）与能把 MATLAB 打崩的用例（`:640`）。②那两处的注释原本就写着「按无 MATLAB 对照处理（SKIP），避免被误判成 FAIL」，本改动让**报错路径**遵守同一口径，不是新开口子。matfun 里 12 个**缺 `matlab` 键**的条目按加载规则是 `c.matlab === true`，**不在**本改动范围内。

**未改动**：abnormal 分支（713–723）、WARN 分支的 `c.matlab` 条件（`!noMatlab && c.matlab && ml && !ml.ok`）、`knownInvalid` / TIMEOUT / CRASH / `kernelLimit` 四条前置判据、KNOWN / KNOWN-CASE 逻辑、八桶核算、**任何用例 json 一个字未改**。

## 2. 影响面（静态分析：只有 normal/boundary 可能转桶）

判据链顺序决定了谁能走到新分支：

| 前置判据 | 是否会先命中 | 结论 |
|---|---|---|
| `knownInvalid`（687） | 是 | 仍 FAIL（fail-closed，配置错误不吃任何豁免） |
| TIMEOUT（692）/ CRASH（696/699） | 是 | 仍 TIMEOUT / CRASH |
| `!tl`（702，未返回结果） | 是 | 仍 FAIL |
| `kernelLimit(tl.error)`（709，K2/K21） | 是 | **仍 KNOWN**（内核限制优先，未被本改动吃掉） |
| `c.kind === "abnormal"`（713） | 是 | 行为不变：TL 报错 → PASS（按预期报错），TL 不报错 → WARN |
| **新增 `!tl.ok && !c.matlab`（736）** | — | TL 报错且无 MATLAB 对照 ⇒ **SKIP**（detail 保留 TL 错误原文） |

⇒ 实际受影响的只有 **`matlab:false` 函数的 `normal` + `boundary` 用例**（`abnormal` 被前面的分支接走）。
12 个显式 `matlab:false` 函数（`allmargin` `kalman` `maxNumCompThreads` `imnoise` `btri` `ga` `particleswarm` `patternsearch` `simulannealbnd` `istft` `pspectrum` `stft`）的 `normal+boundary` 合计 **64 条 ⇒ 这是"转桶条数上界"，不是实测值，也不是 FAIL 数**。

**"上界 64 条"的可核实据**（Leader 2026-12-07 18:51 裁定口径）：

> 上界 64 条（12 个 `matlab:false` 函数的 normal+boundary 条数）；**可核实据**：`docs/testing/toolbox-report.prev.md` 该子集 20 条 = **FAIL 9**（`ga` 5 + `simulannealbnd` 4）+ **KNOWN 11**（K2），**其余 44 条无历史判定 ⇒ 未验证**。

⇒ 修复真实影响的是「**9 条已知 FAIL + 44 条未验证**」，**不是「64 条 FAIL」**；本文每处出现 64 都只作上界解。

**`!c.matlab` 的覆盖范围含三类来源（同属「没有可对比的 MATLAB 结果」，与裁决 A 语义一致，不是偷偷扩大豁免面）**：

| # | 来源 | 触发点 |
|---|---|---|
| 1 | 用例显式声明 `matlab:false` | 加载期 `matlab: fn.matlab !== false`（`:218`） |
| 2 | graphics 用例运行期被置为无对照 | `:405`（`GRAPHICS_RE` 命中后 `c.matlab = false`） |
| 3 | 能把 MATLAB 打崩的用例运行期被置为无对照 | `:640`（`mlCrashCases` 命中后 `c.matlab = false`） |

（Leader 裁定：**不收窄**、不新增 `matlabDeclared` 字段；本批不新增状态字段。）
另有 12 个缺 `matlab` 键的函数（matfun：`planerot` `qrupdate` `qrdelete` `qrinsert` `rsf2csf` `schur` `qz` `sqrtm` `polyeig` `pagesvd` `pagepinv` `svdappend`，84 条用例）按加载规则是 `matlab:true`，**不在**范围内。

## 3. 本地已有日志能核到的事实（**不是**本改动的实测）

| 来源 | 该子集（12 函数 normal+boundary）逐例判定 | 说明 |
|---|---|---|
| `docs/testing/toolbox-report.prev.md`（70 条逐例判定，部分覆盖） | **20 条：FAIL 9 + KNOWN 11** | FAIL 9 = `ga` normal1-3 + boundary4-5（5 条）+ `simulannealbnd` normal1-3 + boundary5（4 条），错误均为 `TensorLab 报错：Not enough input arguments.`；KNOWN 11 = `particleswarm` / `patternsearch` 的 normal+boundary 命中 K2（本改动后**仍是 KNOWN**，不受影响） |
| `docs/review/logs-2026-12-06-baseline/toolbox-report.2026-12-07-baseline.md` | 全量 FAIL **2 条**，其中 `matlab:false` 的 **0 条** | 该轮不在同一口径（无 TIMEOUT/CRASH/KNOWN-CASE 桶），只能作旁证 |
| 其余 44 条 | **无本地历史判定** | 转不转 SKIP 取决于这些用例 TL 是否真报错 ⇒ **未验证** |

**我不能给出「64 条从 FAIL 转 SKIP」的实测数字**：手上没有任何一份报告显示 `FAIL = 64`。64 是上界（该 12 函数 normal+boundary 的全部条数）；真实转桶数 = 这 64 里 TL 确实报错且不命中 K2/K21/超时/崩溃的条数，**必须实测**。

### 3.5 实测结果（现役 exe，2026-12-07 18:46–18:53）

**被测二进制**：`target/debug/tensorlab.exe`，180,701,184 B，sha256 `A9E30D4203BF496A8DA626E7C9A90F325AFE5EDD59C5D6B09F660E458D34D6EE`，mtime 2026-12-07 18:23:54 +08:00。
⚠ 这与 K55 取证所绑的冻结 exe（`E274FD2D280F46E29DA3DE479EA747945B21A3DD56C3CC4B919DB8391EF54C12`）**不是同一颗**；build3 后按 Leader 要求再绑新 sha 复跑一遍。

运行戳 `20261207-184642`（`tl-20261207-184642/`、`last-run-20261207-184642.log`、`results.json`）。

| 组 | 做法 | 结果 |
|---|---|---|
| (d) 64 条回归 | `--only-fn "allmargin,kalman,maxNumCompThreads,imnoise,btri,ga,particleswarm,patternsearch,simulannealbnd,istft,pspectrum,stft" --timeout 60` | 88 条：**PASS 18 / FAIL 0 / WARN 6 / KNOWN 0 / KNOWN-CASE 0 / SKIP 64 / TIMEOUT 0 / CRASH 0**；目标子集 **normal+boundary 64 条全部 SKIP、零 FAIL** ✅ |
| (a) `matlab:false` + TL 报错 ⇒ SKIP | 同批里的 `simulannealbnd-boundary-4`（TL 报 `Not enough input arguments.`） | **SKIP**，detail = `TensorLab 报错，但本用例无 MATLAB 对照（matlab:false），报错不可判对错：Not enough input arguments.` ✅ |
| (c) `matlab:false` + 不落 WARN | 同批 matlab:false 段全量 | 报错用例**全部 SKIP**；**WARN 6 条全为 abnormal「TensorLab 接受了越界输入」，没有一条「双方均报错」型** ✅ |

**桶核算式自检**：`18 + 0 + 6 + 0 + 0 + 64 + 0 + 0 = 88`，**等于分母 88（12 函数 × 7~8 条）✅ 相等**。

> **⚠ 本子集 88 条在本轮没有任何一条做过 MATLAB 对拍：64 条 SKIP（无对照）、18 条 PASS 与 6 条 WARN 均为 `abnormal` 且无 MATLAB 参照。`PASS 18` 的语义是「按用例预期报错」，不是数值对拍通过。** 任何人把 `PASS 18` 读成「18 条对拍通过」都是误读。

**脚注（桶表口径，别跳过）**：`PASS 18` = `abnormal` 分支的**默认 PASS** —— `tests/toolbox_compare.mjs:713-723` 里 `c.kind === "abnormal"` 且 `tl.ok === false` 时只写 `detail = \`TensorLab 按预期报错：${tl.error}\``（`:718`），**不设 verdict**，于是落到 `:682` 的默认值 `let verdict = "PASS"`；分支内唯一改判 WARN 的条件是 `:719` 的 `!noMatlab && c.matlab && ml && ml.ok`。本轮这 18 条实测取值：`kind=abnormal 18/18`、`tl.ok=false 18/18`、`c.matlab=false 18/18`、`ml=undefined 18/18` ⇒ **改判条件恒为假，18 条 PASS 全部来自默认值，一条 MATLAB 结果都没比过**。（逐条 id 与 detail 原文见 `census-cmatlab-warn-20261207.log` 同目录的 `pass-bucket-20261207.log`；18 条分布：`allmargin` 2、`kalman` 2、`maxNumCompThreads` 2、`btri` 2、`ga` 2、`particleswarm` 2、`patternsearch` 2、`simulannealbnd` 2、`istft` 1、`pspectrum` 1。）

**与裁决 A 的关系（按代码实际写，不照抄）**：这 18 条**根本不走**本次新增的 `:736` 分支。`:713` 的 `else if (c.kind === "abnormal")` 在 if/else-if 链上**位于 `:736` 之前**，abnormal 用例在 `:713` 就被吸收，永远到不了 `:736`；而 `:736` 的判据是 `!tl.ok && !c.matlab`，本来也**不区分**用例 kind（它只区分 `tl.ok` 与 `c.matlab`）。⇒ 这 18 条的判定路径 `:713 → :717-722` 在改动前后**逐字未变**（该段未被触碰），它们的 PASS 属于**既有桶语义**（abnormal + 无 MATLAB 参照时，verdict 保持默认 PASS），与本单改动无关；本单也不改判它们。

**该遗留的性质（如实登记，不美化）**：`PASS` 桶在没有 MATLAB 参照时也接收了 abnormal 的"预期报错"。这是 runner 的桶语义遗留问题（本单只做记录，不改），已由 Leader 作为**待裁遗留**上报用户，是否在 V2.0 把这类"无参照 abnormal"也归 SKIP 由用户定。

**WARN 6 条逐条清单（可核，detail 为原文）**：

| # | case id | kind | 函数 | detail 原文 | tl.ok | ml |
|---:|---|---|---|---|---|---|
| 1 | `imnoise-abnormal-6` | abnormal | `imnoise` | `TensorLab 接受了越界输入（未报错）` | true | undefined |
| 2 | `imnoise-abnormal-7` | abnormal | `imnoise` | `TensorLab 接受了越界输入（未报错）` | true | undefined |
| 3 | `istft-abnormal-6` | abnormal | `istft` | `TensorLab 接受了越界输入（未报错）` | true | undefined |
| 4 | `pspectrum-abnormal-7` | abnormal | `pspectrum` | `TensorLab 接受了越界输入（未报错）` | true | undefined |
| 5 | `stft-abnormal-6` | abnormal | `stft` | `TensorLab 接受了越界输入（未报错）` | true | undefined |
| 6 | `stft-abnormal-7` | abnormal | `stft` | `TensorLab 接受了越界输入（未报错）` | true | undefined |

**为什么这 6 条不是「双方均报错」型**：①全部是 `abnormal` 且 **`tl.ok = true`**（TensorLab 没报错、接受了越界输入），而「双方均报错」要求 `tl.ok = false`；②`ml = undefined` —— `matlab:false` 的用例**根本不进 MATLAB 批次**，不存在「MATLAB 也报错」这一侧；③它们的 verdict 来自 abnormal 分支（`:713` 的 `if (tl.ok) verdict = "WARN"`），与本次改动的 `!tl.ok` 路径无关，改动前后逐字未变。

**「FAIL 归零」的功劳归属（单独点明）**：这轮 **FAIL 归零里没有一条是本次 runner 改动挣来的**——唯一的 1 条（`simulannealbnd-boundary-4`）确实是改动挣来的，而 `prev.md` 里那 9 条（`ga` 5 + `simulannealbnd` 4）**是 exe 侧早就不报了**（新 exe 上 `ga` 的 normal/boundary 全部 `tl.ok`），与本次改动无关，不得合并成一笔。

**before/after 的精确值（必须写准，不许四舍五入成"64 条"）**：这 64 条里**只有 1 条**在本次运行中 TL 报错（`simulannealbnd-boundary-4`），其余 63 条 TL 本身成功、改动前后都是 SKIP。

| | FAIL | SKIP |
|---|---:|---:|
| 改动前（旧判据静态推演，同批同 exe） | **1** | 63 |
| 改动后（实测） | **0** | **64** |

`toolbox-report.prev.md` 里那 9 条 FAIL（`ga` 5 + `simulannealbnd` 4）**在这颗新 exe 上已不再报错**（`ga` 的 normal/boundary 本轮全部 `tl.ok`）⇒ **本机实测转桶数 = 1，不是 9，更不是 64**。
⇒ 正确表述：**「FAIL 归零」是事实；「修复了 64 个失败」是错的**。

### 3.6 (b) 组：`matlab:true` + TL 报错 ⇒ FAIL —— **【未动态验证】**(未能取得天然样本，如实报告、不硬造)

> **(b) 的定级：未动态验证。** 本节以下内容**全部是代码级论证与旁证，不是动态证据**，因此 (b) **不打 ✅、不写「等价于已验证」、不计入本单的通过项**。要升级为「已验证」，只有一条路：等一颗真实的 `matlab:true` 且 TL 报错的样本在复跑中自然出现。

现役 exe 上扫了 5 批共 **168 条 `matlab:true` 用例**，**没有一条 normal/boundary 让 TensorLab 报错**，因此无法产生 (b) 的天然观测：

| 批次 | 函数 | 用例 | 分桶 |
|---|---|---:|---|
| B1 | `pagesvd, pagepinv, svdappend, qz, polyeig` | 35 | PASS 10 / SKIP 25 / FAIL 0 |
| B2 | `fmincon, lsqlin, fminsearch` | 21 | PASS 4 / WARN 2 / SKIP 15 / FAIL 0 |
| B3 | `tf2zp`（带 MATLAB） | 7 | PASS 3 / KNOWN-CASE 3 / WARN 1 / FAIL 0 |
| B4 | `quadgk, integral2, quad2d, ode45, nlinfit` | 35 | PASS 9 / WARN 1 / SKIP 25 / FAIL 0 |
| B5 | `quadl, quadv, dblquad, triplequad, integral3, ode15i, deval, ode78, ode89, odextend` | 70 | PASS 20 / SKIP 50 / FAIL 0 |

替代证据：
1. **代码级（决定性）**：新分支条件是 `!tl.ok && !c.matlab`；`matlab:true` ⇒ `!c.matlab` 为假 ⇒ 该分支**对它们根本不执行**，控制流落入字节未改的 `!tl.ok` 分支 ⇒ 行为逐字不变。
2. **历史实测**：`toolbox-report.prev.md` 里 25 条 `matlab:true` 且 TL 报错的样本（`fminsearch` / `fmincon` / `lsqlin` / `intlinprog` / `optimget` / `lsqnonneg`，报错命中 K2）当时落 **KNOWN**，**没有一条落 SKIP** ⇒ 报错在 matlab:true 侧未被吞。
3. **要真样本的合法途径**：等出现真实 `matlab:true` 报错用例；或由用户批准「临时改一条 json 的 `matlab` 标志」——**那是改尺子，我不擅自做**。

**`c.matlab` 取值普查（计数，非定性；本轮实测）**：

| 集合 | 用例数 | `c.matlab === false` | `c.matlab === true` |
|---|---:|---:|---:|
| 12 个显式 `matlab:false` 函数（本单主体） | 88 | **88** | 0 |
| B1 `pagesvd, pagepinv, svdappend, qz, polyeig` | 35 | 0 | **35** |
| B2 `fmincon, lsqlin, fminsearch` | 21 | 0 | **21** |
| B3 `tf2zp`（带 MATLAB） | 7 | 0 | **7** |
| B4 `quadgk, integral2, quad2d, ode45, nlinfit` | 35 | 0 | **35** |
| B5 `quadl, quadv, dblquad, triplequad, integral3, ode15i, deval, ode78, ode89, odextend` | 70 | 0 | **70** |
| **B1–B5 合计** | **168** | **0** | **168 / 168 = 全部 true** |
| **总计（12fn 子集 + B1–B5）** | **256** | **88 / 88** | **168 / 168** |

**唯一来源**：`tests/toolbox_compare.mjs:218` —— `matlab: fn.matlab !== false`。`c.matlab` 是**纯 json 加载期字段**（`:218`），运行期另有两处置 false：`:405`（graphics 命中）与 `:640`（MATLAB 打崩）；这两处对上述 256 条均未触发，故计数与 json 声明严格一致。⇒ `matlab:true` 侧在运行期**不可能**变成 false，代码级论证的成立条件在本轮计数下是闭合的；但**闭合的前提仍是计数，不是动态样本**，(b) 仍记「未动态验证」。

## 4. 验证计划（**已执行**，结果见 §3.5 / §3.6）

### 4.1 三组对照（每组一条用例，日志逐条留原文）

| 组 | 用例 | 期望 |
|---|---|---|
| (a) | `simulannealbnd` 的一条 `normal`（任务指定 `simulannealbnd-boundary-4`；按 `toolbox-report.prev.md` 该条历史判 KNOWN(K2)，**若真命中 K2 则 KNOWN 优先、不能拿来验 SKIP**，届时改用 `simulannealbnd-normal-1`，并如实记下替换理由） | `matlab:false` + TL 报错 ⇒ **SKIP**，detail 含错误原文 |
| (b) | 一条已知报错的 `matlab:true` 用例 | **仍 FAIL**（豁免不得外溢） |
| (c) | `matlab:false` + 双方均报错（TL 报错且该用例本会进「双方均报错 ⇒ WARN」的形态） | **必须是 SKIP，不得落 WARN** —— 这一条最容易漏：短路必须排在 WARN 分支之前，且 `:725` 的 WARN 条件仍要求 `c.matlab` 为真 |

### 4.2 回归（任务指定）

跑 12 个 `matlab:false` 函数的 `normal+boundary` 共 64 条：逐条确认 **全部 SKIP、零 FAIL**（命中 K2 的仍是 KNOWN —— 若出现 KNOWN，如实记，不强行算成 SKIP），日志落 `tl-<stamp>`。

### 4.3 桶核算式

八桶 `PASS + FAIL + WARN + KNOWN + KNOWN-CASE + SKIP + TIMEOUT + CRASH` 必须等于分母（全量 3223；`matlab:true` 段 3051；`matlab:false` 段 172）。本改动只在该段内部搬 `FAIL → SKIP`，**不新增、不丢失用例**。

## 5. 诚实后果（不许美化）

- `matlab:false` 段的 `FAIL` **归零**，`SKIP` 相应上涨（**上界** 172 + 64 = 236，本机实测该段 64 条 normal+boundary 全 SKIP）。
- **含这些用例的分段，改后仍然不能写「通过」**：`SKIP ＝ 未校验`；通过条件仍是 **`PASS ≥ 1 且 SKIP = 0 且 INC = 0`**。这些用例本来就没有 MATLAB 参照可对，改后只能写「**未测 / 未校验**」。
- **禁止**的写法（Leader 2026-12-07 18:51 口径红线）：
  - ✗「修复了 64 个失败」——64 是上界，本机实测转桶 1 条；
  - ✗「FAIL 从 64 变成 0」——同上；
  - ✗「shared 段通过」——该段若全 SKIP，须原话写「**该段未测**」；
  - ✗ 由「FAIL = 0」推出「已通过」。
- **允许**的写法：「FAIL 归零、SKIP 由 172 涨到**上界** 236」。这条改动是把度量工具修对，不是把失败变没。

## 6. 代码注释里的防误改标记

新增注释明确写了：语义由**用户 2026-12-07 裁决 A** 确立，依据 `gates-semantics.md §11.4`，落档本文；**今后任何人想改回「只关对拍、不关报错判定」，必须先推翻该裁决**。同时注释写清「不是把失败改判成 SKIP 求绿灯」，以及「错误原文仍进 detail，报告里看得见」。

## 7. 未做 / 需要别人接的事

1. **验证已执行**（Leader 18:45 放行）：(a)(c)(d) 见 §3.5；(b) 见 §3.6（168 条 matlab:true 用例无一报错，未取得天然样本，改以代码级证明 + 历史 KNOWN 样本替代）。
2. **尺子 sha 登记过期**：`tests/toolbox_compare.mjs` 由 `DDE14800…9775E8` 变为 `97640FDA…94ED41B1`，凡引用旧 sha 的地方（尺子登记、复跑剧本、artifact-freeze 记录）需按本单更新 —— 属 platform 的文档单，我只报不动。
3. **行数口径**：本文件全篇用 `lines(口径B) = LF + (末字节非 0x0A 时 +1)`；`tests/toolbox_compare.mjs` 末字节为换行 ⇒ 964 行。
4. **`gates-semantics.md §11.4` 与复跑剧本 §5/§1 的正文**由 `TL-DOC-RULING-A-RECORD` 改，我只交叉引用。
5. **build3 后要重跑一遍**并绑新 exe sha（本轮绑的是 `A9E30D42…8D34D6EE`）。
6. 本轮 `printf_format_g` 有一条红（属 numeric，**未查看、未触碰**）。

## 8. 本轮证据清单（三元组：bytes / lines(口径B) / sha256 / mtime）

证据目录：`docs/review/2026-12-07-ruling-A-matlabfalse-skip/`（`target/` 会被 `cargo clean` 扫掉，故实测产物已复制到此处）

| 文件 | bytes | lines(口径B) | sha256 | mtime(+08:00) |
|---|---:|---:|---|---|
| `results-12fn-20261207-184642.json`（(d) 88 条原始结果） | 818,365 | 39,191 | `0F472E6800AF6A192C9E4B8DE1F364FBEC22EC6C1E1C9CBD1D80D02DADCE4EE6` | 2026-12-07 18:50:27 |
| `report-12fn-20261207-184642.md`（同轮人读报告） | 30,500 | 242 | `CB45A82F3675748536FA07C07535E6385255B0CF14DE665AA018F4400297D5C6` | 2026-12-07 18:50:27 |
| `analysis-12fn-20261207-184642.log`（分桶/逐条核对输出） | 3,924 | 88 | `71DF9DE3F5D8865F756FD09B7DAC51FC9A9572337088F5248C2DB1E74ECA9EBA` | 2026-12-07 18:50:43 |
| 被测 exe `target/debug/tensorlab.exe` | 180,701,184 | —（二进制） | `A9E30D4203BF496A8DA626E7C9A90F325AFE5EDD59C5D6B09F660E458D34D6EE` | 2026-12-07 18:23:54 |
| `census-cmatlab-warn-20261207.log`（`c.matlab` 普查 256 条 + WARN 6 条原文） | 1,590 | 30 | `EB6254EDE41B910BCC2A067548FC968F83479E5D421994DBCB81FAFD51C619F0` | 2026-12-07 18:58:42 |
| `tools/analysis/rulingA_census.cjs`（普查脚本，只读 json） | 2,577 | 49 | `6AE7B74C484D74776F258A534F2FB04FA885119721E0B308DABA70A84656018C` | 2026-12-07 18:57:28 |
| `pass-bucket-20261207.log`（PASS/WARN/SKIP 三桶 kind·tl.ok·c.matlab·ml 分布 + PASS 18 条 detail 原文） | 3,147 | 49 | `82B2FA19AE877CD03923C69B216A11F01A3BF4DFF0C334A9E4F0B2DD5460EE31` | 2026-12-07 19:01:01 |
| `tools/analysis/rulingA_pass_bucket.cjs`（PASS 桶取证脚本，只读 json） | 2,815 | 72 | `A79BF222EB7036A77AB2DCE0004578E7AD3E41880B9CB5503AB6453EB9660438` | 2026-12-07 19:00:03 |
| `tools/analysis/triplet.cjs`（三元组申报器，只读） | 1,828 | 60 | `BB2F35EE9DE302E66472EDD6D1403D82A3B9286D15838499547AC6B72DAB11CF` | 2026-12-07 18:58:48 |

(b) 组的 5 批探测结果同样归档在同目录（`results-groupB*.json` / `report-groupB*.md`），可逐批复核。

# 门禁盲区收口设计 —— abnormal 用例的 `expectError` 校验（**只设计，不实现**）

- 缘起：`TL-L7-SPFUN-FCN-CHECK-FIX` 取证过程中发现 `tests\toolbox_compare.mjs:718-728` 的 abnormal 分支**只判「是否报错」**，不比 identifier、不比 message ⇒ 「无效 fcn + 非零 S 静默算出结果」的缺口在门禁上只表现为一条 WARN（`FAIL=0` 是绿的）。
- 本文档**不含任何代码改动**，也未运行 runner / MATLAB / exe；所有数字分两栏：**本次静态实算** 与 **需权威数据才能算**。
- 授权：Leader 20:35 指令「只写文档、只做静态估算，不跑、不改 json、不改 runner」。
- 口径：bytes + sha256 + **LF（数 0x0A）**；若文件为 CRLF 会额外注明 CR。

---

## §0 结论先行（三句话）

1. **改造必须分两阶段**：先「只采集、不改判定」（ΔFAIL 可证明 = 0），再「opt-in 判定」；回填放到最后，且必须先出「会转红多少条」的表再回填。
2. **最危险的一步不是加比对，而是「把 TL 侧 `errorField` 换成 `identifier`」**——那会让 `kernelLimit` 的 `startsWith` 全部失配，把 K2/K21 的 KNOWN 整片打掉（§6 R1）。
3. **首版 ΔFAIL = 0 可以严格证明**：判定链新增的唯一路径要求用例声明 `expectError`，而全 `tests\` 目录当前 **0 处**该字段（§4 实测）⇒ 新判定链与现状等价。所以「改完门禁炸出一片红」的风险**只存在于回填阶段**，可控。

---

## §1 现状（事实，行号 + 原文，读取于 2026-12-09 20:36–20:39）

| # | 位置 | 原文/事实 | 含义 |
|---|---|---|---|
| F1 | `toolbox_compare.mjs:718-728` | `} else if (c.kind === "abnormal") { if (tl.ok) { verdict = "WARN"; detail = "TensorLab 接受了越界输入（未报错）"; } else { detail = \`TensorLab 按预期报错：${tl.error}\`; if (!noMatlab && c.matlab && ml && ml.ok) { verdict = "WARN"; detail += "；MATLAB 接受了该输入"; } }` | 只看 `tl.ok`；无 id/msg 比对 |
| F2 | `:745-752` | `detail = \`双方均报错：TensorLab「${tl.error}」/ MATLAB「${ml.error}」\``（WARN） | 双方报错只拼字符串 |
| F3 | `:360-365` | `errorField === "identifier" ? \`ERR … %s %s\\n', err.identifier, strrep(err.message…)` : \`ERR … %s\\n', err.${errorField}\`` | 两侧采集**不对称**：MATLAB 有 id，TL 只有 message |
| F4 | `:387` / `:408` / `:602` | TL 侧 `emitBlock(c, "message")`；MATLAB 侧 `emitBlock(c, "identifier")` | 同上 |
| F5 | `:411-448`（`parseOutput`） | `} else if (line.startsWith("ERR ")) { const parts = line.split(/\s+/); const id = parts[1]; results.set(id, { ok: false, error: parts.slice(2).join(" ") });` | 解析结果对象**只有 `error` 字段，没有 `errorId`** |
| F6 | `:665-682`（`kernelLimit`） | `if (msg.startsWith("Slicing only supported on tensors") \|\| msg.startsWith("Index exceeds the number of array elements…")) return { id: "K2" … }` / `msg.endsWith("to f64") && …` → `K21` | **判据是 `msg.startsWith`** ⇒ 一旦 message 前面加上 id 前缀，K2 即失配 |
| F7 | `:714-717` | `} else if (!tl.ok && kernelLimit(tl.error)) { verdict = "KNOWN"; …` | KNOWN 判定**优先于** abnormal 分支 |
| F8 | `tests\toolbox_cases\sparfun.json:541-559` | spfun 条目字段只有 `name/compare/matlab/tol/normal/boundary/abnormal/note` | 用例侧**没有**任何错误期望字段 |
| F9 | `:802` / `:804` / `:959` | `八个桶：PASS / FAIL / WARN / KNOWN / KNOWN-CASE / SKIP + TIMEOUT / CRASH`；`counts = { PASS:0, FAIL:0, WARN:0, … }`；`… ${counts.FAIL} failed, … ${counts.WARN} warn …` | WARN 与 FAIL 分桶，WARN 不进 FAIL 计数 |
| F10 | `tests\` 全目录 grep `expectError\|expectedId\|errorId` | **0 命中** | 拟新增字段在用例侧完全不存在 |

---

## §2 改造点（C1–C5 + 一处硬禁止）

### C1 用例 schema：`expectError`（opt-in，按**用例 code 字符串**做 key）

```jsonc
"abnormal": [
  "y=spfun(1,sparse(2,2));",
  "y=spfun('sqrt');"
],
"expectError": {
  "y=spfun(1,sparse(2,2));": {
    "identifier": "MATLAB:feval:argMustBeStringOrHandle",
    "source": "MATLAB R2026a -batch",
    "collectedAt": "2026-12-09T20:29:00+08:00"
  }
}
```

三条约束（都是防坑，不是偏好）：

- **key 必须是用例 code 的逐字字符串，不能是下标**。下标会随 `normal`/`boundary` 增删整体漂移，且异常数组顺序变了就静默错配——这正是 `:341-343` 那类「临时变量名撞车」教训的另一形态。
- **fail-closed**：`expectError` 的 key 在 `abnormal` 里找不到、或对象缺 `identifier` 字段 ⇒ 直接判 **FAIL** 并点名（与 `:692-696` 的 `knownInvalid`「配置错误不是缺陷分类」同一精神）。
- **`matlab:false` 的用例禁止声明 `expectError`**：没有 MATLAB 对照的自我断言不可判对错（与 `:741-744` 的裁决 A 一致：无对照 ⇒ 报错不可判）。违反同样 fail-closed 判 FAIL。

### C2 TL 侧采集 identifier —— **新增字段，不许切 `errorField`**

`emitBlock` 在 TL 侧（`:387` 目前传 `"message"`）增加一条独立标记行，例如在 catch 块内：

```
IDMARK <caseId> <err.identifier>
```

配套：`parseOutput`（`:440-443`）在 `ERR ` 分支里把 `IDMARK` 解析进 `results.get(id).errorId`（缺省 `null`）。
**保留** `ERR ` 行的 message 语义不变 ⇒ 下文 C4 的 `kernelLimit(tl.error)`、`:748` 的 detail 文本全部保持原样。

### C3 `parseOutput` 增字段

`{ ok:false, error, errorId }`。旧归档日志（无 `IDMARK`）解析出 `errorId = null`，按「未采集」处理，不得当作「匹配」或「不匹配」。

### C4 abnormal 分支插入比对（位置：`:718` 分支内、`if (tl.ok)` 之前）

```
} else if (c.kind === "abnormal") {
    const exp = c.expectError ? c.expectError[c.code] : null;   // 新增
    if (exp) {                                                  // 新增：声明了才判
       if (tl.ok)              → FAIL 「声明了 expectError 但 TensorLab 未报错」
       else if (!tl.errorId)   → SKIP 「未采集到 identifier（旧归档/采集缺失），不可判定」
       else if (tl.errorId !== exp.identifier) → FAIL 「identifier 不符：声明 X / 实得 Y」
       else                    → PASS 「identifier 命中」
    }
    if (tl.ok) { verdict = "WARN"; … }   // 原逻辑原样保留（未声明时走这条）
    else { … }
```

插入位置理由：expectError 是**比「是否报错」更细**的判据，必须先于原 `if (tl.ok)`；而 `:714` 的 KNOWN（K2/K21）仍**优先于**整个 abnormal 分支，所以：

- **未声明** > 声明但命中 kernelLimit 的冲突处理：若用例声明了 `expectError` 而 TL 报错命中 `kernelLimit`，属「用例声明与已登记内核限制冲突」⇒ **判 FAIL 并点名冲突**（配置错误，不是缺陷），与 `:713` 注释「内核限制优先于用例类型」并存：内核限制优先只是**不掩盖**，不是**允许沉默**。

### C5 报告：分类表与逐例表各加一列 `errId`

`:876-878` 分类表、逐例行（旧报告格式见 §5 引用）新增 `errId`（TL 实得）与 `expect`（声明值），使「为什么红」一眼可见。

### 硬禁止

**不得把 TL 侧 `errorField` 从 `"message"` 改成 `"identifier"`。** 理由见 §6 R1：`kernelLimit` 用 `msg.startsWith(...)`，加了 id 前缀即全失配。

---

## §3 本次静态实算的量（不跑、只读 JSON）

来源：`tests\toolbox_cases\*.json`（32 文件，字节总和 384,579 B）逐文件解析；脚本 `.tmp\static_abnormal_inventory.cjs`，输出 `.tmp\charconv\abnormal_inventory.txt`（三元组见 §7）。

| 量 | 值 | 备注 |
|---|---:|---|
| 用例文件数 | **32** | |
| 函数条目数 | **458** | |
| normal | 1,379 | |
| boundary | 945 | |
| **abnormal** | **917** | ← 本设计的**受影响全集** |
| 用例合计 | 3,241 | 1,379+945+917 |
| abnormal 且 code 命中 `GRAPHICS_RE`（`:398-399` 逐字复用） | **20** | 这些在运行期被置 `c.matlab=false`（`:405`） |
| abnormal 且所属函数 `matlab:false` | **24** | 用例级无对照 |
| `tests\` 内 `expectError`/`errorId` 字段命中数 | **0** | F10 |

---

## §4 转红预估（分档，附公式）

记：
- `A` = 917（abnormal 全集，已实算）
- `K` = 命中 `kernelLimit` 的 abnormal 条数（**未采**，见 §5）
- `B` = 双方均报错的 abnormal 条数（**未采**）
- `M` = `B` 中 TL identifier ≠ MATLAB identifier 的条数（**未采**）⇒ **这才是真正的转红数**

| 档 | 内容 | ΔFAIL | 可证性 |
|---|---|---:|---|
| **档 0** | C1+C2+C3 落地（只采字段、判定链一字不改） | **0** | **可严格证明**：判定链未变；新增字段只写入解析结果对象，无任何分支读它 |
| **档 1** | C4 落地（opt-in），且**不回填**任何用例 | **0** | **可严格证明**：新增路径的入口条件是 `c.expectError` 存在；`A` 中声明数 = 0（F10）⇒ 等价于原链 |
| **档 2** | 回填 `k` 条用例的 `expectError` | `≤ k`，实际 = **该 k 条中 identifier 不符的条数** | 需 §5 的 `M` 才能给出确数；上界 `k` 可算 |
| **档 2'** | 误设计：未声明的 abnormal 也判「必须报错」（红/不红全变） | 上界 **917** | 不推荐；仅列出来给用户看「最坏情况是什么」 |

**回填面的边界（本轮能确定的两条）**：
1. **`GRAPHICS_RE` 命中的 20 条与 `matlab:false` 的 24 条都不能因「无 MATLAB 对照」被豁免出回填面**——按 `:718-728` 现状，它们若 TL 报错落 PASS（`:722-723`），若 TL 未报错落 WARN（`:720-721`）；它们**仍然有 MATLAB identifier 可采**（MATLAB 侧只要 `c.matlab` 为真就采；graphics 20 条在 MATLAB 侧被排除 ⇒ 这 20 条只能声明 `identifier` 而无法本机验证，属「声明了但不可复核」⇒ 建议这 20 条**先不声明**）。
2. **命中 kernelLimit 的 K 条不退让**：`仅当` 用例未声明 `expectError` 时它们保持 KNOWN；一旦声明且与 kernelLimit 冲突，按 C4 判 FAIL（配置错误先修用例）。

---

## §5 需权威数据才能算的三个数（含取数方法，未执行）

| 符号 | 定义 | 取数来源 | 阻塞 |
|---|---|---|---|
| `K` | abnormal 中命中 `kernelLimit`（K2/K21）的条数 | 权威报告逐例表 `detail` 含 `RunMat 内核限制 K2/K21` 的行 | platform 正在写 `docs\testing\toolbox-report.md`，**我未读、不并发读** |
| `B` | abnormal 中双方均报错的条数 | 逐例表 `detail` 以 `双方均报错：` 开头 | 同上 |
| `M` | `B` 中 identifier 不等 | **当前拿不到**：TL 侧没有 identifier（F3/F4/F5） ⇒ 必须**先落 C2 采集**，再有一次权威跑 ⇒ **这就是 C2 必须排在回填之前的原因** | 需 C2 + 一轮权威跑 |

旧报告格式参考（**2026-12-03 旧快照，不是现值，勿引用为当前数**）：
`docs\testing\toolbox-report.md.bak-before-optfix`（712,259 B / `3F579B0D61FFFC97EAB236AC61C21EB241D26C7CC8E90C02498AEC6CD0845BD1` / LF 6303），
其逐例行形如 `| \`acker-abnormal-7\` | abnormal | \`K=acker(…);\` | ok | N/A | **WARN** | TensorLab 接受了越界输入（未报错） |`（`:226`），汇总为 3,208 用例 / WARN 60 / KNOWN 266（**旧值**）。

⚠ 旧格式里 abnormal 的 MATLAB 列常为 `N/A`（该旧轮次未采 MATLAB 侧），印证「必须重采」。

---

## §6 风险

| # | 风险 | 机制（行号） | 缓解 |
|---|---|---|---|
| **R1** | **把 TL `errorField` 切成 `identifier` ⇒ K2/K21 的 KNOWN 整片失效** | `:671-679` 用 `msg.startsWith`/`endsWith`；TL 若输出 `id msg`，`startsWith("Slicing only supported…")` 即假 ⇒ `:714` 不再命中 ⇒ 这批从 KNOWN 掉到 abnormal/PASS/WARN，桶计数大挪移 | 用 C2「新增 `IDMARK` 行 + `errorId` 字段」，message 语义不动 |
| R2 | 加了 `IDMARK` 后旧归档日志不可解析 | `parseOutput` 只认 `CASE/BEGIN/D/V/END/ERR` 六种前缀；未知前缀被忽略（`:415-445` 无 else 分支）⇒ 实际**向后兼容**；但新日志被旧解析器读时 `errorId` 缺失，按 `null` 处理 | C3 的「缺失 ⇒ 未采集」约定 |
| R3 | `expectError` 按下标写会静默错配 | `:341-343` 同类教训 | C1 要求 code 字符串做 key + fail-closed |
| R4 | message 逐字比对 = locale 陷阱 | MATLAB 文案是中文 locale（`spfun` 实证 `matlab:math:mustBeFloat` 的 msg 为中文） | **只比 identifier**；message 永不比对 |
| R5 | `matlab:false` 用例自我断言 | `:741-744` 裁决 A 精神 | C1 禁止声明 |
| R6 | 报告表加列会改动 `toolbox-report.md` 的消费者 | 该 md 被多份 docs 引用 | C5 只**追加**列，不重排既有列序 |
| **R7** | **S2 的覆盖面天生不足：`normal` / `boundary` 用例的「双方均报错」路径仍零校验** | `:745-752` 现状是 `detail = \`双方均报错：TensorLab「${tl.error}」/ MATLAB「${ml.error}」\``（WARN），**只拼字符串、不比 identifier**。S2 只改 `:718` 的 abnormal 分支 ⇒ 非 abnormal 用例即使双方报错且 id 不同，仍只落 WARN | 在 FINAL 与 §8 里明写「S2 只覆盖 abnormal」；若要覆盖其余用例，须另立设计（`expectError` 字段本身与用例类型无关，可复用，但判定链需在 `:745-752` 增设一处，属**独立改动**，不在 S2 范围内） |
| **R8** | identifier 不是单一命名体系 | runtime 侧实证：`MATLAB:TooManyInputs` 只属用户/匿名函数支，内置函数越界走 `MATLAB:maxrhs` | 存档 `expectError.identifier` 必须记「该格实测得到的那个 id」，**禁止按家族推断补齐**；回填时按函数类别（内置 / 用户 / 匿名）分档核对 |

---

## §7 未取证（不许推断补齐）

| # | 项 | 为什么没取 |
|---|---|---|
| U1 | 权威逐例表当前内容（`K`、`B` 现值） | platform 正在写同一文件；并发读可能撞 `rmSync`/`renameSync` 窗口 |
| U2 | `mlCrashCases`（把 MATLAB 打崩的用例集合，`:640` 运行时置 `matlab:false`）的成员 | 只有跑过才知道，静态不可得 |
| U3 | `sparfun.json:556` 当前落 WARN 的**实测**桶计数 | 需跑 compare；Leader 20:35 不批旁路跑 |
| U4 | `IDMARK` 行是否可能被 `printVars` 类逻辑误吞 | 需实现时读 `emitBlock` 全函数确认；本文档只给行位置 |

---

## §8 建议的三步走（每步都可独立否决）

| 步 | 内容 | 影响面 | 需谁批 |
|---|---|---|---|
| **S1** | C2+C3（只采集 identifier，判定链一字不改） | ΔFAIL=0，报告文本新增一列 | 用户（改尺子） |
| **S2** | C1+C4（schema + opt-in 判定），不发一例 | ΔFAIL=0（可证） | 用户 |
| **S3** | 回填：先用 S1 的一轮权威数据算出 `M`，出「逐例 id 对照表」再回填 | ΔFAIL = M，逐条可复核 | 用户，且**先看表** |

---

## §9 附件三元组

| 文件 | bytes | sha256 | LF |
|---|---|---|---|
| `.tmp\static_abnormal_inventory.cjs`（清点脚本） | 2,702 | `FAA3700B38DF25C357865798E38B1C9A3CF56EDBBEC66CE0BFD079102E1DC238` | 55 |
| `.tmp\charconv\abnormal_inventory.txt`（输出） | 3,288 | `8FB3916EFB87776D9CCDEB5922075FC5C18A2D5112B039931A49D457D7DCBDB0` | 88 |
| `tests\toolbox_cases\*.json` 32 文件字节总和 | 384,579 | 未逐文件列表（本文不引用其 sha） | — |

> 本文件自身三元组不写进本文件（度量信息不得写在被度量对象内部），落旁挂 `raw\DESIGN.triple.txt`。

# K13-G1 判定件：B 能否覆盖「同名不同体」——R13 轮

> **性质：判定件，不是修复件。** 本件不改任何 in-tree 源码、不跑 cargo、不碰 `target`（r13b 窗已关并交回 Leader）、不改 `k13-g1-samename.md` 与 `k13-fix-design-b-d.md` 一个字。
> 作者：numeric-core-lead；时间基准 `TZ=China Standard Time (+08:00)`；落盘三元组见文末。
> 引用纪律：本件所有引用按「**路径 + sha256 + 行号**」给出，第三方可逐字打开核对；源码引用统一写 `<行号>|<原文>`（不使用可能出现在源码里的字符做定界符）。

**本件不做的四件事**（防止被误读成修复单）：
1. 不改 `.rs`，不实现 B，也不实现 D；
2. 不跑构建，不复跑任何 exe（r13 exe 未用于本件）；
3. 不重写既有两份证据文件，只在其中**定位**；
4. 不代替 Leader 裁决 B 是否采纳（B 已在 `k13-g1-samename.md` §14 L450 记为「已被裁决不采纳」，本件只按该前提推进判定）。

---

## 0. 结论（一页）

**判定：B 不能解决 G1（同名不同体）。** 这是**无条件性**判定（判据维度不够），不是「代价大所以暂时不做」。

**结论措辞：`BLOCKED — G1 在 D 的单元 id 相等性落地前不修`。**

紧跟声明（任何下游引用必须一并抄走，不得省略、不得断章）：

> **本单不证明 G1 已修复，也不证明 D 能修好 G1；D 的可行性由 `TL-K13-D-UNIT-ID` 自己的实跑证明。**

三条支撑（证据行号见 §1 / §2）：

| # | 支撑 | 关键证据 |
|---|---|---|
| S1 | G1 的两条 B 判据**同时不触发**：`local=true`（不落「槽位不存在」分支）、两侧 `display_name` 都是 `fnA`（不落「名字不符」分支）⇒ 错绑原样存活 | `k13-g1-samename.md` L181–L184 表 + L186 结论句 + L164/L165 dump 读法 |
| S2 | G1 的**三个变体全部落在组合表 #1 格**；B 唯一「零假阳且能拦」的 #3 格只覆盖**异名撞位**，与 G1 无交集 | 同文件 L416（#1）、L418（#3）、L427、L432、L435；§14 L454/L455/L456 |
| S3 | 源码层面 B 的判据**尚不存在**：`runmat-runtime\src` 全目录 151 处 `display_name` 中，**没有任何生产路径**把「句柄携带的 name」与「注册表 `display_name`」做一致性比较 | §3 全节（含穷举命令与阳性样本） |

**一条必须同时写下的现状更正**：任务书前提「校验只看显示名」描述的是 **B 设计稿拟议的判据**，不是当前源码。**当前源码连「只看显示名」这一层校验都没有——它是按 `FunctionId` 直调，名字只进错误文案**（§3.3）。现状比「只看显示名」更弱。

---

## 1. 三问三答（Leader 指定的验收三样）

### 1.A B 能否解决 G1 的判定 → **否（无条件成立）**

**判定**：不能。B 的两条拦截条件在 G1 场景下**一条都不触发**。

**原文坐标**（`k13-g1-samename.md`，41,563 B / LF 564 / CR 0 / sha256 `4A43C798BBAED98778CE6105B868C92ABB236467ACA391D47750B12038C53B33`）：

- L179｜`## 5. B 能不能解决 G1 —— 不能，原因是判据维度不够`
- L181–L184 表格（区间即 Leader 所指「181–186」的表体）：

```
181|| B 的拦截条件 | 本例实测 | 是否触发 |
182||---|---|---|
183|| 目标槽位**不存在**（`local=false` / 名称无法解析） | `local=true` | 否 |
184|| 目标槽位 `display_name` 与句柄携带的 `function_name` **不一致** | 两侧都是 `fnA` | 否 |
```

- L186｜`B 的两条路都不触发 ⇒ **G1 原样存活**。`
- L188｜`B 能做到的只有：把"句柄指向了**别的名字**的函数"这一类错绑拦下来（例如 13 格 `min` 里 `id=2` 落到 `intlinprog`）。**"同名不同体"必须在报告里单列成缺口，不得写成已解决。**`

**「不触发」不是推断，是实测 dump 读法**（同文件 §3，L106 起为机制取证节）：

- L162｜`- `TABLE unit=1 slot=2 func=fnA src=2` —— A 单元（入口 + `proj\fnA.m`）里 `fnA` 占 **slot 2**、`src=2`。句柄 `@fnA` 携带的就是 `function=2`。`
- L163｜`- `TABLE unit=0 slot=2 func=fnA src=0` —— B 单元（`sub\`）里 **slot 2 也恰好是 `fnA`**（这是我用 `aa_pad.m` 配平的，目的是让"槽位号碰撞"与"同名"同时成立）。`
- L164｜`- **三条 `CALL unit=0 id=2 local=true callee=fnA`** —— 与 §2 的三条 203 一一对应（第 1、2、3 条 CALL 分别来自 `solverX` / `solverY` / `solverZ` 的帧）。三条全部 `local=true`、`callee=fnA`。`
- L165｜`⇒ **`local=true` 且 `callee == 创建者给出的名称`**。B 的两条判据（本地存在性、名称一致）**三条路径上同时通过**，静默错绑照旧发生。`

**设计稿自己的同一判定**（`k13-fix-design-b-d.md`，16,888 B / LF 182 / CR 0 / sha256 `C14CE0BA21D46A2F8B3C6DF66EE586AA2FF87CE573DC842554577CB6BF2E3278`）：

- L52｜`- **G1 同名不同体**：两个单元各有一个**同名**函数时，`display_name` 比对**通过**⇒静默错绑继续。K14（目录级污染）正是制造同名函数的现场。**B 对 G1 无效。**`

**G1 三变体与 B 适用域的交集为空**：

- L432｜`- 它拦不住 → **G1 全部三个变体都落在 #1**：①跨目录同名不同体（`203`）、②`feval`/`cellfun` 路径上的同名不同体（同样 `203`）、③同目录同名不同体（`503`）；`
- L418（#3 格，B 唯一有价值格）｜`| 3 | true | 不一致 | 否 | **实测** | 13 格 `min`：`CALL unit=0 id=2 local=true callee=intlinprog`，stdout 84 B（NotEnoughInputs） | **是** | 否（合法调用不会落到异名函数上） | **能**：拦住 13 格实测的异名错绑 |`
- L435（表末整句原文，逐字）｜`⇒ 结论：**B ≠ 0 价值，但 B 的价值只在 #3 一格**。若把 B 的验收写成"零假阳 + 能拦 G1"，则**不存在**这样的 B；若写成"零假阳 + 能拦 13 格实测的异名错绑"，则 B 可落地，且必须把 #2/#4/#5/#6 的让行条件写死。最终采纳与否由 Leader 裁决，本文件不代替裁决。`

⇒ 判定链闭合：**B 的唯一有效格（#3）与 G1 的落格（#1）不相交 ⇒ B 对 G1 的价值为 0，不是「有限」而是「零」。**

### 1.B 「校验只看 `display_name`」的代码位置 → **未定位（源码中不存在该校验）**

**结论先行**：按「路径 + sha + 行号」去源码里找「句柄 name 与注册表 `display_name` 的一致性校验」，**找不到**。**不写「未定位」以外的任何措辞，也不拿相近函数充数。** 该判据只存在于 **B 设计稿** `k13-fix-design-b-d.md` L34–L43 的拟议伪码，且该稿 L52 自认它对 G1 无效。

**为什么找不到（穷举与阳性样本，遵守「0 命中 ≠ 不存在」）**：

穷举命令（可复现，PowerShell 5.1）：

```
Get-ChildItem -Path 'F:\软件开发\TensorLab\third_party\runmat\runmat-runtime\src' -Recurse -Filter *.rs -File |
  Select-String -Pattern 'display_name' -SimpleMatch
⇒ TOTAL_MATCHES=151   FILES_WITH_MATCH=29
```

- 形态 `display_name ==` / `== display_name` / `display_name !=`：**0 命中**。
  **阳性样本（证明该标识符确实存在、换形态就能命中）**：`runmat-runtime\src\user_functions.rs:552|assert_eq!(call.display_name, "published");` —— 它是 `assert_eq!` 宏形态，二元 `==` 正则看不见它，故另做下述穷举，**不把该 0 直接当结论**。
- 弱比较形态 `assert|ends_with|starts_with|.contains(`：**8 处命中，全部在 `#[test]` 内**，且与函数名校验无关：
  - `user_functions.rs:552`、`builtins\io\repl_fs\run.rs:352`、`:368`（源文件显示名断言）；
  - `builtins\plotting\ops\fcontour.rs:1180`、`histogram.rs:870`、`:950`、`polarhistogram.rs:857`、`findobj.rs:1001` —— 这些是**图形对象属性 `display_name`**（另一概念），不是函数名。

**范围限制（必须保留）**：以上穷举只覆盖 `runmat-runtime\src`。`runmat-vm` / `runmat-core` / `runmat-execution` **未做同形态穷举**，本件对它们不声明「无该校验」；本件只逐字读了 `runmat-vm\src\bytecode\program.rs`（见下）。

### 1.C 若判「不能」，D 需要哪些额外信息 → 见 §4（只列信息需求，不设计实现）

---

## 2. 引用坐标表（可逐字打开）

> 源码 mtime 全为 `2006-07-24 09:21:28.000`（vendor 固定时间戳）⇒ **源码引用一律用 sha256，不用 mtime**。文档 mtime 正常。

| 代号 | 路径 | sha256 | bytes | LF/CR | mtime |
|---|---|---|---|---|---|
| M1 | `docs\review\2026-12-08-k13-dir-func-binding\k13-g1-samename.md` | `4A43C798BBAED98778CE6105B868C92ABB236467ACA391D47750B12038C53B33` | 41,563 | 564 / 0 | 2026-12-09 03:37:58.220 |
| M2 | `docs\review\2026-12-08-k13-dir-func-binding\k13-fix-design-b-d.md` | `C14CE0BA21D46A2F8B3C6DF66EE586AA2FF87CE573DC842554577CB6BF2E3278` | 16,888 | 182 / 0 | 2026-12-09 03:31:07.221 |
| C1 | `third_party\runmat\runmat-runtime\src\lib.rs` | `02F1D1558A2FD49B9F869389DEB939A3AAC475E7085B5936240A4A9783108621` | 140,288 | 3663 / 0 | 2006-07-24 09:21:28.000 |
| C2 | `third_party\runmat\runmat-runtime\src\user_functions.rs` | `D0FDA402759438CB87C8718B876ACDF21E4C1C07E39DBF21CFB39AAADBEBE845` | 19,444 | 571 / 0 | 2006-07-24 09:21:28.000 |
| C3 | `third_party\runmat\runmat-value\src\callable\closure.rs` | `0E3016871265CAE39FF7E74191B06A405C151B8ACCDD1BAA8400CA50A5A0A2E8` | 177 | 8 / 0 | 2006-07-24 09:21:28.000 |
| C4 | `third_party\runmat\runmat-vm\src\bytecode\program.rs` | `8D3B639359950970FDB9544EDDE4E269B02C85C89186BAA429CACCEAC0EDD5AC` | 32,482 | 927 / 0 | 2006-07-24 09:21:28.000 |
| C5 | `third_party\runmat\runmat-runtime\src\builtins\acceleration\gpu\arrayfun.rs` | `57125F8E2E49DC14C8334E04CDEEE6866506E0A55EBC20FC1A28C669C49F073F` | 110,201 | 2834 / 0 | 2006-07-24 09:21:28.000 |

### 2.1 §14 六个缺口（逐条，不许只写「六个」）

`k13-g1-samename.md` L448｜`## 14. 可触发但未修缺口登记（fail-closed 引用）`；L450｜fail-closed 前言（「凡本节登记的缺口…**不得**判为"通过"，也不得引用任何"B 能拦"的说法」）。

| 行号 | 缺口 | 出处摘要 |
|---|---|---|
| L454 | **U1 G1 跨目录同名不同体**（`G1_DIRECT/G1_FEVAL/G1_CELLFUN` 全 `203`） | B 不能（#1 格，永不触发）；未修；D；fail-closed |
| L455 | **U2 G1 变体：`feval`/`cellfun` 路径** | B 不能；未修；D（旁路随 D 自动覆盖）；fail-closed |
| L456 | **U3 G1 变体：同目录同名不同体**（后声明者获胜 `503`） | B 不能（#1 格）；未修；D + 新缺口 G5；fail-closed |
| L457 | **U4 84B 异名撞位组**（B 唯一可覆盖格） | **能但 B 已不采纳**；未修；**单独登记、与 U1–U3 同级**，不得写成「已被 B 覆盖」 |
| L458 | **U5 伪名污染 `anonymous#<name>`**（`anonymous#2` 出现在两个 unit） | 不能；未修；D；fail-closed |
| L459 | **U6 G5 同单元重名不报错** | 不能；**缺陷（MATLAB `103` / TL `503`，见 §16）**；D 落地时必须一并显式化 |

L461｜`### 14.1 引用模板（其他文档/报告引用本节时照抄）`；L463｜模板全文（引用 U1–U6 时照抄该行，勿改写）。

### 2.2 设计稿 §4「两张追踪单」原文行

`k13-fix-design-b-d.md` L107｜`## 4. 两张追踪单（内容已备，**我没有建单工具**）`；L109｜说明（无建单接口，需 Leader / platform-eng 落单）。
- L111｜**单 T1（G1 同名不同体未覆盖）**：`现象=`display_name` 相同 ⇒ B 校验通过、静默错绑继续（K14 同族）；证据=本文 §1.3 G1；最小复现=N1 用例目录；验收=修后落到创建单元的函数，且修前实跑能复现错绑。`
- L112｜**单 T2（handle→Closure 旁路未覆盖）**：`现象=`arrayfun.rs:991-993` 等转换点在 `bound_function: usize` 后按 id 直调，绕过任何名字/单元校验；…`

### 2.3 §2 冻结锚的性质（**不得被读成新锚读数**）

`k13-g1-samename.md` §2（L73 起）的三个 `203` 来自**r13 之前的冻结基线 exe**：

- L76｜`EXE_PATH   = F:\软件开发\TensorLab\target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe`
- L77｜`EXE_BYTES  = 180750848`
- L78｜`EXE_SHA256 = C6BAF9809B468271FF43868B8CEC6C66D0B9D068C38F516868F33F310CCDDAAD`
- L79｜`EXE_MTIME  = 2026-12-08 22:06:05.311`
- L81｜`EXIT       = 0`；L90–L92｜`G1_DIRECT 203` / `G1_FEVAL 203` / `G1_CELLFUN 203`；L96｜stderr 仅 `[VM 183.0 ms]`
- L104｜`…**三条路径都没有诊断**：`EXIT=0`，stderr 除 VM 计时行外为空，三个 `catch` 分支一次都没进（没有 `G1_*_ID` 行）。`
- 对照（本体 `103`）：L173–L174｜`CTL_EXIT = 0` / `CTL_Y 103`；L177｜`⇒ A 单元 `fnA` 的真实输出 = `103`。§2 的 `203` 因此可判定为**执行了另一个函数体**…`

**锚已换，未复跑**：r13 的 `target\debug\tensorlab.exe` 已是 **180,838,400 B / sha256 `DC623D4CF064D9769260CA51EB033F1C5DB7161D95C5B01D9B807BA74B8D4DA1` / mtime 2026-12-11 09:38:05.003**。本件的三条 `203` **来自 `C6BAF980…`**（180,750,848 B，r13 之前的锚）；**本件未用 r13 exe 复跑 G1**。任何读者不得把 `C6BAF980…` 的读数当成 r13 读数。

---

## 3. 源码侧核对（本轮逐字读，非引用二手结论）

### 3.1 分派点实况：名字只进文案，调用按 id

C1 `runmat-runtime\src\lib.rs`：

- `1589|Value::BoundFunctionHandle { name, function } => {`
- `1590|            let request = crate::user_functions::CallableRequest::semantic(`
- `1591|                function,`
- `1602|                format!("semantic function handle '{name}' ({function}) is unavailable"),`

⇒ `name` 只出现在 **L1602 的错误文案**里；判据侧只送 `function`（`usize`）。**L1589–L1604 内没有任何 `display_name` 取值或比较**。

- `1605|        Value::Closure(c) => {`
- `1606|            if let Some(function) = c.bound_function {`
- `1623|                        "semantic closure '{}' ({function}) is unavailable",`
- `1624|                        c.function_name`

⇒ `function_name` 只出现在 **L1623–L1624 的文案**里；调用按 `c.bound_function` 直调。

C2 `runmat-runtime\src\user_functions.rs`：

- `47|    pub fn semantic(function: usize, args: Vec<Value>, requested_outputs: usize) -> Self {`
- `49|            identity: CallableIdentity::BoundFunction(runmat_types::FunctionId(function)),`
- `50|            fallback_policy: CallableFallbackPolicy::None,`

⇒ 策略与身份**硬编码**，「单元」概念无处表达；失败后无名字兜底（`None`）。

C3 `runmat-value\src\callable\closure.rs`（全文仅 8 行）：

- `4|pub struct Closure {`
- `5|    pub function_name: String,`
- `6|    pub bound_function: Option<usize>,`
- `7|    pub captures: Vec<Value>,`

⇒ 闭包**有** `function_name`（推翻曾写过的「闭包无 name」），但**无 unit 字段**。

C4 `runmat-vm\src\bytecode\program.rs`：

- `129|pub struct FunctionRegistry {` / `132|    pub names: HashMap<String, FunctionId>,`
- `141|        let mut ids: Vec<_> = functions.keys().copied().collect();`
- `142|        ids.sort_by_key(|id| id.0);`
- `145|                names.entry(function.display_name.clone()).or_insert(id);`
- `162|    pub fn resolve_name(&self, name: &str) -> Option<FunctionId> {`

⇒ 先按 id 升序，再 `or_insert` ⇒ **同名取最小 id**。这是「按名恢复 ≠ 恢复到创建者」的机制来源（设计稿 L54 的 G3），也是 B 无法表达单元身份的另一面。

C5 `runmat-runtime\src\builtins\acceleration\gpu\arrayfun.rs`（旁路点）：

- `991|            Value::BoundFunctionHandle { name, function } => Ok(Callable::Closure(Closure {`
- `992|                function_name: name,`
- `993|                bound_function: Some(function),`
- `994|                captures: Vec::new(),`
- `995|            })),`

⇒ 注意：设计稿 M2 L112 记作 `arrayfun.rs:991-993`，**实际是同一字面量、跨 L991–L995**（`bound_function` 落在 L993）。此差异只是行窗口径，不改变结论；本件按实测区间 L991–L995 引用。

### 3.2 B 的拟议判据在源码中不存在

M2 L34–L43（`k13-fix-design-b-d.md`）给出伪码：「`Some(f) if f.display_name == name => 放行 … 名字不符 ⇒ 交叉单元嫌疑`」。**全仓库 `runmat-runtime\src` 中无此分支**（§1.B 穷举）。M2 L16 亦称「B 的一致性校验**可以**覆盖闭包」——「可以」是**设计可行性**，不是已实现。

### 3.3 现状比「只看显示名」更弱（必须写进任何引用本件的报告）

任务书前提写作「校验只看显示名，名字相同即通过」。实测：**现状根本不做名字校验**，直接按 `FunctionId` 调（C1 L1590–L1591、C2 L47–L50）；名字只在形参绑定与错误文案里出现（C1 L1602 / L1624）。若把「只看显示名」当既成事实写进评审，会让读者以为现有一层较弱但存在的校验、B 是「把弱校验做强」——**这是错的**：B 是**从零新增**一层名字校验，而这一层在 G1 上恒放行（S1）。

---

## 4. 两条反证（给推理链，不只给结论）

### 4.1 不能用 `SourceId`（**实测反证**）

**结论**：`SourceId` 不能充当编译单元标签；D 必须新引入 `CompilationUnitId(u32)`。

**推理链**：
1. 若 `src` 能当单元标签，则**同一单元内所有函数的 `src` 必须相同**，且**不同单元之间必须不同**。
2. 实测数据（M1 §3 dump，L131–L157 共 7 组布局、每组 5 条）：`unit=0` 的 `solverX / solverY / solverZ / aa_pad / fnA` **全部 `src=0`** —— 同一单元内 `src` 恒为 0，**在单元内退化为常量**。
3. 实测反例（M1 L162 / L163）：A 单元 `fnA` = `src=2`，B 单元 `fnA` = `src=0` —— 跨单元时 `src` 的取值由**函数类别**（命名函数 `src=2`、匿名闭包 `src=1`、toolbox 单元 `src=0`）决定，不是由单元决定。
4. ⇒ `src` 既不能区分单元（13 格全 0），也不能标识函数身份（同单元内相同）；且同一函数在两单元可给出不同 `src`（步骤 3 只说明它随布局/类别变，不随单元稳定）。
5. ⇒ 用 `src` 当单元标签会把「不同单元」判成「同单元」（全 0 时），结论**方向性错误**。

**原文坐标**：
- M1 L206｜`3. **不需要 `SourceId`**：本次 dump 直接给出反证——A 单元的 `fnA` 报 `src=2`，B 单元的 `fnA` 报 `src=0`，而 13 格 `unit=0`（toolbox 单元）里 8 个函数**全部** `src=0`。`SourceId` 会退化为常量，不能当单元标签（与既有结论一致）。`
  （复现口径说明：§3 dump 的 L131–L157 里 `unit=0` 可辨识出 5 个函数名；L206 的「8 个函数」是 §13 全场 13 格的汇总口径。本件按 L206 原文引用，同时给出可直接核对的行窗，**不把两个口径混算**。）
- M1 L261（更正 3 实测反例）｜`| **实测反例** | A 单元 `fnA` = `src=2`，B 单元 `fnA` = `src=0`，匿名闭包 = `src=1`，13 格 `unit=0`（toolbox 单元）8 个函数**全部** `src=0` ? `src` 会退化为常量。 |`
- M1 L262（新表述）｜`| **新表述** | `SourceId` 是函数粒子度的，且可退化为 0；D 必须新引入 `CompilationUnitId(u32)`。 |`
- M1 L363｜`2. `src=1`（匿名）与 `src=2`（命名）在**同一单元内**可区分，但跨单元无意义（13 格 toolbox 单元全 `src=0`）? **不能用 `src` 替代单元 id**。`
- M2 L61（设计稿同款反证）｜`- 形态：`pub struct CompilationUnitId(pub u32)`（与 `local_id!` 同族，但**单独定义**，不复用 `SourceId`——实测反例：`unit=0` 8 个函数 `src` 全为 0，`SourceId` 是函数粒度且会退化为常量）。`

### 4.2 不需要函数体指纹（**推断·未证**）

**原文**：M1 L205｜`2. **不需要函数体指纹**：本例两侧函数体不同但结构相同（都是 `x + c`），指纹可在编译期算出，但对"同一函数被编译两次"的合法场景会假阳；单元 id 是构造上唯一能区分"这是哪个单元的 fnA"的量。`

**性质判定：推断·未证。** 依据：
- 仓内**没有**「同一函数在两单元各编译一次、比较函数体指纹是否相等」的实测（M1 §7 未完成项 L213–L215 未含该项；M1 §2/§3/§11/§13 的 dump 也没有指纹字段）。
- 因此「会假阳」是**机制推断**（指纹只反映函数体文本/结构，不反映单元归属；同一函数体合法地出现两次即撞车），**不是实测结论**。
- 若要把该条升级为实测，需一次专门实验（属 D 的信息需求，见 §4.3 第 3 项），本件**不代为设计实现**。

**同时可写的确定性部分（非推断）**：`Value::BoundFunctionHandle` 当前**不携带任何函数体派生量**（C1 L1589 的字段只有 `name`、`function`），所以「指纹方案」本身也是一次载荷改动，与 unit id 方案**同属载荷升版**，不存在「指纹改动更小」的既成事实。

### 4.3 D 需要哪些额外信息（只列信息需求，不设计实现）

| # | 信息需求 | 出处 | 当前是否具备 |
|---|---|---|---|
| 1 | **单元身份量**：一个与 `FunctionId` 旁挂的 `CompilationUnitId(u32)`，由 session 单调分配 | M1 L204；M2 L61–L62 | **不具备**（`Closure` 无 unit 字段：C3 L4–L7；handle 无 unit 字段：C1 L1589） |
| 2 | **判据量**：跨单元判定须比较「创建单元 id == 执行单元 id」，而非名字；槽位需在单元内有效 | M1 L204；M2 L69–L71 | **不具备**（现判据为零，见 §3.1） |
| 3 | **函数体指纹是否真会假阳**的实测（决定能否把指纹当辅助判据） | M1 L205（推断） | **不具备**（推断·未证，§4.2） |
| 4 | **持久化边界元数据**：句柄经 `value_codec` 序列化时 unit id 是否可存；旧载荷如何显式拒绝 | M1 L207；M2 L84–L86；M1 §12 L372 | **不具备**（旧载荷拒绝机制未落地） |
| 5 | **G5 同单元重名的分离判据**（同单元重名是否升为 Error，与 G1 分列） | M1 L459（U6）+ §16.3（L525 起，MATLAB `103` / TL `503`） | 真值**已取得**；实现判据未定 |

`M1 §12`（L368–L374）另列了 5 条**落地前置**（session 单调分配 / 不跨进程稳定 / 载荷不写 unit id 且旧载荷显式拒绝 / `FunctionId` 保持 `usize` / 升版本+CHANGELOG+`xtask layers` 口径），那是设计前置，不是本件的判定内容，**照抄即引用，不在此处改写**。

---

## 5. 未做项与不证明事项（fail-closed，一条不许省略）

| # | 未做 / 不证明 | 原因 | 后果 |
|---|---|---|---|
| N-a | **修后实跑（B 或 D 修复后应落到创建单元）未做** | B 未实现、D 未落地；本单禁改 `.rs`、禁跑 cargo；r13 窗已交回 | 任务「验收标准 1」的**修后一格空缺**；本单**不得**判为「验收标准全部满足」 |
| N-b | **G2 零假阳对照未做（B 实现后才有意义）** | 同 N-a（M1 L214） | 不得声称「B 零假阳已实测」；G2 现只有**基线**（M1 §11.2 L304 起、§11.3 L325 起） |
| N-c | **r13 exe 未用于复跑 G1** | 窗已关、Leader 禁跑 | 三个 `203` 只对 `C6BAF980…` 成立（§2.3） |
| N-d | **`runmat-vm` / `runmat-core` / `runmat-execution` 未做 `display_name` 穷举** | grep 工具在该目录树 30 s 超时；本件只逐字读 C4 一个文件 | 「无该校验」的适用范围仅到 `runmat-runtime\src`（§1.B 范围限制） |
| N-e | **G5 的实现判据未定** | 真值已取得（MATLAB `103` / TL `503`），但属 D 的设计范畴 | G5 仍为「待定缺陷」，不得推定补位 |

---

## 6. 引用本件的模板（下游照抄）

> 「K13-G1 判定见 `docs\review\2026-12-08-k13-dir-func-binding\VERDICT-K13-G1-R13.md`：**B 不能解决 G1（同名不同体）**，G1 三个变体全部落在 `k13-g1-samename.md` §13.1 的 #1 格，B 唯一有效格 #3 只覆盖异名撞位；判定为 `BLOCKED — G1 在 D 的单元 id 相等性落地前不修`。**本判定不证明 G1 已修复，也不证明 D 能修好 G1；D 的可行性由 `TL-K13-D-UNIT-ID` 自己的实跑证明。** 相关缺口 U1–U6 按 `k13-g1-samename.md` §14 的 fail-closed 口径引用，不得写成「已有缓解」。」

---

## 7. 落盘三元组

- 路径：`F:\软件开发\TensorLab\docs\review\2026-12-08-k13-dir-func-binding\VERDICT-K13-G1-R13.md`（**新建文件**；`k13-g1-samename.md`、`k13-fix-design-b-d.md` 未改一字）
- bytes / sha256 / mtime / LF / CR：见交付消息中的三元组（写入后实测，本件不自报未测值）
- 时间基准：`TZ=China Standard Time (+08:00)`

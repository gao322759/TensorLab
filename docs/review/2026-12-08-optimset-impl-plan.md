# `TL-OPTIMSET-IMPL-V2` 改动方案（只出方案，未改一行代码）

> 状态：**方案稿，等 Leader 放行构建令后才动码**。
> 作者：numeric-core-lead　日期：2026-12-08 19:2x
> 规格来源：`docs/review/2026-12-07-optimset-55fields-spec.md`（18,908 B，`A2E5A3D1…7E3D`，由 toolbox-lead 交付，本文不改其结论）
> 代码基线（零改动实证）：`optimset.rs` 17,795 B / mtime 2006-07-24 09:21:28 / `917653C7F66D99DA85B3D99EA12717FD5EFD377BEDCF33C35026CB552E12FD3E`

## 1. 现状（代码级，逐处已核）

| 位置 | 现状 | 与 MATLAB 的差 |
|---|---|---|
| `optimset.rs:197-245` `optimset_builtin` | 从 `StructValue::new()`（**0 字段**）起底，把入参字段/名值对逐个 insert | 缺 55 个默认字段 ⇒ `numel(fieldnames)`=0（应为 55） |
| `optimset.rs:204-208` 结构体入参 | **全部字段原样搬入**，不过滤 | `optimset(struct('Bogus',1))` 保留 `Bogus`（应丢弃） |
| `optimset.rs:219-222` / `238-241` 名值对 | `canonical_option_name(name)` 后直接 insert，**不校验是否合法** | 未知名被静默接受（应报 `MATLAB:optimset:InvalidParamNameWithLink`） |
| `optimset.rs:210-215` 只有 1 个非结构体实参 | 报 `RunMat:optimset:InvalidArgument` | 应为 `MATLAB:optimset:FcnNotFoundOnPath`（消息内函数名转小写） |
| `optimset.rs:227-233` 奇数名值对 | 报 `RunMat:optimset:InvalidArgument` | 应为 `MATLAB:optimset:ArgNameValueMismatch` |
| `optimset.rs:202-225` `optimset([])` | 空 `Tensor` 落到 `other` 分支 ⇒ 少一个实参 ⇒ 报错 | 应返回 55 字段（N4） |
| `common.rs:345` | `"specifyobjectivegradient" \| "gradobj" => "SpecifyObjectiveGradient"` | `optimset('GradObj','on')` 字段名被改写（应保持 `GradObj`） |

关键底层事实（已核，非推测）：
- **`StructValue.fields` 是 `IndexMap<String, Value>`**（`runmat-value/src/aggregate/structure.rs:6`）⇒ 插入序即 `fieldnames` 序，**保序天然可满足**，不需要额外排序代码。
- 空 double 0×0 的既有构造方式是 `Tensor::new(Vec::new(), vec![0, 0])`，仓库内已被大量使用（`runmat-runtime/src/lib.rs:952`、`array/creation/empty.rs:424`、`array/introspection/isempty.rs:127` 等 20+ 处），**不是新造法**。仍需 1 条探针（见 §5）确认 `isempty`/`size`/`class` 三语义。
- `MATLAB:` 前缀的 identifier 在 Rust builtin 里**已有先例**（`builtins/io/avi.rs`、`math/dde/dde23.rs`、`math/ode/deval.rs` 等），不是只能写 `RunMat:`。

## 2. 设计（5 个改动点，全部落在 `optimset.rs`）

### 2.1 55 字段底稿
```
const OPTIMSET_FIELD_NAMES: [&str; 55] = [ ... ];   // 顺序逐字等于规格 §2 表（非字母序）
fn base_options() -> BuiltinResult<StructValue>      // 依序插入 55 键，值统一 Tensor::new(Vec::new(), vec![0,0])
```
值**只能**是空 double；不得用 `Value::Num(0.0)`、不得用空字符串（规格 ②）。

### 2.2 名单匹配器（替代 `canonical_option_name`）
```
fn canonical_from_list(name: &str) -> Option<&'static str>   // eq_ignore_ascii_case 命中 55 名单 → 返回表内写法
```
- 命中：写入**表内写法**（`'maxiter'` → `MaxIter`，M3）。
- 未命中：报 `InvalidParamNameWithLink`（B1）。
- **`optimset` 不再调用 `common::canonical_option_name`**（两个调用点都换掉）⇒ `GradObj` 自然保持 `GradObj`（E5），不需要动 `common.rs`。
- 副作用（正面）：`FunctionTolerance`/`StepTolerance`/`OptimalityTolerance` 这类**只在 `optimoptions` 里合法**的现代名，在 `optimset` 下会按 B1 报错 —— 这比现在"被 `canonical_option_name` 悄悄映射成 `TolFun`/`TolX`"更贴近 MATLAB。

### 2.3 入参分派（`optimset_builtin` 重写主干，签名不动）
| 入参形态 | 行为 |
|---|---|
| 无参 | `base_options()` |
| 第 1 个是**空数组**（`Value::Tensor` 且 `is_empty`） | `base_options()`（N4，`optimset([])` 不报错） |
| 第 1 个是结构体 | `base_options()` + **只按 55 名单覆盖**，未知名丢弃（E1），顺序不变 |
| 第 1 个是字符串/字符，且**无第二个实参** | `FcnNotFoundOnPath`，消息内函数名 `to_lowercase()`（N2/E8） |
| 其余 | `base_options()` + 名值对写入；奇数列 → `ArgNameValueMismatch`（B1/B2/E4） |

### 2.4 三个新错误描述符（`OPTIMSET_ERRORS` 从 2 条扩到 5 条）
```rust
OPTIMSET_ERROR_INVALID_PARAM_NAME   // MATLAB:optimset:InvalidParamNameWithLink
OPTIMSET_ERROR_ARG_NAME_VALUE_MISMATCH // MATLAB:optimset:ArgNameValueMismatch
OPTIMSET_ERROR_FCN_NOT_FOUND        // MATLAB:optimset:FcnNotFoundOnPath
```
保留原 2 条（`InvalidArgument`/`InvalidInput`）不动，避免打断既有 4 条单测与 `optimset_descriptor_signatures_cover_core_forms` 里的 codes 断言 —— **该断言要同步加 3 个 code**（属"改测试"？不：这是本改动引入的新接口事实，必须同步；改动会在交付里单列）。

### 2.5 不做的事（明确划界）
- **不动 `common.rs:345` 的别名映射**（理由见 §3 决策点 A）。
- 不动 `optimoptions.rs`（它需要 `SpecifyObjectiveGradient` 作为规范名，与 `optimset` 语义不同）。
- 不动 `fminunc.rs` 等求解器（除非 Leader 批准决策点 C）。

## 3. 三个决策点（**必须先由 Leader 裁决，我不自行选边**）

### A. 删 `common.rs:345` 的 `gradobj` 别名 —— **规格 §10 第 8 步这么写，但我建议不删**
证据：`canonical_option_name`（`optim/common.rs:336`）的调用方**不止 optimset**：
- `optimset.rs:220 / 239`
- `optimoptions.rs:600 / 629 / 651`（`optimoptions` 的规范名**就是** `SpecifyObjectiveGradient`）

若按规格删掉 `"gradobj"` 这条映射，`optimoptions('fminunc','GradObj','on')` 会从"映射成 `SpecifyObjectiveGradient`"变成"未知选项名"⇒ **在修 optimset 的同时打断 optimoptions**。
我的建议：**只让 optimset 不再走这个函数**（§2.2），`common.rs` 一字不动 ⇒ E5 达成，optimoptions 零影响。规格那一步的意图（optimset 不改名）达到了，手段更窄。

### B. 错误 message 的语言口径
MATLAB 的 message 随 locale 变：规格 §3 记的是本机中文（`参数名称 'Bogus' 无法识别。…`）。把中文硬编码进 Rust 会让断言绑死在 locale 上。
我的建议：**identifier 逐字对齐**（`MATLAB:optimset:*`，locale 无关，是真正的契约）；**message 用英文规范文案**，并在报告里写明"message 未做中文逐字对齐，因它是本地化产物"。若 Leader 要中文逐字，我照做，但需要在报告里挂"locale 绑定"风险。

### C. `GradObj` 与求解器的耦合 —— **这是本单最容易被忽略的回归**
现状：`optimset('GradObj','on')` 被改名成 `SpecifyObjectiveGradient`，而 `fminunc.rs:591` 正是读 `option_bool(options, "SpecifyObjectiveGradient", ...)`。改成保 `GradObj` 后，**fminunc 就读不到用户用 optimset 设的 GradObj** ⇒ 求解器路径行为变化（MATLAB 侧 fminunc 两种写法都认）。
三条路：
1. 本单只管 optimset，把"fminunc 不认 GradObj"登记 known-asymmetry、另开单（**最小爆炸半径**，但短期行为退化）；
2. 本单顺带在 `option_bool` 侧加双名匹配（`SpecifyObjectiveGradient` ←→ `GradObj`），一次性对齐 MATLAB（改动面扩到 `common.rs` + 至少 `fminunc.rs`，**但这是 MATLAB 真行为**）；
3. 暂不改 GradObj（放弃验收 ④ 的第 3 条）。
我倾向 **2**，理由是"改了不留退化"；但 2 会扩大本单范围、且额外改动需要独立验证。**请 Leader 裁**。

## 4. 验收对照（改完逐条实跑，不接受转述）

| # | 验收 | 现状 | 目标 | 判据来源 |
|---|---|---|---|---|
| ① | `numel(fieldnames(optimset))` | 0 | **55** | 规格 §7 |
| ② | 字段名 + 顺序 | 0 个 | 与 §2 表**逐字同序** | E7 前 5 名 `Display,MaxFunEvals,MaxIter,TolFun,TolX` |
| ③ | `optimget(optimset,'TolFun')` / `(…,42)` | 报 `nonExistentField` | `[]` / `42` | S6/E9 |
| ④ | 3 条缺陷各自"失败→修复"对照 | 见 §1 | 未知名报错 / `optimset([])` 返回 55 字段 / `GradObj` 保名 | B1、N4、E5 |
| ⑤ | `optimget` 9 条真值表 + `--only-fn optimget` 7P | 全绿 | 不回归 | 规格 §7 第 5 条 |

**反向破坏必验 4 条**（规格 §7 ⚠ 块，改完一个字不改地跑）：
```
isempty(optimset)                     % 必须 0（不能因 55 字段全空 double 变成 1）
isempty(optimget(optimset,'TolFun'))  % 必须 1
optimget(optimset,'TolFun',42)        % 必须 42
optimget(optimset,'Bogus')            % 必须报 MATLAB:optimget:InvalidPropName（不得被 [] 分支吃掉）
```

## 5. 实现前必须先跑的探针（1 条，不许推测）
空 double 的三语义：`Tensor::new(Vec::new(), vec![0,0])` 作为 55 个字段的值时，
`isempty(optimset.TolFun)`=1、`size(optimset.TolFun)`=[0 0]、`class(optimset.TolFun)`='double'，
且**结构体整体** `isempty(optimset)`=0、`numel(optimset)`=1、`numel(fieldnames(optimset))`=55。
※ 仓库已有 20+ 处同一构造被用于空数组（§1），所以风险低；但按规格要求仍要以探针为准，探针是单测形式（需构建窗口）。

## 6. 影响面
- 直接改：`third_party/runmat/runmat-runtime/src/builtins/math/optim/optimset.rs`（1 个文件）；其 `#[cfg(test)]` 内 4 条既有单测中 1 条断言 codes 需同步扩展。
- 不改：`common.rs` / `optimoptions.rs` / `fminunc.rs`（除非决策点 C 选 2）/ `toolbox/**` / 用例 / tol / runner。
- 下游敏感点：凡是用 `optimset` 产出的 options 传给 `fminunc/lsqnonlin/…` 的路径，字段集合从 0~N 个变成 55 个（多出的 52 个是 `[]`），**求解器必须能容忍 `[]` 值**——这是与本次改动绑定的、必须同批验证的行为面。若某求解器把"字段存在但为 `[]`"当错误，会在验收 ⑤ 暴露。

## 8. 决策落定（Leader 2026-12-08 19:29 / 19:30 裁定，**覆盖 §3 的待裁状态**）

| 决策点 | 裁定 | 落地做法 |
|---|---|---|
| **A** 是否删 `common.rs:345` 的 `gradobj` 别名 | **不删（按建议）** | `common.rs` 一字不动；`optimset` 改用 §2.2 的 55 名单匹配器，E5 由"走另一条匹配路径"达成 |
| **B** message 语言 | **identifier 逐字（`MATLAB:optimset:*`）+ message 英文规范文案**（全批统一口径，与 runtime 那单一致） | 报告注明"中文是本机 locale 产物，只登记不落地" |
| **C** `GradObj` 与求解器耦合 | **走 (2) 的窄版**：仅在 `option_bool` 加双名匹配 | 边界：`GradObj` 与 `SpecifyObjectiveGradient` 两名都认；**`canonical_option_name` 与 `common.rs` 不动**；`optimoptions` 路径不得回归 |

Leader 明确否掉的两条备选，原话要点记在这里，避免将来重开：
- **不许走 (1)（登记 known-asymmetry）**：现状 `optimset('GradObj','on')` → 改名 → `fminunc.rs:591` 能读到；保 `GradObj` 后读不到是**本次改动新制造的回退**，不是"既有缺陷"，不能拿登记挡枪。
- **不许走 (3)（放弃验收 ④ 第 3 条）**：放弃验收＝改尺子，用户批的是"对齐"不是"降要求"。

### 8.1 C 的验收：4 格 × 改前/改后 = 8 格，逐格给行为证据
| | 设 `GradObj` | 设 `SpecifyObjectiveGradient` | 两个都不设 |
|---|---|---|---|
| `fminunc` 是否走解析梯度（用户函数返回 `[f,g]` 时是否被采用） | 格 1 | 格 2 | 格 3（基线：不走） |
※ 第 4 格 = 两个都设且**值冲突**时的优先级（MATLAB：`SpecifyObjectiveGradient` 优先或报错——**以实跑为准**，不许先写结论）。
※ 改前 4 格（现行 exe）与改后 4 格（新 exe）逐格并列，每格给 `exit` + stdout/stderr 原文，不许只给"通过/不通过"。

### 8.2 升为验收项：求解器必须容忍 52 个 `[]`
本改动后 options 从"0~N 字段"变成"55 字段（其中 52 个为 `[]` double 0×0）"。凡把 options 传进求解器的路径都要实测：
- `fminunc`、`fmincon`、`lsqnonlin` **各至少 1 条**，输入 `optimset()`（55 字段全 `[]`）+ 正常目标函数，证明不因 `[]` 值报错、结果与改前一致。
- 若任一条把"字段存在但为 `[]`"当错误，即为本次改动的真缺陷，**另开单**，不得就地放宽。

### 8.3 产物归属自证（与 runtime 同 crate）
`optimset.rs` 与 runtime 本次改的 `builtins/common/indexing.rs` **同在 `runmat-runtime` crate**，构建顺序为 runtime 之后。故：
- 我的构建**动手前**先 `Get-FileHash` 记录 `common/indexing.rs` 当时三元组（sha256 / bytes / mtime）；
- 报告里写清「本次构建时 `indexing.rs` 已是 runtime 的文案改后版本（sha `…`）」，附三元组原文；
- 不得只写"我已在其后构建"这种无法自证的话。

### 8.4 我这侧两处 canary 的静态核查结论（Leader 19:29 要求「先静态核，别预先改」）
| 位置 | 断言 | 静态结论 | 依据 |
|---|---|---|---|
| `crates\tl-kernel\tests\k2_scalar_colon.rs:184` | `err.contains("exceed")` | **不被牵连，保持绿** | 新文案 `Index exceeds the number of array elements. Index must not exceed 1.` **仍含 `exceed`** |
| `crates\tl-kernel\tests\kernel_canaries.rs:660` | `probe.error_text().contains("Index out of bounds")` | **大概率不被牵连** | 该 canary 打的是 `tc(idx,:)` 双索引读（矩阵 `Row index/Column index out of bounds` 路径，`indexing.rs:391/397/434/440/478/484/529/535` 一带）；runtime 只动 `:584-595` / `:596-608` 两个**标量** arm 的 msg，且明示"不动 `Index out of bounds`"。**最终以构建窗口内 `cargo test --test kernel_canaries` 实跑为准**，若破则按预授权只改期望串并登记"因哪条文案变更而失效" |

另获准：`k2_scalar_colon.rs:156-158` 的**注释**与源码不同步（注释仍写 `x(2) → Slicing only supported on tensors`），允许同步这 3 行纯注释，**不动任何断言**。

### 8.5 Leader 19:34 追加的两道闸（**C 的 8 格批准但加条件**）

**(闸 1) 改前 4 格里必须有"解析梯度确实被走到"的原始证据。**
不接受"改前正常 / 改后正常"这种同义反复。取证方法（代码级，不用猜）：
- `fminunc.rs:796` `evaluate_value()` → `call_function(self.function, vec![arg])`（**1 个输出**）
- `fminunc.rs:815` `evaluate_with_gradient()` → `call_feval_async_with_outputs(callback, &[arg], 2)`（**2 个输出**），目标函数只给 1 个输出时在 `:824` 报
  `objective must return both objective value and gradient`（`:820` 另一条为 `objective must return [f, g] when SpecifyObjectiveGradient is true`）。
⇒ **判别探针**：目标函数只返回 `f`；若走 `evaluate_with_gradient`，必然报上述文案；若走 `evaluate_value`，则正常收敛。
故「只给 f 的目标函数 + 设了梯度选项 → 报梯度文案」就是"解析梯度路径被走到"的原始证据，且它是**逐格可核**的 stdout/stderr 原文。
- 加强格（若 TL 支持多输出目标函数）：目标函数返回 `[f, g]` 且 **g 故意写错**（如 `g=100*x`），解析梯度路径的迭代轨迹必然与有限差分不同 ⇒ 末位结果出现可测差异。**若实跑发现 TL 不支持该写法，按"未取证"如实登记，不得用弱证据顶替。**

**(闸 2) 「两个都不设」那一格改后若与改前不同 → 立即停手报 Leader。**
理由（Leader 原话要点）：那说明 55 个字段全 `[]` 的默认值改了求解器既有默认行为，属比 `GradObj` 更严重的连带面，**不许就地解释成"符合同默认值"糊过去**。

**(登记) `k2_scalar_colon.rs:184` 是弱断言，须在报告里注明。**
`assert!(err.contains("exceed"))` 正则意义上只查词根，旧串 `Index out of bounds` 之外的 `Index exceeds…` / `…must not exceed 1.` **都含 `exceed`** ⇒ 该断言对新旧两串均通过，**不具备区分力**，不能拿它当"文案已验证"的证据。报告里按此口径写，不美化。

**(工具就绪，未执行)** C 格驱动器已写好、仅做静态语法校验（`Parser::ParseFile` → `SYNTAX_OK parse_errors=0`），**一次都没跑**：
`.tmp\optimset\Probe-CCells.ps1`（6,274 B，ASCII-only，`$PSScriptRoot` 派生路径，`ProcessStartInfo` + `WaitForExit(ms)` 取真实 exit）。
7 个 case：`c1_gradobj` / `c2_sog` / `c3_none`（闸 2 那格）/ `c3b_noopts`（归因对照：不带任何 options）/ `c4_conflict`（不预设结论，只登记实跑）/ `c5a_wronggrad`（`g` 故意 100× 错）/ `c5b_wronggrad_plain`（有限差分基线）。
改前跑冻结副本 `tensorlab-verbatim-016b163e-20261208-065504.exe`，改后跑新 exe，同一脚本同一 case 文件 ⇒ 逐格可并列。

## 7. 交付物（拿到构建令后）
1. `optimset.rs` 改后三元组 + diff 行数（新增/删除各多少行），与 §4 的"零改动实证"并列记录，不混写；
2. 探针 + 验收 ①–⑤ + 反向 4 条实跑原文；
3. `cargo test -p runmat-runtime optimset` 三数；
4. 单列：`--only-fn optimget` 7P 与 9 条真值表；
5. 若走决策 C-2，另附 `fminunc` 路径的 `GradObj` 实跑对照。

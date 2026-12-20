# TL-K13-DIR-FUNC-BINDING — 目录级函数绑定错绑：S1 独立复现 + S2 机制定位

- 执行人：numeric-core-lead
- 本轮范围：**S1（建目录、跑现成 exe、贴原文）+ S2（只读源码定位机制）**。**未动任何代码、未构建、未改 `.m`、未删同名文件、未碰 L5/L7。**
- 全程未跑 `cargo`，因此不涉及测试口径；所有数值结论只来自真实 exe 的 stdout/stderr 字节。

---

## 1. 被测基座（全篇唯一 sha）

按 Leader 23:38:22 裁定，`target\debug\tensorlab.exe` 在 23:16:50 已被 app-ide 的 L8 修复重建为 `EFDE428C…`，**不是** V2 终版。本单选「与复跑同基座」，只用冻结副本：

| 项 | 值 |
|---|---|
| 被测物 | `target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe` |
| 字节 | 180,750,848 B |
| mtime | `2026-12-08 22:06:05.311` |
| sha256 | `C6BAF9809B468271FF43868B8CEC6C66D0B9D068C38F516868F33F310CCDDAAD` |

**全篇只出现 `C6BAF980…`**；`target\debug\tensorlab.exe`（`EFDE428C…` / 180,748,288 B / 23:16:50.284）在本单中**一次都没有被执行**，仅在第 2 节登记其存在以说明为何不用它。

跑动前进程检查：无 `cargo` / `rustc` / `tensorlab` 进程；本轮无构建窗口占用。

---

## 2. 运行口径（逐项写死，便于复算）

| 项 | 值 |
|---|---|
| 驱动器 | `.tmp\k13\harness.ps1`，2,333 B，sha256 `C7094A6173DA63C742FFE3BF66A3C3E2C38F55E314F7706DF308920A1F7003E6` |
| 调用形式 | `tensorlab.exe run "<绝对脚本路径>"` |
| 工作目录（进程 cwd） | 仓库根 `F:\软件开发\TensorLab`（**所有格相同**，故 cwd 不是变量） |
| 超时 | 环境变量 `TENSORLAB_RUN_TIMEOUT_MS=90000`（驱动器内显式设置）——**全部格都用 90000**，无格改用 `-TimeoutMs` |
| 是否出现 exit=124 | **0 次**（最大成功格 17,224 ms） |
| 捕获方式 | stdout/stderr 原始字节落盘 `.tmp\k13\out\*.stdout.bin` / `*.stderr.bin`，sha256 由落盘文件算 |
| 脚本字节 | 一律复制自 `docs\review\2026-12-08-solver-zeroarg\za03_sa_named_vec.m`，279 B，sha256 `39F690A1D820F0EACD09ADEE082FE654F4030D6BE7F619B7C7FCC05341CB911B`（源文件未被修改，mtime 仍 22:19:20） |
| 被调函数 | `fnA.m` 53 B，sha256 `BC16E347E719FDB7C79DDDEF4678714DDAF9C3A01D65A8DD3D9C5937045759B1`（源文件未改，mtime 仍 22:18:20） |

脚本正文（每个格逐字节相同）：

```matlab
fprintf('Z03_START\n');
try
  [x,fval] = simulannealbnd(@fnA,[0;0],[],[],[]);
  fprintf('Z03_X %.17g %.17g\n', x(1), x(2));
  fprintf('Z03_FVAL %.17g\n', fval);
catch err
  fprintf('Z03_ID %s\n', err.identifier);
  fprintf('Z03_MSG %s\n', err.message);
end
fprintf('Z03_END\n');
```

---

## 3. S1 第一步：先证伪自己 —— 结果：**复现成立**

Leader 要求「最小目录对若复现不出就写不可判」。实际做法：**先建最小失败目录跑一格，再建完整目录跑一格，两格都贴原文**（不是只挑一个贴）。

| 格 | 目录内 `.m` 文件（运行时） | exit | stdout | stdout sha256 | 关键 stdout 原文 |
|---|---|---|---|---|---|
| `min1` | 2 个：`fnA.m`, `za03_sa_named_vec.m` | 0 | 84 B | `7ED0B8F07583056565A6C028CF84E87210A1281AD7CFAFAC8D98DD0B8CDCE71A` | `Z03_ID RunMat:NotEnoughInputs` / `Z03_MSG Not enough input arguments.` |
| `full1` | 21 个：`fnA.m` + `za03_sa_named_vec.m` + 其余 19 个 `*.m`（与 runtime-lead 主目录同集合） | 0 | 94 B | `BC1CF85A9F726CD308D39738190B50E6ECB190B4F509009EF34E8468CF868BE7` | `Z03_X 0.96572971800932383 2.0285537128733129` / `Z03_FVAL 0.0019897667465720568` |

判据：**同一份 279 B 脚本字节、同一 exe、同一 cwd、同一超时**，仅「脚本所在目录的 `.m` 文件集合」不同 ⇒ 一格正常出解、一格 `NotEnoughInputs`。

且与 `TL-L5-SOLVER-ZEROARG-CALL-PATH` 的独立记录**逐字节对得上**（不是靠转述对齐，是 sha 相等）：

- 失败格 84 B / `7ED0B8F0…CE71A` = 该单 `TL_za03_*_2a1078ce_*.stdout.bin` 的 sha；
- 成功格 94 B / `BC1CF85A…68BE7` = 该单主目录 5/5 的 sha。

⇒ `docs\review\2026-12-08-solver-zeroarg\REPORT.md` 里那条「结果随入口脚本目录文件集合翻转」的核心观测，**在另一支 exe（`C6BAF980…`）上被独立复现**，不是单支 exe 的偶发。

---

## 4. 先排除两个「想当然」的解释（否则后面的表全会被误读）

### 4.1 不是「`@fnA` 句柄造错了」

探针 `probe2.m`（69 B stdout / sha `C3A7CA170B70A843FA8F3B3A3A2CD5378A87F8DF3876DD4C8F1C801CDA7BBD77`，在 4 个目录里**字节相同、输出逐字节相同**）：

| 目录 | `P2_DIRECT fnA([3 4])` | `P2_HANDLE h([3 4])` | `P2_FUNC2STR h` |
|---|---|---|---|
| `k3`（正确出解） | `8` | `8` | `fnA` |
| `min`（NotEnoughInputs） | `8` | `8` | `fnA` |
| `k4`（SizeMismatch） | `8` | `8` | `fnA` |
| `ord4z`（Matrix must be square） | `8` | `8` | `fnA` |

⇒ 在**所有**目录里，脚本内 `fnA` 直接调用、经句柄调用、`func2str` 都正确。**错绑不发生在句柄创建，也不发生在脚本内的句柄调用**，只发生在「把该句柄交给 m 文件求解器、由求解器内部调用」这一跳。

### 4.2 不是「解析到的 `simulannealbnd` 文件不同」

探针 `which_probe.m`（220 B stdout / sha `1F4632EB9945E7401ED9E375DE4337D85933C9C8CB7B757C4B8ED558C0697A72`，`min` 与 `full` **逐字节相同**）：

```
WP_SA \\?\F:\软件开发\TensorLab\toolbox\optim_batch\simulannealbnd.m
WP_GA \\?\F:\软件开发\TensorLab\toolbox\optim_batch\ga.m
WP_FNA 'fnA' not found.
WP_FMINUNC built-in (RunMat builtin: fminunc)
```

⇒ 两个目录里 `which('simulannealbnd')` 指向**同一个** toolbox 文件；被调求解器的文件身份不是变量（所以「换个 m 文件实现」不解释翻转）。

附带一条独立事实：`which('fnA')` 报 `'fnA' not found`，但 `fnA([3 4])` 在同一目录里返回 8 —— **`which` 与执行期绑定的解析路径不一致**（`which` 不覆盖入口脚本目录）。这条单独登记：它说明不能拿 `which` 的输出当作「执行期绑定正确」的证据。

---

## 5. 判别实验矩阵（13 格，全部 `C6BAF980…`）

`Pad` 定义：`function y = padNN(x)` / `y = x;` / `end`（体完全无关、不与任何既有函数重名）。
`tNN` 定义：`function y = tNN(x)` / `error('HIT_TNN');` / `end`（被调用必定炸出名字）。

| # | 目录名 | 运行时 `.m` 集合（按文件名序） | exit | stdout B | stdout sha256（前 8） | 症状 |
|---|---|---|---|---|---|---|
| 1 | `min1` | fnA, za03 | 0 | 84 | `7ED0B8F0` | `NotEnoughInputs` |
| 2 | `k1` | fnA, pad01, za03 | 0 | 84 | `7ED0B8F0` | `NotEnoughInputs` |
| 3 | `k2` | fnA, pad01, pad02, za03 | 0 | 84 | `7ED0B8F0` | `NotEnoughInputs` |
| 4 | `k3` | fnA, pad01, pad02, pad03, za03 | 0 | **94** | `BC1CF85A` | **正常出解**（x=0.96572971800932383, 2.0285537128733129） |
| 5 | `k4` | fnA, pad01…pad04, za03 | 0 | 181 | `A7B00497` | `RunMat:minus:SizeMismatch`（dimension 1: 2 vs 3） |
| 6 | `trace1` | fnA, t01…t04, za03 | 0 | 181 | `A7B00497` | `SizeMismatch`（**且无任何 `HIT_T0x` 出现**） |
| 7 | `trace2` | fnA, t01, za03 | 0 | 84 | `7ED0B8F0` | `NotEnoughInputs`（**同样无 `HIT_T01`**） |
| 8 | `ksa` | fnA, zam_sa, za03 | 0 | 84 | `7ED0B8F0` | `NotEnoughInputs` |
| 9 | `kw1` | fnA, zaw1, za03 | 0 | 84 | `7ED0B8F0` | `NotEnoughInputs` |
| 10 | `ord4z` | aa01, aa02, fnA, pad01, za03 | 0 | 76 | `FA8484CD` | `Matrix must be square for matrix power` / `2x1` |
| 11 | `idshift` | aa01, aa02, fnA, za03 | 0 | 181 | `A7B00497` | `SizeMismatch` |
| 12 | `idshift3` | aa01, fnA, za03 | 0 | 84 | `7ED0B8F0` | `NotEnoughInputs` |
| 13 | `full1` | 21 个（fnA, ml_za, za01…za17, zam_sa, zaw1, zaw2, za03…） | 0 | **94** | `BC1CF85A` | **正常出解** |

### 5.1 三条硬结论

1. **症状随文件集合在三种「错绑指纹」之间漂移**：`NotEnoughInputs`(84 B) / `SizeMismatch`(181 B) / `Matrix must be square`(76 B) / 正常(94 B)。四种字节长度互不相同，是**可机检**的判别量，不靠人读文本。
2. **不是我加的文件被调用**：`trace1`/`trace2` 里 `t01…t04` 一被调用就 `error('HIT_T0x')`，但两格的 stdout 里**一条 `HIT_` 都没有**。⇒ 被错绑调用的目标**不在入口脚本目录内**。
3. **不是「文件数量」而是「顺序/槽位」**：
   - 同为 4 个 `.m`：`k2`（fnA 在首位）→ `NotEnoughInputs`；`idshift`（两个 `aa*` 在 `fnA` 之前）→ `SizeMismatch`。**数量相同、结果不同**。
   - 同为 5 个 `.m`：`k3`（fnA 在首位）→ **正常**；`ord4z`（`aa01,aa02` 在 `fnA` 之前）→ `Matrix must be square`。**数量相同、结果不同**。
   ⇒ 判别量是「`fnA` 在该目录被合成进编译单元时**落在第几个函数槽**」，不是条目数，不是文件名是否与既有函数重名（pads 全不重名，照样翻转）。

### 5.2 对既有登记的两处修正（我自己的口径）

- 「主目录为何能成功」在本单里被降到「槽位恰好落在可用位置」——**不是**因为主目录有哪个「救场文件」；`k3`（5 个文件、无任何 za 系列）就能复现成功，说明成功不需要那些文件。
- 「同名覆盖」不是必要条件：`k1`…`k4`、`idshift*`、`ord4z` 全无同名文件参与，翻转照旧发生。

---

## 6. S2 机制：错绑点是「裸 FunctionId 跨单元解析」

### 6.1 代码链（逐条给文件:行）

1. 句柄值只存**裸 usize**：
   `third_party\runmat\runmat-value\src\value.rs:49-52`
   ```rust
   BoundFunctionHandle {
       name: String,
       function: usize,
   },
   ```
2. 句柄创建时嵌入的是**当前编译单元内**的 `FunctionId`：
   `third_party\runmat\runmat-vm\src\bytecode\instr.rs:202` → `CreateBoundFunctionHandle(FunctionId, String)`。
3. 调用身份不带任何源/单元限定：
   `third_party\runmat\runmat-types\src\identity\callable.rs:5-17` → `CallableIdentity::BoundFunction(FunctionId)`（`FunctionId` 是 `struct FunctionId(pub usize)`，无 unit/source 分量）。
4. 执行期直接用裸 id 去问「当前安装的语义函数 invoker」：
   `third_party\runmat\runmat-runtime\src\call\descriptor.rs:460-471`（`execute_resolved_callable`）与 `:530-541`（`try_execute_resolved_callable`）：
   ```rust
   CallableIdentity::BoundFunction(function) => {
       if let Some(result) = crate::user_functions::try_call_semantic_function(
           function.0, &args, requested_outputs,
       ).await { return result; }
       Err(function_unavailable_error(function.0, &metadata))
   }
   ```
5. invoker 是**单元局部**的，用「正在运行的那个 bytecode 单元」的 registry 解释 id：
   `third_party\runmat\runmat-vm\src\interpreter\runner.rs:639-651`
   ```rust
   let function_registry = Arc::new(bytecode.function_registry());
   let _semantic_function_guard =
       user_functions::install_local_semantic_function_invoker(std::rc::Rc::new(
           move |function: usize, args: &[Value], requested_outputs: usize| { ... }
   ```
   （invoker 槽位与安装/还原语义见 `runmat-runtime\src\user_functions.rs:71-84, 115-126`）
6. 编译器自己承认跨单元 id 不保证存在：
   `third_party\runmat\runmat-vm\src\compiler\core.rs:1528-1537`
   ```rust
   MirCallee::Static(CallableIdentity::BoundFunction(function)) => {
       // Session-resolved semantic calls can target functions compiled in prior
       // submissions; those do not exist in the current assembly layout and should
       // compile as regular semantic calls without nested-capture wiring.
   ```

### 6.2 触发条件（可写成一句话判定）

> 句柄在**单元 A**（入口脚本 + 该目录被合成进来的伴随函数）创建，携带 `FunctionId(n)`；该句柄被传进**单元 B**（`simulannealbnd.m` 自己编译出的单元）后在 B 的帧内被调用；`n` 被拿去索引 **B 的**函数表。当 `n` 落在 B 表范围内且 B 表第 `n` 槽不是原函数时，**静默调用错误函数**（`CallableFallbackPolicy::None`，没有名字兜底）；症状由「第 n 槽是什么」决定。

这正好解释第 5 节全部 13 格：

- `n` 的取值由「该目录贡献给单元 A 的函数、按文件序排下来 `fnA` 落到第几槽」决定 ⇒ 数量相同、顺序不同 → `n` 不同 → 症状不同（`k2` vs `idshift`、`k3` vs `ord4z`）；
- 我加的 pad / t 文件只**移动 `n`**、自己永远不是被调目标 ⇒ `trace1`/`trace2` 里 `HIT_` 一条都没有；
- `n` 命中能算出正确值的那一槽时表面「正常」⇒ `full1`/`k3` 的 94 B 正确解是**巧合命中**，不是真绑定对；
- 三种症状文本对应 B 表里三种「第 n 槽」的函数体（1 参调用 → `Not enough input arguments`；做 `x-1` 广播 → `SizeMismatch`；做矩阵幂 → `Matrix must be square`）。

### 6.3 归属口径（不自行改判，只报事实）

错绑点落在 `runmat-vm` / `runmat-runtime` / `runmat-value`（vendored `third_party\runmat`），代码链见 6.1，**不在** parser、不在调用点实参构造、不在 L5 求解器、也不在 L0 `tl-types` 载荷、L2 `tl-kernel`。按团队分层规则「跨层缺陷一律回退所属层角色修复」，**K13 的责任层建议由 Leader 重新裁定**（当前登记为 L0–L2；本单证据指向 vendored runmat 运行时）。我不在本单内跨层改任何一行代码。

---

## 7. 可判 / 不可判（缺什么写清楚）

| 问题 | 结论 | 依据 / 缺什么 |
|---|---|---|
| 目录翻转能否复现 | **可判：能** | 13 格，两种字节 sha 与既有记录逐字节一致 |
| 句柄是否造错 | **可判：否** | `probe2` 在 4 个目录里 `func2str`=`fnA`、`h([3 4])`=8 |
| 解析到的求解器文件是否不同 | **可判：否** | `which_probe` 在 2 个目录里逐字节相同 |
| 是否「文件数量」决定 | **可判：否** | 4 个 vs 4 个（`k2`/`idshift`）、5 个 vs 5 个（`k3`/`ord4z`）数量相同而结果不同 |
| 是否「同名覆盖」决定 | **可判：否** | 全矩阵无同名文件参与也能翻转 |
| 我加的文件是否被误调 | **可判：否** | `trace1`/`trace2` 零 `HIT_` |
| 错绑机制类别 | **可判：裸 FunctionId 跨单元解析** | 6.1 六条代码锚点 |
| **每个目录下 `n` 具体命中单元 B 的哪个函数名** | **不可判（本轮）** | 缺 binding dump：`tensorlab.exe` 无对应开关（`--help` 只有 clear/figures/help/mex/vars/version）；`err.stack` 为空（既有记录）；要落地必须做 instrumented build，属**新的构建窗口 + 动 vendored 源码**，本单未做 |
| `simulannealbnd.m` 单元 B 的完整函数表（槽位数与各槽身份） | **不可判（本轮）** | 同上；本轮只读源码，未插桩、未加日志 |
| 修好之后是否连带修复 M6 `SizeMismatch` 与 adversarial `batch_optimizers` | **不可判** | 本单未改代码、未跑任何测试；只能给方向性判断（同一 id 错绑家族），**不得**写成「已确认同源修复」 |

---

## 8. 边界与反作弊声明

1. **未改任何 `.m`**：`za03_sa_named_vec.m`（sha `39F690A1…`、mtime 22:19:20）与 `fnA.m`（sha `BC16E347…`、mtime 22:18:20）字节与时间戳均未变；实验用副本只在 `.tmp\k13\*` 新建目录里。
2. **未删任何同名文件**：未删除、未重命名任何 `simulannealbnd.m` / `ga.m` / `fnA.m`。
3. **未碰 L5/L7**：没改 `toolbox\optim_batch\*`、没改 `crates\tl-interpreter` / `crates\tl-*`。
4. **`toolbox\optim_batch` 拆分不得被引用为 K13 已解决**：本单未做拆分，也不为它提供任何支持性证据（`k3` 只要 5 个无关 `.m` 就能「正常」，说明成功是槽位巧合，与工具箱布局无关）。
5. **未调整目录内容凑结果**：所有 pad/t 文件在实验前写好并登记定义，症状是跑出来的，不是挑出来的；`k3` 的成功与 `k4` 的失败来自同一手法、同一 pad 家族，只差一个文件。
6. **未跑 `cargo`、未构建、未插桩**：所以本单不产出任何 `test result:`，也不声称任何源码被修。
7. **S3 未开工**：动代码前按 Leader 23:38:22 要求**另报一次窗口与方案**；若涉及 L0 载荷契约或 L2 注册契约，先出契约方案。

---

## 9. 给下一步（S3 前置）的事实清单

要在 S3 修，最小充分条件已具备下列**输入**，但还缺一项能力：

- 已有：机制类别（裸 `FunctionId` 跨单元解析）、代码锚点（6.1 的 6 处）、可机检判别量（stdout 字节数/sha 四态）、13 格可复跑矩阵与驱动器。
- 缺：**「n 命中谁」的可观测性**。建议 S3 的第一个动作不是改逻辑，而是加一个**只读 dump**（编译期打印「单元名 → 函数表槽位 → 函数名」，或把 `BoundFunctionHandle` 的 `function` 在跨单元调用时打出名字），用 13 格矩阵标定 `n → 目标函数` 映射，再决定修「句柄带单元/源限定」还是「调用点回落到名字解析」。否则改完只能靠症状消失来「证明」，属于弱证据。

---

## 10. 产物清单

| 类型 | 路径 |
|---|---|
| 本报告 | `docs\review\2026-12-08-k13-dir-func-binding\REPORT.md` |
| 驱动器 | `.tmp\k13\harness.ps1`（2,333 B / sha `C7094A61…F7003E6`） |
| stdout/stderr 原始字节 | `.tmp\k13\out\*.stdout.bin` / `*.stderr.bin`（46 个文件，命名 `<tag>_<case>.*`） |
| 实验目录 | `.tmp\k13\{min,full,k1,k2,k3,k4,ksa,kw1,trace1,trace2,ord4z,idshift,idshift3}` |
| 探针脚本 | 各目录内 `which_probe.m`（sha `C10448C8…7E2DD286`）、`probe2.m`（sha `6CEE6449…4F71FCCA`） |

---

## 11. 追记（2026-12-08 23:54 之后：责任层重裁、文档落账、S3 排队）

### 11.1 责任层：由「L0–L2」重裁为 **L2（RunMat 嵌入面）**，归本组

Leader 23:54:39 裁定，依据与本报告 §6.3 一致：错绑点在 vendored `third_party\runmat` 的 vm/runtime/value；parser 与调用点实参构造已由 S1/S2 排他；L0 `tl-types` 未被触碰（`FunctionId` 是 runmat 自己的 id，不是 L0 载荷契约）。**本报告不因此改任何结论**，只改归属描述。

附加两条（**不是可选**）：
1. `runmat-vm` 是 L3–L5 全部代码的执行底座 ⇒ **任何绑定语义变更必须由 runtime-lead 做非当事人复核**，且必须跑**全量**脚本，不得只看 `ga`/`simulannealbnd` 两格。本单只做 dump（加尺子），不在此列；将来若修法，照此办。
2. 「有/无违规边」与「有无责任」**必须分开写**，见 11.2。

### 11.2 `xtask layers` 是否覆盖 `third_party\runmat`：**不覆盖**（静态代码证据，未跑 cargo）

- `tools\xtask\src\main.rs:70-77`：`find_workspace_manifests` 只 walk `root/crates` 与 `root/apps` 两个目录（`for dir in ["crates", "apps"]`），**从不进入 `third_party`**。
- 同文件 `:110-128`：只读 `dependencies` / `dev-dependencies` 的**直接键**；凡是未在 `discovered` 里的依赖一律当**外部依赖**处理——除 L0 走白名单校验外直接 `continue`。

⇒ 结论两条，必须分开写：
1. **改动 `third_party\runmat\*` 不产生违规边**（该树在分层图之外，门禁根本不看它）；
2. **但「没有违规边」不等于「没有越层」**——绑定语义一改，L3–L5 全部脚本的执行行为跟着变，而门禁对这条边**完全不可见**。责任仍在，只是没有一道自动闸门替我们看。

（本节为**静态读码**结论；权威复核仍需在构建窗口内实跑 `cargo run -p xtask -- layers` 并附原文——但**不得**在 runtime 构建期间跑，避免同 target 并发。）

### 11.3 文档落账（已执行）

| 文件 | 动作 |
|---|---|
| `docs\gaps.md` K13 行 | 追加 **2026-12-08 机制定位**段：裸 `FunctionId` 跨单元解析（6 处代码锚点）、判别量=槽位而非定义数、四态字节/sha 最小复现格、两条边界（槽位巧合 / `n→函数名` 不可判）、责任层重裁、静默错调严重度 |
| `docs\kernel-notes.md` | 新增 **坑 49**（`which` 不覆盖入口脚本目录，两方向都不能当绑定证据，A/B 探针 sha 已记）；新增 **坑 50**（`.ps1` 里 CJK 注释在 PS 5.1 下**吞掉下一条语句**，A/B：`text_len=0` vs `text_len=194`，静默全 0）|

坑 50 是本轮**实际踩到**的：dump 解析器首版因一行中文注释静默输出 0 行，改成纯 ASCII 后自测 4/1/0 全通过。已把「脚本必须打印关键中间量自证」写进处置条款。

### 11.4 S3 状态：**方案已出，未施工、未构建**

- 方案：`docs\review\2026-12-08-k13-dir-func-binding\S3-dump-plan.md`（两个 dump 点，同文件两处纯插入，关在 `K13_DUMP` env 后，可同 exe on/off 对照）。
- 排队：等 runtime-lead 的 `session\run.rs` 改动 + 构建结束；**起前另报**，不并跑。
- 不需要构建就已就绪的配套件：13 格标定驱动器 `run_calibration.ps1`、dump 解析器 `parse_dump.ps1`（UTF-8 直读）、解析器自测 `selftest\`（已在手造样例上通过：4 行 TABLE / 1 行 CALL / 0 行空文件）。
- 边界不变：**K13 仍是 BLOCKED（缺陷未修）**；`toolbox\optim_batch` 拆分属缓解，不得据此改写 K13 状态（本报告 §5.1/§8 已给反证：只含 5 个无关 `.m` 的目录同样能「正常」，成功是槽位巧合）。

---

## 12. 修法路线图（只做代码取证与代价评估，**一条都未施工**）

> §6 已定位机制，§12 回答「要动哪里、动多大、哪一步必须先报批」。所有结论仍是**读码结论**，S3 的 dump 数据到齐前，**下判据而不下实施决定**。

### 12.1 命门全景：名字在链条上被丢在哪一步（四处锚点）

| 环节 | 代码事实 | 后果 |
|---|---|---|
| ① 句柄值**带着名字** | `Value::BoundFunctionHandle { name, function }`（`runmat-value\src\value.rs:49-52`） | 名字在调用方手里是**有**的 |
| ② 转成 `CallableRequest` 时**只留 id** | `CallableRequest::semantic(function, args, outs)` 里写死 `identity: CallableIdentity::BoundFunction(FunctionId(function))`、`fallback_policy: CallableFallbackPolicy::None`（`runmat-runtime\src\user_functions.rs:47-54`） | 名字在这一步**被丢弃**；且策略是**硬编码的 None** |
| ③ 名字只用于**报错文案** | `runmat-runtime\src\lib.rs:1589-1604`：`Value::BoundFunctionHandle { name, function }` 分支把 `name` 仅塞进 `format!("semantic function handle '{name}' ({function}) is unavailable")`，解析只用 `function` | 名字**有而不用**——与「无名字兜底」互为证据 |
| ④ 身份类型**根本没有名字**，且策略层面**拒绝**给 `BoundFunction` 兜底 | `CallableIdentity::display_name()` 对 `BoundFunction(_)`/`AnonymousFunction(_)` 返回 `None`（`runmat-types\src\identity\callable.rs:22`）；`allows_semantic_name_resolution_for()` / `allows_vm_name_fallback_for()` 的 `_ => false` 把 `BoundFunction` **一律排除**（`:64-93`） | 即使把 policy 换成 `RuntimeNameResolution`，`BoundFunction` **也拿不到名字兜底** |

④ 是**结构性**的一条：想「按名字兜底」，光换 policy 不够，必须让身份带名字或改成按名身份——这就决定了下面四条路线的分界。

### 12.2 四条候选路线（代价 / 是否触载荷 / 是否 MIR 可见 / 报批点）

| 路线 | 改什么 | 触 serde/载荷？ | MIR 可见？ | 代价 | 主要风险 |
|---|---|---|---|---|---|
| **A. `FunctionId` 自带单元限定**（如 `{unit, slot}` 或新增 `UnitFunctionId`） | `runmat-types\src\identity\local.rs:3-19` 的 `local_id!` 新类型 + 全链路（MIR/JIT/native-executor/compiler/registry 布局） | **是**（`local_id!` 一律 `Serialize/Deserialize`） | **是**（`instr.rs:202` 的 `CreateBoundFunctionHandle(FunctionId, String)`、`MirCallee::Static(CallableIdentity)` 全带 id） | 最大，跨 6+ crate | 冻结契约/快照兼容；且要重建「同一函数在不同单元里的 id 一致性」假设 |
| **B. 调用期「名字兜底 + 名字一致性校验」** | `CallableRequest` 加一个可选 `expected_name` 字段（**该结构只有 `Debug, Clone`，无 serde**：`user_functions.rs:38-44`）+ `semantic()` 不再硬编码 `None` + invoker 四行判定 | **否**（`CallableRequest` 不序列化） | **否** | 最小（3 处、无跨 crate 结构变更） | 属于「事后纠错」，判定靠字符串 ⇒ 同名/私有作用域/限定名场景可能**假阳**；必须配非当事人复核 + 全量脚本 |
| **C. 编译期把跨单元引用改按名身份**（`DynamicName`/`FunctionHandle(name)` 而非裸 `BoundFunction(id)`） | `runmat-core\src\session\compile.rs:1563,1609` 等落 id 的决策点 | 否 | **是**（callee 身份变了） | 中 | 编译器必须**准确判断**「目标是否本提交内」——判错就把静态调用降成动态解析（性能 + 语义都变） |
| **D. 句柄带「创建单元」标签，invoker 用创建单元的 registry 解析** | `Value::BoundFunctionHandle` 加 `unit` 字段（`runmat-value\src\value.rs:49-52`）+ `runner.rs:643-670` 的 invoker + `descriptor`/`feval` 两处构造 | **是**（`Value` 参与快照序列化） | 否 | 中偏大 | 值域序列化兼容；需确认快照/跨进程边界 |

### 12.3 我的建议（提供给 Leader 裁决，不是施工决定）

1. **止血优先、根因随后**：
   - 第一步做 **B 的「不许静默」那一半**——当 `function_registry.get(id)` 命中、但命中函数的 `display_name` 与句柄携带的名字**不一致**时，**不静默调用**：要么回落到名字解析，要么给出可定位错误。这直接消灭「静默调用错误函数」这一最恶劣形态（§8 已论证其严重度高于报错），且不动 `Value`/`FunctionId`/MIR，改动面最小。
   - 第二步再做 **D**（句柄带创建单元）作为根治，因为 id 的语义本来就是「创建单元内的槽位」，A 是把这个问题放大到全链路，C 会让编译器承担一个它当前无法可靠判断的决策。
2. **两条硬约束（照 Leader 条件一，不得由我独自定）**：
   - 任何绑定语义改动，必须由 **runtime-lead 做非当事人复核**，并跑**全量**脚本（不许只看 `ga`/`simulannealbnd` 两格——§5.1 已证明单看两格毫无判别力）；
   - 若最终落到 A 或 D（触 serde / 值域或 MIR 可见变更），**先报 Leader**；触及 §5 冻结契约（IPC payload v0.1 / L0 载荷契约 / 图窗 schema）或快照格式，**升版本 + CHANGELOG** 之后再谈。
3. **判据不许先于数据**：B/D 的具体判定式（名字相等？大小写敏感？限定名怎么比？）**必须等 S3 dump 给出「实际命中是谁」之后再定**，否则就是拿一个未验证的假设去写修复——那正是 §8 反复禁止的「调整口径凑结果」。

### 12.4 明确未验收（本节不许被引用成已修）

- 四条路线**一行代码都没改**，`runner.rs` 仍为改前 `92,170 B / 2,258 LF / 22C529FB…`（已备份 `.tmp\k13\s3\runner.rs.before`，`BYTE_EQUAL=True`）。
- **K13 仍是 BLOCKED**；本节的任何表述都不得被复写成「K13 已定位到修法即算解决」。

---

## 13. 口径修正：判别式不是「`.m` 个数」，而是「合并单元里**函数**的集合/序位」

### 13.1 重新统计（纯文件系统，无构建；产物 `.tmp\k13\s3\predicted_fns.tsv`）

规则：目录内 `*.m` 按文件名排序，只保留含 `^\s*function\b` 的文件，记每文件首个函数名。

| 格 | 带声明文件数 | `fnA` 序号 | 声明序列 | 实测症状 |
|---|---|---|---|---|
| min | 1 | 0 | fnA | NEI (84 B) |
| k1 / ksa / kw1 / trace2 | 2 | 0 | fnA,+1 | NEI |
| idshift3 | 2 | **1** | aa01,fnA | NEI |
| k2 | 3 | 0 | fnA,pad01,pad02 | NEI |
| idshift | 3 | **2** | aa01,aa02,fnA | SM (181 B) |
| k3 / full | 4 | 0 | fnA,pad01-03 ／ fnA,zam_sa,zaw1,ztry | **OK (94 B)** |
| ord4z | 4 | **2** | aa01,aa02,fnA,pad01 | MP (76 B) |
| k4 / trace1 | 5 | 0 | fnA,pad01-04 ／ fnA,t01-04 | SM |

### 13.2 两条结论（一条推翻、一条加强）

1. **推翻**「只看句柄 id 就够」：`min/k1/k2/k3/k4` 的 `fnA` 序号**全是 0**，若 id 就是序号则 id 全同，但症状是 NEI/NEI/NEI/**OK**/**SM** ⇒ 同一 id 三种结果，**id 单独不足以判别**，必须靠 D1 单元表交叉（S3 的 D1 就是为此）。
2. **加强并改写**「文件数污染」这个说法：`full` 目录现有 **23 个 `.m`**，但**只有 4 个含 `function` 声明**；它与 `k3`（4 个函数、`fnA` 序号 0）**都正确**，而 `min`（4 个 `.m`、仅 1 个函数）失败。⇒ §5.1 那条「文件**数**不是判别式」应精确化为：**被合并进同一编译单元的是含 `function`/`classdef` 声明的文件**（与 `runmat-config\src\project\source_index.rs` / `runmat-core\src\session\compile.rs:658-736` 的 `compose_loose_project_async` 口径一致），判别式落在**函数集合与序位**上，而不是目录里 `.m` 的个数。
3. 附带一条可核事实：`full` 从 21 个 `.m` 增到 23 个（新增 `probe2.m`/`which_probe.m` 等**脚本**）后，本次 plain 复跑 stdout 仍逐字节等于基线 —— 因为脚本不带 `function` 声明、不进合并单元。这既解释了「为什么加文件没改变结果」，也证明**不能用 `.m` 计数做任何判据**。

### 13.3 与 §5 的关系（不改判据，只收紧前提）

§5 的判据（`local=true 且 callee≠fnA` ⇒ 命中错槽；`local=false` ⇒ 改判跨单元链；`callee=fnA` 仍失败 ⇒ 推翻 §6.2）**保持不变**；本节只是把「槽位」的口径从「`.m` 文件序」收紧到「**函数声明序**」，并要求 dump 到手后先核对这一层的排序口径是否与实测一致（`S3-dump-plan.md` §12.3 的四问）。

---

## 14. 顺序反转实验：**固定函数集合只改文件名序 ⇒ 症状翻转**（新证据，2026-12-09 01:1x）

前几节只能证明「布局相关」，本节把它压成**单变量因果**：三个目录**函数内容逐字节相同**（`fnA` 53 B `BC16E347…`、`pad01` 33 B `C3EFB592…`、`pad02` 33 B `66494AD5…`、入口脚本 279 B `39F690A1…`），**只有文件名不同**，从而改变文件名序（= 声明的合并序）。被测物仍是冻结副本 `C6BAF980…`，`TENSORLAB_RUN_TIMEOUT_MS=90000`，cwd=仓库根，**零构建**。两轮独立运行结果一致。

| 格 | 文件名序（声明序） | `fnA` 槽位 | 函数数 | exit | outB | stdout sha256 | 症状 |
|---|---|---|---|---|---|---|---|
| `ctl0` | `fnA` → `pad01` → `pad02` | **0** | 3 | 0 | **84** | `7ED0B8F07583056565A6C028CF84E87210A1281AD7CFAFAC8D98DD0B8CDCE71A` | NEI |
| `rev2` | `a_pad01` → `b_pad02` → `c_fnA` | **2** | 3 | 0 | **181** | `A7B004979D3EC0FC6FA7942A1B786B25724F73B69F00E041003AA811D05216B2` | **SM** |
| `rev1` | `a_pad01` → `b_fnA` | **1** | 2 | 0 | **84** | `7ED0B8F0…CE71A`（同上） | NEI |

### 14.1 三条结论

1. **槽位是因果变量，不是伴随现象**：`ctl0` 与 `rev2` 的**函数集合、函数体、个数（3）完全相同**，唯一改动是「把 `fnA` 的声明挤到第 3 个」，症状就从 `NotEnoughInputs`(84 B) 变成 `minus:SizeMismatch`(181 B)。⇒ 之前 §13 的「单靠 id 不足」**不等于「id 无关」**：id（槽位）确实决定命中谁，但命中后是报错还是出错值还取决于**被索引单元的 B 表内容**，两者相乘才是判别式。
2. **产物 sha 落回既有四态**：`ctl0`/`rev1` 的 stdout 与 `min`/`k2` **逐字节相同**，`rev2` 与 `k4`/`idshift`/`trace1` **逐字节相同** ⇒ 错绑目标属于**同一族**（同样那几个错误函数），不是随机噪声，也不是新路径。
3. **文件名 ≠ 函数名**：`rev2` 里 `fnA` 声明在 `c_fnA.m` 中，仍被正常解析到并调用（只是绑错槽）⇒ 合并单元**按声明的函数名登记**，而不是按文件名登记。这一条直接支持 §6 的 `ProjectSourceFile::function_qualified_name` 口径，也解释了为什么改文件名能改变序位却不会「找不到函数」。

### 14.2 对修法的影响（不改变 §12 的路线排序，但收紧判据）

- S3 的 D1 必须**同时**打印「单元号 + 槽号 + 函数名」才能验证第 1 条：若 dump 显示 `id=2` 在 `rev2` 的执行单元里命中 `pad0x`，而 `id=0` 在 `ctl0` 里命中另一个函数，则机制完全闭环。
- 任何修法都必须**同时**解释「84 B 与 181 B 的 sha 为何稳定复现」——只把句柄改成按名解析（路线 B）若在某格仍落到同一族错误函数，就说明 id 之外还有别的耦合，**不许就此宣布修好**。

### 14.3 证据文件

- 目录：`.tmp\k13\revroot\{ctl0,rev1,rev2}\`（新建，**未改动任何既有 13 格目录**）
- 原始字节：`.tmp\k13\s3\out_rev\{ctl0,rev2,rev1}.{stdout,stderr}.bin`
- 汇总：`.tmp\k13\s3\calibration_rev.tsv`（两轮一致）

> 顺便修正一处工具缺陷：`run_calibration.ps1` 原先对「不在四态基线表里的格子」也打印 `GATE=True`（因为没有任何格子参与比较），容易误读成「整批通过」。已加 `cells_compared` 计数，本次输出为 `GATE all_stdout_sha_match_baseline=True cells_compared=0` ⇒ **本格实验不适用该闸门**，判据是上表的字节数与 sha 本身。

---

## 15. S3 收口：机制定稿、G1/G4 实测、路线定稿（2026-12-09 03:0x–03:5x）

> 本节是 §1–§14 的收口段。所有子证据都在同目录的独立文档里，本节只给结论与指针；**任何数字都以子文档中的运行四元组为准**，本节不另造数字。

### 15.1 构建与 dump（S3 阶段唯一的构建）

| 项 | 值 |
|---|---|
| 构建轮次 | 启动 4：`02:36:46` → `Finished dev profile [unoptimized + debuginfo] target(s) in 10m 25s` |
| 产物 | `180,784,640 B` / `mtime 2026-12-09 02:47:06.349` / `D0286B78EB3FF1E33A277DF22AFA59CD870A30748ED1705F6A84DAB15C27A91B` |
| `EXIT=` | **未被捕获**（`Start-Process -Wait` 在 cargo 退出后挂起，启动器 pid 14000 于 02:56 手动结束）⇒ 只能记「构建跑完」，**不是**「构建成功」的证据；成功证据是 `Finished` 行 + 产物可执行 |
| 该 exe 的性质 | **带 K13 dump 补丁的诊断产物**。按 §15.6 的台账规则：**不得**作基线、不得作验收产物、不得进 exe 台账，只能写「机制取证」 |
| 前置启动失败 | 启动 1（分离式 WMI 进程不继承交互式 PATH，`Get-Command cargo` 空）、启动 2（PS 5.1 把原生 stderr 经 `*>&1` 包成 ErrorRecord + `$ErrorActionPreference='Stop'` 中途终止）、启动 3（`EXIT=101`，`error[E0609]: no field '0' on type Option<SourceId>` @ `runner.rs:650/681`，根因是我自己的补丁）—— 详见 `S3-execution-log.md` §3/§6 |

### 15.2 dump 标定与对账（13 格 + full 全量槽位表）

- **dump 标定**：13 格全部 `exit=0`、`13/13 shaMatch=YES`、`GATE all_stdout_sha_match_baseline=True cells_compared=13` ⇒ **dump 只走 stderr**，stdout 未受影响（对照运行 stdout 与基线逐字节相同）。
- **on/off 对照**（`min`/`k4`/`ord4z`，不带 `K13_DUMP`）：`dumpTable=0 dumpCall=0`、`shaMatch=YES`。
- **全量槽位表**：`slot_table_dump.tsv`（157 行），去重后每格 `distinctCall` 恰好 1 ⇒ 每格只发生一次跨单元句柄调用，可逐格对账。
- **对账结论**（`compare_dump.tsv`）：13/13 `callLocal=true`；`idEqOrd=NO` 13/13 ⇒ **「按声明文件顺序编号」口径作废**，`predicted_fns.tsv` 不再作为权威数据。

### 15.3 机制定稿（本轮由插桩直接证明，不是推断）

1. **槽位号是「每次编译的局部编号」**：同一进程内 `unit=0` 出现 `slot=0 func=solverX` / `slot=0 func=solverY` / `slot=0 func=solverZ` 三种排列，而 `slot=2 func=fnA` 不变（`k13-g1-samename.md` §3 字面行）⇒ 任何「编号配平」式修复不可行。
2. **`local` 不是恒真**：toolbox 13 格恒 `true`；「句柄跨单元 + 目标 id 超出执行单元槽位范围」时为 `false`（反例 `CALL unit=0 id=3 local=false callee=-`，`k13-g1-samename.md` §10 更正 1）。
3. **`SourceId` 不能当单元标签**：`unit=0`（toolbox 单元）8 个函数全 `src=0`，A 单元 `fnA` `src=2`、B 单元 `fnA` `src=0`、匿名闭包 `src=1` ⇒ 会退化（§10 更正 3）。
4. **「只把 `CallableFallbackPolicy` 设成 `None` 就能拦住」是错的**：13 格场景 `local=true` 且名称判据全通过，根本走不到策略分支 ⇒ 判据维度不够，必须靠单元身份。
5. **匿名闭包也在单元函数表里**：`TABLE unit=1 slot=4 func=anonymous#2 src=1` ⇒ `Closure.bound_function` 一旦升级为 `(unit, slot)`，旁路自动被覆盖（`k13-fix-design-b-d.md` §5.1）。

### 15.4 G1 / G2 / G4 实测（全部用冻结基线 exe 或诊断 exe，provenance 逐项标注）

| 用例 | 内容 | 修前结果 | 证据文件 |
|---|---|---|---|
| G1（跨目录同名不同体） | 句柄在 A 建、B 调，两边各一 `fnA`（`x+100` / `x+200`） | `G1_DIRECT 203`、`G1_FEVAL 203`、`G1_CELLFUN 203`；对照 `CTL_Y 103`；`EXIT=0` 无诊断 | `k13-g1-samename.md` §2/§3 |
| G1b（同目录同名不同体） | 同单元两份都声明 `fnA` | `503`（后声明者获胜）、`EXIT=0` 无诊断 | 同上 §13.0 |
| G2（零假阳基线） | `local=false` 名称兜底 + 匿名闭包跨单元 `feval` | `G2A_OK 103`、`G2B_OK 1003`（**合法、必须不被拒**） | 同上 §11 |
| G4（旁路枚举 + 行为） | 降维点 C1–C4、id 直调 D1–D5、载荷 P1–P4 | `feval`/`cellfun` 两条旁路稳定复现同名错绑 | `k13-g4-closure-bypass.md` |

- 基线 exe（行为证据）：`C6BAF9809B468271FF43868B8CEC6C66D0B9D068C38F516868F33F310CCDDAAD`（`180,750,848 B`，mtime `2026-12-08 22:06:05.311`）。
- 机制取证 exe：`D0286B78…3C27A91B`（**仅机制**）。
- **并发/独立性**：两个 exe 对同一用例的 stdout 逐字节相同（G1 `58 B / 1B5DC2F3…FF66`、G2 `39 B / 459FF635…A706`）⇒ 诊断补丁未改变行为，差异只在 stderr。

### 15.5 路线定稿：B 不采纳，D 为唯一路线

- 依据：`k13-g1-samename.md` §13 的 **B 适用域组合表（8 格）**。唯一同时满足「拦错绑 + 零假阳」的是 **#3（`local=true` + name 不一致 + 非合成名）**；G1 三个变体全部落在 **#1 格（B 永不触发）**；且 #4/#5/#6 依赖推定、`anonymous#<name>` 跨单元不唯一 ⇒ 用名称判据无法两全。
- 定稿：`k13-route-decision.md`（B 不采纳 + 四条理由 + 对 4 张后续单的影响）。`fix-route-compare.md` 的 **C1–C6 原样未动**。
- D 设计定稿：`k13-fix-design-b-d.md` §12（前置六条）+ §6.1（「重绑失败」报错形态写死：`RunMat:FunctionHandleUnitMismatch` / **Error** / fail-closed / **禁止静默返回空或零**）+ §6.2（G4 单改为 D 后逐点复验）+ §6.3（G5 待定）。

### 15.6 exe 台账（本轮新增两条，按性质分开记）

| sha256 前缀 | 字节数 | 性质 | 可作基准/验收？ |
|---|---|---|---|
| `C6BAF980…` | 180,750,848 | V2 final 冻结副本（行为证据） | **可** |
| `C5CCBC18…` | 180,763,136 | 「失败路径修复」产物（本轮构建前状态） | 历史点，可追溯 |
| `D0286B78…` | 180,784,640 | **带 dump 补丁的诊断构建** | **不可**（仅机制取证） |
| `B3569631…` | 180,759,040 | runtime 的 FORMAT 验收基座（非本单产物） | 不属本单 |

### 15.7 回退与树内状态（四项硬证据）

| 项 | 值 |
|---|---|
| `runner.rs` | `92,170 B` / `2,258 LF` / `0 CR` / `22C529FBBDF8B614EAE429E97196881DB5C4BE32035406890EAB07F213119C6A`（与 `runner.rs.before` 逐字节相同） |
| `K13_DUMP\|K13DUMP` 命中 | `third_party\runmat` 递归 grep = **0** |
| `k13_` 命中 | **0** |
| cargo/rustc 进程 | **0**（`CARGO_RUSTC_COUNT=0` @ 02:57:58.014） |

证据文件：`.tmp\k13\s3\revert_cert.txt`（2,795 B / 38 LF / 38 CR / `4F191E6EB3E989AF577C5F50A3FD4470462065300C4F5A46B2F6495C230ABF2B`），含回退命令原文与 `RUNNER_MTIME_AFTER_REVERT=2026-12-07 20:18:16.560`。
**未执行「回退重建」**（Leader 02:42 裁决取消：同一份源码不构建两次，干净基准归 runtime）。

### 15.8 缺口登记（fail-closed 引用，全文见 `k13-g1-samename.md` §14）

| # | 缺口 | B 能否覆盖 | 状态 |
|---|---|---|---|
| U1 | 跨目录同名不同体静默错绑（`203`） | 不能（#1 格） | 未修 |
| U2 | `feval`/`cellfun` 路径的同一错绑 | 不能 | 未修 |
| U3 | 同目录同名不同体（`503`，后声明者获胜） | 不能 | 未修 |
| U4 | **84 B 异名撞位组**（`min`/`ksa` 等，`callee=intlinprog`） | **能**（#3 格）——但 B 已不采纳 | **未修**（不得以「B 本可拦」为由不登记） |
| U5 | 伪名污染 `anonymous#<name>` 跨单元不唯一 | 不能 | 未修 |
| U6 | G5 同单元重名不报错 | 不能 | **缺陷 · 根因已分层 · 已立单 `TL-L2-FILENAME-FUNC-VISIBILITY`**（真值 `103` vs TL `503`，见 §15.9 / §15.9.1） |

### 15.9 G5 真值（**已取得**；本小节已按 §16 更正，原「未取得」表述作废）

- **更正记录**：本节初版写「MATLAB 真值本轮未取得（入口用错 `bin\matlab.exe` 提权 stub）」。按 Leader 指出的正确入口 `bin\win64\MATLAB.exe` **重试一次成功**，故「未取得」作废，改记如下。
- **真值（MATLAB R2026a，`win64` 入口，cwd = `.tmp\k13\g5\`，目录内 `fnA.m`(`x+100`) 与 `zb_dup.m`(声明名也是 `fnA`，`x+500`)）**：

| 项 | 值 |
|---|---|
| `pwd` | `F:\软件开发\TensorLab\.tmp\k13\g5` |
| `which('fnA')` | `…\g5\fnA.m` |
| `fnA(3)` | **`103`** |
| raw | stdout `248 B` / `sha256=149313D519EF765F1921AFDB91837F15B30A23BC47C3024753E48ADA6D2A4F12`；stderr `0 B` |

- **判定**：MATLAB 按**文件名**命中 `fnA.m`（`103`）；TL 同布局实跑 `503`（取 `zb_dup.m` 的体）⇒ **方向相反 ⇒ G5 = 缺陷**（U6 由「待定」改为「缺陷（已取真值）」）。
- 完整记录与乱码说明见 `k13-g1-samename.md` §16。

#### 15.9.1 根因分层实验 a / b（MATLAB 与 TL **两侧都跑**，落盘时刻实测 a `03:36:53.747` / b `03:37:02.143`）

Leader 03:34 要求把 G5 根因切成 (i) 单元内同名后者胜 / (ii) TL 未实现「文件名 = 函数名」可见性规则。两实验各独立目录：

| 实验 | 布局 | MATLAB R2026a（`bin\win64\MATLAB.exe -batch`） | TensorLab | 结论 |
|---|---|---|---|---|
| **a** | `g5a\`：只有 `fnA.m`（`x+100`） | `which('fnA')`=`…\g5a\fnA.m`；`fnA(3)`=**`103`**；`WARN0`/`WARN1` 空 | `RA_VALUE 103`（`EXITCODE=0`） | 两侧一致 ⇒ **单文件无缺陷** |
| **b** | `g5b\`：只有 `zb_dup.m`（主函数 `fnB`，文件内 local `fnA`=`x+500`） | `which('fnA')`=**空**；`fnA(3)`→`MATLAB:UndefinedFunction`「未定义与 'double' 类型的输入参数相对应的函数 'fnA'」；`zb_dup(3)`=**`503`**；`WARN0`/`WARN1`/`WARN2` **全空** | `RB_VALUE 503`（`EXITCODE=0`） | **TL 调到了只作为 local 存在的 `fnA` ⇒ (ii) 成立** |

- **warning 事实**：「`Function name does not match file name` 一类告警在 R2026a `-batch` 该布局下**未出现**」——本条**不作为规则证据**使用（也**不得**被写成证据），仅登记为「靠 warning 检测病态布局不可行」的结论，已入 `kernel-notes.md` **坑 62**。规则证据仍用三件：`which('fnA')` 空 + `UndefinedFunction` + `zb_dup(3)=503`。
- **分层判定**：(ii) 是**必要条件**（若实现可见性规则，`zb_dup.m` 的 local `fnA` 不进可见函数表 ⇒ 原格只剩 `fnA.m` ⇒ 应返回 `103`，缺陷消失）；(i) 只在原格叠加（可见表内两条同名声明 + `names.entry().or_insert()` 同名取最小 id + 单元内 `slot=2 func=fnA` 合并 ⇒ `503` 胜出）。
- **处置口径**：G5 挂 **`TL-L2-FILENAME-FUNC-VISIBILITY`**（与 `TL-K13-D-UNIT-ID` **解耦**），**不进 D 的验收范围**。修 (ii) 有**破坏性风险**（现有「跨文件调 local function」的 `.m` 会从能跑变报错）⇒ 该单前置要求**先普查再改**，依赖面大必须先报 Leader。
- **回归判据（不许推断收尾）**：修 (ii) 后回跑 G5 原格——返 `103` ⇒ (i) 自动消解；仍 `503` ⇒ (i) 独立存在，另开单。**必须实测**。
- raw：`g5a\mla_stdout.txt` 151 B / `A31D5C650C231C47C839014272192ADA7BEA4A97BED0BA806023CCBE8BAEC37F`；`g5b\mlb_stdout.txt` 288 B / `4E9A178A2CC774E6EABFC4E3E8694B9B9BA866F93A823ED8A42DEA2DA7A63B11`；两侧 stderr 均 0 B（`E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855`）；退出码用 `Start-Process -PassThru` 的 `.ExitCode` 采得，均为 `0`。

### 15.10 分层声明（两句，分开写）

1. **「无违规边」**：`cargo run -p xtask -- layers` 只遍历 `crates` 与 `apps`（`tools\xtask\src\main.rs:44-77`），本单**未改动任何 `crates`/`apps` 文件** ⇒ 违规边 = 0（成立）。
2. **「无越层」**：`third_party\runmat` **不在** xtask 的依赖图内 ⇒ 上述绿灯**不能**作为「没有越层改动」的证据。本轮所有 `third_party\runmat` 改动（dump 补丁）已**全部回退**（§15.7），因此当前树内**既无违规边也无越层残留**——这两句话必须分开读，第二句的依据是回退四证据，不是 layers 的输出。

### 15.11 本节未做 / 未验收（不许被引用成已完成）

- `docs\gaps.md` 与 `docs\kernel-notes.md` 的 K13 条目**在本节写作时尚在写**（随后单独追加，条目内容以那两处为准）。
- `TL-K13-D-UNIT-ID`（D 实施）**未开工**，需用户书面批准；K13 的**根因修复**因此仍未完成，U1–U6 保持 fail-closed。
- ~~MATLAB 真值未取得（§15.9）。~~ **【更正，2026-12-09】该条作废**：真值**已取得**（§15.9，`103`）；a/b 分层实验的 MATLAB 侧当时未跑，已于 `03:36:53.747` / `03:37:02.143` 补跑完毕（§15.9.1）。原句保留可见、不删。

### 15.12 台账两态与时间戳来源（按 Leader 03:35 / 03:37 两条要求）

#### 15.12.1 `REPORT.md` 自身三态（补件前后）

| 态 | bytes | 行数（**口径 B**：数 `0x0A`） | sha256 | 可核性 |
|---|---|---|---|---|
| **completed 时刻**（看板 timestamp **`2026-12-09 03:31:25`**，内容**无 §15**） | `33,523` | `393` | **未采集** | **整组「事后不可核」**：bytes/行数与 sha 同源缺失 ⇒ **不得**作对账锚（原写「completed 时刻 03:44」为自报推算，作废，根因见 `kernel-notes.md` 坑 63） |
| §15 初稿 | `42,811` | `490` LF | `5784DC4373FB64F58DD2264983EC694E1273E517D042B9072539F18DABF2B33B` | 有 sha，可用 |
| §15 补完（含 §15.9 更正 + U6 改动） | `43,320` | `501` LF / CR `0` | `521598EC71B24384B60C0D43C4FDA5710EC40FE4DCADC4D720180200F70A1488` | 有 sha，可用 |
| 本节追加后（§15.9.1 + §15.12 + U6 行改写 + §15.11 更正） | **见 §15.12.3**（追加完成后采集） | 同左 | 同左 | 同左 |

#### 15.12.2 本单时间戳来源（Leader 03:37 要求写死）

- **允许来源（只此三类）**：① `Get-Date`（当前时刻实采）；② `Get-Item.LastWriteTime`（文件事件时刻）；③ 看板任务 timestamp（状态变更时刻）。
- **禁止**：用「最近一次 `<team-clock>` + 估算耗时」推算——本轮两次报未来时刻（`03:44` / `03:41`）即由此产生，已在 `kernel-notes.md` **坑 63** 立规。
- 本单具体取值：`completed` = 板面 `03:31:25`；a/b 落盘 = mtime `03:36:53.747` / `03:37:02.143`；本轮 MATLAB 补跑真值（§15.9 原格）= 原格 raw 文件 mtime（`g5_win64_stdout.txt`，未在本节重采，故不写时刻）。

#### 15.12.3 本节追加后的三元组（**不在文件内自我引用**）

- 采集命令：`Get-Item.Length` + `ReadAllText` 内 `0x0A`/`0x0D` 计数 + `Get-FileHash -Algorithm SHA256`（口径 B）。
- **规则**：本文件的三元组若写在本文件里，写入动作本身就会改变 bytes/sha（自我引用必然漂移）⇒ **不在文件内写自己的 sha**。本节状态的三元组统一由**本轮最终一次采集**给出，落在**回复与任务 `note`** 里，并由 Leader 侧对账时复采校验。
- 采集时点：**本轮文档工作全部完成后、提交完成前**；此后本文件不再修改。


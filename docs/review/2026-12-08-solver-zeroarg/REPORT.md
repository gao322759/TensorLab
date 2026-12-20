# TL-L5-SOLVER-ZEROARG-CALL-PATH — 求解器内部调用路径「0 实参丢失」取证

- 执行人：runtime-lead
- 冻结被测物（全篇唯一基线）：`target\artifacts\tensorlab-index-overrun-2a1078ce-20261208-195823.exe`
  - 180,771,328 B / mtime `2026-12-08 19:58:23` / sha256 `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F`
  - 每次捕获前脚本内校验 sha256，不匹配即中止（`capture_tl_run.ps1` / `repeat_run.ps1`）。
- 本轮**未改任何源码、未跑 cargo、未改任何用例**。
- 结论一句话：**「0 实参丢失」不在 parser、也不在调用点的实参构造，而在「跨目录 m 文件执行期函数绑定」——即已登记的 K13（目录级函数解析错绑），与 `adversarial.rs` 的 `SizeMismatch` 同源。**

---

## 1. 逐格最小复现（全部 exit / stdout 字节 / sha256 已落盘）

证据文件：`tl_zeroarg_b1..b7_2a1078ce.tsv`、`repeat_*.tsv`、`TL_*.stdout.bin` / `TL_*.stderr.bin`。

| 格 | 源码 | 目录 | 结果（stdout 原文关键行） |
|---|---|---|---|
| Z01 | `y = fnA([0 0])` | 主目录 | `Z01_Y 5`（exit 0，stderr `[VM 120.0 ms]`） |
| Z02 | `f = @fnA; y = f([0 0])` | 主目录 | `Z02_Y 5` |
| Z10 | `zaw1(@fnA,[0;0])` 与 `zaw1(@(x)…,[0;0])` | 主目录 | `Z10_NAMED 5` / `Z10_ANON 5` |
| Z23 | `fnA([0 0])` / `f=@fnA; f([0 0])` / `@(x) fnA(x)` | dirQ（失败目录） | `5` / `5` / `5`（exit 0，77 ms） |
| Z11 | `simulannealbnd(@fnA,[0 0],[],[],[])` | 主目录 | `Z11_ID RunMat:NotEnoughInputs` / `Z11_MSG Not enough input arguments.` |
| Z11 | 同格改匿名 `@(x)(x(1)-1)^2+(x(2)-2)^2` | 主目录 | `Z11_ANON_ID RunMat:minus:SizeMismatch` / `…(dimension 1: 2 vs 3)` |
| Z03 | `[x,fval]=simulannealbnd(@fnA,[0;0],[],[],[])` | 主目录，22:29:05 | `Z03_ID RunMat:NotEnoughInputs`（826 ms，stdout 84 B） |
| Z03 | **同一文件** | 主目录，22:35:06 / 22:36:55×2 / 22:54:46×2 | `Z03_X 0.96572971800932383 2.0285537128733129` / `Z03_FVAL 0.0019897667465720568`（94 B，sha `BC1CF85A…68BE7`，5/5 一致） |
| Z03 | 同一文件 | dirQ / dirR / dirS / dirS2 / dirV | `NotEnoughInputs` 100%（合计 12 次，stdout 恒 84 B / sha `7ED0B8F0…CE71A`） |
| Z09 | `x = simulannealbnd(@fnA,[0;0],[],[],[])`（单输出） | 主目录 22:29:05 / 22:35 | 先 `NotEnoughInputs`，后 `Z09_X 0.9657… 2.0285…` |
| Z04 | `[x,fval]=simulannealbnd(@(x)(x-1)^2,[0;0],[],[],[])` | 主目录 | `RunMat:minus:SizeMismatch` / `minus: array sizes are not compatible for broadcasting: broadcast: non-singleton dimension mismatch (dimension 1: 2 vs 3)`（181 B，**与 M6 逐字同族**） |
| Z20 | `zap5(1,2,3,4,5)`（自写 5 入参 m 函数） | dirR | `ZAP5 nargin=5` / `ZAP5 a=1` → **5 个实参完整到达被调函数** |
| Z20 | `simulannealbnd(@(x)(x(1)-1)^2,0,[],[],[])` | dirR | `Z20_SCALAR 1.9995672769228576` |
| Z22 | `simulannealbnd(@fnA,[0;0],[],[],[],1)`（6 实参） | dirQ | `RunMat:TooManyInputs` / `semantic function simulannealbnd expected 5 inputs, got 6` |
| Z22 | `fnA(1,2)` | dirQ | `semantic function fnA expected 1 inputs, got 2` |
| Z22 | `simulannealbnd(@fnA)`（1 实参） | dirQ | `NotEnoughInputs`（MATLAB 同样报错，属正常） |
| Z25 | 把 `simulannealbnd.m`（追踪副本）**放脚本同目录**再原样调用 | dirW | `ZSHADOW nargin=5` / `ZSHADOW x0_size=[2 1]` / `Z25_OK [0;0] 0`（2/2，45 ms） |
| Z07 | `[x,fval]=ga(@fnA,2)`（具名句柄） | 主目录 | `Z07_X 0.99582327639111234 2.0000603258502689` / `Z07_FVAL 1.7448659313250194e-05`（95 B，10,248 ms） |
| Z07 | **同一文件** | dirS（小目录） | `Z07_ID RunMat:NotEnoughInputs` / `Not enough input arguments.`（84 B，562 ms） |
| Z08 | `[x,fval]=ga(@(x)(x(1)-1)^2+(x(2)-2)^2,2)` | 主目录 | 与 Z07 逐字同值（95 B，6,757 ms） |
| Z13 | `zam_sa`（`simulannealbnd` 体镜像）：具名句柄 | 主目录 | `ZS_f=5`，正常返回 |
| Z13 | 同上：匿名 `(x-1)^2` + `[0;0]` | 主目录 | `Matrix must be square for matrix power` / `2x1` |

---

## 2. 三个问题

### (a) 「0 实参丢失」的机制在哪一层？
**不在 parser，不在调用点；在「执行期函数绑定」——归 L0–L2 内核（K13）。**

判据（本次独立实测，不采信他人结论）：
1. **调用点实参完好**：Z25 把同名 `simulannealbnd.m` 放到脚本同目录后，同一行调用收到 `nargin=5`、`x0` 尺寸 `[2 1]`，并正常返回。⇒ 实参在调用点被正确构造与传递，**不存在 parser 或 callback 构造丢参**。
2. **自写 m 函数 5 实参也完好**：Z20 的 `zap5(1,2,3,4,5)` → `nargin=5`。⇒ 通用 m 函数调用汇入路径正常。
3. **具名句柄本身正常**：Z01/Z02/Z10/Z23 中 `fnA([0 0])`、`f([0 0])`、`@(x) fnA(x)` 全部返回 5。⇒ 不是 function handle 构造或调用缺陷。
4. **绑定名「看起来」也对**：Z22 的 6 实参调用报 `semantic function simulannealbnd expected 5 inputs, got 6`——被调函数 display_name 与期望入参数都正确，只有**执行期实际绑定到的语义单元**是错的（错绑目标不同 ⇒ 症状文本不同）。
5. 症状随「调用脚本所在目录」漂移：**同一份 `za03_sa_named_vec.m` 字节**，在主目录 5/5 成功，在 dirQ/dirR/dirS/dirS2/dirV 12/12 `NotEnoughInputs`；CWD 改到仓库根不改变结果（dirQ 脚本 + 仓库 CWD → 仍失败），**变的是脚本所在目录的文件集合**。

### (b) M6 的 `SizeMismatch` 与 `batch_optimizers_track_a_second_target` 是否同源？
**同源（同一 K13 错绑），且与 (a) 的第 3 种症状同源**——三者只是错绑目标不同导致的文本漂移：
- 匿名目标函数 + 向量 x0 → `minus: … (dimension 1: 2 vs 3)`（Z04/Z11，本 exe 实测，逐字同族）；
- 具名句柄 / 单输出 → `NotEnoughInputs`（Z03/Z09）；
- 镜像体在隔离环境下同一表达式 → `Matrix must be square for matrix power: 2x1`（Z13）。
同一目录同一 exe 上三种文本都出现过 ⇒ 文本不是语义结论，而是错绑指纹。
补充真值口径：`(x-1)^2` 对 2×1 在真 MATLAB 里**本身就报错**（矩阵幂要求方阵），所以 M6 的正确期望不是数值，而是与 MATLAB 同形的 `Matrix must be square` 类报错；TL 给出 `SizeMismatch` 属另一次错绑，不是"广播规则差异"。

### (c) 目录差异是否与 K13 同源？
**是，同源；且与 K13 定位文档互为独立复核。**
- 我的隔离实验（Z25）：`simulannealbnd.m` 复制到脚本同目录 ⇒ 恢复正常；
- K13 定位文档（`docs\review\2026-12-07-K13-batch-optim-fail-定位.md` §2）的对照实验：`ga.m` 复制到脚本同目录 ⇒ 恢复正常解；
- 两个实验分别用不同函数、不同 exe、不同日期得到同一结论 ⇒ 不是某一函数的偶发问题。
- **归口不变：修复责任在 L0–L2（numeric-core-lead，K13 本体），本单不跨层改**；L7 侧只能缓解（把 `toolbox\optim_batch\` 的 5 个单定义求解器拆到独立包目录，零内核改动）。

---

## 3. 本轮新增、此前未登记的事实

1. **同一目录内的"成功/失败"会随该目录的文件集合翻转**：`za03` 在主目录 22:29:05 失败、22:35–22:54 连续成功；在新建的小目录 12/12 失败。即 K13 的错绑结果**不仅取决于函数所在目录，还取决于入口脚本目录的内容**。这条比既有记录更强（既有记录只说"路径解析目录不同则结果不同"）。
2. **失败格是"快速失败"（~0.5–2.3 s）而成功格要 14–55 s**：同一脚本同一 exe，`[VM 826 ms] NotEnoughInputs` vs `[VM 47028 ms] OK`。⇒ 用"耗时"或单次结果判断"跑没跑"会误判，必须看 stdout 关键行。
3. **TL 单进程 VM 执行上限默认 30,000 ms**（`TENSORLAB_RUN_TIMEOUT_MS`，`crates\tl-commands\src\lib.rs:73-80`）：本单早期多格因两次 SA 调用累计超限被判 `exit=124 / Error: execution timed out after 30000 ms`。**该超时不是缺陷证据**，后续捕获统一用 `-TimeoutMs 90000` 重跑。此项应记入脚本坑。

---

## 4. MATLAB R2026a 真值（先真值后测）

`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -batch "run('ml_za.m')"`，exit=0，stderr **0 B**，stdout 455 B / sha256 `15A930F74ABA7FBD0ECF1B89B24AC140A8C58FBABD6F261A7BA861EEFDA902E9`。

| 格 | R2026a 结果 |
|---|---|
| `simulannealbnd(@fnA,[0;0],[],[],[])` | `MZA_SA_X 0.999224 2.00179` / `MZA_SA_FVAL 3.79805801318182e-06`（提示：`simulannealbnd 已停止，因为最佳函数值的变化小于 options.FunctionTolerance。`） |
| `ga(@fnA,2)` | `MZA_GA_X 1.00296 2.0091` / `MZA_GA_FVAL 9.1573041545414243e-05` |
| `simulannealbnd(@(x)(x-1)^2,0,[],[],[])` | `MZA_SA_ANON_SCALAR 0.99995651580032163` |

结论：**MATLAB 对这三格全部正常出数值，不报 `Not enough input arguments`** ⇒ TL 的 `NotEnoughInputs` 是缺陷，不是 MATLAB 语义。
另一条真值口径：TL 正常时给出 `x=(0.96572971800932383, 2.0285537128733129)` / `fval=0.0019897667465720568`，与 MATLAB `(0.999224, 2.00179)` / `3.798e-06` **不同**——这是 TL 自写 SA 算法与 `simulannealbnd` 真算法的差异（TL 版是 2000 步几何降温简化实现），**不属本单范围**，单列不合并。

---

## 5. 未验证 / 不可判（写清缺什么）

1. **`err.stack` 为空**（`Z21_STACK_N 0`），无法从异常栈直接读出错绑落点；要拿到"错绑到了哪个函数"，需要 HIR/绑定层的 dump 能力，当前 exe 无对应开关（`tensorlab.exe --help` 只有 clear/figures/help/mex/vars/version），**未验证**。
2. **主目录为何能成功**：只观测到"文件集合变化 ⇒ 结果翻转"，未定位到具体是哪个文件/什么顺序导致的（本轮未做逐文件二分，缺该实验）。
3. `cross`/`dot`/`det` 等与本单无关，未测。
4. TL 与 MATLAB 的 SA 算法差异（数值不同）**只登记不判**，需另立单。

---

## 6. 风险与阻塞

- 若按「修 solver 内部 callback 构造」入手，**方向错误**（Z25 已证调用点实参完好），会改错层。
- 本缺陷属 **K13 本体**，L3–L5 单方面无法修；只能走 L0–L2 修 K13，或 L7 拆 `toolbox\optim_batch\` 缓解（缓解不等于修复，K13 状态不得改写为已解决）。
- 建议登记到 `docs/gaps.md` K13 行：新增观测「同一入口脚本在不同目录集合下结果翻转；失败为秒级快速失败、成功需 14–55 s；默认 30 s VM 上限会把成功路径误判成 exit=124」。
- 未做任何源码改动，无需构建窗口。

---

## 7. 结论

**BLOCKED（归属上游）** — 三问全部指向同一根因 K13（目录级函数绑定错绑），修复责任在 L0–L2（numeric-core-lead）；本单为 L5 域，**不跨层改**，证据已足以让上游据此开工。L7 侧可先做目录拆分缓解（toolbox-lead）。

# TL-RERUN-IMPACT-DUALRUN 复跑影响面双跑取证

- 时间：2026-12-07 16:26–17:02（时间盒 20 分钟，中途 16:35 已报一次，实际收口 36 分钟）
- exe：`target\debug\tensorlab.exe`，sha256 `20C8F6614EF49DDD50E06783A4C128138061F7AB4048060451ACA69862BFB7DA`（全程未变；未起 cargo — build2 占窗）
- 全程 cwd = 仓库根 `F:\软件开发\TensorLab`
- 结论状态：**命中 / 不命中 / 仍不确定 → 不命中**（细节见第四节，含一处单列的"顺序敏感性未取证"）

## 一、问题

冻结复跑（`tests/toolbox_compare.mjs`，脚本生成到 `target/toolbox-tests/tl/`，cwd=仓库根）会不会命中 `TL-LOADPATH-F-SERIES` 收敛出的规则——「调用方脚本同级目录存在带默认值的 `arguments` 函数文件 ⇒ 成功，否则失败」。

## 二、实验与原文证据

### E1 真实 runner 产物原样直跑（最强一步）

被测脚本就是 15:05 那次 runner 生成的：`target\toolbox-tests\tl\simulannealbnd.m`，8586 B，sha `A258C18340C85501ABFF7AA12668AA181E8464AEECEA94B7D4A779E94BE70591`，mtime `2026-12-07 15:05:06`。母目录 `target\toolbox-tests\tl\` 有 459 个生成脚本，**无函数副本**（同名文件就是这份脚本本身）。

命令：`tensorlab run --timeout-ms 420000 target\toolbox-tests\tl\simulannealbnd.m`，cwd=仓库根。

EXIT=0，wall 117 s，stderr 仅 `[VM 110082.0 ms]`。stdout 关键行原文：
```
CASE simulannealbnd-normal-1
BEGIN simulannealbnd-normal-1 x
D 2 / D 2 / D 1
V 0.9657297180093238 0.0000000000000000
V 2.0285537128733129 0.0000000000000000
END simulannealbnd-normal-1 x
BEGIN simulannealbnd-normal-1 fval … V 0.0019897667465721 0.0000000000000000
CASE simulannealbnd-normal-2 … V 1.0002012164090044 … V 2. 0.0000000000000000
CASE simulannealbnd-normal-3 … D 3 … V 1.0035200084797069 / 2.0048362040014274 / 2.9764601084031006
CASE simulannealbnd-boundary-4
ERR simulannealbnd-boundary-4 Not enough input arguments.
CASE simulannealbnd-boundary-5 … V 1. / V 1.
CASE simulannealbnd-boundary-6 … V 1. / V 1.
CASE simulannealbnd-abnormal-7
ERR simulannealbnd-abnormal-7 minus: array sizes are not compatible for broadcasting: broadcast: non-singleton dimension mismatch (dimension 1: 0 vs 2)
CASE simulannealbnd-abnormal-8
ERR simulannealbnd-abnormal-8 lower bounds must not exceed upper bounds
```

### E2 决定性对照：干净目录里只放这一个脚本

`.tmp\dual\clean\` 目录内容只有 1 个文件 `simulannealbnd.m`（8586 B，sha 同上，是 E1 那份的逐字复制）。

同命令同 exe。**EXIT=0，wall 128 s，stdout 与 E1 逐字相同**（sha256 `EA2B806EFE6472F1215E1F5F7042AE81B0B7ADD44ACF82239B63AB02F51EB20D`，1841 B）。

⇒ 连"完全没有带默认值 `arguments` 函数文件的目录"也照常跑通。

### 稳定性：两格各 3 次独立进程（leader r1 追加①）

| 格 | 脚本 | #1 | #2 | #3 | 稳定性 |
|---|---|---|---|---|---|
| A（无附加，`zz_five.m`，5 实参） | `.tmp\t1\zz_five.m` | EXIT=1，stdout 空，`Error: Not enough input arguments.` `[VM 1317.0 ms]` | EXIT=1，同文本 `[VM 1558.0 ms]` | EXIT=1，同文本 `[VM 1638.0 ms]` | **3/3 稳定失败** |
| B（E2 干净目录） | `.tmp\dual\clean\simulannealbnd.m` | EXIT=0，stdout sha `EA2B806E…EB20D` | 同 sha | 同 sha | **3/3 稳定通过、输出逐字相同** |

### 顺序敏感性（leader r1 追加②）：**未取证**，单列

设计：干净目录 `.tmp\dual\clean2\order.m`（目录内仅 1 个脚本，没有任何函数文件）内**同一进程**先调 `particleswarm(fun,2,[],[],[])`（带默认值的 toolbox 函数，满实参），再调 `simulannealbnd(fun,0)`，看后者是否被"预热"翻转。

实测 EXIT=1，wall 3 s，stdout 空，stderr：
```
Error: Not enough input arguments.
[VM 1497.0 ms]
Error: Not enough input arguments.
```
⇒ 第一个调用（`particleswarm` 满实参）**自己就失败了**，脚本立即中止，第二个调用根本没执行 ⇒ 该设计在本轮**无法验证顺序敏感性**（不算"翻转"，也不算"不翻转"）。

⚠ 单列旁证（第三方记录，非本轮取证）：`tests/toolbox_cases/optimization.json` 中 `simulannealbnd` 的 `note` 第 ③ 条写着「先跑过 particleswarm 用例再调用 → 不报错，返回 x=[]、fval=0」。这与本轮 order 实验的前提（`particleswarm` 满实参在干净目录也失败）**不矛盾**但**不重合**：那条记录发生在 runner 目录/同进程多次用例之后，前置状态不同。本轮无法复现其前置，故**不据此下任何结论**。

## 三、矛盾解释（leader 16:12 要求，详见 `2026-12-07-loadpath-f-series.md` §9）

8 用例块脚本的实际位置是 `.tmp\triage\gen-simulannealbnd.m`（8620 B）；该目录顶层**没有** `simulannealbnd.m`，但有 `argsdef.m`(121 B)、`m2multi.m`(133 B)——**两者都是带默认值的 `arguments` 函数** ⇒ 满足 F 系列收敛出的前置条件。目录内容二分实验：`t3`（放这两个文件）PASS、`t4`（放改名副本）PASS、`t2`（放名字像的脚本）FAIL、`t5`（普通函数）FAIL、`t6`（arguments 无默认值）FAIL ⇒ 与文件名无关、与实参个数无关、不递归。**8 块 PASS 不是矛盾。**

同轮顺手解释掉 TRIAGE 的 `minus … (0 vs 2)`：它正是 `simulannealbnd-abnormal-7`（`x0=[]`）这条 case 的原生输出，E1 在 runner 目录里原样复现 ⇒ **已解释**，不再是"维度随随机流变"。

## 四、结论（三选一）

**不命中。**

依据：E1（真实 runner 产物、真实母目录）与 E2（全新干净目录、只放这一个脚本）**都 EXIT=0 且 stdout 逐字相同**，各 3 次独立进程稳定复现；而"无附加格"（`zz_five.m`）3/3 稳定失败。即：runner 的生成脚本形态（脚本文件名 = 函数名、块首 `try; more off; catch; end`、每 case `clear;`）本身不落入失败条件。

**该结论支持：不把本缺陷挂进 `TL-FULL-FROZEN-RERUN` 前置。**（挂进去只会用一条在当前路径上不触发的规则白阻塞整链。）

保留的不确定性：① 顺序敏感性未取证（见上）；② 规则本身机制仍"归因中·未定论"；③ 两者都不影响上面的"不命中"判定，因为"不命中"是**正向实跑**得出的，不依赖对机制的解释。

## 五、必须提前记账：复跑会出现 1 条 FAIL

`simulannealbnd-boundary-4` **不是**"预期报错"的 abnormal 类。三样证据：

**① 用例 json 原文**（`tests/toolbox_cases/optimization.json`，`simulannealbnd` 条目，`:182-201`）：
```json
"name": "simulannealbnd",
"compare": ["x", "fval"],
"matlab": false,
"tol": 1e-2,
"skipReason": "本实现输出形状与 R2026a 不同（x=xb 列向量 vs 行向量）+ 算法实现不同 … 本轮不纳入对拍（口径选择，非缺工具箱），登记 V2.0；… K56/K57",
"normal":   [ "…simulannealbnd(fun,[0;0],[],[],[]);", "…[-2;-2],[2;2],[]);", "…simulannealbnd(fun,[0;0;0],[],[],[]);" ],
"boundary": [ "fun=@(x) (x-1)^2; [x,fval]=simulannealbnd(fun,0);",     ← 即 boundary-4
              "…[0;0],[0;0],[1;1],[]);", "…[0;0],[1;1],[1;1],[]);" ],
"abnormal": [ "rng(1); fun=@(x) sum(x.^2); [x,fval]=simulannealbnd(fun,[]);", "…[0;0],[2;2],[0;0]);" ]
```
即 `boundary-4` 的调用是 `[x,fval]=simulannealbnd(fun,0)`，属 **boundary（应当返回值）**，不是 abnormal。

**② runner 对它的 verdict / detail（按 `tests/toolbox_compare.mjs` 的判定路径推演，非运行整跑）**：
- 命中顺序：`c.kind === "boundary"`，`tl.ok = false`（E1 实测 `ERR … Not enough input arguments.`）；未命中 `kernelLimit()`（该表只认 `Slicing only supported on tensors` / `Slicing assignment only supported on tensors` / `…to f64` 的 K2/K21 三条，见 `:665-677`）⇒ 落到 `:724 else if (!tl.ok)`；`c.matlab === false` ⇒ `:725` 的"双方均报错⇒WARN"分支不成立 ⇒ **`:729 verdict = "FAIL"`，`detail = "TensorLab 报错：Not enough input arguments."`**。
- 同函数其余用例：normal-1/2/3、boundary-5/6（`tl.ok = true`）⇒ `:732` **SKIP**（detail `未与 MATLAB 对比：<skipReason>`）；abnormal-7/8（报错且 kind=abnormal）⇒ `:713` 分支 **PASS**（detail「TensorLab 按预期报错：…」）。

**③ 结论**：复跑会把 `simulannealbnd-boundary-4` 记成 **1 条 FAIL**（不是 SKIP、不是 WARN、不是 PASS），detail 为 `TensorLab 报错：Not enough input arguments.`。**提前记账**：该 FAIL 与 `matlab:false` 的 SKIP 口径并存不冲突（SKIP 只覆盖 `tl.ok` 的用例）。若复跑结果的 FAIL 计数中不包含这一条，说明判定路径与本文推演不一致，须回来核对。

## 六、产物

- E1/E2/重复/顺序：`.tmp\fseries\e1-out.txt`、`e1-err.txt`、`e2-out.txt`、`e2-err.txt`、`repA1..3-*`、`repB2-*`、`repB3b-*`、`order-out.txt`、`order-err.txt`
- 目录：`.tmp\dual\clean\`（仅同名 8586 B 脚本）、`.tmp\dual\clean2\`（仅 `order.m`）、`.tmp\t1`∼`.tmp\t6`（F 系列二分实验）
- 本报告：`docs/review/2026-12-07-rerun-impact-dualrun.md`

---

## 七、r1 追加两格（有附加格 3 次 / 顺序敏感性）——**结论修正：命中**

### 7.1 有附加格（目录内放「带默认值的 `arguments` 函数文件」）

`.tmp\dual\withfn\` 内容：`simulannealbnd.m`（8586 B，sha `A258C183…0591`，与 E1/E2 同一份）+ `argsdef.m`(121 B) + `m2multi.m`(133 B)。同命令同 exe，3 次独立进程：

| 次 | EXIT | stdout bytes | stdout sha256 | stderr |
|---|---|---|---|---|
| #1 | 0 | 2078 | `75386F6EE63AA7D8B8910FC81176217C506B4EAA27C5352E699F68E84F2EE361` | `[VM 142009.0 ms]` |
| #2 | 0 | 2078 | 同上 | `[VM 162663.0 ms]` |
| #3 | 0 | 2078 | 同上 | `[VM 161599.0 ms]` |

**3/3 稳定，逐字相同。但 bytes 2078 ≠ clean 格 1841、sha 不同** ⇒ 差异就在 `boundary-4`：

- 有附加格：#1 段原文
```
CASE simulannealbnd-boundary-4
BEGIN simulannealbnd-boundary-4 x
D 2 / D 1 / D 1
V 1.0005740107052243 0.0000000000000000
END simulannealbnd-boundary-4 x
BEGIN simulannealbnd-boundary-4 fval
… V 3.2948828971214079e-7 0.0000000000000000
```
- clean 格（E2）：`ERR simulannealbnd-boundary-4 Not enough input arguments.`

### 7.2 结论修正（对第二节"不命中"的更正）

上一版把"normal-1/2/3 通过"当成"不命中"，**这个推论过早**。把两格逐行比完的实情是：

| 用例 | 调用形态 | clean 格（真实 `tl/` 同构，无附加） | 有附加格 | 是否受规则影响 |
|---|---|---|---|---|
| normal-1/2/3 | `[x,fval]=F(fun,[0;0],[],[],[])` 多输出+满实参 | 通过（真实值） | 通过 | 否 |
| **boundary-4** | `[x,fval]=F(fun,0)` 多输出+**缺省尾参** | **ERR `Not enough input arguments.`** | **通过（x≈1、fval≈3.29e-7）** | **是** |
| boundary-5/6 | 满实参 | 通过 | 通过 | 否 |
| abnormal-7/8 | 报错路径 | ERR（预期） | ERR（预期） | 否 |

⇒ **对 leader 的那个单一问题，答案是「命中」**：冻结复跑的真实目录（`target/toolbox-tests/tl/`，459 个生成脚本、无带默认值的 `arguments` 函数文件）下，`simulannealbnd-boundary-4` 会被规则击中；只要该目录里存在一个带默认值的 `arguments` 函数文件，同一条 case 就恢复正常。两种情形各 3/3 稳定、exe/sha/cwd 全同 ⇒ 不是抖动。

**修正后的记账**：复跑将出现 **1 条 FAIL**（boundary-4），detail `TensorLab 报错：Not enough input arguments.`；normal-1/2/3 与 boundary-5/6 走 SKIP 分支，abnormal-7/8 为 PASS（详见第五节）。

### 7.3 顺序敏感性（r1 追加③）

设计：干净目录 `.tmp\dual\clean3\`（目录内**只有**两个脚本，无任何函数文件），同一进程内用 `try/catch` 连做三段调用，两文件互换次序：

- `order_fwd.m`：`simulannealbnd(fun,0)` → `particleswarm(fun,2,[],[],[])` → 再 `simulannealbnd(fun,0)`
- `order_rev.m`：`particleswarm(fun,2,[],[],[])` → `simulannealbnd(fun,0)` → 再 `simulannealbnd(fun,0)`

实测（两进程 EXIT=0，VM 2197 / 2140 ms）：
```
order_fwd: P1 ERR "Not enough input arguments." | MID ERR "Not enough input arguments." | P2 ERR "Not enough input arguments."
order_rev: MID ERR "Not enough input arguments." | P1 ERR "Not enough input arguments." | P2 ERR "Not enough input arguments."
```

判定：**两个方向都没有翻转**（全部失败）。但必须诚实标注这是一次**弱检验**——干净目录里连"预热源"（`particleswarm` 满实参）自身都失败，因此本实验只能证明"在固定目录内、以可用的手段无法通过进程内调用顺序翻转结果"，**不能**证明"不存在进程内状态污染"。

与此同时，第二节的 A/B/C 三格（A=`zz_five` 3/3 失败、B=clean 3/3 通过、C=withfn 3/3 通过）说明该效应的作用域是**目录级**：同一脚本、同一 exe、同一 cwd、不同目录内容 ⇒ 结果不同；同一目录内 3 次进程结果逐字相同。若要继续追进程级污染，需要一个"能在干净目录里成功调用并且带默认值的函数"作为预热源（本轮没有，已记为后续待办）。

### 7.4 本轮附加产物

`.tmp\dual\withfn\`（3 文件）、`.tmp\dual\clean3\order_fwd.m`/`order_rev.m`、`.tmp\fseries\wf1..3-*`、`.tmp\fseries\ord_fwd/rev-*`

---

## 八、leader 16:53 裁定的三条硬约束（写进本报告以便复跑时对表）

1. **FAIL 明细单列**：复跑报告必须把 `simulannealbnd-boundary-4` 单列，写明触发规则（调用方同级目录无「带默认值 `arguments` 函数文件」）+ 有附加格时的正确值（`x=1.0005740107052243`、`fval=3.2948828971214079e-7`）；**不许进 known-case**（这是真缺陷，不是已裁决语义差异），**不许混进"未知 FAIL"**。
2. **FAIL 总数点名**：结论里的 FAIL 数必须写成可核形式，例如「FAIL=1（其中 1 条为 boundary-4，已归因本规则）」，不许只写一个裸数字。
3. **承诺**：若顺序敏感性/进程级污染后续被推翻（当前是弱检验，见 §7.3），**必须回来更正复跑结论**。本报告 §7.3 的原句保留：只能证明固定目录内无法用进程内顺序翻转，不能证明无进程级污染。

**排队（不在本单做）**：`TL-L5-ARGDEFAULT-TRAILING` —— 修"省略尾部实参"本身，干净目录下 `[x,fval]=simulannealbnd(fun,0)` 必须返回 x≈1，**不许用"目录里放一个带默认值函数文件"绕过**（那是掩盖）。先给 25 分钟最小归因（loader 路径 vs arguments 默认值填充），归因不清只交归因报告、不动代码。

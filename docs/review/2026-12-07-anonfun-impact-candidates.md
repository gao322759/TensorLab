> ## ⛔ superseded（2026-12-07 18:08，本文件作废，勿引用）
> **作废依据（实测，同一 exe `20C8F661…B7DA`）**：M7 格里 `fmincon` 原文（匿名 fun + 8 个 `[]` 全默认值形参）**正常返回** `x=[1;2] fval=0 ef=1`（EXIT=0，4,166 ms；证据 `2026-12-07-emptyarg-singleout-cells/cell_m7-verify.*`）。
> ⇒ 本文件第二/三节关于"N=7、M=7"的全部数字**作废**：那 7 条候选中的 fmincon 五条经实测不触发；patternsearch 两条同形未测但已失去推演基础。
> ⇒ 连带作废：本文件所依赖的"匿名 fun 是轴"这一结论本身（见归因报告 §8.14.1 的第四次自我翻正）。
> **本文件保留的唯一价值**：`toolbox_compare.mjs` 判定链的事实（`:724 !tl.ok` 早于 `:732 →SKIP`，`matlab:false` 不保护报错用例）与各被调函数 `arguments` 默认值清单——这两部分与上面的推演无关，仍可引用。

# 匿名 fun + 空实参/默认值 缺陷的影响面精确核（只读推演，未起任何进程）

- 时间：2026-12-07 18:00–18:10（时间盒 10 分钟）
- 依据缺陷：`TL-L5-EMPTYARG-ANONFUN`（M6 定轴：空实参条件下「匿名 fun 挂 / 命名 fun 过」；`out_count` 与 `x0` 形态已排除）
- 方法：**只读** `tests/toolbox_cases/optimization.json` + `tests/toolbox_compare.mjs:679-775` 判定链 + 各被调函数 `arguments` 块。**未跑探针、未起进程**（按 leader 令，避免污染这一步的独立性）。
- 基线 exe：`target\debug\tensorlab.exe` sha256 `20C8F6614EF49DDD50E06783A4C128138061F7AB4048060451ACA69862BFB7DA` / 13:28:13（本文件是**推演**，不含实跑；判定结论一旦要引用必须在新 exe 上实测复核）

## 一、筛选口径

候选集 = `optimization.json` 中同时含 `"fun=@("`（**匿名**句柄字面量）与 `[]`（**空矩阵实参**）的用例行，共 **14 条**（grep `@\(.*\[\]` = 14，与人工逐行核对一致）。

被调函数的 `arguments` 默认值情况（`toolbox/` 下逐文件核）：

| 函数 | 文件 | `arguments` 块 | 带默认值 |
|---|---|---|---|
| fminsearch | `toolbox/optimization/fminsearch.m:7-10` | 有（`fun`, `x0`） | **无**（两形参均无 `= []`） |
| fmincon | `toolbox/optim_fmincon/fmincon.m:10-21` | 有 | **8 个**（A,b,Aeq,beq,lb,ub,nonlcon,options） |
| patternsearch | `toolbox/optim_batch/patternsearch.m:9-19` | 有 | **7 个**（A,b,Aeq,beq,lb,ub,options） |
| ga | `toolbox/optim_batch/ga.m:9-20` | 有 | **8 个** |
| simulannealbnd | `toolbox/optim_batch/simulannealbnd.m:7-13` | 有 | **3 个**（lb,ub,options） |

## 二、逐条六列

判定链（`toolbox_compare.mjs`，顺序即优先级）：
`:687 knownInvalid→FAIL` → `:692 hung→TIMEOUT` → `:696 crash→CRASH` → `:702 !tl→FAIL` → `:709 kernelLimit→KNOWN` → `:713 abnormal 桶`（`tl.ok` → WARN；报错 → PASS，MATLAB 也接受则 WARN）→ `:724 !tl.ok`（`matlab:true` 且 MATLAB 也报错 → WARN，**否则 FAIL**）→ `:732 noMatlab/`matlab:false`”→SKIP → 数值比对。
**关键**：`:724` 在 `:732` 之前 ⇒ `matlab:false` 的函数只要 `tl.ok=false` 且不在 abnormal 桶，走 `:729` **判 FAIL**（不是 SKIP）。e1 的 `simulannealbnd-boundary-4` 就是这样判 FAIL 的。

| # | id | 函数 | 桶 | fun | 被调有默认值？ | `[]` 落在哪些形参 | 推演判定 | 是否在复跑范围 |
|---|---|---|---|---|---|---|---|---|
| 1 | fminsearch-abnormal-7 (json:40) | fminsearch | abnormal | 匿名 | **否** | `x0`（无默认值形参，显式空 x0） | **PASS**（abnormal 桶，两侧都报错） | 是（matlab:true） |
| 2 | fmincon-normal-1 (:68) | fmincon | normal | 匿名 | 是（8） | A,b,Aeq,beq,lb,ub,nonlcon,options 全 8 个 | **FAIL**（推演为挂 ⇒ `:729`） | 是 |
| 3 | fmincon-normal-2 (:69) | fmincon | normal | 匿名 | 是 | Aeq,beq,lb,ub,nonlcon,options（A/b 非空） | **FAIL** | 是 |
| 4 | fmincon-normal-3 (:70) | fmincon | normal | 匿名 | 是 | A,b,Aeq,beq,nonlcon,options（lb/ub 非空） | **FAIL** | 是 |
| 5 | fmincon-boundary-4 (:73) | fmincon | boundary | 匿名 | 是 | A,b,Aeq,beq,nonlcon,options（lb=0, ub=10） | **FAIL** | 是 |
| 6 | fmincon-boundary-5 (:74) | fmincon | boundary | 匿名 | 是 | A,b,Aeq,beq,nonlcon,options | **FAIL** | 是 |
| 7 | fmincon-abnormal-7 (:77) | fmincon | abnormal | 匿名 | 是 | x0=[] + 其余 8 个 `[]` | **PASS**（`fmincon.m:22-24` 有 EmptyX 检查，双方报错） | 是 |
| 8 | fmincon-abnormal-8 (:78) | fmincon | abnormal | 匿名 | 是 | lb=[2;2],ub=[0;0] 非空 + 其余 `[]` | **PASS**（abnormal 桶）——但若本缺陷抢先报 `Not enough input arguments`，**原因记账失真**（判定仍是 PASS） | 是 |
| 9 | ga-abnormal-7 (:136) | ga | abnormal | 匿名 | 是 | A,b,Aeq,beq | **PASS**（abnormal 桶；同为"原因可能被抢先"的失真风险） | 是（matlab:false，会被跑） |
| 10 | patternsearch-normal-2 (:168) | patternsearch | normal | 匿名 | 是 | A,b,Aeq,beq | **FAIL**（`matlab:false` 但 `!tl.ok` ⇒ `:729`） | 是 |
| 11 | patternsearch-boundary-5 (:173) | patternsearch | boundary | 匿名 | 是 | A,b,Aeq,beq | **FAIL**（同上） | 是 |
| 12 | patternsearch-abnormal-7 (:177) | patternsearch | abnormal | 匿名 | 是 | x0=[] | **PASS**（`patternsearch.m:20-21` initialPoint 检查） | 是 |
| 13 | patternsearch-abnormal-8 (:178) | patternsearch | abnormal | 匿名 | 是 | lb=[2;2],ub=[0;0] + 其余 `[]` | **PASS**（abnormal 桶） | 是 |
| 14 | simulannealbnd-abnormal-7 (:199) | simulannealbnd | abnormal | 匿名 | 是 | x0=[] | **PASS**（桶规则；已登记三态，见该用例 note） | 是 |

## 三、结论

- **精确命中 N = 7 条**（#2–#6 fmincon 五条 + #10–#11 patternsearch 两条）：这 7 条都是"匿名 fun + 被调函数带 `arguments` 默认值 + 显式传 `[]` 到有默认值的形参"，与 M6（匿名 + `[0;0]` + `lb/ub/options=[]` ⇒ 挂）**同形**。
- **会判 FAIL 的 M = 7 条**（即 N 的全部：fmincon 5 条走 `:729`；patternsearch 2 条虽 `matlab:false`，但 `:724` 早于 `:732`，同样走 `:729`）。
- 另有 **6 条 abnormal 桶候选（#1、#7–#9、#12–#14）不会判 FAIL**，但其中 #8/#9 存在"报错原因被本缺陷抢先 ⇒ 判定 PASS 但记账原因错"的失真风险（判定不受影响）。

## 四、必须一起读的三条限制（这是推演，不是实测）

1. **机制未定论**：唯一实测证据是 simulannealbnd 一格族（M4/M5/M6/N2 挂、normal-1 命名过、N1 非空过）。"fmincon/patternsearch 会同样挂"是**按同形推的**，未实测（本步被令禁止起进程）。**置信度分层**：#10/#11（patternsearch-normal-2/boundary-5）与 M6 逐字同形（匿名 + 向量 x0 + `[]` 在默认值形参）⇒ 高；#2–#6 fmincon `[]` 个数更多、还传了非空 A/b/lb/ub ⇒ 中高。
2. **无历史权威跑可对照**：`target\toolbox-tests\results.json`（16:43:44，11,991 B）只含 `convn` 单函数结果，**不含 fmincon/patternsearch/fminsearch**。因此"这 5 条 fmincon 在历史权威跑里是什么判定"我**不掌握**——这一点决定"提升为前置"是否改变历史口径，需在复跑时第一次看清。
3. **"shared 16 函数"我手上没有权威清单**（`docs/` 全量 grep 只命中 `development.md:89` 的 toolbox/stats 16 个函数，与本处无关）。上表第 6 列按"optimization.json 的 matlab:true 全量 + matlab:false 但会被 runner 执行"口径填；若那 16 条是另一份名单，请给我名单，第 6 列需重核。

## 五、验证成本（放行即可 5 秒内定论）

最小实测：单格 `fun=@(x) (x(1)-1)^2+(x(2)-2)^2; [x,fval,ef]=fmincon(fun,[0;0],[],[],[],[],[],[],[],[]);`（即 #2 原文）——若报 `Not enough input arguments.`，则 #2–#6、#10–#11 的 M=7 全部落地；若正常返回，则本文件 M 应改判 0，前置不上。**未获放行前本文件一律按"推演·未实测"引用，不得当作 FAIL 记账。**

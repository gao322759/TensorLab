# TL-TRIAGE-SIMULANNEAL：形态矩阵 + 归因（只读，不改实现）

- 时间：2026-12-07 15:1x（30 分钟时间盒到点收口）
- 作者：runtime-lead
- 被测二进制：`target\debug\tensorlab.exe`，sha256 `20C8F6614EF49DDD50E06783A4C128138061F7AB4048060451ACA69862BFB7DA`，181,099,008 B，mtime `2026-12-07 13:28:13`（P7 后现役版；本轮**未起编**）
- 原始输出：`.tmp\triage\*.txt`、`.tmp\triage\wk\*`、`.tmp\triage\wk2\*`
- 口径：只读；未改任何仓库源码/用例/tol/`matlab` 标志；`toolbox\optim_batch\` 下临时探针文件跑完即删（`zz_probe_tmp.m` 已 Remove-Item）

---

## §0 结论（一句话）

**这条不是 globaloptim 的 `.m` 局部问题，而是"从仓库根解析 toolkit 函数"与"按文件路径加载同一函数"行为不同的核心加载/缺省值填充问题**：
**同一份 sha256 逐字相同的 `simulannealbnd.m`，从仓库根（经 toolbox 注册解析）调用失败，从别的目录（cwd 直接加载）调用成功。**
⇒ 建议**升级为本轮必修候选**，但先做 §5 的两个 10 分钟判别实验定归属（不需要构建）。

---

## §1 形态矩阵（逐格实测，附原始输出文件）

所有行都是 `tensorlab run --timeout-ms <n> <script>`，stdout/stderr/exit 三联分开记录。

### 1.1 逐字复刻 runner 的 8 用例块（`emitBlock` 原文，单函数一文件，cwd=仓库根）

生成器：`.tmp\triage\gen_block.js`（逐字复刻 `tests/toolbox_compare.mjs:228-268`，仅"单函数单独成文件"这一处不同，便于逐格观察）。
脚本：`.tmp\triage\gen-simulannealbnd.m`；输出：`.tmp\triage\gen-out2.txt` / `gen-err2.txt`；**EXIT=0（脚本层）**，`[VM 91111.0 ms]`。

| # | 用例 | 调用实参 | 结果原文 |
|---|---|---|---|
| 1 | normal-1 | `(fun,[0;0],[],[],[])` 5 个 | PASS（`x` = 0.9657…, 2.0285…；`fval` = 0.00199…） |
| 2 | normal-2 | `(fun,[0;0],[-2;-2],[2;2],[])` 5 个 | PASS |
| 3 | normal-3 | `(fun,[0;0;0],[],[],[])` 5 个 | PASS |
| 4 | boundary-1 | `(fun,0)` **2 个** | `ERR simulannealbnd-boundary-1 Not enough input arguments.` |
| 5 | boundary-2 | `(fun,[0;0],[0;0],[1;1],[])` 5 个 | PASS |
| 6 | boundary-3 | `(fun,[0;0],[1;1],[1;1],[])` 5 个 | PASS |
| 7 | abnormal-1 | `(fun,[])` **2 个** | `ERR … minus: array sizes are not compatible for broadcasting: broadcast: non-singleton dimension mismatch (dimension 1: 0 vs 2)` |
| 8 | abnormal-2 | `(fun,[0;0],[2;2],[0;0])` 4 个 | `ERR … lower bounds must not exceed upper bounds`（**这是用例想验的预期错误路径**，说明函数体确实执行到了 `any(lo>hi)`） |

### 1.2 单调用探针（每次一个脚本，cwd=仓库根）

| 文件 | 调用 | EXIT | stdout / stderr 原文 |
|---|---|---|---|
| `r3_two_args_scalar.m` | `(fun, 0)` | 1 | stderr `Error: Not enough input arguments.` |
| `r7_two_args_vector.m` | `(fun, [0;0])` | 1 | stderr `Error (line 2): minus: … non-singleton dimension mismatch (dimension 1: 2 vs 3)` |
| `p1_first.m` | `(fun, [])`（无 `clear`，首条） | 1 | stderr `Error: Not enough input arguments.` |
| `p2_clear.m` | `(fun, [])`（前置 `clear;`） | 1 | stderr `Error: Not enough input arguments.` |
| `p3_clear_rng.m` | `(fun, [])`（`clear;` + `rng(1);`） | 1 | stderr `Error: Not enough input arguments.` |
| `p4_after_ok.m` | 先跑成功的 `(fun2,[0;0],[],[],[])` 再 `(fun,[])` | 1 | 先打印 `2`，再 `Error: Not enough input arguments.` |
| `r2_four_args.m` | `(fun, 0, [], [])` **4 个** | 1 | stderr `Error: Not enough input arguments.` |
| `r6_five_args_scalar.m` | `(fun, 0, [], [], [])` **5 个** | **0** | stdout `1` |
| `q1_leak_empty.m` | 工作区预置 `lb=[2;2]; ub=[9;9]` 后 `(fun,[])` | 1 | stderr `Error: Not enough input arguments.` |

### 1.3 对照组：**同一份文件、不同加载路径**（本次最关键的一格）

| 位置 | 文件 sha256 | 调用 | EXIT | 输出 |
|---|---|---|---|---|
| 仓库 `toolbox\optim_batch\simulannealbnd.m`（cwd=仓库根，经 toolbox 注册解析） | `E6143D996FCD57EC05592AC1B95F62DEE71A078401D243F355645718C9216D17` | `(fun, 0)` | **1** | `Error: Not enough input arguments.` |
| `.tmp\triage\wk2\simulannealbnd.m`（**逐字 Copy-Item**，同 sha） | 同上（两处 sha256 打印一致） | `(fun, 0)` | **0** | `1` |
| cwd = `toolbox\optim_batch`（同一文件按 cwd 解析） | 同上 | `(fun, 0)` | **0** | `1` |
| `.tmp\triage\wk\simulannealbnd.m`（**加了 3 行 fprintf 探针**的副本） | 不同（含探针） | `(fun, 0)` | **0** | `PROBE size_lb 0 0` / `size_ub 0 0` / `numel_options 0` / `numel_x0 1` → `1` |

**读法**：源码逐字相同 ⟹ 缺陷不在 `.m` 内容、不在 `x0(:)`、不在 `arguments` 默认值机制本身；差别只在**解析/加载路径**。

### 1.4 负证据（沿用我上一轮结论，仍然有效）

| 文件 | 内容 | 三上下文结果 |
|---|---|---|
| `t1_noclear.m` / `t2_clear_first.m` / `t3_clear_rng.m` | `x = 0;` `y = x(:);` `disp(y);` | 三组**全部 EXIT=0、stdout `0`** ⇒ `x(:)` + `clear` 不是线索（与 leader 15:14 的第二点一致，保留为负证据） |
| `t4_empty_param.m` | `x0=[]; x = x0(:);` | EXIT=0、`0` |
| `t5_slice_scalar.m` | 标量 `x(:)` 与向量 `v(:)` | EXIT=0、`0` / `1 2 3` |
| `r1_argsdef_call.m` / `r4_multiout_defaults.m` / `r5_multiout_more_args.m` | 用户自定义 `arguments` 默认值函数，单输出与**多输出**、1/2/3 实参 | **全部 EXIT=0**（`1 7 0` / `1 2 0` / `1 2 1`；`[p,q]=m2multi(1)` → `1`、`7`） ⇒ **"多输出 + 默认值 ABI"这一假设被推翻** |

---

## §2 归因假设（每条附"哪一次实验能推翻它"）

### H1（已被推翻）：核心调用 ABI —— 多输出 + `arguments` 默认值填充有缺陷
- 判伪实验：`r4_multiout_defaults.m`（`[p,q]=m2multi(1)`，定义在用户 `.m` 里，2 个形参走默认值）。
- **实测结果：EXIT=0，`p=1`、`q=7`** ⇒ 默认值填充在普通用户函数上正常 ⇒ H1 推翻。

### H2（已被推翻）：`x0(:)`（K2 标量切片）在 `clear` 后首条失败
- 判伪实验：`t1/t2/t3` 三上下文 + `t4/t5`。
- **实测：全部 EXIT=0** ⇒ 推翻（这也是 leader 15:14 认可的负证据）。

### H3（**当前最有解释力，未推翻**）：toolbox 注册路径的解析/加载与本地文件路径不同，导致该函数在"部分实参省略"时形参未被绑定
- 支持证据：
  1. §1.3 三方对照：同一 sha256 文件，仓库根解析 ⇒ 失败；cwd/临时目录解析 ⇒ 成功。
  2. 失败面与实参个数强相关：2 实参失败、4 实参（lb/ub 为 `[]`）失败、**5 实参从不失败**（normal 1/2/3、boundary 2/3、`r6`）。
  3. 4 实参但 lb/ub 非空（abnormal-2）能执行到函数体内的 `any(lo>hi)` ⇒ 说明"非空实参"这条路径是通的。
- 判伪点（F1/F2，均不需构建，各 <5 分钟）：
  - **F1**：另找一个 toolbox 内带 `arguments` 默认值的函数（如 `optimset`/`optimget`/`kaiserord` 等，需先筛出带 `arguments` 块的），在**仓库根**用"省略尾参"的方式调用。若也失败 ⇒ H3 成立且是普适的加载层缺陷；若正常 ⇒ H3 被削弱，须回到该函数特定形态。
  - **F2**：`simulannealbnd(fun, 0, [])`（3 实参）与 `(fun, 0, 1)`（3 实参、lb 为标量非空）各跑一次：若 3 实参（lb=`[]`）失败而 lb 标量成功 ⇒ 指向"`[]` 实参在 toolbox 路径下被当作缺省/零长"；若 3 实参都失败 ⇒ 指向"省略尾参即失败"。

### H4（未排除，与 H3 并存）：toolbox 注册的是**编译期烘进 exe 的旧副本/旧签名表**
- 表现：磁盘上的 `.m` 是新的，运行的是另一份；这类问题会让"改 toolbox .m 不生效"。
- 已尝试但**未成功取证**：`findstr` 在 181 MB exe 里搜 `Geometric cooling schedule` / `SIMULANNEALBND Simulated annealing` 时命令被 PowerShell 引号拆坏（`FINDSTR: 无法打开 Geometric`），**结论未定**，不作为证据使用。
- 判伪点（F3）：① 用 `[IO.File]::ReadAllBytes` + ASCII 字节模式在 exe 里正确搜索这两个串（下一轮补）；② 若 TL 支持 `which -all simulannealbnd`，在仓库根打印解析路径与文件大小。

### H5（对"维度随随机流变"这条指纹的解释）
- toolbox-lead 报的 `0 vs 2` / `0 vs 3` 两个维度**不是随机流造成的**：本次实测在同一 exe 上得到 `0 vs 2`（`x0=[]`，8 用例块内）与 **`2 vs 3`（`x0=[0;0]`）** 两种，且与 `numel(x0)`（0 或 2）出现在同一侧 ⇒ 另一侧长度（2 / 3）更可能与某个**默认值/注册签名**相关的数组长度有关，而非 `rand`。
- 判伪点（F4）：把 `rng(1)` 换成 `rng(7)`/去掉 `rng` 再跑 `r7_two_args_vector.m`，若维度数字不变 ⇒ "随机流"解释推翻（我预期不变）。

---

## §3 影响面（粗估，供优先级判断）

- 只影响"**从仓库根经 toolbox 注册解析 + 省略尾参**"的调用；toolbox 用例里大量函数是**全参调用**，因此 runner 里大面积暴露的概率不高，但 `toolbox_cases` 中形如 `f(x0)`/`f(a)` 的短调用面**尚未量化**（下一步可用 JS 统计各 JSON 里实参个数 < 函数形参个数的用例数，属只读）。
- 对真实用户脚本：凡是 toolbox 函数靠 `arguments` 默认值提供可选参数的调用，都可能命中。

## §4 建议（给 leader 的裁决输入）

- **建议升级为本轮必修候选**（属"函数解析/加载 + 缺省实参填充"核心语义层，不是 globaloptim `.m` 局部问题），但**先花 10 分钟做 F1/F2**：
  - F1/F2 全绿（都能复现）⇒ 我按 L4 实施，走新单；
  - F1/F2 打脸 ⇒ 退回 V2.0，登记 gaps，附本文形态矩阵作为证据。
- 不建议现在构建：本轮先只读定性；实施要等 numeric 退窗后单独排。

## §5 未收敛清单

1. H3 与 H4 尚未区分（缺 exe 内嵌副本取证 / `which -all`）。
2. "Not enough input arguments" 具体是**哪个形参名**未定位（仓库文件不可改，未做行级 instrumentation；只读约束下无解）。
3. `2 vs 3` 中"3"的来源未定位。
4. toolbox 用例里"短调用（实参 < 形参）"的数量与分布未量化。

# `TL-DISPLAY-ANS-BLOCK` 影响面静态计数（只做量，不做判断）

> **本文为静态计数，不是行为证据；第 1 条类型×形态取证矩阵与第 3 条分批建议本轮未做，待 build3 后另跑。**

- 性质：纯 `grep` + 读文件，**未起 exe、未起 cargo、未起 MATLAB、未改任何既有文件**。
- 授权：team-leader 2026-12-07 18:57:48 口头放行的只读切片（不进任务状态，`TL-DISPLAY-ANS-BLOCK` 挂 `blocked_by = TL-EXE-ACCEPT-PRINTFG`）。
- 范围纪律：只数「有多少处依赖」，**不评估该不该改、不给"建议改成块式"一类结论**。文中出现的任何"现状形态"描述都是**检索到的原文**，不是判断。
- 时间盒：8 分钟（到点停手）。

---

## §0 检索命令原文（所有数字均由此产生，可逐条复跑）

工作目录 `F:\软件开发\TensorLab`，检索工具为 ripgrep（`grep` 工具，`output_mode=count` 得到每文件处数）。

```text
# 1) 全仓初筛（宽模式，含误报，仅用来说明为什么要收紧）
grep -r "ans = " F:\软件开发\TensorLab        → 30 s 超时，未完成（仓库含 target/.tmp 体积过大）

# 2) 收紧到词边界，并按目录分别扫（跳过 target/、.tmp/、node_modules/、.git/）
grep -r "\bans =" F:\软件开发\TensorLab\docs        → 16 文件 / 25 处
grep -r "\bans =" F:\软件开发\TensorLab\tests       → 0 处
grep -r "\bans =" F:\软件开发\TensorLab\crates      → 2 文件 / 4 处
grep -r "\bans =" F:\软件开发\TensorLab\third_party → 5 文件 / 13 处

# 3) runner 侧解析路径
grep -n "Number\(" tests\toolbox_compare.mjs                                   → 4 处
grep -n 'startsWith\(|"V "|line\[0\]' tests\toolbox_compare.mjs                 → 7 处
grep -n 'startsWith\("y=|y="|parseValue|expected' tests\toolbox_compare.mjs     → 0 处

# 4) 用例集
grep -r '"ans = "' tests\toolbox_cases                                          → 0 处
grep -r '"y"' tests\toolbox_cases                                               → 31 文件 / 328 处
```

**口径说明（必读）**：
- 宽模式 `ans = ` 会命中 `means = `、`organs = ` 等词内子串，**不可用作计数**；本文件全部数字来自词边界模式 `\bans =`。
- 「处」= 匹配行数（同一行出现两次计 1）。行数是 ripgrep 的行匹配数，不是字符出现数。
- `docs/` 目录内含 `docs/ui/**`（前端原型源码）与 `docs/review/**`（评审记录），二者性质不同，已在 §3 分列。

---

## §1 `tests/toolbox_compare.mjs` 的解析路径（条数）

**`Number(` 共 4 处**，逐处性质：

| 行 | 原文 | 性质 |
|---|---|---|
| `:43` | `const caseTimeoutMs = Number(getArg("--timeout", "60")) * 1000;` | CLI 参数解析，与回显形态无关 |
| `:44` | `const fnTimeoutArg = Number(getArg("--fn-timeout", "0"));` | CLI 参数解析，与回显形态无关 |
| `:429` | `dims.push(Number(line.slice(2)));` | **协议 `D ` 行的维度解析**，唯一一处把输出文本转数字的地方 |
| `:598` | `const chunkSize = Math.max(1, Number(getArg("--ml-chunk", "200")));` | CLI 参数解析，与回显形态无关 |

⇒ **真正解析被测 stdout 的 `Number(...)` 只有 `:429` 一处（`D ` 行）**；其余 3 处是命令行参数。

**协议行分支共 7 处**（`line.startsWith(...)`）：`:418 CASE`、`:421 BEGIN`、`:428 D `、`:430 V `、`:433 END`、`:440 ERR`，另有 `:667`/`:670` 两处 `msg.startsWith("Slicing only supported on tensors")` / `("Slicing assignment only supported on tensors")`（错误消息分类，非输出形态比对）。

⇒ **协议里与值有关的行是 `D `（维度，`:428/:429`）与 `V `（值，`:430`）**，`V ` 行分支只有 1 处。

**逐字形态比对分支：检索未命中。** 用 `startsWith("y=` / `y="` / `parseValue` / `expected` 检索该文件 **0 处**；`Number(...)` 只用于 `D ` 行维度。**结论限定**：仅就静态检索而言，该 runner **未发现**按字面 `ans = ` 形态做比对的代码路径；但"`V ` 行取值后如何比对"本轮**未逐行读完 `:430`–`:700` 的比对逻辑**，这一条**属未验证**，不写成"确认不受影响"。

---

## §2 用例集 `tests/toolbox_cases/*.json`

- `"ans = "` 字面量命中：**0 处**（31 个 json 文件全无）。
- `"y"` 键命中：**31 文件 / 328 处**（即用例的期望值走 `y` 字段，不走回显文本）。

逐文件 `"y"` 处数（合计 328）：

| 文件 | 处 | 文件 | 处 | 文件 | 处 |
|---|---|---|---|---|---|
| audiovideo | 8 | graphics | 6 | oss | 9 |
| configtools | 1 | image | 2 | polyfun | 20 |
| control | 4 | images | 8 | signal | 7 |
| datafun | 23 | images_nongraphics | 1 | sparfun | 33 |
| datatypes | 11 | indexing | 1 | specfun | 21 |
| elfun | 26 | io | 13 | stats | 5 |
| elmat | 18 | iofun | 5 | strfun | 14 |
| funfun | 35 | lang | 7 | timefun | 11 |
| general | 3 | matfun | 5 | | |
| | | mathvalidator | 4 | | |
| | | matlab_im | 2 | | |
| | | matlab_sci | 12 | | |
| | | ops | 13 | | |

---

## §3 依赖「行内 `ans = `」的处数 + 文件清单（按域分列）

### §3.1 `crates/`（本仓自有 crate）：2 文件 / **4 处**

| 文件:行 | 原文 | 形态 |
|---|---|---|
| `crates\tl-commands\tests\engine_contract.rs:213` | `/// `ans = 2` 后多出一行 `2`。` | 注释（doc comment） |
| `crates\tl-commands\tests\engine_contract.rs:228` | `// 表达式语句：仅一行 `ans = 2`` | 注释 |
| `crates\tl-commands\tests\engine_contract.rs:229` | `assert_eq!(lines(&e.run("b", "1 + 1").console_text()), vec!["ans = 2"]);` | **行级精确相等断言（唯一受力点）** |
| `crates\tl-kernel\src\lib.rs:427` | `// `x = 42` 后面多一行 `42`、`ans = 2` 后面多一行 `2`。` | 注释 |

⇒ `crates` 侧 **4 处中只有 1 处是断言**（`engine_contract.rs:229`），另 3 处是注释；该断言文件 leader 已明确**不许碰**（`engine_contract.rs:229` 点名保护）。

### §3.2 `third_party/`（上游 runmat 源码，非产物目录）：5 文件 / **13 处**

| 文件:行 | 原文 | 形态 |
|---|---|---|
| `runmat-core\src\tests.rs:13236` | `assert_eq!(stdout_text(&outcome), "ans = 20\n");` | **整串精确相等断言（行内形态）** |
| `runmat-core\tests\semicolon_suppression.rs:122` | `assert!(stdout.iter().all(|line| !line.contains("ans =")))` | 反向断言（要求**不出现** `ans =`） |
| `runmat-lexer\tests\tokens_basic.rs:63` | `let src = "ans = 1";` | 词法输入样本（把 `ans` 当标识符） |
| `runmat-runtime\src\builtins\builtins-json\sparse.json:52/62/67/72/77` | `"output": "ans = 3"` / `"ans = [2 2]"` / `"ans = 0"` / `"ans = [10 0 23]"` / `"ans = 1"` | **桩数据 / 期望输出（5 处，全是行内）** |
| `runmat-runtime\src\builtins\io\display.rs:307/316/327/341/412` | `"ans = []\n"` / `"ans = 0×5 empty uint8 matrix\n"` / `"ans = uint64\n{}\n"` / `"ans = 1×2 uint64 row vector\n…"` / `"ans =\n     1       2\n     3       4\n"` | **5 处断言；其中 `:412` 是「`ans =` 换行 + 对齐值行」的块式**，其余 4 处行内 |

⇒ `third_party` 侧 **13 处**：其中 `display.rs:412` 已经**逐字断言块式形态**（`"ans =\n     1       2\n     3       4\n"`）；`sparse.json` 5 处是行内期望值；`tests.rs:13236` 是行内整串精确相等。这些是**改形态会直接受力**的断言/桩数据——本文只做计数，不评估处理方式。

### §3.3 `tests/`（runner 与用例集）：**0 处**

### §3.4 `docs/`：16 文件 / **25 处**（分两类）

**A. 规范性/对外文档（描述「当前行为」）：9 文件 / 13 处**

| 文件:行 | 原文摘要 |
|---|---|
| `architecture.md:121` | 「内核已经把 MATLAB 风格回显（`x = 42` / `ans = 2`，遵循 `format short/long`）写进 console 缓冲」 |
| `gaps.md:29` | 「`RunReport.resultText` 恒为 `None`……控制台文本里含 `ans = ...`」 |
| `gaps.md:195` | `K-L5-RUN-ECHO`：「MATLAB 输出 `ans = 2` + `after`」 |
| `gaps.md:196` | `K-DISPLAY-ANS` 条目本身（MATLAB 块式 vs TL 行内） |
| `host-commands.md:84` / `:87` | `ans = R2026a`（实测输出粘贴 + 解释句） |
| `mcp.md:74` | 「表达式语句的内核回显形如 `ans = 14`」 |
| `releases\v0.1.md:63` | 「回显（`x = 42` / `ans = 2`）由内核 console 流提供」 |
| `site\tutorials\mcp.html:49` | 「控制台文本（含 `ans = 14`）」 |
| `ui\matlab-ui-proto\app.js:475` | `cmdAppend(cmd, "ans =\n\n     1", false);`（前端原型**手写的块式**输出） |
| `ui\matlab-ui-proto\smoke.html:106` | `ans =`（原型页面文本） |

**B. `docs/review/**` 评审/证据记录（历史记录，性质上是"某时点观测"）：6 文件 / 12 处**

| 文件:行 | 作用 |
|---|---|
| `review\2026-12-07-gate-unknown-failclosed.md:110` | 记录 `tools/gates.ps1` 断言**不做逐字形态比较** |
| `review\2026-12-07-repl-exit-task-app-ide.md:272/:373/:386/:405` | REPL 手敲验收期望 `ans = 7`（4 处） |
| `review\2026-12-07-run-expr-echo-design.md:171/:193` | `ans = 2` 对下游错位风险的说明（2 处） |
| `review\2026-12-07-run-expr-echo-impact.md:96/:111/:118/:125` | 明确写到「行内 `ans = 2` **或** `ans =` + 空行 + 缩进数值行，trim 后都不匹配」；并记 docs 侧 10 处均为正文描述（4 处） |
| `testing\exe-ledger.md:50` | 实测记录：单条 `1+1` 两版 exe 均输出 `ans = 2` |
| `testing\patch-status.md:20` | P7 收口记录 |

`docs\gaps.md.bak-sicmerge:29` 为备份文件（1 处），与 `gaps.md:29` 同源，**建议按"不计入活文档"处理**（本文件保守列出，实际活跃口径 = 25 − 1 = 24 处）。

---

## §4 汇总（一张表）

| 域 | 文件数 | 处数 | 其中「断言类」受力点 |
|---|---|---|---|
| `crates/` | 2 | 4 | **1**（`engine_contract.rs:229`，leader 已点名不许碰） |
| `third_party/` | 5 | 13 | **7**（`runmat-core/src/tests.rs:13236`、`display.rs:307/316/327/341/412`、`semicolon_suppression.rs:122` 反向），另 5 处 `sparse.json` 桩数据 |
| `tests/`（runner + 用例集） | 0 | 0 | 0 |
| `docs/`（规范性/对外） | 9 | 13 | 0（正文描述） |
| `docs/review/**`（记录） | 6 | 12 | 0（历史记录） |
| **合计（不含 `.bak`）** | 22 | **42** | — |

`tests/toolbox_compare.mjs`：`Number(` 4 处（仅 `:429` 解析 stdout `D ` 行），协议行 7 处（`CASE/BEGIN/D/V/END/ERR`，`V ` 仅 1 处），逐字形态比对分支**静态未命中**（比对逻辑未逐行读完 ⇒ **未验证**）。

---

## §5 本轮明确「未做」的事（防止被读成做过了）

1. **第 1 条类型×形态取证矩阵：完全未做。** 未起 MATLAB、未起任何 exe、未取任何截图/原文。原因是形态矩阵必须绑 build3 的 exe，现在跑旧 exe 得到的形态会被覆盖作废。
2. **第 3 条分批建议：未做**（依赖第 1 条真值）。
3. **未做实现判断**：未评估该不该改、未给任何改法/优先级建议、未估算工作量。
4. **未改任何既有文件**：本文件为唯一新增产物；`crates\tl-commands\tests\engine_contract.rs` 未打开写入（`:229` 已按 leader 明令列为保护点）。
5. **`toolbox_compare.mjs` 的值比对逻辑本轮未逐行读完**（`:430`–`:700`），故其"不受影响"只能写成「静态检索未发现按 `ans = ` 字面量比对的分支」，**不构成结论**。

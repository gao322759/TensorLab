# TL-L5-BARE-CALL-HIR —— 只读取证（无括号函数名为何被当变量）

产物目录：`F:\软件开发\TensorLab\docs\review\2026-12-11-bare-call-hir\`
本单**未改任何源码、未开构建窗口**（Leader 明令默认只读）。采集时间：2026-12-11 03:00–03:03。
被测物：`docs\review\2026-12-09-l2-elfun-inv-inf\exe-frozen\tensorlab-E223E4F4.exe`（180,822,528 B / `E223E4F4154B69D2ABDE47D37308CA701D70166A78ACFAD5222F0C20B67E2396`）。

---

## 1. 七格实测（每格独立进程，`.out.bin`/`.err.bin` 已落 `probes\`）

| 格 | 脚本首行语义 | exit | stdout | stderr（剔 `[VM]` 后） |
|---|---|---|---|---|
| b1 | `p = prefdir;`（裸名，**toolbox 目录**中的 m） | **1** | 空 | `Error: undefined variable 'prefdir'` |
| b2 | `p = prefdir();`（带括号） | 0 | `B2_CLASS / char / 1 40` | 空 |
| b3 | `y = aux0args;`（裸名，**同目录** m） | 0 | `B3_VALUE / 42` | 空 |
| b4 | `p = localpref;`（裸名，**同目录** m，内容为 `prefdir.m` 改名副本） | 0 | `B4_CLASS / char` | 空 |
| b5 | `x = 1; disp(x);`（变量） | 0 | `B5_X / 1` | 空 |
| b6 | `sin = 3; disp(sin);`（变量**覆盖内置名**） | 0 | `B6_SIN / 3` | 空 |
| b7 | `p = pwd;`（裸名，**Rust 内置**） | 0 | `B7_CLASS / char` | 空 |

**b4 是区分实验**：`localpref.m` 与 `toolbox\iofun_prefdir\prefdir.m` **只差函数名一行**（文件 719 B），放同目录后裸名调用**成功**。
⇒ 缺陷**不是**「无括号就不能当调用」，而是「**该名字在降级期是否被认作函数**」；同目录认、toolbox 目录不认。

**b7 vs b1**：Rust 内置裸名可调用（`pwd` 成功），toolbox 的 `.m` 裸名被当变量（`prefdir` 失败）⇒ 缺口在 **`.m` 函数集合**，不在「裸标识符降级」这条路径本身。

**b5/b6**：裸标识符在**已有词法绑定**时仍取变量，`sin=3` 也能覆盖内置名 ⇒ 变量优先在词法层是成立的。

## 2. `ctx.rs:2490-2516` 逐行：哪一支吃掉了函数调用

`AstExpr::Ident(name, _)` 的降级顺序（`runmat-hir\src\lowering\ctx.rs:2472-2516`）：

1. `:2473` `binding_for_read(name)` —— **词法绑定最优先**（这就是 b5/b6 成立的位置）；
2. `:2475-2480` 常量目录（`pi`/`inf` 之类）；
3. `:2481-2493` 导入的静态属性；
4. **`:2494-2509` 裸名转零参调用**，条件是三者之一：`is_builtin(name)` / `resolve_scoped_function_name(name).is_some()` / `external_function_names.contains_key(name)`；
5. `:2510-2511` 工作区可见时退化为外部绑定（**静默当变量**）；
6. **`:2512-2516` 否则报 `undefined variable '<name>'`** ← **b1 命中的就是这一支**。

于是「吃掉」不是某一行的判断写反，而是 **`:2494` 那个集合漏了 toolbox 路径上的 `.m`**：
- `is_builtin` 只查 Rust 内置注册表 ⇒ `prefdir` 是 `toolbox\iofun_prefdir\prefdir.m`，查不到；
- `resolve_scoped_function_name`（`:530-551`）只看**本编译单元**的 `function_names` / 私有别名 ⇒ toolbox 文件不在其中；
- `external_function_names`（`:263`）= `context.bound_functions`，而 `bound_functions` 来自 `bytecode.function_registry.functions`（`runmat-core\src\session\compile.rs:1067/1169/1270`）⇒ 只有**被登记进注册表**的 `.m` 才算函数；b3/b4 成功正说明同目录 `.m` 进得了注册表，toolbox 目录的没进。

## 3. 回答两问

**Q1「哪些既有行为依赖『无括号 = 变量』？改成函数调用会不会反过来？」**
- 依赖方是 **b5/b6** 一类：裸标识符在**已有词法绑定**时取变量。它们在 `:2473` 就返回，**根本走不到 `:2494`**；顺序是「绑定 → 函数 → 工作区兜底」。
- 受影响集合 = **当前报 `undefined variable` 的那批名字**（b1 类）。它们今天**没有任何可用行为**可被破坏 —— 换句话说：修它不会把任何「现在对的东西」改错，只会把「现在报错的」变成「按 MATLAB 调用」。
- **未见反方向的依赖**：`sin=3`（b6）证明变量覆盖内置名的优先权仍在词法层，改 `.m` 函数集合动不到它。
- **未核（不许当结论）**：跨 workspace（非词法声明）的同名变量 —— 单文件探针构不出，需 REPL 连续两轮或 `assignin` 场景；此处**不宣称**已覆盖。

**Q2「`ctx.rs:2490-2516` 哪个分支吃掉了函数调用」**：`:2512-2516` 的 `undefined variable` 是**症状落点**；**根因在 `:2494` 的第三个条件集合不全**（toolbox `.m` 未进 `bound_functions`）。

## 4. 三种候选改法（**不选边，供 Leader 裁**）

| 案 | 改点 | 代价 / 风险 |
|---|---|---|
| 甲 | 扩大 `bound_functions` 灌入（让 toolbox 路径 `.m` 也登记） | 影响面在**装配层**（`compile.rs:1067/1169/1270` + `FunctionRegistry` 灌入点），可能改变函数解析优先级，牵动面最大但方向最正 |
| 乙 | 在 `:2512` 报错前增加「运行期再解析」的兜底调用 | 把载入期错误变成运行期调用，`try/catch` 可见性变化（原报告实测「载入期失败、catch 不到」会被改变），属**语义变更** |
| 丙 | 只改 `:2494`，让 `is_builtin` 之外再查一个「路径函数名集合」 | 需要新集合来源，等于把甲的装配工作挪到 HIR 层，两层都要动 |

**未追（明写，不当结论）**：`FunctionRegistry` 由谁灌入、toolbox 路径何时被扫描 —— 我只追到 `bytecode.bound_functions = function_registry.functions.clone()` 这一层，**再往上的装配点未读**。这是「是否足以动手」的缺口。

## 5. 结论

- **四档结论：`GO-WITH-RISK`**（仅就「定位」而言）—— 症状落点、根因分支、区分实验三者互相对上。
- **是否足以动手：否。** 缺 `bound_functions` 的装配点证据（第 4 节末），且三种改法牵动面差异极大、属行为/解析层判决，须 Leader 选案后另批。
- 本单**零源码改动、零窗口、零用例改动**。

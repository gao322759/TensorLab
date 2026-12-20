# TL-L2-FILENAME-FUNC-VISIBILITY 代码定位（只读，2026-12-09）

> **未改一行代码、未构建**。本文件回答 Leader 03:50 的四问，并含一处行号口径更正。
> 时刻与三元组均取自 `Get-Item` / `Get-FileHash`，无估算值。

## 1. 更正：`grep` 行号是 **0-based**

我 03:50 报的「`kernel-notes.md` 897–903 = 坑 62、904–910 = 坑 63」是 **`grep` 工具返回的 0-based 索引**，与 `read_file` / `ReadAllLines` 的 1-based 行号差 1。

- 我插入时刻的真实 1-based 行段：**坑 62 = 898–904、坑 63 = 905–911**。
- 现文件已被他人续写（`ReadAllLines` 共 918 行），按标题重定位：**坑 62 = 905–911、坑 63 = 912–918**（块仍在文件末尾）。
- 结论：**行段随他人追加漂移，交付方以「块标题文本」定位，不要以行号定位**。草稿已按标题重切：`.tmp\k13\census\kernel_notes_insert_62_63.md`（2,402 B / 14 行 / `803B32C85643D6825492382BEF3D0A751CA89C79BBA1FC29C0FD5E1B877DAB62`）。

## 2. Q1：注册点的确切位置（数据流四段，各自 file:line）

调用一条 m 函数名时，今天的可见性来自**四段**代码，缺一不可：

| # | 位置 | 干什么 | 是否比对文件名 |
|---|---|---|---|
| ① 目录扫描建索引 | `third_party\runmat\runmat-config\src\project\source_index.rs:296` `scan_source_dir`（`fs::read_dir` 在 `:304`）；入口 `runmat-core\src\session\compile.rs:511` `build_loose_source_index_async(parent)` | 枚举同目录所有 `.m`，每个文件产一条 `ProjectSourceFile` | **是**：`qualified_name` 由**文件 stem** 拼成（`source_index.rs:245` `file_stem()`、`:282` `qualified_segments.push(stem.to_string())`） |
| ② 兄弟文件并入编译 | `runmat-core\src\session\compile.rs:658` `compose_loose_project_async`，循环体 `:672-721`，`out.extend_body(...)` 在 `:711` | 把**每个**兄弟 `.m` 解析后，**把其 body 里所有 `function` 语句整段并入**同一个编译单元 | **否** —— 只有 package/class 文件才 `qualify_companion_functions`（`:706-709`）；普通 loose 文件的函数**保留声明名** |
| ③ 名字表建立 | `runmat-vm\src\bytecode\program.rs:137-156` `FunctionRegistry::new`，关键行 `:145` `names.entry(function.display_name.clone()).or_insert(id)` | 把**每个**函数的 `display_name` 都塞进 `names`（**不分主函数/local**），同名取最小 id | **否** |
| ④ 名字解析 | `program.rs:162` `resolve_name`（`names.get(name)`） | 调用/`feval`/`str2func` 最终都落到这里 | **否** |

**缺陷就在 ②③ 两段**：local 函数（如 `zb_dup.m` 里的 `fnA`）被并进编译单元，又在 ③ 里以**声明名**登记 ⇒ ④ 一查就命中。①已经用文件名命名了"文件级身份"，但 ②③ 从未把「只有文件名的最后一段等于首函数名」这一条落到函数级。

补充：已存在一条**唯一**的可见性裁决，但只处理"重复名取谁"：`compile.rs:360` `apply_function_precedence(&primary_function_names)`（`:933` 调用）—— 它把与主文件函数同名的 companion 函数丢弃，**不判断文件名**。

## 3. Q2：是否需要构建窗口 —— **需要**

- 上述四段全部在 `third_party\runmat\{runmat-config, runmat-core, runmat-vm}`，均为编译进二进制的 Rust crate；任何一处改动都必须 `cargo build` 产新 exe ⇒ **必须构建窗口**。
- 另：这三个 crate 属 **vendor patch** 范围 ⇒ 按既有纪律逐文件 `.before` 四元组 + `*.new` 原子替换；`xtask layers` 只 walk `crates`/`apps`，对本改动**不可见**（「无违规边」≠「无越层」，两句分开写）。
- 不需要构建的只有"取证/普查"类工作（本轮即是）。

## 4. Q3：五个接口的**实测**现状（冻结基线 exe `C6BAF980…`，干净最小布局 `g5c\`：只有 `zb_dup.m` = 主函数 `fnB` + local `fnA`）

命令：`<C6BAF980 exe> run zz_vis_probe.m`，cwd `.tmp\k13\g5c`，`Start-Process -PassThru` 采退出码 = **0**；stdout **210 B** / `167CF7C90489A9B906CC6FBA08CF6F4FA8B39F0BAFD976B4C58E5A7730E4344F`；stderr 15 B（仅 `[VM 9522.0 ms]`）/ `39DA469664F0A9B320285B10FE26459E3DBA4E18D2B0EDD0301668D5B05CF2A9`。

| 接口 | 实测 | MATLAB 语义 | 判 |
|---|---|---|---|
| `which('fnA')` | **`'fnA' not found.`** | not found（无 `fnA.m`） | **已一致** ✅ |
| `exist('fnA')` | **`0`** | `0` | **已一致** ✅ |
| `feval('fnA',3)` | **`503`** | `Undefined function 'fnA'` | **不一致** ❌ |
| `str2func('fnA')` 后调用 | **`503`** | `UndefinedFunction` | **不一致** ❌ |
| `nargin('fnA')` | `RunMat:TooManyInputs :: nargin takes 0 arguments` | `1`（fnA 有 1 个形参） | **TL 不支持字符串形态**（独立缺口，登记） |
| 直接调用 `fnA(3)` | `503`（g5b 已测） | `UndefinedFunction` | **不一致** ❌ |

**这条比"要不要新建两级"更关键：两级判据在 TL 里已经存在，而且互相矛盾**——
- 查询路径（`which` 实现在 `runmat-runtime\src\builtins\introspection\which.rs:251` `which_builtin`，`:282` 出 `not found`；`exist` 同族）：**按文件名/可见表**，行为已与 MATLAB 一致；
- 调用路径（直接调用 / `feval` / `str2func` → `resolve_name`）：**按 `names` 表（含 local）**。

⇒ 修法收敛为**一句话**：让调用路径使用与 `which`/`exist` 相同的可见性判据（`which` 说没有的名字，调用必须报错）。这比"新增两级结构"风险小得多，也不需要动 `FunctionId`/载荷。

## 5. Q4：要不要区分「可见函数」与「local 函数」两级

- **要区分，但不必新建数据结构**：`ProjectSourceFile` 已有文件级身份（`source_index.rs:19` `qualified_name` 由 stem 构成），`FunctionBytecode` 已有 `source_id`；缺的是"该函数是不是其文件的**首函数**"这一位。
- 建议的最小改动面（**未实施，仅设计**）：③ 段落表时，只有「函数是其文件的**首函数** 且 文件名 == 该函数名」才写入 `names`；local 只留在 `source_functions`（按 `source_id` 索引，供同文件内调用），不进 `names`。
- `which` 语义随后**自动对齐**（它已经在用文件名判据，不会再被 `names` 污染——前提是它不得改用 `names`）。
- 反例必须一起考虑：① `zb_dup.m`（文件名≠首函数名）连**首函数** `fnB` 也不应可见（MATLAB 下 `fnB` 亦 undefined）⇒ 判据是"文件名==首函数名"这一条，**不是**"首函数 vs local"这一条。② package/class（`+pkg` / `@cls`）走的是 `qualified_name` 含 `.` 的路径，**不能**用同一判据误伤。③ `.p` / MEX / 内建不走这条链。

## 6. 我漏算的现实成本：9 个探针的处置（Leader §2）

现状：这 9 个文件都是 `docs\review\` 下的一次性取证产物，**全部靠"按声明名注册"才能被调用**；修后它们一律不可按名调用（MATLAB 同样不可）。

| 文件 | 首函数 | 修后 | 处置建议 |
|---|---|---|---|
| `k13_probe_calls_user_fn.m` | `k13_probe_inner` | **失效**（它靠的正是 local 可外部调） | **唯一需要改布局的**：拆成脚本 `k13_probe_calls_user_fn.m` + 独立 `k13_probe_inner.m`（文件名=函数名），重跑 K13 取证时用新布局 |
| `pa_fnA.m` / `pa_fnB.m` | `fnA` / `fnB` | 失效 | 改为 `fnA.m` / `fnB.m`（若 pa 取证还要重跑）；否则标「修后作废」 |
| `mlv_driver.m` / `mlv2..4_driver.m` | `mlv_fmt`（4 个文件**同名不同体**） | 失效 | 4 个同族探针，保留 1 个改名 `mlv_fmt.m`，其余标「修后作废」并注明"同名不同体已由 K13-U3 登记" |
| `cell_myprobe.m` | `myprobe` | 失效 | 标「修后作废」（历史 cells 取证已完成） |
| `zaw2.m` | `ztry` | 失效 | 标「修后作废」（solver-zeroarg 取证已完成） |

- **未查项**：这 9 个文件是否仍被现有 `.ps1` / 用例单引用（未做引用扫描）。修前必须先扫一遍，**避免修完后某张单"跑不起来"却归因不清**。
- 机械判据（写进验收）：修后凡重跑取证，脚本**先断言** `which('<name>')` 命中文件，再调用；不命中即判「布局不合法」，不许当"实现有 bug"。

## 7. 环境坑（交 platform 进坑表，编号由 platform 给）

**PS 5.1 `Hashtable` 计数在本环境返回 1**：同一批脚本用 `$h = @{}; $h[$k] = 1` 累加 500+ 个不同键，`$h.Count` 打印 `1`；改用 `List` + `Sort-Object -Unique` 得 `542/521`（与逐文件样本相符）。`census1/3/4` 的 `PRIMARY_NAME_KINDS` 因此作废。**根因未定**（不排除本机 PS 版本/配置文件干预），故只登记"现象 + 规避方式（用 List 计数）+ 影响面（所有用 Hashtable 计数的脚本）"，不写成因结论。

## 8. 附：本轮另发现两处（非本单）

1. **TL 无 `lastwarn`**：在 `g5b`（含我放的 MATLAB 探针 `mlb_probe.m`，里面用 `lastwarn`）跑 TL 时直接 `Error: undefined variable 'lastwarn'`（`vis_stdout.txt` 0 B、`vis_stderr.txt` 87 B / `5F15E2D2FA78C259AE7F6CBBEA4817C212CA95EF7CD733E7CCFC65646DBFD9EB`、退出码 **1**）。说明 ② 段的"兄弟文件并入"会把**同目录任意 .m**拉进编译，连探针文件都算 ⇒ 布局污染是现实问题（与 K13-U1 同族）。MATLAB 有 `lastwarn`，故这是**行为缺口**，登记而非本单修。
2. `nargin('<name>')` 形态不支持（§4 表内），同属行为缺口。

## 9. 本文件三元组

- 采集：`Get-Item.Length` + `0x0A`/`0x0D` 计数 + `Get-FileHash -Algorithm SHA256`（口径 B）。
- 值见提交回复（本文件内不自我引用 sha，规则同 `REPORT.md` §15.12.3）。

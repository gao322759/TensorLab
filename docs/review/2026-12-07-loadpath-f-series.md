# TL-LOADPATH-F-SERIES 判别实验报告（F1/F2/F3/F4）

- 时间：2026-12-07 15:33–16:12（时间盒 20 分钟，实际 39 分钟，超时原因见"过程偏差"）
- exe：`target\debug\tensorlab.exe` sha256 `20C8F6614EF49DDD50E06783A4C128138061F7AB4048060451ACA69862BFB7DA`（全程未变，实验末复算确认）
- 全程 cwd = 仓库根 `F:\软件开发\TensorLab`；未起 cargo、未跑 runner 全量、未改任何仓库源码/用例
- 措辞状态：**归因中·未定论**

## 一、结论先行（一句话）

在同一字节的 .m、同一 exe、同一 cwd 下，`arguments` 带默认值的 toolbox 函数调用**是否失败只取决于"调用方脚本同级目录里有没有该函数的 .m 副本"**：有副本 ⇒ 成功；无副本 ⇒ 以 `Not enough input arguments.` 失败。**与实参个数无关**（2 实参、3 实参、5 实参全传都会失败），与 cwd 无关，不递归子目录。机制未收敛。

## 二、逐条实验（调用原文 / stdout / stderr / EXIT）

### F3 解析路径取证（在失败形态调用之前做）

`.tmp\fseries\f3_which.m`：
```
disp('--- which ---');
disp(which('simulannealbnd'));
disp('--- exist file ---');
disp(exist('simulannealbnd', 'file'));
```
EXIT=0
stdout：
```
--- which ---
\\?\F:\软件开发\TensorLab\toolbox\optim_batch\simulannealbnd.m
--- exist file ---
2
```
stderr：`[VM 12564.0 ms]`

对该返回路径做三件套：sha256 = `E6143D996FCD57EC05592AC1B95F62DEE71A078401D243F355645718C9216D17`，1806 B，与 `toolbox/optim_batch/simulannealbnd.m` **逐字相同**。
⇒ `which` 层面**解析到的就是仓库里那份文件**，H4"解析到旧副本"在**定位层面被排除**（但见第五节：定位与实际装载出现分裂）。
补充：`%LOCALAPPDATA%\TL`、`%LOCALAPPDATA%\TensorLab`、`%APPDATA%\runmat` 均无 m 级缓存（只有 gh/MinGit 工具包），仓库内无 `.tl`/`cache` 目录 ⇒ 未发现盘上字节码缓存证据。

### F2 三分实参（仓库根，三者都失败）

| 探针 | 调用原文 | EXIT | stdout | stderr |
|---|---|---|---|---|
| `f2a_three_args_empty_lb.m` | `disp(numel(simulannealbnd(fun, 0, [])));` | 1 | （空） | `Error: Not enough input arguments.` / `[VM 1036.0 ms]` / `Error: Not enough input arguments.` |
| `f2b_three_args_scalar_lb.m` | `disp(numel(simulannealbnd(fun, 0, 1)));` | 1 | （空） | 同上（`[VM 782.0 ms]`） |
| 早前 TRIAGE `(fun,0)` 复跑 `c1`/`c2` | `disp(numel(simulannealbnd(fun, 0)));` / `(fun, [])` / `(fun,[0;0])` | 1 | （空） | `Error: Not enough input arguments.`（`[VM 1085–1201 ms]`） |

⇒ F2 的"三种调用都失败"成立；但见下条：**F2 原本假设的"省略尾参"不是触发变量**。

### 追加对照 1：5 实参全传也会失败（推翻"仅省略尾参"前提）

`c3_five_args.m`：`disp(numel(simulannealbnd(fun, 0, [], [], [])));`
- 位于 `.tmp\fseries\` ⇒ **EXIT=1**，stdout 空，stderr `Error: Not enough input arguments.` / `[VM 954.0 ms]` / `Error: Not enough input arguments.`
- 同一份内容的 TRIAGE 旧文件 `.tmp\triage\r6_five_args_scalar.m`（content 与 c3 **完全相同**）复跑 ⇒ **EXIT=0**，stdout `1`，stderr `[VM 16250.0 ms]`

### 决定性 A/B（同内容、同 exe、同 cwd，唯一变量＝调用方目录）

```
Copy-Item .tmp\triage\r6_five_args_scalar.m .tmp\triage\zz_five.m
Copy-Item .tmp\triage\r6_five_args_scalar.m .tmp\fseries\c3b_five.m
```
| 脚本 | EXIT | stdout | stderr |
|---|---|---|---|
| `.tmp\triage\zz_five.m` | 0 | `1` | `[VM 17740.0 ms]` |
| `.tmp\fseries\c3b_five.m` | 1 | （空） | `Error: Not enough input arguments.` / `[VM 841.0 ms]` / 同上一行重复 |

新建空目录 `.tmp\fs2\zz_five.m`（同内容）⇒ EXIT=1 同错（`[VM 781.0 ms]`）⇒ 不是"fseries 目录特殊"，是"空/无副本目录"这一侧。

### 影子副本实验（把副本放到调用方同级目录）

```
Copy-Item toolbox\optim_batch\simulannealbnd.m .tmp\fs2\simulannealbnd.m   # sha E6143D99…6D17, 1806 B
```
| 脚本 | 有副本前 | 有副本后 |
|---|---|---|
| `.tmp\fs2\zz_five.m`（5 实参） | EXIT=1 同错 | **EXIT=0**，stdout `1`，stderr `[VM 8108.0 ms]` |
| `.tmp\fs2\t2.m`（2 实参 `(fun,0)`） | — | **EXIT=0**，stdout `1`，stderr `[VM 10518.0 ms]` |

### 递归排除

`.tmp\fs3\zz_five.m` + 只把副本放子目录 `.tmp\fs3\sub\simulannealbnd.m` ⇒ **EXIT=1** 同错（`[VM 622.0 ms]`）⇒ 只认**同级目录**，不递归。

### F1 普适性（另一个带 `arguments` 默认值的 toolbox 函数）

`f1_particleswarm_short.m`（仓库根，函数在 `toolbox/optim_batch/particleswarm.m`，默认值 `lb=[]/ub=[]/options=[]`）：
```
fun = @(x) sum(x.^2);
[a, b] = particleswarm(fun, 2);
disp(numel(a));
disp(b);
```
EXIT=1，wall 76.3 s，stdout 空，stderr：
```
Error: Not enough input arguments.
[VM 7520.0 ms]
Error: Not enough input arguments.
```
⇒ 失败不是 `simulannealbnd` 独有，**F1 普适性成立**（成因按本报告第三节归因）。

### 对照：无 `arguments` 默认值的 toolbox 包函数正常

`c5_nodefaults_control.m`（仓库根）：
```
disp(sicheat.erf_approx(0));
hz = sickh.hotzone();
disp(class(hz));
```
EXIT=0，stdout `0` / `struct`，stderr `[VM 887.0 ms]` ⇒ 加载层对**无默认值**函数在仓库根工作正常。

### F4 复证：**未取证**

F4 的判据（`0 vs 2` / `2 vs 3` 是否分别等于 `numel(x0)`=0/2）需要调用**成功**才能取维度数字；在当前条件下 2 实参调用全部失败，`f4a_rng1`/`f4b_rng7`/`f4c_norng`（`(fun,[0;0])`，分别 `rng(1)`/`rng(7)`/不加 rng）**三条全 EXIT=1 同错**（VM 762–1201 ms）。故"维度随随机流变不成立"这一结论在本轮**未获新证据**，旧负证据保留，不作新结论。

## 三、可复述的经验规则（empirical rule，非根因）

对 `arguments` 块带默认值的 toolbox 函数 F，脚本 S 位于目录 D 时：

- D 内**没有** `F.m` 副本 ⇒ 调用 F 时（无论传几个实参、无论 `which` 报的是哪个路径）以 `Error: Not enough input arguments.` 失败，EXIT=1，stdout 空；
- D 内有**字节相同**的 `F.m` 副本 ⇒ 同一调用成功；
- 只放子目录无效（不递归）；
- `which('F')` 在两种情形下**都返回** `\\?\F:\软件开发\TensorLab\toolbox\optim_batch\F.m`，`exist(F,'file')`=2；
- 无 `arguments` 默认值的函数不受影响。

即：**"函数定位"给出的答案与"实际调用时被装载的对象/元数据"在这条 registry 路径上出现分裂**，分裂点在 `arguments` 默认值填充阶段。具体是哪一段代码（registry 装载 vs path 装载、默认值 lowering、还是调用 ABI 未把已填默认值计入 arity）**未定论**。

## 四、对 TRIAGE 结论的修订

`2026-12-07-triage-simulanneal.md` 里"同一 sha 从仓库根失败 / 逐字复制到别处成功 / cwd=optim_batch 成功"三条观察，与本报告第三节规则**完全兼容**：那两处"成功"的共同点就是**调用方目录里恰好有同名 .m 文件**。因此 TRIAGE 的"缺陷在加载/缺省实参填充层"方向仍成立，但"省略尾参"这一形状描述**不准确**，应替换为"调用方同级目录无同名 .m 副本"。

同时更正一处旧观察：TRIAGE 记录的 `(fun,[])` → `minus …(dimension 1: 0 vs 2)` 在本轮四类目录（triage/fs2/fseries/sub）**均未复现**，现一律为 `Not enough input arguments.`。该差异**未收敛**，按未定论处理，不作为证据使用。

## 五、对 `TL-FULL-FROZEN-RERUN` 的实际影响（未定论，需一次真实验收）

- runner 生成的脚本名**就是** `<函数名>.m`，落在 `target\toolbox-tests\tl\`（现 459 个 .m）；
- 该目录里的 `simulannealbnd.m` 是 **8586 B 生成脚本**（sha `A258C18340C85501ABFF7AA12668AA181E8464AEECEA94B7D4A779E94BE70591`，mtime `2026-12-07 15:05:06`），**不是**函数副本；
- runner 生成的 case 调用用的是**满实参**形态：`simulannealbnd(fun,[0;0],[],[],[])`。

⇒ 若第三节规则按"是否存在同名**函数**文件"判定，则 runner 路径上既不满足"有函数副本"，其调用又是满实参，**结果不能靠推理断言**——必须一次真跑对照（同一 case 原文，分别在 `tl\` 与一个"放了函数副本"的同级目录各跑一遍）。本轮时间盒内未做。

## 六、风险与阻塞

1. **决策规则前提失效**：leader 规则里"F1 成立 ⇒ 省略尾参即失败属调用 ABI 面 ⇒ 本轮必修"的前提是"省略尾参"；实测 5 实参全传同样失败，触发变量是目录。是否仍算本轮必修需重新裁定。
2. **`\\?\` 前缀**：`which` 返回 extended-length 路径，未验证 registry 装载是否用这种前缀读文件、以及是否与普通路径装载走了不同分支。
3. **内存/构建窗口**：build1 仍在跑，本轮只用 exe/node 探针，未起 cargo。
4. **未取证清单**：H4 是否已由"which 报同路径+同 sha"完全排除（只能排除"定位到别的文件"，不能排除"按路径键的运行时元数据缓存"）；`tl\` 目录里与脚本同名的文件是否会被当成函数候选；`particleswarm` 满实参是否同样成功（本轮未跑成功态对照）。

## 七、建议（交 leader 裁）

- 不建议现在就按原规则开必修单——触发条件与规则前提不一致，且 runner 路径大概率不命中（未取证）。
- 建议单开一条**取证单**（不构建）：在同一目录下做"有/无函数副本"双跑，覆盖 `simulannealbnd` 的 7 条真实 case 原文 + `particleswarm` 1 条，给出 EXIT/stdout 原文对照；据此再决定是否挂 `TL-FULL-FROZEN-RERUN` 前置。
- `TL-L5-RUN-PATH-STALE-SLOT` 期间未动，符合 leader 冻结要求。

## 八、产物

- 探针与原始输出：`.tmp\fseries\`（f1/f2a/f2b/f3/f4a/f4b/f4c/c1/c2/c3/c3b/c4/c5 + 全部 `-out.txt`/`-err.txt`、A/B、影子、递归实验输出）、`.tmp\fs2\`、`.tmp\fs3\`、`.tmp\triage\zz_five.m`、`.tmp\triage\q_which.m`
- 本报告：`docs/review/2026-12-07-loadpath-f-series.md`

---

## 九、追加：解释「8 用例块在仓库根 PASS」的矛盾（leader 16:11 要求，16:14–16:36 实跑）

### 9.1 8 块脚本的实际存放目录

`Get-ChildItem .tmp\triage` 原文显示 8 用例块脚本是 `.tmp\triage\gen-simulannealbnd.m`（8620 B），其顶层**没有** `simulannealbnd.m`（只有 `wk\`、`wk2\` 两份子目录副本）。同目录顶层还有 `argsdef.m`(121 B)、`m2multi.m`(133 B) —— **两者都是带默认值的 `arguments` 函数文件**。

### 9.2 目录内容二分实验（每格：`.tmp\<dir>\zz_five.m`，内容逐字相同，cwd=仓库根，exe `20C8F661…B7DA`）

| 组 | 目录内附加文件 | 性质 | EXIT | stdout | stderr |
|---|---|---|---|---|---|
| t1 | 无 | 只有脚本 | 1 | （空） | `Error: Not enough input arguments.` / `[VM 1087.0 ms]` |
| t2 | `gen-simulannealbnd.m` | 另一份**脚本**（名字含 simulannealbnd） | 1 | （空） | 同上（`[VM 940.0 ms]`） |
| t3 | `argsdef.m` + `m2multi.m` | 带默认值的 `arguments` 函数 | **0** | `1` | `[VM 26858.0 ms]` |
| t4 | `sa_copy.m`（= 函数体逐字副本，**改名**） | 带默认值的 `arguments` 函数 | **0** | `1` | `[VM 13722.0 ms]` |
| t5 | `helper_f.m`（`function y=helper_f(x)`, 无 arguments） | 普通函数 | 1 | （空） | 同上（`[VM 3812.0 ms]`） |
| t6 | `h2.m`（有 `arguments` 块但**无默认值**） | arguments 无默认值函数 | 1 | （空） | 同上（`[VM 2239.0 ms]`） |
| t3′ | 同 t3 目录，脚本改为 **2 实参** `(fun,0)` | — | **0** | `1` | `[VM 57344.0 ms]` |

### 9.3 规则第二次收敛（仍属 empirical，机制未定论）

**调用方脚本同级目录中存在「带默认值（`name = expr`）的 `arguments` 函数文件」时，对 toolbox 带默认值函数的调用成功；否则失败。**
与文件名无关（t2 名字像但无默认值 → 失败；t4 改名副本 → 成功），与是否有普通函数/无默认值 arguments 函数无关（t5/t6 失败），与实参个数无关（t3 与 t3′ 分别 5 实参、2 实参都成功），不递归（`.tmp\fs3\sub` 无效）。

⇒ **8 用例块的 PASS 不构成矛盾**：它所在的 `.tmp\triage` 恰好含 `argsdef.m`/`m2multi.m`，满足上述前置条件；t3 就是把该条件最小化复刻。

### 9.4 仍未解释的一处（不得进结论、不得当证据）

TRIAGE 期（~15:0x）同样在 `.tmp\triage` 里，`r3_two_args_scalar.m`（2 实参）EXIT=1、8 块 boundary-1 `(fun,0)` ERR，但同一目录 `r6_five_args_scalar.m`（5 实参）EXIT=0。而现在该目录与 t3 目录的 2 实参都 EXIT=0。同一 exe sha、同一文件 sha、同一 cwd ⇒ **存在未识别的全局/时间相关状态**（候选：进程内首次解析顺序、目录扫描缓存、或当时目录里另有文件；均未取证）。因此"复跑命不命中"仍不能定论，需 leader 的 20 分钟取证单（runner 真实 case 原文 × 有/无前置条件目录）来定。

### 9.5 对决策的影响（与 leader 16:11 重裁一致）

> **【2026-12-07 17:0x 追加·影响面定论（leader 16:53 裁定三）】本条规则保留，但按「命中但仅 1 条 case、不影响整链口径」重述：**
>
> - **更正记录（不得删除、不得合并）**：`16:35` 我基于"双跑 E1/E2 都 EXIT=0、stdout 逐字相同"给出**误判「不命中」**；`16:52` 以"有附加格"补跑翻正为**「命中」**——同一份 runner case 脚本（`simulannealbnd.m`，8586 B / `A258C183…0591`）在无附加目录里 `boundary-4` 报 `Not enough input arguments.`，在放入 `argsdef.m`+`m2multi.m` 的目录里返回真实值（`V 1.0005740107052243` / `V 3.2948828971214079e-7`），两格各 3/3 稳定。误判原因：只看 normal-1/2/3（满实参多输出、不受影响）就下结论。
> - **影响面**：冻结复跑（脚本落 `target/toolbox-tests/tl/`、cwd=仓库根）**命中本规则**，但只打中 `simulannealbnd-boundary-4` **1 条 case**；normal-1/2/3、boundary-5/6、abnormal-7/8 两格一致，不受影响。判定路径 `:724→:729 verdict="FAIL"`（kind=boundary、`kernelLimit()` 不命中、`c.matlab===false`）。
> - **不挂 `TL-FULL-FROZEN-RERUN` 前置**（leader 16:53 裁定一）：它是"已知触发条件 + 已知正确值"的 1 条 FAIL；复跑 FAIL 明细须单列它、**不许进 known-case、不许混进"未知 FAIL"**，FAIL 总数写成可核形式「FAIL=1（其中 1 条为 boundary-4，已归因本规则）」。
> - 详见 `2026-12-07-rerun-impact-dualrun.md` §七。**顺序敏感性一句原样保留**：「只能证明固定目录内无法用进程内顺序翻转，不能证明无进程级污染。」；若该结论后续被推翻，必须回来更正复跑结论。

- 原规则"省略尾参即失败"作废，本报告第二节的 F2 表格保留为实测原文，但**不作为判定依据**。
- 本缺陷**不挂** `TL-FULL-FROZEN-RERUN` 前置（规则边界未定，不能用未定论规则阻塞整链）。
- 已确认保留的有效结论：`which` 两种情形返回同一份 sha ⇒ 定位/缓存层排除；分裂点在"装载 + 参数绑定"。TRIAGE 旧观察 `(fun,[]) → minus 0 vs 2` 本轮未复现，按未定论处理。

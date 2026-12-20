# +sic* 依赖面静态审计（sic-dep-audit-01）

> **性质**：只读审计（toolbox/ 全树零修改），仅新增本文件。
> **审计时间**：2026-11-14。
> **内核**：RunMat 0.6.2（`tensorlab version` → `TensorLab 0.3.0 (kernel: RunMat 0.6.2)`）。（命令输出实录，2026-12-03 前；当前版本已升至 `0.7.0`，实录不改动）
> **覆盖**：7 个 `+sic*` 包 / **102 个 .m 文件** / **1722 个调用点** / 331 个去重符号。
> **可复跑**：审计脚本全文见附录 A，运行时冒烟脚本见附录 B。

## 0. 结论速览

1. **未解析符号 0 个**。`+sic*` 家族中不存在指向缺失符号的调用；初稿的 7 条平铺依赖均确有调用点（其中 1 条归属有误，见下条）。
2. **外部符号共 104 个**：内核内建 40、平铺工具箱 7、`+包` 命名空间 57（其中 **15 个被跨包调用，共 29 处调用点**）。
3. **初稿有 1 处归属错误**：`gmres` 实际只被 `+sicpvt/+transport/solve_species.m:214` 调用，**`params.m` 内没有任何 `gmres` 调用**（§5）。
4. **初稿遗漏了族内命名空间依赖**：17 个「调用包 × 被调函数」对。其中 **2 处是冻结包 `+sicpvt` 反向调用兄弟包 `+sicem`**，与「兄弟包可调 sicpvt、反向禁止」的约定冲突（§3.4）。该违规是**已存在事实**，本任务只读、不修改。
5. **白盒覆盖缺口**：`gmres`、`btri` 所在 `numerics_*` 包没有 `tests/toolbox_cases` 白盒用例；`sicpvt_calib_cost`、`sickh_*` 只有回归套件、无白盒用例（§7.1）。`fminsearch`、`fcdf` 白盒齐全。
6. 7 个平铺依赖全部通过**运行时冒烟**（按调用点真实签名调用，残差 1e-16 量级，§6）。

## 1. 审计范围与规模

统计口径：只统计 `.m` 文件；`+sicpvt` 目录内的 1 个 `.docx` 工艺包数据文件不属代码、不计入。

| 包 | .m 文件 | 说明 |
|---|---:|---|
| `+sicpvt` | 77 | 冻结主包；含 13 个 `+子包`（asymmetry/dcs/design/doc/doping/ffi/furnace/io/model/rsm/thermal/thermo/transport）+ 15 个顶层 `.m`（含 `SicPvtModel` 构造器）+ `examples/benchmark.m` 脚本 |
| `+sickh` | 11 | |
| `+sicheat` | 4 | |
| `+sicem` | 4 | |
| `+siclpe` | 3 | |
| `+sic3d` | 2 | |
| `+sicdef` | 1 | |
| **合计** | **102** | 与 `find toolbox/+sic* -name '*.m'` 的计数一致 |

备注：`+sicpvt/examples/benchmark.m` 是脚本（无 `function` 头，且 `examples/` 不带 `+` 前缀、不构成子包），仍纳入扫描：3 个调用点、外部符号 2 个（`error` 内建 + `sicpvt.benchmark`）。

## 2. 方法与判定口径

### 2.1 五步流程

1. 递归枚举 7 个包树下全部 `.m`，按 `+dir` 链推导每个文件的命名空间全名（`+sicpvt/+thermo/params.m` → `sicpvt.thermo.params`）。
2. **词法剥离**：一次性去掉注释（`%`，含块注释外的行内注释）、字符串字面量（`'...'` / `"..."`，双写引号转义）、续行（`...`）。字符串内的 `(`、注释里的示例调用不再产生调用点。转置 `'` 与字符串起始 `'` 用「前一非空白字符是否为值结尾」区分。
3. **变量名屏蔽**：汇总每个文件的已赋值名（`x =`、`x(i) =`、`c{k} =`、`[a,b] =`、`for x =`、`function` 的形参与返回值、`arguments` 块成员），用于剔除 `x(i)`、`opts.field` 这类索引/字段访问。
4. **调用点提取**：匹配「标识符（可点链）后接 `(`」，跳过 `@(` 匿名函数头与 `if/for/while/switch/catch/function/...` 关键字。
5. **符号解析与分类**（见 2.2），随后用内核 `exist()` 与零参调用行为做二次验证。

### 2.2 分类定义

| 类别 | 判定 | 本报告记号 |
|---|---|---|
| (a) 内核内建 | `exist(name)` = 5；或 `exist`=0 但零参调用不抛 `RunMat:UndefinedFunction`（`abs` / `struct` / `zeros` 属后者） | **B** |
| (b) toolbox 平铺包函数 | `toolbox/<dir>/<name>.m`，`<dir>` 不含 `+`；`exist`=2 | **T** |
| (c) `+包` 命名空间函数 | 点链最长前缀落在 `+pkg` 目录链，且末段命中该目录下的 `.m` | **N** |
| (d) 未解析（潜在缺口） | 点链无法落到任何包文件，或单段名 `exist`=0 且零参调用抛 `RunMat:UndefinedFunction` | **U** |
| （不计入外部依赖） | 同文件局部子函数（**local**）、变量索引/字段访问（**field**） | — |

判定权威顺序：**磁盘上的定义文件 > `exist()`**。`exist()` 只作佐证，用于 (a)/(d) 的区分。

### 2.3 误报排除规则（实测校验）

- `p.species.M(sp)`、`data.P_mbar(1)`、`g.z(i)` 这类「结构体字段 + 索引」被归入 field，不计外部符号（共 140 个去重符号落入此类）。
- 注释中的示例被正确剔除。例：`+sicpvt/+furnace/wall_profile.m:4` 的文档行 `%   OUT = sicpvt.furnace.wall_profile(MODEL) ...` 未被计入调用（用朴素正则会误报该文件自调用）。
- 匿名函数 `fun = @(t) sicpvt_calib_cost(t, data, p);` 中的 `@(` 不产生名为空/`@` 的假调用，`sicpvt_calib_cost` 仍作为真实引用被保留。

### 2.4 方法边界（已逐条验证为零影响）

| 盲区 | 检查结果 |
|---|---|
| `feval` / `str2func` / `eval` / `evalin` 动态派发 | 全树 **0 处**（四个名字逐一 grep `toolbox/+sic*`，均无匹配） |
| 跨行断开的调用（函数名后换行接 `(`） | 全树 **0 处**（仅 `+sicpvt/+model/benchmark.m:42-43` 有逻辑表达式跨行，非调用） |
| 方法调用 `obj.method(...)` | 全树 **无 `classdef`**（`grep -rln "^classdef" toolbox/` 无匹配），对象均为 struct |
| 句柄数组 `f{k}(...)`、`struct.field(...)` | 由变量名屏蔽归入 field |

## 3. 依赖矩阵（包 × 被调用外部符号）

### 3.1 汇总

| 包 | .m 文件 | 调用点 | 外部符号(去重) | (a) 内核内建 | (b) 平铺工具箱 | (c) 同包命名空间 | (c) 跨包出边 |
|---|---:|---:|---:|---:|---:|---:|---:|
| `+sicpvt` | 77 | 1184 | 90 | 37 | 5 | 46 | 2 |
| `+sicheat` | 4 | 37 | 11 | 8 | 0 | 2 | 1 |
| `+sicem` | 4 | 161 | 15 | 12 | 0 | 1 | 2 |
| `+sickh` | 11 | 210 | 30 | 21 | 2 | 0 | 7 |
| `+sicdef` | 1 | 40 | 11 | 11 | 0 | 0 | 0 |
| `+sic3d` | 2 | 71 | 16 | 12 | 0 | 0 | 4 |
| `+siclpe` | 3 | 19 | 6 | 4 | 0 | 1 | 1 |
| **合计** | **102** | **1722** | — | 40 | 7 | 50 | 17 |


「跨包出边」= (调用包, 被调函数) 去重对；族内（同包内命名空间调用）单列，不算外部依赖。

### 3.2 类别 (a)：RunMat 内核内建（40 个）

内核提供，随 RunMat 0.6.2 版本冻结；`+sic*` 对其只依赖公开语义，不依赖实现。

| 内建符号 | 使用包 |
|---|---|
| `abs` | sicpvt, sicheat, sicem, sickh, sicdef, sic3d |
| `any` | sicpvt |
| `atan` | sickh |
| `cell` | sicpvt, sickh |
| `char` | sicpvt |
| `cos` | sicpvt, sic3d |
| `error` | sicpvt, sicheat, sicem, siclpe |
| `exp` | sicpvt, sicheat, sickh, sicdef, siclpe |
| `fclose` | sicpvt, sickh |
| `fieldnames` | sicpvt, sickh |
| `fileread` | sicpvt, sickh |
| `find` | sicpvt |
| `floor` | sicpvt |
| `fopen` | sicpvt, sickh |
| `fprintf` | sicpvt, sickh |
| `gradient` | sicpvt |
| `isempty` | sicpvt, sicheat, sicem, sickh, sicdef, sic3d, siclpe |
| `isfield` | sicpvt, sicem, sickh, sicdef, sic3d |
| `isfinite` | sicpvt, sickh |
| `jsondecode` | sicpvt, sickh |
| `jsonencode` | sicpvt, sickh |
| `log` | sicpvt |
| `max` | sicpvt, sicheat, sicem, sicdef, sic3d |
| `mean` | sicpvt, sickh |
| `min` | sicpvt, sicdef, sic3d |
| `mod` | sicpvt |
| `numel` | sicpvt, sicem, sickh, sicdef, sic3d |
| `ones` | sicpvt, sicdef, sic3d |
| `repmat` | sicpvt |
| `reshape` | sicpvt, sickh |
| `round` | sicem |
| `save` | sicpvt |
| `sin` | sic3d |
| `size` | sicpvt, sicem |
| `sprintf` | sicpvt |
| `sqrt` | sicpvt, sicheat, sicem, sickh, sicdef |
| `strcmp` | sicpvt, sicheat, sickh, sicdef |
| `struct` | sicpvt, sicheat, sicem, sickh, sicdef, sic3d, siclpe |
| `sum` | sicpvt, sicem, sic3d |
| `zeros` | sicpvt, sicem, sickh, sic3d |


`exist()` 对这 3 个返回 0，但运行时可调用（已零参探测 + 冒烟验证）：`abs`、`struct`、`zeros`。故它们计入内建而非缺口。

### 3.3 类别 (b)：toolbox 平铺包依赖（7 个，全部被唯一调用点使用）

| 符号 | 定义文件 | 调用包 | 调用点 |
|---|---|---|---|
| `btri` | `toolbox/numerics_btri/btri.m` | sicpvt | `+sicpvt/+transport/solve_species.m:189` |
| `fcdf` | `toolbox/stats_pdf/fcdf.m` | sicpvt | `+sicpvt/+rsm/rsmfit.m:41` |
| `fminsearch` | `toolbox/optimization/fminsearch.m` | sicpvt | `+sicpvt/+model/calibrate.m:36` |
| `gmres` | `toolbox/numerics_gmres/gmres.m` | sicpvt | `+sicpvt/+transport/solve_species.m:214` |
| `sickh_file_exists` | `toolbox/sickh_tools/sickh_file_exists.m` | sickh | `+sickh/manifest.m:91` |
| `sickh_redact_walk` | `toolbox/sickh_tools/sickh_redact_walk.m` | sickh | `+sickh/redact.m:32` |
| `sicpvt_calib_cost` | `toolbox/sicpvt_tools/calib_cost/sicpvt_calib_cost.m` | sicpvt | `+sicpvt/+model/calibrate.m:35` |


补充：`btri` 返回**行形状**解向量（实现注释 K27：1-D range 读取归一为行）；调用方 `solve_species.m:189` 用 `reshape(xs, nr, nz)` 消费，形状差异不影响正确性。若日后改 `btri` 的返回形状，必须同步检查该 reshape。

### 3.4 类别 (c)：跨包命名空间依赖（17 对 / 29 处调用点 / 15 个被调函数）

| 被调函数 | 调用包 | 调用点 |
|---|---|---|
| `sicdef.defect_map` | sickh | `+sickh/defect.m:21` |
| `sicem.eddy_axisym` | sicpvt | `+sicpvt/+furnace/wall_profile.m:72` |
| `sicem.induction_power` | sicpvt | `+sicpvt/+furnace/wall_profile.m:76` |
| `sicpvt.SicPvtModel` | sickh | `+sickh/manifest.m:35` |
| `sicpvt.asymmetry.solve` | sic3d | `+sic3d/solve.m:164` |
| `sicpvt.doping.classify` | sickh | `+sickh/resistivity.m:39` |
| `sicpvt.doping.nitrogen` | sickh | `+sickh/resistivity.m:38` |
| `sicpvt.furnace.material` | sicem | `+sicem/eddy_axisym.m:71`<br>`+sicem/induction_power.m:28` |
| `sicpvt.model.merge_params` | sic3d | `+sic3d/solve.m:160`<br>`+sic3d/solve.m:203`<br>`+sic3d/solve.m:208` |
| `sicpvt.params` | sicheat, sicem, siclpe | `+sicheat/case_depth.m:19`<br>`+sicheat/diffusivity.m:22`<br>`+sicheat/profile.m:29`<br>`+sicem/eddy_axisym.m:49`<br>`+sicem/heater_electrical.m:21`<br>`+sicem/induction_power.m:22`<br>`+siclpe/growth.m:25`<br>`+siclpe/nitrogen.m:14`<br>`+siclpe/solubility.m:14` |
| `sicpvt.set_grid` | sic3d | `+sic3d/solve.m:205`<br>`+sic3d/solve.m:210` |
| `sicpvt.solve` | sic3d | `+sic3d/solve.m:206`<br>`+sic3d/solve.m:211` |
| `sicpvt.thermal.solve_heat` | sickh | `+sickh/cooling.m:98` |
| `sicpvt.thermal.stress_thin_disk` | sickh | `+sickh/cooling.m:101` |
| `sicpvt.transport.make_grid` | sickh | `+sickh/apply_hotzone.m:38`<br>`+sickh/cooling.m:96` |


**方向性判定（与「兄弟包可调 sicpvt、反向禁止」约定对照）**：

- 合规：`+sicheat`、`+sicem`、`+siclpe`、`+sic3d`、`+sickh` → `+sicpvt`。
- 合规：`+sickh` → `+sicdef`（二者均非冻结包）。
- **违规（现存）**：`+sicpvt` → `+sicem`，2 处：
  - `+sicpvt/+furnace/wall_profile.m:72` → `sicem.eddy_axisym(p, struct('nr',...,'nz',...))`（受 `p.furnace.coil.em_source == 'fem'` 门控）
  - `+sicpvt/+furnace/wall_profile.m:76` → `sicem.induction_power(p, hz)`

  含义：**`+sicem` 的这两个入口已被冻结包调用，其函数名/参数表事实上被冻结**；推进 `+sicem` 时不得改签名，否则冻结包 `+sicpvt` 的 `em_source='fem'` 分支与感应加热分支将失效。本任务只读，不做修正（记录为技术债）。

### 3.5 族内命名空间调用（非外部依赖，仅供冻结面参考）

50 个符号的调用发生在同包内部（如 `sicpvt.params` 被 `+sicpvt/+doc/generate.m`、`+sicpvt/+doping/*` 多处调用，`siclpe.solubility` 被 `+siclpe/growth.m:34-35` 调用）。这些不构成对外部通用包的依赖，但**任何跨包重构都会牵动冻结面**，故在附录 C 中逐文件列出。

## 4. 未解析符号清单（类别 (d)）

**结果：0 个。**

### 4.1 证据（104 个外部符号的探测统计）

| 探测结果 | 符号数 | 判定 |
|---|---:|---|
| `exist`=5（内核内建） | 37 | (a) 内建 |
| `exist`=0 但零参调用不报 `RunMat:UndefinedFunction` | 3（`abs`、`struct`、`zeros`） | (a) 内建（`exist` 未登记） |
| `exist`=2（文件在搜索路径上） | 63（7 平铺 + 56 命名空间） | (b)/(c) |
| `exist`=8（异常码） | 1（`sicpvt.model.SicPvtModel`） | (c)；见 4.2 |
| `exist`=0 且抛 `RunMat:UndefinedFunction` | **0** | — |

### 4.2 `exist`=8 的异常记录

`sicpvt.model.SicPvtModel` 的 `exist()` 返回 **8**（RunMat 未文档化的码位），而同内容的 `sicpvt.SicPvtModel` 返回 2。二者均为普通函数（`grep '^classdef'` 无匹配），实测构造正常：

```
CTOR	model	struct	10.
CTOR	public	struct	10.
```

判定：不影响依赖面结论；仅记录为内核 `exist()` 行为不一致，供内核侧跟进。

### 4.3 复跑复核方式

```
node <审计脚本> --json audit.json      # 输出 unresolved 列表，应为空
```

若某符号可疑（`exist`=0），脚本自动追加零参调用行为探测，只有错误标识为 `RunMat:UndefinedFunction` 才判为缺口——避免把 `abs`/`zeros`/`struct` 这类 `exist` 未登记的内建误报成缺口（这是本审计最主要的误报源，初版脚本曾据此产生 162 条假缺口）。

## 5. 与已知初稿清单的差异

初稿清单：`gmres←params.m/solve_species.m`、`btri←solve_species.m`、`fminsearch←calibrate.m`、`fcdf←rsmfit.m`、`sicpvt_calib_cost←calibrate.m`、`sickh_file_exists←manifest.m`、`sickh_redact_walk←redact.m`。

| 初稿条目 | 核对结果 | 证据 |
|---|---|---|
| `gmres ← params.m / solve_species.m` | **部分不成立**：仅 `+sicpvt/+transport/solve_species.m:214` | `params.m` 全文 3 行、唯一调用为 `sicpvt.thermo.params()`；全树 `gmres(` 仅 1 处 |
| `btri ← solve_species.m` | 成立 | `+sicpvt/+transport/solve_species.m:189` |
| `fminsearch ← calibrate.m` | 成立 | `+sicpvt/+model/calibrate.m:36` |
| `fcdf ← rsmfit.m` | 成立 | `+sicpvt/+rsm/rsmfit.m:41`（`1 - fcdf(F, dfm, dfe)`） |
| `sicpvt_calib_cost ← calibrate.m` | 成立 | `+sicpvt/+model/calibrate.m:35`（以 `@(t)` 匿名函数引用，行内无直接 `(` 调用形式） |
| `sickh_file_exists ← manifest.m` | 成立 | `+sickh/manifest.m:91` |
| `sickh_redact_walk ← redact.m` | 成立 | `+sickh/redact.m:32` |

**初稿的缺口（本次补全）**：

1. 初稿只覆盖「平铺通用包」依赖，完全未记录 **17 对族内命名空间依赖**（§3.4），其中包含 2 处 `+sicpvt → +sicem` 反向依赖。
2. 初稿未记录 `+sickh → +sicdef`（`sicdef.defect_map`，`+sickh/defect.m:21`）。
3. 初稿把 `gmres` 归到 `params.m` 是**间接链误判**：`params.m` → `sicpvt.thermo.params()`，与 `gmres` 无关；真正的调用者只有 `solve_species.m`。
4. `gmres`/`btri` 位于同一函数（`solve_species`）的两个互斥分支，由 `p.transport.linear_solver`（`'gmres'` / `'btri'` / 默认稠密 `A\b`）选择；初稿未记录该开关，白名单据此应同时保留两者。

## 6. 运行时冒烟验证（7 个平铺依赖全部可调用）

按调用点的真实签名直接调用，实测输出：

| 依赖 | 调用签名 | 冒烟输入 | 实测结果 |
|---|---|---|---|
| `gmres` | `[x,flag,relres,iter]=gmres(A,b,rst,gtol,mit,x0)` | 20×20 三对角 SPD | 残差 `4.44e-16` |
| `btri` | `x=btri(A,b,nb)` | 12×12 块三对角（q=3,nb=4） | 残差 `2.22e-16`（`reshape` 后） |
| `fcdf` | `p=fcdf(x,d1,d2)` | `fcdf(1,1,1)`（柯西，解析值 0.5） | `0.5` |
| `fminsearch` | `[x,fval]=fminsearch(fun,x0)` | Rosenbrock | 与 `[1;1]` 偏差 `2.39e-10` |
| `sicpvt_calib_cost` | `sse=sicpvt_calib_cost(theta,data,p)` | `theta0=[log(alpha),log(wall.k(1))]`，3 组炉次数据 | `0.00825`（有限标量） |
| `sickh_file_exists` | `tf=sickh_file_exists(path)` | 存在 / 不存在两种 | `1` / `0` |
| `sickh_redact_walk` | `[s,n]=sickh_redact_walk(s,keys)` | 嵌套 struct + `price_cny` 键 | `n=1`，值变为 `<REDACTED>` |

## 7. 结论：`+sic*` 家族依赖的通用包白名单与白盒覆盖状态

### 7.1 平铺通用包白名单（7 个符号 / 6 个包目录）

「白盒」= `tests/toolbox_cases/<分类>.json` 是否含该函数的 3 正常 + 2 临界 + 2 异常用例（AGENTS.md §五）。「回归套件」= `tests/sicpvt`、`tests/sickh` 下的脚本级覆盖。

| 符号 | 提供包 | 依赖调用点 | 白盒用例 | 回归套件 | 冻结判定 |
|---|---|---|---|---|---|
| `gmres` | `toolbox/numerics_gmres/` | `+sicpvt/+transport/solve_species.m:214` | ⬜ **无** | `tests/sicpvt/stage17_sparse.m`、`benchmark_gsd300*.m` | ⚠ 改实现前须先补白盒 |
| `btri` | `toolbox/numerics_btri/` | `+sicpvt/+transport/solve_species.m:189` | ⬜ **无** | `tests/sicpvt/stage17_sparse.m`、`probe_btri_x.m` | ⚠ 同上；且返回形状被调用方 `reshape` 依赖 |
| `fminsearch` | `toolbox/optimization/` | `+sicpvt/+model/calibrate.m:36` | ✅ 7 例（`optimization.json`） | `tests/sicpvt/stage7_calibrate*.m` | ✅ 可推进 |
| `fcdf` | `toolbox/stats_pdf/` | `+sicpvt/+rsm/rsmfit.m:41` | ✅ 7 例（`stats.json`） | `tests/sicpvt/stage5_doe.m`（经 `rsmfit`） | ✅ 可推进 |
| `sicpvt_calib_cost` | `toolbox/sicpvt_tools/calib_cost/` | `+sicpvt/+model/calibrate.m:35` | ⬜ **无** | `tests/sicpvt/stage7_calibrate*.m`（间接） | ⚠ 与 `+sicpvt` 同源，推进前须补白盒 |
| `sickh_file_exists` | `toolbox/sickh_tools/` | `+sickh/manifest.m:91` | ⬜ **无** | `tests/sickh/k0_manifest.m`（经 `sickh.manifest` 间接） | ⚠ 该函数自述「`exist()` 不可靠（gaps K9）」故用 `fileread` 探测；补白盒后可独立推进 |
| `sickh_redact_walk` | `toolbox/sickh_tools/` | `+sickh/redact.m:32` | ⬜ **无** | 无直接用例：`tests/sickh/k2_redact.m` 因 K33 阻塞改为**内联等价 walk**；本报告冒烟直接调用该函数成功（§6） | ⚠ 与 `sickh.redact` 语义耦合（3 层上限、幂等），改动需同步 |

未进入依赖面但同目录存在：`numerics_pcg/pcg.m`、`sickh_tools/sickh_gate.m`（0 字节空文件）、`sickh_tools/sickh_is_sensitive.m`、`sicpvt_tools/*`（bayesopt/bo_obj/gpfit/gppredict/nsga2）——`+sic*` 家族**未调用**它们，属独立推进候选。

> **处置（2026-12-03，原文保留不改）**：上列 `sickh_tools/sickh_gate.m`（0 字节空文件）与 `+sicpvt/+model/jsenc_test2.m` **已不在工作树**（`ls` 均报 `No such file or directory`）。核验口径与结论：
> - 删的是空壳不是实现：同名函数实现另存 `tests/sickh/sickh_gate.m`（168 行），被 `tests/sickh/k9_release_gate.m:62,80,100,107,113,119` 共 6 处调用；被删的 `toolbox/sickh_tools/sickh_gate.m` 是 0 字节文件，无函数体。
> - 路径串未被代码引用：`grep -rln "sickh_tools/sickh_gate" toolbox crates apps tests tools` → 空；`grep -rln "jsenc_test2" toolbox crates apps tests tools` → 空。
> - 副本位置：`.tmp/benchF/sickh_tools/sickh_gate.m`（0 字节）、`.tmp/rotest/toolbox/sickh_tools/sickh_gate.m`（0 字节）、`.tmp/benchF/+sicpvt/+model/jsenc_test2.m`（47 字节）。
> - 未在本容器实跑 `tests/sickh/k9_release_gate.m`（无 matlab/octave），故只声明「路径串无引用、实现另有其文件」，**不声明**「测试已验证通过」。

### 7.2 类别 (a) 白名单

40 个内核内建（§3.2）由 RunMat 0.6.2 提供，不属本仓库维护的 m-script 资产；其可用性随内核版本冻结，`+sic*` 只依赖公开语义。

### 7.3 按包推进的策略含义

- **可独立推进（无被冻结包调用）**：`+sicdef`（1 文件，零外部包依赖，仅用内建）、`+sicheat`、`+siclpe`（各只依赖 `sicpvt.params`，属「合法方向」）。
- **可推进但签名被冻结**：`+sicem`（`eddy_axisym`、`induction_power` 被冻结包 `+sicpvt` 调用）、`+sic3d`（依赖 `sicpvt.{solve,set_grid,model.merge_params,asymmetry.solve}` 的相对稳定入口）、`+sickh`（依赖 6 个 `+sicpvt` 入口 + 1 个 `+sicdef` 入口）。
- **不建议推进**：`+sicpvt` 本身（已冻结，且存在反向依赖技术债）。

### 7.4 风险登记

| 风险 | 触发条件 | 影响 |
|---|---|---|
| `+sicpvt → +sicem` 反向依赖 | 修改 `sicem.eddy_axisym` / `sicem.induction_power` 签名 | 冻结包 FEM 线圈 / 感应加热分支失效 |
| `numerics_*` 无白盒 | 优化 `gmres`/`btri` | 稀疏求解路径回归无自动化拦截（仅 stage17 脚本级） |
| `btri` 行形状返回 | 任一侧「修正」返回值形状 | `solve_species.m:189` 的 `reshape` 语义改变 |
| `sickh_tools/sickh_gate.m` 为空文件 | 被调用 | 0 字节文件在搜索路径上会遮蔽同名实现；本家族当前未调用，无影响 |

> **处置（2026-12-03，原文保留不改）**：上表末行风险已消解——`toolbox/sickh_tools/sickh_gate.m`（0 字节空文件）**已不在工作树**（副本仅存 `.tmp/benchF/`、`.tmp/rotest/`）；同名函数实现另存 `tests/sickh/sickh_gate.m`（168 行，被 `tests/sickh/k9_release_gate.m` 6 处调用），空壳遮蔽路径的风险不再存在。风险条目保留为历史记录，未删除。核验明细见 §7.1 末段。

## 8. 复跑方式

前置：`target/debug/tensorlab.exe` 可用（`cargo build -p tl-cli -j 2`；本仓库 `.cargo/config.toml` 把 `target-dir` 重定向到仓库外共享目录，脚本会自动从该配置解析路径）。

```
# 1) 静态审计（在仓库根执行，脚本见附录 A）
node sic_dep_audit.mjs --json audit.json
# 预期：unresolved = 0，totalFiles = 102，totalCalls = 1722，distinctChains = 331

# 2) 运行时冒烟（脚本见附录 B）
TL_TOOLBOX_DIR="$PWD/toolbox" target/debug/tensorlab.exe run smoke_deps.m
```

注意事项：

- 脚本强制 `TL_TOOLBOX_DIR=<仓库根>/toolbox`，否则二进制会回退到编译期路径，可能指向另一份源码树。
- 探测脚本写入系统临时目录（`os.tmpdir()`），不污染仓库；`--json` 输出也是唯一落盘物。
- 冒烟脚本首次运行有 ~2 分钟 JIT 编译开销，属正常。
- 审计只修改本文件；`toolbox/`、`crates/`、`apps/`、`Cargo.toml`、其它 `docs/` 文件一律未触碰。

### 8.1 构建环境实测注意（本机）

审计本身只读且不需要重新编译内核；若需重新生成 `tensorlab.exe`（例如二进制缺失），本机实测有两个环境坑：

1. **共享 target-dir 锁等待**：`.cargo/config.toml` 把 `target-dir` 重定向到仓库外的共享目录，多个 worker 并发构建时会出现长时间 `Blocking waiting for file lock on build directory`；需等持锁的 cargo 进程退出（本次审计期间观察到多个残留 cargo 进程长期持锁且无进展）。
2. **cmake 生成器不匹配**：全新 target-dir 下 `hdf5-metno-src v0.10.4` 的 build script 会报 `CMake Error: Could not create named generator Visual Studio 18 2026` —— PATH 上的 cmake 3.31.0-rc1 不认识本机 VS 2026 的生成器名。可用 VS 自带的 cmake 绕过（不改动仓库任何文件）：

```
CMAKE="<VS>/Common7/IDE/CommonExtensions/Microsoft/CMake/CMake/bin/cmake.exe" \
  cargo build -p tl-cli -j 2
```

以上两点与本次审计结论无关（审计不依赖新构建），记录在此只为让复跑者少踩坑。

## 附录 A：审计脚本全文（可复跑）

保存为仓库根下任意 `.mjs`（例如 `sic_dep_audit.mjs`），`node sic_dep_audit.mjs --json audit.json` 运行。仅用 Node 内置模块。

```javascript
#!/usr/bin/env node
// sic_dep_audit.mjs — +sic* 家族只读静态依赖审计（可复跑）
// 用法：在仓库根执行  node sic_dep_audit.mjs [--json out.json]
// 依赖：仅 Node 内置模块；内核探测通过 target/debug/tensorlab.exe（可选，缺失时跳过 exist 探测）

import { readdirSync, readFileSync, writeFileSync, existsSync, mkdtempSync } from 'node:fs';
import { join, relative, basename } from 'node:path';
import { tmpdir } from 'node:os';
import { execFileSync } from 'node:child_process';

const ROOT = process.cwd();
const TOOLBOX = join(ROOT, 'toolbox');
const PKGS = ['sicpvt', 'sicheat', 'sicem', 'sickh', 'sicdef', 'sic3d', 'siclpe'];

const KEYWORDS = new Set([
  'if', 'elseif', 'else', 'while', 'for', 'switch', 'case', 'otherwise', 'catch',
  'function', 'end', 'return', 'break', 'continue', 'arguments', 'global', 'persistent',
]);

// ---------- 文件系统 ----------
function walk(dir, out = []) {
  for (const e of readdirSync(dir, { withFileTypes: true })) {
    if (e.name.startsWith('.')) continue;
    const p = join(dir, e.name);
    if (e.isDirectory()) walk(p, out);
    else if (e.name.endsWith('.m')) out.push(p);
  }
  return out;
}

// ---------- 词法剥离：字符串 + 注释 ----------
// 目的：避免 'text' 内的括号/标识符被误判为函数调用
function stripCode(src) {
  let out = '';
  let i = 0;
  const n = src.length;
  let inStr = null;
  while (i < n) {
    const c = src[i];
    if (inStr) {
      if (c === inStr) {
        if (src[i + 1] === inStr) { i += 2; continue; }   // 转义的双写引号
        inStr = null; i++; continue;
      }
      if (c === '\n') { inStr = null; out += '\n'; i++; continue; } // 未闭合串按行恢复
      i++; continue;
    }
    if (c === '%') { while (i < n && src[i] !== '\n') i++; continue; }
    if (c === '.' && src.startsWith('...', i)) { while (i < n && src[i] !== '\n') i++; continue; }
    if (c === "'") {
      // 转置 vs 字符串：前一非空白字符是值结尾则是转置
      let j = i - 1;
      while (j >= 0 && (src[j] === ' ' || src[j] === '\t')) j--;
      const prev = j >= 0 ? src[j] : '';
      if (prev && /[A-Za-z0-9_)\]}.']/.test(prev)) { out += c; i++; continue; }
      inStr = "'"; i++; continue;
    }
    if (c === '"') { inStr = '"'; i++; continue; }
    out += c; i++;
  }
  return out;
}

// ---------- 变量名（用于排除 x(i) 这类索引误报） ----------
function collectVars(code) {
  const vars = new Set();
  for (const m of code.matchAll(/^[ \t]*([A-Za-z]\w*)[ \t]*=(?!=)/gm)) vars.add(m[1]);
  // 索引赋值：x(i) = ... / c{k} = ...
  for (const m of code.matchAll(/^[ \t]*([A-Za-z]\w*)[ \t]*\([^)\n]*\)[ \t]*=(?!=)/gm)) vars.add(m[1]);
  for (const m of code.matchAll(/^[ \t]*([A-Za-z]\w*)[ \t]*\{[^}\n]*\}[ \t]*=(?!=)/gm)) vars.add(m[1]);
  for (const m of code.matchAll(/^[ \t]*\[([^\]\n]*)\][ \t]*=(?!=)/gm)) {
    for (const w of m[1].split(/[\s,]+/)) if (/^[A-Za-z]\w*$/.test(w)) vars.add(w);
  }
  for (const m of code.matchAll(/\bfor\s+([A-Za-z]\w*)\s*=/g)) vars.add(m[1]);
  for (const m of code.matchAll(/\bfor\s+\(?\s*([A-Za-z]\w*)\s*=/g)) vars.add(m[1]);
  // function 行：输出与形参
  for (const m of code.matchAll(/^[ \t]*function\b([^\n]*)/gm)) {
    const head = m[1];
    const eq = head.indexOf('=');
    if (eq >= 0) {
      for (const w of head.slice(0, eq).replace(/[\[\]]/g, ' ').split(/[\s,]+/)) {
        if (/^[A-Za-z]\w*$/.test(w)) vars.add(w);
      }
    }
    const par = head.match(/\(([^)]*)\)/);
    if (par) {
      for (const w of par[1].split(',')) {
        const t = w.trim();
        if (/^[A-Za-z]\w*$/.test(t)) vars.add(t);
      }
    }
  }
  // arguments 块（name 或 name = default）
  const lines = code.split('\n');
  let inArgs = false;
  for (const line of lines) {
    if (/^[ \t]*arguments[ \t]*$/.test(line)) { inArgs = true; continue; }
    if (inArgs && /^[ \t]*end[ \t]*$/.test(line)) { inArgs = false; continue; }
    if (inArgs) {
      const m = line.match(/^[ \t]*([A-Za-z]\w*)/);
      if (m) vars.add(m[1]);
    }
  }
  return vars;
}

// ---------- 本文件定义的（主 + 子）函数 ----------
function collectFunctions(code) {
  const fns = [];
  for (const m of code.matchAll(/^[ \t]*function\b/gm)) {
    const rest = code.slice(m.index + m[0].length);
    const nl = rest.indexOf('\n');
    const line = nl >= 0 ? rest.slice(0, nl) : rest;
    const nameMatch = line.match(/(?:=\s*)?([A-Za-z]\w*)\s*(?:\(|$)/);
    if (nameMatch) fns.push(nameMatch[1]);
  }
  return fns;
}

// ---------- 调用点提取 ----------
function extractCalls(code) {
  const calls = [];
  const re = /(^|[^\w.\]@$'])([A-Za-z]\w*(?:\.[A-Za-z]\w*)*)[ \t]*\(/g;
  for (const m of code.matchAll(re)) {
    const chain = m[2];
    const seg0 = chain.split('.')[0];
    if (KEYWORDS.has(seg0)) continue;
    const lineNo = code.slice(0, m.index + m[1].length).split('\n').length;
    calls.push({ chain, seg0, line: lineNo });
  }
  return calls;
}

// ---------- 索引：包树 + 平铺工具箱 ----------
function buildIndex() {
  const allM = walk(TOOLBOX);
  const pkgDirs = new Set();      // 'sicpvt' / 'sicpvt.thermo'
  const pkgFiles = new Map();     // 'sicpvt.thermo.params' -> abs path
  const flatFiles = new Map();    // 'gmres' -> [abs paths]
  const subFns = new Map();       // abs path -> Set(local function names)

  for (const p of allM) {
    const rel = relative(TOOLBOX, p).split(/[\\/]/);
    const dirs = rel.slice(0, -1);
    const fn = basename(p, '.m');
    const code = stripCode(readFileSync(p, 'utf8'));
    subFns.set(p, new Set(collectFunctions(code)));
    if (dirs.some((d) => d.startsWith('+'))) {
      let chain = [];
      for (const d of dirs) chain.push(d.startsWith('+') ? d.slice(1) : d);
      // 记录每一级包目录
      let acc = [];
      for (const c of chain) { acc = [...acc, c]; pkgDirs.add(acc.join('.')); }
      pkgFiles.set([...chain, fn].join('.'), p);
    } else {
      if (!flatFiles.has(fn)) flatFiles.set(fn, []);
      flatFiles.get(fn).push(p);
    }
  }
  return { pkgDirs, pkgFiles, flatFiles, subFns };
}

// ---------- exist 探测（可选） ----------
// 说明：workspace 的 .cargo/config.toml 把 target-dir 重定向到仓库外的共享目录，
// 因此 exe 路径按「环境变量 TL_EXE → 本仓库 target/debug → cargo config 的
// build.target-dir」依次定位；探测时强制 TL_TOOLBOX_DIR 指向本仓库 toolbox，
// 避免二进制里编译期回退路径指向另一份源码树。
const CHAIN_UNRESOLVED = Symbol('unresolved');

function resolveExe() {
  if (process.env.TL_EXE && existsSync(process.env.TL_EXE)) return process.env.TL_EXE;
  const local = join(ROOT, 'target', 'debug', 'tensorlab.exe');
  if (existsSync(local)) return local;
  const cfg = join(ROOT, '.cargo', 'config.toml');
  if (existsSync(cfg)) {
    const m = readFileSync(cfg, 'utf8').match(/target-dir\s*=\s*"([^"]+)"/);
    if (m) {
      const p = join(m[1], 'debug', 'tensorlab.exe');
      if (existsSync(p)) return p;
    }
  }
  return null;
}

function probeExist(names) {
  const exe = resolveExe();
  if (!exe || names.length === 0) return null;
  const tmpDir = mkdtempSync(join(tmpdir(), 'sic-audit-'));
  const chunk = 200;
  const result = new Map();
  for (let i = 0; i < names.length; i += chunk) {
    const slice = names.slice(i, i + chunk);
    const script = [
      `names = {${slice.map((n) => `'${n}'`).join(', ')}};`,
      'for k = 1:numel(names)',
      '  v = exist(names{k});',
      "  fprintf('PROBE\\t%s\\t%d\\n', names{k}, v);",
      'end',
    ].join('\n');
    const tmp = join(tmpDir, `probe-${i}.m`);
    writeFileSync(tmp, script);
    let out = '';
    try {
      out = execFileSync(exe, ['run', tmp], {
        encoding: 'utf8',
        maxBuffer: 64 * 1024 * 1024,
        env: { ...process.env, TL_TOOLBOX_DIR: TOOLBOX },
      });
    } catch (err) {
      out = (err.stdout || '') + (err.stderr || '');
    }
    for (const line of out.split(/\r?\n/)) {
      const m = line.match(/^PROBE\t(\S+)\t(\d+)/);
      if (m) result.set(m[1], Number(m[2]));
    }
  }
  return result;
}

// exist() 对部分内核内建（abs / zeros / struct / nargin …）返回 0，因此对
// exist==0 的单段符号追加一次行为探测：零参调用，若错误标识为
// RunMat:UndefinedFunction 才是真缺口，否则说明符号存在（仅 exist 未登记）。
function probeCallable(names) {
  const exe = resolveExe();
  if (!exe || names.length === 0) return null;
  const tmpDir = mkdtempSync(join(tmpdir(), 'sic-audit-call-'));
  const result = new Map();
  for (const name of names) {
    const script = [
      'try',
      `  ${name}();`,
      `  fprintf('CALL\\t%s\\tOK\\n', '${name}');`,
      'catch err',
      "  if strcmp(err.identifier, 'RunMat:UndefinedFunction')",
      `    fprintf('CALL\\t%s\\tMISSING\\n', '${name}');`,
      '  else',
      `    fprintf('CALL\\t%s\\tEXISTS\\n', '${name}');`,
      '  end',
      'end',
    ].join('\n');
    const tmp = join(tmpDir, `call-${name.replace(/\W/g, '_')}.m`);
    writeFileSync(tmp, script);
    let out = '';
    try {
      out = execFileSync(exe, ['run', tmp], {
        encoding: 'utf8',
        maxBuffer: 8 * 1024 * 1024,
        timeout: 120000,
        env: { ...process.env, TL_TOOLBOX_DIR: TOOLBOX },
      });
    } catch (err) {
      out = (err.stdout || '') + (err.stderr || '');
    }
    const m = out.match(/^CALL\t\S+\t(\w+)/m);
    if (m) result.set(name, m[1]);
  }
  return result;
}

// ---------- 主流程 ----------
const idx = buildIndex();
const report = [];
const unresolved = [];
const existCandidates = new Set();

for (const pkg of PKGS) {
  const dir = join(TOOLBOX, `+${pkg}`);
  if (!existsSync(dir)) continue;
  const files = walk(dir).sort();
  for (const p of files) {
    const code = stripCode(readFileSync(p, 'utf8'));
    const vars = collectVars(code);
    const locals = idx.subFns.get(p) || new Set();
    const calls = extractCalls(code);
    for (const c of calls) {
      if (c.seg0 === 'end') continue;
      let kind = null;
      let target = null;

      if (c.chain.includes('.')) {
        const segs = c.chain.split('.');
        // (c) 包命名空间调用：最长可解析链
        for (let k = segs.length; k >= 1; k--) {
          const key = segs.slice(0, k).join('.');
          if (k >= 2 && idx.pkgFiles.has(key)) {
            kind = k === segs.length ? 'ns-fn' : 'ns-fn+field';
            target = idx.pkgFiles.get(key);
            break;
          }
        }
        if (!kind) {
          if (vars.has(c.seg0)) kind = 'field'; // 字段/方法访问，不计外部符号
          else { kind = 'unresolved-dotted'; target = null; }
        }
      } else {
        if (locals.has(c.seg0)) kind = 'local';
        else if (idx.flatFiles.has(c.seg0)) { kind = 'flat'; target = idx.flatFiles.get(c.seg0)[0]; }
        // 单段名 + 同文件内已赋值 = 变量索引（x(i) / c{k}），不是函数调用
        else if (vars.has(c.seg0)) kind = 'field';
        else { kind = 'builtin-or-missing'; }
      }

      const rel = relative(ROOT, p).replace(/\\/g, '/');
      if (kind === 'builtin-or-missing') existCandidates.add(c.seg0);
      report.push({ pkg, file: rel, line: c.line, chain: c.chain, kind, target });
    }
  }
}

// 对所有外部符号（命名空间 / 平铺 / 单段）统一做一次 exist() 探测：
// 命名空间与平铺符号的权威判定是磁盘上的定义文件，exist 探测是二次佐证
// （exist=2 表示能被内核搜索路径找到）。
const allChains = [...new Set(report
  .filter((r) => ['ns-fn', 'flat', 'builtin-or-missing'].includes(r.kind))
  .map((r) => r.chain))].sort();
const exist = probeExist(allChains);

// exist==0 的单段符号再做行为探测，区分「exist 未登记的内建」与「真缺口」
const zeroNames = exist
  ? allChains.filter((n) => exist.get(n) === 0 && !n.includes('.'))
  : [];
const callable = probeCallable(zeroNames);

for (const r of report) {
  if (r.kind === 'builtin-or-missing') {
    const v = exist ? exist.get(r.chain) : undefined;
    if (v === 5) r.kind = 'builtin';
    else if (v === 2) r.kind = 'flat';
    else if (v === 0) {
      const c = callable ? callable.get(r.chain) : undefined;
      r.kind = c === 'MISSING' ? 'unresolved' : c ? 'builtin' : 'unresolved';
      if (c && c !== 'MISSING') r.note = 'exist()=0 但运行时可调用';
    } else r.kind = 'unknown';
    r.exist = v;
    if (r.kind === 'unresolved' || r.kind === 'unknown') unresolved.push(r);
  }
  if (r.kind === 'unresolved-dotted') unresolved.push(r);
}

// 统计
const perFile = new Map();
for (const r of report) {
  if (!perFile.has(r.file)) perFile.set(r.file, { pkg: r.pkg, calls: 0, external: new Set() });
  const e = perFile.get(r.file);
  e.calls++;
  if (!['local', 'field'].includes(r.kind)) e.external.add(r.chain);
}

const out = {
  packages: PKGS.map((p) => ({
    pkg: p,
    files: [...perFile.keys()].filter((f) => perFile.get(f).pkg === p).length,
  })),
  files: [...perFile.entries()].map(([f, v]) => ({
    file: f, pkg: v.pkg, calls: v.calls, external: [...v.external].sort(),
  })).sort((a, b) => a.file.localeCompare(b.file)),
  symbols: Object.fromEntries([...new Set(report.map((r) => r.chain))].sort().map((s) => {
    const hits = report.filter((r) => r.chain === s);
    return [s, {
      kinds: [...new Set(hits.map((h) => h.kind))],
      count: hits.length,
      sites: hits.filter((h) => !['local', 'field'].includes(h.kind))
        .map((h) => `${h.file}:${h.line}`),
    }];
  })),
  unresolved,
  existAvailable: !!exist,
  existMap: exist ? Object.fromEntries([...exist.entries()].sort()) : null,
};

if (process.argv.includes('--json')) {
  const i = process.argv.indexOf('--json');
  writeFileSync(process.argv[i + 1] || 'sic-dep-audit.json', JSON.stringify(out, null, 2));
}
console.log(JSON.stringify({
  packages: out.packages,
  totalFiles: out.files.length,
  totalCalls: report.length,
  distinctChains: Object.keys(out.symbols).length,
  unresolved: out.unresolved.length,
  existAvailable: out.existAvailable,
}, null, 2));
if (out.unresolved.length) {
  console.log('\nUNRESOLVED:');
  for (const u of out.unresolved) console.log(`  ${u.file}:${u.line}  ${u.chain}  [${u.kind}]`);
}

```

## 附录 B：运行时冒烟脚本

保存为 `smoke_deps.m`，用 `TL_TOOLBOX_DIR=<仓库根>/toolbox target/debug/tensorlab.exe run smoke_deps.m` 运行。

```matlab
% 依赖面冒烟：按调用点实际签名调用 7 个平铺工具箱依赖（只读，不写任何文件）
fprintf('CEL\t%s\n', class(1));   % noop, warm-up

% 1) gmres：solve_species.m:214 的签名 [x,flag,relres,iter]=gmres(A,b,rst,gtol,mit,x0)
n = 20;
A = 4 * eye(n) - diag(ones(n - 1, 1), 1) - diag(ones(n - 1, 1), -1);
b = ones(n, 1);
xs = gmres(A, b, n, 1e-12, 100, zeros(n, 1));
fprintf('SMOKE\tgmres\t%g\n', max(abs(A * xs - b)));

% 2) btri：solve_species.m:189 的签名 x=btri(A,b,nb)（块三对角，nb 个 q x q 块）
N = 12;
q = 3;
nb = 4;
Ab = zeros(N, N);
for k = 1:nb
    r0 = (k - 1) * q;
    Ab(r0 + 1:r0 + q, r0 + 1:r0 + q) = 6 * eye(q);
    if k < nb
        Ab(r0 + 1:r0 + q, r0 + q + 1:r0 + 2 * q) = -eye(q);
        Ab(r0 + q + 1:r0 + 2 * q, r0 + 1:r0 + q) = -eye(q);
    end
end
bb = ones(N, 1);
xb = btri(Ab, bb, nb);
% btri 返回行形状解向量（调用方一律用 reshape），冒烟按 solve_species 的方式整形
xb = reshape(xb, N, 1);
fprintf('SMOKE\tbtri\t%g\n', max(abs(Ab * xb - bb)));

% 3) fcdf：rsmfit.m:41 的签名 pval=1-fcdf(F,dfm,dfe)；F(1;1,1) 的 CDF = 0.5（柯西）
fprintf('SMOKE\tfcdf\t%g\n', fcdf(1, 1, 1));

% 4) fminsearch：calibrate.m:36 的签名 theta=fminsearch(fun,theta0)
ros = @(x) (1 - x(1))^2 + 100 * (x(2) - x(1)^2)^2;
xm = fminsearch(ros, [-1.2; 1]);
fprintf('SMOKE\tfminsearch\t%g\n', max(abs(xm - [1; 1])));

% 5) sicpvt_calib_cost：calibrate.m:35 的签名 sse=sicpvt_calib_cost(theta,data,p)
p = sicpvt.params();
data = struct();
data.T_source_C = [2380; 2380; 2380];
data.T_seed_C = [2220; 2200; 2180];
data.P_mbar = [10; 15; 20];
data.d_mm = [32; 40; 25];
data.Vg_mm_h = [0.402049; 0.718908; 1.038243];
theta0 = [log(p.species.alpha), log(p.wall.k(1))];
sse = sicpvt_calib_cost(theta0, data, p);
fprintf('SMOKE\tsicpvt_calib_cost\t%g\n', sse);

% 6) sickh_file_exists / sickh_redact_walk：manifest.m:91、redact.m:32
tf = sickh_file_exists('toolbox/sickh_data/sensitive_keys.json');
fprintf('SMOKE\tsickh_file_exists\t%d\n', tf);
tf2 = sickh_file_exists('toolbox/sickh_data/no_such_file_xyz.json');
fprintf('SMOKE\tsickh_file_exists_missing\t%d\n', tf2);

s = struct();
s.section = struct();
s.section.len_mm = 300;
s.section.price_cny = 12345;
keys = {'price_cny', 'cost_cny'};
[r, nred] = sickh_redact_walk(s, keys);
fprintf('SMOKE\tsickh_redact_walk\t%d\t%s\n', nred, r.section.price_cny);


```

## 附录 C：逐文件依赖清单（102 个 .m 全覆盖）

记号：**B** = 内核内建，**T** = 平铺工具箱，**N** = `+包` 命名空间。「调用点」为该文件解析出的全部调用表达式个数（含局部子函数与变量索引）。

### +sicpvt

| 文件 | 调用点 | 外部符号 |
|---|---:|---|
| `+asymmetry/solve.m` | 2 | N:sicpvt.thermal.solve_heat_asym |
| `+asymmetry/temperature.m` | 2 | B:cos |
| `+dcs/export_recipe.m` | 26 | B:error<br>B:fclose<br>B:fopen<br>B:fprintf<br>B:isfinite<br>B:jsonencode<br>N:sicpvt.model.set_grid<br>N:sicpvt.model.solve_coupled<br>B:sprintf<br>B:struct |
| `+design/doe_bbd.m` | 10 | B:zeros |
| `+design/doe_ccd.m` | 9 | B:floor<br>B:mod<br>B:strcmp<br>B:zeros |
| `+design/doe_run.m` | 31 | B:cell<br>B:isempty<br>B:isfield<br>B:isfinite<br>N:sicpvt.model.check_feasible<br>N:sicpvt.model.set_grid<br>N:sicpvt.model.set_recipe<br>N:sicpvt.model.solve_coupled<br>B:size<br>B:sprintf<br>B:strcmp<br>B:struct<br>B:sum<br>B:zeros |
| `+design/doe_screening.m` | 5 | B:floor<br>B:mod<br>B:zeros |
| `+design/doe.m` | 33 | B:char<br>B:error<br>B:isempty<br>B:isfield<br>B:repmat<br>N:sicpvt.design.doe_bbd<br>N:sicpvt.design.doe_ccd<br>N:sicpvt.design.doe_screening<br>B:size<br>B:sprintf<br>B:strcmp<br>B:struct<br>B:zeros |
| `+design/pareto_table.m` | 38 | B:find<br>B:numel<br>B:size<br>B:struct<br>B:zeros |
| `+doc/generate.m` | 22 | B:error<br>B:fclose<br>B:fopen<br>B:fprintf<br>B:isempty<br>B:numel<br>N:sicpvt.params<br>B:sprintf<br>B:struct |
| `+doping/classify.m` | 5 | B:error<br>B:isempty<br>N:sicpvt.params<br>B:struct |
| `+doping/nitrogen.m` | 4 | B:error<br>B:isempty<br>N:sicpvt.params |
| `+doping/predict.m` | 23 | B:cell<br>B:max<br>B:min<br>N:sicpvt.doping.classify<br>N:sicpvt.doping.nitrogen<br>N:sicpvt.doping.vanadium<br>B:struct<br>B:sum<br>B:zeros |
| `+doping/vanadium.m` | 9 | B:error<br>B:exp<br>B:isempty<br>B:numel<br>B:reshape<br>N:sicpvt.params<br>B:struct |
| `+ffi/export_c_header.m` | 7 | B:error<br>B:fclose<br>B:fopen<br>B:fprintf<br>B:numel |
| `+ffi/request_schema.m` | 2 | B:sprintf |
| `+ffi/solve_json.m` | 3 | B:jsonencode<br>N:sicpvt.model.solve_from_json |
| `+furnace/material.m` | 9 | B:error<br>B:isfield<br>B:strcmp<br>B:struct |
| `+furnace/radios3.m` | 19 | B:zeros |
| `+furnace/ring_disk_vf.m` | 2 | B:cos |
| `+furnace/template.m` | 2 | B:struct |
| `+furnace/view_factors.m` | 3 | B:sqrt<br>B:struct |
| `+furnace/wall_profile.m` | 70 | B:error<br>B:isfield<br>B:max<br>B:min<br>N:sicem.eddy_axisym<br>N:sicem.induction_power<br>N:sicpvt.furnace.material<br>N:sicpvt.furnace.ring_disk_vf<br>N:sicpvt.furnace.view_factors<br>B:strcmp<br>B:struct<br>B:sum<br>B:zeros |
| `+furnace/wall_temperature.m` | 15 | B:error<br>N:sicpvt.furnace.material<br>N:sicpvt.furnace.radios3<br>N:sicpvt.furnace.view_factors<br>B:struct |
| `+io/from_json.m` | 3 | B:fileread<br>B:jsondecode |
| `+io/to_json.m` | 7 | B:error<br>B:fclose<br>B:fopen<br>B:fprintf<br>B:jsonencode<br>B:struct |
| `+model/benchmark.m` | 36 | B:abs<br>B:fprintf<br>B:isempty<br>B:isfield<br>N:sicpvt.model.SicPvtModel<br>N:sicpvt.model.postprocess<br>N:sicpvt.model.set_grid<br>N:sicpvt.model.solve_coupled<br>B:struct |
| `+model/calibrate.m` | 44 | B:error<br>B:exp<br>B:fieldnames<br>T:fminsearch<br>B:isempty<br>B:isfield<br>B:log<br>B:numel<br>B:save<br>N:sicpvt.model.SicPvtModel<br>N:sicpvt.model.merge_params<br>N:sicpvt.model.set_grid<br>N:sicpvt.model.set_recipe<br>N:sicpvt.model.solve_coupled<br>T:sicpvt_calib_cost<br>B:sprintf<br>B:sqrt<br>B:struct<br>B:zeros |
| `+model/check_feasible.m` | 29 | B:cell<br>B:isfield<br>N:sicpvt.thermo.composition<br>N:sicpvt.thermo.hk_coeff<br>N:sicpvt.thermo.peq<br>N:sicpvt.thermo.source_pressure<br>N:sicpvt.transport.knudsen_diffusivity<br>B:sprintf<br>B:strcmp<br>B:struct<br>B:sum<br>B:zeros |
| `+model/default_recipe.m` | 10 | B:error<br>B:fieldnames<br>B:isempty<br>B:isfield<br>B:numel<br>B:struct |
| `+model/export_vtk.m` | 30 | B:error<br>B:fclose<br>B:fopen<br>B:fprintf |
| `+model/interface_shape.m` | 5 | B:mean<br>B:struct |
| `+model/jsenc_test2.m` | 1 | — |
| `+model/merge_params.m` | 8 | B:fieldnames<br>B:isfield<br>B:numel<br>N:sicpvt.model.merge_params<br>B:strcmp |
| `+model/postprocess.m` | 2 | B:struct |
| `+model/set_grid.m` | 9 | B:error<br>N:sicpvt.transport.make_grid<br>B:strcmp<br>B:struct |
| `+model/set_recipe.m` | 5 | N:sicpvt.model.default_recipe<br>N:sicpvt.transport.make_grid<br>B:struct |
| `+model/SicPvtModel.m` | 14 | B:isempty<br>B:numel<br>N:sicpvt.model.default_recipe<br>N:sicpvt.model.merge_params<br>N:sicpvt.thermo.params<br>N:sicpvt.transport.make_grid<br>B:struct |
| `+model/solve_coupled.m` | 8 | N:sicpvt.model.check_feasible<br>N:sicpvt.model.interface_shape<br>N:sicpvt.thermal.solve_heat<br>N:sicpvt.thermal.stress_thin_disk<br>N:sicpvt.transport.solve_transport<br>B:struct |
| `+model/solve_from_json.m` | 32 | B:error<br>B:fileread<br>B:isempty<br>B:isfield<br>B:jsondecode<br>B:numel<br>B:reshape<br>N:sicpvt.model.SicPvtModel<br>N:sicpvt.model.postprocess<br>N:sicpvt.model.set_grid<br>N:sicpvt.model.solve_coupled<br>B:strcmp<br>B:struct |
| `+rsm/rsm_matrix.m` | 17 | B:cell<br>B:size<br>B:sprintf<br>B:zeros |
| `+rsm/rsm_predict.m` | 2 | N:sicpvt.rsm.rsm_matrix |
| `+rsm/rsmfit.m` | 25 | B:error<br>T:fcdf<br>B:mean<br>N:sicpvt.rsm.rsm_matrix<br>B:size<br>B:sqrt<br>B:struct<br>B:sum<br>B:zeros |
| `+thermal/solve_heat_asym.m` | 79 | B:error<br>B:exp<br>B:max<br>B:ones<br>B:struct<br>B:sum<br>B:zeros |
| `+thermal/solve_heat_furnace.m` | 9 | N:sicpvt.furnace.wall_profile<br>N:sicpvt.furnace.wall_temperature<br>N:sicpvt.thermal.solve_heat<br>B:strcmp<br>B:struct |
| `+thermal/solve_heat.m` | 84 | B:abs<br>B:gradient<br>B:isfield<br>B:max<br>B:numel<br>B:ones<br>B:reshape<br>B:struct<br>B:zeros |
| `+thermal/stress_thin_disk.m` | 24 | B:isempty<br>B:max<br>B:mean<br>B:min<br>B:numel<br>B:sqrt<br>B:struct<br>B:zeros |
| `+thermo/composition.m` | 7 | B:sum |
| `+thermo/flux.m` | 11 | B:any<br>B:error<br>B:isempty<br>B:numel<br>N:sicpvt.thermo.hk_coeff<br>N:sicpvt.thermo.params<br>N:sicpvt.thermo.peq |
| `+thermo/hk_coeff.m` | 16 | B:any<br>B:error<br>B:isempty<br>B:numel<br>B:reshape<br>N:sicpvt.thermo.params<br>B:sqrt |
| `+thermo/hk_field.m` | 6 | B:isempty<br>N:sicpvt.thermo.params<br>B:sqrt |
| `+thermo/params.m` | 2 | B:struct |
| `+thermo/peq_field.m` | 7 | B:exp<br>B:isempty<br>B:isfield<br>N:sicpvt.thermo.params |
| `+thermo/peq.m` | 13 | B:any<br>B:error<br>B:exp<br>B:isempty<br>B:isfield<br>B:numel<br>N:sicpvt.thermo.params |
| `+thermo/source_pressure.m` | 10 | B:error<br>B:isempty<br>B:numel<br>B:reshape<br>N:sicpvt.thermo.params<br>N:sicpvt.thermo.peq |
| `+thermo/supersaturation_total.m` | 8 | B:isempty<br>N:sicpvt.thermo.hk_coeff<br>N:sicpvt.thermo.params<br>N:sicpvt.thermo.peq<br>B:sum |
| `+thermo/supersaturation.m` | 5 | B:isempty<br>N:sicpvt.thermo.params<br>N:sicpvt.thermo.peq |
| `+transport/knudsen_diffusivity.m` | 19 | B:error<br>B:isempty<br>B:isfield<br>B:numel<br>N:sicpvt.thermo.params<br>B:sqrt<br>B:strcmp |
| `+transport/make_grid.m` | 8 | B:ones<br>B:strcmp<br>B:struct |
| `+transport/solve_species.m` | 139 | T:btri<br>B:error<br>T:gmres<br>B:isempty<br>B:isfield<br>B:numel<br>B:ones<br>B:reshape<br>N:sicpvt.thermo.hk_field<br>N:sicpvt.thermo.peq_field<br>N:sicpvt.transport.knudsen_diffusivity<br>B:size<br>B:strcmp<br>B:struct<br>B:zeros |
| `+transport/solve_transport.m` | 66 | B:abs<br>B:isfield<br>B:max<br>B:mean<br>B:numel<br>N:sicpvt.thermo.composition<br>N:sicpvt.thermo.hk_field<br>N:sicpvt.thermo.peq<br>N:sicpvt.thermo.peq_field<br>N:sicpvt.thermo.source_pressure<br>N:sicpvt.thermo.supersaturation<br>N:sicpvt.transport.solve_species<br>B:sqrt<br>B:struct<br>B:sum<br>B:zeros |
| `benchmark.m` | 2 | N:sicpvt.model.benchmark |
| `calibrate.m` | 2 | N:sicpvt.model.calibrate |
| `check_feasible.m` | 2 | N:sicpvt.model.check_feasible |
| `doe.m` | 2 | N:sicpvt.design.doe |
| `examples/benchmark.m` | 3 | B:error<br>N:sicpvt.benchmark |
| `flux.m` | 2 | N:sicpvt.thermo.flux |
| `from_json.m` | 2 | N:sicpvt.io.from_json |
| `params.m` | 2 | N:sicpvt.thermo.params |
| `peq.m` | 2 | N:sicpvt.thermo.peq |
| `postprocess.m` | 2 | N:sicpvt.model.postprocess |
| `set_grid.m` | 2 | N:sicpvt.model.set_grid |
| `set_recipe.m` | 2 | N:sicpvt.model.set_recipe |
| `SicPvtModel.m` | 2 | N:sicpvt.model.SicPvtModel |
| `solve.m` | 3 | N:sicpvt.model.postprocess<br>N:sicpvt.model.solve_coupled |
| `to_json.m` | 2 | N:sicpvt.io.to_json |
| `version.m` | 1 | — |

### +sicheat

| 文件 | 调用点 | 外部符号 |
|---|---:|---|
| `case_depth.m` | 9 | B:error<br>B:isempty<br>N:sicheat.diffusivity<br>N:sicheat.erf_approx<br>N:sicpvt.params<br>B:sqrt<br>B:struct |
| `diffusivity.m` | 8 | B:error<br>B:exp<br>B:isempty<br>N:sicpvt.params<br>B:strcmp<br>B:struct |
| `erf_approx.m` | 4 | B:abs<br>B:exp<br>B:max |
| `profile.m` | 16 | B:error<br>B:isempty<br>N:sicheat.diffusivity<br>N:sicheat.erf_approx<br>N:sicpvt.params<br>B:sqrt<br>B:strcmp<br>B:struct |

### +sicem

| 文件 | 调用点 | 外部符号 |
|---|---:|---|
| `eddy_axisym.m` | 144 | B:abs<br>B:error<br>B:isempty<br>B:isfield<br>B:max<br>B:numel<br>B:round<br>N:sicem.skin_depth<br>N:sicpvt.furnace.material<br>N:sicpvt.params<br>B:size<br>B:struct<br>B:sum<br>B:zeros |
| `heater_electrical.m` | 6 | B:error<br>B:isempty<br>N:sicpvt.params<br>B:sqrt<br>B:struct |
| `induction_power.m` | 7 | B:isempty<br>N:sicem.skin_depth<br>N:sicpvt.furnace.material<br>N:sicpvt.params<br>B:struct |
| `skin_depth.m` | 4 | B:error<br>B:sqrt<br>B:struct |

### +sickh

| 文件 | 调用点 | 外部符号 |
|---|---:|---|
| `apply_hotzone.m` | 4 | B:isfield<br>N:sicpvt.transport.make_grid |
| `cooling.m` | 42 | B:abs<br>B:exp<br>B:isempty<br>B:isfield<br>B:numel<br>N:sicpvt.thermal.solve_heat<br>N:sicpvt.thermal.stress_thin_disk<br>N:sicpvt.transport.make_grid<br>B:strcmp<br>B:struct<br>B:zeros |
| `defect.m` | 18 | B:abs<br>B:isempty<br>B:isfield<br>B:isfinite<br>B:numel<br>N:sicdef.defect_map<br>B:strcmp<br>B:struct |
| `hotzone.m` | 12 | B:struct |
| `manifest.m` | 27 | B:cell<br>B:isempty<br>B:isfield<br>B:numel<br>T:sickh_file_exists<br>N:sicpvt.SicPvtModel<br>B:struct |
| `metrics.m` | 27 | B:abs<br>B:atan<br>B:mean<br>B:numel<br>B:strcmp<br>B:struct |
| `recipe.m` | 10 | B:cell<br>B:fieldnames<br>B:isempty<br>B:numel<br>B:struct |
| `redact.m` | 6 | B:isempty<br>B:isfield<br>B:jsondecode<br>T:sickh_redact_walk<br>B:struct |
| `report.m` | 38 | B:cell<br>B:fclose<br>B:fieldnames<br>B:fileread<br>B:fopen<br>B:fprintf<br>B:isempty<br>B:isfield<br>B:jsonencode<br>B:numel<br>B:strcmp<br>B:struct |
| `resistivity.m` | 20 | B:mean<br>B:numel<br>N:sicpvt.doping.classify<br>N:sicpvt.doping.nitrogen<br>B:sqrt<br>B:struct<br>B:zeros |
| `spec.m` | 6 | B:isempty<br>B:jsondecode<br>B:reshape<br>B:struct |

### +sicdef

| 文件 | 调用点 | 外部符号 |
|---|---:|---|
| `defect_map.m` | 40 | B:abs<br>B:exp<br>B:isempty<br>B:isfield<br>B:max<br>B:min<br>B:numel<br>B:ones<br>B:sqrt<br>B:strcmp<br>B:struct |

### +sic3d

| 文件 | 调用点 | 外部符号 |
|---|---:|---|
| `solve.m` | 66 | B:abs<br>B:cos<br>B:isempty<br>B:isfield<br>B:max<br>B:min<br>B:numel<br>B:ones<br>N:sicpvt.asymmetry.solve<br>N:sicpvt.model.merge_params<br>N:sicpvt.set_grid<br>N:sicpvt.solve<br>B:sin<br>B:struct<br>B:sum<br>B:zeros |
| `temperature.m` | 5 | B:cos |

### +siclpe

| 文件 | 调用点 | 外部符号 |
|---|---:|---|
| `growth.m` | 8 | B:error<br>B:isempty<br>N:siclpe.solubility<br>N:sicpvt.params<br>B:struct |
| `nitrogen.m` | 5 | B:error<br>B:isempty<br>N:sicpvt.params<br>B:struct |
| `solubility.m` | 6 | B:error<br>B:exp<br>B:isempty<br>N:sicpvt.params<br>B:struct |

